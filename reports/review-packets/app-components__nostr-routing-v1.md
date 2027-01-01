# Independent review packet — app-components/nostr-routing-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 24; out-of-scope: 4, uncovered: 2, verified: 18.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/nostr-routing-v1.md#authorization@L105-L105/1` | MAY | Only an active admin MAY send a standalone routing update proposal. (`app-components/nostr-routing-v1.md` L105-L105) | verified | P-ROUTE-AUTH-01 |  |
| `app-components/nostr-routing-v1.md#authorization@L107-L107/2` | MAY | Only an active admin MAY commit a routing update. (`app-components/nostr-routing-v1.md` L107-L107) | verified | P-ROUTE-AUTH-01 |  |
| `app-components/nostr-routing-v1.md#reinitialization@L126-L126/1` | MUST | - `ReInit.extensions` MUST retain `0x8004` with a freshly generated random 32-byte `nostr_group_id`. (`app-components/nostr-routing-v1.md` L126-L126) | verified | P-ROUTE-REINIT-01 |  |
| `app-components/nostr-routing-v1.md#reinitialization@L126-L127/2` | MUST NOT | A `ReInit` MUST NOT reuse `G_old`'s `nostr_group_id`. (`app-components/nostr-routing-v1.md` L126-L127) | verified | P-ROUTE-REINIT-01 |  |
| `app-components/nostr-routing-v1.md#reinitialization@L128-L129/3` | SHOULD | - `ReInit.extensions` SHOULD carry forward `relays` from `G_old` unless an active admin updates them for the successor group's relay posture. (`app-components/nostr-routing-v1.md` L128-L129) | verified | P-ROUTE-REINIT-01 |  |
| `app-components/nostr-routing-v1.md#reinitialization@L130-L131/4` | MUST | - Once `G_old` transitions to `Reinitialized`, clients MUST stop publishing ordinary traffic to `G_old`'s `nostr_group_id` and route successor commits and messages using `G_new`'s `nostr_group_id`. (`app-components/nostr-routing-v1.md` L130-L131) | verified | P-ROUTE-REINIT-01 |  |
| `app-components/nostr-routing-v1.md#removal@L115-L115/1` | MAY | Only an active admin MAY commit removal of this component. (`app-components/nostr-routing-v1.md` L115-L115) | verified | P-ROUTE-AUTH-01 |  |
| `app-components/nostr-routing-v1.md#removal@L117-L118/2` | MUST NOT | This component MUST NOT be removed while the group is Nostr-routed and lists it as required in GroupContext `app_components`. (`app-components/nostr-routing-v1.md` L117-L118) | verified | P-ROUTE-REMOVAL-01 |  |
| `app-components/nostr-routing-v1.md#removal@L118-L118/3` | MAY | It MAY be removed only from a group that no longer routes over Nostr. (`app-components/nostr-routing-v1.md` L118-L118) | verified | P-ROUTE-REMOVAL-01 |  |
| `app-components/nostr-routing-v1.md#routing-rotation@L50-L51/1` | MUST | The commit that carries a routing change MUST be published to the delivery address of the prior epoch's routing state — that is where members are listening. (`app-components/nostr-routing-v1.md` L50-L51) | verified | P-ROUTE-ROTATION-PUBLISH-01 |  |
| `app-components/nostr-routing-v1.md#routing-rotation@L56-L59/2` | MUST | Members MUST continue to accept and fetch traffic at a prior routing address while any epoch that used it remains inside either retained-history window: at or after the retained anchor for commits and proposals, or inside the retained app-payload window for application messages ([../protocol-core/retained-history.md](../protocol-core/retained-history.md)). (`app-components/nostr-routing-v1.md` L56-L59) | verified | P-ROUTE-RETAINED-ADDRESS-01 |  |
| `app-components/nostr-routing-v1.md#routing-rotation@L59-L60/3` | MUST | Members MUST be able to map more than one routing id to the same group until no epoch using the prior address remains in either retained-history window. (`app-components/nostr-routing-v1.md` L59-L60) | verified | P-ROUTE-RETAINED-ADDRESS-01 |  |
| `app-components/nostr-routing-v1.md#routing-rotation@L66-L66/4` | MAY | A group MAY be reachable at more than one Nostr routing address over its lifetime. (`app-components/nostr-routing-v1.md` L66-L66) | verified | P-ROUTE-ADDRESS-MODEL-01 |  |
| `app-components/nostr-routing-v1.md#routing-rotation@L66-L67/5` | MAY | v1 state carries exactly one current `nostr_group_id`; a future component version MAY carry multiple concurrent routing ids. (`app-components/nostr-routing-v1.md` L66-L67) | verified | P-ROUTE-ADDRESS-MODEL-01 |  |
| `app-components/nostr-routing-v1.md#routing-rotation@L74-L74/7` | STRUCTURAL | a membership commit removes the member without changing `nostr_group_id` for this privacy purpose; (`app-components/nostr-routing-v1.md` L74-L74) | uncovered |  |  |
| `app-components/nostr-routing-v1.md#routing-rotation@L75-L75/8` | STRUCTURAL | after that removal is canonical, a later commit rotates `nostr_group_id` from the post-removal epoch. (`app-components/nostr-routing-v1.md` L75-L75) | uncovered |  |  |
| `app-components/nostr-routing-v1.md#routing-rotation@L81-L81/6` | DECLARATIVE | This sequence does not require automatic rotation after every removal. (`app-components/nostr-routing-v1.md` L81-L81) | out-of-scope (Scope clarification that automatic rotation after removal is not required.) |  |  |
| `app-components/nostr-routing-v1.md#state@L27-L28/1` | MUST | Every `nostr_group_id` value — the one chosen at group creation and any replacement committed by a routing rotation — MUST be generated from cryptographically secure randomness. (`app-components/nostr-routing-v1.md` L27-L28) | verified | P-ROUTE-RANDOM-01 |  |
| `app-components/nostr-routing-v1.md#state@L28-L29/2` | MUST NOT | It MUST NOT be derived from any account id, member id, public key, MLS group id, KeyPackage id, message id, or relay URL. (`app-components/nostr-routing-v1.md` L28-L29) | verified | P-ROUTE-RANDOM-01 |  |
| `app-components/nostr-routing-v1.md#state@L34-L34/3` | MAY | A client MAY apply local safety policy before connecting or publishing. (`app-components/nostr-routing-v1.md` L34-L34) | out-of-scope (Permissive local safety policy before connecting/publishing.) |  |  |
| `app-components/nostr-routing-v1.md#update@L45-L45/1` | MAY | An update MAY change the relay list, `nostr_group_id`, or both. (`app-components/nostr-routing-v1.md` L45-L45) | verified | P-ROUTE-UPDATE-01 |  |
| `app-components/nostr-routing-v1.md#validation@L100-L101/2` | SHOULD | Producers SHOULD normalize before proposing a group-state update, but a client MUST NOT rewrite relay URL bytes while applying signed group state. (`app-components/nostr-routing-v1.md` L100-L101) | out-of-scope (Producer normalization guidance before proposing a routing update.) |  |  |
| `app-components/nostr-routing-v1.md#validation@L100-L101/2.2` | MUST NOT | Producers SHOULD normalize before proposing a group-state update, but a client MUST NOT rewrite relay URL bytes while applying signed group state. (`app-components/nostr-routing-v1.md` L100-L101) | verified | P-ROUTE-NORMALIZATION-01 |  |
| `app-components/nostr-routing-v1.md#validation@L85-L86/1` | SHOULD | Producers SHOULD propose at least two independently operated relays when the deployment permits it, but relay diversity is an availability policy rather than a group-state validity condition. (`app-components/nostr-routing-v1.md` L85-L86) | out-of-scope (Operational relay-diversity availability recommendation.) |  |  |

