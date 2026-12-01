#!/bin/bash
# One worktree per task for the paper game (branch paper), so sessions never share an index, a HEAD or a server.
#
#   .claude/tools/paper.sh start <name>   new worktree .claude/worktrees/<name> on branch task/<name>, cut from the
#                                         latest paper; prints its folder, its server port and its test port
#   .claude/tools/paper.sh ship [--wait]  (inside a task worktree, everything committed) rebase on the latest paper,
#                                         check every paper file parses, push to paper = publish; --wait follows the
#                                         site build to its end
#   .claude/tools/paper.sh done [<name>]  remove a task's worktree and branch once all of it is on paper
#   .claude/tools/paper.sh tidy           remove every task worktree that is on paper, clean and idle for 12 hours
#   .claude/tools/paper.sh list           every task worktree: commits not yet on paper, uncommitted files, last use
#   .claude/tools/paper.sh install        put the shared git pre-commit check in place (start does this too)
#
# The old shared checkout .claude/worktrees/paper (branch paper itself) is left as it is; ship moves it forward when it can.
set -u
common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || { echo "not in the eenhoornland repository" >&2; exit 1; }
MAIN=$(dirname "$common"); WTS="$MAIN/.claude/worktrees"; HTTPS=https://github.com/oscarvanderheide/eenhoornland.git
say() { printf '%s\n' "$*"; }
die() { printf 'paper.sh: %s\n' "$*" >&2; exit 1; }

