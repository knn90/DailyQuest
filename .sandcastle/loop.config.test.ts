import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { describe, test } from "node:test";
import loop, { android, ios } from "./loop.config.js";
import {
  implementerPrompt,
  reviewerPrompt,
  runSteps,
  timedOutExitCode,
  verifiedLine,
  type CommandResult,
  type Issue,
  type Platform,
  type SandboxExec,
} from "afk-loop";

describe("DailyQuest's Test run", () => {
  test("iOS tests every package from its folder, then builds the app from ios/", async () => {
    const { sut, commands } = makeSUT();

    const testRun = await sut.run([ios]);

    assert.equal(testRun.passed, true);
    assert.deepEqual(
      commands.slice(1).map(({ cwd, command }) => [cwd, command.split(" -destination")[0]]),
      [
        ["ios/Packages/Core", "xcodebuild test -scheme Core"],
        ["ios/Features/Today", "xcodebuild test -scheme Today"],
        ["ios", "xcodebuild build -workspace DailyQuest.xcworkspace -scheme DailyQuest"],
      ],
    );
    assert.match(commands[1]?.command ?? "", /-destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath "\$HOME\/Library\/Caches\/DailyQuest-sandcastle\/Core"/);
  });

  test("Android runs the unit tests, debug build and Lint from android/ with a 2 GB Gradle heap", async () => {
    const { sut, commands } = makeSUT();

    const testRun = await sut.run([android]);

    assert.equal(testRun.passed, true);
    assert.equal(commands.length, 1);
    assert.equal(commands[0]?.cwd, "android");
    assert.match(commands[0]?.command ?? "", /^\.\/gradlew .*-Dorg\.gradle\.jvmargs=-Xmx2g testDebugUnitTest assembleDebug lintDebug/);
  });

  test("Android counts only once android/gradlew is on the branch", () => {
    assert.equal(android.presentWhen, "android/gradlew");
    assert.equal(ios.presentWhen, undefined);
  });

  test("a failed xcodebuild is killed before the next step", async () => {
    const { sut, commands } = makeSUT({ "xcodebuild test -scheme Core": { exitCode: 65, output: "error: boom" } });

    await sut.run([ios]);

    assert.deepEqual(commands.map(({ command }) => command.split(" ").slice(0, 2).join(" ")).slice(1, 4), ["xcodebuild test", "pkill -9", "xcodebuild test"]);
  });

  test("a failing Gradle run is reported under Gradle with its compile errors", async () => {
    const { sut } = makeSUT({ "./gradlew": { exitCode: 1, output: "noise\ne: file:///w/A.kt:1:1 Unresolved reference 'x'." } });

    const testRun = await sut.run([android]);

    assert.deepEqual(testRun, { passed: false, log: "## Gradle\ne: file:///w/A.kt:1:1 Unresolved reference 'x'." });
  });

  test("a timed-out Gradle run has its daemons killed", async () => {
    const { sut, commands } = makeSUT({ "./gradlew": { exitCode: timedOutExitCode, output: "" } });

    await sut.run([android]);

    assert.match(commands.at(-1)?.command ?? "", /^pkill .*GradleDaemon/);
  });

  test("a failed Gradle run keeps its daemons warm", async () => {
    const { sut, commands } = makeSUT({ "./gradlew": { exitCode: 1, output: "" } });

    await sut.run([android]);

    assert.equal(commands.length, 1);
  });
});

describe("DailyQuest's Behavior check", () => {
  test("iOS names the verify-dailyquest Verify skill, which is in the repo", () => {
    assert.equal(ios.verifySkill, "verify-dailyquest");
    assert.ok(existsSync(new URL("../.claude/skills/verify-dailyquest/SKILL.md", import.meta.url)));
  });
});

describe("DailyQuest's prompts", () => {
  const issue: Issue = { number: 7, title: "Fix streak", body: "Body", labels: [], openBlockers: 0 };
  const standards =
    "Follow the coding standards for the folder you change (docs/agents/coding-standards-ios.md for `ios/`, docs/agents/coding-standards-android.md for `android/`) and docs/agents/git-conventions.md.";
  const builds =
    "- This Sandbox is a macOS VM with Xcode and the Android SDK. Build and test your work before you finish: for `ios/`, run `xcodebuild` on the iPhone 17 simulator; for `android/`, run `./gradlew --continue -Dorg.gradle.jvmargs=-Xmx2g testDebugUnitTest assembleDebug lintDebug` from `android/`. The loop's Test run follows your run and decides: it covers each of the two folders your branch changes, with any failures returned to you.";

  const reviewerBuilds =
    "- This Sandbox is a macOS VM with Xcode and the Android SDK. To check a finding you may build and test: for `ios/`, run `xcodebuild` on the iPhone 17 simulator; for `android/`, run `./gradlew --continue -Dorg.gradle.jvmargs=-Xmx2g testDebugUnitTest assembleDebug lintDebug` from `android/`. No Test run follows your run.";

  test("the Implementer's prompt names both platforms' standards and builds", () => {
    const prompt = implementerPrompt(loop, issue, "issue/7-fix-streak");

    assert.ok(prompt.includes(standards));
    assert.ok(prompt.includes(builds));
  });

  test("the Reviewer's prompt names the builds, and no standards for a branch changing neither platform", () => {
    const prompt = reviewerPrompt({ project: loop, issue, branch: "issue/7-fix-streak", base: "abc123", standards: [] });

    assert.ok(prompt.includes(reviewerBuilds));
    assert.match(prompt, /<coding-standards>\nNone apply: this branch changes neither `ios\/` nor `android\/`\.\n<\/coding-standards>/);
  });
});

describe("DailyQuest's Verified line", () => {
  test("names what each platform's Test run covered", () => {
    assert.equal(
      verifiedLine(loop.platforms, [ios, android]),
      "Verified: the Test run passed on the reviewed commit (every iOS package's tests and the app build on the iPhone 17 simulator; the Android unit tests, debug build and Lint).",
    );
  });

  test("says there was no Test run for a branch changing neither platform", () => {
    assert.equal(verifiedLine(loop.platforms, []), "No Test run: the branch changes neither `ios/` nor `android/`.");
  });
});

describe("DailyQuest's .sandcastle README", () => {
  test("shows the afk-loop commands and points to the loop's README", () => {
    const readme = readFileSync(new URL("README.md", import.meta.url), "utf8");

    for (const command of ["afk-loop run", "afk-loop smoke", "afk-loop build-image"]) assert.ok(readme.includes(command), command);
    assert.ok(readme.includes("(https://github.com/knn90/afk-loop#readme)"));
  });
});

// MARK: - Helpers

function makeSUT(results: Record<string, CommandResult> = {}) {
  const commands: { cwd?: string; command: string }[] = [];
  const packages = "ios/Features/Today/Package.swift\nios/Packages/Core/Package.swift\n";
  const sandbox: SandboxExec = async (command, options) => {
    commands.push({ cwd: options?.cwd, command });
    if (command.startsWith("find ")) return { exitCode: 0, output: packages };
    const stubbed = Object.entries(results).find(([prefix]) => command.startsWith(prefix));
    return stubbed?.[1] ?? { exitCode: 0, output: "" };
  };
  const sut = { run: (platforms: Platform[]) => runSteps(sandbox, platforms, () => {}) };
  return { sut, commands };
}
