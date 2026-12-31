// Nostr-routing-v1 properties over the recorded event-template slice.
// Each predicate is an independent restatement of the cited
// app-components/nostr-routing-v1.md clauses; it does not call the model's
// decision helpers.
module nostr_routing_properties {
  import types.* from "../protocol/types"
  import nostr_routing.* from "../protocol/nostr_routing"

  // P-ROUTE-RANDOM-01. nostr-routing-v1.md L27-L28/1: every nostr_group_id
  // value, at group creation and in any routing rotation replacement, MUST be
  // generated from cryptographically secure randomness; L28-L29/2: it MUST NOT
  // be derived from any account id, member id, public key, MLS group id,
  // KeyPackage id, message id or relay URL.
  val P_ROUTE_RANDOM_01 = s.route_random_events.indices().forall(i => {
    val e = s.route_random_events[i]
    val x = e.input
    val anyDerived = x.derived_from_account_id or x.derived_from_member_id or
      x.derived_from_public_key or x.derived_from_mls_group_id or
      x.derived_from_keypackage_id or x.derived_from_message_id or
      x.derived_from_relay_url
    val compliantRule = x.generated_from_csprng and not(anyDerived)
    and {
      e.route_id_compliant == compliantRule,
      e.route_id_derived_from_forbidden_input == anyDerived,
      compliantRule implies e.route_id_compliant,
      not(compliantRule) implies not(e.route_id_compliant),
      not(anyDerived) implies not(e.route_id_derived_from_forbidden_input),
      x.derived_from_account_id implies e.route_id_derived_from_forbidden_input,
      x.derived_from_member_id implies e.route_id_derived_from_forbidden_input,
      x.derived_from_public_key implies e.route_id_derived_from_forbidden_input,
      x.derived_from_mls_group_id implies e.route_id_derived_from_forbidden_input,
      x.derived_from_keypackage_id implies e.route_id_derived_from_forbidden_input,
      x.derived_from_message_id implies e.route_id_derived_from_forbidden_input,
      x.derived_from_relay_url implies e.route_id_derived_from_forbidden_input,
      (x.source_kind == "group_creation") implies
        (e.route_id_compliant == compliantRule),
      (x.source_kind == "routing_rotation") implies
        (e.route_id_compliant == compliantRule)
    }
  })

  val NV_P_ROUTE_RANDOM_01 = s.route_random_events.indices().exists(i => {
    val e = s.route_random_events[i]
    val x = e.input
    val anyDerived = x.derived_from_account_id or x.derived_from_member_id or
      x.derived_from_public_key or x.derived_from_mls_group_id or
      x.derived_from_keypackage_id or x.derived_from_message_id or
      x.derived_from_relay_url
    or {
      (x.source_kind == "group_creation" and x.generated_from_csprng and
        not(anyDerived) and e.route_id_compliant),
      (x.source_kind == "routing_rotation" and x.generated_from_csprng and
        not(anyDerived) and e.route_id_compliant)
    }
  })

  // P-ROUTE-UPDATE-01. nostr-routing-v1.md L45/1: an update MAY change the
  // relay list, nostr_group_id, or both.
  val P_ROUTE_UPDATE_01 = s.route_update_events.indices().forall(i => {
    val e = s.route_update_events[i]
    val x = e.input
    val permittedRule = x.update_otherwise_valid and
      (x.changes_relays or x.changes_nostr_group_id)
    and {
      e.update_permitted == permittedRule,
      (x.changes_relays and not(x.changes_nostr_group_id) and
        x.update_otherwise_valid) implies e.update_permitted,
      (not(x.changes_relays) and x.changes_nostr_group_id and
        x.update_otherwise_valid) implies e.update_permitted,
      (x.changes_relays and x.changes_nostr_group_id and
        x.update_otherwise_valid) implies e.update_permitted,
      not(x.update_otherwise_valid) implies not(e.update_permitted)
    }
  })

