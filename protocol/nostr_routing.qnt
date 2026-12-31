// Nostr routing component: nostr_group_id randomness and derivation ban, update
// shapes, routing rotation publish/retention, address model, relay-byte
// normalization, authorization, removal and ReInit rules.
// Upstream: spec-source/app-components/nostr-routing-v1.md L27-131.
module nostr_routing {
  import types.* from "./types"

  type RouteRandomInput = {
    source_kind: str,
    generated_from_csprng: bool,
    derived_from_account_id: bool,
    derived_from_member_id: bool,
    derived_from_public_key: bool,
    derived_from_mls_group_id: bool,
    derived_from_keypackage_id: bool,
    derived_from_message_id: bool,
    derived_from_relay_url: bool
  }
  type RouteRandomEvent = {
    input: RouteRandomInput,
    route_id_compliant: bool,
    route_id_derived_from_forbidden_input: bool
  }

  type RouteUpdateInput = {
    changes_relays: bool,
    changes_nostr_group_id: bool,
    update_otherwise_valid: bool
  }
  type RouteUpdateEvent = {
    input: RouteUpdateInput,
    update_permitted: bool
  }

  type RotationPublishInput = {
    carries_routing_change: bool,
    published_to_prior_epoch_delivery_address: bool,
    published_only_to_new_address: bool
  }
  type RotationPublishEvent = {
    input: RotationPublishInput,
    rotation_publish_compliant: bool
  }

  type RetainedAddressInput = {
    any_epoch_used_prior_address: bool,
    commit_window_has_epoch_on_prior_address: bool,
    app_payload_window_has_epoch_on_prior_address: bool
  }
  type RetainedAddressEvent = {
    input: RetainedAddressInput,
    prior_address_window_active: bool,
    must_continue_accept_fetch_prior_address: bool,
    must_map_multiple_routing_ids_to_same_group: bool
  }

  type AddressModelInput = {
    component_version: str,
    distinct_routing_addresses_over_lifetime: int,
    current_routing_id_count_claimed: int
  }
  type AddressModelEvent = {
    input: AddressModelInput,
    multiple_addresses_over_lifetime_permitted: bool,
    v1_state_valid: bool,
    future_multiple_concurrent_ids_permitted: bool
  }

  type NormalizationInput = {
    role: str,
    proposes_group_state_update: bool,
    normalizes_before_proposing: bool,
    applies_signed_group_state: bool,
    rewrites_relay_url_bytes_on_apply: bool
  }
  type NormalizationEvent = {
    input: NormalizationInput,
    producer_normalized_before_proposing: bool,
    rewrote_relay_url_bytes_on_apply: bool
  }

  type RouteAuthInput = {
    operation: str,
    sender_is_active_admin: bool,
    committer_is_active_admin: bool
  }
  type RouteAuthEvent = {
    input: RouteAuthInput,
    proposal_authorized: bool,
    update_commit_authorized: bool,
    removal_commit_authorized: bool
  }

  type RouteRemovalInput = {
    group_routes_over_nostr: bool,
    group_lists_component_required: bool,
    removal_commit_otherwise_authorized_valid: bool
  }
  type RouteRemovalEvent = {
    input: RouteRemovalInput,
    removal_permitted: bool
  }

  type ReinitInput = {
    is_reinit_commit: bool,
    extensions_retain_0x8004: bool,
    nostr_group_id_32_bytes: bool,
    nostr_group_id_generated_random: bool,
    nostr_group_id_reuses_g_old: bool,
    relays_carried_forward: bool,
    active_admin_updates_relays: bool,
    g_old_transitioned_to_reinitialized: bool,
    client_stops_publishing_ordinary_traffic_to_g_old: bool,
    client_routes_successor_using_g_new: bool
  }
  type ReinitEvent = {
    input: ReinitInput,
    reinit_id_compliant: bool,
    relays_carried_forward_or_admin_updated: bool,
    post_reinit_traffic_compliant: bool
  }

