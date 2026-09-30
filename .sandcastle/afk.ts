import { parseArgs } from "node:util";
import { defaultCap, runAfkLoop, type HostTestRunner } from "./loop/afk-loop.js";
import { githubTracker } from "./loop/github-tracker.js";
import { check, checkDocker, loadHostEnv } from "./loop/host.js";
import { sandcastleAgents } from "./loop/sandcastle-agents.js";

const { values } = parseArgs({ options: { cap: { type: "string", default: String(defaultCap) } } });
const cap = Number(values.cap);
check(Number.isInteger(cap) && cap > 0, "--cap must be a positive integer");

loadHostEnv();
checkDocker();

const passThroughHostTests: HostTestRunner = { run: async () => ({ passed: true, log: "" }) };

const outcomes = await runAfkLoop({ tracker: githubTracker, agents: sandcastleAgents, hostTests: passThroughHostTests, cap });
if (outcomes.length === 0) console.log("No Eligible issue");
for (const outcome of outcomes) console.log(`#${outcome.issue}: ${outcome.kind}`);
