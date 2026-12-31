// Account-devices properties over the recorded event-template slice.
// Each predicate independently restates the cited account-devices-v1.md clauses;
// it does not call the model's decision helpers.
module account_devices_properties {
  import types.* from "../protocol/types"
  import account_devices.* from "../protocol/account_devices"

  // P-AD-DATA-01. account-devices-v1.md L31-L32/1,/1.2, L35/2, L38-L39/3,
  // L42-L44/4, L46-L47/5: clients never create 0x800d data at any location or
  // AppEphemeral/SafeAAD bytes; receivers check every location only in groups
  // requiring the component; commits invalid on resulting GroupContext/LeafNode or
  // added KeyPackage entries, welcomes rejected on GroupInfo entries, and commits
  // invalid on AppDataUpdate targeting 0x800d when the candidate parent requires it.
  val P_AD_DATA_01 = s.data_events.indices().forall(i => {
    val e = s.data_events[i]
    val x = e.input
    val producerOk =
      x.role != "producer" or
        not(
          (x.writes_dictionary_entry and
            (x.location == "groupcontext" or x.location == "leafnode" or
              x.location == "keypackage" or x.location == "groupinfo")) or
          (x.writes_ephemeral_or_safeaad and
            (x.location == "app_ephemeral" or x.location == "safe_aad")))
    val receiverChecks = x.role == "receiver" and x.receiver_group_requires_component
    val commitEntryInvalid =
      x.is_commit and x.resulting_requires_component and
        (x.result_has_groupcontext_entry or x.result_has_leafnode_entry or
          (x.adds_keypackage and x.added_keypackage_has_800d_entry))
    val welcomeRejected =
      x.is_welcome and x.resulting_requires_component and x.groupinfo_has_800d_entry
    val updateInvalid =
      x.has_app_data_update_targeting_800d and x.parent_requires_component
    and {
      e.producer_compliant == producerOk,
      (x.role == "producer" and x.writes_dictionary_entry and
        (x.location == "groupcontext" or x.location == "leafnode" or
          x.location == "keypackage" or x.location == "groupinfo")) implies
        not(e.producer_compliant),
      (x.role == "producer" and x.writes_ephemeral_or_safeaad and
        (x.location == "app_ephemeral" or x.location == "safe_aad")) implies
        not(e.producer_compliant),
      (x.role == "producer" and not(x.writes_dictionary_entry) and
        not(x.writes_ephemeral_or_safeaad)) implies e.producer_compliant,
      e.receiver_checks_location == receiverChecks,
      (x.role == "receiver" and x.receiver_group_requires_component) implies
        e.receiver_checks_location,
      (x.role == "receiver" and not(x.receiver_group_requires_component)) implies
        not(e.receiver_checks_location),
      e.commit_invalid_for_result_state_entry == commitEntryInvalid,
      (x.is_commit and x.resulting_requires_component and
        (x.result_has_groupcontext_entry or x.result_has_leafnode_entry or
          (x.adds_keypackage and x.added_keypackage_has_800d_entry))) implies
        e.commit_invalid_for_result_state_entry,
      (x.is_commit and not(x.resulting_requires_component)) implies
        not(e.commit_invalid_for_result_state_entry),
      e.welcome_rejected_for_groupinfo_entry == welcomeRejected,
      (x.is_welcome and x.resulting_requires_component and
        x.groupinfo_has_800d_entry) implies e.welcome_rejected_for_groupinfo_entry,
      (x.is_welcome and not(x.resulting_requires_component)) implies
        not(e.welcome_rejected_for_groupinfo_entry),
      e.commit_invalid_for_appdataupdate_target == updateInvalid,
      (x.has_app_data_update_targeting_800d and x.parent_requires_component) implies
        e.commit_invalid_for_appdataupdate_target,
      (not(x.parent_requires_component)) implies
        not(e.commit_invalid_for_appdataupdate_target)
    }
  })

  val NV_P_AD_DATA_01 =
    s.data_events.indices().exists(i => {
      val e = s.data_events[i]
      val x = e.input
      and {
        x.role == "producer",
        x.writes_dictionary_entry,
        not(e.producer_compliant),
        x.location == "groupcontext"
      }
    }) or
    s.data_events.indices().exists(i => {
      val e = s.data_events[i]
      val x = e.input
      and {
        x.is_commit,
        x.resulting_requires_component,
        e.commit_invalid_for_result_state_entry
      }
    }) or
    s.data_events.indices().exists(i => {
      val e = s.data_events[i]
      val x = e.input
      and {
        x.is_welcome,
        x.resulting_requires_component,
        e.welcome_rejected_for_groupinfo_entry
      }
    }) or
    s.data_events.indices().exists(i => {
      val e = s.data_events[i]
      val x = e.input
      and {
        x.has_app_data_update_targeting_800d,
        x.parent_requires_component,
        e.commit_invalid_for_appdataupdate_target
      }
    })

