# Security reconciliation report (T5.1)

Date: 2026-12-30 (UTC). Scope: retained and expanded Tamarin symbolic theories, explicit attacker/idealizations, claim-to-assumption/goal/threat/scenario mapping, mutation/sensitivity controls and uncovered gaps. Companion record: `attacker-and-idealizations.md`.

## Outcomes

| Theory | Claim | Class / status | Lemmas | Tasks | Duration | Result | Mutation controls |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `security/pairing/device_pairing_v1.spthy` | C-SEC-01 | `proved-under-assumptions`, active | 21/21 | 1 | 193.5s | passed | 13/13 local controls killed (12 unique mutations from retained MDK harness; baseline 21/21 verified in 188.2s; no timeouts) |
| `security/tamarin/distributed_convergence_v0.spthy` | C-SEC-02 | `proved-under-assumptions`, active | 74/74 | 10 | 156.8s | passed | 1/1 local mutant killed (`MUT-TAMARIN-CONV-SPOOF-OUTPUT`) |
| `security/tamarin/reinit_keypackage_auth_v1.spthy` | C-SEC-03 | `proved-under-assumptions`, **proposed/draft** (`needs_reverification: true`) | 8/8 | 1 | 4.0s | passed | 5/5 local mutants killed (`MUT-TAMARIN-KP-NO-VERIFY`, `...-REINIT-NO-COMMIT-VERIFY`, `...-REINIT-NO-OFFER-BINDING`, `...-REINIT-DOWNGRADE`, `...-REINIT-DUP-WELCOME`) |

All three run manifests are under `evidence/C-SEC-0{1,2,3}/run-2026-12-30/`; Tamarin version 1.12.0, Maude 3.5.1, JDK 21.0.12 are pinned in `toolchain.lock`. The runner uses `--quit-on-warning`, `--derivcheck-timeout=60`, treats timeouts/missing summaries/unverified lemmas as failure and splits convergence into 10 tasks to stay within budgets. No theory was retired or replaced; the two existing MDK theories were retained verbatim and the expanded ReInit/KeyPackage theory is additive.

## Attacker scope and idealizations summary

- **Pairing (C-SEC-01):** fully adversarial network including account-key holder, excluding honest device-local ephemeral/KeyPackage init/MLS signing keys and founder-originated account ML-DSA-44 PQ seed; ideal SAS equality (`CodeCompare`) excludes 42-bit guessing/collisions/careless approvals; timers, deadlines, crashes, quarantine, durable cancel markers, finite-hold seed release, roster admission policy and MLS crypto internals are exclusions.
- **Convergence (C-SEC-02):** zero network adversary (zero In/Out rules), bounded closed scenario composition over 24 scenarios (17 hand-written + 7 generated); no MLS/signature/encryption/wire/network modeling, no timers/crashes/Move semantics/Rust refinement. It is a rule-composition policy check, not an adversarial protocol proof.
- **Expanded ReInit/KeyPackage (C-SEC-03):** Dolev-Yao attacker with ideal signatures/KDF/AEAD abstractions over draft ReInit semantics; **no PSK/key secrecy or computational claim**; draft-only until adoption/review.
- Full details and per-theory exclusions: `attacker-and-idealizations.md`.

## Claim-to-assumption/goal/threat/scenario mapping

| Claim | Assumptions | Goals / threat refs | Contracts | Scenarios supported (status preserved) |
| --- | --- | --- | --- | --- |
| C-SEC-01 | A1, A2, A3 | G2; T3, T4; SC-002, SC-066 | authentication, randomness | SC-002, SC-066 |
| C-SEC-02 | A1, A4, A5 | G4; T2; SC-016, SC-061 | mls-operations, clocks | SC-016, SC-061 |
| C-SEC-03 (draft) | A1, A2, A3 | G2, G3; T4; SC-087, SC-088 | authentication, mls-operations | SC-087, SC-088 |

A1-A8, G1-G7 and T1-T11 are stated in `claims/assumptions.yaml`. SC-046/047/048/050/055 remain `External assumption`; no SC status was changed by this report (P5.3 gate not triggered). No SC is upgraded to verified; implementation-tested trace/conformance evidence never upgrades an SC.

## Mutation/sensitivity controls

- Convergence: `security/tamarin/mutants/MUT-TAMARIN-CONV-SPOOF-OUTPUT.spthy` removes the applied-branch/decryption binding; Tamarin reports `falsified - found trace (5 steps)` for `accepted_app_output_requires_applied_branch` (**killed**). Evidence `evidence/C-SEC-02/mutants/`.
- ReInit/KeyPackage: five controls remove signature/offer/commit checks, add a downgrade rule, or make a Welcome token persistent; each targeted lemma is falsified (**5/5 killed**). Evidence `evidence/C-SEC-03/mutants/`; mutant files in `security/tamarin/mutants/`.
- Pairing: the retained MDK mutation/sensitivity harness (`mdk/formal/pairing/verify_pairing.py`) was re-run locally on the identical theory hash: baseline 21/21 lemmas verified in 188.2s; all **13/13 controls** (12 unique mutations, including omission of sender confirmation/guard, confirmation ordering, indirect confirmation-tag binding, roster-key binding, PQ link-profile checks, PQ-seed sender/leaf binding, unauthenticated PQ seed, D41 reservation, and welcome-after-withdrawal) falsified their targeted lemmas with no timeouts or missing summaries. Evidence: `evidence/C-SEC-01/mutants/summary.json` and `evidence/C-SEC-01/mutants/20261230T064521.110375Z/report.json`.

## Gaps, limitations and non-claims

- Symbolic vs computational boundary: no computational or post-quantum cryptographic security proof; A1/A2 inherited; C-CRYPTO-01 uncovered; G1 not verified.
- Pairing excludes timers/deadlines/crashes/quarantine/durable cancel markers/finite-hold release/roster policy/MLS crypto internals and SAS guessing quantification; convergence has no network adversary and no MLS/crypto/wire/timer/crash/Move/Rust refinement; ReInit theory is draft and makes no PSK/key secrecy or storage-erasure claim.
- G7 metadata privacy/anonymity/traffic-analysis resistance/unlinkability is not verified (C-PRIV-01 uncovered); trace conformance does not establish privacy.
- ProVerif was not attempted (optional/unbudgeted; no ADR-approved complementary claim).
- Full normative clause and all-83-SC coverage audit is in `reports/coverage-report.md` and `reports/threat-model-status-and-errata.md`; all items accounted, remaining gaps owned.
- External `#457`/M5 gate comment and external review sign-offs are pending administrative actions; local `security-model-engineer`/`security-reviewer`/`independent-reviewer` roles signed locally.