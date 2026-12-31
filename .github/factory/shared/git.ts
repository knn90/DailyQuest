import { execFileSync } from "node:child_process";

export const agentRef = "refs/factory/agent";

export const git = (...args: string[]) => execFileSync("git", args, { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] }).trim();

export const changedFiles = (...range: string[]) => git("diff", "--name-only", "-z", "--no-renames", ...range).split("\0").filter(Boolean);

export const commitCount = (from: string, to: string) => Number(git("rev-list", "--count", `${from}..${to}`));

export const noCommits = "agent finished with no commits on the branch";
