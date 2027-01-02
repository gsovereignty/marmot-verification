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
| `protocol-core/inbound-processing.md#delivered-app-payloads@L152-L153/1` | MUST | A Marmot app payload whose MLS application message decrypts only on a losing branch MUST be reported as invalidated, not delivered as accepted application output. (`protocol-core/inbound-processing.md` L152-L153) | verified | P-CONV-DISP-01, P-INB-PAYLOAD-01 |  |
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

- Status: `active`; claimed evidence class: `bounded-antecedent-unreached`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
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
- Expected falsification / finding: Malformed input, input needing an unsupported required feature, or input for an unknown group gets a convergence disposition, is applied, becomes a fork candidate or produces application output.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery through two transport sources, withheld objects, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids (anchor 3, tip 6, max_rewind_commits 5, app_payload_past_epoch_limit 5, one retained undecryptable object). Parsing and the group policy lookup are abstracted to per-message facts (malformed, unsupported required feature, unknown group); bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#classification@L51-L51/1` (protocol-core/inbound-processing.md L51-L51, disposition `verified`, status `normative`): "Malformed input MUST fail closed."
  - `protocol-core/inbound-processing.md#classification@L51-L52/2` (protocol-core/inbound-processing.md L51-L52, disposition `verified`, status `normative`): "Unsupported input MUST fail closed when the active group policy requires support for that input (e.g."

### P-INB-DEFER-01 — Missing or unauthenticated candidate parent defers without terminalization

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_DEFER_01`.
- Formal statement: A Commit whose candidate parent is missing or unauthenticated is deferred, never terminally rejected, while canonical_tip_epoch - source_epoch <= max_rewind_commits; it becomes stale when the live tip moves beyond that, and is replayed when the parent arrives.
- Expected falsification / finding: A parentless Commit is terminally rejected, or stays deferred after the live tip moved it outside the horizon.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery, parent arrival (authenticating or not), tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids (anchor 3, tip 6, max_rewind_commits 5). Deferred application messages are reconsidered in the same step as the tip or branch change. Cryptography is abstracted to per-message facts; bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#deferred-input@L82-L83/1` (protocol-core/inbound-processing.md L82-L83, disposition `verified`, status `normative`): "A client MAY defer recovered Marmot protocol input when it cannot yet be processed but could become processable after more protocol bytes arrive."
  - `protocol-core/inbound-processing.md#deferred-input@L91-L92/2` (protocol-core/inbound-processing.md L91-L92, disposition `verified`, status `normative`): "Deferred input MUST be retried when the missing state becomes available or when convergence advances the canonical branch."

### P-INB-DUPLICATE-01 — Duplicate input is deduplicated before state changes and never applied twice

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_DUPLICATE_01`.
- Formal statement: A client deduplicates before applying state changes; duplicate input maps to the duplicate category, receives no convergence disposition, and mutates state zero times, while first-seen input is applied at most once (protocol-core/inbound-processing.md L30, L35-L36).
- Expected falsification / finding: A Commit is applied twice or a payload delivered twice, or a redelivery of already processed bytes (while the input is deferred or after its effect) changes the canonical tip, the canonical chain, a disposition or the delivered payloads.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery through two transport sources, withheld objects, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids (anchor 3, tip 6, max_rewind_commits 5, app_payload_past_epoch_limit 5, one retained undecryptable object). Application counts and the pre-step state are ghost history. Cryptography is abstracted to per-message facts; bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#message-identity@L30-L30/1` (protocol-core/inbound-processing.md L30-L30, disposition `verified`, status `normative`): "A client MUST deduplicate before applying state changes."
  - `protocol-core/inbound-processing.md#message-identity@L35-L36/4` (protocol-core/inbound-processing.md L35-L36, disposition `verified`, status `normative`): "Duplicate input maps to the `duplicate` category in [../foundation/errors.md](../foundation/errors.md) and MUST NOT be applied twice."

