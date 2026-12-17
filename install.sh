#!/bin/bash
# Usage: ./install.sh [claude-code|codex|cursor|opencode|pi|antigravity|all]... [--uninstall]
# Run with no harness arguments in a terminal for an interactive picker.
# Links AGENTS.md, skills, and verified harness adapter files into each harness's config
# directory. Anything already there is reported as SKIP and left alone, unless it is a
# link into this repo.

repo=""
shopt -s nullglob
all_harnesses=(claude-code codex cursor opencode pi antigravity)
status=0
action=install_link
targets=()
merge_count=0
skip_count=0
note_count=0

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  c_reset=$'\033[0m'
  c_bold=$'\033[1m'
  c_dim=$'\033[2m'
  c_green=$'\033[32m'
  c_yellow=$'\033[33m'
  c_red=$'\033[31m'
  c_cyan=$'\033[36m'
else
  c_reset="" c_bold="" c_dim="" c_green="" c_yellow="" c_red="" c_cyan=""
fi

usage() {
  printf 'Usage: %s [claude-code|codex|cursor|opencode|pi|antigravity|all]... [--uninstall]\n' "${BASH_SOURCE[0]:-install.sh}" >&2
}

is_local_checkout() {
  local src="${BASH_SOURCE[0]:-}" dir
  [[ -n "$src" && -f "$src" ]] || return 1
  dir="$(cd -- "$(dirname -- "$src")" && pwd -P)" || return 1
  [[ -f "$dir/AGENTS.md" && -d "$dir/skills" ]] || return 1
  repo="$dir"
}

bootstrap_repo() {
  local dir="${VOKSTACK_DIR:-$HOME/.vokstack}"
  local url="${VOKSTACK_REPO:-https://github.com/voklab/vokstack.git}"

  if ! command -v git >/dev/null 2>&1; then
    printf '%sError:%s git is required to install vokstack.\n' "$c_red" "$c_reset" >&2
    exit 1
  fi

  if [[ -e "$dir/.git" ]]; then
    printf '%sUpdating%s %s...\n' "$c_bold" "$c_reset" "$(short_path "$dir")"
    git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 -C "$dir" pull --ff-only || exit $?
  elif [[ -e "$dir" || -L "$dir" ]]; then
    printf '%sError:%s %s exists and is not a git repository.\n' \
      "$c_red" "$c_reset" "$(short_path "$dir")" >&2
    exit 1
  else
    printf '%sCloning%s vokstack into %s...\n' "$c_bold" "$c_reset" "$(short_path "$dir")"
    git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 clone "$url" "$dir" || exit $?
  fi

  if [[ ! -t 0 && "${#targets[@]}" -eq 0 ]] && ( : </dev/tty ) 2>/dev/null; then
    exec bash "$dir/install.sh" "$@" </dev/tty
  else
    exec bash "$dir/install.sh" "$@"
  fi
}

short_path() {
  local p="$1"
  if [[ -n "${HOME:-}" && "$p" == "$HOME"/* ]]; then
    printf '~/%s' "${p#"$HOME"/}"
  else
    printf '%s' "$p"
  fi
}

ours() { [[ -L "$1" && "$(readlink -- "$1")" == "$repo"/* ]]; }
ours_copy() { [[ -d "$1" && ! -L "$1" && -f "$1/.vokstack" ]]; }

add_target() {
  local item existing
  for item in "$@"; do
    for existing in "${targets[@]}"; do
      [[ "$existing" == "$item" ]] && continue 2
    done
    targets+=("$item")
  done
}

resolve_token() {
  case "$1" in
    1|claude-code) add_target claude-code ;;
    2|codex) add_target codex ;;
    3|cursor) add_target cursor ;;
    4|opencode) add_target opencode ;;
    5|pi) add_target pi ;;
    6|antigravity|agy) add_target antigravity ;;
    a|A|all|ALL) add_target "${all_harnesses[@]}" ;;
    *) return 1 ;;
  esac
}

dir_has_harness_data() {
  local dir="$1" cfg_name="${2:-}" cfg_src="${3:-}" entry base
  [[ -d "$dir" ]] || return 1
  for entry in "$dir"/* "$dir"/.*; do
    base="${entry##*/}"
    [[ "$base" == "." || "$base" == ".." ]] && continue
    [[ ! -e "$entry" && ! -L "$entry" ]] && continue
    case "$base" in
      AGENTS.md|CLAUDE.md|skills|hooks|rules) continue ;;
    esac
    if [[ -n "$cfg_name" && "$base" == "$cfg_name" ]]; then
      [[ -n "$cfg_src" ]] && cmp -s -- "$cfg_src" "$entry" && continue
    fi
    return 0
  done
  return 1
}

