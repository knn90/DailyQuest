# Scout Report: Delete a habit (mirror of Archive)

**Branch**: issue/98-delete-habit

## The Archive flow (the template Delete must mirror)

Archive is NOT routed through a Today service. The Today row fires a callback that the app shell
routes into the **HabitEditor** service. Full chain:

1. **UI trigger** — `TodayView` context menu `Button("Archive", role: .destructive, action: onArchive)`
   → `Features/Today/Sources/Today/Presentation/TodayView.swift:123` (callback `onArchiveHabit` plumbed via init:10,17,23,44).
2. **App shell** — `MainTabView` `onArchiveHabit` closure → `await viewFactory.archiveHabit(id:)` then `viewModel.load()`
   → `DailyQuest/MainTabView.swift:36`.
3. **ViewFactory** — `archiveHabit(id:)` builds a `LocalHabitEditorService` and calls `service.archive(id:)`
   → `DailyQuest/ViewFactory.swift:50`. Reminder wiring via `makeReminderOnEvent()` maps `.archived(id)` → `scheduler.cancel(habitId:)` at `ViewFactory.swift:81`.
4. **Service protocol** — `HabitEditorService.archive(id:)` → `Features/HabitEditor/Sources/HabitEditor/Domain/HabitEditorService.swift:9`.
5. **Service impl** — `LocalHabitEditorService.archive(id:)` → `store.archive(id:at:)` + `onEvent(.archived(id))`
   → `Features/HabitEditor/Sources/HabitEditor/Data/LocalHabitEditorService.swift:50`.
6. **Event** — `HabitEditorEvent.archived(UUID)` → `Features/HabitEditor/Sources/HabitEditor/Domain/HabitEditorEvent.swift:9`.
7. **Store** — `SwiftDataHabitStore.archive(id:at:)` sets `archivedAt`, saves
   → `Packages/Core/Sources/Core/Persistence/SwiftDataHabitStore.swift:35`.
8. **Editor UI (secondary surface)** — `HabitEditView.archiveSection` (edit mode only) → `viewModel.archive()`
   → `Features/HabitEditor/Sources/HabitEditor/Presentation/HabitEditView.swift:78`, `HabitEditViewModel.archive()` at `HabitEditViewModel.swift:151`.

## Delete-relevant Core facts
- `LocalHabit.completions` uses `@Relationship(deleteRule: .cascade, inverse: \LocalHabitCompletion.habit)`
  → `Packages/Core/Sources/Core/Persistence/LocalHabit.swift:17`. Deleting the `LocalHabit` cascades completions automatically.
- `requireLocalHabit(id:)` throws `StoreError.habitNotFound` when absent → `SwiftDataHabitStore.swift:97`.
- `modelContext.delete(_:)` + `save()` pattern already used in `deleteCompletion` → `SwiftDataHabitStore.swift:81`.

## Reminders
- `scheduler.cancel(habitId:)` → `Features/Reminders/Sources/Reminders/Domain/ReminderScheduler.swift:23`. Already invoked for `.archived`.

## Tests (patterns to mirror)
- `Packages/Core/Tests/CoreTests/Persistence/SwiftDataHabitStoreTests.swift` — `makeStore()` uses `ModelContainerFactory.make(inMemory: true)`; `archiveHidesHabit`/`archiveMissingHabit` at :54/:66.
- `Features/HabitEditor/Tests/HabitEditorTests/LocalHabitEditorServiceTests.swift` — `EventRecorder` asserts emitted events (`recorder.events == [.created, .archived]`) at :110.
- `Features/HabitEditor/Tests/HabitEditorTests/HabitEditViewModelTests.swift` — spy `service.archivedIds`, `archiveForwardsId`/`archiveNoOpInCreate` at :208.

## Patterns Observed
- MVVM-C, `@Observable` @MainActor ViewModels, `Sendable` services, manual DI in `ViewFactory`.
- SwiftData confined to `Core`; features talk to protocol services only.
- Destructive editor events flow through `HabitEditorEvent` → reminder scheduler.

## Open decisions for the plan
- **Confirmation placement**: Today row context menu (`confirmationDialog`) vs HabitEditView vs both.
- **Where Delete lives**: issue says "context menu and/or editor" — pick primary surface.
- **Verifying no orphaned completions** in the store test (fetch `LocalHabitCompletion` count post-delete).
