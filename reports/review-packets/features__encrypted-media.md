# Independent review packet — features/encrypted-media.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 29; out-of-scope: 5, tested: 9, verified: 15.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `features/encrypted-media.md#current-version@L25-L25/1` | MUST | New media references MUST use `encrypted-media-v2`. (`features/encrypted-media.md` L25-L25) | tested |  | obligation-features_encrypted-media_md-current-version-L25-L25_1-1, obligation-features_encrypted-media_md-current-version-L25-L25_1-2 |
| `features/encrypted-media.md#current-version@L25-L27/2` | MUST NOT | A legacy v1 reference is processed only under the frozen [v1 profile](./encrypted-media-v1.md) when the client supports it; a receiver MUST NOT reinterpret another version as v2. (`features/encrypted-media.md` L25-L27) | tested |  | obligation-features_encrypted-media_md-current-version-L25-L27_2-1, obligation-features_encrypted-media_md-current-version-L25-L27_2-2, obligation-features_encrypted-media_md-current-version-L25-L27_2-3 |
| `features/encrypted-media.md#encryption@L134-L135/1` | MUST | For every encryption operation, the producer MUST sample a fresh, independent, uniformly random 12-byte nonce with a cryptographically secure random generator and MUST NOT knowingly reuse a nonce with the same `file_key`. (`features/encrypted-media.md` L134-L135) | verified | P-EM-NONCE-01 |  |
| `features/encrypted-media.md#encryption@L134-L135/1.2` | MUST NOT | For every encryption operation, the producer MUST sample a fresh, independent, uniformly random 12-byte nonce with a cryptographically secure random generator and MUST NOT knowingly reuse a nonce with the same `file_key`. (`features/encrypted-media.md` L134-L135) | verified | P-EM-NONCE-01 |  |
| `features/encrypted-media.md#filename-profile@L91-L91/1` | MUST | Its value MUST be valid UTF-8, contain 1..255 bytes, and contain no U+0000 character. (`features/encrypted-media.md` L91-L91) | tested |  | obligation-features_encrypted-media_md-filename-profile-L91-L91_1-1, obligation-features_encrypted-media_md-filename-profile-L91-L91_1-2, obligation-features_encrypted-media_md-filename-profile-L91-L91_1-3, obligation-features_encrypted-media_md-filename-profile-L91-L91_1-4, obligation-features_encrypted-media_md-filename-profile-L91-L91_1-5 |
| `features/encrypted-media.md#filename-profile@L92-L92/2` | MUST NOT | Its UTF-8 bytes are preserved exactly; senders and receivers MUST NOT normalize or case-fold it. (`features/encrypted-media.md` L92-L92) | tested |  | obligation-features_encrypted-media_md-filename-profile-L92-L92_2-1, obligation-features_encrypted-media_md-filename-profile-L92-L92_2-2, obligation-features_encrypted-media_md-filename-profile-L92-L92_2-3 |
| `features/encrypted-media.md#key-derivation@L114-L114/1` | MUST NOT | Clients MUST NOT publish, transmit, log, or expose it in diagnostics. (`features/encrypted-media.md` L114-L114) | verified | P-EM-SECRET-HANDLING-01 |  |
| `features/encrypted-media.md#key-derivation@L114-L115/2` | MUST NOT | A `file_key` is key material too: clients MUST NOT log it or expose it in diagnostics. (`features/encrypted-media.md` L114-L115) | verified | P-EM-SECRET-HANDLING-01 |  |
| `features/encrypted-media.md#key-derivation@L115-L117/3` | MAY | A client MAY send a `file_key`, never `media_secret`, to the devices of its own account in a history bundle ([account-sync.md](./account-sync.md), "History bundles"), so a device that joined after the epoch can open that one file; it MUST NOT send it anywhere else. (`features/encrypted-media.md` L115-L117) | verified | P-EM-SECRET-HANDLING-01 |  |
| `features/encrypted-media.md#key-derivation@L115-L117/3.2` | MUST NOT | A client MAY send a `file_key`, never `media_secret`, to the devices of its own account in a history bundle ([account-sync.md](./account-sync.md), "History bundles"), so a device that joined after the epoch can open that one file; it MUST NOT send it anywhere else. (`features/encrypted-media.md` L115-L117) | verified | P-EM-SECRET-HANDLING-01 |  |
| `features/encrypted-media.md#key-derivation@L117-L118/4` | SHOULD | Clients SHOULD protect cached source-epoch media secrets at rest with confidentiality controls appropriate to the platform. (`features/encrypted-media.md` L117-L118) | out-of-scope (Platform-appropriate at-rest protection guidance for cached media secrets.) |  |  |
| `features/encrypted-media.md#key-derivation@L119-L120/5` | SHOULD | Clients SHOULD retain recent epoch media secrets long enough to decrypt delayed media references according to local retention policy. (`features/encrypted-media.md` L119-L120) | out-of-scope (Local retention-policy guidance for caching recent epoch media secrets.) |  |  |
| `features/encrypted-media.md#locator-kinds@L59-L60/1` | SHOULD | Clients SHOULD verify that any content hash encoded in the locator URL matches `ciphertext_sha256`. (`features/encrypted-media.md` L59-L60) | verified | P-EM-LOCATOR-HASH-01 |  |
| `features/encrypted-media.md#locator-kinds@L62-L63/2` | MAY | A client MAY try explicit locators first, then construct backend-specific fallback fetch URLs from the default endpoints and `ciphertext_sha256`. (`features/encrypted-media.md` L62-L63) | out-of-scope (Optional client fetch strategy (explicit locators then fallback URLs).) |  |  |
| `features/encrypted-media.md#locator-kinds@L77-L78/3` | DECLARATIVE | Additional locator kinds require component policy support and backend-specific upload/fetch rules. (`features/encrypted-media.md` L77-L78) | out-of-scope (Guidance for future locator kinds and component policy support.) |  |  |
| `features/encrypted-media.md#media-type-canonicalization@L82-L83/1` | MUST | Before using the MIME type in key derivation or AAD, senders and receivers MUST apply the shared Marmot media-type algorithm in [../foundation/canonical-encoding.md](../foundation/canonical-encoding.md) ("Media type canonicalization"). (`features/encrypted-media.md` L82-L83) | tested |  | obligation-features_encrypted-media_md-media-type-canonicalization-L82-L83_1-1, obligation-features_encrypted-media_md-media-type-canonicalization-L82-L83_1-2 |
| `features/encrypted-media.md#media-type-canonicalization@L84-L85/3` | DECLARATIVE | A receiver applies the algorithm to the stored `m` value and rejects the reference unless the result is byte-for-byte equal to the stored bytes. (`features/encrypted-media.md` L84-L85) | tested |  | obligation-features_encrypted-media_md-media-type-canonicalization-L84-L85_3-1, obligation-features_encrypted-media_md-media-type-canonicalization-L84-L85_3-2 |
| `features/encrypted-media.md#media-type-canonicalization@L85-L87/2` | MUST NOT | Only those verified stored bytes are the `media_type` input below; a receiver MUST NOT silently normalize a non-canonical `m` value for key derivation or AAD. (`features/encrypted-media.md` L85-L87) | tested |  | obligation-features_encrypted-media_md-media-type-canonicalization-L85-L87_2-1, obligation-features_encrypted-media_md-media-type-canonicalization-L85-L87_2-2 |
| `features/encrypted-media.md#message-shape@L35-L35/1` | MAY | - a message MAY contain multiple `imeta` tags. (`features/encrypted-media.md` L35-L35) | verified | P-EM-MULTI-ATTACHMENT-01 |  |
| `features/encrypted-media.md#message-shape@L50-L50/2` | DECLARATIVE | `blurhash` is invalid in `encrypted-media-v2`. (`features/encrypted-media.md` L50-L50) | tested |  | obligation-features_encrypted-media_md-message-shape-L50-L50_2-1, obligation-features_encrypted-media_md-message-shape-L50-L50_2-2 |
| `features/encrypted-media.md#migration@L193-L194/1` | MUST NOT | Current-profile senders MUST NOT create v1 references. (`features/encrypted-media.md` L193-L194) | tested |  | obligation-features_encrypted-media_md-migration-L193-L194_1-1, obligation-features_encrypted-media_md-migration-L193-L194_1-2 |
| `features/encrypted-media.md#migration@L197-L198/2` | MAY | A client MAY retain legacy rendering support, but v1 support is not required for a newly created v2-only group. (`features/encrypted-media.md` L197-L198) | out-of-scope (Permissive local legacy rendering support.) |  |  |
| `features/encrypted-media.md#validation@L146-L147/1` | MUST | A receiver MUST reject an encrypted media reference when its authenticated fields are malformed or it fails a reference-level locator rule below. (`features/encrypted-media.md` L146-L147) | verified | P-EM-VALIDATION-01 |  |
| `features/encrypted-media.md#validation@L147-L147/2` | MUST | A receiver MUST reject a reference if: (`features/encrypted-media.md` L147-L147) | verified | P-EM-VALIDATION-01 |  |
| `features/encrypted-media.md#validation@L159-L161/3` | MUST | A receiver MUST reject a duplicate rather than picking a first or last occurrence, because `m`, `filename`, and `plaintext_sha256` feed the `file_key` derivation and the AEAD AAD: a first-wins decoder and a last-wins decoder would otherwise derive different keys for the same authenticated tag (`features/encrypted-media.md` L159-L161) | verified | P-EM-VALIDATION-01 |  |
| `features/encrypted-media.md#validation@L166-L167/4` | MUST NOT | It MUST NOT invalidate or drop the carrying app payload, its caption, or any other valid attachment. (`features/encrypted-media.md` L166-L167) | verified | P-EM-VALIDATION-01 |  |
| `features/encrypted-media.md#validation@L169-L171/5` | MUST NOT | Any of the following makes that attachment unavailable and MUST NOT retroactively invalidate the reference or its carrying app payload: (`features/encrypted-media.md` L169-L171) | verified | P-EM-FETCH-AVAILABILITY-01 |  |
| `features/encrypted-media.md#validation@L181-L182/6` | MUST NOT | An out-of-policy or unsupported locator MUST NOT invalidate the media reference and MUST NOT invalidate or drop the containing message. (`features/encrypted-media.md` L181-L182) | verified | P-EM-FETCH-AVAILABILITY-01 |  |
| `features/encrypted-media.md#validation@L181-L182/6.2` | MUST NOT | An out-of-policy or unsupported locator MUST NOT invalidate the media reference and MUST NOT invalidate or drop the containing message. (`features/encrypted-media.md` L181-L182) | verified | P-EM-FETCH-AVAILABILITY-01 |  |

