// Account devices v1: component data prohibition, same-account Adds/Removes,
// authorization shape, support invariant, leaf limit, sender rules, activation,
// non-removal lifetime and migration behavior.
// Upstream: spec-source/app-components/account-devices-v1.md L31-236.
module account_devices {
  import types.* from "./types"

  pure val ADMaxLeavesPerAccount = 20

  type DataInput = {
    role: str,
    location: str,
    writes_dictionary_entry: bool,
    writes_ephemeral_or_safeaad: bool,
    receiver_group_requires_component: bool,
    parent_requires_component: bool,
    resulting_requires_component: bool,
    is_commit: bool,
    is_welcome: bool,
    result_has_groupcontext_entry: bool,
    result_has_leafnode_entry: bool,
    adds_keypackage: bool,
    added_keypackage_has_800d_entry: bool,
    groupinfo_has_800d_entry: bool,
    has_app_data_update_targeting_800d: bool
  }
  type DataEvent = {
    input: DataInput,
    producer_compliant: bool,
    receiver_checks_location: bool,
    commit_invalid_for_result_state_entry: bool,
    welcome_rejected_for_groupinfo_entry: bool,
    commit_invalid_for_appdataupdate_target: bool
  }

  type SameAccountInput = {
    operation_kind: str,
    parent_requires_component: bool,
    resulting_requires_component: bool,
    committer_is_active_admin: bool,
    other_operations_authorized_for_committer: bool,
    committer_is_current_member: bool,
    credential_identity_matches_committer: bool,
    target_other_leaf_same_account: bool,
    proposal_carried_by_value: bool,
    keypackage_advertises_required_capabilities: bool,
    has_same_account_operation: bool,
    contains_app_data_update: bool,
    contains_groupcontext_extensions: bool,
    contains_update: bool,
    contains_self_remove: bool,
    contains_any_other_proposal: bool,
    references_proposal_ref: bool
  }
  type SameAccountEvent = {
    input: SameAccountInput,
    same_account_operation_wellformed: bool,
    same_account_commit_shape_valid: bool,
    authorized: bool,
    add_capabilities_ok: bool,
    combine_with_other_operations_allowed: bool,
    authorization_failure: bool
  }

  type ResultStateInput = {
    resulting_requires_component: bool,
    all_current_leaves_advertise_component: bool,
    max_account_leaf_count: int,
    committer_is_active_admin: bool,
    is_same_account_commit: bool,
    is_activation_commit: bool
  }
  type ResultStateEvent = {
    input: ResultStateInput,
    support_invariant_holds: bool,
    leaf_limit_holds: bool,
    commit_valid: bool,
    creates_candidate_edge: bool
  }

  type SenderInput = {
    rule_case: str,
    receiver_rejects_for_sender_rule: bool,
    sender_rule_broken: bool,
    is_same_account_add_commit: bool,
    authenticated_device_approved: bool,
    is_founding_add_commit: bool,
    is_own_account_keypackage: bool,
    ordinary_selection_rules_followed: bool,
    drops_or_omits_group_requirement: bool,
    remove_purpose: str
  }
  type SenderEvent = {
    input: SenderInput,
    receiver_rejection_permitted: bool,
    same_account_add_commit_permitted: bool,
    requirement_drop_permitted: bool,
    founding_own_account_add_permitted: bool,
    remove_purpose_recommended: bool
  }

  type ActivationInput = {
    committer_is_active_admin: bool,
    parent_requires_component: bool,
    changes_required_component_list: bool,
    all_current_leaves_advertise_component: bool,
    any_leaf_carries_800d_entry: bool,
    any_account_over_leaf_limit: bool
  }
  type ActivationEvent = {
    input: ActivationInput,
    activation_authorized: bool,
    activation_ready: bool,
    activation_recommended: bool
  }

  type RemovalInput = {
    parent_requires_component: bool,
    resulting_requires_component: bool,
    committer_is_active_admin: bool,
    would_drop_requirement: bool,
    has_app_data_update_remove_targeting_800d: bool
  }
  type RemovalEvent = {
    input: RemovalInput,
    commit_valid_for_requirement: bool,
    requirement_removal_authorized: bool,
    appdata_update_remove_invalid: bool
  }

