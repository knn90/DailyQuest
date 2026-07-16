# Grill: Today + streak widgets (read-only)
**Plan**: .claude/plans/issue-107-today-streak-widgets/plan.md   **Ticket**: #107   **Date**: 2026-07-16   **Branch**: issue/107-today-streak-widgets

## Decisions
| # | Decision | Recommended | Chosen | Plan change |
|---|---|---|---|---|
| 1 | Meaning of the single "current streak" number (StreakCalculator is per-habit) | Max per-habit streak | **Max per-habit streak** over today's scheduled habits (0 when none) | Approach + P1 AC: streak = max over today's habits; perfect-day deferred |
| 2 | `accessoryCircular` content | Streak + completion ring | **Streak + completion ring** (Gauge fill = done/scheduled today, streak as center label) | P3 already matched — confirmed |
| 3 | Home widgets when no habits scheduled today | "No habits today" + streak | **"No habits today" only** (no streak on empty days) | P2 step 2 + P1 empty-state AC updated |
| 4 | Where `WidgetCenter.reloadAllTimelines()` lives | Callback wired in ViewFactory | **Callback in ViewFactory** (feature modules stay WidgetKit-free) | P4 already matched — confirmed |

## Answered by the codebase (not asked)
- Read/aggregation location (decision b) — resolved in plan Approach against `LocalTodayService.swift:19` (importing the Today feature into the widget pulls in Presentation/UI); Core-side `WidgetSnapshotReader` chosen for testability + decoupling.
- Deep-link mechanism (decision c) — `MainTabView.swift:5` renders `TodayTab` directly (single-screen), so a `widgetURL` that opens the app suffices; no `onOpenURL` router (YAGNI). Constant-only seam.
- Shared container access — `ModelContainerFactory.make()` (`ModelContainerFactory.swift:25`) already provides the App Group container both app + widget use.
- Reload-hook precedent — the reminder `onEvent` → `ViewFactory.makeReminderOnEvent()` pattern (`ViewFactory.swift:82`) is the exact shape reused for the widget-reload callback.

## Assumptions surfaced
- Streak is computed over **today's scheduled habits only**, so on a day where a long-streak weekday habit isn't scheduled, the widget number reflects only today's set (and is 0 on days with no scheduled habits). Accepted for MVP; matches the "No habits today, no streak" empty-state decision.
- `TimelineProvider` is completion-handler based while the store is an async `@ModelActor`; provider wraps the async read in a `Task` and degrades to an empty snapshot on throw.

## Still open (owner)
- Perfect-day / richer app-level streak semantics — deferred to a future iteration (product), not blocking W2.
