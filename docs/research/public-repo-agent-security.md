# Public repo + agent workflow: what can strangers do?

Research for [#378](https://github.com/knn90/DailyQuest/issues/378), map [#376](https://github.com/knn90/DailyQuest/issues/376). Read 2026-12-26.

Setup assumed: personal-account public repo, `issues: labeled` workflow, GitHub-hosted macOS runner, Claude Code agent implements, a separate step pushes and opens the PR, a human merges.

Claims are sourced. Lines marked **Inference** are my conclusion from the sources.

## Answer

- Strangers can't label, so they can't start a run. They can write text the agent reads.
- A labelled run has secrets, and a write token if the workflow grants one. Fork PRs get neither.
- Logs and artifacts are readable by any signed-in GitHub user. Masking is not a security boundary.
- Main risk: hostile text in an issue, linked issue or web page steers an agent that holds a Claude credential on a runner with open internet.
- Best single fix: **Settings → Features → Issues → Collaborators only**. Then no stranger authors or edits an issue.
- Subscription token: documented and supported in Actions. No public-repo exception found, for or against. A Workload Identity token is safer because it's short-lived.

## 1. Labels and issue edits

| Who | Can do | Source |
| --- | --- | --- |
| Stranger | Open issues and comment, unless restricted | [Interaction limits][limits] |
| Stranger | **Not** label. API: labels from users without push access are "silently dropped", on create and on update | [REST issues][rest-issues] |
| Stranger | **Not** label via URL. `?labels=` needs label permission, else 404 | [Creating an issue][create-issue] |
| Stranger | **Indirectly** label via an issue form or template that has a `labels:` key: they are "automatically added to issues created with this template" | [Form syntax][forms] |
| Issue author | Edit their own issue at any time, labelled or not | [REST: "Issue owners and users with push access or Triage role can edit an issue"][rest-issues] |
| Collaborator | Label, edit, push. Personal repos have only two levels: owner and collaborator | [Permission levels][perm] |

- **Time-of-check gap is real.** A stranger's issue can change after you read it and before (or while) the agent reads it. Edit history is visible, but the author can remove revisions ([editing][edit-issue], [history][edit-history]).
- Locking doesn't clearly help: docs say it limits comments; its effect on body edits is **not found** ([locking][lock]).
- Whether a form-applied label fires `labeled`: **not found**. Treat it as yes. Never put a trigger label in a template.
- If a write user authored the issue, only write users can edit it, so the gap closes for strangers.

## 2. Which runs get secrets and a write token

| Event | Stranger can cause it? | Secrets | `GITHUB_TOKEN` | Workflow file from |
| --- | --- | --- | --- | --- |
| `issues: labeled` | No (needs label right) | Yes | As granted in `permissions:` | Default branch |
| `issues: opened/edited` | **Yes** | Yes | As granted | Default branch |
| `issue_comment` | **Yes** | Yes | As granted | Default branch |
| `pull_request` from a fork | Yes, subject to approval | **No** | **Read-only** | PR merge commit |
| `pull_request` from a repo branch | No | Yes | As granted | PR merge commit |
| `pull_request_target` | Yes, but blocked by default in public repos | Yes | As granted | Default branch |

Sources: [events][events], [compromised runners][compromised], [`pull_request_target` guide][prt]. The default block has been enforced since 2 Dec 2026 ([changelog][wep-ga]).

What the gates add on a personal-account repo:

- **Environments**: available on public repos on the Free plan. Required reviewers hold the job, and it can't read environment secrets until approved. Up to 6 reviewers; "prevent self-review" is optional; the admin bypass can be turned off ([environments][env]). Only the owner can configure them on a personal repo ([manage][env-manage]).
- **Environment branch rule**: matched against `GITHUB_REF`, which for `issues` is the default branch. Limiting the environment to `main` stops workflows on other branches from reading its secrets ([environments][env], [events][events]).
- **Fork-PR approval**: three levels. The default only covers first-time contributors, and one merged typo fix removes it. Strictest: "all external contributors". It doesn't gate `pull_request_target` ([settings][actions-settings]). It protects against wasted compute, not secrets.
- **Actions policies**: repo-level allowlist of actors and events, targetable at one workflow file ([about][policies], [how][policies-how]). Enforced before the run, so it holds even if the workflow file is wrong.
- **PRs opened with `GITHUB_TOKEN`**: CI runs wait for a write user's approval. Labels set with `GITHUB_TOKEN` start **no** workflow ([GITHUB_TOKEN][token]). So a label set by one workflow can't chain to the next without an App token or PAT.
- **Agent PRs are repo branches, not forks.** Once you approve their CI, it can read repo-level secrets, using the workflow file in the PR. **Inference:** check `.github/` in the diff before approving, and keep no repo-level secrets.

## 3. Logs, artifacts, transcripts, screenshots

- **Who**: anyone with read access can view and download logs and artifacts; on a public repo a GitHub login is needed ([logs][logs], [log API][rest-runs], [artifacts][artifacts]).
- **Past runs**: going public also publishes existing Actions history and logs ([visibility][visibility]).
- **Retention**: 90 days by default, 1–90 on public repos; new runs only. Can be set per artifact ([settings][actions-settings]). Write users can delete logs sooner ([logs][logs]).
- **Masking**: exact-match and best effort: "automatic redaction is not guaranteed" ([secure use][secure-use]). It's "not a true security boundary"; a split secret gets through ([compromised runners][compromised]). Docs describe redaction for **logs** only. **Inference:** artifact contents, PR bodies and commits are not masked.
- **Caches**: anyone who can open a PR can read them ([caching][cache]). Never cache agent state.
- **Attachments**: files uploaded to issues or PRs in a public repo are readable without login ([attachments][attach]).

So for the agent:

- **Transcripts**: Claude Code stores them in plaintext under `~/.claude/projects/` ([data usage][data-usage]). They hold tool output and file reads. Anthropic's action hides full output by default for this reason, and warns that debug mode (`ACTIONS_STEP_DEBUG`) turns it on ([action security][action-sec]). **Treat a transcript as public the moment it's printed or uploaded.** Default: don't upload; print only status, verdict and test summary.
- **Loop logs** (`.sandcastle/logs/`): same rule. Handoff comments quote them, so trim them.
- **Screenshots**: public either way. Fine with fixture data; never with a real account or token on screen.
- **Private transcripts**: Actions has no private artifact on a public repo (**not found**). Options: encrypt to a key you hold before upload, or send to private storage from a job the agent doesn't share.

## 4. Prompt injection

Anthropic's guidance for this exact trigger: when a maintainer labels someone else's issue, "Claude still reads the body … so review it first" ([action security][action-sec]). GitHub names the same risk, including text a maintainer can't see ([GitHub on agent security][gh-agentic]).

| Path in | Today | Close it |
| --- | --- | --- |
| Issue body and title | Loop reads it from **any** author | Run only if the author has write access |
| Edit after labelling | Loop fetches the body live | Same author check; also refuse if the body differs from `github.event.issue.body` |
| Comments | Loop keeps `OWNER`/`COLLABORATOR` only | OK |
| **Linked issues** | Loop checks authors of comments but **not of the linked issue's body** ([source][loop-tracker]) | Same author check. Fix in `afk-loop` |
| Hidden text (HTML comments, invisible Unicode) | Passed through | Strip, or trust by author |
| Title/body used in shell | Risk if `${{ github.event.issue.title }}` sits in `run:` | Pass via `env:` ([script injection][script-inj]) |
| Repo files | Only merged code on `main` | Human review |
| Web pages, packages | Open | Egress allowlist, pinned dependencies |

`author_association` is a label, not a permission check: `COLLABORATOR` means "has been invited to collaborate" ([enum][assoc]). For a strict gate, read the user's actual permission ([API][perm-api]).

**What it can leak.** GitHub-hosted runners "currently allow unrestricted outbound network access"; a native egress firewall is on GitHub's roadmap ([roadmap][roadmap]). I found no release of it. macOS runners have passwordless `sudo` ([runners][runners]), and secrets a job references "can be harvested by a determined attacker" ([compromised runners][compromised]). So assume the agent can leak:

- the Claude credential it runs on (always reachable by it);
- any other secret or token **in the same job**, whichever step uses it;
- the job's `GITHUB_TOKEN` until the job ends. With `contents: write` it can push.

Source code isn't a loss; it's public.

**Consequence: "separate step" is not enough. Use a separate job** (**inference** from `sudo` plus secret harvesting). The agent job gets a read-only token and hands over a patch or git bundle; a publish job on a fresh runner pushes and opens the PR. The publish job must treat that bundle as untrusted: no building, no scripts from it.

**Egress limits today:**

- Claude Code's sandbox works on macOS and can deny unlisted hosts (`sandbox.network.strictAllowlist`, plus `allowUnsandboxedCommands: false`) ([setup][sandbox-setup]). Anthropic says it "isn't a security boundary" ([sandboxing][sandbox]). Whether `xcodebuild` and the simulator work inside it: **not found**; needs a prototype.
- GitHub's agent firewall relies on Docker and iptables ([gh-aw firewall][awf]). **Inference:** no use on a macOS runner.
- `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1` removes Claude credentials from commands' environment, but leaves `GITHUB_TOKEN`; process isolation is Linux-only ([env vars][env-vars]). Turn it on; don't rely on it.

## 5. Claude credential

**Is `CLAUDE_CODE_OAUTH_TOKEN` allowed in Actions?**

- **Supported: yes.** Anthropic documents it for CI ([authentication][cc-auth]), and names it as a repository secret for GitHub Actions on Pro, Max, Ultra, Team and Enterprise ([GitHub Actions][cc-gha]).
- **Terms**: consumer terms ban automated access except by API key "or where we otherwise explicitly permit it" ([consumer terms][consumer]). **Inference:** the CI docs are that permission. Not legal advice.
- **Limits**: plan limits "assume ordinary, individual usage", and Anthropic may enforce without notice ([legal][cc-legal]). You may not share credentials ([consumer terms][consumer]). Running it for your own work fits; strangers triggering runs on your plan would not (**inference**).
- **Public repo**: no rule for or against. **Not found.**
- **Billing**: `claude -p` still draws on plan limits; an announced change is paused. Max, Ultra and Team now include monthly API credits, usable through an API key ([support][sdk-plan]).

| | Subscription token | API key | Workload identity (WIF) |
| --- | --- | --- | --- |
| Stored secret | Yes | Yes | **None** |
| Life if leaked | Up to 1 year ([auth][cc-auth]) | Until expiry or revoked; expiry set at creation ([keys][api-keys]) | Minutes: rule lifetime, 600 s in the wizard ([WIF][wif]) |
| Damage if leaked | Burns your personal plan limits | Spend, up to the workspace cap ([workspaces][workspaces]) | Same cap, for minutes |
| Scoped to | Your account | One workspace, with a service account key | Repo, branch, event or environment ([WIF for Actions][wif-gha]) |
| Pays from | Plan | API credits | API credits |
| Works with the loop now | Yes, it requires this variable ([source][loop-host]) | Needs a loop change | Needs a loop change; tokens must refresh on long runs |

- Secret scanning's supported-pattern list includes both Anthropic API keys and OAuth tokens ([patterns][scan-patterns]). Turn on push protection too.
- Can a leaked `setup-token` be revoked on its own? **Not found.** Know the revoke steps before the first run.
- WIF pitfall: a rule that only matches the owner lets fork PR runs qualify. Pin repo + environment ([WIF for Actions][wif-gha]).
- WIF needs `id-token: write` in the agent job, so an injected agent could mint tokens until the job ends. Still far shorter than a year.

**Recommendation:** WIF in a dedicated workspace with a monthly spend cap. If staying on the subscription for cost, accept the leak risk knowingly: put the token in an approval-gated environment, run only write-authored issues, rotate it often.

## 6. Settings that close each gap

**Before going public**

| Setting | Value | Closes |
| --- | --- | --- |
| Features → Issues | **Collaborators only** ([docs][disable-issues]) | Stranger-authored issues |
| Features → Pull requests | Collaborators only, if you want no outside PRs ([docs][disable-prs]) | Fork-PR noise |
| Collaborators | Only people you'd let run the agent | Everyone with write can label and read secrets ([secure use][secure-use]) |
| Actions → Workflow permissions | **Read-only** default | Over-powered tokens |
| Actions → Allow Actions to create PRs | On, only if publishing with `GITHUB_TOKEN` | Publish job needs it |
| Actions → Fork PR approval | All external contributors | Compute abuse |
| Actions → Policies | Agent workflow: actor = owner (plus the EM's identity); event = `issues` | Wrong actor or event |
| Actions → Allowed actions | Selected only, SHA-pinned or lockfile | Hijacked third-party action |
| Actions → Retention | Short, e.g. 7 days | Old logs |
| Environment `agent` | Branch `main` only; holds the Claude credential; required reviewer; no admin bypass | Credential theft from other branches |
| Repo secrets | **None** | Agent-PR CI reading secrets |
| Ruleset on `main` | Require PR, block force-push | Direct push |
| Secret scanning + push protection | On | Leaked keys in agent commits |
| Actions history | Review or delete old runs | Published with the repo |

- Push rulesets (block paths such as `.github/**`) exist only for private/internal repos, and are disabled on going public ([rulesets][rulesets], [visibility][visibility]). Check paths in the publish job instead.
- Required reviewer note: if only you label and approve, leave "prevent self-review" off or you lock yourself out.

**Workflow shape**

```yaml
on:
  issues:
    types: [labeled]
permissions: {}
concurrency:
  group: agent-${{ github.event.issue.number }}
jobs:
  gate:            # ubuntu, no secrets
    # label name matches; sender AND issue author have write access;
    # live body == github.event.issue.body; output the checked text
    permissions: { issues: read }
  agent:           # macOS, runs untrusted-ish work
    needs: gate
    environment: agent
    permissions: { contents: read }   # + id-token: write for WIF
    # checkout with persist-credentials: false; no GH write token
    # output: patch/bundle + verdict, never the transcript
  publish:         # ubuntu, fresh runner, no Claude credential
    needs: agent
    permissions: { contents: write, pull-requests: write, issues: write }
    # reject changes to .github/, .claude/, .sandcastle/; scan for secrets;
    # push the branch, open the PR; never run the code
```

- `persist-credentials: false` matters: checkout otherwise leaves the token on disk for later commands ([checkout][checkout]).
- The agent must use the text the gate checked, not fetch the issue again.

**What this asks of `afk-loop`:** today one process runs the agent and also pushes, labels and comments with its GitHub token. Its Tart VM kept the two apart; that mode is going. On a hosted runner the split has to be by job.

## Not found

- Whether a template-applied label fires `issues: labeled`.
- Whether locking an issue stops its author editing the body.
- Any Anthropic rule on subscription tokens in **public** repos.
- How to revoke one `setup-token` token.
- Release date of GitHub's egress firewall, or whether it will cover personal accounts and macOS.
- Whether Xcode builds work inside Claude Code's sandbox.

[limits]: https://docs.github.com/en/communities/moderating-comments-and-conversations/limiting-interactions-in-your-repository
[rest-issues]: https://docs.github.com/en/rest/issues/issues
[create-issue]: https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/creating-an-issue
[forms]: https://docs.github.com/en/communities/using-templates-to-encourage-useful-issues-and-pull-requests/syntax-for-issue-forms
[perm]: https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/permission-levels-for-a-personal-account-repository
[perm-api]: https://docs.github.com/en/rest/collaborators/collaborators#get-repository-permissions-for-a-user
[edit-issue]: https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/editing-an-issue
[edit-history]: https://docs.github.com/en/communities/moderating-comments-and-conversations/tracking-changes-in-a-comment
[lock]: https://docs.github.com/en/communities/moderating-comments-and-conversations/locking-conversations
[events]: https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows
[compromised]: https://docs.github.com/en/actions/concepts/security/compromised-runners
[prt]: https://docs.github.com/en/actions/reference/security/securely-using-pull_request_target
[wep-ga]: https://github.blog/changelog/2026-09-17-workflow-execution-protections-in-github-actions-generally-available/
[env]: https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments
[env-manage]: https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments
[actions-settings]: https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/managing-github-actions-settings-for-a-repository
[policies]: https://docs.github.com/en/actions/concepts/about-actions-policies
[policies-how]: https://docs.github.com/en/actions/how-tos/administer/control-workflow-execution
[token]: https://docs.github.com/en/actions/concepts/security/github_token
[logs]: https://docs.github.com/en/actions/how-tos/monitor-workflows/use-workflow-run-logs
[rest-runs]: https://docs.github.com/en/rest/actions/workflow-runs#download-workflow-run-logs
[artifacts]: https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts
[visibility]: https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/managing-repository-settings/setting-repository-visibility
[secure-use]: https://docs.github.com/en/actions/reference/security/secure-use
[cache]: https://docs.github.com/en/actions/reference/workflows-and-actions/dependency-caching
[attach]: https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/attaching-files
[data-usage]: https://code.claude.com/docs/en/data-usage
[action-sec]: https://github.com/anthropics/claude-code-action/blob/main/docs/security.md
[gh-agentic]: https://github.blog/ai-and-ml/github-copilot/how-githubs-agentic-security-principles-make-our-ai-agents-as-secure-as-possible/
[loop-tracker]: https://github.com/knn90/afk-loop/blob/main/loop/github-tracker.ts
[loop-host]: https://github.com/knn90/afk-loop/blob/main/loop/host.ts
[script-inj]: https://docs.github.com/en/actions/concepts/security/script-injections
[assoc]: https://docs.github.com/en/graphql/reference/issues
[roadmap]: https://github.blog/news-insights/product-news/whats-coming-to-our-github-actions-2026-security-roadmap/
[runners]: https://docs.github.com/en/actions/reference/runners/github-hosted-runners
[sandbox]: https://code.claude.com/docs/en/sandboxing
[sandbox-setup]: https://code.claude.com/docs/en/sandbox-setup
[awf]: https://github.github.com/gh-aw-firewall/reference/security-architecture/
[env-vars]: https://code.claude.com/docs/en/env-vars
[cc-auth]: https://code.claude.com/docs/en/authentication
[cc-gha]: https://code.claude.com/docs/en/github-actions
[cc-legal]: https://code.claude.com/docs/en/legal-and-compliance
[consumer]: https://www.anthropic.com/legal/consumer-terms
[sdk-plan]: https://support.claude.com/en/articles/15036540-use-the-claude-agent-sdk-with-your-claude-plan
[api-keys]: https://platform.claude.com/docs/en/manage-claude/api-keys
[wif]: https://platform.claude.com/docs/en/manage-claude/workload-identity-federation
[wif-gha]: https://platform.claude.com/docs/en/manage-claude/wif-providers/github-actions
[workspaces]: https://platform.claude.com/docs/en/manage-claude/workspaces
[scan-patterns]: https://docs.github.com/en/code-security/reference/secret-security/supported-secret-scanning-patterns
[disable-issues]: https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/disabling-issues
[disable-prs]: https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/disabling-pull-requests
[rulesets]: https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets
[checkout]: https://github.com/actions/checkout#readme
