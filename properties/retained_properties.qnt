module retained_history_properties {
  import types.* from "../protocol/types"
  import retained_history.* from "../protocol/retained_history"

  val P_RET_ANCHOR_01 =
    s.commits.keys().forall(id => {
      val c = s.commits.get(id)
      if (s.dispositions.keys().contains(id)) {
        if (c.source_epoch < s.anchor) s.dispositions.get(id) == Stale and s.stale.contains(id)
        else if (not(c.parent_present))
          (s.dispositions.get(id) == Stale) iff (s.canonical_tip - c.source_epoch > MaxRewind)
        else true
      } else true
    })

  val P_RET_APPWIN_01 =
    s.appMsgs.keys().forall(id => {
      val m = s.appMsgs.get(id)
      if (s.delivered.contains(id))
        m.mls_epoch <= s.canonical_tip and s.canonical_tip - m.mls_epoch <= AppPayloadPastEpochLimit
      else true
    }) and
    s.witnesses.keys().forall(id => {
      val w = s.witnesses.get(id)
      (w.counted) iff (w.mls_epoch > w.fork_epoch and w.candidate_tip - w.mls_epoch <= AppPayloadPastEpochLimit)
    })

  val P_RET_RECLASS_01 =
    s.deferred.forall(id => s.canonical_tip - s.commits.get(id).source_epoch <= MaxRewind) and
    s.commits.keys().forall(id =>
      if (s.dispositions.keys().contains(id) and s.dispositions.get(id) == Deferred and s.canonical_tip - s.commits.get(id).source_epoch > MaxRewind)
        false
      else true)

  run PropertyWitness_P_RET_ANCHOR_01 = init
    .then(addCommit({ id: 50, source_epoch: 5, fork_epoch: 1, parent_present: false }))
    .then(enqueueCommit(50))
    .then(advanceTip(9))
    .expect(P_RET_ANCHOR_01 and s.deferred.contains(50) and not(s.stale.contains(50)))

  run PropertyWitness_P_RET_RECLASS_01 = init
    .then(addCommit({ id: 50, source_epoch: 5, fork_epoch: 5, parent_present: false }))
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
}
