import { execFileSync } from "node:child_process";
import { agentRef } from "../shared/git.js";
import { fail, required } from "../shared/run.js";

const number = required("ISSUE_NUMBER");
const branch = required("BRANCH");
const url = process.env.PUSH_URL || `https://github.com/${required("GH_REPO")}.git`;

if (!new RegExp(`^agent/issue-${number}-[a-z0-9]+(-[a-z0-9]+)*$`).test(branch)) fail(`${branch} is not this issue's agent branch`);

const git = (...args: string[]) =>
  execFileSync("git", ["-c", "core.hooksPath=/dev/null", "-c", "credential.helper=", "-c", "credential.helper=!gh auth git-credential", ...args], { encoding: "utf8" }).trim();

const ref = `refs/heads/${branch}`;
const leased = git("ls-remote", url, ref).split(/\s/)[0] ?? "";
git("push", `--force-with-lease=${ref}:${leased}`, url, `${agentRef}:${ref}`);
