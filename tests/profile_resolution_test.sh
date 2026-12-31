#!/usr/bin/env bash
# Guard: profile precedence is DOTFILES_PROFILE > profile file > OS default.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

if [[ "$(uname -s)" == Darwin ]]; then
  default_profile="home"
else
  default_profile="linux"
fi

mkdir -p "${tmp}/home/.config/dotfiles"
unset DOTFILES_PROFILE

HOME="${tmp}/home" bash -c '
  source "$1"
  [[ "$(dotfiles_profile)" == "$2" ]]
' _ "${REPO}/scripts/lib/profile.sh" "${default_profile}" ||
  fail "default profile should be ${default_profile}"

printf 'office\n' >"${tmp}/home/.config/dotfiles/profile"
HOME="${tmp}/home" bash -c '
  source "$1"
  [[ "$(dotfiles_profile)" == "office" ]]
' _ "${REPO}/scripts/lib/profile.sh" ||
  fail "profile file should override OS default"

HOME="${tmp}/home" DOTFILES_PROFILE=tmp bash -c '
  source "$1"
  [[ "$(dotfiles_profile)" == "tmp" ]]
' _ "${REPO}/scripts/lib/profile.sh" ||
  fail "DOTFILES_PROFILE should override profile file"

render_profile() {
  local home_dir="$1"
  local env_profile="$2"
  if [[ -n "${env_profile}" ]]; then
    HOME="${home_dir}" DOTFILES_PROFILE="${env_profile}" \
      chezmoi execute-template --source "${REPO}" <"${REPO}/.chezmoi.yaml.tmpl"
  else
    env -u DOTFILES_PROFILE HOME="${home_dir}" \
      chezmoi execute-template --source "${REPO}" <"${REPO}/.chezmoi.yaml.tmpl"
  fi | awk '$1 == "profile:" { print $2; exit }'
}

[[ "$(render_profile "${tmp}/home" "")" == "office" ]] ||
  fail "config template should use profile file"

[[ "$(render_profile "${tmp}/home" "linux")" == "linux" ]] ||
  fail "config template should prefer DOTFILES_PROFILE"

mkdir -p "${tmp}/fresh"
[[ "$(render_profile "${tmp}/fresh" "")" == "${default_profile}" ]] ||
  fail "config template should fall back to OS default ${default_profile}"

# shellcheck source=../scripts/bootstrap.sh
# shellcheck disable=SC1091
source "${REPO}/scripts/bootstrap.sh"

# Fresh machine: no chezmoi config yet, but `chezmoi source-path` still reports
# the default directory. Bootstrap must initialize instead of refusing it.
fresh_home="${tmp}/fresh-home"
mkdir -p "${fresh_home}"
unset DOTFILES_PROFILE
HOME="${fresh_home}" XDG_CONFIG_HOME="${fresh_home}/.config" \
  ensure_source_dir >/dev/null ||
  fail "bootstrap should initialize chezmoi without an existing config"
fresh_source="$(
  env -u DOTFILES_PROFILE HOME="${fresh_home}" XDG_CONFIG_HOME="${fresh_home}/.config" \
    chezmoi source-path
)"
[[ "${fresh_source}" == "${REPO}" ]] ||
  fail "fresh bootstrap should set sourceDir to ${REPO}, got ${fresh_source}"

export HOME="${tmp}/bootstrap-home"
unset DOTFILES_PROFILE XDG_CONFIG_HOME
mkdir -p "${HOME}"

ensure_profile office 1 >/dev/null
profile_file="${HOME}/.config/dotfiles/profile"
[[ "$(cat "${profile_file}")" == "office" ]] ||
  fail "bootstrap --profile should write profile file"

ensure_profile "" 1 >/dev/null
[[ "$(cat "${profile_file}")" == "office" ]] ||
  fail "bootstrap should keep existing profile file"

ensure_profile tmp 1 >/dev/null
[[ "$(cat "${profile_file}")" == "tmp" ]] ||
  fail "bootstrap --profile should update profile file"

if ensure_profile invalid 1 >/dev/null 2>"${tmp}/profile.err"; then
  fail "bootstrap should reject invalid profile"
fi
[[ "$(cat "${profile_file}")" == "tmp" ]] ||
  fail "invalid profile must not overwrite profile file"

DOTFILES_PROFILE=linux ensure_profile "" 1 >/dev/null
[[ "$(cat "${profile_file}")" == "linux" ]] ||
  fail "DOTFILES_PROFILE should be honored by bootstrap"

unset DOTFILES_PROFILE
ensure_profile home 1 >/dev/null
env -u DOTFILES_PROFILE -u XDG_CONFIG_HOME HOME="${HOME}" \
  chezmoi init --source "${REPO}" >/dev/null
