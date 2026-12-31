------------------------------ MODULE components ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Str));
*)
AllComponents == { "c1", "c2", "c3", "c99" }

(*
  @type: ((Str) => Bool);
*)
outcomeApplies(outcome_250) ==
  ((outcome_250 = "updated" \/ outcome_250 = "opaque_updated")
      \/ outcome_250 = "removed")
    \/ outcome_250 = "opaque_removed"

(*
  @type: (((Str -> Int), { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) => (Str -> Int));
*)
applyEntry(entries_293, u_293) ==
  IF u_293["op"] = "remove"
  THEN (LET (*
    @type: (((Str -> Int), Str) => (Str -> Int));
  *)
  __QUINT_LAMBDA0(acc_282, k_282) ==
    LET (*@type: (() => (Str -> Int)); *) __quint_var0 == acc_282 IN
    LET (*@type: (() => Set(Str)); *) __quint_var1 == DOMAIN __quint_var0 IN
    [
      __quint_var2 \in {k_282} \union __quint_var1 |->
        IF __quint_var2 = k_282
        THEN entries_293[k_282]
        ELSE (__quint_var0)[__quint_var2]
    ]
  IN
  ApaFoldSet(__QUINT_LAMBDA0, (SetAsFun({})), (DOMAIN entries_293
    \ {u_293["component"]})))
  ELSE LET (*@type: (() => (Str -> Int)); *) __quint_var3 == entries_293 IN
  LET (*@type: (() => Set(Str)); *) __quint_var4 == DOMAIN __quint_var3 IN
  [
    __quint_var5 \in {u_293["component"]} \union __quint_var4 |->
      IF __quint_var5 = u_293["component"]
      THEN u_293["value"]
      ELSE (__quint_var3)[__quint_var5]
  ]

(*
  @type: (({ activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), always_owned: Set(Str), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), required_after: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), registered: Set(Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) }, Str) => Bool);
*)
ownerRuleApplies(st_161, comp_161) ==
  comp_161 \in st_161["always_owned"] \/ comp_161 \in st_161["required"]

(*
  @type: (() => { activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), always_owned: Set(Str), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), required_after: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), registered: Set(Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) });
*)
initialCore ==
  [leaves |-> { "a0", "a1" },
    blank_leaves |-> {"b0"},
    support |->
      SetAsFun({ <<"a0", { "c1", "c2" }>>,
        <<"a1", { "c1", "c2", "c3" }>>,
        <<"b0", {}>> }),
    registered |-> {},
    always_owned |-> {},
    required |-> {"c1"},
    ever_required |-> {"c1"},
    entries |-> SetAsFun({<<"c1", 1>>}),
    updates |-> SetAsFun({}),
    outcomes |-> SetAsFun({}),
    applied_updates |-> {},
    commit_log |-> <<>>,
    activation_log |-> <<>>,
    leaf_rejections |-> 0,
    last_outcome |-> "initialized",
    nextId |-> 1]

VARIABLE
  (*
    @type: { activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), always_owned: Set(Str), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), required_after: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), registered: Set(Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) };
  *)
  s

(*
  @type: (({ activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), always_owned: Set(Str), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), required_after: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), registered: Set(Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) }) => Set(Str));
*)
nonBlankLeaves(st_83) == st_83["leaves"]

(*
  @type: (({ activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), always_owned: Set(Str), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), required_after: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), registered: Set(Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) }, Str) => Bool);
*)
isEligible(st_115, id_115) ==
  id_115 \in st_115["registered"]
    /\ (\A l_112 \in nonBlankLeaves(st_115):
      l_112 \in DOMAIN (st_115["support"])
        /\ id_115 \in st_115["support"][l_112])

(*
  @type: (({ activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), always_owned: Set(Str), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), required_after: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), registered: Set(Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) }, { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) => Str);
*)
updateOutcome(st_230, u_230) ==
  IF ownerRuleApplies(st_230, u_230["component"])
  THEN IF u_230["op"] = "remove" /\ u_230["component"] \in st_230["required"]
  THEN "rejected_required_removal"
  ELSE IF u_230["op"] = "remove"
  THEN IF u_230["component"] \in DOMAIN (st_230["entries"])
  THEN "removed"
  ELSE "rejected_absent_remove"
  ELSE IF u_230["owner_valid"] THEN "updated" ELSE "rejected_invalid"
  ELSE IF u_230["op"] = "remove"
  THEN IF u_230["component"] \in DOMAIN (st_230["entries"])
  THEN "opaque_removed"
  ELSE "rejected_absent_remove"
  ELSE "opaque_updated"

