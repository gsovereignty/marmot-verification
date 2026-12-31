# Threat-model status, errata and evidence report (T5.3) — SUPERSEDED / HISTORICAL RECORD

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

Date: 2026-12-30 (UTC). Governs the non-normative threat catalogue (`security-considerations.md`, `#14`/PR `#458`). This report records errata and evidence links; **no SC status was changed, no PR touching `security-considerations.md` was opened, and `#14`/`#572` statuses remain unchanged**.

## Erratum record (85 -> 83)

| Item | Record |
| --- | --- |
| Prior count in `#14`/PR `#458` text | 85 scenarios |
| Actual catalogue count | 83 scenarios |
| Missing IDs from 85-count list | SC-063, SC-064, SC-077, SC-078, SC-079 |
| Added IDs not in earlier count | SC-086, SC-087, SC-088 |
| Baseline statuses preserved | 78 `Unverified` + 5 `External assumption` (SC-046, SC-047, SC-048, SC-050, SC-055) |
| PR `#458` | Remains historical text; reference comment planned |
| External `#14` erratum comment/issue-body correction | **pending external administrative action** (not performed by this workspace) |
| Local evidence | `claims/scenarios.yaml` enumerates all 83 IDs; `reports/coverage-report.md`; `reports/M0-followups.md` |

## Coverage and status disposition

- All 83 SC IDs are accounted for: 42 mapped to at least one claim, 41 explicit `uncovered` with reason/owner/blocker; no unowned or unaccounted item.
- No status upgraded: 78 remain `Unverified`, 5 remain `External assumption`. Mapping to a claim (e.g. SC-016 to model-checked/Lean/Tamarin claims) does not change baseline status; P5.3 requires a merged PR touching `security-considerations.md` with formal lead + security reviewer + maintainer approval, evidence beyond `specified`, complete manifest, witness/negative control and reviewer sign-off.
- A1-dependent scenarios SC-046/047/048/050/055 remain `External assumption`; model checking/symbolic reasoning cannot discharge A1. Implementation-only evidence (C-CONF/C-ENC) does not make any SC `verified`.
- `#14` ambiguity disposition: disputed `#5127` convergence scoring is recorded as `C-CONV-05` uncovered; `#572`/`#5252` ReInit remains draft; `#411`/`#413`/`#562`/`#455` limits remain in `claims/draft-features.yaml` and `claims/assumptions.yaml`.

## Evidence mapping highlights

| SC | Claim(s) | Evidence class / status |
| --- | --- | --- |
| SC-002, SC-066 | C-ID-01, C-SEC-01 | model-checked-bounded + proved-under-assumptions; baseline Unverified |
| SC-016, SC-017 | C-APP-01, C-CONV-01..05, C-LEAN-01/02, C-SEC-02 | bounded + proved-under-assumptions + uncovered C-CONV-05 for `#5127`; baseline Unverified |
| SC-060, SC-067 | C-PUB-01..04, C-CONF-01 | model-checked-bounded + implementation-tested; baseline Unverified |
| SC-061, SC-057 | C-CONV-02/03, C-INB-01, C-RET-01, C-LEAN-03, C-CONF-02, C-LIFE-01, C-SEC-02 | bounded + Lean + implementation-tested; baseline Unverified |
| SC-087, SC-088 | C-REINIT-01/02 (draft), C-CONV-04, C-SEC-03 (draft), C-CRYPTO-01 (uncovered) | draft/proved-under-assumptions/uncovered; baseline Unverified |
| SC-005/006/041/042/043/044 | C-PRIV-01 (uncovered), C-ENC-01/C-KP-01 | privacy non-claim explicit; baseline Unverified |
| SC-046/047/048/050/055 | C-CRYPTO-01 (uncovered) | remain External assumption |

Full per-scenario mapping is in `claims/scenarios.yaml`; coverage summary in `reports/coverage-report.md`.

## P5.3 status-change gate and approvals

No SC status was changed. Any future SC status change requires a PR touching `security-considerations.md` with formal lead, security reviewer and maintainer approval plus evidence referenced in this report. Local security reviewer (`security-reviewer`) and formal lead reviewed this report; external maintainer approval/merge and `#14` postings are pending administrative actions and are not claimed as complete.