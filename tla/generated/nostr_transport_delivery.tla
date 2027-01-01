----------------------- MODULE nostr_transport_delivery -----------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Bool);
*)
REQ_HIT_COMPLETES_TARGET == FALSE

(*
  @type: (() => Str);
*)
GROUP_H == "G"

(*
  @type: (() => Set(Int));
*)
CandIds == { 1, 2, 3, 4, 5, 6, 7, 8 }

(*
  @type: (() => Int);
*)
DELETION_CREATED_AT == 2

(*
  @type: (() => Int);
*)
BOGUS_EVENT == 99

(*
  @type: (() => (Int -> { client_tag: Str, created_at: Int, rtref: Bool, slot: Str, wrap: Str }));
*)
Cands ==
  SetAsFun({ <<
      1, [slot |-> "P",
        created_at |-> 1,
        wrap |-> "absent",
        client_tag |-> "none",
        rtref |-> FALSE]
    >>,
    <<
      2, [slot |-> "P",
        created_at |-> 2,
        wrap |-> "valid",
        client_tag |-> "ok",
        rtref |-> TRUE]
    >>,
    <<
      3, [slot |-> "P",
        created_at |-> 3,
        wrap |-> "malformed",
        client_tag |-> "none",
        rtref |-> TRUE]
    >>,
    <<
      4, [slot |-> "P",
        created_at |-> 2,
        wrap |-> "leaf_only",
        client_tag |-> "none",
        rtref |-> TRUE]
    >>,
    <<
      5, [slot |-> "S",
        created_at |-> 1,
        wrap |-> "valid",
        client_tag |-> "none",
        rtref |-> TRUE]
    >>,
    <<
      6, [slot |-> "U",
        created_at |-> 1,
        wrap |-> "absent",
        client_tag |-> "none",
        rtref |-> FALSE]
    >>,
    <<
      7, [slot |-> "P",
        created_at |-> 1,
        wrap |-> "absent",
        client_tag |-> "bad",
        rtref |-> FALSE]
    >>,
    <<
      8, [slot |-> "P",
        created_at |-> 3,
        wrap |-> "absent",
        client_tag |-> "none",
        rtref |-> TRUE]
    >> })

(*
  @type: (({ client_tag: Str, created_at: Int, rtref: Bool, slot: Str, wrap: Str }) => Bool);
*)
wrapAcceptable(c_525) == c_525["wrap"] = "valid" \/ c_525["wrap"] = "absent"

(*
  @type: ((Int) => Int);
*)
deviceSlotAfterRestart(d_691) == d_691

(*
  @type: ((Bool, { honest: Bool, kind: Int, kp: Int, ok: Bool }) => Bool);
*)
refusesLegacy(strict_705, m_705) == strict_705 /\ m_705["kind"] = 444

(*
  @type: ((Set(Int), { honest: Bool, kind: Int, kp: Int, ok: Bool }) => Set(Int));
*)
consumedAfterRejectedDelivery(consumed_715, m_715) == consumed_715

(*
  @type: (() => Set(Str));
*)
Relays == { "r1", "r2", "r3" }

(*
  @type: (({ abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) }, { ev: Int, kind: Str, relay: Str }) => Bool);
*)
isAckFor(p_394, m_394) ==
  m_394["ev"] = p_394["event_id"]
    /\ (m_394["kind"] = "ok_accept" \/ m_394["kind"] = "req_hit")

(*
  @type: (({ abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) }, { ev: Int, kind: Str, relay: Str }) => Bool);
*)
isFailureFor(p_414, m_414) ==
  m_414["ev"] = p_414["event_id"] /\ m_414["kind"] = "ok_reject"

(*
  @type: (({ abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) }, Str) => { abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) });
*)
afterAck(p_442, r_442) ==
  [
    [ p_442 EXCEPT !["acked"] = p_442["acked"] \union {r_442} ] EXCEPT
      !["lifecycle"] =
        IF p_442["lifecycle"] = "PendingPublish"
        THEN "Applied"
        ELSE p_442["lifecycle"]
  ]

(*
  @type: (({ abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) }, Str) => { abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) });
*)
afterRejection(p_458, r_458) ==
  [ p_458 EXCEPT !["failed"] = p_458["failed"] \union {r_458} ]

(*
  @type: (({ abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) }, Set(Str)) => { abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) });
