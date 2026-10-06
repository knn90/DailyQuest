# Exact-time Reminders on Android

Research for [#211](https://github.com/knn90/DailyQuest/issues/211), part of map [#206](https://github.com/knn90/DailyQuest/issues/206). Sources checked 2026-10-06. Vocabulary from `CONTEXT.md`.

## Answer in short

- Android has no "repeat every Monday at 08:00" notification trigger. The app sets a one-shot **alarm** with `AlarmManager` for the next Due occurrence of each Task's Cue time; when it fires, a `BroadcastReceiver` posts the notification and sets the alarm for the following occurrence.
- `WorkManager` is the wrong tool for the trigger: it is for deferrable work and gives no time guarantee. Google's own comparison table sends "precise alarms or notifications such as calendar events" to `AlarmManager`.
- On-the-minute delivery needs an *exact* alarm. From Android 14 the permission for that (`SCHEDULE_EXACT_ALARM`) is **off by default** and the user must switch it on in a system Settings screen. The auto-granted alternative (`USE_EXACT_ALARM`) is restricted by Play policy to alarm, timer and calendar apps; DailyQuest is none of those.
- Recommended: declare `SCHEDULE_EXACT_ALARM`, use an exact alarm when allowed, otherwise fall back to an inexact Doze-safe alarm (may be late, never early). Never block a Task edit on it, same as iOS.
- Alarms are wiped on reboot and on force stop, and go stale on time-zone change. A manifest receiver re-arms everything on boot, app update, time-zone change and clock change, plus on every launch as iOS does.
- No Google API fixes OEM battery killers (Xiaomi, Huawei, OnePlus, Samsung and others). Reschedule-on-launch is the only universal recovery.

## What iOS does (the behaviour to match)

Read from `Features/Reminders/Sources/Reminders/` and `DailyQuest/ViewFactory.swift`.

- One Reminder per Task with a Cue time; no Cue time, no Reminder (`ReminderRequest+ChecklistItem.swift`).
- Title is the Task title, body is the Description if any, default sound (`UNNotificationReminderService.swift`).
- Schedule `.daily` becomes one repeating `UNCalendarNotificationTrigger` (hour, minute); `.weekdays` becomes one repeating trigger per weekday. The OS owns the repetition, time zone and DST.
- Scheduling is idempotent (cancel the Task's requests, then add) and best-effort: failures are swallowed so a Task edit is never blocked (`ReminderScheduler.swift`).
- On launch: request authorization, then reschedule every active Task (`ViewFactory.syncRemindersOnLaunch`).
- The Reminder fires on every Due day whether or not the Task is already done. There is no notification delegate: tapping simply opens the app.
- Authorization is first asked at the end of Onboarding (skippable).

## Mechanism: AlarmManager vs WorkManager

| | `AlarmManager` exact | `AlarmManager` inexact | `WorkManager` |
|---|---|---|---|
| Fires at the Cue time | Yes | "Within one hour" on Android 12+, never early | No guarantee |
| Fires in Doze (phone idle, unplugged) | Yes with `setExactAndAllowWhileIdle` | Yes with `setAndAllowWhileIdle`, throttled | Deferred to a maintenance window |
| Survives reboot | No, app must re-arm | No, app must re-arm | Yes, stored in its own database |
| Permission | See next section | None | None |

- WorkManager "adheres to power-saving features and best practices like Doze mode" and is for work like syncing and uploads. Its docs say of AlarmManager: "Only use it for precise alarms or notifications such as calendar events, not for recurring background work." [persistent work](https://developer.android.com/develop/background-work/background-tasks/persistent)
- Inexact alarms: "the system invokes the alarm within one hour of the supplied trigger time, unless any battery-saving restrictions are in effect". [alarms](https://developer.android.com/develop/background-work/services/alarms)
- In Doze the system "Defers standard `AlarmManager` alarms, including `setExact()` and `setWindow()`, to the next maintenance window." Only the `...AllowWhileIdle` variants and `setAlarmClock()` get through. [Doze](https://developer.android.com/training/monitoring-device-state/doze-standby)
- `setAlarmClock()` is the strongest (the system leaves Doze for it) but it is a user-visible alarm: the system shows it as the next alarm. It suits an alarm clock, not a Reminder, and needs the same permission. [AlarmManager source](https://github.com/aosp-mirror/platform_frameworks_base/blob/main/apex/jobscheduler/framework/java/android/app/AlarmManager.java)

So: `AlarmManager` for the trigger. WorkManager is at most an optional safety net (a daily job that re-arms alarms), not required for v1.

### Throttling in Doze

- Docs: "Neither `setAndAllowWhileIdle()` nor `setExactAndAllowWhileIdle()` can fire alarms more than once per nine minutes, per app." [Doze](https://developer.android.com/training/monitoring-device-state/doze-standby)
- AOSP today uses hourly quotas instead: 72 per hour for exact allow-while-idle alarms from apps holding the exact-alarm permission, and 7 per hour (the old nine-minute rule) for inexact allow-while-idle alarms. Defaults are device-configurable. [AlarmManagerService source](https://github.com/aosp-mirror/platform_frameworks_base/blob/main/apex/jobscheduler/service/java/com/android/server/alarm/AlarmManagerService.java) (`DEFAULT_ALLOW_WHILE_IDLE_QUOTA`, `DEFAULT_ALLOW_WHILE_IDLE_COMPAT_QUOTA`)
- Consequence: on the inexact fallback, several Tasks with Cue times close together on an idle phone can arrive bunched or late. With the exact permission this is not a practical limit.
- Other limits: 500 pending alarms per app (`DEFAULT_MAX_ALARMS_PER_UID`), far above iOS's 64 pending notifications. When an allow-while-idle alarm fires the app gets about 10 seconds to work, which is plenty to post a notification.

## Exact-alarm permissions and Play policy

Two permissions unlock the same APIs (`setExact`, `setExactAndAllowWhileIdle`, `setAlarmClock`); without one, those calls throw `SecurityException` on Android 12+. [Android 14 change](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms)

| | `SCHEDULE_EXACT_ALARM` | `USE_EXACT_ALARM` |
|---|---|---|
| Exists from | API 31 | API 33 |
| Granted | By the user, in Settings > Apps > Special app access > Alarms & reminders | Automatically at install |
| Revocable | Yes; "your app stops, and all future exact alarms are canceled" | No |
| Play policy | Open to other user-facing uses | Alarm, timer, calendar apps only; reviewed |

- Android 14 change: `SCHEDULE_EXACT_ALARM` "is no longer being pre-granted to most newly installed apps targeting Android 13 and higher". It stays denied after a backup-and-restore to a new device. [Android 14 change](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms)
- Play policy text, read 2026-10-06: "`USE_EXACT_ALARM` is a restricted permission and apps must only declare this permission if their core functionality supports the need for an exact alarm. Apps that request this restricted permission are subject to review, and those that do not meet the acceptable use case criteria will be disallowed from publishing on Google Play." Acceptable: "The app is an alarm or timer app. The app is a calendar app that shows event notifications." Otherwise: "Use `SCHEDULE_EXACT_ALARM` instead if the above criteria is not met." [Play policy](https://support.google.com/googleplay/android-developer/answer/16558241)
- That page announces changes effective 2027-01-27, but those concern other permissions, not exact alarms. The developer docs still call the policy "upcoming"; the policy page is the authority and it is live.
- Reading for DailyQuest: a daily checklist with Reminders is not an alarm, timer or calendar app, so `USE_EXACT_ALARM` is a publishing risk. This is my reading of the policy text, not a Google ruling.

Required flow with `SCHEDULE_EXACT_ALARM` ([alarms](https://developer.android.com/develop/background-work/services/alarms)):

1. Call `AlarmManager.canScheduleExactAlarms()` before every exact call.
2. If false, either fall back to inexact, or explain why and open `Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM`. This is a full Settings screen with a toggle, not a dialog.
3. Listen for `ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED` and re-arm when the user grants it.
4. Google: "Some users will refuse to grant the permission... gracefully degrade".

## Permissions by API level

Min SDK 26, target latest (Android 17 / API 37 has published behaviour-change pages; none of them touch alarms or notifications: [all apps](https://developer.android.com/about/versions/17/behavior-changes-all), [targeting 17](https://developer.android.com/about/versions/17/behavior-changes-17)).

| Device | Exact alarm | Posting notifications |
|---|---|---|
| Android 8 to 11 (API 26 to 30) | No permission needed | No permission; on by default |
| Android 12 and 12L (API 31, 32) | `SCHEDULE_EXACT_ALARM` declared; granted by default, user can revoke | No permission; on by default |
| Android 13 (API 33) | Same as 12 | `POST_NOTIFICATIONS` runtime dialog; off until granted |
| Android 14+ (API 34+) | `SCHEDULE_EXACT_ALARM` denied by default on fresh installs; user grants in Settings | `POST_NOTIFICATIONS` runtime dialog |

Manifest: `SCHEDULE_EXACT_ALARM`, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`.

### `POST_NOTIFICATIONS` (API 33+)

Source: [notification permission](https://developer.android.com/develop/ui/views/notifications/notification-permission).

- Fresh install on Android 13+: "your app's notifications are off by default."
- Targeting 13+ the app chooses when to show the dialog. Ask in context; the end of Onboarding matches iOS.
- "Don't allow" blocks every channel. Swiping the dialog away leaves the state unchanged. After repeated denial the dialog stops appearing, so a later prompt has to link to system notification settings.
- Unlike iOS, do not re-request on every launch. Check `NotificationManagerCompat.areNotificationsEnabled()` and still arm alarms when it is false; posting is then a silent no-op, and Reminders start working the moment the user enables notifications.
- On API 26 to 32 there is no dialog; the Onboarding permission step has nothing to ask.

## Notification channels

Source: [channels](https://developer.android.com/develop/ui/views/notifications/channels).

- Mandatory from API 26, which is the min SDK, so there is no pre-channel code path: a notification without a channel "doesn't appear and the system logs an error."
- One channel, "Reminders", is enough. Create it at app start; recreating an existing channel "performs no operation".
- Importance decides behaviour: `IMPORTANCE_HIGH` makes a sound and pops a heads-up banner, `IMPORTANCE_DEFAULT` makes a sound only. iOS uses a banner with the default sound, so `HIGH` is the closest match; `DEFAULT` is the quieter choice.
- After creation the app cannot change importance or sound; only the user can. Pick carefully, or ship a new channel id later.
- The user can mute the channel alone. `Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS` opens that screen.

## Repeating weekly Schedules

- No calendar-repeat trigger exists. `setRepeating` is interval-based and "all repeating alarms are inexact" since API 19; a fixed 24-hour interval also drifts across DST. [alarms](https://developer.android.com/develop/background-work/services/alarms)
- Pattern: one one-shot alarm per Task for the next occurrence, re-armed when it fires.
  - Next occurrence is a pure function: (Schedule, Cue time, now, time zone) to the next instant that falls on a Due day. It belongs in Domain, is unit-testable without Android, and handles DST by computing in local time with `java.time`.
  - Arm with `RTC_WAKEUP` and that instant. One `PendingIntent` per Task, keyed by a stable request code derived from the Task id, so re-arming replaces and cancel is precise. This mirrors the iOS "cancel then add" idempotence.
  - The receiver posts the notification, then arms the next occurrence. If the receiver needs the database it must use `goAsync()` and finish quickly; carrying title, body, Schedule and Cue time in the alarm's Intent extras avoids the read.
- Simpler variant: a single alarm for the soonest Reminder across all Tasks. Fewer alarms, but every edit recomputes globally. Per-Task is closer to iOS and well within the 500-alarm limit.

## When alarms are lost, and how to re-arm

| Event | What happens | Signal to re-arm |
|---|---|---|
| Reboot | Alarms "will be cleared if it is turned off and rebooted" | `ACTION_BOOT_COMPLETED` (needs `RECEIVE_BOOT_COMPLETED`) |
| App update | AOSP keeps alarms ("This package is being updated; don't kill its alarms"), but drops exact ones if the update lost the permission | `ACTION_MY_PACKAGE_REPLACED`, sent "only ... to the application that was replaced" |
| Time-zone change | An `RTC` alarm is a fixed instant, so 08:00 in the old zone is the wrong local time in the new one | `ACTION_TIMEZONE_CHANGED` |
| Manual clock change | Next occurrence may differ | `ACTION_TIME_CHANGED` (`android.intent.action.TIME_SET`) |
| Exact permission granted | Fallback alarms can be upgraded | `ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED` |
| Exact permission revoked | App is stopped, exact alarms cancelled | Next launch |
| Force stop | Alarms removed; on Android 15+ all pending intents are cancelled too | Android 15+ delivers `ACTION_BOOT_COMPLETED` when the user next opens the app; otherwise next launch |
| OEM battery killer | Alarms may be silently dropped or never delivered | Next launch only |

- Boot, time-zone and time-set broadcasts are on the list of implicit broadcasts a manifest-declared receiver may still receive on API 26+. `MY_PACKAGE_REPLACED` is addressed to the app itself, so it is not subject to that restriction. [broadcast exceptions](https://developer.android.com/develop/background-work/background-tasks/broadcasts/broadcast-exceptions), [Intent source](https://github.com/aosp-mirror/platform_frameworks_base/blob/main/core/java/android/content/Intent.java)
- Force stop on Android 15: [behaviour changes](https://developer.android.com/about/versions/15/behavior-changes-all). Alarm removal on package events: [AlarmManagerService source](https://github.com/aosp-mirror/platform_frameworks_base/blob/main/apex/jobscheduler/service/java/com/android/server/alarm/AlarmManagerService.java).
- All signals call the same "reschedule all active Tasks" use case, the Android twin of `ReminderScheduler.rescheduleAll`. Keep the launch-time call too.
- Receivers with intent filters must declare `android:exported` when targeting 12+. [Android 12 changes](https://developer.android.com/about/versions/12/behavior-changes-12)

## Doze and OEM battery killers

- Doze and App Standby are stock Android and are handled by the `...AllowWhileIdle` alarm calls above.
- OEM killers are outside Google's docs. The community tracker [dontkillmyapp.com](https://dontkillmyapp.com/) (third-party, not a primary source) ranks Huawei, Xiaomi, OnePlus and Samsung as the most aggressive. Typical symptom: alarms never fire once the app is swiped away or after some days unused.
- No API fixes this. Asking for a battery-optimisation exemption with `ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` is restricted by Play policy "unless the core function of the app is adversely affected", and the listed acceptable cases do not include reminders. [Doze](https://developer.android.com/training/monitoring-device-state/doze-standby)
- What an app can do: re-arm on every launch; optionally show a help row that opens `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS` (the plain settings list, allowed for any app) when Reminders seem to be missed.
- An emulator or Pixel will not reproduce OEM behaviour. Treat it as an accepted residual risk.

## Tap-through deep links

- Put a `PendingIntent.getActivity(...)` on the notification with `setContentIntent`, plus `setAutoCancel(true)`.
- Targeting 12+: the mutability flag is mandatory (`FLAG_IMMUTABLE`), and "notification trampolines" are banned: a tap must open the Activity directly, not go through a receiver or service that then calls `startActivity()`. [Android 12 changes](https://developer.android.com/about/versions/12/behavior-changes-12)
- For a single-Activity Compose app, target the launcher Activity; the back stack is then trivially correct. `TaskStackBuilder` matters only when opening a deeper screen. [start an Activity from a notification](https://developer.android.com/develop/ui/views/notifications/navigation)
- Parity: iOS opens the app with no routing. Opening Today matches it. The Intent can still carry the Task id as an extra or a `dailyquest://` URI (iOS already defines `dailyquest://today` for the Widget) so a later decision to open Task detail costs nothing. The route itself belongs to the navigation ticket.

## What min SDK 26 implies

- Notification channels are always required; no legacy branch.
- `setExactAndAllowWhileIdle` and Doze (both API 23) are always present; no legacy branch.
- `java.time` is in the platform from API 26, so next-occurrence maths needs no desugaring or backport.
- Android 8 background limits apply everywhere: no background services, and most implicit broadcasts cannot be manifest-registered. The four needed here are exempt or app-directed. Post the notification straight from the receiver.
- API 26 to 30 need no exact-alarm permission at all, and API 26 to 32 need no notification permission. Permission UI is only relevant on 33+ (notifications) and 34+ (exact alarms).
- Guard version-specific calls: `canScheduleExactAlarms()` is API 31+, `POST_NOTIFICATIONS` is API 33+.

## Options and trade-offs

| Option | Timing | User friction | Risk |
|---|---|---|---|
| A. Exact when allowed, inexact fallback (`SCHEDULE_EXACT_ALARM`) | On the minute once granted; otherwise possibly late | Android 14+: one optional trip to a Settings toggle | Most code paths; needs the permission-changed receiver |
| B. Inexact only (`setAndAllowWhileIdle`), no exact permission | Never early; documented bound is one hour; bunched in Doze | None | Reminders visibly later than iOS; simplest |
| C. `USE_EXACT_ALARM` | On the minute, always | None | Likely Play rejection: not an alarm, timer or calendar app |
| D. `WorkManager` as the trigger | No guarantee, deferred in Doze | None | Fails "a reminder at the right time" |

Recommendation: **A**, built so that B is its fallback path. `PRODUCT.md` promises "a reminder at the right time", and B alone cannot keep that promise on an idle phone. Whether and where to ask for the Settings toggle on Android 14+ is a product decision (see open questions).

## Open questions

1. On Android 14+, does the app ask the user to enable "Alarms & reminders", and where (Onboarding, first Cue time set, a Settings row), or does it silently accept late Reminders?
2. How does the Onboarding permission step behave across API levels: no dialog on 26 to 32, `POST_NOTIFICATIONS` on 33+, and possibly the exact-alarm step on 34+?
3. Channel importance: heads-up banner (`IMPORTANCE_HIGH`) or sound only (`IMPORTANCE_DEFAULT`)? It cannot be changed after first release without a new channel.
4. Tap target: Today (iOS parity) or the Task's detail screen? Depends on the navigation ticket.
5. Does the app surface a "Reminders are off or may be late" state and OEM battery guidance anywhere? iOS has no equivalent.
6. How are Reminders tested in the loop? Next-occurrence maths is plain unit-testable Kotlin; alarm delivery, Doze and reboot need an emulator and `adb` (`dumpsys deviceidle`, `am broadcast`).
