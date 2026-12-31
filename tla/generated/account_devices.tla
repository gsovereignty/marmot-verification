---------------------------- MODULE account_devices ----------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Int);
*)
ADMaxLeavesPerAccount == 20

(*
  @type: (() => Seq({ added_keypackage_has_800d_entry: Bool, adds_keypackage: Bool, groupinfo_has_800d_entry: Bool, has_app_data_update_targeting_800d: Bool, is_commit: Bool, is_welcome: Bool, location: Str, parent_requires_component: Bool, receiver_group_requires_component: Bool, result_has_groupcontext_entry: Bool, result_has_leafnode_entry: Bool, resulting_requires_component: Bool, role: Str, writes_dictionary_entry: Bool, writes_ephemeral_or_safeaad: Bool }));
*)
DataChoices ==
  <<
    [role |-> "producer",
      location |-> "groupcontext",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> FALSE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> FALSE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "producer",
      location |-> "groupcontext",
      writes_dictionary_entry |-> TRUE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> FALSE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> FALSE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "producer",
      location |-> "leafnode",
      writes_dictionary_entry |-> TRUE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> FALSE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> FALSE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "producer",
      location |-> "keypackage",
      writes_dictionary_entry |-> TRUE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> FALSE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> FALSE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "producer",
      location |-> "groupinfo",
      writes_dictionary_entry |-> TRUE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> FALSE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> FALSE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "producer",
      location |-> "app_ephemeral",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> TRUE,
      receiver_group_requires_component |-> FALSE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> FALSE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "producer",
      location |-> "safe_aad",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> TRUE,
      receiver_group_requires_component |-> FALSE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> FALSE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "receiver",
      location |-> "leafnode",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> TRUE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> FALSE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "receiver",
      location |-> "groupinfo",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> FALSE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> FALSE,
      is_welcome |-> TRUE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> TRUE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "receiver",
      location |-> "groupcontext",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> TRUE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> FALSE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "receiver",
      location |-> "groupcontext",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> TRUE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> TRUE,
      is_commit |-> TRUE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> TRUE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "receiver",
      location |-> "leafnode",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> TRUE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> TRUE,
      is_commit |-> TRUE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> TRUE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "receiver",
      location |-> "keypackage",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> TRUE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> TRUE,
      is_commit |-> TRUE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> TRUE,
      added_keypackage_has_800d_entry |-> TRUE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "receiver",
      location |-> "groupcontext",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> FALSE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> TRUE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> TRUE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "receiver",
      location |-> "groupinfo",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> TRUE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> TRUE,
      is_commit |-> FALSE,
      is_welcome |-> TRUE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> TRUE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "receiver",
      location |-> "groupinfo",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> FALSE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> FALSE,
      is_welcome |-> TRUE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> TRUE,
      has_app_data_update_targeting_800d |-> FALSE], [role |-> "receiver",
      location |-> "groupcontext",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> TRUE,
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      is_commit |-> TRUE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> TRUE], [role |-> "receiver",
      location |-> "groupcontext",
      writes_dictionary_entry |-> FALSE,
      writes_ephemeral_or_safeaad |-> FALSE,
      receiver_group_requires_component |-> FALSE,
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> FALSE,
      is_commit |-> TRUE,
      is_welcome |-> FALSE,
      result_has_groupcontext_entry |-> FALSE,
      result_has_leafnode_entry |-> FALSE,
      adds_keypackage |-> FALSE,
      added_keypackage_has_800d_entry |-> FALSE,
      groupinfo_has_800d_entry |-> FALSE,
      has_app_data_update_targeting_800d |-> TRUE]
  >>

(*
  @type: (() => Seq({ committer_is_active_admin: Bool, committer_is_current_member: Bool, contains_any_other_proposal: Bool, contains_app_data_update: Bool, contains_groupcontext_extensions: Bool, contains_self_remove: Bool, contains_update: Bool, credential_identity_matches_committer: Bool, has_same_account_operation: Bool, keypackage_advertises_required_capabilities: Bool, operation_kind: Str, other_operations_authorized_for_committer: Bool, parent_requires_component: Bool, proposal_carried_by_value: Bool, references_proposal_ref: Bool, resulting_requires_component: Bool, target_other_leaf_same_account: Bool }));
*)
SameAccountChoices ==
  <<
    [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "remove",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> TRUE,
      other_operations_authorized_for_committer |-> TRUE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> TRUE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> TRUE,
      other_operations_authorized_for_committer |-> TRUE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "remove",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> TRUE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> TRUE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> TRUE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> TRUE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> TRUE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> TRUE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> TRUE], [operation_kind |-> "add",
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> FALSE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> TRUE,
      other_operations_authorized_for_committer |-> TRUE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> FALSE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> FALSE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "remove",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> FALSE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> FALSE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE], [operation_kind |-> "add",
      parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      other_operations_authorized_for_committer |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> FALSE,
      target_other_leaf_same_account |-> TRUE,
      proposal_carried_by_value |-> TRUE,
      keypackage_advertises_required_capabilities |-> TRUE,
      has_same_account_operation |-> TRUE,
      contains_app_data_update |-> FALSE,
      contains_groupcontext_extensions |-> FALSE,
      contains_update |-> FALSE,
      contains_self_remove |-> FALSE,
      contains_any_other_proposal |-> FALSE,
      references_proposal_ref |-> FALSE]
  >>

