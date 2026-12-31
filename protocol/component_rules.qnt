// Component rules: placement/negotiation/support advertising, activation, common component
// authorization and update rules, removal/opaque-data rules, special component ids,
// opaque GroupContext updates, conformance examples, required component set, admin-policy
// state/gating/removal and lifecycle component rules.
// Upstream: spec-source/app-components/README.md L104-505;
// app-components/admin-policy-v1.md L38-163; app-components/group-lifecycle-v1.md L39-120.
module component_rules {
  import types.* from "./types"

  type PlacementInput = { update_mechanism: str, target_location: str }
  type PlacementEvent = { input: PlacementInput, placement_valid: bool, reinterpreted: bool }

  type NegotiationInput = {
    advertises_app_data_dictionary: bool, understands_app_components: bool,
    advertises_app_components: bool, understands_safe_aad: bool,
    is_current_profile_keypackage: bool, advertises_app_data_update_proposal: bool,
    is_new_group: bool, requires_app_data_update_proposal: bool,
    requires_lifecycle_0x800c: bool, lifecycle_state_active: bool
  }
  type NegotiationEvent = {
    input: NegotiationInput, implementation_compliant: bool,
    keypackage_compliant: bool, new_group_compliant: bool
  }

  type SupportInput = {
    event_kind: str, advertises_unsupported_choice: bool,
    replacement_misses_supported_choice: bool, drops_required_choice: bool,
    stops_advertising_dropped_choice: bool, replaces_stale_choice: bool,
    group_requires_component: bool, drops_support: bool, leaf_stale: bool
  }
  type SupportEvent = {
    input: SupportInput, advertised_unsupported: bool,
    replacement_advertises_all_supported: bool, dropped_required_support: bool,
    stops_advertising_dropped: bool, replaces_stale_leaf: bool
  }

  type ActivationInput = {
    has_groupcontext_data: bool, preexisting_opaque_entry: bool,
    removes_opaque_entry_choice: bool, user_or_document_requests: bool,
    activate_without_request_choice: bool,
    required_status_affects_validation_selection: bool,
    document_forbids_removal: bool, document_declares_deciding_state: bool
  }
  type ActivationEvent = {
    input: ActivationInput, opaque_entry_removed: bool,
    activation_permitted: bool, activated_without_request: bool,
    component_policy_compliant: bool
  }

  type CommonAuthInput = {
    is_opaque_id: bool, inline_update: bool, admin_gated_component: bool,
    sender_active_admin: bool, committer_active_admin: bool,
    remove_required_component: bool, component_stays_required: bool,
    allow_removal_choice: bool
  }
  type CommonAuthEvent = {
    input: CommonAuthInput, admin_authorized: bool, required_removal_allowed: bool
  }

  type DiffRuleInput = {
    diff_style: bool, explicitly_documented: bool,
    defines_application_from_parent: bool,
    result_first_order: int, result_second_order: int
  }
  type DiffRuleEvent = {
    input: DiffRuleInput, documented_rule_valid: bool, order_independent: bool
  }

  type UpdateIndepInput = {
    reads_wall_clock: bool, reads_transport_state: bool, reads_random: bool,
    reads_local_ui: bool, reads_local_storage_order: bool
  }
  type UpdateIndepEvent = {
    input: UpdateIndepInput, reads_only_allowed_inputs: bool, forbidden_reader: bool
  }

  type UpdateFormInput = { form: str, otherwise_valid: bool, referenced_by_commit: bool }
  type UpdateFormEvent = { input: UpdateFormInput, proposal_form_accepted: bool }

  type RemovalRuleInput = {
    component_id: str, component_required_now: bool,
    removes_groupcontext_entry: bool, result_required_list_contains: bool,
    same_commit_drops_required_and_removes: bool,
    owning_document_freezes_sequencing: bool,
    required_status_affects_validation_selection: bool,
    document_forbids_removal: bool, document_declares_deciding_state: bool
  }
  type RemovalRuleEvent = {
    input: RemovalRuleInput, required_state_removal_clears_required_list: bool,
    atomic_same_commit_allowed: bool, policy_compliant: bool,
    special_0x0001_removal_rejected: bool
  }

  type CheckAgreementInput = {
    state_digest: int, path: str, installed_features: int,
    trust_decision: int, producer_client: int, use_local_context_choice: bool
  }
  type CheckAgreementEvent = {
    input: CheckAgreementInput, outcome: int, context_independent: bool
  }

  type SpecialIdInput = {
    component_id: str, location: str, operation: str,
    payload_components_list_valid: bool, empty_entry: bool, nonempty_entry: bool
  }
  type SpecialIdEvent = {
    input: SpecialIdInput, accepted: bool, marks_last_resort: bool,
    components_list_required: bool
  }

  type OpaqueHandlingInput = {
    component_id: str, unrequired: bool, is_new_optional_component: bool,
    opaque_rule_preserved_choice: bool, opaque_entry_present: bool,
    opaque_entry_absent: bool, placement_mismatch: bool,
    contents_mismatch_advert: bool, other_validation_failure: bool,
    rewrite_attempt: bool, parsed_or_normalized_choice: bool,
    local_refusal_choice: bool, transition_otherwise_valid: bool
  }
  type OpaqueHandlingEvent = {
    input: OpaqueHandlingInput, opaque_rule_applied: bool, object_valid: bool,
    bytes_preserved_exactly: bool, transition_vetoed: bool
  }

  type OptionalUseInput = {
    optional_data_valid_under_owning_rules: bool, use_requested: bool,
    validated_before_use_choice: bool,
    used_for_invitation_selection: bool, used_for_pinning: bool,
    used_for_key_transfer: bool
  }
  type OptionalUseEvent = {
    input: OptionalUseInput, validated_before_use: bool,
    use_permitted: bool, verified_value_available: bool
  }

  type OpaqueUpdateInput = {
    operation: str, entry_present: bool, supplied_value: int,
    existing_value: int, app_data_update_required: bool,
    dictionary_change_attempt: bool,
    proposal_sender_active_admin: bool, committer_active_admin: bool,
    referenced_by_admin: bool, operations_same_id: int
  }
  type OpaqueUpdateEvent = {
    input: OpaqueUpdateInput, operation_succeeds: bool,
    remove_failed_absent: bool, dictionary_changed: bool,
    entry_deleted: bool, entry_value_after: int,
    ephemeral_accepted: bool, ephemeral_sent: bool
  }

  type ConfActivationInput = {
    every_leaf_advertises: bool, stray_groupcontext_entry: bool,
    stray_unchanged_leaf_entry: bool, removal_included_in_commit: bool,
    proposal_removal_first: bool, activation_attempt: bool,
    subsequent_update_attempt: bool
  }
  type ConfActivationEvent = {
    input: ConfActivationInput, activation_accepted: bool,
    subsequent_update_accepted: bool
  }

  type ConfWrapKeyInput = {
    supporting_inviter: bool, advertises_0x8014: bool,
    wrap_key_one_byte_00: bool, candidate_otherwise_valid: bool,
    stray_groupinfo_entry: bool, welcome_otherwise_valid: bool
  }
  type ConfWrapKeyEvent = {
    input: ConfWrapKeyInput, candidate_accepted: bool, add_accepted: bool,
    welcome_accepted: bool, bytes_used_as_key: bool
  }

  type RequiredSetInput = {
    group_kind: str, requires_admin_policy: bool,
    requires_identity_proof_v2: bool, requires_identity_proof_v3: bool,
    requires_nostr_routing: bool, includes_retired_agent_text_stream: bool
  }
  type RequiredSetEvent = {
    input: RequiredSetInput, requirements_compliant: bool,
    includes_retired_in_new_group: bool
  }

  type AdminStateInput = {
    admins_count: int, admin_without_member_leaf: bool,
    omits_component_required: bool, removes_dictionary_entry: bool,
    removes_last_leaf_without_policy_update: bool, re_serializes_bytes: bool
  }
  type AdminStateEvent = { input: AdminStateInput, state_valid: bool, commit_valid: bool }

  type AdminSelfRemoveInput = {
    self_remove_proposal: bool, sender_active_admin_source_epoch: bool,
    earlier_policy_update_removed_admin: bool, admin_still_listed_at_commit: bool
  }
  type AdminSelfRemoveEvent = {
    input: AdminSelfRemoveInput, proposal_invalid: bool,
    admin_listed_at_selfremove: bool, coupling_rule_applies: bool
  }

  type AdminGateInput = {
    action_kind: str, committer_is_active_admin: bool,
    sender_is_active_admin: bool, account_devices_required_in_parent: bool,
    same_account_own_credential: bool, target_other_leaf_same_account: bool,
    self_remove_sender_active_admin_source: bool,
    committer_is_leaving_member: bool, committer_is_current_member: bool
  }
  type AdminGateEvent = {
    input: AdminGateInput, authorized: bool, source_epoch_selfremove_valid: bool
  }

  type AdminWelcomeInput = {
    signer_account_active_admin_joined: bool,
    signer_account_is_receiver_own: bool,
    joined_state_requires_account_devices: bool,
    admin_policy_component_present: bool, otherwise_valid: bool
  }
  type AdminWelcomeEvent = {
    input: AdminWelcomeInput, inviter_authorized: bool, welcome_accepted: bool
  }

