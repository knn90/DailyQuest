## Phase 2: Point store + preferences at the group container

### Goal
The on-disk SwiftData store opens inside the App Group container, and both the Core preferences
store and the app's `@AppStorage` onboarding reader use the shared suite. In-memory call sites
unchanged.

### Acceptance criteria
- [ ] On-disk `ModelContainerFactory.make()` opens the container with `groupContainer: .identifier(AppGroup.identifier)`.
- [ ] `make(inMemory: true)` behavior unchanged — all existing test/preview call sites compile & pass.
- [ ] `UserDefaultsPreferencesStore()` defaults to `AppGroup.userDefaults`; injectable `init(defaults:)` preserved.
- [ ] `RootCoordinator`'s `@AppStorage(OnboardingFlag.key)` reads the shared suite (not `.standard`).

### Steps
1. **Container → group** (file:
   `Packages/Core/Sources/Core/Persistence/ModelContainerFactory.swift:25`, size: XS) — `inMemory`
   branch unchanged. On-disk branch: `ModelConfiguration(schema:, isStoredInMemoryOnly: false,
   groupContainer: .identifier(AppGroup.identifier))`. Keep the pre-release migration comment block.
2. **Prefs default suite** (file:
   `Packages/Core/Sources/Core/Persistence/PreferencesStore.swift:19`, size: XS) — change
   `init(defaults: UserDefaults = .standard)` → `= AppGroup.userDefaults`. Keep `Key.hasOnboarded`
   and the injectable init.
3. **Route @AppStorage to the suite** (file: `DailyQuest/RootCoordinator.swift:10`, size: XS) —
   `@AppStorage(OnboardingFlag.key, store: AppGroup.userDefaults) private var hasOnboarded`. Point
   the two `#Preview` blocks' `UserDefaults` writes at `AppGroup.userDefaults` too, so previews match
   the reader.
4. **Prefs test** (file: `Packages/Core/Tests/CoreTests/Persistence/PreferencesStoreTests.swift`,
   size: XS) — existing tests inject a scratch suite and already pass; add one assertion that the
   default-init store round-trips against an injected shared-style suite. (The `groupContainer:`
   container path needs the entitlement, so it's covered by the app build+launch, not a unit test.)

### Checkpoint
- [ ] Core package tests green (prefs + existing persistence tests).
- [ ] App-target build + launch succeeds on iOS 26 simulator; habits load and onboarding gates correctly.
- [ ] Acceptance criteria above all met.

### Depends on
Phase 1
