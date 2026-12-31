// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S2 — canonical lifecycle states, local gates, convergence-status
// coupling, and terminal absorbing behavior (protocol-core/group-state.md).
module lifecycle {
  var lifecycle: int          // 0 Stable,1 PendingPublish,2 Merging,3 Recovering,4 Unrecoverable,5 Disbanded,6 Reinitialized
  var convStatus: int         // 0 Syncing,1 Resolving,2 Settled,3 Blocked
  var pendingCommit: bool
  var leaving: bool
  var disbanding: bool
  var reinitializing: bool
  var removed: bool
  var canonicalEpoch: int
  var everTerminal: bool
  var recoveryReason: int     // 0 none, 1 fork, 2 terminal candidate, 3 missing material
  var membershipNext: int     // bounded membership transition counter for reachability

  pure val maxEpoch = 2

  action init = all {
    lifecycle' = 0,
    convStatus' = 2,
    pendingCommit' = false,
    leaving' = false,
    disbanding' = false,
    reinitializing' = false,
    removed' = false,
    canonicalEpoch' = 0,
    everTerminal' = true,
    recoveryReason' = 0,
    membershipNext' = 0,
  }

  action prepareCommit = all {
    lifecycle == 0,
    convStatus == 2,
    not(leaving),
    not(disbanding),
    not(reinitializing),
    not(removed),
    lifecycle' = 1,
    pendingCommit' = true,
    convStatus' = 2,
    canonicalEpoch' = canonicalEpoch,
    leaving' = leaving,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    removed' = removed,
    everTerminal' = everTerminal,
    recoveryReason' = recoveryReason,
    membershipNext' = membershipNext,
  }

  action confirmPublish = all {
    lifecycle == 1,
    pendingCommit,
    lifecycle' = 2,
    convStatus' = 2,
    canonicalEpoch' = canonicalEpoch,
    pendingCommit' = pendingCommit,
    leaving' = leaving,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    removed' = removed,
    everTerminal' = everTerminal,
    recoveryReason' = recoveryReason,
    membershipNext' = membershipNext,
  }

  action failPublish = all {
    lifecycle == 1,
    pendingCommit,
    lifecycle' = 0,
    pendingCommit' = false,
    convStatus' = 2,
    canonicalEpoch' = canonicalEpoch,
    leaving' = leaving,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    removed' = removed,
    everTerminal' = everTerminal,
    recoveryReason' = recoveryReason,
    membershipNext' = membershipNext,
  }

  action applyLocal = all {
    lifecycle == 2,
    pendingCommit,
    canonicalEpoch < maxEpoch,
    lifecycle' = 0,
    pendingCommit' = false,
    convStatus' = 2,
    canonicalEpoch' = canonicalEpoch + 1,
    leaving' = leaving,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    removed' = removed,
    everTerminal' = everTerminal,
    recoveryReason' = recoveryReason,
    membershipNext' = membershipNext,
  }

  action detectFork = all {
    lifecycle == 0,
    convStatus == 2,
    pendingCommit == false,
    lifecycle' = 3,
    convStatus' = 0,
    recoveryReason' = 1,
    canonicalEpoch' = canonicalEpoch,
    pendingCommit' = pendingCommit,
    leaving' = leaving,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    removed' = removed,
    everTerminal' = everTerminal,
    membershipNext' = membershipNext,
  }

  action admitTerminalCandidate = all {
    lifecycle == 0,
    convStatus == 2,
    pendingCommit == false,
    not(removed),
    lifecycle' = 3,
    convStatus' = 0,
    recoveryReason' = 2,
    canonicalEpoch' = canonicalEpoch,
    pendingCommit' = pendingCommit,
    leaving' = leaving,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    removed' = removed,
    everTerminal' = everTerminal,
    membershipNext' = membershipNext,
  }

  action blockRecovering = all {
    lifecycle == 0 or lifecycle == 3,
    convStatus != 3,
    convStatus' = 3,
    lifecycle' = lifecycle,
    canonicalEpoch' = canonicalEpoch,
    pendingCommit' = pendingCommit,
    leaving' = leaving,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    removed' = removed,
    everTerminal' = everTerminal,
    recoveryReason' = recoveryReason,
    membershipNext' = membershipNext,
  }

