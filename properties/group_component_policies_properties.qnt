// Group-component-policies properties over the recorded event-template slice.
// Each predicate is an independent restatement of the cited app-components
// clauses; it does not call the model's decision helpers.
module group_component_policies_properties {
  import types.* from "../protocol/types"
  import group_component_policies.* from "../protocol/group_component_policies"

  // P-AVATAR-VALIDATION-01. group-avatar-url-v1.md L49/6: mixed partial states
  // are invalid; L57-L58/2: contact/render policy MUST NOT affect validity;
  // L77-L78/4: an uninterpretable hint is treated as absent and MUST NOT
  // invalidate otherwise-valid group state; L82/1: a group MAY carry both this
  // component and blossom-image at the same time.
  val P_AVATAR_VALIDATION_01 = s.avatar_validation_events.indices().forall(i => {
    val e = s.avatar_validation_events[i]
    val x = e.input
    val expectedValid =
      (if (x.url_present) x.url_valid_normalized else not(x.dim_present or x.thumbhash_present))
    val mixedPartial = not(x.url_present) and (x.dim_present or x.thumbhash_present)
    and {
      e.state_valid == expectedValid,
      mixedPartial implies not(e.state_valid),
      not(e.uninterpreted_hint_invalidates),
      not(e.local_contact_policy_affects_validity),
      e.both_components_allowed,
      x.hint_uninterpretable implies not(e.uninterpreted_hint_invalidates),
      x.hint_uninterpretable implies (e.state_valid == expectedValid),
      x.local_contact_or_render_allowed implies not(e.local_contact_policy_affects_validity),
      not(x.local_contact_or_render_allowed) implies not(e.local_contact_policy_affects_validity),
      x.both_components_present implies e.both_components_allowed
    }
  })

  val NV_P_AVATAR_VALIDATION_01 = s.avatar_validation_events.indices().exists(i => {
    val e = s.avatar_validation_events[i]
    val x = e.input
    x.both_components_present and x.hint_uninterpretable and
      not(x.local_contact_or_render_allowed) and e.state_valid and
      not(e.uninterpreted_hint_invalidates) and
      not(e.local_contact_policy_affects_validity) and e.both_components_allowed
  })

  // P-AVATAR-AUTH-01. group-avatar-url-v1.md L88/1: only an active admin MAY
  // send a standalone avatar update proposal; L90/2: only an active admin MAY
  // commit an avatar update; L97/1: only an active admin MAY commit removal.
  val P_AVATAR_AUTH_01 = s.avatar_auth_events.indices().forall(i => {
    val e = s.avatar_auth_events[i]
    val x = e.input
    and {
      e.proposal_authorized == (x.operation == "proposal" and x.sender_is_active_admin),
      e.update_commit_authorized ==
        (x.operation == "commit_update" and x.committer_is_active_admin),
      e.removal_commit_authorized ==
        (x.operation == "commit_removal" and x.committer_is_active_admin),
      (x.operation == "proposal" and not(x.sender_is_active_admin)) implies
        not(e.proposal_authorized),
      (x.operation == "commit_update" and not(x.committer_is_active_admin)) implies
        not(e.update_commit_authorized),
      (x.operation == "commit_removal" and not(x.committer_is_active_admin)) implies
        not(e.removal_commit_authorized)
    }
  })

  val NV_P_AVATAR_AUTH_01 = s.avatar_auth_events.indices().exists(i => {
    val e = s.avatar_auth_events[i]
    e.proposal_authorized or e.update_commit_authorized or e.removal_commit_authorized
  })

