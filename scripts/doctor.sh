#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"

# Scripts resolve the source dir from the repo they live in, not from a
# hardcoded chezmoi default path.
export DOTFILES_SOURCE_DIR="${DOTFILES_SOURCE_DIR:-${REPO_DIR}}"

# shellcheck source=./lib/os.sh
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/os.sh"
# shellcheck source=./lib/profile.sh
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/profile.sh"
# shellcheck source=./lib/keyboard.sh
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/keyboard.sh"

failures=0
ACTIVE_PROFILE=""
ACTIVE_PROFILE_SOURCE_FILE=""

ok() {
  printf 'OK: %s\n' "$*"
}

warn() {
  printf 'WARN: %s\n' "$*" >&2
  failures=$((failures + 1))
}

expected_source_dir() {
  dotfiles_source_dir
}

trim_whitespace() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "${value}"
}

resolve_profile() {
  dotfiles_profile
}

ensure_active_profile_context() {
  [[ -n "${ACTIVE_PROFILE}" ]] || ACTIVE_PROFILE="$(resolve_profile)"
  [[ -n "${ACTIVE_PROFILE_SOURCE_FILE}" ]] || ACTIVE_PROFILE_SOURCE_FILE="$(profile_source_file "${ACTIVE_PROFILE}")"
}

profile_source_file() {
  local profile="$1"
  printf '%s/.chezmoidata/profiles/%s.yaml\n' "$(dotfiles_source_dir)" "${profile}"
}

