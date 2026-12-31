--------------------------- MODULE member_departure ---------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => { digest: Int, epoch: Int, leaf: Str });
*)
ProposalP1 == [leaf |-> "leaf1", epoch |-> 4, digest |-> 100]

(*
  @type: (() => { digest: Int, epoch: Int, leaf: Str });
*)
ProposalP2 == [leaf |-> "leaf1", epoch |-> 4, digest |-> 200]

(*
  @type: (() => { digest: Int, epoch: Int, leaf: Str });
*)
ProposalP3 == [leaf |-> "leaf1", epoch |-> 4, digest |-> 300]

(*
  @type: (() => Str);
*)
LocalAccount == "me"

(*
  @type: ((Seq({ digest: Int, epoch: Int, leaf: Str })) => Seq({ digest: Int, epoch: Int, leaf: Str }));
*)
distinctProposals(ps_1025) ==
  (LET (*
    @type: ((Seq({ digest: Int, epoch: Int, leaf: Str }), Int) => Seq({ digest: Int, epoch: Int, leaf: Str }));
  *)
  __QUINT_LAMBDA0(acc_1023, i_1023) ==
    IF \E j_1014 \in LET (*
      @type: (() => Set(Int));
    *)
    __quint_var1 == DOMAIN acc_1023
    IN
    IF __quint_var1 = {}
    THEN {}
    ELSE (__quint_var1 \union {0}) \ {(Len(acc_1023))}:
      (acc_1023[(j_1014 + 1)]["leaf"] = ps_1025[(i_1023 + 1)]["leaf"]
          /\ acc_1023[(j_1014 + 1)]["epoch"] = ps_1025[(i_1023 + 1)]["epoch"])
        /\ acc_1023[(j_1014 + 1)]["digest"] = ps_1025[(i_1023 + 1)]["digest"]
    THEN acc_1023
    ELSE Append(acc_1023, ps_1025[(i_1023 + 1)])
  IN
  LET (*@type: (() => Set(Int)); *) __quint_var0 == DOMAIN ps_1025 IN
  ApaFoldSet(__QUINT_LAMBDA0, <<>>, (IF __quint_var0 = {}
  THEN {}
  ELSE (__quint_var0 \union {0}) \ {(Len(ps_1025))})))

(*
  @type: (({ alternatives_count: Int, one_accepted_selected_branch: Bool, ordinary_mls_release_rule: Bool, release_attempted: Bool, source_epoch_outside_horizon_no_ref: Bool }) => Bool);
*)
releaseGrounds(x_1110) ==
  (x_1110["one_accepted_selected_branch"]
      \/ x_1110["source_epoch_outside_horizon_no_ref"])
    \/ x_1110["ordinary_mls_release_rule"]

(*
  @type: (({ alternatives_count: Int, one_accepted_selected_branch: Bool, ordinary_mls_release_rule: Bool, release_attempted: Bool, source_epoch_outside_horizon_no_ref: Bool }) => Bool);
*)
releaseMakesNonSelectedStale(x_1162) == FALSE

(*
  @type: (({ alternatives_count: Int, one_accepted_selected_branch: Bool, ordinary_mls_release_rule: Bool, release_attempted: Bool, source_epoch_outside_horizon_no_ref: Bool }) => Bool);
*)
releaseRetainedProcessable(x_1168) == TRUE

(*
  @type: ((Seq({ digest: Int, epoch: Int, leaf: Str }), Set(Int)) => Seq({ digest: Int, epoch: Int, leaf: Str }));
*)
eligibleProposals(arrival_1199, consumed_1199) ==
  (LET (*
    @type: ((Seq({ digest: Int, epoch: Int, leaf: Str }), Int) => Seq({ digest: Int, epoch: Int, leaf: Str }));
  *)
  __QUINT_LAMBDA1(acc_1197, i_1197) ==
    IF arrival_1199[(i_1197 + 1)]["digest"] \in consumed_1199
    THEN acc_1197
    ELSE Append(acc_1197, arrival_1199[(i_1197 + 1)])
  IN
  LET (*@type: (() => Set(Int)); *) __quint_var2 == DOMAIN arrival_1199 IN
  ApaFoldSet(__QUINT_LAMBDA1, <<>>, (IF __quint_var2 = {}
  THEN {}
  ELSE (__quint_var2 \union {0}) \ {(Len(arrival_1199))})))

(*
  @type: (({ committer_is_current_member: Bool, committer_is_sender_and_target: Bool, convergence_checks_pass: Bool, invalid_individual_proposals: Int, normal_mls_valid: Bool, other_proposal_type_present: Bool, references_retained_valid_proposals: Bool, selfremove_ref_count: Int, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }) => Bool);
*)
validationValid(x_1310) ==
  ((((((((x_1310["selfremove_ref_count"] > 0
                    /\ ~(x_1310["other_proposal_type_present"]))
                  /\ x_1310["targets_authenticated_sender"])
                /\ ~(x_1310["sender_active_admin_source_epoch"]))
              /\ ~(x_1310["committer_is_sender_and_target"]))
            /\ x_1310["committer_is_current_member"])
          /\ x_1310["normal_mls_valid"])
        /\ x_1310["convergence_checks_pass"])
      /\ x_1310["invalid_individual_proposals"] = 0)
    /\ x_1310["references_retained_valid_proposals"]

(*
  @type: (({ committer_is_current_member: Bool, committer_is_sender_and_target: Bool, convergence_checks_pass: Bool, invalid_individual_proposals: Int, normal_mls_valid: Bool, other_proposal_type_present: Bool, references_retained_valid_proposals: Bool, selfremove_ref_count: Int, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }) => Bool);
*)
validationInvalidWhole(x_1320) == x_1320["invalid_individual_proposals"] > 0

(*
  @type: (({ account_has_other_leaf_after: Bool, departing_choice: Str, group_requires_account_devices: Bool, sender_account: Str, sender_current_leaf: Bool, sender_is_active_admin: Bool, target_account: Str, target_current_leaf: Bool, target_is_sender_leaf: Bool }) => Bool);
*)
deviceRemovePermitted(x_1353) ==
  ((((x_1353["group_requires_account_devices"] /\ x_1353["sender_current_leaf"])
          /\ x_1353["sender_account"] = x_1353["target_account"])
        /\ x_1353["target_current_leaf"])
      /\ ~(x_1353["target_is_sender_leaf"]))
    /\ x_1353["account_has_other_leaf_after"]

(*
  @type: (({ account_has_other_leaf_after: Bool, departing_choice: Str, group_requires_account_devices: Bool, sender_account: Str, sender_current_leaf: Bool, sender_is_active_admin: Bool, target_account: Str, target_current_leaf: Bool, target_is_sender_leaf: Bool }) => Bool);
*)
deviceSelfRemovePermitted(x_1366) ==
  x_1366["sender_current_leaf"] /\ ~(x_1366["sender_is_active_admin"])

(*
  @type: (({ account_has_other_leaf_after: Bool, departing_choice: Str, group_requires_account_devices: Bool, sender_account: Str, sender_current_leaf: Bool, sender_is_active_admin: Bool, target_account: Str, target_current_leaf: Bool, target_is_sender_leaf: Bool }) => Bool);
*)
deviceAdminCouplingTriggered(x_1387) == FALSE

(*
  @type: (({ account_has_other_leaf_after: Bool, departing_choice: Str, group_requires_account_devices: Bool, sender_account: Str, sender_current_leaf: Bool, sender_is_active_admin: Bool, target_account: Str, target_current_leaf: Bool, target_is_sender_leaf: Bool }) => Bool);
*)
deviceAdminEntryKept(x_1393) == TRUE

(*
  @type: (({ account_has_other_leaf_after: Bool, departing_choice: Str, group_requires_account_devices: Bool, sender_account: Str, sender_current_leaf: Bool, sender_is_active_admin: Bool, target_account: Str, target_current_leaf: Bool, target_is_sender_leaf: Bool }) => Bool);
*)
deviceEndsInRemovedCondition(x_1399) == TRUE

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
realizeRequired(x_1412) ==
  x_1412["canonical_records_local_removal"] /\ ~(x_1412["copy_marked_removed"])

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Bool);
*)
removedCondition(x_1539) ==
  (x_1539["copy_marked_removed"] \/ x_1539["canonical_records_local_removal"])
    \/ x_1539["authenticated_local_removal_evidence"]

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Bool);
*)
removedEvidencePresent(x_1555) ==
  (x_1555["copy_marked_removed"] \/ x_1555["canonical_records_local_removal"])
    \/ x_1555["authenticated_local_removal_evidence"]

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Bool);
*)
removedLaterConvergenceDisposition(x_1667) == FALSE

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Bool);
*)
removedOldSecretsRetained(x_1681) == FALSE

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Bool);
*)
removedRejoinRequiresFresh(x_1687) == TRUE

(*
  @type: (() => Seq({ account_is_admin: Bool, current_leaves: Int, removes_account: Bool }));
*)
AccountCommitChoices ==
  <<
    [removes_account |-> TRUE, current_leaves |-> 2, account_is_admin |-> TRUE],
    [removes_account |-> TRUE, current_leaves |-> 2, account_is_admin |-> FALSE],
    [removes_account |-> TRUE, current_leaves |-> 3, account_is_admin |-> TRUE],
    [removes_account |-> FALSE, current_leaves |-> 2, account_is_admin |-> TRUE]
  >>

(*
  @type: (() => Seq({ normal_mls_valid: Bool, removes_only_some_leaves: Bool }));
*)
ReceiverChoices ==
  <<
    [removes_only_some_leaves |-> TRUE, normal_mls_valid |-> TRUE], [removes_only_some_leaves |->
        TRUE,
      normal_mls_valid |-> FALSE], [removes_only_some_leaves |-> FALSE,
      normal_mls_valid |-> TRUE], [removes_only_some_leaves |-> FALSE,
      normal_mls_valid |-> FALSE]
  >>

(*
  @type: (() => Seq({ current_member: Bool, departing_admin: Bool, on_admin_list_canonical: Bool, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }));
*)
CreateChoices ==
  <<
    [current_member |-> TRUE,
      departing_admin |-> FALSE,
      on_admin_list_canonical |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE], [current_member |-> TRUE,
      departing_admin |-> TRUE,
      on_admin_list_canonical |-> TRUE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> TRUE], [current_member |-> TRUE,
      departing_admin |-> TRUE,
      on_admin_list_canonical |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE], [current_member |-> TRUE,
      departing_admin |-> FALSE,
      on_admin_list_canonical |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> TRUE], [current_member |-> TRUE,
      departing_admin |-> FALSE,
      on_admin_list_canonical |-> FALSE,
      targets_authenticated_sender |-> FALSE,
      sender_active_admin_source_epoch |-> FALSE], [current_member |-> FALSE,
      departing_admin |-> FALSE,
      on_admin_list_canonical |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE]
  >>

(*
  @type: (() => Seq({ accepts_leave_request: Bool, another_active_admin_remains: Bool, attempts_remove_admin_account: Bool, canonical_last_active_admin: Bool, designated_another_before_accept: Bool }));
*)
LeaveChoices ==
  <<
    [canonical_last_active_admin |-> FALSE,
      designated_another_before_accept |-> FALSE,
      another_active_admin_remains |-> TRUE,
      attempts_remove_admin_account |-> TRUE,
      accepts_leave_request |-> TRUE], [canonical_last_active_admin |-> TRUE,
      designated_another_before_accept |-> FALSE,
      another_active_admin_remains |-> FALSE,
      attempts_remove_admin_account |-> TRUE,
      accepts_leave_request |-> TRUE], [canonical_last_active_admin |-> TRUE,
      designated_another_before_accept |-> TRUE,
      another_active_admin_remains |-> TRUE,
      attempts_remove_admin_account |-> TRUE,
      accepts_leave_request |-> TRUE], [canonical_last_active_admin |-> TRUE,
      designated_another_before_accept |-> FALSE,
      another_active_admin_remains |-> FALSE,
      attempts_remove_admin_account |-> TRUE,
      accepts_leave_request |-> FALSE], [canonical_last_active_admin |-> FALSE,
      designated_another_before_accept |-> FALSE,
      another_active_admin_remains |-> TRUE,
      attempts_remove_admin_account |-> FALSE,
      accepts_leave_request |-> TRUE]
  >>

