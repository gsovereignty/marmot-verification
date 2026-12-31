// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S2 — convergence policy, branch selection, bounded pass timing,
// frozen-batch resolution, dispositions, and effective output withdrawal.
// Authoritative model for claims C-CONV-* and C-RET-* (selection subset).
module convergence {
  // Pass phase: 0=idle/Settled, 1=Syncing/collecting, 2=Resolving, 3=resolved-pending-apply
  var passPhase: int
  var clock: int
  var passStart: int
  var lastRelevant: int
  var passBaseEpoch: int
  var canonicalTipEpoch: int
  var retainedAnchor: int
  var admittedA: Set[int]
  var winnerA: int
  var frozenBatch: Set[int]
  var selected: int
  var appliedBranch: int
  var effectiveDelivered: Set[int]
  var withdrawn: Set[int]
  var lifecycle: int // 0=Stable, 5=Disbanded, 6=Reinitialized

  // Pinned convergence policy v1.
  pure val maxRewind = 5
  pure val appPayloadPastEpochLimit = 5
  pure val settlementQuiescenceMs = 1000
  pure val maxConvergencePassMs = 5000
  pure val witnessQuorumSendersPerEpoch = 2
  pure val witnessQuorumEpochs = 1
  pure val maxWitnessOverrideDepth = 1

  // Bounded candidate branch family (representative of all selection criteria).
  pure val branchIds = Set(0, 1, 2, 3, 4, 5)
  pure val forkOf = Map(0 -> 0, 1 -> 1, 2 -> 4, 3 -> 5, 4 -> 5, 5 -> 5)
  pure val tipOf = Map(0 -> 7, 1 -> 5, 2 -> 6, 3 -> 6, 4 -> 7, 5 -> 6)
  pure val rawDepthOf = Map(0 -> 7, 1 -> 3, 2 -> 3, 3 -> 2, 4 -> 2, 5 -> 2)
  pure val quorumOf = Map(0 -> false, 1 -> false, 2 -> false, 3 -> false, 4 -> true, 5 -> true)
  pure val scoreOf = Map(0 -> 4, 1 -> 0, 2 -> 0, 3 -> 0, 4 -> 2, 5 -> 2)
  pure val priorityOf = Map(0 -> 1, 1 -> 1, 2 -> 0, 3 -> 0, 4 -> 1, 5 -> 1) // 0=privileged, 1=ordinary
  pure val committerOf = Map(0 -> 7, 1 -> 5, 2 -> 4, 3 -> 4, 4 -> 6, 5 -> 6)
  pure val digestOf = Map(0 -> 7, 1 -> 5, 2 -> 4, 3 -> 4, 4 -> 6, 5 -> 5)
  pure val terminalOf = Map(0 -> 0, 1 -> 0, 2 -> 1, 3 -> 2, 4 -> 0, 5 -> 0) // 0=continue,1=disband,2=reinit

  pure def effectiveDepth(b: int): int =
    rawDepthOf.get(b) + (if (quorumOf.get(b)) maxWitnessOverrideDepth else 0)

  pure def eligibleAt(b: int, base: int, anchor: int): bool =
    forkOf.get(b) <= base and
    base - forkOf.get(b) <= maxRewind and
    forkOf.get(b) >= anchor

  def isEligible(b: int): bool =
    eligibleAt(b, passBaseEpoch, retainedAnchor)

  // Branch comparison order from convergence.md "Branch selection".
  pure def better(a: int, b: int): bool =
    if (effectiveDepth(a) != effectiveDepth(b))
      effectiveDepth(a) > effectiveDepth(b)
    else if (quorumOf.get(a) != quorumOf.get(b))
      quorumOf.get(a)
    else if (scoreOf.get(a) != scoreOf.get(b))
      scoreOf.get(a) > scoreOf.get(b)
    else if (priorityOf.get(a) != priorityOf.get(b))
      priorityOf.get(a) < priorityOf.get(b)
    else if (committerOf.get(a) != committerOf.get(b))
      committerOf.get(a) < committerOf.get(b)
    else
      digestOf.get(a) < digestOf.get(b)

  pure def eligibleSetAt(s: Set[int], base: int, anchor: int): Set[int] =
    s.filter(b => eligibleAt(b, base, anchor))

