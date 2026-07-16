## Phase 3: Lock-screen accessory families

### Goal
`accessoryCircular` (streak ring) and `accessoryRectangular` (next habit + count) render on the lock
screen from the same snapshot.

### Acceptance criteria
- [ ] `accessoryCircular` shows the streak with a ring (Gauge) whose fill = today's completion fraction.
- [ ] `accessoryRectangular` shows the next incomplete habit title + remaining count.
- [ ] Both added to `supportedFamilies`; render legibly in the accessory (tinted/vibrant) rendering mode.
- [ ] Tapping opens the app (inherits `widgetURL`).

### Steps
1. **Accessory views** (file: `DailyQuestWidget/DailyQuestWidgetViews.swift`, size: S) — add
   `CircularHabitView` (`Gauge(value: completedFraction)` with `.gaugeStyle(.accessoryCircularCapacity)`,
   streak as the label) and `RectangularHabitView` (next habit title + "N left"). Add both cases to the
   family switch in `DailyQuestWidgetEntryView`. Use `Text`/`Gauge` that adapt to `WidgetRenderingMode`
   (avoid hardcoded colors that vanish when tinted; prefer `.widgetAccentable`/system styling for accessory).
2. **Extend families + previews** (file: `DailyQuestWidget/DailyQuestWidget.swift` + views, size: XS) —
   `.supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])`;
   add `#if DEBUG` `#Preview(as:.accessoryCircular/.accessoryRectangular)` stubs.

### Checkpoint
- [ ] `verify_command` passes.
- [ ] Acceptance criteria above all met.
- [ ] Manual: add both lock-screen widgets; content matches Today; legible when tinted.

### Depends on
Phase 2