*)
afterRotation(p_467, newRouting_467) == p_467

(*
  @type: (({ abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) }) => { abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) });
*)
afterRestart(p_479) ==
  [ [ p_479 EXCEPT !["acked"] = {} ] EXCEPT !["failed"] = {} ]

(*
  @type: (({ abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) }) => Bool);
*)
mayAbandon(p_495) ==
  p_495["lifecycle"] = "PendingPublish" /\ p_495["attempted"] = {}

VARIABLE
  (*
    @type: { env: { expired: Bool, policy: Set(Str), routing: Set(Str), store: (Str -> Set(Int)), sub_accepted: Set({ ev: { h: Str, mid: Int, sig_ok: Bool }, relay: Str }), to_pub: Set({ ev: Int, kind: Str, relay: Str }), to_relay: Set({ ev: Int, relay: Str }) }, gh: { applied_ever: Bool, deletion_at_commit: Bool, delivered: Set({ honest: Bool, kind: Int, kp: Int, ok: Bool }), denied: Set(Str), dev_published_after_restart: Bool, dev_restarted: Bool, dev_slots: Set(Int), early_ack: Bool, observed_at_commit: Set(Int), received: Set({ ev: Int, kind: Str, relay: Str }), restarted: Bool, restarted_outstanding: Bool, rotated: Bool, sent: Set({ ev: Int, relay: Str }), signed0: Int, snapshot0: Set(Str), sub_delivered: Set({ ev: { h: Str, mid: Int, sig_ok: Bool }, relay: Str }), sub_withheld: Set(Str) }, kp: { big: Bool, commit_made: Bool, consumed: Set(Int), deletion: Set(Str), dev_d: Int, dev_next: Int, ext_tree: Bool, held: Set(Int), holds_deletion: Bool, inviter_strict: Bool, observed: Set(Int), recv_strict: Bool, sel: Set(Int), store: (Str -> Set(Int)), welcomes: Set({ honest: Bool, kind: Int, kp: Int, ok: Bool }) }, pub: { abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) } };
  *)
  s

(*
  @type: (({ h: Str, mid: Int, sig_ok: Bool }) => Bool);
*)
subscriberAccepts(e_509) == e_509["sig_ok"] /\ e_509["h"] = GROUP_H

(*
  @type: (() => Set({ h: Str, mid: Int, sig_ok: Bool }));
*)
JunkEvents ==
  { [mid |-> 0, h |-> "X", sig_ok |-> TRUE],
    [mid |-> 0, h |-> GROUP_H, sig_ok |-> FALSE],
    [mid |-> 0, h |-> GROUP_H, sig_ok |-> TRUE] }

(*
  @type: (({ abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) }, Str) => Bool);
*)
targetComplete(p_350, r_350) ==
  r_350 \in p_350["attempted"]
    \/ r_350 \in p_350["prohibited"]
    \/ (p_350["abandoned"] /\ r_350 \in p_350["never_sent"])
    \/ (REQ_HIT_COMPLETES_TARGET /\ r_350 \in p_350["acked"])

(*
  @type: ((Int) => Bool);
*)
inviterValidates(id_534) == wrapAcceptable((Cands)[id_534])

(*
  @type: ((Int) => Bool);
*)
deletionCovers(id_562) ==
  ((Cands)[id_562]["slot"] = "P" \/ (Cands)[id_562]["slot"] = "S")
    /\ (Cands)[id_562]["created_at"] <= DELETION_CREATED_AT

(*
  @type: ((Set(Int), Int) => Bool);
*)
olderThanObservedPq(held_612, id_612) ==
  (Cands)[id_612]["wrap"] = "absent"
    /\ (\E n_609 \in held_612:
      (Cands)[n_609]["wrap"] = "valid"
        /\ (Cands)[n_609]["slot"] = (Cands)[id_612]["slot"]
        /\ (Cands)[n_609]["created_at"] > (Cands)[id_612]["created_at"])

(*
  @type: ((Int) => Str);
*)
logicalDevice(id_627) ==
  IF (Cands)[id_627]["slot"] = "U" THEN "unrelated" ELSE "canonical"

(*
  @type: ((Bool, Set(Int)) => Bool);
*)
strictAllows(strict_648, sel_648) ==
  strict_648 => (\A c_645 \in sel_648: (Cands)[c_645]["wrap"] = "valid")

