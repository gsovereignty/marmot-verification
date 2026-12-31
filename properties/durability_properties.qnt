// Durability/restart properties: recoverable facts, restart equivalence and
// convergence, blocking on unrecoverable facts, publish interruption boundaries,
// convergence interruption boundaries, observer-atomic transitions, missing/
// corrupt material handling, derived recovery, application-effect identity and
// re-emission after restart.
// Upstream: protocol-core/durability.md. Expected behaviour is re-expressed
// independently over recorded events; properties never call model decision helpers.
module durability_properties {
  import durability.* from "../protocol/durability"

  pure def dpBranchConsistent(x: BranchInput): bool =
    x.canonical_side == x.dispositions_side and
      x.canonical_side == x.gates_side and
      x.canonical_side == x.effects_side

  pure def dpSelectLossCondition(x: SelectLossInput): bool =
    (x.admitted_input_missing or x.candidate_parent_missing or x.dependency_missing) and
      x.affects_selection

  pure def dpAtomicComplete(x: AtomicInput): bool =
    x.parts_applied == 0 or x.parts_applied == x.parts_total

  pure def dpUnrecoverableCondition(x: UnrecoverableInput): bool =
    x.external_acceptance_cannot_be_excluded and
      x.obligation_or_state_permanently_missing and
      not(x.verified_repair_available)

  pure def dpUnrecoverableMissing(x: MissingInput): bool =
    (x.canonical_missing_permanent or x.maybe_published_transition or
      x.selection_relevant_missing) and not(x.verified_repair_path)

  pure def dpDerivedOnlyReconstructible(x: DerivedLossInput): bool =
    x.only_derived_lost and x.canonical_intact and
      x.admitted_inputs_intact and x.reconstructible_exactly

  // P-DUR-FACTS-01 (durability.md L23-L24, L50-L51): retain or reconstruct every
  // fact still needed to continue, and release facts no longer needed.
  val P_DUR_FACTS_01 = s.fact_events.indices().forall(i => {
    val e = s.fact_events[i]
    val x = e.input
    and {
      e.released == (x.release_requested and not(x.needed_by_future)),
      e.retained_after == (x.retained_or_reconstructible and not(e.released)),
      e.continuation_allowed == (not(x.needed_by_future) or x.retained_or_reconstructible),
      x.needed_by_future implies (not(e.released) and e.retained_after == x.retained_or_reconstructible),
      (not(x.needed_by_future) and x.release_requested) implies (e.released and not(e.retained_after)),
      (not(x.needed_by_future) and not(x.release_requested)) implies e.continuation_allowed
    }
  })
  val NV_P_DUR_FACTS_01 = s.fact_events.indices().exists(i => {
    val e = s.fact_events[i]
    val x = e.input
    x.needed_by_future and x.retained_or_reconstructible and x.release_requested and
      not(e.released) and e.retained_after and e.continuation_allowed
  })

  // P-DUR-PREPUBLISH-01 (L90-L91): before external publish, obligation, prior
  // state, and pending state must all be recoverable.
  val P_DUR_PREPUBLISH_01 = s.prepublish_events.indices().forall(i => {
    val e = s.prepublish_events[i]
    val x = e.input
    e.permitted == (x.obligation_recoverable and x.prior_state_recoverable and
      x.pending_state_recoverable)
  })
  val NV_P_DUR_PREPUBLISH_01 = s.prepublish_events.indices().exists(i => {
    val e = s.prepublish_events[i]
    val x = e.input
    e.permitted and x.obligation_recoverable and x.prior_state_recoverable and
      x.pending_state_recoverable
  })

  // P-DUR-RESTART-01 (L56-L58): restart does not change the canonical protocol
  // state projection, input disposition, local gate, unresolved outbound work,
  // or application effect presence.
  val P_DUR_RESTART_01 = s.restart_events.indices().forall(i => {
    val e = s.restart_events[i]
    and {
      e.projection_after.canonical == e.projection_before.canonical,
      e.projection_after.disposition == e.projection_before.disposition,
      e.projection_after.gate == e.projection_before.gate,
      e.projection_after.outbound_resolved == e.projection_before.outbound_resolved,
      e.projection_after.effect_present == e.projection_before.effect_present
    }
  })
  val NV_P_DUR_RESTART_01 = s.restart_events.indices().exists(i => {
    val e = s.restart_events[i]
    e.projection_after.effect_present and
      e.projection_after.canonical == e.projection_before.canonical and
      e.projection_after.disposition == e.projection_before.disposition and
      e.projection_after.gate == e.projection_before.gate and
      e.projection_after.outbound_resolved == e.projection_before.outbound_resolved
  })

  // P-DUR-CONVERGENCE-01 (L60-L65): with the same retained inputs and closed
  // input, restart reaches the same canonical projection and dispositions;
  // timer/pass/order/device-speed differences may delay or change intermediate
  // passes but not the eventual closed-input result.
  val P_DUR_CONVERGENCE_01 = s.restart_events.indices().forall(i => {
    val e = s.restart_events[i]
    val x = e.input
    val sameResult =
      x.uninterrupted_projection == x.restarted_projection and
        x.uninterrupted_disposition == x.restarted_disposition
    and {
      e.convergence_ok == (not(x.retained_inputs_same and x.input_closed) or sameResult),
      (x.retained_inputs_same and x.input_closed) implies (e.convergence_ok == sameResult),
      (not(x.retained_inputs_same) or not(x.input_closed)) implies e.convergence_ok
    }
  })
  val NV_P_DUR_CONVERGENCE_01 = s.restart_events.indices().exists(i => {
    val e = s.restart_events[i]
    val x = e.input
    e.convergence_ok and x.retained_inputs_same and x.input_closed and
      (x.timers_changed or x.pass_partition_changed or x.work_order_changed or
        x.device_speed_changed) and
      x.uninterrupted_projection == x.restarted_projection and
      x.uninterrupted_disposition == x.restarted_disposition
  })

  // P-DUR-BLOCK-01 (L67-L68): an unreconstructible required fact keeps the
  // affected transition unapplied and outbound work blocked.
  val P_DUR_BLOCK_01 = s.restart_events.indices().forall(i => {
    val e = s.restart_events[i]
    val x = e.input
    e.blocking_ok == (x.required_fact_reconstructible or
      (x.transition_unapplied and x.outbound_blocked))
  })
  val NV_P_DUR_BLOCK_01 = s.restart_events.indices().exists(i => {
    val e = s.restart_events[i]
    val x = e.input
    e.blocking_ok and not(x.required_fact_reconstructible) and
      x.transition_unapplied and x.outbound_blocked
  })

