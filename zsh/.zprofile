# Homebrew is macOS only; Linux boxes have no /opt/homebrew.
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"

# /etc/zprofile ran path_helper after .zshenv and moved /usr/bin ahead of the
# mise shims. Re-prepend them.
source "$ZDOTDIR/tools-path.zsh"

# Ruby debug server, by default, on this port
export RUBY_DEBUG_PORT=38698
