--------------------------- MODULE retained_history ---------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: ((Int, Int) => Int);
*)
deliveryReferenceTip(selectedTip_75, previousTip_75) == selectedTip_75

(*
  @type: ((Int, Int) => Int);
*)
witnessReferenceTip(candidateTip_83, forkEpoch_83) == candidateTip_83

VARIABLE
  (*
    @type: { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), lifecycle: Int, nextId: Int, pass_base: Int, previous_tip: Int, stale: Set(Int), witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int, sender: Str }) };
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
AppPayloadPastEpochLimit == 5

(*
  @type: (() => Int);
*)
Unrecoverable == 4

(*
  @type: ((Int, { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }) => Bool);
*)
deferredExpiredRule(tip_67, c_67) == tip_67 - c_67["source_epoch"] > MaxRewind

(*
  @type: (() => Bool);
*)
init ==
  s
      = [anchor |-> 1,
        pass_base |-> 6,
        canonical_tip |-> 6,
        previous_tip |-> 6,
        lifecycle |-> Stable,
        commits |-> SetAsFun({}),
        deferred |-> {},
        stale |-> {},
        dispositions |-> SetAsFun({}),
        categories |-> SetAsFun({}),
        appMsgs |-> SetAsFun({}),
        delivered |-> {},
        deliveredRefTip |-> SetAsFun({}),
        witnesses |-> SetAsFun({}),
        nextId |-> 100]

(*
  @type: (({ fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }) => Bool);
*)
addCommit(c_346) ==
  ~(c_346["id"] \in DOMAIN (s["commits"]))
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
                __quint_var2 \in {c_346["id"]} \union __quint_var1 |->
                  IF __quint_var2 = c_346["id"]
                  THEN c_346
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF c_346["id"] >= s["nextId"] THEN c_346["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ id: Int, mls_epoch: Int }) => Bool);
*)
addAppMsg(m_643) ==
  ~(m_643["id"] \in DOMAIN (s["appMsgs"]))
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
                __quint_var5 \in {m_643["id"]} \union __quint_var4 |->
                  IF __quint_var5 = m_643["id"]
                  THEN m_643
                  ELSE (__quint_var3)[__quint_var5]
              ]
        ] EXCEPT
          !["nextId"] =
            IF m_643["id"] >= s["nextId"] THEN m_643["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int, sender: Str }) => Bool);
*)
recordWitness(w_816) ==
  LET (*
    @type: (() => Int);
  *)
  ref == witnessReferenceTip(w_816["candidate_tip"], w_816["fork_epoch"])
  IN
  LET (*
    @type: (() => Bool);
  *)
  counted ==
    (w_816["mls_epoch"] > w_816["fork_epoch"]
        /\ w_816["mls_epoch"] <= w_816["candidate_tip"])
      /\ ref - w_816["mls_epoch"] <= AppPayloadPastEpochLimit
  IN
  ~(w_816["id"] \in DOMAIN (s["witnesses"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["witnesses"] =
              LET (*
                @type: (() => (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int, sender: Str }));
              *)
              __quint_var12 == s["witnesses"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var13 == DOMAIN __quint_var12
              IN
              [
                __quint_var14 \in {w_816["id"]} \union __quint_var13 |->
                  IF __quint_var14 = w_816["id"]
                  THEN [ w_816 EXCEPT !["counted"] = counted ]
                  ELSE (__quint_var12)[__quint_var14]
              ]
        ] EXCEPT
          !["nextId"] =
            IF w_816["id"] >= s["nextId"] THEN w_816["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }, Int, Int, Int) => Str);
*)
lateCommitCategory(c_139, anchor_139, base_139, tip_139) ==
  IF c_139["source_epoch"] < anchor_139
  THEN BeyondAnchor
  ELSE IF c_139["retained_state_lost"]
  THEN MissingRetainedAnchor
  ELSE IF ~(c_139["parent_present"])
  THEN IF deferredExpiredRule(tip_139, c_139)
  THEN "deferred_expired"
  ELSE Deferred
  ELSE IF (c_139["fork_epoch"] < anchor_139 \/ c_139["fork_epoch"] > base_139)
    \/ base_139 - c_139["fork_epoch"] > MaxRewind
  THEN "outside_rollback_horizon"
  ELSE Accepted

(*
  @type: (() => Bool);
*)
addRandomAppMsg ==
  \E ep \in { 0, 2, 4, 5, 6, 7, 9, 11 }:
    s["nextId"] < 700 /\ addAppMsg([id |-> s["nextId"], mls_epoch |-> ep])

(*
  @type: (({ anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), lifecycle: Int, nextId: Int, pass_base: Int, previous_tip: Int, stale: Set(Int), witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int, sender: Str }) }, Int) => { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), lifecycle: Int, nextId: Int, pass_base: Int, previous_tip: Int, stale: Set(Int), witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int, sender: Str }) });