profile_yaml_value() {
  local file="$1"
  local section="$2"
  local key="$3"
  local value

  value="$(
    awk -v section="${section}:" -v key="${key}:" '
      /^[^[:space:]]/ { in_section = ($1 == section) }
      in_section && $1 == key {
        sub(/^[[:space:]]*[^:]+:[[:space:]]*/, "", $0)
        print
        exit
      }
    ' "${file}"
  )"
  # Strip optional surrounding quotes from YAML scalars.
  if [[ "${value}" == \"*\" && "${value}" == *\" ]]; then
    value="${value:1:${#value}-2}"
  elif [[ "${value}" == \'*\' && "${value}" == *\' ]]; then
    value="${value:1:${#value}-2}"
  fi
  printf '%s\n' "${value}"
}

check_command() {
  local name="$1"
  if command -v "${name}" >/dev/null 2>&1; then
    ok "command ${name}"
  else
    warn "missing command ${name}"
  fi
}

check_repo_location() {
  local expected link
  link="$(dotfiles_repo_link)"
  expected="$(expected_source_dir)"

  if [[ ! -e "${link}" ]]; then
    warn "${link} is missing; clone the repo to ${link}"
    return
  fi

  if [[ "$(cd -- "${link}" && pwd -P)" == "$(cd -- "${expected}" && pwd -P)" ]]; then
    if [[ -L "${link}" ]]; then
      warn "${link} is a symlink to ${expected}; the checkout should live at ${link}"
    else
      ok "${link} is the checkout"
    fi
    return
  fi

  warn "${link} is not the checkout (${expected})"
}

check_source_path() {
  local actual expected
  expected="$(expected_source_dir)"

  if ! command -v chezmoi >/dev/null 2>&1; then
    warn "chezmoi is not on PATH"
    return
  fi

  actual="$(chezmoi source-path 2>/dev/null || true)"
  if [[ -n "${actual}" && "${actual}" == "${expected}" ]]; then
    ok "chezmoi source-path = ${actual}"
  elif [[ -n "${actual}" && "${DOTFILES_ALLOW_ALTERNATE_SOURCE:-0}" == "1" ]]; then
    ok "chezmoi source-path = ${actual} (alternate source allowed)"
  else
    warn "chezmoi source-path is ${actual:-missing}, expected ${expected}"
  fi
}

check_secrets() {
  local secrets_file marker mode
  secrets_file="${HOME}/.config/dotfiles/secrets.env"
  marker="${HOME}/.config/dotfiles/secrets-disabled"

  if [[ -f "${marker}" ]]; then
    if [[ -e "${secrets_file}" ]]; then
      warn "secrets are disabled (${marker}) but ${secrets_file} exists"
    else
      ok "secrets disabled (${marker})"
    fi
    return
  fi

  if [[ ! -f "${secrets_file}" ]]; then
    warn "missing ${secrets_file}"
    return
  fi

  ok "found ${secrets_file}"

  if dotfiles_is_darwin; then
    mode="$(stat -f '%Lp' "${secrets_file}")"
  else
    mode="$(stat -c '%a' "${secrets_file}")"
  fi

  case "${mode}" in
  400 | 600 | 0400 | 0600)
    ok "${secrets_file} mode ${mode}"
    ;;
  *)
    warn "${secrets_file} mode is ${mode}, expected 600 or 400"
    ;;
  esac
}

check_profile() {
  local profile_file
  profile_file="${HOME}/.config/dotfiles/profile"
  ACTIVE_PROFILE=""
  ACTIVE_PROFILE_SOURCE_FILE=""
  ensure_active_profile_context

  if [[ -n "${DOTFILES_PROFILE:-}" ]]; then
    ok "DOTFILES_PROFILE=${ACTIVE_PROFILE}"
  elif [[ -f "${profile_file}" ]]; then
    ok "found ${profile_file}"
    ok "active profile ${ACTIVE_PROFILE}"
  else
    warn "missing ${profile_file}; using default profile ${ACTIVE_PROFILE}"
  fi

  if [[ -f "${ACTIVE_PROFILE_SOURCE_FILE}" ]]; then
    ok "profile source ${ACTIVE_PROFILE_SOURCE_FILE}"
  else
    warn "missing profile source ${ACTIVE_PROFILE_SOURCE_FILE}"
  fi
}

check_keyboard_layout() {
  local layout_file layout

  dotfiles_gui || return 0

  layout_file="$(dotfiles_keyboard_layout_file)"

  if [[ -n "${DOTFILES_KEYBOARD_LAYOUT:-}" ]]; then
    layout="$(dotfiles_keyboard_layout)"
    if dotfiles_keyboard_layout_is_valid "${layout}"; then
      ok "DOTFILES_KEYBOARD_LAYOUT=${layout}"
    else
      warn "invalid DOTFILES_KEYBOARD_LAYOUT: ${layout} (expected us or jis)"
    fi
    return
  fi

  if [[ ! -f "${layout_file}" ]]; then
    warn "missing ${layout_file}; defaulting to us"
    return
  fi

  layout="$(dotfiles_keyboard_layout)"
  if dotfiles_keyboard_layout_is_valid "${layout}"; then
    ok "built-in keyboard layout ${layout} (${layout_file})"
  else
    warn "invalid keyboard layout in ${layout_file}: ${layout} (expected us or jis)"
  fi
}

check_profile_placeholders() {
  local line

  [[ -f "${ACTIVE_PROFILE_SOURCE_FILE}" ]] || return 0

  while IFS= read -r line; do
    [[ -n "${line}" ]] || continue
    warn "profile ${ACTIVE_PROFILE} still contains placeholder in ${ACTIVE_PROFILE_SOURCE_FILE}: ${line}"
  done < <(grep -n 'CHANGE_ME' "${ACTIVE_PROFILE_SOURCE_FILE}" || true)
}

check_profile_git_identity() {
  local expected_name expected_email actual_name actual_email
  local common_file work_file

  ensure_active_profile_context

  if [[ ! -f "${ACTIVE_PROFILE_SOURCE_FILE}" ]]; then
    warn "cannot verify git identity; missing ${ACTIVE_PROFILE_SOURCE_FILE}"
    return
  fi

  check_profile_placeholders

  expected_name="$(profile_yaml_value "${ACTIVE_PROFILE_SOURCE_FILE}" git name)"
  expected_email="$(profile_yaml_value "${ACTIVE_PROFILE_SOURCE_FILE}" git email)"
  # Office keeps personal identity in common.yaml; work identity is local includeIf.
  if [[ "${ACTIVE_PROFILE}" == "office" ]]; then
    common_file="$(dotfiles_source_dir)/.chezmoidata/common.yaml"
    if [[ -z "${expected_name}" && -f "${common_file}" ]]; then
      expected_name="$(profile_yaml_value "${common_file}" git name)"
    fi
    if [[ -z "${expected_email}" && -f "${common_file}" ]]; then
      expected_email="$(profile_yaml_value "${common_file}" git email)"
    fi
  fi

  if [[ -z "${expected_name}" ]]; then
    warn "profile ${ACTIVE_PROFILE} is missing git.name in ${ACTIVE_PROFILE_SOURCE_FILE}"
  elif [[ "${expected_name}" == *CHANGE_ME* ]]; then
    warn "profile ${ACTIVE_PROFILE} git.name is still placeholder: ${expected_name}"
  fi

  if [[ -z "${expected_email}" ]]; then
    warn "profile ${ACTIVE_PROFILE} is missing git.email in ${ACTIVE_PROFILE_SOURCE_FILE}"
  elif [[ "${expected_email}" == *CHANGE_ME* ]]; then
    warn "profile ${ACTIVE_PROFILE} git.email is still placeholder: ${expected_email}"
  fi

  if ! command -v git >/dev/null 2>&1; then
    warn "git is not on PATH; cannot verify global git identity for profile ${ACTIVE_PROFILE}"
    return
  fi

  actual_name="$(git config --global user.name 2>/dev/null || true)"
  actual_email="$(git config --global user.email 2>/dev/null || true)"

  if [[ -z "${actual_name}" ]]; then
    warn "git config --global user.name is unset; profile ${ACTIVE_PROFILE} expects ${expected_name:-missing}"
  elif [[ -n "${expected_name}" && "${actual_name}" == "${expected_name}" && "${expected_name}" != *CHANGE_ME* ]]; then
    ok "git config --global user.name matches profile ${ACTIVE_PROFILE}"
  else
    warn "git config --global user.name is ${actual_name}; profile ${ACTIVE_PROFILE} expects ${expected_name:-missing}"
  fi

  if [[ -z "${actual_email}" ]]; then
    warn "git config --global user.email is unset; profile ${ACTIVE_PROFILE} expects ${expected_email:-missing}"
  elif [[ -n "${expected_email}" && "${actual_email}" == "${expected_email}" && "${expected_email}" != *CHANGE_ME* ]]; then
    ok "git config --global user.email matches profile ${ACTIVE_PROFILE}"
  else
    warn "git config --global user.email is ${actual_email}; profile ${ACTIVE_PROFILE} expects ${expected_email:-missing}"
  fi

  if [[ "${ACTIVE_PROFILE}" == "office" ]]; then
    work_file="${HOME}/.config/dotfiles/gitconfig.work"
    if [[ -f "${work_file}" ]]; then
      ok "found office work gitconfig ${work_file}"
    else
      warn "missing ${work_file}; copy examples/gitconfig.work.example for ~/workspace/git/work/"
    fi
  fi
}

check_mise_pnpm() {
  local resolved mise_pnpm
  if ! command -v mise >/dev/null 2>&1; then
    warn "mise is not on PATH; cannot verify pnpm"
    return
  fi

  mise_pnpm="$(mise which pnpm 2>/dev/null || true)"
  if [[ -z "${mise_pnpm}" ]]; then
    warn "mise has no pnpm installed; run mise install"
    return
  fi
  ok "mise pnpm ${mise_pnpm}"

  resolved="$(command -v pnpm 2>/dev/null || true)"
  case "${resolved}" in
  "") warn "pnpm is not on PATH; open a new shell so mise activate runs" ;;
  *"/mise/shims/pnpm") ok "pnpm resolves to mise shim" ;;
  *"/homebrew/"* | *"/Cellar/pnpm/"*)
    warn "pnpm resolves to Homebrew (${resolved}); brew uninstall pnpm"
    ;;
  *) ok "pnpm resolves to ${resolved}" ;;
  esac
}

