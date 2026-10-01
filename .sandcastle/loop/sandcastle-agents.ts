import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { relative } from "node:path";
import { claudeCode, createSandbox } from "@ai-hero/sandcastle";
import { docker } from "@ai-hero/sandcastle/sandboxes/docker";
import { issueBranchPrefix, type Agents } from "./afk-loop.js";
import { gitControlFingerprint } from "./git-control.js";
import { branchFileName, configDir, hostGit, hostGitWithGitHub, imageName, lines, model, repoRoot, repoUrl } from "./host.js";
import { implementerPrompt } from "./implementer-prompt.js";
import { completionSignal } from "./prompt-parts.js";
import { reviewerPrompt } from "./reviewer-prompt.js";

const worktreesDir = `${configDir}worktrees/`;
const runsDir = `${configDir}runs/`;
const codingStandards = "docs/agents/coding-standards.md";
export const gitChangedFlag = `${configDir}git-changed`;

function runMarker(branch: string): string {
  return `${runsDir}${branchFileName(branch)}`;
}

function clearRunMarker(branch: string) {
  rmSync(runMarker(branch), { force: true });
}

function containerMounting(path: string): string {
  const ids = lines(execFileSync("docker", ["ps", "-q", "--filter", `ancestor=${imageName}`], { encoding: "utf8" }));
  const mounts = (id: string) => lines(execFileSync("docker", ["inspect", "-f", "{{range .Mounts}}{{println .Source}}{{end}}", id], { encoding: "utf8" }));
  const matches = ids.filter((id) => mounts(id).includes(path));
  if (matches.length !== 1) throw new Error(`expected one container mounting ${path}, found ${matches.length}`);
  return matches[0]!;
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
    clearRunMarker(branch);
  },

  async start(issue, branch) {
    hostGitWithGitHub("fetch", repoUrl, "+refs/heads/main:refs/remotes/origin/main");
    mkdirSync(runsDir, { recursive: true });
    const base = hostGit("rev-parse", "refs/remotes/origin/main").trim();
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
    const containerId = containerMounting(sandbox.worktreePath);
    const container = (...args: string[]) => execFileSync("docker", [...args, containerId], { stdio: "ignore" });
    const worktree = (...args: string[]) => hostGit("-C", sandbox.worktreePath, ...args).trim();
    const startFingerprint = gitControlFingerprint(sandbox.worktreePath);
    const flagGitChanged = () => {
      clearRunMarker(branch);
      writeFileSync(gitChangedFlag, `${branch}\n`);
      return `.git changed during the run: container removed, worktree left at ${sandbox.worktreePath}. Check .git/config and .git/hooks, then delete ${gitChangedFlag} and the ${branch} branch.`;
    };
    const agentRuns = { implementer: 0, reviewer: 0 };
    let paused = false;
    const runAgent = async (role: keyof typeof agentRuns, prompt: string) => {
      agentRuns[role] += 1;
      const logPath = `${configDir}logs/issue-${issue.number}-${role}-${agentRuns[role]}.log`;
      console.log(`${role === "reviewer" ? "Reviewer" : "Implementer"} on #${issue.number}, run ${agentRuns[role]}, log: ${logPath}`);
      if (paused) container("unpause");
      await sandbox.run({
        agent: claudeCode(model),
        name: `${role}-${issue.number}`,
        logging: { type: "file", path: logPath },
        prompt,
        completionSignal,
      });
      container("pause");
      paused = true;
      return relative(repoRoot, logPath);
    };

    return {
      worktreePath: sandbox.worktreePath,
      async gitSnapshot() {
        return gitControlFingerprint(sandbox.worktreePath);
      },
      async implement(feedback) {
        await runAgent("implementer", implementerPrompt(issue, branch, feedback));
      },
      async review(feedback) {
        const standards = hostGit("show", `${base}:${codingStandards}`);
        return runAgent("reviewer", reviewerPrompt({ issue, branch, base, standards, feedback }));
      },
      async inspect() {
        worktree("clean", "-ffdX");
        const diff = worktree("diff", "--name-only", "--no-renames", "--no-ext-diff", "--no-textconv", "-z", base, "HEAD");
        return {
          dirty: worktree("status", "--porcelain", "--untracked-files=all") !== "",
          changedFiles: diff.split("\0").filter(Boolean),
          head: worktree("rev-parse", "HEAD"),
          commitsAhead: Number(worktree("rev-list", "--count", `${base}..HEAD`)),
        };
      },
      async close() {
        container("rm", "--force");
        if (gitControlFingerprint(sandbox.worktreePath) !== startFingerprint) throw new Error(flagGitChanged());
        await sandbox.close();
        clearRunMarker(branch);
        const noCommits = hostGit("rev-list", "--count", `${base}..refs/heads/${branch}`).trim() === "0";
        if (noCommits && !worktreePath(branch)) hostGit("branch", "-D", branch);
      },
      async abandon() {
        container("rm", "--force");
        console.error(flagGitChanged());
      },
    };
  },
};
