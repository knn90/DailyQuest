## Phase 1: Foundation — AppGroup constant + entitlement

### Goal
Establish the single-source App Group identifier in Core and grant the app target the App Group
entitlement, so later slices can open the shared container/suite. No user-visible behavior change.

### Acceptance criteria
- [ ] `AppGroup.identifier == "group.co.kndev.DailyQuest"`, plus `userDefaults` exposed from Core (public).
- [ ] App target builds & signs on the iOS 26 simulator with the new entitlement.
- [ ] No behavior change; existing tests still green.

### Steps
1. **Add `AppGroup` enum** (file: `Packages/Core/Sources/Core/Persistence/AppGroup.swift`, size: XS) —
   `public enum AppGroup`: `identifier = "group.co.kndev.DailyQuest"`;
   `userDefaults: UserDefaults` = `UserDefaults(suiteName: identifier) ?? .standard`.
   Document that `userDefaults` only *shares* data once the entitlement is present.
2. **Create entitlements file** (file: `DailyQuest/DailyQuest.entitlements`, size: XS) — plist with
   `com.apple.security.application-groups` → `[group.co.kndev.DailyQuest]`.
3. **Wire pbxproj** (file: `DailyQuest.xcodeproj/project.pbxproj`, size: S) — add
   `CODE_SIGN_ENTITLEMENTS = DailyQuest/DailyQuest.entitlements;` to the DailyQuest target's **Debug
   and Release** buildSettings; add a `PBXFileReference` for the entitlements file and list it in the
   main group so Xcode resolves the path. Keep edits minimal and UUID-consistent.

### Checkpoint
- [ ] `xcodebuild -list -workspace DailyQuest.xcworkspace` parses (pbxproj not corrupted).
- [ ] App-target build succeeds on iOS 26 simulator.
- [ ] Core package tests still green.

### Depends on
none
