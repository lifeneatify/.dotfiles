#!/usr/bin/env bash
# Check that secret-run injects only the requested variable.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

cat >"${TMP}/secrets.env" <<'EOF'
# comment
JIRA_API_TOKEN="abc def"
OTHER_TOKEN='other'
export EXPORTED_TOKEN=exported
EOF
chmod 600 "${TMP}/secrets.env"

out="$(
  DOTFILES_SECRETS_FILE="${TMP}/secrets.env" \
    "${REPO}/dot_local/bin/executable_secret-run" JIRA_API_TOKEN -- \
    sh -c 'printf "%s|%s|%s|%s" "${JIRA_API_TOKEN-}" "${OTHER_TOKEN-unset}" "${EXPORTED_TOKEN-unset}" "${EXPORTED_TOKEN-inherited}"'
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

echo "OK: secret-run only injects the requested variable"
