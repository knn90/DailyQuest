import { gh, hostGit, lines } from "./host.js";
import type { Loop } from "./loop-config.js";
import { readyForAgent, readyForHuman } from "./loop-rules.js";
import type { Platform } from "./platforms.js";
import { fetchFromGitHub, remoteBase } from "./sandcastle-agents.js";

export interface RepoRequirements {
  readonly repo: string;
  readonly baseBranch: string;
  readonly platforms: readonly Platform[];
}

export interface Repo {
  isOnBase(path: string): Promise<boolean>;
  labels(): Promise<string[]>;
}

export const requiredFiles = ["GLOSSARY.md", "docs/agents/git-conventions.md"];
export const requiredLabels = [readyForAgent, readyForHuman];

export async function checkRepo({ repo, baseBranch, platforms }: RepoRequirements, base: Repo) {
  const files = [...requiredFiles, ...platforms.map((platform) => platform.standards)];
  const onBase = await Promise.all(files.map((path) => base.isOnBase(path)));
  const labels = await base.labels();
  const missing = [
    ...files.filter((_, index) => !onBase[index]).map((path) => `${path} missing on origin/${baseBranch}: add it ${path.includes("/") ? "" : "at the repo root "}and push it to ${baseBranch}`),
    ...requiredLabels.filter((label) => !labels.includes(label)).map((label) => `label ${label} missing: gh label create ${label} -R ${repo}`),
  ];
  if (missing.length === 0) return;
  throw new Error([`${repo} lacks what the loop requires; nothing started:`, ...missing.map((thing) => `- ${thing}`), "What a repo needs: .sandcastle/README.md#what-a-repo-needs"].join("\n"));
}

export function onRef(git: (...args: string[]) => string, ref: string): Repo["isOnBase"] {
  return async (path) => lines(git("ls-tree", "--name-only", ref, "--", path)).includes(path);
}

export async function checkRepoOnGitHub(loop: Loop) {
  fetchFromGitHub(loop.repo, loop.baseBranch);
  await checkRepo(loop, {
    isOnBase: onRef(hostGit, remoteBase(loop)),
    labels: async () => lines(gh("label", "list", "-R", loop.repo, "--limit", "1000", "--json", "name", "-q", ".[].name")),
  });
}
