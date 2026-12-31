// Account identity proof v2 properties over the recorded event-template slice.
// Each predicate independently restates the cited account-identity-proof-v2.md
// clauses; it does not call the model's decision helpers.
module account_identity_proof_properties {
  import types.* from "../protocol/types"
  import account_identity_proof.* from "../protocol/account_identity_proof"

  // P-AIP-ORIGIN-01. account-identity-proof-v2.md L20/1, L108-L109/1,
  // L129-L130/3, L161/6: producers originate proof data only in the LeafNode;
  // the component is not GroupContext state and MUST NOT be created, replaced or
  // removed with AppDataUpdate; receivers reject 0x8009 data in the GroupContext
  // dictionary, GroupInfo, AppEphemeral or SafeAAD and any AppDataUpdate targeting
  // it, even in a v3-only group; a Welcome with GroupInfo data is rejected even
  // when every leaf has a valid proof.
  val P_AIP_ORIGIN_01 = s.origin_events.indices().forall(i => {
    val e = s.origin_events[i]
    val x = e.input
    val producerOk =
      if (x.role == "producer") x.location == "leafnode" else true
    val rejectsPlacement =
      x.role == "receiver" and
        (x.location == "groupcontext" or x.location == "groupinfo" or
          x.location == "app_ephemeral" or x.location == "safe_aad" or
          x.location == "app_data_update")
    val updateForbidden =
      x.location == "app_data_update" and
        (x.operation == "create" or x.operation == "replace" or
          x.operation == "remove")
    val welcomeRejected = x.is_welcome and x.location == "groupinfo"
    and {
      e.producer_origin_valid == producerOk,
      (x.role == "producer" and x.location == "leafnode") implies
        e.producer_origin_valid,
      (x.role == "producer" and x.location == "groupcontext") implies
        not(e.producer_origin_valid),
      (x.role == "producer" and x.location == "groupinfo") implies
        not(e.producer_origin_valid),
      (x.role == "producer" and x.location == "app_ephemeral") implies
        not(e.producer_origin_valid),
      (x.role == "producer" and x.location == "safe_aad") implies
        not(e.producer_origin_valid),
      (x.role == "producer" and x.location == "app_data_update") implies
        not(e.producer_origin_valid),
      e.receiver_rejects_placement == rejectsPlacement,
      (x.role == "receiver" and x.location == "groupcontext") implies
        e.receiver_rejects_placement,
      (x.role == "receiver" and x.location == "groupinfo") implies
        e.receiver_rejects_placement,
      (x.role == "receiver" and x.location == "app_ephemeral") implies
        e.receiver_rejects_placement,
      (x.role == "receiver" and x.location == "safe_aad") implies
        e.receiver_rejects_placement,
      (x.role == "receiver" and x.location == "app_data_update") implies
        e.receiver_rejects_placement,
      (x.role == "receiver" and x.location == "leafnode") implies
        not(e.receiver_rejects_placement),
      (x.role == "receiver" and x.group_requires_v3_only and
        x.location == "groupcontext") implies e.receiver_rejects_placement,
      e.appdataupdate_forbidden == updateForbidden,
      (x.location == "app_data_update" and x.operation == "create") implies
        e.appdataupdate_forbidden,
      (x.location == "app_data_update" and x.operation == "replace") implies
        e.appdataupdate_forbidden,
      (x.location == "app_data_update" and x.operation == "remove") implies
        e.appdataupdate_forbidden,
      (not(x.location == "app_data_update")) implies
        not(e.appdataupdate_forbidden),
      e.welcome_groupinfo_rejected == welcomeRejected,
      (x.is_welcome and x.location == "groupinfo" and
        x.every_leaf_has_valid_proof) implies e.welcome_groupinfo_rejected,
      (not(x.is_welcome)) implies not(e.welcome_groupinfo_rejected)
    }
  })

  val NV_P_AIP_ORIGIN_01 =
    s.origin_events.indices().exists(i => {
      val e = s.origin_events[i]
      val x = e.input
      and {
        x.role == "producer",
        x.location == "groupcontext",
        not(e.producer_origin_valid)
      }
    }) or
    s.origin_events.indices().exists(i => {
      val e = s.origin_events[i]
      val x = e.input
      and {
        x.role == "receiver",
        x.location == "groupcontext",
        x.group_requires_v3_only,
        e.receiver_rejects_placement
      }
    }) or
    s.origin_events.indices().exists(i => {
      val e = s.origin_events[i]
      val x = e.input
      and {
        x.location == "app_data_update",
        x.operation == "create",
        e.appdataupdate_forbidden
      }
    }) or
    s.origin_events.indices().exists(i => {
      val e = s.origin_events[i]
      val x = e.input
      and {
        x.is_welcome,
        x.location == "groupinfo",
        x.every_leaf_has_valid_proof,
        e.welcome_groupinfo_rejected
      }
    })

  // P-AIP-BINDING-01. account-identity-proof-v2.md L77-L78/1, L84/3,
  // L85-L87/4: proof.signer_pubkey equals the LeafNode credential account key;
  // the same proof is reused only while all signed inputs stay byte-for-byte
  // identical (account, ciphersuite, signature scheme, MLS signature key); a
  // multi-ciphersuite client may retain and reuse independent proofs concurrently
  // across different (account, ciphersuite, mls_signature_key) bindings.
  val P_AIP_BINDING_01 = s.binding_events.indices().forall(i => {
    val e = s.binding_events[i]
    val x = e.input
    val bindingOk = x.signer_pubkey_matches_identity
    val reuseOk =
      x.reuse_attempt and x.signed_inputs_identical and
        x.account_identity_same and x.ciphersuite_same and
        x.signature_scheme_same and x.mls_signature_key_same
    val concurrentOk =
      x.multi_ciphersuite_client and x.concurrent_retain_attempt and
        x.independent_proofs_concurrent and
        not(x.account_identity_same and x.ciphersuite_same and
          x.mls_signature_key_same)
    and {
      e.proof_binding_valid == bindingOk,
      (x.signer_pubkey_matches_identity) implies e.proof_binding_valid,
      (not(x.signer_pubkey_matches_identity)) implies not(e.proof_binding_valid),
      e.proof_reuse_permitted == reuseOk,
      (x.reuse_attempt and not(x.signed_inputs_identical)) implies
        not(e.proof_reuse_permitted),
      (x.reuse_attempt and not(x.account_identity_same)) implies
        not(e.proof_reuse_permitted),
      (x.reuse_attempt and not(x.ciphersuite_same)) implies
        not(e.proof_reuse_permitted),
      (x.reuse_attempt and not(x.signature_scheme_same)) implies
        not(e.proof_reuse_permitted),
      (x.reuse_attempt and not(x.mls_signature_key_same)) implies
        not(e.proof_reuse_permitted),
      (x.reuse_attempt and x.signed_inputs_identical and
        x.account_identity_same and x.ciphersuite_same and
        x.signature_scheme_same and x.mls_signature_key_same) implies
        e.proof_reuse_permitted,
      e.concurrent_independent_reuse_permitted == concurrentOk,
      (x.multi_ciphersuite_client and x.concurrent_retain_attempt and
        x.independent_proofs_concurrent and
        not(x.account_identity_same and x.ciphersuite_same and
          x.mls_signature_key_same)) implies
        e.concurrent_independent_reuse_permitted,
      (not(x.multi_ciphersuite_client)) implies
        not(e.concurrent_independent_reuse_permitted),
      (not(x.independent_proofs_concurrent)) implies
        not(e.concurrent_independent_reuse_permitted)
    }
  })

