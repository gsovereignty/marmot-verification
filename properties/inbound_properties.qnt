// Inbound properties. They are stated over the client's protocol state (disposition sets,
// rejections, retained and refused transport objects, canonical chain, application output)
// and over ghost history (what was delivered, processed, applied, handed to the
// application, and the state before the last step). They do not call the model's decision
// functions (admissionDefect, appOutcome, processCommit, sweep, dedupKey, deferredExpired);
// the numeric bounds are the literals pinned upstream (max_rewind_commits = 5,
// app_payload_past_epoch_limit = 5, spec-source/protocol-core/convergence.md L66-68).
module inbound_properties {
  import types.* from "../protocol/types"
  import inbound.* from "../protocol/inbound"

  def known: Set[int] = s.messages.keys()
  def isCommit(i: int): bool = s.messages.get(i).kind == "commit"
  def isApp(i: int): bool = s.messages.get(i).kind == "app"
  def src(i: int): int = s.messages.get(i).source_epoch
  def rejectedIds: Set[int] = s.rejected.map(p => p._1)
  def hasRejection(i: int, c: str): bool = s.rejected.contains((i, c))
  def dispositioned: Set[int] = s.accepted.union(s.deferred).union(s.stale).union(s.invalidated)
  // true when input i currently has more than one outcome
  def severalOutcomes(i: int): bool = or {
    s.accepted.contains(i) and (s.deferred.contains(i) or s.stale.contains(i) or s.invalidated.contains(i) or rejectedIds.contains(i)),
    s.deferred.contains(i) and (s.stale.contains(i) or s.invalidated.contains(i) or rejectedIds.contains(i)),
    s.stale.contains(i) and (s.invalidated.contains(i) or rejectedIds.contains(i)),
    s.invalidated.contains(i) and rejectedIds.contains(i),
    s.rejected.exists(p => s.rejected.exists(q => p._1 == i and q._1 == i and p._2 != q._2))
  }
  def gateDefect(i: int): bool = {
    val m = s.messages.get(i)
    m.malformed or not(m.group_known) or m.own_echo or m.unsupported_required
  }
  // An application message that decrypts only on the branch that lost selection.
  def losingOnly(i: int): bool =
    s.switched and s.messages.get(i).on_branch == 0 and src(i) > s.fork_epoch

  // P-INB-DEFER-01. convergence.md L207-229, inbound-processing.md L82-92.
  val P_INB_DEFER_01 = and {
    // a Commit waiting for its parent is inside the horizon of the LIVE canonical tip
    s.deferred.forall(i => (isCommit(i) and not(s.parent_auth.contains(i))) implies
      (s.messages.get(i).source_epoch >= s.anchor and s.tip - s.messages.get(i).source_epoch <= 5)),
    // a deferred Commit with an authenticated parent is a fork candidate, never canonical
    s.deferred.forall(i => (isCommit(i) and s.parent_auth.contains(i)) implies not(s.canon.contains(i))),
    // absence of the parent never yields a terminal signature or authorization verdict
    s.rejected.forall(p => (p._2 == "invalid_signature" or p._2 == "authorization_failed")
      implies s.parent_auth.contains(p._1)),
    // nothing is applied without an authenticated parent
    s.canon.forall(i => s.parent_auth.contains(i)),
    // deferred input was retried: no deferred application message is deliverable now
    s.deferred.forall(i => isApp(i) implies and {
      s.tip - src(i) <= 5,
      src(i) > s.tip or (not(s.switched) and s.messages.get(i).on_branch == 1)
    })
  }

  // A deferred parentless Commit was revived by its parent and applied.
  val NV_P_INB_DEFER_01 = and {
    not(s.switched),
    s.was_deferred.exists(i => isCommit(i) and s.canon.contains(i))
  }

  // A deferred parentless Commit expired to stale when the live tip moved on.
  val NV_P_INB_DEFER_01_EXPIRED = and {
    not(s.switched),
    s.was_deferred.exists(i => isCommit(i) and s.stale.contains(i) and src(i) >= s.anchor)
  }

  // P-INB-AUTH-01. convergence.md L207-210, errors.md L57-69: a failed sender signature or
  // authorization check is a terminal rejection with no convergence disposition, issued
  // only after the candidate parent was authenticated; what is applied passed both.
  val P_INB_AUTH_01 = and {
    rejectedIds.intersect(dispositioned) == Set(),
    rejectedIds.intersect(s.canon.union(s.notifications).union(s.payloads).union(s.applied)) == Set(),
    known.forall(i => and {
      hasRejection(i, "authorization_failed") implies
        (isCommit(i) and s.parent_auth.contains(i) and s.messages.get(i).sender_sig_ok and
          not(s.messages.get(i).authz_ok)),
      hasRejection(i, "invalid_signature") implies
        (isCommit(i) and s.parent_auth.contains(i) and not(s.messages.get(i).sender_sig_ok))
    }),
    s.applied.forall(i => s.messages.get(i).sender_sig_ok and s.messages.get(i).authz_ok),
    // once the parent is authenticated the failure is terminal, not deferred or accepted
    s.processed.forall(i =>
      (isCommit(i) and s.parent_auth.contains(i) and not(gateDefect(i)) and
        not(s.messages.get(i).sender_sig_ok and s.messages.get(i).authz_ok))
      implies (not(s.deferred.contains(i)) or s.missing.contains(i)) and not(s.accepted.contains(i)))
  }

