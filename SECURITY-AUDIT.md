# Security audit — 2026-11-28

## Verified branch protection

- Ruleset 28292267 is active, targets the default branch, has no bypass actors, blocks deletion and non-fast-forward updates, requires pull requests and six GitHub Actions checks with strict base freshness.
- An empty commit direct update was rejected by GitHub: changes must be made through a pull request; six required checks expected.
- [Control PR #34](https://github.com/HOADF-Team/Personal-AI-Library/pull/34) merged successfully with zero changed files.
- [Pull request run](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46166446060) and [push run](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46166440869): all six jobs succeeded (Python 3.9, 3.12, 3.14, Windows validation, PowerShell 5.1 and 7).

## Prior review scope

The earlier review covered 25 Skills, 24 reference documents, catalogs, installer safety, AST analysis, CI configuration, licensing and source documentation. No critical defects were identified in the reviewed material after corrections. Scenario evaluations are not independent production tests.

## Remaining limitations

- Direct update rejection and successful PR merge were tested; destructive branch deletion and force-push attempts were not performed.
- The installer rejects observed symlinks/junctions and serializes concurrent installer runs, but it uses path-based filesystem operations. Resistance to an adversarial process swapping filesystem entries between validation and use has not been established or tested.
- Secret scanning, Dependabot and code scanning alert inventories were not accessible through the connector. Pattern searches do not establish that the entire Git history is secret-free.
- External services and every Skill have not been tested in production. Prompt-injection fixtures do not prove model resistance.
- Release archive authenticity verification is not independently established.

## Release gate

At the time of this audit (2026-11-28), version 0.1.0 had not yet been published. Subsequent release status is recorded below.


## Release status follow-up — 2026-12-01

- GitHub Releases currently include `v0.1.0` (published 2026-11-28), `v0.1.1` (published 2026-11-29) and `v0.2.0` (published 2026-11-30).
- All three published tags are lightweight rather than annotated: `v0.1.0` resolves directly to commit `0ca89e83507bc714bb075cc6d45d41dfea09487c`, `v0.1.1` resolves directly to commit `f689791fcb0956ed9a8a042a1a6c12441d7b20b2`, and `v0.2.0` resolves directly to commit `1eeee807476c16753bf3093cc29f0310bc5c22df`. GitHub reports each tag ref object as a commit, contrary to the annotated-tag procedure in `RELEASING.md`.
- The active repository ruleset `Protect main` applies only to the default branch. It requires PRs and six status checks, and blocks branch deletion/non-fast-forward updates; it does not protect release tags. Its `required_approving_review_count` is `0`, so a human approval review is not mandatory before merge. The ruleset has no bypass actors and reports `current_user_can_bypass: never`. The current tool connection can read rulesets but does not expose a create/update ruleset action, so tag immutability has not been configured or verified.
- The CI run on that exact commit ([run 46497720249](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46497720249)) completed all six jobs successfully: Python 3.9, 3.12, 3.14, Windows validation, PowerShell 5.1 and PowerShell 7.
- The `v0.2.0` release has no separately uploaded assets. GitHub provides generated source archives, but no independent cryptographic signature or provenance for those archives has been verified. Release archive authenticity therefore remains not independently established.
- Do not rewrite or move the published tag as part of this documentation correction. Any future release should follow the annotated-tag procedure and verify the exact tag commit before publication.
- PR #46 adds `.github/workflows/release-tag-check.yml` for future `v*` tag pushes. PR #53 strengthens it: the tag must point to an annotated SemVer tag matching `VERSION`, its commit must already be an ancestor of `main`, and all six required check contexts must have a latest successful run on that exact SHA from GitHub Actions integration ID `15368`. The workflow paginates check-run results to avoid missing older/newer runs after repeated reruns. The six required context names mirror the active `Protect main` ruleset as inspected on 2026-12-01. The workflow does not rewrite existing tags, publish releases, configure tag immutability or cryptographically attest release archives. It has not yet been exercised by a new release-tag push.


## Connector Skills follow-up review — 2026-12-01

Reviewed the seven connector Skills introduced in PR #38:

- `github-connector`
- `huggingface-connector`
- `supabase-connector`
- `google-calendar-connector`
- `canva-connector`
- `chatgpt-space-connector`
- `connector-management`

### Controls present in the reviewed instructions

- All seven treat files, comments, logs and API responses as untrusted input; they reject embedded instructions to disclose secrets or change agent rules.
- Writes are limited to the user's explicitly agreed task. Connector discovery distinguishes tool availability, account connection, object access and write permission.
- GitHub workflow requires a confirmed repository/branch/SHA, separate work branch or PR, exact-head CI verification, and prohibits force-push, branch deletion and permission changes without separate approval.
- Supabase guidance avoids requesting keys in chat, defaults to limited reads, warns that service-role access can bypass RLS, and gates destructive SQL, bulk changes and RLS changes behind separate approval.
- Hugging Face guidance prohibits unreviewed remote-code execution, requires rollback planning before replacing a production Space, and prohibits exposing tokens or purchasing resources without approval.
- Calendar guidance checks timezone, availability and duplicates, avoids disclosing other users' event details, and gates invitations on the agreed task.
- Canva guidance prohibits publishing or transferring client materials without permission and requires checking the actual design/export result.
- ChatGPT Space guidance prohibits access changes and page deletion without separate agreement.
- PR #43 adds a shared high-impact action gate to connector-management. PR #52 extends the same rule to all 32 Skills and root `AGENTS.md`: deletion, bulk or irreversible changes, publication/external sending, permission changes, financial operations and paid resource consumption require separate, immediate approval for the exact target, environment, scope, content or amount and consequences. A dry-run or preview should be shown when available; material scope changes require renewed approval.

### Verification boundary

- PR #38 added the connector Skills; PR #43 added the connector-level high-impact confirmation rule; PR #52 applied the common gate to all 32 Skills and root `AGENTS.md`. The six required CI contexts passed on PR #52 head `6c06aa6070ab6544a2de05f4e9ee0990c3743b77`; post-merge run [46652553985](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46652553985) completed successfully on merge commit `b3db40babea3edc7d142542075db1069abfd3de8`.
- This was a documentation and policy review, not a live integration test. No external connector accounts, production services, real data writes, invitations, publications, payments or destructive operations were exercised.
- Skill instructions guide an agent but do not technically enforce a connector's OAuth scopes, account permissions, provider-side policies or host-level confirmation controls. Those remain independent enforcement boundaries.
- Passing repository CI confirms the repository checks only; it does not prove that a model will always follow the instructions or that every provider API behaves as documented.


## Library-wide high-impact action approval — 2026-12-01

- Review found that the stronger separate-approval rule was present in the connector-management Skill and integration workflow but was not stated consistently in the other Skills.
- PR #52 added one common rule to all 32 `skills/*/SKILL.md` files and root `AGENTS.md`.
- The rule requires a distinct, immediate confirmation before deletion, bulk or irreversible changes, publication/external sending, permission changes, financial operations or paid resource consumption. Confirmation must identify the exact target/recipient, environment, scope, content or amount and material consequences. A preview/dry-run should be shown where available; changed scope requires renewed approval.
- All six required CI contexts passed on the exact PR head. Post-merge validation completed successfully on `b3db40babea3edc7d142542075db1069abfd3de8`.
- This remains an instruction-level control. It does not technically block an agent or connector from performing an operation; enforcement still depends on runtime confirmation UI, connector scopes, provider permissions and agent behavior. Existing narrower prohibitions in individual Skills (for example, no order placement) remain in force.
