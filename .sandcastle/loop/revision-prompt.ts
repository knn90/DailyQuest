import type { Issue, NumberedComment } from "./afk-loop.js";
import { repo } from "./host.js";
import { completionSignal, containerLimits, hostFeedbackBlock, issueBlock } from "./prompt-parts.js";

export interface RevisionBrief {
  readonly issue: Issue;
  readonly pullRequest: number;
  readonly branch: string;
  readonly base: string;
  readonly comments: readonly NumberedComment[];
  readonly feedback?: string;
}

function commentBlock(comment: NumberedComment): string {
  const place = comment.path ? ` path="${comment.path}"${comment.line ? ` line="${comment.line}"` : ""}` : "";
  const hunk = comment.diffHunk ? `<diff-hunk>\n${comment.diffHunk}\n</diff-hunk>\n` : "";
  const lines = [comment, ...comment.replies].map(({ author, body }) => `${author}: ${body}`);
  return `<comment id="${comment.id}"${place}>\n${hunk}${lines.join("\n")}\n</comment>`;
}

export function revisionPrompt({ issue, pullRequest, branch, base, comments, feedback }: RevisionBrief): string {
  const feedbackDone = feedback ? ", every failure in <host-feedback> is fixed" : "";
  const ids = comments.map((comment) => comment.id).join(", ");

  return `You are the Implementer revising PR #${pullRequest} for issue #${issue.number} of ${repo}, on branch \`${branch}\`. The maintainer reviewed the PR; their open comments follow the issue.

${issueBlock(issue)}

<review-comments>
${comments.map(commentBlock).join("\n")}
</review-comments>${hostFeedbackBlock(feedback)}

How to work:

- Read CONTEXT.md and use its vocabulary. Follow docs/agents/coding-standards.md and docs/agents/git-conventions.md.
- Give every comment a verdict before you edit anything. A comment is valid when all three checks hold, taken in order:
  1. It still applies to the current code.
  2. It agrees with the <issue>, docs/agents/coding-standards.md and CONTEXT.md. A comment that contradicts them is \`declined\`, citing the rule.
  3. It is fixable within this PR's diff (\`git diff ${base}...HEAD\`) and outside build configuration and loop tooling: package manifests, Xcode project files, scripts, \`.github/\`, \`.sandcastle/\`.
- The verdicts:
  - \`fixed\`: valid, and you fix it on this branch.
  - \`declined\`: a check failed; your reply names the check and the evidence.
  - \`question\`: too unclear to act on; your reply asks the question.
- Judge each comment on its own: a \`declined\` or \`question\` comment still gets its reply, and every other comment is still worked.
- Invoke the \`mattpocock-skills:tdd\` skill with the Skill tool and fix the valid comments with it: a comment that changes behaviour gets its failing Swift Testing test first.
${containerLimits}
- The host posts your replies on the PR and resolves the \`fixed\` threads once the branch is green and pushed.
- Commit every change on this branch as \`[#${issue.number}] - Imperative summary\`.

Done means every comment has a verdict, every \`fixed\` comment's change is committed${feedbackDone}, and \`git status\` is clean. Then end your reply with one line for each of ${ids}, followed by the completion signal:

<replies>
<id> | <verdict> | <one-line reply>
</replies>
${completionSignal}`;
}
