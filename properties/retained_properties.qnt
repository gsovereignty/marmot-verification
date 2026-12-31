// Retained-history properties. Each predicate is a set of one-directional upstream
// statements over observable state (commit inputs, recorded dispositions/categories,
// lifecycle, tips); none calls lateCommitCategory/lateCommitDisposition/reclassifyAt.
// The policy constants are written as the literals pinned upstream
// (max_rewind_commits = 5, app_payload_past_epoch_limit = 5).
module retained_history_properties {
  import types.* from "../protocol/types"
  import retained_history.* from "../protocol/retained_history"

  def judged: Set[int] = s.dispositions.keys()
  def cat(id: int): str = s.categories.get(id)
  def disp(id: int): str = s.dispositions.get(id)

  // P-RET-ANCHOR-01. retained-history.md L53-65, convergence.md L441-444.
  val P_RET_ANCHOR_01 = and {
    // L55-56: older than the retained anchor -> stale, reported BeyondAnchor.
    judged.forall(id => s.commits.get(id).source_epoch < s.anchor implies
      (disp(id) == Stale and cat(id) == BeyondAnchor)),
    judged.forall(id => cat(id) == BeyondAnchor implies s.commits.get(id).source_epoch < s.anchor),
    // L57-58, L60-65: MissingRetainedAnchor only for lost storage, only inside the
    // rollback horizon, never for a mere missing parent.
    judged.forall(id => cat(id) == MissingRetainedAnchor implies and {
      s.commits.get(id).retained_state_lost,
      s.commits.get(id).source_epoch >= s.anchor,
      s.eval_base.get(id) - s.commits.get(id).source_epoch <= 5,
      disp(id) == Deferred,
      s.lifecycle == Unrecoverable
    }),
    // lost storage inside the horizon is always reported
    judged.forall(id => {
      val c = s.commits.get(id)
      (c.retained_state_lost and c.source_epoch >= s.anchor and s.eval_base.get(id) - c.source_epoch <= 5)
        implies cat(id) == MissingRetainedAnchor
    }),
    // Unrecoverable has exactly this cause, and canonical state is unchanged afterwards.
    s.lifecycle == Unrecoverable implies judged.exists(id => cat(id) == MissingRetainedAnchor),
    s.lifecycle == Unrecoverable implies s.canonical_tip == s.tip_when_unrecoverable,
    s.lifecycle == Stable or s.lifecycle == Unrecoverable
  }

  // Unrecoverable reached, AND a lost-storage commit outside the horizon that was not
  // reported as MissingRetainedAnchor.
  val NV_P_RET_ANCHOR_01 =
    s.lifecycle == Unrecoverable and
    judged.exists(id => s.commits.get(id).retained_state_lost and cat(id) == "outside_rollback_horizon")

  // P-RET-APPWIN-01. retained-history.md L72-84, convergence.md L253-255.
  val P_RET_APPWIN_01 = and {
    // delivered: not a future epoch and inside the window at the canonical tip used
    s.delivered.forall(id => {
      val m = s.appMsgs.get(id)
      val ref = s.deliveredRefTip.get(id)
      m.mls_epoch <= ref and ref - m.mls_epoch <= 5 and ref <= s.canonical_tip
    }),
    // expired: outside the window (the tip only grows, so this still holds now)
    s.expired.forall(id => s.canonical_tip - s.appMsgs.get(id).mls_epoch > 5),
    s.delivered.intersect(s.expired) == Set(),
    // witness counting: the counted epochs are exactly the branch epochs that lie within
    // five epochs of the candidate tip
    s.witnesses.keys().forall(id => {
      val w = s.witnesses.get(id)
      val countable = (w.fork_epoch + 1).to(w.candidate_tip).intersect((w.candidate_tip - 5).to(w.candidate_tip))
      w.counted == countable.contains(w.mls_epoch)
    })
  }

  val NV_P_RET_APPWIN_01 =
    s.expired.size() > 0 and s.delivered.size() > 0 and
    s.witnesses.keys().exists(id => {
      val w = s.witnesses.get(id)
      not(w.counted) and w.mls_epoch > w.fork_epoch and w.mls_epoch <= w.candidate_tip
    })

