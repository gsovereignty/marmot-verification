// Draft ReInit properties. Stated over the offers snapshot taken at settlement, the
// Welcome log (state before/after each processed Welcome) and current state. They do not
// call the model's selectableOffers / offerNotAfterRule / abandonmentDeadlineRule /
// reinitWelcomeDecision / welcomeDecision. min/max are expressed by quantifiers, the
// lifetime bound is the literal from reinit.md L238 (7 261 200 s).
module reinit_properties {
  import types.* from "../protocol/types"
  import reinit.* from "../protocol/reinit"

  // reinit.md L250-257: which settled offers count for this client's role.
  def counts(o: Offer): bool =
    if (s.primary_creator) o.staged
    else (o.ciphersuite == s.new_suite and o.leaf_binding_ok and o.new_extensions_ok)

  def countedTimes: Set[int] =
    s.settled_offers.keys().filter(oid => counts(s.settled_offers.get(oid))).map(oid => s.settled_offers.get(oid).not_after)

  // P-REINIT-DEADLINE-01. reinit.md L233-265.
  val P_REINIT_DEADLINE_01 =
    s.phase >= 2 implies {
      val bound = s.reinit_settled_at + 7261200
      val d = s.abandonment_deadline
      and {
        d <= bound,
        countedTimes == Set() implies (d == bound and not(s.offer_not_after_present)),
        countedTimes != Set() implies s.offer_not_after_present,
        // creator: the earliest staged offer; member: the latest selectable offer
        (countedTimes != Set() and s.primary_creator) implies
          (countedTimes.contains(s.offer_not_after) and countedTimes.forall(t => t >= s.offer_not_after)),
        (countedTimes != Set() and not(s.primary_creator)) implies
          (countedTimes.contains(s.offer_not_after) and countedTimes.forall(t => t <= s.offer_not_after)),
        countedTimes != Set() implies (d == s.offer_not_after or (d == bound and s.offer_not_after >= bound)),
        // the PSK never outlives the deadline, and is not abandoned by timeout before it
        s.psk_present implies s.now < d,
        s.last_outcome == "abandoned" implies s.ended_at >= d
      }
    }

  // A member whose selectable offers have different expiries and who also holds a
  // later-expiring offer that does not count, abandoned by the deadline.
  val NV_P_REINIT_DEADLINE_01 =
    s.phase == 4 and s.last_outcome == "abandoned" and not(s.primary_creator) and countedTimes.size() >= 2 and
    s.settled_offers.keys().exists(oid => not(counts(s.settled_offers.get(oid))) and
      s.settled_offers.get(oid).not_after > s.abandonment_deadline)

  def lIdx: Set[int] = s.log.indices()

  // P-REINIT-ATOMIC-01. reinit.md L127-130, L147-148, L188-196, L262-265.
  val P_REINIT_ATOMIC_01 = and {
    // no state in which G_new exists while the PSK or an unused offer survives
    s.gnew_installed implies (not(s.psk_present) and s.offers.keys() == Set() and s.lineage and s.phase == 3),
    s.phase == 4 implies (not(s.psk_present) and s.offers.keys() == Set() and not(s.gnew_installed) and not(s.lineage)),
    s.psk_present iff s.phase == 2,
    s.lineage iff s.gnew_installed,
    s.welcome_install_count <= 1,
    s.welcome_install_count == s.accepted_welcomes.size(),
    lIdx.filter(i => s.log[i].outcome == "installed").size() == s.welcome_install_count,
    // the installing Welcome does everything at once; every other ReInit Welcome outcome
    // (duplicate, deferred, mismatch, ...) changes nothing
    lIdx.forall(i => {
      val e = s.log[i]
      if (e.outcome == "installed") and {
        e.kind == "reinit", e.phase_before == 2, e.psk_before, not(e.psk_after), e.offers_after == Set(),
        not(e.lineage_before), e.lineage_after, e.accepted_after.size() == e.accepted_before.size() + 1
      } else and {
        e.psk_after == e.psk_before, e.offers_after == e.offers_before,
        e.lineage_after == e.lineage_before, e.accepted_after == e.accepted_before
      }
    })
  }

  // installed by Welcome while holding at least two offers, then the same Welcome digest
  // arrived again and was a no-op duplicate
  val NV_P_REINIT_ATOMIC_01 =
    lIdx.exists(i => s.log[i].outcome == "installed" and s.log[i].offers_before.size() >= 2) and
    lIdx.exists(i => s.log[i].outcome == "duplicate")

