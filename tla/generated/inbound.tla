-------------------------------- MODULE inbound --------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Str);
*)
AppKind == "app"

(*
  @type: (() => Int);
*)
MaxId == 3

(*
  @type: (() => Int);
*)
InitTip == 6

(*
  @type: (() => Int);
*)
InitAnchor == 3

(*
  @type: (() => Str);
*)
CommitKind == "commit"

(*
  @type: ((Int, Int) => Int);
*)
dedupKey(id_125, via_125) == id_125

(*
  @type: (({ authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }, Int) => Bool);
*)
decryptable(m_164, tip_164) == m_164["key_epoch"] <= tip_164

VARIABLE
  (*
    @type: { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) };
  *)
  s

(*
  @type: (() => Str);
*)
InvalidEncoding == "invalid_encoding"

(*
  @type: (() => Int);
*)
MaxRewind == 5

(*
  @type: (({ accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) }, { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }) => Bool);
*)
decryptsOnSelected(st_205, m_205) ==
  IF st_205["switched"]
  THEN m_205["on_branch"] = 1 \/ m_205["source_epoch"] <= st_205["fork_epoch"]
  ELSE m_205["on_branch"] = 0

(*
  @type: (({ accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) }, { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }) => Bool);
*)
onlyOnLosing(st_229, m_229) ==
  (st_229["switched"] /\ m_229["on_branch"] = 0)
    /\ m_229["source_epoch"] > st_229["fork_epoch"]

(*
  @type: (({ accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) }, Int) => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
*)
refuseObject(st_933, id_933) ==
  [
    [
      [ st_933 EXCEPT !["refused"] = st_933["refused"] \union {id_933} ] EXCEPT
        !["ever_refused"] = st_933["ever_refused"] \union {id_933}
    ] EXCEPT
      !["sync_claimed"] = FALSE
  ]

(*
  @type: (() => Int);
*)
Stable == 0

(*
  @type: (() => Int);
*)
AppPayloadPastEpochLimit == 5

(*
  @type: (() => Str);
*)
Stale == "stale"

(*
  @type: (() => Str);
*)
Invalidated == "invalidated"

(*
  @type: (() => Str);
*)
Deferred == "deferred"

(*
  @type: (() => Str);
*)
Accepted == "accepted"

(*
  @type: (() => Int);
*)
Unrecoverable == 4

(*
  @type: (() => Str);
*)
InvalidSignature == "invalid_signature"

(*
  @type: (() => Str);
*)
AuthorizationFailed == "authorization_failed"

(*
  @type: (({ authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }) => Str);
*)
admissionDefect(m_152) ==
  IF m_152["malformed"]
  THEN InvalidEncoding
  ELSE IF ~(m_152["group_known"])
  THEN "unknown_group"
  ELSE IF m_152["own_echo"]
  THEN "own_echo"
  ELSE IF m_152["unsupported_required"]
  THEN "unsupported_required_feature"
  ELSE "none"

(*
  @type: ((Int, Int) => Bool);
*)
deferredExpired(sourceEpoch_176, tip_176) ==
  tip_176 - sourceEpoch_176 > MaxRewind

(*
  @type: (({ accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) }, Bool, Str) => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
*)
stamp(after_1000, repeat_1000, label_1000) ==
  [
    [
      [
        [
          [
            [
              [
                [
                  [
                    [ after_1000 EXCEPT !["last_action"] = label_1000 ] EXCEPT
                      !["max_tip"] =
                        IF after_1000["tip"] > s["max_tip"]
                        THEN after_1000["tip"]
                        ELSE s["max_tip"]
                  ] EXCEPT
                    !["prev_accepted"] = s["accepted"]
                ] EXCEPT
                  !["prev_deferred"] = s["deferred"]
              ] EXCEPT
                !["prev_stale"] = s["stale"]
            ] EXCEPT
              !["prev_canon"] = s["canon"]
          ] EXCEPT
            !["prev_payloads"] = s["payloads"]
        ] EXCEPT
          !["prev_tip"] = s["tip"]
      ] EXCEPT
        !["prev_switched"] = s["switched"]
    ] EXCEPT
      !["last_repeat"] = repeat_1000
  ]

