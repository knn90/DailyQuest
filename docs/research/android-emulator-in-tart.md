# Android emulator inside the Tart VM

Research for #350 (map #348). It asks whether the AFK loop's Verifier, running in the macOS Tart VM, can drive an Android emulator for `verify-dailyquest-android`, and what to do if it can't. Loop words (Sandbox, Verifier, Behavior check, Host) come from `afk-loop`'s `GLOSSARY.md`.

Researched 2026-11-05. Each claim carries a tag:

- **[doc]**: the linked primary source says it.
- **[measured]**: checked on the Host during this research. No VM or emulator was started.
- **[inferred]**: follows from the sources but wasn't run.

## Short answer

- **No accelerated emulator in the Tart VM, on any Mac.** Apple's Virtualization.framework has no nested virtualisation for macOS guests. The API only exists for Linux guests, and Apple confirmed in May 2026 that leaving out macOS guests is deliberate. This Host's chip (M1 Pro) lacks nested virtualisation for Linux guests too, since that needs an M3 or later.
- **Software-only emulation ("TCG") is a dead end.** For `-accel off`, Google says the mode "is not supported and is very slow", and current emulators won't start in it unless an environment variable is set. Nobody publishes a speed figure.
- **The workable shape:** the emulator runs on the Host with full acceleration, and the Verifier in the VM drives it with `adb` over the Tart network. It uses only first-party tools, and every `dq` command can go through `adb`. But it changes ADR 2: the Host would run agent-built code, inside the emulator, and would hand the VM an adb server that has no authentication.
- **#351 (boot an emulator in the Tart VM by hand) is moot.** The accelerated case is ruled out by the API itself. The unaccelerated case is unsupported by Google, so a measurement wouldn't change the answer. A hands-on spike of the Host-emulator + VM-adb shape would be worth more.

## The Host

[measured] `sysctl -n machdep.cpu.brand_string` gives `Apple M1 Pro`, with 10 cores and 16 GB. `sw_vers` gives macOS 26.4 (25E246). `kern.hv_support` is `1`. Xcode SDK 26.4. The Android SDK is at `~/Library/Android/sdk` with emulator 36.2.12. Google's current release is 37.2.13 (Oct 28, 2026), so the Host's copy is older. The arm64 system images installed are API 26, 33, 35, 36, 36.1 and 37. `emulator -accel-check` prints `Hypervisor.Framework OS X Version 26.4`, so on the Host itself acceleration works.

The loop's VM takes 6 CPUs and 8 GB, from the `ghcr.io/cirruslabs/macos-tahoe-xcode:26.4` image (`.sandcastle/loop.config.ts`).

## Why an emulator inside the VM can't be accelerated

Plain terms: the Android emulator is a virtual machine. On a Mac it gets its speed from Apple's Hypervisor.framework. Inside the Tart VM, that would be a VM inside a VM (nested virtualisation). The guest macOS would need virtualisation hardware passed through to it, and Apple doesn't do that for macOS guests.

