// Marmot KeyPackage proof/capabilities, publication slots, refresh and monitoring,
// lifecycle/deletion bounds, selection/ranking/freshness and rejection.
// Upstream: foundation/key-packages.md.
module keypackages {
  pure val classical = 1
  pure val pq = 32
  pure val ProofV2 = "0x8009"
  pure val ProofV3 = "0x8011"
  pure val FeatureDevices = "0x800d"
  pure val MaxLifetime = 7261200
  pure val PublishTarget = 2595600
  pure val FreshWindow = 2592000
  pure val ReplacementGrace = 86400
  pure val MaxSelectedPerAccount = 20
  pure val RefreshTriggers = Set("welcome_consumed", "capabilities_changed", "weekly", "before_not_after")
  pure val AllSuites = Set(classical, pq)

  type DeviceEvent = { account: int, device: int, prior_devices: Set[int], accepted: bool }

  type Publication = {
    account: int, device: int, slot: int,
    slot_kind: str, slot_suite: int, slot_derived_for: int,
    slot_owner: int, feature_allows_foreign: bool,
    kp_suite: int,
    decoded_valid: bool, credential_valid: bool,
    v3_capable: bool,
    proof_v2_present: bool, proof_v2_valid: bool, proof_v2_binds: bool,
    proof_v3_present: bool, proof_v3_valid: bool, proof_v3_binds: bool,
    advertised_components: Set[str],
    last_resort: bool, outer_last_resort_entry: bool,
    lifetime_present: bool, not_before: int, not_after: int, validation_time: int,
    transport_author_ok: bool, encoding_valid: bool, required_caps_ok: bool,
    ref_hint_present: bool, ref_hint_matches: bool,
    publication_time: int
  }
  type PublishEvent = { publication: Publication, accepted: bool }

  type SlotOpEvent = {
    op: str, device: int, slot_owner: int, feature_allows_foreign: bool, accepted: bool
  }

  type CapChangeEvent = {
    supported_before: Set[str], supported_after: Set[str],
    replacement_published: bool, replacement_advertised: Set[str]
  }

  type RefreshEvent = {
    slot_active: bool, slot_suite: int, trigger: str, published: bool, kp_suite: int
  }

  type WelcomeInput = {
    welcome_success: bool, last_resort: bool, replacement_confirmed_at: int,
    not_after: int, now: int, init_key_before: bool
  }
  type WelcomeEvent = {
    input: WelcomeInput, init_key_after: bool, rotated: bool, replacement_published: bool
  }

  type SupersededInput = { consumed: bool, confirmed_at: int, not_after: int, now: int }
  type SupersededEvent = { input: SupersededInput, keep_window: int, retained: bool }

  type RetentionInput = { grace_end: int, not_after: int, policy_extends: bool }
  type RetentionEvent = { input: RetentionInput, bound: int, effective_deadline: int }

  type EarlyDeleteInput = { still_accepting: bool, deletion_requested: bool }
  type EarlyDeleteEvent = {
    input: EarlyDeleteInput, permitted: bool, deleted: bool
  }

  type SignedOutKeyInput = { choose_delete: bool, present_before: bool }
  type SignedOutKeyEvent = {
    input: SignedOutKeyInput, signed_out: bool, accepts_welcomes_after: bool,
    early_deletion_allowed: bool, deleted_at_once: bool, present_after: bool
  }

  type MonitorInput = { serves_other: bool, max_other_time: int, slot_suite: int }
  type MonitorEvent = {
    input: MonitorInput, published: bool, new_time: int, kp_suite: int
  }

  type DeleteAheadInput = { own_slot: bool, max_other_time: int }
  type DeleteAheadEvent = {
    input: DeleteAheadInput, delete_requested: bool, published: bool, new_time: int
  }

  type EmptySlotInput = { read_empty: bool, slot_suite: int }
  type EmptySlotEvent = {
    input: EmptySlotInput, published: bool, is_latest_again: bool, kp_suite: int
  }

  type PrimaryRepublishInput = {
    whole_slot_deleted: bool, primary_republished: bool, delete_time: int,
    before: int -> int
  }
  type PrimaryRepublishEvent = {
    input: PrimaryRepublishInput, after: int -> int
  }

  type SignOutSlotsInput = { own_slots: Set[int], foreign_slots: Set[int] }
  type SignOutSlotsEvent = {
    input: SignOutSlotsInput, deleted_slots: Set[int], deletion_method: str
  }

  type StopSuiteInput = {
    remaining_signed_in: bool, stopped_suite: int, in_device_group: bool
  }
  type StopSuiteEvent = {
    input: StopSuiteInput, secondary_deleted: bool,
    primary_caps_omit: bool, leaf_updated: bool
  }