(*
  @type: (() => Bool);
*)
init ==
  s
      = [messages |-> SetAsFun({}),
        seen |-> {},
        parent_auth |-> {},
        accepted |-> {},
        deferred |-> {},
        stale |-> {},
        invalidated |-> {},
        rejected |-> {},
        retained |-> {},
        refused |-> {},
        missing |-> {},
        candidates |-> {},
        superseded |-> {},
        canon |-> {},
        notifications |-> {},
        invalidations |-> {},
        payloads |-> {},
        payload_invalidated |-> {},
        anchor |-> InitAnchor,
        tip |-> InitTip,
        lost |-> {},
        lifecycle |-> Stable,
        switched |-> FALSE,
        fork_epoch |-> 0,
        sync_claimed |-> FALSE,
        processed |-> {},
        applied |-> {},
        applied_twice |-> {},
        out |-> {},
        out_twice |-> {},
        delivered_via |-> {},
        dup_reported |-> {},
        redelivered_deferred |-> {},
        redelivered_final |-> {},
        was_deferred |-> {},
        ever_retained |-> {},
        ever_refused |-> {},
        retried |-> {},
        last_action |-> "init",
        max_tip |-> InitTip,
        prev_accepted |-> {},
        prev_deferred |-> {},
        prev_stale |-> {},
        prev_canon |-> {},
        prev_payloads |-> {},
        prev_tip |-> InitTip,
        prev_switched |-> FALSE,
        last_repeat |-> FALSE]

(*
  @type: (({ accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) }, { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }) => Str);
*)
appOutcome(st_267, m_267) ==
  IF st_267["tip"] - m_267["source_epoch"] > AppPayloadPastEpochLimit
  THEN Stale
  ELSE IF onlyOnLosing(st_267, m_267)
  THEN Invalidated
  ELSE IF ~(decryptsOnSelected(st_267, m_267))
    \/ m_267["source_epoch"] > st_267["tip"]
  THEN Deferred
  ELSE Accepted

(*
  @type: ((Int) => Bool);
*)
loseRetained(epoch_1584) ==
  LET (*
    @type: (() => Set(Int));
  *)
  hit ==
    {
      i_1533 \in s["deferred"]:
        (s["messages"][i_1533]["kind"] = CommitKind
            /\ s["messages"][i_1533]["source_epoch"] = epoch_1584)
          /\ s["tip"] - epoch_1584 <= MaxRewind
    }
  IN
  s["lifecycle"] /= Unrecoverable
    /\ epoch_1584 >= s["anchor"]
    /\ epoch_1584 < s["tip"]
    /\ s'
      := stamp([
        [
          [ s EXCEPT !["lost"] = s["lost"] \union {epoch_1584} ] EXCEPT
            !["missing"] = s["missing"] \union hit
        ] EXCEPT
          !["lifecycle"] = IF hit /= {} THEN Unrecoverable ELSE s["lifecycle"]
      ], FALSE, "loseRetained")

(*
  @type: (() => Bool);
*)
claimSynchronized ==
  s["lifecycle"] /= Unrecoverable
    /\ s["refused"] = {}
    /\ ~(s["sync_claimed"])
    /\ s'
      := stamp([ s EXCEPT !["sync_claimed"] = TRUE ], FALSE, "claimSynchronized")

