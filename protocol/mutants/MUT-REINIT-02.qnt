// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S4 — ReInit phases, creator binding, atomic erasure boundary,
// accepted-welcome dedup, and durable restart behavior. This model tracks the
// draft protocol-core/reinit.md boundary and is labelled draft in claims.
module reinit {
  var phase: int // 0 stable,1 gate prepared,2 G_old Reinitialized/ReInitInfo,3 G_new installed,4 aborted
  var oldSuite: int // 1 classical, 32 PQ
  var newSuite: int
  var deviceGroup: bool
  var isPrimaryCreator: bool
  var creatorBound: bool
  var reinitializingGate: bool
  var oldTerminal: bool
  var gnewInstalled: bool
  var pskState: int // 0 absent,1 present,2 erased
  var unusedOffers: int
  var stagedOffersValid: bool
  var acceptedWelcomes: Set[int]
  var welcomeInstallCount: int
  var outcome: int

  pure val classical = 1
  pure val pq = 32

  action init = all {
    phase' = 0,
    oldSuite' = classical,
    newSuite' = pq,
    deviceGroup' = false,
    isPrimaryCreator' = true,
    creatorBound' = false,
    reinitializingGate' = false,
    oldTerminal' = false,
    gnewInstalled' = false,
    pskState' = 0,
    unusedOffers' = 0,
    stagedOffersValid' = true,
    acceptedWelcomes' = Set(),
    welcomeInstallCount' = 0,
    outcome' = 0,
  }

  action initiateReinit = all {
    phase == 0,
    not(deviceGroup),
    not(oldTerminal),
    isPrimaryCreator,
    (oldSuite == classical or newSuite == oldSuite or newSuite >= oldSuite),
    newSuite != oldSuite,
    phase' = 1,
    creatorBound' = true,
    reinitializingGate' = true,
    oldTerminal' = oldTerminal,
    gnewInstalled' = gnewInstalled,
    pskState' = 1,
    unusedOffers' = 2,
    welcomeInstallCount' = welcomeInstallCount,
    acceptedWelcomes' = acceptedWelcomes,
    outcome' = 1,
    oldSuite' = oldSuite,
    newSuite' = newSuite,
    deviceGroup' = deviceGroup,
    isPrimaryCreator' = isPrimaryCreator,
    stagedOffersValid' = stagedOffersValid,
  }

  action rejectDeviceGroupReinit = all {
    phase == 0,
    deviceGroup,
    phase' = 0,
    creatorBound' = creatorBound,
    reinitializingGate' = reinitializingGate,
    oldTerminal' = oldTerminal,
    gnewInstalled' = gnewInstalled,
    pskState' = pskState,
    unusedOffers' = unusedOffers,
    welcomeInstallCount' = welcomeInstallCount,
    acceptedWelcomes' = acceptedWelcomes,
    outcome' = 2,
    oldSuite' = oldSuite,
    newSuite' = newSuite,
    deviceGroup' = deviceGroup,
    isPrimaryCreator' = isPrimaryCreator,
    stagedOffersValid' = stagedOffersValid,
  }

  action rejectDowngrade = all {
    phase == 0,
    not(deviceGroup),
    oldSuite == pq,
    newSuite == classical,
    phase' = 0,
    creatorBound' = creatorBound,
    reinitializingGate' = reinitializingGate,
    oldTerminal' = oldTerminal,
    gnewInstalled' = gnewInstalled,
    pskState' = pskState,
    unusedOffers' = unusedOffers,
    welcomeInstallCount' = welcomeInstallCount,
    acceptedWelcomes' = acceptedWelcomes,
    outcome' = 3,
    oldSuite' = oldSuite,
    newSuite' = newSuite,
    deviceGroup' = deviceGroup,
    isPrimaryCreator' = isPrimaryCreator,
    stagedOffersValid' = stagedOffersValid,
  }

  // Phase 1: selected validated ReInit commit -> atomically persist ReInitInfo.
  action selectReinit = all {
    phase == 1,
    creatorBound,
    reinitializingGate,
    phase' = 2,
    reinitializingGate' = false,
    oldTerminal' = true,
    gnewInstalled' = false,
    pskState' = 1,
    welcomeInstallCount' = welcomeInstallCount,
    acceptedWelcomes' = acceptedWelcomes,
    outcome' = 4,
    oldSuite' = oldSuite,
    newSuite' = newSuite,
    deviceGroup' = deviceGroup,
    isPrimaryCreator' = isPrimaryCreator,
    creatorBound' = creatorBound,
    unusedOffers' = unusedOffers,
    stagedOffersValid' = stagedOffersValid,
  }

