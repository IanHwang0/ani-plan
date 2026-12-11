# Backgrounds and more animals (decided 2026-12-12)

## Animals (six)
- cat, dog (existing), fish, bird (budgie or parrot), red panda, rabbit.
- Fish: the whole planner becomes a tank. The fish swims behind the list (water, bubbles,
  seaweed, sand). Ticking an item drops a food pellet and the fish swims up to eat it.
  It does not peek from the screen edge.
- Bird: lives on the planner's top edge (hops, short flights).
- Red panda (replaces the turtle, 2026-12-12): on the bottom sill, like the cat; curls up
  to sleep with its striped tail.
- Rabbit: on the bottom sill, hops.

## Art style (user picks after choosing the animal)
- Two styles per animal: pixel (48px codixel, always kept) and soft (smooth, outline-free,
  white and pastel, pink inner ears, small blush). The onboarding asks for the style right
  after the animal; settings can switch it later.
- Soft-style reference: the user's sheet of white rabbits on pale mint (style only, not copied).
  Pale mint also becomes a background option.

## Backgrounds (like chat wallpapers)
- Applies to the planner's inner background only. Text colour adapts to stay readable.
- Options: blank (plain), glass, paper (current default), plus one or two per animal
  (for example aquarium, grass, window, night). Any background goes with any animal;
  a fish defaults to the aquarium.

## Build order (one session and commit each)
1. Background system: paper, plain, mint, glass in the gear menu. Done (b8bc555).
2. Fish + aquarium background.
3. Bird on the top edge.
4. Red panda on the sill.
5. Rabbit on the sill.
6. Soft art style for all six, with the style picker.

## Open
- Reference images: rabbit and red panda sheets were shown as screenshots (soft style,
  2026-12-12) but the temp files are gone; save them to docs/references/ (git-ignored).
  Fish and bird references not received yet.
- Feedback from the first-run walkthrough (pending).
