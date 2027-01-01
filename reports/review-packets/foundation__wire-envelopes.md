# Independent review packet — foundation/wire-envelopes.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 8; out-of-scope: 3, verified: 5.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `foundation/wire-envelopes.md#message-ids@L55-L55/1` | MUST | It MUST be defined over the MLS security bytes, never over transport evidence. (`foundation/wire-envelopes.md` L55-L55) | verified | P-FND-MESSAGE-ID-01 |  |
| `foundation/wire-envelopes.md#mls-bytes@L27-L28/1` | MUST NOT | Transport arrival order, transport timestamps, outer transport ids, fetch order, subscription order, and local receive order MUST NOT choose the canonical branch. (`foundation/wire-envelopes.md` L27-L28) | verified | P-FND-TRANSPORT-BRANCH-01 |  |
| `foundation/wire-envelopes.md#redundant-delivery@L43-L44/1` | MUST | A transport binding used for required Marmot group delivery MUST support redundant publication so group traffic does not depend on one server, relay, or endpoint. (`foundation/wire-envelopes.md` L43-L44) | verified | P-FND-REDUNDANT-DELIVERY-01 |  |
| `foundation/wire-envelopes.md#redundant-delivery@L47-L48/2` | MAY | One successful target MAY satisfy the protocol-core publish-before-apply lifecycle when the binding says so, but that success MUST NOT silently cancel any additional first-attempt fanout the binding requires. (`foundation/wire-envelopes.md` L47-L48) | verified | P-FND-REDUNDANT-DELIVERY-01 |  |
| `foundation/wire-envelopes.md#redundant-delivery@L47-L48/2.2` | MUST NOT | One successful target MAY satisfy the protocol-core publish-before-apply lifecycle when the binding says so, but that success MUST NOT silently cancel any additional first-attempt fanout the binding requires. (`foundation/wire-envelopes.md` L47-L48) | verified | P-FND-REDUNDANT-DELIVERY-01 |  |
| `foundation/wire-envelopes.md#redundant-delivery@L48-L50/3` | MAY | An optional acceleration transport that does not carry required MLS group delivery, such as a transient preview data plane, MAY state that this redundancy requirement does not apply to it. (`foundation/wire-envelopes.md` L48-L50) | out-of-scope (Optional acceleration-transport exemption from redundancy requirement.) |  |  |
| `foundation/wire-envelopes.md#transport-envelopes@L38-L38/1` | MAY | Transport docs MAY define routing ids, relay lists, publish targets, fetch rules, and transport-specific validation. (`foundation/wire-envelopes.md` L38-L38) | out-of-scope (Document-ownership permission for transport docs to define routing mechanics.) |  |  |
| `foundation/wire-envelopes.md#transport-envelopes@L39-L39/2` | MUST NOT | They MUST NOT redefine Marmot account identity or inner app payload shape. (`foundation/wire-envelopes.md` L39-L39) | out-of-scope (Document-ownership rule that transport docs must not redefine identity/payload shape.) |  |  |

## Properties and cited sentences side by side

### P-FND-MESSAGE-ID-01 — Message id is defined over MLS security bytes and identical across transport copies

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/foundation_rules.qnt`; property module: `properties/foundation_rules_properties.qnt`; predicate: `P_FND_MESSAGE_ID_01`.
- Formal statement: A Marmot message id is defined over the recovered MLS security bytes, never over transport evidence, so two transport copies of the same MLS message yield the same id (foundation/wire-envelopes.md L54-55).
- Expected falsification / finding: A message id depends on transport envelope, outer event, transport source or inner payload id rather than the MLS security bytes.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic message-id templates with an abstract deterministic hash over MLS bytes; SHA-256 itself is abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/wire-envelopes.md#message-ids@L55-L55/1` (foundation/wire-envelopes.md L55-L55, disposition `verified`, status `normative`): "It MUST be defined over the MLS security bytes, never over transport evidence."