## Properties and cited sentences side by side

### P-EM-FETCH-AVAILABILITY-01 — Encrypted media fetch availability does not invalidate valid references

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/encrypted_media.qnt`; property module: `properties/encrypted_media_properties.qnt`; predicate: `P_EM_FETCH_AVAILABILITY_01`.
- Formal statement: Fetch, ciphertext-hash, decryption, plaintext-hash or application-policy failures make the attachment unavailable without retroactively invalidating the reference or carrying payload; an out-of-policy or unsupported locator MUST NOT invalidate the reference or drop the containing message (encrypted-media.md L169-L171/5, L181-L182/6, L181-L182/6.2).
- Expected falsification / finding: An availability failure or out-of-policy or unsupported locator invalidates the reference or drops the carrying payload or containing message, or a usable attachment is marked unavailable.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; AEAD, key derivation, hash computations, Blossom transport, MLS encodings and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/encrypted-media.md#validation@L169-L171/5` (features/encrypted-media.md L169-L171, disposition `verified`, status `normative`): "Any of the following makes that attachment unavailable and MUST NOT retroactively invalidate the reference or its carrying app payload:"
  - `features/encrypted-media.md#validation@L181-L182/6` (features/encrypted-media.md L181-L182, disposition `verified`, status `normative`): "An out-of-policy or unsupported locator MUST NOT invalidate the media reference and MUST NOT invalidate or drop the containing message."
  - `features/encrypted-media.md#validation@L181-L182/6.2` (features/encrypted-media.md L181-L182, disposition `verified`, status `normative`): "An out-of-policy or unsupported locator MUST NOT invalidate the media reference and MUST NOT invalidate or drop the containing message."

