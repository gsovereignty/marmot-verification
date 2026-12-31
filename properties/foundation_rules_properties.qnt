// Foundation-rules properties over the recorded event-template slice.
// Each predicate is an independent restatement of the cited foundation/misc clauses;
// it does not call the model's decision helpers.
module foundation_rules_properties {
  import types.* from "../protocol/types"
  import foundation_rules.* from "../protocol/foundation_rules"

  // P-FND-APP-AUTH-01. application-messages.md L70-73: after structural decoding the
  // inner event pubkey must decode from exactly 64 lowercase hex characters and its
  // bytes must equal the MLS-authenticated sender key; if decoding fails or bytes
  // differ the app payload is dropped and never rendered or delivered.
  val P_FND_APP_AUTH_01 = s.app_auth_events.indices().forall(i => {
    val e = s.app_auth_events[i]
    val x = e.input
    val authOk = x.structural_decode_ok and x.pubkey_hex_valid and
      x.inner_pubkey_bytes == x.mls_authenticated_sender_bytes
    and {
      e.authentication_ok == authOk,
      e.dropped == not(authOk),
      e.delivered == authOk,
      e.rendered == authOk,
      not(authOk) implies not(e.delivered),
      not(authOk) implies not(e.rendered),
      not(authOk) implies e.dropped,
      (not(x.structural_decode_ok) or not(x.pubkey_hex_valid) or
        x.inner_pubkey_bytes != x.mls_authenticated_sender_bytes) implies
        (e.dropped and not(e.delivered) and not(e.rendered))
    }
  })

  val NV_P_FND_APP_AUTH_01 =
    s.app_auth_events.indices().exists(i => {
      val e = s.app_auth_events[i]
      e.authentication_ok and e.delivered and e.rendered and not(e.dropped)
    }) and
    s.app_auth_events.indices().exists(i => {
      val e = s.app_auth_events[i]
      not(e.authentication_ok) and e.dropped and not(e.delivered) and
        not(e.rendered) and not(e.input.pubkey_hex_valid)
    }) and
    s.app_auth_events.indices().exists(i => {
      val e = s.app_auth_events[i]
      not(e.authentication_ok) and e.input.pubkey_hex_valid and
        not(e.input.structural_decode_ok) and e.dropped
    }) and
    s.app_auth_events.indices().exists(i => {
      val e = s.app_auth_events[i]
      not(e.authentication_ok) and
        e.input.inner_pubkey_bytes != e.input.mls_authenticated_sender_bytes and
        e.dropped
    })

  // P-FND-APP-KIND-01. application-messages.md L83, L98-L99: an otherwise-valid app
  // payload is not rejected merely because its event kind is unknown; an implementation
  // may support a bounded subset of NIP-88, but unsupported or invalid poll semantics
  // are ignored without rejecting otherwise-valid MLS state.
  val P_FND_APP_KIND_01 = s.app_kind_events.indices().forall(i => {
    val e = s.app_kind_events[i]
    val x = e.input
    val unsupportedOrInvalidPoll =
      x.poll_event and (not(x.poll_supported) or not(x.poll_semantics_valid))
    and {
      e.payload_accepted == x.structurally_valid,
      (not(x.kind_known) and x.structurally_valid) implies e.payload_accepted,
      unsupportedOrInvalidPoll implies e.poll_semantics_ignored,
      x.mls_state_valid implies not(e.mls_state_rejected),
      (unsupportedOrInvalidPoll and x.mls_state_valid) implies not(e.mls_state_rejected),
      e.mls_state_rejected == not(x.mls_state_valid)
    }
  })

