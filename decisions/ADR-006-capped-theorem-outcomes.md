# ADR-006 — Capped unbounded theorem targets: spike decisions and outcomes

- Status: accepted for local program execution (external maintainer merge/linkage pending)
- Date: 2026-12-30 (UTC)
- Theorem specialist / formal lead / independent reviewer: signed locally

## Context

Plan T5.2 and D4 cap the theorem program at three targets with a one-week feasibility spike and up to three weeks implementation each (~12 engineer-weeks total). Each target must have a written go/no-go and recorded outcome, including failures; no silent drop; claim classes must stay honest.

## Decision and outcomes

1. **Target (a) — selector order/totality/deterministic tie-break (C-LEAN-01).** Spike: go. Implemented as self-contained Lean 4.33.1 proof `lean/Selector.lean`; compiles cleanly with standard kernel only, no Mathlib, no `sorry`/`admit`; proof hash `dab51d8f791efdf036a34b8097ebf5522c6c99b3e37dba581f51e19c6b83d7a6`; manifest `evidence/C-LEAN-01/run-2026-12-30/manifest.json`. Outcome: proved under recorded symbolic assumptions. Veil refinement was not attempted because no pinned Veil toolchain exists and v1 makes no Rust-refinement claim; recorded limitation, not a pass.
2. **Target (b) — canonicalization/disposition confluence (C-LEAN-02).** Spike: go. Implemented as `lean/Confluence.lean` importing Selector; clean compile; proof hash `c6c0876d856ca50a9eb8ff3f0b845b16ab6a7094a68a5687161b0022dead01aa`; manifest `evidence/C-LEAN-02/run-2026-12-30/manifest.json`. Outcome: proved under recorded assumptions. Veil not attempted (same reason).
3. **Target (c) — retained-history horizon invariant (C-LEAN-03).** Spike: go in Lean. Plan allowed TLAPS if naturally temporal TLA+, else Lean 4 + Veil; the invariant was formalized directly as natural-number arithmetic over symbolic epochs with pinned `max_rewind_commits=5` and `app_payload_past_epoch_limit=5`, so TLAPS was not attempted (recorded limitation, not a pass) and Veil was not attempted. Implemented as `lean/RetainedHistory.lean`; clean compile; proof hash `77f36ff675725f23ab3330d9eaf3c9ad47f0964d5f98ee18eec4238388f37b4b`; manifest `evidence/C-LEAN-03/run-2026-12-30/manifest.json`. Outcome: proved under recorded assumptions.

No target failed or was abandoned. The three targets did not exceed the target count cap; no external specialist engagement occurred; exact person-hours were not metered locally and remain subject to external maintainer audit. Full logs are in `reports/theorem-targets.md`.

## Alternatives

- Attempt Veil refinement: rejected locally because the toolchain is not pinned and no Rust-refinement claim is in v1 scope.
- Attempt TLAPS for target (c): not needed for the chosen Lean natural-number formalization; recorded as un-attempted rather than a failed proof.
- Drop un-attempted layers silently: rejected; they are explicit limitations in the assurance case and M6 residual gaps.

## Consequences

C-LEAN-01..03 hold `proved-under-assumptions` with explicit assumptions and no computational/crypto/implementation-refinement claim. The MDK Lean selector oracle remains `implementation-tested`/oracle-differential (`evidence/oracle-registration.json`) and was not upgraded by these proofs. Future Veil/TLAPS work requires a new ADR and budget.