# Independent review packet — app-components/account-devices-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 29; out-of-scope: 2, uncovered: 1, verified: 26.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/account-devices-v1.md#activation-in-an-existing-group@L186-L187/1` | MAY | - Only an active admin MAY commit the activation, because it changes the required-component list ([admin-policy-v1.md](./admin-policy-v1.md), "Admin-Gated Actions"). (`app-components/account-devices-v1.md` L186-L187) | verified | P-AD-ACTIVATION-01 |  |
| `app-components/account-devices-v1.md#activation-in-an-existing-group@L193-L196/2` | SHOULD | A client whose account is an active admin of a group that does not require `0x800d` SHOULD commit the activation once the group can take it: every leaf in the current canonical state advertises `0x800d`, no leaf carries an entry with id `0x800d` ("Data" above), and no account has more than `max_leaves_per_account` leaves. (`app-components/account-devices-v1.md` L193-L196) | verified | P-AD-ACTIVATION-01 |  |
| `app-components/account-devices-v1.md#activation-in-an-existing-group@L196-L198/3` | SHOULD | It waits for a delay and checks again as the README describes; the window's length is implementation-defined and SHOULD be at least a few minutes. (`app-components/account-devices-v1.md` L196-L198) | out-of-scope (Implementation-defined automatic-activation delay/window recommendation.) |  |  |
| `app-components/account-devices-v1.md#activation-in-an-existing-group@L198-L199/4` | MAY | A client MAY leave automatic activation off, for example when it does not support several devices of one account in a group. (`app-components/account-devices-v1.md` L198-L199) | out-of-scope (Permissive opt-out of automatic activation.) |  |  |
| `app-components/account-devices-v1.md#authorization@L75-L76/1` | MAY | When the candidate parent state requires `0x800d`, any current member MAY commit same-account Adds and same-account Removes, whether or not its account is an active admin. (`app-components/account-devices-v1.md` L75-L76) | verified | P-AD-SAMEACCOUNT-AUTH-01 |  |
| `app-components/account-devices-v1.md#authorization@L81-L82/2` | MUST NOT | A same-account Commit MUST NOT contain AppDataUpdate, GroupContextExtensions, Update, SelfRemove, or any other proposal, and MUST NOT reference any proposal by `ProposalRef`. (`app-components/account-devices-v1.md` L81-L82) | verified | P-AD-SAMEACCOUNT-SHAPE-01 |  |
| `app-components/account-devices-v1.md#authorization@L81-L82/2.2` | MUST NOT | A same-account Commit MUST NOT contain AppDataUpdate, GroupContextExtensions, Update, SelfRemove, or any other proposal, and MUST NOT reference any proposal by `ProposalRef`. (`app-components/account-devices-v1.md` L81-L82) | verified | P-AD-SAMEACCOUNT-SHAPE-01 |  |
| `app-components/account-devices-v1.md#authorization@L87-L88/3` | MAY | Its Commit MAY combine same-account Adds and Removes with any other operation it is authorized to commit. (`app-components/account-devices-v1.md` L87-L88) | verified | P-AD-SAMEACCOUNT-AUTH-01 |  |
| `app-components/account-devices-v1.md#authorization@L93-L94/4` | DECLARATIVE | When the candidate parent state does not require `0x800d`, this component authorizes nothing, even in the Commit that activates it. (`app-components/account-devices-v1.md` L93-L94) | verified | P-AD-SAMEACCOUNT-AUTH-01 |  |
| `app-components/account-devices-v1.md#data@L31-L32/1` | MUST NOT | A client MUST NOT create an `app_data_dictionary` entry with component id `0x800d` at any location (GroupContext, LeafNode, KeyPackage, or GroupInfo), and MUST NOT create AppEphemeral or SafeAAD bytes for it. (`app-components/account-devices-v1.md` L31-L32) | verified | P-AD-DATA-01 |  |
| `app-components/account-devices-v1.md#data@L31-L32/1.2` | MUST NOT | A client MUST NOT create an `app_data_dictionary` entry with component id `0x800d` at any location (GroupContext, LeafNode, KeyPackage, or GroupInfo), and MUST NOT create AppEphemeral or SafeAAD bytes for it. (`app-components/account-devices-v1.md` L31-L32) | verified | P-AD-DATA-01 |  |
| `app-components/account-devices-v1.md#data@L35-L35/2` | DECLARATIVE | Receivers check this at every location, but only in groups that require the component. (`app-components/account-devices-v1.md` L35-L35) | verified | P-AD-DATA-01 |  |
| `app-components/account-devices-v1.md#data@L38-L39/3` | DECLARATIVE | - GroupContext and LeafNode: a Commit whose resulting state requires `0x800d` is invalid if that state carries an entry with id `0x800d` in its GroupContext or in any member LeafNode. (`app-components/account-devices-v1.md` L38-L39) | verified | P-AD-DATA-01 |  |
| `app-components/account-devices-v1.md#data@L42-L44/4` | DECLARATIVE | - GroupInfo: a joiner rejects a Welcome whose GroupInfo carries an entry with id `0x800d` when the resulting state requires `0x800d`, as part of validating required components ([../protocol-core/joining.md](../protocol-core/joining.md), receiving flow, step 7). (`app-components/account-devices-v1.md` L42-L44) | verified | P-AD-DATA-01 |  |
| `app-components/account-devices-v1.md#data@L46-L47/5` | DECLARATIVE | - AppDataUpdate: a Commit whose candidate parent state requires `0x800d` is invalid if it contains an AppDataUpdate targeting `0x800d`. (`app-components/account-devices-v1.md` L46-L47) | verified | P-AD-DATA-01 |  |
| `app-components/account-devices-v1.md#leaf-limit@L121-L121/2` | STRUCTURAL | \| `max_leaves_per_account` \| `20`  \| (`app-components/account-devices-v1.md` L121-L121) | uncovered |  |  |
| `app-components/account-devices-v1.md#leaf-limit@L125-L127/1` | DECLARATIVE | A Commit whose resulting state breaks it is invalid and creates no candidate edge ([../protocol-core/convergence.md](../protocol-core/convergence.md), "Candidate branches"). (`app-components/account-devices-v1.md` L125-L127) | verified | P-AD-LEAF-LIMIT-01 |  |
| `app-components/account-devices-v1.md#migration@L235-L236/1` | DECLARATIVE | Groups that do not require it remain valid, and in them adding or removing a leaf of one's own account follows the ordinary admin rules. (`app-components/account-devices-v1.md` L235-L236) | verified | P-AD-MIGRATION-01 |  |
| `app-components/account-devices-v1.md#removal@L208-L208/1` | MUST | Once a group requires this component, it MUST keep requiring it for the rest of the group's lifetime. (`app-components/account-devices-v1.md` L208-L208) | verified | P-AD-REMOVAL-01 |  |
| `app-components/account-devices-v1.md#removal@L208-L209/2` | DECLARATIVE | A Commit whose candidate parent state requires `0x800d` and whose resulting state does not is invalid. (`app-components/account-devices-v1.md` L208-L209) | verified | P-AD-REMOVAL-01 |  |
| `app-components/account-devices-v1.md#removal@L210-L211/3` | DECLARATIVE | Such a group has no dictionary entry to remove, and an AppDataUpdate `remove` targeting `0x800d` in it is invalid ("Data" above). (`app-components/account-devices-v1.md` L210-L211) | verified | P-AD-REMOVAL-01 |  |
| `app-components/account-devices-v1.md#same-account-operations@L63-L65/1` | MUST | Its KeyPackage MUST advertise support for every MLS primitive, app component, and component-owned role capability that the Commit's resulting state requires ([../foundation/key-packages.md](../foundation/key-packages.md), "Capability advertising"). (`app-components/account-devices-v1.md` L63-L65) | verified | P-AD-SAMEACCOUNT-AUTH-01 |  |
| `app-components/account-devices-v1.md#sender-rules@L155-L156/1` | MUST NOT | A receiver cannot check where a KeyPackage came from, why a leaf was removed, or why a requirement changed, so a receiver MUST NOT reject a Commit or a Welcome for breaking them. (`app-components/account-devices-v1.md` L155-L156) | verified | P-AD-SENDER-RULES-01 |  |
| `app-components/account-devices-v1.md#sender-rules@L159-L160/2` | MUST NOT | - A client MUST NOT commit a same-account Add unless it has authenticated the KeyPackage as belonging to a device of its account that its user approved. (`app-components/account-devices-v1.md` L159-L160) | verified | P-AD-SENDER-RULES-01 |  |
| `app-components/account-devices-v1.md#sender-rules@L164-L165/3` | MUST NOT | - A committer MUST NOT drop or leave out a group requirement so that a device's KeyPackage qualifies for a same-account Add. (`app-components/account-devices-v1.md` L164-L165) | verified | P-AD-SENDER-RULES-01 |  |
| `app-components/account-devices-v1.md#sender-rules@L166-L168/4` | MAY | Its creator MAY add KeyPackages of its own account under the ordinary selection rules ([../foundation/key-packages.md](../foundation/key-packages.md)), as any inviter adds another account's. (`app-components/account-devices-v1.md` L166-L168) | verified | P-AD-SENDER-RULES-01 |  |
| `app-components/account-devices-v1.md#sender-rules@L171-L175/5` | SHOULD | - A client SHOULD commit a same-account Remove only to carry out its user's decision to remove that device, a request from the device being removed, such as signing out ([../protocol-core/member-departure.md](../protocol-core/member-departure.md), "Removal by another device of the same account"), or the cleanup after a device whose slot is gone for it ([../features/device-group.md](../features/device-group.md), "Devices the roster no longer lists"). (`app-components/account-devices-v1.md` L171-L175) | verified | P-AD-SENDER-RULES-01 |  |
| `app-components/account-devices-v1.md#support-invariant@L109-L110/1` | MUST | While the resulting state requires `0x800d`, every current leaf in it MUST advertise `0x800d` in its `app_components` support list. (`app-components/account-devices-v1.md` L109-L110) | verified | P-COMP-ACT-01 |  |
| `app-components/account-devices-v1.md#support-invariant@L112-L113/2` | DECLARATIVE | A Commit whose resulting state breaks it is invalid and creates no candidate edge ([../protocol-core/convergence.md](../protocol-core/convergence.md), "Candidate branches"). (`app-components/account-devices-v1.md` L112-L113) | verified | P-AD-SUPPORT-INVARIANT-01 |  |