## Properties and cited sentences side by side

### P-ROUTE-ADDRESS-MODEL-01 — Nostr routing multi-address lifetime and v1/future current-id shape

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/nostr_routing.qnt`; property module: `properties/nostr_routing_properties.qnt`; predicate: `P_ROUTE_ADDRESS_MODEL_01`.
- Formal statement: A group MAY be reachable at more than one Nostr routing address over its lifetime; v1 state carries exactly one current nostr_group_id, and a future component version MAY carry multiple concurrent routing ids (nostr-routing-v1.md L66/4, L66-L67/5).
- Expected falsification / finding: v1 routing state is accepted with a number of current nostr_group_id values other than one, or future multi-id support is forbidden.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/nostr-routing-v1.md#routing-rotation@L66-L66/4` (app-components/nostr-routing-v1.md L66-L66, disposition `verified`, status `normative`): "A group MAY be reachable at more than one Nostr routing address over its lifetime."
  - `app-components/nostr-routing-v1.md#routing-rotation@L66-L67/5` (app-components/nostr-routing-v1.md L66-L67, disposition `verified`, status `normative`): "v1 state carries exactly one current `nostr_group_id`; a future component version MAY carry multiple concurrent routing ids."

### P-ROUTE-AUTH-01 — Nostr routing update proposal, commit and removal authorization

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/nostr_routing.qnt`; property module: `properties/nostr_routing_properties.qnt`; predicate: `P_ROUTE_AUTH_01`.
- Formal statement: Only an active admin MAY send a standalone routing update proposal; only an active admin MAY commit a routing update, including rotations; only an active admin MAY commit removal of this component (nostr-routing-v1.md L105/1, L107/2, L115/1).
- Expected falsification / finding: A non-admin routing proposal, update commit or removal commit is authorized.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/nostr-routing-v1.md#authorization@L105-L105/1` (app-components/nostr-routing-v1.md L105-L105, disposition `verified`, status `normative`): "Only an active admin MAY send a standalone routing update proposal."
  - `app-components/nostr-routing-v1.md#authorization@L107-L107/2` (app-components/nostr-routing-v1.md L107-L107, disposition `verified`, status `normative`): "Only an active admin MAY commit a routing update."
  - `app-components/nostr-routing-v1.md#removal@L115-L115/1` (app-components/nostr-routing-v1.md L115-L115, disposition `verified`, status `normative`): "Only an active admin MAY commit removal of this component."

