import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { relative } from "node:path";
import { claudeCode, createSandbox } from "@ai-hero/sandcastle";
import { docker } from "@ai-hero/sandcastle/sandboxes/docker";
import { issueBranchPrefix, type Agents, type Session, type WorktreeState } from "./afk-loop.js";
import { gitControlFingerprint } from "./git-control.js";
import { branchFileName, configDir, hostGit, hostGitWithGitHub, imageName, lines, model, repoRoot, repoUrl } from "./host.js";
import { implementerPrompt } from "./implementer-prompt.js";
import { completionSignal } from "./prompt-parts.js";
import { reviewerPrompt } from "./reviewer-prompt.js";
import { revisionPrompt } from "./revision-prompt.js";

const worktreesDir = `${configDir}worktrees/`;
const runsDir = `${configDir}runs/`;
const logsDir = `${configDir}logs/`;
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

function succeeds(...args: string[]): boolean {
  try {
    hostGit(...args);
    return true;
  } catch {
    return false;
  }
}

function fetchFromGitHub(...branches: string[]) {
  hostGitWithGitHub("fetch", repoUrl, ...branches.map((branch) => `+refs/heads/${branch}:refs/remotes/origin/${branch}`));
}

function commitAt(ref: string): string {
  return hostGit("rev-parse", ref).trim();
}

function mergeMain(issueNumber: number, branch: string, main: string): { conflicts: string[] } {
  const head = commitAt(`refs/heads/${branch}`);
  if (succeeds("merge-base", "--is-ancestor", main, head)) return { conflicts: [] };
  let tree: string;
  try {
    tree = hostGit("merge-tree", "--write-tree", "--name-only", "--no-messages", head, main).trim();
  } catch (error) {
    const { status, stdout } = error as { status?: number; stdout?: string };
    if (status !== 1 || !stdout) throw error;
    return { conflicts: lines(stdout).slice(1) };
  }
  const merge = hostGit("commit-tree", tree, "-p", head, "-p", main, "-m", `[#${issueNumber}] - Merge main into ${branch}`).trim();
  hostGit("update-ref", `refs/heads/${branch}`, merge, head);
  return { conflicts: [] };
}

interface AgentContainer extends Omit<Session, "inspect"> {
  runAgent(name: string, logName: string, prompt: string): Promise<{ output: string; log: string }>;
  inspect(base: string, pushed: string): WorktreeState;
  remove(): Promise<void>;
}

async function openSandbox(issueNumber: number, branch: string): Promise<AgentContainer> {
  mkdirSync(runsDir, { recursive: true });
  writeFileSync(runMarker(branch), `#${issueNumber}\n`);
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
  const close = async () => {
    container("rm", "--force");
    if (gitControlFingerprint(sandbox.worktreePath) !== startFingerprint) throw new Error(flagGitChanged());
    await sandbox.close();
    clearRunMarker(branch);
  };
  let paused = false;

  return {
    worktreePath: sandbox.worktreePath,
    async runAgent(name, logName, prompt) {
      const logPath = `${logsDir}${logName}.log`;
      console.log(`${name} on #${issueNumber}, log: ${logPath}`);
      if (paused) container("unpause");
      const run = await sandbox.run({
        agent: claudeCode(model),
        name: `${name.toLowerCase()}-${issueNumber}`,
        logging: { type: "file", path: logPath },
        prompt,
        completionSignal,
      });
      container("pause");
      paused = true;
      return { output: run.stdout, log: relative(repoRoot, logPath) };
    },
    async gitSnapshot() {
      return gitControlFingerprint(sandbox.worktreePath);
    },
    inspect(base, pushed) {
      worktree("clean", "-ffdX");
      const diff = worktree("diff", "--name-only", "--no-renames", "--no-ext-diff", "--no-textconv", "-z", base, "HEAD");
      return {
        dirty: worktree("status", "--porcelain", "--untracked-files=all") !== "",
        changedFiles: diff.split("\0").filter(Boolean),
        head: worktree("rev-parse", "HEAD"),
        commitsAhead: Number(worktree("rev-list", "--count", `${pushed}..HEAD`)),
      };
    },
    close,
    async remove() {
      await close();
      const path = worktreePath(branch);
      if (path) hostGit("worktree", "remove", "--force", path);
    },
    async abandon() {
      container("rm", "--force");
      console.error(flagGitChanged());
    },
  };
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
    fetchFromGitHub("main");
    const base = commitAt("refs/remotes/origin/main");
    const sandbox = await openSandbox(issue.number, branch);
    const agentRuns = { Implementer: 0, Reviewer: 0 };
    const runAgent = async (role: keyof typeof agentRuns, prompt: string) => {
      agentRuns[role] += 1;
      const run = await sandbox.runAgent(role, `issue-${issue.number}-${role.toLowerCase()}-${agentRuns[role]}`, prompt);
      return run.log;
    };

    return {
      worktreePath: sandbox.worktreePath,
      gitSnapshot: sandbox.gitSnapshot,
      abandon: sandbox.abandon,
      async implement(feedback) {
        await runAgent("Implementer", implementerPrompt(issue, branch, feedback));
      },
      async review(feedback) {
        const standards = hostGit("show", `${base}:${codingStandards}`);
        return runAgent("Reviewer", reviewerPrompt({ issue, branch, base, standards, feedback }));
      },
      async inspect() {
        return sandbox.inspect(base, base);
      },
      async close() {
        await sandbox.close();
        const noCommits = hostGit("rev-list", "--count", `${base}..refs/heads/${branch}`).trim() === "0";
        if (noCommits && !worktreePath(branch)) hostGit("branch", "-D", branch);
      },
    };
  },

  async startRevision(pullRequest, comments) {
    const { branch, issue } = pullRequest;
    hostGit("worktree", "prune");
    fetchFromGitHub("main", branch);
    const base = commitAt("refs/remotes/origin/main");
    const pushed = commitAt(`refs/remotes/origin/${branch}`);
    const local = `refs/heads/${branch}`;
    const path = worktreePath(branch);

    if (succeeds("rev-parse", "--verify", "--quiet", local) && !isLeftover(branch)) {
      const unpushed = hostGit("rev-list", "--count", `${pushed}..${local}`).trim() !== "0";
      if (unpushed || (path && !path.startsWith(worktreesDir))) return { kind: "hand-work" };
    }
    if (path) hostGit("worktree", "remove", "--force", path);
    hostGit("update-ref", local, pushed);
    clearRunMarker(branch);

    const { conflicts } = mergeMain(issue.number, branch, base);
    if (conflicts.length > 0) return { kind: "merge-conflict", files: conflicts };

    const sandbox = await openSandbox(issue.number, branch);
    const logName = (run: number) => `issue-${issue.number}-revision-${pullRequest.revision}-implementer-${run}`;
    let runs = 0;
    while (existsSync(`${logsDir}${logName(runs + 1)}.log`)) runs += 1;
    return {
      kind: "session",
      session: {
        worktreePath: sandbox.worktreePath,
        gitSnapshot: sandbox.gitSnapshot,
        abandon: sandbox.abandon,
        close: sandbox.close,
        async revise(feedback) {
          runs += 1;
          const prompt = revisionPrompt({ issue, pullRequest: pullRequest.number, branch, base, comments, feedback });
          return sandbox.runAgent("Implementer", logName(runs), prompt);
        },
        async inspect() {
          return sandbox.inspect(base, pushed);
        },
        async discard() {
          await sandbox.remove();
          hostGit("update-ref", local, pushed);
        },
      },
    };
  },
};
