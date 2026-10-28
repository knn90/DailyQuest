# Onboarding

On first launch the app shows a welcome step, then a picker of starter tasks (1–3), then a reminder step. Finishing lands on Today with the picked tasks, each with a default reminder time.

## Sub-features

- `onb-welcome` the welcome step: `Small tasks, done daily`, `Continue`
- `onb-pick` the starter picker: `Pick your first tasks`, 10 starters, `Selected` image on picked ones
- `onb-reminders` the reminder step: `A gentle nudge?`, `Allow reminders`, `Maybe later`
- `onb-finish` Today lists the picked tasks, timed, not completed
- `onb-persist` a relaunch opens on Today, not Onboarding
- `onb-back` `Back` on the picker and reminder steps. *Not mapped yet.*

## How to get to it (user POV)

- First launch of a fresh install. `dq` gets there with `scripts/dq launch --onboarding`.

## Driving it with dq

Preconditions: `scripts/dq launch --onboarding` (or `--no-build --onboarding`), `scripts/dq doctor` exits 0 with `on_today:false`.

- **Welcome** (onb-welcome). The tree shows `StaticText | Small tasks, done daily`. Run `scripts/dq tap Continue`.
- **Pick** (onb-pick). The tree shows `StaticText | Pick your first tasks`. Run `scripts/dq tap Read` and `scripts/dq tap Stretch`. Each picked starter gains an `Image | Selected` after its `StaticText`. Run `scripts/dq tap Continue`.
- **Reminders** (onb-reminders). The tree shows `StaticText | A gentle nudge?`. Run `scripts/dq tap "Maybe later"`.
- **Finish** (onb-finish). The system notification alert comes up over Today: `scripts/dq alert` → `alert: “DailyQuest” Would Like to Send You Notifications | Don’t Allow, Allow`. Run `scripts/dq alert-tap Allow`. Today lists `Stretch, at 6:00 PM, not completed` and `Read, at 9:00 PM, not completed`; `scripts/dq value "Today's progress"` → `Today's progress = 1 of 3 marked`.
- **Persist** (onb-persist). Run `scripts/dq relaunch`. The app opens on Today, not Onboarding, with the same progress.
- **Proof** (all). `scripts/dq record start` before the first tap. `scripts/dq shot welcome|picked|reminders|today`. `scripts/dq record stop`.

## Gotchas

- `DebugSeed` still inserts the baseline `Meditate` in Debug builds, so Today after Onboarding has the picked tasks plus `Meditate`, and progress counts it.
- The reminder times (`Stretch` 6:00 PM, `Read` 9:00 PM) are the starters' defaults (verified 2026-10-26).
- The alert comes up even after `Maybe later`: `MainTabView` runs `syncRemindersOnLaunch`, which requests authorization on every launch (verified 2026-10-26).
- `tree` reads Today underneath the notification alert, so a tree check alone passes with the alert up. Check `scripts/dq alert`.
- `Allow reminders` was not driven; it may raise the same system alert.
