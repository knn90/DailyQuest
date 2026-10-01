import { spawn } from "node:child_process";
import { appendFileSync, existsSync, mkdirSync, readdirSync, rmSync } from "node:fs";
import { homedir } from "node:os";
import { relative } from "node:path";
import type { HostTestRunner } from "./afk-loop.js";
import { failedStepsSummary, type StepOutput } from "./host-test-log.js";
import { branchFileName, configDir, repoRoot } from "./host.js";

const destination = "platform=iOS Simulator,name=iPhone 17";
const packageParents = ["Packages", "Features"];
const timeoutMs = 30 * 60 * 1000;

interface Step {
  readonly name: string;
  readonly cwd: string;
  readonly args: string[];
}

function packageDirs(worktreePath: string): string[] {
  return packageParents.flatMap((parent) =>
    readdirSync(`${worktreePath}/${parent}`)
      .sort()
      .map((name) => `${parent}/${name}`)
      .filter((path) => existsSync(`${worktreePath}/${path}/Package.swift`)),
  );
}

function rawLogFile(branch: string): string {
  return `${configDir}logs/${branchFileName(branch)}-host-tests.log`;
}

function derivedDataPath(branch: string): string {
  return `${homedir()}/Library/Caches/DailyQuest-sandcastle/${branch}`;
}

function steps(worktreePath: string, derivedData: string): Step[] {
  const packageSteps = packageDirs(worktreePath).map((path) => {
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
    const rawLog = rawLogFile(branch);
    mkdirSync(`${configDir}logs`, { recursive: true });
    console.log(`Host test run on ${branch}, log: ${rawLog}`);
    appendFileSync(rawLog, `\n##### Host test run ${new Date().toISOString()}\n`);

    const failures: StepOutput[] = [];
    for (const step of steps(worktreePath, derivedDataPath(branch))) {
      const { passed, output } = await xcodebuild(step);
      appendFileSync(rawLog, `=== ${step.name}: xcodebuild ${step.args.join(" ")}\n${output}\n`);
      if (!passed) failures.push({ name: step.name, output });
    }

    return failures.length > 0 ? { passed: false, log: failedStepsSummary(failures) } : { passed: true, log: "" };
  },

  rawLogPath(branch) {
    return relative(repoRoot, rawLogFile(branch));
  },

  async release(branch) {
    rmSync(derivedDataPath(branch), { recursive: true, force: true });
  },
};
