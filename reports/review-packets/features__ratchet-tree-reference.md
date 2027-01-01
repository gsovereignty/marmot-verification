# Independent review packet — features/ratchet-tree-reference.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `draft`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 39; uncovered: 39.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `features/ratchet-tree-reference.md#availability-and-lifetime@L183-L184/1` | MUST NOT | The inviter MUST NOT publish, republish, or repair a delivery after its `available_until`. (`features/ratchet-tree-reference.md` L183-L184) | uncovered |  |  |
| `features/ratchet-tree-reference.md#availability-and-lifetime@L190-L192/2` | SHOULD | In that time it SHOULD check that each locator still serves the blob when it republishes or repairs a delivery and periodically, and SHOULD upload the identical bytes again where a locator has lost it. (`features/ratchet-tree-reference.md` L190-L192) | uncovered |  |  |
| `features/ratchet-tree-reference.md#availability-and-lifetime@L190-L192/2.2` | SHOULD | In that time it SHOULD check that each locator still serves the blob when it republishes or repairs a delivery and periodically, and SHOULD upload the identical bytes again where a locator has lost it. (`features/ratchet-tree-reference.md` L190-L192) | uncovered |  |  |
| `features/ratchet-tree-reference.md#availability-and-lifetime@L194-L194/3` | SHOULD | It SHOULD delete the blob from every endpoint, with the blob's ephemeral key, after that latest deadline. (`features/ratchet-tree-reference.md` L194-L194) | uncovered |  |  |
| `features/ratchet-tree-reference.md#availability-and-lifetime@L194-L195/4` | SHOULD NOT | It SHOULD NOT delete it earlier because the invitees joined: the host would learn which fetchers joined. (`features/ratchet-tree-reference.md` L194-L195) | uncovered |  |  |
| `features/ratchet-tree-reference.md#blob@L138-L139/1` | MUST NOT | Clients MUST NOT log `tree_key` or expose it in diagnostics, and MUST NOT place it in transport tags or external references. (`features/ratchet-tree-reference.md` L138-L139) | uncovered |  |  |
| `features/ratchet-tree-reference.md#blob@L138-L139/1.2` | MUST NOT | Clients MUST NOT log `tree_key` or expose it in diagnostics, and MUST NOT place it in transport tags or external references. (`features/ratchet-tree-reference.md` L138-L139) | uncovered |  |  |
| `features/ratchet-tree-reference.md#blob@L154-L154/2` | MUST | The inviter MUST generate `nonce` with a cryptographically secure random generator (`random(12)`). (`features/ratchet-tree-reference.md` L154-L154) | uncovered |  |  |
| `features/ratchet-tree-reference.md#choosing-the-tree-source@L58-L58/1` | MUST | The inviter MUST use the inline source unless every KeyPackage the Commit adds advertises the marker. (`features/ratchet-tree-reference.md` L58-L58) | uncovered |  |  |
| `features/ratchet-tree-reference.md#choosing-the-tree-source@L58-L61/2` | MAY | When every one does, it MAY use a reference, and SHOULD when an inline Welcome would exceed a known event-size limit of a delivery target that an invitee needs or the active transport binding's inline threshold ([../transports/nostr.md](../transports/nostr.md), "Welcome delivery"). (`features/ratchet-tree-reference.md` L58-L61) | uncovered |  |  |
| `features/ratchet-tree-reference.md#choosing-the-tree-source@L58-L61/2.2` | SHOULD | When every one does, it MAY use a reference, and SHOULD when an inline Welcome would exceed a known event-size limit of a delivery target that an invitee needs or the active transport binding's inline threshold ([../transports/nostr.md](../transports/nostr.md), "Welcome delivery"). (`features/ratchet-tree-reference.md` L58-L61) | uncovered |  |  |
| `features/ratchet-tree-reference.md#choosing-the-tree-source@L65-L66/3` | MUST NOT | It does not change the tree source of any later Commit's Welcomes, and a client MUST NOT stop including the tree in inline Welcomes because it once sent a reference. (`features/ratchet-tree-reference.md` L65-L66) | uncovered |  |  |
| `features/ratchet-tree-reference.md#choosing-the-tree-source@L69-L69/4` | SHOULD | It SHOULD commit the inline ones first, while the tree is smallest. (`features/ratchet-tree-reference.md` L69-L69) | uncovered |  |  |
| `features/ratchet-tree-reference.md#choosing-the-tree-source@L73-L74/5` | MAY | It MAY add those afterward with ordinary published Commits, and otherwise reports each of them as not invited. (`features/ratchet-tree-reference.md` L73-L74) | uncovered |  |  |
| `features/ratchet-tree-reference.md#choosing-the-tree-source@L74-L75/6` | MUST NOT | It MUST NOT add them with a second Commit that is not published: the members the founding Commit added would never receive it. (`features/ratchet-tree-reference.md` L74-L75) | uncovered |  |  |
| `features/ratchet-tree-reference.md#failures@L253-L253/3` | DECLARATIVE | The joiner rejects this delivery only. (`features/ratchet-tree-reference.md` L253-L253) | uncovered |  |  |
| `features/ratchet-tree-reference.md#failures@L263-L264/1` | MUST | A joiner MUST bound the deliveries it holds as unavailable, per account and per sender, the fetches it runs at once, the bytes it downloads and caches, its retries, and how long it holds a delivery whatever its `available_until`. (`features/ratchet-tree-reference.md` L263-L264) | uncovered |  |  |
| `features/ratchet-tree-reference.md#failures@L268-L271/2` | MUST | A joiner MUST enforce a dedicated sub-bound on held identity-free deliveries (bounded per account and per target KeyPackage) separate from sender-identified deliveries, evicting oldest-first within that identity-free sub-bound so a flood of identity-free deliveries cannot evict held deliveries from identified senders. (`features/ratchet-tree-reference.md` L268-L271) | uncovered |  |  |
| `features/ratchet-tree-reference.md#fetching-and-verification@L220-L220/1` | MUST NOT | A device MUST NOT fetch for a delivery that names another device's KeyPackage. (`features/ratchet-tree-reference.md` L220-L220) | uncovered |  |  |
| `features/ratchet-tree-reference.md#fetching-and-verification@L224-L225/2` | MUST NOT | It MUST NOT read more than `blob_size` bytes, and MAY refuse a reference whose `blob_size` exceeds a local resource limit. (`features/ratchet-tree-reference.md` L224-L225) | uncovered |  |  |
| `features/ratchet-tree-reference.md#fetching-and-verification@L224-L225/2.2` | MAY | It MUST NOT read more than `blob_size` bytes, and MAY refuse a reference whose `blob_size` exceeds a local resource limit. (`features/ratchet-tree-reference.md` L224-L225) | uncovered |  |  |
| `features/ratchet-tree-reference.md#fetching-and-verification@L226-L227/3` | MUST | A joiner that keeps a fetched blob for later use MUST check its hash again before using it. (`features/ratchet-tree-reference.md` L226-L227) | uncovered |  |  |
| `features/ratchet-tree-reference.md#fetching-and-verification@L227-L227/4` | MUST | With those bytes it MUST: (`features/ratchet-tree-reference.md` L227-L227) | uncovered |  |  |
| `features/ratchet-tree-reference.md#fetching-and-verification@L229-L229/5` | STRUCTURAL | decrypt them under `tree_key` with the AAD `"marmot-ratchet-tree-v1"`; (`features/ratchet-tree-reference.md` L229-L229) | uncovered |  |  |
| `features/ratchet-tree-reference.md#fetching-and-verification@L230-L231/6` | STRUCTURAL | check that the length prefix `L` satisfies `1 <= L <= len(plain) - 4`, that `plain` has exactly `4 + padded_len(L)` bytes, and that every byte after `tree_bytes` is zero; (`features/ratchet-tree-reference.md` L230-L231) | uncovered |  |  |
| `features/ratchet-tree-reference.md#fetching-and-verification@L232-L232/7` | STRUCTURAL | decode `tree_bytes` as `optional<Node> ratchet_tree<V>` with no trailing bytes; (`features/ratchet-tree-reference.md` L232-L232) | uncovered |  |  |
| `features/ratchet-tree-reference.md#fetching-and-verification@L233-L233/8` | STRUCTURAL | supply that tree to MLS Welcome processing as the out-of-band tree. (`features/ratchet-tree-reference.md` L233-L233) | uncovered |  |  |
| `features/ratchet-tree-reference.md#privacy@L301-L302/1` | MAY | A client MAY wait to fetch until its user opens the invite. (`features/ratchet-tree-reference.md` L301-L302) | uncovered |  |  |
| `features/ratchet-tree-reference.md#reference@L100-L102/1` | MUST NOT | Locator kinds and their structural rules are those of [encrypted-media.md](./encrypted-media.md#locator-kinds): `kind` is `1..64` lowercase ASCII bytes (`a-z`, `0-9`, `-`), `value` is `1..2176` valid UTF-8 bytes, and `(kind, value)` pairs MUST NOT repeat. (`features/ratchet-tree-reference.md` L100-L102) | uncovered |  |  |
| `features/ratchet-tree-reference.md#reference@L102-L104/2` | MUST | A `blossom-v1` locator in a reference MUST be the BUD-01 fetch URL `server_root \|\| "/" \|\| hash_hex`, with no extension, query, or fragment, where `server_root` is the endpoint's normalized base URL without trailing `/` and `hash_hex` is the lowercase hex `blob_sha256`: the form of encrypted media's fallback fetch URL. (`features/ratchet-tree-reference.md` L102-L104) | uncovered |  |  |
| `features/ratchet-tree-reference.md#reference@L109-L110/3` | MUST | The reference reveals the blob's hash, padded size, deadline, and fetch locations, so it MUST travel only inside an encrypted Welcome delivery (a transport Welcome envelope or a sibling Welcome inside the encrypted device group). (`features/ratchet-tree-reference.md` L109-L110) | uncovered |  |  |
| `features/ratchet-tree-reference.md#reference@L89-L89/4` | STRUCTURAL | \| `version` \| `1` \| (`features/ratchet-tree-reference.md` L89-L89) | uncovered |  |  |
| `features/ratchet-tree-reference.md#reference@L90-L90/5` | STRUCTURAL | \| `locators` \| 1 to 4 unique locators, each a locator kind and value, in the order the joiner tries them \| (`features/ratchet-tree-reference.md` L90-L90) | uncovered |  |  |
| `features/ratchet-tree-reference.md#reference@L91-L91/6` | STRUCTURAL | \| `blob_sha256` \| SHA-256 of the blob, the exact bytes stored and served, 32 bytes \| (`features/ratchet-tree-reference.md` L91-L91) | uncovered |  |  |
| `features/ratchet-tree-reference.md#reference@L92-L92/7` | STRUCTURAL | \| `blob_size` \| the blob's length in bytes, at least `64` and less than `2^32` \| (`features/ratchet-tree-reference.md` L92-L92) | uncovered |  |  |
| `features/ratchet-tree-reference.md#reference@L93-L93/8` | STRUCTURAL | \| `available_until` \| Unix time in seconds until which the inviter keeps the blob available \| (`features/ratchet-tree-reference.md` L93-L93) | uncovered |  |  |
| `features/ratchet-tree-reference.md#upload@L165-L166/1` | MUST | The inviter MUST authorize each blob's upload and deletion with a fresh ephemeral key used for no other blob and no other purpose, and keeps that key until it deletes the blob. (`features/ratchet-tree-reference.md` L165-L166) | uncovered |  |  |
| `features/ratchet-tree-reference.md#upload@L167-L168/2` | MUST NOT | The inviter MUST NOT authorize a blob operation with its account identity. (`features/ratchet-tree-reference.md` L167-L168) | uncovered |  |  |
| `features/ratchet-tree-reference.md#upload@L171-L173/3` | MUST | Before the inviter starts the Commit's publish obligation ([../protocol-core/publish-lifecycle.md](../protocol-core/publish-lifecycle.md)), at least one endpoint MUST have stored the blob and confirmed its hash. (`features/ratchet-tree-reference.md` L171-L173) | uncovered |  |  |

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