  val NV_P_ROUTE_UPDATE_01 = s.route_update_events.indices().exists(i => {
    val e = s.route_update_events[i]
    val x = e.input
    x.update_otherwise_valid and not(x.changes_relays) and
      x.changes_nostr_group_id and e.update_permitted
  })

  // P-ROUTE-ROTATION-PUBLISH-01. nostr-routing-v1.md L50-L51/1: the commit
  // that carries a routing change MUST be published to the delivery address of
  // the prior epoch's routing state.
  val P_ROUTE_ROTATION_PUBLISH_01 = s.rotation_publish_events.indices().forall(i => {
    val e = s.rotation_publish_events[i]
    val x = e.input
    val compliantRule = not(x.carries_routing_change) or
      x.published_to_prior_epoch_delivery_address
    and {
      e.rotation_publish_compliant == compliantRule,
      (x.carries_routing_change and
        x.published_to_prior_epoch_delivery_address) implies e.rotation_publish_compliant,
      (x.carries_routing_change and
        not(x.published_to_prior_epoch_delivery_address)) implies
        not(e.rotation_publish_compliant),
      (x.carries_routing_change and x.published_only_to_new_address and
        not(x.published_to_prior_epoch_delivery_address)) implies
        not(e.rotation_publish_compliant),
      (x.carries_routing_change) implies
        (e.rotation_publish_compliant ==
          x.published_to_prior_epoch_delivery_address)
    }
  })

  val NV_P_ROUTE_ROTATION_PUBLISH_01 = s.rotation_publish_events.indices().exists(i => {
    val e = s.rotation_publish_events[i]
    val x = e.input
    x.carries_routing_change and x.published_to_prior_epoch_delivery_address and
      not(x.published_only_to_new_address) and e.rotation_publish_compliant
  })

  // P-ROUTE-RETAINED-ADDRESS-01. nostr-routing-v1.md L56-L59/2: members MUST
  // continue to accept and fetch traffic at a prior routing address while any
  // epoch that used it remains inside either retained-history window (commit
  // and proposal retained anchor, or application-message app-payload window);
  // L59-L60/3: members MUST be able to map more than one routing id to the same
  // group until no epoch using the prior address remains in either window.
  val P_ROUTE_RETAINED_ADDRESS_01 = s.retained_address_events.indices().forall(i => {
    val e = s.retained_address_events[i]
    val x = e.input
    val activeRule = x.any_epoch_used_prior_address and
      (x.commit_window_has_epoch_on_prior_address or
        x.app_payload_window_has_epoch_on_prior_address)
    and {
      e.prior_address_window_active == activeRule,
      e.must_continue_accept_fetch_prior_address == activeRule,
      e.must_map_multiple_routing_ids_to_same_group == activeRule,
      (x.any_epoch_used_prior_address and
        x.commit_window_has_epoch_on_prior_address) implies activeRule,
      (x.any_epoch_used_prior_address and
        x.app_payload_window_has_epoch_on_prior_address) implies activeRule,
      activeRule implies
        (e.must_continue_accept_fetch_prior_address and
          e.must_map_multiple_routing_ids_to_same_group),
      not(activeRule) implies
        (not(e.must_continue_accept_fetch_prior_address) and
          not(e.must_map_multiple_routing_ids_to_same_group))
    }
  })

  val NV_P_ROUTE_RETAINED_ADDRESS_01 = s.retained_address_events.indices().exists(i => {
    val e = s.retained_address_events[i]
    val x = e.input
    x.any_epoch_used_prior_address and
      not(x.commit_window_has_epoch_on_prior_address) and
      x.app_payload_window_has_epoch_on_prior_address and
      e.prior_address_window_active and
      e.must_continue_accept_fetch_prior_address and
      e.must_map_multiple_routing_ids_to_same_group
  })

