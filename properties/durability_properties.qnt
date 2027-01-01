// Durability and restart properties over the crash/restart state machine in
// protocol/durability.qnt. Upstream: protocol-core/durability.md (line numbers
// refer to it). Every property is stated over durable state, exposed (volatile)
// state and ghost history; none calls a model guard or decision helper.
//
// Fault exemptions are explicit: `g_lostA` / `g_lostB` record a storage fault
// injected by the environment, which upstream handles under "Missing or corrupt
// material" rather than forbidding.
module durability_properties {
  import types.* from "../protocol/types"
  import durability.* from "../protocol/durability"

  pure val AllInputs = Set(1, 2)

  // Nonce n is a local Commit whose outcome is not yet canonical.
  def unresolvedA(n: int): bool = s.a_tip != n and not(s.g_appliedA.contains(n))

  // Effects the exposed projection currently owes the application.
  val dueNow: Set[int] = if (s.vb_tip == 0) Set() else Set(s.vb_tip)

  // P-DUR-FACTS-01 (L23-36): identity records of admitted input, the bytes of
  // input whose disposition can still change, and the fact that a publish
  // attempt may have occurred are all retained. Bytes are gone only for input
  // already accounted for (release, L50-51, is a MAY) or after a storage fault.
  val P_DUR_FACTS_01 = and {
    s.g_admitted.forall(i => s.b_known.contains(i)),
    s.g_admitted.forall(i => s.b_done.contains(i) or s.b_bytes.contains(i) or s.g_lostB.contains(i)),
    s.g_published.forall(n => unresolvedA(n) implies s.a_attempt)
  }
  val NV_P_DUR_FACTS_01 = and {
    s.up, s.g_restarts > 0,
    s.g_precrash.exists(i => not(s.b_done.contains(i)) and s.b_bytes.contains(i)),
    s.g_admitted.exists(i => s.b_done.contains(i) and not(s.b_bytes.contains(i)))
  }

  // P-DUR-PREPUBLISH-01 (L90-91): once bytes are externally observable, the exact
  // obligation with its prior state and the pending state are recoverable until
  // the obligation is resolved, in every state including after a crash.
  val P_DUR_PREPUBLISH_01 = s.g_published.forall(n =>
    unresolvedA(n) implies (s.a_oblig == n and (s.a_pending == n or s.g_lostA)))
  val NV_P_DUR_PREPUBLISH_01 = and {
    s.up, s.g_restarts > 0,
    s.g_published.exists(n => unresolvedA(n) and s.a_oblig == n and s.a_pending == n)
  }

  // P-DUR-RESTART-01 (L56-58): the projection right after a restart equals the
  // projection right before the crash (canonical state, dispositions, gates,
  // unresolved outbound work), when no storage fault hit in between.
  val P_DUR_RESTART_01 = s.g_cmp implies s.g_pre == s.g_post
  val NV_P_DUR_RESTART_01 = and {
    s.g_cmp, s.g_pre.a_life == PendingPublish, s.g_pre.b_known.size() > 0
  }

  // P-DUR-CONVERGENCE-01 (L60-65): after input closes and work is finished, a
  // client that crashed and restarted shows the same canonical tip and the same
  // dispositions as the reference client that processed the same inputs
  // without interruption, one at a time.
  val quiescentB = and {
    s.up, s.vb_life == Stable, s.g_admitted == AllInputs,
    s.vb_known == AllInputs, s.vb_done == s.vb_known
  }
  val P_DUR_CONVERGENCE_01 = quiescentB implies (s.vb_tip == s.ref_tip and s.vb_done == s.ref_done)
  val NV_P_DUR_CONVERGENCE_01 = quiescentB and s.g_crashMid and s.g_restarts > 0

