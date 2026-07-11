## Phase 2: Delete from Habit editor

### Goal
A user editing a habit can permanently delete it from within the editor sheet, after confirming.
Reuses the Phase 1 service path; on success the sheet closes and Today reloads.

### Acceptance criteria
- [ ] `HabitEditViewModel.delete()` forwards the id to `service.delete(id:)` in edit mode and returns `true`; no-op returning `false` in create mode.
- [ ] `HabitEditView` shows a destructive **Delete** control (edit mode only) that presents a `confirmationDialog`; confirming deletes then calls `onClose()`.
- [ ] Delete is visually/semantically distinct from Archive (separate section).

### Steps
1. **ViewModel `delete()`** (file: `Features/HabitEditor/Sources/HabitEditor/Presentation/HabitEditViewModel.swift:159`, size: XS) —
   mirror `archive()`: `guard case .edit(let id) = mode else { return false }`; `try await service.delete(id: id)`; return `true`, `catch { return false }`.
2. **ViewModel tests** (file: `Features/HabitEditor/Tests/HabitEditorTests/HabitEditViewModelTests.swift:230`, size: XS) —
   `deleteForwardsId` (edit mode → `service.deletedIds == [id]`, returns true) and `deleteNoOpInCreate` (create mode → empty, returns false). Add `deletedIds`/`deleteError` to the existing spy service (already updated in Phase 1 with a `delete` stub — extend it to record).
3. **Editor Delete section + confirmation** (file: `Features/HabitEditor/Sources/HabitEditor/Presentation/HabitEditView.swift:22,78`, size: S) —
   add `@State private var confirmingDelete = false`. In edit mode, after `archiveSection`, add a `deleteSection`:
   `Section { Button("Delete habit", systemImage: "trash", role: .destructive) { confirmingDelete = true } }`. Attach
   `.confirmationDialog("Delete this habit?", isPresented: $confirmingDelete, titleVisibility: .visible) { Button("Delete", role: .destructive) { delete() }; Button("Cancel", role: .cancel) {} } message: { Text("This permanently removes the habit and its history. This can't be undone.") }`.
   Add a private `delete()` mirroring `archive()`: `Task { if await viewModel.delete() { onClose() } }`.

### Checkpoint
- [ ] `xcodebuild test -workspace DailyQuest.xcworkspace -scheme DailyQuest -destination 'platform=iOS Simulator,name=iPhone 16'` passes.
- [ ] All Phase 2 acceptance criteria met.
- [ ] Manual: open editor on a habit → Delete → confirm → sheet closes, row gone from Today.

### Depends on
Phase 1 (`HabitEditorService.delete(id:)` must exist).
