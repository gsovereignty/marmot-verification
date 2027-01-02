# Independent review packet — protocol-core/group-state.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 25; verified: 25.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `protocol-core/group-state.md#convergence-status@L183-L184/1` | MUST NOT | Transport synchronization is a separate availability condition and MUST NOT be inferred from `Settled`. (`protocol-core/group-state.md` L183-L184) | verified | P-GS-CONVSTATUS-01 |  |
| `protocol-core/group-state.md#convergence-status@L191-L191/2` | STRUCTURAL | \| `Syncing`          \| `Stable`, `Recovering`                  \| bounded pass still collecting selection-relevant input         \| (`protocol-core/group-state.md` L191-L191) | verified | P-GS-CONVSTATUS-01 |  |
| `protocol-core/group-state.md#convergence-status@L192-L192/3` | STRUCTURAL | \| `Resolving`        \| `Stable`, `Recovering`                  \| frozen-batch fixed-point work; no waiting or new input         \| (`protocol-core/group-state.md` L192-L192) | verified | P-GS-CONVSTATUS-01 |  |
| `protocol-core/group-state.md#convergence-status@L193-L193/4` | STRUCTURAL | \| `Settled`          \| `Stable`, `Disbanded`, `Reinitialized` \| fixed point reached and any selected branch applied            \| (`protocol-core/group-state.md` L193-L193) | verified | P-GS-CONVSTATUS-01 |  |
| `protocol-core/group-state.md#convergence-status@L194-L194/5` | STRUCTURAL | \| `Blocked`          \| `Stable`, `Recovering`, `Unrecoverable` \| needs retained material, a repair path, or local resources     \| (`protocol-core/group-state.md` L194-L194) | verified | P-GS-CONVSTATUS-01 |  |
| `protocol-core/group-state.md#group-state@L5-L6/1` | MAY | A client MAY temporarily hold candidate or pending state, but only one state is visible as the group's canonical state. (`protocol-core/group-state.md` L5-L6) | verified | P-GS-CANON-01 |  |
| `protocol-core/group-state.md#legal-transitions@L120-L121/1` | MUST | A client MUST reject a local group-state commit while the group is in `PendingPublish`, `Merging`, `Recovering`, or `Unrecoverable`. (`protocol-core/group-state.md` L120-L121) | verified | P-GS-COMMIT-01, P-LIFE-TRANS-01 |  |
| `protocol-core/group-state.md#legal-transitions@L121-L122/7` | DECLARATIVE | A `Disbanded` client rejects all local and inbound group traffic. (`protocol-core/group-state.md` L121-L122) | verified | P-GS-TERM-01, P-LIFE-TERM-01 |  |
| `protocol-core/group-state.md#legal-transitions@L122-L126/8` | DECLARATIVE | A `Reinitialized` client rejects all local outbound commits and application payloads on `G_old`, preserves `G_old` history read-only, and retains `ReInitInfo` to authenticate its successor group `G_new` ([reinit.md](./reinit.md)), erasing `resumption_psk_secret` immediately once `G_new` is installed. (`protocol-core/group-state.md` L122-L126) | verified | P-GS-REINIT-01, P-LIFE-TERM-01 |  |
| `protocol-core/group-state.md#legal-transitions@L128-L128/2` | MAY | Inbound group messages MAY be retained in any non-`Stable` state. (`protocol-core/group-state.md` L128-L128) | verified | P-GS-RETAIN-01 |  |
| `protocol-core/group-state.md#legal-transitions@L131-L131/3` | MUST NOT | - during `PendingPublish` and `Merging`, retained inbound MUST NOT be applied to canonical group state; (`protocol-core/group-state.md` L131-L131) | verified | P-GS-RETAIN-01 |  |
| `protocol-core/group-state.md#legal-transitions@L134-L135/4` | MUST NOT | - during `Unrecoverable`, retained inbound MUST NOT be applied to canonical group state until a verified repair path restores, repairs, or replaces the local group state; (`protocol-core/group-state.md` L134-L135) | verified | P-GS-RETAIN-01 |  |
| `protocol-core/group-state.md#legal-transitions@L140-L141/5` | MAY | While a group is in `Recovering`, a client MAY process or reprocess retained input to build candidate branches, score them, and select a canonical branch. (`protocol-core/group-state.md` L140-L141) | verified | P-GS-RECOVER-01 |  |
| `protocol-core/group-state.md#legal-transitions@L141-L142/6` | MUST NOT | That processing MUST NOT release outbound work or emit delivered app payloads until the selected branch has been applied and the lifecycle returns to `Stable`. (`protocol-core/group-state.md` L141-L142) | verified | P-GS-RECOVER-01 |  |
| `protocol-core/group-state.md#lifecycle-states@L12-L12/1` | MAY | Normal inbound processing and outbound work MAY proceed. (`protocol-core/group-state.md` L12-L12) | verified | P-GS-STABLE-01 |  |
| `protocol-core/group-state.md#lifecycle-states@L26-L28/2` | MUST | It means that this client MUST repair its group state, restore retained material, rejoin, or discard the local group copy before it can safely send or apply more group traffic. (`protocol-core/group-state.md` L26-L28) | verified | P-GS-UNREC-01 |  |
| `protocol-core/group-state.md#lifecycle-states@L34-L34/3` | MAY | `Stable` is the only state where a client MAY prepare a new local group-state commit. (`protocol-core/group-state.md` L34-L34) | verified | P-GS-COMMIT-01 |  |
| `protocol-core/group-state.md#lifecycle-states@L34-L35/4` | MUST | Outbound app payloads are also held while convergence input is unresolved, because they MUST be encrypted against the selected canonical state. (`protocol-core/group-state.md` L34-L35) | verified | P-GS-OUTBOUND-01 |  |
| `protocol-core/group-state.md#local-actions-during-convergence@L212-L213/1` | MUST NOT | When convergence status is `Syncing`, `Resolving`, or `Blocked`, a client MUST NOT prepare a group-state change or encrypt an app payload against the unresolved state. (`protocol-core/group-state.md` L212-L213) | verified | P-GS-OUTBOUND-01 |  |
| `protocol-core/group-state.md#local-actions-during-convergence@L213-L214/2` | MAY | It MAY queue the local intent until the group settles or reject it as locally unavailable; the queue representation and user-visible behavior are application concerns. (`protocol-core/group-state.md` L213-L214) | verified | P-GS-OUTBOUND-01 |  |
| `protocol-core/group-state.md#local-actions-during-convergence@L220-L221/3` | MUST NOT | A staged commit created before branch selection MUST NOT be reused after convergence changes the canonical state. (`protocol-core/group-state.md` L220-L221) | verified | P-GS-STAGED-01 |  |
| `protocol-core/group-state.md#unrecoverable-cases@L158-L158/1` | MUST NOT | A client in `Unrecoverable` MUST NOT choose the current local state merely because it is the only state available. (`protocol-core/group-state.md` L158-L158) | verified | P-GS-UNREC-01 |  |
| `protocol-core/group-state.md#unrecoverable-cases@L158-L159/2` | MUST | It MUST stop applying group-state changes until it has a verified repair path. (`protocol-core/group-state.md` L158-L159) | verified | P-GS-UNREC-01 |  |
| `protocol-core/group-state.md#unrecoverable-cases@L162-L163/3` | MAY | A wholly unapplied frozen batch MAY instead be abandoned and recollected only under the all-input restart exception in that document. (`protocol-core/group-state.md` L162-L163) | verified | P-GS-ABANDON-01 |  |
| `protocol-core/group-state.md#unrecoverable-cases@L166-L167/4` | MAY | A repair path MAY restore retained state, rejoin through MLS, or use another recovery method defined by a future protocol-core document. (`protocol-core/group-state.md` L166-L167) | verified | P-GS-UNREC-01 |  |

