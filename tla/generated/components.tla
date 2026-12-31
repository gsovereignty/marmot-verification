------------------------------ MODULE components ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Str));
*)
Registered == { "c1", "c2", "c3" }

(*
  @type: (() => Set(Str));
*)
AlwaysOwned == { "c1", "c2" }

(*
  @type: (() => Str);
*)
Unknown == "c99"

(*
  @type: (() => Set(Str));
*)
AllComponents == { "c1", "c2", "c3", "c99" }

(*
  @type: ((Str) => Bool);
*)
outcomeApplies(outcome_249) ==
  ((outcome_249 = "updated" \/ outcome_249 = "opaque_updated")
      \/ outcome_249 = "removed")
    \/ outcome_249 = "opaque_removed"

(*
  @type: (((Str -> Int), { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) => (Str -> Int));
*)
applyEntry(entries_292, u_292) ==
  IF u_292["op"] = "remove"
  THEN (LET (*
    @type: (((Str -> Int), Str) => (Str -> Int));
  *)
  __QUINT_LAMBDA0(acc_281, k_281) ==
    LET (*@type: (() => (Str -> Int)); *) __quint_var0 == acc_281 IN
    LET (*@type: (() => Set(Str)); *) __quint_var1 == DOMAIN __quint_var0 IN
    [
      __quint_var2 \in {k_281} \union __quint_var1 |->
        IF __quint_var2 = k_281
        THEN entries_292[k_281]
        ELSE (__quint_var0)[__quint_var2]
    ]
  IN
  ApaFoldSet(__QUINT_LAMBDA0, (SetAsFun({})), (DOMAIN entries_292
    \ {u_292["component"]})))
  ELSE LET (*@type: (() => (Str -> Int)); *) __quint_var3 == entries_292 IN
  LET (*@type: (() => Set(Str)); *) __quint_var4 == DOMAIN __quint_var3 IN
  [
    __quint_var5 \in {u_292["component"]} \union __quint_var4 |->
      IF __quint_var5 = u_292["component"]
      THEN u_292["value"]
      ELSE (__quint_var3)[__quint_var5]
  ]

VARIABLE
  (*
    @type: { activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) };
  *)
  s

(*
  @type: (({ activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) }) => Set(Str));
*)
nonBlankLeaves(st_88) == st_88["leaves"]

(*
  @type: (({ activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) }, Str) => Bool);
*)
ownerRuleApplies(st_160, comp_160) ==
  comp_160 \in AlwaysOwned \/ comp_160 \in st_160["required"]

(*
  @type: (({ activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) }, Str) => Bool);
*)
isEligible(st_118, id_118) ==
  id_118 \in Registered
    /\ (\A l_115 \in nonBlankLeaves(st_118):
      l_115 \in DOMAIN (st_118["support"])
        /\ id_118 \in st_118["support"][l_115])

(*
  @type: (() => Bool);
*)
init ==
  s
      = [leaves |-> { "a0", "a1" },
        blank_leaves |-> {"b0"},
        support |->
          SetAsFun({ <<"a0", { "c1", "c2" }>>,
            <<"a1", { "c1", "c2", "c3" }>>,
            <<"b0", {}>> }),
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

(*
  @type: ((Str) => Bool);
*)
removeLeaf(leaf_615) ==
  leaf_615 \in s["leaves"]
    /\ Cardinality(s["leaves"]) > 1
    /\ s'
      := [
        [
          [ s EXCEPT !["leaves"] = s["leaves"] \ {leaf_615} ] EXCEPT
            !["blank_leaves"] = s["blank_leaves"] \union {leaf_615}
        ] EXCEPT
          !["last_outcome"] = "leaf_removed"
      ]

(*
  @type: ((Str, Set(Str)) => Bool);
*)
setSupport(leaf_495, comps_495) ==
  LET (*@type: (() => Bool); *) ok == s["required"] \subseteq comps_495 IN
  leaf_495 \in s["leaves"]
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
                  __quint_var8 \in {leaf_495} \union __quint_var7 |->
                    IF __quint_var8 = leaf_495
                    THEN comps_495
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
addLeaf(slot_576, comps_576) ==
  LET (*@type: (() => Bool); *) ok == s["required"] \subseteq comps_576 IN
  slot_576 \in s["blank_leaves"]
    /\ s'
      := [
        [
          [
            [
              [
                s EXCEPT
                  !["leaves"] =
                    IF ok THEN s["leaves"] \union {slot_576} ELSE s["leaves"]
              ] EXCEPT
                !["blank_leaves"] =
                  IF ok
                  THEN s["blank_leaves"] \ {slot_576}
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
                  __quint_var11 \in {slot_576} \union __quint_var10 |->
                    IF __quint_var11 = slot_576
                    THEN comps_576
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
  @type: (({ activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) }, { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) => Str);
*)
updateOutcome(st_229, u_229) ==
  IF ownerRuleApplies(st_229, u_229["component"])
  THEN IF u_229["op"] = "remove" /\ u_229["component"] \in st_229["required"]
  THEN "rejected_required_removal"
  ELSE IF u_229["op"] = "remove"
  THEN IF u_229["component"] \in DOMAIN (st_229["entries"])
  THEN "removed"
  ELSE "rejected_absent_remove"
  ELSE IF u_229["owner_valid"] THEN "updated" ELSE "rejected_invalid"
  ELSE IF u_229["op"] = "remove"
  THEN IF u_229["component"] \in DOMAIN (st_229["entries"])
  THEN "opaque_removed"
  ELSE "rejected_absent_remove"
  ELSE "opaque_updated"

(*
  @type: (({ activation_log: Seq({ blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) }), applied_updates: Set(Int), blank_leaves: Set(Str), commit_log: Seq({ after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), valid: Bool }), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaf_rejections: Int, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }) }, Str) => Str);
*)
activationOutcome(st_144, id_144) ==
  IF ~(id_144 \in Registered)
  THEN "unsupported_requirement"
  ELSE IF id_144 \in st_144["required"]
  THEN "duplicate_ignored"
  ELSE IF isEligible(st_144, id_144)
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
  @type: (() => Bool);
