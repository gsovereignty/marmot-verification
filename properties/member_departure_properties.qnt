// Member departure properties. Each property validates recorded event outcomes against
// the pinned upstream rules in spec-source/protocol-core/member-departure.md L25-272.
// Helpers below are independent restatements and do not call model decision functions.
module member_departure_properties {
  import types.* from "../protocol/types"
  import member_departure.* from "../protocol/member_departure"

  pure val MdLocalAccount = "me"

  pure def mdDistinctProposals(ps: List[Proposal]): List[Proposal] =
    ps.indices().fold(List(), (acc, i) =>
      if (acc.indices().exists(j => acc.nth(j).leaf == ps.nth(i).leaf and acc.nth(j).epoch == ps.nth(i).epoch and acc.nth(j).digest == ps.nth(i).digest)) acc else acc.append(ps.nth(i)))

  pure def mdEligibleProposals(arrival: List[Proposal], consumed: Set[int]): List[Proposal] =
    arrival.indices().fold(List(), (acc, i) =>
      if (consumed.contains(arrival.nth(i).digest)) acc else acc.append(arrival.nth(i)))

  pure def mdMinDigest(ps: List[Proposal]): int =
    ps.indices().fold(999999, (acc, j) => if (ps.nth(j).digest < acc) ps.nth(j).digest else acc)

  // P-DEP-ACCOUNT-01. member-departure.md L25-L46: an account removal commit includes
  // every current leaf of the account in one Commit (and the admin coupling entry when
  // the account is an active admin); a receiver cannot know intent and MUST NOT reject a
  // Commit for removing only some of an account's leaves (that is a device removal).
  val P_DEP_ACCOUNT_01 = and {
    s.account_commit_events.indices().forall(i => {
      val e = s.account_commit_events[i]
      val x = e.input
      and {
        x.removes_account implies e.removed_leaves == x.current_leaves,
        x.removes_account implies e.commit_count == 1,
        x.removes_account implies not(e.partly_removed),
        x.removes_account implies e.obligation_satisfied,
        x.removes_account and x.account_is_admin implies e.removes_admin_entry,
        not(x.removes_account) implies e.removed_leaves == 1,
        not(x.removes_account) implies e.commit_count == 1,
        not(x.removes_account) implies not(e.partly_removed)
      }
    }),
    s.receiver_events.indices().forall(i => {
      val e = s.receiver_events[i]
      val x = e.input
      and {
        not(e.rejected_because_partial),
        not(e.receiver_can_know_intent),
        x.removes_only_some_leaves and x.normal_mls_valid implies e.accepted,
        x.removes_only_some_leaves and x.normal_mls_valid implies not(e.rejected),
        x.removes_only_some_leaves and x.normal_mls_valid implies e.classified_as_device_removal,
        x.removes_only_some_leaves and x.normal_mls_valid implies not(e.rejected_because_partial),
        x.removes_only_some_leaves and not(x.normal_mls_valid) implies not(e.accepted),
        x.removes_only_some_leaves and not(x.normal_mls_valid) implies e.rejected,
        x.removes_only_some_leaves and not(x.normal_mls_valid) implies not(e.rejected_because_partial),
        not(x.removes_only_some_leaves) and x.normal_mls_valid implies e.accepted,
        not(x.removes_only_some_leaves) and not(x.normal_mls_valid) implies not(e.accepted)
      }
    })
  }

  val NV_P_DEP_ACCOUNT_01 =
    s.account_commit_events.indices().exists(i => {
      val e = s.account_commit_events[i]
      e.input.removes_account and e.input.current_leaves >= 2 and e.obligation_satisfied and e.removes_admin_entry
    }) and
    s.receiver_events.indices().exists(i => {
      val e = s.receiver_events[i]
      e.input.removes_only_some_leaves and e.input.normal_mls_valid and e.accepted and e.classified_as_device_removal
    })

  // P-DEP-CREATE-01. member-departure.md L50-L57: a current member MAY create a
  // SelfRemove proposal for itself; a proposal whose sender is an active admin in its
  // authenticated source-epoch state is invalid; a departing admin's account MUST be off
  // the admin list in canonical state before the client creates a SelfRemove proposal.
  val P_DEP_CREATE_01 = s.create_events.indices().forall(i => {
    val e = s.create_events[i]
    val x = e.input
    and {
      e.proposal_valid == (x.targets_authenticated_sender and not(x.sender_active_admin_source_epoch)),
      x.sender_active_admin_source_epoch implies not(e.proposal_valid),
      not(x.targets_authenticated_sender) implies not(e.proposal_valid),
      e.created implies x.current_member,
      e.created implies not(x.on_admin_list_canonical),
      e.created implies e.account_off_admin_list_before_create,
      e.created implies e.proposal_valid,
      x.current_member and not(x.on_admin_list_canonical) and x.targets_authenticated_sender and not(x.sender_active_admin_source_epoch) implies e.created,
      x.departing_admin and x.on_admin_list_canonical implies not(e.created),
      x.departing_admin and x.on_admin_list_canonical implies not(e.account_off_admin_list_before_create),
      not(x.departing_admin) implies e.account_off_admin_list_before_create,
      not(x.current_member) implies not(e.created)
    }
  })

  val NV_P_DEP_CREATE_01 =
    s.create_events.indices().exists(i => {
      val e = s.create_events[i]
      e.created and not(e.input.on_admin_list_canonical) and e.proposal_valid
    }) and
    s.create_events.indices().exists(i => {
      val e = s.create_events[i]
      e.input.sender_active_admin_source_epoch and not(e.proposal_valid)
    }) and
    s.create_events.indices().exists(i => {
      val e = s.create_events[i]
      e.input.departing_admin and e.input.on_admin_list_canonical and not(e.created)
    })

  // P-DEP-LEAVE-START-01. member-departure.md L58-L63: an admin-policy update removing
  // the account is valid only while at least one other active admin remains; the last
  // active admin MUST designate another admin before leaving; the client MUST NOT accept
  // a leave for an account that canonical state makes the last active admin.
  val P_DEP_LEAVE_START_01 = s.leave_events.indices().forall(i => {
    val e = s.leave_events[i]
    val x = e.input
    and {
      e.effective_last_admin == (x.canonical_last_active_admin and not(x.designated_another_before_accept)),
      e.accepted_leave implies x.accepts_leave_request,
      e.accepted_leave implies not(x.canonical_last_active_admin) or x.designated_another_before_accept,
      x.accepts_leave_request and x.canonical_last_active_admin and not(x.designated_another_before_accept) implies e.refused,
      x.accepts_leave_request and x.canonical_last_active_admin and not(x.designated_another_before_accept) implies not(e.accepted_leave),
      x.accepts_leave_request and not(x.canonical_last_active_admin) implies e.accepted_leave,
      e.admin_update_valid == (x.attempts_remove_admin_account and x.another_active_admin_remains),
      e.admin_update_valid implies x.another_active_admin_remains,
      x.attempts_remove_admin_account and not(x.another_active_admin_remains) implies not(e.admin_update_valid),
      e.designation_required == x.canonical_last_active_admin,
      e.designation_satisfied == (not(x.canonical_last_active_admin) or x.designated_another_before_accept),
      x.canonical_last_active_admin and e.accepted_leave implies x.designated_another_before_accept,
      not(x.accepts_leave_request) implies not(e.accepted_leave),
      not(x.accepts_leave_request) implies not(e.refused)
    }
  })

  val NV_P_DEP_LEAVE_START_01 =
    s.leave_events.indices().exists(i => {
      val e = s.leave_events[i]
      e.accepted_leave and e.input.canonical_last_active_admin and e.input.designated_another_before_accept
    }) and
    s.leave_events.indices().exists(i => {
      val e = s.leave_events[i]
      e.refused and e.input.canonical_last_active_admin and not(e.input.designated_another_before_accept)
    }) and
    s.leave_events.indices().exists(i => {
      val e = s.leave_events[i]
      e.admin_update_valid and e.input.attempts_remove_admin_account
    })