(*
  @type: ((Set(Int), Bool) => Bool);
*)
treeSourceAllowed(sel_667, ext_667) ==
  ext_667 => (\A c_664 \in sel_667: (Cands)[c_664]["rtref"])

(*
  @type: ((Set(Int), Int) => Int);
*)
welcomeKindFor(sel_685, c_685) ==
  IF (Cands)[c_685]["wrap"] = "valid" THEN 442 ELSE 444

(*
  @type: (({ honest: Bool, kind: Int, kp: Int, ok: Bool }) => Bool);
*)
opensForReceiver(m_735) ==
  m_735["kind"] = 444 \/ (Cands)[m_735["kp"]]["wrap"] = "valid"

(*
  @type: (() => { abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) });
*)
pub == s["pub"]

(*
  @type: (() => { expired: Bool, policy: Set(Str), routing: Set(Str), store: (Str -> Set(Int)), sub_accepted: Set({ ev: { h: Str, mid: Int, sig_ok: Bool }, relay: Str }), to_pub: Set({ ev: Int, kind: Str, relay: Str }), to_relay: Set({ ev: Int, relay: Str }) });
*)
env == s["env"]

(*
  @type: (() => { big: Bool, commit_made: Bool, consumed: Set(Int), deletion: Set(Str), dev_d: Int, dev_next: Int, ext_tree: Bool, held: Set(Int), holds_deletion: Bool, inviter_strict: Bool, observed: Set(Int), recv_strict: Bool, sel: Set(Int), store: (Str -> Set(Int)), welcomes: Set({ honest: Bool, kind: Int, kp: Int, ok: Bool }) });
*)
kp == s["kp"]

(*
  @type: (() => { applied_ever: Bool, deletion_at_commit: Bool, delivered: Set({ honest: Bool, kind: Int, kp: Int, ok: Bool }), denied: Set(Str), dev_published_after_restart: Bool, dev_restarted: Bool, dev_slots: Set(Int), early_ack: Bool, observed_at_commit: Set(Int), received: Set({ ev: Int, kind: Str, relay: Str }), restarted: Bool, restarted_outstanding: Bool, rotated: Bool, sent: Set({ ev: Int, relay: Str }), signed0: Int, snapshot0: Set(Str), sub_delivered: Set({ ev: { h: Str, mid: Int, sig_ok: Bool }, relay: Str }), sub_withheld: Set(Str) });
*)
gh == s["gh"]

(*
  @type: ((Set(Str), Set(Str), Set(Int), Set(Int), Set(Int), Set(Str), Bool, Bool) => Bool);
*)
initWith(routing0_887, policy0_887, k1_887, k2_887, k3_887, del0_887, invStrict_887,
recvStrict_887) ==
  s
      = [pub |->
          [created |-> FALSE,
            event_id |-> 0,
            snapshot |-> {},
            attempted |-> {},
            prohibited |-> {},
            never_sent |-> {},
            acked |-> {},
            failed |-> {},
            lifecycle |-> "Stable",
            fanout_done |-> FALSE,
            abandoned |-> FALSE],
        env |->
          [routing |-> routing0_887,
            policy |-> policy0_887,
            expired |-> FALSE,
            to_relay |-> {},
            to_pub |-> {},
            store |-> [ r_797 \in Relays |-> {} ],
            sub_accepted |-> {}],
        kp |->
          [store |->
              SetAsFun({ <<"r1", k1_887>>, <<"r2", k2_887>>, <<"r3", k3_887>> }),
            deletion |-> del0_887,
            dev_d |-> 0,
            dev_next |-> 1,
            observed |-> {},
            held |-> {},
            holds_deletion |-> FALSE,
            inviter_strict |-> invStrict_887,
            commit_made |-> FALSE,
            sel |-> {},
            ext_tree |-> FALSE,
            big |-> FALSE,
            welcomes |-> {},
            recv_strict |-> recvStrict_887,
            consumed |-> {}],
        gh |->
          [snapshot0 |-> {},
            signed0 |-> 0,
            sent |-> {},
            received |-> {},
            applied_ever |-> FALSE,
            denied |-> {},
            restarted |-> FALSE,
            restarted_outstanding |-> FALSE,
            early_ack |-> FALSE,
            rotated |-> FALSE,
            sub_delivered |-> {},
            sub_withheld |-> {},
            dev_slots |-> {},
            dev_restarted |-> FALSE,
            dev_published_after_restart |-> FALSE,
            observed_at_commit |-> {},
            deletion_at_commit |-> FALSE,
            delivered |-> {}]]

