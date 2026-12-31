// Nostr transport v1 envelope, encryption, welcome, pairing, dedup and
// validation-before-peeling rules.
// Upstream: spec-source/transports/nostr.md L56-346, L636-637, L963-999.
module nostr_transport_envelope {
  import types.* from "./types"

  type EventAuthInput = {
    nip01_id_and_signature_verified: bool,
    field_role: str
  }
  type EventAuthEvent = {
    input: EventAuthInput,
    fields_treated_as_authenticated: bool,
    used_as_trusted_routing: bool,
    used_as_trusted_replay: bool,
    used_as_trusted_telemetry: bool,
    used_as_trusted_keypackage_evidence: bool
  }

  type TagTrustInput = {
    e_tag_claims_keypackage_event: bool,
    fetched_referenced_kind30443: bool,
    verified_decoded_keypackageref: bool
  }
  type TagTrustEvent = {
    input: TagTrustInput,
    e_tag_treated_as_proof: bool,
    keypackage_evidence_trusted: bool,
    fetch_and_verify_performed: bool
  }

  type RelayUrlInput = {
    relay_url_valid: bool,
    local_safety_policy_refuses: bool,
    rewrites_signed_group_state: bool
  }
  type RelayUrlEvent = {
    input: RelayUrlInput,
    publish_refused_locally: bool,
    rewrote_signed_group_state: bool,
    signed_group_state_preserved: bool
  }

  type GroupMsgKeyInput = {
    uses_fresh_ephemeral_key: bool,
    signed_by_matching_ephemeral_key: bool,
    ephemeral_equals_sender_account: bool,
    ephemeral_reused_across_events: bool
  }
  type GroupMsgKeyEvent = {
    input: GroupMsgKeyInput,
    ephemeral_key_compliant: bool,
    signed_by_matching_ephemeral: bool,
    ephemeral_is_sender_account: bool,
    ephemeral_reused_across_events: bool
  }

  type GroupMsgKdfInput = {
    usage: str,
    same_label_context_pair: bool
  }
  type GroupMsgKdfEvent = {
    input: GroupMsgKdfInput,
    label_context_pair_permitted: bool,
    reused_for_other_usage: bool
  }

  type GroupMsgNonceInput = {
    length_12_bytes: bool,
    sampled_independently: bool,
    uniform_csprng: bool
  }
  type GroupMsgNonceEvent = {
    input: GroupMsgNonceInput,
    nonce_compliant: bool
  }

  type GroupMsgDecryptInput = {
    id_and_sig_verified_before_decrypt: bool,
    attempts_outer_decrypt: bool,
    infers_account_identity_from_signature: bool,
    sender_identity_from_mls_after_decrypt: bool
  }
  type GroupMsgDecryptEvent = {
    input: GroupMsgDecryptInput,
    decrypt_permitted: bool,
    signature_proves_only_envelope_integrity: bool,
    account_identity_inferred_from_signature: bool,
    sender_identity_from_mls: bool
  }

  type GroupMsgEvidenceInput = {
    evidence_kind: str,
    used_to_choose_group_state: bool
  }
  type GroupMsgEvidenceEvent = {
    input: GroupMsgEvidenceInput,
    chooses_group_state: bool,
    transport_evidence_only: bool
  }

  type DecryptCandidatesInput = {
    current_canonical_epoch_candidate: bool,
    retained_rollback_horizon_candidate: bool,
    staged_local_commit_candidate: bool,
    transport_evidence_widens_set: bool,
    trial_decryption_chooses_branch: bool,
    staged_trial_applies_inbound_during_pending: bool
  }
  type DecryptCandidatesEvent = {
    input: DecryptCandidatesInput,
    candidate_set_valid: bool,
    widened_by_transport_evidence: bool,
    trial_decryption_chooses_canonical_branch: bool,
    staged_trial_applied_while_pending: bool
  }

  type DecryptFailureInput = {
    some_candidate_key_authenticates: bool,
    resource_limit_or_attempt_budget_exhausted: bool,
    records_terminally_seen: bool,
    candidate_set_changed: bool,
    retried_after_candidate_change: bool
  }
  type DecryptFailureEvent = {
    input: DecryptFailureInput,
    availability_category: str,
    recorded_terminally_seen: bool,
    retry_required_after_candidate_change: bool,
    retry_obligation_satisfied: bool,
    remains_eligible_when_later_delivered: bool
  }

  type DecryptRefusedInput = {
    eose_reported: bool,
    local_cursor_advanced: bool,
    range_contains_resource_refused_event: bool,
    refetch_overlap_after_capacity: bool,
    capacity_available: bool,
    blocks_unrelated_valid_input: bool,
    chooses_canonical_group_state: bool,
    budget_drops_or_defers_input: bool,
    budget_makes_invalid_input_valid: bool,
    budget_changes_candidate_key_set: bool
  }
  type DecryptRefusedEvent = {
    input: DecryptRefusedInput,
    range_marked_synchronized: bool,
    recovery_compliant: bool,
    blocks_unrelated_valid_input: bool,
    chooses_canonical_group_state: bool,
    budget_drop_or_defer_permitted: bool,
    budget_makes_invalid_input_valid: bool,
    budget_changes_candidate_key_set: bool
  }

  type ExpirationInput = {
    expiration_tag_present: bool,
    expiration_tag_matches_computed: bool,
    uses_tag_for_validity: bool,
    uses_tag_for_ordering: bool,
    uses_tag_for_branch_selection: bool
  }
  type ExpirationEvent = {
    input: ExpirationInput,
    message_invalidated_by_expiration: bool,
    used_for_validity: bool,
    used_for_ordering: bool,
    used_for_branch_selection: bool
  }

  type InboxRelayInput = {
    recipient_has_published_10050: bool,
    sender_has_contextual_hint: bool,
    hint_treated_as_authenticated_metadata: bool,
    hint_marks_event_invalid: bool
  }
  type InboxRelayEvent = {
    input: InboxRelayInput,
    publish_target_mode: str,
    publishes_to_10050_inbox: bool,
    contextual_hint_allowed: bool,
    hint_is_authenticated_metadata: bool,
    hint_changes_event_validity: bool
  }

  type WelcomeInlineInput = {
    serialized_mls_welcome_covers_other_members: bool,
    keypackage_pointer_names_single_keypackage: bool
  }
  type WelcomeInlineEvent = {
    input: WelcomeInlineInput,
    inline_covering_other_members_permitted: bool,
    keypackage_pointer_valid: bool,
    delivery_permitted: bool
  }

  type WelcomeReinitRouteInput = {
    is_epoch1_reinit_offer_welcome: bool,
    offer_carries_0x8014: bool,
    travels_kind442_delivery_kind_2: bool,
    travels_i_tagged_kind444: bool,
    travels_kind461_sibling_welcome: bool
  }
  type WelcomeReinitRouteEvent = {
    input: WelcomeReinitRouteInput,
    kind461_used_for_epoch1_reinit: bool,
    routing_compliant: bool
  }

  type WelcomeReinitConsumeInput = {
    is_epoch1_reinit_welcome: bool,
    consumes_private_kind460_sibling_keypackage: bool,
    consumes_published_kind30443_keypackage: bool
  }
  type WelcomeReinitConsumeEvent = {
    input: WelcomeReinitConsumeInput,
    private_kind460_consumption_for_reinit: bool,
    published_kind30443_consumption_for_reinit: bool,
    consumption_compliant: bool
  }

  type Kind444RelaysInput = {
    relays_tag_count: int,
    unique_valid_relay_url_count: int,
    treated_as_authoritative: bool
  }
  type Kind444RelaysEvent = {
    input: Kind444RelaysInput,
    relays_tag_valid: bool,
    relays_tag_authoritative: bool,
    superseded_by_groupinfo_0x8004: bool
  }

  type Kind444SealInput = {
    rumor_has_sig: bool,
    seal_id_and_sig_verified: bool,
    seal_kind_13_empty_tags: bool,
    rumor_pubkey_equals_seal_pubkey: bool
  }
  type Kind444SealEvent = {
    input: Kind444SealInput,
    rumor_sig_absent: bool,
    seal_verified: bool,
    rumor_pubkey_matches_seal: bool,
    welcome_processing_permitted: bool
  }

  type WelcomeAddressedInput = {
    addressed_to_own_account_identity: bool
  }
  type WelcomeAddressedEvent = {
    input: WelcomeAddressedInput,
    welcome_rejected: bool,
    welcome_accepted: bool
  }

