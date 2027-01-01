# Independent review packet — principles.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 31; out-of-scope: 29, verified: 2.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `principles.md#define-protocol-bytes-exactly@L63-L63/1` | MUST | The owning document MUST say: (`principles.md` L63-L63) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#define-protocol-bytes-exactly@L72-L72/2` | MUST | If two human-readable values can look equivalent, the owning document MUST say whether they are the same protocol value. (`principles.md` L72-L72) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#delegate-to-rules-that-exist@L46-L46/1` | MAY | A document MAY delegate a rule to the surface that owns it. (`principles.md` L46-L46) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#delegate-to-rules-that-exist@L49-L51/2` | MUST | A delegation to a class of documents — for example "the active transport binding" — is a requirement on every document in that class: each transport binding MUST either define the delegated behavior or state explicitly that it does not provide it. (`principles.md` L49-L51) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#delegate-to-rules-that-exist@L53-L53/3` | MUST NOT | Two documents MUST NOT delegate the same rule to each other. (`principles.md` L53-L53) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#describe-state-changes-completely@L109-L110/1` | MUST | When a document defines a state change, it MUST include enough information for another implementation to apply or reject the change the same way. (`principles.md` L109-L110) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#do-not-let-transport-behavior-choose-group-state@L129-L130/1` | MUST NOT | Transport arrival order, transport timestamps, event ids, subscription order, fetch order, and local receive order MUST NOT choose the canonical group branch. (`principles.md` L129-L130) | verified | P-FND-TRANSPORT-BRANCH-01 |  |
| `principles.md#do-not-let-transport-behavior-choose-group-state@L133-L133/2` | SHOULD NOT | It SHOULD NOT define which commit branch wins. (`principles.md` L133-L133) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-feature-state-small-and-owned@L137-L138/1` | SHOULD | Feature state SHOULD live in small versioned app components unless the feature changes a shared foundation or protocol-core surface. (`principles.md` L137-L138) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-feature-state-small-and-owned@L140-L141/2` | MUST | Each component document MUST satisfy the authoritative checklist in [app-components/README.md](./app-components/README.md) ("Common Rules"). (`principles.md` L140-L141) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-feature-state-small-and-owned@L144-L144/3` | SHOULD NOT | Large objects SHOULD NOT be stored directly in GroupContext component data. (`principles.md` L144-L144) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-implementation-details-out-of-protocol-documents@L79-L80/1` | SHOULD NOT | They SHOULD NOT describe Rust crate names, database tables, queue shapes, retry workers, local API names, test harness helpers, or logging implementations. (`principles.md` L79-L80) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-implementation-details-out-of-protocol-documents@L82-L82/2` | MUST | It is fine for a protocol doc to say that a client MUST retain enough material to reproduce a decision. (`principles.md` L82-L82) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-implementation-details-out-of-protocol-documents@L82-L83/3` | SHOULD NOT | It SHOULD NOT say which table stores that material. (`principles.md` L82-L83) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-implementation-details-out-of-protocol-documents@L86-L87/4` | SHOULD | Protocol text SHOULD name the facts and outcomes that MUST remain reproducible, the safe retry boundary, and which multi-part changes MUST NOT be exposed partially. (`principles.md` L86-L87) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-implementation-details-out-of-protocol-documents@L86-L87/4.2` | MUST | Protocol text SHOULD name the facts and outcomes that MUST remain reproducible, the safe retry boundary, and which multi-part changes MUST NOT be exposed partially. (`principles.md` L86-L87) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-implementation-details-out-of-protocol-documents@L86-L87/4.3` | MUST NOT | Protocol text SHOULD name the facts and outcomes that MUST remain reproducible, the safe retry boundary, and which multi-part changes MUST NOT be exposed partially. (`principles.md` L86-L87) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-implementation-details-out-of-protocol-documents@L87-L88/5` | SHOULD | It SHOULD use capability language such as "retain or be able to reconstruct" and leave physical persistence, transaction, and snapshot strategies implementation-defined. (`principles.md` L87-L88) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-prose-plain@L176-L176/1` | MUST | Use `MUST`, `SHOULD`, and `MAY` only when the sentence is meant to become normative. (`principles.md` L176-L176) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-prose-plain@L176-L176/1.2` | SHOULD | Use `MUST`, `SHOULD`, and `MAY` only when the sentence is meant to become normative. (`principles.md` L176-L176) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#keep-prose-plain@L176-L176/1.3` | MAY | Use `MUST`, `SHOULD`, and `MAY` only when the sentence is meant to become normative. (`principles.md` L176-L176) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#make-errors-part-of-interop-when-they-affect-behavior@L149-L149/1` | SHOULD | When different clients need to react the same way to a failure, the owning document SHOULD name the result. (`principles.md` L149-L149) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#make-errors-part-of-interop-when-they-affect-behavior@L154-L155/2` | SHOULD | Interop-visible outcomes SHOULD be stable enough for conformance tests and for another implementation to understand what happened. (`principles.md` L154-L155) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#organize-the-spec-by-surfaces-not-by-mip-history@L29-L29/1` | SHOULD NOT | They SHOULD NOT be the only way to understand the protocol. (`principles.md` L29-L29) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#organize-the-spec-by-surfaces-not-by-mip-history@L31-L31/2` | SHOULD | A clean implementation SHOULD be able to find each rule by the surface it is implementing: (`principles.md` L31-L31) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#write-for-implementation-and-tests@L165-L165/1` | SHOULD | - what valid case SHOULD pass? (`principles.md` L165-L165) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#write-for-implementation-and-tests@L166-L166/2` | SHOULD | - what malformed case SHOULD fail? (`principles.md` L166-L166) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#write-for-implementation-and-tests@L167-L167/3` | SHOULD | - what authorization case SHOULD fail? (`principles.md` L167-L167) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#write-the-stable-marmot-invariants-once@L18-L18/1` | MUST | - Marmot transports MUST support redundant delivery so a group does not depend on one server, relay, or endpoint. (`principles.md` L18-L18) | verified | P-FND-REDUNDANT-DELIVERY-01 |  |
| `principles.md#write-the-stable-marmot-invariants-once@L19-L19/2` | SHOULD | - Marmot SHOULD avoid new metadata leaks unless the feature cannot work without them. (`principles.md` L19-L19) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |
| `principles.md#write-the-stable-marmot-invariants-once@L24-L25/3` | SHOULD NOT | It SHOULD NOT be hidden inside a feature or transport document. (`principles.md` L24-L25) | out-of-scope (Specification authoring principle; not a protocol behaviour.) |  |  |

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

- `protocol/foundation_rules.qnt` — properties: P-FND-REDUNDANT-DELIVERY-01, P-FND-TRANSPORT-BRANCH-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
