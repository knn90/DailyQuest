import assert from "node:assert/strict";
import { describe, test } from "node:test";
import type { CommandResult, SandboxExec } from "./afk-loop.js";
import type { Platform } from "./platforms.js";
import { timedOutExitCode } from "./tart.js";
import { runSteps } from "./test-run.js";

describe("runSteps", () => {
  test("iOS tests every package from its folder, then builds the app from ios/", async () => {
    const { sut, commands } = makeSUT();

    const testRun = await sut.run(["ios"]);

    assert.equal(testRun.passed, true);
    assert.deepEqual(
      commands.slice(1).map(({ cwd, command }) => [cwd, command.split(" -destination")[0]]),
      [
        ["ios/Packages/Core", "xcodebuild test -scheme Core"],
        ["ios/Features/Today", "xcodebuild test -scheme Today"],
        ["ios", "xcodebuild build -workspace DailyQuest.xcworkspace -scheme DailyQuest"],
      ],
    );
  });

  test("Android runs the unit tests, debug build and Lint from android/ with a 2 GB Gradle heap", async () => {
    const { sut, commands } = makeSUT();

    const testRun = await sut.run(["android"]);

    assert.equal(testRun.passed, true);
    assert.equal(commands.length, 1);
    assert.equal(commands[0]?.cwd, "android");
    assert.match(commands[0]?.command ?? "", /^\.\/gradlew .*-Dorg\.gradle\.jvmargs=-Xmx2g testDebugUnitTest assembleDebug lintDebug/);
  });

  test("both platforms run both, iOS first", async () => {
    const { sut, commands } = makeSUT();

    await sut.run(["ios", "android"]);

    assert.deepEqual(commands.map(({ command }) => command.split(" ")[0]), ["find", "xcodebuild", "xcodebuild", "xcodebuild", "./gradlew"]);
  });

  test("a failing step fails the Test run with its filtered output under its name, and the later steps still run", async () => {
    const { sut, commands } = makeSUT({ "./gradlew": { exitCode: 1, output: "noise\ne: file:///w/A.kt:1:1 Unresolved reference 'x'." } });

    const testRun = await sut.run(["android", "ios"]);

    assert.deepEqual(testRun, { passed: false, log: "## Gradle\ne: file:///w/A.kt:1:1 Unresolved reference 'x'." });
    assert.equal(commands.filter(({ command }) => command.startsWith("xcodebuild")).length, 3);
  });

  test("a failed xcodebuild is killed before the next step", async () => {
    const { sut, commands } = makeSUT({ "xcodebuild test -scheme Core": { exitCode: 65, output: "error: boom" } });

    await sut.run(["ios"]);

    assert.deepEqual(commands.map(({ command }) => command.split(" ").slice(0, 2).join(" ")).slice(1, 4), [
      "xcodebuild test",
      "pkill -9",
      "xcodebuild test",
    ]);
  });

  test("a timed-out Gradle run has its daemons killed", async () => {
    const { sut, commands } = makeSUT({ "./gradlew": { exitCode: timedOutExitCode, output: "" } });

    await sut.run(["android"]);

    assert.match(commands.at(-1)?.command ?? "", /^pkill .*GradleDaemon/);
  });

  test("a failed Gradle run keeps its daemons warm", async () => {
    const { sut, commands } = makeSUT({ "./gradlew": { exitCode: 1, output: "" } });

    await sut.run(["android"]);

    assert.equal(commands.length, 1);
  });

  test("every step's raw output is recorded", async () => {
    const { sut, recorded } = makeSUT({ "./gradlew": { exitCode: 0, output: "BUILD SUCCESSFUL" } });

    await sut.run(["android"]);

    assert.match(recorded.join(""), /^=== Gradle: \.\/gradlew .*\nBUILD SUCCESSFUL\n$/);
  });
});

// MARK: - Helpers

function makeSUT(results: Record<string, CommandResult> = {}) {
  const commands: { cwd?: string; command: string }[] = [];
  const recorded: string[] = [];
  const packages = "ios/Features/Today/Package.swift\nios/Packages/Core/Package.swift\n";
  const sandbox: SandboxExec = async (command, options) => {
    commands.push({ cwd: options?.cwd, command });
    if (command.startsWith("find ")) return { exitCode: 0, output: packages };
    const stubbed = Object.entries(results).find(([prefix]) => command.startsWith(prefix));
    return stubbed?.[1] ?? { exitCode: 0, output: "" };
  };
  const sut = { run: (platforms: Platform[]) => runSteps(sandbox, platforms, (text) => recorded.push(text)) };
  return { sut, commands, recorded };
}
