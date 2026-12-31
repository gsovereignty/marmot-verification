------------------------------ MODULE group_setup ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Str);
*)
AccountDevices == "0x800d"

(*
  @type: (() => Str);
*)
AgentQuic == "0x8006"

(*
  @type: (() => Str);
*)
RoutingComponent == "0x8004"

(*
  @type: (() => Str);
*)
ProfileComponent == "0x8001"

(*
  @type: (() => Str);
*)
BlossomImage == "0x8002"

(*
  @type: (() => Str);
*)
AvatarUrl == "0x8007"

(*
  @type: (() => Str);
*)
MessageRetention == "0x8005"

(*
  @type: (() => Str);
*)
EncryptedMediaV2 == "0x800b"

(*
  @type: (() => Str);
*)
AppDataUpdate == "0x0008"

(*
  @type: (() => Str);
*)
Suite0001 == "0x0001"

(*
  @type: (() => Str);
*)
AdminPolicy == "0x8003"

(*
  @type: (() => Str);
*)
SuiteHigh == "0x0002"

(*
  @type: (() => Str);
*)
SuiteTop == "0x0003"

(*
  @type: (() => Set(Str));
*)
SettingSources ==
  { "authenticated_group_state",
    "local_ui_preference",
    "observed_delivery",
    "cached_transport" }

(*
  @type: (() => Str);
*)
AccountProofV2 == "0x8009"

(*
  @type: (() => Str);
*)
AccountProofV3 == "0x8011"

(*
  @type: (() => Str);
*)
LifecycleComponent == "0x800c"

(*
  @type: ((Str, Set(Str)) => { account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) });
*)
okInvitee(account_259, suites_259) ==
  [account |-> account_259,
    suites |-> suites_259,
    features |-> {"feat-basic"},
    advertises_v2 |-> TRUE,
    proof_v2_valid |-> TRUE,
    advertises_v3 |-> TRUE,
    proof_v3_valid |-> TRUE]

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }) => Bool);
*)
hasMediaRule(cfg_1010) == cfg_1010["media_profile"] \/ cfg_1010["include_media"]

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }) => Set(Str));
*)
adminsRule(cfg_1154) ==
  cfg_1154["requested_admins"] \union {cfg_1154["creator_account"]}

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }, Set(Str), Set(Str), Bool) => Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }));
*)
leavesRule(cfg_1193, initialMembers_1193, proofComps_1193, caps_1193) ==
  (LET (*
    @type: ((Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), Str) => Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }));
  *)
  __QUINT_LAMBDA0(acc_1191, acct_1191) ==
    IF acct_1191 \in initialMembers_1193
    THEN Append(acc_1191, [account |-> acct_1191,
      advertised_proofs |-> proofComps_1193,
      valid_proofs |-> proofComps_1193,
      advertises_0008 |-> caps_1193])
    ELSE acc_1191
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA0, <<>>, <<"a0", "a1", "a2">>))

(*
  @type: (() => { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool });
*)
defaultGroup ==
  [id |-> 0,
    extensions |-> {},
    dictionary |-> {},
    app_components |-> {},
    required_proposals |-> {},
    lifecycle_component |-> FALSE,
    lifecycle_state |-> "",
    admin_entry |-> FALSE,
    admins |-> {},
    members |-> {},
    leaves |-> <<>>,
    proof_required |-> {},
    v3_ever |-> FALSE,
    current_profile |-> FALSE,
    member_caps_0008 |-> FALSE,
    kp_caps_0008 |-> FALSE,
    pending_context_change |-> FALSE,
    context_change_count |-> 0]

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }, Str) => Set(Str));
*)
excludedRule(cfg_747, suite_747) ==
  (LET (*
    @type: ((Set(Str), Int) => Set(Str));
  *)
  __QUINT_LAMBDA1(acc_745, i_745) ==
    IF suite_747 \in cfg_747["invitees"][(i_745 + 1)]["suites"]
    THEN acc_745
    ELSE acc_745 \union {cfg_747["invitees"][(i_745 + 1)]["account"]}
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  __quint_var0 == DOMAIN (cfg_747["invitees"])
  IN
  ApaFoldSet(__QUINT_LAMBDA1, {}, (IF __quint_var0 = {}
  THEN {}
  ELSE (__quint_var0 \union {0}) \ {(Len(cfg_747["invitees"]))})))

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }, Set(Str)) => Set(Str));
*)
includedRule(cfg_786, excluded_786) ==
  (LET (*
    @type: ((Set(Str), Int) => Set(Str));
  *)
  __QUINT_LAMBDA2(acc_784, i_784) ==
    IF cfg_786["invitees"][(i_784 + 1)]["account"] \in excluded_786
    THEN acc_784
    ELSE acc_784 \union {cfg_786["invitees"][(i_784 + 1)]["account"]}
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  __quint_var1 == DOMAIN (cfg_786["invitees"])
  IN
  ApaFoldSet(__QUINT_LAMBDA2, {}, (IF __quint_var1 = {}
  THEN {}
  ELSE (__quint_var1 \union {0}) \ {(Len(cfg_786["invitees"]))})))

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }, Set(Str)) => Bool);
*)
featuresOkRule(cfg_830, excluded_830) ==
  cfg_830["required_features"] \subseteq cfg_830["creator_features"]
    /\ (\A i_827 \in LET (*
      @type: (() => Set(Int));
    *)
    __quint_var2 == DOMAIN (cfg_830["invitees"])
    IN
    IF __quint_var2 = {}
    THEN {}
    ELSE (__quint_var2 \union {0}) \ {(Len(cfg_830["invitees"]))}:
      cfg_830["invitees"][(i_827 + 1)]["account"] \in excluded_830
        \/ cfg_830["required_features"]
          \subseteq cfg_830["invitees"][(i_827 + 1)]["features"])

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }, Set(Str)) => Bool);
*)
v3PreferredRule(cfg_878, excluded_878) ==
  (cfg_878["creator_v3_advertises"] /\ cfg_878["creator_v3_proof_valid"])
    /\ (\A i_875 \in LET (*
      @type: (() => Set(Int));
    *)
    __quint_var3 == DOMAIN (cfg_878["invitees"])
    IN
    IF __quint_var3 = {}
    THEN {}
    ELSE (__quint_var3 \union {0}) \ {(Len(cfg_878["invitees"]))}:
      cfg_878["invitees"][(i_875 + 1)]["account"] \in excluded_878
        \/ (cfg_878["invitees"][(i_875 + 1)]["advertises_v3"]
          /\ cfg_878["invitees"][(i_875 + 1)]["proof_v3_valid"]))