  // P-DUR-PREPARED-01 (L76-L77): with no possible external publish, canonical
  // state is prior, abandon/retry exact are permitted, exposing pending
  // canonical state and new commits are forbidden.
  val P_DUR_PREPARED_01 = s.prepared_events.indices().forall(i => {
    val e = s.prepared_events[i]
    val x = e.input
    val allowedChoice = x.choice == "abandon" or x.choice == "retry_exact"
    and {
      e.permitted == (not(x.possible_external_publish) and allowedChoice and
        not(x.exposes_pending_canonical)),
      not(e.pending_exposed),
      (x.choice == "expose_pending" or x.choice == "new_commit") implies not(e.permitted),
      (e.permitted and x.choice == "abandon") implies e.lifecycle_after == 0,
      (e.permitted and x.choice == "retry_exact") implies e.lifecycle_after == 1,
      x.possible_external_publish implies not(e.permitted)
    }
  })
  val NV_P_DUR_PREPARED_01 = s.prepared_events.indices().exists(i => {
    val e = s.prepared_events[i]
    val x = e.input
    e.permitted and x.choice == "abandon" and not(x.exposes_pending_canonical) and
      not(e.pending_exposed) and e.lifecycle_after == 0
  })

  // P-DUR-UNCERTAIN-01 (L79-L82): possible external acceptance with unavailable
  // acknowledgement remains PendingPublish, may stay pending or republish
  // byte-identical, and must not assume success/failure or replace the
  // uncertain obligation with newly generated Commit bytes.
  val P_DUR_UNCERTAIN_01 = s.uncertain_events.indices().forall(i => {
    val e = s.uncertain_events[i]
    val x = e.input
    val uncertain = x.external_acceptance_possible and not(x.acknowledgement_available)
    and {
      uncertain implies (e.permitted == (x.choice == "stay_pending" or x.choice == "republish_identical")),
      uncertain implies e.remains_pending,
      uncertain implies e.lifecycle_after == 1,
      uncertain implies not(e.assumes_success or e.assumes_failure or e.replaced_with_new_commit),
      (uncertain and x.choice == "republish_identical") implies
        (e.permitted and e.same_obligation_republished and e.remains_pending),
      (uncertain and x.choice == "stay_pending") implies (e.permitted and e.remains_pending),
      (uncertain and x.choice == "assume_success") implies not(e.assumes_success),
      (uncertain and x.choice == "assume_failure") implies not(e.assumes_failure),
      (uncertain and x.choice == "replace_new_commit") implies
        (not(e.permitted) and not(e.replaced_with_new_commit)),
      not(uncertain) implies (not(e.remains_pending) and e.lifecycle_after == 0)
    }
  })
  val NV_P_DUR_UNCERTAIN_01 = s.uncertain_events.indices().exists(i => {
    val e = s.uncertain_events[i]
    val x = e.input
    x.external_acceptance_possible and not(x.acknowledgement_available) and
      x.choice == "republish_identical" and e.permitted and e.remains_pending and
      e.same_obligation_republished and e.lifecycle_after == 1 and
      not(e.assumes_success) and not(e.assumes_failure)
  })

  // P-DUR-CONFIRMED-01 (L84-L85): confirmed publication with incomplete apply
  // resumes Merging or deterministically replays once; no replacement Commit or
  // partially advanced canonical state.
  val P_DUR_CONFIRMED_01 = s.confirmed_events.indices().forall(i => {
    val e = s.confirmed_events[i]
    val x = e.input
    val incomplete = x.publication_confirmed and x.apply_incomplete
    and {
      incomplete implies (e.permitted == (x.choice == "resume_merging" or x.choice == "replay_deterministic")),
      incomplete implies not(e.generated_replacement or e.exposed_partial),
      (incomplete and x.choice == "generate_replacement") implies not(e.permitted),
      (incomplete and x.choice == "expose_partial") implies not(e.permitted),
      (incomplete and x.choice == "resume_merging") implies
        (e.permitted and e.lifecycle_after == 2 and e.applied_once),
      (incomplete and x.choice == "replay_deterministic") implies
        (e.permitted and e.applied_once),
      not(incomplete) implies e.permitted
    }
  })
  val NV_P_DUR_CONFIRMED_01 = s.confirmed_events.indices().exists(i => {
    val e = s.confirmed_events[i]
    val x = e.input
    x.publication_confirmed and x.apply_incomplete and x.choice == "resume_merging" and
      e.permitted and e.lifecycle_after == 2 and e.applied_once and
      not(e.generated_replacement) and not(e.exposed_partial)
  })

  // P-DUR-DERIVED-01 (L87-L88): complete apply with incomplete derived work
  // reconstructs only; it does not reapply the Commit or reopen PendingPublish.
  val P_DUR_DERIVED_01 = s.derived_events.indices().forall(i => {
    val e = s.derived_events[i]
    val x = e.input
    val complete = x.apply_complete and x.derived_incomplete
    and {
      complete implies (e.permitted == (x.choice == "reconstruct")),
      complete implies (e.permitted implies e.reconstructed_derived),
      complete implies not(e.reapplied_commit or e.reopened_pending),
      complete implies e.lifecycle_after == 0,
      not(complete) implies e.permitted,
      e.reconstructed_derived implies (e.permitted and x.choice == "reconstruct")
    }
  })
  val NV_P_DUR_DERIVED_01 = s.derived_events.indices().exists(i => {
    val e = s.derived_events[i]
    val x = e.input
    x.apply_complete and x.derived_incomplete and x.choice == "reconstruct" and
      e.permitted and e.reconstructed_derived and e.lifecycle_after == 0 and
      not(e.reapplied_commit) and not(e.reopened_pending)
  })

  // P-DUR-UNRECOVERABLE-01 (L95-L97): when external acceptance cannot be
  // excluded, the obligation/state is permanently missing, and no verified
  // repair exists, the client enters Unrecoverable and must not discard the
  // uncertainty, prepare a new change, or select the local branch.
  val P_DUR_UNRECOVERABLE_01 = s.unrecoverable_events.indices().forall(i => {
    val e = s.unrecoverable_events[i]
    val x = e.input
    val cond = dpUnrecoverableCondition(x)
    and {
      cond implies (e.permitted == (x.choice == "enter_unrecoverable")),
      cond implies not(e.discarded_uncertainty or e.prepared_new_change or
        e.selected_local_branch),
      (cond and x.choice == "enter_unrecoverable") implies
        (e.permitted and e.enters_unrecoverable),
      not(cond) implies e.permitted
    }
  })
  val NV_P_DUR_UNRECOVERABLE_01 = s.unrecoverable_events.indices().exists(i => {
    val e = s.unrecoverable_events[i]
    val x = e.input
    dpUnrecoverableCondition(x) and x.choice == "enter_unrecoverable" and
      e.permitted and e.enters_unrecoverable and
      not(e.discarded_uncertainty) and not(e.prepared_new_change) and
      not(e.selected_local_branch)
  })

