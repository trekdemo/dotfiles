# ------------------------------------------------------------------------------
# Core
# ------------------------------------------------------------------------------
brew 'mise'
brew 'stow'         # Organize software neatly under a single directory tree
brew 'entr'         # Run command on filechange
brew 'git'
brew 'git-lfs'
brew 'ctags'
brew 'ag'
brew 'rsync'
brew 'htop'
brew 'httpie'
brew 'imagemagick', link: true
tap 'olets/tap'
brew 'olets/tap/zsh-abbr'
brew 'opencode'
brew 'pi-coding-agent'

# Markdown preview (GUI-like headings and mermaid)
tap 'qu8n/tap'
brew 'qu8n/tap/mddog'

tap 'atlassian/homebrew-acli'
brew 'acli'

# ------------------------------------------------------------------------------
# Apps for work
# ------------------------------------------------------------------------------
cask 'kitty'
cask 'ghostty'
brew 'kubectx'
# tap 'derailed/k9s'
# cask 'google-cloud-sdk'
cask 'raycast'

# ------------------------------------------------------------------------------
# Fonts
# ------------------------------------------------------------------------------
cask 'font-victor-mono-nerd-font'
cask 'font-jetbrains-mono-nerd-font'

# ------------------------------------------------------------------------------
# GPG Signing
# ------------------------------------------------------------------------------
# GPG commit signing setup: create a key in GPG Keychain, get its ID via
# `gpg --list-secret-keys --keyid-format=long`, set it with
# `git config --global user.signingkey <ID>`, then point gpg-agent at this:
# echo "pinentry-program $(brew --prefix)/bin/pinentry-mac" >> ~/.gnupg/gpg-agent.conf
# gpgconf --kill gpg-agent
brew 'pinentry-mac'
cask 'gpg-suite'