(*
  @type: (() => Seq({ all_current_leaves_advertise_component: Bool, committer_is_active_admin: Bool, is_activation_commit: Bool, is_same_account_commit: Bool, max_account_leaf_count: Int, resulting_requires_component: Bool }));
*)
ResultStateChoices ==
  <<
    [resulting_requires_component |-> TRUE,
      all_current_leaves_advertise_component |-> TRUE,
      max_account_leaf_count |-> 2,
      committer_is_active_admin |-> FALSE,
      is_same_account_commit |-> FALSE,
      is_activation_commit |-> FALSE], [resulting_requires_component |-> TRUE,
      all_current_leaves_advertise_component |-> FALSE,
      max_account_leaf_count |-> 2,
      committer_is_active_admin |-> FALSE,
      is_same_account_commit |-> FALSE,
      is_activation_commit |-> FALSE], [resulting_requires_component |-> TRUE,
      all_current_leaves_advertise_component |-> TRUE,
      max_account_leaf_count |-> 20,
      committer_is_active_admin |-> TRUE,
      is_same_account_commit |-> FALSE,
      is_activation_commit |-> TRUE], [resulting_requires_component |-> TRUE,
      all_current_leaves_advertise_component |-> TRUE,
      max_account_leaf_count |-> 21,
      committer_is_active_admin |-> FALSE,
      is_same_account_commit |-> FALSE,
      is_activation_commit |-> FALSE], [resulting_requires_component |-> TRUE,
      all_current_leaves_advertise_component |-> TRUE,
      max_account_leaf_count |-> 21,
      committer_is_active_admin |-> FALSE,
      is_same_account_commit |-> TRUE,
      is_activation_commit |-> FALSE], [resulting_requires_component |-> TRUE,
      all_current_leaves_advertise_component |-> TRUE,
      max_account_leaf_count |-> 21,
      committer_is_active_admin |-> TRUE,
      is_same_account_commit |-> FALSE,
      is_activation_commit |-> TRUE], [resulting_requires_component |-> FALSE,
      all_current_leaves_advertise_component |-> FALSE,
      max_account_leaf_count |-> 50,
      committer_is_active_admin |-> FALSE,
      is_same_account_commit |-> FALSE,
      is_activation_commit |-> FALSE], [resulting_requires_component |-> TRUE,
      all_current_leaves_advertise_component |-> FALSE,
      max_account_leaf_count |-> 21,
      committer_is_active_admin |-> FALSE,
      is_same_account_commit |-> FALSE,
      is_activation_commit |-> FALSE], [resulting_requires_component |-> TRUE,
      all_current_leaves_advertise_component |-> FALSE,
      max_account_leaf_count |-> 2,
      committer_is_active_admin |-> FALSE,
      is_same_account_commit |-> FALSE,
      is_activation_commit |-> TRUE]
  >>

(*
  @type: (({ added_keypackage_has_800d_entry: Bool, adds_keypackage: Bool, groupinfo_has_800d_entry: Bool, has_app_data_update_targeting_800d: Bool, is_commit: Bool, is_welcome: Bool, location: Str, parent_requires_component: Bool, receiver_group_requires_component: Bool, result_has_groupcontext_entry: Bool, result_has_leafnode_entry: Bool, resulting_requires_component: Bool, role: Str, writes_dictionary_entry: Bool, writes_ephemeral_or_safeaad: Bool }) => Bool);
*)
producerCompliantRule(x_208) ==
  IF x_208["role"] /= "producer"
  THEN TRUE
  ELSE ~(x_208["writes_dictionary_entry"]
      /\ (((x_208["location"] = "groupcontext" \/ x_208["location"] = "leafnode")
          \/ x_208["location"] = "keypackage")
        \/ x_208["location"] = "groupinfo"))
    /\ ~(x_208["writes_ephemeral_or_safeaad"]
      /\ (x_208["location"] = "app_ephemeral" \/ x_208["location"] = "safe_aad"))

(*
  @type: (() => Seq({ authenticated_device_approved: Bool, drops_or_omits_group_requirement: Bool, is_founding_add_commit: Bool, is_own_account_keypackage: Bool, is_same_account_add_commit: Bool, ordinary_selection_rules_followed: Bool, receiver_rejects_for_sender_rule: Bool, remove_purpose: Str, rule_case: Str, sender_rule_broken: Bool }));
*)
SenderChoices ==
  <<
    [rule_case |-> "receiver_no_reject",
      receiver_rejects_for_sender_rule |-> TRUE,
      sender_rule_broken |-> TRUE,
      is_same_account_add_commit |-> FALSE,
      authenticated_device_approved |-> FALSE,
      is_founding_add_commit |-> FALSE,
      is_own_account_keypackage |-> FALSE,
      ordinary_selection_rules_followed |-> FALSE,
      drops_or_omits_group_requirement |-> FALSE,
      remove_purpose |-> "unrelated"], [rule_case |-> "same_account_add_auth",
      receiver_rejects_for_sender_rule |-> FALSE,
      sender_rule_broken |-> FALSE,
      is_same_account_add_commit |-> TRUE,
      authenticated_device_approved |-> TRUE,
      is_founding_add_commit |-> FALSE,
      is_own_account_keypackage |-> TRUE,
      ordinary_selection_rules_followed |-> TRUE,
      drops_or_omits_group_requirement |-> FALSE,
      remove_purpose |-> "user_decision"], [rule_case |->
        "same_account_add_auth",
      receiver_rejects_for_sender_rule |-> FALSE,
      sender_rule_broken |-> FALSE,
      is_same_account_add_commit |-> TRUE,
      authenticated_device_approved |-> FALSE,
      is_founding_add_commit |-> FALSE,
      is_own_account_keypackage |-> TRUE,
      ordinary_selection_rules_followed |-> TRUE,
      drops_or_omits_group_requirement |-> FALSE,
      remove_purpose |-> "device_request"], [rule_case |-> "founding_own_add",
      receiver_rejects_for_sender_rule |-> FALSE,
      sender_rule_broken |-> FALSE,
      is_same_account_add_commit |-> TRUE,
      authenticated_device_approved |-> FALSE,
      is_founding_add_commit |-> TRUE,
      is_own_account_keypackage |-> TRUE,
      ordinary_selection_rules_followed |-> TRUE,
      drops_or_omits_group_requirement |-> FALSE,
      remove_purpose |-> "slot_gone_cleanup"], [rule_case |-> "founding_own_add",
      receiver_rejects_for_sender_rule |-> FALSE,
      sender_rule_broken |-> FALSE,
      is_same_account_add_commit |-> TRUE,
      authenticated_device_approved |-> FALSE,
      is_founding_add_commit |-> TRUE,
      is_own_account_keypackage |-> TRUE,
      ordinary_selection_rules_followed |-> FALSE,
      drops_or_omits_group_requirement |-> FALSE,
      remove_purpose |-> "user_decision"], [rule_case |-> "requirement_drop",
      receiver_rejects_for_sender_rule |-> TRUE,
      sender_rule_broken |-> TRUE,
      is_same_account_add_commit |-> TRUE,
      authenticated_device_approved |-> TRUE,
      is_founding_add_commit |-> FALSE,
      is_own_account_keypackage |-> TRUE,
      ordinary_selection_rules_followed |-> TRUE,
      drops_or_omits_group_requirement |-> TRUE,
      remove_purpose |-> "device_request"], [rule_case |-> "requirement_drop",
      receiver_rejects_for_sender_rule |-> FALSE,
      sender_rule_broken |-> FALSE,
      is_same_account_add_commit |-> TRUE,
      authenticated_device_approved |-> TRUE,
      is_founding_add_commit |-> FALSE,
      is_own_account_keypackage |-> TRUE,
      ordinary_selection_rules_followed |-> TRUE,
      drops_or_omits_group_requirement |-> TRUE,
      remove_purpose |-> "slot_gone_cleanup"], [rule_case |-> "remove_purpose",
      receiver_rejects_for_sender_rule |-> FALSE,
      sender_rule_broken |-> FALSE,
      is_same_account_add_commit |-> TRUE,
      authenticated_device_approved |-> TRUE,
      is_founding_add_commit |-> FALSE,
      is_own_account_keypackage |-> TRUE,
      ordinary_selection_rules_followed |-> TRUE,
      drops_or_omits_group_requirement |-> FALSE,
      remove_purpose |-> "unrelated"]
  >>

