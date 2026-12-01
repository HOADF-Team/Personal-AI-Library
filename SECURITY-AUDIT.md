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
- The active repository ruleset `Protect main` applies only to the default branch. It requires PRs and six status checks, and blocks branch deletion/non-fast-forward updates; it does not protect release tags. The current tool connection can read rulesets but does not expose a create/update ruleset action, so tag immutability has not been configured or verified.
- The CI run on that exact commit ([run 46497720249](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46497720249)) completed all six jobs successfully: Python 3.9, 3.12, 3.14, Windows validation, PowerShell 5.1 and PowerShell 7.
- The `v0.2.0` release has no separately uploaded assets. GitHub provides generated source archives, but no independent cryptographic signature or provenance for those archives has been verified. Release archive authenticity therefore remains not independently established.
- Do not rewrite or move the published tag as part of this documentation correction. Any future release should follow the annotated-tag procedure and verify the exact tag commit before publication.
- PR #46 adds `.github/workflows/release-tag-check.yml` for future `v*` tag pushes. It rejects lightweight tags, non-`vMAJOR.MINOR.PATCH` names, tag/checkout commit mismatches and a tag that does not match `VERSION`. The workflow does not rewrite existing tags, publish releases, verify pre-tag CI status or cryptographically attest release archives; it has not yet been exercised because no new release tag has been created.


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
- PR #43 adds a shared high-impact action gate: deletion, bulk changes, irreversible overwrite, publication/external sending, permission changes, financial operations and paid resource consumption require separate, immediate approval for the exact target, environment, scope and consequences. A dry-run or preview should be shown when available.

### Verification boundary

- PR #38 added the connector Skills; PR #43 added the shared high-impact confirmation rule. Their repository validation and test workflows passed.
- This was a documentation and policy review, not a live integration test. No external connector accounts, production services, real data writes, invitations, publications, payments or destructive operations were exercised.
- Skill instructions guide an agent but do not technically enforce a connector's OAuth scopes, account permissions, provider-side policies or host-level confirmation controls. Those remain independent enforcement boundaries.
- Passing repository CI confirms the repository checks only; it does not prove that a model will always follow the instructions or that every provider API behaves as documented.


## Cross-Skill approval and release-gate follow-up — 2026-12-01

### High-impact action approval

- PR #52 added the same high-impact action confirmation section to all 32 current `skills/*/SKILL.md` files and to the root `AGENTS.md`.
- The rule requires separate, immediate confirmation before deletion, bulk or irreversible changes, publication or external sending, permission/role changes, financial operations, and paid resource consumption.
- Confirmation must identify the exact target or recipient, environment, scope, content or amount, and material consequences. If a preview or dry-run is available, show it first. A materially changed target or impact requires renewed approval.
- A follow-up file-by-file check found the section present in all 32 Skills, with identical wording; no Skill was missing the rule.
- PR #52 validation passed on the PR head, and post-merge validation run [46652553985](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46652553985) completed successfully.
- This remains an instruction-level control. It does not technically enforce provider-side OAuth scopes, account permissions, or host confirmation UI.

### Release tag gate

- PR #46 introduced the annotated-tag and VERSION validation workflow. PR #53 extended it to require that the tagged commit is already an ancestor of `main`, and that the latest check run for each of the six required contexts succeeded on that exact commit.
- The six contexts and GitHub Actions integration ID `15368` were compared against the active `Protect main` ruleset. The workflow filters checks by that integration ID and reads all pages of the Checks API to avoid missing reruns beyond the first page.
- The gate enforces canonical `vMAJOR.MINOR.PATCH` tag names without leading zeroes, annotated tag objects, tag-to-checkout commit identity, and equality with the repository `VERSION`.
- PR #53 passed all six required PR checks. Its merge commit is `dfdd449c2165b5e03b8e9f74397c2a38e9a5c20c`; GitHub reports its signature as verified. Post-merge validation run [46652947887](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46652947887) completed successfully.
- The tag-push event path has not been exercised because no new release tag was created. PR CI and post-merge CI validate the repository changes, not the actual tag-event execution.
- The workflow does not make tag refs immutable or prevent their deletion/force-update. The active ruleset protects only the default branch. Tag protection still requires a separately configured repository ruleset and administrative access.
- Existing published tags `v0.1.0`, `v0.1.1`, and `v0.2.0` remain lightweight and were not modified. Release archive cryptographic authenticity remains unverified.