  // P-AD-SAMEACCOUNT-AUTH-01. account-devices-v1.md L63-L65/1, L75-L76/1,
  // L87-L88/3, L93-L94/4: same-account Adds advertise required capabilities; any
  // current member may commit same-account Adds/Removes when the candidate parent
  // requires 0x800d, whether or not an active admin; an active admin may combine
  // them with any other authorized operation; when the parent does not require the
  // component it authorizes nothing, even in the activating Commit.
  val P_AD_SAMEACCOUNT_AUTH_01 = s.same_account_events.indices().forall(i => {
    val e = s.same_account_events[i]
    val x = e.input
    val shapeOk =
      x.has_same_account_operation and not(x.contains_app_data_update) and
        not(x.contains_groupcontext_extensions) and not(x.contains_update) and
        not(x.contains_self_remove) and not(x.contains_any_other_proposal) and
        not(x.references_proposal_ref)
    val opWellformed =
      x.has_same_account_operation and x.proposal_carried_by_value and
        x.credential_identity_matches_committer and
        (x.operation_kind == "add" implies x.keypackage_advertises_required_capabilities) and
        (x.operation_kind == "remove" implies x.target_other_leaf_same_account)
    val authOk =
      x.parent_requires_component and x.committer_is_current_member and
        x.has_same_account_operation and x.proposal_carried_by_value and
        x.credential_identity_matches_committer and
        (x.operation_kind == "add" implies x.keypackage_advertises_required_capabilities) and
        (x.operation_kind == "remove" implies x.target_other_leaf_same_account) and
        (if (x.committer_is_active_admin)
          x.other_operations_authorized_for_committer
         else
          shapeOk)
    val addCapOk =
      (x.operation_kind == "add" and x.has_same_account_operation) implies
        x.keypackage_advertises_required_capabilities
    val combineOk =
      x.committer_is_active_admin and x.parent_requires_component and
        x.committer_is_current_member and x.has_same_account_operation and
        x.other_operations_authorized_for_committer
    and {
      e.same_account_operation_wellformed == opWellformed,
      e.add_capabilities_ok == addCapOk,
      e.same_account_commit_shape_valid == shapeOk,
      e.authorized == authOk,
      e.combine_with_other_operations_allowed == combineOk,
      (x.parent_requires_component and x.committer_is_current_member and
        x.has_same_account_operation and x.proposal_carried_by_value and
        x.credential_identity_matches_committer and
        (x.operation_kind == "add" implies x.keypackage_advertises_required_capabilities) and
        (x.operation_kind == "remove" implies x.target_other_leaf_same_account) and
        (not(x.committer_is_active_admin) and shapeOk)) implies e.authorized,
      (x.parent_requires_component and x.committer_is_current_member and
        x.has_same_account_operation and x.proposal_carried_by_value and
        x.credential_identity_matches_committer and
        x.committer_is_active_admin and x.other_operations_authorized_for_committer and
        (x.operation_kind == "add" implies x.keypackage_advertises_required_capabilities) and
        (x.operation_kind == "remove" implies x.target_other_leaf_same_account)) implies
        e.authorized,
      (x.committer_is_active_admin and x.parent_requires_component and
        x.committer_is_current_member and x.has_same_account_operation and
        x.other_operations_authorized_for_committer) implies
        e.combine_with_other_operations_allowed,
      (x.committer_is_active_admin and not(x.other_operations_authorized_for_committer)) implies
        not(e.combine_with_other_operations_allowed),
      (not(x.parent_requires_component)) implies not(e.authorized),
      (x.operation_kind == "add" and x.has_same_account_operation and
        not(x.keypackage_advertises_required_capabilities)) implies
        (not(e.add_capabilities_ok) and not(e.authorized)),
      (x.parent_requires_component and not(x.committer_is_current_member)) implies
        not(e.authorized),
      (not(x.proposal_carried_by_value)) implies not(e.authorized)
    }
  })

  val NV_P_AD_SAMEACCOUNT_AUTH_01 =
    s.same_account_events.indices().exists(i => {
      val e = s.same_account_events[i]
      val x = e.input
      and {
        x.parent_requires_component,
        x.committer_is_current_member,
        x.has_same_account_operation,
        not(x.committer_is_active_admin),
        e.authorized,
        e.same_account_commit_shape_valid
      }
    }) or
    s.same_account_events.indices().exists(i => {
      val e = s.same_account_events[i]
      val x = e.input
      and {
        x.committer_is_active_admin,
        x.parent_requires_component,
        e.authorized,
        e.combine_with_other_operations_allowed
      }
    })

