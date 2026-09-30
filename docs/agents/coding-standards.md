# Coding Standards

The rules code in this repo follows. Reviewers check changes against this doc; `DESIGN.md` is the authority for anything visual, and `CONTEXT.md` for naming domain concepts.

## Package layout

- `Packages/Core`: the shared kernel. `Domain/` (Habit, Schedule, streak math), `Persistence/` (SwiftData `@Model` types and the store), `UI/` (shared views and `DesignSystem/`), `Widget/`, `Helpers/`.
- `Features/<Name>` (Habit, Today, Onboarding, Reminders): one SPM package per feature, each depending **only on Core**. Features never import each other.
- `DailyQuest/`: the app target and composition root (`DailyQuestApp`, `RootCoordinator`, `MainTabView`, `ViewFactory`). `DailyQuestWidget/` depends only on Core.
- Every package: `swift-tools-version: 6.2`, `platforms: [.iOS(.v18)]`, `swiftLanguageModes: [.v6]`.
- Inside a feature, `Sources/<Name>/` splits into:
  - `Domain/`: the feature's protocols and models.
  - `Data/`: Core-backed implementations (`Local…Service`) and system-framework adapters.
  - `Presentation/`: views, view models, formatters (only in features with UI).
- Anything used across modules is `public`; everything else stays internal or `private`.

## Swift 6 concurrency

- Strict concurrency, no warnings. In production code, don't reach for `@unchecked Sendable` or `nonisolated(unsafe)`; the rare exception wraps a framework callback and carries a comment saying why it's safe. Test doubles may use `@unchecked Sendable` guarded by a lock.
- SwiftData stays inside `SwiftDataHabitStore`, a `@ModelActor` actor. `@Model` types (`LocalHabit`, `LocalHabitCompletion`) never leave it; the store returns `Sendable` domain structs.
- Domain models are `Equatable, Sendable` structs or enums.
- Service protocols are `Sendable` with `async` / `async throws` methods; implementations are structs.
- `Task {}` only at the edges: view actions and callbacks. Use `.task {}` for view-lifetime work. No `Task.detached`.
- Inject time: `now: @escaping @Sendable () -> Date = Date.init` and `calendar: Calendar = .current`. Never call `Date()` or `Calendar.current` deep inside logic.

## MVVM-C and dependency injection

- View models: `@MainActor @Observable public final class`, state as `public private(set) var`, dependencies as `private let` injected through `init`.
- Views: `@MainActor public struct`. A screen that owns its view model holds it as `@State private var viewModel` (set via `State(initialValue:)` in `init`); a view handed a parent's view model holds `@Bindable var viewModel`. Split large screens into `private struct` subviews in the same file rather than computed properties.
- Navigation is closures, not view-model knowledge: views take `onAddHabit`, `onSelectHabit`, `onClose` and similar, with `{}` defaults. `RootCoordinator` and `MainTabView` own routes and present them.
- `ViewFactory` is the only composition root. It builds the store, services and view models with constructor injection. When one feature needs another's capability, the feature declares a protocol and `ViewFactory` adapts it with a private struct (e.g. `OnboardingReminders`).
- No app-defined singletons or service locators, and no services passed through the SwiftUI environment. Framework singletons (`WidgetCenter.shared`, `UNUserNotificationCenter`) are touched only in the app/widget targets or a feature's `Data/` adapter.

## Errors

- The store throws typed errors (e.g. `StoreError.habitNotFound`).
- View models catch and turn failures into state or a `@discardableResult` `Bool`; they don't rethrow into views.
- `fatalError` only for unrecoverable app setup.

## UI

Follow `DESIGN.md`. In short:

- Read tokens from `@Environment(\.theme)`: `theme.spacing`, `theme.fonts`, `theme.colors`, `theme.radius`, `theme.opacities`. No hex colours, raw point sizes or ad-hoc spacing at call sites.
- Text-style fonts only, so Dynamic Type works.
- Cards use `.cardSurface()`. Corners are `.continuous`. No shadows or gradients.
- Tap targets are at least 44×44 pt on the control's own frame, with `contentShape(Rectangle())`.
- Interactive rows combine accessibility (`.accessibilityElement(children: .combine)`); icon-only buttons get an accessibility label.
- New tokens are registered in `DesignSystemCatalog`.

## Naming and style

- Use `CONTEXT.md` terms in type, method and test names.
- One file per type, named after the type. Extensions go in `Type+Topic.swift`. View files may also hold their private subviews and previews.
- Code should explain itself. Use `///` doc comments on public API only when the *why* isn't obvious; no comments that restate the code.
- `// MARK: -` sparingly in source.

## Tests

- Swift Testing only (`import Testing`, `@Suite`, `@Test`, `#expect`, `#require`). No XCTest.
- Tests live in the package's `<Name>Tests` target, never in the app target.
- `@Suite("<TypeName>")` on a `struct <TypeName>Tests` (`@MainActor` when testing view models).
- `@Test("sentence describing the behaviour") func camelCaseName()`.
- The subject is `sut`, built by a `makeSUT(...)` helper under `// MARK: - Helpers`.
- Arrange / act / assert, separated by blank lines.
- Test doubles are `private final class`es in the test file that uses them, named by role: `Stub…`, `Spy…`, `Fake…`.
- Test through the public interface: view models against stubbed services, `Local*Service` against a real in-memory store (`ModelContainerFactory.make(inMemory: true)`).
- Deterministic time: a fixed Gregorian calendar in UTC, fixed `Date(timeIntervalSince1970:)` values passed through `now:`.
- For reference types that could retain cycles, use `trackForMemoryLeaks` (CoreTests helper).

## Verifying a change

Run each package's tests, then build the app scheme, on the iPhone 17 simulator:

```bash
for p in Packages/Core Features/Today Features/Habit Features/Onboarding Features/Reminders; do
  (cd "$p" && xcodebuild test -scheme "$(basename "$p")" -destination 'platform=iOS Simulator,name=iPhone 17') || exit 1
done
xcodebuild build -workspace DailyQuest.xcworkspace -scheme DailyQuest -destination 'platform=iOS Simulator,name=iPhone 17'
```
