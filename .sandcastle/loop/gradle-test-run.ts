import { timedOutExitCode } from "./tart.js";
import { gradleFailures } from "./test-log.js";
import type { PlatformTestRun } from "./test-run.js";

export const androidRoot = "android";
const heap = "-Dorg.gradle.jvmargs=-Xmx2g";
const tasks = "testDebugUnitTest assembleDebug lintDebug";

export const gradleTestRun: PlatformTestRun = {
  async steps() {
    return [{ name: "Gradle", cwd: androidRoot, command: `./gradlew --continue ${heap} ${tasks} 2>&1`, failures: gradleFailures }];
  },

  async afterFailure(sandbox, exitCode) {
    if (exitCode === timedOutExitCode) await sandbox("pkill -9 -f 'GradleDaemon|KotlinCompileDaemon'");
  },
};