  // P-AD-SAMEACCOUNT-SHAPE-01. account-devices-v1.md L81-L82/2,/2.2: a
  // same-account Commit contains at least one same-account Add/Remove and MUST NOT
  // contain AppDataUpdate, GroupContextExtensions, Update, SelfRemove or any other
  // proposal, and MUST NOT reference any proposal by ProposalRef; a non-admin
  // Commit containing a same-account operation without that shape is
  // authorization_failed.
  val P_AD_SAMEACCOUNT_SHAPE_01 = s.same_account_events.indices().forall(i => {
    val e = s.same_account_events[i]
    val x = e.input
    val shapeOk =
      x.has_same_account_operation and not(x.contains_app_data_update) and
        not(x.contains_groupcontext_extensions) and not(x.contains_update) and
        not(x.contains_self_remove) and not(x.contains_any_other_proposal) and
        not(x.references_proposal_ref)
    val failureOk =
      x.parent_requires_component and x.committer_is_current_member and
        x.has_same_account_operation and not(x.committer_is_active_admin) and
        not(shapeOk)
    and {
      e.same_account_commit_shape_valid == shapeOk,
      e.authorization_failure == failureOk,
      (x.contains_app_data_update or x.contains_groupcontext_extensions or
        x.contains_update or x.contains_self_remove or
        x.contains_any_other_proposal or x.references_proposal_ref) implies
        not(e.same_account_commit_shape_valid),
      (x.has_same_account_operation and not(x.contains_app_data_update) and
        not(x.contains_groupcontext_extensions) and not(x.contains_update) and
        not(x.contains_self_remove) and not(x.contains_any_other_proposal) and
        not(x.references_proposal_ref)) implies e.same_account_commit_shape_valid,
      (x.parent_requires_component and x.committer_is_current_member and
        x.has_same_account_operation and not(x.committer_is_active_admin) and
        not(shapeOk)) implies
        (not(e.authorized) and e.authorization_failure),
      (not(x.has_same_account_operation)) implies not(e.same_account_commit_shape_valid)
    }
  })

  val NV_P_AD_SAMEACCOUNT_SHAPE_01 =
    s.same_account_events.indices().exists(i => {
      val e = s.same_account_events[i]
      val x = e.input
      and {
        x.has_same_account_operation,
        not(x.committer_is_active_admin),
        x.contains_app_data_update,
        e.authorization_failure,
        not(e.same_account_commit_shape_valid)
      }
    })

  // P-AD-SUPPORT-INVARIANT-01. account-devices-v1.md L112-L113/2: a Commit whose
  // resulting state requires 0x800d but has a current leaf that does not advertise
  // 0x800d is invalid and creates no candidate edge.
  val P_AD_SUPPORT_INVARIANT_01 = s.result_events.indices().forall(i => {
    val e = s.result_events[i]
    val x = e.input
    val supportOk =
      not(x.resulting_requires_component) or x.all_current_leaves_advertise_component
    val limitOk =
      not(x.resulting_requires_component) or x.max_account_leaf_count <= 20
    and {
      e.support_invariant_holds == supportOk,
      e.commit_valid == (supportOk and limitOk),
      e.creates_candidate_edge == (supportOk and limitOk),
      (x.resulting_requires_component and not(x.all_current_leaves_advertise_component)) implies
        (not(e.support_invariant_holds) and not(e.commit_valid) and
          not(e.creates_candidate_edge)),
      (not(x.resulting_requires_component)) implies e.support_invariant_holds,
      (x.resulting_requires_component and x.all_current_leaves_advertise_component and
        x.max_account_leaf_count <= 20) implies
        (e.commit_valid and e.creates_candidate_edge)
    }
  })

  val NV_P_AD_SUPPORT_INVARIANT_01 =
    s.result_events.indices().exists(i => {
      val e = s.result_events[i]
      val x = e.input
      and {
        x.resulting_requires_component,
        not(x.all_current_leaves_advertise_component),
        not(e.support_invariant_holds),
        not(e.commit_valid),
        not(e.creates_candidate_edge)
      }
    })

  // P-AD-LEAF-LIMIT-01. account-devices-v1.md L125-L127/1: while the resulting
  // state requires 0x800d, no account may have more than max_leaves_per_account
  // (20) current leaves; a Commit whose resulting state breaks the limit is invalid
  // and creates no candidate edge, including activation and admin commits.
  val P_AD_LEAF_LIMIT_01 = s.result_events.indices().forall(i => {
    val e = s.result_events[i]
    val x = e.input
    val limitOk =
      not(x.resulting_requires_component) or x.max_account_leaf_count <= 20
    val supportOk =
      not(x.resulting_requires_component) or x.all_current_leaves_advertise_component
    and {
      e.leaf_limit_holds == limitOk,
      e.commit_valid == (supportOk and limitOk),
      e.creates_candidate_edge == (supportOk and limitOk),
      (x.resulting_requires_component and x.max_account_leaf_count > 20) implies
        (not(e.leaf_limit_holds) and not(e.commit_valid) and
          not(e.creates_candidate_edge)),
      (x.resulting_requires_component and x.max_account_leaf_count == 20) implies
        e.leaf_limit_holds,
      (x.resulting_requires_component and x.committer_is_active_admin and
        x.max_account_leaf_count > 20) implies
        (not(e.commit_valid) and not(e.creates_candidate_edge)),
      (x.resulting_requires_component and x.is_same_account_commit and
        x.max_account_leaf_count > 20) implies
        (not(e.commit_valid) and not(e.creates_candidate_edge)),
      (x.resulting_requires_component and x.is_activation_commit and
        x.max_account_leaf_count > 20) implies
        (not(e.commit_valid) and not(e.creates_candidate_edge))
    }
  })

