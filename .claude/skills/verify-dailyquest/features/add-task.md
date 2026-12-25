# Add a task

From Today, the `Add task` button opens the `New Task` sheet. A task needs a title; saving adds it to Today as not completed, and it survives relaunch. Cancel discards the draft.

## Sub-features

- `add-save` a titled task appears on Today and in the progress count
- `add-validate` with an empty title, Save keeps the sheet open and shows `Give the task a title.`
- `add-cancel` Cancel closes the sheet and adds nothing
- `add-persist` the new task survives relaunch
- `add-schedule` `Daily` and `Weekly` chips and a count stepper, `Daily` / `Every day` by default; count ≥2 shows `Starts` (today)
- `add-every-n-days` an every 3 days Task is due on Today from today and survives relaunch
- `add-every-n-weeks` an every 2 weeks Tue+Thu Task: `Weekly` seeds today's weekday; no weekday shows `Pick at least one day.` and Save does nothing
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
- **Schedule** (add-schedule). In the sheet the tree shows `Button | Daily`, `Button | Weekly`, `Stepper | Every day | 1` and its `Button | Every day, Increment` / `Every day, Decrement`. The stepper buttons' labels follow the count, so tap with the current label: `scripts/dq tap "Every day, Increment"`, then `scripts/dq tap "Every 2 days, Increment"`. `scripts/dq value "Every"` → `Every 3 days = ` and the tree adds `StaticText | Starts` and `Button | Date Picker | <today, e.g. Dec 24, 2026>`. Tapping a chip resets the count to 1.
- **Every N days** (add-every-n-days). `scripts/dq type Title "Water plants"`, step to `Every 3 days`, `scripts/dq tap Save`. `scripts/dq value "Water plants"` → `Water plants, not completed`. After `scripts/dq relaunch`, `scripts/dq tap "Edit Water plants"` → `scripts/dq value "Every"` → `Every 3 days`, `scripts/dq value "Date Picker"` → today.
- **Every N weeks** (add-every-n-weeks). `scripts/dq type Title "Clean fridge"`, `scripts/dq tap Weekly` (seeds today's weekday; `Starts` hidden at count 1). Tap today's weekday off: `scripts/dq value "Pick at least"` → `Pick at least one day.` and `scripts/dq tap Save` leaves `New Task` up. `scripts/dq tap "Every week, Increment"`, then tap `Tuesday` and `Thursday` (or whichever leaves exactly Tue+Thu), `scripts/dq tap Save`. Due today only if today is Tue or Thu; otherwise listed under `Not scheduled today`. Reopen via `Edit Clean fridge`: `Every 2 weeks`, `Starts` today.
- **Reminder** (add-reminder). In the sheet, `scripts/dq tap "Remind me" Switch`. Permission is not determined after `dq launch`, so `scripts/dq alert` → `alert: “DailyQuest” Would Like to Send You Notifications | Don’t Allow, Allow`; run `scripts/dq alert-tap Allow`. `scripts/dq value "Remind me"` → `Remind me = 1` and the tree shows `Button | Time Picker | 9:00 AM`.
- **Proof** (all). `scripts/dq record start` before opening the sheet. `scripts/dq shot sheet-empty|every-3-days|every-2-weeks|after-save|after-relaunch`. `scripts/dq record stop`.

## Gotchas

- A new task is listed **above** the seeded `Meditate` (verified 2026-10-28), not below it.
- `Give the task a title.` shows as soon as the sheet opens, not only after Save. Prove validation by the sheet staying open.
- A SwiftUI switch shows twice in the tree, `Switch | Remind me | 0` and an unlabeled `Switch |  | 0` inside it. `dq tap` with type `Switch` taps the inner one; tapping the row's label does not toggle it.
- The tree doesn't show which chip or weekday is selected; prove it with a screenshot, the stepper/`Starts` values, and the row on Today.
- Verified 2026-12-24 (Thursday), run `20261224-164642`: both Tasks due today, `Today's progress = 1 of 3 marked` before and after relaunch.
- Right after `launch` the first `scripts/dq tap "Add task"` can report `tapped` without opening the sheet (seen 2026-12-24); check `tree` for `New Task` and tap again.
- The keyboard stays up after typing; Save and Cancel are still tappable.
