# Independent review packet — foundation/errors.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 12; out-of-scope: 3, uncovered: 6, verified: 3.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `foundation/errors.md#dispositions@L46-L50/4` | DECLARATIVE | It is rejected before convergence — the `fail closed` path in [../protocol-core/inbound-processing.md](../protocol-core/inbound-processing.md) — and is described by `unknown_group`, `invalid_encoding`, `invalid_signature` when the failed signature check is branch-independent, or `unsupported_required_feature`. (`foundation/errors.md` L46-L50) | verified | P-INB-OUTCOME-01 |  |
| `foundation/errors.md#dispositions@L70-L72/1` | MUST NOT | A client MUST NOT label such an object `stale`, `invalid_encoding`, or a terminal `duplicate` merely because its current decryption context or local resource budget was insufficient. (`foundation/errors.md` L70-L72) | verified | P-INB-TRANSPORT-01 |  |
| `foundation/errors.md#dispositions@L78-L79/2` | MAY | It MAY change when missing state arrives or a later pass selects a different canonical branch; at every point the input still has only one current disposition. (`foundation/errors.md` L78-L79) | verified | P-INB-LIVE-01 |  |
| `foundation/errors.md#dispositions@L85-L86/3` | SHOULD | A `stale` or `deferred` input SHOULD carry a category, such as `duplicate` or `stale_epoch`. (`foundation/errors.md` L85-L86) | uncovered |  |  |
| `foundation/errors.md#input-categories@L11-L11/1` | SHOULD | An input that does not produce application content SHOULD map to one of these categories: (`foundation/errors.md` L11-L11) | uncovered |  |  |
| `foundation/errors.md#named-convergence-outcomes@L98-L98/1` | STRUCTURAL | \| `BeyondAnchor`          \| `stale`     \| `stale_epoch`     \| [retained-history.md](../protocol-core/retained-history.md) \| (`foundation/errors.md` L98-L98) | uncovered |  |  |
| `foundation/errors.md#named-convergence-outcomes@L99-L99/2` | STRUCTURAL | \| `MissingRetainedAnchor` \| `deferred`  \| `missing_history` \| [retained-history.md](../protocol-core/retained-history.md) \| (`foundation/errors.md` L99-L99) | uncovered |  |  |
| `foundation/errors.md#named-welcome-outcomes@L116-L116/1` | STRUCTURAL | \| `ReInitPredecessorMismatch` \| none        \| `authorization_failed` \| [reinit.md](../protocol-core/reinit.md)    \| (`foundation/errors.md` L116-L116) | uncovered |  |  |
| `foundation/errors.md#named-welcome-outcomes@L117-L117/2` | STRUCTURAL | \| `ReInitLeafMismatch`        \| none        \| `authorization_failed` \| [reinit.md](../protocol-core/reinit.md)    \| (`foundation/errors.md` L117-L117) | uncovered |  |  |
| `foundation/errors.md#privacy@L134-L135/1` | MUST | Diagnostics for these outcomes MUST avoid account ids, group ids, message ids, relay URLs, pubkeys, payloads, ciphertext, plaintext, and key material unless a document defines a safe redaction rule. (`foundation/errors.md` L134-L135) | out-of-scope (Operational diagnostics redaction/privacy hygiene rule.) |  |  |
| `foundation/errors.md#results-and-rejections@L5-L5/1` | SHOULD | Marmot clients SHOULD be able to describe why an input did not produce application content. (`foundation/errors.md` L5-L5) | out-of-scope (Implementation/UX guideline to describe why input produced no content.) |  |  |
| `foundation/errors.md#results-and-rejections@L7-L7/2` | DECLARATIVE | It does not require local APIs to use these exact enum names. (`foundation/errors.md` L7-L7) | out-of-scope (Implementation API freedom; not a protocol rule.) |  |  |

## Properties and cited sentences side by side

### P-INB-LIVE-01 — An input has one current disposition; accepted input changes disposition only when a different branch is selected

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_LIVE_01`.
- Formal statement: At every point an input has only one current disposition from accepted, deferred, stale, or invalidated; an accepted input leaves accepted only in a step in which a pass selects a different canonical branch, and then becomes invalidated (application message) or deferred or stale (Commit); an input that leaves deferred moves to exactly one other outcome (foundation/errors.md L75-L79).
- Expected falsification / finding: An input is in two disposition sets at once, an accepted input loses that disposition without a branch selection, or an input leaves deferred or accepted without getting another outcome.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids (anchor 3, tip 6, max_rewind_commits 5). The state before the last step is ghost history. Cryptography is abstracted to per-message facts; bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/errors.md#dispositions@L78-L79/2` (foundation/errors.md L78-L79, disposition `verified`, status `normative`): "It MAY change when missing state arrives or a later pass selects a different canonical branch; at every point the input still has only one current disposition."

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

- `protocol/inbound.qnt` — properties: P-INB-LIVE-01, P-INB-OUTCOME-01, P-INB-TRANSPORT-01; evidence classes: model-checked-bounded, proved-inductive-bounded-constants; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