(*
  @type: ((Set(Str), Set(Str)) => Bool);
*)
configure(registered_351, alwaysOwned_351) ==
  s["leaves"] = { "a0", "a1" }
    /\ s["blank_leaves"] = {"b0"}
    /\ s["required"] = {"c1"}
    /\ s["entries"] = SetAsFun({<<"c1", 1>>})
    /\ Len(s["commit_log"]) = 0
    /\ Len(s["activation_log"]) = 0
    /\ s'
      := [
        [ s EXCEPT !["registered"] = registered_351 ] EXCEPT
          !["always_owned"] = alwaysOwned_351
      ]

(*
  @type: (() => Bool);
*)
init == s = initialCore

(*
  @type: ((Str) => Bool);
*)
removeLeaf(leaf_680) ==
  leaf_680 \in s["leaves"]
    /\ Cardinality(s["leaves"]) > 1
    /\ s'
      := [
        [
          [ s EXCEPT !["leaves"] = s["leaves"] \ {leaf_680} ] EXCEPT
            !["blank_leaves"] = s["blank_leaves"] \union {leaf_680}
        ] EXCEPT
          !["last_outcome"] = "leaf_removed"
      ]

(*
  @type: ((Str, Set(Str)) => Bool);
*)
setSupport(leaf_560, comps_560) ==
  LET (*@type: (() => Bool); *) ok == s["required"] \subseteq comps_560 IN
  leaf_560 \in s["leaves"]
    /\ s'
      := [
        [
          [
            s EXCEPT
              !["support"] =
                IF ok
                THEN LET (*
                  @type: (() => (Str -> Set(Str)));
                *)
                __quint_var6 == s["support"]
                IN
                LET (*
                  @type: (() => Set(Str));
                *)
                __quint_var7 == DOMAIN __quint_var6
                IN
                [
                  __quint_var8 \in {leaf_560} \union __quint_var7 |->
                    IF __quint_var8 = leaf_560
                    THEN comps_560
                    ELSE (__quint_var6)[__quint_var8]
                ]
                ELSE s["support"]
          ] EXCEPT
            !["leaf_rejections"] =
              IF ok THEN s["leaf_rejections"] ELSE s["leaf_rejections"] + 1
        ] EXCEPT
          !["last_outcome"] =
            IF ok THEN "leaf_replaced" ELSE "rejected_leaf_support"
      ]

(*
  @type: ((Str, Set(Str)) => Bool);
*)
addLeaf(slot_641, comps_641) ==
  LET (*@type: (() => Bool); *) ok == s["required"] \subseteq comps_641 IN
  slot_641 \in s["blank_leaves"]
    /\ s'
      := [
        [
          [
            [
              [
                s EXCEPT
                  !["leaves"] =
                    IF ok THEN s["leaves"] \union {slot_641} ELSE s["leaves"]
              ] EXCEPT
                !["blank_leaves"] =
                  IF ok
                  THEN s["blank_leaves"] \ {slot_641}
                  ELSE s["blank_leaves"]
            ] EXCEPT
              !["support"] =
                IF ok
                THEN LET (*
                  @type: (() => (Str -> Set(Str)));
                *)
                __quint_var9 == s["support"]
                IN
                LET (*
                  @type: (() => Set(Str));
                *)
                __quint_var10 == DOMAIN __quint_var9
                IN
                [
                  __quint_var11 \in {slot_641} \union __quint_var10 |->
                    IF __quint_var11 = slot_641
                    THEN comps_641
                    ELSE (__quint_var9)[__quint_var11]
                ]
                ELSE s["support"]
          ] EXCEPT
            !["leaf_rejections"] =
              IF ok THEN s["leaf_rejections"] ELSE s["leaf_rejections"] + 1
        ] EXCEPT
          !["last_outcome"] =
            IF ok THEN "leaf_added" ELSE "rejected_leaf_support"
      ]

