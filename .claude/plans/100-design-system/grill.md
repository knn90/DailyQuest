# Grill: Formalize DesignSystem namespace
**Plan**: .claude/plans/100-design-system/plan.md   **Ticket**: #100   **Date**: 2026-07-11   **Branch**: claude/ios-design-system-22c709

## Decisions
| # | Decision | Recommended | Chosen | Plan change |
|---|---|---|---|---|
| 1 | Add DQSuccess/DQWarning now or defer? | error only now | error only now | Removed DQSuccess/DQWarning from token spec, file table, phase-1 step 2; added to Out of Scope |

## Answered by the codebase (not asked)
- Keep decorative opacity strokes inline (no `separator`) — user decision at brainstorm; confirmed by scope.md (0.2/0.25/0.3 vary → single token would shift visuals).
- Defer `surface` — user decision; no distinct elevated color exists (cards fill with `background` + stroke).
- Today `.system(size:28)`→scaled `.title` — user decision.
- State-driven opacities (Onboarding:100 `?1:0.4`, 137 `isDimmed?0.4:1`) and Heatmap intensity opacity (30) left inline — legitimately dynamic, not decorative tokens (scope.md).
- `Color.clear` (HabitEditView:138) left as-is — not a token.
- Green-per-phase via forwarders — sound; alternative (one-shot rename) would break all 4 modules simultaneously.
- Full `DesignSystem` naming — user decision (chosen over `DS`).
- `SwiftUI.Color`/`SwiftUI.Font` qualification inside the enums — required to resolve the name clash (noted as a risk + step-1 instruction).

## Assumptions surfaced
- `accent` and `textPrimary` both map to the DQPrimary asset (semantic aliases for fills vs text) — same pixels, so no visual change; documented in token spec.
- DailyQuest app target has zero styling usage → nothing to migrate (scope.md confirmed).

## Still open (owner)
- `success`/`warning` color values (green/amber, light+dark) — deferred to Design, needed only when a screen first uses them. Not blocking #100.
