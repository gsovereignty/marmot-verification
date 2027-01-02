# Independent review packet — foundation/authorization-proofs.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 25; out-of-scope: 5, tested: 6, uncovered: 8, verified: 6.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `foundation/authorization-proofs.md#authorization-proofs@L8-L8/1` | MUST NOT | It is not a transport event and MUST NOT be published to relays. (`foundation/authorization-proofs.md` L8-L8) | tested |  | obligation-foundation_authorization-proofs_md-authorization-proofs-L8-L8_1-1, obligation-foundation_authorization-proofs_md-authorization-proofs-L8-L8_1-2 |
| `foundation/authorization-proofs.md#common-proof-envelope@L34-L35/1` | MUST | `created_at` MUST be at least `1` and at most `9007199254740991` (`2^53 - 1`) so zero is not a valid signing timestamp and the value is represented exactly by interoperable JSON implementations. (`foundation/authorization-proofs.md` L34-L35) | tested |  | obligation-foundation_authorization-proofs_md-common-proof-envelope-L34-L35_1-1, obligation-foundation_authorization-proofs_md-common-proof-envelope-L34-L35_1-2, obligation-foundation_authorization-proofs_md-common-proof-envelope-L34-L35_1-3, obligation-foundation_authorization-proofs_md-common-proof-envelope-L34-L35_1-4 |
| `foundation/authorization-proofs.md#producing-a-proof@L73-L73/5` | STRUCTURAL | obtains the protocol values required by the owning proof class; (`foundation/authorization-proofs.md` L73-L73) | out-of-scope (Delegating step: the values to obtain are defined by each owning proof-class document, so this step has no content to ch) |  |  |
| `foundation/authorization-proofs.md#producing-a-proof@L74-L74/6` | STRUCTURAL | sets `created_at` to the producer's local current Unix time in whole seconds for this signing request; (`foundation/authorization-proofs.md` L74-L74) | uncovered |  |  |
| `foundation/authorization-proofs.md#producing-a-proof@L75-L75/7` | STRUCTURAL | constructs the exact unsigned event defined by that proof class; (`foundation/authorization-proofs.md` L75-L75) | uncovered |  |  |
| `foundation/authorization-proofs.md#producing-a-proof@L76-L76/8` | STRUCTURAL | asks the Nostr account signer to sign that event; (`foundation/authorization-proofs.md` L76-L76) | uncovered |  |  |
| `foundation/authorization-proofs.md#producing-a-proof@L77-L77/9` | STRUCTURAL | validates the returned event exactly as described below; and (`foundation/authorization-proofs.md` L77-L77) | verified | P-AUTHZ-PROOF-PRODUCE-01, P-AUTHZ-PROOF-EXACT-01 |  |
| `foundation/authorization-proofs.md#producing-a-proof@L78-L78/10` | STRUCTURAL | stores or transmits only the 104-byte `MarmotAuthorizationProof` in the owning carrier. (`foundation/authorization-proofs.md` L78-L78) | uncovered |  |  |
| `foundation/authorization-proofs.md#producing-a-proof@L80-L80/1` | SHOULD | A signer SHOULD display the event kind, content, timestamp, and relevant tags to the user. (`foundation/authorization-proofs.md` L80-L80) | out-of-scope (Signer user-interface confirmation/display recommendation.) |  |  |
| `foundation/authorization-proofs.md#producing-a-proof@L80-L81/2` | SHOULD | A signer SHOULD warn or require explicit confirmation when the requested timestamp is implausibly far from its local current time. (`foundation/authorization-proofs.md` L80-L81) | out-of-scope (Signer user-interface confirmation/display recommendation.) |  |  |
| `foundation/authorization-proofs.md#producing-a-proof@L84-L87/3` | MUST | Before extracting the common envelope, the producer MUST verify that the returned `pubkey`, `created_at`, `kind`, `tags`, and `content` exactly equal the requested values, that the returned event id equals the NIP-01 event id recomputed from those values, and that the signature verifies for that event id and public key. (`foundation/authorization-proofs.md` L84-L87) | verified | P-AUTHZ-PROOF-PRODUCE-01 |  |
| `foundation/authorization-proofs.md#producing-a-proof@L87-L88/4` | MUST NOT | The producer MUST NOT accept an external signer's substitutions, additional tags, alternate content, or stale response. (`foundation/authorization-proofs.md` L87-L88) | verified | P-AUTHZ-PROOF-EXACT-01 |  |
| `foundation/authorization-proofs.md#proof-class-event@L39-L39/1` | MUST | The owning proof-class document MUST define: (`foundation/authorization-proofs.md` L39-L39) | out-of-scope (Requirement on proof-class document authors to define envelope fields.) |  |  |
| `foundation/authorization-proofs.md#proof-class-event@L49-L49/2` | MUST | Different authority classes MUST use different Nostr event kinds. (`foundation/authorization-proofs.md` L49-L49) | tested |  | obligation-foundation_authorization-proofs_md-proof-class-event-L49-L49_2-1, obligation-foundation_authorization-proofs_md-proof-class-event-L49-L49_2-2 |
| `foundation/authorization-proofs.md#proof-class-event@L49-L50/3` | MUST NOT | A proof event kind MUST NOT be reused merely because two proofs share the common envelope or happen to bind some of the same values. (`foundation/authorization-proofs.md` L49-L50) | tested |  | obligation-foundation_authorization-proofs_md-proof-class-event-L49-L50_3-1, obligation-foundation_authorization-proofs_md-proof-class-event-L49-L50_3-2 |
| `foundation/authorization-proofs.md#proof-class-event@L53-L54/4` | MUST | Tag order, tag name, tag arity, tag value, content, kind, public key, and timestamp are all signed and MUST match exactly. (`foundation/authorization-proofs.md` L53-L54) | tested |  | obligation-foundation_authorization-proofs_md-proof-class-event-L53-L54_4-1, obligation-foundation_authorization-proofs_md-proof-class-event-L53-L54_4-2 |
| `foundation/authorization-proofs.md#validating-a-proof@L104-L105/1` | MUST NOT | Protocol validity MUST NOT depend on comparing `created_at` with a receiver's local wall clock unless the owning proof class explicitly defines a bounded-time rule and a deterministic evaluation point. (`foundation/authorization-proofs.md` L104-L105) | verified | P-AUTHZ-PROOF-CLOCK-01 |  |
| `foundation/authorization-proofs.md#validating-a-proof@L94-L94/4` | STRUCTURAL | decodes exactly one 104-byte `MarmotAuthorizationProof`, rejecting truncation or trailing bytes; (`foundation/authorization-proofs.md` L94-L94) | uncovered |  |  |
| `foundation/authorization-proofs.md#validating-a-proof@L95-L95/2` | DECLARATIVE | rejects a `signer_pubkey` that is not a valid x-only secp256k1 public key; (`foundation/authorization-proofs.md` L95-L95) | verified | P-AUTHZ-PROOF-KEY-01 |  |
| `foundation/authorization-proofs.md#validating-a-proof@L96-L96/3` | DECLARATIVE | rejects a `created_at` equal to zero or greater than `2^53 - 1`; (`foundation/authorization-proofs.md` L96-L96) | verified | P-AUTHZ-PROOF-TIME-01 |  |
| `foundation/authorization-proofs.md#validating-a-proof@L97-L97/5` | STRUCTURAL | reconstructs the exact proof event from the envelope and the owning proof context; (`foundation/authorization-proofs.md` L97-L97) | uncovered |  |  |
| `foundation/authorization-proofs.md#validating-a-proof@L98-L98/6` | STRUCTURAL | computes the NIP-01 event id; and (`foundation/authorization-proofs.md` L98-L98) | uncovered |  |  |
| `foundation/authorization-proofs.md#validating-a-proof@L99-L99/7` | STRUCTURAL | verifies `signature` as a BIP-340 signature of that 32-byte event id under `signer_pubkey`. (`foundation/authorization-proofs.md` L99-L99) | uncovered |  |  |
| `foundation/authorization-proofs.md#versioning@L112-L113/1` | MUST | The owning construction MUST allocate a new component id or other carrier version and, when the event schema or authority class changes, a new event kind. (`foundation/authorization-proofs.md` L112-L113) | out-of-scope (Versioning/design rule for owning proof-class constructions and documents.) |  |  |
| `foundation/authorization-proofs.md#versioning@L115-L115/2` | MUST NOT | A newer proof class MUST NOT reinterpret or silently fall back to an older proof's carrier bytes. (`foundation/authorization-proofs.md` L115-L115) | tested |  | obligation-foundation_authorization-proofs_md-versioning-L115-L115_2-1, obligation-foundation_authorization-proofs_md-versioning-L115-L115_2-2 |

