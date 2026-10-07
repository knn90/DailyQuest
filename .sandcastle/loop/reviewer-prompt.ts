import type { Issue } from "./afk-loop.js";
import { repo } from "./host.js";
import { changesNoPlatform } from "./platforms.js";
import { sandboxLimits, doneTail, hostFeedbackBlock, issueBlock } from "./prompt-parts.js";

export interface ReviewBrief {
  readonly issue: Issue;
  readonly branch: string;
  readonly base: string;
  readonly standards: readonly string[];
  readonly feedback?: string;
}

export function hasOpenFindings(reply: string): boolean {
  const counts = [...reply.matchAll(/<open-findings>(\d+)<\/open-findings>/g)];
  return counts.at(-1)?.[1] !== "0";
}

export function unfixedFindings(reply: string): string | undefined {
  const blocks = [...reply.matchAll(/<unfixed-findings>([\s\S]*?)<\/unfixed-findings>/g)];
  return blocks.at(-1)?.[1]?.trim() || undefined;
}

export function pullRequestBody(reply: string): string | undefined {
  const drafts = [...reply.matchAll(/<pr-body>([\s\S]*?)<\/pr-body>/g)];
  return drafts.at(-1)?.[1]?.trim() || undefined;
}

const noStandards = `None apply: this branch ${changesNoPlatform}.`;

export function reviewerPrompt({ issue, branch, base, standards, feedback }: ReviewBrief): string {
  const task = feedback
    ? `- Your review of this branch is done and its fixes are committed (\`git log ${base}..HEAD\`). Fix only what <host-feedback> reports.`
    : `- Invoke the \`mattpocock-skills:code-review\` skill with the Skill tool. Its inputs are all here:
  - Fixed point: \`${base}\`, so the diff is \`git diff ${base}...HEAD\`.
  - Spec: the <issue> block.
  - Standards: the <coding-standards> block.
  - Then invoke the \`mattpocock-skills:codebase-design\` skill and review Design in its vocabulary: put every module the diff adds or reshapes to the deletion test, and record each shallow module, hypothetical seam and test that reaches past an interface as a Design finding.
  - Fix every Spec, Standards and Design finding on this branch. A finding you judge wrong, or a deepening that reaches beyond this diff, stays unfixed.
  - List every finding you left unfixed, one bullet each with its reason, between \`<unfixed-findings>\` and \`</unfixed-findings>\`. The maintainer reads this list in the PR.
  - An unfixed finding is open when the maintainer must decide it. One the <issue> itself settles, or that belongs to a later issue, is listed and not open.
  - Then invoke the \`mattpocock-skills:pr\` skill and draft the PR body for the branch as it now stands, between \`<pr-body>\` and \`</pr-body>\`. Its glossary is CONTEXT.md. The Host adds the \`Closes\` line, your unfixed findings and the Test run result around it.
  - End your reply with \`<open-findings>N</open-findings>\`, N being the number of open findings, 0 when there are none.`;
  const done = feedback ? "every failure in <host-feedback> is fixed" : "every finding is fixed or answered";

  return `You are the Reviewer for issue #${issue.number} of ${repo}, working on branch \`${branch}\`. The Implementer's work on it passed the Test run.

${issueBlock(issue)}

<coding-standards>
${standards.length > 0 ? standards.join("\n\n") : noStandards}
</coding-standards>${hostFeedbackBlock(feedback)}

How to work:

${task}
- Read CONTEXT.md and use its vocabulary. Follow docs/agents/git-conventions.md.
${sandboxLimits}
- Commit every fix on this branch as \`[#${issue.number}] - Imperative summary\`.

Done means ${done}, ${doneTail}`;
}