  // P-BLOSSOM-MATERIAL-01. group-blossom-image-v1.md L73-L74/1,/1.2:
  // producers generate fresh random image_key/image_nonce and MUST NOT reuse a
  // key-nonce pair; L77-L78/2: fetchers verify fetched bytes hash to image_hash
  // before decrypting; L86-L87/3,/3.2: producers generate a fresh keypair per
  // image and MUST NOT use an account identity key; L97-L99/4: fetch,
  // hash-mismatch and decryption failures are application-level failures that
  // MUST NOT invalidate component state or the carrying Commit.
  val P_BLOSSOM_MATERIAL_01 = s.blossom_material_events.indices().forall(i => {
    val e = s.blossom_material_events[i]
    val x = e.input
    and {
      (x.role == "producer") implies
        (e.producer_key_material_compliant ==
          (x.key_nonce_generated_random and not(x.key_nonce_reused))),
      (x.role == "producer") implies
        (e.upload_key_compliant ==
          (x.fresh_upload_keypair and not(x.uses_account_identity_key))),
      (x.role == "producer" and x.key_nonce_reused) implies
        not(e.producer_key_material_compliant),
      (x.role == "producer" and not(x.key_nonce_generated_random)) implies
        not(e.producer_key_material_compliant),
      (x.role == "producer" and x.uses_account_identity_key) implies
        not(e.upload_key_compliant),
      (x.role == "producer" and not(x.fresh_upload_keypair)) implies
        not(e.upload_key_compliant),
      (x.role == "fetcher") implies
        (e.decrypt_path_compliant ==
          (not(x.decrypt_attempted) or x.verified_hash_before_decrypt)),
      (x.role == "fetcher" and x.decrypt_attempted and
        not(x.verified_hash_before_decrypt)) implies not(e.decrypt_path_compliant),
      (x.role == "fetcher" and x.decrypt_attempted and
        x.verified_hash_before_decrypt) implies e.decrypt_path_compliant,
      (x.failure_kind != "none") implies
        (not(e.fetch_failure_invalidates_state) and
          not(e.fetch_failure_invalidates_commit)),
      not(e.fetch_failure_invalidates_state),
      not(e.fetch_failure_invalidates_commit)
    }
  })

  val NV_P_BLOSSOM_MATERIAL_01 = s.blossom_material_events.indices().exists(i => {
    val e = s.blossom_material_events[i]
    val x = e.input
    or {
      (x.role == "producer" and e.producer_key_material_compliant and
        e.upload_key_compliant),
      (x.role == "fetcher" and x.decrypt_attempted and
        x.verified_hash_before_decrypt and e.decrypt_path_compliant)
    }
  })

  // P-BLOSSOM-VALIDATION-01. group-blossom-image-v1.md L119/2,/3: mixed
  // partial states are invalid; a state with image_hash set and image_key
  // empty is invalid.
  val P_BLOSSOM_VALIDATION_01 = s.blossom_validation_events.indices().forall(i => {
    val e = s.blossom_validation_events[i]
    val x = e.input
    val allAbsent = not(x.hash_present) and not(x.key_present) and
      not(x.nonce_present) and not(x.upload_key_present) and
      not(x.media_type_present)
    val allPresent = x.hash_present and x.key_present and x.nonce_present and
      x.upload_key_present and x.media_type_present
    val mixedPartial = not(allAbsent) and not(allPresent)
    val expectedValid = allAbsent or
      (allPresent and x.all_required_lengths_ok and x.media_type_valid_canonical)
    and {
      e.state_valid == expectedValid,
      mixedPartial implies not(e.state_valid),
      (x.hash_present and not(x.key_present)) implies not(e.state_valid),
      allAbsent implies e.state_valid,
      (allPresent and x.all_required_lengths_ok and x.media_type_valid_canonical) implies
        e.state_valid,
      (allPresent and (not(x.all_required_lengths_ok) or
        not(x.media_type_valid_canonical))) implies not(e.state_valid)
    }
  })

  val NV_P_BLOSSOM_VALIDATION_01 = s.blossom_validation_events.indices().exists(i => {
    val e = s.blossom_validation_events[i]
    val x = e.input
    or {
      (x.hash_present and not(x.key_present) and not(e.state_valid)),
      (e.state_valid and x.hash_present and x.key_present and
        x.all_required_lengths_ok and x.media_type_valid_canonical)
    }
  })

  // P-BLOSSOM-AUTH-01. group-blossom-image-v1.md L123/1: only an active admin
  // MAY send a standalone image update proposal; L125/2: only an active admin
  // MAY commit an image update; L132/1: only an active admin MAY commit
  // removal.
  val P_BLOSSOM_AUTH_01 = s.blossom_auth_events.indices().forall(i => {
    val e = s.blossom_auth_events[i]
    val x = e.input
    and {
      e.proposal_authorized == (x.operation == "proposal" and x.sender_is_active_admin),
      e.update_commit_authorized ==
        (x.operation == "commit_update" and x.committer_is_active_admin),
      e.removal_commit_authorized ==
        (x.operation == "commit_removal" and x.committer_is_active_admin),
      (x.operation == "proposal" and not(x.sender_is_active_admin)) implies
        not(e.proposal_authorized),
      (x.operation == "commit_update" and not(x.committer_is_active_admin)) implies
        not(e.update_commit_authorized),
      (x.operation == "commit_removal" and not(x.committer_is_active_admin)) implies
        not(e.removal_commit_authorized)
    }
  })