(*
  @type: (({ added_keypackage_has_800d_entry: Bool, adds_keypackage: Bool, groupinfo_has_800d_entry: Bool, has_app_data_update_targeting_800d: Bool, is_commit: Bool, is_welcome: Bool, location: Str, parent_requires_component: Bool, receiver_group_requires_component: Bool, result_has_groupcontext_entry: Bool, result_has_leafnode_entry: Bool, resulting_requires_component: Bool, role: Str, writes_dictionary_entry: Bool, writes_ephemeral_or_safeaad: Bool }) => Bool);
*)
receiverChecksLocationRule(x_222) ==
  x_222["role"] = "receiver" /\ x_222["receiver_group_requires_component"]

(*
  @type: (() => Seq({ all_current_leaves_advertise_component: Bool, any_account_over_leaf_limit: Bool, any_leaf_carries_800d_entry: Bool, changes_required_component_list: Bool, committer_is_active_admin: Bool, parent_requires_component: Bool }));
*)
ActivationChoices ==
  <<
    [committer_is_active_admin |-> TRUE,
      parent_requires_component |-> FALSE,
      changes_required_component_list |-> TRUE,
      all_current_leaves_advertise_component |-> TRUE,
      any_leaf_carries_800d_entry |-> FALSE,
      any_account_over_leaf_limit |-> FALSE], [committer_is_active_admin |->
        FALSE,
      parent_requires_component |-> FALSE,
      changes_required_component_list |-> TRUE,
      all_current_leaves_advertise_component |-> TRUE,
      any_leaf_carries_800d_entry |-> FALSE,
      any_account_over_leaf_limit |-> FALSE], [committer_is_active_admin |->
        TRUE,
      parent_requires_component |-> FALSE,
      changes_required_component_list |-> TRUE,
      all_current_leaves_advertise_component |-> FALSE,
      any_leaf_carries_800d_entry |-> FALSE,
      any_account_over_leaf_limit |-> FALSE], [committer_is_active_admin |->
        TRUE,
      parent_requires_component |-> FALSE,
      changes_required_component_list |-> TRUE,
      all_current_leaves_advertise_component |-> TRUE,
      any_leaf_carries_800d_entry |-> TRUE,
      any_account_over_leaf_limit |-> FALSE], [committer_is_active_admin |->
        TRUE,
      parent_requires_component |-> FALSE,
      changes_required_component_list |-> TRUE,
      all_current_leaves_advertise_component |-> TRUE,
      any_leaf_carries_800d_entry |-> FALSE,
      any_account_over_leaf_limit |-> TRUE], [committer_is_active_admin |-> TRUE,
      parent_requires_component |-> TRUE,
      changes_required_component_list |-> TRUE,
      all_current_leaves_advertise_component |-> TRUE,
      any_leaf_carries_800d_entry |-> FALSE,
      any_account_over_leaf_limit |-> FALSE], [committer_is_active_admin |->
        FALSE,
      parent_requires_component |-> TRUE,
      changes_required_component_list |-> TRUE,
      all_current_leaves_advertise_component |-> TRUE,
      any_leaf_carries_800d_entry |-> FALSE,
      any_account_over_leaf_limit |-> FALSE], [committer_is_active_admin |->
        FALSE,
      parent_requires_component |-> FALSE,
      changes_required_component_list |-> FALSE,
      all_current_leaves_advertise_component |-> TRUE,
      any_leaf_carries_800d_entry |-> FALSE,
      any_account_over_leaf_limit |-> FALSE]
  >>

(*
  @type: (() => Seq({ committer_is_active_admin: Bool, has_app_data_update_remove_targeting_800d: Bool, parent_requires_component: Bool, resulting_requires_component: Bool, would_drop_requirement: Bool }));
*)
RemovalChoices ==
  <<
    [parent_requires_component |-> TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      would_drop_requirement |-> FALSE,
      has_app_data_update_remove_targeting_800d |-> FALSE], [parent_requires_component |->
        TRUE,
      resulting_requires_component |-> FALSE,
      committer_is_active_admin |-> FALSE,
      would_drop_requirement |-> TRUE,
      has_app_data_update_remove_targeting_800d |-> FALSE], [parent_requires_component |->
        TRUE,
      resulting_requires_component |-> FALSE,
      committer_is_active_admin |-> TRUE,
      would_drop_requirement |-> TRUE,
      has_app_data_update_remove_targeting_800d |-> FALSE], [parent_requires_component |->
        TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> TRUE,
      would_drop_requirement |-> TRUE,
      has_app_data_update_remove_targeting_800d |-> FALSE], [parent_requires_component |->
        TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      would_drop_requirement |-> FALSE,
      has_app_data_update_remove_targeting_800d |-> TRUE], [parent_requires_component |->
        FALSE,
      resulting_requires_component |-> FALSE,
      committer_is_active_admin |-> FALSE,
      would_drop_requirement |-> FALSE,
      has_app_data_update_remove_targeting_800d |-> FALSE], [parent_requires_component |->
        TRUE,
      resulting_requires_component |-> TRUE,
      committer_is_active_admin |-> FALSE,
      would_drop_requirement |-> FALSE,
      has_app_data_update_remove_targeting_800d |-> FALSE]
  >>

(*
  @type: (({ added_keypackage_has_800d_entry: Bool, adds_keypackage: Bool, groupinfo_has_800d_entry: Bool, has_app_data_update_targeting_800d: Bool, is_commit: Bool, is_welcome: Bool, location: Str, parent_requires_component: Bool, receiver_group_requires_component: Bool, result_has_groupcontext_entry: Bool, result_has_leafnode_entry: Bool, resulting_requires_component: Bool, role: Str, writes_dictionary_entry: Bool, writes_ephemeral_or_safeaad: Bool }) => Bool);
*)
commitInvalidResultStateEntryRule(x_250) ==
  (x_250["is_commit"] /\ x_250["resulting_requires_component"])
    /\ ((x_250["result_has_groupcontext_entry"]
        \/ x_250["result_has_leafnode_entry"])
      \/ (x_250["adds_keypackage"] /\ x_250["added_keypackage_has_800d_entry"]))