  type NostrRoutingState = {
    route_random_events: List[RouteRandomEvent],
    route_update_events: List[RouteUpdateEvent],
    rotation_publish_events: List[RotationPublishEvent],
    retained_address_events: List[RetainedAddressEvent],
    address_model_events: List[AddressModelEvent],
    normalization_events: List[NormalizationEvent],
    auth_events: List[RouteAuthEvent],
    removal_events: List[RouteRemovalEvent],
    reinit_events: List[ReinitEvent]
  }

  var s: NostrRoutingState

  // ---- model decision helpers (properties do not call these) ----

  pure def routeIdAnyForbiddenDerivationRule(x: RouteRandomInput): bool =
    x.derived_from_account_id or x.derived_from_member_id or
      x.derived_from_public_key or x.derived_from_mls_group_id or
      x.derived_from_keypackage_id or x.derived_from_message_id or
      x.derived_from_relay_url
  pure def routeIdCompliantRule(x: RouteRandomInput): bool =
    x.generated_from_csprng and not(routeIdAnyForbiddenDerivationRule(x))
  pure def routeIdDerivedRule(x: RouteRandomInput): bool =
    routeIdAnyForbiddenDerivationRule(x)

  pure def routeUpdatePermittedRule(x: RouteUpdateInput): bool =
    x.update_otherwise_valid and (x.changes_relays or x.changes_nostr_group_id)

  pure def routeRotationPublishCompliantRule(x: RotationPublishInput): bool =
    not(x.carries_routing_change) or x.published_to_prior_epoch_delivery_address

  pure def priorAddressWindowActiveRule(x: RetainedAddressInput): bool =
    x.any_epoch_used_prior_address and
      (x.commit_window_has_epoch_on_prior_address or
        x.app_payload_window_has_epoch_on_prior_address)
  pure def mustContinueAcceptFetchPriorAddressRule(x: RetainedAddressInput): bool =
    priorAddressWindowActiveRule(x)
  pure def mustMapMultipleRoutingIdsRule(x: RetainedAddressInput): bool =
    priorAddressWindowActiveRule(x)

  pure def multipleAddressesAllowedRule(x: AddressModelInput): bool = true
  pure def v1StateValidRule(x: AddressModelInput): bool =
    if (x.component_version == "v1") x.current_routing_id_count_claimed == 1
    else true
  pure def futureMultipleIdsAllowedRule(x: AddressModelInput): bool =
    x.component_version == "future"

  pure def producerNormalizedBeforeProposingRule(x: NormalizationInput): bool =
    x.normalizes_before_proposing
  pure def rewroteRelayBytesOnApplyRule(x: NormalizationInput): bool = false

  pure def routeProposalAuthorizedRule(x: RouteAuthInput): bool =
    x.operation == "proposal" and x.sender_is_active_admin
  pure def routeUpdateCommitAuthorizedRule(x: RouteAuthInput): bool =
    x.operation == "commit_update" and x.committer_is_active_admin
  pure def routeRemovalCommitAuthorizedRule(x: RouteAuthInput): bool =
    x.operation == "commit_removal" and x.committer_is_active_admin

  pure def routeComponentRemovalPermittedRule(x: RouteRemovalInput): bool =
    x.removal_commit_otherwise_authorized_valid and not(x.group_routes_over_nostr)

  pure def reinitIdCompliantRule(x: ReinitInput): bool =
    x.extensions_retain_0x8004 and x.nostr_group_id_32_bytes and
      x.nostr_group_id_generated_random and not(x.nostr_group_id_reuses_g_old)
  pure def relaysCarriedForwardOrAdminUpdatedRule(x: ReinitInput): bool =
    x.relays_carried_forward or x.active_admin_updates_relays
  pure def postReinitTrafficCompliantRule(x: ReinitInput): bool =
    not(x.g_old_transitioned_to_reinitialized) or
      (x.client_stops_publishing_ordinary_traffic_to_g_old and
        x.client_routes_successor_using_g_new)

  // ---- finite choice templates ----