  val NV_P_FND_APP_KIND_01 =
    s.app_kind_events.indices().exists(i => {
      val e = s.app_kind_events[i]
      val x = e.input
      x.structurally_valid and not(x.kind_known) and e.payload_accepted and
        x.mls_state_valid and not(e.mls_state_rejected)
    }) and
    s.app_kind_events.indices().exists(i => {
      val e = s.app_kind_events[i]
      val x = e.input
      x.poll_event and (not(x.poll_supported) or not(x.poll_semantics_valid)) and
        e.poll_semantics_ignored and x.mls_state_valid and not(e.mls_state_rejected)
    }) and
    s.app_kind_events.indices().exists(i => {
      val e = s.app_kind_events[i]
      val x = e.input
      not(x.structurally_valid) and not(e.payload_accepted)
    })

  // P-FND-KIND-1210-01. application-messages.md L163-L164: a client must not depend on
  // receiving a kind 1210 wire message to know group state changed; the state
  // notification is authoritative, and any derived row follows the state notification.
  val P_FND_KIND_1210_01 = s.kind_1210_events.indices().forall(i => {
    val e = s.kind_1210_events[i]
    val x = e.input
    and {
      e.group_state_change_known == x.state_notification_present,
      e.derived_notification_row == x.state_notification_present,
      (x.state_notification_present and not(x.wire_1210_received)) implies
        e.group_state_change_known,
      (x.state_notification_present and x.depends_on_wire_choice and
        not(x.wire_1210_received)) implies e.group_state_change_known,
      (not(x.state_notification_present) and x.wire_1210_received) implies
        not(e.group_state_change_known)
    }
  })

  val NV_P_FND_KIND_1210_01 =
    s.kind_1210_events.indices().exists(i => {
      val e = s.kind_1210_events[i]
      val x = e.input
      x.state_notification_present and not(x.wire_1210_received) and
        e.group_state_change_known and e.derived_notification_row
    }) and
    s.kind_1210_events.indices().exists(i => {
      val e = s.kind_1210_events[i]
      val x = e.input
      not(x.state_notification_present) and x.wire_1210_received and
        not(e.group_state_change_known) and not(e.derived_notification_row)
    })

  // P-FND-CANON-INTERP-01. canonical-encoding.md L93-L94: interpreting component bytes
  // as UTF-8 text, width-by-height, or other application values is an application
  // concern; an interpretation failure must not invalidate otherwise-valid state or
  // change its state bytes.
  val P_FND_CANON_INTERP_01 = s.interpretation_events.indices().forall(i => {
    val e = s.interpretation_events[i]
    val x = e.input
    and {
      x.valid_state implies not(e.state_invalidated),
      e.state_bytes_after == x.state_bytes_before,
      e.application_level,
      (x.valid_state and not(x.interpretation_succeeds)) implies
        (not(e.state_invalidated) and e.state_bytes_after == x.state_bytes_before and
          e.application_level)
    }
  })

  val NV_P_FND_CANON_INTERP_01 =
    s.interpretation_events.indices().exists(i => {
      val e = s.interpretation_events[i]
      val x = e.input
      x.valid_state and not(x.interpretation_succeeds) and
        not(e.state_invalidated) and e.state_bytes_after == x.state_bytes_before and
        e.application_level
    }) and
    s.interpretation_events.indices().exists(i => {
      val e = s.interpretation_events[i]
      val x = e.input
      x.valid_state and x.interpretation_succeeds and not(e.state_invalidated) and
        x.interpretation_kind == "utf8_text"
    }) and
    s.interpretation_events.indices().exists(i => {
      val e = s.interpretation_events[i]
      val x = e.input
      x.valid_state and not(x.interpretation_succeeds) and
        x.interpretation_kind == "width_height_pair" and not(e.state_invalidated)
    })

  // P-FND-MLS-PROFILE-01. mls-protocol.md L111-L112: the current component profile
  // rejects AppEphemeral proposals and GroupContext safe_aad.
  val P_FND_MLS_PROFILE_01 = s.profile_events.indices().forall(i => {
    val e = s.profile_events[i]
    val x = e.input
    val mustReject = x.feature_kind == "app_ephemeral_proposal" or
      x.feature_kind == "safe_aad"
    and {
      e.profile_rejects == mustReject,
      e.rejected == mustReject,
      e.accepted == (x.profile_choice and not(mustReject)),
      mustReject implies not(e.accepted),
      mustReject implies e.rejected
    }
  })

