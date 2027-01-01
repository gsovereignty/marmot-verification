# Independent review packet — app-components/group-encrypted-media-v2.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 16; out-of-scope: 1, tested: 7, verified: 8.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/group-encrypted-media-v2.md#authorization@L101-L101/1` | MAY | Only an active admin MAY send a standalone encrypted-media policy update proposal. (`app-components/group-encrypted-media-v2.md` L101-L101) | verified | P-MEDIA-AUTH-01 |  |
| `app-components/group-encrypted-media-v2.md#authorization@L103-L103/2` | MAY | Only an active admin MAY commit an encrypted-media policy update. (`app-components/group-encrypted-media-v2.md` L103-L103) | verified | P-MEDIA-AUTH-01 |  |
| `app-components/group-encrypted-media-v2.md#migration@L118-L119/1` | MUST NOT | Component id `0x8008` remains the frozen v1 policy and MUST NOT be reinterpreted as v2. (`app-components/group-encrypted-media-v2.md` L118-L119) | tested |  | obligation-app-components_group-encrypted-media-v2_md-migration-L118-L119_1-1, obligation-app-components_group-encrypted-media-v2_md-migration-L118-L119_1-2 |
| `app-components/group-encrypted-media-v2.md#migration@L121-L122/2` | MAY | An authorized Commit MAY atomically add this component, replace `0x8008` with `0x800b` in resulting `app_components`, and remove the v1 component. (`app-components/group-encrypted-media-v2.md` L121-L122) | verified | P-MEDIA-MIGRATION-01 |  |
| `app-components/group-encrypted-media-v2.md#migration@L122-L123/3` | MAY | A client MAY retain legacy v1 rendering support; current-profile senders create only v2 references. (`app-components/group-encrypted-media-v2.md` L122-L123) | out-of-scope (Permissive local legacy v1 rendering support.) |  |  |
| `app-components/group-encrypted-media-v2.md#removal@L110-L110/1` | MAY | Only an active admin MAY commit removal of this component. (`app-components/group-encrypted-media-v2.md` L110-L110) | verified | P-MEDIA-AUTH-01 |  |
| `app-components/group-encrypted-media-v2.md#removal@L112-L113/2` | MAY | This component MAY be removed in the same authorized Commit that removes it from resulting GroupContext `app_components`; it is invalid if the resulting state still lists it as required. (`app-components/group-encrypted-media-v2.md` L112-L113) | verified | P-MEDIA-REMOVAL-01 |  |
| `app-components/group-encrypted-media-v2.md#removal@L113-L114/3` | MUST NOT | Application-profile policy is not authenticated group state and MUST NOT independently make otherwise-valid component removal invalid. (`app-components/group-encrypted-media-v2.md` L113-L114) | verified | P-MEDIA-REMOVAL-01 |  |
| `app-components/group-encrypted-media-v2.md#state@L37-L37/1` | MUST | `media_format` MUST be `encrypted-media-v2`. (`app-components/group-encrypted-media-v2.md` L37-L37) | tested |  | obligation-app-components_group-encrypted-media-v2_md-state-L37-L37_1-1, obligation-app-components_group-encrypted-media-v2_md-state-L37-L37_1-2 |
| `app-components/group-encrypted-media-v2.md#state@L41-L41/2` | MAY | `allowed_locator_kinds` is the list of locator kinds that media messages MAY use. (`app-components/group-encrypted-media-v2.md` L41-L41) | verified | P-MEDIA-VALIDATION-01 |  |
| `app-components/group-encrypted-media-v2.md#state@L47-L48/3` | MUST NOT | For `default_blob_endpoints` the order is the upload/fetch fallback priority, so it is semantically significant and MUST NOT be reordered. (`app-components/group-encrypted-media-v2.md` L47-L48) | tested |  | obligation-app-components_group-encrypted-media-v2_md-state-L47-L48_3-1, obligation-app-components_group-encrypted-media-v2_md-state-L47-L48_3-2 |
| `app-components/group-encrypted-media-v2.md#validation@L82-L82/3` | DECLARATIVE | - endpoints with userinfo, queries, fragments, or missing hosts are invalid (`app-components/group-encrypted-media-v2.md` L82-L82) | tested |  | obligation-app-components_group-encrypted-media-v2_md-validation-L82-L82_3-1, obligation-app-components_group-encrypted-media-v2_md-validation-L82-L82_3-2, obligation-app-components_group-encrypted-media-v2_md-validation-L82-L82_3-3, obligation-app-components_group-encrypted-media-v2_md-validation-L82-L82_3-4, obligation-app-components_group-encrypted-media-v2_md-validation-L82-L82_3-5 |
| `app-components/group-encrypted-media-v2.md#validation@L88-L90/1` | MUST | State bytes MUST be canonical per [../foundation/canonical-encoding.md](../foundation/canonical-encoding.md) ("Canonical decoding"): a decoder rejects state whose bytes differ from the canonical re-encoding of the decoded value and MUST NOT trim, case-fold, normalize, or deduplicate a value while decoding it. (`app-components/group-encrypted-media-v2.md` L88-L90) | tested |  | obligation-app-components_group-encrypted-media-v2_md-validation-L88-L90_1-1, obligation-app-components_group-encrypted-media-v2_md-validation-L88-L90_1-2 |
| `app-components/group-encrypted-media-v2.md#validation@L88-L90/1.2` | MUST NOT | State bytes MUST be canonical per [../foundation/canonical-encoding.md](../foundation/canonical-encoding.md) ("Canonical decoding"): a decoder rejects state whose bytes differ from the canonical re-encoding of the decoded value and MUST NOT trim, case-fold, normalize, or deduplicate a value while decoding it. (`app-components/group-encrypted-media-v2.md` L88-L90) | tested |  | obligation-app-components_group-encrypted-media-v2_md-validation-L88-L90_1_2-1, obligation-app-components_group-encrypted-media-v2_md-validation-L88-L90_1_2-2, obligation-app-components_group-encrypted-media-v2_md-validation-L88-L90_1_2-3, obligation-app-components_group-encrypted-media-v2_md-validation-L88-L90_1_2-4 |
| `app-components/group-encrypted-media-v2.md#validation@L90-L92/4` | DECLARATIVE | List order and uniqueness are producer-side rules; a decoder rejects a duplicate entry rather than removing it, and rejects a non-normalized URL or locator kind rather than repairing it. (`app-components/group-encrypted-media-v2.md` L90-L92) | tested |  | obligation-app-components_group-encrypted-media-v2_md-validation-L90-L92_4-1, obligation-app-components_group-encrypted-media-v2_md-validation-L90-L92_4-2, obligation-app-components_group-encrypted-media-v2_md-validation-L90-L92_4-3 |
| `app-components/group-encrypted-media-v2.md#validation@L94-L96/2` | MUST NOT | Destination reachability, trust, and permission to contact an endpoint are local application policy and MUST NOT affect whether the component bytes or their carrying Commit are valid. (`app-components/group-encrypted-media-v2.md` L94-L96) | verified | P-MEDIA-VALIDATION-01 |  |

