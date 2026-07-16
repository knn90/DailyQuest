## Phase 1: Core widget-read + streak foundation

### Goal
A testable Core layer that turns the shared store into a `WidgetSnapshot` (today's habits +
completion + a single streak number), so every widget family renders from one source of truth.

### Acceptance criteria
- [ ] `WidgetSnapshotReader.snapshot(asOf:)` returns habits matching `fetchHabits(activeOn:)` for that date.
- [ ] Each `WidgetHabit.isCompletedToday` matches a same-day completion in the store.
- [ ] `WidgetSnapshot.currentStreak` == max of per-habit `StreakCalculator().currentStreak(...)` over today's scheduled habits (0 when none).
- [ ] `remainingCount` = today's habits not completed; `nextHabit` = first incomplete in Today's sort order.
- [ ] Empty state (no habits today) returns `currentStreak == 0` + empty habit list, no crash (view suppresses the streak — see P2).
- [ ] `WidgetDeepLink.today` is a valid `dailyquest://today` URL.
- [ ] CoreTests pass against an in-memory shared container.

### Steps
1. **Add `WidgetSnapshot` value types** (file: `Packages/Core/Sources/Core/Widget/WidgetSnapshot.swift`, size: XS) —
   `public struct WidgetSnapshot: Sendable, Equatable` { `currentStreak: Int`, `habits: [WidgetHabit]`,
   computed `remainingCount`, `nextHabit: WidgetHabit?` }; `public struct WidgetHabit: Sendable, Equatable, Identifiable`
   { `id: UUID`, `title: String`, `isCompletedToday: Bool` }. Pure data, no SwiftData imports.
2. **Add `WidgetSnapshotReader`** (file: `Packages/Core/Sources/Core/Widget/WidgetSnapshotReader.swift`, size: S) —
   `public struct WidgetSnapshotReader: Sendable` with `init(store:calendar:)` (default calendar `.current`).
   `func snapshot(asOf: Date) async -> WidgetSnapshot`: fetch `fetchHabits(activeOn:)`; for each habit gather
   `completedDays` (reuse the same shape as `LocalTodayService.completedDays` — from `createdAt` to tomorrow,
   normalized to `startOfDay`) → `isCompletedToday` + per-habit `currentStreak`; `currentStreak` =
   `max` over habits (0 if none); sort habits with Today's ordering (cueTime then title). Degrade to an
   empty snapshot (streak 0) on any thrown store error. Reuse `StreakCalculator` verbatim — no new math.
3. **Add `WidgetDeepLink`** (file: `Packages/Core/Sources/Core/Widget/WidgetDeepLink.swift`, size: XS) —
   `public enum WidgetDeepLink { public static let today = URL(string: "dailyquest://today")! }`.
4. **Tests** (file: `Packages/Core/Tests/CoreTests/Widget/WidgetSnapshotReaderTests.swift`, size: S) —
   Swift Testing. Build a `SwiftDataHabitStore(modelContainer: try ModelContainerFactory.make(inMemory: true))`,
   seed daily + weekday habits and completions via the store, drive `snapshot(asOf:)` with a fixed calendar/date,
   assert: habit set + order, `isCompletedToday`, `currentStreak` == expected `StreakCalculator` value,
   `remainingCount`, `nextHabit`, and the empty-today case. (Mirror existing CoreTests container setup.)

### Checkpoint
- [ ] `verify_command` passes (Core tests green).
- [ ] Acceptance criteria above all met.

### Depends on
none
