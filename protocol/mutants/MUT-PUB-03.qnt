// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S1 — publication, restart, effective outputs, founding and Welcome delivery.
// Authoritative model for claims C-PUB-* and C-WELCOME-*.
// All actions use only symbols declared in contracts/*.
module publication {
  // Lifecycle: 0=Stable, 1=PendingPublish, 2=Merging, 3=Unrecoverable
  var lifecycle: int
  var canonicalEpoch: int
  var canonicalCommit: int
  var pendingCommit: int          // -1 when no pending obligation
  var pendingEpoch: int
  var pendingKind: int            // 0=update, 1=add
  var pendingAcked: bool
  var attemptPossible: bool
  var attemptedCommits: Set[int]
  var confirmedCommits: Set[int]
  var appliedCommits: Set[int]
  var exposedEpoch: int
  var exposedCommit: int
  var effectPending: int          // commit whose observer effect is not yet observed
  var effectLog: List[int]        // stable effect identities, must be duplicate-free
  var welcomePending: Set[int]
  var welcomeDelivered: Set[int]
  var welcomeLog: List[int]

  pure def maxEpoch = 3
  pure def emptyInts = Set()

  action init = all {
    lifecycle' = 0,
    canonicalEpoch' = 0,
    canonicalCommit' = 0,
    pendingCommit' = -1,
    pendingEpoch' = -1,
    pendingKind' = 0,
    pendingAcked' = false,
    attemptPossible' = false,
    attemptedCommits' = Set(),
    confirmedCommits' = Set(),
    appliedCommits' = Set(),
    exposedEpoch' = 0,
    exposedCommit' = 0,
    effectPending' = 0,
    effectLog' = List(),
    welcomePending' = Set(),
    welcomeDelivered' = Set(),
    welcomeLog' = List(),
  }

  // One-member creation is the initial epoch-0 state (empty obligation).

  // Founding creation with invitees: epoch 0 -> 1 with an empty group-message
  // publication obligation, then independent epoch-1 Welcome obligations.
  action foundingAdd = all {
    canonicalEpoch == 0,
    canonicalCommit == 0,
    lifecycle == 0,
    pendingCommit == -1,
    effectPending == 0,
    canonicalEpoch' = 1,
    canonicalCommit' = 1,
    appliedCommits' = appliedCommits.union(Set(1)),
    confirmedCommits' = confirmedCommits.union(Set(1)),
    effectPending' = 1,
    welcomePending' = Set(1, 2),
    pendingCommit' = pendingCommit,
    pendingEpoch' = pendingEpoch,
    pendingKind' = pendingKind,
    pendingAcked' = pendingAcked,
    attemptPossible' = attemptPossible,
    attemptedCommits' = attemptedCommits,
    exposedEpoch' = exposedEpoch,
    exposedCommit' = exposedCommit,
    effectLog' = effectLog,
    welcomeDelivered' = welcomeDelivered,
    welcomeLog' = welcomeLog,
    lifecycle' = lifecycle,
  }

  // Prepare a local group-state commit. Canonical state stays unchanged.
  action prepare2 = all {
    lifecycle == 0,
    effectPending == 0,
    canonicalEpoch < maxEpoch,
    pendingCommit == -1,
    not(2.in(appliedCommits)),
    not(2.in(attemptedCommits)),
    pendingCommit' = 2,
    pendingEpoch' = canonicalEpoch + 1,
    pendingKind' = 0,
    pendingAcked' = false,
    attemptPossible' = false,
    lifecycle' = 1,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    attemptedCommits' = attemptedCommits,
    confirmedCommits' = confirmedCommits,
    appliedCommits' = appliedCommits,
    exposedEpoch' = exposedEpoch,
    exposedCommit' = exposedCommit,
    effectPending' = effectPending,
    effectLog' = effectLog,
    welcomePending' = welcomePending,
    welcomeDelivered' = welcomeDelivered,
    welcomeLog' = welcomeLog,
  }

