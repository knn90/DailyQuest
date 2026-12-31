import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { gh, ghUnlessMissing, statusMarker } from "../shared/gh.js";
import { failureReasonFile, outputDir, required } from "../shared/run.js";

const number = required("ISSUE_NUMBER");
const results = required("RESULTS").split(" ");

const maxReason = 500;
const quoted = (text: string) => {
  const flat = text.replaceAll("`", "'").replace(/\s+/g, " ");
  return `\`${flat.length > maxReason ? `${flat.slice(0, maxReason)}…` : flat}\``;
};

const reason = () => {
  const jobs = existsSync(outputDir()) ? readdirSync(outputDir()) : [];
  const written = jobs
    .map((job) => join(outputDir(), job, failureReasonFile))
    .filter(existsSync)
    .map((file) => readFileSync(file, "utf8").trim());
  if (written.length) return quoted(written.join("; "));
  return results.includes("cancelled") ? "Cancelled" : "no reason recorded; see the run log";
};

if (results.every((result) => result === "success")) {
  gh(["issue", "edit", number, "--remove-label", "agent:in-progress"]);
} else {
  gh(["issue", "edit", number, "--remove-label", "agent:in-progress,agent:implement", "--add-label", "agent:blocked"]);
  const body = [`Build failed: ${reason()}`, "", `Run: ${required("RUN_URL")}`, "", "Re-add `agent:implement` to retry.", "", statusMarker].join("\n");
  gh(["issue", "comment", number, "--body", body]);
}

ghUnlessMissing(["api", "--method", "DELETE", `repos/{owner}/{repo}/issues/${number}/lock`]);
