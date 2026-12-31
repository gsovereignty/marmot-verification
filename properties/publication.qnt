// S1 publication/Welcome property module. Bounds and fairness are pinned in tla/cfg/ and bounds.yaml.
module publication_properties {
  import publication.* from "../protocol/publication"

  val PublicationSafety = AllInvariants
  val NoUnconfirmedCanonicalProperty = NoUnconfirmedCanonical
  val PublishBeforeApplyProperty = PublishBeforeApply
  val ObserverConsistencyProperty = ObserverConsistent
  val WelcomeObligationProperty = all { WelcomeAfterEpoch1, WelcomeDistinct, WelcomeDeliveriesTracked }

  // Liveness is conditional on delivery/fairness and is checked with a paired negative config; no unconditional liveness claim.
  temporal EventuallyEffectObserved = implies(effectPending != 0, eventually(effectPending == 0))

  pure def plApplyAllowed(x: ApplyInput): bool =
    (not(x.locally_generated)) or x.empty_obligation or x.publish_confirmed

  pure def gmReinitOk(x: CommitAuthInput): bool =
    if (x.shapes.contains("reinit"))
      x.is_admin and x.reinit_in_commit and x.reinit_inline and
        x.reinit_alone_in_commit and x.shapes.size() == 1
    else true

  pure def gmNonAdminOk(x: CommitAuthInput): bool =
    x.shapes.size() == 1 and
    not(x.shapes.contains("reinit")) and
    not(x.shapes.contains("other")) and (
      (x.shapes.contains("self_update") and x.self_update_only_own_leaf) or
      (x.shapes.contains("self_remove") and x.self_remove_valid_pending_by_ref) or
      (x.shapes.contains("same_account") and x.account_devices_required and
        x.same_account_shape_ok)
    )

  pure def gmExpectedWinner(x: RaceInput): int =
    if (x.same_committer) x.digest_preferred_branch else x.policy_preferred_branch

  // P-PUB-BEFORE-APPLY-01 (protocol-core/publish-lifecycle.md L9-L10;
  // protocol-core/group-messaging.md L68): a locally generated group-state change
  // or Commit does not become canonical until its publish obligation succeeds,
  // except an empty creation obligation.
  val P_PUB_BEFORE_APPLY_01 = s.apply_events.indices().forall(i => {
    val e = s.apply_events[i]
    val x = e.input
    val allowed = plApplyAllowed(x)
    and {
      e.applied == allowed,
      allowed implies e.canonical_after == e.canonical_before + 1,
      not(allowed) implies e.canonical_after == e.canonical_before,
      (x.locally_generated and x.is_commit and not(x.empty_obligation) and
        not(x.publish_confirmed)) implies
        (not(e.applied) and e.canonical_after == e.canonical_before)
    }
  })
  val NV_P_PUB_BEFORE_APPLY_01 = s.apply_events.indices().exists(i => {
    val e = s.apply_events[i]
    val x = e.input
    x.locally_generated and x.is_commit and x.publish_confirmed and
      e.applied and e.canonical_after == e.canonical_before + 1
  })

  // P-PUB-ACK-01 (L56-L58): publish success requires at least one acknowledged
  // accept, a stricter rule may also be required, and queued/sent-only evidence
  // is never success.
  val P_PUB_ACK_01 = s.ack_events.indices().forall(i => {
    val e = s.ack_events[i]
    val x = e.input
    val expected = x.acknowledged_accepts >= 1 and
      (not(x.stricter_rule) or x.stricter_satisfied)
    and {
      e.success == expected,
      (x.queued_or_sent_only and x.acknowledged_accepts == 0) implies not(e.success),
      (x.stricter_rule and not(x.stricter_satisfied)) implies not(e.success)
    }
  })
  val NV_P_PUB_ACK_01 = s.ack_events.indices().exists(i => {
    val e = s.ack_events[i]
    e.success and e.input.acknowledged_accepts >= 1 and
      e.input.stricter_rule and e.input.stricter_satisfied
  })

  // P-PUB-FANOUT-01 (L60-L62): the satisfying acknowledgement releases
  // publish-before-apply; remaining fanout does not keep PendingPublish, reopen
  // that state after apply, undo apply, or re-stage the Commit.
  val P_PUB_FANOUT_01 = s.fanout_events.indices().forall(i => {
    val e = s.fanout_events[i]
    val x = e.input
    x.acknowledged implies and {
      e.lifecycle_after != 1,
      not(e.reopened_pending),
      not(e.restaged_commit),
      x.applied_already implies e.applied_state_after
    }
  })
  val NV_P_PUB_FANOUT_01 = s.fanout_events.indices().exists(i => {
    val e = s.fanout_events[i]
    e.input.acknowledged and e.input.outstanding_targets > 0 and
      e.lifecycle_after != 1 and not(e.reopened_pending) and
      not(e.restaged_commit)
  })

