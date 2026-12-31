// Marmot durability/restart model: recoverable facts, restart equivalence,
// publish/convergence interruption boundaries, observer-atomic transitions,
// missing/corrupt material handling and application-effect identity after restart.
// Upstream: protocol-core/durability.md.
module durability {
  type Projection = {
    canonical: int,
    disposition: int,
    gate: int,
    outbound_resolved: bool,
    effect_present: bool
  }

  type FactInput = {
    fact_kind: str,
    needed_by_future: bool,
    retained_or_reconstructible: bool,
    release_requested: bool
  }
  type FactEvent = {
    input: FactInput,
    retained_after: bool,
    released: bool,
    continuation_allowed: bool
  }

  type PrePublishInput = {
    publish_attempt: bool,
    obligation_recoverable: bool,
    prior_state_recoverable: bool,
    pending_state_recoverable: bool
  }
  type PrePublishEvent = { input: PrePublishInput, permitted: bool }

  type RestartInput = {
    timers_changed: bool,
    pass_partition_changed: bool,
    work_order_changed: bool,
    device_speed_changed: bool,
    retained_inputs_same: bool,
    required_fact_reconstructible: bool,
    input_closed: bool,
    uninterrupted_projection: int,
    restarted_projection: int,
    uninterrupted_disposition: int,
    restarted_disposition: int,
    delayed: bool,
    safe_intermediate_pass: bool,
    transition_unapplied: bool,
    outbound_blocked: bool
  }
  type RestartEvent = {
    input: RestartInput,
    projection_before: Projection,
    projection_after: Projection,
    convergence_ok: bool,
    blocking_ok: bool
  }

  type PreparedInput = {
    possible_external_publish: bool,
    choice: str,
    exposes_pending_canonical: bool
  }
  type PreparedEvent = {
    input: PreparedInput,
    permitted: bool,
    lifecycle_after: int,
    pending_exposed: bool
  }

  type UncertainInput = {
    external_acceptance_possible: bool,
    acknowledgement_available: bool,
    choice: str
  }
  type UncertainEvent = {
    input: UncertainInput,
    permitted: bool,
    lifecycle_after: int,
    remains_pending: bool,
    assumes_success: bool,
    assumes_failure: bool,
    same_obligation_republished: bool,
    replaced_with_new_commit: bool
  }

  type ConfirmedInput = {
    publication_confirmed: bool,
    apply_incomplete: bool,
    choice: str
  }
  type ConfirmedEvent = {
    input: ConfirmedInput,
    permitted: bool,
    lifecycle_after: int,
    generated_replacement: bool,
    exposed_partial: bool,
    applied_once: bool
  }

  type DerivedInput = {
    apply_complete: bool,
    derived_incomplete: bool,
    choice: str
  }
  type DerivedEvent = {
    input: DerivedInput,
    permitted: bool,
    lifecycle_after: int,
    reapplied_commit: bool,
    reopened_pending: bool,
    reconstructed_derived: bool
  }

  type UnrecoverableInput = {
    external_acceptance_cannot_be_excluded: bool,
    obligation_or_state_permanently_missing: bool,
    verified_repair_available: bool,
    choice: str
  }
  type UnrecoverableEvent = {
    input: UnrecoverableInput,
    permitted: bool,
    enters_unrecoverable: bool,
    discarded_uncertainty: bool,
    prepared_new_change: bool,
    selected_local_branch: bool
  }

  type CollectionInput = {
    boundaries_reconstructible: bool,
    volatile_membership_lost: bool,
    elapsed_time_lost: bool,
    choice: str
  }
  type CollectionEvent = {
    input: CollectionInput,
    permitted: bool,
    restarted_timers: bool,
    omitted_admitted_input: bool,
    resumed_pass: bool,
    started_new_pass: bool
  }

  type BatchInput = {
    choice: str,
    batch_size: int,
    resolved_count: int,
    applied_count: int,
    all_still_eligible_admitted: bool,
    later_retained_excluded: bool
  }
  type BatchEvent = {
    input: BatchInput,
    permitted: bool,
    resolved_subset: bool,
    applied_subset: bool
  }

  type BranchInput = {
    choice: str,
    canonical_side: str,
    dispositions_side: str,
    gates_side: str,
    effects_side: str
  }
  type BranchEvent = {
    input: BranchInput,
    permitted: bool,
    mixed_projection_exposed: bool
  }

  type SelectLossInput = {
    admitted_input_missing: bool,
    candidate_parent_missing: bool,
    dependency_missing: bool,
    affects_selection: bool,
    choice: str
  }
  type SelectLossEvent = {
    input: SelectLossInput,
    permitted: bool,
    hidden_by_local_branch: bool
  }

  type AtomicInput = {
    transition_kind: str,
    parts_total: int,
    parts_applied: int,
    observer_sees: int,
    projection_consistent: bool
  }
  type AtomicEvent = {
    input: AtomicInput,
    permitted: bool,
    partial_transition_exposed: bool,
    inconsistent_projection_exposed: bool
  }

  type LifecycleInput = { work_incomplete: bool, lifecycle: int }
  type LifecycleEvent = { input: LifecycleInput, permitted: bool }

  type ReproduceInput = {
    authenticated_inputs_reproduce_fact: bool,
    choice: str
  }
  type ReproduceEvent = { input: ReproduceInput, permitted: bool }

