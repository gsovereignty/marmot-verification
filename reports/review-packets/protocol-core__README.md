# Independent review packet — protocol-core/README.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 1; verified: 1.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `protocol-core/README.md#core-rule@L82-L83/1` | MUST NOT | They MUST NOT choose group state from transport arrival order, transport envelope timestamps, outer event ids, local receive order, or which transport source delivered a message first. (`protocol-core/README.md` L82-L83) | verified | P-FND-TRANSPORT-BRANCH-01 |  |

## Properties and cited sentences side by side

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

- `protocol/foundation_rules.qnt` — properties: P-FND-TRANSPORT-BRANCH-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
