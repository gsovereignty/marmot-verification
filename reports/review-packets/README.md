# Independent review packet — README.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 7; out-of-scope: 6, verified: 1.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `README.md#what-is-marmot@L24-L25/1` | MUST | Marmot transports MUST support redundant delivery so a group does not depend on one server, relay, or endpoint. (`README.md` L24-L25) | verified | P-FND-REDUNDANT-DELIVERY-01 |  |
| `README.md#what-is-marmot@L27-L28/2` | SHOULD | Perfect metadata privacy is not possible in a decentralized messaging system, but Marmot SHOULD avoid new metadata leaks unless a feature cannot work without them. (`README.md` L27-L28) | out-of-scope (Metadata-privacy design principle statement.) |  |  |
| `README.md#working-rules@L71-L71/1` | MUST | - Use `MUST`, `SHOULD`, and `MAY` only when the sentence is meant to become normative. (`README.md` L71-L71) | out-of-scope (Specification working rule about normative keywords.) |  |  |
| `README.md#working-rules@L71-L71/1.2` | SHOULD | - Use `MUST`, `SHOULD`, and `MAY` only when the sentence is meant to become normative. (`README.md` L71-L71) | out-of-scope (Specification working rule about normative keywords.) |  |  |
| `README.md#working-rules@L71-L71/1.3` | MAY | - Use `MUST`, `SHOULD`, and `MAY` only when the sentence is meant to become normative. (`README.md` L71-L71) | out-of-scope (Specification working rule about normative keywords.) |  |  |
| `README.md#working-rules@L74-L74/2` | SHOULD | - A feature SHOULD usually point to one app component or add one component version. (`README.md` L74-L74) | out-of-scope (Feature-document authoring guidance.) |  |  |
| `README.md#working-rules@L75-L75/3` | SHOULD | - A feature SHOULD name every surface it changes. (`README.md` L75-L75) | out-of-scope (Feature-document authoring guidance.) |  |  |

## Properties and cited sentences side by side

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

## Models

- `protocol/foundation_rules.qnt` — properties: P-FND-REDUNDANT-DELIVERY-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
