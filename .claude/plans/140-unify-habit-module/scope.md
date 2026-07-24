# Scout Report: Merge HabitDetail + HabitEditor → `Habit` module (#140)

**Branch**: issue/140-unify-habit-module   **Agents**: 2

## Modules to merge (both structurally identical: dep on Core only, no cross-dep)

### HabitDetail — `Features/HabitDetail/`
- `Package.swift` — product/target `HabitDetail`, dep `Core` (`../../Packages/Core`), iOS 18, swift-tools 6.2, `.v6`
- `Sources/HabitDetail/Domain/HabitDetailService.swift:6` — `public protocol HabitDetailService: Sendable`; `habit(id:) async -> Habit?`, `completions(forHabitId:from:to:) async -> [HabitCompletion]` (**async, non-throwing**)
- `Sources/HabitDetail/Domain/HeatmapDataPoint.swift:5` — `public struct HeatmapDataPoint: Identifiable, Equatable, Sendable` (date, intensity, isScheduled)
- `Sources/HabitDetail/Data/LocalHabitDetailService.swift:6` — `public struct LocalHabitDetailService: HabitDetailService`; `init(store: SwiftDataHabitStore, calendar: .current)`; per-day dedup of completions
- `Sources/HabitDetail/Presentation/HabitDetailViewModel.swift:5` — `@MainActor @Observable public final class`; read-only, keyed by `habitId`; `init(habitId:service:calendar:now:streakCalculator:)`; `load() async` computes title/identity/currentStreak/bestStreak/weeklyCompletionPercent/heatmapPoints (`weekColumns=18`). **No Mode.**
- `Sources/HabitDetail/Presentation/HabitDetailView.swift:5` — `public struct HabitDetailView`; `init(viewModel:)`; renders identity + statsRow (3 StatTiles) + "Last 18 weeks" heatmap; `#if DEBUG PreviewHabitDetailService`
- `Sources/HabitDetail/Presentation/HeatmapView.swift:7` — `@MainActor struct HeatmapView` (**internal**, not public); `let points:`
- Tests (Swift Testing): `HabitDetailViewModelTests.swift` (`@Suite @MainActor`, stub `StubHabitDetailService`), `LocalHabitDetailServiceTests.swift` (`@Suite`, real in-memory `SwiftDataHabitStore`)

### HabitEditor — `Features/HabitEditor/`
- `Package.swift` — product/target `HabitEditor`, dep `Core`, identical shape to HabitDetail
- `Sources/HabitEditor/Domain/HabitEditorService.swift:4` — `public protocol HabitEditorService: Sendable`; `fetch(id:) async throws -> Habit?`, `@discardableResult create(_:) async throws -> Habit`, `update(_:) async throws`, `archive(id:) async throws`, `delete(id:) async throws` (**async, throwing, event-emitting**)
- `Sources/HabitEditor/Domain/HabitDraft.swift:4` — `public struct HabitDraft: Equatable, Sendable`; `titleMaxLength=80`; computed `validationErrors`/`isValid`
- `Sources/HabitEditor/Domain/HabitValidationError.swift:3` — `public enum` `.emptyTitle/.titleTooLong/.noWeekdaySelected`
- `Sources/HabitEditor/Domain/HabitEditorEvent.swift:6` — `public enum` `.created(Habit)/.updated(Habit)/.archived(UUID)/.deleted(UUID)`
- `Sources/HabitEditor/Data/LocalHabitEditorService.swift:4` — `public struct LocalHabitEditorService`; `init(store:now:makeID:onEvent:)`; create validates→insert→emit, etc.
- `Sources/HabitEditor/Presentation/HabitEditViewModel.swift:5` — `@MainActor @Observable public final class`; nested `enum Mode: Equatable, Sendable { case create; case edit(UUID) }`; state `draft/isLoading/isSaving`; `init(mode:service:)`; `load()` (edit only), `save()->Bool`, `archive()->Bool`, `delete()->Bool`; form-binding accessors
- `Sources/HabitEditor/Presentation/HabitEditView.swift:5` — `public struct HabitEditView`; `@Bindable`; `init(viewModel:onClose:)`; Form with archive/delete sections when `isEditing`; private `WeekdayPicker`; `#if DEBUG PreviewHabitEditorService`
- Tests (Swift Testing): `HabitEditViewModelTests.swift` (`@Suite @MainActor`, stub `StubHabitEditorService`), `HabitDraftTests.swift` (free `@Test`s), `LocalHabitEditorServiceTests.swift` (`@Suite`, real store, `EventRecorder`)

