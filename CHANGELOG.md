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
- `vim` and `vscode` modules that install the programs: vim through the system package manager on Linux/WSL and WinGet on Windows, VS Code through Homebrew on macOS and WinGet on Windows, including when ticked inside WSL.
- A `powertoys` module that installs Microsoft PowerToys on Windows through WinGet, including when ticked inside WSL.
- `vim-config` and `vscode-config` modules that link `~/.vimrc` and VS Code's `settings.json` to files in this repo, using mise's `[dotfiles]`. The `vscode-config` module also installs the extensions in `dotfiles/vscode/extensions.txt`. The installer moves any existing file in the way aside to `<file>.bak.<time>`.
- A Databases section with the official command-line clients: `postgres` (`psql`, `pg_dump`), `mysql` (`mysql`, `mysqldump`, client only), `sqlite` (`sqlite3`) and `mongosh`.
- A `docker-engine` module that installs Docker Engine on Linux, including WSL, through Docker's official script. It leaves an existing Docker alone. `mise run doctor` gives Linux its own advice when Docker is not reachable.
- The checklist hides modules made for another system: a module can name its systems in a fourth field of its first line.
- An `agent-plugins` module for macOS and Linux/WSL that installs my Claude Code and Codex plugins and skills from a private repo, with a checklist to pick them per machine.
- `arke` and `rustyfiles` modules that install these file managers on Windows through Scoop. The installer installs Scoop when either is ticked.

### Changed

- The `docker` module is now `docker-desktop` (macOS and Windows). A machine with its own module list that includes `docker` needs the new name ticked once.

### Fixed

- Claude Code plugins keep auto-updating with the `claude` module. Its `DISABLE_AUTOUPDATER=1` also stopped Claude Code's plugin auto-update; the module now sets `FORCE_AUTOUPDATE_PLUGINS=1` too.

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
