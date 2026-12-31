// Account identity proof v2: component origin/placement, signer binding and reuse,
// KeyPackage presence and inference, tree/leaf validation, GroupContext v2/v3
// requirement and replacement exception, lifecycle removal, outer KeyPackage
// dictionary handling, placement cases, creator initial leaf and v1 migration.
// Upstream: spec-source/app-components/account-identity-proof-v2.md L20-207.
module account_identity_proof {
  import types.* from "./types"

  type OriginInput = {
    role: str,
    location: str,
    operation: str,
    group_requires_v3_only: bool,
    is_welcome: bool,
    every_leaf_has_valid_proof: bool
  }
  type OriginEvent = {
    input: OriginInput,
    producer_origin_valid: bool,
    receiver_rejects_placement: bool,
    appdataupdate_forbidden: bool,
    welcome_groupinfo_rejected: bool
  }

  type BindingInput = {
    signer_pubkey_matches_identity: bool,
    signed_inputs_identical: bool,
    account_identity_same: bool,
    ciphersuite_same: bool,
    signature_scheme_same: bool,
    mls_signature_key_same: bool,
    reuse_attempt: bool,
    multi_ciphersuite_client: bool,
    independent_proofs_concurrent: bool,
    concurrent_retain_attempt: bool
  }
  type BindingEvent = {
    input: BindingInput,
    proof_binding_valid: bool,
    proof_reuse_permitted: bool,
    concurrent_independent_reuse_permitted: bool
  }

  type KeyPackageInput = {
    kind: str,
    leaf_advertises_v2: bool,
    leaf_v2_entry_count: int,
    proof_valid: bool,
    is_add_proposal: bool,
    target_group_requires_v3_only: bool
  }
  type KeyPackageEvent = {
    input: KeyPackageInput,
    keypackage_compliant: bool
  }

  type InferenceInput = {
    leaf_node_source_is_key_package: bool,
    has_explicit_keypackage_origin: bool
  }
  type InferenceEvent = {
    input: InferenceInput,
    treated_as_keypackage: bool
  }

  type LeafCheckInput = {
    group_requires_v2: bool,
    is_nonblank_member_leaf: bool,
    leaf_carries_v2_data: bool,
    leaf_advertises_v2: bool,
    leaf_v2_entry_count: int,
    valid_proof_count: int,
    signer_pubkey_equals_identity: bool,
    identity_valid_xonly_pubkey: bool,
    event_uses_validated_ciphersuite_scheme_and_key: bool,
    event_id_valid: bool,
    signature_valid: bool
  }
  type LeafCheckEvent = {
    input: LeafCheckInput,
    leaf_checked: bool,
    leaf_checks_pass: bool,
    enclosing_object_rejected: bool
  }

  type GroupContextReqInput = {
    requires_v2: bool,
    requires_v3: bool,
    has_v2_support_entry_only: bool,
    is_replacement_member_leaf: bool,
    replacement_advertises_v2: bool,
    replacement_has_v2_data_entry: bool
  }
  type GroupContextReqEvent = {
    input: GroupContextReqInput,
    context_requirement_compliant: bool,
    replacement_advertise_without_data_permitted: bool
  }

  type ReplacementInput = {
    is_replacement_of_own_leafnode: bool,
    identity_equals_prior: bool,
    v2_carried_or_required: bool,
    replacement_proof_valid: bool,
    proof_covers_replacement_sig_key_and_signed_inputs: bool,
    group_requires_v2: bool,
    removes_v2_from_nonblank_member_leaf: bool,
    removes_member_leaf_from_tree: bool,
    drops_v2_from_groupcontext: bool,
    resulting_epoch_requires_v3: bool
  }
  type ReplacementEvent = {
    input: ReplacementInput,
    replacement_identity_ok: bool,
    replacement_proof_ok: bool,
    leaf_data_removal_forbidden: bool,
    groupcontext_drop_allowed: bool
  }

  type OuterEntryInput = {
    is_selection: bool,
    outer_keypackage_has_v2_entry: bool,
    v3_required: bool,
    v2_only_required: bool,
    both_leaf_proofs_valid: bool,
    is_add_commit_activating_v3: bool,
    is_add_in_group_requiring_v3: bool,
    is_standalone_add_v2_only: bool,
    is_commit_referencing_add_keeps_v2_only: bool,
    proof_moved_to_outer: bool
  }
  type OuterEntryEvent = {
    input: OuterEntryInput,
    candidate_excluded_from_selection: bool,
    outer_entry_rejected_invalid_encoding: bool,
    outer_entry_treated_opaque: bool,
    outer_placement_add_accepted: bool,
    moved_proof_add_rejected: bool
  }

  type PlacementV3Input = {
    object_kind: str,
    group_requires_v3_only: bool,
    v3_proof_valid: bool,
    advertises_v2: bool,
    carries_v2_data: bool,
    v2_proof_present: bool,
    v2_proof_valid: bool
  }
  type PlacementV3Event = {
    input: PlacementV3Input,
    placement_rejected: bool,
    placement_accepted: bool
  }

  type CreatorLeafInput = {
    group_requires_v3_only: bool,
    creator_initial_leaf_source_keypackage: bool,
    v3_proof_valid: bool,
    has_v2_data: bool,
    v2_proof_valid: bool,
    evaluated_at_join: bool,
    evaluated_on_reopen: bool,
    reinit_present: bool
  }
  type CreatorLeafEvent = {
    input: CreatorLeafInput,
    accepted_at_join: bool,
    accepted_on_reopen: bool,
    accepted_after_reinit: bool
  }

