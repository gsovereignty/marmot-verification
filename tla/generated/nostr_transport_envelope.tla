----------------------- MODULE nostr_transport_envelope -----------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (({ rumor_has_sig: Bool, rumor_pubkey_equals_seal_pubkey: Bool, seal_id_and_sig_verified: Bool, seal_kind_13_empty_tags: Bool }) => Bool);
*)
welcomeProcessingPermittedRule(x_1001) ==
  ((~(x_1001["rumor_has_sig"]) /\ x_1001["seal_id_and_sig_verified"])
      /\ x_1001["seal_kind_13_empty_tags"])
    /\ x_1001["rumor_pubkey_equals_seal_pubkey"]

(*
  @type: (({ addressed_to_own_account_identity: Bool }) => Bool);
*)
welcomeRejectedRule(x_1010) == ~(x_1010["addressed_to_own_account_identity"])

(*
  @type: (({ addressed_to_own_account_identity: Bool }) => Bool);
*)
welcomeAcceptedRule(x_1018) == x_1018["addressed_to_own_account_identity"]

(*
  @type: (({ delivery_kind: Str, e_names_keypackage_published_by_this_device: Bool, i_matches_local_kind463_offer: Bool, opened_by_local_retained_wrap_sk: Bool }) => Bool);
*)
addressedToThisDeviceRule(x_1044) ==
  IF x_1044["delivery_kind"] = "442"
  THEN x_1044["opened_by_local_retained_wrap_sk"]
  ELSE IF x_1044["delivery_kind"] = "444_e"
  THEN x_1044["e_names_keypackage_published_by_this_device"]
  ELSE x_1044["i_matches_local_kind463_offer"]

(*
  @type: (({ delivery_kind: Str, e_names_keypackage_published_by_this_device: Bool, i_matches_local_kind463_offer: Bool, opened_by_local_retained_wrap_sk: Bool }) => Bool);
*)
treatedAsFailedJoinRule(x_1065) == FALSE

(*
  @type: (({ delivery_kind: Str, e_names_keypackage_published_by_this_device: Bool, i_matches_local_kind463_offer: Bool, opened_by_local_retained_wrap_sk: Bool }) => Bool);
*)
preventsOwnDeliveryRule(x_1071) == FALSE

(*
  @type: (({ is_epoch1_reinit_welcome: Bool, keypackageref_matches_local_kind463_offer: Bool, reinit_only_consumption_guard_satisfied: Bool }) => Bool);
*)
guardRefusalRule(x_1088) ==
  (x_1088["is_epoch1_reinit_welcome"]
      /\ x_1088["keypackageref_matches_local_kind463_offer"])
    /\ ~(x_1088["reinit_only_consumption_guard_satisfied"])

(*
  @type: (({ is_epoch1_reinit_welcome: Bool, keypackageref_matches_local_kind463_offer: Bool, reinit_only_consumption_guard_satisfied: Bool }) => Bool);
*)
guardViolationAcceptedRule(x_1116) == FALSE

(*
  @type: (({ rumor_kind: Str, rumor_pubkey_is_own_account: Bool, seal_signer_is_own_account: Bool }) => Bool);
*)
isPairingMessageRule(x_1126) == x_1126["rumor_kind"] = "pairing"

(*
  @type: (({ rumor_kind: Str, rumor_pubkey_is_own_account: Bool, seal_signer_is_own_account: Bool }) => Bool);
*)
pairingRumorDroppedRule(x_1145) ==
  x_1145["rumor_kind"] = "pairing"
    /\ ~(x_1145["seal_signer_is_own_account"]
      /\ x_1145["rumor_pubkey_is_own_account"])

(*
  @type: (({ rumor_kind: Str, rumor_pubkey_is_own_account: Bool, seal_signer_is_own_account: Bool }) => Bool);
*)
pairingMessageAcceptedRule(x_1163) ==
  (x_1163["rumor_kind"] = "pairing" /\ x_1163["seal_signer_is_own_account"])
    /\ x_1163["rumor_pubkey_is_own_account"]

(*
  @type: (({ rumor_kind: Str, rumor_pubkey_is_own_account: Bool, seal_signer_is_own_account: Bool }) => Bool);
*)
rumorTagsIgnoredRule(x_1169) == TRUE

(*
  @type: (({ requires_inner_decoded_field_before_parser_recovers: Bool, validates_complete_event_shape_before_peel: Bool }) => Bool);
*)
peelPermittedRule(x_1177) ==
  x_1177["validates_complete_event_shape_before_peel"]

(*
  @type: (({ requires_inner_decoded_field_before_parser_recovers: Bool, validates_complete_event_shape_before_peel: Bool }) => Bool);
*)
validatesShapeBeforePeelerRule(x_1185) ==
  x_1185["validates_complete_event_shape_before_peel"]

(*
  @type: (({ requires_inner_decoded_field_before_parser_recovers: Bool, validates_complete_event_shape_before_peel: Bool }) => Bool);
*)
requiresInnerDecodeBeforeParserRule(x_1191) == FALSE

(*
  @type: (({ carries_mls_bytes: Bool, client_links_devices: Bool, event_shape: Str, every_owning_shape_rule_satisfied: Bool }) => Bool);
*)
shapeRulesEnforcedRule(x_1199) == x_1199["every_owning_shape_rule_satisfied"]

(*
  @type: (({ carries_mls_bytes: Bool, client_links_devices: Bool, event_shape: Str, every_owning_shape_rule_satisfied: Bool }) => Bool);
*)
peelInputPermittedRule(x_1211) ==
  x_1211["every_owning_shape_rule_satisfied"] /\ x_1211["carries_mls_bytes"]

(*
  @type: (({ carries_mls_bytes: Bool, client_links_devices: Bool, event_shape: Str, every_owning_shape_rule_satisfied: Bool }) => Bool);
*)
pairingWrapKeptRule(x_1225) ==
  x_1225["event_shape"] = "kind1059_pairing" /\ x_1225["client_links_devices"]

(*
  @type: (({ carries_mls_bytes: Bool, client_links_devices: Bool, event_shape: Str, every_owning_shape_rule_satisfied: Bool }) => Bool);
*)
droppedAsUnsupportedKindRule(x_1231) == FALSE

(*
  @type: (({ deduplicates_before_applying_state: Bool, uses_nostr_event_id_for_dedup: Bool, uses_recovered_mls_message_id: Bool }) => Bool);
*)
nostrEventIdIsDedupIdRule(x_1237) == FALSE

(*
  @type: (({ deduplicates_before_applying_state: Bool, uses_nostr_event_id_for_dedup: Bool, uses_recovered_mls_message_id: Bool }) => Bool);
*)
recoveredMessageIdIsDedupIdRule(x_1245) ==
  x_1245["uses_recovered_mls_message_id"]

(*
  @type: (({ deduplicates_before_applying_state: Bool, uses_nostr_event_id_for_dedup: Bool, uses_recovered_mls_message_id: Bool }) => Bool);
*)
dedupBeforeApplyRule(x_1253) == x_1253["deduplicates_before_applying_state"]

(*
  @type: (({ deduplicates_before_applying_state: Bool, uses_nostr_event_id_for_dedup: Bool, uses_recovered_mls_message_id: Bool }) => Bool);
*)
redeliveryCollapsedRule(x_1265) ==
  x_1265["uses_recovered_mls_message_id"]
    /\ x_1265["deduplicates_before_applying_state"]

(*
  @type: (({ hint_kind: Str, used_to_choose_group_state: Bool }) => Bool);
*)
orderChoosesGroupStateRule(x_1271) == FALSE

(*
  @type: (({ hint_kind: Str, used_to_choose_group_state: Bool }) => Bool);
*)
fetchHintOnlyRule(x_1277) == TRUE

(*
  @type: (() => Seq({ field_role: Str, nip01_id_and_signature_verified: Bool }));
*)
EventAuthChoices ==
  <<
    [nip01_id_and_signature_verified |-> TRUE, field_role |-> "routing"], [nip01_id_and_signature_verified |->
        FALSE,
      field_role |-> "routing"], [nip01_id_and_signature_verified |-> FALSE,
      field_role |-> "replay"], [nip01_id_and_signature_verified |-> FALSE,
      field_role |-> "telemetry"], [nip01_id_and_signature_verified |-> FALSE,
      field_role |-> "keypackage"], [nip01_id_and_signature_verified |-> TRUE,
      field_role |-> "metadata"]
  >>

(*
  @type: (() => Seq({ e_tag_claims_keypackage_event: Bool, fetched_referenced_kind30443: Bool, verified_decoded_keypackageref: Bool }));
*)
TagTrustChoices ==
  <<
    [e_tag_claims_keypackage_event |-> TRUE,
      fetched_referenced_kind30443 |-> FALSE,
      verified_decoded_keypackageref |-> FALSE], [e_tag_claims_keypackage_event |->
        TRUE,
      fetched_referenced_kind30443 |-> TRUE,
      verified_decoded_keypackageref |-> FALSE], [e_tag_claims_keypackage_event |->
        TRUE,
      fetched_referenced_kind30443 |-> TRUE,
      verified_decoded_keypackageref |-> TRUE], [e_tag_claims_keypackage_event |->
        FALSE,
      fetched_referenced_kind30443 |-> FALSE,
      verified_decoded_keypackageref |-> FALSE], [e_tag_claims_keypackage_event |->
        FALSE,
      fetched_referenced_kind30443 |-> TRUE,
      verified_decoded_keypackageref |-> TRUE]
  >>

(*
  @type: (() => Seq({ local_safety_policy_refuses: Bool, relay_url_valid: Bool, rewrites_signed_group_state: Bool }));
*)
RelayUrlChoices ==
  <<
    [relay_url_valid |-> TRUE,
      local_safety_policy_refuses |-> TRUE,
      rewrites_signed_group_state |-> TRUE], [relay_url_valid |-> TRUE,
      local_safety_policy_refuses |-> FALSE,
      rewrites_signed_group_state |-> FALSE], [relay_url_valid |-> FALSE,
      local_safety_policy_refuses |-> TRUE,
      rewrites_signed_group_state |-> FALSE], [relay_url_valid |-> TRUE,
      local_safety_policy_refuses |-> FALSE,
      rewrites_signed_group_state |-> TRUE]
  >>

(*
  @type: (() => Seq({ ephemeral_equals_sender_account: Bool, ephemeral_reused_across_events: Bool, signed_by_matching_ephemeral_key: Bool, uses_fresh_ephemeral_key: Bool }));
*)
GroupMsgKeyChoices ==
  <<
    [uses_fresh_ephemeral_key |-> TRUE,
      signed_by_matching_ephemeral_key |-> TRUE,
      ephemeral_equals_sender_account |-> FALSE,
      ephemeral_reused_across_events |-> FALSE], [uses_fresh_ephemeral_key |->
        TRUE,
      signed_by_matching_ephemeral_key |-> FALSE,
      ephemeral_equals_sender_account |-> FALSE,
      ephemeral_reused_across_events |-> FALSE], [uses_fresh_ephemeral_key |->
        TRUE,
      signed_by_matching_ephemeral_key |-> TRUE,
      ephemeral_equals_sender_account |-> TRUE,
      ephemeral_reused_across_events |-> FALSE], [uses_fresh_ephemeral_key |->
        TRUE,
      signed_by_matching_ephemeral_key |-> TRUE,
      ephemeral_equals_sender_account |-> FALSE,
      ephemeral_reused_across_events |-> TRUE], [uses_fresh_ephemeral_key |->
        FALSE,
      signed_by_matching_ephemeral_key |-> TRUE,
      ephemeral_equals_sender_account |-> FALSE,
      ephemeral_reused_across_events |-> FALSE]
  >>

(*
  @type: (() => Seq({ same_label_context_pair: Bool, usage: Str }));
*)
GroupMsgKdfChoices ==
  <<
    [usage |-> "kind445_group_message_outer", same_label_context_pair |-> TRUE],
    [usage |-> "app_payload", same_label_context_pair |-> TRUE], [usage |->
        "media",
      same_label_context_pair |-> TRUE], [usage |-> "stream_record",
      same_label_context_pair |-> TRUE], [usage |-> "other_feature_key",
      same_label_context_pair |-> TRUE], [usage |->
        "kind445_group_message_outer",
      same_label_context_pair |-> FALSE]
  >>

(*
  @type: (() => Seq({ length_12_bytes: Bool, sampled_independently: Bool, uniform_csprng: Bool }));
*)
GroupMsgNonceChoices ==
  <<
    [length_12_bytes |-> TRUE,
      sampled_independently |-> TRUE,
      uniform_csprng |-> TRUE], [length_12_bytes |-> FALSE,
      sampled_independently |-> TRUE,
      uniform_csprng |-> TRUE], [length_12_bytes |-> TRUE,
      sampled_independently |-> FALSE,
      uniform_csprng |-> TRUE], [length_12_bytes |-> TRUE,
      sampled_independently |-> TRUE,
      uniform_csprng |-> FALSE], [length_12_bytes |-> FALSE,
      sampled_independently |-> FALSE,
      uniform_csprng |-> FALSE]
  >>

