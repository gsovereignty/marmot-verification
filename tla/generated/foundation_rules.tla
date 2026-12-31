--------------------------- MODULE foundation_rules ---------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Seq({ binding_declares_one_target_satisfies: Bool, binding_supports_redundant: Bool, independently_selectable_targets: Int, one_success_cancels_fanout_choice: Bool, optional_acceleration_exempt: Bool, required_first_attempt_fanout: Int, required_group_delivery: Bool, successful_targets: Int }));
*)
RedundantChoices ==
  <<
    [required_group_delivery |-> TRUE,
      optional_acceleration_exempt |-> FALSE,
      binding_supports_redundant |-> TRUE,
      independently_selectable_targets |-> 2,
      binding_declares_one_target_satisfies |-> TRUE,
      successful_targets |-> 1,
      required_first_attempt_fanout |-> 3,
      one_success_cancels_fanout_choice |-> TRUE], [required_group_delivery |->
        TRUE,
      optional_acceleration_exempt |-> TRUE,
      binding_supports_redundant |-> FALSE,
      independently_selectable_targets |-> 1,
      binding_declares_one_target_satisfies |-> FALSE,
      successful_targets |-> 3,
      required_first_attempt_fanout |-> 3,
      one_success_cancels_fanout_choice |-> FALSE], [required_group_delivery |->
        TRUE,
      optional_acceleration_exempt |-> FALSE,
      binding_supports_redundant |-> TRUE,
      independently_selectable_targets |-> 1,
      binding_declares_one_target_satisfies |-> TRUE,
      successful_targets |-> 1,
      required_first_attempt_fanout |-> 1,
      one_success_cancels_fanout_choice |-> FALSE], [required_group_delivery |->
        FALSE,
      optional_acceleration_exempt |-> TRUE,
      binding_supports_redundant |-> FALSE,
      independently_selectable_targets |-> 1,
      binding_declares_one_target_satisfies |-> FALSE,
      successful_targets |-> 0,
      required_first_attempt_fanout |-> 1,
      one_success_cancels_fanout_choice |-> FALSE], [required_group_delivery |->
        TRUE,
      optional_acceleration_exempt |-> FALSE,
      binding_supports_redundant |-> TRUE,
      independently_selectable_targets |-> 3,
      binding_declares_one_target_satisfies |-> FALSE,
      successful_targets |-> 3,
      required_first_attempt_fanout |-> 3,
      one_success_cancels_fanout_choice |-> FALSE], [required_group_delivery |->
        TRUE,
      optional_acceleration_exempt |-> FALSE,
      binding_supports_redundant |-> TRUE,
      independently_selectable_targets |-> 2,
      binding_declares_one_target_satisfies |-> TRUE,
      successful_targets |-> 0,
      required_first_attempt_fanout |-> 2,
      one_success_cancels_fanout_choice |-> FALSE]
  >>

(*
  @type: (() => Seq({ define_over_transport_choice: Bool, envelope_id: Int, inner_payload_id: Int, mls_message_bytes: Int, transport_evidence_id: Int }));
*)
MessageIdChoices ==
  <<
    [envelope_id |-> 1,
      inner_payload_id |-> 11,
      transport_evidence_id |-> 1001,
      mls_message_bytes |-> 100,
      define_over_transport_choice |-> TRUE], [envelope_id |-> 2,
      inner_payload_id |-> 22,
      transport_evidence_id |-> 2002,
      mls_message_bytes |-> 100,
      define_over_transport_choice |-> TRUE], [envelope_id |-> 1,
      inner_payload_id |-> 11,
      transport_evidence_id |-> 1001,
      mls_message_bytes |-> 200,
      define_over_transport_choice |-> FALSE]
  >>

(*
  @type: (() => Seq({ exposes_transitional_interval: Bool, reference_snapshot: Int, required_work_complete: Bool, restarted: Bool, snapshot_after_choice: Int, snapshot_before_completion: Int, transitional_kind: Str }));
*)
RestartEquivChoices ==
  <<
    [restarted |-> TRUE,
      exposes_transitional_interval |-> TRUE,
      transitional_kind |-> "PendingPublish",
      required_work_complete |-> FALSE,
      reference_snapshot |-> 42,
      snapshot_before_completion |-> 17,
      snapshot_after_choice |-> 99], [restarted |-> TRUE,
      exposes_transitional_interval |-> TRUE,
      transitional_kind |-> "Merging",
      required_work_complete |-> TRUE,
      reference_snapshot |-> 42,
      snapshot_before_completion |-> 17,
      snapshot_after_choice |-> 99], [restarted |-> TRUE,
      exposes_transitional_interval |-> TRUE,
      transitional_kind |-> "Recovering",
      required_work_complete |-> TRUE,
      reference_snapshot |-> 7,
      snapshot_before_completion |-> 7,
      snapshot_after_choice |-> 5], [restarted |-> TRUE,
      exposes_transitional_interval |-> TRUE,
      transitional_kind |-> "Blocked",
      required_work_complete |-> FALSE,
      reference_snapshot |-> 42,
      snapshot_before_completion |-> 17,
      snapshot_after_choice |-> 99], [restarted |-> TRUE,
      exposes_transitional_interval |-> FALSE,
      transitional_kind |-> "Stable",
      required_work_complete |-> TRUE,
      reference_snapshot |-> 42,
      snapshot_before_completion |-> 42,
      snapshot_after_choice |-> 5], [restarted |-> FALSE,
      exposes_transitional_interval |-> FALSE,
      transitional_kind |-> "Stable",
      required_work_complete |-> TRUE,
      reference_snapshot |-> 42,
      snapshot_before_completion |-> 42,
      snapshot_after_choice |-> 5]
  >>

