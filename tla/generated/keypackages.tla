------------------------------ MODULE keypackages ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Str);
*)
FeatureDevices == "0x800d"

(*
  @type: (() => Int);
*)
MaxLifetime == 7261200

(*
  @type: (() => Int);
*)
PublishTarget == 2595600

(*
  @type: (() => Int);
*)
FreshWindow == 2592000

(*
  @type: (() => Seq({ init_key_before: Bool, last_resort: Bool, not_after: Int, now: Int, replacement_confirmed_at: Int, welcome_success: Bool }));
*)
WelcomeChoices ==
  <<
    [welcome_success |-> TRUE,
      last_resort |-> FALSE,
      replacement_confirmed_at |-> 1000000,
      not_after |-> 2000000,
      now |-> 1000100,
      init_key_before |-> TRUE], [welcome_success |-> TRUE,
      last_resort |-> TRUE,
      replacement_confirmed_at |-> 1000000,
      not_after |-> 2000000,
      now |-> 1000100,
      init_key_before |-> TRUE], [welcome_success |-> TRUE,
      last_resort |-> TRUE,
      replacement_confirmed_at |-> 1000000,
      not_after |-> 2000000,
      now |-> 1086400,
      init_key_before |-> TRUE], [welcome_success |-> TRUE,
      last_resort |-> TRUE,
      replacement_confirmed_at |-> 1000000,
      not_after |-> 1050000,
      now |-> 1050000,
      init_key_before |-> TRUE], [welcome_success |-> FALSE,
      last_resort |-> FALSE,
      replacement_confirmed_at |-> 1000000,
      not_after |-> 2000000,
      now |-> 1000100,
      init_key_before |-> TRUE]
  >>

(*
  @type: (() => Seq({ confirmed_at: Int, consumed: Bool, not_after: Int, now: Int }));
*)
SupersededChoices ==
  <<
    [consumed |-> FALSE,
      confirmed_at |-> 1000000,
      not_after |-> 2000000,
      now |-> 1000100], [consumed |-> FALSE,
      confirmed_at |-> 1000000,
      not_after |-> 2000000,
      now |-> 1086400], [consumed |-> FALSE,
      confirmed_at |-> 1000000,
      not_after |-> 1050000,
      now |-> 1050000], [consumed |-> TRUE,
      confirmed_at |-> 1000000,
      not_after |-> 2000000,
      now |-> 1000100]
  >>

(*
  @type: (() => Seq({ grace_end: Int, not_after: Int, policy_extends: Bool }));
*)
RetentionChoices ==
  <<
    [grace_end |-> 1086400, not_after |-> 2000000, policy_extends |-> FALSE], [grace_end |->
        1086400,
      not_after |-> 2000000,
      policy_extends |-> TRUE], [grace_end |-> 1086400,
      not_after |-> 1050000,
      policy_extends |-> TRUE]
  >>

(*
  @type: (() => Seq({ deletion_requested: Bool, still_accepting: Bool }));
*)
EarlyDeleteChoices ==
  <<
    [still_accepting |-> FALSE, deletion_requested |-> TRUE], [still_accepting |->
        FALSE,
      deletion_requested |-> FALSE], [still_accepting |-> TRUE,
      deletion_requested |-> TRUE], [still_accepting |-> TRUE,
      deletion_requested |-> FALSE]
  >>

(*
  @type: (() => Seq({ choose_delete: Bool, present_before: Bool }));
*)
SignedOutKeyChoices ==
  <<
    [choose_delete |-> TRUE, present_before |-> TRUE], [choose_delete |-> FALSE,
      present_before |-> TRUE], [choose_delete |-> TRUE,
      present_before |-> FALSE]
  >>

(*
  @type: (() => Int);
*)
ReplacementGrace == 86400

(*
  @type: (() => Seq({ max_other_time: Int, own_slot: Bool }));
*)
DeleteAheadChoices ==
  <<
    [own_slot |-> TRUE, max_other_time |-> 300], [own_slot |-> FALSE,
      max_other_time |-> 300]
  >>

(*
  @type: (() => Seq({ before: (Int -> Int), delete_time: Int, primary_republished: Bool, whole_slot_deleted: Bool }));
*)
PrimaryRepublishChoices ==
  <<
    [whole_slot_deleted |-> TRUE,
      primary_republished |-> TRUE,
      delete_time |-> 300,
      before |-> SetAsFun({ <<1, 100>>, <<32, 200>> })], [whole_slot_deleted |->
        FALSE,
      primary_republished |-> TRUE,
      delete_time |-> 300,
      before |-> SetAsFun({<<1, 100>>})], [whole_slot_deleted |-> TRUE,
      primary_republished |-> TRUE,
      delete_time |-> 300,
      before |-> SetAsFun({<<32, 200>>})]
  >>

(*
  @type: (() => Seq({ foreign_slots: Set(Int), own_slots: Set(Int) }));
*)
SignOutSlotsChoices ==
  <<
    [own_slots |-> { 1, 32 }, foreign_slots |-> {2}], [own_slots |-> {1},
      foreign_slots |-> { 2, 32 }], [own_slots |-> {}, foreign_slots |-> {2}]
  >>

(*
  @type: (() => Int);
*)
classical == 1

(*
  @type: (() => Int);
*)
MaxSelectedPerAccount == 20

(*
  @type: (() => Set(Str));
*)
RefreshTriggers ==
  { "welcome_consumed", "capabilities_changed", "weekly", "before_not_after" }

(*
  @type: (() => Int);
*)
pq == 32

(*
  @type: (() => Str);
*)
ProofV2 == "0x8009"

(*
  @type: (() => Str);
*)
ProofV3 == "0x8011"

(*
  @type: ((Int, Int) => Int);
*)
minInt(a_342, b_342) == IF a_342 < b_342 THEN a_342 ELSE b_342

(*
  @type: ((Int, Int, Bool) => Bool);
*)
ownerAllows(device_356, slotOwner_356, featureAllows_356) ==
  slotOwner_356 = device_356 \/ featureAllows_356

(*
  @type: ((Bool, Bool, Bool, Bool, Bool, Bool, Bool) => Bool);
*)
proofRuleOk(v2p_387, v2v_387, v2b_387, v3p_387, v3v_387, v3b_387, v3c_387) ==
  ((v2p_387 /\ v2v_387) /\ v2b_387)
    /\ (~v3c_387 \/ ((v3p_387 /\ v3v_387) /\ v3b_387))

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int }) => Bool);
*)
pubLastResortOk(p_448) ==
  ~(p_448["outer_last_resort_entry"]) \/ p_448["last_resort"]

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }) => Bool);
*)
candLastResortOk(c_664) ==
  ~(c_664["outer_last_resort_entry"]) \/ c_664["last_resort"]

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }, Set(Str), Int) => Bool);
*)
candCompatible(c_717, req_717, suite_717) ==
  c_717["suite"] = suite_717 /\ req_717 \subseteq c_717["advertised_components"]

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }, { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }) => Bool);
*)
outranks(a_830, b_830) ==
  IF a_830["last_resort"] /= b_830["last_resort"]
  THEN ~(a_830["last_resort"])
  ELSE IF a_830["publication_time"] /= b_830["publication_time"]
  THEN a_830["publication_time"] > b_830["publication_time"]
  ELSE a_830["id"] < b_830["id"]

