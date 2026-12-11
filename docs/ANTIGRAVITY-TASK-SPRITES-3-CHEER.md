# Task for Antigravity: ani-plan sprites, round 3 (cheer)

Read docs/ANI-PLAN-BRIEF.md first. You own ONLY these paths:
- Assets/Sprites/
- scripts/make-placeholder-sprites.swift

Do not touch Sources/, Tests/, Package.swift, scripts/bundle.sh, README.md or docs/ (Claude Code is editing them now).
No third-party code, no network, no new dependencies. Keep using the existing CoreGraphics/ImageIO script and its palettes.

## Format (same as rounds 1 and 2)
- Horizontal PNG strip of 32x32 frames, transparent background.
- Sprites face LEFT. The app mirrors them for right-facing.
- Both cat and dog, in the same style as their existing idle.png and walk.png.

## New sprite: `cheer.png`, exactly 4 frames (128x32)
The pet celebrates for about one second when the user checks off a to-do item.
It plays at 8 frames per second and loops twice, so it must loop cleanly.
1. Crouch: body squashed 2 px lower than idle, ready to jump. Eyes open.
2. Jump up: whole body 4 px higher than idle, both front paws raised up. Eyes are happy closed arcs (^ ^), mouth open smiling.
3. Top of the jump: body 6 px higher than idle, paws up, tail up. Same happy eyes.
4. Landing: like frame 1 but with happy eyes.
- Feet must touch the bottom row (y 31) in frames 1 and 4 (the app puts the bottom row on the planner's edge).
- Keep the whole body inside the 32x32 frame in every frame. Nothing may be cut off at the top in frame 3.
- Do not draw hearts or sparkles. The app draws those itself.

## Done means
- `swift scripts/make-placeholder-sprites.swift` regenerates every PNG with no errors.
- Assets/Sprites/cat/cheer.png and Assets/Sprites/dog/cheer.png exist, each 128x32.
- The other PNGs are unchanged apart from regeneration (`git status --short Assets` shows only the two new files, or identical rewrites).
- Run `sips -g pixelWidth -g pixelHeight` on both new files and report the result. Do not commit or push.
