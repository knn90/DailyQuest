// PROTOTYPE C: B's interface, with loop-shipped factories. A project with an odd layout hand-writes its Platform as in B.
import { defineLoop, gradlePlatform, xcodePlatform } from "./afk-loop.js";

export default defineLoop({
  name: "dailyquest",
  repo: "knn90/DailyQuest",
  image: { source: "ghcr.io/cirruslabs/macos-tahoe-xcode:26.4", cpus: 6, memoryMb: 8192 },
  smokeIssue: 171,
  platforms: [
    xcodePlatform({
      folder: "ios",
      standards: "docs/agents/coding-standards-ios.md",
      simulator: "iPhone 17",
      packageParents: ["Packages", "Features"],
      app: { workspace: "DailyQuest.xcworkspace", scheme: "DailyQuest" },
    }),
    gradlePlatform({
      folder: "android",
      standards: "docs/agents/coding-standards-android.md",
      tasks: ["testDebugUnitTest", "assembleDebug", "lintDebug"],
      jvmArgs: "-Xmx2g",
    }),
  ],
});
