------------------------------- MODULE identity -------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Str);
*)
FeatureDevices == "0x800d"

(*
  @type: (() => Str);
*)
FeatureAppUpdate == "0x0008"

(*
  @type: (() => Int);
*)
Absent == 0

(*
  @type: (() => Str);
*)
ProofV2 == "0x8009"

(*
  @type: (() => Int);
*)
Valid == 1

(*
  @type: (() => Int);
*)
Malformed == 2

(*
  @type: (() => Int);
*)
BadSignature == 3

(*
  @type: (() => Int);
*)
WrongSigner == 4

(*
  @type: (() => Int);
*)
WrongKey == 5

(*
  @type: (() => Str);
*)
ProofV3 == "0x8011"

(*
  @type: (({ account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, Set(Str)) => Bool);
*)
capsCover(l_216, req_216) == req_216 \subseteq l_216["advertised"]

(*
  @type: ((Str, Int, Bool, Int, Int, Int, Set(Str)) => { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int });
*)
modelLeaf(account_270, device_270, cred_270, key_270, v2_270, v3_270, caps_270) ==
  [account |-> account_270,
    device |-> device_270,
    credential_valid |-> cred_270,
    sig_key |-> key_270,
    proof_v2 |-> v2_270,
    proof_v3 |-> v3_270,
    advertised |-> caps_270]

VARIABLE
  (*
    @type: { create_events: Seq({ accepted: Bool, creator: { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, invitee: { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, required: Set(Str) }), group_exists: Bool, join_events: Seq({ accepted: Bool, leaf: { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, leaf_id: Int, prior_members: (Int -> { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }), required: Set(Str) }), members: (Int -> { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }), next_leaf: Int, required: Set(Str), upgrade_events: Seq({ accepted: Bool, members_snapshot: (Int -> { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }), old_required: Set(Str), requested: Set(Str) }) };
  *)
  s

(*
  @type: (({ account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, Str) => Int);
*)
proofState(l_153, c_153) ==
  IF c_153 = ProofV2
  THEN l_153["proof_v2"]
  ELSE IF c_153 = ProofV3 THEN l_153["proof_v3"] ELSE Absent

(*
  @type: (() => Set(Str));
*)
OtherFeatures == { (FeatureDevices), (FeatureAppUpdate) }

(*
  @type: (() => Seq(Set(Str)));
*)
FeatureChoices ==
  <<
    {}, {(ProofV2)}, {(ProofV3)}, { (ProofV2), (ProofV3) }, {(FeatureDevices)}, {
    (ProofV2),
      (FeatureDevices) }, { (ProofV3), (FeatureDevices) }, { (ProofV2),
      (ProofV3),
      (FeatureDevices) }, {(FeatureAppUpdate)}, { (ProofV2), (FeatureAppUpdate) },
    { (ProofV3), (FeatureAppUpdate) }, { (ProofV2),
      (ProofV3),
      (FeatureAppUpdate) }, { (FeatureDevices), (FeatureAppUpdate) }, { (ProofV2),
      (FeatureDevices),
      (FeatureAppUpdate) }, { (ProofV3), (FeatureDevices), (FeatureAppUpdate) },
    { (ProofV2), (ProofV3), (FeatureDevices), (FeatureAppUpdate) }
  >>

(*
  @type: (() => Set(Str));
*)
ProofComponents == { (ProofV2), (ProofV3) }

(*
  @type: (() => Seq({ creator: { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, invitee: { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, requested: Set(Str) }));
*)
CreateChoices ==
  <<
    [creator |-> modelLeaf("a0", 0, TRUE, 1, 0, 0, {}),
      invitee |-> modelLeaf("a1", 0, TRUE, 2, 0, 0, {}),
      requested |-> {}], [creator |->
        modelLeaf("a0", 0, TRUE, 1, 1, 0, {(ProofV2)}),
      invitee |-> modelLeaf("a1", 0, TRUE, 2, 1, 0, {(ProofV2)}),
      requested |-> {(ProofV2)}], [creator |->
        modelLeaf("a0", 0, TRUE, 1, 1, 1, { (ProofV2), (ProofV3) }),
      invitee |-> modelLeaf("a1", 0, TRUE, 2, 1, 1, { (ProofV2), (ProofV3) }),
      requested |-> { (ProofV2), (ProofV3) }], [creator |->
        modelLeaf("a0", 0, TRUE, 1, 0, 0, {}),
      invitee |-> modelLeaf("a1", 0, FALSE, 2, 0, 0, {}),
      requested |-> {}], [creator |->
        modelLeaf("a0", 0, TRUE, 1, 1, 0, {(ProofV2)}),
      invitee |-> modelLeaf("a1", 0, TRUE, 2, 1, 0, {}),
      requested |-> {(ProofV2)}], [creator |->
        modelLeaf("a0", 0, TRUE, 1, 0, 0, {(ProofV2)}),
      invitee |-> modelLeaf("a1", 0, TRUE, 2, 1, 0, {(ProofV2)}),
      requested |-> {(ProofV2)}], [creator |->
        modelLeaf("a0", 0, TRUE, 1, 2, 0, {(ProofV2)}),
      invitee |-> modelLeaf("a1", 0, TRUE, 2, 1, 0, {(ProofV2)}),
      requested |-> {(ProofV2)}], [creator |->
        modelLeaf("a0", 0, TRUE, 1, 1, 0, {(ProofV2)}),
      invitee |->
        modelLeaf("a1", 0, TRUE, 2, 1, 0, { (ProofV2), (FeatureDevices) }),
      requested |-> {(ProofV2)}], [creator |->
        modelLeaf("a0", 0, TRUE, 1, 1, 0, {(ProofV2)}),
      invitee |-> modelLeaf("a1", 0, TRUE, 2, 1, 0, {(ProofV2)}),
      requested |-> {}]
  >>

(*
  @type: (() => Seq({ account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }));
*)
JoinChoices ==
  <<
    (modelLeaf("a0", 1, TRUE, 1, 0, 0, {})), (modelLeaf("a0", 1, TRUE, 1, 1, 0, {(ProofV2)})),
    (modelLeaf("a0", 1, TRUE, 1, 1, 1, { (ProofV2), (ProofV3) })), (modelLeaf("a1",
    1, FALSE, 2, 1, 0, {(ProofV2)})), (modelLeaf("a1", 1, TRUE, 2, 0, 0, {(ProofV2)})),
    (modelLeaf("a1", 1, TRUE, 2, 2, 0, {(ProofV2)})), (modelLeaf("a1", 1, TRUE, 2,
    3, 0, {(ProofV2)})), (modelLeaf("a1", 1, TRUE, 2, 4, 0, {(ProofV2)})), (modelLeaf("a1",
    1, TRUE, 2, 5, 0, {(ProofV2)})), (modelLeaf("a1", 1, TRUE, 2, 1, 0, { (ProofV2),
      (FeatureDevices) })), (modelLeaf("a1", 1, TRUE, 2, 1, 0, {})), (modelLeaf("a1",
    1, TRUE, 2, 1, 1, { (ProofV2), (ProofV3) }))
  >>

(*
  @type: (() => Bool);
*)
init ==
  s
      = [group_exists |-> FALSE,
        required |-> {},
        members |-> SetAsFun({}),
        next_leaf |-> 2,
        create_events |-> <<>>,
        join_events |-> <<>>,
        upgrade_events |-> <<>>]

(*
  @type: ((Set(Str)) => Set(Str));
*)
requiredProofComponents(req_167) ==
  { c_165 \in req_167: c_165 \in ProofComponents }

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, Set(Str)) => Bool);
*)
proofPresentOk(l_185, req_185) ==
  \A c_183 \in requiredProofComponents(req_185):
    proofState(l_185, c_183) /= Absent

(*
  @type: (({ account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, Set(Str)) => Bool);
*)
proofValidOk(l_203, req_203) ==
  \A c_201 \in requiredProofComponents(req_203):
    proofState(l_203, c_201) = Valid

(*
  @type: (({ account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, Set(Str)) => Bool);
*)
leafAccepts(l_237, req_237) ==
  l_237["credential_valid"]
    /\ proofPresentOk(l_237, req_237)
    /\ proofValidOk(l_237, req_237)
    /\ capsCover(l_237, req_237)

(*
  @type: (({ account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, Set(Str)) => Bool);
*)
attemptCreate(creator_694, invitee_694, requested_694) ==
  LET (*
    @type: (() => Bool);
  *)
  accepted ==
    leafAccepts(creator_694, requested_694)
      /\ leafAccepts(invitee_694, requested_694)
  IN
  LET (*
    @type: (() => { accepted: Bool, creator: { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, invitee: { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, required: Set(Str) });
  *)
  ev ==
    [creator |-> creator_694,
      invitee |-> invitee_694,
      required |-> requested_694,
      accepted |-> accepted]
  IN
  ~(s["group_exists"])
    /\ s'
      := (IF accepted
      THEN [
        [
          [
            [
              [ s EXCEPT !["group_exists"] = TRUE ] EXCEPT
                !["required"] = requested_694
            ] EXCEPT
              !["members"] =
                SetAsFun({ <<0, creator_694>>, <<1, invitee_694>> })
          ] EXCEPT
            !["next_leaf"] = 2
        ] EXCEPT
          !["create_events"] = Append(s["create_events"], (ev))
      ]
      ELSE [ s EXCEPT !["create_events"] = Append(s["create_events"], (ev)) ])

(*
  @type: (({ account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }) => Bool);
*)
attemptJoin(leaf_771) ==
  LET (*
    @type: (() => Bool);
  *)
  accepted == leafAccepts(leaf_771, s["required"])
  IN
  LET (*@type: (() => Int); *) lid == s["next_leaf"] IN
  LET (*
    @type: (() => { accepted: Bool, leaf: { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, leaf_id: Int, prior_members: (Int -> { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }), required: Set(Str) });
  *)
  ev ==
    [leaf_id |-> lid,
      leaf |-> leaf_771,
      required |-> s["required"],
      prior_members |-> s["members"],
      accepted |-> accepted]
  IN
  s["group_exists"]
    /\ s'
      := (IF accepted
      THEN [
        [
          [
            s EXCEPT
              !["members"] =
                LET (*
                  @type: (() => (Int -> { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }));
                *)
                __quint_var0 == s["members"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var1 == DOMAIN __quint_var0
                IN
                [
                  __quint_var2 \in {(lid)} \union __quint_var1 |->
                    IF __quint_var2 = lid
                    THEN leaf_771
                    ELSE (__quint_var0)[__quint_var2]
                ]
          ] EXCEPT
            !["next_leaf"] = lid + 1
        ] EXCEPT
          !["join_events"] = Append(s["join_events"], (ev))
      ]
      ELSE [
        [ s EXCEPT !["next_leaf"] = lid + 1 ] EXCEPT
          !["join_events"] = Append(s["join_events"], (ev))
      ])

(*
  @type: ((Set(Str)) => Bool);
*)
attemptUpgrade(requested_842) ==
  LET (*
    @type: (() => Bool);
  *)
  accepted ==
    s["required"] \subseteq requested_842
      /\ (\A k_794 \in DOMAIN (s["members"]):
        leafAccepts(s["members"][k_794], requested_842))
  IN
  LET (*
    @type: (() => { accepted: Bool, members_snapshot: (Int -> { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }), old_required: Set(Str), requested: Set(Str) });
  *)
  ev ==
    [old_required |-> s["required"],
      requested |-> requested_842,
      members_snapshot |-> s["members"],
      accepted |-> accepted]
  IN
  s["group_exists"]
    /\ s'
      := (IF accepted
      THEN [
        [ s EXCEPT !["required"] = requested_842 ] EXCEPT
          !["upgrade_events"] = Append(s["upgrade_events"], (ev))
      ]
      ELSE [ s EXCEPT !["upgrade_events"] = Append(s["upgrade_events"], (ev)) ])

(*
  @type: (() => Bool);
*)
randomCreate ==
  \E choiceIdx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var3 == DOMAIN CreateChoices
  IN
  IF __quint_var3 = {}
  THEN {}
  ELSE (__quint_var3 \union {0}) \ {(Len((CreateChoices)))}:
    LET (*
      @type: (() => { creator: { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, invitee: { account: Str, advertised: Set(Str), credential_valid: Bool, device: Int, proof_v2: Int, proof_v3: Int, sig_key: Int }, requested: Set(Str) });
    *)
    choice == (CreateChoices)[(choiceIdx + 1)]
    IN
    attemptCreate((choice)["creator"], (choice)["invitee"], (choice)[
      "requested"
    ])

(*
  @type: (() => Bool);
*)
randomJoin ==
  \E leafIdx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var4 == DOMAIN JoinChoices
  IN
  IF __quint_var4 = {}
  THEN {}
  ELSE (__quint_var4 \union {0}) \ {(Len((JoinChoices)))}:
    attemptJoin((JoinChoices)[(leafIdx + 1)])

(*
  @type: (() => Bool);
*)
randomUpgrade ==
  \E reqIdx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var5 == DOMAIN FeatureChoices
  IN
  IF __quint_var5 = {}
  THEN {}
  ELSE (__quint_var5 \union {0}) \ {(Len((FeatureChoices)))}:
    attemptUpgrade((FeatureChoices)[(reqIdx + 1)])

(*
  @type: (() => Bool);
*)
step == randomCreate \/ randomJoin \/ randomUpgrade

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
