#!/usr/bin/env bash
# Apply Rex's macOS UI/appearance preferences via `defaults`.
# Keybindings live in home/.config/rex/init.lua (symlinked by install/link.sh);
# appearance, font, theme, and workspace preferences are stored in com.superlogical.rex.
# Custom themes (imported from Ghostty theme files) live in rex/custom-themes.json:
# Rex stores them as one JSON blob in Workspace.customThemes, and the dark/light
# theme IDs below point into it.
# Safe to run even before Rex.app is installed — Rex picks them up on launch.
#
# Left out on purpose: RexSync.servers (remote hosts by LAN address), session and
# activity state, and Sparkle updater keys.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOMAIN="com.superlogical.rex"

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
