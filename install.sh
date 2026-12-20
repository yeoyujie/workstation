#!/usr/bin/env bash
# Set up this machine from the workstation repo on macOS, Linux or WSL. No clone needed:
#   curl -fsSL https://raw.githubusercontent.com/yeoyujie/workstation/main/install.sh | bash
# Installs mise, lets you pick tools (mise modules) from a checklist, then `mise bootstrap --from`
# the repo, which keeps its own checkout, links ~/.config/mise into it and installs packages, shell
# activation and tools. Safe to re-run; it also picks up new commits (fast-forward only).
set -euo pipefail
{ # Braces make bash read the whole script before running any of it, so curl | bash can't run half.

REPO_URL="${WORKSTATION_REPO:-https://github.com/yeoyujie/workstation.git}"   # or a fork
MISE_BIN="$HOME/.local/bin/mise"
CONFIG_DIR="${MISE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/mise}"

info() { printf '\033[1;34m==>\033[0m %s\n' "$1"; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$1" >&2; exit 1; }
has_tty() { (: </dev/tty) 2>/dev/null; }

# --- Which checkout the module list comes from, before changing anything:
#     1. run from a clone (to edit the config): that clone
#     2. already set up: the checkout ~/.config/mise links into (mise's own, or your clone)
#     3. new machine: a throwaway copy, only to draw the checklist; bootstrap fetches its own
checkout_of() { git -C "$1" rev-parse --show-toplevel 2>/dev/null; }
REPO="" ORIGIN="" TMP=""
self="${BASH_SOURCE[0]:-}"
if [ -n "$self" ] && [ -f "$self" ] && [ -f "$(dirname "$self")/.config/mise/miserc.toml" ]; then
  REPO="$(checkout_of "$(dirname "$self")")" || die "$(dirname "$self") is not a git clone; use the curl | bash install instead"
elif [ -L "$CONFIG_DIR" ] && [ -f "$CONFIG_DIR/miserc.toml" ]; then
  REPO="$(checkout_of "$(cd -P "$CONFIG_DIR" && pwd)")" || REPO=""
fi
if [ -n "$REPO" ]; then
  ORIGIN="$(git -C "$REPO" remote get-url origin)" || die "$REPO has no origin remote"
  git -C "$REPO" pull --ff-only -q 2>/dev/null || info "Could not update $REPO; using it as is"
  REPO_CONFIG="$REPO/.config/mise"
else
  command -v git >/dev/null 2>&1 || die "git is needed: install it, then run this again"
  ORIGIN="$REPO_URL"
  TMP="$(mktemp -d)"
  trap 'rm -rf "$TMP"' EXIT
  git clone -q --depth 1 "$REPO_URL" "$TMP/repo" || die "could not read $REPO_URL"
  REPO_CONFIG="$TMP/repo/.config/mise"
fi
DEFAULTS="$REPO_CONFIG/miserc.toml"      # shared default modules (`env`), committed
MISERC="$REPO_CONFIG/miserc.local.toml"   # this machine's own choice (`env`), ignored by git

usage() {
  cat <<EOF
Usage: curl -fsSL https://raw.githubusercontent.com/yeoyujie/workstation/main/install.sh | bash -s -- [option]
   or: ./install.sh [option]           (from a clone, to edit the config)
Options: --yes | --defaults | --all | --none

Every tool is a mise module (.config/mise/config.<name>.toml). The defaults are listed in
.config/mise/miserc.toml; a machine that picks something else keeps its own list in
miserc.local.toml. With no options in a terminal, a checklist opens with this machine's modules
ticked:
  up/down or j/k  move      space  toggle      a  all/none      enter  install      q  quit

  -y, --yes     no checklist: keep this machine's modules (also when not run in a terminal)
  --defaults    no checklist: the default modules, and follow them as they change
  --all         no checklist: every module
  --none        no checklist: no modules (mise and shell setup only)
  -h, --help    show this help
EOF
}

# --- What can be installed: config.<name>.toml, line 1 "# Section | description | size".
#     Display only: these comments never decide what gets installed.
names=() sections=() descs=() sizes=()
trim() { local v="$1"; v="${v#"${v%%[![:space:]]*}"}"; printf '%s' "${v%"${v##*[![:space:]]}"}"; }

for f in "$REPO_CONFIG"/config.*.toml; do
  [ -e "$f" ] || continue
  name="${f##*/config.}"
  name="${name%.toml}"
  [[ "$name" == *local* ]] && continue
  IFS='|' read -r msection mdesc msize <<<"$(sed -n '1s/^# *//p' "$f")"
  names+=("$name"); sections+=("$(trim "$msection")"); descs+=("$(trim "$mdesc")"); sizes+=("$(trim "$msize")")
done

# Display order: sections alphabetically. The cursor moves through `order`.
rows=() order=()
while IFS= read -r s; do
  rows+=("h:$s")
  for j in "${!names[@]}"; do
    if [ "${sections[$j]}" = "$s" ]; then rows+=("t:$j"); order+=("$j"); fi
  done
done < <(printf '%s\n' "${sections[@]}" | LC_ALL=C sort -fu)

# `env` from a miserc file, one module per line. Exit status 1 when the file has no env key.
read_env() {
  [ -f "$1" ] && grep -q '^env *=' "$1" || return 1
  sed -n 's/^env *= *//p' "$1" | tr -d '[]" ' | tr ',' '\n' | sed '/^$/d'
}
defaults="$(read_env "$DEFAULTS" || true)"
# This machine's modules: its own env if it set one (even an empty one), else the defaults.
current="$(read_env "$MISERC")" || current="$defaults"

ticked=()
for i in "${!names[@]}"; do
  if grep -qxF -- "${names[$i]}" <<<"$current"; then ticked[i]=1; else ticked[i]=0; fi
done
set_all() { for i in "${!names[@]}"; do ticked[i]=$1; done; }
set_defaults() {
  for i in "${!names[@]}"; do
    if grep -qxF -- "${names[$i]}" <<<"$defaults"; then ticked[i]=1; else ticked[i]=0; fi
  done
}

# "Selected: 10 modules, about 1.6 GB" (sizes in MB, 1 GB = 1024 MB).
selected_summary() {
  local i mods=0 mb=0 noun=modules
  for i in "${!names[@]}"; do
    [ "${ticked[$i]}" = 1 ] || continue
    mods=$((mods + 1))
    [[ "${sizes[$i]}" =~ ^([0-9]+)\ MB$ ]] && mb=$((mb + BASH_REMATCH[1]))
  done
  [ "$mods" = 1 ] && noun=module
  if [ "$mb" -ge 1024 ]; then
    printf 'Selected: %d %s, about %d.%d GB' "$mods" "$noun" $((mb / 1024)) $(((mb % 1024) * 10 / 1024))
  else
    printf 'Selected: %d %s, about %d MB' "$mods" "$noun" "$mb"
  fi
}

# --- Checklist: drawn on the terminal, keys read from it.
pick() {
  [ ${#order[@]} -gt 0 ] || return 0
  local n=${#order[@]} cur=0 key rest i row cols lines mark line old all
  cols=$(tput cols 2>/dev/null </dev/tty || echo 80)
  lines=$((${#rows[@]} + 4))
  exec 3<>/dev/tty
  old=$(stty -g <&3)
  trap 'stty "$old" <&3; printf "\033[?25h" >&3; exit 130' INT TERM
  stty -echo -icanon min 1 time 0 <&3
  printf '\033[?25l' >&3

  draw() {
    [ "${1:-}" = redraw ] && printf '\033[%dA' "$lines" >&3
    printf '\033[2K\033[1mPick tools\033[0m (d resets to the defaults)\n' >&3
    printf '\033[2K\033[2m        %-12s %7s  %s\033[0m\n' "Tool" "Size" "What" >&3
    for row in "${rows[@]}"; do
      if [ "${row:0:2}" = h: ]; then
        printf '\033[2K\033[1;36m%s\033[0m\n' "${row:2}" >&3
        continue
      fi
      i="${row:2}"
      if [ "${ticked[$i]}" = 1 ]; then mark='[x]'; else mark='[ ]'; fi
      line=$(printf '%s %-12s %7s  %s' "$mark" "${names[$i]}" "${sizes[$i]}" "${descs[$i]}")
      line="${line:0:$((cols - 5))}"
      if [ "$i" = "${order[$cur]}" ]; then
        printf '\033[2K\033[7m  > %s\033[0m\n' "$line" >&3
      else
        printf '\033[2K    %s\n' "$line" >&3
      fi
    done
    printf '\033[2K\033[1m%s\033[0m\n' "$(selected_summary)" >&3
    printf '\033[2K\033[2mup/down move  space toggle  a all/none  d defaults  enter install  q quit\033[0m\n' >&3
  }

  draw
  while :; do
    IFS= read -rsn1 key <&3 || key=q
    case "$key" in
      $'\033')
        rest=""
        IFS= read -rsn2 -t 1 rest <&3 || true
        case "$rest" in
          '[A' | 'OA') cur=$(((cur - 1 + n) % n)) ;;
          '[B' | 'OB') cur=$(((cur + 1) % n)) ;;
        esac
        ;;
      k) cur=$(((cur - 1 + n) % n)) ;;
      j) cur=$(((cur + 1) % n)) ;;
      ' ') i="${order[$cur]}"; ticked[i]=$((1 - ticked[i])) ;;
      a)
        all=1
        for i in "${!names[@]}"; do [ "${ticked[$i]}" = 1 ] || all=0; done
        set_all $((1 - all))
        ;;
      d) set_defaults ;;
      '') break ;;
      q)
        stty "$old" <&3
        printf '\033[?25h' >&3
        die "cancelled, nothing changed"
        ;;
    esac
    draw redraw
  done
  stty "$old" <&3
  printf '\033[?25h' >&3
  trap - INT TERM
  exec 3>&-
}