  val NV_P_AIP_BINDING_01 =
    s.binding_events.indices().exists(i => {
      val e = s.binding_events[i]
      val x = e.input
      and {
        x.reuse_attempt,
        not(x.ciphersuite_same),
        not(e.proof_reuse_permitted)
      }
    }) or
    s.binding_events.indices().exists(i => {
      val e = s.binding_events[i]
      val x = e.input
      and {
        x.multi_ciphersuite_client,
        x.concurrent_retain_attempt,
        x.independent_proofs_concurrent,
        not(x.ciphersuite_same),
        e.concurrent_independent_reuse_permitted
      }
    })

  // P-AIP-KEYPACKAGE-01. account-identity-proof-v2.md L92-L93/1, L97-L98/3:
  // every Marmot KeyPackage advertises 0x8009 in its embedded LeafNode support list
  // and carries exactly one valid 0x8009 proof, enforced on public, private and
  // ReInit KeyPackages and every Add including adds to a v3-only group; a client
  // MUST NOT infer a KeyPackage from leaf_node_source = key_package alone.
  val P_AIP_KEYPACKAGE_01 = and {
    s.keypackage_events.indices().forall(i => {
      val e = s.keypackage_events[i]
      val x = e.input
      val kpOk =
        x.leaf_advertises_v2 and x.leaf_v2_entry_count == 1 and x.proof_valid and
          (x.kind == "public" or x.kind == "private" or x.kind == "reinit")
      and {
        e.keypackage_compliant == kpOk,
        (not(x.leaf_advertises_v2)) implies not(e.keypackage_compliant),
        (x.leaf_v2_entry_count != 1) implies not(e.keypackage_compliant),
        (not(x.proof_valid)) implies not(e.keypackage_compliant),
        (x.kind == "public" or x.kind == "private" or x.kind == "reinit") and
          x.leaf_advertises_v2 and x.leaf_v2_entry_count == 1 and
          x.proof_valid implies e.keypackage_compliant,
        (x.kind == "public" or x.kind == "private" or x.kind == "reinit") and
          x.leaf_advertises_v2 and x.leaf_v2_entry_count == 1 and
          x.proof_valid implies e.keypackage_compliant,
        (x.is_add_proposal and x.target_group_requires_v3_only and
          x.leaf_advertises_v2 and x.leaf_v2_entry_count == 1 and
          x.proof_valid) implies e.keypackage_compliant,
        (x.is_add_proposal and x.target_group_requires_v3_only and
          not(x.leaf_advertises_v2)) implies not(e.keypackage_compliant),
        (x.is_add_proposal and x.target_group_requires_v3_only and
          x.leaf_v2_entry_count != 1) implies not(e.keypackage_compliant),
        (x.is_add_proposal and x.target_group_requires_v3_only and
          not(x.proof_valid)) implies not(e.keypackage_compliant)
      }
    }),
    s.inference_events.indices().forall(i => {
      val e = s.inference_events[i]
      val x = e.input
      val treatedOk =
        x.leaf_node_source_is_key_package and x.has_explicit_keypackage_origin
      and {
        e.treated_as_keypackage == treatedOk,
        (x.leaf_node_source_is_key_package and
          x.has_explicit_keypackage_origin) implies e.treated_as_keypackage,
        (x.leaf_node_source_is_key_package and
          not(x.has_explicit_keypackage_origin)) implies
          not(e.treated_as_keypackage),
        (not(x.leaf_node_source_is_key_package)) implies
          not(e.treated_as_keypackage)
      }
    })
  }

  val NV_P_AIP_KEYPACKAGE_01 = and {
    s.keypackage_events.indices().exists(i => {
      val e = s.keypackage_events[i]
      val x = e.input
      and {
        x.is_add_proposal,
        x.target_group_requires_v3_only,
        not(x.leaf_advertises_v2),
        not(e.keypackage_compliant)
      }
    }),
    s.inference_events.indices().exists(i => {
      val e = s.inference_events[i]
      val x = e.input
      and {
        x.leaf_node_source_is_key_package,
        not(x.has_explicit_keypackage_origin),
        not(e.treated_as_keypackage)
      }
    })
  }

  // P-AIP-TREE-01. account-identity-proof-v2.md L96-L97/2: when validating the
  // tree, every non-blank member leaf must meet the v2 requirements if the group
  // requires 0x8009; otherwise v2 is checked only on leaves carrying v2 data, and
  // the enclosing object is rejected if any checked leaf fails.
  val P_AIP_TREE_01 = s.leafcheck_events.indices().forall(i => {
    val e = s.leafcheck_events[i]
    val x = e.input
    val checked =
      (x.group_requires_v2 and x.is_nonblank_member_leaf) or x.leaf_carries_v2_data
    and {
      e.leaf_checked == checked,
      (x.group_requires_v2 and x.is_nonblank_member_leaf) implies e.leaf_checked,
      (not(x.group_requires_v2) and not(x.leaf_carries_v2_data)) implies
        not(e.leaf_checked),
      (x.leaf_carries_v2_data) implies e.leaf_checked,
      e.enclosing_object_rejected == (checked and not(e.leaf_checks_pass)),
      (checked and not(e.leaf_checks_pass)) implies
        e.enclosing_object_rejected,
      (checked and e.leaf_checks_pass) implies not(e.enclosing_object_rejected),
      (not(checked)) implies not(e.enclosing_object_rejected)
    }
  })

  val NV_P_AIP_TREE_01 =
    s.leafcheck_events.indices().exists(i => {
      val e = s.leafcheck_events[i]
      val x = e.input
      and {
        x.group_requires_v2,
        x.is_nonblank_member_leaf,
        not(e.leaf_checks_pass),
        e.enclosing_object_rejected
      }
    }) or
    s.leafcheck_events.indices().exists(i => {
      val e = s.leafcheck_events[i]
      val x = e.input
      and {
        not(x.group_requires_v2),
        x.leaf_carries_v2_data,
        not(e.leaf_checks_pass),
        e.enclosing_object_rejected
      }
    })

