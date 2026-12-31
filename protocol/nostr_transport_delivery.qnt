// Nostr transport v1 keypackage publication, selection, welcome envelopes
// and delivery, slot deletion, subscriptions, publish targets and wire size.
// Upstream: spec-source/transports/nostr.md L369-371, L510-585, L674-791, L893-953.
module nostr_transport_delivery {
  import types.* from "./types"

  type KeyPackagePublicationInput = {
    content_is_base64_mls_key_package: bool,
    authored_by_keypackage_owner_account: bool,
    signed_as_normal_nostr_event: bool,
    private_init_key_published: bool
  }
  type KeyPackagePublicationEvent = {
    input: KeyPackagePublicationInput,
    publication_valid: bool,
    private_init_key_kept_private: bool
  }

  type KeyPackageClientTagInput = {
    client_tag_count: int,
    first_value_valid_utf8_1_64: bool
  }
  type KeyPackageClientTagEvent = {
    input: KeyPackageClientTagInput,
    client_tag_metadata_only: bool,
    client_tag_affects_validity_selection_or_state: bool,
    client_tag_effectively_present: bool
  }

  type KeyPackageAppComponentsInput = {
    includes_0x8009: bool,
    v3_capable_client: bool,
    includes_0x8011_when_v3: bool,
    leafnode_support_list_validated: bool,
    leafnode_proof_data_validated: bool
  }
  type KeyPackageAppComponentsEvent = {
    input: KeyPackageAppComponentsInput,
    app_components_tag_compliant: bool,
    leafnode_validation_required: bool,
    transport_tag_is_advertisement_only: bool
  }

  type KeyPackageSlotNewestInput = {
    same_slot_author_kind_d: bool,
    valid_event: bool,
    timestamp_relation_to_held: str,
    lower_event_id_on_equal_timestamp: bool
  }
  type KeyPackageSlotNewestEvent = {
    input: KeyPackageSlotNewestInput,
    kept_as_newest_for_slot: bool
  }

  type KeyPackageSlotIdInput = {
    ciphersuite: str,
    uses_canonical_primary_slot_for_0x0001: bool,
    derives_secondary_from_primary: bool,
    generates_unrelated_second_random_d: bool,
    d_primary_derived_from_identity_material: bool,
    retains_primary_locally_for_device_lifetime: bool
  }
  type KeyPackageSlotIdEvent = {
    input: KeyPackageSlotIdInput,
    slot_id_compliant: bool,
    unrelated_second_random_d_generated: bool,
    primary_derived_from_identity_material: bool
  }

  type KeyPackageSlotDedupInput = {
    publishes_into_unrelated_slot: bool,
    keeps_publishing_canonical_slots: bool,
    slots_share_logical_device: bool
  }
  type KeyPackageSlotDedupEvent = {
    input: KeyPackageSlotDedupInput,
    cleanup_should_delete_other_slots: bool,
    canonical_slots_kept_publishing: bool,
    unrelated_slot_kept_separate_logical_device: bool,
    device_joins_through_only_one_welcome: bool
  }

  type KeyPackageSlotOrderInput = {
    candidates_equivalent_after_foundation_ranking: bool,
    i_tag_hex_decoded_before_comparison: bool,
    candidate_a_decoded_i_tag_lower: bool,
    candidate_b_decoded_i_tag_lower: bool,
    selection_must_leave_some_out: bool
  }
  type KeyPackageSlotOrderEvent = {
    input: KeyPackageSlotOrderInput,
    comparison_uses_decoded_bytes: bool,
    order_tiebreak_applies: bool,
    candidate_a_ordered_before_b: bool,
    order_never_removes_fresh_candidate: bool
  }

  type WelcomeMixedCommitInput = {
    commit_adds_multiple_members: bool,
    kind442_delivery_for_0x8014_member_present: bool,
    legacy_kind444_non_0x8014_delivery_present: bool,
    default_transitional_policy: bool,
    kind442_delivery_uses_target_wrap_pk_and_ref: bool,
    kind444_delivery_carries_relays_tag: bool
  }
  type WelcomeMixedCommitEvent = {
    input: WelcomeMixedCommitInput,
    mixed_delivery_permitted: bool,
    kind442_delivery_properly_wrapped: bool,
    kind444_delivery_carries_relays: bool,
    sibling_0x8014_delivery_downgraded: bool
  }

  type WelcomeDecodeFailureInput = {
    failure_stage: str,
    trial_decapsulation_unmatched_non_target: bool
  }
  type WelcomeDecodeFailureEvent = {
    input: WelcomeDecodeFailureInput,
    delivery_rejected: bool,
    candidate_key_state_left_untouched: bool,
    silently_ignored_as_non_target: bool
  }

  type PublishFanoutInput = {
    first_accepted_ack_received: bool,
    remaining_permitted_targets_unattempted: bool,
    targets_complete_or_transport_expired: bool,
    target_has_no_attempt_and_policy_permits: bool,
    routing_rotated_after_snapshot: bool
  }
  type PublishFanoutEvent = {
    input: PublishFanoutInput,
    first_ack_permits_skipping_remaining_targets: bool,
    must_attempt_every_permitted_snapshotted_target: bool,
    fanout_obligation_complete: bool,
    target_stays_outstanding_across_restart: bool,
    routing_rotation_rewrites_fanout_obligation: bool,
    later_fanout_returns_pending_publish_or_restages: bool
  }

  type ReqAckInput = {
    reply_kind: str,
    returned_event_id_and_sig_valid: bool,
    existing_subscription: bool
  }
  type ReqAckEvent = {
    input: ReqAckInput,
    publish_acknowledged: bool,
    shows_nothing_about_earlier_store_or_forward: bool,
    treated_as_evidence_publication_failed: bool
  }

  type Select0x8014Input = {
    valid_0x8014_entry_present_in_extensions: bool,
    delivered_as_kind442: bool,
    delivered_as_kind444: bool,
    uses_target_wrap_pk_and_keypackage_ref: bool,
    omits_relays_tag: bool
  }
  type Select0x8014Event = {
    input: Select0x8014Input,
    kind442_delivery_required: bool,
    kind444_downgrade_forbidden: bool,
    delivery_compliant: bool
  }

  type SelectFailclosedInput = {
    failure_case: str,
    candidate_kind: str
  }
  type SelectFailclosedEvent = {
    input: SelectFailclosedInput,
    fail_closed_required: bool,
    silent_fallback_permitted: bool,
    candidate_or_offer_rejected: bool,
    reinit_held_or_aborted_until_valid_offer: bool,
    primary_creator_omits_leaf_or_mixes_remove: bool
  }

  type SelectNewer0x8014Input = {
    newer_valid_0x8014_candidate_in_slot_observed: bool,
    considering_older_pre_0x8014_candidate_same_slot: bool,
    client_selects_older_pre_0x8014_candidate: bool
  }
  type SelectNewer0x8014Event = {
    input: SelectNewer0x8014Input,
    older_pre_0x8014_selection_forbidden: bool,
    older_pre_0x8014_selection_permitted: bool,
    multiple_relay_query_permitted: bool
  }

  type SelectTransitionalInput = {
    selected_valid_keypackage_omits_0x8014: bool,
    default_transitional_policy: bool,
    strict_pq_welcome_required_policy: bool,
    kind444_targets_only_the_non_0x8014_keypackage: bool,
    strict_excludes_non_0x8014_30443_before_commit: bool,
    strict_holds_or_aborts_non_0x8014_reinit_offer: bool
  }
  type SelectTransitionalEvent = {
    input: SelectTransitionalInput,
    legacy_kind444_delivery_permitted: bool,
    sibling_0x8014_downgrade_permitted: bool,
    strict_policy_compliant: bool
  }

