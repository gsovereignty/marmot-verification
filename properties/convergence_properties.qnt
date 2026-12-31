// Safety, relational and bounded-reachability properties for the generative
// convergence model. Each property is stated over recorded client state in a
// form that does not call the model's own decision functions: divergence is
// measured as the size of the shared commit path, and branch order as one
// integer key built from spec-source/protocol-core/convergence.md "Branch selection".
module convergence_properties {
  import types.* from "../protocol/types"
  import convergence.* from "../protocol/convergence"

  pure def spec(forkEp: int, tipEp: int, prio: int, committer: str, digest: int): BranchSpec = {
    fork_epoch: forkEp, tip_epoch: tipEp, priority: prio, committer: committer, digest: digest,
    all_self_update: false, members: CanonicalMembers, admins: CanonicalAdmins, lifecycle: Stable
  }

  pure val BranchA: BranchSpec = spec(5, 7, Privileged, "a0", 9)
  pure val BranchB: BranchSpec = spec(4, 6, Ordinary, "a1", 11)
  pure val BranchTiePrivileged: BranchSpec = spec(5, 7, Privileged, "a1", 19)
  pure val BranchTieOrdinary: BranchSpec = spec(5, 7, Ordinary, "a0", 12)
  pure val BranchShortOld: BranchSpec = spec(1, 2, Privileged, "a0", 13)
  pure val BranchDeep: BranchSpec = spec(3, 9, Ordinary, "a1", 14)
  pure val BranchExtendsCanon: BranchSpec = spec(6, 8, Ordinary, "a2", 15)
  pure val BranchLong: BranchSpec = spec(5, 12, Privileged, "a0", 16)
  pure val BranchSelected: BranchSpec = spec(5, 9, Privileged, "a0", 17)
  pure val BranchLosing: BranchSpec =
    spec(5, 8, Ordinary, "a1", 18).with("members", PreRemovalMembers)
  pure val BranchNearTip: BranchSpec = spec(6, 7, Privileged, "a0", 21)
  pure val BranchFarFork: BranchSpec = spec(1, 8, Privileged, "a0", 22)
  pure val BranchReversal: BranchSpec =
    spec(5, 8, Ordinary, "a2", 23).with("all_self_update", true).with("members", PreRemovalMembers)

  // ---- Independent re-statements of the upstream rules ----

  // Divergence epoch = number of commits two chains share from genesis.
  pure def sharedLen(a: Branch, b: Branch): int =
    pathCommits(a).intersect(pathCommits(b)).size()

  // Distinct accounts with a valid witness at `ep` on the path of chain `c`.
  pure def propSenders(snap: int -> Branch, c: Branch, ep: int): Set[str] =
    Accounts.filter(a => snap.keys().exists(id =>
      (if (c.id == CanonId or ep > c.fork_epoch) id == c.id else id == CanonId) and
      snap.get(id).witnesses.exists(w => w.sender_account == a and w.branch_epoch == ep and w.valid_payload)))

  // Lexicographic selection key packed into one integer (larger wins):
  // effective depth, quorum, witness score, privileged-before-ordinary,
  // lower committer, lower digest.
  pure def propKey(snap: int -> Branch, c: Branch, forkEp: int): int = {
    val counts = (forkEp + 1).to(c.tip_epoch)
      .filter(ep => ep + AppPayloadPastEpochLimit >= c.tip_epoch)
      .map(ep => (ep, propSenders(snap, c, ep).size()))
    val score = counts.fold(0, (acc, p) =>
      acc + (if (p._2 > WitnessQuorumSendersPerEpoch) WitnessQuorumSendersPerEpoch else p._2))
    val q = if (counts.filter(p => p._2 >= WitnessQuorumSendersPerEpoch).size() >= WitnessQuorumEpochs) 1 else 0
    val depth = (c.tip_epoch - forkEp) + q * MaxWitnessOverrideDepth
    ((((depth * 2 + q) * 64 + score) * 2 + (1 - c.tip_priority)) * 4 + (3 - accountRank(c.tip_committer))) * 1024
      + (1023 - c.tip_digest)
  }

