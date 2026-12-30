-------------------------------- MODULE agents --------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (({ exact_compare: Bool, id: Int, length: Int, lowercase_hex: Bool, validated: Bool }) => Bool);
*)
keyValidRule(k_140) == k_140["length"] = 64 /\ k_140["lowercase_hex"]

(*
  @type: (({ id: Int, options: Set(Str), options_present: Bool, presented: Set(Str) }) => Set(Str));
*)
settingOptionsRule(st_154) ==
  IF st_154["options_present"] THEN st_154["options"] ELSE {}

(*
  @type: ((Seq({ has_extra: Bool, name: Str, value: Str }), Str) => Int);
*)
tagCount(tags_67, name_67) ==
  (LET (*
    @type: ((Int, { has_extra: Bool, name: Str, value: Str }) => Int);
  *)
  __QUINT_LAMBDA0(acc_65, t_65) ==
    IF t_65["name"] = name_67 THEN acc_65 + 1 ELSE acc_65
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA0, 0, tags_67))

VARIABLE
  (*
    @type: { keys: (Int -> { exact_compare: Bool, id: Int, length: Int, lowercase_hex: Bool, validated: Bool }), kind9s: (Int -> { declared_commentary: Bool, id: Int, tags: Seq({ has_extra: Bool, name: Str, value: Str }) }), nextId: Int, outcomes: (Int -> Str), settings: (Int -> { id: Int, options: Set(Str), options_present: Bool, presented: Set(Str) }) };
  *)
  s

(*
  @type: ((Seq({ has_extra: Bool, name: Str, value: Str }), Str) => Str);
*)
singleValue(tags_98, name_98) ==
  IF tagCount(tags_98, name_98) = 1
  THEN (LET (*
    @type: ((Str, { has_extra: Bool, name: Str, value: Str }) => Str);
  *)
  __QUINT_LAMBDA1(acc_94, t_94) ==
    IF t_94["name"] = name_98 THEN t_94["value"] ELSE acc_94
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA1, "", tags_98))
  ELSE ""

(*
  @type: (() => Bool);
*)
init ==
  s
      = [kind9s |-> SetAsFun({}),
        keys |-> SetAsFun({}),
        settings |-> SetAsFun({}),
        outcomes |-> SetAsFun({}),
        nextId |-> 1]

