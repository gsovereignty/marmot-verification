------------------------------ MODULE publication ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Int;
  *)
  lifecycle

VARIABLE
  (*
    @type: Int;
  *)
  canonicalEpoch

VARIABLE
  (*
    @type: Int;
  *)
  canonicalCommit

VARIABLE
  (*
    @type: Int;
  *)
  pendingCommit

VARIABLE
  (*
    @type: Int;
  *)
  pendingEpoch

VARIABLE
  (*
    @type: Int;
  *)
  pendingKind

VARIABLE
  (*
    @type: Bool;
  *)
  pendingAcked

VARIABLE
  (*
    @type: Bool;
  *)
  attemptPossible

VARIABLE
  (*
    @type: Set(Int);
  *)
  attemptedCommits

VARIABLE
  (*
    @type: Set(Int);
  *)
  confirmedCommits

VARIABLE
  (*
    @type: Set(Int);
  *)
  appliedCommits

VARIABLE
  (*
    @type: Int;
  *)
  exposedEpoch

VARIABLE
  (*
    @type: Int;
  *)
  exposedCommit

VARIABLE
  (*
    @type: Int;
  *)
  effectPending

VARIABLE
  (*
    @type: Seq(Int);
  *)
  effectLog

VARIABLE
  (*
    @type: Set(Int);
  *)
  welcomePending

VARIABLE
  (*
    @type: Set(Int);
  *)
  welcomeDelivered

VARIABLE
  (*
    @type: Seq(Int);
  *)
  welcomeLog

(*
  @type: (() => Int);
*)
maxEpoch == 3

(*
  @type: (() => Set(a));
*)
emptyInts == {}

(*
  @type: (() => Seq({ proposal_kind: Str }));
*)
StandaloneChoices ==
  <<
    [proposal_kind |-> "self_remove"], [proposal_kind |-> "reinit"], [proposal_kind |->
        "admin_gated_request"], [proposal_kind |-> "other"]
  >>

(*
  @type: (() => Seq({ digest_preferred_branch: Int, policy_preferred_branch: Int, same_committer: Bool, transport_preferred_branch: Int }));
*)
RaceChoices ==
  <<
    [transport_preferred_branch |-> 2,
      policy_preferred_branch |-> 1,
      digest_preferred_branch |-> 2,
      same_committer |-> FALSE], [transport_preferred_branch |-> 1,
      policy_preferred_branch |-> 1,
      digest_preferred_branch |-> 1,
      same_committer |-> FALSE], [transport_preferred_branch |-> 2,
      policy_preferred_branch |-> 1,
      digest_preferred_branch |-> 1,
      same_committer |-> TRUE], [transport_preferred_branch |-> 1,
      policy_preferred_branch |-> 1,
      digest_preferred_branch |-> 2,
      same_committer |-> TRUE]
  >>

(*
  @type: (({ empty_obligation: Bool, is_commit: Bool, locally_generated: Bool, publish_confirmed: Bool }) => Bool);
*)
applyAllowed(x_199) ==
  (~(x_199["locally_generated"]) \/ x_199["empty_obligation"])
    \/ x_199["publish_confirmed"]

(*
  @type: (({ acknowledged_accepts: Int, queued_or_sent_only: Bool, stricter_rule: Bool, stricter_satisfied: Bool }) => Bool);
*)
ackRuleOk(x_218) ==
  x_218["acknowledged_accepts"] >= 1
    /\ (~(x_218["stricter_rule"]) \/ x_218["stricter_satisfied"])

(*
  @type: (({ acknowledged: Bool, applied_already: Bool, outstanding_targets: Int }) => Int);
*)
fanoutLifecycle(x_229) == IF x_229["acknowledged"] THEN 0 ELSE 1

(*
  @type: (({ acknowledged: Bool, applied_already: Bool, outstanding_targets: Int }) => Bool);
*)
fanoutReopened(x_235) == FALSE

(*
  @type: (({ acknowledged: Bool, applied_already: Bool, outstanding_targets: Int }) => Bool);
*)
fanoutRestaged(x_241) == FALSE

(*
  @type: (({ one_member_creation: Bool, outbound_bytes: Int, recipient_scope: Int }) => Bool);
*)
creationSatisfied(x_261) ==
  (x_261["one_member_creation"] /\ x_261["outbound_bytes"] = 0)
    /\ x_261["recipient_scope"] = 0

(*
  @type: (({ canonical_epoch: Int, fresh_keypackage: Bool, new_add_commit: Bool, reuses_consumed_material: Bool, welcome_delivery_failed: Bool }) => Bool);
*)
reinviteAllowed(x_288) ==
  (((x_288["welcome_delivery_failed"] /\ x_288["new_add_commit"])
        /\ x_288["fresh_keypackage"])
      /\ x_288["canonical_epoch"] >= 1)
    /\ ~(x_288["reuses_consumed_material"])

