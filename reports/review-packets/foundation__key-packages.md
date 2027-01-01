# Independent review packet — foundation/key-packages.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 55; out-of-scope: 6, tested: 3, verified: 46.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `foundation/key-packages.md#a-publication-the-device-did-not-make@L172-L174/1` | SHOULD | A device SHOULD monitor each of its own active slots (`d_primary` and every derived secondary slot it publishes into) when it starts and then about once a day, from every place the active transport binding lets it read that slot's current publication. (`foundation/key-packages.md` L172-L174) | out-of-scope (Operational slot-monitoring schedule recommendation.) |  |  |
| `foundation/key-packages.md#a-publication-the-device-did-not-make@L174-L177/2` | SHOULD | If any of them serves, as the current publication, anything other than the device's own latest publication for that slot, the device SHOULD publish a new KeyPackage of its own for that slot's ciphersuite into that slot, with a later publication time than every such publication. (`foundation/key-packages.md` L174-L177) | verified | P-KP-MONITOR-01 |  |
| `foundation/key-packages.md#a-publication-the-device-did-not-make@L183-L186/3` | MAY | It MAY instead ask the transport to delete that one publication by its identifier, using the active transport binding's mechanism for that ([../transports/nostr.md](../transports/nostr.md), "Deleting one publication"), and then publish a new KeyPackage of its own into the slot, later than every other publication it found there. (`foundation/key-packages.md` L183-L186) | verified | P-KP-DELETE-AHEAD-01 |  |
| `foundation/key-packages.md#a-publication-the-device-did-not-make@L191-L192/4` | SHOULD | It SHOULD keep sending that publication to a place that has not accepted it yet, so a place that honored the deletion but not the new KeyPackage receives it. (`foundation/key-packages.md` L191-L192) | out-of-scope (Operational retry recommendation for publication delivery.) |  |  |
| `foundation/key-packages.md#a-publication-the-device-did-not-make@L192-L195/5` | SHOULD | When a read of the slot from a place that accepted the latest publication, with no time bound, reaches the end of what that place serves and finds nothing there, the device SHOULD publish a new KeyPackage of its own into the slot, not the latest one again: a deletion of the whole slot also covers the latest publication. (`foundation/key-packages.md` L192-L195) | verified | P-KP-EMPTY-SLOT-01 |  |
| `foundation/key-packages.md#a-publication-the-device-did-not-make@L195-L198/6` | SHOULD | When a device republishes into `d_primary` after discovering its primary slot was emptied by a whole-slot deletion, it SHOULD also republish fresh KeyPackages into every active derived secondary slot with a publication time later than that deletion so receivers honoring primary-slot deletions accept the secondary slots as well. (`foundation/key-packages.md` L195-L198) | verified | P-KP-REPUBLISH-SECONDARY-01 |  |
| `foundation/key-packages.md#a-publication-the-device-did-not-make@L199-L200/7` | SHOULD NOT | The device SHOULD NOT publish one this way before its latest publication is a day old, so that a place that accepts publications and keeps none costs one KeyPackage a day. (`foundation/key-packages.md` L199-L200) | out-of-scope (Operational rate-limit recommendation for republishing.) |  |  |
| `foundation/key-packages.md#behavior@L34-L38/1` | MUST | Every Marmot KeyPackage MUST carry a valid `marmot.member.account-identity-proof.v2` (`0x8009`, [../app-components/account-identity-proof-v2.md](../app-components/account-identity-proof-v2.md)) proof in the `app_data_dictionary` of its embedded LeafNode, and `v3`-capable clients ALSO carry `marmot.member.account-identity-proof.v3` (`0x8011`, [../app-components/account-identity-proof-v3.md](../app-components/account-identity-proof-v3.md)). (`foundation/key-packages.md` L34-L38) | verified | P-KP-PROOF-01 |  |
| `foundation/key-packages.md#capability-advertising@L58-L59/1` | MUST | Every Marmot KeyPackage MUST carry and advertise component id `0x8009` in its embedded LeafNode's `app_components` support list, and `v3`-capable clients also carry and advertise `0x8011`. (`foundation/key-packages.md` L58-L59) | verified | P-KP-ADVERTISE-01 |  |
| `foundation/key-packages.md#capability-advertising@L66-L67/2` | SHOULD | When the set of component ids a client supports changes, the client SHOULD replace the KeyPackage in its publication slot ("Devices and publication slots" below) with one that advertises the new set. (`foundation/key-packages.md` L66-L67) | verified | P-KP-CAPCHANGE-01 |  |
| `foundation/key-packages.md#capability-advertising@L67-L69/4` | DECLARATIVE | A replacement keeps advertising every component id the client still supports, so the client can still be added to groups that do not yet require a newly added id. (`foundation/key-packages.md` L67-L69) | verified | P-KP-CAPRETAIN-01 |  |
| `foundation/key-packages.md#capability-advertising@L74-L74/3` | MUST NOT | A KeyPackage that is not last-resort MUST NOT contain that entry. (`foundation/key-packages.md` L74-L74) | verified | P-KP-LASTRESORT-01 |  |
| `foundation/key-packages.md#capability-advertising@L83-L85/5` | DECLARATIVE | For example, many existing groups require the retired agent text stream component and its `receive` role, which clients keep advertising for that reason ([Retirement](../app-components/agent-text-stream-quic-v1.md#retirement)). (`foundation/key-packages.md` L83-L85) | out-of-scope (Compatibility rationale for advertising a retired component.) |  |  |
| `foundation/key-packages.md#devices-and-publication-slots@L126-L128/3` | MUST | - a device that publishes into a secondary slot `derive_suite_slot(d_primary, cs)` (`cs != 0x0001`) MUST advertise `cs` in the embedded `LeafNode.capabilities.ciphersuites` of its `d_primary` KeyPackage so inviters can verify that the primary and secondary slots belong to the same device; (`foundation/key-packages.md` L126-L128) | tested |  | obligation-foundation_key-packages_md-devices-and-publication-slots-L126-L128_3-1, obligation-foundation_key-packages_md-devices-and-publication-slots-L126-L128_3-2, obligation-foundation_key-packages_md-devices-and-publication-slots-L126-L128_3-3 |
| `foundation/key-packages.md#devices-and-publication-slots@L129-L131/4` | MUST NOT | - a device MUST NOT publish a KeyPackage of ciphersuite `cs` into a secondary slot derived for another ciphersuite, MUST NOT publish `0x0001` into a derived secondary slot, and MUST NOT generate a second unrelated random slot for its account; (`foundation/key-packages.md` L129-L131) | verified | P-KP-SLOTS-01 |  |
| `foundation/key-packages.md#devices-and-publication-slots@L129-L131/4.2` | MUST NOT | - a device MUST NOT publish a KeyPackage of ciphersuite `cs` into a secondary slot derived for another ciphersuite, MUST NOT publish `0x0001` into a derived secondary slot, and MUST NOT generate a second unrelated random slot for its account; (`foundation/key-packages.md` L129-L131) | verified | P-KP-SLOTS-01 |  |
| `foundation/key-packages.md#devices-and-publication-slots@L129-L131/4.3` | MUST NOT | - a device MUST NOT publish a KeyPackage of ciphersuite `cs` into a secondary slot derived for another ciphersuite, MUST NOT publish `0x0001` into a derived secondary slot, and MUST NOT generate a second unrelated random slot for its account; (`foundation/key-packages.md` L129-L131) | verified | P-KP-SLOTS-01 |  |
| `foundation/key-packages.md#devices-and-publication-slots@L132-L133/5` | MUST NOT | - a device MUST NOT publish into, replace, or delete any primary or secondary slot it did not create, unless a feature document explicitly allows it. (`foundation/key-packages.md` L132-L133) | verified | P-KP-SLOT-OWNER-01 |  |
| `foundation/key-packages.md#devices-and-publication-slots@L135-L137/6` | DECLARATIVE | Because `derive_suite_slot` takes only the random `d_primary` and the public `uint16` ciphersuite id, a secondary slot reveals no account, leaf, hardware, or label material beyond linking that device's slots to one logical device (which is required so inviters can deduplicate multi-suite devices and siblings recognize multi-suite publications). (`foundation/key-packages.md` L135-L137) | out-of-scope (Cryptographic metadata-privacy design rationale; computational claim.) |  |  |
| `foundation/key-packages.md#devices-and-publication-slots@L89-L89/1` | MAY | An account MAY be signed in on several devices ([identity.md](./identity.md), "Devices"). (`foundation/key-packages.md` L89-L89) | verified | P-KP-MULTIDEVICE-01 |  |
| `foundation/key-packages.md#devices-and-publication-slots@L95-L96/2` | MUST NOT | A primary slot id MUST NOT be derived from the account key, an MLS leaf key, a KeyPackageRef, a device label, or other identity material. (`foundation/key-packages.md` L95-L96) | tested |  | obligation-foundation_key-packages_md-devices-and-publication-slots-L95-L96_2-1, obligation-foundation_key-packages_md-devices-and-publication-slots-L95-L96_2-2, obligation-foundation_key-packages_md-devices-and-publication-slots-L95-L96_2-3 |
| `foundation/key-packages.md#failure-behavior@L335-L335/1` | MUST NOT | A client MUST NOT rotate or delete the consumed KeyPackage if Welcome processing fails. (`foundation/key-packages.md` L335-L335) | verified | P-KP-WELCOME-FAIL-01 |  |
| `foundation/key-packages.md#failure-behavior@L338-L338/2` | MUST | A client MUST reject a published KeyPackage when: (`foundation/key-packages.md` L338-L338) | verified | P-KP-REJECT-01 |  |
| `foundation/key-packages.md#failure-behavior@L346-L346/3` | DECLARATIVE | - the transport publication encoding is invalid; (`foundation/key-packages.md` L346-L346) | verified | P-KP-REJECT-01 |  |
| `foundation/key-packages.md#refreshing-a-slot@L144-L145/1` | SHOULD | A device SHOULD give each KeyPackage it publishes a `Lifetime` range of no more than 2,595,600 seconds: 30 days plus a one-hour clock-skew margin. (`foundation/key-packages.md` L144-L145) | tested |  | obligation-foundation_key-packages_md-refreshing-a-slot-L144-L145_1-1, obligation-foundation_key-packages_md-refreshing-a-slot-L144-L145_1-2, obligation-foundation_key-packages_md-refreshing-a-slot-L144-L145_1-3 |
| `foundation/key-packages.md#refreshing-a-slot@L145-L146/2` | MUST NOT | The validity limit in "Selection and lifecycle" below is unchanged, so a receiver MUST NOT reject a longer range that is within that limit. (`foundation/key-packages.md` L145-L146) | verified | P-KP-LIFETIME-01 |  |
| `foundation/key-packages.md#refreshing-a-slot@L148-L150/3` | SHOULD | For **every** active publication slot of the device (its primary slot `d_primary` and each secondary suite slot `derive_suite_slot(d_primary, cs)` it publishes into), the device SHOULD publish a new KeyPackage of that slot's ciphersuite into that slot: (`foundation/key-packages.md` L148-L150) | verified | P-KP-REFRESH-01 |  |
| `foundation/key-packages.md#refreshing-a-slot@L160-L162/4` | SHOULD | A device SHOULD therefore keep the `init_key` of a superseded KeyPackage that no Welcome has consumed until the replacement grace period in "Selection and lifecycle" ends, or until that KeyPackage's `Lifetime.not_after` when that is earlier. (`foundation/key-packages.md` L160-L162) | verified | P-KP-SUPERSEDED-01 |  |
| `foundation/key-packages.md#refreshing-a-slot@L163-L164/5` | MAY | A consumed KeyPackage follows the deletion bound instead, and a device that signs out MAY delete at once ("Stopping publication" below). (`foundation/key-packages.md` L163-L164) | verified | P-KP-INITKEY-NONLR-01, P-KP-SIGNEDOUT-KEY-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L232-L233/1` | MAY | An inviter usually sees several current KeyPackages for one account across its slots, and one logical device MAY have both a primary `0x0001` slot and deterministic secondary slots for other ciphersuites. (`foundation/key-packages.md` L232-L233) | out-of-scope (Descriptive context about slots and logical devices.) |  |  |
| `foundation/key-packages.md#selection-and-lifecycle@L233-L235/2` | MUST NOT | When it adds an account to a group, including at founding creation, it adds at most one leaf per logical device and MUST NOT select more than one KeyPackage belonging to the same logical device in one Commit. (`foundation/key-packages.md` L233-L235) | verified | P-KP-SELECT-DEVICE-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L237-L238/3` | MUST | Before ranking candidates, an inviter MUST perform the validation listed below and any additional checks required by the active transport binding. (`foundation/key-packages.md` L237-L238) | verified | P-KP-SELECT-VALIDATE-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L238-L239/4` | MUST | It MUST reject malformed or incompatible candidates (and candidates covered by a transport deletion request, including secondary slots covered by a deletion of their primary slot) before selecting any. (`foundation/key-packages.md` L238-L239) | verified | P-KP-SELECT-VALIDATE-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L242-L243/5` | MUST | A member processing an authenticated Add MUST apply those documents' receiver checks even if it would have excluded that KeyPackage from its own selection. (`foundation/key-packages.md` L242-L243) | verified | P-KP-ADD-RECEIVER-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L247-L248/19` | DECLARATIVE | At founding creation, that is the set the creator will require. (`foundation/key-packages.md` L247-L248) | verified | P-KP-REQ-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L248-L249/6` | MUST NOT | Freshness never overrides this: an inviter MUST NOT select an incompatible candidate, even when it is the account's only one. (`foundation/key-packages.md` L248-L249) | verified | P-KP-COMPAT-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L249-L251/7` | SHOULD NOT | The group's requirements come from what the group needs, not from the candidates found, so an inviter SHOULD NOT leave a requirement out of a new group only so that more of an account's devices qualify. (`foundation/key-packages.md` L249-L251) | verified | P-KP-REQ-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L278-L279/8` | SHOULD | Once the group ciphersuite `G` is fixed and per-device filtering has run, an inviter SHOULD select every valid, fresh per-device candidate for that account. (`foundation/key-packages.md` L278-L279) | verified | P-KP-SELECT-ALL-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L279-L280/9` | MUST NOT | It MUST NOT select more than 20 KeyPackages (i.e., 20 logical devices) for one account in one Commit; when more than 20 fresh candidates remain, it selects the 20 highest-ranked. (`foundation/key-packages.md` L279-L280) | verified | P-KP-SELECT-LIMIT-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L281-L282/10` | MAY | When the account has no fresh candidate in `G`, the inviter MAY select the single highest-ranked valid candidate in `G`, so that an account whose devices are rarely opened can still be invited. (`foundation/key-packages.md` L281-L282) | verified | P-KP-SELECT-FALLBACK-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L293-L294/11` | MUST NOT | It MUST NOT create group state and MUST NOT override decoded KeyPackage validity, account identity proof validity, capability compatibility, or transport author binding. (`foundation/key-packages.md` L293-L294) | verified | P-KP-VALIDITY-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L293-L294/11.2` | MUST NOT | It MUST NOT create group state and MUST NOT override decoded KeyPackage validity, account identity proof validity, capability compatibility, or transport author binding. (`foundation/key-packages.md` L293-L294) | verified | P-KP-VALIDITY-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L296-L298/12` | MUST | A Marmot KeyPackage candidate MUST carry a `Lifetime` extension, MUST be current at validation time (the validation time is not before `not_before` and not after `not_after`), and MUST have `not_after - not_before <= 7,261,200` seconds. (`foundation/key-packages.md` L296-L298) | verified | P-KP-LIFETIME-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L296-L298/12.2` | MUST | A Marmot KeyPackage candidate MUST carry a `Lifetime` extension, MUST be current at validation time (the validation time is not before `not_before` and not after `not_after`), and MUST have `not_after - not_before <= 7,261,200` seconds. (`foundation/key-packages.md` L296-L298) | verified | P-KP-LIFETIME-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L296-L298/12.3` | MUST | A Marmot KeyPackage candidate MUST carry a `Lifetime` extension, MUST be current at validation time (the validation time is not before `not_before` and not after `not_after`), and MUST have `not_after - not_before <= 7,261,200` seconds. (`foundation/key-packages.md` L296-L298) | verified | P-KP-LIFETIME-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L301-L302/13` | SHOULD | After a client successfully processes a Welcome that consumed a published KeyPackage, it SHOULD publish a fresh replacement into its slot according to the active transport binding. (`foundation/key-packages.md` L301-L302) | verified | P-KP-WELCOME-REPLACE-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L304-L305/14` | MUST | The private `init_key` material for a consumed non-last-resort KeyPackage MUST be deleted after successful Welcome processing. (`foundation/key-packages.md` L304-L305) | verified | P-KP-INITKEY-NONLR-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L305-L306/15` | MAY | A last-resort KeyPackage MAY keep its `init_key` after a successful Welcome so that the published package remains usable, but it MUST delete that material at the earlier of: (`foundation/key-packages.md` L305-L306) | verified | P-KP-INITKEY-LR-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L305-L306/15.2` | MUST | A last-resort KeyPackage MAY keep its `init_key` after a successful Welcome so that the published package remains usable, but it MUST delete that material at the earlier of: (`foundation/key-packages.md` L305-L306) | verified | P-KP-INITKEY-LR-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L318-L319/16` | SHOULD | A client SHOULD keep the old `init_key` until the replacement grace period ends so that such a Welcome can still be processed. (`foundation/key-packages.md` L318-L319) | verified | P-KP-SUPERSEDED-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L323-L323/17` | MAY | A client MAY delete the material earlier after it stops accepting that KeyPackage. (`foundation/key-packages.md` L323-L323) | verified | P-KP-EARLY-DELETE-01 |  |
| `foundation/key-packages.md#selection-and-lifecycle@L323-L324/18` | MUST NOT | Local retention policy MUST NOT extend either bound. (`foundation/key-packages.md` L323-L324) | verified | P-KP-BOUNDS-01 |  |
| `foundation/key-packages.md#stopping-publication@L216-L217/1` | SHOULD | When a device signs out, it SHOULD delete the publications in all of its own active slots (`d_primary` and every secondary suite slot it publishes into) using the active transport binding's deletion mechanism. (`foundation/key-packages.md` L216-L217) | verified | P-KP-SIGNOUT-SLOTS-01 |  |
| `foundation/key-packages.md#stopping-publication@L218-L220/2` | SHOULD | When a device intentionally stops supporting or publishing an additional ciphersuite `cs != 0x0001` while remaining signed in, it SHOULD likewise delete `derive_suite_slot(d_primary, cs)` and omit `cs` from subsequent `d_primary` KeyPackage capabilities (and in a device group, update its device-group leaf accordingly). (`foundation/key-packages.md` L218-L220) | verified | P-KP-STOP-SUITE-01 |  |
| `foundation/key-packages.md#stopping-publication@L227-L228/3` | MAY | A device that has signed out no longer accepts Welcomes, so it MAY delete the private key material of its KeyPackages at once under the early-deletion rule below. (`foundation/key-packages.md` L227-L228) | verified | P-KP-SIGNEDOUT-KEY-01 |  |

## Properties and cited sentences side by side

### P-KP-ADD-RECEIVER-01 — Authenticated Add applies receiver candidate checks even when not selected

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_ADD_RECEIVER_01`.
- Formal statement: An authenticated Add accepts a candidate exactly when it passes full candidate validation, compatibility and deletion checks, regardless of would_exclude (foundation/key-packages.md L242-L243).
- Expected falsification / finding: An invalid candidate is accepted on Add when would_exclude is true.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L242-L243/5` (foundation/key-packages.md L242-L243, disposition `verified`, status `normative`): "A member processing an authenticated Add MUST apply those documents' receiver checks even if it would have excluded that KeyPackage from its own selection."

### P-KP-ADVERTISE-01 — KeyPackages advertise required proof component ids

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_ADVERTISE_01`.
- Formal statement: An accepted KeyPackage advertises 0x8009 in its embedded LeafNode app_components support list, and a v3-capable KeyPackage also advertises 0x8011 (foundation/key-packages.md L58-L59).
- Expected falsification / finding: A v3 publication omitting 0x8009 or 0x8011 advertisement is accepted.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#capability-advertising@L58-L59/1` (foundation/key-packages.md L58-L59, disposition `verified`, status `normative`): "Every Marmot KeyPackage MUST carry and advertise component id `0x8009` in its embedded LeafNode's `app_components` support list, and `v3`-capable clients also carry and advertise `0x8011`."

### P-KP-BOUNDS-01 — Local retention policy does not extend deletion bounds

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_BOUNDS_01`.
- Formal statement: The retention effective deadline equals min(grace_end, not_after) and never exceeds either grace_end or not_after even when policy_extends is requested (foundation/key-packages.md L323-L324).
- Expected falsification / finding: A local retention policy extends the effective deadline beyond grace_end or not_after.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L323-L324/18` (foundation/key-packages.md L323-L324, disposition `verified`, status `normative`): "Local retention policy MUST NOT extend either bound."

### P-KP-CAPCHANGE-01 — Supported component change replaces the KeyPackage advertisement

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_CAPCHANGE_01`.
- Formal statement: When the supported component-id set changes, a replacement KeyPackage is published in the slot and advertises the new supported set (foundation/key-packages.md L66-L67).
- Expected falsification / finding: A supported-set change leaves replacement_published false or fails to advertise a new supported id.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#capability-advertising@L66-L67/2` (foundation/key-packages.md L66-L67, disposition `verified`, status `normative`): "When the set of component ids a client supports changes, the client SHOULD replace the KeyPackage in its publication slot ("Devices and publication slots" below) with one that advertises the new set."

### P-KP-CAPRETAIN-01 — Replacement advertisement keeps every still-supported component id

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_CAPRETAIN_01`.
- Formal statement: A published replacement advertisement contains every component id supported both before and after the change (foundation/key-packages.md L67-L69).
- Expected falsification / finding: Replacement advertisement omits an id the client still supports.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#capability-advertising@L67-L69/4` (foundation/key-packages.md L67-L69, disposition `verified`, status `normative`): "A replacement keeps advertising every component id the client still supports, so the client can still be added to groups that do not yet require a newly added id."

### P-KP-COMPAT-01 — Incompatible candidates are never selected

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_COMPAT_01`.
- Formal statement: A selected candidate matches the group ciphersuite and advertises every required capability; freshness never overrides compatibility, even for a sole candidate (foundation/key-packages.md L248-L249).
- Expected falsification / finding: An incompatible candidate is selected despite freshness or being the only candidate.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L248-L249/6` (foundation/key-packages.md L248-L249, disposition `verified`, status `normative`): "Freshness never overrides this: an inviter MUST NOT select an incompatible candidate, even when it is the account's only one."

### P-KP-DELETE-AHEAD-01 — Delete-ahead is own-slot only and followed by a later republish

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_DELETE_AHEAD_01`.
- Formal statement: Ahead-of-clock delete-ahead requests apply only to the device's own slot and the subsequent new KeyPackage is published later than every other publication found there (foundation/key-packages.md L183-L186).
- Expected falsification / finding: Delete-ahead is requested for a foreign slot or the republish is not later than observed publications.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#a-publication-the-device-did-not-make@L183-L186/3` (foundation/key-packages.md L183-L186, disposition `verified`, status `normative`): "It MAY instead ask the transport to delete that one publication by its identifier, using the active transport binding's mechanism for that ([../transports/nostr.md](../transports/nostr.md), "Deleting one publication"), and then publish a new KeyPackage of its own into the slot, later than every other publication it found there."

### P-KP-EARLY-DELETE-01 — Earlier deletion is permitted only after KeyPackage acceptance stops

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_EARLY_DELETE_01`.
- Formal statement: Early deletion is permitted exactly when the client no longer accepts the KeyPackage; deletion occurs only when permitted and requested (foundation/key-packages.md L323).
- Expected falsification / finding: Early deletion is permitted while still accepting or denied after acceptance stops.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L323-L323/17` (foundation/key-packages.md L323-L323, disposition `verified`, status `normative`): "A client MAY delete the material earlier after it stops accepting that KeyPackage."

### P-KP-EMPTY-SLOT-01 — Emptied slot publishes a new KeyPackage instead of repeating the latest

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_EMPTY_SLOT_01`.
- Formal statement: An unbounded read of an emptied accepted slot publishes a new KeyPackage of the slot's suite and is never marked as the latest publication again (foundation/key-packages.md L192-L195).
- Expected falsification / finding: An emptied slot republishes the latest KeyPackage again or fails to publish a new one.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#a-publication-the-device-did-not-make@L192-L195/5` (foundation/key-packages.md L192-L195, disposition `verified`, status `normative`): "When a read of the slot from a place that accepted the latest publication, with no time bound, reaches the end of what that place serves and finds nothing there, the device SHOULD publish a new KeyPackage of its own into the slot, not the latest one again: a deletion of the whole slot also covers the latest publication."

### P-KP-INITKEY-LR-01 — Last-resort init_key retention ends at the earlier bound

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_INITKEY_LR_01`.
- Formal statement: For a successful last-resort Welcome, init_key is kept only before min(replacement_confirmed_at+86400, not_after) and is deleted at or after that time (foundation/key-packages.md L305-L306).
- Expected falsification / finding: A last-resort init_key is retained at or after the earlier grace or Lifetime.not_after bound.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L305-L306/15` (foundation/key-packages.md L305-L306, disposition `verified`, status `normative`): "A last-resort KeyPackage MAY keep its `init_key` after a successful Welcome so that the published package remains usable, but it MUST delete that material at the earlier of:"
  - `foundation/key-packages.md#selection-and-lifecycle@L305-L306/15.2` (foundation/key-packages.md L305-L306, disposition `verified`, status `normative`): "A last-resort KeyPackage MAY keep its `init_key` after a successful Welcome so that the published package remains usable, but it MUST delete that material at the earlier of:"

### P-KP-INITKEY-NONLR-01 — Consumed non-last-resort KeyPackage init_key is deleted after Welcome

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_INITKEY_NONLR_01`.
- Formal statement: After successful Welcome processing consuming a non-last-resort KeyPackage its init_key is deleted (foundation/key-packages.md L163-L164, L304-L305).
- Expected falsification / finding: A non-last-resort consumed KeyPackage retains init_key after successful Welcome processing.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#refreshing-a-slot@L163-L164/5` (foundation/key-packages.md L163-L164, disposition `verified`, status `normative`): "A consumed KeyPackage follows the deletion bound instead, and a device that signs out MAY delete at once ("Stopping publication" below)."
  - `foundation/key-packages.md#selection-and-lifecycle@L304-L305/14` (foundation/key-packages.md L304-L305, disposition `verified`, status `normative`): "The private `init_key` material for a consumed non-last-resort KeyPackage MUST be deleted after successful Welcome processing."

### P-KP-LASTRESORT-01 — Non-last-resort KeyPackages omit the last-resort entry

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_LASTRESORT_01`.
- Formal statement: An accepted KeyPackage that is not last-resort does not contain the outer last_resort_key_package app_data_dictionary entry; last-resort KeyPackages may contain it (foundation/key-packages.md L72-L74).
- Expected falsification / finding: A non-last-resort publication with an outer last-resort entry is accepted.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#capability-advertising@L74-L74/3` (foundation/key-packages.md L74-L74, disposition `verified`, status `normative`): "A KeyPackage that is not last-resort MUST NOT contain that entry."

### P-KP-LIFETIME-01 — KeyPackage Lifetime presence, currency and validity range

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_LIFETIME_01`.
- Formal statement: An accepted KeyPackage or selected candidate has a present Lifetime, validation time within not_before..not_after, and total range at most 7,261,200 seconds; a range longer than the 2,595,600 publishing target within that limit is accepted (foundation/key-packages.md L145-L146, L296-L298).
- Expected falsification / finding: A missing or out-of-window Lifetime is accepted, or a range within 7,261,200 longer than 2,595,600 is rejected.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#refreshing-a-slot@L145-L146/2` (foundation/key-packages.md L145-L146, disposition `verified`, status `normative`): "The validity limit in "Selection and lifecycle" below is unchanged, so a receiver MUST NOT reject a longer range that is within that limit."
  - `foundation/key-packages.md#selection-and-lifecycle@L296-L298/12` (foundation/key-packages.md L296-L298, disposition `verified`, status `normative`): "A Marmot KeyPackage candidate MUST carry a `Lifetime` extension, MUST be current at validation time (the validation time is not before `not_before` and not after `not_after`), and MUST have `not_after - not_before <= 7,261,200` seconds."
  - `foundation/key-packages.md#selection-and-lifecycle@L296-L298/12.2` (foundation/key-packages.md L296-L298, disposition `verified`, status `normative`): "A Marmot KeyPackage candidate MUST carry a `Lifetime` extension, MUST be current at validation time (the validation time is not before `not_before` and not after `not_after`), and MUST have `not_after - not_before <= 7,261,200` seconds."
  - `foundation/key-packages.md#selection-and-lifecycle@L296-L298/12.3` (foundation/key-packages.md L296-L298, disposition `verified`, status `normative`): "A Marmot KeyPackage candidate MUST carry a `Lifetime` extension, MUST be current at validation time (the validation time is not before `not_before` and not after `not_after`), and MUST have `not_after - not_before <= 7,261,200` seconds."

### P-KP-MONITOR-01 — Monitoring a foreign publication republishes later for the same suite

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_MONITOR_01`.
- Formal statement: When a monitored slot serves a foreign current publication, the device publishes a new KeyPackage of the slot's ciphersuite with publication time strictly later than every observed publication (foundation/key-packages.md L174-L177).
- Expected falsification / finding: A foreign publication triggers a republish with the same or earlier publication time.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#a-publication-the-device-did-not-make@L174-L177/2` (foundation/key-packages.md L174-L177, disposition `verified`, status `normative`): "If any of them serves, as the current publication, anything other than the device's own latest publication for that slot, the device SHOULD publish a new KeyPackage of its own for that slot's ciphersuite into that slot, with a later publication time than every such publication."

### P-KP-MULTIDEVICE-01 — Accounts support multiple signed-in devices

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_MULTIDEVICE_01`.
- Formal statement: Accepted device sign-ins keep prior devices mapped to the account and make the new device visible, permitting several devices per account (foundation/key-packages.md L89).
- Expected falsification / finding: A second device sign-in for the same account is rejected.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#devices-and-publication-slots@L89-L89/1` (foundation/key-packages.md L89-L89, disposition `verified`, status `normative`): "An account MAY be signed in on several devices ([identity.md](./identity.md), "Devices")."

### P-KP-PROOF-01 — KeyPackages carry required valid account-identity proofs

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_PROOF_01`.
- Formal statement: An accepted KeyPackage carries a valid account-identity-proof.v2 (0x8009) in its embedded LeafNode app_data_dictionary, and a v3-capable KeyPackage also carries a valid account-identity-proof.v3 (0x8011) (foundation/key-packages.md L34-L38).
- Expected falsification / finding: A publication missing a required proof or carrying an invalid or non-binding v2/v3 proof is accepted.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#behavior@L34-L38/1` (foundation/key-packages.md L34-L38, disposition `verified`, status `normative`): "Every Marmot KeyPackage MUST carry a valid `marmot.member.account-identity-proof.v2` (`0x8009`, [../app-components/account-identity-proof-v2.md](../app-components/account-identity-proof-v2.md)) proof in the `app_data_dictionary` of its embedded LeafNode, and `v3`-capable clients ALSO carry `marmot.member.account-identity-proof.v3` (`0x8011`, [../app-components/account-identity-proof-v3.md](../app-components/account-identity-proof-v3.md))."

### P-KP-REFRESH-01 — Active publication slots refresh on each lifecycle trigger

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_REFRESH_01`.
- Formal statement: For every active slot, each refresh trigger (welcome consumed, capability change, weekly, before not_after) publishes a new KeyPackage of that slot's ciphersuite; inactive slots do not publish (foundation/key-packages.md L148-L150).
- Expected falsification / finding: An active slot fails to publish for a listed trigger such as the weekly refresh.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#refreshing-a-slot@L148-L150/3` (foundation/key-packages.md L148-L150, disposition `verified`, status `normative`): "For **every** active publication slot of the device (its primary slot `d_primary` and each secondary suite slot `derive_suite_slot(d_primary, cs)` it publishes into), the device SHOULD publish a new KeyPackage of that slot's ciphersuite into that slot:"

### P-KP-REJECT-01 — Invalid published KeyPackages are rejected

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_REJECT_01`.
- Formal statement: A published KeyPackage is accepted only when decoded content, Lifetime, credential identity, proofs, transport author, encoding, required capabilities and optional ref hint all pass; each invalid case is rejected (foundation/key-packages.md L338, L346).
- Expected falsification / finding: A publication with an invalid field such as invalid transport encoding is accepted.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#failure-behavior@L338-L338/2` (foundation/key-packages.md L338-L338, disposition `verified`, status `normative`): "A client MUST reject a published KeyPackage when:"
  - `foundation/key-packages.md#failure-behavior@L346-L346/3` (foundation/key-packages.md L346-L346, disposition `verified`, status `normative`): "- the transport publication encoding is invalid;"

### P-KP-REPUBLISH-SECONDARY-01 — Primary whole-slot deletion republishes secondary slots later than the deletion

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_REPUBLISH_SECONDARY_01`.
- Formal statement: When the primary is republished after a whole-slot deletion, every active secondary slot is republished with a publication time later than that deletion (foundation/key-packages.md L195-L198).
- Expected falsification / finding: Secondary slots keep publication times at or before the primary whole-slot deletion.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#a-publication-the-device-did-not-make@L195-L198/6` (foundation/key-packages.md L195-L198, disposition `verified`, status `normative`): "When a device republishes into `d_primary` after discovering its primary slot was emptied by a whole-slot deletion, it SHOULD also republish fresh KeyPackages into every active derived secondary slot with a publication time later than that deletion so receivers honoring primary-slot deletions accept the secondary slots as well."

### P-KP-REQ-01 — Group requirements come from the group or creator, not candidate availability

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_REQ_01`.
- Formal statement: Founding selection uses the creator requirement set and non-founding selection uses the group requirement set without weakening requirements to match candidates found (foundation/key-packages.md L247-L248, L249-L251).
- Expected falsification / finding: Founding selection uses group_required instead of creator_required or omits a requirement.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L247-L248/19` (foundation/key-packages.md L247-L248, disposition `verified`, status `normative`): "At founding creation, that is the set the creator will require."
  - `foundation/key-packages.md#selection-and-lifecycle@L249-L251/7` (foundation/key-packages.md L249-L251, disposition `verified`, status `normative`): "The group's requirements come from what the group needs, not from the candidates found, so an inviter SHOULD NOT leave a requirement out of a new group only so that more of an account's devices qualify."

### P-KP-SELECT-ALL-01 — Every fresh per-device candidate is selected up to the limit

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_SELECT_ALL_01`.
- Formal statement: When fresh qualifying per-device candidates exist, selection contains every one of them if there are at most 20, and a subset of them otherwise (foundation/key-packages.md L278-L279).
- Expected falsification / finding: A fresh per-device candidate is omitted from a selection with at most 20 fresh candidates.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L278-L279/8` (foundation/key-packages.md L278-L279, disposition `verified`, status `normative`): "Once the group ciphersuite `G` is fixed and per-device filtering has run, an inviter SHOULD select every valid, fresh per-device candidate for that account."

### P-KP-SELECT-DEVICE-01 — At most one KeyPackage is selected per logical device

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_SELECT_DEVICE_01`.
- Formal statement: Selected KeyPackages in one Commit have pairwise distinct logical_device values even when multiple candidates map to one logical device (foundation/key-packages.md L233-L235).
- Expected falsification / finding: Two selected KeyPackages belong to the same logical device.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L233-L235/2` (foundation/key-packages.md L233-L235, disposition `verified`, status `normative`): "When it adds an account to a group, including at founding creation, it adds at most one leaf per logical device and MUST NOT select more than one KeyPackage belonging to the same logical device in one Commit."

### P-KP-SELECT-FALLBACK-01 — Stale fallback selects at most the single highest-ranked valid candidate

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_SELECT_FALLBACK_01`.
- Formal statement: With no fresh candidate, selection contains at most one candidate, namely the highest-ranked valid per-device candidate, and is empty if none qualifies (foundation/key-packages.md L281-L282).
- Expected falsification / finding: Stale fallback selects multiple candidates instead of the single highest-ranked one.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L281-L282/10` (foundation/key-packages.md L281-L282, disposition `verified`, status `normative`): "When the account has no fresh candidate in `G`, the inviter MAY select the single highest-ranked valid candidate in `G`, so that an account whose devices are rarely opened can still be invited."

### P-KP-SELECT-LIMIT-01 — At most 20 highest-ranked fresh logical devices are selected

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_SELECT_LIMIT_01`.
- Formal statement: Selection never exceeds 20 logical devices for one account, and with more than 20 fresh candidates selects exactly the 20 highest-ranked (foundation/key-packages.md L279-L280).
- Expected falsification / finding: More than 20 KeyPackages are selected or the top-20 ranking is not applied.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L279-L280/9` (foundation/key-packages.md L279-L280, disposition `verified`, status `normative`): "It MUST NOT select more than 20 KeyPackages (i.e., 20 logical devices) for one account in one Commit; when more than 20 fresh candidates remain, it selects the 20 highest-ranked."

### P-KP-SELECT-VALIDATE-01 — Malformed and deletion-covered candidates are rejected before selection

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_SELECT_VALIDATE_01`.
- Formal statement: Selection never contains a malformed candidate or a candidate covered by a transport deletion or primary-slot deletion (foundation/key-packages.md L237-L239).
- Expected falsification / finding: A malformed, transport-deleted or primary-slot-deleted candidate is selected.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L237-L238/3` (foundation/key-packages.md L237-L238, disposition `verified`, status `normative`): "Before ranking candidates, an inviter MUST perform the validation listed below and any additional checks required by the active transport binding."
  - `foundation/key-packages.md#selection-and-lifecycle@L238-L239/4` (foundation/key-packages.md L238-L239, disposition `verified`, status `normative`): "It MUST reject malformed or incompatible candidates (and candidates covered by a transport deletion request, including secondary slots covered by a deletion of their primary slot) before selecting any."

### P-KP-SIGNEDOUT-KEY-01 — Signed-out devices stop accepting Welcomes and may delete key material

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_SIGNEDOUT_KEY_01`.
- Formal statement: A signed-out key event records that Welcomes are no longer accepted, early deletion is allowed, and chosen deletion removes the key at once (foundation/key-packages.md L163-L164, L227-L228).
- Expected falsification / finding: A signed-out device is recorded as still accepting Welcomes or early deletion is disallowed.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#refreshing-a-slot@L163-L164/5` (foundation/key-packages.md L163-L164, disposition `verified`, status `normative`): "A consumed KeyPackage follows the deletion bound instead, and a device that signs out MAY delete at once ("Stopping publication" below)."
  - `foundation/key-packages.md#stopping-publication@L227-L228/3` (foundation/key-packages.md L227-L228, disposition `verified`, status `normative`): "A device that has signed out no longer accepts Welcomes, so it MAY delete the private key material of its KeyPackages at once under the early-deletion rule below."

### P-KP-SIGNOUT-SLOTS-01 — Sign-out deletes all own active slots and no foreign slot

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_SIGNOUT_SLOTS_01`.
- Formal statement: Sign-out deletes exactly the device's own active slots using the transport deletion mechanism and never deletes foreign slots (foundation/key-packages.md L216-L217).
- Expected falsification / finding: Sign-out deletes a foreign slot or fails to delete an own slot.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#stopping-publication@L216-L217/1` (foundation/key-packages.md L216-L217, disposition `verified`, status `normative`): "When a device signs out, it SHOULD delete the publications in all of its own active slots (`d_primary` and every secondary suite slot it publishes into) using the active transport binding's deletion mechanism."

### P-KP-SLOT-OWNER-01 — Devices only modify slots they created unless a feature allows it

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_SLOT_OWNER_01`.
- Formal statement: Accepted publish, replace, delete and slot operations affect only the device's own slot unless feature_allows_foreign is true (foundation/key-packages.md L132-L133).
- Expected falsification / finding: A foreign slot operation or publication is accepted without feature permission.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#devices-and-publication-slots@L132-L133/5` (foundation/key-packages.md L132-L133, disposition `verified`, status `normative`): "- a device MUST NOT publish into, replace, or delete any primary or secondary slot it did not create, unless a feature document explicitly allows it."

### P-KP-SLOTS-01 — KeyPackages use canonical primary and derived secondary suite slots

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_SLOTS_01`.
- Formal statement: An accepted publication uses 0x0001 in the primary slot, a non-0x0001 suite only in a secondary slot derived for that same suite, never 0x0001 in a secondary slot and never an extra random slot (foundation/key-packages.md L129-L131).
- Expected falsification / finding: A publication violates primary, secondary derivation, classical-secondary or no-extra-slot slot rules.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#devices-and-publication-slots@L129-L131/4` (foundation/key-packages.md L129-L131, disposition `verified`, status `normative`): "- a device MUST NOT publish a KeyPackage of ciphersuite `cs` into a secondary slot derived for another ciphersuite, MUST NOT publish `0x0001` into a derived secondary slot, and MUST NOT generate a second unrelated random slot for its account;"
  - `foundation/key-packages.md#devices-and-publication-slots@L129-L131/4.2` (foundation/key-packages.md L129-L131, disposition `verified`, status `normative`): "- a device MUST NOT publish a KeyPackage of ciphersuite `cs` into a secondary slot derived for another ciphersuite, MUST NOT publish `0x0001` into a derived secondary slot, and MUST NOT generate a second unrelated random slot for its account;"
  - `foundation/key-packages.md#devices-and-publication-slots@L129-L131/4.3` (foundation/key-packages.md L129-L131, disposition `verified`, status `normative`): "- a device MUST NOT publish a KeyPackage of ciphersuite `cs` into a secondary slot derived for another ciphersuite, MUST NOT publish `0x0001` into a derived secondary slot, and MUST NOT generate a second unrelated random slot for its account;"

### P-KP-STOP-SUITE-01 — Stopping an additional ciphersuite deletes its slot and omits it from capabilities

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_STOP_SUITE_01`.
- Formal statement: Intentionally stopping a non-0x0001 suite while signed in deletes its derived secondary slot, omits the suite from primary capabilities and updates the device-group leaf when in a device group (foundation/key-packages.md L218-L220).
- Expected falsification / finding: Stopping a suite fails to delete its slot or omit it from primary capabilities.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#stopping-publication@L218-L220/2` (foundation/key-packages.md L218-L220, disposition `verified`, status `normative`): "When a device intentionally stops supporting or publishing an additional ciphersuite `cs != 0x0001` while remaining signed in, it SHOULD likewise delete `derive_suite_slot(d_primary, cs)` and omit `cs` from subsequent `d_primary` KeyPackage capabilities (and in a device group, update its device-group leaf accordingly)."

### P-KP-SUPERSEDED-01 — Superseded unconsumed KeyPackages retain init_key until the grace bound

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_SUPERSEDED_01`.
- Formal statement: An unconsumed superseded KeyPackage retains init_key only while now is before min(confirmed_at+86400, not_after), matching the replacement grace period or earlier not_after (foundation/key-packages.md L160-L162, L318-L319).
- Expected falsification / finding: An unconsumed superseded KeyPackage is not retained within the grace window before min(confirmed+86400, not_after).
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#refreshing-a-slot@L160-L162/4` (foundation/key-packages.md L160-L162, disposition `verified`, status `normative`): "A device SHOULD therefore keep the `init_key` of a superseded KeyPackage that no Welcome has consumed until the replacement grace period in "Selection and lifecycle" ends, or until that KeyPackage's `Lifetime.not_after` when that is earlier."
  - `foundation/key-packages.md#selection-and-lifecycle@L318-L319/16` (foundation/key-packages.md L318-L319, disposition `verified`, status `normative`): "A client SHOULD keep the old `init_key` until the replacement grace period ends so that such a Welcome can still be processed."

### P-KP-VALIDITY-01 — Freshness creates no group state and never overrides validity

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_VALIDITY_01`.
- Formal statement: Selection creates no group state and every selected candidate satisfies decoded validity, credential and proof validity, lifetime, transport author binding, encoding, ref-hint and compatibility checks (foundation/key-packages.md L293-L294).
- Expected falsification / finding: A selected candidate has invalid credential or other core validity, or selection changes group state.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L293-L294/11` (foundation/key-packages.md L293-L294, disposition `verified`, status `normative`): "It MUST NOT create group state and MUST NOT override decoded KeyPackage validity, account identity proof validity, capability compatibility, or transport author binding."
  - `foundation/key-packages.md#selection-and-lifecycle@L293-L294/11.2` (foundation/key-packages.md L293-L294, disposition `verified`, status `normative`): "It MUST NOT create group state and MUST NOT override decoded KeyPackage validity, account identity proof validity, capability compatibility, or transport author binding."

### P-KP-WELCOME-FAIL-01 — Failed Welcome processing preserves the consumed KeyPackage

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_WELCOME_FAIL_01`.
- Formal statement: When Welcome processing fails, the KeyPackage init_key is unchanged, it is not rotated and no replacement is published (foundation/key-packages.md L335).
- Expected falsification / finding: A failed Welcome rotates the KeyPackage or deletes its init_key.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#failure-behavior@L335-L335/1` (foundation/key-packages.md L335-L335, disposition `verified`, status `normative`): "A client MUST NOT rotate or delete the consumed KeyPackage if Welcome processing fails."

### P-KP-WELCOME-REPLACE-01 — Successful Welcome processing publishes a replacement

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/keypackages.qnt`; property module: `properties/keypackages_properties.qnt`; predicate: `P_KP_WELCOME_REPLACE_01`.
- Formal statement: After successful Welcome processing the client publishes a fresh replacement KeyPackage into the slot (foundation/key-packages.md L301-L302).
- Expected falsification / finding: A successful Welcome does not publish a replacement.
- Bounds/abstraction: `{"constants":{"classical":1,"pq":32},"soundness_note":"Finite symbolic event and candidate-selection slice over two ciphersuites, six scenario templates and template input lists; proofs, encodings and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/key-packages.md#selection-and-lifecycle@L301-L302/13` (foundation/key-packages.md L301-L302, disposition `verified`, status `normative`): "After a client successfully processes a Welcome that consumed a published KeyPackage, it SHOULD publish a fresh replacement into its slot according to the active transport binding."

## Models

- `protocol/keypackages.qnt` — properties: P-KP-ADD-RECEIVER-01, P-KP-ADVERTISE-01, P-KP-BOUNDS-01, P-KP-CAPCHANGE-01, P-KP-CAPRETAIN-01, P-KP-COMPAT-01, P-KP-DELETE-AHEAD-01, P-KP-EARLY-DELETE-01, P-KP-EMPTY-SLOT-01, P-KP-INITKEY-LR-01, P-KP-INITKEY-NONLR-01, P-KP-LASTRESORT-01, P-KP-LIFETIME-01, P-KP-MONITOR-01, P-KP-MULTIDEVICE-01, P-KP-PROOF-01, P-KP-REFRESH-01, P-KP-REJECT-01, P-KP-REPUBLISH-SECONDARY-01, P-KP-REQ-01, P-KP-SELECT-ALL-01, P-KP-SELECT-DEVICE-01, P-KP-SELECT-FALLBACK-01, P-KP-SELECT-LIMIT-01, P-KP-SELECT-VALIDATE-01, P-KP-SIGNEDOUT-KEY-01, P-KP-SIGNOUT-SLOTS-01, P-KP-SLOT-OWNER-01, P-KP-SLOTS-01, P-KP-STOP-SUITE-01, P-KP-SUPERSEDED-01, P-KP-VALIDITY-01, P-KP-WELCOME-FAIL-01, P-KP-WELCOME-REPLACE-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Security claim `SEC-KP-AUTH` (status `active`, disposition `tamarin`, citation `foundation/key-packages.md L42-L51`): An accepted KeyPackage corresponds to a prior published KeyPackage for that account, device and slot with the same public KeyPackage and leaf signature key.
- Security claim `SEC-KP-BELONGS` (status `active`, disposition `inherit-mls`, citation `foundation/key-packages.md L23-L43`): Each Marmot account is identified by a Nostr public key; an MLS leaf represents one account-device membership, the credential identity is the raw 32-byte x-only key, and a KeyPackage belongs to the account named by its credential identity and to the device that generated it.
- Security claim `SEC-KP-INITKEY-EXPOSURE` (status `active`, disposition `out-of-scope`, citation `foundation/key-packages.md L326-L331`): Compromise of a KeyPackage init_key before deletion lets an attacker decrypt every recorded Welcome encrypted to that KeyPackage and recover carried join secrets; reuse applies this exposure to multiple joins for a last-resort KeyPackage, the replacement grace period extends exposure by at most 24 hours, and possession of init_key alone does not advance later commits after other leaf state changes or is erased.
- Security claim `SEC-KP-LIFECYCLE` (status `active`, disposition `inherit-mls`, citation `foundation/key-packages.md L296-L348`): The private init_key material for a consumed non-last-resort KeyPackage must be deleted after successful Welcome processing; a last-resort KeyPackage may keep init_key only until the earlier of the 24-hour post-replacement grace period or Lifetime.not_after; failed Welcome processing must not rotate or delete the consumed KeyPackage.
- Security claim `SEC-KP-NONREUSE` (status `active`, disposition `tamarin`, citation `foundation/key-packages.md L232-L235`): A KeyPackage consumed by a Welcome cannot be used to accept a second Welcome in the symbolic model; the paired executability witness and killing mutant confirm non-vacuity.
- Security claim `SEC-KP-PRIVATE-MATERIAL` (status `active`, disposition `inherit-mls`, citation `foundation/key-packages.md L45-L51`): Only public KeyPackage bytes are published; private init_key material is never published, and a KeyPackageRef is computed over the inner KeyPackage with the ciphersuite's N-length hash.
- Security claim `SEC-KP-PROOF-UNFORGE` (status `active`, disposition `tamarin`, citation `foundation/key-packages.md L34-L40`): Every accepted KeyPackage and member LeafNode must carry a valid required account identity proof binding the credential identity to the LeafNode's MLS signature public key; acceptance of an identity proof requires a valid account signature over that exact proof context, and the verifier only accepts an enabled proof class for that account and key.
- Security claim `SEC-KP-VALIDATION` (status `active`, disposition `out-of-scope`, citation `foundation/key-packages.md L237-L251`): A client must reject a published KeyPackage when decoding, Lifetime, credential identity, account identity proof, transport author binding, publication encoding, required capabilities or KeyPackageRef hint validation fails; clients validate candidates before ranking and reject incompatible or malformed candidates before selection.
- Security claim `SEC-KP-WELCOME-CONF` (status `active`, disposition `tamarin`, citation `foundation/key-packages.md L326-L331`): While the referenced KeyPackage's private init_key remains secret, the join secrets carried in a Welcome encrypted to that KeyPackage are confidential against a network attacker.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
