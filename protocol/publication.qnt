// Marmot S1 — publication, restart, effective outputs, founding and Welcome delivery.
// Authoritative model for claims C-PUB-* and C-WELCOME-*.
// All actions use only symbols declared in contracts/*.
module publication {
  // Phase 3 publish-lifecycle and group-messaging event-slice types.
  type ApplyInput = {
    locally_generated: bool,
    is_commit: bool,
    empty_obligation: bool,
    publish_confirmed: bool
  }
  type ApplyEvent = {
    input: ApplyInput,
    applied: bool,
    canonical_before: int,
    canonical_after: int
  }
  type AckInput = {
    acknowledged_accepts: int,
    stricter_rule: bool,
    stricter_satisfied: bool,
    queued_or_sent_only: bool
  }
  type AckEvent = { input: AckInput, success: bool }
  type FanoutInput = {
    acknowledged: bool,
    outstanding_targets: int,
    applied_already: bool
  }
  type FanoutEvent = {
    input: FanoutInput,
    lifecycle_after: int,
    applied_state_after: bool,
    reopened_pending: bool,
    restaged_commit: bool
  }
  type CreationInput = {
    one_member_creation: bool,
    outbound_bytes: int,
    recipient_scope: int
  }
  type CreationEvent = {
    input: CreationInput,
    obligation_satisfied: bool,
    canonical_epoch_after: int,
    group_message_bytes_published: bool
  }
  type ReinviteInput = {
    welcome_delivery_failed: bool,
    new_add_commit: bool,
    fresh_keypackage: bool,
    canonical_epoch: int,
    reuses_consumed_material: bool
  }
  type ReinviteEvent = {
    input: ReinviteInput,
    permitted: bool,
    consumed_material_restored: bool
  }
  type CommitAuthInput = {
    is_admin: bool,
    owning_rule_authorizes: bool,
    shapes: Set[str],
    self_update_only_own_leaf: bool,
    self_remove_valid_pending_by_ref: bool,
    account_devices_required: bool,
    same_account_shape_ok: bool,
    reinit_inline: bool,
    reinit_alone_in_commit: bool,
    reinit_in_commit: bool
  }
  type CommitAuthEvent = {
    input: CommitAuthInput,
    allowed: bool,
    reinit_valid: bool
  }
  type StandaloneInput = { proposal_kind: str }
  type StandaloneEvent = { input: StandaloneInput, allowed: bool }
  type RaceInput = {
    transport_preferred_branch: int,
    policy_preferred_branch: int,
    digest_preferred_branch: int,
    same_committer: bool
  }
  type RaceEvent = {
    input: RaceInput,
    winner: int,
    chosen_by_transport: bool,
    used_digest_order: bool
  }
  type PState = {
    canonical_epoch: int,
    apply_events: List[ApplyEvent],
    ack_events: List[AckEvent],
    fanout_events: List[FanoutEvent],
    creation_events: List[CreationEvent],
    reinvite_events: List[ReinviteEvent],
    commit_events: List[CommitAuthEvent],
    standalone_events: List[StandaloneEvent],
    race_events: List[RaceEvent]
  }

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

  // ---- Phase 3 publish-lifecycle and group-messaging event-sourced slice ----
  var s: PState

  pure val PInit: PState = {
    canonical_epoch: 0,
    apply_events: List(),
    ack_events: List(),
    fanout_events: List(),
    creation_events: List(),
    reinvite_events: List(),
    commit_events: List(),
    standalone_events: List(),
    race_events: List()
  }

  pure def applyAllowed(x: ApplyInput): bool =
    (not(x.locally_generated)) or x.empty_obligation or x.publish_confirmed

  pure def ackRuleOk(x: AckInput): bool =
    x.acknowledged_accepts >= 1 and
    (not(x.stricter_rule) or x.stricter_satisfied)

  pure def fanoutLifecycle(x: FanoutInput): int =
    if (x.acknowledged) 0 else 1

  pure def fanoutReopened(x: FanoutInput): bool = false
  pure def fanoutRestaged(x: FanoutInput): bool = false

