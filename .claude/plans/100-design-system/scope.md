# Scout Map: #100 DesignSystem formalization

**Branch:** claude/ios-design-system-22c709 · **Agents:** 2 · line numbers current post-main-merge

## Token definitions (Packages/Core/Sources/Core/UI/)
- `Colors.swift:4-7` — `Color.dqPrimary`(DQPrimary), `dqBackground`(DQBackground), `dqAccent`(DQAccent), `dqCheckFill`(DQCheckFill)
- `Typography.swift:4-6` — `Font.dqTitle`(.title/rounded/semibold), `dqBody`(.body/rounded), `dqCaption`(.caption/rounded)
- `Spacing.swift:5-17` — `DQSpacing` enum: xSmall=4, small=8, medium=12, large=16, xLarge=24, xxLarge=32
- `CheckBadge.swift:3` — `public struct CheckBadge: View`

## Assets (Packages/Core/Sources/Core/Resources/Assets.xcassets)
- 4 colorsets, **each with a dark-mode variant**: DQPrimary, DQBackground, DQAccent, DQCheckFill
- `Package.swift:13` — `resources: [.process("Resources")]` → bundled into `.module`

## Tests
- **None** reference tokens / UI/ / CheckBadge. Core tests cover Persistence/Domain/Helpers only.

## Consumers (all under Features/*; DailyQuest app target has ZERO styling — nothing to migrate)

### Today/…/TodayView.swift
- Color.dq*: 14 sites (57,89,93,111,122,125,176,191,195,204,207,213,223,226)
- Font.dq*: 88,92,**110 `.dqBody.weight(.semibold)`**,190,206,222,225
- DQSpacing: 13 sites (32,39,41,55,82,84,112,118,119,202,210,220,229)
- cornerRadius **12** hardcoded: 121,124,212
- `.font(.system(size:28))`: 175
- hardcoded `.padding`: 192 (.h,8), 193 (.v,4)
- static `.opacity`: 125 (0.2 stroke), 195 (0.4 fill), 213 (0.5 fill)

### HabitDetail/…/HabitDetailView.swift
- Color.dq*: 18,26,33,56,59,66 · Font.dq*: 17,25,55,58 · DQSpacing: 14,23,30,40,53,63
- cornerRadius **12**: 65 · static `.opacity`: 66 (0.4 fill)

### HabitDetail/…/HeatmapView.swift
- Color.dq*: 29,30 · DQSpacing: 23 · cornerRadius **3**: 18
- `.opacity` ternary (state-driven, data intensity): 30 (0.25/0.08) — decorative fill

### HabitEditor/…/HabitEditView.swift
- Color.dq*: 138 (+`Color.clear`), 140 · Font.dq*: 133 · DQSpacing: 126,135,147
- (no radius/system-font/padding/opacity literals)

### Onboarding/…/OnboardingView.swift
- Color.dq*: 15 sites (15,50,54,74,77,119,122,129,132,156,160,163,198,199,213)
- Font.dq*: 49,53,73,76,118,121,159,162,168,195,212
- DQSpacing: 18 sites (46,60,70,71,80,83,93,96,103,115,116,128,152,173,180,182,197,214)
- cornerRadius **MISUSE** DQSpacing.medium as radius: 131
- `.font(.system(size: iconSize))`: 155 (iconSize is @ScaledMetric — already Dynamic-Type-aware)
- **raw `.red`**: 169
- `.opacity`: 100 (state `?1:0.4`), 132 (0.3 stroke), 137 (state `isDimmed ?0.4:1`)

## Notes for migration
- State-driven opacities (Onboarding:100,137) are legitimate — **do NOT tokenize**.
- Per locked decisions: keep decorative stroke/fill opacities inline this pass (no `separator`/`surface` token).
- `Color.clear` (HabitEditView:138) stays as-is.
- `.system(size:iconSize)` (Onboarding:155) already scales via @ScaledMetric — leave; only Today:175 `size:28` → scaled `.title`.

## Counts
Color.dq* 39 · Font.dq* 23 · DQSpacing 45 · hardcoded cornerRadius 6 + 1 misuse · system-size fonts 2 · raw `.red` 1 · hardcoded padding 2 · static opacity ~6
