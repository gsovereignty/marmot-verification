// Nostr transport v1 keypackage publication, selection, welcome envelopes,
// delivery, slot deletion, subscriptions, publish targets and wire size
// properties over the recorded event-template slice.
// Each predicate is an independent restatement of the cited
// transports/nostr.md clauses; it does not call the model's decision helpers.
module nostr_transport_delivery_properties {
  import types.* from "../protocol/types"
  import nostr_transport_delivery.* from "../protocol/nostr_transport_delivery"

  // P-NOSTR-KP-PUBLICATION-01. transports/nostr.md L674/1: the kind 30443
  // KeyPackage event is authored by the account identity that owns the
  // KeyPackage and MUST be signed as a normal Nostr event; its content is
  // serialized MLSMessage(mls_key_package) base64 and private init_key is
  // never published.
  val P_NOSTR_KP_PUBLICATION_01 = s.kp_publication_events.indices().forall(i => {
    val e = s.kp_publication_events[i]
    val x = e.input
    and {
      e.publication_valid ==
        (x.content_is_base64_mls_key_package and
          x.authored_by_keypackage_owner_account and
          x.signed_as_normal_nostr_event and not(x.private_init_key_published)),
      e.private_init_key_kept_private == not(x.private_init_key_published),
      x.private_init_key_published implies not(e.publication_valid),
      not(x.private_init_key_published) implies e.private_init_key_kept_private,
      (x.content_is_base64_mls_key_package and
        x.authored_by_keypackage_owner_account and
        x.signed_as_normal_nostr_event and
        not(x.private_init_key_published)) implies e.publication_valid
    }
  })

  val NV_P_NOSTR_KP_PUBLICATION_01 = s.kp_publication_events.indices().exists(i => {
    val e = s.kp_publication_events[i]
    val x = e.input
    or {
      e.publication_valid and e.private_init_key_kept_private and
        x.content_is_base64_mls_key_package and
        x.authored_by_keypackage_owner_account and
        x.signed_as_normal_nostr_event and
        not(x.private_init_key_published),
      not(e.publication_valid) and not(e.private_init_key_kept_private) and
        x.private_init_key_published
    }
  })

  // P-NOSTR-KP-CLIENT-TAG-01. transports/nostr.md L702-L703/6: the optional
  // NIP-89 client tag is self-reported display metadata and MUST NOT affect
  // KeyPackage validity, candidate selection, or group state; a receiver
  // treats multiple or out-of-bounds client tags as absent.
  val P_NOSTR_KP_CLIENT_TAG_01 = s.kp_client_tag_events.indices().forall(i => {
    val e = s.kp_client_tag_events[i]
    val x = e.input
    and {
      e.client_tag_metadata_only,
      not(e.client_tag_affects_validity_selection_or_state),
      e.client_tag_effectively_present ==
        (x.client_tag_count == 1 and x.first_value_valid_utf8_1_64),
      (x.client_tag_count > 1 or not(x.first_value_valid_utf8_1_64)) implies
        not(e.client_tag_effectively_present),
      (x.client_tag_count == 1 and x.first_value_valid_utf8_1_64) implies
        e.client_tag_effectively_present
    }
  })

  val NV_P_NOSTR_KP_CLIENT_TAG_01 = s.kp_client_tag_events.indices().exists(i => {
    val e = s.kp_client_tag_events[i]
    val x = e.input
    or {
      e.client_tag_effectively_present and e.client_tag_metadata_only and
        not(e.client_tag_affects_validity_selection_or_state) and
        x.client_tag_count == 1 and x.first_value_valid_utf8_1_64,
      not(e.client_tag_effectively_present) and
        (x.client_tag_count > 1 or not(x.first_value_valid_utf8_1_64))
    }
  })

  // P-NOSTR-KP-APP-COMPONENTS-01. transports/nostr.md L719-L720/10: the
  // app_components tag MUST include 0x8009 and v3-capable clients also
  // include 0x8011; receivers MUST still validate the decoded KeyPackage
  // LeafNode's support list and proof data, and the transport tag is only an
  // advertisement and fetch filter.
  val P_NOSTR_KP_APP_COMPONENTS_01 = s.kp_app_components_events.indices().forall(i => {
    val e = s.kp_app_components_events[i]
    val x = e.input
    and {
      e.app_components_tag_compliant ==
        (x.includes_0x8009 and
          (not(x.v3_capable_client) or x.includes_0x8011_when_v3)),
      e.leafnode_validation_required,
      e.transport_tag_is_advertisement_only,
      (x.v3_capable_client and not(x.includes_0x8011_when_v3)) implies
        not(e.app_components_tag_compliant),
      not(x.includes_0x8009) implies not(e.app_components_tag_compliant),
      (x.includes_0x8009 and
        (not(x.v3_capable_client) or x.includes_0x8011_when_v3)) implies
        e.app_components_tag_compliant
    }
  })

  val NV_P_NOSTR_KP_APP_COMPONENTS_01 = s.kp_app_components_events.indices().exists(i => {
    val e = s.kp_app_components_events[i]
    val x = e.input
    or {
      e.app_components_tag_compliant and e.leafnode_validation_required and
        x.includes_0x8009 and
        (not(x.v3_capable_client) or x.includes_0x8011_when_v3),
      not(e.app_components_tag_compliant) and
        (not(x.includes_0x8009) or
          (x.v3_capable_client and not(x.includes_0x8011_when_v3)))
    }
  })

  // P-NOSTR-KP-SLOT-NEWEST-01. transports/nostr.md L734-L735/12: for one
  // (author, kind, d) slot clients SHOULD keep the newest valid event by
  // created_at, with lower event id as the deterministic tie-breaker when
  // timestamps are equal.
  val P_NOSTR_KP_SLOT_NEWEST_01 = s.kp_slot_newest_events.indices().forall(i => {
    val e = s.kp_slot_newest_events[i]
    val x = e.input
    and {
      e.kept_as_newest_for_slot ==
        (x.same_slot_author_kind_d and x.valid_event and
          (x.timestamp_relation_to_held == "newer" or
            (x.timestamp_relation_to_held == "equal" and
              x.lower_event_id_on_equal_timestamp) or
            x.timestamp_relation_to_held == "no_held")),
      not(x.same_slot_author_kind_d) implies not(e.kept_as_newest_for_slot),
      not(x.valid_event) implies not(e.kept_as_newest_for_slot),
      x.timestamp_relation_to_held == "older" implies
        not(e.kept_as_newest_for_slot),
      (x.timestamp_relation_to_held == "equal" and
        not(x.lower_event_id_on_equal_timestamp)) implies
        not(e.kept_as_newest_for_slot),
      (x.same_slot_author_kind_d and x.valid_event and
        x.timestamp_relation_to_held == "newer") implies
        e.kept_as_newest_for_slot
    }
  })

  val NV_P_NOSTR_KP_SLOT_NEWEST_01 = s.kp_slot_newest_events.indices().exists(i => {
    val e = s.kp_slot_newest_events[i]
    val x = e.input
    or {
      e.kept_as_newest_for_slot and x.same_slot_author_kind_d and x.valid_event and
        x.timestamp_relation_to_held == "newer",
      not(e.kept_as_newest_for_slot) and x.same_slot_author_kind_d and
        x.valid_event and x.timestamp_relation_to_held == "older"
    }
  })

  // P-NOSTR-KP-SLOT-ID-01. transports/nostr.md L747-L748/13: a device reuses
  // d_secondary for every replacement KeyPackage of ciphersuite cs, MUST NOT
  // generate an unrelated second random d for its account, and d_primary MUST
  // NOT be derived from account key, leaf key, KeyPackageRef, device label or
  // other identity material.
  val P_NOSTR_KP_SLOT_ID_01 = s.kp_slot_id_events.indices().forall(i => {
    val e = s.kp_slot_id_events[i]
    val x = e.input
    and {
      e.slot_id_compliant ==
        (not(x.generates_unrelated_second_random_d) and
          not(x.d_primary_derived_from_identity_material) and
          (if (x.ciphersuite == "0x0001")
            (x.uses_canonical_primary_slot_for_0x0001 and
              x.retains_primary_locally_for_device_lifetime)
            else x.derives_secondary_from_primary)),
      e.unrelated_second_random_d_generated ==
        x.generates_unrelated_second_random_d,
      e.primary_derived_from_identity_material ==
        x.d_primary_derived_from_identity_material,
      x.generates_unrelated_second_random_d implies not(e.slot_id_compliant),
      x.d_primary_derived_from_identity_material implies
        not(e.slot_id_compliant),
      (x.ciphersuite != "0x0001" and x.derives_secondary_from_primary and
        not(x.generates_unrelated_second_random_d) and
        not(x.d_primary_derived_from_identity_material)) implies
        e.slot_id_compliant
    }
  })

  val NV_P_NOSTR_KP_SLOT_ID_01 = s.kp_slot_id_events.indices().exists(i => {
    val e = s.kp_slot_id_events[i]
    val x = e.input
    or {
      e.slot_id_compliant and not(x.generates_unrelated_second_random_d) and
        not(x.d_primary_derived_from_identity_material),
      not(e.slot_id_compliant) and e.unrelated_second_random_d_generated and
        x.generates_unrelated_second_random_d,
      not(e.slot_id_compliant) and e.primary_derived_from_identity_material and
        x.d_primary_derived_from_identity_material
    }
  })