(*
  @type: (() => Seq({ committer_is_active_admin: Bool, committer_is_current_member: Bool, credential_identity_matches_committer: Bool, group_otherwise_valid: Bool, operation_kind: Str, requires_component: Bool, target_other_leaf_same_account: Bool }));
*)
MigrationChoices ==
  <<
    [requires_component |-> FALSE,
      group_otherwise_valid |-> TRUE,
      operation_kind |-> "add_own_account_leaf",
      committer_is_active_admin |-> TRUE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE], [requires_component |-> FALSE,
      group_otherwise_valid |-> TRUE,
      operation_kind |-> "remove_own_account_leaf",
      committer_is_active_admin |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE], [requires_component |-> TRUE,
      group_otherwise_valid |-> TRUE,
      operation_kind |-> "add_own_account_leaf",
      committer_is_active_admin |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE], [requires_component |-> TRUE,
      group_otherwise_valid |-> FALSE,
      operation_kind |-> "add_own_account_leaf",
      committer_is_active_admin |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE], [requires_component |-> FALSE,
      group_otherwise_valid |-> FALSE,
      operation_kind |-> "add_own_account_leaf",
      committer_is_active_admin |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE], [requires_component |-> FALSE,
      group_otherwise_valid |-> TRUE,
      operation_kind |-> "add_own_account_leaf",
      committer_is_active_admin |-> TRUE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> FALSE,
      target_other_leaf_same_account |-> TRUE], [requires_component |-> TRUE,
      group_otherwise_valid |-> TRUE,
      operation_kind |-> "remove_own_account_leaf",
      committer_is_active_admin |-> FALSE,
      committer_is_current_member |-> FALSE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE], [requires_component |-> FALSE,
      group_otherwise_valid |-> TRUE,
      operation_kind |-> "remove_own_account_leaf",
      committer_is_active_admin |-> TRUE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> FALSE], [requires_component |-> FALSE,
      group_otherwise_valid |-> TRUE,
      operation_kind |-> "add_own_account_leaf",
      committer_is_active_admin |-> TRUE,
      committer_is_current_member |-> FALSE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> TRUE], [requires_component |-> TRUE,
      group_otherwise_valid |-> TRUE,
      operation_kind |-> "add_own_account_leaf",
      committer_is_active_admin |-> FALSE,
      committer_is_current_member |-> TRUE,
      credential_identity_matches_committer |-> TRUE,
      target_other_leaf_same_account |-> FALSE]
  >>

(*
  @type: (({ added_keypackage_has_800d_entry: Bool, adds_keypackage: Bool, groupinfo_has_800d_entry: Bool, has_app_data_update_targeting_800d: Bool, is_commit: Bool, is_welcome: Bool, location: Str, parent_requires_component: Bool, receiver_group_requires_component: Bool, result_has_groupcontext_entry: Bool, result_has_leafnode_entry: Bool, resulting_requires_component: Bool, role: Str, writes_dictionary_entry: Bool, writes_ephemeral_or_safeaad: Bool }) => Bool);
*)
welcomeRejectedGroupInfoRule(x_266) ==
  (x_266["is_welcome"] /\ x_266["resulting_requires_component"])
    /\ x_266["groupinfo_has_800d_entry"]

(*
  @type: (({ added_keypackage_has_800d_entry: Bool, adds_keypackage: Bool, groupinfo_has_800d_entry: Bool, has_app_data_update_targeting_800d: Bool, is_commit: Bool, is_welcome: Bool, location: Str, parent_requires_component: Bool, receiver_group_requires_component: Bool, result_has_groupcontext_entry: Bool, result_has_leafnode_entry: Bool, resulting_requires_component: Bool, role: Str, writes_dictionary_entry: Bool, writes_ephemeral_or_safeaad: Bool }) => Bool);
*)
commitInvalidAppDataUpdateRule(x_278) ==
  x_278["has_app_data_update_targeting_800d"]
    /\ x_278["parent_requires_component"]

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, contains_any_other_proposal: Bool, contains_app_data_update: Bool, contains_groupcontext_extensions: Bool, contains_self_remove: Bool, contains_update: Bool, credential_identity_matches_committer: Bool, has_same_account_operation: Bool, keypackage_advertises_required_capabilities: Bool, operation_kind: Str, other_operations_authorized_for_committer: Bool, parent_requires_component: Bool, proposal_carried_by_value: Bool, references_proposal_ref: Bool, resulting_requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
sameAccountShapeRule(x_311) ==
  x_311["has_same_account_operation"]
    /\ ~(x_311["contains_app_data_update"])
    /\ ~(x_311["contains_groupcontext_extensions"])
    /\ ~(x_311["contains_update"])
    /\ ~(x_311["contains_self_remove"])
    /\ ~(x_311["contains_any_other_proposal"])
    /\ ~(x_311["references_proposal_ref"])

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, contains_any_other_proposal: Bool, contains_app_data_update: Bool, contains_groupcontext_extensions: Bool, contains_self_remove: Bool, contains_update: Bool, credential_identity_matches_committer: Bool, has_same_account_operation: Bool, keypackage_advertises_required_capabilities: Bool, operation_kind: Str, other_operations_authorized_for_committer: Bool, parent_requires_component: Bool, proposal_carried_by_value: Bool, references_proposal_ref: Bool, resulting_requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
sameAccountOperationWellformedRule(x_355) ==
  x_355["has_same_account_operation"]
    /\ (x_355["operation_kind"] = "add" \/ x_355["operation_kind"] = "remove")
    /\ x_355["proposal_carried_by_value"]
    /\ x_355["credential_identity_matches_committer"]
    /\ (x_355["operation_kind"] = "add"
      => x_355["keypackage_advertises_required_capabilities"])
    /\ (x_355["operation_kind"] = "remove"
      => x_355["target_other_leaf_same_account"])

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, contains_any_other_proposal: Bool, contains_app_data_update: Bool, contains_groupcontext_extensions: Bool, contains_self_remove: Bool, contains_update: Bool, credential_identity_matches_committer: Bool, has_same_account_operation: Bool, keypackage_advertises_required_capabilities: Bool, operation_kind: Str, other_operations_authorized_for_committer: Bool, parent_requires_component: Bool, proposal_carried_by_value: Bool, references_proposal_ref: Bool, resulting_requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
addCapabilitiesOkRule(x_422) ==
  IF x_422["operation_kind"] = "add" /\ x_422["has_same_account_operation"]
  THEN x_422["keypackage_advertises_required_capabilities"]
  ELSE TRUE

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, contains_any_other_proposal: Bool, contains_app_data_update: Bool, contains_groupcontext_extensions: Bool, contains_self_remove: Bool, contains_update: Bool, credential_identity_matches_committer: Bool, has_same_account_operation: Bool, keypackage_advertises_required_capabilities: Bool, operation_kind: Str, other_operations_authorized_for_committer: Bool, parent_requires_component: Bool, proposal_carried_by_value: Bool, references_proposal_ref: Bool, resulting_requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
adminCombineAllowedRule(x_443) ==
  x_443["committer_is_active_admin"]
    /\ x_443["parent_requires_component"]
    /\ x_443["committer_is_current_member"]
    /\ x_443["has_same_account_operation"]
    /\ x_443["other_operations_authorized_for_committer"]