  pure val RouteRandomChoices: List[RouteRandomInput] = List(
    { source_kind: "group_creation", generated_from_csprng: true, derived_from_account_id: false, derived_from_member_id: false, derived_from_public_key: false, derived_from_mls_group_id: false, derived_from_keypackage_id: false, derived_from_message_id: false, derived_from_relay_url: false },
    { source_kind: "group_creation", generated_from_csprng: false, derived_from_account_id: false, derived_from_member_id: false, derived_from_public_key: false, derived_from_mls_group_id: false, derived_from_keypackage_id: false, derived_from_message_id: false, derived_from_relay_url: false },
    { source_kind: "routing_rotation", generated_from_csprng: true, derived_from_account_id: false, derived_from_member_id: false, derived_from_public_key: false, derived_from_mls_group_id: false, derived_from_keypackage_id: false, derived_from_message_id: false, derived_from_relay_url: false },
    { source_kind: "group_creation", generated_from_csprng: true, derived_from_account_id: true, derived_from_member_id: false, derived_from_public_key: false, derived_from_mls_group_id: false, derived_from_keypackage_id: false, derived_from_message_id: false, derived_from_relay_url: false },
    { source_kind: "group_creation", generated_from_csprng: true, derived_from_account_id: false, derived_from_member_id: true, derived_from_public_key: false, derived_from_mls_group_id: false, derived_from_keypackage_id: false, derived_from_message_id: false, derived_from_relay_url: false },
    { source_kind: "routing_rotation", generated_from_csprng: true, derived_from_account_id: false, derived_from_member_id: false, derived_from_public_key: true, derived_from_mls_group_id: false, derived_from_keypackage_id: false, derived_from_message_id: false, derived_from_relay_url: false },
    { source_kind: "routing_rotation", generated_from_csprng: true, derived_from_account_id: false, derived_from_member_id: false, derived_from_public_key: false, derived_from_mls_group_id: true, derived_from_keypackage_id: false, derived_from_message_id: false, derived_from_relay_url: false },
    { source_kind: "group_creation", generated_from_csprng: true, derived_from_account_id: false, derived_from_member_id: false, derived_from_public_key: false, derived_from_mls_group_id: false, derived_from_keypackage_id: true, derived_from_message_id: false, derived_from_relay_url: false },
    { source_kind: "routing_rotation", generated_from_csprng: true, derived_from_account_id: false, derived_from_member_id: false, derived_from_public_key: false, derived_from_mls_group_id: false, derived_from_keypackage_id: false, derived_from_message_id: true, derived_from_relay_url: false },
    { source_kind: "routing_rotation", generated_from_csprng: true, derived_from_account_id: false, derived_from_member_id: false, derived_from_public_key: false, derived_from_mls_group_id: false, derived_from_keypackage_id: false, derived_from_message_id: false, derived_from_relay_url: true }
  )

  pure val RouteUpdateChoices: List[RouteUpdateInput] = List(
    { changes_relays: true, changes_nostr_group_id: false, update_otherwise_valid: true },
    { changes_relays: false, changes_nostr_group_id: true, update_otherwise_valid: true },
    { changes_relays: true, changes_nostr_group_id: true, update_otherwise_valid: true },
    { changes_relays: true, changes_nostr_group_id: false, update_otherwise_valid: false },
    { changes_relays: false, changes_nostr_group_id: true, update_otherwise_valid: false },
    { changes_relays: true, changes_nostr_group_id: true, update_otherwise_valid: false }
  )

  pure val RotationPublishChoices: List[RotationPublishInput] = List(
    { carries_routing_change: true, published_to_prior_epoch_delivery_address: true, published_only_to_new_address: false },
    { carries_routing_change: true, published_to_prior_epoch_delivery_address: false, published_only_to_new_address: true },
    { carries_routing_change: false, published_to_prior_epoch_delivery_address: false, published_only_to_new_address: false },
    { carries_routing_change: true, published_to_prior_epoch_delivery_address: false, published_only_to_new_address: false },
    { carries_routing_change: false, published_to_prior_epoch_delivery_address: true, published_only_to_new_address: false }
  )

