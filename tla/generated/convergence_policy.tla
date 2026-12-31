-------------------------- MODULE convergence_policy --------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (({ attributed_notifications: Int, emit_invalidation_choice: Bool, name_superseded_choice: Bool, own_published_confirmed: Bool, previously_applied: Bool, superseded_commit_id: Int, withdraw_attributed_choice: Bool }) => Bool);
*)
supersedeInvalidationRequired(x_1022) ==
  x_1022["previously_applied"] \/ x_1022["own_published_confirmed"]

(*
  @type: (({ derived_choice: Bool, losing_visible_choice: Bool, selected_notification_count: Int, settled: Bool, visible_count_choice: Int }) => Bool);
*)
settledViewLosingVisible(x_1070) ==
  IF x_1070["settled"] THEN FALSE ELSE x_1070["losing_visible_choice"]

(*
  @type: (({ derived_choice: Bool, losing_visible_choice: Bool, selected_notification_count: Int, settled: Bool, visible_count_choice: Int }) => Bool);
*)
settledViewDerived(x_1083) ==
  IF x_1083["settled"] THEN TRUE ELSE x_1083["derived_choice"]

(*
  @type: (({ derived_choice: Bool, losing_visible_choice: Bool, selected_notification_count: Int, settled: Bool, visible_count_choice: Int }) => Int);
*)
settledViewCount(x_1098) ==
  IF x_1098["settled"]
  THEN x_1098["selected_notification_count"]
  ELSE x_1098["visible_count_choice"]

(*
  @type: (({ client_a_tip: Int, client_b_tip: Int, execution_steps: Int, input_closed: Bool, retain_required_state: Bool, revisit_deferred: Bool, same_policy: Bool, sufficient_resources: Bool }) => Bool);
*)
livenessConditions(x_1122) ==
  (((x_1122["input_closed"] /\ x_1122["same_policy"])
        /\ x_1122["retain_required_state"])
      /\ x_1122["revisit_deferred"])
    /\ x_1122["sufficient_resources"]

(*
  @type: (({ client_a_tip: Int, client_b_tip: Int, execution_steps: Int, input_closed: Bool, retain_required_state: Bool, revisit_deferred: Bool, same_policy: Bool, sufficient_resources: Bool }) => Bool);
*)
livenessFairComplete(x_1132) == x_1132["execution_steps"] >= 3

(*
  @type: (() => Seq({ app_limit: Int, max_rewind: Int, override_depth: Int, pass_ms: Int, quiescence_ms: Int, quorum_epochs: Int, quorum_senders: Int, v1_policy: Bool }));
*)
PolicyChoices ==
  <<
    [v1_policy |-> TRUE,
      max_rewind |-> 5,
      app_limit |-> 5,
      quiescence_ms |-> 1000,
      pass_ms |-> 5000,
      quorum_senders |-> 2,
      quorum_epochs |-> 1,
      override_depth |-> 1], [v1_policy |-> TRUE,
      max_rewind |-> 4,
      app_limit |-> 5,
      quiescence_ms |-> 1000,
      pass_ms |-> 5000,
      quorum_senders |-> 2,
      quorum_epochs |-> 1,
      override_depth |-> 1], [v1_policy |-> TRUE,
      max_rewind |-> 5,
      app_limit |-> 5,
      quiescence_ms |-> 1000,
      pass_ms |-> 5000,
      quorum_senders |-> 2,
      quorum_epochs |-> 1,
      override_depth |-> 6], [v1_policy |-> FALSE,
      max_rewind |-> 7,
      app_limit |-> 3,
      quiescence_ms |-> 2000,
      pass_ms |-> 8000,
      quorum_senders |-> 3,
      quorum_epochs |-> 2,
      override_depth |-> 2], [v1_policy |-> FALSE,
      max_rewind |-> 2,
      app_limit |-> 2,
      quiescence_ms |-> 1000,
      pass_ms |-> 5000,
      quorum_senders |-> 2,
      quorum_epochs |-> 1,
      override_depth |-> 3]
  >>

(*
  @type: (() => Seq({ fork_epoch: Int, pass_base: Int, required_state_epoch: Int, retained_anchor: Int }));
*)
EligibilityChoices ==
  <<
    [pass_base |-> 6,
      fork_epoch |-> 1,
      required_state_epoch |-> 1,
      retained_anchor |-> 1], [pass_base |-> 6,
      fork_epoch |-> 0,
      required_state_epoch |-> 0,
      retained_anchor |-> 1], [pass_base |-> 6,
      fork_epoch |-> 5,
      required_state_epoch |-> 0,
      retained_anchor |-> 1], [pass_base |-> 6,
      fork_epoch |-> 6,
      required_state_epoch |-> 6,
      retained_anchor |-> 1], [pass_base |-> 6,
      fork_epoch |-> 0,
      required_state_epoch |-> 1,
      retained_anchor |-> 1]
  >>

(*
  @type: (() => Seq({ change_kind: Str, early_linear_choice: Bool, input_extends_deadline: Bool, last_relevant_input_ms: Int, later_epoch: Int, now_ms: Int, pass_base_before: Int, pass_start_ms: Int, resnapshot_choice: Bool, settled_choice: Bool, timer_restart_choice: Bool }));
*)
SettleChoices ==
  <<
    [pass_start_ms |-> 1000,
      now_ms |-> 2200,
      last_relevant_input_ms |-> 1000,
      input_extends_deadline |-> TRUE,
      change_kind |-> "linear",
      resnapshot_choice |-> TRUE,
      timer_restart_choice |-> TRUE,
      early_linear_choice |-> TRUE,
      pass_base_before |-> 6,
      later_epoch |-> 7,
      settled_choice |-> FALSE], [pass_start_ms |-> 1000,
      now_ms |-> 1400,
      last_relevant_input_ms |-> 1000,
      input_extends_deadline |-> FALSE,
      change_kind |-> "none",
      resnapshot_choice |-> FALSE,
      timer_restart_choice |-> FALSE,
      early_linear_choice |-> FALSE,
      pass_base_before |-> 6,
      later_epoch |-> 7,
      settled_choice |-> TRUE], [pass_start_ms |-> 1000,
      now_ms |-> 2500,
      last_relevant_input_ms |-> 1000,
      input_extends_deadline |-> FALSE,
      change_kind |-> "divergent",
      resnapshot_choice |-> TRUE,
      timer_restart_choice |-> TRUE,
      early_linear_choice |-> TRUE,
      pass_base_before |-> 6,
      later_epoch |-> 8,
      settled_choice |-> TRUE], [pass_start_ms |-> 1000,
      now_ms |-> 3500,
      last_relevant_input_ms |-> 2000,
      input_extends_deadline |-> TRUE,
      change_kind |-> "disband",
      resnapshot_choice |-> TRUE,
      timer_restart_choice |-> TRUE,
      early_linear_choice |-> TRUE,
      pass_base_before |-> 6,
      later_epoch |-> 9,
      settled_choice |-> FALSE]
  >>

(*
  @type: (() => Seq({ admits_new_input_choice: Bool, batch_immutable: Bool, phase: Str, resolution_complete: Bool, restarts_timer_choice: Bool, starts_next_pass: Bool, waits_for_fetch_choice: Bool, yields_locally: Bool }));
*)
ResolveChoices ==
  <<
    [phase |-> "resolving",
      waits_for_fetch_choice |-> TRUE,
      admits_new_input_choice |-> TRUE,
      restarts_timer_choice |-> TRUE,
      batch_immutable |-> TRUE,
      resolution_complete |-> FALSE,
      yields_locally |-> TRUE,
      starts_next_pass |-> FALSE], [phase |-> "resolving",
      waits_for_fetch_choice |-> FALSE,
      admits_new_input_choice |-> FALSE,
      restarts_timer_choice |-> FALSE,
      batch_immutable |-> TRUE,
      resolution_complete |-> FALSE,
      yields_locally |-> FALSE,
      starts_next_pass |-> TRUE], [phase |-> "resolving",
      waits_for_fetch_choice |-> FALSE,
      admits_new_input_choice |-> FALSE,
      restarts_timer_choice |-> FALSE,
      batch_immutable |-> TRUE,
      resolution_complete |-> TRUE,
      yields_locally |-> TRUE,
      starts_next_pass |-> TRUE], [phase |-> "collecting",
      waits_for_fetch_choice |-> FALSE,
      admits_new_input_choice |-> FALSE,
      restarts_timer_choice |-> FALSE,
      batch_immutable |-> FALSE,
      resolution_complete |-> TRUE,
      yields_locally |-> FALSE,
      starts_next_pass |-> TRUE]
  >>

(*
  @type: (() => Seq({ abandon_choice: Bool, apply_result_choice: Bool, batch_input_count: Int, batch_wholly_unapplied: Bool, discard_choice: Bool, later_admitted_count: Int, process_interrupted: Bool, resolve_subset_choice: Bool }));
*)
AbandonChoices ==
  <<
    [process_interrupted |-> TRUE,
      batch_wholly_unapplied |-> TRUE,
      abandon_choice |-> TRUE,
      batch_input_count |-> 3,
      later_admitted_count |-> 3,
      discard_choice |-> FALSE,
      resolve_subset_choice |-> FALSE,
      apply_result_choice |-> FALSE], [process_interrupted |-> FALSE,
      batch_wholly_unapplied |-> TRUE,
      abandon_choice |-> TRUE,
      batch_input_count |-> 3,
      later_admitted_count |-> 0,
      discard_choice |-> FALSE,
      resolve_subset_choice |-> FALSE,
      apply_result_choice |-> FALSE], [process_interrupted |-> TRUE,
      batch_wholly_unapplied |-> FALSE,
      abandon_choice |-> TRUE,
      batch_input_count |-> 3,
      later_admitted_count |-> 0,
      discard_choice |-> FALSE,
      resolve_subset_choice |-> FALSE,
      apply_result_choice |-> FALSE], [process_interrupted |-> TRUE,
      batch_wholly_unapplied |-> TRUE,
      abandon_choice |-> FALSE,
      batch_input_count |-> 3,
      later_admitted_count |-> 0,
      discard_choice |-> FALSE,
      resolve_subset_choice |-> FALSE,
      apply_result_choice |-> FALSE], [process_interrupted |-> TRUE,
      batch_wholly_unapplied |-> TRUE,
      abandon_choice |-> TRUE,
      batch_input_count |-> 4,
      later_admitted_count |-> 4,
      discard_choice |-> TRUE,
      resolve_subset_choice |-> TRUE,
      apply_result_choice |-> TRUE]
  >>

