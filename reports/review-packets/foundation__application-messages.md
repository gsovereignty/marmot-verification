# Independent review packet — foundation/application-messages.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 29; out-of-scope: 17, tested: 5, uncovered: 1, verified: 6.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `foundation/application-messages.md#encoding@L56-L56/1` | MUST | Decoders MUST reject a payload that: (`foundation/application-messages.md` L56-L56) | verified | P-PAY-STRUCT-01, P-PAY-CANON-01 |  |
| `foundation/application-messages.md#encoding@L65-L66/2` | MUST | If a future message kind needs binary content, canonical JSON, or another encoding rule, that rule belongs in the message-kind document and MUST name the exact bytes carried inside MLS. (`foundation/application-messages.md` L65-L66) | out-of-scope (Requirement on message-kind document authors to name exact carried bytes.) |  |  |
| `foundation/application-messages.md#group-system-events-kind-1210@L156-L156/1` | MUST | A client MUST render them separately from kind `9` chat bubbles and MUST NOT treat their `content` as a chat body. (`foundation/application-messages.md` L156-L156) | out-of-scope (Application rendering rule for group system events.) |  |  |
| `foundation/application-messages.md#group-system-events-kind-1210@L156-L156/1.2` | MUST NOT | A client MUST render them separately from kind `9` chat bubbles and MUST NOT treat their `content` as a chat body. (`foundation/application-messages.md` L156-L156) | out-of-scope (Application rendering rule for group system events.) |  |  |
| `foundation/application-messages.md#group-system-events-kind-1210@L158-L161/2` | MAY | When a client applies a commit and the protocol surfaces a state notification (see [`../protocol-core/inbound-processing.md`](../protocol-core/inbound-processing.md)), the client MAY derive the corresponding kind `1210` row from that authenticated change. (`foundation/application-messages.md` L158-L161) | out-of-scope (Permissive derivation of a display row from a state notification.) |  |  |
| `foundation/application-messages.md#group-system-events-kind-1210@L163-L164/3` | MUST NOT | A client MUST NOT depend on receiving a kind `1210` *message* over the wire to know that group state changed; the state notification is authoritative. (`foundation/application-messages.md` L163-L164) | verified | P-FND-KIND-1210-01 |  |
| `foundation/application-messages.md#group-system-events-kind-1210@L164-L165/4` | MAY | (A client or connector MAY still *send* a kind `1210` event to post an explicit free-text notice; such a sent event is an assertion by its author, not a derived state fact.) (`foundation/application-messages.md` L164-L165) | out-of-scope (Permissive free-text kind 1210 notice; assertion by author, not protocol state.) |  |  |
| `foundation/application-messages.md#group-system-events-kind-1210@L181-L182/5` | SHOULD | Clients SHOULD render from `system_type` plus `data` so the row can be localized and re-resolved as display names change. (`foundation/application-messages.md` L181-L182) | out-of-scope (Application rendering recommendation for localizable system rows.) |  |  |
| `foundation/application-messages.md#group-system-events-kind-1210@L212-L212/6` | SHOULD | The event SHOULD carry a `["system", system_type]` tag. (`foundation/application-messages.md` L212-L212) | tested |  | obligation-foundation_application-messages_md-group-system-events-kind-1210-L212-L212_6-1, obligation-foundation_application-messages_md-group-system-events-kind-1210-L212-L212_6-2 |
| `foundation/application-messages.md#message-edits-kind-1009@L105-L106/1` | MUST NOT | Edits are not chat — they MUST NOT render as a separate row in the conversation transcript. (`foundation/application-messages.md` L105-L106) | out-of-scope (Application transcript rendering rule for edit events.) |  |  |
| `foundation/application-messages.md#message-edits-kind-1009@L106-L107/2` | SHOULD | Clients SHOULD overlay the latest replacement onto the original message body and SHOULD indicate that the row has been edited. (`foundation/application-messages.md` L106-L107) | out-of-scope (Application transcript rendering/indicator rule for edits.) |  |  |
| `foundation/application-messages.md#message-edits-kind-1009@L106-L107/2.2` | SHOULD | Clients SHOULD overlay the latest replacement onto the original message body and SHOULD indicate that the row has been edited. (`foundation/application-messages.md` L106-L107) | out-of-scope (Application transcript rendering/indicator rule for edits.) |  |  |
| `foundation/application-messages.md#message-edits-kind-1009@L126-L126/3` | MUST NOT | - The unread count MUST NOT advance on an edit. (`foundation/application-messages.md` L126-L126) | out-of-scope (Application unread-count rule for edits.) |  |  |
| `foundation/application-messages.md#message-edits-kind-1009@L134-L135/4` | MUST | A client receiving a kind `1009` from a different account MUST ignore the edit. (`foundation/application-messages.md` L134-L135) | uncovered |  |  |
| `foundation/application-messages.md#message-edits-kind-1009@L136-L136/5` | MAY | A client MAY retain accepted edit events for history while rendering only the selected overlay. (`foundation/application-messages.md` L136-L136) | out-of-scope (Permissive local retention of edit history.) |  |  |
| `foundation/application-messages.md#message-edits-kind-1009@L139-L139/6` | MAY | A history surface MAY list each version with its timestamp. (`foundation/application-messages.md` L139-L139) | out-of-scope (Permissive history-surface presentation choice.) |  |  |
| `foundation/application-messages.md#message-edits-kind-1009@L141-L142/7` | MAY | A client receiving an edit whose target it has not yet ingested MAY hold the edit for a bounded window and apply it when the target arrives, or drop it. (`foundation/application-messages.md` L141-L142) | out-of-scope (Application edit-buffering/display choice.) |  |  |
| `foundation/application-messages.md#message-kinds@L83-L83/1` | MUST NOT | Protocol processing MUST NOT reject an otherwise-valid app payload merely because its event kind is unknown. (`foundation/application-messages.md` L83-L83) | verified | P-FND-APP-KIND-01 |  |
| `foundation/application-messages.md#message-kinds@L85-L86/2` | MAY | A client MAY ignore or decline to render unsupported application semantics after delivering the accepted payload to its application layer. (`foundation/application-messages.md` L85-L86) | out-of-scope (Client display preference for unsupported application semantics.) |  |  |
| `foundation/application-messages.md#message-kinds@L96-L97/3` | SHOULD | Their inner `relay` tags, when present, never affect delivery; Marmot implementations SHOULD omit them because the group's authenticated transport routing selects the relays. (`foundation/application-messages.md` L96-L97) | out-of-scope (Payload-authoring recommendation to omit inner relay tags.) |  |  |
| `foundation/application-messages.md#message-kinds@L98-L99/4` | MAY | Implementations MAY support a bounded subset of NIP-88 and MUST ignore unsupported or invalid poll semantics without rejecting otherwise-valid MLS state. (`foundation/application-messages.md` L98-L99) | out-of-scope (Permissive support for a bounded NIP-88 subset.) |  |  |
| `foundation/application-messages.md#message-kinds@L98-L99/4.2` | MUST | Implementations MAY support a bounded subset of NIP-88 and MUST ignore unsupported or invalid poll semantics without rejecting otherwise-valid MLS state. (`foundation/application-messages.md` L98-L99) | verified | P-FND-APP-KIND-01 |  |
| `foundation/application-messages.md#receiver-authentication@L70-L72/1` | MUST | After structural decoding, a receiver MUST decode the inner event's `pubkey` from exactly 64 lowercase hexadecimal characters to a raw 32-byte x-only public key and compare those bytes with the Marmot account identity authenticated by the MLS sender leaf for that application message. (`foundation/application-messages.md` L70-L72) | tested |  | obligation-foundation_application-messages_md-receiver-authentication-L70-L72_1-1, obligation-foundation_application-messages_md-receiver-authentication-L70-L72_1-2, obligation-foundation_application-messages_md-receiver-authentication-L70-L72_1-3, obligation-foundation_application-messages_md-receiver-authentication-L70-L72_1-4 |
| `foundation/application-messages.md#receiver-authentication@L72-L73/2` | MUST | If decoding fails or the bytes are not equal, the receiver MUST drop the Marmot app payload and MUST NOT render or deliver it to the application. (`foundation/application-messages.md` L72-L73) | verified | P-FND-APP-AUTH-01 |  |
| `foundation/application-messages.md#receiver-authentication@L72-L73/2.2` | MUST NOT | If decoding fails or the bytes are not equal, the receiver MUST drop the Marmot app payload and MUST NOT render or deliver it to the application. (`foundation/application-messages.md` L72-L73) | verified | P-FND-APP-AUTH-01 |  |
| `foundation/application-messages.md#relationship-to-transport-events@L219-L220/1` | MAY | When Marmot uses Nostr relays, the transport MAY wrap MLS bytes in signed or unsigned Nostr events such as kind `445` or NIP-59 gift wraps. (`foundation/application-messages.md` L219-L220) | out-of-scope (Permissive transport wrapping note; transport bindings define envelopes.) |  |  |
| `foundation/application-messages.md#shape@L37-L39/1` | MUST | Because decoders MUST reject a payload whose `id` does not match (see "Encoding"), every implementation MUST produce byte-identical serialization; the exact rules are NIP-01's, not implementation-defined. (`foundation/application-messages.md` L37-L39) | tested |  | obligation-foundation_application-messages_md-shape-L37-L39_1-1 |
| `foundation/application-messages.md#shape@L37-L39/1.2` | MUST | Because decoders MUST reject a payload whose `id` does not match (see "Encoding"), every implementation MUST produce byte-identical serialization; the exact rules are NIP-01's, not implementation-defined. (`foundation/application-messages.md` L37-L39) | tested |  | obligation-foundation_application-messages_md-shape-L37-L39_1_2-1 |
| `foundation/application-messages.md#shape@L45-L46/2` | MUST NOT | A client MUST NOT add a Nostr signature to the inner Marmot app event before placing it inside MLS. (`foundation/application-messages.md` L45-L46) | tested |  | obligation-foundation_application-messages_md-shape-L45-L46_2-1, obligation-foundation_application-messages_md-shape-L45-L46_2-2 |

