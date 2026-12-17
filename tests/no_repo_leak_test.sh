#!/usr/bin/env bash
# Guard: repository tooling must never be deployed into $HOME.
#
# `chezmoi apply --dry-run` renders scripts as file diffs, so filesystem
# inspection of a real apply is the only reliable check. Scripts are excluded
# so this test never runs brew or any other hook.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="$(mktemp -d)"
DEST="$(mktemp -d)"
trap 'rm -rf "${CONFIG_DIR}" "${DEST}"' EXIT

chezmoi --config "${CONFIG_DIR}/chezmoi.yaml" init --source "${REPO}" >/dev/null

chezmoi --config "${CONFIG_DIR}/chezmoi.yaml" --source "${REPO}" \
  apply --destination "${DEST}" --exclude=scripts >/dev/null

status=0

# Repo-only paths must not appear at all.
for bad in scripts examples packages tests docs .github Brewfile Brewfile.home \
  Brewfile.office Brewfile.tmp README.md AGENTS.md .gitignore .chezmoiignore.tmpl \
  dot_zshrc.tmpl brewfile.sh; do
  if [[ -e "${DEST}/${bad}" ]]; then
    printf 'FAIL: repo path deployed to %s: %s\n' "$HOME" "${bad}" >&2
    status=1
  fi
done

# A silent no-op apply must not pass as "clean".
for expected in .zshrc .zprofile .zshenv .gitconfig .tmux.conf .config .hammerspoon; do
  if [[ ! -e "${DEST}/${expected}" ]]; then
    printf 'FAIL: expected target missing: %s\n' "${expected}" >&2
    status=1
  fi
done

((status == 0)) || exit 1

echo "OK: only dotfile targets would be created"