  action prepareAdd = all {
    lifecycle == 0,
    effectPending == 0,
    canonicalEpoch < maxEpoch,
    pendingCommit == -1,
    not(3.in(appliedCommits)),
    not(3.in(attemptedCommits)),
    pendingCommit' = 3,
    pendingEpoch' = canonicalEpoch + 1,
    pendingKind' = 1,
    pendingAcked' = false,
    attemptPossible' = false,
    lifecycle' = 1,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    attemptedCommits' = attemptedCommits,
    confirmedCommits' = confirmedCommits,
    appliedCommits' = appliedCommits,
    exposedEpoch' = exposedEpoch,
    exposedCommit' = exposedCommit,
    effectPending' = effectPending,
    effectLog' = effectLog,
    welcomePending' = welcomePending,
    welcomeDelivered' = welcomeDelivered,
    welcomeLog' = welcomeLog,
  }

  // Publish attempt. Repeating an attempt reuses the exact pending obligation.
  action attemptPublish = all {
    lifecycle == 1,
    pendingCommit != -1,
    attemptPossible' = true,
    attemptedCommits' = attemptedCommits.union(Set(pendingCommit)),
    lifecycle' = lifecycle,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    pendingCommit' = pendingCommit,
    pendingEpoch' = pendingEpoch,
    pendingKind' = pendingKind,
    pendingAcked' = pendingAcked,
    confirmedCommits' = confirmedCommits,
    appliedCommits' = appliedCommits,
    exposedEpoch' = exposedEpoch,
    exposedCommit' = exposedCommit,
    effectPending' = effectPending,
    effectLog' = effectLog,
    welcomePending' = welcomePending,
    welcomeDelivered' = welcomeDelivered,
    welcomeLog' = welcomeLog,
  }

  action ackSuccess = all {
    lifecycle == 1,
    pendingCommit != -1,
    pendingCommit.in(attemptedCommits),
    pendingAcked' = true,
    confirmedCommits' = confirmedCommits.union(Set(pendingCommit)),
    lifecycle' = 2,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    pendingCommit' = pendingCommit,
    pendingEpoch' = pendingEpoch,
    pendingKind' = pendingKind,
    attemptPossible' = attemptPossible,
    attemptedCommits' = attemptedCommits,
    appliedCommits' = appliedCommits,
    exposedEpoch' = exposedEpoch,
    exposedCommit' = exposedCommit,
    effectPending' = effectPending,
    effectLog' = effectLog,
    welcomePending' = welcomePending,
    welcomeDelivered' = welcomeDelivered,
    welcomeLog' = welcomeLog,
  }

  // A definitive failure is only available when no external acceptance is possible.
  action ackFailNoAttempt = all {
    lifecycle == 1,
    pendingCommit != -1,
    not(attemptPossible),
    pendingCommit' = -1,
    pendingEpoch' = -1,
    pendingKind' = 0,
    pendingAcked' = false,
    lifecycle' = 0,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    attemptPossible' = false,
    attemptedCommits' = attemptedCommits,
    confirmedCommits' = confirmedCommits,
    appliedCommits' = appliedCommits,
    exposedEpoch' = exposedEpoch,
    exposedCommit' = exposedCommit,
    effectPending' = effectPending,
    effectLog' = effectLog,
    welcomePending' = welcomePending,
    welcomeDelivered' = welcomeDelivered,
    welcomeLog' = welcomeLog,
  }

  // Apply confirmed pending state. Canonical state and the pending observer effect
  // become visible together; no partial state is exposed.
  action applyConfirmed = all {
    lifecycle == 2,
    pendingCommit != -1,
    pendingAcked,
    pendingCommit.in(confirmedCommits),
    canonicalEpoch' = pendingEpoch,
    canonicalCommit' = pendingCommit,
    appliedCommits' = appliedCommits.union(Set(pendingCommit)),
    lifecycle' = 0,
    pendingCommit' = -1,
    pendingEpoch' = -1,
    pendingKind' = 0,
    pendingAcked' = false,
    attemptPossible' = false,
    effectPending' = pendingCommit,
    welcomePending' = if (pendingKind == 1) welcomePending.union(Set(1, 2)) else welcomePending,
    attemptedCommits' = attemptedCommits,
    confirmedCommits' = confirmedCommits,
    exposedEpoch' = exposedEpoch,
    exposedCommit' = exposedCommit,
    effectLog' = effectLog,
    welcomeDelivered' = welcomeDelivered,
    welcomeLog' = welcomeLog,
  }

