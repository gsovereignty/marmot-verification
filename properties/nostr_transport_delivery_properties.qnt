// Nostr transport v1 delivery properties: publish fanout, acknowledgements,
// subscription validation, KeyPackage selection, Welcome downgrade resistance.
//
// Every predicate is stated over protocol state (`s.pub`, `s.env`, `s.kp`) and
// the ghost history (`s.gh`) of the state machine in
// protocol/nostr_transport_delivery.qnt. None calls a decision helper of the
// model; the candidate catalogue `Cands` is read as data. Witness runs do call
// model guards, only to pick a step that is enabled.
module nostr_transport_delivery_properties {
  import nostr_transport_delivery.* from "../protocol/nostr_transport_delivery"

  // ------------------------------------------------------------------
  // History helpers, written against the ghost record only
  // ------------------------------------------------------------------

  // A publish attempt of the originally signed event reached the wire for r.
  def sentTo(r: str): bool =
    s.gh.sent.exists(a => a.relay == r and a.ev == s.gh.signed0)

  // The publisher processed an accepting OK, or the exact event returned in
  // answer to a REQ, from r (transports/nostr.md L949-L951).
  def genuineAckFrom(r: str): bool =
    s.gh.received.exists(m => and {
      m.relay == r, m.ev == s.gh.signed0,
      m.kind == "ok_accept" or m.kind == "req_hit"
    })

  def rejectionFrom(r: str): bool =
    s.gh.received.exists(m => m.relay == r and m.ev == s.gh.signed0 and m.kind == "ok_reject")

  def honestWelcomes: Set[Welcome] = s.kp.welcomes.filter(w => w.honest)

  // ------------------------------------------------------------------
  // Publish targets and acknowledgements
  // ------------------------------------------------------------------

  // P-NOSTR-PUBLISH-FANOUT-01. transports/nostr.md L927-L931: the sender MUST
  // attempt publication of the same signed event to every snapshotted relay
  // that local policy permits; the first accepted acknowledgement does not
  // permit skipping the other permitted targets; each target remains
  // outstanding across process restart until at least one attempt or a
  // recorded policy prohibition; the obligation ends when every target is
  // complete or the transport object reaches its authenticated expiration.
  // Safety form: the fanout obligation is never ended, short of expiration or
  // abandonment, while a snapshotted target has neither an attempt on the
  // wire nor a policy prohibition that was true when recorded.
  val P_NOSTR_PUBLISH_FANOUT_01 = and {
    s.pub.prohibited.subseteq(s.gh.denied),
    (s.pub.fanout_done and not(s.env.expired) and not(s.pub.abandoned)) implies
      s.gh.snapshot0.forall(r => or {
        sentTo(r),
        r.in(s.pub.prohibited),
        REQ_HIT_COMPLETES_TARGET and
          s.gh.received.exists(m => m.relay == r and m.ev == s.gh.signed0 and m.kind == "req_hit")
      })
  }

  // The interesting case: at least two targets, an acknowledgement arrived
  // and a restart happened while a permitted target still had no attempt, and
  // the obligation then ended without expiration.
  val NV_P_NOSTR_PUBLISH_FANOUT_01 = and {
    s.pub.fanout_done, not(s.env.expired), not(s.pub.abandoned),
    s.gh.snapshot0.size() >= 2, s.gh.early_ack, s.gh.restarted_outstanding
  }

  // P-NOSTR-PUBLISH-SNAPSHOT-01. transports/nostr.md L924-L925: the sender
  // snapshots the applicable relay target list when it creates the signed
  // event and durably records it; a later routing rotation does not rewrite
  // this fanout obligation.
  val P_NOSTR_PUBLISH_SNAPSHOT_01 =
    s.pub.created implies s.pub.snapshot == s.gh.snapshot0

  val NV_P_NOSTR_PUBLISH_SNAPSHOT_01 = and {
    s.pub.created, s.gh.rotated, s.gh.restarted, s.env.routing != s.gh.snapshot0
  }

  // P-NOSTR-PUBLISH-SAME-EVENT-01. transports/nostr.md L927 ("the same signed
  // event") with L924-L925 (the serialized event is durably recorded): every
  // attempt, before and after a restart, carries the event as first signed.
  val P_NOSTR_PUBLISH_SAME_EVENT_01 = and {
    s.pub.created implies s.pub.event_id == s.gh.signed0,
    s.gh.sent.forall(a => a.ev == s.gh.signed0)
  }

