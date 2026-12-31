// Encrypted media v2 properties over the recorded event-template slice.
// Each predicate is an independent restatement of the cited
// features/encrypted-media.md clauses; it does not call the model's decision
// helpers.
module encrypted_media_properties {
  import types.* from "../protocol/types"
  import encrypted_media.* from "../protocol/encrypted_media"

  // P-EM-MULTI-ATTACHMENT-01. features/encrypted-media.md L31: media messages
  // are regular kind-9 chat app events; L34: each attachment is one ordered
  // imeta tag; L35: a message MAY contain multiple imeta tags.
  val P_EM_MULTI_ATTACHMENT_01 = s.multi_attachment_events.indices().forall(i => {
    val e = s.multi_attachment_events[i]
    val x = e.input
    and {
      e.message_with_imeta_permitted == (x.message_is_kind9 and x.imeta_tag_count >= 1),
      e.multiple_imeta_tags_permitted == (x.message_is_kind9 and x.imeta_tag_count >= 2),
      (x.message_is_kind9 and x.imeta_tag_count >= 1) implies e.message_with_imeta_permitted,
      (x.message_is_kind9 and x.imeta_tag_count >= 2) implies e.multiple_imeta_tags_permitted,
      (not(x.message_is_kind9) or x.imeta_tag_count <= 0) implies not(e.message_with_imeta_permitted),
      (not(x.message_is_kind9) or x.imeta_tag_count <= 1) implies not(e.multiple_imeta_tags_permitted)
    }
  })

  val NV_P_EM_MULTI_ATTACHMENT_01 = s.multi_attachment_events.indices().exists(i => {
    val e = s.multi_attachment_events[i]
    val x = e.input
    or {
      (x.message_is_kind9 and x.imeta_tag_count >= 2 and
        e.multiple_imeta_tags_permitted and e.message_with_imeta_permitted),
      (x.message_is_kind9 and x.imeta_tag_count <= 0 and
        not(e.message_with_imeta_permitted)),
      (not(x.message_is_kind9) and not(e.message_with_imeta_permitted) and
        not(e.multiple_imeta_tags_permitted))
    }
  })

  // P-EM-LOCATOR-HASH-01. features/encrypted-media.md L59-L60/1: for Blossom,
  // clients SHOULD verify that any content hash encoded in the locator URL
  // matches ciphertext_sha256.
  val P_EM_LOCATOR_HASH_01 = s.locator_hash_events.indices().forall(i => {
    val e = s.locator_hash_events[i]
    val x = e.input
    val verificationRule = x.client_verifies_encoded_hash
    val mismatchRule = x.locator_url_contains_hash and x.client_verifies_encoded_hash and
      not(x.encoded_hash_matches_ciphertext)
    and {
      e.locator_hash_verification_performed == verificationRule,
      e.locator_hash_mismatch_detected == mismatchRule,
      x.client_verifies_encoded_hash implies e.locator_hash_verification_performed,
      not(x.client_verifies_encoded_hash) implies not(e.locator_hash_verification_performed),
      (x.locator_url_contains_hash and x.client_verifies_encoded_hash and
        not(x.encoded_hash_matches_ciphertext)) implies e.locator_hash_mismatch_detected,
      (x.encoded_hash_matches_ciphertext or not(x.locator_url_contains_hash)) implies
        not(e.locator_hash_mismatch_detected)
    }
  })

  val NV_P_EM_LOCATOR_HASH_01 = s.locator_hash_events.indices().exists(i => {
    val e = s.locator_hash_events[i]
    val x = e.input
    or {
      (x.locator_url_contains_hash and x.client_verifies_encoded_hash and
        not(x.encoded_hash_matches_ciphertext) and e.locator_hash_mismatch_detected and
        e.locator_hash_verification_performed),
      (x.locator_url_contains_hash and x.client_verifies_encoded_hash and
        x.encoded_hash_matches_ciphertext and not(e.locator_hash_mismatch_detected)),
      (not(x.client_verifies_encoded_hash) and
        not(e.locator_hash_verification_performed) and not(e.locator_hash_mismatch_detected))
    }
  })

