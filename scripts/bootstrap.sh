#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
KEPT_ALTERNATE_SOURCE=0

export DOTFILES_SOURCE_DIR="${DOTFILES_SOURCE_DIR:-${REPO_DIR}}"

# shellcheck source=./lib/os.sh
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/os.sh"
# shellcheck source=./lib/keyboard.sh
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/keyboard.sh"
# shellcheck source=./lib/profile.sh
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/profile.sh"

log() {
  printf '==> %s\n' "$*"
}

warn() {
  printf 'WARN: %s\n' "$*" >&2
}

usage() {
  cat <<'EOF'
Usage: scripts/bootstrap.sh [options]

  (default)     init local config and show what would change
                (updates local files under $HOME; does not apply dotfiles)
  --apply       run chezmoi apply after showing the diff (asks for confirmation)
  --yes         skip the confirmation prompt (for non-interactive use)
  --no-secrets  mark this account as secretless and skip creating secrets.env
  --with-agent-config
                clone or update the optional agent config repo
                (DOTFILES_AI_REPO / DOTFILES_AI_DIR override its location)
  --profile home|office|tmp|linux
                set the active profile and save it to ~/.config/dotfiles/profile
  --keyboard-layout us|jis
                set the built-in keyboard layout (macOS only; default: us)
  --no-link     accepted for compatibility; ~/.dotfiles is the checkout, not a symlink
  -h, --help    show this help

Environment:
  DOTFILES_PROFILE            override the active profile (home|office|tmp|linux)
  DOTFILES_KEYBOARD_LAYOUT    built-in keyboard layout (us|jis)
  DOTFILES_ALLOW_SOURCE_OVERRIDE
                              allow re-initializing a different chezmoi sourceDir
  DOTFILES_ALLOW_ALTERNATE_SOURCE
                              keep an existing alternate sourceDir without re-init
EOF
}

cm() {
  chezmoi --source "${REPO_DIR}" "$@"
}

ensure_chezmoi() {
  if command -v chezmoi >/dev/null 2>&1; then
    return 0
  fi

  log "Installing chezmoi"

  if command -v brew >/dev/null 2>&1; then
    if ! brew install chezmoi; then
      warn "Homebrew install failed; falling back to pinned chezmoi installer"
    fi
  fi

  if ! command -v chezmoi >/dev/null 2>&1; then
    bash "${SCRIPT_DIR}/install-chezmoi.sh" "${HOME}/.local/bin"
    export PATH="${HOME}/.local/bin:${PATH}"
  fi

  if ! command -v chezmoi >/dev/null 2>&1; then
    warn "chezmoi installed outside PATH; add ${HOME}/.local/bin to your shell and re-run"
    return 1
  fi
}

