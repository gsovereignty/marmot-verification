// Nostr transport v1: relay delivery, publish fanout, subscription and
// KeyPackage selection / Welcome downgrade resistance as one state machine.
//
// Upstream: spec-source/transports/nostr.md
//   L510-L511  Welcome decode failure leaves K untouched
//   L528-L570  Selection, downgrade resistance, and fallback
//   L583-L585  inline versus external ratchet tree above the 64 KiB threshold
//   L699-L707  client tag is display metadata only
//   L726-L765  relay discovery, publication slots, logical devices
//   L767-L794  slot deletion
//   L891-L917  subscriptions and fetch rules
//   L919-L959  publish targets and acknowledgements
//   L990-L999  relays may redeliver; several relays duplicate
//
// Actors: one publisher (group member sending one signed kind 445 event),
// three relays, one subscriber, one invitee account publishing KeyPackage
// events, one inviter, one Welcome receiver, and an adversary that controls
// relay behaviour and can inject Welcome deliveries and transport junk.
//
// Network: `env.to_relay` and `env.to_pub` are persistent message sets. A
// message in the set may be delivered at any later step, any number of times,
// in any order, or never. That gives loss, delay, duplication, reordering and
// replay without a separate action for each.
module nostr_transport_delivery {

  // ------------------------------------------------------------------
  // Domains
  // ------------------------------------------------------------------

  type Relay = str
  pure val Relays: Set[Relay] = Set("r1", "r2", "r3")

  // Upstream ambiguity (reported): nostr.md L929-L930 says a target stays
  // outstanding "until the sender has made at least one publication attempt",
  // while L949-L951 says a publish to a relay is acknowledged when the relay
  // returns the exact event in answer to a REQ. A relay can hold the event
  // without an attempt (another relay forwarded it). false = strict reading:
  // only an attempt or a recorded policy prohibition completes a target.
  // true = a REQ hit from the target also completes it.
  pure val REQ_HIT_COMPLETES_TARGET: bool = false

  // nostr.md L104: the h tag value of the subscribed group.
  pure val GROUP_H: str = "G"

  // Relay response to the publisher. kind is one of
  //   "ok_accept"  NIP-01 OK accepting the event           (L949)
  //   "ok_reject"  NIP-01 OK rejecting the event           (L951)
  //   "req_hit"    the event returned in answer to a REQ   (L950)
  //   "req_miss"   a REQ that ended without the event      (L951-L952)
  // ev is the event the response is about. BOGUS_EVENT stands for an event
  // that is not the publisher's exact signed event (wrong id or signature).
  type Resp = { relay: Relay, kind: str, ev: int }
  type Attempt = { relay: Relay, ev: int }
  pure val BOGUS_EVENT: int = 99

  // A kind 445 event as the subscriber sees it. mid 0 is transport junk.
  type GroupEvent = { mid: int, h: str, sig_ok: bool }
  pure val JunkEvents: Set[GroupEvent] = Set(
    { mid: 0, h: "X", sig_ok: true },       // valid event of another group
    { mid: 0, h: GROUP_H, sig_ok: false },  // right h tag, bad id or signature
    { mid: 0, h: GROUP_H, sig_ok: true }    // valid envelope from a non-member (L187-L188)
  )

  // KeyPackage candidate events of the invitee account (kind 30443).
  //   slot        "P" primary slot, "S" derived secondary slot of the same
  //               logical device, "U" unrelated extra slot (L752-L758)
  //   created_at  1..3
  //   wrap        0x8014 state per L534-L548:
  //               "valid"      valid entry in KeyPackage.extensions (case 1)
  //               "malformed"  malformed or unsupported entry (case 2)
  //               "leaf_only"  LeafNode.app_components lists 0x8014 without
  //                            the extension entry (case 2)
  //               "absent"     absent from both (case 3)
  //   client_tag  "none", "ok" or "bad" (L699-L707)
  //   rtref       advertises 0xf2e1 ratchet_tree_reference (L583-L585)
  type Cand = { slot: str, created_at: int, wrap: str, client_tag: str, rtref: bool }
  pure val Cands: int -> Cand = Map(
    1 -> { slot: "P", created_at: 1, wrap: "absent",    client_tag: "none", rtref: false },
    2 -> { slot: "P", created_at: 2, wrap: "valid",     client_tag: "ok",   rtref: true },
    3 -> { slot: "P", created_at: 3, wrap: "malformed", client_tag: "none", rtref: true },
    4 -> { slot: "P", created_at: 2, wrap: "leaf_only", client_tag: "none", rtref: true },
    5 -> { slot: "S", created_at: 1, wrap: "valid",     client_tag: "none", rtref: true },
    6 -> { slot: "U", created_at: 1, wrap: "absent",    client_tag: "none", rtref: false },
    7 -> { slot: "P", created_at: 1, wrap: "absent",    client_tag: "bad",  rtref: false },
    8 -> { slot: "P", created_at: 3, wrap: "absent",    client_tag: "none", rtref: true }
  )
  pure val CandIds: Set[int] = Set(1, 2, 3, 4, 5, 6, 7, 8)

