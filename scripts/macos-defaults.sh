#!/usr/bin/env bash
# Idempotent macOS defaults reset (tested against macOS 27.x / Darwin 27).
# Safe to re-run: always force-writes the desired state.
# Dock app icons are pinned to a fixed minimal set via dockutil (skipped if missing).
set -euo pipefail

echo "==> Resetting macOS defaults (macOS $(sw_vers -productVersion))"

# Close System Settings so it cannot overwrite prefs while we write.
osascript -e 'tell application "System Settings" to quit' >/dev/null 2>&1 || true
osascript -e 'tell application "System Preferences" to quit' >/dev/null 2>&1 || true

run_sudo() {
  if sudo -n true 2>/dev/null; then
    sudo "$@"
    return 0
  fi
  echo "    skipped (needs sudo): $*"
  return 1
}

# Desktop Macs have no built-in trackpad. Avoid naming specific models.
HW_MODEL="$(sysctl -n hw.model 2>/dev/null || true)"
IS_DESKTOP_MAC=0
if [[ -n "${HW_MODEL}" && "${HW_MODEL}" != MacBook* ]]; then
  IS_DESKTOP_MAC=1
fi

###############################################################################
# Trackpad (built-in trackpad Macs only)
###############################################################################
echo "--> Trackpad"

if ((IS_DESKTOP_MAC)); then
  echo "    skipped (desktop Mac)"
else
  # Tap to click
  defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
  defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
  defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
  defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

  # Secondary click = click in the bottom-right corner (not two-finger).
  # TrackpadCornerSecondaryClick: 1 = bottom-left, 2 = bottom-right.
  # On macOS 26+/27 the host-domain values below are what System Settings
  # persists for corner mode; they must match or System Settings flips the
  # selection back when it is opened.
  defaults write com.apple.AppleMultitouchTrackpad TrackpadRightClick -bool false
  defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadRightClick -bool false
  defaults write com.apple.AppleMultitouchTrackpad TrackpadCornerSecondaryClick -int 2
  defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadCornerSecondaryClick -int 2
  defaults -currentHost write NSGlobalDomain com.apple.trackpad.enableSecondaryClick -bool false
  defaults -currentHost write NSGlobalDomain com.apple.trackpad.trackpadCornerClickBehavior -int 1

  # Three-finger tap: Lookup & data detectors
  defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerTapGesture -int 2
  defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerTapGesture -int 2
  defaults -currentHost write NSGlobalDomain com.apple.trackpad.threeFingerTapGesture -int 2

  # Three-finger drag (may also need Accessibility permission once in System Settings)
  defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerDrag -bool true
  defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerDrag -bool true
  defaults -currentHost write NSGlobalDomain com.apple.trackpad.threeFingerDragGesture -bool true
fi

###############################################################################
# Mouse (desktop Macs)
###############################################################################
echo "--> Mouse"

if ((IS_DESKTOP_MAC)); then
  # Disable natural scrolling on desktop Macs (no built-in trackpad)
  defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false
  # Faster pointer tracking with linear (non-accelerated) movement
  defaults write NSGlobalDomain com.apple.mouse.scaling -float 3.0
  defaults write NSGlobalDomain com.apple.mouse.linear -bool true
else
  echo "    skipped (desktop Mac)"
fi

###############################################################################
# Keyboard
###############################################################################
echo "--> Keyboard"

# Use F1-F12 as media/feature keys, not standard function keys (logout/reboot often required)
defaults write NSGlobalDomain com.apple.keyboard.fnState -bool false

# Full Keyboard Access: All controls
defaults write NSGlobalDomain AppleKeyboardUIMode -int 3

# Show Input menu in menu bar
defaults write com.apple.TextInputMenu visible -bool true

# Disable smart quotes, smart dashes, and spelling autocorrection for code
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false

# Speed up window resize animations
defaults write NSGlobalDomain NSWindowResizeTime -float 0.001

# Remove Caps<->Control remapping left by older versions of this script.
LAUNCH_AGENT_PLIST="${HOME}/Library/LaunchAgents/com.user.hidutil-caps-ctrl.plist"
if [[ -f "${LAUNCH_AGENT_PLIST}" ]]; then
  launchctl bootout "gui/$(id -u)" "${LAUNCH_AGENT_PLIST}" 2>/dev/null ||
    launchctl unload -w "${LAUNCH_AGENT_PLIST}" 2>/dev/null || true
  rm -f "${LAUNCH_AGENT_PLIST}"
fi
hidutil property --set '{"UserKeyMapping":[]}' >/dev/null 2>&1 || true
defaults -currentHost delete -g "com.apple.keyboard.modifiermapping.0-0-0" 2>/dev/null || true

###############################################################################
# Power management (desktop Macs)
###############################################################################
echo "--> Power"