## Properties and cited sentences side by side

### P-GS-ABANDON-01 — A frozen batch is abandoned only under the all-input restart exception

- Status: `active`; claimed evidence class: `bounded-antecedent-unreached`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_ABANDON_01`.
- Formal statement: Every abandon event is for a nonempty frozen batch; an abandoned event has the all-input restart exception set, and without the exception the batch is not abandoned (group-state.md L162-L163).
- Expected falsification / finding: A frozen batch is abandoned without the all-input restart exception.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"lifecycle_states":7},"soundness_note":"Frozen-batch abstraction over message-id sets; durable storage and collection are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#unrecoverable-cases@L162-L163/3` (protocol-core/group-state.md L162-L163, disposition `verified`, status `normative`): "A wholly unapplied frozen batch MAY instead be abandoned and recollected only under the all-input restart exception in that document."

### P-GS-CANON-01 — Only one canonical group state is visible; candidate and pending states stay hidden

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_CANON_01`.
- Formal statement: At every reachable state the visible canonical-state set has exactly one member matching canonical_id; held candidate states and a pending local commit are not visible as canonical state, and recorded canonical epoch history never exceeds the current canonical epoch (group-state.md L5-L6).
- Expected falsification / finding: A pending or candidate state becomes visible alongside the canonical state.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"lifecycle_states":7},"soundness_note":"Event-level abstraction over canonical visibility; byte encodings and storage are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#group-state@L5-L6/1` (protocol-core/group-state.md L5-L6, disposition `verified`, status `normative`): "A client MAY temporarily hold candidate or pending state, but only one state is visible as the group's canonical state."