  type SelectReceiverPolicyInput = {
    receiver_is_0x8014_capable: bool,
    default_transitional_receiver_policy: bool,
    strict_pq_welcome_only_opt_in: bool,
    delivery_kind: str
  }
  type SelectReceiverPolicyEvent = {
    input: SelectReceiverPolicyInput,
    delivery_accepted: bool,
    kind442_accepted: bool,
    kind444_legacy_accepted: bool,
    pairing_delivery_accepted: bool,
    refusal_leaves_keypackages_untouched: bool
  }

  type SlotDeletionInput = {
    inviter_holds_deletion_request: bool,
    request_valid_signed_kind5_same_author_matching_a_tag: bool,
    candidate_at_or_before_request_created_at: bool,
    slot_covered_directly_or_derived_secondary: bool
  }
  type SlotDeletionEvent = {
    input: SlotDeletionInput,
    candidate_covered_by_held_request: bool,
    candidate_selection_permitted: bool,
    fetch_kind5_with_keypackages: bool
  }

  type SubscriptionInput = {
    subscription_kind: str,
    h_filter_matches_current_routing_id: bool,
    h_filter_matches_prior_required_routing_id: bool,
    fetched_from_one_or_more_relays_in_routing_state: bool,
    filter_replaces_signed_event_and_exact_h_validation: bool
  }
  type SubscriptionEvent = {
    input: SubscriptionInput,
    group_subscription_h_filter_valid: bool,
    group_fetch_from_routing_state_relays: bool,
    every_relay_fetch_required: bool,
    filter_replaces_receiver_validation: bool
  }

  type WireSizeTreeSourceInput = {
    serialized_welcome_size_above_64kib_threshold: bool,
    every_added_keypackage_advertises_0xf2e1: bool,
    any_added_keypackage_lacks_0xf2e1: bool,
    welcome_envelope: str,
    external_ratchet_tree_used: bool,
    stays_inline: bool
  }
  type WireSizeTreeSourceEvent = {
    input: WireSizeTreeSourceInput,
    external_tree_should_be_used: bool,
    must_stay_inline: bool,
    tree_source_compliant: bool
  }

  type NostrTransportDeliveryState = {
    kp_publication_events: List[KeyPackagePublicationEvent],
    kp_client_tag_events: List[KeyPackageClientTagEvent],
    kp_app_components_events: List[KeyPackageAppComponentsEvent],
    kp_slot_newest_events: List[KeyPackageSlotNewestEvent],
    kp_slot_id_events: List[KeyPackageSlotIdEvent],
    kp_slot_dedup_events: List[KeyPackageSlotDedupEvent],
    kp_slot_order_events: List[KeyPackageSlotOrderEvent],
    welcome_mixed_commit_events: List[WelcomeMixedCommitEvent],
    welcome_decode_failure_events: List[WelcomeDecodeFailureEvent],
    publish_fanout_events: List[PublishFanoutEvent],
    req_ack_events: List[ReqAckEvent],
    select_0x8014_events: List[Select0x8014Event],
    select_failclosed_events: List[SelectFailclosedEvent],
    select_newer_0x8014_events: List[SelectNewer0x8014Event],
    select_transitional_events: List[SelectTransitionalEvent],
    select_receiver_policy_events: List[SelectReceiverPolicyEvent],
    slot_deletion_events: List[SlotDeletionEvent],
    subscription_events: List[SubscriptionEvent],
    wire_size_tree_source_events: List[WireSizeTreeSourceEvent]
  }

  var s: NostrTransportDeliveryState

  // ---- model decision helpers (properties do not call these) ----

  pure def publicationValidRule(x: KeyPackagePublicationInput): bool =
    x.content_is_base64_mls_key_package and x.authored_by_keypackage_owner_account and
      x.signed_as_normal_nostr_event and not(x.private_init_key_published)
  pure def privateInitKeyKeptPrivateRule(x: KeyPackagePublicationInput): bool =
    not(x.private_init_key_published)

  pure def clientTagMetadataOnlyRule(x: KeyPackageClientTagInput): bool = true
  pure def clientTagAffectsRule(x: KeyPackageClientTagInput): bool = false
  pure def clientTagEffectivelyPresentRule(x: KeyPackageClientTagInput): bool =
    x.client_tag_count == 1 and x.first_value_valid_utf8_1_64

  pure def appComponentsTagCompliantRule(x: KeyPackageAppComponentsInput): bool =
    x.includes_0x8009 and (not(x.v3_capable_client) or x.includes_0x8011_when_v3)
  pure def leafnodeValidationRequiredRule(x: KeyPackageAppComponentsInput): bool = true
  pure def transportTagAdvertisementOnlyRule(x: KeyPackageAppComponentsInput): bool = true

  pure def keptAsNewestRule(x: KeyPackageSlotNewestInput): bool =
    x.same_slot_author_kind_d and x.valid_event and
      (x.timestamp_relation_to_held == "newer" or
        (x.timestamp_relation_to_held == "equal" and x.lower_event_id_on_equal_timestamp) or
        x.timestamp_relation_to_held == "no_held")

  pure def slotIdCompliantRule(x: KeyPackageSlotIdInput): bool =
    not(x.generates_unrelated_second_random_d) and
      not(x.d_primary_derived_from_identity_material) and
      (if (x.ciphersuite == "0x0001")
        (x.uses_canonical_primary_slot_for_0x0001 and x.retains_primary_locally_for_device_lifetime)
        else x.derives_secondary_from_primary)
  pure def unrelatedSecondRandomDRule(x: KeyPackageSlotIdInput): bool =
    x.generates_unrelated_second_random_d
  pure def primaryDerivedFromIdentityRule(x: KeyPackageSlotIdInput): bool =
    x.d_primary_derived_from_identity_material

  pure def cleanupShouldDeleteRule(x: KeyPackageSlotDedupInput): bool =
    x.publishes_into_unrelated_slot
  pure def canonicalSlotsKeptRule(x: KeyPackageSlotDedupInput): bool =
    not(x.publishes_into_unrelated_slot) or x.keeps_publishing_canonical_slots
  pure def unrelatedSlotSeparateRule(x: KeyPackageSlotDedupInput): bool =
    x.publishes_into_unrelated_slot
  pure def joinsOnlyOneWelcomeRule(x: KeyPackageSlotDedupInput): bool = true

  pure def comparisonUsesDecodedBytesRule(x: KeyPackageSlotOrderInput): bool =
    x.i_tag_hex_decoded_before_comparison
  pure def orderTiebreakAppliesRule(x: KeyPackageSlotOrderInput): bool =
    x.candidates_equivalent_after_foundation_ranking and x.selection_must_leave_some_out
  pure def candidateAOrderedBeforeBRule(x: KeyPackageSlotOrderInput): bool =
    x.i_tag_hex_decoded_before_comparison and
      x.candidates_equivalent_after_foundation_ranking and x.selection_must_leave_some_out and
      x.candidate_a_decoded_i_tag_lower and not(x.candidate_b_decoded_i_tag_lower)
  pure def orderNeverRemovesFreshRule(x: KeyPackageSlotOrderInput): bool = true