  // P-DUR-BLOCK-01 (L67-69): while a required fact cannot be reconstructed the
  // affected transition stays unapplied, nothing is published, and publish work
  // stays in its lifecycle state.
  val P_DUR_BLOCK_01 = s.a_unavail implies and {
    s.a_epoch == s.g_snap.epoch,
    s.a_tip == s.g_snap.tip,
    s.g_pubCount == s.g_snap.pubs,
    s.up implies s.va_life == s.g_snap.life
  }
  val NV_P_DUR_BLOCK_01 = and {
    s.a_unavail, s.up, s.g_restarts > 0, s.va_life == PendingPublish, s.a_attempt
  }

  // P-DUR-PREPARED-01 (L76-77): a prepared Commit with no possible external
  // publish is never canonical.
  val P_DUR_PREPARED_01 = s.g_prepared.forall(n => not(s.g_published.contains(n)) implies s.a_tip != n)
  val NV_P_DUR_PREPARED_01 = and {
    s.up, s.g_restarts > 0,
    s.g_prepared.exists(n => not(s.g_published.contains(n)) and s.a_pending == n and s.a_oblig == n)
  }

  // P-DUR-UNCERTAIN-01 (L78-82): possibly accepted bytes without an
  // acknowledgement stay an unresolved obligation in PendingPublish; nothing
  // becomes canonical without an acknowledgement; and no second Commit is
  // published while one is unresolved.
  val P_DUR_UNCERTAIN_01 = and {
    s.g_published.forall(n => (unresolvedA(n) and not(s.g_acked.contains(n))) implies and {
      s.a_oblig == n,
      s.a_attempt,
      (s.up and not(s.g_lostA)) implies s.va_life == PendingPublish
    }),
    s.a_tip != 0 implies s.g_acked.contains(s.a_tip),
    s.g_published.exclude(s.g_appliedA).size() <= 1
  }
  val NV_P_DUR_UNCERTAIN_01 = and {
    s.up, s.g_restarts > 0, s.va_life == PendingPublish,
    s.g_accepted.exists(n => not(s.g_acked.contains(n)) and s.a_oblig == n)
  }

  // P-DUR-CONFIRMED-01 (L83-85): a confirmed, unapplied transition keeps its exact
  // pending state and obligation and the client is in Merging; canonical state
  // is always genesis or one whole prepared pending state, never a mixture.
  val P_DUR_CONFIRMED_01 = and {
    s.g_acked.forall(n => unresolvedA(n) implies and {
      s.a_oblig == n,
      s.g_lostA or (s.a_pending == n and (s.up implies s.va_life == Merging))
    }),
    s.a_tip == 0 implies s.a_epoch == 0,
    s.a_tip != 0 implies s.g_pendings.contains({ nonce: s.a_tip, epoch: s.a_epoch })
  }
  val NV_P_DUR_CONFIRMED_01 = and {
    s.up, s.g_restarts > 0, s.va_life == Merging,
    s.g_acked.exists(n => unresolvedA(n))
  }

  // P-DUR-DERIVED-01 (L86-88): an applied Commit is applied once, and finishing
  // derived work never reopens PendingPublish or Merging for it.
  val P_DUR_DERIVED_01 = and {
    s.g_reappliedA == Set(),
    (s.up and s.a_tip != 0 and s.a_tip == s.a_oblig) implies s.va_life == Stable
  }
  val NV_P_DUR_DERIVED_01 = and {
    s.up, s.g_restarts > 0, s.a_tip != 0, s.a_tip == s.a_oblig, s.g_pre.a_tip == s.a_tip
  }

  // P-DUR-UNRECOVERABLE-01 (L94-97): when the state needed to resolve a possibly
  // published obligation is permanently lost, the group is Unrecoverable, the
  // uncertainty is kept, and no other group-state change is prepared.
  val P_DUR_UNRECOVERABLE_01 = s.g_lostA implies and {
    s.a_attempt, s.a_oblig != 0, s.a_tip != s.a_oblig, s.a_pending == 0,
    s.up implies s.va_life == Unrecoverable
  }
  val NV_P_DUR_UNRECOVERABLE_01 = s.g_lostA and s.up

