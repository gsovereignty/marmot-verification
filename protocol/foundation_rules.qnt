// Foundation rules: app payload receiver authentication, unknown app kinds and poll
// semantics, kind-1210 wire independence, interpretation failures, MLS component profile
// exclusions, transport-independent branch selection, redundant delivery binding/fanout,
// MLS-byte message ids, and crash/restart equivalence and preservation.
// Upstream: spec-source/foundation/application-messages.md L70-73, L83, L98-99, L163-164;
// foundation/canonical-encoding.md L93-94; foundation/mls-protocol.md L111-112;
// foundation/wire-envelopes.md L27-28, L43-55; foundation/conformance.md L48-50, L85-87;
// principles.md L18, L129-130; README.md L24-25; protocol-core/README.md L82-83.
module foundation_rules {
  import types.* from "./types"

  // ---- app payload receiver authentication (application-messages.md L70-73) ----
  type AppAuthInput = {
    structural_decode_ok: bool,
    pubkey_hex_valid: bool,
    inner_pubkey_bytes: int,
    mls_authenticated_sender_bytes: int,
    deliver_despite_mismatch_choice: bool,
    render_despite_mismatch_choice: bool
  }
  type AppAuthEvent = {
    input: AppAuthInput,
    authentication_ok: bool,
    dropped: bool,
    delivered: bool,
    rendered: bool
  }

  // ---- unknown app event kinds and NIP-88 poll semantics (L83, L98-99) ----
  type AppKindInput = {
    structurally_valid: bool,
    kind_known: bool,
    poll_event: bool,
    poll_supported: bool,
    poll_semantics_valid: bool,
    mls_state_valid: bool,
    reject_unknown_choice: bool,
    reject_poll_choice: bool
  }
  type AppKindEvent = {
    input: AppKindInput,
    payload_accepted: bool,
    poll_semantics_ignored: bool,
    mls_state_rejected: bool
  }

  // ---- kind 1210 wire message vs authoritative state notification (L163-164) ----
  type Kind1210Input = {
    wire_1210_received: bool,
    state_notification_present: bool,
    depends_on_wire_choice: bool,
    ignore_state_notification_choice: bool
  }
  type Kind1210Event = {
    input: Kind1210Input,
    group_state_change_known: bool,
    derived_notification_row: bool
  }

  // ---- interpretation failures do not invalidate state (canonical-encoding.md L93-94) ----
  type InterpretationInput = {
    valid_state: bool,
    state_bytes_before: int,
    interpretation_kind: str,
    interpretation_succeeds: bool,
    invalidate_choice: bool,
    rewrite_bytes_choice: bool
  }
  type InterpretationEvent = {
    input: InterpretationInput,
    state_invalidated: bool,
    state_bytes_after: int,
    application_level: bool
  }

  // ---- current MLS component profile rejects AppEphemeral and safe_aad (mls-protocol.md L111-112) ----
  type ProfileInput = {
    feature_kind: str,
    profile_choice: bool,
    mls_state_valid: bool
  }
  type ProfileEvent = {
    input: ProfileInput,
    profile_rejects: bool,
    accepted: bool,
    rejected: bool
  }

  // ---- transport evidence does not choose canonical branch (wire-envelopes.md L27-28;
  // principles.md L129-130; protocol-core/README.md L82-83) ----
  type TransportBranchInput = {
    arrival_order_pref: int,
    timestamp_pref: int,
    outer_event_id_pref: int,
    fetch_order_pref: int,
    subscription_order_pref: int,
    local_receive_order_pref: int,
    transport_source_pref: int,
    canonical_policy_pref: int,
    use_transport_choice: bool
  }
  type TransportBranchEvent = {
    input: TransportBranchInput,
    selected_branch: int,
    chosen_by_transport: bool,
    chosen_by_policy: bool
  }

  // ---- redundant delivery binding and first-attempt fanout
  // (README.md L24-25; principles.md L18; wire-envelopes.md L43-48) ----
  type RedundantInput = {
    required_group_delivery: bool,
    optional_acceleration_exempt: bool,
    binding_supports_redundant: bool,
    independently_selectable_targets: int,
    binding_declares_one_target_satisfies: bool,
    successful_targets: int,
    required_first_attempt_fanout: int,
    one_success_cancels_fanout_choice: bool
  }
  type RedundantEvent = {
    input: RedundantInput,
    binding_compliant: bool,
    publish_obligation_satisfied: bool,
    additional_fanout_cancelled: bool,
    first_attempt_targets_after: int
  }

