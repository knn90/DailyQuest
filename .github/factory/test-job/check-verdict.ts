import { failedJobs } from "./verdict.js";

const failed = failedJobs(JSON.parse(process.env.NEEDS ?? "{}"));
if (failed.length > 0) {
  console.log(`::error::Failed: ${failed.join(", ")}`);
  process.exit(1);
}
console.log("All needed jobs passed");