### P-INB-IDENTITY-01 — Deduplication message id is stable for protocol bytes and independent of local context

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_IDENTITY_01`.
- Formal statement: The message id used for deduplication is stable for the carried protocol bytes and does not depend on transport source, subscription or receive order, so bytes that were delivered through two different transport sources, in any order, are processed once - never applied twice, never delivered to the application twice, and never given two outcomes (protocol-core/inbound-processing.md L32-L33).
- Expected falsification / finding: The same bytes delivered through a second transport source are processed again, so a Commit is applied twice, a payload is delivered twice, or the input gets a second outcome.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery through two transport sources, withheld objects, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids (anchor 3, tip 6, max_rewind_commits 5, app_payload_past_epoch_limit 5, one retained undecryptable object). A message id stands for the carried bytes; local storage identifiers are not modelled. Cryptography is abstracted to per-message facts; bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#message-identity@L32-L32/2` (protocol-core/inbound-processing.md L32-L32, disposition `verified`, status `normative`): "The message id used for deduplication MUST be stable for the carried protocol bytes."
  - `protocol-core/inbound-processing.md#message-identity@L32-L33/3` (protocol-core/inbound-processing.md L32-L33, disposition `verified`, status `normative`): "It MUST NOT depend on local receive order, transport source order, subscription id, or any local storage identifier."

### P-INB-INVALIDATION-01 — Superseding a previously applied commit invalidates its notification

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_INVALIDATION_01`.
- Formal statement: When convergence supersedes a commit the client previously applied, the client emits a group-state-change invalidation naming the superseded commit and withdraws state notifications attributed to that commit, so no contradictory group-state change remains visible (protocol-core/inbound-processing.md L136-L139).
- Expected falsification / finding: A previously applied Commit that is no longer on the canonical chain is not named in an invalidation, still has a notification in effect, or is still accepted; or the notifications in effect differ from the canonical Commits.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids (anchor 3, tip 6, max_rewind_commits 5). The competing branch is the set of retained valid fork candidates and the environment decides that it wins; branch scoring and chain contiguity are left to protocol/convergence.qnt. Bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#applying-the-selected-branch@L429-L432/4` (protocol-core/convergence.md L429-L432, disposition `verified`, status `normative`): "When branch selection supersedes a commit the client previously applied — including the client's own published and confirmed commit — the client MUST emit a group-state-change invalidation naming the superseded commit, and every state notification attributed to that commit is withdrawn: the application treats the changes it announced as not having happened."
  - `protocol-core/convergence.md#applying-the-selected-branch@L437-L439/5` (protocol-core/convergence.md L437-L439, disposition `verified`, status `normative`): "Once convergence is settled, the state notifications still in effect are exactly those derivable from the accepted commits on the selected branch, and a group-state change that lost branch selection MUST NOT remain visible to the application as a completed change."
  - `protocol-core/inbound-processing.md#application-visible-output@L136-L139/1` (protocol-core/inbound-processing.md L136-L139, disposition `verified`, status `normative`): "When convergence supersedes a commit the client previously applied, the client MUST emit a group-state-change invalidation naming the superseded commit, and state notifications attributed to that commit are withdrawn from application output (see [convergence.md](./convergence.md), "Applying the selected branch"), so the application never keeps rendering a group-state change that the canonical state contradicts."

### P-INB-OUTCOME-01 — Every recovered inbound input has exactly one current outcome and application output exists only for accepted input

- Status: `active`; claimed evidence class: `proved-inductive-bounded-constants`; checker: `apalache-inductive`; scope: `inductive`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_OUTCOME_01`.
- Formal statement: In every reachable state each recovered inbound input has exactly one current outcome: one rejection category with no convergence disposition, or exactly one of accepted/deferred/stale/invalidated; only recovered input has an outcome; delivered app payloads belong only to accepted application messages and state notifications only to accepted Commits; invalidated is assigned only to application messages (protocol-core/inbound-processing.md L13-L21; foundation/errors.md L43, L46-L55, L75-L79).
- Expected falsification / finding: A recovered input has both a rejection category and a convergence disposition, two dispositions, or neither; or a payload or notification exists for input that is not accepted.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"Inductive invariant IND_P_INB_OUTCOME_01 of protocol/inbound.qnt checked by Apalache from every type-correct state, unbounded in trace length and in every integer (tip, anchor, fork epoch, message epochs); fixed at message ids 1..3, max_rewind_commits 5, app_payload_past_epoch_limit 5 and lost epochs {4, 5, 6} (anchor 3 and tip 6 are only the initial values). State machine for one receiving client with nondeterministic delivery order, redelivery through two transport sources, withheld objects, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, one retained undecryptable object. Cryptography is abstracted to per-message facts and branch scoring is left to protocol/convergence.qnt."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/errors.md#dispositions@L46-L50/4` (foundation/errors.md L46-L50, disposition `verified`, status `normative`): "It is rejected before convergence — the `fail closed` path in [../protocol-core/inbound-processing.md](../protocol-core/inbound-processing.md) — and is described by `unknown_group`, `invalid_encoding`, `invalid_signature` when the failed signature check is branch-independent, or `unsupported_required_feature`."
  - `protocol-core/inbound-processing.md#processing-shape@L13-L21/1` (protocol-core/inbound-processing.md L13-L21, disposition `verified`, status `normative`): "transport message -> peel or decode transport envelope -> retain protocol bytes -> classify welcome, commit, proposal, or MLS application message -> produce one protocol outcome: -> reject before convergence with a rejection category; or -> feed processable group-state input into convergence -> emit accepted, stale, deferred, or invalidated disposition -> emit application-visible output when canonical state or delivered payloads change"

