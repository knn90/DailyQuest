import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { describe, test } from "node:test";
import { fileURLToPath } from "node:url";

const script = fileURLToPath(new URL("./check-branch.ts", import.meta.url));
const tsx = import.meta.resolve("tsx");

const repoWithBranch = (changes: Record<string, string>, { commit = true } = {}) => {
  const dir = mkdtempSync(join(tmpdir(), "check-branch-"));
  const git = (...args: string[]) => execFileSync("git", args, { cwd: dir, encoding: "utf8" });
  const write = (file: string, content: string) => {
    mkdirSync(dirname(join(dir, file)), { recursive: true });
    writeFileSync(join(dir, file), content);
  };
  git("init", "-q", "-b", "main");
  git("config", "user.email", "agent@example.com");
  git("config", "user.name", "agent");
  write("README.md", "DailyQuest\n");
  write(".github/workflows/test.yml", "name: Test\n");
  git("add", ".");
  git("commit", "-qm", "base");
  git("update-ref", "refs/remotes/origin/main", "HEAD");
  const base = git("rev-parse", "HEAD").trim();
  git("checkout", "-qb", "agent/issue-12-rename-the-chip");
  for (const [file, content] of Object.entries(changes)) write(file, content);
  if (commit && Object.keys(changes).length) {
    git("add", ".");
    git("commit", "-qm", "[#12] - Rename the chip");
  }
  return { dir, base, git };
};

const check = ({ dir, base }: { dir: string; base: string }) => {
  const output = mkdtempSync(join(tmpdir(), "check-output-"));
  const result = spawnSync(process.execPath, ["--import", tsx, script], { cwd: dir, env: { ...process.env, BASE_SHA: base, OUTPUT_DIR: output } });
  const reasonFile = join(output, "failure_reason.txt");
  return { status: result.status, reason: existsSync(reasonFile) ? readFileSync(reasonFile, "utf8") : "" };
};

describe("check-branch", () => {
  test("passes committed work outside .github/", () => {
    assert.deepEqual(check(repoWithBranch({ "ios/Chip.swift": "struct Chip {}\n" })), { status: 0, reason: "" });
  });

  test("refuses a commit that changes .github/, naming the file", () => {
    const { status, reason } = check(repoWithBranch({ "ios/Chip.swift": "struct Chip {}\n", ".github/workflows/test.yml": "name: Loose\n" }));

    assert.equal(status, 1);
    assert.match(reason, /\.github\/workflows\/test\.yml/);
  });

  test("refuses a commit that adds a file under .github/", () => {
    assert.equal(check(repoWithBranch({ ".github/factory/new.ts": "export {};\n" })).status, 1);
  });

  test("refuses a branch with no commits", () => {
    const { status, reason } = check(repoWithBranch({}));

    assert.equal(status, 1);
    assert.match(reason, /no commits/);
  });

  test("refuses uncommitted changes, which the PR would miss", () => {
    const repo = repoWithBranch({ "ios/Chip.swift": "struct Chip {}\n" });
    writeFileSync(join(repo.dir, "ios/Chip.swift"), "struct Chip { let label: String }\n");
    const { status, reason } = check(repo);

    assert.equal(status, 1);
    assert.match(reason, /uncommitted/);
  });

  test("refuses moving a file out of .github/", () => {
    const repo = repoWithBranch({});
    repo.git("mv", ".github/workflows/test.yml", "moved.yml");
    repo.git("commit", "-qm", "[#12] - Move");
    const { status, reason } = check(repo);

    assert.equal(status, 1);
    assert.match(reason, /\.github\/workflows\/test\.yml/);
  });

  test("compares with the base recorded before the agent ran, not a ref the agent can move", () => {
    const repo = repoWithBranch({ ".github/workflows/test.yml": "name: Loose\n" });
    repo.git("update-ref", "refs/remotes/origin/main", "HEAD");

    assert.equal(check(repo).status, 1);
  });
});