  // A restart happened with a permitted target outstanding, and afterwards
  // every permitted target got its attempt.
  val NV_P_NOSTR_PUBLISH_SAME_EVENT_01 = and {
    s.gh.restarted_outstanding,
    s.gh.snapshot0.size() >= 2,
    s.gh.snapshot0.forall(r => sentTo(r))
  }

  // P-NOSTR-PUBLISH-LIFECYCLE-01. transports/nostr.md L931-L933: later fanout
  // does not keep or return the group to PendingPublish, undo canonical apply,
  // or re-stage the Commit.
  val P_NOSTR_PUBLISH_LIFECYCLE_01 =
    s.gh.applied_ever implies s.pub.lifecycle == "Applied"

  // Canonical apply happened and a rejection from another target was
  // processed as part of the remaining fanout.
  val NV_P_NOSTR_PUBLISH_LIFECYCLE_01 = and {
    s.gh.applied_ever,
    s.gh.snapshot0.exists(r => rejectionFrom(r) and not(genuineAckFrom(r)))
  }

  // P-NOSTR-PUBLISH-ACK-01. transports/nostr.md L949-L952: a publish to a
  // relay is acknowledged when the relay returns an accepting OK or returns
  // that exact event in answer to a REQ; anything else is not an
  // acknowledgement. So the publish lifecycle is never satisfied, and no
  // target is reported acknowledged, without such a response having been
  // processed.
  val P_NOSTR_PUBLISH_ACK_01 = and {
    s.pub.acked.forall(r => genuineAckFrom(r)),
    s.pub.lifecycle == "Applied" implies Relays.exists(r => genuineAckFrom(r))
  }

  // A response that looks like an acknowledgement but is about another event
  // was processed, and the lifecycle is still pending.
  val NV_P_NOSTR_PUBLISH_ACK_01 = and {
    s.pub.lifecycle == "PendingPublish",
    s.gh.received.exists(m => m.ev != s.gh.signed0 and
      (m.kind == "ok_accept" or m.kind == "req_hit"))
  }

  // P-NOSTR-REQ-ACK-01. transports/nostr.md L952-L953: a REQ that does not
  // return the event shows nothing about whether the relay stored or
  // forwarded it earlier, and a client MUST NOT treat it as evidence that
  // publication failed. A target is reported failed only after a rejecting OK
  // from it.
  val P_NOSTR_REQ_ACK_01 =
    s.pub.failed.forall(r => rejectionFrom(r))

  // A REQ miss about the signed event was processed for an attempted target
  // that no rejection ever came from.
  val NV_P_NOSTR_REQ_ACK_01 =
    s.gh.received.exists(m => and {
      m.kind == "req_miss", m.ev == s.gh.signed0, sentTo(m.relay),
      not(rejectionFrom(m.relay))
    })

  // P-NOSTR-PUBLISH-ABANDON-01. transports/nostr.md L935-L937 with
  // protocol-core/durability.md L76-L77: an obligation is abandoned only when
  // no external publish was possible, and only a target recorded as never
  // sent is complete by abandonment. A rejecting OK is not such a record: the
  // relay received the event.
  val P_NOSTR_PUBLISH_ABANDON_01 = and {
    s.pub.abandoned implies s.gh.sent == Set(),
    s.pub.never_sent.forall(r => not(s.gh.sent.exists(a => a.relay == r)))
  }

  // Every attempted target answered with a rejecting OK, the lifecycle is
  // still pending and the obligation was not abandoned.
  val NV_P_NOSTR_PUBLISH_ABANDON_01 = and {
    s.pub.lifecycle == "PendingPublish", not(s.pub.abandoned),
    s.gh.sent != Set(),
    s.gh.sent.forall(a => rejectionFrom(a.relay))
  }

  // ------------------------------------------------------------------
  // Subscriptions and fetch rules
  // ------------------------------------------------------------------

  // P-NOSTR-SUBSCRIPTION-01. transports/nostr.md L897-L901: the #h filter
  // does not replace receiver validation of the signed event and exact h tag.
  // Whatever relays return, nothing is accepted that was not delivered, that
  // fails id or signature verification, or whose h tag is not the subscribed
  // routing id.
  val P_NOSTR_SUBSCRIPTION_01 = and {
    s.env.sub_accepted.subseteq(s.gh.sub_delivered),
    s.env.sub_accepted.forall(x => x.ev.sig_ok and x.ev.h == "G")
  }

  // A relay returned a validly signed event of another group in answer to
  // the subscription, and the publisher's event was also accepted.
  val NV_P_NOSTR_SUBSCRIPTION_01 = and {
    s.gh.sub_delivered.exists(x => x.ev.sig_ok and x.ev.h != "G"),
    s.env.sub_accepted.exists(x => x.ev.mid == s.gh.signed0 and s.gh.signed0 != 0)
  }

