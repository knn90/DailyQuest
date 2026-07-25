# Status — #153 Split the store read into an unfiltered as-of primitive

- Ticket: https://github.com/knn90/DailyQuest/issues/153
- Base: `main`
- Branch: `claude/ios-resolve-issue-153-fd43fc`
- Mode: solo (complexity: low)

| Phase | State |
|---|---|
| 1. Resolve input | DONE |
| 2. Init | DONE |
| 3. Scout | DONE (inline — 4 files, see plan.md Scope) |
| 4. Plan | DONE |
| 4.5 Grill | DONE — 1 decision (grill.md Q1: domain filter) |
| Approval | DONE — approved |
| 5. Implement | DONE — both phases |
| 6. Commit | DONE |
| 7. PR | pending |
| 8. Ticket transition | n/a (GitHub issue closes via PR) |

## Acceptance criteria

| AC | Status | Where |
|---|---|---|
| Unfiltered read returns a habit not scheduled on the requested day | ✅ | `SwiftDataHabitStoreTests.swift` `unfilteredReadIgnoresSchedule` |
| Unfiltered read still excludes archived habits | ✅ | `unfilteredReadExcludesArchived` |
| Unfiltered read still bounds completions at the requested day | ✅ | `unfilteredReadClampsToRequestedDay` |
| Schedule-filtered read implemented in terms of the unfiltered one | ✅ | `SwiftDataHabitStore.swift` `habitsWithCompletedDays(activeOn:)` |
| All 3 existing schedule-filtered tests pass untouched | ✅ | test file diff is `+40 / -0` |
| No schema change, no migration | ✅ | `LocalHabit` / `Habit` untouched |

## Verification

- `cd Packages/Core && xcodebuild test -scheme Core -destination 'platform=iOS Simulator,name=iPhone 17'`
  → **69 tests / 11 suites passed** (3 new).
- `cd Features/Today && xcodebuild test -scheme Today …` → **TEST SUCCEEDED** (the filtered read's caller).

## Review

Local review (2 files, non-HIGH-RIGOR): **APPROVED** — 0 critical, 0 important.
One hygiene nit fixed inline (the "SwiftData predicate flakiness" WHY comment had followed the
descriptor into `activeLocalHabits()`, which no longer applies the schedule filter it explains —
moved back onto `localHabits(activeOn:)`).

Noted, not fixed — inherent to the AC: the filtered read now builds completed-day sets for habits it
then discards. Bounded by the active-habit count (tens); the N+1 it exists to kill stays dead.
