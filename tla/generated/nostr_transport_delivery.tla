----------------------- MODULE nostr_transport_delivery -----------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (({ fetched_from_one_or_more_relays_in_routing_state: Bool, filter_replaces_signed_event_and_exact_h_validation: Bool, h_filter_matches_current_routing_id: Bool, h_filter_matches_prior_required_routing_id: Bool, subscription_kind: Str }) => Bool);
*)
filterReplacesValidationRule(x_1002) == FALSE

(*
  @type: (({ any_added_keypackage_lacks_0xf2e1: Bool, every_added_keypackage_advertises_0xf2e1: Bool, external_ratchet_tree_used: Bool, serialized_welcome_size_above_64kib_threshold: Bool, stays_inline: Bool, welcome_envelope: Str }) => Bool);
*)
externalTreeShouldRule(x_1019) ==
  (x_1019["serialized_welcome_size_above_64kib_threshold"]
      /\ x_1019["every_added_keypackage_advertises_0xf2e1"])
    /\ ~(x_1019["any_added_keypackage_lacks_0xf2e1"])

(*
  @type: (({ any_added_keypackage_lacks_0xf2e1: Bool, every_added_keypackage_advertises_0xf2e1: Bool, external_ratchet_tree_used: Bool, serialized_welcome_size_above_64kib_threshold: Bool, stays_inline: Bool, welcome_envelope: Str }) => Bool);
*)
mustStayInlineRule(x_1031) ==
  x_1031["serialized_welcome_size_above_64kib_threshold"]
    /\ x_1031["any_added_keypackage_lacks_0xf2e1"]

(*
  @type: (() => Seq({ authored_by_keypackage_owner_account: Bool, content_is_base64_mls_key_package: Bool, private_init_key_published: Bool, signed_as_normal_nostr_event: Bool }));
*)
KeyPackagePublicationChoices ==
  <<
    [content_is_base64_mls_key_package |-> TRUE,
      authored_by_keypackage_owner_account |-> TRUE,
      signed_as_normal_nostr_event |-> TRUE,
      private_init_key_published |-> FALSE], [content_is_base64_mls_key_package |->
        FALSE,
      authored_by_keypackage_owner_account |-> TRUE,
      signed_as_normal_nostr_event |-> TRUE,
      private_init_key_published |-> FALSE], [content_is_base64_mls_key_package |->
        TRUE,
      authored_by_keypackage_owner_account |-> FALSE,
      signed_as_normal_nostr_event |-> TRUE,
      private_init_key_published |-> FALSE], [content_is_base64_mls_key_package |->
        TRUE,
      authored_by_keypackage_owner_account |-> TRUE,
      signed_as_normal_nostr_event |-> FALSE,
      private_init_key_published |-> FALSE], [content_is_base64_mls_key_package |->
        TRUE,
      authored_by_keypackage_owner_account |-> TRUE,
      signed_as_normal_nostr_event |-> TRUE,
      private_init_key_published |-> TRUE]
  >>

(*
  @type: (() => Seq({ client_tag_count: Int, first_value_valid_utf8_1_64: Bool }));
*)
KeyPackageClientTagChoices ==
  <<
    [client_tag_count |-> 0, first_value_valid_utf8_1_64 |-> FALSE], [client_tag_count |->
        1,
      first_value_valid_utf8_1_64 |-> TRUE], [client_tag_count |-> 1,
      first_value_valid_utf8_1_64 |-> FALSE], [client_tag_count |-> 2,
      first_value_valid_utf8_1_64 |-> TRUE]
  >>

(*
  @type: (() => Seq({ includes_0x8009: Bool, includes_0x8011_when_v3: Bool, leafnode_proof_data_validated: Bool, leafnode_support_list_validated: Bool, v3_capable_client: Bool }));
*)
KeyPackageAppComponentsChoices ==
  <<
    [includes_0x8009 |-> TRUE,
      v3_capable_client |-> FALSE,
      includes_0x8011_when_v3 |-> FALSE,
      leafnode_support_list_validated |-> TRUE,
      leafnode_proof_data_validated |-> TRUE], [includes_0x8009 |-> TRUE,
      v3_capable_client |-> TRUE,
      includes_0x8011_when_v3 |-> TRUE,
      leafnode_support_list_validated |-> TRUE,
      leafnode_proof_data_validated |-> TRUE], [includes_0x8009 |-> FALSE,
      v3_capable_client |-> FALSE,
      includes_0x8011_when_v3 |-> FALSE,
      leafnode_support_list_validated |-> TRUE,
      leafnode_proof_data_validated |-> TRUE], [includes_0x8009 |-> TRUE,
      v3_capable_client |-> TRUE,
      includes_0x8011_when_v3 |-> FALSE,
      leafnode_support_list_validated |-> TRUE,
      leafnode_proof_data_validated |-> TRUE], [includes_0x8009 |-> FALSE,
      v3_capable_client |-> TRUE,
      includes_0x8011_when_v3 |-> TRUE,
      leafnode_support_list_validated |-> TRUE,
      leafnode_proof_data_validated |-> TRUE]
  >>

(*
  @type: (() => Seq({ lower_event_id_on_equal_timestamp: Bool, same_slot_author_kind_d: Bool, timestamp_relation_to_held: Str, valid_event: Bool }));
*)
KeyPackageSlotNewestChoices ==
  <<
    [same_slot_author_kind_d |-> TRUE,
      valid_event |-> TRUE,
      timestamp_relation_to_held |-> "newer",
      lower_event_id_on_equal_timestamp |-> FALSE], [same_slot_author_kind_d |->
        TRUE,
      valid_event |-> TRUE,
      timestamp_relation_to_held |-> "older",
      lower_event_id_on_equal_timestamp |-> TRUE], [same_slot_author_kind_d |->
        TRUE,
      valid_event |-> TRUE,
      timestamp_relation_to_held |-> "equal",
      lower_event_id_on_equal_timestamp |-> TRUE], [same_slot_author_kind_d |->
        TRUE,
      valid_event |-> TRUE,
      timestamp_relation_to_held |-> "equal",
      lower_event_id_on_equal_timestamp |-> FALSE], [same_slot_author_kind_d |->
        TRUE,
      valid_event |-> FALSE,
      timestamp_relation_to_held |-> "newer",
      lower_event_id_on_equal_timestamp |-> TRUE], [same_slot_author_kind_d |->
        FALSE,
      valid_event |-> TRUE,
      timestamp_relation_to_held |-> "newer",
      lower_event_id_on_equal_timestamp |-> TRUE], [same_slot_author_kind_d |->
        TRUE,
      valid_event |-> TRUE,
      timestamp_relation_to_held |-> "no_held",
      lower_event_id_on_equal_timestamp |-> FALSE]
  >>

(*
  @type: (() => Seq({ ciphersuite: Str, d_primary_derived_from_identity_material: Bool, derives_secondary_from_primary: Bool, generates_unrelated_second_random_d: Bool, retains_primary_locally_for_device_lifetime: Bool, uses_canonical_primary_slot_for_0x0001: Bool }));
*)
KeyPackageSlotIdChoices ==
  <<
    [ciphersuite |-> "0x0001",
      uses_canonical_primary_slot_for_0x0001 |-> TRUE,
      derives_secondary_from_primary |-> FALSE,
      generates_unrelated_second_random_d |-> FALSE,
      d_primary_derived_from_identity_material |-> FALSE,
      retains_primary_locally_for_device_lifetime |-> TRUE], [ciphersuite |->
        "0x0001",
      uses_canonical_primary_slot_for_0x0001 |-> TRUE,
      derives_secondary_from_primary |-> FALSE,
      generates_unrelated_second_random_d |-> FALSE,
      d_primary_derived_from_identity_material |-> FALSE,
      retains_primary_locally_for_device_lifetime |-> FALSE], [ciphersuite |->
        "0x0020",
      uses_canonical_primary_slot_for_0x0001 |-> FALSE,
      derives_secondary_from_primary |-> TRUE,
      generates_unrelated_second_random_d |-> FALSE,
      d_primary_derived_from_identity_material |-> FALSE,
      retains_primary_locally_for_device_lifetime |-> FALSE], [ciphersuite |->
        "0x0020",
      uses_canonical_primary_slot_for_0x0001 |-> FALSE,
      derives_secondary_from_primary |-> TRUE,
      generates_unrelated_second_random_d |-> TRUE,
      d_primary_derived_from_identity_material |-> FALSE,
      retains_primary_locally_for_device_lifetime |-> FALSE], [ciphersuite |->
        "0x0001",
      uses_canonical_primary_slot_for_0x0001 |-> TRUE,
      derives_secondary_from_primary |-> FALSE,
      generates_unrelated_second_random_d |-> FALSE,
      d_primary_derived_from_identity_material |-> TRUE,
      retains_primary_locally_for_device_lifetime |-> TRUE], [ciphersuite |->
        "0x0020",
      uses_canonical_primary_slot_for_0x0001 |-> FALSE,
      derives_secondary_from_primary |-> FALSE,
      generates_unrelated_second_random_d |-> FALSE,
      d_primary_derived_from_identity_material |-> FALSE,
      retains_primary_locally_for_device_lifetime |-> FALSE]
  >>

(*
  @type: (() => Seq({ keeps_publishing_canonical_slots: Bool, publishes_into_unrelated_slot: Bool, slots_share_logical_device: Bool }));
*)
KeyPackageSlotDedupChoices ==
  <<
    [publishes_into_unrelated_slot |-> FALSE,
      keeps_publishing_canonical_slots |-> TRUE,
      slots_share_logical_device |-> TRUE], [publishes_into_unrelated_slot |->
        TRUE,
      keeps_publishing_canonical_slots |-> TRUE,
      slots_share_logical_device |-> FALSE], [publishes_into_unrelated_slot |->
        TRUE,
      keeps_publishing_canonical_slots |-> FALSE,
      slots_share_logical_device |-> FALSE], [publishes_into_unrelated_slot |->
        TRUE,
      keeps_publishing_canonical_slots |-> TRUE,
      slots_share_logical_device |-> TRUE]
  >>

(*
  @type: (() => Seq({ candidate_a_decoded_i_tag_lower: Bool, candidate_b_decoded_i_tag_lower: Bool, candidates_equivalent_after_foundation_ranking: Bool, i_tag_hex_decoded_before_comparison: Bool, selection_must_leave_some_out: Bool }));
*)
KeyPackageSlotOrderChoices ==
  <<
    [candidates_equivalent_after_foundation_ranking |-> TRUE,
      i_tag_hex_decoded_before_comparison |-> TRUE,
      candidate_a_decoded_i_tag_lower |-> TRUE,
      candidate_b_decoded_i_tag_lower |-> FALSE,
      selection_must_leave_some_out |-> TRUE], [candidates_equivalent_after_foundation_ranking |->
        TRUE,
      i_tag_hex_decoded_before_comparison |-> TRUE,
      candidate_a_decoded_i_tag_lower |-> FALSE,
      candidate_b_decoded_i_tag_lower |-> TRUE,
      selection_must_leave_some_out |-> TRUE], [candidates_equivalent_after_foundation_ranking |->
        FALSE,
      i_tag_hex_decoded_before_comparison |-> TRUE,
      candidate_a_decoded_i_tag_lower |-> TRUE,
      candidate_b_decoded_i_tag_lower |-> FALSE,
      selection_must_leave_some_out |-> TRUE], [candidates_equivalent_after_foundation_ranking |->
        TRUE,
      i_tag_hex_decoded_before_comparison |-> TRUE,
      candidate_a_decoded_i_tag_lower |-> TRUE,
      candidate_b_decoded_i_tag_lower |-> FALSE,
      selection_must_leave_some_out |-> FALSE], [candidates_equivalent_after_foundation_ranking |->
        TRUE,
      i_tag_hex_decoded_before_comparison |-> FALSE,
      candidate_a_decoded_i_tag_lower |-> TRUE,
      candidate_b_decoded_i_tag_lower |-> FALSE,
      selection_must_leave_some_out |-> TRUE], [candidates_equivalent_after_foundation_ranking |->
        TRUE,
      i_tag_hex_decoded_before_comparison |-> TRUE,
      candidate_a_decoded_i_tag_lower |-> FALSE,
      candidate_b_decoded_i_tag_lower |-> FALSE,
      selection_must_leave_some_out |-> TRUE]
  >>

