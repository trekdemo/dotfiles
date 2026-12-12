# Container entry point: the README one-liner against the snapshot that
# test/linux copies to /src, then a zsh shell (or the checks with --check).
set -u
export DEBIAN_FRONTEND=noninteractive

[ -x ~/.local/bin/mise ] || curl -fsSL https://mise.run | sh

# docker cp keeps the host uid; git won't clone a repo someone else owns.
sudo chown -R dev: /src

# --skip user: chsh asks for a password, and dev has none (zsh is started
# below instead).
~/.local/bin/mise ${LANGUAGES:+-E "$LANGUAGES"} bootstrap --from file:///src --from-dir ~/.dotfiles --config-dir mise --skip user --yes
status=$?
[ $status -eq 0 ] || echo "bootstrap failed (exit $status)"

case "${1:-}" in
  --check) exec bash /opt/dotfiles-test/check.sh ;;
  *) unset GITHUB_TOKEN; exec zsh -l ;;
esac
