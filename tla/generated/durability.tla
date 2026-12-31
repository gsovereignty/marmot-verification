------------------------------ MODULE durability ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (({ choice: Str, observation_boundary_established: Bool, projection_reexposed_first: Bool, relies_on_projection: Bool, restart_occurred: Bool }) => Bool);
*)
observationActionAllowed(x_1029) ==
  IF x_1029["restart_occurred"] /\ ~(x_1029["observation_boundary_established"])
  THEN x_1029["choice"] = "reemit_same" \/ x_1029["choice"] = "reexpose"
  ELSE IF (x_1029["restart_occurred"] /\ x_1029["choice"] = "suppress")
    /\ x_1029["relies_on_projection"]
  THEN x_1029["projection_reexposed_first"]
  ELSE TRUE

(*
  @type: (() => Seq({ fact_kind: Str, needed_by_future: Bool, release_requested: Bool, retained_or_reconstructible: Bool }));
*)
FactChoices ==
  <<
    [fact_kind |-> "canonical_state",
      needed_by_future |-> TRUE,
      retained_or_reconstructible |-> TRUE,
      release_requested |-> FALSE], [fact_kind |-> "candidate_state",
      needed_by_future |-> TRUE,
      retained_or_reconstructible |-> FALSE,
      release_requested |-> FALSE], [fact_kind |-> "terminal_record",
      needed_by_future |-> FALSE,
      retained_or_reconstructible |-> TRUE,
      release_requested |-> TRUE], [fact_kind |-> "admitted_input",
      needed_by_future |-> TRUE,
      retained_or_reconstructible |-> TRUE,
      release_requested |-> TRUE]
  >>

(*
  @type: (() => Seq({ obligation_recoverable: Bool, pending_state_recoverable: Bool, prior_state_recoverable: Bool, publish_attempt: Bool }));
*)
PrePublishChoices ==
  <<
    [publish_attempt |-> TRUE,
      obligation_recoverable |-> TRUE,
      prior_state_recoverable |-> TRUE,
      pending_state_recoverable |-> TRUE], [publish_attempt |-> TRUE,
      obligation_recoverable |-> FALSE,
      prior_state_recoverable |-> TRUE,
      pending_state_recoverable |-> TRUE], [publish_attempt |-> TRUE,
      obligation_recoverable |-> TRUE,
      prior_state_recoverable |-> FALSE,
      pending_state_recoverable |-> TRUE], [publish_attempt |-> TRUE,
      obligation_recoverable |-> TRUE,
      prior_state_recoverable |-> TRUE,
      pending_state_recoverable |-> FALSE]
  >>

(*
  @type: (() => Seq({ delayed: Bool, device_speed_changed: Bool, input_closed: Bool, outbound_blocked: Bool, pass_partition_changed: Bool, required_fact_reconstructible: Bool, restarted_disposition: Int, restarted_projection: Int, retained_inputs_same: Bool, safe_intermediate_pass: Bool, timers_changed: Bool, transition_unapplied: Bool, uninterrupted_disposition: Int, uninterrupted_projection: Int, work_order_changed: Bool }));
*)
RestartChoices ==
  <<
    [timers_changed |-> TRUE,
      pass_partition_changed |-> FALSE,
      work_order_changed |-> FALSE,
      device_speed_changed |-> FALSE,
      retained_inputs_same |-> TRUE,
      required_fact_reconstructible |-> TRUE,
      input_closed |-> TRUE,
      uninterrupted_projection |-> 1,
      restarted_projection |-> 1,
      uninterrupted_disposition |-> 1,
      restarted_disposition |-> 1,
      delayed |-> TRUE,
      safe_intermediate_pass |-> TRUE,
      transition_unapplied |-> FALSE,
      outbound_blocked |-> FALSE], [timers_changed |-> FALSE,
      pass_partition_changed |-> FALSE,
      work_order_changed |-> TRUE,
      device_speed_changed |-> FALSE,
      retained_inputs_same |-> TRUE,
      required_fact_reconstructible |-> TRUE,
      input_closed |-> TRUE,
      uninterrupted_projection |-> 1,
      restarted_projection |-> 2,
      uninterrupted_disposition |-> 1,
      restarted_disposition |-> 1,
      delayed |-> FALSE,
      safe_intermediate_pass |-> FALSE,
      transition_unapplied |-> FALSE,
      outbound_blocked |-> FALSE], [timers_changed |-> FALSE,
      pass_partition_changed |-> TRUE,
      work_order_changed |-> FALSE,
      device_speed_changed |-> FALSE,
      retained_inputs_same |-> TRUE,
      required_fact_reconstructible |-> TRUE,
      input_closed |-> FALSE,
      uninterrupted_projection |-> 1,
      restarted_projection |-> 2,
      uninterrupted_disposition |-> 1,
      restarted_disposition |-> 1,
      delayed |-> TRUE,
      safe_intermediate_pass |-> TRUE,
      transition_unapplied |-> FALSE,
      outbound_blocked |-> FALSE], [timers_changed |-> FALSE,
      pass_partition_changed |-> FALSE,
      work_order_changed |-> FALSE,
      device_speed_changed |-> TRUE,
      retained_inputs_same |-> FALSE,
      required_fact_reconstructible |-> TRUE,
      input_closed |-> TRUE,
      uninterrupted_projection |-> 1,
      restarted_projection |-> 2,
      uninterrupted_disposition |-> 1,
      restarted_disposition |-> 1,
      delayed |-> FALSE,
      safe_intermediate_pass |-> FALSE,
      transition_unapplied |-> FALSE,
      outbound_blocked |-> FALSE], [timers_changed |-> FALSE,
      pass_partition_changed |-> FALSE,
      work_order_changed |-> FALSE,
      device_speed_changed |-> FALSE,
      retained_inputs_same |-> TRUE,
      required_fact_reconstructible |-> FALSE,
      input_closed |-> TRUE,
      uninterrupted_projection |-> 1,
      restarted_projection |-> 1,
      uninterrupted_disposition |-> 1,
      restarted_disposition |-> 1,
      delayed |-> FALSE,
      safe_intermediate_pass |-> FALSE,
      transition_unapplied |-> TRUE,
      outbound_blocked |-> TRUE], [timers_changed |-> FALSE,
      pass_partition_changed |-> FALSE,
      work_order_changed |-> FALSE,
      device_speed_changed |-> FALSE,
      retained_inputs_same |-> TRUE,
      required_fact_reconstructible |-> FALSE,
      input_closed |-> TRUE,
      uninterrupted_projection |-> 1,
      restarted_projection |-> 1,
      uninterrupted_disposition |-> 1,
      restarted_disposition |-> 1,
      delayed |-> FALSE,
      safe_intermediate_pass |-> FALSE,
      transition_unapplied |-> FALSE,
      outbound_blocked |-> FALSE]
  >>

(*
  @type: (() => Seq({ choice: Str, exposes_pending_canonical: Bool, possible_external_publish: Bool }));
*)
PreparedChoices ==
  <<
    [possible_external_publish |-> FALSE,
      choice |-> "abandon",
      exposes_pending_canonical |-> FALSE], [possible_external_publish |-> FALSE,
      choice |-> "retry_exact",
      exposes_pending_canonical |-> FALSE], [possible_external_publish |-> FALSE,
      choice |-> "expose_pending",
      exposes_pending_canonical |-> TRUE], [possible_external_publish |-> FALSE,
      choice |-> "new_commit",
      exposes_pending_canonical |-> FALSE]
  >>

(*
  @type: (() => Seq({ acknowledgement_available: Bool, choice: Str, external_acceptance_possible: Bool }));
*)
UncertainChoices ==
  <<
    [external_acceptance_possible |-> TRUE,
      acknowledgement_available |-> FALSE,
      choice |-> "stay_pending"], [external_acceptance_possible |-> TRUE,
      acknowledgement_available |-> FALSE,
      choice |-> "republish_identical"], [external_acceptance_possible |-> TRUE,
      acknowledgement_available |-> FALSE,
      choice |-> "replace_new_commit"], [external_acceptance_possible |-> TRUE,
      acknowledgement_available |-> FALSE,
      choice |-> "assume_success"], [external_acceptance_possible |-> TRUE,
      acknowledgement_available |-> FALSE,
      choice |-> "assume_failure"]
  >>

(*
  @type: (() => Seq({ apply_incomplete: Bool, choice: Str, publication_confirmed: Bool }));
*)
ConfirmedChoices ==
  <<
    [publication_confirmed |-> TRUE,
      apply_incomplete |-> TRUE,
      choice |-> "resume_merging"], [publication_confirmed |-> TRUE,
      apply_incomplete |-> TRUE,
      choice |-> "replay_deterministic"], [publication_confirmed |-> TRUE,
      apply_incomplete |-> TRUE,
      choice |-> "generate_replacement"], [publication_confirmed |-> TRUE,
      apply_incomplete |-> TRUE,
      choice |-> "expose_partial"]
  >>

(*
  @type: (() => Seq({ apply_complete: Bool, choice: Str, derived_incomplete: Bool }));
*)
DerivedChoices ==
  <<
    [apply_complete |-> TRUE,
      derived_incomplete |-> TRUE,
      choice |-> "reconstruct"], [apply_complete |-> TRUE,
      derived_incomplete |-> TRUE,
      choice |-> "reapply_commit"], [apply_complete |-> TRUE,
      derived_incomplete |-> TRUE,
      choice |-> "reopen_pending"], [apply_complete |-> TRUE,
      derived_incomplete |-> TRUE,
      choice |-> "generate_replacement"]
  >>

(*
  @type: (() => Seq({ choice: Str, external_acceptance_cannot_be_excluded: Bool, obligation_or_state_permanently_missing: Bool, verified_repair_available: Bool }));
*)
UnrecoverableChoices ==
  <<
    [external_acceptance_cannot_be_excluded |-> TRUE,
      obligation_or_state_permanently_missing |-> TRUE,
      verified_repair_available |-> FALSE,
      choice |-> "enter_unrecoverable"], [external_acceptance_cannot_be_excluded |->
        TRUE,
      obligation_or_state_permanently_missing |-> TRUE,
      verified_repair_available |-> FALSE,
      choice |-> "discard_uncertainty"], [external_acceptance_cannot_be_excluded |->
        TRUE,
      obligation_or_state_permanently_missing |-> TRUE,
      verified_repair_available |-> FALSE,
      choice |-> "prepare_new_change"], [external_acceptance_cannot_be_excluded |->
        TRUE,
      obligation_or_state_permanently_missing |-> TRUE,
      verified_repair_available |-> FALSE,
      choice |-> "select_local_branch"], [external_acceptance_cannot_be_excluded |->
        TRUE,
      obligation_or_state_permanently_missing |-> TRUE,
      verified_repair_available |-> FALSE,
      choice |-> "repair"]
  >>

