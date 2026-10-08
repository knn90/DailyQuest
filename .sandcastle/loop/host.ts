import { execFileSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { parseEnv } from "node:util";
import { leftoverVms, type Loop } from "./loop-config.js";
import { deleteVm, tartBin, vmNames } from "./tart.js";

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

  const sandboxEnv = parseEnv(readFileSync(`${configDir}.env`, "utf8"));
  check(!!sandboxEnv.CLAUDE_CODE_OAUTH_TOKEN, "CLAUDE_CODE_OAUTH_TOKEN empty in .sandcastle/.env");
  check(!("GH_TOKEN" in sandboxEnv) && !("GITHUB_TOKEN" in sandboxEnv), "GitHub token in .sandcastle/.env reaches the Sandbox");

  process.loadEnvFile(`${configDir}host.env`);
  check(!!process.env.GH_TOKEN, "GH_TOKEN empty in .sandcastle/host.env");
}

export function checkTart(loop: Loop) {
  check(succeeds(tartBin, ["--version"]), "Tart isn't installed (see .sandcastle/README.md)");
  check(vmNames().includes(loop.vms.base), `base VM ${loop.vms.base} missing (npm --prefix .sandcastle run build-image)`);
}

export function deleteLeftoverVms(loop: Loop) {
  for (const vm of leftoverVms(loop, vmNames())) deleteVm(vm);
}

export function repoUrl(repo: string): string {
  return `https://github.com/${repo}.git`;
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

export function fetchFromGitHub(repo: string, ...branches: string[]) {
  hostGitWithGitHub("fetch", repoUrl(repo), ...branches.map((branch) => `+refs/heads/${branch}:refs/remotes/origin/${branch}`));
}
