import assert from "node:assert/strict";
import { join } from "node:path";
import { describe, test } from "node:test";
import { baseRepo, gitRepo, runScript } from "../shared/test-repo.js";

const script = new URL("./check-branch.ts", import.meta.url);

const bundled = (build: (repo: ReturnType<typeof baseRepo>) => void) => {
  const agent = baseRepo();
  agent.git("checkout", "-qb", "agent/issue-12-rename-the-chip");
  build(agent);
  const bundle = join(agent.dir, "..", `${agent.dir.split("/").at(-1)}.bundle`);
  agent.git("bundle", "create", "-q", bundle, `${agent.base}..HEAD`);
  const publish = gitRepo();
  publish.git("init", "-q");
  publish.git("fetch", "-q", "--depth", "1", `file://${agent.dir}`, agent.base);
  publish.git("checkout", "-q", agent.base);
  return { publish, bundle, base: agent.base, head: agent.git("rev-parse", "HEAD") };
};

const check = ({ publish, bundle, base }: ReturnType<typeof bundled>) => {
  const result = runScript(script, publish.dir, { BASE_SHA: base, AGENT_BUNDLE: bundle });
  return { ...result, publish };
};

const changing = (files: Record<string, string>) => bundled((agent) => agent.commit({ "ios/Chip.swift": "struct Chip {}\n", ...files }, "[#12] - Rename the chip"));

describe("check-branch", () => {
  test("passes committed work outside the protected paths, leaving it on a local ref to push", () => {
    const branch = changing({});
    const { status, reason, publish } = check(branch);

    assert.deepEqual({ status, reason }, { status: 0, reason: "" });
    assert.equal(publish.git("rev-parse", "refs/factory/agent"), branch.head);
  });

  for (const file of [".github/workflows/test.yml", ".github/factory/new.ts", ".claude/settings.json", "CLAUDE.md", "android/CLAUDE.md", "AGENTS.md", "docs/agents/domain.md", ".GitHub/workflows/x.yml", ".Claude/settings.json", "ios/.claude/skills/x/SKILL.md", "ios/claude.md", "Docs/Agents/x.md", "ios/docs/agents/x.md", "CODEOWNERS", ".github/CODEOWNERS", "docs/CODEOWNERS", ".mcp.json", "ios/.mcp.json", "CLAUDE.local.md", "android/CLAUDE.local.md", ".gitmodules", ".sandcastle/prompt.md"]) {
    test(`refuses a commit that changes ${file}, naming it`, () => {
      const { status, reason } = check(changing({ [file]: "loosened\n" }));

      assert.equal(status, 1);
      assert.match(reason, new RegExp(file.replaceAll(".", "\\."), "i"));
    });
  }

  test("refuses a protected file whose name git would quote", () => {
    const { status, reason } = check(changing({ ".github/workflows/évil yml": "on: push\n" }));

    assert.equal(status, 1);
    assert.match(reason, /\.github\/workflows\/évil yml/);
  });

  test("passes a file that only looks protected", () => {
    assert.equal(check(changing({ "docs/agents-old.md": "x\n", "ios/CLAUDE.md.txt": "x\n", "ios/CODEOWNERS.md": "x\n", "ios/.sandcastle-notes/x.md": "x\n" })).status, 0);
  });

  test("refuses moving a file out of .github/", () => {
    const { status, reason } = check(bundled((agent) => {
      agent.git("mv", ".github/workflows/test.yml", "moved.yml");
      agent.git("commit", "-qm", "[#12] - Move");
    }));

    assert.equal(status, 1);
    assert.match(reason, /\.github\/workflows\/test\.yml/);
  });

  test("judges the tree it pushes: a protected file changed then restored passes", () => {
    const { status } = check(bundled((agent) => {
      agent.commit({ ".github/workflows/test.yml": "name: Loose\n" }, "[#12] - Loosen");
      agent.commit({ ".github/workflows/test.yml": "name: Test\n" }, "[#12] - Restore");
    }));

    assert.equal(status, 0);
  });

  test("refuses a bundle that isn't one", () => {
    const branch = changing({});
    const { status, reason } = check({ ...branch, bundle: join(branch.publish.dir, "README.md") });

    assert.equal(status, 1);
    assert.match(reason, /bundle/);
  });

});