## Properties and cited sentences side by side

### P-AD-ACTIVATION-01 — Account-devices activation authorization and readiness recommendation

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_devices.qnt`; property module: `properties/account_devices_properties.qnt`; predicate: `P_AD_ACTIVATION_01`.
- Formal statement: Only an active admin MAY commit the activation because it changes the required-component list; an active admin client SHOULD commit the activation once every leaf in the current canonical state advertises 0x800d, no leaf carries a 0x800d entry and no account has more than max_leaves_per_account leaves (account-devices-v1.md L186-L187/1, L193-L196/2).
- Expected falsification / finding: A non-admin activation Commit is authorized.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 7 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-devices-v1.md#activation-in-an-existing-group@L186-L187/1` (app-components/account-devices-v1.md L186-L187, disposition `verified`, status `normative`): "- Only an active admin MAY commit the activation, because it changes the required-component list ([admin-policy-v1.md](./admin-policy-v1.md), "Admin-Gated Actions")."
  - `app-components/account-devices-v1.md#activation-in-an-existing-group@L193-L196/2` (app-components/account-devices-v1.md L193-L196, disposition `verified`, status `normative`): "A client whose account is an active admin of a group that does not require `0x800d` SHOULD commit the activation once the group can take it: every leaf in the current canonical state advertises `0x800d`, no leaf carries an entry with id `0x800d` ("Data" above), and no account has more than `max_leaves_per_account` leaves."

