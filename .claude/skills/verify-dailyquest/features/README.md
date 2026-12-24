# DailyQuest verification map (iOS)

The maintained source for verifying DailyQuest's user-facing iOS behavior. Read this first, then use the matching feature file as the recipe.

## Baseline preconditions

- `scripts/dq launch` succeeded and `scripts/dq doctor` exits 0.
- A fresh simulator: `DebugSeed`'s demo task `Meditate` (daily, untimed) is completed today, streak 18, so `Today's progress = All 1 marked`.

## Driving conventions

- Start every recipe from the baseline unless its preconditions say otherwise.
- Use labels copied exactly from `scripts/dq tree`. Row labels have the form `<Title>[, at <time>], completed|not completed`.
- Restore the seeded state after a mutation, or start a new run.

## Proof and skip reporting

- Proof = `scripts/dq value` output before and after the action, plus a screenshot of each, plus `run.mp4`. A row changing on screen only proves that it rendered.
- A mutation also needs proof after `scripts/dq relaunch`.
- Record the feature ID and entry point with every artifact.
- Report an unreachable entry point with the command you tried and the unmet precondition. Never report it as verified through another path.

## Features

- [Check off a task](today-check-off.md): mark and unmark a due task on Today, and persistence across relaunch.
- [Add a task](add-task.md): create a task from Today's `Add task` button, title validation, Schedule chips and stepper (every N days / weeks), cancel.
- [Onboarding](onboarding.md): first launch, pick starter tasks, the reminder step, landing on Today.
- [Reminders](reminders.md): a task's pending Reminders, daily and weekday, read with `dq pending`, across relaunch and background.
