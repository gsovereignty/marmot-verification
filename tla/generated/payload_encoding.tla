--------------------------- MODULE payload_encoding ---------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Seq(Str));
*)
RequiredMembers == <<"content", "created_at", "id", "kind", "pubkey", "tags">>

(*
  @type: (() => Set(Str));
*)
RequiredSet == { "content", "created_at", "id", "kind", "pubkey", "tags" }

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
pubkeyShapeOk(p_134) == p_134["pubkey_len"] = 64

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Int);
*)
modelEventId(p_185) ==
  ((p_185["pubkey_len"] * 31 + p_185["created_at"] * 7) + p_185["kind"] * 13)
    + p_185["content_len"] * 17

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Set(Str));
*)
topLevelSet(p_74) ==
  (LET (*
    @type: ((Set(Str), Str) => Set(Str));
  *)
  __QUINT_LAMBDA0(acc_72, k_72) == acc_72 \union {k_72}
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA0, {}, p_74["top_level"]))

VARIABLE
  (*
    @type: { decodeModes: (Int -> Str), decoded: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), mode: Str, nextId: Int, payloads: (Int -> { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }), rejected: Set(Int), witnessCounted: Set(Int) };
  *)
  s

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
bytesCanonical(p_224) ==
  ((p_224["top_level"] = RequiredMembers /\ p_224["whitespace_count"] = 0)
      /\ p_224["escape_style"] = 0)
    /\ p_224["numeric_style"] = 0

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
unknownTopLevel(p_114) ==
  \E k_112 \in topLevelSet(p_114): ~(k_112 \in RequiredSet) /\ k_112 /= "sig"

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
missingRequired(p_124) == ~(RequiredSet \subseteq topLevelSet(p_124))

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
idMatches(p_196) == p_196["claimed_id"] = modelEventId(p_196)

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
duplicateKeys(p_87) ==
  Len(p_87["top_level"]) /= Cardinality((topLevelSet(p_87)))

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
hasSig(p_96) == "sig" \in topLevelSet(p_96)

(*
  @type: (() => Bool);
*)
init ==
  s
      = [mode |-> "byte_strict",
        payloads |-> SetAsFun({}),
        decoded |-> {},
        rejected |-> {},
        dispositions |-> SetAsFun({}),
        decodeModes |-> SetAsFun({}),
        witnessCounted |-> {},
        delivered |-> {},
        nextId |-> 1]

