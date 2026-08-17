## Phase 1: Empty-state matrix on Today

### Goal
The Today screen reads sensibly in every empty/partial state: a genuinely-empty account shows
"No habits yet"; a nothing-due-but-habits-exist account shows a small inline line above an
*expanded* off-schedule section; the section never renders an empty header.

### Acceptance criteria
- [ ] `showsFullEmptyState`, `showsNothingDueLine`, `showsOffScheduleSection`,
      `offScheduleStartsExpanded` exist on `TodayViewModel` and match the matrix
- [ ] Empty-state title is "No habits yet"; subtitle "Add a habit to start a streak." unchanged
- [ ] Inline "Nothing due today — enjoy the rest day." shown only when due-empty & off-schedule exist
- [ ] Off-schedule section hidden when `notScheduledToday` is empty
- [ ] `offScheduleExpanded` seeded from `offScheduleStartsExpanded` on first appearance and re-seeded
      only when it flips (view `onChange(of:initial:)`)
- [ ] Header is one a11y element; off-schedule row is one combined element

### Steps
1. **Add computed properties to the view model** (file: `Features/Today/Sources/Today/Presentation/TodayViewModel.swift:10`, size: XS)
   — add `showsFullEmptyState`, `showsNothingDueLine`, `showsOffScheduleSection`,
   `offScheduleStartsExpanded` alongside `showsMissedYesterdayNudge`. Pure functions of the two
   lists. **Test first**: extend `TodayViewModelTests` with a matrix covering all four states
   (no habits / nothing-due+off / due+no-off / due+off) asserting each boolean, plus
   `offScheduleStartsExpanded` == `dueToday.isEmpty`.

2. **Wire the view to the booleans** (file: `Features/Today/Sources/Today/Presentation/TodayView.swift:42`, size: S)
   — replace `if dueToday.isEmpty { EmptyTodayState } else { list }` with the three-way
   `showsFullEmptyState` / `showsNothingDueLine` / else-list; gate the section on
   `showsOffScheduleSection`. Add `.onChange(of: viewModel.offScheduleStartsExpanded, initial: true)`
   to seed `offScheduleExpanded`. Retitle `EmptyTodayState` to "No habits yet". Add a
   `NothingDueTodayLine` subview (secondary caption/body, centered, no CTA) rendering
   "Nothing due today — enjoy the rest day." Update `#Preview`s to cover the nothing-due state.

3. **A11y header label** (file: `Features/Today/Sources/Today/Presentation/TodayView.swift:240`, size: XS)
   — change header label to "Not scheduled today, {n} habits" (pluralized: "1 habit"/"N habits"),
   keep `accessibilityValue` for expanded/collapsed. Keep the custom Button (no DisclosureGroup).
   Off-schedule row label unchanged (already one combined element). No change to due-row a11y.

### Checkpoint
- [ ] Today package tests pass (per-package scheme, iPhone 17 sim — workspace verify_command is broken)
- [ ] All acceptance criteria above met
- [ ] Manual: preview each matrix state renders as specified

### Depends on
none