  // P-DEP-LEAVING-01. member-departure.md L73-L98, L105-L107, L118-L121: Leaving
  // behavior in every canonical-state shape - active admin with another admin sends the
  // step-down, last active admin is blocked, not admin sends no admin update and retries
  // the current-epoch SelfRemove or publishes a fresh one once local commits are allowed;
  // no application messages, non-step-down commits or non-SelfRemove proposals; fresh
  // SelfRemove only for an epoch with none generated and while not active admin; transport
  // retries only the same serialized bytes; a SelfRemove generated for another source
  // epoch is never counted as the current one.
  val P_DEP_LEAVING_01 = s.leaving_events.indices().forall(i => {
    val e = s.leaving_events[i]
    val x = e.input
    and {
      e.blocked == (x.active_admin and not(x.another_active_admin_remains)),
      e.permitted == (e.sends_step_down or e.publishes_fresh or e.retries_existing or e.transport_retry_allowed or x.attempted_action == "wait"),
      e.denied == not(e.permitted),
      e.sends_step_down implies x.active_admin and x.another_active_admin_remains and x.attempted_action == "step_down",
      x.active_admin and x.another_active_admin_remains and x.attempted_action == "step_down" implies e.sends_step_down,
      e.sends_step_down implies e.admin_list_after == x.admin_list_before.exclude(Set(MdLocalAccount)),
      not(e.sends_step_down) implies e.admin_list_after == x.admin_list_before,
      e.sends_step_down implies x.admin_list_before.forall(a => a == MdLocalAccount or e.admin_list_after.contains(a)),
      not(e.sends_application_message),
      not(e.sends_other_commit),
      not(e.sends_other_proposal),
      x.attempted_action == "application_message" implies not(e.permitted),
      x.attempted_action == "other_commit" implies not(e.permitted),
      x.attempted_action == "other_proposal" implies not(e.permitted),
      e.publishes_fresh implies not(x.active_admin),
      e.publishes_fresh implies not(x.generated_current_epoch),
      e.publishes_fresh implies x.local_commits_allowed,
      e.publishes_fresh implies x.attempted_action == "selfremove_fresh",
      not(x.active_admin) and not(x.generated_current_epoch) and x.local_commits_allowed and x.attempted_action == "selfremove_fresh" implies e.publishes_fresh,
      e.retries_existing implies not(x.active_admin),
      e.retries_existing implies x.generated_current_epoch,
      e.retries_existing implies x.attempted_action == "selfremove_retry_current",
      not(x.active_admin) and x.generated_current_epoch and x.attempted_action == "selfremove_retry_current" implies e.retries_existing,
      e.retries_existing implies not(e.publishes_fresh),
      not(e.generates_fresh_same_epoch),
      not(e.counts_other_epoch_as_current),
      e.transport_retry_allowed implies x.attempted_action == "transport_retry_current" and x.generated_current_epoch or x.attempted_action == "transport_retry_other_epoch" and x.generated_other_epoch,
      x.attempted_action == "transport_retry_current" and x.generated_current_epoch implies e.transport_retry_allowed,
      x.attempted_action == "transport_retry_other_epoch" and x.generated_other_epoch implies e.transport_retry_allowed,
      not(x.active_admin) implies not(e.sends_step_down),
      e.blocked implies not(e.sends_step_down),
      e.blocked implies not(e.publishes_fresh),
      e.blocked implies not(e.retries_existing),
      e.blocked implies not(e.sends_application_message),
      e.blocked implies not(e.sends_other_commit),
      e.blocked implies not(e.sends_other_proposal),
      e.blocked and x.generated_other_epoch and x.attempted_action == "transport_retry_other_epoch" implies e.transport_retry_allowed
    }
  })

  val NV_P_DEP_LEAVING_01 =
    s.leaving_events.indices().exists(i => {
      val e = s.leaving_events[i]
      e.permitted and (e.publishes_fresh or e.retries_existing or e.sends_step_down or e.transport_retry_allowed)
    })

  // P-DEP-ADMIN-01. member-departure.md L102-L104, L110-L111, L115-L116: while the
  // acting admin remains and another active admin remains, the step-down removes its
  // account from that state's admin list leaving every other entry; while the account
  // is the last active admin nothing can remove it and its SelfRemove would be invalid,
  // no new message is generated, and transport retries of a SelfRemove already generated
  // for another source epoch MAY continue.
  val P_DEP_ADMIN_01 = s.leaving_events.indices().forall(i => {
    val e = s.leaving_events[i]
    val x = e.input
    and {
      x.active_admin and x.another_active_admin_remains and x.attempted_action == "step_down" implies e.sends_step_down,
      e.sends_step_down implies e.admin_update_possible,
      e.admin_update_possible == (x.active_admin and x.another_active_admin_remains),
      e.sends_step_down implies e.admin_list_after == x.admin_list_before.exclude(Set(MdLocalAccount)),
      e.sends_step_down implies x.admin_list_before.forall(a => a == MdLocalAccount or e.admin_list_after.contains(a)),
      x.active_admin and not(x.another_active_admin_remains) implies e.blocked,
      x.active_admin and not(x.another_active_admin_remains) implies not(e.admin_update_possible),
      x.active_admin and not(x.another_active_admin_remains) implies not(e.selfremove_would_be_valid),
      x.active_admin and not(x.another_active_admin_remains) implies not(e.sends_step_down),
      x.active_admin and not(x.another_active_admin_remains) implies not(e.publishes_fresh),
      x.active_admin and not(x.another_active_admin_remains) implies not(e.retries_existing),
      e.selfremove_would_be_valid == not(x.active_admin),
      e.blocked and x.generated_other_epoch and x.attempted_action == "transport_retry_other_epoch" implies e.transport_retry_allowed,
      e.blocked and x.generated_other_epoch and x.attempted_action == "transport_retry_other_epoch" implies e.permitted,
      x.active_admin and not(x.another_active_admin_remains) and x.attempted_action != "transport_retry_current" and x.attempted_action != "transport_retry_other_epoch" and x.attempted_action != "wait" implies not(e.permitted),
      e.sends_step_down implies not(e.publishes_fresh),
      e.sends_step_down implies not(e.retries_existing),
      e.sends_step_down implies not(e.sends_other_commit),
      e.sends_step_down implies not(e.sends_application_message),
      e.sends_step_down implies not(e.sends_other_proposal)
    }
  })

  val NV_P_DEP_ADMIN_01 =
    s.leaving_events.indices().exists(i => s.leaving_events[i].sends_step_down and s.leaving_events[i].admin_update_possible) and
    s.leaving_events.indices().exists(i => s.leaving_events[i].blocked and s.leaving_events[i].transport_retry_allowed and not(s.leaving_events[i].admin_update_possible)) and
    s.leaving_events.indices().exists(i => s.leaving_events[i].blocked and not(s.leaving_events[i].selfremove_would_be_valid))

  // P-DEP-CANCEL-01. member-departure.md L123-L134: while the leave is blocked its user
  // MAY cancel; before cancelling the client MUST check lifecycle Stable, convergence
  // Settled, and that the settled canonical state still makes the account the last active
  // admin, otherwise it MUST refuse and the leave continues; cancel is limited to a
  // blocked leave, clears only the client's own durable leave request and ends Leaving,
  // and withdraws no published proposals/Commits nor changes an invitation decision.
  val P_DEP_CANCEL_01 = s.cancel_events.indices().forall(i => {
    val e = s.cancel_events[i]
    val x = e.input
    val preconditions = x.blocked and x.lifecycle == Stable and x.convergence_settled and x.canonical_last_active_admin
    and {
      x.attempt_cancel and preconditions implies e.cancel_permitted,
      x.attempt_cancel and preconditions implies not(e.cancel_refused),
      x.attempt_cancel and preconditions implies e.clears_leave_request,
      x.attempt_cancel and preconditions implies e.ends_leaving,
      x.attempt_cancel and preconditions implies not(e.leave_continues),
      x.attempt_cancel and not(preconditions) implies not(e.cancel_permitted),
      x.attempt_cancel and not(preconditions) implies e.cancel_refused,
      x.attempt_cancel and not(preconditions) implies not(e.clears_leave_request),
      x.attempt_cancel and not(preconditions) implies not(e.ends_leaving),
      x.attempt_cancel and not(preconditions) implies e.leave_continues,
      e.cancel_permitted implies x.attempt_cancel,
      e.cancel_permitted implies preconditions,
      not(x.attempt_cancel) implies not(e.cancel_permitted),
      not(x.attempt_cancel) implies not(e.cancel_refused),
      not(x.attempt_cancel) implies e.leave_continues,
      x.attempt_cancel and not(x.blocked) implies e.reason == "not_blocked",
      x.attempt_cancel and x.blocked and x.lifecycle != Stable implies e.reason == "lifecycle_not_stable",
      x.attempt_cancel and x.blocked and x.lifecycle == Stable and not(x.convergence_settled) implies e.reason == "convergence_not_settled",
      x.attempt_cancel and x.blocked and x.lifecycle == Stable and x.convergence_settled and not(x.canonical_last_active_admin) implies e.reason == "not_last_active_admin",
      e.reason == "no_cancel_attempt" implies not(x.attempt_cancel),
      e.cancel_permitted implies e.reason == "cancelled",
      e.cancel_permitted implies x.active_admin or not(x.active_admin),
      e.cancel_permitted implies e.selfremove_invalid_in_state,
      e.cancel_permitted implies not(e.admin_update_possible),
      not(e.withdraws_published_proposals),
      not(e.withdraws_published_commits),
      not(e.changes_invitation_decision),
      e.leave_continues == not(e.cancel_permitted)
    }
  })

