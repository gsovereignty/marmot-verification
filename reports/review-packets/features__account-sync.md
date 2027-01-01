# Independent review packet — features/account-sync.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `draft`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 36; uncovered: 36.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `features/account-sync.md#broadcasts@L371-L372/1` | MAY | It MAY send one at other times, such as when it comes back after a long time away or finds that a device-group message expired before it read it. (`features/account-sync.md` L371-L372) | uncovered |  |  |
| `features/account-sync.md#continuity-across-reinit@L1262-L1268/1` | MAY | Clients MAY locally initialize `pin`, `mute`, and `archive` for `new_group_id` from `G_old`'s held values and version changes independently on `G_new`, and `G_new` inherits `G_old`'s accepted invitation decision without creating a new external invite prompt ONLY when joined through an authenticated Epoch-1 `ReInit` `Welcome` ([../protocol-core/reinit.md#receiver-validation-of-reinit-welcomes](../protocol-core/reinit.md#receiver-validation-of-reinit-welcomes)) or a trusted `0x800e` sibling hand-off ([./device-group.md#receiving-a-sibling-welcome](./device-group.md#receiving-a-sibling-welcome)) — never on unauthenticated external Epoch `>= 2` invitations. (`features/account-sync.md` L1262-L1268) | uncovered |  |  |
| `features/account-sync.md#continuity-across-reinit@L1269-L1272/2` | MUST NOT | - **No duplicate `G_old` backfill after sibling or recovery join:** when a device that already held `G_old` history joins `G_new` at Epoch `>= 2` via a trusted `0x800e` sibling add or an explicit-consent ordinary re-add after partition recovery or abandonment, any history delivery for `G_new` sends only stretches keyed by `new_group_id` and MUST NOT resend `G_old` stretches the device already retains locally under `old_group_id`. (`features/account-sync.md` L1269-L1272) | uncovered |  |  |
| `features/account-sync.md#continuity-across-reinit@L1273-L1275/3` | MAY | - **Archive retention and secret hygiene:** unlike a `Disbanded` chat, a backup restore MAY import historical stretches for a `Reinitialized` predecessor `old_group_id` linked via retained `ReInitInfo` alongside active `new_group_id`; erased `resumption_psk_secret` values MUST NOT enter backup archives. (`features/account-sync.md` L1273-L1275) | uncovered |  |  |
| `features/account-sync.md#continuity-across-reinit@L1273-L1275/3.2` | MUST NOT | - **Archive retention and secret hygiene:** unlike a `Disbanded` chat, a backup restore MAY import historical stretches for a `Reinitialized` predecessor `old_group_id` linked via retained `ReInitInfo` alongside active `new_group_id`; erased `resumption_psk_secret` values MUST NOT enter backup archives. (`features/account-sync.md` L1273-L1275) | uncovered |  |  |
| `features/account-sync.md#history-bundles@L525-L525/1` | MAY | A client MAY show which device a message was imported from. (`features/account-sync.md` L525-L525) | uncovered |  |  |
| `features/account-sync.md#history-bundles@L528-L528/2` | SHOULD NOT | A client SHOULD NOT count imported messages as unread. (`features/account-sync.md` L528-L528) | uncovered |  |  |
| `features/account-sync.md#history-deliveries@L609-L609/1` | MAY | - A device MAY bound how many deliveries one history takes. (`features/account-sync.md` L609-L609) | uncovered |  |  |
| `features/account-sync.md#history-deliveries@L642-L643/2` | MAY | A device MAY bound how many deliveries it keeps this way, and it MAY fetch a kept delivery's blob before or after it joins. (`features/account-sync.md` L642-L643) | uncovered |  |  |
| `features/account-sync.md#history-deliveries@L642-L643/2.2` | MAY | A device MAY bound how many deliveries it keeps this way, and it MAY fetch a kept delivery's blob before or after it joins. (`features/account-sync.md` L642-L643) | uncovered |  |  |
| `features/account-sync.md#history-keys@L412-L413/1` | MAY | - a device whose entry has no history key, or another one, writes its own in an update of its own entry, which MAY carry other changes to that entry, such as its next KeyPackage announcement. (`features/account-sync.md` L412-L413) | uncovered |  |  |
| `features/account-sync.md#history-keys@L415-L416/2` | MUST NOT | A device MUST NOT change the `history_key` of another device's entry; an update that replaces another device's entry for another reason, such as a rename, carries that entry's `history_key` as it was. (`features/account-sync.md` L415-L416) | uncovered |  |  |
| `features/account-sync.md#invitation-decisions@L150-L151/1` | MUST | A client MUST capture the original successfully validated context, before later group state can replace it, and persist its association with the installed local copy in the successful admission. (`features/account-sync.md` L150-L151) | uncovered |  |  |
| `features/account-sync.md#invitation-decisions@L151-L152/2` | MUST NOT | It MUST NOT write an identity on a rejected join or invent one when serialization or length conversion fails. (`features/account-sync.md` L151-L152) | uncovered |  |  |
| `features/account-sync.md#invitation-decisions@L170-L171/9` | DECLARATIVE | No public founding Commit carrier is required for the identity. (`features/account-sync.md` L170-L171) | uncovered |  |  |
| `features/account-sync.md#invitation-decisions@L174-L175/3` | MUST NOT | It MUST NOT derive a replacement from the later sibling Add's context. (`features/account-sync.md` L174-L175) | uncovered |  |  |
| `features/account-sync.md#invitation-decisions@L183-L184/4` | MUST NOT | A client MUST NOT seed them from its current epoch, time, route, account presence or a decision carrying only the same chat id. (`features/account-sync.md` L183-L184) | uncovered |  |  |
| `features/account-sync.md#invitation-decisions@L257-L259/5` | MUST | A client MUST durably record the winning decision, its owed broadcast and necessary decline work before external side effects; a received winner is merged durably before applying it. (`features/account-sync.md` L257-L259) | uncovered |  |  |
| `features/account-sync.md#invitation-decisions@L263-L264/6` | MUST NOT | A higher-version accept can replace the replicated value but MUST NOT cancel an already requested Leave or resurrect membership. (`features/account-sync.md` L263-L264) | uncovered |  |  |
| `features/account-sync.md#invitation-decisions@L267-L268/7` | MUST NOT | **Automatic sibling Adds.** A client that knows a winning decline for its current authenticated admission generation MUST NOT start a new automatic sibling Add from that admission. (`features/account-sync.md` L267-L268) | uncovered |  |  |
| `features/account-sync.md#invitation-decisions@L271-L272/8` | MUST | A winning-value change MUST cause the affected chat's existing automatic Add eligibility to be reconsidered even when no MLS epoch changes. (`features/account-sync.md` L271-L272) | uncovered |  |  |
| `features/account-sync.md#messages@L319-L320/1` | MUST | A sender with multiple retained generations for one chat MUST flush the current update before appending the next invite for that chat, then continue in a new update. (`features/account-sync.md` L319-L320) | uncovered |  |  |
| `features/account-sync.md#messages@L320-L321/2` | MUST NOT | It enumerates every retained generation; it MUST NOT replace, discard or repeatedly select only the first generation. (`features/account-sync.md` L320-L321) | uncovered |  |  |
| `features/account-sync.md#recovery-key-v1-legacy-restore-and-unreplaced-v1-keys@L841-L842/1` | MUST NOT | It MUST NOT write the words, the entropy or the private half to persistent storage of any kind, and MUST NOT send them anywhere. (`features/account-sync.md` L841-L842) | uncovered |  |  |
| `features/account-sync.md#recovery-key-v1-legacy-restore-and-unreplaced-v1-keys@L841-L842/1.2` | MUST NOT | It MUST NOT write the words, the entropy or the private half to persistent storage of any kind, and MUST NOT send them anywhere. (`features/account-sync.md` L841-L842) | uncovered |  |  |
| `features/account-sync.md#recovery-key@L685-L688/1` | SHOULD | A client selects the version from the user's word count (`24` words for v2; `12` words for v1) during restore, and from the roster's `recovery_public_key` encoding when reading or writing backups; if the roster still holds a 32-byte v1 key, a writer keeps writing v1 backups until the user replaces the words, and clients SHOULD prompt replacement to upgrade archives to v2. (`features/account-sync.md` L685-L688) | uncovered |  |  |
| `features/account-sync.md#restoring-history-from-backups@L1247-L1248/1` | MUST NOT | A device MUST NOT write their plaintext values to persistent storage, logs, debug output or diagnostics, or send those plaintext values off the device. (`features/account-sync.md` L1247-L1248) | uncovered |  |  |
| `features/account-sync.md#security-considerations@L1296-L1298/1` | MUST NOT | A device MUST NOT publish a group id it learned either way through a transport envelope, and an item or a delivery is not evidence that the device is, or may become, a member of that chat. (`features/account-sync.md` L1296-L1298) | uncovered |  |  |
| `features/account-sync.md#security-considerations@L1314-L1314/3` | DECLARATIVE | Retained generations have no expiry or count limit, and different generations of one chat require separate updates. (`features/account-sync.md` L1314-L1314) | uncovered |  |  |
| `features/account-sync.md#security-considerations@L1347-L1348/2` | MUST NOT | A device MUST NOT publish a group id it learned from an index, as for small state. (`features/account-sync.md` L1347-L1348) | uncovered |  |  |
| `features/account-sync.md#sending@L330-L331/1` | MAY | It MAY combine several items in one update, and MAY wait a few seconds to combine read positions that move quickly, since only the furthest one matters. (`features/account-sync.md` L330-L331) | uncovered |  |  |
| `features/account-sync.md#sending@L330-L331/1.2` | MAY | It MAY combine several items in one update, and MAY wait a few seconds to combine read positions that move quickly, since only the furthest one matters. (`features/account-sync.md` L330-L331) | uncovered |  |  |
| `features/account-sync.md#sending@L338-L339/2` | MAY | A device that does not keep which items an update carried MAY instead send every item it holds again. (`features/account-sync.md` L338-L339) | uncovered |  |  |
| `features/account-sync.md#sending@L342-L343/3` | MAY | - A device that cannot tell whether a withdrawn device-group message was an update or a broadcast request MAY treat it as both. (`features/account-sync.md` L342-L343) | uncovered |  |  |
| `features/account-sync.md#the-account-s-recovery-key@L873-L876/1` | MUST NOT | An update that sets the account entry replaces it whole, so the account entry changes only by compare-and-set: the update is computed from the entry as the device read it, and a device MUST NOT commit it on a roster whose account entry, at the tip of the selected branch ([../protocol-core/convergence.md](../protocol-core/convergence.md)), is not the one it read. (`features/account-sync.md` L873-L876) | uncovered |  |  |
| `features/account-sync.md#writing-backups@L1105-L1106/1` | MAY | The writer MAY bound how many bundles one chat takes; it then keeps the newest bundles and leaves the older history out. (`features/account-sync.md` L1105-L1106) | uncovered |  |  |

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