  // ------------------------------------------------------------------
  // Selection, downgrade resistance and fallback
  // ------------------------------------------------------------------

  // P-NOSTR-SELECT-0X8014-01. transports/nostr.md L534-L537, L553-L555: for a
  // KeyPackage with a valid 0x8014 entry the inviter MUST deliver the Welcome
  // as kind 442 and MUST NOT downgrade that delivery to kind 444; a legacy
  // kind 444 Welcome is for a non-0x8014 KeyPackage only, never downgrading
  // sibling 0x8014 deliveries of the same Commit.
  val P_NOSTR_SELECT_0X8014_01 =
    honestWelcomes.forall(w => and {
      w.kp.in(s.kp.sel),
      Cands.get(w.kp).wrap == "valid" implies w.kind == 442,
      w.kind == 444 implies Cands.get(w.kp).wrap == "absent"
    })

  // One Commit produced a kind 442 delivery and a sibling kind 444 delivery.
  val NV_P_NOSTR_SELECT_0X8014_01 = and {
    honestWelcomes.exists(w => w.kind == 442),
    honestWelcomes.exists(w => w.kind == 444)
  }

  // P-NOSTR-SELECT-FAILCLOSED-01. transports/nostr.md L538-L541: for a
  // malformed or unsupported 0x8014 entry, or a LeafNode that lists 0x8014
  // without the extension entry, the inviter MUST NOT silently fall back to
  // legacy kind 444; a kind 30443 candidate is rejected during KeyPackage
  // validation.
  val P_NOSTR_SELECT_FAILCLOSED_01 = and {
    s.kp.sel.forall(c => Cands.get(c).wrap != "malformed" and Cands.get(c).wrap != "leaf_only"),
    honestWelcomes.forall(w =>
      Cands.get(w.kp).wrap != "malformed" and Cands.get(w.kp).wrap != "leaf_only")
  }

  // The inviter had received such a candidate before it committed.
  val NV_P_NOSTR_SELECT_FAILCLOSED_01 = and {
    s.kp.commit_made,
    s.gh.observed_at_commit.exists(c =>
      Cands.get(c).wrap == "malformed" or Cands.get(c).wrap == "leaf_only")
  }

  // P-NOSTR-SELECT-NEWER-0X8014-01. transports/nostr.md L549-L552: an inviter
  // MUST NOT select an older pre-0x8014 candidate in a slot when it has
  // observed a newer valid 0x8014-bearing candidate in that slot.
  val P_NOSTR_SELECT_NEWER_0X8014_01 =
    s.kp.sel.forall(c => Cands.get(c).wrap == "absent" implies
      not(s.gh.observed_at_commit.exists(n => and {
        Cands.get(n).wrap == "valid",
        Cands.get(n).slot == Cands.get(c).slot,
        Cands.get(n).created_at > Cands.get(c).created_at
      })))

  // The inviter had observed both an older pre-0x8014 candidate and a newer
  // 0x8014-bearing one in the same slot when it committed.
  val NV_P_NOSTR_SELECT_NEWER_0X8014_01 = and {
    s.kp.commit_made,
    s.gh.observed_at_commit.exists(c => s.gh.observed_at_commit.exists(n => and {
      Cands.get(c).wrap == "absent", Cands.get(n).wrap == "valid",
      Cands.get(n).slot == Cands.get(c).slot,
      Cands.get(n).created_at > Cands.get(c).created_at
    }))
  }

  // P-NOSTR-SELECT-TRANSITIONAL-01. transports/nostr.md L555-L557: under a
  // strict PQ-Welcome-required local policy, the inviter MUST exclude
  // non-0x8014 kind 30443 KeyPackages before committing.
  val P_NOSTR_SELECT_TRANSITIONAL_01 =
    s.kp.inviter_strict implies s.kp.sel.forall(c => Cands.get(c).wrap == "valid")

  // A strict inviter committed while holding a usable non-0x8014 candidate
  // that no deletion or newer candidate ruled out.
  val NV_P_NOSTR_SELECT_TRANSITIONAL_01 = and {
    s.kp.inviter_strict, s.kp.commit_made,
    s.gh.observed_at_commit.exists(c => Cands.get(c).wrap == "absent" and Cands.get(c).slot == "U")
  }