### P-AD-DATA-01 — Account-devices data creation prohibition, receiver location checks and Commit/Welcome/AppDataUpdate validation

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_devices.qnt`; property module: `properties/account_devices_properties.qnt`; predicate: `P_AD_DATA_01`.
- Formal statement: Clients MUST NOT create 0x800d app_data_dictionary entries at GroupContext, LeafNode, KeyPackage or GroupInfo locations or AppEphemeral/SafeAAD bytes; receivers check every location only in groups that require 0x800d; a Commit whose resulting state requires 0x800d is invalid if its GroupContext, any member LeafNode or an added KeyPackage-level dictionary carries 0x800d; a joiner rejects a Welcome whose GroupInfo carries 0x800d for a requiring resulting state; a Commit whose candidate parent requires 0x800d is invalid if it contains an AppDataUpdate targeting 0x800d (account-devices-v1.md L31-L32/1,/1.2, L35/2, L38-L39/3, L42-L44/4, L46-L47/5).
- Expected falsification / finding: A producer is treated as compliant after writing 0x800d data at a forbidden location, or a Commit/Welcome/AppDataUpdate that must be rejected by the component data rules is accepted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 7 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-devices-v1.md#data@L31-L32/1` (app-components/account-devices-v1.md L31-L32, disposition `verified`, status `normative`): "A client MUST NOT create an `app_data_dictionary` entry with component id `0x800d` at any location (GroupContext, LeafNode, KeyPackage, or GroupInfo), and MUST NOT create AppEphemeral or SafeAAD bytes for it."
  - `app-components/account-devices-v1.md#data@L31-L32/1.2` (app-components/account-devices-v1.md L31-L32, disposition `verified`, status `normative`): "A client MUST NOT create an `app_data_dictionary` entry with component id `0x800d` at any location (GroupContext, LeafNode, KeyPackage, or GroupInfo), and MUST NOT create AppEphemeral or SafeAAD bytes for it."
  - `app-components/account-devices-v1.md#data@L35-L35/2` (app-components/account-devices-v1.md L35-L35, disposition `verified`, status `normative`): "Receivers check this at every location, but only in groups that require the component."
  - `app-components/account-devices-v1.md#data@L38-L39/3` (app-components/account-devices-v1.md L38-L39, disposition `verified`, status `normative`): "- GroupContext and LeafNode: a Commit whose resulting state requires `0x800d` is invalid if that state carries an entry with id `0x800d` in its GroupContext or in any member LeafNode."
  - `app-components/account-devices-v1.md#data@L42-L44/4` (app-components/account-devices-v1.md L42-L44, disposition `verified`, status `normative`): "- GroupInfo: a joiner rejects a Welcome whose GroupInfo carries an entry with id `0x800d` when the resulting state requires `0x800d`, as part of validating required components ([../protocol-core/joining.md](../protocol-core/joining.md), receiving flow, step 7)."
  - `app-components/account-devices-v1.md#data@L46-L47/5` (app-components/account-devices-v1.md L46-L47, disposition `verified`, status `normative`): "- AppDataUpdate: a Commit whose candidate parent state requires `0x800d` is invalid if it contains an AppDataUpdate targeting `0x800d`."

