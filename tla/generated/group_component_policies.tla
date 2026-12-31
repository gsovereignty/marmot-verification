----------------------- MODULE group_component_policies -----------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Seq({ all_required_lengths_ok: Bool, hash_present: Bool, key_present: Bool, media_type_present: Bool, media_type_valid_canonical: Bool, nonce_present: Bool, upload_key_present: Bool }));
*)
BlossomValidationChoices ==
  <<
    [hash_present |-> FALSE,
      key_present |-> FALSE,
      nonce_present |-> FALSE,
      upload_key_present |-> FALSE,
      media_type_present |-> FALSE,
      all_required_lengths_ok |-> TRUE,
      media_type_valid_canonical |-> TRUE], [hash_present |-> TRUE,
      key_present |-> TRUE,
      nonce_present |-> TRUE,
      upload_key_present |-> TRUE,
      media_type_present |-> TRUE,
      all_required_lengths_ok |-> TRUE,
      media_type_valid_canonical |-> TRUE], [hash_present |-> TRUE,
      key_present |-> TRUE,
      nonce_present |-> TRUE,
      upload_key_present |-> TRUE,
      media_type_present |-> TRUE,
      all_required_lengths_ok |-> FALSE,
      media_type_valid_canonical |-> TRUE], [hash_present |-> TRUE,
      key_present |-> TRUE,
      nonce_present |-> TRUE,
      upload_key_present |-> TRUE,
      media_type_present |-> TRUE,
      all_required_lengths_ok |-> TRUE,
      media_type_valid_canonical |-> FALSE], [hash_present |-> TRUE,
      key_present |-> FALSE,
      nonce_present |-> TRUE,
      upload_key_present |-> TRUE,
      media_type_present |-> TRUE,
      all_required_lengths_ok |-> TRUE,
      media_type_valid_canonical |-> TRUE], [hash_present |-> TRUE,
      key_present |-> TRUE,
      nonce_present |-> TRUE,
      upload_key_present |-> TRUE,
      media_type_present |-> FALSE,
      all_required_lengths_ok |-> TRUE,
      media_type_valid_canonical |-> TRUE], [hash_present |-> FALSE,
      key_present |-> FALSE,
      nonce_present |-> FALSE,
      upload_key_present |-> TRUE,
      media_type_present |-> FALSE,
      all_required_lengths_ok |-> TRUE,
      media_type_valid_canonical |-> TRUE], [hash_present |-> TRUE,
      key_present |-> FALSE,
      nonce_present |-> FALSE,
      upload_key_present |-> FALSE,
      media_type_present |-> FALSE,
      all_required_lengths_ok |-> TRUE,
      media_type_valid_canonical |-> TRUE]
  >>

(*
  @type: (() => Seq({ allowed_locator_kinds: Seq(Str), commit_otherwise_valid: Bool, component_bytes_otherwise_valid: Bool, endpoint_reachable: Bool, endpoint_trusted: Bool, locator_kind: Str, permitted_to_contact_endpoint: Bool }));
*)
MediaValidationChoices ==
  <<
    [locator_kind |-> "blossom-v1",
      allowed_locator_kinds |-> <<"blossom-v1">>,
      endpoint_reachable |-> TRUE,
      endpoint_trusted |-> TRUE,
      permitted_to_contact_endpoint |-> TRUE,
      component_bytes_otherwise_valid |-> TRUE,
      commit_otherwise_valid |-> TRUE], [locator_kind |-> "blossom-v1",
      allowed_locator_kinds |-> <<"blossom-v1">>,
      endpoint_reachable |-> FALSE,
      endpoint_trusted |-> FALSE,
      permitted_to_contact_endpoint |-> FALSE,
      component_bytes_otherwise_valid |-> TRUE,
      commit_otherwise_valid |-> TRUE], [locator_kind |-> "ipfs",
      allowed_locator_kinds |-> <<"blossom-v1">>,
      endpoint_reachable |-> TRUE,
      endpoint_trusted |-> TRUE,
      permitted_to_contact_endpoint |-> TRUE,
      component_bytes_otherwise_valid |-> TRUE,
      commit_otherwise_valid |-> TRUE], [locator_kind |-> "blossom-v2",
      allowed_locator_kinds |-> <<"blossom-v1", "blossom-v2">>,
      endpoint_reachable |-> FALSE,
      endpoint_trusted |-> TRUE,
      permitted_to_contact_endpoint |-> FALSE,
      component_bytes_otherwise_valid |-> FALSE,
      commit_otherwise_valid |-> FALSE], [locator_kind |-> "blossom-v1",
      allowed_locator_kinds |-> <<"blossom-v2">>,
      endpoint_reachable |-> TRUE,
      endpoint_trusted |-> FALSE,
      permitted_to_contact_endpoint |-> TRUE,
      component_bytes_otherwise_valid |-> FALSE,
      commit_otherwise_valid |-> TRUE]
  >>

(*
  @type: (() => Seq({ application_profile_policy_disallows_removal: Bool, commit_authorized_otherwise_valid: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_groupcontext_app_components: Bool }));
*)
MediaRemovalChoices ==
  <<
    [commit_authorized_otherwise_valid |-> TRUE,
      same_commit_updates_groupcontext_app_components |-> TRUE,
      resulting_state_still_lists_component_required |-> FALSE,
      application_profile_policy_disallows_removal |-> FALSE], [commit_authorized_otherwise_valid |->
        TRUE,
      same_commit_updates_groupcontext_app_components |-> FALSE,
      resulting_state_still_lists_component_required |-> FALSE,
      application_profile_policy_disallows_removal |-> FALSE], [commit_authorized_otherwise_valid |->
        TRUE,
      same_commit_updates_groupcontext_app_components |-> TRUE,
      resulting_state_still_lists_component_required |-> TRUE,
      application_profile_policy_disallows_removal |-> FALSE], [commit_authorized_otherwise_valid |->
        FALSE,
      same_commit_updates_groupcontext_app_components |-> TRUE,
      resulting_state_still_lists_component_required |-> FALSE,
      application_profile_policy_disallows_removal |-> FALSE], [commit_authorized_otherwise_valid |->
        TRUE,
      same_commit_updates_groupcontext_app_components |-> TRUE,
      resulting_state_still_lists_component_required |-> FALSE,
      application_profile_policy_disallows_removal |-> TRUE]
  >>