check_pnpm_path() {
  local pnpm_home brew_bin pnpm_bin
  if dotfiles_is_darwin; then
    pnpm_home="${HOME}/Library/pnpm"
  else
    pnpm_home="${PNPM_HOME:-${HOME}/.local/share/pnpm}"
  fi
  pnpm_bin="${pnpm_home}/bin"
  [[ -d "${pnpm_bin}" ]] || return 0

  if ! dotfiles_is_darwin; then
    ok "pnpm global bin ${pnpm_bin}"
    return 0
  fi

  brew_bin=""
  if [[ -x /opt/homebrew/bin/brew ]]; then
    brew_bin="/opt/homebrew/bin"
  elif [[ -x /usr/local/bin/brew ]]; then
    brew_bin="/usr/local/bin"
  fi

  if [[ -z "${brew_bin}" ]]; then
    ok "pnpm global bin ${pnpm_bin}"
    return 0
  fi

  local entry seen_brew=0 seen_pnpm=0
  local IFS=':'
  for entry in ${PATH}; do
    [[ "${entry}" == "${brew_bin}" && "${seen_pnpm}" -eq 0 ]] && seen_brew=1
    [[ "${entry}" == "${pnpm_bin}" ]] && seen_pnpm=1
  done
  unset IFS

  if [[ "${seen_pnpm}" -eq 0 ]]; then
    warn "${pnpm_bin} exists but is not on PATH"
  elif [[ "${seen_brew}" -eq 1 ]]; then
    ok "Homebrew bin is ahead of ${pnpm_bin}"
  else
    warn "${pnpm_bin} is ahead of ${brew_bin}; global pnpm shims should stay behind Homebrew"
  fi
}

check_gui_apps() {
  local app

  dotfiles_is_darwin || return 0

  for app in "iTerm" "Hammerspoon" "Karabiner-Elements"; do
    if [[ -d "/Applications/${app}.app" ]]; then
      ok "installed ${app}.app"
    else
      warn "missing /Applications/${app}.app"
    fi
  done
}

main() {
  check_source_path
  check_repo_location
  check_secrets
  check_profile
  check_keyboard_layout
  check_profile_git_identity

  check_command mise
  check_command starship
  check_command zoxide
  check_command rg
  check_command fd
  check_command bat
  check_command nvim
  check_mise_pnpm
  check_pnpm_path

  check_gui_apps

  if ((failures > 0)); then
    printf 'doctor: %d issue(s) found\n' "${failures}" >&2
    exit 1
  fi

  echo "doctor: ok"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
