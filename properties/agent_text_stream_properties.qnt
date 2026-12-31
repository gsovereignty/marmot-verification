// Agent-text-stream-quic-v1 properties over the recorded event-template slice.
// Each predicate is an independent restatement of the cited
// app-components/agent-text-stream-quic-v1.md clauses; it does not call the
// model's decision helpers.
module agent_text_stream_properties {
  import types.* from "../protocol/types"
  import agent_text_stream.* from "../protocol/agent_text_stream"

  // P-ATS-RETIREMENT-01. agent-text-stream-quic-v1.md L10/1: new groups MUST
  // NOT include this component; L23/1: a client MUST NOT include it in a new
  // group; L23-L24/2: MUST NOT add it to an existing group's required
  // app_components; L23-L24/2.2: MUST NOT propose or commit an update that
  // replaces its state.
  val P_ATS_RETIREMENT_01 = s.retirement_events.indices().forall(i => {
    val e = s.retirement_events[i]
    val x = e.input
    and {
      not(e.new_group_includes_component),
      not(e.added_to_existing_required_list),
      not(e.replacement_update_sent),
      x.is_new_group implies not(e.new_group_includes_component),
      x.includes_component_in_new_group implies not(e.new_group_includes_component),
      x.existing_group_exists implies not(e.added_to_existing_required_list),
      x.adds_to_existing_required_list implies not(e.added_to_existing_required_list),
      x.proposes_or_commits_update_replaces_state implies not(e.replacement_update_sent)
    }
  })

  val NV_P_ATS_RETIREMENT_01 = s.retirement_events.indices().exists(i => {
    val e = s.retirement_events[i]
    val x = e.input
    or {
      (x.is_new_group and x.includes_component_in_new_group and
        not(e.new_group_includes_component)),
      (x.existing_group_exists and x.adds_to_existing_required_list and
        not(e.added_to_existing_required_list)),
      (x.proposes_or_commits_update_replaces_state and
        not(e.replacement_update_sent))
    }
  })

  // P-ATS-SUPPORT-01. agent-text-stream-quic-v1.md L49-L50/1: a client SHOULD
  // keep advertising support for the component and the receive role in its
  // KeyPackages and leaves; L51-L52/2: a client that advertises support MUST
  // validate its state on every Commit, including the member role check;
  // L55-L56/3: as for any required component, a client MUST keep supporting it
  // while a member of a group that requires it; L58-L59/4: a client SHOULD stop
  // advertising the retired send and fanout roles in new KeyPackages and in its
  // next replacement LeafNode.
  val P_ATS_SUPPORT_01 = s.support_events.indices().forall(i => {
    val e = s.support_events[i]
    val x = e.input
    val emits_support_artifact =
      x.artifact_kind == "keypackage" or x.artifact_kind == "replacement_leafnode"
    and {
      not(e.dropped_component_or_receive_advertising),
      not(e.skipped_validation_on_commit),
      not(e.dropped_required_support),
      not(e.advertised_retired_send_or_fanout_role),
      (emits_support_artifact and
        (not(x.advertises_component) or not(x.advertises_receive_role))) implies
        not(e.dropped_component_or_receive_advertising),
      (x.client_advertises_component_support and x.commit_observed and
        (not(x.validated_state_on_commit) or not(x.member_role_check_performed))) implies
        not(e.skipped_validation_on_commit),
      (x.member_of_requiring_group and not(x.keeps_supporting_component)) implies
        not(e.dropped_required_support),
      (emits_support_artifact and x.advertises_send_or_fanout_role) implies
        not(e.advertised_retired_send_or_fanout_role)
    }
  })

  val NV_P_ATS_SUPPORT_01 = s.support_events.indices().exists(i => {
    val e = s.support_events[i]
    val x = e.input
    val emits_support_artifact =
      x.artifact_kind == "keypackage" or x.artifact_kind == "replacement_leafnode"
    or {
      (emits_support_artifact and not(x.advertises_receive_role) and
        not(e.dropped_component_or_receive_advertising)),
      (x.client_advertises_component_support and x.commit_observed and
        not(x.member_role_check_performed) and not(e.skipped_validation_on_commit)),
      (x.member_of_requiring_group and not(x.keeps_supporting_component) and
        not(e.dropped_required_support)),
      (emits_support_artifact and x.advertises_send_or_fanout_role and
        not(e.advertised_retired_send_or_fanout_role))
    }
  })

