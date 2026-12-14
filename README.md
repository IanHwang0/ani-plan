# ani-plan

A tiny cat, dog, red panda or rabbit lives on the edge of your screen. It can only go to sleep when you finish today's checklist.

Most desktop pets are just decoration, and most habit pets live on your phone. `ani-plan` puts a pet that reacts to your to-do list right on the edge of your Mac screen.

<p align="center"><img src="docs/media/demo.gif" width="320" alt="The open planner with today's list and a pixel cat on its sill, walking, sitting and stretching"> <img src="docs/media/cheer.gif" width="320" alt="Checking off the last two items: the cat jumps and says 2 of 3, then the streak goes from 4 to 5, the cat says Day 5 and lies down to rest"></p>

`ani-plan` (animal plan) is a macOS planner widget backed by a plain Markdown file.
Type or say what you need to do. Routines come back every day (or on the weekdays you pick), one-off items stay until they are done, and bigger plans for the month and the year have a window of their own.
A day counts toward your streak only if **every** routine due that day is checked.

## How the pet behaves

- **Peeks from the right edge:** When the planner is hidden, your pet peeks in from the right edge of the screen. Click the pet (or push the pointer against the edge) to open the planner.
- **Lives inside the open planner:** While the planner is open, the pet picks something at random: walking along the bottom edge, hanging from the top edge, grooming a paw, stretching, or just sitting. Clicks pass through it to the planner.
- **Cheers when you check something off:** Check an item (in the widget or in the list file) and the pet jumps with a heart. Check the last one and it gets a bigger burst of hearts and sparkles before it settles down to rest. If the planner is closed, it pops out of the screen edge to jump.
- **Gets drowsy before the deadline:** In the last hour before the daily reset, if items are still unchecked, the pet gets drowsy with floating `zZz` and nods off.
- **Rests when you finish:** Once every daily item is checked, the pet walks to the middle and rests its chin on the planner's bottom edge, eyes closed, until the next daily reset. With the planner closed it sleeps at the screen edge.
- **Dresses for the day:** a Santa hat on Christmas Eve and Christmas, a party hat on New Year's Eve and New Year's Day, a heart on Valentine's Day and a witch hat on Halloween. With live weather on, it wears a yellow raincoat when it rains and wears a knit hat in snow or below 5 °C.

### Choosing your pet

On first launch, a short welcome tour asks for your daily routines and whether to bring in the weather, and asks you to pick a cat, a dog, a red panda, a rabbit, or a photo of your own pet, and how it is drawn: **Pixel** (48px pixel art) or **Soft** (smooth pastel). You can switch the pet anytime using the gear button in the panel footer, or by right-clicking the pet. **Appearance…** in the same gear menu opens a window with a live preview of the planner, where you pick the **Art style** and the planner's **Background**: paper, plain, mint or glass, or one made for each animal: **Sunny window** (cat), **Picnic** (dog), **Bamboo** (red panda) and **Meadow** (rabbit), each with a small scene on the sill where the pet walks. Changes apply right away.

**Your own pet:** choose **Use a photo of my pet…** from the same menu and pick a photo. ani-plan finds your pet in the photo with Apple's Vision framework, on your Mac (macOS 14 or later), reads its fur colours and pattern (solid, two-colour, tabby or patches), and repaints the pixel cat or dog to match. A photo can't show ear shape or fur length reliably, so set those yourself in the same menu once the photo pet is on: **Ears** (standing up, folded like a Scottish Fold, or floppy) and **Fur** (short, or long and fluffy). It walks, jumps and naps like the built-in pet. The photo is never uploaded or kept. ani-plan asks for a name and saves your pet (its colours, ears and fur, plus a small cut-out for the menu) in `pets.json` and a `pets/` folder in the app's state folder, so it comes back after a restart. You can keep several pets: each appears in the same menu to pick again, with **Rename…** and **Remove…** under the one shown, and **Add another pet from a photo…** below them. Photos where the pet stands clear of the background work best. If you have [Claude Code](https://claude.com/claude-code) installed, you can tick **Also ask Claude to check the coat pattern** in the photo picker: a cut-out of your pet, at most 256 pixels across, is sent to Anthropic with your own Claude Code login, and Claude names the species, pattern, ear shape and fur length (the colours still come from your Mac). It is off unless you tick it.

## Why another habit app?