(*
  @type: (() => Seq({ attempts_outer_decrypt: Bool, id_and_sig_verified_before_decrypt: Bool, infers_account_identity_from_signature: Bool, sender_identity_from_mls_after_decrypt: Bool }));
*)
GroupMsgDecryptChoices ==
  <<
    [id_and_sig_verified_before_decrypt |-> TRUE,
      attempts_outer_decrypt |-> TRUE,
      infers_account_identity_from_signature |-> FALSE,
      sender_identity_from_mls_after_decrypt |-> TRUE], [id_and_sig_verified_before_decrypt |->
        FALSE,
      attempts_outer_decrypt |-> TRUE,
      infers_account_identity_from_signature |-> FALSE,
      sender_identity_from_mls_after_decrypt |-> FALSE], [id_and_sig_verified_before_decrypt |->
        TRUE,
      attempts_outer_decrypt |-> TRUE,
      infers_account_identity_from_signature |-> TRUE,
      sender_identity_from_mls_after_decrypt |-> TRUE], [id_and_sig_verified_before_decrypt |->
        TRUE,
      attempts_outer_decrypt |-> FALSE,
      infers_account_identity_from_signature |-> FALSE,
      sender_identity_from_mls_after_decrypt |-> FALSE]
  >>

(*
  @type: (() => Seq({ evidence_kind: Str, used_to_choose_group_state: Bool }));
*)
GroupMsgEvidenceChoices ==
  <<
    [evidence_kind |-> "event_id", used_to_choose_group_state |-> FALSE], [evidence_kind |->
        "relay_timestamp",
      used_to_choose_group_state |-> FALSE], [evidence_kind |-> "arrival_order",
      used_to_choose_group_state |-> FALSE], [evidence_kind |->
        "subscription_order",
      used_to_choose_group_state |-> FALSE], [evidence_kind |-> "event_id",
      used_to_choose_group_state |-> TRUE], [evidence_kind |-> "relay_timestamp",
      used_to_choose_group_state |-> TRUE]
  >>

(*
  @type: (() => Seq({ current_canonical_epoch_candidate: Bool, retained_rollback_horizon_candidate: Bool, staged_local_commit_candidate: Bool, staged_trial_applies_inbound_during_pending: Bool, transport_evidence_widens_set: Bool, trial_decryption_chooses_branch: Bool }));
*)
DecryptCandidatesChoices ==
  <<
    [current_canonical_epoch_candidate |-> TRUE,
      retained_rollback_horizon_candidate |-> TRUE,
      staged_local_commit_candidate |-> TRUE,
      transport_evidence_widens_set |-> FALSE,
      trial_decryption_chooses_branch |-> FALSE,
      staged_trial_applies_inbound_during_pending |-> FALSE], [current_canonical_epoch_candidate |->
        FALSE,
      retained_rollback_horizon_candidate |-> TRUE,
      staged_local_commit_candidate |-> TRUE,
      transport_evidence_widens_set |-> FALSE,
      trial_decryption_chooses_branch |-> FALSE,
      staged_trial_applies_inbound_during_pending |-> FALSE], [current_canonical_epoch_candidate |->
        TRUE,
      retained_rollback_horizon_candidate |-> FALSE,
      staged_local_commit_candidate |-> TRUE,
      transport_evidence_widens_set |-> FALSE,
      trial_decryption_chooses_branch |-> FALSE,
      staged_trial_applies_inbound_during_pending |-> FALSE], [current_canonical_epoch_candidate |->
        TRUE,
      retained_rollback_horizon_candidate |-> TRUE,
      staged_local_commit_candidate |-> FALSE,
      transport_evidence_widens_set |-> FALSE,
      trial_decryption_chooses_branch |-> FALSE,
      staged_trial_applies_inbound_during_pending |-> FALSE], [current_canonical_epoch_candidate |->
        TRUE,
      retained_rollback_horizon_candidate |-> TRUE,
      staged_local_commit_candidate |-> TRUE,
      transport_evidence_widens_set |-> TRUE,
      trial_decryption_chooses_branch |-> FALSE,
      staged_trial_applies_inbound_during_pending |-> FALSE], [current_canonical_epoch_candidate |->
        TRUE,
      retained_rollback_horizon_candidate |-> TRUE,
      staged_local_commit_candidate |-> TRUE,
      transport_evidence_widens_set |-> FALSE,
      trial_decryption_chooses_branch |-> TRUE,
      staged_trial_applies_inbound_during_pending |-> FALSE], [current_canonical_epoch_candidate |->
        TRUE,
      retained_rollback_horizon_candidate |-> TRUE,
      staged_local_commit_candidate |-> TRUE,
      transport_evidence_widens_set |-> FALSE,
      trial_decryption_chooses_branch |-> FALSE,
      staged_trial_applies_inbound_during_pending |-> TRUE]
  >>

(*
  @type: (() => Seq({ candidate_set_changed: Bool, records_terminally_seen: Bool, resource_limit_or_attempt_budget_exhausted: Bool, retried_after_candidate_change: Bool, some_candidate_key_authenticates: Bool }));
*)
DecryptFailureChoices ==
  <<
    [some_candidate_key_authenticates |-> TRUE,
      resource_limit_or_attempt_budget_exhausted |-> FALSE,
      records_terminally_seen |-> FALSE,
      candidate_set_changed |-> FALSE,
      retried_after_candidate_change |-> FALSE], [some_candidate_key_authenticates |->
        FALSE,
      resource_limit_or_attempt_budget_exhausted |-> FALSE,
      records_terminally_seen |-> FALSE,
      candidate_set_changed |-> TRUE,
      retried_after_candidate_change |-> TRUE], [some_candidate_key_authenticates |->
        FALSE,
      resource_limit_or_attempt_budget_exhausted |-> FALSE,
      records_terminally_seen |-> FALSE,
      candidate_set_changed |-> TRUE,
      retried_after_candidate_change |-> FALSE], [some_candidate_key_authenticates |->
        FALSE,
      resource_limit_or_attempt_budget_exhausted |-> TRUE,
      records_terminally_seen |-> TRUE,
      candidate_set_changed |-> FALSE,
      retried_after_candidate_change |-> FALSE], [some_candidate_key_authenticates |->
        FALSE,
      resource_limit_or_attempt_budget_exhausted |-> FALSE,
      records_terminally_seen |-> FALSE,
      candidate_set_changed |-> FALSE,
      retried_after_candidate_change |-> FALSE]
  >>

(*
  @type: (() => Seq({ blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drops_or_defers_input: Bool, budget_makes_invalid_input_valid: Bool, capacity_available: Bool, chooses_canonical_group_state: Bool, eose_reported: Bool, local_cursor_advanced: Bool, range_contains_resource_refused_event: Bool, refetch_overlap_after_capacity: Bool }));
*)
DecryptRefusedChoices ==
  <<
    [eose_reported |-> TRUE,
      local_cursor_advanced |-> TRUE,
      range_contains_resource_refused_event |-> FALSE,
      refetch_overlap_after_capacity |-> FALSE,
      capacity_available |-> FALSE,
      blocks_unrelated_valid_input |-> FALSE,
      chooses_canonical_group_state |-> FALSE,
      budget_drops_or_defers_input |-> FALSE,
      budget_makes_invalid_input_valid |-> FALSE,
      budget_changes_candidate_key_set |-> FALSE], [eose_reported |-> TRUE,
      local_cursor_advanced |-> TRUE,
      range_contains_resource_refused_event |-> TRUE,
      refetch_overlap_after_capacity |-> FALSE,
      capacity_available |-> FALSE,
      blocks_unrelated_valid_input |-> FALSE,
      chooses_canonical_group_state |-> FALSE,
      budget_drops_or_defers_input |-> FALSE,
      budget_makes_invalid_input_valid |-> FALSE,
      budget_changes_candidate_key_set |-> FALSE], [eose_reported |-> TRUE,
      local_cursor_advanced |-> TRUE,
      range_contains_resource_refused_event |-> TRUE,
      refetch_overlap_after_capacity |-> TRUE,
      capacity_available |-> TRUE,
      blocks_unrelated_valid_input |-> FALSE,
      chooses_canonical_group_state |-> FALSE,
      budget_drops_or_defers_input |-> FALSE,
      budget_makes_invalid_input_valid |-> FALSE,
      budget_changes_candidate_key_set |-> FALSE], [eose_reported |-> TRUE,
      local_cursor_advanced |-> TRUE,
      range_contains_resource_refused_event |-> TRUE,
      refetch_overlap_after_capacity |-> FALSE,
      capacity_available |-> TRUE,
      blocks_unrelated_valid_input |-> FALSE,
      chooses_canonical_group_state |-> FALSE,
      budget_drops_or_defers_input |-> FALSE,
      budget_makes_invalid_input_valid |-> FALSE,
      budget_changes_candidate_key_set |-> FALSE], [eose_reported |-> FALSE,
      local_cursor_advanced |-> FALSE,
      range_contains_resource_refused_event |-> FALSE,
      refetch_overlap_after_capacity |-> FALSE,
      capacity_available |-> FALSE,
      blocks_unrelated_valid_input |-> FALSE,
      chooses_canonical_group_state |-> FALSE,
      budget_drops_or_defers_input |-> FALSE,
      budget_makes_invalid_input_valid |-> FALSE,
      budget_changes_candidate_key_set |-> FALSE], [eose_reported |-> TRUE,
      local_cursor_advanced |-> TRUE,
      range_contains_resource_refused_event |-> FALSE,
      refetch_overlap_after_capacity |-> FALSE,
      capacity_available |-> FALSE,
      blocks_unrelated_valid_input |-> TRUE,
      chooses_canonical_group_state |-> TRUE,
      budget_drops_or_defers_input |-> TRUE,
      budget_makes_invalid_input_valid |-> TRUE,
      budget_changes_candidate_key_set |-> TRUE]
  >>

(*
  @type: (() => Seq({ expiration_tag_matches_computed: Bool, expiration_tag_present: Bool, uses_tag_for_branch_selection: Bool, uses_tag_for_ordering: Bool, uses_tag_for_validity: Bool }));
*)
ExpirationChoices ==
  <<
    [expiration_tag_present |-> TRUE,
      expiration_tag_matches_computed |-> TRUE,
      uses_tag_for_validity |-> FALSE,
      uses_tag_for_ordering |-> FALSE,
      uses_tag_for_branch_selection |-> FALSE], [expiration_tag_present |-> TRUE,
      expiration_tag_matches_computed |-> FALSE,
      uses_tag_for_validity |-> FALSE,
      uses_tag_for_ordering |-> FALSE,
      uses_tag_for_branch_selection |-> FALSE], [expiration_tag_present |->
        FALSE,
      expiration_tag_matches_computed |-> FALSE,
      uses_tag_for_validity |-> FALSE,
      uses_tag_for_ordering |-> FALSE,
      uses_tag_for_branch_selection |-> FALSE], [expiration_tag_present |-> TRUE,
      expiration_tag_matches_computed |-> TRUE,
      uses_tag_for_validity |-> TRUE,
      uses_tag_for_ordering |-> FALSE,
      uses_tag_for_branch_selection |-> FALSE], [expiration_tag_present |-> TRUE,
      expiration_tag_matches_computed |-> FALSE,
      uses_tag_for_validity |-> FALSE,
      uses_tag_for_ordering |-> TRUE,
      uses_tag_for_branch_selection |-> TRUE]
  >>

(*
  @type: (() => Seq({ hint_marks_event_invalid: Bool, hint_treated_as_authenticated_metadata: Bool, recipient_has_published_10050: Bool, sender_has_contextual_hint: Bool }));
*)
InboxRelayChoices ==
  <<
    [recipient_has_published_10050 |-> TRUE,
      sender_has_contextual_hint |-> TRUE,
      hint_treated_as_authenticated_metadata |-> TRUE,
      hint_marks_event_invalid |-> TRUE], [recipient_has_published_10050 |->
        TRUE,
      sender_has_contextual_hint |-> FALSE,
      hint_treated_as_authenticated_metadata |-> FALSE,
      hint_marks_event_invalid |-> FALSE], [recipient_has_published_10050 |->
        FALSE,
      sender_has_contextual_hint |-> TRUE,
      hint_treated_as_authenticated_metadata |-> FALSE,
      hint_marks_event_invalid |-> FALSE], [recipient_has_published_10050 |->
        FALSE,
      sender_has_contextual_hint |-> FALSE,
      hint_treated_as_authenticated_metadata |-> FALSE,
      hint_marks_event_invalid |-> FALSE]
  >>

(*
  @type: (() => Seq({ keypackage_pointer_names_single_keypackage: Bool, serialized_mls_welcome_covers_other_members: Bool }));
*)
WelcomeInlineChoices ==
  <<
    [serialized_mls_welcome_covers_other_members |-> TRUE,
      keypackage_pointer_names_single_keypackage |-> TRUE], [serialized_mls_welcome_covers_other_members |->
        FALSE,
      keypackage_pointer_names_single_keypackage |-> TRUE], [serialized_mls_welcome_covers_other_members |->
        TRUE,
      keypackage_pointer_names_single_keypackage |-> FALSE]
  >>