fetch() { git -C "$MAIN" fetch -q origin paper 2>/dev/null || git -C "$MAIN" -c credential.helper= -c 'credential.helper=!gh auth git-credential' fetch -q "$HTTPS" paper:refs/remotes/origin/paper || die "cannot fetch origin/paper"; }
push() {   # push HEAD to paper; ssh first, then HTTPS with the gh login (GitHub closed ssh connections on 2026-11-29)
  git push -q origin HEAD:paper 2>/tmp/paper-push.$$ && return 0
  grep -qiE 'rejected|non-fast-forward|fetch first' /tmp/paper-push.$$ && return 2
  git -c credential.helper= -c 'credential.helper=!gh auth git-credential' push -q "$HTTPS" HEAD:paper 2>/tmp/paper-push.$$ && { git -C "$MAIN" update-ref refs/remotes/origin/paper HEAD; return 0; }
  grep -qiE 'rejected|non-fast-forward|fetch first' /tmp/paper-push.$$ && return 2
  cat /tmp/paper-push.$$ >&2; return 1
}
install_hook() {
  local h="$common/hooks/pre-commit"
  local body='#!/bin/sh
# installed by .claude/tools/paper.sh: the checks live in the checkout being committed
f="$(git rev-parse --show-toplevel)/.claude/hooks/pre-commit.sh"
[ -f "$f" ] && exec sh "$f"
exit 0'
  [ -f "$h" ] && [ "$(cat "$h")" = "$body" ] && return 0
  [ -f "$h" ] && ! grep -q 'paper.sh' "$h" && { say "note: $h exists and is not ours; left alone"; return 0; }
  printf '%s\n' "$body" > "$h" && chmod +x "$h"
}
ports() {   # a server port and a headless-Chrome port of its own per task name, the next free ones from a hash
  local n=$(( $(printf '%s' "$1" | cksum | cut -d' ' -f1) % 90 )) s c
  s=$((8800 + n)); while lsof -nP -iTCP:$s -sTCP:LISTEN >/dev/null 2>&1; do s=$((s + 1)); done
  c=$((9400 + n)); while lsof -nP -iTCP:$c -sTCP:LISTEN >/dev/null 2>&1; do c=$((c + 1)); done
  echo "$s $c"
}
cur_task() { local b; b=$(git symbolic-ref --short -q HEAD) || return 1; case "$b" in task/*) echo "${b#task/}";; *) return 1;; esac; }
idle_hours() { local t; t=$(git -C "$1" log -g -1 --format=%ct HEAD 2>/dev/null || git -C "$1" log -1 --format=%ct); echo $(( ($(date +%s) - ${t:-0}) / 3600 )); }
untracked() { git -C "$1" ls-files --others --exclude-standard; }
dirty() { git -C "$1" status --porcelain --untracked-files=no; }

remove_task() {   # $1 name; refuses unless everything is on origin/paper and nothing is left uncommitted
  local name=$1 dir="$WTS/$1" br="task/$1"
  [ -d "$dir" ] || die "no worktree $dir"
  git -C "$dir" merge-base --is-ancestor HEAD origin/paper || die "$br has commits that are not on paper yet: ship them first (or say why they should go)"
  [ -z "$(dirty "$dir")" ] || die "$dir has uncommitted changes:
$(dirty "$dir")"
  [ -z "$(untracked "$dir")" ] || die "$dir has new files that are not committed (commit or delete them):
$(untracked "$dir")"
  local s; s=$(cut -d' ' -f1 "$(git -C "$dir" rev-parse --absolute-git-dir)/task-ports" 2>/dev/null)
  if [ -n "$s" ]; then for p in $(lsof -ti tcp:"$s" -sTCP:LISTEN 2>/dev/null); do ps -o command= -p "$p" | grep -q serve.py && kill "$p"; done; fi
  git -C "$MAIN" worktree remove --force "$dir" || die "could not remove $dir"   # (--force only for ignored test output: checked clean above)
  git -C "$MAIN" branch -D -q "$br" 2>/dev/null
  say "removed $dir and branch $br"
}

case "${1:-}" in
start)
  name=${2:-}; [[ "$name" =~ ^[a-z0-9][a-z0-9-]{1,40}$ ]] || die "give a short name: start treehouse-ladder"
  [ -e "$WTS/$name" ] && die "$WTS/$name exists already (another session?): pick another name"
  install_hook; fetch; "$0" tidy --quiet
  base=origin/paper; git -C "$MAIN" merge-base --is-ancestor origin/paper paper 2>/dev/null && base=paper   # local paper may hold commits not pushed yet
  git -C "$MAIN" worktree add -q -b "task/$name" "$WTS/$name" "$base" || die "worktree add failed"
  read -r s c < <(ports "$name"); echo "$s $c" > "$(git -C "$WTS/$name" rev-parse --absolute-git-dir)/task-ports"
  say "worktree: $WTS/$name   (branch task/$name, from $base $(git -C "$WTS/$name" log -1 --format=%h))"
  say "go there: EnterWorktree with path $WTS/$name (or cd into it)"
  say "server:   python3 serve.py $s        (from the worktree root, in the background; it stops after 20 idle minutes)  ->  http://127.0.0.1:$s/paper/"
  say "tests:    SERVE=$s PORT=$c node cdp.mjs tests/t-paper-smoke.mjs"
  say "publish:  .claude/tools/paper.sh ship      finished: .claude/tools/paper.sh done"
  ;;
ship)
  name=$(cur_task) || die "ship from inside a task worktree (branch task/<name>); start one with: .claude/tools/paper.sh start <name>"
  top=$(git rev-parse --show-toplevel); cd "$top" || exit 1
  [ -n "$(untracked "$top" | grep -E '^(paper/|tests/t-)' )" ] && say "note: new files not committed (not shipped): $(untracked "$top" | grep -E '^(paper/|tests/t-)' | tr '\n' ' ')"
  for try in 1 2 3; do
    fetch
    git rebase -q --autostash origin/paper || die "the rebase on the latest paper stopped on a conflict: resolve it (git status), git rebase --continue, then ship again"
    git merge-base --is-ancestor origin/paper HEAD && [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/paper)" ] && { say "nothing to ship: paper already has all of task/$name"; exit 0; }
    if [ $try = 1 ]; then sh tests/parse.sh >/tmp/paper-parse.$$ 2>&1 || { cat /tmp/paper-parse.$$; die "not shipped: a paper file does not parse (above)"; }; fi
    push; r=$?
    [ $r = 0 ] && break
    [ $r = 2 ] && { say "paper moved on meanwhile; rebasing again"; continue; }
    die "push failed"
  done
  [ $r = 0 ] || die "push kept being overtaken; try again"
  git -C "$MAIN" fetch -q origin paper 2>/dev/null
  say "pushed $(git log -1 --format='%h %s' | cut -c1-90) to paper"
  # move the old shared checkout forward when nothing there is in the way (it may hold another session's edits)
  shared=$(git -C "$MAIN" worktree list --porcelain | awk '/^worktree /{w=$2} /^branch refs\/heads\/paper$/{print w}')
  if [ -n "$shared" ]; then git -C "$shared" merge -q --ff-only "$(git rev-parse HEAD)" 2>/dev/null && say "the shared checkout $shared is up to date" || say "note: the shared checkout $shared could not move forward (uncommitted edits there touch the same files, or it has commits of its own); left as it was"
  else git -C "$MAIN" branch -f paper HEAD 2>/dev/null; fi
  sleep 4; run=$(gh run list --branch paper --limit 1 --json databaseId,headSha,status --jq ".[] | select(.headSha==\"$(git rev-parse HEAD)\") | .databaseId" 2>/dev/null)
  if [ -n "$run" ]; then
    if [ "${2:-}" = --wait ]; then gh run watch "$run" --exit-status >/dev/null 2>&1 && say "live: https://oscarvanderheide.github.io/eenhoornland/paper/" || say "the site build $run FAILED: gh run view $run --log-failed"
    else say "site build $run started (about a minute): gh run watch $run --exit-status"; fi
  else say "site build not seen yet: gh run list --branch paper --limit 1"; fi
  ;;
done)
  fetch; name=${2:-$(cur_task)} || die "which task? done <name>"; remove_task "$name"
  ;;
tidy)
  fetch
  for dir in "$WTS"/*/; do dir=${dir%/}; name=$(basename "$dir")
    br=$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null) || continue
    [ "$br" = "task/$name" ] || continue
    git -C "$dir" merge-base --is-ancestor HEAD origin/paper || continue
    [ -z "$(dirty "$dir")" ] && [ -z "$(untracked "$dir")" ] || continue
    [ "$(idle_hours "$dir")" -ge 12 ] || continue
    remove_task "$name"
  done
  [ "${2:-}" = --quiet ] || say "tidy: done"
  ;;
list)
  fetch
  for dir in "$WTS"/*/; do dir=${dir%/}; br=$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null) || continue
    ahead=$(git -C "$dir" rev-list --count origin/paper..HEAD); behind=$(git -C "$dir" rev-list --count HEAD..origin/paper)
    printf '%-28s %-24s %2s not on paper, %3s behind, %2s uncommitted, %2s new files, idle %sh\n' "$(basename "$dir")" "$br" "$ahead" "$behind" \
      "$(dirty "$dir" | grep -c .)" "$(untracked "$dir" | grep -c .)" "$(idle_hours "$dir")"
  done
  ;;
install) install_hook && say "pre-commit check installed in $common/hooks/pre-commit" ;;
*) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
