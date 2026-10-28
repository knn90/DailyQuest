# Add a task

From Today, the `Add task` button opens the `New Task` sheet. A task needs a title; saving adds it to Today as not completed, and it survives relaunch. Cancel discards the draft.

## Sub-features

- `add-save` a titled task appears on Today and in the progress count
- `add-validate` with an empty title, Save keeps the sheet open and shows `Give the task a title.`
- `add-cancel` Cancel closes the sheet and adds nothing
- `add-persist` the new task survives relaunch
- `add-schedule` / `add-reminder` the `Every day` and `Remind me` switches. *Not mapped yet: tapping the switch's label does not toggle it (see Gotchas).*

## How to get to it (user POV)

- Open the app → Today → the round `+` button at the top right (`Add task`).

## Driving it with dq

Preconditions: baseline.

- **Open** (add-save, add-validate, add-cancel). Run `scripts/dq tap "Add task"`. The tree shows `StaticText | New Task`, `TextField |  |  | placeholder: Title` and `placeholder: Description`.
- **Validate** (add-validate). Run `scripts/dq tap Save` with the title empty. The sheet stays: `New Task` and `Give the task a title.` are still in the tree.
- **Save** (add-save). Run `scripts/dq type Title "Drink water"`, then `scripts/dq tap Save`. Today shows `Drink water, not completed`; `scripts/dq value "Today's progress"` → `Today's progress = 1 of 2 marked`.
- **Persist** (add-persist). Run `scripts/dq relaunch`. `scripts/dq value "Drink water"` → `Drink water, not completed`.
- **Cancel** (add-cancel). Open the sheet again, `scripts/dq type Title "Discard me"`, `scripts/dq tap Cancel`. Today has no `Discard me` row and progress is unchanged.
- **Proof** (all). `scripts/dq record start` before opening the sheet. `scripts/dq shot sheet-empty|after-save|after-relaunch`. `scripts/dq record stop`.

## Gotchas

- A new task is listed **above** the seeded `Meditate` (verified 2026-10-26), not below it.
- `Give the task a title.` shows as soon as the sheet opens, not only after Save. Prove validation by the sheet staying open.
- A SwiftUI switch shows twice in the tree, `Switch | Every day | 1` and an unlabeled `Switch |  | 1`. `dq tap "Every day" Switch` taps the label and leaves the value at 1. Mapping these needs a Driver command that taps the switch itself.
- The keyboard stays up after typing; Save and Cancel are still tappable.
