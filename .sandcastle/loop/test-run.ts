import { appendFileSync, mkdirSync } from "node:fs";
import { dirname, relative } from "node:path";
import type { SandboxExec, TestRunner } from "./afk-loop.js";
import { gradleTestRun } from "./gradle-test-run.js";
import { branchFileName, configDir, repoRoot } from "./host.js";
import type { Platform } from "./platforms.js";
import { failedStepsSummary, type FailureFormat, type StepOutput } from "./test-log.js";
import { xcodeTestRun } from "./xcode-test-run.js";

const timeoutMs = 30 * 60 * 1000;

export interface Step {
  readonly name: string;
  readonly cwd: string;
  readonly command: string;
  readonly failures: FailureFormat;
}

export interface PlatformTestRun {
  steps(sandbox: SandboxExec): Promise<Step[]>;
  afterFailure(sandbox: SandboxExec, exitCode: number): Promise<void>;
}

const platformTestRuns: Record<Platform, PlatformTestRun> = { ios: xcodeTestRun, android: gradleTestRun };

function rawLogFile(branch: string): string {
  return `${configDir}logs/${branchFileName(branch)}-test-run.log`;
}

export async function runSteps(
  sandbox: SandboxExec,
  platforms: readonly Platform[],
  record: (text: string) => void,
): Promise<{ passed: boolean; log: string }> {
  const failures: StepOutput[] = [];
  for (const platform of platforms) {
    const testRun = platformTestRuns[platform];
    for (const step of await testRun.steps(sandbox)) {
      const { exitCode, output } = await sandbox(step.command, { cwd: step.cwd, timeoutMs });
      record(`=== ${step.name}: ${step.command}\n${output}\n`);
      if (exitCode === 0) continue;
      failures.push({ name: step.name, output, failures: step.failures });
      await testRun.afterFailure(sandbox, exitCode);
    }
  }
  return failures.length > 0 ? { passed: false, log: failedStepsSummary(failures) } : { passed: true, log: "" };
}

export const routedTestRun: TestRunner = {
  async run(sandbox, branch, platforms) {
    const rawLog = rawLogFile(branch);
    mkdirSync(dirname(rawLog), { recursive: true });
    console.log(`Test run (${platforms.join(", ")}) on ${branch}, log: ${rawLog}`);
    appendFileSync(rawLog, `\n##### Test run ${new Date().toISOString()}\n`);
    return runSteps(sandbox, platforms, (text) => appendFileSync(rawLog, text));
  },

  rawLogPath(branch) {
    return relative(repoRoot, rawLogFile(branch));
  },
};
