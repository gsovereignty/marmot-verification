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
    @type: { accepted: Set(Int), anchor: Int, canonicalMutations: Int, deferred: Set(Int), dispositions: (Int -> Str), invalidated: Set(Int), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, rejections: (Int -> Str), stale: Set(Int), tip_epoch: Int };
  *)
  s

(*
  @type: (() => Str);
*)
AuthorizationFailed == "authorization_failed"

(*
  @type: ((Str) => Bool);
*)
isDisposition(c_118) ==
  ((c_118 = Accepted \/ c_118 = Deferred) \/ c_118 = Stale)
    \/ c_118 = Invalidated

(*
  @type: (({ authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }, Int, Int) => Str);
*)
classifyMessage(m_98, anchor_98, tip_98) ==
  IF m_98["malformed"]
  THEN "invalid_encoding"
  ELSE IF ~(m_98["group_known"])
  THEN "unknown_group"
  ELSE IF m_98["duplicate"]
  THEN "duplicate"
  ELSE IF m_98["own_echo"]
  THEN "own_echo"
  ELSE IF m_98["source_epoch"] < anchor_98
  THEN Stale
  ELSE IF ~(m_98["parent_present"]) \/ ~(m_98["parent_auth_ok"])
  THEN Deferred
  ELSE IF ~(m_98["sender_sig_ok"])
  THEN "invalid_signature"
  ELSE IF ~(m_98["authz_ok"]) THEN AuthorizationFailed ELSE Accepted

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
        invalidated |-> {},
        deferred |-> {},
        anchor |-> 1,
        tip_epoch |-> 6,
        canonicalMutations |-> 0,
        nextId |-> 1]

(*
  @type: (({ authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }) => Bool);
*)
arrive(m_181) ==
  ~(m_181["id"] \in DOMAIN (s["messages"]))
    /\ s'
      := [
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
              __quint_var2 \in {m_181["id"]} \union __quint_var1 |->
                IF __quint_var2 = m_181["id"]
                THEN m_181
                ELSE (__quint_var0)[__quint_var2]
            ]
      ]

(*
  @type: (() => Bool);
*)
arriveRandom ==
  \E groupKnown \in { TRUE, FALSE }:
    \E malformed \in { TRUE, FALSE }:
      \E dup \in { TRUE, FALSE }:
        \E echo \in { TRUE, FALSE }:
          \E sourceEp \in { 0, 1, 4, 5, 6, 7 }:
            \E parentPresent \in { TRUE, FALSE }:
              \E parentAuth \in { TRUE, FALSE }:
                \E sigOk \in { TRUE, FALSE }:
                  \E authzOk \in { TRUE, FALSE }:
                    LET (*
                      @type: (() => { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int });
                    *)
                    m ==
                      [id |-> s["nextId"],
                        group_known |-> groupKnown,
                        malformed |-> malformed,
                        duplicate |-> dup,
                        own_echo |-> echo,
                        source_epoch |-> sourceEp,
                        parent_present |-> parentPresent,
                        parent_auth_ok |-> parentAuth,
                        sender_sig_ok |-> sigOk,
                        authz_ok |-> authzOk]
                    IN
                    s["nextId"] < 100
                      /\ s'
                        := [
                          [
                            s EXCEPT
                              !["messages"] =
                                LET (*
                                  @type: (() => (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }));
                                *)
                                __quint_var3 == s["messages"]
                                IN
                                LET (*
                                  @type: (() => Set(Int));
                                *)
                                __quint_var4 == DOMAIN __quint_var3
                                IN
                                [
                                  __quint_var5 \in
                                    {s["nextId"]} \union __quint_var4 |->
                                    IF __quint_var5 = s["nextId"]
                                    THEN m
                                    ELSE (__quint_var3)[__quint_var5]
                                ]
                          ] EXCEPT
                            !["nextId"] = s["nextId"] + 1
                        ]

