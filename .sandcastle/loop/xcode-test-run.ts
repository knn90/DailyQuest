import { appendFileSync, mkdirSync } from "node:fs";
import { dirname, relative } from "node:path";
import type { SandboxExec, TestRunner } from "./afk-loop.js";
import { branchFileName, check, configDir, lines, repoRoot } from "./host.js";
import { failedStepsSummary, type StepOutput } from "./test-log.js";

const destination = "platform=iOS Simulator,name=iPhone 17";
const iosRoot = "ios";
const packageParents = [`${iosRoot}/Packages`, `${iosRoot}/Features`];
const derivedData = "$HOME/Library/Caches/DailyQuest-sandcastle";
const timeoutMs = 30 * 60 * 1000;

interface Step {
  readonly name: string;
  readonly cwd?: string;
  readonly command: string;
}

function rawLogFile(branch: string): string {
  return `${configDir}logs/${branchFileName(branch)}-test-run.log`;
}

async function packageDirs(sandbox: SandboxExec): Promise<string[]> {
  const found = await sandbox(`find ${packageParents.join(" ")} -mindepth 2 -maxdepth 2 -name Package.swift`);
  check(found.exitCode === 0, `listing packages in the Sandbox failed: ${found.output}`);
  const dirs = lines(found.output).map(dirname);
  return packageParents.flatMap((parent) => dirs.filter((dir) => dirname(dir) === parent).sort());
}

async function steps(sandbox: SandboxExec): Promise<Step[]> {
  const xcodebuild = (action: string, scheme: string) =>
    `xcodebuild ${action} -scheme ${scheme} -destination '${destination}' -derivedDataPath "${derivedData}/${scheme}" 2>&1`;
  const packageSteps = (await packageDirs(sandbox)).map((path) => {
    const scheme = path.split("/").at(-1) ?? path;
    return { name: scheme, cwd: path, command: xcodebuild("test", scheme) };
  });
  return [...packageSteps, { name: "DailyQuest", cwd: iosRoot, command: xcodebuild("build -workspace DailyQuest.xcworkspace", "DailyQuest") }];
}

export const xcodeTestRun: TestRunner = {
  async run(sandbox, branch) {
    const rawLog = rawLogFile(branch);
    mkdirSync(dirname(rawLog), { recursive: true });
    console.log(`Test run on ${branch}, log: ${rawLog}`);
    appendFileSync(rawLog, `\n##### Test run ${new Date().toISOString()}\n`);

    const failures: StepOutput[] = [];
    for (const step of await steps(sandbox)) {
      const { exitCode, output } = await sandbox(step.command, { cwd: step.cwd, timeoutMs });
      appendFileSync(rawLog, `=== ${step.name}: ${step.command}\n${output}\n`);
      if (exitCode === 0) continue;
      failures.push({ name: step.name, output });
      await sandbox("pkill -9 -x xcodebuild");
    }

    return failures.length > 0 ? { passed: false, log: failedStepsSummary(failures) } : { passed: true, log: "" };
  },

  rawLogPath(branch) {
    return relative(repoRoot, rawLogFile(branch));
  },
};
