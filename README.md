# dotfiles

```sh
curl https://mise.run | sh && ~/.local/bin/mise bootstrap --from 'https://github.com/trekdemo/dotfiles.git?ref=v2' --from-dir ~/.dotfiles --config-dir mise
```

Then open a new terminal. Notes:

- **Branch:** v2 lives on the `v2` branch of the old dotfiles repo, hence `?ref=v2`.

- **Fresh Mac without git:** run `~/.local/bin/mise bootstrap macos command-line-tools apply` first.
- **Linux:** needs `sudo` for packages.
- **Passwordless accounts** (containers, devpods): add `--skip user`, because
  `chsh` asks for a password and a failing step stops the run.
- **Preview:** add `--dry-run` to see what would change.
- **Languages are opt-in:** the base install has every tool, but no language
  runtimes. Pick them with `-E`, e.g. `~/.local/bin/mise -E ruby,go bootstrap …`.
  Modules: `ruby`, `go`, `rust`, `typescript`, `python` (`mise/config.<name>.toml`).
  The choice is saved to `~/.config/mise/miserc.local.toml`, so later
  `mise bootstrap` runs keep it; run `mise -E … bootstrap` again to change it.
  Skip a language whose runtime the server's own mise config already provides.

## How it works

The repo mirrors `~/.config`: each top-level directory is one tool's config,
named after its `~/.config/<dir>`. [mise](https://mise.jdx.dev) links each
directory into place as a whole, so editing `~/.config/nvim/init.lua` edits
`~/.dotfiles/nvim/init.lua`. The same config also installs the tools,
packages and everything else a machine needs.

```
mise/         config.toml         tools, dotfiles, packages, repos, login shell, bootstrap task
              config.macos.toml   Homebrew formulae and casks, macOS-only links
              config.linux.toml   apt/dnf/pacman packages, Linux-only links
              config.<lang>.toml  opt-in language modules: runtime + language server
              miserc.toml         auto_env = true: loads config.<os>.toml on that OS
zsh/          ZDOTDIR; ~/.zshenv (written by mise) points zsh here
git/          config; macos / linux, included as ~/.config/git/os
nvim/ lazygit/ gh/ gh-dash/ ghostty/ kitty/ bat/ yazi/ rex/ lazydocker/ pgcli/ ctags/
openlogi/ mddog/ starship.toml   (openlogi: macOS only)
gem/ psql/    single files: ~/.config/gem/gemrc, ~/.psqlrc
rails-templates/  not linked; `rails new app -m ~/.dotfiles/rails-templates/<file>.rb`
agents/       AGENTS.md and skills/, shared by every agent (~/.agents, ~/.claude)
  claude/     Claude Code's agents/, commands/, hooks/, settings.json
bin/          ~/bin
```

`--from` clones the repo to `~/.dotfiles`, and `--config-dir mise` links
`~/.config/mise` to `~/.dotfiles/mise`. That makes these files mise's global
config, and plain `mise bootstrap` works from then on.

## What `mise bootstrap` does, in order

mise runs these phases in a fixed order. Every phase compares the declared
state with the machine and changes only what differs. Hooks and the bootstrap
task are the exception: they run every time, so they are idempotent.

| # | Phase | What this repo declares |
|---|---|---|
| 1 | `pre-packages` hook | macOS: install Homebrew if it's missing |
| 2 | **packages** | macOS: brew formulae and casks. Linux: zsh, ruby build deps. Both: git, entr, htop, rsync, httpie, pgcli, ctags |
| 3 | **repos** | clone `zsh-abbr` to `~/.local/share/zsh-abbr` |
| 4 | **dotfiles** | the `[dotfiles]` links, `~/.zshenv`, `~/.claude/settings.json` (a copy) |
| 5 | **user** | login shell: zsh |
| 6 | **tools** | everything in `[tools]`: CLIs, language servers, the selected languages |
| 7 | **task** | `[tasks.bootstrap]`: install Neovim plugins and tree-sitter parsers, the `gh dash` extension (needs `gh auth login`), `npx skills add` third-party skills, `rex skill setup` |

Unused phases (services, macOS defaults, systemd, …) are skipped. Hooks run in
mise's own environment *without* `[tools]` on PATH, so anything that needs a
mise tool goes in the bootstrap task (or behind `mise exec --`). If a step
fails, the run stops, nothing is rolled back, and rerunning continues from
the current state.

Everyday commands:

```sh
mise bootstrap --dry-run     # what would change
mise bootstrap               # converge this machine
mise bootstrap --update      # git pull ~/.dotfiles, then converge
mise bootstrap --only tools  # one phase
mise dot status              # state of every dotfile
mise dot diff                # what differs, e.g. edits Claude made to settings.json
```

## Adding config

**A tool's config directory** (the common case):

```sh
mv ~/.config/foo ~/.dotfiles/foo
# add to [dotfiles] in mise/config.toml (or config.macos.toml / config.linux.toml):
#   "~/.config/foo" = "~/.dotfiles/foo"
mise dot apply
```

If the tool writes state (history, caches, sockets) into that directory, add
those paths to `.gitignore`.

**A tool:** add it to `[tools]` (`mise use -g foo@latest` writes the line for
you). If mise can't install it, add it to `[bootstrap.packages]` instead:
`"brew:foo"` / `"brew-cask:foo"` in `config.macos.toml`, or an unprefixed name
in `config.toml` so each OS uses its own package manager.

**A skill:** add `agents/skills/<name>/SKILL.md`, then run `mise dot apply`.
Third-party skills go into the `npx skills add` line of `[tasks.bootstrap]`.

**Settings for one machine only:** `~/.local/gitconfig` (git) and
`~/.local/zshrc` (zsh). Neither is in the repo.

## Try it in a container

```sh
test/linux           # Ubuntu + this working tree (uncommitted changes too) → zsh
test/linux --check   # same bootstrap, then smoke checks instead of a shell
test/linux --fresh   # forget the cached tool installs first
test/linux --languages ruby,go   # also load those language modules
```

`test/linux` copies a snapshot of the working tree into a bare Ubuntu container
and runs the one-liner there (with `--skip user`, since the container user has
no password). Tools are kept in the `dotfiles-test-mise` Docker volume, so only
the first boot downloads them. Everything else starts fresh, and the container
is removed when you exit.

## Things that aren't obvious

- **Directory links, not `symlink-each`.** `symlink-each` links file by file,
  so files a tool creates later would land outside the repo. Only `git/` and
  the skills use it: `~/.config/git` gets an extra per-OS `os` link, and
  `~/.agents/skills` and `~/.claude/skills` must stay real directories that
  `npx skills`, plugins and `rex skill setup` can add to.
- **Absolute sources** (`~/.dotfiles/...`), so the checkout must live at
  `~/.dotfiles`. mise resolves relative sources from whichever path it loaded
  the config through: `~/.dotfiles/mise` on the first run, `~/.config/mise`
  after. `symlink-each` entries then lose their links on the second run.
- **No `[bootstrap.mise_shell_activate]`.** It writes to `~/.zshrc` and
  `~/.zprofile`, which zsh never reads once `ZDOTDIR` is set.
  `zsh/conf.d/mise.zsh` activates mise, and `zsh/.zshenv` puts the shims on
  PATH for non-interactive shells.
- **`~/.claude/settings.json` is a managed copy, not a link.** Claude Code saves
  it by rename, which would replace a symlink. When Claude changes it (a
  permission you approved, `/config`), `mise dot diff` shows the change, and
  apply refuses to overwrite it without `--yes`. To keep the change, run
  `mise dot add ~/.claude/settings.json`, which copies it into the repo.
- **Never all of `~/.claude`.** It also holds sessions, history and
  credentials. Only `CLAUDE.md`, `skills/*`, `agents`, `commands`, `hooks`
  and `settings.json` come from here.