### P-FND-REDUNDANT-DELIVERY-01 — Required group delivery binds redundant publication and one-target success never cancels required first-attempt fanout

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/foundation_rules.qnt`; property module: `properties/foundation_rules_properties.qnt`; predicate: `P_FND_REDUNDANT_DELIVERY_01`.
- Formal statement: A transport binding used for required Marmot group delivery supports redundant publication over independently selectable targets, except an optional acceleration transport that does not carry required MLS group delivery may state the exemption; one successful target may satisfy publish-before-apply when the binding says so, but that success must not silently cancel any additional first-attempt fanout the binding requires (README.md L24-25; principles.md L18; foundation/wire-envelopes.md L43-48).
- Expected falsification / finding: A required group-delivery binding lacks redundant publication or a successful target cancels required additional first-attempt fanout.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic binding and fanout templates; network target authentication and retirement are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `README.md#what-is-marmot@L24-L25/1` (README.md L24-L25, disposition `verified`, status `normative`): "Marmot transports MUST support redundant delivery so a group does not depend on one server, relay, or endpoint."
  - `foundation/wire-envelopes.md#redundant-delivery@L43-L44/1` (foundation/wire-envelopes.md L43-L44, disposition `verified`, status `normative`): "A transport binding used for required Marmot group delivery MUST support redundant publication so group traffic does not depend on one server, relay, or endpoint."
  - `foundation/wire-envelopes.md#redundant-delivery@L47-L48/2` (foundation/wire-envelopes.md L47-L48, disposition `verified`, status `normative`): "One successful target MAY satisfy the protocol-core publish-before-apply lifecycle when the binding says so, but that success MUST NOT silently cancel any additional first-attempt fanout the binding requires."
  - `foundation/wire-envelopes.md#redundant-delivery@L47-L48/2.2` (foundation/wire-envelopes.md L47-L48, disposition `verified`, status `normative`): "One successful target MAY satisfy the protocol-core publish-before-apply lifecycle when the binding says so, but that success MUST NOT silently cancel any additional first-attempt fanout the binding requires."
  - `principles.md#write-the-stable-marmot-invariants-once@L18-L18/1` (principles.md L18-L18, disposition `verified`, status `normative`): "- Marmot transports MUST support redundant delivery so a group does not depend on one server, relay, or endpoint."

### P-FND-TRANSPORT-BRANCH-01 — Transport arrival, timestamps, outer ids, fetch/subscription and local receive order never choose the canonical branch

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/foundation_rules.qnt`; property module: `properties/foundation_rules_properties.qnt`; predicate: `P_FND_TRANSPORT_BRANCH_01`.
- Formal statement: Transport arrival order, transport timestamps, outer transport ids, fetch order, subscription order, local receive order, and which transport source delivered first must not choose the canonical branch (foundation/wire-envelopes.md L27-28; principles.md L129-130; protocol-core/README.md L82-83).
- Expected falsification / finding: A transport-evidence preference selects a canonical branch that differs from the policy-selected canonical branch.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic branch-preference templates; real transport envelopes and timing are abstracted into integer preferences."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/wire-envelopes.md#mls-bytes@L27-L28/1` (foundation/wire-envelopes.md L27-L28, disposition `verified`, status `normative`): "Transport arrival order, transport timestamps, outer transport ids, fetch order, subscription order, and local receive order MUST NOT choose the canonical branch."
  - `principles.md#do-not-let-transport-behavior-choose-group-state@L129-L130/1` (principles.md L129-L130, disposition `verified`, status `normative`): "Transport arrival order, transport timestamps, event ids, subscription order, fetch order, and local receive order MUST NOT choose the canonical group branch."
  - `protocol-core/README.md#core-rule@L82-L83/1` (protocol-core/README.md L82-L83, disposition `verified`, status `normative`): "They MUST NOT choose group state from transport arrival order, transport envelope timestamps, outer event ids, local receive order, or which transport source delivered a message first."

## Models

- `protocol/foundation_rules.qnt` — properties: P-FND-MESSAGE-ID-01, P-FND-REDUNDANT-DELIVERY-01, P-FND-TRANSPORT-BRANCH-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
