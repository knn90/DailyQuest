# DailyQuest

Identity-first habit tracking: each habit votes for who the person is becoming, with a floor low enough that skipping is never the easier option.

## Language

### Habits

**Habit**:
A recurring commitment the person tracks, with a title, a Schedule and optionally an Identity tag, a Tiny version and a Cue time.
_Avoid_: task, quest, goal, routine

**Identity tag**:
The kind of person a Habit votes for ("a reader"). Core to the product, not decorative metadata.
_Avoid_: label, category, tag

**Tiny version**:
The smallest action that still counts as doing the Habit.
_Avoid_: minimum, fallback, easy mode

**Cue time**:
The time of day a Habit's Reminder fires.
_Avoid_: reminder time, alarm

**Starter habit**:
A Habit from the fixed catalog offered during Onboarding.
_Avoid_: template, preset

**Active habit**:
A Habit that is not archived.

**Archived habit**:
A Habit retired from Today and the Widget while its history is kept.
_Avoid_: deleted, hidden, paused

### Scheduling

**Schedule**:
Which days a Habit is expected: daily, or a set of weekdays.
_Avoid_: frequency, recurrence

**Due**:
An Active habit whose Schedule includes the given day.
_Avoid_: active on, scheduled today

**Not scheduled today**:
An Active habit whose Schedule excludes today; still reachable and completable on Today.
_Avoid_: off-schedule, skipped, inactive

### Progress

**Completion**:
The record that a Habit was done on a given day; at most one per Habit per day.
_Avoid_: check-in, log, entry

**Streak**:
The run of consecutive scheduled days a Habit was completed. Days outside the Schedule neither extend nor break it, and an unfinished today doesn't break it.
_Avoid_: chain, combo

**Best streak**:
The longest Streak in a Habit's history.
_Avoid_: record, max streak

**App streak**:
The highest current Streak among today's Due habits, shown on the Widget.
_Avoid_: global streak, overall streak

**Heatmap**:
The grid of a Habit's Completions over recent weeks, one cell per day.
_Avoid_: calendar, contribution graph

### Surfaces

**Today**:
The screen showing today's Due habits and the Not scheduled today section.
_Avoid_: home, dashboard

**Widget**:
The home-screen surface showing today's Due habits, remaining count, next-up Habit and the App streak.

**Reminder**:
A local notification for one Habit, fired at its Cue time.
_Avoid_: alert, push

**Onboarding**:
The first run: identity framing, choosing 1–3 Starter habits, then notification permission.
_Avoid_: setup, tutorial
