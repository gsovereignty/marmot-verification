------------------------ MODULE account_identity_proof ------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Seq({ every_leaf_has_valid_proof: Bool, group_requires_v3_only: Bool, is_welcome: Bool, location: Str, operation: Str, role: Str }));
*)
OriginChoices ==
  <<
    [role |-> "producer",
      location |-> "leafnode",
      operation |-> "create",
      group_requires_v3_only |-> FALSE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "producer",
      location |-> "groupcontext",
      operation |-> "create",
      group_requires_v3_only |-> FALSE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "producer",
      location |-> "groupinfo",
      operation |-> "create",
      group_requires_v3_only |-> FALSE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "producer",
      location |-> "app_ephemeral",
      operation |-> "create",
      group_requires_v3_only |-> FALSE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "producer",
      location |-> "safe_aad",
      operation |-> "create",
      group_requires_v3_only |-> FALSE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "producer",
      location |-> "app_data_update",
      operation |-> "create",
      group_requires_v3_only |-> FALSE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "producer",
      location |-> "app_data_update",
      operation |-> "replace",
      group_requires_v3_only |-> FALSE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "producer",
      location |-> "app_data_update",
      operation |-> "remove",
      group_requires_v3_only |-> FALSE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "receiver",
      location |-> "groupcontext",
      operation |-> "present",
      group_requires_v3_only |-> TRUE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "receiver",
      location |-> "groupinfo",
      operation |-> "present",
      group_requires_v3_only |-> TRUE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "receiver",
      location |-> "app_ephemeral",
      operation |-> "present",
      group_requires_v3_only |-> TRUE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "receiver",
      location |-> "safe_aad",
      operation |-> "present",
      group_requires_v3_only |-> TRUE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "receiver",
      location |-> "app_data_update",
      operation |-> "present",
      group_requires_v3_only |-> TRUE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "receiver",
      location |-> "leafnode",
      operation |-> "present",
      group_requires_v3_only |-> TRUE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "receiver",
      location |-> "groupinfo",
      operation |-> "present",
      group_requires_v3_only |-> TRUE,
      is_welcome |-> TRUE,
      every_leaf_has_valid_proof |-> TRUE], [role |-> "receiver",
      location |-> "groupinfo",
      operation |-> "present",
      group_requires_v3_only |-> TRUE,
      is_welcome |-> TRUE,
      every_leaf_has_valid_proof |-> FALSE], [role |-> "receiver",
      location |-> "groupcontext",
      operation |-> "present",
      group_requires_v3_only |-> FALSE,
      is_welcome |-> FALSE,
      every_leaf_has_valid_proof |-> TRUE]
  >>

(*
  @type: (() => Seq({ account_identity_same: Bool, ciphersuite_same: Bool, concurrent_retain_attempt: Bool, independent_proofs_concurrent: Bool, mls_signature_key_same: Bool, multi_ciphersuite_client: Bool, reuse_attempt: Bool, signature_scheme_same: Bool, signed_inputs_identical: Bool, signer_pubkey_matches_identity: Bool }));
*)
BindingChoices ==
  <<
    [signer_pubkey_matches_identity |-> TRUE,
      signed_inputs_identical |-> TRUE,
      account_identity_same |-> TRUE,
      ciphersuite_same |-> TRUE,
      signature_scheme_same |-> TRUE,
      mls_signature_key_same |-> TRUE,
      reuse_attempt |-> TRUE,
      multi_ciphersuite_client |-> FALSE,
      independent_proofs_concurrent |-> FALSE,
      concurrent_retain_attempt |-> FALSE], [signer_pubkey_matches_identity |->
        FALSE,
      signed_inputs_identical |-> TRUE,
      account_identity_same |-> TRUE,
      ciphersuite_same |-> TRUE,
      signature_scheme_same |-> TRUE,
      mls_signature_key_same |-> TRUE,
      reuse_attempt |-> TRUE,
      multi_ciphersuite_client |-> FALSE,
      independent_proofs_concurrent |-> FALSE,
      concurrent_retain_attempt |-> FALSE], [signer_pubkey_matches_identity |->
        TRUE,
      signed_inputs_identical |-> FALSE,
      account_identity_same |-> TRUE,
      ciphersuite_same |-> TRUE,
      signature_scheme_same |-> TRUE,
      mls_signature_key_same |-> TRUE,
      reuse_attempt |-> TRUE,
      multi_ciphersuite_client |-> FALSE,
      independent_proofs_concurrent |-> FALSE,
      concurrent_retain_attempt |-> FALSE], [signer_pubkey_matches_identity |->
        TRUE,
      signed_inputs_identical |-> TRUE,
      account_identity_same |-> FALSE,
      ciphersuite_same |-> TRUE,
      signature_scheme_same |-> TRUE,
      mls_signature_key_same |-> TRUE,
      reuse_attempt |-> TRUE,
      multi_ciphersuite_client |-> FALSE,
      independent_proofs_concurrent |-> FALSE,
      concurrent_retain_attempt |-> FALSE], [signer_pubkey_matches_identity |->
        TRUE,
      signed_inputs_identical |-> TRUE,
      account_identity_same |-> TRUE,
      ciphersuite_same |-> FALSE,
      signature_scheme_same |-> TRUE,
      mls_signature_key_same |-> TRUE,
      reuse_attempt |-> TRUE,
      multi_ciphersuite_client |-> FALSE,
      independent_proofs_concurrent |-> FALSE,
      concurrent_retain_attempt |-> FALSE], [signer_pubkey_matches_identity |->
        TRUE,
      signed_inputs_identical |-> TRUE,
      account_identity_same |-> TRUE,
      ciphersuite_same |-> TRUE,
      signature_scheme_same |-> FALSE,
      mls_signature_key_same |-> TRUE,
      reuse_attempt |-> TRUE,
      multi_ciphersuite_client |-> FALSE,
      independent_proofs_concurrent |-> FALSE,
      concurrent_retain_attempt |-> FALSE], [signer_pubkey_matches_identity |->
        TRUE,
      signed_inputs_identical |-> TRUE,
      account_identity_same |-> TRUE,
      ciphersuite_same |-> TRUE,
      signature_scheme_same |-> TRUE,
      mls_signature_key_same |-> FALSE,
      reuse_attempt |-> TRUE,
      multi_ciphersuite_client |-> FALSE,
      independent_proofs_concurrent |-> FALSE,
      concurrent_retain_attempt |-> FALSE], [signer_pubkey_matches_identity |->
        TRUE,
      signed_inputs_identical |-> TRUE,
      account_identity_same |-> TRUE,
      ciphersuite_same |-> TRUE,
      signature_scheme_same |-> TRUE,
      mls_signature_key_same |-> TRUE,
      reuse_attempt |-> FALSE,
      multi_ciphersuite_client |-> FALSE,
      independent_proofs_concurrent |-> FALSE,
      concurrent_retain_attempt |-> FALSE], [signer_pubkey_matches_identity |->
        TRUE,
      signed_inputs_identical |-> FALSE,
      account_identity_same |-> TRUE,
      ciphersuite_same |-> FALSE,
      signature_scheme_same |-> FALSE,
      mls_signature_key_same |-> FALSE,
      reuse_attempt |-> FALSE,
      multi_ciphersuite_client |-> TRUE,
      independent_proofs_concurrent |-> TRUE,
      concurrent_retain_attempt |-> TRUE], [signer_pubkey_matches_identity |->
        TRUE,
      signed_inputs_identical |-> TRUE,
      account_identity_same |-> TRUE,
      ciphersuite_same |-> TRUE,
      signature_scheme_same |-> TRUE,
      mls_signature_key_same |-> TRUE,
      reuse_attempt |-> FALSE,
      multi_ciphersuite_client |-> TRUE,
      independent_proofs_concurrent |-> TRUE,
      concurrent_retain_attempt |-> TRUE], [signer_pubkey_matches_identity |->
        TRUE,
      signed_inputs_identical |-> FALSE,
      account_identity_same |-> TRUE,
      ciphersuite_same |-> FALSE,
      signature_scheme_same |-> FALSE,
      mls_signature_key_same |-> FALSE,
      reuse_attempt |-> FALSE,
      multi_ciphersuite_client |-> FALSE,
      independent_proofs_concurrent |-> TRUE,
      concurrent_retain_attempt |-> TRUE], [signer_pubkey_matches_identity |->
        TRUE,
      signed_inputs_identical |-> FALSE,
      account_identity_same |-> TRUE,
      ciphersuite_same |-> FALSE,
      signature_scheme_same |-> FALSE,
      mls_signature_key_same |-> FALSE,
      reuse_attempt |-> FALSE,
      multi_ciphersuite_client |-> TRUE,
      independent_proofs_concurrent |-> FALSE,
      concurrent_retain_attempt |-> TRUE]
  >>