  pure val RetainedAddressChoices: List[RetainedAddressInput] = List(
    { any_epoch_used_prior_address: true, commit_window_has_epoch_on_prior_address: true, app_payload_window_has_epoch_on_prior_address: false },
    { any_epoch_used_prior_address: true, commit_window_has_epoch_on_prior_address: false, app_payload_window_has_epoch_on_prior_address: true },
    { any_epoch_used_prior_address: true, commit_window_has_epoch_on_prior_address: true, app_payload_window_has_epoch_on_prior_address: true },
    { any_epoch_used_prior_address: true, commit_window_has_epoch_on_prior_address: false, app_payload_window_has_epoch_on_prior_address: false },
    { any_epoch_used_prior_address: false, commit_window_has_epoch_on_prior_address: true, app_payload_window_has_epoch_on_prior_address: true },
    { any_epoch_used_prior_address: false, commit_window_has_epoch_on_prior_address: false, app_payload_window_has_epoch_on_prior_address: false }
  )

  pure val AddressModelChoices: List[AddressModelInput] = List(
    { component_version: "v1", distinct_routing_addresses_over_lifetime: 2, current_routing_id_count_claimed: 1 },
    { component_version: "v1", distinct_routing_addresses_over_lifetime: 2, current_routing_id_count_claimed: 2 },
    { component_version: "future", distinct_routing_addresses_over_lifetime: 3, current_routing_id_count_claimed: 2 },
    { component_version: "future", distinct_routing_addresses_over_lifetime: 2, current_routing_id_count_claimed: 1 },
    { component_version: "v1", distinct_routing_addresses_over_lifetime: 1, current_routing_id_count_claimed: 0 },
    { component_version: "future", distinct_routing_addresses_over_lifetime: 3, current_routing_id_count_claimed: 3 }
  )

  pure val NormalizationChoices: List[NormalizationInput] = List(
    { role: "producer", proposes_group_state_update: true, normalizes_before_proposing: true, applies_signed_group_state: false, rewrites_relay_url_bytes_on_apply: false },
    { role: "producer", proposes_group_state_update: false, normalizes_before_proposing: false, applies_signed_group_state: false, rewrites_relay_url_bytes_on_apply: false },
    { role: "client", proposes_group_state_update: false, normalizes_before_proposing: false, applies_signed_group_state: true, rewrites_relay_url_bytes_on_apply: true },
    { role: "client", proposes_group_state_update: false, normalizes_before_proposing: false, applies_signed_group_state: true, rewrites_relay_url_bytes_on_apply: false }
  )

  pure val RouteAuthChoices: List[RouteAuthInput] = List(
    { operation: "proposal", sender_is_active_admin: true, committer_is_active_admin: false },
    { operation: "proposal", sender_is_active_admin: false, committer_is_active_admin: true },
    { operation: "commit_update", sender_is_active_admin: false, committer_is_active_admin: true },
    { operation: "commit_update", sender_is_active_admin: true, committer_is_active_admin: false },
    { operation: "commit_removal", sender_is_active_admin: false, committer_is_active_admin: true },
    { operation: "commit_removal", sender_is_active_admin: true, committer_is_active_admin: false }
  )

  pure val RouteRemovalChoices: List[RouteRemovalInput] = List(
    { group_routes_over_nostr: true, group_lists_component_required: true, removal_commit_otherwise_authorized_valid: true },
    { group_routes_over_nostr: true, group_lists_component_required: false, removal_commit_otherwise_authorized_valid: true },
    { group_routes_over_nostr: false, group_lists_component_required: false, removal_commit_otherwise_authorized_valid: true },
    { group_routes_over_nostr: false, group_lists_component_required: false, removal_commit_otherwise_authorized_valid: false },
    { group_routes_over_nostr: true, group_lists_component_required: true, removal_commit_otherwise_authorized_valid: false }
  )