  // The one kind 5 slot deletion request of the model: it names the primary
  // slot address and has this created_at (L779-L788).
  pure val DELETION_CREATED_AT: int = 2

  // A Welcome delivery reaching the receiver. kind is 442 or 444. ok is false
  // when decoding, padding or payload validation fails (L510-L511). honest is
  // true when the modelled inviter sent it.
  type Welcome = { kp: int, kind: int, ok: bool, honest: bool }

  // ------------------------------------------------------------------
  // State
  // ------------------------------------------------------------------

  type Publisher = {
    created: bool,
    event_id: int,               // 0 before the event is signed
    snapshot: Set[Relay],        // durable: relay targets snapshotted at signing (L924)
    attempted: Set[Relay],       // durable: at least one attempt made (L929-L930)
    prohibited: Set[Relay],      // durable: recorded policy prohibition (L930)
    never_sent: Set[Relay],      // durable: recorded that no event was ever sent (L936-L937)
    acked: Set[Relay],           // volatile endpoint report (L953-L954)
    failed: Set[Relay],          // volatile endpoint report (L953-L954)
    lifecycle: str,              // "Stable" | "PendingPublish" | "Applied"
    fanout_done: bool,           // durable: the fanout obligation has ended (L930-L931)
    abandoned: bool              // durable: abandoned under durability.md case 1
  }

  type Env = {
    routing: Set[Relay],         // relay list in the current routing state (L921)
    policy: Set[Relay],          // relays local safety policy currently permits
    expired: bool,               // the transport object reached authenticated expiration
    to_relay: Set[Attempt],
    to_pub: Set[Resp],
    store: Relay -> Set[int],    // publisher event ids each relay holds
    sub_accepted: Set[{ relay: Relay, ev: GroupEvent }]
  }

  type KpWorld = {
    store: Relay -> Set[int],    // candidate events each relay holds
    deletion: Set[Relay],        // relays holding the slot deletion request
    dev_d: int,                  // invitee device: retained d_primary, 0 = none yet
    dev_next: int,               // next fresh random slot id
    observed: Set[int],          // inviter: every candidate event received
    held: Set[int],              // inviter: candidates that passed validation
    holds_deletion: bool,        // inviter holds the deletion request
    inviter_strict: bool,        // strict PQ-Welcome-required local policy (L555-L558)
    commit_made: bool,
    sel: Set[int],               // KeyPackages the Commit added
    ext_tree: bool,              // Commit uses 0xf2e1 external ratchet tree
    big: bool,                   // Welcome above the inline 64 KiB threshold
    welcomes: Set[Welcome],      // Welcome deliveries in flight (persistent)
    recv_strict: bool,           // receiver opt-in strict PQ-Welcome-only policy (L566-L567)
    consumed: Set[int]           // receiver: KeyPackages consumed by a join
  }

  // Ghost history. Properties read it; no action guard does.
  type Ghost = {
    snapshot0: Set[Relay],       // targets at signing time
    signed0: int,                // id of the event as first signed
    sent: Set[Attempt],          // every publish attempt ever transmitted
    received: Set[Resp],         // every response the publisher processed
    applied_ever: bool,          // canonical apply happened
    denied: Set[Relay],          // snapshot relays policy prohibited at some point
    restarted: bool,             // publisher crashed and restarted after signing
    restarted_outstanding: bool, // ... while a permitted target had no attempt
    early_ack: bool,             // an ack was processed while a permitted target had no attempt
    rotated: bool,               // routing changed after signing
    sub_delivered: Set[{ relay: Relay, ev: GroupEvent }],
    sub_withheld: Set[Relay],    // relays that held the event and answered without it
    dev_slots: Set[int],         // every d_primary value the invitee device generated
    dev_restarted: bool,
    dev_published_after_restart: bool,
    observed_at_commit: Set[int],
    deletion_at_commit: bool,
    delivered: Set[Welcome]      // Welcome deliveries the receiver processed
  }

