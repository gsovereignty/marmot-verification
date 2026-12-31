-------------------------------- MODULE agents --------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (({ charset: Str, id: Int, length: Int, text: Str }) => Bool);
*)
keyValidRule(k_158) == k_158["length"] = 64 /\ k_158["charset"] = "lower_hex"

(*
  @type: (({ id: Int, options: Set(Str), options_present: Bool }) => Set(Str));
*)
settingOptionsRule(st_192) ==
  IF st_192["options_present"] THEN st_192["options"] ELSE {}

(*
  @type: ((Seq({ has_extra: Bool, name: Str, value: Str }), Str) => Int);
*)
tagCount(tags_81, name_81) ==
  (LET (*
    @type: ((Int, { has_extra: Bool, name: Str, value: Str }) => Int);
  *)
  __QUINT_LAMBDA0(acc_79, t_79) ==
    IF t_79["name"] = name_81 THEN acc_79 + 1 ELSE acc_79
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA0, 0, tags_81))

VARIABLE
  (*
    @type: { holder_matches: (<<Int, Int>> -> Bool), key_outcomes: (Int -> Str), keys: (Int -> { charset: Str, id: Int, length: Int, text: Str }), kind9s: (Int -> { id: Int, tags: Seq({ has_extra: Bool, name: Str, value: Str }) }), nextId: Int, outcomes: (Int -> Str), presented: (Int -> Set(Str)), setting_outcomes: (Int -> Str), settings: (Int -> { id: Int, options: Set(Str), options_present: Bool }), turns: (Int -> Str) };
  *)
  s

(*
  @type: ((Seq({ has_extra: Bool, name: Str, value: Str }), Str) => Str);
*)
singleValue(tags_112, name_112) ==
  IF tagCount(tags_112, name_112) = 1
  THEN (LET (*
    @type: ((Str, { has_extra: Bool, name: Str, value: Str }) => Str);
  *)
  __QUINT_LAMBDA1(acc_108, t_108) ==
    IF t_108["name"] = name_112 THEN t_108["value"] ELSE acc_108
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA1, "", tags_112))
  ELSE ""

(*
  @type: (({ charset: Str, id: Int, length: Int, text: Str }, { charset: Str, id: Int, length: Int, text: Str }) => Bool);
*)
holderMatchRule(holder_178, member_178) ==
  (keyValidRule(holder_178) /\ keyValidRule(member_178))
    /\ holder_178["text"] = member_178["text"]

(*
  @type: (() => Bool);
*)
init ==
  s
      = [kind9s |-> SetAsFun({}),
        keys |-> SetAsFun({}),
        settings |-> SetAsFun({}),
        outcomes |-> SetAsFun({}),
        turns |-> SetAsFun({}),
        key_outcomes |-> SetAsFun({}),
        holder_matches |-> SetAsFun({}),
        presented |-> SetAsFun({}),
        setting_outcomes |-> SetAsFun({}),
        nextId |-> 1]