VARIABLE
  (*
    @type: { admin_events: Seq({ actor: Str, actor_is_admin: Bool, admins_after: Set(Str), group_id: Int, group_requires_devices: Bool, kind: Str, outcome: Str, reason: Str, settings_changed: Bool }), applied_settings: Seq(Str), creation_events: Seq({ admins: Set(Str), app_components: Set(Str), cfg: { capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }, dictionary: Set(Str), excluded: Set(Str), extensions: Set(Str), founding_kp_suites: Set(Str), group_id: Int, initial_members: Set(Str), kp_caps_0008: Bool, lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, outcome: Str, proof_components: Set(Str), reason: Str, required_proposals: Set(Str), selected_suite: Str }), groups: (Int -> { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool }), reqcap_events: Seq({ actor: Str, actor_is_admin: Bool, applied_context_change: Bool, group_id: Int, outcome: Str, published: Bool, reason: Str, stage: Str }), setting_events: Seq({ accepted: Bool, key: Str, source: Str }), update_events: Seq({ change_id: Int, group_id: Int, outcome: Str, reason: Str }), welcome_events: Seq({ confirmed_link: Bool, has_devices: Bool, outcome: Str }) };
  *)
  s

(*
  @type: (() => Set(Str));
*)
CipherSuites == { (Suite0001), (SuiteHigh), (SuiteTop) }

(*
  @type: ((Str) => Int);
*)
suiteRank(s_64) ==
  IF s_64 = SuiteTop
  THEN 3
  ELSE IF s_64 = SuiteHigh THEN 2 ELSE IF s_64 = Suite0001 THEN 1 ELSE 0

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }) => Set(Str));
*)
imagesRule(cfg_1033) ==
  IF cfg_1033["image_kind"] = "blossom"
  THEN {(BlossomImage)}
  ELSE IF cfg_1033["image_kind"] = "url" THEN {(AvatarUrl)} ELSE {}

(*
  @type: ((Str, Set(Str)) => { account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) });
*)
v3MissingInvitee(account_276, suites_276) ==
  [
    [ (okInvitee(account_276, suites_276)) EXCEPT !["advertises_v3"] = FALSE ] EXCEPT
      !["proof_v3_valid"] = FALSE
  ]

(*
  @type: ((Str, Set(Str)) => { account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) });
*)
invalidV2Invitee(account_296, suites_296) ==
  [
    [
      [
        (okInvitee(account_296, suites_296)) EXCEPT
          !["proof_v2_valid"] = FALSE
      ] EXCEPT
        !["advertises_v3"] = FALSE
    ] EXCEPT
      !["proof_v3_valid"] = FALSE
  ]

(*
  @type: ((Int) => { capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool });
*)
baseConfig(id_366) ==
  [id |-> id_366,
    creator_account |-> "a0",
    required_features |-> {"feat-basic"},
    creator_features |-> {"feat-basic"},
    creator_suites |-> { (Suite0001), (SuiteHigh), (SuiteTop) },
    pinned_suite |-> "",
    device_group |-> FALSE,
    device_group_confirmed_kp |-> TRUE,
    device_group_link_profile |-> TRUE,
    device_group_suite |-> Suite0001,
    invitees |-> <<>>,
    invite_policy |-> "exclude",
    creator_v2_advertises |-> TRUE,
    creator_v2_proof_valid |-> TRUE,
    creator_v3_advertises |-> TRUE,
    creator_v3_proof_valid |-> TRUE,
    creator_supports_devices |-> FALSE,
    creator_leaf_devices |-> FALSE,
    founding_kp_devices |-> FALSE,
    transport_requires_routing |-> FALSE,
    human_profile |-> FALSE,
    image_kind |-> "none",
    disappearing |-> FALSE,
    media_profile |-> FALSE,
    include_media |-> FALSE,
    include_retired |-> FALSE,
    current_profile |-> TRUE,
    capability_0008_ok |-> TRUE,
    requested_admins |-> {"a0"}]

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }, Set(Str)) => Set(Str));
*)
proofComponentsRule(cfg_895, excluded_895) ==
  IF v3PreferredRule(cfg_895, excluded_895)
  THEN {(AccountProofV3)}
  ELSE {(AccountProofV2)}

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }, Set(Str), Set(Str)) => Bool);
*)
proofValidRule(cfg_998, excluded_998, comps_998) ==
  LET (*@type: (() => Bool); *) needV2 == AccountProofV2 \in comps_998 IN
  LET (*@type: (() => Bool); *) needV3 == AccountProofV3 \in comps_998 IN
  LET (*
    @type: (() => Bool);
  *)
  creatorOk ==
    (~needV2
        \/ (cfg_998["creator_v2_advertises"]
          /\ cfg_998["creator_v2_proof_valid"]))
      /\ (~needV3
        \/ (cfg_998["creator_v3_advertises"]
          /\ cfg_998["creator_v3_proof_valid"]))
  IN
  LET (*
    @type: (() => Bool);
  *)
  inviteesOk ==
    \A i_988 \in LET (*
      @type: (() => Set(Int));
    *)
    __quint_var5 == DOMAIN (cfg_998["invitees"])
    IN
    IF __quint_var5 = {}
    THEN {}
    ELSE (__quint_var5 \union {0}) \ {(Len(cfg_998["invitees"]))}:
      cfg_998["invitees"][(i_988 + 1)]["account"] \in excluded_998
        \/ ((~needV2
            \/ (cfg_998["invitees"][(i_988 + 1)]["advertises_v2"]
              /\ cfg_998["invitees"][(i_988 + 1)]["proof_v2_valid"]))
          /\ (~needV3
            \/ (cfg_998["invitees"][(i_988 + 1)]["advertises_v3"]
              /\ cfg_998["invitees"][(i_988 + 1)]["proof_v3_valid"])))
  IN
  creatorOk /\ inviteesOk

