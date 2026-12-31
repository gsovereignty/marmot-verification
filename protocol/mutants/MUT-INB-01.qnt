// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S2 — inbound deduplication, classification, deferral, stale handling,
// gate blocking, and application-visible outcomes.
module inbound {
  // last outcome: 0 none,1 accepted,2 deferred,3 stale,4 malformed,
  // 5 unknown_group,6 transport_deferred,7 resource_refused,8 duplicate,
  // 9 gate_retained
  var outcome: int
  var seen: Set[int]
  var applied: Set[int]
  var deferred: Set[int]
  var stale: Set[int]
  var rejected: Set[int]
  var appliedCount: int
  var canonicalEpoch: int
  var gateClosed: bool
  var gateEpoch: int
  var gateAppliedCount: int
  var parentAvailable: bool

  action init = all {
    outcome' = 0,
    seen' = Set(),
    applied' = Set(1),
    deferred' = Set(),
    stale' = Set(),
    rejected' = Set(),
    appliedCount' = 0,
    canonicalEpoch' = 0,
    gateClosed' = false,
    gateEpoch' = 0,
    gateAppliedCount' = 0,
    parentAvailable' = false,
  }

  // A valid new message is deduplicated and applied once when the gate is open.
  action acceptMessage1 = all {
    not(1.in(seen)),
    not(gateClosed),
    outcome' = 1,
    seen' = seen.union(Set(1)),
    applied' = applied.union(Set(1)),
    appliedCount' = appliedCount + 1,
    canonicalEpoch' = canonicalEpoch + 1,
    deferred' = deferred,
    stale' = stale,
    rejected' = rejected,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    parentAvailable' = parentAvailable,
  }

  action acceptMessage2 = all {
    not(2.in(seen)),
    not(gateClosed),
    outcome' = 1,
    seen' = seen.union(Set(2)),
    applied' = applied.union(Set(2)),
    appliedCount' = appliedCount + 1,
    canonicalEpoch' = canonicalEpoch + 1,
    deferred' = deferred,
    stale' = stale,
    rejected' = rejected,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    parentAvailable' = parentAvailable,
  }

  // Re-delivery of a seen message has no state mutation and is a duplicate.
  action dedupSeen1 = all {
    1.in(seen),
    outcome' = 8,
    seen' = seen,
    applied' = applied,
    appliedCount' = appliedCount,
    canonicalEpoch' = canonicalEpoch,
    deferred' = deferred,
    stale' = stale,
    rejected' = rejected,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    parentAvailable' = parentAvailable,
  }

  action dedupSeen2 = all {
    2.in(seen),
    outcome' = 8,
    seen' = seen,
    applied' = applied,
    appliedCount' = appliedCount,
    canonicalEpoch' = canonicalEpoch,
    deferred' = deferred,
    stale' = stale,
    rejected' = rejected,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    parentAvailable' = parentAvailable,
  }

  // A child whose parent is not yet available is deferred, not applied.
  action deferMissingParent3 = all {
    not(3.in(seen)),
    not(parentAvailable),
    outcome' = 2,
    seen' = seen.union(Set(3)),
    deferred' = deferred.union(Set(3)),
    applied' = applied,
    appliedCount' = appliedCount,
    canonicalEpoch' = canonicalEpoch,
    stale' = stale,
    rejected' = rejected,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    parentAvailable' = parentAvailable,
  }

  action resolveDeferred3 = all {
    3.in(deferred),
    parentAvailable,
    not(gateClosed),
    outcome' = 1,
    deferred' = deferred.exclude(Set(3)),
    applied' = applied.union(Set(3)),
    appliedCount' = appliedCount + 1,
    canonicalEpoch' = canonicalEpoch + 1,
    seen' = seen,
    stale' = stale,
    rejected' = rejected,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    parentAvailable' = parentAvailable,
  }

  // Input older than the retained anchor is stale and never mutates canonical state.
  action staleBeyondAnchor4 = all {
    not(4.in(seen)),
    outcome' = 3,
    seen' = seen.union(Set(4)),
    stale' = stale.union(Set(4)),
    applied' = applied,
    appliedCount' = appliedCount,
    canonicalEpoch' = canonicalEpoch,
    deferred' = deferred,
    rejected' = rejected,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    parentAvailable' = parentAvailable,
  }

  action malformed5 = all {
    not(5.in(seen)),
    outcome' = 4,
    seen' = seen.union(Set(5)),
    rejected' = rejected.union(Set(5)),
    applied' = applied,
    appliedCount' = appliedCount,
    canonicalEpoch' = canonicalEpoch,
    deferred' = deferred,
    stale' = stale,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    parentAvailable' = parentAvailable,
  }

  action unknownGroup6 = all {
    not(6.in(seen)),
    outcome' = 5,
    seen' = seen.union(Set(6)),
    rejected' = rejected.union(Set(6)),
    applied' = applied,
    appliedCount' = appliedCount,
    canonicalEpoch' = canonicalEpoch,
    deferred' = deferred,
    stale' = stale,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    parentAvailable' = parentAvailable,
  }

