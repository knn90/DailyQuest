import { existsSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { relative } from "node:path";
import { claudeCode, createSandbox } from "@ai-hero/sandcastle";
import { issueBranchPrefix, type Agents, type Session, type WorktreeState } from "./afk-loop.js";
import { gitControlFingerprint } from "./git-control.js";
import { baseVm, branchFileName, check, configDir, hostGit, hostGitWithGitHub, issueVmPrefix, lines, model, repoRoot, repoUrl } from "./host.js";
import { implementerPrompt } from "./implementer-prompt.js";
import { completionSignal } from "./prompt-parts.js";
import { reviewerPrompt } from "./reviewer-prompt.js";
import { revisionPrompt } from "./revision-prompt.js";
import { copyFileOut, deleteVm, guestExec, guestRepo, quote, repoExec, tartSandbox } from "./tart.js";

const worktreesDir = `${configDir}worktrees/`;
const runsDir = `${configDir}runs/`;
const logsDir = `${configDir}logs/`;
const codingStandards = "docs/agents/coding-standards.md";
const sandcastleSyncBase = "refs/sandcastle/sync-base";
const guestBundle = "/tmp/sandbox-commits.bundle";
export const gitChangedFlag = `${configDir}git-changed`;

function runMarker(branch: string): string {
  return `${runsDir}${branchFileName(branch)}`;
}

function clearRunMarker(branch: string) {
  rmSync(runMarker(branch), { force: true });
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

interface AgentSandbox extends Omit<Session, "inspect"> {
  runAgent(name: string, logName: string, prompt: string): Promise<{ output: string; log: string }>;
  inspect(base: string, pushed: string): Promise<WorktreeState>;
  remove(): Promise<void>;
}

export async function openSandbox(vm: string, branch: string, label: string): Promise<AgentSandbox> {
  mkdirSync(runsDir, { recursive: true });
  writeFileSync(runMarker(branch), `${label}\n`);
  const sandbox = await createSandbox({
    branch,
    baseBranch: "origin/main",
    cwd: repoRoot,
    sandbox: tartSandbox({ baseVm, vm }),
  });

  const githubEnv = await sandbox.exec("printenv GH_TOKEN GITHUB_TOKEN");
  if (githubEnv.stdout.trim() !== "") {
    await sandbox.close();
    throw new Error("Sandbox env has a GitHub token");
  }
  const worktree = (...args: string[]) => hostGit("-C", sandbox.worktreePath, ...args).trim();
  const guestGit = async (args: string) => {
    const result = await guestExec(vm, `cd ${quote(guestRepo)} && git ${args}`);
    check(result.exitCode === 0, `git ${args} failed in the Sandbox: ${result.stderr}`);
    return result.stdout.trim();
  };
  const seed = worktree("rev-parse", "HEAD");
  for (const key of ["user.name", "user.email"]) await guestGit(`config ${key} ${quote(hostGit("config", key).trim())}`);
  const fetchFromSandbox = async (head: string) => {
    check(/^[0-9a-f]{40}$/.test(head), `Sandbox HEAD is not a commit id: ${head}`);
    if (succeeds("rev-parse", "--verify", "--quiet", `${head}^{commit}`)) return;
    const hostBundle = `${runMarker(branch)}.bundle`;
    await guestGit(`bundle create ${guestBundle} HEAD ^${seed}`);
    await copyFileOut(vm, guestBundle, hostBundle);
    hostGit("-c", "fetch.fsckObjects=true", "fetch", "--quiet", "--no-tags", "--no-write-fetch-head", hostBundle, "HEAD");
    rmSync(hostBundle);
  };
  const startFingerprint = gitControlFingerprint(sandbox.worktreePath);
  const flagGitChanged = () => {
    clearRunMarker(branch);
    writeFileSync(gitChangedFlag, `${branch}\n`);
    return `.git changed during the run: VM deleted, worktree left at ${sandbox.worktreePath}. Check .git/config and .git/hooks, then delete ${gitChangedFlag} and the ${branch} branch.`;
  };
  const close = async () => {
    deleteVm(vm);
    if (gitControlFingerprint(sandbox.worktreePath) !== startFingerprint) throw new Error(flagGitChanged());
    await sandbox.close();
    clearRunMarker(branch);
  };

  return {
    exec: repoExec(vm),
    async runAgent(name, logName, prompt) {
      const logPath = `${logsDir}${logName}.log`;
      console.log(`${name} on ${label}, log: ${logPath}`);
      worktree("reset", "--hard", "--quiet");
      worktree("clean", "-ffdxq");
      const run = await sandbox.run({
        agent: claudeCode(model),
        name: logName,
        logging: { type: "file", path: logPath },
        prompt,
        completionSignal,
      });
      return { output: run.stdout, log: relative(repoRoot, logPath) };
    },
    async gitSnapshot() {
      return gitControlFingerprint(sandbox.worktreePath);
    },
    async inspect(base, pushed) {
      const head = await guestGit("rev-parse HEAD");
      const dirty = (await guestGit("status --porcelain --untracked-files=all")) !== "";
      await fetchFromSandbox(head);
      if (existsSync(worktree("rev-parse", "--path-format=absolute", "--git-path", "rebase-apply"))) worktree("am", "--quit");
      if (dirty) worktree("reset", "--quiet", head);
      else {
        worktree("reset", "--hard", "--quiet", head);
        worktree("clean", "-ffdxq");
      }
      await guestGit(`update-ref ${sandcastleSyncBase} HEAD`);
      const diff = hostGit("diff", "--name-only", "--no-renames", "--no-ext-diff", "--no-textconv", "-z", base, head);
      return {
        dirty,
        changedFiles: diff.split("\0").filter(Boolean),
        head,
        commitsAhead: Number(hostGit("rev-list", "--count", `${pushed}..${head}`).trim()),
      };
    },
    close,
    async remove() {
      await close();
      const path = worktreePath(branch);
      if (path) hostGit("worktree", "remove", "--force", path);
    },
    async abandon() {
      deleteVm(vm);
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
    const sandbox = await openSandbox(`${issueVmPrefix}${issue.number}`, branch, `#${issue.number}`);
    const agentRuns = { Implementer: 0, Reviewer: 0 };
    const runAgent = async (role: keyof typeof agentRuns, prompt: string) => {
      agentRuns[role] += 1;
      const run = await sandbox.runAgent(role, `issue-${issue.number}-${role.toLowerCase()}-${agentRuns[role]}`, prompt);
      return run.log;
    };

    return {
      exec: sandbox.exec,
      gitSnapshot: sandbox.gitSnapshot,
      abandon: sandbox.abandon,
      async implement(feedback) {
        await runAgent("Implementer", implementerPrompt(issue, branch, feedback));
      },
      async review(feedback) {
        const standards = hostGit("show", `${base}:${codingStandards}`);
        return runAgent("Reviewer", reviewerPrompt({ issue, branch, base, standards, feedback }));
      },
      inspect: () => sandbox.inspect(base, base),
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

    const sandbox = await openSandbox(`${issueVmPrefix}${issue.number}`, branch, `#${issue.number}`);
    const logName = (run: number) => `issue-${issue.number}-revision-${pullRequest.revision}-implementer-${run}`;
    let runs = 0;
    while (existsSync(`${logsDir}${logName(runs + 1)}.log`)) runs += 1;
    return {
      kind: "session",
      session: {
        exec: sandbox.exec,
        gitSnapshot: sandbox.gitSnapshot,
        abandon: sandbox.abandon,
        close: sandbox.close,
        async revise(feedback) {
          runs += 1;
          const prompt = revisionPrompt({ issue, pullRequest: pullRequest.number, branch, base, comments, feedback });
          return sandbox.runAgent("Implementer", logName(runs), prompt);
        },
        inspect: () => sandbox.inspect(base, pushed),
        async discard() {
          await sandbox.remove();
          hostGit("update-ref", local, pushed);
        },
      },
    };
  },
};
