---
name: verify-dailyquest
description: Verify or reproduce user-facing DailyQuest iOS behavior by driving the app like a user, with screenshot and video proof. Use before calling an iOS change done.
---

# Verify DailyQuest (iOS)

Every check goes through `scripts/dq` (`scripts/dq --help` lists every command and flag). Run it from inside the DailyQuest repo, or set `DQ_REPO`. It needs Xcode and the `iPhone 17` simulator type.

`dq` talks to one long-running XCUITest, `DailyQuestUITests/Driver` (`ios/DailyQuestUITests/Driver.swift`), which attaches to the running app without relaunching it. The Driver stays generic: a check that needs a new capability is a new generic Driver command, never a test per check.

## Run

1. `scripts/dq launch`. Done when it prints `{"run","udid","artifacts","commit"}`.
2. `scripts/dq doctor`. Done when it exits 0.
3. Read [`features/README.md`](features/README.md) and the feature file for the behavior under check.
4. `scripts/dq record start`, then drive the recipe, capturing proof as in [Evidence](#evidence).
5. `scripts/dq record stop`, then `scripts/dq cleanup`, after failed attempts too.
6. Report. Done when the report quotes every before/after `scripts/dq value` output, the run id and commit from `launch`, and the artifact paths `cleanup` listed.

## Launch

`scripts/dq launch` creates a **new** simulator `dq-verify-<run-id>`, builds the `DailyQuest` and `DailyQuestUITests` schemes for it, sets its region to `en_US` (12-hour times such as `6:00 PM`; the language is left alone), installs, starts the Driver, launches with `-hasOnboarded YES` (skips Onboarding) and `-dqPendingReminders YES` (lets `pending` read Reminders; debug builds only), and taps `Allow` on the notification alert if it comes up within 3s. Ready means the `Today` StaticText is in the tree. Builds that no longer ask at launch leave notification permission not determined. A cold build takes about 2 minutes on the Host and 3 in a Tart VM. With `--onboarding` ready means the tree is readable; the notification alert comes later, after Onboarding. If the app exits while `launch` or `relaunch` waits, they fail with `app not running` and the crash report's path.

The fresh simulator matters: `DebugSeed` inserts the demo task `Meditate` once, with completions relative to that day, so a reused simulator shows stale state (baseline in [`features/README.md`](features/README.md)).

One run at a time per `DQ_HOME`: `launch` refuses while the current run is still active. For a second run side by side, use a second `DQ_HOME`.

## Doctor

`scripts/dq doctor` is read-only and prints JSON: `booted`, `installed_matches_build`, `app_running`, `tree_readable`, `no_alert`, `on_today`. It exits non-zero unless all but `on_today` are true. Run it again after anything surprising. `no_alert:false` means a system alert covers the app: run `scripts/dq alert`, then `scripts/dq alert-tap <button>`.

## Drive

Target elements by accessibility label, copied exactly from `scripts/dq tree`.

- `scripts/dq tree`: one line per element, `type | label | value`, plus `| placeholder: <text>` for an empty text field. Keyboard keys are left out. Types are XCUITest's: the `Today` title is a `StaticText`.
- `scripts/dq value <label-prefix>`: read one element, e.g. `scripts/dq value "Today's progress"` → `Today's progress = All 1 marked`.
- `scripts/dq tap "<exact label>" [type]`: tap (default type `Button`, any type `tree` prints). It waits up to 5s for the element to exist, then up to 5s for it to be tappable. With type `Switch` it taps the switch control inside the labelled row, so `scripts/dq tap "Remind me" Switch` flips it.
- `scripts/dq type <field> "<text>"`: tap the text field whose label or placeholder is `<field>` and type, e.g. `scripts/dq type Title "Drink water"`.
- `scripts/dq alert` / `scripts/dq alert-tap <button>`: read or answer a system alert. `alert-tap` answers only an alert that is up now; with none up it fails. `tree` reads the app underneath an alert, so check `alert` when a tap does nothing.
- `scripts/dq relaunch`: terminate and relaunch with the run's launch arguments, to prove persistence.
- `scripts/dq background [seconds]`: open Settings over the app for `<seconds>` (default 3), then bring the same process back, e.g. to prove re-planning on return. Fails if the app comes back as a new process.
- `scripts/dq pending`: the app's pending notification requests, read from the notification center, e.g. `pending: 1` then `reminder.<id>.daily | Drink water | repeats: true | next: 2026-11-08T09:00:00+0700`. `next` is iOS's own next fire date in the simulator's time zone. It posts the Darwin notification `co.kndev.DailyQuest.dq.pending`; the app, launched with `-dqPendingReminders YES`, writes `Library/Caches/dq-pending.txt` in its data container and `dq` prints it. Needs the app in the foreground.

For a screen with no feature file, drive it with these commands alone, taking every label from `scripts/dq tree`.

## Evidence

Artifacts go to `~/verify-dailyquest/runs/<run-id>/artifacts/` (`DQ_HOME` overrides `~/verify-dailyquest`): `scripts/dq shot <name>` → `<name>.png`, `scripts/dq record start|stop` → `run.mp4` (later recordings `run-2.mp4`, …). What counts as proof is in [`features/README.md`](features/README.md#proof-and-skip-reporting).

- Assert values with `scripts/dq value`, not by eye.
- Exercise the real user path: only `dq`'s own launch arguments, every state change through the UI.

## Cleanup

`scripts/dq cleanup` stops any recording, quits the Driver, then shuts down and deletes **only** this run's simulator. The artifacts stay. Never use `simctl shutdown all` or `erase all`, and never kill Simulator or xcodebuild by name: the user may have their own running.

## Logs

Each failure prints `error:` and a `fix:` line. Per run, in `~/verify-dailyquest/runs/<run-id>/`: `build.log` (both builds) and `driver.log` (the Driver's xcodebuild output, every query and tap).