(*
  @type: (({ accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) }, Set(Int)) => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
*)
admitApps(st_405, ids_405) ==
  LET (*
    @type: (() => Set(Int));
  *)
  acc ==
    {
      i_286 \in ids_405:
        appOutcome(st_405, st_405["messages"][i_286]) = Accepted
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  dfr ==
    {
      i_300 \in ids_405:
        appOutcome(st_405, st_405["messages"][i_300]) = Deferred
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  old ==
    { i_314 \in ids_405: appOutcome(st_405, st_405["messages"][i_314]) = Stale }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  inv ==
    {
      i_328 \in ids_405:
        appOutcome(st_405, st_405["messages"][i_328]) = Invalidated
    }
  IN
  [
    [
      [
        [
          [
            [
              [
                [
                  [
                    st_405 EXCEPT
                      !["accepted"] = st_405["accepted"] \union acc
                  ] EXCEPT
                    !["deferred"] = (st_405["deferred"] \ ids_405) \union dfr
                ] EXCEPT
                  !["stale"] = st_405["stale"] \union old
              ] EXCEPT
                !["invalidated"] = st_405["invalidated"] \union inv
            ] EXCEPT
              !["payloads"] = st_405["payloads"] \union acc
          ] EXCEPT
            !["payload_invalidated"] = st_405["payload_invalidated"] \union inv
        ] EXCEPT
          !["out_twice"] =
            st_405["out_twice"] \union (acc \intersect st_405["out"])
      ] EXCEPT
        !["out"] = st_405["out"] \union acc
    ] EXCEPT
      !["was_deferred"] = st_405["was_deferred"] \union dfr
  ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
loseRetainedRandom == \E epoch \in { 4, 5, 6 }: loseRetained(epoch)

(*
  @type: (({ accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) }, Set(Int)) => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
*)
recoverApps(st_460, ids_460) ==
  LET (*
    @type: (() => Set(Int));
  *)
  bad ==
    { i_423 \in ids_460: admissionDefect(st_460["messages"][i_423]) /= "none" }
  IN
  LET (*
    @type: (() => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
  *)
  gated ==
    [
      [ st_460 EXCEPT !["processed"] = st_460["processed"] \union ids_460 ] EXCEPT
        !["rejected"] =
          st_460["rejected"]
            \union {
              (<<i_446, (admissionDefect(st_460["messages"][i_446]))>>):
                i_446 \in bad
            }
    ]
  IN
  admitApps((gated), (ids_460 \ bad))

(*
  @type: (({ accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) }) => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
*)
sweep(st_648) ==
  LET (*
    @type: (() => Set(Int));
  *)
  expiredWaiting ==
    {
      i_504 \in st_648["deferred"]:
        ((st_648["messages"][i_504]["kind"] = CommitKind
              /\ ~(i_504 \in st_648["parent_auth"]))
            /\ ~(i_504 \in st_648["missing"]))
          /\ deferredExpired(st_648["messages"][i_504]["source_epoch"], st_648[
            "tip"
          ])
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  expiredCandidates ==
    {
      i_522 \in st_648["candidates"]:
        deferredExpired(st_648["messages"][i_522]["source_epoch"], st_648["tip"])
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  expiredLosers ==
    IF st_648["switched"] /\ st_648["tip"] - st_648["fork_epoch"] > MaxRewind
    THEN st_648["superseded"] \intersect st_648["deferred"]
    ELSE {}
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  expired == (expiredWaiting \union expiredCandidates) \union expiredLosers
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  due ==
    {
      i_567 \in st_648["retained"]:
        decryptable(st_648["messages"][i_567], st_648["tip"])
    }
  IN
  LET (*
    @type: (() => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
  *)
  st1 ==
    [
      [
        [
          [
            [
              [ st_648 EXCEPT !["deferred"] = st_648["deferred"] \ expired ] EXCEPT
                !["stale"] = st_648["stale"] \union expired
            ] EXCEPT
              !["candidates"] = st_648["candidates"] \ expiredCandidates
          ] EXCEPT
            !["retained"] = st_648["retained"] \ due
        ] EXCEPT
          !["seen"] =
            st_648["seen"] \union { (dedupKey(i_603, 0)): i_603 \in due }
      ] EXCEPT
        !["retried"] = st_648["retried"] \union due
    ]
  IN
  LET (*
    @type: (() => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
  *)
  st2 == recoverApps((st1), (due))
  IN
  admitApps((st2), {
    i_638 \in (st2)["deferred"]:
      (st2)["messages"][i_638]["kind"] = AppKind
  })

(*
  @type: ((Int) => Bool);
*)
advanceTip(delta_1497) ==
  s["lifecycle"] /= Unrecoverable
    /\ delta_1497 > 0
    /\ s'
      := stamp((sweep([ s EXCEPT !["tip"] = s["tip"] + delta_1497 ])), FALSE, "advanceTip")

(*
  @type: ((Int, Int) => Bool);
*)
selectBranchAt(first_1903, last_1903) ==
  LET (*
    @type: (() => Int);
  *)
  fork == s["messages"][first_1903]["source_epoch"]
  IN
  LET (*
    @type: (() => Int);
  *)
  newTip == s["messages"][last_1903]["source_epoch"] + 1
  IN
  LET (*@type: (() => Bool); *) loserEligible == newTip - fork <= MaxRewind IN
  LET (*
    @type: (() => Set(Int));
  *)
  sup ==
    { i_1653 \in s["canon"]: s["messages"][i_1653]["source_epoch"] >= fork }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  lostPayloads ==
    {
      i_1679 \in s["payloads"]:
        s["messages"][i_1679]["on_branch"] = 0
          /\ s["messages"][i_1679]["source_epoch"] > fork
    }
  IN
  LET (*
    @type: (() => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
  *)
  selected ==
    [
      [
        [
          [
            [
              [
                [
                  [
                    [
                      [
                        [
                          [
                            [
                              [
                                [
                                  [
                                    [ s EXCEPT !["switched"] = TRUE ] EXCEPT
                                      !["fork_epoch"] = fork
                                  ] EXCEPT
                                    !["tip"] = newTip
                                ] EXCEPT
                                  !["canon"] =
                                    (s["canon"] \ sup) \union s["candidates"]
                              ] EXCEPT
                                !["accepted"] =
                                  ((s["accepted"] \ sup) \ lostPayloads)
                                    \union s["candidates"]
                            ] EXCEPT
                              !["deferred"] =
                                IF loserEligible
                                THEN (s["deferred"] \ s["candidates"])
                                  \union sup
                                ELSE s["deferred"] \ s["candidates"]
                          ] EXCEPT
                            !["stale"] =
                              IF loserEligible
                              THEN s["stale"]
                              ELSE s["stale"] \union sup
                        ] EXCEPT
                          !["was_deferred"] =
                            IF loserEligible
                            THEN s["was_deferred"] \union sup
                            ELSE s["was_deferred"]
                      ] EXCEPT
                        !["superseded"] = sup
                    ] EXCEPT
                      !["candidates"] = {}
                  ] EXCEPT
                    !["notifications"] =
                      (s["notifications"] \ sup) \union s["candidates"]
                ] EXCEPT
                  !["invalidations"] = s["invalidations"] \union sup
              ] EXCEPT
                !["invalidated"] = s["invalidated"] \union lostPayloads
            ] EXCEPT
              !["payloads"] = s["payloads"] \ lostPayloads
          ] EXCEPT
            !["payload_invalidated"] =
              s["payload_invalidated"] \union lostPayloads
        ] EXCEPT
          !["applied_twice"] =
            s["applied_twice"] \union (s["candidates"] \intersect s["applied"])
      ] EXCEPT
        !["applied"] = s["applied"] \union s["candidates"]
    ]
  IN
  s["lifecycle"] /= Unrecoverable
    /\ ~(s["switched"])
    /\ first_1903 \in s["candidates"]
    /\ last_1903 \in s["candidates"]
    /\ (\A i_1860 \in s["candidates"]:
      s["messages"][i_1860]["source_epoch"] >= fork)
    /\ (\A i_1875 \in s["candidates"]:
      s["messages"][i_1875]["source_epoch"] < newTip)
    /\ s["tip"] - fork <= MaxRewind
    /\ fork >= s["anchor"]
    /\ s' := stamp((sweep((selected))), FALSE, "selectBranch")

(*
  @type: (({ accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) }, Int) => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
*)
processCommit(st_906, id_906) ==
  LET (*
    @type: (() => { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool });
  *)
  m == st_906["messages"][id_906]
  IN
  IF (m)["source_epoch"] < st_906["anchor"]
  THEN [ st_906 EXCEPT !["stale"] = st_906["stale"] \union {id_906} ]
  ELSE IF (m)["source_epoch"] \in st_906["lost"]
    /\ st_906["tip"] - (m)["source_epoch"] <= MaxRewind
  THEN [
    [
      [
        [ st_906 EXCEPT !["deferred"] = st_906["deferred"] \union {id_906} ] EXCEPT
          !["missing"] = st_906["missing"] \union {id_906}
      ] EXCEPT
        !["was_deferred"] = st_906["was_deferred"] \union {id_906}
    ] EXCEPT
      !["lifecycle"] = Unrecoverable
  ]
  ELSE IF ~(id_906 \in st_906["parent_auth"])
  THEN IF deferredExpired((m)["source_epoch"], st_906["tip"])
  THEN [ st_906 EXCEPT !["stale"] = st_906["stale"] \union {id_906} ]
  ELSE [
    [ st_906 EXCEPT !["deferred"] = st_906["deferred"] \union {id_906} ] EXCEPT
      !["was_deferred"] = st_906["was_deferred"] \union {id_906}
  ]
  ELSE IF ~((m)["sender_sig_ok"])
  THEN [
    st_906 EXCEPT
      !["rejected"] = st_906["rejected"] \union {<<id_906, (InvalidSignature)>>}
  ]
  ELSE IF ~((m)["authz_ok"])
  THEN [
    st_906 EXCEPT
      !["rejected"] =
        st_906["rejected"] \union {<<id_906, (AuthorizationFailed)>>}
  ]
  ELSE IF (m)["source_epoch"] = st_906["tip"]
  THEN sweep([
    [
      [
        [
          [
            [ st_906 EXCEPT !["accepted"] = st_906["accepted"] \union {id_906} ]
              EXCEPT
              !["canon"] = st_906["canon"] \union {id_906}
          ] EXCEPT
            !["notifications"] = st_906["notifications"] \union {id_906}
        ] EXCEPT
          !["applied_twice"] =
            IF id_906 \in st_906["applied"]
            THEN st_906["applied_twice"] \union {id_906}
            ELSE st_906["applied_twice"]
      ] EXCEPT
        !["applied"] = st_906["applied"] \union {id_906}
    ] EXCEPT
      !["tip"] = st_906["tip"] + 1
  ])
  ELSE IF deferredExpired((m)["source_epoch"], st_906["tip"])
  THEN [ st_906 EXCEPT !["stale"] = st_906["stale"] \union {id_906} ]
  ELSE [
    [
      [ st_906 EXCEPT !["deferred"] = st_906["deferred"] \union {id_906} ] EXCEPT
        !["candidates"] = st_906["candidates"] \union {id_906}
    ] EXCEPT
      !["was_deferred"] = st_906["was_deferred"] \union {id_906}
  ]

(*
  @type: (() => Bool);
*)
selectBranch ==
  \E first \in 1 .. MaxId: \E last \in 1 .. MaxId: selectBranchAt(first, last)

(*
  @type: (() => Bool);
*)
advanceTipRandom == \E delta \in 1 .. 4: advanceTip(delta)

(*
  @type: (({ authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }, Int, Bool) => Bool);
*)
deliver(m_1400, via_1400, parentHeld_1400) ==
  LET (*@type: (() => Int); *) id == m_1400["id"] IN
  LET (*@type: (() => Bool); *) known == id \in DOMAIN (s["messages"]) IN
  LET (*@type: (() => Bool); *) repeat == id \in s["processed"] IN
  LET (*
    @type: (() => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
  *)
  st0 ==
    [
      [
        [
          [
            [
              s EXCEPT
                !["messages"] =
                  LET (*
                    @type: (() => (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }));
                  *)
                  __quint_var0 == s["messages"]
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var1 == DOMAIN __quint_var0
                  IN
                  [
                    __quint_var2 \in {(id)} \union __quint_var1 |->
                      IF __quint_var2 = id
                      THEN m_1400
                      ELSE (__quint_var0)[__quint_var2]
                  ]
            ] EXCEPT
              !["delivered_via"] =
                s["delivered_via"] \union {<<(id), via_1400>>}
          ] EXCEPT
            !["parent_auth"] =
              IF (~known /\ parentHeld_1400) /\ m_1400["kind"] = CommitKind
              THEN s["parent_auth"] \union {(id)}
              ELSE s["parent_auth"]
        ] EXCEPT
          !["redelivered_deferred"] =
            IF repeat /\ id \in s["deferred"]
            THEN s["redelivered_deferred"] \union {(id)}
            ELSE s["redelivered_deferred"]
      ] EXCEPT
        !["redelivered_final"] =
          IF repeat /\ (id \in s["applied"] \/ id \in s["out"])
          THEN s["redelivered_final"] \union {(id)}
          ELSE s["redelivered_final"]
    ]
  IN
  LET (*
    @type: (() => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
  *)
  after ==
    IF dedupKey((id), via_1400) \in s["seen"]
    THEN [
      (st0) EXCEPT
        !["dup_reported"] = (st0)["dup_reported"] \union {(id)}
    ]
    ELSE IF id \in s["retained"]
    THEN st0
    ELSE IF ~(decryptable(m_1400, s["tip"]))
    THEN IF s["retained"] /= {}
    THEN refuseObject((st0), (id))
    ELSE [
      [
        [ (st0) EXCEPT !["retained"] = (st0)["retained"] \union {(id)} ] EXCEPT
          !["ever_retained"] = (st0)["ever_retained"] \union {(id)}
      ] EXCEPT
        !["refused"] = (st0)["refused"] \ {(id)}
    ]
    ELSE LET (*
      @type: (() => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
    *)
    st1 ==
      [
        [
          (st0) EXCEPT
            !["seen"] = (st0)["seen"] \union {(dedupKey((id), via_1400))}
        ] EXCEPT
          !["refused"] = (st0)["refused"] \ {(id)}
      ]
    IN
    IF m_1400["kind"] = AppKind
    THEN recoverApps((st1), {(id)})
    ELSE IF admissionDefect(m_1400) /= "none"
    THEN [
      [ (st1) EXCEPT !["processed"] = (st1)["processed"] \union {(id)} ] EXCEPT
        !["rejected"] =
          (st1)["rejected"] \union {<<(id), (admissionDefect(m_1400))>>}
    ]
    ELSE processCommit([
      (st1) EXCEPT
        !["processed"] = (st1)["processed"] \union {(id)}
    ], (id))
  IN
  s["lifecycle"] /= Unrecoverable
    /\ id >= 1
    /\ id <= MaxId
    /\ (known => s["messages"][(id)] = m_1400)
    /\ (m_1400["kind"] = CommitKind \/ m_1400["kind"] = AppKind)
    /\ (m_1400["kind"] = CommitKind => m_1400["key_epoch"] = 0)
    /\ s' := stamp((after), (repeat), "deliver")

(*
  @type: ((Int, Bool) => Bool);
*)
parentArrives(id_1469, authenticated_1469) ==
  LET (*
    @type: (() => { accepted: Set(Int), anchor: Int, applied: Set(Int), applied_twice: Set(Int), candidates: Set(Int), canon: Set(Int), deferred: Set(Int), delivered_via: Set(<<Int, Int>>), dup_reported: Set(Int), ever_refused: Set(Int), ever_retained: Set(Int), fork_epoch: Int, invalidated: Set(Int), invalidations: Set(Int), last_action: Str, last_repeat: Bool, lifecycle: Int, lost: Set(Int), max_tip: Int, messages: (Int -> { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool }), missing: Set(Int), notifications: Set(Int), out: Set(Int), out_twice: Set(Int), parent_auth: Set(Int), payload_invalidated: Set(Int), payloads: Set(Int), prev_accepted: Set(Int), prev_canon: Set(Int), prev_deferred: Set(Int), prev_payloads: Set(Int), prev_stale: Set(Int), prev_switched: Bool, prev_tip: Int, processed: Set(Int), redelivered_deferred: Set(Int), redelivered_final: Set(Int), refused: Set(Int), rejected: Set(<<Int, Str>>), retained: Set(Int), retried: Set(Int), seen: Set(Int), stale: Set(Int), superseded: Set(Int), switched: Bool, sync_claimed: Bool, tip: Int, was_deferred: Set(Int) });
  *)
  replayed ==
    processCommit([
      [ s EXCEPT !["parent_auth"] = s["parent_auth"] \union {id_1469} ] EXCEPT
        !["deferred"] = s["deferred"] \ {id_1469}
    ], id_1469)
  IN
  s["lifecycle"] /= Unrecoverable
    /\ id_1469 \in s["deferred"]
    /\ s["messages"][id_1469]["kind"] = CommitKind
    /\ ~(id_1469 \in s["parent_auth"])
    /\ ~(id_1469 \in s["missing"])
    /\ s'
      := stamp((IF authenticated_1469 THEN replayed ELSE s), FALSE, "parentArrives")

(*
  @type: (() => Bool);
*)
deliverPick ==
  \E id \in 1 .. MaxId:
    \E isApp \in { TRUE, FALSE }:
      \E bad \in 0 .. 11:
        \E epochDraw \in 0 .. 10:
          \E keyDraw \in 0 .. 3:
            \E branchDraw \in 0 .. 3:
              \E sigDraw \in 0 .. 4:
                \E authzDraw \in 0 .. 4:
                  \E via \in { 0, 1 }:
                    \E parentHeld \in { TRUE, FALSE }:
                      LET (*
                        @type: (() => Int);
                      *)
                      sourceEp ==
                        IF epochDraw = 0
                        THEN 0
                        ELSE IF epochDraw = 1
                        THEN 2
                        ELSE IF epochDraw = 2
                        THEN s["tip"] - 1
                        ELSE IF epochDraw = 3
                        THEN s["tip"] + 1
                        ELSE IF epochDraw = 4
                        THEN s["tip"] + 2
                        ELSE IF epochDraw = 5
                        THEN 5
                        ELSE IF epochDraw = 6 THEN s["tip"] - 6 ELSE s["tip"]
                      IN
                      LET (*
                        @type: (() => Int);
                      *)
                      keyEp == IF keyDraw = 0 THEN s["tip"] + 1 ELSE 0
                      IN
                      LET (*
                        @type: (() => Int);
                      *)
                      branch == IF branchDraw = 0 THEN 1 ELSE 0
                      IN
                      LET (*@type: (() => Bool); *) sigOk == sigDraw > 0 IN
                      LET (*@type: (() => Bool); *) authzOk == authzDraw > 0 IN
                      LET (*
                        @type: (() => { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool });
                      *)
                      fresh ==
                        [id |-> id,
                          kind |-> IF isApp THEN AppKind ELSE CommitKind,
                          group_known |-> bad /= 1,
                          malformed |-> bad = 2,
                          unsupported_required |-> bad = 3,
                          own_echo |-> bad = 4,
                          key_epoch |-> IF isApp THEN keyEp ELSE 0,
                          source_epoch |-> sourceEp,
                          on_branch |-> IF isApp THEN branch ELSE 0,
                          sender_sig_ok |-> sigOk,
                          authz_ok |-> authzOk]
                      IN
                      LET (*
                        @type: (() => { authz_ok: Bool, group_known: Bool, id: Int, key_epoch: Int, kind: Str, malformed: Bool, on_branch: Int, own_echo: Bool, sender_sig_ok: Bool, source_epoch: Int, unsupported_required: Bool });
                      *)
                      m ==
                        IF id \in DOMAIN (s["messages"])
                        THEN s["messages"][id]
                        ELSE fresh
                      IN
                      deliver((m), via, parentHeld)

(*
  @type: (() => Bool);
*)
parentArrivesRandom ==
  \E id \in 1 .. MaxId:
    \E authenticated \in { TRUE, FALSE }: parentArrives(id, authenticated)

(*
  @type: (() => Bool);
*)
deliverRandom == s["lifecycle"] /= Unrecoverable /\ deliverPick

(*
  @type: (() => Bool);
*)
step ==
  deliverRandom
    \/ parentArrivesRandom
    \/ advanceTipRandom
    \/ loseRetainedRandom
    \/ claimSynchronized
    \/ selectBranch

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
