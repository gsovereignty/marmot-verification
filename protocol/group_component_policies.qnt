// Group component policies: avatar-url, blossom-image, encrypted-media-v2,
// profile and message-retention component validation, authorization, removal,
// migration and local-policy boundaries.
// Upstream: spec-source/app-components/group-avatar-url-v1.md L49-97;
// group-blossom-image-v1.md L73-132; group-encrypted-media-v2.md L41-122;
// group-profile-v1.md L47-56; message-retention-v1.md L59-77.
module group_component_policies {
  import types.* from "./types"

  type AuthInput = {
    operation: str,
    sender_is_active_admin: bool,
    committer_is_active_admin: bool
  }
  type AuthEvent = {
    input: AuthInput,
    proposal_authorized: bool,
    update_commit_authorized: bool,
    removal_commit_authorized: bool
  }

  type AvatarValidationInput = {
    url_present: bool,
    dim_present: bool,
    thumbhash_present: bool,
    url_valid_normalized: bool,
    hint_uninterpretable: bool,
    local_contact_or_render_allowed: bool,
    both_components_present: bool
  }
  type AvatarValidationEvent = {
    input: AvatarValidationInput,
    state_valid: bool,
    uninterpreted_hint_invalidates: bool,
    local_contact_policy_affects_validity: bool,
    both_components_allowed: bool
  }

  type BlossomMaterialInput = {
    role: str,
    key_nonce_generated_random: bool,
    key_nonce_reused: bool,
    fresh_upload_keypair: bool,
    uses_account_identity_key: bool,
    decrypt_attempted: bool,
    verified_hash_before_decrypt: bool,
    failure_kind: str
  }
  type BlossomMaterialEvent = {
    input: BlossomMaterialInput,
    producer_key_material_compliant: bool,
    upload_key_compliant: bool,
    decrypt_path_compliant: bool,
    fetch_failure_invalidates_state: bool,
    fetch_failure_invalidates_commit: bool
  }

  type BlossomValidationInput = {
    hash_present: bool,
    key_present: bool,
    nonce_present: bool,
    upload_key_present: bool,
    media_type_present: bool,
    all_required_lengths_ok: bool,
    media_type_valid_canonical: bool
  }
  type BlossomValidationEvent = {
    input: BlossomValidationInput,
    state_valid: bool
  }

  type MediaValidationInput = {
    locator_kind: str,
    allowed_locator_kinds: List[str],
    endpoint_reachable: bool,
    endpoint_trusted: bool,
    permitted_to_contact_endpoint: bool,
    component_bytes_otherwise_valid: bool,
    commit_otherwise_valid: bool
  }
  type MediaValidationEvent = {
    input: MediaValidationInput,
    locator_kind_permitted: bool,
    component_valid: bool,
    commit_valid: bool,
    local_policy_affects_component_validity: bool,
    local_policy_affects_commit_validity: bool
  }

  type MediaRemovalInput = {
    commit_authorized_otherwise_valid: bool,
    same_commit_updates_groupcontext_app_components: bool,
    resulting_state_still_lists_component_required: bool,
    application_profile_policy_disallows_removal: bool
  }
  type MediaRemovalEvent = {
    input: MediaRemovalInput,
    removal_commit_valid: bool,
    same_commit_removal_permitted: bool,
    app_profile_policy_invalidates_removal: bool
  }

  type MediaMigrationInput = {
    commit_authorized: bool,
    atomically_adds_v2_component: bool,
    replaces_0x8008_with_0x800b_in_app_components: bool,
    removes_v1_component_state: bool,
    commit_otherwise_valid: bool
  }
  type MediaMigrationEvent = {
    input: MediaMigrationInput,
    atomic_migration_permitted: bool
  }

  type RetentionValidationInput = {
    duration_in_u64: bool,
    state_otherwise_valid: bool,
    local_ui_refuses_to_enable: bool,
    protocol_retention_allows_discard: bool,
    protocol_data_kind: str
  }
  type RetentionValidationEvent = {
    input: RetentionValidationInput,
    received_state_valid: bool,
    local_cap_invalidates_received_state: bool,
    forces_deletion_before_protocol_allows: bool
  }

