# Driving a Compose app with only Android SDK tools

Research for [#349](https://github.com/knn90/DailyQuest/issues/349), part of the map [#348](https://github.com/knn90/DailyQuest/issues/348) (`verify-dailyquest-android`).

**Question:** how can a script drive the DailyQuest Compose debug app on an emulator, using only Google's Android SDK tools and libraries, and cover every command in the iOS `dq` contract (`launch`, `doctor`, `tree`, `value`, `tap`, `type`, `alert`/`alert-tap`, `shot`, `record`, `relaunch`, `cleanup`)?

## Answer

Use a **long-running UiAutomator Driver**: a self-instrumenting test APK built from a `com.android.test` Gradle module, started once with `adb shell am instrument -w`. The script sends it commands over an `adb forward` socket. Run `screencap`, `screenrecord`, `am start` and `am force-stop` straight from `adb`, not through the Driver. This is the same shape as the iOS XCUITest Driver.

Shell-only `uiautomator dump` + `input` **cannot meet the contract**. Its dump leaves out Compose `stateDescription`, which carries the values `dq value` must read ("Today's progress" → "All 1 marked", a row's "completed"). Each dump also takes about 2 to 3.4s.

The Driver needs only Google artifacts from the `google()` Maven repo the build already uses (`androidx.test.uiautomator:uiautomator`, `androidx.test:runner`, `androidx.test.ext:junit`). It needs nothing installed on the Host. We judge that this fits the no-extra-dependency rule; it is the maintainer's call (see [Does a test APK count as "extra"?](#does-a-test-apk-count-as-extra)).

## How this was checked

These were measured on the Host (Apple Silicon) with a throwaway AVD (`system-images;android-36;google_apis;arm64-v8a`, `pixel_9a` profile) in a private `ANDROID_AVD_HOME`. It booted headless with `-no-window -no-audio -no-boot-anim -no-snapshot -wipe-data`, then the AVD was deleted. We drove the current `:app` debug build (`co.kndev.dailyquest`, Today and the Task editor) both ways:

- `adb` shell tools alone.
- A probe Driver: a `com.android.test` module with `android.experimental.self-instrumenting = true`, UiAutomator 2.4.1, and a TCP command loop. It was thrown away and is not committed.

**Cold boot to `sys.boot_completed=1` took 35s.**

## Comparison

| Need (`dq` command) | (a) UiAutomator Driver (test APK) | (b) Shell only: `uiautomator dump` + `input` |
|---|---|---|
| Read tree (`tree`) | `UiAutomation.getWindows()` → `AccessibilityNodeInfo`: text, contentDescription, **stateDescription**, className (role), checkable/checked, editable, hint, viewIdResourceName (test tags). 13–40ms on device, about 20–60ms round trip. | XML with text, content-desc, class, checkable/checked, hint, resource-id, bounds. **No stateDescription** ([AOSP dumper](https://android.googlesource.com/platform/frameworks/base/+/refs/heads/main/cmds/uiautomator/library/core-src/com/android/uiautomator/core/AccessibilityNodeInfoDumper.java)). 2.1–3.4s per dump. |
| Read a value (`value`) | stateDescription is there: `Today's progress \| All 1 marked`, a row's `completed` / `not completed`. | Can't. The values DailyQuest exposes through stateDescription are missing. |
| Tap by label (`tap`) | Find the node, walk up to the first clickable or checkable ancestor, tap its centre. 150–230ms, with a 5s wait-for-exists built in (poll every 100ms). | Parse the XML, compute the centre, `input tap x y` (0.11s). Each wait needs a fresh 2s+ dump. |
| Type (`type`) | `ACTION_SET_TEXT` on the field, or `UiObject2.setText`. About 0.6s. Both worked. | `input text "Two%sglasses"` (needs `%s` for spaces). It types key by key into the focused field, after a tap to focus it. |
| System dialog (`alert`, `alert-tap`) | The POST_NOTIFICATIONS dialog is its own window from `com.google.android.permissioncontroller`, readable and tappable: message `Allow <app> to send you notifications?`, buttons `Allow` / `Don’t allow` (curly apostrophe), ids `com.android.permissioncontroller:id/permission_{allow,deny}_button`. Tapping `Allow` granted it (`USER_SET`). UiAutomator also ships `watchFor(PermissionDialog) { clickAllow() }`. | The dump also shows the dialog, so it works, slowly. |
| Attach without relaunch | Yes. Self-instrumenting means the Driver runs in its **own process**: the app pid was the same before and after the Driver started. The Driver also **survived `am force-stop` of the app**. | Yes, nothing to attach. |
| Relaunch with launch args (`relaunch`, `launch`) | Done from the script: `am force-stop co.kndev.dailyquest`, then `am start -W -n co.kndev.dailyquest/.MainActivity --ez hasOnboarded true` (cold start about 1.5s, prints `Status: ok`). The app would read the extra in debug only. | Same commands. |
| Ready / wait for elements | `onElement*` has a timeout built in; `waitForStable`, `waitForAppToBeVisible` ([UiAutomator guide](https://developer.android.com/training/testing/other-components/ui-automator)). | Poll by re-running a 2s+ dump. |
| Start-up cost | Build: one extra Gradle module. Driver ready 0.7–1.1s after `am instrument`. | None. |
| Screenshot (`shot`) | `adb exec-out screencap -p > shot.png`, 0.24s. Works for both options. | Same. |
| Video (`record`) | See [Video](#video). | Same. |

### Things we saw that shape the Driver

- **The Driver must merge labels itself.** Accessibility services get Compose's *unmerged* tree and do their own merging ([Compose semantics: merged and unmerged tree](https://developer.android.com/develop/ui/compose/accessibility/semantics#merged-unmerged)). Seen on Today: the toggleable row carries `checked`/`stateDescription` but no label, and the title `Meditate` is a child `TextView`. The Task editor's `OutlinedTextField` is an `EditText` with no hint; its label `Title` is a child `TextView`. So `tap Meditate` has to walk up to the checkable ancestor, and `type Title` has to match an editable node by its child's text. The Driver can merge child texts into the clickable or checkable ancestor, as TalkBack does, to print iOS-like `type | label | value` lines. The other route is debug-only semantics in the app. That is a design choice for the next ticket.
- **One UiAutomation client at a time.** `uiautomator dump` while the Driver was connected printed `Killed`, and the Driver's next `windows` call came back empty before it recovered. The script must never mix shell `uiautomator` with the Driver.
- **Test tags are hidden by default.** `Modifier.testTag` reaches UiAutomator as `viewIdResourceName` only under `semantics { testTagsAsResourceId = true }` ([Compose UiAutomator interop](https://developer.android.com/develop/ui/compose/testing/interoperability#uiautomator)). DailyQuest uses none today. Labels work without them.
- **Text entry is not keystrokes.** `ACTION_SET_TEXT` replaces the field's text and skips the IME. `input text` sends key events, which is closer to a user typing (iOS `typeText` types keys), but it appends and needs the field focused first. Either passes the current recipes.
- **Locale.** The `google_apis` image starts in en-US with 12-hour time (status bar showed `3:06 PM`), which matches the iOS `en_US` region rule without any setup.

### Video

- `screenrecord`: the documented default and maximum is 180s ([adb docs](https://developer.android.com/tools/adb#screenrecord)). AOSP main and the API 36 image accept **`--time-limit 0` for no limit** ([screenrecord.cpp](https://android.googlesource.com/platform/frameworks/av/+/refs/heads/main/cmds/screenrecord/screenrecord.cpp); the device's `--help` says "Set to 0 …"). Verified: `adb shell screenrecord --time-limit 0 /sdcard/run.mp4`, stopped with `adb shell pkill -INT screenrecord`, then `adb pull`, gave a valid MP4 (has `moov`). Older system images may still cap at 180s.
- Emulator console: `adb emu screenrecord start --time-limit 1800 <host-path>.webm` / `stop` writes **WebM** straight to the Host, limit 1–1800s (`0` is rejected). It worked, but the format is WebM, not `run.mp4`.
- Recommendation: on-device `screenrecord --time-limit 0`, pulled at `record stop`, to keep the `run.mp4` contract.

## Does a test APK count as "extra"?

- The artifacts are Google's own androidx test libraries, published on Google Maven, which `settings.gradle.kts` already uses ([UiAutomator releases](https://developer.android.com/jetpack/androidx/releases/test-uiautomator): 2.4.1 stable, 2026-11-04; `androidx.test:runner` 1.7.0 and `androidx.test.ext:junit` 1.3.0 stable). Gradle fetches them; there is **nothing to install on the Host**, unlike Maestro (a CLI from a third party).
- They go into a separate test APK, never into the release `app` APK. The cost to the repo is about 3 version-catalog entries and one Gradle module (for example `:verify-driver`). Macrobenchmark and Baseline Profile modules use the same `com.android.test` + self-instrumenting pattern.
- iOS precedent: the iOS skill already relies on a UI test target (`DailyQuestUITests`) built from the repo.
- Verdict: within "the Android SDK's own tools and libraries". Flagged for the maintainer to confirm.
- Not chosen: Google's **Android CLI** (`android layout`, `android input tap/text`, `android screen capture`; [developer.android.com/tools/agents](https://developer.android.com/tools/agents)). It is first-party, but it is a separate download outside the SDK, it isn't on the Host, and its pages document no stateDescription or recording support. It is extra Host tooling, which is what the preference rules out.

## Why self-instrumenting, not a plain `androidTest` in `:app`

A plain `androidTest` in `:app` runs **in the app's own process**. That gives two problems:

- `am force-stop` for `relaunch` would kill the Driver too.
- Starting instrumentation against a target package restarts that package. This is from our reading of AOSP `ActivityManagerService.startInstrumentation`; we did not re-check it here.

A self-instrumenting `com.android.test` module runs in its own process and drives the app from outside, as UiAutomator is meant to ("test an app from outside of the app's process", [UiAutomator guide](https://developer.android.com/training/testing/other-components/ui-automator)). Measured: the app pid did not change when the Driver started, and the Driver kept running across force-stop and relaunch.

## Recommended shape (for the spec)

- **Driver**: `com.android.test` module, self-instrumenting, `targetProjectPath = ":app"`, a single `@Test` that serves commands until `quit`. Commands mirror iOS `Driver.swift`: `tree`, `value`, `tap <label> [type]`, `type <field> <text>`, `alert`, `alert-tap <button>`. It reads `getWindows()` (needs `FLAG_RETRIEVE_INTERACTIVE_WINDOWS` on `UiAutomation.serviceInfo`) so the permission dialog is visible next to the app.
- **Channel**: the Driver listens on a device TCP port; the script runs `adb forward tcp:<p> tcp:<p>`. macOS `nc` hung up before the reply in testing; bash `/dev/tcp` or a short Python client works. Another option: a file inbox polled through `UiAutomation.executeShellCommand` (runs as shell), which mirrors the iOS inbox.
- **Script-side, via `adb`**: `emulator`/`avdmanager` for a fresh per-run AVD; `install`; `am start -W … --ez <flag>`; `am force-stop`; `pidof` for `app_running`; `screencap`; `screenrecord --time-limit 0`; `emu kill` + `avdmanager delete avd` at cleanup.
- **Doctor**: `getprop sys.boot_completed`, the installed APK matches the build (`pm path` + hash), `pidof`, the Driver answers, no `permissioncontroller` window is up, `Today` is in the tree.

## Measured timings (Host, API 36 emulator)

| Operation | Time |
|---|---|
| Emulator cold boot (fresh AVD, `-wipe-data`) | 35s |
| `am start -W` cold app launch | 1.5–2.9s |
| `adb shell true` round trip | 0.04s |
| `uiautomator dump` | 2.1–3.4s |
| `input tap` | 0.11s |
| `screencap -p` | 0.24s |
| Driver ready after `am instrument` | 0.7–1.1s |
| Driver `tree` (round trip) | 0.02–0.06s |
| Driver `tap` (find + click) | 0.15–0.25s |
| Driver `type` (find, tap, set text) | 0.6–0.7s |

## Open questions surfaced

1. **Maintainer sign-off** that a Google-published androidx test module (no Host install) is within the no-extra-dependency rule.
2. **Label shape on Android**: should the Driver merge child texts into clickable or checkable ancestors (TalkBack-style), or should the app add debug-only semantics such as `contentDescription` on rows and labels on text fields? This drives the `features/` label strings.
3. **Driver lifetime**: does `am instrument -w` keep running if the Host `adb` client that started it dies, for example after the script exits between commands? The probe ran it under `nohup` on the Host. Settle whether the long-lived `adb` child is tracked like iOS's `DRIVER_PID`.
4. **System image pin**: `--time-limit 0` and the stateDescription API (30+) need a recent image. Pick one (e.g. API 36 `google_apis` arm64) and make `launch`/`doctor` check that it is installed.
5. **Text entry semantics**: `ACTION_SET_TEXT` (replaces, skips the IME) or `input text` (key events, appends)? Settle per the "real user path" proof rule.
