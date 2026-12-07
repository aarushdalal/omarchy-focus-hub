# Changelog

## [1.3.0] - 2026-12-07

- **Native Rust Study Focus Fast-Path CLI (`omarchy-tools` / `omarchy-study-focus`)**:
  - Updated `bin/omarchy-focus-hub` and `install.sh` to dispatch `status`, `toggle-strict`, `toggle-sound`, `reset-stats`, and allow/block domain CLI operations natively via Rust `omarchy-tools` (`91.8 ms -> 4.3 ms`, **21.5x** faster, `-95.4%` CPU) with automatic fallback to Python for interactive session/menu daemon workflows.
  - Added scrubbed Rust workspace (`rust/`) and prebuilt `omarchy-tools-linux-x86_64.tar.gz` asset with `SIGPIPE` `SIG_DFL` handling.
- **UI Polish Included**: Included universal 68% black glass backdrop styling commit (`a86c883`).

## [1.2.0] - 2026-11-02

- Refine Focus Hub with compact accessible tabs, short directional crossfades and balanced theme-colored glass.
- Guard hidden/reduced-motion visual updates and bound tab indices; retain all existing sections and backend operations.
- Qualify palette references for current Qt compatibility and add native real-card compilation plus isolated keyboard/wheel/reduced-motion checks.

## [1.1.0] - 2026-10-11

- Preset-aware dashboard, authoritative extended deadlines, atomic state writes, exact window/process targeting and no global keyboard injection for restricted tabs.
- Clean current release files and retire workstation captures. Existing public history is preserved. Future commits use a GitHub noreply address; CI checks current release payloads.
- See docs/RELEASE-PRIVACY.md for scope and limitations. Sample artwork illustrates the design, rather than proving a live runtime result.

All notable changes to `omarchy-focus-hub` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-09-08

### Added
- Initial clean public release for Omarchy 4.0.2 / Arch Linux.
- Pomodoro session controller with customizable focus and break intervals.
- Ambient sound generators and celebratory reward audio.
- Strict opt-in application/domain distraction controls without silent termination.
- Comprehensive safe user installer script (`install.sh`) supporting `--dry-run`.
- Full security exclusions, sanitized configurations, and complete documentation.
