import { existsSync } from "node:fs";
import { parseArgs } from "node:util";
import { defaultCap, describeHandoff, runAfkLoop, type Outcome } from "./loop/afk-loop.js";
import { githubTracker } from "./loop/github-tracker.js";
import { check, checkTart, deleteLeftoverVms, loadHostEnv } from "./loop/host.js";
import { describeRevisionHandoff } from "./loop/revision.js";
import { gitChangedFlag, sandcastleAgents } from "./loop/sandcastle-agents.js";
import { xcodeTestRun } from "./loop/xcode-test-run.js";

const { values } = parseArgs({ options: { cap: { type: "string", default: String(defaultCap) } } });
const cap = Number(values.cap);
check(Number.isInteger(cap) && cap > 0, "--cap must be a positive integer");

check(!existsSync(gitChangedFlag), `.git changed in an earlier run: check .git/config and .git/hooks, then delete ${gitChangedFlag}`);
loadHostEnv();
checkTart();
deleteLeftoverVms();

function report(outcome: Outcome): string {
  switch (outcome.kind) {
    case "handoff":
      return `handoff (${outcome.pullRequest ?? "no PR"}): ${describeHandoff(outcome).why}`;
    case "revised":
      return `PR #${outcome.pullRequest} revised, ${outcome.pushed ? "pushed" : "nothing to push"}`;
    case "no-review-comments":
      return `PR #${outcome.pullRequest}: no open review comments found`;
    case "revision-handoff":
      return `PR #${outcome.pullRequest} Revision handoff: ${describeRevisionHandoff(outcome).why}`;
    case "git-changed":
      return ".git changed, loop aborted";
    case "error":
      return `error: ${outcome.message}`;
    default:
      return outcome.kind;
  }
}

const outcomes = await runAfkLoop({ tracker: githubTracker, agents: sandcastleAgents, testRunner: xcodeTestRun, cap });
if (outcomes.length === 0) console.log("No Revision PR or Eligible issue");
for (const outcome of outcomes) console.log(`#${outcome.issue}: ${report(outcome)}`);