if ((IS_DESKTOP_MAC)); then
  # Stay awake, keep disks/display on a 10-minute idle timer, restart after
  # power loss, allow Wake on LAN, and disable Power Nap.
  if run_sudo pmset -a sleep 0 displaysleep 10 disksleep 10 autorestart 1 womp 1 powernap 0; then
    echo "    applied"
  else
    echo "    skipped or failed"
  fi
else
  echo "    skipped (desktop Mac)"
fi

###############################################################################
# Dock (behavior)
###############################################################################
echo "--> Dock"

defaults write com.apple.dock orientation -string bottom
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock minimize-to-application -bool true
defaults write com.apple.dock mineffect -string scale
defaults write com.apple.dock show-recents -bool false

###############################################################################
# Dock pinned items - Finder (always first), Apps, Launchpad, App Store,
# Ghostty. Each item is checked for existence and skipped when absent.
# Requires dockutil; skipped when it is not installed.
###############################################################################
echo "--> Dock items"

dock_expected=0
dock_apps=(
  "/System/Library/CoreServices/Finder.app"
  "/System/Applications/Apps.app"
  "/System/Applications/Launchpad.app"
  "/System/Applications/App Store.app"
  "/Applications/Ghostty.app"
)

if command -v dockutil >/dev/null 2>&1; then
  dockutil --remove all --no-restart >/dev/null 2>&1 || true
  for app in "${dock_apps[@]}"; do
    if [[ ! -e "${app}" ]]; then
      echo "    skipped (not found): ${app}"
      continue
    fi
    # Finder is always pinned first and preserved by `dockutil --remove all`.
    if [[ "${app}" == "/System/Library/CoreServices/Finder.app" ]]; then
      continue
    fi
    dockutil --add "${app}" --no-restart >/dev/null 2>&1 || true
    dock_expected=$((dock_expected + 1))
  done
else
  echo "    skipped (dockutil not installed)"
fi

###############################################################################
# Hot corners - bottom-right: Put Display to Sleep
#  0: no-op  2: Mission Control  3: Application Windows  4: Desktop
#  5: Start Screen Saver  6: Disable Screen Saver  10: Put Display to Sleep
#  11: Launchpad  12: Notification Center  13: Lock Screen
###############################################################################
echo "--> Hot corners"

defaults write com.apple.dock wvous-br-corner -int 10
defaults write com.apple.dock wvous-br-modifier -int 0
defaults write com.apple.dock wvous-tl-corner -int 0
defaults write com.apple.dock wvous-tl-modifier -int 0
defaults write com.apple.dock wvous-tr-corner -int 0
defaults write com.apple.dock wvous-tr-modifier -int 0
defaults write com.apple.dock wvous-bl-corner -int 0
defaults write com.apple.dock wvous-bl-modifier -int 0

###############################################################################
# Finder
###############################################################################
echo "--> Finder"

defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"
defaults write com.apple.finder _FXSortFoldersFirst -bool true
defaults write com.apple.finder _FXSortFoldersFirstOnDesktop -bool true
defaults write NSGlobalDomain AppleShowAllExtensions -bool true
defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false
defaults write com.apple.finder ShowStatusBar -bool true
defaults write com.apple.finder ShowPathbar -bool true

if ((IS_DESKTOP_MAC)); then
  # Show disks and mounted servers on the desktop
  defaults write com.apple.finder ShowHardDrivesOnDesktop -bool true
  defaults write com.apple.finder ShowExternalHardDrivesOnDesktop -bool true
  defaults write com.apple.finder ShowMountedServersOnDesktop -bool true
fi

###############################################################################
# Date & Time
###############################################################################
echo "--> Date & Time"

defaults write NSGlobalDomain AppleICUForce24HourTime -bool true
defaults write NSGlobalDomain AppleICUForce12HourTime -bool false
defaults write com.apple.menuextra.clock Show24Hour -bool true

###############################################################################
# Firewall
###############################################################################
echo "--> Firewall"

FIREWALL="/usr/libexec/ApplicationFirewall/socketfilterfw"
if [[ -x "${FIREWALL}" ]]; then
  firewall_state="$("${FIREWALL}" --getglobalstate 2>/dev/null || true)"
  if grep -qi "enabled" <<<"${firewall_state}"; then
    echo "    already enabled"
  else
    if run_sudo "${FIREWALL}" --setglobalstate on; then
      echo "    enabled"
    fi
  fi
else
  echo "    skipped (socketfilterfw not found)"
fi

###############################################################################
# Symbolic hotkeys
#   parameters: [ascii, keycode, modifier mask]
#   Ctrl = 262144, Cmd = 1048576, Cmd+Shift = 1179648, Cmd+Ctrl+Shift = 1441792
#   Space = ascii 32, keycode 49
#   28/29 full screen -> file / clipboard
#   30/31 selection   -> file / clipboard
#   60    select the previous input source
#   64    show Spotlight search
###############################################################################
echo "--> Symbolic hotkeys"