- **One click away, or always on screen.** Click the peeking pet (or push the pointer against the right edge) and the panel slides in. Move the pointer off it and it slides away, or press the pin button to keep it open. It floats above normal windows on every Space, and clicking it doesn't steal focus from the app you're working in.
- **No menu bar icon to lose.** Menu bar apps can disappear behind the notch on a MacBook. This one lives at the screen edge instead.
- **Your data is a Markdown file.** No account and no database. The list is kept with the app; to edit it with git, Obsidian, VS Code or an AI agent too, sync it with a file of your own (see [The list file](#the-list-file)).
- **Your list stays on your Mac.** No account, no analytics, no update checks. Your pet photo is read on your Mac and never kept; only your saved pets' colours and small cut-outs are. Two things go out, and only if you turn them on: **live weather** sends a rounded location (about 1 km) to [MET Norway](https://api.met.no)'s free forecast every few hours, and a city you type is looked up with Apple Maps; the **Claude check** above sends a small cut-out through your Claude Code. It's a few Swift files you can read and build yourself.
- **Missing a day isn't the end.** Every 7 finished days save a rest day. Miss a day and the rest day is used up instead of your streak.

## Install

1. Download `AniPlan-<version>.zip` from [Releases](https://github.com/IanHwang0/ani-plan/releases) and unzip it.
2. Move `AniPlan.app` to Applications.
3. The app isn't notarized by Apple, so macOS blocks the first launch. Depending on your macOS version you may see a warning, or the app may just quit without a word. Either way, open System Settings -> Privacy & Security, scroll down to Security, click **Open Anyway** next to "AniPlan was blocked", and confirm with your password or Touch ID. (Or run `xattr -dr com.apple.quarantine /Applications/AniPlan.app`.)

It has no Dock icon and lives at the edge of your screen. The first time it runs from Applications it adds itself to your login items, so it is there whenever your Mac starts; turn that off with **Open at Login** in the gear menu or in Appearance. It goes online only for live weather, if you turn it on. To build it yourself instead, see below.

## Requirements

- macOS 14 or later
- Swift 6 toolchain. The Command Line Tools are enough (`xcode-select --install`); Xcode isn't required.
- No third-party dependencies.

## Build and run

```sh
./scripts/bundle.sh            # builds build/AniPlan.app
open build/AniPlan.app
./scripts/release.sh           # also zips it as build/AniPlan-<version>.zip
```

A copy with the same bundle id quits the installed app when it starts (only one pet on screen) and shares its settings. To try a build next to your installed copy, give it its own id:

```sh
BUNDLE_ID=io.github.streakwidget.dev ./scripts/bundle.sh
```

For a quick debug run without bundling:

```sh
swift run AniPlan
```

A copy run from `build/` or Downloads never adds itself to the login items; tick **Open at Login** in the gear menu to add it, or run `build/AniPlan.app/Contents/MacOS/AniPlan --login-item on`.

### Using the panel

- **Open:** click the peeking pet at the right edge of the screen, or push the pointer against the edge near the top. The panel slides in.
- **Close:** move the pointer off the panel. It slides back out after about a third of a second.
- **Pin:** the pin button in the header keeps the panel open. Press it again to go back to hiding. The choice is remembered.
- **Add:** the **+** button opens a field; type the item and press Return. The menu next to the field sets when: **Today** or **On a date** for a one-off item, **Every day** or **Some days** (pick the weekdays) for a routine. While you type, the panel stays open.
- **Routines and one-off items:** routines come first, each with a ↻ mark, then today's one-off items. Only routines count toward the streak; a routine that isn't due today is hidden and doesn't hold the day back. A one-off item that isn't done moves to the next day and shows "since Dec 12". Right-click any item to remove it.
- **Holidays:** on the six days above, the header shows the holiday's name ("Christmas") instead of "Today"; the date line stays.
- **Last 7 days:** a row of dots under the header. Green = all done, red = missed, outline = no record, ring = today. Hover a dot for its date. **Click yesterday's dot** to flip it between done and missed, for a day you finished but didn't check off before the reset. Only yesterday can be changed.
- **Deadline warning:** while items are open, the panel shows how long until the day resets. Within 4 hours the border turns orange; within 1 hour it turns red and your pet becomes drowsy (`zZz`). Both clear once everything is checked.
- **This week:** checkboxes under a `## 이번 주` (or `## This week`) heading in the list file show in a collapsible section below the daily items. Clicking one ticks it in the file. They don't count toward the streak and are never unchecked automatically; clear them yourself when the week turns over.
- **Plans:** the list button in the footer opens the Plans window. **This month** and **This year** hold bigger plans, each with small steps and a progress count; **Upcoming** shows one-off items on later dates, and **Routines** lists every routine with its days. `--show-plans month|year|upcoming|routines` opens it at launch.
- **Weather:** Appearance -> **Weather**: **Live** follows the forecast where you are, anywhere in the world (type a city, or **Use my location** for a rough position), **Rain** and **Snow** always show it, **Off** shows none. Rain or snow falls behind the list and stops while the panel is hidden. The welcome tour asks once; nothing is fetched until you pick a place. Type a city in English ("Toronto", "Lagos", "Paris France"); a Korean name such as 서울 or 부산 is looked up in Korea. Forecasts are [MET Norway](https://api.met.no) data under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- **Month history:** the calendar button opens a month view (green = all done, red = missed, ring = today) with the month's completion rate. Use the arrows for earlier months. **Export CSV...** saves every recorded day as `date,status` (done or missed). `--show-history` opens this window at launch.
- **Evening reminder:** at 20:00, if items are still open, a notification lists them (once a day). Allow notifications on first prompt. Change the time with `"reminder": "21:30"` in `config.json`, or turn it off with `"reminder": "off"`.
- **Pet settings:** use the gear button in the footer (or right-click the pet) to switch between cat, dog, or a photo of your own pet.

## Make your own pet

You can replace the built-in sprites by dropping PNG sprite strips into `Assets/Sprites/<animal>/` (the **Pixel** style) and rebuilding with `./scripts/bundle.sh`. The animal folders are `cat`, `dog`, `redpanda` and `rabbit`:

```text
Assets/Sprites/cat/{peek,walk,idle,drowsy,sleep,hang,groom,stretch,done,cheer,turn,jump,run,pounce,roll}.png
```

Sprite format:

- **Frame size:** 48x48 px per frame, transparent background, crisp pixel art with no antialiasing. The app shows each frame at 72pt (1.5pt per art pixel) with nearest-neighbor scaling.
- **Layout:** one horizontal strip, frames left to right (`width = 48 * frameCount`, `height = 48`). The app reads the frame size from the strip's height, so frames must be square. Draw the pet facing left; the app mirrors it when it walks right. Feet sit on the bottom row for every action except `peek`, `hang` and `done`.
- **Actions and the frame counts of the built-in set:**

  | File | Frames | What it shows |
  |---|---|---|
  | `idle.png` | 2 | Sitting, facing the viewer; frame 2 is a small idle motion |
  | `walk.png` | 8 | Side view facing left, a walk cycle |
  | `turn.png` | 3 | Turning around before walking the other way |
  | `run.png` | 6 | A fast gallop (the zoomies after everything is done) |
  | `peek.png` | 2 | Peeking in from the right screen edge while the planner is hidden; only about the left 27 px show |
  | `drowsy.png` | 2 | Half-closed eyes, head nodding. Don't draw `zZz`; the app adds it |
  | `sleep.png` | 4 | Curled up, breathing |
  | `groom.png` | 4 | Sitting and licking a raised paw |
  | `stretch.png` | 4 | A long front stretch |
  | `jump.png` | 4 | Leaping up to the planner's top edge |
  | `hang.png` | 4 | Seen from behind: front paws hooked over the planner's top edge, body, hind legs and tail dangling; the top rows sit above the edge |
  | `pounce.png` | 6 | Crouch, wiggle and spring forward |
  | `roll.png` | 6 | Flopping onto its back and rolling |
  | `cheer.png` | 4 | A short happy jump after an item is checked off |
  | `done.png` | 2 | Only the head and front paws, resting on the bottom rows |

  Other frame counts work too: the app plays however many frames the strip has.

If a sprite file is missing, the app uses `idle.png` in its place (or an emoji if that is missing too), so you can add sheets one at a time. Each built-in strip also has a `<action>.txt` copy in palette letters; the photo pet repaints those, so a custom PNG without its `.txt` changes the built-in pet but not a photo pet. The **Soft** style reads 144x144 px frames from `Assets/SpritesSoft/<animal>/` the same way.

The built-in pixel set is drawn by `scripts/codixel48/gen.js` (`node scripts/codixel48/gen.js Assets/Sprites`), which needs the codixel drawing skill installed in `~/.claude/skills`.

## The list file

New installs keep the list as `plan.md` in the app's state folder (`~/Library/Application Support/StreakWidget/`), out of sight. Installs from before 0.4 keep `~/Documents/ani-plan/GOALS.md`, or the file they chose. To edit the list elsewhere too (an Obsidian note, a file in git), open Appearance -> **Advanced** -> **Sync with a Markdown file…**; edits in either place show up in both, within about 2 seconds. **Use the built-in list** stops syncing and leaves your file as it is.

The widget reads and writes only these parts of the file. Everything else stays exactly as you wrote it.

```markdown
<!-- daily:start date=2026-12-14 -->
- [x] Stretch 10 minutes
- [ ] Spanish flashcards <!-- days: mon wed fri -->
<!-- daily:end -->
<!-- dated:start -->
- [ ] 2026-12-14 Call the dentist
- [ ] 2026-12-14 Send the invoice <!-- since 2026-12-12 -->
- [ ] 2026-12-24 Wrap gifts
<!-- dated:end -->

## This week
- [ ] Finish the weather settings

## This month
- [ ] Ship ani-plan 0.4
  - [x] Weather effect
  - [ ] Try a city search abroad

## This year
- [ ] Read 24 books

## Streak
current: 3 · best: 7
```

1. The checkbox lines between `daily:start` and `daily:end` are your routines. `<!-- days: mon wed fri -->` at the end of a line limits it to those weekdays. `date=` is the day those checks belong to; the widget sets it.
2. The lines between `dated:start` and `dated:end` are one-off items, each with its date. `<!-- since … -->` marks one that moved forward from an earlier day.
3. `## This week`, `## This month` and `## This year` (or `## 이번 주`, `## 이번 달`, `## 올해`) hold checkboxes; under the month and year, indented checkboxes are a plan's steps.
4. The `current: N · best: M` line, if present, is kept up to date.

## How the day and the streak work

- **Reset time.** A new day starts at 04:00 by default, so a late night still counts toward the day before. At the reset the widget records whether yesterday was complete, unchecks every routine, moves `date=` to today, and moves unfinished one-off items to today.
- **Streak.** This is the number of consecutive complete days: days when every routine due that day was checked. A day with routines but none due (a weekday you left out) counts as complete. An unfinished *today* doesn't break it; today is added once its last item is checked. A day the widget never saw (for example, the laptop was off) counts as missed.
- **Rest days.** Every 7 complete days save one rest day (you can hold one at a time; it shows as 🛌1 under the streak count). A missed day uses it instead of breaking the streak. The missed day itself doesn't add to the count and still shows as missed in the history.
- **Best.** This is the longest run ever. It never goes down, and it keeps a higher `best:` you typed by hand.

## Configuration

To preserve existing streaks and settings across the rename, the app keeps the existing storage directory (`~/Library/Application Support/StreakWidget/config.json`):

```json
{
  "goalsPath" : "/Users/you/Library/Application Support/StreakWidget/plan.md",
  "resetHour" : 4,
  "resetMinute" : 0
}
```

Edit it and restart the app, or change the list file in Appearance -> Advanced. Day results are kept in `history.json` in the same folder, and the last forecast in `weather-cache.json`.

Command-line overrides are handy for trying it on a copy:

```sh
open build/AniPlan.app --args --goals ~/tmp/plan.md --state-dir ~/tmp/aniplan-state
```

| Flag | What it does |
|---|---|
| `--goals <file>` | Use this list file |
| `--state-dir <folder>` | Keep config, history and caches here |
| `--weather auto\|rain\|snow\|off` | Weather for this run only (not saved) |
| `--prop santa-hat\|party-hat\|witch-hat\|heart\|umbrella\|knit-hat` | The pet wears this, whatever the day or weather |
| `--pet-action hang\|groom\|stretch\|...` | The pet repeats this action, for checking its sprite |
| `--keep-open` | The panel stays open, without changing the pin |
| `--show-plans [month\|year\|upcoming\|routines]` | Open the Plans window |
| `--show-history`, `--show-appearance` | Open those windows |
| `--onboarding <0-4>` | Open the welcome tour at that page |
| `--pet-mood awake\|drowsy\|asleep`, `--pet-photo <file>` | Check the pet's looks |
| `--login-item on\|off\|status` | Add this copy to the login items, take it out, or show which; then quit |

Settings such as the pet, theme and weather place live in the app's user defaults (`io.github.streakwidget`), not in `--state-dir`; bundle a test copy with its own `BUNDLE_ID` to keep them apart.

## Tests

```sh
./scripts/test.sh
```

This runs the Swift Testing suite with only the Command Line Tools. The script adds the framework paths that CLT doesn't put on the default search path; with Xcode installed, `swift test` also works.
The suites cover reset time, check-off, streak rules (including weekday routines), day rollover and one-off items moving forward, plans and their steps, holidays, the weather mapping, cache and replies, how city names are searched, which copies turn on Open at Login, where props sit on each sprite, pet state logic, and two-way sync with a real file on disk.

## Layout

- `Assets/Sprites/`: 48x48 pixel-art sprite strips (and their palette-letter `.txt` copies) for the cat, dog, red panda and rabbit.
- `Assets/SpritesSoft/`: 144x144 sprite strips for the Soft style.
- `Assets/Props/`: the pet's pixel props (hats, heart, umbrella) and `props.json`, how far each sits into the head.
- `scripts/codixel48/gen.js`: draws the built-in pixel sprites. `scripts/props/gen.js` draws the props.
- `scripts/make-placeholder-sprites.swift`: the old 32x32 placeholder generator, kept for reference. Running it overwrites `Assets/Sprites/` with the old set.
- `scripts/bundle.sh`: builds `build/AniPlan.app`.
- `Sources/`: core logic (parsing, day clock, streak, sync, storage, pet state) and AppKit `NSPanel` + SwiftUI views.
- `Tests/`: Swift Testing suites.

## License

MIT