(*
  @type: (() => Seq({ attempt_kind: Str, changes_selected_result: Bool, difference_open: Bool, prior_selected: Int, proposed_selected: Int }));
*)
TuningChoices ==
  <<
    [difference_open |-> TRUE,
      attempt_kind |-> "timer_tuning",
      changes_selected_result |-> TRUE,
      prior_selected |-> 100,
      proposed_selected |-> 101], [difference_open |-> TRUE,
      attempt_kind |-> "pass_partitioning",
      changes_selected_result |-> TRUE,
      prior_selected |-> 100,
      proposed_selected |-> 101], [difference_open |-> FALSE,
      attempt_kind |-> "timer_tuning",
      changes_selected_result |-> TRUE,
      prior_selected |-> 100,
      proposed_selected |-> 101], [difference_open |-> TRUE,
      attempt_kind |-> "ordinary",
      changes_selected_result |-> TRUE,
      prior_selected |-> 100,
      proposed_selected |-> 101], [difference_open |-> TRUE,
      attempt_kind |-> "timer_tuning",
      changes_selected_result |-> FALSE,
      prior_selected |-> 100,
      proposed_selected |-> 100]
  >>

(*
  @type: (() => Seq({ can_proceed: Bool, inbound_retained_input: Bool, intent_kind: Str, new_pass_before_attempt_choice: Bool, queued_inbound: Bool, queued_intent: Bool, settled_stable: Bool, starts_new_pass: Bool }));
*)
PrepareChoices ==
  <<
    [settled_stable |-> TRUE,
      queued_intent |-> TRUE,
      intent_kind |-> "admin_authorized",
      queued_inbound |-> TRUE,
      can_proceed |-> TRUE,
      starts_new_pass |-> TRUE,
      new_pass_before_attempt_choice |-> TRUE,
      inbound_retained_input |-> TRUE], [settled_stable |-> TRUE,
      queued_intent |-> TRUE,
      intent_kind |-> "same_account",
      queued_inbound |-> TRUE,
      can_proceed |-> FALSE,
      starts_new_pass |-> TRUE,
      new_pass_before_attempt_choice |-> TRUE,
      inbound_retained_input |-> TRUE], [settled_stable |-> TRUE,
      queued_intent |-> TRUE,
      intent_kind |-> "self_update",
      queued_inbound |-> TRUE,
      can_proceed |-> TRUE,
      starts_new_pass |-> TRUE,
      new_pass_before_attempt_choice |-> FALSE,
      inbound_retained_input |-> TRUE], [settled_stable |-> TRUE,
      queued_intent |-> TRUE,
      intent_kind |-> "leave",
      queued_inbound |-> TRUE,
      can_proceed |-> TRUE,
      starts_new_pass |-> TRUE,
      new_pass_before_attempt_choice |-> FALSE,
      inbound_retained_input |-> TRUE], [settled_stable |-> FALSE,
      queued_intent |-> TRUE,
      intent_kind |-> "admin_authorized",
      queued_inbound |-> TRUE,
      can_proceed |-> TRUE,
      starts_new_pass |-> TRUE,
      new_pass_before_attempt_choice |-> FALSE,
      inbound_retained_input |-> TRUE], [settled_stable |-> TRUE,
      queued_intent |-> TRUE,
      intent_kind |-> "admin_authorized",
      queued_inbound |-> FALSE,
      can_proceed |-> TRUE,
      starts_new_pass |-> FALSE,
      new_pass_before_attempt_choice |-> FALSE,
      inbound_retained_input |-> TRUE], [settled_stable |-> TRUE,
      queued_intent |-> FALSE,
      intent_kind |-> "none",
      queued_inbound |-> TRUE,
      can_proceed |-> TRUE,
      starts_new_pass |-> TRUE,
      new_pass_before_attempt_choice |-> FALSE,
      inbound_retained_input |-> TRUE]
  >>

(*
  @type: (() => Seq({ auth_mismatch: Bool, authorization_failure_choice: Bool, reject_choice: Bool }));
*)
CandidateAuthChoices ==
  <<
    [auth_mismatch |-> TRUE,
      authorization_failure_choice |-> TRUE,
      reject_choice |-> TRUE], [auth_mismatch |-> TRUE,
      authorization_failure_choice |-> FALSE,
      reject_choice |-> FALSE], [auth_mismatch |-> FALSE,
      authorization_failure_choice |-> TRUE,
      reject_choice |-> TRUE], [auth_mismatch |-> FALSE,
      authorization_failure_choice |-> FALSE,
      reject_choice |-> FALSE]
  >>

(*
  @type: (() => Seq({ component_invariants_hold: Bool, create_choice: Bool }));
*)
CandidateInvariantChoices ==
  <<
    [component_invariants_hold |-> TRUE, create_choice |-> TRUE], [component_invariants_hold |->
        FALSE,
      create_choice |-> TRUE], [component_invariants_hold |-> TRUE,
      create_choice |-> FALSE], [component_invariants_hold |-> FALSE,
      create_choice |-> FALSE]
  >>

(*
  @type: (() => Seq({ build_choice: Bool, metadata_source: Str, transport_differs_from_authenticated: Bool }));
*)
ParentBuildChoices ==
  <<
    [metadata_source |-> "authenticated",
      transport_differs_from_authenticated |-> FALSE,
      build_choice |-> TRUE], [metadata_source |-> "transport",
      transport_differs_from_authenticated |-> TRUE,
      build_choice |-> TRUE], [metadata_source |-> "authenticated",
      transport_differs_from_authenticated |-> TRUE,
      build_choice |-> TRUE], [metadata_source |-> "transport",
      transport_differs_from_authenticated |-> FALSE,
      build_choice |-> FALSE]
  >>

(*
  @type: (() => Seq({ compare_choice: Bool, key_attempt: Bool, used_sources: Set(Str), uses_relay_metadata: Bool, uses_transport_source: Bool, uses_unauthenticated_sender: Bool }));
*)
CompareChoices ==
  <<
    [used_sources |->
        { "mls_valid_bytes",
          "retained_state",
          "decrypted_payload",
          "pinned_policy" },
      uses_transport_source |-> FALSE,
      uses_relay_metadata |-> FALSE,
      uses_unauthenticated_sender |-> FALSE,
      compare_choice |-> TRUE,
      key_attempt |-> TRUE], [used_sources |->
        { "mls_valid_bytes", "transport_arrival_time" },
      uses_transport_source |-> FALSE,
      uses_relay_metadata |-> FALSE,
      uses_unauthenticated_sender |-> FALSE,
      compare_choice |-> TRUE,
      key_attempt |-> FALSE], [used_sources |-> {"retained_state"},
      uses_transport_source |-> TRUE,
      uses_relay_metadata |-> FALSE,
      uses_unauthenticated_sender |-> FALSE,
      compare_choice |-> TRUE,
      key_attempt |-> TRUE], [used_sources |-> {"pinned_policy"},
      uses_transport_source |-> FALSE,
      uses_relay_metadata |-> TRUE,
      uses_unauthenticated_sender |-> TRUE,
      compare_choice |-> TRUE,
      key_attempt |-> TRUE]
  >>

(*
  @type: (() => Seq({ computed_canonical: Bool, computed_dispositions: Bool, computed_effects: Bool, computed_gates: Bool, expose_choice: Bool, interrupted: Bool, partially_applied: Bool }));
*)
ApplyChoices ==
  <<
    [computed_canonical |-> TRUE,
      computed_dispositions |-> TRUE,
      computed_gates |-> TRUE,
      computed_effects |-> TRUE,
      expose_choice |-> TRUE,
      interrupted |-> FALSE,
      partially_applied |-> FALSE], [computed_canonical |-> TRUE,
      computed_dispositions |-> TRUE,
      computed_gates |-> TRUE,
      computed_effects |-> FALSE,
      expose_choice |-> TRUE,
      interrupted |-> FALSE,
      partially_applied |-> FALSE], [computed_canonical |-> TRUE,
      computed_dispositions |-> TRUE,
      computed_gates |-> TRUE,
      computed_effects |-> TRUE,
      expose_choice |-> TRUE,
      interrupted |-> TRUE,
      partially_applied |-> TRUE], [computed_canonical |-> TRUE,
      computed_dispositions |-> TRUE,
      computed_gates |-> TRUE,
      computed_effects |-> TRUE,
      expose_choice |-> TRUE,
      interrupted |-> TRUE,
      partially_applied |-> FALSE], [computed_canonical |-> TRUE,
      computed_dispositions |-> TRUE,
      computed_gates |-> TRUE,
      computed_effects |-> TRUE,
      expose_choice |-> FALSE,
      interrupted |-> FALSE,
      partially_applied |-> FALSE], [computed_canonical |-> FALSE,
      computed_dispositions |-> TRUE,
      computed_gates |-> TRUE,
      computed_effects |-> TRUE,
      expose_choice |-> TRUE,
      interrupted |-> FALSE,
      partially_applied |-> FALSE]
  >>