  type Candidate = {
    id: int, account: int, logical_device: int, suite: int,
    slot_kind: str, slot_derived_for: int,
    slot_primary_deleted: bool, transport_deleted: bool,
    malformed: bool, decoded_valid: bool, credential_valid: bool,
    v3_capable: bool,
    proof_v2_present: bool, proof_v2_valid: bool, proof_v2_binds: bool,
    proof_v3_present: bool, proof_v3_valid: bool, proof_v3_binds: bool,
    advertised_components: Set[str],
    transport_author_ok: bool, encoding_valid: bool,
    ref_hint_present: bool, ref_hint_matches: bool,
    lifetime_present: bool, not_before: int, not_after: int,
    publication_time: int, last_resort: bool, outer_last_resort_entry: bool
  }

  type SelectionScenario = {
    candidates: int -> Candidate, account: int, founding: bool,
    group_required: Set[str], creator_required: Set[str],
    group_suite: int, selection_time: int
  }
  type SelectionEvent = {
    scenario: SelectionScenario, effective_required: Set[str],
    selected: Set[int], group_state_before: int, group_state_after: int
  }
  type AddEvent = {
    candidate: Candidate, required: Set[str], suite: int,
    selection_time: int, would_exclude: bool, accepted: bool
  }

  type KPState = {
    account_devices: int -> Set[int],
    group_state_count: int,
    device_events: List[DeviceEvent],
    publish_events: List[PublishEvent],
    slot_events: List[SlotOpEvent],
    cap_events: List[CapChangeEvent],
    refresh_events: List[RefreshEvent],
    welcome_events: List[WelcomeEvent],
    superseded_events: List[SupersededEvent],
    retention_events: List[RetentionEvent],
    early_events: List[EarlyDeleteEvent],
    signout_key_events: List[SignedOutKeyEvent],
    monitor_events: List[MonitorEvent],
    delete_ahead_events: List[DeleteAheadEvent],
    empty_slot_events: List[EmptySlotEvent],
    primary_republish_events: List[PrimaryRepublishEvent],
    signout_slot_events: List[SignOutSlotsEvent],
    stop_suite_events: List[StopSuiteEvent],
    selection_events: List[SelectionEvent],
    add_events: List[AddEvent]
  }

  var s: KPState

  pure def minInt(a: int, b: int): int = if (a < b) a else b

  pure def ownerAllows(device: int, slotOwner: int, featureAllows: bool): bool =
    slotOwner == device or featureAllows

  pure def proofRuleOk(v2p: bool, v2v: bool, v2b: bool,
    v3p: bool, v3v: bool, v3b: bool, v3c: bool): bool =
    v2p and v2v and v2b and (not(v3c) or (v3p and v3v and v3b))

  pure def pubProofOk(p: Publication): bool =
    proofRuleOk(p.proof_v2_present, p.proof_v2_valid, p.proof_v2_binds,
      p.proof_v3_present, p.proof_v3_valid, p.proof_v3_binds, p.v3_capable)

  pure def pubAdvertiseOk(p: Publication): bool =
    p.advertised_components.contains(ProofV2) and
    (not(p.v3_capable) or p.advertised_components.contains(ProofV3))

  pure def pubLastResortOk(p: Publication): bool =
    not(p.outer_last_resort_entry) or p.last_resort

  pure def pubLifetimeOk(p: Publication): bool =
    p.lifetime_present and p.not_before <= p.validation_time and
    p.validation_time <= p.not_after and p.not_after - p.not_before <= MaxLifetime

  pure def slotRulesOk(p: Publication): bool =
    p.slot_kind != "extra_random" and
    (if (p.slot_kind == "primary")
      p.kp_suite == classical and p.slot_suite == classical and p.slot_derived_for == classical
    else if (p.slot_kind == "secondary")
      p.kp_suite != classical and p.slot_derived_for == p.kp_suite and p.slot_suite == p.kp_suite
    else false)

  pure def pubRejectOk(p: Publication): bool = all {
    p.decoded_valid,
    p.credential_valid,
    pubProofOk(p),
    pubAdvertiseOk(p),
    pubLastResortOk(p),
    pubLifetimeOk(p),
    p.transport_author_ok,
    p.encoding_valid,
    p.required_caps_ok,
    not(p.ref_hint_present and not(p.ref_hint_matches))
  }

  pure def pubAccepts(p: Publication): bool =
    pubRejectOk(p) and slotRulesOk(p) and ownerAllows(p.device, p.slot_owner, p.feature_allows_foreign)