(*
  @type: (({ all_current_leaves_advertise_component: Bool, committer_is_active_admin: Bool, is_activation_commit: Bool, is_same_account_commit: Bool, max_account_leaf_count: Int, resulting_requires_component: Bool }) => Bool);
*)
supportInvariantHoldsRule(x_478) ==
  ~(x_478["resulting_requires_component"])
    \/ x_478["all_current_leaves_advertise_component"]

(*
  @type: (({ authenticated_device_approved: Bool, drops_or_omits_group_requirement: Bool, is_founding_add_commit: Bool, is_own_account_keypackage: Bool, is_same_account_add_commit: Bool, ordinary_selection_rules_followed: Bool, receiver_rejects_for_sender_rule: Bool, remove_purpose: Str, rule_case: Str, sender_rule_broken: Bool }) => Bool);
*)
receiverRejectionPermittedRule(x_516) == FALSE

(*
  @type: (({ authenticated_device_approved: Bool, drops_or_omits_group_requirement: Bool, is_founding_add_commit: Bool, is_own_account_keypackage: Bool, is_same_account_add_commit: Bool, ordinary_selection_rules_followed: Bool, receiver_rejects_for_sender_rule: Bool, remove_purpose: Str, rule_case: Str, sender_rule_broken: Bool }) => Bool);
*)
sameAccountAddCommitPermittedRule(x_534) ==
  IF x_534["is_same_account_add_commit"]
  THEN IF x_534["is_founding_add_commit"]
  THEN TRUE
  ELSE x_534["authenticated_device_approved"]
  ELSE TRUE

(*
  @type: (({ authenticated_device_approved: Bool, drops_or_omits_group_requirement: Bool, is_founding_add_commit: Bool, is_own_account_keypackage: Bool, is_same_account_add_commit: Bool, ordinary_selection_rules_followed: Bool, receiver_rejects_for_sender_rule: Bool, remove_purpose: Str, rule_case: Str, sender_rule_broken: Bool }) => Bool);
*)
requirementDropPermittedRule(x_540) == FALSE

(*
  @type: (({ authenticated_device_approved: Bool, drops_or_omits_group_requirement: Bool, is_founding_add_commit: Bool, is_own_account_keypackage: Bool, is_same_account_add_commit: Bool, ordinary_selection_rules_followed: Bool, receiver_rejects_for_sender_rule: Bool, remove_purpose: Str, rule_case: Str, sender_rule_broken: Bool }) => Bool);
*)
foundingOwnAccountAddPermittedRule(x_556) ==
  (x_556["is_founding_add_commit"] /\ x_556["is_own_account_keypackage"])
    /\ x_556["ordinary_selection_rules_followed"]

(*
  @type: (({ authenticated_device_approved: Bool, drops_or_omits_group_requirement: Bool, is_founding_add_commit: Bool, is_own_account_keypackage: Bool, is_same_account_add_commit: Bool, ordinary_selection_rules_followed: Bool, receiver_rejects_for_sender_rule: Bool, remove_purpose: Str, rule_case: Str, sender_rule_broken: Bool }) => Bool);
*)
removePurposeRecommendedRule(x_578) ==
  (x_578["remove_purpose"] = "user_decision"
      \/ x_578["remove_purpose"] = "device_request")
    \/ x_578["remove_purpose"] = "slot_gone_cleanup"

(*
  @type: (({ all_current_leaves_advertise_component: Bool, any_account_over_leaf_limit: Bool, any_leaf_carries_800d_entry: Bool, changes_required_component_list: Bool, committer_is_active_admin: Bool, parent_requires_component: Bool }) => Bool);
*)
activationAuthorizedRule(x_586) == x_586["committer_is_active_admin"]

(*
  @type: (({ all_current_leaves_advertise_component: Bool, any_account_over_leaf_limit: Bool, any_leaf_carries_800d_entry: Bool, changes_required_component_list: Bool, committer_is_active_admin: Bool, parent_requires_component: Bool }) => Bool);
*)
activationReadyRule(x_603) ==
  x_603["all_current_leaves_advertise_component"]
    /\ ~(x_603["any_leaf_carries_800d_entry"])
    /\ ~(x_603["any_account_over_leaf_limit"])

(*
  @type: (({ committer_is_active_admin: Bool, has_app_data_update_remove_targeting_800d: Bool, parent_requires_component: Bool, resulting_requires_component: Bool, would_drop_requirement: Bool }) => Bool);
*)
dropAttempt(x_632) ==
  x_632["would_drop_requirement"] \/ ~(x_632["resulting_requires_component"])

(*
  @type: (({ committer_is_active_admin: Bool, has_app_data_update_remove_targeting_800d: Bool, parent_requires_component: Bool, resulting_requires_component: Bool, would_drop_requirement: Bool }) => Bool);
*)
appDataUpdateRemoveInvalidRule(x_668) ==
  x_668["has_app_data_update_remove_targeting_800d"]
    /\ x_668["parent_requires_component"]

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, credential_identity_matches_committer: Bool, group_otherwise_valid: Bool, operation_kind: Str, requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
groupRemainsValidRule(x_676) == x_676["group_otherwise_valid"]

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, credential_identity_matches_committer: Bool, group_otherwise_valid: Bool, operation_kind: Str, requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
ordinaryAdminRulesApplyRule(x_685) == ~(x_685["requires_component"])

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, credential_identity_matches_committer: Bool, group_otherwise_valid: Bool, operation_kind: Str, requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
componentAuthorizesNothingRule(x_694) == ~(x_694["requires_component"])

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, credential_identity_matches_committer: Bool, group_otherwise_valid: Bool, operation_kind: Str, requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
migrationAuthorizedRule(x_717) ==
  x_717["committer_is_current_member"]
    /\ x_717["credential_identity_matches_committer"]
    /\ x_717["target_other_leaf_same_account"]
    /\ (IF x_717["requires_component"]
    THEN TRUE
    ELSE x_717["committer_is_active_admin"])