(*
  @type: (() => Seq({ boundaries_reconstructible: Bool, choice: Str, elapsed_time_lost: Bool, volatile_membership_lost: Bool }));
*)
CollectionChoices ==
  <<
    [boundaries_reconstructible |-> TRUE,
      volatile_membership_lost |-> TRUE,
      elapsed_time_lost |-> TRUE,
      choice |-> "resume_same_pass"], [boundaries_reconstructible |-> FALSE,
      volatile_membership_lost |-> TRUE,
      elapsed_time_lost |-> FALSE,
      choice |-> "resume_same_pass"], [boundaries_reconstructible |-> FALSE,
      volatile_membership_lost |-> TRUE,
      elapsed_time_lost |-> FALSE,
      choice |-> "start_new_pass"], [boundaries_reconstructible |-> FALSE,
      volatile_membership_lost |-> FALSE,
      elapsed_time_lost |-> TRUE,
      choice |-> "restart_timers"], [boundaries_reconstructible |-> TRUE,
      volatile_membership_lost |-> TRUE,
      elapsed_time_lost |-> TRUE,
      choice |-> "omit_admitted"]
  >>

(*
  @type: (() => Seq({ all_still_eligible_admitted: Bool, applied_count: Int, batch_size: Int, choice: Str, later_retained_excluded: Bool, resolved_count: Int }));
*)
BatchChoices ==
  <<
    [choice |-> "resume_full",
      batch_size |-> 2,
      resolved_count |-> 2,
      applied_count |-> 2,
      all_still_eligible_admitted |-> FALSE,
      later_retained_excluded |-> TRUE], [choice |-> "abandon_readmit",
      batch_size |-> 2,
      resolved_count |-> 0,
      applied_count |-> 0,
      all_still_eligible_admitted |-> TRUE,
      later_retained_excluded |-> TRUE], [choice |-> "resume_full",
      batch_size |-> 2,
      resolved_count |-> 1,
      applied_count |-> 0,
      all_still_eligible_admitted |-> FALSE,
      later_retained_excluded |-> TRUE], [choice |-> "resume_full",
      batch_size |-> 2,
      resolved_count |-> 2,
      applied_count |-> 1,
      all_still_eligible_admitted |-> FALSE,
      later_retained_excluded |-> TRUE], [choice |-> "abandon_readmit",
      batch_size |-> 2,
      resolved_count |-> 0,
      applied_count |-> 1,
      all_still_eligible_admitted |-> TRUE,
      later_retained_excluded |-> TRUE], [choice |-> "abandon_readmit",
      batch_size |-> 2,
      resolved_count |-> 0,
      applied_count |-> 0,
      all_still_eligible_admitted |-> FALSE,
      later_retained_excluded |-> TRUE]
  >>

(*
  @type: (() => Seq({ canonical_side: Str, choice: Str, dispositions_side: Str, effects_side: Str, gates_side: Str }));
*)
BranchChoices ==
  <<
    [choice |-> "recover_before",
      canonical_side |-> "before",
      dispositions_side |-> "before",
      gates_side |-> "before",
      effects_side |-> "before"], [choice |-> "recover_after",
      canonical_side |-> "after",
      dispositions_side |-> "after",
      gates_side |-> "after",
      effects_side |-> "after"], [choice |-> "recover_before",
      canonical_side |-> "before",
      dispositions_side |-> "after",
      gates_side |-> "before",
      effects_side |-> "before"], [choice |-> "recover_before",
      canonical_side |-> "before",
      dispositions_side |-> "before",
      gates_side |-> "after",
      effects_side |-> "before"], [choice |-> "mixed_sides",
      canonical_side |-> "before",
      dispositions_side |-> "before",
      gates_side |-> "before",
      effects_side |-> "before"]
  >>

(*
  @type: (() => Seq({ admitted_input_missing: Bool, affects_selection: Bool, candidate_parent_missing: Bool, choice: Str, dependency_missing: Bool }));
*)
SelectLossChoices ==
  <<
    [admitted_input_missing |-> TRUE,
      candidate_parent_missing |-> FALSE,
      dependency_missing |-> FALSE,
      affects_selection |-> TRUE,
      choice |-> "handle_missing"], [admitted_input_missing |-> TRUE,
      candidate_parent_missing |-> FALSE,
      dependency_missing |-> FALSE,
      affects_selection |-> TRUE,
      choice |-> "resolve_local_branch"], [admitted_input_missing |-> FALSE,
      candidate_parent_missing |-> FALSE,
      dependency_missing |-> FALSE,
      affects_selection |-> FALSE,
      choice |-> "resolve_local_branch"]
  >>

(*
  @type: (() => Seq({ observer_sees: Int, parts_applied: Int, parts_total: Int, projection_consistent: Bool, transition_kind: Str }));
*)
AtomicChoices ==
  <<
    [transition_kind |-> "prepare_commit",
      parts_total |-> 2,
      parts_applied |-> 2,
      observer_sees |-> 2,
      projection_consistent |-> TRUE], [transition_kind |->
        "selected_branch_apply",
      parts_total |-> 3,
      parts_applied |-> 2,
      observer_sees |-> 2,
      projection_consistent |-> TRUE], [transition_kind |->
        "selected_branch_apply",
      parts_total |-> 3,
      parts_applied |-> 0,
      observer_sees |-> 0,
      projection_consistent |-> TRUE], [transition_kind |-> "local_leaf_removal",
      parts_total |-> 2,
      parts_applied |-> 2,
      observer_sees |-> 2,
      projection_consistent |-> TRUE], [transition_kind |-> "disband",
      parts_total |-> 4,
      parts_applied |-> 4,
      observer_sees |-> 4,
      projection_consistent |-> TRUE], [transition_kind |-> "reinit",
      parts_total |-> 5,
      parts_applied |-> 2,
      observer_sees |-> 2,
      projection_consistent |-> TRUE], [transition_kind |-> "construct_g_new",
      parts_total |-> 4,
      parts_applied |-> 4,
      observer_sees |-> 4,
      projection_consistent |-> FALSE], [transition_kind |-> "install_g_new",
      parts_total |-> 5,
      parts_applied |-> 5,
      observer_sees |-> 5,
      projection_consistent |-> TRUE]
  >>

(*
  @type: (() => Seq({ lifecycle: Int, work_incomplete: Bool }));
*)
LifecycleChoices ==
  <<
    [work_incomplete |-> TRUE, lifecycle |-> 1], [work_incomplete |-> TRUE,
      lifecycle |-> 2], [work_incomplete |-> TRUE, lifecycle |-> 3], [work_incomplete |->
        FALSE,
      lifecycle |-> 1], [work_incomplete |-> FALSE, lifecycle |-> 0]
  >>

(*
  @type: (() => Seq({ authenticated_inputs_reproduce_fact: Bool, choice: Str }));
*)
ReproduceChoices ==
  <<
    [authenticated_inputs_reproduce_fact |-> TRUE,
      choice |-> "continue_from_reproduced"], [authenticated_inputs_reproduce_fact |->
        TRUE,
      choice |-> "block"], [authenticated_inputs_reproduce_fact |-> FALSE,
      choice |-> "continue_from_reproduced"]
  >>

(*
  @type: (() => Seq({ canonical_missing_permanent: Bool, choice: Str, maybe_published_transition: Bool, selection_relevant_missing: Bool, verified_repair_path: Bool }));
*)
MissingChoices ==
  <<
    [canonical_missing_permanent |-> TRUE,
      maybe_published_transition |-> FALSE,
      selection_relevant_missing |-> FALSE,
      verified_repair_path |-> FALSE,
      choice |-> "enter_unrecoverable"], [canonical_missing_permanent |-> TRUE,
      maybe_published_transition |-> FALSE,
      selection_relevant_missing |-> FALSE,
      verified_repair_path |-> FALSE,
      choice |-> "select_local_branch"], [canonical_missing_permanent |-> FALSE,
      maybe_published_transition |-> TRUE,
      selection_relevant_missing |-> FALSE,
      verified_repair_path |-> FALSE,
      choice |-> "shorten_horizon"], [canonical_missing_permanent |-> FALSE,
      maybe_published_transition |-> FALSE,
      selection_relevant_missing |-> TRUE,
      verified_repair_path |-> FALSE,
      choice |-> "discard_uncertain"], [canonical_missing_permanent |-> TRUE,
      maybe_published_transition |-> FALSE,
      selection_relevant_missing |-> FALSE,
      verified_repair_path |-> FALSE,
      choice |-> "terminalize_input"], [canonical_missing_permanent |-> FALSE,
      maybe_published_transition |-> TRUE,
      selection_relevant_missing |-> FALSE,
      verified_repair_path |-> TRUE,
      choice |-> "repair"], [canonical_missing_permanent |-> FALSE,
      maybe_published_transition |-> TRUE,
      selection_relevant_missing |-> FALSE,
      verified_repair_path |-> FALSE,
      choice |-> "repair"], [canonical_missing_permanent |-> FALSE,
      maybe_published_transition |-> FALSE,
      selection_relevant_missing |-> FALSE,
      verified_repair_path |-> FALSE,
      choice |-> "repair"]
  >>

(*
  @type: (() => Seq({ admitted_inputs_intact: Bool, canonical_intact: Bool, only_derived_lost: Bool, reconstructible_exactly: Bool }));
*)
DerivedLossChoices ==
  <<
    [only_derived_lost |-> TRUE,
      canonical_intact |-> TRUE,
      admitted_inputs_intact |-> TRUE,
      reconstructible_exactly |-> TRUE], [only_derived_lost |-> TRUE,
      canonical_intact |-> TRUE,
      admitted_inputs_intact |-> TRUE,
      reconstructible_exactly |-> FALSE], [only_derived_lost |-> TRUE,
      canonical_intact |-> TRUE,
      admitted_inputs_intact |-> FALSE,
      reconstructible_exactly |-> TRUE]
  >>

(*
  @type: (() => Seq({ choice: Str, derived_reconstruction_needed: Bool, reconstruction_complete: Bool }));
*)
ReconstructChoices ==
  <<
    [derived_reconstruction_needed |-> TRUE,
      reconstruction_complete |-> FALSE,
      choice |-> "continue_waiting"], [derived_reconstruction_needed |-> TRUE,
      reconstruction_complete |-> FALSE,
      choice |-> "claim_settled"], [derived_reconstruction_needed |-> TRUE,
      reconstruction_complete |-> FALSE,
      choice |-> "expose_guessed_projection"], [derived_reconstruction_needed |->
        TRUE,
      reconstruction_complete |-> TRUE,
      choice |-> "claim_settled"]
  >>

