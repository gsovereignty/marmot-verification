// KeyPackage properties: proof/capability advertising, slots, refresh and
// monitoring, lifecycle/deletion bounds, selection/ranking and rejection.
// Upstream: foundation/key-packages.md. Expected behaviour is re-expressed
// independently over recorded events; properties never call model decision helpers.
module keypackages_properties {
  import keypackages.* from "../protocol/keypackages"

  pure val kpClassical = 1
  pure val kpPq = 32
  pure val kpProofV2 = "0x8009"
  pure val kpProofV3 = "0x8011"
  pure val kpFeatureDevices = "0x800d"
  pure val kpMaxLifetime = 7261200
  pure val kpFreshWindow = 2592000
  pure val kpGrace = 86400
  pure val kpMaxSelected = 20
  pure val kpRefreshTriggers = Set("welcome_consumed", "capabilities_changed", "weekly", "before_not_after")

  pure def kpProofValid(v2p: bool, v2v: bool, v2b: bool,
    v3p: bool, v3v: bool, v3b: bool, v3c: bool): bool =
    v2p and v2v and v2b and (not(v3c) or (v3p and v3v and v3b))

  pure def kpPubProof(p: Publication): bool =
    kpProofValid(p.proof_v2_present, p.proof_v2_valid, p.proof_v2_binds,
      p.proof_v3_present, p.proof_v3_valid, p.proof_v3_binds, p.v3_capable)

  pure def kpPubAdvert(p: Publication): bool =
    p.advertised_components.contains(kpProofV2) and
    (not(p.v3_capable) or p.advertised_components.contains(kpProofV3))

  pure def kpPubLastResort(p: Publication): bool =
    not(p.outer_last_resort_entry) or p.last_resort

  pure def kpPubLifetime(p: Publication): bool =
    p.lifetime_present and p.not_before <= p.validation_time and
    p.validation_time <= p.not_after and p.not_after - p.not_before <= kpMaxLifetime

  pure def kpPubSlotRules(p: Publication): bool =
    p.slot_kind != "extra_random" and
    (if (p.slot_kind == "primary")
      p.kp_suite == kpClassical and p.slot_suite == kpClassical and p.slot_derived_for == kpClassical
    else if (p.slot_kind == "secondary")
      p.kp_suite != kpClassical and p.slot_derived_for == p.kp_suite and p.slot_suite == p.kp_suite
    else false)

  pure def kpDeviceOwns(device: int, owner: int, feature: bool): bool =
    device == owner or feature

  pure def kpPubRejectOk(p: Publication): bool = all {
    p.decoded_valid,
    p.credential_valid,
    kpPubProof(p),
    kpPubAdvert(p),
    kpPubLastResort(p),
    kpPubLifetime(p),
    p.transport_author_ok,
    p.encoding_valid,
    p.required_caps_ok,
    not(p.ref_hint_present and not(p.ref_hint_matches))
  }

  pure def kpCandProof(c: Candidate): bool =
    kpProofValid(c.proof_v2_present, c.proof_v2_valid, c.proof_v2_binds,
      c.proof_v3_present, c.proof_v3_valid, c.proof_v3_binds, c.v3_capable)

  pure def kpCandAdvert(c: Candidate): bool =
    c.advertised_components.contains(kpProofV2) and
    (not(c.v3_capable) or c.advertised_components.contains(kpProofV3))

  pure def kpCandLastResort(c: Candidate): bool =
    not(c.outer_last_resort_entry) or c.last_resort

  pure def kpCandLifetime(c: Candidate, t: int): bool =
    c.lifetime_present and c.not_before <= t and t <= c.not_after and
    c.not_after - c.not_before <= kpMaxLifetime

  pure def kpCandCore(c: Candidate, t: int): bool = all {
    not(c.malformed),
    c.decoded_valid,
    c.credential_valid,
    kpCandProof(c),
    kpCandAdvert(c),
    kpCandLastResort(c),
    kpCandLifetime(c, t),
    c.transport_author_ok,
    c.encoding_valid,
    not(c.ref_hint_present and not(c.ref_hint_matches))
  }

  pure def kpCandCompat(c: Candidate, req: Set[str], suite: int): bool =
    c.suite == suite and req.subseteq(c.advertised_components)

  pure def kpCandFiltered(c: Candidate, req: Set[str], suite: int, t: int): bool =
    kpCandCore(c, t) and kpCandCompat(c, req, suite) and
    not(c.transport_deleted) and not(c.slot_primary_deleted)

  pure def kpOutranks(a: Candidate, b: Candidate): bool =
    if (a.last_resort != b.last_resort) not(a.last_resort)
    else if (a.publication_time != b.publication_time) a.publication_time > b.publication_time
    else a.id < b.id

  pure def kpFresh(c: Candidate, t: int): bool =
    t >= c.publication_time and t - c.publication_time <= kpFreshWindow

  pure def kpExpectedRequired(sc: SelectionScenario): Set[str] =
    if (sc.founding) sc.creator_required else sc.group_required

  pure def kpFilteredIds(sc: SelectionScenario): Set[int] =
    sc.candidates.keys().filter(id => {
      val c = sc.candidates.get(id)
      kpCandFiltered(c, kpExpectedRequired(sc), sc.group_suite, sc.selection_time)
    })

  pure def kpPerDeviceBestIds(sc: SelectionScenario): Set[int] = {
    val filtered = kpFilteredIds(sc)
    filtered.filter(id => {
      val dev = sc.candidates.get(id).logical_device
      val idsForDev = filtered.filter(other => sc.candidates.get(other).logical_device == dev)
      val bestId = idsForDev.fold(0, (bid, other) =>
        if (bid == 0 or kpOutranks(sc.candidates.get(other), sc.candidates.get(bid))) other else bid)
      bestId == id
    })
  }

  pure def kpFreshIds(sc: SelectionScenario): Set[int] =
    kpPerDeviceBestIds(sc).filter(id => kpFresh(sc.candidates.get(id), sc.selection_time))

  pure def kpTopN(ids: Set[int], cands: int -> Candidate, n: int): Set[int] =
    if (ids.size() <= n) ids
    else ids.filter(id => ids.filter(other => kpOutranks(cands.get(other), cands.get(id))).size() < n)

  pure def kpHighest(ids: Set[int], cands: int -> Candidate): int =
    ids.fold(0, (bid, id) => if (bid == 0 or kpOutranks(cands.get(id), cands.get(bid))) id else bid)

  // P-KP-PROOF-01 (foundation/key-packages.md L34-L38): every KeyPackage carries
  // a valid v2 proof and a v3-capable client also carries a valid v3 proof.
  val P_KP_PROOF_01 = s.publish_events.indices().forall(i => {
    val p = s.publish_events[i].publication
    s.publish_events[i].accepted implies kpPubProof(p)
  })
  val NV_P_KP_PROOF_01 = s.publish_events.indices().exists(i =>
    s.publish_events[i].accepted and s.publish_events[i].publication.v3_capable)