  // P-EM-SECRET-HANDLING-01. features/encrypted-media.md L114/1: media_secret
  // is key material and clients MUST NOT publish, transmit, log, or expose it
  // in diagnostics; L114-L115/2: a file_key MUST NOT be logged or exposed in
  // diagnostics; L115-L117/3: a client MAY send a file_key, never media_secret,
  // to the devices of its own account in a history bundle, and MUST NOT send it
  // anywhere else; L115-L117/3.2: never send media_secret.
  val P_EM_SECRET_HANDLING_01 = s.secret_handling_events.indices().forall(i => {
    val e = s.secret_handling_events[i]
    val x = e.input
    val ownHistoryBundle = x.handling_operation == "history_bundle_own_devices"
    val isFileKey = x.secret_kind == "file_key"
    and {
      not(e.media_secret_transmission_permitted),
      not(e.secret_exposed_in_log_or_diagnostics),
      not(e.secret_transmitted_elsewhere),
      (isFileKey and ownHistoryBundle) implies e.file_key_own_history_bundle_permitted,
      (not(isFileKey) or not(ownHistoryBundle)) implies
        not(e.file_key_own_history_bundle_permitted),
      (x.secret_kind != "file_key") implies not(e.media_secret_transmission_permitted),
      (x.handling_operation == "log" or x.handling_operation == "diagnostics") implies
        not(e.secret_exposed_in_log_or_diagnostics),
      (x.handling_operation == "publish" or
        x.handling_operation == "transfer_non_own_device") implies
        not(e.secret_transmitted_elsewhere)
    }
  })

  val NV_P_EM_SECRET_HANDLING_01 = s.secret_handling_events.indices().exists(i => {
    val e = s.secret_handling_events[i]
    val x = e.input
    or {
      (x.secret_kind == "file_key" and
        x.handling_operation == "history_bundle_own_devices" and
        e.file_key_own_history_bundle_permitted),
      (x.secret_kind == "media_secret" and
        x.handling_operation == "history_bundle_own_devices" and
        not(e.file_key_own_history_bundle_permitted) and
        not(e.media_secret_transmission_permitted)),
      (x.handling_operation == "log" and
        not(e.secret_exposed_in_log_or_diagnostics) and
        not(e.file_key_own_history_bundle_permitted))
    }
  })

  // P-EM-NONCE-01. features/encrypted-media.md L134-L135/1: for every
  // encryption operation the producer MUST sample a fresh, independent,
  // uniformly random 12-byte nonce with a CSPRNG; L134-L135/1.2: MUST NOT
  // knowingly reuse a nonce with the same file_key.
  val P_EM_NONCE_01 = s.nonce_events.indices().forall(i => {
    val e = s.nonce_events[i]
    val x = e.input
    val compliantRule = if (x.is_encryption_operation)
      x.nonce_sampled_fresh_uniform_csprng and x.nonce_length_12_bytes and
        not(x.nonce_reused_with_same_file_key)
    else true
    and {
      e.producer_nonce_compliant == compliantRule,
      e.reused_nonce_with_same_keystream_key == x.nonce_reused_with_same_file_key,
      (x.is_encryption_operation and x.nonce_sampled_fresh_uniform_csprng and
        x.nonce_length_12_bytes and not(x.nonce_reused_with_same_file_key)) implies
        e.producer_nonce_compliant,
      (x.is_encryption_operation and x.nonce_reused_with_same_file_key) implies
        not(e.producer_nonce_compliant),
      (x.is_encryption_operation and not(x.nonce_sampled_fresh_uniform_csprng)) implies
        not(e.producer_nonce_compliant),
      (x.is_encryption_operation and not(x.nonce_length_12_bytes)) implies
        not(e.producer_nonce_compliant),
      x.nonce_reused_with_same_file_key implies e.reused_nonce_with_same_keystream_key
    }
  })