  val NV_P_AD_LEAF_LIMIT_01 =
    s.result_events.indices().exists(i => {
      val e = s.result_events[i]
      val x = e.input
      and {
        x.resulting_requires_component,
        x.max_account_leaf_count > 20,
        not(e.leaf_limit_holds),
        not(e.commit_valid),
        not(e.creates_candidate_edge)
      }
    })

  // P-AD-SENDER-RULES-01. account-devices-v1.md L155-L156/1, L159-L160/2,
  // L164-L165/3, L166-L168/4, L171-L175/5: receivers never reject for sender-side
  // rule violations; same-account Adds require authenticated user-approved devices
  // except in the founding Add Commit; committers never drop requirements to qualify
  // a device; founding creators may add their own account KeyPackages under ordinary
  // selection rules; same-account Removes follow only the three stated purposes.
  val P_AD_SENDER_RULES_01 = s.sender_events.indices().forall(i => {
    val e = s.sender_events[i]
    val x = e.input
    val addPermitted =
      (if (x.is_same_account_add_commit)
        (if (x.is_founding_add_commit) true else x.authenticated_device_approved)
       else true)
    val foundingPermitted =
      x.is_founding_add_commit and x.is_own_account_keypackage and
        x.ordinary_selection_rules_followed
    val purposeRecommended =
      x.remove_purpose == "user_decision" or
      x.remove_purpose == "device_request" or
      x.remove_purpose == "slot_gone_cleanup"
    and {
      not(e.receiver_rejection_permitted),
      (x.sender_rule_broken and x.receiver_rejects_for_sender_rule) implies
        not(e.receiver_rejection_permitted),
      e.same_account_add_commit_permitted == addPermitted,
      (x.is_same_account_add_commit and not(x.is_founding_add_commit) and
        not(x.authenticated_device_approved)) implies
        not(e.same_account_add_commit_permitted),
      (x.is_same_account_add_commit and not(x.is_founding_add_commit) and
        x.authenticated_device_approved) implies e.same_account_add_commit_permitted,
      (x.is_same_account_add_commit and x.is_founding_add_commit) implies
        e.same_account_add_commit_permitted,
      not(e.requirement_drop_permitted),
      (x.drops_or_omits_group_requirement and x.is_same_account_add_commit) implies
        not(e.requirement_drop_permitted),
      e.founding_own_account_add_permitted == foundingPermitted,
      (x.is_founding_add_commit and x.is_own_account_keypackage and
        x.ordinary_selection_rules_followed) implies
        e.founding_own_account_add_permitted,
      (not(x.is_founding_add_commit)) implies not(e.founding_own_account_add_permitted),
      (x.is_founding_add_commit and not(x.ordinary_selection_rules_followed)) implies
        not(e.founding_own_account_add_permitted),
      e.remove_purpose_recommended == purposeRecommended,
      (x.remove_purpose == "user_decision" or x.remove_purpose == "device_request" or
        x.remove_purpose == "slot_gone_cleanup") implies e.remove_purpose_recommended,
      (x.remove_purpose == "unrelated") implies not(e.remove_purpose_recommended)
    }
  })

  val NV_P_AD_SENDER_RULES_01 =
    s.sender_events.indices().exists(i => {
      val e = s.sender_events[i]
      val x = e.input
      and {
        x.is_same_account_add_commit,
        not(x.is_founding_add_commit),
        not(x.authenticated_device_approved),
        not(e.same_account_add_commit_permitted)
      }
    }) or
    s.sender_events.indices().exists(i => {
      val e = s.sender_events[i]
      val x = e.input
      and {
        x.drops_or_omits_group_requirement,
        x.is_same_account_add_commit,
        not(e.requirement_drop_permitted)
      }
    })

  // P-AD-ACTIVATION-01. account-devices-v1.md L186-L187/1, L193-L196/2: only an
  // active admin may commit the activation; an active admin's client should commit
  // it once every leaf advertises 0x800d, no leaf carries a 0x800d entry, and no
  // account has more than max_leaves_per_account leaves.
  val P_AD_ACTIVATION_01 = s.activation_events.indices().forall(i => {
    val e = s.activation_events[i]
    val x = e.input
    val ready =
      x.all_current_leaves_advertise_component and
        not(x.any_leaf_carries_800d_entry) and
        not(x.any_account_over_leaf_limit)
    val recommended =
      x.committer_is_active_admin and not(x.parent_requires_component) and ready
    and {
      e.activation_authorized == x.committer_is_active_admin,
      (x.changes_required_component_list and x.committer_is_active_admin) implies
        e.activation_authorized,
      (x.changes_required_component_list and not(x.committer_is_active_admin)) implies
        not(e.activation_authorized),
      e.activation_ready == ready,
      e.activation_recommended == recommended,
      (x.committer_is_active_admin and not(x.parent_requires_component) and
        x.all_current_leaves_advertise_component and
        not(x.any_leaf_carries_800d_entry) and
        not(x.any_account_over_leaf_limit)) implies e.activation_recommended,
      (not(x.committer_is_active_admin)) implies not(e.activation_recommended),
      (x.parent_requires_component) implies not(e.activation_recommended),
      (x.committer_is_active_admin and not(x.parent_requires_component) and
        not(x.all_current_leaves_advertise_component)) implies
        not(e.activation_recommended),
      (x.committer_is_active_admin and not(x.parent_requires_component) and
        x.any_leaf_carries_800d_entry) implies not(e.activation_recommended),
      (x.committer_is_active_admin and not(x.parent_requires_component) and
        x.any_account_over_leaf_limit) implies not(e.activation_recommended)
    }
  })

