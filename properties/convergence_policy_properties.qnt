// Convergence-policy properties over the recorded event-template slice.
// Each predicate is an independent restatement of spec-source/protocol-core/convergence.md
// L24-442; it does not call the model's decision helpers.
module convergence_policy_properties {
  import types.* from "../protocol/types"
  import convergence_policy.* from "../protocol/convergence_policy"

  pure val AllowedSources = Set("mls_valid_bytes", "retained_state", "decrypted_payload", "pinned_policy")
  pure val AllowedNotificationKinds = Set("epoch_advance", "member_addition", "member_removal",
    "app_component_change", "branch_recovery", "app_payload_invalidation")

  // P-CONV-POLICY-01. convergence.md L45-80: every client uses exactly the pinned v1
  // convergence-policy values; max_witness_override_depth never exceeds max_rewind_commits,
  // and any future policy component must satisfy that bound.
  val P_CONV_POLICY_01 = s.policy_events.indices().forall(i => {
    val e = s.policy_events[i]
    val x = e.input
    val v1Exact = x.max_rewind == 5 and x.app_limit == 5 and x.quiescence_ms == 1000 and
      x.pass_ms == 5000 and x.quorum_senders == 2 and x.quorum_epochs == 1 and x.override_depth == 1
    val bound = x.override_depth <= x.max_rewind
    and {
      x.v1_policy and e.accepted implies v1Exact,
      e.accepted implies bound,
      e.depth_bound_holds == bound,
      e.is_v1_exact == v1Exact,
      x.v1_policy and v1Exact implies e.accepted,
      not(x.v1_policy) and bound implies e.accepted,
      x.v1_policy and not(v1Exact) implies not(e.accepted),
      not(bound) implies not(e.accepted)
    }
  })

  val NV_P_CONV_POLICY_01 =
    s.policy_events.indices().exists(i => {
      val e = s.policy_events[i]
      e.input.v1_policy and e.accepted and e.is_v1_exact and e.depth_bound_holds
    })

  // P-CONV-ELIGIBLE-01. convergence.md L51, L271-273: max_rewind_commits bounds eligibility
  // relative to the fixed pass base; branches outside the horizon or requiring retained
  // state older than the retained anchor must not be selected.
  val P_CONV_ELIGIBLE_01 = s.eligibility_events.indices().forall(i => {
    val e = s.eligibility_events[i]
    val x = e.input
    val within = x.pass_base - x.fork_epoch <= 5
    val anchor = x.required_state_epoch >= x.retained_anchor
    and {
      e.within_horizon == within,
      e.anchor_satisfied == anchor,
      e.selected implies within,
      e.selected implies anchor,
      (within and anchor) implies e.selected,
      e.selected == (within and anchor)
    }
  })

  val NV_P_CONV_ELIGIBLE_01 =
    s.eligibility_events.indices().exists(i => {
      val e = s.eligibility_events[i]
      e.selected and e.within_horizon and e.anchor_satisfied
    }) and
    s.eligibility_events.indices().exists(i => {
      val e = s.eligibility_events[i]
      not(e.selected) and not(e.within_horizon or e.anchor_satisfied)
    })

  // P-CONV-SETTLE-01. convergence.md L54-57, L100-108: settlement requires at least
  // settlement_quiescence_ms without selection-relevant input, the absolute pass deadline
  // starts at pass start and never restarts or extends, and admitting a linear/divergent/
  // disband edge does not restart either timer, resnapshot pass_base_epoch, or apply the
  // formerly linear edge as canonical state before cutoff.
  val P_CONV_SETTLE_01 = s.settle_events.indices().forall(i => {
    val e = s.settle_events[i]
    val x = e.input
    val quiet = x.now_ms - x.last_relevant_input_ms
    and {
      e.quiet_elapsed_ms == quiet,
      e.settled implies quiet >= 1000,
      e.settled implies x.settled_choice,
      e.settled == (x.settled_choice and quiet >= 1000),
      e.deadline == x.pass_start_ms + 5000,
      not(e.timer_restarted),
      not(e.base_resnapshotted),
      not(e.early_linear_applied),
      e.pass_base_after == x.pass_base_before
    }
  })

  val NV_P_CONV_SETTLE_01 =
    s.settle_events.indices().exists(i => {
      val e = s.settle_events[i]
      e.settled and e.quiet_elapsed_ms >= 1000
    }) and
    s.settle_events.indices().exists(i => {
      val e = s.settle_events[i]
      e.input.change_kind == "divergent" and e.input.timer_restart_choice and not(e.timer_restarted)
    })