## Properties and cited sentences side by side

### P-FND-APP-AUTH-01 — Receiver app payload authentication drops mismatched or undecodable inner pubkeys

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/foundation_rules.qnt`; property module: `properties/foundation_rules_properties.qnt`; predicate: `P_FND_APP_AUTH_01`.
- Formal statement: After structural decoding, the inner app event pubkey must decode from exactly 64 lowercase hex characters and its decoded bytes must equal the MLS-authenticated sender key for that leaf; if decoding fails or the bytes differ, the receiver drops the payload and does not render or deliver it (foundation/application-messages.md L70-73).
- Expected falsification / finding: A payload with failed inner pubkey decoding or unequal bytes is delivered or rendered instead of dropped.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic app-auth event templates; hex decoding and MLS leaf key bytes are abstract integer values."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/application-messages.md#receiver-authentication@L72-L73/2` (foundation/application-messages.md L72-L73, disposition `verified`, status `normative`): "If decoding fails or the bytes are not equal, the receiver MUST drop the Marmot app payload and MUST NOT render or deliver it to the application."
  - `foundation/application-messages.md#receiver-authentication@L72-L73/2.2` (foundation/application-messages.md L72-L73, disposition `verified`, status `normative`): "If decoding fails or the bytes are not equal, the receiver MUST drop the Marmot app payload and MUST NOT render or deliver it to the application."