  type V1MigrationInput = {
    is_v1_only_keypackage_or_leafnode: bool,
    has_v2_proof: bool,
    v1_extension_present: bool,
    group_requires_v2: bool,
    requires_f2f1: bool,
    emits_f2f1: bool,
    is_future_migration: bool,
    migration_weakens_v2_proof: bool,
    migration_some_member_leaves_v1_only: bool
  }
  type V1MigrationEvent = {
    input: V1MigrationInput,
    accepted_as_v2_proof_substitute: bool,
    v1_only_object_rejected: bool,
    v2_client_f2f1_compliant: bool,
    legacy_group_outside_profile: bool,
    future_migration_valid: bool
  }

  type AIPState = {
    origin_events: List[OriginEvent],
    binding_events: List[BindingEvent],
    keypackage_events: List[KeyPackageEvent],
    inference_events: List[InferenceEvent],
    leafcheck_events: List[LeafCheckEvent],
    groupcontext_events: List[GroupContextReqEvent],
    replacement_events: List[ReplacementEvent],
    outer_events: List[OuterEntryEvent],
    placement_v3_events: List[PlacementV3Event],
    creator_events: List[CreatorLeafEvent],
    v1_events: List[V1MigrationEvent]
  }

  var s: AIPState

  // ---- model decision helpers (properties do not call these) ----

  pure def producerOriginValidRule(x: OriginInput): bool =
    if (x.role != "producer") true else x.location == "leafnode"

  pure def receiverRejectsPlacementRule(x: OriginInput): bool =
    x.role == "receiver" and
      (x.location == "groupcontext" or x.location == "groupinfo" or
        x.location == "app_ephemeral" or x.location == "safe_aad" or
        x.location == "app_data_update")

  pure def appDataUpdateForbiddenRule(x: OriginInput): bool =
    x.location == "app_data_update" and
      (x.operation == "create" or x.operation == "replace" or x.operation == "remove")

  pure def welcomeGroupInfoRejectedRule(x: OriginInput): bool =
    x.is_welcome and x.location == "groupinfo"

  pure def proofBindingValidRule(x: BindingInput): bool =
    x.signer_pubkey_matches_identity

  pure def proofReusePermittedRule(x: BindingInput): bool =
    x.reuse_attempt and x.signed_inputs_identical and
      x.account_identity_same and x.ciphersuite_same and
      x.signature_scheme_same and x.mls_signature_key_same

  pure def concurrentIndependentReuseRule(x: BindingInput): bool =
    x.multi_ciphersuite_client and x.concurrent_retain_attempt and
      x.independent_proofs_concurrent and
      not(x.account_identity_same and x.ciphersuite_same and x.mls_signature_key_same)

  pure def keyPackageComplianceRule(x: KeyPackageInput): bool =
    x.leaf_advertises_v2 and x.leaf_v2_entry_count == 1 and x.proof_valid and
      (x.kind == "public" or x.kind == "private" or x.kind == "reinit")

  pure def treatedAsKeypackageRule(x: InferenceInput): bool =
    x.leaf_node_source_is_key_package and x.has_explicit_keypackage_origin

  pure def leafCheckedRule(x: LeafCheckInput): bool =
    (x.group_requires_v2 and x.is_nonblank_member_leaf) or x.leaf_carries_v2_data

  pure def leafChecksPassRule(x: LeafCheckInput): bool =
    x.leaf_advertises_v2 and x.leaf_v2_entry_count == 1 and
      x.valid_proof_count == 1 and x.signer_pubkey_equals_identity and
      x.identity_valid_xonly_pubkey and
      x.event_uses_validated_ciphersuite_scheme_and_key and
      x.event_id_valid and x.signature_valid

  pure def enclosingObjectRejectedRule(x: LeafCheckInput): bool =
    leafCheckedRule(x) and not(leafChecksPassRule(x))

  pure def contextRequirementCompliantRule(x: GroupContextReqInput): bool =
    if (x.requires_v2) true else x.requires_v3

  pure def replacementAdvertiseWithoutDataPermittedRule(x: GroupContextReqInput): bool =
    x.requires_v3 and not(x.requires_v2) and x.is_replacement_member_leaf and
      x.replacement_advertises_v2 and not(x.replacement_has_v2_data_entry)

  pure def replacementIdentityOkRule(x: ReplacementInput): bool =
    x.identity_equals_prior

  pure def replacementProofOkRule(x: ReplacementInput): bool =
    not(x.v2_carried_or_required) or
      (x.replacement_proof_valid and
        x.proof_covers_replacement_sig_key_and_signed_inputs)

  pure def leafDataRemovalForbiddenRule(x: ReplacementInput): bool =
    x.group_requires_v2 and x.removes_v2_from_nonblank_member_leaf and
      not(x.removes_member_leaf_from_tree)

  pure def groupcontextDropAllowedRule(x: ReplacementInput): bool =
    x.drops_v2_from_groupcontext and x.resulting_epoch_requires_v3

  pure def candidateExcludedRule(x: OuterEntryInput): bool =
    x.is_selection and x.outer_keypackage_has_v2_entry

  pure def outerEntryRejectedRule(x: OuterEntryInput): bool =
    x.outer_keypackage_has_v2_entry and x.v3_required

  pure def outerEntryOpaqueRule(x: OuterEntryInput): bool =
    x.outer_keypackage_has_v2_entry and x.v2_only_required and not(x.v3_required)

  pure def outerPlacementAddAcceptedRule(x: OuterEntryInput): bool =
    not(x.outer_keypackage_has_v2_entry) or
      (x.both_leaf_proofs_valid and
        not(x.is_add_commit_activating_v3) and
        not(x.is_add_in_group_requiring_v3) and
        (x.is_standalone_add_v2_only or
          x.is_commit_referencing_add_keeps_v2_only))

  pure def movedProofAddRejectedRule(x: OuterEntryInput): bool =
    x.proof_moved_to_outer

