// Generative retained-history and epoch-clock boundary model.
// Upstream:
//  - protocol-core/retained-history.md "Late commits" L49-65, "App-payload retention" L67-84;
//  - protocol-core/convergence.md L212-226 (deferred Commit expiry on the live tip),
//    L259-279 (pass_base_epoch, rollback horizon, live-tip ageing of losing branches),
//    L441-444 (missing retained state: do not mutate canonical state; Unrecoverable).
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
  type HistWitness = { id: int, mls_epoch: int, candidate_tip: int, fork_epoch: int, counted: bool }

  type RetState = {
    anchor: int,
    // convergence.md L261-262: snapshot of the canonical epoch when the pass starts;
    // fixed until the pass selects and applies one branch.
    pass_open: bool,
    pass_base: int,
    canonical_tip: int,
    lifecycle: int,
    // canonical tip at the moment the group became Unrecoverable (-1 before that)
    tip_when_unrecoverable: int,
    commits: int -> HistCommit,
    deferred: Set[int],
    stale: Set[int],
    dispositions: int -> str,
    categories: int -> str,
    // pass base against which each commit was evaluated
    eval_base: int -> int,
    appMsgs: int -> HistAppMsg,
    delivered: Set[int],
    expired: Set[int],
    deliveredRefTip: int -> int,
    witnesses: int -> HistWitness,
    nextId: int
  }

  var s: RetState

  // convergence.md L219-221: canonical_tip_epoch - commit_source_epoch > max_rewind_commits.
  pure def deferredExpiredRule(tip: int, c: HistCommit): bool =
    tip - c.source_epoch > MaxRewind

  // convergence.md L266-268: pass_base_epoch - fork_epoch <= max_rewind_commits.
  pure def insideRollbackHorizon(epoch: int, anchor: int, base: int): bool =
    epoch >= anchor and base - epoch <= MaxRewind

  // retained-history.md L79-80: delivery uses the canonical tip, witness counting uses the
  // candidate branch tip.
  pure def inAppWindow(referenceTip: int, messageEpoch: int): bool =
    referenceTip - messageEpoch <= AppPayloadPastEpochLimit

  // Named outcome category for a late commit.
  //  - retained-history.md L55-56: source epoch older than the anchor -> stale, BeyondAnchor.
  //  - retained-history.md L57-58: source epoch INSIDE the rollback horizon with required
  //    retained state lost -> MissingRetainedAnchor (+ Unrecoverable). Lost state outside
  //    the horizon is not needed by any eligible branch, so that commit is just stale.
  //  - retained-history.md L60-65: a missing parent is a transport gap -> deferred.
  pure def lateCommitCategory(c: HistCommit, anchor: int, base: int, tip: int): str = {
    if (c.source_epoch < anchor) BeyondAnchor
    else if (c.retained_state_lost and insideRollbackHorizon(c.source_epoch, anchor, base)) MissingRetainedAnchor
    else if (c.retained_state_lost) "outside_rollback_horizon"
    else if (not(c.parent_present)) {
      if (deferredExpiredRule(tip, c)) "deferred_expired" else Deferred
    }
    else if (c.fork_epoch > base or not(insideRollbackHorizon(c.fork_epoch, anchor, base))) "outside_rollback_horizon"
    else Accepted
  }

  pure def lateCommitDisposition(c: HistCommit, anchor: int, base: int, tip: int): str = {
    val cat = lateCommitCategory(c, anchor, base, tip)
    if (cat == MissingRetainedAnchor) Deferred
    else if (cat == BeyondAnchor or cat == "deferred_expired" or cat == "outside_rollback_horizon") Stale
    else cat
  }

  // Epoch-based ageing when the live canonical tip moves to newTip:
  //  - convergence.md L223-226, L228: deferred commits expire against the live tip;
  //  - convergence.md L275-279: a retained (losing) candidate branch becomes permanently
  //    ineligible, and stale, when the live tip moves its fork_epoch outside the horizon.
  pure def reclassifyAt(st: RetState, newTip: int): RetState = {
    val expiredDeferred = st.dispositions.keys().filter(id =>
      st.dispositions.get(id) == Deferred and
      st.categories.get(id) != MissingRetainedAnchor and
      deferredExpiredRule(newTip, st.commits.get(id)))
    val agedCandidates = st.dispositions.keys().filter(id =>
      st.dispositions.get(id) == Accepted and newTip - st.commits.get(id).fork_epoch > MaxRewind)
    val newlyStale = expiredDeferred.union(agedCandidates)
    st.with("dispositions", newlyStale.fold(st.dispositions, (acc, id) => acc.put(id, Stale)))
      .with("categories", agedCandidates.fold(
        expiredDeferred.fold(st.categories, (acc, id) => acc.put(id, "deferred_expired")),
        (acc, id) => acc.put(id, "ineligible_live_tip")))
      .with("deferred", st.deferred.exclude(newlyStale))
      .with("stale", st.stale.union(newlyStale))
  }

  action init = all {
    s' = {
      anchor: 1, pass_open: false, pass_base: 6, canonical_tip: 6, lifecycle: Stable,
      tip_when_unrecoverable: -1,
      commits: Map(), deferred: Set(), stale: Set(), dispositions: Map(), categories: Map(), eval_base: Map(),
      appMsgs: Map(), delivered: Set(), expired: Set(), deliveredRefTip: Map(), witnesses: Map(), nextId: 100
    }
  }

  action addCommit(c: HistCommit): bool = all {
    not(s.commits.keys().contains(c.id)),
    s' = s.with("commits", s.commits.put(c.id, c))
      .with("nextId", if (c.id >= s.nextId) c.id + 1 else s.nextId)
  }

  pure def withVerdict(st: RetState, id: int, c: HistCommit, base: int): RetState = {
    val cat = lateCommitCategory(c, st.anchor, base, st.canonical_tip)
    val disp = lateCommitDisposition(c, st.anchor, base, st.canonical_tip)
    val unrecoverableNow = cat == MissingRetainedAnchor and st.lifecycle != Unrecoverable
    st.with("dispositions", st.dispositions.put(id, disp))
      .with("categories", st.categories.put(id, cat))
      .with("eval_base", st.eval_base.put(id, base))
      .with("deferred", if (disp == Deferred) st.deferred.union(Set(id)) else st.deferred.exclude(Set(id)))
      .with("stale", if (disp == Stale) st.stale.union(Set(id)) else st.stale.exclude(Set(id)))
      // retained-history.md L57-58 / convergence.md L441-444.
      .with("lifecycle", if (cat == MissingRetainedAnchor) Unrecoverable else st.lifecycle)
      .with("tip_when_unrecoverable", if (unrecoverableNow) st.canonical_tip else st.tip_when_unrecoverable)
  }

  // Admit a late commit to the convergence pass. A pass that is not yet open starts here
  // and snapshots pass_base_epoch from the live canonical tip.
  action enqueueCommit(id: int): bool = {
    val base = if (s.pass_open) s.pass_base else s.canonical_tip
    all {
      s.commits.keys().contains(id),
      not(s.dispositions.keys().contains(id)),
      s' = withVerdict(s.with("pass_open", true).with("pass_base", base), id, s.commits.get(id), base)
    }
  }

  // The missing parent arrives: the deferred commit is replayed and gets the normal
  // eligibility checks (convergence.md L228-231). Stale is permanent.
  action supplyParent(id: int): bool = {
    val base = if (s.pass_open) s.pass_base else s.canonical_tip
    val c2 = s.commits.get(id).with("parent_present", true)
    all {
      s.commits.keys().contains(id),
      s.dispositions.keys().contains(id),
      s.dispositions.get(id) == Deferred,
      s.categories.get(id) == Deferred,
      s' = withVerdict(s.with("commits", s.commits.put(id, c2)).with("pass_open", true).with("pass_base", base), id, c2, base)
    }
  }

  // The open pass (if any) completes and canonical state advances to newTip along a
  // branch other than the retained candidates, which therefore lose this pass.
  // convergence.md L441-444 / retained-history.md L57-58: once required retained state is
  // missing the client MUST NOT mutate canonical group state, so an Unrecoverable group
  // never advances its tip (the attempt leaves state unchanged).
  action advanceTip(newTip: int): bool = {
    val stepped = s.with("canonical_tip", newTip).with("pass_open", false).with("pass_base", newTip)
    all {
      newTip >= s.canonical_tip,
      s' = if (s.lifecycle == Unrecoverable) s else reclassifyAt(stepped, newTip)
    }
  }

  action addAppMsg(m: HistAppMsg): bool = all {
    not(s.appMsgs.keys().contains(m.id)),
    s' = s.with("appMsgs", s.appMsgs.put(m.id, m))
      .with("nextId", if (m.id >= s.nextId) m.id + 1 else s.nextId)
  }

  // retained-history.md L72-84: delivery decisions use the canonical tip epoch; a message
  // outside the window MUST expire; a message for a future epoch stays deferred.
  action deliverMsg(msgId: int): bool = {
    val m = s.appMsgs.get(msgId)
    val ref = s.canonical_tip
    val future = m.mls_epoch > ref
    val inWindow = not(future) and inAppWindow(ref, m.mls_epoch)
    all {
      s.appMsgs.keys().contains(msgId),
      not(s.delivered.contains(msgId)),
      not(s.expired.contains(msgId)),
      s' = s
        .with("delivered", if (inWindow) s.delivered.union(Set(msgId)) else s.delivered)
        .with("deliveredRefTip", if (inWindow) s.deliveredRefTip.put(msgId, ref) else s.deliveredRefTip)
        .with("expired", if (not(future) and not(inWindow)) s.expired.union(Set(msgId)) else s.expired)
    }
  }

  // convergence.md L253-255 + retained-history.md L79-80: a witness counts at a branch
  // epoch (fork_epoch < epoch <= tip_epoch) inside the window measured from the candidate
  // branch tip.
  action recordWitness(w: HistWitness): bool = {
    val counted = w.mls_epoch > w.fork_epoch and w.mls_epoch <= w.candidate_tip and
      inAppWindow(w.candidate_tip, w.mls_epoch)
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
    nondet lost = 0.to(3).oneOf()
    all {
      s.nextId < 600,
      addCommit({
        id: s.nextId, source_epoch: sourceEp, fork_epoch: forkEp,
        parent_present: parent, retained_state_lost: lost == 0
      })
    }
  }

  action step = {
    nondet back = Set(1, 2, 3, 4).oneOf()
    nondet delta = Set(1, 2, 3).oneOf()
    nondet ep = Set(0, 2, 4, 5, 6, 7, 9, 11).oneOf()
    nondet mlsEp = Set(0, 2, 4, 5, 6, 7, 9).oneOf()
    nondet candidateTip = Set(4, 6, 8, 9, 10).oneOf()
    nondet forkEp = Set(0, 1, 2, 4, 5).oneOf()
    val id = s.nextId - back
    any {
      addRandomCommit,
      enqueueCommit(id),
      advanceTip(s.canonical_tip + delta),
      supplyParent(id),
      all { s.nextId < 700, addAppMsg({ id: s.nextId, mls_epoch: ep }) },
      deliverMsg(id),
      all { s.nextId < 800, recordWitness({ id: s.nextId, mls_epoch: mlsEp, candidate_tip: candidateTip, fork_epoch: forkEp, counted: false }) }
    }
  }
}
