import { existsSync } from "node:fs";
import { parseArgs } from "node:util";
import { defaultCap, runAfkLoop, type Outcome } from "./loop/afk-loop.js";
import { githubTracker } from "./loop/github-tracker.js";
import { check, checkDocker, loadHostEnv } from "./loop/host.js";
import { gitChangedFlag, sandcastleAgents } from "./loop/sandcastle-agents.js";
import { xcodeHostTests } from "./loop/xcode-host-tests.js";

const { values } = parseArgs({ options: { cap: { type: "string", default: String(defaultCap) } } });
const cap = Number(values.cap);
check(Number.isInteger(cap) && cap > 0, "--cap must be a positive integer");

check(!existsSync(gitChangedFlag), `.git changed in an earlier run: check .git/config and .git/hooks, then delete ${gitChangedFlag}`);
loadHostEnv();
checkDocker();

function report(outcome: Outcome): string {
  switch (outcome.kind) {
    case "handoff": {
      const reason = outcome.reason === "diff-guard" ? `Diff guard: ${outcome.files.join(", ")}` : "Attempt budget spent";
      return `handoff (${outcome.hasCommits ? "draft PR" : "no commits, no PR"}), ${reason}`;
    }
    case "git-changed":
      return ".git changed, loop aborted";
    case "error":
      return `error: ${outcome.message}`;
    default:
      return outcome.kind;
  }
}

const outcomes = await runAfkLoop({ tracker: githubTracker, agents: sandcastleAgents, hostTests: xcodeHostTests, cap });
if (outcomes.length === 0) console.log("No Eligible issue");
for (const outcome of outcomes) console.log(`#${outcome.issue}: ${report(outcome)}`);