(*
  @type: (() => Seq({ attributed_commit: Int, change_kind: Str, channel_has_change: Bool, derived_from_selected_accepted_commit: Bool, emitted_choice: Bool }));
*)
NotificationChoices ==
  <<
    [channel_has_change |-> TRUE,
      change_kind |-> "epoch_advance",
      emitted_choice |-> TRUE,
      derived_from_selected_accepted_commit |-> TRUE,
      attributed_commit |-> 100], [channel_has_change |-> TRUE,
      change_kind |-> "member_removal",
      emitted_choice |-> TRUE,
      derived_from_selected_accepted_commit |-> TRUE,
      attributed_commit |-> 101], [channel_has_change |-> FALSE,
      change_kind |-> "epoch_advance",
      emitted_choice |-> TRUE,
      derived_from_selected_accepted_commit |-> TRUE,
      attributed_commit |-> 100], [channel_has_change |-> TRUE,
      change_kind |-> "member_addition",
      emitted_choice |-> TRUE,
      derived_from_selected_accepted_commit |-> FALSE,
      attributed_commit |-> 100], [channel_has_change |-> TRUE,
      change_kind |-> "unknown_notice",
      emitted_choice |-> TRUE,
      derived_from_selected_accepted_commit |-> TRUE,
      attributed_commit |-> 100], [channel_has_change |-> TRUE,
      change_kind |-> "branch_recovery",
      emitted_choice |-> FALSE,
      derived_from_selected_accepted_commit |-> TRUE,
      attributed_commit |-> 102]
  >>

(*
  @type: (() => Seq({ attributed_notifications: Int, emit_invalidation_choice: Bool, name_superseded_choice: Bool, own_published_confirmed: Bool, previously_applied: Bool, superseded_commit_id: Int, withdraw_attributed_choice: Bool }));
*)
SupersedeChoices ==
  <<
    [previously_applied |-> TRUE,
      own_published_confirmed |-> FALSE,
      superseded_commit_id |-> 100,
      emit_invalidation_choice |-> TRUE,
      name_superseded_choice |-> TRUE,
      withdraw_attributed_choice |-> TRUE,
      attributed_notifications |-> 2], [previously_applied |-> TRUE,
      own_published_confirmed |-> TRUE,
      superseded_commit_id |-> 101,
      emit_invalidation_choice |-> FALSE,
      name_superseded_choice |-> FALSE,
      withdraw_attributed_choice |-> FALSE,
      attributed_notifications |-> 3], [previously_applied |-> FALSE,
      own_published_confirmed |-> FALSE,
      superseded_commit_id |-> 0,
      emit_invalidation_choice |-> FALSE,
      name_superseded_choice |-> FALSE,
      withdraw_attributed_choice |-> FALSE,
      attributed_notifications |-> 0], [previously_applied |-> FALSE,
      own_published_confirmed |-> TRUE,
      superseded_commit_id |-> 103,
      emit_invalidation_choice |-> TRUE,
      name_superseded_choice |-> TRUE,
      withdraw_attributed_choice |-> TRUE,
      attributed_notifications |-> 1]
  >>

(*
  @type: (() => Seq({ derived_choice: Bool, losing_visible_choice: Bool, selected_notification_count: Int, settled: Bool, visible_count_choice: Int }));
*)
SettledViewChoices ==
  <<
    [settled |-> TRUE,
      selected_notification_count |-> 3,
      visible_count_choice |-> 2,
      losing_visible_choice |-> TRUE,
      derived_choice |-> FALSE], [settled |-> TRUE,
      selected_notification_count |-> 1,
      visible_count_choice |-> 1,
      losing_visible_choice |-> FALSE,
      derived_choice |-> TRUE], [settled |-> FALSE,
      selected_notification_count |-> 2,
      visible_count_choice |-> 4,
      losing_visible_choice |-> TRUE,
      derived_choice |-> FALSE]
  >>

(*
  @type: (() => Seq({ client_a_tip: Int, client_b_tip: Int, execution_steps: Int, input_closed: Bool, retain_required_state: Bool, revisit_deferred: Bool, same_policy: Bool, sufficient_resources: Bool }));
*)
LivenessChoices ==
  <<
    [input_closed |-> TRUE,
      same_policy |-> TRUE,
      retain_required_state |-> TRUE,
      revisit_deferred |-> TRUE,
      sufficient_resources |-> TRUE,
      execution_steps |-> 3,
      client_a_tip |-> 6,
      client_b_tip |-> 8], [input_closed |-> TRUE,
      same_policy |-> TRUE,
      retain_required_state |-> TRUE,
      revisit_deferred |-> TRUE,
      sufficient_resources |-> TRUE,
      execution_steps |-> 1,
      client_a_tip |-> 6,
      client_b_tip |-> 8], [input_closed |-> FALSE,
      same_policy |-> TRUE,
      retain_required_state |-> TRUE,
      revisit_deferred |-> TRUE,
      sufficient_resources |-> TRUE,
      execution_steps |-> 3,
      client_a_tip |-> 6,
      client_b_tip |-> 8], [input_closed |-> TRUE,
      same_policy |-> FALSE,
      retain_required_state |-> TRUE,
      revisit_deferred |-> TRUE,
      sufficient_resources |-> TRUE,
      execution_steps |-> 3,
      client_a_tip |-> 6,
      client_b_tip |-> 8], [input_closed |-> TRUE,
      same_policy |-> TRUE,
      retain_required_state |-> FALSE,
      revisit_deferred |-> TRUE,
      sufficient_resources |-> TRUE,
      execution_steps |-> 3,
      client_a_tip |-> 6,
      client_b_tip |-> 8], [input_closed |-> TRUE,
      same_policy |-> TRUE,
      retain_required_state |-> TRUE,
      revisit_deferred |-> FALSE,
      sufficient_resources |-> TRUE,
      execution_steps |-> 3,
      client_a_tip |-> 6,
      client_b_tip |-> 8], [input_closed |-> TRUE,
      same_policy |-> TRUE,
      retain_required_state |-> TRUE,
      revisit_deferred |-> TRUE,
      sufficient_resources |-> FALSE,
      execution_steps |-> 3,
      client_a_tip |-> 6,
      client_b_tip |-> 8], [input_closed |-> TRUE,
      same_policy |-> TRUE,
      retain_required_state |-> TRUE,
      revisit_deferred |-> TRUE,
      sufficient_resources |-> TRUE,
      execution_steps |-> 3,
      client_a_tip |-> 9,
      client_b_tip |-> 9]
  >>

(*
  @type: (({ app_limit: Int, max_rewind: Int, override_depth: Int, pass_ms: Int, quiescence_ms: Int, quorum_epochs: Int, quorum_senders: Int, v1_policy: Bool }) => Bool);
*)
policyDepthBound(x_305) == x_305["override_depth"] <= x_305["max_rewind"]

(*
  @type: (({ app_limit: Int, max_rewind: Int, override_depth: Int, pass_ms: Int, quiescence_ms: Int, quorum_epochs: Int, quorum_senders: Int, v1_policy: Bool }) => Bool);
*)
policyExactV1(x_351) ==
  (((((x_351["max_rewind"] = 5 /\ x_351["app_limit"] = 5)
            /\ x_351["quiescence_ms"] = 1000)
          /\ x_351["pass_ms"] = 5000)
        /\ x_351["quorum_senders"] = 2)
      /\ x_351["quorum_epochs"] = 1)
    /\ x_351["override_depth"] = 1

(*
  @type: (({ fork_epoch: Int, pass_base: Int, required_state_epoch: Int, retained_anchor: Int }) => Bool);
*)
eligibilityWithinHorizon(x_378) == x_378["pass_base"] - x_378["fork_epoch"] <= 5

(*
  @type: (({ fork_epoch: Int, pass_base: Int, required_state_epoch: Int, retained_anchor: Int }) => Bool);
*)
eligibilityAnchorSatisfied(x_390) ==
  x_390["required_state_epoch"] >= x_390["retained_anchor"]

(*
  @type: (({ change_kind: Str, early_linear_choice: Bool, input_extends_deadline: Bool, last_relevant_input_ms: Int, later_epoch: Int, now_ms: Int, pass_base_before: Int, pass_start_ms: Int, resnapshot_choice: Bool, settled_choice: Bool, timer_restart_choice: Bool }) => Int);
*)
settleQuietElapsed(x_412) == x_412["now_ms"] - x_412["last_relevant_input_ms"]

(*
  @type: (({ change_kind: Str, early_linear_choice: Bool, input_extends_deadline: Bool, last_relevant_input_ms: Int, later_epoch: Int, now_ms: Int, pass_base_before: Int, pass_start_ms: Int, resnapshot_choice: Bool, settled_choice: Bool, timer_restart_choice: Bool }) => Int);
*)
settleDeadline(x_435) == x_435["pass_start_ms"] + 5000

(*
  @type: (({ change_kind: Str, early_linear_choice: Bool, input_extends_deadline: Bool, last_relevant_input_ms: Int, later_epoch: Int, now_ms: Int, pass_base_before: Int, pass_start_ms: Int, resnapshot_choice: Bool, settled_choice: Bool, timer_restart_choice: Bool }) => Bool);
*)
settleTimerRestarted(x_441) == FALSE

(*
  @type: (({ change_kind: Str, early_linear_choice: Bool, input_extends_deadline: Bool, last_relevant_input_ms: Int, later_epoch: Int, now_ms: Int, pass_base_before: Int, pass_start_ms: Int, resnapshot_choice: Bool, settled_choice: Bool, timer_restart_choice: Bool }) => Bool);
*)
settleBaseResnapshotted(x_447) == FALSE

