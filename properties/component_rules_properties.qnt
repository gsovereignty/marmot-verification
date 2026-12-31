// Component-rules properties over the recorded event-template slice.
// Each predicate is an independent restatement of the cited app-components/README.md,
// admin-policy-v1.md and group-lifecycle-v1.md clauses; it does not call the model's
// decision helpers.
module component_rules_properties {
  import types.* from "../protocol/types"
  import component_rules.* from "../protocol/component_rules"

  // P-COMP-PLACEMENT-01. app-components/README.md L104-L105/4: an AppDataUpdate
  // targets only the GroupContext dictionary and MUST NOT be used or reinterpreted
  // as an update mechanism for a LeafNode, KeyPackage, or GroupInfo component.
  val P_COMP_PLACEMENT_01 = s.placement_events.indices().forall(i => {
    val e = s.placement_events[i]
    val x = e.input
    val validPlacement =
      x.update_mechanism != "app_data_update" or x.target_location == "groupcontext"
    and {
      e.placement_valid == validPlacement,
      not(e.reinterpreted),
      (x.target_location != "groupcontext") implies not(e.reinterpreted),
      (x.update_mechanism == "app_data_update" and x.target_location != "groupcontext")
        implies not(e.placement_valid)
    }
  })

  val NV_P_COMP_PLACEMENT_01 = s.placement_events.indices().exists(i => {
    val e = s.placement_events[i]
    val x = e.input
    e.placement_valid and x.update_mechanism == "app_data_update" and
      x.target_location == "groupcontext" and not(e.reinterpreted)
  })

  // P-COMP-NEGOTIATION-01. app-components/README.md L113-L114/1,/1.2,
  // L123-L124/4,/4.2, L128-L129/5: implementations advertising app_data_dictionary
  // understand and advertise app_components and understand safe_aad; current-profile
  // KeyPackages advertise the app_data_update proposal; new groups require that
  // proposal and marmot.group.lifecycle.v1 (0x800c) with active state.
  val P_COMP_NEGOTIATION_01 = s.negotiation_events.indices().forall(i => {
    val e = s.negotiation_events[i]
    val x = e.input
    val implementationOk =
      not(x.advertises_app_data_dictionary) or
        (x.understands_app_components and x.advertises_app_components and
          x.understands_safe_aad)
    val keyPackageOk =
      not(x.is_current_profile_keypackage) or x.advertises_app_data_update_proposal
    val newGroupOk =
      not(x.is_new_group) or
        (x.requires_app_data_update_proposal and x.requires_lifecycle_0x800c and
          x.lifecycle_state_active)
    and {
      e.implementation_compliant == implementationOk,
      e.keypackage_compliant == keyPackageOk,
      e.new_group_compliant == newGroupOk,
      (x.advertises_app_data_dictionary and
        (not(x.understands_app_components) or not(x.advertises_app_components) or
          not(x.understands_safe_aad))) implies not(e.implementation_compliant),
      (x.is_current_profile_keypackage and
        not(x.advertises_app_data_update_proposal)) implies not(e.keypackage_compliant),
      (x.is_new_group and
        (not(x.requires_app_data_update_proposal) or
          not(x.requires_lifecycle_0x800c) or not(x.lifecycle_state_active)))
        implies not(e.new_group_compliant)
    }
  })

  val NV_P_COMP_NEGOTIATION_01 = s.negotiation_events.indices().exists(i => {
    val e = s.negotiation_events[i]
    e.implementation_compliant and e.keypackage_compliant and e.new_group_compliant
  })

  // P-COMP-SUPPORT-01. app-components/README.md L146-L147/1, L149/3, L149-L151/4,
  // L151-L153/5, L156-L157/6: replacement LeafNodes advertise every supported id
  // and every required id, clients never advertise unsupported ids, stop advertising
  // dropped ids in new KeyPackages and in next replacement LeafNodes where not
  // required, never drop a required id while a member, and replace a stale own leaf.
  val P_COMP_SUPPORT_01 = s.support_events.indices().forall(i => {
    val e = s.support_events[i]
    val x = e.input
    and {
      not(e.advertised_unsupported),
      x.advertises_unsupported_choice implies not(e.advertised_unsupported),
      (x.event_kind == "replacement_leafnode") implies
        e.replacement_advertises_all_supported,
      (x.event_kind == "replacement_leafnode" and
        x.replacement_misses_supported_choice) implies
        e.replacement_advertises_all_supported,
      (x.event_kind == "new_keypackage" and x.drops_support) implies
        e.stops_advertising_dropped,
      (x.event_kind == "drop_support" and x.drops_support and
        not(x.group_requires_component)) implies e.stops_advertising_dropped,
      not(e.dropped_required_support),
      (x.event_kind == "drop_support" and x.drops_required_choice and
        x.group_requires_component) implies not(e.dropped_required_support),
      (x.event_kind == "drop_support" and x.drops_support and
        x.group_requires_component) implies not(e.dropped_required_support),
      (x.event_kind == "stale_own_leaf" and x.leaf_stale) implies
        e.replaces_stale_leaf
    }
  })

  val NV_P_COMP_SUPPORT_01 = s.support_events.indices().exists(i => {
    val e = s.support_events[i]
    val x = e.input
    x.event_kind == "replacement_leafnode" and
      x.replacement_misses_supported_choice and
      e.replacement_advertises_all_supported and not(e.advertised_unsupported)
  })

  // P-COMP-ACTIVATION-01. app-components/README.md L173-L174/2, L178-L179/3,
  // L197-L199/6,/6.2: activating a component with no GroupContext data removes a
  // pre-existing opaque entry in the same Commit; no client activates unless its
  // user or the component's own document asks; a component whose required status
  // affects validation or state selection forbids removal and names the deciding
  // state's GroupContext.
  val P_COMP_ACTIVATION_01 = s.activation_events.indices().forall(i => {
    val e = s.activation_events[i]
    val x = e.input
    val policyOk =
      not(x.required_status_affects_validation_selection) or
        (x.document_forbids_removal and x.document_declares_deciding_state)
    and {
      e.opaque_entry_removed,
      (not(x.has_groupcontext_data) and x.preexisting_opaque_entry) implies
        e.opaque_entry_removed,
      e.activation_permitted == x.user_or_document_requests,
      not(e.activated_without_request),
      not(x.user_or_document_requests) implies
        (not(e.activation_permitted) and not(e.activated_without_request)),
      e.component_policy_compliant == policyOk,
      (x.required_status_affects_validation_selection and
        not(x.document_forbids_removal)) implies not(e.component_policy_compliant),
      (x.required_status_affects_validation_selection and
        not(x.document_declares_deciding_state)) implies not(e.component_policy_compliant)
    }
  })

  val NV_P_COMP_ACTIVATION_01 = s.activation_events.indices().exists(i => {
    val e = s.activation_events[i]
    val x = e.input
    not(x.has_groupcontext_data) and x.preexisting_opaque_entry and
      e.opaque_entry_removed and e.activation_permitted and
      not(e.activated_without_request)
  })

  // P-COMP-COMMON-AUTH-01. app-components/README.md L245-L246/4, L247/5,
  // L374/1: for admin-gated components an inline AppDataUpdate sender is an active
  // admin; required GroupContext state is not removed while its component remains
  // required; opaque GroupContext update proposal sender and committer are each
  // active admins.
  val P_COMP_COMMON_AUTH_01 = s.common_auth_events.indices().forall(i => {
    val e = s.common_auth_events[i]
    val x = e.input
    and {
      x.is_opaque_id implies
        (e.admin_authorized == (x.sender_active_admin and x.committer_active_admin)),
      (x.admin_gated_component and x.inline_update) implies
        (e.admin_authorized == (x.sender_active_admin and x.committer_active_admin)),
      (x.admin_gated_component and x.inline_update and not(x.sender_active_admin))
        implies not(e.admin_authorized),
      (x.is_opaque_id and not(x.committer_active_admin)) implies
        not(e.admin_authorized),
      e.required_removal_allowed ==
        not(x.remove_required_component and x.component_stays_required),
      (x.remove_required_component and x.component_stays_required) implies
        not(e.required_removal_allowed)
    }
  })

  val NV_P_COMP_COMMON_AUTH_01 = s.common_auth_events.indices().exists(i => {
    val e = s.common_auth_events[i]
    val x = e.input
    x.is_opaque_id and x.sender_active_admin and x.committer_active_admin and
      e.admin_authorized and e.required_removal_allowed
  })

  // P-COMP-DIFF-01. app-components/README.md L274-L275/2.2: a component that
  // defines diff-style updates must explicitly document the rule, define how the
  // update applies to the candidate parent's state, and make the result independent
  // of operation order.
  val P_COMP_DIFF_01 = s.diff_rule_events.indices().forall(i => {
    val e = s.diff_rule_events[i]
    val x = e.input
    val documentedOk =
      not(x.diff_style) or
        (x.explicitly_documented and x.defines_application_from_parent)
    val orderOk =
      not(x.diff_style) or x.result_first_order == x.result_second_order
    and {
      e.documented_rule_valid == documentedOk,
      e.order_independent == orderOk,
      (x.diff_style and not(x.explicitly_documented)) implies
        not(e.documented_rule_valid),
      (x.diff_style and not(x.defines_application_from_parent)) implies
        not(e.documented_rule_valid),
      (x.diff_style and x.result_first_order != x.result_second_order) implies
        not(e.order_independent)
    }
  })

