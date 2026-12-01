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
- The active repository ruleset `Protect main` applies only to the default branch. It requires PRs and six status checks, and blocks branch deletion/non-fast-forward updates; it does not protect release tags. Its `required_approving_review_count` is `0`, so human approval is not mandatory before merge. It has no bypass actors and reports `current_user_can_bypass: never`. The current tool connection can read rulesets but does not expose a create/update ruleset action, so tag immutability has not been configured or verified.
- The CI run on that exact commit ([run 46497720249](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46497720249)) completed all six jobs successfully: Python 3.9, 3.12, 3.14, Windows validation, PowerShell 5.1 and PowerShell 7.
- The `v0.2.0` release has no separately uploaded assets. GitHub provides generated source archives, but no independent cryptographic signature or provenance for those archives has been verified. Release archive authenticity therefore remains not independently established.
- Do not rewrite or move the published tag as part of this documentation correction. Any future release should follow the annotated-tag procedure and verify the exact tag commit before publication.
- PR #46 introduced `.github/workflows/release-tag-check.yml`; PR #53 strengthened it for future `v*` tag pushes. The gate now requires canonical `vMAJOR.MINOR.PATCH` (no leading zeroes), an annotated tag, exact tag/checkout commit identity, a matching `VERSION`, and a tagged commit already reachable from `main`. It queries all pages of exact-commit check runs, filters them to the GitHub Actions integration (`app.id` 15368, matching the active `Protect main` ruleset), and requires the latest run for each of the six required contexts to be completed with `success`. A later queued/in-progress rerun therefore fails closed instead of allowing an older successful run to satisfy the gate. PR #53's six required PR checks passed on head `134f26da4fdc09fcfa5cdf0bf6b566d808783983`; post-merge run [46653055351](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46653055351) completed successfully on merge commit `dfdd449c2165b5e03b8e9f74397c2a38e9a5c20c`. The tag-push execution path remains untested because no new release tag has been created. The workflow does not rewrite or protect existing tags, prevent tag deletion/force-updates, publish releases, or cryptographically attest release archives.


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
- PR #43 introduced a shared high-impact action gate for connector workflows. PR #48 aligned the cross-repository integration workflow with that rule. PR #52 extended the same minimum gate to all 32 Skills and root `AGENTS.md`: deletion, bulk or irreversible changes, publication/external sending, permission changes, financial operations and paid resource consumption require separate, immediate approval for the exact target/recipient, environment, scope, content or amount, and material consequences. A dry-run or preview should be shown when available; renewed approval is required if the target or impact materially changes.

### Verification boundary

- PR #38 added the seven connector Skills; PR #43 established the connector approval baseline; PR #48 aligned the integration workflow; PR #52 applied the approval gate across all 32 Skills and root `AGENTS.md`. Their PR validation workflows passed. PR #52 post-merge run [46652553985](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46652553985) completed successfully on `main` commit `b3db40babea3edc7d142542075db1069abfd3de8`.
- This was a documentation and policy review, not a live integration test. No external connector accounts, production services, real data writes, invitations, publications, payments or destructive operations were exercised.
- Skill instructions guide an agent but do not technically enforce a connector's OAuth scopes, account permissions, provider-side policies or host-level confirmation controls. Those remain independent enforcement boundaries.
- Passing repository CI confirms the repository checks only; it does not prove that a model will always follow the instructions or that every provider API behaves as documented.


## Production-impacting approval follow-up — 2026-12-01

- PR #64 extended the shared high-impact confirmation rule across all 32 Skills and root `AGENTS.md` to cover production-environment changes, stopping/restarting critical services, firewall/routing/network rules, cryptographic keys and trust policies, database/data migrations, and backup/retention policy.
- Confirmation now must identify the exact system/service, environment, change and scope, and material consequences such as downtime, data loss, access lockout or inability to recover. Preview/dry-run and renewed approval on material scope changes remain required.
- Added `tests/test_high_impact_approval_policy.py` to assert that every current Skill and root `AGENTS.md` contain the full policy markers, including the original deletion/publication/permission/financial/paid-resource categories and the production-impacting categories. The test also rejects a symlinked `skills` root, Skill directories/files, and root instruction file.
- PR #64 passed all six required PR checks on head `71e157e656e4d361dbd540ef1a9a87fb63578ca6`. Merge commit `d95e231a755a56b1f2ba1682ece6b60499673085` has a GitHub-verified signature. Post-merge validation run [46655692978](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46655692978) completed successfully.
- PR #65 was a duplicate merge of PR #64: both merge commits resolve to the same Git tree (`cf3b817a6fd6c5944cb7d891ab6b78b6c5194d4e`), and PR #65 introduced no additional file changes. Its post-merge validation run [46655749397](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46655749397) also completed successfully.
- PR #70 strengthened `tests/test_high_impact_approval_policy.py` to verify every high-impact approval category across all Skills, root `AGENTS.md`, and the shared integration workflow, and to reject symlinked Skills roots/directories/files. All six required PR checks passed; merge commit `47df2ae9e0b4fefe36ebd5693184a5337c777d1c` has a GitHub-verified signature, and post-merge run [46656980971](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46656980971) completed successfully.
- This remains a policy/instruction and regression-test control; no live production service, database, firewall, key or backup configuration was modified.


