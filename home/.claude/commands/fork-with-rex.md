---
description: Fork this conversation into a new Rex pane (like /fork, but opened beside this one)
argument-hint: "[right|left|above|below]"
allowed-tools: Bash(rex split:*)
disable-model-invocation: true
---

!`d="$ARGUMENTS"; rex split -b "$REX_BLOCK" -c "$PWD" --split="${d:-right}" --label fork -- claude --resume "${CLAUDE_SESSION_ID}" --fork-session`

The forked session was opened in a new Rex pane by the command above. Reply with a single short line confirming it (or report the error output if `rex split` failed). Do nothing else.