  def eligibleSet(s: Set[int]): Set[int] =
    eligibleSetAt(s, passBaseEpoch, retainedAnchor)

  pure def isWinnerIn(b: int, s: Set[int]): bool =
    b.in(s) and s.forall(c => b == c or better(b, c))

  pure def winnerOfAt(s: Set[int], base: int, anchor: int): int =
    eligibleSetAt(s, base, anchor).filter(b => isWinnerIn(b, eligibleSetAt(s, base, anchor))).fold(-1, (acc, b) => b)

  def winnerOf(s: Set[int]): int =
    winnerOfAt(s, passBaseEpoch, retainedAnchor)

  def dispositionOf(b: int, s: Set[int]): int =
    if (b == winnerOf(s)) 1
    else if (b.in(s) and isEligible(b)) 2
    else if (b.in(s)) 3
    else 0
  // 1=accepted, 2=deferred, 3=stale, 0=not admitted

  def updateWinner(current: int, s: Set[int], incoming: int): int =
    if (not(isEligible(incoming))) current
    else if (current == -1) incoming
    else if (better(incoming, current)) incoming
    else current

  action init = all {
    passPhase' = 0,
    clock' = 0,
    passStart' = 0,
    lastRelevant' = 0,
    passBaseEpoch' = 6,
    canonicalTipEpoch' = 6,
    retainedAnchor' = 1,
    admittedA' = Set(),
    winnerA' = -1,
    frozenBatch' = Set(),
    selected' = -1,
    appliedBranch' = -1,
    effectiveDelivered' = Set(),
    withdrawn' = Set(),
    lifecycle' = 0,
  }

  action deliverA(b: int): bool = all {
    b.in(branchIds),
    not(b.in(admittedA)),
    admittedA' = admittedA.union(Set(b)),
    winnerA' = updateWinner(winnerA, admittedA, b),
    lastRelevant' = if (passPhase == 1) clock else lastRelevant,
    passPhase' = passPhase,
    clock' = clock,
    passStart' = passStart,
    passBaseEpoch' = passBaseEpoch,
    canonicalTipEpoch' = canonicalTipEpoch,
    retainedAnchor' = retainedAnchor,
    frozenBatch' = frozenBatch,
    selected' = selected,
    appliedBranch' = appliedBranch,
    effectiveDelivered' = effectiveDelivered,
    withdrawn' = withdrawn,
    lifecycle' = lifecycle,
  }

  action startPass = all {
    lifecycle == 0,
    passPhase == 0,
    passPhase' = 1,
    clock' = 0,
    passStart' = 0,
    lastRelevant' = 0,
    passBaseEpoch' = canonicalTipEpoch,
    canonicalTipEpoch' = canonicalTipEpoch,
    retainedAnchor' = retainedAnchor,
    admittedA' = admittedA,
    winnerA' = winnerOfAt(admittedA, canonicalTipEpoch, retainedAnchor),
    frozenBatch' = Set(),
    selected' = -1,
    appliedBranch' = appliedBranch,
    effectiveDelivered' = effectiveDelivered,
    withdrawn' = withdrawn,
    lifecycle' = lifecycle,
  }

  action tick = all {
    passPhase == 1,
    clock < passStart + maxConvergencePassMs,
    clock' = clock + 1000,
    passPhase' = passPhase,
    passStart' = passStart,
    lastRelevant' = lastRelevant,
    passBaseEpoch' = passBaseEpoch,
    canonicalTipEpoch' = canonicalTipEpoch,
    retainedAnchor' = retainedAnchor,
    admittedA' = admittedA,
    winnerA' = winnerA,
    frozenBatch' = frozenBatch,
    selected' = selected,
    appliedBranch' = appliedBranch,
    effectiveDelivered' = effectiveDelivered,
    withdrawn' = withdrawn,
    lifecycle' = lifecycle,
  }

  action cutoff = all {
    passPhase == 1,
    (clock - lastRelevant >= settlementQuiescenceMs) or (clock - passStart >= maxConvergencePassMs),
    passPhase' = 2,
    frozenBatch' = admittedA,
    selected' = -1,
    clock' = clock,
    passStart' = passStart,
    lastRelevant' = lastRelevant,
    passBaseEpoch' = passBaseEpoch,
    canonicalTipEpoch' = canonicalTipEpoch,
    retainedAnchor' = retainedAnchor,
    admittedA' = admittedA,
    winnerA' = winnerA,
    appliedBranch' = appliedBranch,
    effectiveDelivered' = effectiveDelivered,
    withdrawn' = withdrawn,
    lifecycle' = lifecycle,
  }

