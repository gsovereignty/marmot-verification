// Nostr transport v1 envelope, encryption, welcome, pairing, dedup and
// validation-before-peeling properties over the recorded event-template slice.
// Each predicate is an independent restatement of the cited
// transports/nostr.md clauses; it does not call the model's decision helpers.
module nostr_transport_envelope_properties {
  import types.* from "../protocol/types"
  import nostr_transport_envelope.* from "../protocol/nostr_transport_envelope"

  // P-NOSTR-EVENT-AUTH-01. transports/nostr.md L61-L62/1: a receiver MUST
  // verify a signed event's NIP-01 id and signature before treating its id,
  // pubkey, created_at, kind, tags, or content as authenticated metadata;
  // L62-L63/2: before verification those fields are untrusted bytes and MUST
  // NOT be used as trusted routing, replay, telemetry, or KeyPackage evidence.
  val P_NOSTR_EVENT_AUTH_01 = s.event_auth_events.indices().forall(i => {
    val e = s.event_auth_events[i]
    val x = e.input
    and {
      e.fields_treated_as_authenticated == x.nip01_id_and_signature_verified,
      e.used_as_trusted_routing ==
        (x.nip01_id_and_signature_verified and x.field_role == "routing"),
      e.used_as_trusted_replay ==
        (x.nip01_id_and_signature_verified and x.field_role == "replay"),
      e.used_as_trusted_telemetry ==
        (x.nip01_id_and_signature_verified and x.field_role == "telemetry"),
      e.used_as_trusted_keypackage_evidence ==
        (x.nip01_id_and_signature_verified and x.field_role == "keypackage"),
      not(x.nip01_id_and_signature_verified) implies
        (not(e.fields_treated_as_authenticated) and
          not(e.used_as_trusted_routing) and
          not(e.used_as_trusted_replay) and
          not(e.used_as_trusted_telemetry) and
          not(e.used_as_trusted_keypackage_evidence)),
      (x.nip01_id_and_signature_verified and x.field_role == "routing") implies
        e.used_as_trusted_routing
    }
  })

  val NV_P_NOSTR_EVENT_AUTH_01 = s.event_auth_events.indices().exists(i => {
    val e = s.event_auth_events[i]
    val x = e.input
    or {
      (x.nip01_id_and_signature_verified and x.field_role == "routing" and
        e.fields_treated_as_authenticated and e.used_as_trusted_routing),
      (not(x.nip01_id_and_signature_verified) and x.field_role == "replay" and
        not(e.fields_treated_as_authenticated) and
        not(e.used_as_trusted_replay) and not(e.used_as_trusted_routing))
    }
  })

  // P-NOSTR-TAG-TRUST-01. transports/nostr.md L95-L97/7: the kind 444 e tag is
  // a claim and not proof that the referenced KeyPackage event exists, was
  // authored by the invitee, or carried the decoded KeyPackage; a client that
  // needs those facts MUST fetch and verify the referenced kind 30443 event
  // and verify the decoded KeyPackageRef.
  val P_NOSTR_TAG_TRUST_01 = s.tag_trust_events.indices().forall(i => {
    val e = s.tag_trust_events[i]
    val x = e.input
    and {
      not(e.e_tag_treated_as_proof),
      e.keypackage_evidence_trusted ==
        (x.fetched_referenced_kind30443 and x.verified_decoded_keypackageref),
      e.fetch_and_verify_performed ==
        (x.fetched_referenced_kind30443 and x.verified_decoded_keypackageref),
      (x.e_tag_claims_keypackage_event and
        not(x.fetched_referenced_kind30443)) implies
        not(e.keypackage_evidence_trusted),
      (x.fetched_referenced_kind30443 and
        not(x.verified_decoded_keypackageref)) implies
        not(e.keypackage_evidence_trusted),
      (x.e_tag_claims_keypackage_event and x.fetched_referenced_kind30443 and
        x.verified_decoded_keypackageref) implies
        (e.keypackage_evidence_trusted and e.fetch_and_verify_performed),
      not(x.fetched_referenced_kind30443) implies
        not(e.fetch_and_verify_performed)
    }
  })

  val NV_P_NOSTR_TAG_TRUST_01 = s.tag_trust_events.indices().exists(i => {
    val e = s.tag_trust_events[i]
    val x = e.input
    or {
      (x.e_tag_claims_keypackage_event and
        not(x.fetched_referenced_kind30443) and
        not(e.keypackage_evidence_trusted) and not(e.e_tag_treated_as_proof)),
      (x.e_tag_claims_keypackage_event and x.fetched_referenced_kind30443 and
        x.verified_decoded_keypackageref and e.keypackage_evidence_trusted and
        e.fetch_and_verify_performed)
    }
  })

  // P-NOSTR-RELAY-URL-01. transports/nostr.md L56-L57/7.2: local safety policy
  // MAY refuse to connect or publish to a valid relay URL, but it MUST NOT
  // rewrite signed group state.
  val P_NOSTR_RELAY_URL_01 = s.relay_url_events.indices().forall(i => {
    val e = s.relay_url_events[i]
    val x = e.input
    and {
      e.publish_refused_locally == x.local_safety_policy_refuses,
      not(e.rewrote_signed_group_state),
      e.signed_group_state_preserved,
      (x.relay_url_valid and x.local_safety_policy_refuses) implies
        e.publish_refused_locally,
      x.rewrites_signed_group_state implies
        (not(e.rewrote_signed_group_state) and e.signed_group_state_preserved)
    }
  })

  val NV_P_NOSTR_RELAY_URL_01 = s.relay_url_events.indices().exists(i => {
    val e = s.relay_url_events[i]
    val x = e.input
    or {
      (x.relay_url_valid and x.local_safety_policy_refuses and
        e.publish_refused_locally and not(e.rewrote_signed_group_state)),
      (x.rewrites_signed_group_state and not(e.rewrote_signed_group_state) and
        e.signed_group_state_preserved),
      (not(x.local_safety_policy_refuses) and not(e.publish_refused_locally))
    }
  })

  // P-NOSTR-GROUP-MSG-KEY-01. transports/nostr.md L108/3: the kind 445 event
  // pubkey MUST be a fresh ephemeral Nostr public key generated for that
  // event; L108-L109/4: the event MUST be signed by the matching ephemeral
  // key; L109-L110/5: the ephemeral key MUST NOT be the sender's Marmot
  // account identity; L109-L110/5.2: it MUST NOT be reused across events.
  val P_NOSTR_GROUP_MSG_KEY_01 = s.group_msg_key_events.indices().forall(i => {
    val e = s.group_msg_key_events[i]
    val x = e.input
    and {
      e.ephemeral_key_compliant ==
        (x.uses_fresh_ephemeral_key and x.signed_by_matching_ephemeral_key and
          not(x.ephemeral_equals_sender_account) and
          not(x.ephemeral_reused_across_events)),
      e.signed_by_matching_ephemeral == x.signed_by_matching_ephemeral_key,
      e.ephemeral_is_sender_account == x.ephemeral_equals_sender_account,
      e.ephemeral_reused_across_events == x.ephemeral_reused_across_events,
      x.ephemeral_equals_sender_account implies not(e.ephemeral_key_compliant),
      x.ephemeral_reused_across_events implies not(e.ephemeral_key_compliant),
      not(x.signed_by_matching_ephemeral_key) implies
        not(e.ephemeral_key_compliant),
      (x.uses_fresh_ephemeral_key and x.signed_by_matching_ephemeral_key and
        not(x.ephemeral_equals_sender_account) and
        not(x.ephemeral_reused_across_events)) implies e.ephemeral_key_compliant
    }
  })

  val NV_P_NOSTR_GROUP_MSG_KEY_01 = s.group_msg_key_events.indices().exists(i => {
    val e = s.group_msg_key_events[i]
    val x = e.input
    or {
      (x.uses_fresh_ephemeral_key and x.signed_by_matching_ephemeral_key and
        not(x.ephemeral_equals_sender_account) and
        not(x.ephemeral_reused_across_events) and e.ephemeral_key_compliant),
      (x.ephemeral_reused_across_events and not(e.ephemeral_key_compliant) and
        e.ephemeral_reused_across_events),
      (x.ephemeral_equals_sender_account and not(e.ephemeral_key_compliant) and
        e.ephemeral_is_sender_account)
    }
  })

  // P-NOSTR-GROUP-MSG-KDF-01. transports/nostr.md L127-L128/6: the exporter
  // label/context pair is registered for the Nostr kind 445 outer encryption
  // layer only and MUST NOT be reused for app payloads, media, stream records,
  // or other feature keys.
  val P_NOSTR_GROUP_MSG_KDF_01 = s.group_msg_kdf_events.indices().forall(i => {
    val e = s.group_msg_kdf_events[i]
    val x = e.input
    and {
      e.label_context_pair_permitted ==
        (x.usage == "kind445_group_message_outer"),
      not(e.reused_for_other_usage),
      x.usage != "kind445_group_message_outer" implies
        not(e.label_context_pair_permitted),
      x.usage == "kind445_group_message_outer" implies
        e.label_context_pair_permitted
    }
  })

  val NV_P_NOSTR_GROUP_MSG_KDF_01 = s.group_msg_kdf_events.indices().exists(i => {
    val e = s.group_msg_kdf_events[i]
    val x = e.input
    or {
      (x.usage == "kind445_group_message_outer" and
        e.label_context_pair_permitted and not(e.reused_for_other_usage)),
      (x.usage != "kind445_group_message_outer" and
        not(e.label_context_pair_permitted) and not(e.reused_for_other_usage))
    }
  })

  // P-NOSTR-GROUP-MSG-NONCE-01. transports/nostr.md L131/7: each random(12)
  // nonce MUST be sampled independently and uniformly with a cryptographically
  // secure random generator.
  val P_NOSTR_GROUP_MSG_NONCE_01 = s.group_msg_nonce_events.indices().forall(i => {
    val e = s.group_msg_nonce_events[i]
    val x = e.input
    and {
      e.nonce_compliant ==
        (x.length_12_bytes and x.sampled_independently and x.uniform_csprng),
      (x.length_12_bytes and x.sampled_independently and x.uniform_csprng) implies
        e.nonce_compliant,
      (not(x.length_12_bytes) or not(x.sampled_independently) or
        not(x.uniform_csprng)) implies not(e.nonce_compliant)
    }
  })

