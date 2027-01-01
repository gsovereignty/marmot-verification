# Independent review packet — app-components/leaf-instance-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `draft`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 12; uncovered: 12.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/leaf-instance-v1.md#authorization-and-removal@L89-L89/1` | MUST NOT | Producers MUST NOT issue an `AppDataUpdate` for `0x8013`. (`app-components/leaf-instance-v1.md` L89-L89) | uncovered |  |  |
| `app-components/leaf-instance-v1.md#component-data@L37-L38/1` | MUST NOT | - The all-zero 32-byte value (`0x00` repeated 32 times) MUST NOT be produced and is invalid as a usable membership instance. (`app-components/leaf-instance-v1.md` L37-L38) | uncovered |  |  |
| `app-components/leaf-instance-v1.md#lifecycle-and-production@L50-L52/1` | MUST NOT | - **KeyPackages:** Producers MUST NOT include `0x8013` data in any `KeyPackage`'s embedded `LeafNode` — whether a published `kind 30443` `KeyPackage`, a private sibling `KeyPackage` (`kind 460`), or an unpublished `ReInit` `KeyPackage` offer (`kind 463`). (`app-components/leaf-instance-v1.md` L50-L52) | uncovered |  |  |
| `app-components/leaf-instance-v1.md#lifecycle-and-production@L65-L66/2` | MUST | - **Preservation across leaf updates:** Within the same group membership lifetime, a member MUST preserve its exact 32-byte `instance_id` unchanged across ordinary `Update` proposals and Commit `UpdatePath` leaf replacements. (`app-components/leaf-instance-v1.md` L65-L66) | uncovered |  |  |
| `app-components/leaf-instance-v1.md#lifecycle-and-production@L67-L68/3` | MUST NOT | - **No reuse:** A client MUST NOT reuse an `instance_id` across distinct groups, across a `ReInit` upgrade (`G_old -> G_new`), or across removal and subsequent re-addition into the same group. (`app-components/leaf-instance-v1.md` L67-L68) | uncovered |  |  |
| `app-components/leaf-instance-v1.md#registry@L17-L19/1` | MUST | A Commit or standalone proposal whose resulting `GroupContext` lists `0x8013` in its `app_components` required list MUST be rejected (`invalid_encoding`), and a joiner MUST reject a `Welcome` whose `GroupContext` requires `0x8013`. (`app-components/leaf-instance-v1.md` L17-L19) | uncovered |  |  |
| `app-components/leaf-instance-v1.md#registry@L17-L19/1.2` | MUST | A Commit or standalone proposal whose resulting `GroupContext` lists `0x8013` in its `app_components` required list MUST be rejected (`invalid_encoding`), and a joiner MUST reject a `Welcome` whose `GroupContext` requires `0x8013`. (`app-components/leaf-instance-v1.md` L17-L19) | uncovered |  |  |
| `app-components/leaf-instance-v1.md#registry@L21-L22/2` | MUST NOT | A client MUST NOT place a `0x8013` data entry in a `KeyPackage`'s embedded `LeafNode`, a `GroupContext`, a `KeyPackage`-level `app_data_dictionary`, a `GroupInfo`, an `AppEphemeral` proposal, or a `SafeAAD` item. (`app-components/leaf-instance-v1.md` L21-L22) | uncovered |  |  |
| `app-components/leaf-instance-v1.md#validity@L72-L72/1` | MUST NOT | `marmot.member.leaf-instance.v1` is advisory metadata at the MLS layer and MUST NOT cause MLS consensus forks: (`app-components/leaf-instance-v1.md` L72-L72) | uncovered |  |  |
| `app-components/leaf-instance-v1.md#validity@L74-L75/2` | MUST NOT | - A `0x8013` entry — whether absent, non-canonical in length, all-zero, unexpectedly changed on update, or present in an unexpected location — MUST NOT by itself invalidate a `KeyPackage`, `LeafNode`, proposal, `Commit`, or `Welcome`. (`app-components/leaf-instance-v1.md` L74-L75) | uncovered |  |  |
| `app-components/leaf-instance-v1.md#validity@L77-L79/3` | MUST | If a leaf has no `0x8013` entry, or its `data` is not exactly 32 bytes, or its 32 bytes are all zero, the feature MUST treat that leaf as having no valid membership instance. (`app-components/leaf-instance-v1.md` L77-L79) | uncovered |  |  |
| `app-components/leaf-instance-v1.md#validity@L80-L83/4` | DECLARATIVE | - Omitting `0x8013` from `KeyPackage`s ("Lifecycle and production") is a producer-side rule: verifiers reading a member leaf's `LeafNode[0x8013]` from the canonical ratchet tree do NOT inspect `leaf_node_source` or reject an active leaf's `0x8013` entry if an earlier `KeyPackage` improperly carried it (a buggy client reusing a `KeyPackage` with `0x8013` weakens only its own prior-membership isolation until it replaces its active leaf). (`app-components/leaf-instance-v1.md` L80-L83) | uncovered |  |  |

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
