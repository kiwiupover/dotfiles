# My Dot files
My dot and atom files

## New Mac setup

Work through these in order. Everything is safe to repeat; see [Rerun](#rerun) for a machine that's already set up.

### 1. HomeBrew
```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

### 2. Git and shell tools
```sh
brew install git git-recent rbenv zsh direnv gh mise
```

### 3. Ohmyzsh
```sh
sh -c "$(curl -fsSL https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
```
This writes its own `~/.zshrc`. That's fine: `link.sh` (step 7) backs it up and links the one from this repo.

### 4. Pull Configs
```sh
git clone git@github.com:kiwiupover/dotfiles.git ~/dotfiles
```

### 5. Apps

#### Ghostty
https://ghostty.org/download

Download the .dmg and drag Ghostty to Applications, or:
```sh
brew install --cask ghostty
```

#### herdr
https://herdr.dev
```sh
curl -fsSL https://herdr.dev/install.sh | sh
```
Installs to `~/.local/bin/herdr`. Keep it current with `herdr update`.
The tab-close-confirm plugin needs `node` (from Volta, step 4).

#### VSCode
https://code.visualstudio.com/download
Download and run vscode.

#### Devin Next
https://devin.ai/download (pick "Devin Next (Beta)")

Then install the extensions (see [Devin Next](#devin-next) below).

#### Dropbox
https://www.dropbox.com/install

#### Postico
https://eggerapps.at/postico/

#### Editor Font
http://www.dafont.com/bitstream-vera-mono.font

https://www.dropbox.com/home/DankMono

### 7. Symlink Files

```sh
cd ~/dotfiles
./link.sh -n   # dry run: show what would change
./link.sh
```

`link.sh` is safe to run as often as you like:
- links that already point into `~/dotfiles` are left alone (`ok`)
- missing links are created, along with any missing parent folders
- a real file or folder in the way is moved to `~/.dotfiles-backup/<timestamp>/` before it's replaced

To add something new, put it in the repo and add a `link` line at the bottom of `link.sh`.

## Rerun

For a machine that's already set up, or one where the first run missed things:

```sh
cd ~/dotfiles
git pull
./link.sh -n   # check what will change
./link.sh
```

Then:
- Install anything from [New Mac setup](#new-mac-setup) that's missing. Re-running an installer you already have is fine to skip.
- Restart any app whose config changed, or for herdr run `herdr server reload-config`.
- Once you're happy, delete old backups in `~/.dotfiles-backup/`.

## Git

`.gitconfig` signs every commit (`commit.gpgsign = true`) but names no key: each Mac has its own. It includes `~/.gitconfig.local`, which isn't tracked, for anything specific to one machine.

On a new Mac, find the key and set it there:
```sh
gpg --list-secret-keys --keyid-format long
git config --file ~/.gitconfig.local user.signingkey <key id>
```

Add the key to GitHub so its commits show as verified: copy it with `gpg --armor --export <key id> | pbcopy`, then GitHub → Settings → SSH and GPG keys → New GPG key. After extending a key's expiry, delete it on GitHub and add it again.

## herdr

Tracked in `herdr/`:
- `config.toml`: keybindings, UI and theme. `cmd+w` and `prefix+shift+x` are bound to the plugin below instead of herdr's built-in `close_tab`.
- `plugins/tab-close-confirm/`: a local plugin that asks for confirmation (Enter to close, Esc to cancel) before closing a tab. Needs `node`.

`ghostty/config` unbinds `cmd+t` and `cmd+w` so those keys reach herdr.

Left out on purpose: logs (`herdr-*.log`), sockets (`*.sock`), session state (`session.json`, `release-notes.json`, `.plugins.lock`), `plugins.json` (absolute paths, herdr regenerates it) and `plugins/config/` (per-plugin state dir).

## Devin Next

Devin Next is built on VS Code, so it works the same way, but it keeps its own settings and extensions separate from VS Code's.

Tracked in `devin/`:
- `settings.json`: linked to `~/Library/Application Support/Devin - Next/User/settings.json`.
- `extensions.txt`: installed extensions. Install them (safe to re-run, installed ones are skipped):
  ```sh
  DEVIN="/Applications/Devin - Next.app/Contents/Resources/app/bin/devin-desktop-next"
  xargs -L1 "$DEVIN" --install-extension < ~/dotfiles/devin/extensions.txt
  ```
  After installing new ones, refresh the list with `"$DEVIN" --list-extensions > ~/dotfiles/devin/extensions.txt`.

Kept out of `settings.json`: `devin.acp.agentPreferences` (it holds your Devin Cloud org ID, and this repo is public). If Devin writes it back, don't commit it.

Not tracked: chat history, workspace state, and `globalStorage/agent-host-config.json` (the app rewrites it).

## Skills

Agent skills live in `skills/`, and `link.sh` links each one into the agent that uses it:

| Skill | Linked into |
|---|---|
| `blast-radius`, `bro`, `handoff`, `review-code`, `python-code-review`, `writing-for-agents`, `codebase-design`, `daily-brief-writer` | `~/.claude/skills/` |
| `polish`, `planning-council`, `boss`, `file-pr`, `babysit-pr`, `html-diagram`, `sweep`, `hc`, `herdr-app`, `herdr-tidy` | `~/.claude/skills/` |
| `/review-code` command (`claude/commands/review-code.md`) | `~/.claude/commands/` |
| `unslop`, `in-your-own-words`, `council`, `leaving-pr-comments` | `~/.claude/skills/` and `~/.codex/skills/` |
| `grilling`, `grill-me`, `domain-modeling` | `~/.codex/skills/` |
| Global agent guide (`global/AGENTS.md`) | `~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md` |

`grilling`, `grill-me` and `domain-modeling` are adapted from [mattpocock/skills](https://github.com/mattpocock/skills) (MIT, see `skills/LICENSE-mattpocock-skills`).

`sweep` reads its workspace root from `SWEEP_ROOT` in `.env`. `html-diagram` expects a design-system checkout at `~/code/design-system/` and the `show-me` skill at `~/.agents/skills/show-me/`.

`link.sh` links `claude/hooks/speak-spoken.sh`, which reads `<spoken>` replies aloud, but Claude Code runs it only once it is registered. Add it to the `hooks` object in `~/.claude/settings.json`. If a `Stop` array already exists, append the inner object to it instead of adding a second `Stop` key:

```json
"Stop": [
  { "hooks": [{ "type": "command", "command": "bash \"$HOME/.claude/hooks/speak-spoken.sh\"", "timeout": 10 }] }
]
```

`council` and `leaving-pr-comments` are adapted from [t3dotgg/tstack](https://github.com/t3dotgg/tstack) (MIT, see `skills/LICENSE-tstack`).

Not tracked: skills installed by a tool (`find-skills`, `herdr`, `hey`, `impeccable`), skills synced from claude.ai, and work-specific skills.