(*
  @type: (({ abandoned: Bool, acked: Set(Str), attempted: Set(Str), created: Bool, event_id: Int, failed: Set(Str), fanout_done: Bool, lifecycle: Str, never_sent: Set(Str), prohibited: Set(Str), snapshot: Set(Str) }, Bool) => Bool);
*)
fanoutMayEnd(p_368, expired_368) ==
  expired_368 \/ (\A r_365 \in p_368["snapshot"]: targetComplete(p_368, r_365))

(*
  @type: ((Str) => Bool);
*)
pubAttempt(r_1064) ==
  (pub)["created"]
    /\ ~((pub)["abandoned"])
    /\ ~((env)["expired"])
    /\ r_1064 \in (pub)["snapshot"]
    /\ r_1064 \in (env)["policy"]
    /\ s'
      := [pub |->
          [ (pub) EXCEPT !["attempted"] = (pub)["attempted"] \union {r_1064} ],
        env |->
          [
            (env) EXCEPT
              !["to_relay"] =
                (env)["to_relay"]
                  \union {[relay |-> r_1064, ev |-> (pub)["event_id"]]}
          ],
        kp |-> kp,
        gh |->
          [
            (gh) EXCEPT
              !["sent"] =
                (gh)["sent"]
                  \union {[relay |-> r_1064, ev |-> (pub)["event_id"]]}
          ]]

(*
  @type: ((Str) => Bool);
*)
pubRecordProhibited(r_1115) ==
  (pub)["created"]
    /\ r_1115 \in (pub)["snapshot"]
    /\ ~(r_1115 \in (env)["policy"])
    /\ ~(r_1115 \in (pub)["attempted"])
    /\ ~(r_1115 \in (pub)["prohibited"])
    /\ s'
      := [pub |->
          [ (pub) EXCEPT !["prohibited"] = (pub)["prohibited"] \union {r_1115} ],
        env |-> env,
        kp |-> kp,
        gh |-> gh]

(*
  @type: (({ ev: Int, kind: Str, relay: Str }) => Bool);
*)
pubReceive(m_1204) ==
  (pub)["created"]
    /\ m_1204 \in (env)["to_pub"]
    /\ s'
      := [pub |->
          IF isAckFor((pub), m_1204)
          THEN afterAck((pub), m_1204["relay"])
          ELSE IF isFailureFor((pub), m_1204)
          THEN afterRejection((pub), m_1204["relay"])
          ELSE pub,
        env |-> env,
        kp |-> kp,
        gh |->
          [
            [
              [ (gh) EXCEPT !["received"] = (gh)["received"] \union {m_1204} ] EXCEPT
                !["applied_ever"] =
                  (gh)["applied_ever"]
                    \/ (isAckFor((pub), m_1204)
                      /\ (pub)["lifecycle"] = "PendingPublish")
            ] EXCEPT
              !["early_ack"] =
                (gh)["early_ack"]
                  \/ (isAckFor((pub), m_1204)
                    /\ ((pub)["snapshot"] \intersect (env)["policy"])
                      \ (pub)["attempted"]
                      /= {})
          ]]

(*
  @type: (() => Bool);
*)
pubCrashRestart ==
  (pub)["created"]
    /\ s'
      := [pub |-> afterRestart((pub)),
        env |-> env,
        kp |-> kp,
        gh |->
          [
            [ (gh) EXCEPT !["restarted"] = TRUE ] EXCEPT
              !["restarted_outstanding"] =
                (gh)["restarted_outstanding"]
                  \/ ((pub)["snapshot"] \intersect (env)["policy"])
                    \ (pub)["attempted"]
                    /= {}
          ]]

(*
  @type: (() => Bool);
*)
pubAbandon ==
  (pub)["created"]
    /\ ~((pub)["abandoned"])
    /\ mayAbandon((pub))
    /\ s'
      := [pub |->
          [
            [
              [ (pub) EXCEPT !["abandoned"] = TRUE ] EXCEPT
                !["lifecycle"] = "Stable"
            ] EXCEPT
              !["never_sent"] = (pub)["snapshot"] \ (pub)["attempted"]
          ],
        env |-> env,
        kp |-> kp,
        gh |-> gh]

