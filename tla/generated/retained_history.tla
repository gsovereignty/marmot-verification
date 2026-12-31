--------------------------- MODULE retained_history ---------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Int);
*)
AppPayloadPastEpochLimit == 5

VARIABLE
  (*
    @type: { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), lifecycle: Int, nextId: Int, pass_base: Int, pass_open: Bool, stale: Set(Int), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) };
  *)
  s

(*
  @type: (() => Int);
*)
MaxRewind == 5

(*
  @type: (() => Str);
*)
BeyondAnchor == "BeyondAnchor"

(*
  @type: (() => Str);
*)
MissingRetainedAnchor == "MissingRetainedAnchor"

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
Stable == 0

(*
  @type: (() => Str);
*)
Stale == "stale"

(*
  @type: (() => Int);
*)
Unrecoverable == 4

(*
  @type: ((Int, Int) => Bool);
*)
inAppWindow(referenceTip_102, messageEpoch_102) ==
  referenceTip_102 - messageEpoch_102 <= AppPayloadPastEpochLimit

(*
  @type: ((Int, { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }) => Bool);
*)
deferredExpiredRule(tip_72, c_72) == tip_72 - c_72["source_epoch"] > MaxRewind

(*
  @type: ((Int, Int, Int) => Bool);
*)
insideRollbackHorizon(epoch_90, anchor_90, base_90) ==
  epoch_90 >= anchor_90 /\ base_90 - epoch_90 <= MaxRewind

(*
  @type: (() => Bool);
*)
init ==
  s
      = [anchor |-> 1,
        pass_open |-> FALSE,
        pass_base |-> 6,
        canonical_tip |-> 6,
        lifecycle |-> Stable,
        tip_when_unrecoverable |-> -1,
        commits |-> SetAsFun({}),
        deferred |-> {},
        stale |-> {},
        dispositions |-> SetAsFun({}),
        categories |-> SetAsFun({}),
        eval_base |-> SetAsFun({}),
        appMsgs |-> SetAsFun({}),
        delivered |-> {},
        expired |-> {},
        deliveredRefTip |-> SetAsFun({}),
        witnesses |-> SetAsFun({}),
        nextId |-> 100]