  pure def mixedDeliveryPermittedRule(x: WelcomeMixedCommitInput): bool =
    x.default_transitional_policy and x.commit_adds_multiple_members and
      x.kind442_delivery_for_0x8014_member_present and
      x.legacy_kind444_non_0x8014_delivery_present
  pure def kind442ProperlyWrappedRule(x: WelcomeMixedCommitInput): bool =
    not(x.kind442_delivery_for_0x8014_member_present) or
      x.kind442_delivery_uses_target_wrap_pk_and_ref
  pure def kind444CarriesRelaysRule(x: WelcomeMixedCommitInput): bool =
    not(x.legacy_kind444_non_0x8014_delivery_present) or
      x.kind444_delivery_carries_relays_tag
  pure def siblingDowngradeRule(x: WelcomeMixedCommitInput): bool = false

  pure def decodeFailurePresentRule(x: WelcomeDecodeFailureInput): bool =
    x.failure_stage != "none"
  pure def deliveryRejectedRule(x: WelcomeDecodeFailureInput): bool =
    x.failure_stage != "none"
  pure def candidateKeyUntouchedRule(x: WelcomeDecodeFailureInput): bool = true
  pure def silentlyIgnoredNonTargetRule(x: WelcomeDecodeFailureInput): bool =
    x.trial_decapsulation_unmatched_non_target and x.failure_stage == "none"

  pure def firstAckPermitsSkippingRule(x: PublishFanoutInput): bool = false
  pure def mustAttemptEveryPermittedRule(x: PublishFanoutInput): bool = true
  pure def fanoutCompleteRule(x: PublishFanoutInput): bool =
    x.targets_complete_or_transport_expired
  pure def targetOutstandingRule(x: PublishFanoutInput): bool =
    x.target_has_no_attempt_and_policy_permits
  pure def routingRotationRewritesRule(x: PublishFanoutInput): bool = false
  pure def laterFanoutSideEffectRule(x: PublishFanoutInput): bool = false

  pure def publishAcknowledgedRule(x: ReqAckInput): bool =
    x.reply_kind == "ok_accept" or
      (x.reply_kind == "req_with_event" and x.returned_event_id_and_sig_valid)
  pure def showsNothingRule(x: ReqAckInput): bool =
    x.reply_kind == "req_without_event"
  pure def treatedAsEvidenceFailedRule(x: ReqAckInput): bool = false

  pure def kind442RequiredRule(x: Select0x8014Input): bool =
    x.valid_0x8014_entry_present_in_extensions
  pure def kind444DowngradeForbiddenRule(x: Select0x8014Input): bool =
    x.valid_0x8014_entry_present_in_extensions
  pure def deliveryCompliantRule(x: Select0x8014Input): bool =
    if (x.valid_0x8014_entry_present_in_extensions)
      x.delivered_as_kind442 and not(x.delivered_as_kind444) and
        x.uses_target_wrap_pk_and_keypackage_ref and x.omits_relays_tag
    else true

  pure def failClosedRequiredRule(x: SelectFailclosedInput): bool =
    x.failure_case != "valid_0x8014"
  pure def silentFallbackPermittedRule(x: SelectFailclosedInput): bool = false
  pure def candidateOrOfferRejectedRule(x: SelectFailclosedInput): bool =
    x.failure_case != "valid_0x8014"
  pure def reinitHoldRule(x: SelectFailclosedInput): bool =
    x.failure_case != "valid_0x8014" and x.candidate_kind == "kind463_reinit_offer"
  pure def omitsLeafOrMixesRemoveRule(x: SelectFailclosedInput): bool = false

  pure def olderSelectionForbiddenRule(x: SelectNewer0x8014Input): bool =
    x.newer_valid_0x8014_candidate_in_slot_observed and
      x.considering_older_pre_0x8014_candidate_same_slot
  pure def olderSelectionPermittedRule(x: SelectNewer0x8014Input): bool =
    not(olderSelectionForbiddenRule(x))
  pure def multipleRelayQueryPermittedRule(x: SelectNewer0x8014Input): bool = true

  pure def legacyPermittedRule(x: SelectTransitionalInput): bool =
    x.selected_valid_keypackage_omits_0x8014 and
      x.default_transitional_policy and not(x.strict_pq_welcome_required_policy) and
      x.kind444_targets_only_the_non_0x8014_keypackage
  pure def siblingDowngradePermittedRule(x: SelectTransitionalInput): bool = false
  pure def strictPolicyCompliantRule(x: SelectTransitionalInput): bool =
    not(x.strict_pq_welcome_required_policy) or
      (x.strict_excludes_non_0x8014_30443_before_commit and
        x.strict_holds_or_aborts_non_0x8014_reinit_offer)

  pure def kind442AcceptedRule(x: SelectReceiverPolicyInput): bool =
    x.receiver_is_0x8014_capable
  pure def kind444LegacyAcceptedRule(x: SelectReceiverPolicyInput): bool =
    x.receiver_is_0x8014_capable and x.default_transitional_receiver_policy and
      not(x.strict_pq_welcome_only_opt_in)
  pure def pairingAcceptedRule(x: SelectReceiverPolicyInput): bool = true
  pure def refusalLeavesUntouchedRule(x: SelectReceiverPolicyInput): bool = true
  pure def deliveryAcceptedRule(x: SelectReceiverPolicyInput): bool =
    if (x.delivery_kind == "kind442")
      kind442AcceptedRule(x)
    else if (x.delivery_kind == "kind444_legacy")
      kind444LegacyAcceptedRule(x)
    else pairingAcceptedRule(x)

  pure def coveredByHeldRequestRule(x: SlotDeletionInput): bool =
    x.inviter_holds_deletion_request and
      x.request_valid_signed_kind5_same_author_matching_a_tag and
      x.candidate_at_or_before_request_created_at and
      x.slot_covered_directly_or_derived_secondary
  pure def candidateSelectionPermittedRule(x: SlotDeletionInput): bool =
    not(coveredByHeldRequestRule(x))
  pure def fetchKind5WithKeyPackagesRule(x: SlotDeletionInput): bool = true

  pure def groupFilterValidRule(x: SubscriptionInput): bool =
    if (x.subscription_kind == "kind445_group_messages")
      x.h_filter_matches_current_routing_id or x.h_filter_matches_prior_required_routing_id
    else true
  pure def groupFetchRule(x: SubscriptionInput): bool =
    if (x.subscription_kind == "kind445_group_messages")
      x.fetched_from_one_or_more_relays_in_routing_state
    else true
  pure def everyRelayRequiredRule(x: SubscriptionInput): bool = false
  pure def filterReplacesValidationRule(x: SubscriptionInput): bool = false

  pure def externalTreeShouldRule(x: WireSizeTreeSourceInput): bool =
    x.serialized_welcome_size_above_64kib_threshold and
      x.every_added_keypackage_advertises_0xf2e1 and
      not(x.any_added_keypackage_lacks_0xf2e1)
  pure def mustStayInlineRule(x: WireSizeTreeSourceInput): bool =
    x.serialized_welcome_size_above_64kib_threshold and x.any_added_keypackage_lacks_0xf2e1
  pure def treeSourceCompliantRule(x: WireSizeTreeSourceInput): bool =
    if (mustStayInlineRule(x)) x.stays_inline
    else if (externalTreeShouldRule(x)) x.external_ratchet_tree_used
    else true

  // ---- finite choice templates ----

  pure val KeyPackagePublicationChoices: List[KeyPackagePublicationInput] = List(
    { content_is_base64_mls_key_package: true, authored_by_keypackage_owner_account: true, signed_as_normal_nostr_event: true, private_init_key_published: false },
    { content_is_base64_mls_key_package: false, authored_by_keypackage_owner_account: true, signed_as_normal_nostr_event: true, private_init_key_published: false },
    { content_is_base64_mls_key_package: true, authored_by_keypackage_owner_account: false, signed_as_normal_nostr_event: true, private_init_key_published: false },
    { content_is_base64_mls_key_package: true, authored_by_keypackage_owner_account: true, signed_as_normal_nostr_event: false, private_init_key_published: false },
    { content_is_base64_mls_key_package: true, authored_by_keypackage_owner_account: true, signed_as_normal_nostr_event: true, private_init_key_published: true }
  )