SHOT_PLIST="${HOME}/Library/Preferences/com.apple.symbolichotkeys.plist"
set_hotkey() {
  local id="$1" ascii="$2" keycode="$3" mods="$4"
  local enabled="${5:-true}"
  local base=":AppleSymbolicHotKeys:${id}"
  if ! /usr/libexec/PlistBuddy -c "Print ${base}" "${SHOT_PLIST}" >/dev/null 2>&1; then
    /usr/libexec/PlistBuddy \
      -c "Add ${base} dict" \
      -c "Add ${base}:enabled bool ${enabled}" \
      -c "Add ${base}:value dict" \
      -c "Add ${base}:value:type string standard" \
      -c "Add ${base}:value:parameters array" \
      -c "Add ${base}:value:parameters:0 integer ${ascii}" \
      -c "Add ${base}:value:parameters:1 integer ${keycode}" \
      -c "Add ${base}:value:parameters:2 integer ${mods}" \
      "${SHOT_PLIST}" || echo "    warn: could not add hotkey ${id}"
    return 0
  fi
  /usr/libexec/PlistBuddy -c "Set ${base}:enabled ${enabled}" "${SHOT_PLIST}"
  /usr/libexec/PlistBuddy -c "Set ${base}:value:parameters:0 ${ascii}" "${SHOT_PLIST}"
  /usr/libexec/PlistBuddy -c "Set ${base}:value:parameters:1 ${keycode}" "${SHOT_PLIST}"
  /usr/libexec/PlistBuddy -c "Set ${base}:value:parameters:2 ${mods}" "${SHOT_PLIST}"
}

if [[ ! -f "${SHOT_PLIST}" ]]; then
  /usr/libexec/PlistBuddy -c "Add :AppleSymbolicHotKeys dict" "${SHOT_PLIST}" >/dev/null
fi

set_hotkey 28 51 20 1441792 # full screen -> file:      Cmd+Ctrl+Shift+3
set_hotkey 29 51 20 1179648 # full screen -> clipboard: Cmd+Shift+3
set_hotkey 30 52 21 1441792 # selection   -> file:      Cmd+Ctrl+Shift+4
set_hotkey 31 52 21 1179648 # selection   -> clipboard: Cmd+Shift+4
set_hotkey 64 32 49 262144 true  # Spotlight search: Ctrl+Space
set_hotkey 60 32 49 1048576 true # previous input source: Cmd+Space
killall cfprefsd 2>/dev/null || true

###############################################################################
# Apply
###############################################################################
echo "--> Restarting UI agents"
# Do not kill cfprefsd here - it races with the verify reads below.
killall Dock Finder SystemUIServer 2>/dev/null || true
sleep 1

# Apply trackpad and symbolic-hotkey changes immediately instead of waiting
# for the next login.
ACTIVATE_SETTINGS="/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings"
if [[ -x "${ACTIVATE_SETTINGS}" ]]; then
  "${ACTIVATE_SETTINGS}" -u || true
else
  echo "    skipped (activateSettings not found)"
fi

###############################################################################
# Verify (print actual values after write)
###############################################################################
echo "--> Verify"
check() {
  local label="$1" expected="$2" actual="$3"
  if [[ "${actual}" == "${expected}" ]]; then
    printf '    OK  %-28s = %s\n' "${label}" "${actual}"
  else
    printf '    !!  %-28s = %s (want %s)\n' "${label}" "${actual}" "${expected}"
  fi
}

if ((IS_DESKTOP_MAC)); then
  pm_value() {
    awk -v key="$1" '$1 == key { print $2; exit }' <<<"$(pmset -g 2>/dev/null || true)"
  }
  check "natural-scrolling" "0" "$(defaults read NSGlobalDomain com.apple.swipescrolldirection 2>/dev/null || echo missing)"
  check "mouse.scaling" "3" "$(defaults read NSGlobalDomain com.apple.mouse.scaling 2>/dev/null || echo missing)"
  check "mouse.linear" "1" "$(defaults read NSGlobalDomain com.apple.mouse.linear 2>/dev/null || echo missing)"
  check "power.sleep" "0" "$(pm_value sleep)"
  check "power.displaysleep" "10" "$(pm_value displaysleep)"
  check "power.womp" "1" "$(pm_value womp)"
  check "power.powernap" "0" "$(pm_value powernap)"
  check "finder.desktop-harddrives" "1" "$(defaults read com.apple.finder ShowHardDrivesOnDesktop 2>/dev/null || echo missing)"
  check "finder.desktop-external" "1" "$(defaults read com.apple.finder ShowExternalHardDrivesOnDesktop 2>/dev/null || echo missing)"
  check "finder.desktop-servers" "1" "$(defaults read com.apple.finder ShowMountedServersOnDesktop 2>/dev/null || echo missing)"