  val NV_P_COMP_DIFF_01 = s.diff_rule_events.indices().exists(i => {
    val e = s.diff_rule_events[i]
    val x = e.input
    x.diff_style and x.explicitly_documented and
      x.defines_application_from_parent and e.documented_rule_valid and
      e.order_independent
  })

  // P-COMP-INDEP-01. app-components/README.md L278-L279/4: update rules are
  // deterministic and MUST NOT read local wall-clock time, transport state, random
  // numbers, local UI state, or local storage order.
  val P_COMP_INDEP_01 = s.update_indep_events.indices().forall(i => {
    val e = s.update_indep_events[i]
    val x = e.input
    val forbidden =
      x.reads_wall_clock or x.reads_transport_state or x.reads_random or
        x.reads_local_ui or x.reads_local_storage_order
    and {
      e.forbidden_reader == forbidden,
      e.reads_only_allowed_inputs == not(forbidden),
      x.reads_wall_clock implies e.forbidden_reader,
      x.reads_transport_state implies e.forbidden_reader,
      x.reads_random implies e.forbidden_reader,
      x.reads_local_ui implies e.forbidden_reader,
      x.reads_local_storage_order implies e.forbidden_reader,
      e.reads_only_allowed_inputs implies not(forbidden)
    }
  })

  val NV_P_COMP_INDEP_01 = s.update_indep_events.indices().exists(i => {
    val e = s.update_indep_events[i]
    val x = e.input
    x.reads_wall_clock and e.forbidden_reader and
      not(e.reads_only_allowed_inputs)
  })

  // P-COMP-UPDATE-FORM-01. app-components/README.md L281/5 and L505/3:
  // AppDataUpdate proposals MAY appear inline in a Commit or as standalone MLS
  // proposals later referenced by a Commit.
  val P_COMP_UPDATE_FORM_01 = s.update_form_events.indices().forall(i => {
    val e = s.update_form_events[i]
    val x = e.input
    val acceptedForm =
      (x.form == "inline" and x.otherwise_valid) or
        (x.form == "standalone_referenced" and x.otherwise_valid and
          x.referenced_by_commit)
    and {
      e.proposal_form_accepted == acceptedForm,
      (x.form == "inline" and x.otherwise_valid) implies e.proposal_form_accepted,
      (x.form == "standalone_referenced" and x.otherwise_valid and
        x.referenced_by_commit) implies e.proposal_form_accepted,
      (x.form == "standalone_referenced" and not(x.referenced_by_commit)) implies
        not(e.proposal_form_accepted),
      (x.form == "standalone_unreferenced") implies not(e.proposal_form_accepted),
      not(x.otherwise_valid) implies not(e.proposal_form_accepted)
    }
  })

  val NV_P_COMP_UPDATE_FORM_01 = s.update_form_events.indices().exists(i => {
    val e = s.update_form_events[i]
    val x = e.input
    x.form == "inline" and x.otherwise_valid and e.proposal_form_accepted
  })

  // P-COMP-REMOVE-01. app-components/README.md L309/1, L310-L312/2, L330/13:
  // removal of required GroupContext state leaves its component out of the resulting
  // required list; one authorized Commit may atomically stop requiring a component
  // and remove it unless the owning component freezes stricter sequencing; removal
  // of 0x0001 is rejected.
  val P_COMP_REMOVE_01 = s.removal_rule_events.indices().forall(i => {
    val e = s.removal_rule_events[i]
    val x = e.input
    val clearsRequired =
      not(x.removes_groupcontext_entry and x.component_required_now) or
        not(x.result_required_list_contains)
    val atomicAllowed =
      not(x.same_commit_drops_required_and_removes and
        x.owning_document_freezes_sequencing)
    val policyOk =
      not(x.required_status_affects_validation_selection) or
        (x.document_forbids_removal and x.document_declares_deciding_state)
    and {
      e.required_state_removal_clears_required_list == clearsRequired,
      e.atomic_same_commit_allowed == atomicAllowed,
      e.policy_compliant == policyOk,
      e.special_0x0001_removal_rejected ==
        (x.component_id == "0x0001" and x.removes_groupcontext_entry),
      (x.removes_groupcontext_entry and x.component_required_now and
        x.result_required_list_contains) implies
        not(e.required_state_removal_clears_required_list),
      (x.same_commit_drops_required_and_removes and
        x.owning_document_freezes_sequencing) implies not(e.atomic_same_commit_allowed),
      (x.component_id == "0x0001" and x.removes_groupcontext_entry) implies
        e.special_0x0001_removal_rejected
    }
  })

  val NV_P_COMP_REMOVE_01 = s.removal_rule_events.indices().exists(i => {
    val e = s.removal_rule_events[i]
    val x = e.input
    x.removes_groupcontext_entry and x.component_required_now and
      not(x.result_required_list_contains) and
      e.required_state_removal_clears_required_list
  })

  // P-COMP-DETERM-01. app-components/README.md L319/1, L325-L326/2: for a given
  // authenticated state, component checks agree on receipt, replay and reopening
  // stored state; the rule choice does not depend on locally installed features,
  // trust decisions or which client produced the bytes.
  val P_COMP_DETERM_01 = and {
    s.check_agreement_events.indices().forall(i =>
      s.check_agreement_events[i].context_independent),
    s.check_agreement_events.indices().forall(i =>
      s.check_agreement_events.indices().forall(j =>
        (s.check_agreement_events[i].input.state_digest ==
          s.check_agreement_events[j].input.state_digest) implies
          (s.check_agreement_events[i].outcome ==
            s.check_agreement_events[j].outcome))),
    s.check_agreement_events.indices().forall(i =>
      s.check_agreement_events[i].input.use_local_context_choice implies
        s.check_agreement_events[i].context_independent),
    s.check_agreement_events.indices().forall(i =>
      s.check_agreement_events[i].input.path == "receipt" or
        s.check_agreement_events[i].input.path == "replay" or
        s.check_agreement_events[i].input.path == "reopen" or
        not(s.check_agreement_events[i].context_independent))
  }

  val NV_P_COMP_DETERM_01 = s.check_agreement_events.indices().exists(i => {
    val e = s.check_agreement_events[i]
    val x = e.input
    x.path == "receipt" and x.use_local_context_choice and e.context_independent
  })

  // P-COMP-SPECIAL-ID-01. app-components/README.md L330/12, L331/14, L332/15,
  // L346/16, L405/7: 0x0001 requires a valid ComponentsList and rejects removal;
  // 0x0002 rejects GroupContext safe_aad including an empty list; 0x0004 accepts an
  // empty KeyPackage entry as last-resort marker and rejects a nonempty one, while
  // other locations stay opaque; requirements for 0x0000, 0x0003, 0x0005, 0x800a,
  // 0x0004, 0x8013 and 0x8014 are rejected.
  val P_COMP_SPECIAL_ID_01 = s.special_id_events.indices().forall(i => {
    val e = s.special_id_events[i]
    val x = e.input
    val forbiddenReq =
      x.operation == "requirement" and
        (x.component_id == "0x0000" or x.component_id == "0x0003" or
          x.component_id == "0x0005" or x.component_id == "0x800a" or
          x.component_id == "0x0004" or x.component_id == "0x8013" or
          x.component_id == "0x8014")
    val is0x0001ContextList =
      x.component_id == "0x0001" and x.location == "groupcontext" and
        (x.operation == "entry_value" or x.operation == "update")
    val isKeyPackage0x0004Entry =
      x.component_id == "0x0004" and x.location == "keypackage" and
        x.operation == "entry_value"
    and {
      forbiddenReq implies not(e.accepted),
      (x.component_id == "0x8013" and x.operation == "requirement") implies
        not(e.accepted),
      (x.component_id == "0x8014" and x.operation == "requirement") implies
        not(e.accepted),
      is0x0001ContextList implies (e.accepted == x.payload_components_list_valid),
      is0x0001ContextList implies e.components_list_required,
      (x.component_id == "0x0001" and x.location == "groupcontext" and
        x.operation == "removal") implies not(e.accepted),
      (x.component_id == "0x0002" and x.location == "groupcontext") implies
        not(e.accepted),
      isKeyPackage0x0004Entry implies
        (e.accepted == (x.empty_entry and not(x.nonempty_entry))),
      (isKeyPackage0x0004Entry and x.nonempty_entry) implies not(e.accepted),
      (isKeyPackage0x0004Entry and x.empty_entry and not(x.nonempty_entry)) implies
        e.marks_last_resort,
      (x.location != "keypackage" or x.component_id != "0x0004") implies
        not(e.marks_last_resort)
    }
  })

  val NV_P_COMP_SPECIAL_ID_01 = s.special_id_events.indices().exists(i => {
    val e = s.special_id_events[i]
    val x = e.input
    x.component_id == "0x0001" and x.operation == "entry_value" and
      x.payload_components_list_valid and e.accepted and e.components_list_required
  })