  type MissingInput = {
    canonical_missing_permanent: bool,
    maybe_published_transition: bool,
    selection_relevant_missing: bool,
    verified_repair_path: bool,
    choice: str
  }
  type MissingEvent = {
    input: MissingInput,
    permitted: bool,
    repair_permitted: bool,
    selected_local_branch: bool,
    shortened_horizon: bool,
    discarded_uncertain: bool,
    terminalized_input: bool
  }

  type DerivedLossInput = {
    only_derived_lost: bool,
    canonical_intact: bool,
    admitted_inputs_intact: bool,
    reconstructible_exactly: bool
  }
  type DerivedLossEvent = {
    input: DerivedLossInput,
    unrecoverable_required: bool,
    reconstruction_permitted: bool
  }

  type ReconstructInput = {
    derived_reconstruction_needed: bool,
    reconstruction_complete: bool,
    choice: str
  }
  type ReconstructEvent = {
    input: ReconstructInput,
    permitted: bool,
    claimed_settled: bool,
    exposed_guessed_projection: bool
  }

  type EffectInput = {
    effect_kind: str,
    effect_identity: int,
    identity_basis: str,
    already_effective: bool,
    replay_or_restart: bool,
    choice: str
  }
  type EffectEvent = {
    input: EffectInput,
    permitted: bool,
    effective_output_created: bool,
    duplicate_effective: bool,
    identity_ok: bool,
    reinit_identity_ok: bool
  }

  type ObservationInput = {
    restart_occurred: bool,
    observation_boundary_established: bool,
    relies_on_projection: bool,
    projection_reexposed_first: bool,
    choice: str
  }
  type ObservationEvent = {
    input: ObservationInput,
    permitted: bool,
    suppression_without_reexpose: bool,
    suppressed_without_observation: bool,
    reemitted_same_identity: bool,
    reexposed_projection: bool
  }

  type DState = {
    crashed: bool,
    projection: Projection,
    fact_events: List[FactEvent],
    prepublish_events: List[PrePublishEvent],
    restart_events: List[RestartEvent],
    prepared_events: List[PreparedEvent],
    uncertain_events: List[UncertainEvent],
    confirmed_events: List[ConfirmedEvent],
    derived_events: List[DerivedEvent],
    unrecoverable_events: List[UnrecoverableEvent],
    collection_events: List[CollectionEvent],
    batch_events: List[BatchEvent],
    branch_events: List[BranchEvent],
    selectloss_events: List[SelectLossEvent],
    atomic_events: List[AtomicEvent],
    lifecycle_events: List[LifecycleEvent],
    reproduce_events: List[ReproduceEvent],
    missing_events: List[MissingEvent],
    derived_loss_events: List[DerivedLossEvent],
    reconstruct_events: List[ReconstructEvent],
    effect_events: List[EffectEvent],
    observe_events: List[ObservationEvent]
  }

  var s: DState

  // Model decision helpers (not used by properties).

  pure def factCanRelease(x: FactInput): bool =
    not(x.needed_by_future)

  pure def factContinuationAllowed(x: FactInput): bool =
    if (x.needed_by_future)
      x.retained_or_reconstructible and not(x.release_requested and factCanRelease(x))
    else true

  pure def prepublishAllowed(x: PrePublishInput): bool =
    x.obligation_recoverable and x.prior_state_recoverable and x.pending_state_recoverable

  pure def restartProjection(p: Projection): Projection = {
    canonical: p.canonical,
    disposition: p.disposition,
    gate: p.gate,
    outbound_resolved: p.outbound_resolved,
    effect_present: p.effect_present
  }

  pure def restartConvergenceOk(x: RestartInput): bool =
    if (x.retained_inputs_same and x.input_closed)
      x.uninterrupted_projection == x.restarted_projection and
        x.uninterrupted_disposition == x.restarted_disposition
    else true

  pure def restartBlockingOk(x: RestartInput): bool =
    if (not(x.required_fact_reconstructible))
      x.transition_unapplied and x.outbound_blocked
    else true

  pure def preparedAllowed(x: PreparedInput): bool =
    (not(x.possible_external_publish)) and
    (x.choice == "abandon" or x.choice == "retry_exact") and
    not(x.exposes_pending_canonical)

  pure def uncertainCase(x: UncertainInput): bool =
    x.external_acceptance_possible and not(x.acknowledgement_available)

  pure def uncertainActionAllowed(x: UncertainInput): bool =
    if (uncertainCase(x))
      x.choice == "stay_pending" or x.choice == "republish_identical"
    else true

  pure def confirmedActionAllowed(x: ConfirmedInput): bool =
    if (x.publication_confirmed and x.apply_incomplete)
      x.choice == "resume_merging" or x.choice == "replay_deterministic"
    else true

  pure def derivedActionAllowed(x: DerivedInput): bool =
    if (x.apply_complete and x.derived_incomplete)
      x.choice == "reconstruct"
    else true

  pure def unrecoverableCondition(x: UnrecoverableInput): bool =
    x.external_acceptance_cannot_be_excluded and
      x.obligation_or_state_permanently_missing and
      not(x.verified_repair_available)

  pure def unrecoverableActionAllowed(x: UnrecoverableInput): bool =
    if (unrecoverableCondition(x))
      x.choice == "enter_unrecoverable"
    else true

  pure def collectionActionAllowed(x: CollectionInput): bool =
    if (x.choice == "resume_same_pass") x.boundaries_reconstructible
    else if (x.choice == "start_new_pass") true
    else if (x.choice == "restart_timers") true
    else false

