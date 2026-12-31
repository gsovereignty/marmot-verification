// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S1 — independent Welcome delivery obligations after epoch 1 is
// canonical. Delivery/failure never mutates canonical group state.
module welcome {
  var canonicalEpoch: int
  var canonicalCommit: int
  var pending: Set[int]
  var delivered: Set[int]
  var deliveryLog: List[int]
  var attempts: int
  var outcome: int

  action init = all {
    canonicalEpoch' = 0,
    canonicalCommit' = 0,
    pending' = Set(1, 2),
    delivered' = Set(),
    deliveryLog' = List(),
    attempts' = 0,
    outcome' = 0,
  }

  action epoch1Canonical = all {
    canonicalEpoch == 0,
    outcome == 0,
    canonicalEpoch' = 1,
    canonicalCommit' = 1,
    pending' = Set(1, 2),
    delivered' = delivered,
    deliveryLog' = deliveryLog,
    attempts' = attempts,
    outcome' = 0,
  }

  action deliver1 = all {
    canonicalEpoch >= 1,
    1.in(pending),
    not(1.in(delivered)),
    delivered' = delivered.union(Set(1)),
    deliveryLog' = deliveryLog.append(1),
    outcome' = 1,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    pending' = pending,
    attempts' = attempts + 1,
  }

  action deliver2 = all {
    canonicalEpoch >= 1,
    2.in(pending),
    not(2.in(delivered)),
    delivered' = delivered.union(Set(2)),
    deliveryLog' = deliveryLog.append(2),
    outcome' = 2,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    pending' = pending,
    attempts' = attempts + 1,
  }

  action failDelivery1 = all {
    canonicalEpoch >= 1,
    1.in(pending),
    not(1.in(delivered)),
    attempts < 4,
    outcome' = 3,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    pending' = pending,
    delivered' = delivered,
    deliveryLog' = deliveryLog,
    attempts' = attempts + 1,
  }

  action failDelivery2 = all {
    canonicalEpoch >= 1,
    2.in(pending),
    not(2.in(delivered)),
    attempts < 4,
    outcome' = 4,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    pending' = pending,
    delivered' = delivered,
    deliveryLog' = deliveryLog,
    attempts' = attempts + 1,
  }

  action restart = all {
    outcome' = 0,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    pending' = pending,
    delivered' = delivered,
    deliveryLog' = deliveryLog,
    attempts' = attempts,
  }

  action step = any {
    epoch1Canonical, deliver1, deliver2, failDelivery1, failDelivery2, restart,
  }

  val NoDeliveryBeforeCanonical = (delivered.size() > 0 implies canonicalEpoch >= 1)
  val PendingAfterCanonical = (pending.size() > 0 implies canonicalEpoch >= 1)
  val DeliveredSubsetPending = delivered.subseteq(pending)
  val WelcomeDistinct = deliveryLog.foldl(Set(), (s, x) => s.union(Set(x))).size() == deliveryLog.length()
  val DeliveryDoesNotMutateCanonical = canonicalEpoch >= 0 and canonicalCommit >= 0 and
    (canonicalEpoch == 0 implies canonicalCommit == 0)
  val AllInvariants = all {
    NoDeliveryBeforeCanonical,
    PendingAfterCanonical,
    DeliveredSubsetPending,
    WelcomeDistinct,
    DeliveryDoesNotMutateCanonical,
  }

  run WitnessSeparateObligations = init.then(epoch1Canonical).expect(pending == Set(1, 2) and delivered.size() == 0)
  run WitnessFailThenRetry = init.then(epoch1Canonical).then(failDelivery1).then(deliver1)
    .expect(delivered == Set(1) and attempts == 2)
  run WitnessBothDelivered = init.then(epoch1Canonical).then(deliver1).then(failDelivery2).then(deliver2)
    .expect(delivered == Set(1, 2) and deliveryLog.length() == 2)
  run WitnessRestartPreservesObligation = init.then(epoch1Canonical).then(failDelivery1).then(restart)
    .expect(pending == Set(1, 2) and delivered.size() == 0)
}