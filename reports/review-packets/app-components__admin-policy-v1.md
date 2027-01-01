# Independent review packet — app-components/admin-policy-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 20; verified: 20.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/admin-policy-v1.md#active-admins@L37-L38/1` | MUST | A commit that removes an account's last member leaf MUST also remove that account's key from `admins` in the same commit. (`app-components/admin-policy-v1.md` L37-L38) | verified | P-AUTHZ-COUPLE-01 |  |
| `app-components/admin-policy-v1.md#active-admins@L38-L39/2` | DECLARATIVE | An admin-policy state that lists an account with no member leaf is invalid in the resulting epoch, so in valid group state every key in `admins` names an active admin. (`app-components/admin-policy-v1.md` L38-L39) | verified | P-ADMIN-STATE-01 |  |
| `app-components/admin-policy-v1.md#active-admins@L43-L46/3` | DECLARATIVE | SelfRemove never triggers the coupling rule: a SelfRemove proposal whose sender is still an active admin is invalid at the sender check, so the admin-policy update that removes a departing admin always lands in an earlier commit, and the account is no longer listed in `admins` by the time its SelfRemove commits. (`app-components/admin-policy-v1.md` L43-L46) | verified | P-ADMIN-SELFREMOVE-01 |  |
| `app-components/admin-policy-v1.md#admin-gated-actions@L100-L100/5` | DECLARATIVE | The following non-component operations also require an active admin to commit: (`app-components/admin-policy-v1.md` L100-L100) | verified | P-ADMIN-GATE-01 |  |
| `app-components/admin-policy-v1.md#admin-gated-actions@L110-L113/1` | MAY | When the candidate parent state requires [`marmot.group.account-devices.v1`](./account-devices-v1.md), any member, admin or not, MAY commit an Add of a KeyPackage whose credential identity is its own account and a Remove of another current leaf of its own account, as that component defines. (`app-components/admin-policy-v1.md` L110-L113) | verified | P-ADMIN-GATE-01, P-DEP-REENTRY-01 |  |
| `app-components/admin-policy-v1.md#admin-gated-actions@L119-L122/6` | DECLARATIVE | The receiver identifies the inviter from the MLS GroupInfo signer leaf and rejects the Welcome unless that leaf's MLS-authenticated Marmot account identity is an active admin in the joined group state, or is the receiver's own account identity in a joined state that requires `marmot.group.account-devices.v1`. (`app-components/admin-policy-v1.md` L119-L122) | verified | P-ADMIN-WELCOME-01 |  |
| `app-components/admin-policy-v1.md#admin-gated-actions@L122-L123/7` | DECLARATIVE | This component is the membership-add authority for v1 groups, apart from that same-account exception: if it is absent, no member is authorized to add, so the receiver rejects the Welcome. (`app-components/admin-policy-v1.md` L122-L123) | verified | P-ADMIN-WELCOME-01 |  |
| `app-components/admin-policy-v1.md#admin-gated-actions@L129-L129/2` | MAY | - a non-admin member MAY self-remove (`app-components/admin-policy-v1.md` L129-L129) | verified | P-ADMIN-GATE-01 |  |
| `app-components/admin-policy-v1.md#admin-gated-actions@L130-L130/8` | DECLARATIVE | - a SelfRemove proposal whose sender is an active admin in its authenticated source-epoch state is invalid (`app-components/admin-policy-v1.md` L130-L130) | verified | P-ADMIN-GATE-01 |  |
| `app-components/admin-policy-v1.md#admin-gated-actions@L133-L133/3` | MAY | - any remaining authorized member MAY commit a SelfRemove proposal (`app-components/admin-policy-v1.md` L133-L133) | verified | P-ADMIN-GATE-01 |  |
| `app-components/admin-policy-v1.md#admin-gated-actions@L134-L134/4` | MUST NOT | - the committer of a SelfRemove proposal MUST NOT be the leaving member (`app-components/admin-policy-v1.md` L134-L134) | verified | P-AUTHZ-AUTH-01 |  |
| `app-components/admin-policy-v1.md#authorization@L84-L84/1` | MAY | Only an active admin MAY send a standalone admin policy update proposal. (`app-components/admin-policy-v1.md` L84-L84) | verified | P-ADMIN-GATE-01 |  |
| `app-components/admin-policy-v1.md#authorization@L86-L86/2` | MAY | Only an active admin MAY commit an admin policy update. (`app-components/admin-policy-v1.md` L86-L86) | verified | P-AUTHZ-AUTH-01 |  |
| `app-components/admin-policy-v1.md#removal@L147-L148/1` | MUST | This component is the sole admin authority for v1 groups and MUST remain present and required for the lifetime of a Marmot group. (`app-components/admin-policy-v1.md` L147-L148) | verified | P-ADMIN-REMOVE-01 |  |
| `app-components/admin-policy-v1.md#removal@L148-L149/4` | DECLARATIVE | An AppDataUpdate `remove` operation targeting this component is invalid, so no member, including an active admin, is authorized to commit one. (`app-components/admin-policy-v1.md` L148-L149) | verified | P-ADMIN-REMOVE-01 |  |
| `app-components/admin-policy-v1.md#removal@L149-L150/5` | DECLARATIVE | Deleting or abandoning a local group is not a component removal and does not require a group-state commit. (`app-components/admin-policy-v1.md` L149-L150) | verified | P-ADMIN-REMOVE-01 |  |
| `app-components/admin-policy-v1.md#removal@L154-L157/2` | MUST | Its resulting admin list MUST contain exactly the authenticated committer's account so the final mechanical MLS state still satisfies the nonempty-admin and admin/leaf invariants before live MLS state is deleted. (`app-components/admin-policy-v1.md` L154-L157) | verified | P-ADMIN-REMOVE-01 |  |
| `app-components/admin-policy-v1.md#removal@L161-L163/3` | MUST NOT | Members must create a new group to recover governance; local or out-of-band policy MUST NOT elevate another account inside the frozen group. (`app-components/admin-policy-v1.md` L161-L163) | verified | P-ADMIN-REMOVE-01 |  |
| `app-components/admin-policy-v1.md#validation@L72-L73/1` | DECLARATIVE | Commit validity already spans components, so a commit whose resulting epoch lists an admin key with no member leaf is invalid. (`app-components/admin-policy-v1.md` L72-L73) | verified | P-ADMIN-STATE-01 |  |
| `app-components/admin-policy-v1.md#validation@L78-L80/2` | DECLARATIVE | A Commit that omits `0x8003` from resulting `app_components`, removes the dictionary entry, or removes a listed account's last member leaf without also updating this component is invalid whether or not it re-serializes this component's bytes. (`app-components/admin-policy-v1.md` L78-L80) | verified | P-ADMIN-STATE-01 |  |

