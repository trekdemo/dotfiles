# Cut-over: v1 (stow-style links) → v2 (mise)

**Not executed yet. Run it only after an explicit go-ahead.**

## Where things stand

v1 links whole directories, so a lot of live state physically sits inside the v1
repo (`~/projects/dotfiles/home/…`), mostly in gitignored paths:

| Path | Today | After |
|---|---|---|
| `~/.config` | symlink → v1 `home/.config` (includes colima 17 GB, 1Password, raycast, gh `hosts.yml`, opencode, …) | real dir; managed tools link into `~/.dotfiles`, the rest are real dirs |
| `~/.claude` | symlink → v1 `home/.claude` (sessions, history, plugins, 110 MB) | real dir; mise links only `CLAUDE.md`, `skills/*`, `agents`, `commands`, `hooks` |
| `~/.agents`, `~/bin` | symlinks → v1 | `~/.agents` real dir (`AGENTS.md`, `skills/*` linked); `~/bin` → `~/.dotfiles/bin` |
| `~/.zshrc`, `~/.zprofile` | symlinks → v1 | gone; `~/.zshenv` sets `ZDOTDIR=~/.config/zsh` |
| `~/.gitconfig`, `~/.gitmessage`, `~/.gitattributes` | symlinks → v1 | gone; git reads `~/.config/git/*` (+ `~/.local/gitconfig` if you create one). **`~/.gitconfig` must go**, or git reads it after the XDG config and it overrides everything |
| ported home links (`.gemrc`, `.psqlrc`, `.ctags`) | symlinks → v1 | moved to the backup folder; mise links `~/.config/gem/gemrc`, `~/.psqlrc`, `~/.config/ctags` |
| dropped home links (`.wezterm.lua`, `.tigrc`, `.aider.conf.yml`, `.tmux`, `.pryrc`, `.railsrc`, `.httpie`, `.myclirc`, `.agignore`, `.lazydocker`, `.gitignore-global`, `.Brewfile*`) | symlinks → v1 | moved to the backup folder |

**Approach.** Build the new real directories next to the old links from
**APFS clones** (`cp -c`: instant, no extra disk). Swap them in with two `mv`s
each, and keep the old links in a backup folder. The v1 repo stays as it is,
so rollback means moving the links back.

## Before you start

- [ ] v2 committed (and the `v2` branch pushed, if you want the README one-liner
      to work later).
- [ ] Move the checkout to where the config expects it. It is a worktree of
      `~/projects/dotfiles`, so let git move it (a plain `mv` breaks the link
      between the two):
      `git -C ~/projects/dotfiles worktree move ~/projects/dotfiles_v2 ~/.dotfiles`
- [ ] Let brew adopt Rex, which was installed by hand (same version as the
      cask, so nothing is downloaded over it):
      `brew install --cask --adopt rex-app`
      Otherwise the packages step fails on "already an App at /Applications/Rex.app".
- [ ] **Quit Claude Code** (every session: it writes to `~/.claude` all the time),
      run `colima stop`, and quit Raycast and openlogi. Do the rest from a plain terminal
      (e.g. Terminal.app).

## Steps

```sh
set -eu
V1=~/projects/dotfiles/home
B=~/dotfiles-cutover-backup-$(date +%Y%m%d-%H%M%S); mkdir -p "$B"
ls -la ~ > "$B/home-before.txt"

# 1. New ~/.config: clone everything except what v2 manages and what's dropped.
#    (Sockets are skipped with a warning; colima recreates them.)
mkdir ~/.config.new
for e in "$V1"/.config/* "$V1"/.config/.[!.]*; do
  case "${e##*/}" in
    nvim|zsh|git|lazygit|gh|ghostty|bat|yazi|rex|openlogi|starship.toml|mise|.DS_Store) ;;  # managed
    kitty|lazydocker|gh-dash|pgcli|mddog) ;;                                               # managed
    helix|herdr|herdr-app|opencode|glow|nnn|posting|backgrounds) ;;                       # dropped
    *) cp -Rpc "$e" ~/.config.new/ ;;
  esac
done
#    Runtime files inside managed dirs → the v2 checkout (all gitignored there).
cp -pc "$V1"/.config/gh/hosts.yml        ~/.dotfiles/gh/
cp -pc "$V1"/.config/lazygit/state.yml   ~/.dotfiles/lazygit/
cp -pc "$V1"/.config/nvim/lazy-lock.json ~/.dotfiles/nvim/
ln -s ~/.dotfiles/mise ~/.config.new/mise

# 2. New ~/.claude: clone all of it, then drop what mise will link.
cp -Rpc "$V1"/.claude ~/.claude.new
mkdir "$B/claude-managed"
mv ~/.claude.new/CLAUDE.md ~/.claude.new/agents ~/.claude.new/commands ~/.claude.new/hooks "$B/claude-managed/"
#    skills/: v1 had symlinks into ~/.agents (own + npx-installed); real dirs
#    (plannotator*, playwright-cli, rex, synced) stay.
find ~/.claude.new/skills -maxdepth 1 -type l -exec mv {} "$B/claude-managed/" \;

# 3. Swap. Each old link goes to $B, so nothing is lost.
mv ~/.config "$B/config.link"  && mv ~/.config.new ~/.config
mv ~/.claude "$B/claude.link"  && mv ~/.claude.new ~/.claude
mv ~/.agents ~/bin ~/.zshrc ~/.zprofile ~/.gitconfig ~/.gitmessage ~/.gitattributes "$B/"
mv ~/.gemrc ~/.psqlrc ~/.ctags "$B/"                                  # ported
mv ~/.wezterm.lua ~/.tigrc ~/.aider.conf.yml ~/.tmux ~/.pryrc ~/.railsrc ~/.httpie \
   ~/.myclirc ~/.agignore ~/.lazydocker ~/.gitignore-global ~/.Brewfile ~/.Brewfile.lock.json "$B/"  # dropped

# 4. Preview, then apply.
mise bootstrap --dry-run
```