(*
  @type: (() => Seq({ is_add_proposal: Bool, kind: Str, leaf_advertises_v2: Bool, leaf_v2_entry_count: Int, proof_valid: Bool, target_group_requires_v3_only: Bool }));
*)
KeyPackageChoices ==
  <<
    [kind |-> "public",
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      proof_valid |-> TRUE,
      is_add_proposal |-> FALSE,
      target_group_requires_v3_only |-> FALSE], [kind |-> "private",
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      proof_valid |-> TRUE,
      is_add_proposal |-> FALSE,
      target_group_requires_v3_only |-> FALSE], [kind |-> "reinit",
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      proof_valid |-> TRUE,
      is_add_proposal |-> FALSE,
      target_group_requires_v3_only |-> FALSE], [kind |-> "public",
      leaf_advertises_v2 |-> FALSE,
      leaf_v2_entry_count |-> 1,
      proof_valid |-> TRUE,
      is_add_proposal |-> FALSE,
      target_group_requires_v3_only |-> FALSE], [kind |-> "public",
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 0,
      proof_valid |-> TRUE,
      is_add_proposal |-> FALSE,
      target_group_requires_v3_only |-> FALSE], [kind |-> "public",
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 2,
      proof_valid |-> TRUE,
      is_add_proposal |-> FALSE,
      target_group_requires_v3_only |-> FALSE], [kind |-> "public",
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      proof_valid |-> FALSE,
      is_add_proposal |-> FALSE,
      target_group_requires_v3_only |-> FALSE], [kind |-> "public",
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      proof_valid |-> TRUE,
      is_add_proposal |-> TRUE,
      target_group_requires_v3_only |-> TRUE], [kind |-> "public",
      leaf_advertises_v2 |-> FALSE,
      leaf_v2_entry_count |-> 1,
      proof_valid |-> TRUE,
      is_add_proposal |-> TRUE,
      target_group_requires_v3_only |-> TRUE], [kind |-> "public",
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 0,
      proof_valid |-> TRUE,
      is_add_proposal |-> TRUE,
      target_group_requires_v3_only |-> TRUE], [kind |-> "public",
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      proof_valid |-> FALSE,
      is_add_proposal |-> TRUE,
      target_group_requires_v3_only |-> TRUE]
  >>

(*
  @type: (() => Seq({ has_explicit_keypackage_origin: Bool, leaf_node_source_is_key_package: Bool }));
*)
InferenceChoices ==
  <<
    [leaf_node_source_is_key_package |-> TRUE,
      has_explicit_keypackage_origin |-> TRUE], [leaf_node_source_is_key_package |->
        TRUE,
      has_explicit_keypackage_origin |-> FALSE], [leaf_node_source_is_key_package |->
        FALSE,
      has_explicit_keypackage_origin |-> TRUE], [leaf_node_source_is_key_package |->
        FALSE,
      has_explicit_keypackage_origin |-> FALSE]
  >>

(*
  @type: (() => Seq({ event_id_valid: Bool, event_uses_validated_ciphersuite_scheme_and_key: Bool, group_requires_v2: Bool, identity_valid_xonly_pubkey: Bool, is_nonblank_member_leaf: Bool, leaf_advertises_v2: Bool, leaf_carries_v2_data: Bool, leaf_v2_entry_count: Int, signature_valid: Bool, signer_pubkey_equals_identity: Bool, valid_proof_count: Int }));
*)
LeafCheckChoices ==
  <<
    [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE], [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> FALSE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE], [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 0,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE], [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 2,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE], [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 0,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE], [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 2,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE], [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> FALSE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE], [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> FALSE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE], [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> FALSE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE], [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> FALSE,
      signature_valid |-> TRUE], [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> FALSE], [group_requires_v2 |-> FALSE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> FALSE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE], [group_requires_v2 |-> FALSE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE], [group_requires_v2 |-> FALSE,
      is_nonblank_member_leaf |-> TRUE,
      leaf_carries_v2_data |-> TRUE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> FALSE], [group_requires_v2 |-> TRUE,
      is_nonblank_member_leaf |-> FALSE,
      leaf_carries_v2_data |-> FALSE,
      leaf_advertises_v2 |-> TRUE,
      leaf_v2_entry_count |-> 1,
      valid_proof_count |-> 1,
      signer_pubkey_equals_identity |-> TRUE,
      identity_valid_xonly_pubkey |-> TRUE,
      event_uses_validated_ciphersuite_scheme_and_key |-> TRUE,
      event_id_valid |-> TRUE,
      signature_valid |-> TRUE]
  >>

(*
  @type: (() => Seq({ has_v2_support_entry_only: Bool, is_replacement_member_leaf: Bool, replacement_advertises_v2: Bool, replacement_has_v2_data_entry: Bool, requires_v2: Bool, requires_v3: Bool }));
*)
GroupContextChoices ==
  <<
    [requires_v2 |-> TRUE,
      requires_v3 |-> FALSE,
      has_v2_support_entry_only |-> FALSE,
      is_replacement_member_leaf |-> FALSE,
      replacement_advertises_v2 |-> FALSE,
      replacement_has_v2_data_entry |-> FALSE], [requires_v2 |-> TRUE,
      requires_v3 |-> TRUE,
      has_v2_support_entry_only |-> FALSE,
      is_replacement_member_leaf |-> FALSE,
      replacement_advertises_v2 |-> FALSE,
      replacement_has_v2_data_entry |-> FALSE], [requires_v2 |-> FALSE,
      requires_v3 |-> TRUE,
      has_v2_support_entry_only |-> FALSE,
      is_replacement_member_leaf |-> FALSE,
      replacement_advertises_v2 |-> FALSE,
      replacement_has_v2_data_entry |-> FALSE], [requires_v2 |-> FALSE,
      requires_v3 |-> FALSE,
      has_v2_support_entry_only |-> TRUE,
      is_replacement_member_leaf |-> FALSE,
      replacement_advertises_v2 |-> FALSE,
      replacement_has_v2_data_entry |-> FALSE], [requires_v2 |-> FALSE,
      requires_v3 |-> FALSE,
      has_v2_support_entry_only |-> FALSE,
      is_replacement_member_leaf |-> FALSE,
      replacement_advertises_v2 |-> FALSE,
      replacement_has_v2_data_entry |-> FALSE], [requires_v2 |-> FALSE,
      requires_v3 |-> TRUE,
      has_v2_support_entry_only |-> FALSE,
      is_replacement_member_leaf |-> TRUE,
      replacement_advertises_v2 |-> TRUE,
      replacement_has_v2_data_entry |-> FALSE], [requires_v2 |-> TRUE,
      requires_v3 |-> TRUE,
      has_v2_support_entry_only |-> FALSE,
      is_replacement_member_leaf |-> TRUE,
      replacement_advertises_v2 |-> TRUE,
      replacement_has_v2_data_entry |-> FALSE], [requires_v2 |-> FALSE,
      requires_v3 |-> TRUE,
      has_v2_support_entry_only |-> FALSE,
      is_replacement_member_leaf |-> TRUE,
      replacement_advertises_v2 |-> TRUE,
      replacement_has_v2_data_entry |-> TRUE], [requires_v2 |-> FALSE,
      requires_v3 |-> TRUE,
      has_v2_support_entry_only |-> FALSE,
      is_replacement_member_leaf |-> FALSE,
      replacement_advertises_v2 |-> TRUE,
      replacement_has_v2_data_entry |-> FALSE], [requires_v2 |-> FALSE,
      requires_v3 |-> TRUE,
      has_v2_support_entry_only |-> FALSE,
      is_replacement_member_leaf |-> TRUE,
      replacement_advertises_v2 |-> FALSE,
      replacement_has_v2_data_entry |-> FALSE]
  >>