  pure def batchActionAllowed(x: BatchInput): bool =
    if (x.choice == "resume_full")
      x.resolved_count == x.batch_size and
        (x.applied_count == 0 or x.applied_count == x.batch_size)
    else if (x.choice == "abandon_readmit")
      x.applied_count == 0 and x.batch_size > 0 and
        x.all_still_eligible_admitted and x.later_retained_excluded
    else false

  pure def branchSidesEqual(x: BranchInput): bool =
    x.canonical_side == x.dispositions_side and
      x.canonical_side == x.gates_side and
      x.canonical_side == x.effects_side

  pure def branchActionOk(x: BranchInput): bool =
    (x.choice == "recover_before" or x.choice == "recover_after") and
      branchSidesEqual(x) and
      (x.canonical_side == "before" or x.canonical_side == "after")

  pure def selectLossCondition(x: SelectLossInput): bool =
    (x.admitted_input_missing or x.candidate_parent_missing or x.dependency_missing) and
      x.affects_selection

  pure def selectLossActionAllowed(x: SelectLossInput): bool =
    if (selectLossCondition(x)) x.choice == "handle_missing" else true

  pure def atomicComplete(x: AtomicInput): bool =
    x.parts_applied == 0 or x.parts_applied == x.parts_total

  pure def atomicExposureAllowed(x: AtomicInput): bool =
    atomicComplete(x) and x.projection_consistent

  pure def lifecycleExposureAllowed(x: LifecycleInput): bool =
    x.work_incomplete or
      not(x.lifecycle == 1 or x.lifecycle == 2 or x.lifecycle == 3)

  pure def reproduceActionAllowed(x: ReproduceInput): bool =
    if (x.authenticated_inputs_reproduce_fact)
      x.choice == "continue_from_reproduced"
    else true

  pure def unrecoverableMissing(x: MissingInput): bool =
    (x.canonical_missing_permanent or x.maybe_published_transition or
      x.selection_relevant_missing) and not(x.verified_repair_path)

  pure def missingActionAllowed(x: MissingInput): bool =
    if (unrecoverableMissing(x))
      x.choice == "enter_unrecoverable"
    else true

  pure def repairActionAllowed(x: MissingInput): bool =
    x.choice == "repair" and x.verified_repair_path

  pure def derivedOnlyReconstructible(x: DerivedLossInput): bool =
    x.only_derived_lost and x.canonical_intact and
      x.admitted_inputs_intact and x.reconstructible_exactly

  pure def derivedLossUnrecoverableRequired(x: DerivedLossInput): bool =
    not(derivedOnlyReconstructible(x))

  pure def reconstructIncomplete(x: ReconstructInput): bool =
    x.derived_reconstruction_needed and not(x.reconstruction_complete)

  pure def reconstructActionAllowed(x: ReconstructInput): bool =
    if (reconstructIncomplete(x))
      x.choice == "continue_waiting" or x.choice == "finish_reconstruct"
    else true

  pure def effectReplayAllowed(x: EffectInput): bool =
    not(x.already_effective and x.replay_or_restart and x.choice == "emit_duplicate")

  pure def effectIdentityValid(x: EffectInput): bool =
    x.identity_basis == "commit_digest" or
      x.identity_basis == "stable_message_identity" or
      x.identity_basis == "selected_state_and_inputs"

  pure def reinitIdentityValid(x: EffectInput): bool =
    not(x.effect_kind == "reinit_state_notification") or
      x.identity_basis == "commit_digest"

  pure def observationActionAllowed(x: ObservationInput): bool =
    if (x.restart_occurred and not(x.observation_boundary_established))
      x.choice == "reemit_same" or x.choice == "reexpose"
    else if (x.restart_occurred and x.choice == "suppress" and x.relies_on_projection)
      x.projection_reexposed_first
    else true

  // Template lists.

  pure val FactChoices: List[FactInput] = List(
    { fact_kind: "canonical_state", needed_by_future: true, retained_or_reconstructible: true, release_requested: false },
    { fact_kind: "candidate_state", needed_by_future: true, retained_or_reconstructible: false, release_requested: false },
    { fact_kind: "terminal_record", needed_by_future: false, retained_or_reconstructible: true, release_requested: true },
    { fact_kind: "admitted_input", needed_by_future: true, retained_or_reconstructible: true, release_requested: true }
  )

  pure val PrePublishChoices: List[PrePublishInput] = List(
    { publish_attempt: true, obligation_recoverable: true, prior_state_recoverable: true, pending_state_recoverable: true },
    { publish_attempt: true, obligation_recoverable: false, prior_state_recoverable: true, pending_state_recoverable: true },
    { publish_attempt: true, obligation_recoverable: true, prior_state_recoverable: false, pending_state_recoverable: true },
    { publish_attempt: true, obligation_recoverable: true, prior_state_recoverable: true, pending_state_recoverable: false }
  )

