import { parseArgs } from "node:util";
import loop from "./loop.config.js";
import { defaultCap, describeHandoff, runAfkLoop, type Outcome } from "./loop/afk-loop.js";
import { githubTracker } from "./loop/github-tracker.js";
import { check, checkTart, deleteLeftoverVms, loadHostEnv } from "./loop/host.js";
import { checkRepoOnGitHub } from "./loop/preflight.js";
import { describeRevisionHandoff } from "./loop/revision.js";
import { sandcastleAgents } from "./loop/sandcastle-agents.js";
import { routedTestRun } from "./loop/test-run.js";

const { values } = parseArgs({
  options: { cap: { type: "string", default: String(defaultCap) }, "auto-merge": { type: "boolean", default: false } },
});
const cap = Number(values.cap);
check(Number.isInteger(cap) && cap > 0, "--cap must be a positive integer");

loadHostEnv();
checkTart(loop);
await checkRepoOnGitHub(loop);
deleteLeftoverVms(loop);

function report(outcome: Outcome): string {
  switch (outcome.kind) {
    case "merged":
      return `merged (${outcome.pullRequest})`;
    case "handoff":
      return `handoff (${outcome.pullRequest ?? "no PR"}): ${describeHandoff(outcome).why}`;
    case "revised":
      return `PR #${outcome.pullRequest} revised, ${outcome.pushed ? "pushed" : "nothing to push"}`;
    case "no-review-comments":
      return `PR #${outcome.pullRequest}: no open review comments found`;
    case "revision-handoff":
      return `PR #${outcome.pullRequest} Revision handoff: ${describeRevisionHandoff(outcome).why}`;
    case "error":
      return `error: ${outcome.message}`;
    default:
      return outcome.kind;
  }
}

const outcomes = await runAfkLoop({
  tracker: githubTracker(loop),
  agents: sandcastleAgents(loop),
  testRunner: routedTestRun,
  cap,
  autoMerge: values["auto-merge"],
  baseBranch: loop.baseBranch,
  platforms: loop.platforms,
});
if (outcomes.length === 0) console.log("No Revision PR or Eligible issue");
for (const outcome of outcomes) console.log(`#${outcome.issue}: ${report(outcome)}`);
