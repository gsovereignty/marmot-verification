// Inbound processing state machine for one receiving client.
//
// World: a transport (relay or adversary) delivers transport objects to the client in any
// order, any number of times, through any of two transport sources (`deliver`). It may also
// withhold an object for ever (never deliver it). A message id stands for the carried
// protocol bytes, so one id always names the same bytes
// (spec-source/protocol-core/inbound-processing.md L32-33).
//
// Client: peels the transport envelope, deduplicates, runs the branch-independent admission
// gate, and feeds admitted input into convergence, which assigns the live disposition and
// the application-visible output.
//
// Upstream rules encoded here:
//  - inbound-processing.md L30-36: deduplicate before applying state changes; the id does
//    not depend on transport source or receive order; a duplicate is not applied twice.
//  - inbound-processing.md L51-52, L61-62 and foundation/errors.md L46-55: malformed input,
//    a required feature the client lacks, an unknown group and an own echo are rejected
//    before convergence and receive no convergence disposition.
//  - inbound-processing.md L66-78 and errors.md L70-73: an object that cannot be decrypted
//    yet is transport_deferred and is retried when the decryption context changes; under a
//    local resource bound the client MAY refuse to retain it (resource_refused), which is
//    not a terminal duplicate and blocks a "synchronized" claim until the object gets
//    another delivery opportunity.
//  - convergence.md L207-229: a Commit with no authenticating retained parent stays
//    deferred while its source epoch is inside the rollback horizon of the LIVE tip
//    (canonical_tip_epoch - commit_source_epoch > max_rewind_commits expires it to stale);
//    once the parent is authenticated a failed signature or authorization is terminal; if
//    the parent arrives the Commit is replayed with the normal checks.
//  - inbound-processing.md L82-92: future-epoch application messages are deferred and
//    retried when convergence advances the canonical branch.
//  - retained-history.md L53-54 and inbound-processing.md L96-109: a Commit older than the
//    retained anchor is stale (BeyondAnchor); application messages older than the retained
//    app-payload window are stale; stale input does not mutate canonical state.
//  - retained-history.md L55-56 and errors.md L101-109: a Commit whose source epoch is
//    inside the rollback horizon but whose required retained state was lost from storage is
//    reported MissingRetainedAnchor (deferred, missing_history), canonical state is left
//    unchanged and the group moves to Unrecoverable.
//  - convergence.md L275-279, L391-403, L429-434 and inbound-processing.md L136-139,
//    L149-153: when a pass selects a competing branch, every previously applied Commit it
//    supersedes gets a group-state-change invalidation naming it, its notifications are
//    withdrawn and its disposition changes from accepted to deferred (losing branch still
//    eligible) or stale; application messages that decrypt only on the losing branch are
//    invalidated and their payloads withdrawn.
//
// Abstractions (see the report): branch scoring and chain contiguity belong to
// protocol/convergence.qnt, so `selectBranch` lets the environment pick the single competing
// branch made of all retained valid fork candidates, at most once per run; cryptography is
// replaced by per-message facts (signature ok, authorization ok, which branch an
// application message decrypts on, the canonical epoch whose keys open the transport
// envelope); only application messages can be transport-deferred; after Unrecoverable the
// client processes nothing (repair is out of scope).
module inbound {
  import types.* from "./types"

  pure val MaxId = 3
  pure val InitTip = 6
  // the retained anchor is closer to the tip than max_rewind_commits, so the anchor rule
  // and the rollback-horizon rule are distinguishable
  pure val InitAnchor = 3

  pure val CommitKind = "commit"
  pure val AppKind = "app"

  // Facts about the carried bytes. They never change after the first delivery.
  type Msg = {
    id: int,
    kind: str,
    group_known: bool,
    malformed: bool,
    unsupported_required: bool,
    own_echo: bool,
    // canonical epoch whose transport keys open the outer envelope (0: always available)
    key_epoch: int,
    source_epoch: int,
    // application messages only: 0 decrypts on the original chain, 1 only on the
    // competing branch
    on_branch: int,
    sender_sig_ok: bool,
    authz_ok: bool
  }

