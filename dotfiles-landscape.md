# Dotfiles bootstrapping: the late-2026 landscape

**Researched:** 2026-12-10. **For:** a macOS + Linux setup with Neovim (custom config), git, zsh, lazygit, Rex, agent skills/extensions, and mise.

> Star counts come from third-party trackers (Star History, Trendshift, dotfiles.github.io) at different dates, so treat them as approximate. Most example repos were read from their README/search snippet only, not audited.

---

## TL;DR

1. **The big 2026 change: mise now manages dotfiles itself.** `[dotfiles]` plus `mise bootstrap` (stable from about mise 2026.9.x; you have **2026.12.5**) covers symlinks, copies, Tera templates, host packages (brew/apt/dnf/pacman), the login shell, macOS defaults, launchd/systemd services, tools, and secrets, in one file. Several public repos are moving off chezmoi to it.
2. **chezmoi + mise is still the safe default** most active repos use: chezmoi handles files and templating, mise handles tools and tasks. It's mature (~22k★), with great docs and many examples.
3. **Agent config has a shared pattern now:** keep one source of truth (`~/.agents/AGENTS.md`, `~/.agents/skills/`) and link it into `~/.claude/`, `~/.codex/`, and so on. Never put all of `~/.claude` under management, since it holds history, sessions and credentials.
4. **My recommendation for you:** use **mise-native dotfiles** (`[dotfiles]` + `mise bootstrap`), with chezmoi as the fallback if you hit rough edges. A sketch is in [§5](#5-suggested-shape-for-your-setup).

---

## 1. Dotfile managers / bootstrap engines

| Tool | ★ (approx.) | Model | macOS+Linux | Templating / per-OS | Packages & bootstrap | Secrets | Fit for you |
|---|---|---|---|---|---|---|---|
| **mise `[dotfiles]` + `mise bootstrap`** | part of mise (very popular) | symlink / symlink-each / copy / template / **track** (edit in place, git-versioned) | ✅ | Tera templates; per-OS via `config.macos.toml` / `config.linux.toml` + `auto_env` or `MISE_ENV` | ✅ native: `[bootstrap.packages]` (`brew:`, `apt:` …), login shell, macos-defaults, launchd/systemd, tools, `bootstrap` task | `[bootstrap.secrets]`, `secret()` in templates, `mode="fnox"`, age-style encryption for tracked files | ⭐ **Best fit.** You already run mise; one tool, one config |
| **chezmoi** | ~22.1k | source dir → rendered copies (or symlinks) | ✅ (+Windows) | Go templates, `.chezmoi.os`, `.chezmoiignore` per OS | `run_once_` / `run_onchange_` scripts (you call brew/apt/mise yourself) | 1Password, Bitwarden, age, gpg, pass… | Solid, battle-tested; most example repos use it |
| **GNU Stow** | (GNU) | symlink farm per "package" dir | ✅ | none | none: pair with a `bootstrap.sh` | none | Simplest; you write the glue yourself |
| **Dotbot** | ~7.4k | YAML `install.conf.yaml` → links + shell commands | ✅ | none (use separate configs per OS) | `shell:` steps | none | Light; mostly superseded by chezmoi or mise |
| **yadm** | ~5k | bare git repo in `$HOME` | ✅ | alternate files (`##os.Darwin`), basic templates | `bootstrap` script hook | gpg/openssl encryption | Fine if you want "just git" |
| **rcm** (thoughtbot) | ~3k | symlinks with tags/hosts | ✅ | tags per host | hooks | none | Legacy; still around |
| **home-manager / nix-darwin** | nix-darwin ~6.1k | fully declarative Nix | ✅ | Nix language | everything (packages, services, macOS defaults) | sops-nix/agenix | Powerful, but steep; overlaps mise heavily |
| **Bare git repo** | — | `git --git-dir=~/.cfg --work-tree=~` | ✅ | none | none | none | Zero deps, zero features |

### Opinionated "distros" (good to read, poor fit to adopt)

| Project | ★ (approx.) | What it is | Why not for you |
|---|---|---|---|
| **Omarchy** (omacom/omarchy, DHH) | ~37.6k | Opinionated Arch + Hyprland desktop, bash installers | Linux/Arch only; replaces your choices |
| **Omakub** (basecamp/omakub) | big but smaller | Same idea for Ubuntu; uses mise for languages | Ubuntu only |
| **mathiasbynens/dotfiles**, **holman/dotfiles** | ~30k / ~7k | Classic shell-script dotfiles | macOS-centric, pre-mise patterns; mine them for `.macos` defaults ideas |
| LazyVim / AstroNvim / kickstart.nvim | — | Neovim distributions | Not relevant: you keep your own config |

---

## 2. How the modern ones bootstrap (the actual mechanics)

### A. mise-native (new, 2026)

```sh
# brand-new machine
curl https://mise.run | sh                      # installs mise
~/.local/bin/mise bootstrap --from https://github.com/<you>/dotfiles.git \
    --from-dir ~/.dotfiles --config-dir .config/mise
# or, if the repo *is* your ~/.config/mise:
mise bootstrap --adopt <you>/dotfiles
# later
mise bootstrap --update        # pull + re-apply
mise dot status / diff / apply --dry-run
```

`mise bootstrap` runs these steps in order (from `mise bootstrap --help` on your machine):
accounts → plugins → pre-package files → **packages** (brew/apt/…) → files, ssh, services → repos → **dotfiles** → **mise shell activation** → **macOS defaults / launchd** → systemd units → **login shell** → **tools** → plugin packages → **`bootstrap` task** → final hook.

Key config shapes (from mise docs):

```toml
[dotfiles]
"~/.config/nvim" = { source = "nvim" }                     # symlink (default)
"~/.gitconfig"   = { source = "git/config", mode = "template" }
"~/.zshrc"       = { mode = "track" }                      # edit in place, versioned
# or deploy a whole tree:
# "~" = { source = "home", mode = "symlink-each", exclude = ["*.md"] }

[bootstrap.packages]
"brew:lazygit" = "latest"

[bootstrap.mise_shell_activate]
zsh = true
```

- **Per-OS:** split into `config.macos.toml` / `config.linux.toml` with `auto_env` (or `MISE_ENV`), as in ryo246912's migration PR.
- **Gotchas:** it's not transactional (earlier steps stay if a later one fails). Hooks and the `bootstrap` task re-run every time, so they must be idempotent. Linking over a real file stops the run; migrating from chezmoi needs `--force-dotfiles`. The `track`/sync history can leak secrets into old commits, so keep that repo **private** and use `encrypt = true` for sensitive files.

### A.1 `mise bootstrap`: execution order & hooks (callbacks)

Sources: [mise.jdx.dev/bootstrap.html#hooks](https://mise.jdx.dev/bootstrap.html), [config reference `[bootstrap.hooks]`](https://mise.jdx.dev/configuration/reference.html), and `mise bootstrap --help` (2026.12.5).

**Step 0, before any change:** mise resolves `[bootstrap.secrets]` and renders templates. If a secret is missing, the run stops before anything is touched.

| # | Part (`--only` / `--skip` name) | Config | Hooks around it |
|---|---|---|---|
| 1 | `accounts` | `[bootstrap.users]`, `[bootstrap.groups]` | — |
| 2 | `plugins` | `[bootstrap.plugins]` (package-manager plugins) | — |
| 3 | `files` (pre-packages phase) | `[bootstrap.files]` with `phase = "pre-packages"` | — |
| 4 | **`packages`** | `[bootstrap.apt.sources]`, then `[bootstrap.packages]` | **`pre-packages`** (before apt sources) → **`post-packages`*** |
| 5 | `files` | remaining `[bootstrap.files]`, `[bootstrap.directories]` | — |
| 6 | `ssh` | `[bootstrap.ssh]` | — |
| 7 | `services` | `[bootstrap.services]` (except `requires_tools = true`) | — |
| 8 | `firewall` | `[bootstrap.linux.firewall]` / `[bootstrap.macos.firewall]` | — |
| 9 | `compose` | `[bootstrap.compose]` | — |
| 10 | **`repos`** | `[bootstrap.repos]` | **`pre-repos`** → **`post-repos`** |
| 11 | **`dotfiles`** | `[dotfiles]` (`--prune-dotfiles` prunes here, before the post hook) | **`pre-dotfiles`** → **`post-dotfiles`** |
| 12 | `mise-shell-activate` | `[bootstrap.mise_shell_activate]` | — |
| 13 | **`macos-defaults`** | macOS preferences under `[bootstrap.macos]` | **`pre-defaults`** → **`post-defaults`** |
| 14 | `macos-launchd-agents` | LaunchAgents | — |
| 15 | `macos-launchd-daemons` | LaunchDaemons | — |
| 16 | `linux-systemd-units` | `[bootstrap.linux.systemd.units]` | — |
| 17 | **`user`** (login shell) | `[bootstrap.user]` | **`pre-user`** → **`post-user`** |
| 18 | **`tools`** | `[tools]`, then `[bootstrap.tools]` (other accounts) | **`pre-tools`** → **`post-tools`** |
| 19 | `packages` (from plugins) | plugin-provided packages | *`post-packages` runs **here** instead of after step 4 if any plugin packages exist |
| 20 | `settings` *(experimental)* | `[bootstrap.settings]`, `[bootstrap.settings.git]` | — |
| 21 | `services` (late) | user services with `requires_tools = true` (runs even with `--skip tools`) | — |
| 22 | **`task`** | `[tasks.bootstrap]` | — |
| 23 | **`final-hook`** | `[bootstrap.hooks.final]` | **`final`** (last thing to run) |

**Hook keys:** the 12 phases are `pre-`/`post-` × `packages`, `repos`, `dotfiles`, `defaults`, `user`, `tools`, plus `final`. Underscore spellings (`pre_tools`) also work, except for `final`. These are the only phases: there are no hooks for files, ssh, services, launchd or systemd.

```toml
[bootstrap.hooks]
post-defaults = "killall Dock || true"            # short form: a shell string

[bootstrap.hooks.post-tools]                     # table form
description = "verify runtimes"                  # printed instead of the command
run = [                                          # string or array (run in order)
  "mise exec -- node --version",
  "mise exec -- nvim --headless +qa",
]
# run_windows = "..."                            # replaces `run` on Windows

[bootstrap.hooks.final]
run = "mise exec -- gh auth status"

[tasks.bootstrap]                                # step 22, a real mise task
run = ["install -d -m 700 ~/.ssh", "gh auth status"]
```

**How hooks behave:**

- **Shell:** inline shell (`unix_default_inline_shell_args`). `run` is a **Tera template**, so `{{ config_root }}`, `{{ vars.x }}` and `exec()` all work.
- **Environment:** hooks run in mise's own env, **not** a task env. Tools from `[tools]` are **not on PATH**, so wrap the command in `mise exec -- …` or move the work to `[tasks.bootstrap]`.
- **No per-hook conditions** (`os`/`when`) are documented. For macOS- or Linux-only hooks, declare them in `config.macos.toml` / `config.linux.toml`, or use `uname` inside the command.
- **They always run.** Declarative parts only change what differs, but hooks and the bootstrap task run **every time**, so make them idempotent.
- **A failing hook stops the run.** Nothing is rolled back: earlier changes stay, so fix the problem and rerun. The "bootstrap: follow-up" list still prints.
- **`--dry-run` / `mise bootstrap plan`:** hooks and the task are printed, not run. `exec()` is disabled, so those hooks print unrendered.
- **`--only` / `--skip`:** a part's hooks run only when that part runs. For example, `--skip packages` also skips `pre-`/`post-packages`. The final hook is selected as `final-hook`.
- **Turning hooks off:** `--no-hooks`, `MISE_NO_HOOKS=1` or safe mode disables them. `mise bootstrap <part> apply` runs **no** hooks; the one exception is `mise dot apply`, which runs `pre-`/`post-dotfiles`.
- **Several config files:** hooks for the same phase are **combined**, global config first, and an included file's hooks run before those of the file that includes it.
- **`[tasks.bootstrap]` vs the `final` hook:** the task (step 22) is a trusted mise task with `[tools]` on PATH and the usual task features (deps, env). If it reaches an untrusted project file, the run stops. The `final` hook (step 23) is a plain command in mise's env. Use the task for real setup leftovers, such as headless `nvim` plugin sync or `npx skills add`, and the final hook for last checks or notifications.
- **Not the same as** mise's top-level `[hooks]` (`enter`, `leave`, `cd`, `preinstall`, `postinstall`): those fire during everyday shell use, not during bootstrap.

**Mapping to your stack:**

| Need | Where |
|---|---|
| Install Xcode CLT / Homebrew prerequisites | `pre-packages` (macOS config) |
| Clone the nvim config or third-party skill repos | `[bootstrap.repos]` (hooks: `post-repos` if you need a fix-up) |
| Link skills into `~/.claude` / `~/.codex` | `[dotfiles]` entries; `post-dotfiles` for anything dynamic |
| `killall Dock` / `Finder` after defaults | `post-defaults` |
| Make zsh the login shell | `[bootstrap.user]`; `post-user` rarely needed |
| `nvim --headless "+Lazy! sync" +qa`, `npx skills add -g …` | `[tasks.bootstrap]` (needs `[tools]` on PATH) |
| `gh auth status`, a "done" notification | `final` |

### B. chezmoi + mise (the mainstream hybrid)

```sh
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply <you>
```

- `run_once_before_10-install-mise.sh.tmpl` installs mise and Homebrew, branching on `{{ .chezmoi.os }}` (darwin/linux).
- `run_onchange_after_20-mise-install.sh.tmpl` embeds a hash of `~/.config/mise/config.toml`, so `mise install` re-runs whenever the tool list changes.
- `dot_config/nvim/` is copied to `~/.config/nvim` (or use `symlink_` / `chezmoi.sourceDir` links so Neovim edits go straight into the repo).
- `.chezmoiignore` with `{{ if ne .chezmoi.os "darwin" }}` skips macOS-only files on Linux.

### C. Stow / Dotbot + `bootstrap.sh` (DIY)

`install.sh` detects the OS, then installs brew or apt base packages, installs mise, runs `mise install`, runs `stow zsh git nvim lazygit …`, and sets the shell with `chsh`. Everything is transparent, but you maintain every branch yourself.

---

## 3. Reference repos worth reading (2026, macOS + Linux, mise-aware)

| Repo | Stack | Why look |
|---|---|---|
| [ryo246912/dotfiles PR #1404](https://github.com/ryo246912/dotfiles/pull/1404) | chezmoi → **mise bootstrap** | Real migration: `mise.mac.toml` / `mise.linux.toml`, step ordering |
| [btkostner/dotfiles](https://github.com/btkostner/dotfiles) | **all mise bootstrap** | Fully migrated; documents the `--force-dotfiles` migration gotcha |
| [fmind/dot](https://github.com/fmind/dot) | chezmoi + mise, Neovim, custom Go CLI | "AI-driven, CLI-first" Linux and macOS setup |
| [rehannali/dotfiles](https://github.com/rehannali/dotfiles) | chezmoi + mise + Homebrew, Bitwarden | One-line bootstrap, **CI on every platform** |
| [yegor-usoltsev/dotfiles](https://github.com/yegor-usoltsev/dotfiles) | chezmoi; mise for CLIs, brew for apps | Clean split between macOS and Ubuntu |
| [timonwong/dotfiles](https://github.com/timonwong/dotfiles) | chezmoi + Nix + mise | Shows how to layer Nix in, if you ever want it |
| [darioblanco/dotfiles](https://github.com/darioblanco/dotfiles) | chezmoi + Claude Code/Codex **sandbox**, shared agent rules/skills | Most agent-focused example |
| [expiracy/dotfiles](https://github.com/expiracy/dotfiles) | chezmoi + shared agent instructions & skills | Small, readable agent setup |
| [Managing five AI coding agents from one dotfiles repo](https://www.jayantak.com/writing/managing-five-ai-agents-with-chezmoi/) | blog | Explains the link-to-many-agents pattern |
| [jdx: "Dotfiles That Save Themselves"](https://jdx.dev/posts/2026-09-07-dotfiles-that-save-themselves/) | blog (mise author) | Explains `track` mode and auto-sync |
| [webpro/awesome-dotfiles](https://github.com/webpro/awesome-dotfiles) | list | Broad index |
| [omerxx/dotfiles](https://github.com/omerxx/dotfiles) | Stow → `~/.config`, optional nix-darwin | The minimal reference. See the case study below |

### 3.1 Case study: [omerxx/dotfiles](https://github.com/omerxx/dotfiles)

Read on 2026-12-12 (last commit 2026-11-26, "adding rex fzf urls!"). It's clean because it barely has a bootstrap at all.

**The whole bootstrap is two files:**

```sh
# setup.sh
stow .
```
```
# .stowrc
--target=~/.config
--ignore=.stowrc
--ignore=DS_Store
--ignore=atuin/*
```

**How it works:**

- **One folder per tool, named after its folder in `~/.config`.** `nvim/`, `ghostty/`, `rex/`, `tmux/`, `starship/`, `opencode/`, `aerospace/`, `television/` and about 20 others sit at the top of the repo, each holding the tool's config exactly as the tool expects it.
- **`.stowrc` sends everything to `~/.config`.** One `stow .` from `~/dotfiles` links each top-level folder in, so `~/.config/nvim` becomes a link to `~/dotfiles/nvim`. Stow links whole folders when the target doesn't exist yet, so editing `~/.config/nvim/...` edits the repo directly. Nothing needs syncing back.
- **No templates, no OS branches, no install script, no state.** Adding a tool means `mkdir newtool && stow .`. Removing one means `stow -D .`.
- **One environment variable holds it together.** `.zshrc` sets `XDG_CONFIG_HOME=~/.config`, so macOS tools that would otherwise use `~/Library/Application Support` (lazygit, for example) read from `~/.config` too.

**Edge cases handled by hand, not by the repo:**

- **zsh:** the repo has `zshrc/.zshrc`, which stow puts at `~/.config/zshrc/.zshrc`. zsh doesn't read that path by default, so there must be a manual `~/.zshrc` link or a `ZDOTDIR` setting on the machine. Neither is in the repo.
- **atuin:** its config is excluded from stow, presumably because atuin writes to that folder at runtime.
- **ssh:** `ssh/ssh-config` gets linked under `~/.config/ssh/`, so it must be included from `~/.ssh/config` by hand.

**Packages and macOS settings are a separate, optional layer:** `nix-darwin/flake.nix` plus home-manager.

- It installs a few Nix packages and a couple of Homebrew casks and brews, sets macOS defaults (Dock autohide, Finder column view, screenshot folder), and turns on Touch ID for sudo.
- You run it yourself with `darwin-rebuild switch --flake ~/.config/nix-darwin`, which works because stow links that folder too. `nix/nix.conf` is linked the same way and found through `NIX_CONF_DIR`.
- **`home.nix` is telling:** every `home.file` link in it is commented out. He tried letting home-manager manage the files and went back to stow, leaving Nix only for packages and system settings.
- Most tools actually come from Homebrew, installed by hand. There's no Brewfile, and `.zshrc` sources from `$(brew --prefix)` and uses `/opt/homebrew/bin/nvim`.

**Agent and Rex config are plain folders like everything else:**

- `opencode/` holds `agent/*.md`, `command/*.md`, `skills/ship/SKILL.md` and `opencode.json`. They work just by being in `~/.config/opencode`, with no linking into other agents.
- `rex/init.lua` (~300 lines, marked WIP) sets up a tmux-style `Ctrl+A` prefix, Zellij-style modes, and a floating-pane minimize/restore. Its `rex/readme.md` documents every binding and is worth reading for your own Rex config.

**What's elegant, and what it gives up:**

| Elegant | Gives up |
|---|---|
| The repo layout *is* the `~/.config` layout, so there's nothing to learn | **macOS only and tied to one machine:** `aarch64-darwin`, `/opt/homebrew`, `/Users/omerxx` are hardcoded; uses `pbcopy` and `osascript` |
| Idempotent and easy to undo (`stow -D .`) | **Nothing installs the tools themselves.** You install Homebrew, Nix, stow and the tools by hand |
| Edits land in git right away | No per-machine differences (git identity, work and personal) and no secrets handling |
| Two-line bootstrap | A few configs live outside `~/.config` (zsh, ssh), which breaks the one convention |

**Taking it into your setup** (this is what the `dotfiles_v2` build follows):

- **Same layout:** top-level folders `nvim/`, `lazygit/`, `rex/`, `git/`, `zsh/`, `opencode/` or `claude/`, all aimed at `~/.config`.
- **Replace `stow .` with one mise entry:**
  ```toml
  [dotfiles]
  "~/.config" = { source = ".", mode = "symlink-each", exclude = ["mise.toml", "*.md", ".git", "zsh", "claude"] }
  "~/.zshenv" = { source = "zsh/.zshenv" }        # sets ZDOTDIR=~/.config/zsh and XDG_CONFIG_HOME
  ```
  `symlink-each` is the mode mise's docs give for this whole-repo case. Whether it links whole top-level folders the way stow does is unverified, so confirm with `mise dot apply --dry-run`.
- **Replace the by-hand installs and nix-darwin with `[tools]` and `[bootstrap.packages]`,** split into `config.macos.toml` and `config.linux.toml`. That also covers Linux, which omerxx doesn't.
- **Use `ZDOTDIR`:** a one-line `~/.zshenv` makes zsh read from `~/.config/zsh`, which fixes the zsh exception properly.
- **Agents go beyond omerxx's repo.** He only configures opencode, and it reads `~/.config`. Claude Code reads `~/.claude`, so the explicit `[dotfiles]` links from §4 are still needed.
- **Your machine needs care:** your current `~/.config` is itself a link into the v1 repo (`~/projects/dotfiles/home/.config`). Linking anything into it would write into the old repo, so the switch-over needs `~/.config` turned back into a real folder first.

---

## 4. Agentic skills & extensions in dotfiles

**The pattern everyone has converged on:**

```
~/.agents/AGENTS.md          ← single source of global rules
~/.agents/skills/<name>/SKILL.md
        │
        ├─ ~/.claude/CLAUDE.md   → symlink to, or `@~/.agents/AGENTS.md` include
        ├─ ~/.claude/skills      → symlink to ~/.agents/skills (Claude only reads .claude/skills)
        ├─ ~/.codex/AGENTS.md    → symlink
        └─ ~/.codex/skills       → symlink
```

- **Manage only these files** in `~/.claude`: `CLAUDE.md`, `skills/`, `agents/`, `commands/`, `hooks/`, and maybe `settings.json`. **Never** manage the whole directory: `projects/`, `history.jsonl`, `sessions/`, `file-history/`, `settings.local.json` and credentials live there too.
- **`settings.json` gets rewritten by Claude Code** (`/config`, permission approvals). Use mise `mode = "track"`, or chezmoi `modify_` / a merge script, rather than a plain symlink, or expect churn.
- **Third-party skills:** install them with the `skills` CLI (`npx skills add <repo> -g -a claude-code -a codex`, v1.5.16+ for Claude linking), or vendor them as git repos via `[bootstrap.repos]`, then link. Keep **your own** skills in the dotfiles repo and third-party ones pinned or vendored.
- **Plugins/marketplaces:** keep the plugin list in `settings.json` (enabledPlugins / marketplaces) so a fresh machine re-installs them.
- **Rex:** config is Lua at `~/.config/rex/` (`init.lua`, `claude.lua`, `navigation.lua`, `lib/`, `bin/`). That's a plain directory symlink. Rex also ships its own agent skill (`rex skill show`), so treat it as a third-party skill and install it rather than vendoring it.

---

## 5. Suggested shape for your setup

```
~/.dotfiles/                      (git repo, private)
├── .config/mise/
│   ├── config.toml               # [tools], [dotfiles], [bootstrap.*], tasks
│   ├── config.macos.toml         # brew casks, macos-defaults, launchd
│   └── config.linux.toml         # apt/dnf/pacman packages, systemd
├── zsh/        (.zshrc, .zshenv, functions/)
├── git/        (config.tmpl → name/email/signing per machine; ignore; attributes)
├── nvim/       (your config, symlinked so edits land in the repo)
├── lazygit/    (config.yml)
├── rex/        (init.lua, *.lua, lib/, bin/)
├── agents/
│   ├── AGENTS.md
│   ├── skills/                   # your own skills
│   └── claude/ (settings.json, agents/, commands/, hooks/)
└── README.md
```

```toml
# .config/mise/config.toml (sketch; check field names against mise docs)
[tools]
neovim = "latest"
lazygit = "latest"
node = "lts"            # for npx skills, LSPs
# ripgrep, fd, fzf, bat, delta, gh, usage…

[dotfiles]
"~/.zshrc"                     = { source = "zsh/.zshrc" }
"~/.config/git/config"         = { source = "git/config.tmpl", mode = "template" }
"~/.config/nvim"               = { source = "nvim" }
"~/.config/lazygit/config.yml" = { source = "lazygit/config.yml" }
"~/.config/rex"                = { source = "rex" }
"~/.agents/AGENTS.md"          = { source = "agents/AGENTS.md" }
"~/.agents/skills"             = { source = "agents/skills" }
"~/.claude/CLAUDE.md"          = { source = "agents/AGENTS.md" }
"~/.claude/skills"             = { source = "agents/skills" }
"~/.claude/settings.json"      = { mode = "track" }    # Claude rewrites it

[bootstrap.mise_shell_activate]
zsh = true

[tasks.bootstrap]
run = "npx -y skills add <third-party-skill-repos> -g -a claude-code -y"
```

- **Lazygit on macOS:** it defaults to `~/Library/Application Support/lazygit`. Set `XDG_CONFIG_HOME` in `.zshenv`, or `LG_CONFIG_FILE`, so the same `~/.config/lazygit` path works on both OSes.
- **CI:** a GitHub Actions matrix (`macos-latest`, `ubuntu-latest`) running `mise bootstrap --dry-run` and then a real run in a container catches OS drift. rehannali/dotfiles does this.
- **Fallback:** if mise bootstrap feels too new, the same layout maps 1:1 to chezmoi (`dot_config/…`, `run_onchange_` → `mise install`).

---

## Sources

- mise docs: [Dotfiles](https://mise.jdx.dev/dotfiles.html), [Bootstrap](https://mise.jdx.dev/bootstrap.html), [Bootstrap from a repository](https://mise.jdx.dev/bootstrap/from-repository.html), [`mise bootstrap dotfiles`](https://mise.jdx.dev/cli/bootstrap/dotfiles.html), [jdx/mise](https://github.com/jdx/mise)
- [chezmoi.io](https://chezmoi.io/), [Star History: chezmoi](https://www.star-history.com/twpayne/chezmoi), [chezmoi across macOS/Linux/Windows (recca0120)](https://recca0120.github.io/en/2026/04/13/chezmoi-dotfiles-management), [chezmoi: why use it](https://www.mintlify.com/twpayne/chezmoi/concepts/why-use-chezmoi)
- [Dotfile management comparison](https://dingjiu1989-hue.github.io/en/tools/dotfile-management), [NixOS Discourse: home-manager or stow](https://discourse.nixos.org/t/home-manager-or-stow/70529), [dotfiles.github.io utilities](https://dotfiles.github.io/utilities), [awesome-dotfiles](https://github.com/webpro/awesome-dotfiles)
- [Trendshift: nix-darwin](https://trendshift.io/repositories/164473), [Star History: Omarchy](https://www.star-history.com/omacom/omarchy)
- Agent skills: [giocaizzi/dotfiles PR #94](https://github.com/giocaizzi/dotfiles/pull/94), [aguil/dotfiles PR #176](https://github.com/aguil/dotfiles/pull/176), [t-hamano/dotfiles](https://github.com/t-hamano/dotfiles), [jakobtfr/dotfiles](https://github.com/jakobtfr/dotfiles), [vercel-labs/skills README](https://raw.githubusercontent.com/vercel-labs/skills/13e4063a1cf913f5606d57d42ab83a86f5001e04/README.md), [skills CLI options](https://www.mintlify.com/vercel-labs/skills/api/cli-options), [NVIDIA skills install notes](https://docs.nvidia.com/skills/advanced-install)
- Rex: [The New Stack](https://thenewstack.io/rex-terminal-coding-agents/), [Terminal Trove](https://terminaltrove.com/terminals/rex-terminal/), [InfoWorld](https://www.infoworld.com/article/4204427/hashimotos-superlogical-bets-that-agentic-software-development-needs-more-than-a-better-terminal.html)