  val NV_P_AD_ACTIVATION_01 =
    s.activation_events.indices().exists(i => {
      val e = s.activation_events[i]
      val x = e.input
      and {
        x.committer_is_active_admin,
        not(x.parent_requires_component),
        x.changes_required_component_list,
        e.activation_authorized,
        e.activation_ready,
        e.activation_recommended
      }
    })

  // P-AD-REMOVAL-01. account-devices-v1.md L208/1, L208-L209/2, L210-L211/3:
  // once a group requires 0x800d it keeps requiring it for its lifetime; a Commit
  // from a requiring parent whose resulting state drops the requirement is invalid
  // and no member including an active admin is authorized to commit it; no
  // dictionary entry exists to remove and an AppDataUpdate remove targeting 0x800d
  // is invalid in such a group.
  val P_AD_REMOVAL_01 = s.removal_events.indices().forall(i => {
    val e = s.removal_events[i]
    val x = e.input
    val dropAttempt = x.would_drop_requirement or not(x.resulting_requires_component)
    val validOk = not(x.parent_requires_component and dropAttempt)
    val authorizedOk = not(x.parent_requires_component and dropAttempt)
    val updateInvalid =
      x.has_app_data_update_remove_targeting_800d and x.parent_requires_component
    and {
      e.commit_valid_for_requirement == validOk,
      e.requirement_removal_authorized == authorizedOk,
      e.appdata_update_remove_invalid == updateInvalid,
      (x.parent_requires_component and dropAttempt) implies
        (not(e.commit_valid_for_requirement) and
          not(e.requirement_removal_authorized)),
      (x.parent_requires_component and x.would_drop_requirement and
        x.committer_is_active_admin) implies
        (not(e.commit_valid_for_requirement) and
          not(e.requirement_removal_authorized)),
      (x.parent_requires_component and x.committer_is_active_admin and
        not(x.resulting_requires_component)) implies
        (not(e.commit_valid_for_requirement) and
          not(e.requirement_removal_authorized)),
      (x.parent_requires_component and x.has_app_data_update_remove_targeting_800d) implies
        e.appdata_update_remove_invalid,
      (not(x.parent_requires_component)) implies
        not(e.appdata_update_remove_invalid)
    }
  })

  val NV_P_AD_REMOVAL_01 =
    s.removal_events.indices().exists(i => {
      val e = s.removal_events[i]
      val x = e.input
      and {
        x.parent_requires_component,
        x.committer_is_active_admin,
        x.would_drop_requirement,
        not(e.commit_valid_for_requirement),
        not(e.requirement_removal_authorized)
      }
    })

  // P-AD-MIGRATION-01. account-devices-v1.md L235-L236/1: groups that do not
  // require 0x800d remain valid, and in them adding or removing a leaf of one's
  // own account follows the ordinary admin rules (the same-account component
  // authorizes nothing there).
  val P_AD_MIGRATION_01 = s.migration_events.indices().forall(i => {
    val e = s.migration_events[i]
    val x = e.input
    val authorizedOk =
      x.committer_is_current_member and x.credential_identity_matches_committer and
        x.target_other_leaf_same_account and
        (if (x.requires_component) true else x.committer_is_active_admin)
    and {
      e.group_remains_valid == x.group_otherwise_valid,
      (not(x.requires_component) and x.group_otherwise_valid) implies
        e.group_remains_valid,
      (not(x.requires_component) and not(x.group_otherwise_valid)) implies
        not(e.group_remains_valid),
      e.ordinary_admin_rules_apply == not(x.requires_component),
      e.component_authorizes_nothing == not(x.requires_component),
      (not(x.requires_component)) implies
        (e.ordinary_admin_rules_apply and e.component_authorizes_nothing),
      (x.requires_component) implies
        (not(e.ordinary_admin_rules_apply) and not(e.component_authorizes_nothing)),
      e.authorized == authorizedOk,
      (not(x.requires_component) and not(x.committer_is_active_admin) and
        x.committer_is_current_member and x.credential_identity_matches_committer and
        x.target_other_leaf_same_account) implies not(e.authorized),
      (not(x.requires_component) and x.committer_is_active_admin and
        x.committer_is_current_member and x.credential_identity_matches_committer and
        x.target_other_leaf_same_account) implies e.authorized,
      (x.requires_component and x.committer_is_current_member and
        x.credential_identity_matches_committer and
        x.target_other_leaf_same_account) implies e.authorized
    }
  })

  val NV_P_AD_MIGRATION_01 =
    s.migration_events.indices().exists(i => {
      val e = s.migration_events[i]
      val x = e.input
      and {
        not(x.requires_component),
        x.committer_is_active_admin,
        e.group_remains_valid,
        e.authorized,
        e.ordinary_admin_rules_apply,
        e.component_authorizes_nothing
      }
    })

