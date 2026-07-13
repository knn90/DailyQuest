---
title: Formalize DesignSystem namespace
ticket: "#100"
status: completed
complexity: MEDIUM
mode: auto
blockedBy: []
blocks: []
created: 2026-07-11
---

> **Follow-up (same PR #102):** after the static system landed, the tokens were made
> **injectable via the SwiftUI environment** (`@Environment(\.theme)`, `DesignSystem.Theme`).
> Token containers became value structs with `.default`; call sites read `theme.spacing.lg` etc.
> This supersedes the "static namespace" framing below but keeps the same values/visuals.

## Overview
Consolidate the existing ad-hoc tokens (`DQSpacing`, `Color.dq*`, `Font.dq*`, `CheckBadge`) into one documented `DesignSystem` namespace in `Core`, fill the gaps (corner radius, richer typography, semantic color roles), and migrate all 4 feature modules off hardcoded literals. This is a **rename/consolidation, not a visual redesign** — every screen must look identical in light and dark mode.

## Acceptance Criteria
- [ ] AC1 — All color/font/spacing/radius tokens are accessed via one `DesignSystem` namespace; no `dq*` references remain in features (grep-clean).
- [ ] AC2 — `DesignSystem.Radius` exists; no hardcoded `cornerRadius:` numeric literals (or `DQSpacing`-as-radius misuse) in feature views.
- [ ] AC3 — No hardcoded font sizes or numeric `.padding` literals in feature views; raw `.red` replaced by `DesignSystem.Color.error`.
- [ ] AC4 — Screens visually unchanged in light + dark mode (asset-catalog colors + Dynamic-Type-relative fonts preserved).
- [ ] AC5 — Workspace builds; Core tests pass (incl. new `DesignSystemTests`).

## Approach
Brainstorm Approach 1 ([report](../../reports/brainstorm-260710-1116-design-system.md)). One `DesignSystem` enum namespace with **semantic accessors only** — no separate code "primitives" layer (colors' primitives already live in the asset catalog; Spacing/Radius are 6-value scales — a second layer is ceremony/YAGNI). Colors stay asset-catalog-backed for free light/dark; fonts stay text-style-relative for Dynamic Type.

**Green-at-every-phase strategy:** renaming Core symbols would break all 4 features at once. So Phase 1 introduces the new API *and* converts the legacy `dq*` symbols into thin forwarders (`DesignSystem+Deprecated.swift`), so unmigrated features keep compiling. Features migrate module-by-module (Phase 2), then the forwarders are deleted (Phase 3). No duplicate symbols exist at any point (legacy files are replaced by forwarders in Phase 1, not left alongside).

### Token spec (single source of truth for execute)
- **`DesignSystem.Color`** (returns `SwiftUI.Color` — fully-qualify inside the enum to avoid the `Color` name clash):
  `textPrimary`←DQPrimary · `textSecondary`←DQAccent · `background`←DQBackground · `checkFill`←DQCheckFill · `accent`←DQPrimary (interactive fills) · `error`←**DQError (new)**
  (`success`/`warning` deferred — added on first real use; see Out of Scope.)
- **`DesignSystem.Font`** (`SwiftUI.Font`, SF Rounded, text-style-relative):
  `largeTitle`(.largeTitle/bold) · `title`(.title/semibold) · `headline`(.headline/semibold) · `body`(.body) · `bodyEmphasized`(.body/semibold) · `caption`(.caption) · `footnote`(.footnote)
- **`DesignSystem.Spacing`** (`CGFloat`): `xs`=4 · `sm`=8 · `md`=12 · `lg`=16 · `xl`=24 · `xxl`=32
- **`DesignSystem.Radius`** (`CGFloat`): `small`=3 · `card`=12

## Phases
1. **Foundation** — new `DesignSystem.*` API + colorsets + moved `CheckBadge` + catalog preview + token tests + legacy forwarders. (`phase-1-foundation.md`)
2. **Migrate features** — one step per module: Today → HabitDetail(+Heatmap) → HabitEditor → Onboarding. (`phase-2-migrate-features.md`)
3. **Remove forwarders + sweep** — delete `DesignSystem+Deprecated.swift`; grep-verify zero `dq*`/literals. (`phase-3-cleanup.md`)

## File Changes (Summary Table)
| File | Module | Type | Change | Owner |
|---|---|---|---|---|
| `Core/UI/DesignSystem/DesignSystem.swift` | Core | new | Namespace enum + doc | - |
| `Core/UI/DesignSystem/DesignSystem+Color.swift` | Core | new | `DesignSystem.Color` accessors | - |
| `Core/UI/DesignSystem/DesignSystem+Font.swift` | Core | new | `DesignSystem.Font` accessors | - |
| `Core/UI/DesignSystem/DesignSystem+Spacing.swift` | Core | new | `DesignSystem.Spacing` scale | - |
| `Core/UI/DesignSystem/DesignSystem+Radius.swift` | Core | new | `DesignSystem.Radius` scale | - |
| `Core/UI/DesignSystem/CheckBadge.swift` | Core | move | From `UI/CheckBadge.swift`; internals → DesignSystem.* | - |
| `Core/UI/DesignSystem/DesignSystemCatalog.swift` | Core | new | `#Preview` catalog (swatches/type ramp/spacing+radius) | - |
| `Core/UI/DesignSystem/DesignSystem+Deprecated.swift` | Core | new→del | Temp `dq*`/`DQSpacing` forwarders (deleted Phase 3) | - |
| `Core/UI/Colors.swift` | Core | delete | Content → DesignSystem.Color + forwarder | - |
| `Core/UI/Typography.swift` | Core | delete | Content → DesignSystem.Font + forwarder | - |
| `Core/UI/Spacing.swift` | Core | delete | Content → DesignSystem.Spacing + forwarder | - |
| `Core/Resources/Assets.xcassets/DQError.colorset/` | Core | new | Error red, light+dark | - |
| `Core/Tests/CoreTests/UI/DesignSystemTests.swift` | Core | new | Assert Spacing/Radius values + accessors compile | - |
| `Features/Today/…/TodayView.swift` | Today | edit | dq*→DesignSystem.*; radius/padding/system-font/opacity literals | - |
| `Features/HabitDetail/…/HabitDetailView.swift` | HabitDetail | edit | dq*→DesignSystem.*; cornerRadius 12→Radius.card | - |
| `Features/HabitDetail/…/HeatmapView.swift` | HabitDetail | edit | dq*→DesignSystem.*; cornerRadius 3→Radius.small | - |
| `Features/HabitEditor/…/HabitEditView.swift` | HabitEditor | edit | dq*→DesignSystem.* | - |
| `Features/Onboarding/…/OnboardingView.swift` | Onboarding | edit | dq*→DesignSystem.*; .red→Color.error; radius-misuse→Radius.card | - |

(Solo run — Owner column `-`. `ios-execute` picks dev count from `complexity: MEDIUM`.)

## Feature Flag
n/a — `feature_flags: none`. Pure refactor, no runtime rollout needed.

## Testing Strategy
- **Unit:** new `DesignSystemTests` asserts `Spacing`/`Radius` raw values and that `Color`/`Font` accessors resolve (compile-level). No logic changed elsewhere → existing module tests are the regression net.
- **Snapshot/UI:** none — no snapshot/XCUITest harness exists in the repo; not introducing one (`accessibility_ids: none`).
- **Manual:** run `DesignSystemCatalog` + each screen's `#Preview` in light & dark; confirm no visual change.
- **Verify:** per project convention — per-package shared scheme on iPhone 17 simulator (profile `verify_command` is known-broken).

## Risks & Mitigations
| Risk | Likelihood | Mitigation |
|---|---|---|
| Cross-module rename breaks build | MED | Legacy forwarders in Phase 1 keep every phase green; migrate one module at a time |
| `DesignSystem.Color`/`.Font` enum name clashes with SwiftUI `Color`/`Font` | MED | Fully-qualify `SwiftUI.Color` / `SwiftUI.Font` inside the enums |
| New color roles drift visuals (surface/separator) | LOW | Deferred by decision; only 1:1 asset renames + `error` (≈system red) applied |
| `error` color visibly differs from system `.red` | LOW | Author DQError light/dark near system red; verify in Onboarding failure state |
| Forwarder + new symbol duplicate definitions | LOW | Legacy files converted to forwarders in Phase 1 (not kept alongside) |

## Out of Scope
Runtime/user-selectable themes; CI lint guardrails; snapshot-test infra; `separator`/`surface` tokens; `success`/`warning` color roles (deferred — add on first real use); any visual redesign; the DailyQuest app target (zero styling usage — nothing to migrate).

## Open Questions
Resolved via brainstorm + user sign-off: (1) keep decorative opacity strokes inline — no `separator`; (2) defer `surface`; (3) Today `.system(size:28)` → scaled `.title`. State-driven opacities (Onboarding:100,137) and `Color.clear` (HabitEditView:138) intentionally left as-is. None open.
