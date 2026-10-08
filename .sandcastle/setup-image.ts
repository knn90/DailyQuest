import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import loop from "./loop.config.js";
import { check, hostGit } from "./loop/host.js";
import { boot, copyIn, deleteVm, guestExec, guestRepo, quote, repoExec, shutDown, tart } from "./loop/tart.js";
import { platformsPresent, presentInSandbox } from "./loop/platforms.js";
import { checkSkillsPlugin, installSkillsPlugin, skillsPluginPath } from "./loop/skills-plugin.js";
import { routedTestRun } from "./loop/test-run.js";

const { image } = loop;
const baseVm = loop.vms.base;
const guestBundle = "/tmp/repo.bundle";
const minClaudeCodePatch = 280;
const provision = [
  "brew update --quiet && brew upgrade --cask claude-code",
  `claude --version | awk -F. '{ print; if ($1 < 2 || ($1 == 2 && $2 == 1 && $3 < ${minClaudeCodePatch})) exit 1 }'`,
  ...installSkillsPlugin,
  ...image.provision,
  "! gh auth status",
];

async function guest(script: string, onLine: (line: string) => void = console.log) {
  console.log(`$ ${script}`);
  const result = await guestExec(baseVm, script, { onLine });
  check(result.exitCode === 0, `${script} failed in ${baseVm}: ${result.stderr}`);
  return result.stdout;
}

async function checkSkills() {
  const installPath = skillsPluginPath(await guest("claude plugin list --json", () => {}));
  console.log(checkSkillsPlugin(await guest(`cat ${quote(`${installPath}/.claude-plugin/plugin.json`)}`, () => {})));
}

async function copyRepoIn() {
  const bundleDir = mkdtempSync(join(tmpdir(), `${loop.name}-bundle-`));
  try {
    hostGit("bundle", "create", "--quiet", `${bundleDir}/repo.bundle`, "HEAD");
    await copyIn(baseVm, `${bundleDir}/repo.bundle`, guestBundle);
  } finally {
    rmSync(bundleDir, { recursive: true });
  }
  await guest(`rm -rf ${quote(guestRepo)} && git clone --quiet ${guestBundle} ${quote(guestRepo)} && rm ${guestBundle}`);
}

deleteVm(baseVm);
console.log(`Cloning ${image.source}`);
tart("clone", image.source, baseVm);
try {
  tart("set", baseVm, "--cpu", String(image.cpus), "--memory", String(image.memoryMb));
  await boot(baseVm);
  for (const step of provision) await guest(step);
  await checkSkills();

  await copyRepoIn();
  const repo = repoExec(baseVm);
  const platforms = await platformsPresent(loop.platforms, presentInSandbox(repo));
  for (const { name, presentWhen } of loop.platforms.filter((platform) => !platforms.includes(platform))) {
    console.log(`No ${presentWhen} on the branch: ${name} pre-warm skipped`);
  }
  const warmUp = await routedTestRun.run(repo, "base-image", platforms);
  check(warmUp.passed, `pre-warm Test run failed:\n${warmUp.log}`);
  await guest(`rm -rf ${quote(guestRepo)}`);

  await shutDown(baseVm);
} catch (error) {
  deleteVm(baseVm);
  throw error;
}
console.log(`Base VM ${baseVm} ready`);
