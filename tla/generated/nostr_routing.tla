----------------------------- MODULE nostr_routing -----------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Seq({ active_admin_updates_relays: Bool, client_routes_successor_using_g_new: Bool, client_stops_publishing_ordinary_traffic_to_g_old: Bool, extensions_retain_0x8004: Bool, g_old_transitioned_to_reinitialized: Bool, is_reinit_commit: Bool, nostr_group_id_32_bytes: Bool, nostr_group_id_generated_random: Bool, nostr_group_id_reuses_g_old: Bool, relays_carried_forward: Bool }));
*)
ReinitChoices ==
  <<
    [is_reinit_commit |-> TRUE,
      extensions_retain_0x8004 |-> TRUE,
      nostr_group_id_32_bytes |-> TRUE,
      nostr_group_id_generated_random |-> TRUE,
      nostr_group_id_reuses_g_old |-> FALSE,
      relays_carried_forward |-> TRUE,
      active_admin_updates_relays |-> FALSE,
      g_old_transitioned_to_reinitialized |-> TRUE,
      client_stops_publishing_ordinary_traffic_to_g_old |-> TRUE,
      client_routes_successor_using_g_new |-> TRUE], [is_reinit_commit |-> TRUE,
      extensions_retain_0x8004 |-> TRUE,
      nostr_group_id_32_bytes |-> TRUE,
      nostr_group_id_generated_random |-> TRUE,
      nostr_group_id_reuses_g_old |-> FALSE,
      relays_carried_forward |-> FALSE,
      active_admin_updates_relays |-> TRUE,
      g_old_transitioned_to_reinitialized |-> TRUE,
      client_stops_publishing_ordinary_traffic_to_g_old |-> TRUE,
      client_routes_successor_using_g_new |-> TRUE], [is_reinit_commit |-> TRUE,
      extensions_retain_0x8004 |-> TRUE,
      nostr_group_id_32_bytes |-> TRUE,
      nostr_group_id_generated_random |-> TRUE,
      nostr_group_id_reuses_g_old |-> TRUE,
      relays_carried_forward |-> TRUE,
      active_admin_updates_relays |-> FALSE,
      g_old_transitioned_to_reinitialized |-> FALSE,
      client_stops_publishing_ordinary_traffic_to_g_old |-> FALSE,
      client_routes_successor_using_g_new |-> FALSE], [is_reinit_commit |-> TRUE,
      extensions_retain_0x8004 |-> FALSE,
      nostr_group_id_32_bytes |-> TRUE,
      nostr_group_id_generated_random |-> TRUE,
      nostr_group_id_reuses_g_old |-> FALSE,
      relays_carried_forward |-> TRUE,
      active_admin_updates_relays |-> FALSE,
      g_old_transitioned_to_reinitialized |-> FALSE,
      client_stops_publishing_ordinary_traffic_to_g_old |-> FALSE,
      client_routes_successor_using_g_new |-> FALSE], [is_reinit_commit |-> TRUE,
      extensions_retain_0x8004 |-> TRUE,
      nostr_group_id_32_bytes |-> TRUE,
      nostr_group_id_generated_random |-> FALSE,
      nostr_group_id_reuses_g_old |-> FALSE,
      relays_carried_forward |-> TRUE,
      active_admin_updates_relays |-> FALSE,
      g_old_transitioned_to_reinitialized |-> FALSE,
      client_stops_publishing_ordinary_traffic_to_g_old |-> FALSE,
      client_routes_successor_using_g_new |-> FALSE], [is_reinit_commit |->
        FALSE,
      extensions_retain_0x8004 |-> FALSE,
      nostr_group_id_32_bytes |-> FALSE,
      nostr_group_id_generated_random |-> FALSE,
      nostr_group_id_reuses_g_old |-> FALSE,
      relays_carried_forward |-> FALSE,
      active_admin_updates_relays |-> FALSE,
      g_old_transitioned_to_reinitialized |-> FALSE,
      client_stops_publishing_ordinary_traffic_to_g_old |-> FALSE,
      client_routes_successor_using_g_new |-> FALSE]
  >>

(*
  @type: (({ derived_from_account_id: Bool, derived_from_keypackage_id: Bool, derived_from_member_id: Bool, derived_from_message_id: Bool, derived_from_mls_group_id: Bool, derived_from_public_key: Bool, derived_from_relay_url: Bool, generated_from_csprng: Bool, source_kind: Str }) => Bool);
*)
routeIdAnyForbiddenDerivationRule(x_160) ==
  (((((x_160["derived_from_account_id"] \/ x_160["derived_from_member_id"])
            \/ x_160["derived_from_public_key"])
          \/ x_160["derived_from_mls_group_id"])
        \/ x_160["derived_from_keypackage_id"])
      \/ x_160["derived_from_message_id"])
    \/ x_160["derived_from_relay_url"]