  // P-NOSTR-SELECT-RECEIVER-POLICY-01. transports/nostr.md L565-L570: by
  // default a 0x8014-capable receiver MUST accept both kind 442 and legacy
  // kind 444 Welcome rumors. Under the opt-in strict receiver policy a refusal
  // applies solely to that delivery: KeyPackages stay untouched, so a
  // KeyPackage is consumed only by a well-formed kind 442 delivery.
  val P_NOSTR_SELECT_RECEIVER_POLICY_01 = and {
    not(s.kp.recv_strict) implies s.gh.delivered.forall(m =>
      (m.ok and (m.kind == 444 or Cands.get(m.kp).wrap == "valid")) implies m.kp.in(s.kp.consumed)),
    s.kp.recv_strict implies s.kp.consumed.forall(k =>
      s.gh.delivered.exists(m => m.kp == k and m.ok and m.kind == 442))
  }

  // A default-policy receiver processed a well-formed legacy kind 444 Welcome
  // for one of its 0x8014 KeyPackages (a pre-0x8014 inviter).
  val NV_P_NOSTR_SELECT_RECEIVER_POLICY_01 = and {
    not(s.kp.recv_strict),
    s.gh.delivered.exists(m => m.ok and m.kind == 444 and Cands.get(m.kp).wrap == "valid")
  }

  // A strict receiver refused a legacy delivery for a KeyPackage and a later
  // kind 442 delivery for the same KeyPackage still succeeded.
  val NV_P_NOSTR_SELECT_RECEIVER_POLICY_01_STRICT = and {
    s.kp.recv_strict,
    s.kp.consumed.exists(k => s.gh.delivered.exists(m => m.kp == k and m.ok and m.kind == 444))
  }

  // P-NOSTR-WELCOME-DECODE-FAILURE-01. transports/nostr.md L510-L511: on any
  // decoding, padding or payload-validation failure, reject the delivery and
  // leave K untouched. A KeyPackage is consumed only when a well-formed
  // delivery for it was processed.
  val P_NOSTR_WELCOME_DECODE_FAILURE_01 =
    s.kp.consumed.forall(k => s.gh.delivered.exists(m => m.kp == k and m.ok))

  // A failing delivery for a KeyPackage was processed and a well-formed one
  // for the same KeyPackage then consumed it.
  val NV_P_NOSTR_WELCOME_DECODE_FAILURE_01 =
    s.kp.consumed.exists(k => s.gh.delivered.exists(m =>
      m.kp == k and not(m.ok) and (m.kind == 444 or Cands.get(k).wrap == "valid")))

  // ------------------------------------------------------------------
  // KeyPackage publication slots and slot deletion
  // ------------------------------------------------------------------

  // P-NOSTR-SLOT-DELETION-01. transports/nostr.md L779-L791: an inviter MUST
  // NOT select a candidate covered by a deletion request it holds. A request
  // naming the primary slot covers events in that slot and in the derived
  // secondary slot whose created_at is at or before the request's created_at
  // (2 in this model).
  val P_NOSTR_SLOT_DELETION_01 =
    s.gh.deletion_at_commit implies s.kp.sel.forall(c => or {
      Cands.get(c).slot == "U",
      Cands.get(c).created_at > 2
    })

  // The inviter held the request and had received both a covered candidate
  // and a later one in the same slot that the request does not cover.
  val NV_P_NOSTR_SLOT_DELETION_01 = and {
    s.kp.commit_made, s.gh.deletion_at_commit,
    s.gh.observed_at_commit.exists(c => Cands.get(c).slot == "P" and
      Cands.get(c).created_at == 2 and Cands.get(c).wrap == "valid"),
    s.kp.sel.exists(c => Cands.get(c).slot == "P")
  }

  // P-NOSTR-KP-SLOT-DEDUP-01. transports/nostr.md L752-L758 with
  // foundation/key-packages.md L232-L235: an inviter deduplicates logical
  // devices across the primary and derived secondary slots and MUST NOT
  // select more than one KeyPackage of one logical device in one Commit; an
  // unrelated slot is a separate logical device.
  val P_NOSTR_KP_SLOT_DEDUP_01 =
    s.kp.sel.forall(a => s.kp.sel.forall(b => a != b implies
      (Cands.get(a).slot == "U") != (Cands.get(b).slot == "U")))

  // The inviter had received usable candidates in both the primary and the
  // derived secondary slot, and held no deletion request.
  val NV_P_NOSTR_KP_SLOT_DEDUP_01 = and {
    s.kp.commit_made, not(s.gh.deletion_at_commit),
    s.gh.observed_at_commit.exists(c => Cands.get(c).slot == "P" and Cands.get(c).wrap == "valid"),
    s.gh.observed_at_commit.exists(c => Cands.get(c).slot == "S" and Cands.get(c).wrap == "valid")
  }