  // P-NOSTR-KP-SLOT-DEDUP-01. transports/nostr.md L754-L758/15: extra
  // unrelated slots are still covered by slot cleanup; a client that still
  // publishes into unrelated slots keeps publishing into its canonical slots
  // and SHOULD delete the others, and until it does an inviter treats each
  // unrelated slot as a separate logical device; a device can join through
  // only one Welcome.
  val P_NOSTR_KP_SLOT_DEDUP_01 = s.kp_slot_dedup_events.indices().forall(i => {
    val e = s.kp_slot_dedup_events[i]
    val x = e.input
    and {
      e.cleanup_should_delete_other_slots == x.publishes_into_unrelated_slot,
      e.canonical_slots_kept_publishing ==
        (not(x.publishes_into_unrelated_slot) or
          x.keeps_publishing_canonical_slots),
      e.unrelated_slot_kept_separate_logical_device ==
        x.publishes_into_unrelated_slot,
      e.device_joins_through_only_one_welcome,
      (x.publishes_into_unrelated_slot and
        not(x.keeps_publishing_canonical_slots)) implies
        not(e.canonical_slots_kept_publishing),
      x.publishes_into_unrelated_slot implies
        e.cleanup_should_delete_other_slots
    }
  })

  val NV_P_NOSTR_KP_SLOT_DEDUP_01 = s.kp_slot_dedup_events.indices().exists(i => {
    val e = s.kp_slot_dedup_events[i]
    val x = e.input
    or {
      e.cleanup_should_delete_other_slots and
        e.unrelated_slot_kept_separate_logical_device and
        x.publishes_into_unrelated_slot,
      not(e.cleanup_should_delete_other_slots) and
        not(e.unrelated_slot_kept_separate_logical_device) and
        not(x.publishes_into_unrelated_slot) and
        e.canonical_slots_kept_publishing
    }
  })

  // P-NOSTR-KP-SLOT-ORDER-01. transports/nostr.md L760-L761/16: when
  // candidates from different (author, kind, d) slots are otherwise
  // equivalent after foundation ranking, clients SHOULD order them by the
  // lexicographically lower decoded KeyPackageRef from the i tag (hex-decoded
  // before comparison); this order applies only when selection must leave
  // some out and never removes a fresh candidate selection would add.
  val P_NOSTR_KP_SLOT_ORDER_01 = s.kp_slot_order_events.indices().forall(i => {
    val e = s.kp_slot_order_events[i]
    val x = e.input
    and {
      e.comparison_uses_decoded_bytes ==
        x.i_tag_hex_decoded_before_comparison,
      e.order_tiebreak_applies ==
        (x.candidates_equivalent_after_foundation_ranking and
          x.selection_must_leave_some_out),
      e.candidate_a_ordered_before_b ==
        (x.i_tag_hex_decoded_before_comparison and
          x.candidates_equivalent_after_foundation_ranking and
          x.selection_must_leave_some_out and
          x.candidate_a_decoded_i_tag_lower and
          not(x.candidate_b_decoded_i_tag_lower)),
      e.order_never_removes_fresh_candidate,
      not(x.i_tag_hex_decoded_before_comparison) implies
        not(e.candidate_a_ordered_before_b),
      not(x.candidates_equivalent_after_foundation_ranking) implies
        not(e.candidate_a_ordered_before_b),
      not(x.selection_must_leave_some_out) implies
        not(e.candidate_a_ordered_before_b),
      (x.i_tag_hex_decoded_before_comparison and
        x.candidates_equivalent_after_foundation_ranking and
        x.selection_must_leave_some_out and
        x.candidate_a_decoded_i_tag_lower and
        not(x.candidate_b_decoded_i_tag_lower)) implies
        e.candidate_a_ordered_before_b
    }
  })

  val NV_P_NOSTR_KP_SLOT_ORDER_01 = s.kp_slot_order_events.indices().exists(i => {
    val e = s.kp_slot_order_events[i]
    val x = e.input
    or {
      e.candidate_a_ordered_before_b and e.comparison_uses_decoded_bytes and
        e.order_tiebreak_applies and x.candidate_a_decoded_i_tag_lower and
        not(x.candidate_b_decoded_i_tag_lower),
      not(e.candidate_a_ordered_before_b) and e.order_tiebreak_applies and
        x.candidates_equivalent_after_foundation_ranking and
        not(x.candidate_a_decoded_i_tag_lower)
    }
  })

  // P-NOSTR-WELCOME-MIXED-COMMIT-01. transports/nostr.md L369-L371/1:
  // unlike 0xf2e1 ratchet_tree_reference, one Add Commit MAY mix kind 442
  // (0x8014) and legacy kind 444 (non-0x8014) deliveries under the default
  // transitional policy because Welcome envelopes are per-delivery rather
  // than Commit-wide.
  val P_NOSTR_WELCOME_MIXED_COMMIT_01 = s.welcome_mixed_commit_events.indices().forall(i => {
    val e = s.welcome_mixed_commit_events[i]
    val x = e.input
    and {
      e.mixed_delivery_permitted ==
        (x.default_transitional_policy and x.commit_adds_multiple_members and
          x.kind442_delivery_for_0x8014_member_present and
          x.legacy_kind444_non_0x8014_delivery_present),
      e.kind442_delivery_properly_wrapped ==
        (not(x.kind442_delivery_for_0x8014_member_present) or
          x.kind442_delivery_uses_target_wrap_pk_and_ref),
      e.kind444_delivery_carries_relays ==
        (not(x.legacy_kind444_non_0x8014_delivery_present) or
          x.kind444_delivery_carries_relays_tag),
      not(e.sibling_0x8014_delivery_downgraded),
      (x.kind442_delivery_for_0x8014_member_present and
        x.legacy_kind444_non_0x8014_delivery_present and
        x.default_transitional_policy and x.commit_adds_multiple_members) implies
        e.mixed_delivery_permitted,
      (not(x.default_transitional_policy) or
        x.kind442_delivery_for_0x8014_member_present or
        not(x.legacy_kind444_non_0x8014_delivery_present)) implies
        not(e.mixed_delivery_permitted) or
        (x.default_transitional_policy and x.commit_adds_multiple_members and
          x.kind442_delivery_for_0x8014_member_present and
          x.legacy_kind444_non_0x8014_delivery_present)
    }
  })

  val NV_P_NOSTR_WELCOME_MIXED_COMMIT_01 = s.welcome_mixed_commit_events.indices().exists(i => {
    val e = s.welcome_mixed_commit_events[i]
    val x = e.input
    or {
      e.mixed_delivery_permitted and e.kind442_delivery_properly_wrapped and
        e.kind444_delivery_carries_relays and
        not(e.sibling_0x8014_delivery_downgraded) and
        x.default_transitional_policy and x.commit_adds_multiple_members,
      not(e.mixed_delivery_permitted) and not(x.default_transitional_policy) and
        not(e.sibling_0x8014_delivery_downgraded)
    }
  })

  // P-NOSTR-WELCOME-DECODE-FAILURE-01. transports/nostr.md L510-L511/7: on
  // any decoding, padding or payload-validation failure in step 4 or step 6,
  // reject the delivery and leave candidate KeyPackage K untouched; an
  // unmatched trial decapsulation in step 5 is silently ignored as a
  // non-target delivery.
  val P_NOSTR_WELCOME_DECODE_FAILURE_01 = s.welcome_decode_failure_events.indices().forall(i => {
    val e = s.welcome_decode_failure_events[i]
    val x = e.input
    and {
      e.delivery_rejected == (x.failure_stage != "none"),
      e.candidate_key_state_left_untouched,
      e.silently_ignored_as_non_target ==
        (x.trial_decapsulation_unmatched_non_target and
          x.failure_stage == "none"),
      (x.failure_stage != "none") implies
        (e.delivery_rejected and e.candidate_key_state_left_untouched),
      (x.trial_decapsulation_unmatched_non_target and
        x.failure_stage == "none") implies e.silently_ignored_as_non_target,
      (x.failure_stage != "none" or
        not(x.trial_decapsulation_unmatched_non_target)) implies
        not(e.silently_ignored_as_non_target) or
        (x.trial_decapsulation_unmatched_non_target and x.failure_stage == "none")
    }
  })

  val NV_P_NOSTR_WELCOME_DECODE_FAILURE_01 = s.welcome_decode_failure_events.indices().exists(i => {
    val e = s.welcome_decode_failure_events[i]
    val x = e.input
    or {
      e.delivery_rejected and e.candidate_key_state_left_untouched and
        not(e.silently_ignored_as_non_target) and x.failure_stage != "none",
      not(e.delivery_rejected) and e.candidate_key_state_left_untouched and
        e.silently_ignored_as_non_target and x.failure_stage == "none" and
        x.trial_decapsulation_unmatched_non_target
    }
  })

