# workstation

My dev machine setup, managed with [mise](https://mise.jdx.dev). One config, three platforms: macOS, Linux/WSL and Windows.

## Tools

| Tool | What |
|---|---|
| [go](https://go.dev) | Go toolchain |
| [rust](https://www.rust-lang.org) | Rust stable toolchain (rustc, cargo) via rustup |
| [java](https://adoptium.net) | Temurin JDK 25 (LTS) |
| [node](https://nodejs.org) | Node.js LTS; also runs `cf` |
| [uv](https://docs.astral.sh/uv/) | Python packages and versions |
| [pnpm](https://pnpm.io) | Node package manager |
| [gh](https://cli.github.com) | GitHub CLI |
| [aws-cli](https://aws.amazon.com/cli/) | AWS CLI v2 (`aws`) |
| [azure-cli](https://learn.microsoft.com/cli/azure/) | Azure CLI (`az`) |
| [gcloud](https://cloud.google.com/sdk/docs) | Google Cloud SDK (`gcloud`, `gsutil`, `bq`) |
| [kubectl](https://kubernetes.io/docs/reference/kubectl/) | Kubernetes CLI |
| [terraform](https://developer.hashicorp.com/terraform) | Infrastructure as code |
| [cloudflared](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/) | Cloudflare Tunnel |
| [cf](https://www.npmjs.com/package/cf) | Cloudflare CLI (`npm:cf`; plain `cf` in mise is Cloud Foundry). Projects still on Wrangler pin their own `wrangler`; run it with `pnpm exec wrangler` |
| [codex](https://github.com/openai/codex) | OpenAI coding agent |
| [claude](https://docs.anthropic.com/en/docs/claude-code) | Claude Code |
| Docker Desktop | macOS (Homebrew cask) and Windows (WinGet) only; see [Docker](#docker) |

All defined in [`.config/mise/config.toml`](.config/mise/config.toml).

## New machine

No clone needed. Run one line:

**macOS / Linux / WSL**

```sh
curl -fsSL https://raw.githubusercontent.com/yeoyujie/workstation/main/install.sh | bash
```

**Windows (PowerShell)**

```powershell
irm https://raw.githubusercontent.com/yeoyujie/workstation/main/install.ps1 | iex
```

Needs `git` (mise uses it to fetch this repo). To install from a fork, set `WORKSTATION_REPO` to its git URL first.

> WSL and Windows are separate machines as far as mise is concerned. Run the first line inside WSL and the second on Windows if you want the tools in both.

The installer:

1. Installs mise (`mise.run` on macOS/Linux, `winget` on Windows)
2. Moves any existing `~/.config/mise` aside to `~/.config/mise.bak.<time>`
3. Adds mise activation to `~/.bashrc` (and `~/.zshrc` if zsh is installed) or the PowerShell `$PROFILE`, using mise's full path. Bootstrap's own shell setup isn't used: it creates `~/.bash_profile`, which stops Ubuntu and WSL login shells from reading `~/.profile`.
4. Runs `mise bootstrap --from https://github.com/yeoyujie/workstation.git --config-dir .config/mise`, which:
   - keeps its own checkout of this repo in `~/.local/share/mise/bootstrap-repo` (Windows: mise's data folder) and links `~/.config/mise` to its `.config/mise`, so it becomes the global config
   - installs `[bootstrap.packages]` (Docker Desktop on macOS and Windows)
   - installs every tool in `[tools]`

It is safe to re-run, and it fast-forwards mise's checkout first, so re-running the same line is also how you apply new commits. Then check the machine with `mise run doctor`.

**Editing the config:** clone the repo and run `./install.sh` (or `install.ps1`) from the clone. The machine then uses your clone instead of mise's checkout, so local edits apply straight away; commit and push them to reach other machines.

## Day to day

```sh
mise use -g <tool>@latest   # add a tool (writes into the checkout through the link; commit it from a clone)
mise up                     # upgrade everything
mise ls                     # what's installed
mise run doctor             # check Docker and the GitHub login
mise doctor                 # diagnose mise itself
mise bootstrap --update     # pull new commits and apply them
```

## How it handles different machines

- **Same tool everywhere:** put it in `[tools]`. Every tool here supports all three OSes.
- **One OS only:** `foo = { version = "latest", os = ["macos"] }` (also `linux`, `windows`, `unix`, `macos/arm64`).
- **One machine only** (e.g. work laptop): `~/.config/mise/config.local.toml`. It lands in the checkout's `.config/mise` through the link, is ignored by git, and overrides the shared config.

## Notes

- Claude Code's self-updater is disabled (`DISABLE_AUTOUPDATER=1`) because mise manages its version. Upgrade with `mise up claude`.
- The config needs mise 2026.12.10 or newer (`min_version`). Older versions stop with upgrade instructions.
- Tools mise installs come first on `PATH`, ahead of copies installed another way (for example `/usr/local/go`, `fnm`).

## Docker

Docker Desktop is installed on macOS and Windows and includes the `docker` CLI and Compose. Linux/WSL is deliberately left out:

- **WSL:** use Docker Desktop on Windows and turn on this distro under *Settings > Resources > WSL integration*. A second engine inside the distro would clash with it.
- **Native Linux:** install Docker Engine from [docs.docker.com/engine/install](https://docs.docker.com/engine/install/).
