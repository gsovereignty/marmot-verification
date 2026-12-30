// Safety, relational, fairness-controlled liveness and ambiguity-facing properties
// for the generative convergence model.
module convergence_properties {
  import types.* from "../protocol/types"
  import convergence.* from "../protocol/convergence"

  pure val BranchA: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 7, depth: 2, priority: Privileged, committer: "a0",
    digest: 9, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable, prefix_len: 0, divergence_epoch: 5, prefix_min_epoch: 5
  }

  pure val BranchB: BranchSpec = {
    base: 5, fork_epoch: 4, tip_epoch: 6, depth: 1, priority: Ordinary, committer: "a1",
    digest: 1, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable, prefix_len: 2, divergence_epoch: 4, prefix_min_epoch: 2
  }

  pure val BranchClock: BranchSpec = {
    base: 5, fork_epoch: 1, tip_epoch: 8, depth: 4, priority: Privileged, committer: "a0",
    digest: 5, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable, prefix_len: 0, divergence_epoch: 1, prefix_min_epoch: 1
  }

  pure val BranchDispSelected: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 6, depth: 3, priority: Privileged, committer: "a0",
    digest: 5, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable, prefix_len: 0, divergence_epoch: 5, prefix_min_epoch: 5
  }

  pure val BranchDispLosing: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 8, depth: 1, priority: Ordinary, committer: "a1",
    digest: 6, all_self_update: false, members: PreRemovalMembers, admins: CanonicalAdmins,
    lifecycle: Stable, prefix_len: 0, divergence_epoch: 5, prefix_min_epoch: 5
  }

  pure val BranchReversal: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 7, depth: 2, priority: Ordinary, committer: "a2",
    digest: 3, all_self_update: true, members: PreRemovalMembers, admins: CanonicalAdmins,
    lifecycle: Stable, prefix_len: 0, divergence_epoch: 5, prefix_min_epoch: 5
  }

  pure val BranchLinearAdvance: BranchSpec = {
    base: 6, fork_epoch: 6, tip_epoch: 10, depth: 4, priority: Privileged, committer: "a0",
    digest: 5, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable, prefix_len: 0, divergence_epoch: 6, prefix_min_epoch: 6
  }

  pure val BranchLongFork: BranchSpec = {
    base: 3, fork_epoch: 3, tip_epoch: 10, depth: 7, priority: Ordinary, committer: "a2",
    digest: 6, all_self_update: true, members: PreRemovalMembers, admins: CanonicalAdmins,
    lifecycle: Stable, prefix_len: 0, divergence_epoch: 3, prefix_min_epoch: 3
  }

  pure val BranchSweep: BranchSpec = {
    base: 5, fork_epoch: 1, tip_epoch: 9, depth: 1, priority: Privileged, committer: "a0",
    digest: 5, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable, prefix_len: 0, divergence_epoch: 1, prefix_min_epoch: 1
  }

  pure def propQualifyingWitnessAccounts(b: Branch, ep: int): Set[str] =
    b.witnesses.filter(w => w.valid_payload and w.branch_epoch == ep).map(w => w.sender_account)

  pure def propEpochScore(b: Branch, ep: int): int = {
    val c = propQualifyingWitnessAccounts(b, ep).size()
    if (c < WitnessQuorumSendersPerEpoch) c else WitnessQuorumSendersPerEpoch
  }

  pure def propWitnessScore(b: Branch): int =
    branchEpochs(b).fold(0, (acc, ep) => acc + propEpochScore(b, ep))

  pure def propQuorum(b: Branch): bool =
    branchEpochs(b).filter(ep => propQualifyingWitnessAccounts(b, ep).size() >= WitnessQuorumSendersPerEpoch).size() >= WitnessQuorumEpochs

  pure def propEffectiveDepth(b: Branch): int =
    b.commits.size() + (if (propQuorum(b)) MaxWitnessOverrideDepth else 0)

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
    ids.filter(id => propEligible(branchMap.get(id), base, anchor)).fold(0, (best, id) =>
      if (best == 0) id
      else if (propBetter(branchMap.get(id), branchMap.get(best))) id
      else best)

  def selectedBranch(c: Client): Branch = selectedBranchFor(c, s.branches)

  // Mandatory convergence properties.
  val P_CONV_AGREE_01 =
    s.clients.forall(c1 => s.clients.forall(c2 =>
      if (c1.id != c2.id and c1.frozen == c2.frozen and c1.pass_base == c2.pass_base and
          c1.retained_anchor == c2.retained_anchor and c1.phase >= 3 and c2.phase >= 3)
        c1.selected == c2.selected
      else true))

  val P_CONV_ORDER_01 =
    s.clients.forall(c =>
      if (c.phase == 3)
        c.selected == propSelectWinner(s.branches, c.frozen, c.pass_base, c.retained_anchor)
      else true)

  val P_CONV_PARENT_01 =
    s.clients.forall(c =>
      s.commits.keys().forall(cid => {
        val cm = s.commits.get(cid)
        if (c.dispositions.keys().contains(cid)) {
          if (not(cm.parent_present)) c.dispositions.get(cid) == Deferred and not(c.invalidated.contains(cid)) and not(c.stale.contains(cid))
          else if (cm.source_epoch < c.retained_anchor) c.dispositions.get(cid) == Stale
          else if (selectedBranch(c).id != 0 and selectedBranch(c).commits.contains(cid)) c.dispositions.get(cid) == Accepted
          else true
        } else true
      }))

  val P_CONV_FORK_01 =
    s.branches.keys().forall(bid => {
      val b = s.branches.get(bid)
      b.fork_epoch == b.divergence_epoch
    })

  val P_CONV_CLOCK_01 =
    s.clients.forall(c =>
      s.appMsgs.keys().forall(mid => {
        val m = s.appMsgs.get(mid)
        if (c.delivered.contains(mid))
          m.mls_epoch <= c.tip_epoch and c.tip_epoch - m.mls_epoch <= AppPayloadPastEpochLimit
        else true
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
          c.dispositions.get(cid) == Stale
        else true
      }) and
      s.appMsgs.keys().forall(mid => {
        val m = s.appMsgs.get(mid)
        val b = selectedBranch(c)
        if (b.id != 0 and losingBranchDecrypts(c, m, s.branches) and not(m.decryptable_states.contains(b.id)))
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
      if (c.settled and c.known.size() > 0) c.applied != 0 and c.known.contains(c.applied)
      else true)

  // Reachability target for the fairness-controlled liveness check (used with quint run --observation).
  val LIVE_CLIENTS_SETTLED =
    s.progressEnabled and s.clients.forall(c => c.settled and (c.known.size() == 0 or (c.applied != 0 and c.known.contains(c.applied)))) and
    s.clients.exists(c => c.known.size() > 0)

  pure val BranchTiePrivileged: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 6, depth: 1, priority: Privileged, committer: "a0",
    digest: 9, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable, prefix_len: 0, divergence_epoch: 5, prefix_min_epoch: 5
  }

  pure val BranchTieOrdinary: BranchSpec = {
    base: 5, fork_epoch: 5, tip_epoch: 6, depth: 1, priority: Ordinary, committer: "a1",
    digest: 1, all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins,
    lifecycle: Stable, prefix_len: 0, divergence_epoch: 5, prefix_min_epoch: 5
  }

  // Deterministic reachability witnesses for each safety property.
  run PropertyWitness_P_CONV_AGREE_01 = init
    .then(addBranch(BranchA)).then(addBranch(BranchB))
    .then(deliverBranch("c1", 100)).then(deliverBranch("c1", 101))
    .then(deliverBranch("c2", 100)).then(deliverBranch("c2", 101))
    .then(startPass("c1")).then(admitBranch("c1", 100)).then(admitBranch("c1", 101))
    .then(startPass("c2")).then(admitBranch("c2", 100)).then(admitBranch("c2", 101))
    .then(cutoff("c1")).then(cutoff("c2"))
    .then(resolve("c1")).then(resolve("c2"))
    .expect(P_CONV_AGREE_01)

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
    .then(addAppMessage({ id: 50, mls_epoch: 2, sender: "a0", leaf: 0, payload_ok: true, decryptable_states: Set(100), created_after_fork: true }))
    .then(deliverBranch("c1", 100)).then(startPass("c1")).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .expect(P_CONV_CLOCK_01)

  run PropertyWitness_P_CONV_SOURCE_EPOCH_01 = init
    .then(addBranch(BranchSweep))
    .then(createCommit({ id: 50, author: "a2", leaf: 2, parent: 5, parent_present: false, source_epoch: 5, fork_epoch: 1, kind: "self_update", target: "", priority: Ordinary, digest: 7 }))
    .then(deliverBranch("c1", 100)).then(startPass("c1")).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .then(sweepDeferred("c1"))
    .expect(P_CONV_SOURCE_EPOCH_01)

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
    .then(addAppMessage({ id: 50, mls_epoch: 6, sender: "a2", leaf: 2, payload_ok: true, decryptable_states: Set(101), created_after_fork: true }))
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

  // Known protocol findings expected to be falsified by the specification model.
  run Finding_P_CONV_DEPTH_01 = init
    .then(addBranch(BranchReversal))
    .then(deliverBranch("c1", 100))
    .then(startPass("c1")).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .expect(not(P_CONV_DEPTH_01))

  run Finding_P_CONV_PART_01 = init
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
    .expect(not(P_CONV_PART_01))
}
