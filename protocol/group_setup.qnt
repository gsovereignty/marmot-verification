// Group construction, signed settings, ciphersuite and proof selection,
// component selection, lifetime invariants, admin policy, required capability
// changes, device-link Welcome refusal and group-setting authentication.
// Upstream: protocol-core/group-setup.md.
module group_setup {
  import types.* from "./types"

  pure val AdminPolicy = "0x8003"
  pure val AccountProofV2 = "0x8009"
  pure val AccountProofV3 = "0x8011"
  pure val LifecycleComponent = "0x800c"
  pure val AccountDevices = "0x800d"
  pure val AgentQuic = "0x8006"
  pure val RoutingComponent = "0x8004"
  pure val ProfileComponent = "0x8001"
  pure val BlossomImage = "0x8002"
  pure val AvatarUrl = "0x8007"
  pure val MessageRetention = "0x8005"
  pure val EncryptedMediaV2 = "0x800b"
  pure val AppDataUpdate = "0x0008"

  pure val Suite0001 = "0x0001"
  pure val SuiteHigh = "0x0002"
  pure val SuiteTop = "0x0003"
  pure val CipherSuites = Set(Suite0001, SuiteHigh, SuiteTop)

  pure val SettingSources = Set("authenticated_group_state", "local_ui_preference", "observed_delivery", "cached_transport")

  pure def suiteRank(s: str): int =
    if (s == SuiteTop) 3 else if (s == SuiteHigh) 2 else if (s == Suite0001) 1 else 0

  type Invitee = {
    account: str,
    suites: Set[str],
    features: Set[str],
    advertises_v2: bool,
    proof_v2_valid: bool,
    advertises_v3: bool,
    proof_v3_valid: bool
  }

  type Creation = {
    id: int,
    creator_account: str,
    required_features: Set[str],
    creator_features: Set[str],
    creator_suites: Set[str],
    pinned_suite: str,
    device_group: bool,
    device_group_confirmed_kp: bool,
    device_group_link_profile: bool,
    device_group_suite: str,
    invitees: List[Invitee],
    invite_policy: str,
    creator_v2_advertises: bool,
    creator_v2_proof_valid: bool,
    creator_v3_advertises: bool,
    creator_v3_proof_valid: bool,
    creator_supports_devices: bool,
    creator_leaf_devices: bool,
    founding_kp_devices: bool,
    transport_requires_routing: bool,
    human_profile: bool,
    image_kind: str,
    disappearing: bool,
    media_profile: bool,
    include_media: bool,
    include_retired: bool,
    current_profile: bool,
    capability_0008_ok: bool,
    requested_admins: Set[str]
  }

  type MemberLeaf = {
    account: str,
    advertised_proofs: Set[str],
    valid_proofs: Set[str],
    advertises_0008: bool
  }

  type CreateEvent = {
    cfg: Creation,
    outcome: str,
    reason: str,
    selected_suite: str,
    excluded: Set[str],
    founding_kp_suites: Set[str],
    initial_members: Set[str],
    proof_components: Set[str],
    app_components: Set[str],
    dictionary: Set[str],
    extensions: Set[str],
    required_proposals: Set[str],
    lifecycle_component: bool,
    lifecycle_state: str,
    admins: Set[str],
    member_caps_0008: bool,
    kp_caps_0008: bool,
    group_id: int
  }

  type GroupRecord = {
    id: int,
    extensions: Set[str],
    dictionary: Set[str],
    app_components: Set[str],
    required_proposals: Set[str],
    lifecycle_component: bool,
    lifecycle_state: str,
    admin_entry: bool,
    admins: Set[str],
    members: Set[str],
    leaves: List[MemberLeaf],
    proof_required: Set[str],
    v3_ever: bool,
    current_profile: bool,
    member_caps_0008: bool,
    kp_caps_0008: bool,
    pending_context_change: bool,
    context_change_count: int
  }