  // P-RET-RECLASS-01. convergence.md L212-226 (deferred expiry on the live canonical tip)
  // and L275-279 (a retained losing branch is stale once the live tip moves its
  // fork_epoch outside the horizon).
  val P_RET_RECLASS_01 = and {
    judged.forall(id => (disp(id) == Deferred and cat(id) != MissingRetainedAnchor) implies
      s.canonical_tip - s.commits.get(id).source_epoch <= 5),
    judged.forall(id => disp(id) == Accepted implies and {
      s.canonical_tip - s.commits.get(id).fork_epoch <= 5,
      s.commits.get(id).fork_epoch >= s.anchor,
      s.commits.get(id).parent_present
    }),
    s.deferred == judged.filter(id => disp(id) == Deferred),
    s.stale == judged.filter(id => disp(id) == Stale),
    s.pass_base <= s.canonical_tip,
    judged.forall(id => s.eval_base.get(id) <= s.canonical_tip)
  }

  val NV_P_RET_RECLASS_01 =
    judged.exists(id => cat(id) == "ineligible_live_tip") and
    judged.exists(id => cat(id) == "deferred_expired" and s.eval_base.get(id) - s.commits.get(id).source_epoch <= 5)

  pure def hc(id: int, source: int, fork: int, parent: bool, lost: bool): HistCommit =
    { id: id, source_epoch: source, fork_epoch: fork, parent_present: parent, retained_state_lost: lost }

