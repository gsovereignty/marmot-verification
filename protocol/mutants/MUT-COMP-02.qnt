// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S3 — app component negotiation, activation eligibility,
// unknown-data fail-closed behavior, and deterministic updates.
module components {
  var support1: Set[int]
  var support2: Set[int]
  var required: Set[int]
  var entries: Set[int]
  var unknownAttempted: int
  var outcome: int // 0 none,1 activated,2 rejected_unsupported,3 unknown_fail_closed,4 updated,5 duplicate_ignored
  var updatedIds: Set[int]
  var lastUpdateValue: int

  pure val registered = Set(1, 2, 3)

  action init = all {
    support1' = Set(1, 2),
    support2' = Set(1, 2),
    required' = Set(1),
    entries' = Set(1),
    unknownAttempted' = 0,
    outcome' = 0,
    updatedIds' = Set(),
    lastUpdateValue' = 0,
  }

  // Eligibility: every non-blank leaf advertises the component id.
  action activateEligible2 = all {
    not(2.in(required)),
    2.in(support1),
    2.in(support2),
    outcome' = 1,
    required' = required.union(Set(2)),
    entries' = entries.union(Set(2)),
    updatedIds' = updatedIds,
    lastUpdateValue' = lastUpdateValue,
    support1' = support1,
    support2' = support2,
    unknownAttempted' = unknownAttempted,
  }

  action rejectUnsupportedActivation3 = all {
    not(3.in(required)),
    not(3.in(support2)),
    outcome' = 2,
    required' = required,
    entries' = entries,
    updatedIds' = updatedIds,
    lastUpdateValue' = lastUpdateValue,
    support1' = support1,
    support2' = support2,
    unknownAttempted' = unknownAttempted,
  }

  // Unknown component data fails closed: no entry and no required change.
  action rejectUnknown99 = all {
    unknownAttempted < 2,
    not(99.in(required)),
    not(99.in(entries)),
    outcome' = 3,
    unknownAttempted' = unknownAttempted + 1,
    required' = required.union(Set(99)),
    entries' = entries.union(Set(99)),
    updatedIds' = updatedIds,
    lastUpdateValue' = lastUpdateValue,
    support1' = support1,
    support2' = support2,
  }

  action updateExisting1 = all {
    1.in(required),
    outcome' = 4,
    updatedIds' = updatedIds.union(Set(1)),
    lastUpdateValue' = 10,
    entries' = entries,
    required' = required,
    support1' = support1,
    support2' = support2,
    unknownAttempted' = unknownAttempted,
  }

  action updateExisting2 = all {
    2.in(required),
    outcome' = 4,
    updatedIds' = updatedIds.union(Set(2)),
    lastUpdateValue' = 20,
    entries' = entries,
    required' = required,
    support1' = support1,
    support2' = support2,
    unknownAttempted' = unknownAttempted,
  }

  action duplicateUpdate = all {
    1.in(updatedIds),
    outcome' = 5,
    updatedIds' = updatedIds,
    lastUpdateValue' = lastUpdateValue,
    entries' = entries,
    required' = required,
    support1' = support1,
    support2' = support2,
    unknownAttempted' = unknownAttempted,
  }

  action dropUnusedSupportFromMember = all {
    not(2.in(required)),
    support2' = support2.exclude(Set(2)),
    outcome' = 0,
    support1' = support1,
    required' = required,
    entries' = entries,
    updatedIds' = updatedIds,
    lastUpdateValue' = lastUpdateValue,
    unknownAttempted' = unknownAttempted,
  }

  action step = any {
    activateEligible2, rejectUnsupportedActivation3, rejectUnknown99,
    updateExisting1, updateExisting2, duplicateUpdate, dropUnusedSupportFromMember,
  }

  val RequiredSupportedByAll = required.subseteq(support1) and required.subseteq(support2)
  val DataEntriesOnlyRequired = entries.subseteq(required)
  val RegisteredOnly = required.subseteq(registered) and entries.subseteq(registered)
  val UnknownNeverActivated = not(99.in(required)) and not(99.in(entries))
  val ActivationDoesNotBorrowSupport = required.subseteq(support1) and required.subseteq(support2)
  val AllInvariants = all {
    RequiredSupportedByAll,
    DataEntriesOnlyRequired,
    RegisteredOnly,
    UnknownNeverActivated,
    ActivationDoesNotBorrowSupport,
  }

  run WitnessActivate = init.then(activateEligible2).expect(2.in(required) and 2.in(entries))
  run WitnessDropSupport = init.then(dropUnusedSupportFromMember).expect(not(2.in(support2)))
  run WitnessRejectUnsupported = init.then(dropUnusedSupportFromMember).then(rejectUnsupportedActivation3)
    .expect(not(3.in(required)) and outcome == 2)
  run WitnessUnknownFailClosed = init.then(rejectUnknown99)
    .expect(not(99.in(required)) and not(99.in(entries)) and outcome == 3)
  run WitnessUpdateDeterministic = init.then(activateEligible2).then(updateExisting1).then(updateExisting2)
    .expect(updatedIds == Set(1, 2))
  run WitnessDuplicateIgnored = init.then(updateExisting1).then(duplicateUpdate)
    .expect(outcome == 5 and updatedIds == Set(1))
}