  // P-DUR-COLLECTION-01 (L103-105): every frozen batch contains every admitted
  // input that was still unresolved and still had its bytes, including input
  // admitted before a crash.
  val P_DUR_COLLECTION_01 = s.g_freezes.forall(f =>
    f.admitted.exclude(f.done).exclude(f.lost).subseteq(f.batch))
  val NV_P_DUR_COLLECTION_01 = s.g_freezes.exists(f =>
    f.batch.intersect(f.precrash).size() > 0 and f.batch.exclude(f.precrash).size() > 0)

  // P-DUR-BATCH-01 (L106-109): what is journalled and what is resolved is always
  // an exact frozen batch, never a subset of one.
  val P_DUR_BATCH_01 = and {
    s.g_resolved.subseteq(s.g_frozen),
    s.b_journal.size() > 0 implies s.g_frozen.contains(s.b_journal)
  }
  val NV_P_DUR_BATCH_01 = s.up and s.g_restarts > 0 and s.b_journal.size() == 2

  // P-DUR-BRANCH-01 (L110-112): the exposed tip and the exposed dispositions
  // always come from the same complete projection.
  val P_DUR_BRANCH_01 = s.up implies and {
    (s.vb_tip == 0) iff (s.vb_done == Set()),
    s.vb_tip != 0 implies s.vb_done.contains(s.vb_tip),
    s.g_completeB.contains({ tip: s.vb_tip, done: s.vb_done })
  }
  val NV_P_DUR_BRANCH_01 = and {
    s.up, s.g_restarts > 0, s.b_journal.size() > 0, s.b_tip != s.vb_tip
  }

  // P-DUR-SELECTLOSS-01 (L115-117): no branch is resolved while an admitted
  // input that could change selection is missing.
  val P_DUR_SELECTLOSS_01 = s.g_applies.forall(a => a.missing == Set())
  val NV_P_DUR_SELECTLOSS_01 = and {
    s.up, s.g_lostB.size() > 0,
    s.b_known.exists(i => not(s.b_done.contains(i)) and s.b_bytes.contains(i))
  }

  // P-DUR-MISSING-01 (L167-174): a permanently missing admitted input keeps its
  // non-terminal disposition and holds the group in Unrecoverable.
  val P_DUR_MISSING_01 = s.g_lostB.forall(i => and {
    s.b_known.contains(i),
    not(s.b_done.contains(i)),
    s.up implies (s.vb_life == Unrecoverable and not(s.vb_done.contains(i)))
  })
  val NV_P_DUR_MISSING_01 = s.up and s.g_lostB.size() > 0

  // P-DUR-REPAIR-01 (L174-175): a group that was Unrecoverable is Stable again
  // only after the missing material came back.
  val P_DUR_REPAIR_01 = (s.g_everUnrecB and s.up and s.vb_life == Stable) implies
    (s.g_lostB == Set() and s.g_repaired.size() > 0)
  val NV_P_DUR_REPAIR_01 = s.g_everUnrecB and s.up and s.vb_life == Stable

  // P-DUR-ATOMIC-01 (L121-124): PendingPublish or Merging is exposed only when
  // the pending state and its complete obligation are both available.
  val P_DUR_ATOMIC_01 = (s.up and (s.va_life == PendingPublish or s.va_life == Merging)) implies
    (s.a_oblig != 0 and s.a_pending == s.a_oblig)
  val NV_P_DUR_ATOMIC_01 = and {
    s.up, s.g_restarts > 0, s.a_pending != 0, s.a_oblig == 0, s.va_life == Stable
  }