  // Input/output table at anchor 1, canonical tip 6 (then 8):
  //   source 0                      -> stale / BeyondAnchor
  //   source 5, parent missing      -> deferred (transport gap, stays Stable)
  //   source 5, state lost (tip 6)  -> deferred / MissingRetainedAnchor, Unrecoverable
  //   source 2, state lost (tip 8)  -> stale / outside horizon (8 - 2 > 5), NOT Unrecoverable
  // and after Unrecoverable the tip cannot advance.
  run PropertyWitness_P_RET_ANCHOR_01 = init
    .then(addCommit(hc(50, 5, 1, false, false)))
    .then(addCommit(hc(51, 0, 1, true, false)))
    .then(addCommit(hc(52, 2, 2, true, true)))
    .then(addCommit(hc(53, 5, 5, true, true)))
    .then(enqueueCommit(50)).then(enqueueCommit(51))
    .then(advanceTip(8))
    .then(enqueueCommit(52))
    .then(all { assert(s.lifecycle == Stable and s.categories.get(52) == "outside_rollback_horizon" and s.stale.contains(52)), s' = s })
    .then(enqueueCommit(53))
    .then(advanceTip(9))
    .expect(P_RET_ANCHOR_01 and NV_P_RET_ANCHOR_01 and
      s.deferred.contains(50) and s.categories.get(51) == BeyondAnchor and s.stale.contains(51) and
      s.dispositions.get(53) == Deferred and s.categories.get(53) == MissingRetainedAnchor and
      s.lifecycle == Unrecoverable and s.canonical_tip == 8 and
      lateCommitCategory(hc(1, 5, 5, false, false), 1, 8, 8) == Deferred)

  // Commit 50 (source 5, parent missing) expires when the live tip reaches 11 (11 - 5 > 5).
  // Commit 54 (fork 3) is an eligible candidate at tip 6 and ages out at tip 9 (9 - 3 > 5),
  // while candidate 55 (fork 5) survives until tip 11.
  run PropertyWitness_P_RET_RECLASS_01 = init
    .then(addCommit(hc(50, 5, 5, false, false)))
    .then(addCommit(hc(54, 4, 3, true, false)))
    .then(addCommit(hc(55, 5, 5, true, false)))
    .then(enqueueCommit(50)).then(enqueueCommit(54)).then(enqueueCommit(55))
    .then(all { assert(s.dispositions.get(54) == Accepted and s.dispositions.get(55) == Accepted and s.pass_base == 6), s' = s })
    .then(advanceTip(9))
    .then(all { assert(s.stale == Set(54) and s.categories.get(54) == "ineligible_live_tip" and
      s.dispositions.get(55) == Accepted and s.deferred == Set(50) and s.pass_base == 9), s' = s })
    .then(advanceTip(11))
    .expect(P_RET_RECLASS_01 and NV_P_RET_RECLASS_01 and s.stale == Set(50, 54, 55) and s.deferred == Set() and
      s.dispositions.get(50) == Stale and s.categories.get(50) == "deferred_expired")

  // Delivery at canonical tip 8: epoch 2 expires (8 - 2 > 5), epoch 3 is delivered
  // (8 - 3 = 5), epoch 9 stays pending. Witness table for candidate tip 8, fork 1:
  // epoch 2 not counted, epoch 3 counted, epoch 1 (= fork) not counted.
  run PropertyWitness_P_RET_APPWIN_01 = init
    .then(addAppMsg({ id: 50, mls_epoch: 2 }))
    .then(addAppMsg({ id: 51, mls_epoch: 3 }))
    .then(addAppMsg({ id: 52, mls_epoch: 9 }))
    .then(advanceTip(8))
    .then(deliverMsg(50)).then(deliverMsg(51)).then(deliverMsg(52))
    .then(recordWitness({ id: 60, mls_epoch: 2, candidate_tip: 8, fork_epoch: 1, counted: false }))
    .then(recordWitness({ id: 61, mls_epoch: 3, candidate_tip: 8, fork_epoch: 1, counted: false }))
    .then(recordWitness({ id: 62, mls_epoch: 1, candidate_tip: 6, fork_epoch: 1, counted: false }))
    .expect(P_RET_APPWIN_01 and NV_P_RET_APPWIN_01 and
      s.expired == Set(50) and s.delivered == Set(51) and s.deliveredRefTip.get(51) == 8 and
      not(s.witnesses.get(60).counted) and s.witnesses.get(61).counted and not(s.witnesses.get(62).counted))

  run PropertyWitness_P_RET_FORK_HORIZON_01 = init
    .then(addCommit(hc(71, 5, 0, true, false)))
    .then(enqueueCommit(71))
    .expect(P_RET_ANCHOR_01 and s.dispositions.get(71) == Stale and s.categories.get(71) == "outside_rollback_horizon" and s.stale.contains(71))

  // ---- retained-history event-template properties (retained-history.md L14-L98) ----

  // P-RET-STORE-01. retained-history.md L14: a client must retain enough state to replay
  // candidate branches inside the group's rollback horizon.
  val P_RET_STORE_01 = s.store_events.indices().forall(i => {
    val e = s.store_events[i]
    val x = e.input
    val within = x.canonical_tip - x.fork_epoch <= 5 and x.fork_epoch >= x.retained_anchor
    val needed = x.needs_replay_inside_horizon and within
    and {
      e.within_horizon == within,
      e.needed == needed,
      e.needed implies e.retained_enough,
      e.needed implies e.replayable,
      e.retained_enough == (if (needed) true else x.state_retained_choice),
      e.replayable == e.retained_enough
    }
  })

  val NV_P_RET_STORE_01 =
    s.store_events.indices().exists(i => {
      val e = s.store_events[i]
      e.needed and e.retained_enough and e.replayable and not(e.input.state_retained_choice)
    })

  // P-RET-MATERIAL-01. retained-history.md L37, L43-L44: retained cryptographic material is
  // available only for a function in the table; exporter values only while the owning
  // transport/feature has an in-window use, or derived on demand from retained MLS state;
  // material with no remaining function must not remain available merely because a
  // whole-state snapshot stores it.
  val P_RET_MATERIAL_01 = s.material_events.indices().forall(i => {
    val e = s.material_events[i]
    val x = e.input
    val usable = if (x.material_kind == "exporter_stored") x.owning_use_in_window else (if (x.material_kind == "exporter_derived_on_demand") x.derived_from_mls_state_available and x.needed_now else x.function_remaining)
    and {
      e.retention_permitted == usable,
      e.available_to_processing implies e.retention_permitted,
      e.available_to_processing == (x.available_choice and usable),
      e.release_required == not(usable),
      x.snapshot_contains_material and not(usable) implies not(e.available_to_processing),
      not(usable) implies e.release_required
    }
  })

  val NV_P_RET_MATERIAL_01 =
    s.material_events.indices().exists(i => {
      val e = s.material_events[i]
      e.available_to_processing and e.retention_permitted and e.input.material_kind == "exporter_derived_on_demand"
    })

  // P-RET-LATE-01. retained-history.md L52: a late commit whose source epoch is at or after
  // the retained anchor may be replayed during convergence; a commit older than the anchor
  // is not replayed (existing P-RET-ANCHOR-01 assigns stale/BeyondAnchor).
  val P_RET_LATE_01 = s.late_replay_events.indices().forall(i => {
    val e = s.late_replay_events[i]
    val x = e.input
    val eligible = x.source_epoch >= x.retained_anchor
    and {
      e.source_at_or_after_anchor == eligible,
      e.replay_permitted implies e.source_at_or_after_anchor,
      e.replay_permitted implies x.replay_choice,
      not(eligible) implies not(e.replay_permitted),
      eligible and x.replay_choice implies e.replay_permitted
    }
  })

  val NV_P_RET_LATE_01 =
    s.late_replay_events.indices().exists(i => {
      val e = s.late_replay_events[i]
      e.replay_permitted and e.source_at_or_after_anchor and e.input.replay_choice
    })

  // P-RET-FUTURE-01. retained-history.md L81-L82: an MLS application message for a future
  // candidate epoch may remain deferred until convergence selects a branch that can decrypt
  // its Marmot app payload or until the message expires; it is not delivered early.
  val P_RET_FUTURE_01 = s.future_events.indices().forall(i => {
    val e = s.future_events[i]
    val x = e.input
    val future = x.message_epoch > x.canonical_tip
    val deferred = future and not(x.selected_branch_decrypts) and not(x.expired)
    and {
      e.is_future_epoch == future,
      e.deferred == deferred,
      e.deferred implies e.is_future_epoch,
      e.deferred implies not(e.delivered),
      e.delivered implies not(x.expired),
      e.delivered implies (not(e.is_future_epoch) or x.selected_branch_decrypts),
      e.is_future_epoch and not(x.selected_branch_decrypts) and not(x.expired) implies not(e.delivered),
      e.expired == x.expired
    }
  })

  val NV_P_RET_FUTURE_01 =
    s.future_events.indices().exists(i => {
      val e = s.future_events[i]
      e.deferred and e.is_future_epoch and not(e.delivered)
    })

  // P-RET-PRUNE-01. retained-history.md L91-L98: after a settled selected branch a client
  // may prune retained states older than the rollback horizon; pruning must not remove
  // retained state still needed to resolve an active PendingPublish, Merging, Recovering,
  // or Unrecoverable state; when state whose release condition is reached is pruned the
  // cryptographic material is released too.
  val P_RET_PRUNE_01 = s.prune_events.indices().forall(i => {
    val e = s.prune_events[i]
    val x = e.input
    val active = x.active_lifecycle == PendingPublish or x.active_lifecycle == Merging or
      x.active_lifecycle == Recovering or x.active_lifecycle == Unrecoverable
    val blocked = x.needed_for_active_state or active
    val eligible = x.settled_selected_branch and x.state_older_than_horizon and not(blocked)
    and {
      e.eligible_for_pruning == eligible,
      e.blocked_by_active_state == blocked,
      e.pruned == (x.prune_choice and eligible),
      e.pruned implies x.settled_selected_branch,
      e.pruned implies x.state_older_than_horizon,
      e.pruned implies not(e.blocked_by_active_state),
      e.blocked_by_active_state and x.prune_choice implies not(e.pruned),
      e.pruned and x.release_condition_reached implies e.crypto_released,
      not(e.pruned) implies e.crypto_released == x.crypto_release_choice,
      e.pruned and not(x.release_condition_reached) implies e.crypto_released == x.crypto_release_choice
    }
  })

  val NV_P_RET_PRUNE_01 =
    s.prune_events.indices().exists(i => {
      val e = s.prune_events[i]
      e.pruned and e.crypto_released and e.input.release_condition_reached and
        not(e.input.crypto_release_choice) and e.eligible_for_pruning
    })

  // ---- retained-history event-template witnesses ----

  run PropertyWitness_P_RET_STORE_01 = init
    .then(attemptStore(StoreChoices.nth(0)))
    .then(attemptStore(StoreChoices.nth(1)))
    .then(attemptStore(StoreChoices.nth(2)))
    .then(attemptStore(StoreChoices.nth(3)))
    .then(attemptStore(StoreChoices.nth(4)))
    .expect(P_RET_STORE_01 and NV_P_RET_STORE_01 and
      s.store_events[0].within_horizon and s.store_events[0].needed and
      s.store_events[0].retained_enough and s.store_events[0].replayable and
      not(s.store_events[1].within_horizon) and not(s.store_events[1].needed) and
      not(s.store_events[1].retained_enough) and
      not(s.store_events[2].within_horizon) and not(s.store_events[2].needed) and
      s.store_events[3].within_horizon and not(s.store_events[3].needed) and
      s.store_events[3].retained_enough and
      s.store_events[4].needed and s.store_events[4].retained_enough)

  run PropertyWitness_P_RET_MATERIAL_01 = init
    .then(attemptMaterial(MaterialChoices.nth(0)))
    .then(attemptMaterial(MaterialChoices.nth(1)))
    .then(attemptMaterial(MaterialChoices.nth(2)))
    .then(attemptMaterial(MaterialChoices.nth(3)))
    .then(attemptMaterial(MaterialChoices.nth(4)))
    .then(attemptMaterial(MaterialChoices.nth(5)))
    .then(attemptMaterial(MaterialChoices.nth(6)))
    .then(attemptMaterial(MaterialChoices.nth(7)))
    .expect(P_RET_MATERIAL_01 and NV_P_RET_MATERIAL_01 and
      s.material_events[0].retention_permitted and s.material_events[0].available_to_processing and
      not(s.material_events[1].retention_permitted) and not(s.material_events[1].available_to_processing) and
      s.material_events[1].release_required and
      not(s.material_events[2].available_to_processing) and s.material_events[2].release_required and
      s.material_events[3].available_to_processing and
      not(s.material_events[4].available_to_processing) and s.material_events[4].release_required and
      s.material_events[5].available_to_processing and
      not(s.material_events[6].available_to_processing) and
      not(s.material_events[7].available_to_processing))

  run PropertyWitness_P_RET_LATE_01 = init
    .then(attemptLateReplay(LateReplayChoices.nth(0)))
    .then(attemptLateReplay(LateReplayChoices.nth(1)))
    .then(attemptLateReplay(LateReplayChoices.nth(2)))
    .then(attemptLateReplay(LateReplayChoices.nth(3)))
    .expect(P_RET_LATE_01 and NV_P_RET_LATE_01 and
      s.late_replay_events[0].source_at_or_after_anchor and s.late_replay_events[0].replay_permitted and
      not(s.late_replay_events[1].source_at_or_after_anchor) and not(s.late_replay_events[1].replay_permitted) and
      s.late_replay_events[2].source_at_or_after_anchor and s.late_replay_events[2].replay_permitted and
      s.late_replay_events[3].source_at_or_after_anchor and not(s.late_replay_events[3].replay_permitted))

  run PropertyWitness_P_RET_FUTURE_01 = init
    .then(attemptFuture(FutureChoices.nth(0)))
    .then(attemptFuture(FutureChoices.nth(1)))
    .then(attemptFuture(FutureChoices.nth(2)))
    .then(attemptFuture(FutureChoices.nth(3)))
    .then(attemptFuture(FutureChoices.nth(4)))
    .then(attemptFuture(FutureChoices.nth(5)))
    .expect(P_RET_FUTURE_01 and NV_P_RET_FUTURE_01 and
      s.future_events[0].is_future_epoch and s.future_events[0].deferred and
      not(s.future_events[0].delivered) and not(s.future_events[0].expired) and
      s.future_events[1].is_future_epoch and not(s.future_events[1].deferred) and s.future_events[1].delivered and
      s.future_events[2].is_future_epoch and not(s.future_events[2].deferred) and
      not(s.future_events[2].delivered) and s.future_events[2].expired and
      not(s.future_events[3].is_future_epoch) and s.future_events[3].delivered and
      not(s.future_events[4].is_future_epoch) and s.future_events[4].delivered and
      s.future_events[5].deferred and not(s.future_events[5].delivered))

  run PropertyWitness_P_RET_PRUNE_01 = init
    .then(attemptPrune(PruneChoices.nth(0)))
    .then(attemptPrune(PruneChoices.nth(1)))
    .then(attemptPrune(PruneChoices.nth(2)))
    .then(attemptPrune(PruneChoices.nth(3)))
    .then(attemptPrune(PruneChoices.nth(4)))
    .then(attemptPrune(PruneChoices.nth(5)))
    .then(attemptPrune(PruneChoices.nth(6)))
    .then(attemptPrune(PruneChoices.nth(7)))
    .then(attemptPrune(PruneChoices.nth(8)))
    .expect(P_RET_PRUNE_01 and NV_P_RET_PRUNE_01 and
      s.prune_events[0].eligible_for_pruning and s.prune_events[0].pruned and
      s.prune_events[0].crypto_released and not(s.prune_events[0].blocked_by_active_state) and
      not(s.prune_events[1].eligible_for_pruning) and not(s.prune_events[1].pruned) and
      not(s.prune_events[2].eligible_for_pruning) and not(s.prune_events[2].pruned) and
      s.prune_events[3].blocked_by_active_state and not(s.prune_events[3].pruned) and
      s.prune_events[4].blocked_by_active_state and not(s.prune_events[4].pruned) and
      s.prune_events[5].blocked_by_active_state and not(s.prune_events[5].pruned) and
      s.prune_events[6].blocked_by_active_state and not(s.prune_events[6].pruned) and
      s.prune_events[7].blocked_by_active_state and not(s.prune_events[7].pruned) and
      s.prune_events[8].eligible_for_pruning and not(s.prune_events[8].pruned))
}
