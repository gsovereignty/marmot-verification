// Generative retained-history and clock-boundary model.
module retained_history {
  import types.* from "./types"

  type HistCommit = { id: int, source_epoch: int, fork_epoch: int, parent_present: bool }
  type HistAppMsg = { id: int, mls_epoch: int }
  type HistWitness = { id: int, mls_epoch: int, candidate_tip: int, fork_epoch: int, sender: str, counted: bool }

  type RetState = {
    anchor: int,
    canonical_tip: int,
    previous_tip: int,
    commits: int -> HistCommit,
    deferred: Set[int],
    stale: Set[int],
    dispositions: int -> str,
    appMsgs: int -> HistAppMsg,
    delivered: Set[int],
    witnesses: int -> HistWitness
  }

  var s: RetState

  pure def deferredExpiredRule(tip: int, c: HistCommit): bool =
    tip - c.source_epoch > MaxRewind

  pure def deliveryReferenceTip(selectedTip: int, previousTip: int): int =
    selectedTip

  pure def witnessReferenceTip(candidateTip: int, forkEpoch: int): int =
    candidateTip

  pure def lateCommitDisposition(c: HistCommit, anchor: int, tip: int): str =
    if (c.source_epoch < anchor) Stale
    else if (not(c.parent_present) and deferredExpiredRule(tip, c)) Stale
    else if (not(c.parent_present)) Deferred
    else Accepted

  action init = all {
    s' = {
      anchor: 1, canonical_tip: 6, previous_tip: 6,
      commits: Map(), deferred: Set(), stale: Set(), dispositions: Map(),
      appMsgs: Map(), delivered: Set(), witnesses: Map()
    }
  }

  action addCommit(c: HistCommit): bool = all {
    not(s.commits.keys().contains(c.id)),
    s' = s.with("commits", s.commits.put(c.id, c)),
  }

  action enqueueCommit(id: int): bool = {
    val c = s.commits.get(id)
    val d = lateCommitDisposition(c, s.anchor, s.canonical_tip)
    all {
      s.commits.keys().contains(id),
      s' = s.with("dispositions", s.dispositions.put(id, d))
        .with("deferred", if (d == Deferred) s.deferred.union(Set(id)) else s.deferred.exclude(Set(id)))
        .with("stale", if (d == Stale) s.stale.union(Set(id)) else s.stale.exclude(Set(id)))
    }
  }

  action advanceTip(newTip: int): bool = {
    val newlyStale = s.deferred.filter(id => deferredExpiredRule(newTip, s.commits.get(id)))
    val newDisp = newlyStale.fold(s.dispositions, (acc, id) => acc.put(id, Stale))
    all {
      newTip >= s.canonical_tip,
      s' = s.with("previous_tip", s.canonical_tip)
        .with("canonical_tip", newTip)
        .with("deferred", s.deferred.exclude(newlyStale))
        .with("stale", s.stale.union(newlyStale))
        .with("dispositions", newDisp)
    }
  }

  action addAppMsg(m: HistAppMsg): bool = all {
    not(s.appMsgs.keys().contains(m.id)),
    s' = s.with("appMsgs", s.appMsgs.put(m.id, m)),
  }

  action applyTipAndDeliver(newTip: int, msgId: int): bool = {
    val m = s.appMsgs.get(msgId)
    val ref = deliveryReferenceTip(newTip, s.previous_tip)
    all {
      s.appMsgs.keys().contains(msgId),
      newTip >= s.canonical_tip,
      s' = s.with("previous_tip", s.canonical_tip)
        .with("canonical_tip", newTip)
        .with("delivered", if (ref - m.mls_epoch <= AppPayloadPastEpochLimit and m.mls_epoch <= newTip) s.delivered.union(Set(msgId)) else s.delivered)
    }
  }

  action recordWitness(w: HistWitness): bool = {
    val ref = witnessReferenceTip(w.candidate_tip, w.fork_epoch)
    val counted = w.mls_epoch > w.fork_epoch and ref - w.mls_epoch <= AppPayloadPastEpochLimit
    all {
      not(s.witnesses.keys().contains(w.id)),
      s' = s.with("witnesses", s.witnesses.put(w.id, w.with("counted", counted)))
    }
  }

  action advanceRandom = {
    nondet t = (s.canonical_tip + 1).to(s.canonical_tip + 3).oneOf()
    advanceTip(t)
  }

  action step = any { advanceRandom }
}