  pure val RestartChoices: List[RestartInput] = List(
    { timers_changed: true, pass_partition_changed: false, work_order_changed: false, device_speed_changed: false, retained_inputs_same: true, required_fact_reconstructible: true, input_closed: true, uninterrupted_projection: 1, restarted_projection: 1, uninterrupted_disposition: 1, restarted_disposition: 1, delayed: true, safe_intermediate_pass: true, transition_unapplied: false, outbound_blocked: false },
    { timers_changed: false, pass_partition_changed: false, work_order_changed: true, device_speed_changed: false, retained_inputs_same: true, required_fact_reconstructible: true, input_closed: true, uninterrupted_projection: 1, restarted_projection: 2, uninterrupted_disposition: 1, restarted_disposition: 1, delayed: false, safe_intermediate_pass: false, transition_unapplied: false, outbound_blocked: false },
    { timers_changed: false, pass_partition_changed: true, work_order_changed: false, device_speed_changed: false, retained_inputs_same: true, required_fact_reconstructible: true, input_closed: false, uninterrupted_projection: 1, restarted_projection: 2, uninterrupted_disposition: 1, restarted_disposition: 1, delayed: true, safe_intermediate_pass: true, transition_unapplied: false, outbound_blocked: false },
    { timers_changed: false, pass_partition_changed: false, work_order_changed: false, device_speed_changed: true, retained_inputs_same: false, required_fact_reconstructible: true, input_closed: true, uninterrupted_projection: 1, restarted_projection: 2, uninterrupted_disposition: 1, restarted_disposition: 1, delayed: false, safe_intermediate_pass: false, transition_unapplied: false, outbound_blocked: false },
    { timers_changed: false, pass_partition_changed: false, work_order_changed: false, device_speed_changed: false, retained_inputs_same: true, required_fact_reconstructible: false, input_closed: true, uninterrupted_projection: 1, restarted_projection: 1, uninterrupted_disposition: 1, restarted_disposition: 1, delayed: false, safe_intermediate_pass: false, transition_unapplied: true, outbound_blocked: true },
    { timers_changed: false, pass_partition_changed: false, work_order_changed: false, device_speed_changed: false, retained_inputs_same: true, required_fact_reconstructible: false, input_closed: true, uninterrupted_projection: 1, restarted_projection: 1, uninterrupted_disposition: 1, restarted_disposition: 1, delayed: false, safe_intermediate_pass: false, transition_unapplied: false, outbound_blocked: false }
  )

  pure val PreparedChoices: List[PreparedInput] = List(
    { possible_external_publish: false, choice: "abandon", exposes_pending_canonical: false },
    { possible_external_publish: false, choice: "retry_exact", exposes_pending_canonical: false },
    { possible_external_publish: false, choice: "expose_pending", exposes_pending_canonical: true },
    { possible_external_publish: false, choice: "new_commit", exposes_pending_canonical: false }
  )

  pure val UncertainChoices: List[UncertainInput] = List(
    { external_acceptance_possible: true, acknowledgement_available: false, choice: "stay_pending" },
    { external_acceptance_possible: true, acknowledgement_available: false, choice: "republish_identical" },
    { external_acceptance_possible: true, acknowledgement_available: false, choice: "replace_new_commit" },
    { external_acceptance_possible: true, acknowledgement_available: false, choice: "assume_success" },
    { external_acceptance_possible: true, acknowledgement_available: false, choice: "assume_failure" }
  )

  pure val ConfirmedChoices: List[ConfirmedInput] = List(
    { publication_confirmed: true, apply_incomplete: true, choice: "resume_merging" },
    { publication_confirmed: true, apply_incomplete: true, choice: "replay_deterministic" },
    { publication_confirmed: true, apply_incomplete: true, choice: "generate_replacement" },
    { publication_confirmed: true, apply_incomplete: true, choice: "expose_partial" }
  )

  pure val DerivedChoices: List[DerivedInput] = List(
    { apply_complete: true, derived_incomplete: true, choice: "reconstruct" },
    { apply_complete: true, derived_incomplete: true, choice: "reapply_commit" },
    { apply_complete: true, derived_incomplete: true, choice: "reopen_pending" },
    { apply_complete: true, derived_incomplete: true, choice: "generate_replacement" }
  )

  pure val UnrecoverableChoices: List[UnrecoverableInput] = List(
    { external_acceptance_cannot_be_excluded: true, obligation_or_state_permanently_missing: true, verified_repair_available: false, choice: "enter_unrecoverable" },
    { external_acceptance_cannot_be_excluded: true, obligation_or_state_permanently_missing: true, verified_repair_available: false, choice: "discard_uncertainty" },
    { external_acceptance_cannot_be_excluded: true, obligation_or_state_permanently_missing: true, verified_repair_available: false, choice: "prepare_new_change" },
    { external_acceptance_cannot_be_excluded: true, obligation_or_state_permanently_missing: true, verified_repair_available: false, choice: "select_local_branch" },
    { external_acceptance_cannot_be_excluded: true, obligation_or_state_permanently_missing: true, verified_repair_available: false, choice: "repair" }
  )

  pure val CollectionChoices: List[CollectionInput] = List(
    { boundaries_reconstructible: true, volatile_membership_lost: true, elapsed_time_lost: true, choice: "resume_same_pass" },
    { boundaries_reconstructible: false, volatile_membership_lost: true, elapsed_time_lost: false, choice: "resume_same_pass" },
    { boundaries_reconstructible: false, volatile_membership_lost: true, elapsed_time_lost: false, choice: "start_new_pass" },
    { boundaries_reconstructible: false, volatile_membership_lost: false, elapsed_time_lost: true, choice: "restart_timers" },
    { boundaries_reconstructible: true, volatile_membership_lost: true, elapsed_time_lost: true, choice: "omit_admitted" }
  )

