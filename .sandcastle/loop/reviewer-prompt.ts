import type { Issue } from "./afk-loop.js";
import { repo } from "./host.js";
import { completionSignal, hostFeedbackBlock } from "./implementer-prompt.js";

export interface Review {
  readonly issue: Issue;
  readonly branch: string;
  readonly base: string;
  readonly standards: string;
  readonly feedback?: string;
}

export function reviewerPrompt({ issue, branch, base, standards, feedback }: Review): string {
  const feedbackDone = feedback ? ", every failure in <host-feedback> is fixed" : "";

  return `You are the Reviewer for issue #${issue.number} of ${repo}, working on branch \`${branch}\`. The Implementer's work on it passed the Mac host's full test suite.

<issue>
# ${issue.title}

${issue.body}
</issue>

<coding-standards>
${standards}
</coding-standards>${hostFeedbackBlock(feedback)}

How to work:

- Invoke the \`mattpocock-skills:code-review\` skill with the Skill tool. Its inputs are all here:
  - Fixed point: \`${base}\`, so the diff is \`git diff ${base}...HEAD\`.
  - Spec: the <issue> block.
  - Standards: the <coding-standards> block.
- Fix every finding on this branch, in both axes. A finding you judge wrong stays unfixed, with the reason in your reply.
- Read CONTEXT.md and use its vocabulary. Follow docs/agents/git-conventions.md.
- You cannot build or run tests: this container has no Swift toolchain or simulator. Skip xcodebuild and swift. The Mac host reruns the full suite after you finish and returns any failures.
- Commit every fix on this branch as \`[#${issue.number}] - Imperative summary\`.
- You have no GitHub access. The host pushes, opens the PR and updates the issue.

Done means every finding is fixed or answered${feedbackDone}, all committed, and \`git status\` is clean. Then reply with ${completionSignal}.`;
}