(*
  @type: (({ ev: Int, relay: Str }, Str) => Bool);
*)
relayHandle(a_1413, verdict_1413) ==
  a_1413 \in (env)["to_relay"]
    /\ s'
      := [pub |-> pub,
        env |->
          [
            [
              (env) EXCEPT
                !["store"] =
                  IF verdict_1413 = "accept" \/ verdict_1413 = "store_silent"
                  THEN [
                    (env)["store"] EXCEPT
                      ![a_1413["relay"]] =
                        (env)["store"][a_1413["relay"]] \union {a_1413["ev"]}
                  ]
                  ELSE (env)["store"]
            ] EXCEPT
              !["to_pub"] =
                IF verdict_1413 = "accept" \/ verdict_1413 = "lie_accept"
                THEN (env)["to_pub"]
                  \union {[relay |-> a_1413["relay"],
                    kind |-> "ok_accept",
                    ev |-> a_1413["ev"]]}
                ELSE IF verdict_1413 = "reject"
                THEN (env)["to_pub"]
                  \union {[relay |-> a_1413["relay"],
                    kind |-> "ok_reject",
                    ev |-> a_1413["ev"]]}
                ELSE (env)["to_pub"]
          ],
        kp |-> kp,
        gh |-> gh]

(*
  @type: ((Str, Str) => Bool);
*)
relayForward(a_1460, b_1460) ==
  a_1460 /= b_1460
    /\ (env)["store"][a_1460] /= {}
    /\ s'
      := [pub |-> pub,
        env |->
          [
            (env) EXCEPT
              !["store"] =
                [
                  (env)["store"] EXCEPT
                    ![b_1460] =
                      (env)["store"][b_1460] \union (env)["store"][a_1460]
                ]
          ],
        kp |-> kp,
        gh |-> gh]

(*
  @type: ((Str, Bool) => Bool);
*)
relayAnswerReq(r_1512, hit_1512) ==
  (pub)["created"]
    /\ (hit_1512 => (pub)["event_id"] \in (env)["store"][r_1512])
    /\ s'
      := [pub |-> pub,
        env |->
          [
            (env) EXCEPT
              !["to_pub"] =
                (env)["to_pub"]
                  \union {[relay |-> r_1512,
                    kind |-> IF hit_1512 THEN "req_hit" ELSE "req_miss",
                    ev |-> (pub)["event_id"]]}
          ],
        kp |-> kp,
        gh |-> gh]

(*
  @type: ((Str, Str) => Bool);
*)
relayBogusResponse(r_1548, kind_1548) ==
  (pub)["created"]
    /\ s'
      := [pub |-> pub,
        env |->
          [
            (env) EXCEPT
              !["to_pub"] =
                (env)["to_pub"]
                  \union {[relay |-> r_1548,
                    kind |-> kind_1548,
                    ev |-> BOGUS_EVENT]}
          ],
        kp |-> kp,
        gh |-> gh]

(*
  @type: ((Set(Str)) => Bool);
*)
envRotate(newRouting_1588) ==
  newRouting_1588 /= {}
    /\ newRouting_1588 /= (env)["routing"]
    /\ s'
      := [pub |-> afterRotation((pub), newRouting_1588),
        env |-> [ (env) EXCEPT !["routing"] = newRouting_1588 ],
        kp |-> kp,
        gh |->
          [ (gh) EXCEPT !["rotated"] = (gh)["rotated"] \/ (pub)["created"] ]]

(*
  @type: ((Set(Str)) => Bool);
*)
envPolicy(newPolicy_1632) ==
  newPolicy_1632 /= (env)["policy"]
    /\ s'
      := [pub |-> pub,
        env |-> [ (env) EXCEPT !["policy"] = newPolicy_1632 ],
        kp |-> kp,
        gh |->
          [
            (gh) EXCEPT
              !["denied"] =
                IF (pub)["created"]
                THEN (gh)["denied"] \union ((pub)["snapshot"] \ newPolicy_1632)
                ELSE (gh)["denied"]
          ]]

(*
  @type: (() => Bool);
*)
envExpire ==
  (pub)["created"]
    /\ ~((env)["expired"])
    /\ s'
      := [pub |-> pub,
        env |-> [ (env) EXCEPT !["expired"] = TRUE ],
        kp |-> kp,
        gh |-> gh]

