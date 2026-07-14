---
title: App Group + shared SwiftData/Preferences container
ticket: "#105"
status: completed
complexity: LOW
mode: auto
blockedBy: []
blocks: []
created: 2026-07-14
---

## Overview
Move the on-disk SwiftData store and shared preferences into an App Group container
(`group.co.kndev.DailyQuest`) so future out-of-process surfaces (widgets, W1 extensions) read the
same data. Single-source the group identifier in Core, switch the on-disk `ModelConfiguration` to
the group container, default the preferences suite to the shared `UserDefaults`, and route the
app's `@AppStorage` onboarding reader to that same suite.

**Grill decision (2026-07-14):** app is pre-release with no shipped users (#104). We **drop the
one-time store relocation and the `hasOnboarded` value migration** — dev/TestFlight installs are
reinstalled/re-onboarded (the #104 "wipe the dev store" precedent). This is a conscious scope cut of
the ticket's "no data loss" AC. See grill.md.

## Acceptance Criteria
- [ ] App reads/writes SwiftData from the App Group container. → Phase 1 + Phase 2
- [ ] `hasOnboarded` and any prefs read from the shared suite (incl. app `@AppStorage`). → Phase 2
- [ ] App-target build + launch on the iOS 26 simulator succeeds with the entitlement (data reads
      from the group container). → every Checkpoint
- [ ] ~~Existing users keep all habits + completions~~ — **descoped** (pre-release, no users; grill #1).

## Approach
- **Single source of truth:** new `AppGroup` enum in Core owns `identifier` and the shared
  `userDefaults` suite. Container config, prefs default, and `@AppStorage` all reference it.
- **Container:** `ModelContainerFactory.make()` on-disk path uses
  `ModelConfiguration(schema:, groupContainer: .identifier(AppGroup.identifier))` (SwiftData manages
  the group store path). Missing entitlement → `ModelContainer` init throws, caught by the existing
  `fatalError` in `DailyQuestApp` (surfaces misconfig loudly). `inMemory: true` path is **untouched**
  — all test call sites and `ViewFactory.preview` keep compiling and passing unchanged.
- **No relocation / no schema migration** (per #104: the store *move* was never a `SchemaMigrationPlan`
  concern). Fresh installs write straight into the group container.
- **Prefs:** `UserDefaultsPreferencesStore` default suite becomes `AppGroup.userDefaults`;
  `RootCoordinator`'s `@AppStorage` gets `store: AppGroup.userDefaults`. The injectable
  `init(defaults:)` is preserved so `PreferencesStoreTests` keeps working. No value carry-over.
- **Entitlement:** new `DailyQuest.entitlements` + `CODE_SIGN_ENTITLEMENTS` in both build configs.
  Simulator builds don't require provisioning for App Groups, so verification stays green.

## Phases
Vertical slices in dependency order. Phase 1 is the thin shared foundation Phase 2 needs.

1. **Foundation** — `AppGroup` constant + entitlement wiring. (`phase-1-foundation.md`)
2. **Point store + preferences at the group container** — container config, prefs default, `@AppStorage`. (`phase-2-wire.md`)

## File Changes (Summary Table)
| File | Module | Type | Change | Owner |
|---|---|---|---|---|
| `Packages/Core/Sources/Core/Persistence/AppGroup.swift` | Core | new | `identifier` + `userDefaults` | dev-1 |
| `DailyQuest/DailyQuest.entitlements` | App | new | `com.apple.security.application-groups` = [`group.co.kndev.DailyQuest`] | dev-1 |
| `DailyQuest.xcodeproj/project.pbxproj` | App | modify (generated) | `CODE_SIGN_ENTITLEMENTS` (Debug+Release) + file ref in main group | dev-1 |
| `Packages/Core/Sources/Core/Persistence/ModelContainerFactory.swift` | Core | modify | on-disk path → `groupContainer: .identifier(AppGroup.identifier)` | dev-1 |
| `Packages/Core/Sources/Core/Persistence/PreferencesStore.swift` | Core | modify | default suite = `AppGroup.userDefaults` | dev-1 |
| `DailyQuest/RootCoordinator.swift` | App | modify | `@AppStorage(..., store: AppGroup.userDefaults)` | dev-1 |
| `Packages/Core/Tests/CoreTests/Persistence/PreferencesStoreTests.swift` | CoreTests | modify | assert default init targets the shared suite (injected) | dev-1 |

## Feature Flag
n/a (`feature_flags: none`).

## Testing Strategy
- **Unit (Swift Testing, CoreTests):** existing `PreferencesStoreTests` already round-trips an
  injected suite — extend lightly to assert the shared-suite default path. The container
  `groupContainer:` path can't be exercised without the entitlement, so it's covered by build+launch,
  not a unit test. Relocation test removed (relocation dropped).
- **Build verification:** app-target build + launch on the iOS 26 simulator confirms the entitlement
  + pbxproj edit are valid, the container opens against the group container, and habits/onboarding
  still work.
- No snapshot/UI tests (`accessibility_ids: none`, no new UI).
- **Run command (per project note — profile `verify_command` is broken):** Core package tests via
  the per-package shared scheme on an iPhone 17 simulator; plus an app-target simulator build+launch.

## Risks & Mitigations
| Risk | Likelihood | Mitigation |
|---|---|---|
| Hand-edit corrupts `project.pbxproj` | Med | Minimal targeted edits (2 build settings + 1 file ref); `xcodebuild -list` then build to verify |
| `@AppStorage` still reads `.standard` → diverges from Core store | Med | Explicit `store: AppGroup.userDefaults` in `RootCoordinator` — a required, called-out step |
| Missing entitlement → container init throws at launch | Low | Entitlement lands in Phase 1 before use; the throw is loud (existing `fatalError`), not silent |
| Device build needs the group registered on the developer portal | Med | Out of scope — simulator verification only; note for whoever does a device/TestFlight build |
| Orphaned dev store after the switch (no relocation) | Accepted | Intended per grill #1 — reinstall the dev/TestFlight app |

## Out of Scope
- Store relocation + `hasOnboarded` value migration (grill #1 — descoped, pre-release).
- Widget/extension targets and their entitlements (ticket W1).
- `VersionedSchema` / `SchemaMigrationPlan` baseline (#104 pre-release convention).
- Registering the App Group on the Apple Developer portal / device provisioning; CloudKit.

## Open Questions
_All resolved at grill (2026-07-14) — see grill.md._
1. Store relocation → **dropped** (pre-release, no users).
2. Container config → **`groupContainer: .identifier`** (minimal; SwiftData manages the path).
3. Missing-entitlement behavior → **let `ModelContainer` init throw** (caught by existing `fatalError`).
4. `hasOnboarded` value migration → **dropped** (consistent with #1; suite switch only).
5. App Group id casing → **`group.co.kndev.DailyQuest`** (matches bundle id).