(*
  @type: (() => Seq({ drops_v2_from_groupcontext: Bool, group_requires_v2: Bool, identity_equals_prior: Bool, is_replacement_of_own_leafnode: Bool, proof_covers_replacement_sig_key_and_signed_inputs: Bool, removes_member_leaf_from_tree: Bool, removes_v2_from_nonblank_member_leaf: Bool, replacement_proof_valid: Bool, resulting_epoch_requires_v3: Bool, v2_carried_or_required: Bool }));
*)
ReplacementChoices ==
  <<
    [is_replacement_of_own_leafnode |-> TRUE,
      identity_equals_prior |-> TRUE,
      v2_carried_or_required |-> TRUE,
      replacement_proof_valid |-> TRUE,
      proof_covers_replacement_sig_key_and_signed_inputs |-> TRUE,
      group_requires_v2 |-> TRUE,
      removes_v2_from_nonblank_member_leaf |-> FALSE,
      removes_member_leaf_from_tree |-> FALSE,
      drops_v2_from_groupcontext |-> FALSE,
      resulting_epoch_requires_v3 |-> FALSE], [is_replacement_of_own_leafnode |->
        TRUE,
      identity_equals_prior |-> FALSE,
      v2_carried_or_required |-> TRUE,
      replacement_proof_valid |-> TRUE,
      proof_covers_replacement_sig_key_and_signed_inputs |-> TRUE,
      group_requires_v2 |-> TRUE,
      removes_v2_from_nonblank_member_leaf |-> FALSE,
      removes_member_leaf_from_tree |-> FALSE,
      drops_v2_from_groupcontext |-> FALSE,
      resulting_epoch_requires_v3 |-> FALSE], [is_replacement_of_own_leafnode |->
        TRUE,
      identity_equals_prior |-> TRUE,
      v2_carried_or_required |-> TRUE,
      replacement_proof_valid |-> FALSE,
      proof_covers_replacement_sig_key_and_signed_inputs |-> TRUE,
      group_requires_v2 |-> TRUE,
      removes_v2_from_nonblank_member_leaf |-> FALSE,
      removes_member_leaf_from_tree |-> FALSE,
      drops_v2_from_groupcontext |-> FALSE,
      resulting_epoch_requires_v3 |-> FALSE], [is_replacement_of_own_leafnode |->
        TRUE,
      identity_equals_prior |-> TRUE,
      v2_carried_or_required |-> TRUE,
      replacement_proof_valid |-> TRUE,
      proof_covers_replacement_sig_key_and_signed_inputs |-> FALSE,
      group_requires_v2 |-> TRUE,
      removes_v2_from_nonblank_member_leaf |-> FALSE,
      removes_member_leaf_from_tree |-> FALSE,
      drops_v2_from_groupcontext |-> FALSE,
      resulting_epoch_requires_v3 |-> FALSE], [is_replacement_of_own_leafnode |->
        TRUE,
      identity_equals_prior |-> TRUE,
      v2_carried_or_required |-> FALSE,
      replacement_proof_valid |-> FALSE,
      proof_covers_replacement_sig_key_and_signed_inputs |-> FALSE,
      group_requires_v2 |-> FALSE,
      removes_v2_from_nonblank_member_leaf |-> FALSE,
      removes_member_leaf_from_tree |-> FALSE,
      drops_v2_from_groupcontext |-> FALSE,
      resulting_epoch_requires_v3 |-> FALSE], [is_replacement_of_own_leafnode |->
        TRUE,
      identity_equals_prior |-> TRUE,
      v2_carried_or_required |-> TRUE,
      replacement_proof_valid |-> TRUE,
      proof_covers_replacement_sig_key_and_signed_inputs |-> TRUE,
      group_requires_v2 |-> TRUE,
      removes_v2_from_nonblank_member_leaf |-> TRUE,
      removes_member_leaf_from_tree |-> FALSE,
      drops_v2_from_groupcontext |-> FALSE,
      resulting_epoch_requires_v3 |-> FALSE], [is_replacement_of_own_leafnode |->
        TRUE,
      identity_equals_prior |-> TRUE,
      v2_carried_or_required |-> TRUE,
      replacement_proof_valid |-> TRUE,
      proof_covers_replacement_sig_key_and_signed_inputs |-> TRUE,
      group_requires_v2 |-> TRUE,
      removes_v2_from_nonblank_member_leaf |-> TRUE,
      removes_member_leaf_from_tree |-> TRUE,
      drops_v2_from_groupcontext |-> FALSE,
      resulting_epoch_requires_v3 |-> FALSE], [is_replacement_of_own_leafnode |->
        TRUE,
      identity_equals_prior |-> TRUE,
      v2_carried_or_required |-> FALSE,
      replacement_proof_valid |-> FALSE,
      proof_covers_replacement_sig_key_and_signed_inputs |-> FALSE,
      group_requires_v2 |-> FALSE,
      removes_v2_from_nonblank_member_leaf |-> TRUE,
      removes_member_leaf_from_tree |-> FALSE,
      drops_v2_from_groupcontext |-> FALSE,
      resulting_epoch_requires_v3 |-> FALSE], [is_replacement_of_own_leafnode |->
        TRUE,
      identity_equals_prior |-> TRUE,
      v2_carried_or_required |-> TRUE,
      replacement_proof_valid |-> TRUE,
      proof_covers_replacement_sig_key_and_signed_inputs |-> TRUE,
      group_requires_v2 |-> TRUE,
      removes_v2_from_nonblank_member_leaf |-> FALSE,
      removes_member_leaf_from_tree |-> FALSE,
      drops_v2_from_groupcontext |-> TRUE,
      resulting_epoch_requires_v3 |-> TRUE], [is_replacement_of_own_leafnode |->
        TRUE,
      identity_equals_prior |-> TRUE,
      v2_carried_or_required |-> TRUE,
      replacement_proof_valid |-> TRUE,
      proof_covers_replacement_sig_key_and_signed_inputs |-> TRUE,
      group_requires_v2 |-> TRUE,
      removes_v2_from_nonblank_member_leaf |-> FALSE,
      removes_member_leaf_from_tree |-> FALSE,
      drops_v2_from_groupcontext |-> TRUE,
      resulting_epoch_requires_v3 |-> FALSE], [is_replacement_of_own_leafnode |->
        TRUE,
      identity_equals_prior |-> TRUE,
      v2_carried_or_required |-> TRUE,
      replacement_proof_valid |-> TRUE,
      proof_covers_replacement_sig_key_and_signed_inputs |-> TRUE,
      group_requires_v2 |-> TRUE,
      removes_v2_from_nonblank_member_leaf |-> FALSE,
      removes_member_leaf_from_tree |-> FALSE,
      drops_v2_from_groupcontext |-> FALSE,
      resulting_epoch_requires_v3 |-> TRUE]
  >>

(*
  @type: (({ every_leaf_has_valid_proof: Bool, group_requires_v3_only: Bool, is_welcome: Bool, location: Str, operation: Str, role: Str }) => Bool);
*)
producerOriginValidRule(x_216) ==
  IF x_216["role"] /= "producer" THEN TRUE ELSE x_216["location"] = "leafnode"

(*
  @type: (() => Seq({ both_leaf_proofs_valid: Bool, is_add_commit_activating_v3: Bool, is_add_in_group_requiring_v3: Bool, is_commit_referencing_add_keeps_v2_only: Bool, is_selection: Bool, is_standalone_add_v2_only: Bool, outer_keypackage_has_v2_entry: Bool, proof_moved_to_outer: Bool, v2_only_required: Bool, v3_required: Bool }));
*)
OuterEntryChoices ==
  <<
    [is_selection |-> TRUE,
      outer_keypackage_has_v2_entry |-> TRUE,
      v3_required |-> FALSE,
      v2_only_required |-> TRUE,
      both_leaf_proofs_valid |-> FALSE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> FALSE,
      is_standalone_add_v2_only |-> FALSE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> FALSE], [is_selection |-> TRUE,
      outer_keypackage_has_v2_entry |-> FALSE,
      v3_required |-> FALSE,
      v2_only_required |-> TRUE,
      both_leaf_proofs_valid |-> TRUE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> FALSE,
      is_standalone_add_v2_only |-> TRUE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> FALSE], [is_selection |-> FALSE,
      outer_keypackage_has_v2_entry |-> TRUE,
      v3_required |-> TRUE,
      v2_only_required |-> FALSE,
      both_leaf_proofs_valid |-> TRUE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> TRUE,
      is_standalone_add_v2_only |-> FALSE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> FALSE], [is_selection |-> FALSE,
      outer_keypackage_has_v2_entry |-> TRUE,
      v3_required |-> FALSE,
      v2_only_required |-> TRUE,
      both_leaf_proofs_valid |-> TRUE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> FALSE,
      is_standalone_add_v2_only |-> FALSE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> FALSE], [is_selection |-> TRUE,
      outer_keypackage_has_v2_entry |-> TRUE,
      v3_required |-> FALSE,
      v2_only_required |-> TRUE,
      both_leaf_proofs_valid |-> TRUE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> FALSE,
      is_standalone_add_v2_only |-> TRUE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> FALSE], [is_selection |-> FALSE,
      outer_keypackage_has_v2_entry |-> TRUE,
      v3_required |-> FALSE,
      v2_only_required |-> TRUE,
      both_leaf_proofs_valid |-> TRUE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> FALSE,
      is_standalone_add_v2_only |-> FALSE,
      is_commit_referencing_add_keeps_v2_only |-> TRUE,
      proof_moved_to_outer |-> FALSE], [is_selection |-> FALSE,
      outer_keypackage_has_v2_entry |-> TRUE,
      v3_required |-> TRUE,
      v2_only_required |-> FALSE,
      both_leaf_proofs_valid |-> TRUE,
      is_add_commit_activating_v3 |-> TRUE,
      is_add_in_group_requiring_v3 |-> FALSE,
      is_standalone_add_v2_only |-> FALSE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> FALSE], [is_selection |-> FALSE,
      outer_keypackage_has_v2_entry |-> TRUE,
      v3_required |-> TRUE,
      v2_only_required |-> FALSE,
      both_leaf_proofs_valid |-> TRUE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> TRUE,
      is_standalone_add_v2_only |-> FALSE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> FALSE], [is_selection |-> TRUE,
      outer_keypackage_has_v2_entry |-> TRUE,
      v3_required |-> FALSE,
      v2_only_required |-> TRUE,
      both_leaf_proofs_valid |-> FALSE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> FALSE,
      is_standalone_add_v2_only |-> TRUE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> TRUE], [is_selection |-> FALSE,
      outer_keypackage_has_v2_entry |-> TRUE,
      v3_required |-> TRUE,
      v2_only_required |-> FALSE,
      both_leaf_proofs_valid |-> FALSE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> TRUE,
      is_standalone_add_v2_only |-> FALSE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> TRUE], [is_selection |-> FALSE,
      outer_keypackage_has_v2_entry |-> TRUE,
      v3_required |-> FALSE,
      v2_only_required |-> TRUE,
      both_leaf_proofs_valid |-> FALSE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> FALSE,
      is_standalone_add_v2_only |-> TRUE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> FALSE], [is_selection |-> FALSE,
      outer_keypackage_has_v2_entry |-> FALSE,
      v3_required |-> FALSE,
      v2_only_required |-> TRUE,
      both_leaf_proofs_valid |-> TRUE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> FALSE,
      is_standalone_add_v2_only |-> TRUE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> FALSE], [is_selection |-> FALSE,
      outer_keypackage_has_v2_entry |-> TRUE,
      v3_required |-> FALSE,
      v2_only_required |-> TRUE,
      both_leaf_proofs_valid |-> TRUE,
      is_add_commit_activating_v3 |-> FALSE,
      is_add_in_group_requiring_v3 |-> FALSE,
      is_standalone_add_v2_only |-> FALSE,
      is_commit_referencing_add_keeps_v2_only |-> FALSE,
      proof_moved_to_outer |-> FALSE]
  >>