  pure val KeyPackageClientTagChoices: List[KeyPackageClientTagInput] = List(
    { client_tag_count: 0, first_value_valid_utf8_1_64: false },
    { client_tag_count: 1, first_value_valid_utf8_1_64: true },
    { client_tag_count: 1, first_value_valid_utf8_1_64: false },
    { client_tag_count: 2, first_value_valid_utf8_1_64: true }
  )

  pure val KeyPackageAppComponentsChoices: List[KeyPackageAppComponentsInput] = List(
    { includes_0x8009: true, v3_capable_client: false, includes_0x8011_when_v3: false, leafnode_support_list_validated: true, leafnode_proof_data_validated: true },
    { includes_0x8009: true, v3_capable_client: true, includes_0x8011_when_v3: true, leafnode_support_list_validated: true, leafnode_proof_data_validated: true },
    { includes_0x8009: false, v3_capable_client: false, includes_0x8011_when_v3: false, leafnode_support_list_validated: true, leafnode_proof_data_validated: true },
    { includes_0x8009: true, v3_capable_client: true, includes_0x8011_when_v3: false, leafnode_support_list_validated: true, leafnode_proof_data_validated: true },
    { includes_0x8009: false, v3_capable_client: true, includes_0x8011_when_v3: true, leafnode_support_list_validated: true, leafnode_proof_data_validated: true }
  )

  pure val KeyPackageSlotNewestChoices: List[KeyPackageSlotNewestInput] = List(
    { same_slot_author_kind_d: true, valid_event: true, timestamp_relation_to_held: "newer", lower_event_id_on_equal_timestamp: false },
    { same_slot_author_kind_d: true, valid_event: true, timestamp_relation_to_held: "older", lower_event_id_on_equal_timestamp: true },
    { same_slot_author_kind_d: true, valid_event: true, timestamp_relation_to_held: "equal", lower_event_id_on_equal_timestamp: true },
    { same_slot_author_kind_d: true, valid_event: true, timestamp_relation_to_held: "equal", lower_event_id_on_equal_timestamp: false },
    { same_slot_author_kind_d: true, valid_event: false, timestamp_relation_to_held: "newer", lower_event_id_on_equal_timestamp: true },
    { same_slot_author_kind_d: false, valid_event: true, timestamp_relation_to_held: "newer", lower_event_id_on_equal_timestamp: true },
    { same_slot_author_kind_d: true, valid_event: true, timestamp_relation_to_held: "no_held", lower_event_id_on_equal_timestamp: false }
  )

  pure val KeyPackageSlotIdChoices: List[KeyPackageSlotIdInput] = List(
    { ciphersuite: "0x0001", uses_canonical_primary_slot_for_0x0001: true, derives_secondary_from_primary: false, generates_unrelated_second_random_d: false, d_primary_derived_from_identity_material: false, retains_primary_locally_for_device_lifetime: true },
    { ciphersuite: "0x0001", uses_canonical_primary_slot_for_0x0001: true, derives_secondary_from_primary: false, generates_unrelated_second_random_d: false, d_primary_derived_from_identity_material: false, retains_primary_locally_for_device_lifetime: false },
    { ciphersuite: "0x0020", uses_canonical_primary_slot_for_0x0001: false, derives_secondary_from_primary: true, generates_unrelated_second_random_d: false, d_primary_derived_from_identity_material: false, retains_primary_locally_for_device_lifetime: false },
    { ciphersuite: "0x0020", uses_canonical_primary_slot_for_0x0001: false, derives_secondary_from_primary: true, generates_unrelated_second_random_d: true, d_primary_derived_from_identity_material: false, retains_primary_locally_for_device_lifetime: false },
    { ciphersuite: "0x0001", uses_canonical_primary_slot_for_0x0001: true, derives_secondary_from_primary: false, generates_unrelated_second_random_d: false, d_primary_derived_from_identity_material: true, retains_primary_locally_for_device_lifetime: true },
    { ciphersuite: "0x0020", uses_canonical_primary_slot_for_0x0001: false, derives_secondary_from_primary: false, generates_unrelated_second_random_d: false, d_primary_derived_from_identity_material: false, retains_primary_locally_for_device_lifetime: false }
  )

  pure val KeyPackageSlotDedupChoices: List[KeyPackageSlotDedupInput] = List(
    { publishes_into_unrelated_slot: false, keeps_publishing_canonical_slots: true, slots_share_logical_device: true },
    { publishes_into_unrelated_slot: true, keeps_publishing_canonical_slots: true, slots_share_logical_device: false },
    { publishes_into_unrelated_slot: true, keeps_publishing_canonical_slots: false, slots_share_logical_device: false },
    { publishes_into_unrelated_slot: true, keeps_publishing_canonical_slots: true, slots_share_logical_device: true }
  )

  pure val KeyPackageSlotOrderChoices: List[KeyPackageSlotOrderInput] = List(
    { candidates_equivalent_after_foundation_ranking: true, i_tag_hex_decoded_before_comparison: true, candidate_a_decoded_i_tag_lower: true, candidate_b_decoded_i_tag_lower: false, selection_must_leave_some_out: true },
    { candidates_equivalent_after_foundation_ranking: true, i_tag_hex_decoded_before_comparison: true, candidate_a_decoded_i_tag_lower: false, candidate_b_decoded_i_tag_lower: true, selection_must_leave_some_out: true },
    { candidates_equivalent_after_foundation_ranking: false, i_tag_hex_decoded_before_comparison: true, candidate_a_decoded_i_tag_lower: true, candidate_b_decoded_i_tag_lower: false, selection_must_leave_some_out: true },
    { candidates_equivalent_after_foundation_ranking: true, i_tag_hex_decoded_before_comparison: true, candidate_a_decoded_i_tag_lower: true, candidate_b_decoded_i_tag_lower: false, selection_must_leave_some_out: false },
    { candidates_equivalent_after_foundation_ranking: true, i_tag_hex_decoded_before_comparison: false, candidate_a_decoded_i_tag_lower: true, candidate_b_decoded_i_tag_lower: false, selection_must_leave_some_out: true },
    { candidates_equivalent_after_foundation_ranking: true, i_tag_hex_decoded_before_comparison: true, candidate_a_decoded_i_tag_lower: false, candidate_b_decoded_i_tag_lower: false, selection_must_leave_some_out: true }
  )

  pure val WelcomeMixedCommitChoices: List[WelcomeMixedCommitInput] = List(
    { commit_adds_multiple_members: true, kind442_delivery_for_0x8014_member_present: true, legacy_kind444_non_0x8014_delivery_present: true, default_transitional_policy: true, kind442_delivery_uses_target_wrap_pk_and_ref: true, kind444_delivery_carries_relays_tag: true },
    { commit_adds_multiple_members: true, kind442_delivery_for_0x8014_member_present: true, legacy_kind444_non_0x8014_delivery_present: true, default_transitional_policy: false, kind442_delivery_uses_target_wrap_pk_and_ref: true, kind444_delivery_carries_relays_tag: true },
    { commit_adds_multiple_members: false, kind442_delivery_for_0x8014_member_present: true, legacy_kind444_non_0x8014_delivery_present: true, default_transitional_policy: true, kind442_delivery_uses_target_wrap_pk_and_ref: true, kind444_delivery_carries_relays_tag: true },
    { commit_adds_multiple_members: true, kind442_delivery_for_0x8014_member_present: true, legacy_kind444_non_0x8014_delivery_present: false, default_transitional_policy: true, kind442_delivery_uses_target_wrap_pk_and_ref: true, kind444_delivery_carries_relays_tag: true },
    { commit_adds_multiple_members: true, kind442_delivery_for_0x8014_member_present: true, legacy_kind444_non_0x8014_delivery_present: true, default_transitional_policy: true, kind442_delivery_uses_target_wrap_pk_and_ref: false, kind444_delivery_carries_relays_tag: true },
    { commit_adds_multiple_members: true, kind442_delivery_for_0x8014_member_present: true, legacy_kind444_non_0x8014_delivery_present: true, default_transitional_policy: true, kind442_delivery_uses_target_wrap_pk_and_ref: true, kind444_delivery_carries_relays_tag: false }
  )