VARIABLE
  (*
    @type: { account_devices: (Int -> Set(Int)), add_events: Seq({ accepted: Bool, candidate: { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }, required: Set(Str), selection_time: Int, suite: Int, would_exclude: Bool }), cap_events: Seq({ replacement_advertised: Set(Str), replacement_published: Bool, supported_after: Set(Str), supported_before: Set(Str) }), delete_ahead_events: Seq({ delete_requested: Bool, input: { max_other_time: Int, own_slot: Bool }, new_time: Int, published: Bool }), device_events: Seq({ accepted: Bool, account: Int, device: Int, prior_devices: Set(Int) }), early_events: Seq({ deleted: Bool, input: { deletion_requested: Bool, still_accepting: Bool }, permitted: Bool }), empty_slot_events: Seq({ input: { read_empty: Bool, slot_suite: Int }, is_latest_again: Bool, kp_suite: Int, published: Bool }), group_state_count: Int, monitor_events: Seq({ input: { max_other_time: Int, serves_other: Bool, slot_suite: Int }, kp_suite: Int, new_time: Int, published: Bool }), primary_republish_events: Seq({ after: (Int -> Int), input: { before: (Int -> Int), delete_time: Int, primary_republished: Bool, whole_slot_deleted: Bool } }), publish_events: Seq({ accepted: Bool, publication: { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int } }), refresh_events: Seq({ kp_suite: Int, published: Bool, slot_active: Bool, slot_suite: Int, trigger: Str }), retention_events: Seq({ bound: Int, effective_deadline: Int, input: { grace_end: Int, not_after: Int, policy_extends: Bool } }), selection_events: Seq({ effective_required: Set(Str), group_state_after: Int, group_state_before: Int, scenario: { account: Int, candidates: (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), creator_required: Set(Str), founding: Bool, group_required: Set(Str), group_suite: Int, selection_time: Int }, selected: Set(Int) }), signout_key_events: Seq({ accepts_welcomes_after: Bool, deleted_at_once: Bool, early_deletion_allowed: Bool, input: { choose_delete: Bool, present_before: Bool }, present_after: Bool, signed_out: Bool }), signout_slot_events: Seq({ deleted_slots: Set(Int), deletion_method: Str, input: { foreign_slots: Set(Int), own_slots: Set(Int) } }), slot_events: Seq({ accepted: Bool, device: Int, feature_allows_foreign: Bool, op: Str, slot_owner: Int }), stop_suite_events: Seq({ input: { in_device_group: Bool, remaining_signed_in: Bool, stopped_suite: Int }, leaf_updated: Bool, primary_caps_omit: Bool, secondary_deleted: Bool }), superseded_events: Seq({ input: { confirmed_at: Int, consumed: Bool, not_after: Int, now: Int }, keep_window: Int, retained: Bool }), welcome_events: Seq({ init_key_after: Bool, input: { init_key_before: Bool, last_resort: Bool, not_after: Int, now: Int, replacement_confirmed_at: Int, welcome_success: Bool }, replacement_published: Bool, rotated: Bool }) };
  *)
  s

(*
  @type: ((Int, Int, Int, Int, Int) => { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool });
*)
mkCand(id_1199, account_1199, logical_1199, suite_1199, pubTime_1199) ==
  [id |-> id_1199,
    account |-> account_1199,
    logical_device |-> logical_1199,
    suite |-> suite_1199,
    slot_kind |-> "primary",
    slot_derived_for |-> classical,
    slot_primary_deleted |-> FALSE,
    transport_deleted |-> FALSE,
    malformed |-> FALSE,
    decoded_valid |-> TRUE,
    credential_valid |-> TRUE,
    v3_capable |-> FALSE,
    proof_v2_present |-> TRUE,
    proof_v2_valid |-> TRUE,
    proof_v2_binds |-> TRUE,
    proof_v3_present |-> FALSE,
    proof_v3_valid |-> FALSE,
    proof_v3_binds |-> FALSE,
    advertised_components |-> {(ProofV2)},
    transport_author_ok |-> TRUE,
    encoding_valid |-> TRUE,
    ref_hint_present |-> FALSE,
    ref_hint_matches |-> TRUE,
    lifetime_present |-> TRUE,
    not_before |-> 1695000000,
    not_after |-> 1702000000,
    publication_time |-> pubTime_1199,
    last_resort |-> FALSE,
    outer_last_resort_entry |-> FALSE]

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }) => { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool });
*)
withFeatures(c_1210) ==
  [ c_1210 EXCEPT !["advertised_components"] = { (ProofV2), (FeatureDevices) } ]

(*
  @type: (() => Seq({ max_other_time: Int, serves_other: Bool, slot_suite: Int }));
*)
MonitorChoices ==
  <<
    [serves_other |-> TRUE, max_other_time |-> 100, slot_suite |-> classical], [serves_other |->
        TRUE,
      max_other_time |-> 200,
      slot_suite |-> pq], [serves_other |-> FALSE,
      max_other_time |-> 100,
      slot_suite |-> classical]
  >>

(*
  @type: (() => Seq({ read_empty: Bool, slot_suite: Int }));
*)
EmptySlotChoices ==
  <<
    [read_empty |-> TRUE, slot_suite |-> classical], [read_empty |-> TRUE,
      slot_suite |-> pq], [read_empty |-> FALSE, slot_suite |-> classical]
  >>

(*
  @type: (() => Seq({ in_device_group: Bool, remaining_signed_in: Bool, stopped_suite: Int }));
*)
StopSuiteChoices ==
  <<
    [remaining_signed_in |-> TRUE,
      stopped_suite |-> pq,
      in_device_group |-> TRUE], [remaining_signed_in |-> TRUE,
      stopped_suite |-> pq,
      in_device_group |-> FALSE], [remaining_signed_in |-> FALSE,
      stopped_suite |-> pq,
      in_device_group |-> TRUE]
  >>

(*
  @type: (() => Set(Int));
*)
AllSuites == { (classical), (pq) }

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int }) => Bool);
*)
pubAdvertiseOk(p_435) ==
  ProofV2 \in p_435["advertised_components"]
    /\ (~(p_435["v3_capable"]) \/ ProofV3 \in p_435["advertised_components"])

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int }) => Bool);
*)
pubLifetimeOk(p_482) ==
  ((p_482["lifetime_present"] /\ p_482["not_before"] <= p_482["validation_time"])
      /\ p_482["validation_time"] <= p_482["not_after"])
    /\ p_482["not_after"] - p_482["not_before"] <= MaxLifetime

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int }) => Bool);
*)
slotRulesOk(p_544) ==
  p_544["slot_kind"] /= "extra_random"
    /\ (IF p_544["slot_kind"] = "primary"
    THEN (p_544["kp_suite"] = classical /\ p_544["slot_suite"] = classical)
      /\ p_544["slot_derived_for"] = classical
    ELSE IF p_544["slot_kind"] = "secondary"
    THEN (p_544["kp_suite"] /= classical
        /\ p_544["slot_derived_for"] = p_544["kp_suite"])
      /\ p_544["slot_suite"] = p_544["kp_suite"]
    ELSE FALSE)

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }) => Bool);
*)
candAdvertiseOk(c_651) ==
  ProofV2 \in c_651["advertised_components"]
    /\ (~(c_651["v3_capable"]) \/ ProofV3 \in c_651["advertised_components"])

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }, Int) => Bool);
*)
candLifetimeOk(c_696, t_696) ==
  ((c_696["lifetime_present"] /\ c_696["not_before"] <= t_696)
      /\ t_696 <= c_696["not_after"])
    /\ c_696["not_after"] - c_696["not_before"] <= MaxLifetime

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }, Int) => Bool);
*)
freshAt(c_850, t_850) ==
  t_850 >= c_850["publication_time"]
    /\ t_850 - c_850["publication_time"] <= FreshWindow

