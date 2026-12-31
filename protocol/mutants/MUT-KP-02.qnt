// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S3 — KeyPackage validity, proof/capabilities, publication slots,
// last-resort marker, consumption, and refresh/replacement.
module keypackages {
  var owner: int
  var device: int
  var slotOwner: int
  var ciphersuite: int // 1 classical, 32 PQ
  var slotCiphersuite: int
  var slotKind: int // 0 unset,1 primary,2 secondary
  var proofValid: bool
  var capsAdvertised: bool
  var componentSupported: bool
  var lastResort: bool
  var lastResortEntry: bool
  var published: bool // current KP available
  var superseded: bool
  var consumed: bool
  var consumeCount: int
  var publishCount: int
  var privatePublished: bool
  var publishedCiphersuite: int
  var outcome: int // 0 none,1 published,2 invalid,3 consumed,4 reuse rejected,5 refreshed,6 superseded still accepted

  pure val classical = 1
  pure val pq = 32

  action init = all {
    owner' = 1,
    device' = 1,
    slotOwner' = 1,
    ciphersuite' = classical,
    slotCiphersuite' = classical,
    slotKind' = 1,
    proofValid' = true,
    capsAdvertised' = true,
    componentSupported' = true,
    lastResort' = false,
    lastResortEntry' = false,
    published' = false,
    superseded' = false,
    consumed' = false,
    consumeCount' = 0,
    publishCount' = 0,
    privatePublished' = false,
    publishedCiphersuite' = 0,
    outcome' = 0,
  }

  action publishValid = all {
    not(published),
    publishCount < 2,
    slotOwner == owner,
    slotOwner == device,
    proofValid,
    capsAdvertised,
    componentSupported,
    lastResort == lastResortEntry,
    not(privatePublished),
    ((slotKind == 1 and slotCiphersuite == classical and ciphersuite == classical) or
     (slotKind == 2 and ciphersuite != classical and slotCiphersuite == ciphersuite)),
    published' = true,
    publishedCiphersuite' = ciphersuite,
    consumed' = false,
    consumeCount' = consumeCount,
    publishCount' = publishCount + 1,
    superseded' = false,
    outcome' = 1,
    owner' = owner,
    device' = device,
    slotOwner' = slotOwner,
    ciphersuite' = ciphersuite,
    slotCiphersuite' = slotCiphersuite,
    slotKind' = slotKind,
    proofValid' = proofValid,
    capsAdvertised' = capsAdvertised,
    componentSupported' = componentSupported,
    lastResort' = lastResort,
    lastResortEntry' = lastResortEntry,
    privatePublished' = privatePublished,
  }

  action rejectInvalidPublication = all {
    not(published),
    not(slotOwner == owner and proofValid and capsAdvertised and componentSupported and
      lastResort == lastResortEntry and not(privatePublished) and
      ((slotKind == 1 and slotCiphersuite == classical and ciphersuite == classical) or
       (slotKind == 2 and ciphersuite != classical and slotCiphersuite == ciphersuite))),
    published' = published,
    publishedCiphersuite' = publishedCiphersuite,
    outcome' = 2,
    owner' = owner,
    device' = device,
    slotOwner' = slotOwner,
    ciphersuite' = ciphersuite,
    slotCiphersuite' = slotCiphersuite,
    slotKind' = slotKind,
    proofValid' = proofValid,
    capsAdvertised' = capsAdvertised,
    componentSupported' = componentSupported,
    lastResort' = lastResort,
    lastResortEntry' = lastResortEntry,
    consumed' = consumed,
    consumeCount' = consumeCount,
    publishCount' = publishCount,
    superseded' = superseded,
    privatePublished' = privatePublished,
  }

  action consume = all {
    published,
    consumeCount < 2,
    not(consumed),
    outcome' = 3,
    consumed' = true,
    consumeCount' = consumeCount + 2,
    publishCount' = publishCount,
    published' = false,
    publishedCiphersuite' = publishedCiphersuite,
    owner' = owner,
    device' = device,
    slotOwner' = slotOwner,
    ciphersuite' = ciphersuite,
    slotCiphersuite' = slotCiphersuite,
    slotKind' = slotKind,
    proofValid' = proofValid,
    capsAdvertised' = capsAdvertised,
    componentSupported' = componentSupported,
    lastResort' = lastResort,
    lastResortEntry' = lastResortEntry,
    superseded' = superseded,
    privatePublished' = privatePublished,
  }

  action rejectReuse = all {
    consumed,
    outcome' = 4,
    consumed' = consumed,
    consumeCount' = consumeCount,
    publishCount' = publishCount,
    published' = published,
    publishedCiphersuite' = publishedCiphersuite,
    owner' = owner,
    device' = device,
    slotOwner' = slotOwner,
    ciphersuite' = ciphersuite,
    slotCiphersuite' = slotCiphersuite,
    slotKind' = slotKind,
    proofValid' = proofValid,
    capsAdvertised' = capsAdvertised,
    componentSupported' = componentSupported,
    lastResort' = lastResort,
    lastResortEntry' = lastResortEntry,
    superseded' = superseded,
    privatePublished' = privatePublished,
  }