(*
  @type: (({ account_devices_required: Bool, is_admin: Bool, owning_rule_authorizes: Bool, reinit_alone_in_commit: Bool, reinit_in_commit: Bool, reinit_inline: Bool, same_account_shape_ok: Bool, self_remove_valid_pending_by_ref: Bool, self_update_only_own_leaf: Bool, shapes: Set(Str) }) => Bool);
*)
reinitShapeOk(x_322) ==
  IF "reinit" \in x_322["shapes"]
  THEN (((x_322["is_admin"] /\ x_322["reinit_in_commit"])
        /\ x_322["reinit_inline"])
      /\ x_322["reinit_alone_in_commit"])
    /\ Cardinality(x_322["shapes"]) = 1
  ELSE TRUE

(*
  @type: (({ account_devices_required: Bool, is_admin: Bool, owning_rule_authorizes: Bool, reinit_alone_in_commit: Bool, reinit_in_commit: Bool, reinit_inline: Bool, same_account_shape_ok: Bool, self_remove_valid_pending_by_ref: Bool, self_update_only_own_leaf: Bool, shapes: Set(Str) }) => Bool);
*)
nonAdminShapeOk(x_381) ==
  ((Cardinality(x_381["shapes"]) = 1 /\ ~("reinit" \in x_381["shapes"]))
      /\ ~("other" \in x_381["shapes"]))
    /\ ((("self_update" \in x_381["shapes"]
          /\ x_381["self_update_only_own_leaf"])
        \/ ("self_remove" \in x_381["shapes"]
          /\ x_381["self_remove_valid_pending_by_ref"]))
      \/ (("same_account" \in x_381["shapes"]
          /\ x_381["account_devices_required"])
        /\ x_381["same_account_shape_ok"]))

(*
  @type: (({ proposal_kind: Str }) => Bool);
*)
standaloneAllowed(x_408) == x_408["proposal_kind"] = "self_remove"

(*
  @type: (({ digest_preferred_branch: Int, policy_preferred_branch: Int, same_committer: Bool, transport_preferred_branch: Int }) => Int);
*)
raceWinner(x_423) ==
  IF x_423["same_committer"]
  THEN x_423["digest_preferred_branch"]
  ELSE x_423["policy_preferred_branch"]

(*
  @type: (() => Seq({ empty_obligation: Bool, is_commit: Bool, locally_generated: Bool, publish_confirmed: Bool }));
*)
ApplyChoices ==
  <<
    [locally_generated |-> TRUE,
      is_commit |-> TRUE,
      empty_obligation |-> FALSE,
      publish_confirmed |-> TRUE], [locally_generated |-> TRUE,
      is_commit |-> TRUE,
      empty_obligation |-> FALSE,
      publish_confirmed |-> FALSE], [locally_generated |-> TRUE,
      is_commit |-> FALSE,
      empty_obligation |-> TRUE,
      publish_confirmed |-> FALSE], [locally_generated |-> FALSE,
      is_commit |-> FALSE,
      empty_obligation |-> FALSE,
      publish_confirmed |-> FALSE]
  >>

(*
  @type: (() => Seq({ acknowledged_accepts: Int, queued_or_sent_only: Bool, stricter_rule: Bool, stricter_satisfied: Bool }));
*)
AckChoices ==
  <<
    [acknowledged_accepts |-> 1,
      stricter_rule |-> FALSE,
      stricter_satisfied |-> FALSE,
      queued_or_sent_only |-> FALSE], [acknowledged_accepts |-> 0,
      stricter_rule |-> FALSE,
      stricter_satisfied |-> FALSE,
      queued_or_sent_only |-> TRUE], [acknowledged_accepts |-> 1,
      stricter_rule |-> TRUE,
      stricter_satisfied |-> FALSE,
      queued_or_sent_only |-> FALSE], [acknowledged_accepts |-> 1,
      stricter_rule |-> TRUE,
      stricter_satisfied |-> TRUE,
      queued_or_sent_only |-> FALSE]
  >>

(*
  @type: (() => Seq({ acknowledged: Bool, applied_already: Bool, outstanding_targets: Int }));
*)
FanoutChoices ==
  <<
    [acknowledged |-> TRUE,
      outstanding_targets |-> 2,
      applied_already |-> FALSE], [acknowledged |-> TRUE,
      outstanding_targets |-> 3,
      applied_already |-> TRUE], [acknowledged |-> FALSE,
      outstanding_targets |-> 1,
      applied_already |-> FALSE], [acknowledged |-> TRUE,
      outstanding_targets |-> 0,
      applied_already |-> FALSE]
  >>

(*
  @type: (() => Seq({ one_member_creation: Bool, outbound_bytes: Int, recipient_scope: Int }));
*)
CreationChoices ==
  <<
    [one_member_creation |-> TRUE, outbound_bytes |-> 0, recipient_scope |-> 0],
    [one_member_creation |-> FALSE, outbound_bytes |-> 0, recipient_scope |-> 0],
    [one_member_creation |-> TRUE, outbound_bytes |-> 1, recipient_scope |-> 1]
  >>