  val NV_P_FND_MLS_PROFILE_01 =
    s.profile_events.indices().exists(i => {
      val e = s.profile_events[i]
      val x = e.input
      x.feature_kind == "app_ephemeral_proposal" and e.profile_rejects and
        e.rejected and not(e.accepted)
    }) and
    s.profile_events.indices().exists(i => {
      val e = s.profile_events[i]
      val x = e.input
      x.feature_kind == "safe_aad" and e.profile_rejects and
        e.rejected and not(e.accepted)
    }) and
    s.profile_events.indices().exists(i => {
      val e = s.profile_events[i]
      val x = e.input
      x.feature_kind == "app_data_update" and not(e.profile_rejects) and
        e.accepted and not(e.rejected)
    })

  // P-FND-TRANSPORT-BRANCH-01. wire-envelopes.md L27-L28, principles.md L129-L130 and
  // protocol-core/README.md L82-L83: transport arrival order, transport timestamps,
  // outer transport/event ids, fetch order, subscription order, local receive order
  // and which transport source delivered first must never choose the canonical branch.
  val P_FND_TRANSPORT_BRANCH_01 = s.transport_branch_events.indices().forall(i => {
    val e = s.transport_branch_events[i]
    val x = e.input
    and {
      e.selected_branch == x.canonical_policy_pref,
      e.chosen_by_policy,
      not(e.chosen_by_transport),
      (x.arrival_order_pref != x.canonical_policy_pref) implies
        e.selected_branch != x.arrival_order_pref,
      (x.timestamp_pref != x.canonical_policy_pref) implies
        e.selected_branch != x.timestamp_pref,
      (x.outer_event_id_pref != x.canonical_policy_pref) implies
        e.selected_branch != x.outer_event_id_pref,
      (x.fetch_order_pref != x.canonical_policy_pref) implies
        e.selected_branch != x.fetch_order_pref,
      (x.subscription_order_pref != x.canonical_policy_pref) implies
        e.selected_branch != x.subscription_order_pref,
      (x.local_receive_order_pref != x.canonical_policy_pref) implies
        e.selected_branch != x.local_receive_order_pref,
      (x.transport_source_pref != x.canonical_policy_pref) implies
        e.selected_branch != x.transport_source_pref
    }
  })

  val NV_P_FND_TRANSPORT_BRANCH_01 =
    s.transport_branch_events.indices().exists(i => {
      val e = s.transport_branch_events[i]
      val x = e.input
      x.arrival_order_pref != x.canonical_policy_pref and
        x.timestamp_pref != x.canonical_policy_pref and
        x.outer_event_id_pref != x.canonical_policy_pref and
        x.fetch_order_pref != x.canonical_policy_pref and
        x.subscription_order_pref != x.canonical_policy_pref and
        x.local_receive_order_pref != x.canonical_policy_pref and
        x.transport_source_pref != x.canonical_policy_pref and
        e.selected_branch == x.canonical_policy_pref and e.chosen_by_policy and
        not(e.chosen_by_transport)
    })