(*
  @type: (() => Seq({ commit_adds_multiple_members: Bool, default_transitional_policy: Bool, kind442_delivery_for_0x8014_member_present: Bool, kind442_delivery_uses_target_wrap_pk_and_ref: Bool, kind444_delivery_carries_relays_tag: Bool, legacy_kind444_non_0x8014_delivery_present: Bool }));
*)
WelcomeMixedCommitChoices ==
  <<
    [commit_adds_multiple_members |-> TRUE,
      kind442_delivery_for_0x8014_member_present |-> TRUE,
      legacy_kind444_non_0x8014_delivery_present |-> TRUE,
      default_transitional_policy |-> TRUE,
      kind442_delivery_uses_target_wrap_pk_and_ref |-> TRUE,
      kind444_delivery_carries_relays_tag |-> TRUE], [commit_adds_multiple_members |->
        TRUE,
      kind442_delivery_for_0x8014_member_present |-> TRUE,
      legacy_kind444_non_0x8014_delivery_present |-> TRUE,
      default_transitional_policy |-> FALSE,
      kind442_delivery_uses_target_wrap_pk_and_ref |-> TRUE,
      kind444_delivery_carries_relays_tag |-> TRUE], [commit_adds_multiple_members |->
        FALSE,
      kind442_delivery_for_0x8014_member_present |-> TRUE,
      legacy_kind444_non_0x8014_delivery_present |-> TRUE,
      default_transitional_policy |-> TRUE,
      kind442_delivery_uses_target_wrap_pk_and_ref |-> TRUE,
      kind444_delivery_carries_relays_tag |-> TRUE], [commit_adds_multiple_members |->
        TRUE,
      kind442_delivery_for_0x8014_member_present |-> TRUE,
      legacy_kind444_non_0x8014_delivery_present |-> FALSE,
      default_transitional_policy |-> TRUE,
      kind442_delivery_uses_target_wrap_pk_and_ref |-> TRUE,
      kind444_delivery_carries_relays_tag |-> TRUE], [commit_adds_multiple_members |->
        TRUE,
      kind442_delivery_for_0x8014_member_present |-> TRUE,
      legacy_kind444_non_0x8014_delivery_present |-> TRUE,
      default_transitional_policy |-> TRUE,
      kind442_delivery_uses_target_wrap_pk_and_ref |-> FALSE,
      kind444_delivery_carries_relays_tag |-> TRUE], [commit_adds_multiple_members |->
        TRUE,
      kind442_delivery_for_0x8014_member_present |-> TRUE,
      legacy_kind444_non_0x8014_delivery_present |-> TRUE,
      default_transitional_policy |-> TRUE,
      kind442_delivery_uses_target_wrap_pk_and_ref |-> TRUE,
      kind444_delivery_carries_relays_tag |-> FALSE]
  >>

(*
  @type: (() => Seq({ failure_stage: Str, trial_decapsulation_unmatched_non_target: Bool }));
*)
WelcomeDecodeFailureChoices ==
  <<
    [failure_stage |-> "none",
      trial_decapsulation_unmatched_non_target |-> FALSE], [failure_stage |->
        "step4_base64_header",
      trial_decapsulation_unmatched_non_target |-> FALSE], [failure_stage |->
        "step4_length_or_kem",
      trial_decapsulation_unmatched_non_target |-> FALSE], [failure_stage |->
        "step6_length_padding",
      trial_decapsulation_unmatched_non_target |-> FALSE], [failure_stage |->
        "step6_payload_validation",
      trial_decapsulation_unmatched_non_target |-> FALSE], [failure_stage |->
        "none",
      trial_decapsulation_unmatched_non_target |-> TRUE], [failure_stage |->
        "step4_base64_header",
      trial_decapsulation_unmatched_non_target |-> TRUE]
  >>

(*
  @type: (() => Seq({ first_accepted_ack_received: Bool, remaining_permitted_targets_unattempted: Bool, routing_rotated_after_snapshot: Bool, target_has_no_attempt_and_policy_permits: Bool, targets_complete_or_transport_expired: Bool }));
*)
PublishFanoutChoices ==
  <<
    [first_accepted_ack_received |-> TRUE,
      remaining_permitted_targets_unattempted |-> TRUE,
      targets_complete_or_transport_expired |-> FALSE,
      target_has_no_attempt_and_policy_permits |-> TRUE,
      routing_rotated_after_snapshot |-> FALSE], [first_accepted_ack_received |->
        FALSE,
      remaining_permitted_targets_unattempted |-> TRUE,
      targets_complete_or_transport_expired |-> FALSE,
      target_has_no_attempt_and_policy_permits |-> TRUE,
      routing_rotated_after_snapshot |-> TRUE], [first_accepted_ack_received |->
        TRUE,
      remaining_permitted_targets_unattempted |-> FALSE,
      targets_complete_or_transport_expired |-> TRUE,
      target_has_no_attempt_and_policy_permits |-> FALSE,
      routing_rotated_after_snapshot |-> TRUE], [first_accepted_ack_received |->
        FALSE,
      remaining_permitted_targets_unattempted |-> FALSE,
      targets_complete_or_transport_expired |-> TRUE,
      target_has_no_attempt_and_policy_permits |-> FALSE,
      routing_rotated_after_snapshot |-> FALSE], [first_accepted_ack_received |->
        FALSE,
      remaining_permitted_targets_unattempted |-> TRUE,
      targets_complete_or_transport_expired |-> FALSE,
      target_has_no_attempt_and_policy_permits |-> FALSE,
      routing_rotated_after_snapshot |-> FALSE]
  >>

(*
  @type: (() => Seq({ existing_subscription: Bool, reply_kind: Str, returned_event_id_and_sig_valid: Bool }));
*)
ReqAckChoices ==
  <<
    [reply_kind |-> "ok_accept",
      returned_event_id_and_sig_valid |-> FALSE,
      existing_subscription |-> FALSE], [reply_kind |-> "ok_reject",
      returned_event_id_and_sig_valid |-> FALSE,
      existing_subscription |-> FALSE], [reply_kind |-> "error",
      returned_event_id_and_sig_valid |-> FALSE,
      existing_subscription |-> FALSE], [reply_kind |-> "timeout",
      returned_event_id_and_sig_valid |-> FALSE,
      existing_subscription |-> FALSE], [reply_kind |-> "no_response",
      returned_event_id_and_sig_valid |-> FALSE,
      existing_subscription |-> FALSE], [reply_kind |-> "req_with_event",
      returned_event_id_and_sig_valid |-> TRUE,
      existing_subscription |-> TRUE], [reply_kind |-> "req_with_event",
      returned_event_id_and_sig_valid |-> FALSE,
      existing_subscription |-> TRUE], [reply_kind |-> "req_with_event",
      returned_event_id_and_sig_valid |-> TRUE,
      existing_subscription |-> FALSE], [reply_kind |-> "req_without_event",
      returned_event_id_and_sig_valid |-> FALSE,
      existing_subscription |-> TRUE]
  >>

(*
  @type: (() => Seq({ delivered_as_kind442: Bool, delivered_as_kind444: Bool, omits_relays_tag: Bool, uses_target_wrap_pk_and_keypackage_ref: Bool, valid_0x8014_entry_present_in_extensions: Bool }));
*)
Select0x8014Choices ==
  <<
    [valid_0x8014_entry_present_in_extensions |-> TRUE,
      delivered_as_kind442 |-> TRUE,
      delivered_as_kind444 |-> FALSE,
      uses_target_wrap_pk_and_keypackage_ref |-> TRUE,
      omits_relays_tag |-> TRUE], [valid_0x8014_entry_present_in_extensions |->
        TRUE,
      delivered_as_kind442 |-> FALSE,
      delivered_as_kind444 |-> TRUE,
      uses_target_wrap_pk_and_keypackage_ref |-> FALSE,
      omits_relays_tag |-> FALSE], [valid_0x8014_entry_present_in_extensions |->
        TRUE,
      delivered_as_kind442 |-> TRUE,
      delivered_as_kind444 |-> FALSE,
      uses_target_wrap_pk_and_keypackage_ref |-> FALSE,
      omits_relays_tag |-> TRUE], [valid_0x8014_entry_present_in_extensions |->
        TRUE,
      delivered_as_kind442 |-> TRUE,
      delivered_as_kind444 |-> FALSE,
      uses_target_wrap_pk_and_keypackage_ref |-> TRUE,
      omits_relays_tag |-> FALSE], [valid_0x8014_entry_present_in_extensions |->
        TRUE,
      delivered_as_kind442 |-> FALSE,
      delivered_as_kind444 |-> FALSE,
      uses_target_wrap_pk_and_keypackage_ref |-> TRUE,
      omits_relays_tag |-> TRUE], [valid_0x8014_entry_present_in_extensions |->
        FALSE,
      delivered_as_kind442 |-> FALSE,
      delivered_as_kind444 |-> TRUE,
      uses_target_wrap_pk_and_keypackage_ref |-> FALSE,
      omits_relays_tag |-> FALSE]
  >>

(*
  @type: (() => Seq({ candidate_kind: Str, failure_case: Str }));
*)
SelectFailclosedChoices ==
  <<
    [failure_case |-> "malformed_0x8014", candidate_kind |-> "kind30443"], [failure_case |->
        "unsupported_0x8014",
      candidate_kind |-> "kind30443"], [failure_case |->
        "app_components_lists_without_extension",
      candidate_kind |-> "kind30443"], [failure_case |-> "malformed_0x8014",
      candidate_kind |-> "kind463_reinit_offer"], [failure_case |->
        "unsupported_0x8014",
      candidate_kind |-> "kind463_reinit_offer"], [failure_case |->
        "app_components_lists_without_extension",
      candidate_kind |-> "kind463_reinit_offer"], [failure_case |->
        "valid_0x8014",
      candidate_kind |-> "kind30443"], [failure_case |-> "valid_0x8014",
      candidate_kind |-> "kind463_reinit_offer"]
  >>

(*
  @type: (() => Seq({ client_selects_older_pre_0x8014_candidate: Bool, considering_older_pre_0x8014_candidate_same_slot: Bool, newer_valid_0x8014_candidate_in_slot_observed: Bool }));
*)
SelectNewer0x8014Choices ==
  <<
    [newer_valid_0x8014_candidate_in_slot_observed |-> TRUE,
      considering_older_pre_0x8014_candidate_same_slot |-> TRUE,
      client_selects_older_pre_0x8014_candidate |-> TRUE], [newer_valid_0x8014_candidate_in_slot_observed |->
        TRUE,
      considering_older_pre_0x8014_candidate_same_slot |-> TRUE,
      client_selects_older_pre_0x8014_candidate |-> FALSE], [newer_valid_0x8014_candidate_in_slot_observed |->
        TRUE,
      considering_older_pre_0x8014_candidate_same_slot |-> FALSE,
      client_selects_older_pre_0x8014_candidate |-> FALSE], [newer_valid_0x8014_candidate_in_slot_observed |->
        FALSE,
      considering_older_pre_0x8014_candidate_same_slot |-> TRUE,
      client_selects_older_pre_0x8014_candidate |-> TRUE], [newer_valid_0x8014_candidate_in_slot_observed |->
        FALSE,
      considering_older_pre_0x8014_candidate_same_slot |-> FALSE,
      client_selects_older_pre_0x8014_candidate |-> FALSE]
  >>