  // P-CONV-ADMIT-01. convergence.md L92-101: while PendingPublish or Merging inbound input
  // is retained but not admitted into a new pass; a linear Commit is applied only after
  // cutoff and resolution, never while Syncing; a divergent edge before cutoff moves a
  // Stable lifecycle to Recovering.
  val P_CONV_ADMIT_01 = s.admit_events.indices().forall(i => {
    val e = s.admit_events[i]
    val x = e.input
    val blockedLifecycle = x.lifecycle == PendingPublish or x.lifecycle == Merging
    val admitted = x.admit_attempt and not(blockedLifecycle)
    val recovery = x.divergent_edge_before_cutoff and admitted and x.lifecycle == Stable
    and {
      e.retained == x.inbound_retained,
      e.admitted == admitted,
      e.admitted implies not(blockedLifecycle),
      x.inbound_retained implies e.retained,
      e.canonical_tip_advanced implies x.linear_commit,
      e.canonical_tip_advanced implies x.cutoff_resolved,
      e.canonical_tip_advanced implies x.pass_phase == "resolving",
      x.pass_phase == "syncing" implies not(e.canonical_tip_advanced),
      not(x.cutoff_resolved) implies not(e.canonical_tip_advanced),
      e.applied_after_cutoff == e.canonical_tip_advanced,
      e.lifecycle_after == (if (recovery) Recovering else x.lifecycle),
      recovery implies e.lifecycle_after == Recovering
    }
  })

  val NV_P_CONV_ADMIT_01 =
    s.admit_events.indices().exists(i => {
      val e = s.admit_events[i]
      e.admitted and e.canonical_tip_advanced and e.input.pass_phase == "resolving"
    }) and
    s.admit_events.indices().exists(i => {
      val e = s.admit_events[i]
      not(e.admitted) and e.retained and (e.input.lifecycle == PendingPublish or e.input.lifecycle == Merging)
    })

  // P-CONV-RESOLVE-01. convergence.md L115-121: Resolving never waits for a fetch, admits
  // newly retained input, or restarts either collection timer; local yield-and-resume is
  // allowed only while resolving, and a later pass starts only after deterministic
  // resolution of the immutable frozen batch completes.
  val P_CONV_RESOLVE_01 = s.resolve_events.indices().forall(i => {
    val e = s.resolve_events[i]
    val x = e.input
    val mayYield = x.phase == "resolving" and x.yields_locally
    val nextPass = x.starts_next_pass and x.resolution_complete and x.batch_immutable
    and {
      not(e.waits_for_fetch),
      not(e.admits_new_input),
      not(e.restarts_collection_timer),
      x.phase == "resolving" implies (not(e.waits_for_fetch) and not(e.admits_new_input) and not(e.restarts_collection_timer)),
      e.may_yield == mayYield,
      e.next_pass_started == nextPass,
      e.next_pass_started implies x.resolution_complete,
      e.next_pass_started implies x.batch_immutable,
      e.next_pass_started implies not(e.waits_for_fetch)
    }
  })

  val NV_P_CONV_RESOLVE_01 =
    s.resolve_events.indices().exists(i => {
      val e = s.resolve_events[i]
      e.next_pass_started and e.input.resolution_complete and e.input.batch_immutable
    }) and
    s.resolve_events.indices().exists(i => {
      val e = s.resolve_events[i]
      e.may_yield and e.input.phase == "resolving"
    })

  // P-CONV-ABANDON-01. convergence.md L121-125: only a wholly unapplied frozen batch may be
  // abandoned after process interruption, every still-eligible input and authenticated
  // dependency from that batch is admitted to a later pass, and the exception must not
  // discard an input, resolve an accidental subset, or apply any result from the batch.
  val P_CONV_ABANDON_01 = s.abandon_events.indices().forall(i => {
    val e = s.abandon_events[i]
    val x = e.input
    val abandoned = x.abandon_choice and x.process_interrupted and x.batch_wholly_unapplied
    and {
      e.abandoned == abandoned,
      e.abandoned implies x.process_interrupted,
      e.abandoned implies x.batch_wholly_unapplied,
      e.abandoned implies e.all_inputs_readmitted,
      e.abandoned implies x.later_admitted_count == x.batch_input_count,
      not(e.discarded_any),
      not(e.resolved_subset),
      not(e.applied_any_result),
      e.abandoned implies not(e.discarded_any) and not(e.resolved_subset) and not(e.applied_any_result)
    }
  })

  val NV_P_CONV_ABANDON_01 =
    s.abandon_events.indices().exists(i => {
      val e = s.abandon_events[i]
      e.abandoned and e.all_inputs_readmitted and not(e.discarded_any) and not(e.applied_any_result)
    })

  // P-CONV-NO-TUNING-01. convergence.md L141-142: implementations must not use timer tuning
  // or pass partitioning to resolve a difference the deterministic selection rules leave open.
  val P_CONV_NO_TUNING_01 = s.tuning_events.indices().forall(i => {
    val e = s.tuning_events[i]
    val x = e.input
    val blocked = x.difference_open and (x.attempt_kind == "timer_tuning" or x.attempt_kind == "pass_partitioning")
    and {
      e.permitted == not(blocked),
      blocked implies not(e.permitted),
      blocked implies e.selected_after == x.prior_selected,
      e.permitted implies e.selected_after == x.proposed_selected,
      not(e.permitted) implies e.selected_after == x.prior_selected
    }
  })

