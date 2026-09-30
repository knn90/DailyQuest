import { claudeCode, createSandbox } from "@ai-hero/sandcastle";
import { docker } from "@ai-hero/sandcastle/sandboxes/docker";
import { check, checkDocker, gh, hostGit, imageName, loadHostEnv, model, repo, repoRoot } from "./loop/host.js";

const branch = "sandcastle/smoke";

function deleteSmokeBranch() {
  if (hostGit("branch", "--list", branch).trim()) hostGit("branch", "-D", branch);
}

loadHostEnv();

const issue = gh("issue", "view", "171", "-R", repo, "--json", "number,title", "-q", '"#\\(.number) \\(.title)"').trim();
console.log(`Host gh: ${issue}`);

checkDocker();

const sandbox = await createSandbox({
  branch,
  cwd: repoRoot,
  sandbox: docker({ imageName }),
}).catch((error) => {
  deleteSmokeBranch();
  throw error;
});

try {
  const githubEnv = await sandbox.exec("printenv GH_TOKEN GITHUB_TOKEN");
  check(githubEnv.stdout.trim() === "", "container env has a GitHub token");

  const ghAuth = await sandbox.exec("gh auth status");
  check(ghAuth.exitCode !== 0, "container gh is authenticated");

  const result = await sandbox.run({
    agent: claudeCode(model),
    name: "smoke",
    logging: { type: "stdout" },
    prompt: [
      "Read CONTEXT.md and list the skills you have from the mattpocock-skills plugin.",
      "Reply with the first line of CONTEXT.md, then the number of those skills, then <promise>COMPLETE</promise>.",
      "Change no files.",
    ].join("\n"),
  });
  check(result.completionSignal !== undefined, "agent did not complete");
  check(result.commits.length === 0, "agent committed");
  console.log("Smoke passed");
} finally {
  await sandbox.close();
  deleteSmokeBranch();
}
