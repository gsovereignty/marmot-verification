// Generative inbound classification model.
// Upstream: spec-source/protocol-core/convergence.md
//  - L205-210: a Commit with no authenticating retained parent stays deferred while its
//    source epoch is inside or ahead of the rollback horizon; once the parent is
//    authenticated a failed authorization is terminal; absence of the parent is never
//    an authorization failure;
//  - L212-226: deferred Commit expiry is epoch-based on the live canonical tip:
//    canonical_tip_epoch - commit_source_epoch > max_rewind_commits;
//  - L228-229: if the parent arrives first the Commit is replayed.
// and protocol-core/retained-history.md L55-56 (older than the anchor -> stale).
// Also models protocol-core/inbound-processing.md and foundation/errors.md outcomes,
// identity/deduplication, classification failure, transport-deferred/refused object
// handling, invalidation of superseded applied commits, and live disposition changes.
module inbound {
  import types.* from "./types"

  type Msg = {
    id: int,
    group_known: bool,
    malformed: bool,
    duplicate: bool,
    own_echo: bool,
    source_epoch: int,
    parent_present: bool,
    parent_auth_ok: bool,
    sender_sig_ok: bool,
    authz_ok: bool
  }

  type InboundState = {
    messages: int -> Msg,
    dispositions: int -> str,
    rejections: int -> str,
    accepted: Set[int],
    stale: Set[int],
    deferred: Set[int],
    // every message that has ever been deferred
    was_deferred: Set[int],
    // canonical tip epoch at the moment each message was last classified
    ingest_tip: int -> int,
    anchor: int,
    tip_epoch: int,
    // tip advances caused by an accepted linear Commit / by convergence elsewhere
    canonicalMutations: int,
    externalAdvances: int,
    nextId: int,
    outcome_events: List[OutcomeEvent],
    identity_events: List[IdentityEvent],
    dup_events: List[DupEvent],
    classify_events: List[ClassifyEvent],
    defer_events: List[DeferEvent],
    resource_events: List[ResourceEvent],
    invalidation_events: List[InvalidationEvent],
    live_events: List[LiveEvent]
  }

  // ---- Phase 3 inbound-processing and errors event-sourced slice ----

  type OutcomeInput = {
    group_known: bool,
    malformed: bool,
    duplicate: bool,
    own_echo: bool,
    wrong_recipient: bool,
    unsupported_required_feature: bool,
    branch_sig_ok: bool,
    disposition_choice: str,
    reason_category: str,
    canonical_changed: bool,
    payload_accepted: bool
  }
  type OutcomeEvent = {
    input: OutcomeInput,
    category: str,
    disposition: str,
    pre_convergence_rejected: bool,
    state_notification: bool,
    payload_output: bool
  }

  type IdentityInput = {
    carried_bytes: int,
    receive_order: int,
    transport_source: int,
    subscription_id: int,
    storage_id: int,
    basis: str
  }
  type IdentityEvent = {
    input: IdentityInput,
    allowed: bool,
    valid_basis: bool,
    depends_on_local: bool,
    stable_for_bytes: bool,
    computed_id: int
  }

  type DupInput = { seen_before: bool, apply_requested: bool }
  type DupEvent = {
    input: DupInput,
    category: str,
    disposition: str,
    deduplicated_before_apply: bool,
    applied_count: int,
    state_mutations: int
  }

  type ClassifyInput = {
    malformed: bool,
    unsupported_required: bool,
    policy_requires_support: bool
  }
  type ClassifyEvent = {
    input: ClassifyInput,
    outcome: str,
    failed_closed: bool,
    reached_convergence: bool
  }

  type DeferInput = {
    retained: bool,
    decryptable_now: bool,
    later_context_possible: bool,
    context_changed: bool,
    could_change_result: bool,
    retry_choice: str,
    label_choice: str
  }
  type DeferEvent = {
    input: DeferInput,
    label_permitted: bool,
    category: str,
    disposition: str,
    recorded_duplicate: bool,
    recorded_stale: bool,
    recorded_invalid: bool,
    retry_permitted: bool,
    retried: bool,
    suppressed: bool
  }

