// Draft ReInit semantics seen by one client of G_old: phases, offer selection and the
// predecessor-PSK abandonment deadline, Epoch-1 ReInit Welcome installation, creator
// Phase-2 construction, and the non-ReInit Welcome guards.
// Upstream: spec-source/protocol-core/reinit.md
//  - L72-75 `Reinitializing` gate, L88-97 ReInitInfo persistence at settlement;
//  - L105-130 creator Phase 2 (fail-closed offer lapse check, atomic erase);
//  - L140-196 Epoch-1 ReInit Welcome processing (dedup, deferral, predecessor checks,
//    atomic installation);
//  - L200-231 non-ReInit Welcomes and successor-id guards;
//  - L233-265 predecessor PSK abandonment deadline.
module reinit {
  import types.* from "./types"

  type Offer = {
    id: int,
    ciphersuite: int,
    // creator side: this offer was staged for the ReInit
    staged: bool,
    // member side: LeafNode[0x8010] binds the member's own old_leaf_keys entry
    leaf_binding_ok: bool,
    // member side: the LeafNode satisfies ReInitInfo.new_extensions
    new_extensions_ok: bool,
    not_after: int
  }

  // An Epoch-1 `usage = reinit` Welcome.
  type ReinitWelcome = {
    id: int,
    digest: int,
    epoch: int,
    // G_old is Stable and still inside the rollback horizon for psk_epoch (L152-155)
    predecessor_in_horizon: bool,
    // every ReInitInfo / GroupContext / GroupInfo.signer / leaf check of L161-187 passes
    binding_ok: bool
  }

  // An external Welcome carrying no `usage = reinit` resumption PSK.
  type Welcome = {
    id: int,
    has_0x8010: bool,
    // GroupContext[0x8010].old_group_id names this client's G_old
    names_old_group: bool,
    // GroupContext.group_id == ReInitInfo.new_group_id
    group_id_matches_new: bool,
    // trusted intra-device-group own-account hand-off (features/device-group.md)
    trusted_handoff: bool
  }

  // One processed Welcome with the security-relevant state before and after.
  type LogEntry = {
    wid: int,
    kind: str,
    outcome: str,
    phase_before: int,
    old_status_before: str,
    psk_before: bool,
    psk_after: bool,
    offers_before: Set[int],
    offers_after: Set[int],
    lineage_before: bool,
    lineage_after: bool,
    accepted_before: Set[int],
    accepted_after: Set[int]
  }

  type RState = {
    // 0 no ReInit; 1 unsettled ReInit candidate admitted; 2 settled (G_old Reinitialized,
    // ReInitInfo active); 3 G_new installed; 4 abandoned / dismissed / aborted
    phase: int,
    new_suite: int,
    primary_creator: bool,
    // G_old holds an admitted, unsettled ReInit candidate
    pending_settle: bool,
    gnew_installed: bool,
    // ReInitInfo.resumption_psk_secret is available
    psk_present: bool,
    // old_group_id -> new_group_id lineage recorded
    lineage: bool,
    reinit_settled_at: int,
    now: int,
    offer_not_after_present: bool,
    offer_not_after: int,
    abandonment_deadline: int,
    // offers held when the ReInit settled (the deadline's input)
    settled_offers: int -> Offer,
    ended_at: int,
    // lifecycle of G_old: Stable, Recovering, Reinitialized, Disbanded, Unrecoverable
    old_status: str,
    offers: int -> Offer,
    reinit_welcomes: int -> ReinitWelcome,
    welcomes: int -> Welcome,
    // welcome_digest values in accepted_reinit_welcomes
    accepted_welcomes: Set[int],
    welcome_install_count: int,
    log: List[LogEntry],
    last_outcome: str,
    outcomes: int -> str,
    nextId: int
  }

  var s: RState

  pure val Classical = 1
  pure val PQ = 32
  // reinit.md L238.
  pure val MaxOfferLifetime = 7261200

  // reinit.md L250-257: the offers the settled ReInit could have used.
  pure def selectableOffers(offers: int -> Offer, creator: bool, newSuite: int): Set[int] =
    offers.keys().filter(oid => {
      val o = offers.get(oid)
      if (creator) o.staged else
        (o.ciphersuite == newSuite and o.leaf_binding_ok and o.new_extensions_ok)
    })