(*
  @type: (({ change_kind: Str, early_linear_choice: Bool, input_extends_deadline: Bool, last_relevant_input_ms: Int, later_epoch: Int, now_ms: Int, pass_base_before: Int, pass_start_ms: Int, resnapshot_choice: Bool, settled_choice: Bool, timer_restart_choice: Bool }) => Bool);
*)
settleEarlyLinearApplied(x_453) == FALSE

(*
  @type: (({ change_kind: Str, early_linear_choice: Bool, input_extends_deadline: Bool, last_relevant_input_ms: Int, later_epoch: Int, now_ms: Int, pass_base_before: Int, pass_start_ms: Int, resnapshot_choice: Bool, settled_choice: Bool, timer_restart_choice: Bool }) => Int);
*)
settleBaseAfter(x_461) == x_461["pass_base_before"]

(*
  @type: (({ admit_attempt: Bool, advance_choice: Bool, cutoff_resolved: Bool, divergent_edge_before_cutoff: Bool, inbound_retained: Bool, lifecycle: Int, linear_commit: Bool, pass_phase: Str }) => Bool);
*)
admitRetained(x_491) == x_491["inbound_retained"]

(*
  @type: (({ admit_attempt: Bool, advance_choice: Bool, cutoff_resolved: Bool, divergent_edge_before_cutoff: Bool, inbound_retained: Bool, lifecycle: Int, linear_commit: Bool, pass_phase: Str }) => Bool);
*)
admitAdvanceAllowed(x_509) ==
  (x_509["linear_commit"] /\ x_509["cutoff_resolved"])
    /\ x_509["pass_phase"] = "resolving"

(*
  @type: (({ admits_new_input_choice: Bool, batch_immutable: Bool, phase: Str, resolution_complete: Bool, restarts_timer_choice: Bool, starts_next_pass: Bool, waits_for_fetch_choice: Bool, yields_locally: Bool }) => Bool);
*)
resolveWaits(x_548) == FALSE

(*
  @type: (({ admits_new_input_choice: Bool, batch_immutable: Bool, phase: Str, resolution_complete: Bool, restarts_timer_choice: Bool, starts_next_pass: Bool, waits_for_fetch_choice: Bool, yields_locally: Bool }) => Bool);
*)
resolveAdmits(x_554) == FALSE

(*
  @type: (({ admits_new_input_choice: Bool, batch_immutable: Bool, phase: Str, resolution_complete: Bool, restarts_timer_choice: Bool, starts_next_pass: Bool, waits_for_fetch_choice: Bool, yields_locally: Bool }) => Bool);
*)
resolveRestarts(x_560) == FALSE

(*
  @type: (({ admits_new_input_choice: Bool, batch_immutable: Bool, phase: Str, resolution_complete: Bool, restarts_timer_choice: Bool, starts_next_pass: Bool, waits_for_fetch_choice: Bool, yields_locally: Bool }) => Bool);
*)
resolveMayYield(x_574) ==
  x_574["phase"] = "resolving" /\ x_574["yields_locally"]

(*
  @type: (({ admits_new_input_choice: Bool, batch_immutable: Bool, phase: Str, resolution_complete: Bool, restarts_timer_choice: Bool, starts_next_pass: Bool, waits_for_fetch_choice: Bool, yields_locally: Bool }) => Bool);
*)
resolveNextPassAllowed(x_586) ==
  x_586["resolution_complete"] /\ x_586["batch_immutable"]

(*
  @type: (({ abandon_choice: Bool, apply_result_choice: Bool, batch_input_count: Int, batch_wholly_unapplied: Bool, discard_choice: Bool, later_admitted_count: Int, process_interrupted: Bool, resolve_subset_choice: Bool }) => Bool);
*)
abandonAllowed(x_613) ==
  (x_613["abandon_choice"] /\ x_613["process_interrupted"])
    /\ x_613["batch_wholly_unapplied"]

(*
  @type: (({ abandon_choice: Bool, apply_result_choice: Bool, batch_input_count: Int, batch_wholly_unapplied: Bool, discard_choice: Bool, later_admitted_count: Int, process_interrupted: Bool, resolve_subset_choice: Bool }) => Bool);
*)
abandonDiscarded(x_635) == FALSE

(*
  @type: (({ abandon_choice: Bool, apply_result_choice: Bool, batch_input_count: Int, batch_wholly_unapplied: Bool, discard_choice: Bool, later_admitted_count: Int, process_interrupted: Bool, resolve_subset_choice: Bool }) => Bool);
*)
abandonResolvedSubset(x_641) == FALSE

(*
  @type: (({ abandon_choice: Bool, apply_result_choice: Bool, batch_input_count: Int, batch_wholly_unapplied: Bool, discard_choice: Bool, later_admitted_count: Int, process_interrupted: Bool, resolve_subset_choice: Bool }) => Bool);
*)
abandonAppliedResult(x_647) == FALSE

(*
  @type: (({ attempt_kind: Str, changes_selected_result: Bool, difference_open: Bool, prior_selected: Int, proposed_selected: Int }) => Bool);
*)
tuningBlockedKind(x_663) ==
  x_663["attempt_kind"] = "timer_tuning"
    \/ x_663["attempt_kind"] = "pass_partitioning"

(*
  @type: (({ can_proceed: Bool, inbound_retained_input: Bool, intent_kind: Str, new_pass_before_attempt_choice: Bool, queued_inbound: Bool, queued_intent: Bool, settled_stable: Bool, starts_new_pass: Bool }) => Bool);
*)
prepareEligible(x_709) ==
  x_709["queued_intent"]
    /\ (x_709["intent_kind"] = "admin_authorized"
      \/ x_709["intent_kind"] = "same_account")

(*
  @type: (({ auth_mismatch: Bool, authorization_failure_choice: Bool, reject_choice: Bool }) => Bool);
*)
candidateAuthIsAuthorizationFailure(x_796) ==
  IF x_796["auth_mismatch"]
  THEN FALSE
  ELSE x_796["authorization_failure_choice"]

(*
  @type: (({ auth_mismatch: Bool, authorization_failure_choice: Bool, reject_choice: Bool }) => Bool);
*)
candidateCommitRejected(x_809) ==
  IF x_809["auth_mismatch"] THEN FALSE ELSE x_809["reject_choice"]

(*
  @type: (({ component_invariants_hold: Bool, create_choice: Bool }) => Bool);
*)
candidateEdgeCreated(x_821) ==
  x_821["create_choice"] /\ x_821["component_invariants_hold"]

(*
  @type: (({ build_choice: Bool, metadata_source: Str, transport_differs_from_authenticated: Bool }) => Bool);
*)
parentBuildAllowed(x_835) ==
  x_835["build_choice"] /\ x_835["metadata_source"] = "authenticated"

(*
  @type: (({ build_choice: Bool, metadata_source: Str, transport_differs_from_authenticated: Bool }) => Bool);
*)
parentUsedTransport(x_841) == FALSE

(*
  @type: (({ compare_choice: Bool, key_attempt: Bool, used_sources: Set(Str), uses_relay_metadata: Bool, uses_transport_source: Bool, uses_unauthenticated_sender: Bool }) => Bool);
*)
compareSourcesAllowed(x_855) ==
  x_855["used_sources"]
    \subseteq { "mls_valid_bytes",
      "retained_state",
      "decrypted_payload",
      "pinned_policy" }

(*
  @type: (({ compare_choice: Bool, key_attempt: Bool, used_sources: Set(Str), uses_relay_metadata: Bool, uses_transport_source: Bool, uses_unauthenticated_sender: Bool }) => Bool);
*)
compareSameEpochKeyAllowed(x_885) ==
  (~(x_885["uses_transport_source"]) /\ ~(x_885["uses_relay_metadata"]))
    /\ ~(x_885["uses_unauthenticated_sender"])

(*
  @type: (({ computed_canonical: Bool, computed_dispositions: Bool, computed_effects: Bool, computed_gates: Bool, expose_choice: Bool, interrupted: Bool, partially_applied: Bool }) => Bool);
*)
applyComputedAll(x_916) ==
  ((x_916["computed_canonical"] /\ x_916["computed_dispositions"])
      /\ x_916["computed_gates"])
    /\ x_916["computed_effects"]

(*
  @type: (({ attributed_commit: Int, change_kind: Str, channel_has_change: Bool, derived_from_selected_accepted_commit: Bool, emitted_choice: Bool }) => Bool);
*)
notificationKindAllowed(x_991) ==
  ((((x_991["change_kind"] = "epoch_advance"
            \/ x_991["change_kind"] = "member_addition")
          \/ x_991["change_kind"] = "member_removal")
        \/ x_991["change_kind"] = "app_component_change")
      \/ x_991["change_kind"] = "branch_recovery")
    \/ x_991["change_kind"] = "app_payload_invalidation"

(*
  @type: (() => Int);
*)
Stable == 0

(*
  @type: (() => Int);
*)
PendingPublish == 1

(*
  @type: (() => Int);
*)
Merging == 2

(*
  @type: (() => Int);
*)
Recovering == 3