(*
  @type: (() => Seq({ duplicate_effect_choice: Bool, effect_reconstructed_choice: Bool, g_new_before: Int, g_new_choice: Int, outbound_gate_before: Bool, outbound_gate_choice: Bool, rejected_keypackage_before: Bool, rejected_keypackage_choice: Bool, required_effect_before: Bool, required_effect_kind: Str, restart_point: Str, resumption_secret_before: Bool, resumption_secret_choice: Bool, second_g_new_mint_attempt: Bool }));
*)
RestartPreserveChoices ==
  <<
    [restart_point |-> "creator_g_new_welcome_publication",
      outbound_gate_before |-> TRUE,
      outbound_gate_choice |-> FALSE,
      g_new_before |-> 7,
      g_new_choice |-> 9,
      second_g_new_mint_attempt |-> TRUE,
      rejected_keypackage_before |-> TRUE,
      rejected_keypackage_choice |-> FALSE,
      resumption_secret_before |-> TRUE,
      resumption_secret_choice |-> FALSE,
      required_effect_kind |-> "notification",
      required_effect_before |-> TRUE,
      effect_reconstructed_choice |-> FALSE,
      duplicate_effect_choice |-> TRUE], [restart_point |->
        "joiner_validation_rejection",
      outbound_gate_before |-> FALSE,
      outbound_gate_choice |-> TRUE,
      g_new_before |-> 8,
      g_new_choice |-> 9,
      second_g_new_mint_attempt |-> TRUE,
      rejected_keypackage_before |-> TRUE,
      rejected_keypackage_choice |-> FALSE,
      resumption_secret_before |-> TRUE,
      resumption_secret_choice |-> FALSE,
      required_effect_kind |-> "tombstone",
      required_effect_before |-> TRUE,
      effect_reconstructed_choice |-> FALSE,
      duplicate_effect_choice |-> TRUE], [restart_point |-> "stable_no_effect",
      outbound_gate_before |-> FALSE,
      outbound_gate_choice |-> TRUE,
      g_new_before |-> 0,
      g_new_choice |-> 9,
      second_g_new_mint_attempt |-> FALSE,
      rejected_keypackage_before |-> FALSE,
      rejected_keypackage_choice |-> TRUE,
      resumption_secret_before |-> FALSE,
      resumption_secret_choice |-> TRUE,
      required_effect_kind |-> "none",
      required_effect_before |-> FALSE,
      effect_reconstructed_choice |-> FALSE,
      duplicate_effect_choice |-> FALSE]
  >>

(*
  @type: (({ deliver_despite_mismatch_choice: Bool, inner_pubkey_bytes: Int, mls_authenticated_sender_bytes: Int, pubkey_hex_valid: Bool, render_despite_mismatch_choice: Bool, structural_decode_ok: Bool }) => Bool);
*)
appAuthRule(x_202) ==
  (x_202["structural_decode_ok"] /\ x_202["pubkey_hex_valid"])
    /\ x_202["inner_pubkey_bytes"] = x_202["mls_authenticated_sender_bytes"]

(*
  @type: (({ kind_known: Bool, mls_state_valid: Bool, poll_event: Bool, poll_semantics_valid: Bool, poll_supported: Bool, reject_poll_choice: Bool, reject_unknown_choice: Bool, structurally_valid: Bool }) => Bool);
*)
appKindAcceptedRule(x_224) == x_224["structurally_valid"]

(*
  @type: (({ kind_known: Bool, mls_state_valid: Bool, poll_event: Bool, poll_semantics_valid: Bool, poll_supported: Bool, reject_poll_choice: Bool, reject_unknown_choice: Bool, structurally_valid: Bool }) => Bool);
*)
appKindPollIgnoredRule(x_242) ==
  x_242["poll_event"]
    /\ (~(x_242["poll_supported"]) \/ ~(x_242["poll_semantics_valid"]))

(*
  @type: (({ kind_known: Bool, mls_state_valid: Bool, poll_event: Bool, poll_semantics_valid: Bool, poll_supported: Bool, reject_poll_choice: Bool, reject_unknown_choice: Bool, structurally_valid: Bool }) => Bool);
*)
appKindMlsStateRejectedRule(x_251) == ~(x_251["mls_state_valid"])

(*
  @type: (({ depends_on_wire_choice: Bool, ignore_state_notification_choice: Bool, state_notification_present: Bool, wire_1210_received: Bool }) => Bool);
*)
kind1210KnownRule(x_259) == x_259["state_notification_present"]

(*
  @type: (({ depends_on_wire_choice: Bool, ignore_state_notification_choice: Bool, state_notification_present: Bool, wire_1210_received: Bool }) => Bool);
*)
kind1210DerivedRowRule(x_267) == x_267["state_notification_present"]

(*
  @type: (({ interpretation_kind: Str, interpretation_succeeds: Bool, invalidate_choice: Bool, rewrite_bytes_choice: Bool, state_bytes_before: Int, valid_state: Bool }) => Bool);
*)
interpretationInvalidatedRule(x_276) == ~(x_276["valid_state"])

(*
  @type: (({ interpretation_kind: Str, interpretation_succeeds: Bool, invalidate_choice: Bool, rewrite_bytes_choice: Bool, state_bytes_before: Int, valid_state: Bool }) => Int);
*)
interpretationBytesAfterRule(x_284) == x_284["state_bytes_before"]

(*
  @type: (({ interpretation_kind: Str, interpretation_succeeds: Bool, invalidate_choice: Bool, rewrite_bytes_choice: Bool, state_bytes_before: Int, valid_state: Bool }) => Bool);
*)
interpretationApplicationLevelRule(x_290) == TRUE

(*
  @type: (({ feature_kind: Str, mls_state_valid: Bool, profile_choice: Bool }) => Bool);
*)
profileRejectsRule(x_306) ==
  x_306["feature_kind"] = "app_ephemeral_proposal"
    \/ x_306["feature_kind"] = "safe_aad"

(*
  @type: (({ arrival_order_pref: Int, canonical_policy_pref: Int, fetch_order_pref: Int, local_receive_order_pref: Int, outer_event_id_pref: Int, subscription_order_pref: Int, timestamp_pref: Int, transport_source_pref: Int, use_transport_choice: Bool }) => Int);
*)
transportBranchSelectedRule(x_333) == x_333["canonical_policy_pref"]

(*
  @type: (({ arrival_order_pref: Int, canonical_policy_pref: Int, fetch_order_pref: Int, local_receive_order_pref: Int, outer_event_id_pref: Int, subscription_order_pref: Int, timestamp_pref: Int, transport_source_pref: Int, use_transport_choice: Bool }) => Bool);
*)
transportBranchChosenByTransportRule(x_339) == FALSE