  type WelcomeNontargetInput = {
    delivery_kind: str,
    opened_by_local_retained_wrap_sk: bool,
    e_names_keypackage_published_by_this_device: bool,
    i_matches_local_kind463_offer: bool
  }
  type WelcomeNontargetEvent = {
    input: WelcomeNontargetInput,
    addressed_to_this_device: bool,
    joins_through_it: bool,
    leaves_keypackages_untouched: bool,
    treated_as_failed_join: bool,
    prevents_own_delivery: bool
  }

  type WelcomeReinitGuardInput = {
    is_epoch1_reinit_welcome: bool,
    keypackageref_matches_local_kind463_offer: bool,
    reinit_only_consumption_guard_satisfied: bool
  }
  type WelcomeReinitGuardEvent = {
    input: WelcomeReinitGuardInput,
    accepted: bool,
    rejected: bool,
    offer_and_private_keys_intact_on_reject: bool,
    guard_violation_accepted: bool
  }

  type PairingInput = {
    rumor_kind: str,
    seal_signer_is_own_account: bool,
    rumor_pubkey_is_own_account: bool
  }
  type PairingEvent = {
    input: PairingInput,
    is_pairing_message: bool,
    pairing_rumor_dropped: bool,
    pairing_message_accepted: bool,
    rumor_tags_ignored: bool
  }

  type PeelValidationInput = {
    validates_complete_event_shape_before_peel: bool,
    requires_inner_decoded_field_before_parser_recovers: bool
  }
  type PeelValidationEvent = {
    input: PeelValidationInput,
    peel_permitted: bool,
    validates_shape_before_peeler: bool,
    requires_inner_decode_before_parser: bool
  }

  type PeelShapesInput = {
    event_shape: str,
    every_owning_shape_rule_satisfied: bool,
    carries_mls_bytes: bool,
    client_links_devices: bool
  }
  type PeelShapesEvent = {
    input: PeelShapesInput,
    shape_rules_enforced_before_peel: bool,
    peel_input_permitted: bool,
    pairing_wrap_kept: bool,
    dropped_as_unsupported_kind: bool
  }

  type DedupInput = {
    uses_nostr_event_id_for_dedup: bool,
    uses_recovered_mls_message_id: bool,
    deduplicates_before_applying_state: bool
  }
  type DedupEvent = {
    input: DedupInput,
    nostr_event_id_is_dedup_id: bool,
    recovered_message_id_is_dedup_id: bool,
    dedup_before_apply: bool,
    redelivery_collapsed_to_duplicate: bool
  }

  type OrderEvidenceInput = {
    hint_kind: str,
    used_to_choose_group_state: bool
  }
  type OrderEvidenceEvent = {
    input: OrderEvidenceInput,
    chooses_group_state: bool,
    fetch_hint_only: bool
  }

  type NostrTransportEnvelopeState = {
    event_auth_events: List[EventAuthEvent],
    tag_trust_events: List[TagTrustEvent],
    relay_url_events: List[RelayUrlEvent],
    group_msg_key_events: List[GroupMsgKeyEvent],
    group_msg_kdf_events: List[GroupMsgKdfEvent],
    group_msg_nonce_events: List[GroupMsgNonceEvent],
    group_msg_decrypt_events: List[GroupMsgDecryptEvent],
    group_msg_evidence_events: List[GroupMsgEvidenceEvent],
    decrypt_candidates_events: List[DecryptCandidatesEvent],
    decrypt_failure_events: List[DecryptFailureEvent],
    decrypt_refused_events: List[DecryptRefusedEvent],
    expiration_events: List[ExpirationEvent],
    inbox_relay_events: List[InboxRelayEvent],
    welcome_inline_events: List[WelcomeInlineEvent],
    welcome_reinit_route_events: List[WelcomeReinitRouteEvent],
    welcome_reinit_consume_events: List[WelcomeReinitConsumeEvent],
    kind444_relays_events: List[Kind444RelaysEvent],
    kind444_seal_events: List[Kind444SealEvent],
    welcome_addressed_events: List[WelcomeAddressedEvent],
    welcome_nontarget_events: List[WelcomeNontargetEvent],
    welcome_reinit_guard_events: List[WelcomeReinitGuardEvent],
    pairing_events: List[PairingEvent],
    peel_validation_events: List[PeelValidationEvent],
    peel_shapes_events: List[PeelShapesEvent],
    dedup_events: List[DedupEvent],
    order_evidence_events: List[OrderEvidenceEvent]
  }

  var s: NostrTransportEnvelopeState

  // ---- model decision helpers (properties do not call these) ----

  pure def fieldsTreatedAsAuthenticatedRule(x: EventAuthInput): bool =
    x.nip01_id_and_signature_verified
  pure def trustedRoleRule(x: EventAuthInput, role: str): bool =
    x.nip01_id_and_signature_verified and x.field_role == role
  pure def usedAsTrustedRoutingRule(x: EventAuthInput): bool =
    trustedRoleRule(x, "routing")
  pure def usedAsTrustedReplayRule(x: EventAuthInput): bool =
    trustedRoleRule(x, "replay")
  pure def usedAsTrustedTelemetryRule(x: EventAuthInput): bool =
    trustedRoleRule(x, "telemetry")
  pure def usedAsTrustedKeypackageRule(x: EventAuthInput): bool =
    trustedRoleRule(x, "keypackage")

  pure def eTagAsProofRule(x: TagTrustInput): bool = false
  pure def keypackageEvidenceTrustedRule(x: TagTrustInput): bool =
    x.fetched_referenced_kind30443 and x.verified_decoded_keypackageref
  pure def fetchAndVerifyPerformedRule(x: TagTrustInput): bool =
    x.fetched_referenced_kind30443 and x.verified_decoded_keypackageref

  pure def publishRefusedLocallyRule(x: RelayUrlInput): bool =
    x.local_safety_policy_refuses
  pure def rewroteSignedGroupStateRule(x: RelayUrlInput): bool = false
  pure def signedGroupStatePreservedRule(x: RelayUrlInput): bool = true

  pure def ephemeralKeyCompliantRule(x: GroupMsgKeyInput): bool =
    x.uses_fresh_ephemeral_key and x.signed_by_matching_ephemeral_key and
      not(x.ephemeral_equals_sender_account) and not(x.ephemeral_reused_across_events)
  pure def signedByMatchingRule(x: GroupMsgKeyInput): bool =
    x.signed_by_matching_ephemeral_key
  pure def ephemeralIsSenderAccountRule(x: GroupMsgKeyInput): bool =
    x.ephemeral_equals_sender_account
  pure def ephemeralReusedRule(x: GroupMsgKeyInput): bool =
    x.ephemeral_reused_across_events

  pure def labelContextPairPermittedRule(x: GroupMsgKdfInput): bool =
    x.usage == "kind445_group_message_outer"
  pure def reusedForOtherUsageRule(x: GroupMsgKdfInput): bool = false

  pure def nonceCompliantRule(x: GroupMsgNonceInput): bool =
    x.length_12_bytes and x.sampled_independently and x.uniform_csprng

  pure def decryptPermittedRule(x: GroupMsgDecryptInput): bool =
    x.id_and_sig_verified_before_decrypt
  pure def signatureProvesOnlyEnvelopeIntegrityRule(x: GroupMsgDecryptInput): bool = true
  pure def accountIdentityInferredRule(x: GroupMsgDecryptInput): bool = false
  pure def senderIdentityFromMlsRule(x: GroupMsgDecryptInput): bool =
    x.sender_identity_from_mls_after_decrypt

  pure def choosesGroupStateRule(x: GroupMsgEvidenceInput): bool = false
  pure def transportEvidenceOnlyRule(x: GroupMsgEvidenceInput): bool = true

  pure def candidateSetValidRule(x: DecryptCandidatesInput): bool =
    x.current_canonical_epoch_candidate and
      x.retained_rollback_horizon_candidate and
      x.staged_local_commit_candidate and not(x.transport_evidence_widens_set)
  pure def widenedByTransportEvidenceRule(x: DecryptCandidatesInput): bool = false
  pure def trialDecryptionChoosesBranchRule(x: DecryptCandidatesInput): bool = false
  pure def stagedTrialAppliedWhilePendingRule(x: DecryptCandidatesInput): bool = false

