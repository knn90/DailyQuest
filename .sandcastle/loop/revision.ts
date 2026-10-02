import type {
  AfkLoopOptions,
  HostTestRunner,
  NumberedComment,
  Outcome,
  RevisionHandoffOutcome,
  RevisionPullRequest,
  RevisionSession,
  Tracker,
} from "./afk-loop.js";
import {
  attemptBudget,
  dirtyFeedback,
  fenced,
  isGuarded,
  loopMarker,
  readyForAgent,
  readyForHuman,
  revisionSummaryMarker,
  unchangedHeadFeedback,
} from "./loop-rules.js";

type Verdict = "fixed" | "declined" | "question";

interface Reply {
  readonly comment: NumberedComment;
  readonly verdict: Verdict;
  readonly text: string;
}

type Pass =
  | { readonly kind: "answered"; readonly replies: Reply[]; readonly log: string; readonly head?: string }
  | { readonly kind: "git-changed" }
  | { readonly kind: "handoff"; readonly reason: "diff-guard"; readonly files: string[] }
  | { readonly kind: "handoff"; readonly reason: "attempt-budget"; readonly log: string; readonly rawLog?: string };

export const fixedWithoutCommitFeedback = "Your replies mark a comment `fixed`, but your last run made no commit. Commit the fix, or change the verdict.";

export async function revise(pullRequest: RevisionPullRequest, loop: AfkLoopOptions): Promise<Outcome> {
  const { tracker } = loop;
  const { number, branch } = pullRequest;
  const issue = pullRequest.issue.number;
  const handBack = async (body: string) => {
    await tracker.comment(number, `${loopMarker}\n${body}`);
    await tracker.relabel(number, { remove: readyForAgent, add: readyForHuman });
  };

  const comments = (await tracker.reviewComments(number)).map((comment, index) => ({ ...comment, id: `C${index + 1}` }));
  if (comments.length === 0) {
    await handBack("Revision: no feedback found. Comment on the PR, then relabel it `ready-for-agent`.");
    return { issue, kind: "no-feedback", pullRequest: number };
  }

  const start = await loop.agents.startRevision(pullRequest, comments);
  if (start.kind === "hand-work") {
    await handBack(`Revision skipped: the local \`${branch}\` has work that isn't pushed. Push or remove it, then relabel the PR \`ready-for-agent\`.`);
    return { issue, kind: "local-branch", branch };
  }
  if (start.kind === "merge-conflict") {
    return handOff({ issue, kind: "revision-handoff", pullRequest: number, reason: "merge-conflict", files: start.files }, handBack);
  }

  const pass = await runPass(branch, comments, start.session, loop);
  if (pass.kind === "git-changed") return { issue, kind: "git-changed" };
  if (pass.kind === "handoff") {
    const { kind, ...handoff } = pass;
    return handOff({ issue, kind: "revision-handoff", pullRequest: number, ...handoff }, handBack);
  }

  await answer(pass.replies, tracker);
  await tracker.comment(number, summaryComment(pullRequest, pass));
  await tracker.relabel(number, { remove: readyForAgent, add: readyForHuman });
  return { issue, kind: "revised", pullRequest: number, pushed: !!pass.head, log: pass.log };
}

async function runPass(branch: string, comments: NumberedComment[], session: RevisionSession, { hostTests, tracker }: AfkLoopOptions): Promise<Pass> {
  let pass: Pass | undefined;
  let pushed = false;
  try {
    pass = await spendAttempts(branch, comments, session, hostTests);
    if (pass.kind === "answered" && pass.head) await tracker.pushBranch(branch);
    pushed = true;
    return pass;
  } finally {
    try {
      if (pass?.kind === "git-changed") await session.abandon();
      else if (pass?.kind === "answered" && pushed) await session.close();
      else await session.discard();
    } finally {
      await hostTests.release(branch);
    }
  }
}

async function spendAttempts(branch: string, comments: NumberedComment[], session: RevisionSession, hostTests: HostTestRunner): Promise<Pass> {
  const start = await session.inspect();
  let lastFailure: { head: string; log: string } | undefined;
  let feedback: string | undefined;
  let failures = 0;
  const fail = (nextFeedback: string) => {
    feedback = nextFeedback;
    failures += 1;
  };
  while (failures < attemptBudget) {
    const snapshot = await session.gitSnapshot();
    const run = await session.revise(feedback);
    if ((await session.gitSnapshot()) !== snapshot) return { kind: "git-changed" };

    const worktree = await session.inspect();
    if (worktree.dirty) {
      fail(dirtyFeedback);
      continue;
    }
    const guarded = worktree.changedFiles.filter(isGuarded);
    if (guarded.length > 0) return { kind: "handoff", reason: "diff-guard", files: guarded };

    const { replies, unanswered } = readReplies(run.output, comments);
    if (unanswered.length > 0) {
      fail(unansweredFeedback(unanswered));
      continue;
    }
    if (worktree.head === start.head && replies.some((reply) => reply.verdict === "fixed")) {
      fail(fixedWithoutCommitFeedback);
      continue;
    }
    if (worktree.commitsAhead === 0) return { kind: "answered", replies, log: run.log };
    if (worktree.head === lastFailure?.head) {
      fail(`${unchangedHeadFeedback}\n\n${lastFailure.log}`);
      continue;
    }

    const testRun = await hostTests.run(session.worktreePath, branch);
    if (testRun.passed) return { kind: "answered", replies, log: run.log, head: worktree.head };
    lastFailure = { head: worktree.head, log: testRun.log };
    fail(testRun.log);
  }
  return { kind: "handoff", reason: "attempt-budget", log: feedback ?? "", ...(lastFailure ? { rawLog: hostTests.rawLogPath(branch) } : {}) };
}