  // P-PUB-EMPTY-01 (L68-L69): one-member epoch-0 creation treats the empty
  // obligation as immediately satisfied and makes epoch 0 canonical without
  // publishing group-message bytes.
  val P_PUB_EMPTY_01 = s.creation_events.indices().forall(i => {
    val e = s.creation_events[i]
    val x = e.input
    val emptyOneMember = x.one_member_creation and x.outbound_bytes == 0 and
      x.recipient_scope == 0
    and {
      e.obligation_satisfied == emptyOneMember,
      emptyOneMember implies
        (e.canonical_epoch_after == 0 and not(e.group_message_bytes_published))
    }
  })
  val NV_P_PUB_EMPTY_01 = s.creation_events.indices().exists(i => {
    val e = s.creation_events[i]
    val x = e.input
    x.one_member_creation and x.outbound_bytes == 0 and x.recipient_scope == 0 and
      e.obligation_satisfied and e.canonical_epoch_after == 0 and
      not(e.group_message_bytes_published)
  })

  // P-PUB-REINVITE-01 (L76-L78): consumed KeyPackage material of founding
  // invitees cannot be restored on Welcome delivery failure; the founder may
  // re-invite via a new Add commit against the canonical group with a fresh
  // KeyPackage.
  val P_PUB_REINVITE_01 = s.reinvite_events.indices().forall(i => {
    val e = s.reinvite_events[i]
    val x = e.input
    val permitted = x.welcome_delivery_failed and x.new_add_commit and
      x.fresh_keypackage and x.canonical_epoch >= 1 and
      not(x.reuses_consumed_material)
    and {
      e.permitted == permitted,
      x.welcome_delivery_failed implies not(e.consumed_material_restored)
    }
  })
  val NV_P_PUB_REINVITE_01 = s.reinvite_events.indices().exists(i => {
    val e = s.reinvite_events[i]
    val x = e.input
    e.permitted and x.welcome_delivery_failed and x.new_add_commit and
      x.fresh_keypackage and x.canonical_epoch >= 1 and
      not(x.reuses_consumed_material)
  })

  // P-GM-ADMIN-01 (protocol-core/group-messaging.md L42): an active admin may
  // commit a group-state change when its owning rule authorizes that admin.
  val P_GM_ADMIN_01 = s.commit_events.indices().forall(i => {
    val e = s.commit_events[i]
    val x = e.input
    x.is_admin implies
      (e.allowed == (x.owning_rule_authorizes and gmReinitOk(x)))
  })
  val NV_P_GM_ADMIN_01 = s.commit_events.indices().exists(i => {
    val e = s.commit_events[i]
    val x = e.input
    x.is_admin and x.owning_rule_authorizes and e.allowed and
      not(x.shapes.contains("reinit"))
  })

  // P-GM-REINIT-01 (L42-L45): an active admin may issue a single inline ReInit
  // proposal committed alone in one Commit; standalone ReInit proposals outside
  // a Commit and ReInit combined with any other proposal are invalid.
  val P_GM_REINIT_01 = and {
    s.commit_events.indices().forall(i => {
      val e = s.commit_events[i]
      val x = e.input
      and {
        e.reinit_valid == gmReinitOk(x),
        (x.shapes.contains("reinit") and not(gmReinitOk(x))) implies not(e.allowed)
      }
    }),
    s.standalone_events.indices().forall(i =>
      (s.standalone_events[i].input.proposal_kind == "reinit") implies
        not(s.standalone_events[i].allowed))
  }
  val NV_P_GM_REINIT_01 = s.commit_events.indices().exists(i => {
    val e = s.commit_events[i]
    e.input.shapes.contains("reinit") and e.reinit_valid and e.allowed
  })

