# Add a task

From Today, the `Add task` button opens the `New Task` sheet. A task needs a title; saving adds it to Today as not completed, and it survives relaunch. Cancel discards the draft.

## Sub-features

- `add-save` a titled task appears on Today and in the progress count
- `add-validate` with an empty title, Save keeps the sheet open and shows `Give the task a title.`
- `add-cancel` Cancel closes the sheet and adds nothing
- `add-persist` the new task survives relaunch
- `add-schedule` the `Every day` switch, on by default
- `add-repeat` with `Every day` off, Week/Month/Year and a stepper set the repeat; every 1 week shows weekday circles, anything longer shows `Starts`
- `add-reminder` the `Remind me` switch, off by default; on shows `Time` at `9:00 AM`

## How to get to it (user POV)

- Open the app → Today → the round `+` button at the top right (`Add task`).

## Driving it with dq

Preconditions: baseline.

- **Open** (add-save, add-validate, add-cancel). Run `scripts/dq tap "Add task"`. The tree shows `StaticText | New Task`, `TextField |  |  | placeholder: Title` and `placeholder: Description`.
- **Validate** (add-validate). Run `scripts/dq tap Save` with the title empty. The sheet stays: `New Task` and `Give the task a title.` are still in the tree.
- **Save** (add-save). Run `scripts/dq type Title "Drink water"`, then `scripts/dq tap Save`. Today shows `Drink water, not completed`; `scripts/dq value "Today's progress"` → `Today's progress = 1 of 2 marked`.
- **Persist** (add-persist). Run `scripts/dq relaunch`. `scripts/dq value "Drink water"` → `Drink water, not completed`.
- **Cancel** (add-cancel). Open the sheet again, `scripts/dq type Title "Discard me"`, `scripts/dq tap Cancel`. Today has no `Discard me` row and progress is unchanged.
- **Schedule** (add-schedule). In the sheet, `scripts/dq tap "Every day" Switch`. `scripts/dq value "Every day"` → `Every day = 0`.
- **Repeat** (add-repeat). With `Every day` off, `scripts/dq tap "Every week, Increment"` twice → the tree shows `Stepper | Every 3 weeks | 3` and `Button | Date Picker | <today>`. `scripts/dq tap Month` keeps the count. To move the start day: `scripts/dq tap "Date Picker"`, tap a day by its full label (`Monday, November 9`), then `scripts/dq tap "dismiss popup"`. A future start puts the task under `Not scheduled today, 1 task`, whose row reads `Edit <title>, Every 6 months`.
- **Reminder** (add-reminder). In the sheet, `scripts/dq tap "Remind me" Switch`. Permission is not determined after `dq launch`, so `scripts/dq alert` → `alert: “DailyQuest” Would Like to Send You Notifications | Don’t Allow, Allow`; run `scripts/dq alert-tap Allow`. `scripts/dq value "Remind me"` → `Remind me = 1` and the tree shows `Button | Time Picker | 9:00 AM`.
- **Proof** (all). `scripts/dq record start` before opening the sheet. `scripts/dq shot sheet-empty|after-save|after-relaunch`. `scripts/dq record stop`.

## Gotchas

- A new task is listed **above** the seeded `Meditate` (verified 2026-10-28), not below it.
- `Give the task a title.` shows as soon as the sheet opens, not only after Save. Prove validation by the sheet staying open.
- A SwiftUI switch shows twice in the tree, `Switch | Every day | 1` and an unlabeled `Switch |  | 1` inside it. `dq tap` with type `Switch` taps the inner one; tapping the row's label does not toggle it.
- The keyboard stays up after typing; Save and Cancel are still tappable.