  type MigrationInput = {
    requires_component: bool,
    group_otherwise_valid: bool,
    operation_kind: str,
    committer_is_active_admin: bool,
    committer_is_current_member: bool,
    credential_identity_matches_committer: bool,
    target_other_leaf_same_account: bool
  }
  type MigrationEvent = {
    input: MigrationInput,
    group_remains_valid: bool,
    ordinary_admin_rules_apply: bool,
    component_authorizes_nothing: bool,
    authorized: bool
  }

  type ADState = {
    data_events: List[DataEvent],
    same_account_events: List[SameAccountEvent],
    result_events: List[ResultStateEvent],
    sender_events: List[SenderEvent],
    activation_events: List[ActivationEvent],
    removal_events: List[RemovalEvent],
    migration_events: List[MigrationEvent]
  }

  var s: ADState

  // ---- model decision helpers (properties do not call these) ----

  pure def producerCompliantRule(x: DataInput): bool =
    if (x.role != "producer") true
    else and {
      not(x.writes_dictionary_entry and (
        x.location == "groupcontext" or x.location == "leafnode" or
        x.location == "keypackage" or x.location == "groupinfo")),
      not(x.writes_ephemeral_or_safeaad and (
        x.location == "app_ephemeral" or x.location == "safe_aad"))
    }

  pure def receiverChecksLocationRule(x: DataInput): bool =
    x.role == "receiver" and x.receiver_group_requires_component

  pure def commitInvalidResultStateEntryRule(x: DataInput): bool =
    x.is_commit and x.resulting_requires_component and
      (x.result_has_groupcontext_entry or x.result_has_leafnode_entry or
        (x.adds_keypackage and x.added_keypackage_has_800d_entry))

  pure def welcomeRejectedGroupInfoRule(x: DataInput): bool =
    x.is_welcome and x.resulting_requires_component and x.groupinfo_has_800d_entry

  pure def commitInvalidAppDataUpdateRule(x: DataInput): bool =
    x.has_app_data_update_targeting_800d and x.parent_requires_component

  pure def sameAccountShapeRule(x: SameAccountInput): bool =
    and {
      x.has_same_account_operation,
      not(x.contains_app_data_update),
      not(x.contains_groupcontext_extensions),
      not(x.contains_update),
      not(x.contains_self_remove),
      not(x.contains_any_other_proposal),
      not(x.references_proposal_ref)
    }

  pure def sameAccountOperationWellformedRule(x: SameAccountInput): bool =
    and {
      x.has_same_account_operation,
      x.operation_kind == "add" or x.operation_kind == "remove",
      x.proposal_carried_by_value,
      x.credential_identity_matches_committer,
      (x.operation_kind == "add") implies x.keypackage_advertises_required_capabilities,
      (x.operation_kind == "remove") implies x.target_other_leaf_same_account
    }

  pure def sameAccountAuthorizedRule(x: SameAccountInput): bool =
    and {
      x.parent_requires_component,
      x.committer_is_current_member,
      x.has_same_account_operation,
      x.proposal_carried_by_value,
      x.credential_identity_matches_committer,
      (x.operation_kind == "add") implies x.keypackage_advertises_required_capabilities,
      (x.operation_kind == "remove") implies x.target_other_leaf_same_account,
      if (x.committer_is_active_admin)
        x.other_operations_authorized_for_committer
      else
        sameAccountShapeRule(x)
    }

  pure def addCapabilitiesOkRule(x: SameAccountInput): bool =
    if (x.operation_kind == "add" and x.has_same_account_operation)
      x.keypackage_advertises_required_capabilities
    else true

  pure def adminCombineAllowedRule(x: SameAccountInput): bool =
    and {
      x.committer_is_active_admin,
      x.parent_requires_component,
      x.committer_is_current_member,
      x.has_same_account_operation,
      x.other_operations_authorized_for_committer
    }

  pure def authorizationFailureRule(x: SameAccountInput): bool =
    and {
      x.parent_requires_component,
      x.committer_is_current_member,
      x.has_same_account_operation,
      not(x.committer_is_active_admin),
      not(sameAccountShapeRule(x))
    }

  pure def supportInvariantHoldsRule(x: ResultStateInput): bool =
    not(x.resulting_requires_component) or x.all_current_leaves_advertise_component