  pure def resolved(c: Client): bool =
    c.phase == 3 or (c.phase == 0 and c.passes > 0)

  pure def propCandidates(c: Client): Set[int] =
    c.frozen.union(Set(c.frozen_canonical)).filter(id =>
      c.frozen_branches.keys().contains(id) and
      (id == c.frozen_canonical or
        (sharedLen(c.frozen_branches.get(c.frozen_canonical), c.frozen_branches.get(id)) >= c.retained_anchor and
         c.pass_base - sharedLen(c.frozen_branches.get(c.frozen_canonical), c.frozen_branches.get(id)) <= MaxRewind)))

  pure def propCommonFork(c: Client): int =
    propCandidates(c).exclude(Set(c.frozen_canonical)).fold(
      c.frozen_branches.get(c.frozen_canonical).tip_epoch,
      (acc, id) => {
        val n = sharedLen(c.frozen_branches.get(c.frozen_canonical), c.frozen_branches.get(id))
        if (n < acc) n else acc
      })

  pure def quiescent(c: Client): bool =
    c.phase == 0 and c.settled and c.full_pass and c.lifecycle == Stable

  // Chains the client classified at its last projection.
  def viewChain(id: int): Branch = s.branches.get(id)

  def offPathIds(c: Client): Set[int] =
    c.view_ids.filter(id => id != c.canonical)

  def missingParentCommits(c: Client): Set[int] =
    s.commits.keys().filter(cid =>
      not(s.commits.get(cid).parent_present) and s.commits.get(cid).source_epoch >= c.retained_anchor and
      c.commit_disp.keys().contains(cid))

  def decryptsOnPathOf(c: Client, m: AppMessage, target: int): bool =
    m.mls_epoch <= viewChain(target).tip_epoch and
    m.decryptable_states.exists(id => c.view_ids.contains(id) and
      (id == target or sharedLen(viewChain(target), viewChain(id)) >= m.mls_epoch))

  // ---- Properties ----

  // convergence.md L16-18, L113-121: the same frozen batch resolves the same way.
  val P_CONV_AGREE_01 =
    s.clients.forall(c1 => s.clients.forall(c2 =>
      (c1.id != c2.id and resolved(c1) and resolved(c2) and
       c1.frozen == c2.frozen and c1.frozen_canonical == c2.frozen_canonical and
       c1.frozen_branches == c2.frozen_branches and
       c1.pass_base == c2.pass_base and c1.retained_anchor == c2.retained_anchor)
      implies c1.selected == c2.selected))

  val NV_P_CONV_AGREE_01 =
    s.clients.exists(c1 => s.clients.exists(c2 =>
      c1.id != c2.id and resolved(c1) and resolved(c2) and
      c1.frozen == c2.frozen and c1.frozen_canonical == c2.frozen_canonical and
      c1.frozen_branches == c2.frozen_branches and c1.pass_base == c2.pass_base and
      propCandidates(c1).size() >= 2))

  // convergence.md "Branch selection" and "Fork detection": the selected chain
  // is an eligible candidate (the canonical suffix included) that no other
  // eligible candidate outranks.
  val P_CONV_ORDER_01 =
    s.clients.forall(c =>
      resolved(c) implies
        (propCandidates(c).contains(c.selected) and
         propCandidates(c).forall(id =>
           propKey(c.frozen_branches, c.frozen_branches.get(id), propCommonFork(c)) <=
           propKey(c.frozen_branches, c.frozen_branches.get(c.selected), propCommonFork(c)))))

  // Hard case: at least three candidates and the canonical suffix lost.
  val NV_P_CONV_ORDER_01 =
    s.clients.exists(c => resolved(c) and propCandidates(c).size() >= 3 and c.selected != c.frozen_canonical)