  type ResourceInput = {
    bound_exceeded: bool,
    choice: str,
    another_delivery_opportunity: bool,
    claim_synchronized: bool
  }
  type ResourceEvent = {
    input: ResourceInput,
    permitted: bool,
    refused: bool,
    category: str,
    disposition: str,
    terminal_duplicate: bool,
    rejected_as_invalid: bool,
    permanently_unreadable: bool,
    history_synchronized: bool
  }

  type InvalidationInput = {
    supersedes_previously_applied: bool,
    superseded_commit: int,
    notification_visible: bool,
    choice: str
  }
  type InvalidationEvent = {
    input: InvalidationInput,
    permitted: bool,
    invalidation_emitted: bool,
    named_superseded_commit: int,
    notification_withdrawn: bool,
    contradictory_notification_visible: bool
  }

  type LiveInput = {
    input_id: int,
    old_disposition: str,
    trigger: str,
    proposed_disposition: str
  }
  type LiveEvent = {
    input: LiveInput,
    permitted: bool,
    changed: bool,
    current_disposition: str,
    active_disposition_count: int
  }

  var s: InboundState

  // convergence.md L219-221.
  pure def deferredExpired(sourceEpoch: int, tip: int): bool =
    tip - sourceEpoch > MaxRewind

  // Pre-convergence categories never receive a convergence disposition.
  // invalid_signature and authorization_failed are terminal pre-convergence
  // rejections once the candidate parent is authenticated.
  pure def classifyMessage(m: Msg, anchor: int, tip: int): str =
    if (m.malformed) "invalid_encoding"
    else if (not(m.group_known)) "unknown_group"
    else if (m.duplicate) "duplicate"
    else if (m.own_echo) "own_echo"
    else if (m.source_epoch < anchor) Stale
    else if (not(m.parent_present) or not(m.parent_auth_ok))
      (if (deferredExpired(m.source_epoch, tip)) Stale else Deferred)
    else if (not(m.sender_sig_ok)) "invalid_signature"
    else if (not(m.authz_ok)) AuthorizationFailed
    else Accepted

  pure def isDisposition(c: str): bool =
    c == Accepted or c == Deferred or c == Stale or c == Invalidated

  pure def isRejection(c: str): bool = not(isDisposition(c))

  // Epoch-based sweep of deferred input against the live canonical tip.
  pure def sweepDeferred(st: InboundState, tip: int): InboundState = {
    val expired = st.deferred.filter(id => deferredExpired(st.messages.get(id).source_epoch, tip))
    st.with("dispositions", expired.fold(st.dispositions, (acc, id) => acc.put(id, Stale)))
      .with("deferred", st.deferred.exclude(expired))
      .with("stale", st.stale.union(expired))
  }

  // Model decision helpers for the event-sourced slice (not used by properties).

  pure def outcomePreCategory(x: OutcomeInput): str =
    if (x.malformed) "invalid_encoding"
    else if (not(x.group_known)) "unknown_group"
    else if (x.duplicate) "duplicate"
    else if (x.own_echo) "own_echo"
    else if (x.wrong_recipient) "wrong_recipient"
    else if (x.unsupported_required_feature) "unsupported_required_feature"
    else if (not(x.branch_sig_ok)) "invalid_signature"
    else "none"

  pure def outcomeCategory(x: OutcomeInput): str =
    if (outcomePreCategory(x) != "none") outcomePreCategory(x)
    else if (x.disposition_choice == "stale" or x.disposition_choice == "deferred")
      x.reason_category
    else "none"

  pure def outcomeDisposition(x: OutcomeInput): str =
    if (outcomePreCategory(x) == "none") x.disposition_choice else "none"

  pure def identityBasisAllowed(basis: str): bool =
    basis == "protocol_bytes" or basis == "stable_message_id"

  pure def identityBasisLocal(basis: str): bool =
    basis == "receive_order" or basis == "transport_source_order" or
      basis == "subscription_id" or basis == "storage_id"