(*
  @type: (() => Seq({ default_transitional_policy: Bool, kind444_targets_only_the_non_0x8014_keypackage: Bool, selected_valid_keypackage_omits_0x8014: Bool, strict_excludes_non_0x8014_30443_before_commit: Bool, strict_holds_or_aborts_non_0x8014_reinit_offer: Bool, strict_pq_welcome_required_policy: Bool }));
*)
SelectTransitionalChoices ==
  <<
    [selected_valid_keypackage_omits_0x8014 |-> TRUE,
      default_transitional_policy |-> TRUE,
      strict_pq_welcome_required_policy |-> FALSE,
      kind444_targets_only_the_non_0x8014_keypackage |-> TRUE,
      strict_excludes_non_0x8014_30443_before_commit |-> TRUE,
      strict_holds_or_aborts_non_0x8014_reinit_offer |-> TRUE], [selected_valid_keypackage_omits_0x8014 |->
        TRUE,
      default_transitional_policy |-> TRUE,
      strict_pq_welcome_required_policy |-> FALSE,
      kind444_targets_only_the_non_0x8014_keypackage |-> FALSE,
      strict_excludes_non_0x8014_30443_before_commit |-> TRUE,
      strict_holds_or_aborts_non_0x8014_reinit_offer |-> TRUE], [selected_valid_keypackage_omits_0x8014 |->
        TRUE,
      default_transitional_policy |-> FALSE,
      strict_pq_welcome_required_policy |-> FALSE,
      kind444_targets_only_the_non_0x8014_keypackage |-> TRUE,
      strict_excludes_non_0x8014_30443_before_commit |-> TRUE,
      strict_holds_or_aborts_non_0x8014_reinit_offer |-> TRUE], [selected_valid_keypackage_omits_0x8014 |->
        TRUE,
      default_transitional_policy |-> FALSE,
      strict_pq_welcome_required_policy |-> TRUE,
      kind444_targets_only_the_non_0x8014_keypackage |-> TRUE,
      strict_excludes_non_0x8014_30443_before_commit |-> TRUE,
      strict_holds_or_aborts_non_0x8014_reinit_offer |-> TRUE], [selected_valid_keypackage_omits_0x8014 |->
        TRUE,
      default_transitional_policy |-> FALSE,
      strict_pq_welcome_required_policy |-> TRUE,
      kind444_targets_only_the_non_0x8014_keypackage |-> TRUE,
      strict_excludes_non_0x8014_30443_before_commit |-> FALSE,
      strict_holds_or_aborts_non_0x8014_reinit_offer |-> TRUE], [selected_valid_keypackage_omits_0x8014 |->
        TRUE,
      default_transitional_policy |-> FALSE,
      strict_pq_welcome_required_policy |-> TRUE,
      kind444_targets_only_the_non_0x8014_keypackage |-> TRUE,
      strict_excludes_non_0x8014_30443_before_commit |-> TRUE,
      strict_holds_or_aborts_non_0x8014_reinit_offer |-> FALSE], [selected_valid_keypackage_omits_0x8014 |->
        FALSE,
      default_transitional_policy |-> TRUE,
      strict_pq_welcome_required_policy |-> FALSE,
      kind444_targets_only_the_non_0x8014_keypackage |-> TRUE,
      strict_excludes_non_0x8014_30443_before_commit |-> TRUE,
      strict_holds_or_aborts_non_0x8014_reinit_offer |-> TRUE]
  >>

(*
  @type: (() => Seq({ default_transitional_receiver_policy: Bool, delivery_kind: Str, receiver_is_0x8014_capable: Bool, strict_pq_welcome_only_opt_in: Bool }));
*)
SelectReceiverPolicyChoices ==
  <<
    [receiver_is_0x8014_capable |-> TRUE,
      default_transitional_receiver_policy |-> TRUE,
      strict_pq_welcome_only_opt_in |-> FALSE,
      delivery_kind |-> "kind442"], [receiver_is_0x8014_capable |-> TRUE,
      default_transitional_receiver_policy |-> TRUE,
      strict_pq_welcome_only_opt_in |-> FALSE,
      delivery_kind |-> "kind444_legacy"], [receiver_is_0x8014_capable |-> TRUE,
      default_transitional_receiver_policy |-> FALSE,
      strict_pq_welcome_only_opt_in |-> TRUE,
      delivery_kind |-> "kind444_legacy"], [receiver_is_0x8014_capable |-> TRUE,
      default_transitional_receiver_policy |-> FALSE,
      strict_pq_welcome_only_opt_in |-> TRUE,
      delivery_kind |-> "kind442"], [receiver_is_0x8014_capable |-> TRUE,
      default_transitional_receiver_policy |-> FALSE,
      strict_pq_welcome_only_opt_in |-> TRUE,
      delivery_kind |-> "pairing_452_456"], [receiver_is_0x8014_capable |->
        FALSE,
      default_transitional_receiver_policy |-> FALSE,
      strict_pq_welcome_only_opt_in |-> FALSE,
      delivery_kind |-> "kind442"], [receiver_is_0x8014_capable |-> TRUE,
      default_transitional_receiver_policy |-> FALSE,
      strict_pq_welcome_only_opt_in |-> FALSE,
      delivery_kind |-> "kind444_legacy"]
  >>

(*
  @type: (() => Seq({ candidate_at_or_before_request_created_at: Bool, inviter_holds_deletion_request: Bool, request_valid_signed_kind5_same_author_matching_a_tag: Bool, slot_covered_directly_or_derived_secondary: Bool }));
*)
SlotDeletionChoices ==
  <<
    [inviter_holds_deletion_request |-> TRUE,
      request_valid_signed_kind5_same_author_matching_a_tag |-> TRUE,
      candidate_at_or_before_request_created_at |-> TRUE,
      slot_covered_directly_or_derived_secondary |-> TRUE], [inviter_holds_deletion_request |->
        TRUE,
      request_valid_signed_kind5_same_author_matching_a_tag |-> TRUE,
      candidate_at_or_before_request_created_at |-> FALSE,
      slot_covered_directly_or_derived_secondary |-> TRUE], [inviter_holds_deletion_request |->
        TRUE,
      request_valid_signed_kind5_same_author_matching_a_tag |-> FALSE,
      candidate_at_or_before_request_created_at |-> TRUE,
      slot_covered_directly_or_derived_secondary |-> TRUE], [inviter_holds_deletion_request |->
        FALSE,
      request_valid_signed_kind5_same_author_matching_a_tag |-> FALSE,
      candidate_at_or_before_request_created_at |-> FALSE,
      slot_covered_directly_or_derived_secondary |-> FALSE], [inviter_holds_deletion_request |->
        TRUE,
      request_valid_signed_kind5_same_author_matching_a_tag |-> TRUE,
      candidate_at_or_before_request_created_at |-> TRUE,
      slot_covered_directly_or_derived_secondary |-> FALSE]
  >>

(*
  @type: (() => Seq({ fetched_from_one_or_more_relays_in_routing_state: Bool, filter_replaces_signed_event_and_exact_h_validation: Bool, h_filter_matches_current_routing_id: Bool, h_filter_matches_prior_required_routing_id: Bool, subscription_kind: Str }));
*)
SubscriptionChoices ==
  <<
    [subscription_kind |-> "kind445_group_messages",
      h_filter_matches_current_routing_id |-> TRUE,
      h_filter_matches_prior_required_routing_id |-> FALSE,
      fetched_from_one_or_more_relays_in_routing_state |-> TRUE,
      filter_replaces_signed_event_and_exact_h_validation |-> FALSE], [subscription_kind |->
        "kind445_group_messages",
      h_filter_matches_current_routing_id |-> FALSE,
      h_filter_matches_prior_required_routing_id |-> TRUE,
      fetched_from_one_or_more_relays_in_routing_state |-> TRUE,
      filter_replaces_signed_event_and_exact_h_validation |-> TRUE], [subscription_kind |->
        "kind445_group_messages",
      h_filter_matches_current_routing_id |-> FALSE,
      h_filter_matches_prior_required_routing_id |-> FALSE,
      fetched_from_one_or_more_relays_in_routing_state |-> TRUE,
      filter_replaces_signed_event_and_exact_h_validation |-> FALSE], [subscription_kind |->
        "kind445_group_messages",
      h_filter_matches_current_routing_id |-> TRUE,
      h_filter_matches_prior_required_routing_id |-> FALSE,
      fetched_from_one_or_more_relays_in_routing_state |-> FALSE,
      filter_replaces_signed_event_and_exact_h_validation |-> TRUE], [subscription_kind |->
        "kind1059_inbox",
      h_filter_matches_current_routing_id |-> FALSE,
      h_filter_matches_prior_required_routing_id |-> FALSE,
      fetched_from_one_or_more_relays_in_routing_state |-> FALSE,
      filter_replaces_signed_event_and_exact_h_validation |-> FALSE], [subscription_kind |->
        "kind30443",
      h_filter_matches_current_routing_id |-> FALSE,
      h_filter_matches_prior_required_routing_id |-> FALSE,
      fetched_from_one_or_more_relays_in_routing_state |-> FALSE,
      filter_replaces_signed_event_and_exact_h_validation |-> FALSE]
  >>

(*
  @type: (() => Seq({ any_added_keypackage_lacks_0xf2e1: Bool, every_added_keypackage_advertises_0xf2e1: Bool, external_ratchet_tree_used: Bool, serialized_welcome_size_above_64kib_threshold: Bool, stays_inline: Bool, welcome_envelope: Str }));
*)
WireSizeTreeSourceChoices ==
  <<
    [serialized_welcome_size_above_64kib_threshold |-> FALSE,
      every_added_keypackage_advertises_0xf2e1 |-> TRUE,
      any_added_keypackage_lacks_0xf2e1 |-> FALSE,
      welcome_envelope |-> "kind444",
      external_ratchet_tree_used |-> FALSE,
      stays_inline |-> TRUE], [serialized_welcome_size_above_64kib_threshold |->
        TRUE,
      every_added_keypackage_advertises_0xf2e1 |-> TRUE,
      any_added_keypackage_lacks_0xf2e1 |-> FALSE,
      welcome_envelope |-> "kind442",
      external_ratchet_tree_used |-> TRUE,
      stays_inline |-> FALSE], [serialized_welcome_size_above_64kib_threshold |->
        TRUE,
      every_added_keypackage_advertises_0xf2e1 |-> TRUE,
      any_added_keypackage_lacks_0xf2e1 |-> FALSE,
      welcome_envelope |-> "kind444",
      external_ratchet_tree_used |-> FALSE,
      stays_inline |-> TRUE], [serialized_welcome_size_above_64kib_threshold |->
        TRUE,
      every_added_keypackage_advertises_0xf2e1 |-> FALSE,
      any_added_keypackage_lacks_0xf2e1 |-> TRUE,
      welcome_envelope |-> "kind444",
      external_ratchet_tree_used |-> FALSE,
      stays_inline |-> TRUE], [serialized_welcome_size_above_64kib_threshold |->
        TRUE,
      every_added_keypackage_advertises_0xf2e1 |-> FALSE,
      any_added_keypackage_lacks_0xf2e1 |-> TRUE,
      welcome_envelope |-> "kind442",
      external_ratchet_tree_used |-> TRUE,
      stays_inline |-> FALSE], [serialized_welcome_size_above_64kib_threshold |->
        TRUE,
      every_added_keypackage_advertises_0xf2e1 |-> TRUE,
      any_added_keypackage_lacks_0xf2e1 |-> TRUE,
      welcome_envelope |-> "kind442",
      external_ratchet_tree_used |-> FALSE,
      stays_inline |-> TRUE]
  >>

