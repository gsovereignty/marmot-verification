// Generative app-payload witness scoring and branch selection model.
// Upstream: spec-source/protocol-core/convergence.md
//  - L253-257: raw_commit_depth is the number of valid commits from fork_epoch to
//    tip_epoch; branch epochs are fork_epoch < e <= tip_epoch;
//  - L283-296: witness validity, post-fork only, retained window measured from the
//    candidate tip, counted by distinct Marmot account per branch epoch;
//  - L298-325: epoch_witness_score, app_witness_score, witness_quorum_met,
//    effective_commit_depth;
//  - L332-339: the six ordered selection criteria.
module app_witness {
  import types.* from "./types"

  type WBranch = {
    id: int,
    fork_epoch: int,
    tip_epoch: int,
    // eligibility (rollback horizon, retained anchor) is owned by the convergence model
    eligible: bool,
    // Privileged (0) or Ordinary (1), convergence.md L241-249
    tip_priority: int,
    // abstract total order over the tip committer's account key / the tip digest
    tip_committer: int,
    tip_digest: int,
    witnesses: Set[int]
  }

  // Witnesses are post-fork by definition: branch_epoch must be strictly after
  // fork_epoch. sender_leaf is the MLS leaf that sent it; only the account counts.
  type WMsg = {
    id: int,
    sender_account: str,
    sender_leaf: int,
    branch: int,
    branch_epoch: int,
    valid_payload: bool
  }

  // What the selection computed for one candidate, with the witness ids it looked at.
  type Score = {
    branch: int,
    fork_epoch: int,
    tip_epoch: int,
    raw_depth: int,
    quorum: bool,
    score: int,
    effective_depth: int,
    tip_priority: int,
    tip_committer: int,
    tip_digest: int,
    witness_ids: Set[int]
  }

  type Selection = { candidates: Set[int], scores: int -> Score, winner: int }

  type WState = {
    branches: int -> WBranch,
    msgs: int -> WMsg,
    nextId: int,
    selected: int,
    selections: List[Selection]
  }

  var s: WState

  // Constant-window equivalent of (fork_epoch + 1).to(tip_epoch): epochs older than
  // tip_epoch - AppPayloadPastEpochLimit never qualify as witnesses (qualifyingAccountsAt),
  // so they contribute zero to score/quorum. Keeps the Apalache range constant.
  pure val WitnessWindowOffsets: Set[int] = Set(0, 1, 2, 3, 4, 5)
  pure def wBranchEpochs(b: WBranch): Set[int] =
    WitnessWindowOffsets.map(o => b.tip_epoch - o).filter(ep => ep > b.fork_epoch)

  pure val WAccounts = Set("a0", "a1", "a2", "a3")

  // convergence.md L255: one valid commit per epoch from fork_epoch to tip_epoch.
  pure def rawDepthRule(b: WBranch): int = b.tip_epoch - b.fork_epoch

  pure def qualifyingAccountsAt(b: WBranch, msgs: int -> WMsg, ep: int): Set[str] =
    b.witnesses
      .filter(mid => msgs.keys().contains(mid))
      .filter(mid => {
        val w = msgs.get(mid)
        w.valid_payload and w.branch == b.id and w.branch_epoch == ep and
        w.branch_epoch > b.fork_epoch and w.branch_epoch <= b.tip_epoch and
        b.tip_epoch - w.branch_epoch <= AppPayloadPastEpochLimit
      })
      .map(mid => msgs.get(mid).sender_account)

  pure def epochWitnessScoreRule(b: WBranch, msgs: int -> WMsg, ep: int): int = {
    val c = qualifyingAccountsAt(b, msgs, ep).size()
    if (c < WitnessQuorumSendersPerEpoch) c else WitnessQuorumSendersPerEpoch
  }

  pure def witnessScoreRule(b: WBranch, msgs: int -> WMsg): int =
    wBranchEpochs(b).fold(0, (acc, ep) => acc + epochWitnessScoreRule(b, msgs, ep))

  pure def qualifyingEpochsRule(b: WBranch, msgs: int -> WMsg): int =
    wBranchEpochs(b).filter(ep => qualifyingAccountsAt(b, msgs, ep).size() >= WitnessQuorumSendersPerEpoch).size()

  pure def quorumMetRule(b: WBranch, msgs: int -> WMsg): bool =
    qualifyingEpochsRule(b, msgs) >= WitnessQuorumEpochs

  pure def effectiveDepthRule(b: WBranch, msgs: int -> WMsg): int =
    rawDepthRule(b) + (if (quorumMetRule(b, msgs)) MaxWitnessOverrideDepth else 0)

