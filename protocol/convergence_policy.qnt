// Convergence-policy and retained-history rule slice: convergence policy constants,
// eligibility horizons, pass collection/settlement timers, lifecycle admission gating,
// fixed-point resolution, interruption abandonment, no timer tuning, queued-intent
// preparation, candidate branch safety, comparison provenance, application exposure,
// notification invalidation/settled view and bounded fair convergence.
// Upstream: spec-source/protocol-core/convergence.md L24-442.
module convergence_policy {
  import types.* from "./types"

  // ---- convergence policy constants (L45-80) ----
  type PolicyInput = {
    v1_policy: bool,
    max_rewind: int,
    app_limit: int,
    quiescence_ms: int,
    pass_ms: int,
    quorum_senders: int,
    quorum_epochs: int,
    override_depth: int
  }
  type PolicyEvent = {
    input: PolicyInput,
    accepted: bool,
    depth_bound_holds: bool,
    is_v1_exact: bool
  }

  // ---- eligibility horizon and retained anchor (L261-273) ----
  type EligibilityInput = {
    pass_base: int,
    fork_epoch: int,
    required_state_epoch: int,
    retained_anchor: int
  }
  type EligibilityEvent = {
    input: EligibilityInput,
    selected: bool,
    within_horizon: bool,
    anchor_satisfied: bool
  }

  // ---- quiescence and pass deadline/lifecycle change (L54-108) ----
  type SettleInput = {
    pass_start_ms: int,
    now_ms: int,
    last_relevant_input_ms: int,
    input_extends_deadline: bool,
    change_kind: str,
    resnapshot_choice: bool,
    timer_restart_choice: bool,
    early_linear_choice: bool,
    pass_base_before: int,
    later_epoch: int,
    settled_choice: bool
  }
  type SettleEvent = {
    input: SettleInput,
    quiet_elapsed_ms: int,
    settled: bool,
    deadline: int,
    timer_restarted: bool,
    base_resnapshotted: bool,
    early_linear_applied: bool,
    pass_base_after: int
  }

  // ---- lifecycle admission gating and linear/divergent pass behavior (L92-101) ----
  type AdmitInput = {
    lifecycle: int,
    inbound_retained: bool,
    admit_attempt: bool,
    linear_commit: bool,
    pass_phase: str,
    cutoff_resolved: bool,
    advance_choice: bool,
    divergent_edge_before_cutoff: bool
  }
  type AdmitEvent = {
    input: AdmitInput,
    retained: bool,
    admitted: bool,
    canonical_tip_advanced: bool,
    applied_after_cutoff: bool,
    lifecycle_after: int
  }

  // ---- fixed-point resolution phase (L115-121) ----
  type ResolveInput = {
    phase: str,
    waits_for_fetch_choice: bool,
    admits_new_input_choice: bool,
    restarts_timer_choice: bool,
    batch_immutable: bool,
    resolution_complete: bool,
    yields_locally: bool,
    starts_next_pass: bool
  }
  type ResolveEvent = {
    input: ResolveInput,
    waits_for_fetch: bool,
    admits_new_input: bool,
    restarts_collection_timer: bool,
    may_yield: bool,
    next_pass_started: bool
  }

  // ---- interruption abandonment (L121-125) ----
  type AbandonInput = {
    process_interrupted: bool,
    batch_wholly_unapplied: bool,
    abandon_choice: bool,
    batch_input_count: int,
    later_admitted_count: int,
    discard_choice: bool,
    resolve_subset_choice: bool,
    apply_result_choice: bool
  }
  type AbandonEvent = {
    input: AbandonInput,
    abandoned: bool,
    all_inputs_readmitted: bool,
    discarded_any: bool,
    resolved_subset: bool,
    applied_any_result: bool
  }

  // ---- timer tuning / pass partitioning forbidden (L141-142) ----
  type TuningInput = {
    difference_open: bool,
    attempt_kind: str,
    changes_selected_result: bool,
    prior_selected: int,
    proposed_selected: int
  }
  type TuningEvent = {
    input: TuningInput,
    permitted: bool,
    selected_after: int
  }

  // ---- queued local intent preparation attempt (L144-146) ----
  type PrepareInput = {
    settled_stable: bool,
    queued_intent: bool,
    intent_kind: str,
    queued_inbound: bool,
    can_proceed: bool,
    starts_new_pass: bool,
    new_pass_before_attempt_choice: bool,
    inbound_retained_input: bool
  }
  type PrepareEvent = {
    input: PrepareInput,
    eligible_intent: bool,
    attempt_given: bool,
    inbound_retained_during_attempt: bool,
    new_pass_started_before_attempt: bool,
    prepared: bool,
    proceeds_when_blocked: bool,
    normal_publication_required: bool
  }

  // ---- candidate branch authentication, invariants and parent metadata (L196-231) ----
  type CandidateAuthInput = {
    auth_mismatch: bool,
    authorization_failure_choice: bool,
    reject_choice: bool
  }
  type CandidateAuthEvent = {
    input: CandidateAuthInput,
    classified_as_authorization_failure: bool,
    commit_rejected: bool
  }
  type CandidateInvariantInput = {
    component_invariants_hold: bool,
    create_choice: bool
  }
  type CandidateInvariantEvent = {
    input: CandidateInvariantInput,
    candidate_created: bool
  }
  type ParentBuildInput = {
    metadata_source: str,
    transport_differs_from_authenticated: bool,
    build_choice: bool
  }
  type ParentBuildEvent = {
    input: ParentBuildInput,
    built: bool,
    used_transport_metadata: bool
  }