## Properties and cited sentences side by side

### P-MEDIA-AUTH-01 — Encrypted-media policy update proposal, commit and removal authorization

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_MEDIA_AUTH_01`.
- Formal statement: Only an active admin MAY send a standalone encrypted-media policy update proposal; only an active admin MAY commit an encrypted-media policy update; only an active admin MAY commit removal of this component (group-encrypted-media-v2.md L101/1, L103/2, L110/1).
- Expected falsification / finding: A non-admin proposal, update commit or removal commit for the encrypted-media policy component is authorized.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/group-encrypted-media-v2.md#authorization@L101-L101/1` (app-components/group-encrypted-media-v2.md L101-L101, disposition `verified`, status `normative`): "Only an active admin MAY send a standalone encrypted-media policy update proposal."
  - `app-components/group-encrypted-media-v2.md#authorization@L103-L103/2` (app-components/group-encrypted-media-v2.md L103-L103, disposition `verified`, status `normative`): "Only an active admin MAY commit an encrypted-media policy update."
  - `app-components/group-encrypted-media-v2.md#removal@L110-L110/1` (app-components/group-encrypted-media-v2.md L110-L110, disposition `verified`, status `normative`): "Only an active admin MAY commit removal of this component."

### P-MEDIA-MIGRATION-01 — Encrypted-media v1-to-v2 atomic migration commit

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_MEDIA_MIGRATION_01`.
- Formal statement: An authorized Commit MAY atomically add marmot.group.encrypted-media.v2, replace 0x8008 with 0x800b in resulting app_components, and remove the v1 component (group-encrypted-media-v2.md L121-L122/2).
- Expected falsification / finding: An authorized atomic v1-to-v2 migration Commit is rejected or an incomplete/unauthorized migration is permitted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/group-encrypted-media-v2.md#migration@L121-L122/2` (app-components/group-encrypted-media-v2.md L121-L122, disposition `verified`, status `normative`): "An authorized Commit MAY atomically add this component, replace `0x8008` with `0x800b` in resulting `app_components`, and remove the v1 component."

