#!/bin/sh
# git pre-commit check (installed in .git/hooks/pre-commit by `.claude/tools/paper.sh install`, shared by every
# worktree): every staged file of the paper game must parse and have no code swallowed by a mid-line `//` comment.
# This catches edits made with sed or scripts too, which the Claude edit hook does not see.
root=$(git rev-parse --show-toplevel) || exit 0
files=$(git diff --cached --name-only --diff-filter=ACMR -- 'paper/*.js')
[ -n "$files" ] || exit 0
tmp=$(mktemp -d); bad=0
for f in $files; do
  git show ":$f" > "$tmp/$(basename "$f")"
  if ! err=$(node --input-type=module --check < "$tmp/$(basename "$f")" 2>&1); then
    echo "pre-commit: SYNTAX ERROR in $f (the page would not load):"; echo "$err" | head -5; bad=1
  fi
done
if [ -f "$root/tests/swallow.py" ]; then
  (cd "$tmp" && mkdir -p paper && mv ./*.js paper/ 2>/dev/null; python3 "$root/tests/swallow.py" paper/*.js) || bad=1
fi
rm -rf "$tmp"
[ $bad = 0 ] || echo "pre-commit: fix the file(s) above and commit again (git commit --no-verify skips this check; don't)."
exit $bad
