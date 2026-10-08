import { existsSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { relative } from "node:path";
import { claudeCode, createSandbox } from "@ai-hero/sandcastle";
import { issueBranchPrefix, type Agents, type Session, type WorktreeState } from "./afk-loop.js";
import { branchFileName, check, configDir, hostGit, hostGitWithGitHub, lines, repoRoot, repoUrl } from "./host.js";
import type { Loop } from "./loop-config.js";
import { implementerPrompt } from "./implementer-prompt.js";
import { gradleWrapper } from "./gradle-test-run.js";
import { platformRules, platformsChanged, type Platform } from "./platforms.js";
import { completionSignal } from "./prompt-parts.js";
import { drafterPrompt, pullRequestDraft } from "./drafter-prompt.js";
import { hasOpenFindings, reviewerPrompt, unfixedFindings } from "./reviewer-prompt.js";
import { revisionPrompt } from "./revision-prompt.js";
import { copyFileOut, guestExec, guestRepo, quote, repoExec, tartSandbox } from "./tart.js";

const worktreesDir = `${configDir}worktrees/`;
const runsDir = `${configDir}runs/`;
const logsDir = `${configDir}logs/`;
const sandcastleSyncBase = "refs/sandcastle/sync-base";
const guestBundle = "/tmp/sandbox-commits.bundle";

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

function fetchFromGitHub(repo: string, ...branches: string[]) {
  hostGitWithGitHub("fetch", repoUrl(repo), ...branches.map((branch) => `+refs/heads/${branch}:refs/remotes/origin/${branch}`));
}

function commitAt(ref: string): string {
  return hostGit("rev-parse", ref).trim();
}

function platformsChangedBetween(base: string, head: string): Platform[] {
  const changed = platformsChanged(lines(hostGit("diff", "--name-only", "--no-renames", `${base}...${head}`)));
  return changed.filter((platform) => platform !== "android" || succeeds("cat-file", "-e", `${head}:${gradleWrapper}`));
}

function mergeBaseBranch(issueNumber: number, branch: string, baseBranch: string, base: string): { conflicts: string[] } {
  const head = commitAt(`refs/heads/${branch}`);
  if (succeeds("merge-base", "--is-ancestor", base, head)) return { conflicts: [] };
  let tree: string;
  try {
    tree = hostGit("merge-tree", "--write-tree", "--name-only", "--no-messages", head, base).trim();
  } catch (error) {
    const { status, stdout } = error as { status?: number; stdout?: string };
    if (status !== 1 || !stdout) throw error;
    return { conflicts: lines(stdout).slice(1) };
  }
  const merge = hostGit("commit-tree", tree, "-p", head, "-p", base, "-m", `[#${issueNumber}] - Merge ${baseBranch} into ${branch}`).trim();
  hostGit("update-ref", `refs/heads/${branch}`, merge, head);
  return { conflicts: [] };
}

interface AgentSandbox extends Omit<Session, "inspect"> {
  runAgent(name: string, logName: string, prompt: string): Promise<{ output: string; log: string }>;
  runAgentKeepingHead(name: string, logName: string, prompt: string): Promise<{ output: string; log: string }>;
  inspect(base: string, pushed?: string): Promise<WorktreeState>;
  remove(): Promise<void>;
}

export function remoteBase({ baseBranch }: Loop): string {
  return `refs/remotes/origin/${baseBranch}`;
}

export async function openSandbox(loop: Loop, vm: string, branch: string, label: string): Promise<AgentSandbox> {
  mkdirSync(runsDir, { recursive: true });
  writeFileSync(runMarker(branch), `${label}\n`);
  const sandbox = await createSandbox({
    branch,
    baseBranch: remoteBase(loop),
    cwd: repoRoot,
    sandbox: tartSandbox({ baseVm: loop.vms.base, vm }),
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
  const close = async () => {
    await sandbox.close();
    clearRunMarker(branch);
  };

  const runAgent: AgentSandbox["runAgent"] = async (name, logName, prompt) => {
    const logPath = `${logsDir}${logName}.log`;
    console.log(`${name} on ${label}, log: ${logPath}`);
    worktree("reset", "--hard", "--quiet");
    worktree("clean", "-ffdxq");
    const run = await sandbox.run({
      agent: claudeCode(loop.model),
      name: logName,
      logging: { type: "file", path: logPath },
      prompt,
      completionSignal,
    });
    return { output: run.stdout, log: relative(repoRoot, logPath) };
  };

  return {
    exec: repoExec(vm),
    runAgent,
    async runAgentKeepingHead(name, logName, prompt) {
      const kept = worktree("rev-parse", "HEAD");
      try {
        return await runAgent(name, logName, prompt);
      } finally {
        if (existsSync(worktree("rev-parse", "--path-format=absolute", "--git-path", "rebase-apply"))) worktree("am", "--quit");
        worktree("reset", "--hard", "--quiet", kept);
        worktree("clean", "-ffdxq");
      }
    },
    async inspect(base, pushed = base) {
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
      const commitsAhead = Number(hostGit("rev-list", "--count", `${pushed}..${head}`).trim());
      return { dirty, head, commitsAhead, platforms: platformsChangedBetween(base, head) };
    },
    close,
    async remove() {
      await close();
      const path = worktreePath(branch);
      if (path) hostGit("worktree", "remove", "--force", path);
    },
  };
}

export function sandcastleAgents(loop: Loop): Agents {
  return {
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
      fetchFromGitHub(loop.repo, loop.baseBranch);
      const base = commitAt(remoteBase(loop));
      const sandbox = await openSandbox(loop, loop.vms.issue(issue.number), branch, `#${issue.number}`);
      const agentRuns = { Implementer: 0, Reviewer: 0, Drafter: 0 };
      const logName = (role: keyof typeof agentRuns) => {
        agentRuns[role] += 1;
        return `issue-${issue.number}-${role.toLowerCase()}-${agentRuns[role]}`;
      };
      const runAgent = (role: keyof typeof agentRuns, prompt: string) => sandbox.runAgent(role, logName(role), prompt);

      return {
        exec: sandbox.exec,
        async implement(feedback) {
          await runAgent("Implementer", implementerPrompt(loop.repo, issue, branch, feedback));
        },
        async review(feedback) {
          const changed = platformsChangedBetween(base, `refs/heads/${branch}`);
          const standards = changed.map((platform) => hostGit("show", `${base}:${platformRules[platform].standards}`).trim());
          const run = await runAgent("Reviewer", reviewerPrompt({ repo: loop.repo, issue, branch, base, standards, feedback }));
          return { log: run.log, openFindings: hasOpenFindings(run.output), unfixedFindings: unfixedFindings(run.output) };
        },
        async draft(testRun) {
          const run = await sandbox.runAgentKeepingHead("Drafter", logName("Drafter"), drafterPrompt({ repo: loop.repo, issue, branch, base, testRun }));
          return pullRequestDraft(run.output);
        },
        inspect: () => sandbox.inspect(base),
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
      fetchFromGitHub(loop.repo, loop.baseBranch, branch);
      const base = commitAt(remoteBase(loop));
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

      const { conflicts } = mergeBaseBranch(issue.number, branch, loop.baseBranch, base);
      if (conflicts.length > 0) return { kind: "merge-conflict", files: conflicts };

      const sandbox = await openSandbox(loop, loop.vms.issue(issue.number), branch, `#${issue.number}`);
      const logName = (run: number) => `issue-${issue.number}-revision-${pullRequest.revision}-implementer-${run}`;
      let runs = 0;
      while (existsSync(`${logsDir}${logName(runs + 1)}.log`)) runs += 1;
      return {
        kind: "session",
        session: {
          exec: sandbox.exec,
          close: sandbox.close,
          async revise(feedback) {
            runs += 1;
            const prompt = revisionPrompt({ repo: loop.repo, issue, pullRequest: pullRequest.number, branch, base, comments, feedback });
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
}