  // Deferred first, parent authenticated later, then authorization failed terminally.
  val NV_P_INB_AUTH_01 =
    s.was_deferred.exists(i => hasRejection(i, "authorization_failed"))

  // P-INB-STALE-01. retained-history.md L53-54, inbound-processing.md L96-109: input older
  // than the retained anchor or the app-payload window is stale; stale is permanent and
  // does not mutate canonical state or produce output.
  val P_INB_STALE_01 = and {
    s.processed.forall(i => (isCommit(i) and not(gateDefect(i)) and src(i) < s.anchor)
      implies s.stale.contains(i)),
    s.prev_stale.subseteq(s.stale),
    s.stale.intersect(s.canon.union(s.notifications).union(s.payloads)) == Set(),
    // every stale input has a cause upstream names
    s.stale.forall(i =>
      if (isApp(i)) s.max_tip - src(i) > 5
      else or {
        src(i) < s.anchor,
        s.max_tip - src(i) > 5,
        s.superseded.contains(i) and s.max_tip - s.fork_epoch > 5
      }),
    // processing inbound input moves the canonical tip only by applying exactly one
    // accepted Commit whose source epoch was the tip
    (s.last_action == "deliver" or s.last_action == "parentArrives") implies or {
      s.tip == s.prev_tip and s.canon == s.prev_canon,
      and {
        s.tip == s.prev_tip + 1,
        s.prev_canon.subseteq(s.canon),
        s.canon.exclude(s.prev_canon).forall(i => s.accepted.contains(i) and src(i) == s.prev_tip),
        s.canon.exclude(s.prev_canon).forall(i => s.canon.exclude(s.prev_canon).forall(j => i == j)),
        s.canon != s.prev_canon
      }
    }
  }

  // A Commit below the anchor and an application message older than the window are stale.
  val NV_P_INB_STALE_01 = and {
    s.stale.exists(i => isCommit(i) and src(i) < s.anchor),
    s.stale.exists(i => isApp(i)),
    s.prev_stale != Set()
  }

  // P-INB-OUTCOME-01. inbound-processing.md L13-21, errors.md L46-55, L75-79: every
  // recovered input has exactly one current outcome, a convergence disposition or a
  // rejection category; application output exists only for accepted input.
  val P_INB_OUTCOME_01 = and {
    s.processed.forall(i =>
      (dispositioned.contains(i) or rejectedIds.contains(i)) and not(severalOutcomes(i))),
    dispositioned.union(rejectedIds).subseteq(s.processed),
    s.payloads.forall(i => isApp(i) and s.accepted.contains(i)),
    s.notifications.forall(i => isCommit(i) and s.accepted.contains(i)),
    // errors.md L43: invalidated is the disposition of an MLS application message
    s.invalidated.forall(i => isApp(i))
  }

  val NV_P_INB_OUTCOME_01 = and {
    rejectedIds != Set(),
    s.payloads != Set(),
    s.notifications != Set()
  }

  // P-INB-IDENTITY-01. inbound-processing.md L32-33: the deduplication id is stable for
  // the carried bytes and independent of transport source, subscription and receive
  // order, so the same bytes arriving through two sources are processed once.
  val P_INB_IDENTITY_01 =
    known.forall(i => (s.delivered_via.contains((i, 0)) and s.delivered_via.contains((i, 1))) implies and {
      not(s.applied_twice.contains(i)),
      not(s.out_twice.contains(i)),
      not(severalOutcomes(i))
    })

  val NV_P_INB_IDENTITY_01 =
    known.exists(i => and {
      s.delivered_via.contains((i, 0)),
      s.delivered_via.contains((i, 1)),
      s.dup_reported.contains(i),
      s.applied.contains(i) or s.out.contains(i)
    })

  // P-INB-DUPLICATE-01. inbound-processing.md L30, L35-36: the client deduplicates before
  // applying state changes, so no input is applied twice and a redelivery of already
  // processed bytes leaves canonical state, dispositions and application output unchanged.
  val P_INB_DUPLICATE_01 = and {
    s.applied_twice == Set(),
    s.out_twice == Set(),
    s.last_repeat implies and {
      s.tip == s.prev_tip,
      s.canon == s.prev_canon,
      s.payloads == s.prev_payloads,
      s.accepted == s.prev_accepted,
      s.deferred == s.prev_deferred,
      s.stale == s.prev_stale
    },
    s.dup_reported.subseteq(s.processed)
  }

  // A Commit was redelivered while deferred and applied (once) afterwards.
  val NV_P_INB_DUPLICATE_01 =
    s.redelivered_deferred.intersect(s.applied) != Set()

