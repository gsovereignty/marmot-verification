# Independent review packet — app-components/group-blossom-image-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 14; out-of-scope: 2, tested: 1, verified: 11.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/group-blossom-image-v1.md#authorization@L123-L123/1` | MAY | Only an active admin MAY send a standalone image update proposal. (`app-components/group-blossom-image-v1.md` L123-L123) | verified | P-BLOSSOM-AUTH-01 |  |
| `app-components/group-blossom-image-v1.md#authorization@L125-L125/2` | MAY | Only an active admin MAY commit an image update. (`app-components/group-blossom-image-v1.md` L125-L125) | verified | P-BLOSSOM-AUTH-01 |  |
| `app-components/group-blossom-image-v1.md#image-bytes@L73-L74/1` | MUST | A producer MUST generate a fresh random `image_key` and `image_nonce` for every new image and MUST NOT reuse a key-nonce pair. (`app-components/group-blossom-image-v1.md` L73-L74) | verified | P-BLOSSOM-MATERIAL-01 |  |
| `app-components/group-blossom-image-v1.md#image-bytes@L73-L74/1.2` | MUST NOT | A producer MUST generate a fresh random `image_key` and `image_nonce` for every new image and MUST NOT reuse a key-nonce pair. (`app-components/group-blossom-image-v1.md` L73-L74) | verified | P-BLOSSOM-MATERIAL-01 |  |
| `app-components/group-blossom-image-v1.md#image-bytes@L77-L78/2` | MUST | A fetching client MUST verify that the fetched bytes hash to `image_hash` before decrypting. (`app-components/group-blossom-image-v1.md` L77-L78) | verified | P-BLOSSOM-MATERIAL-01 |  |
| `app-components/group-blossom-image-v1.md#image-bytes@L86-L87/3` | MUST | A producer MUST generate a fresh keypair for every new image and MUST NOT use an account identity key, so the blob store cannot link the blob to a Marmot account. (`app-components/group-blossom-image-v1.md` L86-L87) | verified | P-BLOSSOM-MATERIAL-01 |  |
| `app-components/group-blossom-image-v1.md#image-bytes@L86-L87/3.2` | MUST NOT | A producer MUST generate a fresh keypair for every new image and MUST NOT use an account identity key, so the blob store cannot link the blob to a Marmot account. (`app-components/group-blossom-image-v1.md` L86-L87) | verified | P-BLOSSOM-MATERIAL-01 |  |
| `app-components/group-blossom-image-v1.md#image-bytes@L97-L99/4` | MUST NOT | A fetch, hash-mismatch, or decryption failure is an application-level fetch failure: the image is unavailable, and the failure MUST NOT invalidate the component state or the commit that carried it. (`app-components/group-blossom-image-v1.md` L97-L99) | verified | P-BLOSSOM-MATERIAL-01 |  |
| `app-components/group-blossom-image-v1.md#registry@L17-L18/1` | SHOULD | A group that wants to reference a plain URL, an IPFS object, an application-owned CDN object, or another blob store SHOULD use a different component. (`app-components/group-blossom-image-v1.md` L17-L18) | out-of-scope (Design guidance for other image-reference models.) |  |  |
| `app-components/group-blossom-image-v1.md#registry@L19-L20/2` | MAY | A group MAY carry both components at once; when both are present, the URL avatar wins for rendering. (`app-components/group-blossom-image-v1.md` L19-L20) | out-of-scope (Renderer precedence rule when both image components are present.) |  |  |
| `app-components/group-blossom-image-v1.md#removal@L132-L132/1` | MAY | Only an active admin MAY commit removal of this component. (`app-components/group-blossom-image-v1.md` L132-L132) | verified | P-BLOSSOM-AUTH-01 |  |
| `app-components/group-blossom-image-v1.md#validation@L116-L117/1` | MUST | Its `media_type` MUST be non-empty valid UTF-8, at most 128 bytes, and byte-equal to the canonical media type produced by the algorithm referenced under "Image bytes." (`app-components/group-blossom-image-v1.md` L116-L117) | tested |  | obligation-app-components_group-blossom-image-v1_md-validation-L116-L117_1-1, obligation-app-components_group-blossom-image-v1_md-validation-L116-L117_1-2, obligation-app-components_group-blossom-image-v1_md-validation-L116-L117_1-3, obligation-app-components_group-blossom-image-v1_md-validation-L116-L117_1-4 |
| `app-components/group-blossom-image-v1.md#validation@L119-L119/2` | DECLARATIVE | Mixed partial states are invalid. (`app-components/group-blossom-image-v1.md` L119-L119) | verified | P-BLOSSOM-VALIDATION-01 |  |
| `app-components/group-blossom-image-v1.md#validation@L119-L119/3` | DECLARATIVE | For example, a state with `image_hash` set and `image_key` empty is invalid. (`app-components/group-blossom-image-v1.md` L119-L119) | verified | P-BLOSSOM-VALIDATION-01 |  |