function readReplies(output: string, comments: NumberedComment[]): { replies: Reply[]; unanswered: string[] } {
  const block = [...output.matchAll(/<replies>([\s\S]*?)<\/replies>/g)].at(-1)?.[1] ?? "";
  const lines = [...block.matchAll(/^\s*(C\d+)\s*\|\s*`?(fixed|declined|question)`?\s*\|\s*(\S.*?)\s*$/gm)];
  const answers = new Map(lines.map(([, id, verdict, text]) => [id, { verdict: verdict as Verdict, text: text! }]));
  const replies = comments.flatMap((comment) => {
    const answer = answers.get(comment.id);
    return answer ? [{ comment, ...answer }] : [];
  });
  return { replies, unanswered: comments.filter((comment) => !answers.has(comment.id)).map((comment) => comment.id) };
}

function unansweredFeedback(ids: string[]): string {
  return `Your reply has no readable verdict for ${ids.join(", ")}. End it with a <replies> block holding one \`<id> | fixed, declined or question | <one-line reply>\` line per comment.`;
}

async function answer(replies: Reply[], tracker: Tracker) {
  for (const { comment, verdict, text } of replies) {
    if (!comment.thread) continue;
    await tracker.replyInThread(comment.thread, `${loopMarker}\n**${verdict}**: ${text}`);
    if (verdict === "fixed") await tracker.resolveThread(comment.thread);
  }
}

function summaryComment(pullRequest: RevisionPullRequest, pass: Pass & { kind: "answered" }): string {
  const count = (verdict: Verdict) => pass.replies.filter((reply) => reply.verdict === verdict).length;
  const unthreaded = pass.replies
    .filter((reply) => !reply.comment.thread)
    .map(({ comment, verdict, text }) => `- "${excerpt(comment.body)}" → **${verdict}**: ${text}`);
  return [
    revisionSummaryMarker,
    `Revision ${pullRequest.revision}: ${count("fixed")} fixed, ${count("declined")} declined, ${count("question")} question.`,
    pass.head
      ? `Pushed \`${pass.head}\` after a green Host test run. Fixed threads are resolved; the others stay open with a reply.`
      : "Nothing to push. Every thread stays open with a reply.",
    ...(unthreaded.length > 0 ? [unthreaded.join("\n")] : []),
    `Implementer log on the host: \`${pass.log}\``,
  ].join("\n\n");
}

function excerpt(body: string): string {
  const firstLine = body.split("\n")[0] ?? "";
  return firstLine.length > 80 ? `${firstLine.slice(0, 80)}…` : firstLine;
}

async function handOff(handoff: RevisionHandoffOutcome, handBack: (body: string) => Promise<void>): Promise<RevisionHandoffOutcome> {
  const { why, details } = describeRevisionHandoff(handoff);
  await handBack(
    [
      `Revision handed off to a human: ${why}.`,
      details,
      "Nothing was pushed and no comment was answered. To retry, relabel the PR `ready-for-agent`.",
    ].join("\n\n"),
  );
  return handoff;
}

export function describeRevisionHandoff(handoff: RevisionHandoffOutcome): { why: string; details: string } {
  switch (handoff.reason) {
    case "merge-conflict":
      return { why: "merging `main` into the branch conflicts", details: `Conflicting files:\n\n${fenced(handoff.files.join("\n"))}` };
    case "diff-guard":
      return {
        why: "the branch touches files the Diff guard protects, so the host won't test it",
        details: `Guarded files:\n\n${fenced(handoff.files.join("\n"))}`,
      };
    case "attempt-budget": {
      const rawLog = handoff.rawLog ? ` (Host test run output filtered; raw log on the host: \`${handoff.rawLog}\`)` : "";
      return {
        why: `the Attempt budget (${attemptBudget}) ran out without a green Host test run`,
        details: `Feedback from the last Attempt${rawLog}:\n\n${fenced(handoff.log)}`,
      };
    }
  }
}