  // P-DUR-LIFECYCLE-01 (L148-149): while PendingPublish or Merging is exposed,
  // canonical state is still the complete prior state.
  val P_DUR_LIFECYCLE_01 = (s.up and (s.va_life == PendingPublish or s.va_life == Merging)) implies
    (s.a_tip != s.a_oblig and s.a_epoch == s.a_prior)
  val NV_P_DUR_LIFECYCLE_01 = s.up and s.va_life == Merging

  // P-DUR-EFFECT-01 (L32-33, L188): bytes met again, also after a restart, are
  // never processed as new input a second time.
  val P_DUR_EFFECT_01 = s.g_proc2 == Set()
  val NV_P_DUR_EFFECT_01 = s.g_dups.size() > 0

  // P-DUR-OBSERVE-01 (L207-217): an effect is left unemitted in this lifetime
  // only with a recoverable acknowledgement or after the projection was
  // re-exposed.
  val P_DUR_OBSERVE_01 = s.up implies dueNow.forall(e =>
    (s.vb_handled.contains(e) and not(s.vb_emitted.contains(e))) implies
      (s.b_observed.contains(e) or s.vb_reexposed))
  val NV_P_DUR_OBSERVE_01 = and {
    s.up, s.g_restarts > 0, s.vb_reexposed,
    dueNow.exists(e => s.vb_handled.contains(e) and not(s.vb_emitted.contains(e)) and
      not(s.b_observed.contains(e)))
  }

  // P-DUR-REEMIT-01 (L219-222): whenever the client regards a due effect as
  // handled, the application really holds it, in memory or acknowledged.
  val P_DUR_REEMIT_01 = s.up implies dueNow.forall(e =>
    s.vb_handled.contains(e) implies (s.g_appVol.contains(e) or s.g_appDur.contains(e)))
  val NV_P_DUR_REEMIT_01 = s.up and s.g_reemitted.size() > 0