  type UpdateEvent = { group_id: int, change_id: int, outcome: str, reason: str }

  type AdminEvent = {
    kind: str,
    group_id: int,
    actor: str,
    actor_is_admin: bool,
    settings_changed: bool,
    group_requires_devices: bool,
    outcome: str,
    reason: str,
    admins_after: Set[str]
  }

  type ReqCapEvent = {
    group_id: int,
    stage: str,
    actor: str,
    actor_is_admin: bool,
    published: bool,
    outcome: str,
    reason: str,
    applied_context_change: bool
  }

  type WelcomeEvent = { confirmed_link: bool, has_devices: bool, outcome: str }
  type SettingEvent = { source: str, key: str, accepted: bool }

  type SetupState = {
    creation_events: List[CreateEvent],
    groups: int -> GroupRecord,
    update_events: List[UpdateEvent],
    admin_events: List[AdminEvent],
    reqcap_events: List[ReqCapEvent],
    welcome_events: List[WelcomeEvent],
    setting_events: List[SettingEvent],
    applied_settings: List[str]
  }

  var s: SetupState

  pure def okInvitee(account: str, suites: Set[str]): Invitee = {
    account: account, suites: suites, features: Set("feat-basic"),
    advertises_v2: true, proof_v2_valid: true, advertises_v3: true, proof_v3_valid: true
  }

  pure def v3MissingInvitee(account: str, suites: Set[str]): Invitee =
    okInvitee(account, suites).with("advertises_v3", false).with("proof_v3_valid", false)

  pure def invalidV2Invitee(account: str, suites: Set[str]): Invitee =
    okInvitee(account, suites).with("proof_v2_valid", false)
      .with("advertises_v3", false).with("proof_v3_valid", false)

  pure def baseConfig(id: int): Creation = {
    id: id, creator_account: "a0", required_features: Set("feat-basic"), creator_features: Set("feat-basic"),
    creator_suites: Set(Suite0001, SuiteHigh, SuiteTop), pinned_suite: "",
    device_group: false, device_group_confirmed_kp: true, device_group_link_profile: true, device_group_suite: Suite0001,
    invitees: List(), invite_policy: "exclude",
    creator_v2_advertises: true, creator_v2_proof_valid: true,
    creator_v3_advertises: true, creator_v3_proof_valid: true,
    creator_supports_devices: false, creator_leaf_devices: false, founding_kp_devices: false,
    transport_requires_routing: false, human_profile: false, image_kind: "none",
    disappearing: false, media_profile: false, include_media: false, include_retired: false,
    current_profile: true, capability_0008_ok: true, requested_admins: Set("a0")
  }

