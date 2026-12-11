# Antigravity task 6: two style concepts for the pet (compare, don't ship)

The owner wants to pick the pet's next art direction by comparing two concepts side by side.
Nothing here goes into the app yet. Do not touch `Assets/Sprites/` or `Sources/`.

## Owned paths (write only here)
- `docs/concepts/` (all output images)
- `scripts/concept-pixel48.swift`
- `scripts/concept-illust.swift`

Run them with `swift scripts/concept-pixel48.swift` and `swift scripts/concept-illust.swift`.
Use `sips` to check sizes. Do not run anything else.

## Subject
The same character as the current app: a white Munchkin-style cat. It has snow-white fur, soft
lavender shading, pink inner ears, a pink nose and pink blush, a dark outline, and big friendly
eyes. Make the cat only; no dog in this round.

## The two styles
1. **Pixel 48**: 48x48 pixel art with a 1px dark outline and hard pixels (no anti-aliasing).
   It has more detail than today's 32px: fur tufts on the cheeks and chest, a two-tone tail, and
   eye highlights. Keep the cute chibi proportions: big head, short legs. Use the same palette
   style as `scripts/make-placeholder-sprites.swift` (letter grids → PNG is fine).
2. **Soft illustration**: a smooth vector look drawn with CoreGraphics bezier paths. It is
   anti-aliased, with rounded shapes, a soft 2px outline, gentle gradient shading and a
   sticker-like feel. Render each frame at 96x96 px (shown at 48pt on a Retina screen).

## Frames to make, for EACH style
Put them in `docs/concepts/pixel48/` and `docs/concepts/illust/`:
- `sit.png`: one frame, sitting, facing left, tail curled around the feet.
- `hang.png`: one frame. The cat hangs from a ledge. **Both front paws grip the very top edge:**
  the paws and toes rest ON TOP of a horizontal line at y = 6 px (pixel) or y = 12 px (illust).
  The head is just below the line, and the body and back legs dangle under it, tail hanging.
  Draw that ledge line in the image as a 2px dark-grey (#3A3A3A) bar across the full width, so the
  grip reads clearly. Paws must overlap the bar, not float under it.
- `sleep.png`: one frame, curled up asleep in a loaf/donut shape, eyes closed.
- `walk.png`: a horizontal strip of **8 frames**, facing left (pixel: 384x48; illust: 768x96).
  It must be a real **four-legged walk**. Study how cats walk: the lateral sequence is left hind,
  left fore, right hind, right fore. In every frame all four legs must be visible and drawn
  separately, near pair darker/front and far pair lighter (shaded D) behind. Use 2 contact
  frames, 2 passing frames and the in-betweens. The far legs must move too: no frame may show
  only two legs moving. Add a 1px body bob on the passing frames and a gentle tail sway.
  The feet stay on the same baseline (bottom row of the figure).

Also write `docs/concepts/README.md` with 3-5 lines per style: what it does well and what it
would cost to redo all ~15 actions in that style.

## Done when
- These 8 files exist with the exact pixel sizes above (check with `sips -g pixelWidth -g pixelHeight`):
  `pixel48/{sit,hang,sleep}.png` (48x48), `pixel48/walk.png` (384x48),
  `illust/{sit,hang,sleep}.png` (96x96), `illust/walk.png` (768x96).
- Transparent backgrounds (except the ledge bar in hang.png).
- In both walk strips, all four legs appear in every frame and the legs differ frame to frame.
- Report the sips output and `git status --short` at the end.