  type AdminRemovalInput = {
    scenario: str, admin_policy_present: bool, admin_policy_required: bool,
    appdataupdate_targets_admin_policy: bool, local_delete_or_abandon: bool,
    requires_group_state_commit_choice: bool,
    terminal_committer_active_admin: bool,
    resulting_admin_list_equals_committer: bool,
    elevation_attempt_choice: bool, new_group_created: bool
  }
  type AdminRemovalEvent = {
    input: AdminRemovalInput, component_removal_valid: bool,
    local_delete_requires_commit: bool, terminal_state_valid: bool,
    elevation_permitted: bool
  }

  type LifecycleComponentInput = {
    predates_component: bool, omits_component: bool,
    omits_required_0x800c: bool, enable_attempt: bool,
    enabler_active_admin: bool, adds_active_state: bool,
    adds_required_0x800c: bool, all_leaves_advertise_0x800c: bool,
    remove_targets_0x800c: bool
  }
  type LifecycleComponentEvent = {
    input: LifecycleComponentInput, predating_group_valid: bool,
    enable_commit_valid: bool, removal_valid: bool
  }

  type ComponentRulesState = {
    placement_events: List[PlacementEvent],
    negotiation_events: List[NegotiationEvent],
    support_events: List[SupportEvent],
    activation_events: List[ActivationEvent],
    common_auth_events: List[CommonAuthEvent],
    diff_rule_events: List[DiffRuleEvent],
    update_indep_events: List[UpdateIndepEvent],
    update_form_events: List[UpdateFormEvent],
    removal_rule_events: List[RemovalRuleEvent],
    check_agreement_events: List[CheckAgreementEvent],
    special_id_events: List[SpecialIdEvent],
    opaque_handling_events: List[OpaqueHandlingEvent],
    optional_use_events: List[OptionalUseEvent],
    opaque_update_events: List[OpaqueUpdateEvent],
    conf_activation_events: List[ConfActivationEvent],
    conf_wrapkey_events: List[ConfWrapKeyEvent],
    required_set_events: List[RequiredSetEvent],
    admin_state_events: List[AdminStateEvent],
    admin_selfremove_events: List[AdminSelfRemoveEvent],
    admin_gate_events: List[AdminGateEvent],
    admin_welcome_events: List[AdminWelcomeEvent],
    admin_removal_events: List[AdminRemovalEvent],
    lifecycle_component_events: List[LifecycleComponentEvent]
  }

  var s: ComponentRulesState

  // ---- model decision helpers (properties do not call these) ----

  pure def placementValidRule(x: PlacementInput): bool =
    if (x.update_mechanism == "app_data_update") x.target_location == "groupcontext" else true

  pure def placementReinterpretedRule(x: PlacementInput): bool = false

  pure def negotiationImplementationCompliantRule(x: NegotiationInput): bool =
    not(x.advertises_app_data_dictionary) or
      (x.understands_app_components and x.advertises_app_components and x.understands_safe_aad)

  pure def negotiationKeyPackageCompliantRule(x: NegotiationInput): bool =
    not(x.is_current_profile_keypackage) or x.advertises_app_data_update_proposal

  pure def negotiationNewGroupCompliantRule(x: NegotiationInput): bool =
    not(x.is_new_group) or
      (x.requires_app_data_update_proposal and x.requires_lifecycle_0x800c and x.lifecycle_state_active)

  pure def supportAdvertisedUnsupportedRule(x: SupportInput): bool = false
  pure def supportReplacementAllSupportedRule(x: SupportInput): bool = true
  pure def supportDroppedRequiredRule(x: SupportInput): bool = false
  pure def supportStopsAdvertisingDroppedRule(x: SupportInput): bool = true
  pure def supportReplacesStaleRule(x: SupportInput): bool = true

  pure def activationOpaqueRemovedRule(x: ActivationInput): bool = true
  pure def activationPermittedRule(x: ActivationInput): bool =
    x.user_or_document_requests
  pure def activationWithoutRequestRule(x: ActivationInput): bool = false
  pure def activationPolicyCompliantRule(x: ActivationInput): bool =
    not(x.required_status_affects_validation_selection) or
      (x.document_forbids_removal and x.document_declares_deciding_state)

  pure def commonAdminAuthorizedRule(x: CommonAuthInput): bool =
    if (x.is_opaque_id) x.sender_active_admin and x.committer_active_admin
    else if (x.admin_gated_component and x.inline_update)
      x.sender_active_admin and x.committer_active_admin
    else true

  pure def commonRequiredRemovalAllowedRule(x: CommonAuthInput): bool =
    not(x.remove_required_component and x.component_stays_required)

  pure def diffDocumentedValidRule(x: DiffRuleInput): bool =
    not(x.diff_style) or (x.explicitly_documented and x.defines_application_from_parent)

  pure def diffOrderIndependentRule(x: DiffRuleInput): bool =
    not(x.diff_style) or x.result_first_order == x.result_second_order

  pure def updateIndepForbiddenRule(x: UpdateIndepInput): bool =
    x.reads_wall_clock or x.reads_transport_state or x.reads_random or
      x.reads_local_ui or x.reads_local_storage_order

  pure def updateIndepAllowedRule(x: UpdateIndepInput): bool =
    not(updateIndepForbiddenRule(x))

  pure def updateFormAcceptedRule(x: UpdateFormInput): bool =
    if (x.form == "inline") x.otherwise_valid
    else if (x.form == "standalone_referenced")
      x.otherwise_valid and x.referenced_by_commit
    else false

  pure def removalRequiredClearsListRule(x: RemovalRuleInput): bool =
    not(x.removes_groupcontext_entry and x.component_required_now) or
      not(x.result_required_list_contains)

  pure def removalAtomicAllowedRule(x: RemovalRuleInput): bool =
    not(x.same_commit_drops_required_and_removes and x.owning_document_freezes_sequencing)

  pure def removalPolicyCompliantRule(x: RemovalRuleInput): bool =
    not(x.required_status_affects_validation_selection) or
      (x.document_forbids_removal and x.document_declares_deciding_state)

  pure def removalSpecial0x0001RejectedRule(x: RemovalRuleInput): bool =
    x.component_id == "0x0001" and x.removes_groupcontext_entry

  pure def checkAgreementOutcomeRule(x: CheckAgreementInput): int =
    x.state_digest * 3 + 1

  pure def checkAgreementContextIndependentRule(x: CheckAgreementInput): bool = true

  pure def specialForbiddenRequirementRule(x: SpecialIdInput): bool =
    x.operation == "requirement" and
      (x.component_id == "0x0000" or x.component_id == "0x0003" or
       x.component_id == "0x0005" or x.component_id == "0x800a" or
       x.component_id == "0x0004" or x.component_id == "0x8013" or
       x.component_id == "0x8014")

  pure def specialIdAcceptedRule(x: SpecialIdInput): bool =
    if (specialForbiddenRequirementRule(x)) false
    else if (x.component_id == "0x0001" and x.location == "groupcontext" and
             x.operation == "removal") false
    else if (x.component_id == "0x0001" and x.location == "groupcontext" and
             (x.operation == "entry_value" or x.operation == "update"))
      x.payload_components_list_valid
    else if (x.component_id == "0x0002" and x.location == "groupcontext") false
    else if (x.component_id == "0x0004" and x.location == "keypackage" and
             x.operation == "entry_value")
      x.empty_entry and not(x.nonempty_entry)
    else if (x.component_id == "0x0004" and x.location != "keypackage") true
    else true

  pure def specialMarksLastResortRule(x: SpecialIdInput): bool =
    x.component_id == "0x0004" and x.location == "keypackage" and
      x.operation == "entry_value" and x.empty_entry and not(x.nonempty_entry) and
      specialIdAcceptedRule(x)

  pure def specialComponentsListRequiredRule(x: SpecialIdInput): bool =
    x.component_id == "0x0001" and x.location == "groupcontext" and
      (x.operation == "entry_value" or x.operation == "update")

  pure def opaqueRuleAppliedRule(x: OpaqueHandlingInput): bool =
    if (x.is_new_optional_component and x.unrequired) true
    else x.opaque_rule_preserved_choice

  pure def opaqueObjectValidRule(x: OpaqueHandlingInput): bool =
    not(x.other_validation_failure)

  pure def opaqueBytesPreservedRule(x: OpaqueHandlingInput): bool = true

  pure def opaqueTransitionVetoedRule(x: OpaqueHandlingInput): bool = false

  pure def optionalValidatedBeforeUseRule(x: OptionalUseInput): bool = true

  pure def optionalVerifiedValueAvailableRule(x: OptionalUseInput): bool =
    x.optional_data_valid_under_owning_rules

  pure def optionalUsePermittedRule(x: OptionalUseInput): bool =
    x.use_requested and optionalValidatedBeforeUseRule(x) and
      x.optional_data_valid_under_owning_rules