  pure val CreationConfigs: List[Creation] = List(
    // 0: full current-profile founding group, two invitees, v3 proofs, media required,
    // blossom image, routing, profile, disappearing, account devices, two admins.
    baseConfig(1)
      .with("invitees", List(okInvitee("a1", Set(Suite0001, SuiteHigh, SuiteTop)), okInvitee("a2", Set(Suite0001, SuiteHigh, SuiteTop))))
      .with("creator_supports_devices", true).with("creator_leaf_devices", true).with("founding_kp_devices", true)
      .with("transport_requires_routing", true).with("human_profile", true).with("image_kind", "blossom")
      .with("disappearing", true).with("media_profile", true).with("include_media", false)
      .with("requested_admins", Set("a0", "a1")),
    // 1: fallback v2 proof, plain-URL avatar, devices omitted because not on creator leaf.
    baseConfig(2)
      .with("invitees", List(v3MissingInvitee("a1", Set(Suite0001)), v3MissingInvitee("a2", Set(Suite0001))))
      .with("creator_supports_devices", true).with("creator_leaf_devices", false)
      .with("human_profile", true).with("image_kind", "url"),
    // 2: one-member creation with no feature pin selects 0x0001.
    baseConfig(3)
      .with("creator_supports_devices", true).with("creator_leaf_devices", true).with("founding_kp_devices", true),
    // 3: pinned suite overrides preference.
    baseConfig(4)
      .with("invitees", List(okInvitee("a1", Set(Suite0001, SuiteHigh, SuiteTop))))
      .with("pinned_suite", SuiteHigh).with("human_profile", true),
    // 4: device group uses link profile and exact confirmed KeyPackage suite.
    baseConfig(5)
      .with("invitees", List(okInvitee("a1", Set(Suite0001, SuiteHigh, SuiteTop))))
      .with("device_group", true).with("device_group_confirmed_kp", true)
      .with("device_group_link_profile", true).with("device_group_suite", SuiteTop),
    // 5: device group missing link profile is rejected.
    baseConfig(6)
      .with("invitees", List(okInvitee("a1", Set(Suite0001, SuiteHigh, SuiteTop))))
      .with("device_group", true).with("device_group_confirmed_kp", true)
      .with("device_group_link_profile", false).with("device_group_suite", SuiteTop),
    // 6: required feature not supported by the creator is rejected.
    baseConfig(7)
      .with("invitees", List(okInvitee("a1", Set(Suite0001, SuiteHigh, SuiteTop))))
      .with("required_features", Set("feat-missing")),
    // 7: no single suite covers all invitees; 0x0001 fallback excludes a2.
    baseConfig(8)
      .with("invitees", List(okInvitee("a1", Set(Suite0001, SuiteHigh)), okInvitee("a2", Set(SuiteTop))))
      .with("invite_policy", "exclude"),
    // 8: same incompatible invitees with reject policy are rejected.
    baseConfig(9)
      .with("invitees", List(okInvitee("a1", Set(Suite0001, SuiteHigh)), okInvitee("a2", Set(SuiteTop))))
      .with("invite_policy", "reject"),
    // 9: non-media group may omit encrypted-media.v2.
    baseConfig(10)
      .with("invitees", List(okInvitee("a1", Set(Suite0001, SuiteHigh, SuiteTop))))
      .with("media_profile", false).with("include_media", false),
    // 10: retired component cannot be included in creation.
    baseConfig(11)
      .with("invitees", List(okInvitee("a1", Set(Suite0001, SuiteHigh, SuiteTop))))
      .with("include_retired", true),
    // 11: required proof is invalid for a member.
    baseConfig(12)
      .with("invitees", List(invalidV2Invitee("a1", Set(Suite0001, SuiteHigh, SuiteTop))))
      .with("creator_v3_advertises", false).with("creator_v3_proof_valid", false),
    // 12: current-profile group whose capability list omits 0x0008.
    baseConfig(13)
      .with("invitees", List(okInvitee("a1", Set(Suite0001, SuiteHigh, SuiteTop))))
      .with("current_profile", true).with("capability_0008_ok", false)
  )

  pure def selectedSuiteRule(cfg: Creation): str =
    if (cfg.device_group) cfg.device_group_suite
    else if (cfg.pinned_suite != "") cfg.pinned_suite
    else if (cfg.invitees.length() == 0) Suite0001
    else {
      val covering = CipherSuites.filter(su =>
        cfg.creator_suites.contains(su) and
        cfg.invitees.indices().forall(i => cfg.invitees[i].suites.contains(su)))
      if (covering.size() == 0) Suite0001
      else covering.fold(Suite0001, (acc, su) => if (suiteRank(su) > suiteRank(acc)) su else acc)
    }

  pure def excludedRule(cfg: Creation, suite: str): Set[str] =
    cfg.invitees.indices().fold(Set(), (acc, i) =>
      if (cfg.invitees[i].suites.contains(suite)) acc else acc.union(Set(cfg.invitees[i].account)))

  pure def includedRule(cfg: Creation, excluded: Set[str]): Set[str] =
    cfg.invitees.indices().fold(Set(), (acc, i) =>
      if (excluded.contains(cfg.invitees[i].account)) acc else acc.union(Set(cfg.invitees[i].account)))