  // P-ROUTE-ADDRESS-MODEL-01. nostr-routing-v1.md L66/4: a group MAY be
  // reachable at more than one Nostr routing address over its lifetime;
  // L66-L67/5: v1 state carries exactly one current nostr_group_id, while a
  // future component version MAY carry multiple concurrent routing ids.
  val P_ROUTE_ADDRESS_MODEL_01 = s.address_model_events.indices().forall(i => {
    val e = s.address_model_events[i]
    val x = e.input
    val v1Rule =
      (if (x.component_version == "v1") x.current_routing_id_count_claimed == 1 else true)
    and {
      e.multiple_addresses_over_lifetime_permitted,
      (x.distinct_routing_addresses_over_lifetime >= 2) implies
        e.multiple_addresses_over_lifetime_permitted,
      e.v1_state_valid == v1Rule,
      (x.component_version == "v1" and
        x.current_routing_id_count_claimed != 1) implies not(e.v1_state_valid),
      (x.component_version == "v1" and
        x.current_routing_id_count_claimed == 1) implies e.v1_state_valid,
      (x.component_version == "v1") implies
        (e.v1_state_valid == (x.current_routing_id_count_claimed == 1)),
      (x.component_version == "future") implies e.v1_state_valid,
      e.future_multiple_concurrent_ids_permitted == (x.component_version == "future"),
      (x.component_version == "future") implies
        e.future_multiple_concurrent_ids_permitted,
      (x.component_version != "future") implies
        not(e.future_multiple_concurrent_ids_permitted)
    }
  })

  val NV_P_ROUTE_ADDRESS_MODEL_01 = s.address_model_events.indices().exists(i => {
    val e = s.address_model_events[i]
    val x = e.input
    or {
      (x.component_version == "v1" and x.current_routing_id_count_claimed == 1 and
        x.distinct_routing_addresses_over_lifetime >= 2 and e.v1_state_valid and
        e.multiple_addresses_over_lifetime_permitted),
      (x.component_version == "future" and
        x.current_routing_id_count_claimed == 2 and
        e.future_multiple_concurrent_ids_permitted and
        e.multiple_addresses_over_lifetime_permitted)
    }
  })

  // P-ROUTE-NORMALIZATION-01. nostr-routing-v1.md L100-L101/2.2: producers
  // SHOULD normalize before proposing a group-state update, but a client MUST
  // NOT rewrite relay URL bytes while applying signed group state.
  val P_ROUTE_NORMALIZATION_01 = s.normalization_events.indices().forall(i => {
    val e = s.normalization_events[i]
    val x = e.input
    and {
      e.producer_normalized_before_proposing == x.normalizes_before_proposing,
      (x.role == "producer" and x.proposes_group_state_update) implies
        e.producer_normalized_before_proposing,
      (x.role == "producer" and x.proposes_group_state_update and
        x.normalizes_before_proposing) implies e.producer_normalized_before_proposing,
      (x.role == "client" and x.applies_signed_group_state and
        x.rewrites_relay_url_bytes_on_apply) implies
        not(e.rewrote_relay_url_bytes_on_apply),
      x.applies_signed_group_state implies
        not(e.rewrote_relay_url_bytes_on_apply),
      not(e.rewrote_relay_url_bytes_on_apply)
    }
  })

  val NV_P_ROUTE_NORMALIZATION_01 = s.normalization_events.indices().exists(i => {
    val e = s.normalization_events[i]
    val x = e.input
    or {
      (x.role == "client" and x.applies_signed_group_state and
        x.rewrites_relay_url_bytes_on_apply and
        not(e.rewrote_relay_url_bytes_on_apply)),
      (x.role == "producer" and x.proposes_group_state_update and
        x.normalizes_before_proposing and e.producer_normalized_before_proposing)
    }
  })

