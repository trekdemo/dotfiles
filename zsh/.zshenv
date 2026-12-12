# Read by every zsh, after ~/.zshenv set ZDOTDIR to this directory.
#
# Put mise's shims on PATH so non-interactive shells (`zsh -c` from another
# program, agent Bash tools, hooks) find mise tools instead of /usr/bin stubs.
# Interactive shells activate mise later, in .zshrc, which shadows the shims.
source "$ZDOTDIR/tools-path.zsh"