(*
  @type: (({ changes_nostr_group_id: Bool, changes_relays: Bool, update_otherwise_valid: Bool }) => Bool);
*)
routeUpdatePermittedRule(x_195) ==
  x_195["update_otherwise_valid"]
    /\ (x_195["changes_relays"] \/ x_195["changes_nostr_group_id"])

(*
  @type: (({ carries_routing_change: Bool, published_only_to_new_address: Bool, published_to_prior_epoch_delivery_address: Bool }) => Bool);
*)
routeRotationPublishCompliantRule(x_208) ==
  ~(x_208["carries_routing_change"])
    \/ x_208["published_to_prior_epoch_delivery_address"]

(*
  @type: (({ any_epoch_used_prior_address: Bool, app_payload_window_has_epoch_on_prior_address: Bool, commit_window_has_epoch_on_prior_address: Bool }) => Bool);
*)
priorAddressWindowActiveRule(x_224) ==
  x_224["any_epoch_used_prior_address"]
    /\ (x_224["commit_window_has_epoch_on_prior_address"]
      \/ x_224["app_payload_window_has_epoch_on_prior_address"])

(*
  @type: (({ component_version: Str, current_routing_id_count_claimed: Int, distinct_routing_addresses_over_lifetime: Int }) => Bool);
*)
multipleAddressesAllowedRule(x_244) == TRUE

(*
  @type: (({ component_version: Str, current_routing_id_count_claimed: Int, distinct_routing_addresses_over_lifetime: Int }) => Bool);
*)
v1StateValidRule(x_261) ==
  IF x_261["component_version"] = "v1"
  THEN x_261["current_routing_id_count_claimed"] = 1
  ELSE TRUE

(*
  @type: (({ component_version: Str, current_routing_id_count_claimed: Int, distinct_routing_addresses_over_lifetime: Int }) => Bool);
*)
futureMultipleIdsAllowedRule(x_271) == x_271["component_version"] = "future"

(*
  @type: (({ applies_signed_group_state: Bool, normalizes_before_proposing: Bool, proposes_group_state_update: Bool, rewrites_relay_url_bytes_on_apply: Bool, role: Str }) => Bool);
*)
producerNormalizedBeforeProposingRule(x_279) ==
  x_279["normalizes_before_proposing"]