(*
  @type: (({ authored_by_keypackage_owner_account: Bool, content_is_base64_mls_key_package: Bool, private_init_key_published: Bool, signed_as_normal_nostr_event: Bool }) => Bool);
*)
publicationValidRule(x_303) ==
  ((x_303["content_is_base64_mls_key_package"]
        /\ x_303["authored_by_keypackage_owner_account"])
      /\ x_303["signed_as_normal_nostr_event"])
    /\ ~(x_303["private_init_key_published"])

(*
  @type: (({ authored_by_keypackage_owner_account: Bool, content_is_base64_mls_key_package: Bool, private_init_key_published: Bool, signed_as_normal_nostr_event: Bool }) => Bool);
*)
privateInitKeyKeptPrivateRule(x_312) == ~(x_312["private_init_key_published"])

(*
  @type: (({ client_tag_count: Int, first_value_valid_utf8_1_64: Bool }) => Bool);
*)
clientTagMetadataOnlyRule(x_318) == TRUE

(*
  @type: (({ client_tag_count: Int, first_value_valid_utf8_1_64: Bool }) => Bool);
*)
clientTagAffectsRule(x_324) == FALSE

(*
  @type: (({ client_tag_count: Int, first_value_valid_utf8_1_64: Bool }) => Bool);
*)
clientTagEffectivelyPresentRule(x_338) ==
  x_338["client_tag_count"] = 1 /\ x_338["first_value_valid_utf8_1_64"]

(*
  @type: (({ includes_0x8009: Bool, includes_0x8011_when_v3: Bool, leafnode_proof_data_validated: Bool, leafnode_support_list_validated: Bool, v3_capable_client: Bool }) => Bool);
*)
appComponentsTagCompliantRule(x_355) ==
  x_355["includes_0x8009"]
    /\ (~(x_355["v3_capable_client"]) \/ x_355["includes_0x8011_when_v3"])

(*
  @type: (({ includes_0x8009: Bool, includes_0x8011_when_v3: Bool, leafnode_proof_data_validated: Bool, leafnode_support_list_validated: Bool, v3_capable_client: Bool }) => Bool);
*)
leafnodeValidationRequiredRule(x_361) == TRUE

(*
  @type: (({ includes_0x8009: Bool, includes_0x8011_when_v3: Bool, leafnode_proof_data_validated: Bool, leafnode_support_list_validated: Bool, v3_capable_client: Bool }) => Bool);
*)
transportTagAdvertisementOnlyRule(x_367) == TRUE

(*
  @type: (({ lower_event_id_on_equal_timestamp: Bool, same_slot_author_kind_d: Bool, timestamp_relation_to_held: Str, valid_event: Bool }) => Bool);
*)
keptAsNewestRule(x_401) ==
  (x_401["same_slot_author_kind_d"] /\ x_401["valid_event"])
    /\ ((x_401["timestamp_relation_to_held"] = "newer"
        \/ (x_401["timestamp_relation_to_held"] = "equal"
          /\ x_401["lower_event_id_on_equal_timestamp"]))
      \/ x_401["timestamp_relation_to_held"] = "no_held")

(*
  @type: (({ ciphersuite: Str, d_primary_derived_from_identity_material: Bool, derives_secondary_from_primary: Bool, generates_unrelated_second_random_d: Bool, retains_primary_locally_for_device_lifetime: Bool, uses_canonical_primary_slot_for_0x0001: Bool }) => Bool);
*)
slotIdCompliantRule(x_432) ==
  (~(x_432["generates_unrelated_second_random_d"])
      /\ ~(x_432["d_primary_derived_from_identity_material"]))
    /\ (IF x_432["ciphersuite"] = "0x0001"
    THEN x_432["uses_canonical_primary_slot_for_0x0001"]
      /\ x_432["retains_primary_locally_for_device_lifetime"]
    ELSE x_432["derives_secondary_from_primary"])

(*
  @type: (({ ciphersuite: Str, d_primary_derived_from_identity_material: Bool, derives_secondary_from_primary: Bool, generates_unrelated_second_random_d: Bool, retains_primary_locally_for_device_lifetime: Bool, uses_canonical_primary_slot_for_0x0001: Bool }) => Bool);
*)
unrelatedSecondRandomDRule(x_440) ==
  x_440["generates_unrelated_second_random_d"]

(*
  @type: (({ ciphersuite: Str, d_primary_derived_from_identity_material: Bool, derives_secondary_from_primary: Bool, generates_unrelated_second_random_d: Bool, retains_primary_locally_for_device_lifetime: Bool, uses_canonical_primary_slot_for_0x0001: Bool }) => Bool);
*)
primaryDerivedFromIdentityRule(x_448) ==
  x_448["d_primary_derived_from_identity_material"]

(*
  @type: (({ keeps_publishing_canonical_slots: Bool, publishes_into_unrelated_slot: Bool, slots_share_logical_device: Bool }) => Bool);
*)
cleanupShouldDeleteRule(x_456) == x_456["publishes_into_unrelated_slot"]

(*
  @type: (({ keeps_publishing_canonical_slots: Bool, publishes_into_unrelated_slot: Bool, slots_share_logical_device: Bool }) => Bool);
*)
canonicalSlotsKeptRule(x_469) ==
  ~(x_469["publishes_into_unrelated_slot"])
    \/ x_469["keeps_publishing_canonical_slots"]

(*
  @type: (({ keeps_publishing_canonical_slots: Bool, publishes_into_unrelated_slot: Bool, slots_share_logical_device: Bool }) => Bool);
*)
unrelatedSlotSeparateRule(x_477) == x_477["publishes_into_unrelated_slot"]

(*
  @type: (({ keeps_publishing_canonical_slots: Bool, publishes_into_unrelated_slot: Bool, slots_share_logical_device: Bool }) => Bool);
*)
joinsOnlyOneWelcomeRule(x_483) == TRUE

(*
  @type: (({ candidate_a_decoded_i_tag_lower: Bool, candidate_b_decoded_i_tag_lower: Bool, candidates_equivalent_after_foundation_ranking: Bool, i_tag_hex_decoded_before_comparison: Bool, selection_must_leave_some_out: Bool }) => Bool);
*)
comparisonUsesDecodedBytesRule(x_491) ==
  x_491["i_tag_hex_decoded_before_comparison"]

(*
  @type: (({ candidate_a_decoded_i_tag_lower: Bool, candidate_b_decoded_i_tag_lower: Bool, candidates_equivalent_after_foundation_ranking: Bool, i_tag_hex_decoded_before_comparison: Bool, selection_must_leave_some_out: Bool }) => Bool);
*)
orderTiebreakAppliesRule(x_503) ==
  x_503["candidates_equivalent_after_foundation_ranking"]
    /\ x_503["selection_must_leave_some_out"]

(*
  @type: (({ candidate_a_decoded_i_tag_lower: Bool, candidate_b_decoded_i_tag_lower: Bool, candidates_equivalent_after_foundation_ranking: Bool, i_tag_hex_decoded_before_comparison: Bool, selection_must_leave_some_out: Bool }) => Bool);
*)
candidateAOrderedBeforeBRule(x_528) ==
  (((x_528["i_tag_hex_decoded_before_comparison"]
          /\ x_528["candidates_equivalent_after_foundation_ranking"])
        /\ x_528["selection_must_leave_some_out"])
      /\ x_528["candidate_a_decoded_i_tag_lower"])
    /\ ~(x_528["candidate_b_decoded_i_tag_lower"])

(*
  @type: (({ candidate_a_decoded_i_tag_lower: Bool, candidate_b_decoded_i_tag_lower: Bool, candidates_equivalent_after_foundation_ranking: Bool, i_tag_hex_decoded_before_comparison: Bool, selection_must_leave_some_out: Bool }) => Bool);
*)
orderNeverRemovesFreshRule(x_534) == TRUE

(*
  @type: (({ commit_adds_multiple_members: Bool, default_transitional_policy: Bool, kind442_delivery_for_0x8014_member_present: Bool, kind442_delivery_uses_target_wrap_pk_and_ref: Bool, kind444_delivery_carries_relays_tag: Bool, legacy_kind444_non_0x8014_delivery_present: Bool }) => Bool);
*)
mixedDeliveryPermittedRule(x_554) ==
  ((x_554["default_transitional_policy"]
        /\ x_554["commit_adds_multiple_members"])
      /\ x_554["kind442_delivery_for_0x8014_member_present"])
    /\ x_554["legacy_kind444_non_0x8014_delivery_present"]

(*
  @type: (({ commit_adds_multiple_members: Bool, default_transitional_policy: Bool, kind442_delivery_for_0x8014_member_present: Bool, kind442_delivery_uses_target_wrap_pk_and_ref: Bool, kind444_delivery_carries_relays_tag: Bool, legacy_kind444_non_0x8014_delivery_present: Bool }) => Bool);
*)
kind442ProperlyWrappedRule(x_567) ==
  ~(x_567["kind442_delivery_for_0x8014_member_present"])
    \/ x_567["kind442_delivery_uses_target_wrap_pk_and_ref"]

(*
  @type: (({ commit_adds_multiple_members: Bool, default_transitional_policy: Bool, kind442_delivery_for_0x8014_member_present: Bool, kind442_delivery_uses_target_wrap_pk_and_ref: Bool, kind444_delivery_carries_relays_tag: Bool, legacy_kind444_non_0x8014_delivery_present: Bool }) => Bool);
*)
kind444CarriesRelaysRule(x_580) ==
  ~(x_580["legacy_kind444_non_0x8014_delivery_present"])
    \/ x_580["kind444_delivery_carries_relays_tag"]

(*
  @type: (({ commit_adds_multiple_members: Bool, default_transitional_policy: Bool, kind442_delivery_for_0x8014_member_present: Bool, kind442_delivery_uses_target_wrap_pk_and_ref: Bool, kind444_delivery_carries_relays_tag: Bool, legacy_kind444_non_0x8014_delivery_present: Bool }) => Bool);
*)
siblingDowngradeRule(x_586) == FALSE

(*
  @type: (({ failure_stage: Str, trial_decapsulation_unmatched_non_target: Bool }) => Bool);
*)
decodeFailurePresentRule(x_596) == x_596["failure_stage"] /= "none"

(*
  @type: (({ failure_stage: Str, trial_decapsulation_unmatched_non_target: Bool }) => Bool);
*)
deliveryRejectedRule(x_606) == x_606["failure_stage"] /= "none"

(*
  @type: (({ failure_stage: Str, trial_decapsulation_unmatched_non_target: Bool }) => Bool);
*)
candidateKeyUntouchedRule(x_612) == TRUE

(*
  @type: (({ failure_stage: Str, trial_decapsulation_unmatched_non_target: Bool }) => Bool);
*)
silentlyIgnoredNonTargetRule(x_626) ==
  x_626["trial_decapsulation_unmatched_non_target"]
    /\ x_626["failure_stage"] = "none"

(*
  @type: (({ first_accepted_ack_received: Bool, remaining_permitted_targets_unattempted: Bool, routing_rotated_after_snapshot: Bool, target_has_no_attempt_and_policy_permits: Bool, targets_complete_or_transport_expired: Bool }) => Bool);
*)
firstAckPermitsSkippingRule(x_632) == FALSE

(*
  @type: (({ first_accepted_ack_received: Bool, remaining_permitted_targets_unattempted: Bool, routing_rotated_after_snapshot: Bool, target_has_no_attempt_and_policy_permits: Bool, targets_complete_or_transport_expired: Bool }) => Bool);
*)
mustAttemptEveryPermittedRule(x_638) == TRUE

(*
  @type: (({ first_accepted_ack_received: Bool, remaining_permitted_targets_unattempted: Bool, routing_rotated_after_snapshot: Bool, target_has_no_attempt_and_policy_permits: Bool, targets_complete_or_transport_expired: Bool }) => Bool);
*)
fanoutCompleteRule(x_646) == x_646["targets_complete_or_transport_expired"]