(*
  @type: ((Str, { h: Str, mid: Int, sig_ok: Bool }) => Bool);
*)
subDeliverJunk(r_1774, e_1774) ==
  s'
      := [pub |-> pub,
        env |->
          [
            (env) EXCEPT
              !["sub_accepted"] =
                IF subscriberAccepts(e_1774)
                THEN (env)["sub_accepted"]
                  \union {[relay |-> r_1774, ev |-> e_1774]}
                ELSE (env)["sub_accepted"]
          ],
        kp |-> kp,
        gh |->
          [
            (gh) EXCEPT
              !["sub_delivered"] =
                (gh)["sub_delivered"] \union {[relay |-> r_1774, ev |-> e_1774]}
          ]]

(*
  @type: ((Str) => Bool);
*)
subWithheld(r_1817) ==
  (pub)["created"]
    /\ (pub)["event_id"] \in (env)["store"][r_1817]
    /\ ~(r_1817 \in (gh)["sub_withheld"])
    /\ s'
      := [pub |-> pub,
        env |-> env,
        kp |-> kp,
        gh |->
          [
            (gh) EXCEPT
              !["sub_withheld"] = (gh)["sub_withheld"] \union {r_1817}
          ]]

(*
  @type: (() => Bool);
*)
acctDeviceRestart ==
  (kp)["dev_d"] /= 0
    /\ s'
      := [pub |-> pub,
        env |-> env,
        kp |->
          [ (kp) EXCEPT !["dev_d"] = deviceSlotAfterRestart((kp)["dev_d"]) ],
        gh |-> [ (gh) EXCEPT !["dev_restarted"] = TRUE ]]

(*
  @type: ((Str) => Bool);
*)
acctPublishDeletion(r_1988) ==
  ~(r_1988 \in (kp)["deletion"])
    /\ s'
      := [pub |-> pub,
        env |-> env,
        kp |-> [ (kp) EXCEPT !["deletion"] = (kp)["deletion"] \union {r_1988} ],
        gh |-> gh]

(*
  @type: ((Str, Int) => Bool);
*)
invFetchCandidate(r_2046, id_2046) ==
  ~((kp)["commit_made"])
    /\ id_2046 \in (kp)["store"][r_2046]
    /\ ~(id_2046 \in (kp)["observed"])
    /\ s'
      := [pub |-> pub,
        env |-> env,
        kp |->
          [
            [ (kp) EXCEPT !["observed"] = (kp)["observed"] \union {id_2046} ] EXCEPT
              !["held"] =
                IF inviterValidates(id_2046)
                THEN (kp)["held"] \union {id_2046}
                ELSE (kp)["held"]
          ],
        gh |-> gh]

(*
  @type: ((Str) => Bool);
*)
invFetchDeletion(r_2079) ==
  ~((kp)["commit_made"])
    /\ r_2079 \in (kp)["deletion"]
    /\ ~((kp)["holds_deletion"])
    /\ s'
      := [pub |-> pub,
        env |-> env,
        kp |-> [ (kp) EXCEPT !["holds_deletion"] = TRUE ],
        gh |-> gh]

(*
  @type: ((Set(Int), Bool, Bool) => Bool);
*)
invCommit(sel_2181, ext_2181, big_2181) ==
  ~((kp)["commit_made"])
    /\ sel_2181 /= {}
    /\ sel_2181 \subseteq (kp)["held"]
    /\ ((kp)["holds_deletion"]
      => (\A c_2109 \in sel_2181: ~(deletionCovers(c_2109))))
    /\ (\A c_2120 \in sel_2181: ~(olderThanObservedPq((kp)["held"], c_2120)))
    /\ (\A a_2137 \in sel_2181:
      \A b_2135 \in sel_2181:
        a_2137 /= b_2135 => logicalDevice(a_2137) /= logicalDevice(b_2135))
    /\ strictAllows((kp)["inviter_strict"], sel_2181)
    /\ treeSourceAllowed(sel_2181, ext_2181)
    /\ s'
      := [pub |-> pub,
        env |-> env,
        kp |->
          [
            [
              [
                [ (kp) EXCEPT !["commit_made"] = TRUE ] EXCEPT
                  !["sel"] = sel_2181
              ] EXCEPT
                !["ext_tree"] = ext_2181
            ] EXCEPT
              !["big"] = big_2181
          ],
        gh |->
          [
            [ (gh) EXCEPT !["observed_at_commit"] = (kp)["observed"] ] EXCEPT
              !["deletion_at_commit"] = (kp)["holds_deletion"]
          ]]

