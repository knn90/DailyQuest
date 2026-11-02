# How iOS can keep Reminders firing while the app stays closed

Research for [#339](https://github.com/knn90/DailyQuest/issues/339), map [#336](https://github.com/knn90/DailyQuest/issues/336). Facts only: how many Reminders to hold ahead is a separate decision.

Retrieved 2026-11-02. Local probes used the iOS 26.4 SDK headers and macOS 26.4.

## Short answer

- Once added, Reminders fire with the app closed. Nothing adds more without running app code.
- iOS gives no guaranteed way to run that code while the app stays closed. Top-up is only certain when the person opens the app.
- 64 pending requests per app, shared across all Tasks.
- No repeating trigger fits every N days or weeks at a Cue time. `UNTimeIntervalNotificationTrigger` repeats that way, but its phase comes from the moment it was added and it drifts from the Cue time.

## Source strength

- **Doc**: current Apple documentation or SDK header.
- **Legacy doc**: Apple documentation for the deprecated `UILocalNotification`, iOS 4 to 10.
- **Staff**: Apple engineer on the Developer Forums. Authoritative, but not a documented contract.
- **Probe**: local run. `nextTriggerDate()` on macOS, not a delivered notification on iOS.

## Pending limit

- 64 simultaneous active or pending requests per app, "a system limit and there is no way around it". [Staff, Jan 2026][thread-64]
- `UNUserNotificationCenter` and `add(_:withCompletionHandler:)` state no limit. [Doc][add] The only statement of 64 in documentation is legacy. [Legacy doc][uilocal]
- It is per app, so every Task draws on the same 64. No per-Task allowance exists. [Staff][thread-64]
- Over the limit, "the system keeps the soonest-firing 64 notifications (with automatically rescheduled notifications counting as a single notification) and discards the rest". [Legacy doc][uilocal]
- `UNError.Code` has no limit-exceeded code, so no documented error marks a dropped request. [Doc][unerror]
- Current docs don't confirm that soonest-firing rule or the repeats-count-as-one rule for `UNNotificationRequest`.
- Pending requests are readable with `pendingNotificationRequests()`. [Doc][pending]

In this repo today, `UNNotificationReminderService` uses one repeating request for `.daily` and one per weekday otherwise, so a Task holds 1 to 7 requests. All of them count toward the same 64 alongside any one-shot Reminders.

## Requests persist; firing does not wake the app

- The system delivers on its own: "If the delivery of the notification occurs when your app isn't running or in the background, the system interacts with the user for you." [Doc][local]
- A request "remains active until its trigger condition is met, or you explicitly cancel it". [Doc][local]
- A one-shot request is delivered once. A repeating one is rescheduled by the system automatically. [Doc][repeats]
- A delivered Reminder gives the app no background run. The only documented delivery-time extension point, `UNNotificationServiceExtension`, is for remote notifications. [Doc][nse]
- Adding a request with a pending identifier replaces it. [Doc][request]

## Background refresh

Not reliable for top-up, and weakest in exactly this case.

| Fact | Source |
| --- | --- |
| `earliestBeginDate` is a lower bound only: the system "doesn't guarantee launching the task at the specified date" | [Doc][earliest] |
| One refresh task pending at a time, up to 30 seconds of runtime | [Doc][submit], [Doc][strategies] |
| The system decides when to launch | [Doc][strategies] |
| Needs the `fetch` background mode; the repo has none today | [Doc][bgrefresh] |
| Background App Refresh is off in Low Power Mode, and the person can turn it off | [Doc][status] |
| "The system aligns these tasks with app usage history. Frequently used apps have an increased chance of being scheduled" | [WWDC25 227][wwdc25] |
| No mechanism for "Running code at some specific time in the background" or "periodically at a guaranteed interval" | [Staff][limits] |
| "there are common scenarios where it won't grant you _any_ background execution time at all" | [Staff][limits] |
| Removing the app from the app switcher stops background fetch "until after the user manually launches the app again" | [Staff, 2020][forcequit] |
| Apple keeps force-quit behaviour undocumented because it "reserves the right to change" it | [Staff, 2025][forcequit2] |

An app left closed for weeks has little usage history to earn refresh, and one swiped away gets none. Refresh can extend how long Reminders last, but no source makes it dependable.

The WWDC20 session on the factors behind this, `Background execution demystified`, [is currently unavailable from Apple][resources], so it isn't cited here.

## Repeating triggers

| Schedule | `UNCalendarNotificationTrigger(repeats: true)` | Note |
| --- | --- | --- |
| Every day | Fits | `hour`, `minute` |
| Every week | Fits, one request per weekday | `weekday`, `hour`, `minute` |
| Every month | Fits only for day 1 to 28 | `day`, `hour`, `minute` |
| Every 2, 3, 4 or 6 months | Fits as 6, 4, 3 or 2 yearly requests | `month`, `day`; same day limit. Derived, not documented |
| Every year | Fits, except Feb 29 | `month`, `day`, `hour`, `minute` |
| Every N days, N ≥ 2 | No | Except multiples of 7, which reduce to the N-weeks row |
| Every N weeks, N ≥ 2 | No | Components match calendar fields, with no "every Nth" concept |
| Every 5, 7, 8, 9, 10 or 11 months, or longer | No | |
| Every N years, N ≥ 2 | No | |

- Matching is on date components, per `UNCalendarNotificationTrigger`. [Doc][calendar] The trigger takes only components and `repeats`, with no start date or interval. [Doc: `UNNotificationTrigger.h`, iOS 26.4 SDK]
- Probe: fields a month doesn't have roll over instead of skipping. `day = 31`, read in November, gives Dec 1. `month = 2, day = 29`, read in 2026, gives Mar 1, 2027. Apple doesn't document this, and iOS delivery is untested.
- Probe: a repeating trigger with a full past date returns `nil`, so `year` can't carry an every-N-years repeat.

### `UNTimeIntervalNotificationTrigger(repeats: true)`

It accepts every N days or weeks as seconds, and fits only loosely.

- The trigger is elapsed seconds, "after the number of seconds you specify elapses". [Doc][interval] It has no calendar, Cue time or start date. [Doc: `UNNotificationTrigger.h`, iOS 26.4 SDK]
- Minimum 60 seconds when repeating. Below that it throws `time interval must be at least 60 if repeating`. No documented maximum; 3650 days was accepted. [Probe]
- **Phase**: the first fire is the add moment plus one interval. For a Reminder to land on a Cue time, the add moment must be exactly one interval before a Cue time. The app can only add while running, so an arbitrary launch can't produce that.
- **Resync**: re-adding with the same identifier replaces the request, so it would restart the interval. `ReminderSync` reschedules on every launch today.
- **DST**: elapsed seconds ignore DST. Probe in America/New_York, added at 03:30 EST: +365 days gives 04:30 EDT, one hour off wall-clock time.
- **Time zones**: shifts by the zone difference after travel, for the same reason, and doesn't correct itself.
- **Clock changes**: one developer reports a manual clock change firing a time interval trigger early. [Unanswered forum post][clock] Unconfirmed.
- Apple doesn't document whether repeats anchor to the scheduled or delivered time, so accumulated drift is unknown.

### One-shot calendar triggers

The discarded #335 build used these. A full `year`, `month`, `day`, `hour`, `minute` trigger targets one Cue time.

- Each counts as one of the 64, per request. [Staff][thread-64]
- Components without `timeZone` resolved in the current zone in the probe: 09:00 in both New York and Ho Chi Minh City. Apple doesn't state how a trigger behaves when the zone changes after it's added. The legacy API described nil as absolute GMT and a set zone as wall-clock [Legacy doc][legacytz], which doesn't transfer to components. Delivery after travel is untested.
- Probe, New York: a Cue time in the spring gap (02:30 on 2027-03-14) resolves to 03:30 EDT. One in the autumn repeat (01:30 on 2027-11-07) resolves to the first, EDT, instance.

## Other ways to run code

- **Background push**: needs a server, the system decides when to launch, and it stops after app switcher removal. [Doc][strategies], [Staff][forcequit]
- **Visible push**: needs a server. Would replace local Reminders rather than top them up.
- **Widget timeline reloads**: the extension runs on a budget, typically 40 to 70 refreshes a day for a Widget the person views often, less for one rarely seen. [Doc][widget] Only exists if the Widget is placed. `UNUserNotificationCenter` is usable from an app extension [Doc][center], but no Apple source covers top-up from a timeline provider. Untested.
- **AlarmKit**: iOS 26 framework for "prominent alarms and countdowns", with one-time and repeating alarms. [Doc][alarmkit] An alarm isn't a Reminder per `GLOSSARY.md`. Recurrence shape not confirmed here.

## Not established

- What `add` does on iOS for a 65th request: throw, drop silently, or evict the latest.
- Whether a repeating request counts as one against the 64 on `UNNotificationRequest`.
- Calendar trigger behaviour when the device changes zone after adding.
- Calendar trigger rollover on real delivery, as opposed to `nextTriggerDate()`.

A simulator or device test can settle all four. None was run for this ticket.

[add]: https://developer.apple.com/documentation/usernotifications/unusernotificationcenter/add(_:withcompletionhandler:)
[center]: https://developer.apple.com/documentation/usernotifications/unusernotificationcenter
[unerror]: https://developer.apple.com/documentation/usernotifications/unerror/code
[pending]: https://developer.apple.com/documentation/usernotifications/unusernotificationcenter/getpendingnotificationrequests(completionhandler:)
[request]: https://developer.apple.com/documentation/usernotifications/unnotificationrequest/init(identifier:content:trigger:)
[repeats]: https://developer.apple.com/documentation/usernotifications/unnotificationtrigger/repeats
[local]: https://developer.apple.com/documentation/usernotifications/scheduling-a-notification-locally-from-your-app
[nse]: https://developer.apple.com/documentation/usernotifications/unnotificationserviceextension
[calendar]: https://developer.apple.com/documentation/usernotifications/uncalendarnotificationtrigger
[interval]: https://developer.apple.com/documentation/usernotifications/untimeintervalnotificationtrigger
[uilocal]: https://developer.apple.com/documentation/uikit/uilocalnotification
[legacytz]: https://developer.apple.com/documentation/uikit/uilocalnotification/timezone
[earliest]: https://developer.apple.com/documentation/backgroundtasks/bgtaskrequest/earliestbegindate
[submit]: https://developer.apple.com/documentation/backgroundtasks/bgtaskscheduler/submit(_:)
[bgrefresh]: https://developer.apple.com/documentation/backgroundtasks/bgapprefreshtask
[strategies]: https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app
[status]: https://developer.apple.com/documentation/uikit/uiapplication/backgroundrefreshstatus
[widget]: https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date
[alarmkit]: https://developer.apple.com/documentation/alarmkit
[wwdc25]: https://developer.apple.com/videos/play/wwdc2025/227/
[thread-64]: https://developer.apple.com/forums/thread/811171
[limits]: https://developer.apple.com/forums/thread/685525
[forcequit]: https://developer.apple.com/forums/thread/666149
[forcequit2]: https://developer.apple.com/forums/thread/808088
[resources]: https://developer.apple.com/forums/thread/707503
[clock]: https://developer.apple.com/forums/thread/708732