  val NV_P_EM_NONCE_01 = s.nonce_events.indices().exists(i => {
    val e = s.nonce_events[i]
    val x = e.input
    or {
      (x.is_encryption_operation and x.nonce_sampled_fresh_uniform_csprng and
        x.nonce_length_12_bytes and not(x.nonce_reused_with_same_file_key) and
        e.producer_nonce_compliant),
      (x.is_encryption_operation and x.nonce_reused_with_same_file_key and
        not(e.producer_nonce_compliant) and e.reused_nonce_with_same_keystream_key),
      (x.is_encryption_operation and not(x.nonce_sampled_fresh_uniform_csprng) and
        not(e.producer_nonce_compliant)),
      (not(x.is_encryption_operation) and e.producer_nonce_compliant)
    }
  })

  // P-EM-VALIDATION-01. features/encrypted-media.md L146-L147/1: a receiver
  // MUST reject a reference when its authenticated fields are malformed or it
  // fails a reference-level locator rule; L147-L147/2: MUST reject if the
  // listed conditions hold (modeled by malformed/missing/locator defects);
  // L159-L161/3: MUST reject a duplicate single-occurrence field rather than
  // picking a first or last occurrence; L166-L167/4: rejection is
  // attachment-local and MUST NOT invalidate or drop the carrying app payload,
  // its caption, or any other valid attachment.
  val P_EM_VALIDATION_01 = s.validation_events.indices().forall(i => {
    val e = s.validation_events[i]
    val x = e.input
    val hasDefect = x.malformed_fields or x.fails_reference_locator_rule or
      x.missing_required_field or x.duplicate_single_occurrence_field
    and {
      e.reference_rejected == hasDefect,
      e.duplicate_rejected == x.duplicate_single_occurrence_field,
      (x.malformed_fields or x.fails_reference_locator_rule or
        x.missing_required_field or x.duplicate_single_occurrence_field) implies
        e.reference_rejected,
      x.duplicate_single_occurrence_field implies e.duplicate_rejected,
      (not(x.malformed_fields) and not(x.fails_reference_locator_rule) and
        not(x.missing_required_field) and
        not(x.duplicate_single_occurrence_field)) implies
        not(e.reference_rejected),
      e.carrying_payload_retained,
      e.caption_retained,
      e.other_valid_attachment_retained,
      hasDefect implies
        (e.carrying_payload_retained and e.caption_retained and
          e.other_valid_attachment_retained)
    }
  })

  val NV_P_EM_VALIDATION_01 = s.validation_events.indices().exists(i => {
    val e = s.validation_events[i]
    val x = e.input
    or {
      (x.duplicate_single_occurrence_field and e.reference_rejected and
        e.duplicate_rejected),
      (x.malformed_fields and e.reference_rejected and
        e.carrying_payload_retained and e.caption_retained),
      (not(x.malformed_fields) and not(x.fails_reference_locator_rule) and
        not(x.missing_required_field) and not(x.duplicate_single_occurrence_field) and
        not(e.reference_rejected) and e.other_valid_attachment_retained)
    }
  })

  // P-EM-FETCH-AVAILABILITY-01. features/encrypted-media.md L169-L171/5: after
  // a reference passes checks, any fetch, ciphertext-hash, decryption,
  // plaintext-hash, or application-policy failure makes the attachment
  // unavailable and MUST NOT retroactively invalidate the reference or its
  // carrying app payload; L181-L182/6: an out-of-policy or unsupported locator
  // MUST NOT invalidate the media reference; L181-L182/6.2: MUST NOT
  // invalidate or drop the containing message.
  val P_EM_FETCH_AVAILABILITY_01 = s.fetch_availability_events.indices().forall(i => {
    val e = s.fetch_availability_events[i]
    val x = e.input
    val availableRule = x.failure_kind == "none" and not(x.locator_out_of_policy) and
      not(x.locator_kind_unsupported)
    and {
      e.attachment_available == availableRule,
      (x.failure_kind != "none") implies not(e.attachment_available),
      x.locator_out_of_policy implies not(e.attachment_available),
      x.locator_kind_unsupported implies not(e.attachment_available),
      (x.failure_kind == "none" and not(x.locator_out_of_policy) and
        not(x.locator_kind_unsupported)) implies e.attachment_available,
      not(e.reference_invalidated),
      not(e.carrying_payload_dropped),
      not(e.containing_message_dropped),
      (x.failure_kind != "none" or x.locator_out_of_policy or
        x.locator_kind_unsupported) implies
        (not(e.reference_invalidated) and not(e.carrying_payload_dropped) and
          not(e.containing_message_dropped))
    }
  })

