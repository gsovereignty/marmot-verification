# Architectural findings in the Marmot protocol — 2027-01-01

Normative pin: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.
Instrument: the executable models in `protocol/` and `properties/` (six of them
rebuilt as state machines on 2027-01-01), plus scratch models derived from them.

These are **model-derived tensions offered for upstream review, not confirmed
upstream defects**, in the same sense as `reports/finding-P-CONV-PART-01.md`.
Each entry states what a client following the spec literally would do. Nothing
here was sent upstream.

Status column:
- **verified-by-reading** — the maintainer of this report re-read every cited
  sentence in `spec-source/` and agrees the trace follows from the text.
- **model-only** — a model counterexample exists and the citations look right,
  but the reasoning was not independently re-derived from the spec text.

| # | Finding | Severity | Status |
|---|---|---|---|
| 1 | Retention horizon is anchored on a tip that can move backwards | High | verified-by-reading |
| 2 | Push trigger reveals co-membership to the notification server | Medium-high | verified-by-reading |
| 3 | No effect identity for reinstating a withdrawn state notification | Medium | verified-by-reading |
| 4 | Publish-before-apply trusts a single relay's acknowledgement | Medium | model-only |
| 5 | Fanout obligation and receiver fetch set need never intersect | Medium | model-only |
| 6 | No cross-group reservation of a KeyPackage: orphan leaves | Medium | model-only |
| 7 | One device, two leaves through unrelated slots; orphan never rotated | Medium | model-only |
| 8 | A co-admin step-down can freeze governance behind a silent `Leaving` | Medium | verified-by-reading |
| 9 | Transport and durability disagree about abandoning a publish | Low-medium | model-only |

---

## 1. The retention horizon is anchored on a tip that can move backwards

**Statement.** The minimum retention set is defined relative to the *current*
canonical tip, and the rollback horizon is too. The canonical tip is not
monotone: the witness-quorum boost lets a shorter branch win. When the tip
falls, the horizon reaches one epoch further back than the set the client was
ever required to keep, so conformant pruning retroactively violates a MUST.

**Why the tip can fall.** `protocol-core/convergence.md` L319-325 gives
`effective_commit_depth = raw_commit_depth + (witness_quorum_met ?
max_witness_override_depth : 0)`, with `max_witness_override_depth = 1` in
policy v1 (L73). Branch selection (L334-339) compares effective depth first,
then "Witness quorum beats no quorum". A candidate forking at epoch 4 with tip
epoch 5 (raw depth 1, quorum met, effective 2) ties the canonical suffix
(epochs 5 and 6, raw depth 2, no quorum, effective 2) and wins on criterion 2.
The canonical tip moves from 6 to 5.

Nothing upstream claims the canonical epoch only advances: a search of
`protocol-core/` and `foundation/` finds no monotonicity statement. The cap at
L78-80 is justified only as stopping a branch from beating "an arbitrarily
longer valid commit branch", not as bounding a retreat of the tip.

**The hole.** `protocol-core/retained-history.md` L14 is a MUST: "A client MUST
retain enough state to replay candidate branches inside the group's rollback
horizon." L17-22 spells the minimum out as "each epoch inside
`max_rewind_commits` from the current tip". A client at tip 8 with
`max_rewind_commits = 5` satisfies this by retaining epochs 3..8; its retained
anchor is 3. One rollback puts the tip at 7, and epoch 2 is now inside the
horizon (7 − 2 = 5 ≤ 5). The client never had to keep epoch 2 and no longer
satisfies L14 — through no act of its own.

**The rules then disagree.** For a commit whose source epoch is 2:
- `retained-history.md` L53-54: older than the retained anchor, so it MUST get
  a `stale` disposition reported as `BeyondAnchor`.
- `retained-history.md` L55-56: inside the rollback horizon with the required
  state missing, so convergence MUST report `MissingRetainedAnchor` and move the
  group to `Unrecoverable`.