  val NV_P_DEP_CANCEL_01 =
    s.cancel_events.indices().exists(i => {
      val e = s.cancel_events[i]
      (e.cancel_permitted or e.cancel_refused) and not(e.withdraws_published_proposals) and
        not(e.withdraws_published_commits) and not(e.changes_invitation_decision)
    })

  // P-DEP-COMMIT-SCHED-01. member-departure.md L146-L150: a client observing a valid
  // peer SelfRemove proposal SHOULD schedule a SelfRemove-only Commit after a short
  // randomized jitter while the lifecycle permits local commits; if the lifecycle or
  // convergence status does not allow local commits when jitter expires it waits until
  // allowed and then re-checks the retained SelfRemove before preparing, never preparing
  // a proposal already consumed by an accepted commit.
  val P_DEP_COMMIT_SCHED_01 = s.schedule_events.indices().forall(i => {
    val e = s.schedule_events[i]
    val x = e.input
    and {
      x.valid_peer_selfremove implies e.recheck_performed,
      not(x.valid_peer_selfremove) implies not(e.recheck_performed),
      e.scheduled implies x.valid_peer_selfremove,
      e.scheduled implies x.lifecycle_permits,
      x.valid_peer_selfremove and x.lifecycle_permits implies e.scheduled,
      x.valid_peer_selfremove and x.lifecycle_permits implies e.scheduled_after_jitter,
      x.valid_peer_selfremove and x.lifecycle_permits implies x.jitter_ms >= 0,
      e.scheduled_after_jitter implies e.scheduled,
      x.valid_peer_selfremove and not(x.lifecycle_permits) implies e.waits_for_lifecycle,
      x.valid_peer_selfremove and not(x.lifecycle_permits) implies not(e.scheduled),
      x.valid_peer_selfremove and not(x.lifecycle_permits) implies not(e.prepared_commit),
      not(x.valid_peer_selfremove) implies not(e.scheduled),
      not(x.valid_peer_selfremove) implies not(e.waits_for_lifecycle),
      not(x.valid_peer_selfremove) implies not(e.prepared_commit),
      e.prepared_commit implies e.scheduled,
      e.prepared_commit implies e.recheck_performed,
      e.prepared_commit implies not(x.consumed_before_prepare),
      e.scheduled and e.recheck_performed and not(x.consumed_before_prepare) implies e.prepared_commit,
      e.prepared_commit implies e.commit_is_selfremove_only,
      e.commit_is_selfremove_only implies e.prepared_commit
    }
  })

  val NV_P_DEP_COMMIT_SCHED_01 =
    s.schedule_events.indices().exists(i => s.schedule_events[i].prepared_commit and s.schedule_events[i].commit_is_selfremove_only) and
    s.schedule_events.indices().exists(i => s.schedule_events[i].waits_for_lifecycle and not(s.schedule_events[i].scheduled)) and
    s.schedule_events.indices().exists(i => s.schedule_events[i].scheduled and s.schedule_events[i].recheck_performed and not(s.schedule_events[i].prepared_commit))

  // P-DEP-JITTER-01. member-departure.md L152-L154: the jitter is local scheduling only;
  // it MUST NOT enter branch scoring, same-epoch commit ordering, message identity,
  // duplicate handling, or validation.
  val P_DEP_JITTER_01 = and {
    s.jitter_events.indices().forall(i => {
      val e = s.jitter_events[i]
      val x = e.input
      and {
        e.scoring == x.base_score,
        e.ordering == x.base_order,
        e.identity == x.base_identity,
        e.duplicate == x.base_duplicate,
        e.validation == x.base_validation,
        e.scheduling_jitter == x.jitter_ms
      }
    }),
    s.jitter_events.indices().forall(i => s.jitter_events.indices().forall(j => {
      val ei = s.jitter_events[i]
      val ej = s.jitter_events[j]
      and {
        ei.input.base_score == ej.input.base_score implies ei.scoring == ej.scoring,
        ei.input.base_order == ej.input.base_order implies ei.ordering == ej.ordering,
        ei.input.base_identity == ej.input.base_identity implies ei.identity == ej.identity,
        ei.input.base_duplicate == ej.input.base_duplicate implies ei.duplicate == ej.duplicate,
        ei.input.base_validation == ej.input.base_validation implies ei.validation == ej.validation
      }
    }))
  }

  val NV_P_DEP_JITTER_01 =
    s.jitter_events.indices().exists(i => s.jitter_events[i].input.jitter_ms > 0 and s.jitter_events[i].scheduling_jitter > 0) and
    s.jitter_events.indices().exists(i => s.jitter_events[i].input.jitter_ms == 0 and s.jitter_events[i].scheduling_jitter == 0)

  // P-DEP-PUBLISH-FAIL-01. member-departure.md L156-L157: a client whose own
  // SelfRemove-only commit publish fails MUST follow the normal publish-before-apply
  // failure rule: discard the pending state and keep the SelfRemove available if it is
  // still valid and unconsumed.
  val P_DEP_PUBLISH_FAIL_01 = s.publish_events.indices().forall(i => {
    val e = s.publish_events[i]
    val x = e.input
    and {
      not(x.publish_succeeded) implies not(e.pending_present_after),
      not(x.publish_succeeded) implies not(e.applied),
      not(x.publish_succeeded) implies e.selfremove_available == (x.selfremove_valid and not(x.selfremove_consumed)),
      x.publish_succeeded implies e.applied == x.pending_present,
      x.publish_succeeded implies not(e.selfremove_available),
      x.selfremove_valid and not(x.selfremove_consumed) and not(x.publish_succeeded) implies e.selfremove_available,
      not(x.selfremove_valid) implies not(e.selfremove_available),
      x.selfremove_consumed implies not(e.selfremove_available)
    }
  })

  val NV_P_DEP_PUBLISH_FAIL_01 =
    s.publish_events.indices().exists(i => {
      val e = s.publish_events[i]
      not(e.input.publish_succeeded) and e.input.selfremove_valid and not(e.input.selfremove_consumed) and e.selfremove_available and not(e.applied) and not(e.pending_present_after)
    }) and
    s.publish_events.indices().exists(i => {
      val e = s.publish_events[i]
      not(e.input.publish_succeeded) and e.input.selfremove_consumed and not(e.selfremove_available)
    })

  // P-DEP-AUTH-COMMIT-01. member-departure.md L142-L144: any remaining member whose
  // authenticated account is authorized in the candidate-parent state MAY commit the
  // retained SelfRemove proposals provided the complete resulting state satisfies every
  // Marmot invariant; no deterministic SelfRemove committer is elected; a leaving member
  // does not commit its own proposal.
  val P_DEP_AUTH_COMMIT_01 = s.authorize_events.indices().forall(i => {
    val e = s.authorize_events[i]
    val x = e.input
    val conditions = x.remaining_member and x.account_authorized_parent and x.complete_state_invariants_hold and not(x.sender_is_leaving_member_committing_own)
    and {
      e.may_commit implies x.remaining_member,
      e.may_commit implies x.account_authorized_parent,
      e.may_commit implies x.complete_state_invariants_hold,
      e.may_commit implies not(x.sender_is_leaving_member_committing_own),
      conditions implies e.may_commit,
      e.may_commit implies e.commits_retained_selfremove,
      e.commits_retained_selfremove implies e.may_commit,
      not(x.remaining_member) implies not(e.may_commit),
      not(x.account_authorized_parent) implies not(e.may_commit),
      not(x.complete_state_invariants_hold) implies not(e.may_commit),
      x.sender_is_leaving_member_committing_own implies not(e.may_commit),
      not(e.elects_deterministic_committer)
    }
  })

  val NV_P_DEP_AUTH_COMMIT_01 =
    s.authorize_events.indices().exists(i => s.authorize_events[i].may_commit and s.authorize_events[i].input.committer_account == "A") and
    s.authorize_events.indices().exists(i => s.authorize_events[i].may_commit and s.authorize_events[i].input.committer_account == "B") and
    s.authorize_events.indices().exists(i => {
      val e = s.authorize_events[i]
      not(e.may_commit) and not(e.input.complete_state_invariants_hold)
    })