### P-ROUTE-NORMALIZATION-01 — Nostr routing producer normalization and client relay-byte preservation

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/nostr_routing.qnt`; property module: `properties/nostr_routing_properties.qnt`; predicate: `P_ROUTE_NORMALIZATION_01`.
- Formal statement: Producers SHOULD normalize before proposing a group-state update, but a client MUST NOT rewrite relay URL bytes while applying signed group state (nostr-routing-v1.md L100-L101/2.2).
- Expected falsification / finding: A client rewrites relay URL bytes while applying signed group state, or a proposing producer does not normalize.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/nostr-routing-v1.md#validation@L100-L101/2.2` (app-components/nostr-routing-v1.md L100-L101, disposition `verified`, status `normative`): "Producers SHOULD normalize before proposing a group-state update, but a client MUST NOT rewrite relay URL bytes while applying signed group state."

### P-ROUTE-RANDOM-01 — Nostr routing group id randomness and derivation prohibition

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/nostr_routing.qnt`; property module: `properties/nostr_routing_properties.qnt`; predicate: `P_ROUTE_RANDOM_01`.
- Formal statement: Every nostr_group_id value at group creation and in any routing rotation replacement MUST be generated from cryptographically secure randomness, and MUST NOT be derived from any account id, member id, public key, MLS group id, KeyPackage id, message id or relay URL (nostr-routing-v1.md L27-L28/1, L28-L29/2).
- Expected falsification / finding: A nostr_group_id is not generated from secure randomness or is derived from a forbidden account, member, key, MLS id, KeyPackage id, message id or relay URL input.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/nostr-routing-v1.md#state@L27-L28/1` (app-components/nostr-routing-v1.md L27-L28, disposition `verified`, status `normative`): "Every `nostr_group_id` value — the one chosen at group creation and any replacement committed by a routing rotation — MUST be generated from cryptographically secure randomness."
  - `app-components/nostr-routing-v1.md#state@L28-L29/2` (app-components/nostr-routing-v1.md L28-L29, disposition `verified`, status `normative`): "It MUST NOT be derived from any account id, member id, public key, MLS group id, KeyPackage id, message id, or relay URL."

### P-ROUTE-REINIT-01 — Nostr routing ReInit fresh id, relays and post-ReInit traffic

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/nostr_routing.qnt`; property module: `properties/nostr_routing_properties.qnt`; predicate: `P_ROUTE_REINIT_01`.
- Formal statement: ReInit.extensions MUST retain 0x8004 with a freshly generated random 32-byte nostr_group_id; a ReInit MUST NOT reuse G_old's nostr_group_id; ReInit.extensions SHOULD carry forward relays from G_old unless an active admin updates them; once G_old transitions to Reinitialized clients MUST stop publishing ordinary traffic to G_old's nostr_group_id and route successor commits and messages using G_new's nostr_group_id (nostr-routing-v1.md L126/1, L126-L127/2, L128-L129/3, L130-L131/4).
- Expected falsification / finding: ReInit omits 0x8004 or reuses G_old's nostr_group_id, relays are dropped without admin update, or traffic continues on G_old after Reinitialized.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/nostr-routing-v1.md#reinitialization@L126-L126/1` (app-components/nostr-routing-v1.md L126-L126, disposition `verified`, status `normative`): "- `ReInit.extensions` MUST retain `0x8004` with a freshly generated random 32-byte `nostr_group_id`."
  - `app-components/nostr-routing-v1.md#reinitialization@L126-L127/2` (app-components/nostr-routing-v1.md L126-L127, disposition `verified`, status `normative`): "A `ReInit` MUST NOT reuse `G_old`'s `nostr_group_id`."
  - `app-components/nostr-routing-v1.md#reinitialization@L128-L129/3` (app-components/nostr-routing-v1.md L128-L129, disposition `verified`, status `normative`): "- `ReInit.extensions` SHOULD carry forward `relays` from `G_old` unless an active admin updates them for the successor group's relay posture."
  - `app-components/nostr-routing-v1.md#reinitialization@L130-L131/4` (app-components/nostr-routing-v1.md L130-L131, disposition `verified`, status `normative`): "- Once `G_old` transitions to `Reinitialized`, clients MUST stop publishing ordinary traffic to `G_old`'s `nostr_group_id` and route successor commits and messages using `G_new`'s `nostr_group_id`."