- `convergence.md` L441-444 repeats the second with no storage-loss qualifier.
- `durability.md` L164-165 and L166-169 present "outside its owning retention
  horizon, absence is not `Unrecoverable`" and "inside the rollback horizon,
  permanently missing, enters `Unrecoverable`" as if the two were disjoint.

`retained-history.md` L58-63 fences the second case with "*lost from storage*",
which on a careful reading excludes never-retained state and leaves `stale` the
answer. That fence appears in one document; `convergence.md` L441-444 carries
none. The two readings differ sharply in effect.

**What an implementation does wrong.** Taking the `Unrecoverable` reading, a
client bricks a healthy group — repair or rejoin only — after nothing worse
than conformant pruning and one witness-boosted branch switch. Taking the
`stale` reading, its usable horizon is silently `max_rewind_commits − 1`, and it
permanently discards a commit that its own horizon says is eligible.

**Not an artefact.** The selection arithmetic is the spec's own, on pinned v1
constants; no abstraction in any model is load-bearing. This repo's two models
of the same text resolve the overlap in opposite directions
(`P-RET-ANCHOR-01` chooses `stale`, `P-INB-MISSING-ANCHOR-01` chooses
`Unrecoverable` after adding "lost from storage"), which is itself evidence
that the text does not decide it.

**Suggested resolution.** Prune against
`tip − (max_rewind_commits + max_witness_override_depth)`, or define the
retention horizon against a monotone high-water tip, and state which of
`stale` and `MissingRetainedAnchor` wins when both conditions hold.

---

## 2. The push trigger reveals co-membership to the notification server

**Statement.** `features/push-notifications.md` L1293-1295 states a privacy
property the trigger shape contradicts: "A server holds no group state and
learns nothing about group membership or message content from a trigger."

A kind `446` trigger carries 1 to 32 chunks, at most 31 of them
`EncryptedTokenV2` records and at least one padding chunk (L1244-1247). The
server decrypts the chunks addressed to it — that is the point, it needs the
platform token to dispatch. Those records are the selected token records of the
member devices of **one group** registered with **that server**. Decrypting its
own chunks therefore hands the server a co-membership set of its registered
devices, once per notification, with timing.