  pure def opaqueUpdateBaseSuccessRule(x: OpaqueUpdateInput): bool =
    if (x.operation == "update") true
    else if (x.operation == "remove") x.entry_present
    else if (x.operation == "group_context_extensions")
      not(x.app_data_update_required and x.dictionary_change_attempt)
    else false

  pure def opaqueUpdateAuthorizedRule(x: OpaqueUpdateInput): bool =
    x.proposal_sender_active_admin and x.committer_active_admin and
      x.operations_same_id <= 1

  pure def opaqueUpdateSucceedsRule(x: OpaqueUpdateInput): bool =
    opaqueUpdateBaseSuccessRule(x) and opaqueUpdateAuthorizedRule(x)

  pure def opaqueUpdateRemoveFailedRule(x: OpaqueUpdateInput): bool =
    x.operation == "remove" and not(x.entry_present)

  pure def opaqueUpdateDictionaryChangedRule(x: OpaqueUpdateInput): bool =
    if (x.operation == "group_context_extensions")
      x.dictionary_change_attempt and not(x.app_data_update_required)
    else false

  pure def opaqueUpdateEntryDeletedRule(x: OpaqueUpdateInput): bool =
    x.operation == "remove" and x.entry_present

  pure def opaqueUpdateEntryValueAfterRule(x: OpaqueUpdateInput): int =
    if (x.operation == "update") x.supplied_value else x.existing_value

  pure def opaqueUpdateEphemeralAcceptedRule(x: OpaqueUpdateInput): bool = false
  pure def opaqueUpdateEphemeralSentRule(x: OpaqueUpdateInput): bool = false

  pure def confActivationAcceptedRule(x: ConfActivationInput): bool =
    x.activation_attempt and x.every_leaf_advertises and
      not(x.stray_unchanged_leaf_entry) and
      (not(x.stray_groupcontext_entry) or x.removal_included_in_commit)

  pure def confActivationSubsequentUpdateAcceptedRule(x: ConfActivationInput): bool = false

  pure def confWrapKeyCandidateAcceptedRule(x: ConfWrapKeyInput): bool =
    x.candidate_otherwise_valid and
      not(x.supporting_inviter and x.advertises_0x8014 and x.wrap_key_one_byte_00)

  pure def confWrapKeyAddAcceptedRule(x: ConfWrapKeyInput): bool =
    x.candidate_otherwise_valid

  pure def confWrapKeyWelcomeAcceptedRule(x: ConfWrapKeyInput): bool =
    x.welcome_otherwise_valid

  pure def confWrapKeyBytesUsedAsKeyRule(x: ConfWrapKeyInput): bool = false

  pure def requiredSetCompliantRule(x: RequiredSetInput): bool =
    x.requires_admin_policy and
      (x.requires_identity_proof_v2 or x.requires_identity_proof_v3) and
      (x.group_kind != "nostr_routed" or x.requires_nostr_routing) and
      not(x.group_kind == "new_group" and x.includes_retired_agent_text_stream)

  pure def requiredSetIncludesRetiredInNewRule(x: RequiredSetInput): bool =
    x.group_kind == "new_group" and x.includes_retired_agent_text_stream

  pure def adminStateValidRule(x: AdminStateInput): bool =
    x.admins_count > 0 and not(x.admin_without_member_leaf)

  pure def adminCommitValidRule(x: AdminStateInput): bool =
    x.admins_count > 0 and
      not(x.admin_without_member_leaf or x.omits_component_required or
        x.removes_dictionary_entry or x.removes_last_leaf_without_policy_update)

  pure def adminSelfRemoveProposalInvalidRule(x: AdminSelfRemoveInput): bool =
    x.self_remove_proposal and x.sender_active_admin_source_epoch

  pure def adminListedAtSelfRemoveRule(x: AdminSelfRemoveInput): bool =
    x.admin_still_listed_at_commit and not(x.earlier_policy_update_removed_admin)

  pure def adminSelfRemoveCouplingAppliesRule(x: AdminSelfRemoveInput): bool = false

  pure def adminGateRequiresAdminRule(x: AdminGateInput): bool =
    x.action_kind == "invite" or x.action_kind == "remove_other" or
      x.action_kind == "change_required_components" or
      x.action_kind == "change_required_capabilities" or x.action_kind == "reinit"

  pure def adminGateNonComponentAllowedRule(x: AdminGateInput): bool =
    x.committer_is_active_admin

  pure def adminGateSameAccountAllowedRule(x: AdminGateInput): bool =
    if (x.action_kind == "same_account_add")
      x.account_devices_required_in_parent and x.same_account_own_credential
    else if (x.action_kind == "same_account_remove")
      x.account_devices_required_in_parent and x.target_other_leaf_same_account
    else false

  pure def adminGateAuthorizedRule(x: AdminGateInput): bool =
    if (x.action_kind == "standalone_admin_policy_proposal") x.sender_is_active_admin
    else if (adminGateRequiresAdminRule(x)) adminGateNonComponentAllowedRule(x)
    else if (x.action_kind == "same_account_add" or x.action_kind == "same_account_remove")
      x.committer_is_active_admin or adminGateSameAccountAllowedRule(x)
    else if (x.action_kind == "self_remove_proposal")
      not(x.self_remove_sender_active_admin_source)
    else if (x.action_kind == "commit_self_remove")
      x.committer_is_current_member and not(x.committer_is_leaving_member)
    else false

  pure def adminGateSelfRemoveSourceValidRule(x: AdminGateInput): bool =
    not(x.self_remove_sender_active_admin_source)

  pure def adminWelcomeAuthorizedRule(x: AdminWelcomeInput): bool =
    x.admin_policy_component_present and
      (x.signer_account_active_admin_joined or
        (x.signer_account_is_receiver_own and x.joined_state_requires_account_devices))

  pure def adminWelcomeAcceptedRule(x: AdminWelcomeInput): bool =
    x.otherwise_valid and adminWelcomeAuthorizedRule(x)

  pure def adminRemovalValidRule(x: AdminRemovalInput): bool =
    not(x.local_delete_or_abandon) and x.admin_policy_present and
      x.admin_policy_required and not(x.appdataupdate_targets_admin_policy)

  pure def adminLocalDeleteRequiresCommitRule(x: AdminRemovalInput): bool =
    if (x.local_delete_or_abandon) false
    else x.requires_group_state_commit_choice

  pure def adminTerminalStateValidRule(x: AdminRemovalInput): bool =
    if (x.scenario == "terminal_disband")
      x.terminal_committer_active_admin and x.resulting_admin_list_equals_committer
    else true

  pure def adminElevationPermittedRule(x: AdminRemovalInput): bool = false

  pure def lifecyclePredatingValidRule(x: LifecycleComponentInput): bool =
    if (x.predates_component) true
    else not(x.omits_component) and not(x.omits_required_0x800c)

  pure def lifecycleEnableValidRule(x: LifecycleComponentInput): bool =
    x.enable_attempt and x.enabler_active_admin and x.adds_active_state and
      x.adds_required_0x800c and x.all_leaves_advertise_0x800c

  pure def lifecycleRemovalValidRule(x: LifecycleComponentInput): bool =
    not(x.remove_targets_0x800c)

  // ---- template lists ----

  pure val PlacementChoices: List[PlacementInput] = List(
    { update_mechanism: "app_data_update", target_location: "groupcontext" },
    { update_mechanism: "app_data_update", target_location: "leafnode" },
    { update_mechanism: "app_data_update", target_location: "keypackage" },
    { update_mechanism: "app_data_update", target_location: "groupinfo" },
    { update_mechanism: "leaf_replacement", target_location: "leafnode" }
  )

  pure val NegotiationChoices: List[NegotiationInput] = List(
    { advertises_app_data_dictionary: true, understands_app_components: true, advertises_app_components: true, understands_safe_aad: true, is_current_profile_keypackage: true, advertises_app_data_update_proposal: true, is_new_group: true, requires_app_data_update_proposal: true, requires_lifecycle_0x800c: true, lifecycle_state_active: true },
    { advertises_app_data_dictionary: true, understands_app_components: true, advertises_app_components: true, understands_safe_aad: false, is_current_profile_keypackage: true, advertises_app_data_update_proposal: true, is_new_group: true, requires_app_data_update_proposal: true, requires_lifecycle_0x800c: true, lifecycle_state_active: true },
    { advertises_app_data_dictionary: true, understands_app_components: true, advertises_app_components: true, understands_safe_aad: true, is_current_profile_keypackage: true, advertises_app_data_update_proposal: false, is_new_group: false, requires_app_data_update_proposal: true, requires_lifecycle_0x800c: true, lifecycle_state_active: true },
    { advertises_app_data_dictionary: true, understands_app_components: true, advertises_app_components: true, understands_safe_aad: true, is_current_profile_keypackage: false, advertises_app_data_update_proposal: true, is_new_group: true, requires_app_data_update_proposal: true, requires_lifecycle_0x800c: false, lifecycle_state_active: true },
    { advertises_app_data_dictionary: false, understands_app_components: false, advertises_app_components: false, understands_safe_aad: false, is_current_profile_keypackage: false, advertises_app_data_update_proposal: false, is_new_group: true, requires_app_data_update_proposal: true, requires_lifecycle_0x800c: true, lifecycle_state_active: false }
  )

