// Encrypted media v2 feature: multi-attachment messages, locator hash
// verification, key-material secrecy and export, nonce generation, reference
// validation and fetch-availability independence.
// Upstream: spec-source/features/encrypted-media.md L35-182.
module encrypted_media {
  import types.* from "./types"

  type MultiAttachmentInput = {
    message_is_kind9: bool,
    imeta_tag_count: int
  }
  type MultiAttachmentEvent = {
    input: MultiAttachmentInput,
    message_with_imeta_permitted: bool,
    multiple_imeta_tags_permitted: bool
  }

  type LocatorHashInput = {
    locator_url_contains_hash: bool,
    encoded_hash_matches_ciphertext: bool,
    client_verifies_encoded_hash: bool
  }
  type LocatorHashEvent = {
    input: LocatorHashInput,
    locator_hash_verification_performed: bool,
    locator_hash_mismatch_detected: bool
  }

  type SecretHandlingInput = {
    secret_kind: str,
    handling_operation: str
  }
  type SecretHandlingEvent = {
    input: SecretHandlingInput,
    media_secret_transmission_permitted: bool,
    file_key_own_history_bundle_permitted: bool,
    secret_exposed_in_log_or_diagnostics: bool,
    secret_transmitted_elsewhere: bool
  }

  type NonceInput = {
    is_encryption_operation: bool,
    nonce_sampled_fresh_uniform_csprng: bool,
    nonce_length_12_bytes: bool,
    nonce_reused_with_same_file_key: bool
  }
  type NonceEvent = {
    input: NonceInput,
    producer_nonce_compliant: bool,
    reused_nonce_with_same_keystream_key: bool
  }

  type ValidationInput = {
    malformed_fields: bool,
    fails_reference_locator_rule: bool,
    missing_required_field: bool,
    duplicate_single_occurrence_field: bool
  }
  type ValidationEvent = {
    input: ValidationInput,
    reference_rejected: bool,
    duplicate_rejected: bool,
    carrying_payload_retained: bool,
    caption_retained: bool,
    other_valid_attachment_retained: bool
  }

  type FetchAvailabilityInput = {
    failure_kind: str,
    locator_out_of_policy: bool,
    locator_kind_unsupported: bool
  }
  type FetchAvailabilityEvent = {
    input: FetchAvailabilityInput,
    attachment_available: bool,
    reference_invalidated: bool,
    carrying_payload_dropped: bool,
    containing_message_dropped: bool
  }

  type EncryptedMediaState = {
    multi_attachment_events: List[MultiAttachmentEvent],
    locator_hash_events: List[LocatorHashEvent],
    secret_handling_events: List[SecretHandlingEvent],
    nonce_events: List[NonceEvent],
    validation_events: List[ValidationEvent],
    fetch_availability_events: List[FetchAvailabilityEvent]
  }

  var s: EncryptedMediaState

  // ---- model decision helpers (properties do not call these) ----

  pure def messageWithImetaPermittedRule(x: MultiAttachmentInput): bool =
    x.message_is_kind9 and x.imeta_tag_count >= 1
  pure def multipleImetaTagsPermittedRule(x: MultiAttachmentInput): bool =
    x.message_is_kind9 and x.imeta_tag_count >= 2

  pure def locatorHashVerificationPerformedRule(x: LocatorHashInput): bool =
    x.client_verifies_encoded_hash
  pure def locatorHashMismatchDetectedRule(x: LocatorHashInput): bool =
    x.locator_url_contains_hash and x.client_verifies_encoded_hash and
      not(x.encoded_hash_matches_ciphertext)

  pure def mediaSecretTransmissionPermittedRule(x: SecretHandlingInput): bool = false
  pure def fileKeyOwnHistoryBundlePermittedRule(x: SecretHandlingInput): bool =
    x.secret_kind == "file_key" and x.handling_operation == "history_bundle_own_devices"
  pure def secretExposedInLogOrDiagnosticsRule(x: SecretHandlingInput): bool = false
  pure def secretTransmittedElsewhereRule(x: SecretHandlingInput): bool = false

  pure def producerNonceCompliantRule(x: NonceInput): bool =
    if (x.is_encryption_operation)
      x.nonce_sampled_fresh_uniform_csprng and x.nonce_length_12_bytes and
        not(x.nonce_reused_with_same_file_key)
    else true
  pure def reusedNonceRule(x: NonceInput): bool =
    x.nonce_reused_with_same_file_key