  // P-COMP-OPAQUE-01. app-components/README.md L353-L354/7, L356-L357/8,
  // L358-L359/9, L364/11: new optional components preserve the opaque rule until
  // negotiated; opaque presence, absence, placement, contents or advertisement
  // mismatch does not by itself invalidate; rewrites preserve bytes without parsing,
  // normalizing, sorting, partially copying or re-encoding; local refusal does not
  // veto an otherwise valid shared transition.
  val P_COMP_OPAQUE_01 = s.opaque_handling_events.indices().forall(i => {
    val e = s.opaque_handling_events[i]
    val x = e.input
    val expectedRule = (
      if (x.is_new_optional_component and x.unrequired) true
      else x.opaque_rule_preserved_choice)
    and {
      e.opaque_rule_applied == expectedRule,
      (x.is_new_optional_component and x.unrequired) implies e.opaque_rule_applied,
      e.object_valid == not(x.other_validation_failure),
      (not(x.other_validation_failure) and
        (x.opaque_entry_present or x.opaque_entry_absent or x.placement_mismatch or
          x.contents_mismatch_advert)) implies e.object_valid,
      (x.opaque_entry_present and x.placement_mismatch and
        x.contents_mismatch_advert and not(x.other_validation_failure)) implies
        e.object_valid,
      e.bytes_preserved_exactly,
      (x.rewrite_attempt and x.parsed_or_normalized_choice) implies
        e.bytes_preserved_exactly,
      not(e.transition_vetoed),
      (x.local_refusal_choice and x.transition_otherwise_valid) implies
        not(e.transition_vetoed)
    }
  })

  val NV_P_COMP_OPAQUE_01 = s.opaque_handling_events.indices().exists(i => {
    val e = s.opaque_handling_events[i]
    val x = e.input
    x.is_new_optional_component and x.unrequired and
      not(x.opaque_rule_preserved_choice) and e.opaque_rule_applied and
      e.object_valid and e.bytes_preserved_exactly
  })

  // P-COMP-OPAQUE-USE-01. app-components/README.md L362-L363/10: a client validates
  // optional data under its owning rules before using it, including for invitation
  // selection, pinning or key transfer; invalid data supplies no verified value.
  val P_COMP_OPAQUE_USE_01 = s.optional_use_events.indices().forall(i => {
    val e = s.optional_use_events[i]
    val x = e.input
    and {
      e.validated_before_use,
      (x.use_requested and x.used_for_invitation_selection) implies
        e.validated_before_use,
      (x.use_requested and x.used_for_pinning) implies e.validated_before_use,
      (x.use_requested and x.used_for_key_transfer) implies e.validated_before_use,
      e.verified_value_available == x.optional_data_valid_under_owning_rules,
      e.use_permitted ==
        (x.use_requested and x.optional_data_valid_under_owning_rules),
      (x.use_requested and not(x.optional_data_valid_under_owning_rules)) implies
        (not(e.use_permitted) and not(e.verified_value_available)),
      (x.use_requested and x.optional_data_valid_under_owning_rules) implies
        e.use_permitted
    }
  })

  val NV_P_COMP_OPAQUE_USE_01 = s.optional_use_events.indices().exists(i => {
    val e = s.optional_use_events[i]
    val x = e.input
    x.used_for_invitation_selection and x.use_requested and
      e.validated_before_use and e.use_permitted
  })

  // P-COMP-OPAQUE-UPDATE-01. app-components/README.md L376-L377/2, L378-L379/3,
  // L382/4,/4.2, L399-L401/3: update replaces the whole entry with exactly the
  // supplied bytes; remove deletes an existing entry and fails when absent; a
  // GroupContextExtensions proposal does not add, remove or change the dictionary
  // when current or proposed GroupContext requires app_data_update; clients never
  // send and reject all AppEphemeral proposals; conformance cases reject non-admin
  // proposals even when an admin references them, non-admin commits, two operations
  // on the same id, removal of an absent entry, and dictionary changes via
  // GroupContextExtensions while AppDataUpdate is required.
  val P_COMP_OPAQUE_UPDATE_01 = s.opaque_update_events.indices().forall(i => {
    val e = s.opaque_update_events[i]
    val x = e.input
    val authorized =
      x.proposal_sender_active_admin and x.committer_active_admin and
        x.operations_same_id <= 1
    val baseSuccess =
      x.operation == "update" or
        (x.operation == "remove" and x.entry_present) or
        (x.operation == "group_context_extensions" and
          not(x.app_data_update_required and x.dictionary_change_attempt))
    and {
      e.operation_succeeds == (baseSuccess and authorized),
      x.operation == "update" implies
        (e.entry_value_after == x.supplied_value and not(e.entry_deleted) and
          not(e.dictionary_changed) and not(e.remove_failed_absent)),
      (x.operation == "remove" and x.entry_present) implies
        (e.operation_succeeds == authorized),
      (x.operation == "remove" and x.entry_present) implies
        (e.entry_deleted and not(e.remove_failed_absent)),
      (x.operation == "remove" and not(x.entry_present)) implies
        (e.remove_failed_absent and not(e.operation_succeeds) and not(e.entry_deleted)),
      (x.operation == "group_context_extensions" and x.app_data_update_required and
        x.dictionary_change_attempt) implies
        (not(e.operation_succeeds) and not(e.dictionary_changed)),
      (x.operation == "group_context_extensions" and x.dictionary_change_attempt and
        not(x.app_data_update_required)) implies e.dictionary_changed,
      (x.operation == "group_context_extensions" and
        not(x.dictionary_change_attempt)) implies not(e.dictionary_changed),
      (x.operation == "app_ephemeral_send" or x.operation == "app_ephemeral_receive")
        implies (not(e.operation_succeeds) and not(e.ephemeral_accepted) and
          not(e.ephemeral_sent)),
      (not(x.proposal_sender_active_admin) and x.referenced_by_admin) implies
        not(e.operation_succeeds),
      not(x.committer_active_admin) implies not(e.operation_succeeds),
      x.operations_same_id > 1 implies not(e.operation_succeeds)
    }
  })

  val NV_P_COMP_OPAQUE_UPDATE_01 = s.opaque_update_events.indices().exists(i => {
    val e = s.opaque_update_events[i]
    val x = e.input
    x.operation == "update" and e.operation_succeeds and
      e.entry_value_after == x.supplied_value and not(e.entry_deleted)
  })

  // P-COMP-CONF-ACTIVATION-01. app-components/README.md L407/8, L408/9: during
  // 0x800d activation with every leaf advertising support, a stray entry in
  // GroupContext without same-Commit removal or on an unchanged leaf is rejected;
  // clean leaves with a stray GroupContext entry and its removal in either proposal
  // order are accepted; a subsequent update under that id is rejected.
  val P_COMP_CONF_ACTIVATION_01 = s.conf_activation_events.indices().forall(i => {
    val e = s.conf_activation_events[i]
    val x = e.input
    val accept = (
      x.activation_attempt and x.every_leaf_advertises and
        not(x.stray_unchanged_leaf_entry) and
        (not(x.stray_groupcontext_entry) or x.removal_included_in_commit))
    val strayGcRemovedFirst =
      x.activation_attempt and x.every_leaf_advertises and
        not(x.stray_unchanged_leaf_entry) and x.stray_groupcontext_entry and
        x.removal_included_in_commit and x.proposal_removal_first
    val strayGcRemovedSecond =
      x.activation_attempt and x.every_leaf_advertises and
        not(x.stray_unchanged_leaf_entry) and x.stray_groupcontext_entry and
        x.removal_included_in_commit and not(x.proposal_removal_first)
    and {
      e.activation_accepted == accept,
      x.stray_unchanged_leaf_entry implies not(e.activation_accepted),
      (x.stray_groupcontext_entry and not(x.removal_included_in_commit)) implies
        not(e.activation_accepted),
      strayGcRemovedFirst implies e.activation_accepted,
      strayGcRemovedSecond implies e.activation_accepted,
      not(e.subsequent_update_accepted),
      x.subsequent_update_attempt implies not(e.subsequent_update_accepted)
    }
  })

  val NV_P_COMP_CONF_ACTIVATION_01 = s.conf_activation_events.indices().exists(i => {
    val e = s.conf_activation_events[i]
    val x = e.input
    x.stray_groupcontext_entry and x.removal_included_in_commit and
      x.proposal_removal_first and e.activation_accepted
  })