VARIABLE
  (*
    @type: { abandon_events: Seq({ abandoned: Bool, all_inputs_readmitted: Bool, applied_any_result: Bool, discarded_any: Bool, input: { abandon_choice: Bool, apply_result_choice: Bool, batch_input_count: Int, batch_wholly_unapplied: Bool, discard_choice: Bool, later_admitted_count: Int, process_interrupted: Bool, resolve_subset_choice: Bool }, resolved_subset: Bool }), admit_events: Seq({ admitted: Bool, applied_after_cutoff: Bool, canonical_tip_advanced: Bool, input: { admit_attempt: Bool, advance_choice: Bool, cutoff_resolved: Bool, divergent_edge_before_cutoff: Bool, inbound_retained: Bool, lifecycle: Int, linear_commit: Bool, pass_phase: Str }, lifecycle_after: Int, retained: Bool }), apply_events: Seq({ computed_all: Bool, exposed: Bool, input: { computed_canonical: Bool, computed_dispositions: Bool, computed_effects: Bool, computed_gates: Bool, expose_choice: Bool, interrupted: Bool, partially_applied: Bool }, partially_exposed: Bool }), candidate_auth_events: Seq({ classified_as_authorization_failure: Bool, commit_rejected: Bool, input: { auth_mismatch: Bool, authorization_failure_choice: Bool, reject_choice: Bool } }), candidate_invariant_events: Seq({ candidate_created: Bool, input: { component_invariants_hold: Bool, create_choice: Bool } }), candidate_parent_events: Seq({ built: Bool, input: { build_choice: Bool, metadata_source: Str, transport_differs_from_authenticated: Bool }, used_transport_metadata: Bool }), compare_events: Seq({ comparison_accepted: Bool, input: { compare_choice: Bool, key_attempt: Bool, used_sources: Set(Str), uses_relay_metadata: Bool, uses_transport_source: Bool, uses_unauthenticated_sender: Bool }, key_accepted: Bool }), eligibility_events: Seq({ anchor_satisfied: Bool, input: { fork_epoch: Int, pass_base: Int, required_state_epoch: Int, retained_anchor: Int }, selected: Bool, within_horizon: Bool }), liveness_events: Seq({ client_a_after: Int, client_b_after: Int, equivalent_state: Bool, fair_execution_complete: Bool, input: { client_a_tip: Int, client_b_tip: Int, execution_steps: Int, input_closed: Bool, retain_required_state: Bool, revisit_deferred: Bool, same_policy: Bool, sufficient_resources: Bool } }), notification_events: Seq({ emitted: Bool, input: { attributed_commit: Int, change_kind: Str, channel_has_change: Bool, derived_from_selected_accepted_commit: Bool, emitted_choice: Bool }, valid_kind: Bool, well_formed: Bool }), policy_events: Seq({ accepted: Bool, depth_bound_holds: Bool, input: { app_limit: Int, max_rewind: Int, override_depth: Int, pass_ms: Int, quiescence_ms: Int, quorum_epochs: Int, quorum_senders: Int, v1_policy: Bool }, is_v1_exact: Bool }), prepare_events: Seq({ attempt_given: Bool, eligible_intent: Bool, inbound_retained_during_attempt: Bool, input: { can_proceed: Bool, inbound_retained_input: Bool, intent_kind: Str, new_pass_before_attempt_choice: Bool, queued_inbound: Bool, queued_intent: Bool, settled_stable: Bool, starts_new_pass: Bool }, new_pass_started_before_attempt: Bool, normal_publication_required: Bool, prepared: Bool, proceeds_when_blocked: Bool }), resolve_events: Seq({ admits_new_input: Bool, input: { admits_new_input_choice: Bool, batch_immutable: Bool, phase: Str, resolution_complete: Bool, restarts_timer_choice: Bool, starts_next_pass: Bool, waits_for_fetch_choice: Bool, yields_locally: Bool }, may_yield: Bool, next_pass_started: Bool, restarts_collection_timer: Bool, waits_for_fetch: Bool }), settle_events: Seq({ base_resnapshotted: Bool, deadline: Int, early_linear_applied: Bool, input: { change_kind: Str, early_linear_choice: Bool, input_extends_deadline: Bool, last_relevant_input_ms: Int, later_epoch: Int, now_ms: Int, pass_base_before: Int, pass_start_ms: Int, resnapshot_choice: Bool, settled_choice: Bool, timer_restart_choice: Bool }, pass_base_after: Int, quiet_elapsed_ms: Int, settled: Bool, timer_restarted: Bool }), settled_view_events: Seq({ derived_from_selected_accepted: Bool, exact: Bool, input: { derived_choice: Bool, losing_visible_choice: Bool, selected_notification_count: Int, settled: Bool, visible_count_choice: Int }, losing_change_visible: Bool, visible_count: Int }), supersede_events: Seq({ all_attributed_withdrawn: Bool, input: { attributed_notifications: Int, emit_invalidation_choice: Bool, name_superseded_choice: Bool, own_published_confirmed: Bool, previously_applied: Bool, superseded_commit_id: Int, withdraw_attributed_choice: Bool }, invalidation_emitted: Bool, invalidation_required: Bool, names_superseded: Bool, withdrawn_count: Int }), tuning_events: Seq({ input: { attempt_kind: Str, changes_selected_result: Bool, difference_open: Bool, prior_selected: Int, proposed_selected: Int }, permitted: Bool, selected_after: Int }) };
  *)
  s

(*
  @type: (({ attributed_commit: Int, change_kind: Str, channel_has_change: Bool, derived_from_selected_accepted_commit: Bool, emitted_choice: Bool }) => Bool);
*)
notificationEmitted(x_1010) ==
  ((x_1010["emitted_choice"] /\ x_1010["channel_has_change"])
      /\ x_1010["derived_from_selected_accepted_commit"])
    /\ notificationKindAllowed(x_1010)

(*
  @type: (({ attributed_notifications: Int, emit_invalidation_choice: Bool, name_superseded_choice: Bool, own_published_confirmed: Bool, previously_applied: Bool, superseded_commit_id: Int, withdraw_attributed_choice: Bool }) => Bool);
*)
supersedeInvalidationEmitted(x_1034) ==
  IF supersedeInvalidationRequired(x_1034)
  THEN TRUE
  ELSE x_1034["emit_invalidation_choice"]

(*
  @type: (({ attributed_notifications: Int, emit_invalidation_choice: Bool, name_superseded_choice: Bool, own_published_confirmed: Bool, previously_applied: Bool, superseded_commit_id: Int, withdraw_attributed_choice: Bool }) => Bool);
*)
supersedeNamesCommit(x_1046) ==
  IF supersedeInvalidationRequired(x_1046)
  THEN TRUE
  ELSE x_1046["name_superseded_choice"]

(*
  @type: (({ attributed_notifications: Int, emit_invalidation_choice: Bool, name_superseded_choice: Bool, own_published_confirmed: Bool, previously_applied: Bool, superseded_commit_id: Int, withdraw_attributed_choice: Bool }) => Bool);
*)
supersedeWithdrawsAll(x_1057) ==
  supersedeInvalidationRequired(x_1057) \/ x_1057["withdraw_attributed_choice"]

(*
  @type: (({ client_a_tip: Int, client_b_tip: Int, execution_steps: Int, input_closed: Bool, retain_required_state: Bool, revisit_deferred: Bool, same_policy: Bool, sufficient_resources: Bool }) => Int);
*)
livenessClientAAfter(x_1147) ==
  IF livenessConditions(x_1147) /\ livenessFairComplete(x_1147)
  THEN 9
  ELSE x_1147["client_a_tip"]

(*
  @type: (({ client_a_tip: Int, client_b_tip: Int, execution_steps: Int, input_closed: Bool, retain_required_state: Bool, revisit_deferred: Bool, same_policy: Bool, sufficient_resources: Bool }) => Int);
*)
livenessClientBAfter(x_1162) ==
  IF livenessConditions(x_1162) /\ livenessFairComplete(x_1162)
  THEN 9
  ELSE x_1162["client_b_tip"]

(*
  @type: (() => Seq({ admit_attempt: Bool, advance_choice: Bool, cutoff_resolved: Bool, divergent_edge_before_cutoff: Bool, inbound_retained: Bool, lifecycle: Int, linear_commit: Bool, pass_phase: Str }));
*)
AdmitChoices ==
  <<
    [lifecycle |-> Stable,
      inbound_retained |-> TRUE,
      admit_attempt |-> TRUE,
      linear_commit |-> TRUE,
      pass_phase |-> "syncing",
      cutoff_resolved |-> FALSE,
      advance_choice |-> TRUE,
      divergent_edge_before_cutoff |-> FALSE], [lifecycle |-> PendingPublish,
      inbound_retained |-> TRUE,
      admit_attempt |-> TRUE,
      linear_commit |-> TRUE,
      pass_phase |-> "syncing",
      cutoff_resolved |-> FALSE,
      advance_choice |-> FALSE,
      divergent_edge_before_cutoff |-> FALSE], [lifecycle |-> Merging,
      inbound_retained |-> TRUE,
      admit_attempt |-> TRUE,
      linear_commit |-> TRUE,
      pass_phase |-> "resolving",
      cutoff_resolved |-> FALSE,
      advance_choice |-> FALSE,
      divergent_edge_before_cutoff |-> FALSE], [lifecycle |-> Stable,
      inbound_retained |-> TRUE,
      admit_attempt |-> TRUE,
      linear_commit |-> TRUE,
      pass_phase |-> "resolving",
      cutoff_resolved |-> TRUE,
      advance_choice |-> TRUE,
      divergent_edge_before_cutoff |-> TRUE], [lifecycle |-> Recovering,
      inbound_retained |-> TRUE,
      admit_attempt |-> TRUE,
      linear_commit |-> TRUE,
      pass_phase |-> "resolving",
      cutoff_resolved |-> TRUE,
      advance_choice |-> TRUE,
      divergent_edge_before_cutoff |-> FALSE], [lifecycle |-> Stable,
      inbound_retained |-> FALSE,
      admit_attempt |-> FALSE,
      linear_commit |-> FALSE,
      pass_phase |-> "idle",
      cutoff_resolved |-> FALSE,
      advance_choice |-> FALSE,
      divergent_edge_before_cutoff |-> FALSE]
  >>

