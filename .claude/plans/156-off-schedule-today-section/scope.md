# Scout Report: #156 — "Not scheduled today" off-schedule section on Today

**Branch:** feat/156-off-schedule-today-section   **Agents:** 2 (Today feature, Core deps)

## Relevant Files

### Feature: Today (`Features/Today`)
- `Sources/Today/Domain/TodayService.swift:3` — `protocol TodayService: Sendable` with `func todaysHabits() async -> [TodayHabit]` and `func toggleCompletion(habitId: UUID) async`. No grouped/snapshot return type today — bare `[TodayHabit]`.
- `Sources/Today/Domain/TodayHabit.swift:3` — `struct TodayHabit: Identifiable, Equatable, Sendable` — `id`, `title`, `cueTime: DateComponents?`, `isCompletedToday`, `currentStreak`, `missedYesterday`. Memberwise init, `cueTime` defaulted nil. **Carries no schedule** — cannot produce a weekday summary → ticket mandates a *separate* off-schedule presentation type.
- `Sources/Today/Data/LocalTodayService.swift:4` — `struct LocalTodayService: TodayService`; deps `store: SwiftDataHabitStore`, `calendar`, `now`, `onCompletionChanged`, `toggler`.
  - `:24-48` `todaysHabits()` → `store.habitsWithCompletedDays(activeOn: today)` (due-only), maps to `TodayHabit`, `.sorted(by: todaysOrder)`.
  - `:37-43` streak via `StreakCalculator().currentStreak(...)`; `:36` `isCompletedToday = completedDays.contains(today)`.
  - `:50-55` `todaysOrder(lhs,rhs)` — cueMinutes asc, tie by `localizedCaseInsensitiveCompare(title)`. `:57-60` `cueMinutes` (untimed → `.max`).
  - `:62-67` `toggleCompletion` → `toggler.toggle` then `onCompletionChanged?()`.
  - `:69-73` `missedYesterday(...)` — due-list-only nudge logic.
- `Sources/Today/Presentation/TodayViewModel.swift:6` — `@MainActor @Observable final class TodayViewModel`.
  - `:7` `private(set) var habits: [TodayHabit]` → **renames to two arrays named after UI copy** (due + not-scheduled-today).
  - `:9-11` `showsMissedYesterdayNudge` scans `habits` (must scan due list only, unchanged).
  - `:19-21` `load()` = `habits = await service.todaysHabits()`.
  - `:23-40` `toggle` + `applyOptimisticToggle` — no-ops on unknown id but **still forwards to service** (test-pinned).
- `Sources/Today/Presentation/TodayView.swift:6` — `struct TodayView: View`; callbacks `onAddHabit/onArchiveHabit/onDeleteHabit/onSelectHabit`.
  - `:31-56` body: banner → `EmptyTodayState` or `LazyVStack` of `TodayHabitRow` over `viewModel.habits`. **New collapsible section slots below the due list.**
  - `:89-194` `TodayHabitRow` — leading toggle button + `CheckIcon`; title/subtitle; trailing `onSelect` button with `StreakBadge` (shown when `currentStreak > 0`) + `chevron.right`; `.contextMenu` Archive/Delete + delete confirmation.
  - `:173-180` cue-time subtitle formatting: `DateComponents(hour,minute)` → `date.formatted(date:.omitted, time:.shortened)`.
  - `:196-207` `CheckIcon`; `:209-226` `StreakBadge` (`flame.fill` + count, capsule — **needs a muted/grey variant**); `:247-261` `EmptyTodayState`.
  - `:274-284` `PreviewTodayService` stub — must gain any new protocol method.

### Package: Core (`Packages/Core`)
- `Sources/Core/Persistence/SwiftDataHabitStore.swift:70-82` — **#153 primitive** `func allHabitsWithCompletedDays(asOf date: Date, calendar: Calendar = .current) throws -> [HabitWithCompletedDays]` — every non-archived habit, **no weekday filter**, completions preloaded (no N+1).
  - `:89-95` `habitsWithCompletedDays(activeOn:calendar:)` = the as-of read `.filter { $0.habit.schedule.isScheduled(on: date) }`. Off-schedule = complement of this filter.
