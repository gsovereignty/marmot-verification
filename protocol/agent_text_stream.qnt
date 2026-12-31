// Agent text stream QUIC v1 component: retirement prohibitions, continued
// support/validation, user-requested removal, role requirements, authorization
// and same-Commit removal validity.
// Upstream: spec-source/app-components/agent-text-stream-quic-v1.md L10-191.
module agent_text_stream {
  import types.* from "./types"

  type AtsAuthInput = {
    operation: str,
    sender_is_active_admin: bool,
    committer_is_active_admin: bool
  }
  type AtsAuthEvent = {
    input: AtsAuthInput,
    proposal_authorized: bool,
    update_commit_authorized: bool,
    removal_commit_authorized: bool
  }

  type RetirementInput = {
    is_new_group: bool,
    existing_group_exists: bool,
    includes_component_in_new_group: bool,
    adds_to_existing_required_list: bool,
    proposes_or_commits_update_replaces_state: bool
  }
  type RetirementEvent = {
    input: RetirementInput,
    new_group_includes_component: bool,
    added_to_existing_required_list: bool,
    replacement_update_sent: bool
  }

  type SupportInput = {
    artifact_kind: str,
    advertises_component: bool,
    advertises_receive_role: bool,
    advertises_send_or_fanout_role: bool,
    client_advertises_component_support: bool,
    commit_observed: bool,
    validated_state_on_commit: bool,
    member_role_check_performed: bool,
    member_of_requiring_group: bool,
    keeps_supporting_component: bool
  }
  type SupportEvent = {
    input: SupportInput,
    dropped_component_or_receive_advertising: bool,
    skipped_validation_on_commit: bool,
    dropped_required_support: bool,
    advertised_retired_send_or_fanout_role: bool
  }

  type RemovalInput = {
    is_active_admin: bool,
    stops_requiring_component: bool,
    removes_component_state: bool,
    one_commit: bool,
    user_requests_removal: bool
  }
  type RemovalEvent = {
    input: RemovalInput,
    admin_single_commit_removal_shape: bool,
    removal_commit_permitted: bool,
    post_removal_stop_advertising_permitted: bool,
    post_removal_add_unsupported_member_permitted: bool
  }

  type RoleInput = {
    required_member_roles: List[str],
    allowed_member_roles: List[str],
    current_member_advertised_roles: List[str],
    keypackage_advertised_roles: List[str],
    joiner_advertised_roles: List[str],
    advertises_role_outside_allowed: bool
  }
  type RoleEvent = {
    input: RoleInput,
    all_current_members_advertise_required: bool,
    invite_permitted: bool,
    join_permitted: bool,
    advertising_additional_role_permitted: bool,
    advert_grants_role_permission: bool,
    advert_makes_role_required: bool
  }

  type RemovalCommitInput = {
    commit_authorized: bool,
    same_commit_updates_app_components: bool,
    resulting_state_still_lists_component_required: bool
  }
  type RemovalCommitEvent = {
    input: RemovalCommitInput,
    removal_commit_valid: bool,
    same_commit_removal_permitted: bool
  }

  type AtsState = {
    retirement_events: List[RetirementEvent],
    support_events: List[SupportEvent],
    removal_events: List[RemovalEvent],
    role_events: List[RoleEvent],
    auth_events: List[AtsAuthEvent],
    removal_commit_events: List[RemovalCommitEvent]
  }

  var s: AtsState

  // ---- model decision helpers (properties do not call these) ----

  pure def uniqueRoleSubsetRule(required: List[str], advertised: List[str]): bool =
    required.indices().forall(i =>
      advertised.indices().exists(j => advertised[j] == required[i]))

  pure def newGroupIncludesComponentRule(x: RetirementInput): bool = false
  pure def addedToExistingRequiredListRule(x: RetirementInput): bool = false
  pure def replacementUpdateSentRule(x: RetirementInput): bool = false

  pure def droppedComponentOrReceiveAdvertisingRule(x: SupportInput): bool = false
  pure def skippedValidationOnCommitRule(x: SupportInput): bool = false
  pure def droppedRequiredSupportRule(x: SupportInput): bool = false
  pure def advertisedRetiredSendOrFanoutRoleRule(x: SupportInput): bool = false

  pure def adminSingleCommitRemovalShapeRule(x: RemovalInput): bool =
    x.is_active_admin and x.one_commit and x.stops_requiring_component and
      x.removes_component_state
  pure def removalCommitPermittedRule(x: RemovalInput): bool =
    adminSingleCommitRemovalShapeRule(x) and x.user_requests_removal
  pure def postRemovalStopAdvertisingPermittedRule(x: RemovalInput): bool = true
  pure def postRemovalAddUnsupportedMemberPermittedRule(x: RemovalInput): bool = true