  // ---- comparison provenance and same-epoch ordering key (L348-379) ----
  type CompareInput = {
    used_sources: Set[str],
    uses_transport_source: bool,
    uses_relay_metadata: bool,
    uses_unauthenticated_sender: bool,
    compare_choice: bool,
    key_attempt: bool
  }
  type CompareEvent = {
    input: CompareInput,
    comparison_accepted: bool,
    key_accepted: bool
  }

  // ---- application exposure and interruption atomicity (L384-387) ----
  type ApplyInput = {
    computed_canonical: bool,
    computed_dispositions: bool,
    computed_gates: bool,
    computed_effects: bool,
    expose_choice: bool,
    interrupted: bool,
    partially_applied: bool
  }
  type ApplyEvent = {
    input: ApplyInput,
    computed_all: bool,
    exposed: bool,
    partially_exposed: bool
  }

  // ---- state notifications and superseded commit invalidation (L405-432) ----
  type NotificationInput = {
    channel_has_change: bool,
    change_kind: str,
    emitted_choice: bool,
    derived_from_selected_accepted_commit: bool,
    attributed_commit: int
  }
  type NotificationEvent = {
    input: NotificationInput,
    emitted: bool,
    valid_kind: bool,
    well_formed: bool
  }
  type SupersedeInput = {
    previously_applied: bool,
    own_published_confirmed: bool,
    superseded_commit_id: int,
    emit_invalidation_choice: bool,
    name_superseded_choice: bool,
    withdraw_attributed_choice: bool,
    attributed_notifications: int
  }
  type SupersedeEvent = {
    input: SupersedeInput,
    invalidation_required: bool,
    invalidation_emitted: bool,
    names_superseded: bool,
    withdrawn_count: int,
    all_attributed_withdrawn: bool
  }

  // ---- settled state-notification view (L437-439) ----
  type SettledViewInput = {
    settled: bool,
    selected_notification_count: int,
    visible_count_choice: int,
    losing_visible_choice: bool,
    derived_choice: bool
  }
  type SettledViewEvent = {
    input: SettledViewInput,
    losing_change_visible: bool,
    derived_from_selected_accepted: bool,
    visible_count: int,
    exact: bool
  }

  // ---- bounded fair convergence (L24-27) ----
  type LivenessInput = {
    input_closed: bool,
    same_policy: bool,
    retain_required_state: bool,
    revisit_deferred: bool,
    sufficient_resources: bool,
    execution_steps: int,
    client_a_tip: int,
    client_b_tip: int
  }
  type LivenessEvent = {
    input: LivenessInput,
    fair_execution_complete: bool,
    client_a_after: int,
    client_b_after: int,
    equivalent_state: bool
  }

  type ConvPolicyState = {
    policy_events: List[PolicyEvent],
    eligibility_events: List[EligibilityEvent],
    settle_events: List[SettleEvent],
    admit_events: List[AdmitEvent],
    resolve_events: List[ResolveEvent],
    abandon_events: List[AbandonEvent],
    tuning_events: List[TuningEvent],
    prepare_events: List[PrepareEvent],
    candidate_auth_events: List[CandidateAuthEvent],
    candidate_invariant_events: List[CandidateInvariantEvent],
    candidate_parent_events: List[ParentBuildEvent],
    compare_events: List[CompareEvent],
    apply_events: List[ApplyEvent],
    notification_events: List[NotificationEvent],
    supersede_events: List[SupersedeEvent],
    settled_view_events: List[SettledViewEvent],
    liveness_events: List[LivenessEvent]
  }

  var s: ConvPolicyState

  // ---- model decision helpers (properties do not call these) ----

  pure def policyDepthBound(x: PolicyInput): bool =
    x.override_depth <= x.max_rewind

  pure def policyExactV1(x: PolicyInput): bool =
    x.max_rewind == 5 and x.app_limit == 5 and x.quiescence_ms == 1000 and
      x.pass_ms == 5000 and x.quorum_senders == 2 and x.quorum_epochs == 1 and
      x.override_depth == 1

  pure def policyAccepted(x: PolicyInput): bool =
    if (x.v1_policy) policyExactV1(x) else policyDepthBound(x)

  pure def eligibilityWithinHorizon(x: EligibilityInput): bool =
    x.pass_base - x.fork_epoch <= 5

  pure def eligibilityAnchorSatisfied(x: EligibilityInput): bool =
    x.required_state_epoch >= x.retained_anchor

  pure def eligibilitySelectionAllowed(x: EligibilityInput): bool =
    eligibilityWithinHorizon(x) and eligibilityAnchorSatisfied(x)

  pure def settleQuietElapsed(x: SettleInput): int =
    x.now_ms - x.last_relevant_input_ms

  pure def settleAllowed(x: SettleInput): bool =
    x.settled_choice and settleQuietElapsed(x) >= 1000

  pure def settleDeadline(x: SettleInput): int =
    x.pass_start_ms + 5000

  pure def settleTimerRestarted(x: SettleInput): bool = false

  pure def settleBaseResnapshotted(x: SettleInput): bool = false

  pure def settleEarlyLinearApplied(x: SettleInput): bool = false

  pure def settleBaseAfter(x: SettleInput): int = x.pass_base_before

  pure def admitAllowed(x: AdmitInput): bool =
    x.admit_attempt and not(x.lifecycle == PendingPublish) and not(x.lifecycle == Merging)

  pure def admitRetained(x: AdmitInput): bool = x.inbound_retained

  pure def admitAdvanceAllowed(x: AdmitInput): bool =
    x.linear_commit and x.cutoff_resolved and x.pass_phase == "resolving"