  // P-KP-ADVERTISE-01 (L58-L59): every advertised KeyPackage lists 0x8009 and a
  // v3-capable client also lists 0x8011.
  val P_KP_ADVERTISE_01 = s.publish_events.indices().forall(i => {
    val p = s.publish_events[i].publication
    s.publish_events[i].accepted implies kpPubAdvert(p)
  })
  val NV_P_KP_ADVERTISE_01 = s.publish_events.indices().exists(i =>
    s.publish_events[i].accepted and s.publish_events[i].publication.v3_capable)

  // P-KP-CAPCHANGE-01 (L66-L67): a supported-component-set change replaces the
  // publication with one advertising the new set.
  val P_KP_CAPCHANGE_01 = s.cap_events.indices().forall(i => {
    val e = s.cap_events[i]
    and {
      (e.supported_before != e.supported_after) implies
        (e.replacement_published and e.supported_after.subseteq(e.replacement_advertised))
    }
  })
  val NV_P_KP_CAPCHANGE_01 = s.cap_events.indices().exists(i =>
    s.cap_events[i].supported_before != s.cap_events[i].supported_after and
      s.cap_events[i].replacement_published)

  // P-KP-CAPRETAIN-01 (L67-L69): the replacement keeps every still-supported id.
  val P_KP_CAPRETAIN_01 = s.cap_events.indices().forall(i => {
    val e = s.cap_events[i]
    e.replacement_published implies
      e.supported_before.intersect(e.supported_after).subseteq(e.replacement_advertised)
  })
  val NV_P_KP_CAPRETAIN_01 = s.cap_events.indices().exists(i =>
    s.cap_events[i].replacement_published and
      s.cap_events[i].supported_before.intersect(s.cap_events[i].supported_after).size() > 0)

  // P-KP-LASTRESORT-01 (L74): a non-last-resort KeyPackage has no last-resort entry.
  val P_KP_LASTRESORT_01 = s.publish_events.indices().forall(i => {
    val p = s.publish_events[i].publication
    s.publish_events[i].accepted implies kpPubLastResort(p)
  })
  val NV_P_KP_LASTRESORT_01 = s.publish_events.indices().exists(i =>
    s.publish_events[i].accepted and s.publish_events[i].publication.last_resort and
      s.publish_events[i].publication.outer_last_resort_entry)

  // P-KP-MULTIDEVICE-01 (L89): an account may be signed in on several devices and
  // accepted sign-ins keep prior devices and make the new device visible.
  val P_KP_MULTIDEVICE_01 = s.device_events.indices().forall(i => {
    val e = s.device_events[i]
    e.accepted implies (e.prior_devices.subseteq(s.account_devices.get(e.account)) and
      s.account_devices.get(e.account).contains(e.device))
  })
  val NV_P_KP_MULTIDEVICE_01 = s.device_events.indices().exists(i =>
    s.device_events[i].accepted and s.device_events[i].prior_devices.size() > 0 and
      not(s.device_events[i].prior_devices.contains(s.device_events[i].device)))

  // P-KP-SLOTS-01 (L129-L131): primary uses 0x0001, secondary slot matches its
  // derived suite, 0x0001 is never in a secondary slot, no random extra slot.
  val P_KP_SLOTS_01 = s.publish_events.indices().forall(i => {
    val p = s.publish_events[i].publication
    s.publish_events[i].accepted implies kpPubSlotRules(p)
  })
  val NV_P_KP_SLOTS_01 = s.publish_events.indices().exists(i =>
    s.publish_events[i].accepted and s.publish_events[i].publication.slot_kind == "secondary")

  // P-KP-SLOT-OWNER-01 (L132-L133): a device only publishes/replaces/deletes its
  // own slot unless a feature explicitly allows a foreign slot.
  val P_KP_SLOT_OWNER_01 = and {
    s.slot_events.indices().forall(i => {
      val e = s.slot_events[i]
      e.accepted implies kpDeviceOwns(e.device, e.slot_owner, e.feature_allows_foreign)
    }),
    s.publish_events.indices().forall(i => {
      val p = s.publish_events[i].publication
      s.publish_events[i].accepted implies kpDeviceOwns(p.device, p.slot_owner, p.feature_allows_foreign)
    })
  }
  val NV_P_KP_SLOT_OWNER_01 = and {
    s.slot_events.indices().exists(i => s.slot_events[i].accepted),
    s.publish_events.indices().exists(i =>
      s.publish_events[i].accepted and
        s.publish_events[i].publication.slot_owner != s.publish_events[i].publication.device and
        s.publish_events[i].publication.feature_allows_foreign)
  }

  // P-KP-LIFETIME-01 (L145-L146, L296-L298): Lifetime present, current at
  // validation time and range at most 7,261,200; a longer range than the
  // 2,595,600 publishing target is not rejected.
  val P_KP_LIFETIME_01 = and {
    s.publish_events.indices().forall(i => {
      val p = s.publish_events[i].publication
      s.publish_events[i].accepted implies kpPubLifetime(p)
    }),
    s.add_events.indices().forall(i => {
      val e = s.add_events[i]
      e.accepted implies kpCandLifetime(e.candidate, e.selection_time)
    }),
    s.selection_events.indices().forall(i => {
      val e = s.selection_events[i]
      e.scenario.candidates.keys().forall(id =>
        e.selected.contains(id) implies
          kpCandLifetime(e.scenario.candidates.get(id), e.scenario.selection_time))
    })
  }
  val NV_P_KP_LIFETIME_01 = s.publish_events.indices().exists(i => {
    val p = s.publish_events[i].publication
    s.publish_events[i].accepted and
      p.not_after - p.not_before > 2595600 and p.not_after - p.not_before <= kpMaxLifetime
  })

  // P-KP-REFRESH-01 (L148-L150): every active slot publishes on each refresh
  // trigger into that slot's ciphersuite.
  val P_KP_REFRESH_01 = s.refresh_events.indices().forall(i => {
    val e = s.refresh_events[i]
    and {
      (e.slot_active and kpRefreshTriggers.contains(e.trigger)) implies e.published,
      e.published implies e.slot_active,
      e.published implies kpRefreshTriggers.contains(e.trigger),
      e.published implies e.kp_suite == e.slot_suite
    }
  })
  val NV_P_KP_REFRESH_01 = s.refresh_events.indices().exists(i =>
    s.refresh_events[i].published and s.refresh_events[i].trigger == "weekly")