  val NV_P_CONV_NO_TUNING_01 =
    s.tuning_events.indices().exists(i => {
      val e = s.tuning_events[i]
      e.input.difference_open and not(e.permitted) and e.selected_after == e.input.prior_selected
    })

  // P-CONV-PREPARE-01. convergence.md L144-146: after a bounded pass settles in Stable, one
  // already-queued admin-authorized or same-account local intent gets one preparation
  // attempt before another pass starts because more inbound input is queued; self-update
  // and Leave get no attempt; inbound input remains retained; blocked attempts proceed; a
  // prepared Commit still follows normal publication and convergence rules.
  val P_CONV_PREPARE_01 = s.prepare_events.indices().forall(i => {
    val e = s.prepare_events[i]
    val x = e.input
    val eligible = x.queued_intent and (x.intent_kind == "admin_authorized" or x.intent_kind == "same_account")
    val attempt = x.settled_stable and eligible and x.queued_inbound
    val prepared = attempt and x.can_proceed
    val proceeds = attempt and not(x.can_proceed)
    and {
      e.eligible_intent == eligible,
      e.attempt_given == attempt,
      e.attempt_given implies e.inbound_retained_during_attempt,
      not(e.new_pass_started_before_attempt),
      e.prepared == prepared,
      e.prepared implies e.attempt_given,
      e.prepared implies x.can_proceed,
      e.proceeds_when_blocked == proceeds,
      e.normal_publication_required == e.prepared,
      x.intent_kind == "self_update" implies not(e.attempt_given),
      x.intent_kind == "leave" implies not(e.attempt_given),
      not(x.settled_stable) implies not(e.attempt_given)
    }
  })

  val NV_P_CONV_PREPARE_01 =
    s.prepare_events.indices().exists(i => {
      val e = s.prepare_events[i]
      e.attempt_given and e.prepared and e.input.can_proceed and e.normal_publication_required
    }) and
    s.prepare_events.indices().exists(i => {
      val e = s.prepare_events[i]
      e.attempt_given and e.proceeds_when_blocked and not(e.prepared)
    })

  // P-CONV-CANDIDATE-01. convergence.md L196-199, L231: an MLS authentication mismatch against
  // retained state is not an authorization failure and cannot reject the Commit; a candidate
  // edge whose resulting state fails component invariants must not be created; a client must
  // not trust transport-provided parent metadata when building a branch.
  val P_CONV_CANDIDATE_01 = and {
    s.candidate_auth_events.indices().forall(i => {
      val e = s.candidate_auth_events[i]
      val x = e.input
      and {
        x.auth_mismatch implies (not(e.classified_as_authorization_failure) and not(e.commit_rejected)),
        x.auth_mismatch implies e.classified_as_authorization_failure == false,
        x.auth_mismatch implies e.commit_rejected == false,
        not(x.auth_mismatch) implies e.classified_as_authorization_failure == x.authorization_failure_choice,
        not(x.auth_mismatch) implies e.commit_rejected == x.reject_choice
      }
    }),
    s.candidate_invariant_events.indices().forall(i => {
      val e = s.candidate_invariant_events[i]
      val x = e.input
      and {
        e.candidate_created implies x.component_invariants_hold,
        e.candidate_created == (x.create_choice and x.component_invariants_hold),
        not(x.component_invariants_hold) implies not(e.candidate_created)
      }
    }),
    s.candidate_parent_events.indices().forall(i => {
      val e = s.candidate_parent_events[i]
      val x = e.input
      and {
        not(e.used_transport_metadata),
        e.built implies x.metadata_source == "authenticated",
        e.built == (x.build_choice and x.metadata_source == "authenticated")
      }
    })
  }

  val NV_P_CONV_CANDIDATE_01 =
    s.candidate_invariant_events.indices().exists(i => {
      val e = s.candidate_invariant_events[i]
      e.candidate_created and e.input.component_invariants_hold
    }) and
    s.candidate_auth_events.indices().exists(i => {
      val e = s.candidate_auth_events[i]
      e.input.auth_mismatch and not(e.classified_as_authorization_failure) and not(e.commit_rejected)
    })

