# Independent review packet — protocol-core/retained-history.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 15; out-of-scope: 2, uncovered: 2, verified: 11.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `protocol-core/retained-history.md#app-payload-retention@L79-L79/1` | MUST | An MLS application message outside the retained app-payload window MUST expire (a stale disposition). (`protocol-core/retained-history.md` L79-L79) | verified | P-CONV-CLOCK-01, P-RET-APPWIN-01 |  |
| `protocol-core/retained-history.md#app-payload-retention@L81-L82/2` | MAY | An MLS application message for a future candidate epoch MAY remain deferred until convergence selects a branch that can decrypt its Marmot app payload or until the message expires. (`protocol-core/retained-history.md` L81-L82) | verified | P-RET-FUTURE-01 |  |
| `protocol-core/retained-history.md#app-payload-retention@L86-L87/3` | DECLARATIVE | Applications that require complete long-term history need a separate protocol mechanism; transport retention alone does not extend the MLS decryption window. (`protocol-core/retained-history.md` L86-L87) | out-of-scope (Scope limit on transport retention for long-term history.) |  |  |
| `protocol-core/retained-history.md#late-commits@L52-L52/1` | MAY | - If the source epoch is at or after the retained anchor, the commit MAY be replayed during convergence. (`protocol-core/retained-history.md` L52-L52) | verified | P-RET-LATE-01 |  |
| `protocol-core/retained-history.md#late-commits@L53-L54/2` | MUST | - If the source epoch is older than the retained anchor, the commit MUST receive a stale disposition, reported as `BeyondAnchor`. (`protocol-core/retained-history.md` L53-L54) | verified | P-CONV-DISP-01, P-INB-STALE-01, P-RET-ANCHOR-01 |  |
| `protocol-core/retained-history.md#late-commits@L55-L56/3` | MUST | - If the source epoch is inside the rollback horizon but the required retained state is missing, convergence MUST report `MissingRetainedAnchor`, leave canonical group state unchanged, and move the local group to `Unrecoverable`. (`protocol-core/retained-history.md` L55-L56) | verified | P-RET-ANCHOR-01, P-INB-MISSING-ANCHOR-01 |  |
| `protocol-core/retained-history.md#pruning@L91-L92/1` | SHOULD | After convergence reaches a settled selected branch, a client SHOULD prune retained states older than the group's rollback horizon. (`protocol-core/retained-history.md` L91-L92) | verified | P-RET-PRUNE-01 |  |
| `protocol-core/retained-history.md#pruning@L94-L95/2` | MUST NOT | Pruning MUST NOT remove retained state that is still needed to resolve an active `PendingPublish`, `Merging`, `Recovering`, or `Unrecoverable` state. (`protocol-core/retained-history.md` L94-L95) | verified | P-RET-PRUNE-01 |  |
| `protocol-core/retained-history.md#pruning@L97-L98/3` | MUST | When a retained state or app-payload epoch is pruned, the client MUST also release the cryptographic material whose release condition has been reached in the table above. (`protocol-core/retained-history.md` L97-L98) | verified | P-RET-PRUNE-01 |  |
| `protocol-core/retained-history.md#retained-anchor@L14-L14/1` | MUST | A client MUST retain enough state to replay candidate branches inside the group's rollback horizon. (`protocol-core/retained-history.md` L14-L14) | verified | P-RET-STORE-01 |  |
| `protocol-core/retained-history.md#retained-cryptographic-material@L35-L35/4` | STRUCTURAL | \| Candidate authentication and advancement \| The MLS member state needed to verify the retained epoch's member `PublicMessage` membership tags and to process a valid Commit path from that candidate parent, including private ratchet-tree or path material required by the active ciphersuite \| The candidate parent is outside the rollback horizon and is not needed by staged, deferred, or recovery work \| (`protocol-core/retained-history.md` L35-L35) | uncovered |  |  |
| `protocol-core/retained-history.md#retained-cryptographic-material@L36-L36/5` | STRUCTURAL | \| App-payload decryption and witness counting \| The MLS application secret-tree state needed to decrypt messages for an eligible candidate epoch \| The epoch is outside the retained app-payload window and is not needed by active convergence work \| (`protocol-core/retained-history.md` L36-L36) | uncovered |  |  |
| `protocol-core/retained-history.md#retained-cryptographic-material@L37-L37/1` | MAY | \| Transport or feature exporters \| A derived exporter value only while its owning transport or feature still has an in-window protocol use for it; clients MAY instead derive it from retained MLS state when needed \| The owning use expires, or the MLS state from which it can be derived is released \| (`protocol-core/retained-history.md` L37-L37) | verified | P-RET-MATERIAL-01 |  |
| `protocol-core/retained-history.md#retained-cryptographic-material@L39-L41/3` | DECLARATIVE | Marmot's member handshake messages are MLS `PublicMessage` values whose membership tags require the source epoch's `membership_key`, and advancing a branch can require private path material from the candidate parent. (`protocol-core/retained-history.md` L39-L41) | out-of-scope (Explanatory background on MLS PublicMessage membership tags.) |  |  |
| `protocol-core/retained-history.md#retained-cryptographic-material@L43-L44/2` | MUST NOT | Cryptographic material with no remaining function in this table MUST NOT remain available to protocol processing merely because an implementation stores a whole-state snapshot. (`protocol-core/retained-history.md` L43-L44) | verified | P-RET-MATERIAL-01 |  |