(*
  @type: (({ applies_signed_group_state: Bool, normalizes_before_proposing: Bool, proposes_group_state_update: Bool, rewrites_relay_url_bytes_on_apply: Bool, role: Str }) => Bool);
*)
rewroteRelayBytesOnApplyRule(x_285) == FALSE

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
routeProposalAuthorizedRule(x_299) ==
  x_299["operation"] = "proposal" /\ x_299["sender_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
routeUpdateCommitAuthorizedRule(x_313) ==
  x_313["operation"] = "commit_update" /\ x_313["committer_is_active_admin"]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
routeRemovalCommitAuthorizedRule(x_327) ==
  x_327["operation"] = "commit_removal" /\ x_327["committer_is_active_admin"]

(*
  @type: (({ group_lists_component_required: Bool, group_routes_over_nostr: Bool, removal_commit_otherwise_authorized_valid: Bool }) => Bool);
*)
routeComponentRemovalPermittedRule(x_340) ==
  x_340["removal_commit_otherwise_authorized_valid"]
    /\ ~(x_340["group_routes_over_nostr"])

(*
  @type: (({ active_admin_updates_relays: Bool, client_routes_successor_using_g_new: Bool, client_stops_publishing_ordinary_traffic_to_g_old: Bool, extensions_retain_0x8004: Bool, g_old_transitioned_to_reinitialized: Bool, is_reinit_commit: Bool, nostr_group_id_32_bytes: Bool, nostr_group_id_generated_random: Bool, nostr_group_id_reuses_g_old: Bool, relays_carried_forward: Bool }) => Bool);
*)
reinitIdCompliantRule(x_361) ==
  ((x_361["extensions_retain_0x8004"] /\ x_361["nostr_group_id_32_bytes"])
      /\ x_361["nostr_group_id_generated_random"])
    /\ ~(x_361["nostr_group_id_reuses_g_old"])

(*
  @type: (({ active_admin_updates_relays: Bool, client_routes_successor_using_g_new: Bool, client_stops_publishing_ordinary_traffic_to_g_old: Bool, extensions_retain_0x8004: Bool, g_old_transitioned_to_reinitialized: Bool, is_reinit_commit: Bool, nostr_group_id_32_bytes: Bool, nostr_group_id_generated_random: Bool, nostr_group_id_reuses_g_old: Bool, relays_carried_forward: Bool }) => Bool);
*)
relaysCarriedForwardOrAdminUpdatedRule(x_373) ==
  x_373["relays_carried_forward"] \/ x_373["active_admin_updates_relays"]

(*
  @type: (({ active_admin_updates_relays: Bool, client_routes_successor_using_g_new: Bool, client_stops_publishing_ordinary_traffic_to_g_old: Bool, extensions_retain_0x8004: Bool, g_old_transitioned_to_reinitialized: Bool, is_reinit_commit: Bool, nostr_group_id_32_bytes: Bool, nostr_group_id_generated_random: Bool, nostr_group_id_reuses_g_old: Bool, relays_carried_forward: Bool }) => Bool);
*)
postReinitTrafficCompliantRule(x_390) ==
  ~(x_390["g_old_transitioned_to_reinitialized"])
    \/ (x_390["client_stops_publishing_ordinary_traffic_to_g_old"]
      /\ x_390["client_routes_successor_using_g_new"])

(*
  @type: (() => Seq({ derived_from_account_id: Bool, derived_from_keypackage_id: Bool, derived_from_member_id: Bool, derived_from_message_id: Bool, derived_from_mls_group_id: Bool, derived_from_public_key: Bool, derived_from_relay_url: Bool, generated_from_csprng: Bool, source_kind: Str }));
*)
RouteRandomChoices ==
  <<
    [source_kind |-> "group_creation",
      generated_from_csprng |-> TRUE,
      derived_from_account_id |-> FALSE,
      derived_from_member_id |-> FALSE,
      derived_from_public_key |-> FALSE,
      derived_from_mls_group_id |-> FALSE,
      derived_from_keypackage_id |-> FALSE,
      derived_from_message_id |-> FALSE,
      derived_from_relay_url |-> FALSE], [source_kind |-> "group_creation",
      generated_from_csprng |-> FALSE,
      derived_from_account_id |-> FALSE,
      derived_from_member_id |-> FALSE,
      derived_from_public_key |-> FALSE,
      derived_from_mls_group_id |-> FALSE,
      derived_from_keypackage_id |-> FALSE,
      derived_from_message_id |-> FALSE,
      derived_from_relay_url |-> FALSE], [source_kind |-> "routing_rotation",
      generated_from_csprng |-> TRUE,
      derived_from_account_id |-> FALSE,
      derived_from_member_id |-> FALSE,
      derived_from_public_key |-> FALSE,
      derived_from_mls_group_id |-> FALSE,
      derived_from_keypackage_id |-> FALSE,
      derived_from_message_id |-> FALSE,
      derived_from_relay_url |-> FALSE], [source_kind |-> "group_creation",
      generated_from_csprng |-> TRUE,
      derived_from_account_id |-> TRUE,
      derived_from_member_id |-> FALSE,
      derived_from_public_key |-> FALSE,
      derived_from_mls_group_id |-> FALSE,
      derived_from_keypackage_id |-> FALSE,
      derived_from_message_id |-> FALSE,
      derived_from_relay_url |-> FALSE], [source_kind |-> "group_creation",
      generated_from_csprng |-> TRUE,
      derived_from_account_id |-> FALSE,
      derived_from_member_id |-> TRUE,
      derived_from_public_key |-> FALSE,
      derived_from_mls_group_id |-> FALSE,
      derived_from_keypackage_id |-> FALSE,
      derived_from_message_id |-> FALSE,
      derived_from_relay_url |-> FALSE], [source_kind |-> "routing_rotation",
      generated_from_csprng |-> TRUE,
      derived_from_account_id |-> FALSE,
      derived_from_member_id |-> FALSE,
      derived_from_public_key |-> TRUE,
      derived_from_mls_group_id |-> FALSE,
      derived_from_keypackage_id |-> FALSE,
      derived_from_message_id |-> FALSE,
      derived_from_relay_url |-> FALSE], [source_kind |-> "routing_rotation",
      generated_from_csprng |-> TRUE,
      derived_from_account_id |-> FALSE,
      derived_from_member_id |-> FALSE,
      derived_from_public_key |-> FALSE,
      derived_from_mls_group_id |-> TRUE,
      derived_from_keypackage_id |-> FALSE,
      derived_from_message_id |-> FALSE,
      derived_from_relay_url |-> FALSE], [source_kind |-> "group_creation",
      generated_from_csprng |-> TRUE,
      derived_from_account_id |-> FALSE,
      derived_from_member_id |-> FALSE,
      derived_from_public_key |-> FALSE,
      derived_from_mls_group_id |-> FALSE,
      derived_from_keypackage_id |-> TRUE,
      derived_from_message_id |-> FALSE,
      derived_from_relay_url |-> FALSE], [source_kind |-> "routing_rotation",
      generated_from_csprng |-> TRUE,
      derived_from_account_id |-> FALSE,
      derived_from_member_id |-> FALSE,
      derived_from_public_key |-> FALSE,
      derived_from_mls_group_id |-> FALSE,
      derived_from_keypackage_id |-> FALSE,
      derived_from_message_id |-> TRUE,
      derived_from_relay_url |-> FALSE], [source_kind |-> "routing_rotation",
      generated_from_csprng |-> TRUE,
      derived_from_account_id |-> FALSE,
      derived_from_member_id |-> FALSE,
      derived_from_public_key |-> FALSE,
      derived_from_mls_group_id |-> FALSE,
      derived_from_keypackage_id |-> FALSE,
      derived_from_message_id |-> FALSE,
      derived_from_relay_url |-> TRUE]
  >>

(*
  @type: (() => Seq({ changes_nostr_group_id: Bool, changes_relays: Bool, update_otherwise_valid: Bool }));
*)
RouteUpdateChoices ==
  <<
    [changes_relays |-> TRUE,
      changes_nostr_group_id |-> FALSE,
      update_otherwise_valid |-> TRUE], [changes_relays |-> FALSE,
      changes_nostr_group_id |-> TRUE,
      update_otherwise_valid |-> TRUE], [changes_relays |-> TRUE,
      changes_nostr_group_id |-> TRUE,
      update_otherwise_valid |-> TRUE], [changes_relays |-> TRUE,
      changes_nostr_group_id |-> FALSE,
      update_otherwise_valid |-> FALSE], [changes_relays |-> FALSE,
      changes_nostr_group_id |-> TRUE,
      update_otherwise_valid |-> FALSE], [changes_relays |-> TRUE,
      changes_nostr_group_id |-> TRUE,
      update_otherwise_valid |-> FALSE]
  >>

(*
  @type: (() => Seq({ carries_routing_change: Bool, published_only_to_new_address: Bool, published_to_prior_epoch_delivery_address: Bool }));
*)
RotationPublishChoices ==
  <<
    [carries_routing_change |-> TRUE,
      published_to_prior_epoch_delivery_address |-> TRUE,
      published_only_to_new_address |-> FALSE], [carries_routing_change |-> TRUE,
      published_to_prior_epoch_delivery_address |-> FALSE,
      published_only_to_new_address |-> TRUE], [carries_routing_change |-> FALSE,
      published_to_prior_epoch_delivery_address |-> FALSE,
      published_only_to_new_address |-> FALSE], [carries_routing_change |-> TRUE,
      published_to_prior_epoch_delivery_address |-> FALSE,
      published_only_to_new_address |-> FALSE], [carries_routing_change |->
        FALSE,
      published_to_prior_epoch_delivery_address |-> TRUE,
      published_only_to_new_address |-> FALSE]
  >>

(*
  @type: (() => Seq({ any_epoch_used_prior_address: Bool, app_payload_window_has_epoch_on_prior_address: Bool, commit_window_has_epoch_on_prior_address: Bool }));
*)
RetainedAddressChoices ==
  <<
    [any_epoch_used_prior_address |-> TRUE,
      commit_window_has_epoch_on_prior_address |-> TRUE,
      app_payload_window_has_epoch_on_prior_address |-> FALSE], [any_epoch_used_prior_address |->
        TRUE,
      commit_window_has_epoch_on_prior_address |-> FALSE,
      app_payload_window_has_epoch_on_prior_address |-> TRUE], [any_epoch_used_prior_address |->
        TRUE,
      commit_window_has_epoch_on_prior_address |-> TRUE,
      app_payload_window_has_epoch_on_prior_address |-> TRUE], [any_epoch_used_prior_address |->
        TRUE,
      commit_window_has_epoch_on_prior_address |-> FALSE,
      app_payload_window_has_epoch_on_prior_address |-> FALSE], [any_epoch_used_prior_address |->
        FALSE,
      commit_window_has_epoch_on_prior_address |-> TRUE,
      app_payload_window_has_epoch_on_prior_address |-> TRUE], [any_epoch_used_prior_address |->
        FALSE,
      commit_window_has_epoch_on_prior_address |-> FALSE,
      app_payload_window_has_epoch_on_prior_address |-> FALSE]
  >>

(*
  @type: (() => Seq({ component_version: Str, current_routing_id_count_claimed: Int, distinct_routing_addresses_over_lifetime: Int }));
*)
AddressModelChoices ==
  <<
    [component_version |-> "v1",
      distinct_routing_addresses_over_lifetime |-> 2,
      current_routing_id_count_claimed |-> 1], [component_version |-> "v1",
      distinct_routing_addresses_over_lifetime |-> 2,
      current_routing_id_count_claimed |-> 2], [component_version |-> "future",
      distinct_routing_addresses_over_lifetime |-> 3,
      current_routing_id_count_claimed |-> 2], [component_version |-> "future",
      distinct_routing_addresses_over_lifetime |-> 2,
      current_routing_id_count_claimed |-> 1], [component_version |-> "v1",
      distinct_routing_addresses_over_lifetime |-> 1,
      current_routing_id_count_claimed |-> 0], [component_version |-> "future",
      distinct_routing_addresses_over_lifetime |-> 3,
      current_routing_id_count_claimed |-> 3]
  >>

(*
  @type: (() => Seq({ applies_signed_group_state: Bool, normalizes_before_proposing: Bool, proposes_group_state_update: Bool, rewrites_relay_url_bytes_on_apply: Bool, role: Str }));
*)
NormalizationChoices ==
  <<
    [role |-> "producer",
      proposes_group_state_update |-> TRUE,
      normalizes_before_proposing |-> TRUE,
      applies_signed_group_state |-> FALSE,
      rewrites_relay_url_bytes_on_apply |-> FALSE], [role |-> "producer",
      proposes_group_state_update |-> FALSE,
      normalizes_before_proposing |-> FALSE,
      applies_signed_group_state |-> FALSE,
      rewrites_relay_url_bytes_on_apply |-> FALSE], [role |-> "client",
      proposes_group_state_update |-> FALSE,
      normalizes_before_proposing |-> FALSE,
      applies_signed_group_state |-> TRUE,
      rewrites_relay_url_bytes_on_apply |-> TRUE], [role |-> "client",
      proposes_group_state_update |-> FALSE,
      normalizes_before_proposing |-> FALSE,
      applies_signed_group_state |-> TRUE,
      rewrites_relay_url_bytes_on_apply |-> FALSE]
  >>

(*
  @type: (() => Seq({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }));
*)
RouteAuthChoices ==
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
  @type: (() => Seq({ group_lists_component_required: Bool, group_routes_over_nostr: Bool, removal_commit_otherwise_authorized_valid: Bool }));
*)
RouteRemovalChoices ==
  <<
    [group_routes_over_nostr |-> TRUE,
      group_lists_component_required |-> TRUE,
      removal_commit_otherwise_authorized_valid |-> TRUE], [group_routes_over_nostr |->
        TRUE,
      group_lists_component_required |-> FALSE,
      removal_commit_otherwise_authorized_valid |-> TRUE], [group_routes_over_nostr |->
        FALSE,
      group_lists_component_required |-> FALSE,
      removal_commit_otherwise_authorized_valid |-> TRUE], [group_routes_over_nostr |->
        FALSE,
      group_lists_component_required |-> FALSE,
      removal_commit_otherwise_authorized_valid |-> FALSE], [group_routes_over_nostr |->
        TRUE,
      group_lists_component_required |-> TRUE,
      removal_commit_otherwise_authorized_valid |-> FALSE]
  >>

