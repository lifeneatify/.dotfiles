#!/usr/bin/env bash

dotfiles_secrets_file="${HOME}/.config/dotfiles/secrets.env"

if [[ -f "${dotfiles_secrets_file}" ]]; then
  dotfiles_restore_allexport=0
  [[ $- == *a* ]] && dotfiles_restore_allexport=1

  set -a
  # shellcheck disable=SC1090
  source "${dotfiles_secrets_file}"
  if [[ "${dotfiles_restore_allexport}" -eq 0 ]]; then
    set +a
  fi
fi
