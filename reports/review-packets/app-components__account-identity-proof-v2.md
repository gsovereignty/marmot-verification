# Independent review packet — app-components/account-identity-proof-v2.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 35; out-of-scope: 1, tested: 4, verified: 30.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/account-identity-proof-v2.md#lifecycle-authorization-and-removal@L108-L109/1` | MUST NOT | It is not GroupContext state and MUST NOT be created, replaced, or removed with `AppDataUpdate`. (`app-components/account-identity-proof-v2.md` L108-L109) | verified | P-AIP-ORIGIN-01 |  |
| `app-components/account-identity-proof-v2.md#lifecycle-authorization-and-removal@L116-L116/2` | MUST | The replacement leaf's `BasicCredential.identity` MUST equal the member's prior account identity. (`app-components/account-identity-proof-v2.md` L116-L116) | verified | P-AIP-REPLACEMENT-01 |  |
| `app-components/account-identity-proof-v2.md#lifecycle-authorization-and-removal@L116-L117/3` | MUST | It MUST contain a valid proof for the replacement leaf signature key and other signed inputs whenever `0x8009` is carried or required. (`app-components/account-identity-proof-v2.md` L116-L117) | verified | P-AIP-REPLACEMENT-01 |  |
| `app-components/account-identity-proof-v2.md#lifecycle-authorization-and-removal@L121-L122/4` | MUST NOT | While the group requires `0x8009`, component id `0x8009` and its data MUST NOT be removed from a non-blank Marmot member leaf; the data disappears only when the member leaf itself is removed from the tree. (`app-components/account-identity-proof-v2.md` L121-L122) | verified | P-AIP-REPLACEMENT-01 |  |
| `app-components/account-identity-proof-v2.md#lifecycle-authorization-and-removal@L122-L125/5` | DECLARATIVE | Dropping `0x8009` from `GroupContext` `app_components` once `0x8011` is required in the resulting epoch ([account-identity-proof-v3.md](./account-identity-proof-v3.md)) is an explicit exception to the general non-removal rule in [./README.md#enabling-a-component-in-an-existing-group](./README.md#enabling-a-component-in-an-existing-group). (`app-components/account-identity-proof-v2.md` L122-L125) | verified | P-AIP-REPLACEMENT-01 |  |
| `app-components/account-identity-proof-v2.md#migration-from-v1@L196-L197/1` | MUST NOT | The v1 extension is not part of the current Marmot profile and MUST NOT be accepted as a substitute for component id `0x8009`. (`app-components/account-identity-proof-v2.md` L196-L197) | verified | P-AIP-V1-MIGRATION-01 |  |
| `app-components/account-identity-proof-v2.md#migration-from-v1@L201-L201/3` | DECLARATIVE | - rejects a v1-only KeyPackage or LeafNode; (`app-components/account-identity-proof-v2.md` L201-L201) | verified | P-AIP-V1-MIGRATION-01 |  |
| `app-components/account-identity-proof-v2.md#migration-from-v1@L203-L203/4` | DECLARATIVE | - does not require or emit extension type `0xf2f1` for a v2 group; and (`app-components/account-identity-proof-v2.md` L203-L203) | verified | P-AIP-V1-MIGRATION-01 |  |
| `app-components/account-identity-proof-v2.md#migration-from-v1@L204-L204/5` | DECLARATIVE | - treats a group that still requires `0xf2f1` but does not require `0x8009` as a legacy group outside this profile. (`app-components/account-identity-proof-v2.md` L204-L204) | verified | P-AIP-V1-MIGRATION-01 |  |
| `app-components/account-identity-proof-v2.md#migration-from-v1@L206-L207/2` | MUST NOT | It MUST NOT weaken the v2 proof or create a state in which some current member leaves use only v1. (`app-components/account-identity-proof-v2.md` L206-L207) | verified | P-AIP-V1-MIGRATION-01 |  |
| `app-components/account-identity-proof-v2.md#negotiation-and-presence@L100-L102/4` | MUST | Every Marmot GroupContext MUST require component id `0x8009` in its `app_components` required-component list unless the group instead requires `marmot.member.account-identity-proof.v3` (`0x8011`, [account-identity-proof-v3.md](./account-identity-proof-v3.md)) without `0x8009`. (`app-components/account-identity-proof-v2.md` L100-L102) | verified | P-AIP-GROUPCONTEXT-01 |  |
| `app-components/account-identity-proof-v2.md#negotiation-and-presence@L103-L104/5` | MAY | In a group requiring `0x8011` without `0x8009`, replacement member leaves MAY advertise `0x8009` in their `app_components` support list while omitting the `0x8009` component data entry. (`app-components/account-identity-proof-v2.md` L103-L104) | verified | P-AIP-GROUPCONTEXT-01 |  |
| `app-components/account-identity-proof-v2.md#negotiation-and-presence@L92-L93/1` | MUST | Every Marmot KeyPackage MUST advertise `0x8009` in its embedded LeafNode's `app_components` support list and carry exactly one valid `0x8009` proof in that leaf's dictionary. (`app-components/account-identity-proof-v2.md` L92-L93) | verified | P-AIP-KEYPACKAGE-01 |  |
| `app-components/account-identity-proof-v2.md#negotiation-and-presence@L96-L97/2` | MUST | When validating the tree, every non-blank member leaf MUST meet the same requirements if the group requires `0x8009`. (`app-components/account-identity-proof-v2.md` L96-L97) | verified | P-AIP-TREE-01 |  |
| `app-components/account-identity-proof-v2.md#negotiation-and-presence@L97-L98/3` | MUST NOT | A client MUST NOT infer a KeyPackage from `leaf_node_source = key_package` alone. (`app-components/account-identity-proof-v2.md` L97-L98) | verified | P-AIP-KEYPACKAGE-01 |  |
| `app-components/account-identity-proof-v2.md#placement-cases@L153-L154/1` | DECLARATIVE | Reject the same Add in a Commit activating v3 or in a group already requiring v3. (`app-components/account-identity-proof-v2.md` L153-L154) | verified | P-AIP-OUTER-01 |  |
| `app-components/account-identity-proof-v2.md#placement-cases@L155-L155/2` | DECLARATIVE | Reject the Add even in a v2-only group. (`app-components/account-identity-proof-v2.md` L155-L155) | verified | P-AIP-OUTER-01 |  |
| `app-components/account-identity-proof-v2.md#placement-cases@L156-L157/3` | DECLARATIVE | Reject the Add. (`app-components/account-identity-proof-v2.md` L156-L157) | verified | P-AIP-PLACEMENT-V3-01 |  |
| `app-components/account-identity-proof-v2.md#placement-cases@L157-L157/4` | DECLARATIVE | Reject a replacement with an invalid v2 proof. (`app-components/account-identity-proof-v2.md` L157-L157) | verified | P-AIP-PLACEMENT-V3-01 |  |
| `app-components/account-identity-proof-v2.md#placement-cases@L159-L160/5` | DECLARATIVE | Repeat with an invalid v2 proof on that leaf and reject the tree both times. (`app-components/account-identity-proof-v2.md` L159-L160) | verified | P-AIP-CREATOR-LEAF-01 |  |
| `app-components/account-identity-proof-v2.md#placement-cases@L161-L161/6` | DECLARATIVE | - Reject a Welcome with `0x8009` data in GroupInfo even when every leaf has a valid proof. (`app-components/account-identity-proof-v2.md` L161-L161) | verified | P-AIP-ORIGIN-01 |  |
| `app-components/account-identity-proof-v2.md#production-and-reuse@L77-L78/1` | MUST | `proof.signer_pubkey` MUST be the same 32-byte Nostr account public key carried as the LeafNode `BasicCredential.identity`. (`app-components/account-identity-proof-v2.md` L77-L78) | verified | P-AIP-BINDING-01 |  |
| `app-components/account-identity-proof-v2.md#production-and-reuse@L80-L80/2` | MUST | A producer MUST set `proof.created_at` to its local current Unix time when requesting the account signature. (`app-components/account-identity-proof-v2.md` L80-L80) | out-of-scope (Local clock behavior at proof production; not a protocol-state invariant.) |  |  |
| `app-components/account-identity-proof-v2.md#production-and-reuse@L84-L84/3` | MAY | The same proof MAY be reused only while all signed inputs remain byte-for-byte identical. (`app-components/account-identity-proof-v2.md` L84-L84) | verified | P-AIP-BINDING-01 |  |
| `app-components/account-identity-proof-v2.md#production-and-reuse@L85-L87/4` | MAY | A multi-ciphersuite client MAY retain and reuse independent proofs concurrently across different `(account, ciphersuite, mls_signature_key)` bindings. (`app-components/account-identity-proof-v2.md` L85-L87) | verified | P-AIP-BINDING-01 |  |
| `app-components/account-identity-proof-v2.md#registry@L20-L20/1` | MUST | Producers MUST originate proof data only in the LeafNode. (`app-components/account-identity-proof-v2.md` L20-L20) | verified | P-AIP-ORIGIN-01 |  |
| `app-components/account-identity-proof-v2.md#signing-event@L62-L65/1` | MUST NOT | Its length depends on the ciphersuite's signature scheme (`64` lowercase hex characters for 32-byte Ed25519 under `0x0001` / `0x0807`, or longer fixed lengths for post-quantum schemes such as `2,624` lowercase hex characters for 1,312-byte ML-DSA-44), so implementations MUST NOT hardcode a fixed 32-byte signature key length. (`app-components/account-identity-proof-v2.md` L62-L65) | tested |  | obligation-app-components_account-identity-proof-v2_md-signing-event-L62-L65_1-1, obligation-app-components_account-identity-proof-v2_md-signing-event-L62-L65_1-2, obligation-app-components_account-identity-proof-v2_md-signing-event-L62-L65_1-3, obligation-app-components_account-identity-proof-v2_md-signing-event-L62-L65_1-4 |
| `app-components/account-identity-proof-v2.md#signing-event@L68-L69/2` | MUST | The LeafNode's signature key encoding and signature scheme MUST be valid for that ciphersuite before the event is reconstructed. (`app-components/account-identity-proof-v2.md` L68-L69) | tested |  | obligation-app-components_account-identity-proof-v2_md-signing-event-L68-L69_2-1, obligation-app-components_account-identity-proof-v2_md-signing-event-L68-L69_2-2, obligation-app-components_account-identity-proof-v2_md-signing-event-L68-L69_2-3 |
| `app-components/account-identity-proof-v2.md#signing-event@L71-L71/3` | MUST | The tags MUST appear exactly once and in the order shown. (`app-components/account-identity-proof-v2.md` L71-L71) | tested |  | obligation-app-components_account-identity-proof-v2_md-signing-event-L71-L71_3-1, obligation-app-components_account-identity-proof-v2_md-signing-event-L71-L71_3-2 |
| `app-components/account-identity-proof-v2.md#signing-event@L72-L73/4` | MUST NOT | This event is a signing template and MUST NOT be published to relays. (`app-components/account-identity-proof-v2.md` L72-L73) | tested |  | obligation-app-components_account-identity-proof-v2_md-signing-event-L72-L73_4-1, obligation-app-components_account-identity-proof-v2_md-signing-event-L72-L73_4-2 |
| `app-components/account-identity-proof-v2.md#validation@L129-L130/3` | DECLARATIVE | Reject `0x8009` data in the GroupContext dictionary, GroupInfo, an `AppEphemeral` proposal or a SafeAAD item, and reject any AppDataUpdate targeting `0x8009`. (`app-components/account-identity-proof-v2.md` L129-L130) | verified | P-AIP-ORIGIN-01 |  |
| `app-components/account-identity-proof-v2.md#validation@L132-L132/1` | MUST | When selecting a KeyPackage, a client MUST exclude candidates with `0x8009` in the outer KeyPackage dictionary. (`app-components/account-identity-proof-v2.md` L132-L132) | verified | P-AIP-OUTER-01 |  |
| `app-components/account-identity-proof-v2.md#validation@L135-L135/4` | DECLARATIVE | If v3 is required, reject an outer `0x8009` entry (`invalid_encoding`). (`app-components/account-identity-proof-v2.md` L135-L135) | verified | P-AIP-OUTER-01 |  |
| `app-components/account-identity-proof-v2.md#validation@L135-L136/5` | DECLARATIVE | While only v2 is required, treat that entry as opaque. (`app-components/account-identity-proof-v2.md` L135-L136) | verified | P-AIP-OUTER-01 |  |
| `app-components/account-identity-proof-v2.md#validation@L140-L140/2` | MUST | A client MUST reject the enclosing object if any checked leaf fails these checks: (`app-components/account-identity-proof-v2.md` L140-L140) | verified | P-AIP-LEAFCHECK-01 |  |

## Properties and cited sentences side by side

### P-AIP-BINDING-01 — Account identity proof signer binding, signed-input reuse and concurrent multi-ciphersuite proofs

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_identity_proof.qnt`; property module: `properties/account_identity_proof_properties.qnt`; predicate: `P_AIP_BINDING_01`.
- Formal statement: proof.signer_pubkey equals the LeafNode BasicCredential.identity account key; the same proof MAY be reused only while all signed inputs (account, ciphersuite, signature scheme, MLS signature key) remain byte-for-byte identical; a multi-ciphersuite client MAY retain and reuse independent proofs concurrently across different (account, ciphersuite, mls_signature_key) bindings (account-identity-proof-v2.md L77-L78/1, L84/3, L85-L87/4).
- Expected falsification / finding: Proof reuse is permitted although a signed input differs (ciphersuite), or signer binding / concurrent multi-binding permission is miscomputed.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 11 recorded event branches; BIP-340/NIP-01 cryptography, canonical bytes, ciphersuites, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-identity-proof-v2.md#production-and-reuse@L77-L78/1` (app-components/account-identity-proof-v2.md L77-L78, disposition `verified`, status `normative`): "`proof.signer_pubkey` MUST be the same 32-byte Nostr account public key carried as the LeafNode `BasicCredential.identity`."
  - `app-components/account-identity-proof-v2.md#production-and-reuse@L84-L84/3` (app-components/account-identity-proof-v2.md L84-L84, disposition `verified`, status `normative`): "The same proof MAY be reused only while all signed inputs remain byte-for-byte identical."
  - `app-components/account-identity-proof-v2.md#production-and-reuse@L85-L87/4` (app-components/account-identity-proof-v2.md L85-L87, disposition `verified`, status `normative`): "A multi-ciphersuite client MAY retain and reuse independent proofs concurrently across different `(account, ciphersuite, mls_signature_key)` bindings."

### P-AIP-CREATOR-LEAF-01 — Creator initial leaf with v3 proof and no v2 data accepted at join/reopen/ReInit and invalid-v2 rejection

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_identity_proof.qnt`; property module: `properties/account_identity_proof_properties.qnt`; predicate: `P_AIP_CREATOR_LEAF_01`.
- Formal statement: In a v3-only group a creator's initial leaf with source key_package, a valid v3 proof and no v2 data is accepted at join and on reopen, including after ReInit; repeating with an invalid v2 proof on that leaf rejects the tree both times (account-identity-proof-v2.md L159-L160/5).
- Expected falsification / finding: A valid creator initial leaf with v3 proof and no v2 data is rejected after ReInit.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 11 recorded event branches; BIP-340/NIP-01 cryptography, canonical bytes, ciphersuites, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-identity-proof-v2.md#placement-cases@L159-L160/5` (app-components/account-identity-proof-v2.md L159-L160, disposition `verified`, status `normative`): "Repeat with an invalid v2 proof on that leaf and reject the tree both times."

### P-AIP-GROUPCONTEXT-01 — GroupContext v2/v3 required-component rule and v3 replacement advertisement exception

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_identity_proof.qnt`; property module: `properties/account_identity_proof_properties.qnt`; predicate: `P_AIP_GROUPCONTEXT_01`.
- Formal statement: Every Marmot GroupContext MUST require 0x8009 unless it instead requires 0x8011 without 0x8009, and a support list entry does not substitute for the required data entry; in a group requiring 0x8011 without 0x8009 replacement member leaves MAY advertise 0x8009 while omitting the 0x8009 data entry (account-identity-proof-v2.md L100-L102/4, L103-L104/5).
- Expected falsification / finding: A group requiring neither 0x8009 nor 0x8011 is treated as compliant because a 0x8009 support list entry is present.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 11 recorded event branches; BIP-340/NIP-01 cryptography, canonical bytes, ciphersuites, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-identity-proof-v2.md#negotiation-and-presence@L100-L102/4` (app-components/account-identity-proof-v2.md L100-L102, disposition `verified`, status `normative`): "Every Marmot GroupContext MUST require component id `0x8009` in its `app_components` required-component list unless the group instead requires `marmot.member.account-identity-proof.v3` (`0x8011`, [account-identity-proof-v3.md](./account-identity-proof-v3.md)) without `0x8009`."
  - `app-components/account-identity-proof-v2.md#negotiation-and-presence@L103-L104/5` (app-components/account-identity-proof-v2.md L103-L104, disposition `verified`, status `normative`): "In a group requiring `0x8011` without `0x8009`, replacement member leaves MAY advertise `0x8009` in their `app_components` support list while omitting the `0x8009` component data entry."

### P-AIP-KEYPACKAGE-01 — KeyPackage v2 presence and no inference from leaf_node_source alone

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_identity_proof.qnt`; property module: `properties/account_identity_proof_properties.qnt`; predicate: `P_AIP_KEYPACKAGE_01`.
- Formal statement: Every Marmot KeyPackage advertises 0x8009 in its embedded LeafNode support list and carries exactly one valid 0x8009 proof, enforced on public, private and ReInit KeyPackages and every Add even when the target group requires only v3; a client MUST NOT infer a KeyPackage from leaf_node_source = key_package alone (account-identity-proof-v2.md L92-L93/1, L97-L98/3).
- Expected falsification / finding: An Add to a v3-only group is treated as compliant without the required 0x8009 advertisement, or a creator initial leaf with source key_package and no explicit origin is inferred as a KeyPackage.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 11 recorded event branches; BIP-340/NIP-01 cryptography, canonical bytes, ciphersuites, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-identity-proof-v2.md#negotiation-and-presence@L92-L93/1` (app-components/account-identity-proof-v2.md L92-L93, disposition `verified`, status `normative`): "Every Marmot KeyPackage MUST advertise `0x8009` in its embedded LeafNode's `app_components` support list and carry exactly one valid `0x8009` proof in that leaf's dictionary."
  - `app-components/account-identity-proof-v2.md#negotiation-and-presence@L97-L98/3` (app-components/account-identity-proof-v2.md L97-L98, disposition `verified`, status `normative`): "A client MUST NOT infer a KeyPackage from `leaf_node_source = key_package` alone."

### P-AIP-LEAFCHECK-01 — Checked-leaf validation fields and enclosing-object rejection

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_identity_proof.qnt`; property module: `properties/account_identity_proof_properties.qnt`; predicate: `P_AIP_LEAFCHECK_01`.
- Formal statement: A client rejects the enclosing object if any checked leaf fails the checks: advertises 0x8009 and contains exactly one 0x8009 dictionary entry, the entry contains exactly one valid MarmotAuthorizationProof, signer_pubkey equals the 32-byte BasicCredential.identity and valid x-only secp256k1 key, the event uses the validated ciphersuite, signature scheme and exact MLS signature key, and the event id and BIP-340 signature verify under signer_pubkey (account-identity-proof-v2.md L140/2).
- Expected falsification / finding: A checked leaf with signer_pubkey different from BasicCredential.identity passes leaf validation.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 11 recorded event branches; BIP-340/NIP-01 cryptography, canonical bytes, ciphersuites, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-identity-proof-v2.md#validation@L140-L140/2` (app-components/account-identity-proof-v2.md L140-L140, disposition `verified`, status `normative`): "A client MUST reject the enclosing object if any checked leaf fails these checks:"

### P-AIP-ORIGIN-01 — Account identity proof origin, placement rejection, AppDataUpdate prohibition and Welcome GroupInfo rejection

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_identity_proof.qnt`; property module: `properties/account_identity_proof_properties.qnt`; predicate: `P_AIP_ORIGIN_01`.
- Formal statement: Producers originate proof data only in the LeafNode; the component is not GroupContext state and MUST NOT be created, replaced or removed with AppDataUpdate; receivers reject 0x8009 data in the GroupContext dictionary, GroupInfo, AppEphemeral or SafeAAD and any AppDataUpdate targeting 0x8009, even in a v3-only group; a Welcome with 0x8009 data in GroupInfo is rejected even when every leaf has a valid proof (account-identity-proof-v2.md L20/1, L108-L109/1, L129-L130/3, L161/6).
- Expected falsification / finding: A producer originates proof data outside the LeafNode, or receiver placement rejection fails for a forbidden location or Welcome GroupInfo case.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 11 recorded event branches; BIP-340/NIP-01 cryptography, canonical bytes, ciphersuites, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-identity-proof-v2.md#lifecycle-authorization-and-removal@L108-L109/1` (app-components/account-identity-proof-v2.md L108-L109, disposition `verified`, status `normative`): "It is not GroupContext state and MUST NOT be created, replaced, or removed with `AppDataUpdate`."
  - `app-components/account-identity-proof-v2.md#placement-cases@L161-L161/6` (app-components/account-identity-proof-v2.md L161-L161, disposition `verified`, status `normative`): "- Reject a Welcome with `0x8009` data in GroupInfo even when every leaf has a valid proof."
  - `app-components/account-identity-proof-v2.md#registry@L20-L20/1` (app-components/account-identity-proof-v2.md L20-L20, disposition `verified`, status `normative`): "Producers MUST originate proof data only in the LeafNode."
  - `app-components/account-identity-proof-v2.md#validation@L129-L130/3` (app-components/account-identity-proof-v2.md L129-L130, disposition `verified`, status `normative`): "Reject `0x8009` data in the GroupContext dictionary, GroupInfo, an `AppEphemeral` proposal or a SafeAAD item, and reject any AppDataUpdate targeting `0x8009`."

### P-AIP-OUTER-01 — Outer KeyPackage dictionary exclusion, v2/v3 opacity/rejection, outer Add placement and moved-proof rejection

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_identity_proof.qnt`; property module: `properties/account_identity_proof_properties.qnt`; predicate: `P_AIP_OUTER_01`.
- Formal statement: Selecting a KeyPackage excludes candidates with 0x8009 in the outer KeyPackage dictionary; when v3 is required that entry is rejected as invalid_encoding while when only v2 is required it is treated as opaque; an Add with outer 0x8009 data and valid leaf proofs is excluded from selection and accepted only as a standalone Add in a v2-only group or a Commit referencing it that keeps v2-only, rejecting it in a Commit activating v3 or a group already requiring v3; moving the v2 proof to the outer dictionary rejects the Add even in a v2-only group (account-identity-proof-v2.md L132/1, L135/4, L135-L136/5, L153-L154/1, L155/2).
- Expected falsification / finding: A candidate with 0x8009 in the outer KeyPackage dictionary is not excluded from selection.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 11 recorded event branches; BIP-340/NIP-01 cryptography, canonical bytes, ciphersuites, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-identity-proof-v2.md#placement-cases@L153-L154/1` (app-components/account-identity-proof-v2.md L153-L154, disposition `verified`, status `normative`): "Reject the same Add in a Commit activating v3 or in a group already requiring v3."
  - `app-components/account-identity-proof-v2.md#placement-cases@L155-L155/2` (app-components/account-identity-proof-v2.md L155-L155, disposition `verified`, status `normative`): "Reject the Add even in a v2-only group."
  - `app-components/account-identity-proof-v2.md#validation@L132-L132/1` (app-components/account-identity-proof-v2.md L132-L132, disposition `verified`, status `normative`): "When selecting a KeyPackage, a client MUST exclude candidates with `0x8009` in the outer KeyPackage dictionary."
  - `app-components/account-identity-proof-v2.md#validation@L135-L135/4` (app-components/account-identity-proof-v2.md L135-L135, disposition `verified`, status `normative`): "If v3 is required, reject an outer `0x8009` entry (`invalid_encoding`)."
  - `app-components/account-identity-proof-v2.md#validation@L135-L136/5` (app-components/account-identity-proof-v2.md L135-L136, disposition `verified`, status `normative`): "While only v2 is required, treat that entry as opaque."

### P-AIP-PLACEMENT-V3-01 — V3-only omission placement cases for Add, Update/UpdatePath and invalid-v2 replacement

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_identity_proof.qnt`; property module: `properties/account_identity_proof_properties.qnt`; predicate: `P_AIP_PLACEMENT_V3_01`.
- Formal statement: In a v3-only group omitting both the v2 advertisement and proof from a KeyPackage with valid v3 proof is rejected as an Add but accepted on an Update or UpdatePath; a replacement with an invalid v2 proof is rejected (account-identity-proof-v2.md L156-L157/3, L157/4).
- Expected falsification / finding: An Add omitting both the v2 advertisement and proof in a v3-only group is accepted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 11 recorded event branches; BIP-340/NIP-01 cryptography, canonical bytes, ciphersuites, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-identity-proof-v2.md#placement-cases@L156-L157/3` (app-components/account-identity-proof-v2.md L156-L157, disposition `verified`, status `normative`): "Reject the Add."
  - `app-components/account-identity-proof-v2.md#placement-cases@L157-L157/4` (app-components/account-identity-proof-v2.md L157-L157, disposition `verified`, status `normative`): "Reject a replacement with an invalid v2 proof."

### P-AIP-REPLACEMENT-01 — Replacement identity and proof validity, member-leaf data non-removal and GroupContext v3-drop exception

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_identity_proof.qnt`; property module: `properties/account_identity_proof_properties.qnt`; predicate: `P_AIP_REPLACEMENT_01`.
- Formal statement: A replacement leaf's BasicCredential.identity MUST equal the member's prior account identity and it MUST contain a valid proof for the replacement signature key and other signed inputs whenever 0x8009 is carried or required; while the group requires 0x8009 its component id and data MUST NOT be removed from a non-blank member leaf (disappearing only when the leaf is removed); dropping 0x8009 from the GroupContext once 0x8011 is required in the resulting epoch is the explicit exception (account-identity-proof-v2.md L116/2, L116-L117/3, L121-L122/4, L122-L125/5).
- Expected falsification / finding: Removing 0x8009 component data from a non-blank member leaf while the leaf remains in the tree is permitted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 11 recorded event branches; BIP-340/NIP-01 cryptography, canonical bytes, ciphersuites, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-identity-proof-v2.md#lifecycle-authorization-and-removal@L116-L116/2` (app-components/account-identity-proof-v2.md L116-L116, disposition `verified`, status `normative`): "The replacement leaf's `BasicCredential.identity` MUST equal the member's prior account identity."
  - `app-components/account-identity-proof-v2.md#lifecycle-authorization-and-removal@L116-L117/3` (app-components/account-identity-proof-v2.md L116-L117, disposition `verified`, status `normative`): "It MUST contain a valid proof for the replacement leaf signature key and other signed inputs whenever `0x8009` is carried or required."
  - `app-components/account-identity-proof-v2.md#lifecycle-authorization-and-removal@L121-L122/4` (app-components/account-identity-proof-v2.md L121-L122, disposition `verified`, status `normative`): "While the group requires `0x8009`, component id `0x8009` and its data MUST NOT be removed from a non-blank Marmot member leaf; the data disappears only when the member leaf itself is removed from the tree."
  - `app-components/account-identity-proof-v2.md#lifecycle-authorization-and-removal@L122-L125/5` (app-components/account-identity-proof-v2.md L122-L125, disposition `verified`, status `normative`): "Dropping `0x8009` from `GroupContext` `app_components` once `0x8011` is required in the resulting epoch ([account-identity-proof-v3.md](./account-identity-proof-v3.md)) is an explicit exception to the general non-removal rule in [./README.md#enabling-a-component-in-an-existing-group](./README.md#enabling-a-component-in-an-existing-group)."

### P-AIP-TREE-01 — Tree validation of required and v2-carrying member leaves

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_identity_proof.qnt`; property module: `properties/account_identity_proof_properties.qnt`; predicate: `P_AIP_TREE_01`.
- Formal statement: When validating the tree every non-blank member leaf MUST meet the v2 requirements if the group requires 0x8009; otherwise v2 is checked only on leaves carrying v2 data; the enclosing object is rejected if any checked leaf fails (account-identity-proof-v2.md L96-L97/2).
- Expected falsification / finding: A v2-carrying leaf in a non-requiring group is not checked and a failing checked leaf does not reject the enclosing object.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 11 recorded event branches; BIP-340/NIP-01 cryptography, canonical bytes, ciphersuites, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-identity-proof-v2.md#negotiation-and-presence@L96-L97/2` (app-components/account-identity-proof-v2.md L96-L97, disposition `verified`, status `normative`): "When validating the tree, every non-blank member leaf MUST meet the same requirements if the group requires `0x8009`."

### P-AIP-V1-MIGRATION-01 — v1 extension rejection, v2 group 0xf2f1 prohibition, legacy group classification and future migration constraints

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/account_identity_proof.qnt`; property module: `properties/account_identity_proof_properties.qnt`; predicate: `P_AIP_V1_MIGRATION_01`.
- Formal statement: The v1 extension type 0xf2f1 is not accepted as a substitute for 0x8009; a v2 client rejects a v1-only KeyPackage or LeafNode, does not require or emit 0xf2f1 for a v2 group, treats a group requiring only 0xf2f1 without 0x8009 as a legacy group outside this profile; no future migration weakens the v2 proof or creates a state where some current member leaves use only v1 (account-identity-proof-v2.md L196-L197/1, L201/3, L203/4, L204/5, L206-L207/2).
- Expected falsification / finding: A v1-only object carrying only the 0xf2f1 extension is accepted as a v2 proof substitute.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 11 recorded event branches; BIP-340/NIP-01 cryptography, canonical bytes, ciphersuites, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/account-identity-proof-v2.md#migration-from-v1@L196-L197/1` (app-components/account-identity-proof-v2.md L196-L197, disposition `verified`, status `normative`): "The v1 extension is not part of the current Marmot profile and MUST NOT be accepted as a substitute for component id `0x8009`."
  - `app-components/account-identity-proof-v2.md#migration-from-v1@L201-L201/3` (app-components/account-identity-proof-v2.md L201-L201, disposition `verified`, status `normative`): "- rejects a v1-only KeyPackage or LeafNode;"
  - `app-components/account-identity-proof-v2.md#migration-from-v1@L203-L203/4` (app-components/account-identity-proof-v2.md L203-L203, disposition `verified`, status `normative`): "- does not require or emit extension type `0xf2f1` for a v2 group; and"
  - `app-components/account-identity-proof-v2.md#migration-from-v1@L204-L204/5` (app-components/account-identity-proof-v2.md L204-L204, disposition `verified`, status `normative`): "- treats a group that still requires `0xf2f1` but does not require `0x8009` as a legacy group outside this profile."
  - `app-components/account-identity-proof-v2.md#migration-from-v1@L206-L207/2` (app-components/account-identity-proof-v2.md L206-L207, disposition `verified`, status `normative`): "It MUST NOT weaken the v2 proof or create a state in which some current member leaves use only v1."

## Models

- `protocol/account_identity_proof.qnt` — properties: P-AIP-BINDING-01, P-AIP-CREATOR-LEAF-01, P-AIP-GROUPCONTEXT-01, P-AIP-KEYPACKAGE-01, P-AIP-LEAFCHECK-01, P-AIP-ORIGIN-01, P-AIP-OUTER-01, P-AIP-PLACEMENT-V3-01, P-AIP-REPLACEMENT-01, P-AIP-TREE-01, P-AIP-V1-MIGRATION-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