  pure val BatchChoices: List[BatchInput] = List(
    { choice: "resume_full", batch_size: 2, resolved_count: 2, applied_count: 2, all_still_eligible_admitted: false, later_retained_excluded: true },
    { choice: "abandon_readmit", batch_size: 2, resolved_count: 0, applied_count: 0, all_still_eligible_admitted: true, later_retained_excluded: true },
    { choice: "resume_full", batch_size: 2, resolved_count: 1, applied_count: 0, all_still_eligible_admitted: false, later_retained_excluded: true },
    { choice: "resume_full", batch_size: 2, resolved_count: 2, applied_count: 1, all_still_eligible_admitted: false, later_retained_excluded: true },
    { choice: "abandon_readmit", batch_size: 2, resolved_count: 0, applied_count: 1, all_still_eligible_admitted: true, later_retained_excluded: true },
    { choice: "abandon_readmit", batch_size: 2, resolved_count: 0, applied_count: 0, all_still_eligible_admitted: false, later_retained_excluded: true }
  )

  pure val BranchChoices: List[BranchInput] = List(
    { choice: "recover_before", canonical_side: "before", dispositions_side: "before", gates_side: "before", effects_side: "before" },
    { choice: "recover_after", canonical_side: "after", dispositions_side: "after", gates_side: "after", effects_side: "after" },
    { choice: "recover_before", canonical_side: "before", dispositions_side: "after", gates_side: "before", effects_side: "before" },
    { choice: "recover_before", canonical_side: "before", dispositions_side: "before", gates_side: "after", effects_side: "before" },
    { choice: "mixed_sides", canonical_side: "before", dispositions_side: "before", gates_side: "before", effects_side: "before" }
  )

  pure val SelectLossChoices: List[SelectLossInput] = List(
    { admitted_input_missing: true, candidate_parent_missing: false, dependency_missing: false, affects_selection: true, choice: "handle_missing" },
    { admitted_input_missing: true, candidate_parent_missing: false, dependency_missing: false, affects_selection: true, choice: "resolve_local_branch" },
    { admitted_input_missing: false, candidate_parent_missing: false, dependency_missing: false, affects_selection: false, choice: "resolve_local_branch" }
  )

  pure val AtomicChoices: List[AtomicInput] = List(
    { transition_kind: "prepare_commit", parts_total: 2, parts_applied: 2, observer_sees: 2, projection_consistent: true },
    { transition_kind: "selected_branch_apply", parts_total: 3, parts_applied: 2, observer_sees: 2, projection_consistent: true },
    { transition_kind: "selected_branch_apply", parts_total: 3, parts_applied: 0, observer_sees: 0, projection_consistent: true },
    { transition_kind: "local_leaf_removal", parts_total: 2, parts_applied: 2, observer_sees: 2, projection_consistent: true },
    { transition_kind: "disband", parts_total: 4, parts_applied: 4, observer_sees: 4, projection_consistent: true },
    { transition_kind: "reinit", parts_total: 5, parts_applied: 2, observer_sees: 2, projection_consistent: true },
    { transition_kind: "construct_g_new", parts_total: 4, parts_applied: 4, observer_sees: 4, projection_consistent: false },
    { transition_kind: "install_g_new", parts_total: 5, parts_applied: 5, observer_sees: 5, projection_consistent: true }
  )

  pure val LifecycleChoices: List[LifecycleInput] = List(
    { work_incomplete: true, lifecycle: 1 },
    { work_incomplete: true, lifecycle: 2 },
    { work_incomplete: true, lifecycle: 3 },
    { work_incomplete: false, lifecycle: 1 },
    { work_incomplete: false, lifecycle: 0 }
  )

  pure val ReproduceChoices: List[ReproduceInput] = List(
    { authenticated_inputs_reproduce_fact: true, choice: "continue_from_reproduced" },
    { authenticated_inputs_reproduce_fact: true, choice: "block" },
    { authenticated_inputs_reproduce_fact: false, choice: "continue_from_reproduced" }
  )

  pure val MissingChoices: List[MissingInput] = List(
    { canonical_missing_permanent: true, maybe_published_transition: false, selection_relevant_missing: false, verified_repair_path: false, choice: "enter_unrecoverable" },
    { canonical_missing_permanent: true, maybe_published_transition: false, selection_relevant_missing: false, verified_repair_path: false, choice: "select_local_branch" },
    { canonical_missing_permanent: false, maybe_published_transition: true, selection_relevant_missing: false, verified_repair_path: false, choice: "shorten_horizon" },
    { canonical_missing_permanent: false, maybe_published_transition: false, selection_relevant_missing: true, verified_repair_path: false, choice: "discard_uncertain" },
    { canonical_missing_permanent: true, maybe_published_transition: false, selection_relevant_missing: false, verified_repair_path: false, choice: "terminalize_input" },
    { canonical_missing_permanent: false, maybe_published_transition: true, selection_relevant_missing: false, verified_repair_path: true, choice: "repair" },
    { canonical_missing_permanent: false, maybe_published_transition: true, selection_relevant_missing: false, verified_repair_path: false, choice: "repair" },
    { canonical_missing_permanent: false, maybe_published_transition: false, selection_relevant_missing: false, verified_repair_path: false, choice: "repair" }
  )

  pure val DerivedLossChoices: List[DerivedLossInput] = List(
    { only_derived_lost: true, canonical_intact: true, admitted_inputs_intact: true, reconstructible_exactly: true },
    { only_derived_lost: true, canonical_intact: true, admitted_inputs_intact: true, reconstructible_exactly: false },
    { only_derived_lost: true, canonical_intact: true, admitted_inputs_intact: false, reconstructible_exactly: true }
  )

