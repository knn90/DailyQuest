import { execFileSync } from "node:child_process";
import { agentRef } from "../shared/git.js";
import { fail, required } from "../shared/run.js";
import { isProtected } from "./protected-paths.js";

const git = (...args: string[]) => execFileSync("git", args, { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] }).trim();
const base = required("BASE_SHA");

try {
  git("-c", "transfer.fsckObjects=true", "fetch", "--quiet", "--no-tags", required("AGENT_BUNDLE"), `HEAD:${agentRef}`);
} catch {
  fail("agent's commits aren't a readable git bundle");
}

const changed = git("diff", "--name-only", "--no-renames", base, agentRef).split("\n").filter(Boolean);
const protectedFiles = changed.filter(isProtected);
if (protectedFiles.length) fail(`agent changed protected paths, which the Factory never pushes: ${protectedFiles.join(", ")}`);
if (git("rev-list", "--count", `${base}..${agentRef}`) === "0") fail("agent finished with no commits on the branch");