  // An input was redelivered after it had been applied or its payload delivered.
  val NV_P_INB_DUPLICATE_01_AFTER =
    s.redelivered_final != Set()

  // P-INB-CLASSIFY-01. inbound-processing.md L51-52, L61-62: malformed input fails closed;
  // input needing an unsupported required feature fails closed; input for an unknown
  // group is rejected before convergence. None of it gets a disposition or any effect.
  val P_INB_CLASSIFY_01 =
    s.processed.forall(i => gateDefect(i) implies and {
      rejectedIds.contains(i),
      not(dispositioned.contains(i)),
      not(s.canon.contains(i)),
      not(s.applied.contains(i)),
      not(s.out.contains(i)),
      not(s.candidates.contains(i)),
      s.messages.get(i).malformed implies hasRejection(i, "invalid_encoding")
    })

  val NV_P_INB_CLASSIFY_01 = and {
    s.processed.exists(i => s.messages.get(i).malformed),
    s.processed.exists(i => s.messages.get(i).unsupported_required and not(s.messages.get(i).malformed))
  }

  // P-INB-TRANSPORT-01. inbound-processing.md L66-72, errors.md L70-73: an object that
  // cannot be decrypted yet is transport_deferred: it has no disposition, no rejection and
  // no duplicate record, and it is retried when the decryption context changes, so no
  // retained object is decryptable under the current context.
  val P_INB_TRANSPORT_01 = and {
    s.retained.intersect(dispositioned.union(rejectedIds).union(s.processed)) == Set(),
    s.retained.intersect(s.seen) == Set(),
    s.retained.forall(i => s.messages.get(i).key_epoch > s.tip),
    s.ever_retained.exclude(s.retained).subseteq(s.processed)
  }

  val NV_P_INB_TRANSPORT_01 =
    s.ever_retained.exists(i => s.accepted.contains(i) and s.payloads.contains(i))

  // P-INB-RESOURCE-01. inbound-processing.md L75-78: a refused object is not recorded as
  // a terminal duplicate and gets no verdict, and the client does not claim the transport
  // history synchronized while a refused object has had no further delivery opportunity.
  val P_INB_RESOURCE_01 = and {
    s.refused.intersect(s.seen) == Set(),
    s.refused.intersect(dispositioned.union(rejectedIds).union(s.dup_reported)) == Set(),
    s.sync_claimed implies s.refused == Set()
  }

  // An object was refused under the resource bound and awaits another delivery.
  val NV_P_INB_RESOURCE_01 =
    s.refused != Set() and s.retained != Set()

  // A refused object was delivered again later and then processed normally (needs 4 steps).
  val NV_P_INB_RESOURCE_01_REDELIVERED =
    s.ever_refused.intersect(s.processed) != Set()

  // P-INB-INVALIDATION-01. inbound-processing.md L136-139, convergence.md L429-434,
  // L437-439: a previously applied Commit that branch selection superseded is named in a
  // group-state-change invalidation, its notifications are withdrawn, and its disposition
  // is deferred or stale; the notifications in effect are those of the canonical Commits.
  val P_INB_INVALIDATION_01 = and {
    s.applied.forall(i => not(s.canon.contains(i)) implies and {
      s.invalidations.contains(i),
      not(s.notifications.contains(i)),
      not(s.accepted.contains(i)),
      s.deferred.contains(i) or s.stale.contains(i)
    }),
    s.notifications == s.canon,
    s.canon.subseteq(s.accepted),
    s.invalidations.forall(i => s.applied.contains(i) and not(s.canon.contains(i)))
  }

  val NV_P_INB_INVALIDATION_01 =
    s.invalidations != Set() and s.canon != Set()

  // P-INB-LIVE-01. errors.md L75-79: an input has only one current disposition; an
  // accepted input changes disposition only when a pass selects a different branch, and
  // an input that leaves deferred or accepted moves to exactly one other outcome.
  val P_INB_LIVE_01 = and {
    s.accepted.intersect(s.deferred.union(s.stale).union(s.invalidated)) == Set(),
    s.deferred.intersect(s.stale.union(s.invalidated)) == Set(),
    s.stale.intersect(s.invalidated) == Set(),
    s.prev_accepted.subseteq(s.accepted) or (s.switched and not(s.prev_switched)),
    s.prev_accepted.exclude(s.accepted).forall(i =>
      if (isApp(i)) s.invalidated.contains(i) else (s.deferred.contains(i) or s.stale.contains(i))),
    s.prev_deferred.exclude(s.deferred).subseteq(s.accepted.union(s.stale).union(s.invalidated).union(rejectedIds))
  }

  // An applied Commit became deferred when another branch was selected.
  val NV_P_INB_LIVE_01 =
    s.prev_accepted.intersect(s.deferred) != Set()