  type GroupComponentPoliciesState = {
    avatar_validation_events: List[AvatarValidationEvent],
    avatar_auth_events: List[AuthEvent],
    blossom_material_events: List[BlossomMaterialEvent],
    blossom_validation_events: List[BlossomValidationEvent],
    blossom_auth_events: List[AuthEvent],
    media_validation_events: List[MediaValidationEvent],
    media_auth_events: List[AuthEvent],
    media_removal_events: List[MediaRemovalEvent],
    media_migration_events: List[MediaMigrationEvent],
    profile_auth_events: List[AuthEvent],
    retention_validation_events: List[RetentionValidationEvent],
    retention_auth_events: List[AuthEvent]
  }

  var s: GroupComponentPoliciesState

  // ---- model decision helpers (properties do not call these) ----

  pure def avatarProposalAuthorizedRule(x: AuthInput): bool =
    x.operation == "proposal" and x.sender_is_active_admin
  pure def avatarUpdateCommitAuthorizedRule(x: AuthInput): bool =
    x.operation == "commit_update" and x.committer_is_active_admin
  pure def avatarRemovalCommitAuthorizedRule(x: AuthInput): bool =
    x.operation == "commit_removal" and x.committer_is_active_admin

  pure def avatarStateValidRule(x: AvatarValidationInput): bool =
    if (x.url_present) x.url_valid_normalized
    else not(x.dim_present or x.thumbhash_present)
  pure def avatarUninterpretedHintInvalidatesRule(x: AvatarValidationInput): bool = false
  pure def avatarLocalContactPolicyAffectsValidityRule(x: AvatarValidationInput): bool = false
  pure def avatarBothComponentsAllowedRule(x: AvatarValidationInput): bool = true

  pure def blossomProducerKeyMaterialCompliantRule(x: BlossomMaterialInput): bool =
    if (x.role == "producer")
      x.key_nonce_generated_random and not(x.key_nonce_reused)
    else true
  pure def blossomUploadKeyCompliantRule(x: BlossomMaterialInput): bool =
    if (x.role == "producer")
      x.fresh_upload_keypair and not(x.uses_account_identity_key)
    else true
  pure def blossomDecryptPathCompliantRule(x: BlossomMaterialInput): bool =
    if (x.role == "fetcher")
      not(x.decrypt_attempted) or x.verified_hash_before_decrypt
    else true
  pure def blossomFetchFailureInvalidatesStateRule(x: BlossomMaterialInput): bool = false
  pure def blossomFetchFailureInvalidatesCommitRule(x: BlossomMaterialInput): bool = false

  pure def blossomStateValidRule(x: BlossomValidationInput): bool =
    if (not(x.hash_present) and not(x.key_present) and not(x.nonce_present) and
        not(x.upload_key_present) and not(x.media_type_present))
      true
    else if (x.hash_present and x.key_present and x.nonce_present and
             x.upload_key_present and x.media_type_present)
      x.all_required_lengths_ok and x.media_type_valid_canonical
    else false

  pure def mediaLocatorKindPermittedRule(x: MediaValidationInput): bool =
    x.allowed_locator_kinds.indices().exists(j =>
      x.allowed_locator_kinds[j] == x.locator_kind)
  pure def mediaComponentValidRule(x: MediaValidationInput): bool =
    x.component_bytes_otherwise_valid
  pure def mediaCommitValidRule(x: MediaValidationInput): bool =
    x.commit_otherwise_valid
  pure def mediaLocalPolicyAffectsComponentValidityRule(x: MediaValidationInput): bool = false
  pure def mediaLocalPolicyAffectsCommitValidityRule(x: MediaValidationInput): bool = false

  pure def mediaRemovalCommitValidRule(x: MediaRemovalInput): bool =
    x.commit_authorized_otherwise_valid and
      not(x.resulting_state_still_lists_component_required)
  pure def mediaSameCommitRemovalPermittedRule(x: MediaRemovalInput): bool =
    mediaRemovalCommitValidRule(x) and
      x.same_commit_updates_groupcontext_app_components
  pure def mediaAppProfilePolicyInvalidatesRemovalRule(x: MediaRemovalInput): bool = false

  pure def mediaMigrationPermittedRule(x: MediaMigrationInput): bool =
    x.commit_authorized and x.atomically_adds_v2_component and
      x.replaces_0x8008_with_0x800b_in_app_components and
      x.removes_v1_component_state and x.commit_otherwise_valid