  pure def leafLimitHoldsRule(x: ResultStateInput): bool =
    not(x.resulting_requires_component) or
      x.max_account_leaf_count <= ADMaxLeavesPerAccount

  pure def resultCommitValidRule(x: ResultStateInput): bool =
    supportInvariantHoldsRule(x) and leafLimitHoldsRule(x)

  pure def resultCreatesCandidateEdgeRule(x: ResultStateInput): bool =
    resultCommitValidRule(x)

  pure def receiverRejectionPermittedRule(x: SenderInput): bool = false

  pure def sameAccountAddCommitPermittedRule(x: SenderInput): bool =
    if (x.is_same_account_add_commit)
      if (x.is_founding_add_commit) true
      else x.authenticated_device_approved
    else true

  pure def requirementDropPermittedRule(x: SenderInput): bool = false

  pure def foundingOwnAccountAddPermittedRule(x: SenderInput): bool =
    x.is_founding_add_commit and x.is_own_account_keypackage and
      x.ordinary_selection_rules_followed

  pure def removePurposeRecommendedRule(x: SenderInput): bool =
    x.remove_purpose == "user_decision" or
    x.remove_purpose == "device_request" or
    x.remove_purpose == "slot_gone_cleanup"

  pure def activationAuthorizedRule(x: ActivationInput): bool =
    x.committer_is_active_admin

  pure def activationReadyRule(x: ActivationInput): bool =
    and {
      x.all_current_leaves_advertise_component,
      not(x.any_leaf_carries_800d_entry),
      not(x.any_account_over_leaf_limit)
    }

  pure def activationRecommendedRule(x: ActivationInput): bool =
    x.committer_is_active_admin and not(x.parent_requires_component) and
      activationReadyRule(x)

  pure def dropAttempt(x: RemovalInput): bool =
    x.would_drop_requirement or not(x.resulting_requires_component)

  pure def commitValidForRequirementRule(x: RemovalInput): bool =
    not(x.parent_requires_component and dropAttempt(x))

  pure def requirementRemovalAuthorizedRule(x: RemovalInput): bool =
    not(x.parent_requires_component and dropAttempt(x))

  pure def appDataUpdateRemoveInvalidRule(x: RemovalInput): bool =
    x.has_app_data_update_remove_targeting_800d and x.parent_requires_component

  pure def groupRemainsValidRule(x: MigrationInput): bool =
    x.group_otherwise_valid

  pure def ordinaryAdminRulesApplyRule(x: MigrationInput): bool =
    not(x.requires_component)

  pure def componentAuthorizesNothingRule(x: MigrationInput): bool =
    not(x.requires_component)

  pure def migrationAuthorizedRule(x: MigrationInput): bool =
    and {
      x.committer_is_current_member,
      x.credential_identity_matches_committer,
      x.target_other_leaf_same_account,
      if (x.requires_component) true else x.committer_is_active_admin
    }

  // ---- template lists ----