(*
  @type: (() => Seq({ is_epoch1_reinit_offer_welcome: Bool, offer_carries_0x8014: Bool, travels_i_tagged_kind444: Bool, travels_kind442_delivery_kind_2: Bool, travels_kind461_sibling_welcome: Bool }));
*)
WelcomeReinitRouteChoices ==
  <<
    [is_epoch1_reinit_offer_welcome |-> TRUE,
      offer_carries_0x8014 |-> TRUE,
      travels_kind442_delivery_kind_2 |-> TRUE,
      travels_i_tagged_kind444 |-> FALSE,
      travels_kind461_sibling_welcome |-> FALSE], [is_epoch1_reinit_offer_welcome |->
        TRUE,
      offer_carries_0x8014 |-> FALSE,
      travels_kind442_delivery_kind_2 |-> FALSE,
      travels_i_tagged_kind444 |-> TRUE,
      travels_kind461_sibling_welcome |-> FALSE], [is_epoch1_reinit_offer_welcome |->
        TRUE,
      offer_carries_0x8014 |-> TRUE,
      travels_kind442_delivery_kind_2 |-> FALSE,
      travels_i_tagged_kind444 |-> FALSE,
      travels_kind461_sibling_welcome |-> TRUE], [is_epoch1_reinit_offer_welcome |->
        TRUE,
      offer_carries_0x8014 |-> FALSE,
      travels_kind442_delivery_kind_2 |-> FALSE,
      travels_i_tagged_kind444 |-> FALSE,
      travels_kind461_sibling_welcome |-> FALSE], [is_epoch1_reinit_offer_welcome |->
        FALSE,
      offer_carries_0x8014 |-> FALSE,
      travels_kind442_delivery_kind_2 |-> FALSE,
      travels_i_tagged_kind444 |-> FALSE,
      travels_kind461_sibling_welcome |-> FALSE]
  >>

(*
  @type: (() => Seq({ consumes_private_kind460_sibling_keypackage: Bool, consumes_published_kind30443_keypackage: Bool, is_epoch1_reinit_welcome: Bool }));
*)
WelcomeReinitConsumeChoices ==
  <<
    [is_epoch1_reinit_welcome |-> TRUE,
      consumes_private_kind460_sibling_keypackage |-> TRUE,
      consumes_published_kind30443_keypackage |-> FALSE], [is_epoch1_reinit_welcome |->
        TRUE,
      consumes_private_kind460_sibling_keypackage |-> FALSE,
      consumes_published_kind30443_keypackage |-> TRUE], [is_epoch1_reinit_welcome |->
        TRUE,
      consumes_private_kind460_sibling_keypackage |-> FALSE,
      consumes_published_kind30443_keypackage |-> FALSE], [is_epoch1_reinit_welcome |->
        FALSE,
      consumes_private_kind460_sibling_keypackage |-> TRUE,
      consumes_published_kind30443_keypackage |-> FALSE]
  >>

(*
  @type: (() => Seq({ relays_tag_count: Int, treated_as_authoritative: Bool, unique_valid_relay_url_count: Int }));
*)
Kind444RelaysChoices ==
  <<
    [relays_tag_count |-> 1,
      unique_valid_relay_url_count |-> 1,
      treated_as_authoritative |-> FALSE], [relays_tag_count |-> 1,
      unique_valid_relay_url_count |-> 2,
      treated_as_authoritative |-> TRUE], [relays_tag_count |-> 2,
      unique_valid_relay_url_count |-> 1,
      treated_as_authoritative |-> FALSE], [relays_tag_count |-> 1,
      unique_valid_relay_url_count |-> 0,
      treated_as_authoritative |-> FALSE], [relays_tag_count |-> 0,
      unique_valid_relay_url_count |-> 1,
      treated_as_authoritative |-> FALSE]
  >>

(*
  @type: (() => Seq({ rumor_has_sig: Bool, rumor_pubkey_equals_seal_pubkey: Bool, seal_id_and_sig_verified: Bool, seal_kind_13_empty_tags: Bool }));
*)
Kind444SealChoices ==
  <<
    [rumor_has_sig |-> FALSE,
      seal_id_and_sig_verified |-> TRUE,
      seal_kind_13_empty_tags |-> TRUE,
      rumor_pubkey_equals_seal_pubkey |-> TRUE], [rumor_has_sig |-> TRUE,
      seal_id_and_sig_verified |-> TRUE,
      seal_kind_13_empty_tags |-> TRUE,
      rumor_pubkey_equals_seal_pubkey |-> TRUE], [rumor_has_sig |-> FALSE,
      seal_id_and_sig_verified |-> FALSE,
      seal_kind_13_empty_tags |-> TRUE,
      rumor_pubkey_equals_seal_pubkey |-> TRUE], [rumor_has_sig |-> FALSE,
      seal_id_and_sig_verified |-> TRUE,
      seal_kind_13_empty_tags |-> FALSE,
      rumor_pubkey_equals_seal_pubkey |-> TRUE], [rumor_has_sig |-> FALSE,
      seal_id_and_sig_verified |-> TRUE,
      seal_kind_13_empty_tags |-> TRUE,
      rumor_pubkey_equals_seal_pubkey |-> FALSE]
  >>

(*
  @type: (() => Seq({ addressed_to_own_account_identity: Bool }));
*)
WelcomeAddressedChoices ==
  <<
    [addressed_to_own_account_identity |-> TRUE], [addressed_to_own_account_identity |->
        FALSE]
  >>

(*
  @type: (() => Seq({ delivery_kind: Str, e_names_keypackage_published_by_this_device: Bool, i_matches_local_kind463_offer: Bool, opened_by_local_retained_wrap_sk: Bool }));
*)
WelcomeNontargetChoices ==
  <<
    [delivery_kind |-> "442",
      opened_by_local_retained_wrap_sk |-> TRUE,
      e_names_keypackage_published_by_this_device |-> FALSE,
      i_matches_local_kind463_offer |-> FALSE], [delivery_kind |-> "442",
      opened_by_local_retained_wrap_sk |-> FALSE,
      e_names_keypackage_published_by_this_device |-> FALSE,
      i_matches_local_kind463_offer |-> FALSE], [delivery_kind |-> "444_e",
      opened_by_local_retained_wrap_sk |-> FALSE,
      e_names_keypackage_published_by_this_device |-> TRUE,
      i_matches_local_kind463_offer |-> FALSE], [delivery_kind |-> "444_e",
      opened_by_local_retained_wrap_sk |-> FALSE,
      e_names_keypackage_published_by_this_device |-> FALSE,
      i_matches_local_kind463_offer |-> FALSE], [delivery_kind |-> "444_i",
      opened_by_local_retained_wrap_sk |-> FALSE,
      e_names_keypackage_published_by_this_device |-> FALSE,
      i_matches_local_kind463_offer |-> TRUE], [delivery_kind |-> "444_i",
      opened_by_local_retained_wrap_sk |-> FALSE,
      e_names_keypackage_published_by_this_device |-> FALSE,
      i_matches_local_kind463_offer |-> FALSE]
  >>

(*
  @type: (() => Seq({ is_epoch1_reinit_welcome: Bool, keypackageref_matches_local_kind463_offer: Bool, reinit_only_consumption_guard_satisfied: Bool }));
*)
WelcomeReinitGuardChoices ==
  <<
    [is_epoch1_reinit_welcome |-> TRUE,
      keypackageref_matches_local_kind463_offer |-> TRUE,
      reinit_only_consumption_guard_satisfied |-> TRUE], [is_epoch1_reinit_welcome |->
        TRUE,
      keypackageref_matches_local_kind463_offer |-> TRUE,
      reinit_only_consumption_guard_satisfied |-> FALSE], [is_epoch1_reinit_welcome |->
        TRUE,
      keypackageref_matches_local_kind463_offer |-> FALSE,
      reinit_only_consumption_guard_satisfied |-> FALSE], [is_epoch1_reinit_welcome |->
        FALSE,
      keypackageref_matches_local_kind463_offer |-> TRUE,
      reinit_only_consumption_guard_satisfied |-> FALSE], [is_epoch1_reinit_welcome |->
        FALSE,
      keypackageref_matches_local_kind463_offer |-> FALSE,
      reinit_only_consumption_guard_satisfied |-> TRUE]
  >>

(*
  @type: (() => Seq({ rumor_kind: Str, rumor_pubkey_is_own_account: Bool, seal_signer_is_own_account: Bool }));
*)
PairingChoices ==
  <<
    [rumor_kind |-> "pairing",
      seal_signer_is_own_account |-> TRUE,
      rumor_pubkey_is_own_account |-> TRUE], [rumor_kind |-> "pairing",
      seal_signer_is_own_account |-> TRUE,
      rumor_pubkey_is_own_account |-> FALSE], [rumor_kind |-> "pairing",
      seal_signer_is_own_account |-> FALSE,
      rumor_pubkey_is_own_account |-> TRUE], [rumor_kind |-> "other",
      seal_signer_is_own_account |-> TRUE,
      rumor_pubkey_is_own_account |-> TRUE], [rumor_kind |-> "other",
      seal_signer_is_own_account |-> FALSE,
      rumor_pubkey_is_own_account |-> FALSE]
  >>

(*
  @type: (() => Seq({ requires_inner_decoded_field_before_parser_recovers: Bool, validates_complete_event_shape_before_peel: Bool }));
*)
PeelValidationChoices ==
  <<
    [validates_complete_event_shape_before_peel |-> TRUE,
      requires_inner_decoded_field_before_parser_recovers |-> FALSE], [validates_complete_event_shape_before_peel |->
        FALSE,
      requires_inner_decoded_field_before_parser_recovers |-> FALSE], [validates_complete_event_shape_before_peel |->
        TRUE,
      requires_inner_decoded_field_before_parser_recovers |-> TRUE]
  >>

(*
  @type: (() => Seq({ carries_mls_bytes: Bool, client_links_devices: Bool, event_shape: Str, every_owning_shape_rule_satisfied: Bool }));
*)
PeelShapesChoices ==
  <<
    [event_shape |-> "kind445_group_message",
      every_owning_shape_rule_satisfied |-> TRUE,
      carries_mls_bytes |-> TRUE,
      client_links_devices |-> FALSE], [event_shape |-> "kind1059_welcome",
      every_owning_shape_rule_satisfied |-> TRUE,
      carries_mls_bytes |-> TRUE,
      client_links_devices |-> FALSE], [event_shape |-> "kind30443_keypackage",
      every_owning_shape_rule_satisfied |-> TRUE,
      carries_mls_bytes |-> TRUE,
      client_links_devices |-> FALSE], [event_shape |-> "kind1059_pairing",
      every_owning_shape_rule_satisfied |-> TRUE,
      carries_mls_bytes |-> FALSE,
      client_links_devices |-> TRUE], [event_shape |-> "kind445_group_message",
      every_owning_shape_rule_satisfied |-> FALSE,
      carries_mls_bytes |-> TRUE,
      client_links_devices |-> FALSE], [event_shape |-> "kind1059_pairing",
      every_owning_shape_rule_satisfied |-> FALSE,
      carries_mls_bytes |-> FALSE,
      client_links_devices |-> TRUE]
  >>

(*
  @type: (() => Seq({ deduplicates_before_applying_state: Bool, uses_nostr_event_id_for_dedup: Bool, uses_recovered_mls_message_id: Bool }));
*)
DedupChoices ==
  <<
    [uses_nostr_event_id_for_dedup |-> TRUE,
      uses_recovered_mls_message_id |-> TRUE,
      deduplicates_before_applying_state |-> TRUE], [uses_nostr_event_id_for_dedup |->
        FALSE,
      uses_recovered_mls_message_id |-> TRUE,
      deduplicates_before_applying_state |-> TRUE], [uses_nostr_event_id_for_dedup |->
        FALSE,
      uses_recovered_mls_message_id |-> FALSE,
      deduplicates_before_applying_state |-> TRUE], [uses_nostr_event_id_for_dedup |->
        FALSE,
      uses_recovered_mls_message_id |-> TRUE,
      deduplicates_before_applying_state |-> FALSE], [uses_nostr_event_id_for_dedup |->
        TRUE,
      uses_recovered_mls_message_id |-> FALSE,
      deduplicates_before_applying_state |-> FALSE]
  >>

(*
  @type: (() => Seq({ hint_kind: Str, used_to_choose_group_state: Bool }));
*)
OrderEvidenceChoices ==
  <<
    [hint_kind |-> "relay_created_at", used_to_choose_group_state |-> FALSE], [hint_kind |->
        "relay_arrival_order",
      used_to_choose_group_state |-> FALSE], [hint_kind |-> "subscription_order",
      used_to_choose_group_state |-> FALSE], [hint_kind |-> "relay_created_at",
      used_to_choose_group_state |-> TRUE], [hint_kind |-> "relay_arrival_order",
      used_to_choose_group_state |-> TRUE], [hint_kind |-> "subscription_order",
      used_to_choose_group_state |-> TRUE]
  >>