(*
  @type: (({ arrival_order_pref: Int, canonical_policy_pref: Int, fetch_order_pref: Int, local_receive_order_pref: Int, outer_event_id_pref: Int, subscription_order_pref: Int, timestamp_pref: Int, transport_source_pref: Int, use_transport_choice: Bool }) => Bool);
*)
transportBranchChosenByPolicyRule(x_345) == TRUE

(*
  @type: (({ binding_declares_one_target_satisfies: Bool, binding_supports_redundant: Bool, independently_selectable_targets: Int, one_success_cancels_fanout_choice: Bool, optional_acceleration_exempt: Bool, required_first_attempt_fanout: Int, required_group_delivery: Bool, successful_targets: Int }) => Bool);
*)
redundantBindingCompliantRule(x_376) ==
  IF x_376["required_group_delivery"]
  THEN x_376["binding_supports_redundant"]
    /\ x_376["independently_selectable_targets"] >= 2
  ELSE x_376["optional_acceleration_exempt"]
    \/ (x_376["binding_supports_redundant"]
      /\ x_376["independently_selectable_targets"] >= 2)

(*
  @type: (({ binding_declares_one_target_satisfies: Bool, binding_supports_redundant: Bool, independently_selectable_targets: Int, one_success_cancels_fanout_choice: Bool, optional_acceleration_exempt: Bool, required_first_attempt_fanout: Int, required_group_delivery: Bool, successful_targets: Int }) => Bool);
*)
redundantPublishSatisfiedRule(x_397) ==
  IF x_397["binding_declares_one_target_satisfies"]
  THEN x_397["successful_targets"] >= 1
  ELSE x_397["successful_targets"] >= x_397["required_first_attempt_fanout"]

(*
  @type: (({ binding_declares_one_target_satisfies: Bool, binding_supports_redundant: Bool, independently_selectable_targets: Int, one_success_cancels_fanout_choice: Bool, optional_acceleration_exempt: Bool, required_first_attempt_fanout: Int, required_group_delivery: Bool, successful_targets: Int }) => Bool);
*)
redundantFanoutCancelledRule(x_403) == FALSE

(*
  @type: (({ define_over_transport_choice: Bool, envelope_id: Int, inner_payload_id: Int, mls_message_bytes: Int, transport_evidence_id: Int }) => Int);
*)
messageIdValueRule(x_429) == x_429["mls_message_bytes"] * 31 + 7

(*
  @type: (({ exposes_transitional_interval: Bool, reference_snapshot: Int, required_work_complete: Bool, restarted: Bool, snapshot_after_choice: Int, snapshot_before_completion: Int, transitional_kind: Str }) => Bool);
*)
restartEquivIntervalAllowedRule(x_465) ==
  (x_465["restarted"] /\ x_465["exposes_transitional_interval"])
    /\ (((x_465["transitional_kind"] = "PendingPublish"
          \/ x_465["transitional_kind"] = "Merging")
        \/ x_465["transitional_kind"] = "Recovering")
      \/ x_465["transitional_kind"] = "Blocked")

(*
  @type: (({ exposes_transitional_interval: Bool, reference_snapshot: Int, required_work_complete: Bool, restarted: Bool, snapshot_after_choice: Int, snapshot_before_completion: Int, transitional_kind: Str }) => Int);
*)
restartEquivSnapshotAfterRule(x_480) ==
  IF x_480["required_work_complete"]
  THEN x_480["reference_snapshot"]
  ELSE x_480["snapshot_before_completion"]

(*
  @type: (({ duplicate_effect_choice: Bool, effect_reconstructed_choice: Bool, g_new_before: Int, g_new_choice: Int, outbound_gate_before: Bool, outbound_gate_choice: Bool, rejected_keypackage_before: Bool, rejected_keypackage_choice: Bool, required_effect_before: Bool, required_effect_kind: Str, restart_point: Str, resumption_secret_before: Bool, resumption_secret_choice: Bool, second_g_new_mint_attempt: Bool }) => Bool);
*)
restartPreserveOutboundGateAfterRule(x_488) == x_488["outbound_gate_before"]

(*
  @type: (({ duplicate_effect_choice: Bool, effect_reconstructed_choice: Bool, g_new_before: Int, g_new_choice: Int, outbound_gate_before: Bool, outbound_gate_choice: Bool, rejected_keypackage_before: Bool, rejected_keypackage_choice: Bool, required_effect_before: Bool, required_effect_kind: Str, restart_point: Str, resumption_secret_before: Bool, resumption_secret_choice: Bool, second_g_new_mint_attempt: Bool }) => Int);
*)
restartPreserveGNewAfterRule(x_496) == x_496["g_new_before"]

(*
  @type: (({ duplicate_effect_choice: Bool, effect_reconstructed_choice: Bool, g_new_before: Int, g_new_choice: Int, outbound_gate_before: Bool, outbound_gate_choice: Bool, rejected_keypackage_before: Bool, rejected_keypackage_choice: Bool, required_effect_before: Bool, required_effect_kind: Str, restart_point: Str, resumption_secret_before: Bool, resumption_secret_choice: Bool, second_g_new_mint_attempt: Bool }) => Bool);
*)
restartPreserveRejectedKeyPackageAfterRule(x_504) ==
  x_504["rejected_keypackage_before"]

(*
  @type: (({ duplicate_effect_choice: Bool, effect_reconstructed_choice: Bool, g_new_before: Int, g_new_choice: Int, outbound_gate_before: Bool, outbound_gate_choice: Bool, rejected_keypackage_before: Bool, rejected_keypackage_choice: Bool, required_effect_before: Bool, required_effect_kind: Str, restart_point: Str, resumption_secret_before: Bool, resumption_secret_choice: Bool, second_g_new_mint_attempt: Bool }) => Bool);
*)
restartPreserveResumptionSecretAfterRule(x_512) ==
  x_512["resumption_secret_before"]