  pure def admitAdvanceApplied(x: AdmitInput): bool =
    x.advance_choice and admitAdvanceAllowed(x)

  pure def admitLifecycleAfter(x: AdmitInput): int =
    if (x.divergent_edge_before_cutoff and admitAllowed(x) and x.lifecycle == Stable) Recovering else x.lifecycle

  pure def resolveWaits(x: ResolveInput): bool = false

  pure def resolveAdmits(x: ResolveInput): bool = false

  pure def resolveRestarts(x: ResolveInput): bool = false

  pure def resolveMayYield(x: ResolveInput): bool =
    x.phase == "resolving" and x.yields_locally

  pure def resolveNextPassAllowed(x: ResolveInput): bool =
    x.resolution_complete and x.batch_immutable

  pure def resolveNextPassStarted(x: ResolveInput): bool =
    x.starts_next_pass and resolveNextPassAllowed(x)

  pure def abandonAllowed(x: AbandonInput): bool =
    x.abandon_choice and x.process_interrupted and x.batch_wholly_unapplied

  pure def abandonAllReadmitted(x: AbandonInput): bool =
    if (abandonAllowed(x)) x.later_admitted_count == x.batch_input_count else true

  pure def abandonDiscarded(x: AbandonInput): bool = false

  pure def abandonResolvedSubset(x: AbandonInput): bool = false

  pure def abandonAppliedResult(x: AbandonInput): bool = false

  pure def tuningBlockedKind(x: TuningInput): bool =
    x.attempt_kind == "timer_tuning" or x.attempt_kind == "pass_partitioning"

  pure def tuningPermitted(x: TuningInput): bool =
    not(x.difference_open and tuningBlockedKind(x))

  pure def tuningSelectedAfter(x: TuningInput): int =
    if (tuningPermitted(x)) x.proposed_selected else x.prior_selected

  pure def prepareEligible(x: PrepareInput): bool =
    x.queued_intent and (x.intent_kind == "admin_authorized" or x.intent_kind == "same_account")

  pure def prepareAttemptGiven(x: PrepareInput): bool =
    x.settled_stable and prepareEligible(x) and x.queued_inbound

  pure def prepareInboundRetained(x: PrepareInput): bool =
    if (prepareAttemptGiven(x)) true else x.inbound_retained_input

  pure def prepareNewPassBeforeAttempt(x: PrepareInput): bool =
    prepareAttemptGiven(x) and x.starts_new_pass and x.new_pass_before_attempt_choice and false

  pure def preparePrepared(x: PrepareInput): bool =
    prepareAttemptGiven(x) and x.can_proceed

  pure def prepareProceedsWhenBlocked(x: PrepareInput): bool =
    prepareAttemptGiven(x) and not(x.can_proceed)

  pure def prepareNormalPublication(x: PrepareInput): bool =
    preparePrepared(x)

  pure def candidateAuthIsAuthorizationFailure(x: CandidateAuthInput): bool =
    if (x.auth_mismatch) false else x.authorization_failure_choice

  pure def candidateCommitRejected(x: CandidateAuthInput): bool =
    if (x.auth_mismatch) false else x.reject_choice

  pure def candidateEdgeCreated(x: CandidateInvariantInput): bool =
    x.create_choice and x.component_invariants_hold

  pure def parentBuildAllowed(x: ParentBuildInput): bool =
    x.build_choice and x.metadata_source == "authenticated"

  pure def parentUsedTransport(x: ParentBuildInput): bool = false

  pure def compareSourcesAllowed(x: CompareInput): bool =
    x.used_sources.subseteq(Set("mls_valid_bytes", "retained_state", "decrypted_payload", "pinned_policy"))

  pure def compareAccepted(x: CompareInput): bool =
    x.compare_choice and compareSourcesAllowed(x)

  pure def compareSameEpochKeyAllowed(x: CompareInput): bool =
    not(x.uses_transport_source) and not(x.uses_relay_metadata) and not(x.uses_unauthenticated_sender)

  pure def compareKeyAccepted(x: CompareInput): bool =
    x.key_attempt and compareSameEpochKeyAllowed(x)

  pure def applyComputedAll(x: ApplyInput): bool =
    x.computed_canonical and x.computed_dispositions and x.computed_gates and x.computed_effects

  pure def applyExposureAllowed(x: ApplyInput): bool =
    x.expose_choice and applyComputedAll(x) and not(x.interrupted and x.partially_applied)

  pure def applyPartiallyExposed(x: ApplyInput): bool =
    applyExposureAllowed(x) and x.interrupted and x.partially_applied

  pure def notificationKindAllowed(x: NotificationInput): bool =
    x.change_kind == "epoch_advance" or x.change_kind == "member_addition" or
      x.change_kind == "member_removal" or x.change_kind == "app_component_change" or
      x.change_kind == "branch_recovery" or x.change_kind == "app_payload_invalidation"

  pure def notificationEmitted(x: NotificationInput): bool =
    x.emitted_choice and x.channel_has_change and x.derived_from_selected_accepted_commit and
      notificationKindAllowed(x)

  pure def supersedeInvalidationRequired(x: SupersedeInput): bool =
    x.previously_applied or x.own_published_confirmed

  pure def supersedeInvalidationEmitted(x: SupersedeInput): bool =
    if (supersedeInvalidationRequired(x)) true else x.emit_invalidation_choice

  pure def supersedeNamesCommit(x: SupersedeInput): bool =
    if (supersedeInvalidationRequired(x)) true else x.name_superseded_choice

  pure def supersedeWithdrawsAll(x: SupersedeInput): bool =
    supersedeInvalidationRequired(x) or x.withdraw_attributed_choice

