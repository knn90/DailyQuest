// PROTOTYPE A: plain values. The loop ships the Xcode and Gradle Test runs.
import { defineLoopFromValues } from "./afk-loop.js";

export default defineLoopFromValues({
  name: "dailyquest",
  repo: "knn90/DailyQuest",
  image: { source: "ghcr.io/cirruslabs/macos-tahoe-xcode:26.4", cpus: 6, memoryMb: 8192 },
  smokeIssue: 171,
  xcode: {
    folder: "ios",
    standards: "docs/agents/coding-standards-ios.md",
    simulator: "iPhone 17",
    packageParents: ["Packages", "Features"],
    app: { workspace: "DailyQuest.xcworkspace", scheme: "DailyQuest" },
  },
  gradle: {
    folder: "android",
    standards: "docs/agents/coding-standards-android.md",
    tasks: ["testDebugUnitTest", "assembleDebug", "lintDebug"],
    jvmArgs: "-Xmx2g",
  },
});