- [doc] `VZGenericPlatformConfiguration.isNestedVirtualizationSupported` (macOS 15+): "Nested virtualization is available for Mac with the M3 chip, and later." ([Apple](https://developer.apple.com/documentation/virtualization/vzgenericplatformconfiguration/isnestedvirtualizationsupported))
- [doc] `VZMacPlatformConfiguration`, the platform a macOS guest must use, has only `hardwareModel`, `machineIdentifier` and `auxiliaryStorage`. It has no nested-virtualisation property. ([Apple](https://developer.apple.com/documentation/virtualization/vzmacplatformconfiguration))
- [measured] In the macOS 26.4 SDK on the Host, `nested` appears in only one Virtualization header, `VZGenericPlatformConfiguration.h`. That header adds: "It may also be disabled by policy."
- [doc] Apple DTS (Quinn), May 2026, asked whether nested virtualisation works for macOS guests: "You are correct that nested virtualisation is not supported with macOS guests." Asked whether this is an intentional limitation: "Yes." Asked about future support: "if support for this were added in the future, it would require new API." ([Developer Forums 827663](https://developer.apple.com/forums/thread/827663))
- [doc] Tart: "supports nested virtualization only on M3 or M4 chips running macOS 15 (Sequoia) or later and only for Linux VMs", via `tart run --nested`. ([Tart FAQ](https://tart.run/faq/))
- [doc] Tart's source refuses the flag for macOS VMs: `"macOS virtual machines do not support nested virtualization"` ([`Platform/Darwin.swift`](https://github.com/cirruslabs/tart/blob/main/Sources/tart/Platform/Darwin.swift)). For Linux VMs it sets `isNestedVirtualizationEnabled` on `VZGenericPlatformConfiguration` ([`Platform/Linux.swift`](https://github.com/cirruslabs/tart/blob/main/Sources/tart/Platform/Linux.swift)). `Run.swift` rejects `--nested` before macOS 15 and on chips before the M3.
- [doc] Google: "You can't run a VM-accelerated emulator inside another VM ... You must run a VM-accelerated emulator directly on your host computer." ([Emulator acceleration](https://developer.android.com/studio/run/emulator-acceleration))

| Setup | Accelerated emulator? | Why |
|---|---|---|
| Tart macOS VM on this M1 Pro | No | No nested virtualisation for macOS guests (API + DTS) |
| Tart macOS VM on an M3/M4/M5 Mac | No | Same: the limit is the macOS guest, not the chip |
| Tart Linux VM with `--nested` on this M1 Pro | No | Nested virtualisation needs an M3 or later |
| Tart Linux VM with `--nested` on an M3+ Mac | No, with today's SDK | [measured] Google's SDK manifest lists the emulator (37.2.13, 37.3.6) for `linux_x64`, `darwin_x64`, `darwin_aarch64` and `windows_x64`, with no Linux arm64 build ([repository2-3.xml](https://dl.google.com/android/repository/repository2-3.xml)) |
| Host macOS, outside any VM | Yes | `-accel-check` passes (measured) |

[inferred] Running `tart exec <vm> sysctl kern.hv_support` in the guest would show `0` and confirm this in one command. It wasn't run because this ticket doesn't touch VMs.

## Software emulation (no acceleration)

- [doc] For `-accel off`: "Disables acceleration and uses software emulation. This mode is not supported and is very slow. To use it, set the `ANDROID_I_WANT_MY_TCG` environment variable to `yes`. Otherwise, the emulator won't start and prints an error message." The `-no-accel` option is listed as deprecated. ([Emulator command line](https://developer.android.com/studio/run/emulator-commandline))
- [doc] "Without a hypervisor and VM acceleration, the emulator must translate the machine code from the VM block by block ... This process can be quite slow." ([Emulator acceleration](https://developer.android.com/studio/run/emulator-acceleration))
- [doc] Google's emulator source for aarch64 hosts adds `-enable-hvf` only when acceleration is available and the AVD is an arm64-v8a image at API 21 or later. Otherwise it only warns `"kvm is not enabled on this aarch64 host."` and leaves QEMU on its default accelerator. For an arm64 image, software emulation is a code path that exists, not a hard error. ([`android-qemu2-glue/main.cpp`, emu-master-dev](https://android.googlesource.com/platform/external/qemu/+/refs/heads/emu-master-dev/android-qemu2-glue/main.cpp))
- [measured] The Host's `qemu-system-aarch64` (36.2.12) has TCG built in ("supported accelerators are ... tcg (default: tcg)"). It also carries `"%s emulation currently requires hardware acceleration!"`, the hard stop for x86 targets. The `ANDROID_I_WANT_MY_TCG` gate isn't in 36.2.12's binaries, so it arrived in a later release.
- [doc] The emulator's `-help-accel` text still says "Accelerated emulation only works for x86 and x86_64 system images". The web page (above) supersedes it.
- **Speed:** no primary source gives a number. [inferred] The guest's whole arm64 kernel and ART runtime would be translated block by block, inside a VM that already runs its CPU through Hypervisor.framework. Expect multi-minute boots and a laggy UI. The Verifier's screenshots, video and tap timing would be flaky at that speed. Google explicitly doesn't support the mode, so a failure would get no help.

Verdict: the Verifier shouldn't depend on unaccelerated emulation, whatever a stopwatch shows.

## Headless and software GPU flags (useful wherever the emulator runs)

- [doc] `-no-window`: "Disables graphical window display ... useful when running the emulator on servers that have no display. You can access the emulator through `adb` or the console." ([Emulator command line](https://developer.android.com/studio/run/emulator-commandline))
- [measured] The SDK also ships `qemu-system-aarch64-headless`. Another session on this Host is running one now: `qemu-system-aarch64-headless -avd dqr-research -port 5600 -no-window -no-audio -no-boot-anim -no-snapshot -wipe-data`.
- [doc] The current `-gpu` modes are `auto`, `host`, `software`, `lavapipe`, `swiftshader` and `swangle`. `swiftshader_indirect`, `swangle_indirect` and `guest` were deprecated in emulator 36.4.9. ([Emulator acceleration](https://developer.android.com/studio/run/emulator-acceleration)) Release notes for 36.4.9 (Feb 10, 2026): "'-gpu software' option can now be used to select the best available GLES and Vulkan software rendering backends", and "Enabled Lavapipe as the default graphics software renderer". Since 28.0.16, `-no-window` defaults to SwiftShader. ([Emulator release notes](https://developer.android.com/studio/releases/emulator))
- [measured] The Host's 36.2.12 still documents `swiftshader_indirect` in `-help-gpu`. A script should use `-gpu software` (36.4.9+), or leave `auto`, which picks software under `-no-window`.
- [doc] Fresh-state flags: `-no-snapshot` ("full boot ... lose its state when closed"), `-wipe-data`, `-no-boot-anim` ("can significantly speed up the boot sequence"), `-read-only` (several instances of one AVD, no snapshot save), `-no-audio`. ([Emulator command line](https://developer.android.com/studio/run/emulator-commandline))
- [doc] The command-line page now says "The `emulator` tool is deprecated. Instead, use the Android CLI `android emulator` command". This matters to #349/#353, which may want the newer CLI. Whether `android` comes with the SDK or is a separate download wasn't checked.

## Cold boot time

- No primary source publishes cold-boot times. The release notes say "Faster boot times" for the next-generation emulator preview, with no figures.
- [inferred] Accelerated on the Host, a `-no-snapshot -wipe-data` cold boot of a recent arm64 image is commonly tens of seconds. Unaccelerated, it would be many times longer. Neither was measured here. #353 (emulator lifecycle) owns measuring the Host cold boot and choosing between a fresh AVD and a snapshot.

## Alternatives for the `android` Behavior check

### A. Emulator on the Host, Verifier in the VM over adb (recommended to spike)

How it would work:

1. The Host's loop starts a fresh accelerated emulator (`-no-window -no-snapshot -wipe-data`) before the Behavior check and kills it afterwards. That puts emulator lifecycle on the Host, which the afk-loop doesn't do today.
2. The Host's adb server listens where the VM can reach it. The VM's `adb` client points at the Host. The Verifier then runs `install`, `shell input`, `uiautomator dump`, `exec-out screencap` and `shell screenrecord` as usual.

The facts behind it:

- [doc] The adb server "binds to local TCP port 5037". adb finds emulators "by scanning odd-numbered ports in the range 5555 to 5585". ([adb](https://developer.android.com/tools/adb))
- [doc] adb global options: `-a` "Listen on all network interfaces, not just localhost"; `-H` "Name of adb server host [default=localhost]"; `-P` "Smart socket PORT of adb server [default=5037]"; `-L SOCKET` "Listen on given socket for adb server [default=tcp:localhost:5037]". ([adb.1.md, AOSP](https://android.googlesource.com/platform/packages/modules/adb/+/refs/heads/main/docs/user/adb.1.md)) The Host's adb 36.0.0 prints the same in `adb help` [measured].
- [measured] Today the Host's adb server listens on `127.0.0.1:5037` only, and the running emulator's console/adb ports on `127.0.0.1` and `::1` only. So the VM can't reach either without a change on the Host.
- [inferred] The Host's side of the Tart NAT network is the VM's default gateway. That's usually `192.168.64.1` on `bridge100`, which exists only while a VM runs. Binding with `-L tcp:192.168.64.1:5037`, rather than `-a`, would keep the server off the Wi-Fi. Unverified.
- Everything here is Google's SDK (`emulator`, `adb`) plus Tart. There's no third-party tool, which fits the map's no-extra-dependency preference.

Costs and risks:

- **ADR 2 changes.** Today "The Host runs the loop script and talks to GitHub, nothing else" and "it never builds or runs the code". With this shape, an APK built by the agent runs on the Host, inside an emulator guest that is isolated by Hypervisor.framework. [inferred] The emulator wasn't built as a boundary against hostile code. The risk is smaller than running the code on the Host directly, but it isn't zero.
- **The adb server has no authentication.** [inferred] Anything in the VM that reaches it controls every device that server sees: the user's own emulators and any USB phone plugged into the Host, not only the run's emulator. Mitigations to check in a spike: a dedicated adb server on its own port, and keeping it away from the user's devices (for example `ADB_LOCAL_TRANSPORT_MAX_PORT` with a run-specific emulator port). Any mitigation needs testing.
- **Host load.** [inferred] The VM's 8 GB plus an emulator with 2 GB of guest RAM (the AVDs here use `hw.ramSize=2048`) plus the emulator's own overhead, on a 16 GB Host. Likely tight.
- **Script contract.** The map's `dq launch`/`cleanup` create and delete the emulator. In this shape they run on the Host, while `tree`/`tap`/`shot` run in the VM. That split is a design question for #353 and the loop work.

### B. Verifier runs on the Host for `android`

The whole Verifier agent would run outside the Sandbox. That breaks ADR 2 more deeply (agent tools on the Host), so it isn't recommended.

### C. No loop Behavior check for `android`

`verify-dailyquest-android` would be used only by a human or agent working directly on the Host. The loop's Test run (Gradle unit tests, Robolectric, build, Lint) stays as it is. This is the zero-risk fallback if A's security costs are judged too high.

### D. Wait for hardware or Google

This isn't an option on this Host. A Linux VM with `--nested` needs an M3+, and Google ships no Linux arm64 emulator. Apple would need a new API for nested macOS guests, per DTS.

## Open questions raised

- Is ADR 2 willing to let the Host run agent-built APKs inside an emulator, and to give the VM an adb server with no authentication? This is a decision for the map, probably a grill.
- If A: can a dedicated adb server, bound to the Tart bridge, be kept away from the user's own emulators and phones? Is the Host's memory enough with the VM running? A hands-on spike should answer both. It could replace #351.
- Should the Android Verify script target `android emulator` (the new Android CLI) instead of the deprecated `emulator` tool? Also, update the Host's emulator from 36.2.12 to 37.x first.