  pure val WelcomeDecodeFailureChoices: List[WelcomeDecodeFailureInput] = List(
    { failure_stage: "none", trial_decapsulation_unmatched_non_target: false },
    { failure_stage: "step4_base64_header", trial_decapsulation_unmatched_non_target: false },
    { failure_stage: "step4_length_or_kem", trial_decapsulation_unmatched_non_target: false },
    { failure_stage: "step6_length_padding", trial_decapsulation_unmatched_non_target: false },
    { failure_stage: "step6_payload_validation", trial_decapsulation_unmatched_non_target: false },
    { failure_stage: "none", trial_decapsulation_unmatched_non_target: true },
    { failure_stage: "step4_base64_header", trial_decapsulation_unmatched_non_target: true }
  )

  pure val PublishFanoutChoices: List[PublishFanoutInput] = List(
    { first_accepted_ack_received: true, remaining_permitted_targets_unattempted: true, targets_complete_or_transport_expired: false, target_has_no_attempt_and_policy_permits: true, routing_rotated_after_snapshot: false },
    { first_accepted_ack_received: false, remaining_permitted_targets_unattempted: true, targets_complete_or_transport_expired: false, target_has_no_attempt_and_policy_permits: true, routing_rotated_after_snapshot: true },
    { first_accepted_ack_received: true, remaining_permitted_targets_unattempted: false, targets_complete_or_transport_expired: true, target_has_no_attempt_and_policy_permits: false, routing_rotated_after_snapshot: true },
    { first_accepted_ack_received: false, remaining_permitted_targets_unattempted: false, targets_complete_or_transport_expired: true, target_has_no_attempt_and_policy_permits: false, routing_rotated_after_snapshot: false },
    { first_accepted_ack_received: false, remaining_permitted_targets_unattempted: true, targets_complete_or_transport_expired: false, target_has_no_attempt_and_policy_permits: false, routing_rotated_after_snapshot: false }
  )

  pure val ReqAckChoices: List[ReqAckInput] = List(
    { reply_kind: "ok_accept", returned_event_id_and_sig_valid: false, existing_subscription: false },
    { reply_kind: "ok_reject", returned_event_id_and_sig_valid: false, existing_subscription: false },
    { reply_kind: "error", returned_event_id_and_sig_valid: false, existing_subscription: false },
    { reply_kind: "timeout", returned_event_id_and_sig_valid: false, existing_subscription: false },
    { reply_kind: "no_response", returned_event_id_and_sig_valid: false, existing_subscription: false },
    { reply_kind: "req_with_event", returned_event_id_and_sig_valid: true, existing_subscription: true },
    { reply_kind: "req_with_event", returned_event_id_and_sig_valid: false, existing_subscription: true },
    { reply_kind: "req_with_event", returned_event_id_and_sig_valid: true, existing_subscription: false },
    { reply_kind: "req_without_event", returned_event_id_and_sig_valid: false, existing_subscription: true }
  )

  pure val Select0x8014Choices: List[Select0x8014Input] = List(
    { valid_0x8014_entry_present_in_extensions: true, delivered_as_kind442: true, delivered_as_kind444: false, uses_target_wrap_pk_and_keypackage_ref: true, omits_relays_tag: true },
    { valid_0x8014_entry_present_in_extensions: true, delivered_as_kind442: false, delivered_as_kind444: true, uses_target_wrap_pk_and_keypackage_ref: false, omits_relays_tag: false },
    { valid_0x8014_entry_present_in_extensions: true, delivered_as_kind442: true, delivered_as_kind444: false, uses_target_wrap_pk_and_keypackage_ref: false, omits_relays_tag: true },
    { valid_0x8014_entry_present_in_extensions: true, delivered_as_kind442: true, delivered_as_kind444: false, uses_target_wrap_pk_and_keypackage_ref: true, omits_relays_tag: false },
    { valid_0x8014_entry_present_in_extensions: true, delivered_as_kind442: false, delivered_as_kind444: false, uses_target_wrap_pk_and_keypackage_ref: true, omits_relays_tag: true },
    { valid_0x8014_entry_present_in_extensions: false, delivered_as_kind442: false, delivered_as_kind444: true, uses_target_wrap_pk_and_keypackage_ref: false, omits_relays_tag: false }
  )

  pure val SelectFailclosedChoices: List[SelectFailclosedInput] = List(
    { failure_case: "malformed_0x8014", candidate_kind: "kind30443" },
    { failure_case: "unsupported_0x8014", candidate_kind: "kind30443" },
    { failure_case: "app_components_lists_without_extension", candidate_kind: "kind30443" },
    { failure_case: "malformed_0x8014", candidate_kind: "kind463_reinit_offer" },
    { failure_case: "unsupported_0x8014", candidate_kind: "kind463_reinit_offer" },
    { failure_case: "app_components_lists_without_extension", candidate_kind: "kind463_reinit_offer" },
    { failure_case: "valid_0x8014", candidate_kind: "kind30443" },
    { failure_case: "valid_0x8014", candidate_kind: "kind463_reinit_offer" }
  )

  pure val SelectNewer0x8014Choices: List[SelectNewer0x8014Input] = List(
    { newer_valid_0x8014_candidate_in_slot_observed: true, considering_older_pre_0x8014_candidate_same_slot: true, client_selects_older_pre_0x8014_candidate: true },
    { newer_valid_0x8014_candidate_in_slot_observed: true, considering_older_pre_0x8014_candidate_same_slot: true, client_selects_older_pre_0x8014_candidate: false },
    { newer_valid_0x8014_candidate_in_slot_observed: true, considering_older_pre_0x8014_candidate_same_slot: false, client_selects_older_pre_0x8014_candidate: false },
    { newer_valid_0x8014_candidate_in_slot_observed: false, considering_older_pre_0x8014_candidate_same_slot: true, client_selects_older_pre_0x8014_candidate: true },
    { newer_valid_0x8014_candidate_in_slot_observed: false, considering_older_pre_0x8014_candidate_same_slot: false, client_selects_older_pre_0x8014_candidate: false }
  )

