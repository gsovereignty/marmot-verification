# Neutral adapter contract v1

## Interface

An adapter is an executable with no MDK or Quint Connect dependency and this command-line interface:

```sh
<adapter> --scenario <neutral-scenario-id> --seed <uint64> [--defect <negative-control-id>]
```

It writes exactly one JSON document conforming to `trace.schema.json` to stdout and exits 0 for a completed run. A deliberate negative control may either exit non-zero or emit a defective trace; the neutral contract suite must reject it. Diagnostics go to stderr.

## Required semantics

1. **Header completeness.** Every trace includes schema version, run id, adapter id/version, implementation commit, model/spec revision, config/bounds, seed, sequence/clock basis, redaction flags, the supported subset, and explicit unsupported observations.
2. **Events.** Events are ordered by action index and logical step clock. Each event names the model action, reports parameters, reports specification-variable updates (not full values by default), and declares any nondeterministic choice and its domain. Refusals use a refusal category.
3. **Subset reporting.** An adapter may support a subset of model actions/scenarios, but it MUST list that subset and MUST list every unsupported/unobserved observation in `header.unsupported_observations` and `final_state.unobserved`. Silent omission is a contract violation.
4. **Final state.** The final state reports abstract specification variables, observed facts, unobserved facts, and a SHA-256 digest of the synthetic state representation.
5. **Privacy.** Synthetic model-generated inputs only; payload plaintext, keys, signatures and real identities are never present; identities use per-run pseudonyms; live ingestion is false. A trace containing a forbidden marker or extra field fails the contract suite.
6. **Negative controls.** A separate defect mode exists for each covered behaviour so the suite can confirm the adapter's traces fail closed. Defect modes are test-only and never enabled in production or shared corpora.

## Covered v1 scenarios

- `publication_ack_apply` — prepare, attempt, confirmed acknowledgement, canonical apply, observer effect emitted once.
- `publication_restart` — uncertain publication survives restart with stable identity.
- `lifecycle_confirm_apply` — publication confirmation and local canonical advance under gates.
- `convergence_select` — deterministic tie-broken branch selection from admitted evidence.
- `retained_prune` — retained anchor pruning within the rollback horizon.

Unsupported in v1 adapters: Welcome delivery/retry, full inbound classification matrix, identity/KeyPackage crypto operations, ReInit, MLS/OpenMLS internals, storage/FFI/crash interleavings and Rust refinement. These are reported explicitly, not silently omitted.