# --- 0. Decide which modules to install, before changing anything.
mode=""
while [ $# -gt 0 ]; do
  case "$1" in
    -y | --yes) mode=keep ;;
    --defaults) mode=defaults ;;
    --all) mode=all ;;
    --none) mode=none ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; die "unknown option: $1" ;;
  esac
  shift
done
if [ -z "$mode" ]; then
  if [ -t 1 ] && has_tty; then mode=pick; else mode=keep; fi
fi
case "$mode" in
  defaults) set_defaults ;;
  all) set_all 1 ;;
  none) set_all 0 ;;
  pick) pick ;;
esac

chosen=()
for i in "${order[@]}"; do
  if [ "${ticked[$i]}" = 1 ]; then chosen+=("${names[$i]}"); fi
done

# Record the choice in miserc.local.toml, keeping any other keys in the file. The same set as the
# defaults stores no env, so this machine follows miserc.toml when the defaults change.
same_as_defaults=1
for i in "${!names[@]}"; do
  grep -qxF -- "${names[$i]}" <<<"$defaults" && want=1 || want=0
  [ "${ticked[$i]}" = "$want" ] || same_as_defaults=0
done
others=""
[ -f "$MISERC" ] && others="$(grep -v '^env *=' "$MISERC" || true)"
if [ "$same_as_defaults" = 1 ] && [ -z "$others" ]; then
  rm -f "$MISERC"
