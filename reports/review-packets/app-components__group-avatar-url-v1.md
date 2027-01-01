# Independent review packet — app-components/group-avatar-url-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 12; out-of-scope: 2, tested: 3, verified: 7.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/group-avatar-url-v1.md#authorization@L88-L88/1` | MAY | Only an active admin MAY send a standalone avatar update proposal. (`app-components/group-avatar-url-v1.md` L88-L88) | verified | P-AVATAR-AUTH-01 |  |
| `app-components/group-avatar-url-v1.md#authorization@L90-L90/2` | MAY | Only an active admin MAY commit an avatar update. (`app-components/group-avatar-url-v1.md` L90-L90) | verified | P-AVATAR-AUTH-01 |  |
| `app-components/group-avatar-url-v1.md#coexistence-and-precedence@L82-L82/1` | MAY | A group MAY carry both this component and `marmot.group.blossom.image.v1` at the same time. (`app-components/group-avatar-url-v1.md` L82-L82) | verified | P-AVATAR-VALIDATION-01 |  |
| `app-components/group-avatar-url-v1.md#coexistence-and-precedence@L82-L83/2` | SHOULD | When both are present, the URL avatar wins: a renderer SHOULD show the `marmot.group.avatar-url.v1` avatar and ignore the Blossom image. (`app-components/group-avatar-url-v1.md` L82-L83) | out-of-scope (Renderer avatar-precedence rule.) |  |  |
| `app-components/group-avatar-url-v1.md#removal@L97-L97/1` | MAY | Only an active admin MAY commit removal of this component. (`app-components/group-avatar-url-v1.md` L97-L97) | verified | P-AVATAR-AUTH-01 |  |
| `app-components/group-avatar-url-v1.md#validation@L49-L49/6` | DECLARATIVE | Mixed partial states are invalid. (`app-components/group-avatar-url-v1.md` L49-L49) | verified | P-AVATAR-VALIDATION-01 |  |
| `app-components/group-avatar-url-v1.md#validation@L54-L54/1` | MUST | - the scheme is `https` (clients MUST reject `http` and all other schemes) (`app-components/group-avatar-url-v1.md` L54-L54) | tested |  | obligation-app-components_group-avatar-url-v1_md-validation-L54-L54_1-1, obligation-app-components_group-avatar-url-v1_md-validation-L54-L54_1-2 |
| `app-components/group-avatar-url-v1.md#validation@L57-L58/2` | MUST NOT | Whether a client contacts or renders the parsed destination is local application policy and MUST NOT affect component or commit validity. (`app-components/group-avatar-url-v1.md` L57-L58) | verified | P-AVATAR-VALIDATION-01 |  |
| `app-components/group-avatar-url-v1.md#validation@L68-L68/7` | DECLARATIVE | A URL with a fragment or userinfo is invalid regardless, per the rules above. (`app-components/group-avatar-url-v1.md` L68-L68) | tested |  | obligation-app-components_group-avatar-url-v1_md-validation-L68-L68_7-1, obligation-app-components_group-avatar-url-v1_md-validation-L68-L68_7-2, obligation-app-components_group-avatar-url-v1_md-validation-L68-L68_7-3 |
| `app-components/group-avatar-url-v1.md#validation@L71-L72/3` | MUST | A decoder re-runs validation and the WHATWG parse-and-serialize on the decoded `url` and MUST reject state whose stored URL bytes differ from the serializer's output. (`app-components/group-avatar-url-v1.md` L71-L72) | tested |  | obligation-app-components_group-avatar-url-v1_md-validation-L71-L72_3-1, obligation-app-components_group-avatar-url-v1_md-validation-L71-L72_3-2 |
| `app-components/group-avatar-url-v1.md#validation@L77-L78/4` | MUST NOT | A hint the renderer cannot interpret is treated as absent and MUST NOT invalidate otherwise-valid group state. (`app-components/group-avatar-url-v1.md` L77-L78) | verified | P-AVATAR-VALIDATION-01 |  |
| `app-components/group-avatar-url-v1.md#validation@L78-L78/5` | SHOULD | A producer SHOULD only emit hints it can populate. (`app-components/group-avatar-url-v1.md` L78-L78) | out-of-scope (Producer hint-population guidance.) |  |  |

## Properties and cited sentences side by side

### P-AVATAR-AUTH-01 — Avatar update proposal, commit and removal authorization

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_AVATAR_AUTH_01`.
- Formal statement: Only an active admin MAY send a standalone avatar update proposal; only an active admin MAY commit an avatar update; only an active admin MAY commit removal of this component (group-avatar-url-v1.md L88/1, L90/2, L97/1).
- Expected falsification / finding: A non-admin proposal, update commit or removal commit for the avatar component is authorized.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/group-avatar-url-v1.md#authorization@L88-L88/1` (app-components/group-avatar-url-v1.md L88-L88, disposition `verified`, status `normative`): "Only an active admin MAY send a standalone avatar update proposal."
  - `app-components/group-avatar-url-v1.md#authorization@L90-L90/2` (app-components/group-avatar-url-v1.md L90-L90, disposition `verified`, status `normative`): "Only an active admin MAY commit an avatar update."
  - `app-components/group-avatar-url-v1.md#removal@L97-L97/1` (app-components/group-avatar-url-v1.md L97-L97, disposition `verified`, status `normative`): "Only an active admin MAY commit removal of this component."

### P-AVATAR-VALIDATION-01 — Avatar validation, hint tolerance, local-policy independence and coexistence

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_AVATAR_VALIDATION_01`.
- Formal statement: Mixed partial avatar states (empty url with non-empty dim or thumbhash) are invalid; contact/render authorization is local application policy and MUST NOT affect component or commit validity; an uninterpretable dim or thumbhash hint is treated as absent and MUST NOT invalidate otherwise-valid group state; a group MAY carry both avatar-url and blossom-image components at the same time (group-avatar-url-v1.md L49/6, L57-L58/2, L77-L78/4, L82/1).
- Expected falsification / finding: A mixed partial avatar state is accepted as valid or a local render/contact policy or uninterpretable hint invalidates otherwise-valid group state.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/group-avatar-url-v1.md#coexistence-and-precedence@L82-L82/1` (app-components/group-avatar-url-v1.md L82-L82, disposition `verified`, status `normative`): "A group MAY carry both this component and `marmot.group.blossom.image.v1` at the same time."
  - `app-components/group-avatar-url-v1.md#validation@L49-L49/6` (app-components/group-avatar-url-v1.md L49-L49, disposition `verified`, status `normative`): "Mixed partial states are invalid."
  - `app-components/group-avatar-url-v1.md#validation@L57-L58/2` (app-components/group-avatar-url-v1.md L57-L58, disposition `verified`, status `normative`): "Whether a client contacts or renders the parsed destination is local application policy and MUST NOT affect component or commit validity."
  - `app-components/group-avatar-url-v1.md#validation@L77-L78/4` (app-components/group-avatar-url-v1.md L77-L78, disposition `verified`, status `normative`): "A hint the renderer cannot interpret is treated as absent and MUST NOT invalidate otherwise-valid group state."

## Models

- `protocol/group_component_policies.qnt` — properties: P-AVATAR-AUTH-01, P-AVATAR-VALIDATION-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