(*
  @type: (({ activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), always_owned: Set(Str), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), required_after: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), registered: Set(Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) }, Str) => Str);
*)
activationOutcome(st_143, id_143) ==
  IF ~(id_143 \in st_143["registered"])
  THEN "unsupported_requirement"
  ELSE IF id_143 \in st_143["required"]
  THEN "duplicate_ignored"
  ELSE IF isEligible(st_143, id_143)
  THEN "activated"
  ELSE "rejected_unsupported"

(*
  @type: (() => Bool);
*)
randomLeafChange ==
  \E leaf \in { "a0", "a1", "b0" }:
    \E comps \in { { "c1", "c2", "c3" },
      { "c1", "c2" },
      { "c1", "c3" },
      { "c2", "c3" },
      {"c1"} }:
      setSupport(leaf, comps) \/ addLeaf(leaf, comps) \/ removeLeaf(leaf)

(*
  @type: (((Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int })) => Bool);
*)
submitCommit(ops_890) ==
  LET (*
    @type: (() => Set(Str));
  *)
  components == { (ops_890[k_695]["component"]): k_695 \in DOMAIN ops_890 }
  IN
  LET (*
    @type: (() => Bool);
  *)
  duplicate == Cardinality((components)) < Cardinality((DOMAIN ops_890))
  IN
  LET (*
    @type: (() => (Int -> Str));
  *)
  opOutcomes ==
    [ k_716 \in DOMAIN ops_890 |-> updateOutcome(s, ops_890[k_716]) ]
  IN
  LET (*
    @type: (() => Bool);
  *)
  valid ==
    ~duplicate
      /\ (\A k_728 \in DOMAIN ops_890: outcomeApplies((opOutcomes)[k_728]))
  IN
  LET (*
    @type: (() => (Str -> Int));
  *)
  newEntries ==
    IF valid
    THEN (LET (*
      @type: (((Str -> Int), Int) => (Str -> Int));
    *)
    __QUINT_LAMBDA1(acc_745, k_745) == applyEntry(acc_745, ops_890[k_745])
    IN
    ApaFoldSet(__QUINT_LAMBDA1, s["entries"], (DOMAIN ops_890)))
    ELSE s["entries"]
  IN
  LET (*
    @type: (() => { after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), required_after: Set(Str), valid: Bool });
  *)
  rec ==
    [ops |-> DOMAIN ops_890,
      valid |-> valid,
      parent_required |-> s["required"],
      required_after |-> s["required"],
      before |-> s["entries"],
      after |-> newEntries]
  IN
  Cardinality((DOMAIN ops_890)) > 0
    /\ (\A k_789 \in DOMAIN ops_890: ~(k_789 \in DOMAIN (s["updates"])))
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [ s EXCEPT !["entries"] = newEntries ] EXCEPT
                    !["updates"] =
                      (LET (*
                        @type: (((Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }), Int) => (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }));
                      *)
                      __QUINT_LAMBDA2(acc_809, k_809) ==
                        LET (*
                          @type: (() => (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }));
                        *)
                        __quint_var15 == acc_809
                        IN
                        LET (*
                          @type: (() => Set(Int));
                        *)
                        __quint_var16 == DOMAIN __quint_var15
                        IN
                        [
                          __quint_var17 \in {k_809} \union __quint_var16 |->
                            IF __quint_var17 = k_809
                            THEN ops_890[k_809]
                            ELSE (__quint_var15)[__quint_var17]
                        ]
                      IN
                      ApaFoldSet(__QUINT_LAMBDA2, s["updates"], (DOMAIN ops_890)))
                ] EXCEPT
                  !["outcomes"] =
                    (LET (*
                      @type: (((Int -> Str), Int) => (Int -> Str));
                    *)
                    __QUINT_LAMBDA3(acc_829, k_829) ==
                      LET (*
                        @type: (() => (Int -> Str));
                      *)
                      __quint_var18 == acc_829
                      IN
                      LET (*
                        @type: (() => Set(Int));
                      *)
                      __quint_var19 == DOMAIN __quint_var18
                      IN
                      [
                        __quint_var20 \in {k_829} \union __quint_var19 |->
                          IF __quint_var20 = k_829
                          THEN IF duplicate
                          THEN "invalid_duplicate_operation"
                          ELSE (opOutcomes)[k_829]
                          ELSE (__quint_var18)[__quint_var20]
                      ]
                    IN
                    ApaFoldSet(__QUINT_LAMBDA3, s["outcomes"], (DOMAIN ops_890)))
              ] EXCEPT
                !["applied_updates"] =
                  IF valid
                  THEN s["applied_updates"] \union DOMAIN ops_890
                  ELSE s["applied_updates"]
            ] EXCEPT
              !["commit_log"] = Append(s["commit_log"], (rec))
          ] EXCEPT
            !["last_outcome"] =
              IF duplicate
              THEN "invalid_duplicate_operation"
              ELSE IF ~valid THEN "invalid_commit" ELSE "commit_applied"
        ] EXCEPT
          !["nextId"] =
            (LET (*
              @type: ((Int, Int) => Int);
            *)
            __QUINT_LAMBDA4(acc_878, k_878) ==
              IF k_878 >= acc_878 THEN k_878 + 1 ELSE acc_878
            IN
            ApaFoldSet(__QUINT_LAMBDA4, s["nextId"], (DOMAIN ops_890)))
      ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: ((Str) => Bool);
