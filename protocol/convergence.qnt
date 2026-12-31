// Generative multi-client convergence model.
//
// Chains: chain 1 is the original canonical chain (tip epoch 6). Every other
// chain diverges from it at `fork_epoch` and owns the commits after that epoch.
// A client's canonical state is one chain. In a pass the client's current
// canonical chain is itself a candidate (the "retained canonical suffix",
// spec-source/protocol-core/convergence.md "Fork detection"), so a divergent
// branch wins only by beating it under "Branch selection".
//
// Modelling decision (not upstream text): when candidates diverge from the
// canonical chain at different epochs, every candidate including the canonical
// suffix is measured from the earliest divergence epoch among the eligible
// candidates (`commonFork`). Upstream defines the comparison for candidates
// "from a shared fork_epoch" and does not spell out the mixed case.
module convergence {
  import types.* from "./types"

  type ConvState = {
    branches: int -> Branch,
    commits: int -> Commit,
    appMsgs: int -> AppMessage,
    clients: Set[Client],
    nextId: int,
    progressEnabled: bool
  }

  type BranchSpec = {
    fork_epoch: int,
    tip_epoch: int,
    priority: int,
    committer: str,
    digest: int,
    all_self_update: bool,
    members: Set[str],
    admins: Set[str],
    lifecycle: int
  }

  var s: ConvState

  pure val Accounts = Set("a0", "a1", "a2", "a3")

  pure val CanonId = 1
  pure val CanonTip = 6

  pure val CanonicalMembers: Set[str] = Set("a0", "a1")
  pure val CanonicalAdmins: Set[str] = Set("a0")
  pure val PreRemovalMembers: Set[str] = Set("a0", "a1", "a2")

  // Constant-window epochs: modeled branches have 1..7 commits after the fork
  // (addBranch/random/prepared/witness specs); offsets cover that range so Apalache
  // sees constant integer ranges.
  pure val BranchEpochOffsets: Set[int] = Set(1, 2, 3, 4, 5, 6, 7)
  pure val CanonPathOffsets: Set[int] = Set(1, 2, 3, 4, 5, 6)
  pure val WindowOffsets: Set[int] = Set(0, 1, 2, 3, 4, 5)
  pure val WitnessEpochOffsets: Set[int] = Set(0, 1, 2, 3, 4, 5, 6, 7, 8)
  pure def ownCommitIds(id: int, forkEp: int, tipEp: int): Set[int] =
    BranchEpochOffsets.map(k => forkEp + k).filter(e => e <= tipEp).map(e => id * 1000 + e)

  // The original canonical chain: epochs 1..6, tip commit is the privileged
  // admin removal of a2 by a0.
  pure val CanonChain: Branch = {
    id: CanonId, commits: ownCommitIds(CanonId, 0, CanonTip), fork_epoch: 0, tip_epoch: CanonTip,
    tip_priority: Privileged, tip_committer: "a0", tip_digest: 6, witnesses: Set(),
    all_self_update: false, result_members: CanonicalMembers, result_admins: CanonicalAdmins,
    result_lifecycle: Stable
  }

  pure def mkInitialClient(id: str): Client = {
    id: id,
    canonical: CanonId,
    tip_epoch: CanonTip,
    retained_anchor: 1,
    known: Set(CanonId),
    admitted: Set(),
    pass_base: CanonTip,
    phase: 0,
    frozen: Set(),
    frozen_branches: Map(),
    frozen_canonical: CanonId,
    frozen_forks: Map(),
    selected: 0,
    view_ids: Set(),
    commit_disp: Map(),
    msg_disp: Map(),
    commit_rejections: Map(),
    msg_rejections: Map(),
    delivered: Set(),
    withdrawn: Set(),
    settled: true,
    full_pass: false,
    passes: 0,
    lifecycle: Stable,
    members: CanonicalMembers,
    admins: CanonicalAdmins
  }

