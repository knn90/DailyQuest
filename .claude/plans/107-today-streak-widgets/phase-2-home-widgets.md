## Phase 2: Home widgets render real data

### Goal
`systemSmall` (streak + remaining count) and `systemMedium` (today's habit checklist) show live data
read from the shared store, in light + dark, and tapping opens the app (Today).

### Acceptance criteria
- [ ] Provider builds a real entry from `WidgetSnapshotReader.snapshot(asOf:)` (not a placeholder).
- [ ] Timeline refreshes at the next midnight boundary (`.after(nextMidnight)` reload policy).
- [ ] `systemSmall` shows the streak + remaining-count; `systemMedium` shows the today checklist with completion state.
- [ ] Both families use only `DesignSystem` tokens and render correctly in light + dark.
- [ ] Widget `.widgetURL(WidgetDeepLink.today)` set so a tap opens the app.
- [ ] `placeholder`/`getSnapshot` return sensible sample/redacted data (no store read where the API expects sync).

### Steps
1. **Replace the entry + provider** (file: `DailyQuestWidget/DailyQuestWidget.swift`, size: M) —
   define `struct HabitEntry: TimelineEntry { let date: Date; let snapshot: WidgetSnapshot }`.
   Rewrite `DailyQuestProvider`: `placeholder` → sample entry; `getSnapshot` → sample (or a quick read)
   entry; `getTimeline` → wrap the async reader in a `Task`, build `HabitEntry(date: now, snapshot:)`,
   compute next-midnight via `Calendar.current`, `completion(Timeline(entries:[entry], policy:.after(nextMidnight)))`;
   on throw, fall back to an empty snapshot (keep the scaffold's `Logger` error path). Update
   `DailyQuestWidget` config `.supportedFamilies([.systemSmall, .systemMedium])` (accessory added in P3),
   `.widgetURL(WidgetDeepLink.today)`, refreshed display name/description.
2. **Per-family home views** (file: `DailyQuestWidget/DailyQuestWidgetViews.swift`, size: M) —
   root `DailyQuestWidgetEntryView` switches on `@Environment(\.widgetFamily)`; `SmallHabitView`
   (streak number + "N left" remaining count) and `MediumHabitView` (checklist rows: title +
   completion glyph, capped to fit). **Empty-today (no scheduled habits): both families show
   "No habits today" only — no streak number.** All colors/fonts/spacing from
   `@Environment(\.theme)`; `.containerBackground(.fill.tertiary, for: .widget)`. Decorative icons
   `.accessibilityHidden(true)`; provide a combined `accessibilityLabel` per family.
3. **Previews** (same file, size: XS) — `#if DEBUG` `#Preview(as:.systemSmall/.systemMedium)` with a
   stub `WidgetSnapshot` (populated + empty), exercised in light + dark.

### Checkpoint
- [ ] `verify_command` passes (app + widget target build).
- [ ] Acceptance criteria above all met.
- [ ] Manual: add small + medium widgets; data matches in-app Today; light + dark correct.

### Depends on
Phase 1