(*
  @type: (() => Seq({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }));
*)
LeavingChoices ==
  <<
    [active_admin |-> TRUE,
      another_active_admin_remains |-> TRUE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> { "me", "admin2" },
      attempted_action |-> "step_down"], [active_admin |-> TRUE,
      another_active_admin_remains |-> TRUE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> { "me", "admin2" },
      attempted_action |-> "application_message"], [active_admin |-> TRUE,
      another_active_admin_remains |-> TRUE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> { "me", "admin2" },
      attempted_action |-> "selfremove_fresh"], [active_admin |-> TRUE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> TRUE,
      admin_list_before |-> {"me"},
      attempted_action |-> "transport_retry_other_epoch"], [active_admin |->
        TRUE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> TRUE,
      admin_list_before |-> {"me"},
      attempted_action |-> "selfremove_fresh"], [active_admin |-> TRUE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> TRUE,
      admin_list_before |-> {"me"},
      attempted_action |-> "step_down"], [active_admin |-> TRUE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> {"me"},
      attempted_action |-> "application_message"], [active_admin |-> FALSE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> TRUE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> {"admin2"},
      attempted_action |-> "selfremove_retry_current"], [active_admin |-> FALSE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> TRUE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> {"admin2"},
      attempted_action |-> "selfremove_fresh"], [active_admin |-> FALSE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> TRUE,
      admin_list_before |-> {"admin2"},
      attempted_action |-> "selfremove_fresh"], [active_admin |-> FALSE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> FALSE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> TRUE,
      admin_list_before |-> {"admin2"},
      attempted_action |-> "selfremove_fresh"], [active_admin |-> FALSE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> {"admin2"},
      attempted_action |-> "selfremove_retry_current"], [active_admin |-> FALSE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> TRUE,
      admin_list_before |-> {"admin2"},
      attempted_action |-> "selfremove_retry_other"], [active_admin |-> FALSE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> TRUE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> {"admin2"},
      attempted_action |-> "transport_retry_current"], [active_admin |-> FALSE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> TRUE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> {"admin2"},
      attempted_action |-> "other_commit"], [active_admin |-> FALSE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> TRUE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> {"admin2"},
      attempted_action |-> "other_proposal"], [active_admin |-> FALSE,
      another_active_admin_remains |-> FALSE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> FALSE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> {"admin2"},
      attempted_action |-> "wait"], [active_admin |-> TRUE,
      another_active_admin_remains |-> TRUE,
      local_commits_allowed |-> TRUE,
      generated_current_epoch |-> TRUE,
      generated_other_epoch |-> FALSE,
      admin_list_before |-> { "me", "admin2" },
      attempted_action |-> "selfremove_retry_current"]
  >>

(*
  @type: (() => Seq({ consumed_before_prepare: Bool, jitter_ms: Int, lifecycle_permits: Bool, valid_peer_selfremove: Bool }));
*)
ScheduleChoices ==
  <<
    [valid_peer_selfremove |-> TRUE,
      jitter_ms |-> 50,
      lifecycle_permits |-> TRUE,
      consumed_before_prepare |-> FALSE], [valid_peer_selfremove |-> TRUE,
      jitter_ms |-> 200,
      lifecycle_permits |-> FALSE,
      consumed_before_prepare |-> FALSE], [valid_peer_selfremove |-> TRUE,
      jitter_ms |-> 100,
      lifecycle_permits |-> TRUE,
      consumed_before_prepare |-> TRUE], [valid_peer_selfremove |-> FALSE,
      jitter_ms |-> 0,
      lifecycle_permits |-> TRUE,
      consumed_before_prepare |-> FALSE], [valid_peer_selfremove |-> TRUE,
      jitter_ms |-> 75,
      lifecycle_permits |-> FALSE,
      consumed_before_prepare |-> TRUE]
  >>

(*
  @type: (() => Seq({ base_duplicate: Int, base_identity: Int, base_order: Int, base_score: Int, base_validation: Bool, jitter_ms: Int }));
*)
JitterChoices ==
  <<
    [jitter_ms |-> 37,
      base_score |-> 5,
      base_order |-> 2,
      base_identity |-> 101,
      base_duplicate |-> 0,
      base_validation |-> TRUE], [jitter_ms |-> 0,
      base_score |-> 5,
      base_order |-> 2,
      base_identity |-> 101,
      base_duplicate |-> 0,
      base_validation |-> TRUE], [jitter_ms |-> 900,
      base_score |-> 1,
      base_order |-> 9,
      base_identity |-> 55,
      base_duplicate |-> 1,
      base_validation |-> FALSE]
  >>

(*
  @type: (() => Seq({ pending_present: Bool, publish_succeeded: Bool, selfremove_consumed: Bool, selfremove_valid: Bool }));
*)
PublishChoices ==
  <<
    [publish_succeeded |-> FALSE,
      pending_present |-> TRUE,
      selfremove_valid |-> TRUE,
      selfremove_consumed |-> FALSE], [publish_succeeded |-> FALSE,
      pending_present |-> TRUE,
      selfremove_valid |-> TRUE,
      selfremove_consumed |-> TRUE], [publish_succeeded |-> FALSE,
      pending_present |-> TRUE,
      selfremove_valid |-> FALSE,
      selfremove_consumed |-> FALSE], [publish_succeeded |-> TRUE,
      pending_present |-> TRUE,
      selfremove_valid |-> TRUE,
      selfremove_consumed |-> FALSE]
  >>

(*
  @type: (() => Seq({ account_authorized_parent: Bool, committer_account: Str, complete_state_invariants_hold: Bool, remaining_member: Bool, sender_is_leaving_member_committing_own: Bool }));
*)
AuthorizeChoices ==
  <<
    [committer_account |-> "A",
      remaining_member |-> TRUE,
      account_authorized_parent |-> TRUE,
      sender_is_leaving_member_committing_own |-> FALSE,
      complete_state_invariants_hold |-> TRUE], [committer_account |-> "B",
      remaining_member |-> TRUE,
      account_authorized_parent |-> TRUE,
      sender_is_leaving_member_committing_own |-> FALSE,
      complete_state_invariants_hold |-> TRUE], [committer_account |-> "A",
      remaining_member |-> TRUE,
      account_authorized_parent |-> TRUE,
      sender_is_leaving_member_committing_own |-> FALSE,
      complete_state_invariants_hold |-> FALSE], [committer_account |-> "A",
      remaining_member |-> FALSE,
      account_authorized_parent |-> TRUE,
      sender_is_leaving_member_committing_own |-> FALSE,
      complete_state_invariants_hold |-> TRUE], [committer_account |-> "A",
      remaining_member |-> TRUE,
      account_authorized_parent |-> FALSE,
      sender_is_leaving_member_committing_own |-> FALSE,
      complete_state_invariants_hold |-> TRUE], [committer_account |-> "A",
      remaining_member |-> TRUE,
      account_authorized_parent |-> TRUE,
      sender_is_leaving_member_committing_own |-> TRUE,
      complete_state_invariants_hold |-> TRUE]
  >>

(*
  @type: (() => Seq({ alternatives_count: Int, one_accepted_selected_branch: Bool, ordinary_mls_release_rule: Bool, release_attempted: Bool, source_epoch_outside_horizon_no_ref: Bool }));
*)
ReleaseChoices ==
  <<
    [alternatives_count |-> 3,
      one_accepted_selected_branch |-> TRUE,
      source_epoch_outside_horizon_no_ref |-> FALSE,
      ordinary_mls_release_rule |-> FALSE,
      release_attempted |-> TRUE], [alternatives_count |-> 2,
      one_accepted_selected_branch |-> FALSE,
      source_epoch_outside_horizon_no_ref |-> TRUE,
      ordinary_mls_release_rule |-> FALSE,
      release_attempted |-> TRUE], [alternatives_count |-> 2,
      one_accepted_selected_branch |-> FALSE,
      source_epoch_outside_horizon_no_ref |-> FALSE,
      ordinary_mls_release_rule |-> TRUE,
      release_attempted |-> TRUE], [alternatives_count |-> 3,
      one_accepted_selected_branch |-> FALSE,
      source_epoch_outside_horizon_no_ref |-> FALSE,
      ordinary_mls_release_rule |-> FALSE,
      release_attempted |-> TRUE], [alternatives_count |-> 2,
      one_accepted_selected_branch |-> FALSE,
      source_epoch_outside_horizon_no_ref |-> FALSE,
      ordinary_mls_release_rule |-> FALSE,
      release_attempted |-> FALSE], [alternatives_count |-> 1,
      one_accepted_selected_branch |-> TRUE,
      source_epoch_outside_horizon_no_ref |-> FALSE,
      ordinary_mls_release_rule |-> FALSE,
      release_attempted |-> FALSE]
  >>

(*
  @type: (() => Seq({ committer_is_current_member: Bool, committer_is_sender_and_target: Bool, convergence_checks_pass: Bool, invalid_individual_proposals: Int, normal_mls_valid: Bool, other_proposal_type_present: Bool, references_retained_valid_proposals: Bool, selfremove_ref_count: Int, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }));
*)
ValidateChoices ==
  <<
    [selfremove_ref_count |-> 1,
      other_proposal_type_present |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE,
      committer_is_sender_and_target |-> FALSE,
      committer_is_current_member |-> TRUE,
      normal_mls_valid |-> TRUE,
      convergence_checks_pass |-> TRUE,
      invalid_individual_proposals |-> 0,
      references_retained_valid_proposals |-> TRUE], [selfremove_ref_count |-> 0,
      other_proposal_type_present |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE,
      committer_is_sender_and_target |-> FALSE,
      committer_is_current_member |-> TRUE,
      normal_mls_valid |-> TRUE,
      convergence_checks_pass |-> TRUE,
      invalid_individual_proposals |-> 0,
      references_retained_valid_proposals |-> TRUE], [selfremove_ref_count |-> 1,
      other_proposal_type_present |-> TRUE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE,
      committer_is_sender_and_target |-> FALSE,
      committer_is_current_member |-> TRUE,
      normal_mls_valid |-> TRUE,
      convergence_checks_pass |-> TRUE,
      invalid_individual_proposals |-> 0,
      references_retained_valid_proposals |-> TRUE], [selfremove_ref_count |-> 1,
      other_proposal_type_present |-> FALSE,
      targets_authenticated_sender |-> FALSE,
      sender_active_admin_source_epoch |-> FALSE,
      committer_is_sender_and_target |-> FALSE,
      committer_is_current_member |-> TRUE,
      normal_mls_valid |-> TRUE,
      convergence_checks_pass |-> TRUE,
      invalid_individual_proposals |-> 0,
      references_retained_valid_proposals |-> TRUE], [selfremove_ref_count |-> 1,
      other_proposal_type_present |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> TRUE,
      committer_is_sender_and_target |-> FALSE,
      committer_is_current_member |-> TRUE,
      normal_mls_valid |-> TRUE,
      convergence_checks_pass |-> TRUE,
      invalid_individual_proposals |-> 0,
      references_retained_valid_proposals |-> TRUE], [selfremove_ref_count |-> 1,
      other_proposal_type_present |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE,
      committer_is_sender_and_target |-> TRUE,
      committer_is_current_member |-> TRUE,
      normal_mls_valid |-> TRUE,
      convergence_checks_pass |-> TRUE,
      invalid_individual_proposals |-> 0,
      references_retained_valid_proposals |-> TRUE], [selfremove_ref_count |-> 1,
      other_proposal_type_present |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE,
      committer_is_sender_and_target |-> FALSE,
      committer_is_current_member |-> FALSE,
      normal_mls_valid |-> TRUE,
      convergence_checks_pass |-> TRUE,
      invalid_individual_proposals |-> 0,
      references_retained_valid_proposals |-> TRUE], [selfremove_ref_count |-> 1,
      other_proposal_type_present |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE,
      committer_is_sender_and_target |-> FALSE,
      committer_is_current_member |-> TRUE,
      normal_mls_valid |-> FALSE,
      convergence_checks_pass |-> TRUE,
      invalid_individual_proposals |-> 0,
      references_retained_valid_proposals |-> TRUE], [selfremove_ref_count |-> 1,
      other_proposal_type_present |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE,
      committer_is_sender_and_target |-> FALSE,
      committer_is_current_member |-> TRUE,
      normal_mls_valid |-> TRUE,
      convergence_checks_pass |-> FALSE,
      invalid_individual_proposals |-> 0,
      references_retained_valid_proposals |-> TRUE], [selfremove_ref_count |-> 1,
      other_proposal_type_present |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE,
      committer_is_sender_and_target |-> FALSE,
      committer_is_current_member |-> TRUE,
      normal_mls_valid |-> TRUE,
      convergence_checks_pass |-> TRUE,
      invalid_individual_proposals |-> 1,
      references_retained_valid_proposals |-> TRUE], [selfremove_ref_count |-> 1,
      other_proposal_type_present |-> FALSE,
      targets_authenticated_sender |-> TRUE,
      sender_active_admin_source_epoch |-> FALSE,
      committer_is_sender_and_target |-> FALSE,
      committer_is_current_member |-> TRUE,
      normal_mls_valid |-> TRUE,
      convergence_checks_pass |-> TRUE,
      invalid_individual_proposals |-> 0,
      references_retained_valid_proposals |-> FALSE]
  >>