(*
  @type: (() => Seq({ advertises_v2: Bool, carries_v2_data: Bool, group_requires_v3_only: Bool, object_kind: Str, v2_proof_present: Bool, v2_proof_valid: Bool, v3_proof_valid: Bool }));
*)
PlacementV3Choices ==
  <<
    [object_kind |-> "add_keypackage",
      group_requires_v3_only |-> TRUE,
      v3_proof_valid |-> TRUE,
      advertises_v2 |-> FALSE,
      carries_v2_data |-> FALSE,
      v2_proof_present |-> FALSE,
      v2_proof_valid |-> FALSE], [object_kind |-> "update_or_updatepath",
      group_requires_v3_only |-> TRUE,
      v3_proof_valid |-> TRUE,
      advertises_v2 |-> FALSE,
      carries_v2_data |-> FALSE,
      v2_proof_present |-> FALSE,
      v2_proof_valid |-> FALSE], [object_kind |-> "replacement_member_leaf",
      group_requires_v3_only |-> TRUE,
      v3_proof_valid |-> TRUE,
      advertises_v2 |-> FALSE,
      carries_v2_data |-> FALSE,
      v2_proof_present |-> TRUE,
      v2_proof_valid |-> FALSE], [object_kind |-> "replacement_member_leaf",
      group_requires_v3_only |-> TRUE,
      v3_proof_valid |-> TRUE,
      advertises_v2 |-> TRUE,
      carries_v2_data |-> TRUE,
      v2_proof_present |-> TRUE,
      v2_proof_valid |-> TRUE], [object_kind |-> "replacement_member_leaf",
      group_requires_v3_only |-> TRUE,
      v3_proof_valid |-> TRUE,
      advertises_v2 |-> FALSE,
      carries_v2_data |-> FALSE,
      v2_proof_present |-> FALSE,
      v2_proof_valid |-> FALSE], [object_kind |-> "add_keypackage",
      group_requires_v3_only |-> TRUE,
      v3_proof_valid |-> TRUE,
      advertises_v2 |-> TRUE,
      carries_v2_data |-> TRUE,
      v2_proof_present |-> TRUE,
      v2_proof_valid |-> TRUE], [object_kind |-> "update_or_updatepath",
      group_requires_v3_only |-> TRUE,
      v3_proof_valid |-> TRUE,
      advertises_v2 |-> TRUE,
      carries_v2_data |-> TRUE,
      v2_proof_present |-> TRUE,
      v2_proof_valid |-> TRUE]
  >>

(*
  @type: (({ every_leaf_has_valid_proof: Bool, group_requires_v3_only: Bool, is_welcome: Bool, location: Str, operation: Str, role: Str }) => Bool);
*)
receiverRejectsPlacementRule(x_256) ==
  x_256["role"] = "receiver"
    /\ ((((x_256["location"] = "groupcontext" \/ x_256["location"] = "groupinfo")
          \/ x_256["location"] = "app_ephemeral")
        \/ x_256["location"] = "safe_aad")
      \/ x_256["location"] = "app_data_update")

(*
  @type: (() => Seq({ creator_initial_leaf_source_keypackage: Bool, evaluated_at_join: Bool, evaluated_on_reopen: Bool, group_requires_v3_only: Bool, has_v2_data: Bool, reinit_present: Bool, v2_proof_valid: Bool, v3_proof_valid: Bool }));
*)
CreatorChoices ==
  <<
    [group_requires_v3_only |-> TRUE,
      creator_initial_leaf_source_keypackage |-> TRUE,
      v3_proof_valid |-> TRUE,
      has_v2_data |-> FALSE,
      v2_proof_valid |-> FALSE,
      evaluated_at_join |-> TRUE,
      evaluated_on_reopen |-> TRUE,
      reinit_present |-> TRUE], [group_requires_v3_only |-> TRUE,
      creator_initial_leaf_source_keypackage |-> TRUE,
      v3_proof_valid |-> TRUE,
      has_v2_data |-> TRUE,
      v2_proof_valid |-> TRUE,
      evaluated_at_join |-> TRUE,
      evaluated_on_reopen |-> TRUE,
      reinit_present |-> TRUE], [group_requires_v3_only |-> TRUE,
      creator_initial_leaf_source_keypackage |-> TRUE,
      v3_proof_valid |-> TRUE,
      has_v2_data |-> TRUE,
      v2_proof_valid |-> FALSE,
      evaluated_at_join |-> TRUE,
      evaluated_on_reopen |-> TRUE,
      reinit_present |-> TRUE], [group_requires_v3_only |-> TRUE,
      creator_initial_leaf_source_keypackage |-> TRUE,
      v3_proof_valid |-> FALSE,
      has_v2_data |-> FALSE,
      v2_proof_valid |-> FALSE,
      evaluated_at_join |-> TRUE,
      evaluated_on_reopen |-> TRUE,
      reinit_present |-> TRUE], [group_requires_v3_only |-> FALSE,
      creator_initial_leaf_source_keypackage |-> TRUE,
      v3_proof_valid |-> TRUE,
      has_v2_data |-> FALSE,
      v2_proof_valid |-> FALSE,
      evaluated_at_join |-> TRUE,
      evaluated_on_reopen |-> TRUE,
      reinit_present |-> TRUE], [group_requires_v3_only |-> TRUE,
      creator_initial_leaf_source_keypackage |-> FALSE,
      v3_proof_valid |-> TRUE,
      has_v2_data |-> FALSE,
      v2_proof_valid |-> FALSE,
      evaluated_at_join |-> TRUE,
      evaluated_on_reopen |-> TRUE,
      reinit_present |-> TRUE]
  >>

(*
  @type: (({ every_leaf_has_valid_proof: Bool, group_requires_v3_only: Bool, is_welcome: Bool, location: Str, operation: Str, role: Str }) => Bool);
*)
appDataUpdateForbiddenRule(x_284) ==
  x_284["location"] = "app_data_update"
    /\ ((x_284["operation"] = "create" \/ x_284["operation"] = "replace")
      \/ x_284["operation"] = "remove")

(*
  @type: (() => Seq({ emits_f2f1: Bool, group_requires_v2: Bool, has_v2_proof: Bool, is_future_migration: Bool, is_v1_only_keypackage_or_leafnode: Bool, migration_some_member_leaves_v1_only: Bool, migration_weakens_v2_proof: Bool, requires_f2f1: Bool, v1_extension_present: Bool }));
*)
V1Choices ==
  <<
    [is_v1_only_keypackage_or_leafnode |-> TRUE,
      has_v2_proof |-> FALSE,
      v1_extension_present |-> TRUE,
      group_requires_v2 |-> FALSE,
      requires_f2f1 |-> FALSE,
      emits_f2f1 |-> FALSE,
      is_future_migration |-> FALSE,
      migration_weakens_v2_proof |-> FALSE,
      migration_some_member_leaves_v1_only |-> FALSE], [is_v1_only_keypackage_or_leafnode |->
        FALSE,
      has_v2_proof |-> TRUE,
      v1_extension_present |-> FALSE,
      group_requires_v2 |-> TRUE,
      requires_f2f1 |-> FALSE,
      emits_f2f1 |-> FALSE,
      is_future_migration |-> FALSE,
      migration_weakens_v2_proof |-> FALSE,
      migration_some_member_leaves_v1_only |-> FALSE], [is_v1_only_keypackage_or_leafnode |->
        TRUE,
      has_v2_proof |-> FALSE,
      v1_extension_present |-> TRUE,
      group_requires_v2 |-> TRUE,
      requires_f2f1 |-> FALSE,
      emits_f2f1 |-> FALSE,
      is_future_migration |-> FALSE,
      migration_weakens_v2_proof |-> FALSE,
      migration_some_member_leaves_v1_only |-> FALSE], [is_v1_only_keypackage_or_leafnode |->
        FALSE,
      has_v2_proof |-> TRUE,
      v1_extension_present |-> FALSE,
      group_requires_v2 |-> TRUE,
      requires_f2f1 |-> TRUE,
      emits_f2f1 |-> FALSE,
      is_future_migration |-> FALSE,
      migration_weakens_v2_proof |-> FALSE,
      migration_some_member_leaves_v1_only |-> FALSE], [is_v1_only_keypackage_or_leafnode |->
        FALSE,
      has_v2_proof |-> TRUE,
      v1_extension_present |-> FALSE,
      group_requires_v2 |-> TRUE,
      requires_f2f1 |-> FALSE,
      emits_f2f1 |-> TRUE,
      is_future_migration |-> FALSE,
      migration_weakens_v2_proof |-> FALSE,
      migration_some_member_leaves_v1_only |-> FALSE], [is_v1_only_keypackage_or_leafnode |->
        FALSE,
      has_v2_proof |-> TRUE,
      v1_extension_present |-> FALSE,
      group_requires_v2 |-> FALSE,
      requires_f2f1 |-> TRUE,
      emits_f2f1 |-> FALSE,
      is_future_migration |-> FALSE,
      migration_weakens_v2_proof |-> FALSE,
      migration_some_member_leaves_v1_only |-> FALSE], [is_v1_only_keypackage_or_leafnode |->
        FALSE,
      has_v2_proof |-> TRUE,
      v1_extension_present |-> FALSE,
      group_requires_v2 |-> FALSE,
      requires_f2f1 |-> FALSE,
      emits_f2f1 |-> FALSE,
      is_future_migration |-> FALSE,
      migration_weakens_v2_proof |-> FALSE,
      migration_some_member_leaves_v1_only |-> FALSE], [is_v1_only_keypackage_or_leafnode |->
        FALSE,
      has_v2_proof |-> TRUE,
      v1_extension_present |-> FALSE,
      group_requires_v2 |-> TRUE,
      requires_f2f1 |-> FALSE,
      emits_f2f1 |-> FALSE,
      is_future_migration |-> FALSE,
      migration_weakens_v2_proof |-> FALSE,
      migration_some_member_leaves_v1_only |-> FALSE], [is_v1_only_keypackage_or_leafnode |->
        FALSE,
      has_v2_proof |-> TRUE,
      v1_extension_present |-> FALSE,
      group_requires_v2 |-> TRUE,
      requires_f2f1 |-> FALSE,
      emits_f2f1 |-> FALSE,
      is_future_migration |-> TRUE,
      migration_weakens_v2_proof |-> TRUE,
      migration_some_member_leaves_v1_only |-> FALSE], [is_v1_only_keypackage_or_leafnode |->
        FALSE,
      has_v2_proof |-> TRUE,
      v1_extension_present |-> FALSE,
      group_requires_v2 |-> TRUE,
      requires_f2f1 |-> FALSE,
      emits_f2f1 |-> FALSE,
      is_future_migration |-> TRUE,
      migration_weakens_v2_proof |-> FALSE,
      migration_some_member_leaves_v1_only |-> TRUE], [is_v1_only_keypackage_or_leafnode |->
        FALSE,
      has_v2_proof |-> TRUE,
      v1_extension_present |-> FALSE,
      group_requires_v2 |-> TRUE,
      requires_f2f1 |-> FALSE,
      emits_f2f1 |-> FALSE,
      is_future_migration |-> TRUE,
      migration_weakens_v2_proof |-> FALSE,
      migration_some_member_leaves_v1_only |-> FALSE], [is_v1_only_keypackage_or_leafnode |->
        FALSE,
      has_v2_proof |-> TRUE,
      v1_extension_present |-> FALSE,
      group_requires_v2 |-> TRUE,
      requires_f2f1 |-> FALSE,
      emits_f2f1 |-> FALSE,
      is_future_migration |-> FALSE,
      migration_weakens_v2_proof |-> TRUE,
      migration_some_member_leaves_v1_only |-> TRUE]
  >>