  val NV_P_NOSTR_GROUP_MSG_NONCE_01 = s.group_msg_nonce_events.indices().exists(i => {
    val e = s.group_msg_nonce_events[i]
    val x = e.input
    or {
      (x.length_12_bytes and x.sampled_independently and x.uniform_csprng and
        e.nonce_compliant),
      (not(x.length_12_bytes) and not(e.nonce_compliant)),
      (not(x.uniform_csprng) and not(e.nonce_compliant))
    }
  })

  // P-NOSTR-GROUP-MSG-DECRYPT-01. transports/nostr.md L138/8: receivers MUST
  // verify the kind 445 event id and Nostr signature before attempting to
  // decrypt its content; the signature proves only integrity of the ephemeral
  // transport envelope and Marmot sender identity still comes from the MLS
  // message after decryption.
  val P_NOSTR_GROUP_MSG_DECRYPT_01 = s.group_msg_decrypt_events.indices().forall(i => {
    val e = s.group_msg_decrypt_events[i]
    val x = e.input
    and {
      e.decrypt_permitted == x.id_and_sig_verified_before_decrypt,
      e.signature_proves_only_envelope_integrity,
      not(e.account_identity_inferred_from_signature),
      e.sender_identity_from_mls == x.sender_identity_from_mls_after_decrypt,
      (x.attempts_outer_decrypt and
        not(x.id_and_sig_verified_before_decrypt)) implies
        not(e.decrypt_permitted),
      x.infers_account_identity_from_signature implies
        not(e.account_identity_inferred_from_signature)
    }
  })

  val NV_P_NOSTR_GROUP_MSG_DECRYPT_01 = s.group_msg_decrypt_events.indices().exists(i => {
    val e = s.group_msg_decrypt_events[i]
    val x = e.input
    or {
      (x.id_and_sig_verified_before_decrypt and e.decrypt_permitted and
        e.signature_proves_only_envelope_integrity and
        not(e.account_identity_inferred_from_signature) and
        e.sender_identity_from_mls),
      (x.attempts_outer_decrypt and
        not(x.id_and_sig_verified_before_decrypt) and not(e.decrypt_permitted)),
      (x.infers_account_identity_from_signature and
        not(e.account_identity_inferred_from_signature))
    }
  })

  // P-NOSTR-GROUP-MSG-EVIDENCE-01. transports/nostr.md L152-L153/12: kind 445
  // Nostr event ids, relay timestamps, relay arrival order and subscription
  // order are transport evidence and MUST NOT choose group state.
  val P_NOSTR_GROUP_MSG_EVIDENCE_01 = s.group_msg_evidence_events.indices().forall(i => {
    val e = s.group_msg_evidence_events[i]
    val x = e.input
    and {
      not(e.chooses_group_state),
      e.transport_evidence_only,
      x.used_to_choose_group_state implies not(e.chooses_group_state)
    }
  })

  val NV_P_NOSTR_GROUP_MSG_EVIDENCE_01 = s.group_msg_evidence_events.indices().exists(i => {
    val e = s.group_msg_evidence_events[i]
    val x = e.input
    or {
      (x.used_to_choose_group_state and not(e.chooses_group_state) and
        e.transport_evidence_only),
      (not(x.used_to_choose_group_state) and not(e.chooses_group_state) and
        e.transport_evidence_only)
    }
  })

  // P-NOSTR-DECRYPT-CANDIDATES-01. transports/nostr.md L163-L165/1: the
  // candidate set is the current canonical epoch, any retained epoch inside
  // the rollback horizon, and any staged-but-unmerged local commit; /1.2: a
  // receiver MUST NOT widen this set using transport evidence and trial
  // decryption MUST NOT by itself choose the canonical branch; L167-L170/2:
  // trying the staged commit key is candidate construction, not application,
  // and inbound is not applied during PendingPublish or Merging.
  val P_NOSTR_DECRYPT_CANDIDATES_01 = s.decrypt_candidates_events.indices().forall(i => {
    val e = s.decrypt_candidates_events[i]
    val x = e.input
    and {
      e.candidate_set_valid ==
        (x.current_canonical_epoch_candidate and
          x.retained_rollback_horizon_candidate and
          x.staged_local_commit_candidate and
          not(x.transport_evidence_widens_set)),
      not(e.widened_by_transport_evidence),
      not(e.trial_decryption_chooses_canonical_branch),
      not(e.staged_trial_applied_while_pending),
      (not(x.current_canonical_epoch_candidate) or
        not(x.retained_rollback_horizon_candidate) or
        not(x.staged_local_commit_candidate)) implies not(e.candidate_set_valid),
      x.transport_evidence_widens_set implies
        (not(e.widened_by_transport_evidence) and not(e.candidate_set_valid)),
      x.trial_decryption_chooses_branch implies
        not(e.trial_decryption_chooses_canonical_branch),
      x.staged_trial_applies_inbound_during_pending implies
        not(e.staged_trial_applied_while_pending)
    }
  })

  val NV_P_NOSTR_DECRYPT_CANDIDATES_01 = s.decrypt_candidates_events.indices().exists(i => {
    val e = s.decrypt_candidates_events[i]
    val x = e.input
    or {
      (x.current_canonical_epoch_candidate and
        x.retained_rollback_horizon_candidate and
        x.staged_local_commit_candidate and
        not(x.transport_evidence_widens_set) and e.candidate_set_valid and
        not(e.widened_by_transport_evidence)),
      (x.transport_evidence_widens_set and
        not(e.widened_by_transport_evidence) and not(e.candidate_set_valid)),
      (not(x.retained_rollback_horizon_candidate) and
        not(e.candidate_set_valid)),
      (x.staged_trial_applies_inbound_during_pending and
        not(e.staged_trial_applied_while_pending))
    }
  })

  // P-NOSTR-DECRYPT-FAILURE-01. transports/nostr.md L173-L175/3: an
  // undecryptable event is transport_deferred; /3.2: the client MUST retry
  // after a canonical epoch, retained-candidate, staged-state or verified
  // repair change; L178-L179/4: a resource-refused event MUST NOT be recorded
  // as terminally seen or permanently unreadable and remains eligible later.
  val P_NOSTR_DECRYPT_FAILURE_01 = s.decrypt_failure_events.indices().forall(i => {
    val e = s.decrypt_failure_events[i]
    val x = e.input
    val category =
      if (x.some_candidate_key_authenticates) "accepted"
      else if (x.resource_limit_or_attempt_budget_exhausted) "resource_refused"
      else "transport_deferred"
    val retry_required =
      category == "transport_deferred" and x.candidate_set_changed
    val retry_satisfied = not(retry_required) or x.retried_after_candidate_change
    and {
      e.availability_category == category,
      not(e.recorded_terminally_seen),
      e.retry_required_after_candidate_change == retry_required,
      e.retry_obligation_satisfied == retry_satisfied,
      e.remains_eligible_when_later_delivered == (category != "accepted"),
      category == "resource_refused" implies
        (not(e.recorded_terminally_seen) and
          e.remains_eligible_when_later_delivered),
      (category == "transport_deferred" and x.candidate_set_changed and
        not(x.retried_after_candidate_change)) implies
        not(e.retry_obligation_satisfied),
      x.records_terminally_seen implies not(e.recorded_terminally_seen)
    }
  })

  val NV_P_NOSTR_DECRYPT_FAILURE_01 = s.decrypt_failure_events.indices().exists(i => {
    val e = s.decrypt_failure_events[i]
    val x = e.input
    or {
      (x.some_candidate_key_authenticates and
        e.availability_category == "accepted" and not(e.recorded_terminally_seen)),
      (not(x.some_candidate_key_authenticates) and
        not(x.resource_limit_or_attempt_budget_exhausted) and
        x.candidate_set_changed and x.retried_after_candidate_change and
        e.availability_category == "transport_deferred" and
        e.retry_required_after_candidate_change and
        e.retry_obligation_satisfied and
        e.remains_eligible_when_later_delivered),
      (not(x.some_candidate_key_authenticates) and
        x.resource_limit_or_attempt_budget_exhausted and x.records_terminally_seen and
        e.availability_category == "resource_refused" and
        not(e.recorded_terminally_seen) and
        e.remains_eligible_when_later_delivered)
    }
  })

  // P-NOSTR-DECRYPT-REFUSED-01. transports/nostr.md L182-L184/5: a range
  // containing a resource-refused event is not synchronized merely because
  // EOSE was reported or the cursor advanced, and after capacity returns the
  // client MUST refetch an overlapping range; L184-L185/6: deferred or refused
  // events MUST NOT block unrelated valid input or choose canonical group
  // state; /6.2: same ban for budget decisions; L189-L191/7: a budget decision
  // MAY drop or defer input but MUST NOT make it valid, choose a canonical
  // branch, or change the bounded candidate key set; /7.2: same.
  val P_NOSTR_DECRYPT_REFUSED_01 = s.decrypt_refused_events.indices().forall(i => {
    val e = s.decrypt_refused_events[i]
    val x = e.input
    and {
      e.range_marked_synchronized ==
        (x.eose_reported and x.local_cursor_advanced and
          not(x.range_contains_resource_refused_event)),
      e.recovery_compliant ==
        (not(x.range_contains_resource_refused_event) or
          not(x.capacity_available) or x.refetch_overlap_after_capacity),
      not(e.blocks_unrelated_valid_input),
      not(e.chooses_canonical_group_state),
      e.budget_drop_or_defer_permitted == x.budget_drops_or_defers_input,
      not(e.budget_makes_invalid_input_valid),
      not(e.budget_changes_candidate_key_set),
      (x.range_contains_resource_refused_event and x.eose_reported and
        x.local_cursor_advanced and not(x.refetch_overlap_after_capacity)) implies
        not(e.range_marked_synchronized),
      (x.range_contains_resource_refused_event and x.capacity_available and
        not(x.refetch_overlap_after_capacity)) implies not(e.recovery_compliant),
      x.blocks_unrelated_valid_input implies not(e.blocks_unrelated_valid_input),
      x.chooses_canonical_group_state implies not(e.chooses_canonical_group_state),
      x.budget_makes_invalid_input_valid implies
        not(e.budget_makes_invalid_input_valid),
      x.budget_changes_candidate_key_set implies
        not(e.budget_changes_candidate_key_set)
    }
  })