  // The observer effect is delivered at most once per stable identity.
  action observeEffect = all {
    lifecycle == 0,
    effectPending != 0,
    effectPending.in(appliedCommits),
    exposedEpoch' = canonicalEpoch,
    exposedCommit' = canonicalCommit,
    effectLog' = effectLog.append(effectPending),
    effectPending' = effectPending,
    lifecycle' = lifecycle,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    pendingCommit' = pendingCommit,
    pendingEpoch' = pendingEpoch,
    pendingKind' = pendingKind,
    pendingAcked' = pendingAcked,
    attemptPossible' = attemptPossible,
    attemptedCommits' = attemptedCommits,
    confirmedCommits' = confirmedCommits,
    appliedCommits' = appliedCommits,
    welcomePending' = welcomePending,
    welcomeDelivered' = welcomeDelivered,
    welcomeLog' = welcomeLog,
  }

  // Process restart preserves all durable facts. In particular an uncertain
  // obligation and a confirmed-but-unapplied transition remain recoverable.
  action restart = all {
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    lifecycle' = lifecycle,
    pendingCommit' = pendingCommit,
    pendingEpoch' = pendingEpoch,
    pendingKind' = pendingKind,
    pendingAcked' = pendingAcked,
    attemptPossible' = attemptPossible,
    attemptedCommits' = attemptedCommits,
    confirmedCommits' = confirmedCommits,
    appliedCommits' = appliedCommits,
    exposedEpoch' = exposedEpoch,
    exposedCommit' = exposedCommit,
    effectPending' = effectPending,
    effectLog' = effectLog,
    welcomePending' = welcomePending,
    welcomeDelivered' = welcomeDelivered,
    welcomeLog' = welcomeLog,
  }

  // Independent per-invitee Welcome delivery after the Add Commit is canonical.
  action deliverWelcome1 = all {
    canonicalEpoch >= 1,
    1.in(welcomePending),
    not(1.in(welcomeDelivered)),
    welcomeDelivered' = welcomeDelivered.union(Set(1)),
    welcomeLog' = welcomeLog.append(1),
    lifecycle' = lifecycle,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    pendingCommit' = pendingCommit,
    pendingEpoch' = pendingEpoch,
    pendingKind' = pendingKind,
    pendingAcked' = pendingAcked,
    attemptPossible' = attemptPossible,
    attemptedCommits' = attemptedCommits,
    confirmedCommits' = confirmedCommits,
    appliedCommits' = appliedCommits,
    exposedEpoch' = exposedEpoch,
    exposedCommit' = exposedCommit,
    effectPending' = effectPending,
    effectLog' = effectLog,
    welcomePending' = welcomePending,
  }

  action deliverWelcome2 = all {
    canonicalEpoch >= 1,
    2.in(welcomePending),
    not(2.in(welcomeDelivered)),
    welcomeDelivered' = welcomeDelivered.union(Set(2)),
    welcomeLog' = welcomeLog.append(2),
    lifecycle' = lifecycle,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    pendingCommit' = pendingCommit,
    pendingEpoch' = pendingEpoch,
    pendingKind' = pendingKind,
    pendingAcked' = pendingAcked,
    attemptPossible' = attemptPossible,
    attemptedCommits' = attemptedCommits,
    confirmedCommits' = confirmedCommits,
    appliedCommits' = appliedCommits,
    exposedEpoch' = exposedEpoch,
    exposedCommit' = exposedCommit,
    effectPending' = effectPending,
    effectLog' = effectLog,
    welcomePending' = welcomePending,
  }

  action failWelcome1 = all {
    canonicalEpoch >= 1,
    1.in(welcomePending),
    not(1.in(welcomeDelivered)),
    lifecycle' = lifecycle,
    canonicalEpoch' = canonicalEpoch,
    canonicalCommit' = canonicalCommit,
    pendingCommit' = pendingCommit,
    pendingEpoch' = pendingEpoch,
    pendingKind' = pendingKind,
    pendingAcked' = pendingAcked,
    attemptPossible' = attemptPossible,
    attemptedCommits' = attemptedCommits,
    confirmedCommits' = confirmedCommits,
    appliedCommits' = appliedCommits,
    exposedEpoch' = exposedEpoch,
    exposedCommit' = exposedCommit,
    effectPending' = effectPending,
    effectLog' = effectLog,
    welcomePending' = welcomePending,
    welcomeDelivered' = welcomeDelivered,
    welcomeLog' = welcomeLog,
  }

  action step = any {
    foundingAdd,
    prepare2,
    prepareAdd,
    attemptPublish,
    ackSuccess,
    ackFailNoAttempt,
    applyConfirmed,
    observeEffect,
    restart,
    deliverWelcome1,
    deliverWelcome2,
    failWelcome1,
  }

