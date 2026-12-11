# machine-config

Dotfiles + bootstrap for rapidly setting up a fresh Mac.

## Usage

```sh
git clone https://github.com/mikeacjones/machine-config ~/Source/machine-config
~/Source/machine-config/bootstrap.sh
```

`bootstrap.sh` is idempotent — safe to re-run any time to pick up new tools/configs.

## Updating

```sh
~/Source/machine-config/update.sh
```

`update.sh` upgrades what `bootstrap.sh` installed — Homebrew and the Brewfile's
packages (including the Codex CLI cask), Rust toolchains, zsh plugins, agy, Claude Code and its plugins, and the skills repo (pulled, every submodule moved to its latest commit, new skills linked) — and only touches
what is actually out of date. It never installs anything new or changes settings; use
`bootstrap.sh` for that.

## What it does

1. **Homebrew** — installs it if missing.
2. **Tools** — `brew bundle` from [`Brewfile`](./Brewfile): tmux, uv, gh, ripgrep, hyperfine, go, just, plus Zed, the Codex CLI (`codex` cask), OrbStack (Docker engine and `docker` CLI) and the Iosevka font. Ghostty is installed from its official DMG on ghostty.org.
3. **zsh plugins** — clones `zsh-autosuggestions` and `zsh-syntax-highlighting` into `~/.zsh/` (sourced by `.zshrc`).
4. **Rust** — installs `rustup` via the official installer (`--no-modify-path`; `~/.cargo/bin` is on PATH via `.zshrc`) and sets the `stable` toolchain, then adds the `rust-analyzer` component.
5. **Dotfiles** — symlinks everything under [`home/`](./home) into `$HOME` (mirroring the structure), backing up any existing files to `~/.machine-config-backup/<timestamp>/`.
6. **Rex** — [`install/rex.sh`](./install/rex.sh) installs `Rex.app` if missing, from the DMG listed in Rex's own update feed (Apple Silicon only; the app's signature and notarization are checked before it is copied to `/Applications`, and Rex updates itself after that), then applies Rex's macOS UI/appearance preferences (`com.superlogical.rex` via `defaults`), including our custom themes from [`rex/custom-themes.json`](./rex/custom-themes.json) (dark: Catppuccin Mocha, light: Cassette Tape); keybindings are symlinked from [`home/.config/rex/init.lua`](./home/.config/rex/init.lua).
7. **agy** — [`install/agy.sh`](./install/agy.sh) installs the Antigravity CLI with Google's official installer if missing, then merges [`agy/settings.json`](./agy/settings.json) (vim editor mode, alt-screen rendering, `colorScheme: "terminal"` so it follows the Rex theme, model and permissions) into `~/.gemini/antigravity-cli/settings.json`, copies [`agy/keybindings.json`](./agy/keybindings.json), and merges [`agy/config.json`](./agy/config.json) (swarm plugin) into `~/.gemini/config/config.json`. Merged, not symlinked: agy rewrites settings.json atomically, and machine-local keys (`trustedWorkspaces`, `gcp`) stay out of the repo.
8. **Default editor** — [`install/default-editor.sh`](./install/default-editor.sh) uses `duti` to make Zed the default app for text/source-code file types.
9. **Claude Code** — installs it, then adds the plugin marketplaces and installs the plugins that [`home/.claude/settings.json`](./home/.claude/settings.json) enables (see [Claude Code](#claude-code)).
10. **Skills** — [`install/skills.sh`](./install/skills.sh) clones the private [`mikeacjones/skills`](https://github.com/mikeacjones/skills) repo to `~/Source/skills` (needs `gh auth login`; skipped with a note if not signed in). Every skill source there is a git submodule (Matt Pocock's skills, temporal-demo-buildkit, temporal-developer); each is put on its repo's default branch at the latest commit, not the commit the repo recorded. It sets `submodule.recurse` and `pull.rebase` on the clone, so a plain `git pull` there updates every skill too (to the commits the skills repo's daily/on-push workflow records), and adds `git pull-all` to get the latest immediately. Every skill is then symlinked into `~/.claude/skills` (Claude Code), `~/.agents/skills` (Codex and other Agent Skills tools) and `~/.gemini/config/skills` (agy). Matt's `deprecated/` and `misc/` skills are skipped; broken links into the clone are pruned; real directories are never replaced.
11. **`.env`** — copies [`.env.example`](./.env.example) to `.env` (gitignored, mode 600) if it doesn't exist yet.

## Shell

zsh is the login shell and the one with plugins, prompt and completion (`.zshrc`). Claude
Code runs its commands in `/bin/bash` instead, through `CLAUDE_CODE_SHELL` in
[`home/.claude/settings.json`](./home/.claude/settings.json). `.bashrc` is plain bash: PATH
and aliases only. It has to work in macOS's bash 3.2.

To apply it on an existing machine: `git pull`, then `install/link.sh`, then restart Claude
Code. If `~/.claude/settings.json` is a local file instead of a symlink, `link.sh` backs it
up and replaces it with ours; to keep it, add the `CLAUDE_CODE_SHELL` line to it by hand
and link only `.bashrc`.

## Herdr

`bootstrap.sh` no longer installs Herdr (Rex replaced it). Its setup is kept here for
running by hand: `install/herdr.sh install` installs the app and CLI and applies it. Herdr's
alerts and font also need `brew install terminal-notifier` and
`brew install --cask font-noto-sans-mono`.

Our Herdr setup lives in [`herdr/`](./herdr), mirroring `~/.config/herdr-app/`:

- `layouts/beads.json` — the layout Herdr shows by default: square corners, one background
  color, no borders between same-colored areas, and the beads panel on the right.
- `themes/modus-vivendi.json` / `themes/modus-operandi.json` — the Modus themes (dark / light),
  colors from Protesilaos's palette.
- `settings.json` — font, theme (follows the system's light/dark mode), contrast.
- `mods/` — our own mods: `beads` (the beads panel), `agents-plus` (agents list, usage
  cards, and the beads panel's show/hide), and our copies of Herdr's built-in mods with
  our changes (`*-square`). Copies of built-in mods don't get Herdr's updates.

These are **copied, not symlinked**. Herdr's live reload doesn't follow symlinks: an edit
through a symlinked file or folder is never picked up. So the real files live in
`~/.config/herdr-app/`, and you change them there (Herdr reloads as you save).

```sh
install/herdr.sh capture                 # bring changes from ~/.config/herdr-app into herdr/, then commit
install/herdr.sh capture mods/new-mod    # start tracking something new
install/herdr.sh install                 # install Herdr if missing and apply herdr/ to this machine
install/herdr.sh install --force         # also replace local files that differ from herdr/
```

`install` only adds files this machine is missing. A local file that differs from `herdr/`
may be a newer edit not captured yet, so it's listed, not replaced: `capture` keeps this
machine's version, `install --force` takes the repo's (pulling in changes made on another
machine), backing up each replaced file to
`~/.machine-config-backup/<timestamp>/.config/herdr-app/`. Neither ever deletes files, so
Herdr's own files and state are left alone.

## Claude Code

Global Claude Code config lives under [`home/.claude/`](./home/.claude) and is symlinked
into `~/.claude/` like any other dotfile. The rest of `~/.claude/` (history, sessions,
plugin caches, account-synced skills) is machine state and stays out of the repo.

- `settings.json` — model, theme, attribution, hooks, `env`, and `enabledPlugins`. Claude Code
  writes through the symlink, so changing a setting or enabling a plugin on one machine
  shows up here as a diff to commit.
- `hooks/no-claude-attribution.py` — `PreToolUse` hook that strips Claude attribution
  from commits, PRs, issues and comments before they are published.
- `rules/*.md` — instructions loaded in every project. `commit-pr-style.md` sets the
  commit message and pull request format.
- **Plugins / language servers** — the Go, Rust and Python LSP plugins (`gopls-lsp`,
  `rust-analyzer-lsp`, `pyright-lsp`) are enabled in `settings.json`. The servers they
  start come from the Brewfile (`gopls`, `pyright`) and from rustup
  (`rustup component add rust-analyzer`). To add a plugin, install it with
  `claude plugin install <name>@<marketplace>` and commit the `settings.json` change;
  `bootstrap.sh` installs whatever that file enables.
- **Personal skills** — none yet. Put one at `home/.claude/skills/<name>/SKILL.md`.

### `claude`, `claude2` and `claude3`

Each command signs in with the normal interactive login (`/login`), which keeps that
account's credentials in the macOS Keychain. Claude Code stores the login per config
directory, so `.zshrc` gives `claude2` and `claude3` their own `CLAUDE_CONFIG_DIR` under
`~/.claude-accounts/<name>/`:

- **Per account:** the login, `.claude.json` (account, onboarding, user-scope MCP
  servers), sessions and caches.
- **Shared, symlinked to `~/.claude`:** `projects/` (transcripts and auto memory),
  `skills/`, `plugins/`, `hooks/`, `rules/`, `agents/`, `commands/`, `plans/`,
  `CLAUDE.md`, `settings*.json` and `history.jsonl`. Edit them in `~/.claude`.

The functions create and repair those links on every run. First use per account:

```sh
claude2    # then /login with the second account
claude3    # then /login with the third account
```

An MCP server added with `claude mcp add --scope user` goes into that account's
`.claude.json` only. Add it to each account, or use project-scope `.mcp.json`.

## Layout

```
home/                         # mirrors $HOME — anything here gets symlinked in
  .bashrc
  .zshrc
  .tmux.conf
  .config/ghostty/config.ghostty
  .config/rex/init.lua
  .claude/                    # global Claude Code settings, hooks and rules
Brewfile                      # `brew bundle` tool list
bootstrap.sh                  # main entrypoint
update.sh                     # upgrade what bootstrap installed
.env.example                  # template for machine-local secrets (.env)
install/link.sh               # symlinks home/ -> $HOME
install/rex.sh                # applies Rex UI/appearance defaults
rex/custom-themes.json        # Rex custom themes (Workspace.customThemes blob)
install/agy.sh                # installs agy, applies agy/ settings
install/skills.sh             # clones the skills repo, links skills into each CLI
agy/                          # agy settings, keybindings, plugin config
```

## Adding a new config

Drop the file under `home/` at the path it should live at in `$HOME`, then re-run
`./bootstrap.sh` (or just `install/link.sh`). Because configs are **symlinked**,
editing e.g. `~/.zshrc` later edits the repo copy directly — commit and push to sync.

## Notes

- Terminal: Ghostty (`config.ghostty`, symlinked to `~/.config/ghostty/`) and Rex
  (`init.lua`, symlinked to `~/.config/rex/`, plus UI/appearance preferences in
  `install/rex.sh`). Ghostty also reads
  `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty`; keep only one so
  the two don't layer.
- `.zshrc` has a personal `access-sa-demo` alias pointing at `~/.scripts/...`; that
  script isn't in this repo, so the alias just no-ops until you add it.
- Font: `font-iosevka` (cask) provides the "Iosevka Term" family used by Zed.
- Zed: `settings.json` is symlinked in, and its `auto_install_extensions` block makes
  Zed install csharp, dockerfile, git-firefly, html, macos-classic, mermaid,
  terraform, and toml on first launch. (Zed may rewrite this file via atomic save and
  break the symlink — if extensions/settings drift, just re-run `install/link.sh`.)