  pure def creationSatisfied(x: CreationInput): bool =
    x.one_member_creation and x.outbound_bytes == 0 and x.recipient_scope == 0

  pure def reinviteAllowed(x: ReinviteInput): bool =
    x.welcome_delivery_failed and x.new_add_commit and x.fresh_keypackage and
    x.canonical_epoch >= 1 and not(x.reuses_consumed_material)

  pure def reinitShapeOk(x: CommitAuthInput): bool =
    if (x.shapes.contains("reinit"))
      x.is_admin and x.reinit_in_commit and x.reinit_inline and
        x.reinit_alone_in_commit and x.shapes.size() == 1
    else true

  pure def nonAdminShapeOk(x: CommitAuthInput): bool =
    x.shapes.size() == 1 and
    not(x.shapes.contains("reinit")) and
    not(x.shapes.contains("other")) and (
      (x.shapes.contains("self_update") and x.self_update_only_own_leaf) or
      (x.shapes.contains("self_remove") and x.self_remove_valid_pending_by_ref) or
      (x.shapes.contains("same_account") and x.account_devices_required and
        x.same_account_shape_ok)
    )

  pure def commitAllowed(x: CommitAuthInput): bool =
    if (x.is_admin)
      x.owning_rule_authorizes and reinitShapeOk(x)
    else nonAdminShapeOk(x)

  pure def standaloneAllowed(x: StandaloneInput): bool =
    x.proposal_kind == "self_remove"

  pure def raceWinner(x: RaceInput): int =
    if (x.same_committer) x.digest_preferred_branch else x.policy_preferred_branch

  pure val ApplyChoices: List[ApplyInput] = List(
    { locally_generated: true, is_commit: true, empty_obligation: false, publish_confirmed: true },
    { locally_generated: true, is_commit: true, empty_obligation: false, publish_confirmed: false },
    { locally_generated: true, is_commit: false, empty_obligation: true, publish_confirmed: false },
    { locally_generated: false, is_commit: false, empty_obligation: false, publish_confirmed: false }
  )

  pure val AckChoices: List[AckInput] = List(
    { acknowledged_accepts: 1, stricter_rule: false, stricter_satisfied: false, queued_or_sent_only: false },
    { acknowledged_accepts: 0, stricter_rule: false, stricter_satisfied: false, queued_or_sent_only: true },
    { acknowledged_accepts: 1, stricter_rule: true, stricter_satisfied: false, queued_or_sent_only: false },
    { acknowledged_accepts: 1, stricter_rule: true, stricter_satisfied: true, queued_or_sent_only: false }
  )

  pure val FanoutChoices: List[FanoutInput] = List(
    { acknowledged: true, outstanding_targets: 2, applied_already: false },
    { acknowledged: true, outstanding_targets: 3, applied_already: true },
    { acknowledged: false, outstanding_targets: 1, applied_already: false },
    { acknowledged: true, outstanding_targets: 0, applied_already: false }
  )

  pure val CreationChoices: List[CreationInput] = List(
    { one_member_creation: true, outbound_bytes: 0, recipient_scope: 0 },
    { one_member_creation: false, outbound_bytes: 0, recipient_scope: 0 },
    { one_member_creation: true, outbound_bytes: 1, recipient_scope: 1 }
  )

  pure val ReinviteChoices: List[ReinviteInput] = List(
    { welcome_delivery_failed: true, new_add_commit: true, fresh_keypackage: true, canonical_epoch: 1, reuses_consumed_material: false },
    { welcome_delivery_failed: true, new_add_commit: true, fresh_keypackage: false, canonical_epoch: 1, reuses_consumed_material: false },
    { welcome_delivery_failed: true, new_add_commit: true, fresh_keypackage: true, canonical_epoch: 1, reuses_consumed_material: true },
    { welcome_delivery_failed: true, new_add_commit: false, fresh_keypackage: true, canonical_epoch: 1, reuses_consumed_material: false },
    { welcome_delivery_failed: false, new_add_commit: true, fresh_keypackage: true, canonical_epoch: 1, reuses_consumed_material: false },
    { welcome_delivery_failed: true, new_add_commit: true, fresh_keypackage: true, canonical_epoch: 5, reuses_consumed_material: false }
  )