The surrounding mitigations do not touch this. Padding (L1297-1300) obscures the
count, not the set. The retention rules ("MUST discard each decrypted device
token after its dispatch attempt", "MUST NOT persist ... recipient linkage") are
constraints on keeping the knowledge, not on gaining it, and a server that
ignores them is unobservable. The salted `token_fingerprint` (L175-202) is aimed
at correlating records across groups, a different problem.

**Related gap.** `transports/nostr.md` "Metadata exposed to the transport"
(L1003-1040) enumerates kinds 445, 1059, pairing wraps, 30443, 5 and 30078 and
omits kind `446`, although L944-947 defines its publication to the `relay_hint`
values of the selected token records. A relay named as a device's hint therefore
sees a gift wrap addressed to a named application's notification server every
time that device is woken. `security-considerations.md` SC-005 and SC-006 name
that section as the normative owner of this surface, so the omission is a gap
rather than a pointer elsewhere.

**Suggested resolution.** Weaken the claim to what the design delivers (the
server learns co-membership of its own registered devices, and is required to
discard it), or split triggers per device so no trigger names a set. Add kind
`446` to the metadata-exposure table.

---

## 3. No effect identity for reinstating a withdrawn state notification

**Statement.** A losing branch may win a later pass. When it does,
`convergence.md` L437-439 requires that "the state notifications still in effect
are exactly those derivable from the accepted commits on the selected branch" —
so a notification withdrawn when its commit was superseded must be in effect
again. The effect vocabulary in `durability.md` L196-204 has no way to say so.

A state notification's identity is the effect kind plus the commit's
`commit_digest` (plus a subject where one commit yields several). A withdrawal
is a separate kind over that identity. There is no reinstatement kind, and
re-emitting the original identity runs into L186-188, "duplicate replay MUST NOT
create a second effective delivery or state change", and L219-220, which says
re-emission reuses the same identity precisely so it can be deduplicated.

**Why this is a defect and not an implementation choice.** L207-212 offers two
conformant observation boundaries: an application acknowledgement for the
identity, or an equivalent recoverable projection. The projection survives a
flip-back; acknowledgement-based deduplication cannot, because the identity
carries no generation or pass counter and so cannot distinguish "same effect
delivered again" from "effect reinstated after withdrawal". The spec presents
the two options as equivalent, and they are not.

A client choosing the first option — the one the spec names first — shows a
group-state change such as an admin's member removal as reverted while canonical
state says it happened, contradicting L437-439. Because the acknowledgement is
durable, the divergence survives restart.

A related collision: a branch-recovery notification not attributed to one commit
is identified by the superseded tip digest and the selected tip digest
(L201-204), so a third flip between the same two branches reuses the identity of
the first.

**Suggested resolution.** Add a generation or pass counter to the effect
identity, or define an explicit reinstatement effect kind, or state that the
acknowledgement boundary is not conformant where branches can be re-selected.

---

## 4. Publish-before-apply trusts a single relay's acknowledgement

A relay that answers `OK true` without storing the event satisfies the
acknowledgement definition in `transports/nostr.md` L949, which releases the
apply step under `protocol-core/publish-lifecycle.md` L54-58. The only contrary
evidence is barred: L952-953 says a REQ that does not return the event "shows
nothing" and a client MUST NOT treat it as evidence that publication failed. A
one-relay routing list is explicitly valid (`app-components/nostr-routing-v1.md`
L85). The sender then advances its epoch alone and permanently, since v1 gives
non-admins no External Commit path (`protocol-core/group-messaging.md` L60) and
repair-by-Welcome is forbidden (`protocol-core/joining.md` L144-149).

An honest relay that crashes after acknowledging is observationally identical,
so this is not only an adversarial case. `nostr-routing-v1.md` L86-88
acknowledges unavailability and censorship, not an acknowledgement that lies.

---

## 5. The fanout obligation and the receiver's fetch set need never intersect

A target is complete after "at least one publication attempt" and the obligation
ends at the event's authenticated expiration (`transports/nostr.md` L929-931);
retrying is optional (L932-933); a later routing rotation does not rewrite the
obligation (L924-925). On the receiving side, fetching from every relay in the
routing state is explicitly not an interoperability requirement (L898-900).
Nothing requires the sender's successful relay set and a receiver's fetch set to
meet, so a conformant sender and a conformant receiver can miss each other, and
expiry licenses the one relay that holds the event to drop it.

---

## 6. Nothing reserves a published KeyPackage across groups

Selection (`foundation/key-packages.md` L230-290) takes validity, compatibility,
freshness and ranking as inputs; there is no consumption or reservation input.
Two inviters can each select the same non-last-resort KeyPackage and each
publish a valid Add commit before sending their Welcome
(`protocol-core/joining.md` L19-21), so both leaves become canonical. The device
joins one group and deletes the `init_key` (L304-305), making the second Welcome
undecryptable forever. The second group keeps a leaf nobody holds keys for, MLS
keeps encrypting path secrets to it, and no rule cleans it up: the inviter "MAY
retry" (L183-186) with no defined way to learn it must. The undecryptable-Welcome
trade-off at L316-320 is scoped to superseded *last-resort* packages.

---

## 7. One device can hold two leaves through unrelated slots

`transports/nostr.md` L754-758 has an inviter treat each unrelated slot as a
separate logical device, and L793-794 says deletion is cleanup, not revocation.
Upstream acknowledges the resulting duplicate and claims the mitigation that
"the device can join through only one Welcome". That mitigation is where the
problem lands: the second Welcome is rejected for a known group id "without
rotating or deleting the referenced KeyPackage" (`joining.md` L144-149, L183-186).
The group therefore keeps a leaf the device never activated, whose key is never
rotated by any Update, counted in the roster and tree, and which the device does
not know exists. The orphan leaf is not acknowledged anywhere found.

---

## 8. A co-admin's step-down can freeze governance behind a silent `Leaving`

The rule that the last active admin must designate a successor is enforced only
when a leave is *accepted* (`protocol-core/member-departure.md` L60-62). A
departing admin enters `Leaving` locally, before anything reaches the wire
(L71-73), so peers cannot see it. A second admin may then validly step down —
`app-components/admin-policy-v1.md` L89-90 only requires that one other active
admin remain, and the silently-leaving account qualifies. Canonical state now
makes the leaving account the last active admin, and its leave is blocked: it
"MUST NOT generate any new message in that group: no SelfRemove, admin-policy
update, other proposal, Commit or application message" (L110-115). Every
admin-gated action is then unavailable to everyone.

The spec does provide an escape, so this is a hazard rather than a deadlock: the
user of the blocked client MAY cancel the leave (L123-127), after which that
account acts as an ordinary admin again. The weaknesses are that recovery
depends on a human action on one specific device, that the device may not
present the situation as needing action, and that no other member can see why
the group has become unmanageable.

---

## 9. Transport and durability disagree about abandoning a publish

`transports/nostr.md` L935-937 defines abandonment per target — a target to
which no event was ever sent is complete, and a rejecting `OK` is not such a
record. Read alone, it invites abandoning a partially attempted obligation.
`protocol-core/durability.md` scopes case 1 to "Prepared with no possible
external publish" (L76-77) and puts any transmitted attempt in case 2, where the
client stays in `PendingPublish` and assumes neither success nor failure
(L78-82, L90-91). This repo's model takes the strict reading; the disagreement
is in the spec text.

---

## Candidates examined and discarded

- `Settled` claimed while transport history is unsynchronized: explicitly
  decoupled (`group-state.md` L183-184, `inbound-processing.md` L76-78).
- A `resource_refused` object swallowed as a terminal duplicate: closed by
  `foundation/errors.md` L69-72 and L88-90.
- Zero active admins: unreachable, because the non-empty and coupling checks are
  resulting-state checks on every commit (`admin-policy-v1.md` L64-66, L37-39).
- Two admins stepping down concurrently: siblings at one epoch, so convergence
  picks one.
- A Welcome issued before a removal commit: the joiner catches up and realizes
  the removal; it gains nothing it did not hold at that epoch.
- An admin-removed device re-added by a sibling device: stated design
  (`account-devices-v1.md` L219-221).
- Disband notification never withdrawn when its branch loses: deliberate
  (`inbound-processing.md` L141-142).
- A relay serving another group's event under the `#h` filter: blocked by
  receiver validation (`transports/nostr.md` L900-901).
- A single withholding relay downgrading a PQ Welcome: acknowledged at L549-552,
  though no EOSE-completeness rule exists for KeyPackage selection as it does for
  the kind 30078 backup pointer (L881-889).

## Not checked

- Multi-client divergence under finding 1: `protocol/convergence.qnt` pins one
  retained anchor for every client and models no pruning, so differing anchors
  are structurally unreachable there. Note that the safety guarantee
  (`convergence.md` L16-19) is conditioned on clients starting from the same
  retained anchor, so differing anchors fall outside it rather than violating it.
- A joiner added on a branch that later loses convergence.
- Proof validity windows against epoch advance; `features/device-pairing.md`;
  `foundation/identity.md`.
- The push gossip and repair flows (kinds 447-449, 451) and `marmot-push-v2`
  negotiation.
- Findings 4 to 7 and 9 rest on bounded falsification at 5 to 8 steps; no
  passing claim is made from those runs.
