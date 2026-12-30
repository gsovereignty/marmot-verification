------------------------------ MODULE components ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Str));
*)
Registered == { "c1", "c2", "c3" }

(*
  @type: (() => Str);
*)
Unknown == "c99"

VARIABLE
  (*
    @type: { applied_updates: Set(Int), blank_leaves: Set(Str), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), rejected_duplicates: Int, rejected_unknown: Int, required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, key: Str, value: Int }) };
  *)
  s

(*
  @type: (({ applied_updates: Set(Int), blank_leaves: Set(Str), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), rejected_duplicates: Int, rejected_unknown: Int, required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, key: Str, value: Int }) }) => Set(Str));
*)
nonBlankLeaves(st_53) == st_53["leaves"]

(*
  @type: (({ applied_updates: Set(Int), blank_leaves: Set(Str), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), rejected_duplicates: Int, rejected_unknown: Int, required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, key: Str, value: Int }) }, { component: Str, id: Int, key: Str, value: Int }) => Str);
*)
updateOutcome(st_144, u_144) ==
  IF ~(u_144["component"] \in Registered)
  THEN IF u_144["component"] \in st_144["required"]
  THEN "unsupported_requirement"
  ELSE "opaque_updated"
  ELSE IF ~(u_144["component"] \in st_144["required"])
  THEN "rejected_inactive"
  ELSE "updated"

(*
  @type: (() => Bool);
*)
init ==
  s
      = [leaves |-> { "a0", "a1" },
        blank_leaves |-> {"b0"},
        support |->
          SetAsFun({ <<"a0", { "c1", "c2" }>>, <<"a1", { "c1", "c2", "c3" }>> }),
        required |-> {"c1"},
        ever_required |-> {"c1"},
        entries |-> SetAsFun({<<"c1", 1>>}),
        updates |-> SetAsFun({}),
        applied_updates |-> {},
        outcomes |-> SetAsFun({}),
        rejected_unknown |-> 0,
        rejected_duplicates |-> 0,
        last_outcome |-> "initialized",
        nextId |-> 1]

(*
  @type: ((Str, Set(Str)) => Bool);
*)
setSupport(leaf_404, comps_404) ==
  leaf_404 \in s["leaves"]
    /\ s["required"] \subseteq comps_404
    /\ s'
      := [
        s EXCEPT
          !["support"] =
            LET (*
              @type: (() => (Str -> Set(Str)));
            *)
            __quint_var0 == s["support"]
            IN
            LET (*
              @type: (() => Set(Str));
            *)
            __quint_var1 == DOMAIN __quint_var0
            IN
            [
              __quint_var2 \in {leaf_404} \union __quint_var1 |->
                IF __quint_var2 = leaf_404
                THEN comps_404
                ELSE (__quint_var0)[__quint_var2]
            ]
      ]

(*
  @type: (({ applied_updates: Set(Int), blank_leaves: Set(Str), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), rejected_duplicates: Int, rejected_unknown: Int, required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, key: Str, value: Int }) }, Str) => Bool);
*)
isEligible(st_83, id_83) ==
  id_83 \in Registered
    /\ (\A l_80 \in nonBlankLeaves(st_83):
      l_80 \in DOMAIN (st_83["support"]) /\ id_83 \in st_83["support"][l_80])

(*
  @type: (({ applied_updates: Set(Int), blank_leaves: Set(Str), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), rejected_duplicates: Int, rejected_unknown: Int, required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, key: Str, value: Int }) }, Str) => Str);
*)
activationOutcome(st_109, id_109) ==
  IF ~(id_109 \in Registered)
  THEN "unsupported_requirement"
  ELSE IF id_109 \in st_109["required"]
  THEN "duplicate_ignored"
  ELSE IF isEligible(st_109, id_109)
  THEN "activated"
  ELSE "rejected_unsupported"

(*
  @type: (({ applied_updates: Set(Int), blank_leaves: Set(Str), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), rejected_duplicates: Int, rejected_unknown: Int, required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, key: Str, value: Int }) }, { component: Str, id: Int, key: Str, value: Int }) => { applied_updates: Set(Int), blank_leaves: Set(Str), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), rejected_duplicates: Int, rejected_unknown: Int, required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, key: Str, value: Int }) });