  pure def identityCompute(x: IdentityInput): int =
    if (x.basis == "protocol_bytes" or x.basis == "stable_message_id")
      x.carried_bytes * 10
    else if (x.basis == "receive_order")
      x.receive_order * 1000 + x.carried_bytes
    else if (x.basis == "transport_source_order")
      x.transport_source * 1000 + x.carried_bytes
    else if (x.basis == "subscription_id")
      x.subscription_id * 1000 + x.carried_bytes
    else
      x.storage_id * 1000 + x.carried_bytes

  pure def duplicateShouldDeduplicate(x: DupInput): bool =
    x.seen_before

  pure def classifyOutcome(x: ClassifyInput): str =
    if (x.malformed) "invalid_encoding"
    else if (x.unsupported_required and x.policy_requires_support)
      "unsupported_required_feature"
    else "admitted"

  pure def deferLabelAllowed(x: DeferInput): bool =
    x.label_choice == "transport_deferred"

  pure def deferRetryAllowed(x: DeferInput): bool =
    if (x.retained and x.context_changed and x.could_change_result)
      x.retry_choice == "retry"
    else true

  pure def resourceActionAllowed(x: ResourceInput): bool =
    x.choice == "retain" or (x.choice == "refuse" and x.bound_exceeded)

  pure def resourceSynchronized(x: ResourceInput): bool =
    x.claim_synchronized and x.another_delivery_opportunity

  pure def invalidationAllowed(x: InvalidationInput): bool =
    not(x.supersedes_previously_applied) or x.choice == "invalidate"

  pure def liveChangeAllowed(x: LiveInput): bool =
    x.trigger == "missing_state_arrives" or x.trigger == "later_pass_selects_branch"

  // Template lists.

  pure val OutcomeChoices: List[OutcomeInput] = List(
    { group_known: true, malformed: false, duplicate: false, own_echo: false, wrong_recipient: false, unsupported_required_feature: false, branch_sig_ok: true, disposition_choice: "accepted", reason_category: "none", canonical_changed: true, payload_accepted: false },
    { group_known: true, malformed: false, duplicate: false, own_echo: false, wrong_recipient: false, unsupported_required_feature: false, branch_sig_ok: true, disposition_choice: "accepted", reason_category: "none", canonical_changed: false, payload_accepted: true },
    { group_known: true, malformed: false, duplicate: false, own_echo: false, wrong_recipient: false, unsupported_required_feature: false, branch_sig_ok: true, disposition_choice: "deferred", reason_category: "duplicate", canonical_changed: false, payload_accepted: false },
    { group_known: true, malformed: false, duplicate: false, own_echo: false, wrong_recipient: false, unsupported_required_feature: false, branch_sig_ok: true, disposition_choice: "stale", reason_category: "stale_epoch", canonical_changed: false, payload_accepted: false },
    { group_known: true, malformed: false, duplicate: false, own_echo: false, wrong_recipient: false, unsupported_required_feature: false, branch_sig_ok: true, disposition_choice: "invalidated", reason_category: "none", canonical_changed: false, payload_accepted: false },
    { group_known: true, malformed: true, duplicate: false, own_echo: false, wrong_recipient: false, unsupported_required_feature: false, branch_sig_ok: true, disposition_choice: "accepted", reason_category: "none", canonical_changed: true, payload_accepted: true },
    { group_known: false, malformed: false, duplicate: false, own_echo: false, wrong_recipient: false, unsupported_required_feature: false, branch_sig_ok: true, disposition_choice: "accepted", reason_category: "none", canonical_changed: true, payload_accepted: false },
    { group_known: true, malformed: false, duplicate: false, own_echo: false, wrong_recipient: false, unsupported_required_feature: true, branch_sig_ok: true, disposition_choice: "accepted", reason_category: "none", canonical_changed: false, payload_accepted: false },
    { group_known: true, malformed: false, duplicate: false, own_echo: false, wrong_recipient: false, unsupported_required_feature: false, branch_sig_ok: false, disposition_choice: "accepted", reason_category: "none", canonical_changed: false, payload_accepted: false },
    { group_known: true, malformed: false, duplicate: true, own_echo: false, wrong_recipient: false, unsupported_required_feature: false, branch_sig_ok: true, disposition_choice: "accepted", reason_category: "none", canonical_changed: false, payload_accepted: false },
    { group_known: true, malformed: false, duplicate: false, own_echo: true, wrong_recipient: false, unsupported_required_feature: false, branch_sig_ok: true, disposition_choice: "accepted", reason_category: "none", canonical_changed: false, payload_accepted: false },
    { group_known: true, malformed: false, duplicate: false, own_echo: false, wrong_recipient: true, unsupported_required_feature: false, branch_sig_ok: true, disposition_choice: "accepted", reason_category: "none", canonical_changed: false, payload_accepted: false }
  )