### P-AD-LEAF-LIMIT-01 — Account-devices leaf limit of 20 invalidates commits and creates no candidate edge

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_devices.qnt`; property module: `properties/account_devices_properties.qnt`; predicate: `P_AD_LEAF_LIMIT_01`.
- Formal statement: While the resulting state requires 0x800d no account may have more than max_leaves_per_account (20) current leaves; a Commit whose resulting state breaks this limit, including activation and active-admin Commits, is invalid and creates no candidate edge (account-devices-v1.md L125-L127/1).
- Expected falsification / finding: A resulting state leaving an account with more than 20 leaves in a group requiring 0x800d is accepted and creates a candidate edge.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 7 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-devices-v1.md#leaf-limit@L125-L127/1` (app-components/account-devices-v1.md L125-L127, disposition `verified`, status `normative`): "A Commit whose resulting state breaks it is invalid and creates no candidate edge ([../protocol-core/convergence.md](../protocol-core/convergence.md), "Candidate branches")."

### P-AD-MIGRATION-01 — Non-requiring groups remain valid and follow ordinary admin rules

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_devices.qnt`; property module: `properties/account_devices_properties.qnt`; predicate: `P_AD_MIGRATION_01`.
- Formal statement: Groups that do not require 0x800d remain valid, and in them adding or removing a leaf of one's own account follows the ordinary admin rules (account-devices-v1.md L235-L236/1).
- Expected falsification / finding: A non-admin same-account operation is authorized in a group that does not require 0x800d instead of following ordinary admin rules.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 7 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-devices-v1.md#migration@L235-L236/1` (app-components/account-devices-v1.md L235-L236, disposition `verified`, status `normative`): "Groups that do not require it remain valid, and in them adding or removing a leaf of one's own account follows the ordinary admin rules."