(*
  @type: ((Int) => Bool);
*)
invSendWelcome(c_2226) ==
  (kp)["commit_made"]
    /\ c_2226 \in (kp)["sel"]
    /\ s'
      := [pub |-> pub,
        env |-> env,
        kp |->
          [
            (kp) EXCEPT
              !["welcomes"] =
                (kp)["welcomes"]
                  \union {[kp |-> c_2226,
                    kind |-> welcomeKindFor((kp)["sel"], c_2226),
                    ok |-> TRUE,
                    honest |-> TRUE]}
          ],
        gh |-> gh]

(*
  @type: ((Int, Int, Bool) => Bool);
*)
advWelcome(c_2263, kind_2263, ok_2263) ==
  s'
      := [pub |-> pub,
        env |-> env,
        kp |->
          [
            (kp) EXCEPT
              !["welcomes"] =
                (kp)["welcomes"]
                  \union {[kp |-> c_2263,
                    kind |-> kind_2263,
                    ok |-> ok_2263,
                    honest |-> FALSE]}
          ],
        gh |-> gh]

(*
  @type: (({ honest: Bool, kind: Int, kp: Int, ok: Bool }) => Bool);
*)
recvWelcome(m_2332) ==
  m_2332 \in (kp)["welcomes"]
    /\ ~(m_2332 \in (gh)["delivered"])
    /\ s'
      := [pub |-> pub,
        env |-> env,
        kp |->
          [
            (kp) EXCEPT
              !["consumed"] =
                IF ~(opensForReceiver(m_2332))
                THEN (kp)["consumed"]
                ELSE IF refusesLegacy((kp)["recv_strict"], m_2332)
                  \/ ~(m_2332["ok"])
                THEN consumedAfterRejectedDelivery((kp)["consumed"], m_2332)
                ELSE (kp)["consumed"] \union {m_2332["kp"]}
          ],
        gh |->
          [ (gh) EXCEPT !["delivered"] = (gh)["delivered"] \union {m_2332} ]]

(*
  @type: (() => Bool);
*)
init ==
  \E routing0 \in SUBSET Relays \ {{}}:
    \E policy0 \in SUBSET Relays:
      \E k1 \in SUBSET CandIds:
        \E k2 \in SUBSET CandIds:
          \E k3 \in SUBSET CandIds:
            \E del0 \in SUBSET Relays:
              \E invStrict \in { TRUE, FALSE }:
                \E recvStrict \in { TRUE, FALSE }:
                  initWith(routing0, policy0, k1, k2, k3, del0, invStrict, recvStrict)

(*
  @type: (() => Bool);
*)
pubCreate ==
  ~((pub)["created"])
    /\ s'
      := [pub |->
          [
            [
              [ [ (pub) EXCEPT !["created"] = TRUE ] EXCEPT !["event_id"] = 1 ] EXCEPT
                !["snapshot"] = (env)["routing"]
            ] EXCEPT
              !["lifecycle"] = "PendingPublish"
          ],
        env |-> env,
        kp |-> kp,
        gh |->
          [
            [
              [ (gh) EXCEPT !["snapshot0"] = (env)["routing"] ] EXCEPT
                !["signed0"] = 1
            ] EXCEPT
              !["denied"] = (env)["routing"] \ (env)["policy"]
          ]]

(*
  @type: ((Str) => Bool);
*)
subDeliverStored(r_1725) ==
  LET (*
    @type: (() => { h: Str, mid: Int, sig_ok: Bool });
  *)
  e == [mid |-> (pub)["event_id"], h |-> GROUP_H, sig_ok |-> TRUE]
  IN
  (pub)["created"]
    /\ (pub)["event_id"] \in (env)["store"][r_1725]
    /\ s'
      := [pub |-> pub,
        env |->
          [
            (env) EXCEPT
              !["sub_accepted"] =
                IF subscriberAccepts((e))
                THEN (env)["sub_accepted"] \union {[relay |-> r_1725, ev |-> e]}
                ELSE (env)["sub_accepted"]
          ],
        kp |-> kp,
        gh |->
          [
            (gh) EXCEPT
              !["sub_delivered"] =
                (gh)["sub_delivered"] \union {[relay |-> r_1725, ev |-> e]}
          ]]