# The repo does not live in chezmoi's default source directory. The config
# template emits `sourceDir`, so `chezmoi init` is what makes plain `chezmoi`
# commands resolve to this checkout. It can only run once ~/.config is a real
# directory (during the legacy-symlink phase it is not, otherwise init would
# write into the archived repo).
ensure_source_dir() {
  local actual initialized=0 alternate_source=0

  KEPT_ALTERNATE_SOURCE=0

  if [[ -L "${HOME}/.config" ]]; then
    log "$HOME/.config is a symlink; skipping chezmoi init (run bootstrap again after cutover)"
    return 1
  fi

  # Plain `chezmoi` (without --source) is what proves the generated config
  # resolves to this checkout.
  actual="$(chezmoi source-path 2>/dev/null || true)"
  if [[ "${actual}" == "${REPO_DIR}" ]]; then
    # Re-render the config template so profile changes take effect.
    cm init
    return 0
  fi

  # `chezmoi source-path` reports the default source directory even before
  # chezmoi is initialized. Only treat a different path as an alternate source
  # when a config exists or the directory already contains a checkout.
  if chezmoi cat-config >/dev/null 2>&1; then
    initialized=1
  fi
  if [[ -n "${actual}" && "${actual}" != "${REPO_DIR}" ]]; then
    if ((initialized)) || [[ -d "${actual}" && -n "$(ls -A "${actual}" 2>/dev/null)" ]]; then
      alternate_source=1
    fi
  fi

  # Overlay bootstraps manage their own sourceDir and config template. Keep
  # their config intact while this script still applies the public source via
  # `chezmoi --source "${REPO_DIR}"`.
  if [[ "${DOTFILES_ALLOW_ALTERNATE_SOURCE:-0}" == "1" && "${alternate_source}" == "1" ]]; then
    log "Keeping existing chezmoi sourceDir ${actual} (alternate source allowed)"
    KEPT_ALTERNATE_SOURCE=1
    return 0
  fi

  # Do not silently replace an existing alternate sourceDir (for example an
  # overlay checkout). Re-initialization must be explicit.
  if [[ "${alternate_source}" == "1" && "${DOTFILES_ALLOW_SOURCE_OVERRIDE:-0}" != "1" ]]; then
    warn "chezmoi sourceDir is ${actual}, not ${REPO_DIR}; refusing to overwrite it (set DOTFILES_ALLOW_SOURCE_OVERRIDE=1 to re-initialize)"
    return 1
  fi

  log "Initializing chezmoi config (sourceDir=${REPO_DIR})"
  cm init

  actual="$(chezmoi source-path 2>/dev/null || true)"
  if [[ "${actual}" != "${REPO_DIR}" ]]; then
    warn "chezmoi source-path is ${actual:-<none>}; expected ${REPO_DIR}"
    return 1
  fi
}

ensure_secrets_example() {
  local disable_secrets="$1"
  local config_dir target example marker mode
  config_dir="${HOME}/.config/dotfiles"
  target="${config_dir}/secrets.env"
  example="${REPO_DIR}/examples/secrets.env.example"
  marker="${config_dir}/secrets-disabled"

  # Writing through the legacy ~/.config symlink would modify the archived repo.
  if [[ -L "${HOME}/.config" ]]; then
    log "$HOME/.config is a symlink; skipping secrets.env"
    return 0
  fi

  mkdir -p "${config_dir}"

  if ((disable_secrets)) && [[ ! -f "${marker}" ]]; then
    : >"${marker}"
    log "Created ${marker} (secrets disabled for this account)"
  fi

  if [[ -f "${marker}" ]]; then
    if [[ -e "${target}" ]]; then
      warn "${target} exists while ${marker} is set; this account is configured without secrets"
    else
      log "Secrets disabled (${marker}); skipping ${target}"
    fi
    return 0
  fi

  if [[ ! -e "${target}" ]]; then
    cp "${example}" "${target}"
    chmod 600 "${target}"
    log "Created ${target} from example"
    return 0
  fi

  # Keep an already safe mode (600 or 400); harden anything else to 600.
  mode=""
  if mode="$(stat -c '%a' "${target}" 2>/dev/null)"; then
    :
  elif mode="$(stat -f '%Lp' "${target}" 2>/dev/null)"; then
    :
  else
    mode=""
  fi
  case "${mode}" in
  400 | 600 | 0400 | 0600) ;;
  *) chmod 600 "${target}" 2>/dev/null || true ;;
  esac
}