  // P-AIP-LEAFCHECK-01. account-identity-proof-v2.md L140/2: a client rejects the
  // enclosing object if any checked leaf fails the leaf advertises 0x8009 and
  // carries exactly one entry, the entry has exactly one valid
  // MarmotAuthorizationProof, signer_pubkey equals the valid x-only identity key,
  // the event uses the validated ciphersuite/scheme/key, and the event id and
  // BIP-340 signature verify.
  val P_AIP_LEAFCHECK_01 = s.leafcheck_events.indices().forall(i => {
    val e = s.leafcheck_events[i]
    val x = e.input
    val checksPass =
      x.leaf_advertises_v2 and x.leaf_v2_entry_count == 1 and
        x.valid_proof_count == 1 and x.signer_pubkey_equals_identity and
        x.identity_valid_xonly_pubkey and
        x.event_uses_validated_ciphersuite_scheme_and_key and
        x.event_id_valid and x.signature_valid
    val checked =
      (x.group_requires_v2 and x.is_nonblank_member_leaf) or x.leaf_carries_v2_data
    and {
      e.leaf_checks_pass == checksPass,
      (not(x.leaf_advertises_v2)) implies not(e.leaf_checks_pass),
      (x.leaf_v2_entry_count != 1) implies not(e.leaf_checks_pass),
      (x.valid_proof_count != 1) implies not(e.leaf_checks_pass),
      (not(x.signer_pubkey_equals_identity)) implies not(e.leaf_checks_pass),
      (not(x.identity_valid_xonly_pubkey)) implies not(e.leaf_checks_pass),
      (not(x.event_uses_validated_ciphersuite_scheme_and_key)) implies
        not(e.leaf_checks_pass),
      (not(x.event_id_valid)) implies not(e.leaf_checks_pass),
      (not(x.signature_valid)) implies not(e.leaf_checks_pass),
      (x.leaf_advertises_v2 and x.leaf_v2_entry_count == 1 and
        x.valid_proof_count == 1 and x.signer_pubkey_equals_identity and
        x.identity_valid_xonly_pubkey and
        x.event_uses_validated_ciphersuite_scheme_and_key and
        x.event_id_valid and x.signature_valid) implies e.leaf_checks_pass,
      (checked and not(checksPass)) implies e.enclosing_object_rejected,
      (checked and checksPass) implies not(e.enclosing_object_rejected)
    }
  })

  val NV_P_AIP_LEAFCHECK_01 =
    s.leafcheck_events.indices().exists(i => {
      val e = s.leafcheck_events[i]
      val x = e.input
      and {
        x.group_requires_v2,
        x.is_nonblank_member_leaf,
        not(x.signer_pubkey_equals_identity),
        not(e.leaf_checks_pass),
        e.enclosing_object_rejected
      }
    })

  // P-AIP-GROUPCONTEXT-01. account-identity-proof-v2.md L100-L102/4,
  // L103-L104/5: every Marmot GroupContext requires 0x8009 unless it instead
  // requires 0x8011 without 0x8009 (a support list entry does not substitute); in
  // a group requiring 0x8011 without 0x8009 replacement member leaves may advertise
  // 0x8009 while omitting the 0x8009 data entry.
  val P_AIP_GROUPCONTEXT_01 = s.groupcontext_events.indices().forall(i => {
    val e = s.groupcontext_events[i]
    val x = e.input
    val compliant = x.requires_v2 or x.requires_v3
    val advertiseWithoutData =
      x.requires_v3 and not(x.requires_v2) and x.is_replacement_member_leaf and
        x.replacement_advertises_v2 and not(x.replacement_has_v2_data_entry)
    and {
      e.context_requirement_compliant == compliant,
      (x.requires_v2 or x.requires_v3) implies e.context_requirement_compliant,
      (not(x.requires_v2) and not(x.requires_v3)) implies
        not(e.context_requirement_compliant),
      (not(x.requires_v2) and not(x.requires_v3) and
        x.has_v2_support_entry_only) implies
        not(e.context_requirement_compliant),
      (x.requires_v3 and not(x.requires_v2)) implies
        e.context_requirement_compliant,
      e.replacement_advertise_without_data_permitted == advertiseWithoutData,
      (x.requires_v3 and not(x.requires_v2) and x.is_replacement_member_leaf and
        x.replacement_advertises_v2 and not(x.replacement_has_v2_data_entry)) implies
        e.replacement_advertise_without_data_permitted,
      (x.requires_v2) implies
        not(e.replacement_advertise_without_data_permitted),
      (x.replacement_has_v2_data_entry) implies
        not(e.replacement_advertise_without_data_permitted),
      (not(x.is_replacement_member_leaf)) implies
        not(e.replacement_advertise_without_data_permitted),
      (not(x.replacement_advertises_v2)) implies
        not(e.replacement_advertise_without_data_permitted)
    }
  })

  val NV_P_AIP_GROUPCONTEXT_01 =
    s.groupcontext_events.indices().exists(i => {
      val e = s.groupcontext_events[i]
      val x = e.input
      and {
        x.requires_v3,
        not(x.requires_v2),
        x.is_replacement_member_leaf,
        x.replacement_advertises_v2,
        not(x.replacement_has_v2_data_entry),
        e.replacement_advertise_without_data_permitted,
        e.context_requirement_compliant
      }
    })

  // P-AIP-REPLACEMENT-01. account-identity-proof-v2.md L116/2, L116-L117/3,
  // L121-L122/4, L122-L125/5: a replacement leaf preserves BasicCredential.identity
  // and carries a valid proof for the replacement signature key and signed inputs
  // whenever 0x8009 is carried or required; while the group requires 0x8009 its id
  // and data MUST NOT be removed from a non-blank member leaf (it disappears only
  // with the leaf); dropping it from the GroupContext once 0x8011 is required in
  // the resulting epoch is the explicit exception.
  val P_AIP_REPLACEMENT_01 = s.replacement_events.indices().forall(i => {
    val e = s.replacement_events[i]
    val x = e.input
    val identityOk = x.identity_equals_prior
    val proofOk =
      not(x.v2_carried_or_required) or
        (x.replacement_proof_valid and
          x.proof_covers_replacement_sig_key_and_signed_inputs)
    val removalForbidden =
      x.group_requires_v2 and x.removes_v2_from_nonblank_member_leaf and
        not(x.removes_member_leaf_from_tree)
    val dropAllowed =
      x.drops_v2_from_groupcontext and x.resulting_epoch_requires_v3
    and {
      e.replacement_identity_ok == identityOk,
      (x.identity_equals_prior) implies e.replacement_identity_ok,
      (x.is_replacement_of_own_leafnode and not(x.identity_equals_prior)) implies
        not(e.replacement_identity_ok),
      e.replacement_proof_ok == proofOk,
      (x.v2_carried_or_required and not(x.replacement_proof_valid)) implies
        not(e.replacement_proof_ok),
      (x.v2_carried_or_required and
        not(x.proof_covers_replacement_sig_key_and_signed_inputs)) implies
        not(e.replacement_proof_ok),
      (x.v2_carried_or_required and x.replacement_proof_valid and
        x.proof_covers_replacement_sig_key_and_signed_inputs) implies
        e.replacement_proof_ok,
      (not(x.v2_carried_or_required)) implies e.replacement_proof_ok,
      e.leaf_data_removal_forbidden == removalForbidden,
      (x.group_requires_v2 and x.removes_v2_from_nonblank_member_leaf and
        not(x.removes_member_leaf_from_tree)) implies
        e.leaf_data_removal_forbidden,
      (x.removes_member_leaf_from_tree) implies
        not(e.leaf_data_removal_forbidden),
      (not(x.group_requires_v2)) implies not(e.leaf_data_removal_forbidden),
      e.groupcontext_drop_allowed == dropAllowed,
      (x.drops_v2_from_groupcontext and x.resulting_epoch_requires_v3) implies
        e.groupcontext_drop_allowed,
      (x.drops_v2_from_groupcontext and
        not(x.resulting_epoch_requires_v3)) implies
        not(e.groupcontext_drop_allowed),
      (not(x.drops_v2_from_groupcontext)) implies
        not(e.groupcontext_drop_allowed)
    }
  })

