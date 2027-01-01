# Independent review packet — app-components/group-profile-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 6; out-of-scope: 2, tested: 1, verified: 3.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/group-profile-v1.md#authorization@L47-L47/1` | MAY | Only an active admin MAY send a standalone profile update proposal. (`app-components/group-profile-v1.md` L47-L47) | verified | P-PROFILE-AUTH-01 |  |
| `app-components/group-profile-v1.md#authorization@L49-L49/2` | MAY | Only an active admin MAY commit a profile update. (`app-components/group-profile-v1.md` L49-L49) | verified | P-PROFILE-AUTH-01 |  |
| `app-components/group-profile-v1.md#removal@L56-L56/1` | MAY | Only an active admin MAY commit removal of this component. (`app-components/group-profile-v1.md` L56-L56) | verified | P-PROFILE-AUTH-01 |  |
| `app-components/group-profile-v1.md#removal@L60-L60/2` | MAY | Applications MAY render the same local fallback for both. (`app-components/group-profile-v1.md` L60-L60) | out-of-scope (Permissive local fallback display rendering.) |  |  |
| `app-components/group-profile-v1.md#state@L23-L24/1` | MUST NOT | Clients MUST NOT normalize Unicode before hashing, signing, comparing, or storing the component state. (`app-components/group-profile-v1.md` L23-L24) | tested |  | obligation-app-components_group-profile-v1_md-state-L23-L24_1-1, obligation-app-components_group-profile-v1_md-state-L23-L24_1-2, obligation-app-components_group-profile-v1_md-state-L23-L24_1-3 |
| `app-components/group-profile-v1.md#validation@L42-L43/1` | MAY | Applications MAY render a local fallback display name when `name` is empty. (`app-components/group-profile-v1.md` L42-L43) | out-of-scope (Permissive local fallback display name.) |  |  |

## Properties and cited sentences side by side

### P-PROFILE-AUTH-01 — Group profile update proposal, commit and removal authorization

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_PROFILE_AUTH_01`.
- Formal statement: Only an active admin MAY send a standalone profile update proposal; only an active admin MAY commit a profile update; only an active admin MAY commit removal of this component (group-profile-v1.md L47/1, L49/2, L56/1).
- Expected falsification / finding: A non-admin proposal, update commit or removal commit for the group profile component is authorized.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/group-profile-v1.md#authorization@L47-L47/1` (app-components/group-profile-v1.md L47-L47, disposition `verified`, status `normative`): "Only an active admin MAY send a standalone profile update proposal."
  - `app-components/group-profile-v1.md#authorization@L49-L49/2` (app-components/group-profile-v1.md L49-L49, disposition `verified`, status `normative`): "Only an active admin MAY commit a profile update."
  - `app-components/group-profile-v1.md#removal@L56-L56/1` (app-components/group-profile-v1.md L56-L56, disposition `verified`, status `normative`): "Only an active admin MAY commit removal of this component."

## Models

- `protocol/group_component_policies.qnt` — properties: P-PROFILE-AUTH-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