  // Requirement statement for an external non-ReInit Welcome, derived from the three
  // numbered rules of reinit.md L200-231:
  //  - rule 1 (L208-211): an unsettled ReInit transition is pending in G_old
  //    (Recovering, phase 1 in the recorded before-state) and the Welcome names that
  //    transition (new_group_id match, or 0x8010 old_group_id names G_old);
  //  - rule 2 (L213-219): a Disbanded predecessor named through 0x8010, or an active
  //    unjoined ReInitInfo (Reinitialized with the PSK still present) whose transition
  //    the Welcome names, is ReInitPredecessorMismatch;
  //  - rule 3 (L220-231): everything else is an ordinary join.
  // A trusted intra-device-group own-account hand-off follows device-group.md and takes
  // the trusted_handoff path instead.
  pure def expectedNonReinitOutcome(e: LogEntry, w: Welcome): str = {
    val namesTransition = w.group_id_matches_new or (w.has_0x8010 and w.names_old_group)
    val unsettledTransitionPending = e.old_status_before == "Recovering" and e.phase_before == 1
    if (w.trusted_handoff) "trusted_handoff"
    else if (unsettledTransitionPending and namesTransition) "deferred"
    else if (e.old_status_before == "Disbanded" and w.has_0x8010 and w.names_old_group) "ReInitPredecessorMismatch"
    else if (e.old_status_before == "Reinitialized" and e.psk_before and namesTransition) "ReInitPredecessorMismatch"
    else "ordinary_join"
  }

  // P-REINIT-WELCOME-01.
  val P_REINIT_WELCOME_01 =
    lIdx.filter(i => s.log[i].kind == "non_reinit").forall(i => {
      val e = s.log[i]
      val w = s.welcomes.get(e.wid)
      and {
        // L203-206: never lineage, PSK erasure, offer deletion or dedup entry
        e.psk_after == e.psk_before, e.offers_after == e.offers_before,
        e.lineage_after == e.lineage_before, e.accepted_after == e.accepted_before,
        // outcome equals the statement derived from the numbered rules
        e.outcome == expectedNonReinitOutcome(e, w)
      }
    })

  // a Welcome naming the transition was deferred while pending and rejected after the
  // ReInit settled; and one naming it after the PSK was erased joined ordinarily
  val NV_P_REINIT_WELCOME_01 =
    lIdx.exists(i => lIdx.exists(j => i < j and s.log[i].kind == "non_reinit" and s.log[i].wid == s.log[j].wid and
      s.log[i].outcome == "deferred" and s.log[j].outcome == "ReInitPredecessorMismatch")) and
    lIdx.exists(i => s.log[i].kind == "non_reinit" and s.log[i].outcome == "ordinary_join" and
      s.log[i].old_status_before == "Reinitialized" and not(s.welcomes.get(s.log[i].wid).trusted_handoff) and
      (s.welcomes.get(s.log[i].wid).group_id_matches_new or s.welcomes.get(s.log[i].wid).names_old_group))

  pure def offer(id: int, cs: int, staged: bool, binding: bool, ext: bool, na: int): Offer =
    { id: id, ciphersuite: cs, staged: staged, leaf_binding_ok: binding, new_extensions_ok: ext, not_after: na }
  pure def rw(id: int, digest: int, epoch: int, ok: bool): ReinitWelcome =
    { id: id, digest: digest, epoch: epoch, predecessor_in_horizon: true, binding_ok: ok }
  pure def nw(id: int, has8010: bool, namesOld: bool, newMatch: bool): Welcome =
    { id: id, has_0x8010: has8010, names_old_group: namesOld, group_id_matches_new: newMatch, trusted_handoff: false }