(*
  @type: ((Int, Bool, Bool, Bool) => Bool);
*)
updateParent(id_525, present_525, authenticated_525, authzOk_525) ==
  LET (*
    @type: (() => { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int });
  *)
  m == s["messages"][id_525]
  IN
  id_525 \in DOMAIN (s["messages"])
    /\ s'
      := [
        s EXCEPT
          !["messages"] =
            LET (*
              @type: (() => (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }));
            *)
            __quint_var6 == s["messages"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var7 == DOMAIN __quint_var6
            IN
            [
              __quint_var8 \in {id_525} \union __quint_var7 |->
                IF __quint_var8 = id_525
                THEN [
                  [
                    [
                      [
                        [
                          [
                            [
                              [ (m) EXCEPT !["parent_present"] = present_525 ] EXCEPT
                                !["parent_auth_ok"] = authenticated_525
                            ] EXCEPT
                              !["authz_ok"] = authzOk_525
                          ] EXCEPT
                            !["sender_sig_ok"] = TRUE
                        ] EXCEPT
                          !["malformed"] = FALSE
                      ] EXCEPT
                        !["duplicate"] = FALSE
                    ] EXCEPT
                      !["own_echo"] = FALSE
                  ] EXCEPT
                    !["group_known"] = TRUE
                ]
                ELSE (__quint_var6)[__quint_var8]
            ]
      ]

(*
  @type: ((Str) => Bool);
*)
isRejection(c_126) == ~(isDisposition(c_126))

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: ((Int) => Bool);
*)
ingest(id_437) ==
  LET (*
    @type: (() => { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int });
  *)
  m == s["messages"][id_437]
  IN
  LET (*
    @type: (() => Str);
  *)
  c == classifyMessage((m), s["anchor"], s["tip_epoch"])
  IN
  id_437 \in DOMAIN (s["messages"])
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    s EXCEPT
                      !["dispositions"] =
                        IF isDisposition((c))
                        THEN LET (*
                          @type: (() => (Int -> Str));
                        *)
                        __quint_var9 == s["dispositions"]
                        IN
                        LET (*
                          @type: (() => Set(Int));
                        *)
                        __quint_var10 == DOMAIN __quint_var9
                        IN
                        [
                          __quint_var11 \in {id_437} \union __quint_var10 |->
                            IF __quint_var11 = id_437
                            THEN c
                            ELSE (__quint_var9)[__quint_var11]
                        ]
                        ELSE s["dispositions"]
                  ] EXCEPT
                    !["rejections"] =
                      IF isRejection((c))
                      THEN LET (*
                        @type: (() => (Int -> Str));
                      *)
                      __quint_var12 == s["rejections"]
                      IN
                      LET (*
                        @type: (() => Set(Int));
                      *)
                      __quint_var13 == DOMAIN __quint_var12
                      IN
                      [
                        __quint_var14 \in {id_437} \union __quint_var13 |->
                          IF __quint_var14 = id_437
                          THEN c
                          ELSE (__quint_var12)[__quint_var14]
                      ]
                      ELSE s["rejections"]
                ] EXCEPT
                  !["accepted"] =
                    IF c = Accepted
                    THEN s["accepted"] \union {id_437}
                    ELSE s["accepted"] \ {id_437}
              ] EXCEPT
                !["stale"] =
                  IF c = Stale
                  THEN s["stale"] \union {id_437}
                  ELSE s["stale"] \ {id_437}
            ] EXCEPT
              !["invalidated"] =
                IF c = Invalidated
                THEN s["invalidated"] \union {id_437}
                ELSE s["invalidated"] \ {id_437}
          ] EXCEPT
            !["deferred"] =
              IF c = Deferred
              THEN s["deferred"] \union {id_437}
              ELSE s["deferred"] \ {id_437}
        ] EXCEPT
          !["canonicalMutations"] =
            IF c = Accepted
            THEN s["canonicalMutations"] + 1
            ELSE s["canonicalMutations"]
      ]

(*
  @type: (() => Bool);
*)
ingestNext ==
  \E id \in {
    k_459 \in DOMAIN (s["messages"]):
      ~(k_459 \in DOMAIN (s["dispositions"]))
        /\ ~(k_459 \in DOMAIN (s["rejections"]))
  }:
    ingest(id)

(*
  @type: (() => Bool);
*)
step == arriveRandom \/ ingestNext

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