(*
  @type: (() => Seq({ atomically_adds_v2_component: Bool, commit_authorized: Bool, commit_otherwise_valid: Bool, removes_v1_component_state: Bool, replaces_0x8008_with_0x800b_in_app_components: Bool }));
*)
MediaMigrationChoices ==
  <<
    [commit_authorized |-> TRUE,
      atomically_adds_v2_component |-> TRUE,
      replaces_0x8008_with_0x800b_in_app_components |-> TRUE,
      removes_v1_component_state |-> TRUE,
      commit_otherwise_valid |-> TRUE], [commit_authorized |-> TRUE,
      atomically_adds_v2_component |-> TRUE,
      replaces_0x8008_with_0x800b_in_app_components |-> TRUE,
      removes_v1_component_state |-> FALSE,
      commit_otherwise_valid |-> TRUE], [commit_authorized |-> TRUE,
      atomically_adds_v2_component |-> TRUE,
      replaces_0x8008_with_0x800b_in_app_components |-> FALSE,
      removes_v1_component_state |-> TRUE,
      commit_otherwise_valid |-> TRUE], [commit_authorized |-> TRUE,
      atomically_adds_v2_component |-> FALSE,
      replaces_0x8008_with_0x800b_in_app_components |-> TRUE,
      removes_v1_component_state |-> TRUE,
      commit_otherwise_valid |-> TRUE], [commit_authorized |-> FALSE,
      atomically_adds_v2_component |-> TRUE,
      replaces_0x8008_with_0x800b_in_app_components |-> TRUE,
      removes_v1_component_state |-> TRUE,
      commit_otherwise_valid |-> TRUE], [commit_authorized |-> TRUE,
      atomically_adds_v2_component |-> TRUE,
      replaces_0x8008_with_0x800b_in_app_components |-> TRUE,
      removes_v1_component_state |-> TRUE,
      commit_otherwise_valid |-> FALSE]
  >>