  // P-NOSTR-KP-SLOT-ID-01. transports/nostr.md L741-L748: a device creates
  // d_primary once, retains it for the device's lifetime, and MUST NOT
  // generate an unrelated second random d for its account.
  val P_NOSTR_KP_SLOT_ID_01 =
    s.gh.dev_slots.size() <= 1

  // The device published into a canonical slot again after a restart.
  val NV_P_NOSTR_KP_SLOT_ID_01 =
    s.gh.dev_published_after_restart

  // P-NOSTR-KP-CLIENT-TAG-01. transports/nostr.md L699-L707: the client tag
  // is self-reported display metadata and MUST NOT affect KeyPackage
  // validity or candidate selection. Two received events that differ only in
  // the client tag are both usable or both unusable.
  val P_NOSTR_KP_CLIENT_TAG_01 =
    s.kp.observed.forall(a => s.kp.observed.forall(b => and {
      Cands.get(a).slot == Cands.get(b).slot,
      Cands.get(a).created_at == Cands.get(b).created_at,
      Cands.get(a).wrap == Cands.get(b).wrap,
      Cands.get(a).rtref == Cands.get(b).rtref
    } implies (a.in(s.kp.held) iff b.in(s.kp.held))))

  // The inviter received two events that differ only in the client tag, one
  // of them with a client tag outside the name bounds.
  val NV_P_NOSTR_KP_CLIENT_TAG_01 =
    s.kp.observed.exists(a => s.kp.observed.exists(b => and {
      a != b,
      Cands.get(a).slot == Cands.get(b).slot,
      Cands.get(a).created_at == Cands.get(b).created_at,
      Cands.get(a).wrap == Cands.get(b).wrap,
      Cands.get(a).rtref == Cands.get(b).rtref,
      Cands.get(a).client_tag == "bad"
    }))

  // P-NOSTR-WIRE-SIZE-TREE-SOURCE-01. transports/nostr.md L583-L585: above
  // the inline threshold an inviter MUST stay inline when any added
  // KeyPackage lacks 0xf2e1.
  val P_NOSTR_WIRE_SIZE_TREE_SOURCE_01 =
    (s.kp.big and s.kp.sel.exists(c => not(Cands.get(c).rtref))) implies not(s.kp.ext_tree)

  // An above-threshold Commit added one KeyPackage that advertises 0xf2e1
  // and one that does not.
  val NV_P_NOSTR_WIRE_SIZE_TREE_SOURCE_01 = and {
    s.kp.commit_made, s.kp.big,
    s.kp.sel.exists(c => Cands.get(c).rtref),
    s.kp.sel.exists(c => not(Cands.get(c).rtref))
  }

  // ------------------------------------------------------------------
  // Witness runs
  // ------------------------------------------------------------------

  pure val AllRelays: Set[str] = Set("r1", "r2", "r3")
  pure val NoCands: Set[int] = Set()

  // Publisher world: routing r1 and r2, every relay permitted.
  action fanoutWorld = initWith(Set("r1", "r2"), AllRelays, NoCands, NoCands, NoCands,
                                Set(), false, false)

  // Inviter world: relay r1 holds k1, relay r2 holds k2.
  action kpWorld(k1: Set[int], k2: Set[int], del0: Set[str],
                 invStrict: bool, recvStrict: bool): bool =
    initWith(Set("r1"), AllRelays, k1, k2, NoCands, del0, invStrict, recvStrict)

  // r1 acknowledges first; the sender restarts and still attempts r2 before
  // the obligation ends.
  run PropertyWitness_P_NOSTR_PUBLISH_FANOUT_01 = fanoutWorld
    .then(pubCreate)
    .then(pubAttempt("r1"))
    .then(relayHandle({ relay: "r1", ev: 1 }, "accept"))
    .then(pubReceive({ relay: "r1", kind: "ok_accept", ev: 1 }))
    .expect(s.pub.lifecycle == "Applied" and not(s.pub.fanout_done))
    .then(if (fanoutMayEnd(pub, s.env.expired)) pubFinishFanout else pubCrashRestart)
    .expect(P_NOSTR_PUBLISH_FANOUT_01)
    .then(pubAttempt("r2"))
    .then(pubFinishFanout)
    .expect(P_NOSTR_PUBLISH_FANOUT_01 and NV_P_NOSTR_PUBLISH_FANOUT_01)

