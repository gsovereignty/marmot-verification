// Generative retained-history and clock-boundary model.
module retained_history {
  import types.* from "./types"

  type HistCommit = {
    id: int,
    source_epoch: int,
    fork_epoch: int,
    parent_present: bool,
    retained_state_lost: bool
  }
  type HistAppMsg = { id: int, mls_epoch: int }
  type HistWitness = { id: int, mls_epoch: int, candidate_tip: int, fork_epoch: int, sender: str, counted: bool }

  type RetState = {
    anchor: int,
    pass_base: int,
    canonical_tip: int,
    previous_tip: int,
    lifecycle: int,
    commits: int -> HistCommit,
    deferred: Set[int],
    stale: Set[int],
    dispositions: int -> str,
    categories: int -> str,
    appMsgs: int -> HistAppMsg,
    delivered: Set[int],
    deliveredRefTip: int -> int,
    witnesses: int -> HistWitness,
    nextId: int
  }

  var s: RetState

  pure def deferredExpiredRule(tip: int, c: HistCommit): bool =
    tip - c.source_epoch > MaxRewind

  pure def deliveryReferenceTip(selectedTip: int, previousTip: int): int =
    selectedTip

  pure def witnessReferenceTip(candidateTip: int, forkEpoch: int): int =
    candidateTip

  // Named outcome category for a late commit. MissingRetainedAnchor is storage loss
  // (Deferred + missing_history category + group Unrecoverable), distinct from a
  // transport gap where the parent has simply not arrived yet.
  pure def lateCommitCategory(c: HistCommit, anchor: int, base: int, tip: int): str = {
    if (c.source_epoch < anchor) BeyondAnchor
    else if (c.retained_state_lost) MissingRetainedAnchor
    else if (not(c.parent_present)) {
      if (deferredExpiredRule(tip, c)) "deferred_expired" else Deferred
    }
    else if (c.fork_epoch < anchor or c.fork_epoch > base or base - c.fork_epoch > MaxRewind) "outside_rollback_horizon"
    else Accepted
  }

  pure def lateCommitDisposition(c: HistCommit, anchor: int, base: int, tip: int): str = {
    val cat = lateCommitCategory(c, anchor, base, tip)
    if (cat == MissingRetainedAnchor) Deferred
    else if (cat == BeyondAnchor or cat == "deferred_expired" or cat == "outside_rollback_horizon") Stale
    else cat
  }

  pure def reclassifyAt(st: RetState, newTip: int): RetState = {
    val newlyStale = st.dispositions.keys().filter(id =>
      st.commits.keys().contains(id) and st.dispositions.get(id) == Deferred and
      st.categories.get(id) != MissingRetainedAnchor and
      deferredExpiredRule(newTip, st.commits.get(id)))
    st.with("dispositions", newlyStale.fold(st.dispositions, (acc, id) => acc.put(id, Stale)))
      .with("categories", newlyStale.fold(st.categories, (acc, id) => acc.put(id, "deferred_expired")))
      .with("deferred", st.deferred.exclude(newlyStale))
      .with("stale", st.stale.union(newlyStale))
  }