  action init = all {
    s' = {
      branches: Map().put(CanonId, CanonChain),
      commits: Map(),
      appMsgs: Map(),
      clients: Set(mkInitialClient("c1"), mkInitialClient("c2")),
      nextId: 100,
      progressEnabled: true
    }
  }

  // ---- Chain structure ----

  // Every commit on the path from genesis to the chain tip.
  pure def pathCommits(b: Branch): Set[int] =
    if (b.id == CanonId) b.commits
    else CanonPathOffsets.filter(k => k <= b.fork_epoch).map(k => CanonId * 1000 + k).union(b.commits)

  // convergence.md "Candidate branches": fork_epoch is the epoch where the
  // branch diverged from retained canonical state.
  pure def divergenceEpoch(a: Branch, b: Branch): int =
    if (a.id == b.id) a.tip_epoch
    else if (a.id == CanonId) b.fork_epoch
    else if (b.id == CanonId) a.fork_epoch
    else if (a.fork_epoch < b.fork_epoch) a.fork_epoch
    else b.fork_epoch

  // convergence.md "Eligibility": pass_base_epoch - fork_epoch <= max_rewind_commits,
  // and no state older than the retained anchor is needed.
  pure def candidateEligible(cur: Branch, c: Branch, base: int, anchor: int): bool =
    c.id == cur.id or
    (divergenceEpoch(cur, c) >= anchor and base - divergenceEpoch(cur, c) <= MaxRewind)

  pure def commonFork(cur: Branch, cands: Set[Branch]): int =
    cands.filter(c => c.id != cur.id).fold(cur.tip_epoch, (acc, c) =>
      if (divergenceEpoch(cur, c) < acc) divergenceEpoch(cur, c) else acc)

  // ---- Witness scoring (convergence.md "App-payload witnesses") ----

  // Epochs at or before a chain's own fork belong to the original canonical
  // chain, so their witnesses are the canonical chain's witnesses.
  pure def chainWitnessSenders(canon: Branch, c: Branch, ep: int): Set[str] = {
    val src = if (c.id != CanonId and ep <= c.fork_epoch) canon else c
    src.witnesses.filter(w => w.valid_payload and w.branch_epoch == ep).map(w => w.sender_account)
  }

  pure def scoredEpochs(c: Branch, forkEp: int): Set[int] =
    WindowOffsets.map(o => c.tip_epoch - o).filter(ep => ep > forkEp)

  pure def epochWitnessScore(canon: Branch, c: Branch, ep: int): int = {
    val n = chainWitnessSenders(canon, c, ep).size()
    if (n < WitnessQuorumSendersPerEpoch) n else WitnessQuorumSendersPerEpoch
  }

  pure def witnessScore(canon: Branch, c: Branch, forkEp: int): int =
    scoredEpochs(c, forkEp).fold(0, (acc, ep) => acc + epochWitnessScore(canon, c, ep))

  pure def witnessQuorumMet(canon: Branch, c: Branch, forkEp: int): bool =
    scoredEpochs(c, forkEp).filter(ep =>
      chainWitnessSenders(canon, c, ep).size() >= WitnessQuorumSendersPerEpoch).size() >= WitnessQuorumEpochs

  pure def rawDepth(c: Branch, forkEp: int): int = c.tip_epoch - forkEp

  pure def effectiveDepth(canon: Branch, c: Branch, forkEp: int): int =
    rawDepth(c, forkEp) + (if (witnessQuorumMet(canon, c, forkEp)) MaxWitnessOverrideDepth else 0)

  pure def accountRank(a: str): int =
    if (a == "a0") 0 else if (a == "a1") 1 else if (a == "a2") 2 else 3

  // convergence.md "Branch selection": the six criteria, in order.
  pure def beats(canon: Branch, forkEp: int, a: Branch, b: Branch): bool =
    if (effectiveDepth(canon, a, forkEp) != effectiveDepth(canon, b, forkEp))
      effectiveDepth(canon, a, forkEp) > effectiveDepth(canon, b, forkEp)
    else if (witnessQuorumMet(canon, a, forkEp) != witnessQuorumMet(canon, b, forkEp))
      witnessQuorumMet(canon, a, forkEp)
    else if (witnessScore(canon, a, forkEp) != witnessScore(canon, b, forkEp))
      witnessScore(canon, a, forkEp) > witnessScore(canon, b, forkEp)
    else if (a.tip_priority != b.tip_priority)
      a.tip_priority < b.tip_priority
    else if (a.tip_committer != b.tip_committer)
      accountRank(a.tip_committer) < accountRank(b.tip_committer)
    else
      a.tip_digest < b.tip_digest

  pure def eligibleIds(branchMap: int -> Branch, ids: Set[int], curId: int, base: int, anchor: int): Set[int] =
    ids.union(Set(curId)).filter(id => branchMap.keys().contains(id) and
      candidateEligible(branchMap.get(curId), branchMap.get(id), base, anchor))

  // The current canonical chain is always a candidate. Returns the winning chain id.
  pure def selectWinner(branchMap: int -> Branch, ids: Set[int], curId: int, base: int, anchor: int): int = {
    val elig = eligibleIds(branchMap, ids, curId, base, anchor)
    val forkEp = commonFork(branchMap.get(curId), elig.map(id => branchMap.get(id)))
    elig.fold(curId, (best, id) =>
      if (beats(branchMap.get(CanonId), forkEp, branchMap.get(id), branchMap.get(best))) id else best)
  }

  pure def modelWinner(cl: Client): int =
    selectWinner(cl.frozen_branches, cl.frozen, cl.frozen_canonical, cl.pass_base, cl.retained_anchor)

  pure def snapshotBranches(branchMap: int -> Branch, ids: Set[int]): int -> Branch =
    ids.fold(Map(), (acc, id) => if (branchMap.keys().contains(id)) acc.put(id, branchMap.get(id)) else acc)

  // ---- Dispositions (convergence.md "Applying the selected branch", foundation/errors.md) ----

  // convergence.md "Eligibility": a losing branch stays eligible for a later
  // pass while its fork is inside the horizon measured from the live tip.
  pure def chainLiveEligible(cur: Branch, c: Branch, tip: int, anchor: int): bool =
    divergenceEpoch(cur, c) >= anchor and tip - divergenceEpoch(cur, c) <= MaxRewind

  pure def chainCommitDisposition(cur: Branch, c: Branch, cid: int, tip: int, anchor: int): str =
    if (pathCommits(cur).contains(cid)) Accepted
    else if (chainLiveEligible(cur, c, tip, anchor)) Deferred
    else Stale

  // Standalone retained commits: beyond the anchor is stale; a commit whose
  // parent is unavailable is deferred until `tip - source_epoch > MaxRewind`
  // (convergence.md "Candidate branches"). Signature and authorization
  // failures get no disposition (see commitRejections).
  pure def commitDispositions(view: int -> Branch, curId: int, tip: int, anchor: int, pool: int -> Commit): int -> str = {
    val cur = view.get(curId)
    val chainPart = view.keys().fold(Map(), (acc, id) =>
      view.get(id).commits.fold(acc, (inner, cid) =>
        inner.put(cid, chainCommitDisposition(cur, view.get(id), cid, tip, anchor))))
    pool.keys().fold(chainPart, (acc, cid) =>
      if (pool.get(cid).source_epoch < anchor) acc.put(cid, Stale)
      else if (not(pool.get(cid).parent_present))
        acc.put(cid, if (tip - pool.get(cid).source_epoch > MaxRewind) Stale else Deferred)
      else acc)
  }

  // errors.md: once the candidate parent is identified, a failed signature is
  // `invalid_signature` and failed authorization is `authorization_failed`;
  // neither is a convergence disposition.
  pure def commitRejections(anchor: int, pool: int -> Commit): int -> str =
    pool.keys().fold(Map(), (acc, cid) =>
      if (pool.get(cid).source_epoch >= anchor and pool.get(cid).parent_present and pool.get(cid).kind == "bad_signature")
        acc.put(cid, InvalidSignature)
      else if (pool.get(cid).source_epoch >= anchor and pool.get(cid).parent_present and pool.get(cid).kind == "authorization_fail")
        acc.put(cid, AuthorizationFailed)
      else acc)

  pure def decryptsOn(view: int -> Branch, target: Branch, m: AppMessage): bool =
    m.mls_epoch <= target.tip_epoch and
    m.decryptable_states.exists(id => view.keys().contains(id) and
      (id == target.id or m.mls_epoch <= divergenceEpoch(target, view.get(id))))

  pure def decryptsSomewhere(view: int -> Branch, m: AppMessage): bool =
    view.keys().exists(id => decryptsOn(view, view.get(id), m))

  // retained-history.md "App-payload retention": outside the window measured
  // from the canonical tip is stale. Otherwise accepted on the selected
  // branch, invalidated when it decrypts only on losing branches, and deferred
  // while no retained state decrypts it.
  pure def msgDisposition(view: int -> Branch, cur: Branch, tip: int, m: AppMessage): str =
    if (tip - m.mls_epoch > AppPayloadPastEpochLimit) Stale
    else if (decryptsOn(view, cur, m)) Accepted
    else if (decryptsSomewhere(view, m)) Invalidated
    else Deferred

  // A decrypted payload that fails the payload checks is rejected before
  // convergence (errors.md `invalid_encoding`) and has no disposition. An app
  // message outside the retained app-payload window is stale first
  // (retained-history.md "App-payload retention").
  pure def msgRejected(view: int -> Branch, tip: int, m: AppMessage): bool =
    not(m.payload_ok) and decryptsSomewhere(view, m) and tip - m.mls_epoch <= AppPayloadPastEpochLimit

  pure def msgDispositions(view: int -> Branch, curId: int, tip: int, msgs: int -> AppMessage): int -> str =
    msgs.keys().fold(Map(), (acc, mid) =>
      if (msgRejected(view, tip, msgs.get(mid))) acc
      else acc.put(mid, msgDisposition(view, view.get(curId), tip, msgs.get(mid))))

  pure def msgRejections(view: int -> Branch, tip: int, msgs: int -> AppMessage): int -> str =
    msgs.keys().fold(Map(), (acc, mid) =>
      if (msgRejected(view, tip, msgs.get(mid))) acc.put(mid, InvalidEncoding) else acc)

  // Recompute the client's whole observer projection from what it retains.
  pure def classify(cl: Client, branches: int -> Branch, pool: int -> Commit, msgs: int -> AppMessage): Client = {
    val ids = cl.known.union(Set(CanonId, cl.canonical)).filter(id => branches.keys().contains(id))
    val view = snapshotBranches(branches, ids)
    val md = msgDispositions(view, cl.canonical, cl.tip_epoch, msgs)
    val nowDelivered = md.keys().filter(mid => md.get(mid) == Accepted)
    cl.with("view_ids", ids)
      .with("commit_disp", commitDispositions(view, cl.canonical, cl.tip_epoch, cl.retained_anchor, pool))
      .with("commit_rejections", commitRejections(cl.retained_anchor, pool))
      .with("msg_disp", md)
      .with("msg_rejections", msgRejections(view, cl.tip_epoch, msgs))
      .with("withdrawn", cl.withdrawn.union(cl.delivered.exclude(nowDelivered)))
      .with("delivered", nowDelivered)
  }

  // ---- Pass phases as pure client transformers ----

  pure def terminal(cl: Client): bool =
    cl.lifecycle == Disbanded or cl.lifecycle == Reinitialized

  pure def doStart(cl: Client): Client =
    cl.with("pass_base", cl.tip_epoch).with("phase", 1).with("admitted", Set())
      .with("frozen", Set()).with("frozen_branches", Map()).with("frozen_forks", Map())
      .with("frozen_canonical", cl.canonical).with("selected", 0).with("settled", false)

  // convergence.md "Fork detection": admitting an eligible divergent candidate,
  // or a candidate that ends in `disbanded`, moves Stable to Recovering.
  pure def doAdmit(cl: Client, branches: int -> Branch, bid: int): Client = {
    val cur = branches.get(cl.canonical)
    val c = branches.get(bid)
    val forcesRecovery = bid != cl.canonical and
      candidateEligible(cur, c, cl.pass_base, cl.retained_anchor) and
      (divergenceEpoch(cur, c) < cur.tip_epoch or c.result_lifecycle == Disbanded)
    cl.with("admitted", cl.admitted.union(Set(bid)))
      .with("lifecycle", if (forcesRecovery) Recovering else cl.lifecycle)
  }

  // The cutoff freezes the exact batch (convergence.md, pass cutoff).
  pure def doCutoff(cl: Client, branches: int -> Branch): Client = {
    val snap = snapshotBranches(branches, cl.admitted.union(Set(CanonId, cl.canonical)))
    cl.with("phase", 2)
      .with("frozen", cl.admitted)
      .with("frozen_branches", snap)
      .with("frozen_forks", cl.admitted.fold(Map(), (acc, id) =>
        acc.put(id, divergenceEpoch(snap.get(cl.canonical), snap.get(id)))))
  }

  pure def doResolve(cl: Client): Client =
    cl.with("selected", modelWinner(cl)).with("phase", 3)

  pure def doApply(cl: Client, branches: int -> Branch, pool: int -> Commit, msgs: int -> AppMessage): Client = {
    val b = cl.frozen_branches.get(cl.selected)
    val changed = cl.selected != cl.frozen_canonical
    val applied = cl
      .with("canonical", cl.selected)
      .with("tip_epoch", b.tip_epoch)
      .with("members", b.result_members)
      .with("admins", b.result_admins)
      .with("lifecycle", if (changed) b.result_lifecycle else Stable)
      .with("phase", 0)
      .with("settled", true)
      // Quiescent: every retained input was in the batch and the pass changed nothing.
      // Input retained after the cutoff (a new chain or a new witness) belongs to a later pass.
      .with("full_pass", not(changed) and cl.known.subseteq(cl.frozen.union(Set(cl.frozen_canonical))) and
        cl.frozen_branches.keys().forall(id => branches.get(id) == cl.frozen_branches.get(id)))
      .with("passes", cl.passes + 1)
    classify(applied, branches, pool, msgs)
  }

  pure def clientById(clients: Set[Client], id: str): Client =
    clients.filter(c => c.id == id).fold(mkInitialClient("?"), (acc, c) => c)

  pure def updateClient(clients: Set[Client], nc: Client): Set[Client] =
    clients.map(c => if (c.id == nc.id) nc else c)

  // ---- Actions ----

  action addBranch(spec: BranchSpec): bool = all {
    spec.fork_epoch >= 1,
    spec.fork_epoch <= CanonTip,
    spec.tip_epoch > spec.fork_epoch,
    s.branches.keys().forall(id => s.branches.get(id).tip_digest != spec.digest),
    s.nextId < 500,
    s' = s.with("branches", s.branches.put(s.nextId, {
      id: s.nextId,
      commits: ownCommitIds(s.nextId, spec.fork_epoch, spec.tip_epoch),
      fork_epoch: spec.fork_epoch,
      tip_epoch: spec.tip_epoch,
      tip_priority: spec.priority,
      tip_committer: spec.committer,
      tip_digest: spec.digest,
      witnesses: Set(),
      all_self_update: spec.all_self_update,
      result_members: spec.members,
      result_admins: spec.admins,
      result_lifecycle: spec.lifecycle
    })).with("nextId", s.nextId + 1)
  }

  // A branch forked before epoch 6 predates the removal of a2. A branch made
  // only of self-updates cannot remove anyone and has an ordinary tip.
  action addRandomBranch = {
    nondet forkEp = 1.to(CanonTip).oneOf()
    nondet len = 1.to(7).oneOf()
    nondet prio = Set(Ordinary, Privileged).oneOf()
    nondet committer = Accounts.oneOf()
    nondet digest = 10.to(40).oneOf()
    nondet selfOnly = Set(true, false).oneOf()
    nondet removes = Set(true, false).oneOf()
    nondet ending = 0.to(5).oneOf()
    all {
      s.branches.keys().size() < 6,
      addBranch({
        fork_epoch: forkEp,
        tip_epoch: forkEp + len,
        priority: if (selfOnly) Ordinary else prio,
        committer: committer,
        digest: digest,
        all_self_update: selfOnly,
        members: if (forkEp < CanonTip and (selfOnly or not(removes))) PreRemovalMembers else CanonicalMembers,
        admins: CanonicalAdmins,
        lifecycle: if (ending == 0 and not(selfOnly)) Disbanded else Stable
      })
    }
  }

  action addWitness(branchId: int, sender: str, ep: int, valid: bool): bool = {
    val b = s.branches.get(branchId)
    val w = { message_id: s.nextId, sender_account: sender, branch_epoch: ep, valid_payload: valid }
    all {
      s.branches.keys().contains(branchId),
      // A witness is selection-relevant input: clients that retain the chain are no longer quiescent.
      s' = s.with("branches", s.branches.put(branchId, b.with("witnesses", b.witnesses.union(Set(w)))))
        .with("clients", s.clients.map(cl =>
          if (cl.known.contains(branchId)) cl.with("settled", false).with("full_pass", false) else cl))
        .with("nextId", s.nextId + 1)
    }
  }

  action addRandomWitness = {
    nondet bid = s.branches.keys().oneOf()
    nondet sender = Accounts.oneOf()
    nondet ep = WitnessEpochOffsets.map(k => s.branches.get(bid).fork_epoch + k)
      .filter(e => e <= s.branches.get(bid).tip_epoch + 1).oneOf()
    nondet valid = Set(true, true, false).oneOf()
    all {
      s.nextId < 450,
      addWitness(bid, sender, ep, valid)
    }
  }

  action addAppMessage(m: AppMessage): bool = all {
    s.appMsgs.keys().forall(id => id != m.id),
    s' = s.with("appMsgs", s.appMsgs.put(m.id, m))
  }

  action addRandomAppMessage = {
    nondet b1 = s.branches.keys().oneOf()
    nondet b2 = s.branches.keys().oneOf()
    nondet ep = 1.to(10).oneOf()
    nondet ok = Set(true, false).oneOf()
    nondet none = 0.to(4).oneOf()
    all {
      s.appMsgs.keys().size() < 4,
      addAppMessage({ id: s.appMsgs.keys().size() + 1, mls_epoch: ep, sender: "a0", leaf: 0, payload_ok: ok or none > 1,
        decryptable_states: if (none == 0) Set() else Set(b1, b2) })
    }
  }

  action deliverBranch(cid: str, bid: int): bool = {
    val cl = clientById(s.clients, cid)
    all {
      s.clients.exists(c => c.id == cid),
      s.branches.keys().contains(bid),
      s' = s.with("clients", updateClient(s.clients,
        cl.with("known", cl.known.union(Set(bid))).with("settled", false).with("full_pass", false)))
    }
  }

  action deliverRandom = {
    nondet cid = Set("c1", "c2").oneOf()
    nondet bid = s.branches.keys().oneOf()
    all {
      not(clientById(s.clients, cid).known.contains(bid)),
      deliverBranch(cid, bid)
    }
  }

  action startPass(cid: str): bool = {
    val cl = clientById(s.clients, cid)
    all {
      s.clients.exists(c => c.id == cid),
      cl.phase == 0 and not(terminal(cl)),
      s' = s.with("clients", updateClient(s.clients, doStart(cl)))
    }
  }

  action admitBranch(cid: str, bid: int): bool = {
    val cl = clientById(s.clients, cid)
    all {
      s.clients.exists(c => c.id == cid),
      s.branches.keys().contains(bid),
      cl.phase == 1 and cl.known.contains(bid) and not(cl.admitted.contains(bid)),
      s' = s.with("clients", updateClient(s.clients, doAdmit(cl, s.branches, bid)))
    }
  }

  action cutoff(cid: str): bool = {
    val cl = clientById(s.clients, cid)
    all {
      s.clients.exists(c => c.id == cid),
      cl.phase == 1,
      s' = s.with("clients", updateClient(s.clients, doCutoff(cl, s.branches)))
    }
  }

  action resolve(cid: str): bool = {
    val cl = clientById(s.clients, cid)
    all {
      s.clients.exists(c => c.id == cid),
      cl.phase == 2,
      s' = s.with("clients", updateClient(s.clients, doResolve(cl)))
    }
  }

  // Applies the selected branch; when the canonical chain itself wins this is
  // the no-change settlement.
  action applySelected(cid: str): bool = {
    val cl = clientById(s.clients, cid)
    all {
      s.clients.exists(c => c.id == cid),
      cl.phase == 3 and cl.frozen_branches.keys().contains(cl.selected),
      s' = s.with("clients", updateClient(s.clients, doApply(cl, s.branches, s.commits, s.appMsgs)))
    }
  }

  // One bounded pass over an arbitrary subset of the retained input: input
  // excluded by this cutoff stays retained for a later pass.
  action collectPass(cid: str): bool = {
    val cl = clientById(s.clients, cid)
    nondet batch = cl.known.powerset().oneOf()
    all {
      cl.phase == 0 and not(terminal(cl)) and not(cl.settled and cl.full_pass),
      s' = s.with("clients", updateClient(s.clients,
        doCutoff(batch.fold(doStart(cl), (acc, bid) => doAdmit(acc, s.branches, bid)), s.branches)))
    }
  }

  action resolveAndApply(cid: str): bool = {
    val cl = clientById(s.clients, cid)
    all {
      cl.phase == 2,
      s' = s.with("clients", updateClient(s.clients, doApply(doResolve(cl), s.branches, s.commits, s.appMsgs)))
    }
  }

  // Fair schedule: a pass that admits every retained input.
  action fairAdvance(cid: str): bool = {
    val cl = clientById(s.clients, cid)
    all {
      s.progressEnabled,
      cl.phase == 0 and not(terminal(cl)) and not(cl.settled and cl.full_pass),
      s' = s.with("clients", updateClient(s.clients,
        doCutoff(cl.known.fold(doStart(cl), (acc, bid) => doAdmit(acc, s.branches, bid)), s.branches)))
    }
  }

  action fairSettle(cid: str): bool = all {
    s.progressEnabled,
    resolveAndApply(cid)
  }

  action createCommit(c: Commit): bool = all {
    s.commits.keys().forall(id => id != c.id),
    c.id < 1000,
    s' = s.with("commits", s.commits.put(c.id, c)).with("nextId", if (c.id >= s.nextId) c.id + 1 else s.nextId)
  }

  // Standalone retained commits: a valid commit whose parent has not arrived,
  // or a commit that fails signature or authorization checks.
  action addRandomCommit = {
    nondet author = Accounts.oneOf()
    nondet leaf = Set(0, 1, 2).oneOf()
    nondet parentPresent = Set(true, false).oneOf()
    nondet sourceEp = Set(0, 1, 3, 5, 6, 8).oneOf()
    nondet kind = Set("valid", "authorization_fail", "bad_signature").oneOf()
    all {
      s.commits.keys().size() < 4,
      s.nextId < 400,
      createCommit({ id: s.nextId, author: author, leaf: leaf, parent: 0,
        parent_present: parentPresent and kind != "valid",
        source_epoch: sourceEp, fork_epoch: sourceEp, kind: kind, target: "", priority: Ordinary, digest: 50 + s.nextId })
    }
  }

  // The missing parent arrives. A valid commit is replayed into a one-commit
  // candidate branch from its source epoch and then follows the normal
  // eligibility rules; a failing commit is now terminally rejected.
  action supplyParent(cid: int): bool = {
    val c = s.commits.get(cid)
    val replays = c.kind == "valid" and c.source_epoch >= 1 and c.source_epoch <= CanonTip
    all {
      s.commits.keys().contains(cid),
      not(c.parent_present),
      s' = if (replays)
        s.with("commits", s.commits.keys().exclude(Set(cid)).fold(Map(), (acc, k) => acc.put(k, s.commits.get(k))))
          .with("branches", s.branches.put(s.nextId, {
            id: s.nextId, commits: Set(cid), fork_epoch: c.source_epoch, tip_epoch: c.source_epoch + 1,
            tip_priority: c.priority, tip_committer: c.author, tip_digest: c.digest, witnesses: Set(),
            all_self_update: true,
            result_members: if (c.source_epoch < CanonTip) PreRemovalMembers else CanonicalMembers,
            result_admins: CanonicalAdmins, result_lifecycle: Stable }))
          .with("clients", s.clients.map(cl =>
            cl.with("known", cl.known.union(Set(s.nextId))).with("settled", false).with("full_pass", false)))
          .with("nextId", s.nextId + 1)
      else
        s.with("commits", s.commits.put(cid, c.with("parent_present", true)))
    }
  }

  action supplyRandomParent = {
    nondet cid = s.commits.keys().oneOf()
    supplyParent(cid)
  }

  // Live reclassification outside a pass: deferred input ages against the
  // live canonical tip.
  action sweepDeferred(cid: str): bool = {
    val cl = clientById(s.clients, cid)
    all {
      s.clients.exists(c => c.id == cid),
      cl.phase == 0,
      s' = s.with("clients", updateClient(s.clients, classify(cl, s.branches, s.commits, s.appMsgs)))
    }
  }

  action disableProgress: bool = all {
    s' = s.with("progressEnabled", false)
  }

  action step = any {
    addRandomBranch,
    addRandomWitness,
    addRandomCommit,
    supplyRandomParent,
    addRandomAppMessage,
    deliverRandom,
    collectPass("c1"),
    collectPass("c2"),
    resolveAndApply("c1"),
    resolveAndApply("c2"),
    fairAdvance("c1"),
    fairAdvance("c2"),
    sweepDeferred("c1"),
    sweepDeferred("c2")
  }

  // ---- Restricted schedule for the partition observation ----
  // Every behaviour of `partitionStep` is a behaviour of `step`: `settleFully`
  // is two fair full passes in a row. Two prepared chains keep the bounded
  // simulation focused on delivery order.
  pure def fullPass(cl: Client, branches: int -> Branch, pool: int -> Commit, msgs: int -> AppMessage): Client =
    doApply(doResolve(doCutoff(cl.known.fold(doStart(cl), (acc, bid) => doAdmit(acc, branches, bid)), branches)),
            branches, pool, msgs)

  action settleFully(cid: str): bool = {
    val cl = clientById(s.clients, cid)
    all {
      s.progressEnabled,
      cl.phase == 0 and not(terminal(cl)) and not(cl.settled and cl.full_pass),
      s' = s.with("clients", updateClient(s.clients,
        fullPass(fullPass(cl, s.branches, s.commits, s.appMsgs), s.branches, s.commits, s.appMsgs)))
    }
  }

  pure def preparedChain(id: int, forkEp: int, tipEp: int, digest: int): Branch = {
    id: id, commits: ownCommitIds(id, forkEp, tipEp), fork_epoch: forkEp, tip_epoch: tipEp,
    tip_priority: Privileged, tip_committer: "a0", tip_digest: digest, witnesses: Set(),
    all_self_update: false, result_members: CanonicalMembers, result_admins: CanonicalAdmins,
    result_lifecycle: Stable
  }

  // Same two clients as `init`.
  def init_clients: Set[Client] = Set("c1", "c2").map(id => mkInitialClient(id))

  action initPartition = all {
    s' = {
      branches: Map().put(CanonId, CanonChain)
        .put(100, preparedChain(100, 6, 7, 21))
        .put(101, preparedChain(101, 1, 8, 22)),
      commits: Map(),
      appMsgs: Map(),
      clients: init_clients,
      nextId: 102,
      progressEnabled: true
    }
  }

  action partitionStep = any {
    deliverRandom,
    settleFully("c1"),
    settleFully("c2")
  }

  action unfairStep = any {
    addRandomBranch,
    addRandomWitness,
    addRandomCommit,
    addRandomAppMessage,
    deliverRandom,
    disableProgress
  }
}