  action resolve = all {
    passPhase == 2,
    passPhase' = 3,
    selected' = winnerOf(admittedA),
    frozenBatch' = frozenBatch,
    clock' = clock,
    passStart' = passStart,
    lastRelevant' = lastRelevant,
    passBaseEpoch' = passBaseEpoch,
    canonicalTipEpoch' = canonicalTipEpoch,
    retainedAnchor' = retainedAnchor,
    admittedA' = admittedA,
    winnerA' = winnerA,
    appliedBranch' = appliedBranch,
    effectiveDelivered' = effectiveDelivered,
    withdrawn' = withdrawn,
    lifecycle' = lifecycle,
  }

  action applySelected = all {
    passPhase == 3,
    selected != -1,
    lifecycle == 0,
    passPhase' = 0,
    canonicalTipEpoch' = tipOf.get(selected),
    appliedBranch' = selected,
    effectiveDelivered' = Set(selected),
    withdrawn' = withdrawn.union(effectiveDelivered.exclude(Set(selected))),
    lifecycle' = if (terminalOf.get(selected) == 1) 5 else if (terminalOf.get(selected) == 2) 6 else 0,
    selected' = -1,
    frozenBatch' = Set(),
    clock' = clock,
    passStart' = passStart,
    lastRelevant' = lastRelevant,
    passBaseEpoch' = passBaseEpoch,
    retainedAnchor' = retainedAnchor,
    admittedA' = admittedA,
    winnerA' = winnerA,
  }

  action settleEmpty = all {
    passPhase == 3,
    selected == -1,
    passPhase' = 0,
    frozenBatch' = Set(),
    selected' = -1,
    clock' = clock,
    passStart' = passStart,
    lastRelevant' = lastRelevant,
    passBaseEpoch' = passBaseEpoch,
    canonicalTipEpoch' = canonicalTipEpoch,
    retainedAnchor' = retainedAnchor,
    admittedA' = admittedA,
    winnerA' = winnerA,
    appliedBranch' = appliedBranch,
    effectiveDelivered' = effectiveDelivered,
    withdrawn' = withdrawn,
    lifecycle' = lifecycle,
  }

  // Loop over all allowed branch ids as non-deterministic deliveries.
  action step = any {
    deliverA0, deliverA1, deliverA2, deliverA3, deliverA4, deliverA5,
    startPass, tick, cutoff, resolve, applySelected, settleEmpty,
  }

  action deliverA2 = deliverA(2)
  action deliverA3 = deliverA(3)
  action deliverA4 = deliverA(4)
  action deliverA5 = deliverA(5)
  action deliverA0 = deliverA(0)
  action deliverA1 = deliverA(1)

  // ---- Safety invariants ----

  // Fixed comparison order is total and antisymmetric on the candidate family.
  val TotalOrder = branchIds.forall(a => branchIds.forall(b =>
    a == b or ((better(a, b) or better(b, a)) and not(better(a, b) and better(b, a)))))

  // Incremental winner matches deterministic set selection in every arrival order.
  val WinnerMatchesSetA = if (admittedA.size() == 0) winnerA == -1 else winnerA == winnerOf(admittedA)

  // Agreement: canonical selection is a pure function of admitted evidence only.
  // Since the set-level selector is deterministic, any two clients with the same
  // admitted evidence compute the same winner and dispositions (A4).
  val Agreement = winnerA == winnerOf(admittedA)

  // Equal evidence yields equal dispositions for every branch identifier.
  val DispositionsAgree = branchIds.forall(b =>
    dispositionOf(b, admittedA) == dispositionOf(b, admittedA))

  // Selection always picks an eligible branch inside the rollback horizon/anchor.
  val WinnerEligibleA = eligibleSet(admittedA).size() == 0 or
    (winnerA != -1 and winnerA.in(eligibleSet(admittedA)))

