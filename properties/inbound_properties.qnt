// Inbound properties over recorded dispositions, rejections, the deferral history and the
// canonical tip. They do not call classifyMessage/deferredExpired/sweepDeferred; the
// rollback bound is the literal pinned upstream (max_rewind_commits = 5).
module inbound_properties {
  import types.* from "../protocol/types"
  import inbound.* from "../protocol/inbound"

  def disp(id: int): str = if (s.dispositions.keys().contains(id)) s.dispositions.get(id) else "none"
  def rej(id: int): str = if (s.rejections.keys().contains(id)) s.rejections.get(id) else "none"
  def parentAuthenticated(id: int): bool = s.messages.get(id).parent_present and s.messages.get(id).parent_auth_ok

  // P-INB-DEFER-01. convergence.md L205-226.
  val P_INB_DEFER_01 = and {
    // deferred input is waiting for an authenticating parent and is inside the horizon of
    // the LIVE canonical tip
    s.deferred.forall(id => and {
      disp(id) == Deferred,
      not(parentAuthenticated(id)),
      s.messages.get(id).source_epoch >= s.anchor,
      s.tip_epoch - s.messages.get(id).source_epoch <= 5
    }),
    s.dispositions.keys().forall(id => disp(id) == Deferred implies s.deferred.contains(id)),
    // absence of the parent never yields a terminal signature/authorization verdict
    s.rejections.keys().forall(id =>
      (rej(id) == "invalid_signature" or rej(id) == AuthorizationFailed) implies parentAuthenticated(id)),
    s.accepted.forall(id => parentAuthenticated(id)),
    // a once-deferred Commit ends only as deferred, accepted, expired-stale or rejected
    // after its parent was authenticated
    s.was_deferred.forall(id => or {
      s.deferred.contains(id),
      disp(id) == Accepted,
      disp(id) == Stale and s.tip_epoch - s.messages.get(id).source_epoch > 5,
      (rej(id) == "invalid_signature" or rej(id) == AuthorizationFailed) and parentAuthenticated(id)
    })
  }

  // A deferred Commit that expired when the tip advanced AND one that was revived.
  val NV_P_INB_DEFER_01 =
    s.was_deferred.exists(id => disp(id) == Stale) and
    s.was_deferred.exists(id => disp(id) == Accepted)

  // P-INB-AUTH-01. convergence.md L207-210: signature/authorization failure is a terminal
  // pre-convergence rejection, with no convergence disposition, and only after the
  // candidate parent was authenticated. Accepted input passed both checks.
  val P_INB_AUTH_01 = and {
    s.rejections.keys().intersect(s.dispositions.keys()) == Set(),
    s.rejections.keys().forall(id =>
      not(s.accepted.contains(id)) and not(s.deferred.contains(id)) and not(s.stale.contains(id))),
    s.rejections.keys().forall(id => {
      val m = s.messages.get(id)
      and {
        rej(id) == AuthorizationFailed implies (parentAuthenticated(id) and m.sender_sig_ok and not(m.authz_ok)),
        rej(id) == "invalid_signature" implies (parentAuthenticated(id) and not(m.sender_sig_ok))
      }
    }),
    s.accepted.forall(id => {
      val m = s.messages.get(id)
      m.sender_sig_ok and m.authz_ok and not(m.malformed) and m.group_known and not(m.duplicate) and not(m.own_echo)
    }),
    s.dispositions.keys().forall(id => disp(id) != Invalidated)
  }

  // Deferred first, parent authenticated later, then authorization failed terminally.
  val NV_P_INB_AUTH_01 =
    s.was_deferred.exists(id => rej(id) == AuthorizationFailed)

  // P-INB-STALE-01. retained-history.md L55-56, convergence.md L223-226: input older than
  // the retained anchor is stale; stale is permanent and never mutates canonical state;
  // the tip moves only for accepted linear Commits (and external advances).
  val P_INB_STALE_01 = and {
    s.dispositions.keys().forall(id => s.messages.get(id).source_epoch < s.anchor implies disp(id) == Stale),
    s.stale.forall(id => and {
      disp(id) == Stale,
      not(s.accepted.contains(id)),
      not(s.deferred.contains(id)),
      s.messages.get(id).source_epoch < s.anchor or s.tip_epoch - s.messages.get(id).source_epoch > 5
    }),
    s.dispositions.keys().forall(id => disp(id) == Stale implies s.stale.contains(id)),
    s.canonicalMutations == s.accepted.filter(id => s.messages.get(id).source_epoch == s.ingest_tip.get(id)).size(),
    s.tip_epoch == 6 + s.canonicalMutations + s.externalAdvances
  }