  pure val IdentityChoices: List[IdentityInput] = List(
    { carried_bytes: 42, receive_order: 1, transport_source: 1, subscription_id: 1, storage_id: 1, basis: "protocol_bytes" },
    { carried_bytes: 42, receive_order: 9, transport_source: 7, subscription_id: 5, storage_id: 3, basis: "protocol_bytes" },
    { carried_bytes: 42, receive_order: 2, transport_source: 8, subscription_id: 6, storage_id: 4, basis: "stable_message_id" },
    { carried_bytes: 42, receive_order: 1, transport_source: 1, subscription_id: 1, storage_id: 1, basis: "receive_order" },
    { carried_bytes: 42, receive_order: 9, transport_source: 1, subscription_id: 1, storage_id: 1, basis: "receive_order" },
    { carried_bytes: 42, receive_order: 1, transport_source: 7, subscription_id: 1, storage_id: 1, basis: "transport_source_order" },
    { carried_bytes: 42, receive_order: 1, transport_source: 1, subscription_id: 5, storage_id: 1, basis: "subscription_id" },
    { carried_bytes: 42, receive_order: 1, transport_source: 1, subscription_id: 1, storage_id: 3, basis: "storage_id" }
  )

  pure val DupChoices: List[DupInput] = List(
    { seen_before: true, apply_requested: true },
    { seen_before: true, apply_requested: false },
    { seen_before: false, apply_requested: true }
  )

  pure val ClassifyChoices: List[ClassifyInput] = List(
    { malformed: true, unsupported_required: false, policy_requires_support: false },
    { malformed: false, unsupported_required: true, policy_requires_support: true },
    { malformed: false, unsupported_required: true, policy_requires_support: false },
    { malformed: false, unsupported_required: false, policy_requires_support: false }
  )

  pure val DeferChoices: List[DeferInput] = List(
    { retained: true, decryptable_now: false, later_context_possible: true, context_changed: true, could_change_result: true, retry_choice: "retry", label_choice: "transport_deferred" },
    { retained: true, decryptable_now: false, later_context_possible: true, context_changed: true, could_change_result: true, retry_choice: "suppress", label_choice: "transport_deferred" },
    { retained: true, decryptable_now: false, later_context_possible: true, context_changed: false, could_change_result: true, retry_choice: "suppress", label_choice: "transport_deferred" },
    { retained: true, decryptable_now: false, later_context_possible: true, context_changed: true, could_change_result: true, retry_choice: "retry", label_choice: "stale_epoch" },
    { retained: true, decryptable_now: false, later_context_possible: true, context_changed: true, could_change_result: true, retry_choice: "retry", label_choice: "invalid_encoding" },
    { retained: true, decryptable_now: false, later_context_possible: true, context_changed: true, could_change_result: true, retry_choice: "retry", label_choice: "duplicate" },
    { retained: true, decryptable_now: false, later_context_possible: true, context_changed: true, could_change_result: false, retry_choice: "suppress", label_choice: "transport_deferred" }
  )

