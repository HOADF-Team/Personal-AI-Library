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


## Repository-wide high-impact action approval — 2026-12-01

PR #52 applied a common high-impact action approval section to all 32 Skills and the root `AGENTS.md`.

### Policy coverage verified

- The rule requires separate, explicit confirmation immediately before deletion, bulk or irreversible changes, publication or external sending, role/permission changes, financial operations, and paid-resource consumption.
- Confirmation must identify the exact target or recipient, environment, scope, content or amount, and material consequences.
- A dry-run or preview is required when available. Material changes to the target or impact require renewed approval.
- Without approval, the Skill must stop and offer a read-only check or draft instead.
- All 32 `skills/*/SKILL.md` files were checked on `main`; each contains the shared approval section. Root `AGENTS.md` also contains the policy.
- PR #52's six required CI contexts passed, and post-merge validation on commit `b3db40babea3edc7d142542075db1069abfd3de8` completed successfully.

### Verification boundary

This is an instruction-level control, not a technical authorization layer. It does not change OAuth scopes, API permissions, provider-side policies, or host confirmation enforcement. No live publications, external sends, payments, production changes, permission changes, or destructive operations were executed. Passing CI validates repository content and tests; it does not prove that every model will always follow the policy.

## Release gate hardening — 2026-12-01

PR #53 extends the future release-tag workflow beyond the initial tag-shape checks:

- Accepts canonical `vMAJOR.MINOR.PATCH` only (no leading zeroes).
- Requires an annotated tag whose target commit is exactly the checked-out commit and whose version matches `VERSION`.
- Requires the tagged commit to be an ancestor of the current `main` branch.
- Retrieves all pages of check runs for the exact tagged commit and requires the latest run for each of the six required contexts to be completed successfully.
- Matches each check run to GitHub Actions integration ID `15368`, as specified by the active repository ruleset `Protect main`.

The active `Protect main` ruleset was read directly. It applies to the default branch, requires pull requests and these six status-check contexts with integration ID `15368`, and blocks branch deletion and non-fast-forward updates.

### Remaining release limitations

- The release workflow runs after a `v*` tag is pushed. It can fail validation but cannot prevent tag creation.
- The active ruleset applies to `main`, not release tags. No tag-specific immutability rule has been verified; the three existing published tags remain lightweight and were not rewritten.
- The new tag-event workflow has not yet been exercised because no new release tag has been created. PR CI validates repository changes, not the tag-push execution path.
- The workflow does not create GitHub Releases, publish assets, or provide cryptographic provenance for generated source archives.
- If the active branch ruleset's required contexts or integration ID change, the workflow's explicit allowlist must be updated to remain aligned.
