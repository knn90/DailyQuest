# Where Android builds and tests run in the AFK loop

Research for #208 (map #206). Facts and trade-offs only; the choice is a separate ticket. Loop vocabulary is from [`.sandcastle/CONTEXT.md`](../../.sandcastle/CONTEXT.md).

Researched 2026-10-06. Each claim is tagged:

- **[doc]** stated by the linked primary source.
- **[measured]** checked on the Host or against Google's SDK download manifest during this research.
- **[inferred]** follows from the sources but was not run. Every one of these belongs in a spike before the choice is final.

## Short answer

- Building the app and running Gradle unit tests (plain JVM and Robolectric) needs only a JDK and the Android SDK. Both candidates can do it.
- An Android emulator cannot run with acceleration in either candidate on this Host. So instrumented tests cannot run inside the Sandbox, whichever is chosen.
- The Tart macOS VM runs the whole Android toolchain natively (arm64) and reuses the loop as it is. It stays heavy: 86 GB base VM, one issue at a time.
- A Docker container is small and starts fast, but Google ships the Linux Android build tools for x86-64 only, so on Apple silicon the build runs under CPU translation. It also brings back Docker, which ADR 2 removed, and Sandcastle's Docker provider shares the Host `.git`.

## The Host today

[measured] Apple M1 Pro, 10 cores, 16 GB, macOS 26.4, 164 GB free disk. Tart is installed. The Docker client (29.8.1) is installed; its daemon was not running. No Android toolchain is in the base VM.

The chip matters: see nested virtualisation below.

## Two kinds of Android test

| | Local tests (`src/test`) | Instrumented tests (`src/androidTest`) |
|---|---|---|
| Runs on | The JVM of the build machine | An Android device, physical or emulated |
| Gradle task | `./gradlew test` | `./gradlew connectedAndroidTest`, or a Gradle Managed Device task |
| Needs an emulator | No | Yes |
| iOS analogue | A Swift package test that needs no simulator | An XCUITest on the simulator |