### P-AD-REMOVAL-01 — Account-devices requirement non-removal lifetime and invalid AppDataUpdate target

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_devices.qnt`; property module: `properties/account_devices_properties.qnt`; predicate: `P_AD_REMOVAL_01`.
- Formal statement: Once a group requires 0x800d it MUST keep requiring it for the rest of its lifetime; a Commit whose candidate parent requires it and whose resulting state does not is invalid and no member including an active admin is authorized to commit one; such a group has no dictionary entry and an AppDataUpdate remove targeting 0x800d is invalid (account-devices-v1.md L208/1, L208-L209/2, L210-L211/3).
- Expected falsification / finding: An active admin is authorized to commit a requirement drop or a state dropping a previously required 0x800d.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 7 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-devices-v1.md#removal@L208-L208/1` (app-components/account-devices-v1.md L208-L208, disposition `verified`, status `normative`): "Once a group requires this component, it MUST keep requiring it for the rest of the group's lifetime."
  - `app-components/account-devices-v1.md#removal@L208-L209/2` (app-components/account-devices-v1.md L208-L209, disposition `verified`, status `normative`): "A Commit whose candidate parent state requires `0x800d` and whose resulting state does not is invalid."
  - `app-components/account-devices-v1.md#removal@L210-L211/3` (app-components/account-devices-v1.md L210-L211, disposition `verified`, status `normative`): "Such a group has no dictionary entry to remove, and an AppDataUpdate `remove` targeting `0x800d` in it is invalid ("Data" above)."

### P-AD-SAMEACCOUNT-AUTH-01 — Same-account Add capability advertising, member authorization, admin combination and candidate-parent gating

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_devices.qnt`; property module: `properties/account_devices_properties.qnt`; predicate: `P_AD_SAMEACCOUNT_AUTH_01`.
- Formal statement: A same-account Add KeyPackage advertises every primitive, app component and role capability the Commit resulting state requires; when the candidate parent state requires 0x800d any current member, admin or not, may commit same-account Adds/Removes; an active admin may combine them with any other operation it is authorized to commit; when the candidate parent does not require 0x800d the component authorizes nothing, even in the Commit that activates it (account-devices-v1.md L63-L65/1, L75-L76/1, L87-L88/3, L93-L94/4).
- Expected falsification / finding: A non-admin Commit containing a same-account operation is authorized without the same-account shape, the component authorizes a same-account operation when the candidate parent does not require it, or an active admin is denied combination with another authorized operation.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 7 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-devices-v1.md#authorization@L75-L76/1` (app-components/account-devices-v1.md L75-L76, disposition `verified`, status `normative`): "When the candidate parent state requires `0x800d`, any current member MAY commit same-account Adds and same-account Removes, whether or not its account is an active admin."
  - `app-components/account-devices-v1.md#authorization@L87-L88/3` (app-components/account-devices-v1.md L87-L88, disposition `verified`, status `normative`): "Its Commit MAY combine same-account Adds and Removes with any other operation it is authorized to commit."
  - `app-components/account-devices-v1.md#authorization@L93-L94/4` (app-components/account-devices-v1.md L93-L94, disposition `verified`, status `normative`): "When the candidate parent state does not require `0x800d`, this component authorizes nothing, even in the Commit that activates it."
  - `app-components/account-devices-v1.md#same-account-operations@L63-L65/1` (app-components/account-devices-v1.md L63-L65, disposition `verified`, status `normative`): "Its KeyPackage MUST advertise support for every MLS primitive, app component, and component-owned role capability that the Commit's resulting state requires ([../foundation/key-packages.md](../foundation/key-packages.md), "Capability advertising")."