is_linked() {
  case "$1" in
    claude-code) ours "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/CLAUDE.md" ;;
    codex) ours "${CODEX_HOME:-$HOME/.codex}/AGENTS.md" ;;
    cursor) ours "${CURSOR_CONFIG_DIR:-$HOME/.cursor}/skills/code-change" ;;
    opencode) ours "${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}/AGENTS.md" ;;
    pi) ours "${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}/AGENTS.md" ;;
    antigravity) ours "${ANTIGRAVITY_CONFIG_DIR:-$HOME/.gemini/config}/AGENTS.md" ;;
    *) return 1 ;;
  esac
}

detect_harness() {
  case "$1" in
    claude-code)
      command -v claude >/dev/null 2>&1 ||
        dir_has_harness_data "${CLAUDE_CONFIG_DIR:-$HOME/.claude}" "settings.json" "$repo/adapters/claude-code/settings.json"
      ;;
    codex)
      command -v codex >/dev/null 2>&1 ||
        dir_has_harness_data "${CODEX_HOME:-$HOME/.codex}"
      ;;
    cursor)
      command -v cursor >/dev/null 2>&1 ||
        dir_has_harness_data "${CURSOR_CONFIG_DIR:-$HOME/.cursor}" "cli-config.json" "$repo/adapters/cursor/cli-config.json"
      ;;
    opencode)
      command -v opencode >/dev/null 2>&1 ||
        dir_has_harness_data "${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}" "opencode.json" "$repo/adapters/opencode/opencode.json"
      ;;
    pi)
      command -v pi >/dev/null 2>&1 ||
        dir_has_harness_data "${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}"
      ;;
    antigravity)
      local t3_cfgs=("${T3_DATA_DIR:-$HOME/.t3/userdata}"/providers/antigravity/*/config)
      command -v agy >/dev/null 2>&1 ||
        dir_has_harness_data "${ANTIGRAVITY_CONFIG_DIR:-$HOME/.gemini/config}" ||
        dir_has_harness_data "${ANTIGRAVITY_CLI_DIR:-$HOME/.gemini/antigravity-cli}" "settings.json" "$repo/adapters/antigravity/settings.json" ||
        [[ "${#t3_cfgs[@]}" -gt 0 ]]
      ;;
    *) return 1 ;;
  esac
}

print_banner() {
  printf '\n%s%svokstack%s  %sglobal rules, 6 skills, shared permission policy%s\n\n' \
    "$c_bold" "$c_cyan" "$c_reset" "$c_dim" "$c_reset"
}

prompt_targets() {
  local verb="install" i h tags num_color reply token
  [[ "$action" == remove_link ]] && verb="uninstall"

  printf '%sSelect harnesses to %s:%s\n' "$c_bold" "$verb" "$c_reset"
  i=1
  for h in "${all_harnesses[@]}"; do
    tags=""
    num_color="$c_dim"
    if detect_harness "$h"; then
      tags="${tags} ${c_green}[detected]${c_reset}"
      num_color="$c_cyan"
    fi
    if is_linked "$h"; then
      tags="${tags} ${c_cyan}[linked]${c_reset}"
      num_color="$c_cyan"
    fi
    printf '  %s%d)%s %-12s%s\n' "$num_color" "$i" "$c_reset" "$h" "$tags"
    i=$((i + 1))
  done
  printf '  %sa)%s all\n\n' "$c_cyan" "$c_reset"
  printf 'Enter numbers or names %s(e.g. 1, 1,3, or all)%s: ' "$c_dim" "$c_reset"

  if ! IFS= read -r reply; then
    printf '\n'
    return 0
  fi

  reply="${reply//,/ }"
  for token in $reply; do
    if ! resolve_token "$token"; then
      printf '%sUnknown selection:%s %s\n' "$c_red" "$c_reset" "$token" >&2
      exit 2
    fi
  done
}

install_link() {
  local src="$1" dst="$2" quiet="${3:-0}"
  if [[ -e "$dst" || -L "$dst" ]] && ! ours "$dst"; then
    printf '  %s✗ SKIP%s %s %s(exists and is not a link into this repo)%s\n' \
      "$c_red" "$c_reset" "$(short_path "$dst")" "$c_dim" "$c_reset" >&2
    skip_count=$((skip_count + 1))
    status=1
    return 1
  fi
  if mkdir -p -- "$(dirname "$dst")" && ln -sfn -- "$src" "$dst"; then
    [[ "$quiet" -eq 0 ]] && printf '  %s✓%s  %s\n' "$c_green" "$c_reset" "$(short_path "$dst")"
    return 0
  fi
  status=1
  return 1
}

remove_link() {
  local dst="$2" quiet="${3:-0}"
  ours "$dst" || return 1
  if rm -f -- "$dst"; then
    [[ "$quiet" -eq 0 ]] && printf '  %s-%s  %s %s(removed)%s\n' "$c_dim" "$c_reset" "$(short_path "$dst")" "$c_dim" "$c_reset"
    return 0
  fi
  status=1
  return 1
}

link_group() {
  local label="$1" dst_dir="$2" count=0 src base
  shift 2
  for src in "$@"; do
    src="${src%/}"
    [[ -e "$src" ]] || continue
    base="${src##*/}"
    if "$action" "$src" "$dst_dir/$base" 1; then
      count=$((count + 1))
    fi
  done
  if [[ "$count" -gt 0 ]]; then
    if [[ "$action" == remove_link ]]; then
      printf '  %s-%s  %s/ %s(%d %s removed)%s\n' \
        "$c_dim" "$c_reset" "$(short_path "$dst_dir")" "$c_dim" "$count" "$label" "$c_reset"
    else
      printf '  %s✓%s  %s/ %s(%d %s)%s\n' \
        "$c_green" "$c_reset" "$(short_path "$dst_dir")" "$c_dim" "$count" "$label" "$c_reset"
    fi
  fi
}