(*
  @type: (({ admin_events: Seq({ actor: Str, actor_is_admin: Bool, admins_after: Set(Str), group_id: Int, group_requires_devices: Bool, kind: Str, outcome: Str, reason: Str, settings_changed: Bool }), applied_settings: Seq(Str), creation_events: Seq({ admins: Set(Str), app_components: Set(Str), cfg: { capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }, dictionary: Set(Str), excluded: Set(Str), extensions: Set(Str), founding_kp_suites: Set(Str), group_id: Int, initial_members: Set(Str), kp_caps_0008: Bool, lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, outcome: Str, proof_components: Set(Str), reason: Str, required_proposals: Set(Str), selected_suite: Str }), groups: (Int -> { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool }), reqcap_events: Seq({ actor: Str, actor_is_admin: Bool, applied_context_change: Bool, group_id: Int, outcome: Str, published: Bool, reason: Str, stage: Str }), setting_events: Seq({ accepted: Bool, key: Str, source: Str }), update_events: Seq({ change_id: Int, group_id: Int, outcome: Str, reason: Str }), welcome_events: Seq({ confirmed_link: Bool, has_devices: Bool, outcome: Str }) }, Int) => { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool });
*)
groupAt(st_1252, gid_1252) ==
  IF gid_1252 \in DOMAIN (st_1252["groups"])
  THEN st_1252["groups"][gid_1252]
  ELSE defaultGroup

(*
  @type: (() => Bool);
*)
init ==
  s
      = [creation_events |-> <<>>,
        groups |-> SetAsFun({}),
        update_events |-> <<>>,
        admin_events |-> <<>>,
        reqcap_events |-> <<>>,
        welcome_events |-> <<>>,
        setting_events |-> <<>>,
        applied_settings |-> <<>>]

(*
  @type: ((Bool, Bool) => Bool);
*)
processWelcome(confirmedLink_2275, hasDevices_2275) ==
  LET (*
    @type: (() => Str);
  *)
  outcome ==
    IF confirmedLink_2275 /\ ~hasDevices_2275
    THEN "rejected"
    ELSE IF ~confirmedLink_2275 /\ ~hasDevices_2275
    THEN "accepted_omission_allowed"
    ELSE "accepted"
  IN
  s'
      := [
        s EXCEPT
          !["welcome_events"] =
            Append(s["welcome_events"], [confirmed_link |-> confirmedLink_2275,
              has_devices |-> hasDevices_2275,
              outcome |-> outcome])
      ]

(*
  @type: ((Str, Str, Str) => Bool);
*)
applySetting(source_2327, key_2327, value_2327) ==
  LET (*
    @type: (() => Bool);
  *)
  accepted == source_2327 = "authenticated_group_state"
  IN
  source_2327 \in SettingSources
    /\ key_2327 \in { "disappearing", "media", "admin_policy" }
    /\ s'
      := [
        [
          s EXCEPT
            !["setting_events"] =
              Append(s["setting_events"], [source |-> source_2327,
                key |-> key_2327,
                accepted |-> accepted])
        ] EXCEPT
          !["applied_settings"] =
            IF accepted
            THEN Append(s["applied_settings"], value_2327)
            ELSE s["applied_settings"]
      ]

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }, Set(Str)) => Set(Str));
*)
appComponentsRule(cfg_1097, proofComps_1097) ==
  (((((({ (AdminPolicy), (LifecycleComponent) } \union proofComps_1097)
    \union (IF (cfg_1097["creator_supports_devices"]
        /\ cfg_1097["creator_leaf_devices"])
      /\ cfg_1097["founding_kp_devices"]
    THEN {(AccountDevices)}
    ELSE {}))
    \union (IF cfg_1097["transport_requires_routing"]
    THEN {(RoutingComponent)}
    ELSE {}))
    \union (IF cfg_1097["human_profile"] THEN {(ProfileComponent)} ELSE {}))
    \union imagesRule(cfg_1097))
    \union (IF cfg_1097["disappearing"] THEN {(MessageRetention)} ELSE {}))
    \union (IF hasMediaRule(cfg_1097) THEN {(EncryptedMediaV2)} ELSE {})

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }) => Set(Str));
*)
dictionaryRule(cfg_1140) ==
  (((({ (AdminPolicy), (LifecycleComponent) }
    \union (IF cfg_1140["transport_requires_routing"]
    THEN {(RoutingComponent)}
    ELSE {}))
    \union (IF cfg_1140["human_profile"] THEN {(ProfileComponent)} ELSE {}))
    \union imagesRule(cfg_1140))
    \union (IF cfg_1140["disappearing"] THEN {(MessageRetention)} ELSE {}))
    \union (IF hasMediaRule(cfg_1140) THEN {(EncryptedMediaV2)} ELSE {})