  pure val DataChoices: List[DataInput] = List(
    { role: "producer", location: "groupcontext", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: false, parent_requires_component: false, resulting_requires_component: false, is_commit: false, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "producer", location: "groupcontext", writes_dictionary_entry: true, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: false, parent_requires_component: false, resulting_requires_component: false, is_commit: false, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "producer", location: "leafnode", writes_dictionary_entry: true, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: false, parent_requires_component: false, resulting_requires_component: false, is_commit: false, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "producer", location: "keypackage", writes_dictionary_entry: true, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: false, parent_requires_component: false, resulting_requires_component: false, is_commit: false, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "producer", location: "groupinfo", writes_dictionary_entry: true, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: false, parent_requires_component: false, resulting_requires_component: false, is_commit: false, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "producer", location: "app_ephemeral", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: true, receiver_group_requires_component: false, parent_requires_component: false, resulting_requires_component: false, is_commit: false, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "producer", location: "safe_aad", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: true, receiver_group_requires_component: false, parent_requires_component: false, resulting_requires_component: false, is_commit: false, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "receiver", location: "leafnode", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: true, parent_requires_component: false, resulting_requires_component: false, is_commit: false, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "receiver", location: "groupinfo", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: false, parent_requires_component: false, resulting_requires_component: false, is_commit: false, is_welcome: true, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: true, has_app_data_update_targeting_800d: false },
    { role: "receiver", location: "groupcontext", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: true, parent_requires_component: false, resulting_requires_component: false, is_commit: false, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "receiver", location: "groupcontext", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: true, parent_requires_component: false, resulting_requires_component: true, is_commit: true, is_welcome: false, result_has_groupcontext_entry: true, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "receiver", location: "leafnode", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: true, parent_requires_component: false, resulting_requires_component: true, is_commit: true, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: true, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "receiver", location: "keypackage", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: true, parent_requires_component: false, resulting_requires_component: true, is_commit: true, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: true, added_keypackage_has_800d_entry: true, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "receiver", location: "groupcontext", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: false, parent_requires_component: false, resulting_requires_component: false, is_commit: true, is_welcome: false, result_has_groupcontext_entry: true, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: false },
    { role: "receiver", location: "groupinfo", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: true, parent_requires_component: false, resulting_requires_component: true, is_commit: false, is_welcome: true, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: true, has_app_data_update_targeting_800d: false },
    { role: "receiver", location: "groupinfo", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: false, parent_requires_component: false, resulting_requires_component: false, is_commit: false, is_welcome: true, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: true, has_app_data_update_targeting_800d: false },
    { role: "receiver", location: "groupcontext", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: true, parent_requires_component: true, resulting_requires_component: true, is_commit: true, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: true },
    { role: "receiver", location: "groupcontext", writes_dictionary_entry: false, writes_ephemeral_or_safeaad: false, receiver_group_requires_component: false, parent_requires_component: false, resulting_requires_component: false, is_commit: true, is_welcome: false, result_has_groupcontext_entry: false, result_has_leafnode_entry: false, adds_keypackage: false, added_keypackage_has_800d_entry: false, groupinfo_has_800d_entry: false, has_app_data_update_targeting_800d: true }
  )