  // P-ATS-REMOVAL-01. agent-text-stream-quic-v1.md L66-L67/1: an active admin
  // MAY stop requiring this component and remove its state in one Commit;
  // L67/2: a client MUST NOT commit this removal unless its user asks it to;
  // L69-L71/3: after removal members MAY stop advertising support in that group
  // and the group can add members that do not support it.
  val P_ATS_REMOVAL_01 = s.removal_events.indices().forall(i => {
    val e = s.removal_events[i]
    val x = e.input
    val shapeRule = x.is_active_admin and x.one_commit and
      x.stops_requiring_component and x.removes_component_state
    val permittedRule = x.is_active_admin and x.one_commit and
      x.stops_requiring_component and x.removes_component_state and
      x.user_requests_removal
    and {
      e.admin_single_commit_removal_shape == shapeRule,
      e.removal_commit_permitted == permittedRule,
      (x.is_active_admin and x.one_commit and x.stops_requiring_component and
        x.removes_component_state and x.user_requests_removal) implies
        e.removal_commit_permitted,
      not(x.user_requests_removal) implies not(e.removal_commit_permitted),
      e.post_removal_stop_advertising_permitted,
      e.post_removal_add_unsupported_member_permitted
    }
  })

  val NV_P_ATS_REMOVAL_01 = s.removal_events.indices().exists(i => {
    val e = s.removal_events[i]
    val x = e.input
    x.user_requests_removal and e.admin_single_commit_removal_shape and
      e.removal_commit_permitted and
      e.post_removal_stop_advertising_permitted and
      e.post_removal_add_unsupported_member_permitted
  })

  // P-ATS-ROLES-01. agent-text-stream-quic-v1.md L124/1:
  // required_member_roles is the set of role capabilities every current member
  // MUST advertise; L127-L128/2: a client MUST NOT invite a member whose
  // KeyPackage does not advertise every role capability named by
  // required_member_roles; L129/3: a joiner without every required role
  // capability MUST NOT join; L132-L134/4: a member MAY advertise support for
  // additional role capabilities not in allowed_member_roles, and that
  // advertisement neither grants permission to exercise a role nor makes it
  // required by the group.
  val P_ATS_ROLES_01 = s.role_events.indices().forall(i => {
    val e = s.role_events[i]
    val x = e.input
    val req = x.required_member_roles
    val memberOk = req.indices().forall(k =>
      x.current_member_advertised_roles.indices().exists(m =>
        x.current_member_advertised_roles[m] == req[k]))
    val kpOk = req.indices().forall(k =>
      x.keypackage_advertised_roles.indices().exists(m =>
        x.keypackage_advertised_roles[m] == req[k]))
    val joinerOk = req.indices().forall(k =>
      x.joiner_advertised_roles.indices().exists(m =>
        x.joiner_advertised_roles[m] == req[k]))
    and {
      e.all_current_members_advertise_required == memberOk,
      e.invite_permitted == kpOk,
      e.join_permitted == joinerOk,
      memberOk implies e.all_current_members_advertise_required,
      not(memberOk) implies not(e.all_current_members_advertise_required),
      kpOk implies e.invite_permitted,
      not(kpOk) implies not(e.invite_permitted),
      joinerOk implies e.join_permitted,
      not(joinerOk) implies not(e.join_permitted),
      e.advertising_additional_role_permitted,
      not(e.advert_grants_role_permission),
      not(e.advert_makes_role_required),
      x.advertises_role_outside_allowed implies
        (e.advertising_additional_role_permitted and
          not(e.advert_grants_role_permission) and
          not(e.advert_makes_role_required))
    }
  })

  val NV_P_ATS_ROLES_01 = s.role_events.indices().exists(i => {
    val e = s.role_events[i]
    val x = e.input
    or {
      not(e.invite_permitted),
      not(e.join_permitted),
      (x.advertises_role_outside_allowed and
        e.advertising_additional_role_permitted and
        not(e.advert_grants_role_permission) and
        not(e.advert_makes_role_required)),
      not(e.all_current_members_advertise_required)
    }
  })

  // P-ATS-AUTH-01. agent-text-stream-quic-v1.md L179/1: only an active admin
  // MAY send a standalone agent text stream QUIC update proposal; L181/2: only
  // an active admin MAY commit an update; L188/1: only an active admin MAY
  // commit removal of this component.
  val P_ATS_AUTH_01 = s.auth_events.indices().forall(i => {
    val e = s.auth_events[i]
    val x = e.input
    and {
      e.proposal_authorized == (x.operation == "proposal" and x.sender_is_active_admin),
      e.update_commit_authorized ==
        (x.operation == "commit_update" and x.committer_is_active_admin),
      e.removal_commit_authorized ==
        (x.operation == "commit_removal" and x.committer_is_active_admin),
      (x.operation == "proposal" and not(x.sender_is_active_admin)) implies
        not(e.proposal_authorized),
      (x.operation == "commit_update" and not(x.committer_is_active_admin)) implies
        not(e.update_commit_authorized),
      (x.operation == "commit_removal" and not(x.committer_is_active_admin)) implies
        not(e.removal_commit_authorized)
    }
  })