  // convergence.md L212-229: a commit whose parent is unavailable is deferred
  // or (once expired) stale, and is never rejected merely for the absent parent.
  val P_CONV_PARENT_01 =
    s.clients.forall(c =>
      missingParentCommits(c).forall(cid =>
        (c.commit_disp.get(cid) == Deferred or c.commit_disp.get(cid) == Stale) and
        not(c.commit_rejections.keys().contains(cid))))

  val NV_P_CONV_PARENT_01 =
    s.clients.exists(c => missingParentCommits(c).exists(cid =>
      c.commit_disp.get(cid) == Deferred and s.commits.get(cid).kind != "valid"))

  // convergence.md L234-236: fork_epoch is where the branch diverged from the
  // retained canonical state the pass started from.
  val P_CONV_FORK_01 =
    s.branches.keys().forall(bid =>
      s.branches.get(bid).commits.size() == s.branches.get(bid).tip_epoch - s.branches.get(bid).fork_epoch) and
    s.clients.forall(c =>
      c.frozen_forks.keys().forall(id =>
        c.frozen_forks.get(id) ==
          sharedLen(c.frozen_branches.get(c.frozen_canonical), c.frozen_branches.get(id))))

  // Hard case: neither chain is the original canonical chain.
  val NV_P_CONV_FORK_01 =
    s.clients.exists(c => c.frozen_canonical != CanonId and
      c.frozen_forks.keys().exists(id => id != CanonId and id != c.frozen_canonical))

  // retained-history.md "App-payload retention": delivery uses the canonical
  // tip as the reference epoch, and only payloads that decrypt on the selected path.
  val P_CONV_CLOCK_01 =
    s.clients.forall(c =>
      c.delivered.forall(mid =>
        s.appMsgs.get(mid).payload_ok and
        s.appMsgs.get(mid).mls_epoch <= c.tip_epoch and
        c.tip_epoch - s.appMsgs.get(mid).mls_epoch <= AppPayloadPastEpochLimit and
        decryptsOnPathOf(c, s.appMsgs.get(mid), c.canonical)))

  val NV_P_CONV_CLOCK_01 =
    s.clients.exists(c => c.canonical != CanonId and c.delivered.size() > 0)

  // convergence.md L213-217: deferred expiry is `tip - source_epoch > max_rewind_commits`.
  val P_CONV_SOURCE_EPOCH_01 =
    s.clients.forall(c =>
      missingParentCommits(c).forall(cid =>
        (c.commit_disp.get(cid) == Stale) iff (c.tip_epoch - s.commits.get(cid).source_epoch > MaxRewind)))

  val NV_P_CONV_SOURCE_EPOCH_01 =
    s.clients.exists(c => missingParentCommits(c).exists(cid => c.commit_disp.get(cid) == Stale))

  // convergence.md L389-403 and foundation/errors.md L36-68.
  val P_CONV_DISP_01 =
    s.clients.forall(c =>
      // (a) commits on the selected path are accepted
      (c.view_ids.contains(c.canonical) implies
        pathCommits(viewChain(c.canonical)).forall(cid => c.commit_disp.get(cid) == Accepted)) and
      // (b) commits retained only on a non-selected chain are deferred while
      //     that chain is inside the live horizon, stale after
      offPathIds(c).forall(id =>
        viewChain(id).commits.exclude(pathCommits(viewChain(c.canonical))).forall(cid =>
          if (sharedLen(viewChain(c.canonical), viewChain(id)) >= c.retained_anchor and
              c.tip_epoch - sharedLen(viewChain(c.canonical), viewChain(id)) <= MaxRewind)
            c.commit_disp.get(cid) == Deferred
          else c.commit_disp.get(cid) == Stale)) and
      // (c) rejection categories are never dispositions, and rejected input has none
      c.commit_disp.keys().forall(cid =>
        c.commit_disp.get(cid) == Accepted or c.commit_disp.get(cid) == Deferred or c.commit_disp.get(cid) == Stale) and
      c.commit_rejections.keys().forall(cid => not(c.commit_disp.keys().contains(cid))) and
      c.msg_rejections.keys().forall(mid => not(c.msg_disp.keys().contains(mid))) and
      // (d) a payload inside the window that decrypts only on losing chains is
      //     invalidated and withdrawn from output
      c.msg_disp.keys().forall(mid =>
        (c.msg_disp.get(mid) == Invalidated) iff
          (c.tip_epoch - s.appMsgs.get(mid).mls_epoch <= AppPayloadPastEpochLimit and
           not(decryptsOnPathOf(c, s.appMsgs.get(mid), c.canonical)) and
           offPathIds(c).exists(id => decryptsOnPathOf(c, s.appMsgs.get(mid), id)))) and
      c.msg_disp.keys().forall(mid => c.msg_disp.get(mid) == Invalidated implies not(c.delivered.contains(mid))))

