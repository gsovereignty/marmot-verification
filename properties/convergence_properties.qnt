// Safety, relational, fairness-controlled reachability and ambiguity-facing properties
// for the generative convergence model.
module convergence_properties {
  import types.* from "../protocol/types"
  import convergence.* from "../protocol/convergence"

  pure val BranchA: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 7, priority: Privileged, committer: "a0",
    digest: 9, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchB: BranchSpec = {
    base: 5, fork_epoch: 4, tip_epoch: 6, priority: Ordinary, committer: "a1",
    digest: 1, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchClock: BranchSpec = {
    base: 5, fork_epoch: 1, tip_epoch: 8, priority: Privileged, committer: "a0",
    digest: 5, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchDispSelected: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 9, priority: Privileged, committer: "a0",
    digest: 5, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchDispLosing: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 8, priority: Ordinary, committer: "a1",
    digest: 6, all_self_update: false, members: PreRemovalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchReversal: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 7, priority: Ordinary, committer: "a2",
    digest: 3, all_self_update: true, members: PreRemovalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchLinearAdvance: BranchSpec = {
    base: 6, fork_epoch: 3, tip_epoch: 10, priority: Privileged, committer: "a0",
    digest: 5, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchLongFork: BranchSpec = {
    base: 3, fork_epoch: 3, tip_epoch: 10, priority: Ordinary, committer: "a2",
    digest: 6, all_self_update: true, members: PreRemovalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchSweep: BranchSpec = {
    base: 5, fork_epoch: 1, tip_epoch: 9, priority: Privileged, committer: "a0",
    digest: 5, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchNoEligible: BranchSpec = {
    base: 5, fork_epoch: 0, tip_epoch: 2, priority: Privileged, committer: "a0",
    digest: 5, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchWindow: BranchSpec = {
    base: 5, fork_epoch: 2, tip_epoch: 9, priority: Ordinary, committer: "a1",
    digest: 1, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchTiePrivileged: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 6, priority: Privileged, committer: "a0",
    digest: 9, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure val BranchTieOrdinary: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 6, priority: Ordinary, committer: "a1",
    digest: 1, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable
  }

  pure def propWindowEpochs(b: Branch): Set[int] =
    branchEpochs(b).filter(ep => b.tip_epoch - ep <= AppPayloadPastEpochLimit)

  pure def propQualifyingWitnessAccounts(b: Branch, ep: int): Set[str] =
    b.witnesses
      .filter(w => w.valid_payload and w.branch_epoch == ep and ep > b.fork_epoch and b.tip_epoch - ep <= AppPayloadPastEpochLimit)
      .map(w => w.sender_account)

  pure def propEpochScore(b: Branch, ep: int): int = {
    val c = propQualifyingWitnessAccounts(b, ep).size()
    if (c < WitnessQuorumSendersPerEpoch) c else WitnessQuorumSendersPerEpoch
  }

  pure def propWitnessScore(b: Branch): int =
    propWindowEpochs(b).fold(0, (acc, ep) => acc + propEpochScore(b, ep))

  pure def propQuorum(b: Branch): bool =
    propWindowEpochs(b).filter(ep => propQualifyingWitnessAccounts(b, ep).size() >= WitnessQuorumSendersPerEpoch).size() >= WitnessQuorumEpochs

  pure def propEffectiveDepth(b: Branch): int =
    (b.tip_epoch - b.fork_epoch) + (if (propQuorum(b)) MaxWitnessOverrideDepth else 0)

  pure def propRank(a: str): int =
    if (a == "a0") 0 else if (a == "a1") 1 else if (a == "a2") 2 else 3

  pure def propBetter(a: Branch, b: Branch): bool =
    if (propEffectiveDepth(a) != propEffectiveDepth(b)) propEffectiveDepth(a) > propEffectiveDepth(b)
    else if (propQuorum(a) != propQuorum(b)) propQuorum(a)
    else if (propWitnessScore(a) != propWitnessScore(b)) propWitnessScore(a) > propWitnessScore(b)
    else if (a.tip_priority != b.tip_priority) a.tip_priority < b.tip_priority
    else if (a.tip_committer != b.tip_committer) propRank(a.tip_committer) < propRank(b.tip_committer)
    else a.tip_digest < b.tip_digest

  pure def propEligible(b: Branch, base: int, anchor: int): bool =
    b.fork_epoch >= anchor and b.fork_epoch <= base and base - b.fork_epoch <= MaxRewind

  pure def propSelectWinner(branchMap: int -> Branch, ids: Set[int], base: int, anchor: int): int =
    ids.filter(id => branchMap.keys().contains(id) and propEligible(branchMap.get(id), base, anchor))
      .fold(0, (best, id) =>
        if (best == 0) id
        else if (propBetter(branchMap.get(id), branchMap.get(best))) id
        else best)

  pure def sameFrozenBranches(m1: int -> Branch, m2: int -> Branch): bool =
    m1.keys() == m2.keys() and m1.keys().forall(id => m1.get(id) == m2.get(id))

  pure def resolvedOrSettled(c: Client): bool =
    c.phase >= 3 or (c.phase == 0 and c.settled and c.frozen_branches.keys().size() > 0)

  pure def selectedSnapshotBranch(c: Client): Branch =
    if (c.selected != 0 and c.frozen_branches.keys().contains(c.selected)) c.frozen_branches.get(c.selected)
    else UndefinedBranch

  def propEligibleKnown(c: Client): bool =
    s.branches.keys().exists(id => c.known.contains(id) and eligibleBranch(s.branches.get(id), c.pass_base, c.retained_anchor))

  // Mandatory convergence properties.
  val P_CONV_AGREE_01 =
    s.clients.forall(c1 => s.clients.forall(c2 =>
      if (c1.id != c2.id and sameFrozenBranches(c1.frozen_branches, c2.frozen_branches) and
          c1.frozen_branches.keys().size() > 0 and c1.pass_base == c2.pass_base and
          c1.retained_anchor == c2.retained_anchor and resolvedOrSettled(c1) and resolvedOrSettled(c2))
        c1.selected == c2.selected
      else true))

  val P_CONV_ORDER_01 =
    s.clients.forall(c =>
      if (resolvedOrSettled(c))
        c.selected == propSelectWinner(c.frozen_branches, c.frozen_branches.keys(), c.pass_base, c.retained_anchor)
      else true)

  val P_CONV_PARENT_01 =
    s.clients.forall(c =>
      s.commits.keys().forall(cid => {
        val cm = s.commits.get(cid)
        if (c.dispositions.keys().contains(cid)) {
          if (cm.source_epoch < c.retained_anchor)
            c.dispositions.get(cid) == Stale and not(c.invalidated.contains(cid))
          else if (not(cm.parent_present)) {
            if (c.tip_epoch - cm.source_epoch > MaxRewind)
              c.dispositions.get(cid) == Stale and not(c.invalidated.contains(cid))
            else
              c.dispositions.get(cid) == Deferred and not(c.invalidated.contains(cid)) and not(c.stale.contains(cid))
          } else if (c.selected != 0 and c.frozen_branches.keys().contains(c.selected) and
                     c.frozen_branches.get(c.selected).commits.contains(cid))
            c.dispositions.get(cid) == Accepted
          else true
        } else true
      }))

  val P_CONV_FORK_01 =
    s.branches.keys().forall(bid => {
      val b = s.branches.get(bid)
      b.fork_epoch <= b.base and b.tip_epoch > b.fork_epoch and
        b.canonical_prefix_len == b.base - b.fork_epoch and
        b.commits.size() == b.tip_epoch - b.fork_epoch
    })

  val P_CONV_CLOCK_01 =
    s.clients.forall(c =>
      s.appMsgs.keys().forall(mid => {
        val m = s.appMsgs.get(mid)
        val b = selectedSnapshotBranch(c)
        if (c.delivered.contains(mid)) {
          if (b.id != 0)
            m.mls_epoch > b.fork_epoch and m.mls_epoch <= b.tip_epoch and
              b.tip_epoch - m.mls_epoch <= AppPayloadPastEpochLimit
          else
            m.mls_epoch <= c.tip_epoch and c.tip_epoch - m.mls_epoch <= AppPayloadPastEpochLimit
        } else true
      }))

  val P_CONV_SOURCE_EPOCH_01 =
    s.clients.forall(c =>
      s.commits.keys().forall(cid => {
        val cm = s.commits.get(cid)
        if (c.dispositions.keys().contains(cid) and not(cm.parent_present) and not(cm.source_epoch < c.retained_anchor))
          (c.dispositions.get(cid) == Stale) iff (c.tip_epoch - cm.source_epoch > MaxRewind)
        else true
      }))

  val P_CONV_DISP_01 =
    s.clients.forall(c =>
      s.commits.keys().forall(cid => {
        val cm = s.commits.get(cid)
        if (c.dispositions.keys().contains(cid) and cm.source_epoch < c.retained_anchor)
          c.dispositions.get(cid) == Stale and not(c.deferred.contains(cid))
        else true
      }) and
      s.appMsgs.keys().forall(mid => {
        val m = s.appMsgs.get(mid)
        val b = selectedSnapshotBranch(c)
        if (b.id != 0 and losingBranchDecrypts(c, m, c.frozen_branches) and not(m.decryptable_states.contains(b.id)))
          c.invalidated.contains(mid) and not(c.deferred.contains(mid))
        else true
      }))

  val P_CONV_DEPTH_01 =
    s.clients.forall(c =>
      if (c.applied != 0)
        s.branches.keys().forall(bid => {
          val b = s.branches.get(bid)
          if (bid == c.applied) not(b.all_self_update and b.result_members.contains("a2"))
          else true
        })
      else true)

  val P_CONV_PART_01 =
    s.clients.forall(c1 => s.clients.forall(c2 =>
      if (c1.id != c2.id and c1.known == c2.known and c1.known.size() > 0 and
          c1.retained_anchor == c2.retained_anchor and c1.settled and c2.settled and
          c1.lifecycle == Stable and c2.lifecycle == Stable)
        c1.applied == c2.applied and c1.members == c2.members and c1.tip_epoch == c2.tip_epoch
      else true))

  val P_CONV_LIVE_01 =
    s.clients.forall(c =>
      if (c.settled and c.known.size() > 0 and propEligibleKnown(c))
        c.applied != 0 and (c.known.contains(c.applied) or c.applied == c.canonical)
      else true)

  // Fairness-controlled liveness observation target (checked by bounded run reachability).
  val LIVE_CLIENTS_SETTLED =
    s.progressEnabled and s.clients.forall(c => c.settled and (c.known.size() == 0 or (c.applied != 0 and c.known.contains(c.applied)))) and
    s.clients.exists(c => c.known.size() > 0)

  // Declared temporal form for future proof work only. The active pipeline does
  // not run an unbounded temporal model checker; C-CONV-LIVENESS claims only the
  // bounded safety invariant and fair/unfair bounded reachability witnesses.
  temporal EventuallySettled =
    implies(s.progressEnabled and s.clients.exists(c => c.known.size() > 0),
            eventually(s.clients.forall(c => c.settled)))

  // Deterministic reachability witnesses for each safety property.
  run PropertyWitness_P_CONV_AGREE_01 = init
    .then(addBranch(BranchA)).then(addBranch(BranchB))
    .then(deliverBranch("c1", 100)).then(deliverBranch("c1", 101))
    .then(deliverBranch("c2", 100)).then(deliverBranch("c2", 101))
    .then(startPass("c1")).then(admitBranch("c1", 100)).then(admitBranch("c1", 101))
    .then(startPass("c2")).then(admitBranch("c2", 100)).then(admitBranch("c2", 101))
    .then(cutoff("c1")).then(cutoff("c2"))
    .then(resolve("c1")).then(resolve("c2"))
    .expect(P_CONV_AGREE_01 and clientById(s.clients, "c1").selected == 100 and clientById(s.clients, "c2").selected == 100)

  run PropertyWitness_P_CONV_ORDER_01 = init
    .then(addBranch(BranchTiePrivileged)).then(addBranch(BranchTieOrdinary))
    .then(deliverBranch("c1", 100)).then(deliverBranch("c1", 101))
    .then(startPass("c1")).then(admitBranch("c1", 101)).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1"))
    .expect(P_CONV_ORDER_01 and clientById(s.clients, "c1").selected == 100)

  run PropertyWitness_P_CONV_FORK_01 = init
    .then(addBranch(BranchB))
    .expect(P_CONV_FORK_01)

  run PropertyWitness_P_CONV_CLOCK_01 = init
    .then(addBranch(BranchClock))
    .then(addAppMessage({ id: 50, mls_epoch: 2, sender: "a0", leaf: 0, payload_ok: true, decryptable_states: Set(100) }))
    .then(deliverBranch("c1", 100)).then(startPass("c1")).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .expect(P_CONV_CLOCK_01 and clientById(s.clients, "c1").delivered.size() == 0)

  run PropertyWitness_P_CONV_SOURCE_EPOCH_01 = init
    .then(addBranch(BranchSweep))
    .then(createCommit({ id: 50, author: "a2", leaf: 2, parent: 5, parent_present: false, source_epoch: 4, fork_epoch: 1, kind: "self_update", target: "", priority: Ordinary, digest: 7 }))
    .then(deliverBranch("c1", 100)).then(startPass("c1")).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .then(sweepDeferred("c1"))
    .expect(P_CONV_SOURCE_EPOCH_01 and clientById(s.clients, "c1").dispositions.get(50) == Deferred)

  run PropertyWitness_P_CONV_PARENT_01 = init
    .then(addBranch(BranchA))
    .then(createCommit({ id: 10000, author: "a2", leaf: 2, parent: 5, parent_present: false, source_epoch: 6, fork_epoch: 5, kind: "self_update", target: "", priority: Ordinary, digest: 7 }))
    .then(deliverBranch("c1", 100)).then(startPass("c1")).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1"))
    .expect(P_CONV_PARENT_01 and clientById(s.clients, "c1").dispositions.get(10000) == Deferred)

  run PropertyWitness_P_CONV_PARENT_01_Revival = init
    .then(addBranch(BranchA))
    .then(createCommit({ id: 10000, author: "a2", leaf: 2, parent: 5, parent_present: false, source_epoch: 6, fork_epoch: 5, kind: "self_update", target: "", priority: Ordinary, digest: 7 }))
    .then(deliverBranch("c1", 100)).then(startPass("c1")).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1"))
    .then(applySelected("c1"))
    .then(supplyParent(10000, 5))
    .then(startPass("c1")).then(admitBranch("c1", 100)).then(cutoff("c1")).then(resolve("c1"))
    .expect(P_CONV_PARENT_01 and clientById(s.clients, "c1").dispositions.get(10000) == Accepted)

  run PropertyWitness_P_CONV_DISP_01 = init
    .then(addBranch(BranchDispSelected)).then(addBranch(BranchDispLosing))
    .then(addAppMessage({ id: 50, mls_epoch: 6, sender: "a2", leaf: 2, payload_ok: true, decryptable_states: Set(101) }))
    .then(createCommit({ id: 60, author: "a2", leaf: 2, parent: 1, parent_present: true, source_epoch: 0, fork_epoch: 0, kind: "self_update", target: "", priority: Ordinary, digest: 8 }))
    .then(deliverBranch("c1", 100)).then(deliverBranch("c1", 101))
    .then(startPass("c1")).then(admitBranch("c1", 100)).then(admitBranch("c1", 101))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .expect(P_CONV_DISP_01 and clientById(s.clients, "c1").invalidated.contains(50) and clientById(s.clients, "c1").dispositions.get(60) == Stale)

  run PropertyWitness_P_CONV_LIVE_01 = init
    .then(addBranch(BranchA))
    .then(deliverBranch("c1", 100))
    .then(fairAdvance("c1")).then(fairSettle("c1"))
    .expect(P_CONV_LIVE_01 and clientById(s.clients, "c1").applied == 100)

  run PropertyWitness_P_CONV_LIVE_01_NoEligible = init
    .then(addBranch(BranchNoEligible))
    .then(deliverBranch("c1", 100))
    .then(fairAdvance("c1")).then(fairSettle("c1"))
    .expect(P_CONV_LIVE_01 and clientById(s.clients, "c1").applied == 0 and clientById(s.clients, "c1").settled)

  run PropertyWitness_P_CONV_WINDOW_Check = init
    .then(addBranch(BranchWindow))
    .then(addWitness(100, "a0", 1, true)).then(addWitness(100, "a1", 1, true))
    .then(addWitness(100, "a0", 3, true)).then(addWitness(100, "a1", 3, true))
    .then(addWitness(100, "a0", 4, true)).then(addWitness(100, "a1", 4, true))
    .expect(P_CONV_FORK_01 and propWitnessScore(s.branches.get(100)) == 2 and
            propQuorum(s.branches.get(100)) and propEffectiveDepth(s.branches.get(100)) == 8)

  run PropertyWitness_P_CONV_PART_01 = init
    .then(addBranch(BranchLinearAdvance)).then(addBranch(BranchLongFork))
    .then(deliverBranch("c1", 100)).then(deliverBranch("c1", 101))
    .then(startPass("c1")).then(admitBranch("c1", 100)).then(admitBranch("c1", 101))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .then(deliverBranch("c2", 100))
    .then(startPass("c2")).then(admitBranch("c2", 100))
    .then(cutoff("c2")).then(resolve("c2")).then(applySelected("c2"))
    .then(deliverBranch("c2", 101))
    .then(startPass("c2")).then(admitBranch("c2", 101))
    .then(cutoff("c2")).then(resolve("c2")).then(settleNoChange("c2"))
    .expect(P_CONV_PART_01 and clientById(s.clients, "c1").applied == 100 and clientById(s.clients, "c2").applied == 100)

  // Known protocol findings expected to be falsified by the specification model.
  run Finding_P_CONV_DEPTH_01 = init
    .then(addBranch(BranchReversal))
    .then(deliverBranch("c1", 100))
    .then(startPass("c1")).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .expect(not(P_CONV_DEPTH_01))
}