(*
  @type: (() => Seq({ account_has_other_leaf_after: Bool, departing_choice: Str, group_requires_account_devices: Bool, sender_account: Str, sender_current_leaf: Bool, sender_is_active_admin: Bool, target_account: Str, target_current_leaf: Bool, target_is_sender_leaf: Bool }));
*)
DeviceChoices ==
  <<
    [group_requires_account_devices |-> TRUE,
      sender_current_leaf |-> TRUE,
      sender_account |-> "acctA",
      target_account |-> "acctA",
      target_current_leaf |-> TRUE,
      target_is_sender_leaf |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_has_other_leaf_after |-> TRUE,
      departing_choice |-> "remove_by_other_device"], [group_requires_account_devices |->
        TRUE,
      sender_current_leaf |-> TRUE,
      sender_account |-> "acctA",
      target_account |-> "acctA",
      target_current_leaf |-> TRUE,
      target_is_sender_leaf |-> FALSE,
      sender_is_active_admin |-> TRUE,
      account_has_other_leaf_after |-> TRUE,
      departing_choice |-> "remove_by_other_device"], [group_requires_account_devices |->
        FALSE,
      sender_current_leaf |-> TRUE,
      sender_account |-> "acctA",
      target_account |-> "acctA",
      target_current_leaf |-> TRUE,
      target_is_sender_leaf |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_has_other_leaf_after |-> TRUE,
      departing_choice |-> "remove_by_other_device"], [group_requires_account_devices |->
        TRUE,
      sender_current_leaf |-> TRUE,
      sender_account |-> "acctA",
      target_account |-> "acctA",
      target_current_leaf |-> TRUE,
      target_is_sender_leaf |-> TRUE,
      sender_is_active_admin |-> FALSE,
      account_has_other_leaf_after |-> TRUE,
      departing_choice |-> "remove_by_other_device"], [group_requires_account_devices |->
        TRUE,
      sender_current_leaf |-> TRUE,
      sender_account |-> "acctA",
      target_account |-> "acctB",
      target_current_leaf |-> TRUE,
      target_is_sender_leaf |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_has_other_leaf_after |-> TRUE,
      departing_choice |-> "remove_by_other_device"], [group_requires_account_devices |->
        TRUE,
      sender_current_leaf |-> TRUE,
      sender_account |-> "acctA",
      target_account |-> "acctA",
      target_current_leaf |-> TRUE,
      target_is_sender_leaf |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_has_other_leaf_after |-> FALSE,
      departing_choice |-> "remove_by_other_device"], [group_requires_account_devices |->
        TRUE,
      sender_current_leaf |-> TRUE,
      sender_account |-> "acctA",
      target_account |-> "acctA",
      target_current_leaf |-> TRUE,
      target_is_sender_leaf |-> TRUE,
      sender_is_active_admin |-> FALSE,
      account_has_other_leaf_after |-> TRUE,
      departing_choice |-> "selfremove"], [group_requires_account_devices |->
        TRUE,
      sender_current_leaf |-> TRUE,
      sender_account |-> "acctA",
      target_account |-> "acctA",
      target_current_leaf |-> TRUE,
      target_is_sender_leaf |-> TRUE,
      sender_is_active_admin |-> TRUE,
      account_has_other_leaf_after |-> TRUE,
      departing_choice |-> "selfremove"], [group_requires_account_devices |->
        TRUE,
      sender_current_leaf |-> FALSE,
      sender_account |-> "acctA",
      target_account |-> "acctA",
      target_current_leaf |-> TRUE,
      target_is_sender_leaf |-> FALSE,
      sender_is_active_admin |-> FALSE,
      account_has_other_leaf_after |-> TRUE,
      departing_choice |-> "remove_by_other_device"], [group_requires_account_devices |->
        TRUE,
      sender_current_leaf |-> FALSE,
      sender_account |-> "acctA",
      target_account |-> "acctA",
      target_current_leaf |-> TRUE,
      target_is_sender_leaf |-> TRUE,
      sender_is_active_admin |-> FALSE,
      account_has_other_leaf_after |-> TRUE,
      departing_choice |-> "selfremove"]
  >>

(*
  @type: (() => Seq({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }));
*)
RealizeChoices ==
  <<
    [canonical_records_local_removal |-> TRUE,
      copy_marked_removed |-> FALSE,
      trigger |-> "apply",
      recorded_without_application_observing_notification |-> FALSE,
      disband |-> FALSE,
      other_same_account_leaf_remains |-> FALSE], [canonical_records_local_removal |->
        TRUE,
      copy_marked_removed |-> FALSE,
      trigger |-> "restore",
      recorded_without_application_observing_notification |-> TRUE,
      disband |-> FALSE,
      other_same_account_leaf_remains |-> FALSE], [canonical_records_local_removal |->
        TRUE,
      copy_marked_removed |-> FALSE,
      trigger |-> "load",
      recorded_without_application_observing_notification |-> TRUE,
      disband |-> TRUE,
      other_same_account_leaf_remains |-> FALSE], [canonical_records_local_removal |->
        TRUE,
      copy_marked_removed |-> FALSE,
      trigger |-> "process_retained_copy",
      recorded_without_application_observing_notification |-> FALSE,
      disband |-> TRUE,
      other_same_account_leaf_remains |-> TRUE], [canonical_records_local_removal |->
        TRUE,
      copy_marked_removed |-> FALSE,
      trigger |-> "apply",
      recorded_without_application_observing_notification |-> FALSE,
      disband |-> FALSE,
      other_same_account_leaf_remains |-> TRUE], [canonical_records_local_removal |->
        TRUE,
      copy_marked_removed |-> TRUE,
      trigger |-> "load",
      recorded_without_application_observing_notification |-> FALSE,
      disband |-> FALSE,
      other_same_account_leaf_remains |-> FALSE], [canonical_records_local_removal |->
        FALSE,
      copy_marked_removed |-> FALSE,
      trigger |-> "apply",
      recorded_without_application_observing_notification |-> FALSE,
      disband |-> FALSE,
      other_same_account_leaf_remains |-> FALSE]
  >>

(*
  @type: (() => Seq({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }));
*)
RemovedChoices ==
  <<
    [copy_marked_removed |-> FALSE,
      canonical_records_local_removal |-> TRUE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> TRUE,
      attempted_action |-> "present_active",
      trigger |-> "later_traffic"], [copy_marked_removed |-> TRUE,
      canonical_records_local_removal |-> FALSE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "prepare_commit",
      trigger |-> "ordinary"], [copy_marked_removed |-> TRUE,
      canonical_records_local_removal |-> FALSE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "publish_proposal",
      trigger |-> "ordinary"], [copy_marked_removed |-> TRUE,
      canonical_records_local_removal |-> FALSE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "publish_commit",
      trigger |-> "ordinary"], [copy_marked_removed |-> TRUE,
      canonical_records_local_removal |-> FALSE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "send_application_message",
      trigger |-> "ordinary"], [copy_marked_removed |-> TRUE,
      canonical_records_local_removal |-> FALSE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "run_convergence",
      trigger |-> "ordinary"], [copy_marked_removed |-> TRUE,
      canonical_records_local_removal |-> FALSE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "retain_old_epoch_secret",
      trigger |-> "ordinary"], [copy_marked_removed |-> TRUE,
      canonical_records_local_removal |-> FALSE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "rejoin_without_discard",
      trigger |-> "ordinary"], [copy_marked_removed |-> FALSE,
      canonical_records_local_removal |-> TRUE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "retain_history",
      trigger |-> "ordinary"], [copy_marked_removed |-> FALSE,
      canonical_records_local_removal |-> TRUE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "discard_copy",
      trigger |-> "ordinary"], [copy_marked_removed |-> FALSE,
      canonical_records_local_removal |-> TRUE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "classify_later_traffic",
      trigger |-> "later_traffic"], [copy_marked_removed |-> FALSE,
      canonical_records_local_removal |-> FALSE,
      authenticated_local_removal_evidence |-> FALSE,
      later_bytes_undecryptable |-> TRUE,
      attempted_action |-> "present_removed",
      trigger |-> "later_traffic"], [copy_marked_removed |-> FALSE,
      canonical_records_local_removal |-> FALSE,
      authenticated_local_removal_evidence |-> FALSE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "present_active",
      trigger |-> "ordinary"], [copy_marked_removed |-> TRUE,
      canonical_records_local_removal |-> FALSE,
      authenticated_local_removal_evidence |-> TRUE,
      later_bytes_undecryptable |-> FALSE,
      attempted_action |-> "retain_history",
      trigger |-> "ordinary"]
  >>

(*
  @type: (({ account_is_admin: Bool, current_leaves: Int, removes_account: Bool }) => Int);
*)
accountRemovedLeaves(x_350) ==
  IF x_350["removes_account"] THEN x_350["current_leaves"] ELSE 1

(*
  @type: (({ account_is_admin: Bool, current_leaves: Int, removes_account: Bool }) => Int);
*)
accountCommitCount(x_356) == 1

(*
  @type: (({ account_is_admin: Bool, current_leaves: Int, removes_account: Bool }) => Bool);
*)
accountRemovesAdminEntry(x_368) ==
  x_368["removes_account"] /\ x_368["account_is_admin"]

(*
  @type: (({ normal_mls_valid: Bool, removes_only_some_leaves: Bool }) => Bool);
*)
receiverAccepts(x_420) == x_420["normal_mls_valid"]

(*
  @type: (({ normal_mls_valid: Bool, removes_only_some_leaves: Bool }) => Bool);
*)
receiverRejectsBecausePartial(x_426) == FALSE

(*
  @type: (({ normal_mls_valid: Bool, removes_only_some_leaves: Bool }) => Bool);
*)
receiverClassifiesDeviceRemoval(x_434) == x_434["removes_only_some_leaves"]

(*
  @type: (({ normal_mls_valid: Bool, removes_only_some_leaves: Bool }) => Bool);
*)
receiverCanKnowIntent(x_440) == FALSE

(*
  @type: (({ current_member: Bool, departing_admin: Bool, on_admin_list_canonical: Bool, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }) => Bool);
*)
selfRemoveProposalValid(x_453) ==
  x_453["targets_authenticated_sender"]
    /\ ~(x_453["sender_active_admin_source_epoch"])