  // P-KP-SUPERSEDED-01 (L160-L162, L318-L319): an unconsumed superseded
  // KeyPackage keeps init_key until min(confirmed+86400, not_after).
  val P_KP_SUPERSEDED_01 = s.superseded_events.indices().forall(i => {
    val e = s.superseded_events[i]
    val expectedWindow =
      if (e.input.confirmed_at + kpGrace < e.input.not_after)
        e.input.confirmed_at + kpGrace
      else e.input.not_after
    and {
      e.keep_window == expectedWindow,
      e.retained == (not(e.input.consumed) and e.input.now < expectedWindow)
    }
  })
  val NV_P_KP_SUPERSEDED_01 = s.superseded_events.indices().exists(i =>
    s.superseded_events[i].retained)

  // P-KP-INITKEY-NONLR-01 (L163-L164, L304-L305): a consumed non-last-resort
  // KeyPackage deletes its init_key after successful Welcome processing.
  val P_KP_INITKEY_NONLR_01 = s.welcome_events.indices().forall(i => {
    val e = s.welcome_events[i]
    (e.input.welcome_success and not(e.input.last_resort)) implies not(e.init_key_after)
  })
  val NV_P_KP_INITKEY_NONLR_01 = s.welcome_events.indices().exists(i => {
    val w = s.welcome_events[i].input
    w.welcome_success and not(w.last_resort) and w.init_key_before
  })

  // P-KP-INITKEY-LR-01 (L305-L306): a last-resort KeyPackage may keep init_key
  // after a successful Welcome only until min(confirmed+86400, not_after).
  val P_KP_INITKEY_LR_01 = s.welcome_events.indices().forall(i => {
    val e = s.welcome_events[i]
    val w = e.input
    val deadline = if (w.replacement_confirmed_at + kpGrace < w.not_after) (w.replacement_confirmed_at + kpGrace) else w.not_after
    and {
      (w.welcome_success and w.last_resort) implies
        (e.init_key_after == (w.init_key_before and w.now < deadline))
    }
  })
  val NV_P_KP_INITKEY_LR_01 = s.welcome_events.indices().exists(i => {
    val e = s.welcome_events[i]
    val w = e.input
    w.welcome_success and w.last_resort and w.init_key_before and e.init_key_after
  })

  // P-KP-BOUNDS-01 (L323-L324): local retention policy never extends the
  // replacement grace or Lifetime.not_after bound.
  val P_KP_BOUNDS_01 = s.retention_events.indices().forall(i => {
    val e = s.retention_events[i]
    val expectedBound =
      if (e.input.grace_end < e.input.not_after) e.input.grace_end else e.input.not_after
    and {
      e.bound == expectedBound,
      e.effective_deadline == expectedBound,
      e.effective_deadline <= e.input.grace_end,
      e.effective_deadline <= e.input.not_after
    }
  })
  val NV_P_KP_BOUNDS_01 = s.retention_events.indices().exists(i =>
    s.retention_events[i].input.policy_extends and
      s.retention_events[i].effective_deadline <= s.retention_events[i].input.grace_end and
      s.retention_events[i].effective_deadline <= s.retention_events[i].input.not_after)

  // P-KP-SIGNEDOUT-KEY-01 (L227-L228, L163-L164): a signed-out device stops
  // accepting Welcomes and may delete private key material at once.
  val P_KP_SIGNEDOUT_KEY_01 = s.signout_key_events.indices().forall(i => {
    val e = s.signout_key_events[i]
    val x = e.input
    and {
      e.signed_out implies not(e.accepts_welcomes_after),
      e.signed_out implies e.early_deletion_allowed,
      x.choose_delete implies (e.deleted_at_once and not(e.present_after)),
      not(x.choose_delete) implies (not(e.deleted_at_once) and e.present_after == x.present_before)
    }
  })
  val NV_P_KP_SIGNEDOUT_KEY_01 = s.signout_key_events.indices().exists(i =>
    s.signout_key_events[i].signed_out and
      not(s.signout_key_events[i].accepts_welcomes_after) and
      s.signout_key_events[i].early_deletion_allowed and s.signout_key_events[i].deleted_at_once)

  // P-KP-EARLY-DELETE-01 (L323): earlier deletion is permitted only after the
  // client stops accepting the KeyPackage.
  val P_KP_EARLY_DELETE_01 = s.early_events.indices().forall(i => {
    val e = s.early_events[i]
    and {
      e.permitted == not(e.input.still_accepting),
      e.deleted implies (e.permitted and e.input.deletion_requested),
      e.input.still_accepting and e.input.deletion_requested implies not(e.deleted)
    }
  })
  val NV_P_KP_EARLY_DELETE_01 = s.early_events.indices().exists(i =>
    s.early_events[i].permitted and s.early_events[i].deleted)

  // P-KP-WELCOME-FAIL-01 (L335): failed Welcome processing neither rotates nor
  // deletes the consumed KeyPackage; existing material remains available.
  val P_KP_WELCOME_FAIL_01 = s.welcome_events.indices().forall(i => {
    val e = s.welcome_events[i]
    not(e.input.welcome_success) implies and {
      e.init_key_after == e.input.init_key_before,
      not(e.rotated),
      not(e.replacement_published)
    }
  })
  val NV_P_KP_WELCOME_FAIL_01 = s.welcome_events.indices().exists(i =>
    not(s.welcome_events[i].input.welcome_success) and
      s.welcome_events[i].input.init_key_before and
      s.welcome_events[i].init_key_after)

  // P-KP-WELCOME-REPLACE-01 (L301-L302): successful Welcome processing publishes
  // a fresh replacement into the slot.
  val P_KP_WELCOME_REPLACE_01 = s.welcome_events.indices().forall(i => {
    val e = s.welcome_events[i]
    e.input.welcome_success implies e.replacement_published
  })
  val NV_P_KP_WELCOME_REPLACE_01 = s.welcome_events.indices().exists(i =>
    s.welcome_events[i].input.welcome_success and s.welcome_events[i].replacement_published)

  // P-KP-MONITOR-01 (L174-L177): monitoring a foreign publication republishes a
  // new KeyPackage of the slot's suite later than every observed publication.
  val P_KP_MONITOR_01 = s.monitor_events.indices().forall(i => {
    val e = s.monitor_events[i]
    val x = e.input
    and {
      e.published == x.serves_other,
      e.published implies e.new_time > x.max_other_time,
      not(e.published) implies e.new_time == x.max_other_time,
      e.kp_suite == x.slot_suite
    }
  })
  val NV_P_KP_MONITOR_01 = s.monitor_events.indices().exists(i =>
    s.monitor_events[i].published and s.monitor_events[i].kp_suite == kpPq and
      s.monitor_events[i].new_time > s.monitor_events[i].input.max_other_time)

