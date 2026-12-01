# Eenhoornland

A game for Oscar's two young daughters, Anna and Fenna, who cannot read. There are two versions, on two branches:

- **The pixel game (1.x)** on `main`: `index.html`, `js/`. The girls play it. How to work on it: the skill `eenhoornland-dev`.
- **The paper game (2.0)** on branch **`paper`**: everything under `paper/`. All new work happens here. Read `paper/PLAN.md` (on branch `paper`, not the stale copy on `main`) before you change anything, and `paper/STYLE.md` before drawing a figure.

A push publishes: `main` at https://oscarvanderheide.github.io/eenhoornland/, `paper`'s `paper/` folder at `/paper/`. Oscar wants finished work committed and pushed without asking. **This file and everything tracked under `.claude/` is the same on both branches**: change it on both, or not at all (like `.github/workflows/pages.yml`).

## Working on the paper game: one worktree per task

Several sessions work at once. Each takes a worktree of its own, so nobody shares an index, a HEAD or a server:

```sh
.claude/tools/paper.sh start <short-name>   # new worktree .claude/worktrees/<name>, branch task/<name>, from the latest paper
```

Then EnterWorktree with the path it prints (or work there with absolute paths), and run the server it names in the background. `serve.py` stops by itself after 20 minutes without a request (Oscar: forgotten servers ate his battery), so start it again when a test cannot connect; never use `python3 -m http.server`, which runs forever. `cdp.mjs` closes its headless Chrome and deletes its profile when it ends. Commit your own files by path, as often as you like. To publish:

```sh
.claude/tools/paper.sh ship     # rebase on the latest paper, check every paper file parses, push to paper (= live in about a minute)
```

Ship as often as there is something worth showing Oscar. When the task is finished, after the last ship: `.claude/tools/paper.sh done` removes the worktree and its branch; it refuses while anything is not on paper or not committed. `start` also sweeps away finished worktrees that someone forgot (on paper, clean, idle 12 hours). `paper.sh list` shows them all. Never delete another session's worktree by hand.

`.claude/worktrees/paper` is the old shared checkout of branch `paper`. Don't start new work in it; `ship` moves it forward when it can.

## Checking a change

- Headless Chrome, not the app's browser pane (that one crawls at 1 fps when hidden): the server `start` printed, then `SERVE=<port> PORT=<cdp port> node cdp.mjs <script.mjs>` from the worktree root. A script is `export default async function (t)`; `t.go`, `t.ev`, `t.click`, `t.shot`. Screenshots go to `tmp-shots/` and can be Read.
- `tests/t-paper-smoke.mjs`: the half-minute look. `tests/t-paper-play.mjs` with `ONLY=<part>`: one toy. `tests/t-paper-placelook.mjs` (`SETS=wei PLACES=a,b`): a shot at every named place, for how things are placed. The window `__p` in the page is the test API (`__p.places(set)`, `__p.placeAt(x, z)`, `__p.story(name)`, `__p.info()`, `__p.stats()`).
- **No full test rounds before a ship** (Oscar: they cost minutes each). Check what you changed, look at a picture at 750 × 313 (his phone, lying down), ship, and say plainly what was and was not checked.
- Look at every shot for things running into each other from the camera (a prop through a bed, a tree in front of her, a thought bubble's puffs not ending at the thinker's head) before you ship. `/paper-look <island>` gets a second pair of eyes on it.
- `?dev` on the game's address (also `?test`) opens the story book (jump to any part of the story) and a readout of where she is. Oscar may paste a readout into his message: its `?dev&load=...` link opens exactly his game.

## Traps (each has cost a debugging round)

- **A `//` comment patched into the middle of a line swallows the code after it.** It happened five times while the files were written in long lines; since 2026-12-01 they are formatted by prettier (`.prettierrc.json`, and the edit hook formats every file you edit, so read a file again after editing it). Put comments on a line of their own. A hook checks every edit (`.claude/hooks/check-js.sh`) and git checks every commit (`.claude/hooks/pre-commit.sh`), but a swallowed line can still parse: when a patch "does nothing", look at what a comment ate first.
- `node --check file.js` passes anything here. Use `sh tests/parse.sh` (feeds each file in as a module), and trust only a page that loads.
- `__p.toy(name)` adds a field `on` to a toy, overwriting a field of that name. Call toy state something else.
- While a toy plays (`S.play`), a tap never reaches `S.tap` handlers: paper.js turns it into a short push or `act`. A toy that should answer a tap reads that push itself.
- A test's tap on a spot hits whatever card stands in front of it (`__p.placeAt` puts the unicorn just north of her). Place her to the side and aim at a part nothing covers.
- Git: never reset, amend, `add -A`, bare `stash` or force-push; `.claude/hooks/guard-git.py` blocks them. They have undone other sessions' work.
- If `git push` over ssh fails, `paper.sh ship` falls back to HTTPS with the gh login by itself.

## What Oscar wants from the game

The memory notes carry his taste in his own words. In short: a quiet world that answers touch (Pok Pok, LEGO DUPLO), Game Boy Zelda exploring, fewer things each richer, every island its own plants and props, ground cover planted in patches, no completion counters (coins as a number are the one thing counted), small real physics toys, films that take their time. His examples illustrate a principle: extend them with your own ideas and say which are yours.
