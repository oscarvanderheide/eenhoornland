#!/usr/bin/env python3
"""Claude Code hook (PreToolUse on Bash): stop git commands that touch other sessions' work.

Several Claude sessions work in this repository at the same time, and some share one checkout. On 2026-11-29 a
`git reset` undid another session's commits and a `git add -A` swept a half-finished file into the wrong commit.
Blocked (exit 2, the reason goes back to Claude):
  git reset (except `git reset -- <paths>`), git add -A/--all/./-u/:/, git commit -a/--amend,
  bare git stash / stash pop / stash clear / stash drop, git checkout . / git restore . (without --staged),
  git clean, git push --force / -f (--force-with-lease too).
Only real commands are judged: words inside a quoted commit message are not.
Test by hand:  echo '{"tool_input":{"command":"git add -A"}}' | python3 .claude/hooks/guard-git.py; echo $?
"""
import json, re, shlex, sys

try:
    cmd = json.load(sys.stdin).get('tool_input', {}).get('command', '') or ''
except Exception:
    sys.exit(0)
if 'git' not in cmd:
    sys.exit(0)
# heredoc bodies are text, not commands (and an apostrophe in one made the whole command unreadable): drop them
def no_heredocs(c):
    out, lines, i = [], c.split('\n'), 0
    while i < len(lines):
        out.append(lines[i]); m = re.search(r"<<-?\s*['\"]?(\w+)['\"]?", lines[i]); i += 1
        if m:
            while i < len(lines) and lines[i].strip() != m.group(1): i += 1
            i += 1
    return '\n'.join(out)
cmd = no_heredocs(cmd).replace('\n', ' ;\n')   # (a new line ends a command, as ; does)
try:
    lex = shlex.shlex(cmd, posix=True, punctuation_chars=True)
    lex.whitespace_split = True
    toks = list(lex)
except ValueError:
    sys.exit(0)   # cannot read it (unbalanced quotes): let it through rather than block real work

SEP = {';', '&&', '||', '|', '&', '(', ')', '\n'}
segs, cur = [], []
for t in toks:
    if t in SEP or all(c in ';&|()' for c in t):
        if cur: segs.append(cur)
        cur = []
    else:
        cur.append(t)
if cur: segs.append(cur)

def why(seg):
    # skip env assignments and wrappers in front: FOO=1 git ..., command git ...
    i = 0
    while i < len(seg) and ('=' in seg[i] and not seg[i].startswith('-') or seg[i] in ('command', 'env', 'nice', 'time')):
        i += 1
    if i >= len(seg) or seg[i].rsplit('/', 1)[-1] != 'git':
        return None
    i += 1
    while i < len(seg) and seg[i].startswith('-'):   # git -C dir / -c k=v / --no-pager
        i += 2 if seg[i] in ('-C', '-c', '--git-dir', '--work-tree') else 1
    if i >= len(seg):
        return None
    sub, args = seg[i], seg[i + 1:]
    flags = [a for a in args if a.startswith('-') and a != '--']
    short = ''.join(a[1:] for a in flags if not a.startswith('--'))
    if sub == 'reset':
        if '--' in args and not any(a in ('--hard', '--soft', '--mixed', '--keep', '--merge') for a in args):
            return None
        return '`git reset` moves the branch or the index for every session sharing this checkout. To unstage a file use `git restore --staged <file>`; to undo your own last commit, make a new commit that reverts it.'
    if sub == 'add':
        if any(a in ('-A', '--all', '.', '-u', '--update', ':/', '*', '--no-ignore-removal') for a in args) or 'A' in short or 'u' in short:
            return '`git add` with -A, -u or `.` also takes files other sessions are changing. Add your own files by path: `git add paper/x.js tests/t-x.mjs`.'
    if sub == 'commit':
        if '--amend' in args:
            return '`git commit --amend` rewrites a commit that may not be yours (another session may have committed since). Make a new commit instead.'
        if '--all' in args or 'a' in short:
            return '`git commit -a` commits every changed file, other sessions\' half-done work included. Commit by path: `git commit -m ... -- <your files>`.'
    if sub == 'stash':
        rest = [a for a in args if not a.startswith('-')]
        if not rest or rest[0] in ('pop', 'clear', 'drop'):
            return 'The stash is shared by every checkout and session. Set work aside with a temporary commit on your own branch instead.'
    if sub in ('checkout', 'restore'):
        if '--staged' not in args and any(a in ('.', ':/', '*') for a in args):
            return f'`git {sub} .` throws away every uncommitted change in the checkout, other sessions\' too. Name your own files.'
    if sub == 'clean':
        return '`git clean` deletes untracked files, other sessions\' new files too. Delete your own files by name.'
    if sub == 'push':
        if any(a.startswith('--force') for a in args) or 'f' in short:
            return 'A force push can throw away commits other sessions pushed. Rebase on the latest and push normally.'
    return None

for seg in segs:
    r = why(seg)
    if r:
        print('Blocked by .claude/hooks/guard-git.py: ' + r, file=sys.stderr)
        sys.exit(2)
sys.exit(0)