  type InboundState = {
    messages: int -> Msg,
    // ---- client protocol state ----
    seen: Set[int],
    parent_auth: Set[int],
    accepted: Set[int],
    deferred: Set[int],
    stale: Set[int],
    invalidated: Set[int],
    rejected: Set[(int, str)],
    retained: Set[int],
    refused: Set[int],
    missing: Set[int],
    candidates: Set[int],
    superseded: Set[int],
    canon: Set[int],
    notifications: Set[int],
    invalidations: Set[int],
    payloads: Set[int],
    payload_invalidated: Set[int],
    anchor: int,
    tip: int,
    lost: Set[int],
    lifecycle: int,
    switched: bool,
    fork_epoch: int,
    sync_claimed: bool,
    // ---- ghost history (never read by the client logic above) ----
    processed: Set[int],
    applied: Set[int],
    applied_twice: Set[int],
    out: Set[int],
    out_twice: Set[int],
    delivered_via: Set[(int, int)],
    dup_reported: Set[int],
    redelivered_deferred: Set[int],
    redelivered_final: Set[int],
    was_deferred: Set[int],
    ever_retained: Set[int],
    ever_refused: Set[int],
    retried: Set[int],
    last_action: str,
    max_tip: int,
    prev_accepted: Set[int],
    prev_deferred: Set[int],
    prev_stale: Set[int],
    prev_canon: Set[int],
    prev_payloads: Set[int],
    prev_tip: int,
    prev_switched: bool,
    last_repeat: bool
  }

  var s: InboundState

  // inbound-processing.md L30-33: the deduplication key is the message id alone.
  pure def dedupKey(id: int, via: int): int = id

  // Branch-independent admission gate (inbound-processing.md L51-54, L61-62;
  // errors.md L46-55).
  pure def admissionDefect(m: Msg): str =
    if (m.malformed) InvalidEncoding
    else if (not(m.group_known)) "unknown_group"
    else if (m.own_echo) "own_echo"
    else if (m.unsupported_required) "unsupported_required_feature"
    else "none"

  // inbound-processing.md L66-69.
  pure def decryptable(m: Msg, tip: int): bool = m.key_epoch <= tip

  // convergence.md L219-221.
  pure def deferredExpired(sourceEpoch: int, tip: int): bool =
    tip - sourceEpoch > MaxRewind

  pure def decryptsOnSelected(st: InboundState, m: Msg): bool =
    if (st.switched) (m.on_branch == 1 or m.source_epoch <= st.fork_epoch)
    else m.on_branch == 0

  pure def onlyOnLosing(st: InboundState, m: Msg): bool =
    st.switched and m.on_branch == 0 and m.source_epoch > st.fork_epoch

  // inbound-processing.md L87, L100-101, L149-153; convergence.md L398-403.
  pure def appOutcome(st: InboundState, m: Msg): str =
    if (st.tip - m.source_epoch > AppPayloadPastEpochLimit) Stale
    else if (onlyOnLosing(st, m)) Invalidated
    else if (not(decryptsOnSelected(st, m)) or m.source_epoch > st.tip) Deferred
    else Accepted

  // Classify (or reclassify) admitted application messages against the current
  // canonical state and hand accepted payloads to the application.
  pure def admitApps(st: InboundState, ids: Set[int]): InboundState = {
    val acc = ids.filter(i => appOutcome(st, st.messages.get(i)) == Accepted)
    val dfr = ids.filter(i => appOutcome(st, st.messages.get(i)) == Deferred)
    val old = ids.filter(i => appOutcome(st, st.messages.get(i)) == Stale)
    val inv = ids.filter(i => appOutcome(st, st.messages.get(i)) == Invalidated)
    { ...st,
      accepted: st.accepted.union(acc),
      deferred: st.deferred.exclude(ids).union(dfr),
      stale: st.stale.union(old),
      invalidated: st.invalidated.union(inv),
      payloads: st.payloads.union(acc),
      payload_invalidated: st.payload_invalidated.union(inv),
      out_twice: st.out_twice.union(acc.intersect(st.out)),
      out: st.out.union(acc),
      was_deferred: st.was_deferred.union(dfr) }
  }