(*
  @type: (({ field_role: Str, nip01_id_and_signature_verified: Bool }) => Bool);
*)
fieldsTreatedAsAuthenticatedRule(x_378) ==
  x_378["nip01_id_and_signature_verified"]

(*
  @type: (({ field_role: Str, nip01_id_and_signature_verified: Bool }, Str) => Bool);
*)
trustedRoleRule(x_394, role_394) ==
  x_394["nip01_id_and_signature_verified"] /\ x_394["field_role"] = role_394

(*
  @type: (({ e_tag_claims_keypackage_event: Bool, fetched_referenced_kind30443: Bool, verified_decoded_keypackageref: Bool }) => Bool);
*)
eTagAsProofRule(x_432) == FALSE

(*
  @type: (({ e_tag_claims_keypackage_event: Bool, fetched_referenced_kind30443: Bool, verified_decoded_keypackageref: Bool }) => Bool);
*)
keypackageEvidenceTrustedRule(x_444) ==
  x_444["fetched_referenced_kind30443"]
    /\ x_444["verified_decoded_keypackageref"]

(*
  @type: (({ e_tag_claims_keypackage_event: Bool, fetched_referenced_kind30443: Bool, verified_decoded_keypackageref: Bool }) => Bool);
*)
fetchAndVerifyPerformedRule(x_456) ==
  x_456["fetched_referenced_kind30443"]
    /\ x_456["verified_decoded_keypackageref"]

(*
  @type: (({ local_safety_policy_refuses: Bool, relay_url_valid: Bool, rewrites_signed_group_state: Bool }) => Bool);
*)
publishRefusedLocallyRule(x_464) == x_464["local_safety_policy_refuses"]

(*
  @type: (({ local_safety_policy_refuses: Bool, relay_url_valid: Bool, rewrites_signed_group_state: Bool }) => Bool);
*)
rewroteSignedGroupStateRule(x_470) == FALSE

(*
  @type: (({ local_safety_policy_refuses: Bool, relay_url_valid: Bool, rewrites_signed_group_state: Bool }) => Bool);
*)
signedGroupStatePreservedRule(x_476) == TRUE

(*
  @type: (({ ephemeral_equals_sender_account: Bool, ephemeral_reused_across_events: Bool, signed_by_matching_ephemeral_key: Bool, uses_fresh_ephemeral_key: Bool }) => Bool);
*)
ephemeralKeyCompliantRule(x_498) ==
  ((x_498["uses_fresh_ephemeral_key"]
        /\ x_498["signed_by_matching_ephemeral_key"])
      /\ ~(x_498["ephemeral_equals_sender_account"]))
    /\ ~(x_498["ephemeral_reused_across_events"])

(*
  @type: (({ ephemeral_equals_sender_account: Bool, ephemeral_reused_across_events: Bool, signed_by_matching_ephemeral_key: Bool, uses_fresh_ephemeral_key: Bool }) => Bool);
*)
signedByMatchingRule(x_506) == x_506["signed_by_matching_ephemeral_key"]

(*
  @type: (({ ephemeral_equals_sender_account: Bool, ephemeral_reused_across_events: Bool, signed_by_matching_ephemeral_key: Bool, uses_fresh_ephemeral_key: Bool }) => Bool);
*)
ephemeralIsSenderAccountRule(x_514) == x_514["ephemeral_equals_sender_account"]

(*
  @type: (({ ephemeral_equals_sender_account: Bool, ephemeral_reused_across_events: Bool, signed_by_matching_ephemeral_key: Bool, uses_fresh_ephemeral_key: Bool }) => Bool);
*)
ephemeralReusedRule(x_522) == x_522["ephemeral_reused_across_events"]

(*
  @type: (({ same_label_context_pair: Bool, usage: Str }) => Bool);
*)
labelContextPairPermittedRule(x_532) ==
  x_532["usage"] = "kind445_group_message_outer"

(*
  @type: (({ same_label_context_pair: Bool, usage: Str }) => Bool);
*)
reusedForOtherUsageRule(x_538) == FALSE

(*
  @type: (({ length_12_bytes: Bool, sampled_independently: Bool, uniform_csprng: Bool }) => Bool);
*)
nonceCompliantRule(x_554) ==
  (x_554["length_12_bytes"] /\ x_554["sampled_independently"])
    /\ x_554["uniform_csprng"]

(*
  @type: (({ attempts_outer_decrypt: Bool, id_and_sig_verified_before_decrypt: Bool, infers_account_identity_from_signature: Bool, sender_identity_from_mls_after_decrypt: Bool }) => Bool);
*)
decryptPermittedRule(x_562) == x_562["id_and_sig_verified_before_decrypt"]

(*
  @type: (({ attempts_outer_decrypt: Bool, id_and_sig_verified_before_decrypt: Bool, infers_account_identity_from_signature: Bool, sender_identity_from_mls_after_decrypt: Bool }) => Bool);
*)
signatureProvesOnlyEnvelopeIntegrityRule(x_568) == TRUE

(*
  @type: (({ attempts_outer_decrypt: Bool, id_and_sig_verified_before_decrypt: Bool, infers_account_identity_from_signature: Bool, sender_identity_from_mls_after_decrypt: Bool }) => Bool);
*)
accountIdentityInferredRule(x_574) == FALSE

(*
  @type: (({ attempts_outer_decrypt: Bool, id_and_sig_verified_before_decrypt: Bool, infers_account_identity_from_signature: Bool, sender_identity_from_mls_after_decrypt: Bool }) => Bool);
*)
senderIdentityFromMlsRule(x_582) ==
  x_582["sender_identity_from_mls_after_decrypt"]

(*
  @type: (({ evidence_kind: Str, used_to_choose_group_state: Bool }) => Bool);
*)
choosesGroupStateRule(x_588) == FALSE

(*
  @type: (({ evidence_kind: Str, used_to_choose_group_state: Bool }) => Bool);
*)
transportEvidenceOnlyRule(x_594) == TRUE

(*
  @type: (({ current_canonical_epoch_candidate: Bool, retained_rollback_horizon_candidate: Bool, staged_local_commit_candidate: Bool, staged_trial_applies_inbound_during_pending: Bool, transport_evidence_widens_set: Bool, trial_decryption_chooses_branch: Bool }) => Bool);
*)
candidateSetValidRule(x_615) ==
  ((x_615["current_canonical_epoch_candidate"]
        /\ x_615["retained_rollback_horizon_candidate"])
      /\ x_615["staged_local_commit_candidate"])
    /\ ~(x_615["transport_evidence_widens_set"])

(*
  @type: (({ current_canonical_epoch_candidate: Bool, retained_rollback_horizon_candidate: Bool, staged_local_commit_candidate: Bool, staged_trial_applies_inbound_during_pending: Bool, transport_evidence_widens_set: Bool, trial_decryption_chooses_branch: Bool }) => Bool);
*)
widenedByTransportEvidenceRule(x_621) == FALSE

(*
  @type: (({ current_canonical_epoch_candidate: Bool, retained_rollback_horizon_candidate: Bool, staged_local_commit_candidate: Bool, staged_trial_applies_inbound_during_pending: Bool, transport_evidence_widens_set: Bool, trial_decryption_chooses_branch: Bool }) => Bool);
*)
trialDecryptionChoosesBranchRule(x_627) == FALSE

(*
  @type: (({ current_canonical_epoch_candidate: Bool, retained_rollback_horizon_candidate: Bool, staged_local_commit_candidate: Bool, staged_trial_applies_inbound_during_pending: Bool, transport_evidence_widens_set: Bool, trial_decryption_chooses_branch: Bool }) => Bool);
*)
stagedTrialAppliedWhilePendingRule(x_633) == FALSE

(*
  @type: (({ candidate_set_changed: Bool, records_terminally_seen: Bool, resource_limit_or_attempt_budget_exhausted: Bool, retried_after_candidate_change: Bool, some_candidate_key_authenticates: Bool }) => Str);
*)
availabilityCategoryRule(x_649) ==
  IF x_649["some_candidate_key_authenticates"]
  THEN "accepted"
  ELSE IF x_649["resource_limit_or_attempt_budget_exhausted"]
  THEN "resource_refused"
  ELSE "transport_deferred"

(*
  @type: (({ candidate_set_changed: Bool, records_terminally_seen: Bool, resource_limit_or_attempt_budget_exhausted: Bool, retried_after_candidate_change: Bool, some_candidate_key_authenticates: Bool }) => Bool);
*)
recordedTerminallySeenRule(x_655) == FALSE

(*
  @type: (({ blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drops_or_defers_input: Bool, budget_makes_invalid_input_valid: Bool, capacity_available: Bool, chooses_canonical_group_state: Bool, eose_reported: Bool, local_cursor_advanced: Bool, range_contains_resource_refused_event: Bool, refetch_overlap_after_capacity: Bool }) => Bool);
*)
rangeMarkedSynchronizedRule(x_706) ==
  (x_706["eose_reported"] /\ x_706["local_cursor_advanced"])
    /\ ~(x_706["range_contains_resource_refused_event"])

(*
  @type: (({ blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drops_or_defers_input: Bool, budget_makes_invalid_input_valid: Bool, capacity_available: Bool, chooses_canonical_group_state: Bool, eose_reported: Bool, local_cursor_advanced: Bool, range_contains_resource_refused_event: Bool, refetch_overlap_after_capacity: Bool }) => Bool);
*)
recoveryCompliantRule(x_724) ==
  (~(x_724["range_contains_resource_refused_event"])
      \/ ~(x_724["capacity_available"]))
    \/ x_724["refetch_overlap_after_capacity"]

(*
  @type: (({ blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drops_or_defers_input: Bool, budget_makes_invalid_input_valid: Bool, capacity_available: Bool, chooses_canonical_group_state: Bool, eose_reported: Bool, local_cursor_advanced: Bool, range_contains_resource_refused_event: Bool, refetch_overlap_after_capacity: Bool }) => Bool);
*)
blocksUnrelatedRule(x_730) == FALSE

(*
  @type: (({ blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drops_or_defers_input: Bool, budget_makes_invalid_input_valid: Bool, capacity_available: Bool, chooses_canonical_group_state: Bool, eose_reported: Bool, local_cursor_advanced: Bool, range_contains_resource_refused_event: Bool, refetch_overlap_after_capacity: Bool }) => Bool);
*)
choosesCanonicalStateRule(x_736) == FALSE

(*
  @type: (({ blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drops_or_defers_input: Bool, budget_makes_invalid_input_valid: Bool, capacity_available: Bool, chooses_canonical_group_state: Bool, eose_reported: Bool, local_cursor_advanced: Bool, range_contains_resource_refused_event: Bool, refetch_overlap_after_capacity: Bool }) => Bool);
*)
budgetDropPermittedRule(x_744) == x_744["budget_drops_or_defers_input"]

(*
  @type: (({ blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drops_or_defers_input: Bool, budget_makes_invalid_input_valid: Bool, capacity_available: Bool, chooses_canonical_group_state: Bool, eose_reported: Bool, local_cursor_advanced: Bool, range_contains_resource_refused_event: Bool, refetch_overlap_after_capacity: Bool }) => Bool);
*)
budgetMakesInvalidValidRule(x_750) == FALSE

(*
  @type: (({ blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drops_or_defers_input: Bool, budget_makes_invalid_input_valid: Bool, capacity_available: Bool, chooses_canonical_group_state: Bool, eose_reported: Bool, local_cursor_advanced: Bool, range_contains_resource_refused_event: Bool, refetch_overlap_after_capacity: Bool }) => Bool);
*)
budgetChangesCandidateSetRule(x_756) == FALSE

(*
  @type: (({ expiration_tag_matches_computed: Bool, expiration_tag_present: Bool, uses_tag_for_branch_selection: Bool, uses_tag_for_ordering: Bool, uses_tag_for_validity: Bool }) => Bool);
*)
messageInvalidatedRule(x_762) == FALSE

(*
  @type: (({ expiration_tag_matches_computed: Bool, expiration_tag_present: Bool, uses_tag_for_branch_selection: Bool, uses_tag_for_ordering: Bool, uses_tag_for_validity: Bool }) => Bool);
*)
usedForValidityRule(x_768) == FALSE

(*
  @type: (({ expiration_tag_matches_computed: Bool, expiration_tag_present: Bool, uses_tag_for_branch_selection: Bool, uses_tag_for_ordering: Bool, uses_tag_for_validity: Bool }) => Bool);
*)
usedForOrderingRule(x_774) == FALSE

(*
  @type: (({ expiration_tag_matches_computed: Bool, expiration_tag_present: Bool, uses_tag_for_branch_selection: Bool, uses_tag_for_ordering: Bool, uses_tag_for_validity: Bool }) => Bool);
*)
usedForBranchSelectionRule(x_780) == FALSE