(*
  @type: (() => { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int });
*)
basePub ==
  [account |-> 1,
    device |-> 1,
    slot |-> 1,
    slot_kind |-> "primary",
    slot_suite |-> classical,
    slot_derived_for |-> classical,
    slot_owner |-> 1,
    feature_allows_foreign |-> FALSE,
    kp_suite |-> classical,
    decoded_valid |-> TRUE,
    credential_valid |-> TRUE,
    v3_capable |-> FALSE,
    proof_v2_present |-> TRUE,
    proof_v2_valid |-> TRUE,
    proof_v2_binds |-> TRUE,
    proof_v3_present |-> FALSE,
    proof_v3_valid |-> FALSE,
    proof_v3_binds |-> FALSE,
    advertised_components |-> {(ProofV2)},
    last_resort |-> FALSE,
    outer_last_resort_entry |-> FALSE,
    lifetime_present |-> TRUE,
    not_before |-> 1698000000,
    not_after |-> 1703000000,
    validation_time |-> 1700000000,
    transport_author_ok |-> TRUE,
    encoding_valid |-> TRUE,
    required_caps_ok |-> TRUE,
    ref_hint_present |-> FALSE,
    ref_hint_matches |-> TRUE,
    publication_time |-> 1699999999]

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int }) => Bool);
*)
pubProofOk(p_414) ==
  proofRuleOk(p_414["proof_v2_present"], p_414["proof_v2_valid"], p_414[
    "proof_v2_binds"
  ], p_414["proof_v3_present"], p_414["proof_v3_valid"], p_414["proof_v3_binds"],
  p_414["v3_capable"])

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }) => Bool);
*)
candProofOk(c_630) ==
  proofRuleOk(c_630["proof_v2_present"], c_630["proof_v2_valid"], c_630[
    "proof_v2_binds"
  ], c_630["proof_v3_present"], c_630["proof_v3_valid"], c_630["proof_v3_binds"],
  c_630["v3_capable"])

(*
  @type: ((Set(Int), (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), Int) => Set(Int));
*)
topN(ids_887, cands_887, n_887) ==
  IF Cardinality(ids_887) <= n_887
  THEN ids_887
  ELSE {
    id_884 \in ids_887:
      Cardinality({
        other_879 \in ids_887:
          outranks(cands_887[other_879], cands_887[id_884])
      })
        < n_887
  }

(*
  @type: (() => Bool);
*)
init ==
  s
      = [account_devices |-> SetAsFun({ <<1, {}>>, <<2, {}>> }),
        group_state_count |-> 0,
        device_events |-> <<>>,
        publish_events |-> <<>>,
        slot_events |-> <<>>,
        cap_events |-> <<>>,
        refresh_events |-> <<>>,
        welcome_events |-> <<>>,
        superseded_events |-> <<>>,
        retention_events |-> <<>>,
        early_events |-> <<>>,
        signout_key_events |-> <<>>,
        monitor_events |-> <<>>,
        delete_ahead_events |-> <<>>,
        empty_slot_events |-> <<>>,
        primary_republish_events |-> <<>>,
        signout_slot_events |-> <<>>,
        stop_suite_events |-> <<>>,
        selection_events |-> <<>>,
        add_events |-> <<>>]

(*
  @type: ((Str, Int, Int, Bool) => Bool);
*)
attemptSlotOp(op_2103, device_2103, slotOwner_2103, featureAllows_2103) ==
  LET (*
    @type: (() => Bool);
  *)
  accepted == ownerAllows(device_2103, slotOwner_2103, featureAllows_2103)
  IN
  LET (*
    @type: (() => { accepted: Bool, device: Int, feature_allows_foreign: Bool, op: Str, slot_owner: Int });
  *)
  ev ==
    [op |-> op_2103,
      device |-> device_2103,
      slot_owner |-> slotOwner_2103,
      feature_allows_foreign |-> featureAllows_2103,
      accepted |-> accepted]
  IN
  s' := [ s EXCEPT !["slot_events"] = Append(s["slot_events"], (ev)) ]

(*
  @type: ((Set(Str), Set(Str)) => Bool);
*)
applyCapabilityChange(before_2146, after_2146) ==
  LET (*@type: (() => Bool); *) changed == before_2146 /= after_2146 IN
  LET (*@type: (() => Bool); *) replacementPublished == changed IN
  LET (*@type: (() => Set(Str)); *) replacementAdvertised == after_2146 IN
  LET (*
    @type: (() => { replacement_advertised: Set(Str), replacement_published: Bool, supported_after: Set(Str), supported_before: Set(Str) });
  *)
  ev ==
    [supported_before |-> before_2146,
      supported_after |-> after_2146,
      replacement_published |-> replacementPublished,
      replacement_advertised |-> replacementAdvertised]
  IN
  s' := [ s EXCEPT !["cap_events"] = Append(s["cap_events"], (ev)) ]

(*
  @type: ((Bool, Int, Str) => Bool);
*)
recordRefresh(slotActive_2190, slotSuite_2190, trigger_2190) ==
  LET (*
    @type: (() => Bool);
  *)
  published == slotActive_2190 /\ trigger_2190 \in RefreshTriggers
  IN
  LET (*@type: (() => Int); *) kpSuite == slotSuite_2190 IN
  LET (*
    @type: (() => { kp_suite: Int, published: Bool, slot_active: Bool, slot_suite: Int, trigger: Str });
  *)
  ev ==
    [slot_active |-> slotActive_2190,
      slot_suite |-> slotSuite_2190,
      trigger |-> trigger_2190,
      published |-> published,
      kp_suite |-> kpSuite]
  IN
  s' := [ s EXCEPT !["refresh_events"] = Append(s["refresh_events"], (ev)) ]

(*
  @type: (({ confirmed_at: Int, consumed: Bool, not_after: Int, now: Int }) => Bool);
*)
attemptSuperseded(x_2318) ==
  LET (*
    @type: (() => Int);
  *)
  keepWindow ==
    minInt((x_2318["confirmed_at"] + ReplacementGrace), x_2318["not_after"])
  IN
  LET (*
    @type: (() => Bool);
  *)
  retained == ~(x_2318["consumed"]) /\ x_2318["now"] < keepWindow
  IN
  LET (*
    @type: (() => { input: { confirmed_at: Int, consumed: Bool, not_after: Int, now: Int }, keep_window: Int, retained: Bool });
  *)
  ev == [input |-> x_2318, keep_window |-> keepWindow, retained |-> retained]
  IN
  s'
      := [
        s EXCEPT
          !["superseded_events"] = Append(s["superseded_events"], (ev))
      ]

(*
  @type: (({ grace_end: Int, not_after: Int, policy_extends: Bool }) => Bool);
*)
attemptRetention(x_2356) ==
  LET (*
    @type: (() => Int);
  *)
  bound == minInt(x_2356["grace_end"], x_2356["not_after"])
  IN
  LET (*@type: (() => Int); *) effectiveDeadline == bound IN
  LET (*
    @type: (() => { bound: Int, effective_deadline: Int, input: { grace_end: Int, not_after: Int, policy_extends: Bool } });
  *)
  ev ==
    [input |-> x_2356,
      bound |-> bound,
      effective_deadline |-> effectiveDeadline]
  IN
  s' := [ s EXCEPT !["retention_events"] = Append(s["retention_events"], (ev)) ]

