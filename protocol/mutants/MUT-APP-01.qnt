// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S2 — app-payload witnesses, quorum bounds, and delivery gating.
module app_witness {
  var branchTip: int
  var forkEpoch: int
  var selectedBranch: int
  var witnessEpoch: int
  var senders: Set[int]
  var quorumMet: bool
  var scoreBoost: int
  var applied: bool
  var outcome: int
  var deliveredBranch: int // 0 none, 1 branch A, 2 branch B
  var staleEpochs: Set[int]
  var deferredEpochs: Set[int]

  pure val maxRewind = 5
  pure val appWindow = 5
  pure val quorumSenders = 2
  pure val maxOverride = 1

  action init = all {
    branchTip' = 3,
    forkEpoch' = 0,
    selectedBranch' = 1,
    witnessEpoch' = 0,
    senders' = Set(),
    quorumMet' = false,
    scoreBoost' = 0,
    applied' = false,
    outcome' = 0,
    deliveredBranch' = 0,
    staleEpochs' = Set(),
    deferredEpochs' = Set(),
  }

  action addSender1 = all {
    not(1.in(senders)),
    branchTip - witnessEpoch <= appWindow,
    witnessEpoch <= branchTip,
    senders' = senders.union(Set(1)),
    quorumMet' = quorumMet,
    scoreBoost' = scoreBoost,
    applied' = applied,
    outcome' = 0,
    branchTip' = branchTip,
    forkEpoch' = forkEpoch,
    selectedBranch' = selectedBranch,
    witnessEpoch' = witnessEpoch,
    deliveredBranch' = deliveredBranch,
    staleEpochs' = staleEpochs,
    deferredEpochs' = deferredEpochs,
  }

  action addSender2 = all {
    not(2.in(senders)),
    branchTip - witnessEpoch <= appWindow,
    witnessEpoch <= branchTip,
    senders' = senders.union(Set(2)),
    quorumMet' = true,
    scoreBoost' = if (senders.union(Set(2)).size() >= quorumSenders) maxOverride else scoreBoost,
    applied' = applied,
    outcome' = 0,
    branchTip' = branchTip,
    forkEpoch' = forkEpoch,
    selectedBranch' = selectedBranch,
    witnessEpoch' = witnessEpoch,
    deliveredBranch' = deliveredBranch,
    staleEpochs' = staleEpochs,
    deferredEpochs' = deferredEpochs,
  }

  action applyWitness = all {
    quorumMet,
    scoreBoost <= maxOverride,
    applied' = true,
    outcome' = 1,
    branchTip' = branchTip,
    forkEpoch' = forkEpoch,
    selectedBranch' = selectedBranch,
    witnessEpoch' = witnessEpoch,
    senders' = senders,
    quorumMet' = quorumMet,
    scoreBoost' = scoreBoost,
    deliveredBranch' = deliveredBranch,
    staleEpochs' = staleEpochs,
    deferredEpochs' = deferredEpochs,
  }

  action deliverSelectedPayload = all {
    selectedBranch == 1,
    not(witnessEpoch.in(staleEpochs)),
    branchTip - witnessEpoch <= appWindow,
    witnessEpoch <= branchTip,
    deliveredBranch' = 1,
    outcome' = 2,
    branchTip' = branchTip,
    forkEpoch' = forkEpoch,
    selectedBranch' = selectedBranch,
    witnessEpoch' = witnessEpoch,
    senders' = senders,
    quorumMet' = quorumMet,
    scoreBoost' = scoreBoost,
    applied' = applied,
    staleEpochs' = staleEpochs,
    deferredEpochs' = deferredEpochs,
  }

  action expireWitness = all {
    branchTip - witnessEpoch > appWindow,
    staleEpochs' = staleEpochs.union(Set(witnessEpoch)),
    outcome' = 3,
    branchTip' = branchTip,
    forkEpoch' = forkEpoch,
    selectedBranch' = selectedBranch,
    witnessEpoch' = witnessEpoch,
    senders' = Set(),
    quorumMet' = false,
    scoreBoost' = 0,
    applied' = applied,
    deliveredBranch' = deliveredBranch,
    deferredEpochs' = deferredEpochs,
  }

