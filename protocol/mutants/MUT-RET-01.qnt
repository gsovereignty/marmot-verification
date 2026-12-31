// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S2 — retained anchor, rollback horizon, missing material, late
// commits, and app-payload window.
module retained_history {
  var tip: int
  var anchor: int
  var lifecycle: int // 0 Stable, 4 Unrecoverable
  var missingMaterial: bool
  var outcome: int // 0 none, 1 accepted, 2 stale_beyond_anchor, 3 missing_retained_anchor, 4 deferred_parent, 5 stale_window, 6 deferred_future, 7 accepted_payload, 8 repair
  var deferredCommits: Set[int]
  var deliveredPayloads: Set[int]
  var stalePayloads: Set[int]
  var deferredPayloads: Set[int]

  pure val maxTip = 7
  pure val maxRewind = 5
  pure val appWindow = 5

  action init = all {
    tip' = 5,
    anchor' = 0,
    lifecycle' = 0,
    missingMaterial' = false,
    outcome' = 0,
    deferredCommits' = Set(),
    deliveredPayloads' = Set(),
    stalePayloads' = Set(),
    deferredPayloads' = Set(),
  }

  action advanceTip = all {
    tip < maxTip,
    lifecycle != 4,
    not(missingMaterial),
    outcome' = 0,
    tip' = tip + 1,
    anchor' = if (tip + 1 - maxRewind > anchor) tip + 1 - maxRewind else anchor,
    lifecycle' = lifecycle,
    missingMaterial' = missingMaterial,
    deferredCommits' = deferredCommits,
    deliveredPayloads' = deliveredPayloads,
    stalePayloads' = stalePayloads,
    deferredPayloads' = deferredPayloads,
  }

  action acceptCommitInsideAnchor = all {
    lifecycle != 4,
    not(missingMaterial),
    outcome' = 1,
    tip' = tip,
    anchor' = anchor,
    lifecycle' = lifecycle,
    missingMaterial' = missingMaterial,
    deferredCommits' = deferredCommits,
    deliveredPayloads' = deliveredPayloads,
    stalePayloads' = stalePayloads,
    deferredPayloads' = deferredPayloads,
  }

  // Source epoch older than retained anchor: stale BeyondAnchor.
  action rejectBeyondAnchor = all {
    lifecycle != 4,
    anchor > 0,
    outcome' = 2,
    tip' = tip,
    anchor' = anchor,
    lifecycle' = lifecycle,
    missingMaterial' = missingMaterial,
    deferredCommits' = deferredCommits,
    deliveredPayloads' = deliveredPayloads,
    stalePayloads' = stalePayloads,
    deferredPayloads' = deferredPayloads,
  }

  // Missing retained state inside the horizon is storage loss -> Unrecoverable.
  action missingRetainedAnchor = all {
    lifecycle != 4,
    outcome' = 3,
    tip' = tip,
    anchor' = anchor,
    lifecycle' = 0,
    missingMaterial' = true,
    deferredCommits' = deferredCommits,
    deliveredPayloads' = deliveredPayloads,
    stalePayloads' = stalePayloads,
    deferredPayloads' = deferredPayloads,
  }

  // Missing parent state is a transport gap: deferred, not Unrecoverable.
  action missingParentDeferred = all {
    lifecycle != 4,
    not(missingMaterial),
    outcome' = 4,
    tip' = tip,
    anchor' = anchor,
    lifecycle' = lifecycle,
    missingMaterial' = missingMaterial,
    deferredCommits' = deferredCommits.union(Set(1)),
    deliveredPayloads' = deliveredPayloads,
    stalePayloads' = stalePayloads,
    deferredPayloads' = deferredPayloads,
  }

  action deliverPayloadInsideWindow = all {
    lifecycle != 4,
    not(missingMaterial),
    tip - 2 <= appWindow,
    outcome' = 7,
    tip' = tip,
    anchor' = anchor,
    lifecycle' = lifecycle,
    missingMaterial' = missingMaterial,
    deferredCommits' = deferredCommits,
    deliveredPayloads' = deliveredPayloads.union(Set(2)),
    stalePayloads' = stalePayloads,
    deferredPayloads' = deferredPayloads,
  }

