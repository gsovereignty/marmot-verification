# Scenario IR and Quint ITF mapping to the neutral trace contract (schema 2.0)

This document defines the one-way mappings into the neutral scenario/trace schema 2.0 used by
`conformance/validate_trace.py`, `conformance/generators/scenarios.py` and
`conformance/run_conformance_tests.py`:

1. **Quint ITF → neutral scenario** for model-based tests. `scripts/conformance_model_replay.py`
   executes `quint run --out-itf` on `protocol/convergence.qnt`, converts every completed
   selection/disposition observation using this mapping, builds a schema 2.0 trace with
   `scenarios.scenario_to_trace`, and replays it through `validate_trace.validate_trace`.
2. **MDK Scenario IR → neutral scenario/trace**. MDK owns
   `mdk/crates/cgka-conformance-simulator/SCENARIO_IR.md` and `MUTATION_MATRIX.md`;
   this mapping stays one-way and imports no MDK or Quint Connect type into the neutral contract.

## Quint ITF → neutral scenario (convergence model)

Source: `protocol/convergence.qnt` (property modules and invariants are checked by their own
checks; this mapping covers the convergence state machine).

### Tagged ITF values

ITF JSON encodes values as tagged objects. The converter decodes them without consulting any
Quint decision function:

| ITF JSON | Python value |
| --- | --- |
| `{"#bigint": "..."}` | integer |
| `{"#set": [...]}` | list of decoded elements |
| `{"#map": [[k, v], ...]}` | dict with stringified keys |
| `{"#tup": [...]}` | list of decoded elements |
| array / object / scalar | recursively decoded |

### State fields (`states[].s`)

- `branches`: map branch id → branch record (fields `id`, `fork_epoch`, `tip_epoch`,
  `tip_priority`, `tip_committer`, `tip_digest`, `commits`, `result_members`,
  `result_admins`, `result_lifecycle`, `witnesses`).
- `commits`: map commit id → standalone retained commit record (`source_epoch`,
  `parent_present`, `kind`).
- `appMsgs`: map message id → app-message record (`mls_epoch`, `decryptable_states`,
  `payload_ok`).
- `clients`: list of client observations (`id`, `passes`, `selected`, `frozen`,
  `frozen_canonical`, `frozen_branches`, `pass_base`, `retained_anchor`, `tip_epoch`,
  `canonical`, `known`, `commit_disp`, `msg_disp`, `commit_rejections`,
  `msg_rejections`, `delivered`).

A client observation is converted only when its `passes` counter strictly increases from the
previous ITF state.

### Selection observation → neutral scenario

For a client pass with `frozen` admitted branch ids, `frozen_canonical` and
`frozen_branches`:

| Model record | Neutral scenario field | Rule |
| --- | --- | --- |
| `frozen_canonical` branch record | `canonical` | `state_id = "state-" + branch.id`, `tip_epoch` integer, `members`/`admins` sorted `result_members`/`result_admins`, `lifecycle` from `result_lifecycle` names (`{0: Stable, 1: PendingPublish, 2: Merging, 3: Recovering, 4: Unrecoverable, 5: Disbanded, 6: Reinitialized}`), `tip_priority` (`0` → `privileged`, otherwise `ordinary`), `tip_committer` string, `tip_digest` integer, `witnesses` as `{message_id, sender_account, branch_epoch, valid_payload}`, `commits` from the branch path commits (`id`, `author`, `priority`, `digest`). |
| each other id in `frozen` | `branches[]` | `id` string; `fork_epoch = divergenceEpoch(canonical, other)` (if canonical id is 1, other.fork_epoch; if other id is 1, canonical.fork_epoch; else minimum of both fork epochs); `tip_epoch`; `base_state = "state-" + id`; same priority/committer/digest/members/admins/lifecycle/witnesses rules as above; `commits` lists only commits after the divergence for branch id 1 (commit epoch = id - 1000). A branch with `tip_epoch <= fork_epoch` is skipped as zero-depth. |
| `pass_base`, `retained_anchor` | `pass_base`, `retained_anchor` | integers |
| — | `policy` | `{}` (model defaults) |
| — | `messages` | `[]` for selection observation |

The expected neutral winner is `"canonical"` when the model's `selected` equals
`frozen_canonical`, otherwise the selected branch id string. The replay trace's
`final_state.canonical_projection.canonical.selected_branch`, `epoch`, `members`, `admins`
and `lifecycle` (members/admins pseudonymized with `p_` prefix as required by schema privacy
rules) must equal these model values.