### P-EM-LOCATOR-HASH-01 — Blossom locator URL content hash verification

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/encrypted_media.qnt`; property module: `properties/encrypted_media_properties.qnt`; predicate: `P_EM_LOCATOR_HASH_01`.
- Formal statement: Clients SHOULD verify that any content hash encoded in a blossom-v1 locator URL matches ciphertext_sha256 (encrypted-media.md L59-L60/1).
- Expected falsification / finding: An encoded locator URL content hash that does not match ciphertext_sha256 is not detected as a mismatch.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; AEAD, key derivation, hash computations, Blossom transport, MLS encodings and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/encrypted-media.md#locator-kinds@L59-L60/1` (features/encrypted-media.md L59-L60, disposition `verified`, status `normative`): "Clients SHOULD verify that any content hash encoded in the locator URL matches `ciphertext_sha256`."

### P-EM-MULTI-ATTACHMENT-01 — Encrypted media messages may carry multiple imeta attachments

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/encrypted_media.qnt`; property module: `properties/encrypted_media_properties.qnt`; predicate: `P_EM_MULTI_ATTACHMENT_01`.
- Formal statement: Media messages are regular kind-9 chat app events; each attachment is one ordered imeta tag; a message MAY contain multiple imeta tags (encrypted-media.md L31, L34, L35).
- Expected falsification / finding: A kind-9 media message with multiple imeta tags is rejected or a non-kind-9 message is treated as a media message.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; AEAD, key derivation, hash computations, Blossom transport, MLS encodings and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/encrypted-media.md#message-shape@L35-L35/1` (features/encrypted-media.md L35-L35, disposition `verified`, status `normative`): "- a message MAY contain multiple `imeta` tags."