(*
  @type: (({ hint_marks_event_invalid: Bool, hint_treated_as_authenticated_metadata: Bool, recipient_has_published_10050: Bool, sender_has_contextual_hint: Bool }) => Str);
*)
publishTargetModeRule(x_800) ==
  IF x_800["recipient_has_published_10050"]
    /\ x_800["sender_has_contextual_hint"]
  THEN "10050_and_hint"
  ELSE IF x_800["recipient_has_published_10050"]
  THEN "10050_only"
  ELSE "hints_only"

(*
  @type: (({ hint_marks_event_invalid: Bool, hint_treated_as_authenticated_metadata: Bool, recipient_has_published_10050: Bool, sender_has_contextual_hint: Bool }) => Bool);
*)
publishesTo10050InboxRule(x_808) == x_808["recipient_has_published_10050"]

(*
  @type: (({ hint_marks_event_invalid: Bool, hint_treated_as_authenticated_metadata: Bool, recipient_has_published_10050: Bool, sender_has_contextual_hint: Bool }) => Bool);
*)
contextualHintAllowedRule(x_816) == x_816["sender_has_contextual_hint"]

(*
  @type: (({ hint_marks_event_invalid: Bool, hint_treated_as_authenticated_metadata: Bool, recipient_has_published_10050: Bool, sender_has_contextual_hint: Bool }) => Bool);
*)
hintIsAuthenticatedMetadataRule(x_822) == FALSE

(*
  @type: (({ hint_marks_event_invalid: Bool, hint_treated_as_authenticated_metadata: Bool, recipient_has_published_10050: Bool, sender_has_contextual_hint: Bool }) => Bool);
*)
hintChangesEventValidityRule(x_828) == FALSE

(*
  @type: (({ keypackage_pointer_names_single_keypackage: Bool, serialized_mls_welcome_covers_other_members: Bool }) => Bool);
*)
inlineCoveringOtherMembersPermittedRule(x_834) == TRUE

(*
  @type: (({ keypackage_pointer_names_single_keypackage: Bool, serialized_mls_welcome_covers_other_members: Bool }) => Bool);
*)
keypackagePointerValidRule(x_842) ==
  x_842["keypackage_pointer_names_single_keypackage"]

(*
  @type: (({ keypackage_pointer_names_single_keypackage: Bool, serialized_mls_welcome_covers_other_members: Bool }) => Bool);
*)
inlineDeliveryPermittedRule(x_850) ==
  x_850["keypackage_pointer_names_single_keypackage"]

(*
  @type: (({ is_epoch1_reinit_offer_welcome: Bool, offer_carries_0x8014: Bool, travels_i_tagged_kind444: Bool, travels_kind442_delivery_kind_2: Bool, travels_kind461_sibling_welcome: Bool }) => Bool);
*)
kind461UsedForEpoch1ReinitRule(x_856) == FALSE

(*
  @type: (({ is_epoch1_reinit_offer_welcome: Bool, offer_carries_0x8014: Bool, travels_i_tagged_kind444: Bool, travels_kind442_delivery_kind_2: Bool, travels_kind461_sibling_welcome: Bool }) => Bool);
*)
reinitRoutingCompliantRule(x_892) ==
  (~(x_892["is_epoch1_reinit_offer_welcome"])
      \/ ((x_892["offer_carries_0x8014"]
          /\ x_892["travels_kind442_delivery_kind_2"])
        /\ ~(x_892["travels_kind461_sibling_welcome"])))
    \/ ((~(x_892["offer_carries_0x8014"]) /\ x_892["travels_i_tagged_kind444"])
      /\ ~(x_892["travels_kind461_sibling_welcome"]))

(*
  @type: (({ consumes_private_kind460_sibling_keypackage: Bool, consumes_published_kind30443_keypackage: Bool, is_epoch1_reinit_welcome: Bool }) => Bool);
*)
privateKind460ConsumptionForReinitRule(x_898) == FALSE

(*
  @type: (({ consumes_private_kind460_sibling_keypackage: Bool, consumes_published_kind30443_keypackage: Bool, is_epoch1_reinit_welcome: Bool }) => Bool);
*)
publishedKind30443ConsumptionForReinitRule(x_904) == FALSE

(*
  @type: (({ consumes_private_kind460_sibling_keypackage: Bool, consumes_published_kind30443_keypackage: Bool, is_epoch1_reinit_welcome: Bool }) => Bool);
*)
consumptionCompliantRule(x_923) ==
  ~(x_923["is_epoch1_reinit_welcome"])
    \/ (~(x_923["consumes_private_kind460_sibling_keypackage"])
      /\ ~(x_923["consumes_published_kind30443_keypackage"]))

(*
  @type: (({ relays_tag_count: Int, treated_as_authoritative: Bool, unique_valid_relay_url_count: Int }) => Bool);
*)
relaysTagValidRule(x_939) ==
  x_939["relays_tag_count"] = 1 /\ x_939["unique_valid_relay_url_count"] >= 1

(*
  @type: (({ relays_tag_count: Int, treated_as_authoritative: Bool, unique_valid_relay_url_count: Int }) => Bool);
*)
relaysTagAuthoritativeRule(x_945) == FALSE

(*
  @type: (({ relays_tag_count: Int, treated_as_authoritative: Bool, unique_valid_relay_url_count: Int }) => Bool);
*)
supersededByGroupinfoRule(x_951) == TRUE

(*
  @type: (({ rumor_has_sig: Bool, rumor_pubkey_equals_seal_pubkey: Bool, seal_id_and_sig_verified: Bool, seal_kind_13_empty_tags: Bool }) => Bool);
*)
rumorSigAbsentRule(x_960) == ~(x_960["rumor_has_sig"])

(*
  @type: (({ rumor_has_sig: Bool, rumor_pubkey_equals_seal_pubkey: Bool, seal_id_and_sig_verified: Bool, seal_kind_13_empty_tags: Bool }) => Bool);
*)
sealVerifiedRule(x_972) ==
  x_972["seal_id_and_sig_verified"] /\ x_972["seal_kind_13_empty_tags"]

(*
  @type: (({ rumor_has_sig: Bool, rumor_pubkey_equals_seal_pubkey: Bool, seal_id_and_sig_verified: Bool, seal_kind_13_empty_tags: Bool }) => Bool);
*)
rumorPubkeyMatchesSealRule(x_980) == x_980["rumor_pubkey_equals_seal_pubkey"]

VARIABLE
  (*
    @type: { decrypt_candidates_events: Seq({ candidate_set_valid: Bool, input: { current_canonical_epoch_candidate: Bool, retained_rollback_horizon_candidate: Bool, staged_local_commit_candidate: Bool, staged_trial_applies_inbound_during_pending: Bool, transport_evidence_widens_set: Bool, trial_decryption_chooses_branch: Bool }, staged_trial_applied_while_pending: Bool, trial_decryption_chooses_canonical_branch: Bool, widened_by_transport_evidence: Bool }), decrypt_failure_events: Seq({ availability_category: Str, input: { candidate_set_changed: Bool, records_terminally_seen: Bool, resource_limit_or_attempt_budget_exhausted: Bool, retried_after_candidate_change: Bool, some_candidate_key_authenticates: Bool }, recorded_terminally_seen: Bool, remains_eligible_when_later_delivered: Bool, retry_obligation_satisfied: Bool, retry_required_after_candidate_change: Bool }), decrypt_refused_events: Seq({ blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drop_or_defer_permitted: Bool, budget_makes_invalid_input_valid: Bool, chooses_canonical_group_state: Bool, input: { blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drops_or_defers_input: Bool, budget_makes_invalid_input_valid: Bool, capacity_available: Bool, chooses_canonical_group_state: Bool, eose_reported: Bool, local_cursor_advanced: Bool, range_contains_resource_refused_event: Bool, refetch_overlap_after_capacity: Bool }, range_marked_synchronized: Bool, recovery_compliant: Bool }), dedup_events: Seq({ dedup_before_apply: Bool, input: { deduplicates_before_applying_state: Bool, uses_nostr_event_id_for_dedup: Bool, uses_recovered_mls_message_id: Bool }, nostr_event_id_is_dedup_id: Bool, recovered_message_id_is_dedup_id: Bool, redelivery_collapsed_to_duplicate: Bool }), event_auth_events: Seq({ fields_treated_as_authenticated: Bool, input: { field_role: Str, nip01_id_and_signature_verified: Bool }, used_as_trusted_keypackage_evidence: Bool, used_as_trusted_replay: Bool, used_as_trusted_routing: Bool, used_as_trusted_telemetry: Bool }), expiration_events: Seq({ input: { expiration_tag_matches_computed: Bool, expiration_tag_present: Bool, uses_tag_for_branch_selection: Bool, uses_tag_for_ordering: Bool, uses_tag_for_validity: Bool }, message_invalidated_by_expiration: Bool, used_for_branch_selection: Bool, used_for_ordering: Bool, used_for_validity: Bool }), group_msg_decrypt_events: Seq({ account_identity_inferred_from_signature: Bool, decrypt_permitted: Bool, input: { attempts_outer_decrypt: Bool, id_and_sig_verified_before_decrypt: Bool, infers_account_identity_from_signature: Bool, sender_identity_from_mls_after_decrypt: Bool }, sender_identity_from_mls: Bool, signature_proves_only_envelope_integrity: Bool }), group_msg_evidence_events: Seq({ chooses_group_state: Bool, input: { evidence_kind: Str, used_to_choose_group_state: Bool }, transport_evidence_only: Bool }), group_msg_kdf_events: Seq({ input: { same_label_context_pair: Bool, usage: Str }, label_context_pair_permitted: Bool, reused_for_other_usage: Bool }), group_msg_key_events: Seq({ ephemeral_is_sender_account: Bool, ephemeral_key_compliant: Bool, ephemeral_reused_across_events: Bool, input: { ephemeral_equals_sender_account: Bool, ephemeral_reused_across_events: Bool, signed_by_matching_ephemeral_key: Bool, uses_fresh_ephemeral_key: Bool }, signed_by_matching_ephemeral: Bool }), group_msg_nonce_events: Seq({ input: { length_12_bytes: Bool, sampled_independently: Bool, uniform_csprng: Bool }, nonce_compliant: Bool }), inbox_relay_events: Seq({ contextual_hint_allowed: Bool, hint_changes_event_validity: Bool, hint_is_authenticated_metadata: Bool, input: { hint_marks_event_invalid: Bool, hint_treated_as_authenticated_metadata: Bool, recipient_has_published_10050: Bool, sender_has_contextual_hint: Bool }, publish_target_mode: Str, publishes_to_10050_inbox: Bool }), kind444_relays_events: Seq({ input: { relays_tag_count: Int, treated_as_authoritative: Bool, unique_valid_relay_url_count: Int }, relays_tag_authoritative: Bool, relays_tag_valid: Bool, superseded_by_groupinfo_0x8004: Bool }), kind444_seal_events: Seq({ input: { rumor_has_sig: Bool, rumor_pubkey_equals_seal_pubkey: Bool, seal_id_and_sig_verified: Bool, seal_kind_13_empty_tags: Bool }, rumor_pubkey_matches_seal: Bool, rumor_sig_absent: Bool, seal_verified: Bool, welcome_processing_permitted: Bool }), order_evidence_events: Seq({ chooses_group_state: Bool, fetch_hint_only: Bool, input: { hint_kind: Str, used_to_choose_group_state: Bool } }), pairing_events: Seq({ input: { rumor_kind: Str, rumor_pubkey_is_own_account: Bool, seal_signer_is_own_account: Bool }, is_pairing_message: Bool, pairing_message_accepted: Bool, pairing_rumor_dropped: Bool, rumor_tags_ignored: Bool }), peel_shapes_events: Seq({ dropped_as_unsupported_kind: Bool, input: { carries_mls_bytes: Bool, client_links_devices: Bool, event_shape: Str, every_owning_shape_rule_satisfied: Bool }, pairing_wrap_kept: Bool, peel_input_permitted: Bool, shape_rules_enforced_before_peel: Bool }), peel_validation_events: Seq({ input: { requires_inner_decoded_field_before_parser_recovers: Bool, validates_complete_event_shape_before_peel: Bool }, peel_permitted: Bool, requires_inner_decode_before_parser: Bool, validates_shape_before_peeler: Bool }), relay_url_events: Seq({ input: { local_safety_policy_refuses: Bool, relay_url_valid: Bool, rewrites_signed_group_state: Bool }, publish_refused_locally: Bool, rewrote_signed_group_state: Bool, signed_group_state_preserved: Bool }), tag_trust_events: Seq({ e_tag_treated_as_proof: Bool, fetch_and_verify_performed: Bool, input: { e_tag_claims_keypackage_event: Bool, fetched_referenced_kind30443: Bool, verified_decoded_keypackageref: Bool }, keypackage_evidence_trusted: Bool }), welcome_addressed_events: Seq({ input: { addressed_to_own_account_identity: Bool }, welcome_accepted: Bool, welcome_rejected: Bool }), welcome_inline_events: Seq({ delivery_permitted: Bool, inline_covering_other_members_permitted: Bool, input: { keypackage_pointer_names_single_keypackage: Bool, serialized_mls_welcome_covers_other_members: Bool }, keypackage_pointer_valid: Bool }), welcome_nontarget_events: Seq({ addressed_to_this_device: Bool, input: { delivery_kind: Str, e_names_keypackage_published_by_this_device: Bool, i_matches_local_kind463_offer: Bool, opened_by_local_retained_wrap_sk: Bool }, joins_through_it: Bool, leaves_keypackages_untouched: Bool, prevents_own_delivery: Bool, treated_as_failed_join: Bool }), welcome_reinit_consume_events: Seq({ consumption_compliant: Bool, input: { consumes_private_kind460_sibling_keypackage: Bool, consumes_published_kind30443_keypackage: Bool, is_epoch1_reinit_welcome: Bool }, private_kind460_consumption_for_reinit: Bool, published_kind30443_consumption_for_reinit: Bool }), welcome_reinit_guard_events: Seq({ accepted: Bool, guard_violation_accepted: Bool, input: { is_epoch1_reinit_welcome: Bool, keypackageref_matches_local_kind463_offer: Bool, reinit_only_consumption_guard_satisfied: Bool }, offer_and_private_keys_intact_on_reject: Bool, rejected: Bool }), welcome_reinit_route_events: Seq({ input: { is_epoch1_reinit_offer_welcome: Bool, offer_carries_0x8014: Bool, travels_i_tagged_kind444: Bool, travels_kind442_delivery_kind_2: Bool, travels_kind461_sibling_welcome: Bool }, kind461_used_for_epoch1_reinit: Bool, routing_compliant: Bool }) };
  *)
  s