*)
reclassifyAt(st_265, newTip_265) ==
  LET (*
    @type: (() => Set(Int));
  *)
  newlyStale ==
    {
      id_218 \in DOMAIN (st_265["dispositions"]):
        ((id_218 \in DOMAIN (st_265["commits"])
              /\ st_265["dispositions"][id_218] = Deferred)
            /\ st_265["categories"][id_218] /= MissingRetainedAnchor)
          /\ deferredExpiredRule(newTip_265, st_265["commits"][id_218])
    }
  IN
  [
    [
      [
        [
          st_265 EXCEPT
            !["dispositions"] =
              (LET (*
                @type: (((Int -> Str), Int) => (Int -> Str));
              *)
              __QUINT_LAMBDA0(acc_233, id_233) ==
                LET (*@type: (() => (Int -> Str)); *) __quint_var6 == acc_233 IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var7 == DOMAIN __quint_var6
                IN
                [
                  __quint_var8 \in {id_233} \union __quint_var7 |->
                    IF __quint_var8 = id_233
                    THEN Stale
                    ELSE (__quint_var6)[__quint_var8]
                ]
              IN
              ApaFoldSet(__QUINT_LAMBDA0, st_265["dispositions"], (newlyStale)))
        ] EXCEPT
          !["categories"] =
            (LET (*
              @type: (((Int -> Str), Int) => (Int -> Str));
            *)
            __QUINT_LAMBDA1(acc_247, id_247) ==
              LET (*@type: (() => (Int -> Str)); *) __quint_var9 == acc_247 IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var10 == DOMAIN __quint_var9
              IN
              [
                __quint_var11 \in {id_247} \union __quint_var10 |->
                  IF __quint_var11 = id_247
                  THEN "deferred_expired"
                  ELSE (__quint_var9)[__quint_var11]
              ]
            IN
            ApaFoldSet(__QUINT_LAMBDA1, st_265["categories"], (newlyStale)))
      ] EXCEPT
        !["deferred"] = st_265["deferred"] \ newlyStale
    ] EXCEPT
      !["stale"] = st_265["stale"] \union newlyStale
  ]

(*
  @type: (() => Bool);
*)
addRandomCommit ==
  \E sourceEp \in { 0, 2, 4, 5, 6, 7, 9 }:
    \E forkEp \in { 0, 1, 3, 5, 6, 7 }:
      \E parent \in { TRUE, FALSE }:
        \E lost \in { TRUE, FALSE }:
          s["nextId"] < 600
            /\ addCommit([id |-> s["nextId"],
              source_epoch |-> sourceEp,
              fork_epoch |-> forkEp,
              parent_present |-> parent,
              retained_state_lost |-> lost])

(*
  @type: (() => Bool);
*)
recordRandomWitness ==
  \E mlsEp \in { 0, 2, 4, 5, 6, 7, 9 }:
    \E candidateTip \in { 4, 6, 8, 9, 10 }:
      \E forkEp \in { 0, 1, 2, 4, 5 }:
        \E sender \in { "a0", "a1", "a2" }:
          s["nextId"] < 800
            /\ recordWitness([id |-> s["nextId"],
              mls_epoch |-> mlsEp,
              candidate_tip |-> candidateTip,
              fork_epoch |-> forkEp,
              sender |-> sender,
              counted |-> FALSE])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }, Int, Int, Int) => Str);
