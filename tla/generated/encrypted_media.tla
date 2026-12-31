---------------------------- MODULE encrypted_media ----------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (({ imeta_tag_count: Int, message_is_kind9: Bool }) => Bool);
*)
multipleImetaTagsPermittedRule(x_111) ==
  x_111["message_is_kind9"] /\ x_111["imeta_tag_count"] >= 2

(*
  @type: (({ client_verifies_encoded_hash: Bool, encoded_hash_matches_ciphertext: Bool, locator_url_contains_hash: Bool }) => Bool);
*)
locatorHashVerificationPerformedRule(x_119) ==
  x_119["client_verifies_encoded_hash"]

(*
  @type: (({ client_verifies_encoded_hash: Bool, encoded_hash_matches_ciphertext: Bool, locator_url_contains_hash: Bool }) => Bool);
*)
locatorHashMismatchDetectedRule(x_136) ==
  (x_136["locator_url_contains_hash"] /\ x_136["client_verifies_encoded_hash"])
    /\ ~(x_136["encoded_hash_matches_ciphertext"])

(*
  @type: (({ handling_operation: Str, secret_kind: Str }) => Bool);
*)
mediaSecretTransmissionPermittedRule(x_142) == FALSE

(*
  @type: (({ handling_operation: Str, secret_kind: Str }) => Bool);
*)
fileKeyOwnHistoryBundlePermittedRule(x_158) ==
  x_158["secret_kind"] = "file_key"
    /\ x_158["handling_operation"] = "history_bundle_own_devices"

(*
  @type: (({ handling_operation: Str, secret_kind: Str }) => Bool);
*)
secretExposedInLogOrDiagnosticsRule(x_164) == FALSE

(*
  @type: (({ handling_operation: Str, secret_kind: Str }) => Bool);
*)
secretTransmittedElsewhereRule(x_170) == FALSE

(*
  @type: (({ is_encryption_operation: Bool, nonce_length_12_bytes: Bool, nonce_reused_with_same_file_key: Bool, nonce_sampled_fresh_uniform_csprng: Bool }) => Bool);
*)
producerNonceCompliantRule(x_192) ==
  IF x_192["is_encryption_operation"]
  THEN (x_192["nonce_sampled_fresh_uniform_csprng"]
      /\ x_192["nonce_length_12_bytes"])
    /\ ~(x_192["nonce_reused_with_same_file_key"])
  ELSE TRUE

(*
  @type: (({ is_encryption_operation: Bool, nonce_length_12_bytes: Bool, nonce_reused_with_same_file_key: Bool, nonce_sampled_fresh_uniform_csprng: Bool }) => Bool);
*)
reusedNonceRule(x_200) == x_200["nonce_reused_with_same_file_key"]

(*
  @type: (({ duplicate_single_occurrence_field: Bool, fails_reference_locator_rule: Bool, malformed_fields: Bool, missing_required_field: Bool }) => Bool);
*)
referenceRejectedRule(x_220) ==
  ((x_220["malformed_fields"] \/ x_220["fails_reference_locator_rule"])
      \/ x_220["missing_required_field"])
    \/ x_220["duplicate_single_occurrence_field"]

(*
  @type: (({ duplicate_single_occurrence_field: Bool, fails_reference_locator_rule: Bool, malformed_fields: Bool, missing_required_field: Bool }) => Bool);
*)
duplicateRejectedRule(x_228) == x_228["duplicate_single_occurrence_field"]

(*
  @type: (({ duplicate_single_occurrence_field: Bool, fails_reference_locator_rule: Bool, malformed_fields: Bool, missing_required_field: Bool }) => Bool);
*)
carryingPayloadRetainedRule(x_234) == TRUE

(*
  @type: (({ duplicate_single_occurrence_field: Bool, fails_reference_locator_rule: Bool, malformed_fields: Bool, missing_required_field: Bool }) => Bool);
*)
captionRetainedRule(x_240) == TRUE

(*
  @type: (({ duplicate_single_occurrence_field: Bool, fails_reference_locator_rule: Bool, malformed_fields: Bool, missing_required_field: Bool }) => Bool);
*)
otherValidAttachmentRetainedRule(x_246) == TRUE