(*
  @type: (({ current_member: Bool, departing_admin: Bool, on_admin_list_canonical: Bool, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }) => Bool);
*)
departingAdminOffListBeforeCreate(x_483) ==
  ~(x_483["departing_admin"]) \/ ~(x_483["on_admin_list_canonical"])

(*
  @type: (({ accepts_leave_request: Bool, another_active_admin_remains: Bool, attempts_remove_admin_account: Bool, canonical_last_active_admin: Bool, designated_another_before_accept: Bool }) => Bool);
*)
effectiveLastAdmin(x_496) ==
  x_496["canonical_last_active_admin"]
    /\ ~(x_496["designated_another_before_accept"])

(*
  @type: (({ accepts_leave_request: Bool, another_active_admin_remains: Bool, attempts_remove_admin_account: Bool, canonical_last_active_admin: Bool, designated_another_before_accept: Bool }) => Bool);
*)
leaveAdminUpdateValid(x_531) ==
  x_531["attempts_remove_admin_account"]
    /\ x_531["another_active_admin_remains"]

(*
  @type: (({ accepts_leave_request: Bool, another_active_admin_remains: Bool, attempts_remove_admin_account: Bool, canonical_last_active_admin: Bool, designated_another_before_accept: Bool }) => Bool);
*)
leaveDesignationRequired(x_539) == x_539["canonical_last_active_admin"]

(*
  @type: (({ accepts_leave_request: Bool, another_active_admin_remains: Bool, attempts_remove_admin_account: Bool, canonical_last_active_admin: Bool, designated_another_before_accept: Bool }) => Bool);
*)
leaveDesignationSatisfied(x_552) ==
  ~(x_552["canonical_last_active_admin"])
    \/ x_552["designated_another_before_accept"]

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
leavingBlocked(x_565) ==
  x_565["active_admin"] /\ ~(x_565["another_active_admin_remains"])

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
leavingStepDownPermitted(x_583) ==
  (x_583["active_admin"] /\ x_583["another_active_admin_remains"])
    /\ x_583["attempted_action"] = "step_down"

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
leavingFreshPermitted(x_607) ==
  ((~(x_607["active_admin"]) /\ ~(x_607["generated_current_epoch"]))
      /\ x_607["local_commits_allowed"])
    /\ x_607["attempted_action"] = "selfremove_fresh"

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
leavingRetryCurrentPermitted(x_626) ==
  (~(x_626["active_admin"]) /\ x_626["generated_current_epoch"])
    /\ x_626["attempted_action"] = "selfremove_retry_current"

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
leavingTransportRetryPermitted(x_650) ==
  (x_650["attempted_action"] = "transport_retry_current"
      /\ x_650["generated_current_epoch"])
    \/ (x_650["attempted_action"] = "transport_retry_other_epoch"
      /\ x_650["generated_other_epoch"])

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
leavingWaitPermitted(x_660) == x_660["attempted_action"] = "wait"

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
leavingCountsOtherEpochAsCurrent(x_685) == FALSE

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
leavingSelfRemoveValid(x_705) == ~(x_705["active_admin"])

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
leavingAdminUpdatePossible(x_717) ==
  x_717["active_admin"] /\ x_717["another_active_admin_remains"]

(*
  @type: (({ active_admin: Bool, another_active_admin_remains: Bool, attempt_cancel: Bool, blocked: Bool, canonical_last_active_admin: Bool, convergence_settled: Bool, lifecycle: Int }) => Bool);
*)
cancelWithdrawsProposals(x_789) == FALSE

(*
  @type: (({ active_admin: Bool, another_active_admin_remains: Bool, attempt_cancel: Bool, blocked: Bool, canonical_last_active_admin: Bool, convergence_settled: Bool, lifecycle: Int }) => Bool);
*)
cancelWithdrawsCommits(x_795) == FALSE

(*
  @type: (({ active_admin: Bool, another_active_admin_remains: Bool, attempt_cancel: Bool, blocked: Bool, canonical_last_active_admin: Bool, convergence_settled: Bool, lifecycle: Int }) => Bool);
*)
cancelChangesInvitation(x_801) == FALSE

(*
  @type: (({ consumed_before_prepare: Bool, jitter_ms: Int, lifecycle_permits: Bool, valid_peer_selfremove: Bool }) => Bool);
*)
scheduleShouldRun(x_813) ==
  x_813["valid_peer_selfremove"] /\ x_813["lifecycle_permits"]

(*
  @type: (({ consumed_before_prepare: Bool, jitter_ms: Int, lifecycle_permits: Bool, valid_peer_selfremove: Bool }) => Bool);
*)
scheduleWaitsForLifecycle(x_826) ==
  x_826["valid_peer_selfremove"] /\ ~(x_826["lifecycle_permits"])

(*
  @type: (({ consumed_before_prepare: Bool, jitter_ms: Int, lifecycle_permits: Bool, valid_peer_selfremove: Bool }) => Bool);
*)
scheduleRechecksConsumed(x_834) == x_834["valid_peer_selfremove"]

(*
  @type: (({ base_duplicate: Int, base_identity: Int, base_order: Int, base_score: Int, base_validation: Bool, jitter_ms: Int }) => Int);
*)
jitterScoring(x_854) == x_854["base_score"]

(*
  @type: (({ base_duplicate: Int, base_identity: Int, base_order: Int, base_score: Int, base_validation: Bool, jitter_ms: Int }) => Int);
*)
jitterOrdering(x_862) == x_862["base_order"]

(*
  @type: (({ base_duplicate: Int, base_identity: Int, base_order: Int, base_score: Int, base_validation: Bool, jitter_ms: Int }) => Int);
*)
jitterIdentity(x_870) == x_870["base_identity"]

(*
  @type: (({ base_duplicate: Int, base_identity: Int, base_order: Int, base_score: Int, base_validation: Bool, jitter_ms: Int }) => Int);
*)
jitterDuplicate(x_878) == x_878["base_duplicate"]

(*
  @type: (({ base_duplicate: Int, base_identity: Int, base_order: Int, base_score: Int, base_validation: Bool, jitter_ms: Int }) => Bool);
*)
jitterValidation(x_886) == x_886["base_validation"]

(*
  @type: (({ base_duplicate: Int, base_identity: Int, base_order: Int, base_score: Int, base_validation: Bool, jitter_ms: Int }) => Int);
*)
jitterScheduling(x_894) == x_894["jitter_ms"]

(*
  @type: (({ pending_present: Bool, publish_succeeded: Bool, selfremove_consumed: Bool, selfremove_valid: Bool }) => Bool);
*)
publishPendingAfter(x_907) ==
  IF x_907["publish_succeeded"] THEN x_907["pending_present"] ELSE FALSE

(*
  @type: (({ pending_present: Bool, publish_succeeded: Bool, selfremove_consumed: Bool, selfremove_valid: Bool }) => Bool);
*)
publishApplied(x_919) == x_919["publish_succeeded"] /\ x_919["pending_present"]

(*
  @type: (({ pending_present: Bool, publish_succeeded: Bool, selfremove_consumed: Bool, selfremove_valid: Bool }) => Bool);
*)
publishSelfRemoveAvailable(x_937) ==
  (~(x_937["publish_succeeded"]) /\ x_937["selfremove_valid"])
    /\ ~(x_937["selfremove_consumed"])

(*
  @type: (({ account_authorized_parent: Bool, committer_account: Str, complete_state_invariants_hold: Bool, remaining_member: Bool, sender_is_leaving_member_committing_own: Bool }) => Bool);
*)
authorizeMayCommit(x_958) ==
  ((x_958["remaining_member"] /\ x_958["account_authorized_parent"])
      /\ ~(x_958["sender_is_leaving_member_committing_own"]))
    /\ x_958["complete_state_invariants_hold"]

(*
  @type: (({ account_authorized_parent: Bool, committer_account: Str, complete_state_invariants_hold: Bool, remaining_member: Bool, sender_is_leaving_member_committing_own: Bool }) => Bool);
*)
authorizeElectsCommitter(x_964) == FALSE

(*
  @type: (({ all_valid: Bool, one_consumed_before: Bool, proposals: Seq({ digest: Int, epoch: Int, leaf: Str }), same_leaf: Bool, same_source_epoch: Bool }) => Bool);
*)
retainRequired(x_1046) ==
  ((x_1046["same_leaf"] /\ x_1046["same_source_epoch"]) /\ x_1046["all_valid"])
    /\ ~(x_1046["one_consumed_before"])

(*
  @type: (({ arrival: Seq({ digest: Int, epoch: Int, leaf: Str }), consumed_digests: Set(Int) }) => Bool);
*)
selectionUsesArrivalOrder(x_1247) == FALSE

(*
  @type: (({ arrival: Seq({ digest: Int, epoch: Int, leaf: Str }), consumed_digests: Set(Int) }) => Bool);
*)
selectionMakesStale(x_1253) == FALSE

(*
  @type: (({ arrival: Seq({ digest: Int, epoch: Int, leaf: Str }), consumed_digests: Set(Int) }) => Bool);
*)
selectionProcessable(x_1259) == TRUE

(*
  @type: (() => Int);
*)
Stable == 0

(*
  @type: (() => Int);
*)
PendingPublish == 1

(*
  @type: (() => Seq({ arrival: Seq({ digest: Int, epoch: Int, leaf: Str }), consumed_digests: Set(Int) }));
*)
SelectChoices ==
  <<
    [arrival |->
        <<
          [leaf |-> "leaf1", epoch |-> 4, digest |-> 9], [leaf |-> "leaf1",
            epoch |-> 4,
            digest |-> 2], [leaf |-> "leaf1", epoch |-> 4, digest |-> 5]
        >>,
      consumed_digests |-> {}], [arrival |->
        <<
          [leaf |-> "leaf1", epoch |-> 4, digest |-> 2], [leaf |-> "leaf1",
            epoch |-> 4,
            digest |-> 5], [leaf |-> "leaf1", epoch |-> 4, digest |-> 9]
        >>,
      consumed_digests |-> {}], [arrival |->
        <<
          [leaf |-> "leaf1", epoch |-> 4, digest |-> 10], [leaf |-> "leaf1",
            epoch |-> 4,
            digest |-> 7], [leaf |-> "leaf1", epoch |-> 4, digest |-> 8]
        >>,
      consumed_digests |-> {7}], [arrival |->
        <<[leaf |-> "leaf1", epoch |-> 4, digest |-> 4]>>,
      consumed_digests |-> {4}], [arrival |->
        <<
          [leaf |-> "leaf1", epoch |-> 4, digest |-> 11], [leaf |-> "leaf1",
            epoch |-> 4,
            digest |-> 3], [leaf |-> "leaf1", epoch |-> 4, digest |-> 6]
        >>,
      consumed_digests |-> {11}]
  >>