  // P-KP-DELETE-AHEAD-01 (L183-L186): delete-ahead is only for the device's own
  // slot and republishes later than every other publication found there.
  val P_KP_DELETE_AHEAD_01 = s.delete_ahead_events.indices().forall(i => {
    val e = s.delete_ahead_events[i]
    val x = e.input
    and {
      e.delete_requested implies x.own_slot,
      e.published implies x.own_slot,
      e.published implies e.new_time > x.max_other_time,
      not(x.own_slot) implies not(e.published)
    }
  })
  val NV_P_KP_DELETE_AHEAD_01 = s.delete_ahead_events.indices().exists(i =>
    s.delete_ahead_events[i].published and s.delete_ahead_events[i].input.own_slot and
      s.delete_ahead_events[i].new_time > s.delete_ahead_events[i].input.max_other_time)

  // P-KP-EMPTY-SLOT-01 (L192-L195): an unbounded read of an emptied accepted slot
  // publishes a new KeyPackage, not the latest one again.
  val P_KP_EMPTY_SLOT_01 = s.empty_slot_events.indices().forall(i => {
    val e = s.empty_slot_events[i]
    and {
      e.published == e.input.read_empty,
      e.published implies not(e.is_latest_again),
      not(e.published) implies not(e.is_latest_again),
      e.published implies e.kp_suite == e.input.slot_suite
    }
  })
  val NV_P_KP_EMPTY_SLOT_01 = s.empty_slot_events.indices().exists(i =>
    s.empty_slot_events[i].published and not(s.empty_slot_events[i].is_latest_again))

  // P-KP-REPUBLISH-SECONDARY-01 (L195-L198): republishing the primary after a
  // whole-slot deletion republishes every active secondary slot later than it.
  val P_KP_REPUBLISH_SECONDARY_01 = s.primary_republish_events.indices().forall(i => {
    val e = s.primary_republish_events[i]
    val x = e.input
    and {
      (x.primary_republished and x.whole_slot_deleted) implies
        (e.after.keys() == x.before.keys() and
          x.before.keys().forall(id => e.after.get(id) > x.delete_time))
    }
  })
  val NV_P_KP_REPUBLISH_SECONDARY_01 = s.primary_republish_events.indices().exists(i => {
    val e = s.primary_republish_events[i]
    e.input.whole_slot_deleted and e.input.primary_republished and
      e.after.keys().size() > 1 and
      e.after.keys().forall(id => e.after.get(id) > e.input.delete_time)
  })

  // P-KP-SIGNOUT-SLOTS-01 (L216-L217): signing out deletes every own active slot
  // via the transport deletion mechanism and no foreign slot.
  val P_KP_SIGNOUT_SLOTS_01 = s.signout_slot_events.indices().forall(i => {
    val e = s.signout_slot_events[i]
    and {
      e.deleted_slots == e.input.own_slots,
      e.deleted_slots.intersect(e.input.foreign_slots).size() == 0,
      e.deletion_method == "transport_delete"
    }
  })
  val NV_P_KP_SIGNOUT_SLOTS_01 = s.signout_slot_events.indices().exists(i =>
    s.signout_slot_events[i].input.own_slots.size() > 0 and
      s.signout_slot_events[i].input.foreign_slots.size() > 0 and
      s.signout_slot_events[i].deleted_slots == s.signout_slot_events[i].input.own_slots)

  // P-KP-STOP-SUITE-01 (L218-L220): intentionally stopping a non-primary suite
  // deletes its derived slot, omits it from primary capabilities, and updates the
  // device-group leaf when in one.
  val P_KP_STOP_SUITE_01 = s.stop_suite_events.indices().forall(i => {
    val e = s.stop_suite_events[i]
    val x = e.input
    val shouldStop = x.remaining_signed_in and x.stopped_suite != kpClassical
    and {
      e.secondary_deleted == shouldStop,
      e.primary_caps_omit == shouldStop,
      e.leaf_updated == (shouldStop and x.in_device_group)
    }
  })
  val NV_P_KP_STOP_SUITE_01 = s.stop_suite_events.indices().exists(i =>
    s.stop_suite_events[i].secondary_deleted and
      s.stop_suite_events[i].primary_caps_omit and s.stop_suite_events[i].leaf_updated)

  // P-KP-SELECT-DEVICE-01 (L233-L235): at most one selected KeyPackage per
  // logical device in one Commit.
  val P_KP_SELECT_DEVICE_01 = s.selection_events.indices().forall(i => {
    val e = s.selection_events[i]
    e.selected.subseteq(e.scenario.candidates.keys()) and
      e.selected.forall(a => e.selected.forall(b =>
        e.scenario.candidates.get(a).logical_device == e.scenario.candidates.get(b).logical_device
          implies a == b))
  })
  val NV_P_KP_SELECT_DEVICE_01 = s.selection_events.indices().exists(i => {
    val e = s.selection_events[i]
    e.selected.size() > 0 and
      e.scenario.candidates.keys().exists(a =>
        e.scenario.candidates.keys().exists(b =>
          a != b and
            e.scenario.candidates.get(a).logical_device ==
              e.scenario.candidates.get(b).logical_device))
  })

  // P-KP-SELECT-VALIDATE-01 (L237-L239): malformed and deletion-covered
  // candidates are rejected before selection.
  val P_KP_SELECT_VALIDATE_01 = s.selection_events.indices().forall(i => {
    val e = s.selection_events[i]
    val sc = e.scenario
    e.selected.subseteq(sc.candidates.keys()) and
      e.selected.forall(id => {
        val c = sc.candidates.get(id)
        and {
          not(c.malformed),
          not(c.transport_deleted),
          not(c.slot_primary_deleted)
        }
      })
  })
  val NV_P_KP_SELECT_VALIDATE_01 = s.selection_events.indices().exists(i => {
    val e = s.selection_events[i]
    e.selected.size() > 0 and
      e.scenario.candidates.keys().exists(id => e.scenario.candidates.get(id).malformed)
  })

  // P-KP-ADD-RECEIVER-01 (L242-L243): a receiver applies the same candidate
  // checks on an authenticated Add even when it would exclude that KeyPackage.
  val P_KP_ADD_RECEIVER_01 = s.add_events.indices().forall(i => {
    val e = s.add_events[i]
    e.accepted == kpCandFiltered(e.candidate, e.required, e.suite, e.selection_time)
  })
  val NV_P_KP_ADD_RECEIVER_01 = s.add_events.indices().exists(i =>
    s.add_events[i].accepted and s.add_events[i].would_exclude)

  // P-KP-REQ-01 (L247-L248, L249-L251): founding uses the creator requirement
  // set and requirements come from the group, not from candidates found.
  val P_KP_REQ_01 = s.selection_events.indices().forall(i => {
    val e = s.selection_events[i]
    val sc = e.scenario
    e.effective_required == (if (sc.founding) sc.creator_required else sc.group_required)
  })
  val NV_P_KP_REQ_01 = s.selection_events.indices().exists(i =>
    s.selection_events[i].scenario.founding and
      s.selection_events[i].effective_required.size() > 0)

