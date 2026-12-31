# M0 exit gate record — SUPERSEDED / HISTORICAL RECORD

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

Date: 2026-12-30 (UTC). Corresponds to ADR-001 (`decisions/ADR-001-m0-gate.md`). This is a local gate record; external GitHub merges/sign-offs are pending administrative actions and no repository state was changed externally.

| # | M0 exit gate item | Result | Evidence | Notes |
| --- | --- | --- | --- | --- |
| 1 | ADR-000 merged, WP2-WP7 child issues created, decision-index links present | pass local / external pending | `decisions/ADR-000-preimplementation-decisions.md`, `decisions/decision-index.md` (ADR-000..ADR-006), `reports/M0-followups.md` | Local ADR-000 import exists; external merge and WP2-WP7 child issues not created by this workspace. |
| 2 | `` skeleton, README, schemas, scripts, contracts, atomicity map v0, import matrix v0, manifest schema, toolchain lock committed and valid | pass local | `README.md`, `contracts/*.md`, `contracts/mdk-atomicity-map.md`, `import-matrix.md`, `evidence/schema/manifest.schema.json`, `toolchain.lock`, `reports/M0-baseline.md` | Validators and `check_toolchain.py` green; no git commits in this local workspace. |
| 3 | Coverage baseline: all 83 SCs accounted, no status upgrades; clause status/hash entries present | pass | `claims/scenarios.yaml` (78 Unverified + 5 External assumption), `claims/clauses.yaml` (195 normative / 152 draft / 39 non-normative), `reports/coverage-report.md` | 195/195 normative clauses accounted (82 mapped + 113 uncovered); 42/83 SC mapped + 41 uncovered; baseline statuses preserved. |
| 4 | `#14` erratum posted; three `#3810` follow-ups filed; `mdk#5127` spec-decision issue opened; `#572`/`#5252` recorded as draft/implementation-gap boundaries | external pending / local recorded | `reports/M0-followups.md`, `reports/threat-model-status-and-errata.md` | All items recorded locally with owners/acceptance; external postings/filings not performed. `#14` and `#572` statuses unchanged. |
| 5 | Tool license review complete; pinned toolchain checks pass; CI skeleton active with meta-verifier and caps | pass local | `toolchain-license-review.md`, `scripts/check_toolchain.py` (passed), `.github/workflows/formal-{pr,deep,weekly,upgrade}.yml`, `scripts/meta_verify.py --self-test` and `scripts/gate_demos.py` | Workflow YAML parsed; current jobs 1/6/6/5 with caps 15/60/60/60m (post-gate revision: `formal-pr.yml` is validation-only and `formal-deep.yml` has no merge-queue trigger; governance-only gates removed); meta-verifier rejects skip/timeout/inconclusive/unsupported/missing-summary; CI activation on upstream runner pending. |
| 6 | M1 staffing gate passed by named 1.0 FTE model engineer; otherwise deferral recorded in `#457` | pass local role assignment / external acceptance pending | `decisions/ADR-001-m0-gate.md` | `formal-model-engineer` assigned full-time for this program execution locally; maintainer acceptance and DCO route recorded as external administrative action. |

## Gate decision

M0 exit gate: **locally passed; externally pending administrative actions listed in item 1 and 4 and staffing acceptance**. M1 work was authorized locally in accordance with D1; no universal protocol/MDK correctness claim is made. The binary completion definition remains subject to the external maintainer/independent-human sign-off described in D11 criterion 7 and `reports/M6-completion.md`.