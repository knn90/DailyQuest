# Status — #107 Today + streak widgets (read-only)

- **Ticket:** #107
- **Base:** main
- **Branch:** issue/107-today-streak-widgets
- **Created:** 2026-07-16

## Pipeline
- [x] Scout
- [x] Plan
- [x] Grill
- [x] Approval
- [x] Implement
- [x] Commit
- [x] PR → https://github.com/knn90/DailyQuest/pull/120

## Notes
- Depends on #103 (StreakCalculator) and #106 (widget scaffold) — both landed first.
- Decisions locked (see grill.md): streak = **max per-habit** current streak over today's scheduled
  habits; `accessoryCircular` = completion ring + streak label; an empty day shows **"No habits
  today" only** (no streak); the widget reload fires from the **app layer** (`ViewFactory`), never
  from feature modules.
- Widget views live in the existing `DailyQuestWidget/DailyQuestWidget.swift` rather than a separate
  views file: the widget target uses a manual pbxproj group, so a new file needs pbxproj surgery.
- Deferred (not in this PR): perfect-day streak semantics; the N+1 full-history completion fault in
  `fetchCompletions` (needs a `#Predicate` on `LocalHabitCompletion` — also touches the in-app Today
  path, and won't bite at this scale for years); `TodayView` not reloading past midnight
  (pre-existing — the widget merely exposes it).
