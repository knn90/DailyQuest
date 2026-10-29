# DailyQuest on Android: the Material 3 translation

The root `DESIGN.md` is the brand authority: palette values, type roles, named rules, voice. This file holds only how that design reads in Material 3. Where it is silent, the root rule applies with pt read as dp.

The brand carries over unchanged; structure and controls are Material 3. Each place Android departs from the root file or from Material convention is marked **Deviation**.

## Colour

- Fixed brand palette, in the app and the Widget. No Material You dynamic colour: a wallpaper palette removes green and orange, so the Two-Signal Rule could not hold.
- One Material 3 `ColorScheme` built from the brand tokens, so stock components pick up the brand without per-call overrides:

| Role | Token |
|---|---|
| `primary` / `onPrimary` | Marker Orange / Warm Paper |
| `primaryContainer` / `onPrimaryContainer` | Marker Orange / Warm Paper |
| `secondary`, `tertiary` | Ink Slate |
| `secondaryContainer`, `tertiaryContainer` | Ledger Green at 40% over paper |
| `onSecondaryContainer`, `onTertiaryContainer` | Ink Slate |
| `background`, `surface`, `surfaceContainerLowest` | Warm Paper |
| `onBackground`, `onSurface` | Ink Slate |
| `onSurfaceVariant`, `outline` | Graphite |
| `outlineVariant` | Graphite at 20% over paper |
| `surfaceContainerLow` … `Highest` | Graphite at 5 / 8 / 11 / 14% over paper (system surfaces only: sheets, menus, dialogs) |
| `error` | Correction Red (validation errors, and Delete) |

- Light and dark pairs as in the root `DESIGN.md`; both first-class.
- No role carries Ledger Green at full strength, so no stock component can show it. The app applies it by hand: at 40% as a container, at 50% behind the nudge banner, and in the check control and day progress marks.
- Orange means *do*. Stock controls that would take `primary` without being the next action are set to Ink Slate where each is used, through the component's `…Defaults` colours: text buttons, switches, text-field focus and cursor, time picker selection.
- Delete takes the error colour, as Material marks a destructive action: the Task screen's "Delete task" button and the confirmation dialog's "Delete". Every other text button beside them, Archive and Cancel, takes Ink Slate.

## Type

- **Nunito**, bundled, in the app: the rounded stand-in for SF Rounded.
- The Widget uses the system font; Glance cannot load custom fonts. **Deviation**: an accepted exception to the One-Family Rule.
- The Material 3 type scale with the family swapped; sizes in `sp` so the system font scale applies.

| Root role | Material 3 style |
|---|---|
| Large Title | `headlineLarge` / the large top bar title |
| Title | `headlineMedium` |
| Headline | `titleMedium` |
| Body | `bodyLarge` |
| Body Emphasized | `titleMedium` |
| Caption | `bodySmall` |
| Footnote | `labelMedium` |

## Shape, spacing, depth

- Units translate pt → dp one to one; the 4 pt grid is a 4 dp grid.
- 12 dp cards, 3 dp Heatmap cells, capsules for badges, chips and the primary button.
- Flat: no elevation on app-drawn surfaces. Rows and cards sit on the page colour with a 1 dp Graphite 20% outline.
- A dashed 40% outline means not scheduled today.
- System elevation (sheets, menus, dialogs, the floating button) is the platform's and is kept.
- Minimum touch target 48 dp (44 pt on iOS).

## Components

| Component | Android |
|---|---|
| Top bar | `LargeTopAppBar`, collapsing, "Today", paper container in both states |
| Add task | Extended floating action button, Marker Orange, "Add task". Replaces the iOS toolbar `+`. **Deviation**, taken because it is the expected Android affordance |
| Nudge banner | As iOS: a 12 dp card on Ledger Green 50%, feedback icon + the nudge copy in Ink Slate, above the day progress |
| Task row | Custom outlined row, two tap regions as on iOS: left toggles the Completion, right opens the Task |
| Check control | Round: outlined circle in Ink Slate, filled check circle in Ledger Green when done. Not the square Material `Checkbox` |
| Day progress | Segmented bar, one capsule per Due task, Ledger Green when marked |
| Streak badge | Capsule, flame + count, Ledger Green 40%; muted Graphite 15% |
| Not scheduled today | Collapsible section, dashed rows, Graphite text, no check control |
| Stat tiles | As iOS: three equal 12 dp cards on Ledger Green 40% |
| Heatmap | 16 dp cells, 3 dp gutter and corner; Marker Orange done, Graphite 25% missed, Graphite 8% unscheduled. Weeks start on the device locale's first day |
| Completion feedback | Haptic on marking a Task |

## Today row actions

- Long-press on a Due row opens a menu anchored to the row with Archive and Delete. Off-schedule rows have no menu. No swipe actions.
- Off-schedule rows have no check control: a tap anywhere on one opens the Task.
- Archive is silent: no snackbar, no undo.
- Delete asks in a Material alert dialog, with the iOS title and message word for word: "Delete this task?" / "This permanently removes the task and its history. This can't be undone." Buttons "Cancel" / "Delete", Delete in the error colour. The same dialog, in `core`, serves the row and the Task screen.

## Task screen

- A full-screen page over Today, for create and edit: close (X), "New Task" / "Edit Task" (the iOS titles), "Save". Not a bottom sheet. Close and system back discard unsaved edits silently.
- One scrolling page in iOS section order: stat tiles, Heatmap, Task (title, description), Schedule, Reminder, Archive, Delete. Stat tiles, Heatmap, Archive and Delete only when editing.
- Small section labels, outlined text fields, switch rows. The form sections are not carded.
- Validation errors are the field's supporting text, in the iOS wording. Save is disabled while the draft is invalid, as on iOS.
- Weekday picker: seven round toggle buttons, single letters, 48 dp targets, Marker Orange fill when on. Sunday first, always, as on iOS.
- Cue time: a row showing the time; a tap opens the Material time picker dialog (dial plus keyboard entry). 12 or 24 hour follows the device.
- Archive and Delete are two buttons at the bottom of the form, Delete in the error colour. No overflow menu. Archive closes the page silently; Delete asks first.

## Onboarding

- One screen with its steps inside. No on-screen "Back": system back moves to the previous step.
- Step 2 has "Continue" only. The permission step has "Allow reminders" / "Maybe later", and a bell icon; it exists on Android 13 and later only.
- The primary action is a filled Marker Orange button, the secondary an Ink Slate text button.
- Starter rows as iOS: outlined, a 2 dp Marker Orange border when picked, 40% opacity once three are picked.

## Widget

- Warm Paper background.
- One resizable Widget, 4x2 by default, laid out by size:

| Size (cells) | Content |
|---|---|
| 2x1 | App streak number + remaining count, on one line |
| 2x2 | Streak badge + remaining count |
| 4x2 and taller | Streak badge + remaining count + every Due task, scrolling. No "+N more" |

- A row's check control toggles the Completion; a tap anywhere else opens Today.
- Copy word for word from iOS: "No tasks today", "All done today", "N left", "day streak". Picker name "DailyQuest", description "Today's tasks and your current streak."
- Home screen only; no lock-screen placement. No next-up Task line: iOS shows it only on its lock-screen family, which is not ported.
- Picker preview: generated from the real layout with sample data on Android 15 and later, a static emulator screenshot below.

## Icons

Material Symbols everywhere.