  val NV_P_CONV_DISP_01 =
    s.clients.exists(c =>
      c.msg_disp.keys().exists(mid => c.msg_disp.get(mid) == Invalidated) and
      c.commit_disp.keys().exists(cid => cid >= 1000 and c.commit_disp.get(cid) == Deferred))

  val NV_P_CONV_DISP_01_STALE =
    s.clients.exists(c => c.commit_disp.keys().exists(cid => cid >= 1000 and c.commit_disp.get(cid) == Stale))

  val NV_P_CONV_DISP_01_REJECT =
    s.clients.exists(c => c.commit_rejections.keys().size() > 0)

  // Observation, not an upstream requirement: a privileged removal can be
  // displaced by a longer branch made only of ordinary self-updates.
  // convergence.md L153-155 says upstream does not guarantee otherwise.
  val P_CONV_DEPTH_01 =
    s.clients.forall(c =>
      not(s.branches.get(c.canonical).all_self_update and c.members.contains("a2")))

  // convergence.md L139-142: after input closes, dividing the same retained
  // input across passes must not change the eventual canonical result.
  val P_CONV_PART_01 =
    s.clients.forall(c1 => s.clients.forall(c2 =>
      (c1.id != c2.id and quiescent(c1) and quiescent(c2) and c1.known == c2.known and
       c1.retained_anchor == c2.retained_anchor)
      implies (c1.canonical == c2.canonical and c1.members == c2.members and c1.tip_epoch == c2.tip_epoch)))

  // At quiescence no retained eligible candidate outranks the canonical chain.
  val P_CONV_LIVE_01 =
    s.clients.forall(c =>
      quiescent(c) implies
        c.known.forall(id =>
          (id == c.canonical or
           sharedLen(viewChain(c.canonical), viewChain(id)) < c.retained_anchor or
           c.tip_epoch - sharedLen(viewChain(c.canonical), viewChain(id)) > MaxRewind) or
          propKey(s.branches, viewChain(id), propCommonFork(c)) <=
            propKey(s.branches, viewChain(c.canonical), propCommonFork(c))))

  val NV_P_CONV_LIVE_01 =
    s.clients.exists(c => quiescent(c) and c.canonical != CanonId and c.known.size() >= 3)

  // Fairness-controlled liveness observation target (bounded reachability only).
  val LIVE_CLIENTS_SETTLED =
    s.progressEnabled and s.clients.forall(c => quiescent(c)) and
    s.clients.exists(c => c.known.size() > 1)

  // Declared temporal form for future proof work only. The active pipeline does
  // not run a temporal model checker.
  temporal EventuallySettled =
    implies(s.progressEnabled and s.clients.exists(c => c.known.size() > 1),
            eventually(s.clients.forall(c => c.settled)))

  // ---- Deterministic witnesses ----

