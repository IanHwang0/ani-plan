# Task for Antigravity: ani-plan sprites, round 2

Read docs/ANI-PLAN-BRIEF.md first. You own ONLY these paths:
- Assets/Sprites/
- scripts/make-placeholder-sprites.swift

Do not touch Sources/, Tests/, Package.swift, scripts/bundle.sh or README.md (Claude Code owns them and is editing them now).
No third-party code, no network, no new dependencies. Keep using the existing CoreGraphics/ImageIO script.

## Format (same as round 1)
- Horizontal PNG strip of 32x32 frames, transparent background, same palettes as now.
- One file per action: Assets/Sprites/<cat|dog>/<action>.png
- The app draws each frame at 64pt with nearest-neighbor scaling.
- Sprites face LEFT by default. The app mirrors them for right-facing.
- Do this for both cat and dog.

## New sprites (the app already loads these names; until they exist it falls back to idle.png)

1. `hang.png`: 2 frames. The pet hangs from a ledge by its two front paws.
   - The paws hook over the ledge at the very top rows of the frame (y 0 to 3).
   - Its body dangles straight down below the paws, facing the viewer.
   - Frame 2: legs and tail swing slightly.
   - The app places the frame so the top 3 px (6pt) of the paws sit above the planner's top edge.

2. `done.png`: 2 frames. Everything is done; the pet rests its chin on a ledge.
   - Only the head and two front paws are drawn. No body below them.
   - The paws rest flat on the bottom rows (y 27 to 31). The head sits just above and between them.
   - Eyes are closed happy arcs (^ ^) and it is smiling.
   - Frame 2: one ear twitches or a small blink-and-smile change. This plays slowly.

3. `groom.png`: 2 to 4 frames. Sitting, licking a raised front paw.

4. `stretch.png`: 2 to 4 frames. A play-bow stretch: front paws reach forward (to the left), rear end up, then back to standing.

## Redraw `peek.png` (both animals)
- The user's feedback: the current peek looks like a sideways or squashed face. They want the pet lying flat on its belly, head UPRIGHT (eyes level, ears up), with BOTH front paws stretched out forward (to the left), peeking in from the right screen edge.
- Only the LEFT 20 px of the frame are visible on screen. The rest is off screen.
- Keep the head and both paws inside x 0 to 19: paws at the far left, the head right behind them.
- 2 frames: the second frame is a blink or a small paw wiggle.

## Done means
- `swift scripts/make-placeholder-sprites.swift` regenerates every PNG with no errors.
- The new files exist for both animals: hang, done, groom, stretch, plus the redrawn peek.
- Every file's height is 32 and its width is a multiple of 32.
- Report the list of files and their sizes, run `sips -g pixelWidth -g pixelHeight` on each, and stop. Do not commit or push. Claude Code reviews, builds and commits.