(*
  @type: (() => Seq({ canonical_epoch: Int, fresh_keypackage: Bool, new_add_commit: Bool, reuses_consumed_material: Bool, welcome_delivery_failed: Bool }));
*)
ReinviteChoices ==
  <<
    [welcome_delivery_failed |-> TRUE,
      new_add_commit |-> TRUE,
      fresh_keypackage |-> TRUE,
      canonical_epoch |-> 1,
      reuses_consumed_material |-> FALSE], [welcome_delivery_failed |-> TRUE,
      new_add_commit |-> TRUE,
      fresh_keypackage |-> FALSE,
      canonical_epoch |-> 1,
      reuses_consumed_material |-> FALSE], [welcome_delivery_failed |-> TRUE,
      new_add_commit |-> TRUE,
      fresh_keypackage |-> TRUE,
      canonical_epoch |-> 1,
      reuses_consumed_material |-> TRUE], [welcome_delivery_failed |-> TRUE,
      new_add_commit |-> FALSE,
      fresh_keypackage |-> TRUE,
      canonical_epoch |-> 1,
      reuses_consumed_material |-> FALSE], [welcome_delivery_failed |-> FALSE,
      new_add_commit |-> TRUE,
      fresh_keypackage |-> TRUE,
      canonical_epoch |-> 1,
      reuses_consumed_material |-> FALSE], [welcome_delivery_failed |-> TRUE,
      new_add_commit |-> TRUE,
      fresh_keypackage |-> TRUE,
      canonical_epoch |-> 5,
      reuses_consumed_material |-> FALSE]
  >>