  // P-DUR-COLLECTION-01 (L103-L105): resume the same collection window only
  // when boundaries are reconstructible; start a new pass and restart timers
  // are permitted; omitting admitted input is forbidden.
  val P_DUR_COLLECTION_01 = s.collection_events.indices().forall(i => {
    val e = s.collection_events[i]
    val x = e.input
    and {
      (x.choice == "resume_same_pass") implies (e.permitted == x.boundaries_reconstructible),
      (x.choice == "start_new_pass") implies (e.permitted and e.started_new_pass),
      (x.choice == "restart_timers") implies (e.permitted and e.restarted_timers),
      (x.choice == "omit_admitted") implies (not(e.permitted) and not(e.omitted_admitted_input)),
      not(e.omitted_admitted_input),
      e.resumed_pass == (e.permitted and x.choice == "resume_same_pass"),
      e.started_new_pass == (e.permitted and x.choice == "start_new_pass"),
      e.restarted_timers == (e.permitted and x.choice == "restart_timers")
    }
  })
  val NV_P_DUR_COLLECTION_01 = s.collection_events.indices().exists(i => {
    val e = s.collection_events[i]
    val x = e.input
    x.choice == "resume_same_pass" and x.boundaries_reconstructible and
      e.permitted and e.resumed_pass and not(e.omitted_admitted_input)
  })

  // P-DUR-BATCH-01 (L106-L109): resume only the exact frozen batch in full or
  // abandon the wholly unapplied pass admitting all still-eligible inputs;
  // never resolve or apply an accidental subset; later-retained input stays
  // outside the batch.
  val P_DUR_BATCH_01 = s.batch_events.indices().forall(i => {
    val e = s.batch_events[i]
    val x = e.input
    val expected =
      if (x.choice == "resume_full")
        x.resolved_count == x.batch_size and
          (x.applied_count == 0 or x.applied_count == x.batch_size)
      else if (x.choice == "abandon_readmit")
        x.applied_count == 0 and x.batch_size > 0 and x.all_still_eligible_admitted and
          x.later_retained_excluded
      else false
    and {
      e.permitted == expected,
      not(e.resolved_subset),
      not(e.applied_subset),
      e.resolved_subset == (e.permitted and x.resolved_count > 0 and
        x.resolved_count < x.batch_size),
      e.applied_subset == (e.permitted and x.applied_count > 0 and
        x.applied_count < x.batch_size),
      e.permitted implies x.later_retained_excluded
    }
  })
  val NV_P_DUR_BATCH_01 = s.batch_events.indices().exists(i => {
    val e = s.batch_events[i]
    val x = e.input
    x.choice == "resume_full" and x.resolved_count == x.batch_size and
      x.applied_count == x.batch_size and e.permitted and
      not(e.resolved_subset) and not(e.applied_subset) and x.later_retained_excluded
  })

  // P-DUR-BRANCH-01 (L110-L112): recover the complete before or complete after
  // observer projection and never mix canonical state with dispositions, gates,
  // or effects from the other side.
  val P_DUR_BRANCH_01 = s.branch_events.indices().forall(i => {
    val e = s.branch_events[i]
    val x = e.input
    val consistent = dpBranchConsistent(x)
    val expected =
      consistent and
        ((x.choice == "recover_before" and x.canonical_side == "before") or
          (x.choice == "recover_after" and x.canonical_side == "after"))
    and {
      e.permitted == expected,
      not(e.mixed_projection_exposed),
      e.mixed_projection_exposed == (e.permitted and not(consistent)),
      consistent implies (x.canonical_side == "before" or x.canonical_side == "after"),
      e.permitted implies consistent
    }
  })
  val NV_P_DUR_BRANCH_01 = s.branch_events.indices().exists(i => {
    val e = s.branch_events[i]
    val x = e.input
    x.choice == "recover_before" and x.canonical_side == "before" and
      dpBranchConsistent(x) and e.permitted and not(e.mixed_projection_exposed)
  })

  // P-DUR-SELECTLOSS-01 (L115-L117): missing selection-affecting admitted input,
  // candidate parent, or dependency is handled as missing and not hidden by
  // resolving the locally remaining branch.
  val P_DUR_SELECTLOSS_01 = s.selectloss_events.indices().forall(i => {
    val e = s.selectloss_events[i]
    val x = e.input
    val cond = dpSelectLossCondition(x)
    and {
      cond implies (e.permitted == (x.choice == "handle_missing")),
      cond implies (x.choice == "resolve_local_branch" implies not(e.permitted)),
      not(cond) implies e.permitted,
      not(e.hidden_by_local_branch),
      e.hidden_by_local_branch == (cond and e.permitted and
        x.choice == "resolve_local_branch")
    }
  })
  val NV_P_DUR_SELECTLOSS_01 = s.selectloss_events.indices().exists(i => {
    val e = s.selectloss_events[i]
    val x = e.input
    dpSelectLossCondition(x) and x.choice == "handle_missing" and e.permitted and
      not(e.hidden_by_local_branch)
  })

  // P-DUR-ATOMIC-01 (L121, L148-L149): multi-part transitions are observer-
  // atomic: complete (zero or all parts) with a self-consistent projection, and
  // no partial or inconsistent projection is exposed.
  val P_DUR_ATOMIC_01 = s.atomic_events.indices().forall(i => {
    val e = s.atomic_events[i]
    val x = e.input
    val complete = dpAtomicComplete(x)
    and {
      e.permitted == (complete and x.projection_consistent),
      not(e.partial_transition_exposed),
      not(e.inconsistent_projection_exposed),
      e.partial_transition_exposed == (e.permitted and not(complete) and
        x.observer_sees > 0 and x.observer_sees < x.parts_total),
      e.inconsistent_projection_exposed == (e.permitted and not(x.projection_consistent)),
      e.permitted implies (complete and x.projection_consistent and
        x.observer_sees == x.parts_applied),
      x.parts_total > 0
    }
  })
  val NV_P_DUR_ATOMIC_01 = s.atomic_events.indices().exists(i => {
    val e = s.atomic_events[i]
    val x = e.input
    dpAtomicComplete(x) and x.projection_consistent and x.parts_total > 0 and
      e.permitted and x.observer_sees == x.parts_applied and
      not(e.partial_transition_exposed) and not(e.inconsistent_projection_exposed)
  })