  // ---- witness runs ----

  run PropertyWitness_P_AD_DATA_01 = init
    .then(attemptData(DataChoices.nth(0)))
    .then(attemptData(DataChoices.nth(1)))
    .then(attemptData(DataChoices.nth(2)))
    .then(attemptData(DataChoices.nth(3)))
    .then(attemptData(DataChoices.nth(4)))
    .then(attemptData(DataChoices.nth(5)))
    .then(attemptData(DataChoices.nth(6)))
    .then(attemptData(DataChoices.nth(7)))
    .then(attemptData(DataChoices.nth(8)))
    .then(attemptData(DataChoices.nth(9)))
    .then(attemptData(DataChoices.nth(10)))
    .then(attemptData(DataChoices.nth(11)))
    .then(attemptData(DataChoices.nth(12)))
    .then(attemptData(DataChoices.nth(13)))
    .then(attemptData(DataChoices.nth(14)))
    .then(attemptData(DataChoices.nth(15)))
    .then(attemptData(DataChoices.nth(16)))
    .then(attemptData(DataChoices.nth(17)))
    .expect(P_AD_DATA_01 and NV_P_AD_DATA_01 and
      s.data_events[0].producer_compliant and
      not(s.data_events[1].producer_compliant) and
      not(s.data_events[2].producer_compliant) and
      not(s.data_events[3].producer_compliant) and
      not(s.data_events[4].producer_compliant) and
      not(s.data_events[5].producer_compliant) and
      not(s.data_events[6].producer_compliant) and
      s.data_events[7].receiver_checks_location and
      not(s.data_events[8].receiver_checks_location) and
      s.data_events[9].receiver_checks_location and
      s.data_events[10].commit_invalid_for_result_state_entry and
      s.data_events[11].commit_invalid_for_result_state_entry and
      s.data_events[12].commit_invalid_for_result_state_entry and
      not(s.data_events[13].commit_invalid_for_result_state_entry) and
      s.data_events[14].welcome_rejected_for_groupinfo_entry and
      not(s.data_events[15].welcome_rejected_for_groupinfo_entry) and
      s.data_events[16].commit_invalid_for_appdataupdate_target and
      not(s.data_events[17].commit_invalid_for_appdataupdate_target))

  run PropertyWitness_P_AD_SAMEACCOUNT_AUTH_01 = init
    .then(attemptSameAccount(SameAccountChoices.nth(0)))
    .then(attemptSameAccount(SameAccountChoices.nth(1)))
    .then(attemptSameAccount(SameAccountChoices.nth(2)))
    .then(attemptSameAccount(SameAccountChoices.nth(3)))
    .then(attemptSameAccount(SameAccountChoices.nth(4)))
    .then(attemptSameAccount(SameAccountChoices.nth(5)))
    .then(attemptSameAccount(SameAccountChoices.nth(6)))
    .then(attemptSameAccount(SameAccountChoices.nth(7)))
    .then(attemptSameAccount(SameAccountChoices.nth(8)))
    .then(attemptSameAccount(SameAccountChoices.nth(9)))
    .then(attemptSameAccount(SameAccountChoices.nth(10)))
    .then(attemptSameAccount(SameAccountChoices.nth(11)))
    .then(attemptSameAccount(SameAccountChoices.nth(12)))
    .then(attemptSameAccount(SameAccountChoices.nth(13)))
    .then(attemptSameAccount(SameAccountChoices.nth(14)))
    .then(attemptSameAccount(SameAccountChoices.nth(15)))
    .then(attemptSameAccount(SameAccountChoices.nth(16)))
    .then(attemptSameAccount(SameAccountChoices.nth(17)))
    .expect(P_AD_SAMEACCOUNT_AUTH_01 and NV_P_AD_SAMEACCOUNT_AUTH_01 and
      s.same_account_events[0].authorized and
      s.same_account_events[0].same_account_commit_shape_valid and
      s.same_account_events[1].authorized and
      s.same_account_events[2].authorized and
      s.same_account_events[2].combine_with_other_operations_allowed and
      not(s.same_account_events[2].same_account_commit_shape_valid) and
      s.same_account_events[3].authorized and
      not(s.same_account_events[4].authorized) and
      not(s.same_account_events[4].combine_with_other_operations_allowed) and
      not(s.same_account_events[5].authorized) and
      not(s.same_account_events[11].authorized) and
      not(s.same_account_events[12].authorized) and
      not(s.same_account_events[13].add_capabilities_ok) and
      not(s.same_account_events[13].authorized) and
      not(s.same_account_events[14].authorized) and
      not(s.same_account_events[15].authorized) and
      not(s.same_account_events[16].authorized) and
      not(s.same_account_events[17].authorized))