VARIABLE
  (*
    @type: { activation_events: Seq({ activation_authorized: Bool, activation_ready: Bool, activation_recommended: Bool, input: { all_current_leaves_advertise_component: Bool, any_account_over_leaf_limit: Bool, any_leaf_carries_800d_entry: Bool, changes_required_component_list: Bool, committer_is_active_admin: Bool, parent_requires_component: Bool } }), data_events: Seq({ commit_invalid_for_appdataupdate_target: Bool, commit_invalid_for_result_state_entry: Bool, input: { added_keypackage_has_800d_entry: Bool, adds_keypackage: Bool, groupinfo_has_800d_entry: Bool, has_app_data_update_targeting_800d: Bool, is_commit: Bool, is_welcome: Bool, location: Str, parent_requires_component: Bool, receiver_group_requires_component: Bool, result_has_groupcontext_entry: Bool, result_has_leafnode_entry: Bool, resulting_requires_component: Bool, role: Str, writes_dictionary_entry: Bool, writes_ephemeral_or_safeaad: Bool }, producer_compliant: Bool, receiver_checks_location: Bool, welcome_rejected_for_groupinfo_entry: Bool }), migration_events: Seq({ authorized: Bool, component_authorizes_nothing: Bool, group_remains_valid: Bool, input: { committer_is_active_admin: Bool, committer_is_current_member: Bool, credential_identity_matches_committer: Bool, group_otherwise_valid: Bool, operation_kind: Str, requires_component: Bool, target_other_leaf_same_account: Bool }, ordinary_admin_rules_apply: Bool }), removal_events: Seq({ appdata_update_remove_invalid: Bool, commit_valid_for_requirement: Bool, input: { committer_is_active_admin: Bool, has_app_data_update_remove_targeting_800d: Bool, parent_requires_component: Bool, resulting_requires_component: Bool, would_drop_requirement: Bool }, requirement_removal_authorized: Bool }), result_events: Seq({ commit_valid: Bool, creates_candidate_edge: Bool, input: { all_current_leaves_advertise_component: Bool, committer_is_active_admin: Bool, is_activation_commit: Bool, is_same_account_commit: Bool, max_account_leaf_count: Int, resulting_requires_component: Bool }, leaf_limit_holds: Bool, support_invariant_holds: Bool }), same_account_events: Seq({ add_capabilities_ok: Bool, authorization_failure: Bool, authorized: Bool, combine_with_other_operations_allowed: Bool, input: { committer_is_active_admin: Bool, committer_is_current_member: Bool, contains_any_other_proposal: Bool, contains_app_data_update: Bool, contains_groupcontext_extensions: Bool, contains_self_remove: Bool, contains_update: Bool, credential_identity_matches_committer: Bool, has_same_account_operation: Bool, keypackage_advertises_required_capabilities: Bool, operation_kind: Str, other_operations_authorized_for_committer: Bool, parent_requires_component: Bool, proposal_carried_by_value: Bool, references_proposal_ref: Bool, resulting_requires_component: Bool, target_other_leaf_same_account: Bool }, same_account_commit_shape_valid: Bool, same_account_operation_wellformed: Bool }), sender_events: Seq({ founding_own_account_add_permitted: Bool, input: { authenticated_device_approved: Bool, drops_or_omits_group_requirement: Bool, is_founding_add_commit: Bool, is_own_account_keypackage: Bool, is_same_account_add_commit: Bool, ordinary_selection_rules_followed: Bool, receiver_rejects_for_sender_rule: Bool, remove_purpose: Str, rule_case: Str, sender_rule_broken: Bool }, receiver_rejection_permitted: Bool, remove_purpose_recommended: Bool, requirement_drop_permitted: Bool, same_account_add_commit_permitted: Bool }) };
  *)
  s

(*
  @type: (({ all_current_leaves_advertise_component: Bool, committer_is_active_admin: Bool, is_activation_commit: Bool, is_same_account_commit: Bool, max_account_leaf_count: Int, resulting_requires_component: Bool }) => Bool);
*)
leafLimitHoldsRule(x_493) ==
  ~(x_493["resulting_requires_component"])
    \/ x_493["max_account_leaf_count"] <= ADMaxLeavesPerAccount

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, contains_any_other_proposal: Bool, contains_app_data_update: Bool, contains_groupcontext_extensions: Bool, contains_self_remove: Bool, contains_update: Bool, credential_identity_matches_committer: Bool, has_same_account_operation: Bool, keypackage_advertises_required_capabilities: Bool, operation_kind: Str, other_operations_authorized_for_committer: Bool, parent_requires_component: Bool, proposal_carried_by_value: Bool, references_proposal_ref: Bool, resulting_requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
sameAccountAuthorizedRule(x_403) ==
  x_403["parent_requires_component"]
    /\ x_403["committer_is_current_member"]
    /\ x_403["has_same_account_operation"]
    /\ x_403["proposal_carried_by_value"]
    /\ x_403["credential_identity_matches_committer"]
    /\ (x_403["operation_kind"] = "add"
      => x_403["keypackage_advertises_required_capabilities"])
    /\ (x_403["operation_kind"] = "remove"
      => x_403["target_other_leaf_same_account"])
    /\ (IF x_403["committer_is_active_admin"]
    THEN x_403["other_operations_authorized_for_committer"]
    ELSE sameAccountShapeRule(x_403))

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, contains_any_other_proposal: Bool, contains_app_data_update: Bool, contains_groupcontext_extensions: Bool, contains_self_remove: Bool, contains_update: Bool, credential_identity_matches_committer: Bool, has_same_account_operation: Bool, keypackage_advertises_required_capabilities: Bool, operation_kind: Str, other_operations_authorized_for_committer: Bool, parent_requires_component: Bool, proposal_carried_by_value: Bool, references_proposal_ref: Bool, resulting_requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
authorizationFailureRule(x_465) ==
  x_465["parent_requires_component"]
    /\ x_465["committer_is_current_member"]
    /\ x_465["has_same_account_operation"]
    /\ ~(x_465["committer_is_active_admin"])
    /\ ~(sameAccountShapeRule(x_465))

(*
  @type: (({ all_current_leaves_advertise_component: Bool, any_account_over_leaf_limit: Bool, any_leaf_carries_800d_entry: Bool, changes_required_component_list: Bool, committer_is_active_admin: Bool, parent_requires_component: Bool }) => Bool);
*)
activationRecommendedRule(x_619) ==
  (x_619["committer_is_active_admin"] /\ ~(x_619["parent_requires_component"]))
    /\ activationReadyRule(x_619)

