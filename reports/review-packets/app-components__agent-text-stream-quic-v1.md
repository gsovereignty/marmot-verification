# Independent review packet — app-components/agent-text-stream-quic-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 34; out-of-scope: 7, tested: 2, uncovered: 6, verified: 19.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/agent-text-stream-quic-v1.md#authorization@L179-L179/1` | MAY | Only an active admin MAY send a standalone agent text stream QUIC update proposal. (`app-components/agent-text-stream-quic-v1.md` L179-L179) | verified | P-ATS-AUTH-01 |  |
| `app-components/agent-text-stream-quic-v1.md#authorization@L181-L181/2` | MAY | Only an active admin MAY commit an agent text stream QUIC update. (`app-components/agent-text-stream-quic-v1.md` L181-L181) | verified | P-ATS-AUTH-01 |  |
| `app-components/agent-text-stream-quic-v1.md#receiving-from-older-clients@L37-L37/1` | SHOULD NOT | - A client SHOULD NOT display a kind `1200` stream start. (`app-components/agent-text-stream-quic-v1.md` L37-L37) | out-of-scope (Retired kind 1200 display recommendation.) |  |  |
| `app-components/agent-text-stream-quic-v1.md#receiving-from-older-clients@L38-L39/2` | MUST | - A client MUST treat a kind `9` message that carries the `stream`, `stream-start`, `stream-hash` or `stream-chunks` tags as an ordinary chat message. (`app-components/agent-text-stream-quic-v1.md` L38-L39) | uncovered |  |  |
| `app-components/agent-text-stream-quic-v1.md#receiving-from-older-clients@L39-L40/3` | MAY | It MAY ignore those tags, and MUST NOT use them to hide, delay, replace or verify the message. (`app-components/agent-text-stream-quic-v1.md` L39-L40) | out-of-scope (Application-layer handling of retired stream tags.) |  |  |
| `app-components/agent-text-stream-quic-v1.md#receiving-from-older-clients@L39-L40/3.2` | MUST NOT | It MAY ignore those tags, and MUST NOT use them to hide, delay, replace or verify the message. (`app-components/agent-text-stream-quic-v1.md` L39-L40) | uncovered |  |  |
| `app-components/agent-text-stream-quic-v1.md#registry@L10-L10/1` | MUST NOT | New groups MUST NOT include it ([Retirement](#retirement)). (`app-components/agent-text-stream-quic-v1.md` L10-L10) | verified | P-ATS-RETIREMENT-01 |  |
| `app-components/agent-text-stream-quic-v1.md#removal@L188-L188/1` | MAY | Only an active admin MAY commit removal of this component. (`app-components/agent-text-stream-quic-v1.md` L188-L188) | verified | P-ATS-AUTH-01 |  |
| `app-components/agent-text-stream-quic-v1.md#removal@L190-L191/2` | MAY | This component MAY be removed in the same authorized Commit that removes it from resulting GroupContext `app_components`; it is invalid if the resulting state still lists it as required. (`app-components/agent-text-stream-quic-v1.md` L190-L191) | verified | P-ATS-REMOVAL-COMMIT-01 |  |
| `app-components/agent-text-stream-quic-v1.md#removing-the-component-from-a-group@L66-L67/1` | MAY | An active admin MAY stop requiring this component and remove its state, in one Commit, as in [Removal](#removal). (`app-components/agent-text-stream-quic-v1.md` L66-L67) | verified | P-ATS-REMOVAL-01 |  |
| `app-components/agent-text-stream-quic-v1.md#removing-the-component-from-a-group@L67-L67/2` | MUST NOT | A client MUST NOT commit this removal unless its user asks it to. (`app-components/agent-text-stream-quic-v1.md` L67-L67) | verified | P-ATS-REMOVAL-01 |  |
| `app-components/agent-text-stream-quic-v1.md#removing-the-component-from-a-group@L67-L67/4` | DECLARATIVE | No client is required to. (`app-components/agent-text-stream-quic-v1.md` L67-L67) | out-of-scope (Permission/absence statement; no client is required.) |  |  |
| `app-components/agent-text-stream-quic-v1.md#removing-the-component-from-a-group@L69-L71/3` | MAY | After the removal, members MAY stop advertising support for this component in that group ([README.md](./README.md#advertising-support)), and the group can add members that do not support it. (`app-components/agent-text-stream-quic-v1.md` L69-L71) | verified | P-ATS-REMOVAL-01 |  |
| `app-components/agent-text-stream-quic-v1.md#retirement@L15-L17/1` | DECLARATIVE | Clients that implemented it added this component to every group they created, with the `receive` role required, so many existing groups still require it. (`app-components/agent-text-stream-quic-v1.md` L15-L17) | out-of-scope (Deployment history context for existing groups.) |  |  |
| `app-components/agent-text-stream-quic-v1.md#state@L114-L114/5` | STRUCTURAL | \| `0x01` \| `receive` \| `marmot.feature.agent_text_stream_quic.receive.v1` \| `0xf2d1`       \| (`app-components/agent-text-stream-quic-v1.md` L114-L114) | uncovered |  |  |
| `app-components/agent-text-stream-quic-v1.md#state@L115-L115/6` | STRUCTURAL | \| `0x02` \| `send`    \| `marmot.feature.agent_text_stream_quic.send.v1`    \| `0xf2d2`       \| (`app-components/agent-text-stream-quic-v1.md` L115-L115) | uncovered |  |  |
| `app-components/agent-text-stream-quic-v1.md#state@L116-L116/7` | STRUCTURAL | \| `0x04` \| `fanout`  \| `marmot.feature.agent_text_stream_quic.fanout.v1`  \| `0xf2d4`       \| (`app-components/agent-text-stream-quic-v1.md` L116-L116) | uncovered |  |  |
| `app-components/agent-text-stream-quic-v1.md#state@L124-L124/1` | MUST | `required_member_roles` is the set of role capabilities every current member MUST advertise. (`app-components/agent-text-stream-quic-v1.md` L124-L124) | verified | P-ATS-ROLES-01 |  |
| `app-components/agent-text-stream-quic-v1.md#state@L127-L128/2` | MUST NOT | - a client MUST NOT invite a member whose KeyPackage does not advertise every role capability named by `required_member_roles`; (`app-components/agent-text-stream-quic-v1.md` L127-L128) | verified | P-ATS-ROLES-01 |  |
| `app-components/agent-text-stream-quic-v1.md#state@L129-L129/3` | MUST NOT | - a joiner that does not support every role capability named by `required_member_roles` MUST NOT join the group. (`app-components/agent-text-stream-quic-v1.md` L129-L129) | verified | P-ATS-ROLES-01 |  |
| `app-components/agent-text-stream-quic-v1.md#state@L132-L134/4` | MAY | A member MAY advertise support for additional role capabilities that are not in `allowed_member_roles`; advertising support does not grant permission to exercise a role and does not make that role required by the group. (`app-components/agent-text-stream-quic-v1.md` L132-L134) | verified | P-ATS-ROLES-01 |  |
| `app-components/agent-text-stream-quic-v1.md#what-clients-keep-doing@L45-L46/5` | DECLARATIVE | The known groups that require it require only the `receive` role capability (`0xf2d1`). (`app-components/agent-text-stream-quic-v1.md` L45-L46) | out-of-scope (Deployment fact about existing group roles.) |  |  |
| `app-components/agent-text-stream-quic-v1.md#what-clients-keep-doing@L49-L50/1` | SHOULD | - A client SHOULD keep advertising support for this component and the `receive` role capability in its KeyPackages and in its leaves. (`app-components/agent-text-stream-quic-v1.md` L49-L50) | verified | P-ATS-SUPPORT-01 |  |
| `app-components/agent-text-stream-quic-v1.md#what-clients-keep-doing@L51-L52/2` | MUST | - A client that advertises support for this component MUST validate its state as in [Validation](#validation) on every Commit, including the member role check. (`app-components/agent-text-stream-quic-v1.md` L51-L52) | verified | P-ATS-SUPPORT-01 |  |
| `app-components/agent-text-stream-quic-v1.md#what-clients-keep-doing@L52-L53/6` | DECLARATIVE | Validation decides whether a Commit is valid, so a client that skipped it could accept a Commit that other members reject. (`app-components/agent-text-stream-quic-v1.md` L52-L53) | out-of-scope (Explanatory rationale for validation.) |  |  |
| `app-components/agent-text-stream-quic-v1.md#what-clients-keep-doing@L55-L56/3` | MUST | - As for any required component, a client MUST keep supporting this component while it is a member of a group that requires it ([README.md](./README.md#advertising-support)). (`app-components/agent-text-stream-quic-v1.md` L55-L56) | verified | P-ATS-SUPPORT-01 |  |
| `app-components/agent-text-stream-quic-v1.md#what-clients-keep-doing@L58-L59/4` | SHOULD | A client SHOULD stop advertising them, in new KeyPackages and in its next replacement LeafNode in each group. (`app-components/agent-text-stream-quic-v1.md` L58-L59) | verified | P-ATS-SUPPORT-01 |  |
| `app-components/agent-text-stream-quic-v1.md#what-clients-keep-doing@L60-L62/7` | DECLARATIVE | No group is known to require either role: groups were created with `required_member_roles` set to `receive` and `allowed_member_roles` set to `receive` and `send`, and no client offered a way to change that. (`app-components/agent-text-stream-quic-v1.md` L60-L62) | out-of-scope (Deployment fact about role configuration.) |  |  |
| `app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L23-L23/1` | MUST NOT | - A client MUST NOT include this component in a new group. (`app-components/agent-text-stream-quic-v1.md` L23-L23) | verified | P-ATS-RETIREMENT-01 |  |
| `app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L23-L24/2` | MUST NOT | It MUST NOT add this component to an existing group's required `app_components`, and MUST NOT propose or commit an update that replaces this component's state. (`app-components/agent-text-stream-quic-v1.md` L23-L24) | verified | P-ATS-RETIREMENT-01 |  |
| `app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L23-L24/2.2` | MUST NOT | It MUST NOT add this component to an existing group's required `app_components`, and MUST NOT propose or commit an update that replaces this component's state. (`app-components/agent-text-stream-quic-v1.md` L23-L24) | verified | P-ATS-RETIREMENT-01 |  |
| `app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L25-L25/3` | MUST NOT | - A client MUST NOT send a kind `1200` stream start or a QUIC preview record. (`app-components/agent-text-stream-quic-v1.md` L25-L25) | tested |  | obligation-app-components_agent-text-stream-quic-v1_md-what-clients-stop-doing-L25-L25_3-1, obligation-app-components_agent-text-stream-quic-v1_md-what-clients-stop-doing-L25-L25_3-2 |
| `app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L25-L26/4` | MUST NOT | It MUST NOT put a `stream`, `stream-start`, `stream-hash` or `stream-chunks` tag on a kind `9` message it sends. (`app-components/agent-text-stream-quic-v1.md` L25-L26) | tested |  | obligation-app-components_agent-text-stream-quic-v1_md-what-clients-stop-doing-L25-L26_4-1, obligation-app-components_agent-text-stream-quic-v1_md-what-clients-stop-doing-L25-L26_4-2 |
| `app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L27-L27/5` | MUST NOT | - A client MUST NOT connect to an endpoint candidate in a kind `1200` stream start. (`app-components/agent-text-stream-quic-v1.md` L27-L27) | uncovered |  |  |

## Properties and cited sentences side by side

### P-ATS-AUTH-01 — Retired agent text stream proposal, commit and removal authorization

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agent_text_stream.qnt`; property module: `properties/agent_text_stream_properties.qnt`; predicate: `P_ATS_AUTH_01`.
- Formal statement: Only an active admin MAY send a standalone agent text stream QUIC update proposal; only an active admin MAY commit an update; only an active admin MAY commit removal of this component (agent-text-stream-quic-v1.md L179/1, L181/2, L188/1).
- Expected falsification / finding: A non-admin proposal, update commit or removal commit for the retired agent text stream component is authorized.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/agent-text-stream-quic-v1.md#authorization@L179-L179/1` (app-components/agent-text-stream-quic-v1.md L179-L179, disposition `verified`, status `normative`): "Only an active admin MAY send a standalone agent text stream QUIC update proposal."
  - `app-components/agent-text-stream-quic-v1.md#authorization@L181-L181/2` (app-components/agent-text-stream-quic-v1.md L181-L181, disposition `verified`, status `normative`): "Only an active admin MAY commit an agent text stream QUIC update."
  - `app-components/agent-text-stream-quic-v1.md#removal@L188-L188/1` (app-components/agent-text-stream-quic-v1.md L188-L188, disposition `verified`, status `normative`): "Only an active admin MAY commit removal of this component."

### P-ATS-REMOVAL-01 — Retired agent text stream user-requested single-Commit removal and post-removal support

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agent_text_stream.qnt`; property module: `properties/agent_text_stream_properties.qnt`; predicate: `P_ATS_REMOVAL_01`.
- Formal statement: An active admin MAY stop requiring the component and remove its state in one Commit; a client MUST NOT commit this removal unless its user asks it to; after removal members MAY stop advertising support and the group can add members that do not support it (agent-text-stream-quic-v1.md L66-L67/1, L67/2, L69-L71/3).
- Expected falsification / finding: A client commits component removal without its user requesting it, or the permitted after-removal support changes are rejected.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/agent-text-stream-quic-v1.md#removing-the-component-from-a-group@L66-L67/1` (app-components/agent-text-stream-quic-v1.md L66-L67, disposition `verified`, status `normative`): "An active admin MAY stop requiring this component and remove its state, in one Commit, as in [Removal](#removal)."
  - `app-components/agent-text-stream-quic-v1.md#removing-the-component-from-a-group@L67-L67/2` (app-components/agent-text-stream-quic-v1.md L67-L67, disposition `verified`, status `normative`): "A client MUST NOT commit this removal unless its user asks it to."
  - `app-components/agent-text-stream-quic-v1.md#removing-the-component-from-a-group@L69-L71/3` (app-components/agent-text-stream-quic-v1.md L69-L71, disposition `verified`, status `normative`): "After the removal, members MAY stop advertising support for this component in that group ([README.md](./README.md#advertising-support)), and the group can add members that do not support it."

### P-ATS-REMOVAL-COMMIT-01 — Retired agent text stream same-Commit removal validity

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agent_text_stream.qnt`; property module: `properties/agent_text_stream_properties.qnt`; predicate: `P_ATS_REMOVAL_COMMIT_01`.
- Formal statement: This component MAY be removed in the same authorized Commit that removes it from resulting GroupContext app_components; it is invalid if the resulting state still lists it as required (agent-text-stream-quic-v1.md L190-L191/2).
- Expected falsification / finding: Component removal is accepted while the resulting state still lists the component as required, or permitted same-Commit removal is rejected.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/agent-text-stream-quic-v1.md#removal@L190-L191/2` (app-components/agent-text-stream-quic-v1.md L190-L191, disposition `verified`, status `normative`): "This component MAY be removed in the same authorized Commit that removes it from resulting GroupContext `app_components`; it is invalid if the resulting state still lists it as required."

### P-ATS-RETIREMENT-01 — Retired agent text stream component send prohibitions

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agent_text_stream.qnt`; property module: `properties/agent_text_stream_properties.qnt`; predicate: `P_ATS_RETIREMENT_01`.
- Formal statement: New groups MUST NOT include the retired 0x8006 component; a client MUST NOT include it in a new group; it MUST NOT add it to an existing group's required app_components; and it MUST NOT propose or commit an update that replaces this component's state (agent-text-stream-quic-v1.md L10/1, L23/1, L23-L24/2, L23-L24/2.2).
- Expected falsification / finding: A client includes the retired component in a new group, adds it to an existing required list, or proposes or commits a replacement update.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/agent-text-stream-quic-v1.md#registry@L10-L10/1` (app-components/agent-text-stream-quic-v1.md L10-L10, disposition `verified`, status `normative`): "New groups MUST NOT include it ([Retirement](#retirement))."
  - `app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L23-L23/1` (app-components/agent-text-stream-quic-v1.md L23-L23, disposition `verified`, status `normative`): "- A client MUST NOT include this component in a new group."
  - `app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L23-L24/2` (app-components/agent-text-stream-quic-v1.md L23-L24, disposition `verified`, status `normative`): "It MUST NOT add this component to an existing group's required `app_components`, and MUST NOT propose or commit an update that replaces this component's state."
  - `app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L23-L24/2.2` (app-components/agent-text-stream-quic-v1.md L23-L24, disposition `verified`, status `normative`): "It MUST NOT add this component to an existing group's required `app_components`, and MUST NOT propose or commit an update that replaces this component's state."

### P-ATS-ROLES-01 — Retired agent text stream required, invite and join role capabilities

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agent_text_stream.qnt`; property module: `properties/agent_text_stream_properties.qnt`; predicate: `P_ATS_ROLES_01`.
- Formal statement: required_member_roles is the set of role capabilities every current member MUST advertise; a client MUST NOT invite a member whose KeyPackage does not advertise every required role; a joiner not supporting every required role MUST NOT join; a member MAY advertise additional role capabilities not in allowed_member_roles without granting permission to exercise them or making them required (agent-text-stream-quic-v1.md L124/1, L127-L128/2, L129/3, L132-L134/4).
- Expected falsification / finding: Inviting a member or joining a group missing a required role capability succeeds, or advertising an additional role grants permission or makes it required.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/agent-text-stream-quic-v1.md#state@L124-L124/1` (app-components/agent-text-stream-quic-v1.md L124-L124, disposition `verified`, status `normative`): "`required_member_roles` is the set of role capabilities every current member MUST advertise."
  - `app-components/agent-text-stream-quic-v1.md#state@L127-L128/2` (app-components/agent-text-stream-quic-v1.md L127-L128, disposition `verified`, status `normative`): "- a client MUST NOT invite a member whose KeyPackage does not advertise every role capability named by `required_member_roles`;"
  - `app-components/agent-text-stream-quic-v1.md#state@L129-L129/3` (app-components/agent-text-stream-quic-v1.md L129-L129, disposition `verified`, status `normative`): "- a joiner that does not support every role capability named by `required_member_roles` MUST NOT join the group."
  - `app-components/agent-text-stream-quic-v1.md#state@L132-L134/4` (app-components/agent-text-stream-quic-v1.md L132-L134, disposition `verified`, status `normative`): "A member MAY advertise support for additional role capabilities that are not in `allowed_member_roles`; advertising support does not grant permission to exercise a role and does not make that role required by the group."

### P-ATS-SUPPORT-01 — Retired agent text stream continued support, validation and role retirement

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agent_text_stream.qnt`; property module: `properties/agent_text_stream_properties.qnt`; predicate: `P_ATS_SUPPORT_01`.
- Formal statement: A client SHOULD keep advertising support for the component and receive role in its KeyPackages and leaves; a client advertising support MUST validate its state on every Commit including the member role check; a client MUST keep supporting the component while a member of a requiring group; and a client SHOULD stop advertising the retired send and fanout roles in new KeyPackages and its next replacement LeafNode (agent-text-stream-quic-v1.md L49-L50/1, L51-L52/2, L55-L56/3, L58-L59/4).
- Expected falsification / finding: A requiring-group member drops support, a supporting client skips commit or member-role validation, or a new artifact advertises the retired send/fanout roles.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/agent-text-stream-quic-v1.md#what-clients-keep-doing@L49-L50/1` (app-components/agent-text-stream-quic-v1.md L49-L50, disposition `verified`, status `normative`): "- A client SHOULD keep advertising support for this component and the `receive` role capability in its KeyPackages and in its leaves."
  - `app-components/agent-text-stream-quic-v1.md#what-clients-keep-doing@L51-L52/2` (app-components/agent-text-stream-quic-v1.md L51-L52, disposition `verified`, status `normative`): "- A client that advertises support for this component MUST validate its state as in [Validation](#validation) on every Commit, including the member role check."
  - `app-components/agent-text-stream-quic-v1.md#what-clients-keep-doing@L55-L56/3` (app-components/agent-text-stream-quic-v1.md L55-L56, disposition `verified`, status `normative`): "- As for any required component, a client MUST keep supporting this component while it is a member of a group that requires it ([README.md](./README.md#advertising-support))."
  - `app-components/agent-text-stream-quic-v1.md#what-clients-keep-doing@L58-L59/4` (app-components/agent-text-stream-quic-v1.md L58-L59, disposition `verified`, status `normative`): "A client SHOULD stop advertising them, in new KeyPackages and in its next replacement LeafNode in each group."

## Models

- `protocol/agent_text_stream.qnt` — properties: P-ATS-AUTH-01, P-ATS-REMOVAL-01, P-ATS-REMOVAL-COMMIT-01, P-ATS-RETIREMENT-01, P-ATS-ROLES-01, P-ATS-SUPPORT-01; evidence classes: decision-table-check; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