### P-AD-SAMEACCOUNT-SHAPE-01 — Same-account Commit shape prohibition and non-admin authorization_failed classification

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_devices.qnt`; property module: `properties/account_devices_properties.qnt`; predicate: `P_AD_SAMEACCOUNT_SHAPE_01`.
- Formal statement: A same-account Commit contains at least one same-account Add or Remove and MUST NOT contain AppDataUpdate, GroupContextExtensions, Update, SelfRemove or any other proposal, and MUST NOT reference any proposal by ProposalRef; a non-admin Commit containing a same-account operation without the same-account Commit shape is authorization_failed (account-devices-v1.md L81-L82/2,/2.2).
- Expected falsification / finding: A same-account Commit containing AppDataUpdate or another forbidden proposal/reference is treated as having the same-account Commit shape and is not classified authorization_failed.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 7 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-devices-v1.md#authorization@L81-L82/2` (app-components/account-devices-v1.md L81-L82, disposition `verified`, status `normative`): "A same-account Commit MUST NOT contain AppDataUpdate, GroupContextExtensions, Update, SelfRemove, or any other proposal, and MUST NOT reference any proposal by `ProposalRef`."
  - `app-components/account-devices-v1.md#authorization@L81-L82/2.2` (app-components/account-devices-v1.md L81-L82, disposition `verified`, status `normative`): "A same-account Commit MUST NOT contain AppDataUpdate, GroupContextExtensions, Update, SelfRemove, or any other proposal, and MUST NOT reference any proposal by `ProposalRef`."

### P-AD-SENDER-RULES-01 — Account-devices sender-side rules and prohibition on receiver rejection

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_devices.qnt`; property module: `properties/account_devices_properties.qnt`; predicate: `P_AD_SENDER_RULES_01`.
- Formal statement: Receivers MUST NOT reject a Commit or Welcome for breaking sender rules; a client MUST NOT commit a same-account Add without authenticating the KeyPackage as a user-approved device of its account, except in the founding Add Commit; a committer MUST NOT drop or omit a group requirement so a device qualifies; a founding creator MAY add its own account KeyPackages under ordinary selection rules; a same-account Remove is committed only for the user decision, device request or slot-gone cleanup (account-devices-v1.md L155-L156/1, L159-L160/2, L164-L165/3, L166-L168/4, L171-L175/5).
- Expected falsification / finding: A same-account Add Commit is permitted without authenticated user-approved device authentication outside the founding exemption.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 7 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-devices-v1.md#sender-rules@L155-L156/1` (app-components/account-devices-v1.md L155-L156, disposition `verified`, status `normative`): "A receiver cannot check where a KeyPackage came from, why a leaf was removed, or why a requirement changed, so a receiver MUST NOT reject a Commit or a Welcome for breaking them."
  - `app-components/account-devices-v1.md#sender-rules@L159-L160/2` (app-components/account-devices-v1.md L159-L160, disposition `verified`, status `normative`): "- A client MUST NOT commit a same-account Add unless it has authenticated the KeyPackage as belonging to a device of its account that its user approved."
  - `app-components/account-devices-v1.md#sender-rules@L164-L165/3` (app-components/account-devices-v1.md L164-L165, disposition `verified`, status `normative`): "- A committer MUST NOT drop or leave out a group requirement so that a device's KeyPackage qualifies for a same-account Add."
  - `app-components/account-devices-v1.md#sender-rules@L166-L168/4` (app-components/account-devices-v1.md L166-L168, disposition `verified`, status `normative`): "Its creator MAY add KeyPackages of its own account under the ordinary selection rules ([../foundation/key-packages.md](../foundation/key-packages.md)), as any inviter adds another account's."
  - `app-components/account-devices-v1.md#sender-rules@L171-L175/5` (app-components/account-devices-v1.md L171-L175, disposition `verified`, status `normative`): "- A client SHOULD commit a same-account Remove only to carry out its user's decision to remove that device, a request from the device being removed, such as signing out ([../protocol-core/member-departure.md](../protocol-core/member-departure.md), "Removal by another device of the same account"), or the cleanup after a device whose slot is gone for it ([../features/device-group.md](../features/device-group.md), "Devices the roster no longer lists")."