  val NV_P_AIP_REPLACEMENT_01 =
    s.replacement_events.indices().exists(i => {
      val e = s.replacement_events[i]
      val x = e.input
      and {
        x.group_requires_v2,
        x.removes_v2_from_nonblank_member_leaf,
        not(x.removes_member_leaf_from_tree),
        e.leaf_data_removal_forbidden
      }
    }) or
    s.replacement_events.indices().exists(i => {
      val e = s.replacement_events[i]
      val x = e.input
      and {
        x.drops_v2_from_groupcontext,
        x.resulting_epoch_requires_v3,
        e.groupcontext_drop_allowed
      }
    })

  // P-AIP-OUTER-01. account-identity-proof-v2.md L132/1, L135/4, L135-L136/5,
  // L153-L154/1, L155/2: selecting a KeyPackage excludes candidates with 0x8009 in
  // the outer dictionary; if v3 is required that entry is rejected
  // (invalid_encoding), while when only v2 is required it is opaque; an Add with
  // outer 0x8009 data and valid leaf proofs is excluded from selection and accepted
  // only as a standalone Add in a v2-only group or a Commit referencing it that
  // keeps v2-only, and rejected in a Commit activating v3 or a group requiring v3;
  // moving the proof to the outer dictionary rejects the Add even in a v2-only group.
  val P_AIP_OUTER_01 = s.outer_events.indices().forall(i => {
    val e = s.outer_events[i]
    val x = e.input
    val excluded = x.is_selection and x.outer_keypackage_has_v2_entry
    val rejectedEncoding =
      x.outer_keypackage_has_v2_entry and x.v3_required
    val opaque =
      x.outer_keypackage_has_v2_entry and x.v2_only_required and
        not(x.v3_required)
    val addAccepted =
      not(x.outer_keypackage_has_v2_entry) or
        (x.both_leaf_proofs_valid and not(x.is_add_commit_activating_v3) and
          not(x.is_add_in_group_requiring_v3) and
          (x.is_standalone_add_v2_only or
            x.is_commit_referencing_add_keeps_v2_only))
    val movedRejected = x.proof_moved_to_outer
    and {
      e.candidate_excluded_from_selection == excluded,
      (x.is_selection and x.outer_keypackage_has_v2_entry) implies
        e.candidate_excluded_from_selection,
      (x.is_selection and not(x.outer_keypackage_has_v2_entry)) implies
        not(e.candidate_excluded_from_selection),
      e.outer_entry_rejected_invalid_encoding == rejectedEncoding,
      (x.outer_keypackage_has_v2_entry and x.v3_required) implies
        e.outer_entry_rejected_invalid_encoding,
      (not(x.v3_required)) implies
        not(e.outer_entry_rejected_invalid_encoding),
      e.outer_entry_treated_opaque == opaque,
      (x.outer_keypackage_has_v2_entry and x.v2_only_required and
        not(x.v3_required)) implies e.outer_entry_treated_opaque,
      (x.v3_required) implies not(e.outer_entry_treated_opaque),
      e.outer_placement_add_accepted == addAccepted,
      (x.outer_keypackage_has_v2_entry and x.both_leaf_proofs_valid and
        x.is_standalone_add_v2_only and not(x.is_add_commit_activating_v3) and
        not(x.is_add_in_group_requiring_v3)) implies
        e.outer_placement_add_accepted,
      (x.outer_keypackage_has_v2_entry and x.both_leaf_proofs_valid and
        x.is_commit_referencing_add_keeps_v2_only and
        not(x.is_add_commit_activating_v3) and
        not(x.is_add_in_group_requiring_v3)) implies
        e.outer_placement_add_accepted,
      (x.outer_keypackage_has_v2_entry and x.is_add_commit_activating_v3) implies
        not(e.outer_placement_add_accepted),
      (x.outer_keypackage_has_v2_entry and
        x.is_add_in_group_requiring_v3) implies
        not(e.outer_placement_add_accepted),
      (x.outer_keypackage_has_v2_entry and
        not(x.both_leaf_proofs_valid)) implies
        not(e.outer_placement_add_accepted),
      e.moved_proof_add_rejected == movedRejected,
      (x.proof_moved_to_outer) implies e.moved_proof_add_rejected,
      (x.proof_moved_to_outer and x.v2_only_required) implies
        e.moved_proof_add_rejected,
      (not(x.proof_moved_to_outer)) implies
        not(e.moved_proof_add_rejected)
    }
  })

  val NV_P_AIP_OUTER_01 =
    s.outer_events.indices().exists(i => {
      val e = s.outer_events[i]
      val x = e.input
      and {
        x.is_selection,
        x.outer_keypackage_has_v2_entry,
        e.candidate_excluded_from_selection
      }
    }) or
    s.outer_events.indices().exists(i => {
      val e = s.outer_events[i]
      val x = e.input
      and {
        x.proof_moved_to_outer,
        x.v2_only_required,
        e.moved_proof_add_rejected
      }
    })