  pure val CommitAuthChoices: List[CommitAuthInput] = List(
    { is_admin: true, owning_rule_authorizes: true, shapes: Set("add"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: false, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: true, owning_rule_authorizes: false, shapes: Set("add"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: false, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: true, owning_rule_authorizes: true, shapes: Set("reinit"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: false, reinit_inline: true, reinit_alone_in_commit: true, reinit_in_commit: true },
    { is_admin: true, owning_rule_authorizes: true, shapes: Set("reinit", "add"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: false, reinit_inline: true, reinit_alone_in_commit: false, reinit_in_commit: true },
    { is_admin: true, owning_rule_authorizes: true, shapes: Set("reinit"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: false, reinit_inline: false, reinit_alone_in_commit: true, reinit_in_commit: true },
    { is_admin: false, owning_rule_authorizes: false, shapes: Set("self_update"), self_update_only_own_leaf: true, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: false, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: false, owning_rule_authorizes: false, shapes: Set("self_update"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: false, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: false, owning_rule_authorizes: false, shapes: Set("self_remove"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: true, account_devices_required: false, same_account_shape_ok: false, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: false, owning_rule_authorizes: false, shapes: Set("self_remove"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: false, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: false, owning_rule_authorizes: false, shapes: Set("same_account"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: true, same_account_shape_ok: true, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: false, owning_rule_authorizes: false, shapes: Set("same_account"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: true, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: false, owning_rule_authorizes: false, shapes: Set("same_account"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: true, same_account_shape_ok: false, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: false, owning_rule_authorizes: false, shapes: Set("self_update", "self_remove"), self_update_only_own_leaf: true, self_remove_valid_pending_by_ref: true, account_devices_required: false, same_account_shape_ok: false, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: false, owning_rule_authorizes: false, shapes: Set("self_update", "other"), self_update_only_own_leaf: true, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: false, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: false, owning_rule_authorizes: false, shapes: Set("other"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: false, reinit_inline: false, reinit_alone_in_commit: false, reinit_in_commit: false },
    { is_admin: false, owning_rule_authorizes: false, shapes: Set("reinit"), self_update_only_own_leaf: false, self_remove_valid_pending_by_ref: false, account_devices_required: false, same_account_shape_ok: false, reinit_inline: true, reinit_alone_in_commit: true, reinit_in_commit: true }
  )

  pure val StandaloneChoices: List[StandaloneInput] = List(
    { proposal_kind: "self_remove" },
    { proposal_kind: "reinit" },
    { proposal_kind: "admin_gated_request" },
    { proposal_kind: "other" }
  )

  pure val RaceChoices: List[RaceInput] = List(
    { transport_preferred_branch: 2, policy_preferred_branch: 1, digest_preferred_branch: 2, same_committer: false },
    { transport_preferred_branch: 1, policy_preferred_branch: 1, digest_preferred_branch: 1, same_committer: false },
    { transport_preferred_branch: 2, policy_preferred_branch: 1, digest_preferred_branch: 1, same_committer: true },
    { transport_preferred_branch: 1, policy_preferred_branch: 1, digest_preferred_branch: 2, same_committer: true }
  )

  action stutLegacy = all {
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
    welcomeLog' = welcomeLog
  }

  action attemptApply(x: ApplyInput): bool = {
    val before = s.canonical_epoch
    val allowed = applyAllowed(x)
    val after = if (allowed) before + 1 else before
    val ev: ApplyEvent = {
      input: x, applied: allowed, canonical_before: before, canonical_after: after
    }
    val withEpoch = s.with("canonical_epoch", after)
    val nextState = withEpoch.with("apply_events", s.apply_events.append(ev))
    all { stutLegacy, s' = nextState }
  }

  action attemptAck(x: AckInput): bool = {
    val ev: AckEvent = { input: x, success: ackRuleOk(x) }
    all { stutLegacy, s' = s.with("ack_events", s.ack_events.append(ev)) }
  }

  action attemptFanout(x: FanoutInput): bool = {
    val ev: FanoutEvent = {
      input: x,
      lifecycle_after: fanoutLifecycle(x),
      applied_state_after: x.applied_already,
      reopened_pending: fanoutReopened(x),
      restaged_commit: fanoutRestaged(x)
    }
    all { stutLegacy, s' = s.with("fanout_events", s.fanout_events.append(ev)) }
  }

  action attemptCreation(x: CreationInput): bool = {
    val satisfied = creationSatisfied(x)
    val ev: CreationEvent = {
      input: x,
      obligation_satisfied: satisfied,
      canonical_epoch_after: if (x.one_member_creation and satisfied) 0 else 1,
      group_message_bytes_published: false
    }
    all { stutLegacy, s' = s.with("creation_events", s.creation_events.append(ev)) }
  }

  action attemptReinvite(x: ReinviteInput): bool = {
    val ev: ReinviteEvent = {
      input: x,
      permitted: reinviteAllowed(x),
      consumed_material_restored: false
    }
    all { stutLegacy, s' = s.with("reinvite_events", s.reinvite_events.append(ev)) }
  }

  action attemptCommitAuth(x: CommitAuthInput): bool = {
    val ev: CommitAuthEvent = {
      input: x,
      allowed: commitAllowed(x),
      reinit_valid: reinitShapeOk(x)
    }
    all { stutLegacy, s' = s.with("commit_events", s.commit_events.append(ev)) }
  }

  action attemptStandalone(x: StandaloneInput): bool = {
    val ev: StandaloneEvent = { input: x, allowed: standaloneAllowed(x) }
    all { stutLegacy, s' = s.with("standalone_events", s.standalone_events.append(ev)) }
  }

  action attemptRace(x: RaceInput): bool = {
    val ev: RaceEvent = {
      input: x,
      winner: raceWinner(x),
      chosen_by_transport: false,
      used_digest_order: x.same_committer
    }
    all { stutLegacy, s' = s.with("race_events", s.race_events.append(ev)) }
  }

  action randomApply = {
    nondet idx = ApplyChoices.indices().oneOf()
    attemptApply(ApplyChoices.nth(idx))
  }
  action randomAck = {
    nondet idx = AckChoices.indices().oneOf()
    attemptAck(AckChoices.nth(idx))
  }
  action randomFanout = {
    nondet idx = FanoutChoices.indices().oneOf()
    attemptFanout(FanoutChoices.nth(idx))
  }
  action randomCreation = {
    nondet idx = CreationChoices.indices().oneOf()
    attemptCreation(CreationChoices.nth(idx))
  }
  action randomReinvite = {
    nondet idx = ReinviteChoices.indices().oneOf()
    attemptReinvite(ReinviteChoices.nth(idx))
  }
  action randomCommitAuth = {
    nondet idx = CommitAuthChoices.indices().oneOf()
    attemptCommitAuth(CommitAuthChoices.nth(idx))
  }
  action randomStandalone = {
    nondet idx = StandaloneChoices.indices().oneOf()
    attemptStandalone(StandaloneChoices.nth(idx))
  }
  action randomRace = {
    nondet idx = RaceChoices.indices().oneOf()
    attemptRace(RaceChoices.nth(idx))
  }

  action init = all {
    s' = PInit,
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
    s' = s,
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
    s' = s,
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
    s' = s,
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
    s' = s,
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
    s' = s,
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
    s' = s,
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
    s' = s,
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
    s' = s,
    lifecycle == 0,
    effectPending != 0,
    effectPending.in(appliedCommits),
    exposedEpoch' = canonicalEpoch,
    exposedCommit' = canonicalCommit,
    effectLog' = effectLog.append(effectPending),
    effectPending' = 0,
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
    s' = s,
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
    s' = s,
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
    s' = s,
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
    s' = s,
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
    randomApply,
    randomAck,
    randomFanout,
    randomCreation,
    randomReinvite,
    randomCommitAuth,
    randomStandalone,
    randomRace,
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