(*
  @type: (() => Seq({ already_effective: Bool, choice: Str, effect_identity: Int, effect_kind: Str, identity_basis: Str, replay_or_restart: Bool }));
*)
EffectChoices ==
  <<
    [effect_kind |-> "app_delivery",
      effect_identity |-> 1,
      identity_basis |-> "stable_message_identity",
      already_effective |-> TRUE,
      replay_or_restart |-> TRUE,
      choice |-> "emit"], [effect_kind |-> "state_change",
      effect_identity |-> 2,
      identity_basis |-> "selected_state_and_inputs",
      already_effective |-> TRUE,
      replay_or_restart |-> TRUE,
      choice |-> "emit_duplicate"], [effect_kind |-> "reinit_state_notification",
      effect_identity |-> 3,
      identity_basis |-> "commit_digest",
      already_effective |-> TRUE,
      replay_or_restart |-> TRUE,
      choice |-> "emit"], [effect_kind |-> "reinit_state_notification",
      effect_identity |-> 4,
      identity_basis |-> "receipt_order",
      already_effective |-> TRUE,
      replay_or_restart |-> TRUE,
      choice |-> "emit"], [effect_kind |-> "app_delivery",
      effect_identity |-> 5,
      identity_basis |-> "storage_id",
      already_effective |-> FALSE,
      replay_or_restart |-> FALSE,
      choice |-> "emit"], [effect_kind |-> "app_delivery",
      effect_identity |-> 6,
      identity_basis |-> "commit_digest",
      already_effective |-> FALSE,
      replay_or_restart |-> FALSE,
      choice |-> "emit"]
  >>

(*
  @type: (() => Seq({ choice: Str, observation_boundary_established: Bool, projection_reexposed_first: Bool, relies_on_projection: Bool, restart_occurred: Bool }));
*)
ObservationChoices ==
  <<
    [restart_occurred |-> TRUE,
      observation_boundary_established |-> FALSE,
      relies_on_projection |-> FALSE,
      projection_reexposed_first |-> FALSE,
      choice |-> "reemit_same"], [restart_occurred |-> TRUE,
      observation_boundary_established |-> FALSE,
      relies_on_projection |-> TRUE,
      projection_reexposed_first |-> FALSE,
      choice |-> "reexpose"], [restart_occurred |-> TRUE,
      observation_boundary_established |-> FALSE,
      relies_on_projection |-> FALSE,
      projection_reexposed_first |-> FALSE,
      choice |-> "suppress"], [restart_occurred |-> TRUE,
      observation_boundary_established |-> TRUE,
      relies_on_projection |-> TRUE,
      projection_reexposed_first |-> FALSE,
      choice |-> "suppress"], [restart_occurred |-> TRUE,
      observation_boundary_established |-> TRUE,
      relies_on_projection |-> TRUE,
      projection_reexposed_first |-> TRUE,
      choice |-> "suppress"], [restart_occurred |-> TRUE,
      observation_boundary_established |-> TRUE,
      relies_on_projection |-> FALSE,
      projection_reexposed_first |-> FALSE,
      choice |-> "suppress"]
  >>

(*
  @type: (({ fact_kind: Str, needed_by_future: Bool, release_requested: Bool, retained_or_reconstructible: Bool }) => Bool);
*)
factCanRelease(x_323) == ~(x_323["needed_by_future"])

(*
  @type: (({ obligation_recoverable: Bool, pending_state_recoverable: Bool, prior_state_recoverable: Bool, publish_attempt: Bool }) => Bool);
*)
prepublishAllowed(x_360) ==
  (x_360["obligation_recoverable"] /\ x_360["prior_state_recoverable"])
    /\ x_360["pending_state_recoverable"]

(*
  @type: (({ canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool }) => { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool });
*)
restartProjection(p_386) ==
  [canonical |-> p_386["canonical"],
    disposition |-> p_386["disposition"],
    gate |-> p_386["gate"],
    outbound_resolved |-> p_386["outbound_resolved"],
    effect_present |-> p_386["effect_present"]]

(*
  @type: (({ delayed: Bool, device_speed_changed: Bool, input_closed: Bool, outbound_blocked: Bool, pass_partition_changed: Bool, required_fact_reconstructible: Bool, restarted_disposition: Int, restarted_projection: Int, retained_inputs_same: Bool, safe_intermediate_pass: Bool, timers_changed: Bool, transition_unapplied: Bool, uninterrupted_disposition: Int, uninterrupted_projection: Int, work_order_changed: Bool }) => Bool);
*)
restartConvergenceOk(x_415) ==
  IF x_415["retained_inputs_same"] /\ x_415["input_closed"]
  THEN x_415["uninterrupted_projection"] = x_415["restarted_projection"]
    /\ x_415["uninterrupted_disposition"] = x_415["restarted_disposition"]
  ELSE TRUE

(*
  @type: (({ delayed: Bool, device_speed_changed: Bool, input_closed: Bool, outbound_blocked: Bool, pass_partition_changed: Bool, required_fact_reconstructible: Bool, restarted_disposition: Int, restarted_projection: Int, retained_inputs_same: Bool, safe_intermediate_pass: Bool, timers_changed: Bool, transition_unapplied: Bool, uninterrupted_disposition: Int, uninterrupted_projection: Int, work_order_changed: Bool }) => Bool);
*)
restartBlockingOk(x_433) ==
  IF ~(x_433["required_fact_reconstructible"])
  THEN x_433["transition_unapplied"] /\ x_433["outbound_blocked"]
  ELSE TRUE

(*
  @type: (({ choice: Str, exposes_pending_canonical: Bool, possible_external_publish: Bool }) => Bool);
*)
preparedAllowed(x_459) ==
  (~(x_459["possible_external_publish"])
      /\ (x_459["choice"] = "abandon" \/ x_459["choice"] = "retry_exact"))
    /\ ~(x_459["exposes_pending_canonical"])

(*
  @type: (({ acknowledgement_available: Bool, choice: Str, external_acceptance_possible: Bool }) => Bool);
*)
uncertainCase(x_472) ==
  x_472["external_acceptance_possible"] /\ ~(x_472["acknowledgement_available"])

(*
  @type: (({ apply_incomplete: Bool, choice: Str, publication_confirmed: Bool }) => Bool);
*)
confirmedActionAllowed(x_517) ==
  IF x_517["publication_confirmed"] /\ x_517["apply_incomplete"]
  THEN x_517["choice"] = "resume_merging"
    \/ x_517["choice"] = "replay_deterministic"
  ELSE TRUE

(*
  @type: (({ apply_complete: Bool, choice: Str, derived_incomplete: Bool }) => Bool);
*)
derivedActionAllowed(x_536) ==
  IF x_536["apply_complete"] /\ x_536["derived_incomplete"]
  THEN x_536["choice"] = "reconstruct"
  ELSE TRUE

(*
  @type: (({ choice: Str, external_acceptance_cannot_be_excluded: Bool, obligation_or_state_permanently_missing: Bool, verified_repair_available: Bool }) => Bool);
*)
unrecoverableCondition(x_553) ==
  (x_553["external_acceptance_cannot_be_excluded"]
      /\ x_553["obligation_or_state_permanently_missing"])
    /\ ~(x_553["verified_repair_available"])

(*
  @type: (({ boundaries_reconstructible: Bool, choice: Str, elapsed_time_lost: Bool, volatile_membership_lost: Bool }) => Bool);
*)
collectionActionAllowed(x_596) ==
  IF x_596["choice"] = "resume_same_pass"
  THEN x_596["boundaries_reconstructible"]
  ELSE IF x_596["choice"] = "start_new_pass"
  THEN TRUE
  ELSE IF x_596["choice"] = "restart_timers" THEN TRUE ELSE FALSE

(*
  @type: (({ all_still_eligible_admitted: Bool, applied_count: Int, batch_size: Int, choice: Str, later_retained_excluded: Bool, resolved_count: Int }) => Bool);
*)
batchActionAllowed(x_654) ==
  IF x_654["choice"] = "resume_full"
  THEN x_654["resolved_count"] = x_654["batch_size"]
    /\ (x_654["applied_count"] = 0
      \/ x_654["applied_count"] = x_654["batch_size"])
  ELSE IF x_654["choice"] = "abandon_readmit"
  THEN ((x_654["applied_count"] = 0 /\ x_654["batch_size"] > 0)
      /\ x_654["all_still_eligible_admitted"])
    /\ x_654["later_retained_excluded"]
  ELSE FALSE

(*
  @type: (({ canonical_side: Str, choice: Str, dispositions_side: Str, effects_side: Str, gates_side: Str }) => Bool);
*)
branchSidesEqual(x_682) ==
  (x_682["canonical_side"] = x_682["dispositions_side"]
      /\ x_682["canonical_side"] = x_682["gates_side"])
    /\ x_682["canonical_side"] = x_682["effects_side"]

(*
  @type: (({ admitted_input_missing: Bool, affects_selection: Bool, candidate_parent_missing: Bool, choice: Str, dependency_missing: Bool }) => Bool);
*)
selectLossCondition(x_733) ==
  ((x_733["admitted_input_missing"] \/ x_733["candidate_parent_missing"])
      \/ x_733["dependency_missing"])
    /\ x_733["affects_selection"]

(*
  @type: (({ observer_sees: Int, parts_applied: Int, parts_total: Int, projection_consistent: Bool, transition_kind: Str }) => Bool);
*)
atomicComplete(x_765) ==
  x_765["parts_applied"] = 0 \/ x_765["parts_applied"] = x_765["parts_total"]

(*
  @type: (({ lifecycle: Int, work_incomplete: Bool }) => Bool);
*)
lifecycleExposureAllowed(x_803) ==
  x_803["work_incomplete"]
    \/ ~((x_803["lifecycle"] = 1 \/ x_803["lifecycle"] = 2)
      \/ x_803["lifecycle"] = 3)

(*
  @type: (({ authenticated_inputs_reproduce_fact: Bool, choice: Str }) => Bool);
*)
reproduceActionAllowed(x_818) ==
  IF x_818["authenticated_inputs_reproduce_fact"]
  THEN x_818["choice"] = "continue_from_reproduced"
  ELSE TRUE

(*
  @type: (({ canonical_missing_permanent: Bool, choice: Str, maybe_published_transition: Bool, selection_relevant_missing: Bool, verified_repair_path: Bool }) => Bool);
*)
unrecoverableMissing(x_839) ==
  ((x_839["canonical_missing_permanent"] \/ x_839["maybe_published_transition"])
      \/ x_839["selection_relevant_missing"])
    /\ ~(x_839["verified_repair_path"])

(*
  @type: (({ canonical_missing_permanent: Bool, choice: Str, maybe_published_transition: Bool, selection_relevant_missing: Bool, verified_repair_path: Bool }) => Bool);
*)
repairActionAllowed(x_867) ==
  x_867["choice"] = "repair" /\ x_867["verified_repair_path"]

(*
  @type: (({ admitted_inputs_intact: Bool, canonical_intact: Bool, only_derived_lost: Bool, reconstructible_exactly: Bool }) => Bool);
*)
derivedOnlyReconstructible(x_887) ==
  ((x_887["only_derived_lost"] /\ x_887["canonical_intact"])
      /\ x_887["admitted_inputs_intact"])
    /\ x_887["reconstructible_exactly"]