  val NV_P_BLOSSOM_AUTH_01 = s.blossom_auth_events.indices().exists(i => {
    val e = s.blossom_auth_events[i]
    e.proposal_authorized or e.update_commit_authorized or e.removal_commit_authorized
  })

  // P-MEDIA-VALIDATION-01. group-encrypted-media-v2.md L41/2:
  // allowed_locator_kinds is the list of locator kinds media messages MAY use;
  // L94-L96/2: destination reachability, trust and permission to contact an
  // endpoint are local application policy and MUST NOT affect component bytes
  // or carrying Commit validity.
  val P_MEDIA_VALIDATION_01 = s.media_validation_events.indices().forall(i => {
    val e = s.media_validation_events[i]
    val x = e.input
    val kindAllowed = x.allowed_locator_kinds.indices().exists(j =>
      x.allowed_locator_kinds[j] == x.locator_kind)
    val localPolicyDiffers = not(x.endpoint_reachable) or not(x.endpoint_trusted) or
      not(x.permitted_to_contact_endpoint)
    and {
      e.locator_kind_permitted == kindAllowed,
      kindAllowed implies e.locator_kind_permitted,
      not(kindAllowed) implies not(e.locator_kind_permitted),
      e.component_valid == x.component_bytes_otherwise_valid,
      e.commit_valid == x.commit_otherwise_valid,
      not(e.local_policy_affects_component_validity),
      not(e.local_policy_affects_commit_validity),
      localPolicyDiffers implies
        (e.component_valid == x.component_bytes_otherwise_valid),
      localPolicyDiffers implies
        (e.commit_valid == x.commit_otherwise_valid),
      localPolicyDiffers implies
        (not(e.local_policy_affects_component_validity) and
          not(e.local_policy_affects_commit_validity))
    }
  })

  val NV_P_MEDIA_VALIDATION_01 = s.media_validation_events.indices().exists(i => {
    val e = s.media_validation_events[i]
    val x = e.input
    not(x.endpoint_reachable) and not(x.endpoint_trusted) and
      not(x.permitted_to_contact_endpoint) and x.component_bytes_otherwise_valid and
      x.commit_otherwise_valid and e.component_valid and e.commit_valid and
      not(e.local_policy_affects_component_validity) and
      not(e.local_policy_affects_commit_validity)
  })

  // P-MEDIA-AUTH-01. group-encrypted-media-v2.md L101/1: only an active admin
  // MAY send a standalone encrypted-media policy update proposal; L103/2: only
  // an active admin MAY commit an encrypted-media policy update; L110/1: only
  // an active admin MAY commit removal.
  val P_MEDIA_AUTH_01 = s.media_auth_events.indices().forall(i => {
    val e = s.media_auth_events[i]
    val x = e.input
    and {
      e.proposal_authorized == (x.operation == "proposal" and x.sender_is_active_admin),
      e.update_commit_authorized ==
        (x.operation == "commit_update" and x.committer_is_active_admin),
      e.removal_commit_authorized ==
        (x.operation == "commit_removal" and x.committer_is_active_admin),
      (x.operation == "proposal" and not(x.sender_is_active_admin)) implies
        not(e.proposal_authorized),
      (x.operation == "commit_update" and not(x.committer_is_active_admin)) implies
        not(e.update_commit_authorized),
      (x.operation == "commit_removal" and not(x.committer_is_active_admin)) implies
        not(e.removal_commit_authorized)
    }
  })

  val NV_P_MEDIA_AUTH_01 = s.media_auth_events.indices().exists(i => {
    val e = s.media_auth_events[i]
    e.proposal_authorized or e.update_commit_authorized or e.removal_commit_authorized
  })