  // P-NOSTR-PUBLISH-FANOUT-01. transports/nostr.md L927/1: the sender MUST
  // attempt publication of the same signed event to every snapshotted relay
  // local policy permits; a first accepted acknowledgement can satisfy the
  // publish lifecycle but does not permit skipping other permitted targets;
  // each target remains outstanding across process restart until at least one
  // attempt or recorded local policy prohibition; the obligation ends when
  // every target is complete or the transport object reaches authenticated
  // expiration; later fanout does not keep or return the group to
  // PendingPublish, undo canonical apply, or re-stage the Commit; a later
  // routing rotation does not rewrite the fanout obligation.
  val P_NOSTR_PUBLISH_FANOUT_01 = s.publish_fanout_events.indices().forall(i => {
    val e = s.publish_fanout_events[i]
    val x = e.input
    and {
      not(e.first_ack_permits_skipping_remaining_targets),
      e.must_attempt_every_permitted_snapshotted_target,
      e.fanout_obligation_complete == x.targets_complete_or_transport_expired,
      e.target_stays_outstanding_across_restart ==
        x.target_has_no_attempt_and_policy_permits,
      not(e.routing_rotation_rewrites_fanout_obligation),
      not(e.later_fanout_returns_pending_publish_or_restages),
      (x.first_accepted_ack_received and
        x.remaining_permitted_targets_unattempted) implies
        not(e.first_ack_permits_skipping_remaining_targets),
      x.target_has_no_attempt_and_policy_permits implies
        e.target_stays_outstanding_across_restart,
      x.targets_complete_or_transport_expired implies
        e.fanout_obligation_complete
    }
  })

  val NV_P_NOSTR_PUBLISH_FANOUT_01 = s.publish_fanout_events.indices().exists(i => {
    val e = s.publish_fanout_events[i]
    val x = e.input
    or {
      not(e.first_ack_permits_skipping_remaining_targets) and
        e.must_attempt_every_permitted_snapshotted_target and
        x.first_accepted_ack_received and
        x.remaining_permitted_targets_unattempted,
      e.fanout_obligation_complete and x.targets_complete_or_transport_expired and
        e.must_attempt_every_permitted_snapshotted_target,
      not(e.fanout_obligation_complete) and
        not(x.targets_complete_or_transport_expired) and
        e.target_stays_outstanding_across_restart
    }
  })

  // P-NOSTR-REQ-ACK-01. transports/nostr.md L952-L953/2: a publish is
  // acknowledged by accepting OK or by the relay returning that exact event
  // with valid id and signature in answer to a REQ (including an existing
  // subscription); a REQ that does not return the event shows nothing about
  // whether the relay stored or forwarded it earlier and a client MUST NOT
  // treat it as evidence that publication failed.
  val P_NOSTR_REQ_ACK_01 = s.req_ack_events.indices().forall(i => {
    val e = s.req_ack_events[i]
    val x = e.input
    and {
      e.publish_acknowledged ==
        (x.reply_kind == "ok_accept" or
          (x.reply_kind == "req_with_event" and
            x.returned_event_id_and_sig_valid)),
      e.shows_nothing_about_earlier_store_or_forward ==
        (x.reply_kind == "req_without_event"),
      not(e.treated_as_evidence_publication_failed),
      (x.reply_kind == "ok_reject" or x.reply_kind == "error" or
        x.reply_kind == "timeout" or x.reply_kind == "no_response" or
        x.reply_kind == "req_without_event") implies
        not(e.publish_acknowledged),
      (x.reply_kind == "req_with_event" and
        not(x.returned_event_id_and_sig_valid)) implies
        not(e.publish_acknowledged),
      x.reply_kind == "ok_accept" implies e.publish_acknowledged,
      (x.reply_kind == "req_with_event" and
        x.returned_event_id_and_sig_valid) implies e.publish_acknowledged
    }
  })

  val NV_P_NOSTR_REQ_ACK_01 = s.req_ack_events.indices().exists(i => {
    val e = s.req_ack_events[i]
    val x = e.input
    or {
      e.publish_acknowledged and
        (x.reply_kind == "ok_accept" or
          (x.reply_kind == "req_with_event" and
            x.returned_event_id_and_sig_valid)),
      not(e.publish_acknowledged) and
        e.shows_nothing_about_earlier_store_or_forward and
        not(e.treated_as_evidence_publication_failed) and
        x.reply_kind == "req_without_event"
    }
  })

  // P-NOSTR-SELECT-0X8014-01. transports/nostr.md L535-L536/1 and L537/2:
  // when a valid 0x8014 entry is present in KeyPackage.extensions the inviter
  // MUST deliver the Welcome as kind 442 under that KeyPackage's 0x8014
  // wrap_pk and key_package_ref, omitting relays, and MUST NOT downgrade to
  // legacy classical kind 444.
  val P_NOSTR_SELECT_0X8014_01 = s.select_0x8014_events.indices().forall(i => {
    val e = s.select_0x8014_events[i]
    val x = e.input
    and {
      e.kind442_delivery_required ==
        x.valid_0x8014_entry_present_in_extensions,
      e.kind444_downgrade_forbidden ==
        x.valid_0x8014_entry_present_in_extensions,
      e.delivery_compliant ==
        (if (x.valid_0x8014_entry_present_in_extensions)
          (x.delivered_as_kind442 and not(x.delivered_as_kind444) and
            x.uses_target_wrap_pk_and_keypackage_ref and x.omits_relays_tag)
          else true),
      (x.valid_0x8014_entry_present_in_extensions and
        x.delivered_as_kind444) implies not(e.delivery_compliant),
      (x.valid_0x8014_entry_present_in_extensions and
        not(x.uses_target_wrap_pk_and_keypackage_ref)) implies
        not(e.delivery_compliant),
      (x.valid_0x8014_entry_present_in_extensions and
        not(x.omits_relays_tag)) implies not(e.delivery_compliant),
      (not(x.valid_0x8014_entry_present_in_extensions)) implies
        (not(e.kind442_delivery_required) and
          not(e.kind444_downgrade_forbidden))
    }
  })

  val NV_P_NOSTR_SELECT_0X8014_01 = s.select_0x8014_events.indices().exists(i => {
    val e = s.select_0x8014_events[i]
    val x = e.input
    or {
      e.delivery_compliant and e.kind442_delivery_required and
        e.kind444_downgrade_forbidden and
        x.valid_0x8014_entry_present_in_extensions and
        x.delivered_as_kind442 and not(x.delivered_as_kind444),
      not(e.delivery_compliant) and
        x.valid_0x8014_entry_present_in_extensions and x.delivered_as_kind444,
      e.delivery_compliant and not(e.kind442_delivery_required) and
        not(x.valid_0x8014_entry_present_in_extensions)
    }
  })

  // P-NOSTR-SELECT-FAILCLOSED-01. transports/nostr.md L539/3,
  // L540-L541/10 and L542-L547/4: a malformed or unsupported 0x8014 entry,
  // or app_components listing 0x8014 without a 0x8014 extension entry, fails
  // closed with no silent downgrade to kind 444; a kind 30443 candidate is
  // rejected during validation and an invalid kind 463 ReInit offer is
  // rejected while primary_creator MUST NOT omit the surviving leaf and MUST
  // hold or abort Phase-1 ReInit until a valid offer exists.
  val P_NOSTR_SELECT_FAILCLOSED_01 = s.select_failclosed_events.indices().forall(i => {
    val e = s.select_failclosed_events[i]
    val x = e.input
    and {
      e.fail_closed_required == (x.failure_case != "valid_0x8014"),
      not(e.silent_fallback_permitted),
      e.candidate_or_offer_rejected == (x.failure_case != "valid_0x8014"),
      e.reinit_held_or_aborted_until_valid_offer ==
        (x.failure_case != "valid_0x8014" and
          x.candidate_kind == "kind463_reinit_offer"),
      not(e.primary_creator_omits_leaf_or_mixes_remove),
      (x.failure_case == "malformed_0x8014" or
        x.failure_case == "unsupported_0x8014" or
        x.failure_case == "app_components_lists_without_extension") implies
        (e.fail_closed_required and e.candidate_or_offer_rejected and
          not(e.silent_fallback_permitted)),
      (x.failure_case != "valid_0x8014" and
        x.candidate_kind == "kind463_reinit_offer") implies
        e.reinit_held_or_aborted_until_valid_offer,
      (x.failure_case != "valid_0x8014" and
        x.candidate_kind != "kind463_reinit_offer") implies
        not(e.reinit_held_or_aborted_until_valid_offer)
    }
  })

  val NV_P_NOSTR_SELECT_FAILCLOSED_01 = s.select_failclosed_events.indices().exists(i => {
    val e = s.select_failclosed_events[i]
    val x = e.input
    or {
      e.fail_closed_required and not(e.silent_fallback_permitted) and
        e.candidate_or_offer_rejected and
        not(e.primary_creator_omits_leaf_or_mixes_remove) and
        x.failure_case != "valid_0x8014",
      e.reinit_held_or_aborted_until_valid_offer and
        x.candidate_kind == "kind463_reinit_offer" and
        x.failure_case != "valid_0x8014",
      not(e.fail_closed_required) and not(e.candidate_or_offer_rejected) and
        x.failure_case == "valid_0x8014" and
        not(e.reinit_held_or_aborted_until_valid_offer)
    }
  })