  pure def blossomUpdateCommitAuthorizedRule(x: AuthInput): bool =
    x.operation == "commit_update" and x.committer_is_active_admin
  pure def blossomProposalAuthorizedRule(x: AuthInput): bool =
    x.operation == "proposal" and x.sender_is_active_admin
  pure def blossomRemovalCommitAuthorizedRule(x: AuthInput): bool =
    x.operation == "commit_removal" and x.committer_is_active_admin

  pure def mediaProposalAuthorizedRule(x: AuthInput): bool =
    x.operation == "proposal" and x.sender_is_active_admin
  pure def mediaUpdateCommitAuthorizedRule(x: AuthInput): bool =
    x.operation == "commit_update" and x.committer_is_active_admin
  pure def mediaRemovalCommitAuthorizedRule(x: AuthInput): bool =
    x.operation == "commit_removal" and x.committer_is_active_admin

  pure def profileProposalAuthorizedRule(x: AuthInput): bool =
    x.operation == "proposal" and x.sender_is_active_admin
  pure def profileUpdateCommitAuthorizedRule(x: AuthInput): bool =
    x.operation == "commit_update" and x.committer_is_active_admin
  pure def profileRemovalCommitAuthorizedRule(x: AuthInput): bool =
    x.operation == "commit_removal" and x.committer_is_active_admin

  pure def retentionReceivedStateValidRule(x: RetentionValidationInput): bool =
    x.duration_in_u64 and x.state_otherwise_valid
  pure def retentionLocalCapInvalidatesReceivedStateRule(x: RetentionValidationInput): bool = false
  pure def retentionForcesDeletionBeforeProtocolAllowsRule(x: RetentionValidationInput): bool = false

  pure def retentionProposalAuthorizedRule(x: AuthInput): bool =
    x.operation == "proposal" and x.sender_is_active_admin
  pure def retentionUpdateCommitAuthorizedRule(x: AuthInput): bool =
    x.operation == "commit_update" and x.committer_is_active_admin
  pure def retentionRemovalCommitAuthorizedRule(x: AuthInput): bool =
    x.operation == "commit_removal" and x.committer_is_active_admin

  // ---- finite choice templates ----

  pure val AuthChoices: List[AuthInput] = List(
    { operation: "proposal", sender_is_active_admin: true, committer_is_active_admin: false },
    { operation: "proposal", sender_is_active_admin: false, committer_is_active_admin: true },
    { operation: "commit_update", sender_is_active_admin: false, committer_is_active_admin: true },
    { operation: "commit_update", sender_is_active_admin: true, committer_is_active_admin: false },
    { operation: "commit_removal", sender_is_active_admin: false, committer_is_active_admin: true },
    { operation: "commit_removal", sender_is_active_admin: true, committer_is_active_admin: false }
  )

  pure val AvatarValidationChoices: List[AvatarValidationInput] = List(
    { url_present: true, dim_present: false, thumbhash_present: false, url_valid_normalized: true, hint_uninterpretable: false, local_contact_or_render_allowed: false, both_components_present: false },
    { url_present: true, dim_present: true, thumbhash_present: true, url_valid_normalized: true, hint_uninterpretable: true, local_contact_or_render_allowed: false, both_components_present: true },
    { url_present: false, dim_present: true, thumbhash_present: false, url_valid_normalized: false, hint_uninterpretable: false, local_contact_or_render_allowed: true, both_components_present: false },
    { url_present: false, dim_present: false, thumbhash_present: true, url_valid_normalized: false, hint_uninterpretable: true, local_contact_or_render_allowed: true, both_components_present: false },
    { url_present: false, dim_present: false, thumbhash_present: false, url_valid_normalized: false, hint_uninterpretable: false, local_contact_or_render_allowed: false, both_components_present: true },
    { url_present: true, dim_present: false, thumbhash_present: false, url_valid_normalized: false, hint_uninterpretable: false, local_contact_or_render_allowed: true, both_components_present: false }
  )

