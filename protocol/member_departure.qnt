// Member departure model: SelfRemove creation/validity, Leaving rules, blocked leaves and cancellation,
// SelfRemove-only commit scheduling/selection/validation/publish failure, removal by another device
// of the same account, and leaf-scoped realization/removed-state behavior.
// Upstream: spec-source/protocol-core/member-departure.md L25-272.
module member_departure {
  import types.* from "./types"

  pure val LocalAccount = "me"

  type Proposal = { leaf: str, epoch: int, digest: int }

  // ---- accounts with several devices (L25-46) ----
  type AccountCommitInput = {
    removes_account: bool,
    current_leaves: int,
    account_is_admin: bool
  }
  type AccountCommitEvent = {
    input: AccountCommitInput,
    removed_leaves: int,
    commit_count: int,
    removes_admin_entry: bool,
    partly_removed: bool,
    obligation_satisfied: bool
  }
  type ReceiverInput = {
    removes_only_some_leaves: bool,
    normal_mls_valid: bool
  }
  type ReceiverEvent = {
    input: ReceiverInput,
    accepted: bool,
    rejected: bool,
    rejected_because_partial: bool,
    classified_as_device_removal: bool,
    receiver_can_know_intent: bool
  }

  // ---- SelfRemove behavior (L48-134) ----
  type CreateInput = {
    current_member: bool,
    departing_admin: bool,
    on_admin_list_canonical: bool,
    targets_authenticated_sender: bool,
    sender_active_admin_source_epoch: bool
  }
  type CreateEvent = {
    input: CreateInput,
    created: bool,
    proposal_valid: bool,
    account_off_admin_list_before_create: bool
  }

  type LeaveInput = {
    canonical_last_active_admin: bool,
    designated_another_before_accept: bool,
    another_active_admin_remains: bool,
    attempts_remove_admin_account: bool,
    accepts_leave_request: bool
  }
  type LeaveEvent = {
    input: LeaveInput,
    effective_last_admin: bool,
    accepted_leave: bool,
    refused: bool,
    admin_update_valid: bool,
    designation_required: bool,
    designation_satisfied: bool
  }

  type LeavingInput = {
    active_admin: bool,
    another_active_admin_remains: bool,
    local_commits_allowed: bool,
    generated_current_epoch: bool,
    generated_other_epoch: bool,
    admin_list_before: Set[str],
    attempted_action: str
  }
  type LeavingEvent = {
    input: LeavingInput,
    blocked: bool,
    permitted: bool,
    denied: bool,
    sends_step_down: bool,
    publishes_fresh: bool,
    retries_existing: bool,
    transport_retry_allowed: bool,
    counts_other_epoch_as_current: bool,
    generates_fresh_same_epoch: bool,
    sends_application_message: bool,
    sends_other_commit: bool,
    sends_other_proposal: bool,
    selfremove_would_be_valid: bool,
    admin_update_possible: bool,
    admin_list_after: Set[str]
  }

  type CancelInput = {
    blocked: bool,
    active_admin: bool,
    another_active_admin_remains: bool,
    lifecycle: int,
    convergence_settled: bool,
    canonical_last_active_admin: bool,
    attempt_cancel: bool
  }
  type CancelEvent = {
    input: CancelInput,
    cancel_permitted: bool,
    cancel_refused: bool,
    leave_continues: bool,
    clears_leave_request: bool,
    ends_leaving: bool,
    reason: str,
    selfremove_invalid_in_state: bool,
    admin_update_possible: bool,
    withdraws_published_proposals: bool,
    withdraws_published_commits: bool,
    changes_invitation_decision: bool
  }

  // ---- SelfRemove commits (L136-176) ----
  type ScheduleInput = {
    valid_peer_selfremove: bool,
    jitter_ms: int,
    lifecycle_permits: bool,
    consumed_before_prepare: bool
  }
  type ScheduleEvent = {
    input: ScheduleInput,
    scheduled: bool,
    scheduled_after_jitter: bool,
    waits_for_lifecycle: bool,
    recheck_performed: bool,
    prepared_commit: bool,
    commit_is_selfremove_only: bool
  }

  type JitterInput = {
    jitter_ms: int,
    base_score: int,
    base_order: int,
    base_identity: int,
    base_duplicate: int,
    base_validation: bool
  }
  type JitterEvent = {
    input: JitterInput,
    scoring: int,
    ordering: int,
    identity: int,
    duplicate: int,
    validation: bool,
    scheduling_jitter: int
  }

  type PublishInput = {
    publish_succeeded: bool,
    pending_present: bool,
    selfremove_valid: bool,
    selfremove_consumed: bool
  }
  type PublishEvent = {
    input: PublishInput,
    pending_present_after: bool,
    selfremove_available: bool,
    applied: bool
  }

  type AuthorizeInput = {
    committer_account: str,
    remaining_member: bool,
    account_authorized_parent: bool,
    sender_is_leaving_member_committing_own: bool,
    complete_state_invariants_hold: bool
  }
  type AuthorizeEvent = {
    input: AuthorizeInput,
    may_commit: bool,
    commits_retained_selfremove: bool,
    elects_deterministic_committer: bool
  }

  type RetainInput = {
    proposals: List[Proposal],
    one_consumed_before: bool,
    same_leaf: bool,
    same_source_epoch: bool,
    all_valid: bool
  }
  type RetainEvent = {
    input: RetainInput,
    distinct_count: int,
    retained: List[Proposal],
    retained_count: int,
    all_distinct_retained: bool,
    byte_identical_deduplicated: bool
  }

  type ReleaseInput = {
    alternatives_count: int,
    one_accepted_selected_branch: bool,
    source_epoch_outside_horizon_no_ref: bool,
    ordinary_mls_release_rule: bool,
    release_attempted: bool
  }
  type ReleaseEvent = {
    input: ReleaseInput,
    grounds: bool,
    release_permitted: bool,
    release_refused: bool,
    released_count: int,
    retained_count: int,
    non_selected_stale: bool,
    any_retained_alternative_processable: bool
  }

  type SelectInput = {
    arrival: List[Proposal],
    consumed_digests: Set[int]
  }
  type SelectEvent = {
    input: SelectInput,
    selected_digest: int,
    considered_count: int,
    arrival_order_used: bool,
    non_selected_stale: bool,
    non_selected_processable: bool
  }

  // ---- SelfRemove-only commit validation (L262-272, L138-140, L159-171) ----
  type ValidateInput = {
    selfremove_ref_count: int,
    other_proposal_type_present: bool,
    targets_authenticated_sender: bool,
    sender_active_admin_source_epoch: bool,
    committer_is_sender_and_target: bool,
    committer_is_current_member: bool,
    normal_mls_valid: bool,
    convergence_checks_pass: bool,
    invalid_individual_proposals: int,
    references_retained_valid_proposals: bool
  }
  type ValidateEvent = {
    input: ValidateInput,
    valid: bool,
    invalid_whole_due_one_invalid: bool
  }

  // ---- removal by another device of the same account (L178-199) ----
  type DeviceInput = {
    group_requires_account_devices: bool,
    sender_current_leaf: bool,
    sender_account: str,
    target_account: str,
    target_current_leaf: bool,
    target_is_sender_leaf: bool,
    sender_is_active_admin: bool,
    account_has_other_leaf_after: bool,
    departing_choice: str
  }
  type DeviceEvent = {
    input: DeviceInput,
    remove_by_other_device_permitted: bool,
    selfremove_alternative_permitted: bool,
    chosen_path_permitted: bool,
    admin_coupling_triggered: bool,
    admin_entry_kept: bool,
    ends_in_removed_condition: bool
  }

