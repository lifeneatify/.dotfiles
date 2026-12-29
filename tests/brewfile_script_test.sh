#!/usr/bin/env bash
# Guard: Brewfile apply script respects Homebrew prefix ownership and disables auto-update.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"

cleanup() {
  chmod 700 "${tmp}/ro" 2>/dev/null || true
  rm -rf "${tmp}"
}
trap cleanup EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

if [[ "$(uname -s)" != Darwin ]]; then
  echo "SKIP: Brewfile script is macOS-only"
  exit 0
fi

# Render the template through a temporary chezmoi config (home profile).
mkdir -p "${tmp}/home" "${tmp}/bin"
env -u DOTFILES_PROFILE HOME="${tmp}/home" \
  chezmoi --config "${tmp}/chezmoi.yaml" init --source "${REPO}" >/dev/null

script="${tmp}/brewfile.sh"
env -u DOTFILES_PROFILE HOME="${tmp}/home" \
  chezmoi --config "${tmp}/chezmoi.yaml" execute-template \
  <"${REPO}/run_onchange_after_brewfile.sh.tmpl" >"${script}"

cat >"${tmp}/bin/brew" <<'EOF'
#!/usr/bin/env bash
printf '%s|HOMEBREW_NO_AUTO_UPDATE=%s\n' "$*" "${HOMEBREW_NO_AUTO_UPDATE-}" >>"${MOCK_BREW_LOG:?}"
if [[ "${1:-}" == "--prefix" ]]; then
  printf '%s\n' "${MOCK_BREW_PREFIX:?}"
fi
exit 0
EOF
chmod +x "${tmp}/bin/brew"

run_script() {
  local log="$1" prefix="$2"
  : >"${log}"
  env -u HOMEBREW_NO_AUTO_UPDATE \
    PATH="${tmp}/bin:${PATH}" \
    MOCK_BREW_LOG="${log}" \
    MOCK_BREW_PREFIX="${prefix}" \
    bash "${script}"
}

# Non-writable prefix: skip bundle and exit 0, but still disable auto-update.
mkdir -p "${tmp}/ro"
chmod 500 "${tmp}/ro"
ro_log="${tmp}/ro.log"
if ! run_script "${ro_log}" "${tmp}/ro" >/dev/null 2>"${tmp}/ro.err"; then
  fail "non-writable prefix should exit 0"
fi
grep -q 'not writable' "${tmp}/ro.err" || fail "expected not-writable skip message"
if grep -q 'bundle' "${ro_log}"; then
  fail "brew bundle must not run for a non-writable prefix"
fi
grep -q -- '--prefix|HOMEBREW_NO_AUTO_UPDATE=1' "${ro_log}" ||
  fail "script must set HOMEBREW_NO_AUTO_UPDATE=1 before calling brew"

# Writable prefix: run shared + home profile bundles with auto-update disabled.
mkdir -p "${tmp}/rw"
rw_log="${tmp}/rw.log"
if ! run_script "${rw_log}" "${tmp}/rw" >/dev/null 2>"${tmp}/rw.err"; then
  fail "writable prefix should exit 0"
fi
grep -q "bundle --no-upgrade --file=${REPO}/Brewfile|HOMEBREW_NO_AUTO_UPDATE=1" "${rw_log}" ||
  fail "expected shared Brewfile bundle"
grep -q "bundle --no-upgrade --file=${REPO}/Brewfile.home|HOMEBREW_NO_AUTO_UPDATE=1" "${rw_log}" ||
  fail "expected home profile Brewfile bundle"

echo "OK: Brewfile script skips non-writable Homebrew and disables auto-update"
