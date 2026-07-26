## Phase 1: "Not scheduled today" notice

### Goal
The editor tells the user, before they save, that the currently-selected weekday schedule leaves
the habit off today's list — in both create and edit mode.

### Acceptance criteria
- [ ] `isNotScheduledToday` is `true` when selected weekdays exclude today, `false` when they include it
- [ ] `.daily` → `false` (never shows)
- [ ] Property works in `.create` mode with no `isEditing` branch
- [ ] `HabitView` renders a "Not scheduled today" caption line iff `isNotScheduledToday`
- [ ] Covered by view-model tests only; no view-level test added
- [ ] Nothing outside `Features/Habit/` changes

### Steps
1. **Add computed property** (file: `Features/Habit/Sources/Habit/Presentation/HabitViewModel.swift:109`, size: XS) —
   `public var isNotScheduledToday: Bool { !draft.schedule.isScheduled(on: now(), calendar: calendar) }`,
   placed near `isDaily`/`toggle`. Pass the injected `calendar` explicitly (not the helper default). ·
   Add tests below.
2. **Render the notice** (file: `Features/Habit/Sources/Habit/Presentation/HabitView.swift:96`, size: XS) —
   in `scheduleSection`, after the `if !viewModel.isDaily { … }` block, add
   `if viewModel.isNotScheduledToday { Text("Not scheduled today").font(theme.fonts.caption).foregroundStyle(theme.colors.textSecondary) }`.
   View stays a dumb reader. · No view test.
3. **View-model tests** (file: `Features/Habit/Tests/HabitTests/HabitViewModelTests.swift`, size: XS) —
   beside existing schedule tests (`:45`–`:106`), add cases: excludes-today→true, includes-today→false,
   daily→false, create-mode-excludes→true, empty-selection→true. Use `makeSUT(now:calendar:)` UTC
   baseline (2024-01-01 Monday); assert the Monday baseline in a comment.

### Checkpoint
- [ ] `xcodebuild test` (workspace `DailyQuest` scheme, iPhone sim) passes — or run the Habit package tests per project convention
- [ ] All acceptance criteria above met
- [ ] Manual: open editor on a day, deselect today's weekday → line appears; select it → line gone; toggle Every day → line gone

### Depends on
none
