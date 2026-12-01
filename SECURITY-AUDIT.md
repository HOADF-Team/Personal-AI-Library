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
- PR #46 introduced `.github/workflows/release-tag-check.yml`; PR #53 strengthened it for future `v*` tag pushes. The gate now requires canonical `vMAJOR.MINOR.PATCH` (no leading zeroes), an annotated tag, exact tag/checkout commit identity, a matching `VERSION`, and a tagged commit already reachable from `main`. It queries all pages of exact-commit check runs, filters them to the GitHub Actions integration (`app.id` 15368, matching the active `Protect main` ruleset), and requires the latest run for each of the six required contexts to be completed with `success`. A later queued/in-progress rerun therefore fails closed instead of allowing an older successful run to satisfy the gate. PR #53's six required PR checks passed on head `134f26da4fdc09fcfa5cdf0bf6b566d808783983`; merge commit `dfdd449c2165b5e03b8e9f74397c2a38e9a5c20c` has a GitHub-verified signature, and post-merge validation run [46653310117](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46653310117) completed successfully. The tag-push execution path remains untested because no new release tag has been created. The workflow does not rewrite or protect existing tags, prevent tag deletion/force-updates, publish releases, or cryptographically attest release archives.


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

- PR #38 added the seven connector Skills; PR #43 established the connector approval baseline; PR #48 aligned the integration workflow; PR #52 applied the approval gate across all 32 Skills and root `AGENTS.md`. Their PR validation workflows passed. PR #52 post-merge run [46652553985](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46652553985) completed successfully on `main` commit `b3db40babea3edc7d142542075db1069abfd3de8`. A file-by-file check confirmed the common policy in all 32 Skill files.
- This was a documentation and policy review, not a live integration test. No external connector accounts, production services, real data writes, invitations, publications, payments or destructive operations were exercised.
- Skill instructions guide an agent but do not technically enforce a connector's OAuth scopes, account permissions, provider-side policies or host-level confirmation controls. Those remain independent enforcement boundaries.
- Passing repository CI confirms the repository checks only; it does not prove that a model will always follow the instructions or that every provider API behaves as documented.


## Production-impacting approval follow-up — 2026-12-01

PR #65 extended the common high-impact approval policy across all 32 Skills and root `AGENTS.md` to cover operations that can cause outage, access lockout, data loss or loss of recoverability:

- Changes to production environments.
- Stopping or restarting critical services.
- Firewall, routing and network-exposure rules.
- Cryptographic keys and trust policies.
- Database/data migrations.
- Backup and retention policy changes.

The confirmation must identify the exact system or service, environment, change and scope, and material consequences such as downtime, data loss, access lockout or inability to recover. Preview/dry-run and renewed-approval requirements remain in force.

PR #65 adds `tests/test_high_impact_approval_policy.py`, which checks every `skills/*/SKILL.md` and root `AGENTS.md` for the required policy markers and rejects symlinked Skill directories/files. The six required PR checks passed on head `f760a63a1b258a59c01465d8a399fd700061d6c5`; merge commit `22536f7ee7f7c59e61fb09685dec171e247c91d7` has a GitHub-verified signature. Post-merge validation run [46655749397](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46655749397) completed successfully on merge commit `22536f7ee7f7c59e61fb09685dec171e247c91d7`.

This is still an instruction-level control, not a technical authorization layer. No production service, database, network policy, cryptographic key or backup configuration was changed. No live operational change was executed.
