#!/usr/bin/env bash
# Check that secret-run injects only the requested variable.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

cat >"${TMP}/secrets.env" <<'EOF'
# comment
SERVICE_API_TOKEN="abc def"
OTHER_TOKEN='other'
export EXPORTED_TOKEN=exported
EOF
chmod 600 "${TMP}/secrets.env"

out="$(
  DOTFILES_SECRETS_FILE="${TMP}/secrets.env" \
    "${REPO}/dot_local/bin/executable_secret-run" SERVICE_API_TOKEN -- \
    sh -c 'printf "%s|%s|%s|%s" "${SERVICE_API_TOKEN-}" "${OTHER_TOKEN-unset}" "${EXPORTED_TOKEN-unset}" "${EXPORTED_TOKEN-inherited}"'
)"
if [[ "${out}" != "abc def|unset|unset|inherited" ]]; then
  printf 'FAIL: unexpected environment: %s\n' "${out}" >&2
  exit 1
fi

if DOTFILES_SECRETS_FILE="${TMP}/secrets.env" \
  "${REPO}/dot_local/bin/executable_secret-run" MISSING -- true >/dev/null 2>&1; then
  echo "FAIL: missing secret should fail" >&2
  exit 1
fi

# Group/other-readable secrets files must be rejected before reading.
chmod 644 "${TMP}/secrets.env"
if DOTFILES_SECRETS_FILE="${TMP}/secrets.env" \
  "${REPO}/dot_local/bin/executable_secret-run" SERVICE_API_TOKEN -- true \
  >/dev/null 2>"${TMP}/perm.err"; then
  echo "FAIL: world-readable secrets file should be rejected" >&2
  exit 1
fi
grep -q 'insecure permissions' "${TMP}/perm.err" ||
  {
    echo "FAIL: expected insecure permissions error" >&2
    exit 1
  }

# Owner write/execute-only modes must be rejected as well.
for mode in 500 700; do
  chmod "${mode}" "${TMP}/secrets.env"
  if DOTFILES_SECRETS_FILE="${TMP}/secrets.env" \
    "${REPO}/dot_local/bin/executable_secret-run" SERVICE_API_TOKEN -- true \
    >/dev/null 2>"${TMP}/perm-${mode}.err"; then
    echo "FAIL: mode ${mode} secrets file should be rejected" >&2
    exit 1
  fi
  grep -q 'expected 600 or 400' "${TMP}/perm-${mode}.err" ||
    {
      echo "FAIL: expected mode hint for ${mode}" >&2
      exit 1
    }
done

# Owner-read-only is still allowed.
chmod 400 "${TMP}/secrets.env"
out="$(
  DOTFILES_SECRETS_FILE="${TMP}/secrets.env" \
    "${REPO}/dot_local/bin/executable_secret-run" SERVICE_API_TOKEN -- \
    sh -c 'printf "%s" "${SERVICE_API_TOKEN-}"'
)"
if [[ "${out}" != "abc def" ]]; then
  printf 'FAIL: mode 400 should be allowed (got %s)\n' "${out}" >&2
  exit 1
fi
chmod 600 "${TMP}/secrets.env"

echo "OK: secret-run only injects the requested variable"