  pure def referenceRejectedRule(x: ValidationInput): bool =
    x.malformed_fields or x.fails_reference_locator_rule or
      x.missing_required_field or x.duplicate_single_occurrence_field
  pure def duplicateRejectedRule(x: ValidationInput): bool =
    x.duplicate_single_occurrence_field
  pure def carryingPayloadRetainedRule(x: ValidationInput): bool = true
  pure def captionRetainedRule(x: ValidationInput): bool = true
  pure def otherValidAttachmentRetainedRule(x: ValidationInput): bool = true

  pure def attachmentAvailableRule(x: FetchAvailabilityInput): bool =
    x.failure_kind == "none" and not(x.locator_out_of_policy) and
      not(x.locator_kind_unsupported)
  pure def referenceInvalidatedRule(x: FetchAvailabilityInput): bool = false
  pure def carryingPayloadDroppedRule(x: FetchAvailabilityInput): bool = false
  pure def containingMessageDroppedRule(x: FetchAvailabilityInput): bool = false

  // ---- finite choice templates ----

  pure val MultiAttachmentChoices: List[MultiAttachmentInput] = List(
    { message_is_kind9: true, imeta_tag_count: 1 },
    { message_is_kind9: true, imeta_tag_count: 2 },
    { message_is_kind9: true, imeta_tag_count: 3 },
    { message_is_kind9: true, imeta_tag_count: 0 },
    { message_is_kind9: false, imeta_tag_count: 2 }
  )

  pure val LocatorHashChoices: List[LocatorHashInput] = List(
    { locator_url_contains_hash: true, encoded_hash_matches_ciphertext: true, client_verifies_encoded_hash: true },
    { locator_url_contains_hash: true, encoded_hash_matches_ciphertext: false, client_verifies_encoded_hash: true },
    { locator_url_contains_hash: false, encoded_hash_matches_ciphertext: false, client_verifies_encoded_hash: false },
    { locator_url_contains_hash: false, encoded_hash_matches_ciphertext: true, client_verifies_encoded_hash: true }
  )

  pure val SecretHandlingChoices: List[SecretHandlingInput] = List(
    { secret_kind: "file_key", handling_operation: "history_bundle_own_devices" },
    { secret_kind: "media_secret", handling_operation: "history_bundle_own_devices" },
    { secret_kind: "file_key", handling_operation: "log" },
    { secret_kind: "media_secret", handling_operation: "diagnostics" },
    { secret_kind: "file_key", handling_operation: "publish" },
    { secret_kind: "media_secret", handling_operation: "transfer_non_own_device" },
    { secret_kind: "file_key", handling_operation: "transfer_non_own_device" },
    { secret_kind: "media_secret", handling_operation: "publish" }
  )

  pure val NonceChoices: List[NonceInput] = List(
    { is_encryption_operation: true, nonce_sampled_fresh_uniform_csprng: true, nonce_length_12_bytes: true, nonce_reused_with_same_file_key: false },
    { is_encryption_operation: true, nonce_sampled_fresh_uniform_csprng: false, nonce_length_12_bytes: true, nonce_reused_with_same_file_key: false },
    { is_encryption_operation: true, nonce_sampled_fresh_uniform_csprng: true, nonce_length_12_bytes: true, nonce_reused_with_same_file_key: true },
    { is_encryption_operation: true, nonce_sampled_fresh_uniform_csprng: true, nonce_length_12_bytes: false, nonce_reused_with_same_file_key: false },
    { is_encryption_operation: false, nonce_sampled_fresh_uniform_csprng: false, nonce_length_12_bytes: false, nonce_reused_with_same_file_key: false }
  )

  pure val ValidationChoices: List[ValidationInput] = List(
    { malformed_fields: false, fails_reference_locator_rule: false, missing_required_field: false, duplicate_single_occurrence_field: false },
    { malformed_fields: true, fails_reference_locator_rule: false, missing_required_field: false, duplicate_single_occurrence_field: false },
    { malformed_fields: false, fails_reference_locator_rule: true, missing_required_field: false, duplicate_single_occurrence_field: false },
    { malformed_fields: false, fails_reference_locator_rule: false, missing_required_field: true, duplicate_single_occurrence_field: false },
    { malformed_fields: false, fails_reference_locator_rule: false, missing_required_field: false, duplicate_single_occurrence_field: true }
  )

  pure val FetchAvailabilityChoices: List[FetchAvailabilityInput] = List(
    { failure_kind: "none", locator_out_of_policy: false, locator_kind_unsupported: false },
    { failure_kind: "fetch_failed", locator_out_of_policy: false, locator_kind_unsupported: false },
    { failure_kind: "ciphertext_hash_mismatch", locator_out_of_policy: false, locator_kind_unsupported: false },
    { failure_kind: "decryption_failed", locator_out_of_policy: false, locator_kind_unsupported: false },
    { failure_kind: "plaintext_hash_mismatch", locator_out_of_policy: false, locator_kind_unsupported: false },
    { failure_kind: "application_policy_rejected", locator_out_of_policy: false, locator_kind_unsupported: false },
    { failure_kind: "none", locator_out_of_policy: true, locator_kind_unsupported: false },
    { failure_kind: "none", locator_out_of_policy: false, locator_kind_unsupported: true }
  )