## Properties and cited sentences side by side

### P-AUTHZ-PROOF-CLOCK-01 — Proof validity does not depend on receiver wall clock without a bounded-time rule

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/authz.qnt`; property module: `properties/authz_properties.qnt`; predicate: `P_AUTHZ_PROOF_CLOCK_01`.
- Formal statement: For any proof class without an explicit bounded-time rule and deterministic evaluation point, envelope acceptance equals signer-key validity, timestamp range, and signature validity, independent of the receiver's local wall clock (foundation/authorization-proofs.md L104-L105).
- Expected falsification / finding: An otherwise valid proof envelope is rejected or accepted based on comparison of created_at with the receiver's local wall clock when no owning class defines a bounded-time rule and deterministic evaluation point.
- Bounds/abstraction: `{"constants":{"Accounts":4,"MaxSafeTimestamp":9007199254740991},"soundness_note":"Proof production and validation are symbolic envelope/clock records; cryptographic primitives, serialization and wall-clock implementation are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/authorization-proofs.md#validating-a-proof@L104-L105/1` (foundation/authorization-proofs.md L104-L105, disposition `verified`, status `normative`): "Protocol validity MUST NOT depend on comparing `created_at` with a receiver's local wall clock unless the owning proof class explicitly defines a bounded-time rule and a deterministic evaluation point."

### P-AUTHZ-PROOF-EXACT-01 — Proof producer rejects substitutions, extra tags, alternate content and stale responses

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/authz.qnt`; property module: `properties/authz_properties.qnt`; predicate: `P_AUTHZ_PROOF_EXACT_01`.
- Formal statement: A produced authorization proof is accepted only when there is no substituted field, no additional tag, exact content, and the signer response is not stale; each such violation is rejected (foundation/authorization-proofs.md L87-L88).
- Expected falsification / finding: A substituted field, additional tag, alternate content or stale signer response is accepted.
- Bounds/abstraction: `{"constants":{"Accounts":4,"MaxSafeTimestamp":9007199254740991},"soundness_note":"Exactness and staleness are symbolic response flags; tag arrays, content strings and wall-clock stale detection are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/authorization-proofs.md#producing-a-proof@L77-L77/9` (foundation/authorization-proofs.md L77-L77, disposition `verified`, status `normative`): "validates the returned event exactly as described below; and"
  - `foundation/authorization-proofs.md#producing-a-proof@L87-L88/4` (foundation/authorization-proofs.md L87-L88, disposition `verified`, status `normative`): "The producer MUST NOT accept an external signer's substitutions, additional tags, alternate content, or stale response."

### P-AUTHZ-PROOF-KEY-01 — Proof validation rejects a signer key that is not a valid x-only secp256k1 public key

- Status: `active`; claimed evidence class: `bounded-antecedent-unreached`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/authz.qnt`; property module: `properties/authz_properties.qnt`; predicate: `P_AUTHZ_PROOF_KEY_01`.
- Formal statement: A validated authorization proof is accepted only when its signer_pubkey is a valid x-only secp256k1 public key, and an invalid signer key is rejected (foundation/authorization-proofs.md L95).
- Expected falsification / finding: A proof envelope with an invalid x-only secp256k1 signer public key is accepted.
- Bounds/abstraction: `{"constants":{"Accounts":4,"MaxSafeTimestamp":9007199254740991},"soundness_note":"Key validity is a symbolic boolean; x-only key decoding and BIP-340 verification are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/authorization-proofs.md#validating-a-proof@L95-L95/2` (foundation/authorization-proofs.md L95-L95, disposition `verified`, status `normative`): "rejects a `signer_pubkey` that is not a valid x-only secp256k1 public key;"

### P-AUTHZ-PROOF-PRODUCE-01 — Proof producer verifies exact returned event fields, recomputed id and signature

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/authz.qnt`; property module: `properties/authz_properties.qnt`; predicate: `P_AUTHZ_PROOF_PRODUCE_01`.
- Formal statement: A produced authorization proof is accepted only when returned pubkey/created_at/kind/tags/content exactly equal the request, the NIP-01 event id equals the recomputed id, and the signature verifies; otherwise it is rejected (foundation/authorization-proofs.md L84-L87).
- Expected falsification / finding: The producer extracts an envelope from a signer response whose fields differ, whose event id does not match the recomputed id, or whose signature does not verify.
- Bounds/abstraction: `{"constants":{"Accounts":4,"MaxSafeTimestamp":9007199254740991},"soundness_note":"Response equality, NIP-01 id and signature checks are symbolic booleans; canonical serialization and signature primitives are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/authorization-proofs.md#producing-a-proof@L77-L77/9` (foundation/authorization-proofs.md L77-L77, disposition `verified`, status `normative`): "validates the returned event exactly as described below; and"
  - `foundation/authorization-proofs.md#producing-a-proof@L84-L87/3` (foundation/authorization-proofs.md L84-L87, disposition `verified`, status `normative`): "Before extracting the common envelope, the producer MUST verify that the returned `pubkey`, `created_at`, `kind`, `tags`, and `content` exactly equal the requested values, that the returned event id equals the NIP-01 event id recomputed from those values, and that the signature verifies for that event id and public key."

### P-AUTHZ-PROOF-TIME-01 — Proof validation rejects created_at zero or greater than 2^53 - 1

- Status: `active`; claimed evidence class: `bounded-antecedent-unreached`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/authz.qnt`; property module: `properties/authz_properties.qnt`; predicate: `P_AUTHZ_PROOF_TIME_01`.
- Formal statement: A validated authorization proof is accepted only when 1 <= created_at <= 9007199254740991; created_at equal to zero or greater than 2^53 - 1 is rejected (foundation/authorization-proofs.md L96).
- Expected falsification / finding: A proof envelope with created_at equal to zero or greater than 2^53 - 1 is accepted.
- Bounds/abstraction: `{"constants":{"Accounts":4,"MaxSafeTimestamp":9007199254740991},"soundness_note":"Timestamp range is checked over symbolic integer values including both boundaries; 64-bit envelope encoding is abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/authorization-proofs.md#validating-a-proof@L96-L96/3` (foundation/authorization-proofs.md L96-L96, disposition `verified`, status `normative`): "rejects a `created_at` equal to zero or greater than `2^53 - 1`;"

## Models

- `protocol/authz.qnt` — properties: P-AUTHZ-PROOF-CLOCK-01, P-AUTHZ-PROOF-EXACT-01, P-AUTHZ-PROOF-KEY-01, P-AUTHZ-PROOF-PRODUCE-01, P-AUTHZ-PROOF-TIME-01; evidence classes: bounded-antecedent-unreached, model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Security claim `SEC-AUTHZ-CLASS-DOMAIN` (status `active`, disposition `tamarin`, citation `foundation/authorization-proofs.md L39-L67`): Different authority classes must use different Nostr event kinds and a proof event kind must not be reused merely for shared envelopes or values; tag order, tag name, tag arity, tag value, content, kind, public key and timestamp are all signed and must match exactly.
- Security claim `SEC-AUTHZ-ENABLED-CLASS` (status `active`, disposition `tamarin`, citation `foundation/authorization-proofs.md L94-L102`): The verifier applies the owning proof class's signer-authorization, binding, freshness, replay and carrier rules after signature verification, and accepts only a proof class enabled for that account and key.
- Security claim `SEC-AUTHZ-EXTERNAL-SIGNER` (status `active`, disposition `out-of-scope`, citation `foundation/authorization-proofs.md L84-L88`): A producer using an external Nostr signer must verify that the returned pubkey, created_at, kind, tags and content exactly equal the requested values, that the event id equals the recomputed NIP-01 event id, and that the signature verifies under the public key; substitutions, extra tags, alternate content or stale responses must not be accepted.
- Security claim `SEC-AUTHZ-TIME-CLOCK` (status `active`, disposition `out-of-scope`, citation `foundation/authorization-proofs.md L34-L35`): created_at is constrained to 1..2^53-1; protocol validity must not depend on comparing created_at with a receiver's wall clock unless the owning proof class defines a bounded-time rule and deterministic evaluation point, and a proof does not expire merely because its timestamp is old.
- Security claim `SEC-AUTHZ-UNFORGE` (status `active`, disposition `tamarin`, citation `foundation/authorization-proofs.md L16-L102`): An accepted MarmotAuthorizationProof requires a BIP-340 signature under a valid x-only signer_pubkey over the NIP-01 event id reconstructed from the exact 104-byte envelope and the owning proof context, binding signer_pubkey, created_at, kind, tags and content exactly; a cryptographically valid envelope is not sufficient unless the proof class's signer-authorization, binding, freshness, replay and carrier rules also pass.
- Security claim `SEC-AUTHZ-VERSIONING` (status `active`, disposition `out-of-scope`, citation `foundation/authorization-proofs.md L109-L115`): Changing the common envelope, event kind, ordered tags, content, encoding, signed bindings, signer authority or validation semantics requires a new component id/carrier version and, where schema or authority changes, a new event kind; a newer proof class must not reinterpret or silently fall back to older proof carrier bytes.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