(*
  @type: (({ duplicate_effect_choice: Bool, effect_reconstructed_choice: Bool, g_new_before: Int, g_new_choice: Int, outbound_gate_before: Bool, outbound_gate_choice: Bool, rejected_keypackage_before: Bool, rejected_keypackage_choice: Bool, required_effect_before: Bool, required_effect_kind: Str, restart_point: Str, resumption_secret_before: Bool, resumption_secret_choice: Bool, second_g_new_mint_attempt: Bool }) => Bool);
*)
restartPreserveEffectRequiredRule(x_532) ==
  (x_532["required_effect_kind"] = "notification"
      \/ x_532["required_effect_kind"] = "tombstone")
    /\ x_532["required_effect_before"]

(*
  @type: (({ duplicate_effect_choice: Bool, effect_reconstructed_choice: Bool, g_new_before: Int, g_new_choice: Int, outbound_gate_before: Bool, outbound_gate_choice: Bool, rejected_keypackage_before: Bool, rejected_keypackage_choice: Bool, required_effect_before: Bool, required_effect_kind: Str, restart_point: Str, resumption_secret_before: Bool, resumption_secret_choice: Bool, second_g_new_mint_attempt: Bool }) => Bool);
*)
restartPreserveDuplicateEffectRule(x_550) == FALSE

(*
  @type: (() => Seq({ deliver_despite_mismatch_choice: Bool, inner_pubkey_bytes: Int, mls_authenticated_sender_bytes: Int, pubkey_hex_valid: Bool, render_despite_mismatch_choice: Bool, structural_decode_ok: Bool }));
*)
AppAuthChoices ==
  <<
    [structural_decode_ok |-> TRUE,
      pubkey_hex_valid |-> TRUE,
      inner_pubkey_bytes |-> 42,
      mls_authenticated_sender_bytes |-> 42,
      deliver_despite_mismatch_choice |-> FALSE,
      render_despite_mismatch_choice |-> FALSE], [structural_decode_ok |-> TRUE,
      pubkey_hex_valid |-> TRUE,
      inner_pubkey_bytes |-> 42,
      mls_authenticated_sender_bytes |-> 42,
      deliver_despite_mismatch_choice |-> TRUE,
      render_despite_mismatch_choice |-> TRUE], [structural_decode_ok |-> TRUE,
      pubkey_hex_valid |-> FALSE,
      inner_pubkey_bytes |-> 42,
      mls_authenticated_sender_bytes |-> 42,
      deliver_despite_mismatch_choice |-> TRUE,
      render_despite_mismatch_choice |-> TRUE], [structural_decode_ok |-> TRUE,
      pubkey_hex_valid |-> TRUE,
      inner_pubkey_bytes |-> 42,
      mls_authenticated_sender_bytes |-> 43,
      deliver_despite_mismatch_choice |-> TRUE,
      render_despite_mismatch_choice |-> TRUE], [structural_decode_ok |-> FALSE,
      pubkey_hex_valid |-> TRUE,
      inner_pubkey_bytes |-> 42,
      mls_authenticated_sender_bytes |-> 42,
      deliver_despite_mismatch_choice |-> TRUE,
      render_despite_mismatch_choice |-> TRUE]
  >>

(*
  @type: (() => Seq({ kind_known: Bool, mls_state_valid: Bool, poll_event: Bool, poll_semantics_valid: Bool, poll_supported: Bool, reject_poll_choice: Bool, reject_unknown_choice: Bool, structurally_valid: Bool }));
*)
AppKindChoices ==
  <<
    [structurally_valid |-> TRUE,
      kind_known |-> TRUE,
      poll_event |-> FALSE,
      poll_supported |-> TRUE,
      poll_semantics_valid |-> TRUE,
      mls_state_valid |-> TRUE,
      reject_unknown_choice |-> FALSE,
      reject_poll_choice |-> FALSE], [structurally_valid |-> TRUE,
      kind_known |-> FALSE,
      poll_event |-> FALSE,
      poll_supported |-> TRUE,
      poll_semantics_valid |-> TRUE,
      mls_state_valid |-> TRUE,
      reject_unknown_choice |-> TRUE,
      reject_poll_choice |-> FALSE], [structurally_valid |-> TRUE,
      kind_known |-> TRUE,
      poll_event |-> TRUE,
      poll_supported |-> FALSE,
      poll_semantics_valid |-> TRUE,
      mls_state_valid |-> TRUE,
      reject_unknown_choice |-> FALSE,
      reject_poll_choice |-> TRUE], [structurally_valid |-> TRUE,
      kind_known |-> TRUE,
      poll_event |-> TRUE,
      poll_supported |-> TRUE,
      poll_semantics_valid |-> FALSE,
      mls_state_valid |-> TRUE,
      reject_unknown_choice |-> FALSE,
      reject_poll_choice |-> TRUE], [structurally_valid |-> FALSE,
      kind_known |-> TRUE,
      poll_event |-> FALSE,
      poll_supported |-> TRUE,
      poll_semantics_valid |-> TRUE,
      mls_state_valid |-> TRUE,
      reject_unknown_choice |-> FALSE,
      reject_poll_choice |-> FALSE], [structurally_valid |-> TRUE,
      kind_known |-> TRUE,
      poll_event |-> TRUE,
      poll_supported |-> FALSE,
      poll_semantics_valid |-> FALSE,
      mls_state_valid |-> FALSE,
      reject_unknown_choice |-> FALSE,
      reject_poll_choice |-> TRUE]
  >>

(*
  @type: (() => Seq({ depends_on_wire_choice: Bool, ignore_state_notification_choice: Bool, state_notification_present: Bool, wire_1210_received: Bool }));
*)
Kind1210Choices ==
  <<
    [wire_1210_received |-> FALSE,
      state_notification_present |-> TRUE,
      depends_on_wire_choice |-> TRUE,
      ignore_state_notification_choice |-> FALSE], [wire_1210_received |-> TRUE,
      state_notification_present |-> FALSE,
      depends_on_wire_choice |-> TRUE,
      ignore_state_notification_choice |-> FALSE], [wire_1210_received |-> TRUE,
      state_notification_present |-> TRUE,
      depends_on_wire_choice |-> FALSE,
      ignore_state_notification_choice |-> FALSE], [wire_1210_received |-> FALSE,
      state_notification_present |-> FALSE,
      depends_on_wire_choice |-> FALSE,
      ignore_state_notification_choice |-> TRUE]
  >>