(*
  @type: (({ declared_commentary: Bool, id: Int, tags: Seq({ has_extra: Bool, name: Str, value: Str }) }) => Bool);
*)
addKind9(m_215) ==
  ~(m_215["id"] \in DOMAIN (s["kind9s"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["kind9s"] =
              LET (*
                @type: (() => (Int -> { declared_commentary: Bool, id: Int, tags: Seq({ has_extra: Bool, name: Str, value: Str }) }));
              *)
              __quint_var0 == s["kind9s"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var1 == DOMAIN __quint_var0
              IN
              [
                __quint_var2 \in {m_215["id"]} \union __quint_var1 |->
                  IF __quint_var2 = m_215["id"]
                  THEN m_215
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF m_215["id"] >= s["nextId"] THEN m_215["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ exact_compare: Bool, id: Int, length: Int, lowercase_hex: Bool, validated: Bool }) => Bool);
*)
addKey(k_295) ==
  ~(k_295["id"] \in DOMAIN (s["keys"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["keys"] =
              LET (*
                @type: (() => (Int -> { exact_compare: Bool, id: Int, length: Int, lowercase_hex: Bool, validated: Bool }));
              *)
              __quint_var3 == s["keys"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var4 == DOMAIN __quint_var3
              IN
              [
                __quint_var5 \in {k_295["id"]} \union __quint_var4 |->
                  IF __quint_var5 = k_295["id"]
                  THEN k_295
                  ELSE (__quint_var3)[__quint_var5]
              ]
        ] EXCEPT
          !["nextId"] =
            IF k_295["id"] >= s["nextId"] THEN k_295["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ id: Int, options: Set(Str), options_present: Bool, presented: Set(Str) }) => Bool);
*)
addSetting(st_396) ==
  ~(st_396["id"] \in DOMAIN (s["settings"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["settings"] =
              LET (*
                @type: (() => (Int -> { id: Int, options: Set(Str), options_present: Bool, presented: Set(Str) }));
              *)
              __quint_var6 == s["settings"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var7 == DOMAIN __quint_var6
              IN
              [
                __quint_var8 \in {st_396["id"]} \union __quint_var7 |->
                  IF __quint_var8 = st_396["id"]
                  THEN [
                    st_396 EXCEPT
                      !["presented"] = settingOptionsRule(st_396)
                  ]
                  ELSE (__quint_var6)[__quint_var8]
              ]
        ] EXCEPT
          !["nextId"] =
            IF st_396["id"] >= s["nextId"]
            THEN st_396["id"] + 1
            ELSE s["nextId"]
      ]

(*
  @type: ((Int) => Bool);
*)
validateKey(id_346) ==
  LET (*
    @type: (() => { exact_compare: Bool, id: Int, length: Int, lowercase_hex: Bool, validated: Bool });
  *)
  k == s["keys"][id_346]
  IN
  id_346 \in DOMAIN (s["keys"])
    /\ s'
      := [
        [
          s EXCEPT
            !["keys"] =
              LET (*
                @type: (() => (Int -> { exact_compare: Bool, id: Int, length: Int, lowercase_hex: Bool, validated: Bool }));
              *)
              __quint_var12 == s["keys"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var13 == DOMAIN __quint_var12
              IN
              [
                __quint_var14 \in {id_346} \union __quint_var13 |->
                  IF __quint_var14 = id_346
                  THEN [ (k) EXCEPT !["validated"] = TRUE ]
                  ELSE (__quint_var12)[__quint_var14]
              ]
        ] EXCEPT
          !["outcomes"] =
            LET (*
              @type: (() => (Int -> Str));
            *)
            __quint_var15 == s["outcomes"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var16 == DOMAIN __quint_var15
            IN
            [
              __quint_var17 \in {(1000 + id_346)} \union __quint_var16 |->
                IF __quint_var17 = 1000 + id_346
                THEN IF keyValidRule((k)) /\ (k)["exact_compare"]
                THEN "valid_key"
                ELSE "invalid_key"
                ELSE (__quint_var15)[__quint_var17]
            ]
      ]

(*
  @type: ((Int) => Bool);
*)
presentSetting(id_445) ==
  LET (*
    @type: (() => { id: Int, options: Set(Str), options_present: Bool, presented: Set(Str) });
  *)
  st == s["settings"][id_445]
  IN
  id_445 \in DOMAIN (s["settings"])
    /\ s'
      := [
        [
          s EXCEPT
            !["settings"] =
              LET (*
                @type: (() => (Int -> { id: Int, options: Set(Str), options_present: Bool, presented: Set(Str) }));
              *)
              __quint_var18 == s["settings"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var19 == DOMAIN __quint_var18
              IN
              [
                __quint_var20 \in {id_445} \union __quint_var19 |->
                  IF __quint_var20 = id_445
                  THEN [ (st) EXCEPT !["presented"] = settingOptionsRule((st)) ]
                  ELSE (__quint_var18)[__quint_var20]
              ]
        ] EXCEPT
          !["outcomes"] =
            LET (*
              @type: (() => (Int -> Str));
            *)
            __quint_var21 == s["outcomes"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var22 == DOMAIN __quint_var21
            IN
            [
              __quint_var23 \in {(2000 + id_445)} \union __quint_var22 |->
                IF __quint_var23 = 2000 + id_445
                THEN IF (st)["options_present"]
                THEN "options_presented"
                ELSE "options_absent"
                ELSE (__quint_var21)[__quint_var23]
            ]
      ]

(*
  @type: (({ declared_commentary: Bool, id: Int, tags: Seq({ has_extra: Bool, name: Str, value: Str }) }) => Bool);
*)
isCommentaryRule(m_126) ==
  (tagCount(m_126["tags"], "turn") <= 1 /\ tagCount(m_126["tags"], "phase") = 1)
    /\ singleValue(m_126["tags"], "phase") = "commentary"

(*
  @type: (() => Bool);
*)
addRandomKind9 ==
  \E phaseCount \in { 0, 1, 2, 3 }:
    \E phaseVal \in { "commentary", "final", "" }:
      \E phaseExtra \in { TRUE, FALSE }:
        \E turnCount \in { 0, 1, 2 }:
          LET (*
            @type: (() => { has_extra: Bool, name: Str, value: Str });
          *)
          turnTag == [name |-> "turn", value |-> "1", has_extra |-> FALSE]
          IN
          LET (*
            @type: (() => { has_extra: Bool, name: Str, value: Str });
          *)
          phaseTag ==
            [name |-> "phase", value |-> phaseVal, has_extra |-> phaseExtra]
          IN
          LET (*
            @type: (() => { has_extra: Bool, name: Str, value: Str });
          *)
          finalTag == [name |-> "phase", value |-> "final", has_extra |-> TRUE]
          IN
          LET (*
            @type: (() => Seq({ has_extra: Bool, name: Str, value: Str }));
          *)
          tags ==
            IF phaseCount = 0
            THEN IF turnCount = 0
            THEN <<>>
            ELSE IF turnCount = 1
            THEN <<(turnTag)>>
            ELSE <<(turnTag), (turnTag)>>
            ELSE IF phaseCount = 1
            THEN IF turnCount = 0
            THEN <<(phaseTag)>>
            ELSE IF turnCount = 1
            THEN <<(phaseTag), (turnTag)>>
            ELSE <<(phaseTag), (turnTag), (turnTag)>>
            ELSE IF phaseCount = 2
            THEN <<(phaseTag), (phaseTag)>>
            ELSE <<(phaseTag), (finalTag)>>
          IN
          s["nextId"] < 500
            /\ addKind9([id |-> s["nextId"],
              tags |-> tags,
              declared_commentary |-> FALSE])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: ((Int) => Bool);
*)
classifyKind9(id_249) ==
  LET (*
    @type: (() => { declared_commentary: Bool, id: Int, tags: Seq({ has_extra: Bool, name: Str, value: Str }) });
  *)
  m == s["kind9s"][id_249]
  IN
  id_249 \in DOMAIN (s["kind9s"])
    /\ s'
      := [
        s EXCEPT
          !["outcomes"] =
            LET (*
              @type: (() => (Int -> Str));
            *)
            __quint_var9 == s["outcomes"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var10 == DOMAIN __quint_var9
            IN
            [
              __quint_var11 \in {id_249} \union __quint_var10 |->
                IF __quint_var11 = id_249
                THEN IF isCommentaryRule((m)) THEN "commentary" ELSE "ordinary"
                ELSE (__quint_var9)[__quint_var11]
            ]
      ]

(*
  @type: (() => Bool);
*)
step == addRandomKind9 \/ classifyKind9((s["nextId"] - 1))

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
