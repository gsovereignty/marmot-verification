--------------------------- MODULE payload_encoding ---------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Str));
*)
RequiredSet == { "id", "pubkey", "created_at", "kind", "tags", "content" }

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Int);
*)
modelEventId(p_138) ==
  ((p_138["pubkey_len"] * 31 + p_138["created_at"] * 7) + p_138["kind"] * 13)
    + p_138["content_len"] * 17

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Set(Str));
*)
topLevelSet(p_60) ==
  (LET (*
    @type: ((Set(Str), Str) => Set(Str));
  *)
  __QUINT_LAMBDA0(acc_58, k_58) == acc_58 \union {k_58}
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA0, {}, p_60["top_level"]))

VARIABLE
  (*
    @type: { decoded: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), nextId: Int, payloads: (Int -> { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }), rejected: Set(Int), witnessCounted: Set(Int) };
  *)
  s

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
unknownTopLevel(p_100) ==
  \E k_98 \in topLevelSet(p_100): ~(k_98 \in RequiredSet) /\ k_98 /= "sig"

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
missingRequired(p_110) == ~(RequiredSet \subseteq topLevelSet(p_110))

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
idMatches(p_149) == p_149["claimed_id"] = modelEventId(p_149)

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
duplicateKeys(p_73) ==
  Len(p_73["top_level"]) /= Cardinality((topLevelSet(p_73)))

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
hasSig(p_82) == "sig" \in topLevelSet(p_82)

