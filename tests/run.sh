#!/usr/bin/env bash
# Tests of the scripts of the action, without network:
#   bash tests/run.sh          with a fake agent
#   AGENT=/path bash tests/run.sh   also with a real one, on a machine that has its own faults
# shellcheck disable=SC2319,SC2001 # check() takes the status of a condition
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
repo="$(pwd)"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
failed=0
check() { # name, condition already evaluated
  if [ "$2" = 0 ]; then echo "ok   $1"; else echo "FAIL $1"; failed=1; fi
}
has() { grep -qF -- "$2" "$1"; check "$3" $?; }
hasnt() { ! grep -qF -- "$2" "$1"; check "$3" $?; }

# The fake agent writes its arguments, one call per line, and answers what the
# test put in db.out, db.code and scan.code.
mkdir -p "${work}/bin"
cat > "${work}/bin/attackscout-agent" <<'F'
#!/usr/bin/env bash
{ printf '[%s]' "$@"; echo; } >> "${FAKE}/calls"
if [ "$1" = help ]; then cat "${FAKE}/help"; exit 0; fi
if [ "$1" = db ]; then
  n=$(cat "${FAKE}/tries" 2>/dev/null || echo 0); n=$((n + 1)); echo "$n" > "${FAKE}/tries"
  if [ -f "${FAKE}/db.out.$n" ]; then cat "${FAKE}/db.out.$n"; exit 0; fi
  cat "${FAKE}/db.out"; exit "$(cat "${FAKE}/db.code")"
