import { addLabel, gh, statusMarker } from "../shared/gh.js";
import { required } from "../shared/run.js";
import { type Action, maxTries, testRun } from "./test-run.js";

const run = testRun();
const pullRequest = required("PULL_REQUEST");

const comment = (text: string) =>
  gh(["pr", "comment", pullRequest, "--body", `${text} on ${run.head_sha.slice(0, 7)}: ${run.html_url}\n\n${statusMarker}`]);

const actions: Record<Exclude<Action, "none">, () => void> = {
  block: () => {
    addLabel(pullRequest, "agent:blocked");
    comment("Tests failed");
  },
  rerun: () => gh(["run", "rerun", String(run.id), "--failed"]),
  "give-up": () => comment(`No Mac available after ${maxTries} tries`),
};

const isKnown = (name: string): name is keyof typeof actions => Object.hasOwn(actions, name);

const action = required("ACTION");
if (!isKnown(action)) throw new Error(`unknown action ${action}`);
actions[action]();
