import { claudeCode, createSandbox } from "@ai-hero/sandcastle";
import { docker } from "@ai-hero/sandcastle/sandboxes/docker";
import type { Agents } from "./afk-loop.js";
import { configDir, hostGitWithGitHub, imageName, model, repoRoot, repoUrl } from "./host.js";
import { completionSignal, implementerPrompt } from "./implementer-prompt.js";

export const sandcastleAgents: Agents = {
  async start(issue, branch) {
    hostGitWithGitHub("fetch", repoUrl, "+refs/heads/main:refs/remotes/origin/main");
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
        return { commits: result.commits.length };
      },
      async close() {
        await sandbox.close();
      },
    };
  },
};