  // P-KP-COMPAT-01 (L248-L249): an incompatible candidate is never selected.
  val P_KP_COMPAT_01 = s.selection_events.indices().forall(i => {
    val e = s.selection_events[i]
    val sc = e.scenario
    e.selected.subseteq(sc.candidates.keys()) and
      e.selected.forall(id =>
        kpCandCompat(sc.candidates.get(id), e.effective_required, sc.group_suite))
  })
  val NV_P_KP_COMPAT_01 = s.selection_events.indices().exists(i => {
    val e = s.selection_events[i]
    val sc = e.scenario
    e.selected.size() > 0 and
      sc.candidates.keys().exists(id =>
        not(kpCandCompat(sc.candidates.get(id), e.effective_required, sc.group_suite)))
  })

  // P-KP-VALIDITY-01 (L293-L294): freshness creates no group state and never
  // overrides decoded validity, credential/proof validity, compatibility or
  // transport author binding.
  val P_KP_VALIDITY_01 = s.selection_events.indices().forall(i => {
    val e = s.selection_events[i]
    val sc = e.scenario
    and {
      e.group_state_after == e.group_state_before,
      e.selected.subseteq(sc.candidates.keys()),
      e.selected.forall(id => {
        val c = sc.candidates.get(id)
        kpCandCore(c, sc.selection_time) and
          kpCandCompat(c, e.effective_required, sc.group_suite)
      })
    }
  })
  val NV_P_KP_VALIDITY_01 = s.selection_events.indices().exists(i => {
    val e = s.selection_events[i]
    e.selected.size() > 0 and
      e.selected.exists(id => kpFresh(e.scenario.candidates.get(id), e.scenario.selection_time)) and
      e.group_state_after == e.group_state_before
  })

  // P-KP-SELECT-ALL-01 (L278-L279): every valid, fresh per-device candidate is
  // selected (up to the 20-device limit checked separately).
  val P_KP_SELECT_ALL_01 = s.selection_events.indices().forall(i => {
    val e = s.selection_events[i]
    val sc = e.scenario
    val fresh = kpFreshIds(sc)
    fresh.size() > 0 implies
      (if (fresh.size() <= kpMaxSelected) e.selected == fresh
       else e.selected.subseteq(fresh))
  })
  val NV_P_KP_SELECT_ALL_01 = s.selection_events.indices().exists(i =>
    s.selection_events[i].selected.size() >= 2)

  // P-KP-SELECT-LIMIT-01 (L279-L280): at most 20 logical devices per account per
  // Commit; more than 20 fresh candidates selects the 20 highest-ranked.
  val P_KP_SELECT_LIMIT_01 = s.selection_events.indices().forall(i => {
    val e = s.selection_events[i]
    val sc = e.scenario
    val fresh = kpFreshIds(sc)
    and {
      e.selected.size() <= kpMaxSelected,
      fresh.size() > kpMaxSelected implies
        e.selected == kpTopN(fresh, sc.candidates, kpMaxSelected)
    }
  })
  val NV_P_KP_SELECT_LIMIT_01 = s.selection_events.indices().exists(i => {
    val e = s.selection_events[i]
    kpFreshIds(e.scenario).size() > kpMaxSelected and e.selected.size() == kpMaxSelected
  })

  // P-KP-SELECT-FALLBACK-01 (L281-L282): with no fresh candidate, at most the
  // single highest-ranked valid candidate is selected.
  val P_KP_SELECT_FALLBACK_01 = s.selection_events.indices().forall(i => {
    val e = s.selection_events[i]
    val sc = e.scenario
    val fresh = kpFreshIds(sc)
    val perDev = kpPerDeviceBestIds(sc)
    and {
      fresh.size() == 0 and perDev.size() > 0 implies
        (e.selected.size() <= 1 and
          (e.selected.size() == 1 implies e.selected == Set(kpHighest(perDev, sc.candidates)))),
      fresh.size() == 0 and perDev.size() == 0 implies e.selected == Set()
    }
  })
  val NV_P_KP_SELECT_FALLBACK_01 = s.selection_events.indices().exists(i => {
    val e = s.selection_events[i]
    kpFreshIds(e.scenario).size() == 0 and kpPerDeviceBestIds(e.scenario).size() > 0 and
      e.selected.size() == 1
  })

  // P-KP-REJECT-01 (L338, L346): a published KeyPackage is rejected when decoded
  // content, lifetime, credential, proof, transport author, encoding, required
  // capabilities or ref hint fails.
  val P_KP_REJECT_01 = s.publish_events.indices().forall(i => {
    val p = s.publish_events[i].publication
    s.publish_events[i].accepted implies kpPubRejectOk(p)
  })
  val NV_P_KP_REJECT_01 = s.publish_events.indices().exists(i =>
    s.publish_events[i].accepted and
      s.publish_events[i].publication.encoding_valid and
      s.publish_events[i].publication.lifetime_present)

  // ---- Witnesses ----
  run PropertyWitness_P_KP_PROOF_01 = init
    .then(attemptPublish(basePub))
    .then(attemptPublish(v3Pub))
    .then(attemptPublish(basePub.with("proof_v2_present", false)))
    .then(attemptPublish(basePub.with("proof_v2_valid", false)))
    .then(attemptPublish(basePub.with("proof_v2_binds", false)))
    .then(attemptPublish(v3Pub.with("proof_v3_present", false)))
    .expect(P_KP_PROOF_01 and NV_P_KP_PROOF_01 and
      s.publish_events[0].accepted and s.publish_events[1].accepted and
      not(s.publish_events[2].accepted) and not(s.publish_events[3].accepted) and
      not(s.publish_events[4].accepted) and not(s.publish_events[5].accepted))

  run PropertyWitness_P_KP_ADVERTISE_01 = init
    .then(attemptPublish(basePub))
    .then(attemptPublish(v3Pub))
    .then(attemptPublish(basePub.with("advertised_components", Set())))
    .then(attemptPublish(v3Pub.with("advertised_components", Set(ProofV2))))
    .expect(P_KP_ADVERTISE_01 and NV_P_KP_ADVERTISE_01 and
      s.publish_events[0].accepted and s.publish_events[1].accepted and
      not(s.publish_events[2].accepted) and not(s.publish_events[3].accepted))

  run PropertyWitness_P_KP_CAPCHANGE_01 = init
    .then(applyCapabilityChange(Set(ProofV2), Set(ProofV2, FeatureDevices)))
    .then(applyCapabilityChange(Set(ProofV2), Set(ProofV2)))
    .expect(P_KP_CAPCHANGE_01 and NV_P_KP_CAPCHANGE_01 and
      s.cap_events[0].replacement_published and
      s.cap_events[0].supported_after.subseteq(s.cap_events[0].replacement_advertised) and
      not(s.cap_events[1].replacement_published))

