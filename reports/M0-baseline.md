# M0 baseline report — SUPERSEDED / HISTORICAL RECORD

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

Date: 2026-12-30 (UTC). Status: M0 artifacts complete for local execution; external GitHub administrative items pending (see `M0-followups.md` and `M6-completion.md`).

## Objective and scope

M0 established the spec-owned `` foundation without claiming whole-protocol or implementation verification: directory skeleton and README, claim/clause/scenario registers and schemas, six abstraction contracts plus MDK atomicity map v0, evidence manifest schema and manifest verifier, import matrix, follow-up/errata records, pinned toolchain, and CI skeleton. See `README.md` for scope and evidence-class definitions.

## Baseline facts

| Item | Baseline / final local state | Evidence |
| --- | --- | --- |
| SC scenario baseline | 83 scenarios total; 78 `Unverified`, 5 `External assumption` (SC-046/047/048/050/055); no status upgraded | `claims/scenarios.yaml`, `reports/coverage-report.md` |
| Normative MUST clauses | 195 normative heading sections (386 clause entries total: 195 normative, 152 draft, 39 non-normative) | `claims/clauses.yaml`; `validate_clauses.py` |
| Clause coverage at completion | 82/195 normative clauses mapped to active/draft claims; 113/195 explicit `uncovered` with reason/owner/blocker; 195/195 accounted | `reports/coverage-report.md` |
| SC coverage at completion | 42/83 mapped to claims; 41/83 explicit uncovered; baseline statuses preserved (78 Unverified + 5 External assumption) | `reports/coverage-report.md`, `claims/scenarios.yaml` |
| Claim register | 37 claims: 34 active, 3 proposed draft (`C-REINIT-01`, `C-REINIT-02`, `C-SEC-03`); evidence classes 24 model-checked-bounded, 6 proved-under-assumptions, 3 implementation-tested, 4 uncovered | `claims/claims/*.yaml`, `evidence/claim-register-export.json` |
| Claim schema | `claims/claim.schema.json` | JSON Schema draft 2020-12 subset; validated |
| Evidence manifest schema | `evidence/schema/manifest.schema.json` plus P1.7 fields in manifests | `verify_manifest.py`, `meta_verify.py` |
| Abstraction contracts | 6: `authentication`, `mls-operations`, `external-acknowledgements`, `clocks`, `randomness`, `durable-recovery` | `contracts/*.md` |
| MDK atomicity map v0 | Model actions mapped to MDK subsystems/boundaries plus crash/fault IDs and trusted boundaries | `contracts/mdk-atomicity-map.md` |
| Import matrix v0 -> v1 | Every existing MDK/Android/agents asset inventoried with owner/disposition; no retirement | `import-matrix.md` |
| Toolchain lock | Quint 0.35.1, Apalache 0.62.4, TLC 1.7.4, Tamarin 1.12.0, Maude 3.5.1, Lean 4.33.1, Kani 0.68.0 recorded, JDK 21.0.12 | `toolchain.lock`, `scripts/check_toolchain.py` |
| License review | Recorded for all pinned tools; Kani implementation-side only | `toolchain-license-review.md` |
| Validators | `validate_claims.py` green (37 claims, 34 active); `validate_clauses.py` green; `verify_manifest.py --all` green (33 manifests); `meta_verify.py --self-test` green; `drift_check.py` green | script outputs; evidence under `evidence/` |
| CI skeleton | Current `formal-pr.yml` has 1 conformance-validation job <=15m (governance-only PR gates removed); `formal-deep.yml` 6 jobs <=60m (scheduled/manual), `formal-weekly.yml` 6 jobs <=60m, `formal-upgrade.yml` 5 jobs <=60m; meta-verifier rejects skip/timeout/inconclusive/unsupported/missing-summary | `.github/workflows/formal-*.yml`, `scripts/gate_demos.py` |

## Contracts and declared boundaries

The six contracts state trusted symbols, assumptions, observable effects and prohibited idealizations at model/implementation boundaries. Model actions are atomic only at declared durable/external boundaries; no SQLite/WAL/FS, FFI/OpenMLS, transport, OS, storage-cryptography erasure or side-channel correctness is claimed.

## Artifacts produced or confirmed in M0

- Skeleton/README: `README.md`, `CODEOWNERS`, synced `.github/CODEOWNERS`, `.github/pull_request_template.md`.
- Claim data and validators: `claims/claim.schema.json`, `claims/claims/*.yaml`, `claims/clauses.yaml`, `claims/scenarios.yaml`, `claims/assumptions.yaml`, `claims/draft-features.yaml`, `claims/mutants.yaml`, `claims/dependencies.yaml`, and `scripts/{validate_claims,validate_clauses,clause_hash,coverage_report,affected_claims,drift_check}.py`.
- Evidence schema/procedure: `evidence/schema/manifest.schema.json`, `scripts/verify_manifest.py`, `scripts/meta_verify.py`, `evidence/milestones/README.md`.
- Decisions: `decisions/ADR-000-preimplementation-decisions.md`, `decisions/decision-index.md`, `decisions/ADR-001-m0-gate.md`.
- Follow-ups/errata: `reports/M0-followups.md` (local records; external postings pending).
- Toolchain: `toolchain.lock`, `toolchain-license-review.md`, `scripts/install_toolchain.py`, `scripts/check_toolchain.py`.
- CI: `.github/workflows/formal-{pr,deep,weekly,upgrade}.yml` (pinned self-hosted macOS arm64 label `formal-pinned`; sibling checkouts at pinned commits; 90-day artifact retention; required jobs fail closed).

## Limitations and external items

- Local execution assigned distinct execution roles (`formal-lead`, `formal-model-engineer`, `security-model-engineer`, `security-reviewer`, `independent-reviewer`, `claims-editor`, `theorem-specialist`, `mdk-adapter-owner`, `ts-adapter-owner`, `maintainer-reviewer`). External maintainer ratification, GitHub merges, child-issue creation, `#14` erratum posting, three `#3810` follow-ups and the `mdk#5127` spec-decision issue were not performed by this workspace.
- `` was not a git repository with commits in this local workspace; therefore no ADR/PR merge metadata exists locally. All decision records carry an explicit local-execution status and list external merge/sign-off as pending.
- Bounded evidence is not a proof of the protocol; uncovered clauses/scenarios carry no assurance.