  // P-INB-PAYLOAD-01. inbound-processing.md L149-153, convergence.md L398-403: a payload
  // is delivered only while its application message decrypts on the selected branch; a
  // message that decrypts only on a losing branch is invalidated, its payload withdrawn
  // and the withdrawal reported.
  val P_INB_PAYLOAD_01 = and {
    s.payloads.forall(i => and {
      not(losingOnly(i)),
      s.switched or s.messages.get(i).on_branch == 0,
      src(i) <= s.tip
    }),
    s.out.forall(i => losingOnly(i) implies (s.invalidated.contains(i) and not(s.payloads.contains(i)))),
    s.invalidated.subseteq(s.payload_invalidated),
    s.invalidated.intersect(s.payloads) == Set(),
    s.out.exclude(s.payloads).subseteq(s.payload_invalidated)
  }

  // A payload was delivered and then withdrawn because its branch lost.
  val NV_P_INB_PAYLOAD_01 =
    s.out.intersect(s.invalidated) != Set()

  // P-INB-MISSING-ANCHOR-01. retained-history.md L55-56, errors.md L101-109: when the
  // retained state a Commit needs inside the rollback horizon was lost from storage, the
  // client reports MissingRetainedAnchor, keeps the input deferred, leaves canonical
  // state unchanged and moves the group to Unrecoverable.
  val P_INB_MISSING_ANCHOR_01 = and {
    s.deferred.forall(i =>
      (isCommit(i) and s.lost.contains(src(i)) and src(i) >= s.anchor and s.tip - src(i) <= 5)
      implies s.missing.contains(i)),
    s.missing.forall(i => isCommit(i) and s.deferred.contains(i) and s.lost.contains(src(i))),
    (s.missing != Set()) == (s.lifecycle == Unrecoverable),
    s.lifecycle == Unrecoverable implies (s.tip == s.prev_tip and s.canon == s.prev_canon),
    s.missing.intersect(s.canon) == Set()
  }

  val NV_P_INB_MISSING_ANCHOR_01 =
    s.missing != Set() and s.lifecycle == Unrecoverable

  // ---- witness runs ----

  pure def commit(id: int, source: int, sig: bool, authz: bool): Msg = {
    id: id, kind: "commit", group_known: true, malformed: false, unsupported_required: false, own_echo: false,
    key_epoch: 0, source_epoch: source, on_branch: 0, sender_sig_ok: sig, authz_ok: authz
  }

  pure def app(id: int, source: int, branch: int, key: int): Msg = {
    id: id, kind: "app", group_known: true, malformed: false, unsupported_required: false, own_echo: false,
    key_epoch: key, source_epoch: source, on_branch: branch, sender_sig_ok: true, authz_ok: true
  }