  pure def placementV3RejectedRule(x: PlacementV3Input): bool =
    if (x.object_kind == "add_keypackage")
      x.group_requires_v3_only and x.v3_proof_valid and
        not(x.advertises_v2) and not(x.carries_v2_data)
    else if (x.object_kind == "replacement_member_leaf")
      x.v2_proof_present and not(x.v2_proof_valid)
    else
      false

  pure def creatorLeafAcceptedRule(x: CreatorLeafInput): bool =
    x.creator_initial_leaf_source_keypackage and x.group_requires_v3_only and
      x.v3_proof_valid and (not(x.has_v2_data) or x.v2_proof_valid)

  pure def acceptedAsV2ProofSubstituteRule(x: V1MigrationInput): bool =
    x.has_v2_proof

  pure def v1OnlyObjectRejectedRule(x: V1MigrationInput): bool =
    x.is_v1_only_keypackage_or_leafnode and not(x.has_v2_proof)

  pure def v2ClientF2f1CompliantRule(x: V1MigrationInput): bool =
    if (x.group_requires_v2)
      not(x.requires_f2f1 or x.emits_f2f1)
    else
      true

  pure def legacyGroupOutsideProfileRule(x: V1MigrationInput): bool =
    x.requires_f2f1 and not(x.group_requires_v2)

  pure def futureMigrationValidRule(x: V1MigrationInput): bool =
    if (x.is_future_migration)
      not(x.migration_weakens_v2_proof) and
        not(x.migration_some_member_leaves_v1_only)
    else
      true

  // ---- template lists ----

  pure val OriginChoices: List[OriginInput] = List(
    { role: "producer", location: "leafnode", operation: "create", group_requires_v3_only: false, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "producer", location: "groupcontext", operation: "create", group_requires_v3_only: false, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "producer", location: "groupinfo", operation: "create", group_requires_v3_only: false, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "producer", location: "app_ephemeral", operation: "create", group_requires_v3_only: false, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "producer", location: "safe_aad", operation: "create", group_requires_v3_only: false, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "producer", location: "app_data_update", operation: "create", group_requires_v3_only: false, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "producer", location: "app_data_update", operation: "replace", group_requires_v3_only: false, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "producer", location: "app_data_update", operation: "remove", group_requires_v3_only: false, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "receiver", location: "groupcontext", operation: "present", group_requires_v3_only: true, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "receiver", location: "groupinfo", operation: "present", group_requires_v3_only: true, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "receiver", location: "app_ephemeral", operation: "present", group_requires_v3_only: true, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "receiver", location: "safe_aad", operation: "present", group_requires_v3_only: true, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "receiver", location: "app_data_update", operation: "present", group_requires_v3_only: true, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "receiver", location: "leafnode", operation: "present", group_requires_v3_only: true, is_welcome: false, every_leaf_has_valid_proof: true },
    { role: "receiver", location: "groupinfo", operation: "present", group_requires_v3_only: true, is_welcome: true, every_leaf_has_valid_proof: true },
    { role: "receiver", location: "groupinfo", operation: "present", group_requires_v3_only: true, is_welcome: true, every_leaf_has_valid_proof: false },
    { role: "receiver", location: "groupcontext", operation: "present", group_requires_v3_only: false, is_welcome: false, every_leaf_has_valid_proof: true }
  )

  pure val BindingChoices: List[BindingInput] = List(
    { signer_pubkey_matches_identity: true, signed_inputs_identical: true, account_identity_same: true, ciphersuite_same: true, signature_scheme_same: true, mls_signature_key_same: true, reuse_attempt: true, multi_ciphersuite_client: false, independent_proofs_concurrent: false, concurrent_retain_attempt: false },
    { signer_pubkey_matches_identity: false, signed_inputs_identical: true, account_identity_same: true, ciphersuite_same: true, signature_scheme_same: true, mls_signature_key_same: true, reuse_attempt: true, multi_ciphersuite_client: false, independent_proofs_concurrent: false, concurrent_retain_attempt: false },
    { signer_pubkey_matches_identity: true, signed_inputs_identical: false, account_identity_same: true, ciphersuite_same: true, signature_scheme_same: true, mls_signature_key_same: true, reuse_attempt: true, multi_ciphersuite_client: false, independent_proofs_concurrent: false, concurrent_retain_attempt: false },
    { signer_pubkey_matches_identity: true, signed_inputs_identical: true, account_identity_same: false, ciphersuite_same: true, signature_scheme_same: true, mls_signature_key_same: true, reuse_attempt: true, multi_ciphersuite_client: false, independent_proofs_concurrent: false, concurrent_retain_attempt: false },
    { signer_pubkey_matches_identity: true, signed_inputs_identical: true, account_identity_same: true, ciphersuite_same: false, signature_scheme_same: true, mls_signature_key_same: true, reuse_attempt: true, multi_ciphersuite_client: false, independent_proofs_concurrent: false, concurrent_retain_attempt: false },
    { signer_pubkey_matches_identity: true, signed_inputs_identical: true, account_identity_same: true, ciphersuite_same: true, signature_scheme_same: false, mls_signature_key_same: true, reuse_attempt: true, multi_ciphersuite_client: false, independent_proofs_concurrent: false, concurrent_retain_attempt: false },
    { signer_pubkey_matches_identity: true, signed_inputs_identical: true, account_identity_same: true, ciphersuite_same: true, signature_scheme_same: true, mls_signature_key_same: false, reuse_attempt: true, multi_ciphersuite_client: false, independent_proofs_concurrent: false, concurrent_retain_attempt: false },
    { signer_pubkey_matches_identity: true, signed_inputs_identical: true, account_identity_same: true, ciphersuite_same: true, signature_scheme_same: true, mls_signature_key_same: true, reuse_attempt: false, multi_ciphersuite_client: false, independent_proofs_concurrent: false, concurrent_retain_attempt: false },
    { signer_pubkey_matches_identity: true, signed_inputs_identical: false, account_identity_same: true, ciphersuite_same: false, signature_scheme_same: false, mls_signature_key_same: false, reuse_attempt: false, multi_ciphersuite_client: true, independent_proofs_concurrent: true, concurrent_retain_attempt: true },
    { signer_pubkey_matches_identity: true, signed_inputs_identical: true, account_identity_same: true, ciphersuite_same: true, signature_scheme_same: true, mls_signature_key_same: true, reuse_attempt: false, multi_ciphersuite_client: true, independent_proofs_concurrent: true, concurrent_retain_attempt: true },
    { signer_pubkey_matches_identity: true, signed_inputs_identical: false, account_identity_same: true, ciphersuite_same: false, signature_scheme_same: false, mls_signature_key_same: false, reuse_attempt: false, multi_ciphersuite_client: false, independent_proofs_concurrent: true, concurrent_retain_attempt: true },
    { signer_pubkey_matches_identity: true, signed_inputs_identical: false, account_identity_same: true, ciphersuite_same: false, signature_scheme_same: false, mls_signature_key_same: false, reuse_attempt: false, multi_ciphersuite_client: true, independent_proofs_concurrent: false, concurrent_retain_attempt: true }
  )