*)
q_init == init

(*
  @type: ((Str) => Bool);
*)
attemptActivate(id_440) ==
  LET (*@type: (() => Str); *) outcome == activationOutcome(s, id_440) IN
  LET (*
    @type: (() => { blank: Set(Str), component: Str, leaves: Set(Str), outcome: Str, parent_required: Set(Str), support: (Str -> Set(Str)) });
  *)
  rec ==
    [component |-> id_440,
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
                  THEN s["required"] \union {id_440}
                  ELSE s["required"]
            ] EXCEPT
              !["ever_required"] =
                IF outcome = "activated"
                THEN s["ever_required"] \union {id_440}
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
                __quint_var14 \in {id_440} \union __quint_var13 |->
                  IF __quint_var14 = id_440
                  THEN 0
                  ELSE (__quint_var12)[__quint_var14]
              ]
              ELSE s["entries"]
        ] EXCEPT
          !["activation_log"] = Append(s["activation_log"], (rec))
      ]

(*
  @type: (((Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int })) => Bool);
*)
submitCommit(ops_821) ==
  LET (*
    @type: (() => Set(Str));
  *)
  components == { (ops_821[k_630]["component"]): k_630 \in DOMAIN ops_821 }
  IN
  LET (*
    @type: (() => Bool);
  *)
  duplicate == Cardinality((components)) < Cardinality((DOMAIN ops_821))
  IN
  LET (*
    @type: (() => (Int -> Str));
  *)
  opOutcomes ==
    [ k_651 \in DOMAIN ops_821 |-> updateOutcome(s, ops_821[k_651]) ]
  IN
  LET (*
    @type: (() => Bool);
  *)
  valid ==
    ~duplicate
      /\ (\A k_663 \in DOMAIN ops_821: outcomeApplies((opOutcomes)[k_663]))
  IN
  LET (*
    @type: (() => (Str -> Int));
  *)
  newEntries ==
    IF valid
    THEN (LET (*
      @type: (((Str -> Int), Int) => (Str -> Int));
    *)
    __QUINT_LAMBDA1(acc_680, k_680) == applyEntry(acc_680, ops_821[k_680])
    IN
    ApaFoldSet(__QUINT_LAMBDA1, s["entries"], (DOMAIN ops_821)))
    ELSE s["entries"]
  IN
  LET (*
    @type: (() => { after: (Str -> Int), before: (Str -> Int), ops: Set(Int), parent_required: Set(Str), valid: Bool });
  *)
  rec ==
    [ops |-> DOMAIN ops_821,
      valid |-> valid,
      parent_required |-> s["required"],
      before |-> s["entries"],
      after |-> newEntries]
  IN
  Cardinality((DOMAIN ops_821)) > 0
    /\ (\A k_720 \in DOMAIN ops_821: ~(k_720 \in DOMAIN (s["updates"])))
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
                      __QUINT_LAMBDA2(acc_740, k_740) ==
                        LET (*
                          @type: (() => (Int -> { component: Str, id: Int, op: Str, owner_valid: Bool, value: Int }));
                        *)
                        __quint_var15 == acc_740
                        IN
                        LET (*
                          @type: (() => Set(Int));
                        *)
                        __quint_var16 == DOMAIN __quint_var15
                        IN
                        [
                          __quint_var17 \in {k_740} \union __quint_var16 |->
                            IF __quint_var17 = k_740
                            THEN ops_821[k_740]
                            ELSE (__quint_var15)[__quint_var17]
                        ]
                      IN
                      ApaFoldSet(__QUINT_LAMBDA2, s["updates"], (DOMAIN ops_821)))
                ] EXCEPT
                  !["outcomes"] =
                    (LET (*
                      @type: (((Int -> Str), Int) => (Int -> Str));
                    *)
                    __QUINT_LAMBDA3(acc_760, k_760) ==
                      LET (*
                        @type: (() => (Int -> Str));
                      *)
                      __quint_var18 == acc_760
                      IN
                      LET (*
                        @type: (() => Set(Int));
                      *)
                      __quint_var19 == DOMAIN __quint_var18
                      IN
                      [
                        __quint_var20 \in {k_760} \union __quint_var19 |->
                          IF __quint_var20 = k_760
                          THEN IF duplicate
                          THEN "invalid_duplicate_operation"
                          ELSE (opOutcomes)[k_760]
                          ELSE (__quint_var18)[__quint_var20]
                      ]
                    IN
                    ApaFoldSet(__QUINT_LAMBDA3, s["outcomes"], (DOMAIN ops_821)))
              ] EXCEPT
                !["applied_updates"] =
                  IF valid
                  THEN s["applied_updates"] \union DOMAIN ops_821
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
            __QUINT_LAMBDA4(acc_809, k_809) ==
              IF k_809 >= acc_809 THEN k_809 + 1 ELSE acc_809
            IN
            ApaFoldSet(__QUINT_LAMBDA4, s["nextId"], (DOMAIN ops_821)))
      ]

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