  run PropertyWitness_P_NOSTR_PUBLISH_SNAPSHOT_01 = fanoutWorld
    .then(pubCreate)
    .then(envRotate(Set("r3")))
    .expect(P_NOSTR_PUBLISH_SNAPSHOT_01)
    .then(pubCrashRestart)
    .then(pubAttempt("r2"))
    .expect(P_NOSTR_PUBLISH_SNAPSHOT_01 and NV_P_NOSTR_PUBLISH_SNAPSHOT_01 and
      s.gh.sent == Set({ relay: "r2", ev: 1 }))

  run PropertyWitness_P_NOSTR_PUBLISH_SAME_EVENT_01 = fanoutWorld
    .then(pubCreate)
    .then(pubAttempt("r1"))
    .then(pubCrashRestart)
    .expect(P_NOSTR_PUBLISH_SAME_EVENT_01)
    .then(pubAttempt("r2"))
    .expect(P_NOSTR_PUBLISH_SAME_EVENT_01 and NV_P_NOSTR_PUBLISH_SAME_EVENT_01)

  // r1 accepts, r2 rejects; the rejection is processed after canonical apply.
  run PropertyWitness_P_NOSTR_PUBLISH_LIFECYCLE_01 = fanoutWorld
    .then(pubCreate)
    .then(pubAttempt("r1"))
    .then(pubAttempt("r2"))
    .then(relayHandle({ relay: "r1", ev: 1 }, "accept"))
    .then(relayHandle({ relay: "r2", ev: 1 }, "reject"))
    .then(pubReceive({ relay: "r1", kind: "ok_accept", ev: 1 }))
    .then(pubReceive({ relay: "r2", kind: "ok_reject", ev: 1 }))
    .expect(P_NOSTR_PUBLISH_LIFECYCLE_01 and NV_P_NOSTR_PUBLISH_LIFECYCLE_01 and
      s.pub.failed == Set("r2"))

  // A relay answers a REQ with an event that is not the signed event.
  run PropertyWitness_P_NOSTR_PUBLISH_ACK_01 = fanoutWorld
    .then(pubCreate)
    .then(pubAttempt("r1"))
    .then(relayBogusResponse("r1", "req_hit"))
    .then(pubReceive({ relay: "r1", kind: "req_hit", ev: 99 }))
    .expect(P_NOSTR_PUBLISH_ACK_01 and NV_P_NOSTR_PUBLISH_ACK_01 and s.pub.acked == Set())

  run PropertyWitness_P_NOSTR_REQ_ACK_01 = fanoutWorld
    .then(pubCreate)
    .then(pubAttempt("r1"))
    .then(relayHandle({ relay: "r1", ev: 1 }, "store_silent"))
    .then(relayAnswerReq("r1", false))
    .then(pubReceive({ relay: "r1", kind: "req_miss", ev: 1 }))
    .expect(P_NOSTR_REQ_ACK_01 and NV_P_NOSTR_REQ_ACK_01 and s.pub.failed == Set())

  // The only attempted target rejected the event. The sender may retry; it
  // may not abandon as if nothing had been sent.
  run PropertyWitness_P_NOSTR_PUBLISH_ABANDON_01 = fanoutWorld
    .then(pubCreate)
    .then(pubAttempt("r1"))
    .then(relayHandle({ relay: "r1", ev: 1 }, "reject"))
    .then(pubReceive({ relay: "r1", kind: "ok_reject", ev: 1 }))
    .then(if (mayAbandon(pub)) pubAbandon else pubAttempt("r1"))
    .expect(P_NOSTR_PUBLISH_ABANDON_01 and NV_P_NOSTR_PUBLISH_ABANDON_01)

  // Abandonment with nothing sent: every target is complete as never sent.
  run Witness_AbandonWithNothingSent = fanoutWorld
    .then(pubCreate)
    .then(pubAbandon)
    .then(pubFinishFanout)
    .expect(P_NOSTR_PUBLISH_ABANDON_01 and s.pub.never_sent == Set("r1", "r2") and
      s.pub.lifecycle == "Stable")

  run PropertyWitness_P_NOSTR_SUBSCRIPTION_01 = fanoutWorld
    .then(pubCreate)
    .then(pubAttempt("r1"))
    .then(relayHandle({ relay: "r1", ev: 1 }, "store_silent"))
    .then(subDeliverStored("r1"))
    .then(subDeliverJunk("r2", { mid: 0, h: "X", sig_ok: true }))
    .then(subDeliverJunk("r2", { mid: 0, h: "G", sig_ok: false }))
    .expect(P_NOSTR_SUBSCRIPTION_01 and NV_P_NOSTR_SUBSCRIPTION_01 and
      s.env.sub_accepted.size() == 1)

