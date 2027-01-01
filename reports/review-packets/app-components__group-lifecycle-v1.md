# Independent review packet — app-components/group-lifecycle-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 8; out-of-scope: 1, tested: 1, verified: 6.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/group-lifecycle-v1.md#convergence-and-realization@L102-L103/1` | MAY | - retains a read-only authenticated tombstone and MAY retain delivered application history; and (`app-components/group-lifecycle-v1.md` L102-L103) | out-of-scope (Permissive local retention of delivered application history after disband.) |  |  |
| `app-components/group-lifecycle-v1.md#disband-update-and-commit-shape@L57-L59/1` | MUST | A disband update MUST be inline in the Commit that realizes it; a standalone or by-reference disband proposal is invalid. (`app-components/group-lifecycle-v1.md` L57-L59) | verified | P-AUTHZ-AUTH-01 |  |
| `app-components/group-lifecycle-v1.md#enablement-for-existing-groups@L39-L40/1` | MAY | A group that predates this component MAY omit it and MAY omit `0x800c` from its required `app_components` list. (`app-components/group-lifecycle-v1.md` L39-L40) | verified | P-LIFE-COMPONENT-01 |  |
| `app-components/group-lifecycle-v1.md#enablement-for-existing-groups@L39-L40/1.2` | MAY | A group that predates this component MAY omit it and MAY omit `0x800c` from its required `app_components` list. (`app-components/group-lifecycle-v1.md` L39-L40) | verified | P-LIFE-COMPONENT-01 |  |
| `app-components/group-lifecycle-v1.md#enablement-for-existing-groups@L43-L43/2` | MAY | An active admin MAY enable disbanding in one Commit that: (`app-components/group-lifecycle-v1.md` L43-L43) | verified | P-LIFE-COMPONENT-01 |  |
| `app-components/group-lifecycle-v1.md#enablement-for-existing-groups@L52-L53/3` | MUST | Once required, this component MUST remain present and required for the remainder of the group's lifetime. (`app-components/group-lifecycle-v1.md` L52-L53) | verified | P-AUTHZ-COUPLE-01, P-COMP-DET-01 |  |
| `app-components/group-lifecycle-v1.md#removal@L119-L120/1` | DECLARATIVE | An AppDataUpdate `remove` operation targeting it is invalid. (`app-components/group-lifecycle-v1.md` L119-L120) | verified | P-LIFE-COMPONENT-01 |  |
| `app-components/group-lifecycle-v1.md#state@L22-L23/1` | DECLARATIVE | Every other value and every encoding with trailing bytes is invalid. (`app-components/group-lifecycle-v1.md` L22-L23) | tested |  | obligation-app-components_group-lifecycle-v1_md-state-L22-L23_1-1, obligation-app-components_group-lifecycle-v1_md-state-L22-L23_1-2, obligation-app-components_group-lifecycle-v1_md-state-L22-L23_1-3, obligation-app-components_group-lifecycle-v1_md-state-L22-L23_1-4 |

## Properties and cited sentences side by side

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

### P-COMP-DET-01 — At most one operation per component per Commit; an invalid operation invalidates the whole Commit

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/components.qnt`; property module: `properties/components_properties.qnt`; predicate: `P_COMP_DET_01`.
- Formal statement: A Commit with two operations for one component id is invalid; any invalid operation invalidates the whole Commit and leaves every entry unchanged; a valid Commit changes exactly the targeted entries (app-components/README.md L253-262).
- Expected falsification / finding: A Commit with a repeated component id or one invalid operation is applied, wholly or partially.
- Bounds/abstraction: `{"constants":{"components":4,"updates":200},"soundness_note":"Bounded deterministic update id scenarios."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#groupcontext-update-processing@L261-L262/1` (app-components/README.md L261-L262, disposition `verified`, status `normative`): "A Commit MUST contain at most one operation for a given component id, whether that operation adds, updates, or removes the component."
  - `app-components/README.md#groupcontext-update-processing@L278-L278/3` (app-components/README.md L278-L278, disposition `verified`, status `normative`): "Update rules MUST be deterministic."
  - `app-components/group-lifecycle-v1.md#enablement-for-existing-groups@L52-L53/3` (app-components/group-lifecycle-v1.md L52-L53, disposition `verified`, status `normative`): "Once required, this component MUST remain present and required for the remainder of the group's lifetime."

### P-LIFE-COMPONENT-01 — Lifecycle component predating omission, enablement commit validity and removal invalidity

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_LIFE_COMPONENT_01`.
- Formal statement: A group predating the lifecycle component MAY omit it and MAY omit 0x800c from its required app_components list and remains valid; an active admin MAY enable disbanding in one Commit that adds active state if absent and adds 0x800c to the required list, valid only when every resulting member leaf advertises 0x800c; an AppDataUpdate remove targeting it is invalid (group-lifecycle-v1.md L39-L40/1,/1.2, L43/2, L119-L120/1).
- Expected falsification / finding: A predating group is invalid for omitting the component or 0x800c, enablement is valid without an active admin, added active/required state or all leaves advertising 0x800c, or a remove targeting the lifecycle component is valid.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/group-lifecycle-v1.md#enablement-for-existing-groups@L39-L40/1` (app-components/group-lifecycle-v1.md L39-L40, disposition `verified`, status `normative`): "A group that predates this component MAY omit it and MAY omit `0x800c` from its required `app_components` list."
  - `app-components/group-lifecycle-v1.md#enablement-for-existing-groups@L39-L40/1.2` (app-components/group-lifecycle-v1.md L39-L40, disposition `verified`, status `normative`): "A group that predates this component MAY omit it and MAY omit `0x800c` from its required `app_components` list."
  - `app-components/group-lifecycle-v1.md#enablement-for-existing-groups@L43-L43/2` (app-components/group-lifecycle-v1.md L43-L43, disposition `verified`, status `normative`): "An active admin MAY enable disbanding in one Commit that:"
  - `app-components/group-lifecycle-v1.md#removal@L119-L120/1` (app-components/group-lifecycle-v1.md L119-L120, disposition `verified`, status `normative`): "An AppDataUpdate `remove` operation targeting it is invalid."

## Models

- `protocol/authz.qnt` — properties: P-AUTHZ-AUTH-01, P-AUTHZ-COUPLE-01; evidence classes: proved-over-unlinked-model; model review: UNREVIEWED
- `protocol/component_rules.qnt` — properties: P-LIFE-COMPONENT-01; evidence classes: decision-table-check; model review: UNREVIEWED
- `protocol/components.qnt` — properties: P-COMP-DET-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Claim `C-AUTHZ` (status `active`, relationship `all_hold`): Admin/member coupling, source-epoch admin authorization, SelfRemove shape checks, inline disband shape and terminal absorption follow the authorization rules.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