  run PropertyWitness_P_KP_CAPRETAIN_01 = init
    .then(applyCapabilityChange(Set(ProofV2, FeatureDevices), Set(ProofV2, FeatureDevices, ProofV3)))
    .expect(P_KP_CAPRETAIN_01 and NV_P_KP_CAPRETAIN_01 and
      s.cap_events[0].replacement_published and
      s.cap_events[0].supported_before.intersect(s.cap_events[0].supported_after)
        .subseteq(s.cap_events[0].replacement_advertised))

  run PropertyWitness_P_KP_LASTRESORT_01 = init
    .then(attemptPublish(basePub.with("last_resort", true).with("outer_last_resort_entry", true)))
    .then(attemptPublish(basePub.with("outer_last_resort_entry", true)))
    .expect(P_KP_LASTRESORT_01 and NV_P_KP_LASTRESORT_01 and
      s.publish_events[0].accepted and not(s.publish_events[1].accepted))

  run PropertyWitness_P_KP_MULTIDEVICE_01 = init
    .then(attemptDeviceSignIn(1, 1))
    .then(attemptDeviceSignIn(1, 2))
    .expect(P_KP_MULTIDEVICE_01 and NV_P_KP_MULTIDEVICE_01 and
      s.device_events[0].accepted and s.device_events[1].accepted and
      s.account_devices.get(1) == Set(1, 2))

  run PropertyWitness_P_KP_SLOTS_01 = init
    .then(attemptPublish(basePub.with("slot_kind", "secondary").with("slot_suite", pq)
      .with("slot_derived_for", pq).with("kp_suite", pq).with("slot", 2)))
    .then(attemptPublish(basePub.with("slot_kind", "secondary").with("slot_suite", pq)
      .with("slot_derived_for", 33).with("kp_suite", pq).with("slot", 2)))
    .then(attemptPublish(basePub.with("slot_kind", "secondary").with("slot_suite", classical)
      .with("slot_derived_for", classical).with("kp_suite", classical).with("slot", 2)))
    .then(attemptPublish(basePub.with("slot_kind", "extra_random").with("slot_suite", pq)
      .with("slot_derived_for", pq).with("kp_suite", pq).with("slot", 2)))
    .expect(P_KP_SLOTS_01 and NV_P_KP_SLOTS_01 and
      s.publish_events[0].accepted and not(s.publish_events[1].accepted) and
      not(s.publish_events[2].accepted) and not(s.publish_events[3].accepted))

  run PropertyWitness_P_KP_SLOT_OWNER_01 = init
    .then(attemptSlotOp("delete", 1, 1, false))
    .then(attemptSlotOp("delete", 1, 2, false))
    .then(attemptSlotOp("delete", 1, 2, true))
    .then(attemptPublish(basePub))
    .then(attemptPublish(basePub.with("slot_owner", 2)))
    .then(attemptPublish(basePub.with("slot_owner", 2).with("feature_allows_foreign", true)))
    .expect(P_KP_SLOT_OWNER_01 and NV_P_KP_SLOT_OWNER_01 and
      s.slot_events[0].accepted and not(s.slot_events[1].accepted) and
      s.slot_events[2].accepted and s.publish_events[0].accepted and
      not(s.publish_events[1].accepted) and s.publish_events[2].accepted)

  run PropertyWitness_P_KP_LIFETIME_01 = init
    .then(attemptPublish(basePub))
    .then(attemptPublish(basePub.with("lifetime_present", false)))
    .then(attemptPublish(basePub.with("not_before", 1700001000)))
    .then(attemptPublish(basePub.with("not_after", 1699999000)))
    .then(attemptPublish(basePub.with("not_after", 1705261201)))
    .expect(P_KP_LIFETIME_01 and NV_P_KP_LIFETIME_01 and
      s.publish_events[0].accepted and not(s.publish_events[1].accepted) and
      not(s.publish_events[2].accepted) and not(s.publish_events[3].accepted) and
      not(s.publish_events[4].accepted))

  run PropertyWitness_P_KP_REFRESH_01 = init
    .then(recordRefresh(true, classical, "weekly"))
    .then(recordRefresh(false, classical, "weekly"))
    .then(recordRefresh(true, classical, "unrelated"))
    .then(recordRefresh(true, pq, "welcome_consumed"))
    .expect(P_KP_REFRESH_01 and NV_P_KP_REFRESH_01 and
      s.refresh_events[0].published and not(s.refresh_events[1].published) and
      not(s.refresh_events[2].published) and s.refresh_events[3].published and
      s.refresh_events[3].kp_suite == pq)

  run PropertyWitness_P_KP_SUPERSEDED_01 = init
    .then(attemptSuperseded({ consumed: false, confirmed_at: 1000000, not_after: 2000000, now: 1000100 }))
    .then(attemptSuperseded({ consumed: false, confirmed_at: 1000000, not_after: 2000000, now: 1086400 }))
    .then(attemptSuperseded({ consumed: false, confirmed_at: 1000000, not_after: 1050000, now: 1050000 }))
    .then(attemptSuperseded({ consumed: true, confirmed_at: 1000000, not_after: 2000000, now: 1000100 }))
    .expect(P_KP_SUPERSEDED_01 and NV_P_KP_SUPERSEDED_01 and
      s.superseded_events[0].retained and not(s.superseded_events[1].retained) and
      not(s.superseded_events[2].retained) and not(s.superseded_events[3].retained) and
      s.superseded_events[0].keep_window == 1086400)

  run PropertyWitness_P_KP_INITKEY_NONLR_01 = init
    .then(attemptWelcome({ welcome_success: true, last_resort: false, replacement_confirmed_at: 1000000,
      not_after: 2000000, now: 1000100, init_key_before: true }))
    .then(attemptWelcome({ welcome_success: false, last_resort: false, replacement_confirmed_at: 1000000,
      not_after: 2000000, now: 1000100, init_key_before: true }))
    .expect(P_KP_INITKEY_NONLR_01 and NV_P_KP_INITKEY_NONLR_01 and
      not(s.welcome_events[0].init_key_after) and s.welcome_events[1].init_key_after)

  run PropertyWitness_P_KP_INITKEY_LR_01 = init
    .then(attemptWelcome({ welcome_success: true, last_resort: true, replacement_confirmed_at: 1000000,
      not_after: 2000000, now: 1000100, init_key_before: true }))
    .then(attemptWelcome({ welcome_success: true, last_resort: true, replacement_confirmed_at: 1000000,
      not_after: 2000000, now: 1086400, init_key_before: true }))
    .then(attemptWelcome({ welcome_success: true, last_resort: true, replacement_confirmed_at: 1000000,
      not_after: 1050000, now: 1050000, init_key_before: true }))
    .expect(P_KP_INITKEY_LR_01 and NV_P_KP_INITKEY_LR_01 and
      s.welcome_events[0].init_key_after and not(s.welcome_events[1].init_key_after) and
      not(s.welcome_events[2].init_key_after))