  type World = { pub: Publisher, env: Env, kp: KpWorld, gh: Ghost }

  // One state variable; the four parts are read through these names.
  var s: World
  val pub: Publisher = s.pub
  val env: Env = s.env
  val kp: KpWorld = s.kp
  val gh: Ghost = s.gh

  // ------------------------------------------------------------------
  // Publisher rules (nostr.md L919-L955)
  // ------------------------------------------------------------------

  // L929-L930, L936-L937: a target is complete once the sender has made at
  // least one publication attempt, or recorded that current local policy
  // prohibits contacting it, or (after abandonment) recorded that no event
  // was ever sent to it.
  pure def targetComplete(p: Publisher, r: Relay): bool =
    or {
      r.in(p.attempted),
      r.in(p.prohibited),
      p.abandoned and r.in(p.never_sent),
      REQ_HIT_COMPLETES_TARGET and r.in(p.acked)
    }

  // L930-L931: the obligation ends when every target is complete or the
  // transport object reaches its authenticated expiration. L927-L929: a first
  // accepted acknowledgement does not end it.
  pure def fanoutMayEnd(p: Publisher, expired: bool): bool =
    expired or p.snapshot.forall(r => targetComplete(p, r))

  // L949-L951: acknowledged by an accepting OK, or by the exact event
  // returned in answer to a REQ. Anything else is not an acknowledgement.
  pure def isAckFor(p: Publisher, m: Resp): bool =
    m.ev == p.event_id and (m.kind == "ok_accept" or m.kind == "req_hit")

  // L951-L953: a rejecting OK is a failure report; a REQ that ends without
  // the event MUST NOT be treated as evidence that publication failed.
  pure def isFailureFor(p: Publisher, m: Resp): bool =
    m.ev == p.event_id and m.kind == "ok_reject"

  // L928, L931-L933: the first accepted acknowledgement can satisfy the
  // publish lifecycle; later fanout does not return the group to
  // PendingPublish or undo canonical apply.
  pure def afterAck(p: Publisher, r: Relay): Publisher =
    { ...p, acked: p.acked.union(Set(r)),
      lifecycle: if (p.lifecycle == "PendingPublish") "Applied" else p.lifecycle }

  pure def afterRejection(p: Publisher, r: Relay): Publisher =
    { ...p, failed: p.failed.union(Set(r)) }

  // L924-L925: a later routing rotation does not rewrite the fanout
  // obligation.
  pure def afterRotation(p: Publisher, newRouting: Set[Relay]): Publisher =
    p

  // L924-L925, L929: the serialized event, the snapshot and per-target
  // attempt status are durable. Endpoint acknowledgement reports are not
  // (durability.md L78-L82).
  pure def afterRestart(p: Publisher): Publisher =
    { ...p, acked: Set(), failed: Set() }

  // L935-L937 with durability.md L76-L77 (case 1, "prepared with no possible
  // external publish"): abandonment needs a record that no event was ever
  // sent. A rejecting OK is not such a record.
  pure def mayAbandon(p: Publisher): bool =
    p.lifecycle == "PendingPublish" and p.attempted == Set()

  // ------------------------------------------------------------------
  // Subscriber rule (nostr.md L897-L901, L138)
  // ------------------------------------------------------------------

  // The relay-side #h filter does not replace receiver validation of the
  // signed event and the exact h tag.
  pure def subscriberAccepts(e: GroupEvent): bool =
    e.sig_ok and e.h == GROUP_H

  // ------------------------------------------------------------------
  // Inviter rules (nostr.md L528-L558, L583-L585, L699-L707, L752-L791)
  // ------------------------------------------------------------------

  // L534-L548: a valid 0x8014 entry or a genuine absence is usable; a
  // malformed or unsupported entry, or a LeafNode listing without the
  // extension entry, is rejected during KeyPackage validation (L540-L541).
  pure def wrapAcceptable(c: Cand): bool =
    c.wrap == "valid" or c.wrap == "absent"

  // L702-L707: the client tag does not affect KeyPackage validity.
  pure def inviterValidates(id: int): bool =
    wrapAcceptable(Cands.get(id))

  // L779-L788: a request naming the primary slot applies to that slot and to
  // the derived secondary slot, and covers events whose created_at is at or
  // before the request's created_at.
  pure def deletionCovers(id: int): bool =
    (Cands.get(id).slot == "P" or Cands.get(id).slot == "S") and
      Cands.get(id).created_at <= DELETION_CREATED_AT

