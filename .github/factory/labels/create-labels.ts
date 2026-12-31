import { gh } from "../shared/gh.js";

const labels = [
  ["agent:explore", "Factory: explore this issue, change no code", "1D76DB"],
  ["agent:implement", "Factory: build this issue and open a draft PR", "1D76DB"],
  ["agent:review", "Factory: review this PR and post the Verdict", "1D76DB"],
  ["agent:implement-spec", "Factory: build this spec's tickets in blocker order", "1D76DB"],
  ["agent:in-progress", "Factory: a run is working on it", "FBCA04"],
  ["agent:blocked", "Factory: refused or failed; reason in a comment", "B60205"],
  ["agent:queued", "Factory: starts when its last blocker closes", "C5DEF5"],
] as const;

for (const [name, description, color] of labels) gh(["label", "create", name, "--description", description, "--color", color, "--force"]);