### P-INB-PAYLOAD-01 — App payloads are delivered only on the selected branch and withdrawn and reported when their branch loses

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_PAYLOAD_01`.
- Formal statement: A Marmot app payload is delivered only while its MLS application message decrypts on the selected branch; an application message that decrypts only on a losing branch is invalidated, its payload is not (or no longer) delivered, and every withdrawn payload is reported as invalidated (protocol-core/inbound-processing.md L149-L153; protocol-core/convergence.md L398-L403).
- Expected falsification / finding: A payload stays delivered after its application message's branch lost selection, a losing-branch message is delivered, or a withdrawn payload is not reported invalidated.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids (anchor 3, tip 6, app_payload_past_epoch_limit 5). Which branch an application message decrypts on is a per-message fact; a message that is both older than the app-payload window and on a losing branch is classified stale. Bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#delivered-app-payloads@L152-L153/1` (protocol-core/inbound-processing.md L152-L153, disposition `verified`, status `normative`): "A Marmot app payload whose MLS application message decrypts only on a losing branch MUST be reported as invalidated, not delivered as accepted application output."

### P-INB-RESOURCE-01 — Resource-refused objects are not terminal duplicates or synchronized before another delivery

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_RESOURCE_01`.
- Formal statement: A transport object the client refused to retain under its local resource bound has no convergence disposition, no rejection and no duplicate verdict, is not recorded as a terminal duplicate, and the client does not claim the transport history synchronized while a refused object has had no further delivery opportunity (protocol-core/inbound-processing.md L75-L78).
- Expected falsification / finding: A refused object is in the duplicate record or has a disposition, rejection or duplicate verdict, or the client claims synchronization while a refused object awaits another delivery.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery through two transport sources, withheld objects, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids (anchor 3, tip 6). The local resource bound is one retained undecryptable object and the client refuses exactly when it is reached; the MAY in upstream L75 is not asserted as a requirement. Bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/inbound-processing.md#transport-deferred-input@L75-L75/3` (protocol-core/inbound-processing.md L75-L75, disposition `verified`, status `normative`): "A client MAY refuse to retain an unclassified transport object under a local resource bound."
  - `protocol-core/inbound-processing.md#transport-deferred-input@L75-L76/5` (protocol-core/inbound-processing.md L75-L76, disposition `verified`, status `normative`): "That outcome is `resource_refused`: it makes no claim that the object is invalid or permanently unreadable."
  - `protocol-core/inbound-processing.md#transport-deferred-input@L76-L78/4` (protocol-core/inbound-processing.md L76-L78, disposition `verified`, status `normative`): "A refused object MUST NOT be recorded as a terminal duplicate, and the client MUST NOT claim that the affected transport history is synchronized until the binding's recovery rule has given the object another delivery opportunity."
  - `protocol-core/inbound-processing.md#transport-deferred-input@L76-L78/4.2` (protocol-core/inbound-processing.md L76-L78, disposition `verified`, status `normative`): "A refused object MUST NOT be recorded as a terminal duplicate, and the client MUST NOT claim that the affected transport history is synchronized until the binding's recovery rule has given the object another delivery opportunity."