VARIABLE
  (*
    @type: { address_model_events: Seq({ future_multiple_concurrent_ids_permitted: Bool, input: { component_version: Str, current_routing_id_count_claimed: Int, distinct_routing_addresses_over_lifetime: Int }, multiple_addresses_over_lifetime_permitted: Bool, v1_state_valid: Bool }), auth_events: Seq({ input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool }), normalization_events: Seq({ input: { applies_signed_group_state: Bool, normalizes_before_proposing: Bool, proposes_group_state_update: Bool, rewrites_relay_url_bytes_on_apply: Bool, role: Str }, producer_normalized_before_proposing: Bool, rewrote_relay_url_bytes_on_apply: Bool }), reinit_events: Seq({ input: { active_admin_updates_relays: Bool, client_routes_successor_using_g_new: Bool, client_stops_publishing_ordinary_traffic_to_g_old: Bool, extensions_retain_0x8004: Bool, g_old_transitioned_to_reinitialized: Bool, is_reinit_commit: Bool, nostr_group_id_32_bytes: Bool, nostr_group_id_generated_random: Bool, nostr_group_id_reuses_g_old: Bool, relays_carried_forward: Bool }, post_reinit_traffic_compliant: Bool, reinit_id_compliant: Bool, relays_carried_forward_or_admin_updated: Bool }), removal_events: Seq({ input: { group_lists_component_required: Bool, group_routes_over_nostr: Bool, removal_commit_otherwise_authorized_valid: Bool }, removal_permitted: Bool }), retained_address_events: Seq({ input: { any_epoch_used_prior_address: Bool, app_payload_window_has_epoch_on_prior_address: Bool, commit_window_has_epoch_on_prior_address: Bool }, must_continue_accept_fetch_prior_address: Bool, must_map_multiple_routing_ids_to_same_group: Bool, prior_address_window_active: Bool }), rotation_publish_events: Seq({ input: { carries_routing_change: Bool, published_only_to_new_address: Bool, published_to_prior_epoch_delivery_address: Bool }, rotation_publish_compliant: Bool }), route_random_events: Seq({ input: { derived_from_account_id: Bool, derived_from_keypackage_id: Bool, derived_from_member_id: Bool, derived_from_message_id: Bool, derived_from_mls_group_id: Bool, derived_from_public_key: Bool, derived_from_relay_url: Bool, generated_from_csprng: Bool, source_kind: Str }, route_id_compliant: Bool, route_id_derived_from_forbidden_input: Bool }), route_update_events: Seq({ input: { changes_nostr_group_id: Bool, changes_relays: Bool, update_otherwise_valid: Bool }, update_permitted: Bool }) };
  *)
  s

