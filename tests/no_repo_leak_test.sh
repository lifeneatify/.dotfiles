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
  apply --destination "${DEST}" --exclude=scripts,externals >/dev/null

status=0

# Non-GUI profiles must not install browsing/editor GUI files.
non_gui_ignore="$(chezmoi --config "${CONFIG_DIR}/chezmoi.yaml" --source "${REPO}" \
  execute-template --override-data '{"gui":false}' <"${REPO}/.chezmoiignore.tmpl")"
for ignored in .hammerspoon/ surfingkeys.js; do
  if ! grep -qxF "${ignored}" <<<"${non_gui_ignore}" && ! grep -qF "${ignored}" <<<"${non_gui_ignore}"; then
    printf 'FAIL: non-GUI ignore template should exclude %s\n' "${ignored}" >&2
    status=1
  fi
done

gui_ignore="$(chezmoi --config "${CONFIG_DIR}/chezmoi.yaml" --source "${REPO}" \
  execute-template --override-data '{"gui":true}' <"${REPO}/.chezmoiignore.tmpl")"
if grep -qF "surfingkeys.js" <<<"${gui_ignore}"; then
  printf 'FAIL: GUI ignore template should not exclude surfingkeys.js\n' >&2
  status=1
fi

# Repo-only paths must not appear at all.
for bad in scripts examples packages tests docs .github Brewfile Brewfile.home \
  Brewfile.office Brewfile.tmp LICENSE README.md AGENTS.md .gitignore .chezmoiignore.tmpl \
  dot_zshrc.tmpl brewfile.sh; do
  if [[ -e "${DEST}/${bad}" ]]; then
    printf 'FAIL: repo path deployed to %s: %s\n' "$HOME" "${bad}" >&2
    status=1
  fi
done

# A silent no-op apply must not pass as "clean".
expected_targets=(.zshrc .zprofile .zshenv .gitconfig .tmux.conf .config)
if [[ "$(uname -s)" == Darwin ]]; then
  expected_targets+=(.hammerspoon)
fi
for expected in "${expected_targets[@]}"; do
  if [[ ! -e "${DEST}/${expected}" ]]; then
    printf 'FAIL: expected target missing: %s\n' "${expected}" >&2
    status=1
  fi
done

((status == 0)) || exit 1

echo "OK: only dotfile targets would be created"