  action refreshReplacement = all {
    published,
    superseded' = true,
    published' = true,
    publishedCiphersuite' = ciphersuite,
    outcome' = 5,
    owner' = owner,
    device' = device,
    slotOwner' = slotOwner,
    ciphersuite' = ciphersuite,
    slotCiphersuite' = slotCiphersuite,
    slotKind' = slotKind,
    proofValid' = proofValid,
    capsAdvertised' = capsAdvertised,
    componentSupported' = componentSupported,
    lastResort' = lastResort,
    lastResortEntry' = lastResortEntry,
    consumed' = consumed,
    consumeCount' = consumeCount,
    publishCount' = publishCount,
    privatePublished' = privatePublished,
  }

  action acceptSuperseded = all {
    superseded,
    outcome' = 6,
    published' = published,
    publishedCiphersuite' = publishedCiphersuite,
    owner' = owner,
    device' = device,
    slotOwner' = slotOwner,
    ciphersuite' = ciphersuite,
    slotCiphersuite' = slotCiphersuite,
    slotKind' = slotKind,
    proofValid' = proofValid,
    capsAdvertised' = capsAdvertised,
    componentSupported' = componentSupported,
    lastResort' = lastResort,
    lastResortEntry' = lastResortEntry,
    consumed' = consumed,
    consumeCount' = consumeCount,
    publishCount' = publishCount,
    superseded' = superseded,
    privatePublished' = privatePublished,
  }

  action setUnsupported = all {
    not(published),
    componentSupported' = false,
    published' = published,
    publishedCiphersuite' = publishedCiphersuite,
    owner' = owner,
    device' = device,
    slotOwner' = slotOwner,
    ciphersuite' = ciphersuite,
    slotCiphersuite' = slotCiphersuite,
    slotKind' = slotKind,
    proofValid' = proofValid,
    capsAdvertised' = capsAdvertised,
    lastResort' = lastResort,
    lastResortEntry' = lastResortEntry,
    consumed' = consumed,
    consumeCount' = consumeCount,
    publishCount' = publishCount,
    superseded' = superseded,
    privatePublished' = privatePublished,
    outcome' = 0,
  }

  action setWrongOwner = all {
    not(published),
    slotOwner' = 2,
    published' = published,
    publishedCiphersuite' = publishedCiphersuite,
    owner' = owner,
    device' = device,
    ciphersuite' = ciphersuite,
    slotCiphersuite' = slotCiphersuite,
    slotKind' = slotKind,
    proofValid' = proofValid,
    capsAdvertised' = capsAdvertised,
    componentSupported' = componentSupported,
    lastResort' = lastResort,
    lastResortEntry' = lastResortEntry,
    consumed' = consumed,
    consumeCount' = consumeCount,
    publishCount' = publishCount,
    superseded' = superseded,
    privatePublished' = privatePublished,
    outcome' = 0,
  }

  action step = any {
    publishValid, rejectInvalidPublication, consume, rejectReuse,
    refreshReplacement, acceptSuperseded, setUnsupported, setWrongOwner,
  }

  val PublishedHasValidOwner = (published implies (slotOwner == owner and slotOwner == device))
  val PublishedHasProofAndCaps = (published implies (proofValid and capsAdvertised and componentSupported))
  val LastResortMarkerRule = (published implies lastResort == lastResortEntry)
  val ConsumedAtMostOnce = consumeCount <= publishCount
  val NoPrivateMaterialPublished = not(privatePublished)
  val SlotSuiteRule = (published implies publishedCiphersuite == ciphersuite)
  val AllInvariants = all {
    PublishedHasValidOwner,
    PublishedHasProofAndCaps,
    LastResortMarkerRule,
    ConsumedAtMostOnce,
    NoPrivateMaterialPublished,
    SlotSuiteRule,
  }

  run WitnessPublishPrimary = init.then(publishValid).expect(published and outcome == 1)
  run WitnessConsumeOnce = init.then(publishValid).then(consume)
    .expect(consumed and consumeCount == 1 and not(published))
  run WitnessRejectReuse = init.then(publishValid).then(consume).then(rejectReuse)
    .expect(consumeCount == 1 and outcome == 4)
  run WitnessRefresh = init.then(publishValid).then(refreshReplacement).then(acceptSuperseded)
    .expect(superseded and outcome == 6)
  run WitnessRejectWrongOwner = init.then(setWrongOwner).then(rejectInvalidPublication)
    .expect(not(published) and outcome == 2)
  run WitnessRejectMissingComponent = init.then(setUnsupported).then(rejectInvalidPublication)
    .expect(not(published) and outcome == 2)
}