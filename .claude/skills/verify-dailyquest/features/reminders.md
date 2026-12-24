# Reminders

A task with `Remind me` on gets a pending notification request at its Cue time: one for an `Every day` task, one per picked weekday otherwise. iOS shows no surface for pending requests, so read them with `scripts/dq pending`.

## Sub-features

- `rem-daily` an `Every day` task with `Remind me` on has one repeating request `reminder.<id>.daily`
- `rem-weekday` a weekday task has one repeating request per picked day, `reminder.<id>.wd<N>` (`wd1` Sunday … `wd7` Saturday)
- `rem-next` each request's next fire date is the next Cue time on a day the task is due
- `rem-persist` the requests survive relaunch
- `rem-return` the requests survive a trip to the background and back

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
- **Persist** (rem-persist). `scripts/dq relaunch`, then `scripts/dq pending`: same lines.
- **Return** (rem-return). `scripts/dq background 3` → `backgrounded 3s; resumed pid <pid>`, then `scripts/dq pending`: same lines.
- **Proof** (all). `scripts/dq record start` first. Quote every `scripts/dq pending` output. `scripts/dq shot after-daily|after-weekday|after-relaunch`. `scripts/dq record stop`.

Verified 2026-11-07, run `20261107-154552`, Saturday at 15:48 +0700: daily `next: 2026-11-08T09:00:00+0700`, `wd2` `2026-11-09T09:00:00+0700`, `wd6` `2026-11-13T09:00:00+0700`.

## Gotchas

- `next` is iOS's own `nextTriggerDate()`, in the simulator's time zone (the Host's), with its offset.
- Flip `Remind me` **before** tapping `Weekly`: the weekday row pushes `Remind me` under the keyboard and the tap fails with `not hittable`.
- A weekday task not due today is listed under `Not scheduled today`, not on Today.
- `scripts/dq pending` needs the app in the foreground; a suspended app can't answer.