  pure val SameAccountChoices: List[SameAccountInput] = List(
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "remove", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: true, other_operations_authorized_for_committer: true, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: true, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: true, other_operations_authorized_for_committer: true, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "remove", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: true, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: true, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: true, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: true, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: true, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: true, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: true },
    { operation_kind: "add", parent_requires_component: false, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: false, resulting_requires_component: true, committer_is_active_admin: true, other_operations_authorized_for_committer: true, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: false, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: false, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "remove", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: false, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true, proposal_carried_by_value: false, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false },
    { operation_kind: "add", parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, other_operations_authorized_for_committer: false, committer_is_current_member: true, credential_identity_matches_committer: false, target_other_leaf_same_account: true, proposal_carried_by_value: true, keypackage_advertises_required_capabilities: true, has_same_account_operation: true, contains_app_data_update: false, contains_groupcontext_extensions: false, contains_update: false, contains_self_remove: false, contains_any_other_proposal: false, references_proposal_ref: false }
  )

  pure val ResultStateChoices: List[ResultStateInput] = List(
    { resulting_requires_component: true, all_current_leaves_advertise_component: true, max_account_leaf_count: 2, committer_is_active_admin: false, is_same_account_commit: false, is_activation_commit: false },
    { resulting_requires_component: true, all_current_leaves_advertise_component: false, max_account_leaf_count: 2, committer_is_active_admin: false, is_same_account_commit: false, is_activation_commit: false },
    { resulting_requires_component: true, all_current_leaves_advertise_component: true, max_account_leaf_count: 20, committer_is_active_admin: true, is_same_account_commit: false, is_activation_commit: true },
    { resulting_requires_component: true, all_current_leaves_advertise_component: true, max_account_leaf_count: 21, committer_is_active_admin: false, is_same_account_commit: false, is_activation_commit: false },
    { resulting_requires_component: true, all_current_leaves_advertise_component: true, max_account_leaf_count: 21, committer_is_active_admin: false, is_same_account_commit: true, is_activation_commit: false },
    { resulting_requires_component: true, all_current_leaves_advertise_component: true, max_account_leaf_count: 21, committer_is_active_admin: true, is_same_account_commit: false, is_activation_commit: true },
    { resulting_requires_component: false, all_current_leaves_advertise_component: false, max_account_leaf_count: 50, committer_is_active_admin: false, is_same_account_commit: false, is_activation_commit: false },
    { resulting_requires_component: true, all_current_leaves_advertise_component: false, max_account_leaf_count: 21, committer_is_active_admin: false, is_same_account_commit: false, is_activation_commit: false },
    { resulting_requires_component: true, all_current_leaves_advertise_component: false, max_account_leaf_count: 2, committer_is_active_admin: false, is_same_account_commit: false, is_activation_commit: true }
  )

  pure val SenderChoices: List[SenderInput] = List(
    { rule_case: "receiver_no_reject", receiver_rejects_for_sender_rule: true, sender_rule_broken: true, is_same_account_add_commit: false, authenticated_device_approved: false, is_founding_add_commit: false, is_own_account_keypackage: false, ordinary_selection_rules_followed: false, drops_or_omits_group_requirement: false, remove_purpose: "unrelated" },
    { rule_case: "same_account_add_auth", receiver_rejects_for_sender_rule: false, sender_rule_broken: false, is_same_account_add_commit: true, authenticated_device_approved: true, is_founding_add_commit: false, is_own_account_keypackage: true, ordinary_selection_rules_followed: true, drops_or_omits_group_requirement: false, remove_purpose: "user_decision" },
    { rule_case: "same_account_add_auth", receiver_rejects_for_sender_rule: false, sender_rule_broken: false, is_same_account_add_commit: true, authenticated_device_approved: false, is_founding_add_commit: false, is_own_account_keypackage: true, ordinary_selection_rules_followed: true, drops_or_omits_group_requirement: false, remove_purpose: "device_request" },
    { rule_case: "founding_own_add", receiver_rejects_for_sender_rule: false, sender_rule_broken: false, is_same_account_add_commit: true, authenticated_device_approved: false, is_founding_add_commit: true, is_own_account_keypackage: true, ordinary_selection_rules_followed: true, drops_or_omits_group_requirement: false, remove_purpose: "slot_gone_cleanup" },
    { rule_case: "founding_own_add", receiver_rejects_for_sender_rule: false, sender_rule_broken: false, is_same_account_add_commit: true, authenticated_device_approved: false, is_founding_add_commit: true, is_own_account_keypackage: true, ordinary_selection_rules_followed: false, drops_or_omits_group_requirement: false, remove_purpose: "user_decision" },
    { rule_case: "requirement_drop", receiver_rejects_for_sender_rule: true, sender_rule_broken: true, is_same_account_add_commit: true, authenticated_device_approved: true, is_founding_add_commit: false, is_own_account_keypackage: true, ordinary_selection_rules_followed: true, drops_or_omits_group_requirement: true, remove_purpose: "device_request" },
    { rule_case: "requirement_drop", receiver_rejects_for_sender_rule: false, sender_rule_broken: false, is_same_account_add_commit: true, authenticated_device_approved: true, is_founding_add_commit: false, is_own_account_keypackage: true, ordinary_selection_rules_followed: true, drops_or_omits_group_requirement: true, remove_purpose: "slot_gone_cleanup" },
    { rule_case: "remove_purpose", receiver_rejects_for_sender_rule: false, sender_rule_broken: false, is_same_account_add_commit: true, authenticated_device_approved: true, is_founding_add_commit: false, is_own_account_keypackage: true, ordinary_selection_rules_followed: true, drops_or_omits_group_requirement: false, remove_purpose: "unrelated" }
  )

  pure val ActivationChoices: List[ActivationInput] = List(
    { committer_is_active_admin: true, parent_requires_component: false, changes_required_component_list: true, all_current_leaves_advertise_component: true, any_leaf_carries_800d_entry: false, any_account_over_leaf_limit: false },
    { committer_is_active_admin: false, parent_requires_component: false, changes_required_component_list: true, all_current_leaves_advertise_component: true, any_leaf_carries_800d_entry: false, any_account_over_leaf_limit: false },
    { committer_is_active_admin: true, parent_requires_component: false, changes_required_component_list: true, all_current_leaves_advertise_component: false, any_leaf_carries_800d_entry: false, any_account_over_leaf_limit: false },
    { committer_is_active_admin: true, parent_requires_component: false, changes_required_component_list: true, all_current_leaves_advertise_component: true, any_leaf_carries_800d_entry: true, any_account_over_leaf_limit: false },
    { committer_is_active_admin: true, parent_requires_component: false, changes_required_component_list: true, all_current_leaves_advertise_component: true, any_leaf_carries_800d_entry: false, any_account_over_leaf_limit: true },
    { committer_is_active_admin: true, parent_requires_component: true, changes_required_component_list: true, all_current_leaves_advertise_component: true, any_leaf_carries_800d_entry: false, any_account_over_leaf_limit: false },
    { committer_is_active_admin: false, parent_requires_component: true, changes_required_component_list: true, all_current_leaves_advertise_component: true, any_leaf_carries_800d_entry: false, any_account_over_leaf_limit: false },
    { committer_is_active_admin: false, parent_requires_component: false, changes_required_component_list: false, all_current_leaves_advertise_component: true, any_leaf_carries_800d_entry: false, any_account_over_leaf_limit: false }
  )

  pure val RemovalChoices: List[RemovalInput] = List(
    { parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, would_drop_requirement: false, has_app_data_update_remove_targeting_800d: false },
    { parent_requires_component: true, resulting_requires_component: false, committer_is_active_admin: false, would_drop_requirement: true, has_app_data_update_remove_targeting_800d: false },
    { parent_requires_component: true, resulting_requires_component: false, committer_is_active_admin: true, would_drop_requirement: true, has_app_data_update_remove_targeting_800d: false },
    { parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: true, would_drop_requirement: true, has_app_data_update_remove_targeting_800d: false },
    { parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, would_drop_requirement: false, has_app_data_update_remove_targeting_800d: true },
    { parent_requires_component: false, resulting_requires_component: false, committer_is_active_admin: false, would_drop_requirement: false, has_app_data_update_remove_targeting_800d: false },
    { parent_requires_component: true, resulting_requires_component: true, committer_is_active_admin: false, would_drop_requirement: false, has_app_data_update_remove_targeting_800d: false }
  )

  pure val MigrationChoices: List[MigrationInput] = List(
    { requires_component: false, group_otherwise_valid: true, operation_kind: "add_own_account_leaf", committer_is_active_admin: true, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true },
    { requires_component: false, group_otherwise_valid: true, operation_kind: "remove_own_account_leaf", committer_is_active_admin: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true },
    { requires_component: true, group_otherwise_valid: true, operation_kind: "add_own_account_leaf", committer_is_active_admin: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true },
    { requires_component: true, group_otherwise_valid: false, operation_kind: "add_own_account_leaf", committer_is_active_admin: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true },
    { requires_component: false, group_otherwise_valid: false, operation_kind: "add_own_account_leaf", committer_is_active_admin: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: true },
    { requires_component: false, group_otherwise_valid: true, operation_kind: "add_own_account_leaf", committer_is_active_admin: true, committer_is_current_member: true, credential_identity_matches_committer: false, target_other_leaf_same_account: true },
    { requires_component: true, group_otherwise_valid: true, operation_kind: "remove_own_account_leaf", committer_is_active_admin: false, committer_is_current_member: false, credential_identity_matches_committer: true, target_other_leaf_same_account: true },
    { requires_component: false, group_otherwise_valid: true, operation_kind: "remove_own_account_leaf", committer_is_active_admin: true, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: false },
    { requires_component: false, group_otherwise_valid: true, operation_kind: "add_own_account_leaf", committer_is_active_admin: true, committer_is_current_member: false, credential_identity_matches_committer: true, target_other_leaf_same_account: true },
    { requires_component: true, group_otherwise_valid: true, operation_kind: "add_own_account_leaf", committer_is_active_admin: false, committer_is_current_member: true, credential_identity_matches_committer: true, target_other_leaf_same_account: false }
  )

  action init = all {
    s' = {
      data_events: List(),
      same_account_events: List(),
      result_events: List(),
      sender_events: List(),
      activation_events: List(),
      removal_events: List(),
      migration_events: List()
    }
  }

  action attemptData(x: DataInput): bool = {
    val ev: DataEvent = {
      input: x,
      producer_compliant: producerCompliantRule(x),
      receiver_checks_location: receiverChecksLocationRule(x),
      commit_invalid_for_result_state_entry: commitInvalidResultStateEntryRule(x),
      welcome_rejected_for_groupinfo_entry: welcomeRejectedGroupInfoRule(x),
      commit_invalid_for_appdataupdate_target: commitInvalidAppDataUpdateRule(x)
    }
    all { s' = s.with("data_events", s.data_events.append(ev)) }
  }

  action attemptSameAccount(x: SameAccountInput): bool = {
    val ev: SameAccountEvent = {
      input: x,
      same_account_operation_wellformed: sameAccountOperationWellformedRule(x),
      same_account_commit_shape_valid: sameAccountShapeRule(x),
      authorized: sameAccountAuthorizedRule(x),
      add_capabilities_ok: addCapabilitiesOkRule(x),
      combine_with_other_operations_allowed: adminCombineAllowedRule(x),
      authorization_failure: authorizationFailureRule(x)
    }
    all { s' = s.with("same_account_events", s.same_account_events.append(ev)) }
  }

  action attemptResultState(x: ResultStateInput): bool = {
    val ev: ResultStateEvent = {
      input: x,
      support_invariant_holds: supportInvariantHoldsRule(x),
      leaf_limit_holds: leafLimitHoldsRule(x),
      commit_valid: resultCommitValidRule(x),
      creates_candidate_edge: resultCreatesCandidateEdgeRule(x)
    }
    all { s' = s.with("result_events", s.result_events.append(ev)) }
  }

  action attemptSender(x: SenderInput): bool = {
    val ev: SenderEvent = {
      input: x,
      receiver_rejection_permitted: receiverRejectionPermittedRule(x),
      same_account_add_commit_permitted: sameAccountAddCommitPermittedRule(x),
      requirement_drop_permitted: requirementDropPermittedRule(x),
      founding_own_account_add_permitted: foundingOwnAccountAddPermittedRule(x),
      remove_purpose_recommended: removePurposeRecommendedRule(x)
    }
    all { s' = s.with("sender_events", s.sender_events.append(ev)) }
  }

  action attemptActivation(x: ActivationInput): bool = {
    val ev: ActivationEvent = {
      input: x,
      activation_authorized: activationAuthorizedRule(x),
      activation_ready: activationReadyRule(x),
      activation_recommended: activationRecommendedRule(x)
    }
    all { s' = s.with("activation_events", s.activation_events.append(ev)) }
  }

  action attemptRemoval(x: RemovalInput): bool = {
    val ev: RemovalEvent = {
      input: x,
      commit_valid_for_requirement: commitValidForRequirementRule(x),
      requirement_removal_authorized: requirementRemovalAuthorizedRule(x),
      appdata_update_remove_invalid: appDataUpdateRemoveInvalidRule(x)
    }
    all { s' = s.with("removal_events", s.removal_events.append(ev)) }
  }

  action attemptMigration(x: MigrationInput): bool = {
    val ev: MigrationEvent = {
      input: x,
      group_remains_valid: groupRemainsValidRule(x),
      ordinary_admin_rules_apply: ordinaryAdminRulesApplyRule(x),
      component_authorizes_nothing: componentAuthorizesNothingRule(x),
      authorized: migrationAuthorizedRule(x)
    }
    all { s' = s.with("migration_events", s.migration_events.append(ev)) }
  }

  action randomData = {
    nondet i = 0.to(DataChoices.length() - 1).oneOf()
    all { attemptData(DataChoices.nth(i)) }
  }
  action randomSameAccount = {
    nondet i = 0.to(SameAccountChoices.length() - 1).oneOf()
    all { attemptSameAccount(SameAccountChoices.nth(i)) }
  }
  action randomResultState = {
    nondet i = 0.to(ResultStateChoices.length() - 1).oneOf()
    all { attemptResultState(ResultStateChoices.nth(i)) }
  }
  action randomSender = {
    nondet i = 0.to(SenderChoices.length() - 1).oneOf()
    all { attemptSender(SenderChoices.nth(i)) }
  }
  action randomActivation = {
    nondet i = 0.to(ActivationChoices.length() - 1).oneOf()
    all { attemptActivation(ActivationChoices.nth(i)) }
  }
  action randomRemoval = {
    nondet i = 0.to(RemovalChoices.length() - 1).oneOf()
    all { attemptRemoval(RemovalChoices.nth(i)) }
  }
  action randomMigration = {
    nondet i = 0.to(MigrationChoices.length() - 1).oneOf()
    all { attemptMigration(MigrationChoices.nth(i)) }
  }

  action step = any {
    randomData, randomSameAccount, randomResultState, randomSender,
    randomActivation, randomRemoval, randomMigration
  }
}