  action resumeBlocked = all {
    lifecycle == 3,
    convStatus == 3,
    convStatus' = 0,
    lifecycle' = lifecycle,
    canonicalEpoch' = canonicalEpoch,
    pendingCommit' = pendingCommit,
    leaving' = leaving,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    removed' = removed,
    everTerminal' = everTerminal,
    recoveryReason' = recoveryReason,
    membershipNext' = membershipNext,
  }

  action selectContinue = all {
    lifecycle == 3,
    convStatus == 0 or convStatus == 1,
    canonicalEpoch < maxEpoch,
    lifecycle' = 0,
    convStatus' = 2,
    canonicalEpoch' = canonicalEpoch + 1,
    reinitializing' = false,
    recoveryReason' = 0,
    pendingCommit' = pendingCommit,
    leaving' = leaving,
    disbanding' = disbanding,
    removed' = removed,
    everTerminal' = everTerminal,
    membershipNext' = membershipNext,
  }

  action selectDisband = all {
    lifecycle == 3,
    convStatus == 0 or convStatus == 1,
    lifecycle' = 5,
    convStatus' = 2,
    everTerminal' = true,
    reinitializing' = false,
    recoveryReason' = 0,
    canonicalEpoch' = canonicalEpoch,
    pendingCommit' = pendingCommit,
    leaving' = leaving,
    disbanding' = disbanding,
    removed' = removed,
    membershipNext' = membershipNext,
  }

  action selectReinit = all {
    lifecycle == 3,
    convStatus == 0 or convStatus == 1,
    lifecycle' = 6,
    convStatus' = 2,
    everTerminal' = true,
    reinitializing' = false,
    recoveryReason' = 0,
    canonicalEpoch' = canonicalEpoch,
    pendingCommit' = pendingCommit,
    leaving' = leaving,
    disbanding' = disbanding,
    removed' = removed,
    membershipNext' = membershipNext,
  }

  action enterUnrecoverable = all {
    lifecycle == 0 or lifecycle == 1 or lifecycle == 2 or lifecycle == 3,
    lifecycle' = 4,
    convStatus' = 3,
    pendingCommit' = false,
    recoveryReason' = 3,
    canonicalEpoch' = canonicalEpoch,
    leaving' = leaving,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    removed' = removed,
    everTerminal' = everTerminal,
    membershipNext' = membershipNext,
  }

  action repairVerified = all {
    lifecycle == 4,
    lifecycle' = 0,
    convStatus' = 2,
    pendingCommit' = false,
    recoveryReason' = 0,
    canonicalEpoch' = canonicalEpoch,
    leaving' = leaving,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    removed' = removed,
    everTerminal' = everTerminal,
    membershipNext' = membershipNext,
  }

  action enterLeaving = all {
    not(pendingCommit),
    lifecycle == 0 or lifecycle == 3,
    not(leaving),
    not(removed),
    leaving' = true,
    lifecycle' = lifecycle,
    convStatus' = convStatus,
    pendingCommit' = pendingCommit,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    removed' = removed,
    canonicalEpoch' = canonicalEpoch,
    everTerminal' = everTerminal,
    recoveryReason' = recoveryReason,
    membershipNext' = membershipNext,
  }

  action enterDisbanding = all {
    not(pendingCommit),
    not(everTerminal),
    not(disbanding),
    disbanding' = true,
    lifecycle' = lifecycle,
    convStatus' = convStatus,
    pendingCommit' = pendingCommit,
    leaving' = leaving,
    reinitializing' = reinitializing,
    removed' = removed,
    canonicalEpoch' = canonicalEpoch,
    everTerminal' = everTerminal,
    recoveryReason' = recoveryReason,
    membershipNext' = membershipNext,
  }