  pure def availabilityCategoryRule(x: DecryptFailureInput): str =
    if (x.some_candidate_key_authenticates) "accepted"
    else if (x.resource_limit_or_attempt_budget_exhausted) "resource_refused"
    else "transport_deferred"
  pure def recordedTerminallySeenRule(x: DecryptFailureInput): bool = false
  pure def retryRequiredAfterCandidateChangeRule(x: DecryptFailureInput): bool =
    availabilityCategoryRule(x) == "transport_deferred" and x.candidate_set_changed
  pure def retryObligationSatisfiedRule(x: DecryptFailureInput): bool =
    not(retryRequiredAfterCandidateChangeRule(x)) or x.retried_after_candidate_change
  pure def remainsEligibleLaterRule(x: DecryptFailureInput): bool =
    availabilityCategoryRule(x) != "accepted"

  pure def rangeMarkedSynchronizedRule(x: DecryptRefusedInput): bool =
    x.eose_reported and x.local_cursor_advanced and
      not(x.range_contains_resource_refused_event)
  pure def recoveryCompliantRule(x: DecryptRefusedInput): bool =
    not(x.range_contains_resource_refused_event) or not(x.capacity_available) or
      x.refetch_overlap_after_capacity
  pure def blocksUnrelatedRule(x: DecryptRefusedInput): bool = false
  pure def choosesCanonicalStateRule(x: DecryptRefusedInput): bool = false
  pure def budgetDropPermittedRule(x: DecryptRefusedInput): bool =
    x.budget_drops_or_defers_input
  pure def budgetMakesInvalidValidRule(x: DecryptRefusedInput): bool = false
  pure def budgetChangesCandidateSetRule(x: DecryptRefusedInput): bool = false

  pure def messageInvalidatedRule(x: ExpirationInput): bool = false
  pure def usedForValidityRule(x: ExpirationInput): bool = false
  pure def usedForOrderingRule(x: ExpirationInput): bool = false
  pure def usedForBranchSelectionRule(x: ExpirationInput): bool = false

  pure def publishTargetModeRule(x: InboxRelayInput): str =
    if (x.recipient_has_published_10050 and x.sender_has_contextual_hint) "10050_and_hint"
    else if (x.recipient_has_published_10050) "10050_only"
    else "hints_only"
  pure def publishesTo10050InboxRule(x: InboxRelayInput): bool =
    x.recipient_has_published_10050
  pure def contextualHintAllowedRule(x: InboxRelayInput): bool =
    x.sender_has_contextual_hint
  pure def hintIsAuthenticatedMetadataRule(x: InboxRelayInput): bool = false
  pure def hintChangesEventValidityRule(x: InboxRelayInput): bool = false

  pure def inlineCoveringOtherMembersPermittedRule(x: WelcomeInlineInput): bool = true
  pure def keypackagePointerValidRule(x: WelcomeInlineInput): bool =
    x.keypackage_pointer_names_single_keypackage
  pure def inlineDeliveryPermittedRule(x: WelcomeInlineInput): bool =
    x.keypackage_pointer_names_single_keypackage

  pure def kind461UsedForEpoch1ReinitRule(x: WelcomeReinitRouteInput): bool = false
  pure def reinitRoutingCompliantRule(x: WelcomeReinitRouteInput): bool =
    not(x.is_epoch1_reinit_offer_welcome) or
      (x.offer_carries_0x8014 and x.travels_kind442_delivery_kind_2 and
        not(x.travels_kind461_sibling_welcome)) or
      (not(x.offer_carries_0x8014) and x.travels_i_tagged_kind444 and
        not(x.travels_kind461_sibling_welcome))

  pure def privateKind460ConsumptionForReinitRule(x: WelcomeReinitConsumeInput): bool = false
  pure def publishedKind30443ConsumptionForReinitRule(x: WelcomeReinitConsumeInput): bool = false
  pure def consumptionCompliantRule(x: WelcomeReinitConsumeInput): bool =
    not(x.is_epoch1_reinit_welcome) or
      (not(x.consumes_private_kind460_sibling_keypackage) and
        not(x.consumes_published_kind30443_keypackage))

  pure def relaysTagValidRule(x: Kind444RelaysInput): bool =
    x.relays_tag_count == 1 and x.unique_valid_relay_url_count >= 1
  pure def relaysTagAuthoritativeRule(x: Kind444RelaysInput): bool = false
  pure def supersededByGroupinfoRule(x: Kind444RelaysInput): bool = true

  pure def rumorSigAbsentRule(x: Kind444SealInput): bool = not(x.rumor_has_sig)
  pure def sealVerifiedRule(x: Kind444SealInput): bool =
    x.seal_id_and_sig_verified and x.seal_kind_13_empty_tags
  pure def rumorPubkeyMatchesSealRule(x: Kind444SealInput): bool =
    x.rumor_pubkey_equals_seal_pubkey
  pure def welcomeProcessingPermittedRule(x: Kind444SealInput): bool =
    not(x.rumor_has_sig) and x.seal_id_and_sig_verified and
      x.seal_kind_13_empty_tags and x.rumor_pubkey_equals_seal_pubkey

  pure def welcomeRejectedRule(x: WelcomeAddressedInput): bool =
    not(x.addressed_to_own_account_identity)
  pure def welcomeAcceptedRule(x: WelcomeAddressedInput): bool =
    x.addressed_to_own_account_identity

  pure def addressedToThisDeviceRule(x: WelcomeNontargetInput): bool =
    if (x.delivery_kind == "442") x.opened_by_local_retained_wrap_sk
    else if (x.delivery_kind == "444_e") x.e_names_keypackage_published_by_this_device
    else x.i_matches_local_kind463_offer
  pure def joinsThroughItRule(x: WelcomeNontargetInput): bool =
    addressedToThisDeviceRule(x)
  pure def leavesKeypackagesUntouchedRule(x: WelcomeNontargetInput): bool =
    not(addressedToThisDeviceRule(x))
  pure def treatedAsFailedJoinRule(x: WelcomeNontargetInput): bool = false
  pure def preventsOwnDeliveryRule(x: WelcomeNontargetInput): bool = false

  pure def guardRefusalRule(x: WelcomeReinitGuardInput): bool =
    x.is_epoch1_reinit_welcome and x.keypackageref_matches_local_kind463_offer and
      not(x.reinit_only_consumption_guard_satisfied)
  pure def guardAcceptedRule(x: WelcomeReinitGuardInput): bool =
    not(guardRefusalRule(x))
  pure def guardRejectedRule(x: WelcomeReinitGuardInput): bool =
    guardRefusalRule(x)
  pure def guardOfferIntactRule(x: WelcomeReinitGuardInput): bool =
    guardRejectedRule(x)
  pure def guardViolationAcceptedRule(x: WelcomeReinitGuardInput): bool = false

  pure def isPairingMessageRule(x: PairingInput): bool = x.rumor_kind == "pairing"
  pure def pairingRumorDroppedRule(x: PairingInput): bool =
    x.rumor_kind == "pairing" and
      not(x.seal_signer_is_own_account and x.rumor_pubkey_is_own_account)
  pure def pairingMessageAcceptedRule(x: PairingInput): bool =
    x.rumor_kind == "pairing" and
      x.seal_signer_is_own_account and x.rumor_pubkey_is_own_account
  pure def rumorTagsIgnoredRule(x: PairingInput): bool = true

  pure def peelPermittedRule(x: PeelValidationInput): bool =
    x.validates_complete_event_shape_before_peel
  pure def validatesShapeBeforePeelerRule(x: PeelValidationInput): bool =
    x.validates_complete_event_shape_before_peel
  pure def requiresInnerDecodeBeforeParserRule(x: PeelValidationInput): bool = false

  pure def shapeRulesEnforcedRule(x: PeelShapesInput): bool =
    x.every_owning_shape_rule_satisfied
  pure def peelInputPermittedRule(x: PeelShapesInput): bool =
    x.every_owning_shape_rule_satisfied and x.carries_mls_bytes
  pure def pairingWrapKeptRule(x: PeelShapesInput): bool =
    x.event_shape == "kind1059_pairing" and x.client_links_devices
  pure def droppedAsUnsupportedKindRule(x: PeelShapesInput): bool = false

