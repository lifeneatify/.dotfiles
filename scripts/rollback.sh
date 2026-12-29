#!/usr/bin/env bash
# Roll back the v2 cutover to the legacy symlink layout.
#
# The legacy tree (~/.dotfiles-legacy) is never modified. The only data at risk
# is anything written into the new ~/.config after cutover; it is moved aside,
# not deleted.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

LEGACY="${HOME}/.dotfiles-legacy"
NEW_REPO="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"

log() { printf '==> %s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

assume_yes=0
while (($# > 0)); do
  case "$1" in
    --yes) assume_yes=1 ;;
    -h|--help)
      printf 'Usage: %s [--yes]\n' "$0"
      exit 0
      ;;
    *) die "unknown argument: $1" ;;
  esac
  shift
done

[[ -d "${LEGACY}" ]] || die "legacy tree not found: ${LEGACY}"

if ((!assume_yes)); then
  [[ -t 0 ]] || die "stdin is not a TTY; re-run with --yes"
  printf 'Restore the v2 layout? This removes symlinks and restores ~/.config -> %s. [y/N] ' "${LEGACY}/config"
  read -r answer
  [[ "${answer}" == y || "${answer}" == Y ]] || { log "Aborted"; exit 0; }
fi

# 1) Remove the convenience link (the new repo stays where it is).
rm -f "${HOME}/.dotfiles"

# 2) Keep the post-cutover ~/.config aside, then restore the directory symlink.
if [[ -e "${HOME}/.config" || -L "${HOME}/.config" ]]; then
  mv "${HOME}/.config" "${HOME}/.config.after-v2-${STAMP}"
  log "Moved ~/.config to ~/.config.after-v2-${STAMP}"
fi
ln -s "${LEGACY}/config" "${HOME}/.config"

# 3) Restore the file symlinks.
rm -f "${HOME}/.zshrc" "${HOME}/.zprofile" "${HOME}/.zshenv" \
  "${HOME}/.gitconfig" "${HOME}/.tmux.conf"

ln -sfn "${LEGACY}/zshrc"         "${HOME}/.zshrc"
ln -sfn "${LEGACY}/tmux.conf"     "${HOME}/.tmux.conf"
ln -sfn "${LEGACY}/git/gitconfig" "${HOME}/.gitconfig"
ln -sfn "${LEGACY}/vim/vimrc"     "${HOME}/.vimrc"

log "Rollback complete. Open a new terminal to verify."
if [[ -d "${NEW_REPO}" ]]; then
  log "New repo kept at ${NEW_REPO}"
fi
