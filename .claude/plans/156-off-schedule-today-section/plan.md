---
title: "Not scheduled today" off-schedule section on Today
ticket: "#156"
status: completed
complexity: MEDIUM
mode: auto
blockedBy: ["#153"]
blocks: []
created: 2026-07-26
---

## Overview

A habit scheduled for Thursday is currently unreachable on a Friday. This adds a collapsible
**"Not scheduled today"** section below the due list on the Today screen, one tap from the editor.
Off-schedule habits get their own presentation type (no completion affordance) assembled from a
**single unfiltered store read** alongside the due list, delivered to the view model in **one atomic
snapshot**. Streak reuses the existing calculator unchanged; the widget stays due-only, pinned by a
new parity test.

## Acceptance Criteria (feature-level → mapped to phases)

- [ ] AC1 Off-schedule habit appears in the "Not scheduled today" section, reachable to the editor — P1(data)+P2(view)
- [ ] AC2 Section collapsed on first appearance; header shows a count; state not persisted — P2
- [ ] AC3 Off-schedule rows have no completion affordance and no context menu — P2
- [ ] AC4 Off-schedule rows show weekday summary, cue time appended when set — P2
- [ ] AC5 Streak badge muted, hidden when zero — P2
- [ ] AC6 Both lists ordered by cue time then title via the existing comparator — P1
- [ ] AC7 Both lists arrive in one snapshot from one service call — P1
- [ ] AC8 Service tests pin: the partition, off-schedule ordering, both off-schedule streak cases (incl. zero on a missed last scheduled day) — P1
- [ ] AC9 Existing "excluded" service test re-pointed: absent from due, present in off-schedule — P1
- [ ] AC10 Toggling an id not in the due list persists nothing (inverts existing test) — P1
- [ ] AC11 New widget-parity test: off-schedule habit absent from the widget snapshot — P1
- [ ] AC12 Missed-yesterday nudge still scans the due list only, unchanged — P1

## Approach

**One read, partition in Swift.** `LocalTodayService` swaps its filtered read for the #153 primitive
`store.allHabitsWithCompletedDays(asOf: today)` and partitions on `schedule.isScheduled(on: today)`.
Because the old filtered read *is* that primitive `.filter(isScheduled)`, the due half stays
byte-identical (same members, order, streak) — so widget parity is preserved by construction.

**Separate presentation type.** `OffScheduleHabit` (id, title, `schedule`, `cueTime`, `currentStreak`)
— no `isCompletedToday`, no `missedYesterday`. It carries the raw `Schedule` because it must render a
weekday summary the due-row type can't produce. This makes a completable off-schedule habit
unrepresentable.

**One atomic snapshot.** The service returns a `TodaySnapshot { dueToday, notScheduledToday }` from a
single call, so a re-read after a toggle can't leave the two lists observing different moments. The
view model's `habits` splits into `dueToday` / `notScheduledToday` — named after the two screen halves.

**Streak unchanged.** For a not-due-today habit, `StreakCalculator.currentStreak(asOf: today)` already
treats today (unscheduled) as transparent and grants no in-progress grace, so a missed last scheduled
day honestly reports 0 and the badge hides. No new maths.

**Toggle guard in the view model.** `toggle(habitId:)` guards on due-list membership *before* the
persistence call, closing the "bail-then-persist-anyway" path once off-schedule ids share the screen.

**Formatter is view-side.** The weekday summary is formatted in the Today Presentation layer (matching
how cue time is already handled in the view); no Core change.

Two slices: **P1** wires the data shape end-to-end to the view model (green, no new UI); **P2** renders
the section. See phase files.

## Phases

1. **Phase 1 — Data shape → view model** (`phase-1-data-shape.md`): new types, one-read partition,
   snapshot to the view model, toggle guard, all service/VM/parity tests. App builds & green; due list
   unchanged on screen; off-schedule data computed but not yet shown.
2. **Phase 2 — "Not scheduled today" section** (`phase-2-section-view.md`): weekday-summary formatter,
   collapsible section, off-schedule row (dashed border, secondary title, no check, muted badge,
   chevron, no context menu, whole-row tap → editor), app wiring, preview.

## File Changes (Summary Table)

