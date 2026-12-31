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
}
