# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Every release has its own section: the CI refuses a version tag without one
(`scripts/check-changelog.sh`).

## [Unreleased]

## [1.0.1] - 2026-12-02

### Fixed

- `action.yml`: the description is quoted, so the metadata is valid YAML for the Marketplace. Same behaviour as 1.0.0.

## [1.0.0] - 2026-12-01

### Added

- First release: installs `attackscout-agent` from its GitHub release and verifies `checksums.txt`, runs the scan, optional SARIF upload.

[Unreleased]: https://github.com/AttackScout/attackscout-agent-action/compare/v1.0.1...HEAD
[1.0.1]: https://github.com/AttackScout/attackscout-agent-action/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/AttackScout/attackscout-agent-action/releases/tag/v1.0.0
