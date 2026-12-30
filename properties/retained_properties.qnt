module retained_history_properties {
  import types.* from "../protocol/types"
  import retained_history.* from "../protocol/retained_history"

  val P_RET_ANCHOR_01 =
    s.commits.keys().forall(id => {
      val c = s.commits.get(id)
      if (s.dispositions.keys().contains(id)) {
        if (c.source_epoch < s.anchor)
          s.dispositions.get(id) == Stale and s.categories.get(id) == BeyondAnchor and s.stale.contains(id)
        else if (c.retained_state_lost)
          s.dispositions.get(id) == Deferred and s.categories.get(id) == MissingRetainedAnchor and
          s.lifecycle == Unrecoverable and not(s.stale.contains(id)) and s.deferred.contains(id)
        else if (not(c.parent_present)) {
          if (s.canonical_tip - c.source_epoch > MaxRewind)
            s.dispositions.get(id) == Stale and s.categories.get(id) == "deferred_expired" and not(s.deferred.contains(id))
          else
            s.dispositions.get(id) == Deferred and s.categories.get(id) == Deferred
        } else if (c.fork_epoch < s.anchor or c.fork_epoch > s.pass_base or s.pass_base - c.fork_epoch > MaxRewind)
          s.dispositions.get(id) == Stale and s.categories.get(id) == "outside_rollback_horizon"
        else
          s.dispositions.get(id) == Accepted and s.categories.get(id) == Accepted
      } else true
    })

  val P_RET_APPWIN_01 =
    s.appMsgs.keys().forall(id => {
      val m = s.appMsgs.get(id)
      if (s.delivered.contains(id)) {
        val ref = s.deliveredRefTip.get(id)
        m.mls_epoch <= ref and ref - m.mls_epoch <= AppPayloadPastEpochLimit
      } else true
    }) and
    s.witnesses.keys().forall(id => {
      val w = s.witnesses.get(id)
      (w.counted) iff (w.mls_epoch > w.fork_epoch and w.mls_epoch <= w.candidate_tip and w.candidate_tip - w.mls_epoch <= AppPayloadPastEpochLimit)
    })

  val P_RET_RECLASS_01 =
    s.commits.keys().forall(id => {
      val c = s.commits.get(id)
      if (s.dispositions.keys().contains(id) and s.dispositions.get(id) == Deferred and
          s.categories.get(id) != MissingRetainedAnchor and
          s.canonical_tip - c.source_epoch > MaxRewind)
        false
      else true
    }) and
    s.deferred.forall(id => s.commits.keys().contains(id) and s.dispositions.keys().contains(id) and s.dispositions.get(id) == Deferred)

  run PropertyWitness_P_RET_ANCHOR_01 = init
    .then(addCommit({ id: 50, source_epoch: 5, fork_epoch: 1, parent_present: false, retained_state_lost: false }))
    .then(addCommit({ id: 51, source_epoch: 0, fork_epoch: 1, parent_present: true, retained_state_lost: false }))
    .then(enqueueCommit(50)).then(enqueueCommit(51))
    .then(advanceTip(9))
    .expect(P_RET_ANCHOR_01 and s.deferred.contains(50) and not(s.stale.contains(50)) and s.stale.contains(51) and s.categories.get(51) == BeyondAnchor)

  run PropertyWitness_P_RET_RECLASS_01 = init
    .then(addCommit({ id: 50, source_epoch: 5, fork_epoch: 5, parent_present: false, retained_state_lost: false }))
    .then(enqueueCommit(50))
    .then(advanceTip(11))
    .expect(P_RET_RECLASS_01 and s.stale.contains(50) and not(s.deferred.contains(50)) and s.dispositions.get(50) == Stale)

  run PropertyWitness_P_RET_APPWIN_01 = init
    .then(addAppMsg({ id: 50, mls_epoch: 2 }))
    .then(applyTipAndDeliver(8, 50))
    .then(recordWitness({ id: 60, mls_epoch: 2, candidate_tip: 8, fork_epoch: 1, sender: "a0", counted: false }))
    .expect(P_RET_APPWIN_01 and not(s.delivered.contains(50)) and not(s.witnesses.get(60).counted))

  run PropertyWitness_P_RET_APPWIN_01_Positive = init
    .then(addAppMsg({ id: 50, mls_epoch: 7 }))
    .then(applyTipAndDeliver(8, 50))
    .then(recordWitness({ id: 60, mls_epoch: 7, candidate_tip: 8, fork_epoch: 1, sender: "a0", counted: false }))
    .expect(P_RET_APPWIN_01 and s.delivered.contains(50) and s.witnesses.get(60).counted)

  run PropertyWitness_P_RET_MISSING_ANCHOR_01 = init
    .then(addCommit({ id: 70, source_epoch: 5, fork_epoch: 5, parent_present: true, retained_state_lost: true }))
    .then(enqueueCommit(70))
    .then(advanceTip(11))
    .expect(P_RET_ANCHOR_01 and s.dispositions.get(70) == Deferred and s.categories.get(70) == MissingRetainedAnchor and s.lifecycle == Unrecoverable and s.deferred.contains(70) and not(s.stale.contains(70)))

  run PropertyWitness_P_RET_FORK_HORIZON_01 = init
    .then(addCommit({ id: 71, source_epoch: 5, fork_epoch: 0, parent_present: true, retained_state_lost: false }))
    .then(enqueueCommit(71))
    .expect(P_RET_ANCHOR_01 and s.dispositions.get(71) == Stale and s.categories.get(71) == "outside_rollback_horizon" and s.stale.contains(71))
}
