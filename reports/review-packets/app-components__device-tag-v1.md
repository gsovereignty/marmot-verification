# Independent review packet — app-components/device-tag-v1.md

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
| `app-components/device-tag-v1.md#lifecycle@L159-L160/1` | MUST NOT | Producers MUST NOT issue an `AppDataUpdate` for `0x800f`. (`app-components/device-tag-v1.md` L159-L160) | uncovered |  |  |
| `app-components/device-tag-v1.md#producing-tags@L107-L107/5` | SHOULD | A device whose own leaf in a group carries no tag that reads as its own SHOULD replace that leaf with a tagged one. (`app-components/device-tag-v1.md` L107-L107) | uncovered |  |  |
| `app-components/device-tag-v1.md#producing-tags@L85-L87/1` | MUST | - it MUST put a tag in the LeafNode of every KeyPackage it creates, whether it publishes the KeyPackage or hands it to a sibling, except one it creates to confirm a link, which carries none ([../features/device-group.md](../features/device-group.md), "Joining"); (`app-components/device-tag-v1.md` L85-L87) | uncovered |  |  |
| `app-components/device-tag-v1.md#producing-tags@L88-L89/2` | MUST | - it MUST put a tag in every LeafNode it creates for its own leaf in any group, including the device group: in an Update, or in the UpdatePath of its own Commit. (`app-components/device-tag-v1.md` L88-L89) | uncovered |  |  |
| `app-components/device-tag-v1.md#producing-tags@L89-L90/3` | MAY | A replacement LeafNode whose signature key is unchanged MAY carry the same tag; one with a new signature key needs a new tag. (`app-components/device-tag-v1.md` L89-L90) | uncovered |  |  |
| `app-components/device-tag-v1.md#producing-tags@L93-L93/4` | MUST | - every LeafNode that carries a tag MUST advertise `0x800f` in its `app_components` support list. (`app-components/device-tag-v1.md` L93-L93) | uncovered |  |  |
| `app-components/device-tag-v1.md#reading-tags@L121-L122/1` | STRUCTURAL | decodes the leaf's `0x800f` entry as exactly one `DeviceTagV1`, opens `sealed` with `leaf_tag_key`, `nonce` and the leaf's signature key as `aad`, and decodes the result as exactly one `DeviceTagContentV1`. (`app-components/device-tag-v1.md` L121-L122) | uncovered |  |  |
| `app-components/device-tag-v1.md#reading-tags@L122-L123/2` | STRUCTURAL | Trailing bytes in either mean the entry does not decode; (`app-components/device-tag-v1.md` L122-L123) | uncovered |  |  |
| `app-components/device-tag-v1.md#reading-tags@L124-L124/3` | STRUCTURAL | if `slot` names a device in the roster that has a `tag_signature_key`, verifies `signature` with that key. (`app-components/device-tag-v1.md` L124-L124) | uncovered |  |  |
| `app-components/device-tag-v1.md#reading-tags@L124-L125/4` | STRUCTURAL | If it verifies, the leaf belongs to that device; (`app-components/device-tag-v1.md` L124-L125) | uncovered |  |  |
| `app-components/device-tag-v1.md#reading-tags@L126-L127/5` | STRUCTURAL | if `slot` names a `removed` record in the roster's `rejected_slots` that keeps a `tag_signature_key`, verifies `signature` with that key. (`app-components/device-tag-v1.md` L126-L127) | uncovered |  |  |
| `app-components/device-tag-v1.md#reading-tags@L127-L127/6` | STRUCTURAL | If it verifies, the leaf belongs to that removed slot; (`app-components/device-tag-v1.md` L127-L127) | uncovered |  |  |
| `app-components/device-tag-v1.md#reading-tags@L128-L128/7` | STRUCTURAL | otherwise the leaf is unclaimed. (`app-components/device-tag-v1.md` L128-L128) | uncovered |  |  |
| `app-components/device-tag-v1.md#reading-tags@L128-L129/8` | STRUCTURAL | This covers a leaf with no entry, an entry that does not decode or open, a signature that does not verify, a slot the roster holds no key for, and a slot the roster does not hold. (`app-components/device-tag-v1.md` L128-L129) | uncovered |  |  |
| `app-components/device-tag-v1.md#registry@L20-L21/2` | DECLARATIVE | A Commit whose resulting GroupContext lists `0x800f` in its required list is invalid, and so is a standalone proposal that would do so. (`app-components/device-tag-v1.md` L20-L21) | uncovered |  |  |
| `app-components/device-tag-v1.md#registry@L21-L22/3` | DECLARATIVE | A joiner rejects a Welcome whose GroupContext requires it. (`app-components/device-tag-v1.md` L21-L22) | uncovered |  |  |
| `app-components/device-tag-v1.md#registry@L22-L23/4` | DECLARATIVE | A client that does not support `0x800f` rejects the same Commit as an unsupported requirement, so both kinds of client agree. (`app-components/device-tag-v1.md` L22-L23) | uncovered |  |  |
| `app-components/device-tag-v1.md#registry@L25-L25/1` | MUST NOT | A client MUST NOT create an entry under `0x800f` anywhere else. (`app-components/device-tag-v1.md` L25-L25) | uncovered |  |  |
| `app-components/device-tag-v1.md#validity@L153-L154/1` | MUST NOT | Its presence, location or contents MUST NOT by themselves make a KeyPackage, LeafNode, proposal, Commit or Welcome invalid. (`app-components/device-tag-v1.md` L153-L154) | uncovered |  |  |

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