(*
  @type: (({ deletion_requested: Bool, still_accepting: Bool }) => Bool);
*)
attemptEarlyDelete(x_2395) ==
  LET (*@type: (() => Bool); *) permitted == ~(x_2395["still_accepting"]) IN
  LET (*
    @type: (() => Bool);
  *)
  deleted == x_2395["deletion_requested"] /\ permitted
  IN
  LET (*
    @type: (() => { deleted: Bool, input: { deletion_requested: Bool, still_accepting: Bool }, permitted: Bool });
  *)
  ev == [input |-> x_2395, permitted |-> permitted, deleted |-> deleted]
  IN
  s' := [ s EXCEPT !["early_events"] = Append(s["early_events"], (ev)) ]

(*
  @type: (({ choose_delete: Bool, present_before: Bool }) => Bool);
*)
attemptSignOutKey(x_2451) ==
  LET (*@type: (() => Bool); *) signedOut == TRUE IN
  LET (*@type: (() => Bool); *) acceptsWelcomesAfter == FALSE IN
  LET (*@type: (() => Bool); *) earlyDeletionAllowed == TRUE IN
  LET (*@type: (() => Bool); *) deletedAtOnce == x_2451["choose_delete"] IN
  LET (*
    @type: (() => Bool);
  *)
  presentAfter ==
    IF x_2451["choose_delete"] THEN FALSE ELSE x_2451["present_before"]
  IN
  LET (*
    @type: (() => { accepts_welcomes_after: Bool, deleted_at_once: Bool, early_deletion_allowed: Bool, input: { choose_delete: Bool, present_before: Bool }, present_after: Bool, signed_out: Bool });
  *)
  ev ==
    [input |-> x_2451,
      signed_out |-> signedOut,
      accepts_welcomes_after |-> acceptsWelcomesAfter,
      early_deletion_allowed |-> earlyDeletionAllowed,
      deleted_at_once |-> deletedAtOnce,
      present_after |-> presentAfter]
  IN
  s'
      := [
        s EXCEPT
          !["signout_key_events"] = Append(s["signout_key_events"], (ev))
      ]

(*
  @type: (({ max_other_time: Int, serves_other: Bool, slot_suite: Int }) => Bool);
*)
attemptMonitor(x_2503) ==
  LET (*@type: (() => Bool); *) published == x_2503["serves_other"] IN
  LET (*
    @type: (() => Int);
  *)
  newTime ==
    IF x_2503["serves_other"]
    THEN x_2503["max_other_time"] + 1
    ELSE x_2503["max_other_time"]
  IN
  LET (*@type: (() => Int); *) kpSuite == x_2503["slot_suite"] IN
  LET (*
    @type: (() => { input: { max_other_time: Int, serves_other: Bool, slot_suite: Int }, kp_suite: Int, new_time: Int, published: Bool });
  *)
  ev ==
    [input |-> x_2503,
      published |-> published,
      new_time |-> newTime,
      kp_suite |-> kpSuite]
  IN
  s' := [ s EXCEPT !["monitor_events"] = Append(s["monitor_events"], (ev)) ]

(*
  @type: (({ max_other_time: Int, own_slot: Bool }) => Bool);
*)
attemptDeleteAhead(x_2553) ==
  LET (*@type: (() => Bool); *) requested == x_2553["own_slot"] IN
  LET (*@type: (() => Bool); *) published == x_2553["own_slot"] IN
  LET (*
    @type: (() => Int);
  *)
  newTime == IF x_2553["own_slot"] THEN x_2553["max_other_time"] + 1 ELSE 0
  IN
  LET (*
    @type: (() => { delete_requested: Bool, input: { max_other_time: Int, own_slot: Bool }, new_time: Int, published: Bool });
  *)
  ev ==
    [input |-> x_2553,
      delete_requested |-> requested,
      published |-> published,
      new_time |-> newTime]
  IN
  s'
      := [
        s EXCEPT
          !["delete_ahead_events"] = Append(s["delete_ahead_events"], (ev))
      ]

(*
  @type: (({ read_empty: Bool, slot_suite: Int }) => Bool);
*)
attemptEmptySlot(x_2594) ==
  LET (*@type: (() => Bool); *) published == x_2594["read_empty"] IN
  LET (*@type: (() => Bool); *) isLatestAgain == FALSE IN
  LET (*@type: (() => Int); *) kpSuite == x_2594["slot_suite"] IN
  LET (*
    @type: (() => { input: { read_empty: Bool, slot_suite: Int }, is_latest_again: Bool, kp_suite: Int, published: Bool });
  *)
  ev ==
    [input |-> x_2594,
      published |-> published,
      is_latest_again |-> isLatestAgain,
      kp_suite |-> kpSuite]
  IN
  s'
      := [
        s EXCEPT
          !["empty_slot_events"] = Append(s["empty_slot_events"], (ev))
      ]

(*
  @type: (({ before: (Int -> Int), delete_time: Int, primary_republished: Bool, whole_slot_deleted: Bool }) => Bool);
*)
attemptPrimaryRepublish(x_2648) ==
  LET (*
    @type: (() => (Int -> Int));
  *)
  after ==
    IF x_2648["primary_republished"] /\ x_2648["whole_slot_deleted"]
    THEN (LET (*
      @type: (((Int -> Int), Int) => (Int -> Int));
    *)
    __QUINT_LAMBDA1(acc_2621, id_2621) ==
      LET (*@type: (() => (Int -> Int)); *) __quint_var3 == acc_2621 IN
      LET (*@type: (() => Set(Int)); *) __quint_var4 == DOMAIN __quint_var3 IN
      [
        __quint_var5 \in {id_2621} \union __quint_var4 |->
          IF __quint_var5 = id_2621
          THEN x_2648["delete_time"] + 1
          ELSE (__quint_var3)[__quint_var5]
      ]
    IN
    ApaFoldSet(__QUINT_LAMBDA1, (SetAsFun({})), (DOMAIN (x_2648["before"]))))
    ELSE x_2648["before"]
  IN
  LET (*
    @type: (() => { after: (Int -> Int), input: { before: (Int -> Int), delete_time: Int, primary_republished: Bool, whole_slot_deleted: Bool } });
  *)
  ev == [input |-> x_2648, after |-> after]
  IN
  s'
      := [
        s EXCEPT
          !["primary_republish_events"] =
            Append(s["primary_republish_events"], (ev))
      ]

(*
  @type: (({ foreign_slots: Set(Int), own_slots: Set(Int) }) => Bool);
*)
attemptSignOutSlots(x_2682) ==
  LET (*@type: (() => Set(Int)); *) deletedSlots == x_2682["own_slots"] IN
  LET (*@type: (() => Str); *) method == "transport_delete" IN
  LET (*
    @type: (() => { deleted_slots: Set(Int), deletion_method: Str, input: { foreign_slots: Set(Int), own_slots: Set(Int) } });
  *)
  ev ==
    [input |-> x_2682,
      deleted_slots |-> deletedSlots,
      deletion_method |-> method]
  IN
  s'
      := [
        s EXCEPT
          !["signout_slot_events"] = Append(s["signout_slot_events"], (ev))
      ]