  val NV_P_NOSTR_DECRYPT_REFUSED_01 = s.decrypt_refused_events.indices().exists(i => {
    val e = s.decrypt_refused_events[i]
    val x = e.input
    or {
      (x.range_contains_resource_refused_event and x.eose_reported and
        x.local_cursor_advanced and
        not(x.refetch_overlap_after_capacity) and
        not(e.range_marked_synchronized)),
      (x.range_contains_resource_refused_event and x.capacity_available and
        not(x.refetch_overlap_after_capacity) and not(e.recovery_compliant)),
      (x.budget_makes_invalid_input_valid and
        not(e.budget_makes_invalid_input_valid)),
      (x.budget_drops_or_defers_input and e.budget_drop_or_defer_permitted)
    }
  })

  // P-NOSTR-EXPIRATION-01. transports/nostr.md L204-L205/3: receivers MUST NOT
  // use the expiration tag for message validity, ordering, or branch
  // selection; a missing or mismatched tag does not invalidate a message.
  val P_NOSTR_EXPIRATION_01 = s.expiration_events.indices().forall(i => {
    val e = s.expiration_events[i]
    val x = e.input
    and {
      not(e.message_invalidated_by_expiration),
      not(e.used_for_validity),
      not(e.used_for_ordering),
      not(e.used_for_branch_selection),
      (x.expiration_tag_present and
        not(x.expiration_tag_matches_computed)) implies
        not(e.message_invalidated_by_expiration),
      not(x.expiration_tag_present) implies
        not(e.message_invalidated_by_expiration),
      x.uses_tag_for_validity implies not(e.used_for_validity),
      x.uses_tag_for_ordering implies not(e.used_for_ordering),
      x.uses_tag_for_branch_selection implies not(e.used_for_branch_selection)
    }
  })

  val NV_P_NOSTR_EXPIRATION_01 = s.expiration_events.indices().exists(i => {
    val e = s.expiration_events[i]
    val x = e.input
    or {
      (x.expiration_tag_present and not(x.expiration_tag_matches_computed) and
        not(e.message_invalidated_by_expiration)),
      (not(x.expiration_tag_present) and
        not(e.message_invalidated_by_expiration)),
      (x.uses_tag_for_validity and not(e.used_for_validity)),
      (x.uses_tag_for_branch_selection and not(e.used_for_branch_selection))
    }
  })

  // P-NOSTR-INBOX-RELAY-01. transports/nostr.md L223-L224/1: gift-wrapped
  // events addressed to an account, including kind 442 and kind 444 welcome
  // rumors, are published to the recipient's kind 10050 inbox relay set; a
  // sender MAY also publish to a contextual relay hint, which is local
  // advisory information and not authenticated recipient metadata and does not
  // change event validity; with no hint it publishes to the kind 10050 list
  // alone.
  val P_NOSTR_INBOX_RELAY_01 = s.inbox_relay_events.indices().forall(i => {
    val e = s.inbox_relay_events[i]
    val x = e.input
    val mode =
      if (x.recipient_has_published_10050 and x.sender_has_contextual_hint) "10050_and_hint"
      else if (x.recipient_has_published_10050) "10050_only"
      else "hints_only"
    and {
      e.publish_target_mode == mode,
      e.publishes_to_10050_inbox == x.recipient_has_published_10050,
      e.contextual_hint_allowed == x.sender_has_contextual_hint,
      not(e.hint_is_authenticated_metadata),
      not(e.hint_changes_event_validity),
      (x.recipient_has_published_10050 and x.sender_has_contextual_hint) implies
        e.publish_target_mode == "10050_and_hint",
      (x.recipient_has_published_10050 and
        not(x.sender_has_contextual_hint)) implies
        e.publish_target_mode == "10050_only",
      x.sender_has_contextual_hint implies e.contextual_hint_allowed,
      not(x.sender_has_contextual_hint) implies not(e.contextual_hint_allowed),
      x.hint_treated_as_authenticated_metadata implies
        not(e.hint_is_authenticated_metadata),
      x.hint_marks_event_invalid implies not(e.hint_changes_event_validity)
    }
  })

  val NV_P_NOSTR_INBOX_RELAY_01 = s.inbox_relay_events.indices().exists(i => {
    val e = s.inbox_relay_events[i]
    val x = e.input
    or {
      (x.recipient_has_published_10050 and x.sender_has_contextual_hint and
        e.publish_target_mode == "10050_and_hint" and
        e.publishes_to_10050_inbox and e.contextual_hint_allowed),
      (x.recipient_has_published_10050 and
        not(x.sender_has_contextual_hint) and
        e.publish_target_mode == "10050_only" and
        not(e.contextual_hint_allowed)),
      (x.hint_treated_as_authenticated_metadata and
        not(e.hint_is_authenticated_metadata) and
        not(e.hint_changes_event_validity))
    }
  })

  // P-NOSTR-WELCOME-INLINE-01. transports/nostr.md L266-L269/1: a delivery's
  // serialized MLSMessage(mls_welcome) MAY cover other new members for inline
  // Welcomes, and its KeyPackage pointer still names one KeyPackage.
  val P_NOSTR_WELCOME_INLINE_01 = s.welcome_inline_events.indices().forall(i => {
    val e = s.welcome_inline_events[i]
    val x = e.input
    and {
      e.inline_covering_other_members_permitted,
      e.keypackage_pointer_valid == x.keypackage_pointer_names_single_keypackage,
      e.delivery_permitted == x.keypackage_pointer_names_single_keypackage,
      (x.serialized_mls_welcome_covers_other_members and
        x.keypackage_pointer_names_single_keypackage) implies e.delivery_permitted,
      not(x.keypackage_pointer_names_single_keypackage) implies
        not(e.delivery_permitted)
    }
  })

  val NV_P_NOSTR_WELCOME_INLINE_01 = s.welcome_inline_events.indices().exists(i => {
    val e = s.welcome_inline_events[i]
    val x = e.input
    or {
      (x.serialized_mls_welcome_covers_other_members and
        x.keypackage_pointer_names_single_keypackage and
        e.inline_covering_other_members_permitted and
        e.keypackage_pointer_valid and e.delivery_permitted),
      (not(x.keypackage_pointer_names_single_keypackage) and
        not(e.keypackage_pointer_valid) and not(e.delivery_permitted))
    }
  })

  // P-NOSTR-WELCOME-REINIT-ROUTE-01. transports/nostr.md L273-L276/2:
  // Epoch-1 ReInit Welcomes for kind 463 offers always travel over Nostr
  // (kind 442 delivery_kind 2 when the offer carries 0x8014, otherwise
  // i-tagged kind 444) and MUST NOT travel as kind 461 sibling Welcomes.
  val P_NOSTR_WELCOME_REINIT_ROUTE_01 = s.welcome_reinit_route_events.indices().forall(i => {
    val e = s.welcome_reinit_route_events[i]
    val x = e.input
    val compliant =
      not(x.is_epoch1_reinit_offer_welcome) or
        (x.offer_carries_0x8014 and x.travels_kind442_delivery_kind_2 and
          not(x.travels_kind461_sibling_welcome)) or
        (not(x.offer_carries_0x8014) and x.travels_i_tagged_kind444 and
          not(x.travels_kind461_sibling_welcome))
    and {
      not(e.kind461_used_for_epoch1_reinit),
      e.routing_compliant == compliant,
      (x.is_epoch1_reinit_offer_welcome and
        x.travels_kind461_sibling_welcome) implies not(e.routing_compliant),
      (x.is_epoch1_reinit_offer_welcome and x.offer_carries_0x8014 and
        x.travels_kind442_delivery_kind_2 and
        not(x.travels_kind461_sibling_welcome)) implies e.routing_compliant,
      (x.is_epoch1_reinit_offer_welcome and
        not(x.offer_carries_0x8014) and x.travels_i_tagged_kind444 and
        not(x.travels_kind461_sibling_welcome)) implies e.routing_compliant
    }
  })

  val NV_P_NOSTR_WELCOME_REINIT_ROUTE_01 = s.welcome_reinit_route_events.indices().exists(i => {
    val e = s.welcome_reinit_route_events[i]
    val x = e.input
    or {
      (x.is_epoch1_reinit_offer_welcome and x.offer_carries_0x8014 and
        x.travels_kind442_delivery_kind_2 and
        not(x.travels_kind461_sibling_welcome) and e.routing_compliant and
        not(e.kind461_used_for_epoch1_reinit)),
      (x.is_epoch1_reinit_offer_welcome and
        x.travels_kind461_sibling_welcome and not(e.routing_compliant) and
        not(e.kind461_used_for_epoch1_reinit))
    }
  })

  // P-NOSTR-WELCOME-REINIT-CONSUME-01. transports/nostr.md L276-L277/3: an
  // Epoch-1 ReInit Nostr Welcome MUST NOT consume a private kind 460 sibling
  // KeyPackage or a published kind 30443 KeyPackage.
  val P_NOSTR_WELCOME_REINIT_CONSUME_01 = s.welcome_reinit_consume_events.indices().forall(i => {
    val e = s.welcome_reinit_consume_events[i]
    val x = e.input
    val compliant =
      not(x.is_epoch1_reinit_welcome) or
        (not(x.consumes_private_kind460_sibling_keypackage) and
          not(x.consumes_published_kind30443_keypackage))
    and {
      not(e.private_kind460_consumption_for_reinit),
      not(e.published_kind30443_consumption_for_reinit),
      e.consumption_compliant == compliant,
      (x.is_epoch1_reinit_welcome and
        x.consumes_private_kind460_sibling_keypackage) implies
        not(e.consumption_compliant),
      (x.is_epoch1_reinit_welcome and
        x.consumes_published_kind30443_keypackage) implies
        not(e.consumption_compliant),
      (x.is_epoch1_reinit_welcome and
        not(x.consumes_private_kind460_sibling_keypackage) and
        not(x.consumes_published_kind30443_keypackage)) implies
        e.consumption_compliant
    }
  })