  // Phase 2: construct G_new Epoch 1, install it, erase resumption PSK and offers.
  action installGnew = all {
    phase == 2,
    isPrimaryCreator,
    stagedOffersValid,
    phase' = 3,
    gnewInstalled' = true,
    oldTerminal' = true,
    pskState' = 2,
    unusedOffers' = 0,
    reinitializingGate' = false,
    welcomeInstallCount' = welcomeInstallCount,
    acceptedWelcomes' = acceptedWelcomes,
    outcome' = 5,
    oldSuite' = oldSuite,
    newSuite' = newSuite,
    deviceGroup' = deviceGroup,
    isPrimaryCreator' = isPrimaryCreator,
    creatorBound' = creatorBound,
    stagedOffersValid' = stagedOffersValid,
  }

  // Fail-closed Phase 2 abort when any staged offer lapsed: no partial G_new.
  action abortLapsedOffer = all {
    phase == 2,
    isPrimaryCreator,
    not(stagedOffersValid),
    phase' = 4,
    gnewInstalled' = false,
    oldTerminal' = true,
    pskState' = 2,
    unusedOffers' = 0,
    reinitializingGate' = false,
    welcomeInstallCount' = welcomeInstallCount,
    acceptedWelcomes' = acceptedWelcomes,
    outcome' = 6,
    oldSuite' = oldSuite,
    newSuite' = newSuite,
    deviceGroup' = deviceGroup,
    isPrimaryCreator' = isPrimaryCreator,
    creatorBound' = creatorBound,
    stagedOffersValid' = stagedOffersValid,
  }

  // Receiver dedup: same welcome cannot be installed twice.
  action acceptReinitWelcome1 = all {
    phase >= 2,
    not(1.in(acceptedWelcomes)),
    acceptedWelcomes' = acceptedWelcomes.union(Set(1)),
    welcomeInstallCount' = welcomeInstallCount + 1,
    outcome' = 7,
    phase' = phase,
    gnewInstalled' = gnewInstalled,
    oldTerminal' = oldTerminal,
    pskState' = pskState,
    unusedOffers' = unusedOffers,
    reinitializingGate' = reinitializingGate,
    oldSuite' = oldSuite,
    newSuite' = newSuite,
    deviceGroup' = deviceGroup,
    isPrimaryCreator' = isPrimaryCreator,
    creatorBound' = creatorBound,
    stagedOffersValid' = stagedOffersValid,
  }

  action duplicateReinitWelcome1 = all {
    1.in(acceptedWelcomes),
    acceptedWelcomes' = acceptedWelcomes,
    welcomeInstallCount' = welcomeInstallCount + 1,
    outcome' = 8,
    phase' = phase,
    gnewInstalled' = gnewInstalled,
    oldTerminal' = oldTerminal,
    pskState' = pskState,
    unusedOffers' = unusedOffers,
    reinitializingGate' = reinitializingGate,
    oldSuite' = oldSuite,
    newSuite' = newSuite,
    deviceGroup' = deviceGroup,
    isPrimaryCreator' = isPrimaryCreator,
    creatorBound' = creatorBound,
    stagedOffersValid' = stagedOffersValid,
  }

  action configureDeviceGroup = all {
    phase == 0,
    not(deviceGroup),
    deviceGroup' = true,
    phase' = phase,
    gnewInstalled' = gnewInstalled,
    oldTerminal' = oldTerminal,
    pskState' = pskState,
    unusedOffers' = unusedOffers,
    reinitializingGate' = reinitializingGate,
    acceptedWelcomes' = acceptedWelcomes,
    welcomeInstallCount' = welcomeInstallCount,
    outcome' = 0,
    oldSuite' = oldSuite,
    newSuite' = newSuite,
    isPrimaryCreator' = isPrimaryCreator,
    creatorBound' = creatorBound,
    stagedOffersValid' = stagedOffersValid,
  }

  action configureDowngrade = all {
    phase == 0,
    not(deviceGroup),
    oldSuite == classical,
    oldSuite' = pq,
    newSuite' = classical,
    deviceGroup' = deviceGroup,
    phase' = phase,
    gnewInstalled' = gnewInstalled,
    oldTerminal' = oldTerminal,
    pskState' = pskState,
    unusedOffers' = unusedOffers,
    reinitializingGate' = reinitializingGate,
    acceptedWelcomes' = acceptedWelcomes,
    welcomeInstallCount' = welcomeInstallCount,
    outcome' = 0,
    isPrimaryCreator' = isPrimaryCreator,
    creatorBound' = creatorBound,
    stagedOffersValid' = stagedOffersValid,
  }

