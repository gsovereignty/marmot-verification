-------------------------------- MODULE inbound --------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Str);
*)
Accepted == "accepted"

(*
  @type: (() => Str);
*)
Deferred == "deferred"

(*
  @type: (() => Str);
*)
Stale == "stale"

(*
  @type: (() => Str);
*)
Invalidated == "invalidated"

VARIABLE
  (*
    @type: { accepted: Set(Int), anchor: Int, canonicalMutations: Int, deferred: Set(Int), dispositions: (Int -> Str), externalAdvances: Int, ingest_tip: (Int -> Int), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, rejections: (Int -> Str), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) };
  *)
  s

(*
  @type: (() => Int);
*)
MaxRewind == 5

(*
  @type: (() => Str);
*)
AuthorizationFailed == "authorization_failed"

(*
  @type: ((Str) => Bool);
*)
isDisposition(c_141) ==
  ((c_141 = Accepted \/ c_141 = Deferred) \/ c_141 = Stale)
    \/ c_141 = Invalidated

(*
  @type: ((Int, Int) => Bool);
*)
deferredExpired(sourceEpoch_53, tip_53) == tip_53 - sourceEpoch_53 > MaxRewind

(*
  @type: (() => Bool);
*)
init ==
  s
      = [messages |-> SetAsFun({}),
        dispositions |-> SetAsFun({}),
        rejections |-> SetAsFun({}),
        accepted |-> {},
        stale |-> {},
        deferred |-> {},
        was_deferred |-> {},
        ingest_tip |-> SetAsFun({}),
        anchor |-> 1,
        tip_epoch |-> 6,
        canonicalMutations |-> 0,
        externalAdvances |-> 0,
        nextId |-> 1]

(*
  @type: (({ authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }) => Bool);
*)
arrive(m_279) ==
  ~(m_279["id"] \in DOMAIN (s["messages"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["messages"] =
              LET (*
                @type: (() => (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }));
              *)
              __quint_var0 == s["messages"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var1 == DOMAIN __quint_var0
              IN
              [
                __quint_var2 \in {m_279["id"]} \union __quint_var1 |->
                  IF __quint_var2 = m_279["id"]
                  THEN m_279
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF m_279["id"] >= s["nextId"] THEN m_279["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }, Int, Int) => Str);
*)
classifyMessage(m_121, anchor_121, tip_121) ==
  IF m_121["malformed"]
  THEN "invalid_encoding"
  ELSE IF ~(m_121["group_known"])
  THEN "unknown_group"
  ELSE IF m_121["duplicate"]
  THEN "duplicate"
  ELSE IF m_121["own_echo"]
  THEN "own_echo"
  ELSE IF m_121["source_epoch"] < anchor_121
  THEN Stale
  ELSE IF ~(m_121["parent_present"]) \/ ~(m_121["parent_auth_ok"])
  THEN IF deferredExpired(m_121["source_epoch"], tip_121)
  THEN Stale
  ELSE Deferred
  ELSE IF ~(m_121["sender_sig_ok"])
  THEN "invalid_signature"
  ELSE IF ~(m_121["authz_ok"]) THEN AuthorizationFailed ELSE Accepted

(*
  @type: ((Str) => Bool);
*)
isRejection(c_149) == ~(isDisposition(c_149))

(*
  @type: (({ accepted: Set(Int), anchor: Int, canonicalMutations: Int, deferred: Set(Int), dispositions: (Int -> Str), externalAdvances: Int, ingest_tip: (Int -> Int), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, rejections: (Int -> Str), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) }, Int) => { accepted: Set(Int), anchor: Int, canonicalMutations: Int, deferred: Set(Int), dispositions: (Int -> Str), externalAdvances: Int, ingest_tip: (Int -> Int), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, rejections: (Int -> Str), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) });
*)
sweepDeferred(st_202, tip_202) ==
  LET (*
    @type: (() => Set(Int));
  *)
  expired ==
    {
      id_169 \in st_202["deferred"]:
        deferredExpired(st_202["messages"][id_169]["source_epoch"], tip_202)
    }
  IN
  [
    [
      [
        st_202 EXCEPT
          !["dispositions"] =
            (LET (*
              @type: (((Int -> Str), Int) => (Int -> Str));
            *)
            __QUINT_LAMBDA0(acc_184, id_184) ==
              LET (*@type: (() => (Int -> Str)); *) __quint_var3 == acc_184 IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var4 == DOMAIN __quint_var3
              IN
              [
                __quint_var5 \in {id_184} \union __quint_var4 |->
                  IF __quint_var5 = id_184
                  THEN Stale
                  ELSE (__quint_var3)[__quint_var5]
              ]
            IN
            ApaFoldSet(__QUINT_LAMBDA0, st_202["dispositions"], (expired)))
      ] EXCEPT
        !["deferred"] = st_202["deferred"] \ expired
    ] EXCEPT
      !["stale"] = st_202["stale"] \union expired
  ]

(*
  @type: (() => Bool);
*)
arriveRandom ==
  \E bad \in 0 .. 11:
    \E sourceEp \in { 0, 1, 4, 5, 6, 7, 8 }:
      \E parentPresent \in { TRUE, FALSE }:
        \E sigDraw \in 0 .. 3:
          \E authzDraw \in 0 .. 2:
            LET (*
              @type: (() => { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int });
            *)
            m ==
              [id |-> s["nextId"],
                group_known |-> bad /= 0,
                malformed |-> bad = 1,
                duplicate |-> bad = 2,
                own_echo |-> bad = 3,
                source_epoch |-> sourceEp,
                parent_present |-> parentPresent,
                parent_auth_ok |-> parentPresent,
                sender_sig_ok |-> sigDraw > 0,
                authz_ok |-> authzDraw > 0]
            IN
            s["nextId"] < 100 /\ arrive((m))

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: ((Int) => Bool);
*)
advanceTip(newTip_571) ==
  newTip_571 > s["tip_epoch"]
    /\ s'
      := sweepDeferred([
        [ s EXCEPT !["tip_epoch"] = newTip_571 ] EXCEPT
          !["externalAdvances"] =
            s["externalAdvances"] + newTip_571 - s["tip_epoch"]
      ], newTip_571)

(*
  @type: (({ accepted: Set(Int), anchor: Int, canonicalMutations: Int, deferred: Set(Int), dispositions: (Int -> Str), externalAdvances: Int, ingest_tip: (Int -> Int), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, rejections: (Int -> Str), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) }, Int, { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }) => { accepted: Set(Int), anchor: Int, canonicalMutations: Int, deferred: Set(Int), dispositions: (Int -> Str), externalAdvances: Int, ingest_tip: (Int -> Int), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, rejections: (Int -> Str), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) });
