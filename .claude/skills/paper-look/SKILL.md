---
name: paper-look
description: A second pair of eyes on how a paper-game island looks from the camera before Oscar sees it. Shoots every named place of the island(s) at his phone's size and has a reviewer who did not build it look for overlaps, hidden figures, scattered planting, copied props and cramped spots. Use after placing, moving or adding things on a paper set, before shipping, or when asked "/paper-look <island>".
---

# /paper-look <island ...> [places]

Many of Oscar's corrections are things a screenshot already showed: a prop running into the bed, a tree in front of her, flowers scattered like litter, a ladder through her. Whoever placed them looks at the shot and sees what they meant to build. This skill has someone else look.

Islands (set names): `dorp` `bos` `wei` `strand` `regenboog` `sneeuw` `kasteel`, and rooms such as `huis` `boomhut` `kasteelzaal`. No island given: the ones changed on this branch (`git diff --name-only origin/paper -- paper/set-*.js`). Optional places: `PLACES=start,swing`.

## 1. Shoot

From the root of your task worktree, with its server running (`.claude/tools/paper.sh start` printed both ports; `cat "$(git rev-parse --absolute-git-dir)/task-ports"` shows them again):

```sh
SERVE=<port> PORT=<cdp port> SETS=wei,dorp node cdp.mjs tests/t-paper-placelook.mjs     # PLACES=a,b for only those
```

The shots land in `tmp-shots/look-<set>-<place>.png`, 750 × 313 points at ×2, the way Oscar holds his phone. A film on arriving is waited out.

## 2. Hand them to a reviewer who did not build it

Start one Agent per island (general-purpose, all in one message so they run side by side). Give each **only** the absolute paths of its shots and the checklist below, not what you changed or meant: a reviewer told the intent sees the intent. Ask for a list per shot: the place, what is wrong, where in the picture, how bad (would Oscar notice at a glance / only looking closely), and the plainest fix (move it which way, take it out). Nothing wrong is a fine answer.

Checklist (each line is something Oscar has caught himself):
- **Running into each other.** Seen from this camera, does any thing stand through or against another (a toy level with a bed runs into it, a mirror in front of a bed, a ball under a slide's foot, a pinwheel where she lands)? Furniture or props crammed with no room round them?
- **Figures hidden.** Is the girl, her sister or the unicorn hidden or cut off by something between them and the camera (a tree, a hill's front row, a ladder, a lamp in front of what she holds up)? A faint see-through of her means something is in front of her: is that something needed there?
- **Planted, not scattered.** Ground cover grows in patches with bare lawn between, one kind and one family of colours per patch, thick in the middle; trees in groves of two or three at the back and sides. Wrong: an even scatter of many kinds, a tree in the middle of the view, anything astride a path's edge or a stepping stone.
- **Things make sense.** A path starts and ends at something; stepping stones do not run under a deck; water lies above its rim; a strip of sand or a wet edge narrows to nothing rather than stopping square; nothing hangs in mid-air (a chair, a rug, a lamp) unless it is meant to.
- **This island's own.** Anything that looks like another island's thing (the village's windmills and garden flowers, the same lanterns, benches or tufts everywhere)?
- **The picture as a whole.** Busy blobs in the soft-focus foreground; a toy's spot so tight she covers it; an empty stretch that reads as unfinished.
- **Thought bubbles** in a shot: do the small puffs lead to the thinker's head?

## 3. Check, fix, shoot again

The reviewer can be wrong: look at each shot it names yourself before you act. Fix what is real, shoot those places again (`PLACES=`), and look. Then tell Oscar in a line or two what the look found, what you fixed, and what you left and why.
