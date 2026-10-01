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

Your last run failed on the Mac host. Fix this first:

<host-feedback>
${feedback}
</host-feedback>`
    : "";
}

export const containerLimits = `- The Mac host builds and tests: this container has no Swift toolchain or simulator, so leave xcodebuild and swift to it. Its Host test run follows your run and returns any failures.
- The host also pushes, opens the PR and updates the issue: this container has no GitHub access.`;

export const doneTail = `all committed, and \`git status\` is clean. Then reply with ${completionSignal}.`;
