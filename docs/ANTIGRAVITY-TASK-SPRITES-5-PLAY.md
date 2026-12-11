# Task for Antigravity: ani-plan sprites, round 5 (play, zoomies, fix hang tail)

Read docs/ANI-PLAN-BRIEF.md first. You own ONLY these paths:
- Assets/Sprites/
- scripts/make-placeholder-sprites.swift

Do not touch Sources/, Tests/, Package.swift, scripts/bundle.sh, scripts/release.sh, README.md or other docs/ files (Claude Code is editing them now).
No third-party code, no network, no new dependencies. Keep using the existing CoreGraphics/ImageIO script.

## Format (same as before)
- Horizontal PNG strip of 32x32 frames, transparent background, plus the matching `.txt` letter grid next to it (one 32-line block per frame, separated by a blank line, exactly like the existing files). The PNG and the `.txt` must show the same frames.
- Sprites face LEFT; the app mirrors them.
- Cat and dog, same style, head and palette as their existing idle.png, walk.png and cheer.png.
- Use ONLY the existing palette characters (K W O D C P B, "." empty) and do not change the palette colours. A later step recolours these characters per user, so every pixel must keep its meaning: O = main fur, D = shaded fur, C = light fur (chest, muzzle, paws), K = outline/eyes, P = pink, B = blush, W = eye highlight.
- Every frame fully inside 32x32, feet on the bottom row (y 31) unless airborne. Nothing cut off.

## 1. Fix `cat/hang.png` frame 2
The tail floats detached below the feet. Connect it to the body (hanging down from the rump, swaying) like in frames 1 and 3. Check the dog's hang.png for the same problem and fix it if present. Do not change anything else in hang.

## 2. New `run.png`: exactly 6 frames (192x32), cat and dog
Zoomies: a fast gallop played when the pet celebrates. Side view facing left, four legs, a real gallop (gathered: all four legs under the body; extended: front legs reaching forward, back legs kicked back, body stretched and 1 px higher). Ears back, tail streaming behind. Must loop (frame 6 flows into frame 1). Body bob at most 2 px.

## 3. New `pounce.png`: exactly 6 frames (192x32), cat and dog
Playful pounce at an imaginary bug, played now and then while idle in the planner.
1-2. Crouch low, rump up, eyes wide (W highlights visible), tail tip up.
3. Butt wiggle: rump shifted 1 px.
4. Leap forward-left, body stretched, front paws reaching.
5. Land with front paws together on the ground at the left, body still low.
6. Sit up proud (like idle, facing left/three-quarter).

## 4. New `roll.png`: exactly 6 frames (192x32), cat and dog
Happy roll onto the back, played when the pet is in a great mood.
1. Lying down on its side facing left.
2. Half-rolled, belly (C) showing.
3-4. On its back, all four paws up and bent, wiggling between 3 and 4 (paws move 1 px), face upside-down or sideways with closed happy eyes.
5. Rolling back.
6. Lying on its side again (same as frame 1, so it can return to idle).

## Done means
- `swift scripts/make-placeholder-sprites.swift` regenerates every PNG with no errors.
- run.png, pounce.png and roll.png are 192x32 for both cat and dog, each with a `.txt` of exactly 6 frames.
- hang.png keeps its frame count; its tail is attached in every frame.
- All other PNGs and `.txt` files are unchanged apart from regeneration.
- Run `sips -g pixelWidth -g pixelHeight Assets/Sprites/*/run.png Assets/Sprites/*/pounce.png Assets/Sprites/*/roll.png Assets/Sprites/*/hang.png` and report the result.
- Run `git status --short` and report it. Do not commit or push.