(*
  @type: (({ id: Int, tags: Seq({ has_extra: Bool, name: Str, value: Str }) }) => Bool);
*)
addKind9(m_263) ==
  ~(m_263["id"] \in DOMAIN (s["kind9s"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["kind9s"] =
              LET (*
                @type: (() => (Int -> { id: Int, tags: Seq({ has_extra: Bool, name: Str, value: Str }) }));
              *)
              __quint_var0 == s["kind9s"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var1 == DOMAIN __quint_var0
              IN
              [
                __quint_var2 \in {m_263["id"]} \union __quint_var1 |->
                  IF __quint_var2 = m_263["id"]
                  THEN m_263
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF m_263["id"] >= s["nextId"] THEN m_263["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ charset: Str, id: Int, length: Int, text: Str }) => Bool);
*)
addKey(k_352) ==
  ~(k_352["id"] \in DOMAIN (s["keys"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["keys"] =
              LET (*
                @type: (() => (Int -> { charset: Str, id: Int, length: Int, text: Str }));
              *)
              __quint_var3 == s["keys"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var4 == DOMAIN __quint_var3
              IN
              [
                __quint_var5 \in {k_352["id"]} \union __quint_var4 |->
                  IF __quint_var5 = k_352["id"]
                  THEN k_352
                  ELSE (__quint_var3)[__quint_var5]
              ]
        ] EXCEPT
          !["nextId"] =
            IF k_352["id"] >= s["nextId"] THEN k_352["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ id: Int, options: Set(Str), options_present: Bool }) => Bool);
*)
addSetting(st_475) ==
  ~(st_475["id"] \in DOMAIN (s["settings"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["settings"] =
              LET (*
                @type: (() => (Int -> { id: Int, options: Set(Str), options_present: Bool }));
              *)
              __quint_var9 == s["settings"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var10 == DOMAIN __quint_var9
              IN
              [
                __quint_var11 \in {st_475["id"]} \union __quint_var10 |->
                  IF __quint_var11 = st_475["id"]
                  THEN st_475
                  ELSE (__quint_var9)[__quint_var11]
              ]
        ] EXCEPT
          !["nextId"] =
            IF st_475["id"] >= s["nextId"]
            THEN st_475["id"] + 1
            ELSE s["nextId"]
      ]

(*
  @type: ((Int) => Bool);
*)
validateKey(id_386) ==
  LET (*
    @type: (() => { charset: Str, id: Int, length: Int, text: Str });
  *)
  k == s["keys"][id_386]
  IN
  id_386 \in DOMAIN (s["keys"])
    /\ s'
      := [
        s EXCEPT
          !["key_outcomes"] =
            LET (*
              @type: (() => (Int -> Str));
            *)
            __quint_var18 == s["key_outcomes"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var19 == DOMAIN __quint_var18
            IN
            [
              __quint_var20 \in {id_386} \union __quint_var19 |->
                IF __quint_var20 = id_386
                THEN IF keyValidRule((k)) THEN "valid_key" ELSE "invalid_key"
                ELSE (__quint_var18)[__quint_var20]
            ]
      ]

(*
  @type: ((Int) => Bool);
*)
presentSetting(id_519) ==
  LET (*
    @type: (() => { id: Int, options: Set(Str), options_present: Bool });
  *)
  st == s["settings"][id_519]
  IN
  id_519 \in DOMAIN (s["settings"])
    /\ s'
      := [
        [
          s EXCEPT
            !["presented"] =
              LET (*
                @type: (() => (Int -> Set(Str)));
              *)
              __quint_var21 == s["presented"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var22 == DOMAIN __quint_var21
              IN
              [
                __quint_var23 \in {id_519} \union __quint_var22 |->
                  IF __quint_var23 = id_519
                  THEN settingOptionsRule((st))
                  ELSE (__quint_var21)[__quint_var23]
              ]
        ] EXCEPT
          !["setting_outcomes"] =
            LET (*
              @type: (() => (Int -> Str));
            *)
            __quint_var24 == s["setting_outcomes"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var25 == DOMAIN __quint_var24
            IN
            [
              __quint_var26 \in {id_519} \union __quint_var25 |->
                IF __quint_var26 = id_519
                THEN IF (st)["options_present"]
                THEN "options_presented"
                ELSE "options_absent"
                ELSE (__quint_var24)[__quint_var26]
            ]
      ]

(*
  @type: (({ id: Int, tags: Seq({ has_extra: Bool, name: Str, value: Str }) }) => Bool);
*)
isCommentaryRule(m_132) ==
  tagCount(m_132["tags"], "phase") = 1
    /\ singleValue(m_132["tags"], "phase") = "commentary"

(*
  @type: (({ id: Int, tags: Seq({ has_extra: Bool, name: Str, value: Str }) }) => Str);
*)
turnRule(m_142) == singleValue(m_142["tags"], "turn")

(*
  @type: ((Int, Int) => Bool);
*)
matchHolder(holderId_429, memberId_429) ==
  holderId_429 \in DOMAIN (s["keys"])
    /\ memberId_429 \in DOMAIN (s["keys"])
    /\ s'
      := [
        s EXCEPT
          !["holder_matches"] =
            LET (*
              @type: (() => (<<Int, Int>> -> Bool));
            *)
            __quint_var6 == s["holder_matches"]
            IN
            LET (*
              @type: (() => Set(<<Int, Int>>));
            *)
            __quint_var7 == DOMAIN __quint_var6
            IN
            [
              __quint_var8 \in
                {<<holderId_429, memberId_429>>} \union __quint_var7 |->
                IF __quint_var8 = <<holderId_429, memberId_429>>
                THEN holderMatchRule(s["keys"][holderId_429], s["keys"][
                  memberId_429
                ])
                ELSE (__quint_var6)[__quint_var8]
            ]
      ]

(*
  @type: (() => Bool);
*)
addRandomKind9 ==
  \E phaseCount \in { 0, 1, 2, 3 }:
    \E phaseVal \in { "commentary", "final", "" }:
      \E phaseExtra \in { TRUE, FALSE }:
        \E turnCount \in { 0, 1, 2 }:
          \E turnVal \in { "t1", "t2" }:
            LET (*
              @type: (() => { has_extra: Bool, name: Str, value: Str });
            *)
            turnTag == [name |-> "turn", value |-> turnVal, has_extra |-> FALSE]
            IN
            LET (*
              @type: (() => { has_extra: Bool, name: Str, value: Str });
            *)
            otherTurn == [name |-> "turn", value |-> "t9", has_extra |-> FALSE]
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
            finalTag ==
              [name |-> "phase", value |-> "final", has_extra |-> TRUE]
            IN
            LET (*
              @type: (() => Seq({ has_extra: Bool, name: Str, value: Str }));
            *)
            turnTags ==
              IF turnCount = 0
              THEN <<>>
              ELSE IF turnCount = 1
              THEN <<(turnTag)>>
              ELSE <<(turnTag), (otherTurn)>>
            IN
            LET (*
              @type: (() => Seq({ has_extra: Bool, name: Str, value: Str }));
            *)
            phaseTags ==
              IF phaseCount = 0
              THEN <<>>
              ELSE IF phaseCount = 1
              THEN <<(phaseTag)>>
              ELSE IF phaseCount = 2
              THEN <<(phaseTag), (phaseTag)>>
              ELSE <<(phaseTag), (finalTag)>>
            IN
            s["nextId"] < 500
              /\ addKind9([id |-> s["nextId"], tags |-> phaseTags \o turnTags])

(*
  @type: (() => Bool);
*)
addRandomKey ==
  \E textDraw \in 0 .. 5:
    \E lenDraw \in 0 .. 4:
      LET (*
        @type: (() => Str);
      *)
      text ==
        IF textDraw < 2
        THEN "ab"
        ELSE IF textDraw < 4 THEN "AB" ELSE IF textDraw = 4 THEN "cd" ELSE "zz"
      IN
      s["nextId"] < 500
        /\ addKey([id |-> s["nextId"],
          text |-> text,
          length |-> IF lenDraw = 0 THEN 63 ELSE IF lenDraw = 1 THEN 65 ELSE 64,
          charset |->
            IF text = "AB"
            THEN "upper_hex"
            ELSE IF text = "zz" THEN "non_hex" ELSE "lower_hex"])

(*
  @type: (() => Bool);
*)
addRandomSetting ==
  \E present \in { TRUE, FALSE }:
    \E options \in { {}, {"fast"}, { "fast", "slow" } }:
      s["nextId"] < 500
        /\ addSetting([id |-> s["nextId"],
          options_present |-> present,
          options |-> IF present THEN options ELSE {}])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: ((Int) => Bool);
*)
classifyKind9(id_306) ==
  LET (*
    @type: (() => { id: Int, tags: Seq({ has_extra: Bool, name: Str, value: Str }) });
  *)
  m == s["kind9s"][id_306]
  IN
  id_306 \in DOMAIN (s["kind9s"])
    /\ s'
      := [
        [
          s EXCEPT
            !["outcomes"] =
              LET (*
                @type: (() => (Int -> Str));
              *)
              __quint_var12 == s["outcomes"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var13 == DOMAIN __quint_var12
              IN
              [
                __quint_var14 \in {id_306} \union __quint_var13 |->
                  IF __quint_var14 = id_306
                  THEN IF isCommentaryRule((m))
                  THEN "commentary"
                  ELSE "ordinary"
                  ELSE (__quint_var12)[__quint_var14]
              ]
        ] EXCEPT
          !["turns"] =
            LET (*@type: (() => (Int -> Str)); *) __quint_var15 == s["turns"] IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var16 == DOMAIN __quint_var15
            IN
            [
              __quint_var17 \in {id_306} \union __quint_var16 |->
                IF __quint_var17 = id_306
                THEN turnRule((m))
                ELSE (__quint_var15)[__quint_var17]
            ]
      ]

(*
  @type: (() => Bool);
*)
step ==
  \E back \in { 1, 2, 3 }:
    \E holder \in DOMAIN (s["keys"]) \union {0}:
      \E member \in DOMAIN (s["keys"]) \union {0}:
        LET (*@type: (() => Int); *) id == s["nextId"] - back IN
        addRandomKind9
          \/ classifyKind9((id))
          \/ addRandomKey
          \/ validateKey(holder)
          \/ matchHolder(holder, member)
          \/ addRandomSetting
          \/ presentSetting((id))

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
