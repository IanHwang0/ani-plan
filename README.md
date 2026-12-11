# StreakWidget

A small macOS checklist that hides at the right edge of your screen, slides in when you touch that edge,
and counts your streak.
A day counts toward the streak only if **every** daily item is checked.

Your list lives in a plain Markdown file (`GOALS.md`). Check an item in the widget and the file updates.
Edit the file in any editor and the widget updates within about 2 seconds.

## Why another habit app?

- **One flick away, or always on screen.** Push the pointer against the right edge of the screen and the panel
  slides in. Move the pointer off it and it slides away. Press the pin to keep it open. It floats above normal
  windows on every Space, and clicking it doesn't steal focus from the app you're working in.
- **No menu bar icon to lose.** Menu bar apps can disappear behind the notch on a MacBook. This one lives at the
  screen edge instead.
- **Your data is a Markdown file.** No account and no database. `GOALS.md` works with git, Obsidian, VS Code
  or an AI agent that reads your goals.

## Requirements

- macOS 14 or later
- Swift 6 toolchain. The Command Line Tools are enough (`xcode-select --install`); Xcode isn't required.
- No third-party dependencies.

## Build and run

```sh
./scripts/bundle.sh            # builds build/StreakWidget.app
open build/StreakWidget.app
```

For a quick debug run without bundling:

```sh
swift run StreakWidget
```

### Using the panel

- **Open:** push the pointer against the right edge of the screen, near the top. The panel slides in.
- **Close:** move the pointer off the panel. It slides back out after about a third of a second.
- **Pin:** the pin button in the header keeps the panel open. Press it again to go back to hiding.
  The choice is remembered.
- While you type a new item, the panel stays open.
- **Last 7 days:** a row of dots under the header. Green = all done, red = missed, outline = no record,
  ring = today. Hover a dot for its date. **Click yesterday's dot** to flip it between done and missed,
  for a day you finished but didn't check off before the reset. Only yesterday can be changed.
- **Deadline warning:** while items are open, the panel shows how long until the day resets. Within 4 hours
  the border turns orange, within 1 hour red. It's gone once everything is checked.
- **This week:** checkboxes under a `## 이번 주` (or `## This week`) heading in GOALS.md show in a
  collapsible section below the daily items. Clicking one ticks it in the file. They don't count toward
  the streak and are never unchecked automatically; clear them yourself when the week turns over.
- **Month history:** the calendar button opens a month view (green = all done, red = missed, ring = today)
  with the month's completion rate. Use the arrows for earlier months. **Export CSV…** saves every recorded
  day as `date,status` (done or missed). `--show-history` opens this window at launch.
- **Evening reminder:** at 20:00, if items are still open, a notification lists them (once a day). Allow
  notifications for StreakWidget the first time. Change the time with `"reminder": "21:30"` in config.json,
  or turn it off with `"reminder": "off"`.
- The backdrop is see-through glass (Liquid Glass on macOS 26, a translucent blur on older versions).

To start it at login, add `build/StreakWidget.app` under System Settings → General → Login Items.

## GOALS.md format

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

You set your own items. Edit the block in any editor, or in the widget use **+** to add an item and
right-click → **Remove item** to delete one. The 📄 button opens the file.

## How the day and the streak work

- **Reset time.** A new day starts at 04:00 by default, so a late night still counts toward the day before.
  At the reset the widget records whether yesterday was complete, unchecks every item and moves `date=` to today.
- **Streak.** This is the number of consecutive complete days. An unfinished *today* doesn't break it;
  today is added once its last item is checked. A day the widget never saw (for example, the laptop was off)
  counts as missed.
- **Best.** This is the longest run ever. It never goes down, and it keeps a higher `best:` you typed by hand.

## Configuration

On first launch the widget creates `~/Library/Application Support/StreakWidget/config.json`:

```json
{
  "goalsPath" : "/Users/you/Dev/GOALS.md",
  "resetHour" : 4,
  "resetMinute" : 0
}
```

Edit it and restart the widget. Day results are kept in `history.json` in the same folder.

Command-line overrides are handy for trying it on a copy:

```sh
open build/StreakWidget.app --args --goals ~/tmp/GOALS.md --state-dir ~/tmp/streak-state
```

## Tests

```sh
./scripts/test.sh
```

This runs the Swift Testing suite with only the Command Line Tools. The script adds the framework paths that
CLT doesn't put on the default search path; with Xcode installed, `swift test` also works.
The suites cover reset time, check-off, streak rules, day rollover and two-way sync with a real file on disk.

## Layout

- `Sources/StreakCore`: pure logic (parsing, day clock, streak, sync, storage). Fully tested.
- `Sources/StreakWidget`: AppKit `NSPanel` + SwiftUI view.
- `Tests/StreakCoreTests`: Swift Testing suites.

## License

MIT