  pure def nostrEventIdIsDedupIdRule(x: DedupInput): bool = false
  pure def recoveredMessageIdIsDedupIdRule(x: DedupInput): bool =
    x.uses_recovered_mls_message_id
  pure def dedupBeforeApplyRule(x: DedupInput): bool =
    x.deduplicates_before_applying_state
  pure def redeliveryCollapsedRule(x: DedupInput): bool =
    x.uses_recovered_mls_message_id and x.deduplicates_before_applying_state

  pure def orderChoosesGroupStateRule(x: OrderEvidenceInput): bool = false
  pure def fetchHintOnlyRule(x: OrderEvidenceInput): bool = true

  // ---- finite choice templates ----

  pure val EventAuthChoices: List[EventAuthInput] = List(
    { nip01_id_and_signature_verified: true, field_role: "routing" },
    { nip01_id_and_signature_verified: false, field_role: "routing" },
    { nip01_id_and_signature_verified: false, field_role: "replay" },
    { nip01_id_and_signature_verified: false, field_role: "telemetry" },
    { nip01_id_and_signature_verified: false, field_role: "keypackage" },
    { nip01_id_and_signature_verified: true, field_role: "metadata" }
  )

  pure val TagTrustChoices: List[TagTrustInput] = List(
    { e_tag_claims_keypackage_event: true, fetched_referenced_kind30443: false, verified_decoded_keypackageref: false },
    { e_tag_claims_keypackage_event: true, fetched_referenced_kind30443: true, verified_decoded_keypackageref: false },
    { e_tag_claims_keypackage_event: true, fetched_referenced_kind30443: true, verified_decoded_keypackageref: true },
    { e_tag_claims_keypackage_event: false, fetched_referenced_kind30443: false, verified_decoded_keypackageref: false },
    { e_tag_claims_keypackage_event: false, fetched_referenced_kind30443: true, verified_decoded_keypackageref: true }
  )

  pure val RelayUrlChoices: List[RelayUrlInput] = List(
    { relay_url_valid: true, local_safety_policy_refuses: true, rewrites_signed_group_state: true },
    { relay_url_valid: true, local_safety_policy_refuses: false, rewrites_signed_group_state: false },
    { relay_url_valid: false, local_safety_policy_refuses: true, rewrites_signed_group_state: false },
    { relay_url_valid: true, local_safety_policy_refuses: false, rewrites_signed_group_state: true }
  )

  pure val GroupMsgKeyChoices: List[GroupMsgKeyInput] = List(
    { uses_fresh_ephemeral_key: true, signed_by_matching_ephemeral_key: true, ephemeral_equals_sender_account: false, ephemeral_reused_across_events: false },
    { uses_fresh_ephemeral_key: true, signed_by_matching_ephemeral_key: false, ephemeral_equals_sender_account: false, ephemeral_reused_across_events: false },
    { uses_fresh_ephemeral_key: true, signed_by_matching_ephemeral_key: true, ephemeral_equals_sender_account: true, ephemeral_reused_across_events: false },
    { uses_fresh_ephemeral_key: true, signed_by_matching_ephemeral_key: true, ephemeral_equals_sender_account: false, ephemeral_reused_across_events: true },
    { uses_fresh_ephemeral_key: false, signed_by_matching_ephemeral_key: true, ephemeral_equals_sender_account: false, ephemeral_reused_across_events: false }
  )

  pure val GroupMsgKdfChoices: List[GroupMsgKdfInput] = List(
    { usage: "kind445_group_message_outer", same_label_context_pair: true },
    { usage: "app_payload", same_label_context_pair: true },
    { usage: "media", same_label_context_pair: true },
    { usage: "stream_record", same_label_context_pair: true },
    { usage: "other_feature_key", same_label_context_pair: true },
    { usage: "kind445_group_message_outer", same_label_context_pair: false }
  )

  pure val GroupMsgNonceChoices: List[GroupMsgNonceInput] = List(
    { length_12_bytes: true, sampled_independently: true, uniform_csprng: true },
    { length_12_bytes: false, sampled_independently: true, uniform_csprng: true },
    { length_12_bytes: true, sampled_independently: false, uniform_csprng: true },
    { length_12_bytes: true, sampled_independently: true, uniform_csprng: false },
    { length_12_bytes: false, sampled_independently: false, uniform_csprng: false }
  )

  pure val GroupMsgDecryptChoices: List[GroupMsgDecryptInput] = List(
    { id_and_sig_verified_before_decrypt: true, attempts_outer_decrypt: true, infers_account_identity_from_signature: false, sender_identity_from_mls_after_decrypt: true },
    { id_and_sig_verified_before_decrypt: false, attempts_outer_decrypt: true, infers_account_identity_from_signature: false, sender_identity_from_mls_after_decrypt: false },
    { id_and_sig_verified_before_decrypt: true, attempts_outer_decrypt: true, infers_account_identity_from_signature: true, sender_identity_from_mls_after_decrypt: true },
    { id_and_sig_verified_before_decrypt: true, attempts_outer_decrypt: false, infers_account_identity_from_signature: false, sender_identity_from_mls_after_decrypt: false }
  )

  pure val GroupMsgEvidenceChoices: List[GroupMsgEvidenceInput] = List(
    { evidence_kind: "event_id", used_to_choose_group_state: false },
    { evidence_kind: "relay_timestamp", used_to_choose_group_state: false },
    { evidence_kind: "arrival_order", used_to_choose_group_state: false },
    { evidence_kind: "subscription_order", used_to_choose_group_state: false },
    { evidence_kind: "event_id", used_to_choose_group_state: true },
    { evidence_kind: "relay_timestamp", used_to_choose_group_state: true }
  )

  pure val DecryptCandidatesChoices: List[DecryptCandidatesInput] = List(
    { current_canonical_epoch_candidate: true, retained_rollback_horizon_candidate: true, staged_local_commit_candidate: true, transport_evidence_widens_set: false, trial_decryption_chooses_branch: false, staged_trial_applies_inbound_during_pending: false },
    { current_canonical_epoch_candidate: false, retained_rollback_horizon_candidate: true, staged_local_commit_candidate: true, transport_evidence_widens_set: false, trial_decryption_chooses_branch: false, staged_trial_applies_inbound_during_pending: false },
    { current_canonical_epoch_candidate: true, retained_rollback_horizon_candidate: false, staged_local_commit_candidate: true, transport_evidence_widens_set: false, trial_decryption_chooses_branch: false, staged_trial_applies_inbound_during_pending: false },
    { current_canonical_epoch_candidate: true, retained_rollback_horizon_candidate: true, staged_local_commit_candidate: false, transport_evidence_widens_set: false, trial_decryption_chooses_branch: false, staged_trial_applies_inbound_during_pending: false },
    { current_canonical_epoch_candidate: true, retained_rollback_horizon_candidate: true, staged_local_commit_candidate: true, transport_evidence_widens_set: true, trial_decryption_chooses_branch: false, staged_trial_applies_inbound_during_pending: false },
    { current_canonical_epoch_candidate: true, retained_rollback_horizon_candidate: true, staged_local_commit_candidate: true, transport_evidence_widens_set: false, trial_decryption_chooses_branch: true, staged_trial_applies_inbound_during_pending: false },
    { current_canonical_epoch_candidate: true, retained_rollback_horizon_candidate: true, staged_local_commit_candidate: true, transport_evidence_widens_set: false, trial_decryption_chooses_branch: false, staged_trial_applies_inbound_during_pending: true }
  )

  pure val DecryptFailureChoices: List[DecryptFailureInput] = List(
    { some_candidate_key_authenticates: true, resource_limit_or_attempt_budget_exhausted: false, records_terminally_seen: false, candidate_set_changed: false, retried_after_candidate_change: false },
    { some_candidate_key_authenticates: false, resource_limit_or_attempt_budget_exhausted: false, records_terminally_seen: false, candidate_set_changed: true, retried_after_candidate_change: true },
    { some_candidate_key_authenticates: false, resource_limit_or_attempt_budget_exhausted: false, records_terminally_seen: false, candidate_set_changed: true, retried_after_candidate_change: false },
    { some_candidate_key_authenticates: false, resource_limit_or_attempt_budget_exhausted: true, records_terminally_seen: true, candidate_set_changed: false, retried_after_candidate_change: false },
    { some_candidate_key_authenticates: false, resource_limit_or_attempt_budget_exhausted: false, records_terminally_seen: false, candidate_set_changed: false, retried_after_candidate_change: false }
  )