  pure def candProofOk(c: Candidate): bool =
    proofRuleOk(c.proof_v2_present, c.proof_v2_valid, c.proof_v2_binds,
      c.proof_v3_present, c.proof_v3_valid, c.proof_v3_binds, c.v3_capable)

  pure def candAdvertiseOk(c: Candidate): bool =
    c.advertised_components.contains(ProofV2) and
    (not(c.v3_capable) or c.advertised_components.contains(ProofV3))

  pure def candLastResortOk(c: Candidate): bool =
    not(c.outer_last_resort_entry) or c.last_resort

  pure def candLifetimeOk(c: Candidate, t: int): bool =
    c.lifetime_present and c.not_before <= t and t <= c.not_after and
    c.not_after - c.not_before <= MaxLifetime

  pure def candCompatible(c: Candidate, req: Set[str], suite: int): bool =
    c.suite == suite and req.subseteq(c.advertised_components)

  pure def candValidityCore(c: Candidate, t: int): bool = all {
    not(c.malformed),
    c.decoded_valid,
    c.credential_valid,
    candProofOk(c),
    candAdvertiseOk(c),
    candLastResortOk(c),
    candLifetimeOk(c, t),
    c.transport_author_ok,
    c.encoding_valid,
    not(c.ref_hint_present and not(c.ref_hint_matches))
  }

  pure def candidateSelectable(c: Candidate, req: Set[str], suite: int, t: int): bool =
    candValidityCore(c, t) and
    candCompatible(c, req, suite) and
    not(c.transport_deleted) and
    not(c.slot_primary_deleted)

  pure def outranks(a: Candidate, b: Candidate): bool =
    if (a.last_resort != b.last_resort) not(a.last_resort)
    else if (a.publication_time != b.publication_time) a.publication_time > b.publication_time
    else a.id < b.id

  pure def freshAt(c: Candidate, t: int): bool =
    t >= c.publication_time and t - c.publication_time <= FreshWindow

  pure def topN(ids: Set[int], cands: int -> Candidate, n: int): Set[int] =
    if (ids.size() <= n) ids
    else ids.filter(id => ids.filter(other => outranks(cands.get(other), cands.get(id))).size() < n)

  pure val basePub: Publication = {
    account: 1, device: 1, slot: 1,
    slot_kind: "primary", slot_suite: classical, slot_derived_for: classical,
    slot_owner: 1, feature_allows_foreign: false,
    kp_suite: classical,
    decoded_valid: true, credential_valid: true,
    v3_capable: false,
    proof_v2_present: true, proof_v2_valid: true, proof_v2_binds: true,
    proof_v3_present: false, proof_v3_valid: false, proof_v3_binds: false,
    advertised_components: Set(ProofV2),
    last_resort: false, outer_last_resort_entry: false,
    lifetime_present: true, not_before: 1698000000, not_after: 1703000000,
    validation_time: 1700000000,
    transport_author_ok: true, encoding_valid: true, required_caps_ok: true,
    ref_hint_present: false, ref_hint_matches: true,
    publication_time: 1699999999
  }

  pure val v3Pub = basePub
    .with("v3_capable", true)
    .with("proof_v3_present", true)
    .with("proof_v3_valid", true)
    .with("proof_v3_binds", true)
    .with("advertised_components", Set(ProofV2, ProofV3))

  pure val PublicationChoices = List(
    basePub,
    v3Pub,
    basePub.with("proof_v2_present", false),
    v3Pub.with("proof_v3_present", false),
    basePub.with("proof_v2_valid", false),
    basePub.with("proof_v2_binds", false),
    basePub.with("advertised_components", Set()),
    v3Pub.with("advertised_components", Set(ProofV2)),
    basePub.with("outer_last_resort_entry", true),
    basePub.with("last_resort", true).with("outer_last_resort_entry", true),
    basePub.with("slot_kind", "secondary").with("slot_suite", pq)
      .with("slot_derived_for", pq).with("kp_suite", pq).with("slot", 2),
    basePub.with("slot_kind", "secondary").with("slot_suite", pq)
      .with("slot_derived_for", 33).with("kp_suite", pq).with("slot", 2),
    basePub.with("slot_kind", "secondary").with("slot_suite", classical)
      .with("slot_derived_for", classical).with("kp_suite", classical).with("slot", 2),
    basePub.with("slot_kind", "extra_random").with("slot_suite", pq)
      .with("slot_derived_for", pq).with("kp_suite", pq).with("slot", 2),
    basePub.with("slot_owner", 2),
    basePub.with("slot_owner", 2).with("feature_allows_foreign", true),
    basePub.with("lifetime_present", false),
    basePub.with("not_before", 1700001000),
    basePub.with("not_after", 1705261201),
    basePub.with("encoding_valid", false),
    basePub.with("credential_valid", false),
    basePub.with("decoded_valid", false),
    basePub.with("transport_author_ok", false),
    basePub.with("required_caps_ok", false),
    basePub.with("ref_hint_present", true).with("ref_hint_matches", false)
  )