  pure val ResourceChoices: List[ResourceInput] = List(
    { bound_exceeded: true, choice: "retain", another_delivery_opportunity: false, claim_synchronized: false },
    { bound_exceeded: true, choice: "refuse", another_delivery_opportunity: false, claim_synchronized: false },
    { bound_exceeded: true, choice: "refuse", another_delivery_opportunity: false, claim_synchronized: true },
    { bound_exceeded: true, choice: "refuse", another_delivery_opportunity: true, claim_synchronized: true },
    { bound_exceeded: false, choice: "refuse", another_delivery_opportunity: true, claim_synchronized: true },
    { bound_exceeded: true, choice: "refuse_as_duplicate", another_delivery_opportunity: true, claim_synchronized: true },
    { bound_exceeded: true, choice: "refuse_as_invalid", another_delivery_opportunity: true, claim_synchronized: true },
    { bound_exceeded: true, choice: "refuse_permanently_unreadable", another_delivery_opportunity: true, claim_synchronized: true }
  )

  pure val InvalidationChoices: List[InvalidationInput] = List(
    { supersedes_previously_applied: true, superseded_commit: 7, notification_visible: true, choice: "invalidate" },
    { supersedes_previously_applied: true, superseded_commit: 7, notification_visible: false, choice: "invalidate" },
    { supersedes_previously_applied: true, superseded_commit: 7, notification_visible: true, choice: "keep" },
    { supersedes_previously_applied: false, superseded_commit: 0, notification_visible: true, choice: "keep" }
  )

  pure val LiveChoices: List[LiveInput] = List(
    { input_id: 1, old_disposition: "deferred", trigger: "missing_state_arrives", proposed_disposition: "accepted" },
    { input_id: 2, old_disposition: "accepted", trigger: "later_pass_selects_branch", proposed_disposition: "invalidated" },
    { input_id: 3, old_disposition: "deferred", trigger: "missing_state_arrives", proposed_disposition: "deferred" },
    { input_id: 4, old_disposition: "accepted", trigger: "none", proposed_disposition: "stale" },
    { input_id: 5, old_disposition: "stale", trigger: "none", proposed_disposition: "stale" }
  )