  val NV_P_EM_FETCH_AVAILABILITY_01 = s.fetch_availability_events.indices().exists(i => {
    val e = s.fetch_availability_events[i]
    val x = e.input
    or {
      (x.failure_kind == "none" and not(x.locator_out_of_policy) and
        not(x.locator_kind_unsupported) and e.attachment_available),
      (x.failure_kind != "none" and not(e.attachment_available) and
        not(e.reference_invalidated) and not(e.containing_message_dropped)),
      (x.locator_out_of_policy and not(e.attachment_available) and
        not(e.reference_invalidated) and not(e.carrying_payload_dropped)),
      (x.locator_kind_unsupported and not(e.attachment_available) and
        not(e.containing_message_dropped))
    }
  })

  run PropertyWitness_P_EM_MULTI_ATTACHMENT_01 = init
    .then(attemptMultiAttachment(MultiAttachmentChoices.nth(0)))
    .then(attemptMultiAttachment(MultiAttachmentChoices.nth(1)))
    .then(attemptMultiAttachment(MultiAttachmentChoices.nth(2)))
    .then(attemptMultiAttachment(MultiAttachmentChoices.nth(3)))
    .then(attemptMultiAttachment(MultiAttachmentChoices.nth(4)))
    .expect(P_EM_MULTI_ATTACHMENT_01 and NV_P_EM_MULTI_ATTACHMENT_01 and
      s.multi_attachment_events[0].message_with_imeta_permitted and
      not(s.multi_attachment_events[0].multiple_imeta_tags_permitted) and
      s.multi_attachment_events[1].multiple_imeta_tags_permitted and
      s.multi_attachment_events[2].multiple_imeta_tags_permitted and
      not(s.multi_attachment_events[3].message_with_imeta_permitted) and
      not(s.multi_attachment_events[4].multiple_imeta_tags_permitted) and
      s.multi_attachment_events[2].multiple_imeta_tags_permitted)

  run PropertyWitness_P_EM_LOCATOR_HASH_01 = init
    .then(attemptLocatorHash(LocatorHashChoices.nth(0)))
    .then(attemptLocatorHash(LocatorHashChoices.nth(1)))
    .then(attemptLocatorHash(LocatorHashChoices.nth(2)))
    .then(attemptLocatorHash(LocatorHashChoices.nth(3)))
    .expect(P_EM_LOCATOR_HASH_01 and NV_P_EM_LOCATOR_HASH_01 and
      s.locator_hash_events[0].locator_hash_verification_performed and
      not(s.locator_hash_events[0].locator_hash_mismatch_detected) and
      s.locator_hash_events[1].locator_hash_verification_performed and
      s.locator_hash_events[1].locator_hash_mismatch_detected and
      not(s.locator_hash_events[2].locator_hash_verification_performed) and
      s.locator_hash_events[3].locator_hash_verification_performed and
      not(s.locator_hash_events[3].locator_hash_mismatch_detected) and
      s.locator_hash_events[1].locator_hash_mismatch_detected)

  run PropertyWitness_P_EM_SECRET_HANDLING_01 = init
    .then(attemptSecretHandling(SecretHandlingChoices.nth(0)))
    .then(attemptSecretHandling(SecretHandlingChoices.nth(1)))
    .then(attemptSecretHandling(SecretHandlingChoices.nth(2)))
    .then(attemptSecretHandling(SecretHandlingChoices.nth(3)))
    .then(attemptSecretHandling(SecretHandlingChoices.nth(4)))
    .then(attemptSecretHandling(SecretHandlingChoices.nth(5)))
    .then(attemptSecretHandling(SecretHandlingChoices.nth(6)))
    .then(attemptSecretHandling(SecretHandlingChoices.nth(7)))
    .expect(P_EM_SECRET_HANDLING_01 and NV_P_EM_SECRET_HANDLING_01 and
      s.secret_handling_events[0].file_key_own_history_bundle_permitted and
      not(s.secret_handling_events[1].file_key_own_history_bundle_permitted) and
      not(s.secret_handling_events[2].secret_exposed_in_log_or_diagnostics) and
      not(s.secret_handling_events[3].secret_exposed_in_log_or_diagnostics) and
      not(s.secret_handling_events[4].secret_transmitted_elsewhere) and
      not(s.secret_handling_events[5].secret_transmitted_elsewhere) and
      not(s.secret_handling_events[6].secret_transmitted_elsewhere) and
      not(s.secret_handling_events[7].secret_transmitted_elsewhere) and
      s.secret_handling_events[0].file_key_own_history_bundle_permitted)