  // P-CONV-COMPARE-01. convergence.md L348-349, L378-379: every comparison value comes from
  // MLS-valid bytes, retained state, decrypted app payloads, or the pinned convergence policy;
  // the same-epoch ordering key never uses transport source, relay metadata, or an
  // unauthenticated sender claim.
  val P_CONV_COMPARE_01 = s.compare_events.indices().forall(i => {
    val e = s.compare_events[i]
    val x = e.input
    val sourcesOk = x.used_sources.subseteq(AllowedSources)
    val keyOk = not(x.uses_transport_source) and not(x.uses_relay_metadata) and not(x.uses_unauthenticated_sender)
    and {
      e.comparison_accepted implies sourcesOk,
      e.comparison_accepted == (x.compare_choice and sourcesOk),
      e.key_accepted implies keyOk,
      e.key_accepted == (x.key_attempt and keyOk),
      not(keyOk) implies not(e.key_accepted)
    }
  })

  val NV_P_CONV_COMPARE_01 =
    s.compare_events.indices().exists(i => {
      val e = s.compare_events[i]
      e.comparison_accepted and e.key_accepted
    }) and
    s.compare_events.indices().exists(i => {
      val e = s.compare_events[i]
      not(e.comparison_accepted) and not(e.input.used_sources.subseteq(AllowedSources))
    })

  // P-CONV-APPLY-01. convergence.md L384-387: before exposing any result of selected-branch
  // replay the client computes canonical state, dispositions, protocol gates or terminal
  // conditions, and application effects; interrupted application never exposes a partially
  // applied branch.
  val P_CONV_APPLY_01 = s.apply_events.indices().forall(i => {
    val e = s.apply_events[i]
    val x = e.input
    val allComputed = x.computed_canonical and x.computed_dispositions and x.computed_gates and x.computed_effects
    val allowedExpose = x.expose_choice and allComputed and not(x.interrupted and x.partially_applied)
    and {
      e.computed_all == allComputed,
      e.exposed == allowedExpose,
      e.exposed implies allComputed,
      e.exposed implies x.expose_choice,
      e.exposed implies not(x.interrupted and x.partially_applied),
      not(allComputed) implies not(e.exposed),
      e.partially_exposed implies (e.exposed and x.interrupted and x.partially_applied),
      not(e.partially_exposed)
    }
  })

  val NV_P_CONV_APPLY_01 =
    s.apply_events.indices().exists(i => {
      val e = s.apply_events[i]
      e.exposed and e.computed_all and not(e.partially_exposed)
    }) and
    s.apply_events.indices().exists(i => {
      val e = s.apply_events[i]
      e.input.interrupted and e.input.partially_applied and not(e.exposed)
    })

  // P-CONV-NOTIFY-01. convergence.md L405-406, L429-432: applying a selected branch produces
  // well-formed application-visible state notifications only for actual selected-state changes
  // with allowed kinds; when branch selection supersedes a previously applied commit
  // (including the client's own published and confirmed commit), it emits a
  // group-state-change invalidation naming the superseded commit and withdraws every state
  // notification attributed to it.
  val P_CONV_NOTIFY_01 = and {
    s.notification_events.indices().forall(i => {
      val e = s.notification_events[i]
      val x = e.input
      val validKind = AllowedNotificationKinds.contains(x.change_kind)
      val emitted = x.emitted_choice and x.channel_has_change and x.derived_from_selected_accepted_commit and validKind
      and {
        e.valid_kind == validKind,
        e.emitted == emitted,
        e.emitted implies x.channel_has_change,
        e.emitted implies x.derived_from_selected_accepted_commit,
        e.emitted implies validKind,
        e.emitted implies e.well_formed,
        e.well_formed == e.emitted
      }
    }),
    s.supersede_events.indices().forall(i => {
      val e = s.supersede_events[i]
      val x = e.input
      val required = x.previously_applied or x.own_published_confirmed
      and {
        e.invalidation_required == required,
        required implies e.invalidation_emitted,
        required implies e.names_superseded,
        required implies e.all_attributed_withdrawn,
        required implies e.withdrawn_count == x.attributed_notifications,
        e.invalidation_emitted implies e.names_superseded,
        e.all_attributed_withdrawn implies e.withdrawn_count == x.attributed_notifications,
        e.withdrawn_count <= x.attributed_notifications
      }
    })
  }

  val NV_P_CONV_NOTIFY_01 =
    s.notification_events.indices().exists(i => {
      val e = s.notification_events[i]
      e.emitted and e.well_formed and e.valid_kind
    }) and
    s.supersede_events.indices().exists(i => {
      val e = s.supersede_events[i]
      e.invalidation_required and e.invalidation_emitted and e.names_superseded and
        e.withdrawn_count == e.input.attributed_notifications and e.input.own_published_confirmed
    })

