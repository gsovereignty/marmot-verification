---------------------------- MODULE component_rules ----------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (({ component_id: Str, contents_mismatch_advert: Bool, is_new_optional_component: Bool, local_refusal_choice: Bool, opaque_entry_absent: Bool, opaque_entry_present: Bool, opaque_rule_preserved_choice: Bool, other_validation_failure: Bool, parsed_or_normalized_choice: Bool, placement_mismatch: Bool, rewrite_attempt: Bool, transition_otherwise_valid: Bool, unrequired: Bool }) => Bool);
*)
opaqueObjectValidRule(x_1007) == ~(x_1007["other_validation_failure"])

(*
  @type: (({ component_id: Str, contents_mismatch_advert: Bool, is_new_optional_component: Bool, local_refusal_choice: Bool, opaque_entry_absent: Bool, opaque_entry_present: Bool, opaque_rule_preserved_choice: Bool, other_validation_failure: Bool, parsed_or_normalized_choice: Bool, placement_mismatch: Bool, rewrite_attempt: Bool, transition_otherwise_valid: Bool, unrequired: Bool }) => Bool);
*)
opaqueBytesPreservedRule(x_1013) == TRUE

(*
  @type: (({ component_id: Str, contents_mismatch_advert: Bool, is_new_optional_component: Bool, local_refusal_choice: Bool, opaque_entry_absent: Bool, opaque_entry_present: Bool, opaque_rule_preserved_choice: Bool, other_validation_failure: Bool, parsed_or_normalized_choice: Bool, placement_mismatch: Bool, rewrite_attempt: Bool, transition_otherwise_valid: Bool, unrequired: Bool }) => Bool);
*)
opaqueTransitionVetoedRule(x_1019) == FALSE

(*
  @type: (({ optional_data_valid_under_owning_rules: Bool, use_requested: Bool, used_for_invitation_selection: Bool, used_for_key_transfer: Bool, used_for_pinning: Bool, validated_before_use_choice: Bool }) => Bool);
*)
optionalValidatedBeforeUseRule(x_1025) == TRUE

(*
  @type: (({ optional_data_valid_under_owning_rules: Bool, use_requested: Bool, used_for_invitation_selection: Bool, used_for_key_transfer: Bool, used_for_pinning: Bool, validated_before_use_choice: Bool }) => Bool);
*)
optionalVerifiedValueAvailableRule(x_1033) ==
  x_1033["optional_data_valid_under_owning_rules"]

(*
  @type: (({ app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }) => Bool);
*)
opaqueUpdateBaseSuccessRule(x_1084) ==
  IF x_1084["operation"] = "update"
  THEN TRUE
  ELSE IF x_1084["operation"] = "remove"
  THEN x_1084["entry_present"]
  ELSE IF x_1084["operation"] = "group_context_extensions"
  THEN ~(x_1084["app_data_update_required"]
    /\ x_1084["dictionary_change_attempt"])
  ELSE FALSE

(*
  @type: (({ app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }) => Bool);
*)
opaqueUpdateAuthorizedRule(x_1102) ==
  (x_1102["proposal_sender_active_admin"] /\ x_1102["committer_active_admin"])
    /\ x_1102["operations_same_id"] <= 1

(*
  @type: (({ app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }) => Bool);
*)
opaqueUpdateRemoveFailedRule(x_1127) ==
  x_1127["operation"] = "remove" /\ ~(x_1127["entry_present"])

(*
  @type: (({ app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }) => Bool);
*)
opaqueUpdateDictionaryChangedRule(x_1147) ==
  IF x_1147["operation"] = "group_context_extensions"
  THEN x_1147["dictionary_change_attempt"]
    /\ ~(x_1147["app_data_update_required"])
  ELSE FALSE

(*
  @type: (({ app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }) => Bool);
*)
opaqueUpdateEntryDeletedRule(x_1161) ==
  x_1161["operation"] = "remove" /\ x_1161["entry_present"]

(*
  @type: (({ app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }) => Int);
*)
opaqueUpdateEntryValueAfterRule(x_1178) ==
  IF x_1178["operation"] = "update"
  THEN x_1178["supplied_value"]
  ELSE x_1178["existing_value"]

(*
  @type: (({ app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }) => Bool);
*)
opaqueUpdateEphemeralAcceptedRule(x_1184) == FALSE

(*
  @type: (({ app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }) => Bool);
*)
opaqueUpdateEphemeralSentRule(x_1190) == FALSE

(*
  @type: (({ activation_attempt: Bool, every_leaf_advertises: Bool, proposal_removal_first: Bool, removal_included_in_commit: Bool, stray_groupcontext_entry: Bool, stray_unchanged_leaf_entry: Bool, subsequent_update_attempt: Bool }) => Bool);
*)
confActivationAcceptedRule(x_1216) ==
  ((x_1216["activation_attempt"] /\ x_1216["every_leaf_advertises"])
      /\ ~(x_1216["stray_unchanged_leaf_entry"]))
    /\ (~(x_1216["stray_groupcontext_entry"])
      \/ x_1216["removal_included_in_commit"])

(*
  @type: (({ activation_attempt: Bool, every_leaf_advertises: Bool, proposal_removal_first: Bool, removal_included_in_commit: Bool, stray_groupcontext_entry: Bool, stray_unchanged_leaf_entry: Bool, subsequent_update_attempt: Bool }) => Bool);
*)
confActivationSubsequentUpdateAcceptedRule(x_1222) == FALSE

(*
  @type: (({ advertises_0x8014: Bool, candidate_otherwise_valid: Bool, stray_groupinfo_entry: Bool, supporting_inviter: Bool, welcome_otherwise_valid: Bool, wrap_key_one_byte_00: Bool }) => Bool);
*)
confWrapKeyCandidateAcceptedRule(x_1243) ==
  x_1243["candidate_otherwise_valid"]
    /\ ~((x_1243["supporting_inviter"] /\ x_1243["advertises_0x8014"])
      /\ x_1243["wrap_key_one_byte_00"])

(*
  @type: (({ advertises_0x8014: Bool, candidate_otherwise_valid: Bool, stray_groupinfo_entry: Bool, supporting_inviter: Bool, welcome_otherwise_valid: Bool, wrap_key_one_byte_00: Bool }) => Bool);
*)
confWrapKeyAddAcceptedRule(x_1251) == x_1251["candidate_otherwise_valid"]

(*
  @type: (({ advertises_0x8014: Bool, candidate_otherwise_valid: Bool, stray_groupinfo_entry: Bool, supporting_inviter: Bool, welcome_otherwise_valid: Bool, wrap_key_one_byte_00: Bool }) => Bool);
*)
confWrapKeyWelcomeAcceptedRule(x_1259) == x_1259["welcome_otherwise_valid"]

(*
  @type: (({ advertises_0x8014: Bool, candidate_otherwise_valid: Bool, stray_groupinfo_entry: Bool, supporting_inviter: Bool, welcome_otherwise_valid: Bool, wrap_key_one_byte_00: Bool }) => Bool);
*)
confWrapKeyBytesUsedAsKeyRule(x_1265) == FALSE

(*
  @type: (({ group_kind: Str, includes_retired_agent_text_stream: Bool, requires_admin_policy: Bool, requires_identity_proof_v2: Bool, requires_identity_proof_v3: Bool, requires_nostr_routing: Bool }) => Bool);
*)
requiredSetCompliantRule(x_1302) ==
  ((x_1302["requires_admin_policy"]
        /\ (x_1302["requires_identity_proof_v2"]
          \/ x_1302["requires_identity_proof_v3"]))
      /\ (x_1302["group_kind"] /= "nostr_routed"
        \/ x_1302["requires_nostr_routing"]))
    /\ ~(x_1302["group_kind"] = "new_group"
      /\ x_1302["includes_retired_agent_text_stream"])

(*
  @type: (({ group_kind: Str, includes_retired_agent_text_stream: Bool, requires_admin_policy: Bool, requires_identity_proof_v2: Bool, requires_identity_proof_v3: Bool, requires_nostr_routing: Bool }) => Bool);
*)
requiredSetIncludesRetiredInNewRule(x_1316) ==
  x_1316["group_kind"] = "new_group"
    /\ x_1316["includes_retired_agent_text_stream"]

(*
  @type: (({ admin_without_member_leaf: Bool, admins_count: Int, omits_component_required: Bool, re_serializes_bytes: Bool, removes_dictionary_entry: Bool, removes_last_leaf_without_policy_update: Bool }) => Bool);
*)
adminStateValidRule(x_1331) ==
  x_1331["admins_count"] > 0 /\ ~(x_1331["admin_without_member_leaf"])

(*
  @type: (({ admin_without_member_leaf: Bool, admins_count: Int, omits_component_required: Bool, re_serializes_bytes: Bool, removes_dictionary_entry: Bool, removes_last_leaf_without_policy_update: Bool }) => Bool);
*)
adminCommitValidRule(x_1358) ==
  x_1358["admins_count"] > 0
    /\ ~(((x_1358["admin_without_member_leaf"]
          \/ x_1358["omits_component_required"])
        \/ x_1358["removes_dictionary_entry"])
      \/ x_1358["removes_last_leaf_without_policy_update"])

(*
  @type: (({ admin_still_listed_at_commit: Bool, earlier_policy_update_removed_admin: Bool, self_remove_proposal: Bool, sender_active_admin_source_epoch: Bool }) => Bool);
*)
adminSelfRemoveProposalInvalidRule(x_1370) ==
  x_1370["self_remove_proposal"] /\ x_1370["sender_active_admin_source_epoch"]

(*
  @type: (({ admin_still_listed_at_commit: Bool, earlier_policy_update_removed_admin: Bool, self_remove_proposal: Bool, sender_active_admin_source_epoch: Bool }) => Bool);
*)
adminListedAtSelfRemoveRule(x_1383) ==
  x_1383["admin_still_listed_at_commit"]
    /\ ~(x_1383["earlier_policy_update_removed_admin"])

(*
  @type: (({ admin_still_listed_at_commit: Bool, earlier_policy_update_removed_admin: Bool, self_remove_proposal: Bool, sender_active_admin_source_epoch: Bool }) => Bool);
*)
adminSelfRemoveCouplingAppliesRule(x_1389) == FALSE