  // ---- realizing removal (L201-260) ----
  type RealizeInput = {
    canonical_records_local_removal: bool,
    copy_marked_removed: bool,
    trigger: str,
    recorded_without_application_observing_notification: bool,
    disband: bool,
    other_same_account_leaf_remains: bool
  }
  type RealizeEvent = {
    input: RealizeInput,
    realization_required: bool,
    realized: bool,
    emits_self_removed_notification: bool,
    marks_copy_removed: bool,
    records_membership_outcome: bool,
    retains_authenticated_evidence: bool,
    synthesizes_member_removal_row: bool,
    group_disbanded_row_only: bool,
    duplicate_row_suppressed_without_discarding_outcome: bool,
    presents_removed_from_account: bool,
    presents_no_longer_active_on_device: bool
  }

  type RemovedInput = {
    copy_marked_removed: bool,
    canonical_records_local_removal: bool,
    authenticated_local_removal_evidence: bool,
    later_bytes_undecryptable: bool,
    attempted_action: str,
    trigger: str
  }
  type RemovedEvent = {
    input: RemovedInput,
    removed_condition: bool,
    present_active: bool,
    present_removed: bool,
    condition: str,
    action_permitted: bool,
    action_denied: bool,
    later_traffic_category: str,
    later_traffic_convergence_disposition: bool,
    run_convergence_allowed: bool,
    old_epoch_secrets_retained: bool,
    rejoin_requires_discard_and_fresh_welcome: bool
  }

  type MDState = {
    account_commit_events: List[AccountCommitEvent],
    receiver_events: List[ReceiverEvent],
    create_events: List[CreateEvent],
    leave_events: List[LeaveEvent],
    leaving_events: List[LeavingEvent],
    cancel_events: List[CancelEvent],
    schedule_events: List[ScheduleEvent],
    jitter_events: List[JitterEvent],
    publish_events: List[PublishEvent],
    authorize_events: List[AuthorizeEvent],
    retain_events: List[RetainEvent],
    release_events: List[ReleaseEvent],
    select_events: List[SelectEvent],
    validate_events: List[ValidateEvent],
    device_events: List[DeviceEvent],
    realize_events: List[RealizeEvent],
    removed_events: List[RemovedEvent]
  }

  var s: MDState

  // ---- model decision helpers (properties do not call these) ----

  pure def accountRemovedLeaves(x: AccountCommitInput): int =
    if (x.removes_account) x.current_leaves else 1

  pure def accountCommitCount(x: AccountCommitInput): int = 1

  pure def accountRemovesAdminEntry(x: AccountCommitInput): bool =
    x.removes_account and x.account_is_admin

  pure def accountPartlyRemoved(x: AccountCommitInput): bool =
    x.removes_account and accountRemovedLeaves(x) < x.current_leaves

  pure def accountObligationSatisfied(x: AccountCommitInput): bool =
    not(x.removes_account) or
      (accountRemovedLeaves(x) == x.current_leaves and accountCommitCount(x) == 1 and
        (not(x.account_is_admin) or accountRemovesAdminEntry(x)))

  pure def receiverAccepts(x: ReceiverInput): bool = x.normal_mls_valid

  pure def receiverRejectsBecausePartial(x: ReceiverInput): bool = false

  pure def receiverClassifiesDeviceRemoval(x: ReceiverInput): bool = x.removes_only_some_leaves

  pure def receiverCanKnowIntent(x: ReceiverInput): bool = false

  pure def selfRemoveProposalValid(x: CreateInput): bool =
    x.targets_authenticated_sender and not(x.sender_active_admin_source_epoch)

  pure def selfRemoveCreateAllowed(x: CreateInput): bool =
    x.current_member and not(x.on_admin_list_canonical) and selfRemoveProposalValid(x)

  pure def departingAdminOffListBeforeCreate(x: CreateInput): bool =
    not(x.departing_admin) or not(x.on_admin_list_canonical)

  pure def effectiveLastAdmin(x: LeaveInput): bool =
    x.canonical_last_active_admin and not(x.designated_another_before_accept)

  pure def leaveAccepted(x: LeaveInput): bool =
    x.accepts_leave_request and not(effectiveLastAdmin(x))

  pure def leaveRefused(x: LeaveInput): bool =
    x.accepts_leave_request and effectiveLastAdmin(x)

  pure def leaveAdminUpdateValid(x: LeaveInput): bool =
    x.attempts_remove_admin_account and x.another_active_admin_remains

  pure def leaveDesignationRequired(x: LeaveInput): bool = x.canonical_last_active_admin

  pure def leaveDesignationSatisfied(x: LeaveInput): bool =
    not(x.canonical_last_active_admin) or x.designated_another_before_accept

  pure def leavingBlocked(x: LeavingInput): bool =
    x.active_admin and not(x.another_active_admin_remains)

  pure def leavingStepDownPermitted(x: LeavingInput): bool =
    x.active_admin and x.another_active_admin_remains and x.attempted_action == "step_down"

  pure def leavingFreshPermitted(x: LeavingInput): bool =
    not(x.active_admin) and not(x.generated_current_epoch) and x.local_commits_allowed and
      x.attempted_action == "selfremove_fresh"

  pure def leavingRetryCurrentPermitted(x: LeavingInput): bool =
    not(x.active_admin) and x.generated_current_epoch and
      x.attempted_action == "selfremove_retry_current"

  pure def leavingTransportRetryPermitted(x: LeavingInput): bool =
    (x.attempted_action == "transport_retry_current" and x.generated_current_epoch) or
      (x.attempted_action == "transport_retry_other_epoch" and x.generated_other_epoch)

  pure def leavingWaitPermitted(x: LeavingInput): bool = x.attempted_action == "wait"

  pure def leavingPermitted(x: LeavingInput): bool =
    leavingStepDownPermitted(x) or leavingFreshPermitted(x) or leavingRetryCurrentPermitted(x) or
      leavingTransportRetryPermitted(x) or leavingWaitPermitted(x)

  pure def leavingCountsOtherEpochAsCurrent(x: LeavingInput): bool = false

  pure def leavingGeneratesFreshSameEpoch(x: LeavingInput): bool =
    leavingFreshPermitted(x) and x.generated_current_epoch

  pure def leavingSelfRemoveValid(x: LeavingInput): bool = not(x.active_admin)

  pure def leavingAdminUpdatePossible(x: LeavingInput): bool =
    x.active_admin and x.another_active_admin_remains

  pure def cancelChecksPass(x: CancelInput): bool =
    x.lifecycle == Stable and x.convergence_settled and x.canonical_last_active_admin

  pure def cancelAllowed(x: CancelInput): bool = x.blocked and cancelChecksPass(x)

  pure def cancelReasonFor(x: CancelInput): str =
    if (not(x.attempt_cancel)) "no_cancel_attempt"
    else if (not(x.blocked)) "not_blocked"
    else if (x.lifecycle != Stable) "lifecycle_not_stable"
    else if (not(x.convergence_settled)) "convergence_not_settled"
    else if (not(x.canonical_last_active_admin)) "not_last_active_admin"
    else "cancelled"

  pure def cancelWithdrawsProposals(x: CancelInput): bool = false

  pure def cancelWithdrawsCommits(x: CancelInput): bool = false

  pure def cancelChangesInvitation(x: CancelInput): bool = false

  pure def scheduleShouldRun(x: ScheduleInput): bool =
    x.valid_peer_selfremove and x.lifecycle_permits