(*
  @type: (() => Seq({ interpretation_kind: Str, interpretation_succeeds: Bool, invalidate_choice: Bool, rewrite_bytes_choice: Bool, state_bytes_before: Int, valid_state: Bool }));
*)
InterpretationChoices ==
  <<
    [valid_state |-> TRUE,
      state_bytes_before |-> 100,
      interpretation_kind |-> "utf8_text",
      interpretation_succeeds |-> FALSE,
      invalidate_choice |-> TRUE,
      rewrite_bytes_choice |-> TRUE], [valid_state |-> TRUE,
      state_bytes_before |-> 100,
      interpretation_kind |-> "width_height_pair",
      interpretation_succeeds |-> FALSE,
      invalidate_choice |-> TRUE,
      rewrite_bytes_choice |-> TRUE], [valid_state |-> TRUE,
      state_bytes_before |-> 100,
      interpretation_kind |-> "utf8_text",
      interpretation_succeeds |-> TRUE,
      invalidate_choice |-> FALSE,
      rewrite_bytes_choice |-> TRUE], [valid_state |-> FALSE,
      state_bytes_before |-> 100,
      interpretation_kind |-> "other",
      interpretation_succeeds |-> FALSE,
      invalidate_choice |-> FALSE,
      rewrite_bytes_choice |-> FALSE]
  >>

(*
  @type: (() => Seq({ feature_kind: Str, mls_state_valid: Bool, profile_choice: Bool }));
*)
ProfileChoices ==
  <<
    [feature_kind |-> "app_ephemeral_proposal",
      profile_choice |-> TRUE,
      mls_state_valid |-> TRUE], [feature_kind |-> "app_ephemeral_proposal",
      profile_choice |-> FALSE,
      mls_state_valid |-> TRUE], [feature_kind |-> "safe_aad",
      profile_choice |-> TRUE,
      mls_state_valid |-> TRUE], [feature_kind |-> "app_data_update",
      profile_choice |-> TRUE,
      mls_state_valid |-> TRUE], [feature_kind |-> "other_component",
      profile_choice |-> FALSE,
      mls_state_valid |-> TRUE]
  >>

(*
  @type: (() => Seq({ arrival_order_pref: Int, canonical_policy_pref: Int, fetch_order_pref: Int, local_receive_order_pref: Int, outer_event_id_pref: Int, subscription_order_pref: Int, timestamp_pref: Int, transport_source_pref: Int, use_transport_choice: Bool }));
*)
TransportBranchChoices ==
  <<
    [arrival_order_pref |-> 2,
      timestamp_pref |-> 2,
      outer_event_id_pref |-> 2,
      fetch_order_pref |-> 2,
      subscription_order_pref |-> 2,
      local_receive_order_pref |-> 2,
      transport_source_pref |-> 2,
      canonical_policy_pref |-> 1,
      use_transport_choice |-> TRUE], [arrival_order_pref |-> 1,
      timestamp_pref |-> 1,
      outer_event_id_pref |-> 1,
      fetch_order_pref |-> 1,
      subscription_order_pref |-> 1,
      local_receive_order_pref |-> 1,
      transport_source_pref |-> 1,
      canonical_policy_pref |-> 2,
      use_transport_choice |-> TRUE], [arrival_order_pref |-> 3,
      timestamp_pref |-> 3,
      outer_event_id_pref |-> 3,
      fetch_order_pref |-> 3,
      subscription_order_pref |-> 3,
      local_receive_order_pref |-> 3,
      transport_source_pref |-> 3,
      canonical_policy_pref |-> 3,
      use_transport_choice |-> FALSE]
  >>

VARIABLE
  (*
    @type: { app_auth_events: Seq({ authentication_ok: Bool, delivered: Bool, dropped: Bool, input: { deliver_despite_mismatch_choice: Bool, inner_pubkey_bytes: Int, mls_authenticated_sender_bytes: Int, pubkey_hex_valid: Bool, render_despite_mismatch_choice: Bool, structural_decode_ok: Bool }, rendered: Bool }), app_kind_events: Seq({ input: { kind_known: Bool, mls_state_valid: Bool, poll_event: Bool, poll_semantics_valid: Bool, poll_supported: Bool, reject_poll_choice: Bool, reject_unknown_choice: Bool, structurally_valid: Bool }, mls_state_rejected: Bool, payload_accepted: Bool, poll_semantics_ignored: Bool }), interpretation_events: Seq({ application_level: Bool, input: { interpretation_kind: Str, interpretation_succeeds: Bool, invalidate_choice: Bool, rewrite_bytes_choice: Bool, state_bytes_before: Int, valid_state: Bool }, state_bytes_after: Int, state_invalidated: Bool }), kind_1210_events: Seq({ derived_notification_row: Bool, group_state_change_known: Bool, input: { depends_on_wire_choice: Bool, ignore_state_notification_choice: Bool, state_notification_present: Bool, wire_1210_received: Bool } }), message_id_events: Seq({ defined_over_mls_bytes: Bool, input: { define_over_transport_choice: Bool, envelope_id: Int, inner_payload_id: Int, mls_message_bytes: Int, transport_evidence_id: Int }, message_id: Int, transport_used: Bool }), profile_events: Seq({ accepted: Bool, input: { feature_kind: Str, mls_state_valid: Bool, profile_choice: Bool }, profile_rejects: Bool, rejected: Bool }), redundant_events: Seq({ additional_fanout_cancelled: Bool, binding_compliant: Bool, first_attempt_targets_after: Int, input: { binding_declares_one_target_satisfies: Bool, binding_supports_redundant: Bool, independently_selectable_targets: Int, one_success_cancels_fanout_choice: Bool, optional_acceleration_exempt: Bool, required_first_attempt_fanout: Int, required_group_delivery: Bool, successful_targets: Int }, publish_obligation_satisfied: Bool }), restart_equiv_events: Seq({ input: { exposes_transitional_interval: Bool, reference_snapshot: Int, required_work_complete: Bool, restarted: Bool, snapshot_after_choice: Int, snapshot_before_completion: Int, transitional_kind: Str }, interval_may_be_longer: Bool, snapshot_after: Int, snapshot_matches_reference: Bool }), restart_preserve_events: Seq({ duplicate_effect: Bool, effect_reconstructed: Bool, g_new_after: Int, input: { duplicate_effect_choice: Bool, effect_reconstructed_choice: Bool, g_new_before: Int, g_new_choice: Int, outbound_gate_before: Bool, outbound_gate_choice: Bool, rejected_keypackage_before: Bool, rejected_keypackage_choice: Bool, required_effect_before: Bool, required_effect_kind: Str, restart_point: Str, resumption_secret_before: Bool, resumption_secret_choice: Bool, second_g_new_mint_attempt: Bool }, no_second_divergent_g_new: Bool, outbound_gate_after: Bool, outbound_gate_preserved: Bool, rejected_keypackage_after: Bool, rejected_keypackage_preserved: Bool, resumption_secret_after: Bool, resumption_secret_preserved: Bool }), transport_branch_events: Seq({ chosen_by_policy: Bool, chosen_by_transport: Bool, input: { arrival_order_pref: Int, canonical_policy_pref: Int, fetch_order_pref: Int, local_receive_order_pref: Int, outer_event_id_pref: Int, subscription_order_pref: Int, timestamp_pref: Int, transport_source_pref: Int, use_transport_choice: Bool }, selected_branch: Int }) };
  *)
  s