  // P-COMP-CONF-WRAPKEY-01. app-components/README.md L409-L410/10: a KeyPackage
  // advertising 0x8014 with a one-byte 00 wrap key is rejected as a candidate by a
  // supporting inviter; both receivers accept an otherwise valid Add and an
  // otherwise valid Welcome carrying the same stray GroupInfo entry; neither uses
  // those bytes as a key.
  val P_COMP_CONF_WRAPKEY_01 = s.conf_wrapkey_events.indices().forall(i => {
    val e = s.conf_wrapkey_events[i]
    val x = e.input
    val rejectForSupportingInviter =
      x.supporting_inviter and x.advertises_0x8014 and x.wrap_key_one_byte_00
    and {
      e.candidate_accepted ==
        (x.candidate_otherwise_valid and not(rejectForSupportingInviter)),
      rejectForSupportingInviter implies not(e.candidate_accepted),
      (not(rejectForSupportingInviter) and x.candidate_otherwise_valid) implies
        e.candidate_accepted,
      e.add_accepted == x.candidate_otherwise_valid,
      (x.advertises_0x8014 and x.wrap_key_one_byte_00 and x.candidate_otherwise_valid)
        implies e.add_accepted,
      e.welcome_accepted == x.welcome_otherwise_valid,
      (x.stray_groupinfo_entry and x.welcome_otherwise_valid) implies
        e.welcome_accepted,
      not(e.bytes_used_as_key),
      (x.advertises_0x8014 and x.wrap_key_one_byte_00) implies
        not(e.bytes_used_as_key)
    }
  })

  val NV_P_COMP_CONF_WRAPKEY_01 = s.conf_wrapkey_events.indices().exists(i => {
    val e = s.conf_wrapkey_events[i]
    val x = e.input
    x.supporting_inviter and x.advertises_0x8014 and x.wrap_key_one_byte_00 and
      not(e.candidate_accepted) and e.add_accepted and not(e.bytes_used_as_key)
  })

  // P-COMP-REQUIRED-SET-01. app-components/README.md L496-L498/4, L501/5,
  // L503/2: admin-policy and at least one account identity proof component are
  // required for every Marmot group; nostr routing is required for Nostr-routed
  // groups; the retired agent-text-stream component must not be included in new
  // groups.
  val P_COMP_REQUIRED_SET_01 = s.required_set_events.indices().forall(i => {
    val e = s.required_set_events[i]
    val x = e.input
    val compliant =
      x.requires_admin_policy and
        (x.requires_identity_proof_v2 or x.requires_identity_proof_v3) and
        (x.group_kind != "nostr_routed" or x.requires_nostr_routing) and
        not(x.group_kind == "new_group" and x.includes_retired_agent_text_stream)
    val retiredInNew =
      x.group_kind == "new_group" and x.includes_retired_agent_text_stream
    and {
      e.requirements_compliant == compliant,
      e.requirements_compliant implies x.requires_admin_policy,
      e.requirements_compliant implies
        (x.requires_identity_proof_v2 or x.requires_identity_proof_v3),
      (x.group_kind == "nostr_routed" and e.requirements_compliant) implies
        x.requires_nostr_routing,
      not(x.requires_admin_policy) implies not(e.requirements_compliant),
      (not(x.requires_identity_proof_v2) and not(x.requires_identity_proof_v3)) implies
        not(e.requirements_compliant),
      (x.group_kind == "nostr_routed" and not(x.requires_nostr_routing)) implies
        not(e.requirements_compliant),
      e.includes_retired_in_new_group == retiredInNew,
      retiredInNew implies not(e.requirements_compliant)
    }
  })

  val NV_P_COMP_REQUIRED_SET_01 = s.required_set_events.indices().exists(i => {
    val e = s.required_set_events[i]
    val x = e.input
    x.group_kind == "marmot" and e.requirements_compliant and
      x.requires_admin_policy and x.requires_identity_proof_v2
  })

  // P-ADMIN-STATE-01. admin-policy-v1.md L38-L39/2, L72-L73/1, L78-L80/2: an
  // admin-policy state listing an account with no member leaf is invalid, a commit
  // whose resulting epoch lists an admin key with no member leaf is invalid, and a
  // commit omitting 0x8003, removing its dictionary entry, or removing a listed
  // account's last leaf without updating the component is invalid whether or not it
  // re-serializes the component's bytes.
  val P_ADMIN_STATE_01 = s.admin_state_events.indices().forall(i => {
    val e = s.admin_state_events[i]
    val x = e.input
    val stateOk = x.admins_count > 0 and not(x.admin_without_member_leaf)
    val commitOk =
      stateOk and
        not(x.omits_component_required or x.removes_dictionary_entry or
          x.removes_last_leaf_without_policy_update)
    and {
      e.state_valid == stateOk,
      e.commit_valid == commitOk,
      x.admin_without_member_leaf implies not(e.state_valid),
      x.admin_without_member_leaf implies not(e.commit_valid),
      x.omits_component_required implies not(e.commit_valid),
      x.removes_dictionary_entry implies not(e.commit_valid),
      x.removes_last_leaf_without_policy_update implies not(e.commit_valid),
      (x.omits_component_required and x.re_serializes_bytes) implies
        not(e.commit_valid),
      (x.removes_dictionary_entry and x.re_serializes_bytes) implies
        not(e.commit_valid),
      x.admins_count <= 0 implies not(e.state_valid)
    }
  })

  val NV_P_ADMIN_STATE_01 = s.admin_state_events.indices().exists(i => {
    val e = s.admin_state_events[i]
    val x = e.input
    e.state_valid and e.commit_valid and x.admins_count > 0 and
      not(x.admin_without_member_leaf)
  })

  // P-ADMIN-SELFREMOVE-01. admin-policy-v1.md L43-L46/3: SelfRemove never
  // triggers the coupling rule; a SelfRemove proposal whose sender is still an
  // active admin in the authenticated source-epoch state is invalid at the sender
  // check; the admin-policy update removing a departing admin lands in an earlier
  // commit, so the account is no longer listed in admins when its SelfRemove commits.
  val P_ADMIN_SELFREMOVE_01 = s.admin_selfremove_events.indices().forall(i => {
    val e = s.admin_selfremove_events[i]
    val x = e.input
    val expectedInvalid =
      x.self_remove_proposal and x.sender_active_admin_source_epoch
    val expectedListed =
      x.admin_still_listed_at_commit and not(x.earlier_policy_update_removed_admin)
    and {
      e.proposal_invalid == expectedInvalid,
      expectedInvalid implies e.proposal_invalid,
      not(e.coupling_rule_applies),
      e.admin_listed_at_selfremove == expectedListed,
      x.earlier_policy_update_removed_admin implies not(e.admin_listed_at_selfremove),
      (x.self_remove_proposal and not(x.sender_active_admin_source_epoch) and
        x.earlier_policy_update_removed_admin) implies
        (not(e.proposal_invalid) and not(e.admin_listed_at_selfremove))
    }
  })

  val NV_P_ADMIN_SELFREMOVE_01 = s.admin_selfremove_events.indices().exists(i => {
    val e = s.admin_selfremove_events[i]
    val x = e.input
    x.self_remove_proposal and x.sender_active_admin_source_epoch and
      e.proposal_invalid and not(e.coupling_rule_applies)
  })

  // P-ADMIN-GATE-01. admin-policy-v1.md L84/1, L100/5, L110-L113/1, L129/2,
  // L130/8, L133/3: only an active admin may send a standalone admin policy update
  // proposal; the listed non-component operations require an active admin to commit;
  // while the parent requires account-devices a member may commit an Add of its own
  // account and a Remove of another leaf of its own account; a non-admin member may
  // self-remove; a SelfRemove proposal from a source-epoch active admin is invalid;
  // any remaining authorized member may commit a SelfRemove proposal, but not the
  // leaving member.
  val P_ADMIN_GATE_01 = s.admin_gate_events.indices().forall(i => {
    val e = s.admin_gate_events[i]
    val x = e.input
    val requiresAdmin =
      x.action_kind == "invite" or x.action_kind == "remove_other" or
        x.action_kind == "change_required_components" or
        x.action_kind == "change_required_capabilities" or x.action_kind == "reinit"
    val sameAccountAllowed =
      (x.action_kind == "same_account_add" and
        x.account_devices_required_in_parent and x.same_account_own_credential) or
      (x.action_kind == "same_account_remove" and
        x.account_devices_required_in_parent and x.target_other_leaf_same_account)
    val expectedAuthorized = (
      if (x.action_kind == "standalone_admin_policy_proposal") x.sender_is_active_admin
      else if (requiresAdmin) x.committer_is_active_admin
      else if (x.action_kind == "same_account_add" or
        x.action_kind == "same_account_remove")
        x.committer_is_active_admin or sameAccountAllowed
      else if (x.action_kind == "self_remove_proposal")
        not(x.self_remove_sender_active_admin_source)
      else if (x.action_kind == "commit_self_remove")
        x.committer_is_current_member and not(x.committer_is_leaving_member)
      else false)
    and {
      e.authorized == expectedAuthorized,
      e.source_epoch_selfremove_valid ==
        not(x.self_remove_sender_active_admin_source),
      (x.action_kind == "standalone_admin_policy_proposal" and
        not(x.sender_is_active_admin)) implies not(e.authorized),
      (x.action_kind == "standalone_admin_policy_proposal" and
        x.sender_is_active_admin) implies e.authorized,
      (requiresAdmin and not(x.committer_is_active_admin)) implies not(e.authorized),
      (requiresAdmin and x.committer_is_active_admin) implies e.authorized,
      (x.action_kind == "same_account_add" and not(x.committer_is_active_admin) and
        sameAccountAllowed) implies e.authorized,
      (x.action_kind == "same_account_add" and not(x.committer_is_active_admin) and
        not(sameAccountAllowed)) implies not(e.authorized),
      (x.action_kind == "same_account_remove" and not(x.committer_is_active_admin) and
        sameAccountAllowed) implies e.authorized,
      (x.action_kind == "same_account_remove" and not(x.committer_is_active_admin) and
        not(sameAccountAllowed)) implies not(e.authorized),
      (x.action_kind == "self_remove_proposal" and
        x.self_remove_sender_active_admin_source) implies not(e.authorized),
      (x.action_kind == "self_remove_proposal" and
        not(x.self_remove_sender_active_admin_source)) implies e.authorized,
      (x.action_kind == "self_remove_proposal" and
        x.self_remove_sender_active_admin_source) implies
        not(e.source_epoch_selfremove_valid),
      (x.action_kind == "commit_self_remove" and x.committer_is_leaving_member)
        implies not(e.authorized),
      (x.action_kind == "commit_self_remove" and x.committer_is_current_member and
        not(x.committer_is_leaving_member)) implies e.authorized
    }
  })