  pure def scoreOf(b: WBranch, msgs: int -> WMsg): Score = {
    branch: b.id, fork_epoch: b.fork_epoch, tip_epoch: b.tip_epoch,
    raw_depth: rawDepthRule(b), quorum: quorumMetRule(b, msgs), score: witnessScoreRule(b, msgs),
    effective_depth: effectiveDepthRule(b, msgs), tip_priority: b.tip_priority,
    tip_committer: b.tip_committer, tip_digest: b.tip_digest, witness_ids: b.witnesses
  }

  // convergence.md L334-339, in order: higher effective depth; quorum beats no quorum;
  // higher witness score; lower tip_priority (privileged first); lower tip_committer;
  // lower tip_digest.
  pure def beats(a: Score, b: Score): bool =
    if (a.effective_depth != b.effective_depth) a.effective_depth > b.effective_depth
    else if (a.quorum != b.quorum) a.quorum
    else if (a.score != b.score) a.score > b.score
    else if (a.tip_priority != b.tip_priority) a.tip_priority < b.tip_priority
    else if (a.tip_committer != b.tip_committer) a.tip_committer < b.tip_committer
    else a.tip_digest < b.tip_digest

  action init = all {
    s' = { branches: Map(), msgs: Map(), nextId: 100, selected: 0, selections: List() }
  }

  action addBranch(id: int, forkEp: int, tipEp: int, eligible: bool, priority: int, committer: int): bool =
    all {
      not(s.branches.keys().contains(id)),
      forkEp >= 1,
      tipEp > forkEp,
      priority == Privileged or priority == Ordinary,
      s' = s.with("branches", s.branches.put(id, {
        id: id, fork_epoch: forkEp, tip_epoch: tipEp, eligible: eligible,
        tip_priority: priority, tip_committer: committer, tip_digest: id, witnesses: Set()
      })).with("nextId", if (id >= s.nextId) id + 1 else s.nextId)
    }

  action addWitnessMsg(w: WMsg): bool = {
    val b = s.branches.get(w.branch)
    all {
      s.branches.keys().contains(w.branch),
      w.sender_account.in(WAccounts),
      not(s.msgs.keys().contains(w.id)),
      not(s.branches.keys().contains(w.id)),
      s' = s.with("msgs", s.msgs.put(w.id, w))
        .with("branches", s.branches.put(w.branch, b.with("witnesses", b.witnesses.union(Set(w.id)))))
        .with("nextId", if (w.id >= s.nextId) w.id + 1 else s.nextId)
    }
  }

  // Score every eligible branch and select the one no other candidate beats.
  action selectBest: bool = {
    val candidates = s.branches.keys().filter(bid => s.branches.get(bid).eligible)
    val scores: int -> Score = candidates.mapBy(bid => scoreOf(s.branches.get(bid), s.msgs))
    val winners = candidates.filter(bid => candidates.forall(o => o == bid or beats(scores.get(bid), scores.get(o))))
    val winner = winners.fold(0, (acc, bid) => bid)
    all {
      candidates.size() > 0,
      winners.size() == 1,
      s' = s.with("selected", winner)
        .with("selections", s.selections.append({ candidates: candidates, scores: scores, winner: winner }))
    }
  }

  action addRandomBranch = {
    val bid = s.nextId
    nondet forkEp = Set(4, 5).oneOf()
    nondet span = Set(1, 2, 3, 7).oneOf()
    nondet eligibleDraw = 0.to(3).oneOf()
    nondet priority = Set(Privileged, Ordinary).oneOf()
    nondet committer = Set(1, 2).oneOf()
    all {
      s.nextId < 300,
      addBranch(bid, forkEp, forkEp + span, eligibleDraw > 0, priority, committer)
    }
  }

  action addRandomWitness = {
    // 0 is never a branch id; the union keeps the draw total before any branch exists
    nondet bid = s.branches.keys().union(Set(0)).oneOf()
    nondet acct = WAccounts.oneOf()
    nondet leaf = Set(0, 1, 2).oneOf()
    nondet offset = Set(0, 1, 2, 3).oneOf()
    nondet validDraw = 0.to(3).oneOf()
    all {
      s.branches.keys().contains(bid),
      s.nextId < 600,
      addWitnessMsg({
        id: s.nextId, sender_account: acct, sender_leaf: leaf, branch: bid,
        branch_epoch: s.branches.get(bid).fork_epoch + offset, valid_payload: validDraw > 0
      })
    }
  }

  action step = any { addRandomBranch, addRandomWitness, addRandomWitness, selectBest }
}