  // P-DEP-RETAIN-01. member-departure.md L159-L171: a client receiving multiple distinct
  // valid SelfRemove proposals from the same leaving leaf for the same source epoch before
  // one is consumed MUST retain all of them for MLS proposal-reference resolution;
  // byte-identical repeats are duplicates.
  val P_DEP_RETAIN_01 = s.retain_events.indices().forall(i => {
    val e = s.retain_events[i]
    val x = e.input
    val distinct = mdDistinctProposals(x.proposals)
    val required = x.same_leaf and x.same_source_epoch and x.all_valid and not(x.one_consumed_before)
    and {
      e.distinct_count == distinct.length(),
      e.retained_count <= distinct.length(),
      required implies e.retained_count == distinct.length(),
      required implies e.all_distinct_retained,
      required implies e.byte_identical_deduplicated,
      required implies distinct.indices().forall(j => e.retained.indices().exists(k => e.retained.nth(k).leaf == distinct.nth(j).leaf and e.retained.nth(k).epoch == distinct.nth(j).epoch and e.retained.nth(k).digest == distinct.nth(j).digest)),
      e.all_distinct_retained implies e.retained_count == distinct.length(),
      e.byte_identical_deduplicated implies e.retained_count == distinct.length()
    }
  })

  val NV_P_DEP_RETAIN_01 =
    s.retain_events.indices().exists(i => {
      val e = s.retain_events[i]
      e.input.same_leaf and e.input.same_source_epoch and e.input.all_valid and not(e.input.one_consumed_before) and e.retained_count >= 2
    }) and
    s.retain_events.indices().exists(i => s.retain_events[i].byte_identical_deduplicated and s.retain_events[i].retained_count == 2)

  // P-DEP-RELEASE-01. member-departure.md L173-L176: the client MAY release the
  // alternatives after one SelfRemove for that leaf is accepted on the selected branch,
  // after the source epoch is outside the rollback horizon and no staged or retained
  // Commit can still reference them, or when another ordinary MLS proposal-release rule
  // applies; a retained alternative is not stale merely because the client would prepare
  // a different Commit.
  val P_DEP_RELEASE_01 = s.release_events.indices().forall(i => {
    val e = s.release_events[i]
    val x = e.input
    val grounds = x.one_accepted_selected_branch or x.source_epoch_outside_horizon_no_ref or x.ordinary_mls_release_rule
    and {
      e.grounds == grounds,
      e.release_permitted == grounds,
      e.release_refused == (x.release_attempted and not(grounds)),
      not (x.release_attempted and grounds) or e.released_count == x.alternatives_count and e.retained_count == 0,
      not (x.release_attempted and not(grounds)) or e.released_count == 0 and e.retained_count == x.alternatives_count,
      x.release_attempted or e.released_count == 0 and e.retained_count == x.alternatives_count,
      e.released_count + e.retained_count == x.alternatives_count,
      e.released_count > 0 implies grounds,
      e.released_count > 0 implies x.release_attempted,
      e.retained_count > 0 implies not(e.non_selected_stale),
      e.retained_count > 0 implies e.any_retained_alternative_processable,
      not(e.non_selected_stale)
    }
  })

  val NV_P_DEP_RELEASE_01 =
    s.release_events.indices().exists(i => s.release_events[i].released_count > 0 and s.release_events[i].grounds) and
    s.release_events.indices().exists(i => s.release_events[i].release_refused and s.release_events[i].retained_count > 0)

  // P-DEP-SELECT-01. member-departure.md L159-L176: for local Commit preparation the
  // client selects the proposal with the lexicographically lowest
  // self_remove_proposal_digest among the eligible retained proposals; local arrival order
  // MUST NOT choose the proposal, and a valid Commit referencing any retained alternative
  // remains processable (non-selected alternatives are not stale).
  val P_DEP_SELECT_01 = s.select_events.indices().forall(i => {
    val e = s.select_events[i]
    val x = e.input
    val elig = mdEligibleProposals(x.arrival, x.consumed_digests)
    val expected = if (elig.length() == 0) -1 else mdMinDigest(elig)
    and {
      e.selected_digest == expected,
      e.considered_count == elig.length(),
      not(e.arrival_order_used),
      not(e.non_selected_stale),
      e.non_selected_processable,
      e.selected_digest != -1 implies elig.indices().exists(j => elig.nth(j).digest == e.selected_digest),
      elig.indices().forall(j => e.selected_digest <= elig.nth(j).digest or e.selected_digest == -1)
    }
  })

  val NV_P_DEP_SELECT_01 =
    s.select_events.indices().exists(i => {
      val e = s.select_events[i]
      e.selected_digest == 2 and e.considered_count == 3 and not(e.arrival_order_used) and e.non_selected_processable
    }) and
    s.select_events.indices().exists(i => s.select_events[i].selected_digest == -1 and s.select_events[i].considered_count == 0)

  // P-DEP-VALIDATE-01. member-departure.md L264-L272 (with L138-L140, L159-L171): a
  // SelfRemove-only Commit is invalid if it references no SelfRemove proposal or includes
  // a proposal of another type, if any referenced proposal does not target its
  // authenticated sender, if any referenced proposal sender is an active admin in the
  // proposal's authenticated source-epoch state, if the committer leaf is the sender and
  // target of any referenced SelfRemove proposal, if the committer is not a current
  // member, if it fails normal MLS and Marmot convergence checks, or if any individually
  // validated referenced proposal is invalid (one invalid proposal makes the whole Commit
  // invalid).
  val P_DEP_VALIDATE_01 = s.validate_events.indices().forall(i => {
    val e = s.validate_events[i]
    val x = e.input
    val invalidRefs = x.selfremove_ref_count == 0 or x.other_proposal_type_present
    val badTarget = not(x.targets_authenticated_sender)
    val adminSender = x.sender_active_admin_source_epoch
    val selfTarget = x.committer_is_sender_and_target
    val notMember = not(x.committer_is_current_member)
    val normalFail = not(x.normal_mls_valid) or not(x.convergence_checks_pass)
    val individualInvalid = x.invalid_individual_proposals > 0
    val unretained = not(x.references_retained_valid_proposals)
    val invalidAny = invalidRefs or badTarget or adminSender or selfTarget or notMember or normalFail or individualInvalid or unretained
    and {
      e.valid == not(invalidAny),
      e.invalid_whole_due_one_invalid == individualInvalid,
      invalidRefs implies not(e.valid),
      badTarget implies not(e.valid),
      adminSender implies not(e.valid),
      selfTarget implies not(e.valid),
      notMember implies not(e.valid),
      normalFail implies not(e.valid),
      individualInvalid implies not(e.valid),
      unretained implies not(e.valid),
      individualInvalid implies e.invalid_whole_due_one_invalid,
      e.valid implies x.selfremove_ref_count > 0,
      e.valid implies not(x.other_proposal_type_present),
      e.valid implies x.targets_authenticated_sender,
      e.valid implies not(x.sender_active_admin_source_epoch),
      e.valid implies not(x.committer_is_sender_and_target),
      e.valid implies x.committer_is_current_member,
      e.valid implies x.normal_mls_valid,
      e.valid implies x.convergence_checks_pass,
      e.valid implies x.invalid_individual_proposals == 0,
      e.valid implies x.references_retained_valid_proposals
    }
  })

  val NV_P_DEP_VALIDATE_01 =
    s.validate_events.indices().exists(i => {
      val e = s.validate_events[i]
      e.invalid_whole_due_one_invalid and not(e.valid)
    })

  // P-DEP-DEVICE-01. member-departure.md L178-L199: in a group whose candidate parent
  // state requires marmot.group.account-devices.v1, any current leaf MAY commit a Remove
  // of another current leaf of its own account whether or not the account is an active
  // admin; the account keeps its admins entry and the admin coupling does not trigger;
  // the departing device MAY instead use SelfRemove where the rules allow it; both paths
  // end in the same removed condition.
  val P_DEP_DEVICE_01 = s.device_events.indices().forall(i => {
    val e = s.device_events[i]
    val x = e.input
    val otherLeafCondition = x.group_requires_account_devices and x.sender_current_leaf and x.sender_account == x.target_account and x.target_current_leaf and not(x.target_is_sender_leaf) and x.account_has_other_leaf_after
    and {
      e.remove_by_other_device_permitted == otherLeafCondition,
      otherLeafCondition and x.sender_is_active_admin implies e.remove_by_other_device_permitted,
      not(x.group_requires_account_devices) implies not(e.remove_by_other_device_permitted),
      not(x.account_has_other_leaf_after) implies not(e.remove_by_other_device_permitted),
      x.target_is_sender_leaf implies not(e.remove_by_other_device_permitted),
      x.sender_account != x.target_account implies not(e.remove_by_other_device_permitted),
      not(x.sender_current_leaf) implies not(e.remove_by_other_device_permitted),
      e.selfremove_alternative_permitted == (x.sender_current_leaf and not(x.sender_is_active_admin)),
      x.sender_is_active_admin implies not(e.selfremove_alternative_permitted),
      not(x.sender_current_leaf) implies not(e.selfremove_alternative_permitted),
      e.chosen_path_permitted == (if (x.departing_choice == "selfremove") e.selfremove_alternative_permitted else e.remove_by_other_device_permitted),
      e.chosen_path_permitted implies e.ends_in_removed_condition,
      e.remove_by_other_device_permitted implies not(e.admin_coupling_triggered),
      e.remove_by_other_device_permitted implies e.admin_entry_kept,
      not(e.admin_coupling_triggered),
      e.admin_entry_kept
    }
  })

