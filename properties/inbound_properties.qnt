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

  // ---- Phase 3 inbound-processing and errors properties ----

  pure def inbValidDisposition(d: str): bool =
    d == "accepted" or d == "deferred" or d == "stale" or d == "invalidated"

  pure def inbValidCategory(c: str): bool =
    c == "duplicate" or c == "own_echo" or c == "wrong_recipient" or
      c == "unknown_group" or c == "stale_epoch" or c == "invalid_encoding" or
      c == "invalid_signature" or c == "unsupported_required_feature" or
      c == "authorization_failed" or c == "missing_history" or
      c == "transport_deferred" or c == "resource_refused" or c == "transport_rejected"

  pure def inbPreCategory(x: OutcomeInput): str =
    if (x.malformed) "invalid_encoding"
    else if (not(x.group_known)) "unknown_group"
    else if (x.duplicate) "duplicate"
    else if (x.own_echo) "own_echo"
    else if (x.wrong_recipient) "wrong_recipient"
    else if (x.unsupported_required_feature) "unsupported_required_feature"
    else if (not(x.branch_sig_ok)) "invalid_signature"
    else "none"

  pure def inbOutcomeCategory(x: OutcomeInput): str =
    if (inbPreCategory(x) != "none") inbPreCategory(x)
    else if (x.disposition_choice == "stale" or x.disposition_choice == "deferred")
      x.reason_category
    else "none"

  pure def inbIdentityValidBasis(b: str): bool =
    b == "protocol_bytes" or b == "stable_message_id"

  pure def inbIdentityLocalBasis(b: str): bool =
    b == "receive_order" or b == "transport_source_order" or
      b == "subscription_id" or b == "storage_id"

  pure def inbClassifyExpected(x: ClassifyInput): str =
    if (x.malformed) "invalid_encoding"
    else if (x.unsupported_required and x.policy_requires_support)
      "unsupported_required_feature"
    else "admitted"

  // P-INB-OUTCOME-01 (inbound-processing.md L13-L21; errors.md L11, L46-L50,
  // L85-L86): every recovered input yields exactly one protocol outcome - either a
  // pre-convergence rejection category with no convergence disposition, or one of the
  // four convergence dispositions - and application-visible output appears only for
  // accepted input whose canonical state or delivered payload changed.
  val P_INB_OUTCOME_01 = and {
    s.outcome_events.indices().forall(i => {
      val e = s.outcome_events[i]
      val x = e.input
      val preCat = inbPreCategory(x)
      and {
        e.category == inbOutcomeCategory(x),
        e.disposition == (if (preCat == "none") x.disposition_choice else "none"),
        e.pre_convergence_rejected == (e.disposition == "none"),
        e.state_notification == (e.disposition == "accepted" and x.canonical_changed),
        e.payload_output == (e.disposition == "accepted" and x.payload_accepted),
        e.category != "none" implies inbValidCategory(e.category),
        e.pre_convergence_rejected implies
          (e.category != "none" and inbValidCategory(e.category) and
            not(e.state_notification) and not(e.payload_output)),
        not(e.pre_convergence_rejected) implies inbValidDisposition(e.disposition),
        (e.disposition == "stale" or e.disposition == "deferred") implies
          (e.category != "none" and inbValidCategory(e.category)),
        x.malformed implies (e.pre_convergence_rejected and e.category == "invalid_encoding"),
        not(x.group_known) implies (e.pre_convergence_rejected and e.category == "unknown_group"),
        x.duplicate implies (e.pre_convergence_rejected and e.category == "duplicate"),
        x.own_echo implies (e.pre_convergence_rejected and e.category == "own_echo"),
        x.wrong_recipient implies (e.pre_convergence_rejected and e.category == "wrong_recipient"),
        x.unsupported_required_feature implies
          (e.pre_convergence_rejected and e.category == "unsupported_required_feature"),
        not(x.branch_sig_ok) implies
          (e.pre_convergence_rejected and e.category == "invalid_signature"),
        e.disposition != "accepted" implies not(e.payload_output),
        e.disposition == "accepted" implies
          (e.category == "none" and not(e.pre_convergence_rejected) and
            (x.canonical_changed implies e.state_notification) and
            (x.payload_accepted implies e.payload_output))
      }
    }),
    s.defer_events.indices().forall(i =>
      s.defer_events[i].category == "none" or inbValidCategory(s.defer_events[i].category)),
    s.resource_events.indices().forall(i =>
      s.resource_events[i].category == "none" or inbValidCategory(s.resource_events[i].category))
  }
  val NV_P_INB_OUTCOME_01 = s.outcome_events.indices().exists(i => {
    val e = s.outcome_events[i]
    or {
      (e.pre_convergence_rejected and e.category == "invalid_encoding" and
        not(e.state_notification) and not(e.payload_output)),
      (not(e.pre_convergence_rejected) and e.disposition == "accepted" and
        (e.state_notification or e.payload_output))
    }
  })

  // P-INB-IDENTITY-01 (inbound-processing.md L32-L33): the deduplication message id
  // is stable for the carried protocol bytes and does not depend on local receive
  // order, transport source order, subscription id, or local storage id.
  val P_INB_IDENTITY_01 = and {
    s.identity_events.indices().forall(i => {
      val e = s.identity_events[i]
      val x = e.input
      and {
        e.valid_basis == inbIdentityValidBasis(x.basis),
        e.depends_on_local == inbIdentityLocalBasis(x.basis),
        e.allowed == inbIdentityValidBasis(x.basis),
        e.stable_for_bytes == inbIdentityValidBasis(x.basis),
        not(e.valid_basis and e.depends_on_local),
        e.valid_basis implies (x.basis == "protocol_bytes" or x.basis == "stable_message_id")
      }
    }),
    s.identity_events.indices().forall(i =>
      s.identity_events.indices().forall(j => {
        val a = s.identity_events[i]
        val b = s.identity_events[j]
        (a.input.carried_bytes == b.input.carried_bytes and a.valid_basis and b.valid_basis)
          implies a.computed_id == b.computed_id
      }))
  }
  val NV_P_INB_IDENTITY_01 = and {
    s.identity_events.indices().exists(i => {
      val e = s.identity_events[i]
      e.allowed and e.valid_basis and not(e.depends_on_local) and e.stable_for_bytes
    }),
    s.identity_events.indices().exists(i =>
      s.identity_events.indices().exists(j => {
        val a = s.identity_events[i]
        val b = s.identity_events[j]
        i != j and a.input.carried_bytes == b.input.carried_bytes and
          a.valid_basis and b.valid_basis and
          a.input.receive_order != b.input.receive_order and
          a.computed_id == b.computed_id
      })),
    s.identity_events.indices().exists(i => {
      val e = s.identity_events[i]
      inbIdentityLocalBasis(e.input.basis) and not(e.allowed) and not(e.valid_basis)
    })
  }

  // P-INB-DUPLICATE-01 (inbound-processing.md L30, L35-L36): deduplicate before
  // applying state changes; duplicate input maps to the duplicate category and must
  // not be applied twice.
  val P_INB_DUPLICATE_01 = s.dup_events.indices().forall(i => {
    val e = s.dup_events[i]
    val x = e.input
    and {
      e.category == (if (x.seen_before) "duplicate" else "none"),
      e.disposition == (if (x.seen_before) "none" else "accepted"),
      e.deduplicated_before_apply == x.seen_before,
      e.applied_count == (if (x.seen_before) 0 else (if (x.apply_requested) 1 else 0)),
      e.state_mutations == e.applied_count,
      x.seen_before implies
        (e.category == "duplicate" and e.disposition == "none" and
          e.applied_count == 0 and e.state_mutations == 0),
      not(x.seen_before) implies
        (e.category == "none" and not(e.deduplicated_before_apply) and
          e.applied_count <= 1 and e.state_mutations <= 1)
    }
  })
  val NV_P_INB_DUPLICATE_01 = and {
    s.dup_events.indices().exists(i => {
      val e = s.dup_events[i]
      e.input.seen_before and e.category == "duplicate" and e.disposition == "none" and
        e.deduplicated_before_apply and e.applied_count == 0 and e.state_mutations == 0
    }),
    s.dup_events.indices().exists(i => {
      val e = s.dup_events[i]
      not(e.input.seen_before) and e.input.apply_requested and e.category == "none" and
        e.disposition == "accepted" and not(e.deduplicated_before_apply) and
        e.applied_count == 1 and e.state_mutations == 1
    })
  }

  // P-INB-CLASSIFY-01 (inbound-processing.md L51-L52): malformed input fails closed,
  // and unsupported input fails closed when the active group policy requires support
  // for it; otherwise classification reaches convergence.
  val P_INB_CLASSIFY_01 = s.classify_events.indices().forall(i => {
    val e = s.classify_events[i]
    val x = e.input
    val failed = x.malformed or (x.unsupported_required and x.policy_requires_support)
    and {
      e.outcome == inbClassifyExpected(x),
      e.failed_closed == failed,
      e.reached_convergence == not(failed),
      x.malformed implies
        (e.failed_closed and not(e.reached_convergence) and e.outcome == "invalid_encoding"),
      (x.unsupported_required and x.policy_requires_support) implies
        (e.failed_closed and not(e.reached_convergence) and
          e.outcome == "unsupported_required_feature"),
      not(failed) implies (e.reached_convergence and not(e.failed_closed))
    }
  })
  val NV_P_INB_CLASSIFY_01 = and {
    s.classify_events.indices().exists(i => {
      val e = s.classify_events[i]
      e.input.malformed and e.failed_closed and not(e.reached_convergence) and
        e.outcome == "invalid_encoding"
    }),
    s.classify_events.indices().exists(i => {
      val e = s.classify_events[i]
      e.input.unsupported_required and e.input.policy_requires_support and e.failed_closed and
        not(e.reached_convergence) and e.outcome == "unsupported_required_feature"
    }),
    s.classify_events.indices().exists(i => {
      val e = s.classify_events[i]
      not(e.input.malformed) and
        not(e.input.unsupported_required and e.input.policy_requires_support) and
        e.reached_convergence and not(e.failed_closed)
    })
  }

  // P-INB-TRANSPORT-01 (inbound-processing.md L71-L73; errors.md L70-L72): a
  // retained transport object is retried whenever the transport decryption context
  // changes in a way that could change the result; suppression is allowed while the
  // context is unchanged; an undecryptable retained object is classified
  // transport_deferred and is never mislabeled stale, invalid_encoding, or duplicate.
  val P_INB_TRANSPORT_01 = s.defer_events.indices().forall(i => {
    val e = s.defer_events[i]
    val x = e.input
    val mustRetry = x.retained and x.context_changed and x.could_change_result
    and {
      e.label_permitted == (x.label_choice == "transport_deferred"),
      e.category == (if (x.label_choice == "transport_deferred") "transport_deferred" else "none"),
      e.disposition == "none",
      e.recorded_duplicate == (e.label_permitted and x.label_choice == "duplicate"),
      e.recorded_stale == (e.label_permitted and x.label_choice == "stale_epoch"),
      e.recorded_invalid == (e.label_permitted and x.label_choice == "invalid_encoding"),
      not(e.recorded_duplicate or e.recorded_stale or e.recorded_invalid),
      e.retried == (e.retry_permitted and x.retry_choice == "retry"),
      e.suppressed == (e.retry_permitted and x.retry_choice == "suppress"),
      mustRetry implies (e.retry_permitted == (x.retry_choice == "retry")),
      (mustRetry and x.retry_choice == "suppress") implies
        (not(e.retry_permitted) and not(e.suppressed)),
      (mustRetry and x.retry_choice == "retry") implies (e.retry_permitted and e.retried),
      (x.retained and not(x.context_changed)) implies
        (e.retry_permitted and (x.retry_choice == "suppress" implies e.suppressed)),
      (x.retained and x.context_changed and not(x.could_change_result)) implies e.retry_permitted
    }
  })
  val NV_P_INB_TRANSPORT_01 = s.defer_events.indices().exists(i => {
    val e = s.defer_events[i]
    val x = e.input
    or {
      (e.label_permitted and e.category == "transport_deferred" and e.disposition == "none" and
        not(e.recorded_duplicate) and not(e.recorded_stale) and not(e.recorded_invalid) and
        (e.retried or e.suppressed)),
      (x.label_choice == "duplicate" and not(e.label_permitted) and e.category == "none" and
        not(e.recorded_duplicate))
    }
  })

  // P-INB-RESOURCE-01 (inbound-processing.md L75-L78): a client may refuse to retain
  // an unclassified transport object under a local resource bound with category
  // resource_refused, which makes no claim that the object is invalid or permanently
  // unreadable, is not a terminal duplicate, and does not claim transport history
  // synchronized before another delivery opportunity.
  val P_INB_RESOURCE_01 = s.resource_events.indices().forall(i => {
    val e = s.resource_events[i]
    val x = e.input
    and {
      e.permitted == (x.choice == "retain" or (x.choice == "refuse" and x.bound_exceeded)),
      e.refused == (e.permitted and x.choice == "refuse"),
      e.category == (if (e.refused) "resource_refused" else "none"),
      e.disposition == "none",
      e.terminal_duplicate == (e.permitted and x.choice == "refuse_as_duplicate"),
      e.rejected_as_invalid == (e.permitted and x.choice == "refuse_as_invalid"),
      e.permanently_unreadable == (e.permitted and x.choice == "refuse_permanently_unreadable"),
      not(e.terminal_duplicate or e.rejected_as_invalid or e.permanently_unreadable),
      e.refused implies
        (x.bound_exceeded and not(e.terminal_duplicate) and
          not(e.rejected_as_invalid) and not(e.permanently_unreadable)),
      e.history_synchronized ==
        (e.refused and x.claim_synchronized and x.another_delivery_opportunity),
      (e.refused and x.claim_synchronized and not(x.another_delivery_opportunity)) implies
        not(e.history_synchronized),
      not(e.refused) implies (e.category == "none" and not(e.history_synchronized))
    }
  })
  val NV_P_INB_RESOURCE_01 = and {
    s.resource_events.indices().exists(i => {
      val e = s.resource_events[i]
      val x = e.input
      e.refused and e.category == "resource_refused" and e.disposition == "none" and
        not(e.terminal_duplicate) and not(e.rejected_as_invalid) and
        not(e.permanently_unreadable) and x.claim_synchronized and
        not(x.another_delivery_opportunity) and not(e.history_synchronized)
    }),
    s.resource_events.indices().exists(i => {
      val e = s.resource_events[i]
      val x = e.input
      e.refused and e.history_synchronized and x.another_delivery_opportunity and
        x.claim_synchronized
    }),
    s.resource_events.indices().exists(i => {
      val e = s.resource_events[i]
      e.permitted and e.input.choice == "retain" and not(e.refused)
    })
  }

  // P-INB-INVALIDATION-01 (inbound-processing.md L136-L139): when convergence
  // supersedes a previously applied commit, emit a group-state-change invalidation
  // naming the superseded commit and withdraw state notifications attributed to it,
  // so no contradictory group-state change remains visible.
  val P_INB_INVALIDATION_01 = s.invalidation_events.indices().forall(i => {
    val e = s.invalidation_events[i]
    val x = e.input
    val required = x.supersedes_previously_applied
    val permittedExpected = not(required) or x.choice == "invalidate"
    val emittedExpected = permittedExpected and x.choice == "invalidate" and required
    and {
      e.permitted == permittedExpected,
      e.invalidation_emitted == emittedExpected,
      e.named_superseded_commit == (if (emittedExpected) x.superseded_commit else 0),
      e.notification_withdrawn == (emittedExpected and x.notification_visible),
      (e.permitted and required) implies
        (e.invalidation_emitted and
          e.named_superseded_commit == x.superseded_commit and
          (x.notification_visible implies e.notification_withdrawn)),
      e.invalidation_emitted implies
        (required and x.choice == "invalidate" and
          e.named_superseded_commit == x.superseded_commit),
      e.notification_withdrawn implies (e.invalidation_emitted and x.notification_visible),
      not(e.contradictory_notification_visible),
      e.contradictory_notification_visible ==
        (e.permitted and required and x.notification_visible and
          not(e.invalidation_emitted and x.notification_visible))
    }
  })
  val NV_P_INB_INVALIDATION_01 = s.invalidation_events.indices().exists(i => {
    val e = s.invalidation_events[i]
    val x = e.input
    x.supersedes_previously_applied and x.choice == "invalidate" and e.permitted and
      e.invalidation_emitted and e.named_superseded_commit == x.superseded_commit and
      x.notification_visible and e.notification_withdrawn and
      not(e.contradictory_notification_visible)
  })

  // P-INB-LIVE-01 (errors.md L78-L79): a convergence disposition is a live
  // classification that may change when missing state arrives or a later pass selects
  // a different branch, while at every point the input has only one current
  // disposition.
  val P_INB_LIVE_01 = s.live_events.indices().forall(i => {
    val e = s.live_events[i]
    val x = e.input
    val triggerAllowed =
      x.trigger == "missing_state_arrives" or x.trigger == "later_pass_selects_branch"
    val changedExpected = triggerAllowed and x.proposed_disposition != x.old_disposition
    val currentExpected =
      if (changedExpected) x.proposed_disposition else x.old_disposition
    and {
      e.permitted == triggerAllowed,
      e.changed == changedExpected,
      e.current_disposition == currentExpected,
      e.active_disposition_count == 1,
      inbValidDisposition(e.current_disposition),
      (not(x.trigger == "missing_state_arrives") and
        not(x.trigger == "later_pass_selects_branch")) implies
        (not(e.permitted) and not(e.changed) and e.current_disposition == x.old_disposition),
      e.changed implies
        (e.permitted and inbValidDisposition(x.proposed_disposition) and
          x.proposed_disposition != x.old_disposition),
      e.changed implies
        (x.trigger == "missing_state_arrives" or x.trigger == "later_pass_selects_branch")
    }
  })
  val NV_P_INB_LIVE_01 = and {
    s.live_events.indices().exists(i => {
      val e = s.live_events[i]
      e.input.trigger == "missing_state_arrives" and e.changed and
        e.current_disposition == "accepted" and e.active_disposition_count == 1
    }),
    s.live_events.indices().exists(i => {
      val e = s.live_events[i]
      e.input.trigger == "later_pass_selects_branch" and e.changed and
        e.current_disposition == "invalidated" and e.active_disposition_count == 1
    }),
    s.live_events.indices().exists(i => {
      val e = s.live_events[i]
      not(e.input.trigger == "missing_state_arrives") and
        not(e.input.trigger == "later_pass_selects_branch") and
        not(e.changed) and e.active_disposition_count == 1
    })
  }

  run PropertyWitness_P_INB_OUTCOME_01 = init
    .then(attemptOutcome(OutcomeChoices.nth(0)))
    .then(attemptOutcome(OutcomeChoices.nth(1)))
    .then(attemptOutcome(OutcomeChoices.nth(2)))
    .then(attemptOutcome(OutcomeChoices.nth(3)))
    .then(attemptOutcome(OutcomeChoices.nth(4)))
    .then(attemptOutcome(OutcomeChoices.nth(5)))
    .then(attemptOutcome(OutcomeChoices.nth(6)))
    .then(attemptOutcome(OutcomeChoices.nth(7)))
    .then(attemptOutcome(OutcomeChoices.nth(8)))
    .then(attemptOutcome(OutcomeChoices.nth(9)))
    .then(attemptOutcome(OutcomeChoices.nth(10)))
    .then(attemptOutcome(OutcomeChoices.nth(11)))
    .expect(P_INB_OUTCOME_01 and NV_P_INB_OUTCOME_01 and
      s.outcome_events[0].category == "none" and
      s.outcome_events[0].disposition == "accepted" and
      s.outcome_events[0].state_notification and not(s.outcome_events[0].payload_output) and
      s.outcome_events[1].payload_output and not(s.outcome_events[1].state_notification) and
      s.outcome_events[2].disposition == "deferred" and s.outcome_events[2].category == "duplicate" and
      s.outcome_events[3].disposition == "stale" and s.outcome_events[3].category == "stale_epoch" and
      s.outcome_events[4].disposition == "invalidated" and
      s.outcome_events[4].category == "none" and
      s.outcome_events[5].pre_convergence_rejected and
      s.outcome_events[5].category == "invalid_encoding" and
      not(s.outcome_events[5].state_notification) and
      not(s.outcome_events[5].payload_output) and
      s.outcome_events[6].category == "unknown_group" and
      s.outcome_events[7].category == "unsupported_required_feature" and
      s.outcome_events[8].category == "invalid_signature" and
      s.outcome_events[9].category == "duplicate" and
      s.outcome_events[10].category == "own_echo" and
      s.outcome_events[11].category == "wrong_recipient")

  run PropertyWitness_P_INB_IDENTITY_01 = init
    .then(attemptIdentity(IdentityChoices.nth(0)))
    .then(attemptIdentity(IdentityChoices.nth(1)))
    .then(attemptIdentity(IdentityChoices.nth(2)))
    .then(attemptIdentity(IdentityChoices.nth(3)))
    .then(attemptIdentity(IdentityChoices.nth(4)))
    .then(attemptIdentity(IdentityChoices.nth(5)))
    .then(attemptIdentity(IdentityChoices.nth(6)))
    .then(attemptIdentity(IdentityChoices.nth(7)))
    .expect(P_INB_IDENTITY_01 and NV_P_INB_IDENTITY_01 and
      s.identity_events[0].allowed and s.identity_events[0].valid_basis and
      s.identity_events[1].allowed and s.identity_events[2].allowed and
      s.identity_events[0].computed_id == s.identity_events[1].computed_id and
      s.identity_events[1].computed_id == s.identity_events[2].computed_id and
      not(s.identity_events[3].allowed) and not(s.identity_events[3].valid_basis) and
      not(s.identity_events[4].allowed) and not(s.identity_events[5].allowed) and
      not(s.identity_events[6].allowed) and not(s.identity_events[7].allowed))

  run PropertyWitness_P_INB_DUPLICATE_01 = init
    .then(attemptDup(DupChoices.nth(0)))
    .then(attemptDup(DupChoices.nth(1)))
    .then(attemptDup(DupChoices.nth(2)))
    .expect(P_INB_DUPLICATE_01 and NV_P_INB_DUPLICATE_01 and
      s.dup_events[0].category == "duplicate" and s.dup_events[0].disposition == "none" and
      s.dup_events[0].applied_count == 0 and s.dup_events[0].state_mutations == 0 and
      s.dup_events[1].category == "duplicate" and s.dup_events[1].applied_count == 0 and
      s.dup_events[2].category == "none" and s.dup_events[2].disposition == "accepted" and
      s.dup_events[2].applied_count == 1 and s.dup_events[2].state_mutations == 1)

  run PropertyWitness_P_INB_CLASSIFY_01 = init
    .then(attemptClassify(ClassifyChoices.nth(0)))
    .then(attemptClassify(ClassifyChoices.nth(1)))
    .then(attemptClassify(ClassifyChoices.nth(2)))
    .then(attemptClassify(ClassifyChoices.nth(3)))
    .expect(P_INB_CLASSIFY_01 and NV_P_INB_CLASSIFY_01 and
      s.classify_events[0].failed_closed and
      s.classify_events[0].outcome == "invalid_encoding" and
      s.classify_events[1].failed_closed and
      s.classify_events[1].outcome == "unsupported_required_feature" and
      s.classify_events[2].reached_convergence and not(s.classify_events[2].failed_closed) and
      s.classify_events[3].reached_convergence and s.classify_events[3].outcome == "admitted")

  run PropertyWitness_P_INB_TRANSPORT_01 = init
    .then(attemptDefer(DeferChoices.nth(0)))
    .then(attemptDefer(DeferChoices.nth(1)))
    .then(attemptDefer(DeferChoices.nth(2)))
    .then(attemptDefer(DeferChoices.nth(3)))
    .then(attemptDefer(DeferChoices.nth(4)))
    .then(attemptDefer(DeferChoices.nth(5)))
    .then(attemptDefer(DeferChoices.nth(6)))
    .expect(P_INB_TRANSPORT_01 and NV_P_INB_TRANSPORT_01 and
      s.defer_events[0].label_permitted and
      s.defer_events[0].category == "transport_deferred" and
      s.defer_events[0].retried and not(s.defer_events[0].suppressed) and
      not(s.defer_events[1].retry_permitted) and not(s.defer_events[1].retried) and
      not(s.defer_events[1].suppressed) and
      s.defer_events[2].retry_permitted and s.defer_events[2].suppressed and
      not(s.defer_events[3].label_permitted) and s.defer_events[3].category == "none" and
      not(s.defer_events[3].recorded_stale) and
      not(s.defer_events[4].label_permitted) and not(s.defer_events[4].recorded_invalid) and
      not(s.defer_events[5].label_permitted) and not(s.defer_events[5].recorded_duplicate) and
      s.defer_events[6].retry_permitted and s.defer_events[6].suppressed)

  run PropertyWitness_P_INB_RESOURCE_01 = init
    .then(attemptResource(ResourceChoices.nth(0)))
    .then(attemptResource(ResourceChoices.nth(1)))
    .then(attemptResource(ResourceChoices.nth(2)))
    .then(attemptResource(ResourceChoices.nth(3)))
    .then(attemptResource(ResourceChoices.nth(4)))
    .then(attemptResource(ResourceChoices.nth(5)))
    .then(attemptResource(ResourceChoices.nth(6)))
    .then(attemptResource(ResourceChoices.nth(7)))
    .expect(P_INB_RESOURCE_01 and NV_P_INB_RESOURCE_01 and
      s.resource_events[0].permitted and not(s.resource_events[0].refused) and
      s.resource_events[1].refused and
      s.resource_events[1].category == "resource_refused" and
      not(s.resource_events[1].terminal_duplicate) and
      not(s.resource_events[1].history_synchronized) and
      s.resource_events[2].refused and not(s.resource_events[2].history_synchronized) and
      s.resource_events[3].refused and s.resource_events[3].history_synchronized and
      not(s.resource_events[4].permitted) and not(s.resource_events[4].refused) and
      not(s.resource_events[5].permitted) and
      not(s.resource_events[5].terminal_duplicate) and
      not(s.resource_events[6].permitted) and
      not(s.resource_events[6].rejected_as_invalid) and
      not(s.resource_events[7].permitted) and
      not(s.resource_events[7].permanently_unreadable))

  run PropertyWitness_P_INB_INVALIDATION_01 = init
    .then(attemptInvalidation(InvalidationChoices.nth(0)))
    .then(attemptInvalidation(InvalidationChoices.nth(1)))
    .then(attemptInvalidation(InvalidationChoices.nth(2)))
    .then(attemptInvalidation(InvalidationChoices.nth(3)))
    .expect(P_INB_INVALIDATION_01 and NV_P_INB_INVALIDATION_01 and
      s.invalidation_events[0].permitted and
      s.invalidation_events[0].invalidation_emitted and
      s.invalidation_events[0].named_superseded_commit == 7 and
      s.invalidation_events[0].notification_withdrawn and
      not(s.invalidation_events[0].contradictory_notification_visible) and
      s.invalidation_events[1].invalidation_emitted and
      not(s.invalidation_events[1].notification_withdrawn) and
      not(s.invalidation_events[2].permitted) and
      not(s.invalidation_events[2].invalidation_emitted) and
      not(s.invalidation_events[2].contradictory_notification_visible) and
      s.invalidation_events[3].permitted and
      not(s.invalidation_events[3].invalidation_emitted))

  run PropertyWitness_P_INB_LIVE_01 = init
    .then(attemptLive(LiveChoices.nth(0)))
    .then(attemptLive(LiveChoices.nth(1)))
    .then(attemptLive(LiveChoices.nth(2)))
    .then(attemptLive(LiveChoices.nth(3)))
    .then(attemptLive(LiveChoices.nth(4)))
    .expect(P_INB_LIVE_01 and NV_P_INB_LIVE_01 and
      s.live_events[0].permitted and s.live_events[0].changed and
      s.live_events[0].current_disposition == "accepted" and
      s.live_events[1].permitted and s.live_events[1].changed and
      s.live_events[1].current_disposition == "invalidated" and
      s.live_events[2].permitted and not(s.live_events[2].changed) and
      s.live_events[2].current_disposition == "deferred" and
      not(s.live_events[3].permitted) and not(s.live_events[3].changed) and
      s.live_events[3].current_disposition == "accepted" and
      not(s.live_events[4].permitted) and s.live_events[4].current_disposition == "stale" and
      s.live_events[0].active_disposition_count == 1 and
      s.live_events[3].active_disposition_count == 1)

}