- `Sources/Core/Persistence/HabitWithCompletedDays.swift:8-16` — `struct HabitWithCompletedDays: Sendable, Equatable` — `habit: Habit`, `completedDays: Set<Date>` (startOfDay-normalized, creation→asOf inclusive).
- `Sources/Core/Domain/StreakCalculator.swift:10-32` — `func currentStreak(completedDays: Set<Date>, schedule: Schedule, asOf: Date, createdAt: Date, calendar: Calendar = .current) -> Int`. **Unscheduled days transparent** (line 22 `isScheduled` gate); **today-in-progress grace** only when `day == today` (`:25-27`). For a not-due-today habit: today is unscheduled → skipped → reports run through last actually-scheduled day, **no grace** → missed last scheduled day honestly returns 0.
- `Sources/Core/Domain/Schedule.swift:3-6` — `enum Schedule { case daily; case weekdays(Set<Weekday>) }`.
- `Weekday.swift:3-11` — `enum Weekday: Int` sunday=1…saturday (Calendar-aligned). **No display/symbol API.**
- `Sources/Core/Domain/Schedule+Scheduled.swift:6-14` — `func isScheduled(on day: Date, calendar: Calendar = .current) -> Bool`.
- `Sources/Core/Domain/Habit.swift:3-11` — `struct Habit: Identifiable, Equatable, Sendable` — `id`, `title`, `identityTag?`, `tinyVersion?`, `schedule`, `cueTime: DateComponents?`, `createdAt`, `archivedAt?`. **cueTime lives on Habit, not Schedule.**
- `Sources/Core/Widget/WidgetSnapshotReader.swift:20-44` — `snapshot(asOf now:)` reads through **filtered** `habitsWithCompletedDays(activeOn:)` → stays **due-only**. As-of primitive not used here — no change needed to keep widget glanceable.
- `Sources/Core/Widget/WidgetSnapshot.swift:5-48` — `WidgetHabit`/`WidgetSnapshot` shapes.

### Tests
- `Features/Today/Tests/TodayTests/LocalTodayServiceTests.swift:18-26` `excludesUnscheduledHabits` (Mon-only on Fri → empty) — **re-point**: absent from due, present in off-schedule.
  - `:190-205` ordering; `:207-216` cue-time; `:220-275` toggle round-trip + no-notify-for-missing (`:251-259`).
- `Features/Today/Tests/TodayTests/TodayHabitTests.swift:5-41` — `TodayHabit` equality.
- `Features/Today/Tests/TodayTests/TodayViewModelTests.swift:72-82` `toggleUnknownIdStillForwardsToService` — **invert** per ticket (id not in due list persists nothing). `StubTodayService :144-162` must implement any new protocol method.
- `Features/Today/Tests/TodayTests/WidgetTodayParityTests.swift:44-47` — asserts unscheduled habit absent from both surfaces; **add** off-schedule-absent-from-widget parity assertion. Keep off-schedule out of `todaysHabits()` output path.
- `Packages/Core/Tests/CoreTests/Domain/StreakCalculatorTests.swift` — existing streak coverage to mirror for off-schedule cases.

## Patterns Observed
- State: `@MainActor @Observable` ViewModel; manual constructor DI via ViewFactory; services `Sendable`.
- Store returns actor-crossing DTOs (`HabitWithCompletedDays`); features never touch SwiftData directly.
- Comparator `todaysOrder` is the single ordering convention — reuse for both lists.
- Widget deliberately duplicates the reader (parity tests enforce it) and must remain due-only.

## Unresolved Questions (for plan/grill)
1. Service API shape: one method returning an atomic snapshot type (`{due, notScheduledToday}`) vs. two calls. Ticket mandates **one service call, one atomic snapshot** → new grouped return type.
2. Off-schedule presentation type name + fields (id, title, schedule (raw, view formats it), cueTime, currentStreak). No `isCompletedToday`/`missedYesterday`.
3. New weekday-summary formatter — where it lives (view-side per ticket "formatted by the view") and its exact output (`Mon, Thu · 6:30 AM` / `Sat`).
4. Collapsible section state ownership (view `@State`, not persisted) + muted StreakBadge variant.
5. Toggle guard: due-list membership check before persistence.
6. ViewModel property rename to two arrays "named after the UI copy".
