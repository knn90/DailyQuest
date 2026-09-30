# DailyQuest

Identity-first habit tracking for iOS. Every habit carries an **identity tag** — the person this habit votes for — and a **tiny version**: the smallest action that still counts, so skipping is never the easier option.

The daily loop is two taps, twice a day: open Today to see what's due, check it off in the evening.

## Features

- **Today** — habits due today, plus a collapsible *not scheduled today* section so every active habit stays reachable on any weekday.
- **Habits** — create, edit, archive and delete in one screen, with inline validation, per-habit statistics and an 18-week completion heatmap.
- **Streaks** — per-habit current streak, and an app-level streak on the widget.
- **Reminders** — a local notification at each habit's cue time, rescheduled on launch.
- **Home-screen widget** — today's habits, remaining count, next-up habit and streak, with one-tap completion via an App Intent and deep links back into the app.

Data is local only: SwiftData inside an App Group. No account, no server, no network calls, no analytics.

## Requirements

- iOS 18+ (deployment target)
- Xcode 26+ (`swift-tools-version: 6.2`)
- Swift 6 language mode (strict concurrency)

## Getting started

```bash
open DailyQuest.xcworkspace
```

Select the `DailyQuest` scheme and run. Signing uses team `RR9SG6C2AJ` and App Group `group.co.kndev.DailyQuest`; point both at your own team and group to run on device.

## Project layout

| Path | What lives there |
|---|---|
| `DailyQuest/` | App target — `RootCoordinator`, `MainTabView`, `ViewFactory` (manual DI) |
| `DailyQuestWidget/` | Widget extension and its App Intent |
| `Packages/Core/` | Shared kernel — SwiftData store, streak calculation, App Group access, design system |
| `Features/` | Local SPM packages, one per feature: `Today`, `Habit`, `Reminders`, `Onboarding` |

Architecture is MVVM-C with `@Observable` view models and manual dependency injection through `ViewFactory`. Each feature package defines its own narrow service protocol over `Core`.

## Tests

Tests live in the packages, not the app target — run them per package, from the package directory:

```bash
for p in Packages/Core Features/Today Features/Habit Features/Onboarding Features/Reminders; do (cd "$p" && xcodebuild test -scheme "$(basename "$p")" -destination 'platform=iOS Simulator,name=iPhone 17'); done
```

Swift Testing throughout, at the store, service and view-model layers — 222 tests as of 1.0.

## Product and design context

- [`PRODUCT.md`](PRODUCT.md) — users, purpose, positioning, principles.
- [`DESIGN.md`](DESIGN.md) — the design system: palette, typography, spacing, component specs.

Both are the source of truth for anything that changes what the app says or how it looks.