  // P-MEDIA-REMOVAL-01. group-encrypted-media-v2.md L112-L114/2,/3: this
  // component MAY be removed in the same authorized Commit that removes it from
  // resulting GroupContext app_components; it is invalid if the resulting state
  // still lists it as required; application-profile policy is not authenticated
  // group state and MUST NOT independently invalidate otherwise-valid removal.
  val P_MEDIA_REMOVAL_01 = s.media_removal_events.indices().forall(i => {
    val e = s.media_removal_events[i]
    val x = e.input
    val validRule = x.commit_authorized_otherwise_valid and
      not(x.resulting_state_still_lists_component_required)
    val sameCommitPermittedRule = validRule and
      x.same_commit_updates_groupcontext_app_components
    and {
      e.removal_commit_valid == validRule,
      x.resulting_state_still_lists_component_required implies
        not(e.removal_commit_valid),
      e.same_commit_removal_permitted == sameCommitPermittedRule,
      (validRule and x.same_commit_updates_groupcontext_app_components) implies
        e.same_commit_removal_permitted,
      not(e.app_profile_policy_invalidates_removal),
      x.application_profile_policy_disallows_removal implies
        (not(e.app_profile_policy_invalidates_removal) and
          (e.removal_commit_valid == validRule)),
      (x.application_profile_policy_disallows_removal and validRule) implies
        e.removal_commit_valid
    }
  })

  val NV_P_MEDIA_REMOVAL_01 = s.media_removal_events.indices().exists(i => {
    val e = s.media_removal_events[i]
    val x = e.input
    x.commit_authorized_otherwise_valid and
      x.same_commit_updates_groupcontext_app_components and
      not(x.resulting_state_still_lists_component_required) and
      x.application_profile_policy_disallows_removal and
      e.removal_commit_valid and e.same_commit_removal_permitted and
      not(e.app_profile_policy_invalidates_removal)
  })

  // P-MEDIA-MIGRATION-01. group-encrypted-media-v2.md L121-L122/2: an
  // authorized Commit MAY atomically add v2, replace 0x8008 with 0x800b in
  // resulting app_components and remove the v1 component.
  val P_MEDIA_MIGRATION_01 = s.media_migration_events.indices().forall(i => {
    val e = s.media_migration_events[i]
    val x = e.input
    val permittedRule = x.commit_authorized and x.atomically_adds_v2_component and
      x.replaces_0x8008_with_0x800b_in_app_components and
      x.removes_v1_component_state and x.commit_otherwise_valid
    and {
      e.atomic_migration_permitted == permittedRule,
      permittedRule implies e.atomic_migration_permitted,
      (x.commit_authorized and x.atomically_adds_v2_component and
        x.replaces_0x8008_with_0x800b_in_app_components and
        x.removes_v1_component_state and x.commit_otherwise_valid) implies
        e.atomic_migration_permitted
    }
  })

  val NV_P_MEDIA_MIGRATION_01 = s.media_migration_events.indices().exists(i => {
    val e = s.media_migration_events[i]
    val x = e.input
    x.commit_authorized and x.atomically_adds_v2_component and
      x.replaces_0x8008_with_0x800b_in_app_components and
      x.removes_v1_component_state and x.commit_otherwise_valid and
      e.atomic_migration_permitted
  })

  // P-PROFILE-AUTH-01. group-profile-v1.md L47/1: only an active admin MAY
  // send a standalone profile update proposal; L49/2: only an active admin MAY
  // commit a profile update; L56/1: only an active admin MAY commit removal.
  val P_PROFILE_AUTH_01 = s.profile_auth_events.indices().forall(i => {
    val e = s.profile_auth_events[i]
    val x = e.input
    and {
      e.proposal_authorized == (x.operation == "proposal" and x.sender_is_active_admin),
      e.update_commit_authorized ==
        (x.operation == "commit_update" and x.committer_is_active_admin),
      e.removal_commit_authorized ==
        (x.operation == "commit_removal" and x.committer_is_active_admin),
      (x.operation == "proposal" and not(x.sender_is_active_admin)) implies
        not(e.proposal_authorized),
      (x.operation == "commit_update" and not(x.committer_is_active_admin)) implies
        not(e.update_commit_authorized),
      (x.operation == "commit_removal" and not(x.committer_is_active_admin)) implies
        not(e.removal_commit_authorized)
    }
  })

  val NV_P_PROFILE_AUTH_01 = s.profile_auth_events.indices().exists(i => {
    val e = s.profile_auth_events[i]
    e.proposal_authorized or e.update_commit_authorized or e.removal_commit_authorized
  })