  // P-DUR-LIFECYCLE-01 (L148-L149): while work is incomplete, PendingPublish,
  // Merging, or Recovering may be exposed; a complete boundary must not expose
  // those transitional lifecycles.
  val P_DUR_LIFECYCLE_01 = s.lifecycle_events.indices().forall(i => {
    val e = s.lifecycle_events[i]
    val x = e.input
    val transitional = x.lifecycle == 1 or x.lifecycle == 2 or x.lifecycle == 3
    and {
      e.permitted == (x.work_incomplete or not(transitional)),
      (not(x.work_incomplete) and transitional) implies not(e.permitted),
      (x.work_incomplete and transitional) implies e.permitted,
      not(transitional) implies e.permitted
    }
  })
  val NV_P_DUR_LIFECYCLE_01 = s.lifecycle_events.indices().exists(i => {
    val e = s.lifecycle_events[i]
    val x = e.input
    x.work_incomplete and x.lifecycle == 1 and e.permitted
  })

  // P-DUR-REPRODUCE-01 (L161-L162): authenticated inputs and dependencies that
  // reproduce the fact permit continuing from the reproduced fact.
  val P_DUR_REPRODUCE_01 = s.reproduce_events.indices().forall(i => {
    val e = s.reproduce_events[i]
    val x = e.input
    e.permitted == (not(x.authenticated_inputs_reproduce_fact) or
      x.choice == "continue_from_reproduced")
  })
  val NV_P_DUR_REPRODUCE_01 = s.reproduce_events.indices().exists(i => {
    val e = s.reproduce_events[i]
    val x = e.input
    x.authenticated_inputs_reproduce_fact and x.choice == "continue_from_reproduced" and
      e.permitted
  })

  // P-DUR-MISSING-01 (L172-L174): unrecoverable permanent missing material with
  // no verified repair enters Unrecoverable; selecting the local branch,
  // shortening the horizon, discarding the uncertain branch, and terminalizing
  // input are forbidden.
  val P_DUR_MISSING_01 = s.missing_events.indices().forall(i => {
    val e = s.missing_events[i]
    val x = e.input
    val cond = dpUnrecoverableMissing(x)
    and {
      e.permitted == (not(cond) or x.choice == "enter_unrecoverable"),
      cond implies not(e.selected_local_branch or e.shortened_horizon or
        e.discarded_uncertain or e.terminalized_input),
      not(cond) implies e.permitted,
      e.selected_local_branch == (e.permitted and x.choice == "select_local_branch"),
      e.shortened_horizon == (e.permitted and x.choice == "shorten_horizon"),
      e.discarded_uncertain == (e.permitted and x.choice == "discard_uncertain"),
      e.terminalized_input == (e.permitted and x.choice == "terminalize_input")
    }
  })
  val NV_P_DUR_MISSING_01 = s.missing_events.indices().exists(i => {
    val e = s.missing_events[i]
    val x = e.input
    dpUnrecoverableMissing(x) and x.choice == "enter_unrecoverable" and e.permitted and
      not(e.selected_local_branch) and not(e.shortened_horizon) and
      not(e.discarded_uncertain) and not(e.terminalized_input)
  })

  // P-DUR-REPAIR-01 (L174-L175): repair is permitted only with a verified
  // repair path.
  val P_DUR_REPAIR_01 = s.missing_events.indices().forall(i => {
    val e = s.missing_events[i]
    val x = e.input
    and {
      e.repair_permitted == (x.choice == "repair" and x.verified_repair_path),
      (x.choice == "repair" and not(x.verified_repair_path)) implies
        not(e.repair_permitted),
      e.repair_permitted implies x.verified_repair_path
    }
  })
  val NV_P_DUR_REPAIR_01 = s.missing_events.indices().exists(i => {
    val e = s.missing_events[i]
    val x = e.input
    x.choice == "repair" and x.verified_repair_path and e.permitted and
      e.repair_permitted
  })

  // P-DUR-DERIVED-RECOVERY-01 (L177-L179): loss of only derived records is not
  // Unrecoverable when exactly reconstructible from intact canonical state and
  // admitted inputs; incomplete reconstruction must not claim Settled or expose
  // a guessed projection.
  val P_DUR_DERIVED_RECOVERY_01 = and {
    s.derived_loss_events.indices().forall(i => {
      val e = s.derived_loss_events[i]
      val x = e.input
      val reconstructible = dpDerivedOnlyReconstructible(x)
      and {
        e.unrecoverable_required == not(reconstructible),
        e.reconstruction_permitted == reconstructible,
        reconstructible implies not(e.unrecoverable_required),
        (x.only_derived_lost and not(x.reconstructible_exactly)) implies e.unrecoverable_required,
        (x.only_derived_lost and x.reconstructible_exactly and
          (not(x.canonical_intact) or not(x.admitted_inputs_intact))) implies
          e.unrecoverable_required
      }
    }),
    s.reconstruct_events.indices().forall(i => {
      val e = s.reconstruct_events[i]
      val x = e.input
      val incomplete = x.derived_reconstruction_needed and not(x.reconstruction_complete)
      and {
        e.permitted == (not(incomplete) or x.choice == "continue_waiting" or
          x.choice == "finish_reconstruct"),
        incomplete implies not(e.claimed_settled or e.exposed_guessed_projection),
        (not(incomplete) and x.choice == "claim_settled") implies
          (e.permitted and e.claimed_settled),
        e.claimed_settled == (e.permitted and x.choice == "claim_settled"),
        e.exposed_guessed_projection == (e.permitted and
          x.choice == "expose_guessed_projection")
      }
    })
  }
  val NV_P_DUR_DERIVED_RECOVERY_01 = and {
    s.derived_loss_events.indices().exists(i => {
      val e = s.derived_loss_events[i]
      val x = e.input
      dpDerivedOnlyReconstructible(x) and e.reconstruction_permitted and
        not(e.unrecoverable_required)
    }),
    s.reconstruct_events.indices().exists(i => {
      val e = s.reconstruct_events[i]
      val x = e.input
      x.derived_reconstruction_needed and not(x.reconstruction_complete) and
        x.choice == "continue_waiting" and e.permitted and
        not(e.claimed_settled) and not(e.exposed_guessed_projection)
    })
  }