## Properties and cited sentences side by side

### P-CONV-CLOCK-01 — Delivery uses the canonical tip window and the selected path

- Status: `active`; claimed evidence class: `bounded-antecedent-unreached`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence.qnt`; property module: `properties/convergence_properties.qnt`; predicate: `P_CONV_CLOCK_01`.
- Formal statement: Every delivered application payload is well-formed, lies within app_payload_past_epoch_limit of the client's canonical tip, and decrypts on the selected canonical path.
- Expected falsification / finding: A delivered payload lies outside the canonical-tip window or decrypts only off the canonical path.
- Bounds/abstraction: `{"constants":{"MaxRewind":5,"clients":2},"soundness_note":"Bounded simulation; the non-vacuity predicate requires a delivery by a client whose canonical chain is not the original chain. Witness counting windows are covered by P-WIT-* properties."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/retained-history.md#app-payload-retention@L79-L79/1` (protocol-core/retained-history.md L79-L79, disposition `verified`, status `normative`): "An MLS application message outside the retained app-payload window MUST expire (a stale disposition)."

### P-CONV-DISP-01 — Dispositions follow the selected path; rejection categories are not dispositions

- Status: `active`; claimed evidence class: `bounded-antecedent-unreached`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence.qnt`; property module: `properties/convergence_properties.qnt`; predicate: `P_CONV_DISP_01`.
- Formal statement: Commits on the selected path are accepted; commits retained only on a non-selected chain are deferred while that chain is inside the rollback horizon and stale after; rejection categories (invalid signature, authorization failure, invalid encoding) are never stored as dispositions and rejected input has no disposition; a payload inside the window that decrypts only on non-selected chains is invalidated and withdrawn from output.
- Expected falsification / finding: A losing-chain payload is not invalidated, a losing-chain commit is accepted, or a rejection category is stored as a disposition.
- Bounds/abstraction: `{"constants":{"MaxRewind":5,"clients":2},"soundness_note":"Bounded simulation; three non-vacuity predicates require an invalidated payload with a deferred chain commit, a stale chain commit, and a rejected input."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#delivered-app-payloads@L152-L153/1` (protocol-core/inbound-processing.md L152-L153, disposition `verified`, status `normative`): "A Marmot app payload whose MLS application message decrypts only on a losing branch MUST be reported as invalidated, not delivered as accepted application output."
  - `protocol-core/retained-history.md#late-commits@L53-L54/2` (protocol-core/retained-history.md L53-L54, disposition `verified`, status `normative`): "- If the source epoch is older than the retained anchor, the commit MUST receive a stale disposition, reported as `BeyondAnchor`."

### P-INB-MISSING-ANCHOR-01 — Lost retained state inside the rollback horizon reports MissingRetainedAnchor and moves the group to Unrecoverable

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_MISSING_ANCHOR_01`.
- Formal statement: When the retained state that a Commit's source epoch requires inside the rollback horizon was lost from storage, the client reports MissingRetainedAnchor, the Commit stays deferred, canonical group state is unchanged and the group is Unrecoverable; the group is Unrecoverable only for that reason (protocol-core/retained-history.md L55-L56; foundation/errors.md L101-L109).
- Expected falsification / finding: A deferred Commit whose source-epoch state was lost inside the rollback horizon is not reported MissingRetainedAnchor, the group stays Stable, or canonical state changes once the group is Unrecoverable.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with a storage-loss fault action over epochs 4 to 6 (anchor 3, tip 6, max_rewind_commits 5), at most 3 message ids. Detection is modelled as immediate when the state is lost or the Commit arrives; repair after Unrecoverable is out of scope, so the client then processes nothing. Bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/retained-history.md#late-commits@L55-L56/3` (protocol-core/retained-history.md L55-L56, disposition `verified`, status `normative`): "- If the source epoch is inside the rollback horizon but the required retained state is missing, convergence MUST report `MissingRetainedAnchor`, leave canonical group state unchanged, and move the local group to `Unrecoverable`."

### P-INB-STALE-01 — Input older than retained anchor is stale and never mutates canonical state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_STALE_01`.
- Formal statement: A Commit older than the retained anchor is stale (BeyondAnchor) even when it is inside the rollback horizon; every stale input is older than the anchor, older than the rollback horizon or app-payload window, or on a permanently ineligible losing branch; stale is permanent, stale input is never canonical and has no application output, and processing inbound input moves the canonical tip only by applying exactly one accepted Commit whose source epoch was the tip (protocol-core/retained-history.md L53-L54; protocol-core/inbound-processing.md L96-L109).
- Expected falsification / finding: A Commit below the retained anchor is deferred, a fork candidate or applied instead of stale, a stale input later changes disposition, or the canonical tip moves while processing input that was not applied.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids. The retained anchor (3) is closer to the tip (6) than max_rewind_commits (5), so the anchor rule and the horizon rule differ; the anchor does not move. Bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L67-L67/24` (protocol-core/convergence.md L67-L67, disposition `verified`, status `normative`): "\| `max_rewind_commits`                \| `5`     \|"
  - `protocol-core/inbound-processing.md#stale-input@L109-L109/2` (protocol-core/inbound-processing.md L109-L109, disposition `verified`, status `normative`): "Stale input MUST NOT mutate canonical group state."
  - `protocol-core/inbound-processing.md#stale-input@L96-L96/1` (protocol-core/inbound-processing.md L96-L96, disposition `verified`, status `normative`): "Input that cannot affect the group MUST receive a stale disposition."
  - `protocol-core/retained-history.md#late-commits@L53-L54/2` (protocol-core/retained-history.md L53-L54, disposition `verified`, status `normative`): "- If the source epoch is older than the retained anchor, the commit MUST receive a stale disposition, reported as `BeyondAnchor`."

### P-RET-ANCHOR-01 — Retained anchor and rollback horizon map late commits to stale or deferred

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/retained_history.qnt`; property module: `properties/retained_properties.qnt`; predicate: `P_RET_ANCHOR_01`.
- Formal statement: A commit whose source epoch is older than the retained anchor is stale (BeyondAnchor). MissingRetainedAnchor is reported exactly when required retained state is lost and the source epoch is inside the rollback horizon of the pass base; it moves the group to Unrecoverable, after which the canonical tip never changes. A missing parent alone is deferred, not Unrecoverable.
- Expected falsification / finding: The canonical tip advances after Unrecoverable, or lost state outside the rollback horizon is reported as MissingRetainedAnchor.
- Bounds/abstraction: `{"constants":{"MaxRewind":5,"anchor":1,"canonical_tip":6},"soundness_note":"Bounded boundary tips exercise source-epoch expiry and anchor cutoff."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#applying-the-selected-branch@L441-L442/6` (protocol-core/convergence.md L441-L442, disposition `verified`, status `normative`): "If required retained state is unavailable, the client MUST report the missing retained anchor and MUST NOT mutate canonical group state."
  - `protocol-core/convergence.md#applying-the-selected-branch@L441-L442/6.2` (protocol-core/convergence.md L441-L442, disposition `verified`, status `normative`): "If required retained state is unavailable, the client MUST report the missing retained anchor and MUST NOT mutate canonical group state."
  - `protocol-core/convergence.md#convergence-policy@L67-L67/24` (protocol-core/convergence.md L67-L67, disposition `verified`, status `normative`): "\| `max_rewind_commits`                \| `5`     \|"
  - `protocol-core/retained-history.md#late-commits@L53-L54/2` (protocol-core/retained-history.md L53-L54, disposition `verified`, status `normative`): "- If the source epoch is older than the retained anchor, the commit MUST receive a stale disposition, reported as `BeyondAnchor`."
  - `protocol-core/retained-history.md#late-commits@L55-L56/3` (protocol-core/retained-history.md L55-L56, disposition `verified`, status `normative`): "- If the source epoch is inside the rollback horizon but the required retained state is missing, convergence MUST report `MissingRetainedAnchor`, leave canonical group state unchanged, and move the local group to `Unrecoverable`."

### P-RET-APPWIN-01 — Delivery uses selected canonical tip and witness counting uses candidate tip

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/retained_history.qnt`; property module: `properties/retained_properties.qnt`; predicate: `P_RET_APPWIN_01`.
- Formal statement: A delivered message is not from a future epoch and lies within app_payload_past_epoch_limit of the canonical tip used for the decision; a message outside the window expires; a witness counts exactly at branch epochs within the limit of the candidate branch tip.
- Expected falsification / finding: A message outside the retained app-payload window is delivered or counted as a witness.
- Bounds/abstraction: `{"constants":{"AppPayloadPastEpochLimit":5},"soundness_note":"Boundary witness where pre-apply and selected tips differ on the verdict."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L52-L53/3` (protocol-core/convergence.md L52-L53, disposition `verified`, status `normative`): "- `app_payload_past_epoch_limit`: how many past MLS epochs MAY still produce delivered app payloads or app-payload witnesses (the exact window formula is in [retained-history.md](./retained-history.md), "App-payload retention")."
  - `protocol-core/convergence.md#convergence-policy@L68-L68/25` (protocol-core/convergence.md L68-L68, disposition `verified`, status `normative`): "\| `app_payload_past_epoch_limit`      \| `5`     \|"
  - `protocol-core/retained-history.md#app-payload-retention@L79-L79/1` (protocol-core/retained-history.md L79-L79, disposition `verified`, status `normative`): "An MLS application message outside the retained app-payload window MUST expire (a stale disposition)."

### P-RET-FUTURE-01 — A future-epoch application message may remain deferred until a decrypting branch is selected or until expiry, never delivered early

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/retained_history.qnt`; property module: `properties/retained_properties.qnt`; predicate: `P_RET_FUTURE_01`.
- Formal statement: An MLS application message for a future candidate epoch may remain deferred until convergence selects a branch that can decrypt its Marmot app payload or until the message expires, and is not delivered before then (protocol-core/retained-history.md L81-L82).
- Expected falsification / finding: A future-epoch application message is delivered without a selected branch decrypting it or while expired.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic future-epoch delivery templates; bounded simulation only, actual MLS decryption abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/retained-history.md#app-payload-retention@L81-L82/2` (protocol-core/retained-history.md L81-L82, disposition `verified`, status `normative`): "An MLS application message for a future candidate epoch MAY remain deferred until convergence selects a branch that can decrypt its Marmot app payload or until the message expires."

### P-RET-LATE-01 — A late Commit at or after the retained anchor may be replayed during convergence; earlier Commits are not replayed

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/retained_history.qnt`; property module: `properties/retained_properties.qnt`; predicate: `P_RET_LATE_01`.
- Formal statement: If a late Commit's source epoch is at or after the retained anchor it may be replayed during convergence; if older than the retained anchor it must receive a stale disposition reported as BeyondAnchor and is not replayed (protocol-core/retained-history.md L52).
- Expected falsification / finding: A Commit older than the retained anchor is permitted to replay, or an at-or-after-anchor Commit cannot be replayed.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic late-replay templates; bounded simulation only, transport timing abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/retained-history.md#late-commits@L52-L52/1` (protocol-core/retained-history.md L52-L52, disposition `verified`, status `normative`): "- If the source epoch is at or after the retained anchor, the commit MAY be replayed during convergence."

### P-RET-MATERIAL-01 — Retained cryptographic material is available only for its listed function; exporter values need in-window use or on-demand derivation; no-function material is released

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/retained_history.qnt`; property module: `properties/retained_properties.qnt`; predicate: `P_RET_MATERIAL_01`.
- Formal statement: Retained cryptographic material remains available only for its table function; transport/feature exporter values remain only while the owning use is in-window or are derived on demand from retained MLS state when needed; cryptographic material with no remaining function must not remain available to protocol processing merely because a whole-state snapshot stores it (protocol-core/retained-history.md L37, L43-L44).
- Expected falsification / finding: Material with no remaining function remains available to protocol processing, or an exporter value remains available without in-window use or valid on-demand derivation.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic material-availability templates; bounded simulation only, physical overwrite, backups and storage encryption abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/retained-history.md#retained-cryptographic-material@L37-L37/1` (protocol-core/retained-history.md L37-L37, disposition `verified`, status `normative`): "\| Transport or feature exporters \| A derived exporter value only while its owning transport or feature still has an in-window protocol use for it; clients MAY instead derive it from retained MLS state when needed \| The owning use expires, or the MLS state from which it can be derived is released \|"
  - `protocol-core/retained-history.md#retained-cryptographic-material@L43-L44/2` (protocol-core/retained-history.md L43-L44, disposition `verified`, status `normative`): "Cryptographic material with no remaining function in this table MUST NOT remain available to protocol processing merely because an implementation stores a whole-state snapshot."

### P-RET-PRUNE-01 — Pruning may remove only horizon-old state after a settled selected branch, never state needed by active lifecycles, and releases reached-condition material

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/retained_history.qnt`; property module: `properties/retained_properties.qnt`; predicate: `P_RET_PRUNE_01`.
- Formal statement: After convergence reaches a settled selected branch a client may prune retained states older than the rollback horizon; pruning must not remove retained state still needed to resolve an active PendingPublish, Merging, Recovering, or Unrecoverable state; when a retained state or app-payload epoch whose release condition has been reached is pruned, the client must also release the corresponding cryptographic material (protocol-core/retained-history.md L91-L92, L94-L95, L97-L98).
- Expected falsification / finding: State is pruned before a settled selected branch or while inside the horizon or needed for an active lifecycle, or pruning fails to release material whose release condition is reached.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic pruning templates; bounded simulation only, storage erasure and background pruning schedule abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/retained-history.md#pruning@L91-L92/1` (protocol-core/retained-history.md L91-L92, disposition `verified`, status `normative`): "After convergence reaches a settled selected branch, a client SHOULD prune retained states older than the group's rollback horizon."
  - `protocol-core/retained-history.md#pruning@L94-L95/2` (protocol-core/retained-history.md L94-L95, disposition `verified`, status `normative`): "Pruning MUST NOT remove retained state that is still needed to resolve an active `PendingPublish`, `Merging`, `Recovering`, or `Unrecoverable` state."
  - `protocol-core/retained-history.md#pruning@L97-L98/3` (protocol-core/retained-history.md L97-L98, disposition `verified`, status `normative`): "When a retained state or app-payload epoch is pruned, the client MUST also release the cryptographic material whose release condition has been reached in the table above."

### P-RET-STORE-01 — Clients retain enough state to replay candidate branches inside the rollback horizon

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/retained_history.qnt`; property module: `properties/retained_properties.qnt`; predicate: `P_RET_STORE_01`.
- Formal statement: A client must retain enough state to replay candidate branches inside the group's rollback horizon, including current tip, epochs inside max_rewind_commits, staged local Commits, and candidate parents for deferred input (protocol-core/retained-history.md L14).
- Expected falsification / finding: A branch inside the rollback horizon that needs replay is not retained enough to replay.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic retention templates over small epoch values; bounded simulation only, storage format abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/retained-history.md#retained-anchor@L14-L14/1` (protocol-core/retained-history.md L14-L14, disposition `verified`, status `normative`): "A client MUST retain enough state to replay candidate branches inside the group's rollback horizon."

## Models

- `protocol/convergence.qnt` — properties: P-CONV-CLOCK-01, P-CONV-DISP-01; evidence classes: bounded-antecedent-unreached; model review: UNREVIEWED
- `protocol/inbound.qnt` — properties: P-INB-MISSING-ANCHOR-01, P-INB-STALE-01; evidence classes: model-checked-bounded; model review: UNREVIEWED
- `protocol/retained_history.qnt` — properties: P-RET-ANCHOR-01, P-RET-APPWIN-01, P-RET-FUTURE-01, P-RET-LATE-01, P-RET-MATERIAL-01, P-RET-PRUNE-01, P-RET-STORE-01; evidence classes: proved-over-unlinked-model; model review: UNREVIEWED

## Claims and security claims

- Claim `C-RETAINED` (status `draft`, relationship `all_hold`): Retained-history anchor, application payload window, witness window, message dispositions and deferred stale reclassification use authenticated source epochs and declared reference tips.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