  pure val SelectTransitionalChoices: List[SelectTransitionalInput] = List(
    { selected_valid_keypackage_omits_0x8014: true, default_transitional_policy: true, strict_pq_welcome_required_policy: false, kind444_targets_only_the_non_0x8014_keypackage: true, strict_excludes_non_0x8014_30443_before_commit: true, strict_holds_or_aborts_non_0x8014_reinit_offer: true },
    { selected_valid_keypackage_omits_0x8014: true, default_transitional_policy: true, strict_pq_welcome_required_policy: false, kind444_targets_only_the_non_0x8014_keypackage: false, strict_excludes_non_0x8014_30443_before_commit: true, strict_holds_or_aborts_non_0x8014_reinit_offer: true },
    { selected_valid_keypackage_omits_0x8014: true, default_transitional_policy: false, strict_pq_welcome_required_policy: false, kind444_targets_only_the_non_0x8014_keypackage: true, strict_excludes_non_0x8014_30443_before_commit: true, strict_holds_or_aborts_non_0x8014_reinit_offer: true },
    { selected_valid_keypackage_omits_0x8014: true, default_transitional_policy: false, strict_pq_welcome_required_policy: true, kind444_targets_only_the_non_0x8014_keypackage: true, strict_excludes_non_0x8014_30443_before_commit: true, strict_holds_or_aborts_non_0x8014_reinit_offer: true },
    { selected_valid_keypackage_omits_0x8014: true, default_transitional_policy: false, strict_pq_welcome_required_policy: true, kind444_targets_only_the_non_0x8014_keypackage: true, strict_excludes_non_0x8014_30443_before_commit: false, strict_holds_or_aborts_non_0x8014_reinit_offer: true },
    { selected_valid_keypackage_omits_0x8014: true, default_transitional_policy: false, strict_pq_welcome_required_policy: true, kind444_targets_only_the_non_0x8014_keypackage: true, strict_excludes_non_0x8014_30443_before_commit: true, strict_holds_or_aborts_non_0x8014_reinit_offer: false },
    { selected_valid_keypackage_omits_0x8014: false, default_transitional_policy: true, strict_pq_welcome_required_policy: false, kind444_targets_only_the_non_0x8014_keypackage: true, strict_excludes_non_0x8014_30443_before_commit: true, strict_holds_or_aborts_non_0x8014_reinit_offer: true }
  )

  pure val SelectReceiverPolicyChoices: List[SelectReceiverPolicyInput] = List(
    { receiver_is_0x8014_capable: true, default_transitional_receiver_policy: true, strict_pq_welcome_only_opt_in: false, delivery_kind: "kind442" },
    { receiver_is_0x8014_capable: true, default_transitional_receiver_policy: true, strict_pq_welcome_only_opt_in: false, delivery_kind: "kind444_legacy" },
    { receiver_is_0x8014_capable: true, default_transitional_receiver_policy: false, strict_pq_welcome_only_opt_in: true, delivery_kind: "kind444_legacy" },
    { receiver_is_0x8014_capable: true, default_transitional_receiver_policy: false, strict_pq_welcome_only_opt_in: true, delivery_kind: "kind442" },
    { receiver_is_0x8014_capable: true, default_transitional_receiver_policy: false, strict_pq_welcome_only_opt_in: true, delivery_kind: "pairing_452_456" },
    { receiver_is_0x8014_capable: false, default_transitional_receiver_policy: false, strict_pq_welcome_only_opt_in: false, delivery_kind: "kind442" },
    { receiver_is_0x8014_capable: true, default_transitional_receiver_policy: false, strict_pq_welcome_only_opt_in: false, delivery_kind: "kind444_legacy" }
  )

  pure val SlotDeletionChoices: List[SlotDeletionInput] = List(
    { inviter_holds_deletion_request: true, request_valid_signed_kind5_same_author_matching_a_tag: true, candidate_at_or_before_request_created_at: true, slot_covered_directly_or_derived_secondary: true },
    { inviter_holds_deletion_request: true, request_valid_signed_kind5_same_author_matching_a_tag: true, candidate_at_or_before_request_created_at: false, slot_covered_directly_or_derived_secondary: true },
    { inviter_holds_deletion_request: true, request_valid_signed_kind5_same_author_matching_a_tag: false, candidate_at_or_before_request_created_at: true, slot_covered_directly_or_derived_secondary: true },
    { inviter_holds_deletion_request: false, request_valid_signed_kind5_same_author_matching_a_tag: false, candidate_at_or_before_request_created_at: false, slot_covered_directly_or_derived_secondary: false },
    { inviter_holds_deletion_request: true, request_valid_signed_kind5_same_author_matching_a_tag: true, candidate_at_or_before_request_created_at: true, slot_covered_directly_or_derived_secondary: false }
  )

  pure val SubscriptionChoices: List[SubscriptionInput] = List(
    { subscription_kind: "kind445_group_messages", h_filter_matches_current_routing_id: true, h_filter_matches_prior_required_routing_id: false, fetched_from_one_or_more_relays_in_routing_state: true, filter_replaces_signed_event_and_exact_h_validation: false },
    { subscription_kind: "kind445_group_messages", h_filter_matches_current_routing_id: false, h_filter_matches_prior_required_routing_id: true, fetched_from_one_or_more_relays_in_routing_state: true, filter_replaces_signed_event_and_exact_h_validation: true },
    { subscription_kind: "kind445_group_messages", h_filter_matches_current_routing_id: false, h_filter_matches_prior_required_routing_id: false, fetched_from_one_or_more_relays_in_routing_state: true, filter_replaces_signed_event_and_exact_h_validation: false },
    { subscription_kind: "kind445_group_messages", h_filter_matches_current_routing_id: true, h_filter_matches_prior_required_routing_id: false, fetched_from_one_or_more_relays_in_routing_state: false, filter_replaces_signed_event_and_exact_h_validation: true },
    { subscription_kind: "kind1059_inbox", h_filter_matches_current_routing_id: false, h_filter_matches_prior_required_routing_id: false, fetched_from_one_or_more_relays_in_routing_state: false, filter_replaces_signed_event_and_exact_h_validation: false },
    { subscription_kind: "kind30443", h_filter_matches_current_routing_id: false, h_filter_matches_prior_required_routing_id: false, fetched_from_one_or_more_relays_in_routing_state: false, filter_replaces_signed_event_and_exact_h_validation: false }
  )

  pure val WireSizeTreeSourceChoices: List[WireSizeTreeSourceInput] = List(
    { serialized_welcome_size_above_64kib_threshold: false, every_added_keypackage_advertises_0xf2e1: true, any_added_keypackage_lacks_0xf2e1: false, welcome_envelope: "kind444", external_ratchet_tree_used: false, stays_inline: true },
    { serialized_welcome_size_above_64kib_threshold: true, every_added_keypackage_advertises_0xf2e1: true, any_added_keypackage_lacks_0xf2e1: false, welcome_envelope: "kind442", external_ratchet_tree_used: true, stays_inline: false },
    { serialized_welcome_size_above_64kib_threshold: true, every_added_keypackage_advertises_0xf2e1: true, any_added_keypackage_lacks_0xf2e1: false, welcome_envelope: "kind444", external_ratchet_tree_used: false, stays_inline: true },
    { serialized_welcome_size_above_64kib_threshold: true, every_added_keypackage_advertises_0xf2e1: false, any_added_keypackage_lacks_0xf2e1: true, welcome_envelope: "kind444", external_ratchet_tree_used: false, stays_inline: true },
    { serialized_welcome_size_above_64kib_threshold: true, every_added_keypackage_advertises_0xf2e1: false, any_added_keypackage_lacks_0xf2e1: true, welcome_envelope: "kind442", external_ratchet_tree_used: true, stays_inline: false },
    { serialized_welcome_size_above_64kib_threshold: true, every_added_keypackage_advertises_0xf2e1: true, any_added_keypackage_lacks_0xf2e1: true, welcome_envelope: "kind442", external_ratchet_tree_used: false, stays_inline: true }
  )