  action init = all {
    s' = {
      messages: Map(),
      dispositions: Map(),
      rejections: Map(),
      accepted: Set(),
      stale: Set(),
      deferred: Set(),
      was_deferred: Set(),
      ingest_tip: Map(),
      anchor: 1,
      tip_epoch: 6,
      canonicalMutations: 0,
      externalAdvances: 0,
      nextId: 1,
      outcome_events: List(),
      identity_events: List(),
      dup_events: List(),
      classify_events: List(),
      defer_events: List(),
      resource_events: List(),
      invalidation_events: List(),
      live_events: List()
    }
  }

  action arrive(m: Msg): bool = all {
    not(s.messages.keys().contains(m.id)),
    s' = s.with("messages", s.messages.put(m.id, m))
      .with("nextId", if (m.id >= s.nextId) m.id + 1 else s.nextId)
  }

  pure def classified(st: InboundState, id: int, m: Msg): InboundState = {
    val c = classifyMessage(m, st.anchor, st.tip_epoch)
    // an accepted Commit whose source epoch is the canonical tip advances it linearly
    val linear = c == Accepted and m.source_epoch == st.tip_epoch
    val newTip = if (linear) st.tip_epoch + 1 else st.tip_epoch
    val recorded = st
      .with("dispositions", if (isDisposition(c)) st.dispositions.put(id, c)
        else st.dispositions.keys().exclude(Set(id)).fold(Map(), (acc, k) => acc.put(k, st.dispositions.get(k))))
      .with("rejections", if (isRejection(c)) st.rejections.put(id, c) else st.rejections)
      .with("accepted", if (c == Accepted) st.accepted.union(Set(id)) else st.accepted)
      .with("stale", if (c == Stale) st.stale.union(Set(id)) else st.stale)
      .with("deferred", if (c == Deferred) st.deferred.union(Set(id)) else st.deferred.exclude(Set(id)))
      .with("was_deferred", if (c == Deferred) st.was_deferred.union(Set(id)) else st.was_deferred)
      .with("ingest_tip", st.ingest_tip.put(id, st.tip_epoch))
      .with("canonicalMutations", if (linear) st.canonicalMutations + 1 else st.canonicalMutations)
      .with("tip_epoch", newTip)
    if (linear) sweepDeferred(recorded, newTip) else recorded
  }

  // First classification of an arrived message.
  action ingest(id: int): bool = all {
    s.messages.keys().contains(id),
    not(s.dispositions.keys().contains(id)),
    not(s.rejections.keys().contains(id)),
    s' = classified(s, id, s.messages.get(id))
  }

  // The missing parent of a deferred Commit arrives (authenticated or not) and the
  // Commit is replayed (convergence.md L228-229). Only deferred input can be revived;
  // stale and rejected input is terminal.
  action parentArrives(id: int, authenticated: bool): bool = {
    val m = s.messages.get(id).with("parent_present", true).with("parent_auth_ok", authenticated)
    all {
      s.deferred.contains(id),
      s' = classified(s.with("messages", s.messages.put(id, m)), id, m)
    }
  }

  // The canonical tip advances for another reason (a selected branch was applied).
  action advanceTip(newTip: int): bool = all {
    newTip > s.tip_epoch,
    s' = sweepDeferred(s.with("tip_epoch", newTip).with("externalAdvances", s.externalAdvances + (newTip - s.tip_epoch)), newTip)
  }

  action attemptOutcome(x: OutcomeInput): bool = {
    val category = outcomeCategory(x)
    val disposition = outcomeDisposition(x)
    val ev: OutcomeEvent = {
      input: x,
      category: category,
      disposition: disposition,
      pre_convergence_rejected: disposition == "none",
      state_notification: disposition == "accepted" and x.canonical_changed,
      payload_output: disposition == "accepted" and x.payload_accepted
    }
    all { s' = s.with("outcome_events", s.outcome_events.append(ev)) }
  }

  action attemptIdentity(x: IdentityInput): bool = {
    val valid = identityBasisAllowed(x.basis)
    val local = identityBasisLocal(x.basis)
    val ev: IdentityEvent = {
      input: x,
      allowed: valid,
      valid_basis: valid,
      depends_on_local: local,
      stable_for_bytes: valid,
      computed_id: identityCompute(x)
    }
    all { s' = s.with("identity_events", s.identity_events.append(ev)) }
  }

  action attemptDup(x: DupInput): bool = {
    val dup = duplicateShouldDeduplicate(x)
    val applied = if (dup) 0 else if (x.apply_requested) 1 else 0
    val ev: DupEvent = {
      input: x,
      category: if (dup) "duplicate" else "none",
      disposition: if (dup) "none" else "accepted",
      deduplicated_before_apply: dup,
      applied_count: applied,
      state_mutations: applied
    }
    all { s' = s.with("dup_events", s.dup_events.append(ev)) }
  }

  action attemptClassify(x: ClassifyInput): bool = {
    val outcome = classifyOutcome(x)
    val ev: ClassifyEvent = {
      input: x,
      outcome: outcome,
      failed_closed: outcome != "admitted",
      reached_convergence: outcome == "admitted"
    }
    all { s' = s.with("classify_events", s.classify_events.append(ev)) }
  }

  action attemptDefer(x: DeferInput): bool = {
    val labelOk = deferLabelAllowed(x)
    val retryOk = deferRetryAllowed(x)
    val ev: DeferEvent = {
      input: x,
      label_permitted: labelOk,
      category: if (labelOk) "transport_deferred" else "none",
      disposition: "none",
      recorded_duplicate: labelOk and x.label_choice == "duplicate",
      recorded_stale: labelOk and x.label_choice == "stale_epoch",
      recorded_invalid: labelOk and x.label_choice == "invalid_encoding",
      retry_permitted: retryOk,
      retried: retryOk and x.retry_choice == "retry",
      suppressed: retryOk and x.retry_choice == "suppress"
    }
    all { s' = s.with("defer_events", s.defer_events.append(ev)) }
  }

  action attemptResource(x: ResourceInput): bool = {
    val allowed = resourceActionAllowed(x)
    val refused = allowed and x.choice == "refuse"
    val ev: ResourceEvent = {
      input: x,
      permitted: allowed,
      refused: refused,
      category: if (refused) "resource_refused" else "none",
      disposition: "none",
      terminal_duplicate: allowed and x.choice == "refuse_as_duplicate",
      rejected_as_invalid: allowed and x.choice == "refuse_as_invalid",
      permanently_unreadable: allowed and x.choice == "refuse_permanently_unreadable",
      history_synchronized: refused and resourceSynchronized(x)
    }
    all { s' = s.with("resource_events", s.resource_events.append(ev)) }
  }

  action attemptInvalidation(x: InvalidationInput): bool = {
    val allowed = invalidationAllowed(x)
    val emitted = allowed and x.choice == "invalidate" and x.supersedes_previously_applied
    val ev: InvalidationEvent = {
      input: x,
      permitted: allowed,
      invalidation_emitted: emitted,
      named_superseded_commit: if (emitted) x.superseded_commit else 0,
      notification_withdrawn: emitted and x.notification_visible,
      contradictory_notification_visible: allowed and x.supersedes_previously_applied and
        x.notification_visible and not(emitted and x.notification_visible)
    }
    all { s' = s.with("invalidation_events", s.invalidation_events.append(ev)) }
  }

  action attemptLive(x: LiveInput): bool = {
    val allowed = liveChangeAllowed(x)
    val changed = allowed and x.proposed_disposition != x.old_disposition
    val ev: LiveEvent = {
      input: x,
      permitted: allowed,
      changed: changed,
      current_disposition: if (changed) x.proposed_disposition else x.old_disposition,
      active_disposition_count: 1
    }
    all { s' = s.with("live_events", s.live_events.append(ev)) }
  }

  action randomOutcome = {
    nondet idx = OutcomeChoices.indices().oneOf()
    attemptOutcome(OutcomeChoices.nth(idx))
  }
  action randomIdentity = {
    nondet idx = IdentityChoices.indices().oneOf()
    attemptIdentity(IdentityChoices.nth(idx))
  }
  action randomDup = {
    nondet idx = DupChoices.indices().oneOf()
    attemptDup(DupChoices.nth(idx))
  }
  action randomClassify = {
    nondet idx = ClassifyChoices.indices().oneOf()
    attemptClassify(ClassifyChoices.nth(idx))
  }
  action randomDefer = {
    nondet idx = DeferChoices.indices().oneOf()
    attemptDefer(DeferChoices.nth(idx))
  }
  action randomResource = {
    nondet idx = ResourceChoices.indices().oneOf()
    attemptResource(ResourceChoices.nth(idx))
  }
  action randomInvalidation = {
    nondet idx = InvalidationChoices.indices().oneOf()
    attemptInvalidation(InvalidationChoices.nth(idx))
  }
  action randomLive = {
    nondet idx = LiveChoices.indices().oneOf()
    attemptLive(LiveChoices.nth(idx))
  }

  action arriveRandom = {
    nondet bad = 0.to(11).oneOf()
    nondet sourceEp = Set(0, 1, 4, 5, 6, 7, 8).oneOf()
    nondet parentPresent = Set(true, false).oneOf()
    nondet sigDraw = 0.to(3).oneOf()
    nondet authzDraw = 0.to(2).oneOf()
    val m = {
      id: s.nextId, group_known: bad != 0, malformed: bad == 1, duplicate: bad == 2, own_echo: bad == 3,
      source_epoch: sourceEp, parent_present: parentPresent, parent_auth_ok: parentPresent,
      sender_sig_ok: sigDraw > 0, authz_ok: authzDraw > 0
    }
    all {
      s.nextId < 100,
      arrive(m)
    }
  }

  action randomNew = any {
    randomOutcome,
    randomIdentity,
    randomDup,
    randomClassify,
    randomDefer,
    randomResource,
    randomInvalidation,
    randomLive
  }

  action step = {
    nondet back = Set(1, 2, 3).oneOf()
    nondet authDraw = 0.to(3).oneOf()
    nondet delta = Set(1, 2).oneOf()
    val id = s.nextId - back
    any {
      arriveRandom,
      ingest(id),
      parentArrives(id, authDraw > 0),
      advanceTip(s.tip_epoch + delta),
      randomNew
    }
  }
}