**Check the dry-run before step 5.** Expect:

- **dotfiles:** only "created symlink" and "write `~/.zshenv`".
  `~/.claude/settings.json` should be unchanged, because the repo copy was taken
  from it. If it shows as differing, Claude changed it since: run
  `mise dot add ~/.claude/settings.json` to keep that version.
- **packages:** brew installs `pi-coding-agent`, `universal-ctags` and `pgcli`
  (plus dependencies); `rex-app` shows as installed if you adopted it. The rest
  are already there. Dropped casks (calibre, utm) and
  brew opencode/herdr aren't uninstalled. `mise bootstrap packages prune`
  lists and removes what no config declares, so read its list first.
  If the dry-run says a tap cask (`xykong/tap/flux-markdown`) "requires Ruby 3",
  mise just isn't on PATH in that shell: run `eval "$(mise activate zsh)"`
  first. A real apply installs Ruby itself.
- **login shell:** "already set to /bin/zsh". **tools:** already installed,
  or minor version bumps.
- **task:** prints the `nvim`, `gh extension`, `npx skills` and `rex skill setup` commands.

```sh
# 5. Apply.
mise bootstrap
```

### If the dry-run reports a conflict ("refusing to overwrite")

Don't reach for `--force-dotfiles`. It replaces the target with **no backup**
(per the mise docs), and for a directory that means the contents go too. Steps
1–3 should leave no conflicts. If one shows up, move that path into `"$B"`
yourself, then rerun the dry-run. `--force-dotfiles` is only reasonable for a
target you've looked at and know is a stale copy.

## Verify

Open a new terminal, then check:

```sh
echo $ZDOTDIR                        # ~/.config/zsh
git config --show-origin user.email  # ~/.config/git/config
git config --show-origin commit.gpgsign   # ~/.config/git/os → true
readlink ~/.config/nvim              # ~/.dotfiles/nvim
gem env | grep concurrent           # gemrc from ~/.config/gem
git -C ~/.dotfiles worktree list    # ~/projects/dotfiles and ~/.dotfiles [v2]
mise dot status                      # all applied
colima start && docker ps
```

Then start `claude` and check that `/skills` lists your own skills, the
mattpocock ones, plannotator and rex; that the statusline works; and that
`/resume` shows old sessions. Open `nvim`.

## Rollback

v1 is untouched, so rolling back means putting the links back:

```sh
B=~/dotfiles-cutover-backup-…          # the folder the steps created
mv ~/.config ~/.config.v2 && mv "$B/config.link" ~/.config
mv ~/.claude ~/.claude.v2 && mv "$B/claude.link" ~/.claude
rm ~/.zshenv ~/bin ~/.agents 2>/dev/null; rm -rf ~/.agents
mv "$B"/.agents "$B"/bin "$B"/.zshrc "$B"/.zprofile "$B"/.gitconfig "$B"/.gitmessage "$B"/.gitattributes ~/
rm -f ~/.psqlrc; mv "$B"/.gemrc "$B"/.psqlrc "$B"/.ctags ~/
mv "$B"/.wezterm.lua "$B"/.tigrc "$B"/.aider.conf.yml "$B"/.tmux "$B"/.pryrc "$B"/.railsrc "$B"/.httpie \
   "$B"/.myclirc "$B"/.agignore "$B"/.lazydocker "$B"/.gitignore-global "$B"/.Brewfile "$B"/.Brewfile.lock.json ~/
```

- **Anything written after the cut-over** (new Claude sessions, colima
  changes) is in `~/.config.v2` / `~/.claude.v2`. Copy it back if you need it.
- **Brew packages and mise tools** installed by v2 stay installed, which does
  no harm.
- **`~/.local/state/mise/dotfiles/`** records v2's links. Delete it if you
  abandon v2 for good.

## Afterwards (once v2 has run for a while)

- Delete `~/.config.v2` / `~/.claude.v2` (if you rolled back) or `$B`.
- The gitignored runtime state in v1 (`home/.config/colima` etc.) is now a
  stale duplicate. Clean it with `git -C ~/projects/dotfiles clean -ndX` (and
  read that list before running it with `-f`).
- **Keep `~/projects/dotfiles`.** Its `.git` holds the `v2` branch that
  `~/.dotfiles` is a worktree of. Once nothing links into `home/` any more,
  you can make `v2` the default branch on GitHub and delete the old branches,
  or clone v2 standalone into `~/.dotfiles` and then remove the v1 checkout.