  pure def allCurrentMembersAdvertiseRequiredRule(x: RoleInput): bool =
    uniqueRoleSubsetRule(x.required_member_roles, x.current_member_advertised_roles)
  pure def invitePermittedRule(x: RoleInput): bool =
    uniqueRoleSubsetRule(x.required_member_roles, x.keypackage_advertised_roles)
  pure def joinPermittedRule(x: RoleInput): bool =
    uniqueRoleSubsetRule(x.required_member_roles, x.joiner_advertised_roles)
  pure def advertisingAdditionalRolePermittedRule(x: RoleInput): bool = true
  pure def advertGrantsRolePermissionRule(x: RoleInput): bool = false
  pure def advertMakesRoleRequiredRule(x: RoleInput): bool = false

  pure def atsProposalAuthorizedRule(x: AtsAuthInput): bool =
    x.operation == "proposal" and x.sender_is_active_admin
  pure def atsUpdateCommitAuthorizedRule(x: AtsAuthInput): bool =
    x.operation == "commit_update" and x.committer_is_active_admin
  pure def atsRemovalCommitAuthorizedRule(x: AtsAuthInput): bool =
    x.operation == "commit_removal" and x.committer_is_active_admin

  pure def atsRemovalCommitValidRule(x: RemovalCommitInput): bool =
    x.commit_authorized and not(x.resulting_state_still_lists_component_required)
  pure def atsSameCommitRemovalPermittedRule(x: RemovalCommitInput): bool =
    atsRemovalCommitValidRule(x) and x.same_commit_updates_app_components

  // ---- finite choice templates ----

  pure val AtsAuthChoices: List[AtsAuthInput] = List(
    { operation: "proposal", sender_is_active_admin: true, committer_is_active_admin: false },
    { operation: "proposal", sender_is_active_admin: false, committer_is_active_admin: true },
    { operation: "commit_update", sender_is_active_admin: false, committer_is_active_admin: true },
    { operation: "commit_update", sender_is_active_admin: true, committer_is_active_admin: false },
    { operation: "commit_removal", sender_is_active_admin: false, committer_is_active_admin: true },
    { operation: "commit_removal", sender_is_active_admin: true, committer_is_active_admin: false }
  )

  pure val RetirementChoices: List[RetirementInput] = List(
    { is_new_group: true, existing_group_exists: false, includes_component_in_new_group: true, adds_to_existing_required_list: false, proposes_or_commits_update_replaces_state: false },
    { is_new_group: false, existing_group_exists: true, includes_component_in_new_group: false, adds_to_existing_required_list: true, proposes_or_commits_update_replaces_state: false },
    { is_new_group: false, existing_group_exists: true, includes_component_in_new_group: false, adds_to_existing_required_list: false, proposes_or_commits_update_replaces_state: true },
    { is_new_group: false, existing_group_exists: true, includes_component_in_new_group: false, adds_to_existing_required_list: true, proposes_or_commits_update_replaces_state: true },
    { is_new_group: true, existing_group_exists: false, includes_component_in_new_group: false, adds_to_existing_required_list: false, proposes_or_commits_update_replaces_state: false },
    { is_new_group: false, existing_group_exists: false, includes_component_in_new_group: false, adds_to_existing_required_list: false, proposes_or_commits_update_replaces_state: false }
  )