(*
  @type: (({ failure_kind: Str, locator_kind_unsupported: Bool, locator_out_of_policy: Bool }) => Bool);
*)
attachmentAvailableRule(x_266) ==
  (x_266["failure_kind"] = "none" /\ ~(x_266["locator_out_of_policy"]))
    /\ ~(x_266["locator_kind_unsupported"])

(*
  @type: (({ failure_kind: Str, locator_kind_unsupported: Bool, locator_out_of_policy: Bool }) => Bool);
*)
referenceInvalidatedRule(x_272) == FALSE

(*
  @type: (({ failure_kind: Str, locator_kind_unsupported: Bool, locator_out_of_policy: Bool }) => Bool);
*)
carryingPayloadDroppedRule(x_278) == FALSE

(*
  @type: (({ failure_kind: Str, locator_kind_unsupported: Bool, locator_out_of_policy: Bool }) => Bool);
*)
containingMessageDroppedRule(x_284) == FALSE

(*
  @type: (() => Seq({ imeta_tag_count: Int, message_is_kind9: Bool }));
*)
MultiAttachmentChoices ==
  <<
    [message_is_kind9 |-> TRUE, imeta_tag_count |-> 1], [message_is_kind9 |->
        TRUE,
      imeta_tag_count |-> 2], [message_is_kind9 |-> TRUE, imeta_tag_count |-> 3],
    [message_is_kind9 |-> TRUE, imeta_tag_count |-> 0], [message_is_kind9 |->
        FALSE,
      imeta_tag_count |-> 2]
  >>

(*
  @type: (() => Seq({ client_verifies_encoded_hash: Bool, encoded_hash_matches_ciphertext: Bool, locator_url_contains_hash: Bool }));
*)
LocatorHashChoices ==
  <<
    [locator_url_contains_hash |-> TRUE,
      encoded_hash_matches_ciphertext |-> TRUE,
      client_verifies_encoded_hash |-> TRUE], [locator_url_contains_hash |->
        TRUE,
      encoded_hash_matches_ciphertext |-> FALSE,
      client_verifies_encoded_hash |-> TRUE], [locator_url_contains_hash |->
        FALSE,
      encoded_hash_matches_ciphertext |-> FALSE,
      client_verifies_encoded_hash |-> FALSE], [locator_url_contains_hash |->
        FALSE,
      encoded_hash_matches_ciphertext |-> TRUE,
      client_verifies_encoded_hash |-> TRUE]
  >>

(*
  @type: (() => Seq({ handling_operation: Str, secret_kind: Str }));
*)
SecretHandlingChoices ==
  <<
    [secret_kind |-> "file_key",
      handling_operation |-> "history_bundle_own_devices"], [secret_kind |->
        "media_secret",
      handling_operation |-> "history_bundle_own_devices"], [secret_kind |->
        "file_key",
      handling_operation |-> "log"], [secret_kind |-> "media_secret",
      handling_operation |-> "diagnostics"], [secret_kind |-> "file_key",
      handling_operation |-> "publish"], [secret_kind |-> "media_secret",
      handling_operation |-> "transfer_non_own_device"], [secret_kind |->
        "file_key",
      handling_operation |-> "transfer_non_own_device"], [secret_kind |->
        "media_secret",
      handling_operation |-> "publish"]
  >>

(*
  @type: (() => Seq({ is_encryption_operation: Bool, nonce_length_12_bytes: Bool, nonce_reused_with_same_file_key: Bool, nonce_sampled_fresh_uniform_csprng: Bool }));
*)
NonceChoices ==
  <<
    [is_encryption_operation |-> TRUE,
      nonce_sampled_fresh_uniform_csprng |-> TRUE,
      nonce_length_12_bytes |-> TRUE,
      nonce_reused_with_same_file_key |-> FALSE], [is_encryption_operation |->
        TRUE,
      nonce_sampled_fresh_uniform_csprng |-> FALSE,
      nonce_length_12_bytes |-> TRUE,
      nonce_reused_with_same_file_key |-> FALSE], [is_encryption_operation |->
        TRUE,
      nonce_sampled_fresh_uniform_csprng |-> TRUE,
      nonce_length_12_bytes |-> TRUE,
      nonce_reused_with_same_file_key |-> TRUE], [is_encryption_operation |->
        TRUE,
      nonce_sampled_fresh_uniform_csprng |-> TRUE,
      nonce_length_12_bytes |-> FALSE,
      nonce_reused_with_same_file_key |-> FALSE], [is_encryption_operation |->
        FALSE,
      nonce_sampled_fresh_uniform_csprng |-> FALSE,
      nonce_length_12_bytes |-> FALSE,
      nonce_reused_with_same_file_key |-> FALSE]
  >>

