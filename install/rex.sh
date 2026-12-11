#!/usr/bin/env bash
# Install Rex.app if missing, then apply Rex's macOS UI/appearance preferences via `defaults`.
#
# The app comes from the DMG that Rex's own Sparkle update feed lists (Apple Silicon
# only; there is no Homebrew cask). Once installed, Rex updates itself, so update.sh
# has no Rex step.
#
# Keybindings live in home/.config/rex/init.lua (symlinked by install/link.sh);
# appearance, font, theme, and workspace preferences are stored in com.superlogical.rex.
# Custom themes (imported from Ghostty theme files) live in rex/custom-themes.json:
# Rex stores them as one JSON blob in Workspace.customThemes, and the dark/light
# theme IDs below point into it.
# The preferences are safe to write before Rex's first launch — Rex picks them up then.
#
# Left out on purpose: RexSync.servers (remote hosts by LAN address), session and
# activity state, and Sparkle updater keys.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOMAIN="com.superlogical.rex"
APPCAST_URL="https://blob.superlogical.com/public/rex-app/stable-arm64/appcast.xml"

install_rex() {
  if [ -d /Applications/Rex.app ]; then
    echo "Rex already installed."
    return 0
  fi
  if [ "$(uname -m)" != "arm64" ]; then
    echo "Rex ships only for Apple Silicon; skipping the app install on $(uname -m)."
    return 0
  fi

  echo "Installing Rex..."
  local dmg_url tmp
  # The feed lists the newest build first.
  dmg_url=$(curl -fsSL "$APPCAST_URL" | grep -oE 'https://[^"]+\.dmg' | head -1)
  [ -n "$dmg_url" ] || { echo "No DMG found in $APPCAST_URL" >&2; return 1; }
  tmp=$(mktemp -d)
  curl -fsSL -o "$tmp/Rex.dmg" "$dmg_url"
  hdiutil attach -nobrowse -quiet -mountpoint "$tmp/mnt" "$tmp/Rex.dmg"
  # Refuse an app that isn't signed and notarized as it shipped.
  if ! codesign --verify --deep --strict "$tmp/mnt/Rex.app" ||
     ! spctl --assess --type execute "$tmp/mnt/Rex.app"; then
    hdiutil detach -quiet "$tmp/mnt"; rm -rf "$tmp"
    echo "Rex.app in $dmg_url failed its signature check; not installing." >&2
    return 1
  fi
  cp -R "$tmp/mnt/Rex.app" /Applications/
  hdiutil detach -quiet "$tmp/mnt"
  rm -rf "$tmp"
  echo "Installed $(basename "$dmg_url" .dmg)."
}

install_rex

echo "Applying Rex preferences ($DOMAIN)..."

# Custom themes: Monokai and TokyoNight variants, Catppuccin Mocha/Latte, Cassette Tape
defaults write "$DOMAIN" Workspace.customThemes -data "$(xxd -p "$REPO_ROOT/rex/custom-themes.json" | tr -d '\n')"

# Appearance & themes
defaults write "$DOMAIN" Workspace.appearance -string "light"
defaults write "$DOMAIN" Workspace.darkThemeID -string "custom-CDD71A81-3A2D-461D-A984-06FB6611FA97"  # Catppuccin Mocha
defaults write "$DOMAIN" Workspace.lightThemeID -string "custom-E796B7AE-4C62-40F6-A1AD-3C5B4A82B4B2" # Cassette Tape
defaults write "$DOMAIN" Workspace.darkUsesExtendedThemePalette -bool true
defaults write "$DOMAIN" Workspace.interfaceStyle -string "blendTheme"
defaults write "$DOMAIN" Workspace.animationStyle -string "snappy"
defaults write "$DOMAIN" Workspace.appIcon -string "shell"
defaults write "$DOMAIN" Workspace.cursorShadersEnabled -bool false
defaults write "$DOMAIN" Workspace.paneDensity -string "comfortable"

# Terminal font & rendering
defaults write "$DOMAIN" Workspace.terminalFontName -string "Iosevka Term"
defaults write "$DOMAIN" Workspace.terminalFontPointSize -float 15
defaults write "$DOMAIN" Workspace.terminalCharacterSpacing -string "0"
defaults write "$DOMAIN" Workspace.terminalFontSmoothing -bool false
defaults write "$DOMAIN" Workspace.terminalSelectionRoundedCorners -bool true
defaults write "$DOMAIN" Workspace.terminalUseThemePalette -bool false
defaults write "$DOMAIN" Workspace.terminalUsesDisplayP3 -bool false

# Tabs & sidebar
defaults write "$DOMAIN" Workspace.tabStyle -string "vertical"
defaults write "$DOMAIN" Workspace.tabBarEdge -string "top"
defaults write "$DOMAIN" Workspace.tabIconTintMode -string "off"
defaults write "$DOMAIN" Workspace.sidebarPosition -string "left"
defaults write "$DOMAIN" Workspace.sidebarCollapsed -bool false
defaults write "$DOMAIN" Workspace.sidebarShowsActivity -bool false
defaults write "$DOMAIN" Workspace.activityGrouping -string "priority"

# Agents & server
defaults write "$DOMAIN" rex.agents.names-sessions -bool false
defaults write "$DOMAIN" rex.server.automatic-restart-enabled -bool true
defaults write "$DOMAIN" rex.server.block-plugin-reload-enabled -bool false
defaults write "$DOMAIN" rex.server.run-mode -string "bundled"

echo "Done. (Restart Rex if it is currently running to pick up changes.)"