  action expirePayloadOutsideWindow = all {
    tip - 0 > appWindow,
    outcome' = 5,
    tip' = tip,
    anchor' = anchor,
    lifecycle' = lifecycle,
    missingMaterial' = missingMaterial,
    deferredCommits' = deferredCommits,
    deliveredPayloads' = deliveredPayloads,
    stalePayloads' = stalePayloads.union(Set(0)),
    deferredPayloads' = deferredPayloads,
  }

  action deferFuturePayload = all {
    outcome' = 6,
    tip' = tip,
    anchor' = anchor,
    lifecycle' = lifecycle,
    missingMaterial' = missingMaterial,
    deferredCommits' = deferredCommits,
    deliveredPayloads' = deliveredPayloads,
    stalePayloads' = stalePayloads,
    deferredPayloads' = deferredPayloads.union(Set(7)),
  }

  action repair = all {
    lifecycle == 4,
    outcome' = 8,
    tip' = tip,
    anchor' = anchor,
    lifecycle' = 0,
    missingMaterial' = false,
    deferredCommits' = deferredCommits,
    deliveredPayloads' = deliveredPayloads,
    stalePayloads' = stalePayloads,
    deferredPayloads' = deferredPayloads,
  }

  action step = any {
    advanceTip, acceptCommitInsideAnchor, rejectBeyondAnchor,
    missingRetainedAnchor, missingParentDeferred, deliverPayloadInsideWindow,
    expirePayloadOutsideWindow, deferFuturePayload, repair,
  }

  val AnchorWithinHorizon = anchor >= 0 and anchor <= tip and tip - anchor <= maxRewind
  val MissingIsUnrecoverable = missingMaterial == (lifecycle == 4)
  val UnrecoverableBlocksCanonicalAdvance = (lifecycle == 4 implies missingMaterial)
  val PayloadWindowBound = deliveredPayloads.forall(e => tip - e <= appWindow and e <= tip)
  val DeferredParentNotUnrecoverable = (deferredCommits.size() > 0 implies lifecycle != 4 or missingMaterial)
  val StaleAndDeliveredDisjoint = stalePayloads.forall(v => not(v.in(deliveredPayloads)))
  val DeferredAndDeliveredDisjoint = deferredPayloads.forall(v => not(v.in(deliveredPayloads)))
  val AllInvariants = all {
    AnchorWithinHorizon,
    MissingIsUnrecoverable,
    UnrecoverableBlocksCanonicalAdvance,
    PayloadWindowBound,
    DeferredParentNotUnrecoverable,
    StaleAndDeliveredDisjoint,
    DeferredAndDeliveredDisjoint,
  }

  run WitnessPruneAnchor = init.then(advanceTip).then(advanceTip)
    .expect(tip == 7 and anchor == 2)
  run WitnessLateCommitStale = init.then(advanceTip).then(advanceTip).then(rejectBeyondAnchor)
    .expect(outcome == 2 and lifecycle == 0)
  run WitnessMissingMaterialUnrecoverable = init.then(missingRetainedAnchor)
    .expect(lifecycle == 4 and missingMaterial and outcome == 3)
  run WitnessMissingParentDeferred = init.then(missingParentDeferred)
    .expect(lifecycle == 0 and not(missingMaterial) and 1.in(deferredCommits))
  run WitnessPayloadInsideWindow = init.then(deliverPayloadInsideWindow)
    .expect(2.in(deliveredPayloads))
  run WitnessPayloadExpired = init.then(advanceTip).then(advanceTip).then(expirePayloadOutsideWindow)
    .expect(0.in(stalePayloads) and outcome == 5)
  run WitnessFuturePayloadDeferred = init.then(deferFuturePayload)
    .expect(7.in(deferredPayloads))
  run WitnessRepairUnrecoverable = init.then(missingRetainedAnchor).then(repair)
    .expect(lifecycle == 0 and not(missingMaterial) and outcome == 8)
}