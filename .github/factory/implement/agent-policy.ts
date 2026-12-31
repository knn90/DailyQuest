import { pathToFileURL } from "node:url";
import { outputDir } from "../shared/run.js";

const tools = ["Read", "Edit", "Write", "Glob", "Grep", "TodoWrite", "Task", "Agent", "Skill"];
const commands = [
  "git add", "git commit", "git status", "git diff", "git log", "git show", "git mv", "git rm", "git restore", "git stash",
  "xcodebuild", "xcrun", "swift", "./gradlew", ".claude/skills/verify-dailyquest/scripts/dq",
  "cd", "ls", "cat", "find", "grep", "head", "tail", "wc", "sort", "diff", "sed", "mkdir", "cp", "mv", "rm", "touch", "echo", "pwd", "which", "sleep",
];
const blocked = ["gh", "curl", "wget", "git push", "git remote", "git config", "sudo"];

export const agentPolicy = (outputDir: string) => ({
  allowManagedPermissionRulesOnly: true,
  permissions: {
    allow: [...tools, ...commands.map((command) => `Bash(${command}:*)`)],
    deny: ["WebFetch", "WebSearch", ...blocked.map((command) => `Bash(${command}:*)`)],
    additionalDirectories: [outputDir],
  },
});

if (import.meta.url === pathToFileURL(process.argv[1] ?? "").href) {
  process.stdout.write(JSON.stringify(agentPolicy(outputDir()), null, 2));
}
