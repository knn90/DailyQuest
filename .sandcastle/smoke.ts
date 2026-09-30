import { execFileSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { parseEnv } from "node:util";
import { claudeCode, createSandbox } from "@ai-hero/sandcastle";
import { docker } from "@ai-hero/sandcastle/sandboxes/docker";

const repo = "knn90/DailyQuest";
const repoRoot = fileURLToPath(new URL("..", import.meta.url));
const configDir = fileURLToPath(new URL(".", import.meta.url));
const branch = "sandcastle/smoke";
const imageName = "sandcastle:dailyquest";

function check(condition: boolean, message: string): asserts condition {
  if (!condition) throw new Error(`Smoke failed: ${message}`);
}

function succeeds(command: string, args: string[]): boolean {
  try {
    execFileSync(command, args, { stdio: "ignore" });
    return true;
  } catch {
    return false;
  }
}

function hostGit(...args: string[]): string {
  return execFileSync("git", ["-c", "core.hooksPath=/dev/null", "-c", "core.fsmonitor=false", ...args], {
    cwd: repoRoot,
    encoding: "utf8",
  });
}

function deleteSmokeBranch() {
  if (hostGit("branch", "--list", branch).trim()) hostGit("branch", "-D", branch);
}

check(existsSync(`${configDir}.env`), "missing .sandcastle/.env (copy .env.example)");
check(existsSync(`${configDir}host.env`), "missing .sandcastle/host.env (copy host.env.example)");

const containerEnv = parseEnv(readFileSync(`${configDir}.env`, "utf8"));
check(!!containerEnv.CLAUDE_CODE_OAUTH_TOKEN, "CLAUDE_CODE_OAUTH_TOKEN empty in .sandcastle/.env");
check(!("GH_TOKEN" in containerEnv) && !("GITHUB_TOKEN" in containerEnv), "GitHub token in .sandcastle/.env reaches the container");

process.loadEnvFile(`${configDir}host.env`);
check(!!process.env.GH_TOKEN, "GH_TOKEN empty in .sandcastle/host.env");

const issue = execFileSync("gh", ["issue", "view", "171", "-R", repo, "--json", "number,title", "-q", '"#\\(.number) \\(.title)"'], {
  encoding: "utf8",
}).trim();
console.log(`Host gh: ${issue}`);

check(succeeds("docker", ["info"]), "Docker isn't running (start Docker Desktop)");
check(succeeds("docker", ["image", "inspect", imageName]), `image ${imageName} missing (npm --prefix .sandcastle run build-image)`);

const sandbox = await createSandbox({
  branch,
  cwd: repoRoot,
  sandbox: docker({ imageName }),
}).catch((error) => {
  deleteSmokeBranch();
  throw error;
});

try {
  const githubEnv = await sandbox.exec("printenv GH_TOKEN GITHUB_TOKEN");
  check(githubEnv.stdout.trim() === "", "container env has a GitHub token");

  const ghAuth = await sandbox.exec("gh auth status");
  check(ghAuth.exitCode !== 0, "container gh is authenticated");

  const result = await sandbox.run({
    agent: claudeCode("claude-opus-5-5"),
    name: "smoke",
    logging: { type: "stdout" },
    prompt: [
      "Read CONTEXT.md and list the skills you have from the mattpocock-skills plugin.",
      "Reply with the first line of CONTEXT.md, then the number of those skills, then <promise>COMPLETE</promise>.",
      "Change no files.",
    ].join("\n"),
  });
  check(result.completionSignal !== undefined, "agent did not complete");
  check(result.commits.length === 0, "agent committed");
  console.log("Smoke passed");
} finally {
  await sandbox.close();
  deleteSmokeBranch();
}
