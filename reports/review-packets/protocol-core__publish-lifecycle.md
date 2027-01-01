# Independent review packet — protocol-core/publish-lifecycle.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 9; out-of-scope: 3, verified: 6.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `protocol-core/publish-lifecycle.md#publish-obligation@L55-L56/1` | MUST | Each transport binding MUST define its acknowledgement signal. (`protocol-core/publish-lifecycle.md` L55-L56) | out-of-scope (Requirement on transport-binding documents to define an acknowledgement signal.) |  |  |
| `protocol-core/publish-lifecycle.md#publish-obligation@L56-L58/2` | MAY | A transport binding or client MAY apply a stricter success rule, but at least one acknowledged accept is the minimum, and a client MUST NOT treat anything weaker (such as a queued or sent-without-acknowledgement state) as success. (`protocol-core/publish-lifecycle.md` L56-L58) | verified | P-PUB-ACK-01 |  |
| `protocol-core/publish-lifecycle.md#publish-obligation@L56-L58/2.2` | MUST NOT | A transport binding or client MAY apply a stricter success rule, but at least one acknowledged accept is the minimum, and a client MUST NOT treat anything weaker (such as a queued or sent-without-acknowledgement state) as success. (`protocol-core/publish-lifecycle.md` L56-L58) | verified | P-PUB-ACK-01 |  |
| `protocol-core/publish-lifecycle.md#publish-obligation@L60-L60/3` | MAY | A transport MAY require attempts to additional targets after its acknowledgement rule has been satisfied. (`protocol-core/publish-lifecycle.md` L60-L60) | out-of-scope (Permissive transport policy to attempt additional targets after acknowledgement.) |  |  |
| `protocol-core/publish-lifecycle.md#publish-obligation@L60-L62/4` | MUST NOT | The acknowledgement that satisfies that rule releases publish-before-apply; outstanding transport fanout MUST NOT keep the group in `PendingPublish`, reopen that state after apply, undo the applied state, or require the Commit to be re-staged. (`protocol-core/publish-lifecycle.md` L60-L62) | verified | P-PUB-FANOUT-01 |  |
| `protocol-core/publish-lifecycle.md#publish-obligation@L63-L64/7` | DECLARATIVE | The active transport document defines which remaining targets require an attempt and whether later retries are required. (`protocol-core/publish-lifecycle.md` L63-L64) | out-of-scope (Delegation of transport-specific retry policy to the active transport document.) |  |  |
| `protocol-core/publish-lifecycle.md#publish-obligation@L68-L69/5` | MUST | The creator MUST treat that empty obligation as immediately satisfied and make epoch 0 canonical without publishing group-message bytes. (`protocol-core/publish-lifecycle.md` L68-L69) | verified | P-PUB-EMPTY-01 |  |
| `protocol-core/publish-lifecycle.md#publish-obligation@L76-L78/6` | MAY | Consumed KeyPackage material for founding invitees cannot be restored on Welcome delivery failure; if a Welcome cannot be delivered, the founding creator MAY re-invite the unreachable member using a new Add commit against the now-canonical group with a fresh KeyPackage. (`protocol-core/publish-lifecycle.md` L76-L78) | verified | P-PUB-REINVITE-01 |  |
| `protocol-core/publish-lifecycle.md#rule@L9-L10/1` | MUST NOT | A locally generated group-state change MUST NOT become local canonical state until the client has confirmed that its publish obligation succeeded. (`protocol-core/publish-lifecycle.md` L9-L10) | verified | P-PUB-BEFORE-APPLY-01 |  |

## Properties and cited sentences side by side

### P-PUB-ACK-01 — Publish success requires an acknowledged accept and honors stricter rules

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/publication.qnt`; property module: `properties/publication.qnt`; predicate: `P_PUB_ACK_01`.
- Formal statement: A publish obligation succeeds only with at least one acknowledged accept from an endpoint in scope; a transport binding or client may apply a stricter success rule, and queued or sent-without-acknowledgement evidence is never success (protocol-core/publish-lifecycle.md L56-L58).
- Expected falsification / finding: Queued or sent-only evidence, or an unsatisfied stricter rule, is treated as publish success.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for publish lifecycle, founding re-invite, commit authorization, standalone proposal and branch-race rules over 16 commit shapes and 8 event branches, alongside the legacy S1 publication pilot state; transport timing and MLS encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/publish-lifecycle.md#publish-obligation@L56-L58/2` (protocol-core/publish-lifecycle.md L56-L58, disposition `verified`, status `normative`): "A transport binding or client MAY apply a stricter success rule, but at least one acknowledged accept is the minimum, and a client MUST NOT treat anything weaker (such as a queued or sent-without-acknowledgement state) as success."
  - `protocol-core/publish-lifecycle.md#publish-obligation@L56-L58/2.2` (protocol-core/publish-lifecycle.md L56-L58, disposition `verified`, status `normative`): "A transport binding or client MAY apply a stricter success rule, but at least one acknowledged accept is the minimum, and a client MUST NOT treat anything weaker (such as a queued or sent-without-acknowledgement state) as success."