(*
  @type: (({ every_leaf_has_valid_proof: Bool, group_requires_v3_only: Bool, is_welcome: Bool, location: Str, operation: Str, role: Str }) => Bool);
*)
welcomeGroupInfoRejectedRule(x_298) ==
  x_298["is_welcome"] /\ x_298["location"] = "groupinfo"

(*
  @type: (({ account_identity_same: Bool, ciphersuite_same: Bool, concurrent_retain_attempt: Bool, independent_proofs_concurrent: Bool, mls_signature_key_same: Bool, multi_ciphersuite_client: Bool, reuse_attempt: Bool, signature_scheme_same: Bool, signed_inputs_identical: Bool, signer_pubkey_matches_identity: Bool }) => Bool);
*)
proofBindingValidRule(x_306) == x_306["signer_pubkey_matches_identity"]

(*
  @type: (({ account_identity_same: Bool, ciphersuite_same: Bool, concurrent_retain_attempt: Bool, independent_proofs_concurrent: Bool, mls_signature_key_same: Bool, multi_ciphersuite_client: Bool, reuse_attempt: Bool, signature_scheme_same: Bool, signed_inputs_identical: Bool, signer_pubkey_matches_identity: Bool }) => Bool);
*)
proofReusePermittedRule(x_334) ==
  ((((x_334["reuse_attempt"] /\ x_334["signed_inputs_identical"])
          /\ x_334["account_identity_same"])
        /\ x_334["ciphersuite_same"])
      /\ x_334["signature_scheme_same"])
    /\ x_334["mls_signature_key_same"]

(*
  @type: (({ account_identity_same: Bool, ciphersuite_same: Bool, concurrent_retain_attempt: Bool, independent_proofs_concurrent: Bool, mls_signature_key_same: Bool, multi_ciphersuite_client: Bool, reuse_attempt: Bool, signature_scheme_same: Bool, signed_inputs_identical: Bool, signer_pubkey_matches_identity: Bool }) => Bool);
*)
concurrentIndependentReuseRule(x_363) ==
  ((x_363["multi_ciphersuite_client"] /\ x_363["concurrent_retain_attempt"])
      /\ x_363["independent_proofs_concurrent"])
    /\ ~((x_363["account_identity_same"] /\ x_363["ciphersuite_same"])
      /\ x_363["mls_signature_key_same"])

(*
  @type: (({ is_add_proposal: Bool, kind: Str, leaf_advertises_v2: Bool, leaf_v2_entry_count: Int, proof_valid: Bool, target_group_requires_v3_only: Bool }) => Bool);
*)
keyPackageComplianceRule(x_399) ==
  ((x_399["leaf_advertises_v2"] /\ x_399["leaf_v2_entry_count"] = 1)
      /\ x_399["proof_valid"])
    /\ ((x_399["kind"] = "public" \/ x_399["kind"] = "private")
      \/ x_399["kind"] = "reinit")

(*
  @type: (({ has_explicit_keypackage_origin: Bool, leaf_node_source_is_key_package: Bool }) => Bool);
*)
treatedAsKeypackageRule(x_411) ==
  x_411["leaf_node_source_is_key_package"]
    /\ x_411["has_explicit_keypackage_origin"]

(*
  @type: (({ event_id_valid: Bool, event_uses_validated_ciphersuite_scheme_and_key: Bool, group_requires_v2: Bool, identity_valid_xonly_pubkey: Bool, is_nonblank_member_leaf: Bool, leaf_advertises_v2: Bool, leaf_carries_v2_data: Bool, leaf_v2_entry_count: Int, signature_valid: Bool, signer_pubkey_equals_identity: Bool, valid_proof_count: Int }) => Bool);
*)
leafCheckedRule(x_427) ==
  (x_427["group_requires_v2"] /\ x_427["is_nonblank_member_leaf"])
    \/ x_427["leaf_carries_v2_data"]

(*
  @type: (({ event_id_valid: Bool, event_uses_validated_ciphersuite_scheme_and_key: Bool, group_requires_v2: Bool, identity_valid_xonly_pubkey: Bool, is_nonblank_member_leaf: Bool, leaf_advertises_v2: Bool, leaf_carries_v2_data: Bool, leaf_v2_entry_count: Int, signature_valid: Bool, signer_pubkey_equals_identity: Bool, valid_proof_count: Int }) => Bool);
*)
leafChecksPassRule(x_467) ==
  ((((((x_467["leaf_advertises_v2"] /\ x_467["leaf_v2_entry_count"] = 1)
              /\ x_467["valid_proof_count"] = 1)
            /\ x_467["signer_pubkey_equals_identity"])
          /\ x_467["identity_valid_xonly_pubkey"])
        /\ x_467["event_uses_validated_ciphersuite_scheme_and_key"])
      /\ x_467["event_id_valid"])
    /\ x_467["signature_valid"]

(*
  @type: (({ has_v2_support_entry_only: Bool, is_replacement_member_leaf: Bool, replacement_advertises_v2: Bool, replacement_has_v2_data_entry: Bool, requires_v2: Bool, requires_v3: Bool }) => Bool);
*)
contextRequirementCompliantRule(x_491) ==
  IF x_491["requires_v2"] THEN TRUE ELSE x_491["requires_v3"]

(*
  @type: (({ has_v2_support_entry_only: Bool, is_replacement_member_leaf: Bool, replacement_advertises_v2: Bool, replacement_has_v2_data_entry: Bool, requires_v2: Bool, requires_v3: Bool }) => Bool);
*)
replacementAdvertiseWithoutDataPermittedRule(x_517) ==
  (((x_517["requires_v3"] /\ ~(x_517["requires_v2"]))
        /\ x_517["is_replacement_member_leaf"])
      /\ x_517["replacement_advertises_v2"])
    /\ ~(x_517["replacement_has_v2_data_entry"])

(*
  @type: (({ drops_v2_from_groupcontext: Bool, group_requires_v2: Bool, identity_equals_prior: Bool, is_replacement_of_own_leafnode: Bool, proof_covers_replacement_sig_key_and_signed_inputs: Bool, removes_member_leaf_from_tree: Bool, removes_v2_from_nonblank_member_leaf: Bool, replacement_proof_valid: Bool, resulting_epoch_requires_v3: Bool, v2_carried_or_required: Bool }) => Bool);
*)
replacementIdentityOkRule(x_525) == x_525["identity_equals_prior"]

(*
  @type: (({ drops_v2_from_groupcontext: Bool, group_requires_v2: Bool, identity_equals_prior: Bool, is_replacement_of_own_leafnode: Bool, proof_covers_replacement_sig_key_and_signed_inputs: Bool, removes_member_leaf_from_tree: Bool, removes_v2_from_nonblank_member_leaf: Bool, replacement_proof_valid: Bool, resulting_epoch_requires_v3: Bool, v2_carried_or_required: Bool }) => Bool);
*)
replacementProofOkRule(x_542) ==
  ~(x_542["v2_carried_or_required"])
    \/ (x_542["replacement_proof_valid"]
      /\ x_542["proof_covers_replacement_sig_key_and_signed_inputs"])

(*
  @type: (({ drops_v2_from_groupcontext: Bool, group_requires_v2: Bool, identity_equals_prior: Bool, is_replacement_of_own_leafnode: Bool, proof_covers_replacement_sig_key_and_signed_inputs: Bool, removes_member_leaf_from_tree: Bool, removes_v2_from_nonblank_member_leaf: Bool, replacement_proof_valid: Bool, resulting_epoch_requires_v3: Bool, v2_carried_or_required: Bool }) => Bool);
*)
leafDataRemovalForbiddenRule(x_559) ==
  (x_559["group_requires_v2"] /\ x_559["removes_v2_from_nonblank_member_leaf"])
    /\ ~(x_559["removes_member_leaf_from_tree"])

