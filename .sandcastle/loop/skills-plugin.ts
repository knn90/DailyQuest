import { basename } from "node:path";
import { check } from "./host.js";
import { quote } from "./tart.js";

const source = "mattpocock/skills";
const tag = "v1.3.1";
const plugin = "mattpocock-skills";
const marketplace = "mattpocock";
const pluginId = `${plugin}@${marketplace}`;

export const requiredSkills = ["tdd", "code-review", "codebase-design", "pr"] as const;
export type RequiredSkill = (typeof requiredSkills)[number];

export function skill(name: RequiredSkill): string {
  return `${plugin}:${name}`;
}

export const installSkillsPlugin = [`claude plugin marketplace add ${quote(`${source}#${tag}`)}`, `claude plugin install ${pluginId}`];

export function skillsPluginPath(pluginList: string): string {
  const plugins: { id: string; installPath: string }[] = JSON.parse(pluginList);
  const installed = plugins.find((candidate) => candidate.id === pluginId);
  check(!!installed, `${pluginId} is not installed`);
  return installed.installPath;
}

export function checkSkillsPlugin(manifestJson: string): string {
  const manifest: { version: string; skills?: string[] } = JSON.parse(manifestJson);
  check(`v${manifest.version}` === tag, `skills plugin ${plugin} is ${manifest.version}, not the pinned ${tag}`);
  const present = new Set((manifest.skills ?? []).map((path) => basename(path)));
  const missing = requiredSkills.filter((name) => !present.has(name));
  check(missing.length === 0, `skills plugin ${plugin} ${manifest.version} lacks the required skills ${missing.join(", ")}`);
  return `skills plugin ${plugin} ${manifest.version} (${source}#${tag}) has ${requiredSkills.join(", ")}`;
}