### P-INB-STALE-01 — Input older than retained anchor is stale and never mutates canonical state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_STALE_01`.
- Formal statement: A Commit older than the retained anchor is stale (BeyondAnchor) even when it is inside the rollback horizon; every stale input is older than the anchor, older than the rollback horizon or app-payload window, or on a permanently ineligible losing branch; stale is permanent, stale input is never canonical and has no application output, and processing inbound input moves the canonical tip only by applying exactly one accepted Commit whose source epoch was the tip (protocol-core/retained-history.md L53-L54; protocol-core/inbound-processing.md L96-L109).
- Expected falsification / finding: A Commit below the retained anchor is deferred, a fork candidate or applied instead of stale, a stale input later changes disposition, or the canonical tip moves while processing input that was not applied.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids. The retained anchor (3) is closer to the tip (6) than max_rewind_commits (5), so the anchor rule and the horizon rule differ; the anchor does not move. Bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L67-L67/24` (protocol-core/convergence.md L67-L67, disposition `verified`, status `normative`): "\| `max_rewind_commits`                \| `5`     \|"
  - `protocol-core/inbound-processing.md#stale-input@L109-L109/2` (protocol-core/inbound-processing.md L109-L109, disposition `verified`, status `normative`): "Stale input MUST NOT mutate canonical group state."
  - `protocol-core/inbound-processing.md#stale-input@L96-L96/1` (protocol-core/inbound-processing.md L96-L96, disposition `verified`, status `normative`): "Input that cannot affect the group MUST receive a stale disposition."
  - `protocol-core/retained-history.md#late-commits@L53-L54/2` (protocol-core/retained-history.md L53-L54, disposition `verified`, status `normative`): "- If the source epoch is older than the retained anchor, the commit MUST receive a stale disposition, reported as `BeyondAnchor`."

### P-INB-TRANSPORT-01 — Transport-deferred objects are retried on context change and never mislabeled

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_TRANSPORT_01`.
- Formal statement: A retained transport object that cannot yet be decrypted is classified transport_deferred, never stale, invalid_encoding, or duplicate, and is retried whenever the transport decryption context changes in a way that could change the result; suppression is allowed while that context is unchanged (protocol-core/inbound-processing.md L71-L73; foundation/errors.md L70-L72).
- Expected falsification / finding: A retained undecryptable transport object has a disposition, a rejection or a duplicate record, or it is still retained although the current decryption context can open it.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery through two transport sources, withheld objects, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids (anchor 3, tip 6, one retained undecryptable object). The transport decryption context is the canonical epoch; the retry is modelled in the same step as the context change; only application messages can be transport-deferred. Bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/errors.md#dispositions@L70-L72/1` (foundation/errors.md L70-L72, disposition `verified`, status `normative`): "A client MUST NOT label such an object `stale`, `invalid_encoding`, or a terminal `duplicate` merely because its current decryption context or local resource budget was insufficient."
  - `protocol-core/inbound-processing.md#transport-deferred-input@L71-L72/1` (protocol-core/inbound-processing.md L71-L72, disposition `verified`, status `normative`): "A retained object MUST be retried whenever the transport decryption context changes in a way that could change the result."
  - `protocol-core/inbound-processing.md#transport-deferred-input@L73-L73/2` (protocol-core/inbound-processing.md L73-L73, disposition `verified`, status `normative`): "Implementations MAY suppress retries while that context is unchanged."

## Models

- `protocol/convergence.qnt` — properties: P-CONV-DISP-01; evidence classes: bounded-antecedent-unreached; model review: UNREVIEWED
- `protocol/inbound.qnt` — properties: P-INB-CLASSIFY-01, P-INB-DEFER-01, P-INB-DUPLICATE-01, P-INB-IDENTITY-01, P-INB-INVALIDATION-01, P-INB-OUTCOME-01, P-INB-PAYLOAD-01, P-INB-RESOURCE-01, P-INB-STALE-01, P-INB-TRANSPORT-01; evidence classes: model-checked-bounded, proved-inductive-bounded-constants; model review: UNREVIEWED

## Claims and security claims

- Claim `C-INBOUND-TERMINAL` (status `active`, relationship `all_hold`): Inbound missing-parent deferral, post-authentication terminal failures and stale classification follow retained-anchor and candidate-parent semantics per message.
- Claim `C-RETAINED` (status `draft`, relationship `all_hold`): Retained-history anchor, application payload window, witness window, message dispositions and deferred stale reclassification use authenticated source epochs and declared reference tips.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
