import { execFileSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { parseEnv } from "node:util";

export const repo = "knn90/DailyQuest";
export const repoUrl = `https://github.com/${repo}.git`;
export const imageName = "sandcastle:dailyquest";
export const model = "claude-opus-5-5";
export const repoRoot = fileURLToPath(new URL("../..", import.meta.url));
export const configDir = fileURLToPath(new URL("..", import.meta.url));

export function check(condition: boolean, message: string): asserts condition {
  if (!condition) throw new Error(message);
}

function succeeds(command: string, args: string[]): boolean {
  try {
    execFileSync(command, args, { stdio: "ignore" });
    return true;
  } catch {
    return false;
  }
}

export function loadHostEnv() {
  check(existsSync(`${configDir}.env`), "missing .sandcastle/.env (copy .env.example)");
  check(existsSync(`${configDir}host.env`), "missing .sandcastle/host.env (copy host.env.example)");

  const containerEnv = parseEnv(readFileSync(`${configDir}.env`, "utf8"));
  check(!!containerEnv.CLAUDE_CODE_OAUTH_TOKEN, "CLAUDE_CODE_OAUTH_TOKEN empty in .sandcastle/.env");
  check(!("GH_TOKEN" in containerEnv) && !("GITHUB_TOKEN" in containerEnv), "GitHub token in .sandcastle/.env reaches the container");

  process.loadEnvFile(`${configDir}host.env`);
  check(!!process.env.GH_TOKEN, "GH_TOKEN empty in .sandcastle/host.env");
}

export function checkDocker() {
  check(succeeds("docker", ["info"]), "Docker isn't running (start Docker Desktop)");
  check(succeeds("docker", ["image", "inspect", imageName]), `image ${imageName} missing (npm --prefix .sandcastle run build-image)`);
}

export function branchFileName(branch: string): string {
  return branch.replaceAll("/", "-");
}

export function lines(output: string): string[] {
  return output.split("\n").filter(Boolean);
}

export function gh(...args: string[]): string {
  return execFileSync("gh", args, { encoding: "utf8" });
}

export function hostGit(...args: string[]): string {
  return execFileSync("git", ["-c", "core.hooksPath=/dev/null", "-c", "core.fsmonitor=false", ...args], {
    cwd: repoRoot,
    encoding: "utf8",
  });
}

export function hostGitWithGitHub(...args: string[]): string {
  return hostGit("-c", "credential.helper=", "-c", "credential.helper=!gh auth git-credential", ...args);
}