(*
  @type: (({ in_device_group: Bool, remaining_signed_in: Bool, stopped_suite: Int }) => Bool);
*)
attemptStopSuite(x_2739) ==
  LET (*
    @type: (() => Bool);
  *)
  deleted ==
    x_2739["remaining_signed_in"] /\ x_2739["stopped_suite"] /= classical
  IN
  LET (*
    @type: (() => Bool);
  *)
  omit == x_2739["remaining_signed_in"] /\ x_2739["stopped_suite"] /= classical
  IN
  LET (*
    @type: (() => Bool);
  *)
  leafUpdated == deleted /\ x_2739["in_device_group"]
  IN
  LET (*
    @type: (() => { input: { in_device_group: Bool, remaining_signed_in: Bool, stopped_suite: Int }, leaf_updated: Bool, primary_caps_omit: Bool, secondary_deleted: Bool });
  *)
  ev ==
    [input |-> x_2739,
      secondary_deleted |-> deleted,
      primary_caps_omit |-> omit,
      leaf_updated |-> leafUpdated]
  IN
  s'
      := [
        s EXCEPT
          !["stop_suite_events"] = Append(s["stop_suite_events"], (ev))
      ]

(*
  @type: (({ init_key_before: Bool, last_resort: Bool, not_after: Int, now: Int, replacement_confirmed_at: Int, welcome_success: Bool }) => Bool);
*)
attemptWelcome(w_2269) ==
  LET (*
    @type: (() => Int);
  *)
  minDeadline ==
    minInt((w_2269["replacement_confirmed_at"] + ReplacementGrace), w_2269[
      "not_after"
    ])
  IN
  LET (*
    @type: (() => Bool);
  *)
  keepLastResort == w_2269["last_resort"] /\ w_2269["now"] < minDeadline
  IN
  LET (*
    @type: (() => Bool);
  *)
  initKeyAfter ==
    IF w_2269["welcome_success"]
    THEN IF w_2269["last_resort"]
    THEN w_2269["init_key_before"] /\ keepLastResort
    ELSE FALSE
    ELSE w_2269["init_key_before"]
  IN
  LET (*@type: (() => Bool); *) rotated == w_2269["welcome_success"] IN
  LET (*
    @type: (() => Bool);
  *)
  replacementPublished == w_2269["welcome_success"]
  IN
  LET (*
    @type: (() => { init_key_after: Bool, input: { init_key_before: Bool, last_resort: Bool, not_after: Int, now: Int, replacement_confirmed_at: Int, welcome_success: Bool }, replacement_published: Bool, rotated: Bool });
  *)
  ev ==
    [input |-> w_2269,
      init_key_after |-> initKeyAfter,
      rotated |-> rotated,
      replacement_published |-> replacementPublished]
  IN
  s' := [ s EXCEPT !["welcome_events"] = Append(s["welcome_events"], (ev)) ]

(*
  @type: ((Int, Int) => Bool);
*)
attemptDeviceSignIn(account_2033, device_2033) ==
  LET (*
    @type: (() => Set(Int));
  *)
  prior == s["account_devices"][account_2033]
  IN
  LET (*@type: (() => Bool); *) accepted == TRUE IN
  LET (*
    @type: (() => { accepted: Bool, account: Int, device: Int, prior_devices: Set(Int) });
  *)
  ev ==
    [account |-> account_2033,
      device |-> device_2033,
      prior_devices |-> prior,
      accepted |-> accepted]
  IN
  account_2033 \in { 1, 2 }
    /\ s'
      := [
        [ s EXCEPT !["device_events"] = Append(s["device_events"], (ev)) ] EXCEPT
          !["account_devices"] =
            LET (*
              @type: (() => (Int -> Set(Int)));
            *)
            __quint_var16 == s["account_devices"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var17 == DOMAIN __quint_var16
            IN
            [
              __quint_var18 \in {account_2033} \union __quint_var17 |->
                IF __quint_var18 = account_2033
                THEN prior \union {device_2033}
                ELSE (__quint_var16)[__quint_var18]
            ]
      ]

(*
  @type: ((Int) => (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }));
*)
manyCandidates(n_1237) ==
  (LET (*
    @type: (((Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), Int) => (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }));
  *)
  __QUINT_LAMBDA0(acc_1235, id_1235) ==
    LET (*
      @type: (() => (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }));
    *)
    __quint_var0 == acc_1235
    IN
    LET (*@type: (() => Set(Int)); *) __quint_var1 == DOMAIN __quint_var0 IN
    [
      __quint_var2 \in {id_1235} \union __quint_var1 |->
        IF __quint_var2 = id_1235
        THEN withFeatures((mkCand(id_1235, 1, id_1235, (classical), (1700000000
          - id_1235))))
        ELSE (__quint_var0)[__quint_var2]
    ]
  IN
  ApaFoldSet(__QUINT_LAMBDA0, (SetAsFun({})), (1 .. n_1237)))

(*
  @type: (() => { account: Int, candidates: (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), creator_required: Set(Str), founding: Bool, group_required: Set(Str), group_suite: Int, selection_time: Int });
*)
ScenarioMixed ==
  [candidates |->
      SetAsFun({ <<
          1, (withFeatures((mkCand(1, 1, 10, (classical), 1699990000))))
        >>,
        <<2, (withFeatures((mkCand(2, 1, 11, (classical), 1699990001))))>>,
        <<3, (mkCand(3, 1, 12, (classical), 1699990000))>>,
        <<
          4, [
            (withFeatures((mkCand(4, 1, 13, (classical), 1699999997)))) EXCEPT
              !["malformed"] = TRUE
          ]
        >>,
        <<
          5, [
            (withFeatures((mkCand(5, 1, 14, (classical), 1699999998)))) EXCEPT
              !["transport_deleted"] = TRUE
          ]
        >>,
        <<
          6, [
            (withFeatures((mkCand(6, 1, 15, (classical), 1699999999)))) EXCEPT
              !["slot_primary_deleted"] = TRUE
          ]
        >>,
        <<7, (withFeatures((mkCand(7, 1, 16, (pq), 1699990000))))>>,
        <<
          8, [
            (withFeatures((mkCand(8, 1, 17, (classical), 1699990000)))) EXCEPT
              !["proof_v2_valid"] = FALSE
          ]
        >>,
        <<
          9, [
            (withFeatures((mkCand(9, 1, 18, (classical), 1699990000)))) EXCEPT
              !["credential_valid"] = FALSE
          ]
        >>,
        <<
          10, [
            (withFeatures((mkCand(10, 1, 19, (classical), 1699990000)))) EXCEPT
              !["transport_author_ok"] = FALSE
          ]
        >>,
        <<
          11, [
            [
              (withFeatures((mkCand(11, 1, 20, (classical), 1699990000)))) EXCEPT
                !["ref_hint_present"] = TRUE
            ] EXCEPT
              !["ref_hint_matches"] = FALSE
          ]
        >>,
        <<
          12, [
            (withFeatures((mkCand(12, 1, 21, (classical), 1699990000)))) EXCEPT
              !["lifetime_present"] = FALSE
          ]
        >>,
        <<
          13, [
            (withFeatures((mkCand(13, 1, 22, (classical), 1699990000)))) EXCEPT
              !["outer_last_resort_entry"] = TRUE
          ]
        >>,
        <<
          14, [
            (withFeatures((mkCand(14, 1, 23, (classical), 1699990000)))) EXCEPT
              !["decoded_valid"] = FALSE
          ]
        >> }),
    account |-> 1,
    founding |-> FALSE,
    group_required |-> {(FeatureDevices)},
    creator_required |-> {(FeatureDevices)},
    group_suite |-> classical,
    selection_time |-> 1700000000]

