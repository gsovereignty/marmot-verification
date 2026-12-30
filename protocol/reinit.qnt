// Draft ReInit semantics: phases, offer binding/deadline, predecessor guards, atomic erasure and Welcome dedup.
module reinit {
  import types.* from "./types"

  type Offer = {
    id: int,
    ciphersuite: int,
    staged: bool,
    leaf_binding_ok: bool,
    new_extensions_ok: bool,
    not_after: int
  }

  type Welcome = {
    id: int,
    non_reinit: bool,
    epoch: int,
    has_0x8010: bool,
    old_group_matches_disbanded: bool,
    group_id_matches_new: bool,
    trusted_handoff: bool
  }

  type WelcomeContext = {
    phase: int,
    old_status: str,
    pending_settle: bool,
    reinit_info_present: bool,
    psk_present: bool
  }

  type RState = {
    phase: int,
    old_suite: int,
    new_suite: int,
    device_group: bool,
    primary_creator: bool,
    pending_settle: bool,
    old_terminal: bool,
    reinit_info_present: bool,
    gnew_installed: bool,
    psk_present: bool,
    offers_erased: bool,
    reinit_settled_at: int,
    now: int,
    offer_not_after_present: bool,
    offer_not_after: int,
    abandonment_deadline: int,
    old_status: str,
    offers: int -> Offer,
    welcomes: int -> Welcome,
    welcomeContexts: int -> WelcomeContext,
    accepted_welcomes: Set[int],
    welcome_install_count: int,
    last_outcome: str,
    outcomes: int -> str,
    nextId: int
  }

  var s: RState

  pure val Classical = 1
  pure val PQ = 32
  pure val MaxOfferLifetime = 7261200

  // ReInit is active only while ReInitInfo supplies resumption PSK material.
  // Install, abandonment, or explicit dismissal clears it, after which the
  // predecessor guard stops applying.
  pure def reinitActive(st: RState): bool =
    st.reinit_info_present and st.psk_present

  pure def selectableOffers(st: RState): Set[int] =
    st.offers.keys().filter(oid => {
      val o = st.offers.get(oid)
      if (st.primary_creator) o.staged else
        (o.ciphersuite == st.new_suite and o.leaf_binding_ok and o.new_extensions_ok)
    })

  pure def offerNotAfterPresentRule(st: RState): bool =
    selectableOffers(st).size() > 0

  pure def offerNotAfterRule(st: RState): int =
    if (not(offerNotAfterPresentRule(st))) 0
    else if (st.primary_creator)
      selectableOffers(st).map(oid => st.offers.get(oid).not_after).fold(MaxOfferLifetime + st.reinit_settled_at, (acc, x) => if (x < acc) x else acc)
    else
      selectableOffers(st).map(oid => st.offers.get(oid).not_after).fold(0, (acc, x) => if (x > acc) x else acc)

  pure def abandonmentDeadlineRule(st: RState): int = {
    val bound = st.reinit_settled_at + MaxOfferLifetime
    if (not(offerNotAfterPresentRule(st))) bound
    else {
      val offerNa = offerNotAfterRule(st)
      if (offerNa < bound) offerNa else bound
    }
  }

  pure def welcomeDecision(phase: int, oldStatus: str, pendingSettle: bool,
                           infoPresent: bool, pskPresent: bool, w: Welcome): str =
    if (w.non_reinit) {
      if (w.trusted_handoff) "trusted_handoff"
      else if (w.epoch < 1) "ordinary_join"
      else if (pendingSettle) "deferred_non_reinit"
      else if (oldStatus == "Disbanded" and w.has_0x8010 and w.old_group_matches_disbanded) "ReInitPredecessorMismatch"
      else if (oldStatus == "Reinitialized" and infoPresent and pskPresent and
               (w.group_id_matches_new or (w.has_0x8010 and w.old_group_matches_disbanded))) "ReInitPredecessorMismatch"
      else "ordinary_join"
    } else if (phase == 2 or phase == 1) "reinit_welcome_candidate"
    else "reinit_welcome_unexpected"

  pure def welcomeDispositionRule(st: RState, w: Welcome): str =
    welcomeDecision(st.phase, st.old_status, st.pending_settle, st.reinit_info_present, st.psk_present, w)

  pure def welcomeValidForInstall(st: RState, w: Welcome): bool =
    not(w.non_reinit) and (st.phase == 2) and st.old_terminal and st.reinit_info_present