  // P-RETENTION-VALIDATION-01. message-retention-v1.md L59-L60/1.2: an
  // application local cap is not signed group state and MUST NOT invalidate
  // otherwise-valid retention state received from the group; L62-L64/2: the
  // component MUST NOT force deletion of MLS state, retained anchors, pending
  // message records, publish obligations or other protocol data before the
  // protocol retention rules allow it.
  val P_RETENTION_VALIDATION_01 = s.retention_validation_events.indices().forall(i => {
    val e = s.retention_validation_events[i]
    val x = e.input
    val expectedValid = x.duration_in_u64 and x.state_otherwise_valid
    and {
      e.received_state_valid == expectedValid,
      not(e.local_cap_invalidates_received_state),
      x.local_ui_refuses_to_enable implies not(e.local_cap_invalidates_received_state),
      x.local_ui_refuses_to_enable implies (e.received_state_valid == expectedValid),
      (x.local_ui_refuses_to_enable and expectedValid) implies e.received_state_valid,
      not(e.forces_deletion_before_protocol_allows),
      not(x.protocol_retention_allows_discard) implies
        not(e.forces_deletion_before_protocol_allows)
    }
  })

  val NV_P_RETENTION_VALIDATION_01 = s.retention_validation_events.indices().exists(i => {
    val e = s.retention_validation_events[i]
    val x = e.input
    or {
      (x.local_ui_refuses_to_enable and x.duration_in_u64 and
        x.state_otherwise_valid and e.received_state_valid and
        not(e.local_cap_invalidates_received_state)),
      (x.local_ui_refuses_to_enable and not(x.protocol_retention_allows_discard) and
        not(e.forces_deletion_before_protocol_allows))
    }
  })

  // P-RETENTION-AUTH-01. message-retention-v1.md L68/1: only an active admin
  // MAY send a standalone message-retention update proposal; L70/2: only an
  // active admin MAY commit a message-retention update; L77/1: only an active
  // admin MAY commit removal.
  val P_RETENTION_AUTH_01 = s.retention_auth_events.indices().forall(i => {
    val e = s.retention_auth_events[i]
    val x = e.input
    and {
      e.proposal_authorized == (x.operation == "proposal" and x.sender_is_active_admin),
      e.update_commit_authorized ==
        (x.operation == "commit_update" and x.committer_is_active_admin),
      e.removal_commit_authorized ==
        (x.operation == "commit_removal" and x.committer_is_active_admin),
      (x.operation == "proposal" and not(x.sender_is_active_admin)) implies
        not(e.proposal_authorized),
      (x.operation == "commit_update" and not(x.committer_is_active_admin)) implies
        not(e.update_commit_authorized),
      (x.operation == "commit_removal" and not(x.committer_is_active_admin)) implies
        not(e.removal_commit_authorized)
    }
  })

  val NV_P_RETENTION_AUTH_01 = s.retention_auth_events.indices().exists(i => {
    val e = s.retention_auth_events[i]
    e.proposal_authorized or e.update_commit_authorized or e.removal_commit_authorized
  })

  // ---- witness runs ----

  run PropertyWitness_P_AVATAR_VALIDATION_01 = init
    .then(attemptAvatarValidation(AvatarValidationChoices.nth(0)))
    .then(attemptAvatarValidation(AvatarValidationChoices.nth(1)))
    .then(attemptAvatarValidation(AvatarValidationChoices.nth(2)))
    .then(attemptAvatarValidation(AvatarValidationChoices.nth(3)))
    .then(attemptAvatarValidation(AvatarValidationChoices.nth(4)))
    .then(attemptAvatarValidation(AvatarValidationChoices.nth(5)))
    .expect(P_AVATAR_VALIDATION_01 and NV_P_AVATAR_VALIDATION_01 and
      s.avatar_validation_events[0].state_valid and
      not(s.avatar_validation_events[1].uninterpreted_hint_invalidates) and
      s.avatar_validation_events[1].state_valid and
      not(s.avatar_validation_events[2].state_valid) and
      not(s.avatar_validation_events[3].state_valid) and
      s.avatar_validation_events[4].state_valid and
      not(s.avatar_validation_events[5].state_valid) and
      s.avatar_validation_events[1].both_components_allowed and
      s.avatar_validation_events[0].local_contact_policy_affects_validity == false and
      s.avatar_validation_events[1].state_valid)