ensure_profile office 1 >/dev/null
ensure_source_dir >/dev/null
actual_profile="$(
  env -u DOTFILES_PROFILE -u XDG_CONFIG_HOME HOME="${HOME}" \
    chezmoi execute-template '{{ .profile }}'
)"
[[ "${actual_profile}" == "office" ]] ||
  fail "bootstrap should refresh chezmoi config after profile change"

DOTFILES_PROFILE=office ensure_profile home 1 >/dev/null
ensure_source_dir >/dev/null
actual_profile="$(
  env -u DOTFILES_PROFILE -u XDG_CONFIG_HOME HOME="${HOME}" \
    chezmoi execute-template '{{ .profile }}'
)"
[[ "${actual_profile}" == "home" ]] ||
  fail "bootstrap --profile should override an exported DOTFILES_PROFILE"

alt_source="${tmp}/alt-source"
mkdir -p "${alt_source}"
printf 'sourceDir: %s\n' "${alt_source}" >"${alt_source}/.chezmoi.yaml.tmpl"
env -u DOTFILES_PROFILE -u XDG_CONFIG_HOME HOME="${HOME}" \
  chezmoi --source "${alt_source}" init >/dev/null
DOTFILES_ALLOW_ALTERNATE_SOURCE=1 ensure_source_dir >/dev/null ||
  fail "alternate sourceDir should be accepted when explicitly allowed"
actual_source="$(
  env -u DOTFILES_PROFILE -u XDG_CONFIG_HOME HOME="${HOME}" chezmoi source-path
)"
[[ "${actual_source}" == "${alt_source}" ]] ||
  fail "alternate sourceDir should not be re-initialized"

# Keeping an alternate sourceDir must not let public bootstrap rewrite the
# overlay's profile file.
export SELECTED_PROFILE=tmp
DOTFILES_ALLOW_ALTERNATE_SOURCE=1 ensure_source_dir >/dev/null
write_profile >/dev/null
[[ "$(cat "${profile_file}")" == "home" ]] ||
  fail "alternate sourceDir must not overwrite the profile file"

# A refused sourceDir must not overwrite the profile file.
if env -u DOTFILES_PROFILE -u XDG_CONFIG_HOME -u DOTFILES_ALLOW_ALTERNATE_SOURCE \
  -u DOTFILES_ALLOW_SOURCE_OVERRIDE HOME="${HOME}" \
  bash "${REPO}/scripts/bootstrap.sh" --profile tmp --yes \
  >"${tmp}/refused.out" 2>"${tmp}/refused.err"; then
  fail "bootstrap should refuse an alternate sourceDir without override"
fi
[[ "$(cat "${profile_file}")" == "home" ]] ||
  fail "refused bootstrap must not overwrite the profile file"
grep -q 'refusing to overwrite' "${tmp}/refused.err" ||
  fail "expected sourceDir refusal message"

# Legacy ~/.config symlink must be rejected before any init or profile write.
mkdir -p "${tmp}/archive/.config/chezmoi" "${tmp}/symlink-home"
cat >"${tmp}/archive/.config/chezmoi/chezmoi.yaml" <<EOF
sourceDir: ${REPO}
data:
  profile: home
EOF
ln -s "${tmp}/archive/.config" "${tmp}/symlink-home/.config"
before_config="$(cat "${tmp}/archive/.config/chezmoi/chezmoi.yaml")"
if env -u DOTFILES_PROFILE -u XDG_CONFIG_HOME HOME="${tmp}/symlink-home" \
  bash -c 'source "$1"; ensure_source_dir' _ "${REPO}/scripts/bootstrap.sh" \
  >"${tmp}/symlink-source.out" 2>"${tmp}/symlink-source.err"; then
  fail "ensure_source_dir should refuse a symlinked ~/.config"
fi
[[ "$(cat "${tmp}/archive/.config/chezmoi/chezmoi.yaml")" == "${before_config}" ]] ||
  fail "ensure_source_dir must not modify config through a symlinked ~/.config"

if env -u DOTFILES_PROFILE -u XDG_CONFIG_HOME HOME="${tmp}/symlink-home" \
  bash -c 'source "$1"; ensure_profile invalid 1' _ "${REPO}/scripts/bootstrap.sh" \
  >/dev/null 2>"${tmp}/symlink-profile.err"; then
  fail "ensure_profile should reject an invalid profile when ~/.config is a symlink"
fi
grep -q 'invalid profile' "${tmp}/symlink-profile.err" ||
  fail "expected invalid profile error with symlinked ~/.config"

echo "OK: profile resolution precedence"