  // Newly recovered application messages: admission gate, then convergence.
  pure def recoverApps(st: InboundState, ids: Set[int]): InboundState = {
    val bad = ids.filter(i => admissionDefect(st.messages.get(i)) != "none")
    val gated = { ...st,
      processed: st.processed.union(ids),
      rejected: st.rejected.union(bad.map(i => (i, admissionDefect(st.messages.get(i))))) }
    admitApps(gated, ids.exclude(bad))
  }

  // Runs whenever the canonical tip or the selected branch changed: deferred input is
  // reconsidered (inbound-processing.md L91-92), expired deferred Commits and permanently
  // ineligible losing-branch input become stale (convergence.md L219-226, L275-279), and
  // retained transport objects are retried (inbound-processing.md L71-72).
  pure def sweep(st: InboundState): InboundState = {
    val expiredWaiting = st.deferred.filter(i =>
      st.messages.get(i).kind == CommitKind and not(st.parent_auth.contains(i)) and
      not(st.missing.contains(i)) and deferredExpired(st.messages.get(i).source_epoch, st.tip))
    val expiredCandidates = st.candidates.filter(i =>
      deferredExpired(st.messages.get(i).source_epoch, st.tip))
    val expiredLosers =
      if (st.switched and st.tip - st.fork_epoch > MaxRewind) st.superseded.intersect(st.deferred)
      else Set()
    val expired = expiredWaiting.union(expiredCandidates).union(expiredLosers)
    val due = st.retained.filter(i => decryptable(st.messages.get(i), st.tip))
    val st1 = { ...st,
      deferred: st.deferred.exclude(expired),
      stale: st.stale.union(expired),
      candidates: st.candidates.exclude(expiredCandidates),
      retained: st.retained.exclude(due),
      seen: st.seen.union(due.map(i => dedupKey(i, 0))),
      retried: st.retried.union(due) }
    val st2 = recoverApps(st1, due)
    admitApps(st2, st2.deferred.filter(i => st2.messages.get(i).kind == AppKind))
  }

  // Convergence classification of one admitted Commit that is not currently deferred.
  pure def processCommit(st: InboundState, id: int): InboundState = {
    val m = st.messages.get(id)
    if (m.source_epoch < st.anchor)
      // retained-history.md L53-54: BeyondAnchor
      { ...st, stale: st.stale.union(Set(id)) }
    else if (st.lost.contains(m.source_epoch) and st.tip - m.source_epoch <= MaxRewind)
      // retained-history.md L55-56: MissingRetainedAnchor
      { ...st,
        deferred: st.deferred.union(Set(id)),
        missing: st.missing.union(Set(id)),
        was_deferred: st.was_deferred.union(Set(id)),
        lifecycle: Unrecoverable }
    else if (not(st.parent_auth.contains(id)))
      // convergence.md L207-221
      (if (deferredExpired(m.source_epoch, st.tip)) { ...st, stale: st.stale.union(Set(id)) }
       else { ...st,
         deferred: st.deferred.union(Set(id)),
         was_deferred: st.was_deferred.union(Set(id)) })
    else if (not(m.sender_sig_ok))
      { ...st, rejected: st.rejected.union(Set((id, InvalidSignature))) }
    else if (not(m.authz_ok))
      { ...st, rejected: st.rejected.union(Set((id, AuthorizationFailed))) }
    else if (m.source_epoch == st.tip)
      // linear advancement of the canonical tip (convergence.md L170-171)
      sweep({ ...st,
        accepted: st.accepted.union(Set(id)),
        canon: st.canon.union(Set(id)),
        notifications: st.notifications.union(Set(id)),
        applied_twice: if (st.applied.contains(id)) st.applied_twice.union(Set(id)) else st.applied_twice,
        applied: st.applied.union(Set(id)),
        tip: st.tip + 1 })
    else if (deferredExpired(m.source_epoch, st.tip))
      // convergence.md L227-229: a fork outside the horizon is stale
      { ...st, stale: st.stale.union(Set(id)) }
    else
      // convergence.md L393-394: valid Commit on a non-selected eligible branch
      { ...st,
        deferred: st.deferred.union(Set(id)),
        candidates: st.candidates.union(Set(id)),
        was_deferred: st.was_deferred.union(Set(id)) }
  }