- [doc] "Local tests execute on your development machine or a server"; "Instrumented tests run on an Android device, either physical or emulated." ([Fundamentals of testing](https://developer.android.com/training/testing/fundamentals))
- [doc] Robolectric "lets you run tests in a simulated Android environment inside a JVM, without the overhead and flakiness of an emulator", and can run Espresso or Compose UI tests moved to the `test` source set. It is "not a complete replacement for an emulator": device tests are still needed for system UI features, unsupported features such as `WebView`, and pixel-accurate screenshots. ([Robolectric strategies](https://developer.android.com/training/testing/local-tests/robolectric))
- [doc] Gradle Managed Devices let the Android Gradle plugin create, boot and tear down an emulator for instrumented tests. They need API 27+, and offer slimmer "Automated Test Device" images. They are still emulators. ([Gradle Managed Devices](https://developer.android.com/studio/test/gradle-managed-devices))
- [inferred] The ported iOS Domain suites are pure logic, so they are local tests. Compose screens can be covered by Robolectric. What only a device can check: the Widget on a real launcher, Reminders through the real notification system, and anything pixel-exact.

## Can an emulator run?

Plain terms: the iOS Simulator is an ordinary Mac program, which is why it works inside the Tart VM today. The Android emulator is itself a virtual machine. Running it inside a Sandbox means a VM inside a VM (nested virtualisation), and that is where it breaks.

- [doc] "You can't run a VM-accelerated emulator inside another VM, such as a VM hosted by VirtualBox, VMWare, or Docker. You must run a VM-accelerated emulator directly on your host computer." On macOS the emulator uses Hypervisor.framework; on Linux it uses KVM. ([Emulator acceleration](https://developer.android.com/studio/run/emulator-acceleration))
- [doc] "Nested virtualization is available for Mac with the M3 chip, and later", from macOS 15. ([Apple, `isNestedVirtualizationSupported`](https://developer.apple.com/documentation/virtualization/vzgenericplatformconfiguration/isnestedvirtualizationsupported))
- [doc] "Virtualization.Framework supports nested virtualization only on M3 or M4 chips running macOS 15 (Sequoia) or later and only for Linux VMs." ([Tart FAQ](https://tart.run/faq/))
- [measured] Google's SDK manifest lists the emulator for Linux x64, macOS x64, macOS aarch64 and Windows x64. There is no Linux arm64 emulator. ([repository2-3.xml](https://dl.google.com/android/repository/repository2-3.xml))

| Where | Accelerated emulator | Why |
|---|---|---|
| Host macOS, outside any Sandbox | Yes | Hypervisor.framework directly. But nothing agent-written runs on the Host (ADR 2). |
| Tart macOS VM | No | Nested virtualisation is for Linux guests only, on any chip. |
| Docker container on this Host | No | Containers live in a Linux VM; KVM inside it needs nested virtualisation, which an M1 Pro lacks. |
| Docker container on an M3+ Mac | No [inferred] | Even with KVM, the Linux VM is arm64 and Google ships no Linux arm64 emulator. Docker's docs don't say whether KVM is exposed at all. |
| Tart Linux VM with `--nested` | No [inferred] | M3+ only, and the same missing Linux arm64 emulator. |

- [inferred] The emulator can be started without acceleration, emulating the CPU in software. No source gives a speed; expect it to be too slow and flaky for a Test run. Untested.
- [inferred] Not run: `tart exec <vm> sysctl kern.hv_support` in a guest would confirm the Tart row in one command (it prints `1` on the Host).

## Option 1: Docker container with JDK + Android SDK

**What it takes**

- A Linux image with JDK 17+, the SDK command-line tools, `platforms;android-<n>`, `build-tools;<v>`, `platform-tools`, plus the agent's tools (Node, Claude Code, the skills plugin, git).
- [doc] Android Gradle plugin 8.x requires JDK 17; Gradle picks the JDK from `JAVA_HOME`. ([JDK versions](https://developer.android.com/build/jdks))
- [doc] SDK packages install headless with `sdkmanager "platform-tools" "platforms;android-36"`; licences are accepted with `sdkmanager --licenses`. ([sdkmanager](https://developer.android.com/tools/sdkmanager))

**The architecture catch**

- [measured] `aapt2`, `aapt`, `zipalign` and `aidl` in `build-tools_r36_linux.zip` are x86-64 ELF binaries. So is the `aapt2` the Android Gradle plugin downloads from Google's Maven (`aapt2-9.4.1-15978811-linux.jar`). Google publishes no Linux arm64 build of either.
- Plain terms: Docker on an Apple silicon Mac runs arm64 Linux. Android's Linux build tools are Intel-only. So the container must be an Intel (`linux/amd64`) one, with every instruction translated.
- [doc] Rosetta translation ("Accelerate x86/AMD64 binary emulation on Apple Silicon") is off by default and available only with the Apple Virtualization framework VMM. ([Docker Desktop settings](https://docs.docker.com/desktop/settings-and-maintenance/settings/))
- [doc] "Docker VMM does not currently support Rosetta, so emulation of amd64 architectures is slow." ([Docker VMM](https://docs.docker.com/desktop/features/vmm/))
- [doc] Without Rosetta, QEMU: "Emulation with QEMU can be much slower than native builds, especially for compute-heavy tasks like compilation." ([Multi-platform](https://docs.docker.com/build/building/multi-platform/))
- [inferred] The whole Gradle JVM and Kotlin compiler would run translated too, unless an arm64 container runs a native JDK and only the x86-64 tools are translated. That mixed setup is unofficial and untested.

**Tests**

- Local tests and Robolectric: yes. Instrumented tests: no (table above).

**Size and start**

- [measured] Download sizes, Linux: command-line tools 181 MB, platform 36 66 MB, build-tools 36 64 MB (146 MB unpacked), platform-tools 9 MB. Under 350 MB of SDK without the emulator.
- [inferred] With a JDK, Node, Claude Code and a warmed Gradle cache, the image lands in the low single-digit GB. Compare 86 GB for the base VM.
- [inferred] A container starts in seconds once Docker Desktop is up. Not measured: the daemon was not running.
- [doc] Docker Desktop's Linux VM takes 50% of Host memory by default (8 GB here), on top of anything else running. ([Docker Desktop settings](https://docs.docker.com/desktop/settings-and-maintenance/settings/))

**Fit with the loop**

- Docker cannot run `xcodebuild`, so the Tart VM stays for iOS. The loop would have two kinds of Sandbox and must pick one per issue. An issue touching both platforms (the repo restructure is the first) cannot get its whole Test run in one Sandbox.
- "Sandbox" is defined as "the macOS VM"; the glossary and ADR 2 ("Docker, its image and its checks are gone") would need revising.
- [doc] Sandcastle's built-in `docker()` is a bind-mount provider. ([Sandcastle README](https://github.com/mattpocock/sandcastle#readme)) That shares the Host `.git` with the agent, the risk ADR 1 guarded with the `.git` fingerprint check, which #203 removed.
- [inferred] The alternative is a custom isolated provider over `docker exec` and `docker cp`, the shape of `loop/tart.ts`, keeping the git-bundle return. New code to write and maintain.
- [inferred] Containers are not macOS VMs, so Apple's two-VM limit does not cap them. Android issues could run in parallel, memory permitting.
- A container shares the Linux VM's kernel with other containers: weaker isolation than a VM per issue, though still off the Host's macOS.

## Option 2: the Tart macOS VM with the Android toolchain added

**What it takes**

- Extra `provision` steps in `setup-image.ts`: a JDK, the SDK command-line tools, the platform and build-tools, `ANDROID_HOME`. Then a base VM rebuild.
- [measured] Google ships native macOS arm64 packages: command-line tools 155 MB, build-tools 36 79 MB, platform-tools 16 MB, platform 36 66 MB. Nothing is translated.
- A second `TestRunner` beside `xcodeTestRun` (`afk.ts` already takes the runner as a parameter), running Gradle and judged by exit code like today's Test run.

**Tests**

- Local tests and Robolectric: yes. Instrumented tests: no (table above).

**Size and start**

- Base VM: 86 GB on disk today, a 68 GB first pull. The Android toolchain adds well under 1 GB; a warmed Gradle cache adds more [inferred, unmeasured].
- [measured, ADR 2 spike #201] Clone + boot + repo copy: 32-41 s. The VM takes 6 of 10 cores and 8 of 16 GB.
- [inferred] 8 GB has to hold the Gradle daemon, the Kotlin compiler daemon and the agent. Unmeasured.

**Fit with the loop**

- Same provider, same git-bundle flow, same credentials split, same glossary. One Sandbox can run both the iOS and the Android Test run, so cross-platform issues are covered.
- Unchanged limits: one issue at a time (Apple allows two macOS VMs; 16 GB allows one), the base VM is rebuilt after an Xcode update and now also after an Android toolchain bump, and the Tart licence note in ADR 2.
- Agent and Test run still share one VM (the accepted tamper risk in ADR 2), now including the Gradle caches.
- Every Android issue pays for a macOS + Xcode VM it does not need.

## Gradle caching

Plain terms: Gradle keeps three things that make the second build fast. All of them matter because the loop gives every issue a fresh Sandbox.

| Cache | Lives in | Holds |
|---|---|---|
| Dependency cache | `~/.gradle/caches/modules-2` | Downloaded libraries (Compose, Kotlin, the Android Gradle plugin) |
| Build cache | Gradle User Home, when `org.gradle.caching=true` | Task outputs, reusable across checkouts |
| Daemon | A background JVM | Warm compiler and in-memory state |

- [doc] Dependency cache location, and `--offline` to forbid network access. ([Dependency caching](https://docs.gradle.org/current/userguide/dependency_caching.html))
- [doc] The build cache reuses outputs "from any earlier build anywhere on the local machine", unlike up-to-date checks, which only compare against the last build in the same directory. ([Build cache](https://docs.gradle.org/current/userguide/build_cache.html))
- [doc] The daemon avoids JVM start-up and keeps in-memory caches; it stops after 3 hours idle and defaults to a 512 MB heap. ([Gradle daemon](https://docs.gradle.org/current/userguide/gradle_daemon.html))
- [doc] For ephemeral builds, a seeded dependency cache can be mounted read-only through `GRADLE_RO_DEP_CACHE`, with a private writable cache per container. Incubating. ([Dependency caching](https://docs.gradle.org/current/userguide/dependency_caching.html))

**In the Tart VM.** The base VM's pre-warm Test run fills `~/.gradle`; every cloned Sandbox inherits it, as with Xcode's DerivedData today. The repo is copied in fresh, so per-project `build/` folders start empty and only the build cache can restore outputs [inferred]. The daemon lives as long as the Sandbox, so the agent's own builds warm it for the Test run [inferred].

**In Docker.** Three ways: bake a warmed `~/.gradle` into the image; mount a Host folder or volume (Sandcastle's `mounts`, documented for "package manager caches"); or mount a read-only seed with `GRADLE_RO_DEP_CACHE`. A writable shared mount lets one issue's agent leave poisoned artefacts for the next; baked and read-only caches do not [inferred].

**Both.** When a branch adds a dependency, the Sandbox downloads it (the network is open) and the cache stays stale until the base is rebuilt.

## Comparison

| | Docker container | Tart macOS VM + Android toolchain |
|---|---|---|
| Build + local tests + Robolectric | Yes | Yes |
| Instrumented tests (emulator) | No | No |
| CPU for the build | x86-64 tools under Rosetta or QEMU | Native arm64 |
| Base size | Low single-digit GB (estimate) | 86 GB today, plus about 1 GB |
| Sandbox start | Seconds (unmeasured) | 32-41 s (measured, #201) |
| Memory | Docker VM, 50% of Host by default | 8 GB VM |
| Gradle cache | Baked into the image, or mounted | Baked into the base VM by the pre-warm |
| Loop code | New provider or bind-mount `docker()`; Sandbox chosen per issue | One more `TestRunner`; provision steps |
| Issue touching iOS and Android | Two Sandboxes | One Sandbox |
| Host `.git` | Shared with `docker()`; isolated only with a custom provider | Never shared |
| Isolation | Container in a shared Linux VM | One VM per issue |
| Parallel issues | Possible, memory permitting | One at a time |
| Docs to revise | Glossary "Sandbox", ADR 2 | None beyond the README |

## Open risks

- **No timings for Gradle in either candidate.** Cold and warm Test run times, and the Rosetta penalty, are unmeasured. ADR 2 set a limit of 2x the Host for iOS; nothing comparable exists for Android.
- **Rosetta + JVM + `aapt2` in a container is unverified here.** It rests on Docker's docs and the binary architectures, not a run.
- **No emulator in the Sandbox means no instrumented test in the Test run.** Widget and Reminder behaviour against the real system would be checked only by the maintainer on a device, unless tests run somewhere else.
- **8 GB may be tight** for Gradle + Kotlin daemons + the agent in the Tart VM.
- **Shared caches are a tamper path** in both options, larger with a writable Docker mount.
