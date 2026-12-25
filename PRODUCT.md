# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios, android

## Users

People who want a short list of recurring tasks to clear each day. They open DailyQuest twice a day:

- **Morning:** to see what's due today and get oriented.
- **Evening:** to check things off and keep the streak going.

The job is not planning or analysis. It is a fast, low-friction confirmation that today counted.

## Product Purpose

DailyQuest helps someone clear a short list of recurring tasks each day, by making today's list quick to confirm and the run of days visible enough to be worth continuing.

Success is a returning user who shows up on most days and does not feel punished on the days they miss.

## Positioning

A daily checklist: tasks on a schedule, a reminder at the right time, and a streak for showing up.

The wording and concepts stay general on purpose, so the same packages can be embedded in another app as its daily checklist.

## Operating Context

- Used on a phone, in short bursts, often one-handed, at the edges of the day.
- The **home-screen widget** is a first-class surface: it shows today's tasks, remaining count, and the app streak (plus the next-up task on the iOS lock screen), and is frequently the only thing the user looks at.
- **Local notifications** fire at each task's cue time and are often the entry point into the app.
- Onboarding is a three-step first run: a framing screen → pick 1–3 starter tasks from a fixed catalog → notification permission (skippable; no such step on Android 12 and earlier, where none is needed).
- Notification permission is asked for only when the user does something that needs it (switching a task's reminder on), never at launch and never unprompted. Without it, the editor shows the reminder off but keeps the task's cue time.
- Tasks have a schedule (every N days, every N weeks on chosen weekdays, every N months or every N years, from a start day; Android: daily or weekdays only, for now), so on any given day some tasks are due and others are deliberately not. Both states are visible on Today.

## Capabilities and Constraints

**Confirmed capabilities**

- Today screen split into *due today* and a collapsible *not scheduled today* section.
- Create, edit, archive, and delete tasks, with inline validation in the editor.
- Per-task detail with statistics and a completion **heatmap**.
- **Streaks** — per-task current streak, and an app streak surfaced on the widget.
- Reminders at a per-task cue time via local notifications, rescheduled on launch and on returning to the app.
- Widget showing today's state without opening the app, with a way back into it.

**Constraints**

- **Local-only for now.** No account, no server, no network calls, no analytics. Data lives on the device (see the per-platform table below). This is the current state, *not* a stated forever-principle — sync and backup are undecided, so do not design as if either exists, and do not present "on-device only" as a permanent product promise.
- No localization today; copy is English-only.
- Phones only.

**Per-platform tech**

| | iOS (`ios/`) | Android (`android/`) |
|---|---|---|
| Minimum OS | iOS 18 | Android 8 (min SDK 26) |
| UI | SwiftUI | Jetpack Compose, Material 3 |
| Language | Swift 6, strict concurrency | Kotlin |
| Data | SwiftData inside an App Group | Room database; flags in Preferences DataStore |
| Widget data | a shared snapshot read through the App Group | the app database, read directly |

**Terminology**: use the glossary in `GLOSSARY.md`.

## Brand Commitments

- Name: **DailyQuest**.
- Voice: plain, warm, second person, encouraging without cheerleading. Existing copy sets the register ("Choose 1–3 to start. You can always add more later."; "Get back on track — don't miss twice."). Match it.
- No shaming or loss-framing language around missed days.
- The design system is the visual authority and is recorded separately, not here: the root `DESIGN.md` holds the brand and the iOS record (implemented in `ios/Packages/Core/Sources/Core/UI/DesignSystem`); `android/DESIGN.md` holds its Material 3 translation (implemented in `android/core`).

## Evidence on Hand

- **No social proof of any kind exists.** No testimonials, users, ratings, reviews, download counts, benchmarks, press, or case studies. Never fabricate them, and never invent a metric.
- Aspirational and motivational voice copy *is* acceptable — the line is between how the product speaks and claims presented as fact.
- Real content available for design work: the starter tasks (`StarterChecklistItem.catalog`), existing onboarding and editor copy, and seeded debug data.

## Product Principles

1. **A missed day is never failure.** The product answers a miss with a nudge to come back, never with a penalty.
2. **Two taps, twice a day.** The core loop is checking off, not configuration. Depth (detail, heatmap, editing) stays one level down and never taxes the daily path.
3. **Continuity over accounting.** Numbers exist to show continuity, not to score the person. Streaks encourage; they do not punish.
4. **Glanceable first.** Widget and notification are real surfaces, not extras — the same truth must read correctly without opening the app.
5. **Native, not ported.** Structure, navigation, and controls follow the platform's guidelines (HIG on iOS, Material 3 on Android); the brand lives in tint, type, motion, and copy.

## Accessibility & Inclusion

No product-specific standard has been established beyond platform expectations: text that scales with the system setting (Dynamic Type on iOS, font scale on Android), screen-reader labels on interactive elements (VoiceOver / TalkBack), minimum touch targets (44×44 pt on iOS, 48×48 dp on Android), and correct behavior in both Light and Dark Mode.