(*
  @type: (({ first_accepted_ack_received: Bool, remaining_permitted_targets_unattempted: Bool, routing_rotated_after_snapshot: Bool, target_has_no_attempt_and_policy_permits: Bool, targets_complete_or_transport_expired: Bool }) => Bool);
*)
targetOutstandingRule(x_654) ==
  x_654["target_has_no_attempt_and_policy_permits"]

(*
  @type: (({ first_accepted_ack_received: Bool, remaining_permitted_targets_unattempted: Bool, routing_rotated_after_snapshot: Bool, target_has_no_attempt_and_policy_permits: Bool, targets_complete_or_transport_expired: Bool }) => Bool);
*)
routingRotationRewritesRule(x_660) == FALSE

(*
  @type: (({ first_accepted_ack_received: Bool, remaining_permitted_targets_unattempted: Bool, routing_rotated_after_snapshot: Bool, target_has_no_attempt_and_policy_permits: Bool, targets_complete_or_transport_expired: Bool }) => Bool);
*)
laterFanoutSideEffectRule(x_666) == FALSE

(*
  @type: (({ existing_subscription: Bool, reply_kind: Str, returned_event_id_and_sig_valid: Bool }) => Bool);
*)
publishAcknowledgedRule(x_686) ==
  x_686["reply_kind"] = "ok_accept"
    \/ (x_686["reply_kind"] = "req_with_event"
      /\ x_686["returned_event_id_and_sig_valid"])

(*
  @type: (({ existing_subscription: Bool, reply_kind: Str, returned_event_id_and_sig_valid: Bool }) => Bool);
*)
showsNothingRule(x_696) == x_696["reply_kind"] = "req_without_event"

(*
  @type: (({ existing_subscription: Bool, reply_kind: Str, returned_event_id_and_sig_valid: Bool }) => Bool);
*)
treatedAsEvidenceFailedRule(x_702) == FALSE

(*
  @type: (({ delivered_as_kind442: Bool, delivered_as_kind444: Bool, omits_relays_tag: Bool, uses_target_wrap_pk_and_keypackage_ref: Bool, valid_0x8014_entry_present_in_extensions: Bool }) => Bool);
*)
kind442RequiredRule(x_710) == x_710["valid_0x8014_entry_present_in_extensions"]

(*
  @type: (({ delivered_as_kind442: Bool, delivered_as_kind444: Bool, omits_relays_tag: Bool, uses_target_wrap_pk_and_keypackage_ref: Bool, valid_0x8014_entry_present_in_extensions: Bool }) => Bool);
*)
kind444DowngradeForbiddenRule(x_718) ==
  x_718["valid_0x8014_entry_present_in_extensions"]

(*
  @type: (({ delivered_as_kind442: Bool, delivered_as_kind444: Bool, omits_relays_tag: Bool, uses_target_wrap_pk_and_keypackage_ref: Bool, valid_0x8014_entry_present_in_extensions: Bool }) => Bool);
*)
deliveryCompliantRule(x_744) ==
  IF x_744["valid_0x8014_entry_present_in_extensions"]
  THEN ((x_744["delivered_as_kind442"] /\ ~(x_744["delivered_as_kind444"]))
      /\ x_744["uses_target_wrap_pk_and_keypackage_ref"])
    /\ x_744["omits_relays_tag"]
  ELSE TRUE

(*
  @type: (({ candidate_kind: Str, failure_case: Str }) => Bool);
*)
failClosedRequiredRule(x_754) == x_754["failure_case"] /= "valid_0x8014"

(*
  @type: (({ candidate_kind: Str, failure_case: Str }) => Bool);
*)
silentFallbackPermittedRule(x_760) == FALSE

(*
  @type: (({ candidate_kind: Str, failure_case: Str }) => Bool);
*)
candidateOrOfferRejectedRule(x_770) == x_770["failure_case"] /= "valid_0x8014"

(*
  @type: (({ candidate_kind: Str, failure_case: Str }) => Bool);
*)
reinitHoldRule(x_786) ==
  x_786["failure_case"] /= "valid_0x8014"
    /\ x_786["candidate_kind"] = "kind463_reinit_offer"

(*
  @type: (({ candidate_kind: Str, failure_case: Str }) => Bool);
*)
omitsLeafOrMixesRemoveRule(x_792) == FALSE

(*
  @type: (({ client_selects_older_pre_0x8014_candidate: Bool, considering_older_pre_0x8014_candidate_same_slot: Bool, newer_valid_0x8014_candidate_in_slot_observed: Bool }) => Bool);
*)
olderSelectionForbiddenRule(x_804) ==
  x_804["newer_valid_0x8014_candidate_in_slot_observed"]
    /\ x_804["considering_older_pre_0x8014_candidate_same_slot"]

(*
  @type: (({ client_selects_older_pre_0x8014_candidate: Bool, considering_older_pre_0x8014_candidate_same_slot: Bool, newer_valid_0x8014_candidate_in_slot_observed: Bool }) => Bool);
*)
multipleRelayQueryPermittedRule(x_818) == TRUE

(*
  @type: (({ default_transitional_policy: Bool, kind444_targets_only_the_non_0x8014_keypackage: Bool, selected_valid_keypackage_omits_0x8014: Bool, strict_excludes_non_0x8014_30443_before_commit: Bool, strict_holds_or_aborts_non_0x8014_reinit_offer: Bool, strict_pq_welcome_required_policy: Bool }) => Bool);
*)
legacyPermittedRule(x_839) ==
  ((x_839["selected_valid_keypackage_omits_0x8014"]
        /\ x_839["default_transitional_policy"])
      /\ ~(x_839["strict_pq_welcome_required_policy"]))
    /\ x_839["kind444_targets_only_the_non_0x8014_keypackage"]

(*
  @type: (({ default_transitional_policy: Bool, kind444_targets_only_the_non_0x8014_keypackage: Bool, selected_valid_keypackage_omits_0x8014: Bool, strict_excludes_non_0x8014_30443_before_commit: Bool, strict_holds_or_aborts_non_0x8014_reinit_offer: Bool, strict_pq_welcome_required_policy: Bool }) => Bool);
*)
siblingDowngradePermittedRule(x_845) == FALSE

(*
  @type: (({ default_transitional_policy: Bool, kind444_targets_only_the_non_0x8014_keypackage: Bool, selected_valid_keypackage_omits_0x8014: Bool, strict_excludes_non_0x8014_30443_before_commit: Bool, strict_holds_or_aborts_non_0x8014_reinit_offer: Bool, strict_pq_welcome_required_policy: Bool }) => Bool);
*)
strictPolicyCompliantRule(x_862) ==
  ~(x_862["strict_pq_welcome_required_policy"])
    \/ (x_862["strict_excludes_non_0x8014_30443_before_commit"]
      /\ x_862["strict_holds_or_aborts_non_0x8014_reinit_offer"])

(*
  @type: (({ default_transitional_receiver_policy: Bool, delivery_kind: Str, receiver_is_0x8014_capable: Bool, strict_pq_welcome_only_opt_in: Bool }) => Bool);
*)
kind442AcceptedRule(x_870) == x_870["receiver_is_0x8014_capable"]

(*
  @type: (({ default_transitional_receiver_policy: Bool, delivery_kind: Str, receiver_is_0x8014_capable: Bool, strict_pq_welcome_only_opt_in: Bool }) => Bool);
*)
kind444LegacyAcceptedRule(x_887) ==
  (x_887["receiver_is_0x8014_capable"]
      /\ x_887["default_transitional_receiver_policy"])
    /\ ~(x_887["strict_pq_welcome_only_opt_in"])

(*
  @type: (({ default_transitional_receiver_policy: Bool, delivery_kind: Str, receiver_is_0x8014_capable: Bool, strict_pq_welcome_only_opt_in: Bool }) => Bool);
*)
pairingAcceptedRule(x_893) == TRUE

(*
  @type: (({ default_transitional_receiver_policy: Bool, delivery_kind: Str, receiver_is_0x8014_capable: Bool, strict_pq_welcome_only_opt_in: Bool }) => Bool);
*)
refusalLeavesUntouchedRule(x_899) == TRUE

(*
  @type: (({ candidate_at_or_before_request_created_at: Bool, inviter_holds_deletion_request: Bool, request_valid_signed_kind5_same_author_matching_a_tag: Bool, slot_covered_directly_or_derived_secondary: Bool }) => Bool);
*)
coveredByHeldRequestRule(x_942) ==
  ((x_942["inviter_holds_deletion_request"]
        /\ x_942["request_valid_signed_kind5_same_author_matching_a_tag"])
      /\ x_942["candidate_at_or_before_request_created_at"])
    /\ x_942["slot_covered_directly_or_derived_secondary"]

(*
  @type: (({ candidate_at_or_before_request_created_at: Bool, inviter_holds_deletion_request: Bool, request_valid_signed_kind5_same_author_matching_a_tag: Bool, slot_covered_directly_or_derived_secondary: Bool }) => Bool);
*)
fetchKind5WithKeyPackagesRule(x_956) == TRUE

(*
  @type: (({ fetched_from_one_or_more_relays_in_routing_state: Bool, filter_replaces_signed_event_and_exact_h_validation: Bool, h_filter_matches_current_routing_id: Bool, h_filter_matches_prior_required_routing_id: Bool, subscription_kind: Str }) => Bool);
*)
groupFilterValidRule(x_975) ==
  IF x_975["subscription_kind"] = "kind445_group_messages"
  THEN x_975["h_filter_matches_current_routing_id"]
    \/ x_975["h_filter_matches_prior_required_routing_id"]
  ELSE TRUE

(*
  @type: (({ fetched_from_one_or_more_relays_in_routing_state: Bool, filter_replaces_signed_event_and_exact_h_validation: Bool, h_filter_matches_current_routing_id: Bool, h_filter_matches_prior_required_routing_id: Bool, subscription_kind: Str }) => Bool);
*)
groupFetchRule(x_990) ==
  IF x_990["subscription_kind"] = "kind445_group_messages"
  THEN x_990["fetched_from_one_or_more_relays_in_routing_state"]
  ELSE TRUE

(*
  @type: (({ fetched_from_one_or_more_relays_in_routing_state: Bool, filter_replaces_signed_event_and_exact_h_validation: Bool, h_filter_matches_current_routing_id: Bool, h_filter_matches_prior_required_routing_id: Bool, subscription_kind: Str }) => Bool);
*)
everyRelayRequiredRule(x_996) == FALSE

