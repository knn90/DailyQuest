import { existsSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { claudeCode, createSandbox } from "@ai-hero/sandcastle";
import { docker } from "@ai-hero/sandcastle/sandboxes/docker";
import { issueBranchPrefix, type Agents } from "./afk-loop.js";
import { configDir, hostGit, hostGitWithGitHub, imageName, lines, model, repoRoot, repoUrl } from "./host.js";
import { completionSignal, implementerPrompt } from "./implementer-prompt.js";

const worktreesDir = `${configDir}worktrees/`;
const runsDir = `${configDir}runs/`;

function runMarker(branch: string): string {
  return `${runsDir}${branch.replaceAll("/", "-")}`;
}

function worktreePath(branch: string): string | undefined {
  const entries = hostGit("worktree", "list", "--porcelain").split("\n\n").map(lines);
  const entry = entries.find((entry) => entry.includes(`branch refs/heads/${branch}`));
  return entry?.find((line) => line.startsWith("worktree "))?.slice("worktree ".length);
}

function isLeftover(branch: string): boolean {
  const path = worktreePath(branch);
  return existsSync(runMarker(branch)) && (!path || path.startsWith(worktreesDir));
}

export const sandcastleAgents: Agents = {
  async localBranches(issueNumber) {
    hostGit("worktree", "prune");
    const branches = lines(hostGit("branch", "--list", `${issueBranchPrefix(issueNumber)}*`, "--format=%(refname:short)"));
    return branches.map((name) => ({ name, leftover: isLeftover(name) }));
  },

  async discardLeftover(branch) {
    const path = worktreePath(branch);
    if (path) hostGit("worktree", "remove", "--force", path);
    hostGit("branch", "-D", branch);
    rmSync(runMarker(branch), { force: true });
  },

  async start(issue, branch) {
    hostGitWithGitHub("fetch", repoUrl, "+refs/heads/main:refs/remotes/origin/main");
    mkdirSync(runsDir, { recursive: true });
    writeFileSync(runMarker(branch), `#${issue.number}\n`);
    const sandbox = await createSandbox({
      branch,
      baseBranch: "origin/main",
      cwd: repoRoot,
      sandbox: docker({ imageName }),
    });

    const githubEnv = await sandbox.exec("printenv GH_TOKEN GITHUB_TOKEN");
    if (githubEnv.stdout.trim() !== "") {
      await sandbox.close();
      throw new Error("container env has a GitHub token");
    }

    return {
      worktreePath: sandbox.worktreePath,
      async implement() {
        const logPath = `${configDir}logs/issue-${issue.number}-implementer.log`;
        console.log(`Implementer on #${issue.number}, log: ${logPath}`);
        const result = await sandbox.run({
          agent: claudeCode(model),
          name: `implementer-${issue.number}`,
          logging: { type: "file", path: logPath },
          prompt: implementerPrompt(issue, branch),
          completionSignal,
        });
        const status = await sandbox.exec("git status --porcelain");
        return { commits: result.commits.length, dirty: status.exitCode !== 0 || status.stdout.trim() !== "" };
      },
      async close() {
        await sandbox.close();
      },
    };
  },
};
