import { join } from "node:path";
import { changedFiles, commitCount, git, noCommits } from "../shared/git.js";
import { fail, outputDir, required } from "../shared/run.js";

const base = required("BASE_SHA");

const uncommitted = changedFiles("HEAD");
if (uncommitted.length) fail(`agent left uncommitted changes to tracked files, which the PR would miss: ${uncommitted.join(", ")}`);
if (commitCount(base, "HEAD") === 0) fail(noCommits);
git("bundle", "create", "--quiet", join(outputDir(), "agent.bundle"), `${base}..HEAD`);