  pure def scheduleWaitsForLifecycle(x: ScheduleInput): bool =
    x.valid_peer_selfremove and not(x.lifecycle_permits)

  pure def scheduleRechecksConsumed(x: ScheduleInput): bool = x.valid_peer_selfremove

  pure def schedulePreparesCommit(x: ScheduleInput): bool =
    scheduleShouldRun(x) and not(x.consumed_before_prepare)

  pure def jitterScoring(x: JitterInput): int = x.base_score

  pure def jitterOrdering(x: JitterInput): int = x.base_order

  pure def jitterIdentity(x: JitterInput): int = x.base_identity

  pure def jitterDuplicate(x: JitterInput): int = x.base_duplicate

  pure def jitterValidation(x: JitterInput): bool = x.base_validation

  pure def jitterScheduling(x: JitterInput): int = x.jitter_ms

  pure def publishPendingAfter(x: PublishInput): bool =
    if (x.publish_succeeded) x.pending_present else false

  pure def publishApplied(x: PublishInput): bool = x.publish_succeeded and x.pending_present

  pure def publishSelfRemoveAvailable(x: PublishInput): bool =
    not(x.publish_succeeded) and x.selfremove_valid and not(x.selfremove_consumed)

  pure def authorizeMayCommit(x: AuthorizeInput): bool =
    x.remaining_member and x.account_authorized_parent and
      not(x.sender_is_leaving_member_committing_own) and x.complete_state_invariants_hold

  pure def authorizeElectsCommitter(x: AuthorizeInput): bool = false

  pure def distinctProposals(ps: List[Proposal]): List[Proposal] =
    ps.indices().fold(List(), (acc, i) =>
      if (acc.indices().exists(j => acc.nth(j).leaf == ps.nth(i).leaf and acc.nth(j).epoch == ps.nth(i).epoch and acc.nth(j).digest == ps.nth(i).digest)) acc else acc.append(ps.nth(i)))

  pure def retainRequired(x: RetainInput): bool =
    x.same_leaf and x.same_source_epoch and x.all_valid and not(x.one_consumed_before)

  pure def retainedProposalsFor(x: RetainInput): List[Proposal] =
    if (retainRequired(x)) distinctProposals(x.proposals) else List()

  pure def retainedAllDistinctFor(x: RetainInput): bool =
    retainRequired(x) and retainedProposalsFor(x).length() == distinctProposals(x.proposals).length()

  pure def retainedDeduplicatedFor(x: RetainInput): bool =
    retainedProposalsFor(x).length() == distinctProposals(x.proposals).length() and retainRequired(x)

  pure def releaseGrounds(x: ReleaseInput): bool =
    x.one_accepted_selected_branch or x.source_epoch_outside_horizon_no_ref or x.ordinary_mls_release_rule

  pure def releasePermitted(x: ReleaseInput): bool = releaseGrounds(x)

  pure def releaseRefused(x: ReleaseInput): bool =
    x.release_attempted and not(releaseGrounds(x))

  pure def releaseReleasedCount(x: ReleaseInput): int =
    if (x.release_attempted and releaseGrounds(x)) x.alternatives_count else 0

  pure def releaseRetainedCount(x: ReleaseInput): int =
    x.alternatives_count - releaseReleasedCount(x)

  pure def releaseMakesNonSelectedStale(x: ReleaseInput): bool = false

  pure def releaseRetainedProcessable(x: ReleaseInput): bool = true

  pure def eligibleProposals(arrival: List[Proposal], consumed: Set[int]): List[Proposal] =
    arrival.indices().fold(List(), (acc, i) => if (consumed.contains(arrival.nth(i).digest)) acc else acc.append(arrival.nth(i)))

  pure def selectionMinDigest(arrival: List[Proposal], consumed: Set[int]): int = {
    val elig = eligibleProposals(arrival, consumed)
    if (elig.length() == 0) -1 else elig.indices().fold(999999, (acc, j) => if (elig.nth(j).digest < acc) elig.nth(j).digest else acc)
  }

  pure def selectionUsesArrivalOrder(x: SelectInput): bool = false

  pure def selectionMakesStale(x: SelectInput): bool = false

  pure def selectionProcessable(x: SelectInput): bool = true

  pure def validationValid(x: ValidateInput): bool =
    x.selfremove_ref_count > 0 and not(x.other_proposal_type_present) and
      x.targets_authenticated_sender and not(x.sender_active_admin_source_epoch) and
      not(x.committer_is_sender_and_target) and x.committer_is_current_member and
      x.normal_mls_valid and x.convergence_checks_pass and
      x.invalid_individual_proposals == 0 and x.references_retained_valid_proposals

  pure def validationInvalidWhole(x: ValidateInput): bool =
    x.invalid_individual_proposals > 0

  pure def deviceRemovePermitted(x: DeviceInput): bool =
    x.group_requires_account_devices and x.sender_current_leaf and
      x.sender_account == x.target_account and x.target_current_leaf and
      not(x.target_is_sender_leaf) and x.account_has_other_leaf_after

  pure def deviceSelfRemovePermitted(x: DeviceInput): bool =
    x.sender_current_leaf and not(x.sender_is_active_admin)

  pure def deviceChosenPathPermitted(x: DeviceInput): bool =
    if (x.departing_choice == "selfremove") deviceSelfRemovePermitted(x)
    else deviceRemovePermitted(x)

  pure def deviceAdminCouplingTriggered(x: DeviceInput): bool = false

  pure def deviceAdminEntryKept(x: DeviceInput): bool = true

  pure def deviceEndsInRemovedCondition(x: DeviceInput): bool = true

  pure def realizeRequired(x: RealizeInput): bool =
    x.canonical_records_local_removal and not(x.copy_marked_removed)

  pure def realizePerforms(x: RealizeInput): bool = realizeRequired(x)

  pure def realizeEmitsNotification(x: RealizeInput): bool = realizePerforms(x)

  pure def realizeMarksCopy(x: RealizeInput): bool = realizePerforms(x)

  pure def realizeRecordsOutcome(x: RealizeInput): bool = realizePerforms(x)

  pure def realizeRetainsEvidence(x: RealizeInput): bool = realizePerforms(x)

  pure def realizeSynthesizesMemberRow(x: RealizeInput): bool =
    realizePerforms(x) and not(x.disband) and not(x.other_same_account_leaf_remains)

  pure def realizeGroupDisbandedRowOnly(x: RealizeInput): bool =
    realizePerforms(x) and x.disband

  pure def realizeDuplicateSuppressedKeepsOutcome(x: RealizeInput): bool =
    if (x.disband) realizeRecordsOutcome(x) and realizeRetainsEvidence(x) else true

  pure def realizePresentsRemovedFromAccount(x: RealizeInput): bool =
    realizePerforms(x) and not(x.disband) and not(x.other_same_account_leaf_remains)

  pure def realizePresentsNoLongerActiveOnDevice(x: RealizeInput): bool =
    realizePerforms(x) and x.other_same_account_leaf_remains and not(x.disband)

  pure def removedCondition(x: RemovedInput): bool =
    x.copy_marked_removed or x.canonical_records_local_removal or
      x.authenticated_local_removal_evidence

  pure def removedEvidencePresent(x: RemovedInput): bool =
    x.copy_marked_removed or x.canonical_records_local_removal or
      x.authenticated_local_removal_evidence

  pure def removedPresentActive(x: RemovedInput): bool =
    not(removedCondition(x)) and not(x.later_bytes_undecryptable)

  pure def removedPresentRemoved(x: RemovedInput): bool = removedEvidencePresent(x)