  val NV_P_DEP_DEVICE_01 =
    s.device_events.indices().exists(i => {
      val e = s.device_events[i]
      e.chosen_path_permitted and e.input.sender_is_active_admin and e.input.departing_choice == "remove_by_other_device"
    }) and
    s.device_events.indices().exists(i => {
      val e = s.device_events[i]
      e.selfremove_alternative_permitted and e.input.departing_choice == "selfremove"
    })

  // P-DEP-REALIZE-01. member-departure.md L201-L216, L236-L243: the authenticated evidence
  // of removal is recorded retained canonical state; when the client applies the removing
  // Commit it MUST emit a self-removed notification and mark the local group copy removed;
  // whenever retained canonical state records the local member's removal and the copy is
  // not yet marked removed the client MUST perform the realization (including on apply,
  // restore, load, or attempted processing of the retained copy, even if the application
  // never observed the notification); when a selected disband Commit removes the local
  // leaf the leaf-scoped realization still records the membership outcome, retains its
  // authenticated evidence and emits the self-removed notification, with the single
  // group_disbanded row and no separate member-removal row, and suppressing that duplicate
  // row MUST NOT discard the membership outcome or its evidence; with another same-account
  // leaf remaining the group is presented as no longer active on this device with no
  // member-removal row for the local member.
  val P_DEP_REALIZE_01 = s.realize_events.indices().forall(i => {
    val e = s.realize_events[i]
    val x = e.input
    val mdRequired = x.canonical_records_local_removal and not(x.copy_marked_removed)
    val relevantTrigger = x.trigger == "apply" or x.trigger == "restore" or x.trigger == "load" or x.trigger == "process_retained_copy"
    val mdOtherLeafPresentation = mdRequired and x.other_same_account_leaf_remains and not(x.disband)
    and {
      e.realization_required == mdRequired,
      e.realized == mdRequired,
      relevantTrigger implies e.realized == mdRequired,
      mdRequired implies e.emits_self_removed_notification,
      mdRequired implies e.marks_copy_removed,
      mdRequired implies e.records_membership_outcome,
      mdRequired implies e.retains_authenticated_evidence,
      not(mdRequired) implies not(e.emits_self_removed_notification),
      not(mdRequired) implies not(e.marks_copy_removed),
      not(mdRequired) implies not(e.realized),
      x.recorded_without_application_observing_notification and mdRequired implies e.realized,
      x.recorded_without_application_observing_notification and mdRequired implies e.emits_self_removed_notification,
      x.recorded_without_application_observing_notification and mdRequired implies e.marks_copy_removed,
      x.disband and mdRequired implies e.realized,
      x.disband and mdRequired implies e.records_membership_outcome,
      x.disband and mdRequired implies e.retains_authenticated_evidence,
      x.disband and mdRequired implies e.emits_self_removed_notification,
      x.disband implies not(e.synthesizes_member_removal_row),
      x.disband and mdRequired implies e.group_disbanded_row_only,
      x.disband and mdRequired implies e.duplicate_row_suppressed_without_discarding_outcome,
      e.group_disbanded_row_only implies x.disband and mdRequired,
      x.disband and e.duplicate_row_suppressed_without_discarding_outcome implies e.records_membership_outcome,
      x.disband and e.duplicate_row_suppressed_without_discarding_outcome implies e.retains_authenticated_evidence,
      mdOtherLeafPresentation implies not(e.presents_removed_from_account),
      mdOtherLeafPresentation implies e.presents_no_longer_active_on_device,
      mdOtherLeafPresentation implies not(e.synthesizes_member_removal_row)
    }
  })

  val NV_P_DEP_REALIZE_01 =
    s.realize_events.indices().exists(i => {
      val e = s.realize_events[i]
      e.realization_required and e.realized and e.emits_self_removed_notification and e.marks_copy_removed and e.records_membership_outcome and e.retains_authenticated_evidence
    }) and
    s.realize_events.indices().exists(i => {
      val e = s.realize_events[i]
      e.input.disband and e.realized and e.records_membership_outcome and e.retains_authenticated_evidence and e.group_disbanded_row_only and not(e.synthesizes_member_removal_row)
    }) and
    s.realize_events.indices().exists(i => {
      val e = s.realize_events[i]
      e.input.other_same_account_leaf_remains and e.realized and not(e.presents_removed_from_account) and e.presents_no_longer_active_on_device
    })

  // P-DEP-REMOVED-01. member-departure.md L219-L234, L253-L260: later undecryptable input
  // does not keep an already removed group active and does not itself receive a removal
  // outcome; without authenticated evidence of local leaf removal undecryptable input is
  // a missing-history/repair condition and the group MUST NOT be presented as removed; a
  // removed group copy MUST NOT prepare or publish commits, proposals, or MLS application
  // messages, retain old epoch secrets, or run convergence to resurrect it; later traffic
  // to a removed copy receives the unknown_group pre-convergence category, not a
  // convergence disposition, and rejoining requires discarding old active cryptographic
  // state and processing a fresh valid Welcome.
  val P_DEP_REMOVED_01 = s.removed_events.indices().forall(i => {
    val e = s.removed_events[i]
    val x = e.input
    val removed = x.copy_marked_removed or x.canonical_records_local_removal or x.authenticated_local_removal_evidence
    val forbidden = Set("prepare_commit", "publish_proposal", "publish_commit", "send_application_message", "present_active", "run_convergence", "retain_old_epoch_secret", "rejoin_without_discard")
    and {
      e.removed_condition == removed,
      e.condition == (if (removed) "removed" else if (x.later_bytes_undecryptable) "missing_history_repair" else "active"),
      e.present_removed == removed,
      not(removed) implies not(e.present_removed),
      removed implies not(e.present_active),
      x.later_bytes_undecryptable and removed implies not(e.present_active),
      not(removed) and x.later_bytes_undecryptable implies e.condition == "missing_history_repair",
      removed implies not(e.old_epoch_secrets_retained),
      removed implies not(e.run_convergence_allowed),
      removed implies not(e.later_traffic_convergence_disposition),
      e.action_denied == (removed and forbidden.contains(x.attempted_action)),
      e.action_permitted == not(e.action_denied),
      not(removed) implies e.action_permitted,
      removed and forbidden.contains(x.attempted_action) implies not(e.action_permitted),
      removed and forbidden.contains(x.attempted_action) implies e.action_denied,
      removed and not(forbidden.contains(x.attempted_action)) implies e.action_permitted,
      removed and x.trigger == "later_traffic" implies e.later_traffic_category == "unknown_group",
      removed and x.trigger != "later_traffic" implies e.later_traffic_category != "unknown_group",
      not(removed) implies e.later_traffic_category == "none",
      not(removed) implies not(e.later_traffic_convergence_disposition),
      e.rejoin_requires_discard_and_fresh_welcome
    }
  })

  val NV_P_DEP_REMOVED_01 =
    s.removed_events.indices().exists(i => {
      val e = s.removed_events[i]
      e.removed_condition and not(e.present_active) and e.present_removed and e.action_denied and e.condition == "removed"
    }) and
    s.removed_events.indices().exists(i => {
      val e = s.removed_events[i]
      not(e.removed_condition) and not(e.present_removed) and e.condition == "missing_history_repair"
    }) and
    s.removed_events.indices().exists(i => {
      val e = s.removed_events[i]
      e.removed_condition and e.action_permitted and e.condition == "removed" and e.later_traffic_category == "unknown_group"
    })

  // ---- witnesses ----

