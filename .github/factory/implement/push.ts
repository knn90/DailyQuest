import { git, agentRef } from "../shared/git.js";
import { fail, required } from "../shared/run.js";

const number = required("ISSUE_NUMBER");
const branch = required("BRANCH");
const lease = process.env.LEASE ?? "";
const ref = `refs/heads/${branch}`;

if (!new RegExp(`^agent/issue-${number}-[a-z0-9]+(-[a-z0-9]+)*$`).test(branch)) fail(`${branch} is not this issue's agent branch`);

try {
  git(
    "-c", "core.hooksPath=/dev/null", "-c", "credential.helper=", "-c", "credential.helper=!gh auth git-credential",
    "push", `--force-with-lease=${ref}:${lease}`, `https://github.com/${required("GH_REPO")}.git`, `${agentRef}:${ref}`,
  );
} catch {
  fail(`${branch} changed since the run started; not overwritten`);
}