  // P-NOSTR-SELECT-NEWER-0X8014-01. transports/nostr.md L549-L552/5 and /5.2:
  // consistent with the per-slot newest-event rule, an inviter MUST NOT
  // select an older pre-0x8014 candidate in slot (author, kind 30443, d) when
  // it has observed a newer valid 0x8014-bearing candidate in that slot, and
  // MAY query multiple write-capable relays from the account's kind 10002
  // list to reduce single-relay withholding risk.
  val P_NOSTR_SELECT_NEWER_0X8014_01 = s.select_newer_0x8014_events.indices().forall(i => {
    val e = s.select_newer_0x8014_events[i]
    val x = e.input
    and {
      e.older_pre_0x8014_selection_forbidden ==
        (x.newer_valid_0x8014_candidate_in_slot_observed and
          x.considering_older_pre_0x8014_candidate_same_slot),
      e.older_pre_0x8014_selection_permitted ==
        not(x.newer_valid_0x8014_candidate_in_slot_observed and
          x.considering_older_pre_0x8014_candidate_same_slot),
      e.multiple_relay_query_permitted,
      (x.newer_valid_0x8014_candidate_in_slot_observed and
        x.considering_older_pre_0x8014_candidate_same_slot) implies
        (e.older_pre_0x8014_selection_forbidden and
          not(e.older_pre_0x8014_selection_permitted)),
      (not(x.newer_valid_0x8014_candidate_in_slot_observed) or
        not(x.considering_older_pre_0x8014_candidate_same_slot)) implies
        e.older_pre_0x8014_selection_permitted
    }
  })

  val NV_P_NOSTR_SELECT_NEWER_0X8014_01 = s.select_newer_0x8014_events.indices().exists(i => {
    val e = s.select_newer_0x8014_events[i]
    val x = e.input
    or {
      e.older_pre_0x8014_selection_forbidden and
        not(e.older_pre_0x8014_selection_permitted) and
        e.multiple_relay_query_permitted and
        x.newer_valid_0x8014_candidate_in_slot_observed and
        x.considering_older_pre_0x8014_candidate_same_slot,
      not(e.older_pre_0x8014_selection_forbidden) and
        e.older_pre_0x8014_selection_permitted and
        not(x.newer_valid_0x8014_candidate_in_slot_observed)
    }
  })

  // P-NOSTR-SELECT-TRANSITIONAL-01. transports/nostr.md L553-L555/6 and
  // L555-L558/7: if the selected valid KeyPackage genuinely omits 0x8014,
  // under default transitional policy the inviter MAY deliver a legacy
  // kind 444 Welcome including relays for that non-0x8014 KeyPackage only
  // (never downgrading sibling 0x8014 deliveries of the same Commit); under
  // a strict PQ-Welcome-required local policy the inviter MUST exclude
  // non-0x8014 kind 30443 KeyPackages before committing and MUST hold or
  // abort Phase-1 ReInit for a non-0x8014 kind 463 ReInit offer.
  val P_NOSTR_SELECT_TRANSITIONAL_01 = s.select_transitional_events.indices().forall(i => {
    val e = s.select_transitional_events[i]
    val x = e.input
    and {
      e.legacy_kind444_delivery_permitted ==
        (x.selected_valid_keypackage_omits_0x8014 and
          x.default_transitional_policy and
          not(x.strict_pq_welcome_required_policy) and
          x.kind444_targets_only_the_non_0x8014_keypackage),
      not(e.sibling_0x8014_downgrade_permitted),
      e.strict_policy_compliant ==
        (not(x.strict_pq_welcome_required_policy) or
          (x.strict_excludes_non_0x8014_30443_before_commit and
            x.strict_holds_or_aborts_non_0x8014_reinit_offer)),
      x.strict_pq_welcome_required_policy implies
        not(e.legacy_kind444_delivery_permitted),
      (x.selected_valid_keypackage_omits_0x8014 and
        x.default_transitional_policy and
        not(x.strict_pq_welcome_required_policy) and
        x.kind444_targets_only_the_non_0x8014_keypackage) implies
        e.legacy_kind444_delivery_permitted,
      not(x.selected_valid_keypackage_omits_0x8014) implies
        not(e.legacy_kind444_delivery_permitted),
      not(x.kind444_targets_only_the_non_0x8014_keypackage) implies
        not(e.legacy_kind444_delivery_permitted)
    }
  })

  val NV_P_NOSTR_SELECT_TRANSITIONAL_01 = s.select_transitional_events.indices().exists(i => {
    val e = s.select_transitional_events[i]
    val x = e.input
    or {
      e.legacy_kind444_delivery_permitted and
        not(e.sibling_0x8014_downgrade_permitted) and
        x.selected_valid_keypackage_omits_0x8014 and
        x.default_transitional_policy and
        not(x.strict_pq_welcome_required_policy) and
        x.kind444_targets_only_the_non_0x8014_keypackage,
      not(e.legacy_kind444_delivery_permitted) and
        x.strict_pq_welcome_required_policy and
        e.strict_policy_compliant,
      not(e.legacy_kind444_delivery_permitted) and
        not(e.strict_policy_compliant) and
        x.strict_pq_welcome_required_policy and
        (not(x.strict_excludes_non_0x8014_30443_before_commit) or
          not(x.strict_holds_or_aborts_non_0x8014_reinit_offer))
    }
  })

  // P-NOSTR-SELECT-RECEIVER-POLICY-01. transports/nostr.md L565-L566/8 and
  // L566-L570/9: by default a 0x8014-capable receiver MUST accept both kind
  // 442 and legacy classical kind 444 Welcome rumors; clients MAY offer an
  // opt-in strict PQ-Welcome-only receiver policy that rejects legacy kind
  // 444 deliveries, any refusal applies solely to that delivery leaving
  // KeyPackages untouched, and kinds 452..456 device-pairing gift wraps are
  // never rejected.
  val P_NOSTR_SELECT_RECEIVER_POLICY_01 = s.select_receiver_policy_events.indices().forall(i => {
    val e = s.select_receiver_policy_events[i]
    val x = e.input
    and {
      e.kind442_accepted == x.receiver_is_0x8014_capable,
      e.kind444_legacy_accepted ==
        (x.receiver_is_0x8014_capable and
          x.default_transitional_receiver_policy and
          not(x.strict_pq_welcome_only_opt_in)),
      e.pairing_delivery_accepted,
      e.refusal_leaves_keypackages_untouched,
      e.delivery_accepted ==
        (if (x.delivery_kind == "kind442")
          e.kind442_accepted
        else if (x.delivery_kind == "kind444_legacy")
          e.kind444_legacy_accepted
        else e.pairing_delivery_accepted),
      (x.receiver_is_0x8014_capable and
        x.default_transitional_receiver_policy and
        not(x.strict_pq_welcome_only_opt_in)) implies
        (e.kind442_accepted and e.kind444_legacy_accepted),
      (x.receiver_is_0x8014_capable and
        x.strict_pq_welcome_only_opt_in) implies
        not(e.kind444_legacy_accepted),
      x.delivery_kind == "pairing_452_456" implies
        (e.pairing_delivery_accepted and e.delivery_accepted)
    }
  })

  val NV_P_NOSTR_SELECT_RECEIVER_POLICY_01 = s.select_receiver_policy_events.indices().exists(i => {
    val e = s.select_receiver_policy_events[i]
    val x = e.input
    or {
      e.kind442_accepted and e.kind444_legacy_accepted and
        e.pairing_delivery_accepted and
        e.refusal_leaves_keypackages_untouched and
        x.receiver_is_0x8014_capable and
        x.default_transitional_receiver_policy and
        not(x.strict_pq_welcome_only_opt_in),
      not(e.kind444_legacy_accepted) and e.kind442_accepted and
        e.pairing_delivery_accepted and e.refusal_leaves_keypackages_untouched and
        x.strict_pq_welcome_only_opt_in,
      e.pairing_delivery_accepted and x.delivery_kind == "pairing_452_456" and
        e.delivery_accepted
    }
  })

