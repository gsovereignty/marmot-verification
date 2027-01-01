# Independent review packet — protocol-core/inbound-processing.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 19; verified: 19.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `protocol-core/inbound-processing.md#application-visible-output@L136-L139/1` | MUST | When convergence supersedes a commit the client previously applied, the client MUST emit a group-state-change invalidation naming the superseded commit, and state notifications attributed to that commit are withdrawn from application output (see [convergence.md](./convergence.md), "Applying the selected branch"), so the application never keeps rendering a group-state change that the canonical state contradicts. (`protocol-core/inbound-processing.md` L136-L139) | verified | P-INB-INVALIDATION-01 |  |
| `protocol-core/inbound-processing.md#classification@L51-L51/1` | MUST | Malformed input MUST fail closed. (`protocol-core/inbound-processing.md` L51-L51) | verified | P-INB-CLASSIFY-01 |  |
| `protocol-core/inbound-processing.md#classification@L51-L52/2` | MUST | Unsupported input MUST fail closed when the active group policy requires support for that input (e.g. (`protocol-core/inbound-processing.md` L51-L52) | verified | P-INB-CLASSIFY-01 |  |
| `protocol-core/inbound-processing.md#deferred-input@L82-L83/1` | MAY | A client MAY defer recovered Marmot protocol input when it cannot yet be processed but could become processable after more protocol bytes arrive. (`protocol-core/inbound-processing.md` L82-L83) | verified | P-INB-DEFER-01 |  |
| `protocol-core/inbound-processing.md#deferred-input@L91-L92/2` | MUST | Deferred input MUST be retried when the missing state becomes available or when convergence advances the canonical branch. (`protocol-core/inbound-processing.md` L91-L92) | verified | P-INB-DEFER-01 |  |
| `protocol-core/inbound-processing.md#delivered-app-payloads@L152-L153/1` | MUST | A Marmot app payload whose MLS application message decrypts only on a losing branch MUST be reported as invalidated, not delivered as accepted application output. (`protocol-core/inbound-processing.md` L152-L153) | verified | P-CONV-DISP-01 |  |
| `protocol-core/inbound-processing.md#message-identity@L30-L30/1` | MUST | A client MUST deduplicate before applying state changes. (`protocol-core/inbound-processing.md` L30-L30) | verified | P-INB-DUPLICATE-01 |  |
| `protocol-core/inbound-processing.md#message-identity@L32-L32/2` | MUST | The message id used for deduplication MUST be stable for the carried protocol bytes. (`protocol-core/inbound-processing.md` L32-L32) | verified | P-INB-IDENTITY-01 |  |
| `protocol-core/inbound-processing.md#message-identity@L32-L33/3` | MUST NOT | It MUST NOT depend on local receive order, transport source order, subscription id, or any local storage identifier. (`protocol-core/inbound-processing.md` L32-L33) | verified | P-INB-IDENTITY-01 |  |
| `protocol-core/inbound-processing.md#message-identity@L35-L36/4` | MUST NOT | Duplicate input maps to the `duplicate` category in [../foundation/errors.md](../foundation/errors.md) and MUST NOT be applied twice. (`protocol-core/inbound-processing.md` L35-L36) | verified | P-INB-DUPLICATE-01 |  |
| `protocol-core/inbound-processing.md#processing-shape@L13-L21/1` | DECLARATIVE | transport message -> peel or decode transport envelope -> retain protocol bytes -> classify welcome, commit, proposal, or MLS application message -> produce one protocol outcome: -> reject before convergence with a rejection category; or -> feed processable group-state input into convergence -> emit accepted, stale, deferred, or invalidated disposition -> emit application-visible output when canonical state or delivered payloads change (`protocol-core/inbound-processing.md` L13-L21) | verified | P-INB-OUTCOME-01 |  |
| `protocol-core/inbound-processing.md#stale-input@L109-L109/2` | MUST NOT | Stale input MUST NOT mutate canonical group state. (`protocol-core/inbound-processing.md` L109-L109) | verified | P-INB-STALE-01 |  |
| `protocol-core/inbound-processing.md#stale-input@L96-L96/1` | MUST | Input that cannot affect the group MUST receive a stale disposition. (`protocol-core/inbound-processing.md` L96-L96) | verified | P-INB-STALE-01 |  |
| `protocol-core/inbound-processing.md#transport-deferred-input@L71-L72/1` | MUST | A retained object MUST be retried whenever the transport decryption context changes in a way that could change the result. (`protocol-core/inbound-processing.md` L71-L72) | verified | P-INB-TRANSPORT-01 |  |
| `protocol-core/inbound-processing.md#transport-deferred-input@L73-L73/2` | MAY | Implementations MAY suppress retries while that context is unchanged. (`protocol-core/inbound-processing.md` L73-L73) | verified | P-INB-TRANSPORT-01 |  |
| `protocol-core/inbound-processing.md#transport-deferred-input@L75-L75/3` | MAY | A client MAY refuse to retain an unclassified transport object under a local resource bound. (`protocol-core/inbound-processing.md` L75-L75) | verified | P-INB-RESOURCE-01 |  |
| `protocol-core/inbound-processing.md#transport-deferred-input@L75-L76/5` | DECLARATIVE | That outcome is `resource_refused`: it makes no claim that the object is invalid or permanently unreadable. (`protocol-core/inbound-processing.md` L75-L76) | verified | P-INB-RESOURCE-01 |  |
| `protocol-core/inbound-processing.md#transport-deferred-input@L76-L78/4` | MUST NOT | A refused object MUST NOT be recorded as a terminal duplicate, and the client MUST NOT claim that the affected transport history is synchronized until the binding's recovery rule has given the object another delivery opportunity. (`protocol-core/inbound-processing.md` L76-L78) | verified | P-INB-RESOURCE-01 |  |
| `protocol-core/inbound-processing.md#transport-deferred-input@L76-L78/4.2` | MUST NOT | A refused object MUST NOT be recorded as a terminal duplicate, and the client MUST NOT claim that the affected transport history is synchronized until the binding's recovery rule has given the object another delivery opportunity. (`protocol-core/inbound-processing.md` L76-L78) | verified | P-INB-RESOURCE-01 |  |

## Properties and cited sentences side by side

### P-CONV-DISP-01 — Dispositions follow the selected path; rejection categories are not dispositions

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence.qnt`; property module: `properties/convergence_properties.qnt`; predicate: `P_CONV_DISP_01`.
- Formal statement: Commits on the selected path are accepted; commits retained only on a non-selected chain are deferred while that chain is inside the rollback horizon and stale after; rejection categories (invalid signature, authorization failure, invalid encoding) are never stored as dispositions and rejected input has no disposition; a payload inside the window that decrypts only on non-selected chains is invalidated and withdrawn from output.
- Expected falsification / finding: A losing-chain payload is not invalidated, a losing-chain commit is accepted, or a rejection category is stored as a disposition.
- Bounds/abstraction: `{"constants":{"MaxRewind":5,"clients":2},"soundness_note":"Bounded simulation; three non-vacuity predicates require an invalidated payload with a deferred chain commit, a stale chain commit, and a rejected input."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#delivered-app-payloads@L152-L153/1` (protocol-core/inbound-processing.md L152-L153, disposition `verified`, status `normative`): "A Marmot app payload whose MLS application message decrypts only on a losing branch MUST be reported as invalidated, not delivered as accepted application output."
  - `protocol-core/retained-history.md#late-commits@L53-L54/2` (protocol-core/retained-history.md L53-L54, disposition `verified`, status `normative`): "- If the source epoch is older than the retained anchor, the commit MUST receive a stale disposition, reported as `BeyondAnchor`."

### P-INB-CLASSIFY-01 — Malformed and policy-unsupported input fail closed before convergence

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_CLASSIFY_01`.
- Formal statement: Malformed input fails closed as invalid_encoding and unsupported input fails closed as unsupported_required_feature when the active group policy requires support for that input; otherwise classification admits input to convergence (protocol-core/inbound-processing.md L51-L52).
- Expected falsification / finding: Malformed input or policy-required unsupported input reaches convergence, or valid input is rejected before convergence.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for inbound outcome/category classification, message identity and deduplication, malformed/unsupported fail-closed admission, transport-deferred retry and label handling, resource-refusal synchronization, superseded-commit invalidation and live disposition changes, alongside the legacy generative inbound classification model; MLS authentication, bytes, and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#classification@L51-L51/1` (protocol-core/inbound-processing.md L51-L51, disposition `verified`, status `normative`): "Malformed input MUST fail closed."
  - `protocol-core/inbound-processing.md#classification@L51-L52/2` (protocol-core/inbound-processing.md L51-L52, disposition `verified`, status `normative`): "Unsupported input MUST fail closed when the active group policy requires support for that input (e.g."

### P-INB-DEFER-01 — Missing or unauthenticated candidate parent defers without terminalization

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_DEFER_01`.
- Formal statement: A Commit whose candidate parent is missing or unauthenticated is deferred, never terminally rejected, while canonical_tip_epoch - source_epoch <= max_rewind_commits; it becomes stale when the live tip moves beyond that, and is replayed when the parent arrives.
- Expected falsification / finding: A parentless Commit is terminally rejected, or stays deferred after the live tip moved it outside the horizon.
- Bounds/abstraction: `{"constants":{"anchor":1,"maxMessages":100,"tip_epoch":6},"soundness_note":"Bounded per-message classifications with deterministic revival; random generator explores reachable record combinations."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#deferred-input@L82-L83/1` (protocol-core/inbound-processing.md L82-L83, disposition `verified`, status `normative`): "A client MAY defer recovered Marmot protocol input when it cannot yet be processed but could become processable after more protocol bytes arrive."
  - `protocol-core/inbound-processing.md#deferred-input@L91-L92/2` (protocol-core/inbound-processing.md L91-L92, disposition `verified`, status `normative`): "Deferred input MUST be retried when the missing state becomes available or when convergence advances the canonical branch."

### P-INB-DUPLICATE-01 — Duplicate input is deduplicated before state changes and never applied twice

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_DUPLICATE_01`.
- Formal statement: A client deduplicates before applying state changes; duplicate input maps to the duplicate category, receives no convergence disposition, and mutates state zero times, while first-seen input is applied at most once (protocol-core/inbound-processing.md L30, L35-L36).
- Expected falsification / finding: Duplicate input is applied to state or fails to map to duplicate with no disposition, or first-seen input mutates state more than once.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for inbound outcome/category classification, message identity and deduplication, malformed/unsupported fail-closed admission, transport-deferred retry and label handling, resource-refusal synchronization, superseded-commit invalidation and live disposition changes, alongside the legacy generative inbound classification model; MLS authentication, bytes, and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#message-identity@L30-L30/1` (protocol-core/inbound-processing.md L30-L30, disposition `verified`, status `normative`): "A client MUST deduplicate before applying state changes."
  - `protocol-core/inbound-processing.md#message-identity@L35-L36/4` (protocol-core/inbound-processing.md L35-L36, disposition `verified`, status `normative`): "Duplicate input maps to the `duplicate` category in [../foundation/errors.md](../foundation/errors.md) and MUST NOT be applied twice."

### P-INB-IDENTITY-01 — Deduplication message id is stable for protocol bytes and independent of local context

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_IDENTITY_01`.
- Formal statement: The message id used for deduplication is stable for the carried protocol bytes and must not depend on local receive order, transport source order, subscription id, or a local storage identifier; bases derived from local context are rejected (protocol-core/inbound-processing.md L32-L33).
- Expected falsification / finding: Message id is accepted with a local receive-order, transport-source, subscription, or storage basis, or the same carried bytes produce different ids under a valid basis.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for inbound outcome/category classification, message identity and deduplication, malformed/unsupported fail-closed admission, transport-deferred retry and label handling, resource-refusal synchronization, superseded-commit invalidation and live disposition changes, alongside the legacy generative inbound classification model; MLS authentication, bytes, and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#message-identity@L32-L32/2` (protocol-core/inbound-processing.md L32-L32, disposition `verified`, status `normative`): "The message id used for deduplication MUST be stable for the carried protocol bytes."
  - `protocol-core/inbound-processing.md#message-identity@L32-L33/3` (protocol-core/inbound-processing.md L32-L33, disposition `verified`, status `normative`): "It MUST NOT depend on local receive order, transport source order, subscription id, or any local storage identifier."

### P-INB-INVALIDATION-01 — Superseding a previously applied commit invalidates its notification

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_INVALIDATION_01`.
- Formal statement: When convergence supersedes a commit the client previously applied, the client emits a group-state-change invalidation naming the superseded commit and withdraws state notifications attributed to that commit, so no contradictory group-state change remains visible (protocol-core/inbound-processing.md L136-L139).
- Expected falsification / finding: A superseded previously applied commit notification is not invalidated or withdrawn, or a contradictory notification remains visible.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for inbound outcome/category classification, message identity and deduplication, malformed/unsupported fail-closed admission, transport-deferred retry and label handling, resource-refusal synchronization, superseded-commit invalidation and live disposition changes, alongside the legacy generative inbound classification model; MLS authentication, bytes, and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#application-visible-output@L136-L139/1` (protocol-core/inbound-processing.md L136-L139, disposition `verified`, status `normative`): "When convergence supersedes a commit the client previously applied, the client MUST emit a group-state-change invalidation naming the superseded commit, and state notifications attributed to that commit are withdrawn from application output (see [convergence.md](./convergence.md), "Applying the selected branch"), so the application never keeps rendering a group-state change that the canonical state contradicts."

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

### P-INB-RESOURCE-01 — Resource-refused objects are not terminal duplicates or synchronized before another delivery

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_RESOURCE_01`.
- Formal statement: A client may refuse to retain an unclassified transport object only under a local resource bound, producing category resource_refused with no convergence disposition and no claim that the object is invalid or permanently unreadable; the refused object is not a terminal duplicate and transport history is not claimed synchronized until the binding's recovery rule gives it another delivery opportunity (protocol-core/inbound-processing.md L75-L78).
- Expected falsification / finding: Refusal occurs without a resource bound, marks the object invalid or permanently unreadable or as a terminal duplicate, or claims synchronization before another delivery opportunity.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for inbound outcome/category classification, message identity and deduplication, malformed/unsupported fail-closed admission, transport-deferred retry and label handling, resource-refusal synchronization, superseded-commit invalidation and live disposition changes, alongside the legacy generative inbound classification model; MLS authentication, bytes, and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#transport-deferred-input@L75-L75/3` (protocol-core/inbound-processing.md L75-L75, disposition `verified`, status `normative`): "A client MAY refuse to retain an unclassified transport object under a local resource bound."
  - `protocol-core/inbound-processing.md#transport-deferred-input@L75-L76/5` (protocol-core/inbound-processing.md L75-L76, disposition `verified`, status `normative`): "That outcome is `resource_refused`: it makes no claim that the object is invalid or permanently unreadable."
  - `protocol-core/inbound-processing.md#transport-deferred-input@L76-L78/4` (protocol-core/inbound-processing.md L76-L78, disposition `verified`, status `normative`): "A refused object MUST NOT be recorded as a terminal duplicate, and the client MUST NOT claim that the affected transport history is synchronized until the binding's recovery rule has given the object another delivery opportunity."
  - `protocol-core/inbound-processing.md#transport-deferred-input@L76-L78/4.2` (protocol-core/inbound-processing.md L76-L78, disposition `verified`, status `normative`): "A refused object MUST NOT be recorded as a terminal duplicate, and the client MUST NOT claim that the affected transport history is synchronized until the binding's recovery rule has given the object another delivery opportunity."

### P-INB-STALE-01 — Input older than retained anchor is stale and never mutates canonical state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_STALE_01`.
- Formal statement: Input older than the retained anchor is stale; stale input is never accepted or deferred again; the canonical tip moves only for accepted linear Commits or external advances.
- Expected falsification / finding: A message below the retained anchor is accepted instead of stale.
- Bounds/abstraction: `{"constants":{"anchor":1,"tip_epoch":6},"soundness_note":"Bounded source epoch boundary classification."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#stale-input@L109-L109/2` (protocol-core/inbound-processing.md L109-L109, disposition `verified`, status `normative`): "Stale input MUST NOT mutate canonical group state."
  - `protocol-core/inbound-processing.md#stale-input@L96-L96/1` (protocol-core/inbound-processing.md L96-L96, disposition `verified`, status `normative`): "Input that cannot affect the group MUST receive a stale disposition."
  - `protocol-core/retained-history.md#late-commits@L53-L54/2` (protocol-core/retained-history.md L53-L54, disposition `verified`, status `normative`): "- If the source epoch is older than the retained anchor, the commit MUST receive a stale disposition, reported as `BeyondAnchor`."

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

- `protocol/convergence.qnt` — properties: P-CONV-DISP-01; evidence classes: model-checked-bounded; model review: UNREVIEWED
- `protocol/inbound.qnt` — properties: P-INB-CLASSIFY-01, P-INB-DEFER-01, P-INB-DUPLICATE-01, P-INB-IDENTITY-01, P-INB-INVALIDATION-01, P-INB-OUTCOME-01, P-INB-RESOURCE-01, P-INB-STALE-01, P-INB-TRANSPORT-01; evidence classes: model-checked-bounded, proved-over-unlinked-model; model review: UNREVIEWED

## Claims and security claims

- Claim `C-CONV-ORDERING` (status `active`, relationship `all_hold`): Conforming clients sharing pass base and frozen inputs select the same branch under the declared order; missing-parent commits defer; clocks and dispositions follow specification semantics.
- Claim `C-INBOUND-TERMINAL` (status `active`, relationship `all_hold`): Inbound missing-parent deferral, post-authentication terminal failures and stale classification follow retained-anchor and candidate-parent semantics per message.
- Claim `C-RETAINED` (status `draft`, relationship `all_hold`): Retained-history anchor, application payload window, witness window, message dispositions and deferred stale reclassification use authenticated source epochs and declared reference tips.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
