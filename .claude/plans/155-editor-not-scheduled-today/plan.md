---
title: Editor says when a habit isn't scheduled today
ticket: "#155"
status: completed
complexity: LOW
mode: auto
blockedBy: []
blocks: []
created: 2026-07-26
---

## Overview
When the habit editor's currently-selected weekday schedule excludes **today**, show a
"Not scheduled today" line beneath the Schedule section. The rule is **stateless** — a pure
function of `draft.schedule` (no pre-edit schedule held or diffed) — so it works identically in
create and edit mode and can't get the moved-back-and-forth case wrong. Entirely inside the
Habit feature; reuses Core's `Schedule.isScheduled(on:calendar:)` and the view model's already
injected `calendar` + `now` closure.

## Acceptance Criteria
- [ ] A weekday selection excluding today shows the line
- [ ] A weekday selection including today shows **no** line
- [ ] A daily schedule shows **no** line
- [ ] The line appears in create mode as well as edit mode — no `isEditing` check
- [ ] The rule is a computed property on the view model, covered by view-model tests; no view-level test added
- [ ] Nothing outside the Habit feature changes

## Approach
Add one computed property to `HabitViewModel` — the negation of the existing Core helper applied
to "today":

```swift
/// True when the selected schedule does not include today (view shows a "Not scheduled today"
/// notice). Stateless — pure function of the current draft schedule.
public var isNotScheduledToday: Bool {
    !draft.schedule.isScheduled(on: now(), calendar: calendar)
}
```

`HabitView.scheduleSection` reads it and renders a caption line. No new state, no diffing, no
mode branching. `Schedule.isScheduled` already returns `true` for `.daily` and matches the
weekday component for `.weekdays`, so daily → no line and an empty selection → line (truthful;
accepted per ticket, not special-cased). Time comes from the injected `now`/`calendar`, keeping
the property deterministic under test.

**Why negate the Core helper rather than write new weekday math (DRY):** `isScheduled(on:calendar:)`
is the exact same predicate the store/Today use to decide membership, so the editor's notice
stays consistent with wherever the habit actually lands.

## Phases

### Phase 1 — "Not scheduled today" notice (single vertical slice)
See per-phase detail below. VM property → view reader → view-model tests, app green.

## File Changes (Summary Table)
| File | Module | Type | Change | Owner |
|---|---|---|---|---|
| `Features/Habit/Sources/Habit/Presentation/HabitViewModel.swift` | Habit | edit | Add `isNotScheduledToday` computed property (~5 LoC) near `isDaily`/`toggle` (`:85`–`:109`) | - |
| `Features/Habit/Sources/Habit/Presentation/HabitView.swift` | Habit | edit | Render caption line in `scheduleSection` (`:96`) when `viewModel.isNotScheduledToday` | - |
| `Features/Habit/Tests/HabitTests/HabitViewModelTests.swift` | Habit | edit | Add view-model tests for excludes/includes-today, daily, create-mode, empty selection | - |

## Feature Flag
n/a (`feature_flags: none`)

## Testing Strategy
- **Unit (view-model, Swift Testing):** in `HabitViewModelTests.swift`, using existing
  `makeSUT(mode:now:calendar:)` with the UTC gregorian calendar + fixed `now`. The default `now`
  (2024-01-01) is a **Monday** in UTC — note `makeSUT` shifts `now` by +43,200s (noon), still
  Monday. Cases:
  - weekdays excluding today (e.g. select Tuesday only, today=Monday) → `isNotScheduledToday == true`
  - weekdays including today (select Monday) → `false`
  - `.daily` (default) → `false`
  - **create mode** excluding today → `true` (guards the "no `isEditing` check" AC)
  - empty weekday selection → `true` (documents the accepted truthful-notice behavior)
- **No view/snapshot/UI test** — AC explicitly forbids a view-level test.

## Risks & Mitigations
| Risk | Likelihood | Mitigation |
|---|---|---|
| Test weekday reasoning wrong (calendar/timezone/noon shift) | Med | Use existing UTC `calendar` + `day()` helper; assert the Monday baseline explicitly in a comment |
| `isScheduled` default `calendar: .current` used instead of injected calendar | Low | Pass `calendar:` explicitly in the property; covered by a fixed-calendar test |

## Out of Scope
- Next-due horizon ("Next due Thursday") — rejected in #149.
- Any mirror-case confirmation (habit edited *into* today) — no line, no toast.
- Any Today-screen change (toasts/banners/scroll) and any editor event / sheet result type.

## Decisions (grilled — see grill.md)
1. **Wording & source** — hardcode a local `"Not scheduled today"` literal inside the Habit
   feature. No shared constant: a Core constant would violate the "nothing outside Habit changes"
   AC, and the Today two-section header (#147) isn't landed. Settled by ticket + AC.
2. **Styling / placement** — caption font, `theme.colors.textSecondary`, rendered as a row **inside**
   the `Section("Schedule")` after the weekday picker / empty-selection error label. Informational
   tone, distinct from the red `.error` validation label.
3. **Property name** — `isNotScheduledToday`.