(*
  @type: (({ committer_is_active_admin: Bool, has_app_data_update_remove_targeting_800d: Bool, parent_requires_component: Bool, resulting_requires_component: Bool, would_drop_requirement: Bool }) => Bool);
*)
commitValidForRequirementRule(x_644) ==
  ~(x_644["parent_requires_component"] /\ dropAttempt(x_644))

(*
  @type: (({ committer_is_active_admin: Bool, has_app_data_update_remove_targeting_800d: Bool, parent_requires_component: Bool, resulting_requires_component: Bool, would_drop_requirement: Bool }) => Bool);
*)
requirementRemovalAuthorizedRule(x_656) ==
  ~(x_656["parent_requires_component"] /\ dropAttempt(x_656))

(*
  @type: (() => Bool);
*)
init ==
  s
      = [data_events |-> <<>>,
        same_account_events |-> <<>>,
        result_events |-> <<>>,
        sender_events |-> <<>>,
        activation_events |-> <<>>,
        removal_events |-> <<>>,
        migration_events |-> <<>>]

(*
  @type: (({ added_keypackage_has_800d_entry: Bool, adds_keypackage: Bool, groupinfo_has_800d_entry: Bool, has_app_data_update_targeting_800d: Bool, is_commit: Bool, is_welcome: Bool, location: Str, parent_requires_component: Bool, receiver_group_requires_component: Bool, result_has_groupcontext_entry: Bool, result_has_leafnode_entry: Bool, resulting_requires_component: Bool, role: Str, writes_dictionary_entry: Bool, writes_ephemeral_or_safeaad: Bool }) => Bool);
*)
attemptData(x_2605) ==
  LET (*
    @type: (() => { commit_invalid_for_appdataupdate_target: Bool, commit_invalid_for_result_state_entry: Bool, input: { added_keypackage_has_800d_entry: Bool, adds_keypackage: Bool, groupinfo_has_800d_entry: Bool, has_app_data_update_targeting_800d: Bool, is_commit: Bool, is_welcome: Bool, location: Str, parent_requires_component: Bool, receiver_group_requires_component: Bool, result_has_groupcontext_entry: Bool, result_has_leafnode_entry: Bool, resulting_requires_component: Bool, role: Str, writes_dictionary_entry: Bool, writes_ephemeral_or_safeaad: Bool }, producer_compliant: Bool, receiver_checks_location: Bool, welcome_rejected_for_groupinfo_entry: Bool });
  *)
  ev ==
    [input |-> x_2605,
      producer_compliant |-> producerCompliantRule(x_2605),
      receiver_checks_location |-> receiverChecksLocationRule(x_2605),
      commit_invalid_for_result_state_entry |->
        commitInvalidResultStateEntryRule(x_2605),
      welcome_rejected_for_groupinfo_entry |->
        welcomeRejectedGroupInfoRule(x_2605),
      commit_invalid_for_appdataupdate_target |->
        commitInvalidAppDataUpdateRule(x_2605)]
  IN
  s' := [ s EXCEPT !["data_events"] = Append(s["data_events"], (ev)) ]

(*
  @type: (({ authenticated_device_approved: Bool, drops_or_omits_group_requirement: Bool, is_founding_add_commit: Bool, is_own_account_keypackage: Bool, is_same_account_add_commit: Bool, ordinary_selection_rules_followed: Bool, receiver_rejects_for_sender_rule: Bool, remove_purpose: Str, rule_case: Str, sender_rule_broken: Bool }) => Bool);
*)
attemptSender(x_2716) ==
  LET (*
    @type: (() => { founding_own_account_add_permitted: Bool, input: { authenticated_device_approved: Bool, drops_or_omits_group_requirement: Bool, is_founding_add_commit: Bool, is_own_account_keypackage: Bool, is_same_account_add_commit: Bool, ordinary_selection_rules_followed: Bool, receiver_rejects_for_sender_rule: Bool, remove_purpose: Str, rule_case: Str, sender_rule_broken: Bool }, receiver_rejection_permitted: Bool, remove_purpose_recommended: Bool, requirement_drop_permitted: Bool, same_account_add_commit_permitted: Bool });
  *)
  ev ==
    [input |-> x_2716,
      receiver_rejection_permitted |-> receiverRejectionPermittedRule(x_2716),
      same_account_add_commit_permitted |->
        sameAccountAddCommitPermittedRule(x_2716),
      requirement_drop_permitted |-> requirementDropPermittedRule(x_2716),
      founding_own_account_add_permitted |->
        foundingOwnAccountAddPermittedRule(x_2716),
      remove_purpose_recommended |-> removePurposeRecommendedRule(x_2716)]
  IN
  s' := [ s EXCEPT !["sender_events"] = Append(s["sender_events"], (ev)) ]

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, credential_identity_matches_committer: Bool, group_otherwise_valid: Bool, operation_kind: Str, requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
attemptMigration(x_2812) ==
  LET (*
    @type: (() => { authorized: Bool, component_authorizes_nothing: Bool, group_remains_valid: Bool, input: { committer_is_active_admin: Bool, committer_is_current_member: Bool, credential_identity_matches_committer: Bool, group_otherwise_valid: Bool, operation_kind: Str, requires_component: Bool, target_other_leaf_same_account: Bool }, ordinary_admin_rules_apply: Bool });
  *)
  ev ==
    [input |-> x_2812,
      group_remains_valid |-> groupRemainsValidRule(x_2812),
      ordinary_admin_rules_apply |-> ordinaryAdminRulesApplyRule(x_2812),
      component_authorizes_nothing |-> componentAuthorizesNothingRule(x_2812),
      authorized |-> migrationAuthorizedRule(x_2812)]
  IN
  s' := [ s EXCEPT !["migration_events"] = Append(s["migration_events"], (ev)) ]

(*
  @type: (({ all_current_leaves_advertise_component: Bool, committer_is_active_admin: Bool, is_activation_commit: Bool, is_same_account_commit: Bool, max_account_leaf_count: Int, resulting_requires_component: Bool }) => Bool);
*)
resultCommitValidRule(x_503) ==
  supportInvariantHoldsRule(x_503) /\ leafLimitHoldsRule(x_503)