### Disposition observation → neutral scenario

For a client pass with current view branches (`known` branch ids plus `canonical`):

| Model record | Neutral scenario field | Rule |
| --- | --- | --- |
| current canonical branch (`canonical`) and other view branches | `canonical`, `branches[]` | same branch conversion as selection, with `tip_epoch`, `pass_base` and `retained_anchor` taken from the client observation |
| branch commits in view | `messages[]` | `kind = "commit"`, `source_epoch = retained_anchor`, `fork_epoch = retained_anchor`, `parent_present`/`parent_auth_ok`/`sender_sig_ok`/`authz_ok` true |
| standalone `commits` | `messages[]` | `kind = "commit"`, `source_epoch` integer, `fork_epoch = source_epoch`, `parent_present`/`parent_auth_ok` from `parent_present`, `sender_sig_ok = kind != "bad_signature"`, `authz_ok = kind != "authorization_fail"` |
| `appMsgs` | `messages[]` | `kind = "app"`, `mls_epoch`, `payload_valid = payload_ok`, and `decryptable_states` = view branch ids where the message decrypts under the model rule (`mls_epoch <= branch.tip_epoch` and either same branch or `mls_epoch <= divergenceEpoch(target, other)`); the current canonical branch id is written as `"canonical"` |
| `commit_disp`, `msg_disp`, `delivered` | expected trace `final_state` | `dispositions` union must equal the trace final dispositions; `delivered` sorted must equal the trace delivered set |

The converted scenario is built into a schema 2.0 trace with
`scenarios.scenario_to_trace(scenario, scenario_id=..., seed=...)`. The trace has a header with
deterministic `run_id`, redaction flags, `supported_features: ["convergence"]`, and events for
`init`, each branch/message addition, and `resolve`. `validate_trace(...,
model_path="protocol/convergence.qnt", shrink=False)` must classify every replayed trace as
`matched`.

## MDK Scenario IR → neutral schema 2.0

| MDK Scenario IR concept | Neutral schema 2.0 field | Rule |
| --- | --- | --- |
| scenario id / vector name | `header.scenario_id` | Deterministic synthetic id; unknown ids are rejected, not guessed. |
| initial state / constants | `scenario` fixture + `header.supported_features` | Synthetic bounded values only; no payload/identity material. |
| step / action name | `events[].action_name` | Must be one of the declared convergence actions or a domain action (`agents_tag`, `agents_key`, `agents_setting`, `lifecycle_proposal`, `lifecycle_transition`, `reinit_validate`, `welcome_validate`, `authz_commit`, `deferred_reclass`, `obligation_case`). |
| semantic inputs | `events[].semantic_inputs` | Replayed by `validate_trace._build_domain_scenario`. |
| nondeterministic choice | `events[].nondeterminism_choices` | Explicit object; empty for deterministic steps. |
| refusal / unsupported | `events[].observation_status` + `refusal_category`, `header.unsupported_observations`, `final_state.unobserved_fields` | Categories: malformed, unknown_group, stale, deferred, unsupported, privacy_redacted; every unsupported step must be listed in `unobserved_fields`. |
| observation snapshot | `events[].observations` and `final_state` | Required observation keys: `canonical_state_projection_digest`, `canonical_epoch`, `selected_branch_digest`, `membership_admin_lifecycle_projection`, `dispositions`, `delivered`, `invalidated`, `stale`, `deferred`, `event_records`. |
| determinism seed | `header.scenario_seed` | Fixed integer seed. |
| trace id / commit | `header.run_id`, `header.adapter_id`, `header.adapter_version`, `header.implementation_commit`, `header.spec_commit`, `header.model_revision`, `header.toolchain_digest` | `run_id = "run-" + sha256(canonical_json(header fields))[:24]`; exact implementation commit, no real identity. |
| mutation/defect | `--defect` adapter CLI or `defect_mode` | Synthetic defect modes applied after conforming generation; see `conformance/adapters/defect_modes.py`. |

## Privacy and independence

- No MDK or Quint Connect type is imported into the neutral contract.
- Every identity field in a trace is pseudonymized (`p_`, `anon_`, or `acct_` prefix);
  payload plaintext, keys and signatures are never copied into traces.
- Conversion reads recorded model state only; it never calls a model decision function for the
  expected replay result.