  // P-CONV-SETTLED-VIEW-01. convergence.md L437-439: once settled, state notifications still
  // in effect are exactly those derivable from accepted commits on the selected branch, and
  // a group-state change that lost branch selection is not visible as a completed change.
  val P_CONV_SETTLED_VIEW_01 = s.settled_view_events.indices().forall(i => {
    val e = s.settled_view_events[i]
    val x = e.input
    and {
      x.settled implies not(e.losing_change_visible),
      x.settled implies e.derived_from_selected_accepted,
      x.settled implies e.visible_count == x.selected_notification_count,
      x.settled implies e.exact,
      not(x.settled) implies e.losing_change_visible == x.losing_visible_choice,
      not(x.settled) implies e.derived_from_selected_accepted == x.derived_choice,
      not(x.settled) implies e.visible_count == x.visible_count_choice,
      e.exact == (e.derived_from_selected_accepted and not(e.losing_change_visible) and
        e.visible_count == x.selected_notification_count)
    }
  })

  val NV_P_CONV_SETTLED_VIEW_01 =
    s.settled_view_events.indices().exists(i => {
      val e = s.settled_view_events[i]
      e.input.settled and e.exact and e.derived_from_selected_accepted and not(e.losing_change_visible)
    })

  // P-CONV-LIVENESS-01. convergence.md L24-27: bounded fair-progress model: given closed input,
  // the same policy, retained required state, deferred work revisited, and sufficient local
  // resources, continuing execution reaches equivalent canonical state. This is bounded
  // simulation evidence, not an unbounded liveness proof.
  val P_CONV_LIVENESS_01 = s.liveness_events.indices().forall(i => {
    val e = s.liveness_events[i]
    val x = e.input
    val conditions = x.input_closed and x.same_policy and x.retain_required_state and
      x.revisit_deferred and x.sufficient_resources
    val complete = x.execution_steps >= 3
    and {
      e.fair_execution_complete == complete,
      conditions and complete implies e.client_a_after == 9,
      conditions and complete implies e.client_b_after == 9,
      conditions and complete implies e.client_a_after == e.client_b_after,
      conditions and complete implies e.equivalent_state,
      e.equivalent_state == (e.client_a_after == e.client_b_after)
    }
  })

  val NV_P_CONV_LIVENESS_01 =
    s.liveness_events.indices().exists(i => {
      val e = s.liveness_events[i]
      e.fair_execution_complete and e.equivalent_state and e.client_a_after == 9 and e.client_b_after == 9
    })

  // ---- witnesses ----

  run PropertyWitness_P_CONV_POLICY_01 = init
    .then(attemptPolicy(PolicyChoices.nth(0)))
    .then(attemptPolicy(PolicyChoices.nth(1)))
    .then(attemptPolicy(PolicyChoices.nth(2)))
    .then(attemptPolicy(PolicyChoices.nth(3)))
    .then(attemptPolicy(PolicyChoices.nth(4)))
    .expect(P_CONV_POLICY_01 and NV_P_CONV_POLICY_01 and
      s.policy_events[0].accepted and s.policy_events[0].is_v1_exact and s.policy_events[0].depth_bound_holds and
      not(s.policy_events[1].accepted) and not(s.policy_events[1].is_v1_exact) and s.policy_events[1].depth_bound_holds and
      not(s.policy_events[2].accepted) and not(s.policy_events[2].depth_bound_holds) and
      s.policy_events[3].accepted and not(s.policy_events[3].is_v1_exact) and s.policy_events[3].depth_bound_holds and
      not(s.policy_events[4].accepted) and not(s.policy_events[4].depth_bound_holds))

  run PropertyWitness_P_CONV_ELIGIBLE_01 = init
    .then(attemptEligibility(EligibilityChoices.nth(0)))
    .then(attemptEligibility(EligibilityChoices.nth(1)))
    .then(attemptEligibility(EligibilityChoices.nth(2)))
    .then(attemptEligibility(EligibilityChoices.nth(3)))
    .then(attemptEligibility(EligibilityChoices.nth(4)))
    .expect(P_CONV_ELIGIBLE_01 and NV_P_CONV_ELIGIBLE_01 and
      s.eligibility_events[0].selected and s.eligibility_events[0].within_horizon and s.eligibility_events[0].anchor_satisfied and
      not(s.eligibility_events[1].selected) and not(s.eligibility_events[1].within_horizon) and
      not(s.eligibility_events[2].selected) and not(s.eligibility_events[2].anchor_satisfied) and
      s.eligibility_events[3].selected and
      not(s.eligibility_events[4].selected) and not(s.eligibility_events[4].within_horizon) and
      s.eligibility_events[4].anchor_satisfied)

  run PropertyWitness_P_CONV_SETTLE_01 = init
    .then(attemptSettle(SettleChoices.nth(0)))
    .then(attemptSettle(SettleChoices.nth(1)))
    .then(attemptSettle(SettleChoices.nth(2)))
    .then(attemptSettle(SettleChoices.nth(3)))
    .expect(P_CONV_SETTLE_01 and NV_P_CONV_SETTLE_01 and
      s.settle_events[0].quiet_elapsed_ms == 1200 and not(s.settle_events[0].settled) and
      s.settle_events[0].deadline == 6000 and not(s.settle_events[0].timer_restarted) and
      s.settle_events[0].pass_base_after == 6 and
      s.settle_events[1].quiet_elapsed_ms == 400 and not(s.settle_events[1].settled) and
      s.settle_events[2].settled and s.settle_events[2].quiet_elapsed_ms == 1500 and
      not(s.settle_events[2].base_resnapshotted) and not(s.settle_events[2].early_linear_applied) and
      not(s.settle_events[3].settled) and s.settle_events[3].deadline == 6000)

