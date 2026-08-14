---
title: Today screen reads correctly when nothing is due
ticket: "#157"
status: completed
complexity: LOW
mode: auto
blockedBy: []
blocks: []
created: 2026-07-26
---

## Overview

The Today screen currently shows one large empty state ("Nothing scheduled today") whenever the
due list is empty — even when off-schedule habits exist below a collapsed disclosure, stranding
the user on an empty title above hidden habits. This moves the show/hide/expand rules onto the
`TodayViewModel` as tested computed properties, retitles the genuinely-empty state to "No habits
yet", adds an inline "Nothing due today" line for the nothing-due-but-habits-exist case, and makes
the off-schedule section start expanded exactly when the due list is empty.

## Acceptance Criteria

- [ ] Every row of the state matrix renders as described (full empty / inline line / list; section hidden/expanded/collapsed)
- [ ] Section is hidden — not empty-headered — when there are no off-schedule habits
- [ ] Section starts expanded when the due list is empty, collapsed when it isn't
- [ ] A deliberate collapse survives an unrelated reload; completing a habit does not close the section
- [ ] When the derived expansion value flips, the section follows it
- [ ] Empty-state title reads "No habits yet"; subtitle and placement unchanged
- [ ] Each rule is a computed property on the view model, covered across the matrix in view-model tests
- [ ] Section header is one accessibility element; each off-schedule row is one combined element

## Approach

One vertical slice — the whole change lives in one feature module (`Features/Today`) and is small
enough that splitting it would only add merge overhead. **VM first (TDD the computed props across
the matrix), then wire the view to read those booleans.** The view keeps ownership of the
expansion `@State` but seeds/re-seeds it from a VM-derived value via `onChange(initial: true)` —
this is the "view owns it, VM can interrupt" design the ticket requires, and the only mechanism
that satisfies both rejected-alternative failures (completion toggle must not slam the section
shut; editing your last due habit off today must expand it).

### Computed properties (all pure functions of `dueToday` + `notScheduledToday`)

| Property | Definition | Drives |
|---|---|---|
| `showsFullEmptyState` | `dueToday.isEmpty && notScheduledToday.isEmpty` | large "No habits yet" state |
| `showsNothingDueLine` | `dueToday.isEmpty && !notScheduledToday.isEmpty` | inline "Nothing due today" line |
| `showsOffScheduleSection` | `!notScheduledToday.isEmpty` | whether the section renders at all |
| `offScheduleStartsExpanded` | `dueToday.isEmpty` | derived seed for the disclosure |

`showsFullEmptyState` and `showsNothingDueLine` are mutually exclusive and together cover the
`dueToday.isEmpty` case; the `else` branch is the due list.

### View wiring

```swift
// body
if viewModel.showsFullEmptyState {
    EmptyTodayState().padding(.top, theme.spacing.lg)
} else if viewModel.showsNothingDueLine {
    NothingDueTodayLine()
} else {
    LazyVStack { /* due rows — unchanged */ }
}
if viewModel.showsOffScheduleSection {
    OffScheduleSection(habits:, isExpanded: $offScheduleExpanded, onSelect:)
}
```

```swift
// seed once on appearance, re-seed only when the derived value flips
.onChange(of: viewModel.offScheduleStartsExpanded, initial: true) { _, expanded in
    offScheduleExpanded = expanded
}
```

## Phases

Single phase — see `phase-1-empty-state-matrix.md`.

## File Changes (Summary Table)

| File | Module | Type | Change | Owner |
|---|---|---|---|---|
| `Features/Today/Sources/Today/Presentation/TodayViewModel.swift` | Today | edit | Add 4 computed props | - |
| `Features/Today/Sources/Today/Presentation/TodayView.swift` | Today | edit | Read booleans; retitle empty state; add inline line; seed expansion via `onChange(initial:)`; fix header a11y label | - |
| `Features/Today/Tests/TodayTests/TodayViewModelTests.swift` | Today | edit | Matrix tests for the 4 computed props | - |

## Feature Flag

n/a — `feature_flags: none` in profile.

## Testing Strategy

- **Unit (Swift Testing, `TodayViewModelTests`)** — the state matrix as computed-prop assertions:
  4 states × the relevant booleans, plus `offScheduleStartsExpanded` true/false. Reuse the
  existing `StubTodayService` + `makeHabit`/`makeOffScheduleHabit` helpers.
- **No view-level test layer** (ticket: "The view becomes a dumb reader of booleans… No view-level
  test layer is created"). Expansion-across-reloads behaviour is verified at the VM level via
  `offScheduleStartsExpanded` flipping; the view's `onChange(initial:)` seeding is a
  standard-SwiftUI mechanism not unit-tested here.
- **Verify:** package tests via the Today scheme on an iOS 26 simulator (profile's workspace
  `verify_command` is known-broken per project memory — use the per-package scheme).

## Risks & Mitigations

| Risk | Likelihood | Mitigation |
|---|---|---|
| `onChange(initial: true)` re-seeds on every reload, clobbering a manual collapse | Med | The derived value only *changes* when `dueToday.isEmpty` flips; `onChange` fires only on change (plus once initial), so a same-state reload leaves manual state intact. Covered by the two rejected-alternative failure cases in the ticket. |
| Header a11y reworded in a way that conflicts with the due-row "Edit X" convention | Low | Keep the off-schedule row label as-is (already one combined element); only adjust the header count wording to "N habits" if grill confirms. |
| Widget parity test (`WidgetTodayParityTests`) breaks | Low | This change is Today-view-only; snapshot type unchanged. Run full package tests. |

## Out of Scope

- Persisting expand/collapse across launches (rejected in #148).
- Auto-expanding once everything is completed.
- A "(0)" header / disabled section.
- Per-row "not scheduled today" suffixes.
- Reworking all three copy strings as a set.
- Reusing the full empty state with a hidden CTA for the nothing-due case.

## Decisions (grilled 2026-07-26 — see grill.md)

- **Disclosure impl** → **Keep the current custom Button** header. It's already one a11y element,
  already keeps collapsed children out of the a11y tree, and already announces expanded/collapsed
  via `accessibilityValue`. "Native disclosure" in the ticket is illustrative; a `DisclosureGroup`
  switch is unnecessary scope.
- **Header a11y wording** → change label to **"Not scheduled today, {n} habits"** (pluralized:
  "1 habit" / "N habits"), keep the existing `accessibilityValue` for expanded/collapsed.
- **Off-schedule row label** → **leave as-is**. Already one combined element (satisfies the AC);
  dropping the "Edit" prefix would diverge from the due-row edit-button convention.