install_copy() {
  local src="$1" dst="$2" quiet="${3:-0}"
  if [[ -L "$dst" ]]; then
    if ! ours "$dst"; then
      printf '  %s✗ SKIP%s %s %s(exists and is not a link into this repo)%s\n' \
        "$c_red" "$c_reset" "$(short_path "$dst")" "$c_dim" "$c_reset" >&2
      skip_count=$((skip_count + 1))
      status=1
      return 1
    fi
    rm -f -- "$dst" || { status=1; return 1; }
  elif [[ -e "$dst" ]]; then
    if ! ours_copy "$dst"; then
      printf '  %s✗ SKIP%s %s %s(exists and is not managed by vokstack)%s\n' \
        "$c_red" "$c_reset" "$(short_path "$dst")" "$c_dim" "$c_reset" >&2
      skip_count=$((skip_count + 1))
      status=1
      return 1
    fi
    rm -rf -- "$dst" || { status=1; return 1; }
  fi
  if mkdir -p -- "$(dirname "$dst")" && cp -R -- "$src" "$dst" && : > "$dst/.vokstack"; then
    [[ "$quiet" -eq 0 ]] && printf '  %s✓%s  %s %s(copied)%s\n' "$c_green" "$c_reset" "$(short_path "$dst")" "$c_dim" "$c_reset"
    return 0
  fi
  status=1
  return 1
}

