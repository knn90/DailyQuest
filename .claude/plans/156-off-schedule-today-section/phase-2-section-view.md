## Phase 2: "Not scheduled today" section

### Goal
Render a collapsible "Not scheduled today" section below the due list: off-schedule rows that reach the
editor in one tap, distinguished by treatment (dashed border, secondary title, muted streak badge, no
check, no context menu).

### Acceptance criteria
- [ ] AC1 Off-schedule habit appears in the section and taps through to the editor
- [ ] AC2 Section collapsed on first appearance, header shows a count, state not persisted (no preferences key)
- [ ] AC3 Off-schedule rows have no completion affordance and no context menu
- [ ] AC4 Rows show the weekday summary, cue time appended when set (`Mon, Thu · 6:30 AM`, or `Sat`)
- [ ] AC5 Streak badge muted (grey, not green), hidden when zero

### Steps
1. **Weekday-summary formatter** (file: `Features/Today/Sources/Today/Presentation/WeekdaySummaryFormatter.swift`, size: XS)
   — pure function/type: `Schedule` → `String`. `.weekdays(set)` → weekdays sorted by `rawValue`,
   joined with `, ` using `calendar.shortWeekdaySymbols` (locale-aware; example `Mon, Thu`).
   `.daily` → `"Every day"` (unreachable for off-schedule, handled defensively). Add a small unit test
   (pure, not a view test). Cue-time append (` · 6:30 AM`) stays in the row using the existing
   `date.formatted(date:.omitted, time:.shortened)` helper.
2. **Muted streak badge** (file: `Features/Today/Sources/Today/Presentation/TodayView.swift`, size: XS)
   — add a `muted: Bool = false` parameter to `StreakBadge`; when muted use a grey fill/foreground
   (theme `textSecondary`) instead of `checkFill`/`textPrimary`. Reuse the `> 0` hide rule at the call site.
3. **Off-schedule row** (file: `Features/Today/Sources/Today/Presentation/TodayView.swift`, size: S)
   — `OffScheduleHabitRow(habit: OffScheduleHabit, onSelect: () -> Void)`: same card geometry but a
   **dashed** border (`RoundedRectangle(...).stroke(style: StrokeStyle(lineWidth: 1, dash: [4]))`),
   title in `textSecondary`, **no `CheckIcon`**, the whole row is one tap target (`Button(action: onSelect)`
   over the full card), subtitle = `WeekdaySummaryFormatter` + optional cue-time suffix, muted
   `StreakBadge` when `currentStreak > 0`, trailing `chevron.right`. **No `.contextMenu`, no delete dialog.**
   Accessibility: single button labelled with title + schedule summary.
4. **Collapsible section** (file: `Features/Today/Sources/Today/Presentation/TodayView.swift`, size: S)
   — `@State private var offScheduleExpanded = false` (collapsed default, not persisted). Below the due
   list, when `!viewModel.notScheduledToday.isEmpty`, render a header button "Not scheduled today" with a
   count (`viewModel.notScheduledToday.count`) and a disclosure chevron toggling `offScheduleExpanded`;
   when expanded, a `LazyVStack` of `OffScheduleHabitRow`. Keep the existing `EmptyTodayState`/due-list
   branch untouched above it (empty-due layout is out of scope).
5. **View callback + app wiring** (files: `.../TodayView.swift` + `DailyQuest/MainTabView.swift`, size: S)
   — add `onSelectOffScheduleHabit: (OffScheduleHabit) -> Void = { _ in }` to `TodayView.init`; the row's
   `onSelect` calls it. In `MainTabView`, wire `onSelectOffScheduleHabit: { route = HabitRoute(mode: .edit($0.id)) }`.
6. **Preview** (file: `.../TodayView.swift`, size: XS) — extend `PreviewTodayService` to return a
   `TodaySnapshot` with a couple of `OffScheduleHabit`s so the section renders in previews.

### Checkpoint
- [ ] Today package tests pass; app target builds
- [ ] Acceptance criteria above all met
- [ ] Manual (simulator): section appears collapsed with a count; expanding shows dashed, secondary,
      check-less rows with weekday-summary subtitles and muted badges; tapping a row opens the editor;
      no context menu on long-press

### Depends on
Phase 1.