### P-EM-NONCE-01 — Encrypted media fresh 12-byte nonce generation without reuse

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/encrypted_media.qnt`; property module: `properties/encrypted_media_properties.qnt`; predicate: `P_EM_NONCE_01`.
- Formal statement: For every encryption operation the producer MUST sample a fresh, independent, uniformly random 12-byte nonce with a CSPRNG and MUST NOT knowingly reuse a nonce with the same file_key (encrypted-media.md L134-L135/1, L134-L135/1.2).
- Expected falsification / finding: An encryption operation uses a non-fresh, non-uniform, wrong-length or reused nonce and is judged compliant.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; AEAD, key derivation, hash computations, Blossom transport, MLS encodings and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/encrypted-media.md#encryption@L134-L135/1` (features/encrypted-media.md L134-L135, disposition `verified`, status `normative`): "For every encryption operation, the producer MUST sample a fresh, independent, uniformly random 12-byte nonce with a cryptographically secure random generator and MUST NOT knowingly reuse a nonce with the same `file_key`."
  - `features/encrypted-media.md#encryption@L134-L135/1.2` (features/encrypted-media.md L134-L135, disposition `verified`, status `normative`): "For every encryption operation, the producer MUST sample a fresh, independent, uniformly random 12-byte nonce with a cryptographically secure random generator and MUST NOT knowingly reuse a nonce with the same `file_key`."

### P-EM-SECRET-HANDLING-01 — Encrypted media key-material secrecy and own-history export

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/encrypted_media.qnt`; property module: `properties/encrypted_media_properties.qnt`; predicate: `P_EM_SECRET_HANDLING_01`.
- Formal statement: media_secret MUST NOT be published, transmitted, logged or exposed in diagnostics; file_key MUST NOT be logged or exposed; a client MAY send file_key, never media_secret, only to its own account's devices in a history bundle and nowhere else (encrypted-media.md L114/1, L114-L115/2, L115-L117/3, L115-L117/3.2).
- Expected falsification / finding: media_secret is transmitted or exposed, a file_key is logged, exposed or sent outside own-account history bundles, or media_secret is exported.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; AEAD, key derivation, hash computations, Blossom transport, MLS encodings and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/encrypted-media.md#key-derivation@L114-L114/1` (features/encrypted-media.md L114-L114, disposition `verified`, status `normative`): "Clients MUST NOT publish, transmit, log, or expose it in diagnostics."
  - `features/encrypted-media.md#key-derivation@L114-L115/2` (features/encrypted-media.md L114-L115, disposition `verified`, status `normative`): "A `file_key` is key material too: clients MUST NOT log it or expose it in diagnostics."
  - `features/encrypted-media.md#key-derivation@L115-L117/3` (features/encrypted-media.md L115-L117, disposition `verified`, status `normative`): "A client MAY send a `file_key`, never `media_secret`, to the devices of its own account in a history bundle ([account-sync.md](./account-sync.md), "History bundles"), so a device that joined after the epoch can open that one file; it MUST NOT send it anywhere else."
  - `features/encrypted-media.md#key-derivation@L115-L117/3.2` (features/encrypted-media.md L115-L117, disposition `verified`, status `normative`): "A client MAY send a `file_key`, never `media_secret`, to the devices of its own account in a history bundle ([account-sync.md](./account-sync.md), "History bundles"), so a device that joined after the epoch can open that one file; it MUST NOT send it anywhere else."