  // inbound-processing.md L75-78.
  pure def refuseObject(st: InboundState, id: int): InboundState =
    { ...st,
      refused: st.refused.union(Set(id)),
      ever_refused: st.ever_refused.union(Set(id)),
      sync_claimed: false }

  // Ghost: remember the state before the step.
  def stamp(after: InboundState, repeat: bool, label: str): InboundState =
    { ...after,
      last_action: label,
      max_tip: if (after.tip > s.max_tip) after.tip else s.max_tip,
      prev_accepted: s.accepted,
      prev_deferred: s.deferred,
      prev_stale: s.stale,
      prev_canon: s.canon,
      prev_payloads: s.payloads,
      prev_tip: s.tip,
      prev_switched: s.switched,
      last_repeat: repeat }

  action init = all {
    s' = {
      messages: Map(),
      seen: Set(),
      parent_auth: Set(),
      accepted: Set(),
      deferred: Set(),
      stale: Set(),
      invalidated: Set(),
      rejected: Set(),
      retained: Set(),
      refused: Set(),
      missing: Set(),
      candidates: Set(),
      superseded: Set(),
      canon: Set(),
      notifications: Set(),
      invalidations: Set(),
      payloads: Set(),
      payload_invalidated: Set(),
      anchor: InitAnchor,
      tip: InitTip,
      lost: Set(),
      lifecycle: Stable,
      switched: false,
      fork_epoch: 0,
      sync_claimed: false,
      processed: Set(),
      applied: Set(),
      applied_twice: Set(),
      out: Set(),
      out_twice: Set(),
      delivered_via: Set(),
      dup_reported: Set(),
      redelivered_deferred: Set(),
      redelivered_final: Set(),
      was_deferred: Set(),
      ever_retained: Set(),
      ever_refused: Set(),
      retried: Set(),
      last_action: "init",
      max_tip: InitTip,
      prev_accepted: Set(),
      prev_deferred: Set(),
      prev_stale: Set(),
      prev_canon: Set(),
      prev_payloads: Set(),
      prev_tip: InitTip,
      prev_switched: false,
      last_repeat: false
    }
  }

  // The transport hands the client one copy of the bytes `m` through source `via`. This is
  // the first delivery of those bytes or a redelivery (relay duplicate, second
  // subscription, adversarial replay). `parentHeld` says whether, at first delivery of a
  // Commit, the client already retains a state that authenticates it as parent.
  action deliver(m: Msg, via: int, parentHeld: bool): bool = {
    val id = m.id
    val known = s.messages.keys().contains(id)
    val repeat = s.processed.contains(id)
    val st0 = { ...s,
      messages: s.messages.put(id, m),
      delivered_via: s.delivered_via.union(Set((id, via))),
      parent_auth:
        if (not(known) and parentHeld and m.kind == CommitKind) s.parent_auth.union(Set(id))
        else s.parent_auth,
      redelivered_deferred:
        if (repeat and s.deferred.contains(id)) s.redelivered_deferred.union(Set(id))
        else s.redelivered_deferred,
      redelivered_final:
        if (repeat and (s.applied.contains(id) or s.out.contains(id))) s.redelivered_final.union(Set(id))
        else s.redelivered_final }
    val after =
      if (s.seen.contains(dedupKey(id, via)))
        // duplicate: reported, nothing applied (inbound-processing.md L35-36)
        { ...st0, dup_reported: st0.dup_reported.union(Set(id)) }
      else if (s.retained.contains(id))
        // already retained; retries MAY be suppressed while the context is unchanged (L73)
        st0
      else if (not(decryptable(m, s.tip)))
        // local resource bound: one retained undecryptable object (L75-76)
        (if (s.retained != Set()) refuseObject(st0, id)
         else { ...st0,
           retained: st0.retained.union(Set(id)),
           ever_retained: st0.ever_retained.union(Set(id)),
           refused: st0.refused.exclude(Set(id)) })
      else {
        val st1 = { ...st0,
          seen: st0.seen.union(Set(dedupKey(id, via))),
          refused: st0.refused.exclude(Set(id)) }
        if (m.kind == AppKind) recoverApps(st1, Set(id))
        else if (admissionDefect(m) != "none")
          { ...st1,
            processed: st1.processed.union(Set(id)),
            rejected: st1.rejected.union(Set((id, admissionDefect(m)))) }
        else processCommit({ ...st1, processed: st1.processed.union(Set(id)) }, id)
      }
    all {
      s.lifecycle != Unrecoverable,
      id >= 1,
      id <= MaxId,
      known implies s.messages.get(id) == m,
      m.kind == CommitKind or m.kind == AppKind,
      m.kind == CommitKind implies m.key_epoch == 0,
      s' = stamp(after, repeat, "deliver")
    }
  }

  // A retained state is offered as the parent of a deferred Commit. If it authenticates
  // the Commit, the Commit is replayed with the normal checks (convergence.md L227-229).
  // A state that does not authenticate it changes nothing (convergence.md L196-197).
  action parentArrives(id: int, authenticated: bool): bool = {
    val replayed = processCommit({ ...s,
      parent_auth: s.parent_auth.union(Set(id)),
      deferred: s.deferred.exclude(Set(id)) }, id)
    all {
      s.lifecycle != Unrecoverable,
      s.deferred.contains(id),
      s.messages.get(id).kind == CommitKind,
      not(s.parent_auth.contains(id)),
      not(s.missing.contains(id)),
      s' = stamp(if (authenticated) replayed else s, false, "parentArrives")
    }
  }

  // The canonical tip advances through Commits this model does not track individually.
  action advanceTip(delta: int): bool = all {
    s.lifecycle != Unrecoverable,
    delta > 0,
    s' = stamp(sweep({ ...s, tip: s.tip + delta }), false, "advanceTip")
  }

  // Fault: retained state for a past canonical epoch is lost from storage. A deferred
  // Commit that needs that state inside the rollback horizon is then reported
  // MissingRetainedAnchor (retained-history.md L55-56; detection is modelled as immediate).
  action loseRetained(epoch: int): bool = {
    val hit = s.deferred.filter(i =>
      s.messages.get(i).kind == CommitKind and s.messages.get(i).source_epoch == epoch and
      s.tip - epoch <= MaxRewind)
    all {
      s.lifecycle != Unrecoverable,
      epoch >= s.anchor,
      epoch < s.tip,
      s' = stamp({ ...s,
        lost: s.lost.union(Set(epoch)),
        missing: s.missing.union(hit),
        lifecycle: if (hit != Set()) Unrecoverable else s.lifecycle }, false, "loseRetained")
    }
  }

  // The client tells the transport binding that the affected history is synchronized.
  action claimSynchronized = all {
    s.lifecycle != Unrecoverable,
    s.refused == Set(),
    not(s.sync_claimed),
    s' = stamp({ ...s, sync_claimed: true }, false, "claimSynchronized")
  }

  // A convergence pass selects the competing branch formed by the retained valid fork
  // candidates over the branch the client had applied (convergence.md L265-279, L381-434).
  // `first` and `last` are the candidates with the lowest and highest source epoch.
  action selectBranchAt(first: int, last: int): bool = {
    val fork = s.messages.get(first).source_epoch
    val newTip = s.messages.get(last).source_epoch + 1
    val loserEligible = newTip - fork <= MaxRewind
    val sup = s.canon.filter(i => s.messages.get(i).source_epoch >= fork)
    val lostPayloads = s.payloads.filter(i =>
      s.messages.get(i).on_branch == 0 and s.messages.get(i).source_epoch > fork)
    val selected = { ...s,
      switched: true,
      fork_epoch: fork,
      tip: newTip,
      canon: s.canon.exclude(sup).union(s.candidates),
      accepted: s.accepted.exclude(sup).exclude(lostPayloads).union(s.candidates),
      deferred:
        if (loserEligible) s.deferred.exclude(s.candidates).union(sup)
        else s.deferred.exclude(s.candidates),
      stale: if (loserEligible) s.stale else s.stale.union(sup),
      was_deferred: if (loserEligible) s.was_deferred.union(sup) else s.was_deferred,
      superseded: sup,
      candidates: Set(),
      notifications: s.notifications.exclude(sup).union(s.candidates),
      invalidations: s.invalidations.union(sup),
      invalidated: s.invalidated.union(lostPayloads),
      payloads: s.payloads.exclude(lostPayloads),
      payload_invalidated: s.payload_invalidated.union(lostPayloads),
      applied_twice: s.applied_twice.union(s.candidates.intersect(s.applied)),
      applied: s.applied.union(s.candidates) }
    all {
      s.lifecycle != Unrecoverable,
      not(s.switched),
      s.candidates.contains(first),
      s.candidates.contains(last),
      s.candidates.forall(i => s.messages.get(i).source_epoch >= fork),
      s.candidates.forall(i => s.messages.get(i).source_epoch < newTip),
      // eligibility: pass_base_epoch - fork_epoch <= max_rewind_commits, and no state
      // older than the retained anchor is needed (convergence.md L265-273)
      s.tip - fork <= MaxRewind,
      fork >= s.anchor,
      s' = stamp(sweep(selected), false, "selectBranch")
    }
  }

  action selectBranch = {
    nondet first = 1.to(MaxId).oneOf()
    nondet last = 1.to(MaxId).oneOf()
    selectBranchAt(first, last)
  }

  action deliverPick = {
    nondet id = 1.to(MaxId).oneOf()
    nondet isApp = Set(true, false).oneOf()
    // draws are weighted towards well-formed input near the canonical tip so that random
    // simulation reaches the deeper scenarios; every value remains possible
    nondet bad = 0.to(11).oneOf()
    nondet epochDraw = 0.to(10).oneOf()
    nondet keyDraw = 0.to(3).oneOf()
    nondet branchDraw = 0.to(3).oneOf()
    nondet sigDraw = 0.to(4).oneOf()
    nondet authzDraw = 0.to(4).oneOf()
    nondet via = Set(0, 1).oneOf()
    nondet parentHeld = Set(true, false).oneOf()
    val sourceEp =
      if (epochDraw == 0) 0
      else if (epochDraw == 1) 2
      else if (epochDraw == 2) s.tip - 1
      else if (epochDraw == 3) s.tip + 1
      else if (epochDraw == 4) s.tip + 2
      else if (epochDraw == 5) 5
      else if (epochDraw == 6) s.tip - 6
      else s.tip
    val keyEp = if (keyDraw == 0) s.tip + 1 else 0
    val branch = if (branchDraw == 0) 1 else 0
    val sigOk = sigDraw > 0
    val authzOk = authzDraw > 0
    val fresh = {
      id: id, kind: if (isApp) AppKind else CommitKind,
      group_known: bad != 1, malformed: bad == 2, unsupported_required: bad == 3, own_echo: bad == 4,
      key_epoch: if (isApp) keyEp else 0, source_epoch: sourceEp,
      on_branch: if (isApp) branch else 0,
      sender_sig_ok: sigOk, authz_ok: authzOk
    }
    val m = if (s.messages.keys().contains(id)) s.messages.get(id) else fresh
    deliver(m, via, parentHeld)
  }

  // The guard comes first so that the simulator does not enumerate every draw of a
  // delivery that cannot happen.
  action deliverRandom = all {
    s.lifecycle != Unrecoverable,
    deliverPick
  }

  action parentArrivesRandom = {
    nondet id = 1.to(MaxId).oneOf()
    nondet authenticated = Set(true, false).oneOf()
    parentArrives(id, authenticated)
  }

  action advanceTipRandom = {
    nondet delta = 1.to(4).oneOf()
    advanceTip(delta)
  }

  action loseRetainedRandom = {
    nondet epoch = Set(4, 5, 6).oneOf()
    loseRetained(epoch)
  }

  action step = any {
    deliverRandom,
    parentArrivesRandom,
    advanceTipRandom,
    loseRetainedRandom,
    claimSynchronized,
    selectBranch
  }
}