  pure val ReconstructChoices: List[ReconstructInput] = List(
    { derived_reconstruction_needed: true, reconstruction_complete: false, choice: "continue_waiting" },
    { derived_reconstruction_needed: true, reconstruction_complete: false, choice: "claim_settled" },
    { derived_reconstruction_needed: true, reconstruction_complete: false, choice: "expose_guessed_projection" },
    { derived_reconstruction_needed: true, reconstruction_complete: true, choice: "claim_settled" }
  )

  pure val EffectChoices: List[EffectInput] = List(
    { effect_kind: "app_delivery", effect_identity: 1, identity_basis: "stable_message_identity", already_effective: true, replay_or_restart: true, choice: "emit" },
    { effect_kind: "state_change", effect_identity: 2, identity_basis: "selected_state_and_inputs", already_effective: true, replay_or_restart: true, choice: "emit_duplicate" },
    { effect_kind: "reinit_state_notification", effect_identity: 3, identity_basis: "commit_digest", already_effective: true, replay_or_restart: true, choice: "emit" },
    { effect_kind: "reinit_state_notification", effect_identity: 4, identity_basis: "receipt_order", already_effective: true, replay_or_restart: true, choice: "emit" },
    { effect_kind: "app_delivery", effect_identity: 5, identity_basis: "storage_id", already_effective: false, replay_or_restart: false, choice: "emit" },
    { effect_kind: "app_delivery", effect_identity: 6, identity_basis: "commit_digest", already_effective: false, replay_or_restart: false, choice: "emit" }
  )

  pure val ObservationChoices: List[ObservationInput] = List(
    { restart_occurred: true, observation_boundary_established: false, relies_on_projection: false, projection_reexposed_first: false, choice: "reemit_same" },
    { restart_occurred: true, observation_boundary_established: false, relies_on_projection: true, projection_reexposed_first: false, choice: "reexpose" },
    { restart_occurred: true, observation_boundary_established: false, relies_on_projection: false, projection_reexposed_first: false, choice: "suppress" },
    { restart_occurred: true, observation_boundary_established: true, relies_on_projection: true, projection_reexposed_first: false, choice: "suppress" },
    { restart_occurred: true, observation_boundary_established: true, relies_on_projection: true, projection_reexposed_first: true, choice: "suppress" },
    { restart_occurred: true, observation_boundary_established: true, relies_on_projection: false, projection_reexposed_first: false, choice: "suppress" }
  )

