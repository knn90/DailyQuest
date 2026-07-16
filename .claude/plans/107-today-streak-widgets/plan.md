---
title: Today + streak widgets (read-only)
ticket: "#107"
status: completed
complexity: MEDIUM
mode: auto
blockedBy: []
blocks: []
created: 2026-07-16
---

> **Follow-up (same PR #120):** shipped as planned, with these deviations — all from the code review:
> • **Widget views stayed in `DailyQuestWidget.swift`** (no `DailyQuestWidgetViews.swift`): the widget
>   target uses a manual pbxproj group, so a new file needs pbxproj surgery for no benefit at this size.
> • **Onboarding got a reload hook too** (`LocalOnboardingService.onHabitsSeeded` → `ViewFactory`) —
>   the plan missed that seeding starter habits is a mutation path, so a widget added before
>   onboarding finished showed "No habits today" until the next toggle.
> • **`readSnapshot` returns `WidgetSnapshot?`**, so `getTimeline` tells "couldn't read the store"
>   apart from "nothing scheduled" and retries in 30 min instead of committing an empty day-long
>   timeline. The container is cached per widget process.
> • **`.privacySensitive()`** on the lock-screen habit title (titles can be sensitive).
> • **`completedDays` was extracted onto `SwiftDataHabitStore`** and is shared by Today and the
>   widget; `WidgetTodayParityTests` now pins the "widget matches Today" guarantee that the plan
>   only asserted in prose. Display ordering is still duplicated (different types) — the parity
>   suite is what catches it drifting.

## Overview
Make the `DailyQuestWidget` extension actually **read** today's habits + a streak number from the
shared App Group SwiftData store (scaffold #106 only opens the container as a smoke-test) and render
across four families: `systemSmall`, `systemMedium`, `accessoryCircular`, `accessoryRectangular`.
Display-only — one-tap completion is deferred to W3. All data math reuses Core
(`SwiftDataHabitStore`, `StreakCalculator`); all styling reuses `DesignSystem` tokens.

## Acceptance Criteria (feature-level → mapped to phases)
- [ ] Home (small + medium) and lock (circular + rectangular) render today's habits + streak. → P2, P3
- [ ] Widget data matches the in-app Today list and streak. → P1 (shared read/streak logic), P2
- [ ] Completing/editing in-app refreshes the widget within a reasonable delay. → P4
- [ ] Renders correctly in light + dark for all families. → P2, P3
- [ ] `verify_command` green. → every phase checkpoint

## Approach
**Read/aggregation lives in a new Core type, not inline in the provider** (decision **b** — recommended).
Add `WidgetSnapshotReader` + a `Sendable` `WidgetSnapshot` value in Core. The reader opens the shared
container via `ModelContainerFactory.make()`, fetches today's habits with the same
`fetchHabits(activeOn:)` filter Today uses, derives per-habit `isCompletedToday` + streak via
`StreakCalculator`, and returns the snapshot. This keeps the widget target a thin view layer and puts
**all logic under CoreTests against an in-memory shared container** (the issue's required test).

We deliberately do **not** import the `Today` feature package into the widget (it would pull in
Presentation/UI). The small amount of duplicated fetch-shape vs `LocalTodayService.todaysHabits()` is
the accepted cost of keeping the widget decoupled from a feature module — consistent with the app's
existing module boundaries (`LocalTodayService.swift:19`).

**Streak number** (decision **a** — DECIDED: max per-habit): the widget shows a single app-level
number = **max of per-habit current streaks over today's scheduled habits** (0 when none scheduled).
Zero new math — reuses `StreakCalculator` verbatim; fully testable. Perfect-day streak considered and
deferred (new logic; can enrich in a later iteration).

**Deep link** (decision **c**): the app is effectively single-screen (`MainTabView.swift:5` renders
`TodayTab` directly), so a tap only needs to open the app — which lands on Today already. Set
`.widgetURL(WidgetDeepLink.today)` using a shared URL constant defined in Core. **No `onOpenURL`
router now** (YAGNI — nothing to route to); the constant is the forward-compat seam for tabs later.

## Phases
1. **Core read + streak foundation** — `WidgetSnapshot` + `WidgetSnapshotReader` + `WidgetDeepLink`, unit-tested against an in-memory container. (foundation — all families depend on it)
2. **Home widgets render real data** — real `TimelineEntry`, provider reads snapshot + next-midnight reload, `systemSmall` + `systemMedium` views, `widgetURL`.
3. **Lock-screen accessory families** — add `accessoryCircular` + `accessoryRectangular` views + families.
4. **Live refresh wiring** — `WidgetCenter.reloadAllTimelines()` on in-app completion + editor events, hooked in the app layer.

## File Changes (Summary Table)
*(as shipped in PR #120 — see the follow-up note above for where this diverged from the original plan)*

| File | Module | Type | Change | Owner |
|---|---|---|---|---|
| `Packages/Core/Sources/Core/Widget/WidgetSnapshot.swift` | Core | new | `WidgetSnapshot` + `WidgetHabit` Sendable value types (streak, habits, remaining, next, fraction, `.empty`) | - |
| `Packages/Core/Sources/Core/Widget/WidgetSnapshotReader.swift` | Core | new | async reader: store → today's habits + completion + max streak | - |
| `Packages/Core/Sources/Core/Widget/WidgetDeepLink.swift` | Core | new | shared `dailyquest://today` URL constant | - |
| `Packages/Core/Sources/Core/Persistence/SwiftDataHabitStore.swift` | Core | modify | add shared `completedDays(for:upTo:calendar:)` so Today + widget can't drift | - |
| `Packages/Core/Tests/CoreTests/Widget/WidgetSnapshotReaderTests.swift` | Core | new | read-path/snapshot tests vs in-memory container (incl. midnight boundary) | - |
| `Packages/Core/Tests/CoreTests/Persistence/SwiftDataHabitStoreTests.swift` | Core | modify | direct bounds tests for `completedDays` | - |
| `DailyQuestWidget/DailyQuestWidget.swift` | Widget | modify | entry + provider (cached container, nil-on-error + retry) + 4 family views + config | - |
| `Features/Today/Sources/Today/Data/LocalTodayService.swift` | Today | modify | `onCompletionChanged` callback fired after `toggleCompletion` persists; reuse store `completedDays` | - |
| `Features/Today/Tests/TodayTests/LocalTodayServiceTests.swift` | Today | modify | `confirmation`-based callback tests (fires ×2; never for a missing habit) | - |
| `Features/Today/Tests/TodayTests/WidgetTodayParityTests.swift` | Today | new | pins the widget-matches-Today guarantee against one shared store | - |
| `Features/Onboarding/Sources/Onboarding/Data/LocalOnboardingService.swift` | Onboarding | modify | `onHabitsSeeded` callback after seeding starter habits | - |
| `DailyQuest/ViewFactory.swift` | App | modify | wire completion + editor + onboarding callbacks to `WidgetCenter.reloadAllTimelines()` | - |

`Features/Today/Sources/Today/Domain/TodayService.swift` was left untouched — the callback lives on
the concrete `LocalTodayService` init, so the protocol needed no change.

## Feature Flag
n/a (`feature_flags: none`).

## Testing Strategy
- **Unit (Core):** `WidgetSnapshotReaderTests` — seed `LocalHabit` + completions in an in-memory
  shared container (`ModelContainerFactory.make(inMemory: true)`), assert snapshot habits match
  `fetchHabits(activeOn:)`, `isCompletedToday` correct, streak matches `StreakCalculator`, remaining
  count + next-habit derivation, and empty-state (no habits).
- **Unit (Today):** callback fires exactly once after `toggleCompletion` (both insert + delete paths).
- **Snapshot/preview:** `#Preview` per family with a stub snapshot (light + dark) — visual only, gated `#if DEBUG`.
- **Manual:** add widget to home + lock; complete/edit in app → widget refreshes; verify light/dark.
- `verify_command` at every checkpoint.

## Risks & Mitigations
| Risk | Likelihood | Mitigation |
|---|---|---|
| `@ModelActor` reads are async but `TimelineProvider` is completion-handler based | High | Provider wraps the async reader in a `Task`; degrade to an empty/placeholder snapshot on throw (mirror scaffold's error handling) |
| Streak semantics disputed | Med | Decision surfaced to grill before implementation; MVP reuses `StreakCalculator` verbatim |
| Widget shows stale data (no reload) | Med | P4 wires `reloadAllTimelines()`; next-midnight timeline policy as baseline |
| Hooking WidgetKit into feature modules breaks purity | Med | Reload lives in app layer (`ViewFactory`); Today exposes a plain callback, mirroring the editor `onEvent` pattern |
| Accessory families unavailable / mis-rendered | Low | min iOS 26 supports all; family-switch on `@Environment(\.widgetFamily)`, previews per family |

## Out of Scope
- One-tap completion from the widget (W3).
- Configurable/`AppIntent` widgets (family or habit selection).
- Multi-screen deep-link routing / URL router (single-screen app; constant only).
- Any change to `StreakCalculator` math.

## Decisions (resolved via grill — see grill.md)
1. **Streak meaning (a):** max per-habit current streak over today's scheduled habits (0 when none). Reuses `StreakCalculator`, no new math.
2. **`accessoryCircular` content:** `Gauge` ring filled by today's completion fraction (done/scheduled) with the streak number as the center label.
3. **Empty state:** when no habits are scheduled today, small/medium show **"No habits today" only** — no streak number on empty days.
4. **Reload hook (P4):** `TodayService` exposes a plain completion callback; the app layer (`ViewFactory`) makes the `WidgetCenter.reloadAllTimelines()` call. Feature modules stay WidgetKit-free (mirrors the reminder `onEvent` pattern).
