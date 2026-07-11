## Phase 1: Foundation — DesignSystem API + assets + forwarders

### Goal
Ship the complete `DesignSystem` token API (Color/Font/Spacing/Radius) plus new color assets, a preview catalog, and token tests — while legacy `dq*` forwarders keep all 4 unmigrated features compiling. Nothing visually changes yet.

### Acceptance criteria
- [ ] `DesignSystem.Color/.Font/.Spacing/.Radius` compile and expose the full spec in plan.md.
- [ ] `DQError` colorset exists with light + dark variants; `error` ≈ system red. (`success`/`warning` deferred.)
- [ ] `CheckBadge` lives under `Core/UI/DesignSystem/` and uses `DesignSystem.*` internally.
- [ ] Legacy `Color.dq*`, `Font.dq*`, `DQSpacing.*` still resolve (via `DesignSystem+Deprecated.swift` forwarders) — features compile unchanged.
- [ ] `DesignSystemCatalog` `#Preview` renders swatches, type ramp, spacing + radius specimens.
- [ ] `DesignSystemTests` asserts Spacing/Radius raw values and Color/Font accessor resolution.

### Steps
1. **Create namespace + token files** (file: `Core/UI/DesignSystem/DesignSystem.swift` + `+Color`/`+Font`/`+Spacing`/`+Radius.swift`, size: M) — `public enum DesignSystem {}` with nested `Color`/`Font`/`Spacing`/`Radius` enums per plan spec. **Fully-qualify `SwiftUI.Color`/`SwiftUI.Font`** inside the enums to dodge the name clash. `accent` and `textPrimary` both map to the `DQPrimary` asset (semantic aliases).
2. **Add color asset** (file: `Core/Resources/Assets.xcassets/DQError.colorset/Contents.json`, size: XS) — mirror the existing colorset JSON shape (universal + `luminosity: dark` appearance). DQError ≈ system red in light + dark. (`success`/`warning` deferred to first use.)
3. **Move + rewire CheckBadge** (file: `Core/UI/DesignSystem/CheckBadge.swift`, size: S) — move from `UI/CheckBadge.swift`; replace its internal `Color.dq*`/`Font.dq*` with `DesignSystem.*`.
4. **Add catalog preview** (file: `Core/UI/DesignSystem/DesignSystemCatalog.swift`, size: S) — `#if DEBUG` `#Preview` showing every color swatch, the type ramp, and spacing/radius specimens. Not shipped in release UI.
5. **Convert legacy files → forwarders** (file: delete `UI/Colors.swift`,`Typography.swift`,`Spacing.swift`; add `Core/UI/DesignSystem/DesignSystem+Deprecated.swift`, size: M) — one file with plain forwarders: `Color.dqPrimary = DesignSystem.Color.textPrimary`, `Font.dqTitle = DesignSystem.Font.title`, `enum DQSpacing { xSmall = DesignSystem.Spacing.xs … }`, etc. Plain (non-`@available`) to avoid warnings-as-errors; the Phase 3 grep is the straggler net. This replaces the old definitions so no symbol is defined twice.
6. **Add token tests** (file: `Core/Tests/CoreTests/UI/DesignSystemTests.swift`, size: S) — Swift Testing `@Test`s asserting `Spacing.xs==4 … xxl==32`, `Radius.small==3`, `Radius.card==12`, and that each `Color`/`Font` accessor is referenceable (compiles).

### Checkpoint
- [x] Build + run Core tests (`cd Packages/Core && xcodebuild test -scheme Core` on iPhone 17 sim) — green: 33 tests / 7 suites pass, incl. `DesignSystemTests`.
- [x] Acceptance criteria above all met.
- [ ] Manual: `DesignSystemCatalog` preview renders in light + dark; existing screen previews unchanged. (deferred to end-of-run visual pass)

### Depends on
none