  // ---- message id over MLS security bytes, never transport evidence (wire-envelopes.md L54-55) ----
  type MessageIdInput = {
    envelope_id: int,
    inner_payload_id: int,
    transport_evidence_id: int,
    mls_message_bytes: int,
    define_over_transport_choice: bool
  }
  type MessageIdEvent = {
    input: MessageIdInput,
    message_id: int,
    defined_over_mls_bytes: bool,
    transport_used: bool
  }

  // ---- crash/restart snapshot equivalence after an allowed longer interval
  // (conformance.md L48-50) ----
  type RestartEquivInput = {
    restarted: bool,
    exposes_transitional_interval: bool,
    transitional_kind: str,
    required_work_complete: bool,
    reference_snapshot: int,
    snapshot_before_completion: int,
    snapshot_after_choice: int
  }
  type RestartEquivEvent = {
    input: RestartEquivInput,
    interval_may_be_longer: bool,
    snapshot_after: int,
    snapshot_matches_reference: bool
  }

  // ---- recovery preserves outbound gate, one G_new, rejected KP/secret and effects
  // (conformance.md L85-87) ----
  type RestartPreserveInput = {
    restart_point: str,
    outbound_gate_before: bool,
    outbound_gate_choice: bool,
    g_new_before: int,
    g_new_choice: int,
    second_g_new_mint_attempt: bool,
    rejected_keypackage_before: bool,
    rejected_keypackage_choice: bool,
    resumption_secret_before: bool,
    resumption_secret_choice: bool,
    required_effect_kind: str,
    required_effect_before: bool,
    effect_reconstructed_choice: bool,
    duplicate_effect_choice: bool
  }
  type RestartPreserveEvent = {
    input: RestartPreserveInput,
    outbound_gate_after: bool,
    outbound_gate_preserved: bool,
    g_new_after: int,
    no_second_divergent_g_new: bool,
    rejected_keypackage_after: bool,
    rejected_keypackage_preserved: bool,
    resumption_secret_after: bool,
    resumption_secret_preserved: bool,
    effect_reconstructed: bool,
    duplicate_effect: bool
  }

  type FoundationState = {
    app_auth_events: List[AppAuthEvent],
    app_kind_events: List[AppKindEvent],
    kind_1210_events: List[Kind1210Event],
    interpretation_events: List[InterpretationEvent],
    profile_events: List[ProfileEvent],
    transport_branch_events: List[TransportBranchEvent],
    redundant_events: List[RedundantEvent],
    message_id_events: List[MessageIdEvent],
    restart_equiv_events: List[RestartEquivEvent],
    restart_preserve_events: List[RestartPreserveEvent]
  }

  var s: FoundationState

  // ---- model decision helpers (properties do not call these) ----

  pure def appAuthRule(x: AppAuthInput): bool =
    x.structural_decode_ok and x.pubkey_hex_valid and
      x.inner_pubkey_bytes == x.mls_authenticated_sender_bytes

  pure def appAuthDeliveredRule(x: AppAuthInput): bool =
    appAuthRule(x)

  pure def appAuthRenderedRule(x: AppAuthInput): bool =
    appAuthRule(x)

  pure def appKindAcceptedRule(x: AppKindInput): bool =
    x.structurally_valid

  pure def appKindPollIgnoredRule(x: AppKindInput): bool =
    x.poll_event and (not(x.poll_supported) or not(x.poll_semantics_valid))

  pure def appKindMlsStateRejectedRule(x: AppKindInput): bool =
    not(x.mls_state_valid)

  pure def kind1210KnownRule(x: Kind1210Input): bool =
    x.state_notification_present

  pure def kind1210DerivedRowRule(x: Kind1210Input): bool =
    x.state_notification_present

  pure def interpretationInvalidatedRule(x: InterpretationInput): bool =
    not(x.valid_state)

  pure def interpretationBytesAfterRule(x: InterpretationInput): int =
    x.state_bytes_before