VARIABLE
  (*
    @type: { kp_app_components_events: Seq({ app_components_tag_compliant: Bool, input: { includes_0x8009: Bool, includes_0x8011_when_v3: Bool, leafnode_proof_data_validated: Bool, leafnode_support_list_validated: Bool, v3_capable_client: Bool }, leafnode_validation_required: Bool, transport_tag_is_advertisement_only: Bool }), kp_client_tag_events: Seq({ client_tag_affects_validity_selection_or_state: Bool, client_tag_effectively_present: Bool, client_tag_metadata_only: Bool, input: { client_tag_count: Int, first_value_valid_utf8_1_64: Bool } }), kp_publication_events: Seq({ input: { authored_by_keypackage_owner_account: Bool, content_is_base64_mls_key_package: Bool, private_init_key_published: Bool, signed_as_normal_nostr_event: Bool }, private_init_key_kept_private: Bool, publication_valid: Bool }), kp_slot_dedup_events: Seq({ canonical_slots_kept_publishing: Bool, cleanup_should_delete_other_slots: Bool, device_joins_through_only_one_welcome: Bool, input: { keeps_publishing_canonical_slots: Bool, publishes_into_unrelated_slot: Bool, slots_share_logical_device: Bool }, unrelated_slot_kept_separate_logical_device: Bool }), kp_slot_id_events: Seq({ input: { ciphersuite: Str, d_primary_derived_from_identity_material: Bool, derives_secondary_from_primary: Bool, generates_unrelated_second_random_d: Bool, retains_primary_locally_for_device_lifetime: Bool, uses_canonical_primary_slot_for_0x0001: Bool }, primary_derived_from_identity_material: Bool, slot_id_compliant: Bool, unrelated_second_random_d_generated: Bool }), kp_slot_newest_events: Seq({ input: { lower_event_id_on_equal_timestamp: Bool, same_slot_author_kind_d: Bool, timestamp_relation_to_held: Str, valid_event: Bool }, kept_as_newest_for_slot: Bool }), kp_slot_order_events: Seq({ candidate_a_ordered_before_b: Bool, comparison_uses_decoded_bytes: Bool, input: { candidate_a_decoded_i_tag_lower: Bool, candidate_b_decoded_i_tag_lower: Bool, candidates_equivalent_after_foundation_ranking: Bool, i_tag_hex_decoded_before_comparison: Bool, selection_must_leave_some_out: Bool }, order_never_removes_fresh_candidate: Bool, order_tiebreak_applies: Bool }), publish_fanout_events: Seq({ fanout_obligation_complete: Bool, first_ack_permits_skipping_remaining_targets: Bool, input: { first_accepted_ack_received: Bool, remaining_permitted_targets_unattempted: Bool, routing_rotated_after_snapshot: Bool, target_has_no_attempt_and_policy_permits: Bool, targets_complete_or_transport_expired: Bool }, later_fanout_returns_pending_publish_or_restages: Bool, must_attempt_every_permitted_snapshotted_target: Bool, routing_rotation_rewrites_fanout_obligation: Bool, target_stays_outstanding_across_restart: Bool }), req_ack_events: Seq({ input: { existing_subscription: Bool, reply_kind: Str, returned_event_id_and_sig_valid: Bool }, publish_acknowledged: Bool, shows_nothing_about_earlier_store_or_forward: Bool, treated_as_evidence_publication_failed: Bool }), select_0x8014_events: Seq({ delivery_compliant: Bool, input: { delivered_as_kind442: Bool, delivered_as_kind444: Bool, omits_relays_tag: Bool, uses_target_wrap_pk_and_keypackage_ref: Bool, valid_0x8014_entry_present_in_extensions: Bool }, kind442_delivery_required: Bool, kind444_downgrade_forbidden: Bool }), select_failclosed_events: Seq({ candidate_or_offer_rejected: Bool, fail_closed_required: Bool, input: { candidate_kind: Str, failure_case: Str }, primary_creator_omits_leaf_or_mixes_remove: Bool, reinit_held_or_aborted_until_valid_offer: Bool, silent_fallback_permitted: Bool }), select_newer_0x8014_events: Seq({ input: { client_selects_older_pre_0x8014_candidate: Bool, considering_older_pre_0x8014_candidate_same_slot: Bool, newer_valid_0x8014_candidate_in_slot_observed: Bool }, multiple_relay_query_permitted: Bool, older_pre_0x8014_selection_forbidden: Bool, older_pre_0x8014_selection_permitted: Bool }), select_receiver_policy_events: Seq({ delivery_accepted: Bool, input: { default_transitional_receiver_policy: Bool, delivery_kind: Str, receiver_is_0x8014_capable: Bool, strict_pq_welcome_only_opt_in: Bool }, kind442_accepted: Bool, kind444_legacy_accepted: Bool, pairing_delivery_accepted: Bool, refusal_leaves_keypackages_untouched: Bool }), select_transitional_events: Seq({ input: { default_transitional_policy: Bool, kind444_targets_only_the_non_0x8014_keypackage: Bool, selected_valid_keypackage_omits_0x8014: Bool, strict_excludes_non_0x8014_30443_before_commit: Bool, strict_holds_or_aborts_non_0x8014_reinit_offer: Bool, strict_pq_welcome_required_policy: Bool }, legacy_kind444_delivery_permitted: Bool, sibling_0x8014_downgrade_permitted: Bool, strict_policy_compliant: Bool }), slot_deletion_events: Seq({ candidate_covered_by_held_request: Bool, candidate_selection_permitted: Bool, fetch_kind5_with_keypackages: Bool, input: { candidate_at_or_before_request_created_at: Bool, inviter_holds_deletion_request: Bool, request_valid_signed_kind5_same_author_matching_a_tag: Bool, slot_covered_directly_or_derived_secondary: Bool } }), subscription_events: Seq({ every_relay_fetch_required: Bool, filter_replaces_receiver_validation: Bool, group_fetch_from_routing_state_relays: Bool, group_subscription_h_filter_valid: Bool, input: { fetched_from_one_or_more_relays_in_routing_state: Bool, filter_replaces_signed_event_and_exact_h_validation: Bool, h_filter_matches_current_routing_id: Bool, h_filter_matches_prior_required_routing_id: Bool, subscription_kind: Str } }), welcome_decode_failure_events: Seq({ candidate_key_state_left_untouched: Bool, delivery_rejected: Bool, input: { failure_stage: Str, trial_decapsulation_unmatched_non_target: Bool }, silently_ignored_as_non_target: Bool }), welcome_mixed_commit_events: Seq({ input: { commit_adds_multiple_members: Bool, default_transitional_policy: Bool, kind442_delivery_for_0x8014_member_present: Bool, kind442_delivery_uses_target_wrap_pk_and_ref: Bool, kind444_delivery_carries_relays_tag: Bool, legacy_kind444_non_0x8014_delivery_present: Bool }, kind442_delivery_properly_wrapped: Bool, kind444_delivery_carries_relays: Bool, mixed_delivery_permitted: Bool, sibling_0x8014_delivery_downgraded: Bool }), wire_size_tree_source_events: Seq({ external_tree_should_be_used: Bool, input: { any_added_keypackage_lacks_0xf2e1: Bool, every_added_keypackage_advertises_0xf2e1: Bool, external_ratchet_tree_used: Bool, serialized_welcome_size_above_64kib_threshold: Bool, stays_inline: Bool, welcome_envelope: Str }, must_stay_inline: Bool, tree_source_compliant: Bool }) };
  *)
  s

(*
  @type: (({ any_added_keypackage_lacks_0xf2e1: Bool, every_added_keypackage_advertises_0xf2e1: Bool, external_ratchet_tree_used: Bool, serialized_welcome_size_above_64kib_threshold: Bool, stays_inline: Bool, welcome_envelope: Str }) => Bool);
*)
treeSourceCompliantRule(x_1049) ==
  IF mustStayInlineRule(x_1049)
  THEN x_1049["stays_inline"]
  ELSE IF externalTreeShouldRule(x_1049)
  THEN x_1049["external_ratchet_tree_used"]
  ELSE TRUE

(*
  @type: (({ client_selects_older_pre_0x8014_candidate: Bool, considering_older_pre_0x8014_candidate_same_slot: Bool, newer_valid_0x8014_candidate_in_slot_observed: Bool }) => Bool);
*)
olderSelectionPermittedRule(x_812) == ~(olderSelectionForbiddenRule(x_812))

(*
  @type: (({ default_transitional_receiver_policy: Bool, delivery_kind: Str, receiver_is_0x8014_capable: Bool, strict_pq_welcome_only_opt_in: Bool }) => Bool);
*)
deliveryAcceptedRule(x_922) ==
  IF x_922["delivery_kind"] = "kind442"
  THEN kind442AcceptedRule(x_922)
  ELSE IF x_922["delivery_kind"] = "kind444_legacy"
  THEN kind444LegacyAcceptedRule(x_922)
  ELSE pairingAcceptedRule(x_922)

(*
  @type: (({ candidate_at_or_before_request_created_at: Bool, inviter_holds_deletion_request: Bool, request_valid_signed_kind5_same_author_matching_a_tag: Bool, slot_covered_directly_or_derived_secondary: Bool }) => Bool);
*)
candidateSelectionPermittedRule(x_950) == ~(coveredByHeldRequestRule(x_950))

(*
  @type: (() => Bool);
*)
init ==
  s
      = [kp_publication_events |-> <<>>,
        kp_client_tag_events |-> <<>>,
        kp_app_components_events |-> <<>>,
        kp_slot_newest_events |-> <<>>,
        kp_slot_id_events |-> <<>>,
        kp_slot_dedup_events |-> <<>>,
        kp_slot_order_events |-> <<>>,
        welcome_mixed_commit_events |-> <<>>,
        welcome_decode_failure_events |-> <<>>,
        publish_fanout_events |-> <<>>,
        req_ack_events |-> <<>>,
        select_0x8014_events |-> <<>>,
        select_failclosed_events |-> <<>>,
        select_newer_0x8014_events |-> <<>>,
        select_transitional_events |-> <<>>,
        select_receiver_policy_events |-> <<>>,
        slot_deletion_events |-> <<>>,
        subscription_events |-> <<>>,
        wire_size_tree_source_events |-> <<>>]

(*
  @type: (({ authored_by_keypackage_owner_account: Bool, content_is_base64_mls_key_package: Bool, private_init_key_published: Bool, signed_as_normal_nostr_event: Bool }) => Bool);
*)
attemptKpPublication(x_2266) ==
  LET (*
    @type: (() => { input: { authored_by_keypackage_owner_account: Bool, content_is_base64_mls_key_package: Bool, private_init_key_published: Bool, signed_as_normal_nostr_event: Bool }, private_init_key_kept_private: Bool, publication_valid: Bool });
  *)
  ev ==
    [input |-> x_2266,
      publication_valid |-> publicationValidRule(x_2266),
      private_init_key_kept_private |-> privateInitKeyKeptPrivateRule(x_2266)]
  IN
  s'
      := [
        s EXCEPT
          !["kp_publication_events"] = Append(s["kp_publication_events"], (ev))
      ]

(*
  @type: (({ client_tag_count: Int, first_value_valid_utf8_1_64: Bool }) => Bool);
*)
attemptKpClientTag(x_2297) ==
  LET (*
    @type: (() => { client_tag_affects_validity_selection_or_state: Bool, client_tag_effectively_present: Bool, client_tag_metadata_only: Bool, input: { client_tag_count: Int, first_value_valid_utf8_1_64: Bool } });
  *)
  ev ==
    [input |-> x_2297,
      client_tag_metadata_only |-> clientTagMetadataOnlyRule(x_2297),
      client_tag_affects_validity_selection_or_state |->
        clientTagAffectsRule(x_2297),
      client_tag_effectively_present |-> clientTagEffectivelyPresentRule(x_2297)]
  IN
  s'
      := [
        s EXCEPT
          !["kp_client_tag_events"] = Append(s["kp_client_tag_events"], (ev))
      ]

(*
  @type: (({ includes_0x8009: Bool, includes_0x8011_when_v3: Bool, leafnode_proof_data_validated: Bool, leafnode_support_list_validated: Bool, v3_capable_client: Bool }) => Bool);
*)
attemptKpAppComponents(x_2328) ==
  LET (*
    @type: (() => { app_components_tag_compliant: Bool, input: { includes_0x8009: Bool, includes_0x8011_when_v3: Bool, leafnode_proof_data_validated: Bool, leafnode_support_list_validated: Bool, v3_capable_client: Bool }, leafnode_validation_required: Bool, transport_tag_is_advertisement_only: Bool });
  *)
  ev ==
    [input |-> x_2328,
      app_components_tag_compliant |-> appComponentsTagCompliantRule(x_2328),
      leafnode_validation_required |-> leafnodeValidationRequiredRule(x_2328),
      transport_tag_is_advertisement_only |->
        transportTagAdvertisementOnlyRule(x_2328)]
  IN
  s'
      := [
        s EXCEPT
          !["kp_app_components_events"] =
            Append(s["kp_app_components_events"], (ev))
      ]