(*
  @type: (() => Seq({ duplicate_single_occurrence_field: Bool, fails_reference_locator_rule: Bool, malformed_fields: Bool, missing_required_field: Bool }));
*)
ValidationChoices ==
  <<
    [malformed_fields |-> FALSE,
      fails_reference_locator_rule |-> FALSE,
      missing_required_field |-> FALSE,
      duplicate_single_occurrence_field |-> FALSE], [malformed_fields |-> TRUE,
      fails_reference_locator_rule |-> FALSE,
      missing_required_field |-> FALSE,
      duplicate_single_occurrence_field |-> FALSE], [malformed_fields |-> FALSE,
      fails_reference_locator_rule |-> TRUE,
      missing_required_field |-> FALSE,
      duplicate_single_occurrence_field |-> FALSE], [malformed_fields |-> FALSE,
      fails_reference_locator_rule |-> FALSE,
      missing_required_field |-> TRUE,
      duplicate_single_occurrence_field |-> FALSE], [malformed_fields |-> FALSE,
      fails_reference_locator_rule |-> FALSE,
      missing_required_field |-> FALSE,
      duplicate_single_occurrence_field |-> TRUE]
  >>

(*
  @type: (() => Seq({ failure_kind: Str, locator_kind_unsupported: Bool, locator_out_of_policy: Bool }));
*)
FetchAvailabilityChoices ==
  <<
    [failure_kind |-> "none",
      locator_out_of_policy |-> FALSE,
      locator_kind_unsupported |-> FALSE], [failure_kind |-> "fetch_failed",
      locator_out_of_policy |-> FALSE,
      locator_kind_unsupported |-> FALSE], [failure_kind |->
        "ciphertext_hash_mismatch",
      locator_out_of_policy |-> FALSE,
      locator_kind_unsupported |-> FALSE], [failure_kind |-> "decryption_failed",
      locator_out_of_policy |-> FALSE,
      locator_kind_unsupported |-> FALSE], [failure_kind |->
        "plaintext_hash_mismatch",
      locator_out_of_policy |-> FALSE,
      locator_kind_unsupported |-> FALSE], [failure_kind |->
        "application_policy_rejected",
      locator_out_of_policy |-> FALSE,
      locator_kind_unsupported |-> FALSE], [failure_kind |-> "none",
      locator_out_of_policy |-> TRUE,
      locator_kind_unsupported |-> FALSE], [failure_kind |-> "none",
      locator_out_of_policy |-> FALSE,
      locator_kind_unsupported |-> TRUE]
  >>

(*
  @type: (({ imeta_tag_count: Int, message_is_kind9: Bool }) => Bool);
*)
messageWithImetaPermittedRule(x_97) ==
  x_97["message_is_kind9"] /\ x_97["imeta_tag_count"] >= 1

