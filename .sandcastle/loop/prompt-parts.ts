import type { Issue } from "./afk-loop.js";
import { gradleCommand } from "./gradle-test-run.js";
import { linkedIssueBlock } from "./linked-issues.js";
import { allPlatforms, folder, iosSimulator, platformRules } from "./platforms.js";

export const completionSignal = "<promise>COMPLETE</promise>";

export const glossaryRule = "Read GLOSSARY.md and use its vocabulary; if GLOSSARY-MAP.md exists, follow it to the context you change.";

export function lastBlock(reply: string, tag: string): string | undefined {
  const blocks = [...reply.matchAll(new RegExp(`<${tag}>((?:(?!<${tag}>)[\\s\\S])*?)</${tag}>`, "g"))];
  return blocks.at(-1)?.[1]?.trim() || undefined;
}

export function issueBlock(issue: Issue): string {
  const linked = (issue.linkedIssues ?? []).map((linkedIssue) => `\n\n${linkedIssueBlock(linkedIssue)}`).join("");
  return `<issue>
# ${issue.title}

${issue.body}
</issue>${linked}`;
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

export const standardsByFolder = `the coding standards for the folder you change (${allPlatforms
  .map((platform) => `${platformRules[platform].standards} for \`${folder(platform)}\``)
  .join(", ")})`;

const sandboxBuilds =
  `- This Sandbox is a macOS VM with Xcode and the Android SDK. Build and test your work before you finish: for \`ios/\`, run \`xcodebuild\` on the ${iosSimulator} simulator; for \`android/\`, run \`${gradleCommand}\` from \`android/\`. The loop's Test run follows your run and decides: it covers each of the two folders your branch changes, with any failures returned to you.`;

export const sandboxLimits = `${sandboxBuilds}
- The Host pushes, opens the PR and updates the issue: this Sandbox has no GitHub access.`;

export const revisionSandboxLimits = `${sandboxBuilds}
- The Host pushes, posts your replies on the PR and resolves the \`fixed\` threads once the branch is green: this Sandbox has no GitHub access.`;

export const doneTail = `all committed, and \`git status\` is clean. Then reply with ${completionSignal}.`;
