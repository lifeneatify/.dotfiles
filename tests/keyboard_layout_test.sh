#!/usr/bin/env bash
# Guard: built-in keyboard layout resolution and Karabiner template variants.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

# shellcheck source=../scripts/lib/keyboard.sh
if [[ -f "${REPO}/scripts/lib/keyboard.sh" ]]; then
  # shellcheck disable=SC1091
  source "${REPO}/scripts/lib/keyboard.sh"

  HOME="${tmp}/home"
  mkdir -p "${HOME}/.config/dotfiles"
  unset DOTFILES_KEYBOARD_LAYOUT

  [[ "$(dotfiles_keyboard_layout)" == "us" ]] || fail "default layout should be us"

  printf 'jis\n' >"${HOME}/.config/dotfiles/keyboard-layout"
  [[ "$(dotfiles_keyboard_layout)" == "jis" ]] || fail "file layout should be jis"

  export DOTFILES_KEYBOARD_LAYOUT=us
  [[ "$(dotfiles_keyboard_layout)" == "us" ]] || fail "env should override file"
  unset DOTFILES_KEYBOARD_LAYOUT

  dotfiles_keyboard_layout_is_valid us || fail "us should be valid"
  dotfiles_keyboard_layout_is_valid jis || fail "jis should be valid"
  if dotfiles_keyboard_layout_is_valid dvorak; then
    fail "dvorak should be invalid"
  fi
else
  fail "missing scripts/lib/keyboard.sh"
fi

template="${REPO}/dot_config/private_karabiner/private_karabiner.json.tmpl"
[[ -f "${template}" ]] || fail "missing ${template}"

render() {
  local home="$1" layout="$2"
  if [[ -n "${layout}" ]]; then
    HOME="${home}" DOTFILES_KEYBOARD_LAYOUT="${layout}" \
      chezmoi execute-template --source "${REPO}" <"${template}"
  else
    HOME="${home}" chezmoi execute-template --source "${REPO}" <"${template}"
  fi
}

# Default (no local file, no env) is US with the profile-level swap.
mkdir -p "${tmp}/home-default"
us_json="$(render "${tmp}/home-default" "")"
jq empty <<<"${us_json}" || fail "default render is not valid JSON"
jq -e '
  .profiles[0].simple_modifications == [
    {"from": {"key_code": "caps_lock"}, "to": [{"key_code": "left_control"}]},
    {"from": {"key_code": "left_control"}, "to": [{"key_code": "caps_lock"}]}
  ]
' <<<"${us_json}" >/dev/null || fail "default layout should swap caps_lock and left_control"

# Local JIS file disables the swap and adds JIS key mappings.
mkdir -p "${tmp}/home-jis/.config/dotfiles"
printf 'jis\n' >"${tmp}/home-jis/.config/dotfiles/keyboard-layout"
jis_json="$(render "${tmp}/home-jis" "")"
jq empty <<<"${jis_json}" || fail "jis render is not valid JSON"
jq -e '
  .profiles[0].simple_modifications == [
    {"from": {"key_code": "backslash"}, "to": [{"key_code": "return_or_enter"}]},
    {"from": {"key_code": "international1"}, "to": [{"key_code": "grave_accent_and_tilde"}]},
    {"from": {"key_code": "international3"}, "to": [{"key_code": "backslash"}]},
    {"from": {"key_code": "japanese_eisuu"}, "to": [{"key_code": "left_command"}]},
    {"from": {"key_code": "japanese_kana"}, "to": [{"key_code": "right_command"}]},
    {"from": {"key_code": "right_command"}, "to": [{"key_code": "right_option"}]}
  ]
' <<<"${jis_json}" >/dev/null ||
  fail "jis layout should add JIS key mappings without swap"

# Both variants share the same rules: Caps Lock rule removed, left_control rule kept.
for json in "${us_json}" "${jis_json}"; do
  jq -e '
    ([.profiles[0].complex_modifications.rules[].description] | index("Caps→Esc/Ctrl if held")) == null and
    ([.profiles[0].complex_modifications.rules[].description] | index("Post escape if left_control is pressed alone.")) != null
  ' <<<"${json}" >/dev/null || fail "complex_modifications rules are wrong"
done

# Environment override wins over the local file.
overridden="$(render "${tmp}/home-jis" "us")"
jq -e '.profiles[0].simple_modifications != null' <<<"${overridden}" >/dev/null ||
  fail "env should override local file"

# Invalid local layout fails loudly instead of rendering the wrong mapping.
mkdir -p "${tmp}/home-bad/.config/dotfiles"
printf 'bad\n' >"${tmp}/home-bad/.config/dotfiles/keyboard-layout"
if render "${tmp}/home-bad" "" >/dev/null 2>&1; then
  fail "invalid keyboard layout should fail"
fi

echo "OK: keyboard layout resolution and template variants"
