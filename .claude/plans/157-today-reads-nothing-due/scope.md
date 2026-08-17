# Scout Report: Today screen empty states (#157)

**Branch**: feat/157-today-reads-nothing-due   **Module**: `Features/Today` (single SPM package)

## Relevant Files

### Presentation
- `Features/Today/Sources/Today/Presentation/TodayViewModel.swift` — `@MainActor @Observable`. Holds `dueToday: [TodayHabit]`, `notScheduledToday: [OffScheduleHabit]`. One computed prop today: `showsMissedYesterdayNudge`. `load()` reads snapshot into both lists. **This is where the new computed props land.**
- `Features/Today/Sources/Today/Presentation/TodayView.swift` — the view.
  - `body`: banner → (`EmptyTodayState` if `dueToday.isEmpty` else list) → `OffScheduleSection` if `!notScheduledToday.isEmpty` (line 42-65).
  - `@State private var offScheduleExpanded = false` (line 17) — view-owned expansion, never seeded.
  - `EmptyTodayState` (line 364-378) — title `"Nothing scheduled today"`, subtitle `"Add a habit to start a streak."`.
  - `OffScheduleSection` (line 213-253) — disclosure header `"Not scheduled today"` + count; accessibility split as label + value + hint (line 240-242).
  - `OffScheduleHabitRow` (line 255-309) — single combined a11y element already (`.accessibilityLabel(accessibilityLabel)`, line 295).

### Domain
- `Features/Today/Sources/Today/Domain/TodaySnapshot.swift` — `dueToday` + `notScheduledToday`, from one service call.
- `Features/Today/Sources/Today/Domain/OffScheduleHabit.swift` — off-schedule projection, no completion state.
- `Features/Today/Sources/Today/Domain/TodayHabit.swift` — due-row type.
- `Features/Today/Sources/Today/Domain/TodayService.swift` — `todaysSnapshot()`, `toggleCompletion()`.

### Tests
- `Features/Today/Tests/TodayTests/TodayViewModelTests.swift` — Swift Testing `@Suite`. Has `StubTodayService` with `nextHabits`/`nextOffSchedule`, `makeHabit`/`makeOffScheduleHabit` helpers. **New matrix tests go here.**

## Current vs desired behaviour

| State | Current | Desired |
|---|---|---|
| No habits at all | `EmptyTodayState` "Nothing scheduled today" | `EmptyTodayState` retitled **"No habits yet"**, off-schedule hidden |
| Nothing due, off-schedule exist | `EmptyTodayState` (large) + section collapsed | inline **"Nothing due today — enjoy the rest day."**, section **expanded** |
| Habits due, none off-schedule | list, section hidden | unchanged ✓ |
| Habits due, off-schedule exist | list + section collapsed | unchanged ✓ (collapsed) |

## Patterns Observed
- Rules currently split between view (`dueToday.isEmpty`, `!notScheduledToday.isEmpty`) and VM. Ticket wants them as **computed props on the VM**, view becomes a dumb boolean reader.
- Expansion: currently pure view `@State`, never seeded. Ticket wants **view owns it, VM can interrupt** — seed from a derived value on first appearance, re-seed only when the derived value flips (needs `onChange` of the derived bool).
- `OffScheduleHabitRow` is already one combined a11y element — likely no change needed there. Header a11y currently label+value+hint; ticket describes it as "one button" which the current `Button` + `.accessibilityElement` already is.

## Unresolved Questions (for grill)
- Exact derived-expansion seeding mechanism in the view (onChange of a VM bool vs `.task`/`onAppear`).
- Which computed-prop names/set: e.g. `showsFullEmptyState`, `showsNothingDueLine`, `showsOffScheduleSection`, `offScheduleStartsExpanded`.
- Header a11y: ticket says "single button … collapsed" — current impl uses accessibilityValue for state; is a rewording needed to match "Not scheduled today, 4 habits, collapsed"?
