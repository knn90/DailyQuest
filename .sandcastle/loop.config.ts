import { dirname } from "node:path";
import { check, lines } from "./loop/host.js";
import { defineLoop } from "./loop/loop-config.js";
import type { Platform, Step } from "./loop/platforms.js";
import { timedOutExitCode } from "./loop/tart.js";
import { gradleFailures, xcodeFailures } from "./loop/test-log.js";

const simulator = "iPhone 17";
const packageParents = ["ios/Packages", "ios/Features"];
const derivedData = "$HOME/Library/Caches/DailyQuest-sandcastle";
const xcodebuild = (action: string, scheme: string) =>
  `xcodebuild ${action} -scheme ${scheme} -destination 'platform=iOS Simulator,name=${simulator}' -derivedDataPath "${derivedData}/${scheme}" 2>&1`;
const xcodeStep = (name: string, cwd: string, action: string): Step => ({ name, cwd, command: xcodebuild(action, name), format: xcodeFailures });

export const ios: Platform = {
  name: "ios",
  folder: "ios",
  standards: "docs/agents/coding-standards-ios.md",
  agentBuildHint: `run \`xcodebuild\` on the ${simulator} simulator`,
  verified: `every iOS package's tests and the app build on the ${simulator} simulator`,
  async steps(sandbox) {
    const found = await sandbox(`find ${packageParents.join(" ")} -mindepth 2 -maxdepth 2 -name Package.swift`);
    check(found.exitCode === 0, `listing packages in the Sandbox failed: ${found.output}`);
    const dirs = lines(found.output).map(dirname);
    const packages = packageParents.flatMap((parent) => dirs.filter((dir) => dirname(dir) === parent).sort());
    return [...packages.map((path) => xcodeStep(path.split("/").at(-1) ?? path, path, "test")), xcodeStep("DailyQuest", "ios", "build -workspace DailyQuest.xcworkspace")];
  },
  async afterFailure(sandbox) {
    await sandbox("pkill -9 -x xcodebuild");
  },
};

const gradleCommand = "./gradlew --continue -Dorg.gradle.jvmargs=-Xmx2g testDebugUnitTest assembleDebug lintDebug";

export const android: Platform = {
  name: "android",
  folder: "android",
  standards: "docs/agents/coding-standards-android.md",
  presentWhen: "android/gradlew",
  agentBuildHint: `run \`${gradleCommand}\` from \`android/\``,
  verified: "the Android unit tests, debug build and Lint",
  async steps() {
    return [{ name: "Gradle", cwd: "android", command: `${gradleCommand} 2>&1`, format: gradleFailures }];
  },
  async afterFailure(sandbox, exitCode) {
    if (exitCode === timedOutExitCode) await sandbox("pkill -9 -f 'GradleDaemon|KotlinCompileDaemon'");
  },
};

export default defineLoop({
  name: "dailyquest",
  repo: "knn90/DailyQuest",
  image: {
    source: "ghcr.io/cirruslabs/macos-tahoe-xcode:26.4",
    cpus: 6,
    memoryMb: 8192,
    provision: ["xcodebuild -version"],
    tools: "Xcode and the Android SDK",
  },
  smokeIssue: 171,
  platforms: [ios, android],
});
