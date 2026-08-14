# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Users

Habit beginners — people who have tried habit apps before and abandoned them. They open DailyQuest twice a day:

- **Morning:** to see what's due today and get oriented.
- **Evening:** to check things off and avoid breaking the chain.

The job is not planning or analysis. It is a fast, low-friction confirmation that today counted.

## Product Purpose

DailyQuest helps someone become the kind of person who keeps a habit, by making each day's commitment small enough to be nearly impossible to fail and visible enough to be worth continuing.

Success is a returning user who checks in on most days and does not feel punished on the days they miss.

## Positioning

Identity-first habit tracking. Every habit carries an **identity tag** (the person this habit votes for) and a **tiny version** (the smallest action that still counts). A generic checklist app can copy the checkbox; it cannot copy the framing that the habit exists to cast a vote for who you are becoming, with a floor low enough that skipping is never the easier option.

This framing is durable product truth. Future work must preserve it — identity tag and tiny version are not decorative metadata.

## Operating Context

- Used on iPhone, in short bursts, often one-handed, at the edges of the day.
- The **home-screen widget** is a first-class surface: it shows today's habits, remaining count, next-up habit, and the current streak, and is frequently the only thing the user looks at.
- **Local notifications** fire at each habit's cue time and are often the entry point into the app.
- Onboarding is a three-step first run: identity framing → pick 1–3 starter habits from a fixed catalog → notification permission (skippable).
- Habits have a schedule (daily, or specific weekdays), so on any given day some habits are due and others are deliberately not. Both states are visible on Today.

## Capabilities and Constraints

**Confirmed capabilities**

- Today screen split into *due today* and a collapsible *not scheduled today* section.
- Create, edit, archive, and delete habits, with inline validation in the editor.
- Per-habit detail with statistics and a completion **heatmap**.
- **Streaks** — per-habit current streak, and an app-level streak surfaced on the widget.
- Reminders at a per-habit cue time via local notifications, rescheduled on launch.
- Widget reading a shared snapshot through an App Group, with deep links back into the app.

**Constraints**

- **Local-only for now.** No account, no server, no network calls, no analytics. Data lives in SwiftData inside an App Group. This is the current state, *not* a stated forever-principle — sync and backup are undecided, so do not design as if either exists, and do not present "on-device only" as a permanent product promise.
- iOS 26 minimum, SwiftUI, Swift 6 strict concurrency.
- No localization today; copy is English-only.

**Terminology (use these words, not synonyms)**

- *Habit* — the tracked commitment.
- *Identity tag* — who this habit votes for.
- *Tiny version* — the smallest action that still counts.
- *Cue time* — when the reminder fires.
- *Streak*, *Today*, *not scheduled today*.

## Brand Commitments

- Name: **DailyQuest**.
- Voice: plain, warm, second person, encouraging without cheerleading. Existing onboarding copy sets the register ("Small habits, big change"; "Choose 1–3 to start. You can always add more later."). Match it.
- No shaming or loss-framing language around missed days.
- An existing design system lives in `Packages/Core/Sources/Core/UI/DesignSystem` and is the incumbent visual authority; it is recorded separately, not here.

## Evidence on Hand

- **No social proof of any kind exists.** No testimonials, users, ratings, reviews, download counts, benchmarks, press, or case studies. Never fabricate them, and never invent a metric.
- Aspirational and motivational voice copy *is* acceptable — the line is between how the product speaks and claims presented as fact.
- **`README.md` is stale.** It is a leftover iOS coding-exercise template about a GitHub repository browser and has nothing to do with DailyQuest. Do not treat it as product truth.
- Real content available for design work: the fixed starter-habit catalog (`StarterHabit.catalog`), existing onboarding and editor copy, and seeded debug data.

## Product Principles

1. **The floor is never failure.** Every habit has a tiny version; the product's job is to make the smallest version obviously available on a bad day.
2. **Two taps, twice a day.** The core loop is check-in, not configuration. Depth (detail, heatmap, editing) stays one level down and never taxes the daily path.
3. **Identity over accounting.** Numbers exist to show continuity, not to score the person. Streaks encourage; they do not punish.
4. **Glanceable first.** Widget and notification are real surfaces, not extras — the same truth must read correctly without opening the app.
5. **Native, not ported.** Structure, navigation, and controls follow the HIG; the brand lives in tint, type, motion, and copy.

## Accessibility & Inclusion

No product-specific standard has been established beyond platform expectations: Dynamic Type, VoiceOver labels on interactive elements, 44×44 pt touch targets, and correct behavior in both Light and Dark Mode.