  // P-GM-NONADMIN-01 (L47-L58): a non-admin commit is allowed only as a single
  // self-update-own-LeafNode shape, a single dedicated SelfRemove-only Commit,
  // or a single same-account Add/Remove shape when account-devices is required;
  // shapes cannot combine, and all other non-admin Commits are invalid.
  val P_GM_NONADMIN_01 = s.commit_events.indices().forall(i => {
    val e = s.commit_events[i]
    val x = e.input
    and {
      (not(x.is_admin)) implies (e.allowed == gmNonAdminOk(x))
    }
  })
  val NV_P_GM_NONADMIN_01 = s.commit_events.indices().exists(i => {
    val e = s.commit_events[i]
    not(e.input.is_admin) and e.allowed and e.input.shapes.size() == 1
  })

  // P-GM-STANDALONE-01 (L62): non-admin members may send standalone MLS
  // proposals only where the spec allows them; in v1 protocol core that is
  // SelfRemove, not ReInit or admin-gated requests.
  val P_GM_STANDALONE_01 = s.standalone_events.indices().forall(i => {
    val e = s.standalone_events[i]
    e.allowed == (e.input.proposal_kind == "self_remove")
  })
  val NV_P_GM_STANDALONE_01 = s.standalone_events.indices().exists(i => {
    val e = s.standalone_events[i]
    e.allowed and e.input.proposal_kind == "self_remove"
  })

  // P-GM-RACE-01 (L77-L78): transport evidence does not choose the winning
  // branch, and digest ordering is only the final same-committer fallback.
  val P_GM_RACE_01 = s.race_events.indices().forall(i => {
    val e = s.race_events[i]
    val x = e.input
    val expected = gmExpectedWinner(x)
    and {
      e.winner == expected,
      not(e.chosen_by_transport),
      e.used_digest_order == x.same_committer,
      (not(x.same_committer) and
        x.transport_preferred_branch != x.policy_preferred_branch) implies
        e.winner != x.transport_preferred_branch
    }
  })
  val NV_P_GM_RACE_01 = s.race_events.indices().exists(i => {
    val e = s.race_events[i]
    val x = e.input
    not(x.same_committer) and
      x.transport_preferred_branch != x.policy_preferred_branch and
      e.winner == x.policy_preferred_branch
  })

  run PropertyWitness_P_PUB_BEFORE_APPLY_01 = init
    .then(attemptApply(ApplyChoices.nth(0)))
    .then(attemptApply(ApplyChoices.nth(1)))
    .then(attemptApply(ApplyChoices.nth(2)))
    .then(attemptApply(ApplyChoices.nth(3)))
    .expect(P_PUB_BEFORE_APPLY_01 and NV_P_PUB_BEFORE_APPLY_01 and
      s.apply_events[0].applied and
      s.apply_events[0].canonical_after == s.apply_events[0].canonical_before + 1 and
      not(s.apply_events[1].applied) and
      s.apply_events[1].canonical_after == s.apply_events[1].canonical_before and
      s.apply_events[2].applied and
      s.apply_events[3].applied)

  run PropertyWitness_P_PUB_ACK_01 = init
    .then(attemptAck(AckChoices.nth(0)))
    .then(attemptAck(AckChoices.nth(1)))
    .then(attemptAck(AckChoices.nth(2)))
    .then(attemptAck(AckChoices.nth(3)))
    .expect(P_PUB_ACK_01 and NV_P_PUB_ACK_01 and
      s.ack_events[0].success and
      not(s.ack_events[1].success) and
      not(s.ack_events[2].success) and
      s.ack_events[3].success)

  run PropertyWitness_P_PUB_FANOUT_01 = init
    .then(attemptFanout(FanoutChoices.nth(0)))
    .then(attemptFanout(FanoutChoices.nth(1)))
    .then(attemptFanout(FanoutChoices.nth(2)))
    .then(attemptFanout(FanoutChoices.nth(3)))
    .expect(P_PUB_FANOUT_01 and NV_P_PUB_FANOUT_01 and
      s.fanout_events[0].lifecycle_after != 1 and
      not(s.fanout_events[0].reopened_pending) and
      not(s.fanout_events[0].restaged_commit) and
      s.fanout_events[1].applied_state_after and
      s.fanout_events[2].lifecycle_after == 1 and
      s.fanout_events[3].lifecycle_after != 1)

  run PropertyWitness_P_PUB_EMPTY_01 = init
    .then(attemptCreation(CreationChoices.nth(0)))
    .then(attemptCreation(CreationChoices.nth(1)))
    .then(attemptCreation(CreationChoices.nth(2)))
    .expect(P_PUB_EMPTY_01 and NV_P_PUB_EMPTY_01 and
      s.creation_events[0].obligation_satisfied and
      s.creation_events[0].canonical_epoch_after == 0 and
      not(s.creation_events[0].group_message_bytes_published) and
      not(s.creation_events[2].obligation_satisfied))