  pure val KeyPackageChoices: List[KeyPackageInput] = List(
    { kind: "public", leaf_advertises_v2: true, leaf_v2_entry_count: 1, proof_valid: true, is_add_proposal: false, target_group_requires_v3_only: false },
    { kind: "private", leaf_advertises_v2: true, leaf_v2_entry_count: 1, proof_valid: true, is_add_proposal: false, target_group_requires_v3_only: false },
    { kind: "reinit", leaf_advertises_v2: true, leaf_v2_entry_count: 1, proof_valid: true, is_add_proposal: false, target_group_requires_v3_only: false },
    { kind: "public", leaf_advertises_v2: false, leaf_v2_entry_count: 1, proof_valid: true, is_add_proposal: false, target_group_requires_v3_only: false },
    { kind: "public", leaf_advertises_v2: true, leaf_v2_entry_count: 0, proof_valid: true, is_add_proposal: false, target_group_requires_v3_only: false },
    { kind: "public", leaf_advertises_v2: true, leaf_v2_entry_count: 2, proof_valid: true, is_add_proposal: false, target_group_requires_v3_only: false },
    { kind: "public", leaf_advertises_v2: true, leaf_v2_entry_count: 1, proof_valid: false, is_add_proposal: false, target_group_requires_v3_only: false },
    { kind: "public", leaf_advertises_v2: true, leaf_v2_entry_count: 1, proof_valid: true, is_add_proposal: true, target_group_requires_v3_only: true },
    { kind: "public", leaf_advertises_v2: false, leaf_v2_entry_count: 1, proof_valid: true, is_add_proposal: true, target_group_requires_v3_only: true },
    { kind: "public", leaf_advertises_v2: true, leaf_v2_entry_count: 0, proof_valid: true, is_add_proposal: true, target_group_requires_v3_only: true },
    { kind: "public", leaf_advertises_v2: true, leaf_v2_entry_count: 1, proof_valid: false, is_add_proposal: true, target_group_requires_v3_only: true }
  )

  pure val InferenceChoices: List[InferenceInput] = List(
    { leaf_node_source_is_key_package: true, has_explicit_keypackage_origin: true },
    { leaf_node_source_is_key_package: true, has_explicit_keypackage_origin: false },
    { leaf_node_source_is_key_package: false, has_explicit_keypackage_origin: true },
    { leaf_node_source_is_key_package: false, has_explicit_keypackage_origin: false }
  )

  pure val LeafCheckChoices: List[LeafCheckInput] = List(
    { group_requires_v2: true, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: true },
    { group_requires_v2: true, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: false, leaf_v2_entry_count: 1, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: true },
    { group_requires_v2: true, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 0, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: true },
    { group_requires_v2: true, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 2, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: true },
    { group_requires_v2: true, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 0, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: true },
    { group_requires_v2: true, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 2, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: true },
    { group_requires_v2: true, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 1, signer_pubkey_equals_identity: false, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: true },
    { group_requires_v2: true, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: false, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: true },
    { group_requires_v2: true, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: false, event_id_valid: true, signature_valid: true },
    { group_requires_v2: true, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: false, signature_valid: true },
    { group_requires_v2: true, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: false },
    { group_requires_v2: false, is_nonblank_member_leaf: true, leaf_carries_v2_data: false, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: true },
    { group_requires_v2: false, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: true },
    { group_requires_v2: false, is_nonblank_member_leaf: true, leaf_carries_v2_data: true, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: false },
    { group_requires_v2: true, is_nonblank_member_leaf: false, leaf_carries_v2_data: false, leaf_advertises_v2: true, leaf_v2_entry_count: 1, valid_proof_count: 1, signer_pubkey_equals_identity: true, identity_valid_xonly_pubkey: true, event_uses_validated_ciphersuite_scheme_and_key: true, event_id_valid: true, signature_valid: true }
  )

