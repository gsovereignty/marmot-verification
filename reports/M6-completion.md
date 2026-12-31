# M6 — CI enforcement, maintenance, completion review and handover — SUPERSEDED / HISTORICAL RECORD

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

Date: 2026-12-30 (UTC). Status: **local artifacts complete; external human independent review and maintainer `#457` sign-off pending**. This report does not declare external program completion and makes no universal verification claim.

## CI enforcement and maintenance results

| Item | Result | Evidence |
| --- | --- | --- |
| Claim dependency closure | `dependencies.yaml` covers all 37 claims; `affected_claims.py --check` blocks stale/invalidated active claims; override requires non-empty reason and prints required downgrade/tracking notice (manual claim edit/issue creation pending) | `claims/dependencies.yaml`, `scripts/affected_claims.py`, demo log |
| CI failure semantics | `meta_verify.py` rejects skipped/timed-out/inconclusive/unsupported/missing-summary required checks; self-test and `gate_demos.py` passed | `evidence/milestones/M6/ci-enforcement-demo.log` |
| Workflows and budgets | `formal-pr.yml` 1 conformance-validation job <=15m (governance/spec-assurance gates removed from PR path); `formal-deep.yml` 6 jobs <=60m (scheduled/manual, no merge-queue trigger); `formal-weekly.yml` 6 jobs <=60m; `formal-upgrade.yml` 5 jobs <=60m; pinned runner/sibling commits; 90-day artifacts | `.github/workflows/formal-*.yml`; `scripts/ci_metrics.py` |
| Wall-time measurements | Evidence run durations and local representative timings recorded; workflow cap errors 0 | `evidence/ci/wall-time-measurements.json`, `evidence/ci/weekly-metrics.json`, `reports/ci-metrics.md` |
| CODEOWNERS and expiry | Canonical `CODEOWNERS` synced to `.github/CODEOWNERS`; all non-uncovered evidence expiry `2027-12-30`; validator `--as-of 2028-06-01` fails, `2026-12-30` passes | `sync_codeowners.py --check`; `gate_demos.py`; `validate_claims.py` |
| Toolchain lock/upgrade/rollback/fallback | Lock pinned + checksum verified; ADR-003; frozen fallback 12/12 models passed without Quint/Apalache (~23s) | `toolchain.lock`, `ADR-003`, `evidence/fallback/fallback-summary.json` |
| Maintenance plan/handover | Plan, calendar, onboarding and escalation recorded | `reports/maintenance-plan.md`, `README.md`, `CODEOWNERS` |

## Completion package and D11 checklist

Full P6.4 package index: `reports/completion-package.md`; SACM assurance case: `assurance-case.md`; claim register export with manifest hashes: `evidence/claim-register-export.json`; archived bundles: `evidence/milestones/M0..M6/bundle.json` (immutable hashed inventories).

| D11 criterion | Local evidence status | External status |
| --- | --- | --- |
| 1. Decisions recorded as ADRs | ADR-000..ADR-006 + decision index; local approvals recorded | ADR merges and `#457` linkage comments pending |
| 2. Claim register covers all normative clauses and 83 SCs | 195/195 clauses (82 mapped + 113 uncovered); 83/83 SC (42 mapped + 41 uncovered); baseline 78/5 preserved | No P5.3 SC-status PR/merge; `#14` erratum posting pending |
| 3. Four slices with configs/witnesses/negative controls | S1-S4 delivered (12 models, 25/25 killed mutants, fair/unfair liveness, hashed manifests, local reviewer sign-off) | `#457` gate comment/merge pending |
| 4. Schema v1 + MDK and second independent adapter, failure artifacts, negative controls | Schema v1 + privacy ADR-002; MDK Rust + independent TypeScript fallback pass and fail 9 negative controls each; 18 failure artifacts; Kotlin adapter not delivered (ADR-005 fallback) | Adapter commit/upstream CI wiring pending; Kotlin adapter future work |
| 5. Security reconciliation, assumptions/gaps, capped theorems | Tamarin retained/expanded (21/74/8 lemmas; mutation controls pairing 13/13, convergence 1/1, ReInit 5/5); attacker/idealizations explicit; 3 Lean proofs with spike/outcome; no universal/computational claim | Veil/TLAPS not attempted; external review pending |
| 6. CI dependency enforcement and maintenance plan | Implementation-validation PR path contains only conformance/adapters; metadata/dependency/expiry/toolchain gates remain available in scheduled/manual assurance campaigns (not PR gates); meta-verifier demo, dependency closure/override demo, CODEOWNERS, 12-month expiry, lock/fallback evidence, wall-times, maintenance plan active | Branch protection/required-check enablement and scheduled CI activation by maintainers pending |
| 7. Independent completion review and sign-off in `#457` | Local independent-reviewer (distinct non-author role) signed ADR-004; completion package/assurance case/residual gaps present | External human independent review + maintainer `#457` sign-off pending; not claimed complete |

