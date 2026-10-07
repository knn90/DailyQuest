import { platformRules } from "./platforms.js";
import { timedOutExitCode } from "./tart.js";
import { gradleFailures } from "./test-log.js";
import type { PlatformTestRun } from "./test-run.js";

export const androidRoot = platformRules.android.root;
export const gradleWrapper = `${androidRoot}/gradlew`;
export const gradleCommand = "./gradlew --continue -Dorg.gradle.jvmargs=-Xmx2g testDebugUnitTest assembleDebug lintDebug";

export const gradleTestRun: PlatformTestRun = {
  async steps() {
    return [{ name: "Gradle", cwd: androidRoot, command: `${gradleCommand} 2>&1`, format: gradleFailures }];
  },

  async afterFailure(sandbox, exitCode) {
    if (exitCode === timedOutExitCode) await sandbox("pkill -9 -f 'GradleDaemon|KotlinCompileDaemon'");
  },
};
