#!/usr/bin/env bash
# Single source of truth for profile resolution in shell scripts.
#
# NOTE: .chezmoi.yaml.tmpl cannot source this file (Go template), so the
# resolution order below is duplicated there on purpose. Keep both in sync:
#   1. DOTFILES_PROFILE
#   2. ~/.config/dotfiles/profile
#   3. default: home on macOS, linux elsewhere

dotfiles_profile() {
  if [[ -n "${DOTFILES_PROFILE:-}" ]]; then
    printf '%s\n' "${DOTFILES_PROFILE}" | tr -d '[:space:]'
    return 0
  fi

  local profile_file="${HOME}/.config/dotfiles/profile"
  if [[ -f "${profile_file}" ]]; then
    tr -d '[:space:]' <"${profile_file}"
    return 0
  fi

  if [[ "$(uname -s)" == Darwin ]]; then
    printf 'home\n'
  else
    printf 'linux\n'
  fi
}

dotfiles_profile_file() {
  printf '%s/.config/dotfiles/profile\n' "${HOME}"
}

dotfiles_profile_is_valid() {
  case "${1:-}" in
  home | office | tmp | linux) return 0 ;;
  *) return 1 ;;
  esac
}
