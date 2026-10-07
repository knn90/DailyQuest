import { dirname } from "node:path";
import type { SandboxExec } from "./afk-loop.js";
import { check, lines } from "./host.js";
import { iosSimulator, platformRules } from "./platforms.js";
import { xcodeFailures } from "./test-log.js";
import type { PlatformTestRun, Step } from "./test-run.js";

const destination = `platform=iOS Simulator,name=${iosSimulator}`;
const iosRoot = platformRules.ios.root;
const packageParents = [`${iosRoot}/Packages`, `${iosRoot}/Features`];
const derivedData = "$HOME/Library/Caches/DailyQuest-sandcastle";

async function packageDirs(sandbox: SandboxExec): Promise<string[]> {
  const found = await sandbox(`find ${packageParents.join(" ")} -mindepth 2 -maxdepth 2 -name Package.swift`);
  check(found.exitCode === 0, `listing packages in the Sandbox failed: ${found.output}`);
  const dirs = lines(found.output).map(dirname);
  return packageParents.flatMap((parent) => dirs.filter((dir) => dirname(dir) === parent).sort());
}

export const xcodeTestRun: PlatformTestRun = {
  async steps(sandbox) {
    const xcodebuild = (action: string, scheme: string) =>
      `xcodebuild ${action} -scheme ${scheme} -destination '${destination}' -derivedDataPath "${derivedData}/${scheme}" 2>&1`;
    const step = (name: string, cwd: string, action: string): Step => ({ name, cwd, command: xcodebuild(action, name), format: xcodeFailures });
    const packageSteps = (await packageDirs(sandbox)).map((path) => step(path.split("/").at(-1) ?? path, path, "test"));
    return [...packageSteps, step("DailyQuest", iosRoot, "build -workspace DailyQuest.xcworkspace")];
  },

  async afterFailure(sandbox) {
    await sandbox("pkill -9 -x xcodebuild");
  },
};
