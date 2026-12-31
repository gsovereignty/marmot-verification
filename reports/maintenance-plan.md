# Maintenance plan, ownership and handover — SUPERSEDED / HISTORICAL RECORD

> **SUPERSEDED / HISTORICAL — NOT CURRENT EVIDENCE.** This is a legacy v1 milestone
> record kept for history only. Evidence classes and statuses printed below
> (`model-checked-bounded`, `proved-under-assumptions`, `implementation-tested`,
> "active", "pass") describe the retired v1 claim register: the legacy claims are
> `status: deprecated` (0 active) in `claims/claims/*.yaml`, the cited `evidence/`
> directory is gitignored and absent from clean checkouts, TLC/Apalache/Lean/Tamarin
> runs are not part of `scripts/verify_all.py`, and no implementation adapter is
> exercised by this repository (the conformance suite is a reference-oracle
> self-test). Nothing in this file is current assurance or implementation
> conformance evidence. Current status: `spec/claims.yaml`,
> `reports/coverage-report.md` and `audit-remediation.md`.

Date: 2026-12-30 (UTC). Resolves T6.1-T6.4/T6.6. The plan is active for local operations; external GitHub enablement/notifications are maintainer actions.

## Ownership and continuity

- Canonical `CODEOWNERS` assigns owner + reviewer for every claim, model/config/property, contract, conformance artifact, security theory, Lean proof, conformance adapter report, workflow and maintenance lane. `.github/CODEOWNERS` is synced via `python3 scripts/sync_codeowners.py --check` (currently in sync).
- Roles: `formal-lead` (program/claims/CI oversight), `formal-model-engineer` (protocol models/configs/witnesses/mutants), `security-model-engineer` + `security-reviewer` (Tamarin/attacker/idealizations/privacy/non-claims), `theorem-specialist` (Lean targets), `mdk-adapter-owner`, `ts-adapter-owner`/`android-owner`, `mdk-formal-owner`, `agents-owner`, `claims-editor`, `independent-reviewer` (distinct non-author reviewer), maintainers (ratification/sign-off/override).
- Backup ownership: the formal lead can reassign any role through an ADR; the independent reviewer cannot be an author of the claims/models under review. Ownership changes are recorded in `decisions/` and `CODEOWNERS`, then synchronized.

## Evidence expiry and re-verification

- Every non-uncovered evidence entry carries `last_verified: 2026-12-30` and `expires_at: 2027-12-30` (12-month expiry). Uncovered items require reason/owner/blocker.
- Expiry is enforced by `validate_claims.py` (all evidence classes except `uncovered`) and in scheduled/manual assurance CI (`formal-weekly.yml`, `formal-deep.yml`, `formal-upgrade.yml`), not in the implementation-validation PR path. Demonstration: `validate_claims.py --as-of 2026-12-30` passes; `--as-of 2028-06-01` fails with expired evidence (see `evidence/milestones/M6/ci-enforcement-demo.log`).
- Scheduled re-runs: `formal-weekly.yml` runs the full Quint model matrix, Tamarin, mutation regression, conformance and reports weekly; `formal-deep.yml` runs deep jobs; `formal-upgrade.yml` runs the full campaign on lock changes. Any timeout/skip/inconclusive/unsupported/missing summary is a failure per `meta_verify.py`.
- Expiry repair: rerun the relevant `run_checks.py --model ...`, `run_conformance`/`contract_test.py`, `run_lean_checks.py`, `run_tamarin_checks.py --claim ...` with a new `--run-id`, update manifest hashes in claims, and revalidate. Do not extend `expires_at` without a fresh run.

## Invalidation triggers and dependency closure