  run PropertyWitness_P_PUB_REINVITE_01 = init
    .then(attemptReinvite(ReinviteChoices.nth(0)))
    .then(attemptReinvite(ReinviteChoices.nth(1)))
    .then(attemptReinvite(ReinviteChoices.nth(2)))
    .then(attemptReinvite(ReinviteChoices.nth(3)))
    .then(attemptReinvite(ReinviteChoices.nth(4)))
    .then(attemptReinvite(ReinviteChoices.nth(5)))
    .expect(P_PUB_REINVITE_01 and NV_P_PUB_REINVITE_01 and
      s.reinvite_events[0].permitted and
      not(s.reinvite_events[1].permitted) and
      not(s.reinvite_events[2].permitted) and
      not(s.reinvite_events[3].permitted) and
      not(s.reinvite_events[4].permitted) and
      s.reinvite_events[5].permitted and
      not(s.reinvite_events[0].consumed_material_restored))

  run PropertyWitness_P_GM_ADMIN_01 = init
    .then(attemptCommitAuth(CommitAuthChoices.nth(0)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(1)))
    .expect(P_GM_ADMIN_01 and NV_P_GM_ADMIN_01 and
      s.commit_events[0].allowed and
      not(s.commit_events[1].allowed))

  run PropertyWitness_P_GM_REINIT_01 = init
    .then(attemptCommitAuth(CommitAuthChoices.nth(2)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(3)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(4)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(15)))
    .then(attemptStandalone(StandaloneChoices.nth(1)))
    .expect(P_GM_REINIT_01 and NV_P_GM_REINIT_01 and
      s.commit_events[0].reinit_valid and s.commit_events[0].allowed and
      not(s.commit_events[1].reinit_valid) and not(s.commit_events[1].allowed) and
      not(s.commit_events[2].reinit_valid) and not(s.commit_events[2].allowed) and
      not(s.commit_events[3].reinit_valid) and not(s.commit_events[3].allowed) and
      not(s.standalone_events[0].allowed))

  run PropertyWitness_P_GM_NONADMIN_01 = init
    .then(attemptCommitAuth(CommitAuthChoices.nth(5)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(6)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(7)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(8)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(9)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(10)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(11)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(12)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(13)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(14)))
    .then(attemptCommitAuth(CommitAuthChoices.nth(15)))
    .expect(P_GM_NONADMIN_01 and NV_P_GM_NONADMIN_01 and
      s.commit_events[0].allowed and
      not(s.commit_events[1].allowed) and
      s.commit_events[2].allowed and
      not(s.commit_events[3].allowed) and
      s.commit_events[4].allowed and
      not(s.commit_events[5].allowed) and
      not(s.commit_events[6].allowed) and
      not(s.commit_events[7].allowed) and
      not(s.commit_events[8].allowed) and
      not(s.commit_events[9].allowed) and
      not(s.commit_events[10].allowed))

  run PropertyWitness_P_GM_STANDALONE_01 = init
    .then(attemptStandalone(StandaloneChoices.nth(0)))
    .then(attemptStandalone(StandaloneChoices.nth(1)))
    .then(attemptStandalone(StandaloneChoices.nth(2)))
    .then(attemptStandalone(StandaloneChoices.nth(3)))
    .expect(P_GM_STANDALONE_01 and NV_P_GM_STANDALONE_01 and
      s.standalone_events[0].allowed and
      not(s.standalone_events[1].allowed) and
      not(s.standalone_events[2].allowed) and
      not(s.standalone_events[3].allowed))

  run PropertyWitness_P_GM_RACE_01 = init
    .then(attemptRace(RaceChoices.nth(0)))
    .then(attemptRace(RaceChoices.nth(1)))
    .then(attemptRace(RaceChoices.nth(2)))
    .then(attemptRace(RaceChoices.nth(3)))
    .expect(P_GM_RACE_01 and NV_P_GM_RACE_01 and
      s.race_events[0].winner == 1 and
      not(s.race_events[0].chosen_by_transport) and
      not(s.race_events[0].used_digest_order) and
      s.race_events[1].winner == 1 and
      s.race_events[2].winner == 1 and s.race_events[2].used_digest_order and
      s.race_events[3].winner == 2 and s.race_events[3].used_digest_order)
}