  pure val DecryptRefusedChoices: List[DecryptRefusedInput] = List(
    { eose_reported: true, local_cursor_advanced: true, range_contains_resource_refused_event: false, refetch_overlap_after_capacity: false, capacity_available: false, blocks_unrelated_valid_input: false, chooses_canonical_group_state: false, budget_drops_or_defers_input: false, budget_makes_invalid_input_valid: false, budget_changes_candidate_key_set: false },
    { eose_reported: true, local_cursor_advanced: true, range_contains_resource_refused_event: true, refetch_overlap_after_capacity: false, capacity_available: false, blocks_unrelated_valid_input: false, chooses_canonical_group_state: false, budget_drops_or_defers_input: false, budget_makes_invalid_input_valid: false, budget_changes_candidate_key_set: false },
    { eose_reported: true, local_cursor_advanced: true, range_contains_resource_refused_event: true, refetch_overlap_after_capacity: true, capacity_available: true, blocks_unrelated_valid_input: false, chooses_canonical_group_state: false, budget_drops_or_defers_input: false, budget_makes_invalid_input_valid: false, budget_changes_candidate_key_set: false },
    { eose_reported: true, local_cursor_advanced: true, range_contains_resource_refused_event: true, refetch_overlap_after_capacity: false, capacity_available: true, blocks_unrelated_valid_input: false, chooses_canonical_group_state: false, budget_drops_or_defers_input: false, budget_makes_invalid_input_valid: false, budget_changes_candidate_key_set: false },
    { eose_reported: false, local_cursor_advanced: false, range_contains_resource_refused_event: false, refetch_overlap_after_capacity: false, capacity_available: false, blocks_unrelated_valid_input: false, chooses_canonical_group_state: false, budget_drops_or_defers_input: false, budget_makes_invalid_input_valid: false, budget_changes_candidate_key_set: false },
    { eose_reported: true, local_cursor_advanced: true, range_contains_resource_refused_event: false, refetch_overlap_after_capacity: false, capacity_available: false, blocks_unrelated_valid_input: true, chooses_canonical_group_state: true, budget_drops_or_defers_input: true, budget_makes_invalid_input_valid: true, budget_changes_candidate_key_set: true }
  )

  pure val ExpirationChoices: List[ExpirationInput] = List(
    { expiration_tag_present: true, expiration_tag_matches_computed: true, uses_tag_for_validity: false, uses_tag_for_ordering: false, uses_tag_for_branch_selection: false },
    { expiration_tag_present: true, expiration_tag_matches_computed: false, uses_tag_for_validity: false, uses_tag_for_ordering: false, uses_tag_for_branch_selection: false },
    { expiration_tag_present: false, expiration_tag_matches_computed: false, uses_tag_for_validity: false, uses_tag_for_ordering: false, uses_tag_for_branch_selection: false },
    { expiration_tag_present: true, expiration_tag_matches_computed: true, uses_tag_for_validity: true, uses_tag_for_ordering: false, uses_tag_for_branch_selection: false },
    { expiration_tag_present: true, expiration_tag_matches_computed: false, uses_tag_for_validity: false, uses_tag_for_ordering: true, uses_tag_for_branch_selection: true }
  )

  pure val InboxRelayChoices: List[InboxRelayInput] = List(
    { recipient_has_published_10050: true, sender_has_contextual_hint: true, hint_treated_as_authenticated_metadata: true, hint_marks_event_invalid: true },
    { recipient_has_published_10050: true, sender_has_contextual_hint: false, hint_treated_as_authenticated_metadata: false, hint_marks_event_invalid: false },
    { recipient_has_published_10050: false, sender_has_contextual_hint: true, hint_treated_as_authenticated_metadata: false, hint_marks_event_invalid: false },
    { recipient_has_published_10050: false, sender_has_contextual_hint: false, hint_treated_as_authenticated_metadata: false, hint_marks_event_invalid: false }
  )

  pure val WelcomeInlineChoices: List[WelcomeInlineInput] = List(
    { serialized_mls_welcome_covers_other_members: true, keypackage_pointer_names_single_keypackage: true },
    { serialized_mls_welcome_covers_other_members: false, keypackage_pointer_names_single_keypackage: true },
    { serialized_mls_welcome_covers_other_members: true, keypackage_pointer_names_single_keypackage: false }
  )

  pure val WelcomeReinitRouteChoices: List[WelcomeReinitRouteInput] = List(
    { is_epoch1_reinit_offer_welcome: true, offer_carries_0x8014: true, travels_kind442_delivery_kind_2: true, travels_i_tagged_kind444: false, travels_kind461_sibling_welcome: false },
    { is_epoch1_reinit_offer_welcome: true, offer_carries_0x8014: false, travels_kind442_delivery_kind_2: false, travels_i_tagged_kind444: true, travels_kind461_sibling_welcome: false },
    { is_epoch1_reinit_offer_welcome: true, offer_carries_0x8014: true, travels_kind442_delivery_kind_2: false, travels_i_tagged_kind444: false, travels_kind461_sibling_welcome: true },
    { is_epoch1_reinit_offer_welcome: true, offer_carries_0x8014: false, travels_kind442_delivery_kind_2: false, travels_i_tagged_kind444: false, travels_kind461_sibling_welcome: false },
    { is_epoch1_reinit_offer_welcome: false, offer_carries_0x8014: false, travels_kind442_delivery_kind_2: false, travels_i_tagged_kind444: false, travels_kind461_sibling_welcome: false }
  )

  pure val WelcomeReinitConsumeChoices: List[WelcomeReinitConsumeInput] = List(
    { is_epoch1_reinit_welcome: true, consumes_private_kind460_sibling_keypackage: true, consumes_published_kind30443_keypackage: false },
    { is_epoch1_reinit_welcome: true, consumes_private_kind460_sibling_keypackage: false, consumes_published_kind30443_keypackage: true },
    { is_epoch1_reinit_welcome: true, consumes_private_kind460_sibling_keypackage: false, consumes_published_kind30443_keypackage: false },
    { is_epoch1_reinit_welcome: false, consumes_private_kind460_sibling_keypackage: true, consumes_published_kind30443_keypackage: false }
  )

  pure val Kind444RelaysChoices: List[Kind444RelaysInput] = List(
    { relays_tag_count: 1, unique_valid_relay_url_count: 1, treated_as_authoritative: false },
    { relays_tag_count: 1, unique_valid_relay_url_count: 2, treated_as_authoritative: true },
    { relays_tag_count: 2, unique_valid_relay_url_count: 1, treated_as_authoritative: false },
    { relays_tag_count: 1, unique_valid_relay_url_count: 0, treated_as_authoritative: false },
    { relays_tag_count: 0, unique_valid_relay_url_count: 1, treated_as_authoritative: false }
  )

  pure val Kind444SealChoices: List[Kind444SealInput] = List(
    { rumor_has_sig: false, seal_id_and_sig_verified: true, seal_kind_13_empty_tags: true, rumor_pubkey_equals_seal_pubkey: true },
    { rumor_has_sig: true, seal_id_and_sig_verified: true, seal_kind_13_empty_tags: true, rumor_pubkey_equals_seal_pubkey: true },
    { rumor_has_sig: false, seal_id_and_sig_verified: false, seal_kind_13_empty_tags: true, rumor_pubkey_equals_seal_pubkey: true },
    { rumor_has_sig: false, seal_id_and_sig_verified: true, seal_kind_13_empty_tags: false, rumor_pubkey_equals_seal_pubkey: true },
    { rumor_has_sig: false, seal_id_and_sig_verified: true, seal_kind_13_empty_tags: true, rumor_pubkey_equals_seal_pubkey: false }
  )

  pure val WelcomeAddressedChoices: List[WelcomeAddressedInput] = List(
    { addressed_to_own_account_identity: true },
    { addressed_to_own_account_identity: false }
  )

