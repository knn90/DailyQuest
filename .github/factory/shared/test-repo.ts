import { execFileSync, spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const tsx = import.meta.resolve("tsx");

export const gitRepo = (dir = mkdtempSync(join(tmpdir(), "repo-"))) => {
  const git = (...args: string[]) => execFileSync("git", args, { cwd: dir, encoding: "utf8" }).trim();
  const write = (file: string, content: string) => {
    mkdirSync(dirname(join(dir, file)), { recursive: true });
    writeFileSync(join(dir, file), content);
  };
  const commit = (files: Record<string, string>, message: string) => {
    for (const [file, content] of Object.entries(files)) write(file, content);
    git("add", ".");
    git("commit", "-qm", message);
    return git("rev-parse", "HEAD");
  };
  return { dir, git, write, commit };
};

export const baseRepo = () => {
  const repo = gitRepo();
  repo.git("init", "-q", "-b", "main");
  repo.git("config", "user.email", "agent@example.com");
  repo.git("config", "user.name", "agent");
  const base = repo.commit({ "README.md": "DailyQuest\n", ".github/workflows/test.yml": "name: Test\n", "docs/agents/domain.md": "# Domain\n" }, "base");
  return { ...repo, base };
};

export const runScript = (script: URL, cwd: string, env: Record<string, string>) => {
  const output = mkdtempSync(join(tmpdir(), "output-"));
  const githubOutput = join(output, "github-output");
  writeFileSync(githubOutput, "");
  const result = spawnSync(process.execPath, ["--import", tsx, fileURLToPath(script)], {
    cwd,
    encoding: "utf8",
    env: { ...process.env, OUTPUT_DIR: output, GITHUB_OUTPUT: githubOutput, ...env },
  });
  const reasonFile = join(output, "failure_reason.txt");
  return {
    status: result.status,
    stdout: result.stdout,
    stderr: result.stderr,
    output,
    reason: existsSync(reasonFile) ? readFileSync(reasonFile, "utf8") : "",
  };
};