(*
  @type: (({ lower_event_id_on_equal_timestamp: Bool, same_slot_author_kind_d: Bool, timestamp_relation_to_held: Str, valid_event: Bool }) => Bool);
*)
attemptKpSlotNewest(x_2353) ==
  LET (*
    @type: (() => { input: { lower_event_id_on_equal_timestamp: Bool, same_slot_author_kind_d: Bool, timestamp_relation_to_held: Str, valid_event: Bool }, kept_as_newest_for_slot: Bool });
  *)
  ev == [input |-> x_2353, kept_as_newest_for_slot |-> keptAsNewestRule(x_2353)]
  IN
  s'
      := [
        s EXCEPT
          !["kp_slot_newest_events"] = Append(s["kp_slot_newest_events"], (ev))
      ]

(*
  @type: (({ ciphersuite: Str, d_primary_derived_from_identity_material: Bool, derives_secondary_from_primary: Bool, generates_unrelated_second_random_d: Bool, retains_primary_locally_for_device_lifetime: Bool, uses_canonical_primary_slot_for_0x0001: Bool }) => Bool);
*)
attemptKpSlotId(x_2384) ==
  LET (*
    @type: (() => { input: { ciphersuite: Str, d_primary_derived_from_identity_material: Bool, derives_secondary_from_primary: Bool, generates_unrelated_second_random_d: Bool, retains_primary_locally_for_device_lifetime: Bool, uses_canonical_primary_slot_for_0x0001: Bool }, primary_derived_from_identity_material: Bool, slot_id_compliant: Bool, unrelated_second_random_d_generated: Bool });
  *)
  ev ==
    [input |-> x_2384,
      slot_id_compliant |-> slotIdCompliantRule(x_2384),
      unrelated_second_random_d_generated |-> unrelatedSecondRandomDRule(x_2384),
      primary_derived_from_identity_material |->
        primaryDerivedFromIdentityRule(x_2384)]
  IN
  s'
      := [
        s EXCEPT
          !["kp_slot_id_events"] = Append(s["kp_slot_id_events"], (ev))
      ]

(*
  @type: (({ keeps_publishing_canonical_slots: Bool, publishes_into_unrelated_slot: Bool, slots_share_logical_device: Bool }) => Bool);
*)
attemptKpSlotDedup(x_2418) ==
  LET (*
    @type: (() => { canonical_slots_kept_publishing: Bool, cleanup_should_delete_other_slots: Bool, device_joins_through_only_one_welcome: Bool, input: { keeps_publishing_canonical_slots: Bool, publishes_into_unrelated_slot: Bool, slots_share_logical_device: Bool }, unrelated_slot_kept_separate_logical_device: Bool });
  *)
  ev ==
    [input |-> x_2418,
      cleanup_should_delete_other_slots |-> cleanupShouldDeleteRule(x_2418),
      canonical_slots_kept_publishing |-> canonicalSlotsKeptRule(x_2418),
      unrelated_slot_kept_separate_logical_device |->
        unrelatedSlotSeparateRule(x_2418),
      device_joins_through_only_one_welcome |-> joinsOnlyOneWelcomeRule(x_2418)]
  IN
  s'
      := [
        s EXCEPT
          !["kp_slot_dedup_events"] = Append(s["kp_slot_dedup_events"], (ev))
      ]

(*
  @type: (({ candidate_a_decoded_i_tag_lower: Bool, candidate_b_decoded_i_tag_lower: Bool, candidates_equivalent_after_foundation_ranking: Bool, i_tag_hex_decoded_before_comparison: Bool, selection_must_leave_some_out: Bool }) => Bool);
*)
attemptKpSlotOrder(x_2452) ==
  LET (*
    @type: (() => { candidate_a_ordered_before_b: Bool, comparison_uses_decoded_bytes: Bool, input: { candidate_a_decoded_i_tag_lower: Bool, candidate_b_decoded_i_tag_lower: Bool, candidates_equivalent_after_foundation_ranking: Bool, i_tag_hex_decoded_before_comparison: Bool, selection_must_leave_some_out: Bool }, order_never_removes_fresh_candidate: Bool, order_tiebreak_applies: Bool });
  *)
  ev ==
    [input |-> x_2452,
      comparison_uses_decoded_bytes |-> comparisonUsesDecodedBytesRule(x_2452),
      order_tiebreak_applies |-> orderTiebreakAppliesRule(x_2452),
      candidate_a_ordered_before_b |-> candidateAOrderedBeforeBRule(x_2452),
      order_never_removes_fresh_candidate |-> orderNeverRemovesFreshRule(x_2452)]
  IN
  s'
      := [
        s EXCEPT
          !["kp_slot_order_events"] = Append(s["kp_slot_order_events"], (ev))
      ]

(*
  @type: (({ commit_adds_multiple_members: Bool, default_transitional_policy: Bool, kind442_delivery_for_0x8014_member_present: Bool, kind442_delivery_uses_target_wrap_pk_and_ref: Bool, kind444_delivery_carries_relays_tag: Bool, legacy_kind444_non_0x8014_delivery_present: Bool }) => Bool);
*)
attemptWelcomeMixedCommit(x_2486) ==
  LET (*
    @type: (() => { input: { commit_adds_multiple_members: Bool, default_transitional_policy: Bool, kind442_delivery_for_0x8014_member_present: Bool, kind442_delivery_uses_target_wrap_pk_and_ref: Bool, kind444_delivery_carries_relays_tag: Bool, legacy_kind444_non_0x8014_delivery_present: Bool }, kind442_delivery_properly_wrapped: Bool, kind444_delivery_carries_relays: Bool, mixed_delivery_permitted: Bool, sibling_0x8014_delivery_downgraded: Bool });
  *)
  ev ==
    [input |-> x_2486,
      mixed_delivery_permitted |-> mixedDeliveryPermittedRule(x_2486),
      kind442_delivery_properly_wrapped |-> kind442ProperlyWrappedRule(x_2486),
      kind444_delivery_carries_relays |-> kind444CarriesRelaysRule(x_2486),
      sibling_0x8014_delivery_downgraded |-> siblingDowngradeRule(x_2486)]
  IN
  s'
      := [
        s EXCEPT
          !["welcome_mixed_commit_events"] =
            Append(s["welcome_mixed_commit_events"], (ev))
      ]

(*
  @type: (({ failure_stage: Str, trial_decapsulation_unmatched_non_target: Bool }) => Bool);
*)
attemptWelcomeDecodeFailure(x_2517) ==
  LET (*
    @type: (() => { candidate_key_state_left_untouched: Bool, delivery_rejected: Bool, input: { failure_stage: Str, trial_decapsulation_unmatched_non_target: Bool }, silently_ignored_as_non_target: Bool });
  *)
  ev ==
    [input |-> x_2517,
      delivery_rejected |-> deliveryRejectedRule(x_2517),
      candidate_key_state_left_untouched |-> candidateKeyUntouchedRule(x_2517),
      silently_ignored_as_non_target |-> silentlyIgnoredNonTargetRule(x_2517)]
  IN
  s'
      := [
        s EXCEPT
          !["welcome_decode_failure_events"] =
            Append(s["welcome_decode_failure_events"], (ev))
      ]

(*
  @type: (({ first_accepted_ack_received: Bool, remaining_permitted_targets_unattempted: Bool, routing_rotated_after_snapshot: Bool, target_has_no_attempt_and_policy_permits: Bool, targets_complete_or_transport_expired: Bool }) => Bool);
*)
attemptPublishFanout(x_2557) ==
  LET (*
    @type: (() => { fanout_obligation_complete: Bool, first_ack_permits_skipping_remaining_targets: Bool, input: { first_accepted_ack_received: Bool, remaining_permitted_targets_unattempted: Bool, routing_rotated_after_snapshot: Bool, target_has_no_attempt_and_policy_permits: Bool, targets_complete_or_transport_expired: Bool }, later_fanout_returns_pending_publish_or_restages: Bool, must_attempt_every_permitted_snapshotted_target: Bool, routing_rotation_rewrites_fanout_obligation: Bool, target_stays_outstanding_across_restart: Bool });
  *)
  ev ==
    [input |-> x_2557,
      first_ack_permits_skipping_remaining_targets |->
        firstAckPermitsSkippingRule(x_2557),
      must_attempt_every_permitted_snapshotted_target |->
        mustAttemptEveryPermittedRule(x_2557),
      fanout_obligation_complete |-> fanoutCompleteRule(x_2557),
      target_stays_outstanding_across_restart |-> targetOutstandingRule(x_2557),
      routing_rotation_rewrites_fanout_obligation |->
        routingRotationRewritesRule(x_2557),
      later_fanout_returns_pending_publish_or_restages |->
        laterFanoutSideEffectRule(x_2557)]
  IN
  s'
      := [
        s EXCEPT
          !["publish_fanout_events"] = Append(s["publish_fanout_events"], (ev))
      ]

(*
  @type: (({ existing_subscription: Bool, reply_kind: Str, returned_event_id_and_sig_valid: Bool }) => Bool);
*)
attemptReqAck(x_2588) ==
  LET (*
    @type: (() => { input: { existing_subscription: Bool, reply_kind: Str, returned_event_id_and_sig_valid: Bool }, publish_acknowledged: Bool, shows_nothing_about_earlier_store_or_forward: Bool, treated_as_evidence_publication_failed: Bool });
  *)
  ev ==
    [input |-> x_2588,
      publish_acknowledged |-> publishAcknowledgedRule(x_2588),
      shows_nothing_about_earlier_store_or_forward |-> showsNothingRule(x_2588),
      treated_as_evidence_publication_failed |->
        treatedAsEvidenceFailedRule(x_2588)]
  IN
  s' := [ s EXCEPT !["req_ack_events"] = Append(s["req_ack_events"], (ev)) ]

(*
  @type: (({ delivered_as_kind442: Bool, delivered_as_kind444: Bool, omits_relays_tag: Bool, uses_target_wrap_pk_and_keypackage_ref: Bool, valid_0x8014_entry_present_in_extensions: Bool }) => Bool);
*)
attemptSelect0x8014(x_2619) ==
  LET (*
    @type: (() => { delivery_compliant: Bool, input: { delivered_as_kind442: Bool, delivered_as_kind444: Bool, omits_relays_tag: Bool, uses_target_wrap_pk_and_keypackage_ref: Bool, valid_0x8014_entry_present_in_extensions: Bool }, kind442_delivery_required: Bool, kind444_downgrade_forbidden: Bool });
  *)
  ev ==
    [input |-> x_2619,
      kind442_delivery_required |-> kind442RequiredRule(x_2619),
      kind444_downgrade_forbidden |-> kind444DowngradeForbiddenRule(x_2619),
      delivery_compliant |-> deliveryCompliantRule(x_2619)]
  IN
  s'
      := [
        s EXCEPT
          !["select_0x8014_events"] = Append(s["select_0x8014_events"], (ev))
      ]

(*
  @type: (({ candidate_kind: Str, failure_case: Str }) => Bool);
*)
attemptSelectFailclosed(x_2656) ==
  LET (*
    @type: (() => { candidate_or_offer_rejected: Bool, fail_closed_required: Bool, input: { candidate_kind: Str, failure_case: Str }, primary_creator_omits_leaf_or_mixes_remove: Bool, reinit_held_or_aborted_until_valid_offer: Bool, silent_fallback_permitted: Bool });
  *)
  ev ==
    [input |-> x_2656,
      fail_closed_required |-> failClosedRequiredRule(x_2656),
      silent_fallback_permitted |-> silentFallbackPermittedRule(x_2656),
      candidate_or_offer_rejected |-> candidateOrOfferRejectedRule(x_2656),
      reinit_held_or_aborted_until_valid_offer |-> reinitHoldRule(x_2656),
      primary_creator_omits_leaf_or_mixes_remove |->
        omitsLeafOrMixesRemoveRule(x_2656)]
  IN
  s'
      := [
        s EXCEPT
          !["select_failclosed_events"] =
            Append(s["select_failclosed_events"], (ev))
      ]