(*
  @type: (({ delivery_kind: Str, e_names_keypackage_published_by_this_device: Bool, i_matches_local_kind463_offer: Bool, opened_by_local_retained_wrap_sk: Bool }) => Bool);
*)
joinsThroughItRule(x_1051) == addressedToThisDeviceRule(x_1051)

(*
  @type: (({ delivery_kind: Str, e_names_keypackage_published_by_this_device: Bool, i_matches_local_kind463_offer: Bool, opened_by_local_retained_wrap_sk: Bool }) => Bool);
*)
leavesKeypackagesUntouchedRule(x_1059) == ~(addressedToThisDeviceRule(x_1059))

(*
  @type: (({ is_epoch1_reinit_welcome: Bool, keypackageref_matches_local_kind463_offer: Bool, reinit_only_consumption_guard_satisfied: Bool }) => Bool);
*)
guardAcceptedRule(x_1096) == ~(guardRefusalRule(x_1096))

(*
  @type: (({ is_epoch1_reinit_welcome: Bool, keypackageref_matches_local_kind463_offer: Bool, reinit_only_consumption_guard_satisfied: Bool }) => Bool);
*)
guardRejectedRule(x_1103) == guardRefusalRule(x_1103)

(*
  @type: (({ field_role: Str, nip01_id_and_signature_verified: Bool }) => Bool);
*)
usedAsTrustedRoutingRule(x_402) == trustedRoleRule(x_402, "routing")

(*
  @type: (({ field_role: Str, nip01_id_and_signature_verified: Bool }) => Bool);
*)
usedAsTrustedReplayRule(x_410) == trustedRoleRule(x_410, "replay")

(*
  @type: (({ field_role: Str, nip01_id_and_signature_verified: Bool }) => Bool);
*)
usedAsTrustedTelemetryRule(x_418) == trustedRoleRule(x_418, "telemetry")

(*
  @type: (({ field_role: Str, nip01_id_and_signature_verified: Bool }) => Bool);
*)
usedAsTrustedKeypackageRule(x_426) == trustedRoleRule(x_426, "keypackage")

(*
  @type: (({ candidate_set_changed: Bool, records_terminally_seen: Bool, resource_limit_or_attempt_budget_exhausted: Bool, retried_after_candidate_change: Bool, some_candidate_key_authenticates: Bool }) => Bool);
*)
retryRequiredAfterCandidateChangeRule(x_668) ==
  availabilityCategoryRule(x_668) = "transport_deferred"
    /\ x_668["candidate_set_changed"]

(*
  @type: (({ candidate_set_changed: Bool, records_terminally_seen: Bool, resource_limit_or_attempt_budget_exhausted: Bool, retried_after_candidate_change: Bool, some_candidate_key_authenticates: Bool }) => Bool);
*)
remainsEligibleLaterRule(x_689) == availabilityCategoryRule(x_689) /= "accepted"

(*
  @type: (() => Bool);
*)
init ==
  s
      = [event_auth_events |-> <<>>,
        tag_trust_events |-> <<>>,
        relay_url_events |-> <<>>,
        group_msg_key_events |-> <<>>,
        group_msg_kdf_events |-> <<>>,
        group_msg_nonce_events |-> <<>>,
        group_msg_decrypt_events |-> <<>>,
        group_msg_evidence_events |-> <<>>,
        decrypt_candidates_events |-> <<>>,
        decrypt_failure_events |-> <<>>,
        decrypt_refused_events |-> <<>>,
        expiration_events |-> <<>>,
        inbox_relay_events |-> <<>>,
        welcome_inline_events |-> <<>>,
        welcome_reinit_route_events |-> <<>>,
        welcome_reinit_consume_events |-> <<>>,
        kind444_relays_events |-> <<>>,
        kind444_seal_events |-> <<>>,
        welcome_addressed_events |-> <<>>,
        welcome_nontarget_events |-> <<>>,
        welcome_reinit_guard_events |-> <<>>,
        pairing_events |-> <<>>,
        peel_validation_events |-> <<>>,
        peel_shapes_events |-> <<>>,
        dedup_events |-> <<>>,
        order_evidence_events |-> <<>>]

(*
  @type: (({ e_tag_claims_keypackage_event: Bool, fetched_referenced_kind30443: Bool, verified_decoded_keypackageref: Bool }) => Bool);
*)
attemptTagTrust(x_2580) ==
  LET (*
    @type: (() => { e_tag_treated_as_proof: Bool, fetch_and_verify_performed: Bool, input: { e_tag_claims_keypackage_event: Bool, fetched_referenced_kind30443: Bool, verified_decoded_keypackageref: Bool }, keypackage_evidence_trusted: Bool });
  *)
  ev ==
    [input |-> x_2580,
      e_tag_treated_as_proof |-> eTagAsProofRule(x_2580),
      keypackage_evidence_trusted |-> keypackageEvidenceTrustedRule(x_2580),
      fetch_and_verify_performed |-> fetchAndVerifyPerformedRule(x_2580)]
  IN
  s' := [ s EXCEPT !["tag_trust_events"] = Append(s["tag_trust_events"], (ev)) ]

(*
  @type: (({ local_safety_policy_refuses: Bool, relay_url_valid: Bool, rewrites_signed_group_state: Bool }) => Bool);
*)
attemptRelayUrl(x_2611) ==
  LET (*
    @type: (() => { input: { local_safety_policy_refuses: Bool, relay_url_valid: Bool, rewrites_signed_group_state: Bool }, publish_refused_locally: Bool, rewrote_signed_group_state: Bool, signed_group_state_preserved: Bool });
  *)
  ev ==
    [input |-> x_2611,
      publish_refused_locally |-> publishRefusedLocallyRule(x_2611),
      rewrote_signed_group_state |-> rewroteSignedGroupStateRule(x_2611),
      signed_group_state_preserved |-> signedGroupStatePreservedRule(x_2611)]
  IN
  s' := [ s EXCEPT !["relay_url_events"] = Append(s["relay_url_events"], (ev)) ]

(*
  @type: (({ ephemeral_equals_sender_account: Bool, ephemeral_reused_across_events: Bool, signed_by_matching_ephemeral_key: Bool, uses_fresh_ephemeral_key: Bool }) => Bool);
*)
attemptGroupMsgKey(x_2645) ==
  LET (*
    @type: (() => { ephemeral_is_sender_account: Bool, ephemeral_key_compliant: Bool, ephemeral_reused_across_events: Bool, input: { ephemeral_equals_sender_account: Bool, ephemeral_reused_across_events: Bool, signed_by_matching_ephemeral_key: Bool, uses_fresh_ephemeral_key: Bool }, signed_by_matching_ephemeral: Bool });
  *)
  ev ==
    [input |-> x_2645,
      ephemeral_key_compliant |-> ephemeralKeyCompliantRule(x_2645),
      signed_by_matching_ephemeral |-> signedByMatchingRule(x_2645),
      ephemeral_is_sender_account |-> ephemeralIsSenderAccountRule(x_2645),
      ephemeral_reused_across_events |-> ephemeralReusedRule(x_2645)]
  IN
  s'
      := [
        s EXCEPT
          !["group_msg_key_events"] = Append(s["group_msg_key_events"], (ev))
      ]

(*
  @type: (({ same_label_context_pair: Bool, usage: Str }) => Bool);
*)
attemptGroupMsgKdf(x_2673) ==
  LET (*
    @type: (() => { input: { same_label_context_pair: Bool, usage: Str }, label_context_pair_permitted: Bool, reused_for_other_usage: Bool });
  *)
  ev ==
    [input |-> x_2673,
      label_context_pair_permitted |-> labelContextPairPermittedRule(x_2673),
      reused_for_other_usage |-> reusedForOtherUsageRule(x_2673)]
  IN
  s'
      := [
        s EXCEPT
          !["group_msg_kdf_events"] = Append(s["group_msg_kdf_events"], (ev))
      ]

(*
  @type: (({ length_12_bytes: Bool, sampled_independently: Bool, uniform_csprng: Bool }) => Bool);
*)
attemptGroupMsgNonce(x_2698) ==
  LET (*
    @type: (() => { input: { length_12_bytes: Bool, sampled_independently: Bool, uniform_csprng: Bool }, nonce_compliant: Bool });
  *)
  ev == [input |-> x_2698, nonce_compliant |-> nonceCompliantRule(x_2698)]
  IN
  s'
      := [
        s EXCEPT
          !["group_msg_nonce_events"] =
            Append(s["group_msg_nonce_events"], (ev))
      ]

(*
  @type: (({ attempts_outer_decrypt: Bool, id_and_sig_verified_before_decrypt: Bool, infers_account_identity_from_signature: Bool, sender_identity_from_mls_after_decrypt: Bool }) => Bool);
*)
attemptGroupMsgDecrypt(x_2732) ==
  LET (*
    @type: (() => { account_identity_inferred_from_signature: Bool, decrypt_permitted: Bool, input: { attempts_outer_decrypt: Bool, id_and_sig_verified_before_decrypt: Bool, infers_account_identity_from_signature: Bool, sender_identity_from_mls_after_decrypt: Bool }, sender_identity_from_mls: Bool, signature_proves_only_envelope_integrity: Bool });
  *)
  ev ==
    [input |-> x_2732,
      decrypt_permitted |-> decryptPermittedRule(x_2732),
      signature_proves_only_envelope_integrity |->
        signatureProvesOnlyEnvelopeIntegrityRule(x_2732),
      account_identity_inferred_from_signature |->
        accountIdentityInferredRule(x_2732),
      sender_identity_from_mls |-> senderIdentityFromMlsRule(x_2732)]
  IN
  s'
      := [
        s EXCEPT
          !["group_msg_decrypt_events"] =
            Append(s["group_msg_decrypt_events"], (ev))
      ]

(*
  @type: (({ evidence_kind: Str, used_to_choose_group_state: Bool }) => Bool);
*)
attemptGroupMsgEvidence(x_2760) ==
  LET (*
    @type: (() => { chooses_group_state: Bool, input: { evidence_kind: Str, used_to_choose_group_state: Bool }, transport_evidence_only: Bool });
  *)
  ev ==
    [input |-> x_2760,
      chooses_group_state |-> choosesGroupStateRule(x_2760),
      transport_evidence_only |-> transportEvidenceOnlyRule(x_2760)]
  IN
  s'
      := [
        s EXCEPT
          !["group_msg_evidence_events"] =
            Append(s["group_msg_evidence_events"], (ev))
      ]

(*
  @type: (({ current_canonical_epoch_candidate: Bool, retained_rollback_horizon_candidate: Bool, staged_local_commit_candidate: Bool, staged_trial_applies_inbound_during_pending: Bool, transport_evidence_widens_set: Bool, trial_decryption_chooses_branch: Bool }) => Bool);
*)
attemptDecryptCandidates(x_2794) ==
  LET (*
    @type: (() => { candidate_set_valid: Bool, input: { current_canonical_epoch_candidate: Bool, retained_rollback_horizon_candidate: Bool, staged_local_commit_candidate: Bool, staged_trial_applies_inbound_during_pending: Bool, transport_evidence_widens_set: Bool, trial_decryption_chooses_branch: Bool }, staged_trial_applied_while_pending: Bool, trial_decryption_chooses_canonical_branch: Bool, widened_by_transport_evidence: Bool });
  *)
  ev ==
    [input |-> x_2794,
      candidate_set_valid |-> candidateSetValidRule(x_2794),
      widened_by_transport_evidence |-> widenedByTransportEvidenceRule(x_2794),
      trial_decryption_chooses_canonical_branch |->
        trialDecryptionChoosesBranchRule(x_2794),
      staged_trial_applied_while_pending |->
        stagedTrialAppliedWhilePendingRule(x_2794)]
  IN
  s'
      := [
        s EXCEPT
          !["decrypt_candidates_events"] =
            Append(s["decrypt_candidates_events"], (ev))
      ]

