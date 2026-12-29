#!/usr/bin/env bash
# Single source of truth for built-in keyboard layout resolution in shell scripts.
#
# NOTE: private_karabiner.json.tmpl reads the same file directly (Go template cannot
# source this file). Keep both resolution orders in sync:
#   1. DOTFILES_KEYBOARD_LAYOUT
#   2. ~/.config/dotfiles/keyboard-layout
#   3. default: us

dotfiles_keyboard_layout_file() {
  printf '%s/.config/dotfiles/keyboard-layout\n' "${HOME}"
}

dotfiles_keyboard_layout_is_valid() {
  case "${1:-}" in
  us | jis) return 0 ;;
  *) return 1 ;;
  esac
}

dotfiles_keyboard_layout() {
  local value

  if [[ -n "${DOTFILES_KEYBOARD_LAYOUT:-}" ]]; then
    value="$(printf '%s' "${DOTFILES_KEYBOARD_LAYOUT}" | tr -d '[:space:]')"
    if [[ -n "${value}" ]]; then
      printf '%s\n' "${value}"
      return 0
    fi
  fi

  local layout_file
  layout_file="$(dotfiles_keyboard_layout_file)"
  if [[ -f "${layout_file}" ]]; then
    value="$(tr -d '[:space:]' <"${layout_file}")"
    if [[ -n "${value}" ]]; then
      printf '%s\n' "${value}"
      return 0
    fi
  fi

  printf 'us\n'
}