  run PropertyWitness_P_AD_SAMEACCOUNT_SHAPE_01 = init
    .then(attemptSameAccount(SameAccountChoices.nth(0)))
    .then(attemptSameAccount(SameAccountChoices.nth(1)))
    .then(attemptSameAccount(SameAccountChoices.nth(2)))
    .then(attemptSameAccount(SameAccountChoices.nth(3)))
    .then(attemptSameAccount(SameAccountChoices.nth(5)))
    .then(attemptSameAccount(SameAccountChoices.nth(6)))
    .then(attemptSameAccount(SameAccountChoices.nth(7)))
    .then(attemptSameAccount(SameAccountChoices.nth(8)))
    .then(attemptSameAccount(SameAccountChoices.nth(9)))
    .then(attemptSameAccount(SameAccountChoices.nth(10)))
    .expect(P_AD_SAMEACCOUNT_SHAPE_01 and NV_P_AD_SAMEACCOUNT_SHAPE_01 and
      s.same_account_events[0].same_account_commit_shape_valid and
      not(s.same_account_events[2].same_account_commit_shape_valid) and
      s.same_account_events[3].same_account_commit_shape_valid and
      s.same_account_events[4].authorization_failure and
      s.same_account_events[5].authorization_failure and
      s.same_account_events[6].authorization_failure and
      s.same_account_events[7].authorization_failure and
      s.same_account_events[8].authorization_failure and
      s.same_account_events[9].authorization_failure and
      not(s.same_account_events[0].authorization_failure))

  run PropertyWitness_P_AD_SUPPORT_INVARIANT_01 = init
    .then(attemptResultState(ResultStateChoices.nth(0)))
    .then(attemptResultState(ResultStateChoices.nth(1)))
    .then(attemptResultState(ResultStateChoices.nth(2)))
    .then(attemptResultState(ResultStateChoices.nth(3)))
    .then(attemptResultState(ResultStateChoices.nth(4)))
    .then(attemptResultState(ResultStateChoices.nth(5)))
    .then(attemptResultState(ResultStateChoices.nth(6)))
    .then(attemptResultState(ResultStateChoices.nth(7)))
    .then(attemptResultState(ResultStateChoices.nth(8)))
    .expect(P_AD_SUPPORT_INVARIANT_01 and NV_P_AD_SUPPORT_INVARIANT_01 and
      s.result_events[0].support_invariant_holds and
      s.result_events[0].commit_valid and
      s.result_events[0].creates_candidate_edge and
      not(s.result_events[1].support_invariant_holds) and
      not(s.result_events[1].commit_valid) and
      not(s.result_events[1].creates_candidate_edge) and
      s.result_events[2].support_invariant_holds and
      s.result_events[2].commit_valid and
      not(s.result_events[7].support_invariant_holds) and
      not(s.result_events[8].support_invariant_holds) and
      not(s.result_events[8].commit_valid) and
      s.result_events[6].support_invariant_holds and
      s.result_events[6].commit_valid)

  run PropertyWitness_P_AD_LEAF_LIMIT_01 = init
    .then(attemptResultState(ResultStateChoices.nth(0)))
    .then(attemptResultState(ResultStateChoices.nth(1)))
    .then(attemptResultState(ResultStateChoices.nth(2)))
    .then(attemptResultState(ResultStateChoices.nth(3)))
    .then(attemptResultState(ResultStateChoices.nth(4)))
    .then(attemptResultState(ResultStateChoices.nth(5)))
    .then(attemptResultState(ResultStateChoices.nth(6)))
    .then(attemptResultState(ResultStateChoices.nth(7)))
    .then(attemptResultState(ResultStateChoices.nth(8)))
    .expect(P_AD_LEAF_LIMIT_01 and NV_P_AD_LEAF_LIMIT_01 and
      s.result_events[0].leaf_limit_holds and
      s.result_events[2].leaf_limit_holds and
      s.result_events[2].commit_valid and
      not(s.result_events[3].leaf_limit_holds) and
      not(s.result_events[3].commit_valid) and
      not(s.result_events[3].creates_candidate_edge) and
      not(s.result_events[4].leaf_limit_holds) and
      not(s.result_events[4].commit_valid) and
      not(s.result_events[5].leaf_limit_holds) and
      not(s.result_events[5].commit_valid) and
      s.result_events[6].leaf_limit_holds and
      s.result_events[6].commit_valid and
      not(s.result_events[7].leaf_limit_holds))

  run PropertyWitness_P_AD_SENDER_RULES_01 = init
    .then(attemptSender(SenderChoices.nth(0)))
    .then(attemptSender(SenderChoices.nth(1)))
    .then(attemptSender(SenderChoices.nth(2)))
    .then(attemptSender(SenderChoices.nth(3)))
    .then(attemptSender(SenderChoices.nth(4)))
    .then(attemptSender(SenderChoices.nth(5)))
    .then(attemptSender(SenderChoices.nth(6)))
    .then(attemptSender(SenderChoices.nth(7)))
    .expect(P_AD_SENDER_RULES_01 and NV_P_AD_SENDER_RULES_01 and
      not(s.sender_events[0].receiver_rejection_permitted) and
      s.sender_events[0].same_account_add_commit_permitted and
      not(s.sender_events[0].remove_purpose_recommended) and
      s.sender_events[1].same_account_add_commit_permitted and
      s.sender_events[1].remove_purpose_recommended and
      not(s.sender_events[2].same_account_add_commit_permitted) and
      s.sender_events[2].remove_purpose_recommended and
      s.sender_events[3].same_account_add_commit_permitted and
      s.sender_events[3].founding_own_account_add_permitted and
      s.sender_events[3].remove_purpose_recommended and
      s.sender_events[4].same_account_add_commit_permitted and
      not(s.sender_events[4].founding_own_account_add_permitted) and
      not(s.sender_events[5].requirement_drop_permitted) and
      not(s.sender_events[6].requirement_drop_permitted) and
      not(s.sender_events[7].remove_purpose_recommended) and
      not(s.sender_events[1].requirement_drop_permitted))

