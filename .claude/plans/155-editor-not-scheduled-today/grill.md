# Grill: Editor says when a habit isn't scheduled today

**Plan**: .claude/plans/155-editor-not-scheduled-today/plan.md   **Ticket**: #155   **Date**: 2026-07-26   **Branch**: issue/155-editor-not-scheduled-today

## Decisions
| # | Decision | Recommended | Chosen | Plan change |
|---|---|---|---|---|
| 1 | How the notice renders (placement + visual weight) | Secondary caption, in-section | Secondary caption, in-section | Decisions §2 fixed to caption/`textSecondary` row inside `Section("Schedule")` after picker/error |

## Answered by the codebase / ticket (not asked)
- **Exact wording** = `"Not scheduled today"` — named verbatim in the ticket body.
- **Local literal vs shared constant** → local literal. AC "Nothing outside the Habit feature changes" forbids a Core constant; the Today off-schedule header (#147) is not on `main` (scope.md §Unresolved, confirmed by scout: string absent from source).
- **Reuse `Schedule.isScheduled(on:calendar:)`** — `Packages/Core/Sources/Core/Domain/Schedule+Scheduled.swift:6`; `.daily`→true, `.weekdays`→weekday match. New property is its negation for today.
- **Time source** — injected `calendar` + `now` closure already on the VM (`HabitViewModel.swift:31–32`); no `Date()`/`Calendar.current`.
- **Property name** — `isNotScheduledToday` (bikeshed; no competing convention in the file).
- **Empty selection shows the line** — accepted per ticket Notes; falls out of the stateless rule, not special-cased.

## Assumptions surfaced
- Ticket's "same wording as the Today section header" is **forward-looking** — that header doesn't exist yet. The editor defines the wording first; if #147 later lands a shared header, dedup is a follow-up, out of scope here.
- The notice only ever appears when `!isDaily` (daily → `isScheduled` true), so an in-`Section` row after the `if !isDaily` block is sufficient — no separate placement for the daily case needed.

## Still open (owner)
- None.