  // reinit.md L250-251: creator -> minimum not_after over staged offers; member -> maximum
  // over its selectable offers. Only meaningful when the selectable set is not empty.
  pure def offerNotAfterRule(offers: int -> Offer, creator: bool, newSuite: int): int = {
    val times = selectableOffers(offers, creator, newSuite).map(oid => offers.get(oid).not_after)
    if (creator) times.fold(-1, (acc, x) => if (acc == -1 or x < acc) x else acc)
    else times.fold(-1, (acc, x) => if (x > acc) x else acc)
  }

  // reinit.md L240-246, L260-262.
  pure def abandonmentDeadlineRule(offers: int -> Offer, creator: bool, newSuite: int, settledAt: int): int = {
    val bound = settledAt + MaxOfferLifetime
    val na = offerNotAfterRule(offers, creator, newSuite)
    if (selectableOffers(offers, creator, newSuite).size() == 0) bound
    else if (na < bound) na else bound
  }

  // reinit.md L143-163 (the binding checks of L161-187 are abstracted by binding_ok).
  pure def reinitWelcomeDecision(st: RState, w: ReinitWelcome): str =
    if (w.epoch != 1) "invalid_encoding"
    else if (st.accepted_welcomes.contains(w.digest)) "duplicate"
    else if (st.old_status == "Recovering") "deferred"
    else if (st.old_status == "Stable") (if (w.predecessor_in_horizon) "deferred" else "ReInitPredecessorMismatch")
    else if (st.old_status == "Disbanded" or st.old_status == "Unrecoverable") "ReInitPredecessorMismatch"
    // Reinitialized from here on
    else if (not(st.psk_present)) "authorization_failed"
    else if (not(w.binding_ok)) "ReInitPredecessorMismatch"
    else "installed"

  // reinit.md L207-231.
  pure def welcomeDecision(st: RState, w: Welcome): str = {
    val namesTransition = w.group_id_matches_new or (w.has_0x8010 and w.names_old_group)
    if (w.trusted_handoff) "trusted_handoff"
    else if (st.pending_settle and namesTransition) "deferred"
    else if (st.old_status == "Disbanded" and w.has_0x8010 and w.names_old_group) "ReInitPredecessorMismatch"
    else if (st.old_status == "Reinitialized" and st.psk_present and namesTransition) "ReInitPredecessorMismatch"
    else "ordinary_join"
  }

  // reinit.md L262-265: erase the PSK and delete all unused offers, without a G_new.
  pure def abandoned(st: RState, why: str, at: int): RState =
    st.with("phase", 4).with("psk_present", false).with("offers", Map())
      .with("ended_at", at).with("last_outcome", why)

  // reinit.md L127-130 / L188-196: install G_new and, atomically, erase the PSK, delete
  // unused offers and record lineage.
  pure def installed(st: RState, why: str): RState =
    st.with("phase", 3).with("gnew_installed", true).with("psk_present", false).with("offers", Map())
      .with("lineage", true).with("ended_at", st.now).with("last_outcome", why)

  pure def logged(before: RState, after: RState, wid: int, kind: str, outcome: str): RState =
    after.with("log", before.log.append({
      wid: wid, kind: kind, outcome: outcome, phase_before: before.phase, old_status_before: before.old_status,
      psk_before: before.psk_present, psk_after: after.psk_present,
      offers_before: before.offers.keys(), offers_after: after.offers.keys(),
      lineage_before: before.lineage, lineage_after: after.lineage,
      accepted_before: before.accepted_welcomes, accepted_after: after.accepted_welcomes
    })).with("outcomes", before.outcomes.put(wid, outcome)).with("last_outcome", outcome)