  action deferWitness = all {
    witnessEpoch > branchTip,
    deferredEpochs' = deferredEpochs.union(Set(witnessEpoch)),
    outcome' = 4,
    branchTip' = branchTip,
    forkEpoch' = forkEpoch,
    selectedBranch' = selectedBranch,
    witnessEpoch' = witnessEpoch,
    senders' = senders,
    quorumMet' = quorumMet,
    scoreBoost' = scoreBoost,
    applied' = applied,
    deliveredBranch' = deliveredBranch,
    staleEpochs' = staleEpochs,
  }

  action advanceBranchTip = all {
    branchTip < 7,
    branchTip' = branchTip + 1,
    forkEpoch' = forkEpoch,
    selectedBranch' = selectedBranch,
    witnessEpoch' = witnessEpoch,
    senders' = if (branchTip + 1 - witnessEpoch > appWindow) Set() else senders,
    quorumMet' = if (branchTip + 1 - witnessEpoch > appWindow) false else quorumMet,
    scoreBoost' = if (branchTip + 1 - witnessEpoch > appWindow) 0 else scoreBoost,
    applied' = applied,
    outcome' = 0,
    deliveredBranch' = deliveredBranch,
    staleEpochs' = staleEpochs,
    deferredEpochs' = deferredEpochs,
  }

  action scheduleFutureWitness = all {
    witnessEpoch <= branchTip,
    witnessEpoch' = branchTip + 1,
    branchTip' = branchTip,
    forkEpoch' = forkEpoch,
    selectedBranch' = selectedBranch,
    senders' = Set(),
    quorumMet' = false,
    scoreBoost' = 0,
    applied' = applied,
    outcome' = 0,
    deliveredBranch' = deliveredBranch,
    staleEpochs' = staleEpochs,
    deferredEpochs' = deferredEpochs,
  }

  action step = any {
    addSender1, addSender2, applyWitness, deliverSelectedPayload, expireWitness, deferWitness,
    advanceBranchTip, scheduleFutureWitness,
  }

  val QuorumRequiresTwoDistinctSenders = (quorumMet implies senders.size() >= quorumSenders)
  val BoostBounded = scoreBoost >= 0 and scoreBoost <= maxOverride
  val EpochInsideWindow = (quorumMet implies
    (witnessEpoch <= branchTip and branchTip - witnessEpoch <= appWindow))
  val NoLosingBranchDelivery = deliveredBranch == 0 or deliveredBranch == selectedBranch
  val StaleOutsideWindow = staleEpochs.forall(e => branchTip - e > appWindow)
  val DeferredNotStale = staleEpochs.forall(v => not(v.in(deferredEpochs)))
  val AllInvariants = all {
    QuorumRequiresTwoDistinctSenders,
    BoostBounded,
    EpochInsideWindow,
    NoLosingBranchDelivery,
    StaleOutsideWindow,
    DeferredNotStale,
  }

  run WitnessQuorum = init.then(addSender1).then(addSender2).then(applyWitness)
    .expect(quorumMet and scoreBoost == 1 and applied)
  run WitnessOneSenderNotQuorum = init.then(addSender1).expect(not(quorumMet) and scoreBoost == 0)
  run WitnessSelectedDelivery = init.then(deliverSelectedPayload).expect(deliveredBranch == 1)
  run WitnessExpireWitness = init.then(advanceBranchTip).then(advanceBranchTip).then(advanceBranchTip)
    .then(expireWitness).expect(0.in(staleEpochs) and outcome == 3)
  run WitnessFutureWitnessDeferred = init.then(scheduleFutureWitness).then(deferWitness)
    .expect(4.in(deferredEpochs) and outcome == 4)
}