  run PropertyWitness_P_DEP_ACCOUNT_01 = init
    .then(attemptAccountCommit(AccountCommitChoices.nth(0)))
    .then(attemptAccountCommit(AccountCommitChoices.nth(2)))
    .then(attemptAccountCommit(AccountCommitChoices.nth(3)))
    .then(attemptReceiveRemove(ReceiverChoices.nth(0)))
    .then(attemptReceiveRemove(ReceiverChoices.nth(1)))
    .expect(P_DEP_ACCOUNT_01 and NV_P_DEP_ACCOUNT_01 and
      s.account_commit_events[0].obligation_satisfied and s.account_commit_events[0].removed_leaves == 2 and
      s.account_commit_events[0].commit_count == 1 and s.account_commit_events[0].removes_admin_entry and
      s.account_commit_events[1].removed_leaves == 3 and s.account_commit_events[1].obligation_satisfied and
      s.account_commit_events[2].removed_leaves == 1 and not(s.account_commit_events[2].partly_removed) and
      s.receiver_events[0].accepted and not(s.receiver_events[0].rejected_because_partial) and
      s.receiver_events[0].classified_as_device_removal and not(s.receiver_events[0].receiver_can_know_intent) and
      s.receiver_events[1].rejected and not(s.receiver_events[1].rejected_because_partial))

  run PropertyWitness_P_DEP_CREATE_01 = init
    .then(attemptCreateSelfRemove(CreateChoices.nth(0)))
    .then(attemptCreateSelfRemove(CreateChoices.nth(1)))
    .then(attemptCreateSelfRemove(CreateChoices.nth(2)))
    .then(attemptCreateSelfRemove(CreateChoices.nth(3)))
    .then(attemptCreateSelfRemove(CreateChoices.nth(4)))
    .then(attemptCreateSelfRemove(CreateChoices.nth(5)))
    .expect(P_DEP_CREATE_01 and NV_P_DEP_CREATE_01 and
      s.create_events[0].created and s.create_events[0].proposal_valid and
      not(s.create_events[1].created) and not(s.create_events[1].proposal_valid) and
      not(s.create_events[1].account_off_admin_list_before_create) and
      s.create_events[2].created and s.create_events[2].account_off_admin_list_before_create and
      not(s.create_events[3].created) and not(s.create_events[3].proposal_valid) and
      not(s.create_events[4].created) and not(s.create_events[4].proposal_valid) and
      not(s.create_events[5].created))

  run PropertyWitness_P_DEP_LEAVE_START_01 = init
    .then(attemptLeaveStart(LeaveChoices.nth(0)))
    .then(attemptLeaveStart(LeaveChoices.nth(1)))
    .then(attemptLeaveStart(LeaveChoices.nth(2)))
    .then(attemptLeaveStart(LeaveChoices.nth(3)))
    .then(attemptLeaveStart(LeaveChoices.nth(4)))
    .expect(P_DEP_LEAVE_START_01 and NV_P_DEP_LEAVE_START_01 and
      s.leave_events[0].accepted_leave and s.leave_events[0].admin_update_valid and not(s.leave_events[0].effective_last_admin) and
      not(s.leave_events[1].accepted_leave) and s.leave_events[1].refused and not(s.leave_events[1].admin_update_valid) and
      s.leave_events[1].effective_last_admin and
      s.leave_events[2].accepted_leave and s.leave_events[2].admin_update_valid and s.leave_events[2].designation_satisfied and
      s.leave_events[3].designation_required and not(s.leave_events[3].designation_satisfied) and not(s.leave_events[3].admin_update_valid) and
      s.leave_events[4].accepted_leave and not(s.leave_events[4].admin_update_valid))

  run PropertyWitness_P_DEP_LEAVING_01 = init
    .then(attemptLeaving(LeavingChoices.nth(0)))
    .then(attemptLeaving(LeavingChoices.nth(1)))
    .then(attemptLeaving(LeavingChoices.nth(2)))
    .then(attemptLeaving(LeavingChoices.nth(3)))
    .then(attemptLeaving(LeavingChoices.nth(4)))
    .then(attemptLeaving(LeavingChoices.nth(5)))
    .then(attemptLeaving(LeavingChoices.nth(6)))
    .then(attemptLeaving(LeavingChoices.nth(7)))
    .then(attemptLeaving(LeavingChoices.nth(8)))
    .then(attemptLeaving(LeavingChoices.nth(9)))
    .then(attemptLeaving(LeavingChoices.nth(10)))
    .then(attemptLeaving(LeavingChoices.nth(11)))
    .then(attemptLeaving(LeavingChoices.nth(12)))
    .then(attemptLeaving(LeavingChoices.nth(13)))
    .then(attemptLeaving(LeavingChoices.nth(14)))
    .then(attemptLeaving(LeavingChoices.nth(15)))
    .then(attemptLeaving(LeavingChoices.nth(16)))
    .then(attemptLeaving(LeavingChoices.nth(17)))
    .expect(P_DEP_LEAVING_01 and NV_P_DEP_LEAVING_01 and
      s.leaving_events[0].sends_step_down and s.leaving_events[0].admin_list_after == Set("admin2") and
      s.leaving_events[0].permitted and
      not(s.leaving_events[1].sends_application_message) and not(s.leaving_events[1].permitted) and
      not(s.leaving_events[2].publishes_fresh) and not(s.leaving_events[2].permitted) and
      s.leaving_events[3].blocked and s.leaving_events[3].transport_retry_allowed and s.leaving_events[3].permitted and
      not(s.leaving_events[4].permitted) and s.leaving_events[4].blocked and
      not(s.leaving_events[5].sends_step_down) and not(s.leaving_events[5].permitted) and
      not(s.leaving_events[6].sends_application_message) and not(s.leaving_events[6].permitted) and
      s.leaving_events[7].retries_existing and not(s.leaving_events[7].publishes_fresh) and s.leaving_events[7].permitted and
      not(s.leaving_events[8].publishes_fresh) and not(s.leaving_events[8].permitted) and not(s.leaving_events[8].generates_fresh_same_epoch) and
      s.leaving_events[9].permitted and s.leaving_events[9].publishes_fresh and
      not(s.leaving_events[10].permitted) and not(s.leaving_events[10].publishes_fresh) and
      not(s.leaving_events[11].permitted) and not(s.leaving_events[11].retries_existing) and
      not(s.leaving_events[12].permitted) and not(s.leaving_events[12].counts_other_epoch_as_current) and
      s.leaving_events[13].transport_retry_allowed and s.leaving_events[13].permitted and
      not(s.leaving_events[14].sends_other_commit) and not(s.leaving_events[14].permitted) and
      not(s.leaving_events[15].sends_other_proposal) and not(s.leaving_events[15].permitted) and
      s.leaving_events[16].permitted and
      not(s.leaving_events[17].permitted) and not(s.leaving_events[17].retries_existing))

  run PropertyWitness_P_DEP_ADMIN_01 = init
    .then(attemptLeaving(LeavingChoices.nth(0)))
    .then(attemptLeaving(LeavingChoices.nth(3)))
    .then(attemptLeaving(LeavingChoices.nth(4)))
    .then(attemptLeaving(LeavingChoices.nth(5)))
    .expect(P_DEP_ADMIN_01 and NV_P_DEP_ADMIN_01 and
      s.leaving_events[0].sends_step_down and s.leaving_events[0].admin_update_possible and
      s.leaving_events[0].admin_list_after == Set("admin2") and s.leaving_events[0].selfremove_would_be_valid == false and
      s.leaving_events[1].blocked and s.leaving_events[1].transport_retry_allowed and
      not(s.leaving_events[1].admin_update_possible) and not(s.leaving_events[1].permitted) == false and
      s.leaving_events[2].blocked and not(s.leaving_events[2].publishes_fresh) and
      not(s.leaving_events[2].admin_update_possible) and not(s.leaving_events[2].permitted) and
      s.leaving_events[3].blocked and not(s.leaving_events[3].sends_step_down) and not(s.leaving_events[3].permitted))

  run PropertyWitness_P_DEP_CANCEL_01 = init
    .then(attemptCancel(CancelChoices.nth(0)))
    .then(attemptCancel(CancelChoices.nth(1)))
    .then(attemptCancel(CancelChoices.nth(2)))
    .then(attemptCancel(CancelChoices.nth(3)))
    .then(attemptCancel(CancelChoices.nth(4)))
    .then(attemptCancel(CancelChoices.nth(5)))
    .then(attemptCancel(CancelChoices.nth(6)))
    .expect(P_DEP_CANCEL_01 and NV_P_DEP_CANCEL_01 and
      s.cancel_events[0].cancel_permitted and s.cancel_events[0].clears_leave_request and
      s.cancel_events[0].ends_leaving and not(s.cancel_events[0].leave_continues) and
      s.cancel_events[0].reason == "cancelled" and s.cancel_events[0].selfremove_invalid_in_state and
      not(s.cancel_events[0].admin_update_possible) and not(s.cancel_events[0].withdraws_published_proposals) and
      not(s.cancel_events[0].withdraws_published_commits) and not(s.cancel_events[0].changes_invitation_decision) and
      s.cancel_events[1].cancel_refused and s.cancel_events[1].reason == "lifecycle_not_stable" and
      s.cancel_events[2].cancel_refused and s.cancel_events[2].reason == "convergence_not_settled" and
      s.cancel_events[3].cancel_refused and s.cancel_events[3].reason == "not_last_active_admin" and
      s.cancel_events[4].cancel_refused and s.cancel_events[4].reason == "not_blocked" and
      s.cancel_events[5].cancel_refused and s.cancel_events[5].reason == "not_blocked" and
      not(s.cancel_events[6].cancel_permitted) and not(s.cancel_events[6].cancel_refused) and
      s.cancel_events[6].leave_continues and s.cancel_events[6].reason == "no_cancel_attempt")

