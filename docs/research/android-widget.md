# Android Widget capabilities against the iOS Widget

Research for [#210](https://github.com/knn90/DailyQuest/issues/210), part of the map [#206](https://github.com/knn90/DailyQuest/issues/206). Sources checked 2026-10-06.

## Answer

Yes. An Android home-screen widget built with Jetpack Glance can show everything the iOS Widget shows (today's Due tasks, remaining count, next-up Task, App streak), open the app through a deep link, and complete a Task in place without opening the app. It is also resizable and scrollable, which the iOS Widget is not.

Three things do not carry over one-to-one:

1. **Midnight rollover is not built in.** iOS lets the Widget say "reload me at midnight". Android has no timeline; the app must schedule its own wake-up at the day boundary.
2. **No lock-screen glyph widgets.** The iOS circular and rectangular lock-screen families have no Android phone equivalent.
3. **No custom font, no per-view animation.** The widget renders in system fonts with a restricted set of building blocks.

## What the iOS Widget does today

From `DailyQuestWidget/DailyQuestWidget.swift` and `Packages/Core/Sources/Core/Widget/`:

| Aspect | iOS behaviour |
|---|---|
| Families | `systemSmall`, `systemMedium`, `accessoryCircular`, `accessoryRectangular` |
| Small | App streak badge, "N left" / "All done" |
| Medium | App streak badge, remaining count, up to 4 Due task rows, "+N more" |
| Lock-screen circular | Ring of completed fraction with the App streak number in the centre |
| Lock-screen rectangular | "N day streak", "Next: <title>" (privacy-redacted when locked), remaining count |
| Empty state | "No tasks today" when nothing is Due |
| Data | Opens the SwiftData store in the App Group container and builds a `WidgetSnapshot` (Due tasks in Today order, completed-today flag, App streak) |
| Refresh | One timeline entry, reload at next midnight; retry in 30 min when the store cannot be read; the app calls `WidgetCenter.reloadAllTimelines()` after a Completion change or seeding |
| Completing | Each medium row is a `Button(intent:)` running `ToggleChecklistItemCompletionIntent` in the widget process, no app launch |
| Deep link | Whole widget opens `dailyquest://today` (the app only needs to come to the foreground) |
| Theme | App theme colours, light and dark |

## Jetpack Glance

Glance is Google's recommended way to build widgets with Compose-style Kotlin. Under the hood Android widgets are `RemoteViews`: a description of a layout that the launcher app draws on the app's behalf. Glance translates composable code into that description.

- **Current stable: `androidx.glance:glance-appwidget:1.2.0`, released 2026-08-26.** Alpha is 1.3.0-alpha02 (2026-07-01). Stay on stable. ([release notes](https://developer.android.com/jetpack/androidx/releases/glance))
- **Min SDK: 23** since 1.2.0-beta01 ("Moving the default `minSdk` from API 21 to API 23"). The project's min SDK 26 is fine. ([release notes](https://developer.android.com/jetpack/androidx/releases/glance))
- **Material 3 colours:** add `androidx.glance:glance-material3` to feed the app's colour scheme into the widget. ([theme guide](https://developer.android.com/develop/ui/compose/glance/theme))
- **Testing:** `runGlanceAppWidgetUnitTest` (since 1.1.0) tests widget content on the JVM, no emulator. ([release notes](https://developer.android.com/jetpack/androidx/releases/glance))

### What Compose it supports

Glance is **not** regular Compose UI. "Glance uses different composables from the Jetpack Compose UI" and the two cannot be mixed: imports come from `androidx.glance.*`, not `androidx.compose.material3.*`. No widget UI can be shared with the app's screens; only data and domain code can. ([build UI](https://developer.android.com/develop/ui/compose/glance/build-ui), [create a widget](https://developer.android.com/develop/ui/compose/glance/create-app-widget))

| Supported | Not supported |
|---|---|
| `Box`, `Row`, `Column`, `Spacer` | Any `androidx.compose.ui` / Material 3 composable |
| `LazyColumn` (a real scrolling list; becomes a `ListView`) | Custom drawing (`Canvas`), custom layouts |
| `Scaffold`, `TitleBar` | Compose animations, gestures other than tap |
| `Text` with weight, size, system font family | Custom fonts: "Custom fonts in apps aren't supported" |
| `Image` from drawable resources, tinting | Arbitrary shapes in code: shapes and rounded backgrounds come from XML drawables |
| `Button` variants, `CheckBox`, `Switch`, `RadioButton` | Text input |
| `CircularProgressIndicator`, `LinearProgressIndicator` | |
| `remember`, `collectAsState`, state hoisting inside the composition | |

Sources: [build UI](https://developer.android.com/develop/ui/compose/glance/build-ui), [theme guide](https://developer.android.com/develop/ui/compose/glance/theme).

Consequence for the brand: DESIGN.md's "SF Rounded at every level" has no widget equivalent on Android. The widget uses the system font; brand lives in colour and copy only.

## How the widget gets its data

Simpler than iOS. On iOS the Widget is a separate process and needs an App Group to reach the store. On Android the widget code (`GlanceAppWidget` plus its `GlanceAppWidgetReceiver`) runs **inside the app's own process**, so it reads the same database through the same repository as Today. No App Group equivalent, no second copy of the data. What lives elsewhere is only the drawing: the launcher renders the layout the app sent.

- `provideGlance` is where data is loaded: "This is a good place to load any data needed to render the Composable." It starts on the main thread; use `withContext(Dispatchers.IO)` for the database read. ([GlanceAppWidget source](https://github.com/androidx/androidx/blob/androidx-main/glance/glance-appwidget/src/main/java/androidx/glance/appwidget/GlanceAppWidget.kt), [create a widget](https://developer.android.com/develop/ui/compose/glance/create-app-widget))
- The widget class must be "stateless and passive"; the app owns the data. "Whenever the state or the data changes, it is the app's responsibility to notify and update the widget." ([manage and update](https://developer.android.com/develop/ui/compose/glance/glance-app-widget))
- The port of `WidgetSnapshotReader` stays the same shape: a pure function from the store to a `WidgetSnapshot`, reused by the widget and testable on the JVM.

## When it refreshes

Android widgets are **push**, iOS widgets are **pull**. On iOS the system asks the Widget for a timeline. On Android the app tells the widget to redraw.

| Trigger | Mechanism | Notes |
|---|---|---|
| Completion changed in the app, Task added/edited/archived, seeding | Call `DailyQuestWidget().updateAll(context)` | Direct replacement for `WidgetCenter.reloadAllTimelines()`. Takes effect immediately, not "a hint the system may defer". |
| Tap on the widget | The action handler writes, then calls `update` | See "Completing a Task" below. |
| Passive baseline | `updatePeriodMillis` in the widget's XML | "doesn't support values of less than 30 minutes"; set 0 to disable. |
| Custom schedule | WorkManager periodic work (15 min minimum cadence) or an alarm | Subject to Doze and App Standby battery restrictions. |
| System events | Glance's receiver already redraws on locale change and when the launcher asks | |

Sources: [manage and update](https://developer.android.com/develop/ui/compose/glance/glance-app-widget), [advanced widgets](https://developer.android.com/develop/ui/views/appwidgets/advanced), [GlanceAppWidgetReceiver source](https://github.com/androidx/androidx/blob/androidx-main/glance/glance-appwidget/src/main/java/androidx/glance/appwidget/GlanceAppWidgetReceiver.kt).

One subtlety, from the `provideGlance` documentation: after an update the composition "continues to run and recompose for about 45 seconds", and "`update` and `updateAll` do not restart `provideGlance` if it is already running". So the content must observe the data inside the composition (`collectAsState` on a Flow from the repository), not only read it once before `provideContent`. Otherwise two quick changes in a row can leave the widget showing the first one.

## Update limits

- **No daily refresh budget for app-initiated updates.** iOS rations timeline reloads; Android documents no such quota on `update()`. The documented guidance is about battery: "Avoid updating your widget every minute when the app isn't awake." ([manage and update](https://developer.android.com/develop/ui/compose/glance/glance-app-widget))
- **Passive floor of 30 minutes** for `updatePeriodMillis`. ([advanced widgets](https://developer.android.com/develop/ui/views/appwidgets/advanced))
- **Time limits per update:** before `provideContent`, the WorkManager limit ("currently ten minutes"); a broadcast receiver has about 10 seconds. A local database read is far inside both. ([GlanceAppWidget source](https://github.com/androidx/androidx/blob/androidx-main/glance/glance-appwidget/src/main/java/androidx/glance/appwidget/GlanceAppWidget.kt), [advanced widgets](https://developer.android.com/develop/ui/views/appwidgets/advanced))
- **Widget-picker previews** (Android 15+) are rate-limited to "approximately two calls per hour". Irrelevant to live content. ([generated previews](https://developer.android.com/develop/ui/compose/glance/generated-previews))

DailyQuest only changes on user action and at midnight, so none of these limits bind.

## Day rollover at midnight

This is the one place Android is harder. There is no "reload after this date" policy. Nothing redraws the widget at midnight unless the app arranges it, and a stale widget would show yesterday's Completions as today's.

Options, least to most precise:

| Option | Precision | Cost |
|---|---|---|
| `updatePeriodMillis` at 30 min | Up to 30 min late, later in Doze | Zero code, wakes the app 48 times a day for nothing |
| WorkManager one-off work scheduled for next midnight, rescheduling itself | Minutes late; deferred while the phone is in Doze (idle, screen off, unplugged) | Small, survives reboot on its own |
| Inexact alarm (`AlarmManager.setWindow` / `setAndAllowWhileIdle`) at next midnight | Within the window (10 min minimum on Android 12+); `AllowWhileIdle` fires in Doze | No permission; alarms are cleared on reboot, so re-arm on `BOOT_COMPLETED` |
| Exact alarm (`setExactAndAllowWhileIdle`) | On the minute | Needs `SCHEDULE_EXACT_ALARM`, which is **denied by default on Android 14+** and must be granted by the user in Settings |

Sources: [schedule alarms](https://developer.android.com/develop/background-work/services/alarms/schedule), [Doze and App Standby](https://developer.android.com/training/monitoring-device-state/doze-standby).

Lateness only matters when someone is looking: a phone asleep at 00:00 has nobody reading the widget. Doze defers work only while the device is idle with the screen off, and the deferred work runs when it wakes.

**Recommendation:** inexact alarm with `setAndAllowWhileIdle` at the next local midnight, re-armed each time it fires, plus re-arming on `BOOT_COMPLETED`, `TIME_SET` and `TIMEZONE_CHANGED` (all three are on the list of broadcasts a manifest receiver may still get: [broadcast exceptions](https://developer.android.com/develop/background-work/background-tasks/broadcasts/broadcast-exceptions)). Also call `updateAll` when the app comes to the foreground. Keep `updatePeriodMillis` at a few hours as a safety net. If #211 concludes the app holds the exact-alarm permission for Reminders anyway, the widget can use the exact variant at no extra cost.

The iOS 30-minute retry for an unreadable store (locked after reboot) has a looser analogue: Android's default storage is unavailable until first unlock, and the launcher is not visible before then either. Re-arming on `BOOT_COMPLETED` (sent after first unlock) covers it.

## Completing a Task from the widget

Supported, and more direct than iOS.

- Every tappable element takes an action. For work without opening the app use `actionRunCallback<ToggleCompletionAction>(parameters)` with the Task id in `ActionParameters`, or a plain lambda. ([user interaction](https://developer.android.com/develop/ui/compose/glance/user-interaction))
- `ActionCallback.onAction` is a suspend function run from "a custom async `BroadcastReceiver`" in the app process. It toggles the Completion through the same domain code as Today, then calls `update`. This is the equivalent of `ToggleChecklistItemCompletionIntent`. ([user interaction](https://developer.android.com/develop/ui/compose/glance/user-interaction))
- Glance ships a `CheckBox` with `onCheckedChange`, so a Task row can be a native Material checkbox. ([build UI](https://developer.android.com/develop/ui/compose/glance/build-ui))
- Feedback: iOS needs `invalidatableContent()` to grey the glyph until the reload lands. Android redraws as soon as the handler finishes; a local write is effectively instant.
- Lambda actions run inside a WorkManager worker and cannot start an activity on Android 12+; use `actionStartActivity` for navigation. ([user interaction](https://developer.android.com/develop/ui/compose/glance/user-interaction))

## Deep links

- `actionStartActivity` accepts a class, a `ComponentName`, or a full `Intent`, so `Intent(ACTION_VIEW, "dailyquest://today".toUri())` works, as does launching `MainActivity` with parameters. ([user interaction](https://developer.android.com/develop/ui/compose/glance/user-interaction))
- Put `clickable(actionStartActivity(...))` on the root container to mirror `widgetURL`. Rows with their own action (the checkbox) keep it; the rest of the surface opens the app.
- Unlike iOS small widgets, which allow one tap target for the whole widget, any Android size can have several. Per-Task deep links (open Task detail) are possible if wanted later.
- Glance turns actions into `PendingIntent`s internally; no manual plumbing. ([user interaction](https://developer.android.com/develop/ui/compose/glance/user-interaction))

## Sizes and resizing

iOS has fixed families. Android has one widget the user can stretch across the launcher grid.

- Declared in an `appwidget-provider` XML file: default size in cells (`targetCellWidth`/`targetCellHeight`, Android 12+; `minWidth`/`minHeight` in dp as the fallback for Android 8 to 11), `minResizeWidth/Height`, `maxResizeWidth/Height`, `resizeMode="horizontal|vertical"`. ([create a widget](https://developer.android.com/develop/ui/compose/glance/create-app-widget))
- Cell sizes vary by device and launcher. On a 5x4 phone grid in portrait, n by m cells is roughly (73n - 16) x (118m - 16) dp. ([widget layouts](https://developer.android.com/develop/ui/views/appwidgets/layouts))
- Glance adapts content through `SizeMode`:
  - `Single` (default): one layout regardless of size.
  - `Responsive(setOf(...))`: a small set of layouts prepared up front; the system picks "the best fitting one". Resizing is smooth because nothing is recomputed.
  - `Exact`: recomposed on every size change; "can lead to performance issues and UI jumps", and sizes are less reliable before Android 12.
  ([build UI](https://developer.android.com/develop/ui/compose/glance/build-ui))

**Recommendation:** one widget, `SizeMode.Responsive` with two or three breakpoints mapped onto the iOS families:

| Android size (cells) | Content | iOS family it mirrors |
|---|---|---|
| 2x1 or 2x2 | App streak, "N left" | `systemSmall` |
| 4x2 (default) | App streak, remaining count, Due task rows with checkboxes | `systemMedium` |
| Taller than 4x2 | Same, more rows visible | none (Android bonus) |

Because `LazyColumn` scrolls, the "+N more" cap of 4 rows is not needed at the larger sizes: the list can show every Due task.

Alternative: two separate widgets in the picker ("Streak" and "Today"). More discoverable for some users, more to maintain. Not recommended for v1.

## Theming, Material You and dynamic colour

- Wrap content in `GlanceTheme`. On Android 12+ its default colours are **dynamic**: derived from the user's wallpaper. On older versions it falls back to the Material baseline theme. ([theme guide](https://developer.android.com/develop/ui/compose/glance/theme))
- To use the brand palette instead, pass `ColorProviders(light = ..., dark = ...)` from `glance-material3`, built from the same `ColorScheme` objects the app uses. Light and dark switch automatically. ([theme guide](https://developer.android.com/develop/ui/compose/glance/theme))
- Rounded widget corners follow the system radius on Android 12+; other shapes come from XML drawables, with `values-night` style resource variants respected. ([theme guide](https://developer.android.com/develop/ui/compose/glance/theme))
- Google's quality guidance for widgets, repeated for lock-screen placement, asks for dynamic colour support. ([lock-screen widgets FAQ](https://android-developers.googleblog.com/2025/03/widgets-on-lock-screen-faq.html))

This is a product decision rather than a capability gap. DESIGN.md gives Marker Orange and Ledger Green fixed meanings ("act now", "done"). Full dynamic colour would replace them with wallpaper tones. A workable middle: dynamic colour for the widget background and text so it sits naturally on the home screen, fixed brand colours for the flame and the check. It should be settled alongside the same question for the app itself.

## Lock screen

- iOS `accessoryCircular` and `accessoryRectangular` are small monochrome glyph widgets beside the clock. Android phones have no equivalent slot.
- Android's version is different: starting after Android 16 (QPR1), ordinary home-screen widgets can be placed on a separate lock-screen page. "All widgets are compatible by default"; opting out takes `not_keyguard` in an `xml-36` resource. Launching an activity from there requires the user to unlock. Availability depends on device and Android version, so it reaches a minority of phones. ([lock-screen widgets FAQ](https://android-developers.googleblog.com/2025/03/widgets-on-lock-screen-faq.html))
- No documented equivalent of `privacySensitive()` was found: a Task title shown on that lock-screen page is not redacted by the system. If that matters ("Take Lexapro"), opt the widget out of the lock screen.

## Other differences worth knowing

- **Widget picker preview.** iOS renders the placeholder from sample data. Android needs a static `previewImage` (Android 14 and lower) or `previewLayout` (12+); Android 15+ can show a generated live preview through `providePreview` and `setWidgetPreviews`. ([generated previews](https://developer.android.com/develop/ui/compose/glance/generated-previews), [create a widget](https://developer.android.com/develop/ui/compose/glance/create-app-widget))
- **Prompting to add the widget.** Android can ask from inside the app: `GlanceAppWidgetManager.requestPinGlanceAppWidget` (API 26+, if the launcher supports it). iOS has no equivalent. A candidate for the end of Onboarding. ([pin in app](https://developer.android.com/develop/ui/compose/glance/pin-in-app))
- **Loading and error layouts.** `initialLayout` must be `@layout/glance_default_loading_layout`; a composition failure shows Glance's error layout unless `onCompositionError` is overridden. ([create a widget](https://developer.android.com/develop/ui/compose/glance/create-app-widget), [GlanceAppWidget source](https://github.com/androidx/androidx/blob/androidx-main/glance/glance-appwidget/src/main/java/androidx/glance/appwidget/GlanceAppWidget.kt))
- **Launcher variance.** The launcher is a third-party app on many phones (Samsung, Xiaomi, others). Grid size, padding and corner treatment differ. iOS has one host; Android layouts need to tolerate a range of sizes.
- **Force stop.** If the user force-stops the app, alarms are cleared and the widget freezes until the app is opened again. ([schedule alarms](https://developer.android.com/develop/background-work/services/alarms/schedule))

## Parity table

| iOS Widget feature | Android (Glance 1.2.0) | Notes |
|---|---|---|
| Today's Due tasks | Yes | Better: `LazyColumn` scrolls, no 4-row cap needed |
| Remaining count | Yes | |
| Next-up Task | Yes | |
| App streak | Yes | Same reader logic, ported |
| Empty state | Yes | |
| Deep link into the app | Yes | `actionStartActivity`; several tap targets allowed at any size |
| Complete a Task from the widget | Yes | `actionRunCallback` or `CheckBox`; immediate redraw |
| Shared snapshot via App Group | Not needed | Widget code runs in the app process, reads the same database |
| In-app change refreshes the widget | Yes | `updateAll`, immediate, no refresh budget |
| Reload at midnight | Manual | App schedules its own alarm; not exact without a user-granted permission |
| Small and medium families | Yes, as one resizable widget | `SizeMode.Responsive` breakpoints |
| Light and dark | Yes | |
| Brand colours | Yes | Or Material You dynamic colour on Android 12+ |
| Brand font (SF Rounded or any custom font) | No | System fonts only |
| Lock-screen circular and rectangular | No | Android 16 QPR1+ can show the normal widget on a lock-screen page on some devices |
| Privacy redaction of titles when locked | No | Opt out of lock-screen placement instead |
| Tap feedback via `invalidatableContent` | Not needed | Redraw follows the write directly |
| Widget gallery placeholder from sample data | Partial | Static preview below Android 15, generated preview on 15+ |

## Open questions surfaced

1. **Midnight rollover mechanism.** Inexact alarm versus sharing the exact-alarm permission with Reminders. Depends on #211.
2. **Dynamic colour versus fixed brand palette**, for the widget and the app together. A product and design decision (`PRODUCT.md`, `DESIGN.md`).
3. **One resizable widget or two picker entries**, and the exact breakpoints. Best settled with the Material 3 prototype.
4. **Lock-screen placement:** allow by default or opt out for title privacy.
5. **Prompt to add the widget** at the end of Onboarding: a small Android-only addition that would bend "full parity".
6. **Typography on Android** in general: the widget cannot use a custom font, so if the app picks a rounded brand typeface the widget will not match it.
