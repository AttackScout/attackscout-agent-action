# AttackScout Agent Scan

[![Domain grade by AttackScout](https://attackscout.com/api/v1/grade/attackscout.com.svg)](https://attackscout.com/d/attackscout.com?src=badge&utm_source=github-readme&utm_medium=readme&utm_campaign=attackscout-agent-action)

**See also:** [Pathly](https://pathlyhq.com/?utm_source=github-readme&utm_medium=readme&utm_campaign=attackscout-agent-action), checkout and user-journey monitoring for online shops.

GitHub Action that runs [attackscout-agent](https://github.com/AttackScout/attackscout-agent) on your repository or build: end-of-life software, known exploited CVEs (CISA KEV, OSV), exposed files, permissions and web server configuration. The scan itself runs offline; findings are reported in the GitHub Security tab (SARIF).

The action downloads the release of the agent for the runner (Linux, macOS, Windows; x64, arm64) and checks its SHA-256 against `checksums.txt` before running it.

## Usage

```yaml
name: AttackScout Agent
on:
  push:
    branches: [main]
  schedule:
    - cron: '17 6 * * 1'
permissions:
  contents: read
  security-events: write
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
| `category` | `attackscout-agent` | Code scanning category |

## Outputs

| Output | Meaning |
|---|---|
| `sarif-file` | Path of the SARIF report |
| `exit-code` | `0` nothing above the threshold, `1` a finding reached `fail-on` |

## Links

- Agent, documentation and source: https://github.com/AttackScout/attackscout-agent
- What an attacker sees of your site from the Internet: https://attackscout.com

Released under the MIT License.