  pure def mkCand(id: int, account: int, logical: int, suite: int, pubTime: int): Candidate = {
    id: id, account: account, logical_device: logical, suite: suite,
    slot_kind: "primary", slot_derived_for: classical,
    slot_primary_deleted: false, transport_deleted: false,
    malformed: false, decoded_valid: true, credential_valid: true,
    v3_capable: false,
    proof_v2_present: true, proof_v2_valid: true, proof_v2_binds: true,
    proof_v3_present: false, proof_v3_valid: false, proof_v3_binds: false,
    advertised_components: Set(ProofV2),
    transport_author_ok: true, encoding_valid: true,
    ref_hint_present: false, ref_hint_matches: true,
    lifetime_present: true, not_before: 1695000000, not_after: 1702000000,
    publication_time: pubTime, last_resort: false, outer_last_resort_entry: false
  }

  pure def withFeatures(c: Candidate): Candidate = c.with("advertised_components", Set(ProofV2, FeatureDevices))

  pure def manyCandidates(n: int): int -> Candidate =
    1.to(n).fold(Map(), (acc, id) => acc.put(id,
      withFeatures(mkCand(id, 1, id, classical, 1700000000 - id))))

  pure val ScenarioMixed = {
    candidates: Map(
      1 -> withFeatures(mkCand(1, 1, 10, classical, 1699990000)),
      2 -> withFeatures(mkCand(2, 1, 11, classical, 1699990001)),
      3 -> mkCand(3, 1, 12, classical, 1699990000),
      4 -> (withFeatures(mkCand(4, 1, 13, classical, 1699999997))).with("malformed", true),
      5 -> (withFeatures(mkCand(5, 1, 14, classical, 1699999998))).with("transport_deleted", true),
      6 -> (withFeatures(mkCand(6, 1, 15, classical, 1699999999))).with("slot_primary_deleted", true),
      7 -> withFeatures(mkCand(7, 1, 16, pq, 1699990000)),
      8 -> (withFeatures(mkCand(8, 1, 17, classical, 1699990000))).with("proof_v2_valid", false),
      9 -> (withFeatures(mkCand(9, 1, 18, classical, 1699990000))).with("credential_valid", false),
      10 -> (withFeatures(mkCand(10, 1, 19, classical, 1699990000))).with("transport_author_ok", false),
      11 -> (withFeatures(mkCand(11, 1, 20, classical, 1699990000))).with("ref_hint_present", true).with("ref_hint_matches", false),
      12 -> (withFeatures(mkCand(12, 1, 21, classical, 1699990000))).with("lifetime_present", false),
      13 -> (withFeatures(mkCand(13, 1, 22, classical, 1699990000))).with("outer_last_resort_entry", true),
      14 -> (withFeatures(mkCand(14, 1, 23, classical, 1699990000))).with("decoded_valid", false)
    ),
    account: 1, founding: false,
    group_required: Set(FeatureDevices), creator_required: Set(FeatureDevices),
    group_suite: classical, selection_time: 1700000000
  }

  pure val ScenarioDupDevice = {
    candidates: Map(
      1 -> withFeatures(mkCand(1, 1, 10, classical, 1699990000)),
      2 -> withFeatures(mkCand(2, 1, 10, classical, 1699990001))
    ),
    account: 1, founding: false,
    group_required: Set(FeatureDevices), creator_required: Set(FeatureDevices),
    group_suite: classical, selection_time: 1700000000
  }

  pure val ScenarioLimit = {
    candidates: manyCandidates(21),
    account: 1, founding: false,
    group_required: Set(FeatureDevices), creator_required: Set(FeatureDevices),
    group_suite: classical, selection_time: 1700000000
  }

  pure val ScenarioStale = {
    candidates: Map(
      1 -> withFeatures(mkCand(1, 1, 10, classical, 1697000000)),
      2 -> withFeatures(mkCand(2, 1, 11, classical, 1697000001)),
      3 -> withFeatures(mkCand(3, 1, 12, classical, 1697000002))
    ),
    account: 1, founding: false,
    group_required: Set(FeatureDevices), creator_required: Set(FeatureDevices),
    group_suite: classical, selection_time: 1700000000
  }

  pure val ScenarioFounding = {
    candidates: Map(
      1 -> mkCand(1, 1, 10, classical, 1699990000),
      2 -> withFeatures(mkCand(2, 1, 11, classical, 1699990001))
    ),
    account: 1, founding: true,
    group_required: Set(), creator_required: Set(FeatureDevices),
    group_suite: classical, selection_time: 1700000000
  }