(*
  @type: (({ account_devices_required_in_parent: Bool, action_kind: Str, committer_is_active_admin: Bool, committer_is_current_member: Bool, committer_is_leaving_member: Bool, same_account_own_credential: Bool, self_remove_sender_active_admin_source: Bool, sender_is_active_admin: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
adminGateRequiresAdminRule(x_1423) ==
  (((x_1423["action_kind"] = "invite" \/ x_1423["action_kind"] = "remove_other")
        \/ x_1423["action_kind"] = "change_required_components")
      \/ x_1423["action_kind"] = "change_required_capabilities")
    \/ x_1423["action_kind"] = "reinit"

(*
  @type: (({ account_devices_required_in_parent: Bool, action_kind: Str, committer_is_active_admin: Bool, committer_is_current_member: Bool, committer_is_leaving_member: Bool, same_account_own_credential: Bool, self_remove_sender_active_admin_source: Bool, sender_is_active_admin: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
adminGateNonComponentAllowedRule(x_1431) == x_1431["committer_is_active_admin"]

(*
  @type: (({ account_devices_required_in_parent: Bool, action_kind: Str, committer_is_active_admin: Bool, committer_is_current_member: Bool, committer_is_leaving_member: Bool, same_account_own_credential: Bool, self_remove_sender_active_admin_source: Bool, sender_is_active_admin: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
adminGateSameAccountAllowedRule(x_1463) ==
  IF x_1463["action_kind"] = "same_account_add"
  THEN x_1463["account_devices_required_in_parent"]
    /\ x_1463["same_account_own_credential"]
  ELSE IF x_1463["action_kind"] = "same_account_remove"
  THEN x_1463["account_devices_required_in_parent"]
    /\ x_1463["target_other_leaf_same_account"]
  ELSE FALSE

(*
  @type: (({ account_devices_required_in_parent: Bool, action_kind: Str, committer_is_active_admin: Bool, committer_is_current_member: Bool, committer_is_leaving_member: Bool, same_account_own_credential: Bool, self_remove_sender_active_admin_source: Bool, sender_is_active_admin: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
adminGateSelfRemoveSourceValidRule(x_1534) ==
  ~(x_1534["self_remove_sender_active_admin_source"])

(*
  @type: (({ admin_policy_component_present: Bool, joined_state_requires_account_devices: Bool, otherwise_valid: Bool, signer_account_active_admin_joined: Bool, signer_account_is_receiver_own: Bool }) => Bool);
*)
adminWelcomeAuthorizedRule(x_1554) ==
  x_1554["admin_policy_component_present"]
    /\ (x_1554["signer_account_active_admin_joined"]
      \/ (x_1554["signer_account_is_receiver_own"]
        /\ x_1554["joined_state_requires_account_devices"]))

(*
  @type: (({ admin_policy_present: Bool, admin_policy_required: Bool, appdataupdate_targets_admin_policy: Bool, elevation_attempt_choice: Bool, local_delete_or_abandon: Bool, new_group_created: Bool, requires_group_state_commit_choice: Bool, resulting_admin_list_equals_committer: Bool, scenario: Str, terminal_committer_active_admin: Bool }) => Bool);
*)
adminRemovalValidRule(x_1587) ==
  ((~(x_1587["local_delete_or_abandon"]) /\ x_1587["admin_policy_present"])
      /\ x_1587["admin_policy_required"])
    /\ ~(x_1587["appdataupdate_targets_admin_policy"])

(*
  @type: (({ admin_policy_present: Bool, admin_policy_required: Bool, appdataupdate_targets_admin_policy: Bool, elevation_attempt_choice: Bool, local_delete_or_abandon: Bool, new_group_created: Bool, requires_group_state_commit_choice: Bool, resulting_admin_list_equals_committer: Bool, scenario: Str, terminal_committer_active_admin: Bool }) => Bool);
*)
adminLocalDeleteRequiresCommitRule(x_1600) ==
  IF x_1600["local_delete_or_abandon"]
  THEN FALSE
  ELSE x_1600["requires_group_state_commit_choice"]

(*
  @type: (({ admin_policy_present: Bool, admin_policy_required: Bool, appdataupdate_targets_admin_policy: Bool, elevation_attempt_choice: Bool, local_delete_or_abandon: Bool, new_group_created: Bool, requires_group_state_commit_choice: Bool, resulting_admin_list_equals_committer: Bool, scenario: Str, terminal_committer_active_admin: Bool }) => Bool);
*)
adminTerminalStateValidRule(x_1619) ==
  IF x_1619["scenario"] = "terminal_disband"
  THEN x_1619["terminal_committer_active_admin"]
    /\ x_1619["resulting_admin_list_equals_committer"]
  ELSE TRUE

(*
  @type: (({ admin_policy_present: Bool, admin_policy_required: Bool, appdataupdate_targets_admin_policy: Bool, elevation_attempt_choice: Bool, local_delete_or_abandon: Bool, new_group_created: Bool, requires_group_state_commit_choice: Bool, resulting_admin_list_equals_committer: Bool, scenario: Str, terminal_committer_active_admin: Bool }) => Bool);
*)
adminElevationPermittedRule(x_1625) == FALSE

(*
  @type: (({ adds_active_state: Bool, adds_required_0x800c: Bool, all_leaves_advertise_0x800c: Bool, enable_attempt: Bool, enabler_active_admin: Bool, omits_component: Bool, omits_required_0x800c: Bool, predates_component: Bool, remove_targets_0x800c: Bool }) => Bool);
*)
lifecyclePredatingValidRule(x_1644) ==
  IF x_1644["predates_component"]
  THEN TRUE
  ELSE ~(x_1644["omits_component"]) /\ ~(x_1644["omits_required_0x800c"])

(*
  @type: (({ adds_active_state: Bool, adds_required_0x800c: Bool, all_leaves_advertise_0x800c: Bool, enable_attempt: Bool, enabler_active_admin: Bool, omits_component: Bool, omits_required_0x800c: Bool, predates_component: Bool, remove_targets_0x800c: Bool }) => Bool);
*)
lifecycleEnableValidRule(x_1668) ==
  (((x_1668["enable_attempt"] /\ x_1668["enabler_active_admin"])
        /\ x_1668["adds_active_state"])
      /\ x_1668["adds_required_0x800c"])
    /\ x_1668["all_leaves_advertise_0x800c"]

(*
  @type: (({ adds_active_state: Bool, adds_required_0x800c: Bool, all_leaves_advertise_0x800c: Bool, enable_attempt: Bool, enabler_active_admin: Bool, omits_component: Bool, omits_required_0x800c: Bool, predates_component: Bool, remove_targets_0x800c: Bool }) => Bool);
*)
lifecycleRemovalValidRule(x_1677) == ~(x_1677["remove_targets_0x800c"])

(*
  @type: (() => Seq({ target_location: Str, update_mechanism: Str }));
*)
PlacementChoices ==
  <<
    [update_mechanism |-> "app_data_update", target_location |-> "groupcontext"],
    [update_mechanism |-> "app_data_update", target_location |-> "leafnode"], [update_mechanism |->
        "app_data_update",
      target_location |-> "keypackage"], [update_mechanism |-> "app_data_update",
      target_location |-> "groupinfo"], [update_mechanism |-> "leaf_replacement",
      target_location |-> "leafnode"]
  >>

(*
  @type: (() => Seq({ advertises_app_components: Bool, advertises_app_data_dictionary: Bool, advertises_app_data_update_proposal: Bool, is_current_profile_keypackage: Bool, is_new_group: Bool, lifecycle_state_active: Bool, requires_app_data_update_proposal: Bool, requires_lifecycle_0x800c: Bool, understands_app_components: Bool, understands_safe_aad: Bool }));
*)
NegotiationChoices ==
  <<
    [advertises_app_data_dictionary |-> TRUE,
      understands_app_components |-> TRUE,
      advertises_app_components |-> TRUE,
      understands_safe_aad |-> TRUE,
      is_current_profile_keypackage |-> TRUE,
      advertises_app_data_update_proposal |-> TRUE,
      is_new_group |-> TRUE,
      requires_app_data_update_proposal |-> TRUE,
      requires_lifecycle_0x800c |-> TRUE,
      lifecycle_state_active |-> TRUE], [advertises_app_data_dictionary |-> TRUE,
      understands_app_components |-> TRUE,
      advertises_app_components |-> TRUE,
      understands_safe_aad |-> FALSE,
      is_current_profile_keypackage |-> TRUE,
      advertises_app_data_update_proposal |-> TRUE,
      is_new_group |-> TRUE,
      requires_app_data_update_proposal |-> TRUE,
      requires_lifecycle_0x800c |-> TRUE,
      lifecycle_state_active |-> TRUE], [advertises_app_data_dictionary |-> TRUE,
      understands_app_components |-> TRUE,
      advertises_app_components |-> TRUE,
      understands_safe_aad |-> TRUE,
      is_current_profile_keypackage |-> TRUE,
      advertises_app_data_update_proposal |-> FALSE,
      is_new_group |-> FALSE,
      requires_app_data_update_proposal |-> TRUE,
      requires_lifecycle_0x800c |-> TRUE,
      lifecycle_state_active |-> TRUE], [advertises_app_data_dictionary |-> TRUE,
      understands_app_components |-> TRUE,
      advertises_app_components |-> TRUE,
      understands_safe_aad |-> TRUE,
      is_current_profile_keypackage |-> FALSE,
      advertises_app_data_update_proposal |-> TRUE,
      is_new_group |-> TRUE,
      requires_app_data_update_proposal |-> TRUE,
      requires_lifecycle_0x800c |-> FALSE,
      lifecycle_state_active |-> TRUE], [advertises_app_data_dictionary |->
        FALSE,
      understands_app_components |-> FALSE,
      advertises_app_components |-> FALSE,
      understands_safe_aad |-> FALSE,
      is_current_profile_keypackage |-> FALSE,
      advertises_app_data_update_proposal |-> FALSE,
      is_new_group |-> TRUE,
      requires_app_data_update_proposal |-> TRUE,
      requires_lifecycle_0x800c |-> TRUE,
      lifecycle_state_active |-> FALSE]
  >>

(*
  @type: (() => Seq({ advertises_unsupported_choice: Bool, drops_required_choice: Bool, drops_support: Bool, event_kind: Str, group_requires_component: Bool, leaf_stale: Bool, replacement_misses_supported_choice: Bool, replaces_stale_choice: Bool, stops_advertising_dropped_choice: Bool }));
*)
SupportChoices ==
  <<
    [event_kind |-> "replacement_leafnode",
      advertises_unsupported_choice |-> TRUE,
      replacement_misses_supported_choice |-> TRUE,
      drops_required_choice |-> FALSE,
      stops_advertising_dropped_choice |-> FALSE,
      replaces_stale_choice |-> FALSE,
      group_requires_component |-> TRUE,
      drops_support |-> FALSE,
      leaf_stale |-> FALSE], [event_kind |-> "new_keypackage",
      advertises_unsupported_choice |-> FALSE,
      replacement_misses_supported_choice |-> FALSE,
      drops_required_choice |-> FALSE,
      stops_advertising_dropped_choice |-> FALSE,
      replaces_stale_choice |-> FALSE,
      group_requires_component |-> FALSE,
      drops_support |-> TRUE,
      leaf_stale |-> FALSE], [event_kind |-> "drop_support",
      advertises_unsupported_choice |-> FALSE,
      replacement_misses_supported_choice |-> FALSE,
      drops_required_choice |-> TRUE,
      stops_advertising_dropped_choice |-> FALSE,
      replaces_stale_choice |-> FALSE,
      group_requires_component |-> TRUE,
      drops_support |-> TRUE,
      leaf_stale |-> FALSE], [event_kind |-> "drop_support",
      advertises_unsupported_choice |-> FALSE,
      replacement_misses_supported_choice |-> FALSE,
      drops_required_choice |-> FALSE,
      stops_advertising_dropped_choice |-> FALSE,
      replaces_stale_choice |-> FALSE,
      group_requires_component |-> FALSE,
      drops_support |-> TRUE,
      leaf_stale |-> FALSE], [event_kind |-> "stale_own_leaf",
      advertises_unsupported_choice |-> FALSE,
      replacement_misses_supported_choice |-> FALSE,
      drops_required_choice |-> FALSE,
      stops_advertising_dropped_choice |-> FALSE,
      replaces_stale_choice |-> FALSE,
      group_requires_component |-> FALSE,
      drops_support |-> FALSE,
      leaf_stale |-> TRUE]
  >>

(*
  @type: (() => Seq({ activate_without_request_choice: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, has_groupcontext_data: Bool, preexisting_opaque_entry: Bool, removes_opaque_entry_choice: Bool, required_status_affects_validation_selection: Bool, user_or_document_requests: Bool }));
*)
ActivationChoices ==
  <<
    [has_groupcontext_data |-> FALSE,
      preexisting_opaque_entry |-> TRUE,
      removes_opaque_entry_choice |-> FALSE,
      user_or_document_requests |-> TRUE,
      activate_without_request_choice |-> FALSE,
      required_status_affects_validation_selection |-> FALSE,
      document_forbids_removal |-> FALSE,
      document_declares_deciding_state |-> FALSE], [has_groupcontext_data |->
        FALSE,
      preexisting_opaque_entry |-> TRUE,
      removes_opaque_entry_choice |-> FALSE,
      user_or_document_requests |-> FALSE,
      activate_without_request_choice |-> TRUE,
      required_status_affects_validation_selection |-> FALSE,
      document_forbids_removal |-> FALSE,
      document_declares_deciding_state |-> FALSE], [has_groupcontext_data |->
        TRUE,
      preexisting_opaque_entry |-> TRUE,
      removes_opaque_entry_choice |-> TRUE,
      user_or_document_requests |-> TRUE,
      activate_without_request_choice |-> FALSE,
      required_status_affects_validation_selection |-> TRUE,
      document_forbids_removal |-> FALSE,
      document_declares_deciding_state |-> TRUE], [has_groupcontext_data |->
        TRUE,
      preexisting_opaque_entry |-> FALSE,
      removes_opaque_entry_choice |-> TRUE,
      user_or_document_requests |-> TRUE,
      activate_without_request_choice |-> FALSE,
      required_status_affects_validation_selection |-> TRUE,
      document_forbids_removal |-> TRUE,
      document_declares_deciding_state |-> TRUE]
  >>

(*
  @type: (() => Seq({ admin_gated_component: Bool, allow_removal_choice: Bool, committer_active_admin: Bool, component_stays_required: Bool, inline_update: Bool, is_opaque_id: Bool, remove_required_component: Bool, sender_active_admin: Bool }));
*)
CommonAuthChoices ==
  <<
    [is_opaque_id |-> TRUE,
      inline_update |-> TRUE,
      admin_gated_component |-> TRUE,
      sender_active_admin |-> TRUE,
      committer_active_admin |-> TRUE,
      remove_required_component |-> FALSE,
      component_stays_required |-> FALSE,
      allow_removal_choice |-> FALSE], [is_opaque_id |-> TRUE,
      inline_update |-> TRUE,
      admin_gated_component |-> TRUE,
      sender_active_admin |-> TRUE,
      committer_active_admin |-> FALSE,
      remove_required_component |-> FALSE,
      component_stays_required |-> FALSE,
      allow_removal_choice |-> FALSE], [is_opaque_id |-> FALSE,
      inline_update |-> TRUE,
      admin_gated_component |-> TRUE,
      sender_active_admin |-> FALSE,
      committer_active_admin |-> TRUE,
      remove_required_component |-> FALSE,
      component_stays_required |-> FALSE,
      allow_removal_choice |-> FALSE], [is_opaque_id |-> FALSE,
      inline_update |-> TRUE,
      admin_gated_component |-> FALSE,
      sender_active_admin |-> FALSE,
      committer_active_admin |-> FALSE,
      remove_required_component |-> TRUE,
      component_stays_required |-> TRUE,
      allow_removal_choice |-> TRUE], [is_opaque_id |-> FALSE,
      inline_update |-> FALSE,
      admin_gated_component |-> TRUE,
      sender_active_admin |-> FALSE,
      committer_active_admin |-> TRUE,
      remove_required_component |-> TRUE,
      component_stays_required |-> FALSE,
      allow_removal_choice |-> TRUE]
  >>

(*
  @type: (() => Seq({ defines_application_from_parent: Bool, diff_style: Bool, explicitly_documented: Bool, result_first_order: Int, result_second_order: Int }));
*)
DiffRuleChoices ==
  <<
    [diff_style |-> TRUE,
      explicitly_documented |-> TRUE,
      defines_application_from_parent |-> TRUE,
      result_first_order |-> 5,
      result_second_order |-> 5], [diff_style |-> TRUE,
      explicitly_documented |-> TRUE,
      defines_application_from_parent |-> FALSE,
      result_first_order |-> 5,
      result_second_order |-> 5], [diff_style |-> TRUE,
      explicitly_documented |-> FALSE,
      defines_application_from_parent |-> TRUE,
      result_first_order |-> 5,
      result_second_order |-> 5], [diff_style |-> TRUE,
      explicitly_documented |-> TRUE,
      defines_application_from_parent |-> TRUE,
      result_first_order |-> 5,
      result_second_order |-> 6], [diff_style |-> FALSE,
      explicitly_documented |-> FALSE,
      defines_application_from_parent |-> FALSE,
      result_first_order |-> 5,
      result_second_order |-> 6]
  >>

(*
  @type: (() => Seq({ reads_local_storage_order: Bool, reads_local_ui: Bool, reads_random: Bool, reads_transport_state: Bool, reads_wall_clock: Bool }));
*)
UpdateIndepChoices ==
  <<
    [reads_wall_clock |-> TRUE,
      reads_transport_state |-> FALSE,
      reads_random |-> FALSE,
      reads_local_ui |-> FALSE,
      reads_local_storage_order |-> FALSE], [reads_wall_clock |-> FALSE,
      reads_transport_state |-> TRUE,
      reads_random |-> FALSE,
      reads_local_ui |-> FALSE,
      reads_local_storage_order |-> FALSE], [reads_wall_clock |-> FALSE,
      reads_transport_state |-> FALSE,
      reads_random |-> TRUE,
      reads_local_ui |-> FALSE,
      reads_local_storage_order |-> FALSE], [reads_wall_clock |-> FALSE,
      reads_transport_state |-> FALSE,
      reads_random |-> FALSE,
      reads_local_ui |-> TRUE,
      reads_local_storage_order |-> FALSE], [reads_wall_clock |-> FALSE,
      reads_transport_state |-> FALSE,
      reads_random |-> FALSE,
      reads_local_ui |-> FALSE,
      reads_local_storage_order |-> TRUE], [reads_wall_clock |-> FALSE,
      reads_transport_state |-> FALSE,
      reads_random |-> FALSE,
      reads_local_ui |-> FALSE,
      reads_local_storage_order |-> FALSE]
  >>

(*
  @type: (() => Seq({ form: Str, otherwise_valid: Bool, referenced_by_commit: Bool }));
*)
UpdateFormChoices ==
  <<
    [form |-> "inline",
      otherwise_valid |-> TRUE,
      referenced_by_commit |-> FALSE], [form |-> "standalone_referenced",
      otherwise_valid |-> TRUE,
      referenced_by_commit |-> TRUE], [form |-> "standalone_referenced",
      otherwise_valid |-> TRUE,
      referenced_by_commit |-> FALSE], [form |-> "standalone_unreferenced",
      otherwise_valid |-> TRUE,
      referenced_by_commit |-> FALSE], [form |-> "inline",
      otherwise_valid |-> FALSE,
      referenced_by_commit |-> FALSE]
  >>

(*
  @type: (() => Seq({ component_id: Str, component_required_now: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, owning_document_freezes_sequencing: Bool, removes_groupcontext_entry: Bool, required_status_affects_validation_selection: Bool, result_required_list_contains: Bool, same_commit_drops_required_and_removes: Bool }));
*)
RemovalRuleChoices ==
  <<
    [component_id |-> "generic",
      component_required_now |-> TRUE,
      removes_groupcontext_entry |-> TRUE,
      result_required_list_contains |-> TRUE,
      same_commit_drops_required_and_removes |-> FALSE,
      owning_document_freezes_sequencing |-> FALSE,
      required_status_affects_validation_selection |-> FALSE,
      document_forbids_removal |-> FALSE,
      document_declares_deciding_state |-> FALSE], [component_id |-> "generic",
      component_required_now |-> TRUE,
      removes_groupcontext_entry |-> TRUE,
      result_required_list_contains |-> FALSE,
      same_commit_drops_required_and_removes |-> FALSE,
      owning_document_freezes_sequencing |-> FALSE,
      required_status_affects_validation_selection |-> FALSE,
      document_forbids_removal |-> FALSE,
      document_declares_deciding_state |-> FALSE], [component_id |-> "generic",
      component_required_now |-> TRUE,
      removes_groupcontext_entry |-> TRUE,
      result_required_list_contains |-> FALSE,
      same_commit_drops_required_and_removes |-> TRUE,
      owning_document_freezes_sequencing |-> TRUE,
      required_status_affects_validation_selection |-> FALSE,
      document_forbids_removal |-> FALSE,
      document_declares_deciding_state |-> FALSE], [component_id |-> "generic",
      component_required_now |-> TRUE,
      removes_groupcontext_entry |-> TRUE,
      result_required_list_contains |-> FALSE,
      same_commit_drops_required_and_removes |-> TRUE,
      owning_document_freezes_sequencing |-> FALSE,
      required_status_affects_validation_selection |-> FALSE,
      document_forbids_removal |-> FALSE,
      document_declares_deciding_state |-> FALSE], [component_id |-> "generic",
      component_required_now |-> TRUE,
      removes_groupcontext_entry |-> FALSE,
      result_required_list_contains |-> TRUE,
      same_commit_drops_required_and_removes |-> FALSE,
      owning_document_freezes_sequencing |-> FALSE,
      required_status_affects_validation_selection |-> TRUE,
      document_forbids_removal |-> FALSE,
      document_declares_deciding_state |-> TRUE], [component_id |-> "0x0001",
      component_required_now |-> TRUE,
      removes_groupcontext_entry |-> TRUE,
      result_required_list_contains |-> TRUE,
      same_commit_drops_required_and_removes |-> TRUE,
      owning_document_freezes_sequencing |-> FALSE,
      required_status_affects_validation_selection |-> TRUE,
      document_forbids_removal |-> TRUE,
      document_declares_deciding_state |-> TRUE]
  >>

(*
  @type: (() => Seq({ installed_features: Int, path: Str, producer_client: Int, state_digest: Int, trust_decision: Int, use_local_context_choice: Bool }));
*)
CheckAgreementChoices ==
  <<
    [state_digest |-> 10,
      path |-> "receipt",
      installed_features |-> 5,
      trust_decision |-> 2,
      producer_client |-> 7,
      use_local_context_choice |-> TRUE], [state_digest |-> 10,
      path |-> "replay",
      installed_features |-> 0,
      trust_decision |-> 1,
      producer_client |-> 3,
      use_local_context_choice |-> FALSE], [state_digest |-> 10,
      path |-> "reopen",
      installed_features |-> 9,
      trust_decision |-> 4,
      producer_client |-> 8,
      use_local_context_choice |-> FALSE], [state_digest |-> 20,
      path |-> "receipt",
      installed_features |-> 0,
      trust_decision |-> 1,
      producer_client |-> 2,
      use_local_context_choice |-> FALSE]
  >>

(*
  @type: (() => Seq({ component_id: Str, empty_entry: Bool, location: Str, nonempty_entry: Bool, operation: Str, payload_components_list_valid: Bool }));
*)
SpecialIdChoices ==
  <<
    [component_id |-> "0x0001",
      location |-> "groupcontext",
      operation |-> "entry_value",
      payload_components_list_valid |-> TRUE,
      empty_entry |-> FALSE,
      nonempty_entry |-> FALSE], [component_id |-> "0x0001",
      location |-> "groupcontext",
      operation |-> "entry_value",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> FALSE,
      nonempty_entry |-> FALSE], [component_id |-> "0x0001",
      location |-> "groupcontext",
      operation |-> "removal",
      payload_components_list_valid |-> TRUE,
      empty_entry |-> FALSE,
      nonempty_entry |-> FALSE], [component_id |-> "0x0002",
      location |-> "groupcontext",
      operation |-> "entry_value",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> TRUE,
      nonempty_entry |-> FALSE], [component_id |-> "0x0002",
      location |-> "groupcontext",
      operation |-> "update",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> FALSE,
      nonempty_entry |-> TRUE], [component_id |-> "0x0004",
      location |-> "keypackage",
      operation |-> "entry_value",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> TRUE,
      nonempty_entry |-> FALSE], [component_id |-> "0x0004",
      location |-> "keypackage",
      operation |-> "entry_value",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> FALSE,
      nonempty_entry |-> TRUE], [component_id |-> "0x0004",
      location |-> "leafnode",
      operation |-> "entry_value",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> FALSE,
      nonempty_entry |-> TRUE], [component_id |-> "0x8013",
      location |-> "groupcontext",
      operation |-> "requirement",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> FALSE,
      nonempty_entry |-> FALSE], [component_id |-> "0x8014",
      location |-> "groupcontext",
      operation |-> "requirement",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> FALSE,
      nonempty_entry |-> FALSE], [component_id |-> "0x800a",
      location |-> "groupcontext",
      operation |-> "requirement",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> FALSE,
      nonempty_entry |-> FALSE], [component_id |-> "0x0000",
      location |-> "groupcontext",
      operation |-> "requirement",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> FALSE,
      nonempty_entry |-> FALSE], [component_id |-> "0x0003",
      location |-> "groupcontext",
      operation |-> "requirement",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> FALSE,
      nonempty_entry |-> FALSE], [component_id |-> "0x0005",
      location |-> "groupcontext",
      operation |-> "requirement",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> FALSE,
      nonempty_entry |-> FALSE], [component_id |-> "0x0004",
      location |-> "groupcontext",
      operation |-> "requirement",
      payload_components_list_valid |-> FALSE,
      empty_entry |-> FALSE,
      nonempty_entry |-> FALSE]
  >>

(*
  @type: (() => Seq({ component_id: Str, contents_mismatch_advert: Bool, is_new_optional_component: Bool, local_refusal_choice: Bool, opaque_entry_absent: Bool, opaque_entry_present: Bool, opaque_rule_preserved_choice: Bool, other_validation_failure: Bool, parsed_or_normalized_choice: Bool, placement_mismatch: Bool, rewrite_attempt: Bool, transition_otherwise_valid: Bool, unrequired: Bool }));
*)
OpaqueHandlingChoices ==
  <<
    [component_id |-> "0x800f",
      unrequired |-> TRUE,
      is_new_optional_component |-> TRUE,
      opaque_rule_preserved_choice |-> FALSE,
      opaque_entry_present |-> TRUE,
      opaque_entry_absent |-> FALSE,
      placement_mismatch |-> TRUE,
      contents_mismatch_advert |-> TRUE,
      other_validation_failure |-> FALSE,
      rewrite_attempt |-> TRUE,
      parsed_or_normalized_choice |-> TRUE,
      local_refusal_choice |-> TRUE,
      transition_otherwise_valid |-> TRUE], [component_id |-> "0xf301",
      unrequired |-> TRUE,
      is_new_optional_component |-> FALSE,
      opaque_rule_preserved_choice |-> TRUE,
      opaque_entry_present |-> FALSE,
      opaque_entry_absent |-> TRUE,
      placement_mismatch |-> FALSE,
      contents_mismatch_advert |-> FALSE,
      other_validation_failure |-> FALSE,
      rewrite_attempt |-> TRUE,
      parsed_or_normalized_choice |-> FALSE,
      local_refusal_choice |-> FALSE,
      transition_otherwise_valid |-> TRUE], [component_id |-> "0xf301",
      unrequired |-> TRUE,
      is_new_optional_component |-> FALSE,
      opaque_rule_preserved_choice |-> TRUE,
      opaque_entry_present |-> TRUE,
      opaque_entry_absent |-> FALSE,
      placement_mismatch |-> FALSE,
      contents_mismatch_advert |-> FALSE,
      other_validation_failure |-> TRUE,
      rewrite_attempt |-> FALSE,
      parsed_or_normalized_choice |-> FALSE,
      local_refusal_choice |-> TRUE,
      transition_otherwise_valid |-> FALSE]
  >>

(*
  @type: (() => Seq({ optional_data_valid_under_owning_rules: Bool, use_requested: Bool, used_for_invitation_selection: Bool, used_for_key_transfer: Bool, used_for_pinning: Bool, validated_before_use_choice: Bool }));
*)
OptionalUseChoices ==
  <<
    [optional_data_valid_under_owning_rules |-> TRUE,
      use_requested |-> TRUE,
      validated_before_use_choice |-> TRUE,
      used_for_invitation_selection |-> TRUE,
      used_for_pinning |-> FALSE,
      used_for_key_transfer |-> FALSE], [optional_data_valid_under_owning_rules |->
        TRUE,
      use_requested |-> TRUE,
      validated_before_use_choice |-> FALSE,
      used_for_invitation_selection |-> FALSE,
      used_for_pinning |-> TRUE,
      used_for_key_transfer |-> FALSE], [optional_data_valid_under_owning_rules |->
        FALSE,
      use_requested |-> TRUE,
      validated_before_use_choice |-> FALSE,
      used_for_invitation_selection |-> FALSE,
      used_for_pinning |-> FALSE,
      used_for_key_transfer |-> TRUE], [optional_data_valid_under_owning_rules |->
        TRUE,
      use_requested |-> FALSE,
      validated_before_use_choice |-> FALSE,
      used_for_invitation_selection |-> FALSE,
      used_for_pinning |-> FALSE,
      used_for_key_transfer |-> FALSE]
  >>

(*
  @type: (() => Seq({ app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }));
*)
OpaqueUpdateChoices ==
  <<
    [operation |-> "update",
      entry_present |-> TRUE,
      supplied_value |-> 7,
      existing_value |-> 3,
      app_data_update_required |-> TRUE,
      dictionary_change_attempt |-> FALSE,
      proposal_sender_active_admin |-> TRUE,
      committer_active_admin |-> TRUE,
      referenced_by_admin |-> FALSE,
      operations_same_id |-> 1], [operation |-> "remove",
      entry_present |-> TRUE,
      supplied_value |-> 0,
      existing_value |-> 3,
      app_data_update_required |-> TRUE,
      dictionary_change_attempt |-> FALSE,
      proposal_sender_active_admin |-> TRUE,
      committer_active_admin |-> TRUE,
      referenced_by_admin |-> FALSE,
      operations_same_id |-> 1], [operation |-> "remove",
      entry_present |-> FALSE,
      supplied_value |-> 0,
      existing_value |-> 0,
      app_data_update_required |-> TRUE,
      dictionary_change_attempt |-> FALSE,
      proposal_sender_active_admin |-> TRUE,
      committer_active_admin |-> TRUE,
      referenced_by_admin |-> FALSE,
      operations_same_id |-> 1], [operation |-> "group_context_extensions",
      entry_present |-> TRUE,
      supplied_value |-> 0,
      existing_value |-> 3,
      app_data_update_required |-> TRUE,
      dictionary_change_attempt |-> TRUE,
      proposal_sender_active_admin |-> TRUE,
      committer_active_admin |-> TRUE,
      referenced_by_admin |-> FALSE,
      operations_same_id |-> 1], [operation |-> "group_context_extensions",
      entry_present |-> TRUE,
      supplied_value |-> 0,
      existing_value |-> 3,
      app_data_update_required |-> FALSE,
      dictionary_change_attempt |-> TRUE,
      proposal_sender_active_admin |-> TRUE,
      committer_active_admin |-> TRUE,
      referenced_by_admin |-> FALSE,
      operations_same_id |-> 1], [operation |-> "app_ephemeral_send",
      entry_present |-> FALSE,
      supplied_value |-> 0,
      existing_value |-> 0,
      app_data_update_required |-> TRUE,
      dictionary_change_attempt |-> FALSE,
      proposal_sender_active_admin |-> TRUE,
      committer_active_admin |-> TRUE,
      referenced_by_admin |-> FALSE,
      operations_same_id |-> 1], [operation |-> "app_ephemeral_receive",
      entry_present |-> FALSE,
      supplied_value |-> 0,
      existing_value |-> 0,
      app_data_update_required |-> TRUE,
      dictionary_change_attempt |-> FALSE,
      proposal_sender_active_admin |-> TRUE,
      committer_active_admin |-> TRUE,
      referenced_by_admin |-> FALSE,
      operations_same_id |-> 1], [operation |-> "update",
      entry_present |-> TRUE,
      supplied_value |-> 5,
      existing_value |-> 3,
      app_data_update_required |-> TRUE,
      dictionary_change_attempt |-> FALSE,
      proposal_sender_active_admin |-> FALSE,
      committer_active_admin |-> TRUE,
      referenced_by_admin |-> TRUE,
      operations_same_id |-> 1], [operation |-> "update",
      entry_present |-> TRUE,
      supplied_value |-> 5,
      existing_value |-> 3,
      app_data_update_required |-> TRUE,
      dictionary_change_attempt |-> FALSE,
      proposal_sender_active_admin |-> TRUE,
      committer_active_admin |-> FALSE,
      referenced_by_admin |-> FALSE,
      operations_same_id |-> 1], [operation |-> "update",
      entry_present |-> TRUE,
      supplied_value |-> 5,
      existing_value |-> 3,
      app_data_update_required |-> TRUE,
      dictionary_change_attempt |-> FALSE,
      proposal_sender_active_admin |-> TRUE,
      committer_active_admin |-> TRUE,
      referenced_by_admin |-> FALSE,
      operations_same_id |-> 2]
  >>

(*
  @type: (() => Seq({ activation_attempt: Bool, every_leaf_advertises: Bool, proposal_removal_first: Bool, removal_included_in_commit: Bool, stray_groupcontext_entry: Bool, stray_unchanged_leaf_entry: Bool, subsequent_update_attempt: Bool }));
*)
ConfActivationChoices ==
  <<
    [every_leaf_advertises |-> TRUE,
      stray_groupcontext_entry |-> TRUE,
      stray_unchanged_leaf_entry |-> FALSE,
      removal_included_in_commit |-> FALSE,
      proposal_removal_first |-> FALSE,
      activation_attempt |-> TRUE,
      subsequent_update_attempt |-> FALSE], [every_leaf_advertises |-> TRUE,
      stray_groupcontext_entry |-> FALSE,
      stray_unchanged_leaf_entry |-> TRUE,
      removal_included_in_commit |-> FALSE,
      proposal_removal_first |-> FALSE,
      activation_attempt |-> TRUE,
      subsequent_update_attempt |-> FALSE], [every_leaf_advertises |-> TRUE,
      stray_groupcontext_entry |-> TRUE,
      stray_unchanged_leaf_entry |-> FALSE,
      removal_included_in_commit |-> TRUE,
      proposal_removal_first |-> TRUE,
      activation_attempt |-> TRUE,
      subsequent_update_attempt |-> FALSE], [every_leaf_advertises |-> TRUE,
      stray_groupcontext_entry |-> TRUE,
      stray_unchanged_leaf_entry |-> FALSE,
      removal_included_in_commit |-> TRUE,
      proposal_removal_first |-> FALSE,
      activation_attempt |-> TRUE,
      subsequent_update_attempt |-> FALSE], [every_leaf_advertises |-> TRUE,
      stray_groupcontext_entry |-> FALSE,
      stray_unchanged_leaf_entry |-> FALSE,
      removal_included_in_commit |-> FALSE,
      proposal_removal_first |-> FALSE,
      activation_attempt |-> FALSE,
      subsequent_update_attempt |-> TRUE], [every_leaf_advertises |-> TRUE,
      stray_groupcontext_entry |-> FALSE,
      stray_unchanged_leaf_entry |-> FALSE,
      removal_included_in_commit |-> FALSE,
      proposal_removal_first |-> FALSE,
      activation_attempt |-> TRUE,
      subsequent_update_attempt |-> FALSE]
  >>

(*
  @type: (() => Seq({ advertises_0x8014: Bool, candidate_otherwise_valid: Bool, stray_groupinfo_entry: Bool, supporting_inviter: Bool, welcome_otherwise_valid: Bool, wrap_key_one_byte_00: Bool }));
*)
ConfWrapKeyChoices ==
  <<
    [supporting_inviter |-> TRUE,
      advertises_0x8014 |-> TRUE,
      wrap_key_one_byte_00 |-> TRUE,
      candidate_otherwise_valid |-> TRUE,
      stray_groupinfo_entry |-> FALSE,
      welcome_otherwise_valid |-> TRUE], [supporting_inviter |-> FALSE,
      advertises_0x8014 |-> TRUE,
      wrap_key_one_byte_00 |-> TRUE,
      candidate_otherwise_valid |-> TRUE,
      stray_groupinfo_entry |-> TRUE,
      welcome_otherwise_valid |-> TRUE], [supporting_inviter |-> TRUE,
      advertises_0x8014 |-> TRUE,
      wrap_key_one_byte_00 |-> FALSE,
      candidate_otherwise_valid |-> TRUE,
      stray_groupinfo_entry |-> FALSE,
      welcome_otherwise_valid |-> TRUE], [supporting_inviter |-> TRUE,
      advertises_0x8014 |-> FALSE,
      wrap_key_one_byte_00 |-> TRUE,
      candidate_otherwise_valid |-> FALSE,
      stray_groupinfo_entry |-> TRUE,
      welcome_otherwise_valid |-> FALSE]
  >>

(*
  @type: (() => Seq({ group_kind: Str, includes_retired_agent_text_stream: Bool, requires_admin_policy: Bool, requires_identity_proof_v2: Bool, requires_identity_proof_v3: Bool, requires_nostr_routing: Bool }));
*)
RequiredSetChoices ==
  <<
    [group_kind |-> "marmot",
      requires_admin_policy |-> TRUE,
      requires_identity_proof_v2 |-> TRUE,
      requires_identity_proof_v3 |-> FALSE,
      requires_nostr_routing |-> FALSE,
      includes_retired_agent_text_stream |-> FALSE], [group_kind |->
        "nostr_routed",
      requires_admin_policy |-> TRUE,
      requires_identity_proof_v2 |-> FALSE,
      requires_identity_proof_v3 |-> TRUE,
      requires_nostr_routing |-> TRUE,
      includes_retired_agent_text_stream |-> FALSE], [group_kind |->
        "nostr_routed",
      requires_admin_policy |-> TRUE,
      requires_identity_proof_v2 |-> TRUE,
      requires_identity_proof_v3 |-> FALSE,
      requires_nostr_routing |-> FALSE,
      includes_retired_agent_text_stream |-> FALSE], [group_kind |-> "marmot",
      requires_admin_policy |-> FALSE,
      requires_identity_proof_v2 |-> TRUE,
      requires_identity_proof_v3 |-> FALSE,
      requires_nostr_routing |-> FALSE,
      includes_retired_agent_text_stream |-> FALSE], [group_kind |-> "new_group",
      requires_admin_policy |-> TRUE,
      requires_identity_proof_v2 |-> TRUE,
      requires_identity_proof_v3 |-> FALSE,
      requires_nostr_routing |-> FALSE,
      includes_retired_agent_text_stream |-> TRUE], [group_kind |-> "marmot",
      requires_admin_policy |-> TRUE,
      requires_identity_proof_v2 |-> FALSE,
      requires_identity_proof_v3 |-> FALSE,
      requires_nostr_routing |-> FALSE,
      includes_retired_agent_text_stream |-> FALSE]
  >>

(*
  @type: (() => Seq({ admin_without_member_leaf: Bool, admins_count: Int, omits_component_required: Bool, re_serializes_bytes: Bool, removes_dictionary_entry: Bool, removes_last_leaf_without_policy_update: Bool }));
*)
AdminStateChoices ==
  <<
    [admins_count |-> 2,
      admin_without_member_leaf |-> FALSE,
      omits_component_required |-> FALSE,
      removes_dictionary_entry |-> FALSE,
      removes_last_leaf_without_policy_update |-> FALSE,
      re_serializes_bytes |-> FALSE], [admins_count |-> 2,
      admin_without_member_leaf |-> TRUE,
      omits_component_required |-> FALSE,
      removes_dictionary_entry |-> FALSE,
      removes_last_leaf_without_policy_update |-> FALSE,
      re_serializes_bytes |-> FALSE], [admins_count |-> 2,
      admin_without_member_leaf |-> FALSE,
      omits_component_required |-> TRUE,
      removes_dictionary_entry |-> FALSE,
      removes_last_leaf_without_policy_update |-> FALSE,
      re_serializes_bytes |-> TRUE], [admins_count |-> 2,
      admin_without_member_leaf |-> FALSE,
      omits_component_required |-> FALSE,
      removes_dictionary_entry |-> TRUE,
      removes_last_leaf_without_policy_update |-> FALSE,
      re_serializes_bytes |-> TRUE], [admins_count |-> 2,
      admin_without_member_leaf |-> FALSE,
      omits_component_required |-> FALSE,
      removes_dictionary_entry |-> FALSE,
      removes_last_leaf_without_policy_update |-> TRUE,
      re_serializes_bytes |-> FALSE], [admins_count |-> 0,
      admin_without_member_leaf |-> FALSE,
      omits_component_required |-> FALSE,
      removes_dictionary_entry |-> FALSE,
      removes_last_leaf_without_policy_update |-> FALSE,
      re_serializes_bytes |-> FALSE]
  >>

(*
  @type: (() => Seq({ admin_still_listed_at_commit: Bool, earlier_policy_update_removed_admin: Bool, self_remove_proposal: Bool, sender_active_admin_source_epoch: Bool }));
*)
AdminSelfRemoveChoices ==
  <<
    [self_remove_proposal |-> TRUE,
      sender_active_admin_source_epoch |-> TRUE,
      earlier_policy_update_removed_admin |-> FALSE,
      admin_still_listed_at_commit |-> TRUE], [self_remove_proposal |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE,
      earlier_policy_update_removed_admin |-> TRUE,
      admin_still_listed_at_commit |-> TRUE], [self_remove_proposal |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE,
      earlier_policy_update_removed_admin |-> TRUE,
      admin_still_listed_at_commit |-> FALSE], [self_remove_proposal |-> FALSE,
      sender_active_admin_source_epoch |-> FALSE,
      earlier_policy_update_removed_admin |-> FALSE,
      admin_still_listed_at_commit |-> TRUE]
  >>

(*
  @type: (() => Seq({ account_devices_required_in_parent: Bool, action_kind: Str, committer_is_active_admin: Bool, committer_is_current_member: Bool, committer_is_leaving_member: Bool, same_account_own_credential: Bool, self_remove_sender_active_admin_source: Bool, sender_is_active_admin: Bool, target_other_leaf_same_account: Bool }));
*)
AdminGateChoices ==
  <<
    [action_kind |-> "standalone_admin_policy_proposal",
      committer_is_active_admin |-> FALSE,
      sender_is_active_admin |-> TRUE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |->
        "standalone_admin_policy_proposal",
      committer_is_active_admin |-> TRUE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |-> "invite",
      committer_is_active_admin |-> TRUE,
      sender_is_active_admin |-> TRUE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |-> "invite",
      committer_is_active_admin |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> TRUE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |-> "same_account_add",
      committer_is_active_admin |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> TRUE,
      same_account_own_credential |-> TRUE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |->
        "same_account_remove",
      committer_is_active_admin |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> TRUE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> TRUE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |-> "same_account_add",
      committer_is_active_admin |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> TRUE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |->
        "self_remove_proposal",
      committer_is_active_admin |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |->
        "self_remove_proposal",
      committer_is_active_admin |-> FALSE,
      sender_is_active_admin |-> TRUE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> TRUE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |->
        "commit_self_remove",
      committer_is_active_admin |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |->
        "commit_self_remove",
      committer_is_active_admin |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> TRUE,
      committer_is_current_member |-> TRUE], [action_kind |-> "reinit",
      committer_is_active_admin |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |-> "remove_other",
      committer_is_active_admin |-> TRUE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |->
        "change_required_components",
      committer_is_active_admin |-> TRUE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE], [action_kind |->
        "change_required_capabilities",
      committer_is_active_admin |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_devices_required_in_parent |-> FALSE,
      same_account_own_credential |-> FALSE,
      target_other_leaf_same_account |-> FALSE,
      self_remove_sender_active_admin_source |-> FALSE,
      committer_is_leaving_member |-> FALSE,
      committer_is_current_member |-> TRUE]
  >>

(*
  @type: (() => Seq({ admin_policy_component_present: Bool, joined_state_requires_account_devices: Bool, otherwise_valid: Bool, signer_account_active_admin_joined: Bool, signer_account_is_receiver_own: Bool }));
*)
AdminWelcomeChoices ==
  <<
    [signer_account_active_admin_joined |-> TRUE,
      signer_account_is_receiver_own |-> FALSE,
      joined_state_requires_account_devices |-> FALSE,
      admin_policy_component_present |-> TRUE,
      otherwise_valid |-> TRUE], [signer_account_active_admin_joined |-> FALSE,
      signer_account_is_receiver_own |-> TRUE,
      joined_state_requires_account_devices |-> TRUE,
      admin_policy_component_present |-> TRUE,
      otherwise_valid |-> TRUE], [signer_account_active_admin_joined |-> FALSE,
      signer_account_is_receiver_own |-> TRUE,
      joined_state_requires_account_devices |-> FALSE,
      admin_policy_component_present |-> TRUE,
      otherwise_valid |-> TRUE], [signer_account_active_admin_joined |-> TRUE,
      signer_account_is_receiver_own |-> FALSE,
      joined_state_requires_account_devices |-> FALSE,
      admin_policy_component_present |-> FALSE,
      otherwise_valid |-> TRUE], [signer_account_active_admin_joined |-> TRUE,
      signer_account_is_receiver_own |-> FALSE,
      joined_state_requires_account_devices |-> FALSE,
      admin_policy_component_present |-> TRUE,
      otherwise_valid |-> FALSE], [signer_account_active_admin_joined |-> FALSE,
      signer_account_is_receiver_own |-> FALSE,
      joined_state_requires_account_devices |-> FALSE,
      admin_policy_component_present |-> TRUE,
      otherwise_valid |-> TRUE]
  >>

(*
  @type: (() => Seq({ admin_policy_present: Bool, admin_policy_required: Bool, appdataupdate_targets_admin_policy: Bool, elevation_attempt_choice: Bool, local_delete_or_abandon: Bool, new_group_created: Bool, requires_group_state_commit_choice: Bool, resulting_admin_list_equals_committer: Bool, scenario: Str, terminal_committer_active_admin: Bool }));
*)
AdminRemovalChoices ==
  <<
    [scenario |-> "component_remove",
      admin_policy_present |-> TRUE,
      admin_policy_required |-> TRUE,
      appdataupdate_targets_admin_policy |-> TRUE,
      local_delete_or_abandon |-> FALSE,
      requires_group_state_commit_choice |-> FALSE,
      terminal_committer_active_admin |-> FALSE,
      resulting_admin_list_equals_committer |-> FALSE,
      elevation_attempt_choice |-> FALSE,
      new_group_created |-> FALSE], [scenario |-> "local_delete_abandon",
      admin_policy_present |-> TRUE,
      admin_policy_required |-> TRUE,
      appdataupdate_targets_admin_policy |-> FALSE,
      local_delete_or_abandon |-> TRUE,
      requires_group_state_commit_choice |-> TRUE,
      terminal_committer_active_admin |-> FALSE,
      resulting_admin_list_equals_committer |-> FALSE,
      elevation_attempt_choice |-> FALSE,
      new_group_created |-> FALSE], [scenario |-> "terminal_disband",
      admin_policy_present |-> TRUE,
      admin_policy_required |-> TRUE,
      appdataupdate_targets_admin_policy |-> FALSE,
      local_delete_or_abandon |-> FALSE,
      requires_group_state_commit_choice |-> FALSE,
      terminal_committer_active_admin |-> TRUE,
      resulting_admin_list_equals_committer |-> TRUE,
      elevation_attempt_choice |-> FALSE,
      new_group_created |-> FALSE], [scenario |-> "terminal_disband",
      admin_policy_present |-> TRUE,
      admin_policy_required |-> TRUE,
      appdataupdate_targets_admin_policy |-> FALSE,
      local_delete_or_abandon |-> FALSE,
      requires_group_state_commit_choice |-> FALSE,
      terminal_committer_active_admin |-> TRUE,
      resulting_admin_list_equals_committer |-> FALSE,
      elevation_attempt_choice |-> FALSE,
      new_group_created |-> FALSE], [scenario |-> "frozen_group_elevation",
      admin_policy_present |-> TRUE,
      admin_policy_required |-> TRUE,
      appdataupdate_targets_admin_policy |-> FALSE,
      local_delete_or_abandon |-> FALSE,
      requires_group_state_commit_choice |-> FALSE,
      terminal_committer_active_admin |-> FALSE,
      resulting_admin_list_equals_committer |-> FALSE,
      elevation_attempt_choice |-> TRUE,
      new_group_created |-> FALSE], [scenario |-> "component_remove",
      admin_policy_present |-> FALSE,
      admin_policy_required |-> TRUE,
      appdataupdate_targets_admin_policy |-> FALSE,
      local_delete_or_abandon |-> FALSE,
      requires_group_state_commit_choice |-> FALSE,
      terminal_committer_active_admin |-> FALSE,
      resulting_admin_list_equals_committer |-> FALSE,
      elevation_attempt_choice |-> FALSE,
      new_group_created |-> FALSE], [scenario |-> "component_remove",
      admin_policy_present |-> TRUE,
      admin_policy_required |-> FALSE,
      appdataupdate_targets_admin_policy |-> FALSE,
      local_delete_or_abandon |-> FALSE,
      requires_group_state_commit_choice |-> FALSE,
      terminal_committer_active_admin |-> FALSE,
      resulting_admin_list_equals_committer |-> FALSE,
      elevation_attempt_choice |-> FALSE,
      new_group_created |-> FALSE], [scenario |-> "component_remove",
      admin_policy_present |-> TRUE,
      admin_policy_required |-> TRUE,
      appdataupdate_targets_admin_policy |-> FALSE,
      local_delete_or_abandon |-> FALSE,
      requires_group_state_commit_choice |-> TRUE,
      terminal_committer_active_admin |-> FALSE,
      resulting_admin_list_equals_committer |-> FALSE,
      elevation_attempt_choice |-> FALSE,
      new_group_created |-> FALSE]
  >>

(*
  @type: (() => Seq({ adds_active_state: Bool, adds_required_0x800c: Bool, all_leaves_advertise_0x800c: Bool, enable_attempt: Bool, enabler_active_admin: Bool, omits_component: Bool, omits_required_0x800c: Bool, predates_component: Bool, remove_targets_0x800c: Bool }));
*)
LifecycleComponentChoices ==
  <<
    [predates_component |-> TRUE,
      omits_component |-> TRUE,
      omits_required_0x800c |-> TRUE,
      enable_attempt |-> FALSE,
      enabler_active_admin |-> FALSE,
      adds_active_state |-> FALSE,
      adds_required_0x800c |-> FALSE,
      all_leaves_advertise_0x800c |-> FALSE,
      remove_targets_0x800c |-> FALSE], [predates_component |-> FALSE,
      omits_component |-> TRUE,
      omits_required_0x800c |-> TRUE,
      enable_attempt |-> FALSE,
      enabler_active_admin |-> FALSE,
      adds_active_state |-> FALSE,
      adds_required_0x800c |-> FALSE,
      all_leaves_advertise_0x800c |-> FALSE,
      remove_targets_0x800c |-> FALSE], [predates_component |-> TRUE,
      omits_component |-> TRUE,
      omits_required_0x800c |-> TRUE,
      enable_attempt |-> TRUE,
      enabler_active_admin |-> TRUE,
      adds_active_state |-> TRUE,
      adds_required_0x800c |-> TRUE,
      all_leaves_advertise_0x800c |-> TRUE,
      remove_targets_0x800c |-> FALSE], [predates_component |-> TRUE,
      omits_component |-> TRUE,
      omits_required_0x800c |-> TRUE,
      enable_attempt |-> TRUE,
      enabler_active_admin |-> FALSE,
      adds_active_state |-> TRUE,
      adds_required_0x800c |-> TRUE,
      all_leaves_advertise_0x800c |-> TRUE,
      remove_targets_0x800c |-> FALSE], [predates_component |-> TRUE,
      omits_component |-> TRUE,
      omits_required_0x800c |-> TRUE,
      enable_attempt |-> FALSE,
      enabler_active_admin |-> FALSE,
      adds_active_state |-> FALSE,
      adds_required_0x800c |-> FALSE,
      all_leaves_advertise_0x800c |-> FALSE,
      remove_targets_0x800c |-> TRUE], [predates_component |-> TRUE,
      omits_component |-> FALSE,
      omits_required_0x800c |-> TRUE,
      enable_attempt |-> FALSE,
      enabler_active_admin |-> FALSE,
      adds_active_state |-> FALSE,
      adds_required_0x800c |-> FALSE,
      all_leaves_advertise_0x800c |-> FALSE,
      remove_targets_0x800c |-> FALSE], [predates_component |-> FALSE,
      omits_component |-> FALSE,
      omits_required_0x800c |-> TRUE,
      enable_attempt |-> FALSE,
      enabler_active_admin |-> FALSE,
      adds_active_state |-> FALSE,
      adds_required_0x800c |-> FALSE,
      all_leaves_advertise_0x800c |-> FALSE,
      remove_targets_0x800c |-> FALSE], [predates_component |-> FALSE,
      omits_component |-> FALSE,
      omits_required_0x800c |-> FALSE,
      enable_attempt |-> FALSE,
      enabler_active_admin |-> FALSE,
      adds_active_state |-> FALSE,
      adds_required_0x800c |-> FALSE,
      all_leaves_advertise_0x800c |-> FALSE,
      remove_targets_0x800c |-> FALSE], [predates_component |-> TRUE,
      omits_component |-> TRUE,
      omits_required_0x800c |-> TRUE,
      enable_attempt |-> TRUE,
      enabler_active_admin |-> TRUE,
      adds_active_state |-> TRUE,
      adds_required_0x800c |-> TRUE,
      all_leaves_advertise_0x800c |-> FALSE,
      remove_targets_0x800c |-> FALSE], [predates_component |-> TRUE,
      omits_component |-> TRUE,
      omits_required_0x800c |-> TRUE,
      enable_attempt |-> TRUE,
      enabler_active_admin |-> TRUE,
      adds_active_state |-> FALSE,
      adds_required_0x800c |-> TRUE,
      all_leaves_advertise_0x800c |-> TRUE,
      remove_targets_0x800c |-> FALSE]
  >>

(*
  @type: (({ target_location: Str, update_mechanism: Str }) => Bool);
*)
placementValidRule(x_412) ==
  IF x_412["update_mechanism"] = "app_data_update"
  THEN x_412["target_location"] = "groupcontext"
  ELSE TRUE

(*
  @type: (({ target_location: Str, update_mechanism: Str }) => Bool);
*)
placementReinterpretedRule(x_418) == FALSE

(*
  @type: (({ advertises_app_components: Bool, advertises_app_data_dictionary: Bool, advertises_app_data_update_proposal: Bool, is_current_profile_keypackage: Bool, is_new_group: Bool, lifecycle_state_active: Bool, requires_app_data_update_proposal: Bool, requires_lifecycle_0x800c: Bool, understands_app_components: Bool, understands_safe_aad: Bool }) => Bool);
*)
negotiationImplementationCompliantRule(x_439) ==
  ~(x_439["advertises_app_data_dictionary"])
    \/ ((x_439["understands_app_components"]
        /\ x_439["advertises_app_components"])
      /\ x_439["understands_safe_aad"])

(*
  @type: (({ advertises_app_components: Bool, advertises_app_data_dictionary: Bool, advertises_app_data_update_proposal: Bool, is_current_profile_keypackage: Bool, is_new_group: Bool, lifecycle_state_active: Bool, requires_app_data_update_proposal: Bool, requires_lifecycle_0x800c: Bool, understands_app_components: Bool, understands_safe_aad: Bool }) => Bool);
*)
negotiationKeyPackageCompliantRule(x_452) ==
  ~(x_452["is_current_profile_keypackage"])
    \/ x_452["advertises_app_data_update_proposal"]

(*
  @type: (({ advertises_app_components: Bool, advertises_app_data_dictionary: Bool, advertises_app_data_update_proposal: Bool, is_current_profile_keypackage: Bool, is_new_group: Bool, lifecycle_state_active: Bool, requires_app_data_update_proposal: Bool, requires_lifecycle_0x800c: Bool, understands_app_components: Bool, understands_safe_aad: Bool }) => Bool);
*)
negotiationNewGroupCompliantRule(x_473) ==
  ~(x_473["is_new_group"])
    \/ ((x_473["requires_app_data_update_proposal"]
        /\ x_473["requires_lifecycle_0x800c"])
      /\ x_473["lifecycle_state_active"])

(*
  @type: (({ advertises_unsupported_choice: Bool, drops_required_choice: Bool, drops_support: Bool, event_kind: Str, group_requires_component: Bool, leaf_stale: Bool, replacement_misses_supported_choice: Bool, replaces_stale_choice: Bool, stops_advertising_dropped_choice: Bool }) => Bool);
*)
supportAdvertisedUnsupportedRule(x_479) == FALSE

(*
  @type: (({ advertises_unsupported_choice: Bool, drops_required_choice: Bool, drops_support: Bool, event_kind: Str, group_requires_component: Bool, leaf_stale: Bool, replacement_misses_supported_choice: Bool, replaces_stale_choice: Bool, stops_advertising_dropped_choice: Bool }) => Bool);
*)
supportReplacementAllSupportedRule(x_485) == TRUE

(*
  @type: (({ advertises_unsupported_choice: Bool, drops_required_choice: Bool, drops_support: Bool, event_kind: Str, group_requires_component: Bool, leaf_stale: Bool, replacement_misses_supported_choice: Bool, replaces_stale_choice: Bool, stops_advertising_dropped_choice: Bool }) => Bool);
*)
supportDroppedRequiredRule(x_491) == FALSE

(*
  @type: (({ advertises_unsupported_choice: Bool, drops_required_choice: Bool, drops_support: Bool, event_kind: Str, group_requires_component: Bool, leaf_stale: Bool, replacement_misses_supported_choice: Bool, replaces_stale_choice: Bool, stops_advertising_dropped_choice: Bool }) => Bool);
*)
supportStopsAdvertisingDroppedRule(x_497) == TRUE

(*
  @type: (({ advertises_unsupported_choice: Bool, drops_required_choice: Bool, drops_support: Bool, event_kind: Str, group_requires_component: Bool, leaf_stale: Bool, replacement_misses_supported_choice: Bool, replaces_stale_choice: Bool, stops_advertising_dropped_choice: Bool }) => Bool);
*)
supportReplacesStaleRule(x_503) == TRUE

(*
  @type: (({ activate_without_request_choice: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, has_groupcontext_data: Bool, preexisting_opaque_entry: Bool, removes_opaque_entry_choice: Bool, required_status_affects_validation_selection: Bool, user_or_document_requests: Bool }) => Bool);
*)
activationOpaqueRemovedRule(x_509) == TRUE

(*
  @type: (({ activate_without_request_choice: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, has_groupcontext_data: Bool, preexisting_opaque_entry: Bool, removes_opaque_entry_choice: Bool, required_status_affects_validation_selection: Bool, user_or_document_requests: Bool }) => Bool);
*)
activationPermittedRule(x_517) == x_517["user_or_document_requests"]

(*
  @type: (({ activate_without_request_choice: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, has_groupcontext_data: Bool, preexisting_opaque_entry: Bool, removes_opaque_entry_choice: Bool, required_status_affects_validation_selection: Bool, user_or_document_requests: Bool }) => Bool);
*)
activationWithoutRequestRule(x_523) == FALSE

(*
  @type: (({ activate_without_request_choice: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, has_groupcontext_data: Bool, preexisting_opaque_entry: Bool, removes_opaque_entry_choice: Bool, required_status_affects_validation_selection: Bool, user_or_document_requests: Bool }) => Bool);
*)
activationPolicyCompliantRule(x_540) ==
  ~(x_540["required_status_affects_validation_selection"])
    \/ (x_540["document_forbids_removal"]
      /\ x_540["document_declares_deciding_state"])

(*
  @type: (({ admin_gated_component: Bool, allow_removal_choice: Bool, committer_active_admin: Bool, component_stays_required: Bool, inline_update: Bool, is_opaque_id: Bool, remove_required_component: Bool, sender_active_admin: Bool }) => Bool);
*)
commonAdminAuthorizedRule(x_572) ==
  IF x_572["is_opaque_id"]
  THEN x_572["sender_active_admin"] /\ x_572["committer_active_admin"]
  ELSE IF x_572["admin_gated_component"] /\ x_572["inline_update"]
  THEN x_572["sender_active_admin"] /\ x_572["committer_active_admin"]
  ELSE TRUE

(*
  @type: (({ admin_gated_component: Bool, allow_removal_choice: Bool, committer_active_admin: Bool, component_stays_required: Bool, inline_update: Bool, is_opaque_id: Bool, remove_required_component: Bool, sender_active_admin: Bool }) => Bool);
*)
commonRequiredRemovalAllowedRule(x_585) ==
  ~(x_585["remove_required_component"] /\ x_585["component_stays_required"])

(*
  @type: (({ defines_application_from_parent: Bool, diff_style: Bool, explicitly_documented: Bool, result_first_order: Int, result_second_order: Int }) => Bool);
*)
diffDocumentedValidRule(x_602) ==
  ~(x_602["diff_style"])
    \/ (x_602["explicitly_documented"]
      /\ x_602["defines_application_from_parent"])

(*
  @type: (({ defines_application_from_parent: Bool, diff_style: Bool, explicitly_documented: Bool, result_first_order: Int, result_second_order: Int }) => Bool);
*)
diffOrderIndependentRule(x_619) ==
  ~(x_619["diff_style"])
    \/ x_619["result_first_order"] = x_619["result_second_order"]

(*
  @type: (({ reads_local_storage_order: Bool, reads_local_ui: Bool, reads_random: Bool, reads_transport_state: Bool, reads_wall_clock: Bool }) => Bool);
*)
updateIndepForbiddenRule(x_643) ==
  (((x_643["reads_wall_clock"] \/ x_643["reads_transport_state"])
        \/ x_643["reads_random"])
      \/ x_643["reads_local_ui"])
    \/ x_643["reads_local_storage_order"]

(*
  @type: (({ form: Str, otherwise_valid: Bool, referenced_by_commit: Bool }) => Bool);
*)
updateFormAcceptedRule(x_679) ==
  IF x_679["form"] = "inline"
  THEN x_679["otherwise_valid"]
  ELSE IF x_679["form"] = "standalone_referenced"
  THEN x_679["otherwise_valid"] /\ x_679["referenced_by_commit"]
  ELSE FALSE

(*
  @type: (({ component_id: Str, component_required_now: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, owning_document_freezes_sequencing: Bool, removes_groupcontext_entry: Bool, required_status_affects_validation_selection: Bool, result_required_list_contains: Bool, same_commit_drops_required_and_removes: Bool }) => Bool);
*)
removalRequiredClearsListRule(x_697) ==
  ~(x_697["removes_groupcontext_entry"] /\ x_697["component_required_now"])
    \/ ~(x_697["result_required_list_contains"])

(*
  @type: (({ component_id: Str, component_required_now: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, owning_document_freezes_sequencing: Bool, removes_groupcontext_entry: Bool, required_status_affects_validation_selection: Bool, result_required_list_contains: Bool, same_commit_drops_required_and_removes: Bool }) => Bool);
*)
removalAtomicAllowedRule(x_710) ==
  ~(x_710["same_commit_drops_required_and_removes"]
    /\ x_710["owning_document_freezes_sequencing"])

(*
  @type: (({ component_id: Str, component_required_now: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, owning_document_freezes_sequencing: Bool, removes_groupcontext_entry: Bool, required_status_affects_validation_selection: Bool, result_required_list_contains: Bool, same_commit_drops_required_and_removes: Bool }) => Bool);
*)
removalPolicyCompliantRule(x_727) ==
  ~(x_727["required_status_affects_validation_selection"])
    \/ (x_727["document_forbids_removal"]
      /\ x_727["document_declares_deciding_state"])

(*
  @type: (({ component_id: Str, component_required_now: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, owning_document_freezes_sequencing: Bool, removes_groupcontext_entry: Bool, required_status_affects_validation_selection: Bool, result_required_list_contains: Bool, same_commit_drops_required_and_removes: Bool }) => Bool);
*)
removalSpecial0x0001RejectedRule(x_741) ==
  x_741["component_id"] = "0x0001" /\ x_741["removes_groupcontext_entry"]

(*
  @type: (({ installed_features: Int, path: Str, producer_client: Int, state_digest: Int, trust_decision: Int, use_local_context_choice: Bool }) => Int);
*)
checkAgreementOutcomeRule(x_753) == x_753["state_digest"] * 3 + 1

(*
  @type: (({ installed_features: Int, path: Str, producer_client: Int, state_digest: Int, trust_decision: Int, use_local_context_choice: Bool }) => Bool);
*)
checkAgreementContextIndependentRule(x_759) == TRUE

(*
  @type: (({ component_id: Str, empty_entry: Bool, location: Str, nonempty_entry: Bool, operation: Str, payload_components_list_valid: Bool }) => Bool);
*)
specialForbiddenRequirementRule(x_811) ==
  x_811["operation"] = "requirement"
    /\ ((((((x_811["component_id"] = "0x0000"
                \/ x_811["component_id"] = "0x0003")
              \/ x_811["component_id"] = "0x0005")
            \/ x_811["component_id"] = "0x800a")
          \/ x_811["component_id"] = "0x0004")
        \/ x_811["component_id"] = "0x8013")
      \/ x_811["component_id"] = "0x8014")

(*
  @type: (({ component_id: Str, empty_entry: Bool, location: Str, nonempty_entry: Bool, operation: Str, payload_components_list_valid: Bool }) => Bool);
*)
specialComponentsListRequiredRule(x_981) ==
  (x_981["component_id"] = "0x0001" /\ x_981["location"] = "groupcontext")
    /\ (x_981["operation"] = "entry_value" \/ x_981["operation"] = "update")

(*
  @type: (({ component_id: Str, contents_mismatch_advert: Bool, is_new_optional_component: Bool, local_refusal_choice: Bool, opaque_entry_absent: Bool, opaque_entry_present: Bool, opaque_rule_preserved_choice: Bool, other_validation_failure: Bool, parsed_or_normalized_choice: Bool, placement_mismatch: Bool, rewrite_attempt: Bool, transition_otherwise_valid: Bool, unrequired: Bool }) => Bool);
*)
opaqueRuleAppliedRule(x_998) ==
  IF x_998["is_new_optional_component"] /\ x_998["unrequired"]
  THEN TRUE
  ELSE x_998["opaque_rule_preserved_choice"]

VARIABLE
  (*
    @type: { activation_events: Seq({ activated_without_request: Bool, activation_permitted: Bool, component_policy_compliant: Bool, input: { activate_without_request_choice: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, has_groupcontext_data: Bool, preexisting_opaque_entry: Bool, removes_opaque_entry_choice: Bool, required_status_affects_validation_selection: Bool, user_or_document_requests: Bool }, opaque_entry_removed: Bool }), admin_gate_events: Seq({ authorized: Bool, input: { account_devices_required_in_parent: Bool, action_kind: Str, committer_is_active_admin: Bool, committer_is_current_member: Bool, committer_is_leaving_member: Bool, same_account_own_credential: Bool, self_remove_sender_active_admin_source: Bool, sender_is_active_admin: Bool, target_other_leaf_same_account: Bool }, source_epoch_selfremove_valid: Bool }), admin_removal_events: Seq({ component_removal_valid: Bool, elevation_permitted: Bool, input: { admin_policy_present: Bool, admin_policy_required: Bool, appdataupdate_targets_admin_policy: Bool, elevation_attempt_choice: Bool, local_delete_or_abandon: Bool, new_group_created: Bool, requires_group_state_commit_choice: Bool, resulting_admin_list_equals_committer: Bool, scenario: Str, terminal_committer_active_admin: Bool }, local_delete_requires_commit: Bool, terminal_state_valid: Bool }), admin_selfremove_events: Seq({ admin_listed_at_selfremove: Bool, coupling_rule_applies: Bool, input: { admin_still_listed_at_commit: Bool, earlier_policy_update_removed_admin: Bool, self_remove_proposal: Bool, sender_active_admin_source_epoch: Bool }, proposal_invalid: Bool }), admin_state_events: Seq({ commit_valid: Bool, input: { admin_without_member_leaf: Bool, admins_count: Int, omits_component_required: Bool, re_serializes_bytes: Bool, removes_dictionary_entry: Bool, removes_last_leaf_without_policy_update: Bool }, state_valid: Bool }), admin_welcome_events: Seq({ input: { admin_policy_component_present: Bool, joined_state_requires_account_devices: Bool, otherwise_valid: Bool, signer_account_active_admin_joined: Bool, signer_account_is_receiver_own: Bool }, inviter_authorized: Bool, welcome_accepted: Bool }), check_agreement_events: Seq({ context_independent: Bool, input: { installed_features: Int, path: Str, producer_client: Int, state_digest: Int, trust_decision: Int, use_local_context_choice: Bool }, outcome: Int }), common_auth_events: Seq({ admin_authorized: Bool, input: { admin_gated_component: Bool, allow_removal_choice: Bool, committer_active_admin: Bool, component_stays_required: Bool, inline_update: Bool, is_opaque_id: Bool, remove_required_component: Bool, sender_active_admin: Bool }, required_removal_allowed: Bool }), conf_activation_events: Seq({ activation_accepted: Bool, input: { activation_attempt: Bool, every_leaf_advertises: Bool, proposal_removal_first: Bool, removal_included_in_commit: Bool, stray_groupcontext_entry: Bool, stray_unchanged_leaf_entry: Bool, subsequent_update_attempt: Bool }, subsequent_update_accepted: Bool }), conf_wrapkey_events: Seq({ add_accepted: Bool, bytes_used_as_key: Bool, candidate_accepted: Bool, input: { advertises_0x8014: Bool, candidate_otherwise_valid: Bool, stray_groupinfo_entry: Bool, supporting_inviter: Bool, welcome_otherwise_valid: Bool, wrap_key_one_byte_00: Bool }, welcome_accepted: Bool }), diff_rule_events: Seq({ documented_rule_valid: Bool, input: { defines_application_from_parent: Bool, diff_style: Bool, explicitly_documented: Bool, result_first_order: Int, result_second_order: Int }, order_independent: Bool }), lifecycle_component_events: Seq({ enable_commit_valid: Bool, input: { adds_active_state: Bool, adds_required_0x800c: Bool, all_leaves_advertise_0x800c: Bool, enable_attempt: Bool, enabler_active_admin: Bool, omits_component: Bool, omits_required_0x800c: Bool, predates_component: Bool, remove_targets_0x800c: Bool }, predating_group_valid: Bool, removal_valid: Bool }), negotiation_events: Seq({ implementation_compliant: Bool, input: { advertises_app_components: Bool, advertises_app_data_dictionary: Bool, advertises_app_data_update_proposal: Bool, is_current_profile_keypackage: Bool, is_new_group: Bool, lifecycle_state_active: Bool, requires_app_data_update_proposal: Bool, requires_lifecycle_0x800c: Bool, understands_app_components: Bool, understands_safe_aad: Bool }, keypackage_compliant: Bool, new_group_compliant: Bool }), opaque_handling_events: Seq({ bytes_preserved_exactly: Bool, input: { component_id: Str, contents_mismatch_advert: Bool, is_new_optional_component: Bool, local_refusal_choice: Bool, opaque_entry_absent: Bool, opaque_entry_present: Bool, opaque_rule_preserved_choice: Bool, other_validation_failure: Bool, parsed_or_normalized_choice: Bool, placement_mismatch: Bool, rewrite_attempt: Bool, transition_otherwise_valid: Bool, unrequired: Bool }, object_valid: Bool, opaque_rule_applied: Bool, transition_vetoed: Bool }), opaque_update_events: Seq({ dictionary_changed: Bool, entry_deleted: Bool, entry_value_after: Int, ephemeral_accepted: Bool, ephemeral_sent: Bool, input: { app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }, operation_succeeds: Bool, remove_failed_absent: Bool }), optional_use_events: Seq({ input: { optional_data_valid_under_owning_rules: Bool, use_requested: Bool, used_for_invitation_selection: Bool, used_for_key_transfer: Bool, used_for_pinning: Bool, validated_before_use_choice: Bool }, use_permitted: Bool, validated_before_use: Bool, verified_value_available: Bool }), placement_events: Seq({ input: { target_location: Str, update_mechanism: Str }, placement_valid: Bool, reinterpreted: Bool }), removal_rule_events: Seq({ atomic_same_commit_allowed: Bool, input: { component_id: Str, component_required_now: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, owning_document_freezes_sequencing: Bool, removes_groupcontext_entry: Bool, required_status_affects_validation_selection: Bool, result_required_list_contains: Bool, same_commit_drops_required_and_removes: Bool }, policy_compliant: Bool, required_state_removal_clears_required_list: Bool, special_0x0001_removal_rejected: Bool }), required_set_events: Seq({ includes_retired_in_new_group: Bool, input: { group_kind: Str, includes_retired_agent_text_stream: Bool, requires_admin_policy: Bool, requires_identity_proof_v2: Bool, requires_identity_proof_v3: Bool, requires_nostr_routing: Bool }, requirements_compliant: Bool }), special_id_events: Seq({ accepted: Bool, components_list_required: Bool, input: { component_id: Str, empty_entry: Bool, location: Str, nonempty_entry: Bool, operation: Str, payload_components_list_valid: Bool }, marks_last_resort: Bool }), support_events: Seq({ advertised_unsupported: Bool, dropped_required_support: Bool, input: { advertises_unsupported_choice: Bool, drops_required_choice: Bool, drops_support: Bool, event_kind: Str, group_requires_component: Bool, leaf_stale: Bool, replacement_misses_supported_choice: Bool, replaces_stale_choice: Bool, stops_advertising_dropped_choice: Bool }, replacement_advertises_all_supported: Bool, replaces_stale_leaf: Bool, stops_advertising_dropped: Bool }), update_form_events: Seq({ input: { form: Str, otherwise_valid: Bool, referenced_by_commit: Bool }, proposal_form_accepted: Bool }), update_indep_events: Seq({ forbidden_reader: Bool, input: { reads_local_storage_order: Bool, reads_local_ui: Bool, reads_random: Bool, reads_transport_state: Bool, reads_wall_clock: Bool }, reads_only_allowed_inputs: Bool }) };
  *)
  s

(*
  @type: (({ optional_data_valid_under_owning_rules: Bool, use_requested: Bool, used_for_invitation_selection: Bool, used_for_key_transfer: Bool, used_for_pinning: Bool, validated_before_use_choice: Bool }) => Bool);
*)
optionalUsePermittedRule(x_1048) ==
  (x_1048["use_requested"] /\ optionalValidatedBeforeUseRule(x_1048))
    /\ x_1048["optional_data_valid_under_owning_rules"]

(*
  @type: (({ app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }) => Bool);
*)
opaqueUpdateSucceedsRule(x_1112) ==
  opaqueUpdateBaseSuccessRule(x_1112) /\ opaqueUpdateAuthorizedRule(x_1112)

(*
  @type: (({ account_devices_required_in_parent: Bool, action_kind: Str, committer_is_active_admin: Bool, committer_is_current_member: Bool, committer_is_leaving_member: Bool, same_account_own_credential: Bool, self_remove_sender_active_admin_source: Bool, sender_is_active_admin: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
adminGateAuthorizedRule(x_1525) ==
  IF x_1525["action_kind"] = "standalone_admin_policy_proposal"
  THEN x_1525["sender_is_active_admin"]
  ELSE IF adminGateRequiresAdminRule(x_1525)
  THEN adminGateNonComponentAllowedRule(x_1525)
  ELSE IF x_1525["action_kind"] = "same_account_add"
    \/ x_1525["action_kind"] = "same_account_remove"
  THEN x_1525["committer_is_active_admin"]
    \/ adminGateSameAccountAllowedRule(x_1525)
  ELSE IF x_1525["action_kind"] = "self_remove_proposal"
  THEN ~(x_1525["self_remove_sender_active_admin_source"])
  ELSE IF x_1525["action_kind"] = "commit_self_remove"
  THEN x_1525["committer_is_current_member"]
    /\ ~(x_1525["committer_is_leaving_member"])
  ELSE FALSE

(*
  @type: (({ admin_policy_component_present: Bool, joined_state_requires_account_devices: Bool, otherwise_valid: Bool, signer_account_active_admin_joined: Bool, signer_account_is_receiver_own: Bool }) => Bool);
*)
adminWelcomeAcceptedRule(x_1565) ==
  x_1565["otherwise_valid"] /\ adminWelcomeAuthorizedRule(x_1565)

(*
  @type: (({ reads_local_storage_order: Bool, reads_local_ui: Bool, reads_random: Bool, reads_transport_state: Bool, reads_wall_clock: Bool }) => Bool);
*)
updateIndepAllowedRule(x_651) == ~(updateIndepForbiddenRule(x_651))

(*
  @type: (({ component_id: Str, empty_entry: Bool, location: Str, nonempty_entry: Bool, operation: Str, payload_components_list_valid: Bool }) => Bool);
*)
specialIdAcceptedRule(x_919) ==
  IF specialForbiddenRequirementRule(x_919)
  THEN FALSE
  ELSE IF (x_919["component_id"] = "0x0001"
      /\ x_919["location"] = "groupcontext")
    /\ x_919["operation"] = "removal"
  THEN FALSE
  ELSE IF (x_919["component_id"] = "0x0001"
      /\ x_919["location"] = "groupcontext")
    /\ (x_919["operation"] = "entry_value" \/ x_919["operation"] = "update")
  THEN x_919["payload_components_list_valid"]
  ELSE IF x_919["component_id"] = "0x0002" /\ x_919["location"] = "groupcontext"
  THEN FALSE
  ELSE IF (x_919["component_id"] = "0x0004" /\ x_919["location"] = "keypackage")
    /\ x_919["operation"] = "entry_value"
  THEN x_919["empty_entry"] /\ ~(x_919["nonempty_entry"])
  ELSE IF x_919["component_id"] = "0x0004" /\ x_919["location"] /= "keypackage"
  THEN TRUE
  ELSE TRUE

(*
  @type: (() => Bool);
*)
init ==
  s
      = [placement_events |-> <<>>,
        negotiation_events |-> <<>>,
        support_events |-> <<>>,
        activation_events |-> <<>>,
        common_auth_events |-> <<>>,
        diff_rule_events |-> <<>>,
        update_indep_events |-> <<>>,
        update_form_events |-> <<>>,
        removal_rule_events |-> <<>>,
        check_agreement_events |-> <<>>,
        special_id_events |-> <<>>,
        opaque_handling_events |-> <<>>,
        optional_use_events |-> <<>>,
        opaque_update_events |-> <<>>,
        conf_activation_events |-> <<>>,
        conf_wrapkey_events |-> <<>>,
        required_set_events |-> <<>>,
        admin_state_events |-> <<>>,
        admin_selfremove_events |-> <<>>,
        admin_gate_events |-> <<>>,
        admin_welcome_events |-> <<>>,
        admin_removal_events |-> <<>>,
        lifecycle_component_events |-> <<>>]

(*
  @type: (({ target_location: Str, update_mechanism: Str }) => Bool);
*)
attemptPlacement(x_4129) ==
  LET (*
    @type: (() => { input: { target_location: Str, update_mechanism: Str }, placement_valid: Bool, reinterpreted: Bool });
  *)
  ev ==
    [input |-> x_4129,
      placement_valid |-> placementValidRule(x_4129),
      reinterpreted |-> placementReinterpretedRule(x_4129)]
  IN
  s' := [ s EXCEPT !["placement_events"] = Append(s["placement_events"], (ev)) ]

(*
  @type: (({ advertises_app_components: Bool, advertises_app_data_dictionary: Bool, advertises_app_data_update_proposal: Bool, is_current_profile_keypackage: Bool, is_new_group: Bool, lifecycle_state_active: Bool, requires_app_data_update_proposal: Bool, requires_lifecycle_0x800c: Bool, understands_app_components: Bool, understands_safe_aad: Bool }) => Bool);
*)
attemptNegotiation(x_4160) ==
  LET (*
    @type: (() => { implementation_compliant: Bool, input: { advertises_app_components: Bool, advertises_app_data_dictionary: Bool, advertises_app_data_update_proposal: Bool, is_current_profile_keypackage: Bool, is_new_group: Bool, lifecycle_state_active: Bool, requires_app_data_update_proposal: Bool, requires_lifecycle_0x800c: Bool, understands_app_components: Bool, understands_safe_aad: Bool }, keypackage_compliant: Bool, new_group_compliant: Bool });
  *)
  ev ==
    [input |-> x_4160,
      implementation_compliant |->
        negotiationImplementationCompliantRule(x_4160),
      keypackage_compliant |-> negotiationKeyPackageCompliantRule(x_4160),
      new_group_compliant |-> negotiationNewGroupCompliantRule(x_4160)]
  IN
  s'
      := [
        s EXCEPT
          !["negotiation_events"] = Append(s["negotiation_events"], (ev))
      ]

(*
  @type: (({ advertises_unsupported_choice: Bool, drops_required_choice: Bool, drops_support: Bool, event_kind: Str, group_requires_component: Bool, leaf_stale: Bool, replacement_misses_supported_choice: Bool, replaces_stale_choice: Bool, stops_advertising_dropped_choice: Bool }) => Bool);
*)
attemptSupport(x_4197) ==
  LET (*
    @type: (() => { advertised_unsupported: Bool, dropped_required_support: Bool, input: { advertises_unsupported_choice: Bool, drops_required_choice: Bool, drops_support: Bool, event_kind: Str, group_requires_component: Bool, leaf_stale: Bool, replacement_misses_supported_choice: Bool, replaces_stale_choice: Bool, stops_advertising_dropped_choice: Bool }, replacement_advertises_all_supported: Bool, replaces_stale_leaf: Bool, stops_advertising_dropped: Bool });
  *)
  ev ==
    [input |-> x_4197,
      advertised_unsupported |-> supportAdvertisedUnsupportedRule(x_4197),
      replacement_advertises_all_supported |->
        supportReplacementAllSupportedRule(x_4197),
      dropped_required_support |-> supportDroppedRequiredRule(x_4197),
      stops_advertising_dropped |-> supportStopsAdvertisingDroppedRule(x_4197),
      replaces_stale_leaf |-> supportReplacesStaleRule(x_4197)]
  IN
  s' := [ s EXCEPT !["support_events"] = Append(s["support_events"], (ev)) ]

(*
  @type: (({ activate_without_request_choice: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, has_groupcontext_data: Bool, preexisting_opaque_entry: Bool, removes_opaque_entry_choice: Bool, required_status_affects_validation_selection: Bool, user_or_document_requests: Bool }) => Bool);
*)
attemptActivation(x_4231) ==
  LET (*
    @type: (() => { activated_without_request: Bool, activation_permitted: Bool, component_policy_compliant: Bool, input: { activate_without_request_choice: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, has_groupcontext_data: Bool, preexisting_opaque_entry: Bool, removes_opaque_entry_choice: Bool, required_status_affects_validation_selection: Bool, user_or_document_requests: Bool }, opaque_entry_removed: Bool });
  *)
  ev ==
    [input |-> x_4231,
      opaque_entry_removed |-> activationOpaqueRemovedRule(x_4231),
      activation_permitted |-> activationPermittedRule(x_4231),
      activated_without_request |-> activationWithoutRequestRule(x_4231),
      component_policy_compliant |-> activationPolicyCompliantRule(x_4231)]
  IN
  s'
      := [
        s EXCEPT
          !["activation_events"] = Append(s["activation_events"], (ev))
      ]

(*
  @type: (({ admin_gated_component: Bool, allow_removal_choice: Bool, committer_active_admin: Bool, component_stays_required: Bool, inline_update: Bool, is_opaque_id: Bool, remove_required_component: Bool, sender_active_admin: Bool }) => Bool);
*)
attemptCommonAuth(x_4259) ==
  LET (*
    @type: (() => { admin_authorized: Bool, input: { admin_gated_component: Bool, allow_removal_choice: Bool, committer_active_admin: Bool, component_stays_required: Bool, inline_update: Bool, is_opaque_id: Bool, remove_required_component: Bool, sender_active_admin: Bool }, required_removal_allowed: Bool });
  *)
  ev ==
    [input |-> x_4259,
      admin_authorized |-> commonAdminAuthorizedRule(x_4259),
      required_removal_allowed |-> commonRequiredRemovalAllowedRule(x_4259)]
  IN
  s'
      := [
        s EXCEPT
          !["common_auth_events"] = Append(s["common_auth_events"], (ev))
      ]

(*
  @type: (({ defines_application_from_parent: Bool, diff_style: Bool, explicitly_documented: Bool, result_first_order: Int, result_second_order: Int }) => Bool);
*)
attemptDiffRule(x_4287) ==
  LET (*
    @type: (() => { documented_rule_valid: Bool, input: { defines_application_from_parent: Bool, diff_style: Bool, explicitly_documented: Bool, result_first_order: Int, result_second_order: Int }, order_independent: Bool });
  *)
  ev ==
    [input |-> x_4287,
      documented_rule_valid |-> diffDocumentedValidRule(x_4287),
      order_independent |-> diffOrderIndependentRule(x_4287)]
  IN
  s' := [ s EXCEPT !["diff_rule_events"] = Append(s["diff_rule_events"], (ev)) ]

(*
  @type: (({ form: Str, otherwise_valid: Bool, referenced_by_commit: Bool }) => Bool);
*)
attemptUpdateForm(x_4340) ==
  LET (*
    @type: (() => { input: { form: Str, otherwise_valid: Bool, referenced_by_commit: Bool }, proposal_form_accepted: Bool });
  *)
  ev ==
    [input |-> x_4340,
      proposal_form_accepted |-> updateFormAcceptedRule(x_4340)]
  IN
  s'
      := [
        s EXCEPT
          !["update_form_events"] = Append(s["update_form_events"], (ev))
      ]

(*
  @type: (({ component_id: Str, component_required_now: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, owning_document_freezes_sequencing: Bool, removes_groupcontext_entry: Bool, required_status_affects_validation_selection: Bool, result_required_list_contains: Bool, same_commit_drops_required_and_removes: Bool }) => Bool);
*)
attemptRemovalRule(x_4374) ==
  LET (*
    @type: (() => { atomic_same_commit_allowed: Bool, input: { component_id: Str, component_required_now: Bool, document_declares_deciding_state: Bool, document_forbids_removal: Bool, owning_document_freezes_sequencing: Bool, removes_groupcontext_entry: Bool, required_status_affects_validation_selection: Bool, result_required_list_contains: Bool, same_commit_drops_required_and_removes: Bool }, policy_compliant: Bool, required_state_removal_clears_required_list: Bool, special_0x0001_removal_rejected: Bool });
  *)
  ev ==
    [input |-> x_4374,
      required_state_removal_clears_required_list |->
        removalRequiredClearsListRule(x_4374),
      atomic_same_commit_allowed |-> removalAtomicAllowedRule(x_4374),
      policy_compliant |-> removalPolicyCompliantRule(x_4374),
      special_0x0001_removal_rejected |->
        removalSpecial0x0001RejectedRule(x_4374)]
  IN
  s'
      := [
        s EXCEPT
          !["removal_rule_events"] = Append(s["removal_rule_events"], (ev))
      ]

(*
  @type: (({ installed_features: Int, path: Str, producer_client: Int, state_digest: Int, trust_decision: Int, use_local_context_choice: Bool }) => Bool);
*)
attemptCheckAgreement(x_4402) ==
  LET (*
    @type: (() => { context_independent: Bool, input: { installed_features: Int, path: Str, producer_client: Int, state_digest: Int, trust_decision: Int, use_local_context_choice: Bool }, outcome: Int });
  *)
  ev ==
    [input |-> x_4402,
      outcome |-> checkAgreementOutcomeRule(x_4402),
      context_independent |-> checkAgreementContextIndependentRule(x_4402)]
  IN
  s'
      := [
        s EXCEPT
          !["check_agreement_events"] =
            Append(s["check_agreement_events"], (ev))
      ]

(*
  @type: (({ component_id: Str, contents_mismatch_advert: Bool, is_new_optional_component: Bool, local_refusal_choice: Bool, opaque_entry_absent: Bool, opaque_entry_present: Bool, opaque_rule_preserved_choice: Bool, other_validation_failure: Bool, parsed_or_normalized_choice: Bool, placement_mismatch: Bool, rewrite_attempt: Bool, transition_otherwise_valid: Bool, unrequired: Bool }) => Bool);
*)
attemptOpaqueHandling(x_4467) ==
  LET (*
    @type: (() => { bytes_preserved_exactly: Bool, input: { component_id: Str, contents_mismatch_advert: Bool, is_new_optional_component: Bool, local_refusal_choice: Bool, opaque_entry_absent: Bool, opaque_entry_present: Bool, opaque_rule_preserved_choice: Bool, other_validation_failure: Bool, parsed_or_normalized_choice: Bool, placement_mismatch: Bool, rewrite_attempt: Bool, transition_otherwise_valid: Bool, unrequired: Bool }, object_valid: Bool, opaque_rule_applied: Bool, transition_vetoed: Bool });
  *)
  ev ==
    [input |-> x_4467,
      opaque_rule_applied |-> opaqueRuleAppliedRule(x_4467),
      object_valid |-> opaqueObjectValidRule(x_4467),
      bytes_preserved_exactly |-> opaqueBytesPreservedRule(x_4467),
      transition_vetoed |-> opaqueTransitionVetoedRule(x_4467)]
  IN
  s'
      := [
        s EXCEPT
          !["opaque_handling_events"] =
            Append(s["opaque_handling_events"], (ev))
      ]

(*
  @type: (({ activation_attempt: Bool, every_leaf_advertises: Bool, proposal_removal_first: Bool, removal_included_in_commit: Bool, stray_groupcontext_entry: Bool, stray_unchanged_leaf_entry: Bool, subsequent_update_attempt: Bool }) => Bool);
*)
attemptConfActivation(x_4569) ==
  LET (*
    @type: (() => { activation_accepted: Bool, input: { activation_attempt: Bool, every_leaf_advertises: Bool, proposal_removal_first: Bool, removal_included_in_commit: Bool, stray_groupcontext_entry: Bool, stray_unchanged_leaf_entry: Bool, subsequent_update_attempt: Bool }, subsequent_update_accepted: Bool });
  *)
  ev ==
    [input |-> x_4569,
      activation_accepted |-> confActivationAcceptedRule(x_4569),
      subsequent_update_accepted |->
        confActivationSubsequentUpdateAcceptedRule(x_4569)]
  IN
  s'
      := [
        s EXCEPT
          !["conf_activation_events"] =
            Append(s["conf_activation_events"], (ev))
      ]

(*
  @type: (({ advertises_0x8014: Bool, candidate_otherwise_valid: Bool, stray_groupinfo_entry: Bool, supporting_inviter: Bool, welcome_otherwise_valid: Bool, wrap_key_one_byte_00: Bool }) => Bool);
*)
attemptConfWrapKey(x_4603) ==
  LET (*
    @type: (() => { add_accepted: Bool, bytes_used_as_key: Bool, candidate_accepted: Bool, input: { advertises_0x8014: Bool, candidate_otherwise_valid: Bool, stray_groupinfo_entry: Bool, supporting_inviter: Bool, welcome_otherwise_valid: Bool, wrap_key_one_byte_00: Bool }, welcome_accepted: Bool });
  *)
  ev ==
    [input |-> x_4603,
      candidate_accepted |-> confWrapKeyCandidateAcceptedRule(x_4603),
      add_accepted |-> confWrapKeyAddAcceptedRule(x_4603),
      welcome_accepted |-> confWrapKeyWelcomeAcceptedRule(x_4603),
      bytes_used_as_key |-> confWrapKeyBytesUsedAsKeyRule(x_4603)]
  IN
  s'
      := [
        s EXCEPT
          !["conf_wrapkey_events"] = Append(s["conf_wrapkey_events"], (ev))
      ]

(*
  @type: (({ group_kind: Str, includes_retired_agent_text_stream: Bool, requires_admin_policy: Bool, requires_identity_proof_v2: Bool, requires_identity_proof_v3: Bool, requires_nostr_routing: Bool }) => Bool);
*)
attemptRequiredSet(x_4631) ==
  LET (*
    @type: (() => { includes_retired_in_new_group: Bool, input: { group_kind: Str, includes_retired_agent_text_stream: Bool, requires_admin_policy: Bool, requires_identity_proof_v2: Bool, requires_identity_proof_v3: Bool, requires_nostr_routing: Bool }, requirements_compliant: Bool });
  *)
  ev ==
    [input |-> x_4631,
      requirements_compliant |-> requiredSetCompliantRule(x_4631),
      includes_retired_in_new_group |->
        requiredSetIncludesRetiredInNewRule(x_4631)]
  IN
  s'
      := [
        s EXCEPT
          !["required_set_events"] = Append(s["required_set_events"], (ev))
      ]

(*
  @type: (({ admin_without_member_leaf: Bool, admins_count: Int, omits_component_required: Bool, re_serializes_bytes: Bool, removes_dictionary_entry: Bool, removes_last_leaf_without_policy_update: Bool }) => Bool);
*)
attemptAdminState(x_4659) ==
  LET (*
    @type: (() => { commit_valid: Bool, input: { admin_without_member_leaf: Bool, admins_count: Int, omits_component_required: Bool, re_serializes_bytes: Bool, removes_dictionary_entry: Bool, removes_last_leaf_without_policy_update: Bool }, state_valid: Bool });
  *)
  ev ==
    [input |-> x_4659,
      state_valid |-> adminStateValidRule(x_4659),
      commit_valid |-> adminCommitValidRule(x_4659)]
  IN
  s'
      := [
        s EXCEPT
          !["admin_state_events"] = Append(s["admin_state_events"], (ev))
      ]

(*
  @type: (({ admin_still_listed_at_commit: Bool, earlier_policy_update_removed_admin: Bool, self_remove_proposal: Bool, sender_active_admin_source_epoch: Bool }) => Bool);
*)
attemptAdminSelfRemove(x_4690) ==
  LET (*
    @type: (() => { admin_listed_at_selfremove: Bool, coupling_rule_applies: Bool, input: { admin_still_listed_at_commit: Bool, earlier_policy_update_removed_admin: Bool, self_remove_proposal: Bool, sender_active_admin_source_epoch: Bool }, proposal_invalid: Bool });
  *)
  ev ==
    [input |-> x_4690,
      proposal_invalid |-> adminSelfRemoveProposalInvalidRule(x_4690),
      admin_listed_at_selfremove |-> adminListedAtSelfRemoveRule(x_4690),
      coupling_rule_applies |-> adminSelfRemoveCouplingAppliesRule(x_4690)]
  IN
  s'
      := [
        s EXCEPT
          !["admin_selfremove_events"] =
            Append(s["admin_selfremove_events"], (ev))
      ]

(*
  @type: (({ admin_policy_present: Bool, admin_policy_required: Bool, appdataupdate_targets_admin_policy: Bool, elevation_attempt_choice: Bool, local_delete_or_abandon: Bool, new_group_created: Bool, requires_group_state_commit_choice: Bool, resulting_admin_list_equals_committer: Bool, scenario: Str, terminal_committer_active_admin: Bool }) => Bool);
*)
attemptAdminRemoval(x_4780) ==
  LET (*
    @type: (() => { component_removal_valid: Bool, elevation_permitted: Bool, input: { admin_policy_present: Bool, admin_policy_required: Bool, appdataupdate_targets_admin_policy: Bool, elevation_attempt_choice: Bool, local_delete_or_abandon: Bool, new_group_created: Bool, requires_group_state_commit_choice: Bool, resulting_admin_list_equals_committer: Bool, scenario: Str, terminal_committer_active_admin: Bool }, local_delete_requires_commit: Bool, terminal_state_valid: Bool });
  *)
  ev ==
    [input |-> x_4780,
      component_removal_valid |-> adminRemovalValidRule(x_4780),
      local_delete_requires_commit |->
        adminLocalDeleteRequiresCommitRule(x_4780),
      terminal_state_valid |-> adminTerminalStateValidRule(x_4780),
      elevation_permitted |-> adminElevationPermittedRule(x_4780)]
  IN
  s'
      := [
        s EXCEPT
          !["admin_removal_events"] = Append(s["admin_removal_events"], (ev))
      ]

(*
  @type: (({ adds_active_state: Bool, adds_required_0x800c: Bool, all_leaves_advertise_0x800c: Bool, enable_attempt: Bool, enabler_active_admin: Bool, omits_component: Bool, omits_required_0x800c: Bool, predates_component: Bool, remove_targets_0x800c: Bool }) => Bool);
*)
attemptLifecycleComponent(x_4811) ==
  LET (*
    @type: (() => { enable_commit_valid: Bool, input: { adds_active_state: Bool, adds_required_0x800c: Bool, all_leaves_advertise_0x800c: Bool, enable_attempt: Bool, enabler_active_admin: Bool, omits_component: Bool, omits_required_0x800c: Bool, predates_component: Bool, remove_targets_0x800c: Bool }, predating_group_valid: Bool, removal_valid: Bool });
  *)
  ev ==
    [input |-> x_4811,
      predating_group_valid |-> lifecyclePredatingValidRule(x_4811),
      enable_commit_valid |-> lifecycleEnableValidRule(x_4811),
      removal_valid |-> lifecycleRemovalValidRule(x_4811)]
  IN
  s'
      := [
        s EXCEPT
          !["lifecycle_component_events"] =
            Append(s["lifecycle_component_events"], (ev))
      ]

(*
  @type: (({ component_id: Str, empty_entry: Bool, location: Str, nonempty_entry: Bool, operation: Str, payload_components_list_valid: Bool }) => Bool);
*)
specialMarksLastResortRule(x_953) ==
  ((((x_953["component_id"] = "0x0004" /\ x_953["location"] = "keypackage")
          /\ x_953["operation"] = "entry_value")
        /\ x_953["empty_entry"])
      /\ ~(x_953["nonempty_entry"]))
    /\ specialIdAcceptedRule(x_953)

(*
  @type: (({ reads_local_storage_order: Bool, reads_local_ui: Bool, reads_random: Bool, reads_transport_state: Bool, reads_wall_clock: Bool }) => Bool);
*)
attemptUpdateIndep(x_4315) ==
  LET (*
    @type: (() => { forbidden_reader: Bool, input: { reads_local_storage_order: Bool, reads_local_ui: Bool, reads_random: Bool, reads_transport_state: Bool, reads_wall_clock: Bool }, reads_only_allowed_inputs: Bool });
  *)
  ev ==
    [input |-> x_4315,
      reads_only_allowed_inputs |-> updateIndepAllowedRule(x_4315),
      forbidden_reader |-> updateIndepForbiddenRule(x_4315)]
  IN
  s'
      := [
        s EXCEPT
          !["update_indep_events"] = Append(s["update_indep_events"], (ev))
      ]

(*
  @type: (({ optional_data_valid_under_owning_rules: Bool, use_requested: Bool, used_for_invitation_selection: Bool, used_for_key_transfer: Bool, used_for_pinning: Bool, validated_before_use_choice: Bool }) => Bool);
*)
attemptOptionalUse(x_4498) ==
  LET (*
    @type: (() => { input: { optional_data_valid_under_owning_rules: Bool, use_requested: Bool, used_for_invitation_selection: Bool, used_for_key_transfer: Bool, used_for_pinning: Bool, validated_before_use_choice: Bool }, use_permitted: Bool, validated_before_use: Bool, verified_value_available: Bool });
  *)
  ev ==
    [input |-> x_4498,
      validated_before_use |-> optionalValidatedBeforeUseRule(x_4498),
      use_permitted |-> optionalUsePermittedRule(x_4498),
      verified_value_available |-> optionalVerifiedValueAvailableRule(x_4498)]
  IN
  s'
      := [
        s EXCEPT
          !["optional_use_events"] = Append(s["optional_use_events"], (ev))
      ]

(*
  @type: (({ app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }) => Bool);
*)
attemptOpaqueUpdate(x_4541) ==
  LET (*
    @type: (() => { dictionary_changed: Bool, entry_deleted: Bool, entry_value_after: Int, ephemeral_accepted: Bool, ephemeral_sent: Bool, input: { app_data_update_required: Bool, committer_active_admin: Bool, dictionary_change_attempt: Bool, entry_present: Bool, existing_value: Int, operation: Str, operations_same_id: Int, proposal_sender_active_admin: Bool, referenced_by_admin: Bool, supplied_value: Int }, operation_succeeds: Bool, remove_failed_absent: Bool });
  *)
  ev ==
    [input |-> x_4541,
      operation_succeeds |-> opaqueUpdateSucceedsRule(x_4541),
      remove_failed_absent |-> opaqueUpdateRemoveFailedRule(x_4541),
      dictionary_changed |-> opaqueUpdateDictionaryChangedRule(x_4541),
      entry_deleted |-> opaqueUpdateEntryDeletedRule(x_4541),
      entry_value_after |-> opaqueUpdateEntryValueAfterRule(x_4541),
      ephemeral_accepted |-> opaqueUpdateEphemeralAcceptedRule(x_4541),
      ephemeral_sent |-> opaqueUpdateEphemeralSentRule(x_4541)]
  IN
  s'
      := [
        s EXCEPT
          !["opaque_update_events"] = Append(s["opaque_update_events"], (ev))
      ]

(*
  @type: (({ account_devices_required_in_parent: Bool, action_kind: Str, committer_is_active_admin: Bool, committer_is_current_member: Bool, committer_is_leaving_member: Bool, same_account_own_credential: Bool, self_remove_sender_active_admin_source: Bool, sender_is_active_admin: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
attemptAdminGate(x_4718) ==
  LET (*
    @type: (() => { authorized: Bool, input: { account_devices_required_in_parent: Bool, action_kind: Str, committer_is_active_admin: Bool, committer_is_current_member: Bool, committer_is_leaving_member: Bool, same_account_own_credential: Bool, self_remove_sender_active_admin_source: Bool, sender_is_active_admin: Bool, target_other_leaf_same_account: Bool }, source_epoch_selfremove_valid: Bool });
  *)
  ev ==
    [input |-> x_4718,
      authorized |-> adminGateAuthorizedRule(x_4718),
      source_epoch_selfremove_valid |->
        adminGateSelfRemoveSourceValidRule(x_4718)]
  IN
  s'
      := [
        s EXCEPT
          !["admin_gate_events"] = Append(s["admin_gate_events"], (ev))
      ]

(*
  @type: (({ admin_policy_component_present: Bool, joined_state_requires_account_devices: Bool, otherwise_valid: Bool, signer_account_active_admin_joined: Bool, signer_account_is_receiver_own: Bool }) => Bool);
*)
attemptAdminWelcome(x_4746) ==
  LET (*
    @type: (() => { input: { admin_policy_component_present: Bool, joined_state_requires_account_devices: Bool, otherwise_valid: Bool, signer_account_active_admin_joined: Bool, signer_account_is_receiver_own: Bool }, inviter_authorized: Bool, welcome_accepted: Bool });
  *)
  ev ==
    [input |-> x_4746,
      inviter_authorized |-> adminWelcomeAuthorizedRule(x_4746),
      welcome_accepted |-> adminWelcomeAcceptedRule(x_4746)]
  IN
  s'
      := [
        s EXCEPT
          !["admin_welcome_events"] = Append(s["admin_welcome_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomPlacement ==
  \E i \in 0 .. Len((PlacementChoices)) - 1:
    attemptPlacement((PlacementChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomNegotiation ==
  \E i \in 0 .. Len((NegotiationChoices)) - 1:
    attemptNegotiation((NegotiationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSupport ==
  \E i \in 0 .. Len((SupportChoices)) - 1:
    attemptSupport((SupportChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomActivation ==
  \E i \in 0 .. Len((ActivationChoices)) - 1:
    attemptActivation((ActivationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomCommonAuth ==
  \E i \in 0 .. Len((CommonAuthChoices)) - 1:
    attemptCommonAuth((CommonAuthChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomDiffRule ==
  \E i \in 0 .. Len((DiffRuleChoices)) - 1:
    attemptDiffRule((DiffRuleChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomUpdateForm ==
  \E i \in 0 .. Len((UpdateFormChoices)) - 1:
    attemptUpdateForm((UpdateFormChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRemovalRule ==
  \E i \in 0 .. Len((RemovalRuleChoices)) - 1:
    attemptRemovalRule((RemovalRuleChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomCheckAgreement ==
  \E i \in 0 .. Len((CheckAgreementChoices)) - 1:
    attemptCheckAgreement((CheckAgreementChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomOpaqueHandling ==
  \E i \in 0 .. Len((OpaqueHandlingChoices)) - 1:
    attemptOpaqueHandling((OpaqueHandlingChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomConfActivation ==
  \E i \in 0 .. Len((ConfActivationChoices)) - 1:
    attemptConfActivation((ConfActivationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomConfWrapKey ==
  \E i \in 0 .. Len((ConfWrapKeyChoices)) - 1:
    attemptConfWrapKey((ConfWrapKeyChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRequiredSet ==
  \E i \in 0 .. Len((RequiredSetChoices)) - 1:
    attemptRequiredSet((RequiredSetChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomAdminState ==
  \E i \in 0 .. Len((AdminStateChoices)) - 1:
    attemptAdminState((AdminStateChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomAdminSelfRemove ==
  \E i \in 0 .. Len((AdminSelfRemoveChoices)) - 1:
    attemptAdminSelfRemove((AdminSelfRemoveChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomAdminRemoval ==
  \E i \in 0 .. Len((AdminRemovalChoices)) - 1:
    attemptAdminRemoval((AdminRemovalChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomLifecycleComponent ==
  \E i \in 0 .. Len((LifecycleComponentChoices)) - 1:
    attemptLifecycleComponent((LifecycleComponentChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ component_id: Str, empty_entry: Bool, location: Str, nonempty_entry: Bool, operation: Str, payload_components_list_valid: Bool }) => Bool);
*)
attemptSpecialId(x_4433) ==
  LET (*
    @type: (() => { accepted: Bool, components_list_required: Bool, input: { component_id: Str, empty_entry: Bool, location: Str, nonempty_entry: Bool, operation: Str, payload_components_list_valid: Bool }, marks_last_resort: Bool });
  *)
  ev ==
    [input |-> x_4433,
      accepted |-> specialIdAcceptedRule(x_4433),
      marks_last_resort |-> specialMarksLastResortRule(x_4433),
      components_list_required |-> specialComponentsListRequiredRule(x_4433)]
  IN
  s'
      := [
        s EXCEPT
          !["special_id_events"] = Append(s["special_id_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomUpdateIndep ==
  \E i \in 0 .. Len((UpdateIndepChoices)) - 1:
    attemptUpdateIndep((UpdateIndepChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomOptionalUse ==
  \E i \in 0 .. Len((OptionalUseChoices)) - 1:
    attemptOptionalUse((OptionalUseChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomOpaqueUpdate ==
  \E i \in 0 .. Len((OpaqueUpdateChoices)) - 1:
    attemptOpaqueUpdate((OpaqueUpdateChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomAdminGate ==
  \E i \in 0 .. Len((AdminGateChoices)) - 1:
    attemptAdminGate((AdminGateChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomAdminWelcome ==
  \E i \in 0 .. Len((AdminWelcomeChoices)) - 1:
    attemptAdminWelcome((AdminWelcomeChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSpecialId ==
  \E i \in 0 .. Len((SpecialIdChoices)) - 1:
    attemptSpecialId((SpecialIdChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomPlacement
    \/ randomNegotiation
    \/ randomSupport
    \/ randomActivation
    \/ randomCommonAuth
    \/ randomDiffRule
    \/ randomUpdateIndep
    \/ randomUpdateForm
    \/ randomRemovalRule
    \/ randomCheckAgreement
    \/ randomSpecialId
    \/ randomOpaqueHandling
    \/ randomOptionalUse
    \/ randomOpaqueUpdate
    \/ randomConfActivation
    \/ randomConfWrapKey
    \/ randomRequiredSet
    \/ randomAdminState
    \/ randomAdminSelfRemove
    \/ randomAdminGate
    \/ randomAdminWelcome
    \/ randomAdminRemoval
    \/ randomLifecycleComponent

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
