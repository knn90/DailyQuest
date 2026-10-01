import type { Issue } from "./afk-loop.js";
import { repo } from "./host.js";
import { containerLimits, doneTail, hostFeedbackBlock, issueBlock } from "./prompt-parts.js";

export interface ReviewBrief {
  readonly issue: Issue;
  readonly branch: string;
  readonly base: string;
  readonly standards: string;
  readonly feedback?: string;
}

export function reviewerPrompt({ issue, branch, base, standards, feedback }: ReviewBrief): string {
  const task = feedback
    ? `- Your review of this branch is done and its fixes are committed (\`git log ${base}..HEAD\`). Fix only what <host-feedback> reports.`
    : `- Invoke the \`mattpocock-skills:code-review\` skill with the Skill tool. Its inputs are all here:
  - Fixed point: \`${base}\`, so the diff is \`git diff ${base}...HEAD\`.
  - Spec: the <issue> block.
  - Standards: the <coding-standards> block.
- Fix every Spec and Standards finding on this branch. A finding you judge wrong stays unfixed, with the reason in your reply.`;
  const done = feedback ? "every failure in <host-feedback> is fixed" : "every finding is fixed or answered";

  return `You are the Reviewer for issue #${issue.number} of ${repo}, working on branch \`${branch}\`. The Implementer's work on it passed the Host test run.

${issueBlock(issue)}

<coding-standards>
${standards}
</coding-standards>${hostFeedbackBlock(feedback)}

How to work:

${task}
- Read CONTEXT.md and use its vocabulary. Follow docs/agents/git-conventions.md.
${containerLimits}
- Commit every fix on this branch as \`[#${issue.number}] - Imperative summary\`.

Done means ${done}, ${doneTail}`;
}