  // Both stale causes: below the anchor, and beyond the horizon at first classification.
  val NV_P_INB_STALE_01 =
    s.stale.exists(id => s.messages.get(id).source_epoch < s.anchor) and
    s.stale.exists(id => s.messages.get(id).source_epoch >= s.anchor and not(s.was_deferred.contains(id))) and
    s.canonicalMutations > 0

  pure def msg(id: int, source: int, parent: bool, sig: bool, authz: bool): Msg = {
    id: id, group_known: true, malformed: false, duplicate: false, own_echo: false, source_epoch: source,
    parent_present: parent, parent_auth_ok: parent, sender_sig_ok: sig, authz_ok: authz
  }

  // tip 6: source 6 and 4 without parent are deferred. Parent of 1 arrives -> accepted
  // (linear, tip 7). Tip moves to 10: 10 - 4 > 5, so 2 expires to stale.
  // 3 arrives at tip 10 with source 4 and no parent: stale at once. 4 (source 8) deferred.
  run PropertyWitness_P_INB_DEFER_01 = init
    .then(arrive(msg(1, 6, false, true, true)))
    .then(arrive(msg(2, 4, false, true, false)))
    .then(ingest(1)).then(ingest(2))
    .then(all { assert(s.deferred == Set(1, 2) and s.rejections.keys() == Set()), s' = s })
    .then(parentArrives(1, true))
    .then(all { assert(s.dispositions.get(1) == Accepted and s.tip_epoch == 7 and s.deferred == Set(2)), s' = s })
    .then(advanceTip(10))
    .then(arrive(msg(3, 4, false, true, true))).then(ingest(3))
    .then(arrive(msg(4, 8, false, true, true))).then(ingest(4))
    .expect(P_INB_DEFER_01 and NV_P_INB_DEFER_01 and
      s.dispositions == Map(1 -> Accepted, 2 -> Stale, 3 -> Stale, 4 -> Deferred) and
      s.stale == Set(2, 3) and s.deferred == Set(4) and s.was_deferred == Set(1, 2, 4) and
      classifyMessage(msg(9, 5, false, true, true), 1, 10) == Deferred and
      classifyMessage(msg(9, 4, false, true, true), 1, 10) == Stale)

  // 1: parent missing, bad authorization -> deferred, not rejected; when the parent is
  //    authenticated -> authorization_failed (terminal, no disposition).
  // 2: parent present, bad signature -> invalid_signature.
  // 3: parent arrives but does not authenticate -> still deferred.
  run PropertyWitness_P_INB_AUTH_01 = init
    .then(arrive(msg(1, 6, false, true, false)))
    .then(arrive(msg(2, 6, true, false, true)))
    .then(arrive(msg(3, 6, false, true, false)))
    .then(ingest(1)).then(ingest(2)).then(ingest(3))
    .then(all { assert(s.dispositions.get(1) == Deferred and s.rejections.keys() == Set(2)), s' = s })
    .then(parentArrives(1, true))
    .then(parentArrives(3, false))
    .expect(P_INB_AUTH_01 and NV_P_INB_AUTH_01 and
      s.rejections == Map(1 -> AuthorizationFailed, 2 -> "invalid_signature") and
      s.dispositions == Map(3 -> Deferred) and s.deferred == Set(3) and s.accepted == Set() and s.tip_epoch == 6)

  run PropertyWitness_P_INB_STALE_01 = init
    .then(arrive(msg(3, 0, true, true, true)))
    .then(arrive(msg(4, 6, true, true, true)))
    .then(arrive(msg(5, 1, false, true, true)))
    .then(ingest(3)).then(ingest(4)).then(ingest(5))
    .expect(P_INB_STALE_01 and NV_P_INB_STALE_01 and
      s.dispositions == Map(3 -> Stale, 4 -> Accepted, 5 -> Stale) and s.stale == Set(3, 5) and
      s.tip_epoch == 7 and s.canonicalMutations == 1)
}