(*
  @type: (() => { account: Int, candidates: (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), creator_required: Set(Str), founding: Bool, group_required: Set(Str), group_suite: Int, selection_time: Int });
*)
ScenarioDupDevice ==
  [candidates |->
      SetAsFun({ <<
          1, (withFeatures((mkCand(1, 1, 10, (classical), 1699990000))))
        >>,
        <<2, (withFeatures((mkCand(2, 1, 10, (classical), 1699990001))))>> }),
    account |-> 1,
    founding |-> FALSE,
    group_required |-> {(FeatureDevices)},
    creator_required |-> {(FeatureDevices)},
    group_suite |-> classical,
    selection_time |-> 1700000000]

(*
  @type: (() => { account: Int, candidates: (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), creator_required: Set(Str), founding: Bool, group_required: Set(Str), group_suite: Int, selection_time: Int });
*)
ScenarioStale ==
  [candidates |->
      SetAsFun({ <<
          1, (withFeatures((mkCand(1, 1, 10, (classical), 1697000000))))
        >>,
        <<2, (withFeatures((mkCand(2, 1, 11, (classical), 1697000001))))>>,
        <<3, (withFeatures((mkCand(3, 1, 12, (classical), 1697000002))))>> }),
    account |-> 1,
    founding |-> FALSE,
    group_required |-> {(FeatureDevices)},
    creator_required |-> {(FeatureDevices)},
    group_suite |-> classical,
    selection_time |-> 1700000000]

(*
  @type: (() => { account: Int, candidates: (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), creator_required: Set(Str), founding: Bool, group_required: Set(a), group_suite: Int, selection_time: Int });
*)
ScenarioFounding ==
  [candidates |->
      SetAsFun({ <<1, (mkCand(1, 1, 10, (classical), 1699990000))>>,
        <<2, (withFeatures((mkCand(2, 1, 11, (classical), 1699990001))))>> }),
    account |-> 1,
    founding |-> TRUE,
    group_required |-> {},
    creator_required |-> {(FeatureDevices)},
    group_suite |-> classical,
    selection_time |-> 1700000000]

(*
  @type: (() => { account: Int, candidates: (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), creator_required: Set(b), founding: Bool, group_required: Set(Str), group_suite: Int, selection_time: Int });
*)
ScenarioDropRequirement ==
  [candidates |-> SetAsFun({<<1, (mkCand(1, 1, 10, (classical), 1699990000))>>}),
    account |-> 1,
    founding |-> FALSE,
    group_required |-> {(FeatureDevices)},
    creator_required |-> {},
    group_suite |-> classical,
    selection_time |-> 1700000000]

(*
  @type: (() => Seq({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }));
*)
AddCandidates ==
  <<
    (withFeatures((mkCand(1, 1, 1, (classical), 1699990000)))), [
      (withFeatures((mkCand(2, 1, 2, (classical), 1699990000)))) EXCEPT
        !["proof_v2_valid"] = FALSE
    ], [
      (withFeatures((mkCand(3, 1, 3, (classical), 1699990000)))) EXCEPT
        !["malformed"] = TRUE
    ], [
      (withFeatures((mkCand(4, 1, 4, (classical), 1699990000)))) EXCEPT
        !["credential_valid"] = FALSE
    ]
  >>

(*
  @type: (() => { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int });
*)
v3Pub ==
  [
    [
      [
        [
          [ (basePub) EXCEPT !["v3_capable"] = TRUE ] EXCEPT
            !["proof_v3_present"] = TRUE
        ] EXCEPT
          !["proof_v3_valid"] = TRUE
      ] EXCEPT
        !["proof_v3_binds"] = TRUE
    ] EXCEPT
      !["advertised_components"] = { (ProofV2), (ProofV3) }
  ]

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int }) => Bool);
*)
pubRejectOk(p_582) ==
  p_582["decoded_valid"]
    /\ p_582["credential_valid"]
    /\ pubProofOk(p_582)
    /\ pubAdvertiseOk(p_582)
    /\ pubLastResortOk(p_582)
    /\ pubLifetimeOk(p_582)
    /\ p_582["transport_author_ok"]
    /\ p_582["encoding_valid"]
    /\ p_582["required_caps_ok"]
    /\ ~(p_582["ref_hint_present"] /\ ~(p_582["ref_hint_matches"]))

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }, Int) => Bool);
*)
candValidityCore(c_759, t_759) ==
  ~(c_759["malformed"])
    /\ c_759["decoded_valid"]
    /\ c_759["credential_valid"]
    /\ candProofOk(c_759)
    /\ candAdvertiseOk(c_759)
    /\ candLastResortOk(c_759)
    /\ candLifetimeOk(c_759, t_759)
    /\ c_759["transport_author_ok"]
    /\ c_759["encoding_valid"]
    /\ ~(c_759["ref_hint_present"] /\ ~(c_759["ref_hint_matches"]))

(*
  @type: (() => Bool);
*)
randomSlotOp ==
  \E op \in { "publish", "replace", "delete" }:
    \E dev \in { 1, 2 }:
      \E owner \in { 1, 2 }:
        \E feature \in { TRUE, FALSE }: attemptSlotOp(op, dev, owner, feature)

(*
  @type: (() => Bool);
*)
randomCapChange ==
  \E beforeIdx \in { 0, 1, 2 }:
    \E afterIdx \in { 0, 1, 2 }:
      LET (*
        @type: (() => Seq(Set(Str)));
      *)
      sets ==
        <<
          {(ProofV2)}, { (ProofV2), (FeatureDevices) }, { (ProofV2),
            (FeatureDevices),
            (ProofV3) }
        >>
      IN
      applyCapabilityChange((sets)[(beforeIdx + 1)], (sets)[(afterIdx + 1)])

(*
  @type: (() => Bool);
*)
randomRefresh ==
  \E active \in { TRUE, FALSE }:
    \E suite \in AllSuites:
      \E trig \in { "welcome_consumed",
        "capabilities_changed",
        "weekly",
        "before_not_after",
        "unrelated" }:
        recordRefresh(active, suite, trig)