(*
  @type: (({ app_limit: Int, max_rewind: Int, override_depth: Int, pass_ms: Int, quiescence_ms: Int, quorum_epochs: Int, quorum_senders: Int, v1_policy: Bool }) => Bool);
*)
policyAccepted(x_364) ==
  IF x_364["v1_policy"] THEN policyExactV1(x_364) ELSE policyDepthBound(x_364)

(*
  @type: (({ fork_epoch: Int, pass_base: Int, required_state_epoch: Int, retained_anchor: Int }) => Bool);
*)
eligibilitySelectionAllowed(x_400) ==
  eligibilityWithinHorizon(x_400) /\ eligibilityAnchorSatisfied(x_400)

(*
  @type: (({ change_kind: Str, early_linear_choice: Bool, input_extends_deadline: Bool, last_relevant_input_ms: Int, later_epoch: Int, now_ms: Int, pass_base_before: Int, pass_start_ms: Int, resnapshot_choice: Bool, settled_choice: Bool, timer_restart_choice: Bool }) => Bool);
*)
settleAllowed(x_425) ==
  x_425["settled_choice"] /\ settleQuietElapsed(x_425) >= 1000

(*
  @type: (({ admit_attempt: Bool, advance_choice: Bool, cutoff_resolved: Bool, divergent_edge_before_cutoff: Bool, inbound_retained: Bool, lifecycle: Int, linear_commit: Bool, pass_phase: Str }) => Bool);
*)
admitAllowed(x_483) ==
  (x_483["admit_attempt"] /\ ~(x_483["lifecycle"] = PendingPublish))
    /\ ~(x_483["lifecycle"] = Merging)

(*
  @type: (({ admit_attempt: Bool, advance_choice: Bool, cutoff_resolved: Bool, divergent_edge_before_cutoff: Bool, inbound_retained: Bool, lifecycle: Int, linear_commit: Bool, pass_phase: Str }) => Bool);
*)
admitAdvanceApplied(x_520) ==
  x_520["advance_choice"] /\ admitAdvanceAllowed(x_520)

(*
  @type: (({ admits_new_input_choice: Bool, batch_immutable: Bool, phase: Str, resolution_complete: Bool, restarts_timer_choice: Bool, starts_next_pass: Bool, waits_for_fetch_choice: Bool, yields_locally: Bool }) => Bool);
*)
resolveNextPassStarted(x_597) ==
  x_597["starts_next_pass"] /\ resolveNextPassAllowed(x_597)

(*
  @type: (({ abandon_choice: Bool, apply_result_choice: Bool, batch_input_count: Int, batch_wholly_unapplied: Bool, discard_choice: Bool, later_admitted_count: Int, process_interrupted: Bool, resolve_subset_choice: Bool }) => Bool);
*)
abandonAllReadmitted(x_629) ==
  IF abandonAllowed(x_629)
  THEN x_629["later_admitted_count"] = x_629["batch_input_count"]
  ELSE TRUE

(*
  @type: (({ attempt_kind: Str, changes_selected_result: Bool, difference_open: Bool, prior_selected: Int, proposed_selected: Int }) => Bool);
*)
tuningPermitted(x_675) ==
  ~(x_675["difference_open"] /\ tuningBlockedKind(x_675))

(*
  @type: (({ can_proceed: Bool, inbound_retained_input: Bool, intent_kind: Str, new_pass_before_attempt_choice: Bool, queued_inbound: Bool, queued_intent: Bool, settled_stable: Bool, starts_new_pass: Bool }) => Bool);
*)
prepareAttemptGiven(x_724) ==
  (x_724["settled_stable"] /\ prepareEligible(x_724)) /\ x_724["queued_inbound"]

(*
  @type: (({ compare_choice: Bool, key_attempt: Bool, used_sources: Set(Str), uses_relay_metadata: Bool, uses_transport_source: Bool, uses_unauthenticated_sender: Bool }) => Bool);
*)
compareAccepted(x_866) ==
  x_866["compare_choice"] /\ compareSourcesAllowed(x_866)

(*
  @type: (({ compare_choice: Bool, key_attempt: Bool, used_sources: Set(Str), uses_relay_metadata: Bool, uses_transport_source: Bool, uses_unauthenticated_sender: Bool }) => Bool);
*)
compareKeyAccepted(x_896) ==
  x_896["key_attempt"] /\ compareSameEpochKeyAllowed(x_896)

(*
  @type: (({ computed_canonical: Bool, computed_dispositions: Bool, computed_effects: Bool, computed_gates: Bool, expose_choice: Bool, interrupted: Bool, partially_applied: Bool }) => Bool);
*)
applyExposureAllowed(x_936) ==
  (x_936["expose_choice"] /\ applyComputedAll(x_936))
    /\ ~(x_936["interrupted"] /\ x_936["partially_applied"])

(*
  @type: (() => Bool);
*)
init ==
  s
      = [policy_events |-> <<>>,
        eligibility_events |-> <<>>,
        settle_events |-> <<>>,
        admit_events |-> <<>>,
        resolve_events |-> <<>>,
        abandon_events |-> <<>>,
        tuning_events |-> <<>>,
        prepare_events |-> <<>>,
        candidate_auth_events |-> <<>>,
        candidate_invariant_events |-> <<>>,
        candidate_parent_events |-> <<>>,
        compare_events |-> <<>>,
        apply_events |-> <<>>,
        notification_events |-> <<>>,
        supersede_events |-> <<>>,
        settled_view_events |-> <<>>,
        liveness_events |-> <<>>]

(*
  @type: (({ auth_mismatch: Bool, authorization_failure_choice: Bool, reject_choice: Bool }) => Bool);
*)
attemptCandidateAuth(x_2761) ==
  LET (*
    @type: (() => { classified_as_authorization_failure: Bool, commit_rejected: Bool, input: { auth_mismatch: Bool, authorization_failure_choice: Bool, reject_choice: Bool } });
  *)
  ev ==
    [input |-> x_2761,
      classified_as_authorization_failure |->
        candidateAuthIsAuthorizationFailure(x_2761),
      commit_rejected |-> candidateCommitRejected(x_2761)]
  IN
  s'
      := [
        s EXCEPT
          !["candidate_auth_events"] = Append(s["candidate_auth_events"], (ev))
      ]

(*
  @type: (({ component_invariants_hold: Bool, create_choice: Bool }) => Bool);
*)
attemptCandidateInvariant(x_2786) ==
  LET (*
    @type: (() => { candidate_created: Bool, input: { component_invariants_hold: Bool, create_choice: Bool } });
  *)
  ev == [input |-> x_2786, candidate_created |-> candidateEdgeCreated(x_2786)]
  IN
  s'
      := [
        s EXCEPT
          !["candidate_invariant_events"] =
            Append(s["candidate_invariant_events"], (ev))
      ]

(*
  @type: (({ build_choice: Bool, metadata_source: Str, transport_differs_from_authenticated: Bool }) => Bool);
*)
attemptParentBuild(x_2814) ==
  LET (*
    @type: (() => { built: Bool, input: { build_choice: Bool, metadata_source: Str, transport_differs_from_authenticated: Bool }, used_transport_metadata: Bool });
  *)
  ev ==
    [input |-> x_2814,
      built |-> parentBuildAllowed(x_2814),
      used_transport_metadata |-> parentUsedTransport(x_2814)]
  IN
  s'
      := [
        s EXCEPT
          !["candidate_parent_events"] =
            Append(s["candidate_parent_events"], (ev))
      ]

(*
  @type: (({ derived_choice: Bool, losing_visible_choice: Bool, selected_notification_count: Int, settled: Bool, visible_count_choice: Int }) => Bool);
*)
attemptSettledView(x_3014) ==
  LET (*@type: (() => Bool); *) losing == settledViewLosingVisible(x_3014) IN
  LET (*@type: (() => Bool); *) derived == settledViewDerived(x_3014) IN
  LET (*@type: (() => Int); *) count == settledViewCount(x_3014) IN
  LET (*
    @type: (() => { derived_from_selected_accepted: Bool, exact: Bool, input: { derived_choice: Bool, losing_visible_choice: Bool, selected_notification_count: Int, settled: Bool, visible_count_choice: Int }, losing_change_visible: Bool, visible_count: Int });
  *)
  ev ==
    [input |-> x_3014,
      losing_change_visible |-> losing,
      derived_from_selected_accepted |-> derived,
      visible_count |-> count,
      exact |->
        (derived /\ ~losing) /\ count = x_3014["selected_notification_count"]]
  IN
  s'
      := [
        s EXCEPT
          !["settled_view_events"] = Append(s["settled_view_events"], (ev))
      ]

(*
  @type: (({ admit_attempt: Bool, advance_choice: Bool, cutoff_resolved: Bool, divergent_edge_before_cutoff: Bool, inbound_retained: Bool, lifecycle: Int, linear_commit: Bool, pass_phase: Str }) => Int);
*)
admitLifecycleAfter(x_542) ==
  IF (x_542["divergent_edge_before_cutoff"] /\ admitAllowed(x_542))
    /\ x_542["lifecycle"] = Stable
  THEN Recovering
  ELSE x_542["lifecycle"]

(*
  @type: (({ attempt_kind: Str, changes_selected_result: Bool, difference_open: Bool, prior_selected: Int, proposed_selected: Int }) => Int);
*)
tuningSelectedAfter(x_689) ==
  IF tuningPermitted(x_689)
  THEN x_689["proposed_selected"]
  ELSE x_689["prior_selected"]

(*
  @type: (({ can_proceed: Bool, inbound_retained_input: Bool, intent_kind: Str, new_pass_before_attempt_choice: Bool, queued_inbound: Bool, queued_intent: Bool, settled_stable: Bool, starts_new_pass: Bool }) => Bool);
*)
prepareInboundRetained(x_736) ==
  IF prepareAttemptGiven(x_736) THEN TRUE ELSE x_736["inbound_retained_input"]