  pure val GroupContextChoices: List[GroupContextReqInput] = List(
    { requires_v2: true, requires_v3: false, has_v2_support_entry_only: false, is_replacement_member_leaf: false, replacement_advertises_v2: false, replacement_has_v2_data_entry: false },
    { requires_v2: true, requires_v3: true, has_v2_support_entry_only: false, is_replacement_member_leaf: false, replacement_advertises_v2: false, replacement_has_v2_data_entry: false },
    { requires_v2: false, requires_v3: true, has_v2_support_entry_only: false, is_replacement_member_leaf: false, replacement_advertises_v2: false, replacement_has_v2_data_entry: false },
    { requires_v2: false, requires_v3: false, has_v2_support_entry_only: true, is_replacement_member_leaf: false, replacement_advertises_v2: false, replacement_has_v2_data_entry: false },
    { requires_v2: false, requires_v3: false, has_v2_support_entry_only: false, is_replacement_member_leaf: false, replacement_advertises_v2: false, replacement_has_v2_data_entry: false },
    { requires_v2: false, requires_v3: true, has_v2_support_entry_only: false, is_replacement_member_leaf: true, replacement_advertises_v2: true, replacement_has_v2_data_entry: false },
    { requires_v2: true, requires_v3: true, has_v2_support_entry_only: false, is_replacement_member_leaf: true, replacement_advertises_v2: true, replacement_has_v2_data_entry: false },
    { requires_v2: false, requires_v3: true, has_v2_support_entry_only: false, is_replacement_member_leaf: true, replacement_advertises_v2: true, replacement_has_v2_data_entry: true },
    { requires_v2: false, requires_v3: true, has_v2_support_entry_only: false, is_replacement_member_leaf: false, replacement_advertises_v2: true, replacement_has_v2_data_entry: false },
    { requires_v2: false, requires_v3: true, has_v2_support_entry_only: false, is_replacement_member_leaf: true, replacement_advertises_v2: false, replacement_has_v2_data_entry: false }
  )

  pure val ReplacementChoices: List[ReplacementInput] = List(
    { is_replacement_of_own_leafnode: true, identity_equals_prior: true, v2_carried_or_required: true, replacement_proof_valid: true, proof_covers_replacement_sig_key_and_signed_inputs: true, group_requires_v2: true, removes_v2_from_nonblank_member_leaf: false, removes_member_leaf_from_tree: false, drops_v2_from_groupcontext: false, resulting_epoch_requires_v3: false },
    { is_replacement_of_own_leafnode: true, identity_equals_prior: false, v2_carried_or_required: true, replacement_proof_valid: true, proof_covers_replacement_sig_key_and_signed_inputs: true, group_requires_v2: true, removes_v2_from_nonblank_member_leaf: false, removes_member_leaf_from_tree: false, drops_v2_from_groupcontext: false, resulting_epoch_requires_v3: false },
    { is_replacement_of_own_leafnode: true, identity_equals_prior: true, v2_carried_or_required: true, replacement_proof_valid: false, proof_covers_replacement_sig_key_and_signed_inputs: true, group_requires_v2: true, removes_v2_from_nonblank_member_leaf: false, removes_member_leaf_from_tree: false, drops_v2_from_groupcontext: false, resulting_epoch_requires_v3: false },
    { is_replacement_of_own_leafnode: true, identity_equals_prior: true, v2_carried_or_required: true, replacement_proof_valid: true, proof_covers_replacement_sig_key_and_signed_inputs: false, group_requires_v2: true, removes_v2_from_nonblank_member_leaf: false, removes_member_leaf_from_tree: false, drops_v2_from_groupcontext: false, resulting_epoch_requires_v3: false },
    { is_replacement_of_own_leafnode: true, identity_equals_prior: true, v2_carried_or_required: false, replacement_proof_valid: false, proof_covers_replacement_sig_key_and_signed_inputs: false, group_requires_v2: false, removes_v2_from_nonblank_member_leaf: false, removes_member_leaf_from_tree: false, drops_v2_from_groupcontext: false, resulting_epoch_requires_v3: false },
    { is_replacement_of_own_leafnode: true, identity_equals_prior: true, v2_carried_or_required: true, replacement_proof_valid: true, proof_covers_replacement_sig_key_and_signed_inputs: true, group_requires_v2: true, removes_v2_from_nonblank_member_leaf: true, removes_member_leaf_from_tree: false, drops_v2_from_groupcontext: false, resulting_epoch_requires_v3: false },
    { is_replacement_of_own_leafnode: true, identity_equals_prior: true, v2_carried_or_required: true, replacement_proof_valid: true, proof_covers_replacement_sig_key_and_signed_inputs: true, group_requires_v2: true, removes_v2_from_nonblank_member_leaf: true, removes_member_leaf_from_tree: true, drops_v2_from_groupcontext: false, resulting_epoch_requires_v3: false },
    { is_replacement_of_own_leafnode: true, identity_equals_prior: true, v2_carried_or_required: false, replacement_proof_valid: false, proof_covers_replacement_sig_key_and_signed_inputs: false, group_requires_v2: false, removes_v2_from_nonblank_member_leaf: true, removes_member_leaf_from_tree: false, drops_v2_from_groupcontext: false, resulting_epoch_requires_v3: false },
    { is_replacement_of_own_leafnode: true, identity_equals_prior: true, v2_carried_or_required: true, replacement_proof_valid: true, proof_covers_replacement_sig_key_and_signed_inputs: true, group_requires_v2: true, removes_v2_from_nonblank_member_leaf: false, removes_member_leaf_from_tree: false, drops_v2_from_groupcontext: true, resulting_epoch_requires_v3: true },
    { is_replacement_of_own_leafnode: true, identity_equals_prior: true, v2_carried_or_required: true, replacement_proof_valid: true, proof_covers_replacement_sig_key_and_signed_inputs: true, group_requires_v2: true, removes_v2_from_nonblank_member_leaf: false, removes_member_leaf_from_tree: false, drops_v2_from_groupcontext: true, resulting_epoch_requires_v3: false },
    { is_replacement_of_own_leafnode: true, identity_equals_prior: true, v2_carried_or_required: true, replacement_proof_valid: true, proof_covers_replacement_sig_key_and_signed_inputs: true, group_requires_v2: true, removes_v2_from_nonblank_member_leaf: false, removes_member_leaf_from_tree: false, drops_v2_from_groupcontext: false, resulting_epoch_requires_v3: true }
  )

