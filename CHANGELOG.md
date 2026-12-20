# Changelog

All notable changes to this project are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

The one-liner always installs from `main`. A version tag marks a tested point on `main`.

## [Unreleased]

### Added

- A short install URL, `https://workstation.yeoyujie.workers.dev`, served by a Cloudflare Worker that redirects PowerShell to `install.ps1` and everything else to `install.sh` on GitHub `main`. The raw GitHub URLs still work.
- README badges and a diagram of how the install works.
- Re-running the install line also updates mise: `mise self-update` on macOS and Linux, `winget upgrade` on Windows. A mise owned by Homebrew or apt is left as it is, and the install carries on.
- The day-to-day update command, `mise bootstrap --update --self-update`, updates mise first (on Windows: `winget upgrade jdx.mise; mise bootstrap --update`).
- A changelog, and release notes grouped by pull request label.

## [1.0.0] - 2026-12-20

### Added

- One-line install with no clone: `curl … | bash` on macOS, Linux and WSL, `irm … | iex` on Windows.
- A checklist of 18 mise bootstrap modules (languages, git and cloud CLIs, AI coding CLIs, Docker Desktop) with install sizes. Defaults are listed in `miserc.toml`.
- `--defaults`, `--all`, `--none`, `--yes` and `--modules <list>` to skip the checklist (`-Defaults`, `-All`, `-None`, `-Yes`, `-Modules` in PowerShell).
- On Windows, Git and mise are installed through winget, and mise is activated in `$PROFILE`.
- `mise run doctor`, which checks Docker and the GitHub login.
- CI that installs, re-runs and runs the doctor on Ubuntu, macOS and Windows for every change, and tests every module weekly.

### Fixed

- A failed run keeps the module choice, so running the same line again finishes it.
- An existing `~/.config/mise`, whether a folder or a link to another folder, is moved aside instead of stopping mise.
- `mise run doctor` on Windows ran its PowerShell through `cmd.exe` and failed.

[Unreleased]: https://github.com/yeoyujie/workstation/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/yeoyujie/workstation/releases/tag/v1.0.0