VARIABLE
  (*
    @type: { account_commit_events: Seq({ commit_count: Int, input: { account_is_admin: Bool, current_leaves: Int, removes_account: Bool }, obligation_satisfied: Bool, partly_removed: Bool, removed_leaves: Int, removes_admin_entry: Bool }), authorize_events: Seq({ commits_retained_selfremove: Bool, elects_deterministic_committer: Bool, input: { account_authorized_parent: Bool, committer_account: Str, complete_state_invariants_hold: Bool, remaining_member: Bool, sender_is_leaving_member_committing_own: Bool }, may_commit: Bool }), cancel_events: Seq({ admin_update_possible: Bool, cancel_permitted: Bool, cancel_refused: Bool, changes_invitation_decision: Bool, clears_leave_request: Bool, ends_leaving: Bool, input: { active_admin: Bool, another_active_admin_remains: Bool, attempt_cancel: Bool, blocked: Bool, canonical_last_active_admin: Bool, convergence_settled: Bool, lifecycle: Int }, leave_continues: Bool, reason: Str, selfremove_invalid_in_state: Bool, withdraws_published_commits: Bool, withdraws_published_proposals: Bool }), create_events: Seq({ account_off_admin_list_before_create: Bool, created: Bool, input: { current_member: Bool, departing_admin: Bool, on_admin_list_canonical: Bool, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }, proposal_valid: Bool }), device_events: Seq({ admin_coupling_triggered: Bool, admin_entry_kept: Bool, chosen_path_permitted: Bool, ends_in_removed_condition: Bool, input: { account_has_other_leaf_after: Bool, departing_choice: Str, group_requires_account_devices: Bool, sender_account: Str, sender_current_leaf: Bool, sender_is_active_admin: Bool, target_account: Str, target_current_leaf: Bool, target_is_sender_leaf: Bool }, remove_by_other_device_permitted: Bool, selfremove_alternative_permitted: Bool }), jitter_events: Seq({ duplicate: Int, identity: Int, input: { base_duplicate: Int, base_identity: Int, base_order: Int, base_score: Int, base_validation: Bool, jitter_ms: Int }, ordering: Int, scheduling_jitter: Int, scoring: Int, validation: Bool }), leave_events: Seq({ accepted_leave: Bool, admin_update_valid: Bool, designation_required: Bool, designation_satisfied: Bool, effective_last_admin: Bool, input: { accepts_leave_request: Bool, another_active_admin_remains: Bool, attempts_remove_admin_account: Bool, canonical_last_active_admin: Bool, designated_another_before_accept: Bool }, refused: Bool }), leaving_events: Seq({ admin_list_after: Set(Str), admin_update_possible: Bool, blocked: Bool, counts_other_epoch_as_current: Bool, denied: Bool, generates_fresh_same_epoch: Bool, input: { active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }, permitted: Bool, publishes_fresh: Bool, retries_existing: Bool, selfremove_would_be_valid: Bool, sends_application_message: Bool, sends_other_commit: Bool, sends_other_proposal: Bool, sends_step_down: Bool, transport_retry_allowed: Bool }), publish_events: Seq({ applied: Bool, input: { pending_present: Bool, publish_succeeded: Bool, selfremove_consumed: Bool, selfremove_valid: Bool }, pending_present_after: Bool, selfremove_available: Bool }), realize_events: Seq({ duplicate_row_suppressed_without_discarding_outcome: Bool, emits_self_removed_notification: Bool, group_disbanded_row_only: Bool, input: { canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }, marks_copy_removed: Bool, presents_no_longer_active_on_device: Bool, presents_removed_from_account: Bool, realization_required: Bool, realized: Bool, records_membership_outcome: Bool, retains_authenticated_evidence: Bool, synthesizes_member_removal_row: Bool }), receiver_events: Seq({ accepted: Bool, classified_as_device_removal: Bool, input: { normal_mls_valid: Bool, removes_only_some_leaves: Bool }, receiver_can_know_intent: Bool, rejected: Bool, rejected_because_partial: Bool }), release_events: Seq({ any_retained_alternative_processable: Bool, grounds: Bool, input: { alternatives_count: Int, one_accepted_selected_branch: Bool, ordinary_mls_release_rule: Bool, release_attempted: Bool, source_epoch_outside_horizon_no_ref: Bool }, non_selected_stale: Bool, release_permitted: Bool, release_refused: Bool, released_count: Int, retained_count: Int }), removed_events: Seq({ action_denied: Bool, action_permitted: Bool, condition: Str, input: { attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }, later_traffic_category: Str, later_traffic_convergence_disposition: Bool, old_epoch_secrets_retained: Bool, present_active: Bool, present_removed: Bool, rejoin_requires_discard_and_fresh_welcome: Bool, removed_condition: Bool, run_convergence_allowed: Bool }), retain_events: Seq({ all_distinct_retained: Bool, byte_identical_deduplicated: Bool, distinct_count: Int, input: { all_valid: Bool, one_consumed_before: Bool, proposals: Seq({ digest: Int, epoch: Int, leaf: Str }), same_leaf: Bool, same_source_epoch: Bool }, retained: Seq({ digest: Int, epoch: Int, leaf: Str }), retained_count: Int }), schedule_events: Seq({ commit_is_selfremove_only: Bool, input: { consumed_before_prepare: Bool, jitter_ms: Int, lifecycle_permits: Bool, valid_peer_selfremove: Bool }, prepared_commit: Bool, recheck_performed: Bool, scheduled: Bool, scheduled_after_jitter: Bool, waits_for_lifecycle: Bool }), select_events: Seq({ arrival_order_used: Bool, considered_count: Int, input: { arrival: Seq({ digest: Int, epoch: Int, leaf: Str }), consumed_digests: Set(Int) }, non_selected_processable: Bool, non_selected_stale: Bool, selected_digest: Int }), validate_events: Seq({ input: { committer_is_current_member: Bool, committer_is_sender_and_target: Bool, convergence_checks_pass: Bool, invalid_individual_proposals: Int, normal_mls_valid: Bool, other_proposal_type_present: Bool, references_retained_valid_proposals: Bool, selfremove_ref_count: Int, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }, invalid_whole_due_one_invalid: Bool, valid: Bool }) };
  *)
  s

(*
  @type: (({ alternatives_count: Int, one_accepted_selected_branch: Bool, ordinary_mls_release_rule: Bool, release_attempted: Bool, source_epoch_outside_horizon_no_ref: Bool }) => Bool);
*)
releasePermitted(x_1117) == releaseGrounds(x_1117)

(*
  @type: (({ alternatives_count: Int, one_accepted_selected_branch: Bool, ordinary_mls_release_rule: Bool, release_attempted: Bool, source_epoch_outside_horizon_no_ref: Bool }) => Bool);
*)
releaseRefused(x_1129) ==
  x_1129["release_attempted"] /\ ~(releaseGrounds(x_1129))

(*
  @type: (({ alternatives_count: Int, one_accepted_selected_branch: Bool, ordinary_mls_release_rule: Bool, release_attempted: Bool, source_epoch_outside_horizon_no_ref: Bool }) => Int);
*)
releaseReleasedCount(x_1145) ==
  IF x_1145["release_attempted"] /\ releaseGrounds(x_1145)
  THEN x_1145["alternatives_count"]
  ELSE 0

(*
  @type: (({ account_has_other_leaf_after: Bool, departing_choice: Str, group_requires_account_devices: Bool, sender_account: Str, sender_current_leaf: Bool, sender_is_active_admin: Bool, target_account: Str, target_current_leaf: Bool, target_is_sender_leaf: Bool }) => Bool);
*)
deviceChosenPathPermitted(x_1381) ==
  IF x_1381["departing_choice"] = "selfremove"
  THEN deviceSelfRemovePermitted(x_1381)
  ELSE deviceRemovePermitted(x_1381)

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
realizePerforms(x_1419) == realizeRequired(x_1419)

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Bool);
*)
removedPresentActive(x_1568) ==
  ~(removedCondition(x_1568)) /\ ~(x_1568["later_bytes_undecryptable"])

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Bool);
*)
removedPresentRemoved(x_1575) == removedEvidencePresent(x_1575)

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Str);
*)
removedConditionLabel(x_1590) ==
  IF removedEvidencePresent(x_1590)
  THEN "removed"
  ELSE IF x_1590["later_bytes_undecryptable"]
  THEN "missing_history_repair"
  ELSE "active"

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Bool);
*)
removedActionForbidden(x_1645) ==
  removedCondition(x_1645)
    /\ (((((((x_1645["attempted_action"] = "prepare_commit"
                  \/ x_1645["attempted_action"] = "publish_proposal")
                \/ x_1645["attempted_action"] = "publish_commit")
              \/ x_1645["attempted_action"] = "send_application_message")
            \/ x_1645["attempted_action"] = "present_active")
          \/ x_1645["attempted_action"] = "run_convergence")
        \/ x_1645["attempted_action"] = "retain_old_epoch_secret")
      \/ x_1645["attempted_action"] = "rejoin_without_discard")

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Str);
*)
removedLaterCategory(x_1661) ==
  IF removedCondition(x_1661) /\ x_1661["trigger"] = "later_traffic"
  THEN "unknown_group"
  ELSE "none"

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Bool);
*)
removedRunConvergenceAllowed(x_1675) == ~(removedCondition(x_1675))

(*
  @type: (() => Seq({ active_admin: Bool, another_active_admin_remains: Bool, attempt_cancel: Bool, blocked: Bool, canonical_last_active_admin: Bool, convergence_settled: Bool, lifecycle: Int }));
*)
CancelChoices ==
  <<
    [blocked |-> TRUE,
      active_admin |-> TRUE,
      another_active_admin_remains |-> FALSE,
      lifecycle |-> Stable,
      convergence_settled |-> TRUE,
      canonical_last_active_admin |-> TRUE,
      attempt_cancel |-> TRUE], [blocked |-> TRUE,
      active_admin |-> TRUE,
      another_active_admin_remains |-> FALSE,
      lifecycle |-> PendingPublish,
      convergence_settled |-> TRUE,
      canonical_last_active_admin |-> TRUE,
      attempt_cancel |-> TRUE], [blocked |-> TRUE,
      active_admin |-> TRUE,
      another_active_admin_remains |-> FALSE,
      lifecycle |-> Stable,
      convergence_settled |-> FALSE,
      canonical_last_active_admin |-> TRUE,
      attempt_cancel |-> TRUE], [blocked |-> TRUE,
      active_admin |-> TRUE,
      another_active_admin_remains |-> FALSE,
      lifecycle |-> Stable,
      convergence_settled |-> TRUE,
      canonical_last_active_admin |-> FALSE,
      attempt_cancel |-> TRUE], [blocked |-> FALSE,
      active_admin |-> TRUE,
      another_active_admin_remains |-> TRUE,
      lifecycle |-> Stable,
      convergence_settled |-> TRUE,
      canonical_last_active_admin |-> FALSE,
      attempt_cancel |-> TRUE], [blocked |-> FALSE,
      active_admin |-> FALSE,
      another_active_admin_remains |-> FALSE,
      lifecycle |-> Stable,
      convergence_settled |-> TRUE,
      canonical_last_active_admin |-> FALSE,
      attempt_cancel |-> TRUE], [blocked |-> TRUE,
      active_admin |-> TRUE,
      another_active_admin_remains |-> FALSE,
      lifecycle |-> Stable,
      convergence_settled |-> TRUE,
      canonical_last_active_admin |-> TRUE,
      attempt_cancel |-> FALSE]
  >>

(*
  @type: (() => Seq({ all_valid: Bool, one_consumed_before: Bool, proposals: Seq({ digest: Int, epoch: Int, leaf: Str }), same_leaf: Bool, same_source_epoch: Bool }));
*)
RetainChoices ==
  <<
    [proposals |-> <<(ProposalP1), (ProposalP2)>>,
      one_consumed_before |-> FALSE,
      same_leaf |-> TRUE,
      same_source_epoch |-> TRUE,
      all_valid |-> TRUE], [proposals |->
        <<(ProposalP1), (ProposalP2), (ProposalP1)>>,
      one_consumed_before |-> FALSE,
      same_leaf |-> TRUE,
      same_source_epoch |-> TRUE,
      all_valid |-> TRUE], [proposals |->
        <<(ProposalP1), (ProposalP2), (ProposalP3)>>,
      one_consumed_before |-> FALSE,
      same_leaf |-> TRUE,
      same_source_epoch |-> TRUE,
      all_valid |-> TRUE], [proposals |-> <<(ProposalP1), (ProposalP2)>>,
      one_consumed_before |-> TRUE,
      same_leaf |-> TRUE,
      same_source_epoch |-> TRUE,
      all_valid |-> TRUE], [proposals |-> <<(ProposalP1), (ProposalP2)>>,
      one_consumed_before |-> FALSE,
      same_leaf |-> FALSE,
      same_source_epoch |-> TRUE,
      all_valid |-> TRUE]
  >>