  pure val ScenarioDropRequirement = {
    candidates: Map(
      1 -> mkCand(1, 1, 10, classical, 1699990000)
    ),
    account: 1, founding: false,
    group_required: Set(FeatureDevices), creator_required: Set(),
    group_suite: classical, selection_time: 1700000000
  }

  pure val SelectionScenarios = List(
    ScenarioMixed, ScenarioDupDevice, ScenarioLimit, ScenarioStale,
    ScenarioFounding, ScenarioDropRequirement
  )

  pure val AddCandidates = List(
    withFeatures(mkCand(1, 1, 1, classical, 1699990000)),
    (withFeatures(mkCand(2, 1, 2, classical, 1699990000))).with("proof_v2_valid", false),
    (withFeatures(mkCand(3, 1, 3, classical, 1699990000))).with("malformed", true),
    (withFeatures(mkCand(4, 1, 4, classical, 1699990000))).with("credential_valid", false)
  )

  pure val WelcomeChoices = List(
    { welcome_success: true, last_resort: false, replacement_confirmed_at: 1000000,
      not_after: 2000000, now: 1000100, init_key_before: true },
    { welcome_success: true, last_resort: true, replacement_confirmed_at: 1000000,
      not_after: 2000000, now: 1000100, init_key_before: true },
    { welcome_success: true, last_resort: true, replacement_confirmed_at: 1000000,
      not_after: 2000000, now: 1086400, init_key_before: true },
    { welcome_success: true, last_resort: true, replacement_confirmed_at: 1000000,
      not_after: 1050000, now: 1050000, init_key_before: true },
    { welcome_success: false, last_resort: false, replacement_confirmed_at: 1000000,
      not_after: 2000000, now: 1000100, init_key_before: true }
  )

  pure val SupersededChoices = List(
    { consumed: false, confirmed_at: 1000000, not_after: 2000000, now: 1000100 },
    { consumed: false, confirmed_at: 1000000, not_after: 2000000, now: 1086400 },
    { consumed: false, confirmed_at: 1000000, not_after: 1050000, now: 1050000 },
    { consumed: true, confirmed_at: 1000000, not_after: 2000000, now: 1000100 }
  )

  pure val RetentionChoices = List(
    { grace_end: 1086400, not_after: 2000000, policy_extends: false },
    { grace_end: 1086400, not_after: 2000000, policy_extends: true },
    { grace_end: 1086400, not_after: 1050000, policy_extends: true }
  )

  pure val EarlyDeleteChoices = List(
    { still_accepting: false, deletion_requested: true },
    { still_accepting: false, deletion_requested: false },
    { still_accepting: true, deletion_requested: true },
    { still_accepting: true, deletion_requested: false }
  )

  pure val SignedOutKeyChoices = List(
    { choose_delete: true, present_before: true },
    { choose_delete: false, present_before: true },
    { choose_delete: true, present_before: false }
  )

  pure val MonitorChoices = List(
    { serves_other: true, max_other_time: 100, slot_suite: classical },
    { serves_other: true, max_other_time: 200, slot_suite: pq },
    { serves_other: false, max_other_time: 100, slot_suite: classical }
  )

  pure val DeleteAheadChoices = List(
    { own_slot: true, max_other_time: 300 },
    { own_slot: false, max_other_time: 300 }
  )

  pure val EmptySlotChoices = List(
    { read_empty: true, slot_suite: classical },
    { read_empty: true, slot_suite: pq },
    { read_empty: false, slot_suite: classical }
  )

  pure val PrimaryRepublishChoices = List(
    { whole_slot_deleted: true, primary_republished: true, delete_time: 300,
      before: Map(1 -> 100, 32 -> 200) },
    { whole_slot_deleted: false, primary_republished: true, delete_time: 300,
      before: Map(1 -> 100) },
    { whole_slot_deleted: true, primary_republished: true, delete_time: 300,
      before: Map(32 -> 200) }
  )

  pure val SignOutSlotsChoices = List(
    { own_slots: Set(1, 32), foreign_slots: Set(2) },
    { own_slots: Set(1), foreign_slots: Set(2, 32) },
    { own_slots: Set(), foreign_slots: Set(2) }
  )

  pure val StopSuiteChoices = List(
    { remaining_signed_in: true, stopped_suite: pq, in_device_group: true },
    { remaining_signed_in: true, stopped_suite: pq, in_device_group: false },
    { remaining_signed_in: false, stopped_suite: pq, in_device_group: true }
  )