## Integration points (blast radius — tiny)
- `DailyQuest/ViewFactory.swift:2-3` — `import HabitDetail` / `import HabitEditor`
  - `:42-54` `makeHabitEditView(mode: HabitEditViewModel.Mode, onClose:) -> some View` → builds `LocalHabitEditorService(store:onEvent: makeHabitEditorOnEvent())` + `HabitEditView(viewModel: HabitEditViewModel(mode:service:), onClose:)`
  - `:56-62` `archiveHabit(id:) async` → `LocalHabitEditorService(...).archive`
  - `:64-70` `deleteHabit(id:) async` → `LocalHabitEditorService(...).delete`
  - `:89-103` `makeHabitEditorOnEvent() -> @Sendable (HabitEditorEvent) -> Void` (reminders + widget reload)
  - `:105-108` `makeHabitDetailView(habitId:) -> some View` → `LocalHabitDetailService(store:)` + `HabitDetailView(viewModel: HabitDetailViewModel(habitId:service:))`
- `DailyQuest/MainTabView.swift:1` — `import HabitEditor`
  - `:23` `@State selectedHabitId: UUID?`; `:34` Add→`route=EditorRoute(.create)`; `:35` Edit→`route=EditorRoute(.edit(id))`; `:36-47` archive/delete→`viewFactory.*Habit` then `load()`; `:48` select→`selectedHabitId`; `:50-52` `.navigationDestination(item: $selectedHabitId){ makeHabitDetailView }`; `:54-56` `.sheet(item:$route, onDismiss:{ load() }){ makeHabitEditView }`; `:60-63` `EditorRoute` wraps `HabitEditViewModel.Mode`
- `Features/Today/Sources/Today/Presentation/TodayView.swift` — closures only (imports neither): `:65` Add, `:131-139` chevron→`onSelect`, `:151-155` contextMenu Edit/Archive/Delete, `:156-165` delete confirm
- `TodayViewModel.swift` — **no** detail/editor nav state; nothing to repoint
- `RootCoordinator.swift` — no import of either module (only uses `ViewFactory`)
- `DailyQuest.xcodeproj/project.pbxproj` (manually managed): `:18-19` PBXBuildFile, `:73-74` Frameworks phase, `:154-155` packageProductDependencies, `:214-215`+`:239-245` XCLocalSwiftPackageReference, `:266-272` XCSwiftPackageProductDependency — all name `HabitEditor`/`HabitDetail`
- Test `@testable import` to repoint → `Habit`: 5 files (2 HabitDetailTests, 3 HabitEditorTests, all at line 4)

## Patterns Observed
- State: `@MainActor @Observable final class` VMs; services `Sendable`, injected via init; DI in `ViewFactory`.
- Navigation: today uses a `route`/`selectedHabitId` in `MainTabView.TodayTab`; sheet + navigationDestination.
- Tests: Swift Testing (`import Testing`, `@Suite`/`@Test`); real in-memory `SwiftDataHabitStore` for service tests; hand-rolled stubs for VM tests.

## Unresolved Questions / hazards (for plan + grill)
1. **Module-name vs type-name collision**: `Core` already declares a `Habit` type (`Packages/Core/Sources/Core/Domain/Habit.swift`). A module *also* named `Habit` can create ambiguity (`Habit.foo` reads as module-qualified). Confirm this compiles cleanly or mitigate.
2. **Merged VM shape**: ticket wants ONE `HabitViewModel` with a single `load()` populating both edit draft AND progress (streaks/weekly%/heatmap) from one fetch, with `Mode` nested. Two service protocols kept (detail non-throwing read + editor throwing write) composed behind it. Need to decide how `load()` reconciles the two services' fetches and error semantics (detail swallows, editor throws).
3. **pbxproj surgery**: replace two local package refs/products with one `Habit`; delete two old dirs. Manual pbxproj — must edit carefully (5 ref clusters).
4. **Today wiring**: remove `navigationDestination` detail push + `selectedHabitId`; chevron/Add both open unified sheet; strip Edit from context menu (Archive/Delete stay); glyph stays `chevron.right`; keep `.sheet(onDismiss:){ load() }` unconditional.
5. Shared test helper `day(_:)` (base `1_704_067_200`, UTC gregorian) duplicated — consolidate in merged `HabitTests`.
6. Packages currently target iOS 18 (not v26 as profile notes imply) — keep iOS 18 for the merged package to match siblings unless told otherwise.
