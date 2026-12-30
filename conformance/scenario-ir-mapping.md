# Scenario IR ↔ neutral trace mapping

MDK owns `mdk/crates/cgka-conformance-simulator/SCENARIO_IR.md` and `MUTATION_MATRIX.md`. This mapping is one-way: MDK Scenario IR imports into neutral scenario inputs; no MDK or Quint Connect type is imported into the neutral contract.

| MDK Scenario IR field | Neutral v1 field | Rule |
| --- | --- | --- |
| scenario id / vector name | `--scenario` id | Deterministic synthetic mapping in `scenarios.json`; unknown IDs are rejected, not guessed. |
| initial state / constants | scenario fixture + header `config_bounds` | Only synthetic bounded values; redact any payload/identity material. |
| step / action name | `events[].action` | Must match a declared model action for the supported subset; otherwise report unsupported. |
| nondeterministic choice / schedule | `events[].nondeterminism` | Include choice and declared finite domain; never leave implicit. |
| state / observation snapshot | `events[].spec_var_updates` and `final_state.spec_vars` | Convert to specification-variable updates by default; do not copy full implementation values. |
| refusal / malformed input | `events[].observation_status` + `refusal_category` | Categories: malformed, unknown_group, stale, deferred, unsupported, privacy_redacted. |
| mutation/differential seed | `header.seed` | Deterministic; committed corpora use fixed seeds. |
| trace id / commit | `header.run_id`, `header.implementation_commit` | Stable run id and exact implementation commit, no real identity. |

The Rust adapter implementation lives in `mdk/formal/adapter/` and contains its own Scenario IR conversion layer for the covered scenarios; the Android TypeScript fallback lives in `whitenoise-android/formal/adapter-ts/` and implements the same neutral contract independently.