  pure val OuterEntryChoices: List[OuterEntryInput] = List(
    { is_selection: true, outer_keypackage_has_v2_entry: true, v3_required: false, v2_only_required: true, both_leaf_proofs_valid: false, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: false, is_standalone_add_v2_only: false, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: false },
    { is_selection: true, outer_keypackage_has_v2_entry: false, v3_required: false, v2_only_required: true, both_leaf_proofs_valid: true, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: false, is_standalone_add_v2_only: true, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: false },
    { is_selection: false, outer_keypackage_has_v2_entry: true, v3_required: true, v2_only_required: false, both_leaf_proofs_valid: true, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: true, is_standalone_add_v2_only: false, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: false },
    { is_selection: false, outer_keypackage_has_v2_entry: true, v3_required: false, v2_only_required: true, both_leaf_proofs_valid: true, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: false, is_standalone_add_v2_only: false, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: false },
    { is_selection: true, outer_keypackage_has_v2_entry: true, v3_required: false, v2_only_required: true, both_leaf_proofs_valid: true, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: false, is_standalone_add_v2_only: true, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: false },
    { is_selection: false, outer_keypackage_has_v2_entry: true, v3_required: false, v2_only_required: true, both_leaf_proofs_valid: true, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: false, is_standalone_add_v2_only: false, is_commit_referencing_add_keeps_v2_only: true, proof_moved_to_outer: false },
    { is_selection: false, outer_keypackage_has_v2_entry: true, v3_required: true, v2_only_required: false, both_leaf_proofs_valid: true, is_add_commit_activating_v3: true, is_add_in_group_requiring_v3: false, is_standalone_add_v2_only: false, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: false },
    { is_selection: false, outer_keypackage_has_v2_entry: true, v3_required: true, v2_only_required: false, both_leaf_proofs_valid: true, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: true, is_standalone_add_v2_only: false, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: false },
    { is_selection: true, outer_keypackage_has_v2_entry: true, v3_required: false, v2_only_required: true, both_leaf_proofs_valid: false, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: false, is_standalone_add_v2_only: true, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: true },
    { is_selection: false, outer_keypackage_has_v2_entry: true, v3_required: true, v2_only_required: false, both_leaf_proofs_valid: false, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: true, is_standalone_add_v2_only: false, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: true },
    { is_selection: false, outer_keypackage_has_v2_entry: true, v3_required: false, v2_only_required: true, both_leaf_proofs_valid: false, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: false, is_standalone_add_v2_only: true, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: false },
    { is_selection: false, outer_keypackage_has_v2_entry: false, v3_required: false, v2_only_required: true, both_leaf_proofs_valid: true, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: false, is_standalone_add_v2_only: true, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: false },
    { is_selection: false, outer_keypackage_has_v2_entry: true, v3_required: false, v2_only_required: true, both_leaf_proofs_valid: true, is_add_commit_activating_v3: false, is_add_in_group_requiring_v3: false, is_standalone_add_v2_only: false, is_commit_referencing_add_keeps_v2_only: false, proof_moved_to_outer: false }
  )

  pure val PlacementV3Choices: List[PlacementV3Input] = List(
    { object_kind: "add_keypackage", group_requires_v3_only: true, v3_proof_valid: true, advertises_v2: false, carries_v2_data: false, v2_proof_present: false, v2_proof_valid: false },
    { object_kind: "update_or_updatepath", group_requires_v3_only: true, v3_proof_valid: true, advertises_v2: false, carries_v2_data: false, v2_proof_present: false, v2_proof_valid: false },
    { object_kind: "replacement_member_leaf", group_requires_v3_only: true, v3_proof_valid: true, advertises_v2: false, carries_v2_data: false, v2_proof_present: true, v2_proof_valid: false },
    { object_kind: "replacement_member_leaf", group_requires_v3_only: true, v3_proof_valid: true, advertises_v2: true, carries_v2_data: true, v2_proof_present: true, v2_proof_valid: true },
    { object_kind: "replacement_member_leaf", group_requires_v3_only: true, v3_proof_valid: true, advertises_v2: false, carries_v2_data: false, v2_proof_present: false, v2_proof_valid: false },
    { object_kind: "add_keypackage", group_requires_v3_only: true, v3_proof_valid: true, advertises_v2: true, carries_v2_data: true, v2_proof_present: true, v2_proof_valid: true },
    { object_kind: "update_or_updatepath", group_requires_v3_only: true, v3_proof_valid: true, advertises_v2: true, carries_v2_data: true, v2_proof_present: true, v2_proof_valid: true }
  )

  pure val CreatorChoices: List[CreatorLeafInput] = List(
    { group_requires_v3_only: true, creator_initial_leaf_source_keypackage: true, v3_proof_valid: true, has_v2_data: false, v2_proof_valid: false, evaluated_at_join: true, evaluated_on_reopen: true, reinit_present: true },
    { group_requires_v3_only: true, creator_initial_leaf_source_keypackage: true, v3_proof_valid: true, has_v2_data: true, v2_proof_valid: true, evaluated_at_join: true, evaluated_on_reopen: true, reinit_present: true },
    { group_requires_v3_only: true, creator_initial_leaf_source_keypackage: true, v3_proof_valid: true, has_v2_data: true, v2_proof_valid: false, evaluated_at_join: true, evaluated_on_reopen: true, reinit_present: true },
    { group_requires_v3_only: true, creator_initial_leaf_source_keypackage: true, v3_proof_valid: false, has_v2_data: false, v2_proof_valid: false, evaluated_at_join: true, evaluated_on_reopen: true, reinit_present: true },
    { group_requires_v3_only: false, creator_initial_leaf_source_keypackage: true, v3_proof_valid: true, has_v2_data: false, v2_proof_valid: false, evaluated_at_join: true, evaluated_on_reopen: true, reinit_present: true },
    { group_requires_v3_only: true, creator_initial_leaf_source_keypackage: false, v3_proof_valid: true, has_v2_data: false, v2_proof_valid: false, evaluated_at_join: true, evaluated_on_reopen: true, reinit_present: true }
  )