*)
classified(st_465, id_465, m_465) ==
  LET (*
    @type: (() => Str);
  *)
  c == classifyMessage(m_465, st_465["anchor"], st_465["tip_epoch"])
  IN
  LET (*
    @type: (() => Bool);
  *)
  linear == c = Accepted /\ m_465["source_epoch"] = st_465["tip_epoch"]
  IN
  LET (*
    @type: (() => Int);
  *)
  newTip == IF linear THEN st_465["tip_epoch"] + 1 ELSE st_465["tip_epoch"]
  IN
  LET (*
    @type: (() => { accepted: Set(Int), anchor: Int, canonicalMutations: Int, deferred: Set(Int), dispositions: (Int -> Str), externalAdvances: Int, ingest_tip: (Int -> Int), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, rejections: (Int -> Str), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) });
  *)
  recorded ==
    [
      [
        [
          [
            [
              [
                [
                  [
                    [
                      st_465 EXCEPT
                        !["dispositions"] =
                          IF isDisposition((c))
                          THEN LET (*
                            @type: (() => (Int -> Str));
                          *)
                          __quint_var6 == st_465["dispositions"]
                          IN
                          LET (*
                            @type: (() => Set(Int));
                          *)
                          __quint_var7 == DOMAIN __quint_var6
                          IN
                          [
                            __quint_var8 \in {id_465} \union __quint_var7 |->
                              IF __quint_var8 = id_465
                              THEN c
                              ELSE (__quint_var6)[__quint_var8]
                          ]
                          ELSE (LET (*
                            @type: (((Int -> Str), Int) => (Int -> Str));
                          *)
                          __QUINT_LAMBDA1(acc_348, k_348) ==
                            LET (*
                              @type: (() => (Int -> Str));
                            *)
                            __quint_var9 == acc_348
                            IN
                            LET (*
                              @type: (() => Set(Int));
                            *)
                            __quint_var10 == DOMAIN __quint_var9
                            IN
                            [
                              __quint_var11 \in {k_348} \union __quint_var10 |->
                                IF __quint_var11 = k_348
                                THEN st_465["dispositions"][k_348]
                                ELSE (__quint_var9)[__quint_var11]
                            ]
                          IN
                          ApaFoldSet(__QUINT_LAMBDA1, (SetAsFun({})), (DOMAIN (st_465[
                            "dispositions"
                          ])
                            \ {id_465})))
                    ] EXCEPT
                      !["rejections"] =
                        IF isRejection((c))
                        THEN LET (*
                          @type: (() => (Int -> Str));
                        *)
                        __quint_var12 == st_465["rejections"]
                        IN
                        LET (*
                          @type: (() => Set(Int));
                        *)
                        __quint_var13 == DOMAIN __quint_var12
                        IN
                        [
                          __quint_var14 \in {id_465} \union __quint_var13 |->
                            IF __quint_var14 = id_465
                            THEN c
                            ELSE (__quint_var12)[__quint_var14]
                        ]
                        ELSE st_465["rejections"]
                  ] EXCEPT
                    !["accepted"] =
                      IF c = Accepted
                      THEN st_465["accepted"] \union {id_465}
                      ELSE st_465["accepted"]
                ] EXCEPT
                  !["stale"] =
                    IF c = Stale
                    THEN st_465["stale"] \union {id_465}
                    ELSE st_465["stale"]
              ] EXCEPT
                !["deferred"] =
                  IF c = Deferred
                  THEN st_465["deferred"] \union {id_465}
                  ELSE st_465["deferred"] \ {id_465}
            ] EXCEPT
              !["was_deferred"] =
                IF c = Deferred
                THEN st_465["was_deferred"] \union {id_465}
                ELSE st_465["was_deferred"]
          ] EXCEPT
            !["ingest_tip"] =
              LET (*
                @type: (() => (Int -> Int));
              *)
              __quint_var15 == st_465["ingest_tip"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var16 == DOMAIN __quint_var15
              IN
              [
                __quint_var17 \in {id_465} \union __quint_var16 |->
                  IF __quint_var17 = id_465
                  THEN st_465["tip_epoch"]
                  ELSE (__quint_var15)[__quint_var17]
              ]
        ] EXCEPT
          !["canonicalMutations"] =
            IF linear
            THEN st_465["canonicalMutations"] + 1
            ELSE st_465["canonicalMutations"]
      ] EXCEPT
        !["tip_epoch"] = newTip
    ]
  IN
  IF linear THEN sweepDeferred((recorded), (newTip)) ELSE recorded

(*
  @type: ((Int) => Bool);
*)
ingest(id_501) ==
  id_501 \in DOMAIN (s["messages"])
    /\ ~(id_501 \in DOMAIN (s["dispositions"]))
    /\ ~(id_501 \in DOMAIN (s["rejections"]))
    /\ s' := classified(s, id_501, s["messages"][id_501])

(*
  @type: ((Int, Bool) => Bool);
*)
parentArrives(id_541, authenticated_541) ==
  LET (*
    @type: (() => { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int });
  *)
  m ==
    [
      [ s["messages"][id_541] EXCEPT !["parent_present"] = TRUE ] EXCEPT
        !["parent_auth_ok"] = authenticated_541
    ]
  IN
  id_541 \in s["deferred"]
    /\ s'
      := classified([
        s EXCEPT
          !["messages"] =
            LET (*
              @type: (() => (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }));
            *)
            __quint_var18 == s["messages"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var19 == DOMAIN __quint_var18
            IN
            [
              __quint_var20 \in {id_541} \union __quint_var19 |->
                IF __quint_var20 = id_541
                THEN m
                ELSE (__quint_var18)[__quint_var20]
            ]
      ], id_541, (m))

(*
  @type: (() => Bool);
*)
step ==
  \E back \in { 1, 2, 3 }:
    \E authDraw \in 0 .. 3:
      \E delta \in { 1, 2 }:
        LET (*@type: (() => Int); *) id == s["nextId"] - back IN
        arriveRandom
          \/ ingest((id))
          \/ parentArrives((id), (authDraw > 0))
          \/ advanceTip((s["tip_epoch"] + delta))

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
