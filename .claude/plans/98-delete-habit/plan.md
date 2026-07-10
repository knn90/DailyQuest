---
title: Delete a habit (permanent removal, distinct from Archive)
ticket: "#98"
status: completed
complexity: LOW
mode: auto
blockedBy: []
blocks: []
created: 2026-07-10
---

## Overview
Add a permanent **Delete** action for habits, distinct from the existing non-destructive **Archive**.
Delete removes the `LocalHabit` and — via the existing `@Relationship(deleteRule: .cascade)` — all its
completions, cancels any pending reminder, and is gated behind an irreversible-action confirmation.
It mirrors the Archive flow end-to-end (store → editor service → event → ViewFactory → reminder → UI).

## Acceptance Criteria
- [ ] AC1 — A habit can be permanently deleted from the Today list. (Phase 1)
- [ ] AC2 — A habit can be permanently deleted from the Habit editor. (Phase 2)
- [ ] AC3 — Deleting removes the habit **and all its completions** from the store; no orphaned `LocalHabitCompletion` rows. (Phase 1)
- [ ] AC4 — A confirmation prompt appears before deletion on every surface. (Phase 1, Phase 2)
- [ ] AC5 — Any pending reminder notification for the habit is cancelled. (Phase 1)
- [ ] AC6 — Unit test covers `SwiftDataHabitStore.delete(id:)` incl. cascade of completions + missing-habit error. (Phase 1)

## Approach
Mirror Archive exactly — it is the proven template (see `scope.md`). Archive routes the Today row's
context-menu callback through the app shell (`MainTabView`) into the **HabitEditor** service
(`LocalHabitEditorService`) via `ViewFactory`, emits a `HabitEditorEvent` that the ViewFactory maps to
the reminder scheduler. Delete adds a parallel path: `store.delete(id:)`, a `.deleted(UUID)` event,
`service.delete(id:)`, `ViewFactory.deleteHabit(id:)`, `.deleted → scheduler.cancel(habitId:)`, plus a
Delete context-menu item and an editor Delete section — each gated by `confirmationDialog`.

The cascade is already configured on the model (`LocalHabit.completions` uses `.cascade`), so
`modelContext.delete(local)` erases completions automatically — the store test proves it.

## Phases
1. **Delete from Today list (end-to-end)** — store + event + service + ViewFactory + reminder cancel + Today context menu + confirmation. Delivers AC1, AC3, AC4 (Today), AC5, AC6.
2. **Delete from Habit editor** — `HabitEditViewModel.delete()` + editor Delete section + confirmation. Delivers AC2, AC4 (editor). Depends on Phase 1's `service.delete(id:)`.

## File Changes (Summary Table)
| File | Module | Type | Change | Owner |
|---|---|---|---|---|
| `Packages/Core/Sources/Core/Persistence/SwiftDataHabitStore.swift` | Core | edit | add `delete(id:)` (fetch → `modelContext.delete` → save) | - |
| `Packages/Core/Tests/CoreTests/Persistence/SwiftDataHabitStoreTests.swift` | Core | edit | tests: delete cascades completions; delete missing throws | - |
| `Features/HabitEditor/Sources/HabitEditor/Domain/HabitEditorEvent.swift` | HabitEditor | edit | add `case deleted(UUID)` | - |
| `Features/HabitEditor/Sources/HabitEditor/Domain/HabitEditorService.swift` | HabitEditor | edit | add `func delete(id:) async throws` | - |
| `Features/HabitEditor/Sources/HabitEditor/Data/LocalHabitEditorService.swift` | HabitEditor | edit | impl `delete(id:)` → `store.delete` + `onEvent(.deleted(id))` | - |
| `Features/HabitEditor/Tests/HabitEditorTests/LocalHabitEditorServiceTests.swift` | HabitEditor | edit | test: delete emits `.deleted` + removes habit; missing throws | - |
| `DailyQuest/ViewFactory.swift` | app | edit | add `deleteHabit(id:)`; map `.deleted → scheduler.cancel` | - |
| `Features/Today/Sources/Today/Presentation/TodayView.swift` | Today | edit | `onDeleteHabit` callback + Delete menu item + `confirmationDialog` | - |
| `DailyQuest/MainTabView.swift` | app | edit | wire `onDeleteHabit` → `viewFactory.deleteHabit` + reload | - |
| `Features/HabitEditor/Sources/HabitEditor/Presentation/HabitEditViewModel.swift` | HabitEditor | edit | add `delete()` mirroring `archive()` | - |
| `Features/HabitEditor/Sources/HabitEditor/Presentation/HabitEditView.swift` | HabitEditor | edit | Delete section + `confirmationDialog`; update preview conformer | - |
| `Features/HabitEditor/Tests/HabitEditorTests/HabitEditViewModelTests.swift` | HabitEditor | edit | tests: delete forwards id (edit) / no-op (create); update spy | - |

**Note — protocol conformers to update** when `HabitEditorService` gains `delete(id:)`:
`LocalHabitEditorService`, `PreviewHabitEditorService` (`HabitEditView.swift:161`), and the test spy in
`HabitEditViewModelTests.swift:255`. Compiler will flag each — add a `delete(id:)` stub to every one.

## Feature Flag
n/a (`feature_flags: none`).

## Testing Strategy
- **Unit (Core)** — `SwiftDataHabitStore.delete(id:)`: (a) inserts habit + ≥2 completions, deletes, asserts
  `fetchHabit == nil` **and** zero `LocalHabitCompletion` rows remain (fetch the model directly via a
  `FetchDescriptor<LocalHabitCompletion>` on a `@testable` context to prove no orphans); (b) deleting a
  missing id throws `StoreError.habitNotFound`.
- **Unit (HabitEditor service)** — `delete(id:)` emits `.deleted(id)` (via `EventRecorder`) and the habit
  no longer appears in active results; missing id throws.
- **Unit (HabitEditor VM)** — `delete()` forwards id in edit mode, no-ops in create mode (mirror archive tests).
- **Manual** — Today row → Delete → confirm → row disappears; editor → Delete → confirm → sheet closes, row gone;
  a habit with a set reminder no longer fires (reminder cancelled).
- No snapshot/UI tests (none in repo; `accessibility_ids: none`).

## Risks & Mitigations
| Risk | Likelihood | Mitigation |
|---|---|---|
| Adding `delete` to `HabitEditorService` breaks all conformers (build fails) | High (expected) | Update every conformer in the same phase (list above); build is the gate. |
| Cascade doesn't actually erase completions (misconfigured rule) | Low | Test (a) asserts zero `LocalHabitCompletion` rows directly, not just habit absence. |
| Accidental deletion (irreversible) | Med | `confirmationDialog` with destructive-role Delete + Cancel on every surface. |
| User confuses Delete with Archive | Med | Distinct labels/icons (`trash`, role `.destructive`) + separate editor section; copy states "can't be undone". |

## Out of Scope
- Undo / soft-delete / trash bin (Delete is intentionally irreversible).
- A Delete surface in `HabitDetail` (issue asks only for Today and/or editor).
- Bulk delete / "delete all archived" management screen.

## Decisions (grilled 2026-07-10)
- **Editor surface** — DECIDED: keep **both** surfaces (Today row + editor section) for Archive parity/discoverability. Phase 2 stays.
- **Editor layout** — DECIDED: Delete gets its **own `Section`** below Archive (keeps the two visually/semantically distinct).
- **Confirmation UI** — DECIDED: `confirmationDialog` (per the issue) — destructive Delete + Cancel, message "can't be undone". No type-to-confirm friction.
