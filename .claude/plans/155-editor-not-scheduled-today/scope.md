# Scout Report: Editor "Not scheduled today" line (#155)

**Branch**: issue/155-editor-not-scheduled-today   **Agents**: 2

## Relevant Files

### Habit feature (all changes live here)
- `Features/Habit/Sources/Habit/Presentation/HabitViewModel.swift:7` — `@MainActor @Observable public final class HabitViewModel`; `Mode` enum `.create` / `.edit(UUID)` (`:8`).
- `HabitViewModel.swift:17` — schedule state in `draft: HabitDraft` (value type); `draft.schedule` is the source of truth. No standalone weekday Set.
- `HabitViewModel.swift:248` — `selectedWeekdays: Set<Weekday>` derived from `draft.schedule`.
- `HabitViewModel.swift:85` — `isDaily` get/set; `:97` `isSelected(_:)`; `:101` `toggle(_:)`; `:59` `isEditing`. **Natural neighbors for the new computed property.**
- `HabitViewModel.swift:31–32` — injected `private let calendar: Calendar` + `private let now: @Sendable () -> Date` (defaults `.current` / `Date.init`, `:44–45`). Today derived via `calendar.startOfDay(for: now())` (pattern at `:160`). **Fully testable.**
- `Features/Habit/Sources/Habit/Presentation/HabitView.swift:96` — `scheduleSection`: `Section("Schedule")` → `Toggle("Every day")` (`:99`) → `WeekdayPicker` (`:101`) → `errorLabel(for: [.noWeekdaySelected])` (`:105`). **New line goes inside this Section.**
- `HabitView.swift:111` — `errorLabel(for:)`: caption-style line template (`theme.fonts.caption`); informational line likely uses `theme.colors.textSecondary` rather than error color.

### Core (reused, not modified)
- `Packages/Core/Sources/Core/Domain/Schedule.swift:3` — `enum Schedule { case daily; case weekdays(Set<Weekday>) }`.
- `Packages/Core/Sources/Core/Domain/Schedule+Scheduled.swift:6` — `func isScheduled(on day: Date, calendar: Calendar = .current) -> Bool`. `.daily` → always `true`; `.weekdays` → matches `calendar.component(.weekday,...)`. **Reuse directly.**
- `Packages/Core/Sources/Core/Domain/Weekday.swift:3` — `enum Weekday: Int` (sunday=1…saturday=7), aligns with Calendar weekday component.

### Tests
- `Features/Habit/Tests/HabitTests/HabitViewModelTests.swift:467` — `makeSUT(mode:detail:editor:now:calendar:)` injects noon-shifted `now` + UTC gregorian `calendar`; `day(_:)` helper (`:517`), epoch `1_704_067_200` = 2024-01-01 (a **Monday** in UTC). `:45–106` — existing schedule tests to sit beside.

## Patterns Observed
- State: `@Observable` VM wrapping a `HabitDraft` value type; view is a dumb reader.
- Time is injected (`calendar` + `now` closure) — the new computed property must use these, not `Date()`/`Calendar.current`.
- The `Schedule.isScheduled(on:calendar:)` helper already encodes exactly the rule needed (daily → scheduled, weekdays → weekday match). New property = its negation for "today".

## Unresolved Questions (for grill)
1. **Wording source.** Ticket says reuse "the same wording as the Today section header," but that header does not exist on `main` yet (two-section Today = #147, not landed). → The editor must hardcode its own `"Not scheduled today"` literal. Confirm exact string + whether to introduce a shared constant now or a local literal.
2. **Styling** of the informational line — secondary text vs. caption; placement (above or below the empty-selection error label).
3. **Computed property name** — e.g. `isNotScheduledToday` / `showsNotScheduledTodayNotice`.