(*
  @type: (({ account_is_admin: Bool, current_leaves: Int, removes_account: Bool }) => Bool);
*)
accountPartlyRemoved(x_383) ==
  x_383["removes_account"]
    /\ accountRemovedLeaves(x_383) < x_383["current_leaves"]

(*
  @type: (({ account_is_admin: Bool, current_leaves: Int, removes_account: Bool }) => Bool);
*)
accountObligationSatisfied(x_412) ==
  ~(x_412["removes_account"])
    \/ ((accountRemovedLeaves(x_412) = x_412["current_leaves"]
        /\ accountCommitCount(x_412) = 1)
      /\ (~(x_412["account_is_admin"]) \/ accountRemovesAdminEntry(x_412)))

(*
  @type: (({ current_member: Bool, departing_admin: Bool, on_admin_list_canonical: Bool, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }) => Bool);
*)
selfRemoveCreateAllowed(x_469) ==
  (x_469["current_member"] /\ ~(x_469["on_admin_list_canonical"]))
    /\ selfRemoveProposalValid(x_469)

(*
  @type: (({ accepts_leave_request: Bool, another_active_admin_remains: Bool, attempts_remove_admin_account: Bool, canonical_last_active_admin: Bool, designated_another_before_accept: Bool }) => Bool);
*)
leaveAccepted(x_508) ==
  x_508["accepts_leave_request"] /\ ~(effectiveLastAdmin(x_508))

(*
  @type: (({ accepts_leave_request: Bool, another_active_admin_remains: Bool, attempts_remove_admin_account: Bool, canonical_last_active_admin: Bool, designated_another_before_accept: Bool }) => Bool);
*)
leaveRefused(x_519) ==
  x_519["accepts_leave_request"] /\ effectiveLastAdmin(x_519)

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
leavingPermitted(x_679) ==
  (((leavingStepDownPermitted(x_679) \/ leavingFreshPermitted(x_679))
        \/ leavingRetryCurrentPermitted(x_679))
      \/ leavingTransportRetryPermitted(x_679))
    \/ leavingWaitPermitted(x_679)

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
leavingGeneratesFreshSameEpoch(x_696) ==
  leavingFreshPermitted(x_696) /\ x_696["generated_current_epoch"]

(*
  @type: (({ active_admin: Bool, another_active_admin_remains: Bool, attempt_cancel: Bool, blocked: Bool, canonical_last_active_admin: Bool, convergence_settled: Bool, lifecycle: Int }) => Bool);
*)
cancelChecksPass(x_735) ==
  (x_735["lifecycle"] = Stable /\ x_735["convergence_settled"])
    /\ x_735["canonical_last_active_admin"]

(*
  @type: (({ active_admin: Bool, another_active_admin_remains: Bool, attempt_cancel: Bool, blocked: Bool, canonical_last_active_admin: Bool, convergence_settled: Bool, lifecycle: Int }) => Str);
*)
cancelReasonFor(x_783) ==
  IF ~(x_783["attempt_cancel"])
  THEN "no_cancel_attempt"
  ELSE IF ~(x_783["blocked"])
  THEN "not_blocked"
  ELSE IF x_783["lifecycle"] /= Stable
  THEN "lifecycle_not_stable"
  ELSE IF ~(x_783["convergence_settled"])
  THEN "convergence_not_settled"
  ELSE IF ~(x_783["canonical_last_active_admin"])
  THEN "not_last_active_admin"
  ELSE "cancelled"

(*
  @type: (({ consumed_before_prepare: Bool, jitter_ms: Int, lifecycle_permits: Bool, valid_peer_selfremove: Bool }) => Bool);
*)
schedulePreparesCommit(x_846) ==
  scheduleShouldRun(x_846) /\ ~(x_846["consumed_before_prepare"])

(*
  @type: (({ all_valid: Bool, one_consumed_before: Bool, proposals: Seq({ digest: Int, epoch: Int, leaf: Str }), same_leaf: Bool, same_source_epoch: Bool }) => Seq({ digest: Int, epoch: Int, leaf: Str }));
*)
retainedProposalsFor(x_1060) ==
  IF retainRequired(x_1060)
  THEN distinctProposals(x_1060["proposals"])
  ELSE <<>>

(*
  @type: ((Seq({ digest: Int, epoch: Int, leaf: Str }), Set(Int)) => Int);
*)
selectionMinDigest(arrival_1241, consumed_1241) ==
  LET (*
    @type: (() => Seq({ digest: Int, epoch: Int, leaf: Str }));
  *)
  elig == eligibleProposals(arrival_1241, consumed_1241)
  IN
  IF Len((elig)) = 0
  THEN -1
  ELSE (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA2(acc_1237, j_1237) ==
    IF (elig)[(j_1237 + 1)]["digest"] < acc_1237
    THEN (elig)[(j_1237 + 1)]["digest"]
    ELSE acc_1237
  IN
  LET (*@type: (() => Set(Int)); *) __quint_var3 == DOMAIN elig IN
  ApaFoldSet(__QUINT_LAMBDA2, 999999, (IF __quint_var3 = {}
  THEN {}
  ELSE (__quint_var3 \union {0}) \ {(Len((elig)))})))

(*
  @type: (() => Bool);
*)
init ==
  s
      = [account_commit_events |-> <<>>,
        receiver_events |-> <<>>,
        create_events |-> <<>>,
        leave_events |-> <<>>,
        leaving_events |-> <<>>,
        cancel_events |-> <<>>,
        schedule_events |-> <<>>,
        jitter_events |-> <<>>,
        publish_events |-> <<>>,
        authorize_events |-> <<>>,
        retain_events |-> <<>>,
        release_events |-> <<>>,
        select_events |-> <<>>,
        validate_events |-> <<>>,
        device_events |-> <<>>,
        realize_events |-> <<>>,
        removed_events |-> <<>>]

(*
  @type: (({ normal_mls_valid: Bool, removes_only_some_leaves: Bool }) => Bool);
*)
attemptReceiveRemove(x_3593) ==
  LET (*@type: (() => Bool); *) accepted == receiverAccepts(x_3593) IN
  LET (*
    @type: (() => { accepted: Bool, classified_as_device_removal: Bool, input: { normal_mls_valid: Bool, removes_only_some_leaves: Bool }, receiver_can_know_intent: Bool, rejected: Bool, rejected_because_partial: Bool });
  *)
  ev ==
    [input |-> x_3593,
      accepted |-> accepted,
      rejected |-> ~accepted,
      rejected_because_partial |-> receiverRejectsBecausePartial(x_3593),
      classified_as_device_removal |-> receiverClassifiesDeviceRemoval(x_3593),
      receiver_can_know_intent |-> receiverCanKnowIntent(x_3593)]
  IN
  s' := [ s EXCEPT !["receiver_events"] = Append(s["receiver_events"], (ev)) ]

(*
  @type: (({ base_duplicate: Int, base_identity: Int, base_order: Int, base_score: Int, base_validation: Bool, jitter_ms: Int }) => Bool);
*)
attemptJitter(x_3915) ==
  LET (*
    @type: (() => { duplicate: Int, identity: Int, input: { base_duplicate: Int, base_identity: Int, base_order: Int, base_score: Int, base_validation: Bool, jitter_ms: Int }, ordering: Int, scheduling_jitter: Int, scoring: Int, validation: Bool });
  *)
  ev ==
    [input |-> x_3915,
      scoring |-> jitterScoring(x_3915),
      ordering |-> jitterOrdering(x_3915),
      identity |-> jitterIdentity(x_3915),
      duplicate |-> jitterDuplicate(x_3915),
      validation |-> jitterValidation(x_3915),
      scheduling_jitter |-> jitterScheduling(x_3915)]
  IN
  s' := [ s EXCEPT !["jitter_events"] = Append(s["jitter_events"], (ev)) ]

(*
  @type: (({ pending_present: Bool, publish_succeeded: Bool, selfremove_consumed: Bool, selfremove_valid: Bool }) => Bool);
*)
attemptPublishOutcome(x_3946) ==
  LET (*
    @type: (() => { applied: Bool, input: { pending_present: Bool, publish_succeeded: Bool, selfremove_consumed: Bool, selfremove_valid: Bool }, pending_present_after: Bool, selfremove_available: Bool });
  *)
  ev ==
    [input |-> x_3946,
      pending_present_after |-> publishPendingAfter(x_3946),
      selfremove_available |-> publishSelfRemoveAvailable(x_3946),
      applied |-> publishApplied(x_3946)]
  IN
  s' := [ s EXCEPT !["publish_events"] = Append(s["publish_events"], (ev)) ]

(*
  @type: (({ account_authorized_parent: Bool, committer_account: Str, complete_state_invariants_hold: Bool, remaining_member: Bool, sender_is_leaving_member_committing_own: Bool }) => Bool);
*)
attemptAuthorizeCommit(x_3979) ==
  LET (*@type: (() => Bool); *) may == authorizeMayCommit(x_3979) IN
  LET (*
    @type: (() => { commits_retained_selfremove: Bool, elects_deterministic_committer: Bool, input: { account_authorized_parent: Bool, committer_account: Str, complete_state_invariants_hold: Bool, remaining_member: Bool, sender_is_leaving_member_committing_own: Bool }, may_commit: Bool });
  *)
  ev ==
    [input |-> x_3979,
      may_commit |-> may,
      commits_retained_selfremove |-> may,
      elects_deterministic_committer |-> authorizeElectsCommitter(x_3979)]
  IN
  s' := [ s EXCEPT !["authorize_events"] = Append(s["authorize_events"], (ev)) ]

(*
  @type: (({ committer_is_current_member: Bool, committer_is_sender_and_target: Bool, convergence_checks_pass: Bool, invalid_individual_proposals: Int, normal_mls_valid: Bool, other_proposal_type_present: Bool, references_retained_valid_proposals: Bool, selfremove_ref_count: Int, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }) => Bool);
*)
attemptValidate(x_4141) ==
  LET (*
    @type: (() => { input: { committer_is_current_member: Bool, committer_is_sender_and_target: Bool, convergence_checks_pass: Bool, invalid_individual_proposals: Int, normal_mls_valid: Bool, other_proposal_type_present: Bool, references_retained_valid_proposals: Bool, selfremove_ref_count: Int, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }, invalid_whole_due_one_invalid: Bool, valid: Bool });
  *)
  ev ==
    [input |-> x_4141,
      valid |-> validationValid(x_4141),
      invalid_whole_due_one_invalid |-> validationInvalidWhole(x_4141)]
  IN
  s' := [ s EXCEPT !["validate_events"] = Append(s["validate_events"], (ev)) ]

(*
  @type: (({ alternatives_count: Int, one_accepted_selected_branch: Bool, ordinary_mls_release_rule: Bool, release_attempted: Bool, source_epoch_outside_horizon_no_ref: Bool }) => Int);
*)
releaseRetainedCount(x_1156) ==
  x_1156["alternatives_count"] - releaseReleasedCount(x_1156)

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
realizeEmitsNotification(x_1426) == realizePerforms(x_1426)

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
realizeMarksCopy(x_1433) == realizePerforms(x_1433)

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
realizeRecordsOutcome(x_1440) == realizePerforms(x_1440)

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
realizeRetainsEvidence(x_1447) == realizePerforms(x_1447)

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
realizeSynthesizesMemberRow(x_1464) ==
  (realizePerforms(x_1464) /\ ~(x_1464["disband"]))
    /\ ~(x_1464["other_same_account_leaf_remains"])

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
realizeGroupDisbandedRowOnly(x_1475) ==
  realizePerforms(x_1475) /\ x_1475["disband"]

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
realizePresentsRemovedFromAccount(x_1507) ==
  (realizePerforms(x_1507) /\ ~(x_1507["disband"]))
    /\ ~(x_1507["other_same_account_leaf_remains"])

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
realizePresentsNoLongerActiveOnDevice(x_1523) ==
  (realizePerforms(x_1523) /\ x_1523["other_same_account_leaf_remains"])
    /\ ~(x_1523["disband"])

