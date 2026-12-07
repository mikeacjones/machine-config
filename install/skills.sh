#!/usr/bin/env bash
# Our skills repo (github.com/mikeacjones/skills, private): clone or update it, then
# link every skill into each agent CLI's user skill directory:
#
#   ~/.claude/skills          Claude Code
#   ~/.agents/skills          Codex, and other Agent Skills-compatible tools
#   ~/.gemini/config/skills   Antigravity CLI (agy) and the Antigravity app
#
# Every skill source is a submodule of that repo (Matt Pocock's skills at
# vendor/mattpocock-skills, ours under skills/). Submodules are not pinned: each
# one is put on its repo's default branch and fast-forwarded to the latest commit
# there, whatever commit the skills repo recorded. One with local commits is
# reported and left alone. Each linked entry is a symlink into the clone, so
# update.sh (which runs this with --pull) keeps every CLI current.
#
# Skills under deprecated/ and misc/ are not linked (Matt's rule for his own
# repo). Entries we didn't make are left alone: a real directory with a skill's
# name is reported, not replaced, and only broken symlinks into the clone
# (skills that were removed or moved) are pruned.
#
#   install/skills.sh           clone if missing, update submodules, link
#   install/skills.sh --pull    also `git pull --ff-only` the skills repo itself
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
elif [ "${1:-}" = "--pull" ]; then
  echo "updating $SKILLS_REPO"
  git -C "$SKILLS_REPO" pull --ff-only --quiet
fi

# Check out any new submodule, then move each to the tip of its default branch.
git -C "$SKILLS_REPO" submodule sync --quiet
git -C "$SKILLS_REPO" submodule update --init --quiet
# shellcheck disable=SC2016 # expanded by `git submodule foreach`, not here
git -C "$SKILLS_REPO" submodule foreach --quiet '
  git fetch --quiet origin
  git remote set-head origin --auto >/dev/null
  default=$(git rev-parse --abbrev-ref origin/HEAD); default=${default#origin/}
  current=$(git branch --show-current)
  if [ -z "$current" ]; then
    git switch --quiet "$default" 2>/dev/null || git switch --quiet --track "origin/$default"
    current=$default
  fi
  if [ "$current" != "$default" ]; then
    echo "note: $sm_path is on $current, not $default; not updated"
  elif git merge --quiet --ff-only "origin/$default" 2>/dev/null; then
    echo "$sm_path: $default @ $(git log -1 --format=%h)"
  else
    echo "warning: $sm_path has local commits on $default; not updated"
  fi
'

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
