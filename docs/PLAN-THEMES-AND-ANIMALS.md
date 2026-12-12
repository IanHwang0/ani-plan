# Backgrounds and more animals (decided 2026-12-12)

## Animals (four for now)
- cat, dog (existing), red panda, rabbit. Fish and bird are set aside (2026-12-12); the notes
  below stay for when they come back.
- Fish: the whole planner becomes a tank. The fish swims behind the list (water, bubbles,
  seaweed, sand). Ticking an item drops a food pellet and the fish swims up to eat it.
  It does not peek from the screen edge.
- Bird: lives on the planner's top edge (hops, short flights).
- Red panda (replaces the turtle, 2026-12-12): on the bottom sill, like the cat; curls up
  to sleep with its striped tail. Pixel sprites done: rust fur, dark legs, white mask,
  round ears, ringed bushy tail (pet.js SPECIES.redpanda, gen.js). Photo pets stay cat or dog.
- Rabbit: on the bottom sill, hops. Pixel sprites done: white fur shaded cool grey, long
  upright ears with pink inside (they sweep back near the frame top), a puff tail, and an
  8-frame hop in place of the walk.

## Art style (user picks after choosing the animal)
- Two styles per animal: pixel (48px codixel, always kept) and soft (smooth, outline-free,
  white and pastel, pink inner ears, small blush). The onboarding asks for the style right
  after the animal; settings can switch it later.
- Soft is built: scripts/soft/gen.js renders the same poses as the pixel set (no new art),
  smooth and pastel, at 144px per frame into Assets/SpritesSoft. The style is stored under
  "petStyle" (PetArtStyle); onboarding shows a Pixel/Soft switch under the animal preview,
  and the gear menu has "Art style". Photo pets stay pixel.
- Soft-style reference: the user's sheet of white rabbits on pale mint (style only, not copied).
  Pale mint also becomes a background option.

## Backgrounds (like chat wallpapers)
- Applies to the planner's inner background only. Text colour adapts to stay readable.
- Options: blank (plain), glass, paper (current default), plus one or two per animal
  (for example aquarium, grass, window, night). Any background goes with any animal;
  a fish would default to the aquarium.

## Build order (one session and commit each)
1. Background system: paper, plain, mint, glass in the gear menu. Done (b8bc555).
2. Red panda on the sill (pixel). Done.
3. Rabbit on the sill (pixel). Done.
4. Soft art style for all four, with the style picker. Done.
5. Per-animal backgrounds. Done: Sunny window (cat), Picnic (dog), Bamboo (red panda),
   Meadow (rabbit). Each is a sheet colour plus a faint scene on the sill only
   (SillScene.swift), so text never sits on a pattern. Any background goes with any pet.
Later, maybe: fish + aquarium, bird on the top edge.

## Open
- Reference images: rabbit and red panda sheets were shown as screenshots (soft style,
  2026-12-12) but the temp files are gone; save them to docs/references/ (git-ignored).
  Still empty as of the red panda step.
- Feedback from the first-run walkthrough (pending).
- A faint lighter square shows behind the pet on the sill, in both styles (seen 2026-12-13).
  Probably the pet window's backing; not looked into yet.