  // ---------------------------------------------------------------------------
  // Witness runs. Each one drives the interesting case and, where the model must
  // refuse a request, issues that request and checks nothing changed.
  // ---------------------------------------------------------------------------
  action chk(p: bool): bool = all { assert(p), s' = s }

  run PropertyWitness_P_DUR_FACTS_01 = init
    .then(admit(1)).then(freeze).then(applyTip).then(applyRest)
    .then(release(1))
    .then(admit(2))
    .then(release(2))
    .then(chk(P_DUR_FACTS_01 and s.b_bytes == Set(2)))
    .then(crash).then(restart)
    .expect(P_DUR_FACTS_01 and NV_P_DUR_FACTS_01 and s.b_bytes == Set(2) and s.b_known == Set(1, 2))

  run PropertyWitness_P_DUR_PREPUBLISH_01 = init
    .then(prepare(10))
    .then(crash).then(restart)
    .then(chk(s.va_life == Stable and s.a_pending == 10 and s.a_oblig == 0))
    .then(markAttempt)
    .then(publish(true))
    .then(chk(P_DUR_PREPUBLISH_01 and s.g_published == Set()))
    .then(persistObligation)
    .then(publish(true))
    .then(crash).then(restart)
    .expect(P_DUR_PREPUBLISH_01 and NV_P_DUR_PREPUBLISH_01 and s.g_published == Set(10) and
      s.va_life == PendingPublish)

  run PropertyWitness_P_DUR_RESTART_01 = init
    .then(admit(1))
    .then(prepare(10)).then(persistObligation)
    .then(crash)
    .then(chk(not(s.up) and s.vb_known == Set() and s.b_known == Set(1)))
    .then(restart)
    .expect(P_DUR_RESTART_01 and NV_P_DUR_RESTART_01 and s.vb_known == Set(1) and
      s.va_life == PendingPublish and s.g_post.b_known == Set(1))

  run PropertyWitness_P_DUR_CONVERGENCE_01 = init
    .then(admit(2)).then(admit(1))
    .then(chk(s.ref_tip == 1 and s.ref_done == Set(1, 2)))
    .then(freeze)
    .then(crash).then(restart)
    .then(chk(s.vb_batch == Set() and s.vb_tip == 0))
    .then(freeze).then(applyTip).then(applyRest)
    .expect(P_DUR_CONVERGENCE_01 and NV_P_DUR_CONVERGENCE_01 and s.vb_tip == 1 and s.vb_done == Set(1, 2))

  run PropertyWitness_P_DUR_BLOCK_01 = init
    .then(prepare(10)).then(persistObligation).then(markAttempt)
    .then(crash).then(stallA).then(restart)
    .then(publish(true))
    .then(ack)
    .then(applyPending)
    .then(abandon)
    .expect(P_DUR_BLOCK_01 and NV_P_DUR_BLOCK_01 and s.g_pubCount == 0 and s.a_tip == 0 and
      s.a_pending == 10)

  run PropertyWitness_P_DUR_PREPARED_01 = init
    .then(prepare(10)).then(persistObligation)
    .then(crash).then(restart)
    .then(applyPending)
    .expect(P_DUR_PREPARED_01 and NV_P_DUR_PREPARED_01 and s.a_tip == 0 and s.va_life == PendingPublish)

  run PropertyWitness_P_DUR_UNCERTAIN_01 = init
    .then(prepare(10)).then(persistObligation).then(markAttempt)
    .then(publish(true))
    .then(crash).then(restart)
    .then(abandon)
    .then(prepare(11))
    .then(applyPending)
    .then(publish(false))
    .expect(P_DUR_UNCERTAIN_01 and NV_P_DUR_UNCERTAIN_01 and s.g_pubCount == 2 and
      s.g_published == Set(10) and s.g_prepared == Set(10) and s.a_tip == 0)

  run PropertyWitness_P_DUR_CONFIRMED_01 = init
    .then(prepare(10)).then(persistObligation).then(markAttempt)
    .then(publish(true)).then(ack)
    .then(crash).then(restart)
    .then(prepare(11))
    .then(abandon)
    .expect(P_DUR_CONFIRMED_01 and NV_P_DUR_CONFIRMED_01 and s.a_pending == 10 and
      s.g_prepared == Set(10) and s.a_tip == 0)

  run PropertyWitness_P_DUR_DERIVED_01 = init
    .then(prepare(10)).then(persistObligation).then(markAttempt)
    .then(publish(true)).then(ack).then(applyPending)
    .then(crash).then(restart)
    .then(applyPending)
    .then(ack)
    .expect(P_DUR_DERIVED_01 and NV_P_DUR_DERIVED_01 and s.a_epoch == 1 and s.a_tip == 10 and
      s.va_life == Stable and s.g_appliedA == Set(10))

  run PropertyWitness_P_DUR_UNRECOVERABLE_01 = init
    .then(prepare(10)).then(persistObligation).then(markAttempt)
    .then(publish(true))
    .then(crash).then(loseA).then(restart)
    .then(prepare(11))
    .then(abandon)
    .then(applyPending)
    .expect(P_DUR_UNRECOVERABLE_01 and NV_P_DUR_UNRECOVERABLE_01 and s.va_life == Unrecoverable and
      s.g_prepared == Set(10) and s.a_tip == 0)

  run PropertyWitness_P_DUR_COLLECTION_01 = init
    .then(admit(1))
    .then(crash).then(restart)
    .then(admit(2))
    .then(freeze)
    .expect(P_DUR_COLLECTION_01 and NV_P_DUR_COLLECTION_01 and s.vb_batch == Set(1, 2))

  run PropertyWitness_P_DUR_BATCH_01 = init
    .then(admit(1)).then(admit(2))
    .then(freeze)
    .then(crash).then(restart)
    .then(chk(s.vb_batch == Set() and s.b_journal == Set()))
    .then(freeze).then(applyTip)
    .then(crash).then(restart)
    .expect(P_DUR_BATCH_01 and NV_P_DUR_BATCH_01 and s.b_journal == Set(1, 2) and s.vb_tip == 0)

  run PropertyWitness_P_DUR_BRANCH_01 = init
    .then(admit(1)).then(freeze).then(applyTip)
    .then(chk(s.vb_tip == 0 and s.b_tip == 1))
    .then(crash).then(restart)
    .expect(P_DUR_BRANCH_01 and NV_P_DUR_BRANCH_01 and s.vb_tip == 0 and s.vb_done == Set() and s.b_tip == 1)

  run PropertyWitness_P_DUR_SELECTLOSS_01 = init
    .then(admit(1)).then(admit(2))
    .then(crash).then(loseB(1)).then(restart)
    .then(freeze)
    .then(applyTip)
    .expect(P_DUR_SELECTLOSS_01 and NV_P_DUR_SELECTLOSS_01 and s.b_tip == 0 and s.g_applies == Set())

  run PropertyWitness_P_DUR_MISSING_01 = init
    .then(admit(1))
    .then(crash).then(loseB(1)).then(restart)
    .then(freeze)
    .expect(P_DUR_MISSING_01 and NV_P_DUR_MISSING_01 and s.vb_life == Unrecoverable and
      s.vb_batch == Set() and s.b_unrec)

  run PropertyWitness_P_DUR_REPAIR_01 = init
    .then(admit(1))
    .then(crash).then(loseB(1)).then(restart)
    .then(resumeB)
    .then(chk(P_DUR_REPAIR_01 and s.vb_life == Unrecoverable))
    .then(crash).then(restart)
    .then(chk(s.vb_life == Unrecoverable))
    .then(admit(1))
    .then(resumeB)
    .expect(P_DUR_REPAIR_01 and NV_P_DUR_REPAIR_01 and s.g_repaired == Set(1) and s.b_bytes == Set(1))

  run PropertyWitness_P_DUR_ATOMIC_01 = init
    .then(prepare(10))
    .then(chk(P_DUR_ATOMIC_01 and s.va_life == Stable))
    .then(crash).then(restart)
    .expect(P_DUR_ATOMIC_01 and NV_P_DUR_ATOMIC_01 and s.a_pending == 10)

  run PropertyWitness_P_DUR_LIFECYCLE_01 = init
    .then(prepare(10)).then(persistObligation).then(markAttempt)
    .then(publish(true)).then(ack)
    .expect(P_DUR_LIFECYCLE_01 and NV_P_DUR_LIFECYCLE_01 and s.a_epoch == 0 and s.a_tip == 0)

  run PropertyWitness_P_DUR_EFFECT_01 = init
    .then(admit(1)).then(admit(1))
    .then(crash).then(restart)
    .then(admit(1))
    .expect(P_DUR_EFFECT_01 and NV_P_DUR_EFFECT_01 and s.g_admitted == Set(1) and s.b_known == Set(1))

  run PropertyWitness_P_DUR_OBSERVE_01 = init
    .then(admit(1)).then(freeze).then(applyTip).then(applyRest)
    .then(emit(1))
    .then(crash).then(restart)
    .then(suppress(1))
    .then(chk(P_DUR_OBSERVE_01 and s.vb_handled == Set()))
    .then(reexpose)
    .then(suppress(1))
    .expect(P_DUR_OBSERVE_01 and NV_P_DUR_OBSERVE_01 and s.vb_handled == Set(1) and s.g_appVol == Set(1))

  run PropertyWitness_P_DUR_REEMIT_01 = init
    .then(admit(1)).then(freeze).then(applyTip).then(applyRest)
    .then(emit(1))
    .then(crash).then(restart)
    .then(chk(P_DUR_REEMIT_01 and s.vb_handled == Set() and s.g_appVol == Set()))
    .then(emit(1))
    .expect(P_DUR_REEMIT_01 and NV_P_DUR_REEMIT_01 and s.g_appVol == Set(1) and s.b_recorded == Set(1))
}