  run PropertyWitness_P_AVATAR_AUTH_01 = init
    .then(attemptAvatarAuth(AuthChoices.nth(0)))
    .then(attemptAvatarAuth(AuthChoices.nth(1)))
    .then(attemptAvatarAuth(AuthChoices.nth(2)))
    .then(attemptAvatarAuth(AuthChoices.nth(3)))
    .then(attemptAvatarAuth(AuthChoices.nth(4)))
    .then(attemptAvatarAuth(AuthChoices.nth(5)))
    .expect(P_AVATAR_AUTH_01 and NV_P_AVATAR_AUTH_01 and
      s.avatar_auth_events[0].proposal_authorized and
      not(s.avatar_auth_events[1].proposal_authorized) and
      s.avatar_auth_events[2].update_commit_authorized and
      not(s.avatar_auth_events[3].update_commit_authorized) and
      s.avatar_auth_events[4].removal_commit_authorized and
      not(s.avatar_auth_events[5].removal_commit_authorized) and
      s.avatar_auth_events[0].proposal_authorized)

  run PropertyWitness_P_BLOSSOM_MATERIAL_01 = init
    .then(attemptBlossomMaterial(BlossomMaterialChoices.nth(0)))
    .then(attemptBlossomMaterial(BlossomMaterialChoices.nth(1)))
    .then(attemptBlossomMaterial(BlossomMaterialChoices.nth(2)))
    .then(attemptBlossomMaterial(BlossomMaterialChoices.nth(3)))
    .then(attemptBlossomMaterial(BlossomMaterialChoices.nth(4)))
    .then(attemptBlossomMaterial(BlossomMaterialChoices.nth(5)))
    .then(attemptBlossomMaterial(BlossomMaterialChoices.nth(6)))
    .then(attemptBlossomMaterial(BlossomMaterialChoices.nth(7)))
    .then(attemptBlossomMaterial(BlossomMaterialChoices.nth(8)))
    .then(attemptBlossomMaterial(BlossomMaterialChoices.nth(9)))
    .expect(P_BLOSSOM_MATERIAL_01 and NV_P_BLOSSOM_MATERIAL_01 and
      s.blossom_material_events[0].producer_key_material_compliant and
      s.blossom_material_events[0].upload_key_compliant and
      not(s.blossom_material_events[1].producer_key_material_compliant) and
      not(s.blossom_material_events[2].producer_key_material_compliant) and
      not(s.blossom_material_events[3].upload_key_compliant) and
      not(s.blossom_material_events[4].upload_key_compliant) and
      s.blossom_material_events[5].decrypt_path_compliant and
      not(s.blossom_material_events[6].decrypt_path_compliant) and
      not(s.blossom_material_events[7].fetch_failure_invalidates_state) and
      not(s.blossom_material_events[8].fetch_failure_invalidates_state) and
      not(s.blossom_material_events[9].fetch_failure_invalidates_commit) and
      s.blossom_material_events[0].producer_key_material_compliant)

  run PropertyWitness_P_BLOSSOM_VALIDATION_01 = init
    .then(attemptBlossomValidation(BlossomValidationChoices.nth(0)))
    .then(attemptBlossomValidation(BlossomValidationChoices.nth(1)))
    .then(attemptBlossomValidation(BlossomValidationChoices.nth(2)))
    .then(attemptBlossomValidation(BlossomValidationChoices.nth(3)))
    .then(attemptBlossomValidation(BlossomValidationChoices.nth(4)))
    .then(attemptBlossomValidation(BlossomValidationChoices.nth(5)))
    .then(attemptBlossomValidation(BlossomValidationChoices.nth(6)))
    .then(attemptBlossomValidation(BlossomValidationChoices.nth(7)))
    .expect(P_BLOSSOM_VALIDATION_01 and NV_P_BLOSSOM_VALIDATION_01 and
      s.blossom_validation_events[0].state_valid and
      s.blossom_validation_events[1].state_valid and
      not(s.blossom_validation_events[2].state_valid) and
      not(s.blossom_validation_events[3].state_valid) and
      not(s.blossom_validation_events[4].state_valid) and
      not(s.blossom_validation_events[5].state_valid) and
      not(s.blossom_validation_events[6].state_valid) and
      not(s.blossom_validation_events[7].state_valid) and
      s.blossom_validation_events[1].state_valid)