  // P-DUR-EFFECT-01 (L188, L193-L194): duplicate replay creates no second
  // effective output; a ReInit state notification is one effective effect
  // keyed by commit_digest and does not duplicate on restart.
  val P_DUR_EFFECT_01 = s.effect_events.indices().forall(i => {
    val e = s.effect_events[i]
    val x = e.input
    val replayed = x.already_effective and x.replay_or_restart
    and {
      replayed implies not(e.effective_output_created),
      (replayed and x.choice == "emit_duplicate") implies not(e.permitted),
      e.duplicate_effective == (e.permitted and x.choice == "emit_duplicate"),
      e.effective_output_created == (e.permitted and x.choice == "emit" and not(replayed)),
      replayed implies not(e.duplicate_effective),
      (x.effect_kind == "reinit_state_notification" and replayed) implies
        (not(e.effective_output_created) and not(e.duplicate_effective)),
      x.effect_kind == "reinit_state_notification" implies not(e.duplicate_effective)
    }
  })
  val NV_P_DUR_EFFECT_01 = and {
    s.effect_events.indices().exists(i => {
      val e = s.effect_events[i]
      val x = e.input
      x.already_effective and x.replay_or_restart and x.choice == "emit" and
        e.permitted and not(e.effective_output_created) and not(e.duplicate_effective)
    }),
    s.effect_events.indices().exists(i => {
      val e = s.effect_events[i]
      val x = e.input
      x.effect_kind == "reinit_state_notification" and x.already_effective and
        x.replay_or_restart and e.permitted and not(e.effective_output_created) and
        not(e.duplicate_effective)
    })
  }

  // P-DUR-EFFECT-IDENTITY-01 (L203-L205): effect identity is derived only from
  // deterministic accepted protocol inputs/selected state, never from local
  // receipt order, scheduling order, or local storage identifiers; ReInit state
  // notifications are keyed by commit_digest.
  val P_DUR_EFFECT_IDENTITY_01 = s.effect_events.indices().forall(i => {
    val e = s.effect_events[i]
    val x = e.input
    val valid =
      x.identity_basis == "commit_digest" or
        x.identity_basis == "stable_message_identity" or
        x.identity_basis == "selected_state_and_inputs"
    val invalid =
      x.identity_basis == "receipt_order" or
        x.identity_basis == "scheduling_order" or
        x.identity_basis == "storage_id"
    val reinit = x.effect_kind == "reinit_state_notification"
    and {
      e.identity_ok == valid,
      e.reinit_identity_ok == (not(reinit) or x.identity_basis == "commit_digest"),
      invalid implies not(e.identity_ok),
      e.identity_ok implies not(invalid),
      reinit implies (e.reinit_identity_ok == (x.identity_basis == "commit_digest")),
      e.reinit_identity_ok implies (not(reinit) or x.identity_basis == "commit_digest"),
      (reinit and e.reinit_identity_ok) implies x.identity_basis == "commit_digest"
    }
  })
  val NV_P_DUR_EFFECT_IDENTITY_01 = s.effect_events.indices().exists(i => {
    val e = s.effect_events[i]
    val x = e.input
    x.effect_kind == "reinit_state_notification" and
      x.identity_basis == "commit_digest" and e.identity_ok and e.reinit_identity_ok
  })

  // P-DUR-OBSERVE-01 (L214-L215): a client relying on the recovered projection
  // re-exposes it after restart before suppressing re-emission.
  val P_DUR_OBSERVE_01 = s.observe_events.indices().forall(i => {
    val e = s.observe_events[i]
    val x = e.input
    val suppressRelies = x.restart_occurred and x.choice == "suppress" and
      x.relies_on_projection
    and {
      (suppressRelies and not(x.projection_reexposed_first)) implies
        (not(e.permitted) and not(e.suppression_without_reexpose)),
      not(e.suppression_without_reexpose),
      (suppressRelies and x.observation_boundary_established) implies
        (e.permitted == x.projection_reexposed_first),
      (suppressRelies and x.observation_boundary_established and
        x.projection_reexposed_first) implies e.permitted,
      e.suppression_without_reexpose ==
        (e.permitted and x.choice == "suppress" and x.restart_occurred and
          x.relies_on_projection and not(x.projection_reexposed_first))
    }
  })
  val NV_P_DUR_OBSERVE_01 = s.observe_events.indices().exists(i => {
    val e = s.observe_events[i]
    val x = e.input
    x.restart_occurred and x.observation_boundary_established and
      x.choice == "suppress" and x.relies_on_projection and
      x.projection_reexposed_first and e.permitted and
      not(e.suppression_without_reexpose)
  })

  // P-DUR-REEMIT-01 (L219-L220): after restart with no established observation
  // boundary, re-emit with the same stable identity or re-expose the
  // reconstructible current projection; suppression is forbidden.
  val P_DUR_REEMIT_01 = s.observe_events.indices().forall(i => {
    val e = s.observe_events[i]
    val x = e.input
    val unobserved = x.restart_occurred and not(x.observation_boundary_established)
    and {
      unobserved implies (e.permitted ==
        (x.choice == "reemit_same" or x.choice == "reexpose")),
      unobserved implies not(e.suppressed_without_observation),
      (unobserved and x.choice == "reemit_same") implies e.reemitted_same_identity,
      (unobserved and x.choice == "reexpose") implies e.reexposed_projection,
      e.suppressed_without_observation ==
        (e.permitted and x.choice == "suppress" and x.restart_occurred and
          not(x.observation_boundary_established)),
      not(e.suppressed_without_observation)
    }
  })
  val NV_P_DUR_REEMIT_01 = s.observe_events.indices().exists(i => {
    val e = s.observe_events[i]
    val x = e.input
    x.restart_occurred and not(x.observation_boundary_established) and
      x.choice == "reemit_same" and e.permitted and e.reemitted_same_identity and
      not(e.suppressed_without_observation)
  })

  run PropertyWitness_P_DUR_FACTS_01 = init
    .then(attemptFact(FactChoices.nth(0)))
    .then(attemptFact(FactChoices.nth(1)))
    .then(attemptFact(FactChoices.nth(2)))
    .then(attemptFact(FactChoices.nth(3)))
    .expect(P_DUR_FACTS_01 and NV_P_DUR_FACTS_01 and
      not(s.fact_events[0].released) and s.fact_events[0].retained_after and
      s.fact_events[0].continuation_allowed and
      not(s.fact_events[1].continuation_allowed) and
      not(s.fact_events[1].retained_after) and
      s.fact_events[2].released and not(s.fact_events[2].retained_after) and
      not(s.fact_events[3].released) and s.fact_events[3].retained_after and
      s.fact_events[3].continuation_allowed)

  run PropertyWitness_P_DUR_PREPUBLISH_01 = init
    .then(attemptPrePublish(PrePublishChoices.nth(0)))
    .then(attemptPrePublish(PrePublishChoices.nth(1)))
    .then(attemptPrePublish(PrePublishChoices.nth(2)))
    .then(attemptPrePublish(PrePublishChoices.nth(3)))
    .expect(P_DUR_PREPUBLISH_01 and NV_P_DUR_PREPUBLISH_01 and
      s.prepublish_events[0].permitted and
      not(s.prepublish_events[1].permitted) and
      not(s.prepublish_events[2].permitted) and
      not(s.prepublish_events[3].permitted))