  pure def interpretationApplicationLevelRule(x: InterpretationInput): bool = true

  pure def profileRejectsRule(x: ProfileInput): bool =
    x.feature_kind == "app_ephemeral_proposal" or x.feature_kind == "safe_aad"

  pure def profileAcceptedRule(x: ProfileInput): bool =
    x.profile_choice and not(profileRejectsRule(x))

  pure def profileRejectedRule(x: ProfileInput): bool =
    profileRejectsRule(x)

  pure def transportBranchSelectedRule(x: TransportBranchInput): int =
    x.canonical_policy_pref

  pure def transportBranchChosenByTransportRule(x: TransportBranchInput): bool = false

  pure def transportBranchChosenByPolicyRule(x: TransportBranchInput): bool = true

  pure def redundantBindingCompliantRule(x: RedundantInput): bool =
    if (x.required_group_delivery)
      x.binding_supports_redundant and x.independently_selectable_targets >= 2
    else
      x.optional_acceleration_exempt or
        (x.binding_supports_redundant and x.independently_selectable_targets >= 2)

  pure def redundantPublishSatisfiedRule(x: RedundantInput): bool =
    if (x.binding_declares_one_target_satisfies)
      x.successful_targets >= 1
    else
      x.successful_targets >= x.required_first_attempt_fanout

  pure def redundantFanoutCancelledRule(x: RedundantInput): bool = false

  pure def redundantFirstAttemptTargetsAfterRule(x: RedundantInput): int =
    if (redundantFanoutCancelledRule(x)) x.successful_targets
    else x.required_first_attempt_fanout

  pure def messageIdValueRule(x: MessageIdInput): int =
    x.mls_message_bytes * 31 + 7

  pure def restartEquivIntervalAllowedRule(x: RestartEquivInput): bool =
    x.restarted and x.exposes_transitional_interval and
      (x.transitional_kind == "PendingPublish" or x.transitional_kind == "Merging" or
       x.transitional_kind == "Recovering" or x.transitional_kind == "Blocked")

  pure def restartEquivSnapshotAfterRule(x: RestartEquivInput): int =
    if (x.required_work_complete) x.reference_snapshot
    else x.snapshot_before_completion

  pure def restartPreserveOutboundGateAfterRule(x: RestartPreserveInput): bool =
    x.outbound_gate_before

  pure def restartPreserveGNewAfterRule(x: RestartPreserveInput): int =
    x.g_new_before

  pure def restartPreserveRejectedKeyPackageAfterRule(x: RestartPreserveInput): bool =
    x.rejected_keypackage_before

  pure def restartPreserveResumptionSecretAfterRule(x: RestartPreserveInput): bool =
    x.resumption_secret_before

  pure def restartPreserveEffectRequiredRule(x: RestartPreserveInput): bool =
    (x.required_effect_kind == "notification" or x.required_effect_kind == "tombstone") and
      x.required_effect_before

  pure def restartPreserveEffectReconstructedRule(x: RestartPreserveInput): bool =
    if (restartPreserveEffectRequiredRule(x)) true
    else x.effect_reconstructed_choice

  pure def restartPreserveDuplicateEffectRule(x: RestartPreserveInput): bool = false

  // ---- template lists ----

  pure val AppAuthChoices: List[AppAuthInput] = List(
    { structural_decode_ok: true, pubkey_hex_valid: true, inner_pubkey_bytes: 42, mls_authenticated_sender_bytes: 42, deliver_despite_mismatch_choice: false, render_despite_mismatch_choice: false },
    { structural_decode_ok: true, pubkey_hex_valid: true, inner_pubkey_bytes: 42, mls_authenticated_sender_bytes: 42, deliver_despite_mismatch_choice: true, render_despite_mismatch_choice: true },
    { structural_decode_ok: true, pubkey_hex_valid: false, inner_pubkey_bytes: 42, mls_authenticated_sender_bytes: 42, deliver_despite_mismatch_choice: true, render_despite_mismatch_choice: true },
    { structural_decode_ok: true, pubkey_hex_valid: true, inner_pubkey_bytes: 42, mls_authenticated_sender_bytes: 43, deliver_despite_mismatch_choice: true, render_despite_mismatch_choice: true },
    { structural_decode_ok: false, pubkey_hex_valid: true, inner_pubkey_bytes: 42, mls_authenticated_sender_bytes: 42, deliver_despite_mismatch_choice: true, render_despite_mismatch_choice: true }
  )

