#!/usr/bin/env bash
# Guard: no-secrets marker behavior in bootstrap and doctor.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

file_mode() {
  local path="$1"
  if stat -c '%a' "${path}" >/dev/null 2>&1; then
    stat -c '%a' "${path}"
  else
    stat -f '%Lp' "${path}"
  fi
}

# Source functions without running main.
# shellcheck source=../scripts/bootstrap.sh
# shellcheck disable=SC1091
source "${REPO}/scripts/bootstrap.sh"
# shellcheck source=../scripts/doctor.sh
# shellcheck disable=SC1091
source "${REPO}/scripts/doctor.sh"

# 1) --no-secrets marker creation skips secrets.env, and later runs respect it.
export HOME="${tmp}/admin"
mkdir -p "${HOME}/.config"
ensure_secrets_example 1 >/dev/null
[[ -f "${HOME}/.config/dotfiles/secrets-disabled" ]] || fail "marker not created"
[[ ! -e "${HOME}/.config/dotfiles/secrets.env" ]] || fail "secrets.env must not be created when disabled"

ensure_secrets_example 0 >/dev/null
[[ -f "${HOME}/.config/dotfiles/secrets-disabled" ]] || fail "marker disappeared"
[[ ! -e "${HOME}/.config/dotfiles/secrets.env" ]] || fail "marker must keep skipping secrets.env"

failures=0
check_secrets >/dev/null 2>"${tmp}/doctor-admin.err"
((failures == 0)) || fail "doctor should accept disabled secrets without secrets.env"

# 2) Normal account still gets a mode-600 placeholder.
export HOME="${tmp}/personal"
mkdir -p "${HOME}/.config"
ensure_secrets_example 0 >/dev/null
[[ -f "${HOME}/.config/dotfiles/secrets.env" ]] || fail "secrets.env not created"
[[ ! -e "${HOME}/.config/dotfiles/secrets-disabled" ]] || fail "marker should not exist"
mode="$(file_mode "${HOME}/.config/dotfiles/secrets.env")"
[[ "${mode}" == "600" ]] || fail "secrets.env mode is ${mode}, expected 600"

failures=0
check_secrets >/dev/null 2>"${tmp}/doctor-personal.err"
((failures == 0)) || fail "doctor should accept normal secrets.env"

# Mode 400 stays 400 through bootstrap and is accepted by doctor.
chmod 400 "${HOME}/.config/dotfiles/secrets.env"
ensure_secrets_example 0 >/dev/null
mode="$(file_mode "${HOME}/.config/dotfiles/secrets.env")"
[[ "${mode}" == "400" ]] || fail "bootstrap changed mode 400 to ${mode}"
failures=0
check_secrets >/dev/null 2>"${tmp}/doctor-mode-400.err"
((failures == 0)) || fail "doctor should accept mode 400 secrets.env"

# Insecure modes are hardened by bootstrap; doctor rejects 700 directly.
chmod 700 "${HOME}/.config/dotfiles/secrets.env"
failures=0
check_secrets >/dev/null 2>"${tmp}/doctor-mode-700.err"
((failures > 0)) || fail "doctor should reject mode 700 secrets.env"
ensure_secrets_example 0 >/dev/null
mode="$(file_mode "${HOME}/.config/dotfiles/secrets.env")"
[[ "${mode}" == "600" ]] || fail "bootstrap should harden mode 700 to 600 (got ${mode})"

# 3) Existing secrets file is never deleted and doctor warns when both exist.
export HOME="${tmp}/mixed"
mkdir -p "${HOME}/.config/dotfiles"
printf 'SECRET=keep\n' >"${HOME}/.config/dotfiles/secrets.env"
ensure_secrets_example 1 >/dev/null 2>"${tmp}/bootstrap-mixed.err"
[[ -f "${HOME}/.config/dotfiles/secrets-disabled" ]] || fail "marker not created for mixed account"
[[ "$(cat "${HOME}/.config/dotfiles/secrets.env")" == "SECRET=keep" ]] ||
  fail "existing secrets.env was modified"

failures=0
check_secrets >/dev/null 2>"${tmp}/doctor-mixed.err"
((failures > 0)) || fail "doctor should warn when marker and secrets.env both exist"

echo "OK: no-secrets marker handling in bootstrap and doctor"
