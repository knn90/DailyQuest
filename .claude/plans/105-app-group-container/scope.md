# Scope — #105 App Group + shared SwiftData/Preferences container

**Ticket**: #105 (chore, p1) · **Base**: main · **Branch**: issue/105-app-group-container
**Depends on**: #104 (migration baseline — already merged, direct/pre-release convention)

## App facts
- Bundle id: `co.kndev.DailyQuest` · Automatic signing · no DEVELOPMENT_TEAM pinned · no entitlements file yet.
- App Group id → `group.co.kndev.DailyQuest` (reverse-DNS of bundle id).
- Pre-release app, **no shipped users** (per #104 report §"app is pre-release"). "Data-loss-safe relocation" is insurance against dev/TestFlight stores, not a real user base.

## Touch points (verified)
| Area | File / line | Change |
|---|---|---|
| Entitlements | *new* `DailyQuest/DailyQuest.entitlements` + pbxproj `CODE_SIGN_ENTITLEMENTS` | add `com.apple.security.application-groups` = [`group.co.kndev.DailyQuest`] |
| SwiftData container | `Packages/Core/Sources/Core/Persistence/ModelContainerFactory.swift:25` | `make()` builds `ModelConfiguration(..., groupContainer: .identifier(...))` for the on-disk path |
| Container call site | `DailyQuest/DailyQuestApp.swift:10` | unchanged signature (group id owned by Core) |
| Preferences | `Packages/Core/Sources/Core/Persistence/PreferencesStore.swift:19` | default `UserDefaults(suiteName:)` instead of `.standard` |
| @AppStorage reader | `DailyQuest/RootCoordinator.swift:10` | **must** pass `store: UserDefaults(suiteName:)` or it keeps reading `.standard` and diverges from the store |
| Prefs construction | `DailyQuest/ViewFactory.swift:27` | inherits new default suite |
| Relocation | Core (new helper) called before container init | one-time move of `default.store`(+`-wal`/`-shm`) into group container, guarded by a flag, verify-then-delete |
| Test | `Packages/Core/Tests/CoreTests/Persistence/` (Swift Testing) | seed pre-move store → relocate → assert data intact |

## Call sites that must keep compiling (in-memory, unaffected)
- `ViewFactory.swift:119`, all `*Tests` using `ModelContainerFactory.make(inMemory: true)` — the group container only applies to the on-disk path.
- `PreferencesStoreTests.swift` injects its own `UserDefaults(suiteName:)` — keep the injectable init.

## Shared group-container identifier — single source of truth
Introduce one constant (e.g. `AppGroup.identifier = "group.co.kndev.DailyQuest"`) in Core, used by the container config, the preferences suite, and `@AppStorage`. Avoid three string literals drifting.

## Open decisions (for grill)
1. Is the relocation logic in-scope given no shipped users? (ticket says yes; #104 flags as premature)
2. `@AppStorage` store wiring — confirm approach (explicit `store:` param).
3. Relocation ownership — Core helper vs app-side, and where it runs relative to container init.
4. Entitlements + pbxproj hand-edit risk (generated file) — how to verify it builds/signs locally.