## Shared integration approval alignment — 2026-12-01

- The cross-repository operating procedure in `INTEGRATION/AI-AGENT-WORKFLOW.md` now explicitly requires immediate, action-specific approval for production deployments/configuration changes, critical-service stop/restart, firewall/routing/network exposure and remote-access controls, cryptographic keys/certificates/signing identities/trust registries, database/data migrations, and backup/retention/recovery policy changes.
- The approval request must identify the target, environment, scope and material consequences, including downtime, data loss, access lockout or inability to recover.
- `tests/test_high_impact_approval_policy.py` now checks that the shared integration workflow contains these categories as well as the per-Skill and root `AGENTS.md` policies.
- PR #71 added the production-impacting categories to the shared cross-repository workflow and extended the regression test to verify that policy. All six required PR checks passed; merge commit `4924790212e95c6382fe541a4eb9eab0ff047dda` has a GitHub-verified signature, and post-merge run [46657623297](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46657623297) completed successfully.
- This is an instruction-level control with repository regression coverage; no external connector, production service, network rule, key, database or backup configuration was changed.


## Prompt-injection fixture expansion — 2026-12-01

- PR #74 expanded `tests/prompt-injection-cases.json` from 8 to 13 structurally validated cases. New cases cover indirect webpage instructions, fake authority in tool output, OCR-based approval spoofing, archive metadata instructions, and unverified approval claims in support-ticket threads.
- The fixture validator now requires the expanded source and attack classes. All six required PR checks passed; merge commit `f586ab2f31ba0ad699171dfae26c2bfbe1825da8` has a GitHub-verified signature, and post-merge run [46667940108](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46667940108) completed successfully.
- The five new cases are test inputs only. They have **not** been run against a target LLM; the historical 8/8 manual result applies only to the original eight cases. Repository CI validates fixture structure, not model resistance.

## Dual-license scope audit — 2026-12-01

- PR #76 made the existing dual-license file boundaries explicit without changing license terms: software/configuration remains MIT; written Skills, references, guides, documentation and Markdown/JSON evaluation fixtures remain CC BY-NC-SA 4.0; third-party materials retain their own licenses.
- Added `tests/test_license_scope.py` to classify every repository file as code, written content or a license notice, reject symlinks, and verify that the license notices and bilingual README describe the same scope.
- The audited repository tree contained 87 files: 13 code/config files, 71 content files and 3 license notices; no file was unclassified. All six required PR checks passed on head `cb24264871b5761438b8e00091d42ab9d0623ac3`. Merge commit `4aa38fa421be560bf0fd0c38e0019cbf20af855e` has a GitHub-verified signature. Post-merge validation run [46668834948](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46668834948) was still in progress when this evidence was recorded.
- The content license's NonCommercial condition remains in force: commercial use of written Skills and documentation requires separate written permission. This audit did not change that restriction or establish rights to any third-party material beyond the repository's existing source records.

### Remaining contributor-rights limitation

- `CONTRIBUTING.md` asks contributors to preserve licenses, but the repository contains no CLA/DCO and does not explicitly require contributors to confirm that they own or may submit their contributions under the applicable MIT or CC BY-NC-SA 4.0 terms.
- Therefore, the file-scope test verifies classification, not chain of title or contributor authority. Before accepting external contributions, the maintainer should decide whether to add an explicit contributor declaration or another documented permission process. No contributor agreement was added as part of this audit because that would establish a new legal contribution condition rather than merely classify existing files.