(*
  @type: (() => Seq({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }));
*)
CreationConfigs ==
  <<
    [
      [
        [
          [
            [
              [
                [
                  [
                    [
                      [
                        [
                          (baseConfig(1)) EXCEPT
                            !["invitees"] =
                              <<
                                (okInvitee("a1", { (Suite0001),
                                  (SuiteHigh),
                                  (SuiteTop) })), (okInvitee("a2", { (Suite0001),
                                  (SuiteHigh),
                                  (SuiteTop) }))
                              >>
                        ] EXCEPT
                          !["creator_supports_devices"] = TRUE
                      ] EXCEPT
                        !["creator_leaf_devices"] = TRUE
                    ] EXCEPT
                      !["founding_kp_devices"] = TRUE
                  ] EXCEPT
                    !["transport_requires_routing"] = TRUE
                ] EXCEPT
                  !["human_profile"] = TRUE
              ] EXCEPT
                !["image_kind"] = "blossom"
            ] EXCEPT
              !["disappearing"] = TRUE
          ] EXCEPT
            !["media_profile"] = TRUE
        ] EXCEPT
          !["include_media"] = FALSE
      ] EXCEPT
        !["requested_admins"] = { "a0", "a1" }
    ], [
      [
        [
          [
            [
              (baseConfig(2)) EXCEPT
                !["invitees"] =
                  <<
                    (v3MissingInvitee("a1", {(Suite0001)})), (v3MissingInvitee("a2",
                    {(Suite0001)}))
                  >>
            ] EXCEPT
              !["creator_supports_devices"] = TRUE
          ] EXCEPT
            !["creator_leaf_devices"] = FALSE
        ] EXCEPT
          !["human_profile"] = TRUE
      ] EXCEPT
        !["image_kind"] = "url"
    ], [
      [
        [ (baseConfig(3)) EXCEPT !["creator_supports_devices"] = TRUE ] EXCEPT
          !["creator_leaf_devices"] = TRUE
      ] EXCEPT
        !["founding_kp_devices"] = TRUE
    ], [
      [
        [
          (baseConfig(4)) EXCEPT
            !["invitees"] =
              <<(okInvitee("a1", { (Suite0001), (SuiteHigh), (SuiteTop) }))>>
        ] EXCEPT
          !["pinned_suite"] = SuiteHigh
      ] EXCEPT
        !["human_profile"] = TRUE
    ], [
      [
        [
          [
            [
              (baseConfig(5)) EXCEPT
                !["invitees"] =
                  <<
                    (okInvitee("a1", { (Suite0001), (SuiteHigh), (SuiteTop) }))
                  >>
            ] EXCEPT
              !["device_group"] = TRUE
          ] EXCEPT
            !["device_group_confirmed_kp"] = TRUE
        ] EXCEPT
          !["device_group_link_profile"] = TRUE
      ] EXCEPT
        !["device_group_suite"] = SuiteTop
    ], [
      [
        [
          [
            [
              (baseConfig(6)) EXCEPT
                !["invitees"] =
                  <<
                    (okInvitee("a1", { (Suite0001), (SuiteHigh), (SuiteTop) }))
                  >>
            ] EXCEPT
              !["device_group"] = TRUE
          ] EXCEPT
            !["device_group_confirmed_kp"] = TRUE
        ] EXCEPT
          !["device_group_link_profile"] = FALSE
      ] EXCEPT
        !["device_group_suite"] = SuiteTop
    ], [
      [
        (baseConfig(7)) EXCEPT
          !["invitees"] =
            <<(okInvitee("a1", { (Suite0001), (SuiteHigh), (SuiteTop) }))>>
      ] EXCEPT
        !["required_features"] = {"feat-missing"}
    ], [
      [
        (baseConfig(8)) EXCEPT
          !["invitees"] =
            <<
              (okInvitee("a1", { (Suite0001), (SuiteHigh) })), (okInvitee("a2", {(SuiteTop)}))
            >>
      ] EXCEPT
        !["invite_policy"] = "exclude"
    ], [
      [
        (baseConfig(9)) EXCEPT
          !["invitees"] =
            <<
              (okInvitee("a1", { (Suite0001), (SuiteHigh) })), (okInvitee("a2", {(SuiteTop)}))
            >>
      ] EXCEPT
        !["invite_policy"] = "reject"
    ], [
      [
        [
          (baseConfig(10)) EXCEPT
            !["invitees"] =
              <<(okInvitee("a1", { (Suite0001), (SuiteHigh), (SuiteTop) }))>>
        ] EXCEPT
          !["media_profile"] = FALSE
      ] EXCEPT
        !["include_media"] = FALSE
    ], [
      [
        (baseConfig(11)) EXCEPT
          !["invitees"] =
            <<(okInvitee("a1", { (Suite0001), (SuiteHigh), (SuiteTop) }))>>
      ] EXCEPT
        !["include_retired"] = TRUE
    ], [
      [
        [
          (baseConfig(12)) EXCEPT
            !["invitees"] =
              <<
                (invalidV2Invitee("a1", { (Suite0001), (SuiteHigh), (SuiteTop) }))
              >>
        ] EXCEPT
          !["creator_v3_advertises"] = FALSE
      ] EXCEPT
        !["creator_v3_proof_valid"] = FALSE
    ], [
      [
        [
          (baseConfig(13)) EXCEPT
            !["invitees"] =
              <<(okInvitee("a1", { (Suite0001), (SuiteHigh), (SuiteTop) }))>>
        ] EXCEPT
          !["current_profile"] = TRUE
      ] EXCEPT
        !["capability_0008_ok"] = FALSE
    ]
  >>