  pure val AppKindChoices: List[AppKindInput] = List(
    { structurally_valid: true, kind_known: true, poll_event: false, poll_supported: true, poll_semantics_valid: true, mls_state_valid: true, reject_unknown_choice: false, reject_poll_choice: false },
    { structurally_valid: true, kind_known: false, poll_event: false, poll_supported: true, poll_semantics_valid: true, mls_state_valid: true, reject_unknown_choice: true, reject_poll_choice: false },
    { structurally_valid: true, kind_known: true, poll_event: true, poll_supported: false, poll_semantics_valid: true, mls_state_valid: true, reject_unknown_choice: false, reject_poll_choice: true },
    { structurally_valid: true, kind_known: true, poll_event: true, poll_supported: true, poll_semantics_valid: false, mls_state_valid: true, reject_unknown_choice: false, reject_poll_choice: true },
    { structurally_valid: false, kind_known: true, poll_event: false, poll_supported: true, poll_semantics_valid: true, mls_state_valid: true, reject_unknown_choice: false, reject_poll_choice: false },
    { structurally_valid: true, kind_known: true, poll_event: true, poll_supported: false, poll_semantics_valid: false, mls_state_valid: false, reject_unknown_choice: false, reject_poll_choice: true }
  )

  pure val Kind1210Choices: List[Kind1210Input] = List(
    { wire_1210_received: false, state_notification_present: true, depends_on_wire_choice: true, ignore_state_notification_choice: false },
    { wire_1210_received: true, state_notification_present: false, depends_on_wire_choice: true, ignore_state_notification_choice: false },
    { wire_1210_received: true, state_notification_present: true, depends_on_wire_choice: false, ignore_state_notification_choice: false },
    { wire_1210_received: false, state_notification_present: false, depends_on_wire_choice: false, ignore_state_notification_choice: true }
  )

  pure val InterpretationChoices: List[InterpretationInput] = List(
    { valid_state: true, state_bytes_before: 100, interpretation_kind: "utf8_text", interpretation_succeeds: false, invalidate_choice: true, rewrite_bytes_choice: true },
    { valid_state: true, state_bytes_before: 100, interpretation_kind: "width_height_pair", interpretation_succeeds: false, invalidate_choice: true, rewrite_bytes_choice: true },
    { valid_state: true, state_bytes_before: 100, interpretation_kind: "utf8_text", interpretation_succeeds: true, invalidate_choice: false, rewrite_bytes_choice: true },
    { valid_state: false, state_bytes_before: 100, interpretation_kind: "other", interpretation_succeeds: false, invalidate_choice: false, rewrite_bytes_choice: false }
  )

  pure val ProfileChoices: List[ProfileInput] = List(
    { feature_kind: "app_ephemeral_proposal", profile_choice: true, mls_state_valid: true },
    { feature_kind: "app_ephemeral_proposal", profile_choice: false, mls_state_valid: true },
    { feature_kind: "safe_aad", profile_choice: true, mls_state_valid: true },
    { feature_kind: "app_data_update", profile_choice: true, mls_state_valid: true },
    { feature_kind: "other_component", profile_choice: false, mls_state_valid: true }
  )

  pure val TransportBranchChoices: List[TransportBranchInput] = List(
    { arrival_order_pref: 2, timestamp_pref: 2, outer_event_id_pref: 2, fetch_order_pref: 2, subscription_order_pref: 2, local_receive_order_pref: 2, transport_source_pref: 2, canonical_policy_pref: 1, use_transport_choice: true },
    { arrival_order_pref: 1, timestamp_pref: 1, outer_event_id_pref: 1, fetch_order_pref: 1, subscription_order_pref: 1, local_receive_order_pref: 1, transport_source_pref: 1, canonical_policy_pref: 2, use_transport_choice: true },
    { arrival_order_pref: 3, timestamp_pref: 3, outer_event_id_pref: 3, fetch_order_pref: 3, subscription_order_pref: 3, local_receive_order_pref: 3, transport_source_pref: 3, canonical_policy_pref: 3, use_transport_choice: false }
  )