  pure def settledViewLosingVisible(x: SettledViewInput): bool =
    if (x.settled) false else x.losing_visible_choice

  pure def settledViewDerived(x: SettledViewInput): bool =
    if (x.settled) true else x.derived_choice

  pure def settledViewCount(x: SettledViewInput): int =
    if (x.settled) x.selected_notification_count else x.visible_count_choice

  pure def livenessConditions(x: LivenessInput): bool =
    x.input_closed and x.same_policy and x.retain_required_state and x.revisit_deferred and
      x.sufficient_resources

  pure def livenessFairComplete(x: LivenessInput): bool = x.execution_steps >= 3

  pure def livenessClientAAfter(x: LivenessInput): int =
    if (livenessConditions(x) and livenessFairComplete(x)) 9 else x.client_a_tip

  pure def livenessClientBAfter(x: LivenessInput): int =
    if (livenessConditions(x) and livenessFairComplete(x)) 9 else x.client_b_tip

  // ---- template lists ----

  pure val PolicyChoices: List[PolicyInput] = List(
    { v1_policy: true, max_rewind: 5, app_limit: 5, quiescence_ms: 1000, pass_ms: 5000, quorum_senders: 2, quorum_epochs: 1, override_depth: 1 },
    { v1_policy: true, max_rewind: 4, app_limit: 5, quiescence_ms: 1000, pass_ms: 5000, quorum_senders: 2, quorum_epochs: 1, override_depth: 1 },
    { v1_policy: true, max_rewind: 5, app_limit: 5, quiescence_ms: 1000, pass_ms: 5000, quorum_senders: 2, quorum_epochs: 1, override_depth: 6 },
    { v1_policy: false, max_rewind: 7, app_limit: 3, quiescence_ms: 2000, pass_ms: 8000, quorum_senders: 3, quorum_epochs: 2, override_depth: 2 },
    { v1_policy: false, max_rewind: 2, app_limit: 2, quiescence_ms: 1000, pass_ms: 5000, quorum_senders: 2, quorum_epochs: 1, override_depth: 3 }
  )

  pure val EligibilityChoices: List[EligibilityInput] = List(
    { pass_base: 6, fork_epoch: 1, required_state_epoch: 1, retained_anchor: 1 },
    { pass_base: 6, fork_epoch: 0, required_state_epoch: 0, retained_anchor: 1 },
    { pass_base: 6, fork_epoch: 5, required_state_epoch: 0, retained_anchor: 1 },
    { pass_base: 6, fork_epoch: 6, required_state_epoch: 6, retained_anchor: 1 },
    { pass_base: 6, fork_epoch: 0, required_state_epoch: 1, retained_anchor: 1 }
  )

  pure val SettleChoices: List[SettleInput] = List(
    { pass_start_ms: 1000, now_ms: 2200, last_relevant_input_ms: 1000, input_extends_deadline: true, change_kind: "linear", resnapshot_choice: true, timer_restart_choice: true, early_linear_choice: true, pass_base_before: 6, later_epoch: 7, settled_choice: false },
    { pass_start_ms: 1000, now_ms: 1400, last_relevant_input_ms: 1000, input_extends_deadline: false, change_kind: "none", resnapshot_choice: false, timer_restart_choice: false, early_linear_choice: false, pass_base_before: 6, later_epoch: 7, settled_choice: true },
    { pass_start_ms: 1000, now_ms: 2500, last_relevant_input_ms: 1000, input_extends_deadline: false, change_kind: "divergent", resnapshot_choice: true, timer_restart_choice: true, early_linear_choice: true, pass_base_before: 6, later_epoch: 8, settled_choice: true },
    { pass_start_ms: 1000, now_ms: 3500, last_relevant_input_ms: 2000, input_extends_deadline: true, change_kind: "disband", resnapshot_choice: true, timer_restart_choice: true, early_linear_choice: true, pass_base_before: 6, later_epoch: 9, settled_choice: false }
  )

  pure val AdmitChoices: List[AdmitInput] = List(
    { lifecycle: Stable, inbound_retained: true, admit_attempt: true, linear_commit: true, pass_phase: "syncing", cutoff_resolved: false, advance_choice: true, divergent_edge_before_cutoff: false },
    { lifecycle: PendingPublish, inbound_retained: true, admit_attempt: true, linear_commit: true, pass_phase: "syncing", cutoff_resolved: false, advance_choice: false, divergent_edge_before_cutoff: false },
    { lifecycle: Merging, inbound_retained: true, admit_attempt: true, linear_commit: true, pass_phase: "resolving", cutoff_resolved: false, advance_choice: false, divergent_edge_before_cutoff: false },
    { lifecycle: Stable, inbound_retained: true, admit_attempt: true, linear_commit: true, pass_phase: "resolving", cutoff_resolved: true, advance_choice: true, divergent_edge_before_cutoff: true },
    { lifecycle: Recovering, inbound_retained: true, admit_attempt: true, linear_commit: true, pass_phase: "resolving", cutoff_resolved: true, advance_choice: true, divergent_edge_before_cutoff: false },
    { lifecycle: Stable, inbound_retained: false, admit_attempt: false, linear_commit: false, pass_phase: "idle", cutoff_resolved: false, advance_choice: false, divergent_edge_before_cutoff: false }
  )

