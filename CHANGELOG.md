# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Every release has its own section: the CI refuses a version tag without one
(`scripts/check-changelog.sh`).

## [Unreleased]

## [1.2.1] - 2027-01-01

### Fixed

- **Windows: the action stopped at the installation**, with `unzip: command not found`: the bash of the Windows runners does not have this program. The archive is now opened by PowerShell. The tests of 1.2.0 on the real runners showed it; `v1` never pointed to 1.2.0.

## [1.2.0] - 2027-01-01

### Fixed

- **Every checkout failed**, the example of the README included: its `.git` directory was reported as a leak (`sensitive-vcs`, `high`). With attackscout-agent 0.3.4 or later, the action says that it scans a checkout (`--repository`): `.git` only counts in a directory made to be served (`public`, `web`, `htdocs`...), and the permissions of the files, which Git does not keep, are not checked.
- A healthy repository failed: the action judged the runner with it. The system packages of the runner are now left out, and, with attackscout-agent 0.3.4 or later (the default, `latest`), its PHP, Node.js, .NET, Terraform, nginx and Apache too. With an older `version`, these and `.git` still count, and the action says so.
- When the vulnerability data could not be downloaded, the scan ran without it, found nothing and passed. The action now tries twice, then stops, names what is missing and scans nothing. A list of exploited flaws (CISA KEV) that is missing stops it too; end-of-life dates and EPSS scores only give a warning.
- A `path` that does not exist stops the action, with a message, instead of an empty scan.
- The checksum is verified on a macOS runner without `sha256sum`.

### Changed

- **What may change for you with `@v1`:** a job that failed because of the runner or of its `.git` passes; a job that passed without its data fails. To scan the packages of the machine on purpose (a self-hosted runner that is the server), set `args: --sysroot /` and add its distribution to `ecosystems`.
- Without `ecosystems`, the action downloads npm, Packagist, PyPI, NuGet, Go, RubyGems and Maven, and no longer the database of the runner's distribution (1 GB on Ubuntu): the job is shorter.
- With `db-update: "false"` and no database, the action gives a warning.

### Added

- README: how to accept an example `.env` or a key of the tests, with `--baseline`.
- Tests: the scripts with a fake agent, and the action itself on the runners of Linux, Windows and macOS, with a healthy project, a vulnerable one, and data that cannot be downloaded.

## [1.1.0] - 2026-12-10

### Added

- The Markdown report of the agent (0.3.0 or later) goes to the job summary (`summary`, default `true`) and, on a pull request, to one comment updated at each run, never a new one per push (`pr-comment`, default `auto`; needs `pull-requests: write`, and only warns on the read-only token of a fork). New input `github-token`, new output `markdown-file`. The SARIF upload is unchanged; with an older agent, the summary and the comment are skipped.

## [1.0.1] - 2026-12-02

### Fixed

- `action.yml`: the description is quoted, so the metadata is valid YAML for the Marketplace. Same behaviour as 1.0.0.

## [1.0.0] - 2026-12-01

### Added

- First release: installs `attackscout-agent` from its GitHub release and verifies `checksums.txt`, runs the scan, optional SARIF upload.

[Unreleased]: https://github.com/AttackScout/attackscout-agent-action/compare/v1.2.1...HEAD
[1.2.1]: https://github.com/AttackScout/attackscout-agent-action/compare/v1.2.0...v1.2.1
[1.2.0]: https://github.com/AttackScout/attackscout-agent-action/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/AttackScout/attackscout-agent-action/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/AttackScout/attackscout-agent-action/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/AttackScout/attackscout-agent-action/releases/tag/v1.0.0