  // P-NOSTR-SLOT-DELETION-01. transports/nostr.md L790-L791/1.2: an inviter
  // SHOULD fetch the account's kind 5 deletion requests for kind 30443
  // together with its KeyPackages, and MUST NOT select a candidate covered
  // by a deletion request it holds.
  val P_NOSTR_SLOT_DELETION_01 = s.slot_deletion_events.indices().forall(i => {
    val e = s.slot_deletion_events[i]
    val x = e.input
    and {
      e.candidate_covered_by_held_request ==
        (x.inviter_holds_deletion_request and
          x.request_valid_signed_kind5_same_author_matching_a_tag and
          x.candidate_at_or_before_request_created_at and
          x.slot_covered_directly_or_derived_secondary),
      e.candidate_selection_permitted ==
        not(x.inviter_holds_deletion_request and
          x.request_valid_signed_kind5_same_author_matching_a_tag and
          x.candidate_at_or_before_request_created_at and
          x.slot_covered_directly_or_derived_secondary),
      e.fetch_kind5_with_keypackages,
      (x.inviter_holds_deletion_request and
        x.request_valid_signed_kind5_same_author_matching_a_tag and
        x.candidate_at_or_before_request_created_at and
        x.slot_covered_directly_or_derived_secondary) implies
        (e.candidate_covered_by_held_request and
          not(e.candidate_selection_permitted)),
      not(x.inviter_holds_deletion_request or
        not(x.request_valid_signed_kind5_same_author_matching_a_tag) or
        not(x.candidate_at_or_before_request_created_at) or
        not(x.slot_covered_directly_or_derived_secondary)) implies
        e.candidate_selection_permitted
    }
  })

  val NV_P_NOSTR_SLOT_DELETION_01 = s.slot_deletion_events.indices().exists(i => {
    val e = s.slot_deletion_events[i]
    val x = e.input
    or {
      e.candidate_covered_by_held_request and
        not(e.candidate_selection_permitted) and
        e.fetch_kind5_with_keypackages and
        x.inviter_holds_deletion_request and
        x.request_valid_signed_kind5_same_author_matching_a_tag and
        x.candidate_at_or_before_request_created_at and
        x.slot_covered_directly_or_derived_secondary,
      not(e.candidate_covered_by_held_request) and
        e.candidate_selection_permitted and e.fetch_kind5_with_keypackages and
        not(x.inviter_holds_deletion_request)
    }
  })

  // P-NOSTR-SUBSCRIPTION-01. transports/nostr.md L897-L901/3: a client
  // subscribes to group messages (kind 445) with a #h filter equal to the
  // current nostr_group_id or each prior routing id rotation still requires,
  // fetched from one or more relays in the routing state associated with that
  // id; fetching from every relay is not an interop requirement, and the
  // filter does not replace receiver validation of the signed event and exact
  // h tag.
  val P_NOSTR_SUBSCRIPTION_01 = s.subscription_events.indices().forall(i => {
    val e = s.subscription_events[i]
    val x = e.input
    and {
      e.group_subscription_h_filter_valid ==
        (if (x.subscription_kind == "kind445_group_messages")
          (x.h_filter_matches_current_routing_id or
            x.h_filter_matches_prior_required_routing_id)
          else true),
      e.group_fetch_from_routing_state_relays ==
        (if (x.subscription_kind == "kind445_group_messages")
          x.fetched_from_one_or_more_relays_in_routing_state
          else true),
      not(e.every_relay_fetch_required),
      not(e.filter_replaces_receiver_validation),
      (x.subscription_kind == "kind445_group_messages" and
        not(x.h_filter_matches_current_routing_id) and
        not(x.h_filter_matches_prior_required_routing_id)) implies
        not(e.group_subscription_h_filter_valid),
      (x.subscription_kind == "kind445_group_messages" and
        (x.h_filter_matches_current_routing_id or
          x.h_filter_matches_prior_required_routing_id)) implies
        e.group_subscription_h_filter_valid,
      (x.subscription_kind == "kind445_group_messages" and
        not(x.fetched_from_one_or_more_relays_in_routing_state)) implies
        not(e.group_fetch_from_routing_state_relays)
    }
  })

  val NV_P_NOSTR_SUBSCRIPTION_01 = s.subscription_events.indices().exists(i => {
    val e = s.subscription_events[i]
    val x = e.input
    or {
      e.group_subscription_h_filter_valid and
        e.group_fetch_from_routing_state_relays and
        not(e.every_relay_fetch_required) and
        not(e.filter_replaces_receiver_validation) and
        x.subscription_kind == "kind445_group_messages" and
        (x.h_filter_matches_current_routing_id or
          x.h_filter_matches_prior_required_routing_id),
      not(e.group_subscription_h_filter_valid) and
        x.subscription_kind == "kind445_group_messages" and
        not(x.h_filter_matches_current_routing_id) and
        not(x.h_filter_matches_prior_required_routing_id),
      not(e.group_fetch_from_routing_state_relays) and
        x.subscription_kind == "kind445_group_messages" and
        not(x.fetched_from_one_or_more_relays_in_routing_state)
    }
  })

  // P-NOSTR-WIRE-SIZE-TREE-SOURCE-01. transports/nostr.md L583-L585/1 and
  // /1.2: above the inline 64 KiB threshold, an inviter SHOULD use 0xf2e1
  // external ratchet-tree delivery when every added KeyPackage advertises
  // 0xf2e1, and MUST stay inline when any added KeyPackage lacks 0xf2e1.
  val P_NOSTR_WIRE_SIZE_TREE_SOURCE_01 = s.wire_size_tree_source_events.indices().forall(i => {
    val e = s.wire_size_tree_source_events[i]
    val x = e.input
    and {
      e.external_tree_should_be_used ==
        (x.serialized_welcome_size_above_64kib_threshold and
          x.every_added_keypackage_advertises_0xf2e1 and
          not(x.any_added_keypackage_lacks_0xf2e1)),
      e.must_stay_inline ==
        (x.serialized_welcome_size_above_64kib_threshold and
          x.any_added_keypackage_lacks_0xf2e1),
      e.tree_source_compliant ==
        (if (x.serialized_welcome_size_above_64kib_threshold and
          x.any_added_keypackage_lacks_0xf2e1)
          x.stays_inline
        else if (x.serialized_welcome_size_above_64kib_threshold and
          x.every_added_keypackage_advertises_0xf2e1 and
          not(x.any_added_keypackage_lacks_0xf2e1))
          x.external_ratchet_tree_used
        else true),
      (x.serialized_welcome_size_above_64kib_threshold and
        x.any_added_keypackage_lacks_0xf2e1) implies
        (e.must_stay_inline and not(e.external_tree_should_be_used)),
      (x.serialized_welcome_size_above_64kib_threshold and
        x.every_added_keypackage_advertises_0xf2e1 and
        not(x.any_added_keypackage_lacks_0xf2e1)) implies
        (e.external_tree_should_be_used and not(e.must_stay_inline)),
      (x.serialized_welcome_size_above_64kib_threshold and
        x.any_added_keypackage_lacks_0xf2e1 and not(x.stays_inline)) implies
        not(e.tree_source_compliant)
    }
  })

  val NV_P_NOSTR_WIRE_SIZE_TREE_SOURCE_01 = s.wire_size_tree_source_events.indices().exists(i => {
    val e = s.wire_size_tree_source_events[i]
    val x = e.input
    or {
      e.external_tree_should_be_used and not(e.must_stay_inline) and
        e.tree_source_compliant and x.every_added_keypackage_advertises_0xf2e1 and
        x.external_ratchet_tree_used,
      e.must_stay_inline and not(e.external_tree_should_be_used) and
        e.tree_source_compliant and x.stays_inline,
      e.must_stay_inline and not(e.tree_source_compliant) and
        not(x.stays_inline) and x.serialized_welcome_size_above_64kib_threshold
    }
  })

  run PropertyWitness_P_NOSTR_KP_PUBLICATION_01 = init
    .then(attemptKpPublication(KeyPackagePublicationChoices.nth(0)))
    .then(attemptKpPublication(KeyPackagePublicationChoices.nth(1)))
    .then(attemptKpPublication(KeyPackagePublicationChoices.nth(2)))
    .then(attemptKpPublication(KeyPackagePublicationChoices.nth(3)))
    .then(attemptKpPublication(KeyPackagePublicationChoices.nth(4)))
    .expect(P_NOSTR_KP_PUBLICATION_01 and NV_P_NOSTR_KP_PUBLICATION_01 and
      s.kp_publication_events[0].publication_valid and
      s.kp_publication_events[0].private_init_key_kept_private and
      not(s.kp_publication_events[1].publication_valid) and
      not(s.kp_publication_events[2].publication_valid) and
      not(s.kp_publication_events[3].publication_valid) and
      not(s.kp_publication_events[4].publication_valid) and
      s.kp_publication_events[4].private_init_key_kept_private == false)

  run PropertyWitness_P_NOSTR_KP_CLIENT_TAG_01 = init
    .then(attemptKpClientTag(KeyPackageClientTagChoices.nth(0)))
    .then(attemptKpClientTag(KeyPackageClientTagChoices.nth(1)))
    .then(attemptKpClientTag(KeyPackageClientTagChoices.nth(2)))
    .then(attemptKpClientTag(KeyPackageClientTagChoices.nth(3)))
    .expect(P_NOSTR_KP_CLIENT_TAG_01 and NV_P_NOSTR_KP_CLIENT_TAG_01 and
      not(s.kp_client_tag_events[0].client_tag_effectively_present) and
      s.kp_client_tag_events[1].client_tag_effectively_present and
      not(s.kp_client_tag_events[2].client_tag_effectively_present) and
      not(s.kp_client_tag_events[3].client_tag_effectively_present) and
      s.kp_client_tag_events[1].client_tag_metadata_only and
      s.kp_client_tag_events[1].client_tag_affects_validity_selection_or_state == false)