(*
  @type: (({ fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }) => Bool);
*)
addCommit(c_413) ==
  ~(c_413["id"] \in DOMAIN (s["commits"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["commits"] =
              LET (*
                @type: (() => (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }));
              *)
              __quint_var0 == s["commits"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var1 == DOMAIN __quint_var0
              IN
              [
                __quint_var2 \in {c_413["id"]} \union __quint_var1 |->
                  IF __quint_var2 = c_413["id"]
                  THEN c_413
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF c_413["id"] >= s["nextId"] THEN c_413["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ id: Int, mls_epoch: Int }) => Bool);
*)
addAppMsg(m_742) ==
  ~(m_742["id"] \in DOMAIN (s["appMsgs"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["appMsgs"] =
              LET (*
                @type: (() => (Int -> { id: Int, mls_epoch: Int }));
              *)
              __quint_var3 == s["appMsgs"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var4 == DOMAIN __quint_var3
              IN
              [
                __quint_var5 \in {m_742["id"]} \union __quint_var4 |->
                  IF __quint_var5 = m_742["id"]
                  THEN m_742
                  ELSE (__quint_var3)[__quint_var5]
              ]
        ] EXCEPT
          !["nextId"] =
            IF m_742["id"] >= s["nextId"] THEN m_742["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }, Int, Int, Int) => Str);
*)
lateCommitCategory(c_164, anchor_164, base_164, tip_164) ==
  IF c_164["source_epoch"] < anchor_164
  THEN BeyondAnchor
  ELSE IF c_164["retained_state_lost"]
    /\ insideRollbackHorizon(c_164["source_epoch"], anchor_164, base_164)
  THEN MissingRetainedAnchor
  ELSE IF c_164["retained_state_lost"]
  THEN "outside_rollback_horizon"
  ELSE IF ~(c_164["parent_present"])
  THEN IF deferredExpiredRule(tip_164, c_164)
  THEN "deferred_expired"
  ELSE Deferred
  ELSE IF c_164["fork_epoch"] > base_164
    \/ ~(insideRollbackHorizon(c_164["fork_epoch"], anchor_164, base_164))
  THEN "outside_rollback_horizon"
  ELSE Accepted

(*
  @type: (({ candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) => Bool);
*)
recordWitness(w_915) ==
  LET (*
    @type: (() => Bool);
  *)
  counted ==
    (w_915["mls_epoch"] > w_915["fork_epoch"]
        /\ w_915["mls_epoch"] <= w_915["candidate_tip"])
      /\ inAppWindow(w_915["candidate_tip"], w_915["mls_epoch"])
  IN
  ~(w_915["id"] \in DOMAIN (s["witnesses"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["witnesses"] =
              LET (*
                @type: (() => (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }));
              *)
              __quint_var6 == s["witnesses"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var7 == DOMAIN __quint_var6
              IN
              [
                __quint_var8 \in {w_915["id"]} \union __quint_var7 |->
                  IF __quint_var8 = w_915["id"]
                  THEN [ w_915 EXCEPT !["counted"] = counted ]
                  ELSE (__quint_var6)[__quint_var8]
              ]
        ] EXCEPT
          !["nextId"] =
            IF w_915["id"] >= s["nextId"] THEN w_915["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (() => Bool);
*)
addRandomCommit ==
  \E sourceEp \in { 0, 2, 4, 5, 6, 7, 9 }:
    \E forkEp \in { 0, 1, 3, 5, 6, 7 }:
      \E parent \in { TRUE, FALSE }:
        \E lost \in 0 .. 3:
          s["nextId"] < 600
            /\ addCommit([id |-> s["nextId"],
              source_epoch |-> sourceEp,
              fork_epoch |-> forkEp,
              parent_present |-> parent,
              retained_state_lost |-> lost = 0])

(*
  @type: (({ anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), lifecycle: Int, nextId: Int, pass_base: Int, pass_open: Bool, stale: Set(Int), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) }, Int) => { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), lifecycle: Int, nextId: Int, pass_base: Int, pass_open: Bool, stale: Set(Int), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) });
*)
reclassifyAt(st_325, newTip_325) ==
  LET (*
    @type: (() => Set(Int));
  *)
  expiredDeferred ==
    {
      id_236 \in DOMAIN (st_325["dispositions"]):
        (st_325["dispositions"][id_236] = Deferred
            /\ st_325["categories"][id_236] /= MissingRetainedAnchor)
          /\ deferredExpiredRule(newTip_325, st_325["commits"][id_236])
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  agedCandidates ==
    {
      id_263 \in DOMAIN (st_325["dispositions"]):
        st_325["dispositions"][id_263] = Accepted
          /\ newTip_325 - st_325["commits"][id_263]["fork_epoch"] > MaxRewind
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  newlyStale == expiredDeferred \union agedCandidates
  IN
  [
    [
      [
        [
          st_325 EXCEPT
            !["dispositions"] =
              (LET (*
                @type: (((Int -> Str), Int) => (Int -> Str));
              *)
              __QUINT_LAMBDA0(acc_282, id_282) ==
                LET (*@type: (() => (Int -> Str)); *) __quint_var9 == acc_282 IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var10 == DOMAIN __quint_var9
                IN
                [
                  __quint_var11 \in {id_282} \union __quint_var10 |->
                    IF __quint_var11 = id_282
                    THEN Stale
                    ELSE (__quint_var9)[__quint_var11]
                ]
              IN
              ApaFoldSet(__QUINT_LAMBDA0, st_325["dispositions"], (newlyStale)))
        ] EXCEPT
          !["categories"] =
            (LET (*
              @type: (((Int -> Str), Int) => (Int -> Str));
            *)
            __QUINT_LAMBDA2(acc_305, id_305) ==
              LET (*@type: (() => (Int -> Str)); *) __quint_var15 == acc_305 IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var16 == DOMAIN __quint_var15
              IN
              [
                __quint_var17 \in {id_305} \union __quint_var16 |->
                  IF __quint_var17 = id_305
                  THEN "ineligible_live_tip"
                  ELSE (__quint_var15)[__quint_var17]
              ]
            IN
            ApaFoldSet(__QUINT_LAMBDA2, ((LET (*
              @type: (((Int -> Str), Int) => (Int -> Str));
            *)
            __QUINT_LAMBDA1(acc_297, id_297) ==
              LET (*@type: (() => (Int -> Str)); *) __quint_var12 == acc_297 IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var13 == DOMAIN __quint_var12
              IN
              [
                __quint_var14 \in {id_297} \union __quint_var13 |->
                  IF __quint_var14 = id_297
                  THEN "deferred_expired"
                  ELSE (__quint_var12)[__quint_var14]
              ]
            IN
            ApaFoldSet(__QUINT_LAMBDA1, st_325["categories"], (expiredDeferred)))),
            (agedCandidates)))
      ] EXCEPT
        !["deferred"] = st_325["deferred"] \ newlyStale
    ] EXCEPT
      !["stale"] = st_325["stale"] \union newlyStale
  ]

(*
  @type: ((Int) => Bool);
*)
deliverMsg(msgId_841) ==
  LET (*
    @type: (() => { id: Int, mls_epoch: Int });
  *)
  m == s["appMsgs"][msgId_841]
  IN
  LET (*@type: (() => Int); *) ref == s["canonical_tip"] IN
  LET (*@type: (() => Bool); *) future == (m)["mls_epoch"] > ref IN
  LET (*
    @type: (() => Bool);
  *)
  inWindow == ~future /\ inAppWindow((ref), (m)["mls_epoch"])
  IN
  msgId_841 \in DOMAIN (s["appMsgs"])
    /\ ~(msgId_841 \in s["delivered"])
    /\ ~(msgId_841 \in s["expired"])
    /\ s'
      := [
        [
          [
            s EXCEPT
              !["delivered"] =
                IF inWindow
                THEN s["delivered"] \union {msgId_841}
                ELSE s["delivered"]
          ] EXCEPT
            !["deliveredRefTip"] =
              IF inWindow
              THEN LET (*
                @type: (() => (Int -> Int));
              *)
              __quint_var18 == s["deliveredRefTip"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var19 == DOMAIN __quint_var18
              IN
              [
                __quint_var20 \in {msgId_841} \union __quint_var19 |->
                  IF __quint_var20 = msgId_841
                  THEN ref
                  ELSE (__quint_var18)[__quint_var20]
              ]
              ELSE s["deliveredRefTip"]
        ] EXCEPT
          !["expired"] =
            IF ~future /\ ~inWindow
            THEN s["expired"] \union {msgId_841}
            ELSE s["expired"]
      ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }, Int, Int, Int) => Str);
*)
lateCommitDisposition(c_201, anchor_201, base_201, tip_201) ==
  LET (*
    @type: (() => Str);
  *)
  cat == lateCommitCategory(c_201, anchor_201, base_201, tip_201)
  IN
  IF cat = MissingRetainedAnchor
  THEN Deferred
  ELSE IF (cat = BeyondAnchor \/ cat = "deferred_expired")
    \/ cat = "outside_rollback_horizon"
  THEN Stale
  ELSE cat

(*
  @type: ((Int) => Bool);
*)
advanceTip(newTip_696) ==
  LET (*
    @type: (() => { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), lifecycle: Int, nextId: Int, pass_base: Int, pass_open: Bool, stale: Set(Int), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) });
  *)
  stepped ==
    [
      [
        [ s EXCEPT !["canonical_tip"] = newTip_696 ] EXCEPT
          !["pass_open"] = FALSE
      ] EXCEPT
        !["pass_base"] = newTip_696
    ]
  IN
  newTip_696 >= s["canonical_tip"]
    /\ s'
      := (IF s["lifecycle"] = Unrecoverable
      THEN s
      ELSE reclassifyAt((stepped), newTip_696))

(*
  @type: (({ anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), lifecycle: Int, nextId: Int, pass_base: Int, pass_open: Bool, stale: Set(Int), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) }, Int, { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }, Int) => { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), lifecycle: Int, nextId: Int, pass_base: Int, pass_open: Bool, stale: Set(Int), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) });
*)
withVerdict(st_538, id_538, c_538, base_538) ==
  LET (*
    @type: (() => Str);
  *)
  cat ==
    lateCommitCategory(c_538, st_538["anchor"], base_538, st_538[
      "canonical_tip"
    ])
  IN
  LET (*
    @type: (() => Str);
  *)
  disp ==
    lateCommitDisposition(c_538, st_538["anchor"], base_538, st_538[
      "canonical_tip"
    ])
  IN
  LET (*
    @type: (() => Bool);
  *)
  unrecoverableNow ==
    cat = MissingRetainedAnchor /\ st_538["lifecycle"] /= Unrecoverable
  IN
  [
    [
      [
        [
          [
            [
              [
                st_538 EXCEPT
                  !["dispositions"] =
                    LET (*
                      @type: (() => (Int -> Str));
                    *)
                    __quint_var21 == st_538["dispositions"]
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var22 == DOMAIN __quint_var21
                    IN
                    [
                      __quint_var23 \in {id_538} \union __quint_var22 |->
                        IF __quint_var23 = id_538
                        THEN disp
                        ELSE (__quint_var21)[__quint_var23]
                    ]
              ] EXCEPT
                !["categories"] =
                  LET (*
                    @type: (() => (Int -> Str));
                  *)
                  __quint_var24 == st_538["categories"]
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var25 == DOMAIN __quint_var24
                  IN
                  [
                    __quint_var26 \in {id_538} \union __quint_var25 |->
                      IF __quint_var26 = id_538
                      THEN cat
                      ELSE (__quint_var24)[__quint_var26]
                  ]
            ] EXCEPT
              !["eval_base"] =
                LET (*
                  @type: (() => (Int -> Int));
                *)
                __quint_var27 == st_538["eval_base"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var28 == DOMAIN __quint_var27
                IN
                [
                  __quint_var29 \in {id_538} \union __quint_var28 |->
                    IF __quint_var29 = id_538
                    THEN base_538
                    ELSE (__quint_var27)[__quint_var29]
                ]
          ] EXCEPT
            !["deferred"] =
              IF disp = Deferred
              THEN st_538["deferred"] \union {id_538}
              ELSE st_538["deferred"] \ {id_538}
        ] EXCEPT
          !["stale"] =
            IF disp = Stale
            THEN st_538["stale"] \union {id_538}
            ELSE st_538["stale"] \ {id_538}
      ] EXCEPT
        !["lifecycle"] =
          IF cat = MissingRetainedAnchor
          THEN Unrecoverable
          ELSE st_538["lifecycle"]
    ] EXCEPT
      !["tip_when_unrecoverable"] =
        IF unrecoverableNow
        THEN st_538["canonical_tip"]
        ELSE st_538["tip_when_unrecoverable"]
  ]

(*
  @type: ((Int) => Bool);
*)
enqueueCommit(id_586) ==
  LET (*
    @type: (() => Int);
  *)
  base == IF s["pass_open"] THEN s["pass_base"] ELSE s["canonical_tip"]
  IN
  id_586 \in DOMAIN (s["commits"])
    /\ ~(id_586 \in DOMAIN (s["dispositions"]))
    /\ s'
      := withVerdict([
        [ s EXCEPT !["pass_open"] = TRUE ] EXCEPT
          !["pass_base"] = base
      ], id_586, s["commits"][id_586], (base))

(*
  @type: ((Int) => Bool);
*)
supplyParent(id_661) ==
  LET (*
    @type: (() => Int);
  *)
  base == IF s["pass_open"] THEN s["pass_base"] ELSE s["canonical_tip"]
  IN
  LET (*
    @type: (() => { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int });
  *)
  c2 == [ s["commits"][id_661] EXCEPT !["parent_present"] = TRUE ]
  IN
  id_661 \in DOMAIN (s["commits"])
    /\ id_661 \in DOMAIN (s["dispositions"])
    /\ s["dispositions"][id_661] = Deferred
    /\ s["categories"][id_661] = Deferred
    /\ s'
      := withVerdict([
        [
          [
            s EXCEPT
              !["commits"] =
                LET (*
                  @type: (() => (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }));
                *)
                __quint_var30 == s["commits"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var31 == DOMAIN __quint_var30
                IN
                [
                  __quint_var32 \in {id_661} \union __quint_var31 |->
                    IF __quint_var32 = id_661
                    THEN c2
                    ELSE (__quint_var30)[__quint_var32]
                ]
          ] EXCEPT
            !["pass_open"] = TRUE
        ] EXCEPT
          !["pass_base"] = base
      ], id_661, (c2), (base))

(*
  @type: (() => Bool);
*)
step ==
  \E back \in { 1, 2, 3, 4 }:
    \E delta \in { 1, 2, 3 }:
      \E ep \in { 0, 2, 4, 5, 6, 7, 9, 11 }:
        \E mlsEp \in { 0, 2, 4, 5, 6, 7, 9 }:
          \E candidateTip \in { 4, 6, 8, 9, 10 }:
            \E forkEp \in { 0, 1, 2, 4, 5 }:
              LET (*@type: (() => Int); *) id == s["nextId"] - back IN
              addRandomCommit
                \/ enqueueCommit((id))
                \/ advanceTip((s["canonical_tip"] + delta))
                \/ supplyParent((id))
                \/ (s["nextId"] < 700
                  /\ addAppMsg([id |-> s["nextId"], mls_epoch |-> ep]))
                \/ deliverMsg((id))
                \/ (s["nextId"] < 800
                  /\ recordWitness([id |-> s["nextId"],
                    mls_epoch |-> mlsEp,
                    candidate_tip |-> candidateTip,
                    fork_epoch |-> forkEp,
                    counted |-> FALSE]))

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
