# AttackScout Agent Scan

GitHub Action that runs [attackscout-agent](https://github.com/AttackScout/attackscout-agent) on your repository: end-of-life software, known exploited CVEs (CISA KEV, OSV), exposed files, permissions and web server configuration. The scan itself runs offline; findings are reported in the GitHub Security tab (SARIF), in the job summary and, on a pull request, in one comment updated at each run.

The action downloads the release of the agent for the runner (Linux, macOS, Windows; x64, arm64) and checks its SHA-256 against `checksums.txt` before running it.

It judges the repository, not the runner: the packages, PHP, Node.js and web servers that the machine of GitHub comes with are left out, and the `.git` of the checkout is normal (with agent 0.3.4 or later, the default). Files that hold secrets (`.env`, private keys, Terraform state), dumps and archives are reported, also when they are examples or fixtures: see [leave out an example file](#leave-out-an-example-file). When the vulnerability data cannot be downloaded, the job stops and says so: a scan without data finds nothing, and looks like good news.

## Usage

```yaml
name: AttackScout Agent
on:
  push:
    branches: [main]
  pull_request:
  schedule:
    - cron: '17 6 * * 1'
permissions:
  contents: read
  security-events: write
  pull-requests: write # one comment per pull request, updated in place
jobs:
  scan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: AttackScout/attackscout-agent-action@v1
        with:
          fail-on: high
```

The SARIF report is uploaded to code scanning by default (needs `security-events: write`). To keep the file only, set `upload-sarif: "false"`.

## Inputs

| Input | Default | Meaning |
|---|---|---|
| `version` | `latest` | Agent version to install (for example `0.3.4`). Before 0.3.4, the PHP, Node.js, nginx and Apache of the runner and the `.git` of the checkout are judged too |
| `path` | `.` | Directory to scan (web root and project with lockfiles) |
| `args` | | Extra arguments for `attackscout-agent scan`. `--sysroot /` scans the system packages of the machine too (self-hosted runner): add its distribution to `ecosystems` |
| `fail-on` | `high` | Fail at this severity or above: `critical`, `high`, `medium`, `low`, `info`, `none` |
| `db-update` | `true` | Download OSV, CISA KEV and endoflife.date data before the scan. The job stops when the vulnerability data is missing after two tries |
| `ecosystems` | | OSV ecosystems to download (comma-separated). Empty: npm, Packagist, PyPI, NuGet, Go, RubyGems, Maven |
| `upload-sarif` | `true` | Upload the SARIF report to the Security tab |
| `sarif-file` | `attackscout-agent.sarif` | Where to write the SARIF report |
| `category` | `attackscout-agent` | Code scanning category; also tells the pull request comments of several scans apart |
| `summary` | `true` | Write the Markdown report to the job summary |
| `pr-comment` | `auto` | On a pull request, post the Markdown report as one comment, updated at each run (never a new one per push); `false` turns it off. Needs `pull-requests: write` |
| `github-token` | `${{ github.token }}` | Token to download the release and to comment |

## Leave out an example file

`fail-on` leaves out no file: it only sets the severity that fails. To accept the `.env` or the keys of your tests, and to be told of the next ones, write a reference once with [the agent](https://github.com/AttackScout/attackscout-agent#install-on-linux-macos-and-windows) (0.3.4 or later), from the root of the repository:

```sh
# an empty database directory: the reference then holds no CVE, only files
attackscout-agent scan --repository --db "$(mktemp -d)" --format json --output .attackscout-baseline.json
grep '"path"' .attackscout-baseline.json      # what you are about to accept
```

Commit this file, and name it in the workflow:

```yaml
      - uses: AttackScout/attackscout-agent-action@v1
        with:
          fail-on: high
          args: --baseline .attackscout-baseline.json
```

Each finding left out is named in the summary of the job. A new `.env`, or the same name in another directory, still fails the job. Keep the reference at the root of the repository, and `path` as it was when you wrote it: otherwise nothing is left out, and the summary says why. Do not accept a real secret this way: remove it from the repository and its history, and change it.

## Outputs

| Output | Meaning |
|---|---|
| `sarif-file` | Path of the SARIF report |
| `exit-code` | `0` nothing above the threshold, `1` a finding reached `fail-on`, `3` the directory `path` could not be read (the job fails) |
| `markdown-file` | Path of the Markdown report (agent 0.3.0 or later) |

## Development

`bash tests/run.sh` tests the scripts with a fake agent; `AGENT=/path/to/attackscout-agent bash tests/run.sh` also runs a real one on `tests/fixtures`. The CI does both, and runs the action itself on Linux, Windows and macOS.

## Links

- Agent, documentation and source: https://github.com/AttackScout/attackscout-agent
- What an attacker sees of your site from the Internet: https://attackscout.com

Released under the MIT License.
