// Group-setup properties over creation, update, admin-policy, required-capability,
// Welcome and setting-source event logs. Selection rules are re-expressed here from
// protocol-core/group-setup.md without calling the model's decision helpers.
module group_setup_properties {
  import types.* from "../protocol/types"
  import group_setup.* from "../protocol/group_setup"

  pure def prefRank(s: str): int =
    if (s == SuiteTop) 3 else if (s == SuiteHigh) 2 else if (s == Suite0001) 1 else 0

  pure def prefSuites: Set[str] = Set(Suite0001, SuiteHigh, SuiteTop)

  pure def expectedSuite(cfg: Creation): str =
    if (cfg.device_group) cfg.device_group_suite
    else if (cfg.pinned_suite != "") cfg.pinned_suite
    else if (cfg.invitees.length() == 0) Suite0001
    else {
      val covering = prefSuites.filter(su =>
        cfg.creator_suites.contains(su) and
        cfg.invitees.indices().forall(j => cfg.invitees[j].suites.contains(su)))
      if (covering.size() == 0) Suite0001
      else covering.fold(Suite0001, (acc, su) => if (prefRank(su) > prefRank(acc)) su else acc)
    }

  pure def expectedExcluded(cfg: Creation): Set[str] = {
    val chosen = expectedSuite(cfg)
    cfg.invitees.indices().fold(Set(), (acc, j) =>
      if (cfg.invitees[j].suites.contains(chosen)) acc else acc.union(Set(cfg.invitees[j].account)))
  }

  pure def allV3Rule(cfg: Creation, excluded: Set[str]): bool =
    cfg.creator_v3_advertises and cfg.creator_v3_proof_valid and
    cfg.invitees.indices().forall(j =>
      excluded.contains(cfg.invitees[j].account) or
        (cfg.invitees[j].advertises_v3 and cfg.invitees[j].proof_v3_valid))

  // P-SETUP-FEATURES-01. group-setup.md L25.
  val P_SETUP_FEATURES_01 = s.creation_events.indices().forall(i => {
    val e = s.creation_events[i]
    and {
      (e.outcome == "accepted") implies (
        e.cfg.required_features.subseteq(e.cfg.creator_features) and
        e.cfg.invitees.indices().forall(j => e.excluded.contains(e.cfg.invitees[j].account) or
          e.cfg.required_features.subseteq(e.cfg.invitees[j].features))),
      (e.reason == "feature_unsupported") implies (
        not(e.cfg.required_features.subseteq(e.cfg.creator_features)) or
        e.cfg.invitees.indices().exists(j => not(e.excluded.contains(e.cfg.invitees[j].account)) and
          not(e.cfg.required_features.subseteq(e.cfg.invitees[j].features)))),
      (e.reason == "feature_unsupported") implies e.outcome == "rejected"
    }
  })