| File | Module | Type | Change | Owner |
|---|---|---|---|---|
| `Features/Today/Sources/Today/Domain/OffScheduleHabit.swift` | Today | new | off-schedule presentation type | - |
| `Features/Today/Sources/Today/Domain/TodaySnapshot.swift` | Today | new | `{ dueToday, notScheduledToday }` grouped return | - |
| `Features/Today/Sources/Today/Domain/TodayService.swift` | Today | edit | `todaysHabits()` → `todaysSnapshot()` | - |
| `Features/Today/Sources/Today/Data/LocalTodayService.swift` | Today | edit | single as-of read, partition, off-schedule map, shared comparator | - |
| `Features/Today/Sources/Today/Presentation/TodayViewModel.swift` | Today | edit | split arrays, snapshot load, toggle guard, nudge rename | - |
| `Features/Today/Sources/Today/Presentation/TodayView.swift` | Today | edit (P1: rename ref; P2: section, row, muted badge, preview, wiring) | - |
| `Features/Today/Sources/Today/Presentation/WeekdaySummaryFormatter.swift` | Today | new (P2) | raw `Schedule` → `Mon, Thu` | - |
| `DailyQuest/MainTabView.swift` | App | edit (P2) | `onSelectOffScheduleHabit` wiring | - |
| `Features/Today/Tests/TodayTests/LocalTodayServiceTests.swift` | Today | edit | re-point exclude, add partition/order/streak, churn to `.dueToday` | - |
| `Features/Today/Tests/TodayTests/TodayViewModelTests.swift` | Today | edit | invert toggle test, rename, `notScheduledToday` coverage, stub | - |
| `Features/Today/Tests/TodayTests/WidgetTodayParityTests.swift` | Today | edit | `.dueToday`, off-schedule-absent-from-widget assertion | - |
| `Features/Today/Tests/TodayTests/OffScheduleHabitTests.swift` | Today | new (opt) | equality of the new type | - |

Owner `-` (solo). `ios-execute` auto-picks dev count from complexity.

## Feature Flag

n/a (`feature_flags: none`).

## Testing Strategy

- **Unit (service, `LocalTodayServiceTests`):** partition (Mon-only on Fri → absent from `dueToday`,
  present in `notScheduledToday`); off-schedule ordering by cue then title via the shared comparator;
  both off-schedule streak cases (Mon/Thu, today Sat: Thu completed → 3; Thu missed → 0); one-snapshot
  shape; existing due-list tests re-pointed to `.dueToday`.
- **Unit (view model, `TodayViewModelTests`):** toggle of an id not in `dueToday` persists nothing
  (inverts `toggleUnknownIdStillForwardsToService`); `load()` populates both arrays;
  `showsMissedYesterdayNudge` scans `dueToday` only.
- **Parity (`WidgetTodayParityTests`):** off-schedule habit present in `notScheduledToday` but absent
  from `WidgetSnapshotReader.snapshot`.
- **No view-level/snapshot test layer** (rejected in #152). The weekday formatter is a pure function —
  covered by a small unit test, not a view test.
- Verify per package: Today package shared scheme + Core shared scheme on the iPhone 17 sim (the
  profile `verify_command` is known-broken — build/run each package's tests directly).

## Risks & Mitigations

| Risk | Likelihood | Mitigation |
|---|---|---|
| Swapping the store read drifts the due list, breaking widget parity | Low | Filtered read *is* the as-of read `.filter(isScheduled)`; partition reuses the same predicate; parity test stays green |
| Every `TodayService` conformer must change (Preview/Stub) or build breaks | High | P1 updates `PreviewTodayService` (TodayView.swift) and `StubTodayService` (tests) in lockstep with the protocol |
| Off-schedule streak subtly differs from spec | Low | Reuses `currentStreak` unchanged; two pinned cases (3 and 0) assert the exact example |
| Empty due list + off-schedule present looks odd | Low | Out of scope (expand-when-nothing rule is the next ticket); keep `EmptyTodayState` for the due half, render section independently below |

## Out of Scope

- Making off-schedule habits completable.
- Widget changes (stays glanceable due-only; new parity test pins it).
- Missed-yesterday for off-schedule habits.
- Empty-state behaviour / expand-when-nothing-due rule (next ticket).
- A view-level snapshot-test layer (rejected in #152).

## Decisions (grilled — see grill.md)

1. **Names:** VM arrays `dueToday` / `notScheduledToday`; service `todaysSnapshot() -> TodaySnapshot { dueToday, notScheduledToday }`. (grilled)
2. **Weekday text:** locale-aware `calendar.shortWeekdaySymbols`, indexed by `Weekday.rawValue`; tests inject a fixed-locale calendar. (grilled)
3. `OffScheduleHabit` = `{ id, title, schedule, cueTime, currentStreak }` — settled by ticket (separate type, raw schedule, no completion fields).
4. Weekday-summary formatter lives in Today Presentation (view-side) — settled by ticket ("formatted by the view").
5. Comparator reuse: one shared cue-then-title helper both types call (implementation detail).
6. Muted badge: a `muted: Bool` parameter on the existing `StreakBadge` (DRY).
7. Toggle guard: in the view model on `dueToday` membership, before the persistence call — settled by ticket (inverts the VM test).
8. Empty-due layout: keep `EmptyTodayState` for the due half, render the section independently below — expand-when-nothing rule deferred (out of scope).