## Properties and cited sentences side by side

### P-BLOSSOM-AUTH-01 — Blossom image update proposal, commit and removal authorization

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_BLOSSOM_AUTH_01`.
- Formal statement: Only an active admin MAY send a standalone image update proposal; only an active admin MAY commit an image update; only an active admin MAY commit removal of this component (group-blossom-image-v1.md L123/1, L125/2, L132/1).
- Expected falsification / finding: A non-admin proposal, update commit or removal commit for the Blossom image component is authorized.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/group-blossom-image-v1.md#authorization@L123-L123/1` (app-components/group-blossom-image-v1.md L123-L123, disposition `verified`, status `normative`): "Only an active admin MAY send a standalone image update proposal."
  - `app-components/group-blossom-image-v1.md#authorization@L125-L125/2` (app-components/group-blossom-image-v1.md L125-L125, disposition `verified`, status `normative`): "Only an active admin MAY commit an image update."
  - `app-components/group-blossom-image-v1.md#removal@L132-L132/1` (app-components/group-blossom-image-v1.md L132-L132, disposition `verified`, status `normative`): "Only an active admin MAY commit removal of this component."

### P-BLOSSOM-MATERIAL-01 — Blossom image key material, fetch verification and application-level failure isolation

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_BLOSSOM_MATERIAL_01`.
- Formal statement: A producer MUST generate a fresh random image_key and image_nonce for every new image and MUST NOT reuse a key-nonce pair; a fetching client MUST verify fetched bytes hash to image_hash before decrypting; a producer MUST generate a fresh keypair for every new image and MUST NOT use an account identity key; fetch, hash-mismatch or decryption failure is an application-level fetch failure that MUST NOT invalidate component state or the carrying Commit (group-blossom-image-v1.md L73-L74/1,/1.2, L77-L78/2, L86-L87/3,/3.2, L97-L99/4).
- Expected falsification / finding: A producer reuses key material or decrypts before hash verification, or an application-level media fetch failure invalidates component or commit state.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/group-blossom-image-v1.md#image-bytes@L73-L74/1` (app-components/group-blossom-image-v1.md L73-L74, disposition `verified`, status `normative`): "A producer MUST generate a fresh random `image_key` and `image_nonce` for every new image and MUST NOT reuse a key-nonce pair."
  - `app-components/group-blossom-image-v1.md#image-bytes@L73-L74/1.2` (app-components/group-blossom-image-v1.md L73-L74, disposition `verified`, status `normative`): "A producer MUST generate a fresh random `image_key` and `image_nonce` for every new image and MUST NOT reuse a key-nonce pair."
  - `app-components/group-blossom-image-v1.md#image-bytes@L77-L78/2` (app-components/group-blossom-image-v1.md L77-L78, disposition `verified`, status `normative`): "A fetching client MUST verify that the fetched bytes hash to `image_hash` before decrypting."
  - `app-components/group-blossom-image-v1.md#image-bytes@L86-L87/3` (app-components/group-blossom-image-v1.md L86-L87, disposition `verified`, status `normative`): "A producer MUST generate a fresh keypair for every new image and MUST NOT use an account identity key, so the blob store cannot link the blob to a Marmot account."
  - `app-components/group-blossom-image-v1.md#image-bytes@L86-L87/3.2` (app-components/group-blossom-image-v1.md L86-L87, disposition `verified`, status `normative`): "A producer MUST generate a fresh keypair for every new image and MUST NOT use an account identity key, so the blob store cannot link the blob to a Marmot account."
  - `app-components/group-blossom-image-v1.md#image-bytes@L97-L99/4` (app-components/group-blossom-image-v1.md L97-L99, disposition `verified`, status `normative`): "A fetch, hash-mismatch, or decryption failure is an application-level fetch failure: the image is unavailable, and the failure MUST NOT invalidate the component state or the commit that carried it."

### P-BLOSSOM-VALIDATION-01 — Blossom image mixed partial state invalidity

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_BLOSSOM_VALIDATION_01`.
- Formal statement: Mixed partial Blossom image states are invalid; a state with image_hash set and image_key empty is invalid (group-blossom-image-v1.md L119/2,/3).
- Expected falsification / finding: A mixed partial Blossom image state, including image_hash present with image_key empty, is accepted as valid.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/group-blossom-image-v1.md#validation@L119-L119/2` (app-components/group-blossom-image-v1.md L119-L119, disposition `verified`, status `normative`): "Mixed partial states are invalid."
  - `app-components/group-blossom-image-v1.md#validation@L119-L119/3` (app-components/group-blossom-image-v1.md L119-L119, disposition `verified`, status `normative`): "For example, a state with `image_hash` set and `image_key` empty is invalid."

## Models

- `protocol/group_component_policies.qnt` — properties: P-BLOSSOM-AUTH-01, P-BLOSSOM-MATERIAL-01, P-BLOSSOM-VALIDATION-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