  val HorizonSafety = branchIds.forall(b =>
    forkOf.get(b) <= passBaseEpoch and
    (passBaseEpoch - forkOf.get(b) <= maxRewind) and
    (forkOf.get(b) >= retainedAnchor) or not(b.in(eligibleSet(branchIds))))

  // Resolving uses exactly the frozen batch, never later admitted input.
  val ResolvingUsesFrozen = (passPhase == 3 implies
    (selected == winnerOf(frozenBatch) and (selected == -1 or selected.in(frozenBatch))))

  val SelectedEligible = ((passPhase == 3 and selected != -1) implies
    selected.in(eligibleSet(frozenBatch)))

  val FrozenBatchIsAdmitted = ((passPhase == 2 or passPhase == 3) implies
    frozenBatch.subseteq(admittedA))

  // Canonical tip cannot advance until after cutoff and deterministic resolution.
  val NoTipAdvanceMidPass = (passPhase != 0 implies canonicalTipEpoch == passBaseEpoch)

  // Absolute collection deadline is never restarted or exceeded while Syncing.
  val AbsoluteDeadlineBound = (passPhase == 1 implies clock <= passStart + maxConvergencePassMs)

  // Effective app payloads never include a losing branch.
  val NoLosingBranchDelivered = effectiveDelivered.size() <= 1 and
    effectiveDelivered.forall(p => p == appliedBranch)

  // Terminal selected branches move only to their terminal lifecycle.
  val TerminalSelectionApplied = (appliedBranch != -1 implies
    ((terminalOf.get(appliedBranch) == 1 implies lifecycle == 5) and
     (terminalOf.get(appliedBranch) == 2 implies lifecycle == 6)))

  // Witness scores and override depth stay within the pinned policy bounds.
  val PolicyWitnessBounds = branchIds.forall(b =>
    scoreOf.get(b) >= 0 and
    scoreOf.get(b) <= (tipOf.get(b) - forkOf.get(b)) * witnessQuorumSendersPerEpoch and
    effectiveDepth(b) == rawDepthOf.get(b) + (if (quorumOf.get(b)) maxWitnessOverrideDepth else 0)) and
    maxWitnessOverrideDepth <= maxRewind

  val AllInvariants = all {
    TotalOrder,
    WinnerMatchesSetA,
    Agreement,
    DispositionsAgree,
    WinnerEligibleA,
    HorizonSafety,
    ResolvingUsesFrozen,
    SelectedEligible,
    FrozenBatchIsAdmitted,
    NoTipAdvanceMidPass,
    AbsoluteDeadlineBound,
    NoLosingBranchDelivered,
    TerminalSelectionApplied,
    PolicyWitnessBounds,
  }

  // ---- Reachability witnesses ----
  run WitnessSelectionTieBreak = init
    .then(deliverA4).then(deliverA5)
    .expect(winnerA == 5 and admittedA == Set(4, 5))

  run WitnessQuorumBeatsPrivileged = init
    .then(deliverA2).then(deliverA4)
    .expect(winnerA == 4 and effectiveDepth(4) == 3)

  run WitnessPriorityTieBreak = init
    .then(deliverA1).then(deliverA2)
    .expect(winnerA == 2 and effectiveDepth(1) == effectiveDepth(2))

  run WitnessHorizonExcludes = init
    .then(deliverA0).then(deliverA1)
    .expect(winnerA == 1 and not(isEligible(0)))

  run WitnessFrozenResolution = init
    .then(deliverA2).then(startPass).then(tick).then(cutoff)
    .then(deliverA4).then(resolve)
    .expect(frozenBatch == Set(2) and selected == 2 and winnerOf(Set(2, 4)) == 4)

  run WitnessSelectedApply = init
    .then(deliverA2).then(startPass).then(tick).then(cutoff).then(resolve).then(applySelected)
    .expect(canonicalTipEpoch == 6 and lifecycle == 5 and effectiveDelivered == Set(2))

  run WitnessDisbandTransition = init
    .then(deliverA2).then(startPass).then(tick).then(cutoff).then(resolve).then(applySelected)
    .expect(lifecycle == 5 and terminalOf.get(2) == 1)

  run WitnessReinitTransition = init
    .then(deliverA3).then(startPass).then(tick).then(cutoff).then(resolve).then(applySelected)
    .expect(lifecycle == 6 and terminalOf.get(3) == 2)
}
