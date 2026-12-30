module reinit_properties {
  import types.* from "../protocol/types"
  import reinit.* from "../protocol/reinit"

  pure def expectedSelectable(st: RState): Set[int] =
    if (st.primary_creator)
      st.offers.keys().filter(oid => st.offers.get(oid).staged)
    else
      st.offers.keys().filter(oid => {
        val o = st.offers.get(oid)
        o.ciphersuite == st.new_suite and o.leaf_binding_ok and o.new_extensions_ok
      })

  pure def expectedOfferNotAfter(st: RState): int =
    if (expectedSelectable(st).size() == 0) 0
    else if (st.primary_creator)
      expectedSelectable(st).map(oid => st.offers.get(oid).not_after).fold(99999999, (acc, x) => if (x < acc) x else acc)
    else
      expectedSelectable(st).map(oid => st.offers.get(oid).not_after).fold(0, (acc, x) => if (x > acc) x else acc)

  pure def expectedDeadline(st: RState): int = {
    val bound = st.reinit_settled_at + 7261200
    val na = expectedOfferNotAfter(st)
    if (expectedSelectable(st).size() == 0) bound
    else if (na < bound) na else bound
  }

  pure def expectedWelcomeDispContext(ctx: WelcomeContext, w: Welcome): str =
    if (w.non_reinit) {
      if (w.trusted_handoff) "trusted_handoff"
      else if (w.epoch < 1) "ordinary_join"
      else if (ctx.pending_settle) "deferred_non_reinit"
      else if (ctx.old_status == "Disbanded" and w.has_0x8010 and w.old_group_matches_disbanded) "ReInitPredecessorMismatch"
      else if (ctx.old_status == "Reinitialized" and ctx.reinit_info_present and ctx.psk_present and
               (w.group_id_matches_new or (w.has_0x8010 and w.old_group_matches_disbanded))) "ReInitPredecessorMismatch"
      else "ordinary_join"
    } else if (ctx.phase == 2 or ctx.phase == 1) "reinit_welcome_candidate" else "reinit_welcome_unexpected"

  // Draft: offer binding/new_extensions filter and deadline bound use only selectable offers.
  // Offers are frozen once the transition settles; only pre-settlement offers are selectable input.
  val P_REINIT_DEADLINE_01 =
    if (s.phase == 2)
      s.abandonment_deadline == expectedDeadline(s) and
      s.offer_not_after_present == (expectedSelectable(s).size() > 0) and
      s.offer_not_after == expectedOfferNotAfter(s)
    else true

  // Draft: G_new install atomically erases PSK and offers and increments install count once.
  val P_REINIT_ATOMIC_01 =
    (s.gnew_installed implies (not(s.psk_present) and s.offers_erased and s.old_terminal and s.phase == 3 and not(s.reinit_info_present))) and
    (s.phase == 4 implies (not(s.psk_present) and s.offers_erased and not(s.gnew_installed) and not(s.reinit_info_present))) and
    s.welcome_install_count <= s.accepted_welcomes.size() and
    s.welcome_install_count >= 0

  // Draft: non-ReInit Welcome cannot establish lineage or mutate ReInitInfo; predecessor mismatch rules apply.
  // The decision context records the state at arrival, so later lifecycle changes do not rewrite recorded outcomes.
  val P_REINIT_WELCOME_01 =
    s.welcomes.keys().forall(wid => {
      val w = s.welcomes.get(wid)
      val ctx = s.welcomeContexts.get(wid)
      val expected = expectedWelcomeDispContext(ctx, w)
      s.outcomes.keys().contains(wid) and
      s.welcomeContexts.keys().contains(wid) and
      s.outcomes.get(wid) == expected and
      (expected == "ordinary_join" implies not(s.accepted_welcomes.contains(wid))) and
      (w.non_reinit and w.epoch >= 1 and not(w.trusted_handoff) and ctx.old_status == "Disbanded" and w.has_0x8010 and w.old_group_matches_disbanded implies s.outcomes.get(wid) == "ReInitPredecessorMismatch")
    })

  run PropertyWitness_P_REINIT_DEADLINE_01 = init
    .then(addOffer({ id: 1, ciphersuite: PQ, staged: true, leaf_binding_ok: true, new_extensions_ok: true, not_after: 150 }))
    .then(addOffer({ id: 2, ciphersuite: PQ, staged: false, leaf_binding_ok: true, new_extensions_ok: true, not_after: 100 }))
    .then(initiate).then(settleReinit).then(tick(10))
    .expect(P_REINIT_DEADLINE_01 and s.abandonment_deadline == 150 and s.offer_not_after == 150)

  run PropertyWitness_P_REINIT_ATOMIC_01 = init
    .then(addOffer({ id: 1, ciphersuite: PQ, staged: true, leaf_binding_ok: true, new_extensions_ok: true, not_after: 150 }))
    .then(initiate).then(settleReinit)
    .then(installGnew({ id: 7, non_reinit: false, epoch: 1, has_0x8010: false, old_group_matches_disbanded: false, group_id_matches_new: true, trusted_handoff: false }))
    .expect(P_REINIT_ATOMIC_01 and s.gnew_installed and not(s.psk_present) and s.offers_erased and s.welcome_install_count == 1)

  run PropertyWitness_P_REINIT_WELCOME_01 = init
    .then(setOldStatus("Disbanded"))
    .then(processWelcome({ id: 11, non_reinit: true, epoch: 1, has_0x8010: true, old_group_matches_disbanded: true, group_id_matches_new: false, trusted_handoff: false }))
    .then(processWelcome({ id: 12, non_reinit: true, epoch: 1, has_0x8010: true, old_group_matches_disbanded: false, group_id_matches_new: false, trusted_handoff: false }))
    .expect(P_REINIT_WELCOME_01 and s.outcomes.get(11) == "ReInitPredecessorMismatch" and s.outcomes.get(12) == "ordinary_join" and not(s.accepted_welcomes.contains(11)) and not(s.accepted_welcomes.contains(12)))

  // After G_new install clears the active ReInitInfo/PSK, the predecessor guard no longer rejects non-ReInit Welcomes.
  run PropertyWitness_P_REINIT_WELCOME_01_PostInstall = init
    .then(addOffer({ id: 1, ciphersuite: PQ, staged: true, leaf_binding_ok: true, new_extensions_ok: true, not_after: 150 }))
    .then(initiate).then(settleReinit)
    .then(processWelcome({ id: 20, non_reinit: true, epoch: 1, has_0x8010: true, old_group_matches_disbanded: true, group_id_matches_new: true, trusted_handoff: false }))
    .then(installGnew({ id: 21, non_reinit: false, epoch: 1, has_0x8010: false, old_group_matches_disbanded: false, group_id_matches_new: true, trusted_handoff: false }))
    .then(processWelcome({ id: 22, non_reinit: true, epoch: 1, has_0x8010: true, old_group_matches_disbanded: true, group_id_matches_new: true, trusted_handoff: false }))
    .expect(P_REINIT_WELCOME_01 and s.outcomes.get(20) == "ReInitPredecessorMismatch" and s.outcomes.get(22) == "ordinary_join")
}
