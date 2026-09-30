import type { Issue } from "./afk-loop.js";

export const completionSignal = "<promise>COMPLETE</promise>";

export function implementerPrompt(issue: Issue, branch: string): string {
  return `You are the Implementer for issue #${issue.number} of knn90/DailyQuest, working on branch \`${branch}\`.

<issue number="${issue.number}" title="${issue.title}">
${issue.body}
</issue>

How to work:

- Read CONTEXT.md and use its vocabulary. Follow docs/agents/coding-standards.md and docs/agents/git-conventions.md.
- Test-first: write Swift Testing tests that pin the behaviour the issue asks for, then the code that makes them pass.
- You cannot build or run tests: this container has no Swift toolchain or simulator. Skip xcodebuild and swift. The Mac host runs the full suite after you finish and returns any failures.
- Leave Package.swift, *.pbxproj, .swiftpm/, scripts and .sandcastle/ untouched; the host won't test a branch that changes them.
- Commit every change on this branch as \`[#${issue.number}] - Imperative summary\`, leaving the worktree clean.
- You have no GitHub access. The host pushes, opens the PR and updates the issue.

When the work is committed, reply with ${completionSignal}.`;
}