(*
  @type: (() => Bool);
*)
init ==
  s
      = [payloads |-> SetAsFun({}),
        decoded |-> {},
        rejected |-> {},
        dispositions |-> SetAsFun({}),
        witnessCounted |-> {},
        delivered |-> {},
        nextId |-> 1]

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
addPayload(p_257) ==
  ~(p_257["id"] \in DOMAIN (s["payloads"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["payloads"] =
              LET (*
                @type: (() => (Int -> { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }));
              *)
              __quint_var0 == s["payloads"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var1 == DOMAIN __quint_var0
              IN
              [
                __quint_var2 \in {p_257["id"]} \union __quint_var1 |->
                  IF __quint_var2 = p_257["id"]
                  THEN p_257
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF p_257["id"] >= s["nextId"] THEN p_257["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Str);
*)
decodeRule(p_176) ==
  IF duplicateKeys(p_176)
  THEN "invalid_duplicate_key"
  ELSE IF hasSig(p_176)
  THEN "invalid_sig_member"
  ELSE IF unknownTopLevel(p_176)
  THEN "invalid_unknown_member"
  ELSE IF missingRequired(p_176)
  THEN "invalid_missing_member"
  ELSE IF ~(idMatches(p_176)) THEN "invalid_event_id" ELSE "accepted"

(*
  @type: (() => Bool);
*)
addRandomPayload ==
  \E shapeVariant \in { 0, 1, 2, 3, 4, 5, 6 }:
    \E ws \in { 0, 1 }:
      \E esc \in { 0, 1 }:
        \E num \in { 0, 1 }:
          \E idDelta \in { 0, 1 }:
            \E pubLen \in {64}:
              \E contentLen \in { 0, 2, 5 }:
                \E createdAt \in { 0, 5 }:
                  \E kind \in { 9, 1 }:
                    LET (*
                      @type: (() => Seq(Str));
                    *)
                    memberNames ==
                      IF shapeVariant = 0
                      THEN <<
                        "id", "pubkey", "created_at", "kind", "tags", "content"
                      >>
                      ELSE IF shapeVariant = 1
                      THEN <<
                        "content", "created_at", "id", "kind", "pubkey", "tags"
                      >>
                      ELSE IF shapeVariant = 2
                      THEN <<
                        "content", "created_at", "id", "id", "kind", "pubkey", "tags"
                      >>
                      ELSE IF shapeVariant = 3
                      THEN <<
                        "content", "created_at", "id", "kind", "pubkey", "tags",
                        "sig"
                      >>
                      ELSE IF shapeVariant = 4
                      THEN <<
                        "content", "created_at", "id", "kind", "pubkey", "tags",
                        "x-unknown"
                      >>
                      ELSE IF shapeVariant = 5
                      THEN <<
                        "tags", "kind", "content", "id", "created_at", "pubkey"
                      >>
                      ELSE <<"id", "pubkey", "created_at", "kind", "content">>
                    IN
                    LET (*
                      @type: (() => Int);
                    *)
                    baseId ==
                      ((pubLen * 31 + createdAt * 7) + kind * 13)
                        + contentLen * 17
                    IN
                    LET (*
                      @type: (() => { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int });
                    *)
                    p ==
                      [id |-> s["nextId"],
                        top_level |-> memberNames,
                        claimed_id |-> baseId + idDelta,
                        content_len |-> contentLen,
                        pubkey_len |-> pubLen,
                        created_at |-> createdAt,
                        kind |-> kind,
                        whitespace_count |-> ws,
                        escape_style |-> esc,
                        numeric_style |-> num]
                    IN
                    s["nextId"] < 150 /\ addPayload((p))

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
acceptedRule(p_185) == decodeRule(p_185) = "accepted"

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
witnessCountsRule(p_192) == acceptedRule(p_192)

(*
  @type: ((Int) => Bool);
*)
deliver(id_407) ==
  LET (*
    @type: (() => { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int });
  *)
  p == s["payloads"][id_407]
  IN
  id_407 \in DOMAIN (s["payloads"])
    /\ id_407 \in DOMAIN (s["dispositions"])
    /\ acceptedRule((p))
    /\ s' := [ s EXCEPT !["delivered"] = s["delivered"] \union {id_407} ]

(*
  @type: ((Int) => Bool);
*)
decodePayload(id_327) ==
  LET (*
    @type: (() => { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int });
  *)
  p == s["payloads"][id_327]
  IN
  LET (*@type: (() => Str); *) outcome == decodeRule((p)) IN
  LET (*@type: (() => Bool); *) accepted == acceptedRule((p)) IN
  id_327 \in DOMAIN (s["payloads"])
    /\ s'
      := [
        [
          [
            s EXCEPT
              !["dispositions"] =
                LET (*
                  @type: (() => (Int -> Str));
                *)
                __quint_var3 == s["dispositions"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var4 == DOMAIN __quint_var3
                IN
                [
                  __quint_var5 \in {id_327} \union __quint_var4 |->
                    IF __quint_var5 = id_327
                    THEN outcome
                    ELSE (__quint_var3)[__quint_var5]
                ]
          ] EXCEPT
            !["decoded"] =
              IF accepted
              THEN s["decoded"] \union {id_327}
              ELSE s["decoded"] \ {id_327}
        ] EXCEPT
          !["rejected"] =
            IF accepted
            THEN s["rejected"] \ {id_327}
            ELSE s["rejected"] \union {id_327}
      ]

(*
  @type: ((Int) => Bool);
*)
useAsWitness(id_369) ==
  LET (*
    @type: (() => { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int });
  *)
  p == s["payloads"][id_369]
  IN
  id_369 \in DOMAIN (s["payloads"])
    /\ id_369 \in DOMAIN (s["dispositions"])
    /\ s'
      := [
        s EXCEPT
          !["witnessCounted"] =
            IF witnessCountsRule((p))
            THEN s["witnessCounted"] \union {id_369}
            ELSE s["witnessCounted"]
      ]

(*
  @type: (() => Bool);
*)
step ==
  \E back \in { 1, 2, 3 }:
    LET (*@type: (() => Int); *) id == s["nextId"] - back IN
    addRandomPayload
      \/ decodePayload((id))
      \/ useAsWitness((id))
      \/ deliver((id))

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
