# Neutral adapter contract v2

## Interface

An active adapter is an executable with no MDK or Quint Connect dependency. The
schema-2.0 contract uses:

```sh
<adapter> --scenario-file <scenario.json> --scenario-id <neutral-scenario-id> --seed <uint64>
```

The scenario file is the neutral scenario object from the generated corpus
(`scenario` in `conformance/corpus/generated/corpus.json`), including its
`domain` and domain-specific inputs. It writes exactly one JSON document
conforming to `trace.schema.json` (schema 2.0) to stdout and exits 0 for a
completed run. Diagnostics go to stderr. An unsupported scenario domain or
feature MUST be rejected fail-closed with a non-zero exit and an explicit
diagnostic; silent omission is a contract violation.

The legacy v1 interface (`<adapter> --scenario <id> --seed <uint64>
[--defect <id>]`, schema 1.0, five synthetic scenarios) is retired and kept
only in historical records (`reports/MDK-adapter-report.md`,
`reports/second-adapter-report.md`) and the legacy scenario list in
`scenarios.json`. It is not used by the active corpus, validator or gate.

## Required semantics

1. **Header completeness.** Every trace includes `schema_version: "2.0"` and a
   header with `run_id`, `adapter_id`, `adapter_version`,
   `implementation_commit`, `implementation_tree_digest`, `spec_commit`,
   `model_revision`, `toolchain_digest`, `scenario_id`, `scenario_seed`,
   `redaction_flags`, `supported_features` and `unsupported_observations`.
   `run_id` is derived deterministically from the canonical header identity
   payload. Unknown header fields are rejected.
2. **Events.** Events are ordered by `step_index`. Each event reports
   `action_name`, `semantic_inputs`, deterministic `nondeterminism_choices`,
   `observation_status`, `refusal_category`, `pre_state_digest`,
   `post_state_digest` and the redacted `observations` projection; unknown
   event or observation fields are rejected.
3. **Subset reporting.** An adapter may support a subset of scenario domains
   and features, but it MUST list its supported features in
   `header.supported_features`, declare unsupported observations explicitly,
   and fail closed on requests outside its subset. The adapter registry
   (`conformance/adapters/adapters.yaml`) records the supported features and
   any limitation. Silent omission is a contract violation.
4. **Final state.** The final state reports the canonical semantic projection,
   dispositions, delivered/deferred/invalidated/stale sets, unobserved facts
   and a SHA-256 digest of the canonical projection.
5. **Privacy.** Synthetic model-generated inputs only; payload plaintext, keys,
   signatures and real identities are never present; identities use per-run
   pseudonyms; live ingestion is false. A trace containing a forbidden marker
   or extra field fails the contract suite.
6. **Negative controls.** `conformance/negative_controls.yaml` carries
   negative controls for the covered case families, and the conformance suite
   verifies that a mutated trace is rejected instead of matching. Defect
   modes are test-only and never enabled in production or shared corpora.
7. **Determinism.** Re-running an adapter over the same scenario and seed
   produces the same semantic trace projection and digest, so the committed
   results can be checked by re-execution.

## Real-implementation adapter (mdk-engine)

`conformance/adapters/mdk-engine/` is the one adapter that deliberately links
implementation code: MDK's `cgka-traits`, `cgka-engine` and
`transport-nostr-peeler` at the pinned MDK commit (registry entry `mdk`,
trace `adapter_id: mdk-engine`). The "no MDK dependency" rule above applies to
the contract and reference adapters, not to an adapter whose purpose is to
exercise MDK. It decides each supported obligation case with an MDK public
function and rejects every other case or domain fail-closed (exit 3
`unsupported feature:` / exit 2 `unsupported scenario domain:`). Runner:
`conformance/adapters/run_mdk_engine_adapter.py`; results:
`conformance/adapters/mdk-engine-adapter-results.json`; report:
`reports/mdk-engine-conformance.md`.

## Covered scenario domains

The generated corpus contains the obligation-case domain plus the base
protocol domains. The adapter registry records which adapter supports which
subset:

- `obligation_case` — tested-obligation rule cases (151 tested obligations,
  409 cases across 16 families); supported by the standalone Rust rule port
  (`conformance/adapters/rule-port-rust/`, runner
  `conformance/adapters/run_rule_port_adapter.py`).
- Base protocol domains — convergence, lifecycle, reinit, authz, welcome,
  agents and deferred_reclass scenarios (124 base cases in the current
  corpus) exercised by the reference-conforming adapter and synthetic defect
  fixtures. The standalone Rust rule port explicitly rejects these domains.

## Standalone Rust rule port results

`conformance/adapters/rule-port-adapter-results.json` records the last checked
search/build/run of the standalone Rust adapter derived from
`../mdk/formal/adapter/src/main.rs` at commit `a6431708cad3` using the host
`rustc` offline. The adapter does not link MDK or OpenMLS crate internals;
it is a standalone Rust implementation of the contracted rule surface. Every
divergence from the oracle (if any) is recorded in the `divergences` list and
fails the check; none is suppressed.