*)
attemptActivate(id_505) ==
  LET (*@type: (() => Str); *) outcome == activationOutcome(s, id_505) IN
  LET (*
    @type: (() => { blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) });
  *)
  rec ==
    [component |-> id_505,
      outcome |-> outcome,
      leaves |-> s["leaves"],
      blank |-> s["blank_leaves"],
      support |-> s["support"],
      parent_required |-> s["required"]]
  IN
  s'
      := [
        [
          [
            [
              [ s EXCEPT !["last_outcome"] = outcome ] EXCEPT
                !["required"] =
                  IF outcome = "activated"
                  THEN s["required"] \union {id_505}
                  ELSE s["required"]
            ] EXCEPT
              !["ever_required"] =
                IF outcome = "activated"
                THEN s["ever_required"] \union {id_505}
                ELSE s["ever_required"]
          ] EXCEPT
            !["entries"] =
              IF outcome = "activated"
              THEN LET (*
                @type: (() => (Str -> Int));
              *)
              __quint_var12 == s["entries"]
              IN
              LET (*
                @type: (() => Set(Str));
              *)
              __quint_var13 == DOMAIN __quint_var12
              IN
              [
                __quint_var14 \in {id_505} \union __quint_var13 |->
                  IF __quint_var14 = id_505
                  THEN 0
                  ELSE (__quint_var12)[__quint_var14]
              ]
              ELSE s["entries"]
        ] EXCEPT
          !["activation_log"] = Append(s["activation_log"], (rec))
      ]

(*
  @type: (() => Bool);
*)
twoOpCommit ==
  \E comp1 \in AllComponents:
    \E comp2 \in AllComponents:
      \E valid1 \in { TRUE, FALSE }:
        \E value \in { 1, 2 }:
          s["nextId"] < 200
            /\ submitCommit((SetAsFun({ <<
                s["nextId"], [id |-> s["nextId"],
                  component |-> comp1,
                  op |-> "update",
                  value |-> value,
                  owner_valid |-> valid1]
              >>,
              <<
                (s["nextId"] + 1), [id |-> s["nextId"] + 1,
                  component |-> comp2,
                  op |-> "update",
                  value |-> value + 1,
                  owner_valid |-> TRUE]
              >> })))

(*
  @type: (() => Bool);
*)
randomUpdate ==
  \E comp \in AllComponents:
    \E opDraw \in 0 .. 3:
      \E value \in { 0, 1, 2 }:
        \E validDraw \in 0 .. 3:
          s["nextId"] < 200
            /\ submitCommit((SetAsFun({<<
              s["nextId"], [id |-> s["nextId"],
                component |-> comp,
                op |-> IF opDraw = 0 THEN "remove" ELSE "update",
                value |-> value,
                owner_valid |-> validDraw > 0]
            >>})))

(*
  @type: (() => Bool);
*)
step ==
  \E act \in AllComponents:
    randomUpdate
      \/ twoOpCommit
      \/ attemptActivate(act)
      \/ randomLeafChange

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