  action init = all {
    s' = {
      phase: 0, old_suite: Classical, new_suite: PQ, device_group: false, primary_creator: true,
      pending_settle: false, old_terminal: false, reinit_info_present: false, gnew_installed: false,
      psk_present: false, offers_erased: false, reinit_settled_at: 0, now: 0,
      offer_not_after_present: false, offer_not_after: 0, abandonment_deadline: 0,
      old_status: "Stable", offers: Map(), welcomes: Map(), welcomeContexts: Map(), accepted_welcomes: Set(), welcome_install_count: 0,
      last_outcome: "initialized", outcomes: Map(), nextId: 1
    }
  }

  action addOffer(o: Offer): bool = all {
    not(s.offers.keys().contains(o.id)),
    s.phase < 2,
    s' = s.with("offers", s.offers.put(o.id, o))
      .with("nextId", if (o.id >= s.nextId) o.id + 1 else s.nextId)
  }

  action tick(delta: int): bool = all {
    delta >= 0,
    s' = s.with("now", s.now + delta)
  }

  action initiate: bool = all {
    s.phase == 0,
    not(s.device_group),
    s.primary_creator,
    s.new_suite != s.old_suite,
    not(s.gnew_installed),
    s' = s.with("phase", 1).with("psk_present", true).with("last_outcome", "gate_prepared")
  }

  action rejectDeviceGroup: bool = all {
    s.phase == 0 and s.device_group,
    s' = s.with("last_outcome", "rejected_device_group")
  }

  action rejectDowngrade: bool = all {
    s.phase == 0 and not(s.device_group) and s.old_suite == PQ and s.new_suite == Classical,
    s' = s.with("last_outcome", "rejected_downgrade")
  }

  action settleReinit: bool = {
    val present = offerNotAfterPresentRule(s)
    val na = offerNotAfterRule(s)
    val deadline = if (not(present)) s.reinit_settled_at + MaxOfferLifetime else if (na < s.reinit_settled_at + MaxOfferLifetime) na else s.reinit_settled_at + MaxOfferLifetime
    all {
      s.phase == 1,
      s.primary_creator,
      s' = s.with("phase", 2)
        .with("old_terminal", true)
        .with("reinit_info_present", true)
        .with("old_status", "Reinitialized")
        .with("pending_settle", false)
        .with("offer_not_after_present", present)
        .with("offer_not_after", na)
        .with("abandonment_deadline", deadline)
        .with("last_outcome", "reinit_settled")
    }
  }

  action setOldStatus(status: str): bool = all {
    status == "Stable" or status == "Disbanded" or status == "Reinitialized" or status == "Unrecoverable",
    s' = s.with("old_status", status)
  }

  action processWelcome(w: Welcome): bool = {
    val disp = welcomeDispositionRule(s, w)
    val ctx: WelcomeContext = {
      phase: s.phase, old_status: s.old_status, pending_settle: s.pending_settle,
      reinit_info_present: s.reinit_info_present, psk_present: s.psk_present
    }
    all {
      s.welcomes.keys().forall(k => k != w.id),
      not(s.outcomes.keys().contains(w.id)),
      s' = s.with("outcomes", s.outcomes.put(w.id, disp))
        .with("welcomes", s.welcomes.put(w.id, w))
        .with("welcomeContexts", s.welcomeContexts.put(w.id, ctx))
        .with("last_outcome", disp)
        .with("nextId", if (w.id >= s.nextId) w.id + 1 else s.nextId)
    }
  }

  action acceptReinitWelcome(w: Welcome): bool = {
    val already = w.id.in(s.accepted_welcomes)
    all {
      welcomeValidForInstall(s, w),
      w.id >= 0,
      s' = s.with("accepted_welcomes", if (already) s.accepted_welcomes else s.accepted_welcomes.union(Set(w.id)))
        .with("welcome_install_count", if (already) s.welcome_install_count else s.welcome_install_count + 1)
        .with("last_outcome", if (already) "duplicate_welcome_ignored" else "reinit_welcome_installed")
    }
  }

  action installGnew(w: Welcome): bool = {
    val valid = welcomeValidForInstall(s, w)
    val already = w.id.in(s.accepted_welcomes)
    all {
      valid,
      not(already),
      s.phase == 2 and s.old_terminal and s.reinit_info_present,
      s' = s.with("phase", 3)
        .with("gnew_installed", true)
        .with("psk_present", false)
        .with("reinit_info_present", false)
        .with("offers_erased", true)
        .with("offers", Map())
        .with("accepted_welcomes", s.accepted_welcomes.union(Set(w.id)))
        .with("welcome_install_count", s.welcome_install_count + 1)
        .with("last_outcome", "gnew_installed")
    }
  }

  action abandonIfDue: bool = all {
    s.phase == 2 and s.reinit_info_present and not(s.gnew_installed),
    s.now >= s.abandonment_deadline,
    s' = s.with("phase", 4)
      .with("psk_present", false)
      .with("reinit_info_present", false)
      .with("offers_erased", true)
      .with("offers", Map())
      .with("last_outcome", "abandoned")
  }

  action dismissReinit: bool = all {
    s.phase == 2 and s.reinit_info_present and not(s.gnew_installed),
    s' = s.with("phase", 4)
      .with("psk_present", false)
      .with("reinit_info_present", false)
      .with("offers_erased", true)
      .with("offers", Map())
      .with("last_outcome", "dismissed")
  }

  action randomOffer = {
    nondet cs = Set(Classical, PQ).oneOf()
    nondet staged = Set(true, false).oneOf()
    nondet binding = Set(true, false).oneOf()
    nondet ext = Set(true, false).oneOf()
    nondet na = Set(50, 100, 150, 200).oneOf()
    all {
      s.nextId < 300,
      s.phase < 2,
      addOffer({ id: s.nextId, ciphersuite: cs, staged: staged, leaf_binding_ok: binding, new_extensions_ok: ext, not_after: na })
    }
  }

  action randomWelcome = {
    nondet nonReinit = Set(true, false).oneOf()
    nondet epoch = Set(0, 1, 2).oneOf()
    nondet has8010 = Set(true, false).oneOf()
    nondet disbandMatch = Set(true, false).oneOf()
    nondet newMatch = Set(true, false).oneOf()
    nondet trusted = Set(true, false).oneOf()
    all {
      s.nextId < 300,
      processWelcome({
        id: s.nextId, non_reinit: nonReinit, epoch: epoch, has_0x8010: has8010,
        old_group_matches_disbanded: disbandMatch, group_id_matches_new: newMatch, trusted_handoff: trusted
      })
    }
  }

  action randomTick = {
    nondet delta = Set(0, 1, 50).oneOf()
    tick(delta)
  }

  action randomOldStatus = {
    nondet status = Set("Stable", "Disbanded", "Reinitialized", "Unrecoverable").oneOf()
    setOldStatus(status)
  }

  action step = any {
    randomOffer,
    randomTick,
    initiate,
    settleReinit,
    randomOldStatus,
    randomWelcome,
    abandonIfDue,
    dismissReinit
  }
}
