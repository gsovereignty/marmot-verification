# Capped theorem target logs (T5.2) — SUPERSEDED / HISTORICAL RECORD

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

Date: 2026-12-30 (UTC). Cap: at most three targets, one-week feasibility spike + up to three weeks implementation each (~12 engineer-weeks total), charged primarily against M5. All three targets were attempted as Lean 4.33.1 self-contained proofs. No external specialist was engaged; person-hours were not metered. Proofs compile with the pinned direct binary (`leanprover/lean4:v4.33.1`, commit `819816b2e0a3bf405af45ae5c7af2491d8f5bee6`), standard kernel only, no Mathlib, no `sorry`/`admit`.

## Target (a) — Selector order/totality/deterministic tie-break

- Claim: C-LEAN-01 (active, `proved-under-assumptions`, owner `theorem-specialist`, reviewer `independent-reviewer`).
- Plan: Lean 4 + Veil. **Feasibility spike (local):** go — the policy/tie-break was directly formalizable over total-order keys and natural-number policy fields; machine-checkable in Lean without external libraries. **Decision:** proceed with Lean only; Veil refinement not attempted because no pinned Veil toolchain exists in the environment and v1 makes no Rust-refinement claim. This is a recorded deviation/limitation, not a failure counted as pass.
- Implementation: `lean/Selector.lean`; theorem hash `dab51d8f791efdf036a34b8097ebf5522c6c99b3e37dba581f51e19c6b83d7a6`; compiler log `evidence/C-LEAN-01/run-2026-12-30/lean.log`; manifest `evidence/C-LEAN-01/run-2026-12-30/manifest.json`.
- Assumptions/trusted base: policy fields are natural numbers with pinned constants; symbolic branch identities/digests as total-order keys; standard Lean kernel only; no crypto/computational claim.
- Outcome: **proved** (Lean exit 0, clean compile). Claim class `proved-under-assumptions`, not universal protocol proof.

## Target (b) — Canonicalization/disposition confluence

- Claim: C-LEAN-02 (active, `proved-under-assumptions`).
- Plan: Lean 4 + Veil. **Spike:** go — confluence of resolving a frozen finite candidate set by the deterministic selector reduces to order-maximality/uniqueness over the Selector order. **Decision:** Lean only; Veil not attempted for the same no-toolchain/no-refinement-claim reason.
- Implementation: `lean/Confluence.lean` (imports Selector); theorem hash `c6c0876d856ca50a9eb8ff3f0b845b16ab6a7094a68a5687161b0022dead01aa`; log/manifest `evidence/C-LEAN-02/run-2026-12-30/`.
- Assumptions/trusted base: finite candidate set encoded as a list with no duplicates; selector total order from `Selector.lean`; no external state/transport claim; standard Lean kernel only.
- Outcome: **proved** (Lean exit 0, clean compile).

## Target (c) — Retained-history horizon invariant

- Claim: C-LEAN-03 (active, `proved-under-assumptions`).
- Plan: TLAPS if naturally temporal TLA+, else Lean 4 + Veil. **Spike:** go in Lean — the eligibility/retained-anchor/rollback-horizon and app-payload-window invariants are natural-number arithmetic statements over symbolic epochs with pinned `max_rewind_commits=5` and `app_payload_past_epoch_limit=5`, so TLAPS was not attempted (recorded limitation; not claimed as pass) and Veil was not attempted for same reason as (a)/(b).
- Implementation: `lean/RetainedHistory.lean`; theorem hash `77f36ff675725f23ab3330d9eaf3c9ad47f0964d5f98ee18eec4238388f37b4b`; log/manifest `evidence/C-LEAN-03/run-2026-12-30/`.
- Assumptions/trusted base: natural-number epoch arithmetic; symbolic epochs; no storage/crypto erasure claim; standard Lean kernel only.
- Outcome: **proved** (Lean exit 0, clean compile).

## Failure/abandonment record

No target failed or was abandoned; all three were completed in Lean. The un-attempted refinement layers (Veil for target a/b/c, TLAPS for target c) are recorded as not attempted due to toolchain/scope limits, not as successful checks. The MDK Lean selector oracle remains `implementation-tested`/oracle-differential and was **not** upgraded by these theorems. Outcomes are also recorded in ADR-006 and claim evidence.