  pure def removedConditionLabel(x: RemovedInput): str =
    if (removedEvidencePresent(x)) "removed"
    else if (x.later_bytes_undecryptable) "missing_history_repair"
    else "active"

  pure def removedActionForbidden(x: RemovedInput): bool =
    removedCondition(x) and
      (x.attempted_action == "prepare_commit" or x.attempted_action == "publish_proposal" or
        x.attempted_action == "publish_commit" or x.attempted_action == "send_application_message" or
        x.attempted_action == "present_active" or x.attempted_action == "run_convergence" or
        x.attempted_action == "retain_old_epoch_secret" or x.attempted_action == "rejoin_without_discard")

  pure def removedLaterCategory(x: RemovedInput): str =
    if (removedCondition(x) and x.trigger == "later_traffic") "unknown_group" else "none"

  pure def removedLaterConvergenceDisposition(x: RemovedInput): bool = false

  pure def removedRunConvergenceAllowed(x: RemovedInput): bool = not(removedCondition(x))

  pure def removedOldSecretsRetained(x: RemovedInput): bool = false

  pure def removedRejoinRequiresFresh(x: RemovedInput): bool = true

  // ---- template lists ----

  pure val AccountCommitChoices: List[AccountCommitInput] = List(
    { removes_account: true, current_leaves: 2, account_is_admin: true },
    { removes_account: true, current_leaves: 2, account_is_admin: false },
    { removes_account: true, current_leaves: 3, account_is_admin: true },
    { removes_account: false, current_leaves: 2, account_is_admin: true }
  )

  pure val ReceiverChoices: List[ReceiverInput] = List(
    { removes_only_some_leaves: true, normal_mls_valid: true },
    { removes_only_some_leaves: true, normal_mls_valid: false },
    { removes_only_some_leaves: false, normal_mls_valid: true },
    { removes_only_some_leaves: false, normal_mls_valid: false }
  )

  pure val CreateChoices: List[CreateInput] = List(
    { current_member: true, departing_admin: false, on_admin_list_canonical: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: false },
    { current_member: true, departing_admin: true, on_admin_list_canonical: true, targets_authenticated_sender: true, sender_active_admin_source_epoch: true },
    { current_member: true, departing_admin: true, on_admin_list_canonical: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: false },
    { current_member: true, departing_admin: false, on_admin_list_canonical: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: true },
    { current_member: true, departing_admin: false, on_admin_list_canonical: false, targets_authenticated_sender: false, sender_active_admin_source_epoch: false },
    { current_member: false, departing_admin: false, on_admin_list_canonical: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: false }
  )

  pure val LeaveChoices: List[LeaveInput] = List(
    { canonical_last_active_admin: false, designated_another_before_accept: false, another_active_admin_remains: true, attempts_remove_admin_account: true, accepts_leave_request: true },
    { canonical_last_active_admin: true, designated_another_before_accept: false, another_active_admin_remains: false, attempts_remove_admin_account: true, accepts_leave_request: true },
    { canonical_last_active_admin: true, designated_another_before_accept: true, another_active_admin_remains: true, attempts_remove_admin_account: true, accepts_leave_request: true },
    { canonical_last_active_admin: true, designated_another_before_accept: false, another_active_admin_remains: false, attempts_remove_admin_account: true, accepts_leave_request: false },
    { canonical_last_active_admin: false, designated_another_before_accept: false, another_active_admin_remains: true, attempts_remove_admin_account: false, accepts_leave_request: true }
  )

  pure val LeavingChoices: List[LeavingInput] = List(
    { active_admin: true, another_active_admin_remains: true, local_commits_allowed: true, generated_current_epoch: false, generated_other_epoch: false, admin_list_before: Set("me", "admin2"), attempted_action: "step_down" },
    { active_admin: true, another_active_admin_remains: true, local_commits_allowed: true, generated_current_epoch: false, generated_other_epoch: false, admin_list_before: Set("me", "admin2"), attempted_action: "application_message" },
    { active_admin: true, another_active_admin_remains: true, local_commits_allowed: true, generated_current_epoch: false, generated_other_epoch: false, admin_list_before: Set("me", "admin2"), attempted_action: "selfremove_fresh" },
    { active_admin: true, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: false, generated_other_epoch: true, admin_list_before: Set("me"), attempted_action: "transport_retry_other_epoch" },
    { active_admin: true, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: false, generated_other_epoch: true, admin_list_before: Set("me"), attempted_action: "selfremove_fresh" },
    { active_admin: true, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: false, generated_other_epoch: true, admin_list_before: Set("me"), attempted_action: "step_down" },
    { active_admin: true, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: false, generated_other_epoch: false, admin_list_before: Set("me"), attempted_action: "application_message" },
    { active_admin: false, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: true, generated_other_epoch: false, admin_list_before: Set("admin2"), attempted_action: "selfremove_retry_current" },
    { active_admin: false, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: true, generated_other_epoch: false, admin_list_before: Set("admin2"), attempted_action: "selfremove_fresh" },
    { active_admin: false, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: false, generated_other_epoch: true, admin_list_before: Set("admin2"), attempted_action: "selfremove_fresh" },
    { active_admin: false, another_active_admin_remains: false, local_commits_allowed: false, generated_current_epoch: false, generated_other_epoch: true, admin_list_before: Set("admin2"), attempted_action: "selfremove_fresh" },
    { active_admin: false, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: false, generated_other_epoch: false, admin_list_before: Set("admin2"), attempted_action: "selfremove_retry_current" },
    { active_admin: false, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: false, generated_other_epoch: true, admin_list_before: Set("admin2"), attempted_action: "selfremove_retry_other" },
    { active_admin: false, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: true, generated_other_epoch: false, admin_list_before: Set("admin2"), attempted_action: "transport_retry_current" },
    { active_admin: false, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: true, generated_other_epoch: false, admin_list_before: Set("admin2"), attempted_action: "other_commit" },
    { active_admin: false, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: true, generated_other_epoch: false, admin_list_before: Set("admin2"), attempted_action: "other_proposal" },
    { active_admin: false, another_active_admin_remains: false, local_commits_allowed: true, generated_current_epoch: false, generated_other_epoch: false, admin_list_before: Set("admin2"), attempted_action: "wait" },
    { active_admin: true, another_active_admin_remains: true, local_commits_allowed: true, generated_current_epoch: true, generated_other_epoch: false, admin_list_before: Set("me", "admin2"), attempted_action: "selfremove_retry_current" }
  )

  pure val CancelChoices: List[CancelInput] = List(
    { blocked: true, active_admin: true, another_active_admin_remains: false, lifecycle: Stable, convergence_settled: true, canonical_last_active_admin: true, attempt_cancel: true },
    { blocked: true, active_admin: true, another_active_admin_remains: false, lifecycle: PendingPublish, convergence_settled: true, canonical_last_active_admin: true, attempt_cancel: true },
    { blocked: true, active_admin: true, another_active_admin_remains: false, lifecycle: Stable, convergence_settled: false, canonical_last_active_admin: true, attempt_cancel: true },
    { blocked: true, active_admin: true, another_active_admin_remains: false, lifecycle: Stable, convergence_settled: true, canonical_last_active_admin: false, attempt_cancel: true },
    { blocked: false, active_admin: true, another_active_admin_remains: true, lifecycle: Stable, convergence_settled: true, canonical_last_active_admin: false, attempt_cancel: true },
    { blocked: false, active_admin: false, another_active_admin_remains: false, lifecycle: Stable, convergence_settled: true, canonical_last_active_admin: false, attempt_cancel: true },
    { blocked: true, active_admin: true, another_active_admin_remains: false, lifecycle: Stable, convergence_settled: true, canonical_last_active_admin: true, attempt_cancel: false }
  )