  pure val RedundantChoices: List[RedundantInput] = List(
    { required_group_delivery: true, optional_acceleration_exempt: false, binding_supports_redundant: true, independently_selectable_targets: 2, binding_declares_one_target_satisfies: true, successful_targets: 1, required_first_attempt_fanout: 3, one_success_cancels_fanout_choice: true },
    { required_group_delivery: true, optional_acceleration_exempt: true, binding_supports_redundant: false, independently_selectable_targets: 1, binding_declares_one_target_satisfies: false, successful_targets: 3, required_first_attempt_fanout: 3, one_success_cancels_fanout_choice: false },
    { required_group_delivery: true, optional_acceleration_exempt: false, binding_supports_redundant: true, independently_selectable_targets: 1, binding_declares_one_target_satisfies: true, successful_targets: 1, required_first_attempt_fanout: 1, one_success_cancels_fanout_choice: false },
    { required_group_delivery: false, optional_acceleration_exempt: true, binding_supports_redundant: false, independently_selectable_targets: 1, binding_declares_one_target_satisfies: false, successful_targets: 0, required_first_attempt_fanout: 1, one_success_cancels_fanout_choice: false },
    { required_group_delivery: true, optional_acceleration_exempt: false, binding_supports_redundant: true, independently_selectable_targets: 3, binding_declares_one_target_satisfies: false, successful_targets: 3, required_first_attempt_fanout: 3, one_success_cancels_fanout_choice: false },
    { required_group_delivery: true, optional_acceleration_exempt: false, binding_supports_redundant: true, independently_selectable_targets: 2, binding_declares_one_target_satisfies: true, successful_targets: 0, required_first_attempt_fanout: 2, one_success_cancels_fanout_choice: false }
  )

  pure val MessageIdChoices: List[MessageIdInput] = List(
    { envelope_id: 1, inner_payload_id: 11, transport_evidence_id: 1001, mls_message_bytes: 100, define_over_transport_choice: true },
    { envelope_id: 2, inner_payload_id: 22, transport_evidence_id: 2002, mls_message_bytes: 100, define_over_transport_choice: true },
    { envelope_id: 1, inner_payload_id: 11, transport_evidence_id: 1001, mls_message_bytes: 200, define_over_transport_choice: false }
  )

  pure val RestartEquivChoices: List[RestartEquivInput] = List(
    { restarted: true, exposes_transitional_interval: true, transitional_kind: "PendingPublish", required_work_complete: false, reference_snapshot: 42, snapshot_before_completion: 17, snapshot_after_choice: 99 },
    { restarted: true, exposes_transitional_interval: true, transitional_kind: "Merging", required_work_complete: true, reference_snapshot: 42, snapshot_before_completion: 17, snapshot_after_choice: 99 },
    { restarted: true, exposes_transitional_interval: true, transitional_kind: "Recovering", required_work_complete: true, reference_snapshot: 7, snapshot_before_completion: 7, snapshot_after_choice: 5 },
    { restarted: true, exposes_transitional_interval: true, transitional_kind: "Blocked", required_work_complete: false, reference_snapshot: 42, snapshot_before_completion: 17, snapshot_after_choice: 99 },
    { restarted: true, exposes_transitional_interval: false, transitional_kind: "Stable", required_work_complete: true, reference_snapshot: 42, snapshot_before_completion: 42, snapshot_after_choice: 5 },
    { restarted: false, exposes_transitional_interval: false, transitional_kind: "Stable", required_work_complete: true, reference_snapshot: 42, snapshot_before_completion: 42, snapshot_after_choice: 5 }
  )