  run PropertyWitness_P_CONV_AGREE_01 = init
    .then(addBranch(BranchA)).then(addBranch(BranchB))
    .then(deliverBranch("c1", 100)).then(deliverBranch("c1", 101))
    .then(deliverBranch("c2", 100)).then(deliverBranch("c2", 101))
    .then(startPass("c1")).then(admitBranch("c1", 100)).then(admitBranch("c1", 101))
    .then(startPass("c2")).then(admitBranch("c2", 101)).then(admitBranch("c2", 100))
    .then(cutoff("c1")).then(cutoff("c2"))
    .then(resolve("c1")).then(resolve("c2"))
    .expect(P_CONV_AGREE_01 and NV_P_CONV_AGREE_01 and
            clientById(s.clients, "c1").selected == 100 and clientById(s.clients, "c2").selected == 100)

  // c1: priority breaks a depth tie. c2: a one-commit branch from epoch 1
  // does not displace the five-commit canonical suffix.
  run PropertyWitness_P_CONV_ORDER_01 = init
    .then(addBranch(BranchTiePrivileged)).then(addBranch(BranchTieOrdinary)).then(addBranch(BranchShortOld))
    .then(deliverBranch("c1", 100)).then(deliverBranch("c1", 101))
    .then(startPass("c1")).then(admitBranch("c1", 101)).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1"))
    .then(deliverBranch("c2", 102))
    .then(startPass("c2")).then(admitBranch("c2", 102))
    .then(cutoff("c2")).then(resolve("c2")).then(applySelected("c2"))
    .expect(P_CONV_ORDER_01 and clientById(s.clients, "c1").selected == 100 and
            clientById(s.clients, "c2").selected == CanonId and clientById(s.clients, "c2").tip_epoch == CanonTip)

  // After c1 moves to chain 100 (forked at 5), chain 101 (forked at 3)
  // diverges from it at 3 and chain 102 (forked from the old tip at 6) at 5.
  run PropertyWitness_P_CONV_FORK_01 = init
    .then(addBranch(BranchA)).then(addBranch(BranchDeep)).then(addBranch(BranchExtendsCanon))
    .then(deliverBranch("c1", 100))
    .then(startPass("c1")).then(admitBranch("c1", 100)).then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .then(deliverBranch("c1", 101)).then(deliverBranch("c1", 102))
    .then(startPass("c1")).then(admitBranch("c1", 101)).then(admitBranch("c1", 102)).then(cutoff("c1"))
    .expect(P_CONV_FORK_01 and NV_P_CONV_FORK_01 and
            clientById(s.clients, "c1").frozen_forks.get(101) == 3 and
            clientById(s.clients, "c1").frozen_forks.get(102) == 5)

  run PropertyWitness_P_CONV_CLOCK_01 = init
    .then(addBranch(BranchLong))
    .then(addAppMessage({ id: 50, mls_epoch: 6, sender: "a0", leaf: 0, payload_ok: true, decryptable_states: Set(100) }))
    .then(addAppMessage({ id: 51, mls_epoch: 8, sender: "a0", leaf: 0, payload_ok: true, decryptable_states: Set(100) }))
    .then(addAppMessage({ id: 52, mls_epoch: 3, sender: "a0", leaf: 0, payload_ok: true, decryptable_states: Set(CanonId) }))
    .then(deliverBranch("c1", 100)).then(startPass("c1")).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .expect(P_CONV_CLOCK_01 and NV_P_CONV_CLOCK_01 and clientById(s.clients, "c1").delivered == Set(51) and
            clientById(s.clients, "c1").msg_disp.get(50) == Stale and clientById(s.clients, "c1").msg_disp.get(52) == Stale)

  run PropertyWitness_P_CONV_SOURCE_EPOCH_01 = init
    .then(addBranch(BranchLong))
    .then(createCommit({ id: 50, author: "a2", leaf: 2, parent: 0, parent_present: false, source_epoch: 5, fork_epoch: 5, kind: "valid", target: "", priority: Ordinary, digest: 70 }))
    .then(createCommit({ id: 51, author: "a2", leaf: 2, parent: 0, parent_present: false, source_epoch: 7, fork_epoch: 7, kind: "valid", target: "", priority: Ordinary, digest: 71 }))
    .then(sweepDeferred("c1"))
    .expect(clientById(s.clients, "c1").commit_disp.get(50) == Deferred)
    .then(deliverBranch("c1", 100)).then(startPass("c1")).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .expect(P_CONV_SOURCE_EPOCH_01 and NV_P_CONV_SOURCE_EPOCH_01 and
            clientById(s.clients, "c1").commit_disp.get(50) == Stale and
            clientById(s.clients, "c1").commit_disp.get(51) == Deferred)