  run PropertyWitness_P_BLOSSOM_AUTH_01 = init
    .then(attemptBlossomAuth(AuthChoices.nth(0)))
    .then(attemptBlossomAuth(AuthChoices.nth(1)))
    .then(attemptBlossomAuth(AuthChoices.nth(2)))
    .then(attemptBlossomAuth(AuthChoices.nth(3)))
    .then(attemptBlossomAuth(AuthChoices.nth(4)))
    .then(attemptBlossomAuth(AuthChoices.nth(5)))
    .expect(P_BLOSSOM_AUTH_01 and NV_P_BLOSSOM_AUTH_01 and
      s.blossom_auth_events[0].proposal_authorized and
      not(s.blossom_auth_events[1].proposal_authorized) and
      s.blossom_auth_events[2].update_commit_authorized and
      not(s.blossom_auth_events[3].update_commit_authorized) and
      s.blossom_auth_events[4].removal_commit_authorized and
      not(s.blossom_auth_events[5].removal_commit_authorized) and
      s.blossom_auth_events[0].proposal_authorized)

  run PropertyWitness_P_MEDIA_VALIDATION_01 = init
    .then(attemptMediaValidation(MediaValidationChoices.nth(0)))
    .then(attemptMediaValidation(MediaValidationChoices.nth(1)))
    .then(attemptMediaValidation(MediaValidationChoices.nth(2)))
    .then(attemptMediaValidation(MediaValidationChoices.nth(3)))
    .then(attemptMediaValidation(MediaValidationChoices.nth(4)))
    .expect(P_MEDIA_VALIDATION_01 and NV_P_MEDIA_VALIDATION_01 and
      s.media_validation_events[0].locator_kind_permitted and
      s.media_validation_events[1].locator_kind_permitted and
      not(s.media_validation_events[2].locator_kind_permitted) and
      s.media_validation_events[3].locator_kind_permitted and
      not(s.media_validation_events[4].locator_kind_permitted) and
      s.media_validation_events[1].component_valid and
      s.media_validation_events[1].commit_valid and
      not(s.media_validation_events[3].component_valid) and
      not(s.media_validation_events[4].component_valid) and
      s.media_validation_events[4].commit_valid and
      s.media_validation_events[0].locator_kind_permitted)

  run PropertyWitness_P_MEDIA_AUTH_01 = init
    .then(attemptMediaAuth(AuthChoices.nth(0)))
    .then(attemptMediaAuth(AuthChoices.nth(1)))
    .then(attemptMediaAuth(AuthChoices.nth(2)))
    .then(attemptMediaAuth(AuthChoices.nth(3)))
    .then(attemptMediaAuth(AuthChoices.nth(4)))
    .then(attemptMediaAuth(AuthChoices.nth(5)))
    .expect(P_MEDIA_AUTH_01 and NV_P_MEDIA_AUTH_01 and
      s.media_auth_events[0].proposal_authorized and
      not(s.media_auth_events[1].proposal_authorized) and
      s.media_auth_events[2].update_commit_authorized and
      not(s.media_auth_events[3].update_commit_authorized) and
      s.media_auth_events[4].removal_commit_authorized and
      not(s.media_auth_events[5].removal_commit_authorized) and
      s.media_auth_events[0].proposal_authorized)

  run PropertyWitness_P_MEDIA_REMOVAL_01 = init
    .then(attemptMediaRemoval(MediaRemovalChoices.nth(0)))
    .then(attemptMediaRemoval(MediaRemovalChoices.nth(1)))
    .then(attemptMediaRemoval(MediaRemovalChoices.nth(2)))
    .then(attemptMediaRemoval(MediaRemovalChoices.nth(3)))
    .then(attemptMediaRemoval(MediaRemovalChoices.nth(4)))
    .expect(P_MEDIA_REMOVAL_01 and NV_P_MEDIA_REMOVAL_01 and
      s.media_removal_events[0].removal_commit_valid and
      s.media_removal_events[0].same_commit_removal_permitted and
      s.media_removal_events[1].removal_commit_valid and
      not(s.media_removal_events[1].same_commit_removal_permitted) and
      not(s.media_removal_events[2].removal_commit_valid) and
      not(s.media_removal_events[3].removal_commit_valid) and
      s.media_removal_events[4].removal_commit_valid and
      s.media_removal_events[4].same_commit_removal_permitted and
      s.media_removal_events[4].app_profile_policy_invalidates_removal == false and
      s.media_removal_events[0].removal_commit_valid)