(*
  @type: (({ derived_from_account_id: Bool, derived_from_keypackage_id: Bool, derived_from_member_id: Bool, derived_from_message_id: Bool, derived_from_mls_group_id: Bool, derived_from_public_key: Bool, derived_from_relay_url: Bool, generated_from_csprng: Bool, source_kind: Str }) => Bool);
*)
routeIdCompliantRule(x_172) ==
  x_172["generated_from_csprng"] /\ ~(routeIdAnyForbiddenDerivationRule(x_172))

(*
  @type: (({ derived_from_account_id: Bool, derived_from_keypackage_id: Bool, derived_from_member_id: Bool, derived_from_message_id: Bool, derived_from_mls_group_id: Bool, derived_from_public_key: Bool, derived_from_relay_url: Bool, generated_from_csprng: Bool, source_kind: Str }) => Bool);
*)
routeIdDerivedRule(x_179) == routeIdAnyForbiddenDerivationRule(x_179)

(*
  @type: (({ any_epoch_used_prior_address: Bool, app_payload_window_has_epoch_on_prior_address: Bool, commit_window_has_epoch_on_prior_address: Bool }) => Bool);
*)
mustContinueAcceptFetchPriorAddressRule(x_231) ==
  priorAddressWindowActiveRule(x_231)

