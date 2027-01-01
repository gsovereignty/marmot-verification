# Phase 6 conformance report — tested obligations, codec vectors, model replay and Rust rule port

Date: 2026-12-31 (UTC). Normative pin: `spec-source/` at
`2f213a42850c67d60b731e7b6a6c2161bdc13956`.
> **Correction (2027-01-01, third audit finding C6).** No Marmot implementation
> was exercised in Phase 6. The Rust program described below is a second
> hand-written port of this repository's own obligation-case rules. It links
> no MDK or OpenMLS code, and its agreement with the reference oracle is
> port-to-port agreement. It was previously registered as adapter `mdk` with
> `live_status: supported`; it is now registered as `rule-port-rust`,
> `live_status: unsupported`, and the check is `CHECK-RULE-PORT-ADAPTER`.
> Wherever this report says "implementation run" or "adapter results", read
> "rule-port run". Definition-of-done item 5 (tested obligations run against a
> real implementation) is not met.

Target implementation: none. The local MDK checkout `../mdk` at commit
`a6431708cad39ba098db32811d8bea8b8b235eeb` was the source of the adapter
scaffold only. No network fetch was used.

## What was delivered

1. **Obligation-case corpus for all 151 `tested` obligations.**
   `conformance/generators/obligation_cases.py` defines 409 cases in 16
   families, each citing its `obligation_id` and stating an independent
   expected outcome. `conformance/generators/scenarios.py` appends these
   cases to the generated corpus; `scripts/generate_scenarios.py --seed 0
   --count 180 --json` produces 589 cases (180 base + 409 obligation) with
   corpus digest
   `26ec1d8af138095e2639a9021237e1904f031f728ba06f82d638d9b26da09c41`.
   Every tested obligation in `spec/obligations-triage.yaml` now lists its
   matching `conformance_case_ids`; regenerated `spec/obligations.yaml`
   carries the same links. The 180 base cases cover convergence and the
   domain-specific lifecycle/reinit/authz/welcome/agents/deferred_reclass
   scenarios.
2. **Negative controls per case family.**
   `conformance/negative_controls.yaml` adds `NC-OBL-<FAMILY>` controls for
   all 16 obligation families. `conformance/run_conformance_tests.py` mutates
   one representative trace per family and verifies the validator rejects it
   (does not classify it as `matched`).
3. **Independent codec vectors.**
   `conformance/codec_vectors_test.py` was rewritten from published upstream
   text and vectors (QUIC variable-length canonical encoding from
   `foundation/canonical-encoding.md`; media-type canonicalization and
   `image/jpg` alias; NIP-01 preimage/id example from
   `foundation/application-messages.md` L192-210; suite-slot derivation
   vector in `conformance/corpora/slot_derivation_vector.json`;
   `MarmotPqWelcomeV1` fixed vector from `transports/nostr.md` L513-526),
   with mutated negative controls. It does not derive vectors from oracle
   output. Result: 63 checks, 0 errors.
4. **Model-based replay.**
   `scripts/conformance_model_replay.py` exports Quint ITF traces from
   `protocol/convergence.qnt` with `quint run --out-itf` (seeds 7, 11,
   20261231; max_steps 30; max_samples 10), converts them per
   `conformance/scenario-ir-mapping.md` (which now documents both the Quint
   ITF → neutral scenario mapping and the schema-2.0 MDK Scenario IR mapping),
   and replays them through `conformance/validate_trace.py`. Result: 3 traces,
   93 states, 8 selection replays, 8 disposition replays, 16 matched replays,
   3 non-quiescent disposition skips, 0 errors.
5. **Standalone Rust rule port over the obligation corpus.**
   `conformance/adapters/rule-port-rust/` contains a zero-dependency Rust adapter
   derived from `../mdk/formal/adapter/src/main.rs` and extended to the
   schema-2.0 contract and the `obligation_case` domain.
   `conformance/adapters/run_rule_port_adapter.py` builds it offline with host
   `rustc -O --edition=2021` into a temporary directory, runs all 409
   obligation cases, validates every trace through `validate_trace.py`,
   compares the outcome and canonical projection digest with the corpus
   expectation, confirms an unsupported domain is rejected fail-closed, and
   checks/records `conformance/adapters/rule-port-adapter-results.json`.