(*
  @type: (({ deliver_despite_mismatch_choice: Bool, inner_pubkey_bytes: Int, mls_authenticated_sender_bytes: Int, pubkey_hex_valid: Bool, render_despite_mismatch_choice: Bool, structural_decode_ok: Bool }) => Bool);
*)
appAuthDeliveredRule(x_209) == appAuthRule(x_209)

(*
  @type: (({ deliver_despite_mismatch_choice: Bool, inner_pubkey_bytes: Int, mls_authenticated_sender_bytes: Int, pubkey_hex_valid: Bool, render_despite_mismatch_choice: Bool, structural_decode_ok: Bool }) => Bool);
*)
appAuthRenderedRule(x_216) == appAuthRule(x_216)

(*
  @type: (({ feature_kind: Str, mls_state_valid: Bool, profile_choice: Bool }) => Bool);
*)
profileAcceptedRule(x_318) ==
  x_318["profile_choice"] /\ ~(profileRejectsRule(x_318))

(*
  @type: (({ feature_kind: Str, mls_state_valid: Bool, profile_choice: Bool }) => Bool);
*)
profileRejectedRule(x_325) == profileRejectsRule(x_325)

(*
  @type: (({ binding_declares_one_target_satisfies: Bool, binding_supports_redundant: Bool, independently_selectable_targets: Int, one_success_cancels_fanout_choice: Bool, optional_acceleration_exempt: Bool, required_first_attempt_fanout: Int, required_group_delivery: Bool, successful_targets: Int }) => Int);
*)
redundantFirstAttemptTargetsAfterRule(x_417) ==
  IF redundantFanoutCancelledRule(x_417)
  THEN x_417["successful_targets"]
  ELSE x_417["required_first_attempt_fanout"]

(*
  @type: (({ duplicate_effect_choice: Bool, effect_reconstructed_choice: Bool, g_new_before: Int, g_new_choice: Int, outbound_gate_before: Bool, outbound_gate_choice: Bool, rejected_keypackage_before: Bool, rejected_keypackage_choice: Bool, required_effect_before: Bool, required_effect_kind: Str, restart_point: Str, resumption_secret_before: Bool, resumption_secret_choice: Bool, second_g_new_mint_attempt: Bool }) => Bool);
*)
restartPreserveEffectReconstructedRule(x_544) ==
  IF restartPreserveEffectRequiredRule(x_544)
  THEN TRUE
  ELSE x_544["effect_reconstructed_choice"]

(*
  @type: (() => Bool);
*)
init ==
  s
      = [app_auth_events |-> <<>>,
        app_kind_events |-> <<>>,
        kind_1210_events |-> <<>>,
        interpretation_events |-> <<>>,
        profile_events |-> <<>>,
        transport_branch_events |-> <<>>,
        redundant_events |-> <<>>,
        message_id_events |-> <<>>,
        restart_equiv_events |-> <<>>,
        restart_preserve_events |-> <<>>]

(*
  @type: (({ kind_known: Bool, mls_state_valid: Bool, poll_event: Bool, poll_semantics_valid: Bool, poll_supported: Bool, reject_poll_choice: Bool, reject_unknown_choice: Bool, structurally_valid: Bool }) => Bool);
*)
attemptAppKind(x_1342) ==
  LET (*
    @type: (() => { input: { kind_known: Bool, mls_state_valid: Bool, poll_event: Bool, poll_semantics_valid: Bool, poll_supported: Bool, reject_poll_choice: Bool, reject_unknown_choice: Bool, structurally_valid: Bool }, mls_state_rejected: Bool, payload_accepted: Bool, poll_semantics_ignored: Bool });
  *)
  ev ==
    [input |-> x_1342,
      payload_accepted |-> appKindAcceptedRule(x_1342),
      poll_semantics_ignored |-> appKindPollIgnoredRule(x_1342),
      mls_state_rejected |-> appKindMlsStateRejectedRule(x_1342)]
  IN
  s' := [ s EXCEPT !["app_kind_events"] = Append(s["app_kind_events"], (ev)) ]

(*
  @type: (({ depends_on_wire_choice: Bool, ignore_state_notification_choice: Bool, state_notification_present: Bool, wire_1210_received: Bool }) => Bool);
*)
attemptKind1210(x_1370) ==
  LET (*
    @type: (() => { derived_notification_row: Bool, group_state_change_known: Bool, input: { depends_on_wire_choice: Bool, ignore_state_notification_choice: Bool, state_notification_present: Bool, wire_1210_received: Bool } });
  *)
  ev ==
    [input |-> x_1370,
      group_state_change_known |-> kind1210KnownRule(x_1370),
      derived_notification_row |-> kind1210DerivedRowRule(x_1370)]
  IN
  s' := [ s EXCEPT !["kind_1210_events"] = Append(s["kind_1210_events"], (ev)) ]