  // Redundant delivery: r1 holds the event and withholds it from the
  // subscriber; the subscriber still gets it from r2, and a second copy from
  // r1 later is the same event.
  run Witness_RedundantDeliveryAcrossRelays = fanoutWorld
    .then(pubCreate)
    .then(pubAttempt("r1"))
    .then(pubAttempt("r2"))
    .then(relayHandle({ relay: "r1", ev: 1 }, "accept"))
    .then(relayHandle({ relay: "r2", ev: 1 }, "store_silent"))
    .then(subWithheld("r1"))
    .then(subDeliverStored("r2"))
    .then(subDeliverStored("r1"))
    .expect(P_NOSTR_SUBSCRIPTION_01 and s.gh.sub_withheld == Set("r1") and
      s.env.sub_accepted.size() == 2 and
      s.env.sub_accepted.forall(x => x.ev.mid == 1))

  // One Commit adds a 0x8014 KeyPackage and a non-0x8014 one from an
  // unrelated slot.
  run PropertyWitness_P_NOSTR_SELECT_0X8014_01 = kpWorld(Set(2, 6), NoCands, Set(), false, false)
    .then(invFetchCandidate("r1", 2))
    .then(invFetchCandidate("r1", 6))
    .then(invCommit(Set(2, 6), false, false))
    .then(invSendWelcome(2))
    .then(invSendWelcome(6))
    .expect(P_NOSTR_SELECT_0X8014_01 and NV_P_NOSTR_SELECT_0X8014_01)

  run PropertyWitness_P_NOSTR_SELECT_FAILCLOSED_01 = kpWorld(Set(3, 4, 6), NoCands, Set(), false, false)
    .then(invFetchCandidate("r1", 3))
    .then(invFetchCandidate("r1", 4))
    .then(invFetchCandidate("r1", 6))
    .then(invCommit(s.kp.held, false, false))
    .then(invSendWelcome(6))
    .expect(P_NOSTR_SELECT_FAILCLOSED_01 and NV_P_NOSTR_SELECT_FAILCLOSED_01 and
      s.kp.sel == Set(6))

  // r1 serves only the old pre-0x8014 event; r2 serves the newer one.
  run PropertyWitness_P_NOSTR_SELECT_NEWER_0X8014_01 = kpWorld(Set(1), Set(1, 2), Set(), false, false)
    .then(invFetchCandidate("r1", 1))
    .then(invFetchCandidate("r2", 2))
    .then(invCommit(if (olderThanObservedPq(s.kp.held, 1)) Set(2) else Set(1), false, false))
    .expect(P_NOSTR_SELECT_NEWER_0X8014_01 and NV_P_NOSTR_SELECT_NEWER_0X8014_01 and
      s.kp.sel == Set(2))

  // What a withholding relay can still achieve: the inviter that never
  // observes the newer candidate selects the older one (L551-L552 residual).
  run Witness_WithheldNewerCandidate = kpWorld(Set(1), Set(1, 2), Set(), false, false)
    .then(invFetchCandidate("r1", 1))
    .then(invCommit(Set(1), false, false))
    .then(invSendWelcome(1))
    .expect(P_NOSTR_SELECT_NEWER_0X8014_01 and P_NOSTR_SELECT_0X8014_01 and
      s.kp.welcomes == Set({ kp: 1, kind: 444, ok: true, honest: true }))

  run PropertyWitness_P_NOSTR_SELECT_TRANSITIONAL_01 = kpWorld(Set(2, 6), NoCands, Set(), true, false)
    .then(invFetchCandidate("r1", 2))
    .then(invFetchCandidate("r1", 6))
    .then(invCommit(if (strictAllows(s.kp.inviter_strict, Set(2, 6))) Set(2, 6) else Set(2),
                    false, false))
    .expect(P_NOSTR_SELECT_TRANSITIONAL_01 and NV_P_NOSTR_SELECT_TRANSITIONAL_01 and
      s.kp.sel == Set(2))

  // A pre-0x8014 inviter sends a legacy Welcome for a 0x8014 KeyPackage.
  run PropertyWitness_P_NOSTR_SELECT_RECEIVER_POLICY_01 = kpWorld(NoCands, NoCands, Set(), false, false)
    .then(advWelcome(2, 444, true))
    .then(recvWelcome({ kp: 2, kind: 444, ok: true, honest: false }))
    .expect(P_NOSTR_SELECT_RECEIVER_POLICY_01 and NV_P_NOSTR_SELECT_RECEIVER_POLICY_01 and
      s.kp.consumed == Set(2))