  val NV_P_ADMIN_GATE_01 = s.admin_gate_events.indices().exists(i => {
    val e = s.admin_gate_events[i]
    val x = e.input
    x.action_kind == "standalone_admin_policy_proposal" and
      x.sender_is_active_admin and e.authorized
  })

  // P-ADMIN-WELCOME-01. admin-policy-v1.md L119-L122/6, L122-L123/7: the receiver
  // identifies the inviter from the GroupInfo signer leaf and rejects the Welcome
  // unless that leaf's account identity is an active admin in the joined state, or
  // is the receiver's own account identity in a joined state requiring
  // marmot.group.account-devices.v1; if the admin-policy component is absent no
  // member is authorized to add, so the Welcome is rejected.
  val P_ADMIN_WELCOME_01 = s.admin_welcome_events.indices().forall(i => {
    val e = s.admin_welcome_events[i]
    val x = e.input
    val authorized =
      x.admin_policy_component_present and
        (x.signer_account_active_admin_joined or
          (x.signer_account_is_receiver_own and
            x.joined_state_requires_account_devices))
    and {
      e.inviter_authorized == authorized,
      e.welcome_accepted == (x.otherwise_valid and authorized),
      not(x.admin_policy_component_present) implies
        (not(e.inviter_authorized) and not(e.welcome_accepted)),
      (x.signer_account_active_admin_joined and x.admin_policy_component_present)
        implies e.inviter_authorized,
      (x.signer_account_is_receiver_own and x.joined_state_requires_account_devices and
        x.admin_policy_component_present) implies e.inviter_authorized,
      (x.signer_account_is_receiver_own and not(x.joined_state_requires_account_devices)
        and not(x.signer_account_active_admin_joined)) implies
        not(e.inviter_authorized),
      (not(x.signer_account_active_admin_joined) and
        not(x.signer_account_is_receiver_own)) implies not(e.inviter_authorized),
      not(e.inviter_authorized) implies not(e.welcome_accepted),
      not(x.otherwise_valid) implies not(e.welcome_accepted)
    }
  })

  val NV_P_ADMIN_WELCOME_01 = s.admin_welcome_events.indices().exists(i => {
    val e = s.admin_welcome_events[i]
    val x = e.input
    x.signer_account_active_admin_joined and x.admin_policy_component_present and
      x.otherwise_valid and e.inviter_authorized and e.welcome_accepted
  })

  // P-ADMIN-REMOVE-01. admin-policy-v1.md L147-L148/1, L148-L149/4, L149-L150/5,
  // L154-L157/2, L161-L163/3: the admin-policy component remains present and
  // required for the lifetime of the group; an AppDataUpdate remove targeting it is
  // invalid; local deletion or abandonment is not a component removal and does not
  // require a group-state commit; a terminal disband Commit's resulting admin list
  // contains exactly the authenticated committer's account so the mechanical state
  // still satisfies the nonempty-admin and admin/leaf invariants; local or
  // out-of-band policy does not elevate another account inside a frozen group.
  val P_ADMIN_REMOVE_01 = s.admin_removal_events.indices().forall(i => {
    val e = s.admin_removal_events[i]
    val x = e.input
    val expectedComponentRemovalValid =
      not(x.local_delete_or_abandon) and x.admin_policy_present and
        x.admin_policy_required and not(x.appdataupdate_targets_admin_policy)
    val expectedTerminalValid = (
      if (x.scenario == "terminal_disband")
        x.terminal_committer_active_admin and x.resulting_admin_list_equals_committer
      else true)
    val expectedLocalDeleteRequiresCommit = (
      if (x.local_delete_or_abandon) false
      else x.requires_group_state_commit_choice)
    and {
      e.component_removal_valid == expectedComponentRemovalValid,
      x.appdataupdate_targets_admin_policy implies not(e.component_removal_valid),
      not(x.admin_policy_present) implies not(e.component_removal_valid),
      not(x.admin_policy_required) implies not(e.component_removal_valid),
      x.local_delete_or_abandon implies not(e.component_removal_valid),
      e.local_delete_requires_commit == expectedLocalDeleteRequiresCommit,
      x.local_delete_or_abandon implies not(e.local_delete_requires_commit),
      e.terminal_state_valid == expectedTerminalValid,
      x.scenario == "terminal_disband" implies
        (e.terminal_state_valid ==
          (x.terminal_committer_active_admin and
            x.resulting_admin_list_equals_committer)),
      not(e.elevation_permitted),
      x.elevation_attempt_choice implies not(e.elevation_permitted)
    }
  })

  val NV_P_ADMIN_REMOVE_01 = s.admin_removal_events.indices().exists(i => {
    val e = s.admin_removal_events[i]
    val x = e.input
    x.scenario == "terminal_disband" and e.terminal_state_valid and
      x.terminal_committer_active_admin and
      x.resulting_admin_list_equals_committer and e.component_removal_valid
  })

  // P-LIFE-COMPONENT-01. group-lifecycle-v1.md L39-L40/1,/1.2, L43/2, L119-L120/1:
  // a group predating the lifecycle component may omit it and may omit 0x800c from
  // its required list; an active admin enables disbanding in one Commit that adds
  // the active state if absent and adds 0x800c to the required list, valid only when
  // every resulting member leaf advertises 0x800c; an AppDataUpdate remove targeting
  // the lifecycle component is invalid.
  val P_LIFE_COMPONENT_01 = s.lifecycle_component_events.indices().forall(i => {
    val e = s.lifecycle_component_events[i]
    val x = e.input
    val expectedPredatingValid = (
      if (x.predates_component) true
      else not(x.omits_component) and not(x.omits_required_0x800c))
    val expectedEnableValid =
      x.enable_attempt and x.enabler_active_admin and x.adds_active_state and
        x.adds_required_0x800c and x.all_leaves_advertise_0x800c
    and {
      e.predating_group_valid == expectedPredatingValid,
      x.predates_component implies e.predating_group_valid,
      (x.predates_component and x.omits_component) implies e.predating_group_valid,
      (x.predates_component and x.omits_required_0x800c) implies
        e.predating_group_valid,
      (not(x.predates_component) and x.omits_component) implies
        not(e.predating_group_valid),
      (not(x.predates_component) and x.omits_required_0x800c) implies
        not(e.predating_group_valid),
      e.enable_commit_valid == expectedEnableValid,
      x.enable_attempt implies
        (e.enable_commit_valid ==
          (x.enabler_active_admin and x.adds_active_state and
            x.adds_required_0x800c and x.all_leaves_advertise_0x800c)),
      (x.enable_attempt and not(x.enabler_active_admin)) implies
        not(e.enable_commit_valid),
      (x.enable_attempt and x.enabler_active_admin and x.adds_active_state and
        x.adds_required_0x800c and x.all_leaves_advertise_0x800c) implies
        e.enable_commit_valid,
      (x.enable_attempt and x.enabler_active_admin and x.adds_active_state and
        x.adds_required_0x800c and not(x.all_leaves_advertise_0x800c)) implies
        not(e.enable_commit_valid),
      e.removal_valid == not(x.remove_targets_0x800c),
      x.remove_targets_0x800c implies not(e.removal_valid)
    }
  })

  val NV_P_LIFE_COMPONENT_01 = s.lifecycle_component_events.indices().exists(i => {
    val e = s.lifecycle_component_events[i]
    val x = e.input
    x.predates_component and x.omits_component and x.omits_required_0x800c and
      e.predating_group_valid
  })

  run PropertyWitness_P_COMP_PLACEMENT_01 = init
    .then(attemptPlacement(PlacementChoices.nth(0)))
    .then(attemptPlacement(PlacementChoices.nth(1)))
    .then(attemptPlacement(PlacementChoices.nth(2)))
    .then(attemptPlacement(PlacementChoices.nth(3)))
    .then(attemptPlacement(PlacementChoices.nth(4)))
    .expect(P_COMP_PLACEMENT_01 and NV_P_COMP_PLACEMENT_01 and
      s.placement_events[0].placement_valid and
      not(s.placement_events[0].reinterpreted) and
      not(s.placement_events[1].placement_valid) and
      not(s.placement_events[1].reinterpreted) and
      not(s.placement_events[2].placement_valid) and
      not(s.placement_events[3].placement_valid) and
      s.placement_events[4].placement_valid)