  pure val SupportChoices: List[SupportInput] = List(
    { event_kind: "replacement_leafnode", advertises_unsupported_choice: true, replacement_misses_supported_choice: true, drops_required_choice: false, stops_advertising_dropped_choice: false, replaces_stale_choice: false, group_requires_component: true, drops_support: false, leaf_stale: false },
    { event_kind: "new_keypackage", advertises_unsupported_choice: false, replacement_misses_supported_choice: false, drops_required_choice: false, stops_advertising_dropped_choice: false, replaces_stale_choice: false, group_requires_component: false, drops_support: true, leaf_stale: false },
    { event_kind: "drop_support", advertises_unsupported_choice: false, replacement_misses_supported_choice: false, drops_required_choice: true, stops_advertising_dropped_choice: false, replaces_stale_choice: false, group_requires_component: true, drops_support: true, leaf_stale: false },
    { event_kind: "drop_support", advertises_unsupported_choice: false, replacement_misses_supported_choice: false, drops_required_choice: false, stops_advertising_dropped_choice: false, replaces_stale_choice: false, group_requires_component: false, drops_support: true, leaf_stale: false },
    { event_kind: "stale_own_leaf", advertises_unsupported_choice: false, replacement_misses_supported_choice: false, drops_required_choice: false, stops_advertising_dropped_choice: false, replaces_stale_choice: false, group_requires_component: false, drops_support: false, leaf_stale: true }
  )

  pure val ActivationChoices: List[ActivationInput] = List(
    { has_groupcontext_data: false, preexisting_opaque_entry: true, removes_opaque_entry_choice: false, user_or_document_requests: true, activate_without_request_choice: false, required_status_affects_validation_selection: false, document_forbids_removal: false, document_declares_deciding_state: false },
    { has_groupcontext_data: false, preexisting_opaque_entry: true, removes_opaque_entry_choice: false, user_or_document_requests: false, activate_without_request_choice: true, required_status_affects_validation_selection: false, document_forbids_removal: false, document_declares_deciding_state: false },
    { has_groupcontext_data: true, preexisting_opaque_entry: true, removes_opaque_entry_choice: true, user_or_document_requests: true, activate_without_request_choice: false, required_status_affects_validation_selection: true, document_forbids_removal: false, document_declares_deciding_state: true },
    { has_groupcontext_data: true, preexisting_opaque_entry: false, removes_opaque_entry_choice: true, user_or_document_requests: true, activate_without_request_choice: false, required_status_affects_validation_selection: true, document_forbids_removal: true, document_declares_deciding_state: true }
  )

  pure val CommonAuthChoices: List[CommonAuthInput] = List(
    { is_opaque_id: true, inline_update: true, admin_gated_component: true, sender_active_admin: true, committer_active_admin: true, remove_required_component: false, component_stays_required: false, allow_removal_choice: false },
    { is_opaque_id: true, inline_update: true, admin_gated_component: true, sender_active_admin: true, committer_active_admin: false, remove_required_component: false, component_stays_required: false, allow_removal_choice: false },
    { is_opaque_id: false, inline_update: true, admin_gated_component: true, sender_active_admin: false, committer_active_admin: true, remove_required_component: false, component_stays_required: false, allow_removal_choice: false },
    { is_opaque_id: false, inline_update: true, admin_gated_component: false, sender_active_admin: false, committer_active_admin: false, remove_required_component: true, component_stays_required: true, allow_removal_choice: true },
    { is_opaque_id: false, inline_update: false, admin_gated_component: true, sender_active_admin: false, committer_active_admin: true, remove_required_component: true, component_stays_required: false, allow_removal_choice: true }
  )

  pure val DiffRuleChoices: List[DiffRuleInput] = List(
    { diff_style: true, explicitly_documented: true, defines_application_from_parent: true, result_first_order: 5, result_second_order: 5 },
    { diff_style: true, explicitly_documented: true, defines_application_from_parent: false, result_first_order: 5, result_second_order: 5 },
    { diff_style: true, explicitly_documented: false, defines_application_from_parent: true, result_first_order: 5, result_second_order: 5 },
    { diff_style: true, explicitly_documented: true, defines_application_from_parent: true, result_first_order: 5, result_second_order: 6 },
    { diff_style: false, explicitly_documented: false, defines_application_from_parent: false, result_first_order: 5, result_second_order: 6 }
  )

  pure val UpdateIndepChoices: List[UpdateIndepInput] = List(
    { reads_wall_clock: true, reads_transport_state: false, reads_random: false, reads_local_ui: false, reads_local_storage_order: false },
    { reads_wall_clock: false, reads_transport_state: true, reads_random: false, reads_local_ui: false, reads_local_storage_order: false },
    { reads_wall_clock: false, reads_transport_state: false, reads_random: true, reads_local_ui: false, reads_local_storage_order: false },
    { reads_wall_clock: false, reads_transport_state: false, reads_random: false, reads_local_ui: true, reads_local_storage_order: false },
    { reads_wall_clock: false, reads_transport_state: false, reads_random: false, reads_local_ui: false, reads_local_storage_order: true },
    { reads_wall_clock: false, reads_transport_state: false, reads_random: false, reads_local_ui: false, reads_local_storage_order: false }
  )

  pure val UpdateFormChoices: List[UpdateFormInput] = List(
    { form: "inline", otherwise_valid: true, referenced_by_commit: false },
    { form: "standalone_referenced", otherwise_valid: true, referenced_by_commit: true },
    { form: "standalone_referenced", otherwise_valid: true, referenced_by_commit: false },
    { form: "standalone_unreferenced", otherwise_valid: true, referenced_by_commit: false },
    { form: "inline", otherwise_valid: false, referenced_by_commit: false }
  )

  pure val RemovalRuleChoices: List[RemovalRuleInput] = List(
    { component_id: "generic", component_required_now: true, removes_groupcontext_entry: true, result_required_list_contains: true, same_commit_drops_required_and_removes: false, owning_document_freezes_sequencing: false, required_status_affects_validation_selection: false, document_forbids_removal: false, document_declares_deciding_state: false },
    { component_id: "generic", component_required_now: true, removes_groupcontext_entry: true, result_required_list_contains: false, same_commit_drops_required_and_removes: false, owning_document_freezes_sequencing: false, required_status_affects_validation_selection: false, document_forbids_removal: false, document_declares_deciding_state: false },
    { component_id: "generic", component_required_now: true, removes_groupcontext_entry: true, result_required_list_contains: false, same_commit_drops_required_and_removes: true, owning_document_freezes_sequencing: true, required_status_affects_validation_selection: false, document_forbids_removal: false, document_declares_deciding_state: false },
    { component_id: "generic", component_required_now: true, removes_groupcontext_entry: true, result_required_list_contains: false, same_commit_drops_required_and_removes: true, owning_document_freezes_sequencing: false, required_status_affects_validation_selection: false, document_forbids_removal: false, document_declares_deciding_state: false },
    { component_id: "generic", component_required_now: true, removes_groupcontext_entry: false, result_required_list_contains: true, same_commit_drops_required_and_removes: false, owning_document_freezes_sequencing: false, required_status_affects_validation_selection: true, document_forbids_removal: false, document_declares_deciding_state: true },
    { component_id: "0x0001", component_required_now: true, removes_groupcontext_entry: true, result_required_list_contains: true, same_commit_drops_required_and_removes: true, owning_document_freezes_sequencing: false, required_status_affects_validation_selection: true, document_forbids_removal: true, document_declares_deciding_state: true }
  )

  pure val CheckAgreementChoices: List[CheckAgreementInput] = List(
    { state_digest: 10, path: "receipt", installed_features: 5, trust_decision: 2, producer_client: 7, use_local_context_choice: true },
    { state_digest: 10, path: "replay", installed_features: 0, trust_decision: 1, producer_client: 3, use_local_context_choice: false },
    { state_digest: 10, path: "reopen", installed_features: 9, trust_decision: 4, producer_client: 8, use_local_context_choice: false },
    { state_digest: 20, path: "receipt", installed_features: 0, trust_decision: 1, producer_client: 2, use_local_context_choice: false }
  )