  pure val SupportChoices: List[SupportInput] = List(
    { artifact_kind: "keypackage", advertises_component: true, advertises_receive_role: true, advertises_send_or_fanout_role: false, client_advertises_component_support: true, commit_observed: false, validated_state_on_commit: false, member_role_check_performed: false, member_of_requiring_group: true, keeps_supporting_component: true },
    { artifact_kind: "replacement_leafnode", advertises_component: true, advertises_receive_role: true, advertises_send_or_fanout_role: false, client_advertises_component_support: true, commit_observed: true, validated_state_on_commit: true, member_role_check_performed: true, member_of_requiring_group: true, keeps_supporting_component: true },
    { artifact_kind: "keypackage", advertises_component: true, advertises_receive_role: false, advertises_send_or_fanout_role: false, client_advertises_component_support: true, commit_observed: false, validated_state_on_commit: false, member_role_check_performed: false, member_of_requiring_group: false, keeps_supporting_component: true },
    { artifact_kind: "keypackage", advertises_component: true, advertises_receive_role: true, advertises_send_or_fanout_role: true, client_advertises_component_support: true, commit_observed: false, validated_state_on_commit: false, member_role_check_performed: false, member_of_requiring_group: false, keeps_supporting_component: true },
    { artifact_kind: "none", advertises_component: false, advertises_receive_role: false, advertises_send_or_fanout_role: false, client_advertises_component_support: true, commit_observed: true, validated_state_on_commit: false, member_role_check_performed: true, member_of_requiring_group: false, keeps_supporting_component: true },
    { artifact_kind: "none", advertises_component: false, advertises_receive_role: false, advertises_send_or_fanout_role: false, client_advertises_component_support: true, commit_observed: true, validated_state_on_commit: true, member_role_check_performed: false, member_of_requiring_group: false, keeps_supporting_component: true },
    { artifact_kind: "none", advertises_component: false, advertises_receive_role: false, advertises_send_or_fanout_role: false, client_advertises_component_support: true, commit_observed: false, validated_state_on_commit: false, member_role_check_performed: false, member_of_requiring_group: true, keeps_supporting_component: false },
    { artifact_kind: "none", advertises_component: false, advertises_receive_role: false, advertises_send_or_fanout_role: false, client_advertises_component_support: false, commit_observed: true, validated_state_on_commit: false, member_role_check_performed: false, member_of_requiring_group: false, keeps_supporting_component: true },
    { artifact_kind: "none", advertises_component: false, advertises_receive_role: false, advertises_send_or_fanout_role: false, client_advertises_component_support: false, commit_observed: false, validated_state_on_commit: false, member_role_check_performed: false, member_of_requiring_group: false, keeps_supporting_component: true }
  )

  pure val RemovalChoices: List[RemovalInput] = List(
    { is_active_admin: true, stops_requiring_component: true, removes_component_state: true, one_commit: true, user_requests_removal: true },
    { is_active_admin: true, stops_requiring_component: true, removes_component_state: true, one_commit: true, user_requests_removal: false },
    { is_active_admin: false, stops_requiring_component: true, removes_component_state: true, one_commit: true, user_requests_removal: true },
    { is_active_admin: true, stops_requiring_component: false, removes_component_state: true, one_commit: true, user_requests_removal: true },
    { is_active_admin: true, stops_requiring_component: true, removes_component_state: false, one_commit: true, user_requests_removal: true },
    { is_active_admin: true, stops_requiring_component: true, removes_component_state: true, one_commit: false, user_requests_removal: true }
  )

  pure val RoleChoices: List[RoleInput] = List(
    { required_member_roles: List("receive"), allowed_member_roles: List("receive"), current_member_advertised_roles: List("receive"), keypackage_advertised_roles: List("receive"), joiner_advertised_roles: List("receive"), advertises_role_outside_allowed: false },
    { required_member_roles: List("receive", "send"), allowed_member_roles: List("receive", "send"), current_member_advertised_roles: List("receive", "send"), keypackage_advertised_roles: List("receive"), joiner_advertised_roles: List("receive", "send"), advertises_role_outside_allowed: false },
    { required_member_roles: List("receive"), allowed_member_roles: List("receive"), current_member_advertised_roles: List("receive"), keypackage_advertised_roles: List("receive"), joiner_advertised_roles: List(), advertises_role_outside_allowed: false },
    { required_member_roles: List("receive"), allowed_member_roles: List("receive"), current_member_advertised_roles: List("receive"), keypackage_advertised_roles: List("receive"), joiner_advertised_roles: List("receive"), advertises_role_outside_allowed: true },
    { required_member_roles: List("receive", "fanout"), allowed_member_roles: List("receive", "fanout"), current_member_advertised_roles: List("receive"), keypackage_advertised_roles: List("receive", "fanout"), joiner_advertised_roles: List("receive", "fanout"), advertises_role_outside_allowed: false },
    { required_member_roles: List("receive"), allowed_member_roles: List("receive"), current_member_advertised_roles: List("receive"), keypackage_advertised_roles: List(), joiner_advertised_roles: List(), advertises_role_outside_allowed: false }
  )

  pure val RemovalCommitChoices: List[RemovalCommitInput] = List(
    { commit_authorized: true, same_commit_updates_app_components: true, resulting_state_still_lists_component_required: false },
    { commit_authorized: true, same_commit_updates_app_components: false, resulting_state_still_lists_component_required: false },
    { commit_authorized: true, same_commit_updates_app_components: true, resulting_state_still_lists_component_required: true },
    { commit_authorized: false, same_commit_updates_app_components: true, resulting_state_still_lists_component_required: false },
    { commit_authorized: true, same_commit_updates_app_components: false, resulting_state_still_lists_component_required: true }
  )

