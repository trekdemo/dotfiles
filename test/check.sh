# Smoke checks after a bootstrap; exits non-zero if any fail.
failed=0
check() {
  if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; else echo "FAIL $1"; failed=1; fi
}

echo "=== second bootstrap (should change nothing)"
~/.local/bin/mise dot apply --dry-run

echo "=== checks"
check "~/.config/nvim links into the repo" '[ "$(readlink ~/.config/nvim)" = "$HOME/.dotfiles/nvim" ]'
check "git includes git/linux"             '[ "$(readlink ~/.config/git/os)" = "$HOME/.dotfiles/git/linux" ]'
check "git uses gh for GitHub auth"        'git config --get-all credential.https://github.com.helper | grep -q "gh auth"'
check "git does not sign commits"          '[ "$(git config commit.gpgsign)" != true ]'
check "zsh reads ZDOTDIR"                  '[ "$(zsh -ic "echo \$ZDOTDIR" 2>/dev/null | tail -1)" = "$HOME/.config/zsh" ]'
check "mise tools on PATH in zsh -c"       'zsh -c "command -v lazygit nvim starship eza"'
check "zsh-abbr loaded"                    'zsh -ic "abbr list" 2>/dev/null'
check "nvim plugins installed"             '[ -d ~/.local/share/nvim/lazy/lazy.nvim ]'
check "nvim starts without messages"       '[ -z "$(zsh -c "nvim --headless +qa" 2>&1)" ]'
check "own skills linked for Claude"       '[ -L ~/.claude/skills/coding/SKILL.md ]'
check "third-party skills installed"       '[ -e ~/.claude/skills/tdd/SKILL.md ]'
check "ported skills linked for Claude"   '[ -L ~/.claude/skills/retro/SKILL.md ]'
check "psql reads the repo psqlrc"         '[ "$(readlink ~/.psqlrc)" = "$HOME/.dotfiles/psql/psqlrc" ]'
check "ctags accepts the repo options"     '(cd "$(mktemp -d)" && printf "class Foo::Bar\nend\n" > a.rb && [ -z "$(ctags -R . 2>&1)" ] && grep -q "Foo::Bar" tags)'
check "pgcli installed"                    'command -v pgcli'
check "mdd installed"                      'zsh -c "mdd --version"'
check "~/.config/mddog links into the repo" '[ "$(readlink ~/.config/mddog)" = "$HOME/.dotfiles/mddog" ]'
check "gh-dash installed"                  'zsh -c "gh extension list" | grep -q gh-dash'
check "claude settings.json is a file"    '[ -f ~/.claude/settings.json ] && [ ! -L ~/.claude/settings.json ]'
if [ -n "${LANGUAGES:-}" ]; then
  check "language selection saved"       'grep -q "\"${LANGUAGES%%,*}\"" ~/.config/mise/miserc.local.toml'
  case ",$LANGUAGES," in *,ruby,*)
    check "ruby module installed"        'zsh -c "ruby-lsp --version"'
    check "gem reads the repo gemrc"     'zsh -c "gem env" | grep -q "concurrent_downloads"' ;;
  esac
  case ",$LANGUAGES," in *,go,*)   check "go module installed"   'zsh -c "gopls version"' ;; esac
else
  check "no language modules"            '! zsh -c "ruby --version" && ! zsh -c "gopls version"'
fi
check "checkout clean after bootstrap"     '[ -z "$(git -C ~/.dotfiles status --porcelain)" ]'
exit $failed
