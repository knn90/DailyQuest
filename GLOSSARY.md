# DailyQuest

A daily checklist: tasks on a schedule, a reminder at the right time, and a streak for showing up.

## Language

### Tasks

**Task**:
Something the person does on its scheduled days.
_Code_: `ChecklistItem` (Swift reserves `Task`)
_Avoid_: habit, quest, goal, routine

**Description**:
Free text about a Task.
_Code_: `details`
_Avoid_: note, label

**Cue time**:
The time of day a Task's Reminder fires.
_Avoid_: reminder time, alarm

**Starter task**:
A Task from the fixed catalog offered during Onboarding.
_Avoid_: starter habit, template, preset

**Archived task**:
A Task retired from Today and the Widget while its history is kept; every other Task is an Active task.
_Avoid_: deleted, hidden, paused

### Scheduling

**Schedule**:
Which days a Task is expected: every N days, weeks (on chosen weekdays), months or years, counted from its Start day.
_Avoid_: frequency, recurrence

**Start day**:
The day a Task's Schedule counts from; the Task isn't Due before it.
_Avoid_: start date, anchor, begin date

**Due**:
An Active task whose Schedule includes the given day.
_Avoid_: active on, scheduled today

**Not scheduled today**:
An Active task whose Schedule excludes today; still completable on Today.
_Avoid_: skipped, inactive, off-schedule

### Progress

**Completion**:
The record that a Task was done on a given day; at most one per Task per day.
_Avoid_: check-in, log, entry

**Streak**:
Consecutive scheduled days a Task was completed; days off the Schedule and an unfinished today don't break it.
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
Today switching to the new calendar day, including after a time-zone change.

**Widget**:
The home-screen surface for today's Due tasks and the App streak.

**Reminder**:
A local notification for one Task, fired at its Cue time.
_Avoid_: alert, push

**Onboarding**:
The first-run flow where the person picks Starter tasks.
_Avoid_: setup, tutorial