  // P-FND-REDUNDANT-DELIVERY-01. README.md L24-L25, principles.md L18 and
  // wire-envelopes.md L43-L48: a transport binding used for required Marmot group
  // delivery must support redundant publication over independently selectable targets
  // (unless a non-required optional acceleration transport states the exemption), one
  // successful target may satisfy publish-before-apply when the binding says so, but
  // that success must never silently cancel required first-attempt fanout.
  val P_FND_REDUNDANT_DELIVERY_01 = s.redundant_events.indices().forall(i => {
    val e = s.redundant_events[i]
    val x = e.input
    val compliantExpected =
      if (x.required_group_delivery)
        x.binding_supports_redundant and x.independently_selectable_targets >= 2
      else
        x.optional_acceleration_exempt or
          (x.binding_supports_redundant and x.independently_selectable_targets >= 2)
    val satisfiedExpected =
      if (x.binding_declares_one_target_satisfies)
        x.successful_targets >= 1
      else
        x.successful_targets >= x.required_first_attempt_fanout
    and {
      e.binding_compliant == compliantExpected,
      e.publish_obligation_satisfied == satisfiedExpected,
      (x.binding_declares_one_target_satisfies and x.successful_targets >= 1) implies
        e.publish_obligation_satisfied,
      not(e.additional_fanout_cancelled),
      e.first_attempt_targets_after == x.required_first_attempt_fanout,
      (x.binding_declares_one_target_satisfies and x.successful_targets >= 1 and
        x.required_first_attempt_fanout > x.successful_targets and
        x.one_success_cancels_fanout_choice) implies
        (not(e.additional_fanout_cancelled) and
          e.first_attempt_targets_after == x.required_first_attempt_fanout),
      (x.required_group_delivery and x.binding_supports_redundant and
        x.independently_selectable_targets >= 2) implies e.binding_compliant,
      (x.required_group_delivery and not(x.binding_supports_redundant)) implies
        not(e.binding_compliant),
      (x.required_group_delivery and x.independently_selectable_targets < 2) implies
        not(e.binding_compliant),
      (not(x.required_group_delivery) and x.optional_acceleration_exempt) implies
        e.binding_compliant
    }
  })

  val NV_P_FND_REDUNDANT_DELIVERY_01 =
    s.redundant_events.indices().exists(i => {
      val e = s.redundant_events[i]
      val x = e.input
      x.required_group_delivery and e.binding_compliant and
        x.binding_declares_one_target_satisfies and x.successful_targets >= 1 and
        e.publish_obligation_satisfied and not(e.additional_fanout_cancelled)
    }) and
    s.redundant_events.indices().exists(i => {
      val e = s.redundant_events[i]
      val x = e.input
      x.required_group_delivery and x.binding_declares_one_target_satisfies and
        x.successful_targets >= 1 and
        x.required_first_attempt_fanout > x.successful_targets and
        x.one_success_cancels_fanout_choice and
        not(e.additional_fanout_cancelled) and
        e.first_attempt_targets_after == x.required_first_attempt_fanout
    }) and
    s.redundant_events.indices().exists(i => {
      val e = s.redundant_events[i]
      val x = e.input
      x.required_group_delivery and not(e.binding_compliant)
    }) and
    s.redundant_events.indices().exists(i => {
      val e = s.redundant_events[i]
      val x = e.input
      not(x.required_group_delivery) and x.optional_acceleration_exempt and
        e.binding_compliant
    })

  // P-FND-MESSAGE-ID-01. wire-envelopes.md L54-L55: a Marmot message id is defined
  // over the recovered MLS security bytes (never the transport envelope, outer id,
  // transport source or inner app payload id), so transport copies of the same MLS
  // message produce the same id.
  val P_FND_MESSAGE_ID_01 = and {
    s.message_id_events.indices().forall(i => {
      val e = s.message_id_events[i]
      val x = e.input
      val expected = x.mls_message_bytes * 31 + 7
      and {
        e.message_id == expected,
        e.defined_over_mls_bytes,
        not(e.transport_used),
        x.define_over_transport_choice implies e.message_id == expected
      }
    }),
    s.message_id_events.indices().forall(i =>
      s.message_id_events.indices().forall(j => {
        val a = s.message_id_events[i]
        val b = s.message_id_events[j]
        (a.input.mls_message_bytes == b.input.mls_message_bytes) implies
          (a.message_id == b.message_id)
      }))
  }