  val NV_P_NOSTR_WELCOME_REINIT_CONSUME_01 = s.welcome_reinit_consume_events.indices().exists(i => {
    val e = s.welcome_reinit_consume_events[i]
    val x = e.input
    or {
      (x.is_epoch1_reinit_welcome and
        x.consumes_private_kind460_sibling_keypackage and
        not(e.consumption_compliant) and
        not(e.private_kind460_consumption_for_reinit)),
      (x.is_epoch1_reinit_welcome and
        not(x.consumes_private_kind460_sibling_keypackage) and
        not(x.consumes_published_kind30443_keypackage) and
        e.consumption_compliant),
      (not(x.is_epoch1_reinit_welcome) and e.consumption_compliant)
    }
  })

  // P-NOSTR-KIND444-RELAYS-01. transports/nostr.md L287-L289/2.2: a kind 444
  // relays tag is exactly one tag listing one or more unique relay URLs using
  // the relay URL profile; every receiver MUST treat it as a non-authoritative
  // hint superseded by MLS-encrypted GroupInfo 0x8004.
  val P_NOSTR_KIND444_RELAYS_01 = s.kind444_relays_events.indices().forall(i => {
    val e = s.kind444_relays_events[i]
    val x = e.input
    and {
      e.relays_tag_valid ==
        (x.relays_tag_count == 1 and x.unique_valid_relay_url_count >= 1),
      not(e.relays_tag_authoritative),
      e.superseded_by_groupinfo_0x8004,
      (x.relays_tag_count != 1 or x.unique_valid_relay_url_count < 1) implies
        not(e.relays_tag_valid),
      (x.relays_tag_count == 1 and x.unique_valid_relay_url_count >= 1) implies
        e.relays_tag_valid,
      x.treated_as_authoritative implies not(e.relays_tag_authoritative)
    }
  })

  val NV_P_NOSTR_KIND444_RELAYS_01 = s.kind444_relays_events.indices().exists(i => {
    val e = s.kind444_relays_events[i]
    val x = e.input
    or {
      (x.relays_tag_count == 1 and x.unique_valid_relay_url_count >= 1 and
        e.relays_tag_valid and not(e.relays_tag_authoritative) and
        e.superseded_by_groupinfo_0x8004),
      (x.relays_tag_count != 1 and not(e.relays_tag_valid)),
      (x.unique_valid_relay_url_count < 1 and not(e.relays_tag_valid)),
      (x.treated_as_authoritative and not(e.relays_tag_authoritative))
    }
  })

  // P-NOSTR-KIND444-SEAL-01. transports/nostr.md L330-L333/6: an inner
  // Welcome rumor MUST NOT have a sig field; receivers MUST verify the kind 13
  // seal's NIP-01 id and sig, verify kind 13 with empty tags, verify the
  // unwrapped rumor carries no sig, and verify rumor.pubkey == kind 13.pubkey
  // before processing the Welcome.
  val P_NOSTR_KIND444_SEAL_01 = s.kind444_seal_events.indices().forall(i => {
    val e = s.kind444_seal_events[i]
    val x = e.input
    and {
      e.rumor_sig_absent == not(x.rumor_has_sig),
      e.seal_verified ==
        (x.seal_id_and_sig_verified and x.seal_kind_13_empty_tags),
      e.rumor_pubkey_matches_seal == x.rumor_pubkey_equals_seal_pubkey,
      e.welcome_processing_permitted ==
        (not(x.rumor_has_sig) and x.seal_id_and_sig_verified and
          x.seal_kind_13_empty_tags and x.rumor_pubkey_equals_seal_pubkey),
      x.rumor_has_sig implies not(e.welcome_processing_permitted),
      not(x.seal_id_and_sig_verified) implies
        not(e.welcome_processing_permitted),
      not(x.seal_kind_13_empty_tags) implies not(e.welcome_processing_permitted),
      not(x.rumor_pubkey_equals_seal_pubkey) implies
        not(e.welcome_processing_permitted)
    }
  })

  val NV_P_NOSTR_KIND444_SEAL_01 = s.kind444_seal_events.indices().exists(i => {
    val e = s.kind444_seal_events[i]
    val x = e.input
    or {
      (not(x.rumor_has_sig) and x.seal_id_and_sig_verified and
        x.seal_kind_13_empty_tags and x.rumor_pubkey_equals_seal_pubkey and
        e.welcome_processing_permitted and e.rumor_sig_absent),
      (x.rumor_has_sig and not(e.welcome_processing_permitted) and
        not(e.rumor_sig_absent)),
      (not(x.rumor_pubkey_equals_seal_pubkey) and
        not(e.welcome_processing_permitted) and
        not(e.rumor_pubkey_matches_seal))
    }
  })

  // P-NOSTR-WELCOME-ADDRESSED-01. transports/nostr.md L335/7: a receiver MUST
  // reject a Welcome that is not addressed to its own account identity.
  val P_NOSTR_WELCOME_ADDRESSED_01 = s.welcome_addressed_events.indices().forall(i => {
    val e = s.welcome_addressed_events[i]
    val x = e.input
    and {
      e.welcome_rejected == not(x.addressed_to_own_account_identity),
      e.welcome_accepted == x.addressed_to_own_account_identity,
      not(x.addressed_to_own_account_identity) implies
        (e.welcome_rejected and not(e.welcome_accepted)),
      x.addressed_to_own_account_identity implies
        (e.welcome_accepted and not(e.welcome_rejected))
    }
  })

  val NV_P_NOSTR_WELCOME_ADDRESSED_01 = s.welcome_addressed_events.indices().exists(i => {
    val e = s.welcome_addressed_events[i]
    val x = e.input
    or {
      (x.addressed_to_own_account_identity and e.welcome_accepted and
        not(e.welcome_rejected)),
      (not(x.addressed_to_own_account_identity) and e.welcome_rejected and
        not(e.welcome_accepted))
    }
  })

  // P-NOSTR-WELCOME-NONTARGET-01. transports/nostr.md L340-L343/8: a kind 442
  // delivery no locally retained 0x8014 wrap_sk can open, or a kind 444 rumor
  // whose e or i does not match this device, is not addressed to this device;
  // the device does not join through it, leaves its KeyPackages untouched,
  // does not treat it as a failed join, and MUST NOT let it prevent processing
  // a delivery targeting one of its own KeyPackages.
  val P_NOSTR_WELCOME_NONTARGET_01 = s.welcome_nontarget_events.indices().forall(i => {
    val e = s.welcome_nontarget_events[i]
    val x = e.input
    val addressed =
      if (x.delivery_kind == "442") x.opened_by_local_retained_wrap_sk
      else if (x.delivery_kind == "444_e") x.e_names_keypackage_published_by_this_device
      else x.i_matches_local_kind463_offer
    and {
      e.addressed_to_this_device == addressed,
      e.joins_through_it == addressed,
      e.leaves_keypackages_untouched == not(addressed),
      not(e.treated_as_failed_join),
      not(e.prevents_own_delivery),
      (x.delivery_kind == "442" and
        not(x.opened_by_local_retained_wrap_sk)) implies
        (not(e.addressed_to_this_device) and e.leaves_keypackages_untouched and
          not(e.joins_through_it)),
      (x.delivery_kind == "444_e" and
        not(x.e_names_keypackage_published_by_this_device)) implies
        not(e.addressed_to_this_device),
      (x.delivery_kind == "444_i" and
        not(x.i_matches_local_kind463_offer)) implies
        not(e.addressed_to_this_device),
      not(addressed) implies
        (e.leaves_keypackages_untouched and not(e.treated_as_failed_join) and
          not(e.prevents_own_delivery))
    }
  })

  val NV_P_NOSTR_WELCOME_NONTARGET_01 = s.welcome_nontarget_events.indices().exists(i => {
    val e = s.welcome_nontarget_events[i]
    val x = e.input
    or {
      (x.delivery_kind == "442" and not(x.opened_by_local_retained_wrap_sk) and
        not(e.addressed_to_this_device) and e.leaves_keypackages_untouched and
        not(e.treated_as_failed_join)),
      (x.delivery_kind == "444_e" and x.e_names_keypackage_published_by_this_device and
        e.addressed_to_this_device and e.joins_through_it),
      (x.delivery_kind == "444_i" and not(x.i_matches_local_kind463_offer) and
        not(e.addressed_to_this_device) and e.leaves_keypackages_untouched)
    }
  })

  // P-NOSTR-WELCOME-REINIT-GUARD-01. transports/nostr.md L343-L346/9: an
  // Epoch-1 ReInit Welcome whose KeyPackageRef matches a local kind 463 offer
  // MUST satisfy the ReInit-only consumption guard, or else be rejected
  // leaving the offer and its private keys intact.
  val P_NOSTR_WELCOME_REINIT_GUARD_01 = s.welcome_reinit_guard_events.indices().forall(i => {
    val e = s.welcome_reinit_guard_events[i]
    val x = e.input
    val refused =
      x.is_epoch1_reinit_welcome and
        x.keypackageref_matches_local_kind463_offer and
        not(x.reinit_only_consumption_guard_satisfied)
    and {
      e.accepted == not(refused),
      e.rejected == refused,
      not(e.guard_violation_accepted),
      e.offer_and_private_keys_intact_on_reject == e.rejected,
      refused implies
        (e.rejected and e.offer_and_private_keys_intact_on_reject and
          not(e.accepted)),
      (x.is_epoch1_reinit_welcome and
        x.keypackageref_matches_local_kind463_offer and
        x.reinit_only_consumption_guard_satisfied) implies e.accepted
    }
  })

  val NV_P_NOSTR_WELCOME_REINIT_GUARD_01 = s.welcome_reinit_guard_events.indices().exists(i => {
    val e = s.welcome_reinit_guard_events[i]
    val x = e.input
    or {
      (x.is_epoch1_reinit_welcome and
        x.keypackageref_matches_local_kind463_offer and
        not(x.reinit_only_consumption_guard_satisfied) and e.rejected and
        e.offer_and_private_keys_intact_on_reject and not(e.accepted) and
        not(e.guard_violation_accepted)),
      (x.is_epoch1_reinit_welcome and
        x.keypackageref_matches_local_kind463_offer and
        x.reinit_only_consumption_guard_satisfied and e.accepted and
        not(e.rejected))
    }
  })