### P-PUB-BEFORE-APPLY-01 — Locally generated group-state changes do not become canonical before publish success

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/publication.qnt`; property module: `properties/publication.qnt`; predicate: `P_PUB_BEFORE_APPLY_01`.
- Formal statement: A locally generated group-state change, including a locally generated Commit, does not become local canonical state until its publish obligation succeeds or the obligation is the immediately satisfied empty creation obligation (protocol-core/publish-lifecycle.md L9-L10; protocol-core/group-messaging.md L68).
- Expected falsification / finding: A locally generated unconfirmed Commit changes canonical state.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for publish lifecycle, founding re-invite, commit authorization, standalone proposal and branch-race rules over 16 commit shapes and 8 event branches, alongside the legacy S1 publication pilot state; transport timing and MLS encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-messaging.md#publish-before-apply@L68-L68/1` (protocol-core/group-messaging.md L68-L68, disposition `verified`, status `normative`): "A locally generated Commit MUST NOT become the sender's canonical local state until its publish obligation succeeds."
  - `protocol-core/publish-lifecycle.md#rule@L9-L10/1` (protocol-core/publish-lifecycle.md L9-L10, disposition `verified`, status `normative`): "A locally generated group-state change MUST NOT become local canonical state until the client has confirmed that its publish obligation succeeded."

### P-PUB-EMPTY-01 — One-member epoch-0 creation satisfies its empty obligation immediately

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/publication.qnt`; property module: `properties/publication.qnt`; predicate: `P_PUB_EMPTY_01`.
- Formal statement: The one-member epoch-0 group creation has empty outbound bytes and recipient scope; the creator treats that empty obligation as immediately satisfied and makes epoch 0 canonical without publishing group-message bytes (protocol-core/publish-lifecycle.md L68-L69).
- Expected falsification / finding: One-member creation is not treated as satisfied or publishes group-message bytes before epoch 0 is canonical.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for publish lifecycle, founding re-invite, commit authorization, standalone proposal and branch-race rules over 16 commit shapes and 8 event branches, alongside the legacy S1 publication pilot state; transport timing and MLS encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/publish-lifecycle.md#publish-obligation@L68-L69/5` (protocol-core/publish-lifecycle.md L68-L69, disposition `verified`, status `normative`): "The creator MUST treat that empty obligation as immediately satisfied and make epoch 0 canonical without publishing group-message bytes."

### P-PUB-FANOUT-01 — Satisfying acknowledgement releases publish-before-apply despite outstanding fanout

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/publication.qnt`; property module: `properties/publication.qnt`; predicate: `P_PUB_FANOUT_01`.
- Formal statement: The acknowledgement satisfying the transport rule releases publish-before-apply; outstanding transport fanout does not keep the group in PendingPublish, reopen that state after apply, undo applied state, or require the Commit to be re-staged (protocol-core/publish-lifecycle.md L60-L62).
- Expected falsification / finding: Outstanding fanout keeps the group in PendingPublish after acknowledgement or reopens or undoes applied state.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for publish lifecycle, founding re-invite, commit authorization, standalone proposal and branch-race rules over 16 commit shapes and 8 event branches, alongside the legacy S1 publication pilot state; transport timing and MLS encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/publish-lifecycle.md#publish-obligation@L60-L62/4` (protocol-core/publish-lifecycle.md L60-L62, disposition `verified`, status `normative`): "The acknowledgement that satisfies that rule releases publish-before-apply; outstanding transport fanout MUST NOT keep the group in `PendingPublish`, reopen that state after apply, undo the applied state, or require the Commit to be re-staged."

### P-PUB-REINVITE-01 — Founding creator may re-invite with a fresh KeyPackage after Welcome failure

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/publication.qnt`; property module: `properties/publication.qnt`; predicate: `P_PUB_REINVITE_01`.
- Formal statement: Consumed KeyPackage material for founding invitees cannot be restored on Welcome delivery failure; if a Welcome cannot be delivered, the founding creator may re-invite the unreachable member using a new Add commit against the now-canonical group with a fresh KeyPackage (protocol-core/publish-lifecycle.md L76-L78).
- Expected falsification / finding: Consumed material is restored or re-invite is permitted without a fresh KeyPackage or against a non-canonical group.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for publish lifecycle, founding re-invite, commit authorization, standalone proposal and branch-race rules over 16 commit shapes and 8 event branches, alongside the legacy S1 publication pilot state; transport timing and MLS encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/publish-lifecycle.md#publish-obligation@L76-L78/6` (protocol-core/publish-lifecycle.md L76-L78, disposition `verified`, status `normative`): "Consumed KeyPackage material for founding invitees cannot be restored on Welcome delivery failure; if a Welcome cannot be delivered, the founding creator MAY re-invite the unreachable member using a new Add commit against the now-canonical group with a fresh KeyPackage."

## Models

- `protocol/publication.qnt` — properties: P-PUB-ACK-01, P-PUB-BEFORE-APPLY-01, P-PUB-EMPTY-01, P-PUB-FANOUT-01, P-PUB-REINVITE-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