  pure val ResolveChoices: List[ResolveInput] = List(
    { phase: "resolving", waits_for_fetch_choice: true, admits_new_input_choice: true, restarts_timer_choice: true, batch_immutable: true, resolution_complete: false, yields_locally: true, starts_next_pass: false },
    { phase: "resolving", waits_for_fetch_choice: false, admits_new_input_choice: false, restarts_timer_choice: false, batch_immutable: true, resolution_complete: false, yields_locally: false, starts_next_pass: true },
    { phase: "resolving", waits_for_fetch_choice: false, admits_new_input_choice: false, restarts_timer_choice: false, batch_immutable: true, resolution_complete: true, yields_locally: true, starts_next_pass: true },
    { phase: "collecting", waits_for_fetch_choice: false, admits_new_input_choice: false, restarts_timer_choice: false, batch_immutable: false, resolution_complete: true, yields_locally: false, starts_next_pass: true }
  )

  pure val AbandonChoices: List[AbandonInput] = List(
    { process_interrupted: true, batch_wholly_unapplied: true, abandon_choice: true, batch_input_count: 3, later_admitted_count: 3, discard_choice: false, resolve_subset_choice: false, apply_result_choice: false },
    { process_interrupted: false, batch_wholly_unapplied: true, abandon_choice: true, batch_input_count: 3, later_admitted_count: 0, discard_choice: false, resolve_subset_choice: false, apply_result_choice: false },
    { process_interrupted: true, batch_wholly_unapplied: false, abandon_choice: true, batch_input_count: 3, later_admitted_count: 0, discard_choice: false, resolve_subset_choice: false, apply_result_choice: false },
    { process_interrupted: true, batch_wholly_unapplied: true, abandon_choice: false, batch_input_count: 3, later_admitted_count: 0, discard_choice: false, resolve_subset_choice: false, apply_result_choice: false },
    { process_interrupted: true, batch_wholly_unapplied: true, abandon_choice: true, batch_input_count: 4, later_admitted_count: 4, discard_choice: true, resolve_subset_choice: true, apply_result_choice: true }
  )

  pure val TuningChoices: List[TuningInput] = List(
    { difference_open: true, attempt_kind: "timer_tuning", changes_selected_result: true, prior_selected: 100, proposed_selected: 101 },
    { difference_open: true, attempt_kind: "pass_partitioning", changes_selected_result: true, prior_selected: 100, proposed_selected: 101 },
    { difference_open: false, attempt_kind: "timer_tuning", changes_selected_result: true, prior_selected: 100, proposed_selected: 101 },
    { difference_open: true, attempt_kind: "ordinary", changes_selected_result: true, prior_selected: 100, proposed_selected: 101 },
    { difference_open: true, attempt_kind: "timer_tuning", changes_selected_result: false, prior_selected: 100, proposed_selected: 100 }
  )

  pure val PrepareChoices: List[PrepareInput] = List(
    { settled_stable: true, queued_intent: true, intent_kind: "admin_authorized", queued_inbound: true, can_proceed: true, starts_new_pass: true, new_pass_before_attempt_choice: true, inbound_retained_input: true },
    { settled_stable: true, queued_intent: true, intent_kind: "same_account", queued_inbound: true, can_proceed: false, starts_new_pass: true, new_pass_before_attempt_choice: true, inbound_retained_input: true },
    { settled_stable: true, queued_intent: true, intent_kind: "self_update", queued_inbound: true, can_proceed: true, starts_new_pass: true, new_pass_before_attempt_choice: false, inbound_retained_input: true },
    { settled_stable: true, queued_intent: true, intent_kind: "leave", queued_inbound: true, can_proceed: true, starts_new_pass: true, new_pass_before_attempt_choice: false, inbound_retained_input: true },
    { settled_stable: false, queued_intent: true, intent_kind: "admin_authorized", queued_inbound: true, can_proceed: true, starts_new_pass: true, new_pass_before_attempt_choice: false, inbound_retained_input: true },
    { settled_stable: true, queued_intent: true, intent_kind: "admin_authorized", queued_inbound: false, can_proceed: true, starts_new_pass: false, new_pass_before_attempt_choice: false, inbound_retained_input: true },
    { settled_stable: true, queued_intent: false, intent_kind: "none", queued_inbound: true, can_proceed: true, starts_new_pass: true, new_pass_before_attempt_choice: false, inbound_retained_input: true }
  )

  pure val CandidateAuthChoices: List[CandidateAuthInput] = List(
    { auth_mismatch: true, authorization_failure_choice: true, reject_choice: true },
    { auth_mismatch: true, authorization_failure_choice: false, reject_choice: false },
    { auth_mismatch: false, authorization_failure_choice: true, reject_choice: true },
    { auth_mismatch: false, authorization_failure_choice: false, reject_choice: false }
  )

  pure val CandidateInvariantChoices: List[CandidateInvariantInput] = List(
    { component_invariants_hold: true, create_choice: true },
    { component_invariants_hold: false, create_choice: true },
    { component_invariants_hold: true, create_choice: false },
    { component_invariants_hold: false, create_choice: false }
  )

  pure val ParentBuildChoices: List[ParentBuildInput] = List(
    { metadata_source: "authenticated", transport_differs_from_authenticated: false, build_choice: true },
    { metadata_source: "transport", transport_differs_from_authenticated: true, build_choice: true },
    { metadata_source: "authenticated", transport_differs_from_authenticated: true, build_choice: true },
    { metadata_source: "transport", transport_differs_from_authenticated: false, build_choice: false }
  )