*)
lateCommitDisposition(c_176, anchor_176, base_176, tip_176) ==
  LET (*
    @type: (() => Str);
  *)
  cat == lateCommitCategory(c_176, anchor_176, base_176, tip_176)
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
advanceTip(newTip_597) ==
  LET (*
    @type: (() => { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), lifecycle: Int, nextId: Int, pass_base: Int, previous_tip: Int, stale: Set(Int), witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int, sender: Str }) });
  *)
  stepped ==
    [
      [ s EXCEPT !["previous_tip"] = s["canonical_tip"] ] EXCEPT
        !["canonical_tip"] = newTip_597
    ]
  IN
  newTip_597 >= s["canonical_tip"] /\ s' := reclassifyAt((stepped), newTip_597)

(*
  @type: ((Int, Int) => Bool);
*)
applyTipAndDeliver(newTip_733, msgId_733) ==
  LET (*
    @type: (() => { id: Int, mls_epoch: Int });
  *)
  m == s["appMsgs"][msgId_733]
  IN
  LET (*
    @type: (() => Int);
  *)
  ref == deliveryReferenceTip(newTip_733, s["previous_tip"])
  IN
  LET (*
    @type: (() => { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), lifecycle: Int, nextId: Int, pass_base: Int, previous_tip: Int, stale: Set(Int), witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int, sender: Str }) });
  *)
  stepped ==
    reclassifyAt([
      [ s EXCEPT !["previous_tip"] = s["canonical_tip"] ] EXCEPT
        !["canonical_tip"] = newTip_733
    ], newTip_733)
  IN
  LET (*
    @type: (() => Bool);
  *)
  inWindow ==
    (m)["mls_epoch"] <= newTip_733
      /\ ref - (m)["mls_epoch"] <= AppPayloadPastEpochLimit
  IN
  msgId_733 \in DOMAIN (s["appMsgs"])
    /\ newTip_733 >= s["canonical_tip"]
    /\ s'
      := [
        [
          (stepped) EXCEPT
            !["delivered"] =
              IF inWindow
              THEN s["delivered"] \union {msgId_733}
              ELSE s["delivered"]
        ] EXCEPT
          !["deliveredRefTip"] =
            IF inWindow
            THEN LET (*
              @type: (() => (Int -> Int));
            *)
            __quint_var15 == s["deliveredRefTip"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var16 == DOMAIN __quint_var15
            IN
            [
              __quint_var17 \in {msgId_733} \union __quint_var16 |->
                IF __quint_var17 = msgId_733
                THEN ref
                ELSE (__quint_var15)[__quint_var17]
            ]
            ELSE s["deliveredRefTip"]
      ]

(*
  @type: (() => Bool);
*)
advanceRandom ==
  \E newTip \in s["canonical_tip"] .. s["canonical_tip"] + 2: advanceTip(newTip)

(*
  @type: (() => Bool);
*)
deliverRandom ==
  \E msgId \in DOMAIN (s["appMsgs"]):
    \E newTip \in s["canonical_tip"] .. s["canonical_tip"] + 2:
      Cardinality((DOMAIN (s["appMsgs"]))) > 0
        /\ applyTipAndDeliver(newTip, msgId)

(*
  @type: ((Int) => Bool);
*)
enqueueCommit(id_456) ==
  LET (*
    @type: (() => { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int });
  *)
  c == s["commits"][id_456]
  IN
  LET (*
    @type: (() => Str);
  *)
  cat ==
    lateCommitCategory((c), s["anchor"], s["pass_base"], s["canonical_tip"])
  IN
  LET (*
    @type: (() => Str);
  *)
  disp ==
    lateCommitDisposition((c), s["anchor"], s["pass_base"], s["canonical_tip"])
  IN
  id_456 \in DOMAIN (s["commits"])
    /\ s'
      := [
        [
          [
            [
              [
                s EXCEPT
                  !["dispositions"] =
                    LET (*
                      @type: (() => (Int -> Str));
                    *)
                    __quint_var18 == s["dispositions"]
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var19 == DOMAIN __quint_var18
                    IN
                    [
                      __quint_var20 \in {id_456} \union __quint_var19 |->
                        IF __quint_var20 = id_456
                        THEN disp
                        ELSE (__quint_var18)[__quint_var20]
                    ]
              ] EXCEPT
                !["categories"] =
                  LET (*
                    @type: (() => (Int -> Str));
                  *)
                  __quint_var21 == s["categories"]
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var22 == DOMAIN __quint_var21
                  IN
                  [
                    __quint_var23 \in {id_456} \union __quint_var22 |->
                      IF __quint_var23 = id_456
                      THEN cat
                      ELSE (__quint_var21)[__quint_var23]
                  ]
            ] EXCEPT
              !["deferred"] =
                IF disp = Deferred
                THEN s["deferred"] \union {id_456}
                ELSE s["deferred"] \ {id_456}
          ] EXCEPT
            !["stale"] =
              IF disp = Stale
              THEN s["stale"] \union {id_456}
              ELSE s["stale"] \ {id_456}
        ] EXCEPT
          !["lifecycle"] =
            IF cat = MissingRetainedAnchor
            THEN Unrecoverable
            ELSE s["lifecycle"]
      ]

(*
  @type: ((Int) => Bool);
*)
supplyParent(id_570) ==
  LET (*
    @type: (() => { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int });
  *)
  c == s["commits"][id_570]
  IN
  LET (*
    @type: (() => { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int });
  *)
  c2 == [ (c) EXCEPT !["parent_present"] = TRUE ]
  IN
  LET (*
    @type: (() => Str);
  *)
  cat ==
    lateCommitCategory((c2), s["anchor"], s["pass_base"], s["canonical_tip"])
  IN
  LET (*
    @type: (() => Str);
  *)
  disp ==
    lateCommitDisposition((c2), s["anchor"], s["pass_base"], s["canonical_tip"])
  IN
  id_570 \in DOMAIN (s["commits"])
    /\ s'
      := [
        [
          [
            [
              [
                s EXCEPT
                  !["commits"] =
                    LET (*
                      @type: (() => (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }));
                    *)
                    __quint_var24 == s["commits"]
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var25 == DOMAIN __quint_var24
                    IN
                    [
                      __quint_var26 \in {id_570} \union __quint_var25 |->
                        IF __quint_var26 = id_570
                        THEN c2
                        ELSE (__quint_var24)[__quint_var26]
                    ]
              ] EXCEPT
                !["dispositions"] =
                  LET (*
                    @type: (() => (Int -> Str));
                  *)
                  __quint_var27 == s["dispositions"]
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var28 == DOMAIN __quint_var27
                  IN
                  [
                    __quint_var29 \in {id_570} \union __quint_var28 |->
                      IF __quint_var29 = id_570
                      THEN disp
                      ELSE (__quint_var27)[__quint_var29]
                  ]
            ] EXCEPT
              !["categories"] =
                LET (*
                  @type: (() => (Int -> Str));
                *)
                __quint_var30 == s["categories"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var31 == DOMAIN __quint_var30
                IN
                [
                  __quint_var32 \in {id_570} \union __quint_var31 |->
                    IF __quint_var32 = id_570
                    THEN cat
                    ELSE (__quint_var30)[__quint_var32]
                ]
          ] EXCEPT
            !["deferred"] =
              IF disp = Deferred
              THEN s["deferred"] \union {id_570}
              ELSE s["deferred"] \ {id_570}
        ] EXCEPT
          !["stale"] =
            IF disp = Stale
            THEN s["stale"] \union {id_570}
            ELSE s["stale"] \ {id_570}
      ]

(*
  @type: (() => Bool);
*)
enqueueRandom ==
  \E id \in {
    k_884 \in DOMAIN (s["commits"]):
      ~(k_884 \in DOMAIN (s["dispositions"]))
  }:
    (\E k_900 \in DOMAIN (s["commits"]): ~(k_900 \in DOMAIN (s["dispositions"])))
      /\ enqueueCommit(id)

(*
  @type: (() => Bool);
*)
supplyParentRandom ==
  \E id \in {
    k_951 \in DOMAIN (s["commits"]):
      (s["commits"][k_951]["parent_present"] = FALSE
          /\ k_951 \in DOMAIN (s["dispositions"]))
        /\ s["categories"][k_951] /= MissingRetainedAnchor
  }:
    (\E k_984 \in DOMAIN (s["commits"]):
        (s["commits"][k_984]["parent_present"] = FALSE
            /\ k_984 \in DOMAIN (s["dispositions"]))
          /\ s["categories"][k_984] /= MissingRetainedAnchor)
      /\ supplyParent(id)

(*
  @type: (() => Bool);
*)
step ==
  addRandomCommit
    \/ enqueueRandom
    \/ advanceRandom
    \/ supplyParentRandom
    \/ addRandomAppMsg
    \/ deliverRandom
    \/ recordRandomWitness

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