### P-MEDIA-REMOVAL-01 — Encrypted-media same-Commit removal and application-profile policy independence

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_MEDIA_REMOVAL_01`.
- Formal statement: The component MAY be removed in the same authorized Commit that removes it from resulting GroupContext app_components; it is invalid if the resulting state still lists it as required; application-profile policy is not authenticated group state and MUST NOT independently make otherwise-valid component removal invalid (group-encrypted-media-v2.md L112-L113/2, L113-L114/3).
- Expected falsification / finding: Removal is invalid after the resulting state stops requiring the component, or app-profile policy invalidates otherwise-valid removal.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/group-encrypted-media-v2.md#removal@L112-L113/2` (app-components/group-encrypted-media-v2.md L112-L113, disposition `verified`, status `normative`): "This component MAY be removed in the same authorized Commit that removes it from resulting GroupContext `app_components`; it is invalid if the resulting state still lists it as required."
  - `app-components/group-encrypted-media-v2.md#removal@L113-L114/3` (app-components/group-encrypted-media-v2.md L113-L114, disposition `verified`, status `normative`): "Application-profile policy is not authenticated group state and MUST NOT independently make otherwise-valid component removal invalid."

### P-MEDIA-VALIDATION-01 — Encrypted-media locator-kind policy and local-policy independence

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_MEDIA_VALIDATION_01`.
- Formal statement: allowed_locator_kinds is the list of locator kinds that media messages MAY use; destination reachability, trust and permission to contact an endpoint are local application policy and MUST NOT affect whether component bytes or their carrying Commit are valid (group-encrypted-media-v2.md L41/2, L94-L96/2).
- Expected falsification / finding: A media message uses a locator kind absent from allowed_locator_kinds or local endpoint contact policy invalidates otherwise-valid component bytes or Commit.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/group-encrypted-media-v2.md#state@L41-L41/2` (app-components/group-encrypted-media-v2.md L41-L41, disposition `verified`, status `normative`): "`allowed_locator_kinds` is the list of locator kinds that media messages MAY use."
  - `app-components/group-encrypted-media-v2.md#validation@L94-L96/2` (app-components/group-encrypted-media-v2.md L94-L96, disposition `verified`, status `normative`): "Destination reachability, trust, and permission to contact an endpoint are local application policy and MUST NOT affect whether the component bytes or their carrying Commit are valid."

## Models

- `protocol/group_component_policies.qnt` — properties: P-MEDIA-AUTH-01, P-MEDIA-MIGRATION-01, P-MEDIA-REMOVAL-01, P-MEDIA-VALIDATION-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