  run PropertyWitness_P_NOSTR_KP_APP_COMPONENTS_01 = init
    .then(attemptKpAppComponents(KeyPackageAppComponentsChoices.nth(0)))
    .then(attemptKpAppComponents(KeyPackageAppComponentsChoices.nth(1)))
    .then(attemptKpAppComponents(KeyPackageAppComponentsChoices.nth(2)))
    .then(attemptKpAppComponents(KeyPackageAppComponentsChoices.nth(3)))
    .then(attemptKpAppComponents(KeyPackageAppComponentsChoices.nth(4)))
    .expect(P_NOSTR_KP_APP_COMPONENTS_01 and NV_P_NOSTR_KP_APP_COMPONENTS_01 and
      s.kp_app_components_events[0].app_components_tag_compliant and
      s.kp_app_components_events[1].app_components_tag_compliant and
      not(s.kp_app_components_events[2].app_components_tag_compliant) and
      not(s.kp_app_components_events[3].app_components_tag_compliant) and
      not(s.kp_app_components_events[4].app_components_tag_compliant) and
      s.kp_app_components_events[0].leafnode_validation_required and
      s.kp_app_components_events[0].transport_tag_is_advertisement_only)

  run PropertyWitness_P_NOSTR_KP_SLOT_NEWEST_01 = init
    .then(attemptKpSlotNewest(KeyPackageSlotNewestChoices.nth(0)))
    .then(attemptKpSlotNewest(KeyPackageSlotNewestChoices.nth(1)))
    .then(attemptKpSlotNewest(KeyPackageSlotNewestChoices.nth(2)))
    .then(attemptKpSlotNewest(KeyPackageSlotNewestChoices.nth(3)))
    .then(attemptKpSlotNewest(KeyPackageSlotNewestChoices.nth(4)))
    .then(attemptKpSlotNewest(KeyPackageSlotNewestChoices.nth(5)))
    .then(attemptKpSlotNewest(KeyPackageSlotNewestChoices.nth(6)))
    .expect(P_NOSTR_KP_SLOT_NEWEST_01 and NV_P_NOSTR_KP_SLOT_NEWEST_01 and
      s.kp_slot_newest_events[0].kept_as_newest_for_slot and
      not(s.kp_slot_newest_events[1].kept_as_newest_for_slot) and
      s.kp_slot_newest_events[2].kept_as_newest_for_slot and
      not(s.kp_slot_newest_events[3].kept_as_newest_for_slot) and
      not(s.kp_slot_newest_events[4].kept_as_newest_for_slot) and
      not(s.kp_slot_newest_events[5].kept_as_newest_for_slot) and
      s.kp_slot_newest_events[6].kept_as_newest_for_slot)

  run PropertyWitness_P_NOSTR_KP_SLOT_ID_01 = init
    .then(attemptKpSlotId(KeyPackageSlotIdChoices.nth(0)))
    .then(attemptKpSlotId(KeyPackageSlotIdChoices.nth(1)))
    .then(attemptKpSlotId(KeyPackageSlotIdChoices.nth(2)))
    .then(attemptKpSlotId(KeyPackageSlotIdChoices.nth(3)))
    .then(attemptKpSlotId(KeyPackageSlotIdChoices.nth(4)))
    .then(attemptKpSlotId(KeyPackageSlotIdChoices.nth(5)))
    .expect(P_NOSTR_KP_SLOT_ID_01 and NV_P_NOSTR_KP_SLOT_ID_01 and
      s.kp_slot_id_events[0].slot_id_compliant and
      not(s.kp_slot_id_events[1].slot_id_compliant) and
      s.kp_slot_id_events[2].slot_id_compliant and
      not(s.kp_slot_id_events[3].slot_id_compliant) and
      s.kp_slot_id_events[3].unrelated_second_random_d_generated and
      not(s.kp_slot_id_events[4].slot_id_compliant) and
      s.kp_slot_id_events[4].primary_derived_from_identity_material and
      not(s.kp_slot_id_events[5].slot_id_compliant))

  run PropertyWitness_P_NOSTR_KP_SLOT_DEDUP_01 = init
    .then(attemptKpSlotDedup(KeyPackageSlotDedupChoices.nth(0)))
    .then(attemptKpSlotDedup(KeyPackageSlotDedupChoices.nth(1)))
    .then(attemptKpSlotDedup(KeyPackageSlotDedupChoices.nth(2)))
    .then(attemptKpSlotDedup(KeyPackageSlotDedupChoices.nth(3)))
    .expect(P_NOSTR_KP_SLOT_DEDUP_01 and NV_P_NOSTR_KP_SLOT_DEDUP_01 and
      not(s.kp_slot_dedup_events[0].cleanup_should_delete_other_slots) and
      s.kp_slot_dedup_events[0].canonical_slots_kept_publishing and
      not(s.kp_slot_dedup_events[0].unrelated_slot_kept_separate_logical_device) and
      s.kp_slot_dedup_events[1].cleanup_should_delete_other_slots and
      s.kp_slot_dedup_events[1].unrelated_slot_kept_separate_logical_device and
      s.kp_slot_dedup_events[1].canonical_slots_kept_publishing and
      not(s.kp_slot_dedup_events[2].canonical_slots_kept_publishing) and
      s.kp_slot_dedup_events[3].unrelated_slot_kept_separate_logical_device and
      s.kp_slot_dedup_events[0].device_joins_through_only_one_welcome)

  run PropertyWitness_P_NOSTR_KP_SLOT_ORDER_01 = init
    .then(attemptKpSlotOrder(KeyPackageSlotOrderChoices.nth(0)))
    .then(attemptKpSlotOrder(KeyPackageSlotOrderChoices.nth(1)))
    .then(attemptKpSlotOrder(KeyPackageSlotOrderChoices.nth(2)))
    .then(attemptKpSlotOrder(KeyPackageSlotOrderChoices.nth(3)))
    .then(attemptKpSlotOrder(KeyPackageSlotOrderChoices.nth(4)))
    .then(attemptKpSlotOrder(KeyPackageSlotOrderChoices.nth(5)))
    .expect(P_NOSTR_KP_SLOT_ORDER_01 and NV_P_NOSTR_KP_SLOT_ORDER_01 and
      s.kp_slot_order_events[0].comparison_uses_decoded_bytes and
      s.kp_slot_order_events[0].order_tiebreak_applies and
      s.kp_slot_order_events[0].candidate_a_ordered_before_b and
      s.kp_slot_order_events[1].order_tiebreak_applies and
      not(s.kp_slot_order_events[1].candidate_a_ordered_before_b) and
      not(s.kp_slot_order_events[2].order_tiebreak_applies) and
      not(s.kp_slot_order_events[2].candidate_a_ordered_before_b) and
      not(s.kp_slot_order_events[3].order_tiebreak_applies) and
      not(s.kp_slot_order_events[4].comparison_uses_decoded_bytes) and
      not(s.kp_slot_order_events[4].candidate_a_ordered_before_b) and
      s.kp_slot_order_events[0].order_never_removes_fresh_candidate)

  run PropertyWitness_P_NOSTR_WELCOME_MIXED_COMMIT_01 = init
    .then(attemptWelcomeMixedCommit(WelcomeMixedCommitChoices.nth(0)))
    .then(attemptWelcomeMixedCommit(WelcomeMixedCommitChoices.nth(1)))
    .then(attemptWelcomeMixedCommit(WelcomeMixedCommitChoices.nth(2)))
    .then(attemptWelcomeMixedCommit(WelcomeMixedCommitChoices.nth(3)))
    .then(attemptWelcomeMixedCommit(WelcomeMixedCommitChoices.nth(4)))
    .then(attemptWelcomeMixedCommit(WelcomeMixedCommitChoices.nth(5)))
    .expect(P_NOSTR_WELCOME_MIXED_COMMIT_01 and NV_P_NOSTR_WELCOME_MIXED_COMMIT_01 and
      s.welcome_mixed_commit_events[0].mixed_delivery_permitted and
      s.welcome_mixed_commit_events[0].kind442_delivery_properly_wrapped and
      s.welcome_mixed_commit_events[0].kind444_delivery_carries_relays and
      not(s.welcome_mixed_commit_events[0].sibling_0x8014_delivery_downgraded) and
      not(s.welcome_mixed_commit_events[1].mixed_delivery_permitted) and
      not(s.welcome_mixed_commit_events[2].mixed_delivery_permitted) and
      not(s.welcome_mixed_commit_events[3].mixed_delivery_permitted) and
      s.welcome_mixed_commit_events[3].kind444_delivery_carries_relays and
      s.welcome_mixed_commit_events[4].mixed_delivery_permitted and
      not(s.welcome_mixed_commit_events[4].kind442_delivery_properly_wrapped) and
      not(s.welcome_mixed_commit_events[5].kind444_delivery_carries_relays))

