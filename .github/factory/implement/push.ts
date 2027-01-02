import { git, agentRef } from "../shared/git.js";
import { fail, required } from "../shared/run.js";

const number = required("ISSUE_NUMBER");
const branch = required("BRANCH");
const lease = process.env.LEASE ?? "";
const ref = `refs/heads/${branch}`;

if (!new RegExp(`^agent/issue-${number}-[a-z0-9]+(-[a-z0-9]+)*$`).test(branch)) fail(`${branch} is not this issue's agent branch`);

const pushRef = (expected: string, source: string) =>
  git(
    "-c", "core.hooksPath=/dev/null", "-c", "credential.helper=", "-c", "credential.helper=!gh auth git-credential",
    "push", `--force-with-lease=${ref}:${expected}`, `https://github.com/${required("GH_REPO")}.git`, `${source}:${ref}`,
  );
const deleteBranchStillAt = (sha: string) => pushRef(sha, "");
const createBranch = () => pushRef("", agentRef);

const stderrOf = (error: unknown) => String((error as { stderr?: string }).stderr ?? error).trim();
const isStale = (error: unknown) => stderrOf(error).includes("(stale info)");

const refused = (error: unknown, note = ""): never => {
  if (isStale(error)) return fail(`${branch} changed since the run started; not overwritten`);
  return fail(`GitHub refused to push ${branch}${note}:\n${stderrOf(error)}`);
};

const deletePrevious = (): boolean => {
  if (!lease) return false;
  try {
    deleteBranchStillAt(lease);
    return true;
  } catch (error) {
    return isStale(error) ? false : refused(error);
  }
};

const previousDeleted = deletePrevious();
try {
  createBranch();
} catch (error) {
  refused(error, previousDeleted ? "; its previous agent branch was deleted" : "");
}
if (lease && !previousDeleted) console.log(`${branch} left by an earlier run was already gone; pushed a fresh one`);
