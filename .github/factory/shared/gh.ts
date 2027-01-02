import { execFileSync } from "node:child_process";

export const statusMarker = "<!-- factory:status -->";

export const gh = (args: string[]): string =>
  execFileSync("gh", args, { encoding: "utf8", maxBuffer: 64 * 1024 * 1024, stdio: ["ignore", "pipe", "pipe"] });

export const ghUnlessMissing = (args: string[]): string | undefined => {
  try {
    return gh(args);
  } catch (error) {
    if (/HTTP 404/.test(String((error as { stderr?: unknown }).stderr))) return undefined;
    throw error;
  }
};

export const addLabel = (issueOrPullRequest: string, label: string): string =>
  gh(["api", "--method", "POST", `repos/{owner}/{repo}/issues/${issueOrPullRequest}/labels`, "-f", `labels[]=${label}`]);
