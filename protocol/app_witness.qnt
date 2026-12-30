// Generative app-payload witness, account/leaf identity and timing model.
module app_witness {
  import types.* from "./types"

  type WCommit = {
    id: int,
    branch: int,
    author: str,
    author_leaf: int,
    epoch: int,
    self_update: bool
  }

  type WBranch = {
    id: int,
    fork_epoch: int,
    tip_epoch: int,
    depth: int,
    eligible: bool,
    all_self_update: bool,
    witnesses: Set[int]
  }

  // Witnesses are post-fork by definition: branch_epoch must be strictly after
  // fork_epoch. There is no separate creation-timing flag.
  type WMsg = {
    id: int,
    sender_account: str,
    sender_leaf: int,
    branch: int,
    branch_epoch: int,
    valid_payload: bool
  }

  type WState = {
    branches: int -> WBranch,
    commits: int -> WCommit,
    msgs: int -> WMsg,
    nextId: int,
    selected: int,
    applied: int
  }

  var s: WState

  pure def wBranchEpochs(b: WBranch): Set[int] = (b.fork_epoch + 1).to(b.tip_epoch)

  pure val WAccounts = Set("a0", "a1", "a2", "a3")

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
    b.depth + (if (quorumMetRule(b, msgs)) MaxWitnessOverrideDepth else 0)

  pure def witnessCountsRule(b: WBranch, msgs: int -> WMsg, mid: int): bool = {
    val w = msgs.get(mid)
    b.witnesses.contains(mid) and msgs.keys().contains(mid) and
    w.valid_payload and w.branch == b.id and w.branch_epoch > b.fork_epoch and
    w.branch_epoch <= b.tip_epoch and b.tip_epoch - w.branch_epoch <= AppPayloadPastEpochLimit
  }

  pure def selectedBranch(): WBranch =
    if (s.selected != 0 and s.branches.keys().contains(s.selected)) s.branches.get(s.selected)
    else { id: 0, fork_epoch: 0, tip_epoch: 0, depth: 0, eligible: false, all_self_update: false, witnesses: Set() }

  action init = all {
    s' = { branches: Map(), commits: Map(), msgs: Map(), nextId: 100, selected: 0, applied: 0 }
  }

  action addBranch(id: int, forkEp: int, tipEp: int, depth: int, eligible: bool, selfOnly: bool): bool =
    all {
      not(s.branches.keys().contains(id)),
      forkEp >= 1,
      tipEp > forkEp,
      depth >= 1,
      s' = s.with("branches", s.branches.put(id, {
        id: id, fork_epoch: forkEp, tip_epoch: tipEp, depth: depth,
        eligible: eligible, all_self_update: selfOnly, witnesses: Set()
      })).with("nextId", if (id >= s.nextId) id + 1 else s.nextId)
    }

  action addCommit(c: WCommit): bool = all {
    s.branches.keys().contains(c.branch),
    not(s.commits.keys().contains(c.id)),
    c.epoch > s.branches.get(c.branch).fork_epoch,
    s' = s.with("commits", s.commits.put(c.id, c)).with("nextId", if (c.id >= s.nextId) c.id + 1 else s.nextId)
  }

  action addWitnessMsg(w: WMsg): bool = {
    val b = s.branches.get(w.branch)
    all {
      s.branches.keys().contains(w.branch),
      w.sender_account.in(WAccounts),
      not(s.msgs.keys().contains(w.id)),
      s' = s.with("msgs", s.msgs.put(w.id, w))
        .with("branches", s.branches.put(w.branch, b.with("witnesses", b.witnesses.union(Set(w.id)))))
        .with("nextId", if (w.id >= s.nextId) w.id + 1 else s.nextId)
    }
  }

  action addRandomBranch = {
    val bid = s.nextId
    nondet forkEp = Set(1, 2, 3, 4, 5).oneOf()
    nondet tipEp = (forkEp + 1).to(forkEp + 4).oneOf()
    nondet depth = Set(1, 2, 3, 4).oneOf()
    nondet eligible = Set(true, false).oneOf()
    nondet selfOnly = Set(true, false).oneOf()
    all {
      s.nextId < 300,
      addBranch(bid, forkEp, tipEp, depth, eligible, selfOnly)
    }
  }

  action addRandomWitness = {
    nondet bid = s.branches.keys().oneOf()
    val b = s.branches.get(bid)
    nondet acct = WAccounts.oneOf()
    nondet leaf = Set(0, 1, 2).oneOf()
    nondet ep = (b.fork_epoch).to(b.tip_epoch + 2).oneOf()
    nondet valid = Set(true, false).oneOf()
    all {
      s.branches.keys().size() > 0,
      s.nextId < 600,
      addWitnessMsg({
        id: s.nextId, sender_account: acct, sender_leaf: leaf, branch: bid,
        branch_epoch: ep, valid_payload: valid
      })
    }
  }

  action selectBranch(bid: int): bool = all {
    s.branches.keys().contains(bid),
    s.branches.get(bid).eligible,
    s' = s.with("selected", bid)
  }

  action applySelected = all {
    s.selected != 0,
    s' = s.with("applied", s.selected)
  }

  action selectRandom = {
    nondet bid = s.branches.keys().oneOf()
    selectBranch(bid)
  }

  action step = any { addRandomBranch, addRandomWitness, selectRandom, applySelected }
}
