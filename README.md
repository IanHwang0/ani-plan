# ani-plan

A tiny cat, dog, red panda or rabbit lives on the edge of your screen. It can only go to sleep when you finish today's checklist.

Most desktop pets are just decoration, and most habit pets live on your phone. `ani-plan` puts a pet that reacts to your to-do list right on the edge of your Mac screen.

<p align="center"><img src="docs/media/demo.gif" width="320" alt="The open planner with today's list and a pixel cat on its sill, walking, sitting and stretching"> <img src="docs/media/cheer.gif" width="320" alt="Checking off the last two items: the cat jumps and says 2 of 3, then the streak goes from 4 to 5, the cat says Day 5 and lies down to rest"></p>

`ani-plan` (animal plan) is a macOS checklist widget backed by a plain Markdown file (`GOALS.md`).
A day counts toward your streak only if **every** daily item is checked. Check an item in the widget and `GOALS.md` updates; edit `GOALS.md` in any editor and the widget updates within about 2 seconds.

## How the pet behaves

- **Peeks from the right edge:** When the planner is hidden, your pet peeks in from the right edge of the screen. Click the pet (or push the pointer against the edge) to open the planner.
- **Lives inside the open planner:** While the planner is open, the pet picks something at random: walking along the bottom edge, hanging from the top edge, grooming a paw, stretching, or just sitting. Clicks pass through it to the planner.
- **Cheers when you check something off:** Check an item (in the widget or in `GOALS.md`) and the pet jumps with a heart. Check the last one and it gets a bigger burst of hearts and sparkles before it settles down to rest. If the planner is closed, it pops out of the screen edge to jump.
- **Gets drowsy before the deadline:** In the last hour before the daily reset, if items are still unchecked, the pet gets drowsy with floating `zZz` and nods off.
- **Rests when you finish:** Once every daily item is checked, the pet walks to the middle and rests its chin on the planner's bottom edge, eyes closed, until the next daily reset. With the planner closed it sleeps at the screen edge.

### Choosing your pet

On first launch, a welcome window explains where your list lives and asks you to pick a cat, a dog, a red panda, a rabbit, or a photo of your own pet, and how it is drawn: **Pixel** (48px pixel art) or **Soft** (smooth pastel). You can switch the pet anytime using the gear button in the panel footer, or by right-clicking the pet. **Appearance…** in the same gear menu opens a window with a live preview of the planner, where you pick the **Art style** and the planner's **Background**: paper, plain, mint or glass, or one made for each animal: **Sunny window** (cat), **Picnic** (dog), **Bamboo** (red panda) and **Meadow** (rabbit), each with a small scene on the sill where the pet walks. Changes apply right away.

**Your own pet:** choose **Use a photo of my pet…** from the same menu and pick a photo. ani-plan finds your pet in the photo with Apple's Vision framework, on your Mac (macOS 14 or later), reads its fur colours and pattern (solid, two-colour, tabby or patches), and repaints the pixel cat or dog to match. A photo can't show ear shape or fur length reliably, so set those yourself in the same menu once the photo pet is on: **Ears** (standing up, folded like a Scottish Fold, or floppy) and **Fur** (short, or long and fluffy). It walks, jumps and naps like the built-in pet. The photo is never uploaded or kept. ani-plan asks for a name and saves your pet (its colours, ears and fur, plus a small cut-out for the menu) in `pets.json` and a `pets/` folder in the app's state folder, so it comes back after a restart. You can keep several pets: each appears in the same menu to pick again, with **Rename…** and **Remove…** under the one shown, and **Add another pet from a photo…** below them. Photos where the pet stands clear of the background work best. If you have [Claude Code](https://claude.com/claude-code) installed, you can tick **Also ask Claude to check the coat pattern** in the photo picker: a cut-out of your pet, at most 256 pixels across, is sent to Anthropic with your own Claude Code login, and Claude names the species, pattern, ear shape and fur length (the colours still come from your Mac). It is off unless you tick it.

## Why another habit app?