  pure val BlossomMaterialChoices: List[BlossomMaterialInput] = List(
    { role: "producer", key_nonce_generated_random: true, key_nonce_reused: false, fresh_upload_keypair: true, uses_account_identity_key: false, decrypt_attempted: false, verified_hash_before_decrypt: false, failure_kind: "none" },
    { role: "producer", key_nonce_generated_random: true, key_nonce_reused: true, fresh_upload_keypair: true, uses_account_identity_key: false, decrypt_attempted: false, verified_hash_before_decrypt: false, failure_kind: "none" },
    { role: "producer", key_nonce_generated_random: false, key_nonce_reused: false, fresh_upload_keypair: true, uses_account_identity_key: false, decrypt_attempted: false, verified_hash_before_decrypt: false, failure_kind: "none" },
    { role: "producer", key_nonce_generated_random: true, key_nonce_reused: false, fresh_upload_keypair: false, uses_account_identity_key: false, decrypt_attempted: false, verified_hash_before_decrypt: false, failure_kind: "none" },
    { role: "producer", key_nonce_generated_random: true, key_nonce_reused: false, fresh_upload_keypair: true, uses_account_identity_key: true, decrypt_attempted: false, verified_hash_before_decrypt: false, failure_kind: "none" },
    { role: "fetcher", key_nonce_generated_random: true, key_nonce_reused: false, fresh_upload_keypair: true, uses_account_identity_key: false, decrypt_attempted: true, verified_hash_before_decrypt: true, failure_kind: "none" },
    { role: "fetcher", key_nonce_generated_random: true, key_nonce_reused: false, fresh_upload_keypair: true, uses_account_identity_key: false, decrypt_attempted: true, verified_hash_before_decrypt: false, failure_kind: "none" },
    { role: "fetcher", key_nonce_generated_random: true, key_nonce_reused: false, fresh_upload_keypair: true, uses_account_identity_key: false, decrypt_attempted: false, verified_hash_before_decrypt: false, failure_kind: "fetch_failed" },
    { role: "fetcher", key_nonce_generated_random: true, key_nonce_reused: false, fresh_upload_keypair: true, uses_account_identity_key: false, decrypt_attempted: false, verified_hash_before_decrypt: false, failure_kind: "hash_mismatch" },
    { role: "fetcher", key_nonce_generated_random: true, key_nonce_reused: false, fresh_upload_keypair: true, uses_account_identity_key: false, decrypt_attempted: true, verified_hash_before_decrypt: true, failure_kind: "decryption_failed" }
  )

  pure val BlossomValidationChoices: List[BlossomValidationInput] = List(
    { hash_present: false, key_present: false, nonce_present: false, upload_key_present: false, media_type_present: false, all_required_lengths_ok: true, media_type_valid_canonical: true },
    { hash_present: true, key_present: true, nonce_present: true, upload_key_present: true, media_type_present: true, all_required_lengths_ok: true, media_type_valid_canonical: true },
    { hash_present: true, key_present: true, nonce_present: true, upload_key_present: true, media_type_present: true, all_required_lengths_ok: false, media_type_valid_canonical: true },
    { hash_present: true, key_present: true, nonce_present: true, upload_key_present: true, media_type_present: true, all_required_lengths_ok: true, media_type_valid_canonical: false },
    { hash_present: true, key_present: false, nonce_present: true, upload_key_present: true, media_type_present: true, all_required_lengths_ok: true, media_type_valid_canonical: true },
    { hash_present: true, key_present: true, nonce_present: true, upload_key_present: true, media_type_present: false, all_required_lengths_ok: true, media_type_valid_canonical: true },
    { hash_present: false, key_present: false, nonce_present: false, upload_key_present: true, media_type_present: false, all_required_lengths_ok: true, media_type_valid_canonical: true },
    { hash_present: true, key_present: false, nonce_present: false, upload_key_present: false, media_type_present: false, all_required_lengths_ok: true, media_type_valid_canonical: true }
  )

  pure val MediaValidationChoices: List[MediaValidationInput] = List(
    { locator_kind: "blossom-v1", allowed_locator_kinds: List("blossom-v1"), endpoint_reachable: true, endpoint_trusted: true, permitted_to_contact_endpoint: true, component_bytes_otherwise_valid: true, commit_otherwise_valid: true },
    { locator_kind: "blossom-v1", allowed_locator_kinds: List("blossom-v1"), endpoint_reachable: false, endpoint_trusted: false, permitted_to_contact_endpoint: false, component_bytes_otherwise_valid: true, commit_otherwise_valid: true },
    { locator_kind: "ipfs", allowed_locator_kinds: List("blossom-v1"), endpoint_reachable: true, endpoint_trusted: true, permitted_to_contact_endpoint: true, component_bytes_otherwise_valid: true, commit_otherwise_valid: true },
    { locator_kind: "blossom-v2", allowed_locator_kinds: List("blossom-v1", "blossom-v2"), endpoint_reachable: false, endpoint_trusted: true, permitted_to_contact_endpoint: false, component_bytes_otherwise_valid: false, commit_otherwise_valid: false },
    { locator_kind: "blossom-v1", allowed_locator_kinds: List("blossom-v2"), endpoint_reachable: true, endpoint_trusted: false, permitted_to_contact_endpoint: true, component_bytes_otherwise_valid: false, commit_otherwise_valid: true }
  )