  val NV_P_SETUP_FEATURES_01 =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].cfg.required_features.size() > 0)

  val NV_P_SETUP_FEATURES_01_REJECT =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "rejected" and s.creation_events[i].reason == "feature_unsupported")

  // P-SETUP-AUTHSTATE-01. group-setup.md L27-L28.
  val P_SETUP_AUTHSTATE_01 = s.setting_events.indices().forall(i => {
    val e = s.setting_events[i]
    and {
      e.accepted implies e.source == "authenticated_group_state",
      not(e.accepted) implies e.source != "authenticated_group_state",
      (e.source == "local_ui_preference" or e.source == "observed_delivery" or e.source == "cached_transport")
        implies not(e.accepted)
    }
  })

  val NV_P_SETUP_AUTHSTATE_01 =
    s.setting_events.indices().exists(i =>
      s.setting_events[i].accepted and s.setting_events[i].source == "authenticated_group_state")

  val NV_P_SETUP_AUTHSTATE_01_LOCAL =
    s.setting_events.indices().exists(i =>
      not(s.setting_events[i].accepted) and s.setting_events[i].source == "local_ui_preference")

  val NV_P_SETUP_AUTHSTATE_01_DELIVERY =
    s.setting_events.indices().exists(i =>
      not(s.setting_events[i].accepted) and s.setting_events[i].source == "observed_delivery")

  val NV_P_SETUP_AUTHSTATE_01_CACHED =
    s.setting_events.indices().exists(i =>
      not(s.setting_events[i].accepted) and s.setting_events[i].source == "cached_transport")

  // P-SETUP-CONTEXT-01. group-setup.md L30-L35, L64-L65.
  val P_SETUP_CONTEXT_01 = s.creation_events.indices().forall(i => {
    val e = s.creation_events[i]
    (e.outcome == "accepted") implies and {
      e.extensions.contains("required_capabilities"),
      e.extensions.contains("app_data_dictionary"),
      e.dictionary.contains(AdminPolicy),
      e.app_components.contains(AdminPolicy),
      e.app_components.contains(AccountProofV2) or e.app_components.contains(AccountProofV3),
      e.proof_components.subseteq(e.app_components),
      not(e.dictionary.contains(AccountProofV2)),
      not(e.dictionary.contains(AccountProofV3)),
      e.dictionary.subseteq(e.app_components),
      e.app_components.contains(LifecycleComponent),
      e.cfg.transport_requires_routing implies (e.app_components.contains(RoutingComponent) and e.dictionary.contains(RoutingComponent)),
      e.cfg.human_profile implies (e.app_components.contains(ProfileComponent) and e.dictionary.contains(ProfileComponent)),
      e.cfg.image_kind == "blossom" implies (e.app_components.contains(BlossomImage) and e.dictionary.contains(BlossomImage)),
      e.cfg.image_kind == "url" implies (e.app_components.contains(AvatarUrl) and e.dictionary.contains(AvatarUrl)),
      e.cfg.disappearing implies (e.app_components.contains(MessageRetention) and e.dictionary.contains(MessageRetention)),
      (e.cfg.media_profile or e.cfg.include_media) implies (e.app_components.contains(EncryptedMediaV2) and e.dictionary.contains(EncryptedMediaV2)),
      e.cfg.current_profile implies (e.required_proposals.contains(AppDataUpdate) and e.member_caps_0008 and e.kp_caps_0008),
      e.required_proposals.contains(AppDataUpdate) implies e.member_caps_0008 and e.kp_caps_0008
    }
  })

  val NV_P_SETUP_CONTEXT_01 =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].cfg.current_profile and
      s.creation_events[i].required_proposals.contains(AppDataUpdate) and
      s.creation_events[i].member_caps_0008 and s.creation_events[i].kp_caps_0008)

  val NV_P_SETUP_CONTEXT_01_V2_URL =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].cfg.image_kind == "url" and
      s.creation_events[i].app_components.contains(AccountProofV2) and
      s.creation_events[i].dictionary.contains(AvatarUrl))

  val NV_P_SETUP_CONTEXT_01_EXT =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and
      s.creation_events[i].extensions.contains("required_capabilities") and
      s.creation_events[i].extensions.contains("app_data_dictionary") and
      s.creation_events[i].dictionary.contains(AdminPolicy))

  // P-SETUP-PROOF-PREF-01. group-setup.md L36-L38.
  val P_SETUP_PROOF_PREF_01 = s.creation_events.indices().forall(i => {
    val e = s.creation_events[i]
    (e.outcome == "accepted") implies {
      val allV3 = allV3Rule(e.cfg, e.excluded)
      if (allV3)
        e.app_components.contains(AccountProofV3) and not(e.app_components.contains(AccountProofV2))
      else
        e.app_components.contains(AccountProofV2) and not(e.app_components.contains(AccountProofV3))
    }
  })

  val NV_P_SETUP_PROOF_PREF_01 =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and
      s.creation_events[i].app_components.contains(AccountProofV3) and
      not(s.creation_events[i].app_components.contains(AccountProofV2)))

  val NV_P_SETUP_PROOF_PREF_01_FALLBACK =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and
      s.creation_events[i].app_components.contains(AccountProofV2) and
      not(s.creation_events[i].app_components.contains(AccountProofV3)))

  // P-SETUP-LIFECYCLE-01. group-setup.md L40-L41.
  val P_SETUP_LIFECYCLE_01 = and {
    s.creation_events.indices().forall(i => {
      val e = s.creation_events[i]
      (e.outcome == "accepted") implies (
        e.app_components.contains(LifecycleComponent) and e.dictionary.contains(LifecycleComponent) and
        e.lifecycle_component and e.lifecycle_state == "active")
    }),
    s.groups.keys().forall(gid => {
      val g = s.groups.get(gid)
      g.app_components.contains(LifecycleComponent) and g.dictionary.contains(LifecycleComponent) and
        g.lifecycle_component and g.lifecycle_state == "active"
    })
  }

  val NV_P_SETUP_LIFECYCLE_01 =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].lifecycle_component and
      s.creation_events[i].lifecycle_state == "active")

  val NV_P_SETUP_LIFECYCLE_01_GROUP =
    s.groups.keys().size() > 0

  // P-SETUP-DEVICES-01. group-setup.md L45-L51.
  val P_SETUP_DEVICES_01 = and {
    s.creation_events.indices().forall(i => {
      val e = s.creation_events[i]
      (e.outcome == "accepted" and e.cfg.creator_supports_devices and e.cfg.creator_leaf_devices and e.cfg.founding_kp_devices)
        implies e.app_components.contains(AccountDevices)
    }),
    s.welcome_events.indices().forall(i => {
      val w = s.welcome_events[i]
      and {
        (w.confirmed_link and not(w.has_devices)) implies w.outcome == "rejected",
        (not(w.confirmed_link) and not(w.has_devices)) implies w.outcome != "rejected",
        w.has_devices implies w.outcome == "accepted"
      }
    })
  }

  val NV_P_SETUP_DEVICES_01 =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].cfg.creator_supports_devices and
      s.creation_events[i].cfg.creator_leaf_devices and s.creation_events[i].cfg.founding_kp_devices and
      s.creation_events[i].app_components.contains(AccountDevices))

  val NV_P_SETUP_DEVICES_01_OMIT =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].cfg.creator_supports_devices and
      not(s.creation_events[i].cfg.creator_leaf_devices) and
      not(s.creation_events[i].app_components.contains(AccountDevices)))

  val NV_P_SETUP_DEVICES_01_JOIN_REJECT =
    s.welcome_events.indices().exists(i =>
      s.welcome_events[i].confirmed_link and not(s.welcome_events[i].has_devices) and
      s.welcome_events[i].outcome == "rejected")

  val NV_P_SETUP_DEVICES_01_JOIN_ALLOW =
    s.welcome_events.indices().exists(i =>
      not(s.welcome_events[i].confirmed_link) and not(s.welcome_events[i].has_devices) and
      s.welcome_events[i].outcome == "accepted_omission_allowed")

  // P-SETUP-LIFETIME-01. group-setup.md L54-L62, L58-L62.
  val P_SETUP_LIFETIME_01 = and {
    s.groups.keys().forall(gid => {
      val g = s.groups.get(gid)
      and {
        g.app_components.contains(AdminPolicy),
        g.dictionary.contains(AdminPolicy),
        g.admin_entry,
        g.app_components.contains(AccountProofV2) or g.app_components.contains(AccountProofV3),
        g.v3_ever implies g.app_components.contains(AccountProofV3),
        g.proof_required.size() > 0,
        g.proof_required.subseteq(g.app_components),
        g.leaves.indices().forall(i =>
          g.proof_required.subseteq(g.leaves[i].advertised_proofs) and
          g.proof_required.subseteq(g.leaves[i].valid_proofs)),
        g.admins.size() > 0
      }
    }),
    s.update_events.indices().forall(i => {
      val e = s.update_events[i]
      and {
        Set(1, 2, 3, 4).contains(e.change_id) implies e.outcome == "rejected",
        e.change_id == 5 implies e.outcome == "accepted"
      }
    })
  }

  val NV_P_SETUP_LIFETIME_01 =
    s.groups.keys().filter(gid => s.groups.get(gid).v3_ever).size() > 0

  val NV_P_SETUP_LIFETIME_01_DROP_V3 =
    s.update_events.indices().exists(i =>
      s.update_events[i].change_id == 1 and s.update_events[i].outcome == "rejected")

  val NV_P_SETUP_LIFETIME_01_DROP_PROOF =
    s.update_events.indices().exists(i =>
      s.update_events[i].change_id == 2 and s.update_events[i].outcome == "rejected")

  val NV_P_SETUP_LIFETIME_01_DROP_ADMIN =
    s.update_events.indices().exists(i =>
      s.update_events[i].change_id == 3 and s.update_events[i].outcome == "rejected")

  val NV_P_SETUP_LIFETIME_01_BAD_MEMBER_PROOF =
    s.update_events.indices().exists(i =>
      s.update_events[i].change_id == 4 and s.update_events[i].outcome == "rejected")

  val NV_P_SETUP_LIFETIME_01_VALID = 
    s.update_events.indices().exists(i =>
      s.update_events[i].change_id == 5 and s.update_events[i].outcome == "accepted")

  // P-SETUP-ADMIN-01. group-setup.md L75-L76, L128-L130, L152-L153, L155.
  val P_SETUP_ADMIN_01 = and {
    s.creation_events.indices().forall(i => {
      val e = s.creation_events[i]
      (e.outcome == "accepted") implies (
        e.admins.contains(e.cfg.creator_account) and e.admins.size() > 0 and e.admins.subseteq(e.initial_members))
    }),
    s.groups.keys().forall(gid => {
      val g = s.groups.get(gid)
      g.admins.size() > 0 and g.admins.subseteq(g.members)
    }),
    s.admin_events.indices().forall(i => {
      val e = s.admin_events[i]
      and {
        (e.outcome == "accepted") implies e.admins_after.size() > 0,
        (e.kind == "component_setting_update" and e.outcome == "accepted") implies e.actor_is_admin,
        (e.kind == "component_setting_update" and not(e.actor_is_admin)) implies e.outcome == "rejected",
        (e.kind == "self_update" and e.outcome == "accepted") implies not(e.settings_changed),
        (e.kind == "self_remove_only" and not(e.actor_is_admin)) implies e.outcome == "accepted",
        (e.kind == "self_remove_only" and e.actor_is_admin) implies e.outcome == "rejected",
        (e.kind == "same_account_device" and e.group_requires_devices and not(e.actor_is_admin)) implies e.outcome == "accepted",
        (e.kind == "same_account_device" and e.group_requires_devices) implies not(e.settings_changed),
        (e.kind == "same_account_device" and not(e.group_requires_devices) and not(e.actor_is_admin)) implies e.outcome == "rejected",
        (e.kind == "admin_step_down" or e.kind == "admin_policy_step_down") implies (
          (e.outcome == "accepted" implies (e.actor_is_admin and e.admins_after.size() > 0)) and
          (e.admins_after.size() == 0 implies e.outcome == "rejected")),
        e.settings_changed implies e.kind == "component_setting_update"
      }
    })
  }

  val NV_P_SETUP_ADMIN_01 =
    s.admin_events.indices().exists(i =>
      s.admin_events[i].kind == "component_setting_update" and s.admin_events[i].outcome == "accepted")

  val NV_P_SETUP_ADMIN_01_CREATE =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and
      s.creation_events[i].admins.contains(s.creation_events[i].cfg.creator_account) and
      s.creation_events[i].admins.size() >= 2)

  val NV_P_SETUP_ADMIN_01_GATED_REJECT =
    s.admin_events.indices().exists(i =>
      s.admin_events[i].kind == "component_setting_update" and
      not(s.admin_events[i].actor_is_admin) and s.admin_events[i].outcome == "rejected")

  val NV_P_SETUP_ADMIN_01_STEPDOWN_ACCEPT =
    s.admin_events.indices().exists(i =>
      (s.admin_events[i].kind == "admin_step_down" or s.admin_events[i].kind == "admin_policy_step_down") and
      s.admin_events[i].outcome == "accepted")

  val NV_P_SETUP_ADMIN_01_NO_ADMIN_REJECT =
    s.admin_events.indices().exists(i =>
      (s.admin_events[i].kind == "admin_step_down" or s.admin_events[i].kind == "admin_policy_step_down") and
      s.admin_events[i].outcome == "rejected" and s.admin_events[i].admins_after.size() == 0)

  val NV_P_SETUP_ADMIN_01_SELFREMOVE_ADMIN =
    s.admin_events.indices().exists(i =>
      s.admin_events[i].kind == "self_remove_only" and s.admin_events[i].actor_is_admin and
      s.admin_events[i].outcome == "rejected")

  val NV_P_SETUP_ADMIN_01_SELFREMOVE_MEMBER =
    s.admin_events.indices().exists(i =>
      s.admin_events[i].kind == "self_remove_only" and not(s.admin_events[i].actor_is_admin) and
      s.admin_events[i].outcome == "accepted")

  val NV_P_SETUP_ADMIN_01_SAME_ACCOUNT =
    s.admin_events.indices().exists(i =>
      s.admin_events[i].kind == "same_account_device" and s.admin_events[i].group_requires_devices and
      not(s.admin_events[i].actor_is_admin) and s.admin_events[i].outcome == "accepted")

  // P-SETUP-CIPHER-01. group-setup.md L84-L98.
  val P_SETUP_CIPHER_01 = s.creation_events.indices().forall(i => {
    val e = s.creation_events[i]
    val expected = expectedSuite(e.cfg)
    and {
      (e.outcome == "accepted") implies and {
        e.selected_suite == expected,
        e.founding_kp_suites == Set(expected),
        e.founding_kp_suites.size() == 1,
        e.excluded == expectedExcluded(e.cfg),
        e.cfg.device_group implies (e.cfg.device_group_confirmed_kp and e.cfg.device_group_link_profile and e.selected_suite == e.cfg.device_group_suite),
        (not(e.cfg.device_group) and e.cfg.pinned_suite != "") implies e.selected_suite == e.cfg.pinned_suite,
        (not(e.cfg.device_group) and e.cfg.pinned_suite == "" and e.cfg.invitees.length() == 0) implies e.selected_suite == Suite0001,
        e.cfg.invitees.indices().forall(j =>
          not(e.excluded.contains(e.cfg.invitees[j].account)) implies e.cfg.invitees[j].suites.contains(e.selected_suite)),
        e.cfg.invitees.indices().forall(j =>
          e.excluded.contains(e.cfg.invitees[j].account) implies not(e.cfg.invitees[j].suites.contains(e.selected_suite))),
        e.cfg.invite_policy == "reject" implies e.excluded.size() == 0
      },
      (e.reason == "incompatible_invitee") implies (
        e.outcome == "rejected" and e.cfg.invite_policy == "reject" and expectedExcluded(e.cfg).size() > 0)
    }
  })

  val NV_P_SETUP_CIPHER_01 =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].cfg.invitees.length() > 0 and
      s.creation_events[i].selected_suite == SuiteTop)

  val NV_P_SETUP_CIPHER_01_PINNED =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and not(s.creation_events[i].cfg.device_group) and
      s.creation_events[i].cfg.pinned_suite != "")

  val NV_P_SETUP_CIPHER_01_DEVICE =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].cfg.device_group)

  val NV_P_SETUP_CIPHER_01_ONE =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].cfg.invitees.length() == 0)

  val NV_P_SETUP_CIPHER_01_EXCLUDED =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].excluded.size() > 0)

  val NV_P_SETUP_CIPHER_01_INCOMPAT_REJECT =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "rejected" and s.creation_events[i].reason == "incompatible_invitee")

  // P-SETUP-COMPONENTS-01. group-setup.md L101-L114.
  val P_SETUP_COMPONENTS_01 = s.creation_events.indices().forall(i => {
    val e = s.creation_events[i]
    and {
      (e.outcome == "accepted") implies and {
        e.app_components.contains(LifecycleComponent),
        not(e.app_components.contains(AgentQuic)),
        e.cfg.transport_requires_routing implies (e.app_components.contains(RoutingComponent) and e.dictionary.contains(RoutingComponent)),
        e.cfg.human_profile implies (e.app_components.contains(ProfileComponent) and e.dictionary.contains(ProfileComponent)),
        e.cfg.image_kind == "blossom" implies (e.app_components.contains(BlossomImage) and e.dictionary.contains(BlossomImage)),
        e.cfg.image_kind == "url" implies (e.app_components.contains(AvatarUrl) and e.dictionary.contains(AvatarUrl)),
        e.cfg.disappearing implies (e.app_components.contains(MessageRetention) and e.dictionary.contains(MessageRetention)),
        (e.cfg.media_profile or e.cfg.include_media) implies (e.app_components.contains(EncryptedMediaV2) and e.dictionary.contains(EncryptedMediaV2))
      },
      e.cfg.include_retired implies (e.outcome == "rejected" and e.reason == "retired_component")
    }
  })

  val NV_P_SETUP_COMPONENTS_01 =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].cfg.transport_requires_routing and
      s.creation_events[i].cfg.human_profile and s.creation_events[i].cfg.disappearing and
      s.creation_events[i].app_components.contains(RoutingComponent) and
      s.creation_events[i].app_components.contains(ProfileComponent) and
      s.creation_events[i].app_components.contains(MessageRetention) and
      s.creation_events[i].app_components.contains(EncryptedMediaV2) and
      s.creation_events[i].app_components.contains(BlossomImage))

  val NV_P_SETUP_COMPONENTS_01_AVATAR =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and s.creation_events[i].cfg.image_kind == "url" and
      s.creation_events[i].app_components.contains(AvatarUrl))

  val NV_P_SETUP_COMPONENTS_01_OMIT_MEDIA =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "accepted" and not(s.creation_events[i].cfg.media_profile) and
      not(s.creation_events[i].cfg.include_media) and
      not(s.creation_events[i].app_components.contains(EncryptedMediaV2)))

  val NV_P_SETUP_COMPONENTS_01_RETIRED =
    s.creation_events.indices().exists(i =>
      s.creation_events[i].outcome == "rejected" and s.creation_events[i].reason == "retired_component")

  // P-SETUP-REQCAP-01. group-setup.md L135-L145.
  val P_SETUP_REQCAP_01 = s.reqcap_events.indices().forall(i => {
    val e = s.reqcap_events[i]
    and {
      (e.stage == "proposal" and e.outcome == "accepted") implies e.actor_is_admin,
      (e.stage == "commit" and e.outcome == "accepted") implies e.actor_is_admin,
      ((e.stage == "proposal" or e.stage == "commit") and not(e.actor_is_admin)) implies e.outcome == "rejected",
      (e.stage == "apply" and e.outcome == "accepted") implies (e.published and e.applied_context_change),
      e.applied_context_change implies (e.stage == "apply" and e.outcome == "accepted" and e.published),
      (e.stage == "apply" and not(e.published)) implies e.outcome == "rejected"
    }
  })

  val NV_P_SETUP_REQCAP_01 =
    s.reqcap_events.indices().exists(i =>
      s.reqcap_events[i].stage == "apply" and s.reqcap_events[i].outcome == "accepted" and
      s.reqcap_events[i].published)

  val NV_P_SETUP_REQCAP_01_PROPOSAL_DENIED =
    s.reqcap_events.indices().exists(i =>
      s.reqcap_events[i].stage == "proposal" and not(s.reqcap_events[i].actor_is_admin) and
      s.reqcap_events[i].outcome == "rejected")

  val NV_P_SETUP_REQCAP_01_COMMIT_DENIED =
    s.reqcap_events.indices().exists(i =>
      s.reqcap_events[i].stage == "commit" and not(s.reqcap_events[i].actor_is_admin) and
      s.reqcap_events[i].outcome == "rejected")

  val NV_P_SETUP_REQCAP_01_APPLY_UNPUBLISHED =
    s.reqcap_events.indices().exists(i =>
      s.reqcap_events[i].stage == "apply" and not(s.reqcap_events[i].published) and
      s.reqcap_events[i].outcome == "rejected")

  val NV_P_SETUP_REQCAP_01_REQ_ADMIN_ACCEPT =
    s.reqcap_events.indices().exists(i =>
      (s.reqcap_events[i].stage == "proposal" or s.reqcap_events[i].stage == "commit") and
      s.reqcap_events[i].actor_is_admin and s.reqcap_events[i].outcome == "accepted")

  // Witnesses.
  run PropertyWitness_P_SETUP_FEATURES_01 = init
    .then(createGroup(0))
    .then(createGroup(6))
    .expect(P_SETUP_FEATURES_01 and NV_P_SETUP_FEATURES_01 and NV_P_SETUP_FEATURES_01_REJECT and
      s.creation_events.length() == 2 and s.creation_events[0].outcome == "accepted" and
      s.creation_events[1].outcome == "rejected" and s.creation_events[1].reason == "feature_unsupported")

  run PropertyWitness_P_SETUP_AUTHSTATE_01 = init
    .then(applySetting("authenticated_group_state", "disappearing", "on"))
    .then(applySetting("local_ui_preference", "media", "on"))
    .then(applySetting("observed_delivery", "admin_policy", "off"))
    .then(applySetting("cached_transport", "media", "off"))
    .expect(P_SETUP_AUTHSTATE_01 and NV_P_SETUP_AUTHSTATE_01 and NV_P_SETUP_AUTHSTATE_01_LOCAL and
      NV_P_SETUP_AUTHSTATE_01_DELIVERY and NV_P_SETUP_AUTHSTATE_01_CACHED and
      s.setting_events.length() == 4 and s.applied_settings == List("on"))

  run PropertyWitness_P_SETUP_CONTEXT_01 = init
    .then(createGroup(0))
    .then(createGroup(1))
    .expect(P_SETUP_CONTEXT_01 and NV_P_SETUP_CONTEXT_01 and NV_P_SETUP_CONTEXT_01_V2_URL and
      NV_P_SETUP_CONTEXT_01_EXT and s.creation_events.length() == 2 and
      s.creation_events[0].outcome == "accepted" and s.creation_events[1].outcome == "accepted")

  run PropertyWitness_P_SETUP_PROOF_PREF_01 = init
    .then(createGroup(0))
    .then(createGroup(1))
    .expect(P_SETUP_PROOF_PREF_01 and NV_P_SETUP_PROOF_PREF_01 and NV_P_SETUP_PROOF_PREF_01_FALLBACK and
      s.creation_events[0].app_components.contains(AccountProofV3) and
      s.creation_events[1].app_components.contains(AccountProofV2))

  run PropertyWitness_P_SETUP_LIFECYCLE_01 = init
    .then(createGroup(0))
    .expect(P_SETUP_LIFECYCLE_01 and NV_P_SETUP_LIFECYCLE_01 and NV_P_SETUP_LIFECYCLE_01_GROUP and
      s.groups.get(1).lifecycle_state == "active" and s.groups.get(1).lifecycle_component)

  run PropertyWitness_P_SETUP_DEVICES_01 = init
    .then(createGroup(0))
    .then(createGroup(1))
    .then(processWelcome(true, false))
    .then(processWelcome(false, false))
    .then(processWelcome(true, true))
    .expect(P_SETUP_DEVICES_01 and NV_P_SETUP_DEVICES_01 and NV_P_SETUP_DEVICES_01_OMIT and
      NV_P_SETUP_DEVICES_01_JOIN_REJECT and NV_P_SETUP_DEVICES_01_JOIN_ALLOW and
      s.creation_events[0].app_components.contains(AccountDevices) and
      not(s.creation_events[1].app_components.contains(AccountDevices)) and
      s.welcome_events[0].outcome == "rejected" and s.welcome_events[1].outcome == "accepted_omission_allowed")

  run PropertyWitness_P_SETUP_LIFETIME_01 = init
    .then(createGroup(0))
    .then(attemptAppComponentsUpdate(1, 1))
    .then(attemptAppComponentsUpdate(1, 2))
    .then(attemptAppComponentsUpdate(1, 3))
    .then(attemptAppComponentsUpdate(1, 4))
    .then(attemptAppComponentsUpdate(1, 5))
    .expect(P_SETUP_LIFETIME_01 and NV_P_SETUP_LIFETIME_01 and NV_P_SETUP_LIFETIME_01_DROP_V3 and
      NV_P_SETUP_LIFETIME_01_DROP_PROOF and NV_P_SETUP_LIFETIME_01_DROP_ADMIN and
      NV_P_SETUP_LIFETIME_01_BAD_MEMBER_PROOF and NV_P_SETUP_LIFETIME_01_VALID and
      s.update_events.length() == 5 and s.update_events[0].outcome == "rejected" and
      s.update_events[4].outcome == "accepted" and
      s.groups.get(1).app_components.contains(AccountProofV3))

  run PropertyWitness_P_SETUP_ADMIN_01 = init
    .then(createGroup(0))
    .then(attemptAdminUpdate(1, "component_setting_update", "a2"))
    .then(attemptAdminUpdate(1, "component_setting_update", "a1"))
    .then(attemptAdminUpdate(1, "admin_policy_step_down", "a0"))
    .then(attemptAdminUpdate(1, "admin_policy_step_down", "a1"))
    .then(attemptAdminUpdate(1, "self_remove_only", "a1"))
    .then(attemptAdminUpdate(1, "self_remove_only", "a2"))
    .then(attemptAdminUpdate(1, "same_account_device", "a2"))
    .then(attemptAdminUpdate(1, "self_update", "a2"))
    .expect(P_SETUP_ADMIN_01 and NV_P_SETUP_ADMIN_01 and NV_P_SETUP_ADMIN_01_CREATE and
      NV_P_SETUP_ADMIN_01_GATED_REJECT and NV_P_SETUP_ADMIN_01_STEPDOWN_ACCEPT and
      NV_P_SETUP_ADMIN_01_NO_ADMIN_REJECT and NV_P_SETUP_ADMIN_01_SELFREMOVE_ADMIN and
      NV_P_SETUP_ADMIN_01_SELFREMOVE_MEMBER and NV_P_SETUP_ADMIN_01_SAME_ACCOUNT and
      s.groups.get(1).admins == Set("a1") and s.admin_events.length() == 8 and
      s.admin_events[2].outcome == "accepted" and s.admin_events[3].outcome == "rejected")

  run PropertyWitness_P_SETUP_CIPHER_01 = init
    .then(createGroup(0))
    .then(createGroup(2))
    .then(createGroup(3))
    .then(createGroup(4))
    .then(createGroup(7))
    .then(createGroup(8))
    .expect(P_SETUP_CIPHER_01 and NV_P_SETUP_CIPHER_01 and NV_P_SETUP_CIPHER_01_PINNED and
      NV_P_SETUP_CIPHER_01_DEVICE and NV_P_SETUP_CIPHER_01_ONE and NV_P_SETUP_CIPHER_01_EXCLUDED and
      NV_P_SETUP_CIPHER_01_INCOMPAT_REJECT and
      s.creation_events[0].selected_suite == SuiteTop and
      s.creation_events[1].selected_suite == Suite0001 and
      s.creation_events[2].selected_suite == SuiteHigh and
      s.creation_events[3].selected_suite == SuiteTop and
      s.creation_events[4].excluded == Set("a2") and s.creation_events[5].outcome == "rejected")

  run PropertyWitness_P_SETUP_COMPONENTS_01 = init
    .then(createGroup(0))
    .then(createGroup(1))
    .then(createGroup(9))
    .then(createGroup(10))
    .expect(P_SETUP_COMPONENTS_01 and NV_P_SETUP_COMPONENTS_01 and NV_P_SETUP_COMPONENTS_01_AVATAR and
      NV_P_SETUP_COMPONENTS_01_OMIT_MEDIA and NV_P_SETUP_COMPONENTS_01_RETIRED and
      s.creation_events[2].outcome == "accepted" and
      not(s.creation_events[2].app_components.contains(EncryptedMediaV2)) and
      s.creation_events[3].outcome == "rejected" and
      s.creation_events[3].reason == "retired_component" and s.creation_events[3].cfg.include_retired)

  run PropertyWitness_P_SETUP_REQCAP_01 = init
    .then(createGroup(0))
    .then(attemptReqCapStage(1, "proposal", "a0", false))
    .then(attemptReqCapStage(1, "proposal", "a2", false))
    .then(attemptReqCapStage(1, "commit", "a2", false))
    .then(attemptReqCapStage(1, "commit", "a0", false))
    .then(attemptReqCapStage(1, "apply", "a2", false))
    .then(attemptReqCapStage(1, "apply", "a2", true))
    .expect(P_SETUP_REQCAP_01 and NV_P_SETUP_REQCAP_01 and NV_P_SETUP_REQCAP_01_PROPOSAL_DENIED and
      NV_P_SETUP_REQCAP_01_COMMIT_DENIED and NV_P_SETUP_REQCAP_01_APPLY_UNPUBLISHED and
      NV_P_SETUP_REQCAP_01_REQ_ADMIN_ACCEPT and s.reqcap_events.length() == 6 and
      s.reqcap_events[4].outcome == "rejected" and s.reqcap_events[5].outcome == "accepted" and
      s.groups.get(1).context_change_count == 1 and not(s.groups.get(1).pending_context_change))
}