  // Undecryptable transport input is deferred without a terminal duplicate marker.
  action transportDeferred7 = all {
    not(7.in(seen)),
    outcome' = 6,
    seen' = seen,
    applied' = applied,
    appliedCount' = appliedCount,
    canonicalEpoch' = canonicalEpoch,
    deferred' = deferred,
    stale' = stale,
    rejected' = rejected,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    parentAvailable' = parentAvailable,
  }

  action resourceRefused8 = all {
    not(8.in(seen)),
    outcome' = 7,
    seen' = seen,
    applied' = applied,
    appliedCount' = appliedCount,
    canonicalEpoch' = canonicalEpoch,
    deferred' = deferred,
    stale' = stale,
    rejected' = rejected,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    parentAvailable' = parentAvailable,
  }

  action closeGate = all {
    not(gateClosed),
    outcome' = 0,
    gateClosed' = true,
    gateEpoch' = canonicalEpoch,
    gateAppliedCount' = appliedCount,
    seen' = seen,
    applied' = applied,
    deferred' = deferred,
    stale' = stale,
    rejected' = rejected,
    appliedCount' = appliedCount,
    canonicalEpoch' = canonicalEpoch,
    parentAvailable' = parentAvailable,
  }

  action openGate = all {
    gateClosed,
    outcome' = 0,
    gateClosed' = false,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
    seen' = seen,
    applied' = applied,
    deferred' = deferred,
    stale' = stale,
    rejected' = rejected,
    appliedCount' = appliedCount,
    canonicalEpoch' = canonicalEpoch,
    parentAvailable' = parentAvailable,
  }

  action makeParentAvailable = all {
    not(parentAvailable),
    outcome' = 0,
    parentAvailable' = true,
    seen' = seen,
    applied' = applied,
    deferred' = deferred,
    stale' = stale,
    rejected' = rejected,
    appliedCount' = appliedCount,
    canonicalEpoch' = canonicalEpoch,
    gateClosed' = gateClosed,
    gateEpoch' = gateEpoch,
    gateAppliedCount' = gateAppliedCount,
  }

  action step = any {
    acceptMessage1, acceptMessage2, dedupSeen1, dedupSeen2,
    deferMissingParent3, resolveDeferred3, staleBeyondAnchor4, malformed5,
    unknownGroup6, transportDeferred7, resourceRefused8, closeGate, openGate,
    makeParentAvailable,
  }

  val DedupBeforeApply = applied.subseteq(seen)
  val CanonicalMatchesApplied = canonicalEpoch == applied.size() and appliedCount == applied.size()
  val NoDuplicateApplication = appliedCount == applied.size()
  val DeferredNotApplied = deferred.forall(v => not(v.in(applied)))
  val StaleNotApplied = stale.forall(v => not(v.in(applied)))
  val RejectedNotApplied = rejected.forall(v => not(v.in(applied)))
  val GateBlocksApplication = (gateClosed implies
    (canonicalEpoch == gateEpoch and appliedCount == gateAppliedCount))
  val NoTransportDeferredTerminalMarker = (7.in(seen) implies 7.in(rejected) or 7.in(applied) or 7.in(deferred))
  val AllInvariants = all {
    DedupBeforeApply,
    CanonicalMatchesApplied,
    NoDuplicateApplication,
    DeferredNotApplied,
    StaleNotApplied,
    RejectedNotApplied,
    GateBlocksApplication,
  }

  run WitnessAcceptOnce = init.then(acceptMessage1).expect(appliedCount == 1 and outcome == 1)
  run WitnessDuplicateNoSecondApply = init.then(acceptMessage1).then(dedupSeen1)
    .expect(appliedCount == 1 and outcome == 8)
  run WitnessDeferredThenParent = init.then(deferMissingParent3).then(makeParentAvailable).then(resolveDeferred3)
    .expect(appliedCount == 1 and not(3.in(deferred)))
  run WitnessStaleNoMutation = init.then(staleBeyondAnchor4).expect(appliedCount == 0 and canonicalEpoch == 0 and outcome == 3)
  run WitnessMalformedRejected = init.then(malformed5).expect(appliedCount == 0 and 5.in(rejected))
  run WitnessUnknownGroup = init.then(unknownGroup6).expect(appliedCount == 0 and 6.in(rejected))
  run WitnessTransportDeferredNoDupMarker = init.then(transportDeferred7).expect(not(7.in(seen)) and outcome == 6)
  run WitnessResourceRefused = init.then(resourceRefused8).expect(not(8.in(seen)) and outcome == 7)
  run WitnessGateBlocksMutation = init.then(acceptMessage1).then(closeGate).then(deferMissingParent3)
    .expect(canonicalEpoch == 1 and appliedCount == 1)
}