## Residual limitations and gap register

1. **Coverage gaps:** 113/195 normative clauses and 41/83 SC scenarios uncovered; `C-CONV-05` (`mdk#5127`), `C-KP-03` (`#411`/`#413/#562`), `C-PRIV-01` (G7), `C-CRYPTO-01` (D5/P5.6). No SC status upgraded.
2. **Bounded/model limits:** TLC finite-state and Apalache bounded (convergence length 3); actions atomic at declared contracts; no implementation/OS/storage/FFI/interleaving/side-channel proof; no unconditional liveness.
3. **Conformance limits:** `implementation-tested` only; five synthetic scenarios; Kotlin/Android adapter not delivered (TypeScript fallback via ADR-005); constrained TLC trace validation and MDK/Android property/fuzz/differential campaigns not executed; live-trace ingestion disabled; no privacy guarantee.
4. **Security/theorem limits:** convergence theory zero-network-adversary scenario composition; draft ReInit theory no PSK/key secrecy; no computational/PQ proof; no ProVerif; no metadata privacy; Veil/TLAPS refinement layers not attempted; Lean proofs under symbolic assumptions.
5. **Maintenance/CI limits:** `affected_claims.py` override prints downgrade notice but does not auto-edit claim/open GitHub issue; upstream CI/branch protection not executed/enabled; person-hours not metered (planning cap only).
6. **External administrative actions pending (not performed by this workspace):** ADR-000/ADR merges and `#457` linkage comments; WP2-WP7 child issue creation; `#14` 85->83 erratum comment/issue-body update; three `#3810` follow-ups; `mdk#5127` spec-decision issue; adapter commits/pushes in `mdk`/`whitenoise-android`; maintainer closure decisions.
7. **Local workspace state:** no git commits/PRs/merges performed; adapters exist as local working-tree additions in sibling repos; evidence/reports are local files under ``.

## Handover and closure proposals

- Handover material: `README.md`, `assurance-case.md`, `reports/maintenance-plan.md`, `reports/completion-package.md`, `reports/coverage-report.md`, `reports/threat-model-status-and-errata.md`, `security/attacker-and-idealizations.md`, `decisions/decision-index.md`.
- Maintenance is active per `reports/maintenance-plan.md` (monthly sync/metrics, quarterly drift/upgrade/expiry review, 12-month re-runs by 2027-12-30, security-driven review).
- Closure-proposal list for WP child issues (maintainers decide; no issue was closed by this workspace):
  - WP2/claims+contracts: propose close once ADR-000 and `` foundation are merged with local artifacts and external sign-off recorded.
  - WP3/S1 pilot: propose close once M1 bundle/adapter commit is merged and `#457` gate comment recorded.
  - WP4/S2-S4 models: propose close once M2/M3 bundles are merged, `#5127` spec decision is tracked, and draft ReInit remains explicitly labeled until adoption.
  - WP5/conformance: propose close once MDK adapter is committed, ADR-005 fallback accepted, and Kotlin adapter is scheduled as follow-up.
  - WP6/security+theorems: propose close once M5 bundle/coverage audit is reviewed and the `#14` status report is addressed externally.
  - WP7/CI+maintenance: propose close once workflows/branch protection/required checks are activated upstream and maintenance calendar is accepted.
- No external issue/PR/branch state was changed by this program.