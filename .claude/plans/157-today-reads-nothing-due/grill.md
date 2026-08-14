# Grill: Today screen reads correctly when nothing is due

**Plan**: .claude/plans/157-today-reads-nothing-due/plan.md   **Ticket**: #157   **Date**: 2026-07-26   **Branch**: feat/157-today-reads-nothing-due

## Decisions

| # | Decision | Recommended | Chosen | Plan change |
|---|---|---|---|---|
| 1 | Disclosure implementation | Keep custom Button | Keep custom Button | Open Q removed; header stays a Button, only wording changes |
| 2 | Header a11y wording | "N habits" pluralized, row unchanged | Same | Phase-1 step 3 fixed to "Not scheduled today, {n} habits" |

## Answered by the codebase (not asked)

- **Off-schedule row is one combined element** — already true: `TodayView.swift:295` sets
  `.accessibilityLabel` on the row `Button`. AC satisfied without change.
- **Collapsed children out of the a11y tree** — already true: children rendered only
  `if isExpanded` (`TodayView.swift:244`). AC satisfied without change.
- **Header announces expanded/collapsed** — already true via `accessibilityValue`
  (`TodayView.swift:241`).
- **Expansion "view owns, VM interrupts" mechanism** — resolved to `onChange(of:initial:true)`
  in the plan Approach; the only mechanism satisfying both rejected-alternative failure cases.
- **Computed-prop definitions** — fully determined by the ticket's state matrix; no ambiguity.
- **Feature flag / migration / security** — n/a (`feature_flags: none`, local-only app, no
  high-rigor domains).

## Assumptions surfaced

- The ticket's illustrative a11y strings ("4 habits", "Read, Mon, Thu at 6:30 AM, streak 3,
  button") are *examples*, not literal contracts — the binding requirements are the ACs
  ("one accessibility element" / "one combined element"), which the current code already meets.

## Still open (owner)

- None.