  // L549-L552: an older pre-0x8014 candidate MUST NOT be selected when a
  // newer valid 0x8014-bearing candidate in the same slot has been observed.
  pure def olderThanObservedPq(held: Set[int], id: int): bool =
    Cands.get(id).wrap == "absent" and held.exists(n => and {
      Cands.get(n).wrap == "valid",
      Cands.get(n).slot == Cands.get(id).slot,
      Cands.get(n).created_at > Cands.get(id).created_at
    })

  // L752-L758 with foundation/key-packages.md L232-L235: the primary slot and
  // its derived secondary slots are one logical device; an unrelated slot is
  // treated as a separate logical device.
  pure def logicalDevice(id: int): str =
    if (Cands.get(id).slot == "U") "unrelated" else "canonical"

  // L555-L557: under a strict PQ-Welcome-required local policy the inviter
  // MUST exclude non-0x8014 KeyPackages before committing.
  pure def strictAllows(strict: bool, sel: Set[int]): bool =
    strict implies sel.forall(c => Cands.get(c).wrap == "valid")

  // L583-L585: external ratchet-tree delivery only when every added
  // KeyPackage advertises 0xf2e1; otherwise stay inline.
  pure def treeSourceAllowed(sel: Set[int], ext: bool): bool =
    ext implies sel.forall(c => Cands.get(c).rtref)

  // L535-L537, L553-L555: kind 442 for a KeyPackage with a valid 0x8014
  // entry, never downgraded; legacy kind 444 for a non-0x8014 KeyPackage
  // only, never downgrading sibling 0x8014 deliveries of the same Commit.
  pure def welcomeKindFor(sel: Set[int], c: int): int =
    if (Cands.get(c).wrap == "valid") 442 else 444

  // ------------------------------------------------------------------
  // Invitee device rule (nostr.md L741-L750)
  // ------------------------------------------------------------------

  // d_primary is created once and retained for the device's lifetime; a
  // device MUST NOT generate an unrelated second random d.
  pure def deviceSlotAfterRestart(d: int): int =
    d

  // ------------------------------------------------------------------
  // Receiver rules (nostr.md L510-L511, L565-L570)
  // ------------------------------------------------------------------

  // L565-L567: by default both kinds are accepted; only the opt-in strict
  // receiver policy refuses legacy kind 444.
  pure def refusesLegacy(strict: bool, m: Welcome): bool =
    strict and m.kind == 444

  // L510-L511, L566-L570: a rejected or refused delivery leaves the
  // KeyPackage untouched.
  pure def consumedAfterRejectedDelivery(consumed: Set[int], m: Welcome): Set[int] =
    consumed

  // L535-L536, L510-L511: a kind 442 delivery opens only under the target
  // KeyPackage's 0x8014 wrap key; one that matches no local wrap key is
  // silently ignored as a non-target delivery.
  pure def opensForReceiver(m: Welcome): bool =
    m.kind == 444 or Cands.get(m.kp).wrap == "valid"

  // ------------------------------------------------------------------
  // Init
  // ------------------------------------------------------------------