(*
  @type: ((Str) => Bool);
*)
setMode(mode_374) ==
  (mode_374 = "byte_strict" \/ mode_374 = "semantic_lax")
    /\ s' := [ s EXCEPT !["mode"] = mode_374 ]

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
addPayload(p_420) ==
  ~(p_420["id"] \in DOMAIN (s["payloads"]))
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
                __quint_var2 \in {p_420["id"]} \union __quint_var1 |->
                  IF __quint_var2 = p_420["id"]
                  THEN p_420
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF p_420["id"] >= s["nextId"] THEN p_420["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
semanticallyValid(p_157) ==
  ((~(missingRequired(p_157)) /\ pubkeyShapeOk(p_157))
      /\ p_157["created_at"] >= 0)
    /\ p_157["kind"] >= 0

(*
  @type: (() => Bool);
*)
addRandomPayload ==
  \E shapeVariant \in { 0, 1, 2, 3, 4, 5 }:
    \E ws \in { 0, 1 }:
      \E esc \in { 0, 1 }:
        \E num \in { 0, 1 }:
          \E idDelta \in { 0, 1 }:
            \E pubLen \in { 64, 4 }:
              \E contentLen \in { 0, 2, 5 }:
                \E createdAt \in { 0, 5 }:
                  \E kind \in { 9, 1 }:
                    LET (*
                      @type: (() => Seq(Str));
                    *)
                    memberNames ==
                      IF shapeVariant = 0
                      THEN RequiredMembers
                      ELSE IF shapeVariant = 1
                      THEN <<
                        "id", "pubkey", "created_at", "kind", "tags", "content"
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
structuralAccepted(p_246) ==
  (((~(duplicateKeys(p_246)) /\ ~(hasSig(p_246))) /\ ~(unknownTopLevel(p_246)))
      /\ semanticallyValid(p_246))
    /\ idMatches(p_246)

(*
  @type: ((Str, { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Str);
*)
decodeRule(mode_307, p_307) ==
  IF duplicateKeys(p_307)
  THEN "invalid_duplicate_key"
  ELSE IF hasSig(p_307)
  THEN "invalid_sig_member"
  ELSE IF unknownTopLevel(p_307)
  THEN "invalid_unknown_member"
  ELSE IF ~(semanticallyValid(p_307))
  THEN "invalid_structure"
  ELSE IF ~(idMatches(p_307))
  THEN "invalid_event_id"
  ELSE IF mode_307 = "byte_strict" /\ ~(bytesCanonical(p_307))
  THEN "invalid_noncanonical_bytes"
  ELSE IF mode_307 = "semantic_lax"
  THEN "accepted_semantic"
  ELSE "accepted_canonical"

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
strictAccepted(p_256) == structuralAccepted(p_256) /\ bytesCanonical(p_256)

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
laxAccepted(p_263) == structuralAccepted(p_263)

(*
  @type: ((Str, { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
acceptedRule(mode_325, p_325) ==
  decodeRule(mode_325, p_325) = "accepted_canonical"
    \/ decodeRule(mode_325, p_325) = "accepted_semantic"

(*
  @type: (({ claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int }) => Bool);
*)
witnessCountsRule(p_332) == strictAccepted(p_332)

(*
  @type: ((Int) => Bool);
*)
deliver(id_587) ==
  LET (*
    @type: (() => { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int });
  *)
  p == s["payloads"][id_587]
  IN
  id_587 \in DOMAIN (s["payloads"])
    /\ id_587 \in s["decoded"]
    /\ acceptedRule(s["mode"], (p))
    /\ s' := [ s EXCEPT !["delivered"] = s["delivered"] \union {id_587} ]

(*
  @type: ((Int) => Bool);
*)
decodePayload(id_506) ==
  LET (*
    @type: (() => { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int });
  *)
  p == s["payloads"][id_506]
  IN
  LET (*@type: (() => Str); *) outcome == decodeRule(s["mode"], (p)) IN
  LET (*@type: (() => Bool); *) accepted == acceptedRule(s["mode"], (p)) IN
  id_506 \in DOMAIN (s["payloads"])
    /\ s'
      := [
        [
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
                    __quint_var5 \in {id_506} \union __quint_var4 |->
                      IF __quint_var5 = id_506
                      THEN outcome
                      ELSE (__quint_var3)[__quint_var5]
                  ]
            ] EXCEPT
              !["decodeModes"] =
                LET (*
                  @type: (() => (Int -> Str));
                *)
                __quint_var6 == s["decodeModes"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var7 == DOMAIN __quint_var6
                IN
                [
                  __quint_var8 \in {id_506} \union __quint_var7 |->
                    IF __quint_var8 = id_506
                    THEN s["mode"]
                    ELSE (__quint_var6)[__quint_var8]
                ]
          ] EXCEPT
            !["decoded"] =
              IF accepted
              THEN s["decoded"] \union {id_506}
              ELSE s["decoded"] \ {id_506}
        ] EXCEPT
          !["rejected"] =
            IF accepted
            THEN s["rejected"] \ {id_506}
            ELSE s["rejected"] \union {id_506}
      ]

(*
  @type: ((Int) => Bool);
*)
useAsWitness(id_547) ==
  LET (*
    @type: (() => { claimed_id: Int, content_len: Int, created_at: Int, escape_style: Int, id: Int, kind: Int, numeric_style: Int, pubkey_len: Int, top_level: Seq(Str), whitespace_count: Int });
  *)
  p == s["payloads"][id_547]
  IN
  id_547 \in DOMAIN (s["payloads"])
    /\ id_547 \in s["decoded"]
    /\ s'
      := [
        s EXCEPT
          !["witnessCounted"] =
            IF witnessCountsRule((p))
            THEN s["witnessCounted"] \union {id_547}
            ELSE s["witnessCounted"]
      ]

(*
  @type: (() => Bool);
*)
step ==
  addRandomPayload
    \/ decodePayload((s["nextId"] - 1))
    \/ setMode("byte_strict")
    \/ setMode("semantic_lax")

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