  // Commit 50 is valid but its parent is missing: deferred. When the parent
  // arrives it replays into a one-commit branch that extends the tip, wins the
  // next pass and is accepted. Commit 51 fails authorization: deferred while
  // its parent is missing, terminally rejected (no disposition) afterwards.
  run PropertyWitness_P_CONV_PARENT_01 = init
    .then(createCommit({ id: 50, author: "a1", leaf: 1, parent: 0, parent_present: false, source_epoch: 6, fork_epoch: 6, kind: "valid", target: "", priority: Ordinary, digest: 70 }))
    .then(createCommit({ id: 51, author: "a3", leaf: 2, parent: 0, parent_present: false, source_epoch: 6, fork_epoch: 6, kind: "authorization_fail", target: "", priority: Ordinary, digest: 71 }))
    .then(sweepDeferred("c1"))
    .expect(P_CONV_PARENT_01 and NV_P_CONV_PARENT_01 and
            clientById(s.clients, "c1").commit_disp.get(50) == Deferred and
            clientById(s.clients, "c1").commit_disp.get(51) == Deferred)
    .then(supplyParent(50)).then(supplyParent(51))
    .then(startPass("c1")).then(admitBranch("c1", 100)).then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .expect(P_CONV_PARENT_01 and clientById(s.clients, "c1").commit_disp.get(50) == Accepted and
            not(clientById(s.clients, "c1").commit_disp.keys().contains(51)) and
            clientById(s.clients, "c1").commit_rejections.get(51) == AuthorizationFailed)

  // Chain 100 wins. Chain 101 loses but stays inside the horizon (deferred);
  // chain 102 forked at epoch 1 falls outside it once the tip is 9 (stale).
  run PropertyWitness_P_CONV_DISP_01 = init
    .then(addBranch(BranchSelected)).then(addBranch(BranchLosing)).then(addBranch(BranchShortOld))
    .then(addAppMessage({ id: 50, mls_epoch: 6, sender: "a2", leaf: 2, payload_ok: true, decryptable_states: Set(101) }))
    .then(addAppMessage({ id: 51, mls_epoch: 7, sender: "a0", leaf: 0, payload_ok: true, decryptable_states: Set(100) }))
    .then(addAppMessage({ id: 52, mls_epoch: 7, sender: "a0", leaf: 0, payload_ok: false, decryptable_states: Set(100) }))
    .then(createCommit({ id: 60, author: "a2", leaf: 2, parent: 0, parent_present: true, source_epoch: 0, fork_epoch: 0, kind: "valid", target: "", priority: Ordinary, digest: 72 }))
    .then(createCommit({ id: 61, author: "a3", leaf: 2, parent: 0, parent_present: true, source_epoch: 6, fork_epoch: 6, kind: "bad_signature", target: "", priority: Ordinary, digest: 73 }))
    .then(deliverBranch("c1", 100)).then(deliverBranch("c1", 101)).then(deliverBranch("c1", 102))
    .then(startPass("c1")).then(admitBranch("c1", 100)).then(admitBranch("c1", 101)).then(admitBranch("c1", 102))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .expect(P_CONV_DISP_01 and NV_P_CONV_DISP_01 and NV_P_CONV_DISP_01_STALE and NV_P_CONV_DISP_01_REJECT and
            clientById(s.clients, "c1").canonical == 100 and
            clientById(s.clients, "c1").commit_disp.get(100009) == Accepted and
            clientById(s.clients, "c1").commit_disp.get(1005) == Accepted and
            clientById(s.clients, "c1").commit_disp.get(1006) == Deferred and
            clientById(s.clients, "c1").commit_disp.get(101008) == Deferred and
            clientById(s.clients, "c1").commit_disp.get(102002) == Stale and
            clientById(s.clients, "c1").commit_disp.get(60) == Stale and
            clientById(s.clients, "c1").commit_rejections.get(61) == InvalidSignature and
            clientById(s.clients, "c1").msg_disp.get(50) == Invalidated and
            clientById(s.clients, "c1").delivered == Set(51) and
            clientById(s.clients, "c1").msg_rejections.get(52) == InvalidEncoding)