remove_copy() {
  local dst="$2" quiet="${3:-0}"
  if ours "$dst"; then
    rm -f -- "$dst" || { status=1; return 1; }
  elif ours_copy "$dst"; then
    rm -rf -- "$dst" || { status=1; return 1; }
  else
    return 1
  fi
  [[ "$quiet" -eq 0 ]] && printf '  %s-%s  %s %s(removed)%s\n' "$c_dim" "$c_reset" "$(short_path "$dst")" "$c_dim" "$c_reset"
  return 0
}

copy_group() {
  local label="$1" dst_dir="$2" count=0 src base fn=install_copy
  [[ "$action" == remove_link ]] && fn=remove_copy
  shift 2
  for src in "$@"; do
    src="${src%/}"
    [[ -e "$src" ]] || continue
    base="${src##*/}"
    if "$fn" "$src" "$dst_dir/$base" 1; then
      count=$((count + 1))
    fi
  done
  if [[ "$count" -gt 0 ]]; then
    if [[ "$action" == remove_link ]]; then
      printf '  %s-%s  %s/ %s(%d %s removed)%s\n' \
        "$c_dim" "$c_reset" "$(short_path "$dst_dir")" "$c_dim" "$count" "$label" "$c_reset"
    else
      printf '  %s✓%s  %s/ %s(%d %s copied)%s\n' \
        "$c_green" "$c_reset" "$(short_path "$dst_dir")" "$c_dim" "$count" "$label" "$c_reset"
    fi
  fi
}

install_config() {
  local src="$1" dst="$2"
  if [[ "$action" == remove_link ]]; then
    printf '  %s·%s  %s %s(kept; remove vokstack settings by hand)%s\n' \
      "$c_dim" "$c_reset" "$(short_path "$dst")" "$c_dim" "$c_reset"
    note_count=$((note_count + 1))
  elif cmp -s -- "$src" "$dst"; then
    printf '  %s✓%s  %s\n' "$c_green" "$c_reset" "$(short_path "$dst")"
  elif [[ -e "$dst" || -L "$dst" ]]; then
    printf '  %s! MERGE%s %s %sfrom %s%s\n' \
      "$c_yellow" "$c_reset" "$(short_path "$dst")" "$c_dim" "$(short_path "$src")" "$c_reset"
    merge_count=$((merge_count + 1))
  elif mkdir -p -- "$(dirname "$dst")" && cp -- "$src" "$dst"; then
    printf '  %s✓%s  %s %s(copied)%s\n' "$c_green" "$c_reset" "$(short_path "$dst")" "$c_dim" "$c_reset"
  else
    status=1
  fi
}