  pure val ScheduleChoices: List[ScheduleInput] = List(
    { valid_peer_selfremove: true, jitter_ms: 50, lifecycle_permits: true, consumed_before_prepare: false },
    { valid_peer_selfremove: true, jitter_ms: 200, lifecycle_permits: false, consumed_before_prepare: false },
    { valid_peer_selfremove: true, jitter_ms: 100, lifecycle_permits: true, consumed_before_prepare: true },
    { valid_peer_selfremove: false, jitter_ms: 0, lifecycle_permits: true, consumed_before_prepare: false },
    { valid_peer_selfremove: true, jitter_ms: 75, lifecycle_permits: false, consumed_before_prepare: true }
  )

  pure val JitterChoices: List[JitterInput] = List(
    { jitter_ms: 37, base_score: 5, base_order: 2, base_identity: 101, base_duplicate: 0, base_validation: true },
    { jitter_ms: 0, base_score: 5, base_order: 2, base_identity: 101, base_duplicate: 0, base_validation: true },
    { jitter_ms: 900, base_score: 1, base_order: 9, base_identity: 55, base_duplicate: 1, base_validation: false }
  )

  pure val PublishChoices: List[PublishInput] = List(
    { publish_succeeded: false, pending_present: true, selfremove_valid: true, selfremove_consumed: false },
    { publish_succeeded: false, pending_present: true, selfremove_valid: true, selfremove_consumed: true },
    { publish_succeeded: false, pending_present: true, selfremove_valid: false, selfremove_consumed: false },
    { publish_succeeded: true, pending_present: true, selfremove_valid: true, selfremove_consumed: false }
  )

  pure val AuthorizeChoices: List[AuthorizeInput] = List(
    { committer_account: "A", remaining_member: true, account_authorized_parent: true, sender_is_leaving_member_committing_own: false, complete_state_invariants_hold: true },
    { committer_account: "B", remaining_member: true, account_authorized_parent: true, sender_is_leaving_member_committing_own: false, complete_state_invariants_hold: true },
    { committer_account: "A", remaining_member: true, account_authorized_parent: true, sender_is_leaving_member_committing_own: false, complete_state_invariants_hold: false },
    { committer_account: "A", remaining_member: false, account_authorized_parent: true, sender_is_leaving_member_committing_own: false, complete_state_invariants_hold: true },
    { committer_account: "A", remaining_member: true, account_authorized_parent: false, sender_is_leaving_member_committing_own: false, complete_state_invariants_hold: true },
    { committer_account: "A", remaining_member: true, account_authorized_parent: true, sender_is_leaving_member_committing_own: true, complete_state_invariants_hold: true }
  )

  pure val ProposalP1 = { leaf: "leaf1", epoch: 4, digest: 100 }
  pure val ProposalP2 = { leaf: "leaf1", epoch: 4, digest: 200 }
  pure val ProposalP3 = { leaf: "leaf1", epoch: 4, digest: 300 }

  pure val RetainChoices: List[RetainInput] = List(
    { proposals: List(ProposalP1, ProposalP2), one_consumed_before: false, same_leaf: true, same_source_epoch: true, all_valid: true },
    { proposals: List(ProposalP1, ProposalP2, ProposalP1), one_consumed_before: false, same_leaf: true, same_source_epoch: true, all_valid: true },
    { proposals: List(ProposalP1, ProposalP2, ProposalP3), one_consumed_before: false, same_leaf: true, same_source_epoch: true, all_valid: true },
    { proposals: List(ProposalP1, ProposalP2), one_consumed_before: true, same_leaf: true, same_source_epoch: true, all_valid: true },
    { proposals: List(ProposalP1, ProposalP2), one_consumed_before: false, same_leaf: false, same_source_epoch: true, all_valid: true }
  )

  pure val ReleaseChoices: List[ReleaseInput] = List(
    { alternatives_count: 3, one_accepted_selected_branch: true, source_epoch_outside_horizon_no_ref: false, ordinary_mls_release_rule: false, release_attempted: true },
    { alternatives_count: 2, one_accepted_selected_branch: false, source_epoch_outside_horizon_no_ref: true, ordinary_mls_release_rule: false, release_attempted: true },
    { alternatives_count: 2, one_accepted_selected_branch: false, source_epoch_outside_horizon_no_ref: false, ordinary_mls_release_rule: true, release_attempted: true },
    { alternatives_count: 3, one_accepted_selected_branch: false, source_epoch_outside_horizon_no_ref: false, ordinary_mls_release_rule: false, release_attempted: true },
    { alternatives_count: 2, one_accepted_selected_branch: false, source_epoch_outside_horizon_no_ref: false, ordinary_mls_release_rule: false, release_attempted: false },
    { alternatives_count: 1, one_accepted_selected_branch: true, source_epoch_outside_horizon_no_ref: false, ordinary_mls_release_rule: false, release_attempted: false }
  )

  pure val SelectChoices: List[SelectInput] = List(
    { arrival: List({ leaf: "leaf1", epoch: 4, digest: 9 }, { leaf: "leaf1", epoch: 4, digest: 2 }, { leaf: "leaf1", epoch: 4, digest: 5 }), consumed_digests: Set() },
    { arrival: List({ leaf: "leaf1", epoch: 4, digest: 2 }, { leaf: "leaf1", epoch: 4, digest: 5 }, { leaf: "leaf1", epoch: 4, digest: 9 }), consumed_digests: Set() },
    { arrival: List({ leaf: "leaf1", epoch: 4, digest: 10 }, { leaf: "leaf1", epoch: 4, digest: 7 }, { leaf: "leaf1", epoch: 4, digest: 8 }), consumed_digests: Set(7) },
    { arrival: List({ leaf: "leaf1", epoch: 4, digest: 4 }), consumed_digests: Set(4) },
    { arrival: List({ leaf: "leaf1", epoch: 4, digest: 11 }, { leaf: "leaf1", epoch: 4, digest: 3 }, { leaf: "leaf1", epoch: 4, digest: 6 }), consumed_digests: Set(11) }
  )