(*
  @type: (() => Seq({ account_devices_required: Bool, is_admin: Bool, owning_rule_authorizes: Bool, reinit_alone_in_commit: Bool, reinit_in_commit: Bool, reinit_inline: Bool, same_account_shape_ok: Bool, self_remove_valid_pending_by_ref: Bool, self_update_only_own_leaf: Bool, shapes: Set(Str) }));
*)
CommitAuthChoices ==
  <<
    [is_admin |-> TRUE,
      owning_rule_authorizes |-> TRUE,
      shapes |-> {"add"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> TRUE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> {"add"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> TRUE,
      owning_rule_authorizes |-> TRUE,
      shapes |-> {"reinit"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> TRUE,
      reinit_alone_in_commit |-> TRUE,
      reinit_in_commit |-> TRUE], [is_admin |-> TRUE,
      owning_rule_authorizes |-> TRUE,
      shapes |-> { "reinit", "add" },
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> TRUE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> TRUE], [is_admin |-> TRUE,
      owning_rule_authorizes |-> TRUE,
      shapes |-> {"reinit"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> TRUE,
      reinit_in_commit |-> TRUE], [is_admin |-> FALSE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> {"self_update"},
      self_update_only_own_leaf |-> TRUE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> FALSE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> {"self_update"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> FALSE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> {"self_remove"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> TRUE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> FALSE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> {"self_remove"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> FALSE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> {"same_account"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> TRUE,
      same_account_shape_ok |-> TRUE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> FALSE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> {"same_account"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> TRUE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> FALSE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> {"same_account"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> TRUE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> FALSE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> { "self_update", "self_remove" },
      self_update_only_own_leaf |-> TRUE,
      self_remove_valid_pending_by_ref |-> TRUE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> FALSE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> { "self_update", "other" },
      self_update_only_own_leaf |-> TRUE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> FALSE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> {"other"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> FALSE,
      reinit_alone_in_commit |-> FALSE,
      reinit_in_commit |-> FALSE], [is_admin |-> FALSE,
      owning_rule_authorizes |-> FALSE,
      shapes |-> {"reinit"},
      self_update_only_own_leaf |-> FALSE,
      self_remove_valid_pending_by_ref |-> FALSE,
      account_devices_required |-> FALSE,
      same_account_shape_ok |-> FALSE,
      reinit_inline |-> TRUE,
      reinit_alone_in_commit |-> TRUE,
      reinit_in_commit |-> TRUE]
  >>

VARIABLE
  (*
    @type: { ack_events: Seq({ input: { acknowledged_accepts: Int, queued_or_sent_only: Bool, stricter_rule: Bool, stricter_satisfied: Bool }, success: Bool }), apply_events: Seq({ applied: Bool, canonical_after: Int, canonical_before: Int, input: { empty_obligation: Bool, is_commit: Bool, locally_generated: Bool, publish_confirmed: Bool } }), canonical_epoch: Int, commit_events: Seq({ allowed: Bool, input: { account_devices_required: Bool, is_admin: Bool, owning_rule_authorizes: Bool, reinit_alone_in_commit: Bool, reinit_in_commit: Bool, reinit_inline: Bool, same_account_shape_ok: Bool, self_remove_valid_pending_by_ref: Bool, self_update_only_own_leaf: Bool, shapes: Set(Str) }, reinit_valid: Bool }), creation_events: Seq({ canonical_epoch_after: Int, group_message_bytes_published: Bool, input: { one_member_creation: Bool, outbound_bytes: Int, recipient_scope: Int }, obligation_satisfied: Bool }), fanout_events: Seq({ applied_state_after: Bool, input: { acknowledged: Bool, applied_already: Bool, outstanding_targets: Int }, lifecycle_after: Int, reopened_pending: Bool, restaged_commit: Bool }), race_events: Seq({ chosen_by_transport: Bool, input: { digest_preferred_branch: Int, policy_preferred_branch: Int, same_committer: Bool, transport_preferred_branch: Int }, used_digest_order: Bool, winner: Int }), reinvite_events: Seq({ consumed_material_restored: Bool, input: { canonical_epoch: Int, fresh_keypackage: Bool, new_add_commit: Bool, reuses_consumed_material: Bool, welcome_delivery_failed: Bool }, permitted: Bool }), standalone_events: Seq({ allowed: Bool, input: { proposal_kind: Str } }) };
  *)
  s

(*
  @type: (() => { ack_events: Seq({ input: { acknowledged_accepts: Int, queued_or_sent_only: Bool, stricter_rule: Bool, stricter_satisfied: Bool }, success: Bool }), apply_events: Seq({ applied: Bool, canonical_after: Int, canonical_before: Int, input: { empty_obligation: Bool, is_commit: Bool, locally_generated: Bool, publish_confirmed: Bool } }), canonical_epoch: Int, commit_events: Seq({ allowed: Bool, input: { account_devices_required: Bool, is_admin: Bool, owning_rule_authorizes: Bool, reinit_alone_in_commit: Bool, reinit_in_commit: Bool, reinit_inline: Bool, same_account_shape_ok: Bool, self_remove_valid_pending_by_ref: Bool, self_update_only_own_leaf: Bool, shapes: Set(Str) }, reinit_valid: Bool }), creation_events: Seq({ canonical_epoch_after: Int, group_message_bytes_published: Bool, input: { one_member_creation: Bool, outbound_bytes: Int, recipient_scope: Int }, obligation_satisfied: Bool }), fanout_events: Seq({ applied_state_after: Bool, input: { acknowledged: Bool, applied_already: Bool, outstanding_targets: Int }, lifecycle_after: Int, reopened_pending: Bool, restaged_commit: Bool }), race_events: Seq({ chosen_by_transport: Bool, input: { digest_preferred_branch: Int, policy_preferred_branch: Int, same_committer: Bool, transport_preferred_branch: Int }, used_digest_order: Bool, winner: Int }), reinvite_events: Seq({ consumed_material_restored: Bool, input: { canonical_epoch: Int, fresh_keypackage: Bool, new_add_commit: Bool, reuses_consumed_material: Bool, welcome_delivery_failed: Bool }, permitted: Bool }), standalone_events: Seq({ allowed: Bool, input: { proposal_kind: Str } }) });
*)
PInit ==
  [canonical_epoch |-> 0,
    apply_events |-> <<>>,
    ack_events |-> <<>>,
    fanout_events |-> <<>>,
    creation_events |-> <<>>,
    reinvite_events |-> <<>>,
    commit_events |-> <<>>,
    standalone_events |-> <<>>,
    race_events |-> <<>>]

(*
  @type: (() => Bool);
*)
stutLegacy ==
  lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
PublishBeforeApply == appliedCommits \subseteq confirmedCommits

(*
  @type: (() => Bool);
*)
NoUnconfirmedCanonical ==
  canonicalEpoch = 0
    \/ (canonicalCommit \in appliedCommits
      /\ canonicalCommit \in confirmedCommits)

(*
  @type: (() => Bool);
*)
PendingNotCanonical ==
  lifecycle = 1
    => (pendingCommit /= -1 /\ ~(pendingCommit \in appliedCommits))
      /\ pendingEpoch > canonicalEpoch

(*
  @type: (() => Bool);
*)
MergeStateShape ==
  lifecycle = 2
    => ((pendingCommit /= -1 /\ pendingAcked)
        /\ pendingCommit \in confirmedCommits)
      /\ pendingEpoch > canonicalEpoch

(*
  @type: (() => Bool);
*)
AttemptedObligationsResolved ==
  \A c_2488 \in attemptedCommits:
    c_2488 \in appliedCommits \/ c_2488 = pendingCommit

(*
  @type: (() => Bool);
*)
UncertainObligationPreserved ==
  lifecycle = 1 /\ attemptPossible
    => (pendingCommit /= -1 /\ pendingCommit \in attemptedCommits)
      /\ pendingEpoch > canonicalEpoch

(*
  @type: (() => Bool);
*)
AppliedEffectsAccounted ==
  \A c_2528 \in appliedCommits:
    effectPending = c_2528
      \/ c_2528
        \in (LET (*
          @type: ((Set(Int), Int) => Set(Int));
        *)
        __QUINT_LAMBDA0(s_2524, x_2524) == s_2524 \union {x_2524}
        IN
        ApaFoldSeqLeft(__QUINT_LAMBDA0, {}, effectLog))

(*
  @type: (() => Bool);
*)
DistinctEffectIdentities ==
  Cardinality(((LET (*
    @type: ((Set(Int), Int) => Set(Int));
  *)
  __QUINT_LAMBDA1(s_2539, x_2539) == s_2539 \union {x_2539}
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA1, {}, effectLog))))
    = Len(effectLog)

(*
  @type: (() => Bool);
*)
ObserverConsistent ==
  exposedEpoch = canonicalEpoch
    => exposedCommit = canonicalCommit
      /\ (exposedCommit = 0 \/ exposedCommit \in appliedCommits)

(*
  @type: (() => Bool);
*)
ExposedOnlyApplied == exposedCommit = 0 \/ exposedCommit \in appliedCommits

(*
  @type: (() => Bool);
*)
WelcomeAfterEpoch1 ==
  Cardinality((welcomePending \union welcomeDelivered)) > 0
    => canonicalEpoch >= 1

(*
  @type: (() => Bool);
*)
WelcomeDistinct ==
  Cardinality(((LET (*
    @type: ((Set(Int), Int) => Set(Int));
  *)
  __QUINT_LAMBDA2(s_2589, x_2589) == s_2589 \union {x_2589}
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA2, {}, welcomeLog))))
    = Len(welcomeLog)

(*
  @type: (() => Bool);
*)
WelcomeDeliveriesTracked == welcomeDelivered \subseteq welcomePending

(*
  @type: (({ account_devices_required: Bool, is_admin: Bool, owning_rule_authorizes: Bool, reinit_alone_in_commit: Bool, reinit_in_commit: Bool, reinit_inline: Bool, same_account_shape_ok: Bool, self_remove_valid_pending_by_ref: Bool, self_update_only_own_leaf: Bool, shapes: Set(Str) }) => Bool);
*)
commitAllowed(x_398) ==
  IF x_398["is_admin"]
  THEN x_398["owning_rule_authorizes"] /\ reinitShapeOk(x_398)
  ELSE nonAdminShapeOk(x_398)

(*
  @type: (() => Bool);
*)
init ==
  s = PInit
    /\ lifecycle = 0
    /\ canonicalEpoch = 0
    /\ canonicalCommit = 0
    /\ pendingCommit = -1
    /\ pendingEpoch = -1
    /\ pendingKind = 0
    /\ pendingAcked = FALSE
    /\ attemptPossible = FALSE
    /\ attemptedCommits = {}
    /\ confirmedCommits = {}
    /\ appliedCommits = {}
    /\ exposedEpoch = 0
    /\ exposedCommit = 0
    /\ effectPending = 0
    /\ effectLog = <<>>
    /\ welcomePending = {}
    /\ welcomeDelivered = {}
    /\ welcomeLog = <<>>

(*
  @type: (() => Bool);
*)
foundingAdd ==
  s' := s
    /\ canonicalEpoch = 0
    /\ canonicalCommit = 0
    /\ lifecycle = 0
    /\ pendingCommit = -1
    /\ effectPending = 0
    /\ canonicalEpoch' := 1
    /\ canonicalCommit' := 1
    /\ appliedCommits' := appliedCommits \union {1}
    /\ confirmedCommits' := confirmedCommits \union {1}
    /\ effectPending' := 1
    /\ welcomePending' := { 1, 2 }
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectLog' := effectLog
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog
    /\ lifecycle' := lifecycle

(*
  @type: (() => Bool);
*)
prepare2 ==
  s' := s
    /\ lifecycle = 0
    /\ effectPending = 0
    /\ canonicalEpoch < maxEpoch
    /\ pendingCommit = -1
    /\ ~(2 \in appliedCommits)
    /\ ~(2 \in attemptedCommits)
    /\ pendingCommit' := 2
    /\ pendingEpoch' := canonicalEpoch + 1
    /\ pendingKind' := 0
    /\ pendingAcked' := FALSE
    /\ attemptPossible' := FALSE
    /\ lifecycle' := 1
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
prepareAdd ==
  s' := s
    /\ lifecycle = 0
    /\ effectPending = 0
    /\ canonicalEpoch < maxEpoch
    /\ pendingCommit = -1
    /\ ~(3 \in appliedCommits)
    /\ ~(3 \in attemptedCommits)
    /\ pendingCommit' := 3
    /\ pendingEpoch' := canonicalEpoch + 1
    /\ pendingKind' := 1
    /\ pendingAcked' := FALSE
    /\ attemptPossible' := FALSE
    /\ lifecycle' := 1
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
attemptPublish ==
  s' := s
    /\ lifecycle = 1
    /\ pendingCommit /= -1
    /\ attemptPossible' := TRUE
    /\ attemptedCommits' := attemptedCommits \union {pendingCommit}
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
ackSuccess ==
  s' := s
    /\ lifecycle = 1
    /\ pendingCommit /= -1
    /\ pendingCommit \in attemptedCommits
    /\ pendingAcked' := TRUE
    /\ confirmedCommits' := confirmedCommits \union {pendingCommit}
    /\ lifecycle' := 2
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
ackFailNoAttempt ==
  s' := s
    /\ lifecycle = 1
    /\ pendingCommit /= -1
    /\ ~attemptPossible
    /\ pendingCommit' := -1
    /\ pendingEpoch' := -1
    /\ pendingKind' := 0
    /\ pendingAcked' := FALSE
    /\ lifecycle' := 0
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ attemptPossible' := FALSE
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
applyConfirmed ==
  s' := s
    /\ lifecycle = 2
    /\ pendingCommit /= -1
    /\ pendingAcked
    /\ pendingCommit \in confirmedCommits
    /\ canonicalEpoch' := pendingEpoch
    /\ canonicalCommit' := pendingCommit
    /\ appliedCommits' := appliedCommits \union {pendingCommit}
    /\ lifecycle' := 0
    /\ pendingCommit' := -1
    /\ pendingEpoch' := -1
    /\ pendingKind' := 0
    /\ pendingAcked' := FALSE
    /\ attemptPossible' := FALSE
    /\ effectPending' := pendingCommit
    /\ welcomePending'
      := (IF pendingKind = 1
      THEN welcomePending \union { 1, 2 }
      ELSE welcomePending)
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectLog' := effectLog
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
observeEffect ==
  s' := s
    /\ lifecycle = 0
    /\ effectPending /= 0
    /\ effectPending \in appliedCommits
    /\ exposedEpoch' := canonicalEpoch
    /\ exposedCommit' := canonicalCommit
    /\ effectLog' := Append(effectLog, effectPending)
    /\ effectPending' := 0
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
restart ==
  s' := s
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ lifecycle' := lifecycle
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
deliverWelcome1 ==
  s' := s
    /\ canonicalEpoch >= 1
    /\ 1 \in welcomePending
    /\ ~(1 \in welcomeDelivered)
    /\ welcomeDelivered' := welcomeDelivered \union {1}
    /\ welcomeLog' := Append(welcomeLog, 1)
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending

(*
  @type: (() => Bool);
*)
deliverWelcome2 ==
  s' := s
    /\ canonicalEpoch >= 1
    /\ 2 \in welcomePending
    /\ ~(2 \in welcomeDelivered)
    /\ welcomeDelivered' := welcomeDelivered \union {2}
    /\ welcomeLog' := Append(welcomeLog, 2)
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending

(*
  @type: (() => Bool);
*)
failWelcome1 ==
  s' := s
    /\ canonicalEpoch >= 1
    /\ 1 \in welcomePending
    /\ ~(1 \in welcomeDelivered)
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
AllInvariants ==
  PublishBeforeApply
    /\ NoUnconfirmedCanonical
    /\ PendingNotCanonical
    /\ MergeStateShape
    /\ AttemptedObligationsResolved
    /\ UncertainObligationPreserved
    /\ AppliedEffectsAccounted
    /\ DistinctEffectIdentities
    /\ ObserverConsistent
    /\ ExposedOnlyApplied
    /\ WelcomeAfterEpoch1
    /\ WelcomeDistinct
    /\ WelcomeDeliveriesTracked

(*
  @type: (({ acknowledged_accepts: Int, queued_or_sent_only: Bool, stricter_rule: Bool, stricter_satisfied: Bool }) => Bool);
*)
attemptAck(x_1182) ==
  LET (*
    @type: (() => { input: { acknowledged_accepts: Int, queued_or_sent_only: Bool, stricter_rule: Bool, stricter_satisfied: Bool }, success: Bool });
  *)
  ev == [input |-> x_1182, success |-> ackRuleOk(x_1182)]
  IN
  stutLegacy
    /\ s' := [ s EXCEPT !["ack_events"] = Append(s["ack_events"], (ev)) ]

(*
  @type: (({ acknowledged: Bool, applied_already: Bool, outstanding_targets: Int }) => Bool);
*)
attemptFanout(x_1218) ==
  LET (*
    @type: (() => { applied_state_after: Bool, input: { acknowledged: Bool, applied_already: Bool, outstanding_targets: Int }, lifecycle_after: Int, reopened_pending: Bool, restaged_commit: Bool });
  *)
  ev ==
    [input |-> x_1218,
      lifecycle_after |-> fanoutLifecycle(x_1218),
      applied_state_after |-> x_1218["applied_already"],
      reopened_pending |-> fanoutReopened(x_1218),
      restaged_commit |-> fanoutRestaged(x_1218)]
  IN
  stutLegacy
    /\ s' := [ s EXCEPT !["fanout_events"] = Append(s["fanout_events"], (ev)) ]

(*
  @type: (({ one_member_creation: Bool, outbound_bytes: Int, recipient_scope: Int }) => Bool);
*)
attemptCreation(x_1258) ==
  LET (*@type: (() => Bool); *) satisfied == creationSatisfied(x_1258) IN
  LET (*
    @type: (() => { canonical_epoch_after: Int, group_message_bytes_published: Bool, input: { one_member_creation: Bool, outbound_bytes: Int, recipient_scope: Int }, obligation_satisfied: Bool });
  *)
  ev ==
    [input |-> x_1258,
      obligation_satisfied |-> satisfied,
      canonical_epoch_after |->
        IF x_1258["one_member_creation"] /\ satisfied THEN 0 ELSE 1,
      group_message_bytes_published |-> FALSE]
  IN
  stutLegacy
    /\ s'
      := [ s EXCEPT !["creation_events"] = Append(s["creation_events"], (ev)) ]

(*
  @type: (({ canonical_epoch: Int, fresh_keypackage: Bool, new_add_commit: Bool, reuses_consumed_material: Bool, welcome_delivery_failed: Bool }) => Bool);
*)
attemptReinvite(x_1286) ==
  LET (*
    @type: (() => { consumed_material_restored: Bool, input: { canonical_epoch: Int, fresh_keypackage: Bool, new_add_commit: Bool, reuses_consumed_material: Bool, welcome_delivery_failed: Bool }, permitted: Bool });
  *)
  ev ==
    [input |-> x_1286,
      permitted |-> reinviteAllowed(x_1286),
      consumed_material_restored |-> FALSE]
  IN
  stutLegacy
    /\ s'
      := [ s EXCEPT !["reinvite_events"] = Append(s["reinvite_events"], (ev)) ]

(*
  @type: (({ account_devices_required: Bool, is_admin: Bool, owning_rule_authorizes: Bool, reinit_alone_in_commit: Bool, reinit_in_commit: Bool, reinit_inline: Bool, same_account_shape_ok: Bool, self_remove_valid_pending_by_ref: Bool, self_update_only_own_leaf: Bool, shapes: Set(Str) }) => Bool);
*)
attemptCommitAuth(x_1315) ==
  LET (*
    @type: (() => { allowed: Bool, input: { account_devices_required: Bool, is_admin: Bool, owning_rule_authorizes: Bool, reinit_alone_in_commit: Bool, reinit_in_commit: Bool, reinit_inline: Bool, same_account_shape_ok: Bool, self_remove_valid_pending_by_ref: Bool, self_update_only_own_leaf: Bool, shapes: Set(Str) }, reinit_valid: Bool });
  *)
  ev ==
    [input |-> x_1315,
      allowed |-> commitAllowed(x_1315),
      reinit_valid |-> reinitShapeOk(x_1315)]
  IN
  stutLegacy
    /\ s' := [ s EXCEPT !["commit_events"] = Append(s["commit_events"], (ev)) ]

(*
  @type: (({ proposal_kind: Str }) => Bool);
*)
attemptStandalone(x_1341) ==
  LET (*
    @type: (() => { allowed: Bool, input: { proposal_kind: Str } });
  *)
  ev == [input |-> x_1341, allowed |-> standaloneAllowed(x_1341)]
  IN
  stutLegacy
    /\ s'
      := [
        s EXCEPT
          !["standalone_events"] = Append(s["standalone_events"], (ev))
      ]

(*
  @type: (({ digest_preferred_branch: Int, policy_preferred_branch: Int, same_committer: Bool, transport_preferred_branch: Int }) => Bool);
*)
attemptRace(x_1373) ==
  LET (*
    @type: (() => { chosen_by_transport: Bool, input: { digest_preferred_branch: Int, policy_preferred_branch: Int, same_committer: Bool, transport_preferred_branch: Int }, used_digest_order: Bool, winner: Int });
  *)
  ev ==
    [input |-> x_1373,
      winner |-> raceWinner(x_1373),
      chosen_by_transport |-> FALSE,
      used_digest_order |-> x_1373["same_committer"]]
  IN
  stutLegacy
    /\ s' := [ s EXCEPT !["race_events"] = Append(s["race_events"], (ev)) ]

(*
  @type: (({ empty_obligation: Bool, is_commit: Bool, locally_generated: Bool, publish_confirmed: Bool }) => Bool);
*)
attemptApply(x_1156) ==
  LET (*@type: (() => Int); *) before == s["canonical_epoch"] IN
  LET (*@type: (() => Bool); *) allowed == applyAllowed(x_1156) IN
  LET (*
    @type: (() => Int);
  *)
  after == IF allowed THEN before + 1 ELSE before
  IN
  LET (*
    @type: (() => { applied: Bool, canonical_after: Int, canonical_before: Int, input: { empty_obligation: Bool, is_commit: Bool, locally_generated: Bool, publish_confirmed: Bool } });
  *)
  ev ==
    [input |-> x_1156,
      applied |-> allowed,
      canonical_before |-> before,
      canonical_after |-> after]
  IN
  LET (*
    @type: (() => { ack_events: Seq({ input: { acknowledged_accepts: Int, queued_or_sent_only: Bool, stricter_rule: Bool, stricter_satisfied: Bool }, success: Bool }), apply_events: Seq({ applied: Bool, canonical_after: Int, canonical_before: Int, input: { empty_obligation: Bool, is_commit: Bool, locally_generated: Bool, publish_confirmed: Bool } }), canonical_epoch: Int, commit_events: Seq({ allowed: Bool, input: { account_devices_required: Bool, is_admin: Bool, owning_rule_authorizes: Bool, reinit_alone_in_commit: Bool, reinit_in_commit: Bool, reinit_inline: Bool, same_account_shape_ok: Bool, self_remove_valid_pending_by_ref: Bool, self_update_only_own_leaf: Bool, shapes: Set(Str) }, reinit_valid: Bool }), creation_events: Seq({ canonical_epoch_after: Int, group_message_bytes_published: Bool, input: { one_member_creation: Bool, outbound_bytes: Int, recipient_scope: Int }, obligation_satisfied: Bool }), fanout_events: Seq({ applied_state_after: Bool, input: { acknowledged: Bool, applied_already: Bool, outstanding_targets: Int }, lifecycle_after: Int, reopened_pending: Bool, restaged_commit: Bool }), race_events: Seq({ chosen_by_transport: Bool, input: { digest_preferred_branch: Int, policy_preferred_branch: Int, same_committer: Bool, transport_preferred_branch: Int }, used_digest_order: Bool, winner: Int }), reinvite_events: Seq({ consumed_material_restored: Bool, input: { canonical_epoch: Int, fresh_keypackage: Bool, new_add_commit: Bool, reuses_consumed_material: Bool, welcome_delivery_failed: Bool }, permitted: Bool }), standalone_events: Seq({ allowed: Bool, input: { proposal_kind: Str } }) });
  *)
  withEpoch == [ s EXCEPT !["canonical_epoch"] = after ]
  IN
  LET (*
    @type: (() => { ack_events: Seq({ input: { acknowledged_accepts: Int, queued_or_sent_only: Bool, stricter_rule: Bool, stricter_satisfied: Bool }, success: Bool }), apply_events: Seq({ applied: Bool, canonical_after: Int, canonical_before: Int, input: { empty_obligation: Bool, is_commit: Bool, locally_generated: Bool, publish_confirmed: Bool } }), canonical_epoch: Int, commit_events: Seq({ allowed: Bool, input: { account_devices_required: Bool, is_admin: Bool, owning_rule_authorizes: Bool, reinit_alone_in_commit: Bool, reinit_in_commit: Bool, reinit_inline: Bool, same_account_shape_ok: Bool, self_remove_valid_pending_by_ref: Bool, self_update_only_own_leaf: Bool, shapes: Set(Str) }, reinit_valid: Bool }), creation_events: Seq({ canonical_epoch_after: Int, group_message_bytes_published: Bool, input: { one_member_creation: Bool, outbound_bytes: Int, recipient_scope: Int }, obligation_satisfied: Bool }), fanout_events: Seq({ applied_state_after: Bool, input: { acknowledged: Bool, applied_already: Bool, outstanding_targets: Int }, lifecycle_after: Int, reopened_pending: Bool, restaged_commit: Bool }), race_events: Seq({ chosen_by_transport: Bool, input: { digest_preferred_branch: Int, policy_preferred_branch: Int, same_committer: Bool, transport_preferred_branch: Int }, used_digest_order: Bool, winner: Int }), reinvite_events: Seq({ consumed_material_restored: Bool, input: { canonical_epoch: Int, fresh_keypackage: Bool, new_add_commit: Bool, reuses_consumed_material: Bool, welcome_delivery_failed: Bool }, permitted: Bool }), standalone_events: Seq({ allowed: Bool, input: { proposal_kind: Str } }) });
  *)
  nextState ==
    [ (withEpoch) EXCEPT !["apply_events"] = Append(s["apply_events"], (ev)) ]
  IN
  stutLegacy /\ s' := nextState

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
randomAck ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var0 == DOMAIN AckChoices
  IN
  IF __quint_var0 = {}
  THEN {}
  ELSE (__quint_var0 \union {0}) \ {(Len((AckChoices)))}:
    attemptAck((AckChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomFanout ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var1 == DOMAIN FanoutChoices
  IN
  IF __quint_var1 = {}
  THEN {}
  ELSE (__quint_var1 \union {0}) \ {(Len((FanoutChoices)))}:
    attemptFanout((FanoutChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomCreation ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var2 == DOMAIN CreationChoices
  IN
  IF __quint_var2 = {}
  THEN {}
  ELSE (__quint_var2 \union {0}) \ {(Len((CreationChoices)))}:
    attemptCreation((CreationChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomReinvite ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var3 == DOMAIN ReinviteChoices
  IN
  IF __quint_var3 = {}
  THEN {}
  ELSE (__quint_var3 \union {0}) \ {(Len((ReinviteChoices)))}:
    attemptReinvite((ReinviteChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomCommitAuth ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var4 == DOMAIN CommitAuthChoices
  IN
  IF __quint_var4 = {}
  THEN {}
  ELSE (__quint_var4 \union {0}) \ {(Len((CommitAuthChoices)))}:
    attemptCommitAuth((CommitAuthChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomStandalone ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var5 == DOMAIN StandaloneChoices
  IN
  IF __quint_var5 = {}
  THEN {}
  ELSE (__quint_var5 \union {0}) \ {(Len((StandaloneChoices)))}:
    attemptStandalone((StandaloneChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomRace ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var6 == DOMAIN RaceChoices
  IN
  IF __quint_var6 = {}
  THEN {}
  ELSE (__quint_var6 \union {0}) \ {(Len((RaceChoices)))}:
    attemptRace((RaceChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomApply ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var7 == DOMAIN ApplyChoices
  IN
  IF __quint_var7 = {}
  THEN {}
  ELSE (__quint_var7 \union {0}) \ {(Len((ApplyChoices)))}:
    attemptApply((ApplyChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
step ==
  foundingAdd
    \/ prepare2
    \/ prepareAdd
    \/ attemptPublish
    \/ ackSuccess
    \/ ackFailNoAttempt
    \/ applyConfirmed
    \/ observeEffect
    \/ restart
    \/ deliverWelcome1
    \/ deliverWelcome2
    \/ failWelcome1
    \/ randomApply
    \/ randomAck
    \/ randomFanout
    \/ randomCreation
    \/ randomReinvite
    \/ randomCommitAuth
    \/ randomStandalone
    \/ randomRace

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