### P-GS-COMMIT-01 — Local group-state commit is prepared only in Stable and rejected in the other lifecycle states

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_COMMIT_01`.
- Formal statement: Every commit event with outcome prepared has state Stable and status Settled; events in PendingPublish, Merging, Recovering, Unrecoverable, Disbanded or Reinitialized are rejected; queued commits happen only in Stable outside Settled; and the local_commit_prepared transition is Stable -> PendingPublish (group-state.md L34, L120-L121).
- Expected falsification / finding: A local commit is prepared while PendingPublish, Merging, Recovering or Unrecoverable.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"lifecycle_states":7},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Event-level commit intent abstraction; the publish lifecycle is represented by its states, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#legal-transitions@L120-L121/1` (protocol-core/group-state.md L120-L121, disposition `verified`, status `normative`): "A client MUST reject a local group-state commit while the group is in `PendingPublish`, `Merging`, `Recovering`, or `Unrecoverable`."
  - `protocol-core/group-state.md#lifecycle-states@L34-L34/3` (protocol-core/group-state.md L34-L34, disposition `verified`, status `normative`): "`Stable` is the only state where a client MAY prepare a new local group-state commit."

### P-GS-CONVSTATUS-01 — Convergence status stays within legal lifecycle combinations and Settled does not infer transport synchronization

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_CONVSTATUS_01`.
- Formal statement: Convergence status is one of Syncing, Resolving, Settled or Blocked and pairs legally with every lifecycle state except PendingPublish/Merging where it is not meaningful; every recorded status transition preserves legal pairs; Recovering never has Settled; and a transition to Settled never changes the transport_sync value (group-state.md L176-L199, L183-L184).
- Expected falsification / finding: A convergence status appears in an illegal lifecycle state or Settled flips transport synchronization.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"lifecycle_states":7},"soundness_note":"Status/lifecycle pair abstraction; collection timers and transport availability are logical flags, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#convergence-status@L183-L184/1` (protocol-core/group-state.md L183-L184, disposition `verified`, status `normative`): "Transport synchronization is a separate availability condition and MUST NOT be inferred from `Settled`."
  - `protocol-core/group-state.md#convergence-status@L191-L191/2` (protocol-core/group-state.md L191-L191, disposition `verified`, status `normative`): "\| `Syncing`          \| `Stable`, `Recovering`                  \| bounded pass still collecting selection-relevant input         \|"
  - `protocol-core/group-state.md#convergence-status@L192-L192/3` (protocol-core/group-state.md L192-L192, disposition `verified`, status `normative`): "\| `Resolving`        \| `Stable`, `Recovering`                  \| frozen-batch fixed-point work; no waiting or new input         \|"
  - `protocol-core/group-state.md#convergence-status@L193-L193/4` (protocol-core/group-state.md L193-L193, disposition `verified`, status `normative`): "\| `Settled`          \| `Stable`, `Disbanded`, `Reinitialized` \| fixed point reached and any selected branch applied            \|"
  - `protocol-core/group-state.md#convergence-status@L194-L194/5` (protocol-core/group-state.md L194-L194, disposition `verified`, status `normative`): "\| `Blocked`          \| `Stable`, `Recovering`, `Unrecoverable` \| needs retained material, a repair path, or local resources     \|"

### P-GS-OUTBOUND-01 — Unresolved convergence blocks group-state changes and app-payload encryption