(*
  @type: (({ active_admin: Bool, another_active_admin_remains: Bool, attempt_cancel: Bool, blocked: Bool, canonical_last_active_admin: Bool, convergence_settled: Bool, lifecycle: Int }) => Bool);
*)
cancelAllowed(x_746) == x_746["blocked"] /\ cancelChecksPass(x_746)

(*
  @type: (({ all_valid: Bool, one_consumed_before: Bool, proposals: Seq({ digest: Int, epoch: Int, leaf: Str }), same_leaf: Bool, same_source_epoch: Bool }) => Bool);
*)
retainedAllDistinctFor(x_1077) ==
  retainRequired(x_1077)
    /\ Len((retainedProposalsFor(x_1077)))
      = Len((distinctProposals(x_1077["proposals"])))

(*
  @type: (({ all_valid: Bool, one_consumed_before: Bool, proposals: Seq({ digest: Int, epoch: Int, leaf: Str }), same_leaf: Bool, same_source_epoch: Bool }) => Bool);
*)
retainedDeduplicatedFor(x_1094) ==
  Len((retainedProposalsFor(x_1094)))
      = Len((distinctProposals(x_1094["proposals"])))
    /\ retainRequired(x_1094)

(*
  @type: (({ account_is_admin: Bool, current_leaves: Int, removes_account: Bool }) => Bool);
*)
attemptAccountCommit(x_3553) ==
  LET (*
    @type: (() => { commit_count: Int, input: { account_is_admin: Bool, current_leaves: Int, removes_account: Bool }, obligation_satisfied: Bool, partly_removed: Bool, removed_leaves: Int, removes_admin_entry: Bool });
  *)
  ev ==
    [input |-> x_3553,
      removed_leaves |-> accountRemovedLeaves(x_3553),
      commit_count |-> accountCommitCount(x_3553),
      removes_admin_entry |-> accountRemovesAdminEntry(x_3553),
      partly_removed |-> accountPartlyRemoved(x_3553),
      obligation_satisfied |-> accountObligationSatisfied(x_3553)]
  IN
  s'
      := [
        s EXCEPT
          !["account_commit_events"] = Append(s["account_commit_events"], (ev))
      ]

(*
  @type: (({ current_member: Bool, departing_admin: Bool, on_admin_list_canonical: Bool, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }) => Bool);
*)
attemptCreateSelfRemove(x_3624) ==
  LET (*
    @type: (() => { account_off_admin_list_before_create: Bool, created: Bool, input: { current_member: Bool, departing_admin: Bool, on_admin_list_canonical: Bool, sender_active_admin_source_epoch: Bool, targets_authenticated_sender: Bool }, proposal_valid: Bool });
  *)
  ev ==
    [input |-> x_3624,
      created |-> selfRemoveCreateAllowed(x_3624),
      proposal_valid |-> selfRemoveProposalValid(x_3624),
      account_off_admin_list_before_create |->
        departingAdminOffListBeforeCreate(x_3624)]
  IN
  s' := [ s EXCEPT !["create_events"] = Append(s["create_events"], (ev)) ]

(*
  @type: (({ accepts_leave_request: Bool, another_active_admin_remains: Bool, attempts_remove_admin_account: Bool, canonical_last_active_admin: Bool, designated_another_before_accept: Bool }) => Bool);
*)
attemptLeaveStart(x_3664) ==
  LET (*
    @type: (() => { accepted_leave: Bool, admin_update_valid: Bool, designation_required: Bool, designation_satisfied: Bool, effective_last_admin: Bool, input: { accepts_leave_request: Bool, another_active_admin_remains: Bool, attempts_remove_admin_account: Bool, canonical_last_active_admin: Bool, designated_another_before_accept: Bool }, refused: Bool });
  *)
  ev ==
    [input |-> x_3664,
      effective_last_admin |-> effectiveLastAdmin(x_3664),
      accepted_leave |-> leaveAccepted(x_3664),
      refused |-> leaveRefused(x_3664),
      admin_update_valid |-> leaveAdminUpdateValid(x_3664),
      designation_required |-> leaveDesignationRequired(x_3664),
      designation_satisfied |-> leaveDesignationSatisfied(x_3664)]
  IN
  s' := [ s EXCEPT !["leave_events"] = Append(s["leave_events"], (ev)) ]

(*
  @type: (({ active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }) => Bool);
*)
attemptLeaving(x_3761) ==
  LET (*@type: (() => Bool); *) step_3760 == leavingStepDownPermitted(x_3761) IN
  LET (*@type: (() => Bool); *) permitted == leavingPermitted(x_3761) IN
  LET (*
    @type: (() => { admin_list_after: Set(Str), admin_update_possible: Bool, blocked: Bool, counts_other_epoch_as_current: Bool, denied: Bool, generates_fresh_same_epoch: Bool, input: { active_admin: Bool, admin_list_before: Set(Str), another_active_admin_remains: Bool, attempted_action: Str, generated_current_epoch: Bool, generated_other_epoch: Bool, local_commits_allowed: Bool }, permitted: Bool, publishes_fresh: Bool, retries_existing: Bool, selfremove_would_be_valid: Bool, sends_application_message: Bool, sends_other_commit: Bool, sends_other_proposal: Bool, sends_step_down: Bool, transport_retry_allowed: Bool });
  *)
  ev ==
    [input |-> x_3761,
      blocked |-> leavingBlocked(x_3761),
      permitted |-> permitted,
      denied |-> ~permitted,
      sends_step_down |-> step_3760,
      publishes_fresh |-> leavingFreshPermitted(x_3761),
      retries_existing |-> leavingRetryCurrentPermitted(x_3761),
      transport_retry_allowed |-> leavingTransportRetryPermitted(x_3761),
      counts_other_epoch_as_current |-> leavingCountsOtherEpochAsCurrent(x_3761),
      generates_fresh_same_epoch |-> leavingGeneratesFreshSameEpoch(x_3761),
      sends_application_message |->
        permitted /\ x_3761["attempted_action"] = "application_message",
      sends_other_commit |->
        permitted /\ x_3761["attempted_action"] = "other_commit",
      sends_other_proposal |->
        permitted /\ x_3761["attempted_action"] = "other_proposal",
      selfremove_would_be_valid |-> leavingSelfRemoveValid(x_3761),
      admin_update_possible |-> leavingAdminUpdatePossible(x_3761),
      admin_list_after |->
        IF step_3760
        THEN x_3761["admin_list_before"] \ {(LocalAccount)}
        ELSE x_3761["admin_list_before"]]
  IN
  s' := [ s EXCEPT !["leaving_events"] = Append(s["leaving_events"], (ev)) ]

(*
  @type: (({ consumed_before_prepare: Bool, jitter_ms: Int, lifecycle_permits: Bool, valid_peer_selfremove: Bool }) => Bool);
*)
attemptSchedule(x_3875) ==
  LET (*
    @type: (() => { commit_is_selfremove_only: Bool, input: { consumed_before_prepare: Bool, jitter_ms: Int, lifecycle_permits: Bool, valid_peer_selfremove: Bool }, prepared_commit: Bool, recheck_performed: Bool, scheduled: Bool, scheduled_after_jitter: Bool, waits_for_lifecycle: Bool });
  *)
  ev ==
    [input |-> x_3875,
      scheduled |-> scheduleShouldRun(x_3875),
      scheduled_after_jitter |-> scheduleShouldRun(x_3875),
      waits_for_lifecycle |-> scheduleWaitsForLifecycle(x_3875),
      recheck_performed |-> scheduleRechecksConsumed(x_3875),
      prepared_commit |-> schedulePreparesCommit(x_3875),
      commit_is_selfremove_only |-> schedulePreparesCommit(x_3875)]
  IN
  s' := [ s EXCEPT !["schedule_events"] = Append(s["schedule_events"], (ev)) ]

(*
  @type: (({ arrival: Seq({ digest: Int, epoch: Int, leaf: Str }), consumed_digests: Set(Int) }) => Bool);
*)
attemptSelect(x_4113) ==
  LET (*
    @type: (() => { arrival_order_used: Bool, considered_count: Int, input: { arrival: Seq({ digest: Int, epoch: Int, leaf: Str }), consumed_digests: Set(Int) }, non_selected_processable: Bool, non_selected_stale: Bool, selected_digest: Int });
  *)
  ev ==
    [input |-> x_4113,
      selected_digest |->
        selectionMinDigest(x_4113["arrival"], x_4113["consumed_digests"]),
      considered_count |->
        Len((eligibleProposals(x_4113["arrival"], x_4113["consumed_digests"]))),
      arrival_order_used |-> selectionUsesArrivalOrder(x_4113),
      non_selected_stale |-> selectionMakesStale(x_4113),
      non_selected_processable |-> selectionProcessable(x_4113)]
  IN
  s' := [ s EXCEPT !["select_events"] = Append(s["select_events"], (ev)) ]

(*
  @type: (({ account_has_other_leaf_after: Bool, departing_choice: Str, group_requires_account_devices: Bool, sender_account: Str, sender_current_leaf: Bool, sender_is_active_admin: Bool, target_account: Str, target_current_leaf: Bool, target_is_sender_leaf: Bool }) => Bool);
*)
attemptDevice(x_4181) ==
  LET (*
    @type: (() => { admin_coupling_triggered: Bool, admin_entry_kept: Bool, chosen_path_permitted: Bool, ends_in_removed_condition: Bool, input: { account_has_other_leaf_after: Bool, departing_choice: Str, group_requires_account_devices: Bool, sender_account: Str, sender_current_leaf: Bool, sender_is_active_admin: Bool, target_account: Str, target_current_leaf: Bool, target_is_sender_leaf: Bool }, remove_by_other_device_permitted: Bool, selfremove_alternative_permitted: Bool });
  *)
  ev ==
    [input |-> x_4181,
      remove_by_other_device_permitted |-> deviceRemovePermitted(x_4181),
      selfremove_alternative_permitted |-> deviceSelfRemovePermitted(x_4181),
      chosen_path_permitted |-> deviceChosenPathPermitted(x_4181),
      admin_coupling_triggered |-> deviceAdminCouplingTriggered(x_4181),
      admin_entry_kept |-> deviceAdminEntryKept(x_4181),
      ends_in_removed_condition |-> deviceEndsInRemovedCondition(x_4181)]
  IN
  s' := [ s EXCEPT !["device_events"] = Append(s["device_events"], (ev)) ]