  // Upstream conformance case (reinit.md L267-271): member B holds O1 (T1 = 100),
  // O2 (T2 = 150) and O0 (later, 200, but bound to a rotated leaf key). ReInit settles at
  // S = 10: deadline = min(S + MAX, T2) = 150, not T1 and not O0's 200. At t = 120
  // (T1 < t < T2) the PSK is still held; at 160 the client has abandoned.
  run PropertyWitness_P_REINIT_DEADLINE_01 = init
    .then(addOffer(offer(1, PQ, false, true, true, 100)))
    .then(addOffer(offer(2, PQ, false, true, true, 150)))
    .then(addOffer(offer(3, PQ, false, false, true, 200)))
    .then(tick(10))
    .then(observeReinit(false)).then(settleReinit)
    .then(tick(110))
    .then(all { assert(s.abandonment_deadline == 150 and s.offer_not_after == 150 and s.psk_present and s.now == 120 and
      abandonmentDeadlineRule(s.settled_offers, false, PQ, 10) == 150 and
      abandonmentDeadlineRule(s.settled_offers, true, PQ, 10) == 7261210), s' = s })
    .then(tick(40))
    .expect(P_REINIT_DEADLINE_01 and NV_P_REINIT_DEADLINE_01 and s.phase == 4 and not(s.psk_present) and
      s.offers == Map() and s.last_outcome == "abandoned" and s.ended_at == 160)

  // Creator side: minimum over staged offers (150), ignoring the unstaged one (100).
  run PropertyWitness_P_REINIT_DEADLINE_01_Creator = init
    .then(addOffer(offer(1, PQ, true, true, true, 150)))
    .then(addOffer(offer(2, PQ, false, true, true, 100)))
    .then(addOffer(offer(3, PQ, true, true, true, 200)))
    .then(observeReinit(true)).then(settleReinit).then(tick(10))
    .expect(P_REINIT_DEADLINE_01 and s.abandonment_deadline == 150 and s.offer_not_after == 150 and s.psk_present)

  // Member: a Welcome that fails the binding checks changes nothing; the valid one
  // installs G_new, erases the PSK and both offers and records lineage at once; the same
  // digest again is a duplicate; a different ReInit Welcome afterwards fails.
  run PropertyWitness_P_REINIT_ATOMIC_01 = init
    .then(addOffer(offer(1, PQ, false, true, true, 150)))
    .then(addOffer(offer(2, PQ, false, true, true, 200)))
    .then(observeReinit(false))
    .then(processReinitWelcome(rw(10, 7, 1, true)))
    .then(all { assert(s.outcomes.get(10) == "deferred" and not(s.gnew_installed)), s' = s })
    .then(settleReinit)
    .then(processReinitWelcome(rw(11, 8, 1, false)))
    .then(all { assert(s.outcomes.get(11) == "ReInitPredecessorMismatch" and s.psk_present and s.offers.keys() == Set(1, 2)), s' = s })
    .then(processReinitWelcome(rw(10, 7, 1, true)))
    .then(processReinitWelcome(rw(12, 7, 1, true)))
    .then(processReinitWelcome(rw(13, 9, 1, true)))
    .expect(P_REINIT_ATOMIC_01 and NV_P_REINIT_ATOMIC_01 and
      s.gnew_installed and not(s.psk_present) and s.offers == Map() and s.lineage and
      s.welcome_install_count == 1 and s.accepted_welcomes == Set(7) and
      s.outcomes.get(10) == "installed" and s.outcomes.get(12) == "duplicate" and
      s.outcomes.get(13) == "authorization_failed")

  // Creator Phase 2: with every staged offer still valid the creator builds G_new and
  // erases the PSK and offers in the same step.
  run PropertyWitness_P_REINIT_ATOMIC_01_CreatorBuild = init
    .then(addOffer(offer(1, PQ, true, true, true, 7261300)))
    .then(addOffer(offer(2, PQ, true, true, true, 100)))
    .then(observeReinit(true)).then(settleReinit)
    .then(all { assert(s.abandonment_deadline == 100), s' = s })
    .then(tick(50)).then(creatorBuildGnew)
    .expect(P_REINIT_ATOMIC_01 and s.gnew_installed and s.last_outcome == "gnew_built" and not(s.psk_present) and s.offers == Map())

  // 20 names the pending transition: deferred, then rejected once the ReInit settles.
  // 21 names nothing relevant: ordinary join even while pending.
  // 22 names the transition after G_new was installed (PSK erased): ordinary join.
  run PropertyWitness_P_REINIT_WELCOME_01 = init
    .then(addOffer(offer(1, PQ, false, true, true, 150)))
    .then(observeReinit(false))
    .then(processWelcome(nw(20, true, true, false)))
    .then(processWelcome(nw(21, true, false, false)))
    .then(all { assert(s.outcomes.get(20) == "deferred" and s.outcomes.get(21) == "ordinary_join"), s' = s })
    .then(settleReinit)
    .then(processWelcome(nw(20, true, true, false)))
    .then(all { assert(s.outcomes.get(20) == "ReInitPredecessorMismatch" and s.psk_present and s.offers.keys() == Set(1)), s' = s })
    .then(processReinitWelcome(rw(30, 7, 1, true)))
    .then(processWelcome(nw(22, true, true, true)))
    .expect(P_REINIT_WELCOME_01 and NV_P_REINIT_WELCOME_01 and
      s.outcomes.get(22) == "ordinary_join" and s.gnew_installed and s.accepted_welcomes == Set(7) and
      s.log.length() == 5)

  run PropertyWitness_P_REINIT_WELCOME_01_Disbanded = init
    .then(disbandOld)
    .then(processWelcome(nw(11, true, true, false)))
    .then(processWelcome(nw(12, true, false, true)))
    .then(processWelcome(nw(13, false, true, false)))
    .expect(P_REINIT_WELCOME_01 and s.outcomes.get(11) == "ReInitPredecessorMismatch" and
      s.outcomes.get(12) == "ordinary_join" and s.outcomes.get(13) == "ordinary_join" and
      welcomeDecision(s, nw(14, true, true, true)) == "ReInitPredecessorMismatch")
}