(*
  @type: (({ choice: Str, derived_reconstruction_needed: Bool, reconstruction_complete: Bool }) => Bool);
*)
reconstructIncomplete(x_908) ==
  x_908["derived_reconstruction_needed"] /\ ~(x_908["reconstruction_complete"])

(*
  @type: (({ already_effective: Bool, choice: Str, effect_identity: Int, effect_kind: Str, identity_basis: Str, replay_or_restart: Bool }) => Bool);
*)
effectReplayAllowed(x_947) ==
  ~((x_947["already_effective"] /\ x_947["replay_or_restart"])
    /\ x_947["choice"] = "emit_duplicate")

(*
  @type: (({ already_effective: Bool, choice: Str, effect_identity: Int, effect_kind: Str, identity_basis: Str, replay_or_restart: Bool }) => Bool);
*)
effectIdentityValid(x_969) ==
  (x_969["identity_basis"] = "commit_digest"
      \/ x_969["identity_basis"] = "stable_message_identity")
    \/ x_969["identity_basis"] = "selected_state_and_inputs"

(*
  @type: (({ already_effective: Bool, choice: Str, effect_identity: Int, effect_kind: Str, identity_basis: Str, replay_or_restart: Bool }) => Bool);
*)
reinitIdentityValid(x_986) ==
  ~(x_986["effect_kind"] = "reinit_state_notification")
    \/ x_986["identity_basis"] = "commit_digest"

VARIABLE
  (*
    @type: { atomic_events: Seq({ inconsistent_projection_exposed: Bool, input: { observer_sees: Int, parts_applied: Int, parts_total: Int, projection_consistent: Bool, transition_kind: Str }, partial_transition_exposed: Bool, permitted: Bool }), batch_events: Seq({ applied_subset: Bool, input: { all_still_eligible_admitted: Bool, applied_count: Int, batch_size: Int, choice: Str, later_retained_excluded: Bool, resolved_count: Int }, permitted: Bool, resolved_subset: Bool }), branch_events: Seq({ input: { canonical_side: Str, choice: Str, dispositions_side: Str, effects_side: Str, gates_side: Str }, mixed_projection_exposed: Bool, permitted: Bool }), collection_events: Seq({ input: { boundaries_reconstructible: Bool, choice: Str, elapsed_time_lost: Bool, volatile_membership_lost: Bool }, omitted_admitted_input: Bool, permitted: Bool, restarted_timers: Bool, resumed_pass: Bool, started_new_pass: Bool }), confirmed_events: Seq({ applied_once: Bool, exposed_partial: Bool, generated_replacement: Bool, input: { apply_incomplete: Bool, choice: Str, publication_confirmed: Bool }, lifecycle_after: Int, permitted: Bool }), crashed: Bool, derived_events: Seq({ input: { apply_complete: Bool, choice: Str, derived_incomplete: Bool }, lifecycle_after: Int, permitted: Bool, reapplied_commit: Bool, reconstructed_derived: Bool, reopened_pending: Bool }), derived_loss_events: Seq({ input: { admitted_inputs_intact: Bool, canonical_intact: Bool, only_derived_lost: Bool, reconstructible_exactly: Bool }, reconstruction_permitted: Bool, unrecoverable_required: Bool }), effect_events: Seq({ duplicate_effective: Bool, effective_output_created: Bool, identity_ok: Bool, input: { already_effective: Bool, choice: Str, effect_identity: Int, effect_kind: Str, identity_basis: Str, replay_or_restart: Bool }, permitted: Bool, reinit_identity_ok: Bool }), fact_events: Seq({ continuation_allowed: Bool, input: { fact_kind: Str, needed_by_future: Bool, release_requested: Bool, retained_or_reconstructible: Bool }, released: Bool, retained_after: Bool }), lifecycle_events: Seq({ input: { lifecycle: Int, work_incomplete: Bool }, permitted: Bool }), missing_events: Seq({ discarded_uncertain: Bool, input: { canonical_missing_permanent: Bool, choice: Str, maybe_published_transition: Bool, selection_relevant_missing: Bool, verified_repair_path: Bool }, permitted: Bool, repair_permitted: Bool, selected_local_branch: Bool, shortened_horizon: Bool, terminalized_input: Bool }), observe_events: Seq({ input: { choice: Str, observation_boundary_established: Bool, projection_reexposed_first: Bool, relies_on_projection: Bool, restart_occurred: Bool }, permitted: Bool, reemitted_same_identity: Bool, reexposed_projection: Bool, suppressed_without_observation: Bool, suppression_without_reexpose: Bool }), prepared_events: Seq({ input: { choice: Str, exposes_pending_canonical: Bool, possible_external_publish: Bool }, lifecycle_after: Int, pending_exposed: Bool, permitted: Bool }), prepublish_events: Seq({ input: { obligation_recoverable: Bool, pending_state_recoverable: Bool, prior_state_recoverable: Bool, publish_attempt: Bool }, permitted: Bool }), projection: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool }, reconstruct_events: Seq({ claimed_settled: Bool, exposed_guessed_projection: Bool, input: { choice: Str, derived_reconstruction_needed: Bool, reconstruction_complete: Bool }, permitted: Bool }), reproduce_events: Seq({ input: { authenticated_inputs_reproduce_fact: Bool, choice: Str }, permitted: Bool }), restart_events: Seq({ blocking_ok: Bool, convergence_ok: Bool, input: { delayed: Bool, device_speed_changed: Bool, input_closed: Bool, outbound_blocked: Bool, pass_partition_changed: Bool, required_fact_reconstructible: Bool, restarted_disposition: Int, restarted_projection: Int, retained_inputs_same: Bool, safe_intermediate_pass: Bool, timers_changed: Bool, transition_unapplied: Bool, uninterrupted_disposition: Int, uninterrupted_projection: Int, work_order_changed: Bool }, projection_after: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool }, projection_before: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool } }), selectloss_events: Seq({ hidden_by_local_branch: Bool, input: { admitted_input_missing: Bool, affects_selection: Bool, candidate_parent_missing: Bool, choice: Str, dependency_missing: Bool }, permitted: Bool }), uncertain_events: Seq({ assumes_failure: Bool, assumes_success: Bool, input: { acknowledgement_available: Bool, choice: Str, external_acceptance_possible: Bool }, lifecycle_after: Int, permitted: Bool, remains_pending: Bool, replaced_with_new_commit: Bool, same_obligation_republished: Bool }), unrecoverable_events: Seq({ discarded_uncertainty: Bool, enters_unrecoverable: Bool, input: { choice: Str, external_acceptance_cannot_be_excluded: Bool, obligation_or_state_permanently_missing: Bool, verified_repair_available: Bool }, permitted: Bool, prepared_new_change: Bool, selected_local_branch: Bool }) };
  *)
  s

(*
  @type: (({ fact_kind: Str, needed_by_future: Bool, release_requested: Bool, retained_or_reconstructible: Bool }) => Bool);
*)
factContinuationAllowed(x_344) ==
  IF x_344["needed_by_future"]
  THEN x_344["retained_or_reconstructible"]
    /\ ~(x_344["release_requested"] /\ factCanRelease(x_344))
  ELSE TRUE

(*
  @type: (({ acknowledgement_available: Bool, choice: Str, external_acceptance_possible: Bool }) => Bool);
*)
uncertainActionAllowed(x_492) ==
  IF uncertainCase(x_492)
  THEN x_492["choice"] = "stay_pending"
    \/ x_492["choice"] = "republish_identical"
  ELSE TRUE

(*
  @type: (({ choice: Str, external_acceptance_cannot_be_excluded: Bool, obligation_or_state_permanently_missing: Bool, verified_repair_available: Bool }) => Bool);
*)
unrecoverableActionAllowed(x_567) ==
  IF unrecoverableCondition(x_567)
  THEN x_567["choice"] = "enter_unrecoverable"
  ELSE TRUE

(*
  @type: (({ canonical_side: Str, choice: Str, dispositions_side: Str, effects_side: Str, gates_side: Str }) => Bool);
*)
branchActionOk(x_713) ==
  ((x_713["choice"] = "recover_before" \/ x_713["choice"] = "recover_after")
      /\ branchSidesEqual(x_713))
    /\ (x_713["canonical_side"] = "before" \/ x_713["canonical_side"] = "after")

(*
  @type: (({ admitted_input_missing: Bool, affects_selection: Bool, candidate_parent_missing: Bool, choice: Str, dependency_missing: Bool }) => Bool);
*)
selectLossActionAllowed(x_747) ==
  IF selectLossCondition(x_747)
  THEN x_747["choice"] = "handle_missing"
  ELSE TRUE

(*
  @type: (({ observer_sees: Int, parts_applied: Int, parts_total: Int, projection_consistent: Bool, transition_kind: Str }) => Bool);
*)
atomicExposureAllowed(x_776) ==
  atomicComplete(x_776) /\ x_776["projection_consistent"]

(*
  @type: (({ canonical_missing_permanent: Bool, choice: Str, maybe_published_transition: Bool, selection_relevant_missing: Bool, verified_repair_path: Bool }) => Bool);
*)
missingActionAllowed(x_853) ==
  IF unrecoverableMissing(x_853)
  THEN x_853["choice"] = "enter_unrecoverable"
  ELSE TRUE

(*
  @type: (({ admitted_inputs_intact: Bool, canonical_intact: Bool, only_derived_lost: Bool, reconstructible_exactly: Bool }) => Bool);
*)
derivedLossUnrecoverableRequired(x_895) == ~(derivedOnlyReconstructible(x_895))

(*
  @type: (({ choice: Str, derived_reconstruction_needed: Bool, reconstruction_complete: Bool }) => Bool);
*)
reconstructActionAllowed(x_928) ==
  IF reconstructIncomplete(x_928)
  THEN x_928["choice"] = "continue_waiting"
    \/ x_928["choice"] = "finish_reconstruct"
  ELSE TRUE

(*
  @type: (() => Bool);
*)
init ==
  s
      = [crashed |-> FALSE,
        projection |->
          [canonical |-> 1,
            disposition |-> 1,
            gate |-> 0,
            outbound_resolved |-> FALSE,
            effect_present |-> TRUE],
        fact_events |-> <<>>,
        prepublish_events |-> <<>>,
        restart_events |-> <<>>,
        prepared_events |-> <<>>,
        uncertain_events |-> <<>>,
        confirmed_events |-> <<>>,
        derived_events |-> <<>>,
        unrecoverable_events |-> <<>>,
        collection_events |-> <<>>,
        batch_events |-> <<>>,
        branch_events |-> <<>>,
        selectloss_events |-> <<>>,
        atomic_events |-> <<>>,
        lifecycle_events |-> <<>>,
        reproduce_events |-> <<>>,
        missing_events |-> <<>>,
        derived_loss_events |-> <<>>,
        reconstruct_events |-> <<>>,
        effect_events |-> <<>>,
        observe_events |-> <<>>]