  pure val ValidateChoices: List[ValidateInput] = List(
    { selfremove_ref_count: 1, other_proposal_type_present: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: false, committer_is_sender_and_target: false, committer_is_current_member: true, normal_mls_valid: true, convergence_checks_pass: true, invalid_individual_proposals: 0, references_retained_valid_proposals: true },
    { selfremove_ref_count: 0, other_proposal_type_present: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: false, committer_is_sender_and_target: false, committer_is_current_member: true, normal_mls_valid: true, convergence_checks_pass: true, invalid_individual_proposals: 0, references_retained_valid_proposals: true },
    { selfremove_ref_count: 1, other_proposal_type_present: true, targets_authenticated_sender: true, sender_active_admin_source_epoch: false, committer_is_sender_and_target: false, committer_is_current_member: true, normal_mls_valid: true, convergence_checks_pass: true, invalid_individual_proposals: 0, references_retained_valid_proposals: true },
    { selfremove_ref_count: 1, other_proposal_type_present: false, targets_authenticated_sender: false, sender_active_admin_source_epoch: false, committer_is_sender_and_target: false, committer_is_current_member: true, normal_mls_valid: true, convergence_checks_pass: true, invalid_individual_proposals: 0, references_retained_valid_proposals: true },
    { selfremove_ref_count: 1, other_proposal_type_present: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: true, committer_is_sender_and_target: false, committer_is_current_member: true, normal_mls_valid: true, convergence_checks_pass: true, invalid_individual_proposals: 0, references_retained_valid_proposals: true },
    { selfremove_ref_count: 1, other_proposal_type_present: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: false, committer_is_sender_and_target: true, committer_is_current_member: true, normal_mls_valid: true, convergence_checks_pass: true, invalid_individual_proposals: 0, references_retained_valid_proposals: true },
    { selfremove_ref_count: 1, other_proposal_type_present: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: false, committer_is_sender_and_target: false, committer_is_current_member: false, normal_mls_valid: true, convergence_checks_pass: true, invalid_individual_proposals: 0, references_retained_valid_proposals: true },
    { selfremove_ref_count: 1, other_proposal_type_present: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: false, committer_is_sender_and_target: false, committer_is_current_member: true, normal_mls_valid: false, convergence_checks_pass: true, invalid_individual_proposals: 0, references_retained_valid_proposals: true },
    { selfremove_ref_count: 1, other_proposal_type_present: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: false, committer_is_sender_and_target: false, committer_is_current_member: true, normal_mls_valid: true, convergence_checks_pass: false, invalid_individual_proposals: 0, references_retained_valid_proposals: true },
    { selfremove_ref_count: 1, other_proposal_type_present: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: false, committer_is_sender_and_target: false, committer_is_current_member: true, normal_mls_valid: true, convergence_checks_pass: true, invalid_individual_proposals: 1, references_retained_valid_proposals: true },
    { selfremove_ref_count: 1, other_proposal_type_present: false, targets_authenticated_sender: true, sender_active_admin_source_epoch: false, committer_is_sender_and_target: false, committer_is_current_member: true, normal_mls_valid: true, convergence_checks_pass: true, invalid_individual_proposals: 0, references_retained_valid_proposals: false }
  )

  pure val DeviceChoices: List[DeviceInput] = List(
    { group_requires_account_devices: true, sender_current_leaf: true, sender_account: "acctA", target_account: "acctA", target_current_leaf: true, target_is_sender_leaf: false, sender_is_active_admin: false, account_has_other_leaf_after: true, departing_choice: "remove_by_other_device" },
    { group_requires_account_devices: true, sender_current_leaf: true, sender_account: "acctA", target_account: "acctA", target_current_leaf: true, target_is_sender_leaf: false, sender_is_active_admin: true, account_has_other_leaf_after: true, departing_choice: "remove_by_other_device" },
    { group_requires_account_devices: false, sender_current_leaf: true, sender_account: "acctA", target_account: "acctA", target_current_leaf: true, target_is_sender_leaf: false, sender_is_active_admin: false, account_has_other_leaf_after: true, departing_choice: "remove_by_other_device" },
    { group_requires_account_devices: true, sender_current_leaf: true, sender_account: "acctA", target_account: "acctA", target_current_leaf: true, target_is_sender_leaf: true, sender_is_active_admin: false, account_has_other_leaf_after: true, departing_choice: "remove_by_other_device" },
    { group_requires_account_devices: true, sender_current_leaf: true, sender_account: "acctA", target_account: "acctB", target_current_leaf: true, target_is_sender_leaf: false, sender_is_active_admin: false, account_has_other_leaf_after: true, departing_choice: "remove_by_other_device" },
    { group_requires_account_devices: true, sender_current_leaf: true, sender_account: "acctA", target_account: "acctA", target_current_leaf: true, target_is_sender_leaf: false, sender_is_active_admin: false, account_has_other_leaf_after: false, departing_choice: "remove_by_other_device" },
    { group_requires_account_devices: true, sender_current_leaf: true, sender_account: "acctA", target_account: "acctA", target_current_leaf: true, target_is_sender_leaf: true, sender_is_active_admin: false, account_has_other_leaf_after: true, departing_choice: "selfremove" },
    { group_requires_account_devices: true, sender_current_leaf: true, sender_account: "acctA", target_account: "acctA", target_current_leaf: true, target_is_sender_leaf: true, sender_is_active_admin: true, account_has_other_leaf_after: true, departing_choice: "selfremove" },
    { group_requires_account_devices: true, sender_current_leaf: false, sender_account: "acctA", target_account: "acctA", target_current_leaf: true, target_is_sender_leaf: false, sender_is_active_admin: false, account_has_other_leaf_after: true, departing_choice: "remove_by_other_device" },
    { group_requires_account_devices: true, sender_current_leaf: false, sender_account: "acctA", target_account: "acctA", target_current_leaf: true, target_is_sender_leaf: true, sender_is_active_admin: false, account_has_other_leaf_after: true, departing_choice: "selfremove" }
  )

  pure val RealizeChoices: List[RealizeInput] = List(
    { canonical_records_local_removal: true, copy_marked_removed: false, trigger: "apply", recorded_without_application_observing_notification: false, disband: false, other_same_account_leaf_remains: false },
    { canonical_records_local_removal: true, copy_marked_removed: false, trigger: "restore", recorded_without_application_observing_notification: true, disband: false, other_same_account_leaf_remains: false },
    { canonical_records_local_removal: true, copy_marked_removed: false, trigger: "load", recorded_without_application_observing_notification: true, disband: true, other_same_account_leaf_remains: false },
    { canonical_records_local_removal: true, copy_marked_removed: false, trigger: "process_retained_copy", recorded_without_application_observing_notification: false, disband: true, other_same_account_leaf_remains: true },
    { canonical_records_local_removal: true, copy_marked_removed: false, trigger: "apply", recorded_without_application_observing_notification: false, disband: false, other_same_account_leaf_remains: true },
    { canonical_records_local_removal: true, copy_marked_removed: true, trigger: "load", recorded_without_application_observing_notification: false, disband: false, other_same_account_leaf_remains: false },
    { canonical_records_local_removal: false, copy_marked_removed: false, trigger: "apply", recorded_without_application_observing_notification: false, disband: false, other_same_account_leaf_remains: false }
  )

  pure val RemovedChoices: List[RemovedInput] = List(
    { copy_marked_removed: false, canonical_records_local_removal: true, authenticated_local_removal_evidence: true, later_bytes_undecryptable: true, attempted_action: "present_active", trigger: "later_traffic" },
    { copy_marked_removed: true, canonical_records_local_removal: false, authenticated_local_removal_evidence: true, later_bytes_undecryptable: false, attempted_action: "prepare_commit", trigger: "ordinary" },
    { copy_marked_removed: true, canonical_records_local_removal: false, authenticated_local_removal_evidence: true, later_bytes_undecryptable: false, attempted_action: "publish_proposal", trigger: "ordinary" },
    { copy_marked_removed: true, canonical_records_local_removal: false, authenticated_local_removal_evidence: true, later_bytes_undecryptable: false, attempted_action: "publish_commit", trigger: "ordinary" },
    { copy_marked_removed: true, canonical_records_local_removal: false, authenticated_local_removal_evidence: true, later_bytes_undecryptable: false, attempted_action: "send_application_message", trigger: "ordinary" },
    { copy_marked_removed: true, canonical_records_local_removal: false, authenticated_local_removal_evidence: true, later_bytes_undecryptable: false, attempted_action: "run_convergence", trigger: "ordinary" },
    { copy_marked_removed: true, canonical_records_local_removal: false, authenticated_local_removal_evidence: true, later_bytes_undecryptable: false, attempted_action: "retain_old_epoch_secret", trigger: "ordinary" },
    { copy_marked_removed: true, canonical_records_local_removal: false, authenticated_local_removal_evidence: true, later_bytes_undecryptable: false, attempted_action: "rejoin_without_discard", trigger: "ordinary" },
    { copy_marked_removed: false, canonical_records_local_removal: true, authenticated_local_removal_evidence: true, later_bytes_undecryptable: false, attempted_action: "retain_history", trigger: "ordinary" },
    { copy_marked_removed: false, canonical_records_local_removal: true, authenticated_local_removal_evidence: true, later_bytes_undecryptable: false, attempted_action: "discard_copy", trigger: "ordinary" },
    { copy_marked_removed: false, canonical_records_local_removal: true, authenticated_local_removal_evidence: true, later_bytes_undecryptable: false, attempted_action: "classify_later_traffic", trigger: "later_traffic" },
    { copy_marked_removed: false, canonical_records_local_removal: false, authenticated_local_removal_evidence: false, later_bytes_undecryptable: true, attempted_action: "present_removed", trigger: "later_traffic" },
    { copy_marked_removed: false, canonical_records_local_removal: false, authenticated_local_removal_evidence: false, later_bytes_undecryptable: false, attempted_action: "present_active", trigger: "ordinary" },
    { copy_marked_removed: true, canonical_records_local_removal: false, authenticated_local_removal_evidence: true, later_bytes_undecryptable: false, attempted_action: "retain_history", trigger: "ordinary" }
  )

