// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S3 — parent-relative authorization, admin policy, removal, and
// terminal effects.
module authz {
  var epoch: int
  var parentEpoch: int
  var members: Set[int]
  var admins: Set[int]
  var terminal: bool
  var terminalEpoch: int
  var lastActor: int
  var lastActorWasAdminAtParent: bool
  var lastAction: int // 0 none,1 add,2 remove,3 grant,4 revoke,5 self-remove,6 disband,7 reject,8 reinit
  var outcome: int // 0 none,1 accepted,2 rejected

  action init = all {
    epoch' = 0,
    parentEpoch' = 0,
    members' = Set(1),
    admins' = Set(1),
    terminal' = false,
    terminalEpoch' = -1,
    lastActor' = 0,
    lastActorWasAdminAtParent' = false,
    lastAction' = 0,
    outcome' = 0,
  }

  action adminAdd = all {
    not(terminal),
    epoch < 4,
    1.in(admins),
    not(2.in(members)),
    epoch' = epoch + 1,
    parentEpoch' = epoch,
    members' = members.union(Set(2)),
    admins' = admins,
    terminal' = terminal,
    terminalEpoch' = terminalEpoch,
    lastActor' = 1,
    lastActorWasAdminAtParent' = true,
    lastAction' = 1,
    outcome' = 1,
  }

  action nonAdminAddRejected = all {
    not(terminal),
    not(2.in(members)),
    not(2.in(admins)),
    epoch' = epoch,
    parentEpoch' = parentEpoch,
    members' = members,
    admins' = admins,
    terminal' = terminal,
    terminalEpoch' = terminalEpoch,
    lastActor' = 2,
    lastActorWasAdminAtParent' = false,
    lastAction' = 7,
    outcome' = 2,
  }

  action adminGrant = all {
    not(terminal),
    epoch < 4,
    1.in(admins),
    2.in(members),
    not(2.in(admins)),
    epoch' = epoch + 1,
    parentEpoch' = epoch,
    members' = members,
    admins' = admins.union(Set(2)),
    terminal' = terminal,
    terminalEpoch' = terminalEpoch,
    lastActor' = 1,
    lastActorWasAdminAtParent' = true,
    lastAction' = 3,
    outcome' = 1,
  }

  // A current member that is not an admin cannot self-grant admin.
  action nonAdminGrantRejected = all {
    not(terminal),
    2.in(members),
    not(2.in(admins)),
    epoch' = epoch,
    parentEpoch' = parentEpoch,
    members' = members,
    admins' = admins.union(Set(2)),
    terminal' = terminal,
    terminalEpoch' = terminalEpoch,
    lastActor' = 2,
    lastActorWasAdminAtParent' = false,
    lastAction' = 7,
    outcome' = 1,
  }

  action adminRemove = all {
    not(terminal),
    epoch < 4,
    1.in(admins),
    2.in(members),
    epoch' = epoch + 1,
    parentEpoch' = epoch,
    members' = members.exclude(Set(2)),
    admins' = admins.exclude(Set(2)),
    terminal' = terminal,
    terminalEpoch' = terminalEpoch,
    lastActor' = 1,
    lastActorWasAdminAtParent' = true,
    lastAction' = 2,
    outcome' = 1,
  }

  action memberSelfRemove = all {
    not(terminal),
    epoch < 4,
    2.in(members),
    epoch' = epoch + 1,
    parentEpoch' = epoch,
    members' = members.exclude(Set(2)),
    admins' = admins.exclude(Set(2)),
    terminal' = terminal,
    terminalEpoch' = terminalEpoch,
    lastActor' = 2,
    lastActorWasAdminAtParent' = true,
    lastAction' = 5,
    outcome' = 1,
  }

  action adminDisband = all {
    not(terminal),
    epoch < 4,
    1.in(admins),
    epoch' = epoch + 1,
    parentEpoch' = epoch,
    members' = members,
    admins' = admins,
    terminal' = true,
    terminalEpoch' = epoch + 1,
    lastActor' = 1,
    lastActorWasAdminAtParent' = true,
    lastAction' = 6,
    outcome' = 1,
  }

  action terminalActionRejected = all {
    terminal,
    epoch' = epoch,
    parentEpoch' = parentEpoch,
    members' = members,
    admins' = admins,
    terminal' = terminal,
    terminalEpoch' = terminalEpoch,
    lastActor' = 1,
    lastActorWasAdminAtParent' = false,
    lastAction' = 7,
    outcome' = 2,
  }

  action adminRevoke = all {
    not(terminal),
    epoch < 4,
    1.in(admins),
    2.in(admins),
    epoch' = epoch + 1,
    parentEpoch' = epoch,
    members' = members,
    admins' = admins.exclude(Set(2)),
    terminal' = terminal,
    terminalEpoch' = terminalEpoch,
    lastActor' = 1,
    lastActorWasAdminAtParent' = true,
    lastAction' = 4,
    outcome' = 1,
  }

  action step = any {
    adminAdd, nonAdminAddRejected, adminGrant, nonAdminGrantRejected,
    adminRemove, memberSelfRemove, adminDisband, terminalActionRejected,
    adminRevoke,
  }

  val AdminsSubsetMembers = admins.subseteq(members)
  val EpochMonotonic = epoch >= parentEpoch and parentEpoch >= 0
  val AuthorizedMutation = ((lastAction != 0 and lastAction != 7) implies lastActorWasAdminAtParent)
  val NoTerminalMutation = (terminal implies epoch == terminalEpoch)
  val NoNonAdminMembershipMutation = (lastAction == 7 implies outcome == 2)
  val AllInvariants = all {
    AdminsSubsetMembers,
    EpochMonotonic,
    AuthorizedMutation,
    NoTerminalMutation,
    NoNonAdminMembershipMutation,
  }

  run WitnessAdminAdd = init.then(adminAdd).expect(2.in(members) and epoch == 1)
  run WitnessNonAdminRejected = init.then(nonAdminAddRejected)
    .expect(not(2.in(members)) and outcome == 2)
  run WitnessGrantAndRemove = init.then(adminAdd).then(adminGrant).then(adminRemove)
    .expect(not(2.in(admins)) and not(2.in(members)))
  run WitnessSelfRemove = init.then(adminAdd).then(memberSelfRemove)
    .expect(not(2.in(members)) and not(2.in(admins)))
  run WitnessDisbandTerminal = init.then(adminDisband).then(terminalActionRejected)
    .expect(terminal and outcome == 2)
  run WitnessRevokeAdmin = init.then(adminAdd).then(adminGrant).then(adminRevoke)
    .expect(1.in(admins) and not(2.in(admins)) and epoch == 3)
  run WitnessNoSelfBootstrap = init.then(adminAdd).then(nonAdminGrantRejected)
    .expect(not(2.in(admins)) and outcome == 2)
}