VARIABLE
  (*
    @type: { fetch_availability_events: Seq({ attachment_available: Bool, carrying_payload_dropped: Bool, containing_message_dropped: Bool, input: { failure_kind: Str, locator_kind_unsupported: Bool, locator_out_of_policy: Bool }, reference_invalidated: Bool }), locator_hash_events: Seq({ input: { client_verifies_encoded_hash: Bool, encoded_hash_matches_ciphertext: Bool, locator_url_contains_hash: Bool }, locator_hash_mismatch_detected: Bool, locator_hash_verification_performed: Bool }), multi_attachment_events: Seq({ input: { imeta_tag_count: Int, message_is_kind9: Bool }, message_with_imeta_permitted: Bool, multiple_imeta_tags_permitted: Bool }), nonce_events: Seq({ input: { is_encryption_operation: Bool, nonce_length_12_bytes: Bool, nonce_reused_with_same_file_key: Bool, nonce_sampled_fresh_uniform_csprng: Bool }, producer_nonce_compliant: Bool, reused_nonce_with_same_keystream_key: Bool }), secret_handling_events: Seq({ file_key_own_history_bundle_permitted: Bool, input: { handling_operation: Str, secret_kind: Str }, media_secret_transmission_permitted: Bool, secret_exposed_in_log_or_diagnostics: Bool, secret_transmitted_elsewhere: Bool }), validation_events: Seq({ caption_retained: Bool, carrying_payload_retained: Bool, duplicate_rejected: Bool, input: { duplicate_single_occurrence_field: Bool, fails_reference_locator_rule: Bool, malformed_fields: Bool, missing_required_field: Bool }, other_valid_attachment_retained: Bool, reference_rejected: Bool }) };
  *)
  s

(*
  @type: (() => Bool);
*)
init ==
  s
      = [multi_attachment_events |-> <<>>,
        locator_hash_events |-> <<>>,
        secret_handling_events |-> <<>>,
        nonce_events |-> <<>>,
        validation_events |-> <<>>,
        fetch_availability_events |-> <<>>]

(*
  @type: (({ imeta_tag_count: Int, message_is_kind9: Bool }) => Bool);
*)
attemptMultiAttachment(x_592) ==
  LET (*
    @type: (() => { input: { imeta_tag_count: Int, message_is_kind9: Bool }, message_with_imeta_permitted: Bool, multiple_imeta_tags_permitted: Bool });
  *)
  ev ==
    [input |-> x_592,
      message_with_imeta_permitted |-> messageWithImetaPermittedRule(x_592),
      multiple_imeta_tags_permitted |-> multipleImetaTagsPermittedRule(x_592)]
  IN
  s'
      := [
        s EXCEPT
          !["multi_attachment_events"] =
            Append(s["multi_attachment_events"], (ev))
      ]

(*
  @type: (({ client_verifies_encoded_hash: Bool, encoded_hash_matches_ciphertext: Bool, locator_url_contains_hash: Bool }) => Bool);
*)
attemptLocatorHash(x_620) ==
  LET (*
    @type: (() => { input: { client_verifies_encoded_hash: Bool, encoded_hash_matches_ciphertext: Bool, locator_url_contains_hash: Bool }, locator_hash_mismatch_detected: Bool, locator_hash_verification_performed: Bool });
  *)
  ev ==
    [input |-> x_620,
      locator_hash_verification_performed |->
        locatorHashVerificationPerformedRule(x_620),
      locator_hash_mismatch_detected |-> locatorHashMismatchDetectedRule(x_620)]
  IN
  s'
      := [
        s EXCEPT
          !["locator_hash_events"] = Append(s["locator_hash_events"], (ev))
      ]

(*
  @type: (({ handling_operation: Str, secret_kind: Str }) => Bool);
*)
attemptSecretHandling(x_654) ==
  LET (*
    @type: (() => { file_key_own_history_bundle_permitted: Bool, input: { handling_operation: Str, secret_kind: Str }, media_secret_transmission_permitted: Bool, secret_exposed_in_log_or_diagnostics: Bool, secret_transmitted_elsewhere: Bool });
  *)
  ev ==
    [input |-> x_654,
      media_secret_transmission_permitted |->
        mediaSecretTransmissionPermittedRule(x_654),
      file_key_own_history_bundle_permitted |->
        fileKeyOwnHistoryBundlePermittedRule(x_654),
      secret_exposed_in_log_or_diagnostics |->
        secretExposedInLogOrDiagnosticsRule(x_654),
      secret_transmitted_elsewhere |-> secretTransmittedElsewhereRule(x_654)]
  IN
  s'
      := [
        s EXCEPT
          !["secret_handling_events"] =
            Append(s["secret_handling_events"], (ev))
      ]

