import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { baseVm, check, hostGit } from "./loop/host.js";
import { boot, copyIn, deleteVm, guestExec, guestRepo, quote, repoExec, shutDown, tart } from "./loop/tart.js";
import { xcodeTestRun } from "./loop/xcode-test-run.js";

const cirrusImage = "ghcr.io/cirruslabs/macos-tahoe-xcode:26.4";
const cpus = "6";
const memoryMb = "8192";
const guestBundle = "/tmp/repo.bundle";
const minClaudeCodePatch = 280;
const provision = [
  "brew update --quiet && brew upgrade --cask claude-code",
  `claude --version | awk -F. '{ print; if ($1 < 2 || ($1 == 2 && $2 == 1 && $3 < ${minClaudeCodePatch})) exit 1 }'`,
  "claude plugin marketplace add mattpocock/skills",
  "claude plugin install mattpocock-skills@mattpocock",
  "xcodebuild -version",
  "! gh auth status",
];

async function guest(script: string) {
  console.log(`$ ${script}`);
  const result = await guestExec(baseVm, script, { onLine: console.log });
  check(result.exitCode === 0, `${script} failed in ${baseVm}: ${result.stderr}`);
}

async function copyRepoIn() {
  const bundleDir = mkdtempSync(join(tmpdir(), "dailyquest-bundle-"));
  try {
    hostGit("bundle", "create", "--quiet", `${bundleDir}/repo.bundle`, "HEAD");
    await copyIn(baseVm, `${bundleDir}/repo.bundle`, guestBundle);
  } finally {
    rmSync(bundleDir, { recursive: true });
  }
  await guest(`rm -rf ${quote(guestRepo)} && git clone --quiet ${guestBundle} ${quote(guestRepo)} && rm ${guestBundle}`);
}

deleteVm(baseVm);
console.log(`Cloning ${cirrusImage} (first time: a 68 GB pull)`);
tart("clone", cirrusImage, baseVm);
try {
  tart("set", baseVm, "--cpu", cpus, "--memory", memoryMb);
  await boot(baseVm);
  for (const step of provision) await guest(step);

  await copyRepoIn();
  const warmUp = await xcodeTestRun.run(repoExec(baseVm), "base-image");
  check(warmUp.passed, `pre-warm Test run failed:\n${warmUp.log}`);
  await guest(`rm -rf ${quote(guestRepo)}`);

  await shutDown(baseVm);
} catch (error) {
  deleteVm(baseVm);
  throw error;
}
console.log(`Base VM ${baseVm} ready`);
