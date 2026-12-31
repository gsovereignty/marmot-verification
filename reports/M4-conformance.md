# M4 — Neutral conformance contract and adapters — SUPERSEDED / HISTORICAL RECORD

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

Date: 2026-12-30 (UTC). Evidence class: `implementation-tested` only; conformance/trace validation is never proof.

## Published neutral contract v1

| Artifact | Path | Notes |
| --- | --- | --- |
| Neutral trace schema v1 | `conformance/trace.schema.json` | Header (schema version, run ID, adapter ID/version, implementation commit, model/spec revision, config/bounds, seed, sequence/clock basis, redaction flags), ordered events with spec-variable updates, explicit nondeterminism/refusal/unsupported categories, final observed state; no MDK/Quint Connect dependency. Validated by contract test suite. |
| Adapter contract | `conformance/adapter-contract.md` | Neutral CLI/interface, subset reporting explicit (`unsupported_observations`/`unobserved` must be non-empty), no silent omission. |
| Failure artifact schema | `conformance/failure-artifact.schema.json` | P4.3 fields (claim ID, model/spec revision+hash, config/bounds/seed, tool versions, failing event index, expected-vs-observed difference, minimal reproducer commands, adapter/implementation commit, redaction flag, artifact hash). |
| Scenario IR mapping | `conformance/scenario-ir-mapping.md` | MDK-owned Scenario IR <-> neutral schema conversion; MDK types not imported by contract. |
| Privacy policy | `conformance/privacy-policy.md`; ADR-002 | Synthetic-only deterministic-seed corpora; secret/payload key markers forbidden; live-trace ingestion disabled (`live_ingestion: false`); retention rules; residual metadata limits. |
| Synthetic corpus/negative controls | `conformance/scenarios.json`, `negative_controls.yaml`, `corpora/slot_derivation_vector.json` | Five synthetic scenarios (publication_ack_apply, publication_restart, lifecycle_confirm_apply, convergence_select, retained_prune), seed 12345; deliberate defects. |
| Contract test suite | `conformance/contract_test.py` | Schema validation, privacy scan, adapter execution, expectation checks, failure-artifact validation and evidence manifest generation. |

## Contract test results

- Evidence manifests: `evidence/C-CONF-01/run-2026-12-30/manifest.json` (schema/privacy tests), `C-CONF-02/run-2026-12-30/manifest.json` (adapters).
- `contract-test-summary.json`: both adapters pass all 5 positive synthetic scenarios with matching state digests; each adapter detects all **9** deliberate negative-control defects (premature-apply, duplicate-output, replacement-commit, mixed-projection, secret-leak, unsupported-omitted, lost-uncertain, wrong-selector, stale-window), 18 negative-control detections total. Failure artifacts validate against schema v1 under `evidence/C-CONF-02/run-2026-12-30/negative_controls/`.
- Malformed, secret-leaking and unsupported-omitting traces are rejected; schema has no MDK/Quint Connect markers (`evidence/C-CONF-01/run-2026-12-30/schema-tests.json`).
- Codec vector test `codec_vectors_test.py` (C-ENC-01, `implementation-tested` only): suite-slot derivation vector matches canonical SHA-256 preimage/output (`065cc2...014a2`); codec verification remains out of v1 scope.
- Re-running the script after the manifest-circularity patch regenerated manifests against current conformance scripts/schemas; claims `C-CONF-01`, `C-CONF-02`, `C-ENC-01` hold valid manifest hashes.

## Adapters and reports

| Adapter | Location | Independence | Result | Separate report |
| --- | --- | --- | --- | --- |
| MDK Rust adapter | `mdk/formal/adapter/src/main.rs` (binary `target/release/marmot-conformance-adapter`) | Standalone Rust, no MDK/Quint Connect imports | Passes 5 scenarios, fails 9 negative controls; evidence traces and failure artifacts under C-CONF-02 | `reports/MDK-adapter-report.md` |
| Second adapter (TypeScript fallback) | `whitenoise-android/formal/adapter-ts/adapter.ts` (Node v26.5.0 type stripping) | Separate repo/codebase, different implementation, no MDK/Quint Connect dependencies; ADR-005 invokes P4.2/D3 fallback | Passes 5 scenarios with matching digests, fails 9 negative controls | `reports/second-adapter-report.md` |

