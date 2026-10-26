---
name: verify-dailyquest
description: Drive the DailyQuest iOS app on a throwaway iPhone 17 simulator the way a user does, through a generic XCUITest Driver, and capture screenshot and video proof. Use to verify or reproduce any user-facing iOS behavior in DailyQuest before calling it done.
---

# Verify DailyQuest (iOS)

Every command goes through `scripts/dq` (run `scripts/dq --help`). Run it from inside the DailyQuest repo, or set `DQ_REPO`. It needs Xcode and the `iPhone 17` simulator type; nothing else.

`dq` talks to one long-running XCUITest, `DailyQuestUITests/Driver` (`ios/DailyQuestUITests/Driver.swift`). The Driver attaches to the running app without relaunching it and answers generic commands (`tree`, `tap`, `type`, `value`, `alert`, `alert-tap`) through files in the run's `inbox/`. Never write a UI test per check, and never edit the Driver to make a check pass.

## Launch

`scripts/dq launch` builds the `DailyQuest` and `DailyQuestUITests` schemes, creates a **new** simulator `dq-verify-<run-id>`, installs, starts the Driver, launches with `-hasOnboarded YES` (skips Onboarding), taps `Allow` on the notification permission alert, and prints `{"run","udid","artifacts","commit"}`. Ready means the `Today` StaticText is in the tree and no system alert is up. A cold build takes about 2 minutes on the Host and 3 in a Tart VM. `--no-build` reuses the last build. `--onboarding` launches without `-hasOnboarded YES`, so the app opens on Onboarding; ready then means the tree is readable.

The fresh simulator matters: `DebugSeed` inserts the demo task `Meditate` once, with completions relative to that day, so a reused simulator shows stale state. On a fresh one, `Meditate` is completed today with a streak of 18.

One run at a time per `DQ_HOME`: `dq` drives the run `$DQ_HOME/current` points at. For a second run side by side, use a second `DQ_HOME`.

## Doctor

`scripts/dq doctor` is read-only and prints JSON: `booted`, `installed_matches_build`, `app_running`, `tree_readable`, `no_alert`, `on_today`. It exits non-zero unless all but `on_today` are true. Run it before the first drive and after anything surprising. `no_alert:false` means a system alert covers the app: run `scripts/dq alert`, then `scripts/dq alert-tap <button>`.

## Drive

Target elements by accessibility label, copied exactly from `scripts/dq tree`. Never use coordinates.

- `scripts/dq tree`: one line per element, `type | label | value`, plus `| placeholder: <text>` for an empty text field. Keyboard keys are left out. Types are XCUITest's: the `Today` title is a `StaticText`.
- `scripts/dq value <label-prefix>`: read one element, e.g. `scripts/dq value "Today's progress"` → `Today's progress = All 1 marked`.
- `scripts/dq tap "<exact label>" [type]`: tap (default type `Button`). It waits up to 5s for the element.
- `scripts/dq type <field> "<text>"`: tap the text field whose label or placeholder is `<field>` and type, e.g. `scripts/dq type Title "Drink water"`.
- `scripts/dq alert` / `scripts/dq alert-tap <button>`: read or answer a system alert. `tree` reads the app underneath an alert, so check `alert` when a tap does nothing.
- `scripts/dq relaunch`: terminate and relaunch with the run's launch arguments, to prove persistence. It answers the notification alert like `launch`.

Per-feature recipes are in [`features/`](features/README.md). Read the index first. For a screen with no feature file, drive it with these commands alone, taking every label from `scripts/dq tree`.

## Evidence

Artifacts go to `~/verify-dailyquest/runs/<run-id>/artifacts/` (`DQ_HOME` overrides `~/verify-dailyquest`).

- `scripts/dq record start` / `stop` → `run.mp4`. `scripts/dq shot <name>` → `<name>.png`.
- Capture the state before the action, the action, and the state after. For a mutation, also capture the state after `relaunch`. A row changing on screen only proves that it rendered.
- Assert values with `scripts/dq value`, not by eye. Quote the exact output in the report, together with the run id and the commit from `launch`.
- Exercise the real user path. No test-only setters, launch arguments other than `dq`'s own, or editing SwiftData directly.

## Cleanup

`scripts/dq cleanup` stops any recording, quits the Driver, then shuts down and deletes **only** this run's simulator. The artifacts stay. Never use `simctl shutdown all` or `erase all`, and never kill Simulator or xcodebuild by name: the user may have their own running. Run cleanup after failed attempts too.

## Helpers

- `scripts/dq`: the only entry point; `scripts/dq --help` lists every command. Each failure prints `error:` and a `fix:` line.
- Logs per run: `build.log` (both builds) and `driver.log` (the Driver's xcodebuild output, every query and tap) in `~/verify-dailyquest/runs/<run-id>/`.
