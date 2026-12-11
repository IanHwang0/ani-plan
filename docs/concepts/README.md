# Pet Art Direction Concepts (Compare Only)

Side-by-side comparison of two candidate styles for the white Munchkin cat (`sit`, `hang`, `sleep`, and 8-frame 4-legged `walk`). Nothing here is wired into the app yet.

## 1. Pixel 48 (`pixel48/`)

- **What it does well:** Preserves the retro desktop-pet charm of the current 32px sprites while giving enough resolution for cheek and chest fur tufts, eye highlights, a two-tone tail, and readable four-legged gait separation.
- **How it fits the app:** Matches the existing palette-swap / photo-pet repaint pipeline cleanly because every pixel maps to a small discrete palette (fur, shade, accent, blush, outline).
- **Cost to redo ~15 actions:** Moderate-to-high manual craft per unique pose (hand-tuning 48x48 ASCII grids takes ~2x the time of 32px, though shared body/leg/tail stamps speed up multi-frame cycles like `walk`). Estimate ~1.5–2 days for all ~15 cat actions, plus a parallel pass if dog silhouettes are redrawn.

## 2. Soft Illustration (`illust/`)

- **What it does well:** Delivers a modern, sticker-like macOS aesthetic at 96x96 (2x Retina for 48pt) with smooth anti-aliased bezier curves, soft 2px outlines, gentle lavender gradients, and glossy expressive eyes that blend naturally with translucent glass UI.
- **How it fits the app:** Procedural CoreGraphics parts (reusable head, ears, eyes, articulated legs, swaying tail) make smooth multi-frame animations and subtle secondary motion easier to author and tweak than hand-editing pixel grids.
- **Cost to redo ~15 actions:** Lower marginal cost per action once the shared rig/helpers exist (~1–1.5 days for all ~15 cat actions, and easy to add extra frames or dog variations by swapping ear/snout/tail curves). However, photo-pet color repainting would need to switch from pixel palette-mapping to parameterized vector fill/gradient colors (or render dynamically from `pet-look.json`).