- Status: `active`; claimed evidence class: `bounded-antecedent-unreached`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_OUTBOUND_01`.
- Formal statement: No commit or app-payload intent with prepared outcome occurs while convergence status is Syncing, Resolving or Blocked; events at those statuses are queued or rejected, and prepared intents appear only at Settled (group-state.md L34-L35, L212-L214).
- Expected falsification / finding: An outbound app payload or commit is prepared during Syncing, Resolving or Blocked.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"lifecycle_states":7},"soundness_note":"Convergence status and intent-outcome abstraction; encryption against canonical state is modeled as a gating outcome, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#lifecycle-states@L34-L35/4` (protocol-core/group-state.md L34-L35, disposition `verified`, status `normative`): "Outbound app payloads are also held while convergence input is unresolved, because they MUST be encrypted against the selected canonical state."
  - `protocol-core/group-state.md#local-actions-during-convergence@L212-L213/1` (protocol-core/group-state.md L212-L213, disposition `verified`, status `normative`): "When convergence status is `Syncing`, `Resolving`, or `Blocked`, a client MUST NOT prepare a group-state change or encrypt an app payload against the unresolved state."
  - `protocol-core/group-state.md#local-actions-during-convergence@L213-L214/2` (protocol-core/group-state.md L213-L214, disposition `verified`, status `normative`): "It MAY queue the local intent until the group settles or reject it as locally unavailable; the queue representation and user-visible behavior are application concerns."

### P-GS-RECOVER-01 — Recovering replays retained input as candidate material without releasing outbound or delivered payloads

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_RECOVER_01`.
- Formal statement: Replay events occur only in Recovering and only as candidate material; Recovering transitions stay within the legal recovery edges; canonical state changes only at branch application; no prepared outbound or delivered app payload is emitted while Recovering, and delivery occurs only in Stable at Settled (group-state.md L140-L142).
- Expected falsification / finding: Recovering releases outbound work or emits a delivered app payload before returning to Stable.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"lifecycle_states":7},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Branch-selection and delivery event abstraction; candidate scoring internals are collapsed to selection events, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#legal-transitions@L140-L141/5` (protocol-core/group-state.md L140-L141, disposition `verified`, status `normative`): "While a group is in `Recovering`, a client MAY process or reprocess retained input to build candidate branches, score them, and select a canonical branch."
  - `protocol-core/group-state.md#legal-transitions@L141-L142/6` (protocol-core/group-state.md L141-L142, disposition `verified`, status `normative`): "That processing MUST NOT release outbound work or emit delivered app payloads until the selected branch has been applied and the lifecycle returns to `Stable`."

### P-GS-REINIT-01 — Reinitialized predecessor rejects old-group traffic, preserves history and erases the resumption PSK on G_new install

- Status: `active`; claimed evidence class: `inductive-bounded-prestate`; checker: `apalache-inductive`; scope: `inductive`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_REINIT_01`.
- Formal statement: In Reinitialized the group is Settled with canonical_epoch at terminal_epoch, retains ReInitInfo, keeps history read-only, rejects inbound/commit/app/delivery traffic on G_old, has no outgoing transition, and has no resumption PSK installed once G_new is installed while holding it before that point (group-state.md L122-L126).
- Expected falsification / finding: A Reinitialized predecessor accepts old-group traffic or fails to erase resumption_psk_secret when G_new is installed.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"generator_list_cap":3,"lifecycle_states":7,"message_ids":3},"soundness_note":"Inductive invariant IND_P_GS_REINIT_01 of protocol/group_state.qnt (P_GS_REINIT_01, a type invariant and the lemma that G_new is installed only on a Reinitialized predecessor) checked by Apalache from every generated state, unbounded in trace length and in every integer field (epochs, ids, counters). Pre-state lists (event logs and the candidate list) are generated with at most 3 entries; every log is append-only and read by no update, selectBranch reads candidates only through \"some entry has this branch kind\", and the log conjuncts are per entry, so the check covers logs of any length by that argument, which is not machine-checked. PSK bytes and ReInitInfo encoding are dropped."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#legal-transitions@L122-L126/8` (protocol-core/group-state.md L122-L126, disposition `verified`, status `normative`): "A `Reinitialized` client rejects all local outbound commits and application payloads on `G_old`, preserves `G_old` history read-only, and retains `ReInitInfo` to authenticate its successor group `G_new` ([reinit.md](./reinit.md)), erasing `resumption_psk_secret` immediately once `G_new` is installed."