  run PropertyWitness_P_AD_ACTIVATION_01 = init
    .then(attemptActivation(ActivationChoices.nth(0)))
    .then(attemptActivation(ActivationChoices.nth(1)))
    .then(attemptActivation(ActivationChoices.nth(2)))
    .then(attemptActivation(ActivationChoices.nth(3)))
    .then(attemptActivation(ActivationChoices.nth(4)))
    .then(attemptActivation(ActivationChoices.nth(5)))
    .then(attemptActivation(ActivationChoices.nth(6)))
    .then(attemptActivation(ActivationChoices.nth(7)))
    .expect(P_AD_ACTIVATION_01 and NV_P_AD_ACTIVATION_01 and
      s.activation_events[0].activation_authorized and
      s.activation_events[0].activation_ready and
      s.activation_events[0].activation_recommended and
      not(s.activation_events[1].activation_authorized) and
      not(s.activation_events[1].activation_recommended) and
      not(s.activation_events[2].activation_ready) and
      not(s.activation_events[2].activation_recommended) and
      not(s.activation_events[3].activation_ready) and
      not(s.activation_events[4].activation_ready) and
      s.activation_events[5].activation_authorized and
      not(s.activation_events[5].activation_recommended) and
      not(s.activation_events[6].activation_authorized) and
      not(s.activation_events[7].activation_authorized))

  run PropertyWitness_P_AD_REMOVAL_01 = init
    .then(attemptRemoval(RemovalChoices.nth(0)))
    .then(attemptRemoval(RemovalChoices.nth(1)))
    .then(attemptRemoval(RemovalChoices.nth(2)))
    .then(attemptRemoval(RemovalChoices.nth(3)))
    .then(attemptRemoval(RemovalChoices.nth(4)))
    .then(attemptRemoval(RemovalChoices.nth(5)))
    .then(attemptRemoval(RemovalChoices.nth(6)))
    .expect(P_AD_REMOVAL_01 and NV_P_AD_REMOVAL_01 and
      s.removal_events[0].commit_valid_for_requirement and
      s.removal_events[0].requirement_removal_authorized and
      not(s.removal_events[1].commit_valid_for_requirement) and
      not(s.removal_events[1].requirement_removal_authorized) and
      not(s.removal_events[2].commit_valid_for_requirement) and
      not(s.removal_events[2].requirement_removal_authorized) and
      not(s.removal_events[3].commit_valid_for_requirement) and
      not(s.removal_events[3].requirement_removal_authorized) and
      s.removal_events[4].appdata_update_remove_invalid and
      s.removal_events[5].commit_valid_for_requirement and
      not(s.removal_events[5].appdata_update_remove_invalid) and
      s.removal_events[6].commit_valid_for_requirement)

  run PropertyWitness_P_AD_MIGRATION_01 = init
    .then(attemptMigration(MigrationChoices.nth(0)))
    .then(attemptMigration(MigrationChoices.nth(1)))
    .then(attemptMigration(MigrationChoices.nth(2)))
    .then(attemptMigration(MigrationChoices.nth(3)))
    .then(attemptMigration(MigrationChoices.nth(4)))
    .then(attemptMigration(MigrationChoices.nth(5)))
    .then(attemptMigration(MigrationChoices.nth(6)))
    .then(attemptMigration(MigrationChoices.nth(7)))
    .then(attemptMigration(MigrationChoices.nth(8)))
    .then(attemptMigration(MigrationChoices.nth(9)))
    .expect(P_AD_MIGRATION_01 and NV_P_AD_MIGRATION_01 and
      s.migration_events[0].group_remains_valid and
      s.migration_events[0].ordinary_admin_rules_apply and
      s.migration_events[0].component_authorizes_nothing and
      s.migration_events[0].authorized and
      s.migration_events[1].group_remains_valid and
      s.migration_events[1].ordinary_admin_rules_apply and
      s.migration_events[1].component_authorizes_nothing and
      not(s.migration_events[1].authorized) and
      not(s.migration_events[2].ordinary_admin_rules_apply) and
      not(s.migration_events[2].component_authorizes_nothing) and
      s.migration_events[2].authorized and
      not(s.migration_events[3].group_remains_valid) and
      not(s.migration_events[4].group_remains_valid) and
      not(s.migration_events[5].authorized) and
      not(s.migration_events[6].authorized) and
      not(s.migration_events[7].authorized) and
      not(s.migration_events[8].authorized) and
      not(s.migration_events[9].authorized))
}