  pure def featuresOkRule(cfg: Creation, excluded: Set[str]): bool =
    cfg.required_features.subseteq(cfg.creator_features) and
    cfg.invitees.indices().forall(i =>
      excluded.contains(cfg.invitees[i].account) or cfg.required_features.subseteq(cfg.invitees[i].features))

  pure def v3PreferredRule(cfg: Creation, excluded: Set[str]): bool =
    cfg.creator_v3_advertises and cfg.creator_v3_proof_valid and
    cfg.invitees.indices().forall(i =>
      excluded.contains(cfg.invitees[i].account) or
        (cfg.invitees[i].advertises_v3 and cfg.invitees[i].proof_v3_valid))

  pure def proofComponentsRule(cfg: Creation, excluded: Set[str]): Set[str] =
    if (v3PreferredRule(cfg, excluded)) Set(AccountProofV3) else Set(AccountProofV2)

  pure def proofValidRule(cfg: Creation, excluded: Set[str], comps: Set[str]): bool = {
    val needV2 = comps.contains(AccountProofV2)
    val needV3 = comps.contains(AccountProofV3)
    val creatorOk =
      (not(needV2) or (cfg.creator_v2_advertises and cfg.creator_v2_proof_valid)) and
      (not(needV3) or (cfg.creator_v3_advertises and cfg.creator_v3_proof_valid))
    val inviteesOk = cfg.invitees.indices().forall(i =>
      excluded.contains(cfg.invitees[i].account) or
      ((not(needV2) or (cfg.invitees[i].advertises_v2 and cfg.invitees[i].proof_v2_valid)) and
       (not(needV3) or (cfg.invitees[i].advertises_v3 and cfg.invitees[i].proof_v3_valid))))
    creatorOk and inviteesOk
  }

  pure def hasMediaRule(cfg: Creation): bool = cfg.media_profile or cfg.include_media

  pure def imagesRule(cfg: Creation): Set[str] =
    if (cfg.image_kind == "blossom") Set(BlossomImage)
    else if (cfg.image_kind == "url") Set(AvatarUrl)
    else Set()

  pure def appComponentsRule(cfg: Creation, proofComps: Set[str]): Set[str] =
    Set(AdminPolicy, LifecycleComponent).union(proofComps)
      .union(if (cfg.creator_supports_devices and cfg.creator_leaf_devices and cfg.founding_kp_devices) Set(AccountDevices) else Set())
      .union(if (cfg.transport_requires_routing) Set(RoutingComponent) else Set())
      .union(if (cfg.human_profile) Set(ProfileComponent) else Set())
      .union(imagesRule(cfg))
      .union(if (cfg.disappearing) Set(MessageRetention) else Set())
      .union(if (hasMediaRule(cfg)) Set(EncryptedMediaV2) else Set())

  pure def dictionaryRule(cfg: Creation): Set[str] =
    Set(AdminPolicy, LifecycleComponent)
      .union(if (cfg.transport_requires_routing) Set(RoutingComponent) else Set())
      .union(if (cfg.human_profile) Set(ProfileComponent) else Set())
      .union(imagesRule(cfg))
      .union(if (cfg.disappearing) Set(MessageRetention) else Set())
      .union(if (hasMediaRule(cfg)) Set(EncryptedMediaV2) else Set())

  pure def adminsRule(cfg: Creation): Set[str] =
    cfg.requested_admins.union(Set(cfg.creator_account))

  pure def leavesRule(cfg: Creation, initialMembers: Set[str], proofComps: Set[str], caps: bool): List[MemberLeaf] =
    List("a0", "a1", "a2").foldl(List(), (acc, acct) =>
      if (initialMembers.contains(acct))
        acc.append({ account: acct, advertised_proofs: proofComps, valid_proofs: proofComps, advertises_0008: caps })
      else acc)