  pure val SpecialIdChoices: List[SpecialIdInput] = List(
    { component_id: "0x0001", location: "groupcontext", operation: "entry_value", payload_components_list_valid: true, empty_entry: false, nonempty_entry: false },
    { component_id: "0x0001", location: "groupcontext", operation: "entry_value", payload_components_list_valid: false, empty_entry: false, nonempty_entry: false },
    { component_id: "0x0001", location: "groupcontext", operation: "removal", payload_components_list_valid: true, empty_entry: false, nonempty_entry: false },
    { component_id: "0x0002", location: "groupcontext", operation: "entry_value", payload_components_list_valid: false, empty_entry: true, nonempty_entry: false },
    { component_id: "0x0002", location: "groupcontext", operation: "update", payload_components_list_valid: false, empty_entry: false, nonempty_entry: true },
    { component_id: "0x0004", location: "keypackage", operation: "entry_value", payload_components_list_valid: false, empty_entry: true, nonempty_entry: false },
    { component_id: "0x0004", location: "keypackage", operation: "entry_value", payload_components_list_valid: false, empty_entry: false, nonempty_entry: true },
    { component_id: "0x0004", location: "leafnode", operation: "entry_value", payload_components_list_valid: false, empty_entry: false, nonempty_entry: true },
    { component_id: "0x8013", location: "groupcontext", operation: "requirement", payload_components_list_valid: false, empty_entry: false, nonempty_entry: false },
    { component_id: "0x8014", location: "groupcontext", operation: "requirement", payload_components_list_valid: false, empty_entry: false, nonempty_entry: false },
    { component_id: "0x800a", location: "groupcontext", operation: "requirement", payload_components_list_valid: false, empty_entry: false, nonempty_entry: false },
    { component_id: "0x0000", location: "groupcontext", operation: "requirement", payload_components_list_valid: false, empty_entry: false, nonempty_entry: false },
    { component_id: "0x0003", location: "groupcontext", operation: "requirement", payload_components_list_valid: false, empty_entry: false, nonempty_entry: false },
    { component_id: "0x0005", location: "groupcontext", operation: "requirement", payload_components_list_valid: false, empty_entry: false, nonempty_entry: false },
    { component_id: "0x0004", location: "groupcontext", operation: "requirement", payload_components_list_valid: false, empty_entry: false, nonempty_entry: false }
  )

  pure val OpaqueHandlingChoices: List[OpaqueHandlingInput] = List(
    { component_id: "0x800f", unrequired: true, is_new_optional_component: true, opaque_rule_preserved_choice: false, opaque_entry_present: true, opaque_entry_absent: false, placement_mismatch: true, contents_mismatch_advert: true, other_validation_failure: false, rewrite_attempt: true, parsed_or_normalized_choice: true, local_refusal_choice: true, transition_otherwise_valid: true },
    { component_id: "0xf301", unrequired: true, is_new_optional_component: false, opaque_rule_preserved_choice: true, opaque_entry_present: false, opaque_entry_absent: true, placement_mismatch: false, contents_mismatch_advert: false, other_validation_failure: false, rewrite_attempt: true, parsed_or_normalized_choice: false, local_refusal_choice: false, transition_otherwise_valid: true },
    { component_id: "0xf301", unrequired: true, is_new_optional_component: false, opaque_rule_preserved_choice: true, opaque_entry_present: true, opaque_entry_absent: false, placement_mismatch: false, contents_mismatch_advert: false, other_validation_failure: true, rewrite_attempt: false, parsed_or_normalized_choice: false, local_refusal_choice: true, transition_otherwise_valid: false }
  )

  pure val OptionalUseChoices: List[OptionalUseInput] = List(
    { optional_data_valid_under_owning_rules: true, use_requested: true, validated_before_use_choice: true, used_for_invitation_selection: true, used_for_pinning: false, used_for_key_transfer: false },
    { optional_data_valid_under_owning_rules: true, use_requested: true, validated_before_use_choice: false, used_for_invitation_selection: false, used_for_pinning: true, used_for_key_transfer: false },
    { optional_data_valid_under_owning_rules: false, use_requested: true, validated_before_use_choice: false, used_for_invitation_selection: false, used_for_pinning: false, used_for_key_transfer: true },
    { optional_data_valid_under_owning_rules: true, use_requested: false, validated_before_use_choice: false, used_for_invitation_selection: false, used_for_pinning: false, used_for_key_transfer: false }
  )

  pure val OpaqueUpdateChoices: List[OpaqueUpdateInput] = List(
    { operation: "update", entry_present: true, supplied_value: 7, existing_value: 3, app_data_update_required: true, dictionary_change_attempt: false, proposal_sender_active_admin: true, committer_active_admin: true, referenced_by_admin: false, operations_same_id: 1 },
    { operation: "remove", entry_present: true, supplied_value: 0, existing_value: 3, app_data_update_required: true, dictionary_change_attempt: false, proposal_sender_active_admin: true, committer_active_admin: true, referenced_by_admin: false, operations_same_id: 1 },
    { operation: "remove", entry_present: false, supplied_value: 0, existing_value: 0, app_data_update_required: true, dictionary_change_attempt: false, proposal_sender_active_admin: true, committer_active_admin: true, referenced_by_admin: false, operations_same_id: 1 },
    { operation: "group_context_extensions", entry_present: true, supplied_value: 0, existing_value: 3, app_data_update_required: true, dictionary_change_attempt: true, proposal_sender_active_admin: true, committer_active_admin: true, referenced_by_admin: false, operations_same_id: 1 },
    { operation: "group_context_extensions", entry_present: true, supplied_value: 0, existing_value: 3, app_data_update_required: false, dictionary_change_attempt: true, proposal_sender_active_admin: true, committer_active_admin: true, referenced_by_admin: false, operations_same_id: 1 },
    { operation: "app_ephemeral_send", entry_present: false, supplied_value: 0, existing_value: 0, app_data_update_required: true, dictionary_change_attempt: false, proposal_sender_active_admin: true, committer_active_admin: true, referenced_by_admin: false, operations_same_id: 1 },
    { operation: "app_ephemeral_receive", entry_present: false, supplied_value: 0, existing_value: 0, app_data_update_required: true, dictionary_change_attempt: false, proposal_sender_active_admin: true, committer_active_admin: true, referenced_by_admin: false, operations_same_id: 1 },
    { operation: "update", entry_present: true, supplied_value: 5, existing_value: 3, app_data_update_required: true, dictionary_change_attempt: false, proposal_sender_active_admin: false, committer_active_admin: true, referenced_by_admin: true, operations_same_id: 1 },
    { operation: "update", entry_present: true, supplied_value: 5, existing_value: 3, app_data_update_required: true, dictionary_change_attempt: false, proposal_sender_active_admin: true, committer_active_admin: false, referenced_by_admin: false, operations_same_id: 1 },
    { operation: "update", entry_present: true, supplied_value: 5, existing_value: 3, app_data_update_required: true, dictionary_change_attempt: false, proposal_sender_active_admin: true, committer_active_admin: true, referenced_by_admin: false, operations_same_id: 2 }
  )

  pure val ConfActivationChoices: List[ConfActivationInput] = List(
    { every_leaf_advertises: true, stray_groupcontext_entry: true, stray_unchanged_leaf_entry: false, removal_included_in_commit: false, proposal_removal_first: false, activation_attempt: true, subsequent_update_attempt: false },
    { every_leaf_advertises: true, stray_groupcontext_entry: false, stray_unchanged_leaf_entry: true, removal_included_in_commit: false, proposal_removal_first: false, activation_attempt: true, subsequent_update_attempt: false },
    { every_leaf_advertises: true, stray_groupcontext_entry: true, stray_unchanged_leaf_entry: false, removal_included_in_commit: true, proposal_removal_first: true, activation_attempt: true, subsequent_update_attempt: false },
    { every_leaf_advertises: true, stray_groupcontext_entry: true, stray_unchanged_leaf_entry: false, removal_included_in_commit: true, proposal_removal_first: false, activation_attempt: true, subsequent_update_attempt: false },
    { every_leaf_advertises: true, stray_groupcontext_entry: false, stray_unchanged_leaf_entry: false, removal_included_in_commit: false, proposal_removal_first: false, activation_attempt: false, subsequent_update_attempt: true },
    { every_leaf_advertises: true, stray_groupcontext_entry: false, stray_unchanged_leaf_entry: false, removal_included_in_commit: false, proposal_removal_first: false, activation_attempt: true, subsequent_update_attempt: false }
  )

  pure val ConfWrapKeyChoices: List[ConfWrapKeyInput] = List(
    { supporting_inviter: true, advertises_0x8014: true, wrap_key_one_byte_00: true, candidate_otherwise_valid: true, stray_groupinfo_entry: false, welcome_otherwise_valid: true },
    { supporting_inviter: false, advertises_0x8014: true, wrap_key_one_byte_00: true, candidate_otherwise_valid: true, stray_groupinfo_entry: true, welcome_otherwise_valid: true },
    { supporting_inviter: true, advertises_0x8014: true, wrap_key_one_byte_00: false, candidate_otherwise_valid: true, stray_groupinfo_entry: false, welcome_otherwise_valid: true },
    { supporting_inviter: true, advertises_0x8014: false, wrap_key_one_byte_00: true, candidate_otherwise_valid: false, stray_groupinfo_entry: true, welcome_otherwise_valid: false }
  )