  // The world the actors start in: the routing relay list, local policy,
  // what each relay already holds for the invitee account, and each side's
  // local Welcome policy.
  action initWith(routing0: Set[Relay], policy0: Set[Relay],
                  k1: Set[int], k2: Set[int], k3: Set[int], del0: Set[Relay],
                  invStrict: bool, recvStrict: bool): bool =
    all {
      s' = {
        pub: {
        created: false, event_id: 0, snapshot: Set(), attempted: Set(),
        prohibited: Set(), never_sent: Set(), acked: Set(), failed: Set(),
        lifecycle: "Stable", fanout_done: false, abandoned: false
      },
        env: {
        routing: routing0, policy: policy0, expired: false,
        to_relay: Set(), to_pub: Set(),
        store: Relays.mapBy(r => Set()),
        sub_accepted: Set()
      },
        kp: {
        store: Map("r1" -> k1, "r2" -> k2, "r3" -> k3),
        deletion: del0, dev_d: 0, dev_next: 1,
        observed: Set(), held: Set(), holds_deletion: false,
        inviter_strict: invStrict,
        commit_made: false, sel: Set(), ext_tree: false, big: false,
        welcomes: Set(), recv_strict: recvStrict, consumed: Set()
      },
        gh: {
        snapshot0: Set(), signed0: 0, sent: Set(), received: Set(),
        applied_ever: false, denied: Set(), restarted: false,
        restarted_outstanding: false, early_ack: false, rotated: false,
        sub_delivered: Set(), sub_withheld: Set(),
        dev_slots: Set(), dev_restarted: false, dev_published_after_restart: false,
        observed_at_commit: Set(), deletion_at_commit: false,
        delivered: Set()
      }
      }
    }

  action init = {
    nondet routing0 = Relays.powerset().exclude(Set(Set())).oneOf()
    nondet policy0 = Relays.powerset().oneOf()
    nondet k1 = CandIds.powerset().oneOf()
    nondet k2 = CandIds.powerset().oneOf()
    nondet k3 = CandIds.powerset().oneOf()
    nondet del0 = Relays.powerset().oneOf()
    nondet invStrict = Set(true, false).oneOf()
    nondet recvStrict = Set(true, false).oneOf()
    initWith(routing0, policy0, k1, k2, k3, del0, invStrict, recvStrict)
  }

  // ------------------------------------------------------------------
  // Publisher actions
  // ------------------------------------------------------------------

  // L921-L925: sign the event, snapshot the applicable relay target list and
  // durably record the event plus per-target attempt status.
  action pubCreate = all {
    not(pub.created),
    s' = {
      pub: { ...pub, created: true, event_id: 1, snapshot: env.routing,
             lifecycle: "PendingPublish" },
      env: env,
      kp: kp,
      gh: { ...gh, snapshot0: env.routing, signed0: 1,
            denied: env.routing.exclude(env.policy) }
    }
  }

  // L927: attempt publication of the same signed event to a snapshotted relay
  // that local policy permits. Retrying an attempted target is transport or
  // local policy (L932-L933), so it is allowed here.
  action pubAttempt(r: Relay): bool = all {
    pub.created, not(pub.abandoned), not(env.expired),
    r.in(pub.snapshot), r.in(env.policy),
    s' = {
      pub: { ...pub, attempted: pub.attempted.union(Set(r)) },
      env: { ...env, to_relay: env.to_relay.union(Set({ relay: r, ev: pub.event_id })) },
      kp: kp,
      gh: { ...gh, sent: gh.sent.union(Set({ relay: r, ev: pub.event_id })) }
    }
  }

  // L930: record that current local policy prohibits contacting a target.
  action pubRecordProhibited(r: Relay): bool = all {
    pub.created, r.in(pub.snapshot), not(r.in(env.policy)),
    not(r.in(pub.attempted)), not(r.in(pub.prohibited)),
    s' = {
      pub: { ...pub, prohibited: pub.prohibited.union(Set(r)) },
      env: env,
      kp: kp,
      gh: gh
    }
  }

  // The publisher processes one relay response. Responses about any other
  // event (a replay, or a REQ answer with a wrong id or signature) change
  // nothing.
  action pubReceive(m: Resp): bool = all {
    pub.created, m.in(env.to_pub),
    s' = {
      pub: if (isAckFor(pub, m)) afterAck(pub, m.relay)
           else if (isFailureFor(pub, m)) afterRejection(pub, m.relay)
           else pub,
      env: env,
      kp: kp,
      gh: { ...gh, received: gh.received.union(Set(m)),
            applied_ever: gh.applied_ever or
              (isAckFor(pub, m) and pub.lifecycle == "PendingPublish"),
            early_ack: gh.early_ack or
              (isAckFor(pub, m) and
                pub.snapshot.intersect(env.policy).exclude(pub.attempted) != Set()) }
    }
  }

  // L930-L931: the fanout obligation ends.
  action pubFinishFanout = all {
    pub.created, not(pub.fanout_done),
    fanoutMayEnd(pub, env.expired),
    s' = {
      pub: { ...pub, fanout_done: true },
      env: env,
      kp: kp,
      gh: gh
    }
  }

  // L929: process crash and restart. Durable records survive.
  action pubCrashRestart = all {
    pub.created,
    s' = {
      pub: afterRestart(pub),
      env: env,
      kp: kp,
      gh: { ...gh, restarted: true,
            restarted_outstanding: gh.restarted_outstanding or
              pub.snapshot.intersect(env.policy).exclude(pub.attempted) != Set() }
    }
  }

  // L935-L937: abandon the obligation under durability.md case 1.
  action pubAbandon = all {
    pub.created, not(pub.abandoned), mayAbandon(pub),
    s' = {
      pub: { ...pub, abandoned: true, lifecycle: "Stable",
             never_sent: pub.snapshot.exclude(pub.attempted) },
      env: env,
      kp: kp,
      gh: gh
    }
  }

  // ------------------------------------------------------------------
  // Relay and environment actions (faulty or adversarial relays included)
  // ------------------------------------------------------------------

  // A relay handles one publish attempt. verdict:
  //   "accept"       store and answer OK true
  //   "reject"       do not store, answer OK false (L937: it still received it)
  //   "store_silent" store, send no answer (lost or withheld acknowledgement)
  //   "lie_accept"   answer OK true without storing
  // Never handling a message is loss.
  action relayHandle(a: Attempt, verdict: str): bool = all {
    a.in(env.to_relay),
    s' = {
      pub: pub,
      env: { ...env,
      store: if (verdict == "accept" or verdict == "store_silent")
               env.store.set(a.relay, env.store.get(a.relay).union(Set(a.ev)))
             else env.store,
      to_pub: if (verdict == "accept" or verdict == "lie_accept")
                env.to_pub.union(Set({ relay: a.relay, kind: "ok_accept", ev: a.ev }))
              else if (verdict == "reject")
                env.to_pub.union(Set({ relay: a.relay, kind: "ok_reject", ev: a.ev }))
              else env.to_pub },
      kp: kp,
      gh: gh
    }
  }

  // One relay forwards what it holds to another relay.
  action relayForward(a: Relay, b: Relay): bool = all {
    a != b, env.store.get(a) != Set(),
    s' = {
      pub: pub,
      env: { ...env, store: env.store.set(b, env.store.get(b).union(env.store.get(a))) },
      kp: kp,
      gh: gh
    }
  }

  // A relay answers a REQ from the publisher: with the exact event when it
  // holds it, or without it (L950-L953). A relay that holds the event may
  // still answer without it.
  action relayAnswerReq(r: Relay, hit: bool): bool = all {
    pub.created,
    hit implies pub.event_id.in(env.store.get(r)),
    s' = {
      pub: pub,
      env: { ...env, to_pub: env.to_pub.union(Set({
      relay: r, kind: if (hit) "req_hit" else "req_miss", ev: pub.event_id })) },
      kp: kp,
      gh: gh
    }
  }

  // An adversarial relay sends a response about an event that is not the
  // publisher's exact signed event.
  action relayBogusResponse(r: Relay, kind: str): bool = all {
    pub.created,
    s' = {
      pub: pub,
      env: { ...env, to_pub: env.to_pub.union(Set({ relay: r, kind: kind, ev: BOGUS_EVENT })) },
      kp: kp,
      gh: gh
    }
  }

  // The routing component rotates to a different relay list (L922-L925).
  action envRotate(newRouting: Set[Relay]): bool = all {
    newRouting != Set(), newRouting != env.routing,
    s' = {
      pub: afterRotation(pub, newRouting),
      env: { ...env, routing: newRouting },
      kp: kp,
      gh: { ...gh, rotated: gh.rotated or pub.created }
    }
  }

  // Local safety policy changes.
  action envPolicy(newPolicy: Set[Relay]): bool = all {
    newPolicy != env.policy,
    s' = {
      pub: pub,
      env: { ...env, policy: newPolicy },
      kp: kp,
      gh: { ...gh, denied: if (pub.created)
              gh.denied.union(pub.snapshot.exclude(newPolicy)) else gh.denied }
    }
  }

  // The transport object reaches its authenticated expiration (L931).
  action envExpire = all {
    pub.created, not(env.expired),
    s' = {
      pub: pub,
      env: { ...env, expired: true },
      kp: kp,
      gh: gh
    }
  }

  // ------------------------------------------------------------------
  // Subscriber actions (nostr.md L893-L901, L990-L999)
  // ------------------------------------------------------------------

  // A relay delivers the publisher's event to the subscriber. The same event
  // can arrive again from the same relay and from other relays.
  action subDeliverStored(r: Relay): bool = {
    val e = { mid: pub.event_id, h: GROUP_H, sig_ok: true }
    all {
      pub.created, pub.event_id.in(env.store.get(r)),
      s' = {
        pub: pub,
        env: { ...env, sub_accepted:
        if (subscriberAccepts(e)) env.sub_accepted.union(Set({ relay: r, ev: e }))
        else env.sub_accepted },
        kp: kp,
        gh: { ...gh, sub_delivered: gh.sub_delivered.union(Set({ relay: r, ev: e })) }
      }
    }
  }

  // A relay delivers something else in answer to the #h subscription: an
  // event of another group, a forged event, or a non-member's envelope.
  action subDeliverJunk(r: Relay, e: GroupEvent): bool = all {
    s' = {
      pub: pub,
      env: { ...env, sub_accepted:
      if (subscriberAccepts(e)) env.sub_accepted.union(Set({ relay: r, ev: e }))
      else env.sub_accepted },
      kp: kp,
      gh: { ...gh, sub_delivered: gh.sub_delivered.union(Set({ relay: r, ev: e })) }
    }
  }

  // A relay that holds the event ends the subscriber's fetch without it.
  action subWithheld(r: Relay): bool = all {
    pub.created, pub.event_id.in(env.store.get(r)),
    not(r.in(gh.sub_withheld)),
    s' = {
      pub: pub,
      env: env,
      kp: kp,
      gh: { ...gh, sub_withheld: gh.sub_withheld.union(Set(r)) }
    }
  }

  // ------------------------------------------------------------------
  // Invitee account actions (nostr.md L726-L794)
  // ------------------------------------------------------------------

  // The invitee account publishes a KeyPackage event to a relay. Publishing
  // into a canonical slot uses the device's retained d_primary, creating it
  // once if the device has none (L741-L748). Unrelated-slot events come from
  // older publications of the same account (L754-L756).
  action acctPublish(r: Relay, id: int): bool = {
    val canonical = Cands.get(id).slot != "U"
    val fresh = canonical and kp.dev_d == 0
    all {
      not(id.in(kp.store.get(r))),
      kp.dev_next <= 3,
      s' = {
        pub: pub,
        env: env,
        kp: { ...kp,
              store: kp.store.set(r, kp.store.get(r).union(Set(id))),
              dev_d: if (fresh) kp.dev_next else kp.dev_d,
              dev_next: if (fresh) kp.dev_next + 1 else kp.dev_next },
        gh: { ...gh,
              dev_slots: if (fresh) gh.dev_slots.union(Set(kp.dev_next)) else gh.dev_slots,
              dev_published_after_restart: gh.dev_published_after_restart or
                (canonical and gh.dev_restarted) }
      }
    }
  }

  // The invitee device restarts.
  action acctDeviceRestart = all {
    kp.dev_d != 0,
    s' = {
      pub: pub,
      env: env,
      kp: { ...kp, dev_d: deviceSlotAfterRestart(kp.dev_d) },
      gh: { ...gh, dev_restarted: true }
    }
  }

  // The account publishes its slot deletion request to a relay (L776-L777).
  action acctPublishDeletion(r: Relay): bool = all {
    not(r.in(kp.deletion)),
    s' = {
      pub: pub,
      env: env,
      kp: { ...kp, deletion: kp.deletion.union(Set(r)) },
      gh: gh
    }
  }

  // ------------------------------------------------------------------
  // Inviter actions (nostr.md L528-L558, L790-L791)
  // ------------------------------------------------------------------

  // The inviter receives one candidate event from one relay. A relay returns
  // whichever of its events it chooses, so it can withhold a newer one.
  action invFetchCandidate(r: Relay, id: int): bool = all {
    not(kp.commit_made), id.in(kp.store.get(r)), not(id.in(kp.observed)),
    s' = {
      pub: pub,
      env: env,
      kp: { ...kp, observed: kp.observed.union(Set(id)),
            held: if (inviterValidates(id)) kp.held.union(Set(id)) else kp.held },
      gh: gh
    }
  }

  // The inviter fetches the deletion request (L790: SHOULD, so optional).
  action invFetchDeletion(r: Relay): bool = all {
    not(kp.commit_made), r.in(kp.deletion), not(kp.holds_deletion),
    s' = {
      pub: pub,
      env: env,
      kp: { ...kp, holds_deletion: true },
      gh: gh
    }
  }

  // The inviter creates an Add Commit over a selection of held candidates.
  action invCommit(sel: Set[int], ext: bool, big: bool): bool = all {
    not(kp.commit_made), sel != Set(), sel.subseteq(kp.held),
    // L791
    kp.holds_deletion implies sel.forall(c => not(deletionCovers(c))),
    // L549-L552
    sel.forall(c => not(olderThanObservedPq(kp.held, c))),
    // key-packages.md L234-L235
    sel.forall(a => sel.forall(b => a != b implies logicalDevice(a) != logicalDevice(b))),
    strictAllows(kp.inviter_strict, sel),
    treeSourceAllowed(sel, ext),
    s' = {
      pub: pub,
      env: env,
      kp: { ...kp, commit_made: true, sel: sel, ext_tree: ext, big: big },
      gh: { ...gh, observed_at_commit: kp.observed, deletion_at_commit: kp.holds_deletion }
    }
  }

  // The inviter sends (or re-sends, L560-L563) the Welcome for one added
  // KeyPackage.
  action invSendWelcome(c: int): bool = all {
    kp.commit_made, c.in(kp.sel),
    s' = {
      pub: pub,
      env: env,
      kp: { ...kp, welcomes: kp.welcomes.union(Set({
      kp: c, kind: welcomeKindFor(kp.sel, c), ok: true, honest: true })) },
      gh: gh
    }
  }

  // Someone else puts a Welcome delivery in the receiver's inbox: a
  // pre-0x8014 inviter, a downgrading sender, or a corrupted delivery.
  action advWelcome(c: int, kind: int, ok: bool): bool = all {
    s' = {
      pub: pub,
      env: env,
      kp: { ...kp, welcomes: kp.welcomes.union(Set({
      kp: c, kind: kind, ok: ok, honest: false })) },
      gh: gh
    }
  }

  // ------------------------------------------------------------------
  // Receiver action (nostr.md L510-L511, L565-L570)
  // ------------------------------------------------------------------

  action recvWelcome(m: Welcome): bool = all {
    m.in(kp.welcomes), not(m.in(gh.delivered)),
    s' = {
      pub: pub,
      env: env,
      kp: { ...kp, consumed:
      if (not(opensForReceiver(m))) kp.consumed
      else if (refusesLegacy(kp.recv_strict, m) or not(m.ok))
        consumedAfterRejectedDelivery(kp.consumed, m)
      else kp.consumed.union(Set(m.kp)) },
      gh: { ...gh, delivered: gh.delivered.union(Set(m)) }
    }
  }

  // ------------------------------------------------------------------
  // Step
  // ------------------------------------------------------------------

  action stepPublisher = any {
    pubCreate,
    { nondet r = Relays.oneOf() pubAttempt(r) },
    { nondet r = Relays.oneOf() pubRecordProhibited(r) },
    { nondet m = env.to_pub.oneOf() pubReceive(m) },
    pubFinishFanout,
    pubCrashRestart,
    pubAbandon
  }

  action stepRelay = any {
    { nondet a = env.to_relay.oneOf()
      nondet v = Set("accept", "reject", "store_silent", "lie_accept").oneOf()
      relayHandle(a, v) },
    { nondet a = Relays.oneOf() nondet b = Relays.oneOf() relayForward(a, b) },
    { nondet r = Relays.oneOf() nondet h = Set(true, false).oneOf() relayAnswerReq(r, h) },
    { nondet r = Relays.oneOf() nondet k = Set("ok_accept", "req_hit").oneOf()
      relayBogusResponse(r, k) },
    { nondet n = Relays.powerset().oneOf() envRotate(n) },
    { nondet n = Relays.powerset().oneOf() envPolicy(n) },
    envExpire
  }

  action stepSubscriber = any {
    { nondet r = Relays.oneOf() subDeliverStored(r) },
    { nondet r = Relays.oneOf() nondet e = JunkEvents.oneOf() subDeliverJunk(r, e) },
    { nondet r = Relays.oneOf() subWithheld(r) }
  }

  action stepInvitee = any {
    { nondet r = Relays.oneOf() nondet id = CandIds.oneOf() acctPublish(r, id) },
    acctDeviceRestart,
    { nondet r = Relays.oneOf() acctPublishDeletion(r) }
  }

  action stepInviter = any {
    { nondet r = Relays.oneOf() nondet id = CandIds.oneOf() invFetchCandidate(r, id) },
    { nondet r = Relays.oneOf() invFetchDeletion(r) },
    { nondet sel = kp.held.powerset().oneOf()
      nondet ext = Set(true, false).oneOf()
      nondet big = Set(true, false).oneOf()
      invCommit(sel, ext, big) },
    { nondet c = CandIds.oneOf() invSendWelcome(c) },
    { nondet c = CandIds.oneOf()
      nondet k = Set(442, 444).oneOf()
      nondet ok = Set(true, false).oneOf()
      advWelcome(c, k, ok) },
    { nondet m = kp.welcomes.oneOf() recvWelcome(m) }
  }

  action step = any {
    stepPublisher,
    stepRelay,
    stepSubscriber,
    stepInvitee,
    stepInviter
  }
}
