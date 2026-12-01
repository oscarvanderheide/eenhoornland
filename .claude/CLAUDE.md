# Eenhoornland

The pixel-art unicorn game (1.x) for Oscar's two young daughters, Anna and Fenna, who cannot read. They play it at https://oscarvanderheide.github.io/eenhoornland/ (a push to `main` publishes it). How to work on it: the skill `eenhoornland-dev`. Oscar wants finished, verified work committed and pushed without asking.

**The paper game is not here any more.** On 2026-12-01 it became a repository of its own, Unicorn Island: `~/Projects/unicorn-island`, live at https://oscarvanderheide.github.io/unicorn-island/. Work on it there, never here; `paper/index.html` in this repository only forwards old links to it.

- Dev servers: `python3 serve.py <port>`; it stops by itself after 20 minutes without a request (Oscar: forgotten servers ate his battery). Never `python3 -m http.server`, which runs forever. `cdp.mjs` closes its headless Chrome and deletes its profile when it ends.
- Git: never reset, amend, `add -A`, bare `stash` or force-push; `.claude/hooks/guard-git.py` blocks them. Several sessions may work in this repository at once: commit your own files by path.
