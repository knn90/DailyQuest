## Phase 3: Remove forwarders + verification sweep

### Goal
Delete the temporary legacy forwarders now that every feature uses `DesignSystem.*`, and prove nothing hardcoded slipped through.

### Acceptance criteria
- [ ] `DesignSystem+Deprecated.swift` deleted; no `dq*` / `DQSpacing` symbols exist anywhere.
- [ ] Grep across `Features/**` + `DailyQuest/**` finds zero: `Color.dq`, `Font.dq`, `.dqTitle|.dqBody|.dqCaption`, `DQSpacing`, hardcoded `cornerRadius:` numbers, `.font(.system(size:` (except @ScaledMetric), raw `.red`.
- [ ] Full workspace + all package tests green.

### Steps
1. **Delete forwarders** (file: `Core/UI/DesignSystem/DesignSystem+Deprecated.swift`, size: XS) — remove the file. Build must fail loudly if any straggler remains (it won't, if Phase 2 is complete).
2. **Grep sweep** (size: XS) — run the AC2 grep set; any hit → fix in place. Confirm `DesignSystemCatalog` and all `#Preview`s still compile.

### Checkpoint
- [ ] `git grep -nE 'Color\.dq|Font\.dq|\.dq(Title|Body|Caption)|DQSpacing|cornerRadius: *[0-9]' -- Features DailyQuest` returns nothing.
- [ ] Build workspace + run all package tests (iPhone 17 sim) — green.
- [ ] Manual: spot-check Today, HabitDetail, HabitEditor, Onboarding in light + dark — identical to pre-refactor.

### Depends on
Phase 2
