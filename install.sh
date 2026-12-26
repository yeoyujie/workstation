#!/usr/bin/env bash
# Set up macOS, Linux or WSL: curl -fsSL https://workstation.yeoyujie.workers.dev | bash
# Safe to re-run.
set -euo pipefail
{ # Braces make bash read the whole script before running any of it, so curl | bash can't run half.

REPO_URL="${WORKSTATION_REPO:-https://github.com/yeoyujie/workstation.git}"   # or a fork
MISE_BIN="$HOME/.local/bin/mise"
CONFIG_DIR="${MISE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/mise}"

info() { printf '\033[1;34m==>\033[0m %s\n' "$1"; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$1" >&2; exit 1; }
has_tty() { (: </dev/tty) 2>/dev/null; }

# --- Read the module list from a throwaway copy; mise keeps its own checkout
CHECKOUT="${MISE_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/mise}/bootstrap-repo"
real_dir() { (cd -P "$1" 2>/dev/null && pwd); }
is_set_up() { [ -L "$CONFIG_DIR" ] && [ "$(real_dir "$CONFIG_DIR")" = "$(real_dir "$CHECKOUT/.config/mise")" ]; }
command -v git >/dev/null 2>&1 || die "git is needed: install it, then run this again"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
git clone -q --depth 1 "$REPO_URL" "$TMP/repo" || die "could not read $REPO_URL"
DEFAULTS="$TMP/repo/.config/mise/miserc.toml"   # shared default modules (`env`), committed
MISERC="$TMP/miserc.local.toml"                 # this run's choice, saved into the config at the end
# This machine's own choice (`env`) from an earlier run, ignored by git.
SAVED=""
is_set_up && SAVED="$CONFIG_DIR/miserc.local.toml"

usage() {
  cat <<EOF
Usage: curl -fsSL https://workstation.yeoyujie.workers.dev | bash -s -- [option]
Options: --yes | --defaults | --all | --none | --modules <list>

Every tool is a mise module (.config/mise/config.<name>.toml). The defaults are listed in
.config/mise/miserc.toml; a machine that picks something else keeps its own list in
miserc.local.toml. With no options in a terminal, a checklist opens with this machine's modules
ticked:
  up/down or j/k  move      space  toggle      a  all/none      enter  install      q  quit

  -y, --yes     no checklist: keep this machine's modules (also when not run in a terminal)
  --defaults    no checklist: the default modules, and follow them as they change
  --all         no checklist: every module
  --none        no checklist: no modules (mise and shell setup only)
  --modules go,node  no checklist: exactly these modules
  -h, --help    show this help
EOF
}

# --- Modules: config.<name>.toml, line 1 "# Section | description | size | systems"
#     Systems is optional: macos, linux (WSL too), windows
names=() sections=() descs=() sizes=()
if [ "$(uname)" = Darwin ]; then system=macos; else system=linux; fi
trim() { local v="$1"; v="${v#"${v%%[![:space:]]*}"}"; printf '%s' "${v%"${v##*[![:space:]]}"}"; }

for f in "$TMP/repo/.config/mise"/config.*.toml; do
  [ -e "$f" ] || continue
  name="${f##*/config.}"
  name="${name%.toml}"
  [[ "$name" == *local* ]] && continue
  IFS='|' read -r msection mdesc msize msystems <<<"$(sed -n '1s/^# *//p' "$f")"
  [ -z "${msystems:-}" ] || [[ " $msystems " == *" $system "* ]] || continue
  names+=("$name"); sections+=("$(trim "$msection")"); descs+=("$(trim "$mdesc")"); sizes+=("$(trim "$msize")")
done
namew=4
for n in "${names[@]}"; do [ "${#n}" -gt "$namew" ] && namew=${#n}; done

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
# An empty env counts as a choice
current="$(read_env "$SAVED")" || current="$defaults"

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

# --- Checklist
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
    printf '\033[2K\033[2m        %-*s %7s  %s\033[0m\n' "$namew" "Tool" "Size" "What" >&3
    for row in "${rows[@]}"; do
      if [ "${row:0:2}" = h: ]; then
        printf '\033[2K\033[1;36m%s\033[0m\n' "${row:2}" >&3
        continue
      fi
      i="${row:2}"
      if [ "${ticked[$i]}" = 1 ]; then mark='[x]'; else mark='[ ]'; fi
      line=$(printf '%s %-*s %7s  %s' "$mark" "$namew" "${names[$i]}" "${sizes[$i]}" "${descs[$i]}")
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

# --- 0. Choose modules
mode="" modules=""
while [ $# -gt 0 ]; do
  case "$1" in
    -y | --yes) mode=keep ;;
    --defaults) mode=defaults ;;
    --all) mode=all ;;
    --none) mode=none ;;
    --modules)
      [ $# -ge 2 ] || die "--modules needs a list, for example --modules go,node"
      mode=modules; modules="$2"; shift ;;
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
  modules)
    set_all 0
    for m in ${modules//,/ }; do
      found=0
      for i in "${!names[@]}"; do
        if [ "${names[$i]}" = "$m" ]; then ticked[i]=1; found=1; fi
      done
      [ "$found" = 1 ] || die "unknown module: $m (modules: ${names[*]})"
    done
    ;;
  pick) pick ;;
esac

chosen=()
for i in "${order[@]}"; do
  if [ "${ticked[$i]}" = 1 ]; then chosen+=("${names[$i]}"); fi
done

# The defaults are saved as no env, so this machine follows them when they change
same_as_defaults=1
for i in "${!names[@]}"; do
  grep -qxF -- "${names[$i]}" <<<"$defaults" && want=1 || want=0
  [ "${ticked[$i]}" = "$want" ] || same_as_defaults=0
done
others=""
[ -f "$SAVED" ] && others="$(grep -v '^env *=' "$SAVED" || true)"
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
# On a first run, mise starts before bootstrap links miserc.local.toml
MISE_ENV="$(IFS=,; echo "${chosen[*]:-}")"
export MISE_ENV

# --- 1. Install or update mise. One from Homebrew or apt can't update itself; carry on with it.
command -v mise >/dev/null 2>&1 && MISE_BIN="$(command -v mise)"
if [ -x "$MISE_BIN" ]; then
  info "Updating mise $("$MISE_BIN" --version)"
  "$MISE_BIN" self-update --yes || info "Could not update mise; going on with $("$MISE_BIN" --version)"
else
  info "Installing mise"
  curl -fsSL https://mise.run | sh
fi

# --- 2. Move any other ~/.config/mise aside; bootstrap needs the path free
if ! is_set_up && { [ -L "$CONFIG_DIR" ] || { [ -d "$CONFIG_DIR" ] && [ -n "$(ls -A "$CONFIG_DIR")" ]; }; }; then
  backup="$CONFIG_DIR.bak.$(date +%Y%m%d%H%M%S)"
  info "Moving existing $CONFIG_DIR to $backup"
  mv "$CONFIG_DIR" "$backup"
fi

# --- 3. Move aside files that a ticked module would link over; they stop bootstrap
backup_dotfiles() {
  local json targets target path stamp
  json="$(MISE_CONFIG_DIR="$TMP/repo/.config/mise" "$MISE_BIN" dot status --json 2>/dev/null)" || return 0
  targets="$(printf '%s\n' "$json" | "$MISE_BIN" x jq -- jq -r '.files[] | select(.state == "differs") | .target' 2>/dev/null)" || return 0
  stamp="$(date +%Y%m%d%H%M%S)"
  printf '%s\n' "$targets" |
    while IFS= read -r target; do
      path="${target/#\~/$HOME}"
      if [ -f "$path" ] && [ ! -L "$path" ]; then
        info "Moving existing $target to $target.bak.$stamp"
        mv "$path" "$path.bak.$stamp"
      fi
    done
}
if [ -n "$MISE_ENV" ]; then backup_dotfiles; fi

# --- 4. Bootstrap
info "Installing modules: ${chosen[*]:-none} ($(selected_summary | sed 's/^Selected: //'))"
bootstrap=("$MISE_BIN" bootstrap --from "$REPO_URL" --config-dir .config/mise --update)
rc=0
# Under curl | bash, stdin is the script, so answer prompts from the terminal
if has_tty; then "${bootstrap[@]}" </dev/tty || rc=$?; else "${bootstrap[@]}" || rc=$?; fi

# Save the choice even after a failure, so a re-run finishes the same modules
if is_set_up; then
  if [ -f "$MISERC" ]; then cp "$MISERC" "$CONFIG_DIR/miserc.local.toml"; else rm -f "$CONFIG_DIR/miserc.local.toml"; fi
fi
[ "$rc" = 0 ] || die "mise bootstrap failed (exit $rc); fix the error above, then run the same command again"

info "Done. Open a new shell (or run: exec \$SHELL), then check with: mise run doctor"
info "Unticked a module? Its tools stay on disk until you run: mise prune"
exit
}