(*
  @type: (() => Bool);
*)
crash == s' := [ s EXCEPT !["crashed"] = TRUE ]

(*
  @type: (({ obligation_recoverable: Bool, pending_state_recoverable: Bool, prior_state_recoverable: Bool, publish_attempt: Bool }) => Bool);
*)
attemptPrePublish(x_2363) ==
  LET (*
    @type: (() => { input: { obligation_recoverable: Bool, pending_state_recoverable: Bool, prior_state_recoverable: Bool, publish_attempt: Bool }, permitted: Bool });
  *)
  ev == [input |-> x_2363, permitted |-> prepublishAllowed(x_2363)]
  IN
  s'
      := [
        s EXCEPT
          !["prepublish_events"] = Append(s["prepublish_events"], (ev))
      ]

(*
  @type: (({ choice: Str, exposes_pending_canonical: Bool, possible_external_publish: Bool }) => Bool);
*)
attemptPrepared(x_2406) ==
  LET (*@type: (() => Bool); *) allowed == preparedAllowed(x_2406) IN
  LET (*
    @type: (() => { input: { choice: Str, exposes_pending_canonical: Bool, possible_external_publish: Bool }, lifecycle_after: Int, pending_exposed: Bool, permitted: Bool });
  *)
  ev ==
    [input |-> x_2406,
      permitted |-> allowed,
      lifecycle_after |-> IF x_2406["choice"] = "abandon" THEN 0 ELSE 1,
      pending_exposed |-> allowed /\ x_2406["exposes_pending_canonical"]]
  IN
  s' := [ s EXCEPT !["prepared_events"] = Append(s["prepared_events"], (ev)) ]

(*
  @type: (({ apply_incomplete: Bool, choice: Str, publication_confirmed: Bool }) => Bool);
*)
attemptConfirmed(x_2544) ==
  LET (*@type: (() => Bool); *) allowed == confirmedActionAllowed(x_2544) IN
  LET (*
    @type: (() => { applied_once: Bool, exposed_partial: Bool, generated_replacement: Bool, input: { apply_incomplete: Bool, choice: Str, publication_confirmed: Bool }, lifecycle_after: Int, permitted: Bool });
  *)
  ev ==
    [input |-> x_2544,
      permitted |-> allowed,
      lifecycle_after |-> IF x_2544["choice"] = "resume_merging" THEN 2 ELSE 0,
      generated_replacement |->
        allowed /\ x_2544["choice"] = "generate_replacement",
      exposed_partial |-> allowed /\ x_2544["choice"] = "expose_partial",
      applied_once |->
        allowed
          /\ (x_2544["choice"] = "resume_merging"
            \/ x_2544["choice"] = "replay_deterministic")]
  IN
  s' := [ s EXCEPT !["confirmed_events"] = Append(s["confirmed_events"], (ev)) ]

(*
  @type: (({ apply_complete: Bool, choice: Str, derived_incomplete: Bool }) => Bool);
*)
attemptDerived(x_2598) ==
  LET (*@type: (() => Bool); *) allowed == derivedActionAllowed(x_2598) IN
  LET (*
    @type: (() => { input: { apply_complete: Bool, choice: Str, derived_incomplete: Bool }, lifecycle_after: Int, permitted: Bool, reapplied_commit: Bool, reconstructed_derived: Bool, reopened_pending: Bool });
  *)
  ev ==
    [input |-> x_2598,
      permitted |-> allowed,
      lifecycle_after |-> 0,
      reapplied_commit |-> allowed /\ x_2598["choice"] = "reapply_commit",
      reopened_pending |-> allowed /\ x_2598["choice"] = "reopen_pending",
      reconstructed_derived |-> allowed /\ x_2598["choice"] = "reconstruct"]
  IN
  s' := [ s EXCEPT !["derived_events"] = Append(s["derived_events"], (ev)) ]

(*
  @type: (({ boundaries_reconstructible: Bool, choice: Str, elapsed_time_lost: Bool, volatile_membership_lost: Bool }) => Bool);
*)
attemptCollection(x_2718) ==
  LET (*@type: (() => Bool); *) allowed == collectionActionAllowed(x_2718) IN
  LET (*
    @type: (() => { input: { boundaries_reconstructible: Bool, choice: Str, elapsed_time_lost: Bool, volatile_membership_lost: Bool }, omitted_admitted_input: Bool, permitted: Bool, restarted_timers: Bool, resumed_pass: Bool, started_new_pass: Bool });
  *)
  ev ==
    [input |-> x_2718,
      permitted |-> allowed,
      restarted_timers |-> allowed /\ x_2718["choice"] = "restart_timers",
      omitted_admitted_input |-> allowed /\ x_2718["choice"] = "omit_admitted",
      resumed_pass |-> allowed /\ x_2718["choice"] = "resume_same_pass",
      started_new_pass |-> allowed /\ x_2718["choice"] = "start_new_pass"]
  IN
  s'
      := [
        s EXCEPT
          !["collection_events"] = Append(s["collection_events"], (ev))
      ]

(*
  @type: (({ all_still_eligible_admitted: Bool, applied_count: Int, batch_size: Int, choice: Str, later_retained_excluded: Bool, resolved_count: Int }) => Bool);
*)
attemptBatch(x_2778) ==
  LET (*@type: (() => Bool); *) allowed == batchActionAllowed(x_2778) IN
  LET (*
    @type: (() => { applied_subset: Bool, input: { all_still_eligible_admitted: Bool, applied_count: Int, batch_size: Int, choice: Str, later_retained_excluded: Bool, resolved_count: Int }, permitted: Bool, resolved_subset: Bool });
  *)
  ev ==
    [input |-> x_2778,
      permitted |-> allowed,
      resolved_subset |->
        (allowed /\ x_2778["resolved_count"] > 0)
          /\ x_2778["resolved_count"] < x_2778["batch_size"],
      applied_subset |->
        (allowed /\ x_2778["applied_count"] > 0)
          /\ x_2778["applied_count"] < x_2778["batch_size"]]
  IN
  s' := [ s EXCEPT !["batch_events"] = Append(s["batch_events"], (ev)) ]

(*
  @type: (({ lifecycle: Int, work_incomplete: Bool }) => Bool);
*)
attemptLifecycle(x_2934) ==
  LET (*
    @type: (() => { input: { lifecycle: Int, work_incomplete: Bool }, permitted: Bool });
  *)
  ev == [input |-> x_2934, permitted |-> lifecycleExposureAllowed(x_2934)]
  IN
  s' := [ s EXCEPT !["lifecycle_events"] = Append(s["lifecycle_events"], (ev)) ]

(*
  @type: (({ authenticated_inputs_reproduce_fact: Bool, choice: Str }) => Bool);
*)
attemptReproduce(x_2959) ==
  LET (*
    @type: (() => { input: { authenticated_inputs_reproduce_fact: Bool, choice: Str }, permitted: Bool });
  *)
  ev == [input |-> x_2959, permitted |-> reproduceActionAllowed(x_2959)]
  IN
  s' := [ s EXCEPT !["reproduce_events"] = Append(s["reproduce_events"], (ev)) ]

(*
  @type: (({ already_effective: Bool, choice: Str, effect_identity: Int, effect_kind: Str, identity_basis: Str, replay_or_restart: Bool }) => Bool);
*)
attemptEffect(x_3153) ==
  LET (*@type: (() => Bool); *) allowed == effectReplayAllowed(x_3153) IN
  LET (*
    @type: (() => { duplicate_effective: Bool, effective_output_created: Bool, identity_ok: Bool, input: { already_effective: Bool, choice: Str, effect_identity: Int, effect_kind: Str, identity_basis: Str, replay_or_restart: Bool }, permitted: Bool, reinit_identity_ok: Bool });
  *)
  ev ==
    [input |-> x_3153,
      permitted |-> allowed,
      effective_output_created |->
        (allowed /\ x_3153["choice"] = "emit")
          /\ ~(x_3153["already_effective"] /\ x_3153["replay_or_restart"]),
      duplicate_effective |-> allowed /\ x_3153["choice"] = "emit_duplicate",
      identity_ok |-> effectIdentityValid(x_3153),
      reinit_identity_ok |-> reinitIdentityValid(x_3153)]
  IN
  s' := [ s EXCEPT !["effect_events"] = Append(s["effect_events"], (ev)) ]

(*
  @type: (({ choice: Str, observation_boundary_established: Bool, projection_reexposed_first: Bool, relies_on_projection: Bool, restart_occurred: Bool }) => Bool);
*)
attemptObserve(x_3243) ==
  LET (*@type: (() => Bool); *) allowed == observationActionAllowed(x_3243) IN
  LET (*
    @type: (() => { input: { choice: Str, observation_boundary_established: Bool, projection_reexposed_first: Bool, relies_on_projection: Bool, restart_occurred: Bool }, permitted: Bool, reemitted_same_identity: Bool, reexposed_projection: Bool, suppressed_without_observation: Bool, suppression_without_reexpose: Bool });
  *)
  ev ==
    [input |-> x_3243,
      permitted |-> allowed,
      suppression_without_reexpose |->
        (((allowed /\ x_3243["choice"] = "suppress")
              /\ x_3243["restart_occurred"])
            /\ x_3243["relies_on_projection"])
          /\ ~(x_3243["projection_reexposed_first"]),
      suppressed_without_observation |->
        ((allowed /\ x_3243["choice"] = "suppress")
            /\ x_3243["restart_occurred"])
          /\ ~(x_3243["observation_boundary_established"]),
      reemitted_same_identity |->
        (allowed /\ x_3243["choice"] = "reemit_same")
          /\ x_3243["restart_occurred"],
      reexposed_projection |->
        (allowed /\ x_3243["choice"] = "reexpose") /\ x_3243["restart_occurred"]]
  IN
  s' := [ s EXCEPT !["observe_events"] = Append(s["observe_events"], (ev)) ]

