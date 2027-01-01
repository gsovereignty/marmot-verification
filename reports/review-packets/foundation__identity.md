# Independent review packet — foundation/identity.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 15; out-of-scope: 5, tested: 1, verified: 9.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `foundation/identity.md#account-identity-proof@L53-L55/1` | MUST | Every Marmot member LeafNode MUST carry the group's required account identity proof component(s) — `marmot.member.account-identity-proof.v2` (`0x8009`), draft `marmot.member.account-identity-proof.v3` (`0x8011`), or both — proving that the account named by the `BasicCredential` authorized the leaf's MLS signature public key. (`foundation/identity.md` L53-L55) | verified | P-IDENTITY-PROOF-01 |  |
| `foundation/identity.md#account-identity-proof@L57-L58/2` | MUST | Clients MUST reject a member leaf or KeyPackage if a required proof is missing, malformed, does not match the credential identity, does not match the MLS leaf signature key, or does not verify under the account keys. (`foundation/identity.md` L57-L58) | verified | P-IDENTITY-PROOF-REJECT-01 |  |
| `foundation/identity.md#accounts-and-members@L16-L17/1` | MAY | Multiple MLS leaves MAY have the same Marmot account identity when the account has multiple devices in the group. (`foundation/identity.md` L16-L17) | verified | P-IDENTITY-MULTILEAF-01 |  |
| `foundation/identity.md#accounts-and-members@L19-L19/2` | MAY | Group policy MAY talk about accounts or leaves. (`foundation/identity.md` L19-L19) | out-of-scope (Modelling/documentation permission for group policy to speak of accounts or leaves.) |  |  |
| `foundation/identity.md#capability-negotiation@L72-L72/1` | MAY | Different clients MAY support different features. (`foundation/identity.md` L72-L72) | verified | P-IDENTITY-VARIED-CAPS-01 |  |
| `foundation/identity.md#capability-negotiation@L73-L75/2` | MUST NOT | A group MUST NOT require a feature that an intended initial member cannot process, and later members MUST support the group's required feature set before they can join. (`foundation/identity.md` L73-L75) | verified | P-IDENTITY-CREATE-CAPS-01 |  |
| `foundation/identity.md#capability-negotiation@L73-L75/2.2` | MUST | A group MUST NOT require a feature that an intended initial member cannot process, and later members MUST support the group's required feature set before they can join. (`foundation/identity.md` L73-L75) | verified | P-IDENTITY-JOIN-CAPS-01 |  |
| `foundation/identity.md#capability-negotiation@L80-L80/3` | MUST | - group state records the features every current and future member MUST support; (`foundation/identity.md` L80-L80) | verified | P-IDENTITY-RECORD-01 |  |
| `foundation/identity.md#capability-negotiation@L84-L84/4` | MUST | Feature docs MUST say which capability they require. (`foundation/identity.md` L84-L84) | out-of-scope (Requirement on feature documents to state the capability they require.) |  |  |
| `foundation/identity.md#capability-negotiation@L88-L88/5` | SHOULD NOT | Optional features SHOULD NOT block basic messaging. (`foundation/identity.md` L88-L88) | out-of-scope (Feature-design guidance that optional features not block basic messaging.) |  |  |
| `foundation/identity.md#capability-negotiation@L89-L91/6` | MAY | When all current members later support it, the group MAY upgrade its required feature set through the required-capability change flow in [../protocol-core/group-setup.md](../protocol-core/group-setup.md) ("Required capability changes"). (`foundation/identity.md` L89-L91) | verified | P-IDENTITY-UPGRADE-01 |  |
| `foundation/identity.md#delivery-addressing-is-separate@L101-L102/2` | MAY | A transport MAY address an account's own inbox by that account's public key, because reaching a specific account is the purpose of an inbox. (`foundation/identity.md` L101-L102) | out-of-scope (Permissive transport addressing shortcut for an account's own inbox.) |  |  |
| `foundation/identity.md#delivery-addressing-is-separate@L97-L98/1` | MUST NOT | A group or conversation delivery address MUST NOT be derived from an account id, member id, public key, MLS group id, KeyPackage id, message id, relay URL, or other stable identity material. (`foundation/identity.md` L97-L98) | tested |  | obligation-foundation_identity_md-delivery-addressing-is-separate-L97-L98_1-1, obligation-foundation_identity_md-delivery-addressing-is-separate-L97-L98_1-2, obligation-foundation_identity_md-delivery-addressing-is-separate-L97-L98_1-3, obligation-foundation_identity_md-delivery-addressing-is-separate-L97-L98_1-4 |
| `foundation/identity.md#devices@L28-L29/1` | MUST NOT | A client MUST NOT copy MLS group state, leaf secrets, or KeyPackage private key material to another device. (`foundation/identity.md` L28-L29) | out-of-scope (Device key-custody operational rule: MLS state/secrets/private keys must not be copied to another device.) |  |  |
| `foundation/identity.md#mls-credential-identity@L46-L46/1` | MUST | - clients MUST reject credentials whose identity is not a valid x-only secp256k1 public key. (`foundation/identity.md` L46-L46) | verified | P-IDENTITY-CRED-01 |  |

## Properties and cited sentences side by side

### P-IDENTITY-CREATE-CAPS-01 — A group cannot require a feature an intended initial member cannot process

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/identity.qnt`; property module: `properties/identity_properties.qnt`; predicate: `P_IDENTITY_CREATE_CAPS_01`.
- Formal statement: A creation event is accepted only when every intended initial member advertises every required feature, and when both intended members are valid and support the requested set the creation is accepted (foundation/identity.md L73-L75 first clause).
- Expected falsification / finding: A group creation requires a feature that an intended initial member does not advertise or process, or rejects supported valid initial members.
- Bounds/abstraction: `{"constants":{"OtherFeatures":2,"ProofComponents":2},"soundness_note":"Capability sets range over all subsets of four modelled features; MLS capability encodings and feature payloads are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/identity.md#capability-negotiation@L73-L75/2` (foundation/identity.md L73-L75, disposition `verified`, status `normative`): "A group MUST NOT require a feature that an intended initial member cannot process, and later members MUST support the group's required feature set before they can join."

### P-IDENTITY-CRED-01 — Credentials whose identity is not a valid x-only secp256k1 public key are rejected

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/identity.qnt`; property module: `properties/identity_properties.qnt`; predicate: `P_IDENTITY_CRED_01`.
- Formal statement: Every accepted member leaf and every accepted creation leaf has a valid credential identity, and any leaf with an invalid credential identity is rejected (foundation/identity.md L46).
- Expected falsification / finding: A leaf with an invalid credential identity is accepted into the group or into a creation event.
- Bounds/abstraction: `{"constants":{"OtherFeatures":2,"ProofComponents":2},"soundness_note":"Credential validity is a symbolic boolean; byte and secp256k1 decoding are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/identity.md#mls-credential-identity@L46-L46/1` (foundation/identity.md L46-L46, disposition `verified`, status `normative`): "- clients MUST reject credentials whose identity is not a valid x-only secp256k1 public key."

### P-IDENTITY-JOIN-CAPS-01 — A later member must support the group required feature set before joining

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/identity.qnt`; property module: `properties/identity_properties.qnt`; predicate: `P_IDENTITY_JOIN_CAPS_01`.
- Formal statement: A join attempt is accepted only when the candidate advertises every group-required feature, and a valid candidate whose advertised set covers the requirements is accepted (foundation/identity.md L73-L75 second clause).
- Expected falsification / finding: A candidate that does not advertise the group's required feature set is accepted, or a supporting valid candidate is rejected.
- Bounds/abstraction: `{"constants":{"OtherFeatures":2,"ProofComponents":2},"soundness_note":"Capability sets are finite subsets of the modelled features; MLS capability encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/identity.md#capability-negotiation@L73-L75/2.2` (foundation/identity.md L73-L75, disposition `verified`, status `normative`): "A group MUST NOT require a feature that an intended initial member cannot process, and later members MUST support the group's required feature set before they can join."

### P-IDENTITY-MULTILEAF-01 — Multiple MLS leaves for one account with distinct devices are permitted

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/identity.qnt`; property module: `properties/identity_properties.qnt`; predicate: `P_IDENTITY_MULTILEAF_01`.
- Formal statement: A valid leaf whose account already has a leaf in the group with a different device is accepted and retained among group members; accepted joining leaves remain in the member set (foundation/identity.md L16-L17).
- Expected falsification / finding: A valid leaf for an account that already has a member leaf on another device is rejected, or an accepted joining leaf is not retained.
- Bounds/abstraction: `{"constants":{"OtherFeatures":2,"ProofComponents":2},"soundness_note":"Identity leaves and feature sets are symbolic over a small finite feature universe; proof bytes and signature primitives are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/identity.md#accounts-and-members@L16-L17/1` (foundation/identity.md L16-L17, disposition `verified`, status `normative`): "Multiple MLS leaves MAY have the same Marmot account identity when the account has multiple devices in the group."

### P-IDENTITY-PROOF-01 — Every accepted leaf carries each required account-identity proof component

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/identity.qnt`; property module: `properties/identity_properties.qnt`; predicate: `P_IDENTITY_PROOF_01`.
- Formal statement: Every accepted member leaf, accepted creation leaf and current member carries each required v2 or v3 account-identity proof component in its dictionary (foundation/identity.md L53-L55).
- Expected falsification / finding: An accepted leaf omits a required account-identity proof component.
- Bounds/abstraction: `{"constants":{"OtherFeatures":2,"ProofComponents":2},"soundness_note":"Proof presence is enumerated per component from absent/valid/malformed/bad-signature/wrong-signer/wrong-key states; cryptographic verification is symbolic, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/identity.md#account-identity-proof@L53-L55/1` (foundation/identity.md L53-L55, disposition `verified`, status `normative`): "Every Marmot member LeafNode MUST carry the group's required account identity proof component(s) — `marmot.member.account-identity-proof.v2` (`0x8009`), draft `marmot.member.account-identity-proof.v3` (`0x8011`), or both — proving that the account named by the `BasicCredential` authorized the leaf's MLS signature public key."

### P-IDENTITY-PROOF-REJECT-01 — Missing, malformed, mismatched or non-verifying required proofs are rejected

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/identity.qnt`; property module: `properties/identity_properties.qnt`; predicate: `P_IDENTITY_PROOF_REJECT_01`.
- Formal statement: Every accepted and current member leaf carries each required proof component with a valid, matching and verifying proof; a required proof that is malformed, does not match the credential identity or MLS leaf signature key, or does not verify is rejected (foundation/identity.md L57-L58).
- Expected falsification / finding: A required proof that is malformed, mismatched or non-verifying is accepted or retained on a member leaf.
- Bounds/abstraction: `{"constants":{"OtherFeatures":2,"ProofComponents":2},"soundness_note":"Proof failure modes are symbolic states (malformed, bad signature, wrong signer, wrong leaf key); actual proof bytes and BIP-340 verification are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/identity.md#account-identity-proof@L57-L58/2` (foundation/identity.md L57-L58, disposition `verified`, status `normative`): "Clients MUST reject a member leaf or KeyPackage if a required proof is missing, malformed, does not match the credential identity, does not match the MLS leaf signature key, or does not verify under the account keys."

### P-IDENTITY-RECORD-01 — Group state records the required feature set every current and future member must support

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/identity.qnt`; property module: `properties/identity_properties.qnt`; predicate: `P_IDENTITY_RECORD_01`.
- Formal statement: Accepted creation and upgrade events write the group's required feature set; every current member advertises the recorded set and the recorded set equals the latest accepted change (foundation/identity.md L80).
- Expected falsification / finding: Group state does not record an accepted required-feature change or records a set a current member does not advertise.
- Bounds/abstraction: `{"constants":{"OtherFeatures":2,"ProofComponents":2},"soundness_note":"Required feature sets are finite symbolic subsets; GroupContext capability encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/identity.md#capability-negotiation@L80-L80/3` (foundation/identity.md L80-L80, disposition `verified`, status `normative`): "- group state records the features every current and future member MUST support;"

### P-IDENTITY-UPGRADE-01 — Required feature sets upgrade only when every current member supports the new set

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/identity.qnt`; property module: `properties/identity_properties.qnt`; predicate: `P_IDENTITY_UPGRADE_01`.
- Formal statement: A required-feature upgrade is accepted exactly when the requested set is a superset of the current set and every current member leaf advertises and validates the requested features (foundation/identity.md L89-L91).
- Expected falsification / finding: An upgrade is accepted although a current member does not support the requested set, or a supported superset upgrade is rejected.
- Bounds/abstraction: `{"constants":{"OtherFeatures":2,"ProofComponents":2},"soundness_note":"Upgrade requests range over finite feature subsets; GroupContext required-capability encoding is abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/identity.md#capability-negotiation@L89-L91/6` (foundation/identity.md L89-L91, disposition `verified`, status `normative`): "When all current members later support it, the group MAY upgrade its required feature set through the required-capability change flow in [../protocol-core/group-setup.md](../protocol-core/group-setup.md) ("Required capability changes")."

### P-IDENTITY-VARIED-CAPS-01 — Clients may advertise different feature sets without being rejected for the difference

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/identity.qnt`; property module: `properties/identity_properties.qnt`; predicate: `P_IDENTITY_VARIED_CAPS_01`.
- Formal statement: Creation and joining accept otherwise valid leaves regardless of differing advertised capability sets; at least one accepted member pair advertises different sets (foundation/identity.md L72).
- Expected falsification / finding: A valid leaf is rejected solely because its advertised feature set differs from another client's set.
- Bounds/abstraction: `{"constants":{"OtherFeatures":2,"ProofComponents":2},"soundness_note":"Advertised sets are finite symbolic subsets; capability byte encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/identity.md#capability-negotiation@L72-L72/1` (foundation/identity.md L72-L72, disposition `verified`, status `normative`): "Different clients MAY support different features."

## Models

- `protocol/identity.qnt` — properties: P-IDENTITY-CREATE-CAPS-01, P-IDENTITY-CRED-01, P-IDENTITY-JOIN-CAPS-01, P-IDENTITY-MULTILEAF-01, P-IDENTITY-PROOF-01, P-IDENTITY-PROOF-REJECT-01, P-IDENTITY-RECORD-01, P-IDENTITY-UPGRADE-01, P-IDENTITY-VARIED-CAPS-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Security claim `SEC-ID-ADDRESS-SEPARATION` (status `active`, disposition `out-of-scope`, citation `foundation/identity.md L95-L112`): Delivery addresses are not identities: a group or conversation delivery address must not be derived from an account id, member id, public key, MLS group id, KeyPackage id, message id, relay URL or other stable identity material, except account-level inbox addressing and backup pointer addressing.
- Security claim `SEC-ID-CRED` (status `active`, disposition `inherit-mls`, citation `foundation/identity.md L14-L49`): A Marmot account is one Nostr public key; an MLS leaf represents one account-device membership; the credential identity is exactly 32 bytes carrying the account's x-only secp256k1 public key and clients reject invalid credential identities; the leaf's MLS signing key is separate from the account identity.
- Security claim `SEC-ID-DEVICE-AUTHORITY` (status `active`, disposition `out-of-scope`, citation `foundation/identity.md L32-L36`): No device has protocol authority over another device of the same account except that in a group requiring marmot.group.account-devices.v1 any device may add its own account's leaves and remove its other leaves; rules targeting the account apply equally to every device leaf.
- Security claim `SEC-ID-DEVICE-NO-COPY` (status `active`, disposition `out-of-scope`, citation `foundation/identity.md L24-L30`): Each device holds its own MLS state, leaves, KeyPackages and private key material; a client must not copy MLS group state, leaf secrets or KeyPackage private key material to another device, because two devices acting from one leaf's state would reuse that leaf's secrets.
- Security claim `SEC-ID-PROOF-BINDING` (status `active`, disposition `tamarin`, citation `foundation/identity.md L51-L58`): Every Marmot member LeafNode must carry the group's required account identity proof component(s) proving that the account named by the BasicCredential authorized the leaf's MLS signature public key; clients must reject a leaf or KeyPackage whose required proof is missing, malformed, does not match the credential identity or MLS leaf signature key, or does not verify under the account keys.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
