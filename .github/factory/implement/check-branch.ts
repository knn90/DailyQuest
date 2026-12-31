import { agentRef, changedFiles, commitCount, git, noCommits } from "../shared/git.js";
import { fail, required } from "../shared/run.js";
import { isProtected } from "./protected-paths.js";

const base = required("BASE_SHA");

try {
  git("-c", "transfer.fsckObjects=true", "fetch", "--quiet", "--no-tags", required("AGENT_BUNDLE"), `HEAD:${agentRef}`);
} catch {
  fail("agent's commits aren't a readable git bundle");
}

const protectedFiles = changedFiles(base, agentRef).filter(isProtected);
if (protectedFiles.length) fail(`agent changed protected paths, which the Factory never pushes: ${protectedFiles.join(", ")}`);
if (commitCount(base, agentRef) === 0) fail(noCommits);