  pure val ReinitChoices: List[ReinitInput] = List(
    { is_reinit_commit: true, extensions_retain_0x8004: true, nostr_group_id_32_bytes: true, nostr_group_id_generated_random: true, nostr_group_id_reuses_g_old: false, relays_carried_forward: true, active_admin_updates_relays: false, g_old_transitioned_to_reinitialized: true, client_stops_publishing_ordinary_traffic_to_g_old: true, client_routes_successor_using_g_new: true },
    { is_reinit_commit: true, extensions_retain_0x8004: true, nostr_group_id_32_bytes: true, nostr_group_id_generated_random: true, nostr_group_id_reuses_g_old: false, relays_carried_forward: false, active_admin_updates_relays: true, g_old_transitioned_to_reinitialized: true, client_stops_publishing_ordinary_traffic_to_g_old: true, client_routes_successor_using_g_new: true },
    { is_reinit_commit: true, extensions_retain_0x8004: true, nostr_group_id_32_bytes: true, nostr_group_id_generated_random: true, nostr_group_id_reuses_g_old: true, relays_carried_forward: true, active_admin_updates_relays: false, g_old_transitioned_to_reinitialized: false, client_stops_publishing_ordinary_traffic_to_g_old: false, client_routes_successor_using_g_new: false },
    { is_reinit_commit: true, extensions_retain_0x8004: false, nostr_group_id_32_bytes: true, nostr_group_id_generated_random: true, nostr_group_id_reuses_g_old: false, relays_carried_forward: true, active_admin_updates_relays: false, g_old_transitioned_to_reinitialized: false, client_stops_publishing_ordinary_traffic_to_g_old: false, client_routes_successor_using_g_new: false },
    { is_reinit_commit: true, extensions_retain_0x8004: true, nostr_group_id_32_bytes: true, nostr_group_id_generated_random: false, nostr_group_id_reuses_g_old: false, relays_carried_forward: true, active_admin_updates_relays: false, g_old_transitioned_to_reinitialized: false, client_stops_publishing_ordinary_traffic_to_g_old: false, client_routes_successor_using_g_new: false },
    { is_reinit_commit: false, extensions_retain_0x8004: false, nostr_group_id_32_bytes: false, nostr_group_id_generated_random: false, nostr_group_id_reuses_g_old: false, relays_carried_forward: false, active_admin_updates_relays: false, g_old_transitioned_to_reinitialized: false, client_stops_publishing_ordinary_traffic_to_g_old: false, client_routes_successor_using_g_new: false }
  )

