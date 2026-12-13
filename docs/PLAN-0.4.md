# ani-plan 0.4 plan (decided 2026-12-14 interview)

Higher goal: ani-plan is the first app on the apps site (12/18) and the first Instagram material (12/20).
Visible moments (holiday title + Santa hat, pixel rain/snow, speak-to-add) become short videos.
Order: build everything now, continuously. Ship holiday pieces before 12/24.

## Decisions

### 1. List and input
- Remove "Choose list file…", "Show list file in Finder" and the header "open file" button.
- Storage stays Markdown. New installs keep it out of sight in
  `~/Library/Application Support/StreakWidget/plan.md`. Existing configs keep their path
  (a custom path stays where it is, so agents can still write to it).
- Hidden advanced option: "Sync with a Markdown file…" in the Appearance window's Advanced part.
- One list: routines first with a small repeat mark, then one-off items.
- Routines may be limited to weekdays (`<!-- days: mon wed fri -->` at the end of the line).
  A day with routines but none due counts as done (rest day).
- One-off items carry a date and can be added for any date (default today).
  Unfinished ones roll to the next day and show "since Dec 13".
- Streak: a day counts when every routine due that day is done. One-offs never affect it.
- Voice: mic button next to the add field. Speech fills the field, the user confirms.
  On-device only, nothing recorded or kept. Language follows the Mac's language.

### 2. Holidays
- Global set only for now: New Year's Day, Valentine's Day, Halloween, Christmas Eve, Christmas, New Year's Eve.
- Header shows the holiday name instead of "Today"; the date line stays.
- The pet wears a small prop that day (Santa hat, party hat, heart, witch hat). Art: Antigravity.
- Engine is region-aware so US / lunar sets can be added later.

### 3. Big plans
- Header button opens a separate "Plans" window: This month and This year, plus Upcoming dated items.
- Each plan is a checkbox with sub-steps and a progress count.
- No link to daily items yet. "This week" stays in the panel.

### 4. Weather
- Real weather on from the first launch: the welcome tour asks for a city (typed, or "Use my location"
  with reduced accuracy).
- Data: MET Norway Locationforecast 2.0, no key, identifying User-Agent, cached, at most every 3 hours.
  Attribution "Weather data: MET Norway". Manual Off / Rain / Snow override stays in settings.
- Pixel rain/snow behind the list across the whole panel, Canvas + TimelineView at ~12 fps,
  paused when hidden, in Low Power Mode or with Reduce Motion.
- Pet prop: umbrella for rain, a knit hat for snow (sits on the same head anchor as holiday hats).
- README and site: replace "Nothing leaves your Mac" with an accurate privacy line.

## Hard limits
- $0: no paid API, no keys in code or repo. Voice on-device. Location rounded to ~1 km, sent only to
  the weather provider, never to us. No third-party code or data downloads without Ian's OK.

## Checks
- `./scripts/test.sh` (unit tests for holidays, dated items, weekdays, rollover, streak, weather mapping).
- Build the app bundle, screenshots of the panel, Plans window and effects.
- Ian uses it for a day before release; voice and permissions are checked by Ian (needs the mic).

## Kill rules
- Voice: fewer than 8 of 10 sentences right in English or Korean -> replace with a button that
  starts the Mac's own dictation.
- Weather effect: average CPU above 3% while the panel shows -> fewer drops or a still picture.

## Status (2026-12-14, end of build session)

Built: everything in sections 1-4. Not committed, not pushed, not released.

Deviations from the decisions above:
- Snow prop is a knit hat instead of a scarf, so every prop uses the one head anchor (no neck anchor).
- Props are hidden in the `hang` and `roll` poses (the head is not on top there).
- City lookup uses Apple's MKLocalSearch instead of a bundled GeoNames list (no third-party data).
- Coordinates are rounded to 2 decimals (about 1 km). Sleet counts as rain.
- Pixel props are drawn on the Soft art too.
- Existing users see the weather page of the welcome tour once, on its own.

Checks run:
- `./scripts/test.sh`: 167 tests in 31 suites pass. `swift build`: clean apart from the old ClaudeCoat warning.
- Screenshots of the panel (snow, rain), Plans window, weather page of the tour, Appearance > Weather,
  knit hat and Santa hat on the pet: placed as intended. The weather now stops at the sill.
- CPU, panel and pet only, 30 s average after warm-up: weather off 3.27 %, rain 3.37 %, snow 3.33 %.
  Panel hidden with snow: about 1-3 %. The effect adds about 0.1 point; the ~3 % is the pet's animation.
  Read as "the effect's own cost", the kill rule passes; read as "the whole app above 3 %", it fails
  even with weather off, so the rule should be restated as the effect's added cost.

Not checked yet (needs Ian):
- Voice input accuracy (kill rule: 8 of 10 sentences in English and Korean), mic and speech prompts.
- "Use my location" permission, a real MET Norway fetch, city search.
- MET Norway's terms for commercial use (free tier, attribution) before any paid version.
- Ad-hoc signing: every rebuild may ask for the mic and location permissions again.

Test copies: `BUNDLE_ID=io.github.streakwidget.dev ./scripts/bundle.sh`, so they don't quit the installed app.