  action enterReinitializing = all {
    not(pendingCommit),
    not(everTerminal),
    not(reinitializing),
    not(removed),
    reinitializing' = true,
    lifecycle' = lifecycle,
    convStatus' = convStatus,
    pendingCommit' = pendingCommit,
    leaving' = leaving,
    disbanding' = disbanding,
    removed' = removed,
    canonicalEpoch' = canonicalEpoch,
    everTerminal' = everTerminal,
    recoveryReason' = recoveryReason,
    membershipNext' = membershipNext,
  }

  action markRemoved = all {
    lifecycle != 5,
    not(pendingCommit),
    not(removed),
    removed' = true,
    leaving' = false,
    lifecycle' = lifecycle,
    convStatus' = convStatus,
    pendingCommit' = pendingCommit,
    disbanding' = disbanding,
    reinitializing' = reinitializing,
    canonicalEpoch' = canonicalEpoch,
    everTerminal' = everTerminal,
    recoveryReason' = recoveryReason,
    membershipNext' = membershipNext,
  }

  action step = any {
    prepareCommit, confirmPublish, failPublish, applyLocal,
    detectFork, admitTerminalCandidate, blockRecovering, resumeBlocked,
    selectContinue, selectDisband, selectReinit, enterUnrecoverable, repairVerified,
    enterLeaving, enterDisbanding, enterReinitializing, markRemoved,
  }

  // ---- Invariants ----
  val LegalConvergenceStatus = all {
    ((lifecycle == 0 or lifecycle == 3) implies convStatus.in(Set(0, 1, 2, 3))),
    ((lifecycle == 1 or lifecycle == 2) implies convStatus == 2),
    ((lifecycle == 4) implies convStatus == 3),
    ((lifecycle == 5 or lifecycle == 6) implies convStatus == 2),
  }

  val PendingShape = (pendingCommit implies (lifecycle == 1 or lifecycle == 2))
  val PendingStatesHaveObligation = ((lifecycle == 1 or lifecycle == 2) implies pendingCommit)

  val OutboundBlockedByGates = ((leaving or disbanding or reinitializing or removed or
    (convStatus != 2)) implies not(pendingCommit))

  val TerminalAbsorbing = (everTerminal implies (lifecycle == 5 or lifecycle == 6))
  val TerminalIsSettled = ((lifecycle == 5 or lifecycle == 6) implies
    (convStatus == 2 and not(pendingCommit)))

  val UnrecoverableShape = (lifecycle == 4 implies
    (convStatus == 3 and not(pendingCommit)))

  val RemovedIsInactive = (removed implies
    (not(pendingCommit) and not(leaving)))

  val AllInvariants = all {
    LegalConvergenceStatus,
    PendingShape,
    PendingStatesHaveObligation,
    OutboundBlockedByGates,
    TerminalAbsorbing,
    TerminalIsSettled,
    UnrecoverableShape,
    RemovedIsInactive,
  }

  run WitnessPending = init.then(prepareCommit).expect(lifecycle == 1 and pendingCommit)
  run WitnessMerging = init.then(prepareCommit).then(confirmPublish).expect(lifecycle == 2)
  run WitnessFailPublish = init.then(prepareCommit).then(failPublish).expect(lifecycle == 0 and not(pendingCommit))
  run WitnessRecover = init.then(detectFork).expect(lifecycle == 3 and convStatus == 0)
  run WitnessUnrecoverable = init.then(enterUnrecoverable).expect(lifecycle == 4 and convStatus == 3)
  run WitnessRepair = init.then(enterUnrecoverable).then(repairVerified).expect(lifecycle == 0 and convStatus == 2)
  run WitnessDisband = init.then(detectFork).then(selectDisband).expect(lifecycle == 5 and everTerminal)
  run WitnessReinit = init.then(admitTerminalCandidate).then(selectReinit).expect(lifecycle == 6 and everTerminal)
  run WitnessLeaving = init.then(enterLeaving).expect(leaving and lifecycle == 0)
  run WitnessDisbanding = init.then(enterDisbanding).expect(disbanding and lifecycle == 0)
  run WitnessReinitializing = init.then(enterReinitializing).expect(reinitializing and lifecycle == 0)
  run WitnessRemoved = init.then(markRemoved).expect(removed and lifecycle == 0)
}