  action init = all {
    s' = {
      anchor: 1, pass_base: 6, canonical_tip: 6, previous_tip: 6, lifecycle: Stable,
      commits: Map(), deferred: Set(), stale: Set(), dispositions: Map(), categories: Map(),
      appMsgs: Map(), delivered: Set(), deliveredRefTip: Map(), witnesses: Map(), nextId: 100
    }
  }

  action addCommit(c: HistCommit): bool = all {
    not(s.commits.keys().contains(c.id)),
    s' = s.with("commits", s.commits.put(c.id, c))
      .with("nextId", if (c.id >= s.nextId) c.id + 1 else s.nextId)
  }

  action enqueueCommit(id: int): bool = {
    val c = s.commits.get(id)
    val cat = lateCommitCategory(c, s.anchor, s.pass_base, s.canonical_tip)
    val disp = lateCommitDisposition(c, s.anchor, s.pass_base, s.canonical_tip)
    all {
      s.commits.keys().contains(id),
      s' = s.with("dispositions", s.dispositions.put(id, disp))
        .with("categories", s.categories.put(id, cat))
        .with("deferred", if (disp == Deferred) s.deferred.union(Set(id)) else s.deferred.exclude(Set(id)))
        .with("stale", if (disp == Stale) s.stale.union(Set(id)) else s.stale.exclude(Set(id)))
        .with("lifecycle", if (cat == MissingRetainedAnchor) Unrecoverable else s.lifecycle)
    }
  }

  action supplyParent(id: int): bool = {
    val c = s.commits.get(id)
    val c2 = c.with("parent_present", true)
    val cat = lateCommitCategory(c2, s.anchor, s.pass_base, s.canonical_tip)
    val disp = lateCommitDisposition(c2, s.anchor, s.pass_base, s.canonical_tip)
    all {
      s.commits.keys().contains(id),
      s' = s.with("commits", s.commits.put(id, c2))
        .with("dispositions", s.dispositions.put(id, disp))
        .with("categories", s.categories.put(id, cat))
        .with("deferred", if (disp == Deferred) s.deferred.union(Set(id)) else s.deferred.exclude(Set(id)))
        .with("stale", if (disp == Stale) s.stale.union(Set(id)) else s.stale.exclude(Set(id)))
    }
  }

  action advanceTip(newTip: int): bool = {
    val stepped = s.with("previous_tip", s.canonical_tip).with("canonical_tip", newTip)
    all {
      newTip >= s.canonical_tip,
      s' = reclassifyAt(stepped, newTip)
    }
  }

  action addAppMsg(m: HistAppMsg): bool = all {
    not(s.appMsgs.keys().contains(m.id)),
    s' = s.with("appMsgs", s.appMsgs.put(m.id, m))
      .with("nextId", if (m.id >= s.nextId) m.id + 1 else s.nextId)
  }

  action applyTipAndDeliver(newTip: int, msgId: int): bool = {
    val m = s.appMsgs.get(msgId)
    val ref = deliveryReferenceTip(newTip, s.previous_tip)
    val stepped = reclassifyAt(
      s.with("previous_tip", s.canonical_tip).with("canonical_tip", newTip), newTip)
    val inWindow = m.mls_epoch <= newTip and ref - m.mls_epoch <= AppPayloadPastEpochLimit
    all {
      s.appMsgs.keys().contains(msgId),
      newTip >= s.canonical_tip,
      s' = stepped
        .with("delivered", if (inWindow) s.delivered.union(Set(msgId)) else s.delivered)
        .with("deliveredRefTip", if (inWindow) s.deliveredRefTip.put(msgId, ref) else s.deliveredRefTip)
    }
  }

  action recordWitness(w: HistWitness): bool = {
    val ref = witnessReferenceTip(w.candidate_tip, w.fork_epoch)
    val counted = w.mls_epoch > w.fork_epoch and w.mls_epoch <= w.candidate_tip and
      ref - w.mls_epoch <= AppPayloadPastEpochLimit
    all {
      not(s.witnesses.keys().contains(w.id)),
      s' = s.with("witnesses", s.witnesses.put(w.id, w.with("counted", counted)))
        .with("nextId", if (w.id >= s.nextId) w.id + 1 else s.nextId)
    }
  }

  action addRandomCommit = {
    nondet sourceEp = Set(0, 2, 4, 5, 6, 7, 9).oneOf()
    nondet forkEp = Set(0, 1, 3, 5, 6, 7).oneOf()
    nondet parent = Set(true, false).oneOf()
    nondet lost = Set(true, false).oneOf()
    all {
      s.nextId < 600,
      addCommit({
        id: s.nextId, source_epoch: sourceEp, fork_epoch: forkEp,
        parent_present: parent, retained_state_lost: lost
      })
    }
  }

  action enqueueRandom = {
    nondet id = s.commits.keys().filter(k => not(s.dispositions.keys().contains(k))).oneOf()
    all {
      s.commits.keys().exists(k => not(s.dispositions.keys().contains(k))),
      enqueueCommit(id)
    }
  }

  action advanceRandom = {
    nondet newTip = s.canonical_tip.to(s.canonical_tip + 2).oneOf()
    advanceTip(newTip)
  }

  action supplyParentRandom = {
    nondet id = s.commits.keys().filter(k => s.commits.get(k).parent_present == false and s.dispositions.keys().contains(k) and s.categories.get(k) != MissingRetainedAnchor).oneOf()
    all {
      s.commits.keys().exists(k => s.commits.get(k).parent_present == false and s.dispositions.keys().contains(k) and s.categories.get(k) != MissingRetainedAnchor),
      supplyParent(id)
    }
  }

  action addRandomAppMsg = {
    nondet ep = Set(0, 2, 4, 5, 6, 7, 9, 11).oneOf()
    all {
      s.nextId < 700,
      addAppMsg({ id: s.nextId, mls_epoch: ep })
    }
  }

  action deliverRandom = {
    nondet msgId = s.appMsgs.keys().oneOf()
    nondet newTip = s.canonical_tip.to(s.canonical_tip + 2).oneOf()
    all {
      s.appMsgs.keys().size() > 0,
      applyTipAndDeliver(newTip, msgId)
    }
  }

  action recordRandomWitness = {
    nondet mlsEp = Set(0, 2, 4, 5, 6, 7, 9).oneOf()
    nondet candidateTip = Set(4, 6, 8, 9, 10).oneOf()
    nondet forkEp = Set(0, 1, 2, 4, 5).oneOf()
    nondet sender = Set("a0", "a1", "a2").oneOf()
    all {
      s.nextId < 800,
      recordWitness({ id: s.nextId, mls_epoch: mlsEp, candidate_tip: candidateTip, fork_epoch: forkEp, sender: sender, counted: false })
    }
  }

  action step = any {
    addRandomCommit,
    enqueueRandom,
    advanceRandom,
    supplyParentRandom,
    addRandomAppMsg,
    deliverRandom,
    recordRandomWitness
  }
}
