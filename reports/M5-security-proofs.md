# M5 — Security reconciliation and capped unbounded theorems — HISTORICAL / NON-ASSURANCE RECORD

> **Status note (2026-12-31 remediation).** This is a legacy v1 milestone report.
> The legacy claims it cites (`C-SEC-01/02/03`, `C-LEAN-01..03`) are now
> `status: deprecated` in `claims/claims/*.yaml` (0 active legacy claims); their
> `evidence/` outputs are gitignored/absent in clean checkouts, and `C-SEC-01` is
> draft/non-normative (upstream device-pairing document is `Status: draft`, uncovered).
> Lean and Tamarin runs are manual artifacts outside `verify_all.py`, are not active
> claim assurance, and `lean/Selector.lean` was subsequently aligned to the six
> upstream selection criteria (removing the invented tie-break field). The coverage
> numbers below refer to the retired v1 clause register, not the current v2 obligation
> accounting in `reports/coverage-report.md`. See `audit-remediation.md`.

Date: 2026-12-30 (UTC). Local execution; external maintainer sign-off/`#457` comment pending.

## Security reconciliation (T5.1)

- Retained both existing MDK Tamarin theories verbatim (pairing 21 lemmas; convergence 74 lemmas) and added an expanded draft ReInit/KeyPackage theory (8 lemmas). Results: C-SEC-01 21/21 verified (1 task, 193.5s); C-SEC-02 74/74 verified (10 tasks, 156.8s); C-SEC-03 8/8 verified (1 task, 4.0s). Manifests under `evidence/C-SEC-0{1,2,3}/run-2026-12-30/`.
- Attacker/idealizations and all gaps are explicit in `security/attacker-and-idealizations.md`; security report in `security/security-report.md`.
- Mutation/sensitivity controls: pairing 13/13 killed (12 unique mutations via retained MDK harness; baseline 21/21 verified in 188.2s; no timeouts; `evidence/C-SEC-01/mutants/`), convergence 1/1 killed, ReInit/KeyPackage 5/5 killed.
- No theory retired; no ProVerif attempted (optional/unbudgeted); symbolic vs computational boundary explicit; no computational/PQ proof, no metadata privacy claim, no PSK/key secrecy claim for draft ReInit.

## Capped Lean/Veil/TLAPS unbounded theorem program (T5.2)

Three targets were attempted, all as self-contained Lean 4.33.1 proofs (no Mathlib, standard kernel only), each compiling cleanly (exit 0) with no `sorry`/`admit`. Detailed spike/go-no-go/implementation/outcome logs are in `reports/theorem-targets.md` (also referenced by M5 bundle) and ADR-006.

| Target | Claim | Artifact | Proof hash | Spike / outcome | Veil/TLAPS status |
| --- | --- | --- | --- | --- | --- |
| (a) Selector order/totality/deterministic tie-break | C-LEAN-01 (`proved-under-assumptions`, active) | `lean/Selector.lean` | `dab51d8f791efdf036a34b8097ebf5522c6c99b3e37dba581f51e19c6b83d7a6` | Go; proof compiled cleanly; manifest `evidence/C-LEAN-01/run-2026-12-30/manifest.json` | Lean only. Veil refinement layer not attempted: no pinned Veil toolchain and no Rust refinement claim in v1; recorded limitation/deviation, not a pass. |
| (b) Canonicalization/disposition confluence | C-LEAN-02 (`proved-under-assumptions`, active) | `lean/Confluence.lean` | `c6c0876d856ca50a9eb8ff3f0b845b16ab6a7094a68a5687161b0022dead01aa` | Go; proof compiled cleanly (imports Selector); manifest `evidence/C-LEAN-02/run-2026-12-30/manifest.json` | Lean only; no external state/transport claim. |
| (c) Retained-history horizon invariant | C-LEAN-03 (`proved-under-assumptions`, active) | `lean/RetainedHistory.lean` | `77f36ff675725f23ab3330d9eaf3c9ad47f0964d5f98ee18eec4238388f37b4b` | Go; proof compiled cleanly; manifest `evidence/C-LEAN-03/run-2026-12-30/manifest.json` | Lean 4 chosen instead of TLAPS because the horizon invariant was naturally expressed as a natural-number theorem; TLAPS not attempted and recorded as limitation, not a pass. |

The theorem cap (<=3 targets, ~12 engineer-weeks) was not exceeded in target count; no external specialist engagement occurred. Exact person-hours were not metered in local execution; external budget audit remains with maintainers.

## Coverage audit, threat-model governance and assumptions

- Full coverage report: `reports/coverage-report.md` (37 claims; 195/195 normative clauses accounted as 82 mapped + 113 uncovered; 83/83 SC accounted as 42 mapped + 41 uncovered; baseline 78 Unverified + 5 External assumption preserved).
- Threat-model status/errata report: `reports/threat-model-status-and-errata.md` (85->83 erratum recorded; missing SC-063/064/077/078/079; added SC-086-088; external `#14` posting pending; no SC upgraded).
- External assumptions, adjacent issues, non-claims and P5.6 trigger criteria: `claims/assumptions.yaml`; G7 privacy explicitly not verified; SC-046/047/048/050/055 remain External assumption; adjacent issues `#455`, `#411`, `#413/#562`, `#74`, `#460`, `#461`, `#310`, `#75`, `#540`, `#300`, `#344 (closed/deferred)` documented as limitations; P5.6 trigger criteria recorded (out of v1 unless triggered).
- Assurance case draft/final: `assurance-case.md`.

## M5 exit gate checklist

| Gate item | Result | Evidence |
| --- | --- | --- |
| (a) Tamarin retained/expanded with documented attacker/idealizations and mapped gaps | pass | C-SEC-01/02/03 manifests; `attacker-and-idealizations.md`; mutation summaries |
| (b) All three theorem targets have recorded spike + outcome; claim register reflects honest class | pass | `theorem-targets.md`, ADR-006, `claims/claims/*.yaml` C-LEAN-01..03 with proof hashes and assumptions |
| (c) SC status governance/erratum evidence report approved | pass local; external approval/posting pending | `reports/threat-model-status-and-errata.md`; no SC changed |
| (d) External assumptions/adjacent limitations/non-claims/P5.6 trigger documented | pass | `claims/assumptions.yaml`; `assurance-case.md` |
| (e) Full normative-clause and all-83-SC coverage report with no unaccounted item | pass | `reports/coverage-report.md` (195/195, 83/83) |
| (f) Assurance-case draft + M5 bundle reviewed | pass local; external `#457` pending | `assurance-case.md`; `evidence/milestones/M5/bundle.json`; local independent reviewer sign-off |

## Limitations

Unbounded Lean proofs hold under recorded symbolic assumptions and do not imply computational/crypto security or implementation refinement. Veil and TLAPS were not attempted; Tamarin convergence theory has no network adversary; draft ReInit theory is proposed only. Coverage gaps (113 normative clauses, 41 SC scenarios) remain explicitly uncovered/owned. No universal protocol/MDK verification claim.