  run PropertyWitness_P_DUR_RESTART_01 = init
    .then(crash)
    .then(attemptRestart(RestartChoices.nth(0)))
    .expect(P_DUR_RESTART_01 and NV_P_DUR_RESTART_01 and
      s.restart_events[0].projection_after.effect_present and
      s.restart_events[0].projection_after.canonical ==
        s.restart_events[0].projection_before.canonical and
      s.restart_events[0].projection_after.gate ==
        s.restart_events[0].projection_before.gate)

  run PropertyWitness_P_DUR_CONVERGENCE_01 = init
    .then(crash).then(attemptRestart(RestartChoices.nth(0)))
    .then(crash).then(attemptRestart(RestartChoices.nth(1)))
    .then(crash).then(attemptRestart(RestartChoices.nth(2)))
    .then(crash).then(attemptRestart(RestartChoices.nth(3)))
    .then(crash).then(attemptRestart(RestartChoices.nth(4)))
    .then(crash).then(attemptRestart(RestartChoices.nth(5)))
    .expect(P_DUR_CONVERGENCE_01 and NV_P_DUR_CONVERGENCE_01 and
      s.restart_events[0].convergence_ok and
      not(s.restart_events[1].convergence_ok) and
      s.restart_events[2].convergence_ok and
      s.restart_events[3].convergence_ok and
      s.restart_events[4].convergence_ok and
      s.restart_events[5].convergence_ok and
      s.restart_events[0].input.timers_changed and
      s.restart_events[0].input.delayed)

  run PropertyWitness_P_DUR_BLOCK_01 = init
    .then(crash).then(attemptRestart(RestartChoices.nth(4)))
    .then(crash).then(attemptRestart(RestartChoices.nth(5)))
    .expect(P_DUR_BLOCK_01 and NV_P_DUR_BLOCK_01 and
      s.restart_events[0].blocking_ok and
      not(s.restart_events[1].blocking_ok))

  run PropertyWitness_P_DUR_PREPARED_01 = init
    .then(attemptPrepared(PreparedChoices.nth(0)))
    .then(attemptPrepared(PreparedChoices.nth(1)))
    .then(attemptPrepared(PreparedChoices.nth(2)))
    .then(attemptPrepared(PreparedChoices.nth(3)))
    .expect(P_DUR_PREPARED_01 and NV_P_DUR_PREPARED_01 and
      s.prepared_events[0].permitted and s.prepared_events[0].lifecycle_after == 0 and
      s.prepared_events[1].permitted and s.prepared_events[1].lifecycle_after == 1 and
      not(s.prepared_events[2].permitted) and not(s.prepared_events[3].permitted) and
      not(s.prepared_events[0].pending_exposed) and
      not(s.prepared_events[2].pending_exposed))

  run PropertyWitness_P_DUR_UNCERTAIN_01 = init
    .then(attemptUncertain(UncertainChoices.nth(0)))
    .then(attemptUncertain(UncertainChoices.nth(1)))
    .then(attemptUncertain(UncertainChoices.nth(2)))
    .then(attemptUncertain(UncertainChoices.nth(3)))
    .then(attemptUncertain(UncertainChoices.nth(4)))
    .expect(P_DUR_UNCERTAIN_01 and NV_P_DUR_UNCERTAIN_01 and
      s.uncertain_events[0].permitted and s.uncertain_events[0].remains_pending and
      s.uncertain_events[0].lifecycle_after == 1 and
      s.uncertain_events[1].permitted and
      s.uncertain_events[1].same_obligation_republished and
      not(s.uncertain_events[1].replaced_with_new_commit) and
      not(s.uncertain_events[2].permitted) and
      not(s.uncertain_events[2].replaced_with_new_commit) and
      not(s.uncertain_events[3].permitted) and
      not(s.uncertain_events[3].assumes_success) and
      not(s.uncertain_events[4].permitted) and
      not(s.uncertain_events[4].assumes_failure))

  run PropertyWitness_P_DUR_CONFIRMED_01 = init
    .then(attemptConfirmed(ConfirmedChoices.nth(0)))
    .then(attemptConfirmed(ConfirmedChoices.nth(1)))
    .then(attemptConfirmed(ConfirmedChoices.nth(2)))
    .then(attemptConfirmed(ConfirmedChoices.nth(3)))
    .expect(P_DUR_CONFIRMED_01 and NV_P_DUR_CONFIRMED_01 and
      s.confirmed_events[0].permitted and
      s.confirmed_events[0].lifecycle_after == 2 and
      s.confirmed_events[0].applied_once and
      s.confirmed_events[1].permitted and s.confirmed_events[1].applied_once and
      not(s.confirmed_events[2].permitted) and
      not(s.confirmed_events[2].generated_replacement) and
      not(s.confirmed_events[3].permitted) and
      not(s.confirmed_events[3].exposed_partial))

  run PropertyWitness_P_DUR_DERIVED_01 = init
    .then(attemptDerived(DerivedChoices.nth(0)))
    .then(attemptDerived(DerivedChoices.nth(1)))
    .then(attemptDerived(DerivedChoices.nth(2)))
    .then(attemptDerived(DerivedChoices.nth(3)))
    .expect(P_DUR_DERIVED_01 and NV_P_DUR_DERIVED_01 and
      s.derived_events[0].permitted and
      s.derived_events[0].reconstructed_derived and
      s.derived_events[0].lifecycle_after == 0 and
      not(s.derived_events[1].permitted) and
      not(s.derived_events[1].reapplied_commit) and
      not(s.derived_events[2].permitted) and
      not(s.derived_events[2].reopened_pending) and
      not(s.derived_events[3].permitted))

  run PropertyWitness_P_DUR_UNRECOVERABLE_01 = init
    .then(attemptUnrecoverable(UnrecoverableChoices.nth(0)))
    .then(attemptUnrecoverable(UnrecoverableChoices.nth(1)))
    .then(attemptUnrecoverable(UnrecoverableChoices.nth(2)))
    .then(attemptUnrecoverable(UnrecoverableChoices.nth(3)))
    .then(attemptUnrecoverable(UnrecoverableChoices.nth(4)))
    .expect(P_DUR_UNRECOVERABLE_01 and NV_P_DUR_UNRECOVERABLE_01 and
      s.unrecoverable_events[0].permitted and
      s.unrecoverable_events[0].enters_unrecoverable and
      not(s.unrecoverable_events[1].permitted) and
      not(s.unrecoverable_events[1].discarded_uncertainty) and
      not(s.unrecoverable_events[2].permitted) and
      not(s.unrecoverable_events[2].prepared_new_change) and
      not(s.unrecoverable_events[3].permitted) and
      not(s.unrecoverable_events[3].selected_local_branch) and
      not(s.unrecoverable_events[4].permitted))