(*
  @type: (({ can_proceed: Bool, inbound_retained_input: Bool, intent_kind: Str, new_pass_before_attempt_choice: Bool, queued_inbound: Bool, queued_intent: Bool, settled_stable: Bool, starts_new_pass: Bool }) => Bool);
*)
prepareNewPassBeforeAttempt(x_753) ==
  ((prepareAttemptGiven(x_753) /\ x_753["starts_new_pass"])
      /\ x_753["new_pass_before_attempt_choice"])
    /\ FALSE

(*
  @type: (({ can_proceed: Bool, inbound_retained_input: Bool, intent_kind: Str, new_pass_before_attempt_choice: Bool, queued_inbound: Bool, queued_intent: Bool, settled_stable: Bool, starts_new_pass: Bool }) => Bool);
*)
preparePrepared(x_764) == prepareAttemptGiven(x_764) /\ x_764["can_proceed"]

(*
  @type: (({ can_proceed: Bool, inbound_retained_input: Bool, intent_kind: Str, new_pass_before_attempt_choice: Bool, queued_inbound: Bool, queued_intent: Bool, settled_stable: Bool, starts_new_pass: Bool }) => Bool);
*)
prepareProceedsWhenBlocked(x_776) ==
  prepareAttemptGiven(x_776) /\ ~(x_776["can_proceed"])

(*
  @type: (({ computed_canonical: Bool, computed_dispositions: Bool, computed_effects: Bool, computed_gates: Bool, expose_choice: Bool, interrupted: Bool, partially_applied: Bool }) => Bool);
*)
applyPartiallyExposed(x_951) ==
  (applyExposureAllowed(x_951) /\ x_951["interrupted"])
    /\ x_951["partially_applied"]

(*
  @type: (({ app_limit: Int, max_rewind: Int, override_depth: Int, pass_ms: Int, quiescence_ms: Int, quorum_epochs: Int, quorum_senders: Int, v1_policy: Bool }) => Bool);
*)
attemptPolicy(x_2472) ==
  LET (*
    @type: (() => { accepted: Bool, depth_bound_holds: Bool, input: { app_limit: Int, max_rewind: Int, override_depth: Int, pass_ms: Int, quiescence_ms: Int, quorum_epochs: Int, quorum_senders: Int, v1_policy: Bool }, is_v1_exact: Bool });
  *)
  ev ==
    [input |-> x_2472,
      accepted |-> policyAccepted(x_2472),
      depth_bound_holds |-> policyDepthBound(x_2472),
      is_v1_exact |-> policyExactV1(x_2472)]
  IN
  s' := [ s EXCEPT !["policy_events"] = Append(s["policy_events"], (ev)) ]

(*
  @type: (({ fork_epoch: Int, pass_base: Int, required_state_epoch: Int, retained_anchor: Int }) => Bool);
*)
attemptEligibility(x_2503) ==
  LET (*
    @type: (() => { anchor_satisfied: Bool, input: { fork_epoch: Int, pass_base: Int, required_state_epoch: Int, retained_anchor: Int }, selected: Bool, within_horizon: Bool });
  *)
  ev ==
    [input |-> x_2503,
      selected |-> eligibilitySelectionAllowed(x_2503),
      within_horizon |-> eligibilityWithinHorizon(x_2503),
      anchor_satisfied |-> eligibilityAnchorSatisfied(x_2503)]
  IN
  s'
      := [
        s EXCEPT
          !["eligibility_events"] = Append(s["eligibility_events"], (ev))
      ]

(*
  @type: (({ change_kind: Str, early_linear_choice: Bool, input_extends_deadline: Bool, last_relevant_input_ms: Int, later_epoch: Int, now_ms: Int, pass_base_before: Int, pass_start_ms: Int, resnapshot_choice: Bool, settled_choice: Bool, timer_restart_choice: Bool }) => Bool);
*)
attemptSettle(x_2546) ==
  LET (*
    @type: (() => { base_resnapshotted: Bool, deadline: Int, early_linear_applied: Bool, input: { change_kind: Str, early_linear_choice: Bool, input_extends_deadline: Bool, last_relevant_input_ms: Int, later_epoch: Int, now_ms: Int, pass_base_before: Int, pass_start_ms: Int, resnapshot_choice: Bool, settled_choice: Bool, timer_restart_choice: Bool }, pass_base_after: Int, quiet_elapsed_ms: Int, settled: Bool, timer_restarted: Bool });
  *)
  ev ==
    [input |-> x_2546,
      quiet_elapsed_ms |-> settleQuietElapsed(x_2546),
      settled |-> settleAllowed(x_2546),
      deadline |-> settleDeadline(x_2546),
      timer_restarted |-> settleTimerRestarted(x_2546),
      base_resnapshotted |-> settleBaseResnapshotted(x_2546),
      early_linear_applied |-> settleEarlyLinearApplied(x_2546),
      pass_base_after |-> settleBaseAfter(x_2546)]
  IN
  s' := [ s EXCEPT !["settle_events"] = Append(s["settle_events"], (ev)) ]

(*
  @type: (({ admits_new_input_choice: Bool, batch_immutable: Bool, phase: Str, resolution_complete: Bool, restarts_timer_choice: Bool, starts_next_pass: Bool, waits_for_fetch_choice: Bool, yields_locally: Bool }) => Bool);
*)
attemptResolve(x_2622) ==
  LET (*
    @type: (() => { admits_new_input: Bool, input: { admits_new_input_choice: Bool, batch_immutable: Bool, phase: Str, resolution_complete: Bool, restarts_timer_choice: Bool, starts_next_pass: Bool, waits_for_fetch_choice: Bool, yields_locally: Bool }, may_yield: Bool, next_pass_started: Bool, restarts_collection_timer: Bool, waits_for_fetch: Bool });
  *)
  ev ==
    [input |-> x_2622,
      waits_for_fetch |-> resolveWaits(x_2622),
      admits_new_input |-> resolveAdmits(x_2622),
      restarts_collection_timer |-> resolveRestarts(x_2622),
      may_yield |-> resolveMayYield(x_2622),
      next_pass_started |-> resolveNextPassStarted(x_2622)]
  IN
  s' := [ s EXCEPT !["resolve_events"] = Append(s["resolve_events"], (ev)) ]

(*
  @type: (({ abandon_choice: Bool, apply_result_choice: Bool, batch_input_count: Int, batch_wholly_unapplied: Bool, discard_choice: Bool, later_admitted_count: Int, process_interrupted: Bool, resolve_subset_choice: Bool }) => Bool);
*)
attemptAbandon(x_2659) ==
  LET (*
    @type: (() => { abandoned: Bool, all_inputs_readmitted: Bool, applied_any_result: Bool, discarded_any: Bool, input: { abandon_choice: Bool, apply_result_choice: Bool, batch_input_count: Int, batch_wholly_unapplied: Bool, discard_choice: Bool, later_admitted_count: Int, process_interrupted: Bool, resolve_subset_choice: Bool }, resolved_subset: Bool });
  *)
  ev ==
    [input |-> x_2659,
      abandoned |-> abandonAllowed(x_2659),
      all_inputs_readmitted |-> abandonAllReadmitted(x_2659),
      discarded_any |-> abandonDiscarded(x_2659),
      resolved_subset |-> abandonResolvedSubset(x_2659),
      applied_any_result |-> abandonAppliedResult(x_2659)]
  IN
  s' := [ s EXCEPT !["abandon_events"] = Append(s["abandon_events"], (ev)) ]

(*
  @type: (({ compare_choice: Bool, key_attempt: Bool, used_sources: Set(Str), uses_relay_metadata: Bool, uses_transport_source: Bool, uses_unauthenticated_sender: Bool }) => Bool);
*)
attemptCompare(x_2842) ==
  LET (*
    @type: (() => { comparison_accepted: Bool, input: { compare_choice: Bool, key_attempt: Bool, used_sources: Set(Str), uses_relay_metadata: Bool, uses_transport_source: Bool, uses_unauthenticated_sender: Bool }, key_accepted: Bool });
  *)
  ev ==
    [input |-> x_2842,
      comparison_accepted |-> compareAccepted(x_2842),
      key_accepted |-> compareKeyAccepted(x_2842)]
  IN
  s' := [ s EXCEPT !["compare_events"] = Append(s["compare_events"], (ev)) ]

(*
  @type: (({ attributed_commit: Int, change_kind: Str, channel_has_change: Bool, derived_from_selected_accepted_commit: Bool, emitted_choice: Bool }) => Bool);
*)
attemptNotification(x_2910) ==
  LET (*
    @type: (() => { emitted: Bool, input: { attributed_commit: Int, change_kind: Str, channel_has_change: Bool, derived_from_selected_accepted_commit: Bool, emitted_choice: Bool }, valid_kind: Bool, well_formed: Bool });
  *)
  ev ==
    [input |-> x_2910,
      emitted |-> notificationEmitted(x_2910),
      valid_kind |-> notificationKindAllowed(x_2910),
      well_formed |->
        notificationEmitted(x_2910) /\ notificationKindAllowed(x_2910)]
  IN
  s'
      := [
        s EXCEPT
          !["notification_events"] = Append(s["notification_events"], (ev))
      ]

