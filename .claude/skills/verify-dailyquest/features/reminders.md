# Reminders

A task with `Remind me` on gets pending notification requests at its Cue time. Every Task is re-planned at once on save, delete, launch and return: repeating requests where one fits (`Daily` / `Every day` → one, `Weekly` / `Every week` → one per picked day), one-offs `reminder.<id>.once.<yyyy-MM-dd>` otherwise (e.g. every 3 days), at most 49 in total. iOS shows no surface for pending requests, so read them with `scripts/dq pending`.

## Sub-features

- `rem-daily` a `Daily` / `Every day` task with `Remind me` on has one repeating request `reminder.<id>.daily`
- `rem-weekday` a weekday task has one repeating request per picked day, `reminder.<id>.wd<N>` (`wd1` Sunday … `wd7` Saturday)
- `rem-next` each request's next fire date is the next Cue time on a day the task is due
- `rem-once` an every 3 days task gets one-offs `reminder.<id>.once.<yyyy-MM-dd>`, 3 days apart, filling the budget
- `rem-persist` the requests survive relaunch
- `rem-return` the requests survive a trip to the background and back
- `rem-budget` `pending` never exceeds 49; one-offs fill what repeating requests leave, soonest first
- `rem-replan` editing a Task (e.g. `Remind me` off) re-plans every Task

## How to get to it (user POV)

- Open the app → Today → `Add task` → turn on `Remind me` → Save.

## Driving it with dq

Preconditions: baseline. `scripts/dq pending` → `pending: 0`.

- **Daily** (rem-daily, rem-next). `scripts/dq tap "Add task"`, `scripts/dq type Title "Drink water"`, `scripts/dq tap "Remind me" Switch`, `scripts/dq alert-tap Allow`, `scripts/dq tap Save`. `scripts/dq pending` →
  ```
  pending: 1
  reminder.<id>.daily | Drink water | repeats: true | next: <today or tomorrow>T09:00:00<offset>
  ```
- **Weekday** (rem-weekday, rem-next). `scripts/dq tap "Add task"`, `scripts/dq type Title "Run"`, `scripts/dq tap "Remind me" Switch`, then `scripts/dq tap Weekly` (seeds today's weekday), then tap weekdays (e.g. `scripts/dq tap Monday`) until exactly Monday and Friday are selected, `scripts/dq tap Save`. `scripts/dq pending` adds `reminder.<id>.wd2 | Run | …` on the next Monday and `….wd6 | Run | …` on the next Friday, both at `T09:00:00`.
- **One-off** (rem-once, rem-budget). On a fresh baseline, `scripts/dq tap "Add task"`, `scripts/dq type Title "Water plants"`, `scripts/dq tap "Remind me" Switch`, `scripts/dq alert-tap Allow`, then `scripts/dq tap "Every day, Increment"`, `scripts/dq tap "Every 2 days, Increment"` (`scripts/dq value "Every"` → `Every 3 days`), `scripts/dq tap Save`. `scripts/dq pending` → `pending: 49`, all `reminder.<id>.once.<yyyy-MM-dd> | Water plants | repeats: false`, `T09:00:00`, 3 days apart from today (from today + 3 if 9:00 has passed).
- **Persist** (rem-persist). `scripts/dq relaunch`, then `scripts/dq pending`: same lines.
- **Return** (rem-return). `scripts/dq background 3` → `backgrounded 3s; resumed pid <pid>`, then `scripts/dq pending`: same lines.
- **Proof** (all). `scripts/dq record start` first. Quote every `scripts/dq pending` output. `scripts/dq shot after-daily|after-weekday|after-relaunch`. `scripts/dq record stop`.

Verified 2026-11-07, run `20261107-154552`, Saturday at 15:48 +0700: daily `next: 2026-11-08T09:00:00+0700`, `wd2` `2026-11-09T09:00:00+0700`, `wd6` `2026-11-13T09:00:00+0700`.

One-off verified 2026-12-25, run `20261225-105753`, Friday at 11:00 +0700: `pending: 49`, first `once.2026-12-28`, last `once.2027-05-21`, all `T09:00:00+0700`.

## Gotchas

- `next` is iOS's own `nextTriggerDate()`, in the simulator's time zone (the Host's), with its offset.
- Flip `Remind me` **before** tapping `Weekly`: the weekday row pushes `Remind me` under the keyboard and the tap fails with `not hittable`.
- A weekday task not due today is listed under `Not scheduled today`, not on Today.
- `scripts/dq pending` needs the app in the foreground; a suspended app can't answer.
- Before notification permission is allowed, `pending` reads `0` on the simulator even with cued Tasks; `Allow` re-plans.
- The stepper buttons' labels follow the count (`Every day, Increment` → `Every 2 days, Increment`); tap with the current label. Tapping a chip resets the count to 1.
- With a `Daily` task already reminded, a one-off task gets 48, not 49: the repeating request takes one slot.
