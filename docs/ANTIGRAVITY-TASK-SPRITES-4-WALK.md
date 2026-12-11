# Task for Antigravity: ani-plan sprites, round 4 (4-legged walk, turn, jump)

Read docs/ANI-PLAN-BRIEF.md first. You own ONLY these paths:
- Assets/Sprites/
- scripts/make-placeholder-sprites.swift

Do not touch Sources/, Tests/, Package.swift, scripts/bundle.sh, scripts/release.sh, README.md or other docs/ files (Claude Code is editing them now).
No third-party code, no network, no new dependencies. Keep using the existing CoreGraphics/ImageIO script.

## Format (same as before)
- Horizontal PNG strip of 32x32 frames, transparent background. Sprites face LEFT; the app mirrors them.
- Cat and dog, same style, head and palette as their existing idle.png and cheer.png.
- Use ONLY the existing palette characters (K W O D C P B) and do not change the palette colors. A later step recolors these characters per user, so every pixel must keep its meaning: O = main fur, D = shaded fur, C = light fur (chest, muzzle, paws), K = outline/eyes, P = pink, B = blush, W = eye highlight.

## Problem to fix
walk.png today has 4 frames and only two legs (one front, one back). It reads as a two-legged animal and the cycle looks choppy.

## 1. Redraw `walk.png`: exactly 8 frames (256x32)
- Side view facing left, four legs. Near legs (front-near, back-near) drawn with O/C fill and K outline; far legs (front-far, back-far) drawn one shade darker with D fill, partly behind the body, offset 1-2 px.
- A real trot: diagonal pairs move together (near-front with far-back, then far-front with near-back). Over 8 frames each leg goes: contact, pass under the body, push off, lift forward, back to contact.
- Body bobs at most 1 px (down on contact frames, up on passing frames). The head stays steady: never more than 1 px of movement between frames.
- Tail sways gently over the cycle (it must loop: frame 8 flows into frame 1).
- Feet on contact touch the bottom row (y 31). No foot may slide backwards relative to the ground between frames (the app moves the sprite 1 sprite-pixel per frame while walking, so a planted foot should move 1 px to the right per frame inside the sprite to stay still on the ground).

## 2. New `turn.png`: exactly 3 frames (96x32)
Plays when the pet reverses direction, then the app mirrors the sprite.
1. Standing side view facing left (like walk contact frame, legs under the body).
2. Three-quarter view: body shortened, head turned toward the viewer.
3. Front view: facing the viewer, all four paws visible, like idle but standing.

## 3. New `jump.png`: exactly 4 frames (128x32)
Plays when the pet leaps up to hang from the top edge of the planner (the app moves the window up during frames 2-3).
1. Crouch, facing left, ready to spring (body 2 px lower).
2. Launch: body stretched diagonally up-left, back legs extended down.
3. Airborne, front paws reaching straight up above the head, body vertical.
4. Front paws at the top rows (y 0-3) as if grabbing a ledge, body dangling, the same position as hang.png frame 1 so it hands over smoothly.
- Keep every frame fully inside 32x32. Nothing cut off.

## Done means
- `swift scripts/make-placeholder-sprites.swift` regenerates every PNG with no errors.
- walk.png is 256x32; turn.png is 96x32; jump.png is 128x32, for both cat and dog.
- All other PNGs are unchanged apart from regeneration.
- Run `sips -g pixelWidth -g pixelHeight Assets/Sprites/cat/walk.png Assets/Sprites/dog/walk.png Assets/Sprites/cat/turn.png Assets/Sprites/dog/turn.png Assets/Sprites/cat/jump.png Assets/Sprites/dog/jump.png` and report the result.
- Run `git status --short` and report it. Do not commit or push.