  // A strict receiver refuses the legacy delivery, then joins through a
  // kind 442 delivery for the same KeyPackage.
  run Witness_StrictReceiverRefusalLeavesKeyPackage = kpWorld(NoCands, NoCands, Set(), false, true)
    .then(advWelcome(2, 444, true))
    .then(recvWelcome({ kp: 2, kind: 444, ok: true, honest: false }))
    .expect(P_NOSTR_SELECT_RECEIVER_POLICY_01 and s.kp.consumed == Set())
    .then(advWelcome(2, 442, true))
    .then(recvWelcome({ kp: 2, kind: 442, ok: true, honest: false }))
    .expect(P_NOSTR_SELECT_RECEIVER_POLICY_01 and
      NV_P_NOSTR_SELECT_RECEIVER_POLICY_01_STRICT and s.kp.consumed == Set(2))

  run PropertyWitness_P_NOSTR_WELCOME_DECODE_FAILURE_01 = kpWorld(NoCands, NoCands, Set(), false, false)
    .then(advWelcome(2, 442, false))
    .then(recvWelcome({ kp: 2, kind: 442, ok: false, honest: false }))
    .expect(P_NOSTR_WELCOME_DECODE_FAILURE_01 and s.kp.consumed == Set())
    .then(advWelcome(2, 442, true))
    .then(recvWelcome({ kp: 2, kind: 442, ok: true, honest: false }))
    .expect(P_NOSTR_WELCOME_DECODE_FAILURE_01 and NV_P_NOSTR_WELCOME_DECODE_FAILURE_01 and
      s.kp.consumed == Set(2))

  // The deletion request has created_at 2: it covers candidate 2 (created_at
  // 2) and not candidate 8 (created_at 3) in the same slot.
  run PropertyWitness_P_NOSTR_SLOT_DELETION_01 = kpWorld(Set(2, 8), NoCands, Set("r1"), false, false)
    .then(invFetchDeletion("r1"))
    .then(invFetchCandidate("r1", 2))
    .then(invFetchCandidate("r1", 8))
    .then(invCommit(if (deletionCovers(2)) Set(8) else Set(2), false, false))
    .expect(P_NOSTR_SLOT_DELETION_01 and NV_P_NOSTR_SLOT_DELETION_01 and s.kp.sel == Set(8))

  run PropertyWitness_P_NOSTR_KP_SLOT_DEDUP_01 = kpWorld(Set(2, 5), NoCands, Set(), false, false)
    .then(invFetchCandidate("r1", 2))
    .then(invFetchCandidate("r1", 5))
    .then(invCommit(if (logicalDevice(2) != logicalDevice(5)) Set(2, 5) else Set(2),
                    false, false))
    .expect(P_NOSTR_KP_SLOT_DEDUP_01 and NV_P_NOSTR_KP_SLOT_DEDUP_01 and s.kp.sel == Set(2))

  run PropertyWitness_P_NOSTR_KP_SLOT_ID_01 = kpWorld(NoCands, NoCands, Set(), false, false)
    .then(acctPublish("r1", 2))
    .then(acctDeviceRestart)
    .then(acctPublish("r2", 5))
    .expect(P_NOSTR_KP_SLOT_ID_01 and NV_P_NOSTR_KP_SLOT_ID_01 and s.gh.dev_slots == Set(1))

  run PropertyWitness_P_NOSTR_KP_CLIENT_TAG_01 = kpWorld(Set(1, 7), NoCands, Set(), false, false)
    .then(invFetchCandidate("r1", 1))
    .then(invFetchCandidate("r1", 7))
    .expect(P_NOSTR_KP_CLIENT_TAG_01 and NV_P_NOSTR_KP_CLIENT_TAG_01 and
      s.kp.held == Set(1, 7))

  run PropertyWitness_P_NOSTR_WIRE_SIZE_TREE_SOURCE_01 = kpWorld(Set(2, 6), NoCands, Set(), false, false)
    .then(invFetchCandidate("r1", 2))
    .then(invFetchCandidate("r1", 6))
    .then(invCommit(Set(2, 6), treeSourceAllowed(Set(2, 6), true), true))
    .expect(P_NOSTR_WIRE_SIZE_TREE_SOURCE_01 and NV_P_NOSTR_WIRE_SIZE_TREE_SOURCE_01 and
      not(s.kp.ext_tree))
}