  pure val RequiredSetChoices: List[RequiredSetInput] = List(
    { group_kind: "marmot", requires_admin_policy: true, requires_identity_proof_v2: true, requires_identity_proof_v3: false, requires_nostr_routing: false, includes_retired_agent_text_stream: false },
    { group_kind: "nostr_routed", requires_admin_policy: true, requires_identity_proof_v2: false, requires_identity_proof_v3: true, requires_nostr_routing: true, includes_retired_agent_text_stream: false },
    { group_kind: "nostr_routed", requires_admin_policy: true, requires_identity_proof_v2: true, requires_identity_proof_v3: false, requires_nostr_routing: false, includes_retired_agent_text_stream: false },
    { group_kind: "marmot", requires_admin_policy: false, requires_identity_proof_v2: true, requires_identity_proof_v3: false, requires_nostr_routing: false, includes_retired_agent_text_stream: false },
    { group_kind: "new_group", requires_admin_policy: true, requires_identity_proof_v2: true, requires_identity_proof_v3: false, requires_nostr_routing: false, includes_retired_agent_text_stream: true },
    { group_kind: "marmot", requires_admin_policy: true, requires_identity_proof_v2: false, requires_identity_proof_v3: false, requires_nostr_routing: false, includes_retired_agent_text_stream: false }
  )

  pure val AdminStateChoices: List[AdminStateInput] = List(
    { admins_count: 2, admin_without_member_leaf: false, omits_component_required: false, removes_dictionary_entry: false, removes_last_leaf_without_policy_update: false, re_serializes_bytes: false },
    { admins_count: 2, admin_without_member_leaf: true, omits_component_required: false, removes_dictionary_entry: false, removes_last_leaf_without_policy_update: false, re_serializes_bytes: false },
    { admins_count: 2, admin_without_member_leaf: false, omits_component_required: true, removes_dictionary_entry: false, removes_last_leaf_without_policy_update: false, re_serializes_bytes: true },
    { admins_count: 2, admin_without_member_leaf: false, omits_component_required: false, removes_dictionary_entry: true, removes_last_leaf_without_policy_update: false, re_serializes_bytes: true },
    { admins_count: 2, admin_without_member_leaf: false, omits_component_required: false, removes_dictionary_entry: false, removes_last_leaf_without_policy_update: true, re_serializes_bytes: false },
    { admins_count: 0, admin_without_member_leaf: false, omits_component_required: false, removes_dictionary_entry: false, removes_last_leaf_without_policy_update: false, re_serializes_bytes: false }
  )

  pure val AdminSelfRemoveChoices: List[AdminSelfRemoveInput] = List(
    { self_remove_proposal: true, sender_active_admin_source_epoch: true, earlier_policy_update_removed_admin: false, admin_still_listed_at_commit: true },
    { self_remove_proposal: true, sender_active_admin_source_epoch: false, earlier_policy_update_removed_admin: true, admin_still_listed_at_commit: true },
    { self_remove_proposal: true, sender_active_admin_source_epoch: false, earlier_policy_update_removed_admin: true, admin_still_listed_at_commit: false },
    { self_remove_proposal: false, sender_active_admin_source_epoch: false, earlier_policy_update_removed_admin: false, admin_still_listed_at_commit: true }
  )

  pure val AdminGateChoices: List[AdminGateInput] = List(
    { action_kind: "standalone_admin_policy_proposal", committer_is_active_admin: false, sender_is_active_admin: true, account_devices_required_in_parent: false, same_account_own_credential: false, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "standalone_admin_policy_proposal", committer_is_active_admin: true, sender_is_active_admin: false, account_devices_required_in_parent: false, same_account_own_credential: false, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "invite", committer_is_active_admin: true, sender_is_active_admin: true, account_devices_required_in_parent: false, same_account_own_credential: false, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "invite", committer_is_active_admin: false, sender_is_active_admin: false, account_devices_required_in_parent: false, same_account_own_credential: true, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "same_account_add", committer_is_active_admin: false, sender_is_active_admin: false, account_devices_required_in_parent: true, same_account_own_credential: true, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "same_account_remove", committer_is_active_admin: false, sender_is_active_admin: false, account_devices_required_in_parent: true, same_account_own_credential: false, target_other_leaf_same_account: true, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "same_account_add", committer_is_active_admin: false, sender_is_active_admin: false, account_devices_required_in_parent: false, same_account_own_credential: true, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "self_remove_proposal", committer_is_active_admin: false, sender_is_active_admin: false, account_devices_required_in_parent: false, same_account_own_credential: false, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "self_remove_proposal", committer_is_active_admin: false, sender_is_active_admin: true, account_devices_required_in_parent: false, same_account_own_credential: false, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: true, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "commit_self_remove", committer_is_active_admin: false, sender_is_active_admin: false, account_devices_required_in_parent: false, same_account_own_credential: false, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "commit_self_remove", committer_is_active_admin: false, sender_is_active_admin: false, account_devices_required_in_parent: false, same_account_own_credential: false, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: true, committer_is_current_member: true },
    { action_kind: "reinit", committer_is_active_admin: false, sender_is_active_admin: false, account_devices_required_in_parent: false, same_account_own_credential: false, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "remove_other", committer_is_active_admin: true, sender_is_active_admin: false, account_devices_required_in_parent: false, same_account_own_credential: false, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "change_required_components", committer_is_active_admin: true, sender_is_active_admin: false, account_devices_required_in_parent: false, same_account_own_credential: false, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true },
    { action_kind: "change_required_capabilities", committer_is_active_admin: false, sender_is_active_admin: false, account_devices_required_in_parent: false, same_account_own_credential: false, target_other_leaf_same_account: false, self_remove_sender_active_admin_source: false, committer_is_leaving_member: false, committer_is_current_member: true }
  )

  pure val AdminWelcomeChoices: List[AdminWelcomeInput] = List(
    { signer_account_active_admin_joined: true, signer_account_is_receiver_own: false, joined_state_requires_account_devices: false, admin_policy_component_present: true, otherwise_valid: true },
    { signer_account_active_admin_joined: false, signer_account_is_receiver_own: true, joined_state_requires_account_devices: true, admin_policy_component_present: true, otherwise_valid: true },
    { signer_account_active_admin_joined: false, signer_account_is_receiver_own: true, joined_state_requires_account_devices: false, admin_policy_component_present: true, otherwise_valid: true },
    { signer_account_active_admin_joined: true, signer_account_is_receiver_own: false, joined_state_requires_account_devices: false, admin_policy_component_present: false, otherwise_valid: true },
    { signer_account_active_admin_joined: true, signer_account_is_receiver_own: false, joined_state_requires_account_devices: false, admin_policy_component_present: true, otherwise_valid: false },
    { signer_account_active_admin_joined: false, signer_account_is_receiver_own: false, joined_state_requires_account_devices: false, admin_policy_component_present: true, otherwise_valid: true }
  )

  pure val AdminRemovalChoices: List[AdminRemovalInput] = List(
    { scenario: "component_remove", admin_policy_present: true, admin_policy_required: true, appdataupdate_targets_admin_policy: true, local_delete_or_abandon: false, requires_group_state_commit_choice: false, terminal_committer_active_admin: false, resulting_admin_list_equals_committer: false, elevation_attempt_choice: false, new_group_created: false },
    { scenario: "local_delete_abandon", admin_policy_present: true, admin_policy_required: true, appdataupdate_targets_admin_policy: false, local_delete_or_abandon: true, requires_group_state_commit_choice: true, terminal_committer_active_admin: false, resulting_admin_list_equals_committer: false, elevation_attempt_choice: false, new_group_created: false },
    { scenario: "terminal_disband", admin_policy_present: true, admin_policy_required: true, appdataupdate_targets_admin_policy: false, local_delete_or_abandon: false, requires_group_state_commit_choice: false, terminal_committer_active_admin: true, resulting_admin_list_equals_committer: true, elevation_attempt_choice: false, new_group_created: false },
    { scenario: "terminal_disband", admin_policy_present: true, admin_policy_required: true, appdataupdate_targets_admin_policy: false, local_delete_or_abandon: false, requires_group_state_commit_choice: false, terminal_committer_active_admin: true, resulting_admin_list_equals_committer: false, elevation_attempt_choice: false, new_group_created: false },
    { scenario: "frozen_group_elevation", admin_policy_present: true, admin_policy_required: true, appdataupdate_targets_admin_policy: false, local_delete_or_abandon: false, requires_group_state_commit_choice: false, terminal_committer_active_admin: false, resulting_admin_list_equals_committer: false, elevation_attempt_choice: true, new_group_created: false },
    { scenario: "component_remove", admin_policy_present: false, admin_policy_required: true, appdataupdate_targets_admin_policy: false, local_delete_or_abandon: false, requires_group_state_commit_choice: false, terminal_committer_active_admin: false, resulting_admin_list_equals_committer: false, elevation_attempt_choice: false, new_group_created: false },
    { scenario: "component_remove", admin_policy_present: true, admin_policy_required: false, appdataupdate_targets_admin_policy: false, local_delete_or_abandon: false, requires_group_state_commit_choice: false, terminal_committer_active_admin: false, resulting_admin_list_equals_committer: false, elevation_attempt_choice: false, new_group_created: false },
    { scenario: "component_remove", admin_policy_present: true, admin_policy_required: true, appdataupdate_targets_admin_policy: false, local_delete_or_abandon: false, requires_group_state_commit_choice: true, terminal_committer_active_admin: false, resulting_admin_list_equals_committer: false, elevation_attempt_choice: false, new_group_created: false }
  )