The planned Android/Kotlin adapter was **not delivered** in this local execution window; ADR-005 records the TypeScript fallback decision and keeps Kotlin adapter as planned future work under the same D3 independence rule. The fallback validates the neutral contract behavior only; it does not validate Kotlin/Android internals.

## Trace validation and failure artifacts

- Trace validation in v1 checks generated synthetic traces against schema v1, privacy/redaction policy, scenario expectations (required action order, unique effective outputs, stable pending identity, deterministic winner, horizon bound, observer consistency) and produces failure artifacts for rejected traces. Traces and failure artifacts are generated/validated by the independent contract suite, not by implementation internals.
- Limitations: a constrained TLC trace-validation runner over compiled specs was not implemented locally; MDK-side Rust property/fuzz/differential test campaign and Android/Kotlin property/fuzz/differential tests were not run in this local window. These remain implementation-side roadmap items recorded in `assurance-case.md` and M6 residual gaps. No implementation/MLS/storage behavior is validated beyond the five synthetic scenarios and negative controls.
- Failure-artifact linking procedure: failures are written as JSON bundles under the run's `negative_controls/` directory and referenced from `contract-test-summary.json`; no secrets/plaintext/real identities are present (privacy scan enforced). Real implementation defects, if found, require a tracked issue with attached artifact.

## Per-claim mutation adequacy

- `claims/mutants.yaml`: 25 targeted model mutants; all 25 are killed (result JSON under `evidence/mutants/`), one or more per model-checked claim; no arbitrary global mutation score is used.
- Every model-checked-bounded claim has >=1 killed mutant; every adapter fails >=1 deliberate defect per covered behavior (9 each). `mutation_gate.py`, `validate_claims.py` and `meta_verify.py` enforce negative-control presence at the claim/evidence level.
- Adapter/test corpus review is recorded in this report; re-review at each milestone is the maintenance plan's responsibility.

## M4 exit gate checklist

| Gate item | Result | Evidence |
| --- | --- | --- |
| (a) Schema v1 + adapter contract published only after security review ADR | pass local via ADR-002 (accepted with live ingestion disabled) | `decisions/ADR-002-conformance-privacy.md`; `conformance/trace.schema.json`; `conformance/adapter-contract.md` |
| (b) MDK adapter and independent second adapter pass contract tests and fail deliberate negative controls | pass (MDK Rust + TypeScript fallback via ADR-005; Kotlin adapter not delivered — gap recorded) | C-CONF-02 summary; adapter reports |
| (c) Trace validation + failure artifact schema/artifacts demonstrated | pass for synthetic contract scenarios | failure-artifact schema; 18 failure artifacts; negative-control summary |
| (d) Synthetic-only corpora, redaction/retention policy, live-ingestion gate verified | pass | `privacy-policy.md`, ADR-002, contract_test privacy checks; live ingestion false |
| (e) Per-claim mutation adequacy enforced | pass | 25/25 model mutants killed; 9 negative controls per adapter; validators |
| (f) Coverage/evidence bundle reviewed and signed | pass local; external `#457` pending | `evidence/milestones/M4/bundle.json`, `evidence/milestones/M4/adapter-and-conformance-evidence.md`; local independent reviewer |

## Limitations

Conformance evidence is implementation-tested, never a proof. Only five synthetic scenarios are covered; Kotlin adapter, constrained TLC trace validation, MDK Rust property/fuzz/differential campaigns and Android replay re-runs were not performed locally. Live-trace ingestion is disabled; no privacy guarantee is made. No SC status upgraded by M4 evidence.