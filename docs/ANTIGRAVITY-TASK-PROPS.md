# Task: pixel props the pet wears (holidays and weather)

You own only these paths during this run: `Assets/Props/`, `scripts/props/`, `docs/props-preview.png`.
Do not touch any other file. Claude Code is editing Sources/ at the same time.

## What to make
Six transparent RGBA PNG props, drawn on the same art-pixel grid as the 48px pets in
`Assets/Sprites/<cat|dog|rabbit|redpanda>/*.png` (each sheet is 48px-tall square frames side by side;
the app draws one art pixel as 1.5pt).

| File | Use | Size guide (art px) |
|---|---|---|
| `santa-hat.png` | Christmas Eve, Christmas | about 20x14, red with white trim and pompom, tip flopping to one side |
| `party-hat.png` | New Year's Eve, New Year's Day | about 12x14 cone, stripes, small pompom |
| `witch-hat.png` | Halloween | about 20x14, dark purple/black with a band |
| `heart.png` | Valentine's Day | about 9x8, floats above the head |
| `umbrella.png` | rain | about 30x22: canopy with ribs plus a short handle, held above the head |
| `knit-hat.png` | snow | about 18x12 beanie with a pompom and ribbed band |

Measure the head width on `idle.png` frame 0 of each pet first and size hats so they fit all four
(a hat that is too wide looks wrong on the rabbit). Copy the pets' outline style: a 1px dark outline,
2-3 shades per colour, no anti-aliasing, no semi-transparent pixels.

## Anchor rule (the app uses this, so it must be exact)
The app finds the head top in each frame: the topmost row with an opaque pixel, and the middle of the
opaque run in that row. It puts the prop's bottom-centre there, then moves the prop down by `overlap`
art pixels. Write `Assets/Props/props.json`:

```json
{ "santa-hat": {"overlap": 3}, "party-hat": {"overlap": 2}, "witch-hat": {"overlap": 3},
  "heart": {"overlap": -3}, "umbrella": {"overlap": -2}, "knit-hat": {"overlap": 3} }
```

Tune the numbers so the hats sit on the head (overlapping the top rows, ears may poke through or be
covered, both fine) and the heart and umbrella float just above it.

## How
Write a generator in `scripts/props/gen.js` (Node, no npm packages; reuse the PNG writing approach in
`scripts/codixel48/gen.js`). Each prop is a character grid in the script so it can be edited later.
The same script writes `docs/props-preview.png`: for each of the 4 pets, `idle.png` frame 0 with each
prop placed by the anchor rule, scaled 4x with nearest-neighbour, in a grid (rows = pets, columns = props),
on a light background.

## Done when
- `node scripts/props/gen.js` exits 0 and writes the 6 PNGs, `props.json` and the preview.
- `file Assets/Props/*.png` shows RGBA PNGs of the sizes you chose.
- You looked at `docs/props-preview.png` and every prop sits right on all four pets.
- `git status --short` shows changes only in the three owned paths.
Report the sizes, the overlap values and anything that did not fit.
