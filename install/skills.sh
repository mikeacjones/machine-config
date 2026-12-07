#!/usr/bin/env bash
# Our skills repo (github.com/mikeacjones/skills, private): clone or update it, then
# link every skill into each agent CLI's user skill directory:
#
#   ~/.claude/skills          Claude Code
#   ~/.agents/skills          Codex, and other Agent Skills-compatible tools
#   ~/.gemini/config/skills   Antigravity CLI (agy) and the Antigravity app
#
# Every skill source is a submodule of that repo (Matt Pocock's skills at
# vendor/mattpocock-skills, ours under skills/). Submodules are not pinned: the
# repo's scripts/pull-all.sh (set up here as `git pull-all`) puts each one on its
# repo's default branch at the latest commit, whatever commit the skills repo
# recorded, and leaves one with local commits alone. This script also sets
# submodule.recurse and pull.rebase so a plain `git pull` there updates every
# submodule too. Each linked entry is a symlink into the clone, so update.sh
# (which runs this with --pull) keeps every CLI current.
#
# Skills under deprecated/ and misc/ are not linked (Matt's rule for his own
# repo). Entries we didn't make are left alone: a real directory with a skill's
# name is reported, not replaced, and only broken symlinks into the clone
# (skills that were removed or moved) are pruned.
#
#   install/skills.sh           clone if missing, update submodules, link
#   install/skills.sh --pull    also pull the skills repo itself first
set -euo pipefail

REPO_SLUG="mikeacjones/skills"
SKILLS_REPO="$HOME/Source/skills"
DESTS=("$HOME/.claude/skills" "$HOME/.agents/skills" "$HOME/.gemini/config/skills")

if [ ! -d "$SKILLS_REPO/.git" ]; then
  # Private repo: needs a signed-in gh. Don't fail the whole bootstrap over it.
  if ! gh auth status >/dev/null 2>&1; then
    echo "skip: gh is not signed in, so $REPO_SLUG can't be cloned."
    echo "      Run 'gh auth login', then re-run install/skills.sh."
    exit 0
  fi
  echo "cloning $REPO_SLUG -> $SKILLS_REPO"
  mkdir -p "$(dirname "$SKILLS_REPO")"
  gh repo clone "$REPO_SLUG" "$SKILLS_REPO" -- --quiet
fi

# `git pull` updates the submodules to the commits the skills repo records (its
# update-submodules workflow keeps those at the latest), staying on their branches;
# `git pull-all` fast-forwards them to the latest right away. Local config only.
git -C "$SKILLS_REPO" config submodule.recurse true
git -C "$SKILLS_REPO" config pull.rebase true
git -C "$SKILLS_REPO" config alias.pull-all '!scripts/pull-all.sh'

if [ "${1:-}" = "--pull" ]; then
  echo "updating $SKILLS_REPO"
  git -C "$SKILLS_REPO" pull-all
else
  git -C "$SKILLS_REPO" pull-all --no-pull
fi

names=()
srcs=()
while IFS= read -r -d '' skill_md; do
  src="$(dirname "$skill_md")"
  names+=("$(basename "$src")")
  srcs+=("$src")
done < <(find "$SKILLS_REPO" -name SKILL.md -not -path '*/.*/*' -not -path '*/node_modules/*' \
  -not -path '*/deprecated/*' -not -path '*/misc/*' -print0)

for dest in "${DESTS[@]}"; do
  mkdir -p "$dest"

  # Prune links into the clone whose skill is gone.
  for entry in "$dest"/*; do
    [ -L "$entry" ] || continue
    case "$(readlink "$entry")" in
      "$SKILLS_REPO"/*) [ -e "$entry" ] || { rm "$entry"; echo "pruned $entry"; } ;;
    esac
  done

  linked=0
  for i in "${!names[@]}"; do
    target="$dest/${names[$i]}"
    if [ -e "$target" ] && [ ! -L "$target" ]; then
      echo "warning: $target is a real directory, not ours; left alone"
      continue
    fi
    ln -sfn "${srcs[$i]}" "$target"
    linked=$((linked + 1))
  done
  echo "linked $linked skills into $dest"
done