(*
  @type: (({ drops_v2_from_groupcontext: Bool, group_requires_v2: Bool, identity_equals_prior: Bool, is_replacement_of_own_leafnode: Bool, proof_covers_replacement_sig_key_and_signed_inputs: Bool, removes_member_leaf_from_tree: Bool, removes_v2_from_nonblank_member_leaf: Bool, replacement_proof_valid: Bool, resulting_epoch_requires_v3: Bool, v2_carried_or_required: Bool }) => Bool);
*)
groupcontextDropAllowedRule(x_571) ==
  x_571["drops_v2_from_groupcontext"] /\ x_571["resulting_epoch_requires_v3"]

(*
  @type: (({ both_leaf_proofs_valid: Bool, is_add_commit_activating_v3: Bool, is_add_in_group_requiring_v3: Bool, is_commit_referencing_add_keeps_v2_only: Bool, is_selection: Bool, is_standalone_add_v2_only: Bool, outer_keypackage_has_v2_entry: Bool, proof_moved_to_outer: Bool, v2_only_required: Bool, v3_required: Bool }) => Bool);
*)
candidateExcludedRule(x_583) ==
  x_583["is_selection"] /\ x_583["outer_keypackage_has_v2_entry"]

(*
  @type: (({ both_leaf_proofs_valid: Bool, is_add_commit_activating_v3: Bool, is_add_in_group_requiring_v3: Bool, is_commit_referencing_add_keeps_v2_only: Bool, is_selection: Bool, is_standalone_add_v2_only: Bool, outer_keypackage_has_v2_entry: Bool, proof_moved_to_outer: Bool, v2_only_required: Bool, v3_required: Bool }) => Bool);
*)
outerEntryRejectedRule(x_595) ==
  x_595["outer_keypackage_has_v2_entry"] /\ x_595["v3_required"]

(*
  @type: (({ both_leaf_proofs_valid: Bool, is_add_commit_activating_v3: Bool, is_add_in_group_requiring_v3: Bool, is_commit_referencing_add_keeps_v2_only: Bool, is_selection: Bool, is_standalone_add_v2_only: Bool, outer_keypackage_has_v2_entry: Bool, proof_moved_to_outer: Bool, v2_only_required: Bool, v3_required: Bool }) => Bool);
*)
outerEntryOpaqueRule(x_612) ==
  (x_612["outer_keypackage_has_v2_entry"] /\ x_612["v2_only_required"])
    /\ ~(x_612["v3_required"])

(*
  @type: (({ both_leaf_proofs_valid: Bool, is_add_commit_activating_v3: Bool, is_add_in_group_requiring_v3: Bool, is_commit_referencing_add_keeps_v2_only: Bool, is_selection: Bool, is_standalone_add_v2_only: Bool, outer_keypackage_has_v2_entry: Bool, proof_moved_to_outer: Bool, v2_only_required: Bool, v3_required: Bool }) => Bool);
*)
outerPlacementAddAcceptedRule(x_643) ==
  ~(x_643["outer_keypackage_has_v2_entry"])
    \/ (((x_643["both_leaf_proofs_valid"]
          /\ ~(x_643["is_add_commit_activating_v3"]))
        /\ ~(x_643["is_add_in_group_requiring_v3"]))
      /\ (x_643["is_standalone_add_v2_only"]
        \/ x_643["is_commit_referencing_add_keeps_v2_only"]))

(*
  @type: (({ both_leaf_proofs_valid: Bool, is_add_commit_activating_v3: Bool, is_add_in_group_requiring_v3: Bool, is_commit_referencing_add_keeps_v2_only: Bool, is_selection: Bool, is_standalone_add_v2_only: Bool, outer_keypackage_has_v2_entry: Bool, proof_moved_to_outer: Bool, v2_only_required: Bool, v3_required: Bool }) => Bool);
*)
movedProofAddRejectedRule(x_651) == x_651["proof_moved_to_outer"]

(*
  @type: (({ advertises_v2: Bool, carries_v2_data: Bool, group_requires_v3_only: Bool, object_kind: Str, v2_proof_present: Bool, v2_proof_valid: Bool, v3_proof_valid: Bool }) => Bool);
*)
placementV3RejectedRule(x_694) ==
  IF x_694["object_kind"] = "add_keypackage"
  THEN ((x_694["group_requires_v3_only"] /\ x_694["v3_proof_valid"])
      /\ ~(x_694["advertises_v2"]))
    /\ ~(x_694["carries_v2_data"])
  ELSE IF x_694["object_kind"] = "replacement_member_leaf"
  THEN x_694["v2_proof_present"] /\ ~(x_694["v2_proof_valid"])
  ELSE FALSE

(*
  @type: (({ creator_initial_leaf_source_keypackage: Bool, evaluated_at_join: Bool, evaluated_on_reopen: Bool, group_requires_v3_only: Bool, has_v2_data: Bool, reinit_present: Bool, v2_proof_valid: Bool, v3_proof_valid: Bool }) => Bool);
*)
creatorLeafAcceptedRule(x_719) ==
  ((x_719["creator_initial_leaf_source_keypackage"]
        /\ x_719["group_requires_v3_only"])
      /\ x_719["v3_proof_valid"])
    /\ (~(x_719["has_v2_data"]) \/ x_719["v2_proof_valid"])

(*
  @type: (({ emits_f2f1: Bool, group_requires_v2: Bool, has_v2_proof: Bool, is_future_migration: Bool, is_v1_only_keypackage_or_leafnode: Bool, migration_some_member_leaves_v1_only: Bool, migration_weakens_v2_proof: Bool, requires_f2f1: Bool, v1_extension_present: Bool }) => Bool);
*)
acceptedAsV2ProofSubstituteRule(x_727) == x_727["has_v2_proof"]

(*
  @type: (({ emits_f2f1: Bool, group_requires_v2: Bool, has_v2_proof: Bool, is_future_migration: Bool, is_v1_only_keypackage_or_leafnode: Bool, migration_some_member_leaves_v1_only: Bool, migration_weakens_v2_proof: Bool, requires_f2f1: Bool, v1_extension_present: Bool }) => Bool);
*)
v1OnlyObjectRejectedRule(x_740) ==
  x_740["is_v1_only_keypackage_or_leafnode"] /\ ~(x_740["has_v2_proof"])

(*
  @type: (({ emits_f2f1: Bool, group_requires_v2: Bool, has_v2_proof: Bool, is_future_migration: Bool, is_v1_only_keypackage_or_leafnode: Bool, migration_some_member_leaves_v1_only: Bool, migration_weakens_v2_proof: Bool, requires_f2f1: Bool, v1_extension_present: Bool }) => Bool);
*)
v2ClientF2f1CompliantRule(x_758) ==
  IF x_758["group_requires_v2"]
  THEN ~(x_758["requires_f2f1"] \/ x_758["emits_f2f1"])
  ELSE TRUE

(*
  @type: (({ emits_f2f1: Bool, group_requires_v2: Bool, has_v2_proof: Bool, is_future_migration: Bool, is_v1_only_keypackage_or_leafnode: Bool, migration_some_member_leaves_v1_only: Bool, migration_weakens_v2_proof: Bool, requires_f2f1: Bool, v1_extension_present: Bool }) => Bool);
*)
legacyGroupOutsideProfileRule(x_771) ==
  x_771["requires_f2f1"] /\ ~(x_771["group_requires_v2"])

(*
  @type: (({ emits_f2f1: Bool, group_requires_v2: Bool, has_v2_proof: Bool, is_future_migration: Bool, is_v1_only_keypackage_or_leafnode: Bool, migration_some_member_leaves_v1_only: Bool, migration_weakens_v2_proof: Bool, requires_f2f1: Bool, v1_extension_present: Bool }) => Bool);
*)
futureMigrationValidRule(x_790) ==
  IF x_790["is_future_migration"]
  THEN ~(x_790["migration_weakens_v2_proof"])
    /\ ~(x_790["migration_some_member_leaves_v1_only"])
  ELSE TRUE