### P-GS-RETAIN-01 — Inbound retention by lifecycle state, non-application while pending or unrecoverable, and terminal rejection

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_RETAIN_01`.
- Formal statement: Inbound messages are applied linearly or after repair only in Stable at Settled; in PendingPublish, Merging and Unrecoverable they are only retained and never applied; in Disbanded and Reinitialized they are rejected and not retained (group-state.md L128-L135, L121-L122).
- Expected falsification / finding: Retained inbound is applied during PendingPublish, Merging or Unrecoverable, or a terminal state retains inbound.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"lifecycle_states":7},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Message identity abstraction; message bytes and MLS processing are dropped while retention/application classification is preserved, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#legal-transitions@L128-L128/2` (protocol-core/group-state.md L128-L128, disposition `verified`, status `normative`): "Inbound group messages MAY be retained in any non-`Stable` state."
  - `protocol-core/group-state.md#legal-transitions@L131-L131/3` (protocol-core/group-state.md L131-L131, disposition `verified`, status `normative`): "- during `PendingPublish` and `Merging`, retained inbound MUST NOT be applied to canonical group state;"
  - `protocol-core/group-state.md#legal-transitions@L134-L135/4` (protocol-core/group-state.md L134-L135, disposition `verified`, status `normative`): "- during `Unrecoverable`, retained inbound MUST NOT be applied to canonical group state until a verified repair path restores, repairs, or replaces the local group state;"

### P-GS-STABLE-01 — Stable at Settled permits normal inbound processing and outbound work

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_STABLE_01`.
- Formal statement: Inbound events recorded at Stable with convergence Settled classify as applied, commit/app intent events recorded at Stable with Settled prepare, and emitted app payloads at that point are delivered (group-state.md L12).
- Expected falsification / finding: Stable at Settled does not process inbound or prepare normal outbound work.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"lifecycle_states":7},"soundness_note":"Event-level abstraction over Stable normal traffic; encryption and MLS application are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#lifecycle-states@L12-L12/1` (protocol-core/group-state.md L12-L12, disposition `verified`, status `normative`): "Normal inbound processing and outbound work MAY proceed."

### P-GS-STAGED-01 — A staged commit is never reused after convergence changes the canonical state

- Status: `active`; claimed evidence class: `bounded-antecedent-unreached`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_STAGED_01`.
- Formal statement: Every recorded staged-commit reuse decision accepts only when its staged epoch equals the current canonical epoch and rejects when they differ; applied branch events advance the epoch by one (group-state.md L220-L221).
- Expected falsification / finding: A staged commit from before branch selection is accepted after the canonical epoch changed.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"lifecycle_states":7},"soundness_note":"Staged-commit epoch-handle abstraction; commit bytes and proposal contents are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#local-actions-during-convergence@L220-L221/3` (protocol-core/group-state.md L220-L221, disposition `verified`, status `normative`): "A staged commit created before branch selection MUST NOT be reused after convergence changes the canonical state."

### P-GS-TERM-01 — Disbanded rejects all local and inbound traffic and terminal states have no outgoing transition

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_TERM_01`.
- Formal statement: No recorded transition starts in Disbanded or Reinitialized; inbound, local commit, app payload and delivery events recorded in Disbanded are rejected; a Disbanded group is Settled with no candidates (group-state.md L121-L122).
- Expected falsification / finding: Disbanded accepts or retains traffic or has an outgoing transition.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"lifecycle_states":7},"soundness_note":"Terminal state abstraction; the disband Commit bytes and presentation are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#legal-transitions@L121-L122/7` (protocol-core/group-state.md L121-L122, disposition `verified`, status `normative`): "A `Disbanded` client rejects all local and inbound group traffic."

