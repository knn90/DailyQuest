# Grill log — #153

## Q1 — Where does the weekday filter live after the split?

The AC ("the schedule-filtered read is implemented in terms of the unfiltered one") forces the
filter out of `localHabits(activeOn:)`, which matches on `LocalHabit.scheduleKindRaw`, and onto
the domain `Schedule.isScheduled(on:calendar:)`.

Codebase check (`LocalHabit.toDomain()`): the two predicates agree on every value the app can
write — `LocalHabit(from:)` only ever writes `"daily"` or `"weekdays"`. They diverge on one
unreachable input: an unknown `scheduleKindRaw` is filtered OUT today (`default: return false`)
but `toDomain()` resolves it to `.daily`, so it would be INCLUDED afterwards.

**Resolved: domain filter.** Accepted divergence for corrupt/hand-written rows only; a corrupt row
surfacing as a daily habit is a friendlier failure than silently vanishing. The three existing
paired-read tests remain the regression guard.

No other open decisions — schema, DTO, callers and non-goals are all pinned by the ticket.
