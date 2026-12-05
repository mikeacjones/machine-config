#!/usr/bin/env bash
# Apply Rex's macOS UI/appearance preferences via `defaults`.
# Keybindings live in home/.config/rex/init.lua (symlinked by install/link.sh);
# appearance, font, theme, and workspace preferences are stored in com.superlogical.rex.
# Safe to run even before Rex.app is installed — Rex picks them up on launch.
set -euo pipefail

DOMAIN="com.superlogical.rex"

echo "Applying Rex preferences ($DOMAIN)..."

# Appearance & themes
defaults write "$DOMAIN" Workspace.appearance -string "dark"
defaults write "$DOMAIN" Workspace.darkThemeID -string "whitby-bay"
defaults write "$DOMAIN" Workspace.lightThemeID -string "peach-veranda"

# Terminal font
defaults write "$DOMAIN" Workspace.terminalFontName -string "Iosevka Term"
defaults write "$DOMAIN" Workspace.terminalFontPointSize -float 14

# Tabs & sidebar
defaults write "$DOMAIN" Workspace.tabStyle -string "vertical"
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