  action init = all {
    s' = {
      route_random_events: List(), route_update_events: List(),
      rotation_publish_events: List(), retained_address_events: List(),
      address_model_events: List(), normalization_events: List(),
      auth_events: List(), removal_events: List(), reinit_events: List()
    }
  }

  action attemptRouteRandom(x: RouteRandomInput): bool = {
    val ev: RouteRandomEvent = {
      input: x,
      route_id_compliant: routeIdCompliantRule(x),
      route_id_derived_from_forbidden_input: routeIdDerivedRule(x)
    }
    all { s' = s.with("route_random_events", s.route_random_events.append(ev)) }
  }

  action attemptRouteUpdate(x: RouteUpdateInput): bool = {
    val ev: RouteUpdateEvent = {
      input: x,
      update_permitted: routeUpdatePermittedRule(x)
    }
    all { s' = s.with("route_update_events", s.route_update_events.append(ev)) }
  }

  action attemptRotationPublish(x: RotationPublishInput): bool = {
    val ev: RotationPublishEvent = {
      input: x,
      rotation_publish_compliant: routeRotationPublishCompliantRule(x)
    }
    all { s' = s.with("rotation_publish_events", s.rotation_publish_events.append(ev)) }
  }

  action attemptRetainedAddress(x: RetainedAddressInput): bool = {
    val ev: RetainedAddressEvent = {
      input: x,
      prior_address_window_active: priorAddressWindowActiveRule(x),
      must_continue_accept_fetch_prior_address: mustContinueAcceptFetchPriorAddressRule(x),
      must_map_multiple_routing_ids_to_same_group: mustMapMultipleRoutingIdsRule(x)
    }
    all { s' = s.with("retained_address_events", s.retained_address_events.append(ev)) }
  }

  action attemptAddressModel(x: AddressModelInput): bool = {
    val ev: AddressModelEvent = {
      input: x,
      multiple_addresses_over_lifetime_permitted: multipleAddressesAllowedRule(x),
      v1_state_valid: v1StateValidRule(x),
      future_multiple_concurrent_ids_permitted: futureMultipleIdsAllowedRule(x)
    }
    all { s' = s.with("address_model_events", s.address_model_events.append(ev)) }
  }

  action attemptNormalization(x: NormalizationInput): bool = {
    val ev: NormalizationEvent = {
      input: x,
      producer_normalized_before_proposing: producerNormalizedBeforeProposingRule(x),
      rewrote_relay_url_bytes_on_apply: rewroteRelayBytesOnApplyRule(x)
    }
    all { s' = s.with("normalization_events", s.normalization_events.append(ev)) }
  }

  action attemptRouteAuth(x: RouteAuthInput): bool = {
    val ev: RouteAuthEvent = {
      input: x,
      proposal_authorized: routeProposalAuthorizedRule(x),
      update_commit_authorized: routeUpdateCommitAuthorizedRule(x),
      removal_commit_authorized: routeRemovalCommitAuthorizedRule(x)
    }
    all { s' = s.with("auth_events", s.auth_events.append(ev)) }
  }

  action attemptRouteRemoval(x: RouteRemovalInput): bool = {
    val ev: RouteRemovalEvent = {
      input: x,
      removal_permitted: routeComponentRemovalPermittedRule(x)
    }
    all { s' = s.with("removal_events", s.removal_events.append(ev)) }
  }

  action attemptReinit(x: ReinitInput): bool = {
    val ev: ReinitEvent = {
      input: x,
      reinit_id_compliant: reinitIdCompliantRule(x),
      relays_carried_forward_or_admin_updated: relaysCarriedForwardOrAdminUpdatedRule(x),
      post_reinit_traffic_compliant: postReinitTrafficCompliantRule(x)
    }
    all { s' = s.with("reinit_events", s.reinit_events.append(ev)) }
  }

  action randomRouteRandom = {
    nondet i = 0.to(RouteRandomChoices.length() - 1).oneOf()
    all { attemptRouteRandom(RouteRandomChoices.nth(i)) }
  }
  action randomRouteUpdate = {
    nondet i = 0.to(RouteUpdateChoices.length() - 1).oneOf()
    all { attemptRouteUpdate(RouteUpdateChoices.nth(i)) }
  }
  action randomRotationPublish = {
    nondet i = 0.to(RotationPublishChoices.length() - 1).oneOf()
    all { attemptRotationPublish(RotationPublishChoices.nth(i)) }
  }
  action randomRetainedAddress = {
    nondet i = 0.to(RetainedAddressChoices.length() - 1).oneOf()
    all { attemptRetainedAddress(RetainedAddressChoices.nth(i)) }
  }
  action randomAddressModel = {
    nondet i = 0.to(AddressModelChoices.length() - 1).oneOf()
    all { attemptAddressModel(AddressModelChoices.nth(i)) }
  }
  action randomNormalization = {
    nondet i = 0.to(NormalizationChoices.length() - 1).oneOf()
    all { attemptNormalization(NormalizationChoices.nth(i)) }
  }
  action randomRouteAuth = {
    nondet i = 0.to(RouteAuthChoices.length() - 1).oneOf()
    all { attemptRouteAuth(RouteAuthChoices.nth(i)) }
  }
  action randomRouteRemoval = {
    nondet i = 0.to(RouteRemovalChoices.length() - 1).oneOf()
    all { attemptRouteRemoval(RouteRemovalChoices.nth(i)) }
  }
  action randomReinit = {
    nondet i = 0.to(ReinitChoices.length() - 1).oneOf()
    all { attemptReinit(ReinitChoices.nth(i)) }
  }

  action step = any {
    randomRouteRandom, randomRouteUpdate, randomRotationPublish,
    randomRetainedAddress, randomAddressModel, randomNormalization,
    randomRouteAuth, randomRouteRemoval, randomReinit
  }
}