(*
  @type: (({ attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }) => Bool);
*)
attemptRemoved(x_4306) ==
  LET (*@type: (() => Bool); *) forbidden == removedActionForbidden(x_4306) IN
  LET (*
    @type: (() => { action_denied: Bool, action_permitted: Bool, condition: Str, input: { attempted_action: Str, authenticated_local_removal_evidence: Bool, canonical_records_local_removal: Bool, copy_marked_removed: Bool, later_bytes_undecryptable: Bool, trigger: Str }, later_traffic_category: Str, later_traffic_convergence_disposition: Bool, old_epoch_secrets_retained: Bool, present_active: Bool, present_removed: Bool, rejoin_requires_discard_and_fresh_welcome: Bool, removed_condition: Bool, run_convergence_allowed: Bool });
  *)
  ev ==
    [input |-> x_4306,
      removed_condition |-> removedCondition(x_4306),
      present_active |-> removedPresentActive(x_4306),
      present_removed |-> removedPresentRemoved(x_4306),
      condition |-> removedConditionLabel(x_4306),
      action_permitted |-> ~forbidden,
      action_denied |-> forbidden,
      later_traffic_category |-> removedLaterCategory(x_4306),
      later_traffic_convergence_disposition |->
        removedLaterConvergenceDisposition(x_4306),
      run_convergence_allowed |-> removedRunConvergenceAllowed(x_4306),
      old_epoch_secrets_retained |-> removedOldSecretsRetained(x_4306),
      rejoin_requires_discard_and_fresh_welcome |->
        removedRejoinRequiresFresh(x_4306)]
  IN
  s' := [ s EXCEPT !["removed_events"] = Append(s["removed_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomReceiver ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var5 == DOMAIN ReceiverChoices
  IN
  IF __quint_var5 = {}
  THEN {}
  ELSE (__quint_var5 \union {0}) \ {(Len((ReceiverChoices)))}:
    attemptReceiveRemove((ReceiverChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomJitter ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var10 == DOMAIN JitterChoices
  IN
  IF __quint_var10 = {}
  THEN {}
  ELSE (__quint_var10 \union {0}) \ {(Len((JitterChoices)))}:
    attemptJitter((JitterChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomPublish ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var11 == DOMAIN PublishChoices
  IN
  IF __quint_var11 = {}
  THEN {}
  ELSE (__quint_var11 \union {0}) \ {(Len((PublishChoices)))}:
    attemptPublishOutcome((PublishChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomAuthorize ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var12 == DOMAIN AuthorizeChoices
  IN
  IF __quint_var12 = {}
  THEN {}
  ELSE (__quint_var12 \union {0}) \ {(Len((AuthorizeChoices)))}:
    attemptAuthorizeCommit((AuthorizeChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomValidate ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var15 == DOMAIN ValidateChoices
  IN
  IF __quint_var15 = {}
  THEN {}
  ELSE (__quint_var15 \union {0}) \ {(Len((ValidateChoices)))}:
    attemptValidate((ValidateChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
realizeDuplicateSuppressedKeepsOutcome(x_1490) ==
  IF x_1490["disband"]
  THEN realizeRecordsOutcome(x_1490) /\ realizeRetainsEvidence(x_1490)
  ELSE TRUE

(*
  @type: (({ alternatives_count: Int, one_accepted_selected_branch: Bool, ordinary_mls_release_rule: Bool, release_attempted: Bool, source_epoch_outside_horizon_no_ref: Bool }) => Bool);
*)
attemptRelease(x_4065) ==
  LET (*
    @type: (() => { any_retained_alternative_processable: Bool, grounds: Bool, input: { alternatives_count: Int, one_accepted_selected_branch: Bool, ordinary_mls_release_rule: Bool, release_attempted: Bool, source_epoch_outside_horizon_no_ref: Bool }, non_selected_stale: Bool, release_permitted: Bool, release_refused: Bool, released_count: Int, retained_count: Int });
  *)
  ev ==
    [input |-> x_4065,
      grounds |-> releaseGrounds(x_4065),
      release_permitted |-> releasePermitted(x_4065),
      release_refused |-> releaseRefused(x_4065),
      released_count |-> releaseReleasedCount(x_4065),
      retained_count |-> releaseRetainedCount(x_4065),
      non_selected_stale |-> releaseMakesNonSelectedStale(x_4065),
      any_retained_alternative_processable |->
        releaseRetainedProcessable(x_4065)]
  IN
  s' := [ s EXCEPT !["release_events"] = Append(s["release_events"], (ev)) ]

(*
  @type: (({ active_admin: Bool, another_active_admin_remains: Bool, attempt_cancel: Bool, blocked: Bool, canonical_last_active_admin: Bool, convergence_settled: Bool, lifecycle: Int }) => Bool);
*)
attemptCancel(x_3835) ==
  LET (*
    @type: (() => Bool);
  *)
  permitted == cancelAllowed(x_3835) /\ x_3835["attempt_cancel"]
  IN
  LET (*
    @type: (() => Bool);
  *)
  refused == ~(cancelAllowed(x_3835)) /\ x_3835["attempt_cancel"]
  IN
  LET (*
    @type: (() => { admin_update_possible: Bool, cancel_permitted: Bool, cancel_refused: Bool, changes_invitation_decision: Bool, clears_leave_request: Bool, ends_leaving: Bool, input: { active_admin: Bool, another_active_admin_remains: Bool, attempt_cancel: Bool, blocked: Bool, canonical_last_active_admin: Bool, convergence_settled: Bool, lifecycle: Int }, leave_continues: Bool, reason: Str, selfremove_invalid_in_state: Bool, withdraws_published_commits: Bool, withdraws_published_proposals: Bool });
  *)
  ev ==
    [input |-> x_3835,
      cancel_permitted |-> permitted,
      cancel_refused |-> refused,
      leave_continues |-> ~permitted,
      clears_leave_request |-> permitted,
      ends_leaving |-> permitted,
      reason |-> cancelReasonFor(x_3835),
      selfremove_invalid_in_state |-> x_3835["canonical_last_active_admin"],
      admin_update_possible |->
        x_3835["active_admin"] /\ x_3835["another_active_admin_remains"],
      withdraws_published_proposals |-> cancelWithdrawsProposals(x_3835),
      withdraws_published_commits |-> cancelWithdrawsCommits(x_3835),
      changes_invitation_decision |-> cancelChangesInvitation(x_3835)]
  IN
  s' := [ s EXCEPT !["cancel_events"] = Append(s["cancel_events"], (ev)) ]

(*
  @type: (({ all_valid: Bool, one_consumed_before: Bool, proposals: Seq({ digest: Int, epoch: Int, leaf: Str }), same_leaf: Bool, same_source_epoch: Bool }) => Bool);
*)
attemptRetain(x_4022) ==
  LET (*
    @type: (() => Seq({ digest: Int, epoch: Int, leaf: Str }));
  *)
  retained == retainedProposalsFor(x_4022)
  IN
  LET (*
    @type: (() => { all_distinct_retained: Bool, byte_identical_deduplicated: Bool, distinct_count: Int, input: { all_valid: Bool, one_consumed_before: Bool, proposals: Seq({ digest: Int, epoch: Int, leaf: Str }), same_leaf: Bool, same_source_epoch: Bool }, retained: Seq({ digest: Int, epoch: Int, leaf: Str }), retained_count: Int });
  *)
  ev ==
    [input |-> x_4022,
      distinct_count |-> Len((distinctProposals(x_4022["proposals"]))),
      retained |-> retained,
      retained_count |-> Len((retained)),
      all_distinct_retained |-> retainedAllDistinctFor(x_4022),
      byte_identical_deduplicated |-> retainedDeduplicatedFor(x_4022)]
  IN
  s' := [ s EXCEPT !["retain_events"] = Append(s["retain_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomAccountCommit ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var4 == DOMAIN AccountCommitChoices
  IN
  IF __quint_var4 = {}
  THEN {}
  ELSE (__quint_var4 \union {0}) \ {(Len((AccountCommitChoices)))}:
    attemptAccountCommit((AccountCommitChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomCreate ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var6 == DOMAIN CreateChoices
  IN
  IF __quint_var6 = {}
  THEN {}
  ELSE (__quint_var6 \union {0}) \ {(Len((CreateChoices)))}:
    attemptCreateSelfRemove((CreateChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomLeave ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var7 == DOMAIN LeaveChoices
  IN
  IF __quint_var7 = {}
  THEN {}
  ELSE (__quint_var7 \union {0}) \ {(Len((LeaveChoices)))}:
    attemptLeaveStart((LeaveChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomLeaving ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var8 == DOMAIN LeavingChoices
  IN
  IF __quint_var8 = {}
  THEN {}
  ELSE (__quint_var8 \union {0}) \ {(Len((LeavingChoices)))}:
    attemptLeaving((LeavingChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomSchedule ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var9 == DOMAIN ScheduleChoices
  IN
  IF __quint_var9 = {}
  THEN {}
  ELSE (__quint_var9 \union {0}) \ {(Len((ScheduleChoices)))}:
    attemptSchedule((ScheduleChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomSelect ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var14 == DOMAIN SelectChoices
  IN
  IF __quint_var14 = {}
  THEN {}
  ELSE (__quint_var14 \union {0}) \ {(Len((SelectChoices)))}:
    attemptSelect((SelectChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomDevice ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var16 == DOMAIN DeviceChoices
  IN
  IF __quint_var16 = {}
  THEN {}
  ELSE (__quint_var16 \union {0}) \ {(Len((DeviceChoices)))}:
    attemptDevice((DeviceChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomRemoved ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var17 == DOMAIN RemovedChoices
  IN
  IF __quint_var17 = {}
  THEN {}
  ELSE (__quint_var17 \union {0}) \ {(Len((RemovedChoices)))}:
    attemptRemoved((RemovedChoices)[(idx + 1)])

(*
  @type: (({ canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }) => Bool);
*)
attemptRealize(x_4248) ==
  LET (*@type: (() => Bool); *) required == realizeRequired(x_4248) IN
  LET (*@type: (() => Bool); *) performed == realizePerforms(x_4248) IN
  LET (*@type: (() => Bool); *) records == realizeRecordsOutcome(x_4248) IN
  LET (*@type: (() => Bool); *) evidence == realizeRetainsEvidence(x_4248) IN
  LET (*
    @type: (() => { duplicate_row_suppressed_without_discarding_outcome: Bool, emits_self_removed_notification: Bool, group_disbanded_row_only: Bool, input: { canonical_records_local_removal: Bool, copy_marked_removed: Bool, disband: Bool, other_same_account_leaf_remains: Bool, recorded_without_application_observing_notification: Bool, trigger: Str }, marks_copy_removed: Bool, presents_no_longer_active_on_device: Bool, presents_removed_from_account: Bool, realization_required: Bool, realized: Bool, records_membership_outcome: Bool, retains_authenticated_evidence: Bool, synthesizes_member_removal_row: Bool });
  *)
  ev ==
    [input |-> x_4248,
      realization_required |-> required,
      realized |-> performed,
      emits_self_removed_notification |-> realizeEmitsNotification(x_4248),
      marks_copy_removed |-> realizeMarksCopy(x_4248),
      records_membership_outcome |-> records,
      retains_authenticated_evidence |-> evidence,
      synthesizes_member_removal_row |-> realizeSynthesizesMemberRow(x_4248),
      group_disbanded_row_only |-> realizeGroupDisbandedRowOnly(x_4248),
      duplicate_row_suppressed_without_discarding_outcome |->
        realizeDuplicateSuppressedKeepsOutcome(x_4248),
      presents_removed_from_account |->
        realizePresentsRemovedFromAccount(x_4248),
      presents_no_longer_active_on_device |->
        realizePresentsNoLongerActiveOnDevice(x_4248)]
  IN
  s' := [ s EXCEPT !["realize_events"] = Append(s["realize_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomRelease ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var13 == DOMAIN ReleaseChoices
  IN
  IF __quint_var13 = {}
  THEN {}
  ELSE (__quint_var13 \union {0}) \ {(Len((ReleaseChoices)))}:
    attemptRelease((ReleaseChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomCancel ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var18 == DOMAIN CancelChoices
  IN
  IF __quint_var18 = {}
  THEN {}
  ELSE (__quint_var18 \union {0}) \ {(Len((CancelChoices)))}:
    attemptCancel((CancelChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomRetain ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var19 == DOMAIN RetainChoices
  IN
  IF __quint_var19 = {}
  THEN {}
  ELSE (__quint_var19 \union {0}) \ {(Len((RetainChoices)))}:
    attemptRetain((RetainChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomRealize ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var20 == DOMAIN RealizeChoices
  IN
  IF __quint_var20 = {}
  THEN {}
  ELSE (__quint_var20 \union {0}) \ {(Len((RealizeChoices)))}:
    attemptRealize((RealizeChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomAccountCommit
    \/ randomReceiver
    \/ randomCreate
    \/ randomLeave
    \/ randomLeaving
    \/ randomCancel
    \/ randomSchedule
    \/ randomJitter
    \/ randomPublish
    \/ randomAuthorize
    \/ randomRetain
    \/ randomRelease
    \/ randomSelect
    \/ randomValidate
    \/ randomDevice
    \/ randomRealize
    \/ randomRemoved

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