(*
  @type: (() => Seq({ duration_in_u64: Bool, local_ui_refuses_to_enable: Bool, protocol_data_kind: Str, protocol_retention_allows_discard: Bool, state_otherwise_valid: Bool }));
*)
RetentionValidationChoices ==
  <<
    [duration_in_u64 |-> TRUE,
      state_otherwise_valid |-> TRUE,
      local_ui_refuses_to_enable |-> TRUE,
      protocol_retention_allows_discard |-> TRUE,
      protocol_data_kind |-> "mls_state"], [duration_in_u64 |-> TRUE,
      state_otherwise_valid |-> TRUE,
      local_ui_refuses_to_enable |-> TRUE,
      protocol_retention_allows_discard |-> FALSE,
      protocol_data_kind |-> "retained_anchor"], [duration_in_u64 |-> TRUE,
      state_otherwise_valid |-> TRUE,
      local_ui_refuses_to_enable |-> FALSE,
      protocol_retention_allows_discard |-> FALSE,
      protocol_data_kind |-> "pending_message_record"], [duration_in_u64 |->
        TRUE,
      state_otherwise_valid |-> TRUE,
      local_ui_refuses_to_enable |-> FALSE,
      protocol_retention_allows_discard |-> TRUE,
      protocol_data_kind |-> "publish_obligation"], [duration_in_u64 |-> TRUE,
      state_otherwise_valid |-> FALSE,
      local_ui_refuses_to_enable |-> TRUE,
      protocol_retention_allows_discard |-> FALSE,
      protocol_data_kind |-> "other_protocol_data"], [duration_in_u64 |-> FALSE,
      state_otherwise_valid |-> TRUE,
      local_ui_refuses_to_enable |-> FALSE,
      protocol_retention_allows_discard |-> TRUE,
      protocol_data_kind |-> "mls_state"]
  >>

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
avatarProposalAuthorizedRule(x_154) ==
  x_154["operation"] = "proposal" /\ x_154["sender_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
avatarUpdateCommitAuthorizedRule(x_168) ==
  x_168["operation"] = "commit_update" /\ x_168["committer_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
avatarRemovalCommitAuthorizedRule(x_182) ==
  x_182["operation"] = "commit_removal" /\ x_182["committer_is_active_admin"]

(*
  @type: (({ both_components_present: Bool, dim_present: Bool, hint_uninterpretable: Bool, local_contact_or_render_allowed: Bool, thumbhash_present: Bool, url_present: Bool, url_valid_normalized: Bool }) => Bool);
*)
avatarStateValidRule(x_202) ==
  IF x_202["url_present"]
  THEN x_202["url_valid_normalized"]
  ELSE ~(x_202["dim_present"] \/ x_202["thumbhash_present"])

(*
  @type: (({ both_components_present: Bool, dim_present: Bool, hint_uninterpretable: Bool, local_contact_or_render_allowed: Bool, thumbhash_present: Bool, url_present: Bool, url_valid_normalized: Bool }) => Bool);
*)
avatarUninterpretedHintInvalidatesRule(x_208) == FALSE

(*
  @type: (({ both_components_present: Bool, dim_present: Bool, hint_uninterpretable: Bool, local_contact_or_render_allowed: Bool, thumbhash_present: Bool, url_present: Bool, url_valid_normalized: Bool }) => Bool);
*)
avatarLocalContactPolicyAffectsValidityRule(x_214) == FALSE

(*
  @type: (({ both_components_present: Bool, dim_present: Bool, hint_uninterpretable: Bool, local_contact_or_render_allowed: Bool, thumbhash_present: Bool, url_present: Bool, url_valid_normalized: Bool }) => Bool);
*)
avatarBothComponentsAllowedRule(x_220) == TRUE

(*
  @type: (({ decrypt_attempted: Bool, failure_kind: Str, fresh_upload_keypair: Bool, key_nonce_generated_random: Bool, key_nonce_reused: Bool, role: Str, uses_account_identity_key: Bool, verified_hash_before_decrypt: Bool }) => Bool);
*)
blossomProducerKeyMaterialCompliantRule(x_240) ==
  IF x_240["role"] = "producer"
  THEN x_240["key_nonce_generated_random"] /\ ~(x_240["key_nonce_reused"])
  ELSE TRUE

(*
  @type: (({ decrypt_attempted: Bool, failure_kind: Str, fresh_upload_keypair: Bool, key_nonce_generated_random: Bool, key_nonce_reused: Bool, role: Str, uses_account_identity_key: Bool, verified_hash_before_decrypt: Bool }) => Bool);
*)
blossomUploadKeyCompliantRule(x_260) ==
  IF x_260["role"] = "producer"
  THEN x_260["fresh_upload_keypair"] /\ ~(x_260["uses_account_identity_key"])
  ELSE TRUE

(*
  @type: (({ decrypt_attempted: Bool, failure_kind: Str, fresh_upload_keypair: Bool, key_nonce_generated_random: Bool, key_nonce_reused: Bool, role: Str, uses_account_identity_key: Bool, verified_hash_before_decrypt: Bool }) => Bool);
*)
blossomDecryptPathCompliantRule(x_280) ==
  IF x_280["role"] = "fetcher"
  THEN ~(x_280["decrypt_attempted"]) \/ x_280["verified_hash_before_decrypt"]
  ELSE TRUE

(*
  @type: (({ decrypt_attempted: Bool, failure_kind: Str, fresh_upload_keypair: Bool, key_nonce_generated_random: Bool, key_nonce_reused: Bool, role: Str, uses_account_identity_key: Bool, verified_hash_before_decrypt: Bool }) => Bool);
*)
blossomFetchFailureInvalidatesStateRule(x_286) == FALSE

(*
  @type: (({ decrypt_attempted: Bool, failure_kind: Str, fresh_upload_keypair: Bool, key_nonce_generated_random: Bool, key_nonce_reused: Bool, role: Str, uses_account_identity_key: Bool, verified_hash_before_decrypt: Bool }) => Bool);
*)
blossomFetchFailureInvalidatesCommitRule(x_292) == FALSE

(*
  @type: (({ all_required_lengths_ok: Bool, hash_present: Bool, key_present: Bool, media_type_present: Bool, media_type_valid_canonical: Bool, nonce_present: Bool, upload_key_present: Bool }) => Bool);
*)
blossomStateValidRule(x_351) ==
  IF (((~(x_351["hash_present"]) /\ ~(x_351["key_present"]))
        /\ ~(x_351["nonce_present"]))
      /\ ~(x_351["upload_key_present"]))
    /\ ~(x_351["media_type_present"])
  THEN TRUE
  ELSE IF (((x_351["hash_present"] /\ x_351["key_present"])
        /\ x_351["nonce_present"])
      /\ x_351["upload_key_present"])
    /\ x_351["media_type_present"]
  THEN x_351["all_required_lengths_ok"] /\ x_351["media_type_valid_canonical"]
  ELSE FALSE

(*
  @type: (({ allowed_locator_kinds: Seq(Str), commit_otherwise_valid: Bool, component_bytes_otherwise_valid: Bool, endpoint_reachable: Bool, endpoint_trusted: Bool, locator_kind: Str, permitted_to_contact_endpoint: Bool }) => Bool);
*)
mediaLocatorKindPermittedRule(x_372) ==
  \E j_370 \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var0 == DOMAIN (x_372["allowed_locator_kinds"])
  IN
  IF __quint_var0 = {}
  THEN {}
  ELSE (__quint_var0 \union {0}) \ {(Len(x_372["allowed_locator_kinds"]))}:
    x_372["allowed_locator_kinds"][(j_370 + 1)] = x_372["locator_kind"]

(*
  @type: (({ allowed_locator_kinds: Seq(Str), commit_otherwise_valid: Bool, component_bytes_otherwise_valid: Bool, endpoint_reachable: Bool, endpoint_trusted: Bool, locator_kind: Str, permitted_to_contact_endpoint: Bool }) => Bool);
*)
mediaComponentValidRule(x_380) == x_380["component_bytes_otherwise_valid"]

(*
  @type: (({ allowed_locator_kinds: Seq(Str), commit_otherwise_valid: Bool, component_bytes_otherwise_valid: Bool, endpoint_reachable: Bool, endpoint_trusted: Bool, locator_kind: Str, permitted_to_contact_endpoint: Bool }) => Bool);
*)
mediaCommitValidRule(x_388) == x_388["commit_otherwise_valid"]

(*
  @type: (({ allowed_locator_kinds: Seq(Str), commit_otherwise_valid: Bool, component_bytes_otherwise_valid: Bool, endpoint_reachable: Bool, endpoint_trusted: Bool, locator_kind: Str, permitted_to_contact_endpoint: Bool }) => Bool);
*)
mediaLocalPolicyAffectsComponentValidityRule(x_394) == FALSE

(*
  @type: (({ allowed_locator_kinds: Seq(Str), commit_otherwise_valid: Bool, component_bytes_otherwise_valid: Bool, endpoint_reachable: Bool, endpoint_trusted: Bool, locator_kind: Str, permitted_to_contact_endpoint: Bool }) => Bool);
*)
mediaLocalPolicyAffectsCommitValidityRule(x_400) == FALSE

(*
  @type: (({ application_profile_policy_disallows_removal: Bool, commit_authorized_otherwise_valid: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_groupcontext_app_components: Bool }) => Bool);
*)
mediaRemovalCommitValidRule(x_413) ==
  x_413["commit_authorized_otherwise_valid"]
    /\ ~(x_413["resulting_state_still_lists_component_required"])

(*
  @type: (({ application_profile_policy_disallows_removal: Bool, commit_authorized_otherwise_valid: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_groupcontext_app_components: Bool }) => Bool);
*)
mediaAppProfilePolicyInvalidatesRemovalRule(x_430) == FALSE

(*
  @type: (({ atomically_adds_v2_component: Bool, commit_authorized: Bool, commit_otherwise_valid: Bool, removes_v1_component_state: Bool, replaces_0x8008_with_0x800b_in_app_components: Bool }) => Bool);
*)
mediaMigrationPermittedRule(x_454) ==
  (((x_454["commit_authorized"] /\ x_454["atomically_adds_v2_component"])
        /\ x_454["replaces_0x8008_with_0x800b_in_app_components"])
      /\ x_454["removes_v1_component_state"])
    /\ x_454["commit_otherwise_valid"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
blossomUpdateCommitAuthorizedRule(x_468) ==
  x_468["operation"] = "commit_update" /\ x_468["committer_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
blossomProposalAuthorizedRule(x_482) ==
  x_482["operation"] = "proposal" /\ x_482["sender_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
blossomRemovalCommitAuthorizedRule(x_496) ==
  x_496["operation"] = "commit_removal" /\ x_496["committer_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
mediaProposalAuthorizedRule(x_510) ==
  x_510["operation"] = "proposal" /\ x_510["sender_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
mediaUpdateCommitAuthorizedRule(x_524) ==
  x_524["operation"] = "commit_update" /\ x_524["committer_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
mediaRemovalCommitAuthorizedRule(x_538) ==
  x_538["operation"] = "commit_removal" /\ x_538["committer_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
profileProposalAuthorizedRule(x_552) ==
  x_552["operation"] = "proposal" /\ x_552["sender_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
profileUpdateCommitAuthorizedRule(x_566) ==
  x_566["operation"] = "commit_update" /\ x_566["committer_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
profileRemovalCommitAuthorizedRule(x_580) ==
  x_580["operation"] = "commit_removal" /\ x_580["committer_is_active_admin"]

(*
  @type: (({ duration_in_u64: Bool, local_ui_refuses_to_enable: Bool, protocol_data_kind: Str, protocol_retention_allows_discard: Bool, state_otherwise_valid: Bool }) => Bool);
*)
retentionReceivedStateValidRule(x_592) ==
  x_592["duration_in_u64"] /\ x_592["state_otherwise_valid"]

(*
  @type: (({ duration_in_u64: Bool, local_ui_refuses_to_enable: Bool, protocol_data_kind: Str, protocol_retention_allows_discard: Bool, state_otherwise_valid: Bool }) => Bool);
*)
retentionLocalCapInvalidatesReceivedStateRule(x_598) == FALSE

(*
  @type: (({ duration_in_u64: Bool, local_ui_refuses_to_enable: Bool, protocol_data_kind: Str, protocol_retention_allows_discard: Bool, state_otherwise_valid: Bool }) => Bool);
*)
retentionForcesDeletionBeforeProtocolAllowsRule(x_604) == FALSE

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
retentionProposalAuthorizedRule(x_618) ==
  x_618["operation"] = "proposal" /\ x_618["sender_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
retentionUpdateCommitAuthorizedRule(x_632) ==
  x_632["operation"] = "commit_update" /\ x_632["committer_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
retentionRemovalCommitAuthorizedRule(x_646) ==
  x_646["operation"] = "commit_removal" /\ x_646["committer_is_active_admin"]

(*
  @type: (() => Seq({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }));
*)
AuthChoices ==
  <<
    [operation |-> "proposal",
      sender_is_active_admin |-> TRUE,
      committer_is_active_admin |-> FALSE], [operation |-> "proposal",
      sender_is_active_admin |-> FALSE,
      committer_is_active_admin |-> TRUE], [operation |-> "commit_update",
      sender_is_active_admin |-> FALSE,
      committer_is_active_admin |-> TRUE], [operation |-> "commit_update",
      sender_is_active_admin |-> TRUE,
      committer_is_active_admin |-> FALSE], [operation |-> "commit_removal",
      sender_is_active_admin |-> FALSE,
      committer_is_active_admin |-> TRUE], [operation |-> "commit_removal",
      sender_is_active_admin |-> TRUE,
      committer_is_active_admin |-> FALSE]
  >>

(*
  @type: (() => Seq({ both_components_present: Bool, dim_present: Bool, hint_uninterpretable: Bool, local_contact_or_render_allowed: Bool, thumbhash_present: Bool, url_present: Bool, url_valid_normalized: Bool }));
*)
AvatarValidationChoices ==
  <<
    [url_present |-> TRUE,
      dim_present |-> FALSE,
      thumbhash_present |-> FALSE,
      url_valid_normalized |-> TRUE,
      hint_uninterpretable |-> FALSE,
      local_contact_or_render_allowed |-> FALSE,
      both_components_present |-> FALSE], [url_present |-> TRUE,
      dim_present |-> TRUE,
      thumbhash_present |-> TRUE,
      url_valid_normalized |-> TRUE,
      hint_uninterpretable |-> TRUE,
      local_contact_or_render_allowed |-> FALSE,
      both_components_present |-> TRUE], [url_present |-> FALSE,
      dim_present |-> TRUE,
      thumbhash_present |-> FALSE,
      url_valid_normalized |-> FALSE,
      hint_uninterpretable |-> FALSE,
      local_contact_or_render_allowed |-> TRUE,
      both_components_present |-> FALSE], [url_present |-> FALSE,
      dim_present |-> FALSE,
      thumbhash_present |-> TRUE,
      url_valid_normalized |-> FALSE,
      hint_uninterpretable |-> TRUE,
      local_contact_or_render_allowed |-> TRUE,
      both_components_present |-> FALSE], [url_present |-> FALSE,
      dim_present |-> FALSE,
      thumbhash_present |-> FALSE,
      url_valid_normalized |-> FALSE,
      hint_uninterpretable |-> FALSE,
      local_contact_or_render_allowed |-> FALSE,
      both_components_present |-> TRUE], [url_present |-> TRUE,
      dim_present |-> FALSE,
      thumbhash_present |-> FALSE,
      url_valid_normalized |-> FALSE,
      hint_uninterpretable |-> FALSE,
      local_contact_or_render_allowed |-> TRUE,
      both_components_present |-> FALSE]
  >>

(*
  @type: (() => Seq({ decrypt_attempted: Bool, failure_kind: Str, fresh_upload_keypair: Bool, key_nonce_generated_random: Bool, key_nonce_reused: Bool, role: Str, uses_account_identity_key: Bool, verified_hash_before_decrypt: Bool }));
*)
BlossomMaterialChoices ==
  <<
    [role |-> "producer",
      key_nonce_generated_random |-> TRUE,
      key_nonce_reused |-> FALSE,
      fresh_upload_keypair |-> TRUE,
      uses_account_identity_key |-> FALSE,
      decrypt_attempted |-> FALSE,
      verified_hash_before_decrypt |-> FALSE,
      failure_kind |-> "none"], [role |-> "producer",
      key_nonce_generated_random |-> TRUE,
      key_nonce_reused |-> TRUE,
      fresh_upload_keypair |-> TRUE,
      uses_account_identity_key |-> FALSE,
      decrypt_attempted |-> FALSE,
      verified_hash_before_decrypt |-> FALSE,
      failure_kind |-> "none"], [role |-> "producer",
      key_nonce_generated_random |-> FALSE,
      key_nonce_reused |-> FALSE,
      fresh_upload_keypair |-> TRUE,
      uses_account_identity_key |-> FALSE,
      decrypt_attempted |-> FALSE,
      verified_hash_before_decrypt |-> FALSE,
      failure_kind |-> "none"], [role |-> "producer",
      key_nonce_generated_random |-> TRUE,
      key_nonce_reused |-> FALSE,
      fresh_upload_keypair |-> FALSE,
      uses_account_identity_key |-> FALSE,
      decrypt_attempted |-> FALSE,
      verified_hash_before_decrypt |-> FALSE,
      failure_kind |-> "none"], [role |-> "producer",
      key_nonce_generated_random |-> TRUE,
      key_nonce_reused |-> FALSE,
      fresh_upload_keypair |-> TRUE,
      uses_account_identity_key |-> TRUE,
      decrypt_attempted |-> FALSE,
      verified_hash_before_decrypt |-> FALSE,
      failure_kind |-> "none"], [role |-> "fetcher",
      key_nonce_generated_random |-> TRUE,
      key_nonce_reused |-> FALSE,
      fresh_upload_keypair |-> TRUE,
      uses_account_identity_key |-> FALSE,
      decrypt_attempted |-> TRUE,
      verified_hash_before_decrypt |-> TRUE,
      failure_kind |-> "none"], [role |-> "fetcher",
      key_nonce_generated_random |-> TRUE,
      key_nonce_reused |-> FALSE,
      fresh_upload_keypair |-> TRUE,
      uses_account_identity_key |-> FALSE,
      decrypt_attempted |-> TRUE,
      verified_hash_before_decrypt |-> FALSE,
      failure_kind |-> "none"], [role |-> "fetcher",
      key_nonce_generated_random |-> TRUE,
      key_nonce_reused |-> FALSE,
      fresh_upload_keypair |-> TRUE,
      uses_account_identity_key |-> FALSE,
      decrypt_attempted |-> FALSE,
      verified_hash_before_decrypt |-> FALSE,
      failure_kind |-> "fetch_failed"], [role |-> "fetcher",
      key_nonce_generated_random |-> TRUE,
      key_nonce_reused |-> FALSE,
      fresh_upload_keypair |-> TRUE,
      uses_account_identity_key |-> FALSE,
      decrypt_attempted |-> FALSE,
      verified_hash_before_decrypt |-> FALSE,
      failure_kind |-> "hash_mismatch"], [role |-> "fetcher",
      key_nonce_generated_random |-> TRUE,
      key_nonce_reused |-> FALSE,
      fresh_upload_keypair |-> TRUE,
      uses_account_identity_key |-> FALSE,
      decrypt_attempted |-> TRUE,
      verified_hash_before_decrypt |-> TRUE,
      failure_kind |-> "decryption_failed"]
  >>

VARIABLE
  (*
    @type: { avatar_auth_events: Seq({ input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool }), avatar_validation_events: Seq({ both_components_allowed: Bool, input: { both_components_present: Bool, dim_present: Bool, hint_uninterpretable: Bool, local_contact_or_render_allowed: Bool, thumbhash_present: Bool, url_present: Bool, url_valid_normalized: Bool }, local_contact_policy_affects_validity: Bool, state_valid: Bool, uninterpreted_hint_invalidates: Bool }), blossom_auth_events: Seq({ input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool }), blossom_material_events: Seq({ decrypt_path_compliant: Bool, fetch_failure_invalidates_commit: Bool, fetch_failure_invalidates_state: Bool, input: { decrypt_attempted: Bool, failure_kind: Str, fresh_upload_keypair: Bool, key_nonce_generated_random: Bool, key_nonce_reused: Bool, role: Str, uses_account_identity_key: Bool, verified_hash_before_decrypt: Bool }, producer_key_material_compliant: Bool, upload_key_compliant: Bool }), blossom_validation_events: Seq({ input: { all_required_lengths_ok: Bool, hash_present: Bool, key_present: Bool, media_type_present: Bool, media_type_valid_canonical: Bool, nonce_present: Bool, upload_key_present: Bool }, state_valid: Bool }), media_auth_events: Seq({ input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool }), media_migration_events: Seq({ atomic_migration_permitted: Bool, input: { atomically_adds_v2_component: Bool, commit_authorized: Bool, commit_otherwise_valid: Bool, removes_v1_component_state: Bool, replaces_0x8008_with_0x800b_in_app_components: Bool } }), media_removal_events: Seq({ app_profile_policy_invalidates_removal: Bool, input: { application_profile_policy_disallows_removal: Bool, commit_authorized_otherwise_valid: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_groupcontext_app_components: Bool }, removal_commit_valid: Bool, same_commit_removal_permitted: Bool }), media_validation_events: Seq({ commit_valid: Bool, component_valid: Bool, input: { allowed_locator_kinds: Seq(Str), commit_otherwise_valid: Bool, component_bytes_otherwise_valid: Bool, endpoint_reachable: Bool, endpoint_trusted: Bool, locator_kind: Str, permitted_to_contact_endpoint: Bool }, local_policy_affects_commit_validity: Bool, local_policy_affects_component_validity: Bool, locator_kind_permitted: Bool }), profile_auth_events: Seq({ input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool }), retention_auth_events: Seq({ input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool }), retention_validation_events: Seq({ forces_deletion_before_protocol_allows: Bool, input: { duration_in_u64: Bool, local_ui_refuses_to_enable: Bool, protocol_data_kind: Str, protocol_retention_allows_discard: Bool, state_otherwise_valid: Bool }, local_cap_invalidates_received_state: Bool, received_state_valid: Bool }) };
  *)
  s

(*
  @type: (({ application_profile_policy_disallows_removal: Bool, commit_authorized_otherwise_valid: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_groupcontext_app_components: Bool }) => Bool);
*)
mediaSameCommitRemovalPermittedRule(x_424) ==
  mediaRemovalCommitValidRule(x_424)
    /\ x_424["same_commit_updates_groupcontext_app_components"]

(*
  @type: (() => Bool);
*)
init ==
  s
      = [avatar_validation_events |-> <<>>,
        avatar_auth_events |-> <<>>,
        blossom_material_events |-> <<>>,
        blossom_validation_events |-> <<>>,
        blossom_auth_events |-> <<>>,
        media_validation_events |-> <<>>,
        media_auth_events |-> <<>>,
        media_removal_events |-> <<>>,
        media_migration_events |-> <<>>,
        profile_auth_events |-> <<>>,
        retention_validation_events |-> <<>>,
        retention_auth_events |-> <<>>]

(*
  @type: (({ both_components_present: Bool, dim_present: Bool, hint_uninterpretable: Bool, local_contact_or_render_allowed: Bool, thumbhash_present: Bool, url_present: Bool, url_valid_normalized: Bool }) => Bool);
*)
attemptAvatarValidation(x_1421) ==
  LET (*
    @type: (() => { both_components_allowed: Bool, input: { both_components_present: Bool, dim_present: Bool, hint_uninterpretable: Bool, local_contact_or_render_allowed: Bool, thumbhash_present: Bool, url_present: Bool, url_valid_normalized: Bool }, local_contact_policy_affects_validity: Bool, state_valid: Bool, uninterpreted_hint_invalidates: Bool });
  *)
  ev ==
    [input |-> x_1421,
      state_valid |-> avatarStateValidRule(x_1421),
      uninterpreted_hint_invalidates |->
        avatarUninterpretedHintInvalidatesRule(x_1421),
      local_contact_policy_affects_validity |->
        avatarLocalContactPolicyAffectsValidityRule(x_1421),
      both_components_allowed |-> avatarBothComponentsAllowedRule(x_1421)]
  IN
  s'
      := [
        s EXCEPT
          !["avatar_validation_events"] =
            Append(s["avatar_validation_events"], (ev))
      ]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
attemptAvatarAuth(x_1452) ==
  LET (*
    @type: (() => { input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool });
  *)
  ev ==
    [input |-> x_1452,
      proposal_authorized |-> avatarProposalAuthorizedRule(x_1452),
      update_commit_authorized |-> avatarUpdateCommitAuthorizedRule(x_1452),
      removal_commit_authorized |-> avatarRemovalCommitAuthorizedRule(x_1452)]
  IN
  s'
      := [
        s EXCEPT
          !["avatar_auth_events"] = Append(s["avatar_auth_events"], (ev))
      ]

(*
  @type: (({ decrypt_attempted: Bool, failure_kind: Str, fresh_upload_keypair: Bool, key_nonce_generated_random: Bool, key_nonce_reused: Bool, role: Str, uses_account_identity_key: Bool, verified_hash_before_decrypt: Bool }) => Bool);
*)
attemptBlossomMaterial(x_1489) ==
  LET (*
    @type: (() => { decrypt_path_compliant: Bool, fetch_failure_invalidates_commit: Bool, fetch_failure_invalidates_state: Bool, input: { decrypt_attempted: Bool, failure_kind: Str, fresh_upload_keypair: Bool, key_nonce_generated_random: Bool, key_nonce_reused: Bool, role: Str, uses_account_identity_key: Bool, verified_hash_before_decrypt: Bool }, producer_key_material_compliant: Bool, upload_key_compliant: Bool });
  *)
  ev ==
    [input |-> x_1489,
      producer_key_material_compliant |->
        blossomProducerKeyMaterialCompliantRule(x_1489),
      upload_key_compliant |-> blossomUploadKeyCompliantRule(x_1489),
      decrypt_path_compliant |-> blossomDecryptPathCompliantRule(x_1489),
      fetch_failure_invalidates_state |->
        blossomFetchFailureInvalidatesStateRule(x_1489),
      fetch_failure_invalidates_commit |->
        blossomFetchFailureInvalidatesCommitRule(x_1489)]
  IN
  s'
      := [
        s EXCEPT
          !["blossom_material_events"] =
            Append(s["blossom_material_events"], (ev))
      ]

(*
  @type: (({ all_required_lengths_ok: Bool, hash_present: Bool, key_present: Bool, media_type_present: Bool, media_type_valid_canonical: Bool, nonce_present: Bool, upload_key_present: Bool }) => Bool);
*)
attemptBlossomValidation(x_1514) ==
  LET (*
    @type: (() => { input: { all_required_lengths_ok: Bool, hash_present: Bool, key_present: Bool, media_type_present: Bool, media_type_valid_canonical: Bool, nonce_present: Bool, upload_key_present: Bool }, state_valid: Bool });
  *)
  ev == [input |-> x_1514, state_valid |-> blossomStateValidRule(x_1514)]
  IN
  s'
      := [
        s EXCEPT
          !["blossom_validation_events"] =
            Append(s["blossom_validation_events"], (ev))
      ]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
attemptBlossomAuth(x_1545) ==
  LET (*
    @type: (() => { input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool });
  *)
  ev ==
    [input |-> x_1545,
      proposal_authorized |-> blossomProposalAuthorizedRule(x_1545),
      update_commit_authorized |-> blossomUpdateCommitAuthorizedRule(x_1545),
      removal_commit_authorized |-> blossomRemovalCommitAuthorizedRule(x_1545)]
  IN
  s'
      := [
        s EXCEPT
          !["blossom_auth_events"] = Append(s["blossom_auth_events"], (ev))
      ]

(*
  @type: (({ allowed_locator_kinds: Seq(Str), commit_otherwise_valid: Bool, component_bytes_otherwise_valid: Bool, endpoint_reachable: Bool, endpoint_trusted: Bool, locator_kind: Str, permitted_to_contact_endpoint: Bool }) => Bool);
*)
attemptMediaValidation(x_1582) ==
  LET (*
    @type: (() => { commit_valid: Bool, component_valid: Bool, input: { allowed_locator_kinds: Seq(Str), commit_otherwise_valid: Bool, component_bytes_otherwise_valid: Bool, endpoint_reachable: Bool, endpoint_trusted: Bool, locator_kind: Str, permitted_to_contact_endpoint: Bool }, local_policy_affects_commit_validity: Bool, local_policy_affects_component_validity: Bool, locator_kind_permitted: Bool });
  *)
  ev ==
    [input |-> x_1582,
      locator_kind_permitted |-> mediaLocatorKindPermittedRule(x_1582),
      component_valid |-> mediaComponentValidRule(x_1582),
      commit_valid |-> mediaCommitValidRule(x_1582),
      local_policy_affects_component_validity |->
        mediaLocalPolicyAffectsComponentValidityRule(x_1582),
      local_policy_affects_commit_validity |->
        mediaLocalPolicyAffectsCommitValidityRule(x_1582)]
  IN
  s'
      := [
        s EXCEPT
          !["media_validation_events"] =
            Append(s["media_validation_events"], (ev))
      ]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
attemptMediaAuth(x_1613) ==
  LET (*
    @type: (() => { input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool });
  *)
  ev ==
    [input |-> x_1613,
      proposal_authorized |-> mediaProposalAuthorizedRule(x_1613),
      update_commit_authorized |-> mediaUpdateCommitAuthorizedRule(x_1613),
      removal_commit_authorized |-> mediaRemovalCommitAuthorizedRule(x_1613)]
  IN
  s'
      := [
        s EXCEPT
          !["media_auth_events"] = Append(s["media_auth_events"], (ev))
      ]

(*
  @type: (({ atomically_adds_v2_component: Bool, commit_authorized: Bool, commit_otherwise_valid: Bool, removes_v1_component_state: Bool, replaces_0x8008_with_0x800b_in_app_components: Bool }) => Bool);
*)
attemptMediaMigration(x_1669) ==
  LET (*
    @type: (() => { atomic_migration_permitted: Bool, input: { atomically_adds_v2_component: Bool, commit_authorized: Bool, commit_otherwise_valid: Bool, removes_v1_component_state: Bool, replaces_0x8008_with_0x800b_in_app_components: Bool } });
  *)
  ev ==
    [input |-> x_1669,
      atomic_migration_permitted |-> mediaMigrationPermittedRule(x_1669)]
  IN
  s'
      := [
        s EXCEPT
          !["media_migration_events"] =
            Append(s["media_migration_events"], (ev))
      ]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
attemptProfileAuth(x_1700) ==
  LET (*
    @type: (() => { input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool });
  *)
  ev ==
    [input |-> x_1700,
      proposal_authorized |-> profileProposalAuthorizedRule(x_1700),
      update_commit_authorized |-> profileUpdateCommitAuthorizedRule(x_1700),
      removal_commit_authorized |-> profileRemovalCommitAuthorizedRule(x_1700)]
  IN
  s'
      := [
        s EXCEPT
          !["profile_auth_events"] = Append(s["profile_auth_events"], (ev))
      ]

(*
  @type: (({ duration_in_u64: Bool, local_ui_refuses_to_enable: Bool, protocol_data_kind: Str, protocol_retention_allows_discard: Bool, state_otherwise_valid: Bool }) => Bool);
*)
attemptRetentionValidation(x_1731) ==
  LET (*
    @type: (() => { forces_deletion_before_protocol_allows: Bool, input: { duration_in_u64: Bool, local_ui_refuses_to_enable: Bool, protocol_data_kind: Str, protocol_retention_allows_discard: Bool, state_otherwise_valid: Bool }, local_cap_invalidates_received_state: Bool, received_state_valid: Bool });
  *)
  ev ==
    [input |-> x_1731,
      received_state_valid |-> retentionReceivedStateValidRule(x_1731),
      local_cap_invalidates_received_state |->
        retentionLocalCapInvalidatesReceivedStateRule(x_1731),
      forces_deletion_before_protocol_allows |->
        retentionForcesDeletionBeforeProtocolAllowsRule(x_1731)]
  IN
  s'
      := [
        s EXCEPT
          !["retention_validation_events"] =
            Append(s["retention_validation_events"], (ev))
      ]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
attemptRetentionAuth(x_1762) ==
  LET (*
    @type: (() => { input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool });
  *)
  ev ==
    [input |-> x_1762,
      proposal_authorized |-> retentionProposalAuthorizedRule(x_1762),
      update_commit_authorized |-> retentionUpdateCommitAuthorizedRule(x_1762),
      removal_commit_authorized |-> retentionRemovalCommitAuthorizedRule(x_1762)]
  IN
  s'
      := [
        s EXCEPT
          !["retention_auth_events"] = Append(s["retention_auth_events"], (ev))
      ]

(*
  @type: (({ application_profile_policy_disallows_removal: Bool, commit_authorized_otherwise_valid: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_groupcontext_app_components: Bool }) => Bool);
*)
attemptMediaRemoval(x_1644) ==
  LET (*
    @type: (() => { app_profile_policy_invalidates_removal: Bool, input: { application_profile_policy_disallows_removal: Bool, commit_authorized_otherwise_valid: Bool, resulting_state_still_lists_component_required: Bool, same_commit_updates_groupcontext_app_components: Bool }, removal_commit_valid: Bool, same_commit_removal_permitted: Bool });
  *)
  ev ==
    [input |-> x_1644,
      removal_commit_valid |-> mediaRemovalCommitValidRule(x_1644),
      same_commit_removal_permitted |->
        mediaSameCommitRemovalPermittedRule(x_1644),
      app_profile_policy_invalidates_removal |->
        mediaAppProfilePolicyInvalidatesRemovalRule(x_1644)]
  IN
  s'
      := [
        s EXCEPT
          !["media_removal_events"] = Append(s["media_removal_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomAvatarValidation ==
  \E i \in 0 .. Len((AvatarValidationChoices)) - 1:
    attemptAvatarValidation((AvatarValidationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomAvatarAuth ==
  \E i \in 0 .. Len((AuthChoices)) - 1:
    attemptAvatarAuth((AuthChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomBlossomMaterial ==
  \E i \in 0 .. Len((BlossomMaterialChoices)) - 1:
    attemptBlossomMaterial((BlossomMaterialChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomBlossomValidation ==
  \E i \in 0 .. Len((BlossomValidationChoices)) - 1:
    attemptBlossomValidation((BlossomValidationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomBlossomAuth ==
  \E i \in 0 .. Len((AuthChoices)) - 1:
    attemptBlossomAuth((AuthChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomMediaValidation ==
  \E i \in 0 .. Len((MediaValidationChoices)) - 1:
    attemptMediaValidation((MediaValidationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomMediaAuth ==
  \E i \in 0 .. Len((AuthChoices)) - 1: attemptMediaAuth((AuthChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomMediaMigration ==
  \E i \in 0 .. Len((MediaMigrationChoices)) - 1:
    attemptMediaMigration((MediaMigrationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomProfileAuth ==
  \E i \in 0 .. Len((AuthChoices)) - 1:
    attemptProfileAuth((AuthChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRetentionValidation ==
  \E i \in 0 .. Len((RetentionValidationChoices)) - 1:
    attemptRetentionValidation((RetentionValidationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRetentionAuth ==
  \E i \in 0 .. Len((AuthChoices)) - 1:
    attemptRetentionAuth((AuthChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
randomMediaRemoval ==
  \E i \in 0 .. Len((MediaRemovalChoices)) - 1:
    attemptMediaRemoval((MediaRemovalChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomAvatarValidation
    \/ randomAvatarAuth
    \/ randomBlossomMaterial
    \/ randomBlossomValidation
    \/ randomBlossomAuth
    \/ randomMediaValidation
    \/ randomMediaAuth
    \/ randomMediaRemoval
    \/ randomMediaMigration
    \/ randomProfileAuth
    \/ randomRetentionValidation
    \/ randomRetentionAuth

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