(*
  @type: (({ committer_is_active_admin: Bool, committer_is_current_member: Bool, contains_any_other_proposal: Bool, contains_app_data_update: Bool, contains_groupcontext_extensions: Bool, contains_self_remove: Bool, contains_update: Bool, credential_identity_matches_committer: Bool, has_same_account_operation: Bool, keypackage_advertises_required_capabilities: Bool, operation_kind: Str, other_operations_authorized_for_committer: Bool, parent_requires_component: Bool, proposal_carried_by_value: Bool, references_proposal_ref: Bool, resulting_requires_component: Bool, target_other_leaf_same_account: Bool }) => Bool);
*)
attemptSameAccount(x_2645) ==
  LET (*
    @type: (() => { add_capabilities_ok: Bool, authorization_failure: Bool, authorized: Bool, combine_with_other_operations_allowed: Bool, input: { committer_is_active_admin: Bool, committer_is_current_member: Bool, contains_any_other_proposal: Bool, contains_app_data_update: Bool, contains_groupcontext_extensions: Bool, contains_self_remove: Bool, contains_update: Bool, credential_identity_matches_committer: Bool, has_same_account_operation: Bool, keypackage_advertises_required_capabilities: Bool, operation_kind: Str, other_operations_authorized_for_committer: Bool, parent_requires_component: Bool, proposal_carried_by_value: Bool, references_proposal_ref: Bool, resulting_requires_component: Bool, target_other_leaf_same_account: Bool }, same_account_commit_shape_valid: Bool, same_account_operation_wellformed: Bool });
  *)
  ev ==
    [input |-> x_2645,
      same_account_operation_wellformed |->
        sameAccountOperationWellformedRule(x_2645),
      same_account_commit_shape_valid |-> sameAccountShapeRule(x_2645),
      authorized |-> sameAccountAuthorizedRule(x_2645),
      add_capabilities_ok |-> addCapabilitiesOkRule(x_2645),
      combine_with_other_operations_allowed |-> adminCombineAllowedRule(x_2645),
      authorization_failure |-> authorizationFailureRule(x_2645)]
  IN
  s'
      := [
        s EXCEPT
          !["same_account_events"] = Append(s["same_account_events"], (ev))
      ]

(*
  @type: (({ all_current_leaves_advertise_component: Bool, any_account_over_leaf_limit: Bool, any_leaf_carries_800d_entry: Bool, changes_required_component_list: Bool, committer_is_active_admin: Bool, parent_requires_component: Bool }) => Bool);
*)
attemptActivation(x_2747) ==
  LET (*
    @type: (() => { activation_authorized: Bool, activation_ready: Bool, activation_recommended: Bool, input: { all_current_leaves_advertise_component: Bool, any_account_over_leaf_limit: Bool, any_leaf_carries_800d_entry: Bool, changes_required_component_list: Bool, committer_is_active_admin: Bool, parent_requires_component: Bool } });
  *)
  ev ==
    [input |-> x_2747,
      activation_authorized |-> activationAuthorizedRule(x_2747),
      activation_ready |-> activationReadyRule(x_2747),
      activation_recommended |-> activationRecommendedRule(x_2747)]
  IN
  s'
      := [
        s EXCEPT
          !["activation_events"] = Append(s["activation_events"], (ev))
      ]

(*
  @type: (({ committer_is_active_admin: Bool, has_app_data_update_remove_targeting_800d: Bool, parent_requires_component: Bool, resulting_requires_component: Bool, would_drop_requirement: Bool }) => Bool);
*)
attemptRemoval(x_2778) ==
  LET (*
    @type: (() => { appdata_update_remove_invalid: Bool, commit_valid_for_requirement: Bool, input: { committer_is_active_admin: Bool, has_app_data_update_remove_targeting_800d: Bool, parent_requires_component: Bool, resulting_requires_component: Bool, would_drop_requirement: Bool }, requirement_removal_authorized: Bool });
  *)
  ev ==
    [input |-> x_2778,
      commit_valid_for_requirement |-> commitValidForRequirementRule(x_2778),
      requirement_removal_authorized |->
        requirementRemovalAuthorizedRule(x_2778),
      appdata_update_remove_invalid |-> appDataUpdateRemoveInvalidRule(x_2778)]
  IN
  s' := [ s EXCEPT !["removal_events"] = Append(s["removal_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomData ==
  \E i \in 0 .. Len((DataChoices)) - 1: attemptData((DataChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSender ==
  \E i \in 0 .. Len((SenderChoices)) - 1:
    attemptSender((SenderChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomMigration ==
  \E i \in 0 .. Len((MigrationChoices)) - 1:
    attemptMigration((MigrationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ all_current_leaves_advertise_component: Bool, committer_is_active_admin: Bool, is_activation_commit: Bool, is_same_account_commit: Bool, max_account_leaf_count: Int, resulting_requires_component: Bool }) => Bool);
*)
resultCreatesCandidateEdgeRule(x_510) == resultCommitValidRule(x_510)

(*
  @type: (() => Bool);
*)
randomSameAccount ==
  \E i \in 0 .. Len((SameAccountChoices)) - 1:
    attemptSameAccount((SameAccountChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomActivation ==
  \E i \in 0 .. Len((ActivationChoices)) - 1:
    attemptActivation((ActivationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRemoval ==
  \E i \in 0 .. Len((RemovalChoices)) - 1:
    attemptRemoval((RemovalChoices)[(i + 1)])

(*
  @type: (({ all_current_leaves_advertise_component: Bool, committer_is_active_admin: Bool, is_activation_commit: Bool, is_same_account_commit: Bool, max_account_leaf_count: Int, resulting_requires_component: Bool }) => Bool);
*)
attemptResultState(x_2679) ==
  LET (*
    @type: (() => { commit_valid: Bool, creates_candidate_edge: Bool, input: { all_current_leaves_advertise_component: Bool, committer_is_active_admin: Bool, is_activation_commit: Bool, is_same_account_commit: Bool, max_account_leaf_count: Int, resulting_requires_component: Bool }, leaf_limit_holds: Bool, support_invariant_holds: Bool });
  *)
  ev ==
    [input |-> x_2679,
      support_invariant_holds |-> supportInvariantHoldsRule(x_2679),
      leaf_limit_holds |-> leafLimitHoldsRule(x_2679),
      commit_valid |-> resultCommitValidRule(x_2679),
      creates_candidate_edge |-> resultCreatesCandidateEdgeRule(x_2679)]
  IN
  s' := [ s EXCEPT !["result_events"] = Append(s["result_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomResultState ==
  \E i \in 0 .. Len((ResultStateChoices)) - 1:
    attemptResultState((ResultStateChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomData
    \/ randomSameAccount
    \/ randomResultState
    \/ randomSender
    \/ randomActivation
    \/ randomRemoval
    \/ randomMigration

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