### P-GS-UNREC-01 — Unrecoverable stops applying changes and exits only through a verified repair path

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_state.qnt`; property module: `properties/group_state_properties.qnt`; predicate: `P_GS_UNREC_01`.
- Formal statement: An Unrecoverable group is Blocked; it has no epoch change, rejects commit/app/delivery intent, retains inbound without applying it, records only allowed repair paths (restore, rejoin, future), and leaves Unrecoverable only to Stable with cause repair (group-state.md L26-L28, L158-L159, L166-L167).
- Expected falsification / finding: Unrecoverable changes state, accepts outbound work or leaves without a verified repair path.
- Bounds/abstraction: `{"constants":{"ConvergenceStatuses":4,"RepairPaths":3,"lifecycle_states":7},"soundness_note":"Repair-path event abstraction; the contents of retained material and corrupt storage are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#lifecycle-states@L26-L28/2` (protocol-core/group-state.md L26-L28, disposition `verified`, status `normative`): "It means that this client MUST repair its group state, restore retained material, rejoin, or discard the local group copy before it can safely send or apply more group traffic."
  - `protocol-core/group-state.md#unrecoverable-cases@L158-L158/1` (protocol-core/group-state.md L158-L158, disposition `verified`, status `normative`): "A client in `Unrecoverable` MUST NOT choose the current local state merely because it is the only state available."
  - `protocol-core/group-state.md#unrecoverable-cases@L158-L159/2` (protocol-core/group-state.md L158-L159, disposition `verified`, status `normative`): "It MUST stop applying group-state changes until it has a verified repair path."
  - `protocol-core/group-state.md#unrecoverable-cases@L166-L167/4` (protocol-core/group-state.md L166-L167, disposition `verified`, status `normative`): "A repair path MAY restore retained state, rejoin through MLS, or use another recovery method defined by a future protocol-core document."

### P-LIFE-TERM-01 — Disbanded and Reinitialized are absorbing terminal states

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/lifecycle.qnt`; property module: `properties/lifecycle_properties.qnt`; predicate: `P_LIFE_TERM_01`.
- Formal statement: Disbanded and Reinitialized have no outgoing transition, the canonical epoch is frozen, a Disbanded group rejects all local and inbound traffic and a Reinitialized group rejects local commits.
- Expected falsification / finding: Traffic is applied or a transition occurs after terminalization.
- Bounds/abstraction: `{"constants":{"states":7},"soundness_note":"Bounded transition system with explicit terminal no-op action."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#legal-transitions@L121-L122/7` (protocol-core/group-state.md L121-L122, disposition `verified`, status `normative`): "A `Disbanded` client rejects all local and inbound group traffic."
  - `protocol-core/group-state.md#legal-transitions@L122-L126/8` (protocol-core/group-state.md L122-L126, disposition `verified`, status `normative`): "A `Reinitialized` client rejects all local outbound commits and application payloads on `G_old`, preserves `G_old` history read-only, and retains `ReInitInfo` to authenticate its successor group `G_new` ([reinit.md](./reinit.md)), erasing `resumption_psk_secret` immediately once `G_new` is installed."

### P-LIFE-TRANS-01 — Lifecycle transitions follow the legal transition relation

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/lifecycle.qnt`; property module: `properties/lifecycle_properties.qnt`; predicate: `P_LIFE_TRANS_01`.
- Formal statement: Every recorded transition is one of the thirteen edges listed in group-state.md L68-92, the history is a connected path from Stable, local group-state commits are accepted only in Stable and inbound commits are applied only in Stable.
- Expected falsification / finding: An unlisted transition is recorded, or a local commit is accepted outside Stable.
- Bounds/abstraction: `{"constants":{"states":7},"soundness_note":"Bounded state-machine transition check."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-state.md#legal-transitions@L120-L121/1` (protocol-core/group-state.md L120-L121, disposition `verified`, status `normative`): "A client MUST reject a local group-state commit while the group is in `PendingPublish`, `Merging`, `Recovering`, or `Unrecoverable`."

## Models

- `protocol/group_state.qnt` — properties: P-GS-ABANDON-01, P-GS-CANON-01, P-GS-COMMIT-01, P-GS-CONVSTATUS-01, P-GS-OUTBOUND-01, P-GS-RECOVER-01, P-GS-REINIT-01, P-GS-RETAIN-01, P-GS-STABLE-01, P-GS-STAGED-01, P-GS-TERM-01, P-GS-UNREC-01; evidence classes: bounded-antecedent-unreached, inductive-bounded-prestate, model-checked-bounded; model review: UNREVIEWED
- `protocol/lifecycle.qnt` — properties: P-LIFE-TERM-01, P-LIFE-TRANS-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