  run PropertyWitness_P_MEDIA_MIGRATION_01 = init
    .then(attemptMediaMigration(MediaMigrationChoices.nth(0)))
    .then(attemptMediaMigration(MediaMigrationChoices.nth(1)))
    .then(attemptMediaMigration(MediaMigrationChoices.nth(2)))
    .then(attemptMediaMigration(MediaMigrationChoices.nth(3)))
    .then(attemptMediaMigration(MediaMigrationChoices.nth(4)))
    .then(attemptMediaMigration(MediaMigrationChoices.nth(5)))
    .expect(P_MEDIA_MIGRATION_01 and NV_P_MEDIA_MIGRATION_01 and
      s.media_migration_events[0].atomic_migration_permitted and
      not(s.media_migration_events[1].atomic_migration_permitted) and
      not(s.media_migration_events[2].atomic_migration_permitted) and
      not(s.media_migration_events[3].atomic_migration_permitted) and
      not(s.media_migration_events[4].atomic_migration_permitted) and
      not(s.media_migration_events[5].atomic_migration_permitted) and
      s.media_migration_events[0].atomic_migration_permitted)

  run PropertyWitness_P_PROFILE_AUTH_01 = init
    .then(attemptProfileAuth(AuthChoices.nth(0)))
    .then(attemptProfileAuth(AuthChoices.nth(1)))
    .then(attemptProfileAuth(AuthChoices.nth(2)))
    .then(attemptProfileAuth(AuthChoices.nth(3)))
    .then(attemptProfileAuth(AuthChoices.nth(4)))
    .then(attemptProfileAuth(AuthChoices.nth(5)))
    .expect(P_PROFILE_AUTH_01 and NV_P_PROFILE_AUTH_01 and
      s.profile_auth_events[0].proposal_authorized and
      not(s.profile_auth_events[1].proposal_authorized) and
      s.profile_auth_events[2].update_commit_authorized and
      not(s.profile_auth_events[3].update_commit_authorized) and
      s.profile_auth_events[4].removal_commit_authorized and
      not(s.profile_auth_events[5].removal_commit_authorized) and
      s.profile_auth_events[0].proposal_authorized)

  run PropertyWitness_P_RETENTION_VALIDATION_01 = init
    .then(attemptRetentionValidation(RetentionValidationChoices.nth(0)))
    .then(attemptRetentionValidation(RetentionValidationChoices.nth(1)))
    .then(attemptRetentionValidation(RetentionValidationChoices.nth(2)))
    .then(attemptRetentionValidation(RetentionValidationChoices.nth(3)))
    .then(attemptRetentionValidation(RetentionValidationChoices.nth(4)))
    .then(attemptRetentionValidation(RetentionValidationChoices.nth(5)))
    .expect(P_RETENTION_VALIDATION_01 and NV_P_RETENTION_VALIDATION_01 and
      s.retention_validation_events[0].received_state_valid and
      s.retention_validation_events[1].received_state_valid and
      not(s.retention_validation_events[4].received_state_valid) and
      not(s.retention_validation_events[5].received_state_valid) and
      not(s.retention_validation_events[0].local_cap_invalidates_received_state) and
      not(s.retention_validation_events[0].forces_deletion_before_protocol_allows) and
      not(s.retention_validation_events[1].forces_deletion_before_protocol_allows) and
      s.retention_validation_events[2].received_state_valid and
      s.retention_validation_events[0].received_state_valid)

  run PropertyWitness_P_RETENTION_AUTH_01 = init
    .then(attemptRetentionAuth(AuthChoices.nth(0)))
    .then(attemptRetentionAuth(AuthChoices.nth(1)))
    .then(attemptRetentionAuth(AuthChoices.nth(2)))
    .then(attemptRetentionAuth(AuthChoices.nth(3)))
    .then(attemptRetentionAuth(AuthChoices.nth(4)))
    .then(attemptRetentionAuth(AuthChoices.nth(5)))
    .expect(P_RETENTION_AUTH_01 and NV_P_RETENTION_AUTH_01 and
      s.retention_auth_events[0].proposal_authorized and
      not(s.retention_auth_events[1].proposal_authorized) and
      s.retention_auth_events[2].update_commit_authorized and
      not(s.retention_auth_events[3].update_commit_authorized) and
      s.retention_auth_events[4].removal_commit_authorized and
      not(s.retention_auth_events[5].removal_commit_authorized) and
      s.retention_auth_events[0].proposal_authorized)
}
