import { existsSync } from "node:fs";
import { join } from "node:path";
import { gh, statusMarker } from "../shared/gh.js";
import { failureReasonFile, outputDir, readText, required } from "../shared/run.js";

const number = required("ISSUE_NUMBER");
const status = required("JOB_STATUS");

const reason = () => {
  if (existsSync(join(outputDir(), failureReasonFile))) return readText(failureReasonFile).trim();
  return status === "cancelled" ? "Cancelled" : "no reason recorded; see the run log";
};

if (status === "success") {
  gh(["issue", "edit", number, "--remove-label", "agent:in-progress"]);
} else {
  gh(["issue", "edit", number, "--remove-label", "agent:in-progress,agent:implement", "--add-label", "agent:blocked"]);
  const body = [`Build failed: ${reason()}`, "", `Run: ${required("RUN_URL")}`, "", "Re-add `agent:implement` to retry.", "", statusMarker].join("\n");
  gh(["issue", "comment", number, "--body", body]);
}