  pure val MediaRemovalChoices: List[MediaRemovalInput] = List(
    { commit_authorized_otherwise_valid: true, same_commit_updates_groupcontext_app_components: true, resulting_state_still_lists_component_required: false, application_profile_policy_disallows_removal: false },
    { commit_authorized_otherwise_valid: true, same_commit_updates_groupcontext_app_components: false, resulting_state_still_lists_component_required: false, application_profile_policy_disallows_removal: false },
    { commit_authorized_otherwise_valid: true, same_commit_updates_groupcontext_app_components: true, resulting_state_still_lists_component_required: true, application_profile_policy_disallows_removal: false },
    { commit_authorized_otherwise_valid: false, same_commit_updates_groupcontext_app_components: true, resulting_state_still_lists_component_required: false, application_profile_policy_disallows_removal: false },
    { commit_authorized_otherwise_valid: true, same_commit_updates_groupcontext_app_components: true, resulting_state_still_lists_component_required: false, application_profile_policy_disallows_removal: true }
  )

  pure val MediaMigrationChoices: List[MediaMigrationInput] = List(
    { commit_authorized: true, atomically_adds_v2_component: true, replaces_0x8008_with_0x800b_in_app_components: true, removes_v1_component_state: true, commit_otherwise_valid: true },
    { commit_authorized: true, atomically_adds_v2_component: true, replaces_0x8008_with_0x800b_in_app_components: true, removes_v1_component_state: false, commit_otherwise_valid: true },
    { commit_authorized: true, atomically_adds_v2_component: true, replaces_0x8008_with_0x800b_in_app_components: false, removes_v1_component_state: true, commit_otherwise_valid: true },
    { commit_authorized: true, atomically_adds_v2_component: false, replaces_0x8008_with_0x800b_in_app_components: true, removes_v1_component_state: true, commit_otherwise_valid: true },
    { commit_authorized: false, atomically_adds_v2_component: true, replaces_0x8008_with_0x800b_in_app_components: true, removes_v1_component_state: true, commit_otherwise_valid: true },
    { commit_authorized: true, atomically_adds_v2_component: true, replaces_0x8008_with_0x800b_in_app_components: true, removes_v1_component_state: true, commit_otherwise_valid: false }
  )

  pure val RetentionValidationChoices: List[RetentionValidationInput] = List(
    { duration_in_u64: true, state_otherwise_valid: true, local_ui_refuses_to_enable: true, protocol_retention_allows_discard: true, protocol_data_kind: "mls_state" },
    { duration_in_u64: true, state_otherwise_valid: true, local_ui_refuses_to_enable: true, protocol_retention_allows_discard: false, protocol_data_kind: "retained_anchor" },
    { duration_in_u64: true, state_otherwise_valid: true, local_ui_refuses_to_enable: false, protocol_retention_allows_discard: false, protocol_data_kind: "pending_message_record" },
    { duration_in_u64: true, state_otherwise_valid: true, local_ui_refuses_to_enable: false, protocol_retention_allows_discard: true, protocol_data_kind: "publish_obligation" },
    { duration_in_u64: true, state_otherwise_valid: false, local_ui_refuses_to_enable: true, protocol_retention_allows_discard: false, protocol_data_kind: "other_protocol_data" },
    { duration_in_u64: false, state_otherwise_valid: true, local_ui_refuses_to_enable: false, protocol_retention_allows_discard: true, protocol_data_kind: "mls_state" }
  )