  pure val V1Choices: List[V1MigrationInput] = List(
    { is_v1_only_keypackage_or_leafnode: true, has_v2_proof: false, v1_extension_present: true, group_requires_v2: false, requires_f2f1: false, emits_f2f1: false, is_future_migration: false, migration_weakens_v2_proof: false, migration_some_member_leaves_v1_only: false },
    { is_v1_only_keypackage_or_leafnode: false, has_v2_proof: true, v1_extension_present: false, group_requires_v2: true, requires_f2f1: false, emits_f2f1: false, is_future_migration: false, migration_weakens_v2_proof: false, migration_some_member_leaves_v1_only: false },
    { is_v1_only_keypackage_or_leafnode: true, has_v2_proof: false, v1_extension_present: true, group_requires_v2: true, requires_f2f1: false, emits_f2f1: false, is_future_migration: false, migration_weakens_v2_proof: false, migration_some_member_leaves_v1_only: false },
    { is_v1_only_keypackage_or_leafnode: false, has_v2_proof: true, v1_extension_present: false, group_requires_v2: true, requires_f2f1: true, emits_f2f1: false, is_future_migration: false, migration_weakens_v2_proof: false, migration_some_member_leaves_v1_only: false },
    { is_v1_only_keypackage_or_leafnode: false, has_v2_proof: true, v1_extension_present: false, group_requires_v2: true, requires_f2f1: false, emits_f2f1: true, is_future_migration: false, migration_weakens_v2_proof: false, migration_some_member_leaves_v1_only: false },
    { is_v1_only_keypackage_or_leafnode: false, has_v2_proof: true, v1_extension_present: false, group_requires_v2: false, requires_f2f1: true, emits_f2f1: false, is_future_migration: false, migration_weakens_v2_proof: false, migration_some_member_leaves_v1_only: false },
    { is_v1_only_keypackage_or_leafnode: false, has_v2_proof: true, v1_extension_present: false, group_requires_v2: false, requires_f2f1: false, emits_f2f1: false, is_future_migration: false, migration_weakens_v2_proof: false, migration_some_member_leaves_v1_only: false },
    { is_v1_only_keypackage_or_leafnode: false, has_v2_proof: true, v1_extension_present: false, group_requires_v2: true, requires_f2f1: false, emits_f2f1: false, is_future_migration: false, migration_weakens_v2_proof: false, migration_some_member_leaves_v1_only: false },
    { is_v1_only_keypackage_or_leafnode: false, has_v2_proof: true, v1_extension_present: false, group_requires_v2: true, requires_f2f1: false, emits_f2f1: false, is_future_migration: true, migration_weakens_v2_proof: true, migration_some_member_leaves_v1_only: false },
    { is_v1_only_keypackage_or_leafnode: false, has_v2_proof: true, v1_extension_present: false, group_requires_v2: true, requires_f2f1: false, emits_f2f1: false, is_future_migration: true, migration_weakens_v2_proof: false, migration_some_member_leaves_v1_only: true },
    { is_v1_only_keypackage_or_leafnode: false, has_v2_proof: true, v1_extension_present: false, group_requires_v2: true, requires_f2f1: false, emits_f2f1: false, is_future_migration: true, migration_weakens_v2_proof: false, migration_some_member_leaves_v1_only: false },
    { is_v1_only_keypackage_or_leafnode: false, has_v2_proof: true, v1_extension_present: false, group_requires_v2: true, requires_f2f1: false, emits_f2f1: false, is_future_migration: false, migration_weakens_v2_proof: true, migration_some_member_leaves_v1_only: true }
  )

