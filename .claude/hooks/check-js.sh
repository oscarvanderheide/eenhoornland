#!/bin/sh
# Claude Code hook (PostToolUse on Edit/Write): after an edit to a file of the paper game, check that one file.
#  1. it still parses as a module (`node --check file.js` says yes to anything here, so it is fed in as a module)
#  2. no `// note` patched into the middle of a line has swallowed the code after it (tests/swallow.py)
#  3. then prettier formats it the way every paper file is (only when the checkout has .prettierrc.json)
# Exit 2 sends the message back to Claude, who must fix it before going on. Other files: nothing.
# Test by hand:  echo '{"tool_input":{"file_path":"/abs/path/paper/kit.js"}}' | sh .claude/hooks/check-js.sh
f=$(jq -r '.tool_input.file_path // .tool_response.filePath // empty')
case "$f" in */paper/*.js) ;; *) exit 0 ;; esac
[ -f "$f" ] || exit 0
if ! err=$(node --input-type=module --check < "$f" 2>&1); then
  printf 'SYNTAX ERROR in %s (the page will not load):\n%s\n' "$f" "$(printf '%s' "$err" | head -6)" >&2
  exit 2
fi
root=$(git -C "$(dirname "$f")" rev-parse --show-toplevel 2>/dev/null)
if [ -n "$root" ] && [ -f "$root/tests/swallow.py" ]; then
  if ! out=$(python3 "$root/tests/swallow.py" "$f" 2>&1); then
    printf '%s\nA `//` comment in the middle of a line turned the code after it into a comment. Put the comment on a line of its own.\n' "$out" >&2
    exit 2
  fi
fi
if [ -n "$root" ] && [ -f "$root/.prettierrc.json" ] && command -v prettier >/dev/null 2>&1; then
  prettier --config "$root/.prettierrc.json" --write --log-level warn "$f" >/dev/null 2>&1
fi
exit 0