(*
  @type: (({ any_epoch_used_prior_address: Bool, app_payload_window_has_epoch_on_prior_address: Bool, commit_window_has_epoch_on_prior_address: Bool }) => Bool);
*)
mustMapMultipleRoutingIdsRule(x_238) == priorAddressWindowActiveRule(x_238)

(*
  @type: (() => Bool);
*)
init ==
  s
      = [route_random_events |-> <<>>,
        route_update_events |-> <<>>,
        rotation_publish_events |-> <<>>,
        retained_address_events |-> <<>>,
        address_model_events |-> <<>>,
        normalization_events |-> <<>>,
        auth_events |-> <<>>,
        removal_events |-> <<>>,
        reinit_events |-> <<>>]

(*
  @type: (({ changes_nostr_group_id: Bool, changes_relays: Bool, update_otherwise_valid: Bool }) => Bool);
*)
attemptRouteUpdate(x_1100) ==
  LET (*
    @type: (() => { input: { changes_nostr_group_id: Bool, changes_relays: Bool, update_otherwise_valid: Bool }, update_permitted: Bool });
  *)
  ev ==
    [input |-> x_1100, update_permitted |-> routeUpdatePermittedRule(x_1100)]
  IN
  s'
      := [
        s EXCEPT
          !["route_update_events"] = Append(s["route_update_events"], (ev))
      ]

(*
  @type: (({ carries_routing_change: Bool, published_only_to_new_address: Bool, published_to_prior_epoch_delivery_address: Bool }) => Bool);
*)
attemptRotationPublish(x_1125) ==
  LET (*
    @type: (() => { input: { carries_routing_change: Bool, published_only_to_new_address: Bool, published_to_prior_epoch_delivery_address: Bool }, rotation_publish_compliant: Bool });
  *)
  ev ==
    [input |-> x_1125,
      rotation_publish_compliant |-> routeRotationPublishCompliantRule(x_1125)]
  IN
  s'
      := [
        s EXCEPT
          !["rotation_publish_events"] =
            Append(s["rotation_publish_events"], (ev))
      ]