  action init = all {
    s' = {
      origin_events: List(),
      binding_events: List(),
      keypackage_events: List(),
      inference_events: List(),
      leafcheck_events: List(),
      groupcontext_events: List(),
      replacement_events: List(),
      outer_events: List(),
      placement_v3_events: List(),
      creator_events: List(),
      v1_events: List()
    }
  }

  action attemptOrigin(x: OriginInput): bool = {
    val ev: OriginEvent = {
      input: x,
      producer_origin_valid: producerOriginValidRule(x),
      receiver_rejects_placement: receiverRejectsPlacementRule(x),
      appdataupdate_forbidden: appDataUpdateForbiddenRule(x),
      welcome_groupinfo_rejected: welcomeGroupInfoRejectedRule(x)
    }
    all { s' = s.with("origin_events", s.origin_events.append(ev)) }
  }

  action attemptBinding(x: BindingInput): bool = {
    val ev: BindingEvent = {
      input: x,
      proof_binding_valid: proofBindingValidRule(x),
      proof_reuse_permitted: proofReusePermittedRule(x),
      concurrent_independent_reuse_permitted: concurrentIndependentReuseRule(x)
    }
    all { s' = s.with("binding_events", s.binding_events.append(ev)) }
  }

  action attemptKeyPackage(x: KeyPackageInput): bool = {
    val ev: KeyPackageEvent = {
      input: x,
      keypackage_compliant: keyPackageComplianceRule(x)
    }
    all { s' = s.with("keypackage_events", s.keypackage_events.append(ev)) }
  }

  action attemptInference(x: InferenceInput): bool = {
    val ev: InferenceEvent = {
      input: x,
      treated_as_keypackage: treatedAsKeypackageRule(x)
    }
    all { s' = s.with("inference_events", s.inference_events.append(ev)) }
  }

  action attemptLeafCheck(x: LeafCheckInput): bool = {
    val ev: LeafCheckEvent = {
      input: x,
      leaf_checked: leafCheckedRule(x),
      leaf_checks_pass: leafChecksPassRule(x),
      enclosing_object_rejected: enclosingObjectRejectedRule(x)
    }
    all { s' = s.with("leafcheck_events", s.leafcheck_events.append(ev)) }
  }

  action attemptGroupContext(x: GroupContextReqInput): bool = {
    val ev: GroupContextReqEvent = {
      input: x,
      context_requirement_compliant: contextRequirementCompliantRule(x),
      replacement_advertise_without_data_permitted:
        replacementAdvertiseWithoutDataPermittedRule(x)
    }
    all { s' = s.with("groupcontext_events", s.groupcontext_events.append(ev)) }
  }

  action attemptReplacement(x: ReplacementInput): bool = {
    val ev: ReplacementEvent = {
      input: x,
      replacement_identity_ok: replacementIdentityOkRule(x),
      replacement_proof_ok: replacementProofOkRule(x),
      leaf_data_removal_forbidden: leafDataRemovalForbiddenRule(x),
      groupcontext_drop_allowed: groupcontextDropAllowedRule(x)
    }
    all { s' = s.with("replacement_events", s.replacement_events.append(ev)) }
  }

  action attemptOuterEntry(x: OuterEntryInput): bool = {
    val ev: OuterEntryEvent = {
      input: x,
      candidate_excluded_from_selection: candidateExcludedRule(x),
      outer_entry_rejected_invalid_encoding: outerEntryRejectedRule(x),
      outer_entry_treated_opaque: outerEntryOpaqueRule(x),
      outer_placement_add_accepted: outerPlacementAddAcceptedRule(x),
      moved_proof_add_rejected: movedProofAddRejectedRule(x)
    }
    all { s' = s.with("outer_events", s.outer_events.append(ev)) }
  }

  action attemptPlacementV3(x: PlacementV3Input): bool = {
    val rejected = placementV3RejectedRule(x)
    val ev: PlacementV3Event = {
      input: x,
      placement_rejected: rejected,
      placement_accepted: not(rejected)
    }
    all { s' = s.with("placement_v3_events", s.placement_v3_events.append(ev)) }
  }

  action attemptCreatorLeaf(x: CreatorLeafInput): bool = {
    val accepted = creatorLeafAcceptedRule(x)
    val ev: CreatorLeafEvent = {
      input: x,
      accepted_at_join: accepted,
      accepted_on_reopen: accepted,
      accepted_after_reinit: accepted
    }
    all { s' = s.with("creator_events", s.creator_events.append(ev)) }
  }

  action attemptV1Migration(x: V1MigrationInput): bool = {
    val ev: V1MigrationEvent = {
      input: x,
      accepted_as_v2_proof_substitute: acceptedAsV2ProofSubstituteRule(x),
      v1_only_object_rejected: v1OnlyObjectRejectedRule(x),
      v2_client_f2f1_compliant: v2ClientF2f1CompliantRule(x),
      legacy_group_outside_profile: legacyGroupOutsideProfileRule(x),
      future_migration_valid: futureMigrationValidRule(x)
    }
    all { s' = s.with("v1_events", s.v1_events.append(ev)) }
  }

  action randomOrigin = {
    nondet i = 0.to(OriginChoices.length() - 1).oneOf()
    all { attemptOrigin(OriginChoices.nth(i)) }
  }
  action randomBinding = {
    nondet i = 0.to(BindingChoices.length() - 1).oneOf()
    all { attemptBinding(BindingChoices.nth(i)) }
  }
  action randomKeyPackage = {
    nondet i = 0.to(KeyPackageChoices.length() - 1).oneOf()
    all { attemptKeyPackage(KeyPackageChoices.nth(i)) }
  }
  action randomInference = {
    nondet i = 0.to(InferenceChoices.length() - 1).oneOf()
    all { attemptInference(InferenceChoices.nth(i)) }
  }
  action randomLeafCheck = {
    nondet i = 0.to(LeafCheckChoices.length() - 1).oneOf()
    all { attemptLeafCheck(LeafCheckChoices.nth(i)) }
  }
  action randomGroupContext = {
    nondet i = 0.to(GroupContextChoices.length() - 1).oneOf()
    all { attemptGroupContext(GroupContextChoices.nth(i)) }
  }
  action randomReplacement = {
    nondet i = 0.to(ReplacementChoices.length() - 1).oneOf()
    all { attemptReplacement(ReplacementChoices.nth(i)) }
  }
  action randomOuterEntry = {
    nondet i = 0.to(OuterEntryChoices.length() - 1).oneOf()
    all { attemptOuterEntry(OuterEntryChoices.nth(i)) }
  }
  action randomPlacementV3 = {
    nondet i = 0.to(PlacementV3Choices.length() - 1).oneOf()
    all { attemptPlacementV3(PlacementV3Choices.nth(i)) }
  }
  action randomCreatorLeaf = {
    nondet i = 0.to(CreatorChoices.length() - 1).oneOf()
    all { attemptCreatorLeaf(CreatorChoices.nth(i)) }
  }
  action randomV1Migration = {
    nondet i = 0.to(V1Choices.length() - 1).oneOf()
    all { attemptV1Migration(V1Choices.nth(i)) }
  }

  action step = any {
    randomOrigin, randomBinding, randomKeyPackage, randomInference,
    randomLeafCheck, randomGroupContext, randomReplacement, randomOuterEntry,
    randomPlacementV3, randomCreatorLeaf, randomV1Migration
  }
}
