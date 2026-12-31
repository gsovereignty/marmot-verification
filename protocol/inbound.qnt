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
    nextId: int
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
      nextId: 1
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

  action step = {
    nondet back = Set(1, 2, 3).oneOf()
    nondet authDraw = 0.to(3).oneOf()
    nondet delta = Set(1, 2).oneOf()
    val id = s.nextId - back
    any { arriveRandom, ingest(id), parentArrives(id, authDraw > 0), advanceTip(s.tip_epoch + delta) }
  }
}