  run PropertyWitness_P_NOSTR_WELCOME_DECODE_FAILURE_01 = init
    .then(attemptWelcomeDecodeFailure(WelcomeDecodeFailureChoices.nth(0)))
    .then(attemptWelcomeDecodeFailure(WelcomeDecodeFailureChoices.nth(1)))
    .then(attemptWelcomeDecodeFailure(WelcomeDecodeFailureChoices.nth(2)))
    .then(attemptWelcomeDecodeFailure(WelcomeDecodeFailureChoices.nth(3)))
    .then(attemptWelcomeDecodeFailure(WelcomeDecodeFailureChoices.nth(4)))
    .then(attemptWelcomeDecodeFailure(WelcomeDecodeFailureChoices.nth(5)))
    .then(attemptWelcomeDecodeFailure(WelcomeDecodeFailureChoices.nth(6)))
    .expect(P_NOSTR_WELCOME_DECODE_FAILURE_01 and NV_P_NOSTR_WELCOME_DECODE_FAILURE_01 and
      not(s.welcome_decode_failure_events[0].delivery_rejected) and
      s.welcome_decode_failure_events[0].candidate_key_state_left_untouched and
      not(s.welcome_decode_failure_events[0].silently_ignored_as_non_target) and
      s.welcome_decode_failure_events[1].delivery_rejected and
      s.welcome_decode_failure_events[1].candidate_key_state_left_untouched and
      s.welcome_decode_failure_events[2].delivery_rejected and
      s.welcome_decode_failure_events[3].delivery_rejected and
      s.welcome_decode_failure_events[4].delivery_rejected and
      not(s.welcome_decode_failure_events[5].delivery_rejected) and
      s.welcome_decode_failure_events[5].silently_ignored_as_non_target and
      s.welcome_decode_failure_events[6].delivery_rejected and
      not(s.welcome_decode_failure_events[6].silently_ignored_as_non_target) and
      s.welcome_decode_failure_events[6].candidate_key_state_left_untouched)

  run PropertyWitness_P_NOSTR_PUBLISH_FANOUT_01 = init
    .then(attemptPublishFanout(PublishFanoutChoices.nth(0)))
    .then(attemptPublishFanout(PublishFanoutChoices.nth(1)))
    .then(attemptPublishFanout(PublishFanoutChoices.nth(2)))
    .then(attemptPublishFanout(PublishFanoutChoices.nth(3)))
    .then(attemptPublishFanout(PublishFanoutChoices.nth(4)))
    .expect(P_NOSTR_PUBLISH_FANOUT_01 and NV_P_NOSTR_PUBLISH_FANOUT_01 and
      not(s.publish_fanout_events[0].first_ack_permits_skipping_remaining_targets) and
      s.publish_fanout_events[0].must_attempt_every_permitted_snapshotted_target and
      not(s.publish_fanout_events[0].fanout_obligation_complete) and
      s.publish_fanout_events[0].target_stays_outstanding_across_restart and
      s.publish_fanout_events[2].fanout_obligation_complete and
      not(s.publish_fanout_events[2].target_stays_outstanding_across_restart) and
      not(s.publish_fanout_events[1].routing_rotation_rewrites_fanout_obligation) and
      not(s.publish_fanout_events[0].later_fanout_returns_pending_publish_or_restages) and
      not(s.publish_fanout_events[4].target_stays_outstanding_across_restart) and
      s.publish_fanout_events[2].must_attempt_every_permitted_snapshotted_target)

  run PropertyWitness_P_NOSTR_REQ_ACK_01 = init
    .then(attemptReqAck(ReqAckChoices.nth(0)))
    .then(attemptReqAck(ReqAckChoices.nth(1)))
    .then(attemptReqAck(ReqAckChoices.nth(2)))
    .then(attemptReqAck(ReqAckChoices.nth(3)))
    .then(attemptReqAck(ReqAckChoices.nth(4)))
    .then(attemptReqAck(ReqAckChoices.nth(5)))
    .then(attemptReqAck(ReqAckChoices.nth(6)))
    .then(attemptReqAck(ReqAckChoices.nth(7)))
    .then(attemptReqAck(ReqAckChoices.nth(8)))
    .expect(P_NOSTR_REQ_ACK_01 and NV_P_NOSTR_REQ_ACK_01 and
      s.req_ack_events[0].publish_acknowledged and
      not(s.req_ack_events[1].publish_acknowledged) and
      not(s.req_ack_events[2].publish_acknowledged) and
      not(s.req_ack_events[3].publish_acknowledged) and
      not(s.req_ack_events[4].publish_acknowledged) and
      s.req_ack_events[5].publish_acknowledged and
      not(s.req_ack_events[6].publish_acknowledged) and
      s.req_ack_events[7].publish_acknowledged and
      not(s.req_ack_events[8].publish_acknowledged) and
      s.req_ack_events[8].shows_nothing_about_earlier_store_or_forward and
      s.req_ack_events[8].treated_as_evidence_publication_failed == false)

  run PropertyWitness_P_NOSTR_SELECT_0X8014_01 = init
    .then(attemptSelect0x8014(Select0x8014Choices.nth(0)))
    .then(attemptSelect0x8014(Select0x8014Choices.nth(1)))
    .then(attemptSelect0x8014(Select0x8014Choices.nth(2)))
    .then(attemptSelect0x8014(Select0x8014Choices.nth(3)))
    .then(attemptSelect0x8014(Select0x8014Choices.nth(4)))
    .then(attemptSelect0x8014(Select0x8014Choices.nth(5)))
    .expect(P_NOSTR_SELECT_0X8014_01 and NV_P_NOSTR_SELECT_0X8014_01 and
      s.select_0x8014_events[0].kind442_delivery_required and
      s.select_0x8014_events[0].kind444_downgrade_forbidden and
      s.select_0x8014_events[0].delivery_compliant and
      s.select_0x8014_events[1].kind442_delivery_required and
      s.select_0x8014_events[1].kind444_downgrade_forbidden and
      not(s.select_0x8014_events[1].delivery_compliant) and
      not(s.select_0x8014_events[2].delivery_compliant) and
      not(s.select_0x8014_events[3].delivery_compliant) and
      not(s.select_0x8014_events[4].delivery_compliant) and
      not(s.select_0x8014_events[5].kind442_delivery_required) and
      s.select_0x8014_events[5].delivery_compliant)

  run PropertyWitness_P_NOSTR_SELECT_FAILCLOSED_01 = init
    .then(attemptSelectFailclosed(SelectFailclosedChoices.nth(0)))
    .then(attemptSelectFailclosed(SelectFailclosedChoices.nth(1)))
    .then(attemptSelectFailclosed(SelectFailclosedChoices.nth(2)))
    .then(attemptSelectFailclosed(SelectFailclosedChoices.nth(3)))
    .then(attemptSelectFailclosed(SelectFailclosedChoices.nth(4)))
    .then(attemptSelectFailclosed(SelectFailclosedChoices.nth(5)))
    .then(attemptSelectFailclosed(SelectFailclosedChoices.nth(6)))
    .then(attemptSelectFailclosed(SelectFailclosedChoices.nth(7)))
    .expect(P_NOSTR_SELECT_FAILCLOSED_01 and NV_P_NOSTR_SELECT_FAILCLOSED_01 and
      s.select_failclosed_events[0].fail_closed_required and
      not(s.select_failclosed_events[0].silent_fallback_permitted) and
      s.select_failclosed_events[0].candidate_or_offer_rejected and
      not(s.select_failclosed_events[0].reinit_held_or_aborted_until_valid_offer) and
      not(s.select_failclosed_events[0].primary_creator_omits_leaf_or_mixes_remove) and
      s.select_failclosed_events[3].fail_closed_required and
      s.select_failclosed_events[3].candidate_or_offer_rejected and
      s.select_failclosed_events[3].reinit_held_or_aborted_until_valid_offer and
      not(s.select_failclosed_events[6].fail_closed_required) and
      not(s.select_failclosed_events[6].candidate_or_offer_rejected) and
      not(s.select_failclosed_events[7].fail_closed_required) and
      not(s.select_failclosed_events[7].reinit_held_or_aborted_until_valid_offer) and
      s.select_failclosed_events[3].candidate_or_offer_rejected)

  run PropertyWitness_P_NOSTR_SELECT_NEWER_0X8014_01 = init
    .then(attemptSelectNewer0x8014(SelectNewer0x8014Choices.nth(0)))
    .then(attemptSelectNewer0x8014(SelectNewer0x8014Choices.nth(1)))
    .then(attemptSelectNewer0x8014(SelectNewer0x8014Choices.nth(2)))
    .then(attemptSelectNewer0x8014(SelectNewer0x8014Choices.nth(3)))
    .then(attemptSelectNewer0x8014(SelectNewer0x8014Choices.nth(4)))
    .expect(P_NOSTR_SELECT_NEWER_0X8014_01 and NV_P_NOSTR_SELECT_NEWER_0X8014_01 and
      s.select_newer_0x8014_events[0].older_pre_0x8014_selection_forbidden and
      not(s.select_newer_0x8014_events[0].older_pre_0x8014_selection_permitted) and
      s.select_newer_0x8014_events[1].older_pre_0x8014_selection_forbidden and
      not(s.select_newer_0x8014_events[1].older_pre_0x8014_selection_permitted) and
      not(s.select_newer_0x8014_events[2].older_pre_0x8014_selection_forbidden) and
      s.select_newer_0x8014_events[2].older_pre_0x8014_selection_permitted and
      s.select_newer_0x8014_events[3].older_pre_0x8014_selection_permitted and
      s.select_newer_0x8014_events[4].older_pre_0x8014_selection_permitted and
      s.select_newer_0x8014_events[0].multiple_relay_query_permitted)