# Resolve and validate the requested profile, then export it so later
# `chezmoi init` calls render the selected profile. Writing the profile file is
# deferred to write_profile() until the sourceDir checks pass.
select_profile() {
  local requested="$1" assume_yes="$2"
  local target selected answer default_profile

  SELECTED_PROFILE=""
  target="$(dotfiles_profile_file)"

  if [[ -z "${requested}" ]]; then
    requested="$(printf '%s' "${DOTFILES_PROFILE:-}" | tr -d '[:space:]')"
  fi

  if [[ -n "${requested}" ]] && ! dotfiles_profile_is_valid "${requested}"; then
    warn "invalid profile: ${requested} (expected home, office, tmp, or linux)"
    return 1
  fi

  # Writing through the legacy ~/.config symlink would modify the archived repo.
  if [[ -L "${HOME}/.config" ]]; then
    log "$HOME/.config is a symlink; skipping profile"
    return 0
  fi

  if dotfiles_is_darwin; then
    default_profile="home"
  else
    default_profile="linux"
  fi

  if [[ -n "${requested}" ]]; then
    selected="${requested}"
  elif [[ -f "${target}" ]]; then
    selected="$(tr -d '[:space:]' <"${target}")"
    if [[ -z "${selected}" ]]; then
      selected="${default_profile}"
    fi
  elif ((assume_yes)) || [[ ! -t 0 ]]; then
    selected="${default_profile}"
    warn "profile not set; defaulting to ${selected} (use --profile home|office|tmp|linux)"
  else
    while true; do
      printf 'Profile [%s] (home/office/tmp/linux): ' "${default_profile}"
      if ! read -r answer; then
        selected="${default_profile}"
        warn "could not read profile; defaulting to ${selected}"
        break
      fi
      answer="$(printf '%s' "${answer}" | tr -d '[:space:]')"
      if [[ -z "${answer}" ]]; then
        selected="${default_profile}"
        break
      fi
      if dotfiles_profile_is_valid "${answer}"; then
        selected="${answer}"
        break
      fi
      warn "invalid profile: ${answer} (expected home, office, tmp, or linux)"
    done
  fi

  if ! dotfiles_profile_is_valid "${selected}"; then
    warn "invalid profile: ${selected} (expected home, office, tmp, or linux)"
    return 1
  fi

  # Keep the rest of this bootstrap run (including `chezmoi init`) consistent
  # with the selected profile even when an older value is exported in the shell.
  export DOTFILES_PROFILE="${selected}"
  SELECTED_PROFILE="${selected}"
}

write_profile() {
  local target selected
  selected="${SELECTED_PROFILE:-}"
  [[ -n "${selected}" ]] || return 0

  # The overlay manages both sourceDir and its pinned profile; do not let a
  # public bootstrap run overwrite the profile file while keeping that config.
  if ((KEPT_ALTERNATE_SOURCE)); then
    log "Keeping existing profile file (alternate sourceDir is active)"
    return 0
  fi

  # Writing through the legacy ~/.config symlink would modify the archived repo.
  if [[ -L "${HOME}/.config" ]]; then
    log "$HOME/.config is a symlink; skipping profile"
    return 0
  fi

  target="$(dotfiles_profile_file)"
  mkdir -p "$(dirname "${target}")"
  if [[ ! -f "${target}" ]] || [[ "$(tr -d '[:space:]' <"${target}")" != "${selected}" ]]; then
    printf '%s\n' "${selected}" >"${target}"
    log "Set profile to ${selected} (${target})"
  else
    log "Profile: ${selected}"
  fi
}

ensure_profile() {
  select_profile "$1" "$2" || return 1
  write_profile
}

ensure_keyboard_layout() {
  local requested="$1" assume_yes="$2"
  local target layout answer

  dotfiles_gui || return 0

  target="$(dotfiles_keyboard_layout_file)"

  # Writing through the legacy ~/.config symlink would modify the archived repo.
  if [[ -L "${HOME}/.config" ]]; then
    log "$HOME/.config is a symlink; skipping keyboard-layout"
    return 0
  fi

  if [[ -z "${requested}" ]]; then
    requested="$(printf '%s' "${DOTFILES_KEYBOARD_LAYOUT:-}" | tr -d '[:space:]')"
  fi

  if [[ -n "${requested}" ]]; then
    layout="${requested}"
  elif [[ -f "${target}" ]]; then
    layout="$(tr -d '[:space:]' <"${target}")"
    if [[ -z "${layout}" ]]; then
      layout="us"
    fi
  elif ((assume_yes)) || [[ ! -t 0 ]]; then
    layout="us"
    warn "keyboard layout not set; defaulting to ${layout} (use --keyboard-layout us|jis)"
  else
    while true; do
      printf 'Built-in keyboard layout [us] (us/jis): '
      if ! read -r answer; then
        layout="us"
        warn "could not read keyboard layout; defaulting to ${layout}"
        break
      fi
      answer="$(printf '%s' "${answer}" | tr -d '[:space:]')"
      if [[ -z "${answer}" ]]; then
        layout="us"
        break
      fi
      if dotfiles_keyboard_layout_is_valid "${answer}"; then
        layout="${answer}"
        break
      fi
      warn "invalid keyboard layout: ${answer} (expected us or jis)"
    done
  fi

  if ! dotfiles_keyboard_layout_is_valid "${layout}"; then
    warn "invalid keyboard layout: ${layout} (expected us or jis)"
    return 1
  fi

  mkdir -p "$(dirname "${target}")"
  if [[ ! -f "${target}" ]] || [[ "$(tr -d '[:space:]' <"${target}")" != "${layout}" ]]; then
    printf '%s\n' "${layout}" >"${target}"
    log "Set built-in keyboard layout to ${layout} (${target})"
  else
    log "Built-in keyboard layout: ${layout}"
  fi
}