  // Fair schedule: the first full pass moves to chain 101, the second confirms
  // it and the client is quiescent.
  run PropertyWitness_P_CONV_LIVE_01 = init
    .then(addBranch(BranchA)).then(addBranch(BranchSelected))
    .then(deliverBranch("c1", 100)).then(deliverBranch("c1", 101))
    .then(fairAdvance("c1")).then(fairSettle("c1"))
    .expect(not(quiescent(clientById(s.clients, "c1"))))
    .then(fairAdvance("c1")).then(fairSettle("c1"))
    .expect(P_CONV_LIVE_01 and NV_P_CONV_LIVE_01 and quiescent(clientById(s.clients, "c1")) and
            clientById(s.clients, "c1").canonical == 101)

  // Two valid witnesses at one branch epoch give quorum and the bounded depth boost.
  run PropertyWitness_P_CONV_WINDOW_Check = init
    .then(addBranch(BranchA))
    .then(addWitness(100, "a0", 5, true)).then(addWitness(100, "a1", 5, true))
    .then(addWitness(100, "a0", 6, true)).then(addWitness(100, "a1", 6, true))
    .expect(witnessScore(s.branches.get(CanonId), s.branches.get(100), 5) == 2 and
            witnessQuorumMet(s.branches.get(CanonId), s.branches.get(100), 5) and
            effectiveDepth(s.branches.get(CanonId), s.branches.get(100), 5) == 3)

  // ---- Findings expected to be falsified ----

  // c1 retains the near branch first and moves to tip 7; the far branch then
  // forks six epochs behind its base and is ineligible. c2 retains the far
  // branch first (five epochs behind base 6, eligible) and moves to tip 8; the
  // near branch then diverges at epoch 1 from c2's chain and is ineligible.
  // Same retained input, both quiescent, different canonical chains.
  run Finding_P_CONV_PART_01 = init
    .then(addBranch(BranchNearTip)).then(addBranch(BranchFarFork))
    .then(deliverBranch("c1", 100)).then(fairAdvance("c1")).then(fairSettle("c1"))
    .then(deliverBranch("c1", 101)).then(fairAdvance("c1")).then(fairSettle("c1"))
    .then(deliverBranch("c2", 101)).then(fairAdvance("c2")).then(fairSettle("c2"))
    .then(deliverBranch("c2", 100)).then(fairAdvance("c2")).then(fairSettle("c2"))
    .expect(not(P_CONV_PART_01) and
            quiescent(clientById(s.clients, "c1")) and quiescent(clientById(s.clients, "c2")) and
            clientById(s.clients, "c1").canonical == 100 and clientById(s.clients, "c2").canonical == 101)

  // The canonical suffix (privileged removal of a2, depth 1 from epoch 5)
  // competes and loses to a three-commit self-update-only branch.
  run Finding_P_CONV_DEPTH_01 = init
    .then(addBranch(BranchReversal))
    .then(deliverBranch("c1", 100))
    .then(startPass("c1")).then(admitBranch("c1", 100))
    .then(cutoff("c1")).then(resolve("c1")).then(applySelected("c1"))
    .expect(not(P_CONV_DEPTH_01) and clientById(s.clients, "c1").canonical == 100 and
            propCandidates(clientById(s.clients, "c1")).size() == 2)
}