(*
  @type: ((Str, Int) => Bool);
*)
acctPublish(r_1930, id_1930) ==
  LET (*@type: (() => Bool); *) canonical == (Cands)[id_1930]["slot"] /= "U" IN
  LET (*@type: (() => Bool); *) fresh == canonical /\ (kp)["dev_d"] = 0 IN
  ~(id_1930 \in (kp)["store"][r_1930])
    /\ (kp)["dev_next"] <= 3
    /\ s'
      := [pub |-> pub,
        env |-> env,
        kp |->
          [
            [
              [
                (kp) EXCEPT
                  !["store"] =
                    [
                      (kp)["store"] EXCEPT
                        ![r_1930] = (kp)["store"][r_1930] \union {id_1930}
                    ]
              ] EXCEPT
                !["dev_d"] = IF fresh THEN (kp)["dev_next"] ELSE (kp)["dev_d"]
            ] EXCEPT
              !["dev_next"] =
                IF fresh THEN (kp)["dev_next"] + 1 ELSE (kp)["dev_next"]
          ],
        gh |->
          [
            [
              (gh) EXCEPT
                !["dev_slots"] =
                  IF fresh
                  THEN (gh)["dev_slots"] \union {(kp)["dev_next"]}
                  ELSE (gh)["dev_slots"]
            ] EXCEPT
              !["dev_published_after_restart"] =
                (gh)["dev_published_after_restart"]
                  \/ (canonical /\ (gh)["dev_restarted"])
          ]]

(*
  @type: (() => Bool);
*)
pubFinishFanout ==
  (pub)["created"]
    /\ ~((pub)["fanout_done"])
    /\ fanoutMayEnd((pub), (env)["expired"])
    /\ s'
      := [pub |-> [ (pub) EXCEPT !["fanout_done"] = TRUE ],
        env |-> env,
        kp |-> kp,
        gh |-> gh]

(*
  @type: (() => Bool);
*)
stepRelay ==
  (\E a \in (env)["to_relay"]:
      \E v \in { "accept", "reject", "store_silent", "lie_accept" }:
        relayHandle(a, v))
    \/ (\E a \in Relays: \E b \in Relays: relayForward(a, b))
    \/ (\E r \in Relays: \E h \in { TRUE, FALSE }: relayAnswerReq(r, h))
    \/ (\E r \in Relays:
      \E k \in { "ok_accept", "req_hit" }: relayBogusResponse(r, k))
    \/ (\E n \in SUBSET Relays: envRotate(n))
    \/ (\E n \in SUBSET Relays: envPolicy(n))
    \/ envExpire

(*
  @type: (() => Bool);
*)
stepInviter ==
  (\E r \in Relays: \E id \in CandIds: invFetchCandidate(r, id))
    \/ (\E r \in Relays: invFetchDeletion(r))
    \/ (\E sel \in SUBSET ((kp)["held"]):
      \E ext \in { TRUE, FALSE }:
        \E big \in { TRUE, FALSE }: invCommit(sel, ext, big))
    \/ (\E c \in CandIds: invSendWelcome(c))
    \/ (\E c \in CandIds:
      \E k \in { 442, 444 }: \E ok \in { TRUE, FALSE }: advWelcome(c, k, ok))
    \/ (\E m \in (kp)["welcomes"]: recvWelcome(m))

(*
  @type: (() => Bool);
*)
stepSubscriber ==
  (\E r \in Relays: subDeliverStored(r))
    \/ (\E r \in Relays: \E e \in JunkEvents: subDeliverJunk(r, e))
    \/ (\E r \in Relays: subWithheld(r))

(*
  @type: (() => Bool);
*)
stepInvitee ==
  (\E r \in Relays: \E id \in CandIds: acctPublish(r, id))
    \/ acctDeviceRestart
    \/ (\E r \in Relays: acctPublishDeletion(r))

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
stepPublisher ==
  pubCreate
    \/ (\E r \in Relays: pubAttempt(r))
    \/ (\E r \in Relays: pubRecordProhibited(r))
    \/ (\E m \in (env)["to_pub"]: pubReceive(m))
    \/ pubFinishFanout
    \/ pubCrashRestart
    \/ pubAbandon

(*
  @type: (() => Bool);
*)
step == stepPublisher\/ stepRelay\/ stepSubscriber\/ stepInvitee\/ stepInviter

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
