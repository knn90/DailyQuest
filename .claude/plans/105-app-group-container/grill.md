# Grill: App Group + shared SwiftData/Preferences container

**Plan**: .claude/plans/105-app-group-container/plan.md   **Ticket**: #105   **Date**: 2026-07-14   **Branch**: issue/105-app-group-container

## Decisions
| # | Decision | Recommended | Chosen | Plan change |
|---|---|---|---|---|
| 1 | Keep the one-time store relocation given no shipped users? | Keep minimal relocation | **Drop relocation entirely** | Removed `StoreRelocator` + test; Phase 2 (store) collapsed into the wire slice; "no data loss" AC descoped; `AppGroup.storeURL`/`legacyStoreURL` removed |
| 2 | App Group id casing | `group.co.kndev.DailyQuest` | **`group.co.kndev.DailyQuest`** | Locked as the single identifier |

## Decided without asking (≥95% from code/ticket/#104)
- **Container config** → `groupContainer: .identifier` (idiomatic, minimal; SwiftData manages the store path). `ModelContainerFactory.swift:25`.
- **Missing-entitlement behavior** → let `ModelContainer` init throw; the existing `fatalError` in `DailyQuestApp.swift:15` surfaces it loudly. No extra guard needed.
- **`hasOnboarded` value migration** → dropped for consistency with decision #1 (it was the prefs-side parallel of the store relocation). The suite *switch* remains; only the value carry-over is cut. A dev re-onboards once.

## Assumptions surfaced (now explicit)
- `RootCoordinator` `@AppStorage` defaults to `UserDefaults.standard`; without an explicit `store:` it would silently diverge from the Core preferences store. Now a required step (Phase 2, step 3).
- The App Group store *move* is a manual file operation, never a `SchemaMigrationPlan` concern (per #104 report) — moot now that relocation is dropped, but recorded so the two aren't conflated later.
- Simulator builds do not require App Group provisioning; device/TestFlight builds do (portal registration) — out of scope.

## Still open (owner)
- **App Group registration on the Apple Developer portal** (owner: whoever runs the first device/TestFlight build). Not needed for simulator verification; the W1 extension work will force it.