  run PropertyWitness_P_COMP_NEGOTIATION_01 = init
    .then(attemptNegotiation(NegotiationChoices.nth(0)))
    .then(attemptNegotiation(NegotiationChoices.nth(1)))
    .then(attemptNegotiation(NegotiationChoices.nth(2)))
    .then(attemptNegotiation(NegotiationChoices.nth(3)))
    .then(attemptNegotiation(NegotiationChoices.nth(4)))
    .expect(P_COMP_NEGOTIATION_01 and NV_P_COMP_NEGOTIATION_01 and
      s.negotiation_events[0].implementation_compliant and
      s.negotiation_events[0].keypackage_compliant and
      s.negotiation_events[0].new_group_compliant and
      not(s.negotiation_events[1].implementation_compliant) and
      not(s.negotiation_events[2].keypackage_compliant) and
      not(s.negotiation_events[3].new_group_compliant) and
      not(s.negotiation_events[4].new_group_compliant))

  run PropertyWitness_P_COMP_SUPPORT_01 = init
    .then(attemptSupport(SupportChoices.nth(0)))
    .then(attemptSupport(SupportChoices.nth(1)))
    .then(attemptSupport(SupportChoices.nth(2)))
    .then(attemptSupport(SupportChoices.nth(3)))
    .then(attemptSupport(SupportChoices.nth(4)))
    .expect(P_COMP_SUPPORT_01 and NV_P_COMP_SUPPORT_01 and
      not(s.support_events[0].advertised_unsupported) and
      s.support_events[0].replacement_advertises_all_supported and
      s.support_events[1].stops_advertising_dropped and
      not(s.support_events[2].dropped_required_support) and
      s.support_events[3].stops_advertising_dropped and
      s.support_events[4].replaces_stale_leaf)

  run PropertyWitness_P_COMP_ACTIVATION_01 = init
    .then(attemptActivation(ActivationChoices.nth(0)))
    .then(attemptActivation(ActivationChoices.nth(1)))
    .then(attemptActivation(ActivationChoices.nth(2)))
    .then(attemptActivation(ActivationChoices.nth(3)))
    .expect(P_COMP_ACTIVATION_01 and NV_P_COMP_ACTIVATION_01 and
      s.activation_events[0].opaque_entry_removed and
      s.activation_events[0].activation_permitted and
      not(s.activation_events[0].activated_without_request) and
      not(s.activation_events[1].activation_permitted) and
      not(s.activation_events[1].activated_without_request) and
      not(s.activation_events[2].component_policy_compliant) and
      s.activation_events[3].component_policy_compliant)

  run PropertyWitness_P_COMP_COMMON_AUTH_01 = init
    .then(attemptCommonAuth(CommonAuthChoices.nth(0)))
    .then(attemptCommonAuth(CommonAuthChoices.nth(1)))
    .then(attemptCommonAuth(CommonAuthChoices.nth(2)))
    .then(attemptCommonAuth(CommonAuthChoices.nth(3)))
    .then(attemptCommonAuth(CommonAuthChoices.nth(4)))
    .expect(P_COMP_COMMON_AUTH_01 and NV_P_COMP_COMMON_AUTH_01 and
      s.common_auth_events[0].admin_authorized and
      s.common_auth_events[0].required_removal_allowed and
      not(s.common_auth_events[1].admin_authorized) and
      not(s.common_auth_events[2].admin_authorized) and
      not(s.common_auth_events[3].required_removal_allowed) and
      s.common_auth_events[4].required_removal_allowed)

  run PropertyWitness_P_COMP_DIFF_01 = init
    .then(attemptDiffRule(DiffRuleChoices.nth(0)))
    .then(attemptDiffRule(DiffRuleChoices.nth(1)))
    .then(attemptDiffRule(DiffRuleChoices.nth(2)))
    .then(attemptDiffRule(DiffRuleChoices.nth(3)))
    .then(attemptDiffRule(DiffRuleChoices.nth(4)))
    .expect(P_COMP_DIFF_01 and NV_P_COMP_DIFF_01 and
      s.diff_rule_events[0].documented_rule_valid and
      s.diff_rule_events[0].order_independent and
      not(s.diff_rule_events[1].documented_rule_valid) and
      not(s.diff_rule_events[2].documented_rule_valid) and
      not(s.diff_rule_events[3].order_independent) and
      s.diff_rule_events[4].documented_rule_valid and
      s.diff_rule_events[4].order_independent)

  run PropertyWitness_P_COMP_INDEP_01 = init
    .then(attemptUpdateIndep(UpdateIndepChoices.nth(0)))
    .then(attemptUpdateIndep(UpdateIndepChoices.nth(1)))
    .then(attemptUpdateIndep(UpdateIndepChoices.nth(2)))
    .then(attemptUpdateIndep(UpdateIndepChoices.nth(3)))
    .then(attemptUpdateIndep(UpdateIndepChoices.nth(4)))
    .then(attemptUpdateIndep(UpdateIndepChoices.nth(5)))
    .expect(P_COMP_INDEP_01 and NV_P_COMP_INDEP_01 and
      s.update_indep_events[0].forbidden_reader and
      s.update_indep_events[1].forbidden_reader and
      s.update_indep_events[2].forbidden_reader and
      s.update_indep_events[3].forbidden_reader and
      s.update_indep_events[4].forbidden_reader and
      not(s.update_indep_events[5].forbidden_reader) and
      s.update_indep_events[5].reads_only_allowed_inputs)

  run PropertyWitness_P_COMP_UPDATE_FORM_01 = init
    .then(attemptUpdateForm(UpdateFormChoices.nth(0)))
    .then(attemptUpdateForm(UpdateFormChoices.nth(1)))
    .then(attemptUpdateForm(UpdateFormChoices.nth(2)))
    .then(attemptUpdateForm(UpdateFormChoices.nth(3)))
    .then(attemptUpdateForm(UpdateFormChoices.nth(4)))
    .expect(P_COMP_UPDATE_FORM_01 and NV_P_COMP_UPDATE_FORM_01 and
      s.update_form_events[0].proposal_form_accepted and
      s.update_form_events[1].proposal_form_accepted and
      not(s.update_form_events[2].proposal_form_accepted) and
      not(s.update_form_events[3].proposal_form_accepted) and
      not(s.update_form_events[4].proposal_form_accepted))

  run PropertyWitness_P_COMP_REMOVE_01 = init
    .then(attemptRemovalRule(RemovalRuleChoices.nth(0)))
    .then(attemptRemovalRule(RemovalRuleChoices.nth(1)))
    .then(attemptRemovalRule(RemovalRuleChoices.nth(2)))
    .then(attemptRemovalRule(RemovalRuleChoices.nth(3)))
    .then(attemptRemovalRule(RemovalRuleChoices.nth(4)))
    .then(attemptRemovalRule(RemovalRuleChoices.nth(5)))
    .expect(P_COMP_REMOVE_01 and NV_P_COMP_REMOVE_01 and
      not(s.removal_rule_events[0].required_state_removal_clears_required_list) and
      s.removal_rule_events[1].required_state_removal_clears_required_list and
      not(s.removal_rule_events[2].atomic_same_commit_allowed) and
      s.removal_rule_events[3].atomic_same_commit_allowed and
      not(s.removal_rule_events[4].policy_compliant) and
      s.removal_rule_events[5].special_0x0001_removal_rejected)

  run PropertyWitness_P_COMP_DETERM_01 = init
    .then(attemptCheckAgreement(CheckAgreementChoices.nth(0)))
    .then(attemptCheckAgreement(CheckAgreementChoices.nth(1)))
    .then(attemptCheckAgreement(CheckAgreementChoices.nth(2)))
    .then(attemptCheckAgreement(CheckAgreementChoices.nth(3)))
    .expect(P_COMP_DETERM_01 and NV_P_COMP_DETERM_01 and
      s.check_agreement_events[0].outcome == s.check_agreement_events[1].outcome and
      s.check_agreement_events[1].outcome == s.check_agreement_events[2].outcome and
      s.check_agreement_events[0].context_independent and
      s.check_agreement_events[1].context_independent and
      s.check_agreement_events[2].context_independent and
      s.check_agreement_events[3].context_independent and
      s.check_agreement_events[0].outcome != s.check_agreement_events[3].outcome)