## Adapter results against the oracle

- Obligation cases: 409 total, 409 matched, 0 divergent; 16 families.
- Validator classifications: 409 `matched`.
- Non-obligation corpus cases: 180 explicitly unsupported by this adapter and
  rejected with a non-zero exit; this is recorded, not silently omitted.
- Adapter source digest:
  `65dee89949c67f3a37cb25093dfef0d368f1eb56e16852b714ec606f82b7213d`.
- Case-results digest:
  `e5feef3e60ba4bf954127f5cbb501631f02b42ceab4ac189b281b87ac9fb93aa`.
- Results digest: `f35252c49f5d887a783c56317a1c16e6befdbf0b4cd0429d27b88d1c77a23824`.

Per-family case/match counts:

| Family | Cases | Matched | Divergent |
| --- | ---: | ---: | ---: |
| agents | 13 | 13 | 0 |
| application-messages | 10 | 10 | 0 |
| canonical | 63 | 63 | 0 |
| components | 27 | 27 | 0 |
| encoding-media | 45 | 45 | 0 |
| identity | 17 | 17 | 0 |
| json | 16 | 16 | 0 |
| keypackages | 13 | 13 | 0 |
| mls | 18 | 18 | 0 |
| nostr-keypackage | 15 | 15 | 0 |
| nostr-tags | 53 | 53 | 0 |
| nostr-wire | 62 | 62 | 0 |
| policy | 2 | 2 | 0 |
| proofs | 14 | 14 | 0 |
| registries | 12 | 12 | 0 |
| urls | 29 | 29 | 0 |

## Divergences and dispositions

No implementation-vs-oracle divergence remains in the recorded run
(`divergences: []`). During pre-commit development of the generator/oracle
surface, three oracle/rule faults were found and fixed here (not attributed
to MDK or the spec): QUIC varint prefix parsing in the obligation list rule
rejected a valid `0480018002` value; the relay-URL host-case rule compared
the original netloc against its lowercase form instead of using the
lowercase-normalized hostname; and one generated case had a mistyped
`0x0020` input. After fixes, every generated case's oracle outcome equals its
independently stated expected outcome, and the standalone adapter agrees on
all 409 cases. Any future divergence would appear in
`rule-port-adapter-results.json`'s `divergences` list and fail the gate.

## Legacy adapter check

- `../mdk/formal/adapter/src/main.rs` still compiles offline with the host
  `rustc 1.100.1` (`rustc -O --edition=2021`) and emits schema 1.0 for its
  five v1 scenarios. It is standalone (no MDK crate imports). Its v1 CLI and
  schema are retired under `conformance/adapter-contract.md` v2.
- `../whitenoise-android/formal/adapter-ts/adapter.ts` still runs under Node
  v26.5.0 with type stripping and emits schema 1.0. It is likewise a legacy v1
  adapter; no active schema-2.0 adapter exists for Android/iOS/TypeScript.
- Historical reports `reports/MDK-adapter-report.md` and
  `reports/second-adapter-report.md` remain superseded/historical records and
  are not current evidence.

## Honest limitations

- The recorded implementation run is the standalone Rust adapter under
  `conformance/adapters/rule-port-rust/`, derived from the MDK repository adapter
  lineage but **not linked to MDK/OpenMLS crate internals** and not executing
  MDK's production protocol engines. It is a real executable built from
  pinned sources implementing the contracted rule surface for the 409
  obligation cases, not an end-to-end MDK protocol run. No cryptographic
  interoperability or OpenMLS wire behavior is claimed.
- The 180 non-obligation base corpus cases remain exercised only by the
  reference oracle and synthetic defect fixtures, not by the MDK adapter.
- Passing traces prove agreement of this adapter with the oracle on the
  generated cases; they are not a proof of MDK or the protocol.
- Full clean-tree gate results are recorded in `audit-remediation.md`
  Work item 27.
