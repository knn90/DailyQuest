## Phase 4: Live refresh wiring

### Goal
Completing or editing a habit in the app refreshes the widget within a reasonable delay, without
leaking WidgetKit into the feature modules.

### Acceptance criteria
- [ ] After an in-app completion toggle, `WidgetCenter.shared.reloadAllTimelines()` is called.
- [ ] After a habit create/update/archive/delete, timelines reload.
- [ ] Feature modules (`Today`, `HabitEditor`) do **not** import WidgetKit — the reload call lives in the app layer.
- [ ] A unit test proves the Today completion callback fires (insert + delete paths).

### Steps
1. **Add completion callback to Today service** (files: `Features/Today/Sources/Today/Domain/TodayService.swift`
   + `Features/Today/Sources/Today/Data/LocalTodayService.swift`, size: S) — add an optional
   `onCompletionChanged: (@Sendable () -> Void)?` to `LocalTodayService.init` (default `nil`), fired
   after `toggleCompletion` persists (both insert + delete). Mirrors the editor `onEvent` pattern; keeps
   the module WidgetKit-free. (If `TodayService` protocol needs no change, keep the callback on the concrete init only.)
2. **Wire reloads in the app layer** (file: `DailyQuest/ViewFactory.swift`, size: S) — in
   `makeTodayViewModel`, pass `onCompletionChanged: { WidgetCenter.shared.reloadAllTimelines() }`; extend
   `makeReminderOnEvent` (or wrap it) so every `HabitEditorEvent` also triggers `reloadAllTimelines()`.
   `import WidgetKit` here only. Keep calls cheap/idempotent.
3. **Test the callback** (file: `Features/Today/Tests/TodayTests/LocalTodayServiceTests.swift`, size: S) —
   inject a counting `onCompletionChanged`, toggle on then off, assert it fired twice.

### Checkpoint
- [ ] `verify_command` passes.
- [ ] Acceptance criteria above all met.
- [ ] Manual: widget on home screen; toggle a habit in-app → widget updates; edit/delete → updates.

### Depends on
Phase 2 (needs a real widget to reload)