  action init = all {
    s' = {
      account_commit_events: List(),
      receiver_events: List(),
      create_events: List(),
      leave_events: List(),
      leaving_events: List(),
      cancel_events: List(),
      schedule_events: List(),
      jitter_events: List(),
      publish_events: List(),
      authorize_events: List(),
      retain_events: List(),
      release_events: List(),
      select_events: List(),
      validate_events: List(),
      device_events: List(),
      realize_events: List(),
      removed_events: List()
    }
  }

  action attemptAccountCommit(x: AccountCommitInput): bool = {
    val ev: AccountCommitEvent = {
      input: x,
      removed_leaves: accountRemovedLeaves(x),
      commit_count: accountCommitCount(x),
      removes_admin_entry: accountRemovesAdminEntry(x),
      partly_removed: accountPartlyRemoved(x),
      obligation_satisfied: accountObligationSatisfied(x)
    }
    all { s' = s.with("account_commit_events", s.account_commit_events.append(ev)) }
  }

  action attemptReceiveRemove(x: ReceiverInput): bool = {
    val accepted = receiverAccepts(x)
    val ev: ReceiverEvent = {
      input: x,
      accepted: accepted,
      rejected: not(accepted),
      rejected_because_partial: receiverRejectsBecausePartial(x),
      classified_as_device_removal: receiverClassifiesDeviceRemoval(x),
      receiver_can_know_intent: receiverCanKnowIntent(x)
    }
    all { s' = s.with("receiver_events", s.receiver_events.append(ev)) }
  }

  action attemptCreateSelfRemove(x: CreateInput): bool = {
    val ev: CreateEvent = {
      input: x,
      created: selfRemoveCreateAllowed(x),
      proposal_valid: selfRemoveProposalValid(x),
      account_off_admin_list_before_create: departingAdminOffListBeforeCreate(x)
    }
    all { s' = s.with("create_events", s.create_events.append(ev)) }
  }

  action attemptLeaveStart(x: LeaveInput): bool = {
    val ev: LeaveEvent = {
      input: x,
      effective_last_admin: effectiveLastAdmin(x),
      accepted_leave: leaveAccepted(x),
      refused: leaveRefused(x),
      admin_update_valid: leaveAdminUpdateValid(x),
      designation_required: leaveDesignationRequired(x),
      designation_satisfied: leaveDesignationSatisfied(x)
    }
    all { s' = s.with("leave_events", s.leave_events.append(ev)) }
  }

  action attemptLeaving(x: LeavingInput): bool = {
    val step = leavingStepDownPermitted(x)
    val permitted = leavingPermitted(x)
    val ev: LeavingEvent = {
      input: x,
      blocked: leavingBlocked(x),
      permitted: permitted,
      denied: not(permitted),
      sends_step_down: step,
      publishes_fresh: leavingFreshPermitted(x),
      retries_existing: leavingRetryCurrentPermitted(x),
      transport_retry_allowed: leavingTransportRetryPermitted(x),
      counts_other_epoch_as_current: leavingCountsOtherEpochAsCurrent(x),
      generates_fresh_same_epoch: leavingGeneratesFreshSameEpoch(x),
      sends_application_message: permitted and x.attempted_action == "application_message",
      sends_other_commit: permitted and x.attempted_action == "other_commit",
      sends_other_proposal: permitted and x.attempted_action == "other_proposal",
      selfremove_would_be_valid: leavingSelfRemoveValid(x),
      admin_update_possible: leavingAdminUpdatePossible(x),
      admin_list_after: if (step) x.admin_list_before.exclude(Set(LocalAccount)) else x.admin_list_before
    }
    all { s' = s.with("leaving_events", s.leaving_events.append(ev)) }
  }

  action attemptCancel(x: CancelInput): bool = {
    val permitted = cancelAllowed(x) and x.attempt_cancel
    val refused = not(cancelAllowed(x)) and x.attempt_cancel
    val ev: CancelEvent = {
      input: x,
      cancel_permitted: permitted,
      cancel_refused: refused,
      leave_continues: not(permitted),
      clears_leave_request: permitted,
      ends_leaving: permitted,
      reason: cancelReasonFor(x),
      selfremove_invalid_in_state: x.canonical_last_active_admin,
      admin_update_possible: x.active_admin and x.another_active_admin_remains,
      withdraws_published_proposals: cancelWithdrawsProposals(x),
      withdraws_published_commits: cancelWithdrawsCommits(x),
      changes_invitation_decision: cancelChangesInvitation(x)
    }
    all { s' = s.with("cancel_events", s.cancel_events.append(ev)) }
  }

  action attemptSchedule(x: ScheduleInput): bool = {
    val ev: ScheduleEvent = {
      input: x,
      scheduled: scheduleShouldRun(x),
      scheduled_after_jitter: scheduleShouldRun(x),
      waits_for_lifecycle: scheduleWaitsForLifecycle(x),
      recheck_performed: scheduleRechecksConsumed(x),
      prepared_commit: schedulePreparesCommit(x),
      commit_is_selfremove_only: schedulePreparesCommit(x)
    }
    all { s' = s.with("schedule_events", s.schedule_events.append(ev)) }
  }

  action attemptJitter(x: JitterInput): bool = {
    val ev: JitterEvent = {
      input: x,
      scoring: jitterScoring(x),
      ordering: jitterOrdering(x),
      identity: jitterIdentity(x),
      duplicate: jitterDuplicate(x),
      validation: jitterValidation(x),
      scheduling_jitter: jitterScheduling(x)
    }
    all { s' = s.with("jitter_events", s.jitter_events.append(ev)) }
  }

  action attemptPublishOutcome(x: PublishInput): bool = {
    val ev: PublishEvent = {
      input: x,
      pending_present_after: publishPendingAfter(x),
      selfremove_available: publishSelfRemoveAvailable(x),
      applied: publishApplied(x)
    }
    all { s' = s.with("publish_events", s.publish_events.append(ev)) }
  }

  action attemptAuthorizeCommit(x: AuthorizeInput): bool = {
    val may = authorizeMayCommit(x)
    val ev: AuthorizeEvent = {
      input: x,
      may_commit: may,
      commits_retained_selfremove: may,
      elects_deterministic_committer: authorizeElectsCommitter(x)
    }
    all { s' = s.with("authorize_events", s.authorize_events.append(ev)) }
  }

  action attemptRetain(x: RetainInput): bool = {
    val retained = retainedProposalsFor(x)
    val ev: RetainEvent = {
      input: x,
      distinct_count: distinctProposals(x.proposals).length(),
      retained: retained,
      retained_count: retained.length(),
      all_distinct_retained: retainedAllDistinctFor(x),
      byte_identical_deduplicated: retainedDeduplicatedFor(x)
    }
    all { s' = s.with("retain_events", s.retain_events.append(ev)) }
  }

  action attemptRelease(x: ReleaseInput): bool = {
    val ev: ReleaseEvent = {
      input: x,
      grounds: releaseGrounds(x),
      release_permitted: releasePermitted(x),
      release_refused: releaseRefused(x),
      released_count: releaseReleasedCount(x),
      retained_count: releaseRetainedCount(x),
      non_selected_stale: releaseMakesNonSelectedStale(x),
      any_retained_alternative_processable: releaseRetainedProcessable(x)
    }
    all { s' = s.with("release_events", s.release_events.append(ev)) }
  }

  action attemptSelect(x: SelectInput): bool = {
    val ev: SelectEvent = {
      input: x,
      selected_digest: selectionMinDigest(x.arrival, x.consumed_digests),
      considered_count: eligibleProposals(x.arrival, x.consumed_digests).length(),
      arrival_order_used: selectionUsesArrivalOrder(x),
      non_selected_stale: selectionMakesStale(x),
      non_selected_processable: selectionProcessable(x)
    }
    all { s' = s.with("select_events", s.select_events.append(ev)) }
  }

  action attemptValidate(x: ValidateInput): bool = {
    val ev: ValidateEvent = {
      input: x,
      valid: validationValid(x),
      invalid_whole_due_one_invalid: validationInvalidWhole(x)
    }
    all { s' = s.with("validate_events", s.validate_events.append(ev)) }
  }

  action attemptDevice(x: DeviceInput): bool = {
    val ev: DeviceEvent = {
      input: x,
      remove_by_other_device_permitted: deviceRemovePermitted(x),
      selfremove_alternative_permitted: deviceSelfRemovePermitted(x),
      chosen_path_permitted: deviceChosenPathPermitted(x),
      admin_coupling_triggered: deviceAdminCouplingTriggered(x),
      admin_entry_kept: deviceAdminEntryKept(x),
      ends_in_removed_condition: deviceEndsInRemovedCondition(x)
    }
    all { s' = s.with("device_events", s.device_events.append(ev)) }
  }

  action attemptRealize(x: RealizeInput): bool = {
    val required = realizeRequired(x)
    val performed = realizePerforms(x)
    val records = realizeRecordsOutcome(x)
    val evidence = realizeRetainsEvidence(x)
    val ev: RealizeEvent = {
      input: x,
      realization_required: required,
      realized: performed,
      emits_self_removed_notification: realizeEmitsNotification(x),
      marks_copy_removed: realizeMarksCopy(x),
      records_membership_outcome: records,
      retains_authenticated_evidence: evidence,
      synthesizes_member_removal_row: realizeSynthesizesMemberRow(x),
      group_disbanded_row_only: realizeGroupDisbandedRowOnly(x),
      duplicate_row_suppressed_without_discarding_outcome: realizeDuplicateSuppressedKeepsOutcome(x),
      presents_removed_from_account: realizePresentsRemovedFromAccount(x),
      presents_no_longer_active_on_device: realizePresentsNoLongerActiveOnDevice(x)
    }
    all { s' = s.with("realize_events", s.realize_events.append(ev)) }
  }

  action attemptRemoved(x: RemovedInput): bool = {
    val forbidden = removedActionForbidden(x)
    val ev: RemovedEvent = {
      input: x,
      removed_condition: removedCondition(x),
      present_active: removedPresentActive(x),
      present_removed: removedPresentRemoved(x),
      condition: removedConditionLabel(x),
      action_permitted: not(forbidden),
      action_denied: forbidden,
      later_traffic_category: removedLaterCategory(x),
      later_traffic_convergence_disposition: removedLaterConvergenceDisposition(x),
      run_convergence_allowed: removedRunConvergenceAllowed(x),
      old_epoch_secrets_retained: removedOldSecretsRetained(x),
      rejoin_requires_discard_and_fresh_welcome: removedRejoinRequiresFresh(x)
    }
    all { s' = s.with("removed_events", s.removed_events.append(ev)) }
  }

  action randomAccountCommit = {
    nondet idx = AccountCommitChoices.indices().oneOf()
    attemptAccountCommit(AccountCommitChoices.nth(idx))
  }
  action randomReceiver = {
    nondet idx = ReceiverChoices.indices().oneOf()
    attemptReceiveRemove(ReceiverChoices.nth(idx))
  }
  action randomCreate = {
    nondet idx = CreateChoices.indices().oneOf()
    attemptCreateSelfRemove(CreateChoices.nth(idx))
  }
  action randomLeave = {
    nondet idx = LeaveChoices.indices().oneOf()
    attemptLeaveStart(LeaveChoices.nth(idx))
  }
  action randomLeaving = {
    nondet idx = LeavingChoices.indices().oneOf()
    attemptLeaving(LeavingChoices.nth(idx))
  }
  action randomCancel = {
    nondet idx = CancelChoices.indices().oneOf()
    attemptCancel(CancelChoices.nth(idx))
  }
  action randomSchedule = {
    nondet idx = ScheduleChoices.indices().oneOf()
    attemptSchedule(ScheduleChoices.nth(idx))
  }
  action randomJitter = {
    nondet idx = JitterChoices.indices().oneOf()
    attemptJitter(JitterChoices.nth(idx))
  }
  action randomPublish = {
    nondet idx = PublishChoices.indices().oneOf()
    attemptPublishOutcome(PublishChoices.nth(idx))
  }
  action randomAuthorize = {
    nondet idx = AuthorizeChoices.indices().oneOf()
    attemptAuthorizeCommit(AuthorizeChoices.nth(idx))
  }
  action randomRetain = {
    nondet idx = RetainChoices.indices().oneOf()
    attemptRetain(RetainChoices.nth(idx))
  }
  action randomRelease = {
    nondet idx = ReleaseChoices.indices().oneOf()
    attemptRelease(ReleaseChoices.nth(idx))
  }
  action randomSelect = {
    nondet idx = SelectChoices.indices().oneOf()
    attemptSelect(SelectChoices.nth(idx))
  }
  action randomValidate = {
    nondet idx = ValidateChoices.indices().oneOf()
    attemptValidate(ValidateChoices.nth(idx))
  }
  action randomDevice = {
    nondet idx = DeviceChoices.indices().oneOf()
    attemptDevice(DeviceChoices.nth(idx))
  }
  action randomRealize = {
    nondet idx = RealizeChoices.indices().oneOf()
    attemptRealize(RealizeChoices.nth(idx))
  }
  action randomRemoved = {
    nondet idx = RemovedChoices.indices().oneOf()
    attemptRemoved(RemovedChoices.nth(idx))
  }

  action step = {
    any {
      randomAccountCommit,
      randomReceiver,
      randomCreate,
      randomLeave,
      randomLeaving,
      randomCancel,
      randomSchedule,
      randomJitter,
      randomPublish,
      randomAuthorize,
      randomRetain,
      randomRelease,
      randomSelect,
      randomValidate,
      randomDevice,
      randomRealize,
      randomRemoved
    }
  }
}
