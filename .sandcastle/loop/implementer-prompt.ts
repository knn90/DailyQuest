import type { Issue } from "./afk-loop.js";
import { repo } from "./host.js";

export const completionSignal = "<promise>COMPLETE</promise>";

export function hostFeedbackBlock(feedback?: string): string {
  return feedback
    ? `

Your last run failed on the Mac host. Fix this first:

<host-feedback>
${feedback}
</host-feedback>`
    : "";
}

export function implementerPrompt(issue: Issue, branch: string, feedback?: string): string {
  const feedbackDone = feedback ? ", every failure in <host-feedback> is fixed" : "";

  return `You are the Implementer for issue #${issue.number} of ${repo}, working on branch \`${branch}\`.

<issue>
# ${issue.title}

${issue.body}
</issue>${hostFeedbackBlock(feedback)}

How to work:

- Read CONTEXT.md and use its vocabulary. Follow docs/agents/coding-standards.md and docs/agents/git-conventions.md.
- Red first: for each behaviour the issue asks for, write a Swift Testing test that would fail without it, then the code that makes it pass.
- You cannot build or run tests: this container has no Swift toolchain or simulator. Skip xcodebuild and swift. The Mac host runs the full suite after you finish and returns any failures.
- Commit every change on this branch as \`[#${issue.number}] - Imperative summary\`.
- You have no GitHub access. The host pushes, opens the PR and updates the issue.

Done means every acceptance criterion in the issue has a test and the code for it${feedbackDone}, all committed, and \`git status\` is clean. Then reply with ${completionSignal}.`;
}