  action init = all {
    s' = {
      kp_publication_events: List(), kp_client_tag_events: List(),
      kp_app_components_events: List(), kp_slot_newest_events: List(),
      kp_slot_id_events: List(), kp_slot_dedup_events: List(),
      kp_slot_order_events: List(), welcome_mixed_commit_events: List(),
      welcome_decode_failure_events: List(), publish_fanout_events: List(),
      req_ack_events: List(), select_0x8014_events: List(),
      select_failclosed_events: List(), select_newer_0x8014_events: List(),
      select_transitional_events: List(), select_receiver_policy_events: List(),
      slot_deletion_events: List(), subscription_events: List(),
      wire_size_tree_source_events: List()
    }
  }

  action attemptKpPublication(x: KeyPackagePublicationInput): bool = {
    val ev: KeyPackagePublicationEvent = {
      input: x,
      publication_valid: publicationValidRule(x),
      private_init_key_kept_private: privateInitKeyKeptPrivateRule(x)
    }
    all { s' = s.with("kp_publication_events", s.kp_publication_events.append(ev)) }
  }
  action attemptKpClientTag(x: KeyPackageClientTagInput): bool = {
    val ev: KeyPackageClientTagEvent = {
      input: x,
      client_tag_metadata_only: clientTagMetadataOnlyRule(x),
      client_tag_affects_validity_selection_or_state: clientTagAffectsRule(x),
      client_tag_effectively_present: clientTagEffectivelyPresentRule(x)
    }
    all { s' = s.with("kp_client_tag_events", s.kp_client_tag_events.append(ev)) }
  }
  action attemptKpAppComponents(x: KeyPackageAppComponentsInput): bool = {
    val ev: KeyPackageAppComponentsEvent = {
      input: x,
      app_components_tag_compliant: appComponentsTagCompliantRule(x),
      leafnode_validation_required: leafnodeValidationRequiredRule(x),
      transport_tag_is_advertisement_only: transportTagAdvertisementOnlyRule(x)
    }
    all { s' = s.with("kp_app_components_events", s.kp_app_components_events.append(ev)) }
  }
  action attemptKpSlotNewest(x: KeyPackageSlotNewestInput): bool = {
    val ev: KeyPackageSlotNewestEvent = { input: x, kept_as_newest_for_slot: keptAsNewestRule(x) }
    all { s' = s.with("kp_slot_newest_events", s.kp_slot_newest_events.append(ev)) }
  }
  action attemptKpSlotId(x: KeyPackageSlotIdInput): bool = {
    val ev: KeyPackageSlotIdEvent = {
      input: x,
      slot_id_compliant: slotIdCompliantRule(x),
      unrelated_second_random_d_generated: unrelatedSecondRandomDRule(x),
      primary_derived_from_identity_material: primaryDerivedFromIdentityRule(x)
    }
    all { s' = s.with("kp_slot_id_events", s.kp_slot_id_events.append(ev)) }
  }
  action attemptKpSlotDedup(x: KeyPackageSlotDedupInput): bool = {
    val ev: KeyPackageSlotDedupEvent = {
      input: x,
      cleanup_should_delete_other_slots: cleanupShouldDeleteRule(x),
      canonical_slots_kept_publishing: canonicalSlotsKeptRule(x),
      unrelated_slot_kept_separate_logical_device: unrelatedSlotSeparateRule(x),
      device_joins_through_only_one_welcome: joinsOnlyOneWelcomeRule(x)
    }
    all { s' = s.with("kp_slot_dedup_events", s.kp_slot_dedup_events.append(ev)) }
  }
  action attemptKpSlotOrder(x: KeyPackageSlotOrderInput): bool = {
    val ev: KeyPackageSlotOrderEvent = {
      input: x,
      comparison_uses_decoded_bytes: comparisonUsesDecodedBytesRule(x),
      order_tiebreak_applies: orderTiebreakAppliesRule(x),
      candidate_a_ordered_before_b: candidateAOrderedBeforeBRule(x),
      order_never_removes_fresh_candidate: orderNeverRemovesFreshRule(x)
    }
    all { s' = s.with("kp_slot_order_events", s.kp_slot_order_events.append(ev)) }
  }
  action attemptWelcomeMixedCommit(x: WelcomeMixedCommitInput): bool = {
    val ev: WelcomeMixedCommitEvent = {
      input: x,
      mixed_delivery_permitted: mixedDeliveryPermittedRule(x),
      kind442_delivery_properly_wrapped: kind442ProperlyWrappedRule(x),
      kind444_delivery_carries_relays: kind444CarriesRelaysRule(x),
      sibling_0x8014_delivery_downgraded: siblingDowngradeRule(x)
    }
    all { s' = s.with("welcome_mixed_commit_events", s.welcome_mixed_commit_events.append(ev)) }
  }
  action attemptWelcomeDecodeFailure(x: WelcomeDecodeFailureInput): bool = {
    val ev: WelcomeDecodeFailureEvent = {
      input: x,
      delivery_rejected: deliveryRejectedRule(x),
      candidate_key_state_left_untouched: candidateKeyUntouchedRule(x),
      silently_ignored_as_non_target: silentlyIgnoredNonTargetRule(x)
    }
    all { s' = s.with("welcome_decode_failure_events", s.welcome_decode_failure_events.append(ev)) }
  }
  action attemptPublishFanout(x: PublishFanoutInput): bool = {
    val ev: PublishFanoutEvent = {
      input: x,
      first_ack_permits_skipping_remaining_targets: firstAckPermitsSkippingRule(x),
      must_attempt_every_permitted_snapshotted_target: mustAttemptEveryPermittedRule(x),
      fanout_obligation_complete: fanoutCompleteRule(x),
      target_stays_outstanding_across_restart: targetOutstandingRule(x),
      routing_rotation_rewrites_fanout_obligation: routingRotationRewritesRule(x),
      later_fanout_returns_pending_publish_or_restages: laterFanoutSideEffectRule(x)
    }
    all { s' = s.with("publish_fanout_events", s.publish_fanout_events.append(ev)) }
  }
  action attemptReqAck(x: ReqAckInput): bool = {
    val ev: ReqAckEvent = {
      input: x,
      publish_acknowledged: publishAcknowledgedRule(x),
      shows_nothing_about_earlier_store_or_forward: showsNothingRule(x),
      treated_as_evidence_publication_failed: treatedAsEvidenceFailedRule(x)
    }
    all { s' = s.with("req_ack_events", s.req_ack_events.append(ev)) }
  }
  action attemptSelect0x8014(x: Select0x8014Input): bool = {
    val ev: Select0x8014Event = {
      input: x,
      kind442_delivery_required: kind442RequiredRule(x),
      kind444_downgrade_forbidden: kind444DowngradeForbiddenRule(x),
      delivery_compliant: deliveryCompliantRule(x)
    }
    all { s' = s.with("select_0x8014_events", s.select_0x8014_events.append(ev)) }
  }
  action attemptSelectFailclosed(x: SelectFailclosedInput): bool = {
    val ev: SelectFailclosedEvent = {
      input: x,
      fail_closed_required: failClosedRequiredRule(x),
      silent_fallback_permitted: silentFallbackPermittedRule(x),
      candidate_or_offer_rejected: candidateOrOfferRejectedRule(x),
      reinit_held_or_aborted_until_valid_offer: reinitHoldRule(x),
      primary_creator_omits_leaf_or_mixes_remove: omitsLeafOrMixesRemoveRule(x)
    }
    all { s' = s.with("select_failclosed_events", s.select_failclosed_events.append(ev)) }
  }
  action attemptSelectNewer0x8014(x: SelectNewer0x8014Input): bool = {
    val ev: SelectNewer0x8014Event = {
      input: x,
      older_pre_0x8014_selection_forbidden: olderSelectionForbiddenRule(x),
      older_pre_0x8014_selection_permitted: olderSelectionPermittedRule(x),
      multiple_relay_query_permitted: multipleRelayQueryPermittedRule(x)
    }
    all { s' = s.with("select_newer_0x8014_events", s.select_newer_0x8014_events.append(ev)) }
  }
  action attemptSelectTransitional(x: SelectTransitionalInput): bool = {
    val ev: SelectTransitionalEvent = {
      input: x,
      legacy_kind444_delivery_permitted: legacyPermittedRule(x),
      sibling_0x8014_downgrade_permitted: siblingDowngradePermittedRule(x),
      strict_policy_compliant: strictPolicyCompliantRule(x)
    }
    all { s' = s.with("select_transitional_events", s.select_transitional_events.append(ev)) }
  }
  action attemptSelectReceiverPolicy(x: SelectReceiverPolicyInput): bool = {
    val ev: SelectReceiverPolicyEvent = {
      input: x,
      delivery_accepted: deliveryAcceptedRule(x),
      kind442_accepted: kind442AcceptedRule(x),
      kind444_legacy_accepted: kind444LegacyAcceptedRule(x),
      pairing_delivery_accepted: pairingAcceptedRule(x),
      refusal_leaves_keypackages_untouched: refusalLeavesUntouchedRule(x)
    }
    all { s' = s.with("select_receiver_policy_events", s.select_receiver_policy_events.append(ev)) }
  }
  action attemptSlotDeletion(x: SlotDeletionInput): bool = {
    val ev: SlotDeletionEvent = {
      input: x,
      candidate_covered_by_held_request: coveredByHeldRequestRule(x),
      candidate_selection_permitted: candidateSelectionPermittedRule(x),
      fetch_kind5_with_keypackages: fetchKind5WithKeyPackagesRule(x)
    }
    all { s' = s.with("slot_deletion_events", s.slot_deletion_events.append(ev)) }
  }
  action attemptSubscription(x: SubscriptionInput): bool = {
    val ev: SubscriptionEvent = {
      input: x,
      group_subscription_h_filter_valid: groupFilterValidRule(x),
      group_fetch_from_routing_state_relays: groupFetchRule(x),
      every_relay_fetch_required: everyRelayRequiredRule(x),
      filter_replaces_receiver_validation: filterReplacesValidationRule(x)
    }
    all { s' = s.with("subscription_events", s.subscription_events.append(ev)) }
  }
  action attemptWireSizeTreeSource(x: WireSizeTreeSourceInput): bool = {
    val ev: WireSizeTreeSourceEvent = {
      input: x,
      external_tree_should_be_used: externalTreeShouldRule(x),
      must_stay_inline: mustStayInlineRule(x),
      tree_source_compliant: treeSourceCompliantRule(x)
    }
    all { s' = s.with("wire_size_tree_source_events", s.wire_size_tree_source_events.append(ev)) }
  }

  action randomKpPublication = {
    nondet i = 0.to(KeyPackagePublicationChoices.length() - 1).oneOf()
    all { attemptKpPublication(KeyPackagePublicationChoices.nth(i)) }
  }
  action randomKpClientTag = {
    nondet i = 0.to(KeyPackageClientTagChoices.length() - 1).oneOf()
    all { attemptKpClientTag(KeyPackageClientTagChoices.nth(i)) }
  }
  action randomKpAppComponents = {
    nondet i = 0.to(KeyPackageAppComponentsChoices.length() - 1).oneOf()
    all { attemptKpAppComponents(KeyPackageAppComponentsChoices.nth(i)) }
  }
  action randomKpSlotNewest = {
    nondet i = 0.to(KeyPackageSlotNewestChoices.length() - 1).oneOf()
    all { attemptKpSlotNewest(KeyPackageSlotNewestChoices.nth(i)) }
  }
  action randomKpSlotId = {
    nondet i = 0.to(KeyPackageSlotIdChoices.length() - 1).oneOf()
    all { attemptKpSlotId(KeyPackageSlotIdChoices.nth(i)) }
  }
  action randomKpSlotDedup = {
    nondet i = 0.to(KeyPackageSlotDedupChoices.length() - 1).oneOf()
    all { attemptKpSlotDedup(KeyPackageSlotDedupChoices.nth(i)) }
  }
  action randomKpSlotOrder = {
    nondet i = 0.to(KeyPackageSlotOrderChoices.length() - 1).oneOf()
    all { attemptKpSlotOrder(KeyPackageSlotOrderChoices.nth(i)) }
  }
  action randomWelcomeMixedCommit = {
    nondet i = 0.to(WelcomeMixedCommitChoices.length() - 1).oneOf()
    all { attemptWelcomeMixedCommit(WelcomeMixedCommitChoices.nth(i)) }
  }
  action randomWelcomeDecodeFailure = {
    nondet i = 0.to(WelcomeDecodeFailureChoices.length() - 1).oneOf()
    all { attemptWelcomeDecodeFailure(WelcomeDecodeFailureChoices.nth(i)) }
  }
  action randomPublishFanout = {
    nondet i = 0.to(PublishFanoutChoices.length() - 1).oneOf()
    all { attemptPublishFanout(PublishFanoutChoices.nth(i)) }
  }
  action randomReqAck = {
    nondet i = 0.to(ReqAckChoices.length() - 1).oneOf()
    all { attemptReqAck(ReqAckChoices.nth(i)) }
  }
  action randomSelect0x8014 = {
    nondet i = 0.to(Select0x8014Choices.length() - 1).oneOf()
    all { attemptSelect0x8014(Select0x8014Choices.nth(i)) }
  }
  action randomSelectFailclosed = {
    nondet i = 0.to(SelectFailclosedChoices.length() - 1).oneOf()
    all { attemptSelectFailclosed(SelectFailclosedChoices.nth(i)) }
  }
  action randomSelectNewer0x8014 = {
    nondet i = 0.to(SelectNewer0x8014Choices.length() - 1).oneOf()
    all { attemptSelectNewer0x8014(SelectNewer0x8014Choices.nth(i)) }
  }
  action randomSelectTransitional = {
    nondet i = 0.to(SelectTransitionalChoices.length() - 1).oneOf()
    all { attemptSelectTransitional(SelectTransitionalChoices.nth(i)) }
  }
  action randomSelectReceiverPolicy = {
    nondet i = 0.to(SelectReceiverPolicyChoices.length() - 1).oneOf()
    all { attemptSelectReceiverPolicy(SelectReceiverPolicyChoices.nth(i)) }
  }
  action randomSlotDeletion = {
    nondet i = 0.to(SlotDeletionChoices.length() - 1).oneOf()
    all { attemptSlotDeletion(SlotDeletionChoices.nth(i)) }
  }
  action randomSubscription = {
    nondet i = 0.to(SubscriptionChoices.length() - 1).oneOf()
    all { attemptSubscription(SubscriptionChoices.nth(i)) }
  }
  action randomWireSizeTreeSource = {
    nondet i = 0.to(WireSizeTreeSourceChoices.length() - 1).oneOf()
    all { attemptWireSizeTreeSource(WireSizeTreeSourceChoices.nth(i)) }
  }

  action step = any {
    randomKpPublication, randomKpClientTag, randomKpAppComponents,
    randomKpSlotNewest, randomKpSlotId, randomKpSlotDedup, randomKpSlotOrder,
    randomWelcomeMixedCommit, randomWelcomeDecodeFailure, randomPublishFanout,
    randomReqAck, randomSelect0x8014, randomSelectFailclosed,
    randomSelectNewer0x8014, randomSelectTransitional,
    randomSelectReceiverPolicy, randomSlotDeletion, randomSubscription,
    randomWireSizeTreeSource
  }
}