- `claims/dependencies.yaml` maps every claim to clauses/models/configs/adapters/toolchain/other files. `python3 scripts/affected_claims.py --check <changed files>` computes affected claims and blocks any active claim whose manifest/proof/source hash is stale, manifest result is not `passed`, or `needs_reverification` is true.
- Invalidation triggers: clause hash drift (`validate_clauses.py`/`drift_check.py`), model/property/config/contract change, adapter/conformance schema/script change (C-CONF/C-ENC), security theory or Lean proof change, toolchain lock change, or manual `needs_reverification: true`.
- Override path: `--override CID=REASON` requires a non-empty recorded reason and prints the required maintainer downgrade/tracking notice (`needs_reverification=true`, class lowered, tracking issue). **Automated mutation of the claim file or GitHub tracking issue creation is not implemented**; maintainers must record the downgrade in a PR/issue. Missing/empty reason is rejected; unresolved stale claims fail `--check`.
- Continuous drift: `drift_check.py` checks clause hashes, claim structure, manifest validity/meta-verifier, CODEOWNERS sync, and scenario baseline 83/78/5. Quarterly audit expands on this with spec/model drift review, expiry/ownership review and dependency-map refresh.

## CI enforcement, budgets and wall-time review

- Required workflows: `formal-pr.yml` gates implementation validation only (one conformance/adapters job <=15m; spec-assurance/governance checks are not on the PR path); `formal-deep.yml` (six <=60m jobs, scheduled/manual, not a merge-queue gate), `formal-weekly.yml` (six <=60m jobs, campaign <=360m), `formal-upgrade.yml` (five <=60m jobs). All use pinned self-hosted runner label `formal-pinned` (`self-hosted`, `macOS`, `ARM64`), pinned sibling checkouts (`mdk` `a643170`, `whitenoise-android` `3aec51d5`), and >=90-day artifact retention (`actions/upload-artifact`).
- Universal failure semantics: any timeout, skipped required check, missing summary, unsupported construct or inconclusive/bound-hit exploration fails; `meta_verify.py` confirms required checks actually ran/passed and rejects skip/timeout/inconclusive/unsupported/missing-summary. `gate_demos.py` archives a demonstration in `evidence/milestones/M6/ci-enforcement-demo.log`.
- Wall-times: local measurements are recorded in `evidence/ci/wall-time-measurements.json`; `ci_metrics.py --write-report` produces `evidence/ci/weekly-metrics.json` and `reports/ci-metrics.md`. First four weeks of upstream CI runs must be measured; if a cap overruns, split/schedule/scope-reduce rather than silently extending latency (D9/Q11). Monthly formal lead + CI owners review p50/p95 PR wall-times and budget burn in `#457` (external posting).
- Upstream branch protection/required checks must be enabled by maintainers; no GitHub CI run occurred in this local workspace.

## Toolchain upgrade, rollback and fallback

- Policy: quarterly plus security-driven upgrades; only pinned release artifacts with SHA-256 checksums (no rolling downloads). `toolchain.lock` records Quint 0.35.1, Apalache 0.62.4, TLC 1.7.4, Tamarin 1.12.0, Maude 3.5.1, Lean 4.33.1, Kani 0.68.0 (implementation-side, not invoked), JDK 21.0.12 and licenses (`toolchain-license-review.md`).
- Upgrade procedure: dedicated PR updating lock/license notes -> full affected/full campaign (`formal-upgrade.yml` / `run_checks.py --all`, `run_tamarin_checks.py --all`, `run_lean_checks.py`, conformance, mutation) -> `check_toolchain.py --lock` -> meta-verify -> only then merge. Rollback: restore previous lock commit and re-run `check_toolchain.py --lock`; artifacts remain addressable by SHA-256. See ADR-003.
- Frozen fallback: `tla/generated/` plus thin `tla/properties/` and vendored `tla/support/{Apalache,Variants}.tla` are checked directly by pinned TLC without Quint/Apalache. `python3 scripts/check_frozen_fallback.py` passed 12/12 models in ~23s with `quint_invoked=false`, `apalache_invoked=false`; evidence `evidence/fallback/fallback-summary.json`. This keeps verification available if Quint/Apalache/Quint Connect stalls. Note liveness wrappers are additional thin TLA+ modules and are rechecked by `run_liveness_checks.py`.
- `#3810` follow-ups: offline TLC checksum item is tracked locally in `M0-followups.md`; current lock pins the TLC jar SHA-256. Resolve/track externally before lock updates.