(*
  @type: (({ component_version: Str, current_routing_id_count_claimed: Int, distinct_routing_addresses_over_lifetime: Int }) => Bool);
*)
attemptAddressModel(x_1187) ==
  LET (*
    @type: (() => { future_multiple_concurrent_ids_permitted: Bool, input: { component_version: Str, current_routing_id_count_claimed: Int, distinct_routing_addresses_over_lifetime: Int }, multiple_addresses_over_lifetime_permitted: Bool, v1_state_valid: Bool });
  *)
  ev ==
    [input |-> x_1187,
      multiple_addresses_over_lifetime_permitted |->
        multipleAddressesAllowedRule(x_1187),
      v1_state_valid |-> v1StateValidRule(x_1187),
      future_multiple_concurrent_ids_permitted |->
        futureMultipleIdsAllowedRule(x_1187)]
  IN
  s'
      := [
        s EXCEPT
          !["address_model_events"] = Append(s["address_model_events"], (ev))
      ]

(*
  @type: (({ applies_signed_group_state: Bool, normalizes_before_proposing: Bool, proposes_group_state_update: Bool, rewrites_relay_url_bytes_on_apply: Bool, role: Str }) => Bool);
*)
attemptNormalization(x_1215) ==
  LET (*
    @type: (() => { input: { applies_signed_group_state: Bool, normalizes_before_proposing: Bool, proposes_group_state_update: Bool, rewrites_relay_url_bytes_on_apply: Bool, role: Str }, producer_normalized_before_proposing: Bool, rewrote_relay_url_bytes_on_apply: Bool });
  *)
  ev ==
    [input |-> x_1215,
      producer_normalized_before_proposing |->
        producerNormalizedBeforeProposingRule(x_1215),
      rewrote_relay_url_bytes_on_apply |-> rewroteRelayBytesOnApplyRule(x_1215)]
  IN
  s'
      := [
        s EXCEPT
          !["normalization_events"] = Append(s["normalization_events"], (ev))
      ]

(*
  @type: (({ committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }) => Bool);
*)
attemptRouteAuth(x_1246) ==
  LET (*
    @type: (() => { input: { committer_is_active_admin: Bool, operation: Str, sender_is_active_admin: Bool }, proposal_authorized: Bool, removal_commit_authorized: Bool, update_commit_authorized: Bool });
  *)
  ev ==
    [input |-> x_1246,
      proposal_authorized |-> routeProposalAuthorizedRule(x_1246),
      update_commit_authorized |-> routeUpdateCommitAuthorizedRule(x_1246),
      removal_commit_authorized |-> routeRemovalCommitAuthorizedRule(x_1246)]
  IN
  s' := [ s EXCEPT !["auth_events"] = Append(s["auth_events"], (ev)) ]

(*
  @type: (({ group_lists_component_required: Bool, group_routes_over_nostr: Bool, removal_commit_otherwise_authorized_valid: Bool }) => Bool);
*)
attemptRouteRemoval(x_1271) ==
  LET (*
    @type: (() => { input: { group_lists_component_required: Bool, group_routes_over_nostr: Bool, removal_commit_otherwise_authorized_valid: Bool }, removal_permitted: Bool });
  *)
  ev ==
    [input |-> x_1271,
      removal_permitted |-> routeComponentRemovalPermittedRule(x_1271)]
  IN
  s' := [ s EXCEPT !["removal_events"] = Append(s["removal_events"], (ev)) ]

(*
  @type: (({ active_admin_updates_relays: Bool, client_routes_successor_using_g_new: Bool, client_stops_publishing_ordinary_traffic_to_g_old: Bool, extensions_retain_0x8004: Bool, g_old_transitioned_to_reinitialized: Bool, is_reinit_commit: Bool, nostr_group_id_32_bytes: Bool, nostr_group_id_generated_random: Bool, nostr_group_id_reuses_g_old: Bool, relays_carried_forward: Bool }) => Bool);
*)
attemptReinit(x_1302) ==
  LET (*
    @type: (() => { input: { active_admin_updates_relays: Bool, client_routes_successor_using_g_new: Bool, client_stops_publishing_ordinary_traffic_to_g_old: Bool, extensions_retain_0x8004: Bool, g_old_transitioned_to_reinitialized: Bool, is_reinit_commit: Bool, nostr_group_id_32_bytes: Bool, nostr_group_id_generated_random: Bool, nostr_group_id_reuses_g_old: Bool, relays_carried_forward: Bool }, post_reinit_traffic_compliant: Bool, reinit_id_compliant: Bool, relays_carried_forward_or_admin_updated: Bool });
  *)
  ev ==
    [input |-> x_1302,
      reinit_id_compliant |-> reinitIdCompliantRule(x_1302),
      relays_carried_forward_or_admin_updated |->
        relaysCarriedForwardOrAdminUpdatedRule(x_1302),
      post_reinit_traffic_compliant |-> postReinitTrafficCompliantRule(x_1302)]
  IN
  s' := [ s EXCEPT !["reinit_events"] = Append(s["reinit_events"], (ev)) ]

