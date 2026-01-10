# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).


## [1.0.4] - 2026-01-10

### Changed
- split build vs release jobs (#3)


## [1.0.3] - 2026-01-10

### Added
- auto-generate CHANGELOG from conventional commits

### Fixed
- add v1.0.2 changelog entry and improve changelog handling
- make auto-merge optional

### Other
- Merge pull request #1 from aqualhume/version-bump/v1.0.2

## [1.0.2] - 2026-01-10

### Changed
- CI workflow: auto-create PR for version bump after release

## [1.0.0] - 2026-01-10

### Added
- Initial release
- Sets TCP buffer sizes to 16 MB for high-latency streaming
- Dual boot stage execution (post-fs-data + service)
- Background monitor to reapply settings if reset by network manager
- Automatic uninstall script to restore defaults
- GitHub Actions CI/CD for automated releases

### Technical Details
- `rmem_max` / `wmem_max`: 256 KB → 16 MB
- `tcp_rmem`: min=4096, default=87380, max=16777216
- `tcp_wmem`: min=4096, default=65536, max=16777216
- Monitor interval: 60 seconds

### Tested On
- Various Android TV boxes (Amlogic, Allwinner chipsets)
- Android 10-14
