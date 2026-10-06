import type { Issue } from "./afk-loop.js";

export const completionSignal = "<promise>COMPLETE</promise>";

export function issueBlock(issue: Issue): string {
  return `<issue>
# ${issue.title}

${issue.body}
</issue>`;
}

export function hostFeedbackBlock(feedback?: string): string {
  return feedback
    ? `

Your last run was rejected. Fix this first:

<host-feedback>
${feedback}
</host-feedback>`
    : "";
}

const sandboxBuilds =
  "- This Sandbox is a macOS VM with Xcode: run `xcodebuild` on the iPhone 17 simulator to build and test your work before you finish. The loop's Test run follows your run and decides: every package's tests and the app build, with any failures returned to you.";

export const sandboxLimits = `${sandboxBuilds}
- The Host pushes, opens the PR and updates the issue: this Sandbox has no GitHub access.`;

export const revisionSandboxLimits = `${sandboxBuilds}
- The Host pushes, posts your replies on the PR and resolves the \`fixed\` threads once the branch is green: this Sandbox has no GitHub access.`;

export const doneTail = `all committed, and \`git status\` is clean. Then reply with ${completionSignal}.`;
