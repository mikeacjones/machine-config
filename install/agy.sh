#!/usr/bin/env bash
# Antigravity CLI (`agy`): install it if missing, then apply our settings from agy/.
#
#   agy/settings.json     -> merged into ~/.gemini/antigravity-cli/settings.json
#   agy/keybindings.json  -> copied to   ~/.gemini/antigravity-cli/keybindings.json
#   agy/config.json       -> merged into ~/.gemini/config/config.json (plugins)
#
# Copies and merges, not symlinks: agy replaces settings.json in one step when it
# saves, which would turn a symlink into a plain file. Merging (ours on top of
# what is there) keeps machine-local keys such as trustedWorkspaces and gcp,
# which stay out of the repo. To bring a change made in agy back into the repo,
# copy the keys you want into agy/settings.json by hand.
#
# colorScheme is "terminal", so agy uses the terminal's colors (the Rex theme).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$REPO_ROOT/agy"
AGY_DIR="$HOME/.gemini/antigravity-cli"
CONFIG_DIR="$HOME/.gemini/config"
export PATH="$HOME/.local/bin:$PATH" # where the installer puts agy

command -v jq >/dev/null 2>&1 || { echo "error: jq is required"; exit 1; }

if command -v agy >/dev/null 2>&1; then
  echo "agy already installed ($(agy --version))."
else
  echo "Installing agy..."
  # The official installer runs `agy install`, which edits shell profiles (PATH,
  # alias purging) and can't be told not to. ~/.zshrc and friends are symlinks
  # into home/, so put back any change it makes there if home/ was clean before.
  home_was_clean=0
  [ -z "$(git -C "$REPO_ROOT" status --porcelain -- home)" ] && home_was_clean=1
  curl -fsSL https://antigravity.google/cli/install.sh | bash
  if [ -n "$(git -C "$REPO_ROOT" status --porcelain -- home)" ]; then
    if [ "$home_was_clean" -eq 1 ]; then
      echo "Reverting the installer's edits to tracked dotfiles in home/ (PATH already set in .zshrc/.bashrc)."
      git -C "$REPO_ROOT" checkout -- home
    else
      echo "warning: home/ has changes; check 'git -C $REPO_ROOT diff -- home' for edits by the agy installer."
    fi
  fi
fi

merge_json() { # <ours> <dest>: write dest = dest * ours (ours wins), mode 600
  local ours="$1" dest="$2" tmp
  mkdir -p "$(dirname "$dest")"
  tmp="$(mktemp "$dest.XXXXXX")"
  if [ -f "$dest" ]; then
    jq -s '.[0] * .[1]' "$dest" "$ours" >"$tmp"
  else
    jq . "$ours" >"$tmp"
  fi
  chmod 600 "$tmp"
  mv "$tmp" "$dest"
  echo "merged $(basename "$ours") -> $dest"
}

merge_json "$SRC/settings.json" "$AGY_DIR/settings.json"
merge_json "$SRC/config.json" "$CONFIG_DIR/config.json"
install -m 600 "$SRC/keybindings.json" "$AGY_DIR/keybindings.json"
echo "copied keybindings.json -> $AGY_DIR/keybindings.json"
