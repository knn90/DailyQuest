# Grill: "Not scheduled today" off-schedule section on Today

**Plan**: .claude/plans/156-off-schedule-today-section/plan.md   **Ticket**: #156   **Date**: 2026-07-26   **Branch**: feat/156-off-schedule-today-section

## Decisions

| # | Decision | Recommended | Chosen | Plan change |
|---|---|---|---|---|
| 1 | Names for the two VM arrays + the one service call | `dueToday` / `notScheduledToday`, `todaysSnapshot() -> TodaySnapshot` | same | none (plan already used them); Open Questions → Decisions |
| 2 | How weekday abbreviations are produced | locale-aware `calendar.shortWeekdaySymbols`, tests inject fixed-locale calendar | same | Decision #2 recorded; P2 step 1 already specifies `shortWeekdaySymbols` |

## Answered by the codebase / ticket (not asked)
- `OffScheduleHabit` field set `{id, title, schedule, cueTime, currentStreak}`, no completion fields — ticket "Data shape": separate type carrying raw schedule, "makes a completable off-schedule habit unrepresentable".
- Weekday-summary formatter is view-side (Today Presentation) — ticket "The schedule is carried raw and formatted by the view".
- Toggle guard in the view model on due-list membership before persistence — ticket "Toggle safety": "A guard on due-list membership, before the persistence call" + AC "inverts the existing test asserting a toggle forwards even for an unloaded id" (that test is `TodayViewModelTests.toggleUnknownIdStillForwardsToService`).
- Streak needs no special case — ticket "Streak semantics off-schedule" + `StreakCalculator.swift:22-27` (unscheduled-transparent, no today grace); `currentStreak(asOf: today)` yields 3 (Thu completed) / 0 (Thu missed).
- Due list stays byte-identical after swapping to the as-of read — `SwiftDataHabitStore.swift:89-95`: `habitsWithCompletedDays(activeOn:)` *is* `allHabitsWithCompletedDays(asOf:).filter(isScheduled)`, so widget parity holds by construction.
- Widget stays due-only — `WidgetSnapshotReader.swift:22` reads the filtered path; not touched.

## Assumptions surfaced (now explicit)
- Off-schedule habits are always `.weekdays(...)` (a `.daily` habit is scheduled every day, never off-schedule) — the weekday formatter handles `.daily` defensively as "Every day" but it is unreachable off-schedule.
- Empty due list + non-empty off-schedule: `EmptyTodayState` still shows for the due half and the collapsed section renders below it. The auto-expand-when-nothing-due behaviour is explicitly the next ticket (out of scope), so no special-casing here.
- Comparator reuse and the muted-badge shape are internal implementation details (shared cue-then-title helper; `muted` parameter on `StreakBadge`) — decided without a question.

## Still open (owner)
- None. All decisions resolved from ticket/code or grilled.