  action init = all {
    s' = {
      phase: 0, new_suite: PQ, primary_creator: false, pending_settle: false, gnew_installed: false,
      psk_present: false, lineage: false, reinit_settled_at: -1, now: 0,
      offer_not_after_present: false, offer_not_after: 0, abandonment_deadline: 0, settled_offers: Map(),
      ended_at: -1, old_status: "Stable", offers: Map(), reinit_welcomes: Map(), welcomes: Map(),
      accepted_welcomes: Set(), welcome_install_count: 0, log: List(),
      last_outcome: "initialized", outcomes: Map(), nextId: 1
    }
  }

  action addOffer(o: Offer): bool = all {
    not(s.offers.keys().contains(o.id)),
    s.phase < 2,
    s' = s.with("offers", s.offers.put(o.id, o))
      .with("nextId", if (o.id >= s.nextId) o.id + 1 else s.nextId)
  }

  // Time passes. reinit.md L262-265: at now >= abandonment_deadline without an installed
  // G_new the client abandons, so the PSK never outlives the deadline.
  action tick(delta: int): bool = all {
    delta >= 0,
    s' = if (s.phase == 2 and s.now + delta >= s.abandonment_deadline)
        abandoned(s.with("now", s.now + delta), "abandoned", s.now + delta)
      else s.with("now", s.now + delta)
  }

  // A valid inline sole ReInit Commit is admitted for G_old (prepared locally by the
  // primary creator, or received by a member): G_old enters its mandatory pass.
  action observeReinit(asCreator: bool): bool = all {
    s.phase == 0,
    s.old_status == "Stable",
    s' = s.with("phase", 1).with("primary_creator", asCreator).with("pending_settle", true)
      .with("old_status", "Recovering").with("last_outcome", "reinit_candidate_admitted")
  }

  // The ReInit candidate loses branch selection: G_old continues.
  action reinitLoses: bool = all {
    s.phase == 1,
    s' = s.with("phase", 0).with("pending_settle", false).with("old_status", "Stable")
      .with("last_outcome", "reinit_lost")
  }

  // The ReInit Commit is selected: G_old becomes Reinitialized and ReInitInfo (including
  // resumption_psk_secret and abandonment_deadline) is persisted atomically (L88-97).
  action settleReinit: bool = {
    val present = selectableOffers(s.offers, s.primary_creator, s.new_suite).size() > 0
    val deadline = abandonmentDeadlineRule(s.offers, s.primary_creator, s.new_suite, s.now)
    val settled = s.with("phase", 2)
      .with("old_status", "Reinitialized")
      .with("pending_settle", false)
      .with("psk_present", true)
      .with("reinit_settled_at", s.now)
      .with("settled_offers", s.offers)
      .with("offer_not_after_present", present)
      .with("offer_not_after", if (present) offerNotAfterRule(s.offers, s.primary_creator, s.new_suite) else 0)
      .with("abandonment_deadline", deadline)
      .with("last_outcome", "reinit_settled")
    all {
      s.phase == 1,
      // L262-265: if every offer the ReInit could have used has already expired, the
      // deadline is not in the future and the client abandons at once.
      s' = if (s.now >= deadline) abandoned(settled, "abandoned", s.now) else settled
    }
  }

  action disbandOld: bool = all {
    s.phase == 0,
    s.old_status == "Stable",
    s' = s.with("old_status", "Disbanded").with("last_outcome", "old_disbanded")
  }

  action loseOldState: bool = all {
    s.phase == 0,
    s.old_status == "Stable",
    s' = s.with("old_status", "Unrecoverable").with("last_outcome", "old_unrecoverable")
  }

  // A member processes an Epoch-1 ReInit Welcome. A deferred Welcome may be processed
  // again; every other outcome is final for that Welcome id.
  action processReinitWelcome(w: ReinitWelcome): bool = {
    val outcome = reinitWelcomeDecision(s, w)
    val after =
      if (outcome == "installed")
        installed(s, "gnew_installed")
          .with("accepted_welcomes", s.accepted_welcomes.union(Set(w.digest)))
          .with("welcome_install_count", s.welcome_install_count + 1)
      else s
    all {
      not(s.primary_creator and s.phase >= 1),
      not(s.welcomes.keys().contains(w.id)),
      s.reinit_welcomes.keys().contains(w.id) implies
        (s.reinit_welcomes.get(w.id) == w and s.outcomes.get(w.id) == "deferred"),
      s' = logged(s, after, w.id, "reinit", outcome)
        .with("reinit_welcomes", s.reinit_welcomes.put(w.id, w))
        .with("nextId", if (w.id >= s.nextId) w.id + 1 else s.nextId)
    }
  }

  // An external non-ReInit Welcome. It never establishes lineage, erases the PSK or
  // deletes offers (L203-206), whatever its outcome.
  action processWelcome(w: Welcome): bool = {
    val outcome = welcomeDecision(s, w)
    all {
      not(s.reinit_welcomes.keys().contains(w.id)),
      s.welcomes.keys().contains(w.id) implies
        (s.welcomes.get(w.id) == w and s.outcomes.get(w.id) == "deferred"),
      s' = logged(s, s, w.id, "non_reinit", outcome)
        .with("welcomes", s.welcomes.put(w.id, w))
        .with("nextId", if (w.id >= s.nextId) w.id + 1 else s.nextId)
    }
  }

  // Creator Phase 2 (L112-130): if any staged offer has lapsed, abort fail-closed and
  // erase; otherwise build and install Epoch 1 of G_new and erase the PSK. (For the
  // creator abandonment_deadline is the earliest staged not_after, so in this model the
  // deadline abandonment in `tick` always fires before the lapse branch can.)
  action creatorBuildGnew: bool = {
    val staged = selectableOffers(s.offers, true, s.new_suite)
    val lapsed = staged.exists(oid => s.now > s.offers.get(oid).not_after)
    all {
      s.phase == 2,
      s.primary_creator,
      s' = if (lapsed) abandoned(s, "phase2_aborted_offer_lapsed", s.now) else installed(s, "gnew_built")
    }
  }

  // L263: the user dismisses a stalled reinitialization notice.
  action dismissReinit: bool = all {
    s.phase == 2,
    s' = abandoned(s, "dismissed", s.now)
  }

  action randomOffer = {
    nondet csDraw = 0.to(3).oneOf()
    nondet stagedDraw = 0.to(2).oneOf()
    nondet bindingDraw = 0.to(3).oneOf()
    nondet extDraw = 0.to(3).oneOf()
    nondet na = Set(50, 100, 150, 200).oneOf()
    all {
      s.nextId < 300,
      addOffer({
        id: s.nextId, ciphersuite: if (csDraw == 0) Classical else PQ, staged: stagedDraw > 0,
        leaf_binding_ok: bindingDraw > 0, new_extensions_ok: extDraw > 0, not_after: na
      })
    }
  }

  action step = {
    nondet delta = Set(1, 50, 100).oneOf()
    nondet asCreator = Set(true, false).oneOf()
    nondet back = Set(1, 2, 3).oneOf()
    nondet fresh = Set(true, false).oneOf()
    nondet digest = Set(7, 8).oneOf()
    nondet epochDraw = 0.to(5).oneOf()
    nondet inHorizon = Set(true, false).oneOf()
    nondet bindingDraw = 0.to(3).oneOf()
    nondet has8010 = Set(true, false).oneOf()
    nondet namesOld = Set(true, false).oneOf()
    nondet newMatch = Set(true, false).oneOf()
    nondet trustedDraw = 0.to(5).oneOf()
    val wid = if (fresh) s.nextId else s.nextId - back
    val rw: ReinitWelcome =
      if (s.reinit_welcomes.keys().contains(wid)) s.reinit_welcomes.get(wid)
      else { id: wid, digest: digest, epoch: if (epochDraw == 0) 2 else 1, predecessor_in_horizon: inHorizon, binding_ok: bindingDraw > 0 }
    val nw: Welcome =
      if (s.welcomes.keys().contains(wid)) s.welcomes.get(wid)
      else { id: wid, has_0x8010: has8010, names_old_group: namesOld, group_id_matches_new: newMatch, trusted_handoff: trustedDraw == 0 }
    any {
      randomOffer,
      tick(delta),
      observeReinit(asCreator),
      reinitLoses,
      settleReinit,
      disbandOld,
      loseOldState,
      all { s.nextId < 300, wid >= 1, not(s.offers.keys().contains(wid)), processReinitWelcome(rw) },
      all { s.nextId < 300, wid >= 1, not(s.offers.keys().contains(wid)), processWelcome(nw) },
      creatorBuildGnew,
      dismissReinit
    }
  }
}