  val NV_P_ATS_AUTH_01 = s.auth_events.indices().exists(i => {
    val e = s.auth_events[i]
    e.proposal_authorized or e.update_commit_authorized or e.removal_commit_authorized
  })

  // P-ATS-REMOVAL-COMMIT-01. agent-text-stream-quic-v1.md L190-L191/2: this
  // component MAY be removed in the same authorized Commit that removes it from
  // resulting GroupContext app_components; it is invalid if the resulting state
  // still lists it as required.
  val P_ATS_REMOVAL_COMMIT_01 = s.removal_commit_events.indices().forall(i => {
    val e = s.removal_commit_events[i]
    val x = e.input
    val validRule = x.commit_authorized and
      not(x.resulting_state_still_lists_component_required)
    val sameCommitRule = validRule and x.same_commit_updates_app_components
    and {
      e.removal_commit_valid == validRule,
      e.same_commit_removal_permitted == sameCommitRule,
      x.resulting_state_still_lists_component_required implies
        not(e.removal_commit_valid),
      (x.commit_authorized and
        not(x.resulting_state_still_lists_component_required)) implies
        e.removal_commit_valid,
      (x.commit_authorized and x.same_commit_updates_app_components and
        not(x.resulting_state_still_lists_component_required)) implies
        e.same_commit_removal_permitted
    }
  })

  val NV_P_ATS_REMOVAL_COMMIT_01 = s.removal_commit_events.indices().exists(i => {
    val e = s.removal_commit_events[i]
    val x = e.input
    x.commit_authorized and x.same_commit_updates_app_components and
      not(x.resulting_state_still_lists_component_required) and
      e.removal_commit_valid and e.same_commit_removal_permitted
  })

  // ---- witness runs ----

  run PropertyWitness_P_ATS_RETIREMENT_01 = init
    .then(attemptRetirement(RetirementChoices.nth(0)))
    .then(attemptRetirement(RetirementChoices.nth(1)))
    .then(attemptRetirement(RetirementChoices.nth(2)))
    .then(attemptRetirement(RetirementChoices.nth(3)))
    .then(attemptRetirement(RetirementChoices.nth(4)))
    .then(attemptRetirement(RetirementChoices.nth(5)))
    .expect(P_ATS_RETIREMENT_01 and NV_P_ATS_RETIREMENT_01 and
      not(s.retirement_events[0].new_group_includes_component) and
      not(s.retirement_events[1].added_to_existing_required_list) and
      not(s.retirement_events[2].replacement_update_sent) and
      not(s.retirement_events[3].added_to_existing_required_list) and
      not(s.retirement_events[3].replacement_update_sent) and
      not(s.retirement_events[4].new_group_includes_component) and
      not(s.retirement_events[5].replacement_update_sent) and
      s.retirement_events[0].input.is_new_group)

  run PropertyWitness_P_ATS_SUPPORT_01 = init
    .then(attemptSupport(SupportChoices.nth(0)))
    .then(attemptSupport(SupportChoices.nth(1)))
    .then(attemptSupport(SupportChoices.nth(2)))
    .then(attemptSupport(SupportChoices.nth(3)))
    .then(attemptSupport(SupportChoices.nth(4)))
    .then(attemptSupport(SupportChoices.nth(5)))
    .then(attemptSupport(SupportChoices.nth(6)))
    .then(attemptSupport(SupportChoices.nth(7)))
    .then(attemptSupport(SupportChoices.nth(8)))
    .expect(P_ATS_SUPPORT_01 and NV_P_ATS_SUPPORT_01 and
      not(s.support_events[0].dropped_component_or_receive_advertising) and
      not(s.support_events[2].dropped_component_or_receive_advertising) and
      not(s.support_events[3].advertised_retired_send_or_fanout_role) and
      not(s.support_events[4].skipped_validation_on_commit) and
      not(s.support_events[5].skipped_validation_on_commit) and
      not(s.support_events[6].dropped_required_support) and
      not(s.support_events[7].skipped_validation_on_commit) and
      s.support_events[0].input.advertises_component)