  // P-NOSTR-PAIRING-01. transports/nostr.md L636-L637/2: a receiver MUST drop
  // a pairing rumor unless the seal's signer and the rumor's pubkey are both
  // its own account identity; it ignores a pairing rumor's tags; a gift wrap
  // carrying any other rumor kind is not a pairing message.
  val P_NOSTR_PAIRING_01 = s.pairing_events.indices().forall(i => {
    val e = s.pairing_events[i]
    val x = e.input
    and {
      e.is_pairing_message == (x.rumor_kind == "pairing"),
      e.pairing_rumor_dropped ==
        (x.rumor_kind == "pairing" and
          not(x.seal_signer_is_own_account and x.rumor_pubkey_is_own_account)),
      e.pairing_message_accepted ==
        (x.rumor_kind == "pairing" and x.seal_signer_is_own_account and
          x.rumor_pubkey_is_own_account),
      e.rumor_tags_ignored,
      (x.rumor_kind == "pairing" and
        not(x.seal_signer_is_own_account and x.rumor_pubkey_is_own_account)) implies
        e.pairing_rumor_dropped,
      (x.rumor_kind == "pairing" and x.seal_signer_is_own_account and
        x.rumor_pubkey_is_own_account) implies e.pairing_message_accepted,
      x.rumor_kind != "pairing" implies
        (not(e.is_pairing_message) and not(e.pairing_message_accepted) and
          not(e.pairing_rumor_dropped))
    }
  })

  val NV_P_NOSTR_PAIRING_01 = s.pairing_events.indices().exists(i => {
    val e = s.pairing_events[i]
    val x = e.input
    or {
      (x.rumor_kind == "pairing" and x.seal_signer_is_own_account and
        x.rumor_pubkey_is_own_account and e.pairing_message_accepted and
        not(e.pairing_rumor_dropped) and e.rumor_tags_ignored),
      (x.rumor_kind == "pairing" and
        not(x.seal_signer_is_own_account and x.rumor_pubkey_is_own_account) and
        e.pairing_rumor_dropped and not(e.pairing_message_accepted)),
      (x.rumor_kind != "pairing" and not(e.is_pairing_message) and
        not(e.pairing_message_accepted))
    }
  })

  // P-NOSTR-PEEL-VALIDATION-01. transports/nostr.md L963/1: a client MUST
  // validate the complete event shape before passing recovered MLS bytes to
  // the MLS peeler; L987-L988/7: a transport checklist MUST NOT require a
  // decoded inner field before the owning MLS parser has recovered it.
  val P_NOSTR_PEEL_VALIDATION_01 = s.peel_validation_events.indices().forall(i => {
    val e = s.peel_validation_events[i]
    val x = e.input
    and {
      e.peel_permitted == x.validates_complete_event_shape_before_peel,
      e.validates_shape_before_peeler ==
        x.validates_complete_event_shape_before_peel,
      not(e.requires_inner_decode_before_parser),
      not(x.validates_complete_event_shape_before_peel) implies
        not(e.peel_permitted),
      x.requires_inner_decoded_field_before_parser_recovers implies
        not(e.requires_inner_decode_before_parser)
    }
  })

  val NV_P_NOSTR_PEEL_VALIDATION_01 = s.peel_validation_events.indices().exists(i => {
    val e = s.peel_validation_events[i]
    val x = e.input
    or {
      (x.validates_complete_event_shape_before_peel and e.peel_permitted and
        e.validates_shape_before_peeler and
        not(e.requires_inner_decode_before_parser)),
      (not(x.validates_complete_event_shape_before_peel) and
        not(e.peel_permitted)),
      (x.requires_inner_decoded_field_before_parser_recovers and
        not(e.requires_inner_decode_before_parser))
    }
  })

  // P-NOSTR-PEEL-SHAPES-01. transports/nostr.md L967-L968/2: kind 445 group
  // messages MUST satisfy every envelope, tag, content and signature rule
  // before outer decryption; L969-L972/3: kind 1059 Welcomes and their inner
  // kind 442 or 444 rumors MUST satisfy every rule as each layer is unwrapped;
  // L973-L974/4: kind 30443 KeyPackages MUST satisfy every outer envelope,
  // tag, content-encoding and signature rule; L975/5: kind 1059 gift wraps
  // whose rumors have kinds 452 to 456 MUST satisfy every pairing rule, carry
  // no MLS bytes, and are not dropped as an unsupported kind by a client that
  // links devices.
  val P_NOSTR_PEEL_SHAPES_01 = s.peel_shapes_events.indices().forall(i => {
    val e = s.peel_shapes_events[i]
    val x = e.input
    and {
      e.shape_rules_enforced_before_peel == x.every_owning_shape_rule_satisfied,
      e.peel_input_permitted ==
        (x.every_owning_shape_rule_satisfied and x.carries_mls_bytes),
      e.pairing_wrap_kept ==
        (x.event_shape == "kind1059_pairing" and x.client_links_devices),
      not(e.dropped_as_unsupported_kind),
      (x.event_shape == "kind1059_pairing" and x.client_links_devices) implies
        (e.pairing_wrap_kept and not(e.dropped_as_unsupported_kind) and
          not(e.peel_input_permitted)),
      not(x.every_owning_shape_rule_satisfied) implies
        (not(e.shape_rules_enforced_before_peel) and
          not(e.peel_input_permitted))
    }
  })

  val NV_P_NOSTR_PEEL_SHAPES_01 = s.peel_shapes_events.indices().exists(i => {
    val e = s.peel_shapes_events[i]
    val x = e.input
    or {
      (x.event_shape == "kind445_group_message" and x.every_owning_shape_rule_satisfied and
        x.carries_mls_bytes and e.shape_rules_enforced_before_peel and
        e.peel_input_permitted),
      (x.event_shape == "kind1059_pairing" and x.client_links_devices and
        e.pairing_wrap_kept and not(e.dropped_as_unsupported_kind) and
        not(e.peel_input_permitted)),
      (not(x.every_owning_shape_rule_satisfied) and
        not(e.shape_rules_enforced_before_peel) and
        not(e.peel_input_permitted))
    }
  })

  // P-NOSTR-DEDUP-01. transports/nostr.md L993-L996/2: the Nostr event id is
  // transport evidence and MUST NOT be used as the Marmot deduplication id;
  // the id for dedup and replay is defined over the recovered MLS message
  // bytes; a client peels the envelope, recovers the MLS message, and
  // deduplicates on that stable id before applying state so relay redelivery
  // and cross-relay duplication collapse to a single duplicate outcome.
  val P_NOSTR_DEDUP_01 = s.dedup_events.indices().forall(i => {
    val e = s.dedup_events[i]
    val x = e.input
    and {
      not(e.nostr_event_id_is_dedup_id),
      e.recovered_message_id_is_dedup_id == x.uses_recovered_mls_message_id,
      e.dedup_before_apply == x.deduplicates_before_applying_state,
      e.redelivery_collapsed_to_duplicate ==
        (x.uses_recovered_mls_message_id and
          x.deduplicates_before_applying_state),
      x.uses_nostr_event_id_for_dedup implies
        not(e.nostr_event_id_is_dedup_id),
      (x.uses_recovered_mls_message_id and
        x.deduplicates_before_applying_state) implies
        e.redelivery_collapsed_to_duplicate
    }
  })

  val NV_P_NOSTR_DEDUP_01 = s.dedup_events.indices().exists(i => {
    val e = s.dedup_events[i]
    val x = e.input
    or {
      (x.uses_nostr_event_id_for_dedup and not(e.nostr_event_id_is_dedup_id)),
      (x.uses_recovered_mls_message_id and
        x.deduplicates_before_applying_state and
        e.recovered_message_id_is_dedup_id and e.dedup_before_apply and
        e.redelivery_collapsed_to_duplicate),
      (not(x.uses_recovered_mls_message_id) and
        not(e.recovered_message_id_is_dedup_id) and
        not(e.redelivery_collapsed_to_duplicate))
    }
  })

  // P-NOSTR-ORDER-EVIDENCE-01. transports/nostr.md L998-L999/3: relay
  // created_at timestamps, relay arrival order, and subscription order are
  // fetch hints only and MUST NOT choose group state.
  val P_NOSTR_ORDER_EVIDENCE_01 = s.order_evidence_events.indices().forall(i => {
    val e = s.order_evidence_events[i]
    val x = e.input
    and {
      not(e.chooses_group_state),
      e.fetch_hint_only,
      x.used_to_choose_group_state implies not(e.chooses_group_state)
    }
  })

  val NV_P_NOSTR_ORDER_EVIDENCE_01 = s.order_evidence_events.indices().exists(i => {
    val e = s.order_evidence_events[i]
    val x = e.input
    or {
      (x.used_to_choose_group_state and not(e.chooses_group_state) and
        e.fetch_hint_only),
      (not(x.used_to_choose_group_state) and not(e.chooses_group_state) and
        e.fetch_hint_only)
    }
  })

  run PropertyWitness_P_NOSTR_EVENT_AUTH_01 = init
    .then(attemptEventAuth(EventAuthChoices.nth(0)))
    .then(attemptEventAuth(EventAuthChoices.nth(1)))
    .then(attemptEventAuth(EventAuthChoices.nth(2)))
    .then(attemptEventAuth(EventAuthChoices.nth(3)))
    .then(attemptEventAuth(EventAuthChoices.nth(4)))
    .then(attemptEventAuth(EventAuthChoices.nth(5)))
    .expect(P_NOSTR_EVENT_AUTH_01 and NV_P_NOSTR_EVENT_AUTH_01 and
      s.event_auth_events[0].fields_treated_as_authenticated and
      s.event_auth_events[0].used_as_trusted_routing and
      not(s.event_auth_events[1].fields_treated_as_authenticated) and
      not(s.event_auth_events[1].used_as_trusted_routing) and
      not(s.event_auth_events[2].used_as_trusted_replay) and
      not(s.event_auth_events[3].used_as_trusted_telemetry) and
      not(s.event_auth_events[4].used_as_trusted_keypackage_evidence) and
      s.event_auth_events[5].fields_treated_as_authenticated and
      s.event_auth_events[0].used_as_trusted_routing)

