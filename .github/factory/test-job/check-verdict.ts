import { jobsOfRun } from "../shared/jobs.js";
import { failedJobs, whyFailed } from "./verdict.js";

const failed = failedJobs(JSON.parse(process.env.NEEDS ?? "{}"));
if (failed.length > 0) {
  const reasons = whyFailed(failed, jobsOfRun(process.env.GITHUB_RUN_ID ?? "", process.env.GITHUB_RUN_ATTEMPT ?? ""));
  for (const line of reasons) console.log(`::error::${line}`);
  process.exit(1);
}
console.log("All needed jobs passed");
