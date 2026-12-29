#!/usr/bin/env bash
# Guard: a failed Homebrew install falls back to the pinned verified installer.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

mkdir -p "${tmp}/repo/scripts" "${tmp}/bin" "${tmp}/home"
cp -R "${REPO}/scripts/." "${tmp}/repo/scripts/"

cat >"${tmp}/repo/scripts/install-chezmoi.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$1"
printf '#!/bin/sh\nexit 0\n' >"$1/chezmoi"
chmod +x "$1/chezmoi"
EOF

cat >"${tmp}/repo/scripts/install-starship.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$1"
printf '#!/bin/sh\nexit 0\n' >"$1/starship"
chmod +x "$1/starship"
EOF

cat >"${tmp}/bin/brew" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >>"${MOCK_BREW_LOG:?}"
exit 1
EOF
chmod +x "${tmp}/bin/brew"

MOCK_BREW_LOG="${tmp}/brew.log" \
  HOME="${tmp}/home" PATH="${tmp}/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  bash -c '
    source "$1/scripts/bootstrap.sh"
    ensure_chezmoi
    ensure_starship
  ' _ "${tmp}/repo" >"${tmp}/out" 2>"${tmp}/err"

grep -q '^install chezmoi$' "${tmp}/brew.log" ||
  fail "expected brew install attempt for chezmoi"
grep -q '^install starship$' "${tmp}/brew.log" ||
  fail "expected brew install attempt for starship"
grep -q 'falling back to pinned chezmoi installer' "${tmp}/err" ||
  fail "expected chezmoi fallback warning"
grep -q 'falling back to pinned starship installer' "${tmp}/err" ||
  fail "expected starship fallback warning"
[[ -x "${tmp}/home/.local/bin/chezmoi" ]] ||
  fail "chezmoi fallback installer did not run"
[[ -x "${tmp}/home/.local/bin/starship" ]] ||
  fail "starship fallback installer did not run"

echo "OK: failed Homebrew installs fall back to pinned installers"
