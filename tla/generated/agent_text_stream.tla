--------------------------- MODULE agent_text_stream ---------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: ((Seq(Str), Seq(Str)) => Bool);
*)
uniqueRoleSubsetRule(required_131, advertised_131) ==
  \A i_129 \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var0 == DOMAIN required_131
  IN
  IF __quint_var0 = {}
  THEN {}
  ELSE (__quint_var0 \union {0}) \ {(Len(required_131))}:
    \E j_127 \in LET (*
      @type: (() => Set(Int));
    *)
    __quint_var1 == DOMAIN advertised_131
    IN
    IF __quint_var1 = {}
    THEN {}
    ELSE (__quint_var1 \union {0}) \ {(Len(advertised_131))}:
      advertised_131[(j_127 + 1)] = required_131[(i_129 + 1)]

(*
  @type: (({ adds_to_existing_required_list: Bool, existing_group_exists: Bool, includes_component_in_new_group: Bool, is_new_group: Bool, proposes_or_commits_update_replaces_state: Bool }) => Bool);
*)
newGroupIncludesComponentRule(x_137) == FALSE

(*
  @type: (({ adds_to_existing_required_list: Bool, existing_group_exists: Bool, includes_component_in_new_group: Bool, is_new_group: Bool, proposes_or_commits_update_replaces_state: Bool }) => Bool);
*)
addedToExistingRequiredListRule(x_143) == FALSE

(*
  @type: (({ adds_to_existing_required_list: Bool, existing_group_exists: Bool, includes_component_in_new_group: Bool, is_new_group: Bool, proposes_or_commits_update_replaces_state: Bool }) => Bool);
*)
replacementUpdateSentRule(x_149) == FALSE

(*
  @type: (({ advertises_component: Bool, advertises_receive_role: Bool, advertises_send_or_fanout_role: Bool, artifact_kind: Str, client_advertises_component_support: Bool, commit_observed: Bool, keeps_supporting_component: Bool, member_of_requiring_group: Bool, member_role_check_performed: Bool, validated_state_on_commit: Bool }) => Bool);
*)
droppedComponentOrReceiveAdvertisingRule(x_155) == FALSE

(*
  @type: (({ advertises_component: Bool, advertises_receive_role: Bool, advertises_send_or_fanout_role: Bool, artifact_kind: Str, client_advertises_component_support: Bool, commit_observed: Bool, keeps_supporting_component: Bool, member_of_requiring_group: Bool, member_role_check_performed: Bool, validated_state_on_commit: Bool }) => Bool);
*)
skippedValidationOnCommitRule(x_161) == FALSE

(*
  @type: (({ advertises_component: Bool, advertises_receive_role: Bool, advertises_send_or_fanout_role: Bool, artifact_kind: Str, client_advertises_component_support: Bool, commit_observed: Bool, keeps_supporting_component: Bool, member_of_requiring_group: Bool, member_role_check_performed: Bool, validated_state_on_commit: Bool }) => Bool);
*)
droppedRequiredSupportRule(x_167) == FALSE

(*
  @type: (({ advertises_component: Bool, advertises_receive_role: Bool, advertises_send_or_fanout_role: Bool, artifact_kind: Str, client_advertises_component_support: Bool, commit_observed: Bool, keeps_supporting_component: Bool, member_of_requiring_group: Bool, member_role_check_performed: Bool, validated_state_on_commit: Bool }) => Bool);
*)
advertisedRetiredSendOrFanoutRoleRule(x_173) == FALSE

(*
  @type: (({ is_active_admin: Bool, one_commit: Bool, removes_component_state: Bool, stops_requiring_component: Bool, user_requests_removal: Bool }) => Bool);
*)
adminSingleCommitRemovalShapeRule(x_193) ==
  ((x_193["is_active_admin"] /\ x_193["one_commit"])
      /\ x_193["stops_requiring_component"])
    /\ x_193["removes_component_state"]

(*
  @type: (({ is_active_admin: Bool, one_commit: Bool, removes_component_state: Bool, stops_requiring_component: Bool, user_requests_removal: Bool }) => Bool);
*)
postRemovalStopAdvertisingPermittedRule(x_210) == TRUE

