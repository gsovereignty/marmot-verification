# Independent review packet — foundation/errors.md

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
| `foundation/errors.md#dispositions@L46-L50/4` | DECLARATIVE | It is rejected before convergence — the `fail closed` path in [../protocol-core/inbound-processing.md](../protocol-core/inbound-processing.md) — and is described by `unknown_group`, `invalid_encoding`, `invalid_signature` when the failed signature check is branch-independent, or `unsupported_required_feature`. (`foundation/errors.md` L46-L50) | verified | P-INB-OUTCOME-01 |  |
| `foundation/errors.md#dispositions@L70-L72/1` | MUST NOT | A client MUST NOT label such an object `stale`, `invalid_encoding`, or a terminal `duplicate` merely because its current decryption context or local resource budget was insufficient. (`foundation/errors.md` L70-L72) | verified | P-INB-TRANSPORT-01 |  |
| `foundation/errors.md#dispositions@L78-L79/2` | MAY | It MAY change when missing state arrives or a later pass selects a different canonical branch; at every point the input still has only one current disposition. (`foundation/errors.md` L78-L79) | verified | P-INB-LIVE-01 |  |
| `foundation/errors.md#dispositions@L85-L86/3` | SHOULD | A `stale` or `deferred` input SHOULD carry a category, such as `duplicate` or `stale_epoch`. (`foundation/errors.md` L85-L86) | verified | P-INB-OUTCOME-01 |  |
| `foundation/errors.md#input-categories@L11-L11/1` | SHOULD | An input that does not produce application content SHOULD map to one of these categories: (`foundation/errors.md` L11-L11) | verified | P-INB-OUTCOME-01 |  |
| `foundation/errors.md#privacy@L134-L135/1` | MUST | Diagnostics for these outcomes MUST avoid account ids, group ids, message ids, relay URLs, pubkeys, payloads, ciphertext, plaintext, and key material unless a document defines a safe redaction rule. (`foundation/errors.md` L134-L135) | out-of-scope (Operational diagnostics redaction/privacy hygiene rule.) |  |  |
| `foundation/errors.md#results-and-rejections@L5-L5/1` | SHOULD | Marmot clients SHOULD be able to describe why an input did not produce application content. (`foundation/errors.md` L5-L5) | out-of-scope (Implementation/UX guideline to describe why input produced no content.) |  |  |
| `foundation/errors.md#results-and-rejections@L7-L7/2` | DECLARATIVE | It does not require local APIs to use these exact enum names. (`foundation/errors.md` L7-L7) | out-of-scope (Implementation API freedom; not a protocol rule.) |  |  |

## Properties and cited sentences side by side

### P-INB-LIVE-01 — Convergence dispositions may change only on allowed triggers and always have one current value

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_LIVE_01`.
- Formal statement: A convergence disposition is a live classification that may change when missing state arrives or a later pass selects a different canonical branch, but at every point the input has only one current disposition from accepted, deferred, stale, or invalidated (foundation/errors.md L78-L79).
- Expected falsification / finding: A disposition changes without missing state arriving or a later branch-selecting pass, or an input has more than one current disposition.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for inbound outcome/category classification, message identity and deduplication, malformed/unsupported fail-closed admission, transport-deferred retry and label handling, resource-refusal synchronization, superseded-commit invalidation and live disposition changes, alongside the legacy generative inbound classification model; MLS authentication, bytes, and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/errors.md#dispositions@L78-L79/2` (foundation/errors.md L78-L79, disposition `verified`, status `normative`): "It MAY change when missing state arrives or a later pass selects a different canonical branch; at every point the input still has only one current disposition."

