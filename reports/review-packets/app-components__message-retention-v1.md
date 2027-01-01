# Independent review packet — app-components/message-retention-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 7; out-of-scope: 1, tested: 1, verified: 5.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/message-retention-v1.md#authorization@L68-L68/1` | MAY | Only an active admin MAY send a standalone message-retention update proposal. (`app-components/message-retention-v1.md` L68-L68) | verified | P-RETENTION-AUTH-01 |  |
| `app-components/message-retention-v1.md#authorization@L70-L70/2` | MAY | Only an active admin MAY commit a message-retention update. (`app-components/message-retention-v1.md` L70-L70) | verified | P-RETENTION-AUTH-01 |  |
| `app-components/message-retention-v1.md#removal@L77-L77/1` | MAY | Only an active admin MAY commit removal of this component. (`app-components/message-retention-v1.md` L77-L77) | verified | P-RETENTION-AUTH-01 |  |
| `app-components/message-retention-v1.md#state@L43-L44/1` | MUST NOT | An implementation MUST NOT wrap, saturate, or compute through an inexact JSON number. (`app-components/message-retention-v1.md` L43-L44) | tested |  | obligation-app-components_message-retention-v1_md-state-L43-L44_1-1, obligation-app-components_message-retention-v1_md-state-L43-L44_1-2, obligation-app-components_message-retention-v1_md-state-L43-L44_1-3, obligation-app-components_message-retention-v1_md-state-L43-L44_1-4 |
| `app-components/message-retention-v1.md#validation@L59-L60/1` | MAY | An application MAY refuse to enable a duration its UI considers unreasonable, but that local cap is not signed group state and MUST NOT invalidate otherwise-valid retention state received from the group. (`app-components/message-retention-v1.md` L59-L60) | out-of-scope (Permissive local UI cap on retention duration; MUST NOT invalidate state checked by the companion obligation.) |  |  |
| `app-components/message-retention-v1.md#validation@L59-L60/1.2` | MUST NOT | An application MAY refuse to enable a duration its UI considers unreasonable, but that local cap is not signed group state and MUST NOT invalidate otherwise-valid retention state received from the group. (`app-components/message-retention-v1.md` L59-L60) | verified | P-RETENTION-VALIDATION-01 |  |
| `app-components/message-retention-v1.md#validation@L62-L64/2` | MUST NOT | It MUST NOT force deletion of MLS state, retained anchors, pending message records, publish obligations, or other protocol data before the protocol retention rules allow that data to be discarded. (`app-components/message-retention-v1.md` L62-L64) | verified | P-RETENTION-VALIDATION-01 |  |

## Properties and cited sentences side by side

### P-RETENTION-AUTH-01 — Message-retention update proposal, commit and removal authorization

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_RETENTION_AUTH_01`.
- Formal statement: Only an active admin MAY send a standalone message-retention update proposal; only an active admin MAY commit a message-retention update; only an active admin MAY commit removal of this component (message-retention-v1.md L68/1, L70/2, L77/1).
- Expected falsification / finding: A non-admin proposal, update commit or removal commit for the message-retention component is authorized.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/message-retention-v1.md#authorization@L68-L68/1` (app-components/message-retention-v1.md L68-L68, disposition `verified`, status `normative`): "Only an active admin MAY send a standalone message-retention update proposal."
  - `app-components/message-retention-v1.md#authorization@L70-L70/2` (app-components/message-retention-v1.md L70-L70, disposition `verified`, status `normative`): "Only an active admin MAY commit a message-retention update."
  - `app-components/message-retention-v1.md#removal@L77-L77/1` (app-components/message-retention-v1.md L77-L77, disposition `verified`, status `normative`): "Only an active admin MAY commit removal of this component."

### P-RETENTION-VALIDATION-01 — Message-retention local-cap independence and no premature protocol-data deletion

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_component_policies.qnt`; property module: `properties/group_component_policies_properties.qnt`; predicate: `P_RETENTION_VALIDATION_01`.
- Formal statement: A local application duration cap is not signed group state and MUST NOT invalidate otherwise-valid retention state received from the group; the component governs application plaintext retention and MUST NOT force deletion of MLS state, retained anchors, pending message records, publish obligations or other protocol data before protocol retention rules allow it (message-retention-v1.md L59-L60/1.2, L62-L64/2).
- Expected falsification / finding: A local UI duration cap invalidates received retention state or the component forces deletion before protocol retention rules allow it.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 12 recorded event branches; MLS encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/message-retention-v1.md#validation@L59-L60/1.2` (app-components/message-retention-v1.md L59-L60, disposition `verified`, status `normative`): "An application MAY refuse to enable a duration its UI considers unreasonable, but that local cap is not signed group state and MUST NOT invalidate otherwise-valid retention state received from the group."
  - `app-components/message-retention-v1.md#validation@L62-L64/2` (app-components/message-retention-v1.md L62-L64, disposition `verified`, status `normative`): "It MUST NOT force deletion of MLS state, retained anchors, pending message records, publish obligations, or other protocol data before the protocol retention rules allow that data to be discarded."

## Models

- `protocol/group_component_policies.qnt` — properties: P-RETENTION-AUTH-01, P-RETENTION-VALIDATION-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