fi
while [ $# -gt 0 ]; do [ "$1" = --output ] && echo "${FAKE_REPORT:-report}" > "$2"; shift; done
exit "$(cat "${FAKE}/scan.code")"
F
chmod +x "${work}/bin/attackscout-agent"
fresh() {
  export FAKE="${work}/case" GITHUB_OUTPUT="${work}/case/output" RUNNER_TEMP="${work}/case/tmp" AS_RETRY_DELAY=0
  rm -rf "${FAKE}"; mkdir -p "${RUNNER_TEMP}"; : > "${GITHUB_OUTPUT}"; : > "${FAKE}/calls"
  echo 0 > "${FAKE}/scan.code"; echo 0 > "${FAKE}/db.code"; echo "  --repository   DIR is a checkout" > "${FAKE}/help"
}
run() { PATH="${work}/bin:${PATH}" bash "${repo}/scripts/$1" > "${work}/out" 2>&1; code=$?; }
all='npm: ok (/db)
Packagist: ok (/db)
PyPI: ok (/db)
NuGet: ok (/db)
Go: ok (/db)
RubyGems: ok (/db)
Maven: ok (/db)
CISA KEV: ok (/db)'

echo "# databases"
fresh; echo "${all}" > "${FAKE}/db.out"; AS_ECOSYSTEMS="" run db-update.sh
check "everything downloaded: goes on" "${code}"
has "${FAKE}/calls" "[--ecosystems][npm,Packagist,PyPI,NuGet,Go,RubyGems,Maven]" "asks for the languages, not for the runner's distribution"

fresh; echo "${all}" | sed 's#^npm: ok.*#npm: Get "https://osv": connection refused#' > "${FAKE}/db.out"; echo 1 > "${FAKE}/db.code"; AS_ECOSYSTEMS="" run db-update.sh
check "npm missing: stops" "$([ "${code}" = 1 ]; echo $?)"
has "${work}/out" "::error title=Vulnerability data not downloaded::attackscout-agent could not download: npm." "npm missing: names it"
has "${work}/out" "connection refused" "npm missing: shows the reason"
check "npm missing: tried twice" "$([ "$(cat "${FAKE}/tries")" = 2 ]; echo $?)"

fresh; echo "Go: refused" > "${FAKE}/db.out"; echo "${all}" > "${FAKE}/db.out.2"; echo 1 > "${FAKE}/db.code"; AS_ECOSYSTEMS="" run db-update.sh
check "second try succeeds: goes on" "${code}"

fresh; printf 'npm: ok (/db)\nCISA KEV: ok (/db)\nendoflife.date php: HTTP 503\n' > "${FAKE}/db.out"; echo 1 > "${FAKE}/db.code"; AS_ECOSYSTEMS=" npm " run db-update.sh
check "end-of-life dates missing: goes on" "${code}"
has "${work}/out" "::warning::some secondary data" "end-of-life dates missing: says it"

fresh; printf 'npm: ok (/db)\nCISA KEV: HTTP 403\n' > "${FAKE}/db.out"; echo 1 > "${FAKE}/db.code"; AS_ECOSYSTEMS="npm" run db-update.sh
check "list of exploited flaws missing: stops" "$([ "${code}" = 1 ]; echo $?)"

fresh; printf 'npm: 2 records of 9000 cannot be read (x.json): some CVEs may be missing\nCISA KEV: ok (/db)\n' > "${FAKE}/db.out"; echo 1 > "${FAKE}/db.code"; AS_ECOSYSTEMS="npm" run db-update.sh
check "two unreadable records: goes on" "${code}"

fresh; printf 'Cargo: ok (/db)\nRed Hat: ok (/db)\nCISA KEV: ok (/db)\n' > "${FAKE}/db.out"; AS_ECOSYSTEMS="Go, Red Hat" run db-update.sh
has "${work}/out" "could not download: Go." "a source is not taken for another"

echo "# scan"
export AS_PATH="${repo}/tests/fixtures/healthy" AS_ARGS="--nginx deploy/nginx" AS_FAIL_ON=high AS_SARIF="${work}/r.sarif"
fresh; run scan.sh
check "nothing found: 0" "${code}"
check "every scan leaves the runner out, and says that this is a checkout" "$([ "$(grep -c '^\[scan\]\[--repository\]\[--sysroot\]\[\]' "${FAKE}/calls")" = 3 ]; echo $?)"
has "${FAKE}/calls" "[--fail-on][high][--nginx][deploy/nginx]" "the arguments of the user come last"
has "${GITHUB_OUTPUT}" "exit-code=0" "exit code"
has "${GITHUB_OUTPUT}" "sarif-file=${AS_SARIF}" "SARIF report"
has "${GITHUB_OUTPUT}" "markdown-file=" "Markdown report"
fresh; echo "  --sysroot DIR" > "${FAKE}/help"; run scan.sh
check "an older agent: no unknown flag" "$([ "$(grep -c '^\[scan\]\[--sysroot\]\[\]' "${FAKE}/calls")" = 3 ]; echo $?)"
has "${work}/out" "::warning title=Old version of attackscout-agent" "an older agent: says it"
fresh; echo 1 > "${FAKE}/scan.code"; run scan.sh
check "a finding: the threshold step decides" "${code}"
has "${GITHUB_OUTPUT}" "exit-code=1" "a finding: exit code 1"
fresh; echo 2 > "${FAKE}/scan.code"; run scan.sh
check "the agent did not run: 2" "$([ "${code}" = 2 ]; echo $?)"
hasnt "${GITHUB_OUTPUT}" "sarif-file=" "the agent did not run: no report"
fresh; FAKE_REPORT="npm: no local database, 3 packages not checked" run scan.sh
has "${work}/out" "::warning title=Vulnerabilities not checked" "no database: says it"
fresh; AS_PATH="${work}/absent" run scan.sh
check "directory absent: stops" "$([ "${code}" = 1 ]; echo $?)"
has "${work}/out" "actions/checkout" "directory absent: says what to look at"

echo "# action.yml"
check "the action runs these scripts" "$([ "$(grep -cE 'GITHUB_ACTION_PATH\}/scripts/(db-update|scan)\.sh' action.yml)" = 2 ]; echo $?)"

if [ -n "${AGENT:-}" ]; then
  echo "# real agent: $("${AGENT}" version)"
  mkdir -p "${work}/real"; ln -s "${AGENT}" "${work}/real/attackscout-agent"
  export PATH="${work}/real:${PATH}" AS_ARGS="${AGENT_ARGS:-}"
  # as actions/checkout leaves it: a clone, with its .git directory
  real() {
    fresh; AS_PATH="${work}/checkout-$1"; export AS_PATH
    cp -r "${repo}/tests/fixtures/$1" "${AS_PATH}"
    git -c init.defaultBranch=main init -q "${AS_PATH}"
    bash scripts/scan.sh > "${work}/out" 2>&1
  }
  real healthy; has "${GITHUB_OUTPUT}" "exit-code=0" "healthy project: 0"
  grep -q "exit-code=0" "${GITHUB_OUTPUT}" || sed -n '/Findings/,$p' "${work}/out"
  real vulnerable; has "${GITHUB_OUTPUT}" "exit-code=1" "lodash 4.17.20: 1"
  has "${work}/out" "CVE-2021-23337" "lodash 4.17.20: names the flaw"
fi
[ "${failed}" = 0 ] && echo "all tests passed"
exit "${failed}"