### P-INB-OUTCOME-01 — Every inbound input yields one rejection category or convergence disposition and visible output only on state change

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_OUTCOME_01`.
- Formal statement: Each recovered inbound input produces exactly one protocol outcome: a pre-convergence rejection category with no convergence disposition for malformed, unknown-group, duplicate, own-echo, wrong-recipient, unsupported-required-feature, or branch-independent signature failures, or one of accepted/deferred/stale/invalidated; state notifications and delivered payload outputs are emitted only for accepted input whose canonical state or delivered payload changed, stale/deferred outcomes carry a category from the pinned vocabulary, and no input that fails closed produces application content (protocol-core/inbound-processing.md L13-L21; foundation/errors.md L11, L46-L50, L85-L86).
- Expected falsification / finding: An input yields both a rejection category and convergence disposition or neither, emits application output while rejected or non-accepted, or uses a category outside the pinned vocabulary.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for inbound outcome/category classification, message identity and deduplication, malformed/unsupported fail-closed admission, transport-deferred retry and label handling, resource-refusal synchronization, superseded-commit invalidation and live disposition changes, alongside the legacy generative inbound classification model; MLS authentication, bytes, and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/errors.md#dispositions@L46-L50/4` (foundation/errors.md L46-L50, disposition `verified`, status `normative`): "It is rejected before convergence — the `fail closed` path in [../protocol-core/inbound-processing.md](../protocol-core/inbound-processing.md) — and is described by `unknown_group`, `invalid_encoding`, `invalid_signature` when the failed signature check is branch-independent, or `unsupported_required_feature`."
  - `foundation/errors.md#dispositions@L85-L86/3` (foundation/errors.md L85-L86, disposition `verified`, status `normative`): "A `stale` or `deferred` input SHOULD carry a category, such as `duplicate` or `stale_epoch`."
  - `foundation/errors.md#input-categories@L11-L11/1` (foundation/errors.md L11-L11, disposition `verified`, status `normative`): "An input that does not produce application content SHOULD map to one of these categories:"
  - `protocol-core/inbound-processing.md#processing-shape@L13-L21/1` (protocol-core/inbound-processing.md L13-L21, disposition `verified`, status `normative`): "transport message -> peel or decode transport envelope -> retain protocol bytes -> classify welcome, commit, proposal, or MLS application message -> produce one protocol outcome: -> reject before convergence with a rejection category; or -> feed processable group-state input into convergence -> emit accepted, stale, deferred, or invalidated disposition -> emit application-visible output when canonical state or delivered payloads change"

### P-INB-TRANSPORT-01 — Transport-deferred objects are retried on context change and never mislabeled

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_TRANSPORT_01`.
- Formal statement: A retained transport object that cannot yet be decrypted is classified transport_deferred, never stale, invalid_encoding, or duplicate, and is retried whenever the transport decryption context changes in a way that could change the result; suppression is allowed while that context is unchanged (protocol-core/inbound-processing.md L71-L73; foundation/errors.md L70-L72).
- Expected falsification / finding: A transport-deferred object is mislabeled stale, invalid_encoding, or duplicate, or retry is suppressed when a context change could change the result.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for inbound outcome/category classification, message identity and deduplication, malformed/unsupported fail-closed admission, transport-deferred retry and label handling, resource-refusal synchronization, superseded-commit invalidation and live disposition changes, alongside the legacy generative inbound classification model; MLS authentication, bytes, and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/errors.md#dispositions@L70-L72/1` (foundation/errors.md L70-L72, disposition `verified`, status `normative`): "A client MUST NOT label such an object `stale`, `invalid_encoding`, or a terminal `duplicate` merely because its current decryption context or local resource budget was insufficient."
  - `protocol-core/inbound-processing.md#transport-deferred-input@L71-L72/1` (protocol-core/inbound-processing.md L71-L72, disposition `verified`, status `normative`): "A retained object MUST be retried whenever the transport decryption context changes in a way that could change the result."
  - `protocol-core/inbound-processing.md#transport-deferred-input@L73-L73/2` (protocol-core/inbound-processing.md L73-L73, disposition `verified`, status `normative`): "Implementations MAY suppress retries while that context is unchanged."

## Models

- `protocol/inbound.qnt` — properties: P-INB-LIVE-01, P-INB-OUTCOME-01, P-INB-TRANSPORT-01; evidence classes: model-checked-bounded, proved-over-unlinked-model; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
