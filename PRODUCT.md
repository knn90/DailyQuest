# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Users

People who want a short list of recurring tasks to clear each day. They open DailyQuest twice a day:

- **Morning:** to see what's due today and get oriented.
- **Evening:** to check things off and avoid breaking the chain.

The job is not planning or analysis. It is a fast, low-friction confirmation that today counted.

## Product Purpose

DailyQuest helps someone clear a short list of recurring tasks each day, by making today's list quick to confirm and the run of days visible enough to be worth continuing.

Success is a returning user who checks in on most days and does not feel punished on the days they miss.

## Positioning

A daily checklist: tasks on a schedule, a reminder at the right time, and a streak for showing up.

The wording and concepts stay general on purpose, so the same packages can be embedded in another app as its daily checklist. A task carries a title, a schedule, an optional description and an optional cue time, and nothing that assumes why the person is doing it.

## Operating Context

- Used on iPhone, in short bursts, often one-handed, at the edges of the day.
- The **home-screen widget** is a first-class surface: it shows today's tasks, remaining count, next-up task, and the current streak, and is frequently the only thing the user looks at.
- **Local notifications** fire at each task's cue time and are often the entry point into the app.
- Onboarding is a three-step first run: a framing screen → pick 1–3 starter tasks from a fixed catalog → notification permission (skippable). Its copy still speaks of habits and is due a rewrite (#182).
- Tasks have a schedule (daily, or specific weekdays), so on any given day some tasks are due and others are deliberately not. Both states are visible on Today.

## Capabilities and Constraints

**Confirmed capabilities**

- Today screen split into *due today* and a collapsible *not scheduled today* section.
- Create, edit, archive, and delete tasks, with inline validation in the editor.
- Per-task detail with statistics and a completion **heatmap**.
- **Streaks** — per-task current streak, and an app-level streak surfaced on the widget.
- Reminders at a per-task cue time via local notifications, rescheduled on launch.
- Widget reading a shared snapshot through an App Group, with deep links back into the app.

**Constraints**

- **Local-only for now.** No account, no server, no network calls, no analytics. Data lives in SwiftData inside an App Group. This is the current state, *not* a stated forever-principle — sync and backup are undecided, so do not design as if either exists, and do not present "on-device only" as a permanent product promise.
- iOS 18 minimum, SwiftUI, Swift 6 strict concurrency.
- No localization today; copy is English-only.

**Terminology**: use the glossary in `CONTEXT.md`.

## Brand Commitments

- Name: **DailyQuest**.
- Voice: plain, warm, second person, encouraging without cheerleading. Existing copy sets the register ("Choose 1–3 to start. You can always add more later."; "Get back on track — don't miss twice."). Match it.
- No shaming or loss-framing language around missed days.
- An existing design system lives in `Packages/Core/Sources/Core/UI/DesignSystem` and is the incumbent visual authority; it is recorded separately, not here.

## Evidence on Hand

- **No social proof of any kind exists.** No testimonials, users, ratings, reviews, download counts, benchmarks, press, or case studies. Never fabricate them, and never invent a metric.
- Aspirational and motivational voice copy *is* acceptable — the line is between how the product speaks and claims presented as fact.
- Real content available for design work: the fixed starter catalog (`StarterHabit.catalog`), existing onboarding and editor copy, and seeded debug data.

## Product Principles

1. **A missed day is never failure.** The product answers a miss with a nudge to come back, never with a penalty.
2. **Two taps, twice a day.** The core loop is check-in, not configuration. Depth (detail, heatmap, editing) stays one level down and never taxes the daily path.
3. **Continuity over accounting.** Numbers exist to show continuity, not to score the person. Streaks encourage; they do not punish.
4. **Glanceable first.** Widget and notification are real surfaces, not extras — the same truth must read correctly without opening the app.
5. **Native, not ported.** Structure, navigation, and controls follow the HIG; the brand lives in tint, type, motion, and copy.

## Accessibility & Inclusion

No product-specific standard has been established beyond platform expectations: Dynamic Type, VoiceOver labels on interactive elements, 44×44 pt touch targets, and correct behavior in both Light and Dark Mode.