### P-EM-VALIDATION-01 — Encrypted media reference validation and attachment-local rejection

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/encrypted_media.qnt`; property module: `properties/encrypted_media_properties.qnt`; predicate: `P_EM_VALIDATION_01`.
- Formal statement: A receiver MUST reject an encrypted media reference when authenticated fields are malformed or it fails a reference-level locator rule, MUST reject a duplicate single-occurrence field, and rejection MUST NOT invalidate or drop the carrying payload, its caption or other valid attachments (encrypted-media.md L146-L147/1, L147-L147/2, L159-L161/3, L166-L167/4).
- Expected falsification / finding: A malformed, locator-failing, missing-field or duplicate-field reference is accepted, or rejection drops the carrying payload, caption or other attachment.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; AEAD, key derivation, hash computations, Blossom transport, MLS encodings and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/encrypted-media.md#validation@L146-L147/1` (features/encrypted-media.md L146-L147, disposition `verified`, status `normative`): "A receiver MUST reject an encrypted media reference when its authenticated fields are malformed or it fails a reference-level locator rule below."
  - `features/encrypted-media.md#validation@L147-L147/2` (features/encrypted-media.md L147-L147, disposition `verified`, status `normative`): "A receiver MUST reject a reference if:"
  - `features/encrypted-media.md#validation@L159-L161/3` (features/encrypted-media.md L159-L161, disposition `verified`, status `normative`): "A receiver MUST reject a duplicate rather than picking a first or last occurrence, because `m`, `filename`, and `plaintext_sha256` feed the `file_key` derivation and the AEAD AAD: a first-wins decoder and a last-wins decoder would otherwise derive different keys for the same authenticated tag"
  - `features/encrypted-media.md#validation@L166-L167/4` (features/encrypted-media.md L166-L167, disposition `verified`, status `normative`): "It MUST NOT invalidate or drop the carrying app payload, its caption, or any other valid attachment."

## Models

- `protocol/encrypted_media.qnt` — properties: P-EM-FETCH-AVAILABILITY-01, P-EM-LOCATOR-HASH-01, P-EM-MULTI-ATTACHMENT-01, P-EM-NONCE-01, P-EM-SECRET-HANDLING-01, P-EM-VALIDATION-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Security claim `SEC-EM-AEAD-INTEGRITY` (status `active`, disposition `inherit-mls`, citation `features/encrypted-media.md L122-L142`): encrypted-media-v2 encrypts blobs with ChaCha20-Poly1305 under file_key with a fresh random 12-byte nonce and AAD binding the version, plaintext_sha256, canonical media type and filename; plaintext_sha256 identifies the plaintext and ciphertext_sha256 the preferred ciphertext content id.
- Security claim `SEC-EM-KEY-SECRECY` (status `active`, disposition `inherit-mls`, citation `features/encrypted-media.md L94-L120`): encrypted-media-v2 derives media_secret from MLS-Exporter("marmot", "encrypted-media", 32) at the message source epoch and file_key with HKDF-SHA256; media_secret and file_key are key material that clients MUST NOT publish, transmit, log or expose in diagnostics (a file_key may only be shared with the account's own devices in a history bundle).
- Security claim `SEC-EM-VALIDATION` (status `active`, disposition `out-of-scope`, citation `features/encrypted-media.md L144-L188`): A receiver MUST reject a malformed media reference (bad version, missing/duplicate fields, non-canonical MIME type, non-URL or wrong-scheme locator, invalid hashes/nonce, blurhash) attachment-locally without dropping the carrying app payload or other attachments; fetch failure, decryption failure or out-of-policy locator kinds make an attachment unavailable without invalidating the reference.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
