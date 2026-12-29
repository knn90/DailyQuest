# DailyQuest

A daily checklist for iOS: tasks on a schedule, a reminder at the right time, and a streak for showing up.

The daily loop is two taps, twice a day: open Today to see what's due, check it off in the evening.

## Features

- **Today** — tasks due today, plus a collapsible *not scheduled today* section so every active task stays reachable on any weekday.
- **Tasks** — create, edit, archive and delete in one screen, with inline validation, per-task statistics and an 18-week completion heatmap.
- **Streaks** — per-task current streak, and an app streak on the widget.
- **Reminders** — a local notification at each task's cue time, rescheduled on launch.
- **Home-screen widget** — today's tasks, remaining count, next-up task and streak, with one-tap completion via an App Intent and deep links back into the app.

Data is local only: SwiftData inside an App Group. No account, no server, no network calls, no analytics.

## Requirements

- iOS 18+ (deployment target)
- Xcode 26+
- Swift 6 language mode (strict concurrency)

## Getting started

```bash
open ios/DailyQuest.xcworkspace
```

Select the `DailyQuest` scheme and run. Signing uses team `RR9SG6C2AJ` and App Group `group.co.kndev.DailyQuest`; point both at your own team and group to run on device.

## Project layout

| Path | What lives there |
|---|---|
| `ios/DailyQuest/` | App target — `RootCoordinator`, `MainTabView`, `ViewFactory` (manual DI) |
| `ios/DailyQuestWidget/` | Widget extension and its App Intent |
| `ios/Packages/Core/` | Shared kernel — SwiftData store, streak calculation, App Group access, design system |
| `ios/Features/` | Local SPM packages, one per feature: `Today`, `ChecklistItem`, `Reminders`, `Onboarding` |
| `.sandcastle/` | DailyQuest's setup for the AFK loop (the [`afk-loop`](https://github.com/knn90/afk-loop) package; Node, Tart VMs), run with `npx --prefix .sandcastle afk-loop run` (or `smoke`, `build-image`): see [`.sandcastle/README.md`](.sandcastle/README.md) |

Architecture is MVVM-C with `@Observable` view models and manual dependency injection through `ViewFactory`. Each feature package defines its own narrow service protocol over `Core`.

## Tests

Tests live in the packages, not the app target, and use Swift Testing throughout. The command to run them all is in [`docs/agents/coding-standards-ios.md`](docs/agents/coding-standards-ios.md#verifying-a-change).

## Product and design context

- [`PRODUCT.md`](PRODUCT.md) — users, purpose, positioning, principles.
- [`DESIGN.md`](DESIGN.md) — the design system: palette, typography, spacing, component specs.

## Copyright

Copyright © 2026 Khoi Nguyen. All rights reserved.