  action init = all {
    s' = {
      avatar_validation_events: List(), avatar_auth_events: List(),
      blossom_material_events: List(), blossom_validation_events: List(),
      blossom_auth_events: List(), media_validation_events: List(),
      media_auth_events: List(), media_removal_events: List(),
      media_migration_events: List(), profile_auth_events: List(),
      retention_validation_events: List(), retention_auth_events: List()
    }
  }

  action attemptAvatarValidation(x: AvatarValidationInput): bool = {
    val ev: AvatarValidationEvent = {
      input: x,
      state_valid: avatarStateValidRule(x),
      uninterpreted_hint_invalidates: avatarUninterpretedHintInvalidatesRule(x),
      local_contact_policy_affects_validity: avatarLocalContactPolicyAffectsValidityRule(x),
      both_components_allowed: avatarBothComponentsAllowedRule(x)
    }
    all { s' = s.with("avatar_validation_events", s.avatar_validation_events.append(ev)) }
  }

  action attemptAvatarAuth(x: AuthInput): bool = {
    val ev: AuthEvent = {
      input: x,
      proposal_authorized: avatarProposalAuthorizedRule(x),
      update_commit_authorized: avatarUpdateCommitAuthorizedRule(x),
      removal_commit_authorized: avatarRemovalCommitAuthorizedRule(x)
    }
    all { s' = s.with("avatar_auth_events", s.avatar_auth_events.append(ev)) }
  }

  action attemptBlossomMaterial(x: BlossomMaterialInput): bool = {
    val ev: BlossomMaterialEvent = {
      input: x,
      producer_key_material_compliant: blossomProducerKeyMaterialCompliantRule(x),
      upload_key_compliant: blossomUploadKeyCompliantRule(x),
      decrypt_path_compliant: blossomDecryptPathCompliantRule(x),
      fetch_failure_invalidates_state: blossomFetchFailureInvalidatesStateRule(x),
      fetch_failure_invalidates_commit: blossomFetchFailureInvalidatesCommitRule(x)
    }
    all { s' = s.with("blossom_material_events", s.blossom_material_events.append(ev)) }
  }

  action attemptBlossomValidation(x: BlossomValidationInput): bool = {
    val ev: BlossomValidationEvent = {
      input: x,
      state_valid: blossomStateValidRule(x)
    }
    all { s' = s.with("blossom_validation_events", s.blossom_validation_events.append(ev)) }
  }

  action attemptBlossomAuth(x: AuthInput): bool = {
    val ev: AuthEvent = {
      input: x,
      proposal_authorized: blossomProposalAuthorizedRule(x),
      update_commit_authorized: blossomUpdateCommitAuthorizedRule(x),
      removal_commit_authorized: blossomRemovalCommitAuthorizedRule(x)
    }
    all { s' = s.with("blossom_auth_events", s.blossom_auth_events.append(ev)) }
  }

  action attemptMediaValidation(x: MediaValidationInput): bool = {
    val ev: MediaValidationEvent = {
      input: x,
      locator_kind_permitted: mediaLocatorKindPermittedRule(x),
      component_valid: mediaComponentValidRule(x),
      commit_valid: mediaCommitValidRule(x),
      local_policy_affects_component_validity: mediaLocalPolicyAffectsComponentValidityRule(x),
      local_policy_affects_commit_validity: mediaLocalPolicyAffectsCommitValidityRule(x)
    }
    all { s' = s.with("media_validation_events", s.media_validation_events.append(ev)) }
  }

  action attemptMediaAuth(x: AuthInput): bool = {
    val ev: AuthEvent = {
      input: x,
      proposal_authorized: mediaProposalAuthorizedRule(x),
      update_commit_authorized: mediaUpdateCommitAuthorizedRule(x),
      removal_commit_authorized: mediaRemovalCommitAuthorizedRule(x)
    }
    all { s' = s.with("media_auth_events", s.media_auth_events.append(ev)) }
  }

  action attemptMediaRemoval(x: MediaRemovalInput): bool = {
    val ev: MediaRemovalEvent = {
      input: x,
      removal_commit_valid: mediaRemovalCommitValidRule(x),
      same_commit_removal_permitted: mediaSameCommitRemovalPermittedRule(x),
      app_profile_policy_invalidates_removal: mediaAppProfilePolicyInvalidatesRemovalRule(x)
    }
    all { s' = s.with("media_removal_events", s.media_removal_events.append(ev)) }
  }

  action attemptMediaMigration(x: MediaMigrationInput): bool = {
    val ev: MediaMigrationEvent = {
      input: x,
      atomic_migration_permitted: mediaMigrationPermittedRule(x)
    }
    all { s' = s.with("media_migration_events", s.media_migration_events.append(ev)) }
  }

  action attemptProfileAuth(x: AuthInput): bool = {
    val ev: AuthEvent = {
      input: x,
      proposal_authorized: profileProposalAuthorizedRule(x),
      update_commit_authorized: profileUpdateCommitAuthorizedRule(x),
      removal_commit_authorized: profileRemovalCommitAuthorizedRule(x)
    }
    all { s' = s.with("profile_auth_events", s.profile_auth_events.append(ev)) }
  }

  action attemptRetentionValidation(x: RetentionValidationInput): bool = {
    val ev: RetentionValidationEvent = {
      input: x,
      received_state_valid: retentionReceivedStateValidRule(x),
      local_cap_invalidates_received_state: retentionLocalCapInvalidatesReceivedStateRule(x),
      forces_deletion_before_protocol_allows: retentionForcesDeletionBeforeProtocolAllowsRule(x)
    }
    all { s' = s.with("retention_validation_events", s.retention_validation_events.append(ev)) }
  }

  action attemptRetentionAuth(x: AuthInput): bool = {
    val ev: AuthEvent = {
      input: x,
      proposal_authorized: retentionProposalAuthorizedRule(x),
      update_commit_authorized: retentionUpdateCommitAuthorizedRule(x),
      removal_commit_authorized: retentionRemovalCommitAuthorizedRule(x)
    }
    all { s' = s.with("retention_auth_events", s.retention_auth_events.append(ev)) }
  }

  action randomAvatarValidation = {
    nondet i = 0.to(AvatarValidationChoices.length() - 1).oneOf()
    all { attemptAvatarValidation(AvatarValidationChoices.nth(i)) }
  }
  action randomAvatarAuth = {
    nondet i = 0.to(AuthChoices.length() - 1).oneOf()
    all { attemptAvatarAuth(AuthChoices.nth(i)) }
  }
  action randomBlossomMaterial = {
    nondet i = 0.to(BlossomMaterialChoices.length() - 1).oneOf()
    all { attemptBlossomMaterial(BlossomMaterialChoices.nth(i)) }
  }
  action randomBlossomValidation = {
    nondet i = 0.to(BlossomValidationChoices.length() - 1).oneOf()
    all { attemptBlossomValidation(BlossomValidationChoices.nth(i)) }
  }
  action randomBlossomAuth = {
    nondet i = 0.to(AuthChoices.length() - 1).oneOf()
    all { attemptBlossomAuth(AuthChoices.nth(i)) }
  }
  action randomMediaValidation = {
    nondet i = 0.to(MediaValidationChoices.length() - 1).oneOf()
    all { attemptMediaValidation(MediaValidationChoices.nth(i)) }
  }
  action randomMediaAuth = {
    nondet i = 0.to(AuthChoices.length() - 1).oneOf()
    all { attemptMediaAuth(AuthChoices.nth(i)) }
  }
  action randomMediaRemoval = {
    nondet i = 0.to(MediaRemovalChoices.length() - 1).oneOf()
    all { attemptMediaRemoval(MediaRemovalChoices.nth(i)) }
  }
  action randomMediaMigration = {
    nondet i = 0.to(MediaMigrationChoices.length() - 1).oneOf()
    all { attemptMediaMigration(MediaMigrationChoices.nth(i)) }
  }
  action randomProfileAuth = {
    nondet i = 0.to(AuthChoices.length() - 1).oneOf()
    all { attemptProfileAuth(AuthChoices.nth(i)) }
  }
  action randomRetentionValidation = {
    nondet i = 0.to(RetentionValidationChoices.length() - 1).oneOf()
    all { attemptRetentionValidation(RetentionValidationChoices.nth(i)) }
  }
  action randomRetentionAuth = {
    nondet i = 0.to(AuthChoices.length() - 1).oneOf()
    all { attemptRetentionAuth(AuthChoices.nth(i)) }
  }

  action step = any {
    randomAvatarValidation, randomAvatarAuth, randomBlossomMaterial,
    randomBlossomValidation, randomBlossomAuth, randomMediaValidation,
    randomMediaAuth, randomMediaRemoval, randomMediaMigration,
    randomProfileAuth, randomRetentionValidation, randomRetentionAuth
  }
}