(*
  @type: (({ blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drops_or_defers_input: Bool, budget_makes_invalid_input_valid: Bool, capacity_available: Bool, chooses_canonical_group_state: Bool, eose_reported: Bool, local_cursor_advanced: Bool, range_contains_resource_refused_event: Bool, refetch_overlap_after_capacity: Bool }) => Bool);
*)
attemptDecryptRefused(x_2874) ==
  LET (*
    @type: (() => { blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drop_or_defer_permitted: Bool, budget_makes_invalid_input_valid: Bool, chooses_canonical_group_state: Bool, input: { blocks_unrelated_valid_input: Bool, budget_changes_candidate_key_set: Bool, budget_drops_or_defers_input: Bool, budget_makes_invalid_input_valid: Bool, capacity_available: Bool, chooses_canonical_group_state: Bool, eose_reported: Bool, local_cursor_advanced: Bool, range_contains_resource_refused_event: Bool, refetch_overlap_after_capacity: Bool }, range_marked_synchronized: Bool, recovery_compliant: Bool });
  *)
  ev ==
    [input |-> x_2874,
      range_marked_synchronized |-> rangeMarkedSynchronizedRule(x_2874),
      recovery_compliant |-> recoveryCompliantRule(x_2874),
      blocks_unrelated_valid_input |-> blocksUnrelatedRule(x_2874),
      chooses_canonical_group_state |-> choosesCanonicalStateRule(x_2874),
      budget_drop_or_defer_permitted |-> budgetDropPermittedRule(x_2874),
      budget_makes_invalid_input_valid |-> budgetMakesInvalidValidRule(x_2874),
      budget_changes_candidate_key_set |-> budgetChangesCandidateSetRule(x_2874)]
  IN
  s'
      := [
        s EXCEPT
          !["decrypt_refused_events"] =
            Append(s["decrypt_refused_events"], (ev))
      ]

(*
  @type: (({ expiration_tag_matches_computed: Bool, expiration_tag_present: Bool, uses_tag_for_branch_selection: Bool, uses_tag_for_ordering: Bool, uses_tag_for_validity: Bool }) => Bool);
*)
attemptExpiration(x_2908) ==
  LET (*
    @type: (() => { input: { expiration_tag_matches_computed: Bool, expiration_tag_present: Bool, uses_tag_for_branch_selection: Bool, uses_tag_for_ordering: Bool, uses_tag_for_validity: Bool }, message_invalidated_by_expiration: Bool, used_for_branch_selection: Bool, used_for_ordering: Bool, used_for_validity: Bool });
  *)
  ev ==
    [input |-> x_2908,
      message_invalidated_by_expiration |-> messageInvalidatedRule(x_2908),
      used_for_validity |-> usedForValidityRule(x_2908),
      used_for_ordering |-> usedForOrderingRule(x_2908),
      used_for_branch_selection |-> usedForBranchSelectionRule(x_2908)]
  IN
  s'
      := [
        s EXCEPT
          !["expiration_events"] = Append(s["expiration_events"], (ev))
      ]

(*
  @type: (({ hint_marks_event_invalid: Bool, hint_treated_as_authenticated_metadata: Bool, recipient_has_published_10050: Bool, sender_has_contextual_hint: Bool }) => Bool);
*)
attemptInboxRelay(x_2945) ==
  LET (*
    @type: (() => { contextual_hint_allowed: Bool, hint_changes_event_validity: Bool, hint_is_authenticated_metadata: Bool, input: { hint_marks_event_invalid: Bool, hint_treated_as_authenticated_metadata: Bool, recipient_has_published_10050: Bool, sender_has_contextual_hint: Bool }, publish_target_mode: Str, publishes_to_10050_inbox: Bool });
  *)
  ev ==
    [input |-> x_2945,
      publish_target_mode |-> publishTargetModeRule(x_2945),
      publishes_to_10050_inbox |-> publishesTo10050InboxRule(x_2945),
      contextual_hint_allowed |-> contextualHintAllowedRule(x_2945),
      hint_is_authenticated_metadata |-> hintIsAuthenticatedMetadataRule(x_2945),
      hint_changes_event_validity |-> hintChangesEventValidityRule(x_2945)]
  IN
  s'
      := [
        s EXCEPT
          !["inbox_relay_events"] = Append(s["inbox_relay_events"], (ev))
      ]

(*
  @type: (({ keypackage_pointer_names_single_keypackage: Bool, serialized_mls_welcome_covers_other_members: Bool }) => Bool);
*)
attemptWelcomeInline(x_2976) ==
  LET (*
    @type: (() => { delivery_permitted: Bool, inline_covering_other_members_permitted: Bool, input: { keypackage_pointer_names_single_keypackage: Bool, serialized_mls_welcome_covers_other_members: Bool }, keypackage_pointer_valid: Bool });
  *)
  ev ==
    [input |-> x_2976,
      inline_covering_other_members_permitted |->
        inlineCoveringOtherMembersPermittedRule(x_2976),
      keypackage_pointer_valid |-> keypackagePointerValidRule(x_2976),
      delivery_permitted |-> inlineDeliveryPermittedRule(x_2976)]
  IN
  s'
      := [
        s EXCEPT
          !["welcome_inline_events"] = Append(s["welcome_inline_events"], (ev))
      ]

(*
  @type: (({ is_epoch1_reinit_offer_welcome: Bool, offer_carries_0x8014: Bool, travels_i_tagged_kind444: Bool, travels_kind442_delivery_kind_2: Bool, travels_kind461_sibling_welcome: Bool }) => Bool);
*)
attemptWelcomeReinitRoute(x_3004) ==
  LET (*
    @type: (() => { input: { is_epoch1_reinit_offer_welcome: Bool, offer_carries_0x8014: Bool, travels_i_tagged_kind444: Bool, travels_kind442_delivery_kind_2: Bool, travels_kind461_sibling_welcome: Bool }, kind461_used_for_epoch1_reinit: Bool, routing_compliant: Bool });
  *)
  ev ==
    [input |-> x_3004,
      kind461_used_for_epoch1_reinit |-> kind461UsedForEpoch1ReinitRule(x_3004),
      routing_compliant |-> reinitRoutingCompliantRule(x_3004)]
  IN
  s'
      := [
        s EXCEPT
          !["welcome_reinit_route_events"] =
            Append(s["welcome_reinit_route_events"], (ev))
      ]

(*
  @type: (({ consumes_private_kind460_sibling_keypackage: Bool, consumes_published_kind30443_keypackage: Bool, is_epoch1_reinit_welcome: Bool }) => Bool);
*)
attemptWelcomeReinitConsume(x_3035) ==
  LET (*
    @type: (() => { consumption_compliant: Bool, input: { consumes_private_kind460_sibling_keypackage: Bool, consumes_published_kind30443_keypackage: Bool, is_epoch1_reinit_welcome: Bool }, private_kind460_consumption_for_reinit: Bool, published_kind30443_consumption_for_reinit: Bool });
  *)
  ev ==
    [input |-> x_3035,
      private_kind460_consumption_for_reinit |->
        privateKind460ConsumptionForReinitRule(x_3035),
      published_kind30443_consumption_for_reinit |->
        publishedKind30443ConsumptionForReinitRule(x_3035),
      consumption_compliant |-> consumptionCompliantRule(x_3035)]
  IN
  s'
      := [
        s EXCEPT
          !["welcome_reinit_consume_events"] =
            Append(s["welcome_reinit_consume_events"], (ev))
      ]

(*
  @type: (({ relays_tag_count: Int, treated_as_authoritative: Bool, unique_valid_relay_url_count: Int }) => Bool);
*)
attemptKind444Relays(x_3066) ==
  LET (*
    @type: (() => { input: { relays_tag_count: Int, treated_as_authoritative: Bool, unique_valid_relay_url_count: Int }, relays_tag_authoritative: Bool, relays_tag_valid: Bool, superseded_by_groupinfo_0x8004: Bool });
  *)
  ev ==
    [input |-> x_3066,
      relays_tag_valid |-> relaysTagValidRule(x_3066),
      relays_tag_authoritative |-> relaysTagAuthoritativeRule(x_3066),
      superseded_by_groupinfo_0x8004 |-> supersededByGroupinfoRule(x_3066)]
  IN
  s'
      := [
        s EXCEPT
          !["kind444_relays_events"] = Append(s["kind444_relays_events"], (ev))
      ]

(*
  @type: (({ rumor_has_sig: Bool, rumor_pubkey_equals_seal_pubkey: Bool, seal_id_and_sig_verified: Bool, seal_kind_13_empty_tags: Bool }) => Bool);
*)
attemptKind444Seal(x_3100) ==
  LET (*
    @type: (() => { input: { rumor_has_sig: Bool, rumor_pubkey_equals_seal_pubkey: Bool, seal_id_and_sig_verified: Bool, seal_kind_13_empty_tags: Bool }, rumor_pubkey_matches_seal: Bool, rumor_sig_absent: Bool, seal_verified: Bool, welcome_processing_permitted: Bool });
  *)
  ev ==
    [input |-> x_3100,
      rumor_sig_absent |-> rumorSigAbsentRule(x_3100),
      seal_verified |-> sealVerifiedRule(x_3100),
      rumor_pubkey_matches_seal |-> rumorPubkeyMatchesSealRule(x_3100),
      welcome_processing_permitted |-> welcomeProcessingPermittedRule(x_3100)]
  IN
  s'
      := [
        s EXCEPT
          !["kind444_seal_events"] = Append(s["kind444_seal_events"], (ev))
      ]

(*
  @type: (({ addressed_to_own_account_identity: Bool }) => Bool);
*)
attemptWelcomeAddressed(x_3128) ==
  LET (*
    @type: (() => { input: { addressed_to_own_account_identity: Bool }, welcome_accepted: Bool, welcome_rejected: Bool });
  *)
  ev ==
    [input |-> x_3128,
      welcome_rejected |-> welcomeRejectedRule(x_3128),
      welcome_accepted |-> welcomeAcceptedRule(x_3128)]
  IN
  s'
      := [
        s EXCEPT
          !["welcome_addressed_events"] =
            Append(s["welcome_addressed_events"], (ev))
      ]

(*
  @type: (({ rumor_kind: Str, rumor_pubkey_is_own_account: Bool, seal_signer_is_own_account: Bool }) => Bool);
*)
attemptPairing(x_3233) ==
  LET (*
    @type: (() => { input: { rumor_kind: Str, rumor_pubkey_is_own_account: Bool, seal_signer_is_own_account: Bool }, is_pairing_message: Bool, pairing_message_accepted: Bool, pairing_rumor_dropped: Bool, rumor_tags_ignored: Bool });
  *)
  ev ==
    [input |-> x_3233,
      is_pairing_message |-> isPairingMessageRule(x_3233),
      pairing_rumor_dropped |-> pairingRumorDroppedRule(x_3233),
      pairing_message_accepted |-> pairingMessageAcceptedRule(x_3233),
      rumor_tags_ignored |-> rumorTagsIgnoredRule(x_3233)]
  IN
  s' := [ s EXCEPT !["pairing_events"] = Append(s["pairing_events"], (ev)) ]

(*
  @type: (({ requires_inner_decoded_field_before_parser_recovers: Bool, validates_complete_event_shape_before_peel: Bool }) => Bool);
*)
attemptPeelValidation(x_3264) ==
  LET (*
    @type: (() => { input: { requires_inner_decoded_field_before_parser_recovers: Bool, validates_complete_event_shape_before_peel: Bool }, peel_permitted: Bool, requires_inner_decode_before_parser: Bool, validates_shape_before_peeler: Bool });
  *)
  ev ==
    [input |-> x_3264,
      peel_permitted |-> peelPermittedRule(x_3264),
      validates_shape_before_peeler |-> validatesShapeBeforePeelerRule(x_3264),
      requires_inner_decode_before_parser |->
        requiresInnerDecodeBeforeParserRule(x_3264)]
  IN
  s'
      := [
        s EXCEPT
          !["peel_validation_events"] =
            Append(s["peel_validation_events"], (ev))
      ]