  run PropertyWitness_P_ATS_REMOVAL_01 = init
    .then(attemptRemoval(RemovalChoices.nth(0)))
    .then(attemptRemoval(RemovalChoices.nth(1)))
    .then(attemptRemoval(RemovalChoices.nth(2)))
    .then(attemptRemoval(RemovalChoices.nth(3)))
    .then(attemptRemoval(RemovalChoices.nth(4)))
    .then(attemptRemoval(RemovalChoices.nth(5)))
    .expect(P_ATS_REMOVAL_01 and NV_P_ATS_REMOVAL_01 and
      s.removal_events[0].admin_single_commit_removal_shape and
      s.removal_events[0].removal_commit_permitted and
      s.removal_events[1].admin_single_commit_removal_shape and
      not(s.removal_events[1].removal_commit_permitted) and
      not(s.removal_events[2].admin_single_commit_removal_shape) and
      not(s.removal_events[3].admin_single_commit_removal_shape) and
      not(s.removal_events[4].admin_single_commit_removal_shape) and
      not(s.removal_events[5].admin_single_commit_removal_shape) and
      s.removal_events[0].post_removal_add_unsupported_member_permitted and
      s.removal_events[0].post_removal_stop_advertising_permitted)

  run PropertyWitness_P_ATS_ROLES_01 = init
    .then(attemptRole(RoleChoices.nth(0)))
    .then(attemptRole(RoleChoices.nth(1)))
    .then(attemptRole(RoleChoices.nth(2)))
    .then(attemptRole(RoleChoices.nth(3)))
    .then(attemptRole(RoleChoices.nth(4)))
    .then(attemptRole(RoleChoices.nth(5)))
    .expect(P_ATS_ROLES_01 and NV_P_ATS_ROLES_01 and
      s.role_events[0].all_current_members_advertise_required and
      s.role_events[0].invite_permitted and
      s.role_events[0].join_permitted and
      not(s.role_events[1].invite_permitted) and
      s.role_events[1].join_permitted and
      s.role_events[2].invite_permitted and
      not(s.role_events[2].join_permitted) and
      s.role_events[3].advertising_additional_role_permitted and
      not(s.role_events[3].advert_grants_role_permission) and
      not(s.role_events[3].advert_makes_role_required) and
      not(s.role_events[4].all_current_members_advertise_required) and
      not(s.role_events[5].invite_permitted) and
      not(s.role_events[5].join_permitted) and
      s.role_events[0].advertising_additional_role_permitted)

  run PropertyWitness_P_ATS_AUTH_01 = init
    .then(attemptAtsAuth(AtsAuthChoices.nth(0)))
    .then(attemptAtsAuth(AtsAuthChoices.nth(1)))
    .then(attemptAtsAuth(AtsAuthChoices.nth(2)))
    .then(attemptAtsAuth(AtsAuthChoices.nth(3)))
    .then(attemptAtsAuth(AtsAuthChoices.nth(4)))
    .then(attemptAtsAuth(AtsAuthChoices.nth(5)))
    .expect(P_ATS_AUTH_01 and NV_P_ATS_AUTH_01 and
      s.auth_events[0].proposal_authorized and
      not(s.auth_events[1].proposal_authorized) and
      s.auth_events[2].update_commit_authorized and
      not(s.auth_events[3].update_commit_authorized) and
      s.auth_events[4].removal_commit_authorized and
      not(s.auth_events[5].removal_commit_authorized) and
      s.auth_events[0].proposal_authorized)

  run PropertyWitness_P_ATS_REMOVAL_COMMIT_01 = init
    .then(attemptRemovalCommit(RemovalCommitChoices.nth(0)))
    .then(attemptRemovalCommit(RemovalCommitChoices.nth(1)))
    .then(attemptRemovalCommit(RemovalCommitChoices.nth(2)))
    .then(attemptRemovalCommit(RemovalCommitChoices.nth(3)))
    .then(attemptRemovalCommit(RemovalCommitChoices.nth(4)))
    .expect(P_ATS_REMOVAL_COMMIT_01 and NV_P_ATS_REMOVAL_COMMIT_01 and
      s.removal_commit_events[0].removal_commit_valid and
      s.removal_commit_events[0].same_commit_removal_permitted and
      s.removal_commit_events[1].removal_commit_valid and
      not(s.removal_commit_events[1].same_commit_removal_permitted) and
      not(s.removal_commit_events[2].removal_commit_valid) and
      not(s.removal_commit_events[3].removal_commit_valid) and
      not(s.removal_commit_events[4].removal_commit_valid) and
      s.removal_commit_events[0].removal_commit_valid)
}