  run PropertyWitness_P_KP_BOUNDS_01 = init
    .then(attemptRetention({ grace_end: 1086400, not_after: 2000000, policy_extends: true }))
    .then(attemptRetention({ grace_end: 1086400, not_after: 2000000, policy_extends: false }))
    .then(attemptRetention({ grace_end: 1086400, not_after: 1050000, policy_extends: true }))
    .expect(P_KP_BOUNDS_01 and NV_P_KP_BOUNDS_01 and
      s.retention_events[0].effective_deadline == 1086400 and
      s.retention_events[1].effective_deadline == 1086400 and
      s.retention_events[2].effective_deadline == 1050000)

  run PropertyWitness_P_KP_SIGNEDOUT_KEY_01 = init
    .then(attemptSignOutKey({ choose_delete: true, present_before: true }))
    .then(attemptSignOutKey({ choose_delete: false, present_before: true }))
    .then(attemptSignOutKey({ choose_delete: true, present_before: false }))
    .expect(P_KP_SIGNEDOUT_KEY_01 and NV_P_KP_SIGNEDOUT_KEY_01 and
      s.signout_key_events[0].signed_out and
      not(s.signout_key_events[0].accepts_welcomes_after) and
      s.signout_key_events[0].early_deletion_allowed and
      s.signout_key_events[0].deleted_at_once and
      not(s.signout_key_events[0].present_after) and
      not(s.signout_key_events[1].deleted_at_once) and
      s.signout_key_events[1].present_after and
      not(s.signout_key_events[2].present_after))

  run PropertyWitness_P_KP_EARLY_DELETE_01 = init
    .then(attemptEarlyDelete({ still_accepting: false, deletion_requested: true }))
    .then(attemptEarlyDelete({ still_accepting: false, deletion_requested: false }))
    .then(attemptEarlyDelete({ still_accepting: true, deletion_requested: true }))
    .then(attemptEarlyDelete({ still_accepting: true, deletion_requested: false }))
    .expect(P_KP_EARLY_DELETE_01 and NV_P_KP_EARLY_DELETE_01 and
      s.early_events[0].permitted and s.early_events[0].deleted and
      not(s.early_events[1].deleted) and not(s.early_events[2].permitted) and
      not(s.early_events[2].deleted) and not(s.early_events[3].permitted) and
      not(s.early_events[3].deleted))

  run PropertyWitness_P_KP_WELCOME_FAIL_01 = init
    .then(attemptWelcome({ welcome_success: true, last_resort: false, replacement_confirmed_at: 1000000,
      not_after: 2000000, now: 1000100, init_key_before: true }))
    .then(attemptWelcome({ welcome_success: false, last_resort: false, replacement_confirmed_at: 1000000,
      not_after: 2000000, now: 1000100, init_key_before: true }))
    .expect(P_KP_WELCOME_FAIL_01 and NV_P_KP_WELCOME_FAIL_01 and
      s.welcome_events[0].rotated and not(s.welcome_events[0].init_key_after) and
      not(s.welcome_events[1].rotated) and s.welcome_events[1].init_key_after and
      not(s.welcome_events[1].replacement_published))

  run PropertyWitness_P_KP_WELCOME_REPLACE_01 = init
    .then(attemptWelcome({ welcome_success: true, last_resort: false, replacement_confirmed_at: 2000000,
      not_after: 3000000, now: 2000100, init_key_before: true }))
    .then(attemptWelcome({ welcome_success: false, last_resort: false, replacement_confirmed_at: 2000000,
      not_after: 3000000, now: 2000100, init_key_before: true }))
    .expect(P_KP_WELCOME_REPLACE_01 and NV_P_KP_WELCOME_REPLACE_01 and
      s.welcome_events[0].replacement_published and
      not(s.welcome_events[1].replacement_published))

  run PropertyWitness_P_KP_MONITOR_01 = init
    .then(attemptMonitor({ serves_other: true, max_other_time: 100, slot_suite: classical }))
    .then(attemptMonitor({ serves_other: true, max_other_time: 200, slot_suite: pq }))
    .then(attemptMonitor({ serves_other: false, max_other_time: 100, slot_suite: classical }))
    .expect(P_KP_MONITOR_01 and NV_P_KP_MONITOR_01 and
      s.monitor_events[0].published and s.monitor_events[0].new_time > 100 and
      s.monitor_events[1].published and s.monitor_events[1].kp_suite == pq and
      not(s.monitor_events[2].published) and s.monitor_events[2].new_time == 100)

  run PropertyWitness_P_KP_DELETE_AHEAD_01 = init
    .then(attemptDeleteAhead({ own_slot: true, max_other_time: 300 }))
    .then(attemptDeleteAhead({ own_slot: false, max_other_time: 300 }))
    .expect(P_KP_DELETE_AHEAD_01 and NV_P_KP_DELETE_AHEAD_01 and
      s.delete_ahead_events[0].delete_requested and s.delete_ahead_events[0].published and
      s.delete_ahead_events[0].new_time > 300 and
      not(s.delete_ahead_events[1].delete_requested) and
      not(s.delete_ahead_events[1].published) and s.delete_ahead_events[1].new_time == 0)

  run PropertyWitness_P_KP_EMPTY_SLOT_01 = init
    .then(attemptEmptySlot({ read_empty: true, slot_suite: classical }))
    .then(attemptEmptySlot({ read_empty: true, slot_suite: pq }))
    .then(attemptEmptySlot({ read_empty: false, slot_suite: classical }))
    .expect(P_KP_EMPTY_SLOT_01 and NV_P_KP_EMPTY_SLOT_01 and
      s.empty_slot_events[0].published and not(s.empty_slot_events[0].is_latest_again) and
      s.empty_slot_events[0].kp_suite == classical and
      s.empty_slot_events[1].published and s.empty_slot_events[1].kp_suite == pq and
      not(s.empty_slot_events[2].published))

  run PropertyWitness_P_KP_REPUBLISH_SECONDARY_01 = init
    .then(attemptPrimaryRepublish({ whole_slot_deleted: true, primary_republished: true,
      delete_time: 300, before: Map(1 -> 100, 32 -> 200) }))
    .then(attemptPrimaryRepublish({ whole_slot_deleted: false, primary_republished: true,
      delete_time: 300, before: Map(1 -> 100) }))
    .expect(P_KP_REPUBLISH_SECONDARY_01 and NV_P_KP_REPUBLISH_SECONDARY_01 and
      s.primary_republish_events[0].after.get(1) > 300 and
      s.primary_republish_events[0].after.get(32) > 300 and
      s.primary_republish_events[1].after == Map(1 -> 100))