## Properties and cited sentences side by side

### P-ADMIN-GATE-01 — Admin gating for standalone proposals, non-component operations, same-account exceptions and SelfRemove

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_ADMIN_GATE_01`.
- Formal statement: Only an active admin MAY send a standalone admin policy update proposal; non-component invite, remove-other, required-component, required-capability and reinit operations require an active admin to commit; when the candidate parent requires account-devices a member MAY commit an Add of its own account and a Remove of another current leaf of its own account; a non-admin member MAY self-remove; a SelfRemove proposal from a source-epoch active admin is invalid; any remaining authorized member MAY commit a SelfRemove proposal, but not the leaving member (admin-policy-v1.md L84/1, L100/5, L110-L113/1, L129/2, L130/8, L133/3).
- Expected falsification / finding: A non-admin sends a standalone admin update, a listed non-component operation is committed without an active admin, a same-account exception applies without the required parent component, a SelfRemove proposal from an active admin source is accepted, or the leaving member commits its own SelfRemove.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/admin-policy-v1.md#admin-gated-actions@L100-L100/5` (app-components/admin-policy-v1.md L100-L100, disposition `verified`, status `normative`): "The following non-component operations also require an active admin to commit:"
  - `app-components/admin-policy-v1.md#admin-gated-actions@L110-L113/1` (app-components/admin-policy-v1.md L110-L113, disposition `verified`, status `normative`): "When the candidate parent state requires [`marmot.group.account-devices.v1`](./account-devices-v1.md), any member, admin or not, MAY commit an Add of a KeyPackage whose credential identity is its own account and a Remove of another current leaf of its own account, as that component defines."
  - `app-components/admin-policy-v1.md#admin-gated-actions@L129-L129/2` (app-components/admin-policy-v1.md L129-L129, disposition `verified`, status `normative`): "- a non-admin member MAY self-remove"
  - `app-components/admin-policy-v1.md#admin-gated-actions@L130-L130/8` (app-components/admin-policy-v1.md L130-L130, disposition `verified`, status `normative`): "- a SelfRemove proposal whose sender is an active admin in its authenticated source-epoch state is invalid"
  - `app-components/admin-policy-v1.md#admin-gated-actions@L133-L133/3` (app-components/admin-policy-v1.md L133-L133, disposition `verified`, status `normative`): "- any remaining authorized member MAY commit a SelfRemove proposal"
  - `app-components/admin-policy-v1.md#authorization@L84-L84/1` (app-components/admin-policy-v1.md L84-L84, disposition `verified`, status `normative`): "Only an active admin MAY send a standalone admin policy update proposal."