(*
  @type: (({ carries_mls_bytes: Bool, client_links_devices: Bool, event_shape: Str, every_owning_shape_rule_satisfied: Bool }) => Bool);
*)
attemptPeelShapes(x_3298) ==
  LET (*
    @type: (() => { dropped_as_unsupported_kind: Bool, input: { carries_mls_bytes: Bool, client_links_devices: Bool, event_shape: Str, every_owning_shape_rule_satisfied: Bool }, pairing_wrap_kept: Bool, peel_input_permitted: Bool, shape_rules_enforced_before_peel: Bool });
  *)
  ev ==
    [input |-> x_3298,
      shape_rules_enforced_before_peel |-> shapeRulesEnforcedRule(x_3298),
      peel_input_permitted |-> peelInputPermittedRule(x_3298),
      pairing_wrap_kept |-> pairingWrapKeptRule(x_3298),
      dropped_as_unsupported_kind |-> droppedAsUnsupportedKindRule(x_3298)]
  IN
  s'
      := [
        s EXCEPT
          !["peel_shapes_events"] = Append(s["peel_shapes_events"], (ev))
      ]

(*
  @type: (({ deduplicates_before_applying_state: Bool, uses_nostr_event_id_for_dedup: Bool, uses_recovered_mls_message_id: Bool }) => Bool);
*)
attemptDedup(x_3332) ==
  LET (*
    @type: (() => { dedup_before_apply: Bool, input: { deduplicates_before_applying_state: Bool, uses_nostr_event_id_for_dedup: Bool, uses_recovered_mls_message_id: Bool }, nostr_event_id_is_dedup_id: Bool, recovered_message_id_is_dedup_id: Bool, redelivery_collapsed_to_duplicate: Bool });
  *)
  ev ==
    [input |-> x_3332,
      nostr_event_id_is_dedup_id |-> nostrEventIdIsDedupIdRule(x_3332),
      recovered_message_id_is_dedup_id |->
        recoveredMessageIdIsDedupIdRule(x_3332),
      dedup_before_apply |-> dedupBeforeApplyRule(x_3332),
      redelivery_collapsed_to_duplicate |-> redeliveryCollapsedRule(x_3332)]
  IN
  s' := [ s EXCEPT !["dedup_events"] = Append(s["dedup_events"], (ev)) ]

(*
  @type: (({ hint_kind: Str, used_to_choose_group_state: Bool }) => Bool);
*)
attemptOrderEvidence(x_3360) ==
  LET (*
    @type: (() => { chooses_group_state: Bool, fetch_hint_only: Bool, input: { hint_kind: Str, used_to_choose_group_state: Bool } });
  *)
  ev ==
    [input |-> x_3360,
      chooses_group_state |-> orderChoosesGroupStateRule(x_3360),
      fetch_hint_only |-> fetchHintOnlyRule(x_3360)]
  IN
  s'
      := [
        s EXCEPT
          !["order_evidence_events"] = Append(s["order_evidence_events"], (ev))
      ]

(*
  @type: (({ is_epoch1_reinit_welcome: Bool, keypackageref_matches_local_kind463_offer: Bool, reinit_only_consumption_guard_satisfied: Bool }) => Bool);
*)
guardOfferIntactRule(x_1110) == guardRejectedRule(x_1110)

(*
  @type: (({ candidate_set_changed: Bool, records_terminally_seen: Bool, resource_limit_or_attempt_budget_exhausted: Bool, retried_after_candidate_change: Bool, some_candidate_key_authenticates: Bool }) => Bool);
*)
retryObligationSatisfiedRule(x_680) ==
  ~(retryRequiredAfterCandidateChangeRule(x_680))
    \/ x_680["retried_after_candidate_change"]

(*
  @type: (({ field_role: Str, nip01_id_and_signature_verified: Bool }) => Bool);
*)
attemptEventAuth(x_2549) ==
  LET (*
    @type: (() => { fields_treated_as_authenticated: Bool, input: { field_role: Str, nip01_id_and_signature_verified: Bool }, used_as_trusted_keypackage_evidence: Bool, used_as_trusted_replay: Bool, used_as_trusted_routing: Bool, used_as_trusted_telemetry: Bool });
  *)
  ev ==
    [input |-> x_2549,
      fields_treated_as_authenticated |->
        fieldsTreatedAsAuthenticatedRule(x_2549),
      used_as_trusted_routing |-> usedAsTrustedRoutingRule(x_2549),
      used_as_trusted_replay |-> usedAsTrustedReplayRule(x_2549),
      used_as_trusted_telemetry |-> usedAsTrustedTelemetryRule(x_2549),
      used_as_trusted_keypackage_evidence |->
        usedAsTrustedKeypackageRule(x_2549)]
  IN
  s'
      := [
        s EXCEPT
          !["event_auth_events"] = Append(s["event_auth_events"], (ev))
      ]

(*
  @type: (({ delivery_kind: Str, e_names_keypackage_published_by_this_device: Bool, i_matches_local_kind463_offer: Bool, opened_by_local_retained_wrap_sk: Bool }) => Bool);
*)
attemptWelcomeNontarget(x_3165) ==
  LET (*
    @type: (() => { addressed_to_this_device: Bool, input: { delivery_kind: Str, e_names_keypackage_published_by_this_device: Bool, i_matches_local_kind463_offer: Bool, opened_by_local_retained_wrap_sk: Bool }, joins_through_it: Bool, leaves_keypackages_untouched: Bool, prevents_own_delivery: Bool, treated_as_failed_join: Bool });
  *)
  ev ==
    [input |-> x_3165,
      addressed_to_this_device |-> addressedToThisDeviceRule(x_3165),
      joins_through_it |-> joinsThroughItRule(x_3165),
      leaves_keypackages_untouched |-> leavesKeypackagesUntouchedRule(x_3165),
      treated_as_failed_join |-> treatedAsFailedJoinRule(x_3165),
      prevents_own_delivery |-> preventsOwnDeliveryRule(x_3165)]
  IN
  s'
      := [
        s EXCEPT
          !["welcome_nontarget_events"] =
            Append(s["welcome_nontarget_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomTagTrust ==
  \E i \in 0 .. Len((TagTrustChoices)) - 1:
    attemptTagTrust((TagTrustChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRelayUrl ==
  \E i \in 0 .. Len((RelayUrlChoices)) - 1:
    attemptRelayUrl((RelayUrlChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomGroupMsgKey ==
  \E i \in 0 .. Len((GroupMsgKeyChoices)) - 1:
    attemptGroupMsgKey((GroupMsgKeyChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomGroupMsgKdf ==
  \E i \in 0 .. Len((GroupMsgKdfChoices)) - 1:
    attemptGroupMsgKdf((GroupMsgKdfChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomGroupMsgNonce ==
  \E i \in 0 .. Len((GroupMsgNonceChoices)) - 1:
    attemptGroupMsgNonce((GroupMsgNonceChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomGroupMsgDecrypt ==
  \E i \in 0 .. Len((GroupMsgDecryptChoices)) - 1:
    attemptGroupMsgDecrypt((GroupMsgDecryptChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomGroupMsgEvidence ==
  \E i \in 0 .. Len((GroupMsgEvidenceChoices)) - 1:
    attemptGroupMsgEvidence((GroupMsgEvidenceChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomDecryptCandidates ==
  \E i \in 0 .. Len((DecryptCandidatesChoices)) - 1:
    attemptDecryptCandidates((DecryptCandidatesChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomDecryptRefused ==
  \E i \in 0 .. Len((DecryptRefusedChoices)) - 1:
    attemptDecryptRefused((DecryptRefusedChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomExpiration ==
  \E i \in 0 .. Len((ExpirationChoices)) - 1:
    attemptExpiration((ExpirationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomInboxRelay ==
  \E i \in 0 .. Len((InboxRelayChoices)) - 1:
    attemptInboxRelay((InboxRelayChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomWelcomeInline ==
  \E i \in 0 .. Len((WelcomeInlineChoices)) - 1:
    attemptWelcomeInline((WelcomeInlineChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomWelcomeReinitRoute ==
  \E i \in 0 .. Len((WelcomeReinitRouteChoices)) - 1:
    attemptWelcomeReinitRoute((WelcomeReinitRouteChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomWelcomeReinitConsume ==
  \E i \in 0 .. Len((WelcomeReinitConsumeChoices)) - 1:
    attemptWelcomeReinitConsume((WelcomeReinitConsumeChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomKind444Relays ==
  \E i \in 0 .. Len((Kind444RelaysChoices)) - 1:
    attemptKind444Relays((Kind444RelaysChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomKind444Seal ==
  \E i \in 0 .. Len((Kind444SealChoices)) - 1:
    attemptKind444Seal((Kind444SealChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomWelcomeAddressed ==
  \E i \in 0 .. Len((WelcomeAddressedChoices)) - 1:
    attemptWelcomeAddressed((WelcomeAddressedChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomPairing ==
  \E i \in 0 .. Len((PairingChoices)) - 1:
    attemptPairing((PairingChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomPeelValidation ==
  \E i \in 0 .. Len((PeelValidationChoices)) - 1:
    attemptPeelValidation((PeelValidationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomPeelShapes ==
  \E i \in 0 .. Len((PeelShapesChoices)) - 1:
    attemptPeelShapes((PeelShapesChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomDedup ==
  \E i \in 0 .. Len((DedupChoices)) - 1: attemptDedup((DedupChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomOrderEvidence ==
  \E i \in 0 .. Len((OrderEvidenceChoices)) - 1:
    attemptOrderEvidence((OrderEvidenceChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ candidate_set_changed: Bool, records_terminally_seen: Bool, resource_limit_or_attempt_budget_exhausted: Bool, retried_after_candidate_change: Bool, some_candidate_key_authenticates: Bool }) => Bool);
*)
attemptDecryptFailure(x_2831) ==
  LET (*
    @type: (() => { availability_category: Str, input: { candidate_set_changed: Bool, records_terminally_seen: Bool, resource_limit_or_attempt_budget_exhausted: Bool, retried_after_candidate_change: Bool, some_candidate_key_authenticates: Bool }, recorded_terminally_seen: Bool, remains_eligible_when_later_delivered: Bool, retry_obligation_satisfied: Bool, retry_required_after_candidate_change: Bool });
  *)
  ev ==
    [input |-> x_2831,
      availability_category |-> availabilityCategoryRule(x_2831),
      recorded_terminally_seen |-> recordedTerminallySeenRule(x_2831),
      retry_required_after_candidate_change |->
        retryRequiredAfterCandidateChangeRule(x_2831),
      retry_obligation_satisfied |-> retryObligationSatisfiedRule(x_2831),
      remains_eligible_when_later_delivered |-> remainsEligibleLaterRule(x_2831)]
  IN
  s'
      := [
        s EXCEPT
          !["decrypt_failure_events"] =
            Append(s["decrypt_failure_events"], (ev))
      ]

(*
  @type: (({ is_epoch1_reinit_welcome: Bool, keypackageref_matches_local_kind463_offer: Bool, reinit_only_consumption_guard_satisfied: Bool }) => Bool);
*)
attemptWelcomeReinitGuard(x_3199) ==
  LET (*
    @type: (() => { accepted: Bool, guard_violation_accepted: Bool, input: { is_epoch1_reinit_welcome: Bool, keypackageref_matches_local_kind463_offer: Bool, reinit_only_consumption_guard_satisfied: Bool }, offer_and_private_keys_intact_on_reject: Bool, rejected: Bool });
  *)
  ev ==
    [input |-> x_3199,
      accepted |-> guardAcceptedRule(x_3199),
      rejected |-> guardRejectedRule(x_3199),
      offer_and_private_keys_intact_on_reject |-> guardOfferIntactRule(x_3199),
      guard_violation_accepted |-> guardViolationAcceptedRule(x_3199)]
  IN
  s'
      := [
        s EXCEPT
          !["welcome_reinit_guard_events"] =
            Append(s["welcome_reinit_guard_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomEventAuth ==
  \E i \in 0 .. Len((EventAuthChoices)) - 1:
    attemptEventAuth((EventAuthChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomWelcomeNontarget ==
  \E i \in 0 .. Len((WelcomeNontargetChoices)) - 1:
    attemptWelcomeNontarget((WelcomeNontargetChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomDecryptFailure ==
  \E i \in 0 .. Len((DecryptFailureChoices)) - 1:
    attemptDecryptFailure((DecryptFailureChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomWelcomeReinitGuard ==
  \E i \in 0 .. Len((WelcomeReinitGuardChoices)) - 1:
    attemptWelcomeReinitGuard((WelcomeReinitGuardChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomEventAuth
    \/ randomTagTrust
    \/ randomRelayUrl
    \/ randomGroupMsgKey
    \/ randomGroupMsgKdf
    \/ randomGroupMsgNonce
    \/ randomGroupMsgDecrypt
    \/ randomGroupMsgEvidence
    \/ randomDecryptCandidates
    \/ randomDecryptFailure
    \/ randomDecryptRefused
    \/ randomExpiration
    \/ randomInboxRelay
    \/ randomWelcomeInline
    \/ randomWelcomeReinitRoute
    \/ randomWelcomeReinitConsume
    \/ randomKind444Relays
    \/ randomKind444Seal
    \/ randomWelcomeAddressed
    \/ randomWelcomeNontarget
    \/ randomWelcomeReinitGuard
    \/ randomPairing
    \/ randomPeelValidation
    \/ randomPeelShapes
    \/ randomDedup
    \/ randomOrderEvidence

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