  run PropertyWitness_P_KP_SIGNOUT_SLOTS_01 = init
    .then(attemptSignOutSlots({ own_slots: Set(1, 32), foreign_slots: Set(2) }))
    .then(attemptSignOutSlots({ own_slots: Set(1), foreign_slots: Set(2, 32) }))
    .then(attemptSignOutSlots({ own_slots: Set(), foreign_slots: Set(2) }))
    .expect(P_KP_SIGNOUT_SLOTS_01 and NV_P_KP_SIGNOUT_SLOTS_01 and
      s.signout_slot_events[0].deleted_slots == Set(1, 32) and
      s.signout_slot_events[0].deleted_slots.intersect(Set(2)).size() == 0 and
      s.signout_slot_events[0].deletion_method == "transport_delete" and
      s.signout_slot_events[1].deleted_slots == Set(1) and
      s.signout_slot_events[2].deleted_slots == Set())

  run PropertyWitness_P_KP_STOP_SUITE_01 = init
    .then(attemptStopSuite({ remaining_signed_in: true, stopped_suite: pq, in_device_group: true }))
    .then(attemptStopSuite({ remaining_signed_in: true, stopped_suite: pq, in_device_group: false }))
    .then(attemptStopSuite({ remaining_signed_in: false, stopped_suite: pq, in_device_group: true }))
    .expect(P_KP_STOP_SUITE_01 and NV_P_KP_STOP_SUITE_01 and
      s.stop_suite_events[0].secondary_deleted and s.stop_suite_events[0].primary_caps_omit and
      s.stop_suite_events[0].leaf_updated and
      s.stop_suite_events[1].secondary_deleted and s.stop_suite_events[1].primary_caps_omit and
      not(s.stop_suite_events[1].leaf_updated) and
      not(s.stop_suite_events[2].secondary_deleted) and
      not(s.stop_suite_events[2].primary_caps_omit))

  run PropertyWitness_P_KP_SELECT_DEVICE_01 = init
    .then(attemptSelection(ScenarioDupDevice))
    .expect(P_KP_SELECT_DEVICE_01 and NV_P_KP_SELECT_DEVICE_01 and
      s.selection_events[0].selected == Set(2))

  run PropertyWitness_P_KP_SELECT_VALIDATE_01 = init
    .then(attemptSelection(ScenarioMixed))
    .expect(P_KP_SELECT_VALIDATE_01 and NV_P_KP_SELECT_VALIDATE_01 and
      s.selection_events[0].selected == Set(1, 2))

  run PropertyWitness_P_KP_ADD_RECEIVER_01 = init
    .then(attemptAdd(AddCandidates.nth(0), Set(FeatureDevices), classical, 1700000000, true))
    .then(attemptAdd(AddCandidates.nth(1), Set(FeatureDevices), classical, 1700000000, true))
    .then(attemptAdd(AddCandidates.nth(2), Set(FeatureDevices), classical, 1700000000, true))
    .then(attemptAdd(AddCandidates.nth(3), Set(FeatureDevices), classical, 1700000000, true))
    .then(attemptAdd(AddCandidates.nth(0), Set(FeatureDevices), classical, 1700000000, false))
    .expect(P_KP_ADD_RECEIVER_01 and NV_P_KP_ADD_RECEIVER_01 and
      s.add_events[0].accepted and not(s.add_events[1].accepted) and
      not(s.add_events[2].accepted) and not(s.add_events[3].accepted) and
      s.add_events[4].accepted)

  run PropertyWitness_P_KP_REQ_01 = init
    .then(attemptSelection(ScenarioFounding))
    .then(attemptSelection(ScenarioDropRequirement))
    .expect(P_KP_REQ_01 and NV_P_KP_REQ_01 and
      s.selection_events[0].effective_required == Set(FeatureDevices) and
      s.selection_events[1].effective_required == Set(FeatureDevices) and
      s.selection_events[0].effective_required != s.selection_events[0].scenario.group_required)

  run PropertyWitness_P_KP_COMPAT_01 = init
    .then(attemptSelection(ScenarioDropRequirement))
    .then(attemptSelection(ScenarioMixed))
    .expect(P_KP_COMPAT_01 and NV_P_KP_COMPAT_01 and
      s.selection_events[0].selected == Set() and
      s.selection_events[1].selected == Set(1, 2))

  run PropertyWitness_P_KP_VALIDITY_01 = init
    .then(attemptSelection(ScenarioMixed))
    .expect(P_KP_VALIDITY_01 and NV_P_KP_VALIDITY_01 and
      s.selection_events[0].selected == Set(1, 2) and
      s.selection_events[0].group_state_after == s.selection_events[0].group_state_before)

  run PropertyWitness_P_KP_SELECT_ALL_01 = init
    .then(attemptSelection(ScenarioMixed))
    .expect(P_KP_SELECT_ALL_01 and NV_P_KP_SELECT_ALL_01 and
      s.selection_events[0].selected == Set(1, 2))

  run PropertyWitness_P_KP_SELECT_LIMIT_01 = init
    .then(attemptSelection(ScenarioLimit))
    .expect(P_KP_SELECT_LIMIT_01 and NV_P_KP_SELECT_LIMIT_01 and
      s.selection_events[0].selected.size() == 20)

  run PropertyWitness_P_KP_SELECT_FALLBACK_01 = init
    .then(attemptSelection(ScenarioStale))
    .expect(P_KP_SELECT_FALLBACK_01 and NV_P_KP_SELECT_FALLBACK_01 and
      s.selection_events[0].selected == Set(3))

  run PropertyWitness_P_KP_REJECT_01 = init
    .then(attemptPublish(basePub))
    .then(attemptPublish(basePub.with("decoded_valid", false)))
    .then(attemptPublish(basePub.with("lifetime_present", false)))
    .then(attemptPublish(basePub.with("credential_valid", false)))
    .then(attemptPublish(basePub.with("proof_v2_valid", false)))
    .then(attemptPublish(basePub.with("transport_author_ok", false)))
    .then(attemptPublish(basePub.with("encoding_valid", false)))
    .then(attemptPublish(basePub.with("required_caps_ok", false)))
    .then(attemptPublish(basePub.with("ref_hint_present", true).with("ref_hint_matches", false)))
    .then(attemptPublish(basePub.with("advertised_components", Set())))
    .expect(P_KP_REJECT_01 and NV_P_KP_REJECT_01 and
      s.publish_events[0].accepted and not(s.publish_events[1].accepted) and
      not(s.publish_events[2].accepted) and not(s.publish_events[3].accepted) and
      not(s.publish_events[4].accepted) and not(s.publish_events[5].accepted) and
      not(s.publish_events[6].accepted) and not(s.publish_events[7].accepted) and
      not(s.publish_events[8].accepted) and not(s.publish_events[9].accepted))
}