  run PropertyWitness_P_EM_NONCE_01 = init
    .then(attemptNonce(NonceChoices.nth(0)))
    .then(attemptNonce(NonceChoices.nth(1)))
    .then(attemptNonce(NonceChoices.nth(2)))
    .then(attemptNonce(NonceChoices.nth(3)))
    .then(attemptNonce(NonceChoices.nth(4)))
    .expect(P_EM_NONCE_01 and NV_P_EM_NONCE_01 and
      s.nonce_events[0].producer_nonce_compliant and
      not(s.nonce_events[1].producer_nonce_compliant) and
      not(s.nonce_events[2].producer_nonce_compliant) and
      s.nonce_events[2].reused_nonce_with_same_keystream_key and
      not(s.nonce_events[3].producer_nonce_compliant) and
      s.nonce_events[4].producer_nonce_compliant and
      s.nonce_events[4].producer_nonce_compliant)

  run PropertyWitness_P_EM_VALIDATION_01 = init
    .then(attemptValidation(ValidationChoices.nth(0)))
    .then(attemptValidation(ValidationChoices.nth(1)))
    .then(attemptValidation(ValidationChoices.nth(2)))
    .then(attemptValidation(ValidationChoices.nth(3)))
    .then(attemptValidation(ValidationChoices.nth(4)))
    .expect(P_EM_VALIDATION_01 and NV_P_EM_VALIDATION_01 and
      not(s.validation_events[0].reference_rejected) and
      s.validation_events[1].reference_rejected and
      s.validation_events[2].reference_rejected and
      s.validation_events[3].reference_rejected and
      s.validation_events[4].reference_rejected and
      s.validation_events[4].duplicate_rejected and
      s.validation_events[4].carrying_payload_retained and
      s.validation_events[4].caption_retained and
      s.validation_events[4].other_valid_attachment_retained and
      s.validation_events[4].duplicate_rejected)

  run PropertyWitness_P_EM_FETCH_AVAILABILITY_01 = init
    .then(attemptFetchAvailability(FetchAvailabilityChoices.nth(0)))
    .then(attemptFetchAvailability(FetchAvailabilityChoices.nth(1)))
    .then(attemptFetchAvailability(FetchAvailabilityChoices.nth(2)))
    .then(attemptFetchAvailability(FetchAvailabilityChoices.nth(3)))
    .then(attemptFetchAvailability(FetchAvailabilityChoices.nth(4)))
    .then(attemptFetchAvailability(FetchAvailabilityChoices.nth(5)))
    .then(attemptFetchAvailability(FetchAvailabilityChoices.nth(6)))
    .then(attemptFetchAvailability(FetchAvailabilityChoices.nth(7)))
    .expect(P_EM_FETCH_AVAILABILITY_01 and NV_P_EM_FETCH_AVAILABILITY_01 and
      s.fetch_availability_events[0].attachment_available and
      not(s.fetch_availability_events[1].attachment_available) and
      not(s.fetch_availability_events[2].attachment_available) and
      not(s.fetch_availability_events[3].attachment_available) and
      not(s.fetch_availability_events[4].attachment_available) and
      not(s.fetch_availability_events[5].attachment_available) and
      not(s.fetch_availability_events[6].attachment_available) and
      not(s.fetch_availability_events[7].attachment_available) and
      not(s.fetch_availability_events[6].reference_invalidated) and
      not(s.fetch_availability_events[6].containing_message_dropped) and
      s.fetch_availability_events[0].attachment_available)
}
