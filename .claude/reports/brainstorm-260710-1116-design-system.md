# Brainstorm: Formalize the DailyQuest design system (color, typography, spacing, radius)

**Ticket**: n/a  **Date**: 2026-07-10  **Branch**: claude/ios-design-system-22c709

## Problem Statement
A partial, ad-hoc design system already exists in `Packages/Core/Sources/Core/UI/`
(`DQSpacing`, `Font.dq*`, `Color.dq*`, `CheckBadge`) but it is incomplete and
inconsistently applied. Goal: formalize it into a single, coherent, documented design
system under one namespace, add missing token categories (notably corner radius) and
semantic color roles, and migrate all screens off hardcoded values.

## Current State (verified)
- `DQSpacing` — complete 4pt scale (4→32), enum namespace. **Good.**
- `Font.dq*` — only 3 tokens (`dqTitle/dqBody/dqCaption`), SF Rounded, text-style-relative
  (Dynamic Type works). Too thin.
- `Color.dq*` — 4 semantic colors (`dqPrimary/dqBackground/dqAccent/dqCheckFill`), each with
  light + dark asset-catalog variants. **Good but sparse.**
- `CheckBadge` — one shared component.

### Gaps / inconsistencies found
- **No corner-radius token.** `cornerRadius: 12` hardcoded ×4 (Today ×3, HabitDetail ×1),
  `cornerRadius: 3` in HeatmapView, and a **misuse**: `RoundedRectangle(cornerRadius:
  DQSpacing.medium)` in OnboardingView (spacing token used as radius).
- **Typography too thin.** Hardcoded `.font(.system(size: 28))` (TodayView),
  inline `.dqBody.weight(.semibold)`; no headline/largeTitle/footnote/emphasized.
- **Color gaps.** Raw `.red` in OnboardingView; no secondaryText / separator /
  success-warning-error / surface roles; magic `.opacity(0.2/0.08/0.4/0.5)` scattered.
- **Stray hardcoded spacing.** `.padding(.horizontal, 8)`, `.padding(.vertical, 4)` in TodayView.
- **Naming split.** `DQSpacing` (enum) vs `Color.dq*` / `Font.dq*` (extensions); no single
  namespace, no primitive/semantic layering, no previews catalog.

## Constraints & Requirements
- Swift 6.2, strict concurrency; SwiftUI; `min_ios: 26`; modular SPM layout.
- Design-system code lives in `Packages/Core` (already the shared home).
- Preserve two things already correct: **asset-catalog light/dark colors** and
  **Dynamic-Type-relative fonts** — do not regress to fixed sizes / code-only colors.
- No networking/localization/feature-flags to consider.

## Decisions (from clarifying questions)
- **Scope**: Tokens **+ migrate screens** (Today, HabitDetail, HabitEditor, Onboarding).
  No CI/lint guardrails this round.
- **Ambition**: **Formalize under one namespace** (unified `DS`, primitive→semantic layers,
  previews catalog, consistent naming).
- **Color**: **Add semantic roles** (secondaryText, separator, success/warning/error, surface).

## Approaches Evaluated
1. **Single `DS` enum namespace, two-layer (primitive→semantic), asset-catalog colors** —
   `DS.Color/Font/Spacing/Radius`; private primitives → public semantic roles; colors stay in
   asset catalog for free light/dark; fonts stay text-style-relative. Effort M · Risk LOW ·
   Maint High. **CHOSEN.**
2. **`@Environment`-injected `Theme` struct (runtime theming)** — max flexibility, but
   over-engineered for a single-theme local app (YAGNI); asset catalog already gives light/dark.
   Effort L · Risk MED. Rejected.
3. **Lightweight extensions, keep `dq*` naming** — smallest diff but perpetuates the naming
   split and skips layering; contradicts the "formalize under one namespace" decision.
   Effort S. Rejected.

## Recommendation
**Approach 1.** Delivers the unified namespace + semantic roles requested, preserves
asset-catalog dark mode and Dynamic Type, avoids environment-theming over-build.

**Namespace decided: `DesignSystem`** (full word, chosen over `DS` for clarity):
`DesignSystem.Color.textPrimary`, `DesignSystem.Font.title`, `DesignSystem.Spacing.md`,
`DesignSystem.Radius.card`. Full `dq*` → `DesignSystem.*` rename across all 4 feature modules.

Proposed structure under `Core/UI/DesignSystem/`:
- `Primitives/` — raw palette (asset refs) + raw pt scales (private/internal).
- `Semantic/` — `DesignSystem.Color` (textPrimary, textSecondary, background, surface, accent,
  separator, checkFill, success, warning, error), `DesignSystem.Font` (largeTitle, title,
  headline, body, bodyEmphasized, caption, footnote), `DesignSystem.Spacing` (xs…xxl, migrated
  from `DQSpacing`), `DesignSystem.Radius` (small=3, card=12, + capsule guidance).
- `Components/` — move `CheckBadge` here.
- `DesignSystemCatalog` preview — swatches, type ramp, spacing + radius specimens.

## Implementation Considerations
- **New asset colorsets** for each new semantic color (light + dark), mirroring existing ones.
- **Migration**: mechanical replace of hardcoded `cornerRadius`, padding numbers, `.font(.system)`,
  raw `.red`, and the `DQSpacing.medium`-as-radius misuse.
- **Opacity magic numbers**: decide whether to encode as semantic colors (e.g. a faint separator
  color) or keep inline — lean toward semantic colors for the recurring ones (accent @0.2/0.08).
- **Deprecation shim (optional)**: `@available(*, deprecated, renamed:)` typealiases from `dq*`
  to `DS.*` to make migration incremental and safe.
- **DI/navigation/networking**: none affected.
- **Tests**: catalog preview compiles; existing module tests must stay green
  (`verify_command`); no new logic to unit-test beyond token values.

## Risks & Mitigations
| Risk | Likelihood | Mitigation |
|---|---|---|
| Mass rename breaks builds across modules | MED | Deprecation typealiases; migrate module-by-module; run verify per package |
| Semantic roles added but unused (speculative) | LOW-MED | Only add roles with a real call site now (error, secondaryText, separator, surface); defer the rest |
| Visual regressions from radius/spacing normalization | LOW | Keep existing values (12→card, 3→small); this is a rename, not a redesign |
| Dynamic Type / dark mode regressions | LOW | Keep text-style fonts and asset-catalog colors; never introduce fixed sizes or code-only colors |

## Success Metrics
- Zero hardcoded color/font-size/corner-radius/padding literals in the 4 feature views
  (grep-clean).
- All tokens accessed via one `DS` namespace.
- `verify_command` green; screens visually unchanged (rename, not redesign).

## Out of Scope
- Runtime/user-selectable themes; CI lint enforcement; component-library expansion beyond
  moving `CheckBadge`; redesign of any screen's visual language.

## Open Questions
- Encode recurring opacities as semantic colors, or leave inline? (owner: user/design)
