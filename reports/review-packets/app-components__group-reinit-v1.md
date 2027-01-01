# Independent review packet — app-components/group-reinit-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `draft`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 19; uncovered: 19.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/group-reinit-v1.md#groupcontext-presence-and-immutability@L68-L69/1` | MUST NOT | - Ordinary group creation ([../protocol-core/group-setup.md](../protocol-core/group-setup.md)) MUST NOT place `0x8010` in `GroupContext.app_data_dictionary` or `GroupContext.required_capabilities`. (`app-components/group-reinit-v1.md` L68-L69) | uncovered |  |  |
| `app-components/group-reinit-v1.md#groupcontext-presence-and-immutability@L70-L71/2` | MUST | - `0x8010` MUST NEVER appear in a `0x800e` (`marmot.account.device-roster.v1`) device group ([../protocol-core/reinit.md#non-device-groups-only](../protocol-core/reinit.md#non-device-groups-only)). (`app-components/group-reinit-v1.md` L70-L71) | uncovered |  |  |
| `app-components/group-reinit-v1.md#groupcontext-presence-and-immutability@L72-L75/3` | MUST | - Once written into `G_new`'s Epoch-1 `GroupContext` matching `G_old`'s `ReInit.extensions`, `0x8010` (`GroupReInitOriginV1`) is immutable within `G_new`: any `AppDataUpdate` proposal or Commit attempting to add, modify, or remove `GroupContext` `app_data_dictionary[0x8010]` in any epoch of `G_new` MUST be rejected (`authorization_failed`). (`app-components/group-reinit-v1.md` L72-L75) | uncovered |  |  |
| `app-components/group-reinit-v1.md#negotiation-and-presence@L123-L123/1` | MUST | Every Marmot client implementing group reinitialization MUST: (`app-components/group-reinit-v1.md` L123-L123) | uncovered |  |  |
| `app-components/group-reinit-v1.md#predecessor-leaf-proof-reinitleafproofv1@L106-L107/1` | MUST NOT | - Ordinary `KeyPackage`s (published or device-private) and `primary_creator`'s Epoch-1 founder `LeafNode` MUST NOT carry `LeafNode.app_data_dictionary[0x8010]`. (`app-components/group-reinit-v1.md` L106-L107) | uncovered |  |  |
| `app-components/group-reinit-v1.md#predecessor-leaf-proof-reinitleafproofv1@L108-L112/2` | MUST NOT | - In `G_new` Epoch 1 (`Welcome` or creator commit validation), the sole creator leaf (`LeafNode.signature_key == GroupReInitOriginV1.primary_creator_signature_key`) MUST NOT carry `LeafNode[0x8010]`, while every other non-blank leaf (`\|old_leaf_keys\| - 1` leaves) MUST carry `LeafNode[0x8010]` validating under `ReInitInfo.old_leaf_keys` as a strict 1-to-1 bijection onto surviving non-creator leaves of `G_old` ([../protocol-core/reinit.md#phase-2](../protocol-core/reinit.md#phase-2)). (`app-components/group-reinit-v1.md` L108-L112) | uncovered |  |  |
| `app-components/group-reinit-v1.md#predecessor-leaf-proof-reinitleafproofv1@L108-L112/2.2` | MUST | - In `G_new` Epoch 1 (`Welcome` or creator commit validation), the sole creator leaf (`LeafNode.signature_key == GroupReInitOriginV1.primary_creator_signature_key`) MUST NOT carry `LeafNode[0x8010]`, while every other non-blank leaf (`\|old_leaf_keys\| - 1` leaves) MUST carry `LeafNode[0x8010]` validating under `ReInitInfo.old_leaf_keys` as a strict 1-to-1 bijection onto surviving non-creator leaves of `G_old` ([../protocol-core/reinit.md#phase-2](../protocol-core/reinit.md#phase-2)). (`app-components/group-reinit-v1.md` L108-L112) | uncovered |  |  |
| `app-components/group-reinit-v1.md#predecessor-leaf-proof-reinitleafproofv1@L113-L115/3` | MUST | - When an Epoch-1 joined member whose leaf still carries `LeafNode[0x8010]` generates a replacement `LeafNode` in any Epoch `>= 2` self-update (`Update` or `Commit` path), it MUST strip `LeafNode[0x8010]` from the replacement `LeafNode`. (`app-components/group-reinit-v1.md` L113-L115) | uncovered |  |  |
| `app-components/group-reinit-v1.md#predecessor-leaf-proof-reinitleafproofv1@L116-L118/4` | MUST | - Any `Add` or `Update` proposal or Commit at Epoch `>= 2` whose added or updated `LeafNode` contains `LeafNode[0x8010]`, and any non-`ReInit` `Welcome` or group whose ratchet tree contains a newly introduced `LeafNode[0x8010]`, MUST be rejected (`invalid_encoding`). (`app-components/group-reinit-v1.md` L116-L118) | uncovered |  |  |
| `app-components/group-reinit-v1.md#registry@L17-L18/1` | MUST | Any `0x8010` entry in a `KeyPackage`-level `app_data_dictionary`, `GroupInfo` `app_data_dictionary`, `AppEphemeral` proposal, or `SafeAAD` item MUST be rejected as `invalid_encoding`. (`app-components/group-reinit-v1.md` L17-L18) | uncovered |  |  |
| `app-components/group-reinit-v1.md#wire-formats@L57-L58/1` | MUST | - `ComponentData.data` MUST decode as one `GroupReInitComponentV1` with zero trailing bytes; any other byte layout, unknown `record_type`, or `reserved(0)` MUST be rejected as `invalid_encoding`. (`app-components/group-reinit-v1.md` L57-L58) | uncovered |  |  |
| `app-components/group-reinit-v1.md#wire-formats@L57-L58/1.2` | MUST | - `ComponentData.data` MUST decode as one `GroupReInitComponentV1` with zero trailing bytes; any other byte layout, unknown `record_type`, or `reserved(0)` MUST be rejected as `invalid_encoding`. (`app-components/group-reinit-v1.md` L57-L58) | uncovered |  |  |
| `app-components/group-reinit-v1.md#wire-formats@L59-L59/2` | MUST | - `GroupContext` `app_data_dictionary[0x8010]` MUST have `record_type == reinit_origin(1)`. (`app-components/group-reinit-v1.md` L59-L59) | uncovered |  |  |
| `app-components/group-reinit-v1.md#wire-formats@L59-L60/3` | MUST | `leaf_proof(2)` in a `GroupContext` MUST be rejected as `invalid_encoding`. (`app-components/group-reinit-v1.md` L59-L60) | uncovered |  |  |
| `app-components/group-reinit-v1.md#wire-formats@L60-L62/4` | MUST | `old_group_id` length `1..255` MUST be non-empty, and `primary_creator_signature_key` length `1..8192` MUST decode as a syntactically valid public signature key for `G_new`'s ciphersuite with zero trailing bytes. (`app-components/group-reinit-v1.md` L60-L62) | uncovered |  |  |
| `app-components/group-reinit-v1.md#wire-formats@L60-L62/4.2` | MUST | `old_group_id` length `1..255` MUST be non-empty, and `primary_creator_signature_key` length `1..8192` MUST decode as a syntactically valid public signature key for `G_new`'s ciphersuite with zero trailing bytes. (`app-components/group-reinit-v1.md` L60-L62) | uncovered |  |  |
| `app-components/group-reinit-v1.md#wire-formats@L63-L63/5` | MUST | - `LeafNode` `app_data_dictionary[0x8010]` MUST have `record_type == leaf_proof(2)`. (`app-components/group-reinit-v1.md` L63-L63) | uncovered |  |  |
| `app-components/group-reinit-v1.md#wire-formats@L63-L64/6` | MUST | `reinit_origin(1)` in a `LeafNode` MUST be rejected as `invalid_encoding`. (`app-components/group-reinit-v1.md` L63-L64) | uncovered |  |  |
| `app-components/group-reinit-v1.md#wire-formats@L64-L64/7` | MUST | `predecessor_signature` length `1..8192` MUST be non-empty. (`app-components/group-reinit-v1.md` L64-L64) | uncovered |  |  |

## Properties and cited sentences side by side

No property owns an obligation in this document.

## Models

No model is bound to obligations in this document.

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