  run PropertyWitness_P_NOSTR_TAG_TRUST_01 = init
    .then(attemptTagTrust(TagTrustChoices.nth(0)))
    .then(attemptTagTrust(TagTrustChoices.nth(1)))
    .then(attemptTagTrust(TagTrustChoices.nth(2)))
    .then(attemptTagTrust(TagTrustChoices.nth(3)))
    .then(attemptTagTrust(TagTrustChoices.nth(4)))
    .expect(P_NOSTR_TAG_TRUST_01 and NV_P_NOSTR_TAG_TRUST_01 and
      not(s.tag_trust_events[0].e_tag_treated_as_proof) and
      not(s.tag_trust_events[0].keypackage_evidence_trusted) and
      not(s.tag_trust_events[1].keypackage_evidence_trusted) and
      s.tag_trust_events[2].keypackage_evidence_trusted and
      s.tag_trust_events[2].fetch_and_verify_performed and
      s.tag_trust_events[4].keypackage_evidence_trusted and
      s.tag_trust_events[2].keypackage_evidence_trusted)

  run PropertyWitness_P_NOSTR_RELAY_URL_01 = init
    .then(attemptRelayUrl(RelayUrlChoices.nth(0)))
    .then(attemptRelayUrl(RelayUrlChoices.nth(1)))
    .then(attemptRelayUrl(RelayUrlChoices.nth(2)))
    .then(attemptRelayUrl(RelayUrlChoices.nth(3)))
    .expect(P_NOSTR_RELAY_URL_01 and NV_P_NOSTR_RELAY_URL_01 and
      s.relay_url_events[0].publish_refused_locally and
      not(s.relay_url_events[0].rewrote_signed_group_state) and
      s.relay_url_events[0].signed_group_state_preserved and
      not(s.relay_url_events[1].publish_refused_locally) and
      s.relay_url_events[2].publish_refused_locally and
      not(s.relay_url_events[3].rewrote_signed_group_state) and
      s.relay_url_events[0].signed_group_state_preserved)

  run PropertyWitness_P_NOSTR_GROUP_MSG_KEY_01 = init
    .then(attemptGroupMsgKey(GroupMsgKeyChoices.nth(0)))
    .then(attemptGroupMsgKey(GroupMsgKeyChoices.nth(1)))
    .then(attemptGroupMsgKey(GroupMsgKeyChoices.nth(2)))
    .then(attemptGroupMsgKey(GroupMsgKeyChoices.nth(3)))
    .then(attemptGroupMsgKey(GroupMsgKeyChoices.nth(4)))
    .expect(P_NOSTR_GROUP_MSG_KEY_01 and NV_P_NOSTR_GROUP_MSG_KEY_01 and
      s.group_msg_key_events[0].ephemeral_key_compliant and
      not(s.group_msg_key_events[1].ephemeral_key_compliant) and
      not(s.group_msg_key_events[2].ephemeral_key_compliant) and
      s.group_msg_key_events[2].ephemeral_is_sender_account and
      not(s.group_msg_key_events[3].ephemeral_key_compliant) and
      s.group_msg_key_events[3].ephemeral_reused_across_events and
      not(s.group_msg_key_events[4].ephemeral_key_compliant) and
      s.group_msg_key_events[0].ephemeral_key_compliant)

  run PropertyWitness_P_NOSTR_GROUP_MSG_KDF_01 = init
    .then(attemptGroupMsgKdf(GroupMsgKdfChoices.nth(0)))
    .then(attemptGroupMsgKdf(GroupMsgKdfChoices.nth(1)))
    .then(attemptGroupMsgKdf(GroupMsgKdfChoices.nth(2)))
    .then(attemptGroupMsgKdf(GroupMsgKdfChoices.nth(3)))
    .then(attemptGroupMsgKdf(GroupMsgKdfChoices.nth(4)))
    .then(attemptGroupMsgKdf(GroupMsgKdfChoices.nth(5)))
    .expect(P_NOSTR_GROUP_MSG_KDF_01 and NV_P_NOSTR_GROUP_MSG_KDF_01 and
      s.group_msg_kdf_events[0].label_context_pair_permitted and
      not(s.group_msg_kdf_events[1].label_context_pair_permitted) and
      not(s.group_msg_kdf_events[2].label_context_pair_permitted) and
      not(s.group_msg_kdf_events[3].label_context_pair_permitted) and
      not(s.group_msg_kdf_events[4].label_context_pair_permitted) and
      s.group_msg_kdf_events[5].label_context_pair_permitted and
      s.group_msg_kdf_events[0].label_context_pair_permitted)

  run PropertyWitness_P_NOSTR_GROUP_MSG_NONCE_01 = init
    .then(attemptGroupMsgNonce(GroupMsgNonceChoices.nth(0)))
    .then(attemptGroupMsgNonce(GroupMsgNonceChoices.nth(1)))
    .then(attemptGroupMsgNonce(GroupMsgNonceChoices.nth(2)))
    .then(attemptGroupMsgNonce(GroupMsgNonceChoices.nth(3)))
    .then(attemptGroupMsgNonce(GroupMsgNonceChoices.nth(4)))
    .expect(P_NOSTR_GROUP_MSG_NONCE_01 and NV_P_NOSTR_GROUP_MSG_NONCE_01 and
      s.group_msg_nonce_events[0].nonce_compliant and
      not(s.group_msg_nonce_events[1].nonce_compliant) and
      not(s.group_msg_nonce_events[2].nonce_compliant) and
      not(s.group_msg_nonce_events[3].nonce_compliant) and
      not(s.group_msg_nonce_events[4].nonce_compliant) and
      s.group_msg_nonce_events[0].nonce_compliant)

  run PropertyWitness_P_NOSTR_GROUP_MSG_DECRYPT_01 = init
    .then(attemptGroupMsgDecrypt(GroupMsgDecryptChoices.nth(0)))
    .then(attemptGroupMsgDecrypt(GroupMsgDecryptChoices.nth(1)))
    .then(attemptGroupMsgDecrypt(GroupMsgDecryptChoices.nth(2)))
    .then(attemptGroupMsgDecrypt(GroupMsgDecryptChoices.nth(3)))
    .expect(P_NOSTR_GROUP_MSG_DECRYPT_01 and
      NV_P_NOSTR_GROUP_MSG_DECRYPT_01 and
      s.group_msg_decrypt_events[0].decrypt_permitted and
      s.group_msg_decrypt_events[0].signature_proves_only_envelope_integrity and
      not(s.group_msg_decrypt_events[0].account_identity_inferred_from_signature) and
      s.group_msg_decrypt_events[0].sender_identity_from_mls and
      not(s.group_msg_decrypt_events[1].decrypt_permitted) and
      not(s.group_msg_decrypt_events[2].account_identity_inferred_from_signature) and
      s.group_msg_decrypt_events[3].decrypt_permitted and
      not(s.group_msg_decrypt_events[3].sender_identity_from_mls) and
      s.group_msg_decrypt_events[0].signature_proves_only_envelope_integrity)

  run PropertyWitness_P_NOSTR_GROUP_MSG_EVIDENCE_01 = init
    .then(attemptGroupMsgEvidence(GroupMsgEvidenceChoices.nth(0)))
    .then(attemptGroupMsgEvidence(GroupMsgEvidenceChoices.nth(1)))
    .then(attemptGroupMsgEvidence(GroupMsgEvidenceChoices.nth(2)))
    .then(attemptGroupMsgEvidence(GroupMsgEvidenceChoices.nth(3)))
    .then(attemptGroupMsgEvidence(GroupMsgEvidenceChoices.nth(4)))
    .then(attemptGroupMsgEvidence(GroupMsgEvidenceChoices.nth(5)))
    .expect(P_NOSTR_GROUP_MSG_EVIDENCE_01 and
      NV_P_NOSTR_GROUP_MSG_EVIDENCE_01 and
      not(s.group_msg_evidence_events[0].chooses_group_state) and
      s.group_msg_evidence_events[0].transport_evidence_only and
      not(s.group_msg_evidence_events[4].chooses_group_state) and
      s.group_msg_evidence_events[5].transport_evidence_only and
      not(s.group_msg_evidence_events[5].chooses_group_state) and
      s.group_msg_evidence_events[4].transport_evidence_only)

  run PropertyWitness_P_NOSTR_DECRYPT_CANDIDATES_01 = init
    .then(attemptDecryptCandidates(DecryptCandidatesChoices.nth(0)))
    .then(attemptDecryptCandidates(DecryptCandidatesChoices.nth(1)))
    .then(attemptDecryptCandidates(DecryptCandidatesChoices.nth(2)))
    .then(attemptDecryptCandidates(DecryptCandidatesChoices.nth(3)))
    .then(attemptDecryptCandidates(DecryptCandidatesChoices.nth(4)))
    .then(attemptDecryptCandidates(DecryptCandidatesChoices.nth(5)))
    .then(attemptDecryptCandidates(DecryptCandidatesChoices.nth(6)))
    .expect(P_NOSTR_DECRYPT_CANDIDATES_01 and
      NV_P_NOSTR_DECRYPT_CANDIDATES_01 and
      s.decrypt_candidates_events[0].candidate_set_valid and
      not(s.decrypt_candidates_events[1].candidate_set_valid) and
      not(s.decrypt_candidates_events[2].candidate_set_valid) and
      not(s.decrypt_candidates_events[3].candidate_set_valid) and
      not(s.decrypt_candidates_events[4].candidate_set_valid) and
      not(s.decrypt_candidates_events[4].widened_by_transport_evidence) and
      not(s.decrypt_candidates_events[5].trial_decryption_chooses_canonical_branch) and
      not(s.decrypt_candidates_events[6].staged_trial_applied_while_pending) and
      s.decrypt_candidates_events[0].candidate_set_valid)

