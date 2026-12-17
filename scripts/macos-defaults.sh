#!/usr/bin/env bash
# Idempotent macOS defaults reset (tested against macOS 27.x / Darwin 27).
# Safe to re-run: always force-writes the desired state.
# Dock app icons are intentionally left untouched.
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

###############################################################################
# Trackpad
###############################################################################
echo "--> Trackpad"

# Tap to click
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

# Secondary click = two-finger (not corner).
# On macOS 26+/27, host-domain cornerClickBehavior must be 0 or System Settings
# flips TrackpadRightClick back off.
defaults write com.apple.AppleMultitouchTrackpad TrackpadRightClick -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadRightClick -bool true
defaults write com.apple.AppleMultitouchTrackpad TrackpadCornerSecondaryClick -int 0
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadCornerSecondaryClick -int 0
defaults -currentHost write NSGlobalDomain com.apple.trackpad.enableSecondaryClick -bool true
defaults -currentHost write NSGlobalDomain com.apple.trackpad.trackpadCornerClickBehavior -int 0

# Three-finger tap: Lookup & data detectors
defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerTapGesture -int 2
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerTapGesture -int 2
defaults -currentHost write NSGlobalDomain com.apple.trackpad.threeFingerTapGesture -int 2

# Three-finger drag (may also need Accessibility permission once in System Settings)
defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerDrag -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerDrag -bool true
defaults -currentHost write NSGlobalDomain com.apple.trackpad.threeFingerDragGesture -bool true

###############################################################################
# Keyboard
###############################################################################
echo "--> Keyboard"

# Use F1-F12 as media/feature keys, not standard function keys (logout/reboot often required)
defaults write NSGlobalDomain com.apple.keyboard.fnState -bool false

# Full Keyboard Access: All controls
defaults write NSGlobalDomain AppleKeyboardUIMode -int 3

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
# Dock (behavior only - does not modify pinned apps)
###############################################################################
echo "--> Dock"

defaults write com.apple.dock orientation -string bottom
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock minimize-to-application -bool true
defaults write com.apple.dock mineffect -string scale
defaults write com.apple.dock show-recents -bool false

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
# Apply
###############################################################################
echo "--> Restarting UI agents"
# Do not kill cfprefsd here - it races with the verify reads below.
killall Dock Finder SystemUIServer 2>/dev/null || true
sleep 1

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

check "tap-to-click" "1" "$(defaults read com.apple.AppleMultitouchTrackpad Clicking 2>/dev/null || echo missing)"
check "secondary-click" "1" "$(defaults read com.apple.AppleMultitouchTrackpad TrackpadRightClick 2>/dev/null || echo missing)"
check "host.enableSecondaryClick" "1" "$(defaults -currentHost read NSGlobalDomain com.apple.trackpad.enableSecondaryClick 2>/dev/null || echo missing)"
check "host.cornerClickBehavior" "0" "$(defaults -currentHost read NSGlobalDomain com.apple.trackpad.trackpadCornerClickBehavior 2>/dev/null || echo missing)"
check "three-finger-tap" "2" "$(defaults read com.apple.AppleMultitouchTrackpad TrackpadThreeFingerTapGesture 2>/dev/null || echo missing)"
check "three-finger-drag" "1" "$(defaults read com.apple.AppleMultitouchTrackpad TrackpadThreeFingerDrag 2>/dev/null || echo missing)"
check "fn-as-standard" "0" "$(defaults read NSGlobalDomain com.apple.keyboard.fnState 2>/dev/null || echo missing)"
check "dock.orientation" "bottom" "$(defaults read com.apple.dock orientation 2>/dev/null || echo missing)"
check "dock.autohide" "1" "$(defaults read com.apple.dock autohide 2>/dev/null || echo missing)"
check "hotcorner.br" "10" "$(defaults read com.apple.dock wvous-br-corner 2>/dev/null || echo missing)"
check "finder.search-scope" "SCcf" "$(defaults read com.apple.finder FXDefaultSearchScope 2>/dev/null || echo missing)"
check "finder.folders-first" "1" "$(defaults read com.apple.finder _FXSortFoldersFirst 2>/dev/null || echo missing)"
check "show-extensions" "1" "$(defaults read NSGlobalDomain AppleShowAllExtensions 2>/dev/null || echo missing)"

echo "==> Done."
echo "    Note: F-key changes may need logout once."
echo "    Re-run anytime: scripts/macos-defaults.sh"