  run PropertyWitness_P_DUR_COLLECTION_01 = init
    .then(attemptCollection(CollectionChoices.nth(0)))
    .then(attemptCollection(CollectionChoices.nth(1)))
    .then(attemptCollection(CollectionChoices.nth(2)))
    .then(attemptCollection(CollectionChoices.nth(3)))
    .then(attemptCollection(CollectionChoices.nth(4)))
    .expect(P_DUR_COLLECTION_01 and NV_P_DUR_COLLECTION_01 and
      s.collection_events[0].permitted and s.collection_events[0].resumed_pass and
      not(s.collection_events[1].permitted) and
      s.collection_events[2].permitted and s.collection_events[2].started_new_pass and
      s.collection_events[3].permitted and s.collection_events[3].restarted_timers and
      not(s.collection_events[4].permitted) and
      not(s.collection_events[4].omitted_admitted_input))

  run PropertyWitness_P_DUR_BATCH_01 = init
    .then(attemptBatch(BatchChoices.nth(0)))
    .then(attemptBatch(BatchChoices.nth(1)))
    .then(attemptBatch(BatchChoices.nth(2)))
    .then(attemptBatch(BatchChoices.nth(3)))
    .then(attemptBatch(BatchChoices.nth(4)))
    .then(attemptBatch(BatchChoices.nth(5)))
    .expect(P_DUR_BATCH_01 and NV_P_DUR_BATCH_01 and
      s.batch_events[0].permitted and
      s.batch_events[1].permitted and
      not(s.batch_events[2].permitted) and not(s.batch_events[2].resolved_subset) and
      not(s.batch_events[3].permitted) and not(s.batch_events[3].applied_subset) and
      not(s.batch_events[4].permitted) and
      not(s.batch_events[5].permitted) and
      not(s.batch_events[0].resolved_subset) and
      not(s.batch_events[0].applied_subset))

  run PropertyWitness_P_DUR_BRANCH_01 = init
    .then(attemptBranch(BranchChoices.nth(0)))
    .then(attemptBranch(BranchChoices.nth(1)))
    .then(attemptBranch(BranchChoices.nth(2)))
    .then(attemptBranch(BranchChoices.nth(3)))
    .then(attemptBranch(BranchChoices.nth(4)))
    .expect(P_DUR_BRANCH_01 and NV_P_DUR_BRANCH_01 and
      s.branch_events[0].permitted and
      s.branch_events[1].permitted and
      not(s.branch_events[2].permitted) and
      not(s.branch_events[2].mixed_projection_exposed) and
      not(s.branch_events[3].permitted) and
      not(s.branch_events[4].permitted))

  run PropertyWitness_P_DUR_SELECTLOSS_01 = init
    .then(attemptSelectLoss(SelectLossChoices.nth(0)))
    .then(attemptSelectLoss(SelectLossChoices.nth(1)))
    .then(attemptSelectLoss(SelectLossChoices.nth(2)))
    .expect(P_DUR_SELECTLOSS_01 and NV_P_DUR_SELECTLOSS_01 and
      s.selectloss_events[0].permitted and
      not(s.selectloss_events[1].permitted) and
      not(s.selectloss_events[1].hidden_by_local_branch) and
      s.selectloss_events[2].permitted)

  run PropertyWitness_P_DUR_ATOMIC_01 = init
    .then(attemptAtomic(AtomicChoices.nth(0)))
    .then(attemptAtomic(AtomicChoices.nth(1)))
    .then(attemptAtomic(AtomicChoices.nth(2)))
    .then(attemptAtomic(AtomicChoices.nth(3)))
    .then(attemptAtomic(AtomicChoices.nth(4)))
    .then(attemptAtomic(AtomicChoices.nth(5)))
    .then(attemptAtomic(AtomicChoices.nth(6)))
    .then(attemptAtomic(AtomicChoices.nth(7)))
    .expect(P_DUR_ATOMIC_01 and NV_P_DUR_ATOMIC_01 and
      s.atomic_events[0].permitted and
      not(s.atomic_events[1].permitted) and
      not(s.atomic_events[1].partial_transition_exposed) and
      s.atomic_events[2].permitted and
      s.atomic_events[3].permitted and
      s.atomic_events[4].permitted and
      not(s.atomic_events[5].permitted) and
      not(s.atomic_events[6].permitted) and
      not(s.atomic_events[6].inconsistent_projection_exposed) and
      s.atomic_events[7].permitted)

  run PropertyWitness_P_DUR_LIFECYCLE_01 = init
    .then(attemptLifecycle(LifecycleChoices.nth(0)))
    .then(attemptLifecycle(LifecycleChoices.nth(1)))
    .then(attemptLifecycle(LifecycleChoices.nth(2)))
    .then(attemptLifecycle(LifecycleChoices.nth(3)))
    .then(attemptLifecycle(LifecycleChoices.nth(4)))
    .expect(P_DUR_LIFECYCLE_01 and NV_P_DUR_LIFECYCLE_01 and
      s.lifecycle_events[0].permitted and
      s.lifecycle_events[1].permitted and
      s.lifecycle_events[2].permitted and
      not(s.lifecycle_events[3].permitted) and
      s.lifecycle_events[4].permitted)

  run PropertyWitness_P_DUR_REPRODUCE_01 = init
    .then(attemptReproduce(ReproduceChoices.nth(0)))
    .then(attemptReproduce(ReproduceChoices.nth(1)))
    .then(attemptReproduce(ReproduceChoices.nth(2)))
    .expect(P_DUR_REPRODUCE_01 and NV_P_DUR_REPRODUCE_01 and
      s.reproduce_events[0].permitted and
      not(s.reproduce_events[1].permitted) and
      s.reproduce_events[2].permitted)

  run PropertyWitness_P_DUR_MISSING_01 = init
    .then(attemptMissing(MissingChoices.nth(0)))
    .then(attemptMissing(MissingChoices.nth(1)))
    .then(attemptMissing(MissingChoices.nth(2)))
    .then(attemptMissing(MissingChoices.nth(3)))
    .then(attemptMissing(MissingChoices.nth(4)))
    .then(attemptMissing(MissingChoices.nth(5)))
    .then(attemptMissing(MissingChoices.nth(6)))
    .then(attemptMissing(MissingChoices.nth(7)))
    .expect(P_DUR_MISSING_01 and NV_P_DUR_MISSING_01 and
      s.missing_events[0].permitted and
      not(s.missing_events[1].permitted) and
      not(s.missing_events[1].selected_local_branch) and
      not(s.missing_events[2].permitted) and
      not(s.missing_events[2].shortened_horizon) and
      not(s.missing_events[3].permitted) and
      not(s.missing_events[3].discarded_uncertain) and
      not(s.missing_events[4].permitted) and
      not(s.missing_events[4].terminalized_input) and
      s.missing_events[5].permitted and
      not(s.missing_events[6].permitted) and
      s.missing_events[7].permitted)