(*
  @type: (({ is_active_admin: Bool, one_commit: Bool, removes_component_state: Bool, stops_requiring_component: Bool, user_requests_removal: Bool }) => Bool);
*)
postRemovalAddUnsupportedMemberPermittedRule(x_216) == TRUE

(*
  @type: (({ advertises_role_outside_allowed: Bool, allowed_member_roles: Seq(Str), current_member_advertised_roles: Seq(Str), joiner_advertised_roles: Seq(Str), keypackage_advertised_roles: Seq(Str), required_member_roles: Seq(Str) }) => Bool);
*)
advertisingAdditionalRolePermittedRule(x_258) == TRUE

(*
  @type: (({ advertises_role_outside_allowed: Bool, allowed_member_roles: Seq(Str), current_member_advertised_roles: Seq(Str), joiner_advertised_roles: Seq(Str), keypackage_advertised_roles: Seq(Str), required_member_roles: Seq(Str) }) => Bool);
*)
advertGrantsRolePermissionRule(x_264) == FALSE

(*
  @type: (({ advertises_role_outside_allowed: Bool, allowed_member_roles: Seq(Str), current_member_advertised_roles: Seq(Str), joiner_advertised_roles: Seq(Str), keypackage_advertised_roles: Seq(Str), required_member_roles: Seq(Str) }) => Bool);
*)
advertMakesRoleRequiredRule(x_270) == FALSE

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
atsProposalAuthorizedRule(x_284) ==
  x_284["operation"] = "proposal" /\ x_284["sender_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
atsUpdateCommitAuthorizedRule(x_298) ==
  x_298["operation"] = "commit_update" /\ x_298["committer_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
atsRemovalCommitAuthorizedRule(x_312) ==
  x_312["operation"] = "commit_removal" /\ x_312["committer_is_active_admin"]

(*
  @type: (({ commit_authorized: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_app_components: Bool }) => Bool);
*)
atsRemovalCommitValidRule(x_325) ==
  x_325["commit_authorized"]
    /\ ~(x_325["resulting_state_still_lists_component_required"])

(*
  @type: (() => Seq({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }));
*)
AtsAuthChoices ==
  <<
    [operation |-> "proposal",
      sender_is_active_admin |-> TRUE,
      committer_is_active_admin |-> FALSE], [operation |-> "proposal",
      sender_is_active_admin |-> FALSE,
      committer_is_active_admin |-> TRUE], [operation |-> "commit_update",
      sender_is_active_admin |-> FALSE,
      committer_is_active_admin |-> TRUE], [operation |-> "commit_update",
      sender_is_active_admin |-> TRUE,
      committer_is_active_admin |-> FALSE], [operation |-> "commit_removal",
      sender_is_active_admin |-> FALSE,
      committer_is_active_admin |-> TRUE], [operation |-> "commit_removal",
      sender_is_active_admin |-> TRUE,
      committer_is_active_admin |-> FALSE]
  >>

(*
  @type: (() => Seq({ adds_to_existing_required_list: Bool, existing_group_exists: Bool, includes_component_in_new_group: Bool, is_new_group: Bool, proposes_or_commits_update_replaces_state: Bool }));
*)
RetirementChoices ==
  <<
    [is_new_group |-> TRUE,
      existing_group_exists |-> FALSE,
      includes_component_in_new_group |-> TRUE,
      adds_to_existing_required_list |-> FALSE,
      proposes_or_commits_update_replaces_state |-> FALSE], [is_new_group |->
        FALSE,
      existing_group_exists |-> TRUE,
      includes_component_in_new_group |-> FALSE,
      adds_to_existing_required_list |-> TRUE,
      proposes_or_commits_update_replaces_state |-> FALSE], [is_new_group |->
        FALSE,
      existing_group_exists |-> TRUE,
      includes_component_in_new_group |-> FALSE,
      adds_to_existing_required_list |-> FALSE,
      proposes_or_commits_update_replaces_state |-> TRUE], [is_new_group |->
        FALSE,
      existing_group_exists |-> TRUE,
      includes_component_in_new_group |-> FALSE,
      adds_to_existing_required_list |-> TRUE,
      proposes_or_commits_update_replaces_state |-> TRUE], [is_new_group |->
        TRUE,
      existing_group_exists |-> FALSE,
      includes_component_in_new_group |-> FALSE,
      adds_to_existing_required_list |-> FALSE,
      proposes_or_commits_update_replaces_state |-> FALSE], [is_new_group |->
        FALSE,
      existing_group_exists |-> FALSE,
      includes_component_in_new_group |-> FALSE,
      adds_to_existing_required_list |-> FALSE,
      proposes_or_commits_update_replaces_state |-> FALSE]
  >>

(*
  @type: (() => Seq({ advertises_component: Bool, advertises_receive_role: Bool, advertises_send_or_fanout_role: Bool, artifact_kind: Str, client_advertises_component_support: Bool, commit_observed: Bool, keeps_supporting_component: Bool, member_of_requiring_group: Bool, member_role_check_performed: Bool, validated_state_on_commit: Bool }));
*)
SupportChoices ==
  <<
    [artifact_kind |-> "keypackage",
      advertises_component |-> TRUE,
      advertises_receive_role |-> TRUE,
      advertises_send_or_fanout_role |-> FALSE,
      client_advertises_component_support |-> TRUE,
      commit_observed |-> FALSE,
      validated_state_on_commit |-> FALSE,
      member_role_check_performed |-> FALSE,
      member_of_requiring_group |-> TRUE,
      keeps_supporting_component |-> TRUE], [artifact_kind |->
        "replacement_leafnode",
      advertises_component |-> TRUE,
      advertises_receive_role |-> TRUE,
      advertises_send_or_fanout_role |-> FALSE,
      client_advertises_component_support |-> TRUE,
      commit_observed |-> TRUE,
      validated_state_on_commit |-> TRUE,
      member_role_check_performed |-> TRUE,
      member_of_requiring_group |-> TRUE,
      keeps_supporting_component |-> TRUE], [artifact_kind |-> "keypackage",
      advertises_component |-> TRUE,
      advertises_receive_role |-> FALSE,
      advertises_send_or_fanout_role |-> FALSE,
      client_advertises_component_support |-> TRUE,
      commit_observed |-> FALSE,
      validated_state_on_commit |-> FALSE,
      member_role_check_performed |-> FALSE,
      member_of_requiring_group |-> FALSE,
      keeps_supporting_component |-> TRUE], [artifact_kind |-> "keypackage",
      advertises_component |-> TRUE,
      advertises_receive_role |-> TRUE,
      advertises_send_or_fanout_role |-> TRUE,
      client_advertises_component_support |-> TRUE,
      commit_observed |-> FALSE,
      validated_state_on_commit |-> FALSE,
      member_role_check_performed |-> FALSE,
      member_of_requiring_group |-> FALSE,
      keeps_supporting_component |-> TRUE], [artifact_kind |-> "none",
      advertises_component |-> FALSE,
      advertises_receive_role |-> FALSE,
      advertises_send_or_fanout_role |-> FALSE,
      client_advertises_component_support |-> TRUE,
      commit_observed |-> TRUE,
      validated_state_on_commit |-> FALSE,
      member_role_check_performed |-> TRUE,
      member_of_requiring_group |-> FALSE,
      keeps_supporting_component |-> TRUE], [artifact_kind |-> "none",
      advertises_component |-> FALSE,
      advertises_receive_role |-> FALSE,
      advertises_send_or_fanout_role |-> FALSE,
      client_advertises_component_support |-> TRUE,
      commit_observed |-> TRUE,
      validated_state_on_commit |-> TRUE,
      member_role_check_performed |-> FALSE,
      member_of_requiring_group |-> FALSE,
      keeps_supporting_component |-> TRUE], [artifact_kind |-> "none",
      advertises_component |-> FALSE,
      advertises_receive_role |-> FALSE,
      advertises_send_or_fanout_role |-> FALSE,
      client_advertises_component_support |-> TRUE,
      commit_observed |-> FALSE,
      validated_state_on_commit |-> FALSE,
      member_role_check_performed |-> FALSE,
      member_of_requiring_group |-> TRUE,
      keeps_supporting_component |-> FALSE], [artifact_kind |-> "none",
      advertises_component |-> FALSE,
      advertises_receive_role |-> FALSE,
      advertises_send_or_fanout_role |-> FALSE,
      client_advertises_component_support |-> FALSE,
      commit_observed |-> TRUE,
      validated_state_on_commit |-> FALSE,
      member_role_check_performed |-> FALSE,
      member_of_requiring_group |-> FALSE,
      keeps_supporting_component |-> TRUE], [artifact_kind |-> "none",
      advertises_component |-> FALSE,
      advertises_receive_role |-> FALSE,
      advertises_send_or_fanout_role |-> FALSE,
      client_advertises_component_support |-> FALSE,
      commit_observed |-> FALSE,
      validated_state_on_commit |-> FALSE,
      member_role_check_performed |-> FALSE,
      member_of_requiring_group |-> FALSE,
      keeps_supporting_component |-> TRUE]
  >>

(*
  @type: (() => Seq({ is_active_admin: Bool, one_commit: Bool, removes_component_state: Bool, stops_requiring_component: Bool, user_requests_removal: Bool }));
*)
RemovalChoices ==
  <<
    [is_active_admin |-> TRUE,
      stops_requiring_component |-> TRUE,
      removes_component_state |-> TRUE,
      one_commit |-> TRUE,
      user_requests_removal |-> TRUE], [is_active_admin |-> TRUE,
      stops_requiring_component |-> TRUE,
      removes_component_state |-> TRUE,
      one_commit |-> TRUE,
      user_requests_removal |-> FALSE], [is_active_admin |-> FALSE,
      stops_requiring_component |-> TRUE,
      removes_component_state |-> TRUE,
      one_commit |-> TRUE,
      user_requests_removal |-> TRUE], [is_active_admin |-> TRUE,
      stops_requiring_component |-> FALSE,
      removes_component_state |-> TRUE,
      one_commit |-> TRUE,
      user_requests_removal |-> TRUE], [is_active_admin |-> TRUE,
      stops_requiring_component |-> TRUE,
      removes_component_state |-> FALSE,
      one_commit |-> TRUE,
      user_requests_removal |-> TRUE], [is_active_admin |-> TRUE,
      stops_requiring_component |-> TRUE,
      removes_component_state |-> TRUE,
      one_commit |-> FALSE,
      user_requests_removal |-> TRUE]
  >>

(*
  @type: (() => Seq({ advertises_role_outside_allowed: Bool, allowed_member_roles: Seq(Str), current_member_advertised_roles: Seq(Str), joiner_advertised_roles: Seq(Str), keypackage_advertised_roles: Seq(Str), required_member_roles: Seq(Str) }));
*)
RoleChoices ==
  <<
    [required_member_roles |-> <<"receive">>,
      allowed_member_roles |-> <<"receive">>,
      current_member_advertised_roles |-> <<"receive">>,
      keypackage_advertised_roles |-> <<"receive">>,
      joiner_advertised_roles |-> <<"receive">>,
      advertises_role_outside_allowed |-> FALSE], [required_member_roles |->
        <<"receive", "send">>,
      allowed_member_roles |-> <<"receive", "send">>,
      current_member_advertised_roles |-> <<"receive", "send">>,
      keypackage_advertised_roles |-> <<"receive">>,
      joiner_advertised_roles |-> <<"receive", "send">>,
      advertises_role_outside_allowed |-> FALSE], [required_member_roles |->
        <<"receive">>,
      allowed_member_roles |-> <<"receive">>,
      current_member_advertised_roles |-> <<"receive">>,
      keypackage_advertised_roles |-> <<"receive">>,
      joiner_advertised_roles |-> <<>>,
      advertises_role_outside_allowed |-> FALSE], [required_member_roles |->
        <<"receive">>,
      allowed_member_roles |-> <<"receive">>,
      current_member_advertised_roles |-> <<"receive">>,
      keypackage_advertised_roles |-> <<"receive">>,
      joiner_advertised_roles |-> <<"receive">>,
      advertises_role_outside_allowed |-> TRUE], [required_member_roles |->
        <<"receive", "fanout">>,
      allowed_member_roles |-> <<"receive", "fanout">>,
      current_member_advertised_roles |-> <<"receive">>,
      keypackage_advertised_roles |-> <<"receive", "fanout">>,
      joiner_advertised_roles |-> <<"receive", "fanout">>,
      advertises_role_outside_allowed |-> FALSE], [required_member_roles |->
        <<"receive">>,
      allowed_member_roles |-> <<"receive">>,
      current_member_advertised_roles |-> <<"receive">>,
      keypackage_advertised_roles |-> <<>>,
      joiner_advertised_roles |-> <<>>,
      advertises_role_outside_allowed |-> FALSE]
  >>

(*
  @type: (() => Seq({ commit_authorized: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_app_components: Bool }));
*)
RemovalCommitChoices ==
  <<
    [commit_authorized |-> TRUE,
      same_commit_updates_app_components |-> TRUE,
      resulting_state_still_lists_component_required |-> FALSE], [commit_authorized |->
        TRUE,
      same_commit_updates_app_components |-> FALSE,
      resulting_state_still_lists_component_required |-> FALSE], [commit_authorized |->
        TRUE,
      same_commit_updates_app_components |-> TRUE,
      resulting_state_still_lists_component_required |-> TRUE], [commit_authorized |->
        FALSE,
      same_commit_updates_app_components |-> TRUE,
      resulting_state_still_lists_component_required |-> FALSE], [commit_authorized |->
        TRUE,
      same_commit_updates_app_components |-> FALSE,
      resulting_state_still_lists_component_required |-> TRUE]
  >>

VARIABLE
  (*
    @type: { auth_events: Seq({ input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool }), removal_commit_events: Seq({ input: { commit_authorized: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_app_components: Bool }, removal_commit_valid: Bool, same_commit_removal_permitted: Bool }), removal_events: Seq({ admin_single_commit_removal_shape: Bool, input: { is_active_admin: Bool, one_commit: Bool, removes_component_state: Bool, stops_requiring_component: Bool, user_requests_removal: Bool }, post_removal_add_unsupported_member_permitted: Bool, post_removal_stop_advertising_permitted: Bool, removal_commit_permitted: Bool }), retirement_events: Seq({ added_to_existing_required_list: Bool, input: { adds_to_existing_required_list: Bool, existing_group_exists: Bool, includes_component_in_new_group: Bool, is_new_group: Bool, proposes_or_commits_update_replaces_state: Bool }, new_group_includes_component: Bool, replacement_update_sent: Bool }), role_events: Seq({ advert_grants_role_permission: Bool, advert_makes_role_required: Bool, advertising_additional_role_permitted: Bool, all_current_members_advertise_required: Bool, input: { advertises_role_outside_allowed: Bool, allowed_member_roles: Seq(Str), current_member_advertised_roles: Seq(Str), joiner_advertised_roles: Seq(Str), keypackage_advertised_roles: Seq(Str), required_member_roles: Seq(Str) }, invite_permitted: Bool, join_permitted: Bool }), support_events: Seq({ advertised_retired_send_or_fanout_role: Bool, dropped_component_or_receive_advertising: Bool, dropped_required_support: Bool, input: { advertises_component: Bool, advertises_receive_role: Bool, advertises_send_or_fanout_role: Bool, artifact_kind: Str, client_advertises_component_support: Bool, commit_observed: Bool, keeps_supporting_component: Bool, member_of_requiring_group: Bool, member_role_check_performed: Bool, validated_state_on_commit: Bool }, skipped_validation_on_commit: Bool }) };
  *)
  s

(*
  @type: (({ is_active_admin: Bool, one_commit: Bool, removes_component_state: Bool, stops_requiring_component: Bool, user_requests_removal: Bool }) => Bool);
*)
removalCommitPermittedRule(x_204) ==
  adminSingleCommitRemovalShapeRule(x_204) /\ x_204["user_requests_removal"]

(*
  @type: (({ advertises_role_outside_allowed: Bool, allowed_member_roles: Seq(Str), current_member_advertised_roles: Seq(Str), joiner_advertised_roles: Seq(Str), keypackage_advertised_roles: Seq(Str), required_member_roles: Seq(Str) }) => Bool);
*)
allCurrentMembersAdvertiseRequiredRule(x_228) ==
  uniqueRoleSubsetRule(x_228["required_member_roles"], x_228[
    "current_member_advertised_roles"
  ])

(*
  @type: (({ advertises_role_outside_allowed: Bool, allowed_member_roles: Seq(Str), current_member_advertised_roles: Seq(Str), joiner_advertised_roles: Seq(Str), keypackage_advertised_roles: Seq(Str), required_member_roles: Seq(Str) }) => Bool);
*)
invitePermittedRule(x_240) ==
  uniqueRoleSubsetRule(x_240["required_member_roles"], x_240[
    "keypackage_advertised_roles"
  ])

(*
  @type: (({ advertises_role_outside_allowed: Bool, allowed_member_roles: Seq(Str), current_member_advertised_roles: Seq(Str), joiner_advertised_roles: Seq(Str), keypackage_advertised_roles: Seq(Str), required_member_roles: Seq(Str) }) => Bool);
*)
joinPermittedRule(x_252) ==
  uniqueRoleSubsetRule(x_252["required_member_roles"], x_252[
    "joiner_advertised_roles"
  ])

(*
  @type: (({ commit_authorized: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_app_components: Bool }) => Bool);
*)
atsSameCommitRemovalPermittedRule(x_336) ==
  atsRemovalCommitValidRule(x_336)
    /\ x_336["same_commit_updates_app_components"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
attemptAtsAuth(x_1058) ==
  LET (*
    @type: (() => { input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool });
  *)
  ev ==
    [input |-> x_1058,
      proposal_authorized |-> atsProposalAuthorizedRule(x_1058),
      update_commit_authorized |-> atsUpdateCommitAuthorizedRule(x_1058),
      removal_commit_authorized |-> atsRemovalCommitAuthorizedRule(x_1058)]
  IN
  s' := [ s EXCEPT !["auth_events"] = Append(s["auth_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
init ==
  s
      = [retirement_events |-> <<>>,
        support_events |-> <<>>,
        removal_events |-> <<>>,
        role_events |-> <<>>,
        auth_events |-> <<>>,
        removal_commit_events |-> <<>>]

(*
  @type: (({ adds_to_existing_required_list: Bool, existing_group_exists: Bool, includes_component_in_new_group: Bool, is_new_group: Bool, proposes_or_commits_update_replaces_state: Bool }) => Bool);
*)
attemptRetirement(x_919) ==
  LET (*
    @type: (() => { added_to_existing_required_list: Bool, input: { adds_to_existing_required_list: Bool, existing_group_exists: Bool, includes_component_in_new_group: Bool, is_new_group: Bool, proposes_or_commits_update_replaces_state: Bool }, new_group_includes_component: Bool, replacement_update_sent: Bool });
  *)
  ev ==
    [input |-> x_919,
      new_group_includes_component |-> newGroupIncludesComponentRule(x_919),
      added_to_existing_required_list |-> addedToExistingRequiredListRule(x_919),
      replacement_update_sent |-> replacementUpdateSentRule(x_919)]
  IN
  s'
      := [
        s EXCEPT
          !["retirement_events"] = Append(s["retirement_events"], (ev))
      ]

(*
  @type: (({ advertises_component: Bool, advertises_receive_role: Bool, advertises_send_or_fanout_role: Bool, artifact_kind: Str, client_advertises_component_support: Bool, commit_observed: Bool, keeps_supporting_component: Bool, member_of_requiring_group: Bool, member_role_check_performed: Bool, validated_state_on_commit: Bool }) => Bool);
*)
attemptSupport(x_953) ==
  LET (*
    @type: (() => { advertised_retired_send_or_fanout_role: Bool, dropped_component_or_receive_advertising: Bool, dropped_required_support: Bool, input: { advertises_component: Bool, advertises_receive_role: Bool, advertises_send_or_fanout_role: Bool, artifact_kind: Str, client_advertises_component_support: Bool, commit_observed: Bool, keeps_supporting_component: Bool, member_of_requiring_group: Bool, member_role_check_performed: Bool, validated_state_on_commit: Bool }, skipped_validation_on_commit: Bool });
  *)
  ev ==
    [input |-> x_953,
      dropped_component_or_receive_advertising |->
        droppedComponentOrReceiveAdvertisingRule(x_953),
      skipped_validation_on_commit |-> skippedValidationOnCommitRule(x_953),
      dropped_required_support |-> droppedRequiredSupportRule(x_953),
      advertised_retired_send_or_fanout_role |->
        advertisedRetiredSendOrFanoutRoleRule(x_953)]
  IN
  s' := [ s EXCEPT !["support_events"] = Append(s["support_events"], (ev)) ]

(*
  @type: (({ advertises_role_outside_allowed: Bool, allowed_member_roles: Seq(Str), current_member_advertised_roles: Seq(Str), joiner_advertised_roles: Seq(Str), keypackage_advertised_roles: Seq(Str), required_member_roles: Seq(Str) }) => Bool);
*)
attemptRole(x_1027) ==
  LET (*
    @type: (() => { advert_grants_role_permission: Bool, advert_makes_role_required: Bool, advertising_additional_role_permitted: Bool, all_current_members_advertise_required: Bool, input: { advertises_role_outside_allowed: Bool, allowed_member_roles: Seq(Str), current_member_advertised_roles: Seq(Str), joiner_advertised_roles: Seq(Str), keypackage_advertised_roles: Seq(Str), required_member_roles: Seq(Str) }, invite_permitted: Bool, join_permitted: Bool });
  *)
  ev ==
    [input |-> x_1027,
      all_current_members_advertise_required |->
        allCurrentMembersAdvertiseRequiredRule(x_1027),
      invite_permitted |-> invitePermittedRule(x_1027),
      join_permitted |-> joinPermittedRule(x_1027),
      advertising_additional_role_permitted |->
        advertisingAdditionalRolePermittedRule(x_1027),
      advert_grants_role_permission |-> advertGrantsRolePermissionRule(x_1027),
      advert_makes_role_required |-> advertMakesRoleRequiredRule(x_1027)]
  IN
  s' := [ s EXCEPT !["role_events"] = Append(s["role_events"], (ev)) ]

(*
  @type: (({ commit_authorized: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_app_components: Bool }) => Bool);
*)
attemptRemovalCommit(x_1086) ==
  LET (*
    @type: (() => { input: { commit_authorized: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_app_components: Bool }, removal_commit_valid: Bool, same_commit_removal_permitted: Bool });
  *)
  ev ==
    [input |-> x_1086,
      removal_commit_valid |-> atsRemovalCommitValidRule(x_1086),
      same_commit_removal_permitted |->
        atsSameCommitRemovalPermittedRule(x_1086)]
  IN
  s'
      := [
        s EXCEPT
          !["removal_commit_events"] = Append(s["removal_commit_events"], (ev))
      ]

(*
  @type: (({ is_active_admin: Bool, one_commit: Bool, removes_component_state: Bool, stops_requiring_component: Bool, user_requests_removal: Bool }) => Bool);
*)
attemptRemoval(x_987) ==
  LET (*
    @type: (() => { admin_single_commit_removal_shape: Bool, input: { is_active_admin: Bool, one_commit: Bool, removes_component_state: Bool, stops_requiring_component: Bool, user_requests_removal: Bool }, post_removal_add_unsupported_member_permitted: Bool, post_removal_stop_advertising_permitted: Bool, removal_commit_permitted: Bool });
  *)
  ev ==
    [input |-> x_987,
      admin_single_commit_removal_shape |->
        adminSingleCommitRemovalShapeRule(x_987),
      removal_commit_permitted |-> removalCommitPermittedRule(x_987),
      post_removal_stop_advertising_permitted |->
        postRemovalStopAdvertisingPermittedRule(x_987),
      post_removal_add_unsupported_member_permitted |->
        postRemovalAddUnsupportedMemberPermittedRule(x_987)]
  IN
  s' := [ s EXCEPT !["removal_events"] = Append(s["removal_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomRetirement ==
  \E i \in 0 .. Len((RetirementChoices)) - 1:
    attemptRetirement((RetirementChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSupport ==
  \E i \in 0 .. Len((SupportChoices)) - 1:
    attemptSupport((SupportChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomAtsAuth ==
  \E i \in 0 .. Len((AtsAuthChoices)) - 1:
    attemptAtsAuth((AtsAuthChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
randomRemoval ==
  \E i \in 0 .. Len((RemovalChoices)) - 1:
    attemptRemoval((RemovalChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRole ==
  \E i \in 0 .. Len((RoleChoices)) - 1: attemptRole((RoleChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRemovalCommit ==
  \E i \in 0 .. Len((RemovalCommitChoices)) - 1:
    attemptRemovalCommit((RemovalCommitChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomRetirement
    \/ randomSupport
    \/ randomRemoval
    \/ randomRole
    \/ randomAtsAuth
    \/ randomRemovalCommit

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