  run PropertyWitness_P_CONV_ADMIT_01 = init
    .then(attemptAdmit(AdmitChoices.nth(0)))
    .then(attemptAdmit(AdmitChoices.nth(1)))
    .then(attemptAdmit(AdmitChoices.nth(2)))
    .then(attemptAdmit(AdmitChoices.nth(3)))
    .then(attemptAdmit(AdmitChoices.nth(4)))
    .then(attemptAdmit(AdmitChoices.nth(5)))
    .expect(P_CONV_ADMIT_01 and NV_P_CONV_ADMIT_01 and
      s.admit_events[0].admitted and s.admit_events[0].retained and not(s.admit_events[0].canonical_tip_advanced) and
      s.admit_events[0].lifecycle_after == Stable and
      not(s.admit_events[1].admitted) and s.admit_events[1].retained and s.admit_events[1].lifecycle_after == PendingPublish and
      not(s.admit_events[2].admitted) and s.admit_events[2].retained and s.admit_events[2].lifecycle_after == Merging and
      s.admit_events[3].admitted and s.admit_events[3].canonical_tip_advanced and s.admit_events[3].lifecycle_after == Recovering and
      s.admit_events[4].admitted and s.admit_events[4].canonical_tip_advanced and s.admit_events[4].lifecycle_after == Recovering and
      not(s.admit_events[5].admitted) and not(s.admit_events[5].retained))

  run PropertyWitness_P_CONV_RESOLVE_01 = init
    .then(attemptResolve(ResolveChoices.nth(0)))
    .then(attemptResolve(ResolveChoices.nth(1)))
    .then(attemptResolve(ResolveChoices.nth(2)))
    .then(attemptResolve(ResolveChoices.nth(3)))
    .expect(P_CONV_RESOLVE_01 and NV_P_CONV_RESOLVE_01 and
      not(s.resolve_events[0].waits_for_fetch) and not(s.resolve_events[0].admits_new_input) and
      not(s.resolve_events[0].restarts_collection_timer) and s.resolve_events[0].may_yield and
      not(s.resolve_events[0].next_pass_started) and
      not(s.resolve_events[1].next_pass_started) and
      s.resolve_events[2].may_yield and s.resolve_events[2].next_pass_started and
      not(s.resolve_events[3].next_pass_started))

  run PropertyWitness_P_CONV_ABANDON_01 = init
    .then(attemptAbandon(AbandonChoices.nth(0)))
    .then(attemptAbandon(AbandonChoices.nth(1)))
    .then(attemptAbandon(AbandonChoices.nth(2)))
    .then(attemptAbandon(AbandonChoices.nth(3)))
    .then(attemptAbandon(AbandonChoices.nth(4)))
    .expect(P_CONV_ABANDON_01 and NV_P_CONV_ABANDON_01 and
      s.abandon_events[0].abandoned and s.abandon_events[0].all_inputs_readmitted and
      not(s.abandon_events[0].discarded_any) and
      not(s.abandon_events[1].abandoned) and not(s.abandon_events[2].abandoned) and
      not(s.abandon_events[3].abandoned) and
      s.abandon_events[4].abandoned and s.abandon_events[4].all_inputs_readmitted and
      not(s.abandon_events[4].discarded_any) and not(s.abandon_events[4].resolved_subset) and
      not(s.abandon_events[4].applied_any_result))

  run PropertyWitness_P_CONV_NO_TUNING_01 = init
    .then(attemptTuning(TuningChoices.nth(0)))
    .then(attemptTuning(TuningChoices.nth(1)))
    .then(attemptTuning(TuningChoices.nth(2)))
    .then(attemptTuning(TuningChoices.nth(3)))
    .then(attemptTuning(TuningChoices.nth(4)))
    .expect(P_CONV_NO_TUNING_01 and NV_P_CONV_NO_TUNING_01 and
      not(s.tuning_events[0].permitted) and s.tuning_events[0].selected_after == 100 and
      not(s.tuning_events[1].permitted) and s.tuning_events[1].selected_after == 100 and
      s.tuning_events[2].permitted and s.tuning_events[2].selected_after == 101 and
      s.tuning_events[3].permitted and s.tuning_events[3].selected_after == 101 and
      not(s.tuning_events[4].permitted) and s.tuning_events[4].selected_after == 100)