  run PropertyWitness_P_DUR_REPAIR_01 = init
    .then(attemptMissing(MissingChoices.nth(0)))
    .then(attemptMissing(MissingChoices.nth(1)))
    .then(attemptMissing(MissingChoices.nth(2)))
    .then(attemptMissing(MissingChoices.nth(3)))
    .then(attemptMissing(MissingChoices.nth(4)))
    .then(attemptMissing(MissingChoices.nth(5)))
    .then(attemptMissing(MissingChoices.nth(6)))
    .then(attemptMissing(MissingChoices.nth(7)))
    .expect(P_DUR_REPAIR_01 and NV_P_DUR_REPAIR_01 and
      s.missing_events[5].permitted and
      s.missing_events[5].repair_permitted and
      not(s.missing_events[6].repair_permitted) and
      not(s.missing_events[7].repair_permitted) and
      not(s.missing_events[0].repair_permitted))

  run PropertyWitness_P_DUR_DERIVED_RECOVERY_01 = init
    .then(attemptDerivedLoss(DerivedLossChoices.nth(0)))
    .then(attemptDerivedLoss(DerivedLossChoices.nth(1)))
    .then(attemptDerivedLoss(DerivedLossChoices.nth(2)))
    .then(attemptReconstruct(ReconstructChoices.nth(0)))
    .then(attemptReconstruct(ReconstructChoices.nth(1)))
    .then(attemptReconstruct(ReconstructChoices.nth(2)))
    .then(attemptReconstruct(ReconstructChoices.nth(3)))
    .expect(P_DUR_DERIVED_RECOVERY_01 and NV_P_DUR_DERIVED_RECOVERY_01 and
      s.derived_loss_events[0].reconstruction_permitted and
      not(s.derived_loss_events[0].unrecoverable_required) and
      s.derived_loss_events[1].unrecoverable_required and
      not(s.derived_loss_events[1].reconstruction_permitted) and
      s.derived_loss_events[2].unrecoverable_required and
      s.reconstruct_events[0].permitted and
      not(s.reconstruct_events[1].permitted) and
      not(s.reconstruct_events[1].claimed_settled) and
      not(s.reconstruct_events[2].permitted) and
      not(s.reconstruct_events[2].exposed_guessed_projection) and
      s.reconstruct_events[3].permitted and
      s.reconstruct_events[3].claimed_settled)

  run PropertyWitness_P_DUR_EFFECT_01 = init
    .then(attemptEffect(EffectChoices.nth(0)))
    .then(attemptEffect(EffectChoices.nth(1)))
    .then(attemptEffect(EffectChoices.nth(2)))
    .then(attemptEffect(EffectChoices.nth(3)))
    .then(attemptEffect(EffectChoices.nth(4)))
    .then(attemptEffect(EffectChoices.nth(5)))
    .expect(P_DUR_EFFECT_01 and NV_P_DUR_EFFECT_01 and
      s.effect_events[0].permitted and
      not(s.effect_events[0].effective_output_created) and
      not(s.effect_events[1].permitted) and
      not(s.effect_events[1].duplicate_effective) and
      s.effect_events[2].permitted and
      not(s.effect_events[2].effective_output_created) and
      s.effect_events[3].permitted and
      not(s.effect_events[3].effective_output_created) and
      s.effect_events[4].permitted and
      s.effect_events[4].effective_output_created and
      s.effect_events[5].permitted and
      s.effect_events[5].effective_output_created)

  run PropertyWitness_P_DUR_EFFECT_IDENTITY_01 = init
    .then(attemptEffect(EffectChoices.nth(0)))
    .then(attemptEffect(EffectChoices.nth(1)))
    .then(attemptEffect(EffectChoices.nth(2)))
    .then(attemptEffect(EffectChoices.nth(3)))
    .then(attemptEffect(EffectChoices.nth(4)))
    .then(attemptEffect(EffectChoices.nth(5)))
    .expect(P_DUR_EFFECT_IDENTITY_01 and NV_P_DUR_EFFECT_IDENTITY_01 and
      s.effect_events[0].identity_ok and s.effect_events[0].reinit_identity_ok and
      s.effect_events[1].identity_ok and
      s.effect_events[2].identity_ok and s.effect_events[2].reinit_identity_ok and
      not(s.effect_events[3].identity_ok) and
      not(s.effect_events[3].reinit_identity_ok) and
      not(s.effect_events[4].identity_ok) and
      s.effect_events[5].identity_ok)

  run PropertyWitness_P_DUR_OBSERVE_01 = init
    .then(attemptObserve(ObservationChoices.nth(0)))
    .then(attemptObserve(ObservationChoices.nth(1)))
    .then(attemptObserve(ObservationChoices.nth(2)))
    .then(attemptObserve(ObservationChoices.nth(3)))
    .then(attemptObserve(ObservationChoices.nth(4)))
    .then(attemptObserve(ObservationChoices.nth(5)))
    .expect(P_DUR_OBSERVE_01 and NV_P_DUR_OBSERVE_01 and
      s.observe_events[0].permitted and
      s.observe_events[1].permitted and
      not(s.observe_events[2].permitted) and
      not(s.observe_events[3].permitted) and
      not(s.observe_events[3].suppression_without_reexpose) and
      s.observe_events[4].permitted and
      not(s.observe_events[4].suppression_without_reexpose) and
      s.observe_events[5].permitted)

  run PropertyWitness_P_DUR_REEMIT_01 = init
    .then(attemptObserve(ObservationChoices.nth(0)))
    .then(attemptObserve(ObservationChoices.nth(1)))
    .then(attemptObserve(ObservationChoices.nth(2)))
    .then(attemptObserve(ObservationChoices.nth(3)))
    .then(attemptObserve(ObservationChoices.nth(4)))
    .then(attemptObserve(ObservationChoices.nth(5)))
    .expect(P_DUR_REEMIT_01 and NV_P_DUR_REEMIT_01 and
      s.observe_events[0].permitted and
      s.observe_events[0].reemitted_same_identity and
      s.observe_events[1].permitted and
      s.observe_events[1].reexposed_projection and
      not(s.observe_events[2].permitted) and
      not(s.observe_events[2].suppressed_without_observation) and
      s.observe_events[4].permitted and
      not(s.observe_events[0].suppressed_without_observation))
}
