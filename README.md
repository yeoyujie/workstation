# workstation

[![CI](https://github.com/yeoyujie/workstation/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/yeoyujie/workstation/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/yeoyujie/workstation)](https://github.com/yeoyujie/workstation/releases/latest)
[![Built with mise](https://img.shields.io/badge/built%20with-mise-1f6feb)](https://mise.jdx.dev)
![Platforms: macOS, Linux, WSL, Windows](https://img.shields.io/badge/platforms-macOS%20%7C%20Linux%20%7C%20WSL%20%7C%20Windows-555)

My dev machine setup, managed with [mise](https://mise.jdx.dev). One config, three platforms: macOS, Linux/WSL and Windows.

## Tools

Every tool is a [mise bootstrap module](https://mise.jdx.dev/bootstrap/modules.html): its own `.config/mise/config.<name>.toml`, ticked or unticked per machine in the installer's checklist. Modules marked **default** are listed in [`.config/mise/miserc.toml`](.config/mise/miserc.toml) and come ticked on a new machine; you can untick any of them.

| Tool | What | Size | Default |
|---|---|---:|:---:|
| **AI coding agents** | | | |
| [agent-plugins](#agent-plugins) | My Claude Code and Codex plugins and skills, from a private repo. macOS and Linux/WSL only | 500 MB | |
| [claude](https://docs.anthropic.com/en/docs/claude-code) | Claude Code | 303 MB | yes |
| [codex](https://github.com/openai/codex) | OpenAI Codex CLI | 484 MB | yes |
| **Apps** | | | |
| [arke](https://github.com/Koimsurai/Arke) | Arke file manager, through [Scoop](https://scoop.sh). Windows only | | |
| [docker-desktop](#docker) | Docker Desktop with the `docker` CLI and Compose, through Homebrew or WinGet. macOS and Windows only | | yes |
| [docker-engine](#docker) | Docker Engine with the `docker` CLI and Compose, through Docker's official script. Linux only, including WSL | | yes |
| [powertoys](https://learn.microsoft.com/windows/powertoys/) | Microsoft PowerToys: Windows (WinGet) only. Ticked in WSL, it installs PowerToys on Windows through Windows' WinGet | | |
| [rustyfiles](https://github.com/gelenmedya/rustyfiles) | RustyFiles file manager, through [Scoop](https://scoop.sh). Windows only. Not code-signed yet, and [Microsoft Defender may flag it](https://github.com/gelenmedya/rustyfiles/issues/1200) | | |
| [vim](https://www.vim.org) | Vim, from the system package manager on Linux/WSL and WinGet on Windows (macOS ships it). Its settings are the `vim-config` module | | |
| [vscode](https://code.visualstudio.com) | VS Code: macOS (Homebrew cask) and Windows (WinGet). Ticked in WSL, it installs VS Code on Windows through Windows' WinGet. Its settings are the `vscode-config` module | | |
| **Cloud CLIs** | | | |
| [aws-cli](https://aws.amazon.com/cli/) | AWS CLI (`aws`) | 293 MB | |
| [azure-cli](https://learn.microsoft.com/cli/azure/) | Azure CLI (`az`), installed from PyPI with uv | 389 MB | |
| [cf](https://www.npmjs.com/package/cf) | Cloudflare CLI (`npm:cf`, plus the Node.js it runs on; plain `cf` in mise is Cloud Foundry). Projects still on Wrangler pin their own `wrangler`; run it with `pnpm exec wrangler` | 233 MB | yes |
| [cloudflared](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/) | Cloudflare Tunnel | 39 MB | yes |
| [gcloud](https://cloud.google.com/sdk/docs) | Google Cloud SDK (`gcloud`, `gsutil`, `bq`) | 522 MB | |
| **Databases** | | | |
| [mongosh](https://www.mongodb.com/docs/mongodb-shell/) | MongoDB Shell | 286 MB | |
| [mysql](https://dev.mysql.com/doc/refman/en/mysql.html) | MySQL client (`mysql`, `mysqldump`) from conda-forge, without the server (plain `mysql` in mise is the 2 GB server) | 256 MB | |
| [postgres](https://www.postgresql.org/docs/current/app-psql.html) | PostgreSQL client tools (`psql`, `pg_dump`, `pg_restore`) from conda-forge. The package includes the server too; run databases in Docker | 155 MB | |
| [sqlite](https://sqlite.org/cli.html) | SQLite shell (`sqlite3`) from conda-forge | 21 MB | |
| **Editor settings** | | | |
| [vim-config](#editor-settings) | Links `~/.vimrc` to this repo | <1 MB | |
| [vscode-config](#editor-settings) | Links VS Code's `settings.json` to this repo (macOS and Windows) and installs its extensions (macOS, Windows, and inside WSL) | <1 MB | |
| **Git** | | | |
| [gh](https://cli.github.com) | GitHub CLI | 41 MB | yes |
| [glab](https://gitlab.com/gitlab-org/cli) | GitLab CLI | 57 MB | |
| **Infrastructure** | | | |
| [kubectl](https://kubernetes.io/docs/reference/kubectl/) | Kubernetes CLI | 59 MB | |
| [terraform](https://developer.hashicorp.com/terraform) | Infrastructure as code | 124 MB | |
| **Languages** | | | |
| [go](https://go.dev) | Go toolchain | 283 MB | yes |
| [java](https://adoptium.net) | Temurin JDK 25 LTS | 303 MB | |
| [node](https://nodejs.org) | Node.js LTS | 232 MB | yes |
| [rust](https://www.rust-lang.org) | Rust stable with rustfmt and clippy, without the offline docs (the docs would add about 930 MB) | 645 MB | |
| **Package managers** | | | |
| [pnpm](https://pnpm.io) | Node package manager | 66 MB | yes |
| [uv](https://docs.astral.sh/uv/) | Python packages and versions | 39 MB | yes |

Sizes are measured installs on Linux x64. The defaults come to about 1.6 GB; everything is about 4.7 GB. The checklist shows the same sizes and a running total.

## New machine

No clone needed. Run one line:

**macOS / Linux / WSL**

```sh
curl -fsSL https://workstation.yeoyujie.workers.dev | bash
```

**Windows (PowerShell)**

```powershell
irm https://workstation.yeoyujie.workers.dev | iex
```

The short URL is a [Cloudflare Worker](worker/src/index.ts) that redirects to the script on GitHub `main`: PowerShell gets `install.ps1`, everything else gets `install.sh`. If it's ever unreachable, use GitHub directly; the installers are the same:

```sh
curl -fsSL https://raw.githubusercontent.com/yeoyujie/workstation/main/install.sh | bash
irm https://raw.githubusercontent.com/yeoyujie/workstation/main/install.ps1 | iex
```

Needs `git`, which fetches this repo (on Windows the installer installs Git through winget if it's missing). To install from a fork, set `WORKSTATION_REPO` to its git URL first.

### How it works

```mermaid
flowchart TD
    A["curl -fsSL https://workstation.yeoyujie.workers.dev | bash<br/>irm https://workstation.yeoyujie.workers.dev | iex"] --> W{{"Cloudflare Worker<br/>PowerShell gets install.ps1, anything else install.sh"}}
    W -- "302 redirect" --> S["install.sh / install.ps1<br/>from GitHub main"]
    S --> C["Checklist: tick modules<br/>(read from a throwaway clone)"]
    C --> M["Install mise, or update it on a re-run"]
    M --> B["mise bootstrap --from github.com/yeoyujie/workstation"]
    B --> R["mise's own checkout of this repo<br/>~/.config/mise links to its .config/mise"]
    B --> T["Packages, shell activation<br/>and the tools of the ticked modules"]
```

The installer:

1. Opens the [checklist](#choosing-tools), reading the module list from a throwaway copy of the repo
2. Installs mise (`mise.run` on macOS/Linux, `winget` on Windows), or updates it on a re-run
3. Moves any other `~/.config/mise` (your own folder, or a link to somewhere else) aside to `~/.config/mise.bak.<time>`
4. On Windows, adds mise activation to the PowerShell `$PROFILE` (mise bootstrap's shell activation covers bash, zsh and fish only)
5. If a ticked [editor module](#editor-settings) would replace a file you already have (say your own `~/.vimrc`), moves that file aside to `<file>.bak.<time>`
6. Runs `mise bootstrap --from https://github.com/yeoyujie/workstation.git --config-dir .config/mise`, which:
   - keeps its own checkout of this repo in `~/.local/share/mise/bootstrap-repo` (Windows: mise's data folder) and links `~/.config/mise` to its `.config/mise`, so it becomes the global config
   - installs `[bootstrap.packages]` of the ticked modules (Docker Desktop on macOS and Windows), then runs their install hooks (Docker Engine on Linux)
   - applies the `[dotfiles]` line edits and `[bootstrap.mise_shell_activate]`: puts `~/.local/bin` on `PATH`, makes `~/.bash_profile` load `~/.profile` (Ubuntu/Debian login shells skip `~/.profile` once a `~/.bash_profile` exists), and adds mise activation to the bash and zsh startup files. mise asks before editing them.
   - links the files of the ticked [editor modules](#editor-settings)
   - installs the tools of the modules you ticked

It is safe to re-run, and it fast-forwards mise's checkout first, so re-running the same line is also how you apply new commits. If it stops partway, for example on a network error, run the same line again: your checklist choice is kept. Then check the machine with `mise run doctor`.

**Changing the config:** the one line is the only way to install. Clone or fork the repo only to change it: push your change, then run the line (with `WORKSTATION_REPO` set to your fork) or `mise bootstrap --update` on each machine. For a change on one machine only, see [config.local.toml](#how-it-handles-different-machines).

## Choosing tools

Run the installer in a terminal and it opens a checklist, with this machine's modules ticked (the defaults on a new machine):

```text
Pick tools (d resets to the defaults)
        Tool            Size  What
AI coding agents
  > [x] claude        303 MB  Claude Code
    [x] codex         484 MB  OpenAI Codex CLI
Apps
    [x] docker-desktop        Docker Desktop with the docker CLI and Compose (not measured)
Cloud CLIs
    [ ] aws-cli       293 MB  AWS CLI
    [ ] azure-cli     389 MB  Azure CLI, installed from PyPI with uv
    [x] cf            233 MB  Cloudflare CLI (cf), plus the Node.js it runs on
...
Selected: 10 modules, about 1.6 GB
up/down move  space toggle  a all/none  d defaults  enter install  q quit
```

`j`/`k` also move. Skip the checklist with an option, passed after `bash -s --`:

```sh
curl -fsSL https://workstation.yeoyujie.workers.dev | bash -s -- --yes
  --yes        # keep this machine's modules (also what happens when not run in a terminal)
  --defaults   # the defaults, and follow them as they change
  --all        # every module
  --none       # no modules: just mise and the shell setup
  --modules go,node,gh   # exactly these modules
```

PowerShell takes `-Yes`, `-Defaults`, `-All`, `-None` or `-Modules go,node,gh`: `& ([scriptblock]::Create((irm https://workstation.yeoyujie.workers.dev))) -Defaults`.

The choice is stored the way mise selects modules, as `env = [...]`:

- `.config/mise/miserc.toml` (committed) lists the defaults.
- `.config/mise/miserc.local.toml` (per machine, ignored by git) holds a machine's own list and overrides the defaults; `env = []` means no modules. If you pick exactly the defaults, the installer leaves `env` out of this file, so the machine picks up changes to the defaults.

mise reads these files on every run, so `mise install` and `mise bootstrap --update` use the same modules. To change a machine's modules, re-run the install line, or edit `miserc.local.toml` by hand. Unticking a module stops managing its tools but leaves them on disk; `mise prune` removes them.

To add a tool, create `.config/mise/config.<name>.toml` with `[tools]` and a first line `# Section | description | size`; the checklist lists it automatically. For a tool that only some systems can use, add them as a fourth field, such as `| macos windows` or `| linux` (WSL counts as Linux), and the checklist hides it on the others. Add the name to `miserc.toml` to make it a default. The first-line comment only feeds the checklist's display.

## Day to day

```sh
mise bootstrap --update --self-update   # update mise, then pull new commits and apply them
mise bootstrap --upgrade    # upgrade everything: tools, and apps from Homebrew, WinGet and Scoop
mise up                     # upgrade only the tools
mise ls                     # what's installed
mise run doctor             # check Docker and the GitHub login
mise doctor                 # diagnose mise itself
# or re-run the install line, which also updates mise, to change your tools in the checklist
```

On Windows, winget installed mise, and mise won't update itself there. Update it with winget instead:

```powershell
winget upgrade jdx.mise; mise bootstrap --update
```

The same goes for a mise you installed with Homebrew or apt: `--self-update` stops and tells you to use that package manager (`brew upgrade mise`), then run `mise bootstrap --update`.

## How it handles different machines

- **Which tools:** each machine ticks its modules; `miserc.toml` sets what a new machine starts with. The tools here are meant to work on all three OSes; gcloud on native Windows is untested.
- **One OS only:** `foo = { version = "latest", os = ["macos"] }` (also `linux`, `windows`, `unix`, `macos/arm64`).
- **One machine only** (e.g. work laptop): `~/.config/mise/config.local.toml`. It lands in the checkout's `.config/mise` through the link, is ignored by git, and overrides the shared config.

## The short URL

`worker/` holds the Worker behind `workstation.yeoyujie.workers.dev`. It keeps no copy of the scripts, only redirects to them on GitHub `main`, so a merged change is live without a deploy. CI runs its tests and a dry-run build on every pull request. Only a change to `worker/` itself needs a deploy, done by hand:

```sh
cd worker && npm ci && npx cf auth login && npm run deploy
```

## Notes

- Claude Code's self-updater is disabled (`DISABLE_AUTOUPDATER=1`) because mise manages its version. Upgrade with `mise up claude`. That variable also stops Claude Code's plugin auto-update, so `FORCE_AUTOUPDATE_PLUGINS=1` turns it back on for plugin marketplaces that have auto-update enabled.
- The config needs mise 2026.12.10 or newer (`min_version`). Older versions stop with upgrade instructions.
- `arke` and `rustyfiles` need Scoop, which the installer adds when you tick either one. Scoop won't install from an administrator PowerShell, so use a normal one.
- Tools mise installs come first on `PATH`, ahead of copies installed another way (for example `/usr/local/go`, `fnm`).

## Agent plugins

The `agent-plugins` module sets up my Claude Code and Codex plugins and skills from `yeoyujie/agent-plugins`. That repo is private, so for anyone else the module installs its tools and skips the rest. Tick `claude` or `codex` too.

On a new machine, log in to GitHub after the install, then run it. The first run opens a second checklist, to pick plugins and skills for that machine:

```sh
gh auth login
mise run agent-plugins
mise run agent-plugins --choose
```

## Editor settings

The `vim-config` and `vscode-config` modules use mise's [`[dotfiles]`](https://mise.jdx.dev/dotfiles.html). The files live in [`.config/mise/dotfiles/`](.config/mise/dotfiles), and each target becomes a link to mise's checkout of this repo. They only set up the settings; on a new machine, tick the [`vim`](#tools) and [`vscode`](#tools) app modules too, which install the programs:

| Module | File in the repo | Linked to |
|---|---|---|
| vim-config | `dotfiles/vimrc` | `~/.vimrc` |
| vscode-config | `dotfiles/vscode/settings.json` | `~/Library/Application Support/Code/User/` (macOS), `%APPDATA%\Code\User\` (Windows) |

The `vscode-config` module also installs the extensions listed in [`dotfiles/vscode/extensions.txt`](.config/mise/dotfiles/vscode/extensions.txt) that VS Code doesn't have yet, Monokai Pro included, on every `mise bootstrap` and `mise dot apply`: on macOS and Windows when VS Code is installed, and inside WSL for the lines marked `wsl`. Add a line to install one everywhere; removing a line doesn't uninstall it.

- **Edits land in the checkout.** VS Code rewrites `settings.json` when you change a setting, and with a link that change is in mise's checkout. Commit it from there (`cd ~/.local/share/mise/bootstrap-repo`), or `mise bootstrap --update` can't fast-forward.
- **Windows links only with Developer Mode.** Without it, mise copies the files instead, and changes you make in VS Code stay in that copy until you put them in the repo yourself. To switch to links, turn on Developer Mode and mise's `dotfiles.windows_symlinks` setting, then run `mise dot apply --force`.
- **No VS Code on Linux/WSL.** On WSL, VS Code runs on Windows and reads the Windows files, so tick `vscode` and `vscode-config` in `install.ps1`. Language tools (Python, Ruff, ty, Go, Prettier) run inside WSL, though, so tick `vscode-config` in WSL too: it installs the lines marked `wsl` in `extensions.txt` through the VS Code server's own CLI, which downloads the Linux builds. Open a WSL folder in VS Code once first, so the server exists.
- **Vim plugins** come from vim-plug. On a new machine the vimrc downloads vim-plug and installs the plugins, the fzf program and the `monokai_pro` colour scheme on first start (needs `curl` and `git`). Update them with `:PlugUpdate`; `:PlugClean` removes plugins no longer listed. If fzf is missing on Windows, run `powershell -ExecutionPolicy Bypass -File $HOME\.vim\plugged\fzf\install.ps1`.

## Docker

There are two modules, and the checklist shows only the one for your system:

| System | Module | Installs |
|---|---|---|
| macOS | `docker-desktop` | Docker Desktop, through Homebrew |
| Windows | `docker-desktop` | Docker Desktop, through WinGet |
| Linux, including WSL | `docker-engine` | Docker Engine, through [Docker's official script](https://docs.docker.com/engine/install/ubuntu/#install-using-the-convenience-script) |

On Linux:

- **Distros:** the script supports Ubuntu, Debian, Fedora and [a few others](https://docs.docker.com/engine/install/). Elsewhere, such as on Arch, the module prints a link to the manual steps.
- **Already have Docker?** The module leaves it alone. In WSL that includes Docker Desktop, once this distro is turned on under *Settings > Resources > WSL integration*. If you plan to use Docker Desktop in WSL, set it up before running the installer or untick `docker-engine`: Docker says to [use only one of them](https://docs.docker.com/desktop/features/wsl/#turn-on-docker-desktop-wsl-2) in a distro.
- **In WSL,** the script recommends Docker Desktop and waits 20 seconds; let it carry on. Docker Engine needs systemd to start by itself, which new Ubuntu distros turn on by default.
- **No `sudo`:** the module adds you to the `docker` group. Log out and back in (in WSL, run `wsl --shutdown` in PowerShell) for it to work. The group gives [root-level access](https://docs.docker.com/engine/security/#docker-daemon-attack-surface) to the machine.
- **Updates** come with your system's, such as `sudo apt upgrade`.
- **Docker Desktop** also runs on Linux, but it isn't in Docker's apt or dnf repositories, so [download it from Docker](https://docs.docker.com/desktop/setup/install/linux/) if you want it.
