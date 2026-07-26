## Phase 1: Data shape → view model

### Goal
The Today service reads the store once and returns one atomic snapshot of two lists (due +
off-schedule); the view model carries both. Due list on screen is unchanged; off-schedule data is
computed and tested but not yet rendered. App builds & all package tests green.

### Acceptance criteria
- [ ] AC6 Both lists ordered by cue time then title via the existing comparator (applied to both sides)
- [ ] AC7 Both lists arrive in one snapshot from one service call (`allHabitsWithCompletedDays(asOf:)`)
- [ ] AC8 Service tests pin the partition, off-schedule ordering, and both off-schedule streak cases (incl. 0 on a missed last scheduled day)
- [ ] AC9 Existing `excludesUnscheduledHabits` re-pointed: absent from `dueToday`, present in `notScheduledToday`
- [ ] AC10 Toggling an id not in `dueToday` persists nothing (inverts `toggleUnknownIdStillForwardsToService`)
- [ ] AC11 New parity assertion: off-schedule habit present in `notScheduledToday`, absent from the widget snapshot
- [ ] AC12 `showsMissedYesterdayNudge` scans `dueToday` only (unchanged behaviour)

### Steps
1. **Add `OffScheduleHabit`** (file: `Features/Today/Sources/Today/Domain/OffScheduleHabit.swift`, size: XS)
   — `struct OffScheduleHabit: Identifiable, Equatable, Sendable` with `id: UUID`, `title: String`,
   `schedule: Schedule` (import Core), `cueTime: DateComponents?`, `currentStreak: Int`. No completion
   fields. Add `OffScheduleHabitTests` (equality) optionally.
2. **Add `TodaySnapshot`** (file: `Features/Today/Sources/Today/Domain/TodaySnapshot.swift`, size: XS)
   — `struct TodaySnapshot: Equatable, Sendable { let dueToday: [TodayHabit]; let notScheduledToday: [OffScheduleHabit] }`.
3. **Change the protocol** (file: `Features/Today/Sources/Today/Domain/TodayService.swift`, size: XS)
   — replace `func todaysHabits() async -> [TodayHabit]` with `func todaysSnapshot() async -> TodaySnapshot`.
   `toggleCompletion` unchanged.
4. **Partition in `LocalTodayService`** (file: `Features/Today/Sources/Today/Data/LocalTodayService.swift`, size: S)
   — `todaysSnapshot()`: `try? await store.allHabitsWithCompletedDays(asOf: today, calendar:)`; split
   entries on `entry.habit.schedule.isScheduled(on: today, calendar:)`. Due half maps to `TodayHabit`
   exactly as today (streak, isCompletedToday, missedYesterday) and sorts with the comparator.
   Off-schedule half maps to `OffScheduleHabit` (streak via the same `StreakCalculator().currentStreak(
   completedDays:schedule:asOf: today:createdAt:calendar:)`, no missedYesterday) and sorts with the
   **same** comparator. Extract the cue-then-title comparison so both call it (a `(cue,title)` helper or
   a small internal `CueOrdered` protocol — decide at grill). `toggleCompletion` unchanged.
5. **Split the view model** (file: `Features/Today/Sources/Today/Presentation/TodayViewModel.swift`, size: S)
   — replace `habits` with `public private(set) var dueToday: [TodayHabit] = []` and
   `public private(set) var notScheduledToday: [OffScheduleHabit] = []`. `load()` sets both from
   `service.todaysSnapshot()`. `toggle(habitId:)` **guards** `dueToday.contains { $0.id == habitId }`
   before the optimistic flip + `service.toggleCompletion`, then re-reads the snapshot into both arrays.
   `applyOptimisticToggle` operates on `dueToday`. `showsMissedYesterdayNudge` scans `dueToday`.
6. **Keep the view compiling** (file: `Features/Today/Sources/Today/Presentation/TodayView.swift`, size: S)
   — rename `viewModel.habits` → `viewModel.dueToday` in the due-list rendering and empty check. Update
   `PreviewTodayService` to conform to the new protocol (return a `TodaySnapshot`; keep toggle stub). No
   new section yet.
7. **Update service tests** (file: `Features/Today/Tests/TodayTests/LocalTodayServiceTests.swift`, size: M)
   — mechanical `service.todaysHabits()` → `service.todaysSnapshot().dueToday`. Re-point
   `excludesUnscheduledHabits`: Mon-only on Fri absent from `dueToday`, present in `notScheduledToday`.
   Add: partition test; off-schedule ordering (cue then title, untimed last) on the off-schedule side;
   off-schedule streak both cases — habit Mon/Thu, today Sat: Thursday completed → streak 3; Thursday
   missed → streak 0.
8. **Update view-model tests** (file: `Features/Today/Tests/TodayTests/TodayViewModelTests.swift`, size: M)
   — `StubTodayService` returns a `TodaySnapshot` (fields `nextDueToday` / `nextNotScheduledToday`).
   Rename `habits` → `dueToday`. **Invert** `toggleUnknownIdStillForwardsToService` → an id not in
   `dueToday` leaves `stub.toggledIds` empty and arrays unchanged. Add coverage that `load()` populates
   `notScheduledToday`. Nudge tests unchanged in intent (now via `dueToday`).
9. **Update parity test** (file: `Features/Today/Tests/TodayTests/WidgetTodayParityTests.swift`, size: S)
   — swap `service.todaysHabits()` → `service.todaysSnapshot().dueToday`. Add: `mondayOnly` present in
   `todaysSnapshot().notScheduledToday`, absent from `snapshot.habits`.

### Checkpoint
- [ ] Today package tests pass (Today shared scheme, iPhone 17 sim)
- [ ] Core package tests pass (unchanged, sanity)
- [ ] Acceptance criteria above all met
- [ ] App target still builds (PreviewTodayService compiles)

### Depends on
#153 (as-of primitive, already merged). Otherwise none.