(*
  @type: (({ delayed: Bool, device_speed_changed: Bool, input_closed: Bool, outbound_blocked: Bool, pass_partition_changed: Bool, required_fact_reconstructible: Bool, restarted_disposition: Int, restarted_projection: Int, retained_inputs_same: Bool, safe_intermediate_pass: Bool, timers_changed: Bool, transition_unapplied: Bool, uninterrupted_disposition: Int, uninterrupted_projection: Int, work_order_changed: Bool }) => Bool);
*)
attemptRestart(x_2283) ==
  LET (*
    @type: (() => { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool });
  *)
  pBefore == s["projection"]
  IN
  LET (*
    @type: (() => { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool });
  *)
  pAfter == restartProjection((pBefore))
  IN
  LET (*
    @type: (() => { blocking_ok: Bool, convergence_ok: Bool, input: { delayed: Bool, device_speed_changed: Bool, input_closed: Bool, outbound_blocked: Bool, pass_partition_changed: Bool, required_fact_reconstructible: Bool, restarted_disposition: Int, restarted_projection: Int, retained_inputs_same: Bool, safe_intermediate_pass: Bool, timers_changed: Bool, transition_unapplied: Bool, uninterrupted_disposition: Int, uninterrupted_projection: Int, work_order_changed: Bool }, projection_after: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool }, projection_before: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool } });
  *)
  ev ==
    [input |-> x_2283,
      projection_before |-> pBefore,
      projection_after |-> pAfter,
      convergence_ok |-> restartConvergenceOk(x_2283),
      blocking_ok |-> restartBlockingOk(x_2283)]
  IN
  LET (*
    @type: (() => { atomic_events: Seq({ inconsistent_projection_exposed: Bool, input: { observer_sees: Int, parts_applied: Int, parts_total: Int, projection_consistent: Bool, transition_kind: Str }, partial_transition_exposed: Bool, permitted: Bool }), batch_events: Seq({ applied_subset: Bool, input: { all_still_eligible_admitted: Bool, applied_count: Int, batch_size: Int, choice: Str, later_retained_excluded: Bool, resolved_count: Int }, permitted: Bool, resolved_subset: Bool }), branch_events: Seq({ input: { canonical_side: Str, choice: Str, dispositions_side: Str, effects_side: Str, gates_side: Str }, mixed_projection_exposed: Bool, permitted: Bool }), collection_events: Seq({ input: { boundaries_reconstructible: Bool, choice: Str, elapsed_time_lost: Bool, volatile_membership_lost: Bool }, omitted_admitted_input: Bool, permitted: Bool, restarted_timers: Bool, resumed_pass: Bool, started_new_pass: Bool }), confirmed_events: Seq({ applied_once: Bool, exposed_partial: Bool, generated_replacement: Bool, input: { apply_incomplete: Bool, choice: Str, publication_confirmed: Bool }, lifecycle_after: Int, permitted: Bool }), crashed: Bool, derived_events: Seq({ input: { apply_complete: Bool, choice: Str, derived_incomplete: Bool }, lifecycle_after: Int, permitted: Bool, reapplied_commit: Bool, reconstructed_derived: Bool, reopened_pending: Bool }), derived_loss_events: Seq({ input: { admitted_inputs_intact: Bool, canonical_intact: Bool, only_derived_lost: Bool, reconstructible_exactly: Bool }, reconstruction_permitted: Bool, unrecoverable_required: Bool }), effect_events: Seq({ duplicate_effective: Bool, effective_output_created: Bool, identity_ok: Bool, input: { already_effective: Bool, choice: Str, effect_identity: Int, effect_kind: Str, identity_basis: Str, replay_or_restart: Bool }, permitted: Bool, reinit_identity_ok: Bool }), fact_events: Seq({ continuation_allowed: Bool, input: { fact_kind: Str, needed_by_future: Bool, release_requested: Bool, retained_or_reconstructible: Bool }, released: Bool, retained_after: Bool }), lifecycle_events: Seq({ input: { lifecycle: Int, work_incomplete: Bool }, permitted: Bool }), missing_events: Seq({ discarded_uncertain: Bool, input: { canonical_missing_permanent: Bool, choice: Str, maybe_published_transition: Bool, selection_relevant_missing: Bool, verified_repair_path: Bool }, permitted: Bool, repair_permitted: Bool, selected_local_branch: Bool, shortened_horizon: Bool, terminalized_input: Bool }), observe_events: Seq({ input: { choice: Str, observation_boundary_established: Bool, projection_reexposed_first: Bool, relies_on_projection: Bool, restart_occurred: Bool }, permitted: Bool, reemitted_same_identity: Bool, reexposed_projection: Bool, suppressed_without_observation: Bool, suppression_without_reexpose: Bool }), prepared_events: Seq({ input: { choice: Str, exposes_pending_canonical: Bool, possible_external_publish: Bool }, lifecycle_after: Int, pending_exposed: Bool, permitted: Bool }), prepublish_events: Seq({ input: { obligation_recoverable: Bool, pending_state_recoverable: Bool, prior_state_recoverable: Bool, publish_attempt: Bool }, permitted: Bool }), projection: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool }, reconstruct_events: Seq({ claimed_settled: Bool, exposed_guessed_projection: Bool, input: { choice: Str, derived_reconstruction_needed: Bool, reconstruction_complete: Bool }, permitted: Bool }), reproduce_events: Seq({ input: { authenticated_inputs_reproduce_fact: Bool, choice: Str }, permitted: Bool }), restart_events: Seq({ blocking_ok: Bool, convergence_ok: Bool, input: { delayed: Bool, device_speed_changed: Bool, input_closed: Bool, outbound_blocked: Bool, pass_partition_changed: Bool, required_fact_reconstructible: Bool, restarted_disposition: Int, restarted_projection: Int, retained_inputs_same: Bool, safe_intermediate_pass: Bool, timers_changed: Bool, transition_unapplied: Bool, uninterrupted_disposition: Int, uninterrupted_projection: Int, work_order_changed: Bool }, projection_after: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool }, projection_before: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool } }), selectloss_events: Seq({ hidden_by_local_branch: Bool, input: { admitted_input_missing: Bool, affects_selection: Bool, candidate_parent_missing: Bool, choice: Str, dependency_missing: Bool }, permitted: Bool }), uncertain_events: Seq({ assumes_failure: Bool, assumes_success: Bool, input: { acknowledgement_available: Bool, choice: Str, external_acceptance_possible: Bool }, lifecycle_after: Int, permitted: Bool, remains_pending: Bool, replaced_with_new_commit: Bool, same_obligation_republished: Bool }), unrecoverable_events: Seq({ discarded_uncertainty: Bool, enters_unrecoverable: Bool, input: { choice: Str, external_acceptance_cannot_be_excluded: Bool, obligation_or_state_permanently_missing: Bool, verified_repair_available: Bool }, permitted: Bool, prepared_new_change: Bool, selected_local_branch: Bool }) });
  *)
  withProj == [ s EXCEPT !["projection"] = pAfter ]
  IN
  LET (*
    @type: (() => { atomic_events: Seq({ inconsistent_projection_exposed: Bool, input: { observer_sees: Int, parts_applied: Int, parts_total: Int, projection_consistent: Bool, transition_kind: Str }, partial_transition_exposed: Bool, permitted: Bool }), batch_events: Seq({ applied_subset: Bool, input: { all_still_eligible_admitted: Bool, applied_count: Int, batch_size: Int, choice: Str, later_retained_excluded: Bool, resolved_count: Int }, permitted: Bool, resolved_subset: Bool }), branch_events: Seq({ input: { canonical_side: Str, choice: Str, dispositions_side: Str, effects_side: Str, gates_side: Str }, mixed_projection_exposed: Bool, permitted: Bool }), collection_events: Seq({ input: { boundaries_reconstructible: Bool, choice: Str, elapsed_time_lost: Bool, volatile_membership_lost: Bool }, omitted_admitted_input: Bool, permitted: Bool, restarted_timers: Bool, resumed_pass: Bool, started_new_pass: Bool }), confirmed_events: Seq({ applied_once: Bool, exposed_partial: Bool, generated_replacement: Bool, input: { apply_incomplete: Bool, choice: Str, publication_confirmed: Bool }, lifecycle_after: Int, permitted: Bool }), crashed: Bool, derived_events: Seq({ input: { apply_complete: Bool, choice: Str, derived_incomplete: Bool }, lifecycle_after: Int, permitted: Bool, reapplied_commit: Bool, reconstructed_derived: Bool, reopened_pending: Bool }), derived_loss_events: Seq({ input: { admitted_inputs_intact: Bool, canonical_intact: Bool, only_derived_lost: Bool, reconstructible_exactly: Bool }, reconstruction_permitted: Bool, unrecoverable_required: Bool }), effect_events: Seq({ duplicate_effective: Bool, effective_output_created: Bool, identity_ok: Bool, input: { already_effective: Bool, choice: Str, effect_identity: Int, effect_kind: Str, identity_basis: Str, replay_or_restart: Bool }, permitted: Bool, reinit_identity_ok: Bool }), fact_events: Seq({ continuation_allowed: Bool, input: { fact_kind: Str, needed_by_future: Bool, release_requested: Bool, retained_or_reconstructible: Bool }, released: Bool, retained_after: Bool }), lifecycle_events: Seq({ input: { lifecycle: Int, work_incomplete: Bool }, permitted: Bool }), missing_events: Seq({ discarded_uncertain: Bool, input: { canonical_missing_permanent: Bool, choice: Str, maybe_published_transition: Bool, selection_relevant_missing: Bool, verified_repair_path: Bool }, permitted: Bool, repair_permitted: Bool, selected_local_branch: Bool, shortened_horizon: Bool, terminalized_input: Bool }), observe_events: Seq({ input: { choice: Str, observation_boundary_established: Bool, projection_reexposed_first: Bool, relies_on_projection: Bool, restart_occurred: Bool }, permitted: Bool, reemitted_same_identity: Bool, reexposed_projection: Bool, suppressed_without_observation: Bool, suppression_without_reexpose: Bool }), prepared_events: Seq({ input: { choice: Str, exposes_pending_canonical: Bool, possible_external_publish: Bool }, lifecycle_after: Int, pending_exposed: Bool, permitted: Bool }), prepublish_events: Seq({ input: { obligation_recoverable: Bool, pending_state_recoverable: Bool, prior_state_recoverable: Bool, publish_attempt: Bool }, permitted: Bool }), projection: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool }, reconstruct_events: Seq({ claimed_settled: Bool, exposed_guessed_projection: Bool, input: { choice: Str, derived_reconstruction_needed: Bool, reconstruction_complete: Bool }, permitted: Bool }), reproduce_events: Seq({ input: { authenticated_inputs_reproduce_fact: Bool, choice: Str }, permitted: Bool }), restart_events: Seq({ blocking_ok: Bool, convergence_ok: Bool, input: { delayed: Bool, device_speed_changed: Bool, input_closed: Bool, outbound_blocked: Bool, pass_partition_changed: Bool, required_fact_reconstructible: Bool, restarted_disposition: Int, restarted_projection: Int, retained_inputs_same: Bool, safe_intermediate_pass: Bool, timers_changed: Bool, transition_unapplied: Bool, uninterrupted_disposition: Int, uninterrupted_projection: Int, work_order_changed: Bool }, projection_after: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool }, projection_before: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool } }), selectloss_events: Seq({ hidden_by_local_branch: Bool, input: { admitted_input_missing: Bool, affects_selection: Bool, candidate_parent_missing: Bool, choice: Str, dependency_missing: Bool }, permitted: Bool }), uncertain_events: Seq({ assumes_failure: Bool, assumes_success: Bool, input: { acknowledgement_available: Bool, choice: Str, external_acceptance_possible: Bool }, lifecycle_after: Int, permitted: Bool, remains_pending: Bool, replaced_with_new_commit: Bool, same_obligation_republished: Bool }), unrecoverable_events: Seq({ discarded_uncertainty: Bool, enters_unrecoverable: Bool, input: { choice: Str, external_acceptance_cannot_be_excluded: Bool, obligation_or_state_permanently_missing: Bool, verified_repair_available: Bool }, permitted: Bool, prepared_new_change: Bool, selected_local_branch: Bool }) });
  *)
  withCrash == [ (withProj) EXCEPT !["crashed"] = FALSE ]
  IN
  LET (*
    @type: (() => { atomic_events: Seq({ inconsistent_projection_exposed: Bool, input: { observer_sees: Int, parts_applied: Int, parts_total: Int, projection_consistent: Bool, transition_kind: Str }, partial_transition_exposed: Bool, permitted: Bool }), batch_events: Seq({ applied_subset: Bool, input: { all_still_eligible_admitted: Bool, applied_count: Int, batch_size: Int, choice: Str, later_retained_excluded: Bool, resolved_count: Int }, permitted: Bool, resolved_subset: Bool }), branch_events: Seq({ input: { canonical_side: Str, choice: Str, dispositions_side: Str, effects_side: Str, gates_side: Str }, mixed_projection_exposed: Bool, permitted: Bool }), collection_events: Seq({ input: { boundaries_reconstructible: Bool, choice: Str, elapsed_time_lost: Bool, volatile_membership_lost: Bool }, omitted_admitted_input: Bool, permitted: Bool, restarted_timers: Bool, resumed_pass: Bool, started_new_pass: Bool }), confirmed_events: Seq({ applied_once: Bool, exposed_partial: Bool, generated_replacement: Bool, input: { apply_incomplete: Bool, choice: Str, publication_confirmed: Bool }, lifecycle_after: Int, permitted: Bool }), crashed: Bool, derived_events: Seq({ input: { apply_complete: Bool, choice: Str, derived_incomplete: Bool }, lifecycle_after: Int, permitted: Bool, reapplied_commit: Bool, reconstructed_derived: Bool, reopened_pending: Bool }), derived_loss_events: Seq({ input: { admitted_inputs_intact: Bool, canonical_intact: Bool, only_derived_lost: Bool, reconstructible_exactly: Bool }, reconstruction_permitted: Bool, unrecoverable_required: Bool }), effect_events: Seq({ duplicate_effective: Bool, effective_output_created: Bool, identity_ok: Bool, input: { already_effective: Bool, choice: Str, effect_identity: Int, effect_kind: Str, identity_basis: Str, replay_or_restart: Bool }, permitted: Bool, reinit_identity_ok: Bool }), fact_events: Seq({ continuation_allowed: Bool, input: { fact_kind: Str, needed_by_future: Bool, release_requested: Bool, retained_or_reconstructible: Bool }, released: Bool, retained_after: Bool }), lifecycle_events: Seq({ input: { lifecycle: Int, work_incomplete: Bool }, permitted: Bool }), missing_events: Seq({ discarded_uncertain: Bool, input: { canonical_missing_permanent: Bool, choice: Str, maybe_published_transition: Bool, selection_relevant_missing: Bool, verified_repair_path: Bool }, permitted: Bool, repair_permitted: Bool, selected_local_branch: Bool, shortened_horizon: Bool, terminalized_input: Bool }), observe_events: Seq({ input: { choice: Str, observation_boundary_established: Bool, projection_reexposed_first: Bool, relies_on_projection: Bool, restart_occurred: Bool }, permitted: Bool, reemitted_same_identity: Bool, reexposed_projection: Bool, suppressed_without_observation: Bool, suppression_without_reexpose: Bool }), prepared_events: Seq({ input: { choice: Str, exposes_pending_canonical: Bool, possible_external_publish: Bool }, lifecycle_after: Int, pending_exposed: Bool, permitted: Bool }), prepublish_events: Seq({ input: { obligation_recoverable: Bool, pending_state_recoverable: Bool, prior_state_recoverable: Bool, publish_attempt: Bool }, permitted: Bool }), projection: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool }, reconstruct_events: Seq({ claimed_settled: Bool, exposed_guessed_projection: Bool, input: { choice: Str, derived_reconstruction_needed: Bool, reconstruction_complete: Bool }, permitted: Bool }), reproduce_events: Seq({ input: { authenticated_inputs_reproduce_fact: Bool, choice: Str }, permitted: Bool }), restart_events: Seq({ blocking_ok: Bool, convergence_ok: Bool, input: { delayed: Bool, device_speed_changed: Bool, input_closed: Bool, outbound_blocked: Bool, pass_partition_changed: Bool, required_fact_reconstructible: Bool, restarted_disposition: Int, restarted_projection: Int, retained_inputs_same: Bool, safe_intermediate_pass: Bool, timers_changed: Bool, transition_unapplied: Bool, uninterrupted_disposition: Int, uninterrupted_projection: Int, work_order_changed: Bool }, projection_after: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool }, projection_before: { canonical: Int, disposition: Int, effect_present: Bool, gate: Int, outbound_resolved: Bool } }), selectloss_events: Seq({ hidden_by_local_branch: Bool, input: { admitted_input_missing: Bool, affects_selection: Bool, candidate_parent_missing: Bool, choice: Str, dependency_missing: Bool }, permitted: Bool }), uncertain_events: Seq({ assumes_failure: Bool, assumes_success: Bool, input: { acknowledgement_available: Bool, choice: Str, external_acceptance_possible: Bool }, lifecycle_after: Int, permitted: Bool, remains_pending: Bool, replaced_with_new_commit: Bool, same_obligation_republished: Bool }), unrecoverable_events: Seq({ discarded_uncertainty: Bool, enters_unrecoverable: Bool, input: { choice: Str, external_acceptance_cannot_be_excluded: Bool, obligation_or_state_permanently_missing: Bool, verified_repair_available: Bool }, permitted: Bool, prepared_new_change: Bool, selected_local_branch: Bool }) });
  *)
  nextState ==
    [
      (withCrash) EXCEPT
        !["restart_events"] = Append(s["restart_events"], (ev))
    ]
  IN
  s["crashed"] /\ s' := nextState