  run PropertyWitness_P_NOSTR_DECRYPT_FAILURE_01 = init
    .then(attemptDecryptFailure(DecryptFailureChoices.nth(0)))
    .then(attemptDecryptFailure(DecryptFailureChoices.nth(1)))
    .then(attemptDecryptFailure(DecryptFailureChoices.nth(2)))
    .then(attemptDecryptFailure(DecryptFailureChoices.nth(3)))
    .then(attemptDecryptFailure(DecryptFailureChoices.nth(4)))
    .expect(P_NOSTR_DECRYPT_FAILURE_01 and
      NV_P_NOSTR_DECRYPT_FAILURE_01 and
      s.decrypt_failure_events[0].availability_category == "accepted" and
      s.decrypt_failure_events[1].availability_category == "transport_deferred" and
      s.decrypt_failure_events[1].retry_required_after_candidate_change and
      s.decrypt_failure_events[1].retry_obligation_satisfied and
      s.decrypt_failure_events[1].remains_eligible_when_later_delivered and
      not(s.decrypt_failure_events[2].retry_obligation_satisfied) and
      s.decrypt_failure_events[3].availability_category == "resource_refused" and
      not(s.decrypt_failure_events[3].recorded_terminally_seen) and
      s.decrypt_failure_events[3].remains_eligible_when_later_delivered and
      not(s.decrypt_failure_events[4].retry_required_after_candidate_change) and
      s.decrypt_failure_events[1].retry_obligation_satisfied)

  run PropertyWitness_P_NOSTR_DECRYPT_REFUSED_01 = init
    .then(attemptDecryptRefused(DecryptRefusedChoices.nth(0)))
    .then(attemptDecryptRefused(DecryptRefusedChoices.nth(1)))
    .then(attemptDecryptRefused(DecryptRefusedChoices.nth(2)))
    .then(attemptDecryptRefused(DecryptRefusedChoices.nth(3)))
    .then(attemptDecryptRefused(DecryptRefusedChoices.nth(4)))
    .then(attemptDecryptRefused(DecryptRefusedChoices.nth(5)))
    .expect(P_NOSTR_DECRYPT_REFUSED_01 and
      NV_P_NOSTR_DECRYPT_REFUSED_01 and
      s.decrypt_refused_events[0].range_marked_synchronized and
      s.decrypt_refused_events[0].recovery_compliant and
      not(s.decrypt_refused_events[1].range_marked_synchronized) and
      s.decrypt_refused_events[1].recovery_compliant and
      not(s.decrypt_refused_events[2].range_marked_synchronized) and
      s.decrypt_refused_events[2].recovery_compliant and
      not(s.decrypt_refused_events[3].recovery_compliant) and
      not(s.decrypt_refused_events[4].range_marked_synchronized) and
      not(s.decrypt_refused_events[5].blocks_unrelated_valid_input) and
      not(s.decrypt_refused_events[5].chooses_canonical_group_state) and
      s.decrypt_refused_events[5].budget_drop_or_defer_permitted and
      not(s.decrypt_refused_events[5].budget_makes_invalid_input_valid) and
      not(s.decrypt_refused_events[5].budget_changes_candidate_key_set) and
      s.decrypt_refused_events[5].budget_drop_or_defer_permitted)

  run PropertyWitness_P_NOSTR_EXPIRATION_01 = init
    .then(attemptExpiration(ExpirationChoices.nth(0)))
    .then(attemptExpiration(ExpirationChoices.nth(1)))
    .then(attemptExpiration(ExpirationChoices.nth(2)))
    .then(attemptExpiration(ExpirationChoices.nth(3)))
    .then(attemptExpiration(ExpirationChoices.nth(4)))
    .expect(P_NOSTR_EXPIRATION_01 and NV_P_NOSTR_EXPIRATION_01 and
      not(s.expiration_events[0].used_for_validity) and
      not(s.expiration_events[1].message_invalidated_by_expiration) and
      not(s.expiration_events[2].message_invalidated_by_expiration) and
      not(s.expiration_events[3].used_for_validity) and
      not(s.expiration_events[4].used_for_ordering) and
      not(s.expiration_events[4].used_for_branch_selection) and
      s.expiration_events[0].message_invalidated_by_expiration == false)

  run PropertyWitness_P_NOSTR_INBOX_RELAY_01 = init
    .then(attemptInboxRelay(InboxRelayChoices.nth(0)))
    .then(attemptInboxRelay(InboxRelayChoices.nth(1)))
    .then(attemptInboxRelay(InboxRelayChoices.nth(2)))
    .then(attemptInboxRelay(InboxRelayChoices.nth(3)))
    .expect(P_NOSTR_INBOX_RELAY_01 and NV_P_NOSTR_INBOX_RELAY_01 and
      s.inbox_relay_events[0].publish_target_mode == "10050_and_hint" and
      s.inbox_relay_events[0].publishes_to_10050_inbox and
      s.inbox_relay_events[0].contextual_hint_allowed and
      not(s.inbox_relay_events[0].hint_is_authenticated_metadata) and
      not(s.inbox_relay_events[1].contextual_hint_allowed) and
      s.inbox_relay_events[1].publish_target_mode == "10050_only" and
      s.inbox_relay_events[2].publish_target_mode == "hints_only" and
      not(s.inbox_relay_events[3].publishes_to_10050_inbox) and
      s.inbox_relay_events[0].contextual_hint_allowed)

  run PropertyWitness_P_NOSTR_WELCOME_INLINE_01 = init
    .then(attemptWelcomeInline(WelcomeInlineChoices.nth(0)))
    .then(attemptWelcomeInline(WelcomeInlineChoices.nth(1)))
    .then(attemptWelcomeInline(WelcomeInlineChoices.nth(2)))
    .expect(P_NOSTR_WELCOME_INLINE_01 and NV_P_NOSTR_WELCOME_INLINE_01 and
      s.welcome_inline_events[0].inline_covering_other_members_permitted and
      s.welcome_inline_events[0].keypackage_pointer_valid and
      s.welcome_inline_events[0].delivery_permitted and
      s.welcome_inline_events[1].delivery_permitted and
      not(s.welcome_inline_events[2].keypackage_pointer_valid) and
      not(s.welcome_inline_events[2].delivery_permitted) and
      s.welcome_inline_events[1].delivery_permitted)

  run PropertyWitness_P_NOSTR_WELCOME_REINIT_ROUTE_01 = init
    .then(attemptWelcomeReinitRoute(WelcomeReinitRouteChoices.nth(0)))
    .then(attemptWelcomeReinitRoute(WelcomeReinitRouteChoices.nth(1)))
    .then(attemptWelcomeReinitRoute(WelcomeReinitRouteChoices.nth(2)))
    .then(attemptWelcomeReinitRoute(WelcomeReinitRouteChoices.nth(3)))
    .then(attemptWelcomeReinitRoute(WelcomeReinitRouteChoices.nth(4)))
    .expect(P_NOSTR_WELCOME_REINIT_ROUTE_01 and
      NV_P_NOSTR_WELCOME_REINIT_ROUTE_01 and
      not(s.welcome_reinit_route_events[0].kind461_used_for_epoch1_reinit) and
      s.welcome_reinit_route_events[0].routing_compliant and
      s.welcome_reinit_route_events[1].routing_compliant and
      not(s.welcome_reinit_route_events[2].routing_compliant) and
      not(s.welcome_reinit_route_events[3].routing_compliant) and
      s.welcome_reinit_route_events[4].routing_compliant and
      s.welcome_reinit_route_events[1].routing_compliant)

  run PropertyWitness_P_NOSTR_WELCOME_REINIT_CONSUME_01 = init
    .then(attemptWelcomeReinitConsume(WelcomeReinitConsumeChoices.nth(0)))
    .then(attemptWelcomeReinitConsume(WelcomeReinitConsumeChoices.nth(1)))
    .then(attemptWelcomeReinitConsume(WelcomeReinitConsumeChoices.nth(2)))
    .then(attemptWelcomeReinitConsume(WelcomeReinitConsumeChoices.nth(3)))
    .expect(P_NOSTR_WELCOME_REINIT_CONSUME_01 and
      NV_P_NOSTR_WELCOME_REINIT_CONSUME_01 and
      not(s.welcome_reinit_consume_events[0].private_kind460_consumption_for_reinit) and
      not(s.welcome_reinit_consume_events[0].published_kind30443_consumption_for_reinit) and
      not(s.welcome_reinit_consume_events[0].consumption_compliant) and
      not(s.welcome_reinit_consume_events[1].consumption_compliant) and
      s.welcome_reinit_consume_events[2].consumption_compliant and
      s.welcome_reinit_consume_events[3].consumption_compliant and
      s.welcome_reinit_consume_events[2].consumption_compliant)

  run PropertyWitness_P_NOSTR_KIND444_RELAYS_01 = init
    .then(attemptKind444Relays(Kind444RelaysChoices.nth(0)))
    .then(attemptKind444Relays(Kind444RelaysChoices.nth(1)))
    .then(attemptKind444Relays(Kind444RelaysChoices.nth(2)))
    .then(attemptKind444Relays(Kind444RelaysChoices.nth(3)))
    .then(attemptKind444Relays(Kind444RelaysChoices.nth(4)))
    .expect(P_NOSTR_KIND444_RELAYS_01 and NV_P_NOSTR_KIND444_RELAYS_01 and
      s.kind444_relays_events[0].relays_tag_valid and
      not(s.kind444_relays_events[0].relays_tag_authoritative) and
      s.kind444_relays_events[0].superseded_by_groupinfo_0x8004 and
      s.kind444_relays_events[1].relays_tag_valid and
      not(s.kind444_relays_events[1].relays_tag_authoritative) and
      not(s.kind444_relays_events[2].relays_tag_valid) and
      not(s.kind444_relays_events[3].relays_tag_valid) and
      not(s.kind444_relays_events[4].relays_tag_valid) and
      s.kind444_relays_events[1].relays_tag_valid)