  // P-AIP-PLACEMENT-V3-01. account-identity-proof-v2.md L156-L157/3, L157/4:
  // in a v3-only group, omitting both the v2 advertisement and proof from a
  // KeyPackage with a valid v3 proof is rejected as an Add but accepted on an
  // Update or UpdatePath; a replacement with an invalid v2 proof is rejected.
  val P_AIP_PLACEMENT_V3_01 = s.placement_v3_events.indices().forall(i => {
    val e = s.placement_v3_events[i]
    val x = e.input
    val rejected =
      (x.object_kind == "add_keypackage" and x.group_requires_v3_only and
        x.v3_proof_valid and not(x.advertises_v2) and
        not(x.carries_v2_data)) or
      (x.object_kind == "replacement_member_leaf" and x.v2_proof_present and
        not(x.v2_proof_valid))
    and {
      e.placement_rejected == rejected,
      e.placement_accepted == not(rejected),
      (x.object_kind == "add_keypackage" and x.group_requires_v3_only and
        x.v3_proof_valid and not(x.advertises_v2) and
        not(x.carries_v2_data)) implies
        (e.placement_rejected and not(e.placement_accepted)),
      (x.object_kind == "update_or_updatepath" and x.group_requires_v3_only and
        x.v3_proof_valid and not(x.advertises_v2) and
        not(x.carries_v2_data)) implies
        (e.placement_accepted and not(e.placement_rejected)),
      (x.object_kind == "replacement_member_leaf" and x.v2_proof_present and
        not(x.v2_proof_valid)) implies e.placement_rejected,
      (x.object_kind == "replacement_member_leaf" and x.v2_proof_present and
        x.v2_proof_valid) implies e.placement_accepted,
      (x.object_kind == "add_keypackage" and x.advertises_v2 and
        x.carries_v2_data and x.v2_proof_valid) implies e.placement_accepted,
      (x.object_kind == "add_keypackage" and x.advertises_v2 and
        x.carries_v2_data and x.v2_proof_valid) implies
        not(e.placement_rejected)
    }
  })

  val NV_P_AIP_PLACEMENT_V3_01 =
    s.placement_v3_events.indices().exists(i => {
      val e = s.placement_v3_events[i]
      val x = e.input
      and {
        x.object_kind == "add_keypackage",
        x.group_requires_v3_only,
        not(x.advertises_v2),
        not(x.carries_v2_data),
        e.placement_rejected,
        not(e.placement_accepted)
      }
    }) or
    s.placement_v3_events.indices().exists(i => {
      val e = s.placement_v3_events[i]
      val x = e.input
      and {
        x.object_kind == "replacement_member_leaf",
        x.v2_proof_present,
        not(x.v2_proof_valid),
        e.placement_rejected
      }
    })

  // P-AIP-CREATOR-LEAF-01. account-identity-proof-v2.md L159-L160/5: in a
  // v3-only group a creator's initial leaf with source key_package, a valid v3
  // proof and no v2 data is accepted at join and on reopen, including after ReInit;
  // repeating with an invalid v2 proof on that leaf rejects the tree both times.
  val P_AIP_CREATOR_LEAF_01 = s.creator_events.indices().forall(i => {
    val e = s.creator_events[i]
    val x = e.input
    val accepted =
      x.creator_initial_leaf_source_keypackage and x.group_requires_v3_only and
        x.v3_proof_valid and (not(x.has_v2_data) or x.v2_proof_valid)
    and {
      e.accepted_at_join == accepted,
      e.accepted_on_reopen == accepted,
      e.accepted_after_reinit == accepted,
      (x.group_requires_v3_only and
        x.creator_initial_leaf_source_keypackage and x.v3_proof_valid and
        not(x.has_v2_data)) implies
        (e.accepted_at_join and e.accepted_on_reopen and
          e.accepted_after_reinit),
      (x.has_v2_data and not(x.v2_proof_valid)) implies
        (not(e.accepted_at_join) and not(e.accepted_on_reopen) and
          not(e.accepted_after_reinit)),
      (x.evaluated_at_join and x.group_requires_v3_only and
        x.creator_initial_leaf_source_keypackage and x.v3_proof_valid and
        not(x.has_v2_data)) implies e.accepted_at_join,
      (x.evaluated_on_reopen and x.group_requires_v3_only and
        x.creator_initial_leaf_source_keypackage and x.v3_proof_valid and
        not(x.has_v2_data)) implies e.accepted_on_reopen,
      (x.reinit_present and x.group_requires_v3_only and
        x.creator_initial_leaf_source_keypackage and x.v3_proof_valid and
        not(x.has_v2_data)) implies e.accepted_after_reinit,
      (not(x.v3_proof_valid)) implies
        (not(e.accepted_at_join) and not(e.accepted_on_reopen) and
          not(e.accepted_after_reinit))
    }
  })

  val NV_P_AIP_CREATOR_LEAF_01 =
    s.creator_events.indices().exists(i => {
      val e = s.creator_events[i]
      val x = e.input
      and {
        x.group_requires_v3_only,
        x.creator_initial_leaf_source_keypackage,
        x.v3_proof_valid,
        not(x.has_v2_data),
        e.accepted_at_join,
        e.accepted_on_reopen,
        e.accepted_after_reinit
      }
    }) or
    s.creator_events.indices().exists(i => {
      val e = s.creator_events[i]
      val x = e.input
      and {
        x.has_v2_data,
        not(x.v2_proof_valid),
        not(e.accepted_at_join),
        not(e.accepted_on_reopen),
        not(e.accepted_after_reinit)
      }
    })

  // P-AIP-V1-MIGRATION-01. account-identity-proof-v2.md L196-L197/1, L201/3,
  // L203/4, L204/5, L206-L207/2: v1 extension type 0xf2f1 is not accepted as a
  // substitute for 0x8009; a v2 client rejects a v1-only KeyPackage or LeafNode,
  // does not require or emit 0xf2f1 for a v2 group, treats a group requiring only
  // 0xf2f1 without 0x8009 as a legacy group outside this profile, and no future
  // migration weakens the v2 proof or leaves some current member leaves using v1.
  val P_AIP_V1_MIGRATION_01 = s.v1_events.indices().forall(i => {
    val e = s.v1_events[i]
    val x = e.input
    val acceptedSubstitute = x.has_v2_proof
    val v1Rejected =
      x.is_v1_only_keypackage_or_leafnode and not(x.has_v2_proof)
    val f2f1Compliant =
      if (x.group_requires_v2)
        not(x.requires_f2f1 or x.emits_f2f1)
      else
        true
    val legacy = x.requires_f2f1 and not(x.group_requires_v2)
    val futureValid =
      if (x.is_future_migration)
        not(x.migration_weakens_v2_proof) and
          not(x.migration_some_member_leaves_v1_only)
      else
        true
    and {
      e.accepted_as_v2_proof_substitute == acceptedSubstitute,
      (x.is_v1_only_keypackage_or_leafnode and not(x.has_v2_proof) and
        x.v1_extension_present) implies
        not(e.accepted_as_v2_proof_substitute),
      e.v1_only_object_rejected == v1Rejected,
      (x.is_v1_only_keypackage_or_leafnode and not(x.has_v2_proof)) implies
        e.v1_only_object_rejected,
      (not(x.is_v1_only_keypackage_or_leafnode)) implies
        not(e.v1_only_object_rejected),
      e.v2_client_f2f1_compliant == f2f1Compliant,
      (x.group_requires_v2 and (x.requires_f2f1 or x.emits_f2f1)) implies
        not(e.v2_client_f2f1_compliant),
      (x.group_requires_v2 and not(x.requires_f2f1) and
        not(x.emits_f2f1)) implies e.v2_client_f2f1_compliant,
      (not(x.group_requires_v2) and x.requires_f2f1) implies
        e.v2_client_f2f1_compliant,
      e.legacy_group_outside_profile == legacy,
      (x.requires_f2f1 and not(x.group_requires_v2)) implies
        e.legacy_group_outside_profile,
      (x.group_requires_v2) implies not(e.legacy_group_outside_profile),
      e.future_migration_valid == futureValid,
      (x.is_future_migration and x.migration_weakens_v2_proof) implies
        not(e.future_migration_valid),
      (x.is_future_migration and
        x.migration_some_member_leaves_v1_only) implies
        not(e.future_migration_valid),
      (x.is_future_migration and not(x.migration_weakens_v2_proof) and
        not(x.migration_some_member_leaves_v1_only)) implies
        e.future_migration_valid
    }
  })