(*
  @type: (() => Bool);
*)
randomSuperseded ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var6 == DOMAIN SupersededChoices
  IN
  IF __quint_var6 = {}
  THEN {}
  ELSE (__quint_var6 \union {0}) \ {(Len((SupersededChoices)))}:
    attemptSuperseded((SupersededChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomRetention ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var7 == DOMAIN RetentionChoices
  IN
  IF __quint_var7 = {}
  THEN {}
  ELSE (__quint_var7 \union {0}) \ {(Len((RetentionChoices)))}:
    attemptRetention((RetentionChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomEarlyDelete ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var8 == DOMAIN EarlyDeleteChoices
  IN
  IF __quint_var8 = {}
  THEN {}
  ELSE (__quint_var8 \union {0}) \ {(Len((EarlyDeleteChoices)))}:
    attemptEarlyDelete((EarlyDeleteChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomSignOutKey ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var9 == DOMAIN SignedOutKeyChoices
  IN
  IF __quint_var9 = {}
  THEN {}
  ELSE (__quint_var9 \union {0}) \ {(Len((SignedOutKeyChoices)))}:
    attemptSignOutKey((SignedOutKeyChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomMonitor ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var10 == DOMAIN MonitorChoices
  IN
  IF __quint_var10 = {}
  THEN {}
  ELSE (__quint_var10 \union {0}) \ {(Len((MonitorChoices)))}:
    attemptMonitor((MonitorChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomDeleteAhead ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var11 == DOMAIN DeleteAheadChoices
  IN
  IF __quint_var11 = {}
  THEN {}
  ELSE (__quint_var11 \union {0}) \ {(Len((DeleteAheadChoices)))}:
    attemptDeleteAhead((DeleteAheadChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomEmptySlot ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var12 == DOMAIN EmptySlotChoices
  IN
  IF __quint_var12 = {}
  THEN {}
  ELSE (__quint_var12 \union {0}) \ {(Len((EmptySlotChoices)))}:
    attemptEmptySlot((EmptySlotChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomPrimaryRepublish ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var13 == DOMAIN PrimaryRepublishChoices
  IN
  IF __quint_var13 = {}
  THEN {}
  ELSE (__quint_var13 \union {0}) \ {(Len((PrimaryRepublishChoices)))}:
    attemptPrimaryRepublish((PrimaryRepublishChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomSignOutSlots ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var14 == DOMAIN SignOutSlotsChoices
  IN
  IF __quint_var14 = {}
  THEN {}
  ELSE (__quint_var14 \union {0}) \ {(Len((SignOutSlotsChoices)))}:
    attemptSignOutSlots((SignOutSlotsChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomStopSuite ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var15 == DOMAIN StopSuiteChoices
  IN
  IF __quint_var15 = {}
  THEN {}
  ELSE (__quint_var15 \union {0}) \ {(Len((StopSuiteChoices)))}:
    attemptStopSuite((StopSuiteChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomWelcome ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var19 == DOMAIN WelcomeChoices
  IN
  IF __quint_var19 = {}
  THEN {}
  ELSE (__quint_var19 \union {0}) \ {(Len((WelcomeChoices)))}:
    attemptWelcome((WelcomeChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomDeviceSignIn ==
  \E acc \in { 1, 2 }: \E dev \in { 1, 2 }: attemptDeviceSignIn(acc, dev)

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Seq({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int }));
*)
PublicationChoices ==
  <<
    (basePub), (v3Pub), [ (basePub) EXCEPT !["proof_v2_present"] = FALSE ], [
      (v3Pub) EXCEPT
        !["proof_v3_present"] = FALSE
    ], [ (basePub) EXCEPT !["proof_v2_valid"] = FALSE ], [
      (basePub) EXCEPT
        !["proof_v2_binds"] = FALSE
    ], [ (basePub) EXCEPT !["advertised_components"] = {} ], [
      (v3Pub) EXCEPT
        !["advertised_components"] = {(ProofV2)}
    ], [ (basePub) EXCEPT !["outer_last_resort_entry"] = TRUE ], [
      [ (basePub) EXCEPT !["last_resort"] = TRUE ] EXCEPT
        !["outer_last_resort_entry"] = TRUE
    ], [
      [
        [
          [
            [ (basePub) EXCEPT !["slot_kind"] = "secondary" ] EXCEPT
              !["slot_suite"] = pq
          ] EXCEPT
            !["slot_derived_for"] = pq
        ] EXCEPT
          !["kp_suite"] = pq
      ] EXCEPT
        !["slot"] = 2
    ], [
      [
        [
          [
            [ (basePub) EXCEPT !["slot_kind"] = "secondary" ] EXCEPT
              !["slot_suite"] = pq
          ] EXCEPT
            !["slot_derived_for"] = 33
        ] EXCEPT
          !["kp_suite"] = pq
      ] EXCEPT
        !["slot"] = 2
    ], [
      [
        [
          [
            [ (basePub) EXCEPT !["slot_kind"] = "secondary" ] EXCEPT
              !["slot_suite"] = classical
          ] EXCEPT
            !["slot_derived_for"] = classical
        ] EXCEPT
          !["kp_suite"] = classical
      ] EXCEPT
        !["slot"] = 2
    ], [
      [
        [
          [
            [ (basePub) EXCEPT !["slot_kind"] = "extra_random" ] EXCEPT
              !["slot_suite"] = pq
          ] EXCEPT
            !["slot_derived_for"] = pq
        ] EXCEPT
          !["kp_suite"] = pq
      ] EXCEPT
        !["slot"] = 2
    ], [ (basePub) EXCEPT !["slot_owner"] = 2 ], [
      [ (basePub) EXCEPT !["slot_owner"] = 2 ] EXCEPT
        !["feature_allows_foreign"] = TRUE
    ], [ (basePub) EXCEPT !["lifetime_present"] = FALSE ], [
      (basePub) EXCEPT
        !["not_before"] = 1700001000
    ], [ (basePub) EXCEPT !["not_after"] = 1705261201 ], [
      (basePub) EXCEPT
        !["encoding_valid"] = FALSE
    ], [ (basePub) EXCEPT !["credential_valid"] = FALSE ], [
      (basePub) EXCEPT
        !["decoded_valid"] = FALSE
    ], [ (basePub) EXCEPT !["transport_author_ok"] = FALSE ], [
      (basePub) EXCEPT
        !["required_caps_ok"] = FALSE
    ], [
      [ (basePub) EXCEPT !["ref_hint_present"] = TRUE ] EXCEPT
        !["ref_hint_matches"] = FALSE
    ]
  >>

(*
  @type: (() => { account: Int, candidates: (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), creator_required: Set(Str), founding: Bool, group_required: Set(Str), group_suite: Int, selection_time: Int });
*)
ScenarioLimit ==
  [candidates |-> manyCandidates(21),
    account |-> 1,
    founding |-> FALSE,
    group_required |-> {(FeatureDevices)},
    creator_required |-> {(FeatureDevices)},
    group_suite |-> classical,
    selection_time |-> 1700000000]

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int }) => Bool);
*)
pubAccepts(p_603) ==
  (pubRejectOk(p_603) /\ slotRulesOk(p_603))
    /\ ownerAllows(p_603["device"], p_603["slot_owner"], p_603[
      "feature_allows_foreign"
    ])

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }, Set(Str), Int, Int) => Bool);
*)
candidateSelectable(c_789, req_789, suite_789, t_789) ==
  ((candValidityCore(c_789, t_789) /\ candCompatible(c_789, req_789, suite_789))
      /\ ~(c_789["transport_deleted"]))
    /\ ~(c_789["slot_primary_deleted"])

(*
  @type: (() => Seq({ account: Int, candidates: (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), creator_required: Set(Str), founding: Bool, group_required: Set(Str), group_suite: Int, selection_time: Int }));
*)
SelectionScenarios ==
  <<
    (ScenarioMixed), (ScenarioDupDevice), (ScenarioLimit), (ScenarioStale), (ScenarioFounding),
    (ScenarioDropRequirement)
  >>

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int }) => Bool);
*)
attemptPublish(p_2061) ==
  LET (*@type: (() => Bool); *) accepted == pubAccepts(p_2061) IN
  LET (*
    @type: (() => { accepted: Bool, publication: { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, device: Int, encoding_valid: Bool, feature_allows_foreign: Bool, kp_suite: Int, last_resort: Bool, lifetime_present: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, required_caps_ok: Bool, slot: Int, slot_derived_for: Int, slot_kind: Str, slot_owner: Int, slot_suite: Int, transport_author_ok: Bool, v3_capable: Bool, validation_time: Int } });
  *)
  ev == [publication |-> p_2061, accepted |-> accepted]
  IN
  s' := [ s EXCEPT !["publish_events"] = Append(s["publish_events"], (ev)) ]

(*
  @type: (({ account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }, Set(Str), Int, Int, Bool) => Bool);
*)
attemptAdd(candidate_3000, required_3000, suite_3000, selectionTime_3000, wouldExclude_3000) ==
  LET (*
    @type: (() => Bool);
  *)
  accepted ==
    candidateSelectable(candidate_3000, required_3000, suite_3000, selectionTime_3000)
  IN
  LET (*
    @type: (() => { accepted: Bool, candidate: { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }, required: Set(Str), selection_time: Int, suite: Int, would_exclude: Bool });
  *)
  ev ==
    [candidate |-> candidate_3000,
      required |-> required_3000,
      suite |-> suite_3000,
      selection_time |-> selectionTime_3000,
      would_exclude |-> wouldExclude_3000,
      accepted |-> accepted]
  IN
  s' := [ s EXCEPT !["add_events"] = Append(s["add_events"], (ev)) ]

(*
  @type: (({ account: Int, candidates: (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), creator_required: Set(Str), founding: Bool, group_required: Set(Str), group_suite: Int, selection_time: Int }) => Bool);
*)
attemptSelection(scenario_2952) ==
  LET (*
    @type: (() => Set(Str));
  *)
  reqBase ==
    IF scenario_2952["founding"]
    THEN scenario_2952["creator_required"]
    ELSE scenario_2952["group_required"]
  IN
  LET (*@type: (() => Set(Str)); *) effectiveRequired == reqBase IN
  LET (*
    @type: (() => (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }));
  *)
  candidates == scenario_2952["candidates"]
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  selectableIds ==
    {
      id_2775 \in DOMAIN candidates:
        candidateSelectable((candidates)[id_2775], (effectiveRequired), scenario_2952[
          "group_suite"
        ], scenario_2952["selection_time"])
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  devices ==
    (LET (*
      @type: ((Set(Int), Int) => Set(Int));
    *)
    __QUINT_LAMBDA2(acc_2790, id_2790) ==
      acc_2790 \union {(candidates)[id_2790]["logical_device"]}
    IN
    ApaFoldSet(__QUINT_LAMBDA2, {}, (selectableIds)))
  IN
  LET (*
    @type: (() => (Int -> Int));
  *)
  bestByDevice ==
    (LET (*
      @type: (((Int -> Int), Int) => (Int -> Int));
    *)
    __QUINT_LAMBDA4(acc_2836, dev_2836) ==
      LET (*
        @type: (() => Set(Int));
      *)
      idsForDev ==
        {
          id_2806 \in selectableIds:
            (candidates)[id_2806]["logical_device"] = dev_2836
        }
      IN
      LET (*
        @type: (() => Int);
      *)
      bestId ==
        (LET (*
          @type: ((Int, Int) => Int);
        *)
        __QUINT_LAMBDA3(bid_2827, id_2827) ==
          IF bid_2827 = 0
            \/ outranks((candidates)[id_2827], (candidates)[bid_2827])
          THEN id_2827
          ELSE bid_2827
        IN
        ApaFoldSet(__QUINT_LAMBDA3, 0, (idsForDev)))
      IN
      LET (*@type: (() => (Int -> Int)); *) __quint_var22 == acc_2836 IN
      LET (*@type: (() => Set(Int)); *) __quint_var23 == DOMAIN __quint_var22 IN
      [
        __quint_var24 \in {dev_2836} \union __quint_var23 |->
          IF __quint_var24 = dev_2836
          THEN bestId
          ELSE (__quint_var22)[__quint_var24]
      ]
    IN
    ApaFoldSet(__QUINT_LAMBDA4, (SetAsFun({})), (devices)))
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  perDeviceIds ==
    (LET (*
      @type: ((Set(Int), Int) => Set(Int));
    *)
    __QUINT_LAMBDA5(acc_2850, d_2850) ==
      acc_2850 \union {(bestByDevice)[d_2850]}
    IN
    ApaFoldSet(__QUINT_LAMBDA5, {}, (DOMAIN bestByDevice)))
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  freshIds ==
    {
      id_2862 \in perDeviceIds:
        freshAt((candidates)[id_2862], scenario_2952["selection_time"])
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  freshSelection == topN((freshIds), (candidates), (MaxSelectedPerAccount))
  IN
  LET (*
    @type: (() => Int);
  *)
  staleBest ==
    (LET (*
      @type: ((Int, Int) => Int);
    *)
    __QUINT_LAMBDA6(bid_2888, id_2888) ==
      IF bid_2888 = 0 \/ outranks((candidates)[id_2888], (candidates)[bid_2888])
      THEN id_2888
      ELSE bid_2888
    IN
    ApaFoldSet(__QUINT_LAMBDA6, 0, (perDeviceIds)))
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  selected ==
    IF Cardinality((freshIds)) > 0
    THEN freshSelection
    ELSE IF Cardinality((perDeviceIds)) > 0 THEN {(staleBest)} ELSE {}
  IN
  LET (*@type: (() => Int); *) beforeCount == s["group_state_count"] IN
  LET (*@type: (() => Int); *) afterCount == s["group_state_count"] IN
  LET (*
    @type: (() => { effective_required: Set(Str), group_state_after: Int, group_state_before: Int, scenario: { account: Int, candidates: (Int -> { account: Int, advertised_components: Set(Str), credential_valid: Bool, decoded_valid: Bool, encoding_valid: Bool, id: Int, last_resort: Bool, lifetime_present: Bool, logical_device: Int, malformed: Bool, not_after: Int, not_before: Int, outer_last_resort_entry: Bool, proof_v2_binds: Bool, proof_v2_present: Bool, proof_v2_valid: Bool, proof_v3_binds: Bool, proof_v3_present: Bool, proof_v3_valid: Bool, publication_time: Int, ref_hint_matches: Bool, ref_hint_present: Bool, slot_derived_for: Int, slot_kind: Str, slot_primary_deleted: Bool, suite: Int, transport_author_ok: Bool, transport_deleted: Bool, v3_capable: Bool }), creator_required: Set(Str), founding: Bool, group_required: Set(Str), group_suite: Int, selection_time: Int }, selected: Set(Int) });
  *)
  ev ==
    [scenario |-> scenario_2952,
      effective_required |-> effectiveRequired,
      selected |-> selected,
      group_state_before |-> beforeCount,
      group_state_after |-> afterCount]
  IN
  s' := [ s EXCEPT !["selection_events"] = Append(s["selection_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomPublish ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var20 == DOMAIN PublicationChoices
  IN
  IF __quint_var20 = {}
  THEN {}
  ELSE (__quint_var20 \union {0}) \ {(Len((PublicationChoices)))}:
    attemptPublish((PublicationChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomAdd ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var21 == DOMAIN AddCandidates
  IN
  IF __quint_var21 = {}
  THEN {}
  ELSE (__quint_var21 \union {0}) \ {(Len((AddCandidates)))}:
    \E wouldExclude \in { TRUE, FALSE }:
      attemptAdd((AddCandidates)[(idx + 1)], {(FeatureDevices)}, (classical), 1700000000,
      wouldExclude)

(*
  @type: (() => Bool);
*)
randomSelection ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var25 == DOMAIN SelectionScenarios
  IN
  IF __quint_var25 = {}
  THEN {}
  ELSE (__quint_var25 \union {0}) \ {(Len((SelectionScenarios)))}:
    attemptSelection((SelectionScenarios)[(idx + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomPublish
    \/ randomDeviceSignIn
    \/ randomSlotOp
    \/ randomCapChange
    \/ randomRefresh
    \/ randomWelcome
    \/ randomSuperseded
    \/ randomRetention
    \/ randomEarlyDelete
    \/ randomSignOutKey
    \/ randomMonitor
    \/ randomDeleteAhead
    \/ randomEmptySlot
    \/ randomPrimaryRepublish
    \/ randomSignOutSlots
    \/ randomStopSuite
    \/ randomSelection
    \/ randomAdd

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