- **One click away, or always on screen.** Click the peeking pet (or push the pointer against the right edge) and the panel slides in. Move the pointer off it and it slides away, or press the pin button to keep it open. It floats above normal windows on every Space, and clicking it doesn't steal focus from the app you're working in.
- **No menu bar icon to lose.** Menu bar apps can disappear behind the notch on a MacBook. This one lives at the screen edge instead.
- **Your data is a Markdown file.** No account and no database. `GOALS.md` works with git, Obsidian, VS Code, or an AI agent that reads your goals.
- **Nothing leaves your Mac.** ani-plan makes no network requests of its own: no account, no analytics, no update checks. Your pet photo is read on your Mac and never kept; only your saved pets' colours and small cut-outs are. The only exception is the opt-in Claude check above, which sends a small cut-out through your Claude Code. It's a few Swift files you can read and build yourself.
- **Missing a day isn't the end.** Every 7 finished days save a rest day. Miss a day and the rest day is used up instead of your streak.

## Install

1. Download `AniPlan-<version>.zip` from [Releases](https://github.com/IanHwang0/ani-plan/releases) and unzip it.
2. Move `AniPlan.app` to Applications.
3. The app isn't notarized by Apple, so macOS blocks the first launch. Depending on your macOS version you may see a warning, or the app may just quit without a word. Either way, open System Settings -> Privacy & Security, scroll down to Security, click **Open Anyway** next to "AniPlan was blocked", and confirm with your password or Touch ID. (Or run `xattr -dr com.apple.quarantine /Applications/AniPlan.app`.)

It runs from the menu bar (no Dock icon) and has no network access. To build it yourself instead, see below.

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

For a quick debug run without bundling:

```sh
swift run AniPlan
```

To start it at login, add `build/AniPlan.app` under System Settings -> General -> Login Items.

### Using the panel

- **Open:** click the peeking pet at the right edge of the screen, or push the pointer against the edge near the top. The panel slides in.
- **Close:** move the pointer off the panel. It slides back out after about a third of a second.
- **Pin:** the pin button in the header keeps the panel open. Press it again to go back to hiding. The choice is remembered.
- While you type a new item, the panel stays open.
- **Last 7 days:** a row of dots under the header. Green = all done, red = missed, outline = no record, ring = today. Hover a dot for its date. **Click yesterday's dot** to flip it between done and missed, for a day you finished but didn't check off before the reset. Only yesterday can be changed.
- **Deadline warning:** while items are open, the panel shows how long until the day resets. Within 4 hours the border turns orange; within 1 hour it turns red and your pet becomes drowsy (`zZz`). Both clear once everything is checked.
- **This week:** checkboxes under a `## 이번 주` (or `## This week`) heading in `GOALS.md` show in a collapsible section below the daily items. Clicking one ticks it in the file. They don't count toward the streak and are never unchecked automatically; clear them yourself when the week turns over.
- **Month history:** the calendar button opens a month view (green = all done, red = missed, ring = today) with the month's completion rate. Use the arrows for earlier months. **Export CSV...** saves every recorded day as `date,status` (done or missed). `--show-history` opens this window at launch.
- **Evening reminder:** at 20:00, if items are still open, a notification lists them (once a day). Allow notifications on first prompt. Change the time with `"reminder": "21:30"` in `config.json`, or turn it off with `"reminder": "off"`.
- **Pet settings:** use the gear button in the footer (or right-click the pet) to switch between cat, dog, or a photo of your own pet.
- The backdrop is see-through glass (Liquid Glass on macOS 26, a translucent blur on older versions).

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
  | `hang.png` | 4 | Front paws hooked over the planner's top edge, body dangling; the top rows sit above the edge |
  | `pounce.png` | 6 | Crouch, wiggle and spring forward |
  | `roll.png` | 6 | Flopping onto its back and rolling |
  | `cheer.png` | 4 | A short happy jump after an item is checked off |
  | `done.png` | 2 | Only the head and front paws, resting on the bottom rows |

  Other frame counts work too: the app plays however many frames the strip has.

If a sprite file is missing, the app uses `idle.png` in its place (or an emoji if that is missing too), so you can add sheets one at a time. Each built-in strip also has a `<action>.txt` copy in palette letters; the photo pet repaints those, so a custom PNG without its `.txt` changes the built-in pet but not a photo pet. The **Soft** style reads 144x144 px frames from `Assets/SpritesSoft/<animal>/` the same way.

The built-in pixel set is drawn by `scripts/codixel48/gen.js` (`node scripts/codixel48/gen.js Assets/Sprites`), which needs the codixel drawing skill installed in `~/.claude/skills`.

## GOALS.md format

On first launch the widget creates `~/Documents/ani-plan/GOALS.md` with three example items; change them to your own. To keep the list in another Markdown file (an Obsidian note, for example), use the gear button -> **Choose list file…**. If that file has no daily block yet, the widget offers to add one at the end. **Show list file in Finder** in the same menu shows where the file is.

The widget reads and writes only three things in the file. Everything else stays exactly as you wrote it.

```markdown
<!-- daily:start date=2026-12-11 -->
- [ ] Core workout 5 min
- [x] One commit
- [ ] Speech practice 15 min
<!-- daily:end -->

## Streak
current: 3 · best: 7
```

1. The checkbox lines between `daily:start` and `daily:end` are your daily items.
2. `date=` is the day those checks belong to. The widget sets it.
3. The `current: N · best: M` line, if present, is kept up to date.

You set your own items. Edit the block in any editor, or in the widget use **+** to add an item and right-click -> **Remove item** to delete one. The document button in the header opens `GOALS.md`.

## How the day and the streak work

- **Reset time.** A new day starts at 04:00 by default, so a late night still counts toward the day before. At the reset the widget records whether yesterday was complete, unchecks every item, and moves `date=` to today.
- **Streak.** This is the number of consecutive complete days. An unfinished *today* doesn't break it; today is added once its last item is checked. A day the widget never saw (for example, the laptop was off) counts as missed.
- **Rest days.** Every 7 complete days save one rest day (you can hold one at a time; it shows as 🛌1 under the streak count). A missed day uses it instead of breaking the streak. The missed day itself doesn't add to the count and still shows as missed in the history.
- **Best.** This is the longest run ever. It never goes down, and it keeps a higher `best:` you typed by hand.

## Configuration

To preserve existing streaks and settings across the rename, the app keeps the existing storage directory (`~/Library/Application Support/StreakWidget/config.json`):

```json
{
  "goalsPath" : "/Users/you/Documents/ani-plan/GOALS.md",
  "resetHour" : 4,
  "resetMinute" : 0
}
```

Edit it and restart the app, or change the list file from the gear menu. Day results are kept in `history.json` in the same folder.

Command-line overrides are handy for trying it on a copy:

```sh
open build/AniPlan.app --args --goals ~/tmp/GOALS.md --state-dir ~/tmp/aniplan-state
```

## Tests

```sh
./scripts/test.sh
```

This runs the Swift Testing suite with only the Command Line Tools. The script adds the framework paths that CLT doesn't put on the default search path; with Xcode installed, `swift test` also works.
The suites cover reset time, check-off, streak rules, day rollover, pet state logic, and two-way sync with a real file on disk.

## Layout

- `Assets/Sprites/`: 48x48 pixel-art sprite strips (and their palette-letter `.txt` copies) for the cat, dog, red panda and rabbit.
- `Assets/SpritesSoft/`: 144x144 sprite strips for the Soft style.
- `scripts/codixel48/gen.js`: draws the built-in pixel sprites.
- `scripts/make-placeholder-sprites.swift`: the old 32x32 placeholder generator, kept for reference. Running it overwrites `Assets/Sprites/` with the old set.
- `scripts/bundle.sh`: builds `build/AniPlan.app`.
- `Sources/`: core logic (parsing, day clock, streak, sync, storage, pet state) and AppKit `NSPanel` + SwiftUI views.
- `Tests/`: Swift Testing suites.

## License

MIT
