# Coding Standards

The rules code in this repo follows. Reviewers check changes against this doc; `DESIGN.md` is the authority for anything visual, and `CONTEXT.md` for naming domain concepts.

## Package layout

- `Packages/Core`: the shared kernel. `Domain/` (Habit, Schedule, streak math), `Persistence/` (SwiftData `@Model` types and the store), `UI/` (shared views and `DesignSystem/`), `Widget/`, `Helpers/`.
- `Features/<Name>` (Habit, Today, Onboarding, Reminders): one SPM package per feature, each depending on Core alone.
- `DailyQuest/`: the app target and composition root (`DailyQuestApp`, `RootCoordinator`, `MainTabView`, `ViewFactory`). `DailyQuestWidget/` depends on Core alone.
- Inside a feature, `Sources/<Name>/` splits into:
  - `Domain/`: the feature's protocols and models.
  - `Data/`: Core-backed implementations (`Local…Service`) and system-framework adapters.
  - `Presentation/`: views, view models, formatters (only in features with UI).
- Anything used across modules is `public`; everything else stays internal or `private`.

## Swift 6 concurrency

- Strict concurrency, zero warnings. Production types are checked `Sendable`. The exception is a non-Sendable framework type or callback wrapped in `@unchecked Sendable` / `nonisolated(unsafe)`, with a comment saying why it's safe. Test doubles may use `@unchecked Sendable` guarded by a lock.
- SwiftData stays inside `SwiftDataHabitStore`, a `@ModelActor` actor. `@Model` types (`LocalHabit`, `LocalHabitCompletion`) stay inside it; the store returns `Sendable` domain structs.
- Domain models are `Equatable, Sendable` structs or enums.
- Service protocols are `Sendable` with `async` / `async throws` methods; implementations are structs.
- Unstructured concurrency lives at the edges: `Task {}` in view actions and callbacks, `.task {}` for view-lifetime work, structured `async` everywhere else.
- Services and domain logic take time as input: `now: @escaping @Sendable () -> Date = Date.init` and `calendar: Calendar = .current`.

## MVVM-C and dependency injection

- View models: `@MainActor @Observable public final class`, state as `public private(set) var`, dependencies as `private let` injected through `init`.
- Views: `@MainActor public struct`. A screen that owns its view model holds it as `@State private var viewModel` (set via `State(initialValue:)` in `init`); a view handed a parent's view model holds `@Bindable var viewModel`. Split large screens into `private struct` subviews in the same file.
- Navigation is closures: views take `onAddHabit`, `onSelectHabit`, `onClose` and similar, with `{}` defaults. `RootCoordinator` and `MainTabView` own routes and present them.
- `ViewFactory` is the only composition root. It builds the store, services and view models with constructor injection. When one feature needs another's capability, the feature declares a protocol and `ViewFactory` adapts it with a private struct (e.g. `OnboardingReminders`).
- Every dependency arrives through `init`. Framework singletons (`WidgetCenter.shared`, `UNUserNotificationCenter`) are touched only in the app/widget targets or a feature's `Data/` adapter.

## Errors

- The store throws typed errors (e.g. `StoreError.habitNotFound`).
- View models catch failures and turn them into state or a `@discardableResult` `Bool`.
- `fatalError` is reserved for unrecoverable app setup.

## UI

Follow `DESIGN.md`. In short:

- Every colour, font, spacing, radius and opacity comes from `@Environment(\.theme)` tokens (`theme.spacing.md`, `theme.fonts.body`).
- Text-style fonts, so Dynamic Type works.
- Cards use `.cardSurface()`. Corners are `.continuous`. Surfaces are flat.
- Tap targets are at least 44×44 pt on the control's own frame, with `contentShape(Rectangle())`.
- Interactive rows combine accessibility (`.accessibilityElement(children: .combine)`); icon-only buttons get an accessibility label.
- New tokens are registered in `DesignSystemCatalog`.

## Naming and style

- Use `CONTEXT.md` terms in type, method and test names.
- One file per type, named after the type. Extensions go in `Type+Topic.swift`. View files may also hold their private subviews and previews.
- Code explains itself; a `///` doc comment on public API says *why* when the code can't.
- `// MARK: -` sparingly in source.

## Tests

- Swift Testing: `import Testing`, `@Suite`, `@Test`, `#expect`, `#require`.
- `@Suite("<TypeName>")` on a `struct <TypeName>Tests` (`@MainActor` when testing view models).
- `@Test("sentence describing the behaviour") func camelCaseName()`.
- The subject is `sut`, built by a `makeSUT(...)` helper under `// MARK: - Helpers`.
- Arrange / act / assert, separated by blank lines.
- Test doubles are `private final class`es in the test file that uses them, named by role: `Stub…`, `Spy…`, `Fake…`.
- Test behaviour through each type's API, via `@testable import`: view models against stubbed services, `Local…Service` against a real in-memory store (`ModelContainerFactory.make(inMemory: true)`).
- Deterministic time: a fixed Gregorian calendar in UTC, fixed `Date(timeIntervalSince1970:)` values passed through `now:`.
- In CoreTests, check reference types for retain cycles with `trackForMemoryLeaks`.

## Verifying a change

Run each package's tests, then build the app scheme, on the iPhone 17 simulator:

```bash
for p in Packages/Core Features/Today Features/Habit Features/Onboarding Features/Reminders; do
  (cd "$p" && xcodebuild test -scheme "$(basename "$p")" -destination 'platform=iOS Simulator,name=iPhone 17') || exit 1
done
xcodebuild build -workspace DailyQuest.xcworkspace -scheme DailyQuest -destination 'platform=iOS Simulator,name=iPhone 17'
```