  pure def defaultGroup: GroupRecord = {
    id: 0, extensions: Set(), dictionary: Set(), app_components: Set(), required_proposals: Set(),
    lifecycle_component: false, lifecycle_state: "", admin_entry: false, admins: Set(), members: Set(),
    leaves: List(), proof_required: Set(), v3_ever: false, current_profile: false,
    member_caps_0008: false, kp_caps_0008: false, pending_context_change: false, context_change_count: 0
  }

  pure def groupAt(st: SetupState, gid: int): GroupRecord =
    if (st.groups.keys().contains(gid)) st.groups.get(gid) else defaultGroup

  action init = all {
    s' = {
      creation_events: List(), groups: Map(), update_events: List(), admin_events: List(),
      reqcap_events: List(), welcome_events: List(), setting_events: List(), applied_settings: List()
    }
  }

  action createGroup(cfgIndex: int): bool = {
    val cfg = CreationConfigs[cfgIndex]
    val suite = selectedSuiteRule(cfg)
    val excluded = excludedRule(cfg, suite)
    val initialMembers = includedRule(cfg, excluded).union(Set(cfg.creator_account))
    val proofComps = proofComponentsRule(cfg, excluded)
    val admins0 = adminsRule(cfg)
    val reason =
      if (cfg.include_retired) "retired_component"
      else if (cfg.device_group and not(cfg.device_group_confirmed_kp and cfg.device_group_link_profile)) "device_group_profile"
      else if (not(CipherSuites.contains(suite)) or not(cfg.creator_suites.contains(suite))) "suite_unavailable"
      else if (cfg.invite_policy == "reject" and excluded.size() > 0) "incompatible_invitee"
      else if (not(featuresOkRule(cfg, excluded))) "feature_unsupported"
      else if (not(proofValidRule(cfg, excluded, proofComps))) "proof_invalid"
      else if (cfg.current_profile and not(cfg.capability_0008_ok)) "missing_app_data_update"
      else if (admins0.size() == 0 or not(admins0.subseteq(initialMembers))) "admin_not_member"
      else ""
    val accepted = reason == ""
    val lcComp = true
    val lcState = "active"
    val caps = cfg.current_profile and cfg.capability_0008_ok
    val comps = if (cfg.include_retired) appComponentsRule(cfg, proofComps).union(Set(AgentQuic))
      else appComponentsRule(cfg, proofComps)
    val dict = dictionaryRule(cfg)
    val extensions = Set("required_capabilities", "app_data_dictionary")
    val proposals = if (cfg.current_profile) Set(AppDataUpdate) else Set()
    val event: CreateEvent = {
      cfg: cfg, outcome: if (accepted) "accepted" else "rejected", reason: reason,
      selected_suite: suite, excluded: excluded,
      founding_kp_suites: if (accepted) Set(suite) else Set(),
      initial_members: initialMembers, proof_components: proofComps,
      app_components: comps, dictionary: dict, extensions: extensions, required_proposals: proposals,
      lifecycle_component: lcComp, lifecycle_state: lcState, admins: admins0,
      member_caps_0008: caps, kp_caps_0008: caps, group_id: if (accepted) cfg.id else 0
    }
    val group: GroupRecord = {
      id: cfg.id, extensions: extensions, dictionary: dict, app_components: comps,
      required_proposals: proposals, lifecycle_component: lcComp, lifecycle_state: lcState,
      admin_entry: dict.contains(AdminPolicy), admins: admins0, members: initialMembers,
      leaves: leavesRule(cfg, initialMembers, proofComps, caps), proof_required: proofComps,
      v3_ever: proofComps.contains(AccountProofV3), current_profile: cfg.current_profile,
      member_caps_0008: caps, kp_caps_0008: caps, pending_context_change: false, context_change_count: 0
    }
    all {
      cfgIndex >= 0 and cfgIndex < CreationConfigs.length(),
      not(accepted and s.groups.keys().contains(cfg.id)),
      s' = if (accepted)
        s.with("creation_events", s.creation_events.append(event)).with("groups", s.groups.put(cfg.id, group))
      else s.with("creation_events", s.creation_events.append(event))
    }
  }

  action attemptAppComponentsUpdate(gid: int, changeId: int): bool = {
    val g = groupAt(s, gid)
    val outcome =
      if (changeId == 1) "rejected"
      else if (changeId == 2) "rejected"
      else if (changeId == 3) "rejected"
      else if (changeId == 4) "rejected"
      else "accepted"
    val reason =
      if (changeId == 1) "drop_v3"
      else if (changeId == 2) "no_account_proof"
      else if (changeId == 3) "no_admin_policy"
      else if (changeId == 4) "member_proof_invalid"
      else ""
    val updated =
      if (changeId == 1) g.with("app_components", g.app_components.exclude(Set(AccountProofV3)))
      else if (changeId == 2) g.with("app_components", g.app_components.exclude(Set(AccountProofV2, AccountProofV3)))
      else if (changeId == 3) g.with("app_components", g.app_components.exclude(Set(AdminPolicy)))
        .with("dictionary", g.dictionary.exclude(Set(AdminPolicy))).with("admin_entry", false)
      else if (changeId == 4) g.with("leaves", g.leaves.indices().fold(List(), (acc, i) =>
        if (i == 0) acc.append({ account: g.leaves[i].account, advertised_proofs: g.leaves[i].advertised_proofs, valid_proofs: Set(), advertises_0008: g.leaves[i].advertises_0008 })
        else acc.append(g.leaves[i])))
      else g.with("app_components", g.app_components.union(Set(MessageRetention)))
        .with("dictionary", g.dictionary.union(Set(MessageRetention)))
    val event: UpdateEvent = { group_id: gid, change_id: changeId, outcome: outcome, reason: reason }
    all {
      s.groups.keys().contains(gid),
      Set(1, 2, 3, 4, 5).contains(changeId),
      s' = s.with("update_events", s.update_events.append(event))
        .with("groups", s.groups.put(gid, if (outcome == "accepted") updated else g))
    }
  }

  action attemptAdminUpdate(gid: int, kind: str, actor: str): bool = {
    val g = groupAt(s, gid)
    val isAdmin = g.admins.contains(actor)
    val remaining = g.admins.exclude(Set(actor))
    val outcome =
      if (kind == "component_setting_update")
        if (isAdmin) "accepted" else "rejected"
      else if (kind == "self_update") "accepted"
      else if (kind == "self_remove_only")
        if (isAdmin) "rejected" else "accepted"
      else if (kind == "same_account_device")
        if (g.app_components.contains(AccountDevices)) "accepted"
        else if (isAdmin) "accepted" else "rejected"
      else if (kind == "admin_policy_step_down" or kind == "admin_step_down")
        if (not(isAdmin)) "rejected"
        else if (remaining.size() == 0) "rejected" else "accepted"
      else "rejected"
    val reason =
      if (outcome == "accepted") ""
      else if (kind == "component_setting_update" or kind == "same_account_device" or kind == "admin_step_down" or kind == "admin_policy_step_down")
        if (not(isAdmin)) "admin_required" else "no_active_admin"
      else if (kind == "self_remove_only") "admin_must_step_down"
      else "invalid_kind"
    val settingsChanged = kind == "component_setting_update" and outcome == "accepted"
    val adminsAfter =
      if (kind == "admin_policy_step_down" or kind == "admin_step_down") remaining else g.admins
    val event: AdminEvent = {
      kind: kind, group_id: gid, actor: actor, actor_is_admin: isAdmin,
      settings_changed: settingsChanged, group_requires_devices: g.app_components.contains(AccountDevices),
      outcome: outcome, reason: reason, admins_after: adminsAfter
    }
    all {
      s.groups.keys().contains(gid),
      Set("component_setting_update", "self_update", "self_remove_only", "same_account_device", "admin_policy_step_down", "admin_step_down").contains(kind),
      g.members.contains(actor),
      s' = s.with("admin_events", s.admin_events.append(event))
        .with("groups", s.groups.put(gid, if (outcome == "accepted") g.with("admins", adminsAfter) else g))
    }
  }

  action attemptReqCapStage(gid: int, stage: str, actor: str, published: bool): bool = {
    val g = groupAt(s, gid)
    val isAdmin = g.admins.contains(actor)
    val outcome =
      if (stage == "proposal") if (isAdmin) "accepted" else "rejected"
      else if (stage == "commit") if (isAdmin) "accepted" else "rejected"
      else if (stage == "apply") if (g.pending_context_change and published) "accepted" else "rejected"
      else "rejected"
    val reason =
      if (stage == "proposal" or stage == "commit") if (isAdmin) "" else "admin_required"
      else if (stage == "apply")
        if (not(g.pending_context_change)) "no_pending_change"
        else if (not(published)) "publication_pending" else ""
      else "invalid_stage"
    val applied = stage == "apply" and outcome == "accepted"
    val event: ReqCapEvent = {
      group_id: gid, stage: stage, actor: actor, actor_is_admin: isAdmin, published: published,
      outcome: outcome, reason: reason, applied_context_change: applied
    }
    val updated =
      if (stage == "commit" and outcome == "accepted") g.with("pending_context_change", true)
      else if (applied) g.with("pending_context_change", false)
        .with("context_change_count", g.context_change_count + 1)
        .with("required_proposals", g.required_proposals.union(Set("0x0009")))
      else g
    all {
      s.groups.keys().contains(gid),
      Set("proposal", "commit", "apply").contains(stage),
      g.members.contains(actor),
      s' = s.with("reqcap_events", s.reqcap_events.append(event)).with("groups", s.groups.put(gid, updated))
    }
  }

  action processWelcome(confirmedLink: bool, hasDevices: bool): bool = {
    val outcome =
      if (confirmedLink and not(hasDevices)) "rejected"
      else if (not(confirmedLink) and not(hasDevices)) "accepted_omission_allowed"
      else "accepted"
    all {
      s' = s.with("welcome_events", s.welcome_events.append({
        confirmed_link: confirmedLink, has_devices: hasDevices, outcome: outcome
      }))
    }
  }

  action applySetting(source: str, key: str, value: str): bool = {
    val accepted = source == "authenticated_group_state"
    all {
      SettingSources.contains(source),
      Set("disappearing", "media", "admin_policy").contains(key),
      s' = s.with("setting_events", s.setting_events.append({ source: source, key: key, accepted: accepted }))
        .with("applied_settings", if (accepted) s.applied_settings.append(value) else s.applied_settings)
    }
  }

  action step = {
    nondet cfgIndex = CreationConfigs.indices().oneOf()
    nondet gid = s.groups.keys().union(Set(0)).oneOf()
    nondet changeId = Set(1, 2, 3, 4, 5).oneOf()
    nondet kind = Set("component_setting_update", "self_update", "self_remove_only", "same_account_device", "admin_policy_step_down", "admin_step_down").oneOf()
    nondet actor = Set("a0", "a1", "a2").oneOf()
    nondet stage = Set("proposal", "commit", "apply").oneOf()
    nondet published = Set(true, false).oneOf()
    nondet confirmed = Set(true, false).oneOf()
    nondet hasDevices = Set(true, false).oneOf()
    nondet source = SettingSources.oneOf()
    nondet key = Set("disappearing", "media", "admin_policy").oneOf()
    nondet value = Set("on", "off").oneOf()
    any {
      createGroup(cfgIndex), attemptAppComponentsUpdate(gid, changeId),
      attemptAdminUpdate(gid, kind, actor), attemptReqCapStage(gid, stage, actor, published),
      processWelcome(confirmed, hasDevices), applySetting(source, key, value)
    }
  }
}