  // P-ROUTE-AUTH-01. nostr-routing-v1.md L105/1: only an active admin MAY send
  // a standalone routing update proposal; L107/2: only an active admin MAY
  // commit a routing update, including routing rotations; L115/1: only an
  // active admin MAY commit removal of this component.
  val P_ROUTE_AUTH_01 = s.auth_events.indices().forall(i => {
    val e = s.auth_events[i]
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

  val NV_P_ROUTE_AUTH_01 = s.auth_events.indices().exists(i => {
    val e = s.auth_events[i]
    e.proposal_authorized or e.update_commit_authorized or e.removal_commit_authorized
  })

  // P-ROUTE-REMOVAL-01. nostr-routing-v1.md L117-L118/2: this component MUST
  // NOT be removed while the group is Nostr-routed and lists it as required in
  // GroupContext app_components; L118/3: it MAY be removed only from a group
  // that no longer routes over Nostr.
  val P_ROUTE_REMOVAL_01 = s.removal_events.indices().forall(i => {
    val e = s.removal_events[i]
    val x = e.input
    val permittedRule = x.removal_commit_otherwise_authorized_valid and
      not(x.group_routes_over_nostr)
    and {
      e.removal_permitted == permittedRule,
      (x.group_routes_over_nostr and x.group_lists_component_required) implies
        not(e.removal_permitted),
      x.group_routes_over_nostr implies not(e.removal_permitted),
      not(x.group_routes_over_nostr) implies
        (e.removal_permitted == x.removal_commit_otherwise_authorized_valid),
      (not(x.group_routes_over_nostr) and
        x.removal_commit_otherwise_authorized_valid) implies e.removal_permitted,
      not(x.removal_commit_otherwise_authorized_valid) implies
        not(e.removal_permitted)
    }
  })

  val NV_P_ROUTE_REMOVAL_01 = s.removal_events.indices().exists(i => {
    val e = s.removal_events[i]
    val x = e.input
    or {
      (x.group_routes_over_nostr and x.group_lists_component_required and
        not(e.removal_permitted)),
      (not(x.group_routes_over_nostr) and
        x.removal_commit_otherwise_authorized_valid and e.removal_permitted)
    }
  })

  // P-ROUTE-REINIT-01. nostr-routing-v1.md L126/1: ReInit.extensions MUST
  // retain 0x8004 with a freshly generated random 32-byte nostr_group_id;
  // L126-L127/2: a ReInit MUST NOT reuse G_old's nostr_group_id; L128-L129/3:
  // ReInit.extensions SHOULD carry forward relays from G_old unless an active
  // admin updates them; L130-L131/4: once G_old transitions to Reinitialized,
  // clients MUST stop publishing ordinary traffic to G_old's nostr_group_id and
  // route successor commits and messages using G_new's nostr_group_id.
  val P_ROUTE_REINIT_01 = s.reinit_events.indices().forall(i => {
    val e = s.reinit_events[i]
    val x = e.input
    val idRule = x.extensions_retain_0x8004 and x.nostr_group_id_32_bytes and
      x.nostr_group_id_generated_random and not(x.nostr_group_id_reuses_g_old)
    val relayRule = x.relays_carried_forward or x.active_admin_updates_relays
    val trafficRule = not(x.g_old_transitioned_to_reinitialized) or
      (x.client_stops_publishing_ordinary_traffic_to_g_old and
        x.client_routes_successor_using_g_new)
    and {
      e.reinit_id_compliant == idRule,
      idRule implies e.reinit_id_compliant,
      x.nostr_group_id_reuses_g_old implies not(e.reinit_id_compliant),
      not(x.extensions_retain_0x8004) implies not(e.reinit_id_compliant),
      not(x.nostr_group_id_32_bytes) implies not(e.reinit_id_compliant),
      not(x.nostr_group_id_generated_random) implies not(e.reinit_id_compliant),
      e.relays_carried_forward_or_admin_updated == relayRule,
      x.is_reinit_commit implies e.relays_carried_forward_or_admin_updated,
      e.post_reinit_traffic_compliant == trafficRule,
      x.g_old_transitioned_to_reinitialized implies
        (x.client_stops_publishing_ordinary_traffic_to_g_old and
          x.client_routes_successor_using_g_new),
      x.g_old_transitioned_to_reinitialized implies
        e.post_reinit_traffic_compliant,
      not(x.g_old_transitioned_to_reinitialized) implies
        e.post_reinit_traffic_compliant
    }
  })

  val NV_P_ROUTE_REINIT_01 = s.reinit_events.indices().exists(i => {
    val e = s.reinit_events[i]
    val x = e.input
    or {
      (x.is_reinit_commit and e.reinit_id_compliant and
        e.relays_carried_forward_or_admin_updated and
        e.post_reinit_traffic_compliant),
      (x.is_reinit_commit and x.nostr_group_id_reuses_g_old and
        not(e.reinit_id_compliant))
    }
  })

  // ---- witness runs ----

  run PropertyWitness_P_ROUTE_RANDOM_01 = init
    .then(attemptRouteRandom(RouteRandomChoices.nth(0)))
    .then(attemptRouteRandom(RouteRandomChoices.nth(1)))
    .then(attemptRouteRandom(RouteRandomChoices.nth(2)))
    .then(attemptRouteRandom(RouteRandomChoices.nth(3)))
    .then(attemptRouteRandom(RouteRandomChoices.nth(4)))
    .then(attemptRouteRandom(RouteRandomChoices.nth(5)))
    .then(attemptRouteRandom(RouteRandomChoices.nth(6)))
    .then(attemptRouteRandom(RouteRandomChoices.nth(7)))
    .then(attemptRouteRandom(RouteRandomChoices.nth(8)))
    .then(attemptRouteRandom(RouteRandomChoices.nth(9)))
    .expect(P_ROUTE_RANDOM_01 and NV_P_ROUTE_RANDOM_01 and
      s.route_random_events[0].route_id_compliant and
      not(s.route_random_events[0].route_id_derived_from_forbidden_input) and
      not(s.route_random_events[1].route_id_compliant) and
      s.route_random_events[2].route_id_compliant and
      not(s.route_random_events[3].route_id_compliant) and
      s.route_random_events[3].route_id_derived_from_forbidden_input and
      s.route_random_events[4].route_id_derived_from_forbidden_input and
      s.route_random_events[5].route_id_derived_from_forbidden_input and
      s.route_random_events[6].route_id_derived_from_forbidden_input and
      s.route_random_events[7].route_id_derived_from_forbidden_input and
      s.route_random_events[8].route_id_derived_from_forbidden_input and
      s.route_random_events[9].route_id_derived_from_forbidden_input and
      s.route_random_events[0].route_id_compliant)

  run PropertyWitness_P_ROUTE_UPDATE_01 = init
    .then(attemptRouteUpdate(RouteUpdateChoices.nth(0)))
    .then(attemptRouteUpdate(RouteUpdateChoices.nth(1)))
    .then(attemptRouteUpdate(RouteUpdateChoices.nth(2)))
    .then(attemptRouteUpdate(RouteUpdateChoices.nth(3)))
    .then(attemptRouteUpdate(RouteUpdateChoices.nth(4)))
    .then(attemptRouteUpdate(RouteUpdateChoices.nth(5)))
    .expect(P_ROUTE_UPDATE_01 and NV_P_ROUTE_UPDATE_01 and
      s.route_update_events[0].update_permitted and
      s.route_update_events[1].update_permitted and
      s.route_update_events[2].update_permitted and
      not(s.route_update_events[3].update_permitted) and
      not(s.route_update_events[4].update_permitted) and
      not(s.route_update_events[5].update_permitted) and
      s.route_update_events[1].update_permitted)

  run PropertyWitness_P_ROUTE_ROTATION_PUBLISH_01 = init
    .then(attemptRotationPublish(RotationPublishChoices.nth(0)))
    .then(attemptRotationPublish(RotationPublishChoices.nth(1)))
    .then(attemptRotationPublish(RotationPublishChoices.nth(2)))
    .then(attemptRotationPublish(RotationPublishChoices.nth(3)))
    .then(attemptRotationPublish(RotationPublishChoices.nth(4)))
    .expect(P_ROUTE_ROTATION_PUBLISH_01 and NV_P_ROUTE_ROTATION_PUBLISH_01 and
      s.rotation_publish_events[0].rotation_publish_compliant and
      not(s.rotation_publish_events[1].rotation_publish_compliant) and
      s.rotation_publish_events[2].rotation_publish_compliant and
      not(s.rotation_publish_events[3].rotation_publish_compliant) and
      s.rotation_publish_events[4].rotation_publish_compliant and
      s.rotation_publish_events[0].rotation_publish_compliant)

  run PropertyWitness_P_ROUTE_RETAINED_ADDRESS_01 = init
    .then(attemptRetainedAddress(RetainedAddressChoices.nth(0)))
    .then(attemptRetainedAddress(RetainedAddressChoices.nth(1)))
    .then(attemptRetainedAddress(RetainedAddressChoices.nth(2)))
    .then(attemptRetainedAddress(RetainedAddressChoices.nth(3)))
    .then(attemptRetainedAddress(RetainedAddressChoices.nth(4)))
    .then(attemptRetainedAddress(RetainedAddressChoices.nth(5)))
    .expect(P_ROUTE_RETAINED_ADDRESS_01 and NV_P_ROUTE_RETAINED_ADDRESS_01 and
      s.retained_address_events[0].prior_address_window_active and
      s.retained_address_events[0].must_continue_accept_fetch_prior_address and
      s.retained_address_events[1].prior_address_window_active and
      s.retained_address_events[1].must_map_multiple_routing_ids_to_same_group and
      s.retained_address_events[2].prior_address_window_active and
      not(s.retained_address_events[3].prior_address_window_active) and
      not(s.retained_address_events[3].must_continue_accept_fetch_prior_address) and
      not(s.retained_address_events[4].prior_address_window_active) and
      not(s.retained_address_events[5].must_map_multiple_routing_ids_to_same_group) and
      s.retained_address_events[1].must_continue_accept_fetch_prior_address)

  run PropertyWitness_P_ROUTE_ADDRESS_MODEL_01 = init
    .then(attemptAddressModel(AddressModelChoices.nth(0)))
    .then(attemptAddressModel(AddressModelChoices.nth(1)))
    .then(attemptAddressModel(AddressModelChoices.nth(2)))
    .then(attemptAddressModel(AddressModelChoices.nth(3)))
    .then(attemptAddressModel(AddressModelChoices.nth(4)))
    .then(attemptAddressModel(AddressModelChoices.nth(5)))
    .expect(P_ROUTE_ADDRESS_MODEL_01 and NV_P_ROUTE_ADDRESS_MODEL_01 and
      s.address_model_events[0].multiple_addresses_over_lifetime_permitted and
      s.address_model_events[0].v1_state_valid and
      not(s.address_model_events[0].future_multiple_concurrent_ids_permitted) and
      not(s.address_model_events[1].v1_state_valid) and
      s.address_model_events[2].v1_state_valid and
      s.address_model_events[2].future_multiple_concurrent_ids_permitted and
      s.address_model_events[3].future_multiple_concurrent_ids_permitted and
      not(s.address_model_events[4].v1_state_valid) and
      s.address_model_events[5].future_multiple_concurrent_ids_permitted and
      s.address_model_events[2].multiple_addresses_over_lifetime_permitted)

  run PropertyWitness_P_ROUTE_NORMALIZATION_01 = init
    .then(attemptNormalization(NormalizationChoices.nth(0)))
    .then(attemptNormalization(NormalizationChoices.nth(1)))
    .then(attemptNormalization(NormalizationChoices.nth(2)))
    .then(attemptNormalization(NormalizationChoices.nth(3)))
    .expect(P_ROUTE_NORMALIZATION_01 and NV_P_ROUTE_NORMALIZATION_01 and
      s.normalization_events[0].producer_normalized_before_proposing and
      not(s.normalization_events[0].rewrote_relay_url_bytes_on_apply) and
      not(s.normalization_events[1].producer_normalized_before_proposing) and
      not(s.normalization_events[2].rewrote_relay_url_bytes_on_apply) and
      not(s.normalization_events[2].producer_normalized_before_proposing) and
      not(s.normalization_events[3].rewrote_relay_url_bytes_on_apply) and
      s.normalization_events[0].producer_normalized_before_proposing)

  run PropertyWitness_P_ROUTE_AUTH_01 = init
    .then(attemptRouteAuth(RouteAuthChoices.nth(0)))
    .then(attemptRouteAuth(RouteAuthChoices.nth(1)))
    .then(attemptRouteAuth(RouteAuthChoices.nth(2)))
    .then(attemptRouteAuth(RouteAuthChoices.nth(3)))
    .then(attemptRouteAuth(RouteAuthChoices.nth(4)))
    .then(attemptRouteAuth(RouteAuthChoices.nth(5)))
    .expect(P_ROUTE_AUTH_01 and NV_P_ROUTE_AUTH_01 and
      s.auth_events[0].proposal_authorized and
      not(s.auth_events[1].proposal_authorized) and
      s.auth_events[2].update_commit_authorized and
      not(s.auth_events[3].update_commit_authorized) and
      s.auth_events[4].removal_commit_authorized and
      not(s.auth_events[5].removal_commit_authorized) and
      s.auth_events[0].proposal_authorized)

  run PropertyWitness_P_ROUTE_REMOVAL_01 = init
    .then(attemptRouteRemoval(RouteRemovalChoices.nth(0)))
    .then(attemptRouteRemoval(RouteRemovalChoices.nth(1)))
    .then(attemptRouteRemoval(RouteRemovalChoices.nth(2)))
    .then(attemptRouteRemoval(RouteRemovalChoices.nth(3)))
    .then(attemptRouteRemoval(RouteRemovalChoices.nth(4)))
    .expect(P_ROUTE_REMOVAL_01 and NV_P_ROUTE_REMOVAL_01 and
      not(s.removal_events[0].removal_permitted) and
      not(s.removal_events[1].removal_permitted) and
      s.removal_events[2].removal_permitted and
      not(s.removal_events[3].removal_permitted) and
      not(s.removal_events[4].removal_permitted) and
      s.removal_events[2].removal_permitted)

  run PropertyWitness_P_ROUTE_REINIT_01 = init
    .then(attemptReinit(ReinitChoices.nth(0)))
    .then(attemptReinit(ReinitChoices.nth(1)))
    .then(attemptReinit(ReinitChoices.nth(2)))
    .then(attemptReinit(ReinitChoices.nth(3)))
    .then(attemptReinit(ReinitChoices.nth(4)))
    .then(attemptReinit(ReinitChoices.nth(5)))
    .expect(P_ROUTE_REINIT_01 and NV_P_ROUTE_REINIT_01 and
      s.reinit_events[0].reinit_id_compliant and
      s.reinit_events[0].relays_carried_forward_or_admin_updated and
      s.reinit_events[0].post_reinit_traffic_compliant and
      s.reinit_events[1].relays_carried_forward_or_admin_updated and
      s.reinit_events[1].post_reinit_traffic_compliant and
      not(s.reinit_events[2].reinit_id_compliant) and
      s.reinit_events[2].relays_carried_forward_or_admin_updated and
      not(s.reinit_events[3].reinit_id_compliant) and
      not(s.reinit_events[4].reinit_id_compliant) and
      not(s.reinit_events[5].relays_carried_forward_or_admin_updated) and
      s.reinit_events[0].reinit_id_compliant)
}
