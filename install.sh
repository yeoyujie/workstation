#!/usr/bin/env bash
# Set up this machine from the workstation repo on macOS, Linux or WSL. No clone needed:
#   curl -fsSL https://raw.githubusercontent.com/yeoyujie/workstation/main/install.sh | bash
# Installs mise, then `mise bootstrap --from` the repo, which keeps its own checkout, links
# ~/.config/mise into it and installs packages and tools; this script adds shell activation.
# Safe to re-run; it also picks up new commits (fast-forward only).
set -euo pipefail
{ # Braces make bash read the whole script before running any of it, so curl | bash can't run half.

REPO_URL="${WORKSTATION_REPO:-https://github.com/yeoyujie/workstation.git}"   # or a fork
MISE_BIN="$HOME/.local/bin/mise"
CONFIG_DIR="${MISE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/mise}"

info() { printf '\033[1;34m==>\033[0m %s\n' "$1"; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$1" >&2; exit 1; }
has_tty() { (: </dev/tty) 2>/dev/null; }

# --- Which checkout to bootstrap from, before changing anything:
#     1. run from a clone (to edit the config): that clone
#     2. already set up: the checkout ~/.config/mise links into (mise's own, or your clone)
#     3. new machine: none yet; bootstrap fetches its own
checkout_of() { git -C "$1" rev-parse --show-toplevel 2>/dev/null; }
REPO=""
self="${BASH_SOURCE[0]:-}"
if [ -n "$self" ] && [ -f "$self" ] && [ -f "$(dirname "$self")/.config/mise/config.toml" ]; then
  REPO="$(checkout_of "$(dirname "$self")")" || die "$(dirname "$self") is not a git clone; use the curl | bash install instead"
elif [ -L "$CONFIG_DIR" ] && [ -f "$CONFIG_DIR/config.toml" ]; then
  REPO="$(checkout_of "$(cd -P "$CONFIG_DIR" && pwd)")" || REPO=""
fi
if [ -n "$REPO" ]; then
  ORIGIN="$(git -C "$REPO" remote get-url origin)" || die "$REPO has no origin remote"
  from_dir=(--from-dir "$REPO")
else
  command -v git >/dev/null 2>&1 || die "git is needed: install it, then run this again"
  ORIGIN="$REPO_URL"
  from_dir=()
fi

# --- 1. Install mise
if command -v mise >/dev/null 2>&1; then
  MISE_BIN="$(command -v mise)"
  info "mise already installed: $("$MISE_BIN" --version)"
elif [ -x "$MISE_BIN" ]; then
  info "mise already installed: $("$MISE_BIN" --version)"
else
  info "Installing mise"
  curl -fsSL https://mise.run | sh
fi

# --- 2. bootstrap needs ~/.config/mise to be missing, empty, or already the link it makes.
#     Move any other existing config aside.
if [ -L "$CONFIG_DIR" ]; then
  :
elif [ -d "$CONFIG_DIR" ] && [ -n "$(ls -A "$CONFIG_DIR")" ]; then
  backup="$CONFIG_DIR.bak.$(date +%Y%m%d%H%M%S)"
  info "Moving existing $CONFIG_DIR to $backup"
  mv "$CONFIG_DIR" "$backup"
fi

# --- 3. Activate mise in interactive shells, by full path: on Ubuntu, ~/.profile sources ~/.bashrc
#     before it adds ~/.local/bin to PATH. Not left to bootstrap, whose bash setup creates
#     ~/.bash_profile, and that hides ~/.profile from login shells.
add_activation() {
  local rc="$1" shell="$2"
  if [ -f "$rc" ] && grep -qF 'mise activate' "$rc"; then
    info "mise already activated in $rc"
    return
  fi
  printf '\n# mise (added by workstation/install.sh)\neval "$(%s activate %s)"\n' "$MISE_BIN" "$shell" >>"$rc"
  info "Added mise activation to $rc"
}

add_activation "$HOME/.bashrc" bash
if command -v zsh >/dev/null 2>&1; then
  add_activation "${ZDOTDIR:-$HOME}/.zshrc" zsh
fi

# --- 4. Bootstrap: packages and tools. A new machine gets mise's own checkout of the repo;
#     otherwise --from-dir reuses the checkout found above.
info "Bootstrapping (packages and tools)"
bootstrap=("$MISE_BIN" bootstrap --from "$ORIGIN" ${from_dir[@]+"${from_dir[@]}"} --config-dir .config/mise --update)
# Under curl | bash, stdin is the script, so mise's prompts read from the terminal.
if has_tty; then "${bootstrap[@]}" </dev/tty; else "${bootstrap[@]}"; fi

info "Done. Open a new shell (or run: exec \$SHELL), then check with: mise run doctor"
exit
}