  run PropertyWitness_P_COMP_SPECIAL_ID_01 = init
    .then(attemptSpecialId(SpecialIdChoices.nth(0)))
    .then(attemptSpecialId(SpecialIdChoices.nth(1)))
    .then(attemptSpecialId(SpecialIdChoices.nth(2)))
    .then(attemptSpecialId(SpecialIdChoices.nth(3)))
    .then(attemptSpecialId(SpecialIdChoices.nth(4)))
    .then(attemptSpecialId(SpecialIdChoices.nth(5)))
    .then(attemptSpecialId(SpecialIdChoices.nth(6)))
    .then(attemptSpecialId(SpecialIdChoices.nth(7)))
    .then(attemptSpecialId(SpecialIdChoices.nth(8)))
    .then(attemptSpecialId(SpecialIdChoices.nth(9)))
    .then(attemptSpecialId(SpecialIdChoices.nth(10)))
    .then(attemptSpecialId(SpecialIdChoices.nth(11)))
    .then(attemptSpecialId(SpecialIdChoices.nth(12)))
    .then(attemptSpecialId(SpecialIdChoices.nth(13)))
    .then(attemptSpecialId(SpecialIdChoices.nth(14)))
    .expect(P_COMP_SPECIAL_ID_01 and NV_P_COMP_SPECIAL_ID_01 and
      s.special_id_events[0].accepted and
      s.special_id_events[0].components_list_required and
      not(s.special_id_events[1].accepted) and
      not(s.special_id_events[2].accepted) and
      not(s.special_id_events[3].accepted) and
      not(s.special_id_events[4].accepted) and
      s.special_id_events[5].accepted and
      s.special_id_events[5].marks_last_resort and
      not(s.special_id_events[6].accepted) and
      not(s.special_id_events[6].marks_last_resort) and
      s.special_id_events[7].accepted and
      not(s.special_id_events[7].marks_last_resort) and
      not(s.special_id_events[8].accepted) and
      not(s.special_id_events[9].accepted) and
      not(s.special_id_events[10].accepted) and
      not(s.special_id_events[11].accepted) and
      not(s.special_id_events[12].accepted) and
      not(s.special_id_events[13].accepted) and
      not(s.special_id_events[14].accepted))

  run PropertyWitness_P_COMP_OPAQUE_01 = init
    .then(attemptOpaqueHandling(OpaqueHandlingChoices.nth(0)))
    .then(attemptOpaqueHandling(OpaqueHandlingChoices.nth(1)))
    .then(attemptOpaqueHandling(OpaqueHandlingChoices.nth(2)))
    .expect(P_COMP_OPAQUE_01 and NV_P_COMP_OPAQUE_01 and
      s.opaque_handling_events[0].opaque_rule_applied and
      s.opaque_handling_events[0].object_valid and
      s.opaque_handling_events[0].bytes_preserved_exactly and
      not(s.opaque_handling_events[0].transition_vetoed) and
      s.opaque_handling_events[1].object_valid and
      not(s.opaque_handling_events[2].object_valid) and
      s.opaque_handling_events[2].bytes_preserved_exactly and
      not(s.opaque_handling_events[2].transition_vetoed))

  run PropertyWitness_P_COMP_OPAQUE_USE_01 = init
    .then(attemptOptionalUse(OptionalUseChoices.nth(0)))
    .then(attemptOptionalUse(OptionalUseChoices.nth(1)))
    .then(attemptOptionalUse(OptionalUseChoices.nth(2)))
    .then(attemptOptionalUse(OptionalUseChoices.nth(3)))
    .expect(P_COMP_OPAQUE_USE_01 and NV_P_COMP_OPAQUE_USE_01 and
      s.optional_use_events[0].validated_before_use and
      s.optional_use_events[0].use_permitted and
      s.optional_use_events[0].verified_value_available and
      s.optional_use_events[1].validated_before_use and
      s.optional_use_events[1].use_permitted and
      s.optional_use_events[2].validated_before_use and
      not(s.optional_use_events[2].use_permitted) and
      not(s.optional_use_events[2].verified_value_available) and
      not(s.optional_use_events[3].use_permitted) and
      s.optional_use_events[3].verified_value_available)

  run PropertyWitness_P_COMP_OPAQUE_UPDATE_01 = init
    .then(attemptOpaqueUpdate(OpaqueUpdateChoices.nth(0)))
    .then(attemptOpaqueUpdate(OpaqueUpdateChoices.nth(1)))
    .then(attemptOpaqueUpdate(OpaqueUpdateChoices.nth(2)))
    .then(attemptOpaqueUpdate(OpaqueUpdateChoices.nth(3)))
    .then(attemptOpaqueUpdate(OpaqueUpdateChoices.nth(4)))
    .then(attemptOpaqueUpdate(OpaqueUpdateChoices.nth(5)))
    .then(attemptOpaqueUpdate(OpaqueUpdateChoices.nth(6)))
    .then(attemptOpaqueUpdate(OpaqueUpdateChoices.nth(7)))
    .then(attemptOpaqueUpdate(OpaqueUpdateChoices.nth(8)))
    .then(attemptOpaqueUpdate(OpaqueUpdateChoices.nth(9)))
    .expect(P_COMP_OPAQUE_UPDATE_01 and NV_P_COMP_OPAQUE_UPDATE_01 and
      s.opaque_update_events[0].operation_succeeds and
      s.opaque_update_events[0].entry_value_after == 7 and
      not(s.opaque_update_events[0].entry_deleted) and
      s.opaque_update_events[1].operation_succeeds and
      s.opaque_update_events[1].entry_deleted and
      not(s.opaque_update_events[2].operation_succeeds) and
      s.opaque_update_events[2].remove_failed_absent and
      not(s.opaque_update_events[3].operation_succeeds) and
      not(s.opaque_update_events[3].dictionary_changed) and
      s.opaque_update_events[4].operation_succeeds and
      s.opaque_update_events[4].dictionary_changed and
      not(s.opaque_update_events[5].operation_succeeds) and
      not(s.opaque_update_events[5].ephemeral_sent) and
      not(s.opaque_update_events[6].operation_succeeds) and
      not(s.opaque_update_events[6].ephemeral_accepted) and
      not(s.opaque_update_events[7].operation_succeeds) and
      not(s.opaque_update_events[8].operation_succeeds) and
      not(s.opaque_update_events[9].operation_succeeds))

  run PropertyWitness_P_COMP_CONF_ACTIVATION_01 = init
    .then(attemptConfActivation(ConfActivationChoices.nth(0)))
    .then(attemptConfActivation(ConfActivationChoices.nth(1)))
    .then(attemptConfActivation(ConfActivationChoices.nth(2)))
    .then(attemptConfActivation(ConfActivationChoices.nth(3)))
    .then(attemptConfActivation(ConfActivationChoices.nth(4)))
    .then(attemptConfActivation(ConfActivationChoices.nth(5)))
    .expect(P_COMP_CONF_ACTIVATION_01 and NV_P_COMP_CONF_ACTIVATION_01 and
      not(s.conf_activation_events[0].activation_accepted) and
      not(s.conf_activation_events[1].activation_accepted) and
      s.conf_activation_events[2].activation_accepted and
      s.conf_activation_events[3].activation_accepted and
      not(s.conf_activation_events[4].activation_accepted) and
      not(s.conf_activation_events[4].subsequent_update_accepted) and
      s.conf_activation_events[5].activation_accepted)

  run PropertyWitness_P_COMP_CONF_WRAPKEY_01 = init
    .then(attemptConfWrapKey(ConfWrapKeyChoices.nth(0)))
    .then(attemptConfWrapKey(ConfWrapKeyChoices.nth(1)))
    .then(attemptConfWrapKey(ConfWrapKeyChoices.nth(2)))
    .then(attemptConfWrapKey(ConfWrapKeyChoices.nth(3)))
    .expect(P_COMP_CONF_WRAPKEY_01 and NV_P_COMP_CONF_WRAPKEY_01 and
      not(s.conf_wrapkey_events[0].candidate_accepted) and
      s.conf_wrapkey_events[0].add_accepted and
      s.conf_wrapkey_events[0].welcome_accepted and
      not(s.conf_wrapkey_events[0].bytes_used_as_key) and
      s.conf_wrapkey_events[1].candidate_accepted and
      s.conf_wrapkey_events[1].add_accepted and
      s.conf_wrapkey_events[1].welcome_accepted and
      not(s.conf_wrapkey_events[1].bytes_used_as_key) and
      s.conf_wrapkey_events[2].candidate_accepted and
      not(s.conf_wrapkey_events[3].candidate_accepted) and
      not(s.conf_wrapkey_events[3].add_accepted) and
      not(s.conf_wrapkey_events[3].welcome_accepted))

  run PropertyWitness_P_COMP_REQUIRED_SET_01 = init
    .then(attemptRequiredSet(RequiredSetChoices.nth(0)))
    .then(attemptRequiredSet(RequiredSetChoices.nth(1)))
    .then(attemptRequiredSet(RequiredSetChoices.nth(2)))
    .then(attemptRequiredSet(RequiredSetChoices.nth(3)))
    .then(attemptRequiredSet(RequiredSetChoices.nth(4)))
    .then(attemptRequiredSet(RequiredSetChoices.nth(5)))
    .expect(P_COMP_REQUIRED_SET_01 and NV_P_COMP_REQUIRED_SET_01 and
      s.required_set_events[0].requirements_compliant and
      not(s.required_set_events[0].includes_retired_in_new_group) and
      s.required_set_events[1].requirements_compliant and
      not(s.required_set_events[2].requirements_compliant) and
      not(s.required_set_events[3].requirements_compliant) and
      not(s.required_set_events[4].requirements_compliant) and
      s.required_set_events[4].includes_retired_in_new_group and
      not(s.required_set_events[5].requirements_compliant))