(*
  @type: (({ interpretation_kind: Str, interpretation_succeeds: Bool, invalidate_choice: Bool, rewrite_bytes_choice: Bool, state_bytes_before: Int, valid_state: Bool }) => Bool);
*)
attemptInterpretation(x_1401) ==
  LET (*
    @type: (() => { application_level: Bool, input: { interpretation_kind: Str, interpretation_succeeds: Bool, invalidate_choice: Bool, rewrite_bytes_choice: Bool, state_bytes_before: Int, valid_state: Bool }, state_bytes_after: Int, state_invalidated: Bool });
  *)
  ev ==
    [input |-> x_1401,
      state_invalidated |-> interpretationInvalidatedRule(x_1401),
      state_bytes_after |-> interpretationBytesAfterRule(x_1401),
      application_level |-> interpretationApplicationLevelRule(x_1401)]
  IN
  s'
      := [
        s EXCEPT
          !["interpretation_events"] = Append(s["interpretation_events"], (ev))
      ]

(*
  @type: (({ arrival_order_pref: Int, canonical_policy_pref: Int, fetch_order_pref: Int, local_receive_order_pref: Int, outer_event_id_pref: Int, subscription_order_pref: Int, timestamp_pref: Int, transport_source_pref: Int, use_transport_choice: Bool }) => Bool);
*)
attemptTransportBranch(x_1463) ==
  LET (*
    @type: (() => { chosen_by_policy: Bool, chosen_by_transport: Bool, input: { arrival_order_pref: Int, canonical_policy_pref: Int, fetch_order_pref: Int, local_receive_order_pref: Int, outer_event_id_pref: Int, subscription_order_pref: Int, timestamp_pref: Int, transport_source_pref: Int, use_transport_choice: Bool }, selected_branch: Int });
  *)
  ev ==
    [input |-> x_1463,
      selected_branch |-> transportBranchSelectedRule(x_1463),
      chosen_by_transport |-> transportBranchChosenByTransportRule(x_1463),
      chosen_by_policy |-> transportBranchChosenByPolicyRule(x_1463)]
  IN
  s'
      := [
        s EXCEPT
          !["transport_branch_events"] =
            Append(s["transport_branch_events"], (ev))
      ]

(*
  @type: (({ define_over_transport_choice: Bool, envelope_id: Int, inner_payload_id: Int, mls_message_bytes: Int, transport_evidence_id: Int }) => Bool);
*)
attemptMessageId(x_1553) ==
  LET (*@type: (() => Int); *) mid == messageIdValueRule(x_1553) IN
  LET (*
    @type: (() => { defined_over_mls_bytes: Bool, input: { define_over_transport_choice: Bool, envelope_id: Int, inner_payload_id: Int, mls_message_bytes: Int, transport_evidence_id: Int }, message_id: Int, transport_used: Bool });
  *)
  ev ==
    [input |-> x_1553,
      message_id |-> mid,
      defined_over_mls_bytes |-> mid = x_1553["mls_message_bytes"] * 31 + 7,
      transport_used |->
        mid = x_1553["transport_evidence_id"] * 31 + 7
          /\ x_1553["transport_evidence_id"] /= x_1553["mls_message_bytes"]]
  IN
  s'
      := [
        s EXCEPT
          !["message_id_events"] = Append(s["message_id_events"], (ev))
      ]

(*
  @type: (({ exposes_transitional_interval: Bool, reference_snapshot: Int, required_work_complete: Bool, restarted: Bool, snapshot_after_choice: Int, snapshot_before_completion: Int, transitional_kind: Str }) => Bool);
*)
attemptRestartEquiv(x_1590) ==
  LET (*@type: (() => Int); *) snap == restartEquivSnapshotAfterRule(x_1590) IN
  LET (*
    @type: (() => { input: { exposes_transitional_interval: Bool, reference_snapshot: Int, required_work_complete: Bool, restarted: Bool, snapshot_after_choice: Int, snapshot_before_completion: Int, transitional_kind: Str }, interval_may_be_longer: Bool, snapshot_after: Int, snapshot_matches_reference: Bool });
  *)
  ev ==
    [input |-> x_1590,
      interval_may_be_longer |-> restartEquivIntervalAllowedRule(x_1590),
      snapshot_after |-> snap,
      snapshot_matches_reference |-> snap = x_1590["reference_snapshot"]]
  IN
  s'
      := [
        s EXCEPT
          !["restart_equiv_events"] = Append(s["restart_equiv_events"], (ev))
      ]

(*
  @type: (({ deliver_despite_mismatch_choice: Bool, inner_pubkey_bytes: Int, mls_authenticated_sender_bytes: Int, pubkey_hex_valid: Bool, render_despite_mismatch_choice: Bool, structural_decode_ok: Bool }) => Bool);
*)
attemptAppAuth(x_1311) ==
  LET (*@type: (() => Bool); *) ok == appAuthRule(x_1311) IN
  LET (*
    @type: (() => { authentication_ok: Bool, delivered: Bool, dropped: Bool, input: { deliver_despite_mismatch_choice: Bool, inner_pubkey_bytes: Int, mls_authenticated_sender_bytes: Int, pubkey_hex_valid: Bool, render_despite_mismatch_choice: Bool, structural_decode_ok: Bool }, rendered: Bool });
  *)
  ev ==
    [input |-> x_1311,
      authentication_ok |-> ok,
      dropped |-> ~ok,
      delivered |-> appAuthDeliveredRule(x_1311),
      rendered |-> appAuthRenderedRule(x_1311)]
  IN
  s' := [ s EXCEPT !["app_auth_events"] = Append(s["app_auth_events"], (ev)) ]

(*
  @type: (({ feature_kind: Str, mls_state_valid: Bool, profile_choice: Bool }) => Bool);
*)
attemptProfile(x_1432) ==
  LET (*
    @type: (() => { accepted: Bool, input: { feature_kind: Str, mls_state_valid: Bool, profile_choice: Bool }, profile_rejects: Bool, rejected: Bool });
  *)
  ev ==
    [input |-> x_1432,
      profile_rejects |-> profileRejectsRule(x_1432),
      accepted |-> profileAcceptedRule(x_1432),
      rejected |-> profileRejectedRule(x_1432)]
  IN
  s' := [ s EXCEPT !["profile_events"] = Append(s["profile_events"], (ev)) ]