### P-ADMIN-REMOVE-01 — Admin-policy permanence, removal invalidity, local deletion, terminal disband and frozen-group elevation

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_ADMIN_REMOVE_01`.
- Formal statement: The admin-policy component remains present and required for the lifetime of a Marmot group; an AppDataUpdate remove targeting it is invalid; deleting or abandoning a local group is not a component removal and does not require a group-state commit; a terminal disband Commit's resulting admin list contains exactly the authenticated committer's account so the mechanical state still satisfies the nonempty-admin and admin/leaf invariants; local or out-of-band policy MUST NOT elevate another account inside a frozen group (admin-policy-v1.md L147-L148/1, L148-L149/4, L149-L150/5, L154-L157/2, L161-L163/3).
- Expected falsification / finding: Admin-policy is removed or left unrequired, a remove targeting it is valid, local deletion requires a group-state commit, terminal disband is valid without exactly the committer as resulting admin, or an elevation inside a frozen group is permitted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/admin-policy-v1.md#removal@L147-L148/1` (app-components/admin-policy-v1.md L147-L148, disposition `verified`, status `normative`): "This component is the sole admin authority for v1 groups and MUST remain present and required for the lifetime of a Marmot group."
  - `app-components/admin-policy-v1.md#removal@L148-L149/4` (app-components/admin-policy-v1.md L148-L149, disposition `verified`, status `normative`): "An AppDataUpdate `remove` operation targeting this component is invalid, so no member, including an active admin, is authorized to commit one."
  - `app-components/admin-policy-v1.md#removal@L149-L150/5` (app-components/admin-policy-v1.md L149-L150, disposition `verified`, status `normative`): "Deleting or abandoning a local group is not a component removal and does not require a group-state commit."
  - `app-components/admin-policy-v1.md#removal@L154-L157/2` (app-components/admin-policy-v1.md L154-L157, disposition `verified`, status `normative`): "Its resulting admin list MUST contain exactly the authenticated committer's account so the final mechanical MLS state still satisfies the nonempty-admin and admin/leaf invariants before live MLS state is deleted."
  - `app-components/admin-policy-v1.md#removal@L161-L163/3` (app-components/admin-policy-v1.md L161-L163, disposition `verified`, status `normative`): "Members must create a new group to recover governance; local or out-of-band policy MUST NOT elevate another account inside the frozen group."

### P-ADMIN-SELFREMOVE-01 — SelfRemove never triggers coupling and an active-admin sender makes the proposal invalid

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_ADMIN_SELFREMOVE_01`.
- Formal statement: SelfRemove never triggers the coupling rule: a SelfRemove proposal whose sender is still an active admin is invalid at the sender check, the admin-policy update removing a departing admin lands in an earlier commit, and the account is no longer listed in admins by the time its SelfRemove commits (admin-policy-v1.md L43-L46/3).
- Expected falsification / finding: SelfRemove triggers the coupling rule, a SelfRemove proposal from a source-epoch active admin is accepted, or an earlier admin-policy update fails to remove the account from admins before SelfRemove.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/admin-policy-v1.md#active-admins@L43-L46/3` (app-components/admin-policy-v1.md L43-L46, disposition `verified`, status `normative`): "SelfRemove never triggers the coupling rule: a SelfRemove proposal whose sender is still an active admin is invalid at the sender check, so the admin-policy update that removes a departing admin always lands in an earlier commit, and the account is no longer listed in `admins` by the time its SelfRemove commits."