  action init = all {
    s' = {
      multi_attachment_events: List(), locator_hash_events: List(),
      secret_handling_events: List(), nonce_events: List(),
      validation_events: List(), fetch_availability_events: List()
    }
  }

  action attemptMultiAttachment(x: MultiAttachmentInput): bool = {
    val ev: MultiAttachmentEvent = {
      input: x,
      message_with_imeta_permitted: messageWithImetaPermittedRule(x),
      multiple_imeta_tags_permitted: multipleImetaTagsPermittedRule(x)
    }
    all { s' = s.with("multi_attachment_events", s.multi_attachment_events.append(ev)) }
  }

  action attemptLocatorHash(x: LocatorHashInput): bool = {
    val ev: LocatorHashEvent = {
      input: x,
      locator_hash_verification_performed: locatorHashVerificationPerformedRule(x),
      locator_hash_mismatch_detected: locatorHashMismatchDetectedRule(x)
    }
    all { s' = s.with("locator_hash_events", s.locator_hash_events.append(ev)) }
  }

  action attemptSecretHandling(x: SecretHandlingInput): bool = {
    val ev: SecretHandlingEvent = {
      input: x,
      media_secret_transmission_permitted: mediaSecretTransmissionPermittedRule(x),
      file_key_own_history_bundle_permitted: fileKeyOwnHistoryBundlePermittedRule(x),
      secret_exposed_in_log_or_diagnostics: secretExposedInLogOrDiagnosticsRule(x),
      secret_transmitted_elsewhere: secretTransmittedElsewhereRule(x)
    }
    all { s' = s.with("secret_handling_events", s.secret_handling_events.append(ev)) }
  }

  action attemptNonce(x: NonceInput): bool = {
    val ev: NonceEvent = {
      input: x,
      producer_nonce_compliant: producerNonceCompliantRule(x),
      reused_nonce_with_same_keystream_key: reusedNonceRule(x)
    }
    all { s' = s.with("nonce_events", s.nonce_events.append(ev)) }
  }

  action attemptValidation(x: ValidationInput): bool = {
    val ev: ValidationEvent = {
      input: x,
      reference_rejected: referenceRejectedRule(x),
      duplicate_rejected: duplicateRejectedRule(x),
      carrying_payload_retained: carryingPayloadRetainedRule(x),
      caption_retained: captionRetainedRule(x),
      other_valid_attachment_retained: otherValidAttachmentRetainedRule(x)
    }
    all { s' = s.with("validation_events", s.validation_events.append(ev)) }
  }

  action attemptFetchAvailability(x: FetchAvailabilityInput): bool = {
    val ev: FetchAvailabilityEvent = {
      input: x,
      attachment_available: attachmentAvailableRule(x),
      reference_invalidated: referenceInvalidatedRule(x),
      carrying_payload_dropped: carryingPayloadDroppedRule(x),
      containing_message_dropped: containingMessageDroppedRule(x)
    }
    all { s' = s.with("fetch_availability_events", s.fetch_availability_events.append(ev)) }
  }

  action randomMultiAttachment = {
    nondet i = 0.to(MultiAttachmentChoices.length() - 1).oneOf()
    all { attemptMultiAttachment(MultiAttachmentChoices.nth(i)) }
  }
  action randomLocatorHash = {
    nondet i = 0.to(LocatorHashChoices.length() - 1).oneOf()
    all { attemptLocatorHash(LocatorHashChoices.nth(i)) }
  }
  action randomSecretHandling = {
    nondet i = 0.to(SecretHandlingChoices.length() - 1).oneOf()
    all { attemptSecretHandling(SecretHandlingChoices.nth(i)) }
  }
  action randomNonce = {
    nondet i = 0.to(NonceChoices.length() - 1).oneOf()
    all { attemptNonce(NonceChoices.nth(i)) }
  }
  action randomValidation = {
    nondet i = 0.to(ValidationChoices.length() - 1).oneOf()
    all { attemptValidation(ValidationChoices.nth(i)) }
  }
  action randomFetchAvailability = {
    nondet i = 0.to(FetchAvailabilityChoices.length() - 1).oneOf()
    all { attemptFetchAvailability(FetchAvailabilityChoices.nth(i)) }
  }

  action step = any {
    randomMultiAttachment, randomLocatorHash, randomSecretHandling,
    randomNonce, randomValidation, randomFetchAvailability
  }
}