  run PropertyWitness_P_ADMIN_STATE_01 = init
    .then(attemptAdminState(AdminStateChoices.nth(0)))
    .then(attemptAdminState(AdminStateChoices.nth(1)))
    .then(attemptAdminState(AdminStateChoices.nth(2)))
    .then(attemptAdminState(AdminStateChoices.nth(3)))
    .then(attemptAdminState(AdminStateChoices.nth(4)))
    .then(attemptAdminState(AdminStateChoices.nth(5)))
    .expect(P_ADMIN_STATE_01 and NV_P_ADMIN_STATE_01 and
      s.admin_state_events[0].state_valid and
      s.admin_state_events[0].commit_valid and
      not(s.admin_state_events[1].state_valid) and
      not(s.admin_state_events[1].commit_valid) and
      not(s.admin_state_events[2].commit_valid) and
      not(s.admin_state_events[3].commit_valid) and
      not(s.admin_state_events[4].commit_valid) and
      not(s.admin_state_events[5].state_valid) and
      not(s.admin_state_events[5].commit_valid))

  run PropertyWitness_P_ADMIN_SELFREMOVE_01 = init
    .then(attemptAdminSelfRemove(AdminSelfRemoveChoices.nth(0)))
    .then(attemptAdminSelfRemove(AdminSelfRemoveChoices.nth(1)))
    .then(attemptAdminSelfRemove(AdminSelfRemoveChoices.nth(2)))
    .then(attemptAdminSelfRemove(AdminSelfRemoveChoices.nth(3)))
    .expect(P_ADMIN_SELFREMOVE_01 and NV_P_ADMIN_SELFREMOVE_01 and
      s.admin_selfremove_events[0].proposal_invalid and
      not(s.admin_selfremove_events[0].coupling_rule_applies) and
      not(s.admin_selfremove_events[1].proposal_invalid) and
      not(s.admin_selfremove_events[1].admin_listed_at_selfremove) and
      not(s.admin_selfremove_events[1].coupling_rule_applies) and
      s.admin_selfremove_events[3].admin_listed_at_selfremove and
      not(s.admin_selfremove_events[3].coupling_rule_applies))

  run PropertyWitness_P_ADMIN_GATE_01 = init
    .then(attemptAdminGate(AdminGateChoices.nth(0)))
    .then(attemptAdminGate(AdminGateChoices.nth(1)))
    .then(attemptAdminGate(AdminGateChoices.nth(2)))
    .then(attemptAdminGate(AdminGateChoices.nth(3)))
    .then(attemptAdminGate(AdminGateChoices.nth(4)))
    .then(attemptAdminGate(AdminGateChoices.nth(5)))
    .then(attemptAdminGate(AdminGateChoices.nth(6)))
    .then(attemptAdminGate(AdminGateChoices.nth(7)))
    .then(attemptAdminGate(AdminGateChoices.nth(8)))
    .then(attemptAdminGate(AdminGateChoices.nth(9)))
    .then(attemptAdminGate(AdminGateChoices.nth(10)))
    .then(attemptAdminGate(AdminGateChoices.nth(11)))
    .then(attemptAdminGate(AdminGateChoices.nth(12)))
    .then(attemptAdminGate(AdminGateChoices.nth(13)))
    .then(attemptAdminGate(AdminGateChoices.nth(14)))
    .expect(P_ADMIN_GATE_01 and NV_P_ADMIN_GATE_01 and
      s.admin_gate_events[0].authorized and
      not(s.admin_gate_events[1].authorized) and
      s.admin_gate_events[2].authorized and
      not(s.admin_gate_events[3].authorized) and
      s.admin_gate_events[4].authorized and
      s.admin_gate_events[5].authorized and
      not(s.admin_gate_events[6].authorized) and
      s.admin_gate_events[7].authorized and
      not(s.admin_gate_events[8].authorized) and
      not(s.admin_gate_events[8].source_epoch_selfremove_valid) and
      s.admin_gate_events[9].authorized and
      not(s.admin_gate_events[10].authorized) and
      not(s.admin_gate_events[11].authorized) and
      s.admin_gate_events[12].authorized and
      s.admin_gate_events[13].authorized and
      not(s.admin_gate_events[14].authorized))

  run PropertyWitness_P_ADMIN_WELCOME_01 = init
    .then(attemptAdminWelcome(AdminWelcomeChoices.nth(0)))
    .then(attemptAdminWelcome(AdminWelcomeChoices.nth(1)))
    .then(attemptAdminWelcome(AdminWelcomeChoices.nth(2)))
    .then(attemptAdminWelcome(AdminWelcomeChoices.nth(3)))
    .then(attemptAdminWelcome(AdminWelcomeChoices.nth(4)))
    .then(attemptAdminWelcome(AdminWelcomeChoices.nth(5)))
    .expect(P_ADMIN_WELCOME_01 and NV_P_ADMIN_WELCOME_01 and
      s.admin_welcome_events[0].inviter_authorized and
      s.admin_welcome_events[0].welcome_accepted and
      s.admin_welcome_events[1].inviter_authorized and
      s.admin_welcome_events[1].welcome_accepted and
      not(s.admin_welcome_events[2].inviter_authorized) and
      not(s.admin_welcome_events[2].welcome_accepted) and
      not(s.admin_welcome_events[3].inviter_authorized) and
      not(s.admin_welcome_events[3].welcome_accepted) and
      s.admin_welcome_events[4].inviter_authorized and
      not(s.admin_welcome_events[4].welcome_accepted) and
      not(s.admin_welcome_events[5].inviter_authorized))

  run PropertyWitness_P_ADMIN_REMOVE_01 = init
    .then(attemptAdminRemoval(AdminRemovalChoices.nth(0)))
    .then(attemptAdminRemoval(AdminRemovalChoices.nth(1)))
    .then(attemptAdminRemoval(AdminRemovalChoices.nth(2)))
    .then(attemptAdminRemoval(AdminRemovalChoices.nth(3)))
    .then(attemptAdminRemoval(AdminRemovalChoices.nth(4)))
    .then(attemptAdminRemoval(AdminRemovalChoices.nth(5)))
    .then(attemptAdminRemoval(AdminRemovalChoices.nth(6)))
    .then(attemptAdminRemoval(AdminRemovalChoices.nth(7)))
    .expect(P_ADMIN_REMOVE_01 and NV_P_ADMIN_REMOVE_01 and
      not(s.admin_removal_events[0].component_removal_valid) and
      not(s.admin_removal_events[1].component_removal_valid) and
      not(s.admin_removal_events[1].local_delete_requires_commit) and
      s.admin_removal_events[2].component_removal_valid and
      s.admin_removal_events[2].terminal_state_valid and
      not(s.admin_removal_events[3].terminal_state_valid) and
      s.admin_removal_events[4].component_removal_valid and
      not(s.admin_removal_events[4].elevation_permitted) and
      not(s.admin_removal_events[5].component_removal_valid) and
      not(s.admin_removal_events[6].component_removal_valid) and
      s.admin_removal_events[7].component_removal_valid and
      s.admin_removal_events[7].local_delete_requires_commit)

  run PropertyWitness_P_LIFE_COMPONENT_01 = init
    .then(attemptLifecycleComponent(LifecycleComponentChoices.nth(0)))
    .then(attemptLifecycleComponent(LifecycleComponentChoices.nth(1)))
    .then(attemptLifecycleComponent(LifecycleComponentChoices.nth(2)))
    .then(attemptLifecycleComponent(LifecycleComponentChoices.nth(3)))
    .then(attemptLifecycleComponent(LifecycleComponentChoices.nth(4)))
    .then(attemptLifecycleComponent(LifecycleComponentChoices.nth(5)))
    .then(attemptLifecycleComponent(LifecycleComponentChoices.nth(6)))
    .then(attemptLifecycleComponent(LifecycleComponentChoices.nth(7)))
    .then(attemptLifecycleComponent(LifecycleComponentChoices.nth(8)))
    .then(attemptLifecycleComponent(LifecycleComponentChoices.nth(9)))
    .expect(P_LIFE_COMPONENT_01 and NV_P_LIFE_COMPONENT_01 and
      s.lifecycle_component_events[0].predating_group_valid and
      not(s.lifecycle_component_events[1].predating_group_valid) and
      s.lifecycle_component_events[2].enable_commit_valid and
      not(s.lifecycle_component_events[3].enable_commit_valid) and
      not(s.lifecycle_component_events[4].removal_valid) and
      s.lifecycle_component_events[5].predating_group_valid and
      not(s.lifecycle_component_events[6].predating_group_valid) and
      s.lifecycle_component_events[7].predating_group_valid and
      not(s.lifecycle_component_events[8].enable_commit_valid) and
      not(s.lifecycle_component_events[9].enable_commit_valid))
}