### P-ADMIN-STATE-01 — Admin-policy state and commit validity across component membership, dictionary and member leaf coupling

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_ADMIN_STATE_01`.
- Formal statement: An admin-policy state listing an account with no member leaf is invalid in the resulting epoch; a commit whose resulting epoch lists an admin key with no member leaf is invalid; a Commit omitting 0x8003 from resulting app_components, removing the dictionary entry, or removing a listed account's last member leaf without updating this component is invalid whether or not it re-serializes this component's bytes (admin-policy-v1.md L38-L39/2, L72-L73/1, L78-L80/2).
- Expected falsification / finding: An admin-policy state or Commit lists an admin key with no member leaf, or a Commit omits 0x8003, removes its dictionary entry or removes a listed account's last leaf without updating the component.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/admin-policy-v1.md#active-admins@L38-L39/2` (app-components/admin-policy-v1.md L38-L39, disposition `verified`, status `normative`): "An admin-policy state that lists an account with no member leaf is invalid in the resulting epoch, so in valid group state every key in `admins` names an active admin."
  - `app-components/admin-policy-v1.md#validation@L72-L73/1` (app-components/admin-policy-v1.md L72-L73, disposition `verified`, status `normative`): "Commit validity already spans components, so a commit whose resulting epoch lists an admin key with no member leaf is invalid."
  - `app-components/admin-policy-v1.md#validation@L78-L80/2` (app-components/admin-policy-v1.md L78-L80, disposition `verified`, status `normative`): "A Commit that omits `0x8003` from resulting `app_components`, removes the dictionary entry, or removes a listed account's last member leaf without also updating this component is invalid whether or not it re-serializes this component's bytes."

### P-ADMIN-WELCOME-01 — Welcome inviter authorization by active admin or own-account exception and admin-policy presence

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_ADMIN_WELCOME_01`.
- Formal statement: The receiver identifies the inviter from the GroupInfo signer leaf and rejects the Welcome unless that leaf's account identity is an active admin in the joined group state, or is the receiver's own account identity in a joined state that requires marmot.group.account-devices.v1; if the admin-policy component is absent no member is authorized to add, so the receiver rejects the Welcome (admin-policy-v1.md L119-L122/6, L122-L123/7).
- Expected falsification / finding: A Welcome is accepted although the admin-policy component is absent, the inviter is neither an active admin nor the receiver's own account under account-devices, or the inviter is the receiver's own account without requiring account-devices.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/admin-policy-v1.md#admin-gated-actions@L119-L122/6` (app-components/admin-policy-v1.md L119-L122, disposition `verified`, status `normative`): "The receiver identifies the inviter from the MLS GroupInfo signer leaf and rejects the Welcome unless that leaf's MLS-authenticated Marmot account identity is an active admin in the joined group state, or is the receiver's own account identity in a joined state that requires `marmot.group.account-devices.v1`."
  - `app-components/admin-policy-v1.md#admin-gated-actions@L122-L123/7` (app-components/admin-policy-v1.md L122-L123, disposition `verified`, status `normative`): "This component is the membership-add authority for v1 groups, apart from that same-account exception: if it is absent, no member is authorized to add, so the receiver rejects the Welcome."