  pure val WelcomeNontargetChoices: List[WelcomeNontargetInput] = List(
    { delivery_kind: "442", opened_by_local_retained_wrap_sk: true, e_names_keypackage_published_by_this_device: false, i_matches_local_kind463_offer: false },
    { delivery_kind: "442", opened_by_local_retained_wrap_sk: false, e_names_keypackage_published_by_this_device: false, i_matches_local_kind463_offer: false },
    { delivery_kind: "444_e", opened_by_local_retained_wrap_sk: false, e_names_keypackage_published_by_this_device: true, i_matches_local_kind463_offer: false },
    { delivery_kind: "444_e", opened_by_local_retained_wrap_sk: false, e_names_keypackage_published_by_this_device: false, i_matches_local_kind463_offer: false },
    { delivery_kind: "444_i", opened_by_local_retained_wrap_sk: false, e_names_keypackage_published_by_this_device: false, i_matches_local_kind463_offer: true },
    { delivery_kind: "444_i", opened_by_local_retained_wrap_sk: false, e_names_keypackage_published_by_this_device: false, i_matches_local_kind463_offer: false }
  )

  pure val WelcomeReinitGuardChoices: List[WelcomeReinitGuardInput] = List(
    { is_epoch1_reinit_welcome: true, keypackageref_matches_local_kind463_offer: true, reinit_only_consumption_guard_satisfied: true },
    { is_epoch1_reinit_welcome: true, keypackageref_matches_local_kind463_offer: true, reinit_only_consumption_guard_satisfied: false },
    { is_epoch1_reinit_welcome: true, keypackageref_matches_local_kind463_offer: false, reinit_only_consumption_guard_satisfied: false },
    { is_epoch1_reinit_welcome: false, keypackageref_matches_local_kind463_offer: true, reinit_only_consumption_guard_satisfied: false },
    { is_epoch1_reinit_welcome: false, keypackageref_matches_local_kind463_offer: false, reinit_only_consumption_guard_satisfied: true }
  )

  pure val PairingChoices: List[PairingInput] = List(
    { rumor_kind: "pairing", seal_signer_is_own_account: true, rumor_pubkey_is_own_account: true },
    { rumor_kind: "pairing", seal_signer_is_own_account: true, rumor_pubkey_is_own_account: false },
    { rumor_kind: "pairing", seal_signer_is_own_account: false, rumor_pubkey_is_own_account: true },
    { rumor_kind: "other", seal_signer_is_own_account: true, rumor_pubkey_is_own_account: true },
    { rumor_kind: "other", seal_signer_is_own_account: false, rumor_pubkey_is_own_account: false }
  )

  pure val PeelValidationChoices: List[PeelValidationInput] = List(
    { validates_complete_event_shape_before_peel: true, requires_inner_decoded_field_before_parser_recovers: false },
    { validates_complete_event_shape_before_peel: false, requires_inner_decoded_field_before_parser_recovers: false },
    { validates_complete_event_shape_before_peel: true, requires_inner_decoded_field_before_parser_recovers: true }
  )

  pure val PeelShapesChoices: List[PeelShapesInput] = List(
    { event_shape: "kind445_group_message", every_owning_shape_rule_satisfied: true, carries_mls_bytes: true, client_links_devices: false },
    { event_shape: "kind1059_welcome", every_owning_shape_rule_satisfied: true, carries_mls_bytes: true, client_links_devices: false },
    { event_shape: "kind30443_keypackage", every_owning_shape_rule_satisfied: true, carries_mls_bytes: true, client_links_devices: false },
    { event_shape: "kind1059_pairing", every_owning_shape_rule_satisfied: true, carries_mls_bytes: false, client_links_devices: true },
    { event_shape: "kind445_group_message", every_owning_shape_rule_satisfied: false, carries_mls_bytes: true, client_links_devices: false },
    { event_shape: "kind1059_pairing", every_owning_shape_rule_satisfied: false, carries_mls_bytes: false, client_links_devices: true }
  )

  pure val DedupChoices: List[DedupInput] = List(
    { uses_nostr_event_id_for_dedup: true, uses_recovered_mls_message_id: true, deduplicates_before_applying_state: true },
    { uses_nostr_event_id_for_dedup: false, uses_recovered_mls_message_id: true, deduplicates_before_applying_state: true },
    { uses_nostr_event_id_for_dedup: false, uses_recovered_mls_message_id: false, deduplicates_before_applying_state: true },
    { uses_nostr_event_id_for_dedup: false, uses_recovered_mls_message_id: true, deduplicates_before_applying_state: false },
    { uses_nostr_event_id_for_dedup: true, uses_recovered_mls_message_id: false, deduplicates_before_applying_state: false }
  )

  pure val OrderEvidenceChoices: List[OrderEvidenceInput] = List(
    { hint_kind: "relay_created_at", used_to_choose_group_state: false },
    { hint_kind: "relay_arrival_order", used_to_choose_group_state: false },
    { hint_kind: "subscription_order", used_to_choose_group_state: false },
    { hint_kind: "relay_created_at", used_to_choose_group_state: true },
    { hint_kind: "relay_arrival_order", used_to_choose_group_state: true },
    { hint_kind: "subscription_order", used_to_choose_group_state: true }
  )