### P-FND-APP-KIND-01 — Unknown app kinds and unsupported or invalid poll semantics do not reject otherwise-valid payloads or MLS state

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/foundation_rules.qnt`; property module: `properties/foundation_rules_properties.qnt`; predicate: `P_FND_APP_KIND_01`.
- Formal statement: Protocol processing does not reject an otherwise-valid app payload merely because its event kind is unknown, and implementations that support a bounded subset of NIP-88 ignore unsupported or invalid poll semantics without rejecting otherwise-valid MLS state (foundation/application-messages.md L83, L98-99).
- Expected falsification / finding: A structurally valid payload with an unknown event kind or ignored poll semantics is rejected as protocol state.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic app-kind event templates; event kind and poll semantics are abstract boolean/int labels."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/application-messages.md#message-kinds@L83-L83/1` (foundation/application-messages.md L83-L83, disposition `verified`, status `normative`): "Protocol processing MUST NOT reject an otherwise-valid app payload merely because its event kind is unknown."
  - `foundation/application-messages.md#message-kinds@L98-L99/4.2` (foundation/application-messages.md L98-L99, disposition `verified`, status `normative`): "Implementations MAY support a bounded subset of NIP-88 and MUST ignore unsupported or invalid poll semantics without rejecting otherwise-valid MLS state."

