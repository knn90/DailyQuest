import { execFileSync } from "node:child_process";
import { join } from "node:path";
import { fail, outputDir, required } from "../shared/run.js";

const git = (...args: string[]) => execFileSync("git", args, { encoding: "utf8" }).trim();
const base = required("BASE_SHA");

const uncommitted = git("diff", "--name-only", "HEAD").split("\n").filter(Boolean);
if (uncommitted.length) fail(`agent left uncommitted changes to tracked files, which the PR would miss: ${uncommitted.join(", ")}`);
if (git("rev-list", "--count", `${base}..HEAD`) === "0") fail("agent finished with no commits on the branch");
git("bundle", "create", "--quiet", join(outputDir(), "agent.bundle"), `${base}..HEAD`);