apply_harness() {
  local harness="$1" dest
  printf '%s%s%s\n' "$c_bold" "$harness" "$c_reset"
  case "$harness" in
    claude-code)
      dest="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
      "$action" "$repo/AGENTS.md" "$dest/CLAUDE.md"
      link_group "skills" "$dest/skills" "$repo"/skills/*/
      link_group "hooks" "$dest/hooks" "$repo"/adapters/claude-code/hooks/*.py
      install_config "$repo/adapters/claude-code/settings.json" "$dest/settings.json"
      ;;
    codex)
      dest="${CODEX_HOME:-$HOME/.codex}"
      "$action" "$repo/AGENTS.md" "$dest/AGENTS.md"
      link_group "skills" "${AGENTS_SKILLS_DIR:-$HOME/.agents/skills}" "$repo"/skills/*/
      "$action" "$repo/adapters/codex/vokstack.rules" "$dest/rules/vokstack.rules"
      ;;
    cursor)
      dest="${CURSOR_CONFIG_DIR:-$HOME/.cursor}"
      link_group "skills" "$dest/skills" "$repo"/skills/*/
      install_config "$repo/adapters/cursor/cli-config.json" "$dest/cli-config.json"
      if [[ "$action" == install_link ]]; then
        printf '  %s· NOTE%s  copy %s into Cursor Settings -> Rules for global rules\n' \
          "$c_yellow" "$c_reset" "$(short_path "$repo/AGENTS.md")"
        note_count=$((note_count + 1))
      fi
      ;;
    opencode)
      dest="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"
      "$action" "$repo/AGENTS.md" "$dest/AGENTS.md"
      link_group "skills" "$dest/skills" "$repo"/skills/*/
      install_config "$repo/adapters/opencode/opencode.json" "$dest/opencode.json"
      ;;
    pi)
      dest="${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}"
      "$action" "$repo/AGENTS.md" "$dest/AGENTS.md"
      link_group "skills" "$dest/skills" "$repo"/skills/*/
      ;;
    antigravity)
      dest="${ANTIGRAVITY_CONFIG_DIR:-$HOME/.gemini/config}"
      "$action" "$repo/AGENTS.md" "$dest/AGENTS.md"
      # Antigravity read_file resolves symlinks and blocks targets outside its config dir.
      copy_group "skills" "$dest/skills" "$repo"/skills/*/
      install_config "$repo/adapters/antigravity/settings.json" "${ANTIGRAVITY_CLI_DIR:-$HOME/.gemini/antigravity-cli}/settings.json"
      # T3 Code isolates Antigravity's config dir and symlinks skills/mcp_config.json, not AGENTS.md.
      local t3_cfg
      for t3_cfg in "${T3_DATA_DIR:-$HOME/.t3/userdata}"/providers/antigravity/*/config; do
        [[ -d "$t3_cfg" ]] || continue
        "$action" "$repo/AGENTS.md" "$t3_cfg/AGENTS.md"
      done
      ;;
  esac
  printf '\n'
}

print_summary() {
  local verb="installed" n="${#targets[@]}" noun="harnesses"
  [[ "$action" == remove_link ]] && verb="uninstalled"
  [[ "$n" -eq 1 ]] && noun="harness"

  if [[ "$status" -eq 0 ]]; then
    printf '%s%sDone:%s %d %s %s' "$c_bold" "$c_green" "$c_reset" "$n" "$noun" "$verb"
  else
    printf '%s%sDone with conflicts:%s %d %s skipped' "$c_bold" "$c_yellow" "$c_reset" "$skip_count" "file(s)"
  fi
  if [[ "$merge_count" -gt 0 ]]; then
    printf ' %s(%d config to merge by hand)%s' "$c_yellow" "$merge_count" "$c_reset"
  fi
  printf '\n'

  if [[ "$action" == install_link ]]; then
    local repo_short update_cmd
    repo_short="$(short_path "$repo")"
    update_cmd="git -C ${repo_short} pull && ${repo_short}/install.sh"
    printf '%sNext:%s start a new session to load rules & skills · update with %s%s%s\n\n' \
      "$c_dim" "$c_reset" "$c_cyan" "$update_cmd" "$c_reset"
  else
    printf '\n'
  fi
}

main() {
  local arg harness
  for arg in "$@"; do
    case "$arg" in
      --uninstall) action=remove_link ;;
      -h|--help)
        usage
        exit 0
        ;;
      claude-code|codex|cursor|opencode|pi|antigravity|agy|all)
        resolve_token "$arg"
        ;;
      *)
        usage
        exit 2
        ;;
    esac
  done

  if ! is_local_checkout; then
    bootstrap_repo "$@"
  fi

  if [[ "${#targets[@]}" -eq 0 ]]; then
    if [[ -t 0 ]]; then
      print_banner
      prompt_targets
      if [[ "${#targets[@]}" -eq 0 ]]; then
        printf '%sNothing selected.%s\n\n' "$c_dim" "$c_reset"
        exit 0
      fi
      printf '\n'
    else
      usage
      exit 2
    fi
  else
    print_banner
  fi

  for harness in "${targets[@]}"; do
    apply_harness "$harness"
  done

  print_summary
  exit "$status"
}

main "$@"
