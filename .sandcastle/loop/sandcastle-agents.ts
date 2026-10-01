import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, lstatSync, mkdirSync, readdirSync, readFileSync, readlinkSync, rmSync, writeFileSync } from "node:fs";
import { claudeCode, createSandbox } from "@ai-hero/sandcastle";
import { docker } from "@ai-hero/sandcastle/sandboxes/docker";
import { issueBranchPrefix, type Agents } from "./afk-loop.js";
import { configDir, hostGit, hostGitWithGitHub, imageName, lines, model, repoRoot, repoUrl } from "./host.js";
import { completionSignal, implementerPrompt } from "./implementer-prompt.js";

const worktreesDir = `${configDir}worktrees/`;
const runsDir = `${configDir}runs/`;
const gitDir = `${repoRoot}.git/`;
export const gitChangedFlag = `${configDir}git-changed`;

function runMarker(branch: string): string {
  return `${runsDir}${branch.replaceAll("/", "-")}`;
}

function worktreePath(branch: string): string | undefined {
  const entries = hostGit("worktree", "list", "--porcelain").split("\n\n").map(lines);
  const entry = entries.find((entry) => entry.includes(`branch refs/heads/${branch}`));
  return entry?.find((line) => line.startsWith("worktree "))?.slice("worktree ".length);
}

function gitSnapshot(worktreePath: string): string {
  const hash = createHash("sha256");
  const worktreeAdmin = existsSync(`${gitDir}worktrees`) ? readdirSync(`${gitDir}worktrees`) : [];
  const paths = [
    `${gitDir}config`,
    `${gitDir}config.worktree`,
    `${worktreePath}/.git`,
    ...filesUnder(`${gitDir}hooks`),
    ...worktreeAdmin.flatMap((name) => ["commondir", "gitdir", "config.worktree"].map((file) => `${gitDir}worktrees/${name}/${file}`)),
  ];
  for (const path of paths) hash.update(`${path}\0${fingerprint(path)}\0`);
  return hash.digest("hex");
}

function filesUnder(dir: string): string[] {
  if (!existsSync(dir)) return [];
  return readdirSync(dir, { recursive: true, encoding: "utf8" }).map((entry) => `${dir}/${entry}`);
}

function fingerprint(path: string): string {
  if (!existsSync(path) && !isSymlink(path)) return "absent";
  const stat = lstatSync(path);
  if (stat.isSymbolicLink()) return `symlink ${readlinkSync(path)}`;
  if (stat.isDirectory()) return "dir";
  return `${stat.mode} ${readFileSync(path, "base64")}`;
}

function isSymlink(path: string): boolean {
  try {
    return lstatSync(path).isSymbolicLink();
  } catch {
    return false;
  }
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
    const containerId = (await sandbox.exec("hostname")).stdout.trim();
    const container = (...args: string[]) => execFileSync("docker", [...args, containerId], { stdio: "ignore" });
    const worktree = (...args: string[]) => hostGit("-C", sandbox.worktreePath, ...args);
    const startSnapshot = gitSnapshot(sandbox.worktreePath);
    const flagGitChanged = () => {
      rmSync(runMarker(branch), { force: true });
      writeFileSync(gitChangedFlag, `${branch}\n`);
      return `.git changed during the run: container removed, worktree left at ${sandbox.worktreePath}. Check .git/config and .git/hooks, then delete ${gitChangedFlag}.`;
    };
    let attempts = 0;

    return {
      worktreePath: sandbox.worktreePath,
      async gitSnapshot() {
        return gitSnapshot(sandbox.worktreePath);
      },
      async implement(feedback) {
        attempts += 1;
        const logPath = `${configDir}logs/issue-${issue.number}-implementer-${attempts}.log`;
        console.log(`Implementer on #${issue.number}, Attempt ${attempts}, log: ${logPath}`);
        if (attempts > 1) container("unpause");
        const result = await sandbox.run({
          agent: claudeCode(model),
          name: `implementer-${issue.number}`,
          logging: { type: "file", path: logPath },
          prompt: implementerPrompt(issue, branch, feedback),
          completionSignal,
        });
        container("pause");
        return { commits: result.commits.length };
      },
      async prepareHostTest() {
        worktree("clean", "-ffdX");
        const status = worktree("status", "--porcelain", "--untracked-files=all");
        const diff = worktree("diff", "--name-only", "--no-renames", "--no-ext-diff", "--no-textconv", "-z", base, "HEAD");
        return { dirty: status.trim() !== "", changedFiles: diff.split("\0").filter(Boolean) };
      },
      async close() {
        container("rm", "--force");
        if (gitSnapshot(sandbox.worktreePath) !== startSnapshot) throw new Error(flagGitChanged());
        await sandbox.close();
        rmSync(runMarker(branch), { force: true });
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