  // tip 6. Commit 1 (source 6) and Commit 2 (source 5) have no parent: deferred. The parent
  // of 1 arrives: applied, tip 7. The tip moves to 11: 11 - 5 > 5, Commit 2 expires.
  // Parentless Commit 3 from epoch 5 arrives after that: stale at once.
  run PropertyWitness_P_INB_DEFER_01 = init
    .then(deliver(commit(1, 6, true, true), 0, false))
    .then(deliver(commit(2, 5, true, false), 0, false))
    .then(all { assert(s.deferred == Set(1, 2) and s.rejected == Set()), s' = s })
    .then(parentArrives(1, true))
    .then(all { assert(s.accepted == Set(1) and s.tip == 7 and s.deferred == Set(2)), s' = s })
    .then(advanceTip(4))
    .then(deliver(commit(3, 5, true, true), 0, false))
    .expect(P_INB_DEFER_01 and NV_P_INB_DEFER_01 and NV_P_INB_DEFER_01_EXPIRED and
      s.stale == Set(2, 3) and s.deferred == Set() and s.canon == Set(1) and s.tip == 11)

  // 1: no parent, bad authorization: deferred, not rejected; a non-authenticating state
  //    changes nothing; when the parent authenticates it: authorization_failed.
  // 2: parent held, bad signature: invalid_signature at once.
  run PropertyWitness_P_INB_AUTH_01 = init
    .then(deliver(commit(1, 6, true, false), 0, false))
    .then(deliver(commit(2, 6, false, true), 0, true))
    .then(all { assert(s.deferred == Set(1) and s.rejected == Set((2, "invalid_signature"))), s' = s })
    .then(parentArrives(1, false))
    .then(all { assert(s.deferred == Set(1)), s' = s })
    .then(parentArrives(1, true))
    .expect(P_INB_AUTH_01 and NV_P_INB_AUTH_01 and
      s.rejected == Set((1, "authorization_failed"), (2, "invalid_signature")) and
      s.deferred == Set() and s.accepted == Set() and s.tip == 6)

  // anchor 3, tip 6: Commit 1 from epoch 2 is inside the rollback horizon but older than
  // the retained anchor; application message 2 from epoch 0 is older than the window.
  run PropertyWitness_P_INB_STALE_01 = init
    .then(deliver(commit(1, 2, true, true), 0, true))
    .then(deliver(app(2, 0, 0, 0), 0, false))
    .then(deliver(commit(3, 6, true, true), 0, true))
    .expect(P_INB_STALE_01 and NV_P_INB_STALE_01 and
      s.stale == Set(1, 2) and s.accepted == Set(3) and s.tip == 7 and s.payloads == Set())

  run PropertyWitness_P_INB_OUTCOME_01 = init
    .then(deliver(commit(1, 6, true, true).with("group_known", false), 0, true))
    .then(deliver(commit(2, 6, true, true), 0, true))
    .then(deliver(app(3, 8, 0, 0), 0, false))
    .then(all { assert(P_INB_OUTCOME_01 and s.deferred == Set(3) and s.payloads == Set()), s' = s })
    .then(advanceTip(1))
    .expect(P_INB_OUTCOME_01 and NV_P_INB_OUTCOME_01 and
      s.rejected == Set((1, "unknown_group")) and s.notifications == Set(2) and
      s.payloads == Set(3) and s.tip == 8)

  // The same bytes arrive through source 0 and then through source 1.
  run PropertyWitness_P_INB_IDENTITY_01 = init
    .then(deliver(app(1, 6, 0, 0), 0, false))
    .then(deliver(app(1, 6, 0, 0), 1, false))
    .expect(P_INB_IDENTITY_01 and NV_P_INB_IDENTITY_01 and
      s.payloads == Set(1) and s.out_twice == Set() and s.dup_reported == Set(1))

  // Commit 1 is deferred, redelivered while deferred, applied when its parent arrives and
  // redelivered again: it is applied exactly once.
  run PropertyWitness_P_INB_DUPLICATE_01 = init
    .then(deliver(commit(1, 6, true, true), 0, false))
    .then(deliver(commit(1, 6, true, true), 0, false))
    .then(all { assert(P_INB_DUPLICATE_01 and s.deferred == Set(1) and s.last_repeat), s' = s })
    .then(parentArrives(1, true))
    .then(deliver(commit(1, 6, true, true), 1, true))
    .expect(P_INB_DUPLICATE_01 and NV_P_INB_DUPLICATE_01 and NV_P_INB_DUPLICATE_01_AFTER and
      s.tip == 7 and s.applied == Set(1) and s.accepted == Set(1) and s.deferred == Set())

  run PropertyWitness_P_INB_CLASSIFY_01 = init
    .then(deliver(commit(1, 6, true, true).with("malformed", true), 0, true))
    .then(deliver(app(2, 6, 0, 0).with("unsupported_required", true), 0, false))
    .expect(P_INB_CLASSIFY_01 and NV_P_INB_CLASSIFY_01 and
      s.rejected == Set((1, "invalid_encoding"), (2, "unsupported_required_feature")) and
      s.tip == 6 and s.payloads == Set() and s.accepted == Set())

  // Message 1 needs the transport keys of epoch 7: retained. A redelivery changes nothing.
  // When the tip reaches 7 it is retried, decrypted and delivered.
  run PropertyWitness_P_INB_TRANSPORT_01 = init
    .then(deliver(app(1, 6, 0, 7), 0, false))
    .then(deliver(app(1, 6, 0, 7), 1, false))
    .then(all { assert(P_INB_TRANSPORT_01 and s.retained == Set(1) and s.processed == Set()), s' = s })
    .then(advanceTip(1))
    .expect(P_INB_TRANSPORT_01 and NV_P_INB_TRANSPORT_01 and
      s.retained == Set() and s.payloads == Set(1) and s.retried == Set(1))

  // 1 is retained (bound 1 reached), 2 is refused. The client cannot claim synchronized.
  // After the tip moves 2 is delivered again and processed; then the claim is allowed.
  run PropertyWitness_P_INB_RESOURCE_01 = init
    .then(deliver(app(1, 6, 0, 7), 0, false))
    .then(deliver(app(2, 6, 0, 7), 0, false))
    .then(all { assert(P_INB_RESOURCE_01 and NV_P_INB_RESOURCE_01 and s.refused == Set(2) and s.retained == Set(1)), s' = s })
    .then(advanceTip(1))
    .then(deliver(app(2, 6, 0, 7), 0, false))
    .then(claimSynchronized)
    .expect(P_INB_RESOURCE_01 and NV_P_INB_RESOURCE_01_REDELIVERED and
      s.refused == Set() and s.payloads == Set(1, 2) and s.sync_claimed)

  // Commit 1 is applied at epoch 6 (tip 7). Commit 2 is a valid competing Commit from the
  // same epoch: fork candidate, deferred. A pass selects it: 1 is superseded.
  run PropertyWitness_P_INB_INVALIDATION_01 = init
    .then(deliver(commit(1, 6, true, true), 0, true))
    .then(deliver(commit(2, 6, true, true), 0, true))
    .then(all { assert(s.canon == Set(1) and s.candidates == Set(2) and s.deferred == Set(2)), s' = s })
    .then(selectBranchAt(2, 2))
    .expect(P_INB_INVALIDATION_01 and NV_P_INB_INVALIDATION_01 and P_INB_LIVE_01 and
      s.canon == Set(2) and s.notifications == Set(2) and s.invalidations == Set(1) and
      s.deferred == Set(1) and s.accepted == Set(2) and s.tip == 7 and s.fork_epoch == 6)

  // Commit 1 is deferred, then applied when its parent arrives; a competing Commit is
  // selected, so 1 goes from accepted to deferred; afterwards the tip moves beyond the
  // losing branch's horizon and 1 becomes stale.
  run PropertyWitness_P_INB_LIVE_01 = init
    .then(deliver(commit(1, 6, true, true), 0, false))
    .then(parentArrives(1, true))
    .then(all { assert(P_INB_LIVE_01 and s.accepted == Set(1) and s.deferred == Set()), s' = s })
    .then(deliver(commit(2, 6, true, true), 0, true))
    .then(selectBranchAt(2, 2))
    .then(all { assert(P_INB_LIVE_01 and NV_P_INB_LIVE_01 and s.deferred == Set(1)), s' = s })
    .then(advanceTip(4))
    .then(advanceTip(1))
    .expect(P_INB_LIVE_01 and P_INB_INVALIDATION_01 and P_INB_STALE_01 and
      s.stale == Set(1) and s.deferred == Set() and s.accepted == Set(2) and s.tip == 12)

  // Commit 1 applied (tip 7); application message 2 of epoch 7 on the original chain is
  // delivered. Competing Commit 3 from epoch 6 is selected: message 2 decrypts only on the
  // losing branch, so its payload is withdrawn and reported invalidated.
  run PropertyWitness_P_INB_PAYLOAD_01 = init
    .then(deliver(commit(1, 6, true, true), 0, true))
    .then(deliver(app(2, 7, 0, 0), 0, false))
    .then(all { assert(s.payloads == Set(2)), s' = s })
    .then(deliver(commit(3, 6, true, true), 0, true))
    .then(selectBranchAt(3, 3))
    .expect(P_INB_PAYLOAD_01 and NV_P_INB_PAYLOAD_01 and
      s.payloads == Set() and s.invalidated == Set(2) and s.payload_invalidated == Set(2) and
      s.accepted == Set(3))

  // An application message that decrypts only on the competing branch is deferred until
  // that branch is selected, then delivered; a late message of the losing branch is
  // invalidated without ever being delivered.
  run PropertyWitness_P_INB_PAYLOAD_01_Candidate = init
    .then(deliver(app(1, 7, 1, 0), 0, false))
    .then(all { assert(s.deferred == Set(1) and s.payloads == Set()), s' = s })
    .then(deliver(commit(2, 6, true, true), 0, true))
    .then(deliver(commit(2, 6, true, true), 1, true))
    .then(advanceTip(1))
    .then(deliver(commit(3, 6, true, true), 0, true))
    .then(selectBranchAt(3, 3))
    .then(all { assert(P_INB_PAYLOAD_01 and s.payloads == Set(1) and s.tip == 7), s' = s })
    .expect(P_INB_PAYLOAD_01 and s.accepted == Set(1, 3) and s.deferred == Set(2))

  // The retained state of epoch 5 is lost. A Commit from epoch 5 then arrives.
  run PropertyWitness_P_INB_MISSING_ANCHOR_01 = init
    .then(deliver(commit(1, 6, true, true), 0, true))
    .then(loseRetained(5))
    .then(deliver(commit(2, 5, true, true), 0, true))
    .then(all { assert(P_INB_MISSING_ANCHOR_01 and NV_P_INB_MISSING_ANCHOR_01), s' = s })
    .expect(P_INB_MISSING_ANCHOR_01 and s.missing == Set(2) and s.deferred == Set(2) and
      s.lifecycle == Unrecoverable and s.tip == 7 and s.canon == Set(1))

  // ---- Inductive invariant for P-INB-OUTCOME-01 (scripts/inductive_checks.py) ----
  // IND_P_INB_OUTCOME_01 is checked by Apalache in three phases: init => IND, IND and step
  // => IND' (from every type-correct state INDGEN_P_INB_OUTCOME_01 produces that satisfies
  // IND, with unbounded integer epochs and message fields), and IND => P_INB_OUTCOME_01.
  // Fixed finite domains: message ids 1..MaxId (MaxId = 3, the model's constant), the
  // rejection categories and action labels the model writes, and lost epochs {4, 5, 6}
  // (the only values loseRetainedRandom draws).
  pure val IndIds = 1.to(MaxId)
  pure val IndCats = Set(InvalidEncoding, "unknown_group", "own_echo", "unsupported_required_feature",
    InvalidSignature, AuthorizationFailed)
  pure val IndLabels = Set("init", "deliver", "parentArrives", "advanceTip", "loseRetained",
    "claimSynchronized", "selectBranch")
  pure val IndLost = Set(4, 5, 6)

  val IND_TYPE_INB = and {
    s.messages.keys().subseteq(IndIds),
    s.messages.keys().forall(i => Set(CommitKind, AppKind).contains(s.messages.get(i).kind)),
    s.seen.subseteq(IndIds), s.parent_auth.subseteq(IndIds), s.accepted.subseteq(IndIds),
    s.deferred.subseteq(IndIds), s.stale.subseteq(IndIds), s.invalidated.subseteq(IndIds),
    s.rejected.subseteq(tuples(IndIds, IndCats)), s.retained.subseteq(IndIds),
    s.refused.subseteq(IndIds), s.missing.subseteq(IndIds), s.candidates.subseteq(IndIds),
    s.superseded.subseteq(IndIds), s.canon.subseteq(IndIds), s.notifications.subseteq(IndIds),
    s.invalidations.subseteq(IndIds), s.payloads.subseteq(IndIds),
    s.payload_invalidated.subseteq(IndIds), s.lost.subseteq(IndLost),
    s.processed.subseteq(IndIds), s.applied.subseteq(IndIds), s.applied_twice.subseteq(IndIds),
    s.out.subseteq(IndIds), s.out_twice.subseteq(IndIds),
    s.delivered_via.subseteq(tuples(IndIds, Set(0, 1))), s.dup_reported.subseteq(IndIds),
    s.redelivered_deferred.subseteq(IndIds), s.redelivered_final.subseteq(IndIds),
    s.was_deferred.subseteq(IndIds), s.ever_retained.subseteq(IndIds),
    s.ever_refused.subseteq(IndIds), s.retried.subseteq(IndIds),
    IndLabels.contains(s.last_action),
    s.prev_accepted.subseteq(IndIds), s.prev_deferred.subseteq(IndIds),
    s.prev_stale.subseteq(IndIds), s.prev_canon.subseteq(IndIds), s.prev_payloads.subseteq(IndIds)
  }

  // Auxiliary lemmas.
  val IND_LEMMAS_INB_OUTCOME = and {
    // everything the client processed or retained has recorded bytes
    s.seen.subseteq(known),
    s.retained.subseteq(known),
    // deduplication: processed input was seen; a retained object was not seen yet
    s.processed.subseteq(s.seen),
    s.retained.intersect(s.seen) == Set(),
    // only application messages wait for transport keys: Commits open with key epoch 0
    // and the canonical tip never drops below the retained anchor (>= 1)
    known.forall(i => isCommit(i) implies s.messages.get(i).key_epoch == 0),
    s.anchor >= 1,
    s.tip >= s.anchor,
    s.retained.forall(i => isApp(i)),
    // retained fork candidates are deferred Commits
    s.candidates.subseteq(s.deferred),
    s.candidates.forall(i => isCommit(i)),
    // the canonical chain is the set of accepted Commits that carry notifications
    s.canon.subseteq(s.accepted),
    s.canon.forall(i => isCommit(i)),
    s.notifications == s.canon,
    // applied Commits had an authenticated parent; so do the Commits a selection superseded,
    // which therefore never return as fork candidates
    s.canon.subseteq(s.parent_auth),
    s.candidates.subseteq(s.parent_auth),
    s.superseded.subseteq(s.parent_auth),
    s.superseded.subseteq(s.processed),
    s.superseded.intersect(s.candidates) == Set()
  }

  val IND_P_INB_OUTCOME_01 = and { IND_TYPE_INB, P_INB_OUTCOME_01, IND_LEMMAS_INB_OUTCOME }

  // Every type-correct state satisfying IND_P_INB_OUTCOME_01 (unbounded integers).
  action INDGEN_P_INB_OUTCOME_01 = {
    nondet mkeys = powerset(IndIds).oneOf()
    nondet k1 = Set(CommitKind, AppKind).oneOf()
    nondet k2 = Set(CommitKind, AppKind).oneOf()
    nondet k3 = Set(CommitKind, AppKind).oneOf()
    nondet id1 = Int.oneOf()
    nondet id2 = Int.oneOf()
    nondet id3 = Int.oneOf()
    nondet ke1 = Int.oneOf()
    nondet ke2 = Int.oneOf()
    nondet ke3 = Int.oneOf()
    nondet se1 = Int.oneOf()
    nondet se2 = Int.oneOf()
    nondet se3 = Int.oneOf()
    nondet ob1 = Int.oneOf()
    nondet ob2 = Int.oneOf()
    nondet ob3 = Int.oneOf()
    nondet b1 = tuples(Set(true, false), Set(true, false), Set(true, false), Set(true, false), Set(true, false), Set(true, false)).oneOf()
    nondet b2 = tuples(Set(true, false), Set(true, false), Set(true, false), Set(true, false), Set(true, false), Set(true, false)).oneOf()
    nondet b3 = tuples(Set(true, false), Set(true, false), Set(true, false), Set(true, false), Set(true, false), Set(true, false)).oneOf()
    val m1: Msg = { id: id1, kind: k1, group_known: b1._1, malformed: b1._2, unsupported_required: b1._3,
      own_echo: b1._4, key_epoch: ke1, source_epoch: se1, on_branch: ob1, sender_sig_ok: b1._5, authz_ok: b1._6 }
    val m2: Msg = { id: id2, kind: k2, group_known: b2._1, malformed: b2._2, unsupported_required: b2._3,
      own_echo: b2._4, key_epoch: ke2, source_epoch: se2, on_branch: ob2, sender_sig_ok: b2._5, authz_ok: b2._6 }
    val m3: Msg = { id: id3, kind: k3, group_known: b3._1, malformed: b3._2, unsupported_required: b3._3,
      own_echo: b3._4, key_epoch: ke3, source_epoch: se3, on_branch: ob3, sender_sig_ok: b3._5, authz_ok: b3._6 }
    nondet seen = powerset(IndIds).oneOf()
    nondet parent_auth = powerset(IndIds).oneOf()
    nondet accepted = powerset(IndIds).oneOf()
    nondet deferred = powerset(IndIds).oneOf()
    nondet stale = powerset(IndIds).oneOf()
    nondet invalidated = powerset(IndIds).oneOf()
    nondet rejected = powerset(tuples(IndIds, IndCats)).oneOf()
    nondet retained = powerset(IndIds).oneOf()
    nondet refused = powerset(IndIds).oneOf()
    nondet missing = powerset(IndIds).oneOf()
    nondet candidates = powerset(IndIds).oneOf()
    nondet superseded = powerset(IndIds).oneOf()
    nondet canon = powerset(IndIds).oneOf()
    nondet notifications = powerset(IndIds).oneOf()
    nondet invalidations = powerset(IndIds).oneOf()
    nondet payloads = powerset(IndIds).oneOf()
    nondet payload_invalidated = powerset(IndIds).oneOf()
    nondet anchor = Int.oneOf()
    nondet tip = Int.oneOf()
    nondet lost = powerset(IndLost).oneOf()
    nondet lifecycle = Int.oneOf()
    nondet switched = Set(true, false).oneOf()
    nondet fork_epoch = Int.oneOf()
    nondet sync_claimed = Set(true, false).oneOf()
    nondet processed = powerset(IndIds).oneOf()
    nondet applied = powerset(IndIds).oneOf()
    nondet applied_twice = powerset(IndIds).oneOf()
    nondet out = powerset(IndIds).oneOf()
    nondet out_twice = powerset(IndIds).oneOf()
    nondet delivered_via = powerset(tuples(IndIds, Set(0, 1))).oneOf()
    nondet dup_reported = powerset(IndIds).oneOf()
    nondet redelivered_deferred = powerset(IndIds).oneOf()
    nondet redelivered_final = powerset(IndIds).oneOf()
    nondet was_deferred = powerset(IndIds).oneOf()
    nondet ever_retained = powerset(IndIds).oneOf()
    nondet ever_refused = powerset(IndIds).oneOf()
    nondet retried = powerset(IndIds).oneOf()
    nondet last_action = IndLabels.oneOf()
    nondet max_tip = Int.oneOf()
    nondet prev_accepted = powerset(IndIds).oneOf()
    nondet prev_deferred = powerset(IndIds).oneOf()
    nondet prev_stale = powerset(IndIds).oneOf()
    nondet prev_canon = powerset(IndIds).oneOf()
    nondet prev_payloads = powerset(IndIds).oneOf()
    nondet prev_tip = Int.oneOf()
    nondet prev_switched = Set(true, false).oneOf()
    nondet last_repeat = Set(true, false).oneOf()
    val st: InboundState = {
      messages: mkeys.mapBy(i => if (i == 1) m1 else if (i == 2) m2 else m3),
      seen: seen, parent_auth: parent_auth, accepted: accepted, deferred: deferred, stale: stale,
      invalidated: invalidated, rejected: rejected, retained: retained, refused: refused,
      missing: missing, candidates: candidates, superseded: superseded, canon: canon,
      notifications: notifications, invalidations: invalidations, payloads: payloads,
      payload_invalidated: payload_invalidated, anchor: anchor, tip: tip, lost: lost,
      lifecycle: lifecycle, switched: switched, fork_epoch: fork_epoch, sync_claimed: sync_claimed,
      processed: processed, applied: applied, applied_twice: applied_twice, out: out,
      out_twice: out_twice, delivered_via: delivered_via, dup_reported: dup_reported,
      redelivered_deferred: redelivered_deferred, redelivered_final: redelivered_final,
      was_deferred: was_deferred, ever_retained: ever_retained, ever_refused: ever_refused,
      retried: retried, last_action: last_action, max_tip: max_tip, prev_accepted: prev_accepted,
      prev_deferred: prev_deferred, prev_stale: prev_stale, prev_canon: prev_canon,
      prev_payloads: prev_payloads, prev_tip: prev_tip, prev_switched: prev_switched,
      last_repeat: last_repeat
    }
    // IND is read on the state being assigned: Apalache evaluates the unprimed state of an
    // initializer after its assignment, so the generated states are exactly the
    // type-correct states satisfying IND.
    all { s' = st, IND_P_INB_OUTCOME_01 }
  }

  // Non-vacuity: the state PropertyWitness_P_INB_OUTCOME_01 reaches satisfies the inductive invariant and
  // the property's non-vacuity predicate.
  run IndWitness_P_INB_OUTCOME_01 = PropertyWitness_P_INB_OUTCOME_01.expect(IND_P_INB_OUTCOME_01 and NV_P_INB_OUTCOME_01)
}
