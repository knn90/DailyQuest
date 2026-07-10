## Phase 1: Delete from Today list (end-to-end)

### Goal
A user can permanently delete a habit from the Today list via the row context menu, after confirming.
The habit and all its completions are erased, and any pending reminder is cancelled.

### Acceptance criteria
- [ ] `SwiftDataHabitStore.delete(id:)` removes the habit; deleting a missing id throws `StoreError.habitNotFound`.
- [ ] After delete, no `LocalHabitCompletion` rows for that habit remain (cascade verified directly).
- [ ] `LocalHabitEditorService.delete(id:)` removes the habit and emits `HabitEditorEvent.deleted(id)`.
- [ ] `ViewFactory.deleteHabit(id:)` deletes and the `.deleted` event triggers `scheduler.cancel(habitId:)`.
- [ ] Today row context menu shows a destructive **Delete** item that presents a `confirmationDialog`; confirming removes the row.

### Steps
1. **Add `delete(id:)` to the store** (file: `Packages/Core/Sources/Core/Persistence/SwiftDataHabitStore.swift:39`, size: XS) —
   `let local = try requireLocalHabit(id: id); modelContext.delete(local); try modelContext.save()`. Mirrors `archive`/`deleteCompletion` pattern.
2. **Store tests** (file: `Packages/Core/Tests/CoreTests/Persistence/SwiftDataHabitStoreTests.swift:73`, size: XS) —
   `deleteRemovesHabitAndCascadesCompletions`: insert habit + 2 completions, `delete(id:)`, assert `fetchHabit == nil` and
   `try context.fetch(FetchDescriptor<LocalHabitCompletion>()).isEmpty`. `deleteMissingHabit`: expect `StoreError.habitNotFound`.
   (May need a small helper to reach a `ModelContext` for the raw completion fetch — reuse `ModelContainerFactory.make(inMemory:)`.)
3. **Add `.deleted(UUID)` event** (file: `Features/HabitEditor/Sources/HabitEditor/Domain/HabitEditorEvent.swift:9`, size: XS) —
   add `case deleted(UUID)` after `archived`.
4. **Add `delete(id:)` to service protocol + impl** (file: `Features/HabitEditor/Sources/HabitEditor/Domain/HabitEditorService.swift:9` + `Data/LocalHabitEditorService.swift:53`, size: S) —
   protocol: `func delete(id: UUID) async throws`; impl: `try await store.delete(id: id); onEvent(.deleted(id))`. Update the `PreviewHabitEditorService` conformer in `HabitEditView.swift:161` and the test spy in `HabitEditViewModelTests.swift:255` with `delete` stubs (compiler will flag).
5. **Service test** (file: `Features/HabitEditor/Tests/HabitEditorTests/LocalHabitEditorServiceTests.swift:130`, size: XS) —
   `deleteEmitsEventAndRemoves`: create then delete, assert `recorder.events == [.created(habit), .deleted(habit.id)]` and habit absent; `deleteThrowsForMissingHabit`.
6. **ViewFactory wiring + reminder cancel** (file: `DailyQuest/ViewFactory.swift:56` + `:81`, size: S) —
   add `func deleteHabit(id:)` mirroring `archiveHabit(id:)` (build `LocalHabitEditorService` with `makeReminderOnEvent()`, `try? await service.delete(id:)`); in `makeReminderOnEvent()` add `case let .deleted(id): await scheduler.cancel(habitId: id)`.
7. **Today context menu + confirmation** (file: `Features/Today/Sources/Today/Presentation/TodayView.swift:10,17,44,121`, size: M) —
   add `onDeleteHabit: (TodayHabit) -> Void` to `TodayView.init` and plumb into `TodayHabitRow` (new `onDelete` closure). In `TodayHabitRow`: add `@State private var confirmingDelete = false`; context-menu `Button("Delete", systemImage: "trash", role: .destructive) { confirmingDelete = true }`; attach `.confirmationDialog("Delete this habit?", isPresented: $confirmingDelete, titleVisibility: .visible) { Button("Delete", role: .destructive, action: onDelete); Button("Cancel", role: .cancel) {} } message: { Text("This permanently removes the habit and its history. This can't be undone.") }`. Update the `#Preview` + `PreviewTodayService` if init signature requires it (defaulted closure keeps previews compiling).
8. **MainTabView wiring** (file: `DailyQuest/MainTabView.swift:42`, size: XS) —
   add `onDeleteHabit: { habit in Task { await viewFactory.deleteHabit(id: habit.id); await viewModel.load() } }`.

### Checkpoint
- [ ] `xcodebuild test -workspace DailyQuest.xcworkspace -scheme DailyQuest -destination 'platform=iOS Simulator,name=iPhone 16'` passes.
- [ ] All Phase 1 acceptance criteria met.
- [ ] Manual: Today → long-press row → Delete → confirm → row disappears; a reminder-bearing habit stops firing.

### Depends on
none