(*
  @type: (({ attributed_notifications: Int, emit_invalidation_choice: Bool, name_superseded_choice: Bool, own_published_confirmed: Bool, previously_applied: Bool, superseded_commit_id: Int, withdraw_attributed_choice: Bool }) => Bool);
*)
attemptSupersede(x_2963) ==
  LET (*@type: (() => Bool); *) req == supersedeInvalidationRequired(x_2963) IN
  LET (*@type: (() => Bool); *) emit == supersedeInvalidationEmitted(x_2963) IN
  LET (*@type: (() => Bool); *) names == supersedeNamesCommit(x_2963) IN
  LET (*@type: (() => Bool); *) withdrawAll == supersedeWithdrawsAll(x_2963) IN
  LET (*
    @type: (() => { all_attributed_withdrawn: Bool, input: { attributed_notifications: Int, emit_invalidation_choice: Bool, name_superseded_choice: Bool, own_published_confirmed: Bool, previously_applied: Bool, superseded_commit_id: Int, withdraw_attributed_choice: Bool }, invalidation_emitted: Bool, invalidation_required: Bool, names_superseded: Bool, withdrawn_count: Int });
  *)
  ev ==
    [input |-> x_2963,
      invalidation_required |-> req,
      invalidation_emitted |-> emit,
      names_superseded |-> names,
      withdrawn_count |->
        IF withdrawAll THEN x_2963["attributed_notifications"] ELSE 0,
      all_attributed_withdrawn |-> withdrawAll]
  IN
  s' := [ s EXCEPT !["supersede_events"] = Append(s["supersede_events"], (ev)) ]

(*
  @type: (({ client_a_tip: Int, client_b_tip: Int, execution_steps: Int, input_closed: Bool, retain_required_state: Bool, revisit_deferred: Bool, same_policy: Bool, sufficient_resources: Bool }) => Bool);
*)
attemptLiveness(x_3055) ==
  LET (*@type: (() => Int); *) a == livenessClientAAfter(x_3055) IN
  LET (*@type: (() => Int); *) b == livenessClientBAfter(x_3055) IN
  LET (*
    @type: (() => { client_a_after: Int, client_b_after: Int, equivalent_state: Bool, fair_execution_complete: Bool, input: { client_a_tip: Int, client_b_tip: Int, execution_steps: Int, input_closed: Bool, retain_required_state: Bool, revisit_deferred: Bool, same_policy: Bool, sufficient_resources: Bool } });
  *)
  ev ==
    [input |-> x_3055,
      fair_execution_complete |-> livenessFairComplete(x_3055),
      client_a_after |-> a,
      client_b_after |-> b,
      equivalent_state |-> a = b]
  IN
  s' := [ s EXCEPT !["liveness_events"] = Append(s["liveness_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomCandidateAuth ==
  \E i \in 0 .. Len((CandidateAuthChoices)) - 1:
    attemptCandidateAuth((CandidateAuthChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomCandidateInvariant ==
  \E i \in 0 .. Len((CandidateInvariantChoices)) - 1:
    attemptCandidateInvariant((CandidateInvariantChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomParentBuild ==
  \E i \in 0 .. Len((ParentBuildChoices)) - 1:
    attemptParentBuild((ParentBuildChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSettledView ==
  \E i \in 0 .. Len((SettledViewChoices)) - 1:
    attemptSettledView((SettledViewChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ can_proceed: Bool, inbound_retained_input: Bool, intent_kind: Str, new_pass_before_attempt_choice: Bool, queued_inbound: Bool, queued_intent: Bool, settled_stable: Bool, starts_new_pass: Bool }) => Bool);
*)
prepareNormalPublication(x_783) == preparePrepared(x_783)

(*
  @type: (({ admit_attempt: Bool, advance_choice: Bool, cutoff_resolved: Bool, divergent_edge_before_cutoff: Bool, inbound_retained: Bool, lifecycle: Int, linear_commit: Bool, pass_phase: Str }) => Bool);
*)
attemptAdmit(x_2585) ==
  LET (*@type: (() => Bool); *) adv == admitAdvanceApplied(x_2585) IN
  LET (*
    @type: (() => { admitted: Bool, applied_after_cutoff: Bool, canonical_tip_advanced: Bool, input: { admit_attempt: Bool, advance_choice: Bool, cutoff_resolved: Bool, divergent_edge_before_cutoff: Bool, inbound_retained: Bool, lifecycle: Int, linear_commit: Bool, pass_phase: Str }, lifecycle_after: Int, retained: Bool });
  *)
  ev ==
    [input |-> x_2585,
      retained |-> admitRetained(x_2585),
      admitted |-> admitAllowed(x_2585),
      canonical_tip_advanced |-> adv,
      applied_after_cutoff |-> adv,
      lifecycle_after |-> admitLifecycleAfter(x_2585)]
  IN
  s' := [ s EXCEPT !["admit_events"] = Append(s["admit_events"], (ev)) ]

(*
  @type: (({ attempt_kind: Str, changes_selected_result: Bool, difference_open: Bool, prior_selected: Int, proposed_selected: Int }) => Bool);
*)
attemptTuning(x_2687) ==
  LET (*
    @type: (() => { input: { attempt_kind: Str, changes_selected_result: Bool, difference_open: Bool, prior_selected: Int, proposed_selected: Int }, permitted: Bool, selected_after: Int });
  *)
  ev ==
    [input |-> x_2687,
      permitted |-> tuningPermitted(x_2687),
      selected_after |-> tuningSelectedAfter(x_2687)]
  IN
  s' := [ s EXCEPT !["tuning_events"] = Append(s["tuning_events"], (ev)) ]

(*
  @type: (({ computed_canonical: Bool, computed_dispositions: Bool, computed_effects: Bool, computed_gates: Bool, expose_choice: Bool, interrupted: Bool, partially_applied: Bool }) => Bool);
*)
attemptApply(x_2876) ==
  LET (*@type: (() => Bool); *) exposed == applyExposureAllowed(x_2876) IN
  LET (*
    @type: (() => { computed_all: Bool, exposed: Bool, input: { computed_canonical: Bool, computed_dispositions: Bool, computed_effects: Bool, computed_gates: Bool, expose_choice: Bool, interrupted: Bool, partially_applied: Bool }, partially_exposed: Bool });
  *)
  ev ==
    [input |-> x_2876,
      computed_all |-> applyComputedAll(x_2876),
      exposed |-> exposed,
      partially_exposed |-> applyPartiallyExposed(x_2876)]
  IN
  s' := [ s EXCEPT !["apply_events"] = Append(s["apply_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomPolicy ==
  \E i \in 0 .. Len((PolicyChoices)) - 1:
    attemptPolicy((PolicyChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomEligibility ==
  \E i \in 0 .. Len((EligibilityChoices)) - 1:
    attemptEligibility((EligibilityChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSettle ==
  \E i \in 0 .. Len((SettleChoices)) - 1:
    attemptSettle((SettleChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomResolve ==
  \E i \in 0 .. Len((ResolveChoices)) - 1:
    attemptResolve((ResolveChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomAbandon ==
  \E i \in 0 .. Len((AbandonChoices)) - 1:
    attemptAbandon((AbandonChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomCompare ==
  \E i \in 0 .. Len((CompareChoices)) - 1:
    attemptCompare((CompareChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomNotification ==
  \E i \in 0 .. Len((NotificationChoices)) - 1:
    attemptNotification((NotificationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSupersede ==
  \E i \in 0 .. Len((SupersedeChoices)) - 1:
    attemptSupersede((SupersedeChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomLiveness ==
  \E i \in 0 .. Len((LivenessChoices)) - 1:
    attemptLiveness((LivenessChoices)[(i + 1)])

(*
  @type: (({ can_proceed: Bool, inbound_retained_input: Bool, intent_kind: Str, new_pass_before_attempt_choice: Bool, queued_inbound: Bool, queued_intent: Bool, settled_stable: Bool, starts_new_pass: Bool }) => Bool);
*)
attemptPrepare(x_2733) ==
  LET (*@type: (() => Bool); *) attempt == prepareAttemptGiven(x_2733) IN
  LET (*
    @type: (() => { attempt_given: Bool, eligible_intent: Bool, inbound_retained_during_attempt: Bool, input: { can_proceed: Bool, inbound_retained_input: Bool, intent_kind: Str, new_pass_before_attempt_choice: Bool, queued_inbound: Bool, queued_intent: Bool, settled_stable: Bool, starts_new_pass: Bool }, new_pass_started_before_attempt: Bool, normal_publication_required: Bool, prepared: Bool, proceeds_when_blocked: Bool });
  *)
  ev ==
    [input |-> x_2733,
      eligible_intent |-> prepareEligible(x_2733),
      attempt_given |-> attempt,
      inbound_retained_during_attempt |-> prepareInboundRetained(x_2733),
      new_pass_started_before_attempt |-> prepareNewPassBeforeAttempt(x_2733),
      prepared |-> preparePrepared(x_2733),
      proceeds_when_blocked |-> prepareProceedsWhenBlocked(x_2733),
      normal_publication_required |-> prepareNormalPublication(x_2733)]
  IN
  s' := [ s EXCEPT !["prepare_events"] = Append(s["prepare_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomAdmit ==
  \E i \in 0 .. Len((AdmitChoices)) - 1: attemptAdmit((AdmitChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomTuning ==
  \E i \in 0 .. Len((TuningChoices)) - 1:
    attemptTuning((TuningChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomApply ==
  \E i \in 0 .. Len((ApplyChoices)) - 1: attemptApply((ApplyChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomPrepare ==
  \E i \in 0 .. Len((PrepareChoices)) - 1:
    attemptPrepare((PrepareChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomPolicy
    \/ randomEligibility
    \/ randomSettle
    \/ randomAdmit
    \/ randomResolve
    \/ randomAbandon
    \/ randomTuning
    \/ randomPrepare
    \/ randomCandidateAuth
    \/ randomCandidateInvariant
    \/ randomParentBuild
    \/ randomCompare
    \/ randomApply
    \/ randomNotification
    \/ randomSupersede
    \/ randomSettledView
    \/ randomLiveness

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