  pure val LifecycleComponentChoices: List[LifecycleComponentInput] = List(
    { predates_component: true, omits_component: true, omits_required_0x800c: true, enable_attempt: false, enabler_active_admin: false, adds_active_state: false, adds_required_0x800c: false, all_leaves_advertise_0x800c: false, remove_targets_0x800c: false },
    { predates_component: false, omits_component: true, omits_required_0x800c: true, enable_attempt: false, enabler_active_admin: false, adds_active_state: false, adds_required_0x800c: false, all_leaves_advertise_0x800c: false, remove_targets_0x800c: false },
    { predates_component: true, omits_component: true, omits_required_0x800c: true, enable_attempt: true, enabler_active_admin: true, adds_active_state: true, adds_required_0x800c: true, all_leaves_advertise_0x800c: true, remove_targets_0x800c: false },
    { predates_component: true, omits_component: true, omits_required_0x800c: true, enable_attempt: true, enabler_active_admin: false, adds_active_state: true, adds_required_0x800c: true, all_leaves_advertise_0x800c: true, remove_targets_0x800c: false },
    { predates_component: true, omits_component: true, omits_required_0x800c: true, enable_attempt: false, enabler_active_admin: false, adds_active_state: false, adds_required_0x800c: false, all_leaves_advertise_0x800c: false, remove_targets_0x800c: true },
    { predates_component: true, omits_component: false, omits_required_0x800c: true, enable_attempt: false, enabler_active_admin: false, adds_active_state: false, adds_required_0x800c: false, all_leaves_advertise_0x800c: false, remove_targets_0x800c: false },
    { predates_component: false, omits_component: false, omits_required_0x800c: true, enable_attempt: false, enabler_active_admin: false, adds_active_state: false, adds_required_0x800c: false, all_leaves_advertise_0x800c: false, remove_targets_0x800c: false },
    { predates_component: false, omits_component: false, omits_required_0x800c: false, enable_attempt: false, enabler_active_admin: false, adds_active_state: false, adds_required_0x800c: false, all_leaves_advertise_0x800c: false, remove_targets_0x800c: false },
    { predates_component: true, omits_component: true, omits_required_0x800c: true, enable_attempt: true, enabler_active_admin: true, adds_active_state: true, adds_required_0x800c: true, all_leaves_advertise_0x800c: false, remove_targets_0x800c: false },
    { predates_component: true, omits_component: true, omits_required_0x800c: true, enable_attempt: true, enabler_active_admin: true, adds_active_state: false, adds_required_0x800c: true, all_leaves_advertise_0x800c: true, remove_targets_0x800c: false }
  )