(*
  @type: (({ capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }) => Str);
*)
selectedSuiteRule(cfg_709) ==
  IF cfg_709["device_group"]
  THEN cfg_709["device_group_suite"]
  ELSE IF cfg_709["pinned_suite"] /= ""
  THEN cfg_709["pinned_suite"]
  ELSE IF Len(cfg_709["invitees"]) = 0
  THEN Suite0001
  ELSE LET (*
    @type: (() => Set(Str));
  *)
  covering ==
    {
      su_682 \in CipherSuites:
        su_682 \in cfg_709["creator_suites"]
          /\ (\A i_679 \in LET (*
            @type: (() => Set(Int));
          *)
          __quint_var4 == DOMAIN (cfg_709["invitees"])
          IN
          IF __quint_var4 = {}
          THEN {}
          ELSE (__quint_var4 \union {0}) \ {(Len(cfg_709["invitees"]))}:
            su_682 \in cfg_709["invitees"][(i_679 + 1)]["suites"])
    }
  IN
  IF Cardinality((covering)) = 0
  THEN Suite0001
  ELSE (LET (*
    @type: ((Str, Str) => Str);
  *)
  __QUINT_LAMBDA3(acc_702, su_702) ==
    IF suiteRank(su_702) > suiteRank(acc_702) THEN su_702 ELSE acc_702
  IN
  ApaFoldSet(__QUINT_LAMBDA3, (Suite0001), (covering)))