  run PropertyWitness_P_DEP_COMMIT_SCHED_01 = init
    .then(attemptSchedule(ScheduleChoices.nth(0)))
    .then(attemptSchedule(ScheduleChoices.nth(1)))
    .then(attemptSchedule(ScheduleChoices.nth(2)))
    .then(attemptSchedule(ScheduleChoices.nth(3)))
    .then(attemptSchedule(ScheduleChoices.nth(4)))
    .expect(P_DEP_COMMIT_SCHED_01 and NV_P_DEP_COMMIT_SCHED_01 and
      s.schedule_events[0].scheduled and s.schedule_events[0].scheduled_after_jitter and
      s.schedule_events[0].recheck_performed and s.schedule_events[0].prepared_commit and
      s.schedule_events[0].commit_is_selfremove_only and
      s.schedule_events[1].waits_for_lifecycle and not(s.schedule_events[1].scheduled) and
      s.schedule_events[1].recheck_performed and not(s.schedule_events[1].prepared_commit) and
      s.schedule_events[2].scheduled and s.schedule_events[2].recheck_performed and not(s.schedule_events[2].prepared_commit) and
      not(s.schedule_events[3].scheduled) and not(s.schedule_events[3].recheck_performed) and
      s.schedule_events[4].waits_for_lifecycle and s.schedule_events[4].recheck_performed and
      not(s.schedule_events[4].prepared_commit))

  run PropertyWitness_P_DEP_JITTER_01 = init
    .then(attemptJitter(JitterChoices.nth(0)))
    .then(attemptJitter(JitterChoices.nth(1)))
    .then(attemptJitter(JitterChoices.nth(2)))
    .expect(P_DEP_JITTER_01 and NV_P_DEP_JITTER_01 and
      s.jitter_events[0].scoring == 5 and s.jitter_events[0].ordering == 2 and
      s.jitter_events[0].identity == 101 and s.jitter_events[0].duplicate == 0 and
      s.jitter_events[0].validation and s.jitter_events[0].scheduling_jitter == 37 and
      s.jitter_events[1].scoring == 5 and s.jitter_events[1].scheduling_jitter == 0 and
      s.jitter_events[2].scoring == 1 and s.jitter_events[2].ordering == 9 and
      s.jitter_events[2].identity == 55 and s.jitter_events[2].duplicate == 1 and
      not(s.jitter_events[2].validation) and s.jitter_events[2].scheduling_jitter == 900)

  run PropertyWitness_P_DEP_PUBLISH_FAIL_01 = init
    .then(attemptPublishOutcome(PublishChoices.nth(0)))
    .then(attemptPublishOutcome(PublishChoices.nth(1)))
    .then(attemptPublishOutcome(PublishChoices.nth(2)))
    .then(attemptPublishOutcome(PublishChoices.nth(3)))
    .expect(P_DEP_PUBLISH_FAIL_01 and NV_P_DEP_PUBLISH_FAIL_01 and
      not(s.publish_events[0].pending_present_after) and not(s.publish_events[0].applied) and
      s.publish_events[0].selfremove_available and
      not(s.publish_events[1].pending_present_after) and not(s.publish_events[1].selfremove_available) and
      not(s.publish_events[2].pending_present_after) and not(s.publish_events[2].selfremove_available) and
      s.publish_events[3].pending_present_after and s.publish_events[3].applied and
      not(s.publish_events[3].selfremove_available))

  run PropertyWitness_P_DEP_AUTH_COMMIT_01 = init
    .then(attemptAuthorizeCommit(AuthorizeChoices.nth(0)))
    .then(attemptAuthorizeCommit(AuthorizeChoices.nth(1)))
    .then(attemptAuthorizeCommit(AuthorizeChoices.nth(2)))
    .then(attemptAuthorizeCommit(AuthorizeChoices.nth(3)))
    .then(attemptAuthorizeCommit(AuthorizeChoices.nth(4)))
    .then(attemptAuthorizeCommit(AuthorizeChoices.nth(5)))
    .expect(P_DEP_AUTH_COMMIT_01 and NV_P_DEP_AUTH_COMMIT_01 and
      s.authorize_events[0].may_commit and s.authorize_events[0].commits_retained_selfremove and
      not(s.authorize_events[0].elects_deterministic_committer) and
      s.authorize_events[1].may_commit and s.authorize_events[1].commits_retained_selfremove and
      not(s.authorize_events[2].may_commit) and not(s.authorize_events[3].may_commit) and
      not(s.authorize_events[4].may_commit) and not(s.authorize_events[5].may_commit))

  run PropertyWitness_P_DEP_RETAIN_01 = init
    .then(attemptRetain(RetainChoices.nth(0)))
    .then(attemptRetain(RetainChoices.nth(1)))
    .then(attemptRetain(RetainChoices.nth(2)))
    .then(attemptRetain(RetainChoices.nth(3)))
    .then(attemptRetain(RetainChoices.nth(4)))
    .expect(P_DEP_RETAIN_01 and NV_P_DEP_RETAIN_01 and
      s.retain_events[0].distinct_count == 2 and s.retain_events[0].retained_count == 2 and
      s.retain_events[0].all_distinct_retained and s.retain_events[0].byte_identical_deduplicated and
      s.retain_events[1].distinct_count == 2 and s.retain_events[1].retained_count == 2 and
      s.retain_events[1].all_distinct_retained and s.retain_events[1].byte_identical_deduplicated and
      s.retain_events[2].distinct_count == 3 and s.retain_events[2].retained_count == 3 and
      s.retain_events[3].retained_count == 0 and s.retain_events[4].retained_count == 0)

  run PropertyWitness_P_DEP_RELEASE_01 = init
    .then(attemptRelease(ReleaseChoices.nth(0)))
    .then(attemptRelease(ReleaseChoices.nth(1)))
    .then(attemptRelease(ReleaseChoices.nth(2)))
    .then(attemptRelease(ReleaseChoices.nth(3)))
    .then(attemptRelease(ReleaseChoices.nth(4)))
    .then(attemptRelease(ReleaseChoices.nth(5)))
    .expect(P_DEP_RELEASE_01 and NV_P_DEP_RELEASE_01 and
      s.release_events[0].grounds and s.release_events[0].release_permitted and
      s.release_events[0].released_count == 3 and s.release_events[0].retained_count == 0 and
      s.release_events[1].released_count == 2 and s.release_events[1].retained_count == 0 and
      s.release_events[2].released_count == 2 and s.release_events[2].retained_count == 0 and
      not(s.release_events[3].grounds) and s.release_events[3].release_refused and
      s.release_events[3].released_count == 0 and s.release_events[3].retained_count == 3 and
      s.release_events[3].any_retained_alternative_processable and
      not(s.release_events[3].non_selected_stale) and
      not(s.release_events[4].grounds) and not(s.release_events[4].release_refused) and
      s.release_events[4].released_count == 0 and s.release_events[4].retained_count == 2 and
      s.release_events[5].grounds and not(s.release_events[5].release_refused) and
      s.release_events[5].released_count == 0 and s.release_events[5].retained_count == 1)

  run PropertyWitness_P_DEP_SELECT_01 = init
    .then(attemptSelect(SelectChoices.nth(0)))
    .then(attemptSelect(SelectChoices.nth(1)))
    .then(attemptSelect(SelectChoices.nth(2)))
    .then(attemptSelect(SelectChoices.nth(3)))
    .then(attemptSelect(SelectChoices.nth(4)))
    .expect(P_DEP_SELECT_01 and NV_P_DEP_SELECT_01 and
      s.select_events[0].selected_digest == 2 and s.select_events[0].considered_count == 3 and
      s.select_events[1].selected_digest == 2 and s.select_events[1].considered_count == 3 and
      s.select_events[0].selected_digest == s.select_events[1].selected_digest and
      s.select_events[2].selected_digest == 8 and s.select_events[2].considered_count == 2 and
      s.select_events[3].selected_digest == -1 and s.select_events[3].considered_count == 0 and
      s.select_events[4].selected_digest == 3 and s.select_events[4].considered_count == 2 and
      not(s.select_events[0].arrival_order_used) and not(s.select_events[0].non_selected_stale) and
      s.select_events[0].non_selected_processable)

