# Grill: Delete a habit (permanent removal, distinct from Archive)
**Plan**: .claude/plans/98-delete-habit/plan.md   **Ticket**: #98   **Date**: 2026-07-10   **Branch**: issue/98-delete-habit

## Decisions
| # | Decision | Recommended | Chosen | Plan change |
|---|---|---|---|---|
| 1 | Which surfaces expose Delete? | Both (Today row + editor) | Both | Open Questions → decided; Phase 2 retained |
| 2 | How is the destructive Delete confirmed? | `confirmationDialog` | `confirmationDialog` | Confirmed; type-to-confirm ruled out |
| 3 | Editor layout of Delete vs Archive | Own `Section` below Archive | Own `Section` | Recorded (part of decision 1); keeps them distinct |

## Answered by the codebase (not asked)
- Store delete mechanics — `modelContext.delete` + `save` pattern already in `SwiftDataHabitStore.deleteCompletion` (`SwiftDataHabitStore.swift:81`); missing-habit path via `requireLocalHabit` (`:97`).
- Cascade of completions — `LocalHabit.completions` uses `@Relationship(deleteRule: .cascade)` (`LocalHabit.swift:17`); no manual completion deletion needed.
- Reminder cancel routing — `.archived → scheduler.cancel(habitId:)` already wired in `ViewFactory.makeReminderOnEvent()` (`ViewFactory.swift:81`); `.deleted` mirrors it.
- DI/wiring shape — `ViewFactory.archiveHabit(id:)` (`:50`) is the exact template for `deleteHabit(id:)`.
- Test patterns — store (`SwiftDataHabitStoreTests.swift:54`), service `EventRecorder` (`LocalHabitEditorServiceTests.swift:110`), VM spy (`HabitEditViewModelTests.swift:208`).

## Assumptions surfaced
- Delete is intentionally irreversible — no undo/soft-delete/trash (confirmed Out of Scope).
- Protocol change to `HabitEditorService` will break all conformers (Preview + test spy); handled in Phase 1 same-commit.
- `HabitDetail` gets no Delete surface (issue scopes to Today and/or editor).

## Still open (owner)
- None. All decisions resolved; no PM/BE/Design dependencies (local-only feature, no flags, no analytics).