(*
  @type: ((Int, Int) => Bool);
*)
attemptAppComponentsUpdate(gid_1833, changeId_1833) ==
  LET (*
    @type: (() => { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool });
  *)
  g == groupAt(s, gid_1833)
  IN
  LET (*
    @type: (() => Str);
  *)
  outcome ==
    IF changeId_1833 = 1
    THEN "rejected"
    ELSE IF changeId_1833 = 2
    THEN "rejected"
    ELSE IF changeId_1833 = 3
    THEN "rejected"
    ELSE IF changeId_1833 = 4 THEN "rejected" ELSE "accepted"
  IN
  LET (*
    @type: (() => Str);
  *)
  reason ==
    IF changeId_1833 = 1
    THEN "drop_v3"
    ELSE IF changeId_1833 = 2
    THEN "no_account_proof"
    ELSE IF changeId_1833 = 3
    THEN "no_admin_policy"
    ELSE IF changeId_1833 = 4 THEN "member_proof_invalid" ELSE ""
  IN
  LET (*
    @type: (() => { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool });
  *)
  updated ==
    IF changeId_1833 = 1
    THEN [
      (g) EXCEPT
        !["app_components"] = (g)["app_components"] \ {(AccountProofV3)}
    ]
    ELSE IF changeId_1833 = 2
    THEN [
      (g) EXCEPT
        !["app_components"] =
          (g)["app_components"] \ { (AccountProofV2), (AccountProofV3) }
    ]
    ELSE IF changeId_1833 = 3
    THEN [
      [
        [
          (g) EXCEPT
            !["app_components"] = (g)["app_components"] \ {(AdminPolicy)}
        ] EXCEPT
          !["dictionary"] = (g)["dictionary"] \ {(AdminPolicy)}
      ] EXCEPT
        !["admin_entry"] = FALSE
    ]
    ELSE IF changeId_1833 = 4
    THEN [
      (g) EXCEPT
        !["leaves"] =
          (LET (*
            @type: ((Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), Int) => Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }));
          *)
          __QUINT_LAMBDA4(acc_1754, i_1754) ==
            IF i_1754 = 0
            THEN Append(acc_1754, [account |->
                (g)["leaves"][(i_1754 + 1)]["account"],
              advertised_proofs |->
                (g)["leaves"][(i_1754 + 1)]["advertised_proofs"],
              valid_proofs |-> {},
              advertises_0008 |-> (g)["leaves"][(i_1754 + 1)]["advertises_0008"]])
            ELSE Append(acc_1754, (g)["leaves"][(i_1754 + 1)])
          IN
          LET (*
            @type: (() => Set(Int));
          *)
          __quint_var6 == DOMAIN ((g)["leaves"])
          IN
          ApaFoldSet(__QUINT_LAMBDA4, <<>>, (IF __quint_var6 = {}
          THEN {}
          ELSE (__quint_var6 \union {0}) \ {(Len((g)["leaves"]))})))
    ]
    ELSE [
      [
        (g) EXCEPT
          !["app_components"] =
            (g)["app_components"] \union {(MessageRetention)}
      ] EXCEPT
        !["dictionary"] = (g)["dictionary"] \union {(MessageRetention)}
    ]
  IN
  LET (*
    @type: (() => { change_id: Int, group_id: Int, outcome: Str, reason: Str });
  *)
  event ==
    [group_id |-> gid_1833,
      change_id |-> changeId_1833,
      outcome |-> outcome,
      reason |-> reason]
  IN
  gid_1833 \in DOMAIN (s["groups"])
    /\ changeId_1833 \in { 1, 2, 3, 4, 5 }
    /\ s'
      := [
        [ s EXCEPT !["update_events"] = Append(s["update_events"], (event)) ] EXCEPT
          !["groups"] =
            LET (*
              @type: (() => (Int -> { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool }));
            *)
            __quint_var7 == s["groups"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var8 == DOMAIN __quint_var7
            IN
            [
              __quint_var9 \in {gid_1833} \union __quint_var8 |->
                IF __quint_var9 = gid_1833
                THEN IF outcome = "accepted" THEN updated ELSE g
                ELSE (__quint_var7)[__quint_var9]
            ]
      ]

(*
  @type: ((Int, Str, Str) => Bool);
*)
attemptAdminUpdate(gid_2050, kind_2050, actor_2050) ==
  LET (*
    @type: (() => { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool });
  *)
  g == groupAt(s, gid_2050)
  IN
  LET (*@type: (() => Bool); *) isAdmin == actor_2050 \in (g)["admins"] IN
  LET (*@type: (() => Set(Str)); *) remaining == (g)["admins"] \ {actor_2050} IN
  LET (*
    @type: (() => Str);
  *)
  outcome ==
    IF kind_2050 = "component_setting_update"
    THEN IF isAdmin THEN "accepted" ELSE "rejected"
    ELSE IF kind_2050 = "self_update"
    THEN "accepted"
    ELSE IF kind_2050 = "self_remove_only"
    THEN IF isAdmin THEN "rejected" ELSE "accepted"
    ELSE IF kind_2050 = "same_account_device"
    THEN IF AccountDevices \in (g)["app_components"]
    THEN "accepted"
    ELSE IF isAdmin THEN "accepted" ELSE "rejected"
    ELSE IF kind_2050 = "admin_policy_step_down"
      \/ kind_2050 = "admin_step_down"
    THEN IF ~isAdmin
    THEN "rejected"
    ELSE IF Cardinality((remaining)) = 0 THEN "rejected" ELSE "accepted"
    ELSE "rejected"
  IN
  LET (*
    @type: (() => Str);
  *)
  reason ==
    IF outcome = "accepted"
    THEN ""
    ELSE IF ((kind_2050 = "component_setting_update"
          \/ kind_2050 = "same_account_device")
        \/ kind_2050 = "admin_step_down")
      \/ kind_2050 = "admin_policy_step_down"
    THEN IF ~isAdmin THEN "admin_required" ELSE "no_active_admin"
    ELSE IF kind_2050 = "self_remove_only"
    THEN "admin_must_step_down"
    ELSE "invalid_kind"
  IN
  LET (*
    @type: (() => Bool);
  *)
  settingsChanged ==
    kind_2050 = "component_setting_update" /\ outcome = "accepted"
  IN
  LET (*
    @type: (() => Set(Str));
  *)
  adminsAfter ==
    IF kind_2050 = "admin_policy_step_down" \/ kind_2050 = "admin_step_down"
    THEN remaining
    ELSE (g)["admins"]
  IN
  LET (*
    @type: (() => { actor: Str, actor_is_admin: Bool, admins_after: Set(Str), group_id: Int, group_requires_devices: Bool, kind: Str, outcome: Str, reason: Str, settings_changed: Bool });
  *)
  event ==
    [kind |-> kind_2050,
      group_id |-> gid_2050,
      actor |-> actor_2050,
      actor_is_admin |-> isAdmin,
      settings_changed |-> settingsChanged,
      group_requires_devices |-> AccountDevices \in (g)["app_components"],
      outcome |-> outcome,
      reason |-> reason,
      admins_after |-> adminsAfter]
  IN
  gid_2050 \in DOMAIN (s["groups"])
    /\ kind_2050
      \in { "component_setting_update",
        "self_update",
        "self_remove_only",
        "same_account_device",
        "admin_policy_step_down",
        "admin_step_down" }
    /\ actor_2050 \in (g)["members"]
    /\ s'
      := [
        [ s EXCEPT !["admin_events"] = Append(s["admin_events"], (event)) ] EXCEPT
          !["groups"] =
            LET (*
              @type: (() => (Int -> { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool }));
            *)
            __quint_var10 == s["groups"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var11 == DOMAIN __quint_var10
            IN
            [
              __quint_var12 \in {gid_2050} \union __quint_var11 |->
                IF __quint_var12 = gid_2050
                THEN IF outcome = "accepted"
                THEN [ (g) EXCEPT !["admins"] = adminsAfter ]
                ELSE g
                ELSE (__quint_var10)[__quint_var12]
            ]
      ]

(*
  @type: ((Int, Str, Str, Bool) => Bool);
*)
attemptReqCapStage(gid_2235, stage_2235, actor_2235, published_2235) ==
  LET (*
    @type: (() => { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool });
  *)
  g == groupAt(s, gid_2235)
  IN
  LET (*@type: (() => Bool); *) isAdmin == actor_2235 \in (g)["admins"] IN
  LET (*
    @type: (() => Str);
  *)
  outcome ==
    IF stage_2235 = "proposal"
    THEN IF isAdmin THEN "accepted" ELSE "rejected"
    ELSE IF stage_2235 = "commit"
    THEN IF isAdmin THEN "accepted" ELSE "rejected"
    ELSE IF stage_2235 = "apply"
    THEN IF (g)["pending_context_change"] /\ published_2235
    THEN "accepted"
    ELSE "rejected"
    ELSE "rejected"
  IN
  LET (*
    @type: (() => Str);
  *)
  reason ==
    IF stage_2235 = "proposal" \/ stage_2235 = "commit"
    THEN IF isAdmin THEN "" ELSE "admin_required"
    ELSE IF stage_2235 = "apply"
    THEN IF ~((g)["pending_context_change"])
    THEN "no_pending_change"
    ELSE IF ~published_2235 THEN "publication_pending" ELSE ""
    ELSE "invalid_stage"
  IN
  LET (*
    @type: (() => Bool);
  *)
  applied == stage_2235 = "apply" /\ outcome = "accepted"
  IN
  LET (*
    @type: (() => { actor: Str, actor_is_admin: Bool, applied_context_change: Bool, group_id: Int, outcome: Str, published: Bool, reason: Str, stage: Str });
  *)
  event ==
    [group_id |-> gid_2235,
      stage |-> stage_2235,
      actor |-> actor_2235,
      actor_is_admin |-> isAdmin,
      published |-> published_2235,
      outcome |-> outcome,
      reason |-> reason,
      applied_context_change |-> applied]
  IN
  LET (*
    @type: (() => { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool });
  *)
  updated ==
    IF stage_2235 = "commit" /\ outcome = "accepted"
    THEN [ (g) EXCEPT !["pending_context_change"] = TRUE ]
    ELSE IF applied
    THEN [
      [
        [ (g) EXCEPT !["pending_context_change"] = FALSE ] EXCEPT
          !["context_change_count"] = (g)["context_change_count"] + 1
      ] EXCEPT
        !["required_proposals"] = (g)["required_proposals"] \union {"0x0009"}
    ]
    ELSE g
  IN
  gid_2235 \in DOMAIN (s["groups"])
    /\ stage_2235 \in { "proposal", "commit", "apply" }
    /\ actor_2235 \in (g)["members"]
    /\ s'
      := [
        [ s EXCEPT !["reqcap_events"] = Append(s["reqcap_events"], (event)) ] EXCEPT
          !["groups"] =
            LET (*
              @type: (() => (Int -> { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool }));
            *)
            __quint_var13 == s["groups"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var14 == DOMAIN __quint_var13
            IN
            [
              __quint_var15 \in {gid_2235} \union __quint_var14 |->
                IF __quint_var15 = gid_2235
                THEN updated
                ELSE (__quint_var13)[__quint_var15]
            ]
      ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: ((Int) => Bool);
*)
createGroup(cfgIndex_1599) ==
  LET (*
    @type: (() => { capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool });
  *)
  cfg == (CreationConfigs)[(cfgIndex_1599 + 1)]
  IN
  LET (*@type: (() => Str); *) suite == selectedSuiteRule((cfg)) IN
  LET (*@type: (() => Set(Str)); *) excluded == excludedRule((cfg), (suite)) IN
  LET (*
    @type: (() => Set(Str));
  *)
  initialMembers ==
    includedRule((cfg), (excluded)) \union {(cfg)["creator_account"]}
  IN
  LET (*
    @type: (() => Set(Str));
  *)
  proofComps == proofComponentsRule((cfg), (excluded))
  IN
  LET (*@type: (() => Set(Str)); *) admins0 == adminsRule((cfg)) IN
  LET (*
    @type: (() => Str);
  *)
  reason ==
    IF (cfg)["include_retired"]
    THEN "retired_component"
    ELSE IF (cfg)["device_group"]
      /\ ~((cfg)["device_group_confirmed_kp"]
        /\ (cfg)["device_group_link_profile"])
    THEN "device_group_profile"
    ELSE IF ~(suite \in CipherSuites) \/ ~(suite \in (cfg)["creator_suites"])
    THEN "suite_unavailable"
    ELSE IF (cfg)["invite_policy"] = "reject" /\ Cardinality((excluded)) > 0
    THEN "incompatible_invitee"
    ELSE IF ~(featuresOkRule((cfg), (excluded)))
    THEN "feature_unsupported"
    ELSE IF ~(proofValidRule((cfg), (excluded), (proofComps)))
    THEN "proof_invalid"
    ELSE IF (cfg)["current_profile"] /\ ~((cfg)["capability_0008_ok"])
    THEN "missing_app_data_update"
    ELSE IF Cardinality((admins0)) = 0 \/ ~(admins0 \subseteq initialMembers)
    THEN "admin_not_member"
    ELSE ""
  IN
  LET (*@type: (() => Bool); *) accepted == reason = "" IN
  LET (*@type: (() => Bool); *) lcComp == TRUE IN
  LET (*@type: (() => Str); *) lcState == "active" IN
  LET (*
    @type: (() => Bool);
  *)
  caps == (cfg)["current_profile"] /\ (cfg)["capability_0008_ok"]
  IN
  LET (*
    @type: (() => Set(Str));
  *)
  comps ==
    IF (cfg)["include_retired"]
    THEN appComponentsRule((cfg), (proofComps)) \union {(AgentQuic)}
    ELSE appComponentsRule((cfg), (proofComps))
  IN
  LET (*@type: (() => Set(Str)); *) dict == dictionaryRule((cfg)) IN
  LET (*
    @type: (() => Set(Str));
  *)
  extensions == { "required_capabilities", "app_data_dictionary" }
  IN
  LET (*
    @type: (() => Set(Str));
  *)
  proposals == IF (cfg)["current_profile"] THEN {(AppDataUpdate)} ELSE {}
  IN
  LET (*
    @type: (() => { admins: Set(Str), app_components: Set(Str), cfg: { capability_0008_ok: Bool, creator_account: Str, creator_features: Set(Str), creator_leaf_devices: Bool, creator_suites: Set(Str), creator_supports_devices: Bool, creator_v2_advertises: Bool, creator_v2_proof_valid: Bool, creator_v3_advertises: Bool, creator_v3_proof_valid: Bool, current_profile: Bool, device_group: Bool, device_group_confirmed_kp: Bool, device_group_link_profile: Bool, device_group_suite: Str, disappearing: Bool, founding_kp_devices: Bool, human_profile: Bool, id: Int, image_kind: Str, include_media: Bool, include_retired: Bool, invite_policy: Str, invitees: Seq({ account: Str, advertises_v2: Bool, advertises_v3: Bool, features: Set(Str), proof_v2_valid: Bool, proof_v3_valid: Bool, suites: Set(Str) }), media_profile: Bool, pinned_suite: Str, requested_admins: Set(Str), required_features: Set(Str), transport_requires_routing: Bool }, dictionary: Set(Str), excluded: Set(Str), extensions: Set(Str), founding_kp_suites: Set(Str), group_id: Int, initial_members: Set(Str), kp_caps_0008: Bool, lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, outcome: Str, proof_components: Set(Str), reason: Str, required_proposals: Set(Str), selected_suite: Str });
  *)
  event ==
    [cfg |-> cfg,
      outcome |-> IF accepted THEN "accepted" ELSE "rejected",
      reason |-> reason,
      selected_suite |-> suite,
      excluded |-> excluded,
      founding_kp_suites |-> IF accepted THEN {(suite)} ELSE {},
      initial_members |-> initialMembers,
      proof_components |-> proofComps,
      app_components |-> comps,
      dictionary |-> dict,
      extensions |-> extensions,
      required_proposals |-> proposals,
      lifecycle_component |-> lcComp,
      lifecycle_state |-> lcState,
      admins |-> admins0,
      member_caps_0008 |-> caps,
      kp_caps_0008 |-> caps,
      group_id |-> IF accepted THEN (cfg)["id"] ELSE 0]
  IN
  LET (*
    @type: (() => { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool });
  *)
  group ==
    [id |-> (cfg)["id"],
      extensions |-> extensions,
      dictionary |-> dict,
      app_components |-> comps,
      required_proposals |-> proposals,
      lifecycle_component |-> lcComp,
      lifecycle_state |-> lcState,
      admin_entry |-> AdminPolicy \in dict,
      admins |-> admins0,
      members |-> initialMembers,
      leaves |-> leavesRule((cfg), (initialMembers), (proofComps), (caps)),
      proof_required |-> proofComps,
      v3_ever |-> AccountProofV3 \in proofComps,
      current_profile |-> (cfg)["current_profile"],
      member_caps_0008 |-> caps,
      kp_caps_0008 |-> caps,
      pending_context_change |-> FALSE,
      context_change_count |-> 0]
  IN
  (cfgIndex_1599 >= 0 /\ cfgIndex_1599 < Len((CreationConfigs)))
    /\ ~(accepted /\ (cfg)["id"] \in DOMAIN (s["groups"]))
    /\ s'
      := (IF accepted
      THEN [
        [
          s EXCEPT
            !["creation_events"] = Append(s["creation_events"], (event))
        ] EXCEPT
          !["groups"] =
            LET (*
              @type: (() => (Int -> { admin_entry: Bool, admins: Set(Str), app_components: Set(Str), context_change_count: Int, current_profile: Bool, dictionary: Set(Str), extensions: Set(Str), id: Int, kp_caps_0008: Bool, leaves: Seq({ account: Str, advertised_proofs: Set(Str), advertises_0008: Bool, valid_proofs: Set(Str) }), lifecycle_component: Bool, lifecycle_state: Str, member_caps_0008: Bool, members: Set(Str), pending_context_change: Bool, proof_required: Set(Str), required_proposals: Set(Str), v3_ever: Bool }));
            *)
            __quint_var16 == s["groups"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var17 == DOMAIN __quint_var16
            IN
            [
              __quint_var18 \in {(cfg)["id"]} \union __quint_var17 |->
                IF __quint_var18 = (cfg)["id"]
                THEN group
                ELSE (__quint_var16)[__quint_var18]
            ]
      ]
      ELSE [
        s EXCEPT
          !["creation_events"] = Append(s["creation_events"], (event))
      ])

(*
  @type: (() => Bool);
*)
step ==
  \E cfgIndex \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var19 == DOMAIN CreationConfigs
  IN
  IF __quint_var19 = {}
  THEN {}
  ELSE (__quint_var19 \union {0}) \ {(Len((CreationConfigs)))}:
    \E gid \in DOMAIN (s["groups"]) \union {0}:
      \E changeId \in { 1, 2, 3, 4, 5 }:
        \E kind \in { "component_setting_update",
          "self_update",
          "self_remove_only",
          "same_account_device",
          "admin_policy_step_down",
          "admin_step_down" }:
          \E actor \in { "a0", "a1", "a2" }:
            \E stage \in { "proposal", "commit", "apply" }:
              \E published \in { TRUE, FALSE }:
                \E confirmed \in { TRUE, FALSE }:
                  \E hasDevices \in { TRUE, FALSE }:
                    \E source \in SettingSources:
                      \E key \in { "disappearing", "media", "admin_policy" }:
                        \E value \in { "on", "off" }:
                          createGroup(cfgIndex)
                            \/ attemptAppComponentsUpdate(gid, changeId)
                            \/ attemptAdminUpdate(gid, kind, actor)
                            \/ attemptReqCapStage(gid, stage, actor, published)
                            \/ processWelcome(confirmed, hasDevices)
                            \/ applySetting(source, key, value)

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