  val NV_P_AIP_V1_MIGRATION_01 =
    s.v1_events.indices().exists(i => {
      val e = s.v1_events[i]
      val x = e.input
      and {
        x.is_v1_only_keypackage_or_leafnode,
        x.v1_extension_present,
        not(x.has_v2_proof),
        not(e.accepted_as_v2_proof_substitute),
        e.v1_only_object_rejected
      }
    }) or
    s.v1_events.indices().exists(i => {
      val e = s.v1_events[i]
      val x = e.input
      and {
        x.group_requires_v2,
        x.requires_f2f1,
        not(e.v2_client_f2f1_compliant)
      }
    }) or
    s.v1_events.indices().exists(i => {
      val e = s.v1_events[i]
      val x = e.input
      and {
        x.requires_f2f1,
        not(x.group_requires_v2),
        e.legacy_group_outside_profile
      }
    })

  // ---- witness runs ----

  run PropertyWitness_P_AIP_ORIGIN_01 = init
    .then(attemptOrigin(OriginChoices.nth(0)))
    .then(attemptOrigin(OriginChoices.nth(1)))
    .then(attemptOrigin(OriginChoices.nth(2)))
    .then(attemptOrigin(OriginChoices.nth(3)))
    .then(attemptOrigin(OriginChoices.nth(4)))
    .then(attemptOrigin(OriginChoices.nth(5)))
    .then(attemptOrigin(OriginChoices.nth(6)))
    .then(attemptOrigin(OriginChoices.nth(7)))
    .then(attemptOrigin(OriginChoices.nth(8)))
    .then(attemptOrigin(OriginChoices.nth(9)))
    .then(attemptOrigin(OriginChoices.nth(10)))
    .then(attemptOrigin(OriginChoices.nth(11)))
    .then(attemptOrigin(OriginChoices.nth(12)))
    .then(attemptOrigin(OriginChoices.nth(13)))
    .then(attemptOrigin(OriginChoices.nth(14)))
    .then(attemptOrigin(OriginChoices.nth(15)))
    .then(attemptOrigin(OriginChoices.nth(16)))
    .expect(P_AIP_ORIGIN_01 and NV_P_AIP_ORIGIN_01 and
      s.origin_events[0].producer_origin_valid and
      not(s.origin_events[1].producer_origin_valid) and
      not(s.origin_events[2].producer_origin_valid) and
      not(s.origin_events[3].producer_origin_valid) and
      not(s.origin_events[4].producer_origin_valid) and
      not(s.origin_events[5].producer_origin_valid) and
      s.origin_events[5].appdataupdate_forbidden and
      s.origin_events[6].appdataupdate_forbidden and
      s.origin_events[7].appdataupdate_forbidden and
      s.origin_events[8].receiver_rejects_placement and
      s.origin_events[9].receiver_rejects_placement and
      s.origin_events[10].receiver_rejects_placement and
      s.origin_events[11].receiver_rejects_placement and
      s.origin_events[12].receiver_rejects_placement and
      not(s.origin_events[13].receiver_rejects_placement) and
      s.origin_events[14].welcome_groupinfo_rejected and
      s.origin_events[15].welcome_groupinfo_rejected)

  run PropertyWitness_P_AIP_BINDING_01 = init
    .then(attemptBinding(BindingChoices.nth(0)))
    .then(attemptBinding(BindingChoices.nth(1)))
    .then(attemptBinding(BindingChoices.nth(2)))
    .then(attemptBinding(BindingChoices.nth(3)))
    .then(attemptBinding(BindingChoices.nth(4)))
    .then(attemptBinding(BindingChoices.nth(5)))
    .then(attemptBinding(BindingChoices.nth(6)))
    .then(attemptBinding(BindingChoices.nth(7)))
    .then(attemptBinding(BindingChoices.nth(8)))
    .then(attemptBinding(BindingChoices.nth(9)))
    .then(attemptBinding(BindingChoices.nth(10)))
    .then(attemptBinding(BindingChoices.nth(11)))
    .expect(P_AIP_BINDING_01 and NV_P_AIP_BINDING_01 and
      s.binding_events[0].proof_binding_valid and
      s.binding_events[0].proof_reuse_permitted and
      not(s.binding_events[1].proof_binding_valid) and
      not(s.binding_events[2].proof_reuse_permitted) and
      not(s.binding_events[3].proof_reuse_permitted) and
      not(s.binding_events[4].proof_reuse_permitted) and
      not(s.binding_events[5].proof_reuse_permitted) and
      not(s.binding_events[6].proof_reuse_permitted) and
      not(s.binding_events[7].proof_reuse_permitted) and
      s.binding_events[8].concurrent_independent_reuse_permitted and
      not(s.binding_events[9].concurrent_independent_reuse_permitted) and
      not(s.binding_events[10].concurrent_independent_reuse_permitted) and
      not(s.binding_events[11].concurrent_independent_reuse_permitted))