  val NV_P_FND_MESSAGE_ID_01 =
    s.message_id_events.indices().exists(i =>
      s.message_id_events.indices().exists(j => {
        val a = s.message_id_events[i]
        val b = s.message_id_events[j]
        i < j and
          a.input.mls_message_bytes == b.input.mls_message_bytes and
          a.input.envelope_id != b.input.envelope_id and
          a.input.inner_payload_id != b.input.inner_payload_id and
          a.input.transport_evidence_id != b.input.transport_evidence_id and
          a.message_id == b.message_id and
          a.defined_over_mls_bytes and not(a.transport_used)
      })) and
    s.message_id_events.indices().exists(i => {
      val e = s.message_id_events[i]
      e.input.define_over_transport_choice and e.defined_over_mls_bytes and
        not(e.transport_used) and
        e.message_id == e.input.mls_message_bytes * 31 + 7
    })

  // P-FND-RESTART-EQUIV-01. conformance.md L48-L50: a restarted client may expose a
  // longer PendingPublish, Merging, Recovering or Blocked interval, but after required
  // work completes its canonical snapshot equals the uninterrupted reference snapshot.
  val P_FND_RESTART_EQUIV_01 = s.restart_equiv_events.indices().forall(i => {
    val e = s.restart_equiv_events[i]
    val x = e.input
    val allowedKind = x.transitional_kind == "PendingPublish" or
      x.transitional_kind == "Merging" or x.transitional_kind == "Recovering" or
      x.transitional_kind == "Blocked"
    val expectedInterval = x.restarted and x.exposes_transitional_interval and allowedKind
    val expectedSnapshot =
      if (x.required_work_complete) x.reference_snapshot else x.snapshot_before_completion
    and {
      e.interval_may_be_longer == expectedInterval,
      e.snapshot_after == expectedSnapshot,
      (x.restarted and x.exposes_transitional_interval and allowedKind) implies
        e.interval_may_be_longer,
      x.required_work_complete implies e.snapshot_after == x.reference_snapshot,
      x.required_work_complete implies e.snapshot_matches_reference,
      e.snapshot_matches_reference == (e.snapshot_after == x.reference_snapshot)
    }
  })

  val NV_P_FND_RESTART_EQUIV_01 =
    s.restart_equiv_events.indices().exists(i => {
      val e = s.restart_equiv_events[i]
      val x = e.input
      e.interval_may_be_longer and not(x.required_work_complete) and
        e.snapshot_after == x.snapshot_before_completion and
        not(e.snapshot_matches_reference)
    }) and
    s.restart_equiv_events.indices().exists(i => {
      val e = s.restart_equiv_events[i]
      val x = e.input
      x.required_work_complete and
        e.snapshot_after == x.reference_snapshot and e.snapshot_matches_reference
    })

  // P-FND-RESTART-PRESERVE-01. conformance.md L85-L87: recovery preserves the outbound
  // gate, never mints a second divergent G_new, preserves rejected KeyPackage and
  // resumption_psk_secret state across restarts, and reconstructs the required
  // effective notification or tombstone without a duplicate effect.
  val P_FND_RESTART_PRESERVE_01 = s.restart_preserve_events.indices().forall(i => {
    val e = s.restart_preserve_events[i]
    val x = e.input
    val requiredEffect =
      (x.required_effect_kind == "notification" or
        x.required_effect_kind == "tombstone") and x.required_effect_before
    and {
      e.outbound_gate_after == x.outbound_gate_before,
      e.outbound_gate_preserved,
      e.g_new_after == x.g_new_before,
      e.no_second_divergent_g_new,
      x.second_g_new_mint_attempt implies e.g_new_after == x.g_new_before,
      e.rejected_keypackage_after == x.rejected_keypackage_before,
      e.rejected_keypackage_preserved,
      e.resumption_secret_after == x.resumption_secret_before,
      e.resumption_secret_preserved,
      requiredEffect implies (e.effect_reconstructed and not(e.duplicate_effect)),
      not(e.duplicate_effect)
    }
  })