  pure val CompareChoices: List[CompareInput] = List(
    { used_sources: Set("mls_valid_bytes", "retained_state", "decrypted_payload", "pinned_policy"), uses_transport_source: false, uses_relay_metadata: false, uses_unauthenticated_sender: false, compare_choice: true, key_attempt: true },
    { used_sources: Set("mls_valid_bytes", "transport_arrival_time"), uses_transport_source: false, uses_relay_metadata: false, uses_unauthenticated_sender: false, compare_choice: true, key_attempt: false },
    { used_sources: Set("retained_state"), uses_transport_source: true, uses_relay_metadata: false, uses_unauthenticated_sender: false, compare_choice: true, key_attempt: true },
    { used_sources: Set("pinned_policy"), uses_transport_source: false, uses_relay_metadata: true, uses_unauthenticated_sender: true, compare_choice: true, key_attempt: true }
  )

  pure val ApplyChoices: List[ApplyInput] = List(
    { computed_canonical: true, computed_dispositions: true, computed_gates: true, computed_effects: true, expose_choice: true, interrupted: false, partially_applied: false },
    { computed_canonical: true, computed_dispositions: true, computed_gates: true, computed_effects: false, expose_choice: true, interrupted: false, partially_applied: false },
    { computed_canonical: true, computed_dispositions: true, computed_gates: true, computed_effects: true, expose_choice: true, interrupted: true, partially_applied: true },
    { computed_canonical: true, computed_dispositions: true, computed_gates: true, computed_effects: true, expose_choice: true, interrupted: true, partially_applied: false },
    { computed_canonical: true, computed_dispositions: true, computed_gates: true, computed_effects: true, expose_choice: false, interrupted: false, partially_applied: false },
    { computed_canonical: false, computed_dispositions: true, computed_gates: true, computed_effects: true, expose_choice: true, interrupted: false, partially_applied: false }
  )

  pure val NotificationChoices: List[NotificationInput] = List(
    { channel_has_change: true, change_kind: "epoch_advance", emitted_choice: true, derived_from_selected_accepted_commit: true, attributed_commit: 100 },
    { channel_has_change: true, change_kind: "member_removal", emitted_choice: true, derived_from_selected_accepted_commit: true, attributed_commit: 101 },
    { channel_has_change: false, change_kind: "epoch_advance", emitted_choice: true, derived_from_selected_accepted_commit: true, attributed_commit: 100 },
    { channel_has_change: true, change_kind: "member_addition", emitted_choice: true, derived_from_selected_accepted_commit: false, attributed_commit: 100 },
    { channel_has_change: true, change_kind: "unknown_notice", emitted_choice: true, derived_from_selected_accepted_commit: true, attributed_commit: 100 },
    { channel_has_change: true, change_kind: "branch_recovery", emitted_choice: false, derived_from_selected_accepted_commit: true, attributed_commit: 102 }
  )

  pure val SupersedeChoices: List[SupersedeInput] = List(
    { previously_applied: true, own_published_confirmed: false, superseded_commit_id: 100, emit_invalidation_choice: true, name_superseded_choice: true, withdraw_attributed_choice: true, attributed_notifications: 2 },
    { previously_applied: true, own_published_confirmed: true, superseded_commit_id: 101, emit_invalidation_choice: false, name_superseded_choice: false, withdraw_attributed_choice: false, attributed_notifications: 3 },
    { previously_applied: false, own_published_confirmed: false, superseded_commit_id: 0, emit_invalidation_choice: false, name_superseded_choice: false, withdraw_attributed_choice: false, attributed_notifications: 0 },
    { previously_applied: false, own_published_confirmed: true, superseded_commit_id: 103, emit_invalidation_choice: true, name_superseded_choice: true, withdraw_attributed_choice: true, attributed_notifications: 1 }
  )

  pure val SettledViewChoices: List[SettledViewInput] = List(
    { settled: true, selected_notification_count: 3, visible_count_choice: 2, losing_visible_choice: true, derived_choice: false },
    { settled: true, selected_notification_count: 1, visible_count_choice: 1, losing_visible_choice: false, derived_choice: true },
    { settled: false, selected_notification_count: 2, visible_count_choice: 4, losing_visible_choice: true, derived_choice: false }
  )

  pure val LivenessChoices: List[LivenessInput] = List(
    { input_closed: true, same_policy: true, retain_required_state: true, revisit_deferred: true, sufficient_resources: true, execution_steps: 3, client_a_tip: 6, client_b_tip: 8 },
    { input_closed: true, same_policy: true, retain_required_state: true, revisit_deferred: true, sufficient_resources: true, execution_steps: 1, client_a_tip: 6, client_b_tip: 8 },
    { input_closed: false, same_policy: true, retain_required_state: true, revisit_deferred: true, sufficient_resources: true, execution_steps: 3, client_a_tip: 6, client_b_tip: 8 },
    { input_closed: true, same_policy: false, retain_required_state: true, revisit_deferred: true, sufficient_resources: true, execution_steps: 3, client_a_tip: 6, client_b_tip: 8 },
    { input_closed: true, same_policy: true, retain_required_state: false, revisit_deferred: true, sufficient_resources: true, execution_steps: 3, client_a_tip: 6, client_b_tip: 8 },
    { input_closed: true, same_policy: true, retain_required_state: true, revisit_deferred: false, sufficient_resources: true, execution_steps: 3, client_a_tip: 6, client_b_tip: 8 },
    { input_closed: true, same_policy: true, retain_required_state: true, revisit_deferred: true, sufficient_resources: false, execution_steps: 3, client_a_tip: 6, client_b_tip: 8 },
    { input_closed: true, same_policy: true, retain_required_state: true, revisit_deferred: true, sufficient_resources: true, execution_steps: 3, client_a_tip: 9, client_b_tip: 9 }
  )