  // ---- Safety invariants ----

  // Publish before apply: every applied commit was confirmed.
  val PublishBeforeApply = appliedCommits.subseteq(confirmedCommits)

  // Canonical apply occurs only from a confirmed pending state.
  val NoUnconfirmedCanonical = canonicalEpoch == 0 or
    (canonicalCommit.in(appliedCommits) and canonicalCommit.in(confirmedCommits))

  // Pending state never leaks into canonical state.
  val PendingNotCanonical = lifecycle == 1 implies
    (pendingCommit != -1 and not(pendingCommit.in(appliedCommits)) and pendingEpoch > canonicalEpoch)

  val MergeStateShape = lifecycle == 2 implies
    (pendingCommit != -1 and pendingAcked and pendingCommit.in(confirmedCommits) and pendingEpoch > canonicalEpoch)

  // Attempted obligations are never silently replaced or forgotten.
  val AttemptedObligationsResolved = attemptedCommits.forall(c =>
    c.in(appliedCommits) or c == pendingCommit)

  // A possibly externally accepted obligation while pending keeps its identity.
  val UncertainObligationPreserved = ((lifecycle == 1 and attemptPossible) implies
    (pendingCommit != -1 and pendingCommit.in(attemptedCommits) and pendingEpoch > canonicalEpoch))

  // Every applied commit has an observer effect already observed or pending.
  val AppliedEffectsAccounted = appliedCommits.forall(c =>
    effectPending == c or c.in(effectLog.foldl(Set(), (s, x) => s.union(Set(x)))))

  // Stable effect identities are never emitted twice.
  val DistinctEffectIdentities =
    effectLog.foldl(Set(), (s, x) => s.union(Set(x))).size() == effectLog.length()

  // Exposed projection is complete: an exposed epoch matches its commit and applied state.
  val ObserverConsistent = ((exposedEpoch == canonicalEpoch) implies
    (exposedCommit == canonicalCommit and (exposedCommit == 0 or exposedCommit.in(appliedCommits))))

  // No exposed projection may claim an unapplied commit.
  val ExposedOnlyApplied = exposedCommit == 0 or exposedCommit.in(appliedCommits)

  // Welcome obligations exist only after epoch 1 is canonical; delivery never touches canonical state.
  val WelcomeAfterEpoch1 = (welcomePending.union(welcomeDelivered).size() > 0 implies
    canonicalEpoch >= 1)

  val WelcomeDistinct = welcomeLog.foldl(Set(), (s, x) => s.union(Set(x))).size() == welcomeLog.length()

  val WelcomeDeliveriesTracked = welcomeDelivered.subseteq(welcomePending)

  val AllInvariants = all {
    PublishBeforeApply,
    NoUnconfirmedCanonical,
    PendingNotCanonical,
    MergeStateShape,
    AttemptedObligationsResolved,
    UncertainObligationPreserved,
    AppliedEffectsAccounted,
    DistinctEffectIdentities,
    ObserverConsistent,
    ExposedOnlyApplied,
    WelcomeAfterEpoch1,
    WelcomeDistinct,
    WelcomeDeliveriesTracked,
  }

  // ---- Reachability witnesses (executed by quint test) ----
  run WitnessFoundingAdd = init.then(foundingAdd).expect(
    canonicalEpoch == 1 and canonicalCommit == 1 and welcomePending == Set(1, 2))

  run WitnessPreparedAndConfirmed = init.then(prepare2).then(attemptPublish).then(ackSuccess)
    .expect(lifecycle == 2 and confirmedCommits.contains(2))

  run WitnessRestartPreservesUncertain = init.then(prepare2).then(attemptPublish).then(restart)
    .expect(lifecycle == 1 and pendingCommit == 2 and attemptPossible)

  run WitnessApplyOnce = init.then(prepare2).then(attemptPublish).then(ackSuccess).then(applyConfirmed)
    .then(observeEffect).expect(canonicalEpoch == 1 and effectLog.length() == 1 and exposedEpoch == 1)

  run WitnessWelcomeDelivered = init.then(foundingAdd).then(deliverWelcome1).then(deliverWelcome2)
    .expect(welcomeDelivered == Set(1, 2) and canonicalEpoch == 1)
}