### P-AD-SUPPORT-INVARIANT-01 — Account-devices support invariant invalidates commits and creates no candidate edge

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_devices.qnt`; property module: `properties/account_devices_properties.qnt`; predicate: `P_AD_SUPPORT_INVARIANT_01`.
- Formal statement: While the resulting state requires 0x800d, every current leaf advertises 0x800d; a Commit whose resulting state breaks this invariant is invalid and creates no candidate edge (account-devices-v1.md L112-L113/2).
- Expected falsification / finding: A Commit whose resulting state requires 0x800d but has a leaf that does not advertise it is accepted and creates a candidate edge.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 7 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-devices-v1.md#support-invariant@L112-L113/2` (app-components/account-devices-v1.md L112-L113, disposition `verified`, status `normative`): "A Commit whose resulting state breaks it is invalid and creates no candidate edge ([../protocol-core/convergence.md](../protocol-core/convergence.md), "Candidate branches")."

### P-COMP-ACT-01 — Component activation requires support from every non-blank leaf

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/components.qnt`; property module: `properties/components_properties.qnt`; predicate: `P_COMP_ACT_01`.
- Formal statement: Every required component is implemented and advertised by every non-blank leaf; an activation succeeds exactly when every non-blank leaf advertised the id at that moment, blank slots being ignored; a leaf replacement or Add that lacks a required id is refused; an unimplemented id can never be required.
- Expected falsification / finding: A component is activated although a non-blank leaf does not advertise it.
- Bounds/abstraction: `{"constants":{"components":4,"leaves":2},"soundness_note":"Bounded component support matrix."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#activation@L172-L173/1` (app-components/README.md L172-L173, disposition `verified`, status `normative`): "Every non-blank resulting leaf, including each unchanged leaf, MUST advertise the id and satisfy the component's member requirements."
  - `app-components/README.md#advertising-support@L147-L147/2` (app-components/README.md L147-L147, disposition `verified`, status `normative`): "The replacement MUST still advertise every component id the group requires."
  - `app-components/README.md#negotiation@L121-L121/3` (app-components/README.md L121-L121, disposition `verified`, status `normative`): "A member that does not support every required component id MUST NOT join the group."
  - `app-components/account-devices-v1.md#support-invariant@L109-L110/1` (app-components/account-devices-v1.md L109-L110, disposition `verified`, status `normative`): "While the resulting state requires `0x800d`, every current leaf in it MUST advertise `0x800d` in its `app_components` support list."

## Models

- `protocol/account_devices.qnt` — properties: P-AD-ACTIVATION-01, P-AD-DATA-01, P-AD-LEAF-LIMIT-01, P-AD-MIGRATION-01, P-AD-REMOVAL-01, P-AD-SAMEACCOUNT-AUTH-01, P-AD-SAMEACCOUNT-SHAPE-01, P-AD-SENDER-RULES-01, P-AD-SUPPORT-INVARIANT-01; evidence classes: decision-table-check; model review: UNREVIEWED
- `protocol/components.qnt` — properties: P-COMP-ACT-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Claim `C-COMPONENTS` (status `active`, relationship `all_hold`): Component activation requires support from every non-blank leaf, unknown required ids fail closed while unknown unrequired entries are preserved opaquely without enabling a feature, and updates apply deterministically once.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