  run PropertyWitness_P_AIP_KEYPACKAGE_01 = init
    .then(attemptKeyPackage(KeyPackageChoices.nth(0)))
    .then(attemptKeyPackage(KeyPackageChoices.nth(1)))
    .then(attemptKeyPackage(KeyPackageChoices.nth(2)))
    .then(attemptKeyPackage(KeyPackageChoices.nth(3)))
    .then(attemptKeyPackage(KeyPackageChoices.nth(4)))
    .then(attemptKeyPackage(KeyPackageChoices.nth(5)))
    .then(attemptKeyPackage(KeyPackageChoices.nth(6)))
    .then(attemptKeyPackage(KeyPackageChoices.nth(7)))
    .then(attemptKeyPackage(KeyPackageChoices.nth(8)))
    .then(attemptKeyPackage(KeyPackageChoices.nth(9)))
    .then(attemptKeyPackage(KeyPackageChoices.nth(10)))
    .then(attemptInference(InferenceChoices.nth(0)))
    .then(attemptInference(InferenceChoices.nth(1)))
    .then(attemptInference(InferenceChoices.nth(2)))
    .then(attemptInference(InferenceChoices.nth(3)))
    .expect(P_AIP_KEYPACKAGE_01 and NV_P_AIP_KEYPACKAGE_01 and
      s.keypackage_events[0].keypackage_compliant and
      s.keypackage_events[1].keypackage_compliant and
      s.keypackage_events[2].keypackage_compliant and
      not(s.keypackage_events[3].keypackage_compliant) and
      not(s.keypackage_events[4].keypackage_compliant) and
      not(s.keypackage_events[5].keypackage_compliant) and
      not(s.keypackage_events[6].keypackage_compliant) and
      s.keypackage_events[7].keypackage_compliant and
      not(s.keypackage_events[8].keypackage_compliant) and
      not(s.keypackage_events[9].keypackage_compliant) and
      not(s.keypackage_events[10].keypackage_compliant) and
      s.inference_events[0].treated_as_keypackage and
      not(s.inference_events[1].treated_as_keypackage) and
      not(s.inference_events[2].treated_as_keypackage) and
      not(s.inference_events[3].treated_as_keypackage))

  run PropertyWitness_P_AIP_TREE_01 = init
    .then(attemptLeafCheck(LeafCheckChoices.nth(0)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(1)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(11)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(12)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(13)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(14)))
    .expect(P_AIP_TREE_01 and NV_P_AIP_TREE_01 and
      s.leafcheck_events[0].leaf_checked and
      s.leafcheck_events[0].leaf_checks_pass and
      not(s.leafcheck_events[0].enclosing_object_rejected) and
      s.leafcheck_events[1].leaf_checked and
      not(s.leafcheck_events[1].leaf_checks_pass) and
      s.leafcheck_events[1].enclosing_object_rejected and
      not(s.leafcheck_events[2].leaf_checked) and
      not(s.leafcheck_events[2].enclosing_object_rejected) and
      s.leafcheck_events[3].leaf_checked and
      s.leafcheck_events[3].leaf_checks_pass and
      not(s.leafcheck_events[3].enclosing_object_rejected) and
      s.leafcheck_events[4].leaf_checked and
      not(s.leafcheck_events[4].leaf_checks_pass) and
      s.leafcheck_events[4].enclosing_object_rejected and
      not(s.leafcheck_events[5].leaf_checked))

  run PropertyWitness_P_AIP_LEAFCHECK_01 = init
    .then(attemptLeafCheck(LeafCheckChoices.nth(0)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(1)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(2)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(3)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(4)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(5)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(6)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(7)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(8)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(9)))
    .then(attemptLeafCheck(LeafCheckChoices.nth(10)))
    .expect(P_AIP_LEAFCHECK_01 and NV_P_AIP_LEAFCHECK_01 and
      s.leafcheck_events[0].leaf_checks_pass and
      not(s.leafcheck_events[1].leaf_checks_pass) and
      s.leafcheck_events[1].enclosing_object_rejected and
      not(s.leafcheck_events[2].leaf_checks_pass) and
      not(s.leafcheck_events[3].leaf_checks_pass) and
      not(s.leafcheck_events[4].leaf_checks_pass) and
      not(s.leafcheck_events[5].leaf_checks_pass) and
      not(s.leafcheck_events[6].leaf_checks_pass) and
      not(s.leafcheck_events[7].leaf_checks_pass) and
      not(s.leafcheck_events[8].leaf_checks_pass) and
      not(s.leafcheck_events[9].leaf_checks_pass) and
      not(s.leafcheck_events[10].leaf_checks_pass) and
      s.leafcheck_events[6].enclosing_object_rejected and
      s.leafcheck_events[10].enclosing_object_rejected)

  run PropertyWitness_P_AIP_GROUPCONTEXT_01 = init
    .then(attemptGroupContext(GroupContextChoices.nth(0)))
    .then(attemptGroupContext(GroupContextChoices.nth(1)))
    .then(attemptGroupContext(GroupContextChoices.nth(2)))
    .then(attemptGroupContext(GroupContextChoices.nth(3)))
    .then(attemptGroupContext(GroupContextChoices.nth(4)))
    .then(attemptGroupContext(GroupContextChoices.nth(5)))
    .then(attemptGroupContext(GroupContextChoices.nth(6)))
    .then(attemptGroupContext(GroupContextChoices.nth(7)))
    .then(attemptGroupContext(GroupContextChoices.nth(8)))
    .then(attemptGroupContext(GroupContextChoices.nth(9)))
    .expect(P_AIP_GROUPCONTEXT_01 and NV_P_AIP_GROUPCONTEXT_01 and
      s.groupcontext_events[0].context_requirement_compliant and
      s.groupcontext_events[1].context_requirement_compliant and
      s.groupcontext_events[2].context_requirement_compliant and
      not(s.groupcontext_events[3].context_requirement_compliant) and
      not(s.groupcontext_events[4].context_requirement_compliant) and
      s.groupcontext_events[5].replacement_advertise_without_data_permitted and
      not(s.groupcontext_events[6].replacement_advertise_without_data_permitted) and
      not(s.groupcontext_events[7].replacement_advertise_without_data_permitted) and
      not(s.groupcontext_events[8].replacement_advertise_without_data_permitted) and
      not(s.groupcontext_events[9].replacement_advertise_without_data_permitted))

  run PropertyWitness_P_AIP_REPLACEMENT_01 = init
    .then(attemptReplacement(ReplacementChoices.nth(0)))
    .then(attemptReplacement(ReplacementChoices.nth(1)))
    .then(attemptReplacement(ReplacementChoices.nth(2)))
    .then(attemptReplacement(ReplacementChoices.nth(3)))
    .then(attemptReplacement(ReplacementChoices.nth(4)))
    .then(attemptReplacement(ReplacementChoices.nth(5)))
    .then(attemptReplacement(ReplacementChoices.nth(6)))
    .then(attemptReplacement(ReplacementChoices.nth(7)))
    .then(attemptReplacement(ReplacementChoices.nth(8)))
    .then(attemptReplacement(ReplacementChoices.nth(9)))
    .then(attemptReplacement(ReplacementChoices.nth(10)))
    .expect(P_AIP_REPLACEMENT_01 and NV_P_AIP_REPLACEMENT_01 and
      s.replacement_events[0].replacement_identity_ok and
      s.replacement_events[0].replacement_proof_ok and
      not(s.replacement_events[0].leaf_data_removal_forbidden) and
      not(s.replacement_events[0].groupcontext_drop_allowed) and
      not(s.replacement_events[1].replacement_identity_ok) and
      not(s.replacement_events[2].replacement_proof_ok) and
      not(s.replacement_events[3].replacement_proof_ok) and
      s.replacement_events[4].replacement_proof_ok and
      s.replacement_events[5].leaf_data_removal_forbidden and
      not(s.replacement_events[6].leaf_data_removal_forbidden) and
      not(s.replacement_events[7].leaf_data_removal_forbidden) and
      s.replacement_events[8].groupcontext_drop_allowed and
      not(s.replacement_events[9].groupcontext_drop_allowed) and
      not(s.replacement_events[10].groupcontext_drop_allowed))

