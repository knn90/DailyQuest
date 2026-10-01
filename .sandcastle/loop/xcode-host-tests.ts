import { spawn } from "node:child_process";
import { appendFileSync, mkdirSync, rmSync } from "node:fs";
import { homedir } from "node:os";
import type { HostTestRunner } from "./afk-loop.js";
import { failedStepsSummary } from "./host-test-log.js";
import { configDir } from "./host.js";

const destination = "platform=iOS Simulator,name=iPhone 17";
const packages = ["Packages/Core", "Features/Today", "Features/Habit", "Features/Onboarding", "Features/Reminders"];
const timeoutMs = 30 * 60 * 1000;

interface Step {
  readonly name: string;
  readonly cwd: string;
  readonly args: string[];
}

function steps(worktreePath: string, derivedData: string): Step[] {
  const packageSteps = packages.map((path) => {
    const scheme = path.split("/").at(-1) ?? path;
    return {
      name: scheme,
      cwd: `${worktreePath}/${path}`,
      args: ["test", "-scheme", scheme, "-destination", destination, "-derivedDataPath", `${derivedData}/${scheme}`],
    };
  });
  const appStep = {
    name: "DailyQuest",
    cwd: worktreePath,
    args: ["build", "-workspace", "DailyQuest.xcworkspace", "-scheme", "DailyQuest", "-destination", destination, "-derivedDataPath", `${derivedData}/DailyQuest`],
  };
  return [...packageSteps, appStep];
}

function xcodebuild(step: Step): Promise<{ passed: boolean; output: string }> {
  const { GH_TOKEN, GITHUB_TOKEN, ...env } = process.env;
  return new Promise((resolve) => {
    const child = spawn("xcodebuild", step.args, { cwd: step.cwd, env, timeout: timeoutMs });
    let output = "";
    child.stdout.on("data", (chunk) => (output += chunk));
    child.stderr.on("data", (chunk) => (output += chunk));
    child.on("error", (error) => resolve({ passed: false, output: `${output}\nerror: ${error.message}` }));
    child.on("close", (code, signal) => {
      const timedOut = signal ? `\nerror: xcodebuild stopped by ${signal} (timeout ${timeoutMs / 60000} min)` : "";
      resolve({ passed: code === 0, output: output + timedOut });
    });
  });
}

export const xcodeHostTests: HostTestRunner = {
  async run(worktreePath, branch) {
    const derivedData = `${homedir()}/Library/Caches/DailyQuest-sandcastle/${branch}`;
    const rawLog = `${configDir}logs/${branch.replaceAll("/", "-")}-host-tests.log`;
    mkdirSync(`${configDir}logs`, { recursive: true });
    console.log(`Host test run on ${branch}, log: ${rawLog}`);
    appendFileSync(rawLog, `\n##### Host test run ${new Date().toISOString()}\n`);

    const failures: { name: string; output: string }[] = [];
    for (const step of steps(worktreePath, derivedData)) {
      const { passed, output } = await xcodebuild(step);
      appendFileSync(rawLog, `=== ${step.name}: xcodebuild ${step.args.join(" ")}\n${output}\n`);
      if (!passed) failures.push({ name: step.name, output });
    }

    if (failures.length > 0) return { passed: false, log: failedStepsSummary(failures) };
    rmSync(derivedData, { recursive: true, force: true });
    return { passed: true, log: "" };
  },
};