ensure_starship() {
  if command -v starship >/dev/null 2>&1; then
    return 0
  fi

  log "Installing starship"

  if command -v brew >/dev/null 2>&1; then
    if ! brew install starship; then
      warn "Homebrew install failed; falling back to pinned starship installer"
    fi
  fi

  if ! command -v starship >/dev/null 2>&1; then
    bash "${SCRIPT_DIR}/install-starship.sh" "${HOME}/.local/bin"
    export PATH="${HOME}/.local/bin:${PATH}"
  fi

  if ! command -v starship >/dev/null 2>&1; then
    warn "starship install failed; the prompt stays the default zsh theme until it is on PATH"
    return 1
  fi
}

# Optional AI content repo. Opt-in via --with-agent-config; not pinned by design.
ensure_agent_config() {
  local dir url
  dir="${DOTFILES_AI_DIR:-${HOME}/.config/oh-my-agents}"
  url="${DOTFILES_AI_REPO:-https://github.com/lifeneatify/oh-my-agents.git}"

  if [[ -d "${dir}/.git" ]]; then
    if git -C "${dir}" remote get-url origin >/dev/null 2>&1; then
      log "Updating agent config at ${dir}"
      git -C "${dir}" pull --ff-only || warn "agent config pull failed; leaving ${dir} as it is"
    else
      log "Agent config at ${dir} has no origin; skipping pull"
    fi
    return 0
  fi

  if [[ -e "${dir}" ]]; then
    warn "${dir} exists but is not a git checkout; leaving it alone"
    return 0
  fi

  log "Cloning agent config into ${dir}"
  mkdir -p "$(dirname "${dir}")"
  git clone "${url}" "${dir}" || warn "agent config clone failed (${url}). Create the repo, then re-run."
}