  action lapseStagedOffer = all {
    phase == 2,
    stagedOffersValid,
    stagedOffersValid' = false,
    phase' = phase,
    gnewInstalled' = gnewInstalled,
    oldTerminal' = oldTerminal,
    pskState' = pskState,
    unusedOffers' = unusedOffers,
    reinitializingGate' = reinitializingGate,
    acceptedWelcomes' = acceptedWelcomes,
    welcomeInstallCount' = welcomeInstallCount,
    outcome' = 0,
    oldSuite' = oldSuite,
    newSuite' = newSuite,
    deviceGroup' = deviceGroup,
    isPrimaryCreator' = isPrimaryCreator,
    creatorBound' = creatorBound,
  }

  action restart = all {
    outcome' = 0,
    phase' = phase,
    gnewInstalled' = gnewInstalled,
    oldTerminal' = oldTerminal,
    pskState' = pskState,
    unusedOffers' = unusedOffers,
    reinitializingGate' = reinitializingGate,
    acceptedWelcomes' = acceptedWelcomes,
    welcomeInstallCount' = welcomeInstallCount,
    oldSuite' = oldSuite,
    newSuite' = newSuite,
    deviceGroup' = deviceGroup,
    isPrimaryCreator' = isPrimaryCreator,
    creatorBound' = creatorBound,
    stagedOffersValid' = stagedOffersValid,
  }

  action step = any {
    initiateReinit, rejectDeviceGroupReinit, rejectDowngrade, selectReinit,
    installGnew, abortLapsedOffer, acceptReinitWelcome1, duplicateReinitWelcome1,
    restart, configureDeviceGroup, configureDowngrade, lapseStagedOffer,
  }

  val NoReinitForDeviceGroup = (deviceGroup implies phase == 0)
  val NoDowngradeAccepted = (phase >= 2 implies (oldSuite == classical or newSuite >= oldSuite))
  val CreatorBoundForReinit = (phase >= 2 implies creatorBound)
  val OldTerminalAfterSelection = (phase >= 2 implies oldTerminal)
  val GnewImpliesPskErased = (gnewInstalled implies (pskState == 2 and phase == 3 and unusedOffers == 0))
  val AbortHasNoPartialGnew = (phase == 4 implies (not(gnewInstalled) and pskState == 2))
  val AcceptedWelcomeDedup = welcomeInstallCount == acceptedWelcomes.size()
  val GateOnlyBeforeSelection = (reinitializingGate implies phase == 1)
  val AllInvariants = all {
    NoReinitForDeviceGroup,
    NoDowngradeAccepted,
    CreatorBoundForReinit,
    OldTerminalAfterSelection,
    GnewImpliesPskErased,
    AbortHasNoPartialGnew,
    AcceptedWelcomeDedup,
    GateOnlyBeforeSelection,
  }

  run WitnessRejectDeviceGroup = init.then(configureDeviceGroup).then(rejectDeviceGroupReinit)
    .expect(deviceGroup and phase == 0 and outcome == 2)
  run WitnessRejectDowngrade = init.then(configureDowngrade).then(rejectDowngrade)
    .expect(phase == 0 and outcome == 3)
  run WitnessSelectPhase1 = init.then(initiateReinit).then(selectReinit)
    .expect(phase == 2 and oldTerminal and reinitializingGate == false)
  run WitnessInstallGnew = init.then(initiateReinit).then(selectReinit).then(installGnew)
    .expect(phase == 3 and gnewInstalled and pskState == 2 and unusedOffers == 0)
  run WitnessDuplicateWelcome = init.then(initiateReinit).then(selectReinit)
    .then(acceptReinitWelcome1).then(duplicateReinitWelcome1)
    .expect(welcomeInstallCount == 1 and outcome == 8)
  run WitnessRestartPreservesInfo = init.then(initiateReinit).then(selectReinit).then(restart)
    .expect(phase == 2 and pskState == 1 and acceptedWelcomes.size() == 0)
  run WitnessAbortNoPartialGnew = init.then(initiateReinit).then(selectReinit).then(lapseStagedOffer)
    .then(abortLapsedOffer).expect(phase == 4 and not(gnewInstalled) and pskState == 2)
}