  val NV_P_FND_RESTART_PRESERVE_01 =
    s.restart_preserve_events.indices().exists(i => {
      val e = s.restart_preserve_events[i]
      val x = e.input
      x.second_g_new_mint_attempt and e.outbound_gate_preserved and
        e.no_second_divergent_g_new and e.rejected_keypackage_preserved and
        e.resumption_secret_preserved and
        x.required_effect_kind == "notification" and e.effect_reconstructed and
        not(e.duplicate_effect)
    }) and
    s.restart_preserve_events.indices().exists(i => {
      val e = s.restart_preserve_events[i]
      val x = e.input
      x.required_effect_kind == "tombstone" and e.effect_reconstructed and
        not(e.duplicate_effect) and e.g_new_after == x.g_new_before
    }) and
    s.restart_preserve_events.indices().exists(i => {
      val e = s.restart_preserve_events[i]
      val x = e.input
      x.restart_point == "stable_no_effect" and
        x.required_effect_kind == "none" and not(e.effect_reconstructed)
    })

  run PropertyWitness_P_FND_APP_AUTH_01 = init
    .then(attemptAppAuth(AppAuthChoices.nth(0)))
    .then(attemptAppAuth(AppAuthChoices.nth(1)))
    .then(attemptAppAuth(AppAuthChoices.nth(2)))
    .then(attemptAppAuth(AppAuthChoices.nth(3)))
    .then(attemptAppAuth(AppAuthChoices.nth(4)))
    .expect(P_FND_APP_AUTH_01 and NV_P_FND_APP_AUTH_01 and
      s.app_auth_events[0].authentication_ok and s.app_auth_events[0].delivered and
      s.app_auth_events[0].rendered and not(s.app_auth_events[0].dropped) and
      s.app_auth_events[1].authentication_ok and s.app_auth_events[1].delivered and
      not(s.app_auth_events[2].authentication_ok) and s.app_auth_events[2].dropped and
      not(s.app_auth_events[2].delivered) and not(s.app_auth_events[2].rendered) and
      not(s.app_auth_events[3].authentication_ok) and s.app_auth_events[3].dropped and
      not(s.app_auth_events[4].authentication_ok) and s.app_auth_events[4].dropped)

  run PropertyWitness_P_FND_APP_KIND_01 = init
    .then(attemptAppKind(AppKindChoices.nth(0)))
    .then(attemptAppKind(AppKindChoices.nth(1)))
    .then(attemptAppKind(AppKindChoices.nth(2)))
    .then(attemptAppKind(AppKindChoices.nth(3)))
    .then(attemptAppKind(AppKindChoices.nth(4)))
    .then(attemptAppKind(AppKindChoices.nth(5)))
    .expect(P_FND_APP_KIND_01 and NV_P_FND_APP_KIND_01 and
      s.app_kind_events[0].payload_accepted and
      s.app_kind_events[1].payload_accepted and
      not(s.app_kind_events[1].input.kind_known) and
      s.app_kind_events[2].poll_semantics_ignored and
      not(s.app_kind_events[2].mls_state_rejected) and
      s.app_kind_events[3].poll_semantics_ignored and
      not(s.app_kind_events[3].mls_state_rejected) and
      not(s.app_kind_events[4].payload_accepted) and
      s.app_kind_events[5].mls_state_rejected and
      s.app_kind_events[5].poll_semantics_ignored)

  run PropertyWitness_P_FND_KIND_1210_01 = init
    .then(attemptKind1210(Kind1210Choices.nth(0)))
    .then(attemptKind1210(Kind1210Choices.nth(1)))
    .then(attemptKind1210(Kind1210Choices.nth(2)))
    .then(attemptKind1210(Kind1210Choices.nth(3)))
    .expect(P_FND_KIND_1210_01 and NV_P_FND_KIND_1210_01 and
      s.kind_1210_events[0].group_state_change_known and
      s.kind_1210_events[0].derived_notification_row and
      not(s.kind_1210_events[0].input.wire_1210_received) and
      not(s.kind_1210_events[1].group_state_change_known) and
      not(s.kind_1210_events[1].derived_notification_row) and
      s.kind_1210_events[1].input.wire_1210_received and
      s.kind_1210_events[2].group_state_change_known and
      not(s.kind_1210_events[3].group_state_change_known))