(*
  @type: (({ admitted_inputs_intact: Bool, canonical_intact: Bool, only_derived_lost: Bool, reconstructible_exactly: Bool }) => Bool);
*)
attemptDerivedLoss(x_3050) ==
  LET (*
    @type: (() => { input: { admitted_inputs_intact: Bool, canonical_intact: Bool, only_derived_lost: Bool, reconstructible_exactly: Bool }, reconstruction_permitted: Bool, unrecoverable_required: Bool });
  *)
  ev ==
    [input |-> x_3050,
      unrecoverable_required |-> derivedLossUnrecoverableRequired(x_3050),
      reconstruction_permitted |-> derivedOnlyReconstructible(x_3050)]
  IN
  s'
      := [
        s EXCEPT
          !["derived_loss_events"] = Append(s["derived_loss_events"], (ev))
      ]

(*
  @type: (({ fact_kind: Str, needed_by_future: Bool, release_requested: Bool, retained_or_reconstructible: Bool }) => Bool);
*)
attemptFact(x_2338) ==
  LET (*
    @type: (() => Bool);
  *)
  released == x_2338["release_requested"] /\ factCanRelease(x_2338)
  IN
  LET (*
    @type: (() => Bool);
  *)
  retainedAfter == x_2338["retained_or_reconstructible"] /\ ~released
  IN
  LET (*
    @type: (() => { continuation_allowed: Bool, input: { fact_kind: Str, needed_by_future: Bool, release_requested: Bool, retained_or_reconstructible: Bool }, released: Bool, retained_after: Bool });
  *)
  ev ==
    [input |-> x_2338,
      retained_after |-> retainedAfter,
      released |-> released,
      continuation_allowed |-> factContinuationAllowed(x_2338)]
  IN
  s' := [ s EXCEPT !["fact_events"] = Append(s["fact_events"], (ev)) ]

(*
  @type: (({ acknowledgement_available: Bool, choice: Str, external_acceptance_possible: Bool }) => Bool);
*)
attemptUncertain(x_2477) ==
  LET (*@type: (() => Bool); *) allowed == uncertainActionAllowed(x_2477) IN
  LET (*@type: (() => Bool); *) uncertain == uncertainCase(x_2477) IN
  LET (*
    @type: (() => { assumes_failure: Bool, assumes_success: Bool, input: { acknowledgement_available: Bool, choice: Str, external_acceptance_possible: Bool }, lifecycle_after: Int, permitted: Bool, remains_pending: Bool, replaced_with_new_commit: Bool, same_obligation_republished: Bool });
  *)
  ev ==
    [input |-> x_2477,
      permitted |-> allowed,
      lifecycle_after |-> IF uncertain THEN 1 ELSE 0,
      remains_pending |-> uncertain,
      assumes_success |-> allowed /\ x_2477["choice"] = "assume_success",
      assumes_failure |-> allowed /\ x_2477["choice"] = "assume_failure",
      same_obligation_republished |->
        allowed /\ x_2477["choice"] = "republish_identical",
      replaced_with_new_commit |->
        allowed /\ x_2477["choice"] = "replace_new_commit"]
  IN
  s' := [ s EXCEPT !["uncertain_events"] = Append(s["uncertain_events"], (ev)) ]

(*
  @type: (({ choice: Str, external_acceptance_cannot_be_excluded: Bool, obligation_or_state_permanently_missing: Bool, verified_repair_available: Bool }) => Bool);
*)
attemptUnrecoverable(x_2658) ==
  LET (*@type: (() => Bool); *) allowed == unrecoverableActionAllowed(x_2658) IN
  LET (*
    @type: (() => { discarded_uncertainty: Bool, enters_unrecoverable: Bool, input: { choice: Str, external_acceptance_cannot_be_excluded: Bool, obligation_or_state_permanently_missing: Bool, verified_repair_available: Bool }, permitted: Bool, prepared_new_change: Bool, selected_local_branch: Bool });
  *)
  ev ==
    [input |-> x_2658,
      permitted |-> allowed,
      enters_unrecoverable |->
        allowed /\ x_2658["choice"] = "enter_unrecoverable",
      discarded_uncertainty |->
        allowed /\ x_2658["choice"] = "discard_uncertainty",
      prepared_new_change |-> allowed /\ x_2658["choice"] = "prepare_new_change",
      selected_local_branch |->
        allowed /\ x_2658["choice"] = "select_local_branch"]
  IN
  s'
      := [
        s EXCEPT
          !["unrecoverable_events"] = Append(s["unrecoverable_events"], (ev))
      ]

