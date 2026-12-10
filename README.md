# AttackScout Agent Scan

GitHub Action that runs [attackscout-agent](https://github.com/AttackScout/attackscout-agent) on your repository or build: end-of-life software, known exploited CVEs (CISA KEV, OSV), exposed files, permissions and web server configuration. The scan itself runs offline; findings are reported in the GitHub Security tab (SARIF), in the job summary and, on a pull request, in one comment updated at each run.

The action downloads the release of the agent for the runner (Linux, macOS, Windows; x64, arm64) and checks its SHA-256 against `checksums.txt` before running it.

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
| `version` | `latest` | Agent version to install (for example `0.2.3`) |
| `path` | `.` | Directory to scan (web root and project with lockfiles) |
| `args` | | Extra arguments for `attackscout-agent scan` |
| `fail-on` | `high` | Fail at this severity or above: `critical`, `high`, `medium`, `low`, `info`, `none` |
| `db-update` | `true` | Download OSV, CISA KEV and endoflife.date data before the scan |
| `ecosystems` | | OSV ecosystems to download (comma-separated) |
| `upload-sarif` | `true` | Upload the SARIF report to the Security tab |
| `sarif-file` | `attackscout-agent.sarif` | Where to write the SARIF report |
| `category` | `attackscout-agent` | Code scanning category; also tells the pull request comments of several scans apart |
| `summary` | `true` | Write the Markdown report to the job summary |
| `pr-comment` | `auto` | On a pull request, post the Markdown report as one comment, updated at each run (never a new one per push); `false` turns it off. Needs `pull-requests: write` |
| `github-token` | `${{ github.token }}` | Token to download the release and to comment |

## Outputs

| Output | Meaning |
|---|---|
| `sarif-file` | Path of the SARIF report |
| `exit-code` | `0` nothing above the threshold, `1` a finding reached `fail-on` |
| `markdown-file` | Path of the Markdown report (agent 0.3.0 or later) |

## Links

- Agent, documentation and source: https://github.com/AttackScout/attackscout-agent
- What an attacker sees of your site from the Internet: https://attackscout.com

Released under the MIT License.