### P-FND-KIND-1210-01 — Kind 1210 wire messages are not required for authoritative group state notifications

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/foundation_rules.qnt`; property module: `properties/foundation_rules_properties.qnt`; predicate: `P_FND_KIND_1210_01`.
- Formal statement: A client does not depend on receiving a kind 1210 message over the wire to know that group state changed; the state notification is authoritative and any derived notification row follows it (foundation/application-messages.md L163-164).
- Expected falsification / finding: Group state change knowledge or the derived notification row requires a kind 1210 wire message instead of the authoritative state notification.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event templates over wire receipt and state notification presence; event encoding and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/application-messages.md#group-system-events-kind-1210@L163-L164/3` (foundation/application-messages.md L163-L164, disposition `verified`, status `normative`): "A client MUST NOT depend on receiving a kind `1210` *message* over the wire to know that group state changed; the state notification is authoritative."

### P-PAY-CANON-01 — Payload decoding accepts every well-formed payload regardless of JSON spelling

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/payload_encoding.qnt`; property module: `properties/payload_properties.qnt`; predicate: `P_PAY_CANON_01`.
- Formal statement: A payload with exactly the members id, pubkey, created_at, kind, tags and content (each once) and a matching id is decoded whatever its member order, whitespace, escape or numeric spelling; two payloads that differ only in spelling receive the same verdict (application-messages.md L52-66; canonical JSON is deferred to future kinds).
- Expected falsification / finding: A well-formed payload is rejected because of member order, whitespace, escape or numeric spelling.
- Bounds/abstraction: `{"constants":{"payloads":150},"soundness_note":"Bounded payload feature vectors (member lists, spelling flags, id match). The event id is an abstract derivation over the other canonical members, stated independently in the property module as expectedEventId (no lookup table). The byte-canonical reading is not asserted here; it remains the open ambiguity AMB-PAYLOAD-01."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/application-messages.md#encoding@L56-L56/1` (foundation/application-messages.md L56-L56, disposition `verified`, status `normative`): "Decoders MUST reject a payload that:"

### P-PAY-STRUCT-01 — Duplicate keys, sig, unknown top-level members and id mismatch are rejected

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/payload_encoding.qnt`; property module: `properties/payload_properties.qnt`; predicate: `P_PAY_STRUCT_01`.
- Formal statement: A payload is decoded only if its top-level members are exactly id, pubkey, created_at, kind, tags and content, each once, and its id equals the event id of the other members; a sig member, an unknown member, a duplicate key, a missing member or an id mismatch is rejected.
- Expected falsification / finding: A payload with a sig member, unknown member, duplicate key or id mismatch is decoded.
- Bounds/abstraction: `{"constants":{"payloads":150},"soundness_note":"Bounded structural feature vectors."}`
- Cited sentences (owning obligations, side by side):
  - `features/push-notifications.md#removal-signing-test-vector@L652-L652/3` (features/push-notifications.md L652-L652, disposition `verified`, status `normative`): "The carrying event stays an ordinary unsigned Marmot app payload and MUST NOT carry a `sig` member (see "Validation")."
  - `foundation/application-messages.md#encoding@L56-L56/1` (foundation/application-messages.md L56-L56, disposition `verified`, status `normative`): "Decoders MUST reject a payload that:"

## Models

- `protocol/foundation_rules.qnt` — properties: P-FND-APP-AUTH-01, P-FND-APP-KIND-01, P-FND-KIND-1210-01; evidence classes: decision-table-check; model review: UNREVIEWED
- `protocol/payload_encoding.qnt` — properties: P-PAY-CANON-01, P-PAY-STRUCT-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Claim `C-PAYLOAD` (status `active`, relationship `all_hold`): State-selecting canonical payload decoding rejects non-canonical bytes and forbidden structural members, and witness/delivery use only decoded payloads.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