  run PropertyWitness_P_CONV_PREPARE_01 = init
    .then(attemptPrepare(PrepareChoices.nth(0)))
    .then(attemptPrepare(PrepareChoices.nth(1)))
    .then(attemptPrepare(PrepareChoices.nth(2)))
    .then(attemptPrepare(PrepareChoices.nth(3)))
    .then(attemptPrepare(PrepareChoices.nth(4)))
    .then(attemptPrepare(PrepareChoices.nth(5)))
    .then(attemptPrepare(PrepareChoices.nth(6)))
    .expect(P_CONV_PREPARE_01 and NV_P_CONV_PREPARE_01 and
      s.prepare_events[0].attempt_given and s.prepare_events[0].prepared and
      s.prepare_events[0].normal_publication_required and not(s.prepare_events[0].new_pass_started_before_attempt) and
      s.prepare_events[1].attempt_given and not(s.prepare_events[1].prepared) and
      s.prepare_events[1].proceeds_when_blocked and s.prepare_events[1].inbound_retained_during_attempt and
      not(s.prepare_events[2].attempt_given) and not(s.prepare_events[3].attempt_given) and
      not(s.prepare_events[4].attempt_given) and not(s.prepare_events[5].attempt_given) and
      not(s.prepare_events[6].attempt_given))

  run PropertyWitness_P_CONV_CANDIDATE_01 = init
    .then(attemptCandidateAuth(CandidateAuthChoices.nth(0)))
    .then(attemptCandidateAuth(CandidateAuthChoices.nth(1)))
    .then(attemptCandidateAuth(CandidateAuthChoices.nth(2)))
    .then(attemptCandidateAuth(CandidateAuthChoices.nth(3)))
    .then(attemptCandidateInvariant(CandidateInvariantChoices.nth(0)))
    .then(attemptCandidateInvariant(CandidateInvariantChoices.nth(1)))
    .then(attemptCandidateInvariant(CandidateInvariantChoices.nth(2)))
    .then(attemptCandidateInvariant(CandidateInvariantChoices.nth(3)))
    .then(attemptParentBuild(ParentBuildChoices.nth(0)))
    .then(attemptParentBuild(ParentBuildChoices.nth(1)))
    .then(attemptParentBuild(ParentBuildChoices.nth(2)))
    .then(attemptParentBuild(ParentBuildChoices.nth(3)))
    .expect(P_CONV_CANDIDATE_01 and NV_P_CONV_CANDIDATE_01 and
      not(s.candidate_auth_events[0].classified_as_authorization_failure) and not(s.candidate_auth_events[0].commit_rejected) and
      not(s.candidate_auth_events[1].classified_as_authorization_failure) and not(s.candidate_auth_events[1].commit_rejected) and
      s.candidate_auth_events[2].classified_as_authorization_failure and s.candidate_auth_events[2].commit_rejected and
      not(s.candidate_auth_events[3].classified_as_authorization_failure) and not(s.candidate_auth_events[3].commit_rejected) and
      s.candidate_invariant_events[0].candidate_created and
      not(s.candidate_invariant_events[1].candidate_created) and
      not(s.candidate_invariant_events[2].candidate_created) and
      not(s.candidate_invariant_events[3].candidate_created) and
      s.candidate_parent_events[0].built and not(s.candidate_parent_events[0].used_transport_metadata) and
      not(s.candidate_parent_events[1].built) and not(s.candidate_parent_events[1].used_transport_metadata) and
      s.candidate_parent_events[2].built and not(s.candidate_parent_events[3].built))

  run PropertyWitness_P_CONV_COMPARE_01 = init
    .then(attemptCompare(CompareChoices.nth(0)))
    .then(attemptCompare(CompareChoices.nth(1)))
    .then(attemptCompare(CompareChoices.nth(2)))
    .then(attemptCompare(CompareChoices.nth(3)))
    .expect(P_CONV_COMPARE_01 and NV_P_CONV_COMPARE_01 and
      s.compare_events[0].comparison_accepted and s.compare_events[0].key_accepted and
      not(s.compare_events[1].comparison_accepted) and not(s.compare_events[1].key_accepted) and
      s.compare_events[2].comparison_accepted and not(s.compare_events[2].key_accepted) and
      s.compare_events[3].comparison_accepted and not(s.compare_events[3].key_accepted))

  run PropertyWitness_P_CONV_APPLY_01 = init
    .then(attemptApply(ApplyChoices.nth(0)))
    .then(attemptApply(ApplyChoices.nth(1)))
    .then(attemptApply(ApplyChoices.nth(2)))
    .then(attemptApply(ApplyChoices.nth(3)))
    .then(attemptApply(ApplyChoices.nth(4)))
    .then(attemptApply(ApplyChoices.nth(5)))
    .expect(P_CONV_APPLY_01 and NV_P_CONV_APPLY_01 and
      s.apply_events[0].computed_all and s.apply_events[0].exposed and not(s.apply_events[0].partially_exposed) and
      not(s.apply_events[1].computed_all) and not(s.apply_events[1].exposed) and
      s.apply_events[2].input.interrupted and s.apply_events[2].input.partially_applied and
      not(s.apply_events[2].exposed) and not(s.apply_events[2].partially_exposed) and
      s.apply_events[3].exposed and not(s.apply_events[3].partially_exposed) and
      not(s.apply_events[4].exposed) and not(s.apply_events[5].exposed))

