# Check off a task

Today lists the tasks due today. Tapping a task's row toggles it done or not done for today, updates the progress line, and the state survives an app relaunch.

## Sub-features

- `check-undo` un-marks a completed task
- `check-done` marks a not-completed task
- `check-persist` the toggled state survives relaunch
- `check-progress` the progress value follows the toggle (`All N marked` / `K of N marked`)

## How to get to it (user POV)

- Open the app → Today → tap the task row (the circle or the title).
- Tap a task's notification at its cue time. The app opens on Today. *Not mapped yet; needs a timed task and `simctl push`.*
- Home-screen widget. *Not mapped yet; check `ios/DailyQuestWidget/` before mapping it.*

## Driving it with dq

Preconditions: baseline.

- **Undo** (check-undo, check-progress). Run `scripts/dq tap "Meditate, completed"`. `scripts/dq value "Today's progress"` → `Today's progress = 0 of 1 marked`.
- **Persist** (check-persist). Run `scripts/dq relaunch`. `scripts/dq value "Meditate"` → `Meditate, not completed`, and progress is still `0 of 1 marked`.
- **Done** (check-done, check-progress). Run `scripts/dq tap "Meditate, not completed"`. Progress → `All 1 marked`, and `Edit Meditate, streak 18` is back.
- **Proof** (all). `scripts/dq record start` before the first tap. `scripts/dq shot before|after-tap|after-relaunch`. `scripts/dq record stop`.

## Gotchas

- The row also has a separate `Edit Meditate, streak 18` button. Tapping that opens the editor instead of toggling.
- A timed task's label includes `at <time>` as the `en_US` region shows it, e.g. `Read, at 9:00 PM, not completed`. Copy it from `dq tree`.
- Toggling changes the edit button's label: `Edit Meditate, streak 18` → `streak 17` after un-marking, back to 18 after re-marking (verified 2026-10-26). Re-read labels after each tap.
- "Today" is the simulator's date. Runs near midnight can roll over between the tap and the relaunch.