VARIABLE
  (*
    @type: { binding_events: Seq({ concurrent_independent_reuse_permitted: Bool, input: { account_identity_same: Bool, ciphersuite_same: Bool, concurrent_retain_attempt: Bool, independent_proofs_concurrent: Bool, mls_signature_key_same: Bool, multi_ciphersuite_client: Bool, reuse_attempt: Bool, signature_scheme_same: Bool, signed_inputs_identical: Bool, signer_pubkey_matches_identity: Bool }, proof_binding_valid: Bool, proof_reuse_permitted: Bool }), creator_events: Seq({ accepted_after_reinit: Bool, accepted_at_join: Bool, accepted_on_reopen: Bool, input: { creator_initial_leaf_source_keypackage: Bool, evaluated_at_join: Bool, evaluated_on_reopen: Bool, group_requires_v3_only: Bool, has_v2_data: Bool, reinit_present: Bool, v2_proof_valid: Bool, v3_proof_valid: Bool } }), groupcontext_events: Seq({ context_requirement_compliant: Bool, input: { has_v2_support_entry_only: Bool, is_replacement_member_leaf: Bool, replacement_advertises_v2: Bool, replacement_has_v2_data_entry: Bool, requires_v2: Bool, requires_v3: Bool }, replacement_advertise_without_data_permitted: Bool }), inference_events: Seq({ input: { has_explicit_keypackage_origin: Bool, leaf_node_source_is_key_package: Bool }, treated_as_keypackage: Bool }), keypackage_events: Seq({ input: { is_add_proposal: Bool, kind: Str, leaf_advertises_v2: Bool, leaf_v2_entry_count: Int, proof_valid: Bool, target_group_requires_v3_only: Bool }, keypackage_compliant: Bool }), leafcheck_events: Seq({ enclosing_object_rejected: Bool, input: { event_id_valid: Bool, event_uses_validated_ciphersuite_scheme_and_key: Bool, group_requires_v2: Bool, identity_valid_xonly_pubkey: Bool, is_nonblank_member_leaf: Bool, leaf_advertises_v2: Bool, leaf_carries_v2_data: Bool, leaf_v2_entry_count: Int, signature_valid: Bool, signer_pubkey_equals_identity: Bool, valid_proof_count: Int }, leaf_checked: Bool, leaf_checks_pass: Bool }), origin_events: Seq({ appdataupdate_forbidden: Bool, input: { every_leaf_has_valid_proof: Bool, group_requires_v3_only: Bool, is_welcome: Bool, location: Str, operation: Str, role: Str }, producer_origin_valid: Bool, receiver_rejects_placement: Bool, welcome_groupinfo_rejected: Bool }), outer_events: Seq({ candidate_excluded_from_selection: Bool, input: { both_leaf_proofs_valid: Bool, is_add_commit_activating_v3: Bool, is_add_in_group_requiring_v3: Bool, is_commit_referencing_add_keeps_v2_only: Bool, is_selection: Bool, is_standalone_add_v2_only: Bool, outer_keypackage_has_v2_entry: Bool, proof_moved_to_outer: Bool, v2_only_required: Bool, v3_required: Bool }, moved_proof_add_rejected: Bool, outer_entry_rejected_invalid_encoding: Bool, outer_entry_treated_opaque: Bool, outer_placement_add_accepted: Bool }), placement_v3_events: Seq({ input: { advertises_v2: Bool, carries_v2_data: Bool, group_requires_v3_only: Bool, object_kind: Str, v2_proof_present: Bool, v2_proof_valid: Bool, v3_proof_valid: Bool }, placement_accepted: Bool, placement_rejected: Bool }), replacement_events: Seq({ groupcontext_drop_allowed: Bool, input: { drops_v2_from_groupcontext: Bool, group_requires_v2: Bool, identity_equals_prior: Bool, is_replacement_of_own_leafnode: Bool, proof_covers_replacement_sig_key_and_signed_inputs: Bool, removes_member_leaf_from_tree: Bool, removes_v2_from_nonblank_member_leaf: Bool, replacement_proof_valid: Bool, resulting_epoch_requires_v3: Bool, v2_carried_or_required: Bool }, leaf_data_removal_forbidden: Bool, replacement_identity_ok: Bool, replacement_proof_ok: Bool }), v1_events: Seq({ accepted_as_v2_proof_substitute: Bool, future_migration_valid: Bool, input: { emits_f2f1: Bool, group_requires_v2: Bool, has_v2_proof: Bool, is_future_migration: Bool, is_v1_only_keypackage_or_leafnode: Bool, migration_some_member_leaves_v1_only: Bool, migration_weakens_v2_proof: Bool, requires_f2f1: Bool, v1_extension_present: Bool }, legacy_group_outside_profile: Bool, v1_only_object_rejected: Bool, v2_client_f2f1_compliant: Bool }) };
  *)
  s

(*
  @type: (({ event_id_valid: Bool, event_uses_validated_ciphersuite_scheme_and_key: Bool, group_requires_v2: Bool, identity_valid_xonly_pubkey: Bool, is_nonblank_member_leaf: Bool, leaf_advertises_v2: Bool, leaf_carries_v2_data: Bool, leaf_v2_entry_count: Int, signature_valid: Bool, signer_pubkey_equals_identity: Bool, valid_proof_count: Int }) => Bool);
*)
enclosingObjectRejectedRule(x_478) ==
  leafCheckedRule(x_478) /\ ~(leafChecksPassRule(x_478))

(*
  @type: (() => Bool);
*)
init ==
  s
      = [origin_events |-> <<>>,
        binding_events |-> <<>>,
        keypackage_events |-> <<>>,
        inference_events |-> <<>>,
        leafcheck_events |-> <<>>,
        groupcontext_events |-> <<>>,
        replacement_events |-> <<>>,
        outer_events |-> <<>>,
        placement_v3_events |-> <<>>,
        creator_events |-> <<>>,
        v1_events |-> <<>>]

(*
  @type: (({ every_leaf_has_valid_proof: Bool, group_requires_v3_only: Bool, is_welcome: Bool, location: Str, operation: Str, role: Str }) => Bool);
*)
attemptOrigin(x_2945) ==
  LET (*
    @type: (() => { appdataupdate_forbidden: Bool, input: { every_leaf_has_valid_proof: Bool, group_requires_v3_only: Bool, is_welcome: Bool, location: Str, operation: Str, role: Str }, producer_origin_valid: Bool, receiver_rejects_placement: Bool, welcome_groupinfo_rejected: Bool });
  *)
  ev ==
    [input |-> x_2945,
      producer_origin_valid |-> producerOriginValidRule(x_2945),
      receiver_rejects_placement |-> receiverRejectsPlacementRule(x_2945),
      appdataupdate_forbidden |-> appDataUpdateForbiddenRule(x_2945),
      welcome_groupinfo_rejected |-> welcomeGroupInfoRejectedRule(x_2945)]
  IN
  s' := [ s EXCEPT !["origin_events"] = Append(s["origin_events"], (ev)) ]

(*
  @type: (({ account_identity_same: Bool, ciphersuite_same: Bool, concurrent_retain_attempt: Bool, independent_proofs_concurrent: Bool, mls_signature_key_same: Bool, multi_ciphersuite_client: Bool, reuse_attempt: Bool, signature_scheme_same: Bool, signed_inputs_identical: Bool, signer_pubkey_matches_identity: Bool }) => Bool);
*)
attemptBinding(x_2976) ==
  LET (*
    @type: (() => { concurrent_independent_reuse_permitted: Bool, input: { account_identity_same: Bool, ciphersuite_same: Bool, concurrent_retain_attempt: Bool, independent_proofs_concurrent: Bool, mls_signature_key_same: Bool, multi_ciphersuite_client: Bool, reuse_attempt: Bool, signature_scheme_same: Bool, signed_inputs_identical: Bool, signer_pubkey_matches_identity: Bool }, proof_binding_valid: Bool, proof_reuse_permitted: Bool });
  *)
  ev ==
    [input |-> x_2976,
      proof_binding_valid |-> proofBindingValidRule(x_2976),
      proof_reuse_permitted |-> proofReusePermittedRule(x_2976),
      concurrent_independent_reuse_permitted |->
        concurrentIndependentReuseRule(x_2976)]
  IN
  s' := [ s EXCEPT !["binding_events"] = Append(s["binding_events"], (ev)) ]

(*
  @type: (({ is_add_proposal: Bool, kind: Str, leaf_advertises_v2: Bool, leaf_v2_entry_count: Int, proof_valid: Bool, target_group_requires_v3_only: Bool }) => Bool);
*)
attemptKeyPackage(x_3001) ==
  LET (*
    @type: (() => { input: { is_add_proposal: Bool, kind: Str, leaf_advertises_v2: Bool, leaf_v2_entry_count: Int, proof_valid: Bool, target_group_requires_v3_only: Bool }, keypackage_compliant: Bool });
  *)
  ev ==
    [input |-> x_3001,
      keypackage_compliant |-> keyPackageComplianceRule(x_3001)]
  IN
  s'
      := [
        s EXCEPT
          !["keypackage_events"] = Append(s["keypackage_events"], (ev))
      ]

(*
  @type: (({ has_explicit_keypackage_origin: Bool, leaf_node_source_is_key_package: Bool }) => Bool);
*)
attemptInference(x_3026) ==
  LET (*
    @type: (() => { input: { has_explicit_keypackage_origin: Bool, leaf_node_source_is_key_package: Bool }, treated_as_keypackage: Bool });
  *)
  ev ==
    [input |-> x_3026,
      treated_as_keypackage |-> treatedAsKeypackageRule(x_3026)]
  IN
  s' := [ s EXCEPT !["inference_events"] = Append(s["inference_events"], (ev)) ]

(*
  @type: (({ has_v2_support_entry_only: Bool, is_replacement_member_leaf: Bool, replacement_advertises_v2: Bool, replacement_has_v2_data_entry: Bool, requires_v2: Bool, requires_v3: Bool }) => Bool);
*)
attemptGroupContext(x_3085) ==
  LET (*
    @type: (() => { context_requirement_compliant: Bool, input: { has_v2_support_entry_only: Bool, is_replacement_member_leaf: Bool, replacement_advertises_v2: Bool, replacement_has_v2_data_entry: Bool, requires_v2: Bool, requires_v3: Bool }, replacement_advertise_without_data_permitted: Bool });
  *)
  ev ==
    [input |-> x_3085,
      context_requirement_compliant |-> contextRequirementCompliantRule(x_3085),
      replacement_advertise_without_data_permitted |->
        replacementAdvertiseWithoutDataPermittedRule(x_3085)]
  IN
  s'
      := [
        s EXCEPT
          !["groupcontext_events"] = Append(s["groupcontext_events"], (ev))
      ]

(*
  @type: (({ drops_v2_from_groupcontext: Bool, group_requires_v2: Bool, identity_equals_prior: Bool, is_replacement_of_own_leafnode: Bool, proof_covers_replacement_sig_key_and_signed_inputs: Bool, removes_member_leaf_from_tree: Bool, removes_v2_from_nonblank_member_leaf: Bool, replacement_proof_valid: Bool, resulting_epoch_requires_v3: Bool, v2_carried_or_required: Bool }) => Bool);
*)
attemptReplacement(x_3119) ==
  LET (*
    @type: (() => { groupcontext_drop_allowed: Bool, input: { drops_v2_from_groupcontext: Bool, group_requires_v2: Bool, identity_equals_prior: Bool, is_replacement_of_own_leafnode: Bool, proof_covers_replacement_sig_key_and_signed_inputs: Bool, removes_member_leaf_from_tree: Bool, removes_v2_from_nonblank_member_leaf: Bool, replacement_proof_valid: Bool, resulting_epoch_requires_v3: Bool, v2_carried_or_required: Bool }, leaf_data_removal_forbidden: Bool, replacement_identity_ok: Bool, replacement_proof_ok: Bool });
  *)
  ev ==
    [input |-> x_3119,
      replacement_identity_ok |-> replacementIdentityOkRule(x_3119),
      replacement_proof_ok |-> replacementProofOkRule(x_3119),
      leaf_data_removal_forbidden |-> leafDataRemovalForbiddenRule(x_3119),
      groupcontext_drop_allowed |-> groupcontextDropAllowedRule(x_3119)]
  IN
  s'
      := [
        s EXCEPT
          !["replacement_events"] = Append(s["replacement_events"], (ev))
      ]