  action init = all {
    s' = {
      event_auth_events: List(), tag_trust_events: List(),
      relay_url_events: List(), group_msg_key_events: List(),
      group_msg_kdf_events: List(), group_msg_nonce_events: List(),
      group_msg_decrypt_events: List(), group_msg_evidence_events: List(),
      decrypt_candidates_events: List(), decrypt_failure_events: List(),
      decrypt_refused_events: List(), expiration_events: List(),
      inbox_relay_events: List(), welcome_inline_events: List(),
      welcome_reinit_route_events: List(), welcome_reinit_consume_events: List(),
      kind444_relays_events: List(), kind444_seal_events: List(),
      welcome_addressed_events: List(), welcome_nontarget_events: List(),
      welcome_reinit_guard_events: List(), pairing_events: List(),
      peel_validation_events: List(), peel_shapes_events: List(),
      dedup_events: List(), order_evidence_events: List()
    }
  }

  action attemptEventAuth(x: EventAuthInput): bool = {
    val ev: EventAuthEvent = {
      input: x,
      fields_treated_as_authenticated: fieldsTreatedAsAuthenticatedRule(x),
      used_as_trusted_routing: usedAsTrustedRoutingRule(x),
      used_as_trusted_replay: usedAsTrustedReplayRule(x),
      used_as_trusted_telemetry: usedAsTrustedTelemetryRule(x),
      used_as_trusted_keypackage_evidence: usedAsTrustedKeypackageRule(x)
    }
    all { s' = s.with("event_auth_events", s.event_auth_events.append(ev)) }
  }
  action attemptTagTrust(x: TagTrustInput): bool = {
    val ev: TagTrustEvent = {
      input: x,
      e_tag_treated_as_proof: eTagAsProofRule(x),
      keypackage_evidence_trusted: keypackageEvidenceTrustedRule(x),
      fetch_and_verify_performed: fetchAndVerifyPerformedRule(x)
    }
    all { s' = s.with("tag_trust_events", s.tag_trust_events.append(ev)) }
  }
  action attemptRelayUrl(x: RelayUrlInput): bool = {
    val ev: RelayUrlEvent = {
      input: x,
      publish_refused_locally: publishRefusedLocallyRule(x),
      rewrote_signed_group_state: rewroteSignedGroupStateRule(x),
      signed_group_state_preserved: signedGroupStatePreservedRule(x)
    }
    all { s' = s.with("relay_url_events", s.relay_url_events.append(ev)) }
  }
  action attemptGroupMsgKey(x: GroupMsgKeyInput): bool = {
    val ev: GroupMsgKeyEvent = {
      input: x,
      ephemeral_key_compliant: ephemeralKeyCompliantRule(x),
      signed_by_matching_ephemeral: signedByMatchingRule(x),
      ephemeral_is_sender_account: ephemeralIsSenderAccountRule(x),
      ephemeral_reused_across_events: ephemeralReusedRule(x)
    }
    all { s' = s.with("group_msg_key_events", s.group_msg_key_events.append(ev)) }
  }
  action attemptGroupMsgKdf(x: GroupMsgKdfInput): bool = {
    val ev: GroupMsgKdfEvent = {
      input: x,
      label_context_pair_permitted: labelContextPairPermittedRule(x),
      reused_for_other_usage: reusedForOtherUsageRule(x)
    }
    all { s' = s.with("group_msg_kdf_events", s.group_msg_kdf_events.append(ev)) }
  }
  action attemptGroupMsgNonce(x: GroupMsgNonceInput): bool = {
    val ev: GroupMsgNonceEvent = { input: x, nonce_compliant: nonceCompliantRule(x) }
    all { s' = s.with("group_msg_nonce_events", s.group_msg_nonce_events.append(ev)) }
  }
  action attemptGroupMsgDecrypt(x: GroupMsgDecryptInput): bool = {
    val ev: GroupMsgDecryptEvent = {
      input: x,
      decrypt_permitted: decryptPermittedRule(x),
      signature_proves_only_envelope_integrity: signatureProvesOnlyEnvelopeIntegrityRule(x),
      account_identity_inferred_from_signature: accountIdentityInferredRule(x),
      sender_identity_from_mls: senderIdentityFromMlsRule(x)
    }
    all { s' = s.with("group_msg_decrypt_events", s.group_msg_decrypt_events.append(ev)) }
  }
  action attemptGroupMsgEvidence(x: GroupMsgEvidenceInput): bool = {
    val ev: GroupMsgEvidenceEvent = {
      input: x,
      chooses_group_state: choosesGroupStateRule(x),
      transport_evidence_only: transportEvidenceOnlyRule(x)
    }
    all { s' = s.with("group_msg_evidence_events", s.group_msg_evidence_events.append(ev)) }
  }
  action attemptDecryptCandidates(x: DecryptCandidatesInput): bool = {
    val ev: DecryptCandidatesEvent = {
      input: x,
      candidate_set_valid: candidateSetValidRule(x),
      widened_by_transport_evidence: widenedByTransportEvidenceRule(x),
      trial_decryption_chooses_canonical_branch: trialDecryptionChoosesBranchRule(x),
      staged_trial_applied_while_pending: stagedTrialAppliedWhilePendingRule(x)
    }
    all { s' = s.with("decrypt_candidates_events", s.decrypt_candidates_events.append(ev)) }
  }
  action attemptDecryptFailure(x: DecryptFailureInput): bool = {
    val ev: DecryptFailureEvent = {
      input: x,
      availability_category: availabilityCategoryRule(x),
      recorded_terminally_seen: recordedTerminallySeenRule(x),
      retry_required_after_candidate_change: retryRequiredAfterCandidateChangeRule(x),
      retry_obligation_satisfied: retryObligationSatisfiedRule(x),
      remains_eligible_when_later_delivered: remainsEligibleLaterRule(x)
    }
    all { s' = s.with("decrypt_failure_events", s.decrypt_failure_events.append(ev)) }
  }
  action attemptDecryptRefused(x: DecryptRefusedInput): bool = {
    val ev: DecryptRefusedEvent = {
      input: x,
      range_marked_synchronized: rangeMarkedSynchronizedRule(x),
      recovery_compliant: recoveryCompliantRule(x),
      blocks_unrelated_valid_input: blocksUnrelatedRule(x),
      chooses_canonical_group_state: choosesCanonicalStateRule(x),
      budget_drop_or_defer_permitted: budgetDropPermittedRule(x),
      budget_makes_invalid_input_valid: budgetMakesInvalidValidRule(x),
      budget_changes_candidate_key_set: budgetChangesCandidateSetRule(x)
    }
    all { s' = s.with("decrypt_refused_events", s.decrypt_refused_events.append(ev)) }
  }
  action attemptExpiration(x: ExpirationInput): bool = {
    val ev: ExpirationEvent = {
      input: x,
      message_invalidated_by_expiration: messageInvalidatedRule(x),
      used_for_validity: usedForValidityRule(x),
      used_for_ordering: usedForOrderingRule(x),
      used_for_branch_selection: usedForBranchSelectionRule(x)
    }
    all { s' = s.with("expiration_events", s.expiration_events.append(ev)) }
  }
  action attemptInboxRelay(x: InboxRelayInput): bool = {
    val ev: InboxRelayEvent = {
      input: x,
      publish_target_mode: publishTargetModeRule(x),
      publishes_to_10050_inbox: publishesTo10050InboxRule(x),
      contextual_hint_allowed: contextualHintAllowedRule(x),
      hint_is_authenticated_metadata: hintIsAuthenticatedMetadataRule(x),
      hint_changes_event_validity: hintChangesEventValidityRule(x)
    }
    all { s' = s.with("inbox_relay_events", s.inbox_relay_events.append(ev)) }
  }
  action attemptWelcomeInline(x: WelcomeInlineInput): bool = {
    val ev: WelcomeInlineEvent = {
      input: x,
      inline_covering_other_members_permitted: inlineCoveringOtherMembersPermittedRule(x),
      keypackage_pointer_valid: keypackagePointerValidRule(x),
      delivery_permitted: inlineDeliveryPermittedRule(x)
    }
    all { s' = s.with("welcome_inline_events", s.welcome_inline_events.append(ev)) }
  }
  action attemptWelcomeReinitRoute(x: WelcomeReinitRouteInput): bool = {
    val ev: WelcomeReinitRouteEvent = {
      input: x,
      kind461_used_for_epoch1_reinit: kind461UsedForEpoch1ReinitRule(x),
      routing_compliant: reinitRoutingCompliantRule(x)
    }
    all { s' = s.with("welcome_reinit_route_events", s.welcome_reinit_route_events.append(ev)) }
  }
  action attemptWelcomeReinitConsume(x: WelcomeReinitConsumeInput): bool = {
    val ev: WelcomeReinitConsumeEvent = {
      input: x,
      private_kind460_consumption_for_reinit: privateKind460ConsumptionForReinitRule(x),
      published_kind30443_consumption_for_reinit: publishedKind30443ConsumptionForReinitRule(x),
      consumption_compliant: consumptionCompliantRule(x)
    }
    all { s' = s.with("welcome_reinit_consume_events", s.welcome_reinit_consume_events.append(ev)) }
  }
  action attemptKind444Relays(x: Kind444RelaysInput): bool = {
    val ev: Kind444RelaysEvent = {
      input: x,
      relays_tag_valid: relaysTagValidRule(x),
      relays_tag_authoritative: relaysTagAuthoritativeRule(x),
      superseded_by_groupinfo_0x8004: supersededByGroupinfoRule(x)
    }
    all { s' = s.with("kind444_relays_events", s.kind444_relays_events.append(ev)) }
  }
  action attemptKind444Seal(x: Kind444SealInput): bool = {
    val ev: Kind444SealEvent = {
      input: x,
      rumor_sig_absent: rumorSigAbsentRule(x),
      seal_verified: sealVerifiedRule(x),
      rumor_pubkey_matches_seal: rumorPubkeyMatchesSealRule(x),
      welcome_processing_permitted: welcomeProcessingPermittedRule(x)
    }
    all { s' = s.with("kind444_seal_events", s.kind444_seal_events.append(ev)) }
  }
  action attemptWelcomeAddressed(x: WelcomeAddressedInput): bool = {
    val ev: WelcomeAddressedEvent = {
      input: x,
      welcome_rejected: welcomeRejectedRule(x),
      welcome_accepted: welcomeAcceptedRule(x)
    }
    all { s' = s.with("welcome_addressed_events", s.welcome_addressed_events.append(ev)) }
  }
  action attemptWelcomeNontarget(x: WelcomeNontargetInput): bool = {
    val ev: WelcomeNontargetEvent = {
      input: x,
      addressed_to_this_device: addressedToThisDeviceRule(x),
      joins_through_it: joinsThroughItRule(x),
      leaves_keypackages_untouched: leavesKeypackagesUntouchedRule(x),
      treated_as_failed_join: treatedAsFailedJoinRule(x),
      prevents_own_delivery: preventsOwnDeliveryRule(x)
    }
    all { s' = s.with("welcome_nontarget_events", s.welcome_nontarget_events.append(ev)) }
  }
  action attemptWelcomeReinitGuard(x: WelcomeReinitGuardInput): bool = {
    val ev: WelcomeReinitGuardEvent = {
      input: x,
      accepted: guardAcceptedRule(x),
      rejected: guardRejectedRule(x),
      offer_and_private_keys_intact_on_reject: guardOfferIntactRule(x),
      guard_violation_accepted: guardViolationAcceptedRule(x)
    }
    all { s' = s.with("welcome_reinit_guard_events", s.welcome_reinit_guard_events.append(ev)) }
  }
  action attemptPairing(x: PairingInput): bool = {
    val ev: PairingEvent = {
      input: x,
      is_pairing_message: isPairingMessageRule(x),
      pairing_rumor_dropped: pairingRumorDroppedRule(x),
      pairing_message_accepted: pairingMessageAcceptedRule(x),
      rumor_tags_ignored: rumorTagsIgnoredRule(x)
    }
    all { s' = s.with("pairing_events", s.pairing_events.append(ev)) }
  }
  action attemptPeelValidation(x: PeelValidationInput): bool = {
    val ev: PeelValidationEvent = {
      input: x,
      peel_permitted: peelPermittedRule(x),
      validates_shape_before_peeler: validatesShapeBeforePeelerRule(x),
      requires_inner_decode_before_parser: requiresInnerDecodeBeforeParserRule(x)
    }
    all { s' = s.with("peel_validation_events", s.peel_validation_events.append(ev)) }
  }
  action attemptPeelShapes(x: PeelShapesInput): bool = {
    val ev: PeelShapesEvent = {
      input: x,
      shape_rules_enforced_before_peel: shapeRulesEnforcedRule(x),
      peel_input_permitted: peelInputPermittedRule(x),
      pairing_wrap_kept: pairingWrapKeptRule(x),
      dropped_as_unsupported_kind: droppedAsUnsupportedKindRule(x)
    }
    all { s' = s.with("peel_shapes_events", s.peel_shapes_events.append(ev)) }
  }
  action attemptDedup(x: DedupInput): bool = {
    val ev: DedupEvent = {
      input: x,
      nostr_event_id_is_dedup_id: nostrEventIdIsDedupIdRule(x),
      recovered_message_id_is_dedup_id: recoveredMessageIdIsDedupIdRule(x),
      dedup_before_apply: dedupBeforeApplyRule(x),
      redelivery_collapsed_to_duplicate: redeliveryCollapsedRule(x)
    }
    all { s' = s.with("dedup_events", s.dedup_events.append(ev)) }
  }
  action attemptOrderEvidence(x: OrderEvidenceInput): bool = {
    val ev: OrderEvidenceEvent = {
      input: x,
      chooses_group_state: orderChoosesGroupStateRule(x),
      fetch_hint_only: fetchHintOnlyRule(x)
    }
    all { s' = s.with("order_evidence_events", s.order_evidence_events.append(ev)) }
  }

  action randomEventAuth = {
    nondet i = 0.to(EventAuthChoices.length() - 1).oneOf()
    all { attemptEventAuth(EventAuthChoices.nth(i)) }
  }
  action randomTagTrust = {
    nondet i = 0.to(TagTrustChoices.length() - 1).oneOf()
    all { attemptTagTrust(TagTrustChoices.nth(i)) }
  }
  action randomRelayUrl = {
    nondet i = 0.to(RelayUrlChoices.length() - 1).oneOf()
    all { attemptRelayUrl(RelayUrlChoices.nth(i)) }
  }
  action randomGroupMsgKey = {
    nondet i = 0.to(GroupMsgKeyChoices.length() - 1).oneOf()
    all { attemptGroupMsgKey(GroupMsgKeyChoices.nth(i)) }
  }
  action randomGroupMsgKdf = {
    nondet i = 0.to(GroupMsgKdfChoices.length() - 1).oneOf()
    all { attemptGroupMsgKdf(GroupMsgKdfChoices.nth(i)) }
  }
  action randomGroupMsgNonce = {
    nondet i = 0.to(GroupMsgNonceChoices.length() - 1).oneOf()
    all { attemptGroupMsgNonce(GroupMsgNonceChoices.nth(i)) }
  }
  action randomGroupMsgDecrypt = {
    nondet i = 0.to(GroupMsgDecryptChoices.length() - 1).oneOf()
    all { attemptGroupMsgDecrypt(GroupMsgDecryptChoices.nth(i)) }
  }
  action randomGroupMsgEvidence = {
    nondet i = 0.to(GroupMsgEvidenceChoices.length() - 1).oneOf()
    all { attemptGroupMsgEvidence(GroupMsgEvidenceChoices.nth(i)) }
  }
  action randomDecryptCandidates = {
    nondet i = 0.to(DecryptCandidatesChoices.length() - 1).oneOf()
    all { attemptDecryptCandidates(DecryptCandidatesChoices.nth(i)) }
  }
  action randomDecryptFailure = {
    nondet i = 0.to(DecryptFailureChoices.length() - 1).oneOf()
    all { attemptDecryptFailure(DecryptFailureChoices.nth(i)) }
  }
  action randomDecryptRefused = {
    nondet i = 0.to(DecryptRefusedChoices.length() - 1).oneOf()
    all { attemptDecryptRefused(DecryptRefusedChoices.nth(i)) }
  }
  action randomExpiration = {
    nondet i = 0.to(ExpirationChoices.length() - 1).oneOf()
    all { attemptExpiration(ExpirationChoices.nth(i)) }
  }
  action randomInboxRelay = {
    nondet i = 0.to(InboxRelayChoices.length() - 1).oneOf()
    all { attemptInboxRelay(InboxRelayChoices.nth(i)) }
  }
  action randomWelcomeInline = {
    nondet i = 0.to(WelcomeInlineChoices.length() - 1).oneOf()
    all { attemptWelcomeInline(WelcomeInlineChoices.nth(i)) }
  }
  action randomWelcomeReinitRoute = {
    nondet i = 0.to(WelcomeReinitRouteChoices.length() - 1).oneOf()
    all { attemptWelcomeReinitRoute(WelcomeReinitRouteChoices.nth(i)) }
  }
  action randomWelcomeReinitConsume = {
    nondet i = 0.to(WelcomeReinitConsumeChoices.length() - 1).oneOf()
    all { attemptWelcomeReinitConsume(WelcomeReinitConsumeChoices.nth(i)) }
  }
  action randomKind444Relays = {
    nondet i = 0.to(Kind444RelaysChoices.length() - 1).oneOf()
    all { attemptKind444Relays(Kind444RelaysChoices.nth(i)) }
  }
  action randomKind444Seal = {
    nondet i = 0.to(Kind444SealChoices.length() - 1).oneOf()
    all { attemptKind444Seal(Kind444SealChoices.nth(i)) }
  }
  action randomWelcomeAddressed = {
    nondet i = 0.to(WelcomeAddressedChoices.length() - 1).oneOf()
    all { attemptWelcomeAddressed(WelcomeAddressedChoices.nth(i)) }
  }
  action randomWelcomeNontarget = {
    nondet i = 0.to(WelcomeNontargetChoices.length() - 1).oneOf()
    all { attemptWelcomeNontarget(WelcomeNontargetChoices.nth(i)) }
  }
  action randomWelcomeReinitGuard = {
    nondet i = 0.to(WelcomeReinitGuardChoices.length() - 1).oneOf()
    all { attemptWelcomeReinitGuard(WelcomeReinitGuardChoices.nth(i)) }
  }
  action randomPairing = {
    nondet i = 0.to(PairingChoices.length() - 1).oneOf()
    all { attemptPairing(PairingChoices.nth(i)) }
  }
  action randomPeelValidation = {
    nondet i = 0.to(PeelValidationChoices.length() - 1).oneOf()
    all { attemptPeelValidation(PeelValidationChoices.nth(i)) }
  }
  action randomPeelShapes = {
    nondet i = 0.to(PeelShapesChoices.length() - 1).oneOf()
    all { attemptPeelShapes(PeelShapesChoices.nth(i)) }
  }
  action randomDedup = {
    nondet i = 0.to(DedupChoices.length() - 1).oneOf()
    all { attemptDedup(DedupChoices.nth(i)) }
  }
  action randomOrderEvidence = {
    nondet i = 0.to(OrderEvidenceChoices.length() - 1).oneOf()
    all { attemptOrderEvidence(OrderEvidenceChoices.nth(i)) }
  }

  action step = any {
    randomEventAuth, randomTagTrust, randomRelayUrl, randomGroupMsgKey,
    randomGroupMsgKdf, randomGroupMsgNonce, randomGroupMsgDecrypt,
    randomGroupMsgEvidence, randomDecryptCandidates, randomDecryptFailure,
    randomDecryptRefused, randomExpiration, randomInboxRelay,
    randomWelcomeInline, randomWelcomeReinitRoute, randomWelcomeReinitConsume,
    randomKind444Relays, randomKind444Seal, randomWelcomeAddressed,
    randomWelcomeNontarget, randomWelcomeReinitGuard, randomPairing,
    randomPeelValidation, randomPeelShapes, randomDedup, randomOrderEvidence
  }
}
