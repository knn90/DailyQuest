# Plan — #153 Split the store read into an unfiltered as-of primitive

- **Ticket:** https://github.com/knn90/DailyQuest/issues/153 (`type:chore`, `area:core`)
- **Base:** `main` · **Branch:** `claude/ios-resolve-issue-153-fd43fc`
- **complexity:** low (1 source file + 1 test file, no schema change, no user-visible change)

## Scope (scouted)

| File | Role |
|---|---|
| `Packages/Core/Sources/Core/Persistence/SwiftDataHabitStore.swift` | `@ModelActor`; owns `habitsWithCompletedDays(activeOn:)` (L74-86) + private `localHabits(activeOn:)` (L88-104) |
| `Packages/Core/Sources/Core/Domain/Schedule+Scheduled.swift` | `Schedule.isScheduled(on:calendar:)` — domain-level weekday predicate, already exists (read-only) |
| `Packages/Core/Sources/Core/Persistence/HabitWithCompletedDays.swift` | return DTO, unchanged |
| `Packages/Core/Tests/CoreTests/Persistence/SwiftDataHabitStoreTests.swift` | 3 existing paired-read tests at L289-336 — **must not be edited** |

Callers of `habitsWithCompletedDays(activeOn:)` — both read-only, both must stay untouched:
`Features/Today/Sources/Today/Data/LocalTodayService.swift:26`, `Packages/Core/Sources/Core/Widget/WidgetSnapshotReader.swift:22`.

## Phase 1 — Core store (`SwiftDataHabitStore.swift`)

1. Add private `activeLocalHabits() throws -> [LocalHabit]` — the `archivedAt == nil` descriptor
   sorted by `createdAt, title`. Currently duplicated verbatim in `fetchActiveHabits()` and
   `localHabits(activeOn:)`; both switch to it so the new primitive doesn't make it a third copy.
2. Add the primitive:
   ```swift
   /// Every non-archived habit paired with its completed days through `date`, with no weekday
   /// filter. The as-of primitive behind `habitsWithCompletedDays(activeOn:)`.
   public func allHabitsWithCompletedDays(asOf date: Date, calendar: Calendar = .current)
       throws -> [HabitWithCompletedDays]
   ```
   Body = today's `habitsWithCompletedDays` body minus the weekday filter (same
   `[startOfDay(createdAt), date+1)` completion window, same `completions`-relationship read, so
   the N+1 stays dead and there is one actor round-trip).
3. Redefine `habitsWithCompletedDays(activeOn:)` as
   `allHabitsWithCompletedDays(asOf:).filter { $0.habit.schedule.isScheduled(on: date, calendar:) }`
   — no `await`, still a single actor hop. The completion-window logic then exists once.
   Filtering moves from `LocalHabit.scheduleKindRaw` to the domain `Schedule` predicate; equivalent
   because `LocalHabit.toDomain()` maps `"daily"`/`"weekdays"` onto the same two cases.
4. `localHabits(activeOn:)` and `fetchHabits(activeOn:)` keep their current behaviour (still the
   `LocalHabit`-level path) — out of scope for this ticket.

**Verify:** existing 3 paired-read tests pass unmodified.

## Phase 2 — Tests (`SwiftDataHabitStoreTests.swift`, append a new MARK section)

One test per acceptance criterion, mirroring the existing helpers (`makeStore`, `makeHabit`,
`gregorian`, `monday`, `friday`):

1. `allHabitsWithCompletedDays returns habits not scheduled on the requested day` — Monday-only
   habit is returned `asOf: friday` while `habitsWithCompletedDays(activeOn: friday)` is empty.
2. `allHabitsWithCompletedDays excludes archived habits` — insert + `archive(id:)`, expect empty.
3. `allHabitsWithCompletedDays bounds completions at the requested day` — completion on `monday`
   and on `monday+2`, `asOf: monday` yields `[monday]`.

**Verify:** `cd Packages/Core && xcodebuild test -scheme Core -destination 'platform=iOS Simulator,name=iPhone 17'`
(the profile's `verify_command` is broken — package-local scheme + iPhone 17 per project notes).
All Core tests green, the 3 pre-existing paired-read tests included and unedited.

## Non-goals (per ticket)

- No change to `Core.Habit` / `LocalHabit`; no schema change, no migration.
- No both-partitions store call (rejected in #150).
- No round-trip-count test.
- No Today/Widget/ViewModel change — this is the expand half only.

## Risks

- **Filter-site move (LocalHabit → domain `Schedule`).** Settled in `grill.md` Q1: domain filter.
  `toDomain()` resolves an unknown `scheduleKindRaw` to `.daily`, so such a row (unwritable by the
  app — only `LocalHabit(from:)` writes the field) flips from excluded to included. Accepted.
  The untouched `batchedReadHonoursSchedule` test is the regression guard for every reachable input.