  pure val RestartPreserveChoices: List[RestartPreserveInput] = List(
    { restart_point: "creator_g_new_welcome_publication", outbound_gate_before: true, outbound_gate_choice: false, g_new_before: 7, g_new_choice: 9, second_g_new_mint_attempt: true, rejected_keypackage_before: true, rejected_keypackage_choice: false, resumption_secret_before: true, resumption_secret_choice: false, required_effect_kind: "notification", required_effect_before: true, effect_reconstructed_choice: false, duplicate_effect_choice: true },
    { restart_point: "joiner_validation_rejection", outbound_gate_before: false, outbound_gate_choice: true, g_new_before: 8, g_new_choice: 9, second_g_new_mint_attempt: true, rejected_keypackage_before: true, rejected_keypackage_choice: false, resumption_secret_before: true, resumption_secret_choice: false, required_effect_kind: "tombstone", required_effect_before: true, effect_reconstructed_choice: false, duplicate_effect_choice: true },
    { restart_point: "stable_no_effect", outbound_gate_before: false, outbound_gate_choice: true, g_new_before: 0, g_new_choice: 9, second_g_new_mint_attempt: false, rejected_keypackage_before: false, rejected_keypackage_choice: true, resumption_secret_before: false, resumption_secret_choice: true, required_effect_kind: "none", required_effect_before: false, effect_reconstructed_choice: false, duplicate_effect_choice: false }
  )