else
  {
    if [ "$same_as_defaults" = 0 ]; then
      list=""
      for name in ${chosen[@]+"${chosen[@]}"}; do list="$list${list:+, }\"$name\""; done
      printf 'env = [%s]\n' "$list"
    fi
    if [ -n "$others" ]; then printf '%s\n' "$others"; fi
  } >"$MISERC"
fi
# mise reads miserc.local.toml at startup, before bootstrap links the config on a first run,
# so pass the same choice for this run too.
MISE_ENV="$(IFS=,; echo "${chosen[*]:-}")"
export MISE_ENV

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
#     Move any other existing config aside (older versions of this script linked only config.toml).
if [ -L "$CONFIG_DIR" ]; then
  :
elif [ -d "$CONFIG_DIR" ] && [ -n "$(ls -A "$CONFIG_DIR")" ]; then
  backup="$CONFIG_DIR.bak.$(date +%Y%m%d%H%M%S)"
  info "Moving existing $CONFIG_DIR to $backup"
  mv "$CONFIG_DIR" "$backup"
fi

# --- 3. Bootstrap: packages, dotfile edits, shell activation and tools. A new machine gets mise's
#     own checkout of the repo; otherwise --from-dir reuses the checkout found above.
info "Installing modules: ${chosen[*]:-none} ($(selected_summary | sed 's/^Selected: //'))"
from_dir=()
[ -z "$TMP" ] && from_dir=(--from-dir "$REPO")
bootstrap=("$MISE_BIN" bootstrap --from "$ORIGIN" ${from_dir[@]+"${from_dir[@]}"} --config-dir .config/mise --update)
# mise asks before editing shell files; under curl | bash, stdin is the script, so answer from the terminal.
if has_tty; then "${bootstrap[@]}" </dev/tty; else "${bootstrap[@]}"; fi

# A new machine's choice was written to the throwaway copy: move it into the real config.
if [ -n "$TMP" ] && [ -f "$MISERC" ]; then cp "$MISERC" "$CONFIG_DIR/miserc.local.toml"; fi

info "Done. Open a new shell (or run: exec \$SHELL), then check with: mise run doctor"
info "Unticked a module? Its tools stay on disk until you run: mise prune"
exit
}
