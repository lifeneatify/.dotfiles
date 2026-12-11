#!/usr/bin/env bash

dotfiles_os() {
  case "$(uname -s)" in
    Darwin) echo darwin ;;
    Linux) echo linux ;;
    *) echo other ;;
  esac
}

dotfiles_is_darwin() { [[ "$(dotfiles_os)" == darwin ]]; }
dotfiles_is_linux() { [[ "$(dotfiles_os)" == linux ]]; }
dotfiles_gui() { dotfiles_is_darwin; }

dotfiles_source_dir() {
  if [[ -n "${DOTFILES_SOURCE_DIR:-}" && -d "${DOTFILES_SOURCE_DIR}" ]]; then
    printf '%s\n' "${DOTFILES_SOURCE_DIR}"
    return 0
  fi

  if command -v chezmoi >/dev/null 2>&1; then
    local source
    source="$(chezmoi source-path 2>/dev/null || true)"
    if [[ -n "${source}" ]]; then
      printf '%s\n' "${source}"
      return 0
    fi
  fi

  # Fallback for a fresh machine where chezmoi is not configured yet.
  # Scripts that know their own repo location should export DOTFILES_SOURCE_DIR.
  printf '%s\n' "${HOME}/.local/share/chezmoi"
}

dotfiles_repo_link() { echo "${HOME}/.dotfiles"; }

# ~/.dotfiles is the git checkout itself. A symlink to another directory is
# only accepted when it already points at the active source.
dotfiles_ensure_symlink() {
  local src link
  src="$(dotfiles_source_dir)"
  link="$(dotfiles_repo_link)"

  if [[ "$(cd -- "${src}" && pwd -P)" == "$(cd -- "${link}" 2>/dev/null && pwd -P)" ]]; then
    return 0
  fi

  echo "REFUSE: ${link} should be the checkout (${src})" >&2
  return 1
}
