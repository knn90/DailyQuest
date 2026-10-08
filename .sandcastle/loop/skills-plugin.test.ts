import assert from "node:assert/strict";
import { describe, test } from "node:test";
import { checkSkillsPlugin, installSkillsPlugin, skillsPluginPath } from "./skills-plugin.js";

describe("installSkillsPlugin", () => {
  test("adds the marketplace at the pinned tag, then installs the plugin", () => {
    assert.deepEqual(installSkillsPlugin, [
      "claude plugin marketplace add 'mattpocock/skills#v1.3.1'",
      "claude plugin install mattpocock-skills@mattpocock",
    ]);
  });
});

describe("skillsPluginPath", () => {
  test("finds the installed plugin among those listed", () => {
    const list = JSON.stringify([
      { id: "other@elsewhere", installPath: "/plugins/other" },
      { id: "mattpocock-skills@mattpocock", installPath: "/plugins/mattpocock-skills/1.3.1" },
    ]);

    assert.equal(skillsPluginPath(list), "/plugins/mattpocock-skills/1.3.1");
  });

  test("fails when the plugin isn't installed", () => {
    assert.throws(() => skillsPluginPath("[]"), /mattpocock-skills@mattpocock is not installed/);
  });
});

describe("checkSkillsPlugin", () => {
  test("reports the pinned version when every required skill is there", () => {
    const report = checkSkillsPlugin(manifest("1.3.1", allSkills));

    assert.equal(report, "skills plugin mattpocock-skills 1.3.1 (mattpocock/skills#v1.3.1) has tdd, code-review, codebase-design, pr");
  });

  test("fails naming each required skill that is absent", () => {
    const skills = allSkills.filter((path) => !path.endsWith("/pr") && !path.endsWith("/tdd"));

    assert.throws(() => checkSkillsPlugin(manifest("1.3.1", skills)), {
      message: "skills plugin mattpocock-skills 1.3.1 lacks the required skills tdd, pr",
    });
  });

  test("a skill only named in a longer path doesn't count", () => {
    const skills = [...allSkills.filter((path) => !path.endsWith("/pr")), "./skills/engineering/pr-draft"];

    assert.throws(() => checkSkillsPlugin(manifest("1.3.1", skills)), /lacks the required skills pr$/);
  });

  test("fails when the installed version isn't the pinned one", () => {
    assert.throws(() => checkSkillsPlugin(manifest("1.4.0", allSkills)), {
      message: "skills plugin mattpocock-skills is 1.4.0, not the pinned v1.3.1",
    });
  });
});

const allSkills = [
  "./skills/engineering/tdd",
  "./skills/engineering/triage",
  "./skills/engineering/codebase-design",
  "./skills/engineering/code-review",
  "./skills/engineering/pr",
];

function manifest(version: string, skills: readonly string[]): string {
  return JSON.stringify({ name: "mattpocock-skills", version, skills });
}