  run PropertyWitness_P_NOSTR_SELECT_TRANSITIONAL_01 = init
    .then(attemptSelectTransitional(SelectTransitionalChoices.nth(0)))
    .then(attemptSelectTransitional(SelectTransitionalChoices.nth(1)))
    .then(attemptSelectTransitional(SelectTransitionalChoices.nth(2)))
    .then(attemptSelectTransitional(SelectTransitionalChoices.nth(3)))
    .then(attemptSelectTransitional(SelectTransitionalChoices.nth(4)))
    .then(attemptSelectTransitional(SelectTransitionalChoices.nth(5)))
    .then(attemptSelectTransitional(SelectTransitionalChoices.nth(6)))
    .expect(P_NOSTR_SELECT_TRANSITIONAL_01 and NV_P_NOSTR_SELECT_TRANSITIONAL_01 and
      s.select_transitional_events[0].legacy_kind444_delivery_permitted and
      not(s.select_transitional_events[0].sibling_0x8014_downgrade_permitted) and
      s.select_transitional_events[0].strict_policy_compliant and
      not(s.select_transitional_events[1].legacy_kind444_delivery_permitted) and
      not(s.select_transitional_events[2].legacy_kind444_delivery_permitted) and
      not(s.select_transitional_events[3].legacy_kind444_delivery_permitted) and
      s.select_transitional_events[3].strict_policy_compliant and
      not(s.select_transitional_events[4].strict_policy_compliant) and
      not(s.select_transitional_events[5].strict_policy_compliant) and
      not(s.select_transitional_events[6].legacy_kind444_delivery_permitted) and
      s.select_transitional_events[3].strict_policy_compliant)

  run PropertyWitness_P_NOSTR_SELECT_RECEIVER_POLICY_01 = init
    .then(attemptSelectReceiverPolicy(SelectReceiverPolicyChoices.nth(0)))
    .then(attemptSelectReceiverPolicy(SelectReceiverPolicyChoices.nth(1)))
    .then(attemptSelectReceiverPolicy(SelectReceiverPolicyChoices.nth(2)))
    .then(attemptSelectReceiverPolicy(SelectReceiverPolicyChoices.nth(3)))
    .then(attemptSelectReceiverPolicy(SelectReceiverPolicyChoices.nth(4)))
    .then(attemptSelectReceiverPolicy(SelectReceiverPolicyChoices.nth(5)))
    .then(attemptSelectReceiverPolicy(SelectReceiverPolicyChoices.nth(6)))
    .expect(P_NOSTR_SELECT_RECEIVER_POLICY_01 and NV_P_NOSTR_SELECT_RECEIVER_POLICY_01 and
      s.select_receiver_policy_events[0].delivery_accepted and
      s.select_receiver_policy_events[0].kind442_accepted and
      s.select_receiver_policy_events[0].kind444_legacy_accepted and
      s.select_receiver_policy_events[0].pairing_delivery_accepted and
      s.select_receiver_policy_events[0].refusal_leaves_keypackages_untouched and
      s.select_receiver_policy_events[1].delivery_accepted and
      not(s.select_receiver_policy_events[2].delivery_accepted) and
      not(s.select_receiver_policy_events[2].kind444_legacy_accepted) and
      s.select_receiver_policy_events[3].delivery_accepted and
      not(s.select_receiver_policy_events[3].kind444_legacy_accepted) and
      s.select_receiver_policy_events[4].delivery_accepted and
      not(s.select_receiver_policy_events[5].delivery_accepted) and
      not(s.select_receiver_policy_events[6].delivery_accepted) and
      s.select_receiver_policy_events[0].pairing_delivery_accepted)

  run PropertyWitness_P_NOSTR_SLOT_DELETION_01 = init
    .then(attemptSlotDeletion(SlotDeletionChoices.nth(0)))
    .then(attemptSlotDeletion(SlotDeletionChoices.nth(1)))
    .then(attemptSlotDeletion(SlotDeletionChoices.nth(2)))
    .then(attemptSlotDeletion(SlotDeletionChoices.nth(3)))
    .then(attemptSlotDeletion(SlotDeletionChoices.nth(4)))
    .expect(P_NOSTR_SLOT_DELETION_01 and NV_P_NOSTR_SLOT_DELETION_01 and
      s.slot_deletion_events[0].candidate_covered_by_held_request and
      not(s.slot_deletion_events[0].candidate_selection_permitted) and
      s.slot_deletion_events[0].fetch_kind5_with_keypackages and
      not(s.slot_deletion_events[1].candidate_covered_by_held_request) and
      s.slot_deletion_events[1].candidate_selection_permitted and
      not(s.slot_deletion_events[2].candidate_covered_by_held_request) and
      s.slot_deletion_events[2].candidate_selection_permitted and
      not(s.slot_deletion_events[3].candidate_covered_by_held_request) and
      s.slot_deletion_events[3].candidate_selection_permitted and
      not(s.slot_deletion_events[4].candidate_covered_by_held_request) and
      s.slot_deletion_events[4].candidate_selection_permitted and
      s.slot_deletion_events[0].fetch_kind5_with_keypackages)

  run PropertyWitness_P_NOSTR_SUBSCRIPTION_01 = init
    .then(attemptSubscription(SubscriptionChoices.nth(0)))
    .then(attemptSubscription(SubscriptionChoices.nth(1)))
    .then(attemptSubscription(SubscriptionChoices.nth(2)))
    .then(attemptSubscription(SubscriptionChoices.nth(3)))
    .then(attemptSubscription(SubscriptionChoices.nth(4)))
    .then(attemptSubscription(SubscriptionChoices.nth(5)))
    .expect(P_NOSTR_SUBSCRIPTION_01 and NV_P_NOSTR_SUBSCRIPTION_01 and
      s.subscription_events[0].group_subscription_h_filter_valid and
      s.subscription_events[0].group_fetch_from_routing_state_relays and
      not(s.subscription_events[0].every_relay_fetch_required) and
      not(s.subscription_events[0].filter_replaces_receiver_validation) and
      s.subscription_events[1].group_subscription_h_filter_valid and
      not(s.subscription_events[1].filter_replaces_receiver_validation) and
      not(s.subscription_events[2].group_subscription_h_filter_valid) and
      s.subscription_events[2].group_fetch_from_routing_state_relays and
      s.subscription_events[3].group_subscription_h_filter_valid and
      not(s.subscription_events[3].group_fetch_from_routing_state_relays) and
      not(s.subscription_events[3].filter_replaces_receiver_validation) and
      s.subscription_events[4].group_subscription_h_filter_valid and
      s.subscription_events[4].group_fetch_from_routing_state_relays and
      s.subscription_events[5].group_subscription_h_filter_valid and
      s.subscription_events[0].group_fetch_from_routing_state_relays)

  run PropertyWitness_P_NOSTR_WIRE_SIZE_TREE_SOURCE_01 = init
    .then(attemptWireSizeTreeSource(WireSizeTreeSourceChoices.nth(0)))
    .then(attemptWireSizeTreeSource(WireSizeTreeSourceChoices.nth(1)))
    .then(attemptWireSizeTreeSource(WireSizeTreeSourceChoices.nth(2)))
    .then(attemptWireSizeTreeSource(WireSizeTreeSourceChoices.nth(3)))
    .then(attemptWireSizeTreeSource(WireSizeTreeSourceChoices.nth(4)))
    .then(attemptWireSizeTreeSource(WireSizeTreeSourceChoices.nth(5)))
    .expect(P_NOSTR_WIRE_SIZE_TREE_SOURCE_01 and NV_P_NOSTR_WIRE_SIZE_TREE_SOURCE_01 and
      not(s.wire_size_tree_source_events[0].external_tree_should_be_used) and
      not(s.wire_size_tree_source_events[0].must_stay_inline) and
      s.wire_size_tree_source_events[0].tree_source_compliant and
      s.wire_size_tree_source_events[1].external_tree_should_be_used and
      not(s.wire_size_tree_source_events[1].must_stay_inline) and
      s.wire_size_tree_source_events[1].tree_source_compliant and
      s.wire_size_tree_source_events[2].external_tree_should_be_used and
      not(s.wire_size_tree_source_events[2].tree_source_compliant) and
      not(s.wire_size_tree_source_events[3].external_tree_should_be_used) and
      s.wire_size_tree_source_events[3].must_stay_inline and
      s.wire_size_tree_source_events[3].tree_source_compliant and
      not(s.wire_size_tree_source_events[4].tree_source_compliant) and
      s.wire_size_tree_source_events[5].must_stay_inline and
      s.wire_size_tree_source_events[5].tree_source_compliant)
}
