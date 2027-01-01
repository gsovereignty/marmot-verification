# Independent review packet — app-components/device-roster-v1.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `draft`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 27; uncovered: 27.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/device-roster-v1.md#authorization@L294-L295/1` | MAY | This component keeps the default: only an active admin MAY propose or commit a roster update ([README.md](./README.md), "Default GroupContext Authorization"). (`app-components/device-roster-v1.md` L294-L295) | uncovered |  |  |
| `app-components/device-roster-v1.md#authorization@L300-L302/2` | MUST | A user edit of a device's label or settings MUST be an inline roster update in a Commit made by the editing device; it MUST NOT be a standalone proposal ([../features/device-group.md](../features/device-group.md), "Labels, clients and platforms"). (`app-components/device-roster-v1.md` L300-L302) | uncovered |  |  |
| `app-components/device-roster-v1.md#authorization@L300-L302/2.2` | MUST NOT | A user edit of a device's label or settings MUST be an inline roster update in a Commit made by the editing device; it MUST NOT be a standalone proposal ([../features/device-group.md](../features/device-group.md), "Labels, clients and platforms"). (`app-components/device-roster-v1.md` L300-L302) | uncovered |  |  |
| `app-components/device-roster-v1.md#authorization@L302-L303/4` | DECLARATIVE | The requirement to use the editing device's own inline Commit is a sender rule; receivers do not reject a proposal or Commit solely for violating it. (`app-components/device-roster-v1.md` L302-L303) | uncovered |  |  |
| `app-components/device-roster-v1.md#authorization@L305-L305/3` | MAY | Other roster updates MAY be inline or standalone. (`app-components/device-roster-v1.md` L305-L305) | uncovered |  |  |
| `app-components/device-roster-v1.md#key-binding@L249-L250/1` | DECLARATIVE | A Commit, or a standalone proposal, that breaks one is invalid. (`app-components/device-roster-v1.md` L249-L250) | uncovered |  |  |
| `app-components/device-roster-v1.md#marmot-account-device-roster-v1@L5-L7/1` | DECLARATIVE | `marmot.account.device-roster.v1` is the roster of an account's device group: the account's linked devices, the sign-ins its devices rejected, the key that seals the account's device tags, and account-wide fields reserved for account sync. (`app-components/device-roster-v1.md` L5-L7) | uncovered |  |  |
| `app-components/device-roster-v1.md#migration@L423-L424/1` | DECLARATIVE | Older draft decoders reject the value, and the component id does not distinguish those revisions. (`app-components/device-roster-v1.md` L423-L424) | uncovered |  |  |
| `app-components/device-roster-v1.md#registry@L26-L26/1` | MUST NOT | A client MUST NOT create an entry under `0x800e` anywhere else. (`app-components/device-roster-v1.md` L26-L26) | uncovered |  |  |
| `app-components/device-roster-v1.md#removal@L310-L311/1` | DECLARATIVE | A device group requires this component for its lifetime, so an AppDataUpdate `remove` targeting `0x800e` in it is invalid ([README.md](./README.md), "GroupContext Removal"). (`app-components/device-roster-v1.md` L310-L311) | uncovered |  |  |
| `app-components/device-roster-v1.md#requirement@L275-L276/2` | DECLARATIVE | - A Commit whose candidate parent state requires `0x800e` and whose resulting state does not is invalid, and so is a Commit whose candidate parent does not require it and whose resulting state does. (`app-components/device-roster-v1.md` L275-L276) | uncovered |  |  |
| `app-components/device-roster-v1.md#requirement@L279-L279/3` | DECLARATIVE | - A standalone proposal that would make either change is invalid. (`app-components/device-roster-v1.md` L279-L279) | uncovered |  |  |
| `app-components/device-roster-v1.md#requirement@L288-L289/1` | MUST NOT | Outside device groups, producers MUST NOT create a roster and receivers apply the [opaque rule](./README.md#unknown-data) to `0x800e` entries and updates. (`app-components/device-roster-v1.md` L288-L289) | uncovered |  |  |
| `app-components/device-roster-v1.md#security-considerations@L324-L325/1` | MUST NOT | A client MUST NOT copy them into any other group or show another account's roster. (`app-components/device-roster-v1.md` L324-L325) | uncovered |  |  |
| `app-components/device-roster-v1.md#state@L102-L103/7` | DECLARATIVE | Each is UTF-8, compared and stored as bytes and never normalized; a decoder rejects bytes that are not UTF-8. (`app-components/device-roster-v1.md` L102-L103) | uncovered |  |  |
| `app-components/device-roster-v1.md#state@L110-L110/1` | MUST | The other bits MUST be zero. (`app-components/device-roster-v1.md` L110-L110) | uncovered |  |  |
| `app-components/device-roster-v1.md#state@L131-L131/8` | DECLARATIVE | `RejectedSlotV1` records a slot whose sign-in the user rejected (`not_me`) or whose device was removed (`removed`). (`app-components/device-roster-v1.md` L131-L131) | uncovered |  |  |
| `app-components/device-roster-v1.md#state@L137-L138/9` | DECLARATIVE | A `not_me` record has none: a rejected sign-in never had an entry. (`app-components/device-roster-v1.md` L137-L138) | uncovered |  |  |
| `app-components/device-roster-v1.md#state@L143-L144/2` | SHOULD | A device SHOULD remove a `removed` record once 30 days have passed since its `rejected_at`, by the device's own clock, so that the roster does not keep every device the account has ever removed. (`app-components/device-roster-v1.md` L143-L144) | uncovered |  |  |
| `app-components/device-roster-v1.md#state@L145-L147/3` | MAY | A KeyPackage can stay valid for up to 84 days, and an inviter MAY select a stale one when an account has no fresh candidate ([../foundation/key-packages.md](../foundation/key-packages.md), "Selection and lifecycle"), so the removed installation can still join a group after its record is gone. (`app-components/device-roster-v1.md` L145-L147) | uncovered |  |  |
| `app-components/device-roster-v1.md#state@L158-L161/4` | MUST NOT | `history_key` and the account entry's fields are opaque hints in the sense of [../foundation/canonical-encoding.md](../foundation/canonical-encoding.md) ("Canonical decoding"): a receiver checks only their stated bounds, and the document that gives them a meaning MUST NOT make bytes within those bounds invalid. (`app-components/device-roster-v1.md` L158-L161) | uncovered |  |  |
| `app-components/device-roster-v1.md#state@L89-L90/5` | DECLARATIVE | `optional<T>` is one presence byte, `0x00` for absent or `0x01` followed by `T`, as in MLS; any other presence byte is invalid. (`app-components/device-roster-v1.md` L89-L90) | uncovered |  |  |
| `app-components/device-roster-v1.md#state@L90-L91/6` | DECLARATIVE | Enumerations are one byte, and a value the enumeration does not list is invalid. (`app-components/device-roster-v1.md` L90-L91) | uncovered |  |  |
| `app-components/device-roster-v1.md#update@L218-L219/2` | DECLARATIVE | A device entry and a rejected slot are keyed by their slot, and the account entry is a single entry with no key. (`app-components/device-roster-v1.md` L218-L219) | uncovered |  |  |
| `app-components/device-roster-v1.md#update@L223-L223/3` | DECLARATIVE | - its operations are sorted by entry: device entries first, then rejected slots, then the account entry. (`app-components/device-roster-v1.md` L223-L223) | uncovered |  |  |
| `app-components/device-roster-v1.md#update@L233-L234/1` | MUST | The resulting roster MUST be valid ("Validation" above); otherwise the update, and the Commit that carries it, is invalid. (`app-components/device-roster-v1.md` L233-L234) | uncovered |  |  |
| `app-components/device-roster-v1.md#validation@L180-L180/1` | DECLARATIVE | A device can appear once only, so a slot that is rejected is never also a linked device. (`app-components/device-roster-v1.md` L180-L180) | uncovered |  |  |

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
