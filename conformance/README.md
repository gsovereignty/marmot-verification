# Neutral conformance contract v1

This directory owns the implementation-neutral conformance surface for Marmot. It has no dependency on MDK or Quint Connect types. Conformance evidence is `implementation-tested`, never proof.

## Files

- `trace.schema.json` — version 1 neutral trace schema (header, ordered events with spec-variable updates, explicit nondeterminism, refusal/unsupported categories, final observed state).
- `adapter-contract.md` — neutral adapter CLI/interface contract and subset-reporting rules.
- `failure-artifact.schema.json` — version 1 failure artifact bundle schema (P4.3).
- `scenario-ir-mapping.md` — mapping from MDK-owned Scenario IR to this neutral schema.
- `privacy-policy.md` — synthetic-only default, redaction, retention and live-ingestion gate.
- `contract_test.py` — neutral contract test suite (schema, privacy negative controls, positive adapters, deliberate defects, failure artifacts).
- `codec_vectors_test.py` — byte-level suite-slot derivation vector check (implementation-tested; not codec verification).
- `scenarios.json` — deterministic synthetic scenario corpus (no live data).
- `negative_controls.yaml` — deliberate defective implementations/traces used as negative controls.
- Adapters: Rust `mdk/formal/adapter/` and independent TypeScript fallback `whitenoise-android/formal/adapter-ts/` (ADR-005).

Live-trace ingestion is disabled in v1 and is represented by `redaction_flags.live_ingestion=false`; enabling it requires the ADR-002 security review gate.

## What gates implementation validation

The implementation-validation PR path (`.github/workflows/formal-pr.yml`) gates only the neutral conformance contract, adapter checks, negative controls and codec vector through `contract_test.py` and `codec_vectors_test.py`. Spec-assurance and governance checks (claim/coverage/manifest/meta-verification, mutation adequacy, dependency/expiry gates, ADR merges, external sign-off, issue bookkeeping, budget audit, `#14` erratum posting and `#3810` follow-ups) are not required to validate an implementation and are not gates on this path.