## Maintenance calendar

| Cadence | Activities | Owner | Output |
| --- | --- | --- | --- |
| Every PR | `validate_claims`, `validate_clauses`, `verify_manifest`, `affected_claims --check`, conformance/mutation where affected, `meta_verify`; CODEOWNERS review; no stale active claims | formal lead + CI owners + reviewers | CI status, PR evidence |
| Weekly | `formal-weekly.yml` full matrix, Tamarin, mutation regression, conformance, oracle provenance, metrics report | CI owners + formal lead | weekly artifacts (>=90d), `ci-metrics.md` |
| Monthly | Sync in `#457` (`external`) / local review record; claim counts/classes, coverage, stale/expired counts, p50/p95 wall-times, budget burn, gap register; adapter/spec/model coordination; update import matrix/atomicity map as needed | formal lead + claims editor + repo owners | monthly metrics/status update, gap register |
| Quarterly | Spec/model drift audit; expiry/ownership review; toolchain upgrade campaign (or security-driven earlier); re-run affected/full campaign; review draft features and `#3810`/`#5127`/`#572` status | formal lead + security reviewer + CI owners | drift/expiry report, upgraded lock or tracked deferral, ADR if scope changes |
| Annually (12 months from 2026-12-30, by 2027-12-30) | Re-run and re-verify expiring evidence (models, conformance, Lean, Tamarin); refresh manifests/claim hashes; re-review assurance case and coverage | formal lead + all owners + independent reviewer | refreshed evidence manifests, updated assurance case |
| On security-relevant change | Review assumptions A1-A8/G1-G7, contracts, trace privacy, SC status gate (P5.3), attacker/idealizations | security reviewer + formal lead + maintainers | security ADR/report; never silent status change |

## Handover and onboarding runbook

1. Read `README.md`, `assurance-case.md`, `reports/coverage-report.md`, this plan and `decisions/decision-index.md`.
2. Verify environment: `python3 scripts/check_toolchain.py` (JDK 21 on PATH; pinned tool paths in `toolchain.lock`).
3. Validate: `validate_claims.py`, `validate_clauses.py`, `verify_manifest.py --all`, `meta_verify.py`, `drift_check.py`, `sync_codeowners.py --check`.
4. Run checks: `run_checks.py --all` (or `--model NAME --no-write-evidence` for smoke); conformance `python3 conformance/contract_test.py` and `codec_vectors_test.py`; Lean `python3 scripts/run_lean_checks.py`; Tamarin with pinned PATH/MAUDE_LIB and `run_tamarin_checks.py --claim CID`; liveness `run_liveness_checks.py`; fallback `check_frozen_fallback.py`; mutation `mutation_gate.py --all` (or `--claim CID`).
5. Add/change a claim: add YAML per `claims/claim.schema.json`, add owning clause hashes via `generate_registries.py`/`validate_clauses.py`, add dependencies in `claims/dependencies.yaml`, generate evidence manifest with a fresh `--run-id`, fill `manifest_hash`/`proof_hash`, `last_verified`/`expires_at`, `reviewer`, and negative control/witness for the class; run validators; independent non-author review. Weakening/evidence upgrades require a new ADR and two approvals; never self-approve.
6. Traces/manifests: synthetic deterministic seeds only; never add payload plaintext/keys/signatures/real identities; live ingestion requires a new ADR after security review.
7. Overrides/expiry: record a maintainer override with non-empty reason and a real claim downgrade + tracking issue; do not bypass stale-evidence failure.
8. If a check fails/times out/is unsupported/inconclusive, treat as failure; do not count it as pass; record the gap and remediation.

## Residual maintenance gap

Automatic claim-file downgrade/tracking-issue creation and upstream branch-protection/required-check configuration are not automated by this local workspace; the override path is fail-closed with a mandatory recorded reason and downgrade notice, and maintainers must perform the record/issue actions.