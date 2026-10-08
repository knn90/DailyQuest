import { defineLoop } from "./loop/loop-config.js";

export default defineLoop({
  name: "dailyquest",
  repo: "knn90/DailyQuest",
  image: { source: "ghcr.io/cirruslabs/macos-tahoe-xcode:26.4", cpus: 6, memoryMb: 8192, provision: ["xcodebuild -version"] },
  smokeIssue: 171,
});