(*
  @type: (({ canonical_side: Str, choice: Str, dispositions_side: Str, effects_side: Str, gates_side: Str }) => Bool);
*)
attemptBranch(x_2812) ==
  LET (*@type: (() => Bool); *) allowed == branchActionOk(x_2812) IN
  LET (*
    @type: (() => { input: { canonical_side: Str, choice: Str, dispositions_side: Str, effects_side: Str, gates_side: Str }, mixed_projection_exposed: Bool, permitted: Bool });
  *)
  ev ==
    [input |-> x_2812,
      permitted |-> allowed,
      mixed_projection_exposed |-> allowed /\ ~(branchSidesEqual(x_2812))]
  IN
  s' := [ s EXCEPT !["branch_events"] = Append(s["branch_events"], (ev)) ]

(*
  @type: (({ admitted_input_missing: Bool, affects_selection: Bool, candidate_parent_missing: Bool, choice: Str, dependency_missing: Bool }) => Bool);
*)
attemptSelectLoss(x_2851) ==
  LET (*@type: (() => Bool); *) allowed == selectLossActionAllowed(x_2851) IN
  LET (*
    @type: (() => { hidden_by_local_branch: Bool, input: { admitted_input_missing: Bool, affects_selection: Bool, candidate_parent_missing: Bool, choice: Str, dependency_missing: Bool }, permitted: Bool });
  *)
  ev ==
    [input |-> x_2851,
      permitted |-> allowed,
      hidden_by_local_branch |->
        (selectLossCondition(x_2851) /\ allowed)
          /\ x_2851["choice"] = "resolve_local_branch"]
  IN
  s'
      := [
        s EXCEPT
          !["selectloss_events"] = Append(s["selectloss_events"], (ev))
      ]

(*
  @type: (({ observer_sees: Int, parts_applied: Int, parts_total: Int, projection_consistent: Bool, transition_kind: Str }) => Bool);
*)
attemptAtomic(x_2909) ==
  LET (*@type: (() => Bool); *) allowed == atomicExposureAllowed(x_2909) IN
  LET (*@type: (() => Bool); *) complete == atomicComplete(x_2909) IN
  LET (*
    @type: (() => { inconsistent_projection_exposed: Bool, input: { observer_sees: Int, parts_applied: Int, parts_total: Int, projection_consistent: Bool, transition_kind: Str }, partial_transition_exposed: Bool, permitted: Bool });
  *)
  ev ==
    [input |-> x_2909,
      permitted |-> allowed,
      partial_transition_exposed |->
        ((allowed /\ ~complete) /\ x_2909["observer_sees"] > 0)
          /\ x_2909["observer_sees"] < x_2909["parts_total"],
      inconsistent_projection_exposed |->
        allowed /\ ~(x_2909["projection_consistent"])]
  IN
  s' := [ s EXCEPT !["atomic_events"] = Append(s["atomic_events"], (ev)) ]

(*
  @type: (({ canonical_missing_permanent: Bool, choice: Str, maybe_published_transition: Bool, selection_relevant_missing: Bool, verified_repair_path: Bool }) => Bool);
*)
attemptMissing(x_3022) ==
  LET (*@type: (() => Bool); *) allowed == missingActionAllowed(x_3022) IN
  LET (*
    @type: (() => { discarded_uncertain: Bool, input: { canonical_missing_permanent: Bool, choice: Str, maybe_published_transition: Bool, selection_relevant_missing: Bool, verified_repair_path: Bool }, permitted: Bool, repair_permitted: Bool, selected_local_branch: Bool, shortened_horizon: Bool, terminalized_input: Bool });
  *)
  ev ==
    [input |-> x_3022,
      permitted |-> allowed,
      repair_permitted |-> repairActionAllowed(x_3022),
      selected_local_branch |->
        allowed /\ x_3022["choice"] = "select_local_branch",
      shortened_horizon |-> allowed /\ x_3022["choice"] = "shorten_horizon",
      discarded_uncertain |-> allowed /\ x_3022["choice"] = "discard_uncertain",
      terminalized_input |-> allowed /\ x_3022["choice"] = "terminalize_input"]
  IN
  s' := [ s EXCEPT !["missing_events"] = Append(s["missing_events"], (ev)) ]

(*
  @type: (({ choice: Str, derived_reconstruction_needed: Bool, reconstruction_complete: Bool }) => Bool);
*)
attemptReconstruct(x_3094) ==
  LET (*@type: (() => Bool); *) allowed == reconstructActionAllowed(x_3094) IN
  LET (*
    @type: (() => { claimed_settled: Bool, exposed_guessed_projection: Bool, input: { choice: Str, derived_reconstruction_needed: Bool, reconstruction_complete: Bool }, permitted: Bool });
  *)
  ev ==
    [input |-> x_3094,
      permitted |-> allowed,
      claimed_settled |-> allowed /\ x_3094["choice"] = "claim_settled",
      exposed_guessed_projection |->
        allowed /\ x_3094["choice"] = "expose_guessed_projection"]
  IN
  s'
      := [
        s EXCEPT
          !["reconstruct_events"] = Append(s["reconstruct_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomPrePublish ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var0 == DOMAIN PrePublishChoices
  IN
  IF __quint_var0 = {}
  THEN {}
  ELSE (__quint_var0 \union {0}) \ {(Len((PrePublishChoices)))}:
    attemptPrePublish((PrePublishChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomPrepared ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var1 == DOMAIN PreparedChoices
  IN
  IF __quint_var1 = {}
  THEN {}
  ELSE (__quint_var1 \union {0}) \ {(Len((PreparedChoices)))}:
    attemptPrepared((PreparedChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomConfirmed ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var2 == DOMAIN ConfirmedChoices
  IN
  IF __quint_var2 = {}
  THEN {}
  ELSE (__quint_var2 \union {0}) \ {(Len((ConfirmedChoices)))}:
    attemptConfirmed((ConfirmedChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomDerived ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var3 == DOMAIN DerivedChoices
  IN
  IF __quint_var3 = {}
  THEN {}
  ELSE (__quint_var3 \union {0}) \ {(Len((DerivedChoices)))}:
    attemptDerived((DerivedChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomCollection ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var4 == DOMAIN CollectionChoices
  IN
  IF __quint_var4 = {}
  THEN {}
  ELSE (__quint_var4 \union {0}) \ {(Len((CollectionChoices)))}:
    attemptCollection((CollectionChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomBatch ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var5 == DOMAIN BatchChoices
  IN
  IF __quint_var5 = {}
  THEN {}
  ELSE (__quint_var5 \union {0}) \ {(Len((BatchChoices)))}:
    attemptBatch((BatchChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomLifecycle ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var6 == DOMAIN LifecycleChoices
  IN
  IF __quint_var6 = {}
  THEN {}
  ELSE (__quint_var6 \union {0}) \ {(Len((LifecycleChoices)))}:
    attemptLifecycle((LifecycleChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomReproduce ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var7 == DOMAIN ReproduceChoices
  IN
  IF __quint_var7 = {}
  THEN {}
  ELSE (__quint_var7 \union {0}) \ {(Len((ReproduceChoices)))}:
    attemptReproduce((ReproduceChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomEffect ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var9 == DOMAIN EffectChoices
  IN
  IF __quint_var9 = {}
  THEN {}
  ELSE (__quint_var9 \union {0}) \ {(Len((EffectChoices)))}:
    attemptEffect((EffectChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomObservation ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var10 == DOMAIN ObservationChoices
  IN
  IF __quint_var10 = {}
  THEN {}
  ELSE (__quint_var10 \union {0}) \ {(Len((ObservationChoices)))}:
    attemptObserve((ObservationChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
restart ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var19 == DOMAIN RestartChoices
  IN
  IF __quint_var19 = {}
  THEN {}
  ELSE (__quint_var19 \union {0}) \ {(Len((RestartChoices)))}:
    attemptRestart((RestartChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
randomDerivedLoss ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var8 == DOMAIN DerivedLossChoices
  IN
  IF __quint_var8 = {}
  THEN {}
  ELSE (__quint_var8 \union {0}) \ {(Len((DerivedLossChoices)))}:
    attemptDerivedLoss((DerivedLossChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomFact ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var11 == DOMAIN FactChoices
  IN
  IF __quint_var11 = {}
  THEN {}
  ELSE (__quint_var11 \union {0}) \ {(Len((FactChoices)))}:
    attemptFact((FactChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomUncertain ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var12 == DOMAIN UncertainChoices
  IN
  IF __quint_var12 = {}
  THEN {}
  ELSE (__quint_var12 \union {0}) \ {(Len((UncertainChoices)))}:
    attemptUncertain((UncertainChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomUnrecoverable ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var13 == DOMAIN UnrecoverableChoices
  IN
  IF __quint_var13 = {}
  THEN {}
  ELSE (__quint_var13 \union {0}) \ {(Len((UnrecoverableChoices)))}:
    attemptUnrecoverable((UnrecoverableChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomBranch ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var14 == DOMAIN BranchChoices
  IN
  IF __quint_var14 = {}
  THEN {}
  ELSE (__quint_var14 \union {0}) \ {(Len((BranchChoices)))}:
    attemptBranch((BranchChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomSelectLoss ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var15 == DOMAIN SelectLossChoices
  IN
  IF __quint_var15 = {}
  THEN {}
  ELSE (__quint_var15 \union {0}) \ {(Len((SelectLossChoices)))}:
    attemptSelectLoss((SelectLossChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomAtomic ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var16 == DOMAIN AtomicChoices
  IN
  IF __quint_var16 = {}
  THEN {}
  ELSE (__quint_var16 \union {0}) \ {(Len((AtomicChoices)))}:
    attemptAtomic((AtomicChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomMissing ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var17 == DOMAIN MissingChoices
  IN
  IF __quint_var17 = {}
  THEN {}
  ELSE (__quint_var17 \union {0}) \ {(Len((MissingChoices)))}:
    attemptMissing((MissingChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomReconstruct ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var18 == DOMAIN ReconstructChoices
  IN
  IF __quint_var18 = {}
  THEN {}
  ELSE (__quint_var18 \union {0}) \ {(Len((ReconstructChoices)))}:
    attemptReconstruct((ReconstructChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
step ==
  crash
    \/ restart
    \/ randomFact
    \/ randomPrePublish
    \/ randomPrepared
    \/ randomUncertain
    \/ randomConfirmed
    \/ randomDerived
    \/ randomUnrecoverable
    \/ randomCollection
    \/ randomBatch
    \/ randomBranch
    \/ randomSelectLoss
    \/ randomAtomic
    \/ randomLifecycle
    \/ randomReproduce
    \/ randomMissing
    \/ randomDerivedLoss
    \/ randomReconstruct
    \/ randomEffect
    \/ randomObservation

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