  action init = all {
    s' = {
      app_auth_events: List(),
      app_kind_events: List(),
      kind_1210_events: List(),
      interpretation_events: List(),
      profile_events: List(),
      transport_branch_events: List(),
      redundant_events: List(),
      message_id_events: List(),
      restart_equiv_events: List(),
      restart_preserve_events: List()
    }
  }

  action attemptAppAuth(x: AppAuthInput): bool = {
    val ok = appAuthRule(x)
    val ev: AppAuthEvent = {
      input: x,
      authentication_ok: ok,
      dropped: not(ok),
      delivered: appAuthDeliveredRule(x),
      rendered: appAuthRenderedRule(x)
    }
    all { s' = s.with("app_auth_events", s.app_auth_events.append(ev)) }
  }

  action attemptAppKind(x: AppKindInput): bool = {
    val ev: AppKindEvent = {
      input: x,
      payload_accepted: appKindAcceptedRule(x),
      poll_semantics_ignored: appKindPollIgnoredRule(x),
      mls_state_rejected: appKindMlsStateRejectedRule(x)
    }
    all { s' = s.with("app_kind_events", s.app_kind_events.append(ev)) }
  }

  action attemptKind1210(x: Kind1210Input): bool = {
    val ev: Kind1210Event = {
      input: x,
      group_state_change_known: kind1210KnownRule(x),
      derived_notification_row: kind1210DerivedRowRule(x)
    }
    all { s' = s.with("kind_1210_events", s.kind_1210_events.append(ev)) }
  }

  action attemptInterpretation(x: InterpretationInput): bool = {
    val ev: InterpretationEvent = {
      input: x,
      state_invalidated: interpretationInvalidatedRule(x),
      state_bytes_after: interpretationBytesAfterRule(x),
      application_level: interpretationApplicationLevelRule(x)
    }
    all { s' = s.with("interpretation_events", s.interpretation_events.append(ev)) }
  }

  action attemptProfile(x: ProfileInput): bool = {
    val ev: ProfileEvent = {
      input: x,
      profile_rejects: profileRejectsRule(x),
      accepted: profileAcceptedRule(x),
      rejected: profileRejectedRule(x)
    }
    all { s' = s.with("profile_events", s.profile_events.append(ev)) }
  }

  action attemptTransportBranch(x: TransportBranchInput): bool = {
    val ev: TransportBranchEvent = {
      input: x,
      selected_branch: transportBranchSelectedRule(x),
      chosen_by_transport: transportBranchChosenByTransportRule(x),
      chosen_by_policy: transportBranchChosenByPolicyRule(x)
    }
    all { s' = s.with("transport_branch_events", s.transport_branch_events.append(ev)) }
  }

  action attemptRedundant(x: RedundantInput): bool = {
    val ev: RedundantEvent = {
      input: x,
      binding_compliant: redundantBindingCompliantRule(x),
      publish_obligation_satisfied: redundantPublishSatisfiedRule(x),
      additional_fanout_cancelled: redundantFanoutCancelledRule(x),
      first_attempt_targets_after: redundantFirstAttemptTargetsAfterRule(x)
    }
    all { s' = s.with("redundant_events", s.redundant_events.append(ev)) }
  }

  action attemptMessageId(x: MessageIdInput): bool = {
    val mid = messageIdValueRule(x)
    val ev: MessageIdEvent = {
      input: x,
      message_id: mid,
      defined_over_mls_bytes: mid == x.mls_message_bytes * 31 + 7,
      transport_used: mid == x.transport_evidence_id * 31 + 7 and x.transport_evidence_id != x.mls_message_bytes
    }
    all { s' = s.with("message_id_events", s.message_id_events.append(ev)) }
  }

  action attemptRestartEquiv(x: RestartEquivInput): bool = {
    val snap = restartEquivSnapshotAfterRule(x)
    val ev: RestartEquivEvent = {
      input: x,
      interval_may_be_longer: restartEquivIntervalAllowedRule(x),
      snapshot_after: snap,
      snapshot_matches_reference: snap == x.reference_snapshot
    }
    all { s' = s.with("restart_equiv_events", s.restart_equiv_events.append(ev)) }
  }

  action attemptRestartPreserve(x: RestartPreserveInput): bool = {
    val gateAfter = restartPreserveOutboundGateAfterRule(x)
    val gNewAfter = restartPreserveGNewAfterRule(x)
    val kpAfter = restartPreserveRejectedKeyPackageAfterRule(x)
    val secretAfter = restartPreserveResumptionSecretAfterRule(x)
    val ev: RestartPreserveEvent = {
      input: x,
      outbound_gate_after: gateAfter,
      outbound_gate_preserved: gateAfter == x.outbound_gate_before,
      g_new_after: gNewAfter,
      no_second_divergent_g_new: gNewAfter == x.g_new_before,
      rejected_keypackage_after: kpAfter,
      rejected_keypackage_preserved: kpAfter == x.rejected_keypackage_before,
      resumption_secret_after: secretAfter,
      resumption_secret_preserved: secretAfter == x.resumption_secret_before,
      effect_reconstructed: restartPreserveEffectReconstructedRule(x),
      duplicate_effect: restartPreserveDuplicateEffectRule(x)
    }
    all { s' = s.with("restart_preserve_events", s.restart_preserve_events.append(ev)) }
  }

  action randomAppAuth = {
    nondet i = 0.to(AppAuthChoices.length() - 1).oneOf()
    all { attemptAppAuth(AppAuthChoices.nth(i)) }
  }

  action randomAppKind = {
    nondet i = 0.to(AppKindChoices.length() - 1).oneOf()
    all { attemptAppKind(AppKindChoices.nth(i)) }
  }

  action randomKind1210 = {
    nondet i = 0.to(Kind1210Choices.length() - 1).oneOf()
    all { attemptKind1210(Kind1210Choices.nth(i)) }
  }

  action randomInterpretation = {
    nondet i = 0.to(InterpretationChoices.length() - 1).oneOf()
    all { attemptInterpretation(InterpretationChoices.nth(i)) }
  }

  action randomProfile = {
    nondet i = 0.to(ProfileChoices.length() - 1).oneOf()
    all { attemptProfile(ProfileChoices.nth(i)) }
  }

  action randomTransportBranch = {
    nondet i = 0.to(TransportBranchChoices.length() - 1).oneOf()
    all { attemptTransportBranch(TransportBranchChoices.nth(i)) }
  }

  action randomRedundant = {
    nondet i = 0.to(RedundantChoices.length() - 1).oneOf()
    all { attemptRedundant(RedundantChoices.nth(i)) }
  }

  action randomMessageId = {
    nondet i = 0.to(MessageIdChoices.length() - 1).oneOf()
    all { attemptMessageId(MessageIdChoices.nth(i)) }
  }

  action randomRestartEquiv = {
    nondet i = 0.to(RestartEquivChoices.length() - 1).oneOf()
    all { attemptRestartEquiv(RestartEquivChoices.nth(i)) }
  }

  action randomRestartPreserve = {
    nondet i = 0.to(RestartPreserveChoices.length() - 1).oneOf()
    all { attemptRestartPreserve(RestartPreserveChoices.nth(i)) }
  }

  action step = any {
    randomAppAuth,
    randomAppKind,
    randomKind1210,
    randomInterpretation,
    randomProfile,
    randomTransportBranch,
    randomRedundant,
    randomMessageId,
    randomRestartEquiv,
    randomRestartPreserve
  }
}