(*
  @type: (({ binding_declares_one_target_satisfies: Bool, binding_supports_redundant: Bool, independently_selectable_targets: Int, one_success_cancels_fanout_choice: Bool, optional_acceleration_exempt: Bool, required_first_attempt_fanout: Int, required_group_delivery: Bool, successful_targets: Int }) => Bool);
*)
attemptRedundant(x_1497) ==
  LET (*
    @type: (() => { additional_fanout_cancelled: Bool, binding_compliant: Bool, first_attempt_targets_after: Int, input: { binding_declares_one_target_satisfies: Bool, binding_supports_redundant: Bool, independently_selectable_targets: Int, one_success_cancels_fanout_choice: Bool, optional_acceleration_exempt: Bool, required_first_attempt_fanout: Int, required_group_delivery: Bool, successful_targets: Int }, publish_obligation_satisfied: Bool });
  *)
  ev ==
    [input |-> x_1497,
      binding_compliant |-> redundantBindingCompliantRule(x_1497),
      publish_obligation_satisfied |-> redundantPublishSatisfiedRule(x_1497),
      additional_fanout_cancelled |-> redundantFanoutCancelledRule(x_1497),
      first_attempt_targets_after |->
        redundantFirstAttemptTargetsAfterRule(x_1497)]
  IN
  s' := [ s EXCEPT !["redundant_events"] = Append(s["redundant_events"], (ev)) ]

(*
  @type: (({ duplicate_effect_choice: Bool, effect_reconstructed_choice: Bool, g_new_before: Int, g_new_choice: Int, outbound_gate_before: Bool, outbound_gate_choice: Bool, rejected_keypackage_before: Bool, rejected_keypackage_choice: Bool, required_effect_before: Bool, required_effect_kind: Str, restart_point: Str, resumption_secret_before: Bool, resumption_secret_choice: Bool, second_g_new_mint_attempt: Bool }) => Bool);
*)
attemptRestartPreserve(x_1666) ==
  LET (*
    @type: (() => Bool);
  *)
  gateAfter == restartPreserveOutboundGateAfterRule(x_1666)
  IN
  LET (*
    @type: (() => Int);
  *)
  gNewAfter == restartPreserveGNewAfterRule(x_1666)
  IN
  LET (*
    @type: (() => Bool);
  *)
  kpAfter == restartPreserveRejectedKeyPackageAfterRule(x_1666)
  IN
  LET (*
    @type: (() => Bool);
  *)
  secretAfter == restartPreserveResumptionSecretAfterRule(x_1666)
  IN
  LET (*
    @type: (() => { duplicate_effect: Bool, effect_reconstructed: Bool, g_new_after: Int, input: { duplicate_effect_choice: Bool, effect_reconstructed_choice: Bool, g_new_before: Int, g_new_choice: Int, outbound_gate_before: Bool, outbound_gate_choice: Bool, rejected_keypackage_before: Bool, rejected_keypackage_choice: Bool, required_effect_before: Bool, required_effect_kind: Str, restart_point: Str, resumption_secret_before: Bool, resumption_secret_choice: Bool, second_g_new_mint_attempt: Bool }, no_second_divergent_g_new: Bool, outbound_gate_after: Bool, outbound_gate_preserved: Bool, rejected_keypackage_after: Bool, rejected_keypackage_preserved: Bool, resumption_secret_after: Bool, resumption_secret_preserved: Bool });
  *)
  ev ==
    [input |-> x_1666,
      outbound_gate_after |-> gateAfter,
      outbound_gate_preserved |-> gateAfter = x_1666["outbound_gate_before"],
      g_new_after |-> gNewAfter,
      no_second_divergent_g_new |-> gNewAfter = x_1666["g_new_before"],
      rejected_keypackage_after |-> kpAfter,
      rejected_keypackage_preserved |->
        kpAfter = x_1666["rejected_keypackage_before"],
      resumption_secret_after |-> secretAfter,
      resumption_secret_preserved |->
        secretAfter = x_1666["resumption_secret_before"],
      effect_reconstructed |-> restartPreserveEffectReconstructedRule(x_1666),
      duplicate_effect |-> restartPreserveDuplicateEffectRule(x_1666)]
  IN
  s'
      := [
        s EXCEPT
          !["restart_preserve_events"] =
            Append(s["restart_preserve_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomAppKind ==
  \E i \in 0 .. Len((AppKindChoices)) - 1:
    attemptAppKind((AppKindChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomKind1210 ==
  \E i \in 0 .. Len((Kind1210Choices)) - 1:
    attemptKind1210((Kind1210Choices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomInterpretation ==
  \E i \in 0 .. Len((InterpretationChoices)) - 1:
    attemptInterpretation((InterpretationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomTransportBranch ==
  \E i \in 0 .. Len((TransportBranchChoices)) - 1:
    attemptTransportBranch((TransportBranchChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomMessageId ==
  \E i \in 0 .. Len((MessageIdChoices)) - 1:
    attemptMessageId((MessageIdChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRestartEquiv ==
  \E i \in 0 .. Len((RestartEquivChoices)) - 1:
    attemptRestartEquiv((RestartEquivChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
randomAppAuth ==
  \E i \in 0 .. Len((AppAuthChoices)) - 1:
    attemptAppAuth((AppAuthChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomProfile ==
  \E i \in 0 .. Len((ProfileChoices)) - 1:
    attemptProfile((ProfileChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRedundant ==
  \E i \in 0 .. Len((RedundantChoices)) - 1:
    attemptRedundant((RedundantChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRestartPreserve ==
  \E i \in 0 .. Len((RestartPreserveChoices)) - 1:
    attemptRestartPreserve((RestartPreserveChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomAppAuth
    \/ randomAppKind
    \/ randomKind1210
    \/ randomInterpretation
    \/ randomProfile
    \/ randomTransportBranch
    \/ randomRedundant
    \/ randomMessageId
    \/ randomRestartEquiv
    \/ randomRestartPreserve

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