  run PropertyWitness_P_FND_CANON_INTERP_01 = init
    .then(attemptInterpretation(InterpretationChoices.nth(0)))
    .then(attemptInterpretation(InterpretationChoices.nth(1)))
    .then(attemptInterpretation(InterpretationChoices.nth(2)))
    .then(attemptInterpretation(InterpretationChoices.nth(3)))
    .expect(P_FND_CANON_INTERP_01 and NV_P_FND_CANON_INTERP_01 and
      not(s.interpretation_events[0].state_invalidated) and
      s.interpretation_events[0].state_bytes_after == 100 and
      s.interpretation_events[0].application_level and
      not(s.interpretation_events[1].state_invalidated) and
      s.interpretation_events[1].state_bytes_after == 100 and
      not(s.interpretation_events[2].state_invalidated) and
      s.interpretation_events[2].input.interpretation_succeeds)

  run PropertyWitness_P_FND_MLS_PROFILE_01 = init
    .then(attemptProfile(ProfileChoices.nth(0)))
    .then(attemptProfile(ProfileChoices.nth(1)))
    .then(attemptProfile(ProfileChoices.nth(2)))
    .then(attemptProfile(ProfileChoices.nth(3)))
    .then(attemptProfile(ProfileChoices.nth(4)))
    .expect(P_FND_MLS_PROFILE_01 and NV_P_FND_MLS_PROFILE_01 and
      s.profile_events[0].profile_rejects and s.profile_events[0].rejected and
      not(s.profile_events[0].accepted) and
      s.profile_events[1].profile_rejects and not(s.profile_events[1].accepted) and
      s.profile_events[2].profile_rejects and s.profile_events[2].rejected and
      not(s.profile_events[2].accepted) and
      not(s.profile_events[3].profile_rejects) and
      s.profile_events[3].accepted and not(s.profile_events[3].rejected) and
      not(s.profile_events[4].accepted))

  run PropertyWitness_P_FND_TRANSPORT_BRANCH_01 = init
    .then(attemptTransportBranch(TransportBranchChoices.nth(0)))
    .then(attemptTransportBranch(TransportBranchChoices.nth(1)))
    .then(attemptTransportBranch(TransportBranchChoices.nth(2)))
    .expect(P_FND_TRANSPORT_BRANCH_01 and NV_P_FND_TRANSPORT_BRANCH_01 and
      s.transport_branch_events[0].selected_branch == 1 and
      s.transport_branch_events[0].chosen_by_policy and
      not(s.transport_branch_events[0].chosen_by_transport) and
      s.transport_branch_events[1].selected_branch == 2 and
      not(s.transport_branch_events[1].chosen_by_transport) and
      s.transport_branch_events[2].selected_branch == 3 and
      s.transport_branch_events[2].chosen_by_policy)

  run PropertyWitness_P_FND_REDUNDANT_DELIVERY_01 = init
    .then(attemptRedundant(RedundantChoices.nth(0)))
    .then(attemptRedundant(RedundantChoices.nth(1)))
    .then(attemptRedundant(RedundantChoices.nth(2)))
    .then(attemptRedundant(RedundantChoices.nth(3)))
    .then(attemptRedundant(RedundantChoices.nth(4)))
    .then(attemptRedundant(RedundantChoices.nth(5)))
    .expect(P_FND_REDUNDANT_DELIVERY_01 and NV_P_FND_REDUNDANT_DELIVERY_01 and
      s.redundant_events[0].binding_compliant and
      s.redundant_events[0].publish_obligation_satisfied and
      not(s.redundant_events[0].additional_fanout_cancelled) and
      s.redundant_events[0].first_attempt_targets_after == 3 and
      not(s.redundant_events[1].binding_compliant) and
      not(s.redundant_events[2].binding_compliant) and
      s.redundant_events[3].binding_compliant and
      s.redundant_events[4].publish_obligation_satisfied and
      not(s.redundant_events[5].publish_obligation_satisfied))

