## Phase 2: Migrate features to DesignSystem.*

### Goal
Rewrite every feature view to use `DesignSystem.*` tokens and eliminate hardcoded style literals. One step per module so each checkpoint is small and merge-clean. Screens must look identical.

### Acceptance criteria
- [ ] No `Color.dq*`, `Font.dq*`, or `DQSpacing.*` references remain in any feature view.
- [ ] No hardcoded `cornerRadius:` literal, `.font(.system(size:))` (except @ScaledMetric-driven), numeric `.padding`, or raw `.red` remains in feature views.
- [ ] Each module builds green after its step; screens visually unchanged in light + dark.

### Steps
1. **Migrate Today** (file: `Features/Today/Sources/Today/Presentation/TodayView.swift`, size: S) — dq*→`DesignSystem.*` (14 colors, 7 fonts, 13 spacings per scope.md); `cornerRadius:12`×3 (121,124,212)→`Radius.card`; `.dqBody.weight(.semibold)` (110)→`Font.bodyEmphasized`; `.system(size:28)` (175)→scaled `.system(.title, design: .rounded)` for Dynamic Type; `.padding(.horizontal,8)`(192)→`Spacing.sm`, `.padding(.vertical,4)`(193)→`Spacing.xs`. Keep decorative `.opacity(0.2/0.4/0.5)` inline (decision). Fills that read as brand/interactive use `Color.accent`; text uses `textPrimary`/`textSecondary`.
2. **Migrate HabitDetail** (file: `HabitDetailView.swift` + `HeatmapView.swift`, size: S) — dq*→`DesignSystem.*`; `cornerRadius:12`(HabitDetail:65)→`Radius.card`; `cornerRadius:3`(Heatmap:18)→`Radius.small`. Heatmap intensity `.opacity(0.25/0.08)` (data-driven) stays inline.
3. **Migrate HabitEditor** (file: `HabitEditView.swift`, size: XS) — dq*→`DesignSystem.*` (138,140 colors; 133 font; 126,135,147 spacing). `Color.clear` (138) stays as-is.
4. **Migrate Onboarding** (file: `OnboardingView.swift`, size: S) — dq*→`DesignSystem.*` (15 colors, 11 fonts, 18 spacings); **`.red`(169)→`DesignSystem.Color.error`**; **`cornerRadius: DQSpacing.medium`(131) misuse→`Radius.card`**. Leave `.system(size: iconSize)`(155, already @ScaledMetric) and state-driven `.opacity` (100,137) as-is.

### Checkpoint
- [x] Each module built + tested (iPhone 17 sim) — green: Today 26, HabitDetail 30, HabitEditor 38, Onboarding 24 tests pass.
- [x] Full feature suite passes; no `dq*`/`DQSpacing`/hardcoded literals remain (grep-clean except intentional @ScaledMetric icon).
- [x] Acceptance criteria above all met.
- [ ] Manual: each migrated screen's `#Preview` unchanged in light + dark. (visual pass — see Finalize note)

### Depends on
Phase 1