  run PropertyWitness_P_AIP_OUTER_01 = init
    .then(attemptOuterEntry(OuterEntryChoices.nth(0)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(1)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(2)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(3)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(4)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(5)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(6)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(7)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(8)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(9)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(10)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(11)))
    .then(attemptOuterEntry(OuterEntryChoices.nth(12)))
    .expect(P_AIP_OUTER_01 and NV_P_AIP_OUTER_01 and
      s.outer_events[0].candidate_excluded_from_selection and
      s.outer_events[0].outer_entry_treated_opaque and
      not(s.outer_events[1].candidate_excluded_from_selection) and
      s.outer_events[2].outer_entry_rejected_invalid_encoding and
      s.outer_events[3].outer_entry_treated_opaque and
      not(s.outer_events[2].outer_entry_treated_opaque) and
      s.outer_events[4].candidate_excluded_from_selection and
      s.outer_events[4].outer_placement_add_accepted and
      s.outer_events[5].outer_placement_add_accepted and
      not(s.outer_events[6].outer_placement_add_accepted) and
      not(s.outer_events[7].outer_placement_add_accepted) and
      s.outer_events[8].moved_proof_add_rejected and
      s.outer_events[9].moved_proof_add_rejected and
      not(s.outer_events[10].outer_placement_add_accepted) and
      s.outer_events[11].outer_placement_add_accepted and
      not(s.outer_events[12].candidate_excluded_from_selection))

  run PropertyWitness_P_AIP_PLACEMENT_V3_01 = init
    .then(attemptPlacementV3(PlacementV3Choices.nth(0)))
    .then(attemptPlacementV3(PlacementV3Choices.nth(1)))
    .then(attemptPlacementV3(PlacementV3Choices.nth(2)))
    .then(attemptPlacementV3(PlacementV3Choices.nth(3)))
    .then(attemptPlacementV3(PlacementV3Choices.nth(4)))
    .then(attemptPlacementV3(PlacementV3Choices.nth(5)))
    .then(attemptPlacementV3(PlacementV3Choices.nth(6)))
    .expect(P_AIP_PLACEMENT_V3_01 and NV_P_AIP_PLACEMENT_V3_01 and
      s.placement_v3_events[0].placement_rejected and
      not(s.placement_v3_events[0].placement_accepted) and
      s.placement_v3_events[1].placement_accepted and
      not(s.placement_v3_events[1].placement_rejected) and
      s.placement_v3_events[2].placement_rejected and
      not(s.placement_v3_events[3].placement_rejected) and
      s.placement_v3_events[3].placement_accepted and
      not(s.placement_v3_events[4].placement_rejected) and
      s.placement_v3_events[5].placement_accepted and
      s.placement_v3_events[6].placement_accepted)

  run PropertyWitness_P_AIP_CREATOR_LEAF_01 = init
    .then(attemptCreatorLeaf(CreatorChoices.nth(0)))
    .then(attemptCreatorLeaf(CreatorChoices.nth(1)))
    .then(attemptCreatorLeaf(CreatorChoices.nth(2)))
    .then(attemptCreatorLeaf(CreatorChoices.nth(3)))
    .then(attemptCreatorLeaf(CreatorChoices.nth(4)))
    .then(attemptCreatorLeaf(CreatorChoices.nth(5)))
    .expect(P_AIP_CREATOR_LEAF_01 and NV_P_AIP_CREATOR_LEAF_01 and
      s.creator_events[0].accepted_at_join and
      s.creator_events[0].accepted_on_reopen and
      s.creator_events[0].accepted_after_reinit and
      s.creator_events[1].accepted_at_join and
      not(s.creator_events[2].accepted_at_join) and
      not(s.creator_events[2].accepted_on_reopen) and
      not(s.creator_events[2].accepted_after_reinit) and
      not(s.creator_events[3].accepted_at_join) and
      not(s.creator_events[4].accepted_at_join) and
      not(s.creator_events[5].accepted_at_join))

  run PropertyWitness_P_AIP_V1_MIGRATION_01 = init
    .then(attemptV1Migration(V1Choices.nth(0)))
    .then(attemptV1Migration(V1Choices.nth(1)))
    .then(attemptV1Migration(V1Choices.nth(2)))
    .then(attemptV1Migration(V1Choices.nth(3)))
    .then(attemptV1Migration(V1Choices.nth(4)))
    .then(attemptV1Migration(V1Choices.nth(5)))
    .then(attemptV1Migration(V1Choices.nth(6)))
    .then(attemptV1Migration(V1Choices.nth(7)))
    .then(attemptV1Migration(V1Choices.nth(8)))
    .then(attemptV1Migration(V1Choices.nth(9)))
    .then(attemptV1Migration(V1Choices.nth(10)))
    .then(attemptV1Migration(V1Choices.nth(11)))
    .expect(P_AIP_V1_MIGRATION_01 and NV_P_AIP_V1_MIGRATION_01 and
      not(s.v1_events[0].accepted_as_v2_proof_substitute) and
      s.v1_events[0].v1_only_object_rejected and
      s.v1_events[1].accepted_as_v2_proof_substitute and
      s.v1_events[1].v2_client_f2f1_compliant and
      not(s.v1_events[2].accepted_as_v2_proof_substitute) and
      s.v1_events[2].v1_only_object_rejected and
      not(s.v1_events[3].v2_client_f2f1_compliant) and
      not(s.v1_events[4].v2_client_f2f1_compliant) and
      s.v1_events[5].v2_client_f2f1_compliant and
      s.v1_events[5].legacy_group_outside_profile and
      not(s.v1_events[6].legacy_group_outside_profile) and
      s.v1_events[7].v2_client_f2f1_compliant and
      not(s.v1_events[8].future_migration_valid) and
      not(s.v1_events[9].future_migration_valid) and
      s.v1_events[10].future_migration_valid and
      s.v1_events[11].future_migration_valid)
}