### P-AUTHZ-AUTH-01 — Parent-relative authorization, source-epoch admin and SelfRemove checks

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/authz.qnt`; property module: `properties/authz_properties.qnt`; predicate: `P_AUTHZ_AUTH_01`.
- Formal statement: Every validated commit (accepted, retained candidate or losing candidate) satisfied, against its recorded candidate parent: committer leaf ownership; admin gating of privileged kinds and of admin-policy updates; the SelfRemove shape; the 0x800d requirement and leaf ownership for same-account removal; the 0x800c requirement, inline shape and sole-admin result for disband; and at most one commit is applied per source epoch.
- Expected falsification / finding: A commit is validated without leaf ownership, admin authority, the required component, or with a stale source epoch.
- Bounds/abstraction: `{"constants":{"accounts":4,"epochs":4},"soundness_note":"Bounded generated commit attempts and source-epoch admin records."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/admin-policy-v1.md#admin-gated-actions@L134-L134/4` (app-components/admin-policy-v1.md L134-L134, disposition `verified`, status `normative`): "- the committer of a SelfRemove proposal MUST NOT be the leaving member"
  - `app-components/admin-policy-v1.md#authorization@L86-L86/2` (app-components/admin-policy-v1.md L86-L86, disposition `verified`, status `normative`): "Only an active admin MAY commit an admin policy update."
  - `app-components/group-lifecycle-v1.md#disband-update-and-commit-shape@L57-L59/1` (app-components/group-lifecycle-v1.md L57-L59, disposition `verified`, status `normative`): "A disband update MUST be inline in the Commit that realizes it; a standalone or by-reference disband proposal is invalid."
  - `protocol-core/member-departure.md#behavior@L52-L52/2` (protocol-core/member-departure.md L52-L52, disposition `verified`, status `normative`): "A non-admin member MAY self-remove if the MLS proposal is valid."
  - `protocol-core/member-departure.md#behavior@L69-L69/6` (protocol-core/member-departure.md L69-L69, disposition `verified`, status `normative`): "The leaving member MUST NOT commit its own SelfRemove proposal."
  - `protocol-core/member-departure.md#selfremove-commits@L138-L139/1` (protocol-core/member-departure.md L138-L139, disposition `verified`, status `normative`): "A SelfRemove-only Commit MAY reference one or more valid retained SelfRemove proposals and MUST NOT contain another proposal type."
  - `protocol-core/member-departure.md#selfremove-commits@L138-L139/1.2` (protocol-core/member-departure.md L138-L139, disposition `verified`, status `normative`): "A SelfRemove-only Commit MAY reference one or more valid retained SelfRemove proposals and MUST NOT contain another proposal type."

### P-AUTHZ-COUPLE-01 — Admin set stays coupled to member leaves; removing an admin account needs a policy update

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/authz.qnt`; property module: `properties/authz_properties.qnt`; predicate: `P_AUTHZ_COUPLE_01`.
- Formal statement: The admin list is never empty and every admin has a member leaf; a commit without an admin-policy update carries the parent admin set forward unchanged; a Remove of a listed admin account without an admin-policy update is rejected (admin-policy-v1.md L65-66, L79-83).
- Expected falsification / finding: An admin account loses its last leaf without a policy update and the commit is accepted, silently stripping the admin.
- Bounds/abstraction: `{"constants":{"accounts":4},"soundness_note":"Bounded admin/member coupling transitions."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/admin-policy-v1.md#active-admins@L37-L38/1` (app-components/admin-policy-v1.md L37-L38, disposition `verified`, status `normative`): "A commit that removes an account's last member leaf MUST also remove that account's key from `admins` in the same commit."
  - `app-components/group-lifecycle-v1.md#enablement-for-existing-groups@L52-L53/3` (app-components/group-lifecycle-v1.md L52-L53, disposition `verified`, status `normative`): "Once required, this component MUST remain present and required for the remainder of the group's lifetime."

### P-DEP-REENTRY-01 — A removed member is a member again only through an authorized Add and a fresh Welcome

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/member_departure.qnt`; property module: `properties/member_departure_properties.qnt`; predicate: `P_DEP_REENTRY_01`.
- Formal statement: In every accepted transition a leaf that is not in the parent state is in the child state only if the Commit is an Add of it committed by a current member that is an active admin, or by a device of the same account while account-devices is required; and a local copy that was removed is active again only after processing a Welcome for a state that such an accepted Add produced after the removal (protocol-core/member-departure.md L253-L256; app-components/admin-policy-v1.md L104-L113).
- Expected falsification / finding: A leaf enters the group through a Commit that is not an Add by an authorized current member (for example an Add by the removed member itself, by a removed device of an admin account, or by a non-admin), or a removed copy becomes active without a Welcome for an accepted Add made after its removal.
- Bounds/abstraction: `{"constants":{},"soundness_note":"State machine over one group, five leaves of four accounts, at most six accepted Commits, with lagging, crashing and rejoining devices, a tip-replacing fork and an adversary publishing arbitrary Commits and proposals. MLS bytes, signatures and encryption are opaque; a Welcome exists only for an accepted Add (forged Welcomes and the join-time checks of joining.md are not modelled) and is consumed once. Bounded evidence only."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/admin-policy-v1.md#admin-gated-actions@L110-L113/1` (app-components/admin-policy-v1.md L110-L113, disposition `verified`, status `normative`): "When the candidate parent state requires [`marmot.group.account-devices.v1`](./account-devices-v1.md), any member, admin or not, MAY commit an Add of a KeyPackage whose credential identity is its own account and a Remove of another current leaf of its own account, as that component defines."

## Models

- `protocol/authz.qnt` — properties: P-AUTHZ-AUTH-01, P-AUTHZ-COUPLE-01; evidence classes: proved-over-unlinked-model; model review: UNREVIEWED
- `protocol/component_rules.qnt` — properties: P-ADMIN-GATE-01, P-ADMIN-REMOVE-01, P-ADMIN-SELFREMOVE-01, P-ADMIN-STATE-01, P-ADMIN-WELCOME-01; evidence classes: decision-table-check; model review: UNREVIEWED
- `protocol/member_departure.qnt` — properties: P-DEP-REENTRY-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Claim `C-AUTHZ` (status `active`, relationship `all_hold`): Admin/member coupling, source-epoch admin authorization, SelfRemove shape checks, inline disband shape and terminal absorption follow the authorization rules.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
