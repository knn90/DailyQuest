import { execFileSync } from "node:child_process";
import { fail, required } from "../shared/run.js";

const git = (...args: string[]) => execFileSync("git", args, { encoding: "utf8" }).trim();
const base = required("BASE_SHA");

const workflowFiles = git("diff", "--name-only", "--no-renames", `${base}...HEAD`).split("\n").filter((file) => file.startsWith(".github/"));
if (workflowFiles.length) fail(`agent changed .github/, which the Factory never pushes: ${workflowFiles.join(", ")}`);
if (git("rev-list", "--count", `${base}..HEAD`) === "0") fail("agent finished with no commits on the branch");
if (git("status", "--porcelain")) fail("agent left uncommitted changes, which the PR would miss");