  run PropertyWitness_P_DEP_VALIDATE_01 = init
    .then(attemptValidate(ValidateChoices.nth(0)))
    .then(attemptValidate(ValidateChoices.nth(1)))
    .then(attemptValidate(ValidateChoices.nth(2)))
    .then(attemptValidate(ValidateChoices.nth(3)))
    .then(attemptValidate(ValidateChoices.nth(4)))
    .then(attemptValidate(ValidateChoices.nth(5)))
    .then(attemptValidate(ValidateChoices.nth(6)))
    .then(attemptValidate(ValidateChoices.nth(7)))
    .then(attemptValidate(ValidateChoices.nth(8)))
    .then(attemptValidate(ValidateChoices.nth(9)))
    .then(attemptValidate(ValidateChoices.nth(10)))
    .expect(P_DEP_VALIDATE_01 and NV_P_DEP_VALIDATE_01 and
      s.validate_events[0].valid and not(s.validate_events[0].invalid_whole_due_one_invalid) and
      s.validate_events[1].input.selfremove_ref_count == 0 and not(s.validate_events[1].valid) and
      s.validate_events[2].input.other_proposal_type_present and not(s.validate_events[2].valid) and
      not(s.validate_events[3].input.targets_authenticated_sender) and not(s.validate_events[3].valid) and
      s.validate_events[4].input.sender_active_admin_source_epoch and not(s.validate_events[4].valid) and
      s.validate_events[5].input.committer_is_sender_and_target and not(s.validate_events[5].valid) and
      not(s.validate_events[6].input.committer_is_current_member) and not(s.validate_events[6].valid) and
      not(s.validate_events[7].input.normal_mls_valid) and not(s.validate_events[7].valid) and
      not(s.validate_events[8].input.convergence_checks_pass) and not(s.validate_events[8].valid) and
      s.validate_events[9].input.invalid_individual_proposals == 1 and not(s.validate_events[9].valid) and
      s.validate_events[9].invalid_whole_due_one_invalid and
      not(s.validate_events[10].input.references_retained_valid_proposals) and not(s.validate_events[10].valid))

  run PropertyWitness_P_DEP_DEVICE_01 = init
    .then(attemptDevice(DeviceChoices.nth(0)))
    .then(attemptDevice(DeviceChoices.nth(1)))
    .then(attemptDevice(DeviceChoices.nth(2)))
    .then(attemptDevice(DeviceChoices.nth(3)))
    .then(attemptDevice(DeviceChoices.nth(4)))
    .then(attemptDevice(DeviceChoices.nth(5)))
    .then(attemptDevice(DeviceChoices.nth(6)))
    .then(attemptDevice(DeviceChoices.nth(7)))
    .then(attemptDevice(DeviceChoices.nth(8)))
    .then(attemptDevice(DeviceChoices.nth(9)))
    .expect(P_DEP_DEVICE_01 and NV_P_DEP_DEVICE_01 and
      s.device_events[0].remove_by_other_device_permitted and s.device_events[0].chosen_path_permitted and
      s.device_events[0].ends_in_removed_condition and not(s.device_events[0].admin_coupling_triggered) and
      s.device_events[0].admin_entry_kept and
      s.device_events[1].remove_by_other_device_permitted and s.device_events[1].chosen_path_permitted and
      s.device_events[1].input.sender_is_active_admin and
      not(s.device_events[2].remove_by_other_device_permitted) and
      not(s.device_events[3].remove_by_other_device_permitted) and
      not(s.device_events[4].remove_by_other_device_permitted) and
      not(s.device_events[5].remove_by_other_device_permitted) and
      s.device_events[6].selfremove_alternative_permitted and s.device_events[6].chosen_path_permitted and
      s.device_events[6].ends_in_removed_condition and
      not(s.device_events[7].selfremove_alternative_permitted) and not(s.device_events[7].chosen_path_permitted) and
      not(s.device_events[8].chosen_path_permitted) and not(s.device_events[9].chosen_path_permitted))

  run PropertyWitness_P_DEP_REALIZE_01 = init
    .then(attemptRealize(RealizeChoices.nth(0)))
    .then(attemptRealize(RealizeChoices.nth(1)))
    .then(attemptRealize(RealizeChoices.nth(2)))
    .then(attemptRealize(RealizeChoices.nth(3)))
    .then(attemptRealize(RealizeChoices.nth(4)))
    .then(attemptRealize(RealizeChoices.nth(5)))
    .then(attemptRealize(RealizeChoices.nth(6)))
    .expect(P_DEP_REALIZE_01 and NV_P_DEP_REALIZE_01 and
      s.realize_events[0].realization_required and s.realize_events[0].realized and
      s.realize_events[0].emits_self_removed_notification and s.realize_events[0].marks_copy_removed and
      s.realize_events[0].records_membership_outcome and s.realize_events[0].retains_authenticated_evidence and
      s.realize_events[1].input.recorded_without_application_observing_notification and
      s.realize_events[1].realized and s.realize_events[1].emits_self_removed_notification and
      s.realize_events[1].marks_copy_removed and
      s.realize_events[2].input.disband and s.realize_events[2].realized and
      s.realize_events[2].records_membership_outcome and s.realize_events[2].retains_authenticated_evidence and
      s.realize_events[2].emits_self_removed_notification and
      not(s.realize_events[2].synthesizes_member_removal_row) and s.realize_events[2].group_disbanded_row_only and
      s.realize_events[2].duplicate_row_suppressed_without_discarding_outcome and
      s.realize_events[3].input.disband and s.realize_events[3].group_disbanded_row_only and
      not(s.realize_events[3].synthesizes_member_removal_row) and
      s.realize_events[4].input.other_same_account_leaf_remains and s.realize_events[4].realized and
      not(s.realize_events[4].presents_removed_from_account) and
      s.realize_events[4].presents_no_longer_active_on_device and
      not(s.realize_events[4].synthesizes_member_removal_row) and
      s.realize_events[5].input.copy_marked_removed and not(s.realize_events[5].realization_required) and
      not(s.realize_events[5].realized) and not(s.realize_events[5].marks_copy_removed) and
      not(s.realize_events[6].realization_required) and not(s.realize_events[6].realized))

  run PropertyWitness_P_DEP_REMOVED_01 = init
    .then(attemptRemoved(RemovedChoices.nth(0)))
    .then(attemptRemoved(RemovedChoices.nth(1)))
    .then(attemptRemoved(RemovedChoices.nth(2)))
    .then(attemptRemoved(RemovedChoices.nth(3)))
    .then(attemptRemoved(RemovedChoices.nth(4)))
    .then(attemptRemoved(RemovedChoices.nth(5)))
    .then(attemptRemoved(RemovedChoices.nth(6)))
    .then(attemptRemoved(RemovedChoices.nth(7)))
    .then(attemptRemoved(RemovedChoices.nth(8)))
    .then(attemptRemoved(RemovedChoices.nth(9)))
    .then(attemptRemoved(RemovedChoices.nth(10)))
    .then(attemptRemoved(RemovedChoices.nth(11)))
    .then(attemptRemoved(RemovedChoices.nth(12)))
    .then(attemptRemoved(RemovedChoices.nth(13)))
    .expect(P_DEP_REMOVED_01 and NV_P_DEP_REMOVED_01 and
      s.removed_events[0].removed_condition and not(s.removed_events[0].present_active) and
      s.removed_events[0].present_removed and s.removed_events[0].action_denied and
      s.removed_events[0].later_traffic_category == "unknown_group" and
      not(s.removed_events[0].later_traffic_convergence_disposition) and
      s.removed_events[1].action_denied and not(s.removed_events[1].action_permitted) and
      s.removed_events[2].action_denied and s.removed_events[3].action_denied and
      s.removed_events[4].action_denied and s.removed_events[5].action_denied and
      not(s.removed_events[5].run_convergence_allowed) and
      s.removed_events[6].action_denied and not(s.removed_events[6].old_epoch_secrets_retained) and
      s.removed_events[7].action_denied and s.removed_events[7].rejoin_requires_discard_and_fresh_welcome and
      s.removed_events[8].action_permitted and s.removed_events[9].action_permitted and
      s.removed_events[10].action_permitted and s.removed_events[10].later_traffic_category == "unknown_group" and
      not(s.removed_events[11].removed_condition) and not(s.removed_events[11].present_removed) and
      s.removed_events[11].condition == "missing_history_repair" and
      not(s.removed_events[12].removed_condition) and s.removed_events[12].present_removed == false and
      s.removed_events[12].condition == "active" and
      s.removed_events[13].action_permitted)
}