### P-ROUTE-REMOVAL-01 — Nostr routing component removal only from non-Nostr-routed group

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/nostr_routing.qnt`; property module: `properties/nostr_routing_properties.qnt`; predicate: `P_ROUTE_REMOVAL_01`.
- Formal statement: This component MUST NOT be removed while the group is Nostr-routed and lists it as required in GroupContext app_components; it MAY be removed only from a group that no longer routes over Nostr (nostr-routing-v1.md L117-L118/2, L118/3).
- Expected falsification / finding: The routing component is removed from a group that still routes over Nostr.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/nostr-routing-v1.md#removal@L117-L118/2` (app-components/nostr-routing-v1.md L117-L118, disposition `verified`, status `normative`): "This component MUST NOT be removed while the group is Nostr-routed and lists it as required in GroupContext `app_components`."
  - `app-components/nostr-routing-v1.md#removal@L118-L118/3` (app-components/nostr-routing-v1.md L118-L118, disposition `verified`, status `normative`): "It MAY be removed only from a group that no longer routes over Nostr."

### P-ROUTE-RETAINED-ADDRESS-01 — Nostr routing prior-address acceptance and multi-id mapping across retained windows

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/nostr_routing.qnt`; property module: `properties/nostr_routing_properties.qnt`; predicate: `P_ROUTE_RETAINED_ADDRESS_01`.
- Formal statement: Members MUST continue to accept and fetch traffic at a prior routing address while any epoch that used it remains inside either retained-history window (commit/proposal retained anchor or application-message app-payload window); members MUST be able to map more than one routing id to the same group until no epoch using the prior address remains in either window (nostr-routing-v1.md L56-L59/2, L59-L60/3).
- Expected falsification / finding: A prior routing address is dropped from acceptance/fetching or multi-id mapping while an epoch using it remains in the commit or app-payload retained window.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/nostr-routing-v1.md#routing-rotation@L56-L59/2` (app-components/nostr-routing-v1.md L56-L59, disposition `verified`, status `normative`): "Members MUST continue to accept and fetch traffic at a prior routing address while any epoch that used it remains inside either retained-history window: at or after the retained anchor for commits and proposals, or inside the retained app-payload window for application messages ([../protocol-core/retained-history.md](../protocol-core/retained-history.md))."
  - `app-components/nostr-routing-v1.md#routing-rotation@L59-L60/3` (app-components/nostr-routing-v1.md L59-L60, disposition `verified`, status `normative`): "Members MUST be able to map more than one routing id to the same group until no epoch using the prior address remains in either retained-history window."

### P-ROUTE-ROTATION-PUBLISH-01 — Nostr routing rotation published to prior epoch address

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/nostr_routing.qnt`; property module: `properties/nostr_routing_properties.qnt`; predicate: `P_ROUTE_ROTATION_PUBLISH_01`.
- Formal statement: The commit carrying a routing change MUST be published to the delivery address of the prior epoch's routing state (nostr-routing-v1.md L50-L51/1).
- Expected falsification / finding: A routing-rotation commit is published only to the new address instead of the prior epoch delivery address.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/nostr-routing-v1.md#routing-rotation@L50-L51/1` (app-components/nostr-routing-v1.md L50-L51, disposition `verified`, status `normative`): "The commit that carries a routing change MUST be published to the delivery address of the prior epoch's routing state — that is where members are listening."

### P-ROUTE-UPDATE-01 — Nostr routing update change shapes

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/nostr_routing.qnt`; property module: `properties/nostr_routing_properties.qnt`; predicate: `P_ROUTE_UPDATE_01`.
- Formal statement: A routing update MAY change the relay list, nostr_group_id, or both (nostr-routing-v1.md L45/1).
- Expected falsification / finding: A valid routing update changing only nostr_group_id, only relays, or both is rejected.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/nostr-routing-v1.md#update@L45-L45/1` (app-components/nostr-routing-v1.md L45-L45, disposition `verified`, status `normative`): "An update MAY change the relay list, `nostr_group_id`, or both."

## Models

- `protocol/nostr_routing.qnt` — properties: P-ROUTE-ADDRESS-MODEL-01, P-ROUTE-AUTH-01, P-ROUTE-NORMALIZATION-01, P-ROUTE-RANDOM-01, P-ROUTE-REINIT-01, P-ROUTE-REMOVAL-01, P-ROUTE-RETAINED-ADDRESS-01, P-ROUTE-ROTATION-PUBLISH-01, P-ROUTE-UPDATE-01; evidence classes: decision-table-check; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