(*
  @type: (({ both_leaf_proofs_valid: Bool, is_add_commit_activating_v3: Bool, is_add_in_group_requiring_v3: Bool, is_commit_referencing_add_keeps_v2_only: Bool, is_selection: Bool, is_standalone_add_v2_only: Bool, outer_keypackage_has_v2_entry: Bool, proof_moved_to_outer: Bool, v2_only_required: Bool, v3_required: Bool }) => Bool);
*)
attemptOuterEntry(x_3156) ==
  LET (*
    @type: (() => { candidate_excluded_from_selection: Bool, input: { both_leaf_proofs_valid: Bool, is_add_commit_activating_v3: Bool, is_add_in_group_requiring_v3: Bool, is_commit_referencing_add_keeps_v2_only: Bool, is_selection: Bool, is_standalone_add_v2_only: Bool, outer_keypackage_has_v2_entry: Bool, proof_moved_to_outer: Bool, v2_only_required: Bool, v3_required: Bool }, moved_proof_add_rejected: Bool, outer_entry_rejected_invalid_encoding: Bool, outer_entry_treated_opaque: Bool, outer_placement_add_accepted: Bool });
  *)
  ev ==
    [input |-> x_3156,
      candidate_excluded_from_selection |-> candidateExcludedRule(x_3156),
      outer_entry_rejected_invalid_encoding |-> outerEntryRejectedRule(x_3156),
      outer_entry_treated_opaque |-> outerEntryOpaqueRule(x_3156),
      outer_placement_add_accepted |-> outerPlacementAddAcceptedRule(x_3156),
      moved_proof_add_rejected |-> movedProofAddRejectedRule(x_3156)]
  IN
  s' := [ s EXCEPT !["outer_events"] = Append(s["outer_events"], (ev)) ]

(*
  @type: (({ advertises_v2: Bool, carries_v2_data: Bool, group_requires_v3_only: Bool, object_kind: Str, v2_proof_present: Bool, v2_proof_valid: Bool, v3_proof_valid: Bool }) => Bool);
*)
attemptPlacementV3(x_3187) ==
  LET (*@type: (() => Bool); *) rejected == placementV3RejectedRule(x_3187) IN
  LET (*
    @type: (() => { input: { advertises_v2: Bool, carries_v2_data: Bool, group_requires_v3_only: Bool, object_kind: Str, v2_proof_present: Bool, v2_proof_valid: Bool, v3_proof_valid: Bool }, placement_accepted: Bool, placement_rejected: Bool });
  *)
  ev ==
    [input |-> x_3187,
      placement_rejected |-> rejected,
      placement_accepted |-> ~rejected]
  IN
  s'
      := [
        s EXCEPT
          !["placement_v3_events"] = Append(s["placement_v3_events"], (ev))
      ]

(*
  @type: (({ creator_initial_leaf_source_keypackage: Bool, evaluated_at_join: Bool, evaluated_on_reopen: Bool, group_requires_v3_only: Bool, has_v2_data: Bool, reinit_present: Bool, v2_proof_valid: Bool, v3_proof_valid: Bool }) => Bool);
*)
attemptCreatorLeaf(x_3219) ==
  LET (*@type: (() => Bool); *) accepted == creatorLeafAcceptedRule(x_3219) IN
  LET (*
    @type: (() => { accepted_after_reinit: Bool, accepted_at_join: Bool, accepted_on_reopen: Bool, input: { creator_initial_leaf_source_keypackage: Bool, evaluated_at_join: Bool, evaluated_on_reopen: Bool, group_requires_v3_only: Bool, has_v2_data: Bool, reinit_present: Bool, v2_proof_valid: Bool, v3_proof_valid: Bool } });
  *)
  ev ==
    [input |-> x_3219,
      accepted_at_join |-> accepted,
      accepted_on_reopen |-> accepted,
      accepted_after_reinit |-> accepted]
  IN
  s' := [ s EXCEPT !["creator_events"] = Append(s["creator_events"], (ev)) ]

(*
  @type: (({ emits_f2f1: Bool, group_requires_v2: Bool, has_v2_proof: Bool, is_future_migration: Bool, is_v1_only_keypackage_or_leafnode: Bool, migration_some_member_leaves_v1_only: Bool, migration_weakens_v2_proof: Bool, requires_f2f1: Bool, v1_extension_present: Bool }) => Bool);
*)
attemptV1Migration(x_3256) ==
  LET (*
    @type: (() => { accepted_as_v2_proof_substitute: Bool, future_migration_valid: Bool, input: { emits_f2f1: Bool, group_requires_v2: Bool, has_v2_proof: Bool, is_future_migration: Bool, is_v1_only_keypackage_or_leafnode: Bool, migration_some_member_leaves_v1_only: Bool, migration_weakens_v2_proof: Bool, requires_f2f1: Bool, v1_extension_present: Bool }, legacy_group_outside_profile: Bool, v1_only_object_rejected: Bool, v2_client_f2f1_compliant: Bool });
  *)
  ev ==
    [input |-> x_3256,
      accepted_as_v2_proof_substitute |->
        acceptedAsV2ProofSubstituteRule(x_3256),
      v1_only_object_rejected |-> v1OnlyObjectRejectedRule(x_3256),
      v2_client_f2f1_compliant |-> v2ClientF2f1CompliantRule(x_3256),
      legacy_group_outside_profile |-> legacyGroupOutsideProfileRule(x_3256),
      future_migration_valid |-> futureMigrationValidRule(x_3256)]
  IN
  s' := [ s EXCEPT !["v1_events"] = Append(s["v1_events"], (ev)) ]

(*
  @type: (({ event_id_valid: Bool, event_uses_validated_ciphersuite_scheme_and_key: Bool, group_requires_v2: Bool, identity_valid_xonly_pubkey: Bool, is_nonblank_member_leaf: Bool, leaf_advertises_v2: Bool, leaf_carries_v2_data: Bool, leaf_v2_entry_count: Int, signature_valid: Bool, signer_pubkey_equals_identity: Bool, valid_proof_count: Int }) => Bool);
*)
attemptLeafCheck(x_3057) ==
  LET (*
    @type: (() => { enclosing_object_rejected: Bool, input: { event_id_valid: Bool, event_uses_validated_ciphersuite_scheme_and_key: Bool, group_requires_v2: Bool, identity_valid_xonly_pubkey: Bool, is_nonblank_member_leaf: Bool, leaf_advertises_v2: Bool, leaf_carries_v2_data: Bool, leaf_v2_entry_count: Int, signature_valid: Bool, signer_pubkey_equals_identity: Bool, valid_proof_count: Int }, leaf_checked: Bool, leaf_checks_pass: Bool });
  *)
  ev ==
    [input |-> x_3057,
      leaf_checked |-> leafCheckedRule(x_3057),
      leaf_checks_pass |-> leafChecksPassRule(x_3057),
      enclosing_object_rejected |-> enclosingObjectRejectedRule(x_3057)]
  IN
  s' := [ s EXCEPT !["leafcheck_events"] = Append(s["leafcheck_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomOrigin ==
  \E i \in 0 .. Len((OriginChoices)) - 1:
    attemptOrigin((OriginChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomBinding ==
  \E i \in 0 .. Len((BindingChoices)) - 1:
    attemptBinding((BindingChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomKeyPackage ==
  \E i \in 0 .. Len((KeyPackageChoices)) - 1:
    attemptKeyPackage((KeyPackageChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomInference ==
  \E i \in 0 .. Len((InferenceChoices)) - 1:
    attemptInference((InferenceChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomGroupContext ==
  \E i \in 0 .. Len((GroupContextChoices)) - 1:
    attemptGroupContext((GroupContextChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomReplacement ==
  \E i \in 0 .. Len((ReplacementChoices)) - 1:
    attemptReplacement((ReplacementChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomOuterEntry ==
  \E i \in 0 .. Len((OuterEntryChoices)) - 1:
    attemptOuterEntry((OuterEntryChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomPlacementV3 ==
  \E i \in 0 .. Len((PlacementV3Choices)) - 1:
    attemptPlacementV3((PlacementV3Choices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomCreatorLeaf ==
  \E i \in 0 .. Len((CreatorChoices)) - 1:
    attemptCreatorLeaf((CreatorChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomV1Migration ==
  \E i \in 0 .. Len((V1Choices)) - 1: attemptV1Migration((V1Choices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
randomLeafCheck ==
  \E i \in 0 .. Len((LeafCheckChoices)) - 1:
    attemptLeafCheck((LeafCheckChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomOrigin
    \/ randomBinding
    \/ randomKeyPackage
    \/ randomInference
    \/ randomLeafCheck
    \/ randomGroupContext
    \/ randomReplacement
    \/ randomOuterEntry
    \/ randomPlacementV3
    \/ randomCreatorLeaf
    \/ randomV1Migration

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