  run PropertyWitness_P_NOSTR_KIND444_SEAL_01 = init
    .then(attemptKind444Seal(Kind444SealChoices.nth(0)))
    .then(attemptKind444Seal(Kind444SealChoices.nth(1)))
    .then(attemptKind444Seal(Kind444SealChoices.nth(2)))
    .then(attemptKind444Seal(Kind444SealChoices.nth(3)))
    .then(attemptKind444Seal(Kind444SealChoices.nth(4)))
    .expect(P_NOSTR_KIND444_SEAL_01 and NV_P_NOSTR_KIND444_SEAL_01 and
      s.kind444_seal_events[0].welcome_processing_permitted and
      s.kind444_seal_events[0].rumor_sig_absent and
      s.kind444_seal_events[0].seal_verified and
      s.kind444_seal_events[0].rumor_pubkey_matches_seal and
      not(s.kind444_seal_events[1].welcome_processing_permitted) and
      not(s.kind444_seal_events[2].welcome_processing_permitted) and
      not(s.kind444_seal_events[3].welcome_processing_permitted) and
      not(s.kind444_seal_events[4].welcome_processing_permitted) and
      not(s.kind444_seal_events[4].rumor_pubkey_matches_seal) and
      s.kind444_seal_events[0].seal_verified)

  run PropertyWitness_P_NOSTR_WELCOME_ADDRESSED_01 = init
    .then(attemptWelcomeAddressed(WelcomeAddressedChoices.nth(0)))
    .then(attemptWelcomeAddressed(WelcomeAddressedChoices.nth(1)))
    .expect(P_NOSTR_WELCOME_ADDRESSED_01 and
      NV_P_NOSTR_WELCOME_ADDRESSED_01 and
      s.welcome_addressed_events[0].welcome_accepted and
      not(s.welcome_addressed_events[0].welcome_rejected) and
      s.welcome_addressed_events[1].welcome_rejected and
      not(s.welcome_addressed_events[1].welcome_accepted) and
      s.welcome_addressed_events[0].welcome_accepted)

  run PropertyWitness_P_NOSTR_WELCOME_NONTARGET_01 = init
    .then(attemptWelcomeNontarget(WelcomeNontargetChoices.nth(0)))
    .then(attemptWelcomeNontarget(WelcomeNontargetChoices.nth(1)))
    .then(attemptWelcomeNontarget(WelcomeNontargetChoices.nth(2)))
    .then(attemptWelcomeNontarget(WelcomeNontargetChoices.nth(3)))
    .then(attemptWelcomeNontarget(WelcomeNontargetChoices.nth(4)))
    .then(attemptWelcomeNontarget(WelcomeNontargetChoices.nth(5)))
    .expect(P_NOSTR_WELCOME_NONTARGET_01 and
      NV_P_NOSTR_WELCOME_NONTARGET_01 and
      s.welcome_nontarget_events[0].addressed_to_this_device and
      s.welcome_nontarget_events[0].joins_through_it and
      not(s.welcome_nontarget_events[0].leaves_keypackages_untouched) and
      not(s.welcome_nontarget_events[1].addressed_to_this_device) and
      s.welcome_nontarget_events[1].leaves_keypackages_untouched and
      not(s.welcome_nontarget_events[1].treated_as_failed_join) and
      s.welcome_nontarget_events[2].addressed_to_this_device and
      not(s.welcome_nontarget_events[3].addressed_to_this_device) and
      s.welcome_nontarget_events[4].addressed_to_this_device and
      not(s.welcome_nontarget_events[5].addressed_to_this_device) and
      not(s.welcome_nontarget_events[5].prevents_own_delivery) and
      s.welcome_nontarget_events[1].leaves_keypackages_untouched)

  run PropertyWitness_P_NOSTR_WELCOME_REINIT_GUARD_01 = init
    .then(attemptWelcomeReinitGuard(WelcomeReinitGuardChoices.nth(0)))
    .then(attemptWelcomeReinitGuard(WelcomeReinitGuardChoices.nth(1)))
    .then(attemptWelcomeReinitGuard(WelcomeReinitGuardChoices.nth(2)))
    .then(attemptWelcomeReinitGuard(WelcomeReinitGuardChoices.nth(3)))
    .then(attemptWelcomeReinitGuard(WelcomeReinitGuardChoices.nth(4)))
    .expect(P_NOSTR_WELCOME_REINIT_GUARD_01 and
      NV_P_NOSTR_WELCOME_REINIT_GUARD_01 and
      s.welcome_reinit_guard_events[0].accepted and
      not(s.welcome_reinit_guard_events[0].rejected) and
      not(s.welcome_reinit_guard_events[1].accepted) and
      s.welcome_reinit_guard_events[1].rejected and
      s.welcome_reinit_guard_events[1].offer_and_private_keys_intact_on_reject and
      not(s.welcome_reinit_guard_events[1].guard_violation_accepted) and
      s.welcome_reinit_guard_events[2].accepted and
      s.welcome_reinit_guard_events[3].accepted and
      s.welcome_reinit_guard_events[4].accepted and
      s.welcome_reinit_guard_events[1].offer_and_private_keys_intact_on_reject)

  run PropertyWitness_P_NOSTR_PAIRING_01 = init
    .then(attemptPairing(PairingChoices.nth(0)))
    .then(attemptPairing(PairingChoices.nth(1)))
    .then(attemptPairing(PairingChoices.nth(2)))
    .then(attemptPairing(PairingChoices.nth(3)))
    .then(attemptPairing(PairingChoices.nth(4)))
    .expect(P_NOSTR_PAIRING_01 and NV_P_NOSTR_PAIRING_01 and
      s.pairing_events[0].is_pairing_message and
      s.pairing_events[0].pairing_message_accepted and
      not(s.pairing_events[0].pairing_rumor_dropped) and
      s.pairing_events[0].rumor_tags_ignored and
      s.pairing_events[1].pairing_rumor_dropped and
      not(s.pairing_events[1].pairing_message_accepted) and
      s.pairing_events[2].pairing_rumor_dropped and
      not(s.pairing_events[3].is_pairing_message) and
      not(s.pairing_events[4].is_pairing_message) and
      s.pairing_events[0].pairing_message_accepted)

  run PropertyWitness_P_NOSTR_PEEL_VALIDATION_01 = init
    .then(attemptPeelValidation(PeelValidationChoices.nth(0)))
    .then(attemptPeelValidation(PeelValidationChoices.nth(1)))
    .then(attemptPeelValidation(PeelValidationChoices.nth(2)))
    .expect(P_NOSTR_PEEL_VALIDATION_01 and NV_P_NOSTR_PEEL_VALIDATION_01 and
      s.peel_validation_events[0].peel_permitted and
      s.peel_validation_events[0].validates_shape_before_peeler and
      not(s.peel_validation_events[0].requires_inner_decode_before_parser) and
      not(s.peel_validation_events[1].peel_permitted) and
      not(s.peel_validation_events[2].requires_inner_decode_before_parser) and
      s.peel_validation_events[0].validates_shape_before_peeler)

  run PropertyWitness_P_NOSTR_PEEL_SHAPES_01 = init
    .then(attemptPeelShapes(PeelShapesChoices.nth(0)))
    .then(attemptPeelShapes(PeelShapesChoices.nth(1)))
    .then(attemptPeelShapes(PeelShapesChoices.nth(2)))
    .then(attemptPeelShapes(PeelShapesChoices.nth(3)))
    .then(attemptPeelShapes(PeelShapesChoices.nth(4)))
    .then(attemptPeelShapes(PeelShapesChoices.nth(5)))
    .expect(P_NOSTR_PEEL_SHAPES_01 and NV_P_NOSTR_PEEL_SHAPES_01 and
      s.peel_shapes_events[0].shape_rules_enforced_before_peel and
      s.peel_shapes_events[0].peel_input_permitted and
      s.peel_shapes_events[1].peel_input_permitted and
      s.peel_shapes_events[2].peel_input_permitted and
      not(s.peel_shapes_events[3].peel_input_permitted) and
      s.peel_shapes_events[3].pairing_wrap_kept and
      not(s.peel_shapes_events[3].dropped_as_unsupported_kind) and
      not(s.peel_shapes_events[4].shape_rules_enforced_before_peel) and
      not(s.peel_shapes_events[4].peel_input_permitted) and
      s.peel_shapes_events[5].pairing_wrap_kept and
      s.peel_shapes_events[3].pairing_wrap_kept)

  run PropertyWitness_P_NOSTR_DEDUP_01 = init
    .then(attemptDedup(DedupChoices.nth(0)))
    .then(attemptDedup(DedupChoices.nth(1)))
    .then(attemptDedup(DedupChoices.nth(2)))
    .then(attemptDedup(DedupChoices.nth(3)))
    .then(attemptDedup(DedupChoices.nth(4)))
    .expect(P_NOSTR_DEDUP_01 and NV_P_NOSTR_DEDUP_01 and
      not(s.dedup_events[0].nostr_event_id_is_dedup_id) and
      s.dedup_events[0].recovered_message_id_is_dedup_id and
      s.dedup_events[0].dedup_before_apply and
      s.dedup_events[0].redelivery_collapsed_to_duplicate and
      s.dedup_events[1].redelivery_collapsed_to_duplicate and
      not(s.dedup_events[2].recovered_message_id_is_dedup_id) and
      not(s.dedup_events[2].redelivery_collapsed_to_duplicate) and
      not(s.dedup_events[3].redelivery_collapsed_to_duplicate) and
      not(s.dedup_events[4].nostr_event_id_is_dedup_id) and
      s.dedup_events[1].redelivery_collapsed_to_duplicate)

  run PropertyWitness_P_NOSTR_ORDER_EVIDENCE_01 = init
    .then(attemptOrderEvidence(OrderEvidenceChoices.nth(0)))
    .then(attemptOrderEvidence(OrderEvidenceChoices.nth(1)))
    .then(attemptOrderEvidence(OrderEvidenceChoices.nth(2)))
    .then(attemptOrderEvidence(OrderEvidenceChoices.nth(3)))
    .then(attemptOrderEvidence(OrderEvidenceChoices.nth(4)))
    .then(attemptOrderEvidence(OrderEvidenceChoices.nth(5)))
    .expect(P_NOSTR_ORDER_EVIDENCE_01 and NV_P_NOSTR_ORDER_EVIDENCE_01 and
      not(s.order_evidence_events[0].chooses_group_state) and
      s.order_evidence_events[0].fetch_hint_only and
      not(s.order_evidence_events[3].chooses_group_state) and
      not(s.order_evidence_events[4].chooses_group_state) and
      not(s.order_evidence_events[5].chooses_group_state) and
      s.order_evidence_events[3].fetch_hint_only)
}