(*
  @type: (({ default_transitional_policy: Bool, kind444_targets_only_the_non_0x8014_keypackage: Bool, selected_valid_keypackage_omits_0x8014: Bool, strict_excludes_non_0x8014_30443_before_commit: Bool, strict_holds_or_aborts_non_0x8014_reinit_offer: Bool, strict_pq_welcome_required_policy: Bool }) => Bool);
*)
attemptSelectTransitional(x_2718) ==
  LET (*
    @type: (() => { input: { default_transitional_policy: Bool, kind444_targets_only_the_non_0x8014_keypackage: Bool, selected_valid_keypackage_omits_0x8014: Bool, strict_excludes_non_0x8014_30443_before_commit: Bool, strict_holds_or_aborts_non_0x8014_reinit_offer: Bool, strict_pq_welcome_required_policy: Bool }, legacy_kind444_delivery_permitted: Bool, sibling_0x8014_downgrade_permitted: Bool, strict_policy_compliant: Bool });
  *)
  ev ==
    [input |-> x_2718,
      legacy_kind444_delivery_permitted |-> legacyPermittedRule(x_2718),
      sibling_0x8014_downgrade_permitted |->
        siblingDowngradePermittedRule(x_2718),
      strict_policy_compliant |-> strictPolicyCompliantRule(x_2718)]
  IN
  s'
      := [
        s EXCEPT
          !["select_transitional_events"] =
            Append(s["select_transitional_events"], (ev))
      ]

(*
  @type: (({ fetched_from_one_or_more_relays_in_routing_state: Bool, filter_replaces_signed_event_and_exact_h_validation: Bool, h_filter_matches_current_routing_id: Bool, h_filter_matches_prior_required_routing_id: Bool, subscription_kind: Str }) => Bool);
*)
attemptSubscription(x_2820) ==
  LET (*
    @type: (() => { every_relay_fetch_required: Bool, filter_replaces_receiver_validation: Bool, group_fetch_from_routing_state_relays: Bool, group_subscription_h_filter_valid: Bool, input: { fetched_from_one_or_more_relays_in_routing_state: Bool, filter_replaces_signed_event_and_exact_h_validation: Bool, h_filter_matches_current_routing_id: Bool, h_filter_matches_prior_required_routing_id: Bool, subscription_kind: Str } });
  *)
  ev ==
    [input |-> x_2820,
      group_subscription_h_filter_valid |-> groupFilterValidRule(x_2820),
      group_fetch_from_routing_state_relays |-> groupFetchRule(x_2820),
      every_relay_fetch_required |-> everyRelayRequiredRule(x_2820),
      filter_replaces_receiver_validation |->
        filterReplacesValidationRule(x_2820)]
  IN
  s'
      := [
        s EXCEPT
          !["subscription_events"] = Append(s["subscription_events"], (ev))
      ]

(*
  @type: (({ client_selects_older_pre_0x8014_candidate: Bool, considering_older_pre_0x8014_candidate_same_slot: Bool, newer_valid_0x8014_candidate_in_slot_observed: Bool }) => Bool);
*)
attemptSelectNewer0x8014(x_2687) ==
  LET (*
    @type: (() => { input: { client_selects_older_pre_0x8014_candidate: Bool, considering_older_pre_0x8014_candidate_same_slot: Bool, newer_valid_0x8014_candidate_in_slot_observed: Bool }, multiple_relay_query_permitted: Bool, older_pre_0x8014_selection_forbidden: Bool, older_pre_0x8014_selection_permitted: Bool });
  *)
  ev ==
    [input |-> x_2687,
      older_pre_0x8014_selection_forbidden |->
        olderSelectionForbiddenRule(x_2687),
      older_pre_0x8014_selection_permitted |->
        olderSelectionPermittedRule(x_2687),
      multiple_relay_query_permitted |-> multipleRelayQueryPermittedRule(x_2687)]
  IN
  s'
      := [
        s EXCEPT
          !["select_newer_0x8014_events"] =
            Append(s["select_newer_0x8014_events"], (ev))
      ]

(*
  @type: (({ default_transitional_receiver_policy: Bool, delivery_kind: Str, receiver_is_0x8014_capable: Bool, strict_pq_welcome_only_opt_in: Bool }) => Bool);
*)
attemptSelectReceiverPolicy(x_2755) ==
  LET (*
    @type: (() => { delivery_accepted: Bool, input: { default_transitional_receiver_policy: Bool, delivery_kind: Str, receiver_is_0x8014_capable: Bool, strict_pq_welcome_only_opt_in: Bool }, kind442_accepted: Bool, kind444_legacy_accepted: Bool, pairing_delivery_accepted: Bool, refusal_leaves_keypackages_untouched: Bool });
  *)
  ev ==
    [input |-> x_2755,
      delivery_accepted |-> deliveryAcceptedRule(x_2755),
      kind442_accepted |-> kind442AcceptedRule(x_2755),
      kind444_legacy_accepted |-> kind444LegacyAcceptedRule(x_2755),
      pairing_delivery_accepted |-> pairingAcceptedRule(x_2755),
      refusal_leaves_keypackages_untouched |->
        refusalLeavesUntouchedRule(x_2755)]
  IN
  s'
      := [
        s EXCEPT
          !["select_receiver_policy_events"] =
            Append(s["select_receiver_policy_events"], (ev))
      ]

(*
  @type: (({ candidate_at_or_before_request_created_at: Bool, inviter_holds_deletion_request: Bool, request_valid_signed_kind5_same_author_matching_a_tag: Bool, slot_covered_directly_or_derived_secondary: Bool }) => Bool);
*)
attemptSlotDeletion(x_2786) ==
  LET (*
    @type: (() => { candidate_covered_by_held_request: Bool, candidate_selection_permitted: Bool, fetch_kind5_with_keypackages: Bool, input: { candidate_at_or_before_request_created_at: Bool, inviter_holds_deletion_request: Bool, request_valid_signed_kind5_same_author_matching_a_tag: Bool, slot_covered_directly_or_derived_secondary: Bool } });
  *)
  ev ==
    [input |-> x_2786,
      candidate_covered_by_held_request |-> coveredByHeldRequestRule(x_2786),
      candidate_selection_permitted |-> candidateSelectionPermittedRule(x_2786),
      fetch_kind5_with_keypackages |-> fetchKind5WithKeyPackagesRule(x_2786)]
  IN
  s'
      := [
        s EXCEPT
          !["slot_deletion_events"] = Append(s["slot_deletion_events"], (ev))
      ]

(*
  @type: (({ any_added_keypackage_lacks_0xf2e1: Bool, every_added_keypackage_advertises_0xf2e1: Bool, external_ratchet_tree_used: Bool, serialized_welcome_size_above_64kib_threshold: Bool, stays_inline: Bool, welcome_envelope: Str }) => Bool);
*)
attemptWireSizeTreeSource(x_2851) ==
  LET (*
    @type: (() => { external_tree_should_be_used: Bool, input: { any_added_keypackage_lacks_0xf2e1: Bool, every_added_keypackage_advertises_0xf2e1: Bool, external_ratchet_tree_used: Bool, serialized_welcome_size_above_64kib_threshold: Bool, stays_inline: Bool, welcome_envelope: Str }, must_stay_inline: Bool, tree_source_compliant: Bool });
  *)
  ev ==
    [input |-> x_2851,
      external_tree_should_be_used |-> externalTreeShouldRule(x_2851),
      must_stay_inline |-> mustStayInlineRule(x_2851),
      tree_source_compliant |-> treeSourceCompliantRule(x_2851)]
  IN
  s'
      := [
        s EXCEPT
          !["wire_size_tree_source_events"] =
            Append(s["wire_size_tree_source_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomKpPublication ==
  \E i \in 0 .. Len((KeyPackagePublicationChoices)) - 1:
    attemptKpPublication((KeyPackagePublicationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomKpClientTag ==
  \E i \in 0 .. Len((KeyPackageClientTagChoices)) - 1:
    attemptKpClientTag((KeyPackageClientTagChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomKpAppComponents ==
  \E i \in 0 .. Len((KeyPackageAppComponentsChoices)) - 1:
    attemptKpAppComponents((KeyPackageAppComponentsChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomKpSlotNewest ==
  \E i \in 0 .. Len((KeyPackageSlotNewestChoices)) - 1:
    attemptKpSlotNewest((KeyPackageSlotNewestChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomKpSlotId ==
  \E i \in 0 .. Len((KeyPackageSlotIdChoices)) - 1:
    attemptKpSlotId((KeyPackageSlotIdChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomKpSlotDedup ==
  \E i \in 0 .. Len((KeyPackageSlotDedupChoices)) - 1:
    attemptKpSlotDedup((KeyPackageSlotDedupChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomKpSlotOrder ==
  \E i \in 0 .. Len((KeyPackageSlotOrderChoices)) - 1:
    attemptKpSlotOrder((KeyPackageSlotOrderChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomWelcomeMixedCommit ==
  \E i \in 0 .. Len((WelcomeMixedCommitChoices)) - 1:
    attemptWelcomeMixedCommit((WelcomeMixedCommitChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomWelcomeDecodeFailure ==
  \E i \in 0 .. Len((WelcomeDecodeFailureChoices)) - 1:
    attemptWelcomeDecodeFailure((WelcomeDecodeFailureChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomPublishFanout ==
  \E i \in 0 .. Len((PublishFanoutChoices)) - 1:
    attemptPublishFanout((PublishFanoutChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomReqAck ==
  \E i \in 0 .. Len((ReqAckChoices)) - 1:
    attemptReqAck((ReqAckChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSelect0x8014 ==
  \E i \in 0 .. Len((Select0x8014Choices)) - 1:
    attemptSelect0x8014((Select0x8014Choices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSelectFailclosed ==
  \E i \in 0 .. Len((SelectFailclosedChoices)) - 1:
    attemptSelectFailclosed((SelectFailclosedChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSelectTransitional ==
  \E i \in 0 .. Len((SelectTransitionalChoices)) - 1:
    attemptSelectTransitional((SelectTransitionalChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSubscription ==
  \E i \in 0 .. Len((SubscriptionChoices)) - 1:
    attemptSubscription((SubscriptionChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
randomSelectNewer0x8014 ==
  \E i \in 0 .. Len((SelectNewer0x8014Choices)) - 1:
    attemptSelectNewer0x8014((SelectNewer0x8014Choices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSelectReceiverPolicy ==
  \E i \in 0 .. Len((SelectReceiverPolicyChoices)) - 1:
    attemptSelectReceiverPolicy((SelectReceiverPolicyChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSlotDeletion ==
  \E i \in 0 .. Len((SlotDeletionChoices)) - 1:
    attemptSlotDeletion((SlotDeletionChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomWireSizeTreeSource ==
  \E i \in 0 .. Len((WireSizeTreeSourceChoices)) - 1:
    attemptWireSizeTreeSource((WireSizeTreeSourceChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomKpPublication
    \/ randomKpClientTag
    \/ randomKpAppComponents
    \/ randomKpSlotNewest
    \/ randomKpSlotId
    \/ randomKpSlotDedup
    \/ randomKpSlotOrder
    \/ randomWelcomeMixedCommit
    \/ randomWelcomeDecodeFailure
    \/ randomPublishFanout
    \/ randomReqAck
    \/ randomSelect0x8014
    \/ randomSelectFailclosed
    \/ randomSelectNewer0x8014
    \/ randomSelectTransitional
    \/ randomSelectReceiverPolicy
    \/ randomSlotDeletion
    \/ randomSubscription
    \/ randomWireSizeTreeSource

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