  action init = all {
    s' = {
      policy_events: List(),
      eligibility_events: List(),
      settle_events: List(),
      admit_events: List(),
      resolve_events: List(),
      abandon_events: List(),
      tuning_events: List(),
      prepare_events: List(),
      candidate_auth_events: List(),
      candidate_invariant_events: List(),
      candidate_parent_events: List(),
      compare_events: List(),
      apply_events: List(),
      notification_events: List(),
      supersede_events: List(),
      settled_view_events: List(),
      liveness_events: List()
    }
  }

  action attemptPolicy(x: PolicyInput): bool = {
    val ev: PolicyEvent = {
      input: x,
      accepted: policyAccepted(x),
      depth_bound_holds: policyDepthBound(x),
      is_v1_exact: policyExactV1(x)
    }
    all { s' = s.with("policy_events", s.policy_events.append(ev)) }
  }

  action attemptEligibility(x: EligibilityInput): bool = {
    val ev: EligibilityEvent = {
      input: x,
      selected: eligibilitySelectionAllowed(x),
      within_horizon: eligibilityWithinHorizon(x),
      anchor_satisfied: eligibilityAnchorSatisfied(x)
    }
    all { s' = s.with("eligibility_events", s.eligibility_events.append(ev)) }
  }

  action attemptSettle(x: SettleInput): bool = {
    val ev: SettleEvent = {
      input: x,
      quiet_elapsed_ms: settleQuietElapsed(x),
      settled: settleAllowed(x),
      deadline: settleDeadline(x),
      timer_restarted: settleTimerRestarted(x),
      base_resnapshotted: settleBaseResnapshotted(x),
      early_linear_applied: settleEarlyLinearApplied(x),
      pass_base_after: settleBaseAfter(x)
    }
    all { s' = s.with("settle_events", s.settle_events.append(ev)) }
  }

  action attemptAdmit(x: AdmitInput): bool = {
    val adv = admitAdvanceApplied(x)
    val ev: AdmitEvent = {
      input: x,
      retained: admitRetained(x),
      admitted: admitAllowed(x),
      canonical_tip_advanced: adv,
      applied_after_cutoff: adv,
      lifecycle_after: admitLifecycleAfter(x)
    }
    all { s' = s.with("admit_events", s.admit_events.append(ev)) }
  }

  action attemptResolve(x: ResolveInput): bool = {
    val ev: ResolveEvent = {
      input: x,
      waits_for_fetch: resolveWaits(x),
      admits_new_input: resolveAdmits(x),
      restarts_collection_timer: resolveRestarts(x),
      may_yield: resolveMayYield(x),
      next_pass_started: resolveNextPassStarted(x)
    }
    all { s' = s.with("resolve_events", s.resolve_events.append(ev)) }
  }

  action attemptAbandon(x: AbandonInput): bool = {
    val ev: AbandonEvent = {
      input: x,
      abandoned: abandonAllowed(x),
      all_inputs_readmitted: abandonAllReadmitted(x),
      discarded_any: abandonDiscarded(x),
      resolved_subset: abandonResolvedSubset(x),
      applied_any_result: abandonAppliedResult(x)
    }
    all { s' = s.with("abandon_events", s.abandon_events.append(ev)) }
  }

  action attemptTuning(x: TuningInput): bool = {
    val ev: TuningEvent = {
      input: x,
      permitted: tuningPermitted(x),
      selected_after: tuningSelectedAfter(x)
    }
    all { s' = s.with("tuning_events", s.tuning_events.append(ev)) }
  }

  action attemptPrepare(x: PrepareInput): bool = {
    val attempt = prepareAttemptGiven(x)
    val ev: PrepareEvent = {
      input: x,
      eligible_intent: prepareEligible(x),
      attempt_given: attempt,
      inbound_retained_during_attempt: prepareInboundRetained(x),
      new_pass_started_before_attempt: prepareNewPassBeforeAttempt(x),
      prepared: preparePrepared(x),
      proceeds_when_blocked: prepareProceedsWhenBlocked(x),
      normal_publication_required: prepareNormalPublication(x)
    }
    all { s' = s.with("prepare_events", s.prepare_events.append(ev)) }
  }

  action attemptCandidateAuth(x: CandidateAuthInput): bool = {
    val ev: CandidateAuthEvent = {
      input: x,
      classified_as_authorization_failure: candidateAuthIsAuthorizationFailure(x),
      commit_rejected: candidateCommitRejected(x)
    }
    all { s' = s.with("candidate_auth_events", s.candidate_auth_events.append(ev)) }
  }

  action attemptCandidateInvariant(x: CandidateInvariantInput): bool = {
    val ev: CandidateInvariantEvent = {
      input: x,
      candidate_created: candidateEdgeCreated(x)
    }
    all { s' = s.with("candidate_invariant_events", s.candidate_invariant_events.append(ev)) }
  }

  action attemptParentBuild(x: ParentBuildInput): bool = {
    val ev: ParentBuildEvent = {
      input: x,
      built: parentBuildAllowed(x),
      used_transport_metadata: parentUsedTransport(x)
    }
    all { s' = s.with("candidate_parent_events", s.candidate_parent_events.append(ev)) }
  }

  action attemptCompare(x: CompareInput): bool = {
    val ev: CompareEvent = {
      input: x,
      comparison_accepted: compareAccepted(x),
      key_accepted: compareKeyAccepted(x)
    }
    all { s' = s.with("compare_events", s.compare_events.append(ev)) }
  }

  action attemptApply(x: ApplyInput): bool = {
    val exposed = applyExposureAllowed(x)
    val ev: ApplyEvent = {
      input: x,
      computed_all: applyComputedAll(x),
      exposed: exposed,
      partially_exposed: applyPartiallyExposed(x)
    }
    all { s' = s.with("apply_events", s.apply_events.append(ev)) }
  }

  action attemptNotification(x: NotificationInput): bool = {
    val ev: NotificationEvent = {
      input: x,
      emitted: notificationEmitted(x),
      valid_kind: notificationKindAllowed(x),
      well_formed: notificationEmitted(x) and notificationKindAllowed(x)
    }
    all { s' = s.with("notification_events", s.notification_events.append(ev)) }
  }

  action attemptSupersede(x: SupersedeInput): bool = {
    val req = supersedeInvalidationRequired(x)
    val emit = supersedeInvalidationEmitted(x)
    val names = supersedeNamesCommit(x)
    val withdrawAll = supersedeWithdrawsAll(x)
    val ev: SupersedeEvent = {
      input: x,
      invalidation_required: req,
      invalidation_emitted: emit,
      names_superseded: names,
      withdrawn_count: if (withdrawAll) x.attributed_notifications else 0,
      all_attributed_withdrawn: withdrawAll
    }
    all { s' = s.with("supersede_events", s.supersede_events.append(ev)) }
  }

  action attemptSettledView(x: SettledViewInput): bool = {
    val losing = settledViewLosingVisible(x)
    val derived = settledViewDerived(x)
    val count = settledViewCount(x)
    val ev: SettledViewEvent = {
      input: x,
      losing_change_visible: losing,
      derived_from_selected_accepted: derived,
      visible_count: count,
      exact: derived and not(losing) and count == x.selected_notification_count
    }
    all { s' = s.with("settled_view_events", s.settled_view_events.append(ev)) }
  }

  action attemptLiveness(x: LivenessInput): bool = {
    val a = livenessClientAAfter(x)
    val b = livenessClientBAfter(x)
    val ev: LivenessEvent = {
      input: x,
      fair_execution_complete: livenessFairComplete(x),
      client_a_after: a,
      client_b_after: b,
      equivalent_state: a == b
    }
    all { s' = s.with("liveness_events", s.liveness_events.append(ev)) }
  }

  action randomPolicy = {
    nondet i = 0.to(PolicyChoices.length() - 1).oneOf()
    all { attemptPolicy(PolicyChoices.nth(i)) }
  }

  action randomEligibility = {
    nondet i = 0.to(EligibilityChoices.length() - 1).oneOf()
    all { attemptEligibility(EligibilityChoices.nth(i)) }
  }

  action randomSettle = {
    nondet i = 0.to(SettleChoices.length() - 1).oneOf()
    all { attemptSettle(SettleChoices.nth(i)) }
  }

  action randomAdmit = {
    nondet i = 0.to(AdmitChoices.length() - 1).oneOf()
    all { attemptAdmit(AdmitChoices.nth(i)) }
  }

  action randomResolve = {
    nondet i = 0.to(ResolveChoices.length() - 1).oneOf()
    all { attemptResolve(ResolveChoices.nth(i)) }
  }

  action randomAbandon = {
    nondet i = 0.to(AbandonChoices.length() - 1).oneOf()
    all { attemptAbandon(AbandonChoices.nth(i)) }
  }

  action randomTuning = {
    nondet i = 0.to(TuningChoices.length() - 1).oneOf()
    all { attemptTuning(TuningChoices.nth(i)) }
  }

  action randomPrepare = {
    nondet i = 0.to(PrepareChoices.length() - 1).oneOf()
    all { attemptPrepare(PrepareChoices.nth(i)) }
  }

  action randomCandidateAuth = {
    nondet i = 0.to(CandidateAuthChoices.length() - 1).oneOf()
    all { attemptCandidateAuth(CandidateAuthChoices.nth(i)) }
  }

  action randomCandidateInvariant = {
    nondet i = 0.to(CandidateInvariantChoices.length() - 1).oneOf()
    all { attemptCandidateInvariant(CandidateInvariantChoices.nth(i)) }
  }

  action randomParentBuild = {
    nondet i = 0.to(ParentBuildChoices.length() - 1).oneOf()
    all { attemptParentBuild(ParentBuildChoices.nth(i)) }
  }

  action randomCompare = {
    nondet i = 0.to(CompareChoices.length() - 1).oneOf()
    all { attemptCompare(CompareChoices.nth(i)) }
  }

  action randomApply = {
    nondet i = 0.to(ApplyChoices.length() - 1).oneOf()
    all { attemptApply(ApplyChoices.nth(i)) }
  }

  action randomNotification = {
    nondet i = 0.to(NotificationChoices.length() - 1).oneOf()
    all { attemptNotification(NotificationChoices.nth(i)) }
  }

  action randomSupersede = {
    nondet i = 0.to(SupersedeChoices.length() - 1).oneOf()
    all { attemptSupersede(SupersedeChoices.nth(i)) }
  }

  action randomSettledView = {
    nondet i = 0.to(SettledViewChoices.length() - 1).oneOf()
    all { attemptSettledView(SettledViewChoices.nth(i)) }
  }

  action randomLiveness = {
    nondet i = 0.to(LivenessChoices.length() - 1).oneOf()
    all { attemptLiveness(LivenessChoices.nth(i)) }
  }

  action step = any {
    randomPolicy,
    randomEligibility,
    randomSettle,
    randomAdmit,
    randomResolve,
    randomAbandon,
    randomTuning,
    randomPrepare,
    randomCandidateAuth,
    randomCandidateInvariant,
    randomParentBuild,
    randomCompare,
    randomApply,
    randomNotification,
    randomSupersede,
    randomSettledView,
    randomLiveness
  }
}