  action init = all {
    s' = {
      account_devices: Map(1 -> Set(), 2 -> Set()),
      group_state_count: 0,
      device_events: List(), publish_events: List(), slot_events: List(),
      cap_events: List(), refresh_events: List(), welcome_events: List(),
      superseded_events: List(), retention_events: List(), early_events: List(),
      signout_key_events: List(), monitor_events: List(), delete_ahead_events: List(),
      empty_slot_events: List(), primary_republish_events: List(),
      signout_slot_events: List(), stop_suite_events: List(), selection_events: List(),
      add_events: List()
    }
  }

  action attemptDeviceSignIn(account: int, device: int): bool = {
    val prior = s.account_devices.get(account)
    val accepted = true
    val ev: DeviceEvent = { account: account, device: device, prior_devices: prior, accepted: accepted }
    all {
      Set(1, 2).contains(account),
      s' = s.with("device_events", s.device_events.append(ev))
        .with("account_devices", s.account_devices.put(account, prior.union(Set(device))))
    }
  }

  action attemptPublish(p: Publication): bool = {
    val accepted = pubAccepts(p)
    val ev: PublishEvent = { publication: p, accepted: accepted }
    all { s' = s.with("publish_events", s.publish_events.append(ev)) }
  }

  action attemptSlotOp(op: str, device: int, slotOwner: int, featureAllows: bool): bool = {
    val accepted = ownerAllows(device, slotOwner, featureAllows)
    val ev: SlotOpEvent = {
      op: op, device: device, slot_owner: slotOwner,
      feature_allows_foreign: featureAllows, accepted: accepted
    }
    all { s' = s.with("slot_events", s.slot_events.append(ev)) }
  }

  action applyCapabilityChange(before: Set[str], after: Set[str]): bool = {
    val changed = before != after
    val replacementPublished = changed
    val replacementAdvertised = after
    val ev: CapChangeEvent = {
      supported_before: before, supported_after: after,
      replacement_published: replacementPublished, replacement_advertised: replacementAdvertised
    }
    all { s' = s.with("cap_events", s.cap_events.append(ev)) }
  }

  action recordRefresh(slotActive: bool, slotSuite: int, trigger: str): bool = {
    val published = slotActive and RefreshTriggers.contains(trigger)
    val kpSuite = slotSuite
    val ev: RefreshEvent = {
      slot_active: slotActive, slot_suite: slotSuite, trigger: trigger,
      published: published, kp_suite: kpSuite
    }
    all { s' = s.with("refresh_events", s.refresh_events.append(ev)) }
  }

  action attemptWelcome(w: WelcomeInput): bool = {
    val minDeadline = minInt(w.replacement_confirmed_at + ReplacementGrace, w.not_after)
    val keepLastResort = w.last_resort and w.now < minDeadline
    val initKeyAfter =
      if (w.welcome_success) (if (w.last_resort) (w.init_key_before and keepLastResort) else false)
      else w.init_key_before
    val rotated = w.welcome_success
    val replacementPublished = w.welcome_success
    val ev: WelcomeEvent = {
      input: w, init_key_after: initKeyAfter,
      rotated: rotated, replacement_published: replacementPublished
    }
    all { s' = s.with("welcome_events", s.welcome_events.append(ev)) }
  }

  action attemptSuperseded(x: SupersededInput): bool = {
    val keepWindow = minInt(x.confirmed_at + ReplacementGrace, x.not_after)
    val retained = not(x.consumed) and x.now < keepWindow
    val ev: SupersededEvent = { input: x, keep_window: keepWindow, retained: retained }
    all { s' = s.with("superseded_events", s.superseded_events.append(ev)) }
  }

  action attemptRetention(x: RetentionInput): bool = {
    val bound = minInt(x.grace_end, x.not_after)
    val effectiveDeadline = bound
    val ev: RetentionEvent = { input: x, bound: bound, effective_deadline: effectiveDeadline }
    all { s' = s.with("retention_events", s.retention_events.append(ev)) }
  }

  action attemptEarlyDelete(x: EarlyDeleteInput): bool = {
    val permitted = not(x.still_accepting)
    val deleted = x.deletion_requested and permitted
    val ev: EarlyDeleteEvent = { input: x, permitted: permitted, deleted: deleted }
    all { s' = s.with("early_events", s.early_events.append(ev)) }
  }

  action attemptSignOutKey(x: SignedOutKeyInput): bool = {
    val signedOut = true
    val acceptsWelcomesAfter = false
    val earlyDeletionAllowed = true
    val deletedAtOnce = x.choose_delete
    val presentAfter = if (x.choose_delete) false else x.present_before
    val ev: SignedOutKeyEvent = {
      input: x, signed_out: signedOut, accepts_welcomes_after: acceptsWelcomesAfter,
      early_deletion_allowed: earlyDeletionAllowed,
      deleted_at_once: deletedAtOnce, present_after: presentAfter
    }
    all { s' = s.with("signout_key_events", s.signout_key_events.append(ev)) }
  }

  action attemptMonitor(x: MonitorInput): bool = {
    val published = x.serves_other
    val newTime = if (x.serves_other) x.max_other_time + 1 else x.max_other_time
    val kpSuite = x.slot_suite
    val ev: MonitorEvent = {
      input: x, published: published, new_time: newTime, kp_suite: kpSuite
    }
    all { s' = s.with("monitor_events", s.monitor_events.append(ev)) }
  }

  action attemptDeleteAhead(x: DeleteAheadInput): bool = {
    val requested = x.own_slot
    val published = x.own_slot
    val newTime = if (x.own_slot) x.max_other_time + 1 else 0
    val ev: DeleteAheadEvent = {
      input: x, delete_requested: requested, published: published, new_time: newTime
    }
    all { s' = s.with("delete_ahead_events", s.delete_ahead_events.append(ev)) }
  }

  action attemptEmptySlot(x: EmptySlotInput): bool = {
    val published = x.read_empty
    val isLatestAgain = false
    val kpSuite = x.slot_suite
    val ev: EmptySlotEvent = {
      input: x, published: published, is_latest_again: isLatestAgain, kp_suite: kpSuite
    }
    all { s' = s.with("empty_slot_events", s.empty_slot_events.append(ev)) }
  }

  action attemptPrimaryRepublish(x: PrimaryRepublishInput): bool = {
    val after =
      if (x.primary_republished and x.whole_slot_deleted)
        x.before.keys().fold(Map(), (acc, id) => acc.put(id, x.delete_time + 1))
      else x.before
    val ev: PrimaryRepublishEvent = { input: x, after: after }
    all { s' = s.with("primary_republish_events", s.primary_republish_events.append(ev)) }
  }

  action attemptSignOutSlots(x: SignOutSlotsInput): bool = {
    val deletedSlots = x.own_slots
    val method = "transport_delete"
    val ev: SignOutSlotsEvent = {
      input: x, deleted_slots: deletedSlots, deletion_method: method
    }
    all { s' = s.with("signout_slot_events", s.signout_slot_events.append(ev)) }
  }

  action attemptStopSuite(x: StopSuiteInput): bool = {
    val deleted = x.remaining_signed_in and x.stopped_suite != classical
    val omit = x.remaining_signed_in and x.stopped_suite != classical
    val leafUpdated = deleted and x.in_device_group
    val ev: StopSuiteEvent = {
      input: x, secondary_deleted: deleted,
      primary_caps_omit: omit, leaf_updated: leafUpdated
    }
    all { s' = s.with("stop_suite_events", s.stop_suite_events.append(ev)) }
  }

  action attemptSelection(scenario: SelectionScenario): bool = {
    val reqBase = if (scenario.founding) scenario.creator_required else scenario.group_required
    val effectiveRequired = reqBase
    val candidates = scenario.candidates
    val selectableIds = candidates.keys().filter(id =>
      candidateSelectable(candidates.get(id), effectiveRequired, scenario.group_suite, scenario.selection_time))
    val devices = selectableIds.fold(Set(), (acc, id) =>
      acc.union(Set(candidates.get(id).logical_device)))
    val bestByDevice = devices.fold(Map(), (acc, dev) => {
      val idsForDev = selectableIds.filter(id => candidates.get(id).logical_device == dev)
      val bestId = idsForDev.fold(0, (bid, id) =>
        if (bid == 0 or outranks(candidates.get(id), candidates.get(bid))) id else bid)
      acc.put(dev, bestId)
    })
    val perDeviceIds = bestByDevice.keys().fold(Set(), (acc, d) => acc.union(Set(bestByDevice.get(d))))
    val freshIds = perDeviceIds.filter(id => freshAt(candidates.get(id), scenario.selection_time))
    val freshSelection = topN(freshIds, candidates, MaxSelectedPerAccount)
    val staleBest = perDeviceIds.fold(0, (bid, id) =>
      if (bid == 0 or outranks(candidates.get(id), candidates.get(bid))) id else bid)
    val selected =
      if (freshIds.size() > 0) freshSelection
      else if (perDeviceIds.size() > 0) Set(staleBest)
      else Set()
    val beforeCount = s.group_state_count
    val afterCount = s.group_state_count
    val ev: SelectionEvent = {
      scenario: scenario, effective_required: effectiveRequired,
      selected: selected, group_state_before: beforeCount, group_state_after: afterCount
    }
    all { s' = s.with("selection_events", s.selection_events.append(ev)) }
  }

  action attemptAdd(candidate: Candidate, required: Set[str], suite: int,
    selectionTime: int, wouldExclude: bool): bool = {
    val accepted = candidateSelectable(candidate, required, suite, selectionTime)
    val ev: AddEvent = {
      candidate: candidate, required: required, suite: suite,
      selection_time: selectionTime, would_exclude: wouldExclude, accepted: accepted
    }
    all { s' = s.with("add_events", s.add_events.append(ev)) }
  }

  action randomPublish = {
    nondet idx = PublicationChoices.indices().oneOf()
    attemptPublish(PublicationChoices.nth(idx))
  }
  action randomDeviceSignIn = {
    nondet acc = Set(1, 2).oneOf()
    nondet dev = Set(1, 2).oneOf()
    attemptDeviceSignIn(acc, dev)
  }
  action randomSlotOp = {
    nondet op = Set("publish", "replace", "delete").oneOf()
    nondet dev = Set(1, 2).oneOf()
    nondet owner = Set(1, 2).oneOf()
    nondet feature = Set(true, false).oneOf()
    attemptSlotOp(op, dev, owner, feature)
  }
  action randomCapChange = {
    nondet beforeIdx = Set(0, 1, 2).oneOf()
    nondet afterIdx = Set(0, 1, 2).oneOf()
    val sets = List(Set(ProofV2), Set(ProofV2, FeatureDevices), Set(ProofV2, FeatureDevices, ProofV3))
    applyCapabilityChange(sets.nth(beforeIdx), sets.nth(afterIdx))
  }
  action randomRefresh = {
    nondet active = Set(true, false).oneOf()
    nondet suite = AllSuites.oneOf()
    nondet trig = Set("welcome_consumed", "capabilities_changed", "weekly", "before_not_after", "unrelated").oneOf()
    recordRefresh(active, suite, trig)
  }
  action randomWelcome = {
    nondet idx = WelcomeChoices.indices().oneOf()
    attemptWelcome(WelcomeChoices.nth(idx))
  }
  action randomSuperseded = {
    nondet idx = SupersededChoices.indices().oneOf()
    attemptSuperseded(SupersededChoices.nth(idx))
  }
  action randomRetention = {
    nondet idx = RetentionChoices.indices().oneOf()
    attemptRetention(RetentionChoices.nth(idx))
  }
  action randomEarlyDelete = {
    nondet idx = EarlyDeleteChoices.indices().oneOf()
    attemptEarlyDelete(EarlyDeleteChoices.nth(idx))
  }
  action randomSignOutKey = {
    nondet idx = SignedOutKeyChoices.indices().oneOf()
    attemptSignOutKey(SignedOutKeyChoices.nth(idx))
  }
  action randomMonitor = {
    nondet idx = MonitorChoices.indices().oneOf()
    attemptMonitor(MonitorChoices.nth(idx))
  }
  action randomDeleteAhead = {
    nondet idx = DeleteAheadChoices.indices().oneOf()
    attemptDeleteAhead(DeleteAheadChoices.nth(idx))
  }
  action randomEmptySlot = {
    nondet idx = EmptySlotChoices.indices().oneOf()
    attemptEmptySlot(EmptySlotChoices.nth(idx))
  }
  action randomPrimaryRepublish = {
    nondet idx = PrimaryRepublishChoices.indices().oneOf()
    attemptPrimaryRepublish(PrimaryRepublishChoices.nth(idx))
  }
  action randomSignOutSlots = {
    nondet idx = SignOutSlotsChoices.indices().oneOf()
    attemptSignOutSlots(SignOutSlotsChoices.nth(idx))
  }
  action randomStopSuite = {
    nondet idx = StopSuiteChoices.indices().oneOf()
    attemptStopSuite(StopSuiteChoices.nth(idx))
  }
  action randomSelection = {
    nondet idx = SelectionScenarios.indices().oneOf()
    attemptSelection(SelectionScenarios.nth(idx))
  }
  action randomAdd = {
    nondet idx = AddCandidates.indices().oneOf()
    nondet wouldExclude = Set(true, false).oneOf()
    attemptAdd(AddCandidates.nth(idx), Set(FeatureDevices), classical, 1700000000, wouldExclude)
  }

  action step = any {
    randomPublish, randomDeviceSignIn, randomSlotOp, randomCapChange,
    randomRefresh, randomWelcome, randomSuperseded, randomRetention,
    randomEarlyDelete, randomSignOutKey, randomMonitor, randomDeleteAhead,
    randomEmptySlot, randomPrimaryRepublish, randomSignOutSlots,
    randomStopSuite, randomSelection, randomAdd
  }
}