else
  check "tap-to-click" "1" "$(defaults read com.apple.AppleMultitouchTrackpad Clicking 2>/dev/null || echo missing)"
  check "secondary-click-corner" "2" "$(defaults read com.apple.AppleMultitouchTrackpad TrackpadCornerSecondaryClick 2>/dev/null || echo missing)"
  check "secondary-click-twofinger" "0" "$(defaults read com.apple.AppleMultitouchTrackpad TrackpadRightClick 2>/dev/null || echo missing)"
  check "host.cornerClickBehavior" "1" "$(defaults -currentHost read NSGlobalDomain com.apple.trackpad.trackpadCornerClickBehavior 2>/dev/null || echo missing)"
  check "host.enableSecondaryClick" "0" "$(defaults -currentHost read NSGlobalDomain com.apple.trackpad.enableSecondaryClick 2>/dev/null || echo missing)"
  check "three-finger-tap" "2" "$(defaults read com.apple.AppleMultitouchTrackpad TrackpadThreeFingerTapGesture 2>/dev/null || echo missing)"
  check "three-finger-drag" "1" "$(defaults read com.apple.AppleMultitouchTrackpad TrackpadThreeFingerDrag 2>/dev/null || echo missing)"
fi
check "fn-as-standard" "0" "$(defaults read NSGlobalDomain com.apple.keyboard.fnState 2>/dev/null || echo missing)"
check "full-keyboard-access" "3" "$(defaults read NSGlobalDomain AppleKeyboardUIMode 2>/dev/null || echo missing)"
check "input-menu-visible" "1" "$(defaults read com.apple.TextInputMenu visible 2>/dev/null || echo missing)"
check "smart-quotes" "0" "$(defaults read NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled 2>/dev/null || echo missing)"
check "smart-dashes" "0" "$(defaults read NSGlobalDomain NSAutomaticDashSubstitutionEnabled 2>/dev/null || echo missing)"
check "spelling-autocorrect" "0" "$(defaults read NSGlobalDomain NSAutomaticSpellingCorrectionEnabled 2>/dev/null || echo missing)"
check "window-resize-time" "0.001" "$(defaults read NSGlobalDomain NSWindowResizeTime 2>/dev/null || echo missing)"
check "dock.orientation" "bottom" "$(defaults read com.apple.dock orientation 2>/dev/null || echo missing)"
check "dock.autohide" "1" "$(defaults read com.apple.dock autohide 2>/dev/null || echo missing)"
check "dock.items" "${dock_expected}" "$(defaults read com.apple.dock persistent-apps 2>/dev/null | grep -c 'file-label' || true)"
check "dock.others" "0" "$(defaults read com.apple.dock persistent-others 2>/dev/null | grep -c 'file-label' || true)"
check "hotcorner.br" "10" "$(defaults read com.apple.dock wvous-br-corner 2>/dev/null || echo missing)"
check "finder.search-scope" "SCcf" "$(defaults read com.apple.finder FXDefaultSearchScope 2>/dev/null || echo missing)"
check "finder.folders-first" "1" "$(defaults read com.apple.finder _FXSortFoldersFirst 2>/dev/null || echo missing)"
check "show-extensions" "1" "$(defaults read NSGlobalDomain AppleShowAllExtensions 2>/dev/null || echo missing)"
check "finder.status-bar" "1" "$(defaults read com.apple.finder ShowStatusBar 2>/dev/null || echo missing)"
check "finder.path-bar" "1" "$(defaults read com.apple.finder ShowPathbar 2>/dev/null || echo missing)"
check "24-hour-time" "1" "$(defaults read NSGlobalDomain AppleICUForce24HourTime 2>/dev/null || echo missing)"
check "clock.show-24-hour" "1" "$(defaults read com.apple.menuextra.clock Show24Hour 2>/dev/null || echo missing)"
hotkey_field() {
  /usr/libexec/PlistBuddy -c "Print :AppleSymbolicHotKeys:$1" "${SHOT_PLIST}" 2>/dev/null || echo missing
}
check "hotkey.spotlight" "true" "$(hotkey_field 64:enabled)"
check "hotkey.spotlight.mods" "262144" "$(hotkey_field 64:value:parameters:2)"
check "hotkey.input-source" "true" "$(hotkey_field 60:enabled)"
check "hotkey.input-source.key" "49" "$(hotkey_field 60:value:parameters:1)"
check "hotkey.input-source.mods" "1048576" "$(hotkey_field 60:value:parameters:2)"

echo "==> Done."
echo "    Note: F-key changes may need logout once."
echo "    Re-run anytime: scripts/macos-defaults.sh"