(*
  @type: (({ is_encryption_operation: Bool, nonce_length_12_bytes: Bool, nonce_reused_with_same_file_key: Bool, nonce_sampled_fresh_uniform_csprng: Bool }) => Bool);
*)
attemptNonce(x_682) ==
  LET (*
    @type: (() => { input: { is_encryption_operation: Bool, nonce_length_12_bytes: Bool, nonce_reused_with_same_file_key: Bool, nonce_sampled_fresh_uniform_csprng: Bool }, producer_nonce_compliant: Bool, reused_nonce_with_same_keystream_key: Bool });
  *)
  ev ==
    [input |-> x_682,
      producer_nonce_compliant |-> producerNonceCompliantRule(x_682),
      reused_nonce_with_same_keystream_key |-> reusedNonceRule(x_682)]
  IN
  s' := [ s EXCEPT !["nonce_events"] = Append(s["nonce_events"], (ev)) ]

(*
  @type: (({ duplicate_single_occurrence_field: Bool, fails_reference_locator_rule: Bool, malformed_fields: Bool, missing_required_field: Bool }) => Bool);
*)
attemptValidation(x_719) ==
  LET (*
    @type: (() => { caption_retained: Bool, carrying_payload_retained: Bool, duplicate_rejected: Bool, input: { duplicate_single_occurrence_field: Bool, fails_reference_locator_rule: Bool, malformed_fields: Bool, missing_required_field: Bool }, other_valid_attachment_retained: Bool, reference_rejected: Bool });
  *)
  ev ==
    [input |-> x_719,
      reference_rejected |-> referenceRejectedRule(x_719),
      duplicate_rejected |-> duplicateRejectedRule(x_719),
      carrying_payload_retained |-> carryingPayloadRetainedRule(x_719),
      caption_retained |-> captionRetainedRule(x_719),
      other_valid_attachment_retained |->
        otherValidAttachmentRetainedRule(x_719)]
  IN
  s'
      := [
        s EXCEPT
          !["validation_events"] = Append(s["validation_events"], (ev))
      ]

(*
  @type: (({ failure_kind: Str, locator_kind_unsupported: Bool, locator_out_of_policy: Bool }) => Bool);
*)
attemptFetchAvailability(x_753) ==
  LET (*
    @type: (() => { attachment_available: Bool, carrying_payload_dropped: Bool, containing_message_dropped: Bool, input: { failure_kind: Str, locator_kind_unsupported: Bool, locator_out_of_policy: Bool }, reference_invalidated: Bool });
  *)
  ev ==
    [input |-> x_753,
      attachment_available |-> attachmentAvailableRule(x_753),
      reference_invalidated |-> referenceInvalidatedRule(x_753),
      carrying_payload_dropped |-> carryingPayloadDroppedRule(x_753),
      containing_message_dropped |-> containingMessageDroppedRule(x_753)]
  IN
  s'
      := [
        s EXCEPT
          !["fetch_availability_events"] =
            Append(s["fetch_availability_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomMultiAttachment ==
  \E i \in 0 .. Len((MultiAttachmentChoices)) - 1:
    attemptMultiAttachment((MultiAttachmentChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomLocatorHash ==
  \E i \in 0 .. Len((LocatorHashChoices)) - 1:
    attemptLocatorHash((LocatorHashChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSecretHandling ==
  \E i \in 0 .. Len((SecretHandlingChoices)) - 1:
    attemptSecretHandling((SecretHandlingChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomNonce ==
  \E i \in 0 .. Len((NonceChoices)) - 1: attemptNonce((NonceChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomValidation ==
  \E i \in 0 .. Len((ValidationChoices)) - 1:
    attemptValidation((ValidationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomFetchAvailability ==
  \E i \in 0 .. Len((FetchAvailabilityChoices)) - 1:
    attemptFetchAvailability((FetchAvailabilityChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
step ==
  randomMultiAttachment
    \/ randomLocatorHash
    \/ randomSecretHandling
    \/ randomNonce
    \/ randomValidation
    \/ randomFetchAvailability

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
