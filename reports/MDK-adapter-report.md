# MDK Rust conformance adapter report — SUPERSEDED / HISTORICAL RECORD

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

Date: 2026-12-30 (UTC). Evidence class: `implementation-tested` only (C-CONF-02); never a proof of MDK or the protocol.

## Implementation and independence

- Path: `mdk/formal/adapter/src/main.rs` (Cargo package `marmot-conformance-adapter` v1.0.0, edition 2021, zero crate dependencies), built in release mode to `mdk/formal/adapter/target/release/marmot-conformance-adapter` with `rustc 1.96.0`.
- Present as a local working-tree addition in the sibling `mdk` repository at baseline commit `a6431708cad39ba098db32811d8bea8b8b235eeb`; not committed or pushed upstream. Trace headers record `implementation_commit: a643170` and `model_spec_revision: marmot-spec-2f213a4`.
- Implements the neutral trace contract v1 directly from `conformance/adapter-contract.md` and `scenarios.json`; imports no MDK crate types and no Quint Connect types. It is a standalone contract adapter, not a wrapper around MDK internals.

## Coverage and results

| Scenario | Positive trace | Negative controls detected |
| --- | --- | --- |
| `publication_ack_apply` | passed; matching digests with second adapter | premature-apply, duplicate-output, replacement-commit, mixed-projection, secret-leak, unsupported-omitted |
| `publication_restart` | passed | lost-uncertain |
| `lifecycle_confirm_apply` | passed | (covered by shared negative controls on other scenarios) |
| `convergence_select` | passed | wrong-selector |
| `retained_prune` | passed | stale-window |

- `evidence/C-CONF-02/run-2026-12-30/contract-test-summary.json`: all 5 positive scenarios passed with matching state digests; **9** deliberate negative controls detected by this adapter; failure artifacts written and validated against `failure-artifact.schema.json` (18 artifacts total across both adapters).
- Traces are committed under `evidence/C-CONF-02/run-2026-12-30/traces/mdk-rust-adapter_*.json`; headers declare `live_ingestion: false`, `synthetic_only: true`, redaction flags true, explicit supported subset and `unsupported_observations` (`welcome_delivery`, `reinit`, `identity_crypto`, `mls_openmls`, `rust_refinement`, `metadata_privacy`).
- Privacy scan enforced by contract suite: payload plaintext/keys/signatures/real identities forbidden; secret-leak negative control is rejected with schema/privacy errors.

## Scope, limits and gaps

- Covers only the five synthetic deterministic-seed scenarios (seed 12345) at the contract level; it does not exercise real MDK storage/MLS/network code, Rust interleaving, SQLite/WAL, FFI/OpenMLS or transport behavior.
- MDK-side Rust property/fuzz/differential test campaigns for covered behaviours and a constrained TLC trace-validation runner were not run/implemented locally; these remain implementation-side roadmap items.
- Upstream MDK CI lane wiring and commit of `adapter/` into `mdk` are pending external repository actions.
- Conformance evidence is implementation-tested; it does not upgrade any SC status (SC-057/SC-061 remain `Unverified`) and is not proof.