  action init = all {
    s' = {
      placement_events: List(), negotiation_events: List(), support_events: List(),
      activation_events: List(), common_auth_events: List(), diff_rule_events: List(),
      update_indep_events: List(), update_form_events: List(), removal_rule_events: List(),
      check_agreement_events: List(), special_id_events: List(), opaque_handling_events: List(),
      optional_use_events: List(), opaque_update_events: List(), conf_activation_events: List(),
      conf_wrapkey_events: List(), required_set_events: List(), admin_state_events: List(),
      admin_selfremove_events: List(), admin_gate_events: List(), admin_welcome_events: List(),
      admin_removal_events: List(), lifecycle_component_events: List()
    }
  }

  action attemptPlacement(x: PlacementInput): bool = {
    val ev: PlacementEvent = {
      input: x,
      placement_valid: placementValidRule(x),
      reinterpreted: placementReinterpretedRule(x)
    }
    all { s' = s.with("placement_events", s.placement_events.append(ev)) }
  }

  action attemptNegotiation(x: NegotiationInput): bool = {
    val ev: NegotiationEvent = {
      input: x,
      implementation_compliant: negotiationImplementationCompliantRule(x),
      keypackage_compliant: negotiationKeyPackageCompliantRule(x),
      new_group_compliant: negotiationNewGroupCompliantRule(x)
    }
    all { s' = s.with("negotiation_events", s.negotiation_events.append(ev)) }
  }

  action attemptSupport(x: SupportInput): bool = {
    val ev: SupportEvent = {
      input: x,
      advertised_unsupported: supportAdvertisedUnsupportedRule(x),
      replacement_advertises_all_supported: supportReplacementAllSupportedRule(x),
      dropped_required_support: supportDroppedRequiredRule(x),
      stops_advertising_dropped: supportStopsAdvertisingDroppedRule(x),
      replaces_stale_leaf: supportReplacesStaleRule(x)
    }
    all { s' = s.with("support_events", s.support_events.append(ev)) }
  }

  action attemptActivation(x: ActivationInput): bool = {
    val ev: ActivationEvent = {
      input: x,
      opaque_entry_removed: activationOpaqueRemovedRule(x),
      activation_permitted: activationPermittedRule(x),
      activated_without_request: activationWithoutRequestRule(x),
      component_policy_compliant: activationPolicyCompliantRule(x)
    }
    all { s' = s.with("activation_events", s.activation_events.append(ev)) }
  }

  action attemptCommonAuth(x: CommonAuthInput): bool = {
    val ev: CommonAuthEvent = {
      input: x,
      admin_authorized: commonAdminAuthorizedRule(x),
      required_removal_allowed: commonRequiredRemovalAllowedRule(x)
    }
    all { s' = s.with("common_auth_events", s.common_auth_events.append(ev)) }
  }

  action attemptDiffRule(x: DiffRuleInput): bool = {
    val ev: DiffRuleEvent = {
      input: x,
      documented_rule_valid: diffDocumentedValidRule(x),
      order_independent: diffOrderIndependentRule(x)
    }
    all { s' = s.with("diff_rule_events", s.diff_rule_events.append(ev)) }
  }

  action attemptUpdateIndep(x: UpdateIndepInput): bool = {
    val ev: UpdateIndepEvent = {
      input: x,
      reads_only_allowed_inputs: updateIndepAllowedRule(x),
      forbidden_reader: updateIndepForbiddenRule(x)
    }
    all { s' = s.with("update_indep_events", s.update_indep_events.append(ev)) }
  }

  action attemptUpdateForm(x: UpdateFormInput): bool = {
    val ev: UpdateFormEvent = { input: x, proposal_form_accepted: updateFormAcceptedRule(x) }
    all { s' = s.with("update_form_events", s.update_form_events.append(ev)) }
  }

  action attemptRemovalRule(x: RemovalRuleInput): bool = {
    val ev: RemovalRuleEvent = {
      input: x,
      required_state_removal_clears_required_list: removalRequiredClearsListRule(x),
      atomic_same_commit_allowed: removalAtomicAllowedRule(x),
      policy_compliant: removalPolicyCompliantRule(x),
      special_0x0001_removal_rejected: removalSpecial0x0001RejectedRule(x)
    }
    all { s' = s.with("removal_rule_events", s.removal_rule_events.append(ev)) }
  }

  action attemptCheckAgreement(x: CheckAgreementInput): bool = {
    val ev: CheckAgreementEvent = {
      input: x,
      outcome: checkAgreementOutcomeRule(x),
      context_independent: checkAgreementContextIndependentRule(x)
    }
    all { s' = s.with("check_agreement_events", s.check_agreement_events.append(ev)) }
  }

  action attemptSpecialId(x: SpecialIdInput): bool = {
    val ev: SpecialIdEvent = {
      input: x,
      accepted: specialIdAcceptedRule(x),
      marks_last_resort: specialMarksLastResortRule(x),
      components_list_required: specialComponentsListRequiredRule(x)
    }
    all { s' = s.with("special_id_events", s.special_id_events.append(ev)) }
  }

  action attemptOpaqueHandling(x: OpaqueHandlingInput): bool = {
    val ev: OpaqueHandlingEvent = {
      input: x,
      opaque_rule_applied: opaqueRuleAppliedRule(x),
      object_valid: opaqueObjectValidRule(x),
      bytes_preserved_exactly: opaqueBytesPreservedRule(x),
      transition_vetoed: opaqueTransitionVetoedRule(x)
    }
    all { s' = s.with("opaque_handling_events", s.opaque_handling_events.append(ev)) }
  }

  action attemptOptionalUse(x: OptionalUseInput): bool = {
    val ev: OptionalUseEvent = {
      input: x,
      validated_before_use: optionalValidatedBeforeUseRule(x),
      use_permitted: optionalUsePermittedRule(x),
      verified_value_available: optionalVerifiedValueAvailableRule(x)
    }
    all { s' = s.with("optional_use_events", s.optional_use_events.append(ev)) }
  }

  action attemptOpaqueUpdate(x: OpaqueUpdateInput): bool = {
    val ev: OpaqueUpdateEvent = {
      input: x,
      operation_succeeds: opaqueUpdateSucceedsRule(x),
      remove_failed_absent: opaqueUpdateRemoveFailedRule(x),
      dictionary_changed: opaqueUpdateDictionaryChangedRule(x),
      entry_deleted: opaqueUpdateEntryDeletedRule(x),
      entry_value_after: opaqueUpdateEntryValueAfterRule(x),
      ephemeral_accepted: opaqueUpdateEphemeralAcceptedRule(x),
      ephemeral_sent: opaqueUpdateEphemeralSentRule(x)
    }
    all { s' = s.with("opaque_update_events", s.opaque_update_events.append(ev)) }
  }

  action attemptConfActivation(x: ConfActivationInput): bool = {
    val ev: ConfActivationEvent = {
      input: x,
      activation_accepted: confActivationAcceptedRule(x),
      subsequent_update_accepted: confActivationSubsequentUpdateAcceptedRule(x)
    }
    all { s' = s.with("conf_activation_events", s.conf_activation_events.append(ev)) }
  }

  action attemptConfWrapKey(x: ConfWrapKeyInput): bool = {
    val ev: ConfWrapKeyEvent = {
      input: x,
      candidate_accepted: confWrapKeyCandidateAcceptedRule(x),
      add_accepted: confWrapKeyAddAcceptedRule(x),
      welcome_accepted: confWrapKeyWelcomeAcceptedRule(x),
      bytes_used_as_key: confWrapKeyBytesUsedAsKeyRule(x)
    }
    all { s' = s.with("conf_wrapkey_events", s.conf_wrapkey_events.append(ev)) }
  }

  action attemptRequiredSet(x: RequiredSetInput): bool = {
    val ev: RequiredSetEvent = {
      input: x,
      requirements_compliant: requiredSetCompliantRule(x),
      includes_retired_in_new_group: requiredSetIncludesRetiredInNewRule(x)
    }
    all { s' = s.with("required_set_events", s.required_set_events.append(ev)) }
  }

  action attemptAdminState(x: AdminStateInput): bool = {
    val ev: AdminStateEvent = {
      input: x,
      state_valid: adminStateValidRule(x),
      commit_valid: adminCommitValidRule(x)
    }
    all { s' = s.with("admin_state_events", s.admin_state_events.append(ev)) }
  }

  action attemptAdminSelfRemove(x: AdminSelfRemoveInput): bool = {
    val ev: AdminSelfRemoveEvent = {
      input: x,
      proposal_invalid: adminSelfRemoveProposalInvalidRule(x),
      admin_listed_at_selfremove: adminListedAtSelfRemoveRule(x),
      coupling_rule_applies: adminSelfRemoveCouplingAppliesRule(x)
    }
    all { s' = s.with("admin_selfremove_events", s.admin_selfremove_events.append(ev)) }
  }

  action attemptAdminGate(x: AdminGateInput): bool = {
    val ev: AdminGateEvent = {
      input: x,
      authorized: adminGateAuthorizedRule(x),
      source_epoch_selfremove_valid: adminGateSelfRemoveSourceValidRule(x)
    }
    all { s' = s.with("admin_gate_events", s.admin_gate_events.append(ev)) }
  }

  action attemptAdminWelcome(x: AdminWelcomeInput): bool = {
    val ev: AdminWelcomeEvent = {
      input: x,
      inviter_authorized: adminWelcomeAuthorizedRule(x),
      welcome_accepted: adminWelcomeAcceptedRule(x)
    }
    all { s' = s.with("admin_welcome_events", s.admin_welcome_events.append(ev)) }
  }

  action attemptAdminRemoval(x: AdminRemovalInput): bool = {
    val ev: AdminRemovalEvent = {
      input: x,
      component_removal_valid: adminRemovalValidRule(x),
      local_delete_requires_commit: adminLocalDeleteRequiresCommitRule(x),
      terminal_state_valid: adminTerminalStateValidRule(x),
      elevation_permitted: adminElevationPermittedRule(x)
    }
    all { s' = s.with("admin_removal_events", s.admin_removal_events.append(ev)) }
  }

  action attemptLifecycleComponent(x: LifecycleComponentInput): bool = {
    val ev: LifecycleComponentEvent = {
      input: x,
      predating_group_valid: lifecyclePredatingValidRule(x),
      enable_commit_valid: lifecycleEnableValidRule(x),
      removal_valid: lifecycleRemovalValidRule(x)
    }
    all { s' = s.with("lifecycle_component_events", s.lifecycle_component_events.append(ev)) }
  }

  action randomPlacement = {
    nondet i = 0.to(PlacementChoices.length() - 1).oneOf()
    all { attemptPlacement(PlacementChoices.nth(i)) }
  }
  action randomNegotiation = {
    nondet i = 0.to(NegotiationChoices.length() - 1).oneOf()
    all { attemptNegotiation(NegotiationChoices.nth(i)) }
  }
  action randomSupport = {
    nondet i = 0.to(SupportChoices.length() - 1).oneOf()
    all { attemptSupport(SupportChoices.nth(i)) }
  }
  action randomActivation = {
    nondet i = 0.to(ActivationChoices.length() - 1).oneOf()
    all { attemptActivation(ActivationChoices.nth(i)) }
  }
  action randomCommonAuth = {
    nondet i = 0.to(CommonAuthChoices.length() - 1).oneOf()
    all { attemptCommonAuth(CommonAuthChoices.nth(i)) }
  }
  action randomDiffRule = {
    nondet i = 0.to(DiffRuleChoices.length() - 1).oneOf()
    all { attemptDiffRule(DiffRuleChoices.nth(i)) }
  }
  action randomUpdateIndep = {
    nondet i = 0.to(UpdateIndepChoices.length() - 1).oneOf()
    all { attemptUpdateIndep(UpdateIndepChoices.nth(i)) }
  }
  action randomUpdateForm = {
    nondet i = 0.to(UpdateFormChoices.length() - 1).oneOf()
    all { attemptUpdateForm(UpdateFormChoices.nth(i)) }
  }
  action randomRemovalRule = {
    nondet i = 0.to(RemovalRuleChoices.length() - 1).oneOf()
    all { attemptRemovalRule(RemovalRuleChoices.nth(i)) }
  }
  action randomCheckAgreement = {
    nondet i = 0.to(CheckAgreementChoices.length() - 1).oneOf()
    all { attemptCheckAgreement(CheckAgreementChoices.nth(i)) }
  }
  action randomSpecialId = {
    nondet i = 0.to(SpecialIdChoices.length() - 1).oneOf()
    all { attemptSpecialId(SpecialIdChoices.nth(i)) }
  }
  action randomOpaqueHandling = {
    nondet i = 0.to(OpaqueHandlingChoices.length() - 1).oneOf()
    all { attemptOpaqueHandling(OpaqueHandlingChoices.nth(i)) }
  }
  action randomOptionalUse = {
    nondet i = 0.to(OptionalUseChoices.length() - 1).oneOf()
    all { attemptOptionalUse(OptionalUseChoices.nth(i)) }
  }
  action randomOpaqueUpdate = {
    nondet i = 0.to(OpaqueUpdateChoices.length() - 1).oneOf()
    all { attemptOpaqueUpdate(OpaqueUpdateChoices.nth(i)) }
  }
  action randomConfActivation = {
    nondet i = 0.to(ConfActivationChoices.length() - 1).oneOf()
    all { attemptConfActivation(ConfActivationChoices.nth(i)) }
  }
  action randomConfWrapKey = {
    nondet i = 0.to(ConfWrapKeyChoices.length() - 1).oneOf()
    all { attemptConfWrapKey(ConfWrapKeyChoices.nth(i)) }
  }
  action randomRequiredSet = {
    nondet i = 0.to(RequiredSetChoices.length() - 1).oneOf()
    all { attemptRequiredSet(RequiredSetChoices.nth(i)) }
  }
  action randomAdminState = {
    nondet i = 0.to(AdminStateChoices.length() - 1).oneOf()
    all { attemptAdminState(AdminStateChoices.nth(i)) }
  }
  action randomAdminSelfRemove = {
    nondet i = 0.to(AdminSelfRemoveChoices.length() - 1).oneOf()
    all { attemptAdminSelfRemove(AdminSelfRemoveChoices.nth(i)) }
  }
  action randomAdminGate = {
    nondet i = 0.to(AdminGateChoices.length() - 1).oneOf()
    all { attemptAdminGate(AdminGateChoices.nth(i)) }
  }
  action randomAdminWelcome = {
    nondet i = 0.to(AdminWelcomeChoices.length() - 1).oneOf()
    all { attemptAdminWelcome(AdminWelcomeChoices.nth(i)) }
  }
  action randomAdminRemoval = {
    nondet i = 0.to(AdminRemovalChoices.length() - 1).oneOf()
    all { attemptAdminRemoval(AdminRemovalChoices.nth(i)) }
  }
  action randomLifecycleComponent = {
    nondet i = 0.to(LifecycleComponentChoices.length() - 1).oneOf()
    all { attemptLifecycleComponent(LifecycleComponentChoices.nth(i)) }
  }

  action step = any {
    randomPlacement, randomNegotiation, randomSupport, randomActivation,
    randomCommonAuth, randomDiffRule, randomUpdateIndep, randomUpdateForm,
    randomRemovalRule, randomCheckAgreement, randomSpecialId, randomOpaqueHandling,
    randomOptionalUse, randomOpaqueUpdate, randomConfActivation, randomConfWrapKey,
    randomRequiredSet, randomAdminState, randomAdminSelfRemove, randomAdminGate,
    randomAdminWelcome, randomAdminRemoval, randomLifecycleComponent
  }
}