*)
applyOne(st_238, u_238) ==
  LET (*@type: (() => Str); *) outcome == updateOutcome(st_238, u_238) IN
  [
    [
      [
        [
          [
            [
              st_238 EXCEPT
                !["updates"] =
                  LET (*
                    @type: (() => (Int -> { component: Str, id: Int, key: Str, value: Int }));
                  *)
                  __quint_var3 == st_238["updates"]
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var4 == DOMAIN __quint_var3
                  IN
                  [
                    __quint_var5 \in {u_238["id"]} \union __quint_var4 |->
                      IF __quint_var5 = u_238["id"]
                      THEN u_238
                      ELSE (__quint_var3)[__quint_var5]
                  ]
            ] EXCEPT
              !["applied_updates"] =
                IF outcome = "updated" \/ outcome = "opaque_updated"
                THEN st_238["applied_updates"] \union {u_238["id"]}
                ELSE st_238["applied_updates"]
          ] EXCEPT
            !["entries"] =
              IF outcome = "updated" \/ outcome = "opaque_updated"
              THEN LET (*
                @type: (() => (Str -> Int));
              *)
              __quint_var6 == st_238["entries"]
              IN
              LET (*
                @type: (() => Set(Str));
              *)
              __quint_var7 == DOMAIN __quint_var6
              IN
              [
                __quint_var8 \in {u_238["component"]} \union __quint_var7 |->
                  IF __quint_var8 = u_238["component"]
                  THEN u_238["value"]
                  ELSE (__quint_var6)[__quint_var8]
              ]
              ELSE st_238["entries"]
        ] EXCEPT
          !["outcomes"] =
            LET (*
              @type: (() => (Int -> Str));
            *)
            __quint_var9 == st_238["outcomes"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var10 == DOMAIN __quint_var9
            IN
            [
              __quint_var11 \in {u_238["id"]} \union __quint_var10 |->
                IF __quint_var11 = u_238["id"]
                THEN outcome
                ELSE (__quint_var9)[__quint_var11]
            ]
      ] EXCEPT
        !["rejected_unknown"] =
          IF outcome = "unsupported_requirement"
          THEN st_238["rejected_unknown"] + 1
          ELSE st_238["rejected_unknown"]
    ] EXCEPT
      !["last_outcome"] = outcome
  ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: ((Str) => Bool);
*)
attemptActivate(id_374) ==
  LET (*@type: (() => Str); *) outcome == activationOutcome(s, id_374) IN
  (IF id_374 \in s["required"] THEN outcome = "duplicate_ignored" ELSE TRUE)
    /\ s'
      := [
        [
          [
            [
              [ s EXCEPT !["last_outcome"] = outcome ] EXCEPT
                !["required"] =
                  IF outcome = "activated"
                  THEN s["required"] \union {id_374}
                  ELSE s["required"]
            ] EXCEPT
              !["ever_required"] =
                IF outcome = "activated"
                THEN s["ever_required"] \union {id_374}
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
                __quint_var14 \in {id_374} \union __quint_var13 |->
                  IF __quint_var14 = id_374
                  THEN 0
                  ELSE (__quint_var12)[__quint_var14]
              ]
              ELSE s["entries"]
        ] EXCEPT
          !["rejected_unknown"] =
            IF outcome = "unsupported_requirement"
            THEN s["rejected_unknown"] + 1
            ELSE s["rejected_unknown"]
      ]

(*
  @type: (((Int -> { component: Str, id: Int, key: Str, value: Int })) => Bool);
*)
submitCommit(ops_508) ==
  LET (*
    @type: (() => Set(Str));
  *)
  components == { (ops_508[k_419]["component"]): k_419 \in DOMAIN ops_508 }
  IN
  LET (*
    @type: (() => Bool);
  *)
  duplicate == Cardinality((components)) < Cardinality((DOMAIN ops_508))
  IN
  LET (*
    @type: (() => { applied_updates: Set(Int), blank_leaves: Set(Str), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), rejected_duplicates: Int, rejected_unknown: Int, required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, key: Str, value: Int }) });
  *)
  applied ==
    IF duplicate
    THEN s
    ELSE (LET (*
      @type: (({ applied_updates: Set(Int), blank_leaves: Set(Str), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), rejected_duplicates: Int, rejected_unknown: Int, required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, key: Str, value: Int }) }, Int) => { applied_updates: Set(Int), blank_leaves: Set(Str), entries: (Str -> Int), ever_required: Set(Str), last_outcome: Str, leaves: Set(Str), nextId: Int, outcomes: (Int -> Str), rejected_duplicates: Int, rejected_unknown: Int, required: Set(Str), support: (Str -> Set(Str)), updates: (Int -> { component: Str, id: Int, key: Str, value: Int }) });
    *)
    __QUINT_LAMBDA0(acc_441, k_441) == applyOne(acc_441, ops_508[k_441])
    IN
    ApaFoldSet(__QUINT_LAMBDA0, s, (DOMAIN ops_508)))
  IN
  Cardinality((DOMAIN ops_508)) > 0
    /\ (\A k_460 \in DOMAIN ops_508: ~(k_460 \in DOMAIN (s["updates"])))
    /\ s'
      := [
        [
          [
            (applied) EXCEPT
              !["rejected_duplicates"] =
                IF duplicate
                THEN s["rejected_duplicates"] + 1
                ELSE s["rejected_duplicates"]
          ] EXCEPT
            !["last_outcome"] =
              IF duplicate
              THEN "invalid_duplicate_operation"
              ELSE (applied)["last_outcome"]
        ] EXCEPT
          !["nextId"] =
            (LET (*
              @type: ((Int, Int) => Int);
            *)
            __QUINT_LAMBDA1(acc_499, k_499) ==
              IF k_499 >= acc_499 THEN k_499 + 1 ELSE acc_499
            IN
            ApaFoldSet(__QUINT_LAMBDA1, s["nextId"], (DOMAIN ops_508)))
      ]

(*
  @type: (() => Bool);
*)
randomUpdate ==
  \E comp \in { "c1", "c2", "c99" }:
    \E key \in { "k1", "k2" }:
      \E value \in { 0, 1, 2 }:
        s["nextId"] < 200
          /\ submitCommit((SetAsFun({<<
            s["nextId"], [id |-> s["nextId"],
              component |-> comp,
              key |-> key,
              value |-> value]
          >>})))

(*
  @type: (() => Bool);
*)
duplicateCommit ==
  \E comp \in { "c1", "c2", "c99" }:
    s["nextId"] < 200
      /\ submitCommit((SetAsFun({ <<
          s["nextId"], [id |-> s["nextId"],
            component |-> comp,
            key |-> "k1",
            value |-> 1]
        >>,
        <<
          (s["nextId"] + 1), [id |-> s["nextId"] + 1,
            component |-> comp,
            key |-> "k2",
            value |-> 2]
        >> })))

(*
  @type: (() => Bool);
*)
step ==
  randomUpdate
    \/ duplicateCommit
    \/ attemptActivate("c2")
    \/ attemptActivate("c3")
    \/ attemptActivate("c99")

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