(*
  @type: (({ derived_from_account_id: Bool, derived_from_keypackage_id: Bool, derived_from_member_id: Bool, derived_from_message_id: Bool, derived_from_mls_group_id: Bool, derived_from_public_key: Bool, derived_from_relay_url: Bool, generated_from_csprng: Bool, source_kind: Str }) => Bool);
*)
attemptRouteRandom(x_1075) ==
  LET (*
    @type: (() => { input: { derived_from_account_id: Bool, derived_from_keypackage_id: Bool, derived_from_member_id: Bool, derived_from_message_id: Bool, derived_from_mls_group_id: Bool, derived_from_public_key: Bool, derived_from_relay_url: Bool, generated_from_csprng: Bool, source_kind: Str }, route_id_compliant: Bool, route_id_derived_from_forbidden_input: Bool });
  *)
  ev ==
    [input |-> x_1075,
      route_id_compliant |-> routeIdCompliantRule(x_1075),
      route_id_derived_from_forbidden_input |-> routeIdDerivedRule(x_1075)]
  IN
  s'
      := [
        s EXCEPT
          !["route_random_events"] = Append(s["route_random_events"], (ev))
      ]

(*
  @type: (({ any_epoch_used_prior_address: Bool, app_payload_window_has_epoch_on_prior_address: Bool, commit_window_has_epoch_on_prior_address: Bool }) => Bool);
*)
attemptRetainedAddress(x_1156) ==
  LET (*
    @type: (() => { input: { any_epoch_used_prior_address: Bool, app_payload_window_has_epoch_on_prior_address: Bool, commit_window_has_epoch_on_prior_address: Bool }, must_continue_accept_fetch_prior_address: Bool, must_map_multiple_routing_ids_to_same_group: Bool, prior_address_window_active: Bool });
  *)
  ev ==
    [input |-> x_1156,
      prior_address_window_active |-> priorAddressWindowActiveRule(x_1156),
      must_continue_accept_fetch_prior_address |->
        mustContinueAcceptFetchPriorAddressRule(x_1156),
      must_map_multiple_routing_ids_to_same_group |->
        mustMapMultipleRoutingIdsRule(x_1156)]
  IN
  s'
      := [
        s EXCEPT
          !["retained_address_events"] =
            Append(s["retained_address_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomRouteUpdate ==
  \E i \in 0 .. Len((RouteUpdateChoices)) - 1:
    attemptRouteUpdate((RouteUpdateChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRotationPublish ==
  \E i \in 0 .. Len((RotationPublishChoices)) - 1:
    attemptRotationPublish((RotationPublishChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomAddressModel ==
  \E i \in 0 .. Len((AddressModelChoices)) - 1:
    attemptAddressModel((AddressModelChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomNormalization ==
  \E i \in 0 .. Len((NormalizationChoices)) - 1:
    attemptNormalization((NormalizationChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRouteAuth ==
  \E i \in 0 .. Len((RouteAuthChoices)) - 1:
    attemptRouteAuth((RouteAuthChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRouteRemoval ==
  \E i \in 0 .. Len((RouteRemovalChoices)) - 1:
    attemptRouteRemoval((RouteRemovalChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomReinit ==
  \E i \in 0 .. Len((ReinitChoices)) - 1:
    attemptReinit((ReinitChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
randomRouteRandom ==
  \E i \in 0 .. Len((RouteRandomChoices)) - 1:
    attemptRouteRandom((RouteRandomChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRetainedAddress ==
  \E i \in 0 .. Len((RetainedAddressChoices)) - 1:
    attemptRetainedAddress((RetainedAddressChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomRouteRandom
    \/ randomRouteUpdate
    \/ randomRotationPublish
    \/ randomRetainedAddress
    \/ randomAddressModel
    \/ randomNormalization
    \/ randomRouteAuth
    \/ randomRouteRemoval
    \/ randomReinit

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