  action init = all {
    s' = {
      crashed: false,
      projection: { canonical: 1, disposition: 1, gate: 0, outbound_resolved: false, effect_present: true },
      fact_events: List(),
      prepublish_events: List(),
      restart_events: List(),
      prepared_events: List(),
      uncertain_events: List(),
      confirmed_events: List(),
      derived_events: List(),
      unrecoverable_events: List(),
      collection_events: List(),
      batch_events: List(),
      branch_events: List(),
      selectloss_events: List(),
      atomic_events: List(),
      lifecycle_events: List(),
      reproduce_events: List(),
      missing_events: List(),
      derived_loss_events: List(),
      reconstruct_events: List(),
      effect_events: List(),
      observe_events: List()
    }
  }

  action crash = all {
    s' = s.with("crashed", true)
  }

  action attemptRestart(x: RestartInput): bool = {
    val pBefore = s.projection
    val pAfter = restartProjection(pBefore)
    val ev: RestartEvent = {
      input: x,
      projection_before: pBefore,
      projection_after: pAfter,
      convergence_ok: restartConvergenceOk(x),
      blocking_ok: restartBlockingOk(x)
    }
    val withProj = s.with("projection", pAfter)
    val withCrash = withProj.with("crashed", false)
    val nextState = withCrash.with("restart_events", s.restart_events.append(ev))
    all { s.crashed, s' = nextState }
  }

  action restart = {
    nondet idx = RestartChoices.indices().oneOf()
    attemptRestart(RestartChoices.nth(idx))
  }

  action attemptFact(x: FactInput): bool = {
    val released = x.release_requested and factCanRelease(x)
    val retainedAfter = x.retained_or_reconstructible and not(released)
    val ev: FactEvent = {
      input: x,
      retained_after: retainedAfter,
      released: released,
      continuation_allowed: factContinuationAllowed(x)
    }
    all { s' = s.with("fact_events", s.fact_events.append(ev)) }
  }

  action attemptPrePublish(x: PrePublishInput): bool = {
    val ev: PrePublishEvent = { input: x, permitted: prepublishAllowed(x) }
    all { s' = s.with("prepublish_events", s.prepublish_events.append(ev)) }
  }

  action attemptPrepared(x: PreparedInput): bool = {
    val allowed = preparedAllowed(x)
    val ev: PreparedEvent = {
      input: x,
      permitted: allowed,
      lifecycle_after: if (x.choice == "abandon") 0 else 1,
      pending_exposed: allowed and x.exposes_pending_canonical
    }
    all { s' = s.with("prepared_events", s.prepared_events.append(ev)) }
  }

  action attemptUncertain(x: UncertainInput): bool = {
    val allowed = uncertainActionAllowed(x)
    val uncertain = uncertainCase(x)
    val ev: UncertainEvent = {
      input: x,
      permitted: allowed,
      lifecycle_after: if (uncertain) 1 else 0,
      remains_pending: uncertain,
      assumes_success: allowed and x.choice == "assume_success",
      assumes_failure: allowed and x.choice == "assume_failure",
      same_obligation_republished: allowed and x.choice == "republish_identical",
      replaced_with_new_commit: allowed and x.choice == "replace_new_commit"
    }
    all { s' = s.with("uncertain_events", s.uncertain_events.append(ev)) }
  }

  action attemptConfirmed(x: ConfirmedInput): bool = {
    val allowed = confirmedActionAllowed(x)
    val ev: ConfirmedEvent = {
      input: x,
      permitted: allowed,
      lifecycle_after: if (x.choice == "resume_merging") 2 else 0,
      generated_replacement: allowed and x.choice == "generate_replacement",
      exposed_partial: allowed and x.choice == "expose_partial",
      applied_once: allowed and (x.choice == "resume_merging" or x.choice == "replay_deterministic")
    }
    all { s' = s.with("confirmed_events", s.confirmed_events.append(ev)) }
  }

  action attemptDerived(x: DerivedInput): bool = {
    val allowed = derivedActionAllowed(x)
    val ev: DerivedEvent = {
      input: x,
      permitted: allowed,
      lifecycle_after: 0,
      reapplied_commit: allowed and x.choice == "reapply_commit",
      reopened_pending: allowed and x.choice == "reopen_pending",
      reconstructed_derived: allowed and x.choice == "reconstruct"
    }
    all { s' = s.with("derived_events", s.derived_events.append(ev)) }
  }

  action attemptUnrecoverable(x: UnrecoverableInput): bool = {
    val allowed = unrecoverableActionAllowed(x)
    val ev: UnrecoverableEvent = {
      input: x,
      permitted: allowed,
      enters_unrecoverable: allowed and x.choice == "enter_unrecoverable",
      discarded_uncertainty: allowed and x.choice == "discard_uncertainty",
      prepared_new_change: allowed and x.choice == "prepare_new_change",
      selected_local_branch: allowed and x.choice == "select_local_branch"
    }
    all { s' = s.with("unrecoverable_events", s.unrecoverable_events.append(ev)) }
  }

  action attemptCollection(x: CollectionInput): bool = {
    val allowed = collectionActionAllowed(x)
    val ev: CollectionEvent = {
      input: x,
      permitted: allowed,
      restarted_timers: allowed and x.choice == "restart_timers",
      omitted_admitted_input: allowed and x.choice == "omit_admitted",
      resumed_pass: allowed and x.choice == "resume_same_pass",
      started_new_pass: allowed and x.choice == "start_new_pass"
    }
    all { s' = s.with("collection_events", s.collection_events.append(ev)) }
  }

  action attemptBatch(x: BatchInput): bool = {
    val allowed = batchActionAllowed(x)
    val ev: BatchEvent = {
      input: x,
      permitted: allowed,
      resolved_subset: allowed and x.resolved_count > 0 and x.resolved_count < x.batch_size,
      applied_subset: allowed and x.applied_count > 0 and x.applied_count < x.batch_size
    }
    all { s' = s.with("batch_events", s.batch_events.append(ev)) }
  }

  action attemptBranch(x: BranchInput): bool = {
    val allowed = branchActionOk(x)
    val ev: BranchEvent = {
      input: x,
      permitted: allowed,
      mixed_projection_exposed: allowed and not(branchSidesEqual(x))
    }
    all { s' = s.with("branch_events", s.branch_events.append(ev)) }
  }

  action attemptSelectLoss(x: SelectLossInput): bool = {
    val allowed = selectLossActionAllowed(x)
    val ev: SelectLossEvent = {
      input: x,
      permitted: allowed,
      hidden_by_local_branch: selectLossCondition(x) and allowed and
        x.choice == "resolve_local_branch"
    }
    all { s' = s.with("selectloss_events", s.selectloss_events.append(ev)) }
  }

  action attemptAtomic(x: AtomicInput): bool = {
    val allowed = atomicExposureAllowed(x)
    val complete = atomicComplete(x)
    val ev: AtomicEvent = {
      input: x,
      permitted: allowed,
      partial_transition_exposed: allowed and not(complete) and
        x.observer_sees > 0 and x.observer_sees < x.parts_total,
      inconsistent_projection_exposed: allowed and not(x.projection_consistent)
    }
    all { s' = s.with("atomic_events", s.atomic_events.append(ev)) }
  }

  action attemptLifecycle(x: LifecycleInput): bool = {
    val ev: LifecycleEvent = { input: x, permitted: lifecycleExposureAllowed(x) }
    all { s' = s.with("lifecycle_events", s.lifecycle_events.append(ev)) }
  }

  action attemptReproduce(x: ReproduceInput): bool = {
    val ev: ReproduceEvent = { input: x, permitted: reproduceActionAllowed(x) }
    all { s' = s.with("reproduce_events", s.reproduce_events.append(ev)) }
  }

  action attemptMissing(x: MissingInput): bool = {
    val allowed = missingActionAllowed(x)
    val ev: MissingEvent = {
      input: x,
      permitted: allowed,
      repair_permitted: repairActionAllowed(x),
      selected_local_branch: allowed and x.choice == "select_local_branch",
      shortened_horizon: allowed and x.choice == "shorten_horizon",
      discarded_uncertain: allowed and x.choice == "discard_uncertain",
      terminalized_input: allowed and x.choice == "terminalize_input"
    }
    all { s' = s.with("missing_events", s.missing_events.append(ev)) }
  }

  action attemptDerivedLoss(x: DerivedLossInput): bool = {
    val ev: DerivedLossEvent = {
      input: x,
      unrecoverable_required: derivedLossUnrecoverableRequired(x),
      reconstruction_permitted: derivedOnlyReconstructible(x)
    }
    all { s' = s.with("derived_loss_events", s.derived_loss_events.append(ev)) }
  }

  action attemptReconstruct(x: ReconstructInput): bool = {
    val allowed = reconstructActionAllowed(x)
    val ev: ReconstructEvent = {
      input: x,
      permitted: allowed,
      claimed_settled: allowed and x.choice == "claim_settled",
      exposed_guessed_projection: allowed and x.choice == "expose_guessed_projection"
    }
    all { s' = s.with("reconstruct_events", s.reconstruct_events.append(ev)) }
  }

  action attemptEffect(x: EffectInput): bool = {
    val allowed = effectReplayAllowed(x)
    val ev: EffectEvent = {
      input: x,
      permitted: allowed,
      effective_output_created: allowed and x.choice == "emit" and
        not(x.already_effective and x.replay_or_restart),
      duplicate_effective: allowed and x.choice == "emit_duplicate",
      identity_ok: effectIdentityValid(x),
      reinit_identity_ok: reinitIdentityValid(x)
    }
    all { s' = s.with("effect_events", s.effect_events.append(ev)) }
  }

  action attemptObserve(x: ObservationInput): bool = {
    val allowed = observationActionAllowed(x)
    val ev: ObservationEvent = {
      input: x,
      permitted: allowed,
      suppression_without_reexpose: allowed and x.choice == "suppress" and
        x.restart_occurred and x.relies_on_projection and
        not(x.projection_reexposed_first),
      suppressed_without_observation: allowed and x.choice == "suppress" and
        x.restart_occurred and not(x.observation_boundary_established),
      reemitted_same_identity: allowed and x.choice == "reemit_same" and x.restart_occurred,
      reexposed_projection: allowed and x.choice == "reexpose" and x.restart_occurred
    }
    all { s' = s.with("observe_events", s.observe_events.append(ev)) }
  }

  action randomFact = {
    nondet idx = FactChoices.indices().oneOf()
    attemptFact(FactChoices.nth(idx))
  }
  action randomPrePublish = {
    nondet idx = PrePublishChoices.indices().oneOf()
    attemptPrePublish(PrePublishChoices.nth(idx))
  }
  action randomPrepared = {
    nondet idx = PreparedChoices.indices().oneOf()
    attemptPrepared(PreparedChoices.nth(idx))
  }
  action randomUncertain = {
    nondet idx = UncertainChoices.indices().oneOf()
    attemptUncertain(UncertainChoices.nth(idx))
  }
  action randomConfirmed = {
    nondet idx = ConfirmedChoices.indices().oneOf()
    attemptConfirmed(ConfirmedChoices.nth(idx))
  }
  action randomDerived = {
    nondet idx = DerivedChoices.indices().oneOf()
    attemptDerived(DerivedChoices.nth(idx))
  }
  action randomUnrecoverable = {
    nondet idx = UnrecoverableChoices.indices().oneOf()
    attemptUnrecoverable(UnrecoverableChoices.nth(idx))
  }
  action randomCollection = {
    nondet idx = CollectionChoices.indices().oneOf()
    attemptCollection(CollectionChoices.nth(idx))
  }
  action randomBatch = {
    nondet idx = BatchChoices.indices().oneOf()
    attemptBatch(BatchChoices.nth(idx))
  }
  action randomBranch = {
    nondet idx = BranchChoices.indices().oneOf()
    attemptBranch(BranchChoices.nth(idx))
  }
  action randomSelectLoss = {
    nondet idx = SelectLossChoices.indices().oneOf()
    attemptSelectLoss(SelectLossChoices.nth(idx))
  }
  action randomAtomic = {
    nondet idx = AtomicChoices.indices().oneOf()
    attemptAtomic(AtomicChoices.nth(idx))
  }
  action randomLifecycle = {
    nondet idx = LifecycleChoices.indices().oneOf()
    attemptLifecycle(LifecycleChoices.nth(idx))
  }
  action randomReproduce = {
    nondet idx = ReproduceChoices.indices().oneOf()
    attemptReproduce(ReproduceChoices.nth(idx))
  }
  action randomMissing = {
    nondet idx = MissingChoices.indices().oneOf()
    attemptMissing(MissingChoices.nth(idx))
  }
  action randomDerivedLoss = {
    nondet idx = DerivedLossChoices.indices().oneOf()
    attemptDerivedLoss(DerivedLossChoices.nth(idx))
  }
  action randomReconstruct = {
    nondet idx = ReconstructChoices.indices().oneOf()
    attemptReconstruct(ReconstructChoices.nth(idx))
  }
  action randomEffect = {
    nondet idx = EffectChoices.indices().oneOf()
    attemptEffect(EffectChoices.nth(idx))
  }
  action randomObservation = {
    nondet idx = ObservationChoices.indices().oneOf()
    attemptObserve(ObservationChoices.nth(idx))
  }

  action step = any {
    crash,
    restart,
    randomFact,
    randomPrePublish,
    randomPrepared,
    randomUncertain,
    randomConfirmed,
    randomDerived,
    randomUnrecoverable,
    randomCollection,
    randomBatch,
    randomBranch,
    randomSelectLoss,
    randomAtomic,
    randomLifecycle,
    randomReproduce,
    randomMissing,
    randomDerivedLoss,
    randomReconstruct,
    randomEffect,
    randomObservation
  }
}
