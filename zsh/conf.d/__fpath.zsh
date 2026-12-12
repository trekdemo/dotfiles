fpath=("$ZDOTDIR/functions" "${fpath[@]}")

for func in "$ZDOTDIR"/functions/*(N:t); do
  autoload -Uz "$func"
done