ensure_antidote() {
  local antidote_dir antidote_repo
  antidote_dir="${HOME}/.local/share/antidote"
  antidote_repo="https://github.com/mattmc3/antidote.git"

  if [[ -d "${antidote_dir}/.git" ]]; then
    log "Antidote already available at ${antidote_dir}"
    return 0
  fi

  if ! command -v git >/dev/null 2>&1; then
    warn "git is required to install antidote into ${antidote_dir}"
    return 1
  fi

  mkdir -p "$(dirname "${antidote_dir}")"

  if [[ -d "${antidote_dir}" ]]; then
    if [[ -n "$(find "${antidote_dir}" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]]; then
      warn "${antidote_dir} exists but is not an antidote git clone; move it aside and re-run"
      return 1
    fi
    rmdir "${antidote_dir}" 2>/dev/null || true
  fi

  log "Cloning antidote into ${antidote_dir}"
  git clone --depth=1 "${antidote_repo}" "${antidote_dir}"
}

install_linux_packages() {
  local package_file line
  local -a packages

  package_file="${REPO_DIR}/packages/linux.txt"
  [[ -f "${package_file}" ]] || return 0
  dotfiles_is_linux || return 0

  if ! command -v apt-get >/dev/null 2>&1; then
    warn "packages/linux.txt exists but apt-get is unavailable; skipping"
    return 0
  fi

  while IFS= read -r line || [[ -n "${line}" ]]; do
    line="${line%%#*}"
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    [[ -n "${line}" ]] && packages+=("${line}")
  done <"${package_file}"

  ((${#packages[@]} > 0)) || return 0

  log "Installing Linux packages from ${package_file}"
  sudo apt-get update
  sudo apt-get install -y "${packages[@]}"
}

ensure_link() {
  local link="${HOME}/.dotfiles"
  local repo_real link_real

  repo_real="$(cd -- "${REPO_DIR}" && pwd -P)"
  if [[ -e "${link}" ]]; then
    link_real="$(cd -- "${link}" && pwd -P)"
  else
    link_real=""
  fi

  if [[ "${repo_real}" == "${link_real}" && ! -L "${link}" ]]; then
    return 0
  fi

  warn "checkout is ${repo_real}; move it to ${link} (do not symlink from ~/dotfiles)"
}

diff_is_empty() {
  [[ -z "$(cm status --include=files 2>/dev/null)" ]]
}

print_gui_reminders() {
  dotfiles_gui || return 0

  cat <<'EOF'
==> GUI reminders
- Run scripts/macos-defaults.sh when you are ready to apply macOS preference changes.
- Review Accessibility / Input Monitoring permissions for Hammerspoon and Karabiner-Elements.
EOF
}

main() {
  local do_apply=0 assume_yes=0 disable_secrets=0 with_agent_config=0 create_link=1 profile="" keyboard_layout=""

  while (($# > 0)); do
    case "$1" in
    --apply) do_apply=1 ;;
    --yes) assume_yes=1 ;;
    --no-secrets) disable_secrets=1 ;;
    --with-agent-config) with_agent_config=1 ;;
    --profile)
      if (($# < 2)); then
        warn "missing value for --profile (expected home, office, tmp, or linux)"
        usage
        exit 1
      fi
      profile="$2"
      shift
      ;;
    --profile=*) profile="${1#*=}" ;;
    --keyboard-layout)
      if (($# < 2)); then
        warn "missing value for --keyboard-layout (expected us or jis)"
        usage
        exit 1
      fi
      keyboard_layout="$2"
      shift
      ;;
    --keyboard-layout=*) keyboard_layout="${1#*=}" ;;
    --no-link) create_link=0 ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      warn "unknown argument: $1"
      usage
      exit 1
      ;;
    esac
    shift
  done

  ensure_chezmoi
  select_profile "${profile}" "${assume_yes}"
  ensure_source_dir
  write_profile
  ensure_keyboard_layout "${keyboard_layout}" "${assume_yes}"
  if [[ -d "${REPO_DIR}/.git" && -x "${REPO_DIR}/.githooks/pre-commit" ]]; then
    git -C "${REPO_DIR}" config core.hooksPath .githooks
  fi
  # shfmt/IDE read .editorconfig; chezmoi source of truth is dot_editorconfig → ~/.editorconfig
  if [[ -f "${REPO_DIR}/dot_editorconfig" ]]; then
    ln -sfn dot_editorconfig "${REPO_DIR}/.editorconfig"
  fi
  ensure_secrets_example "${disable_secrets}"
  install_linux_packages
  ensure_starship
  if ((with_agent_config)); then
    ensure_agent_config
  fi
  ensure_antidote

  ((create_link)) && ensure_link

  log "Diff against ${HOME}"
  cm --no-pager diff || true

  if ((do_apply)); then
    if ! diff_is_empty && ((! assume_yes)); then
      if [[ ! -t 0 ]]; then
        warn "diff is not empty and stdin is not a TTY; re-run with --yes"
        exit 1
      fi
      printf 'Apply these changes to %s? [y/N] ' "${HOME}"
      read -r answer
      [[ "${answer}" == y || "${answer}" == Y ]] || {
        log "Aborted"
        exit 0
      }
    fi
    log "Running chezmoi apply"
    cm apply
  else
    log "Dry run only. Re-run with --apply to write to ${HOME}"
  fi

  print_gui_reminders
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