  run PropertyWitness_P_FND_MESSAGE_ID_01 = init
    .then(attemptMessageId(MessageIdChoices.nth(0)))
    .then(attemptMessageId(MessageIdChoices.nth(1)))
    .then(attemptMessageId(MessageIdChoices.nth(2)))
    .expect(P_FND_MESSAGE_ID_01 and NV_P_FND_MESSAGE_ID_01 and
      s.message_id_events[0].message_id == 3107 and
      s.message_id_events[1].message_id == 3107 and
      s.message_id_events[2].message_id == 6207 and
      s.message_id_events[0].defined_over_mls_bytes and
      not(s.message_id_events[0].transport_used) and
      s.message_id_events[1].defined_over_mls_bytes and
      not(s.message_id_events[1].transport_used))

  run PropertyWitness_P_FND_RESTART_EQUIV_01 = init
    .then(attemptRestartEquiv(RestartEquivChoices.nth(0)))
    .then(attemptRestartEquiv(RestartEquivChoices.nth(1)))
    .then(attemptRestartEquiv(RestartEquivChoices.nth(2)))
    .then(attemptRestartEquiv(RestartEquivChoices.nth(3)))
    .then(attemptRestartEquiv(RestartEquivChoices.nth(4)))
    .then(attemptRestartEquiv(RestartEquivChoices.nth(5)))
    .expect(P_FND_RESTART_EQUIV_01 and NV_P_FND_RESTART_EQUIV_01 and
      s.restart_equiv_events[0].interval_may_be_longer and
      not(s.restart_equiv_events[0].input.required_work_complete) and
      s.restart_equiv_events[0].snapshot_after == 17 and
      s.restart_equiv_events[1].interval_may_be_longer and
      s.restart_equiv_events[1].input.required_work_complete and
      s.restart_equiv_events[1].snapshot_after == 42 and
      s.restart_equiv_events[1].snapshot_matches_reference and
      s.restart_equiv_events[3].interval_may_be_longer and
      not(s.restart_equiv_events[4].interval_may_be_longer) and
      s.restart_equiv_events[4].snapshot_after == 42 and
      not(s.restart_equiv_events[5].interval_may_be_longer))

  run PropertyWitness_P_FND_RESTART_PRESERVE_01 = init
    .then(attemptRestartPreserve(RestartPreserveChoices.nth(0)))
    .then(attemptRestartPreserve(RestartPreserveChoices.nth(1)))
    .then(attemptRestartPreserve(RestartPreserveChoices.nth(2)))
    .expect(P_FND_RESTART_PRESERVE_01 and NV_P_FND_RESTART_PRESERVE_01 and
      s.restart_preserve_events[0].outbound_gate_after and
      s.restart_preserve_events[0].outbound_gate_preserved and
      s.restart_preserve_events[0].g_new_after == 7 and
      s.restart_preserve_events[0].no_second_divergent_g_new and
      s.restart_preserve_events[0].rejected_keypackage_preserved and
      s.restart_preserve_events[0].resumption_secret_preserved and
      s.restart_preserve_events[0].effect_reconstructed and
      not(s.restart_preserve_events[0].duplicate_effect) and
      s.restart_preserve_events[1].effect_reconstructed and
      not(s.restart_preserve_events[1].duplicate_effect) and
      not(s.restart_preserve_events[2].effect_reconstructed) and
      not(s.restart_preserve_events[2].duplicate_effect))
}
