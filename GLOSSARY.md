# DailyQuest

A daily checklist: tasks on a schedule, a reminder at the right time, and a streak for showing up.

This is the target language; write new prose and UI copy in it.

## Language

### Tasks

**Task**:
Something the person does on its scheduled days, with a title, a Schedule and optionally a Description and a Cue time. Code name `ChecklistItem`, because Swift reserves `Task`.
_Avoid_: habit, quest, goal, routine

**Description**:
Free text about a Task. Code name `details`.
_Avoid_: identity tag, tiny version, 2-minute version, note, label

**Cue time**:
The time of day a Task's Reminder fires.
_Avoid_: reminder time, alarm

**Starter task**:
A Task from the fixed catalog offered during Onboarding.
_Avoid_: starter habit, template, preset

**Active task**:
A Task that is not archived.
_Avoid_: current, enabled

**Archived task**:
A Task retired from Today and the Widget while its history is kept.
_Avoid_: deleted, hidden, paused

### Scheduling

**Schedule**:
Which days a Task is expected: every N days, every N weeks on a set of weekdays, every N months on a day of the month, or every N years on a month and day, counted from its Start day. N is 1–99. Every day is every 1 day; a set of weekdays is every 1 week. A month without that day uses its last day.
_Avoid_: frequency, recurrence

**Start day**:
The calendar day a Task's Schedule counts from. The Task isn't Due before it, though it's still completable; Streak, Best streak and Heatmap read the Schedule's pattern back past it to the day the Task was created.
_Avoid_: start date, anchor, begin date

**Due**:
An Active task whose Schedule includes the given day.
_Avoid_: active on, scheduled today

**Not scheduled today**:
An Active task whose Schedule excludes today; still reachable and completable on Today.
_Avoid_: skipped, inactive

### Progress

**Completion**:
The record that a Task was done on a given day; at most one per Task per day.
_Avoid_: check-in, log, entry

**Streak**:
The run of consecutive scheduled days a Task was completed. Days outside the Schedule neither extend nor break it, and an unfinished today doesn't break it.
_Avoid_: chain, combo

**Best streak**:
The longest Streak in a Task's history.
_Avoid_: record, max streak

**App streak**:
The highest current Streak among today's Due tasks, shown on the Widget.
_Avoid_: global streak, overall streak

**Heatmap**:
The grid of a Task's Completions over recent weeks, one cell per day.
_Avoid_: calendar, contribution graph

### Surfaces

**Today**:
The screen showing today's Due tasks and the Not scheduled today section.
_Avoid_: home, dashboard

**Day rollover**:
Today moving to the new day when the calendar date changes, including when the device's time zone moves it to another day, whether the app is open or returns later.

**Widget**:
The home-screen surface showing today's Due tasks, remaining count, next-up Task and the App streak.

**Reminder**:
A local notification for one Task, fired at its Cue time.
_Avoid_: alert, push

**Onboarding**:
The first run: a framing screen, choosing 1–3 Starter tasks, then notification permission.
_Avoid_: setup, tutorial