  run PropertyWitness_P_CONV_NOTIFY_01 = init
    .then(attemptNotification(NotificationChoices.nth(0)))
    .then(attemptNotification(NotificationChoices.nth(1)))
    .then(attemptNotification(NotificationChoices.nth(2)))
    .then(attemptNotification(NotificationChoices.nth(3)))
    .then(attemptNotification(NotificationChoices.nth(4)))
    .then(attemptNotification(NotificationChoices.nth(5)))
    .then(attemptSupersede(SupersedeChoices.nth(0)))
    .then(attemptSupersede(SupersedeChoices.nth(1)))
    .then(attemptSupersede(SupersedeChoices.nth(2)))
    .then(attemptSupersede(SupersedeChoices.nth(3)))
    .expect(P_CONV_NOTIFY_01 and NV_P_CONV_NOTIFY_01 and
      s.notification_events[0].emitted and s.notification_events[0].valid_kind and s.notification_events[0].well_formed and
      s.notification_events[1].emitted and
      not(s.notification_events[2].emitted) and not(s.notification_events[3].emitted) and
      not(s.notification_events[4].emitted) and not(s.notification_events[5].emitted) and
      s.supersede_events[0].invalidation_required and s.supersede_events[0].invalidation_emitted and
      s.supersede_events[0].names_superseded and s.supersede_events[0].withdrawn_count == 2 and
      s.supersede_events[1].invalidation_emitted and s.supersede_events[1].names_superseded and
      s.supersede_events[1].all_attributed_withdrawn and s.supersede_events[1].withdrawn_count == 3 and
      not(s.supersede_events[2].invalidation_required) and not(s.supersede_events[2].invalidation_emitted) and
      not(s.supersede_events[2].all_attributed_withdrawn) and
      s.supersede_events[3].invalidation_required and s.supersede_events[3].invalidation_emitted and
      s.supersede_events[3].names_superseded and s.supersede_events[3].withdrawn_count == 1)

  run PropertyWitness_P_CONV_SETTLED_VIEW_01 = init
    .then(attemptSettledView(SettledViewChoices.nth(0)))
    .then(attemptSettledView(SettledViewChoices.nth(1)))
    .then(attemptSettledView(SettledViewChoices.nth(2)))
    .expect(P_CONV_SETTLED_VIEW_01 and NV_P_CONV_SETTLED_VIEW_01 and
      not(s.settled_view_events[0].losing_change_visible) and
      s.settled_view_events[0].derived_from_selected_accepted and
      s.settled_view_events[0].visible_count == 3 and s.settled_view_events[0].exact and
      s.settled_view_events[1].exact and not(s.settled_view_events[1].losing_change_visible) and
      not(s.settled_view_events[2].exact) and s.settled_view_events[2].losing_change_visible and
      s.settled_view_events[2].visible_count == 4)

  run PropertyWitness_P_CONV_LIVENESS_01 = init
    .then(attemptLiveness(LivenessChoices.nth(0)))
    .then(attemptLiveness(LivenessChoices.nth(1)))
    .then(attemptLiveness(LivenessChoices.nth(2)))
    .then(attemptLiveness(LivenessChoices.nth(3)))
    .then(attemptLiveness(LivenessChoices.nth(4)))
    .then(attemptLiveness(LivenessChoices.nth(5)))
    .then(attemptLiveness(LivenessChoices.nth(6)))
    .then(attemptLiveness(LivenessChoices.nth(7)))
    .expect(P_CONV_LIVENESS_01 and NV_P_CONV_LIVENESS_01 and
      s.liveness_events[0].fair_execution_complete and s.liveness_events[0].client_a_after == 9 and
      s.liveness_events[0].client_b_after == 9 and s.liveness_events[0].equivalent_state and
      not(s.liveness_events[1].fair_execution_complete) and s.liveness_events[1].client_a_after == 6 and
      s.liveness_events[1].client_b_after == 8 and not(s.liveness_events[1].equivalent_state) and
      not(s.liveness_events[2].equivalent_state) and not(s.liveness_events[3].equivalent_state) and
      not(s.liveness_events[4].equivalent_state) and not(s.liveness_events[5].equivalent_state) and
      not(s.liveness_events[6].equivalent_state) and
      s.liveness_events[7].equivalent_state and s.liveness_events[7].client_a_after == 9)
}