  action init = all {
    s' = {
      retirement_events: List(), support_events: List(),
      removal_events: List(), role_events: List(),
      auth_events: List(), removal_commit_events: List()
    }
  }

  action attemptRetirement(x: RetirementInput): bool = {
    val ev: RetirementEvent = {
      input: x,
      new_group_includes_component: newGroupIncludesComponentRule(x),
      added_to_existing_required_list: addedToExistingRequiredListRule(x),
      replacement_update_sent: replacementUpdateSentRule(x)
    }
    all { s' = s.with("retirement_events", s.retirement_events.append(ev)) }
  }

  action attemptSupport(x: SupportInput): bool = {
    val ev: SupportEvent = {
      input: x,
      dropped_component_or_receive_advertising: droppedComponentOrReceiveAdvertisingRule(x),
      skipped_validation_on_commit: skippedValidationOnCommitRule(x),
      dropped_required_support: droppedRequiredSupportRule(x),
      advertised_retired_send_or_fanout_role: advertisedRetiredSendOrFanoutRoleRule(x)
    }
    all { s' = s.with("support_events", s.support_events.append(ev)) }
  }

  action attemptRemoval(x: RemovalInput): bool = {
    val ev: RemovalEvent = {
      input: x,
      admin_single_commit_removal_shape: adminSingleCommitRemovalShapeRule(x),
      removal_commit_permitted: removalCommitPermittedRule(x),
      post_removal_stop_advertising_permitted: postRemovalStopAdvertisingPermittedRule(x),
      post_removal_add_unsupported_member_permitted: postRemovalAddUnsupportedMemberPermittedRule(x)
    }
    all { s' = s.with("removal_events", s.removal_events.append(ev)) }
  }

  action attemptRole(x: RoleInput): bool = {
    val ev: RoleEvent = {
      input: x,
      all_current_members_advertise_required: allCurrentMembersAdvertiseRequiredRule(x),
      invite_permitted: invitePermittedRule(x),
      join_permitted: joinPermittedRule(x),
      advertising_additional_role_permitted: advertisingAdditionalRolePermittedRule(x),
      advert_grants_role_permission: advertGrantsRolePermissionRule(x),
      advert_makes_role_required: advertMakesRoleRequiredRule(x)
    }
    all { s' = s.with("role_events", s.role_events.append(ev)) }
  }

  action attemptAtsAuth(x: AtsAuthInput): bool = {
    val ev: AtsAuthEvent = {
      input: x,
      proposal_authorized: atsProposalAuthorizedRule(x),
      update_commit_authorized: atsUpdateCommitAuthorizedRule(x),
      removal_commit_authorized: atsRemovalCommitAuthorizedRule(x)
    }
    all { s' = s.with("auth_events", s.auth_events.append(ev)) }
  }

  action attemptRemovalCommit(x: RemovalCommitInput): bool = {
    val ev: RemovalCommitEvent = {
      input: x,
      removal_commit_valid: atsRemovalCommitValidRule(x),
      same_commit_removal_permitted: atsSameCommitRemovalPermittedRule(x)
    }
    all { s' = s.with("removal_commit_events", s.removal_commit_events.append(ev)) }
  }

  action randomRetirement = {
    nondet i = 0.to(RetirementChoices.length() - 1).oneOf()
    all { attemptRetirement(RetirementChoices.nth(i)) }
  }
  action randomSupport = {
    nondet i = 0.to(SupportChoices.length() - 1).oneOf()
    all { attemptSupport(SupportChoices.nth(i)) }
  }
  action randomRemoval = {
    nondet i = 0.to(RemovalChoices.length() - 1).oneOf()
    all { attemptRemoval(RemovalChoices.nth(i)) }
  }
  action randomRole = {
    nondet i = 0.to(RoleChoices.length() - 1).oneOf()
    all { attemptRole(RoleChoices.nth(i)) }
  }
  action randomAtsAuth = {
    nondet i = 0.to(AtsAuthChoices.length() - 1).oneOf()
    all { attemptAtsAuth(AtsAuthChoices.nth(i)) }
  }
  action randomRemovalCommit = {
    nondet i = 0.to(RemovalCommitChoices.length() - 1).oneOf()
    all { attemptRemovalCommit(RemovalCommitChoices.nth(i)) }
  }

  action step = any {
    randomRetirement, randomSupport, randomRemoval, randomRole,
    randomAtsAuth, randomRemovalCommit
  }
}
