import assert from "node:assert/strict";
import { existsSync } from "node:fs";
import { join } from "node:path";
import { describe, test } from "node:test";
import { baseRepo, runScript } from "../shared/test-repo.js";

const script = new URL("./hand-off.ts", import.meta.url);

const agentBranch = () => {
  const repo = baseRepo();
  repo.git("checkout", "-qb", "agent/issue-12-rename-the-chip");
  return repo;
};

const handOff = (repo: ReturnType<typeof agentBranch>) => runScript(script, repo.dir, { BASE_SHA: repo.base });

describe("hand-off", () => {
  test("bundles the agent's commits for the publish job", () => {
    const repo = agentBranch();
    const head = repo.commit({ "ios/Chip.swift": "struct Chip {}\n" }, "[#12] - Rename the chip");
    const { status, output } = handOff(repo);

    assert.equal(status, 0);
    assert.match(repo.git("bundle", "list-heads", join(output, "agent.bundle")), new RegExp(`^${head} HEAD$`));
  });

  test("hands off despite untracked build output", () => {
    const repo = agentBranch();
    repo.commit({ "ios/Chip.swift": "struct Chip {}\n" }, "[#12] - Rename the chip");
    repo.write("ios/build/Chip.o", "binary");

    assert.equal(handOff(repo).status, 0);
  });

  test("refuses tracked files changed but not committed, naming them, which the PR would miss", () => {
    const repo = agentBranch();
    repo.commit({ "ios/Chip.swift": "struct Chip {}\n" }, "[#12] - Rename the chip");
    repo.write("ios/Chip.swift", "struct Chip { let label: String }\n");
    repo.git("rm", "-q", "README.md");
    const { status, reason, output } = handOff(repo);

    assert.equal(status, 1);
    assert.match(reason, /uncommitted changes to tracked files.*ios\/Chip\.swift/);
    assert.match(reason, /README\.md/);
    assert.equal(existsSync(join(output, "agent.bundle")), false);
  });

  test("refuses a branch with no commits", () => {
    const { status, reason } = handOff(agentBranch());

    assert.equal(status, 1);
    assert.match(reason, /no commits/);
  });
});
