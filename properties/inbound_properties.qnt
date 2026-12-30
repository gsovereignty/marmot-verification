module inbound_properties {
  import types.* from "../protocol/types"
  import inbound.* from "../protocol/inbound"

  // A missing or unauthenticated candidate parent is deferred, never terminalized.
  val P_INB_DEFER_01 =
    s.messages.keys().forall(id => {
      val m = s.messages.get(id)
      if (s.dispositions.keys().contains(id) and not(m.malformed) and m.group_known and not(m.duplicate) and not(m.own_echo) and
          not(m.source_epoch < s.anchor) and (not(m.parent_present) or not(m.parent_auth_ok)))
        s.dispositions.get(id) == Deferred and s.deferred.contains(id) and not(s.invalidated.contains(id)) and not(s.stale.contains(id))
      else true
    })

  // Once candidate parent authentication identifies the parent, signature or
  // authorization failure is a terminal pre-convergence rejection with no
  // convergence disposition (never invalidated/deferred/stale).
  val P_INB_AUTH_01 =
    s.messages.keys().forall(id => {
      val m = s.messages.get(id)
      if ((s.dispositions.keys().contains(id) or s.rejections.keys().contains(id)) and
          not(m.malformed) and m.group_known and not(m.duplicate) and not(m.own_echo) and
          not(m.source_epoch < s.anchor) and m.parent_present and m.parent_auth_ok and (not(m.sender_sig_ok) or not(m.authz_ok)))
        not(s.dispositions.keys().contains(id)) and
        s.rejections.keys().contains(id) and
        (s.rejections.get(id) == "invalid_signature" or s.rejections.get(id) == AuthorizationFailed) and
        not(s.invalidated.contains(id)) and not(s.deferred.contains(id)) and not(s.accepted.contains(id))
      else true
    })

  // Stale input receives stale disposition and never mutates canonical state.
  val P_INB_STALE_01 =
    s.messages.keys().forall(id => {
      val m = s.messages.get(id)
      if (s.dispositions.keys().contains(id) and not(m.malformed) and m.group_known and not(m.duplicate) and not(m.own_echo) and m.source_epoch < s.anchor)
        s.dispositions.get(id) == Stale and s.stale.contains(id) and not(s.accepted.contains(id))
      else true
    })

  run PropertyWitness_P_INB_DEFER_01 = init
    .then(arrive({ id: 1, group_known: true, malformed: false, duplicate: false, own_echo: false, source_epoch: 6, parent_present: false, parent_auth_ok: false, sender_sig_ok: true, authz_ok: true }))
    .then(ingest(1))
    .expect(P_INB_DEFER_01 and s.dispositions.get(1) == Deferred)

  run PropertyWitness_P_INB_DEFER_01_Revival = init
    .then(arrive({ id: 1, group_known: true, malformed: false, duplicate: false, own_echo: false, source_epoch: 6, parent_present: false, parent_auth_ok: false, sender_sig_ok: true, authz_ok: true }))
    .then(ingest(1))
    .then(updateParent(1, true, true, true))
    .then(ingest(1))
    .expect(P_INB_DEFER_01 and s.dispositions.get(1) == Accepted and s.accepted.contains(1))

  run PropertyWitness_P_INB_AUTH_01 = init
    .then(arrive({ id: 2, group_known: true, malformed: false, duplicate: false, own_echo: false, source_epoch: 6, parent_present: true, parent_auth_ok: true, sender_sig_ok: true, authz_ok: false }))
    .then(ingest(2))
    .expect(P_INB_AUTH_01 and s.rejections.get(2) == AuthorizationFailed and not(s.dispositions.keys().contains(2)))

  run PropertyWitness_P_INB_STALE_01 = init
    .then(arrive({ id: 3, group_known: true, malformed: false, duplicate: false, own_echo: false, source_epoch: 0, parent_present: true, parent_auth_ok: true, sender_sig_ok: true, authz_ok: true }))
    .then(ingest(3))
    .expect(P_INB_STALE_01 and s.dispositions.get(3) == Stale)
}
