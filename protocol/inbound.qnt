// Generative inbound classification model.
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
    invalidated: Set[int],
    deferred: Set[int],
    anchor: int,
    tip_epoch: int,
    canonicalMutations: int,
    nextId: int
  }

  var s: InboundState

  // Pre-convergence categories never receive a convergence disposition.
  // invalid_signature and authorization_failed are terminal pre-convergence
  // rejections once the candidate parent is authenticated.
  pure def classifyMessage(m: Msg, anchor: int, tip: int): str =
    if (m.malformed) "invalid_encoding"
    else if (not(m.group_known)) "unknown_group"
    else if (m.duplicate) "duplicate"
    else if (m.own_echo) "own_echo"
    else if (m.source_epoch < anchor) Stale
    else if (not(m.parent_present) or not(m.parent_auth_ok)) Deferred
    else if (not(m.sender_sig_ok)) "invalid_signature"
    else if (not(m.authz_ok)) AuthorizationFailed
    else Accepted

  pure def isDisposition(c: str): bool =
    c == Accepted or c == Deferred or c == Stale or c == Invalidated

  pure def isRejection(c: str): bool = not(isDisposition(c))

  action init = all {
    s' = {
      messages: Map(),
      dispositions: Map(),
      rejections: Map(),
      accepted: Set(),
      stale: Set(),
      invalidated: Set(),
      deferred: Set(),
      anchor: 1,
      tip_epoch: 6,
      canonicalMutations: 0,
      nextId: 1
    }
  }

  action arrive(m: Msg): bool = all {
    not(s.messages.keys().contains(m.id)),
    s' = s.with("messages", s.messages.put(m.id, m)),
  }

  action arriveRandom = {
    nondet groupKnown = Set(true, false).oneOf()
    nondet malformed = Set(true, false).oneOf()
    nondet dup = Set(true, false).oneOf()
    nondet echo = Set(true, false).oneOf()
    nondet sourceEp = Set(0, 1, 4, 5, 6, 7).oneOf()
    nondet parentPresent = Set(true, false).oneOf()
    nondet parentAuth = Set(true, false).oneOf()
    nondet sigOk = Set(true, false).oneOf()
    nondet authzOk = Set(true, false).oneOf()
    val m = {
      id: s.nextId, group_known: groupKnown, malformed: malformed, duplicate: dup, own_echo: echo,
      source_epoch: sourceEp, parent_present: parentPresent, parent_auth_ok: parentAuth,
      sender_sig_ok: sigOk, authz_ok: authzOk
    }
    all {
      s.nextId < 100,
      s' = s.with("messages", s.messages.put(s.nextId, m)).with("nextId", s.nextId + 1)
    }
  }

  action ingest(id: int): bool = {
    val m = s.messages.get(id)
    val c = classifyMessage(m, s.anchor, s.tip_epoch)
    all {
      s.messages.keys().contains(id),
      s' = s.with("dispositions", if (isDisposition(c)) s.dispositions.put(id, c) else s.dispositions)
        .with("rejections", if (isRejection(c)) s.rejections.put(id, c) else s.rejections)
        .with("accepted", if (c == Accepted) s.accepted.union(Set(id)) else s.accepted.exclude(Set(id)))
        .with("stale", if (c == Stale) s.stale.union(Set(id)) else s.stale.exclude(Set(id)))
        .with("invalidated", if (c == Invalidated) s.invalidated.union(Set(id)) else s.invalidated.exclude(Set(id)))
        .with("deferred", if (c == Deferred) s.deferred.union(Set(id)) else s.deferred.exclude(Set(id)))
        .with("canonicalMutations", if (c == Accepted) s.canonicalMutations + 1 else s.canonicalMutations)
    }
  }

  action ingestNext = {
    nondet id = s.messages.keys().filter(k => not(s.dispositions.keys().contains(k)) and not(s.rejections.keys().contains(k))).oneOf()
    ingest(id)
  }

  action updateParent(id: int, present: bool, authenticated: bool, authzOk: bool): bool = {
    val m = s.messages.get(id)
    all {
      s.messages.keys().contains(id),
      s' = s.with("messages", s.messages.put(id, m
        .with("parent_present", present).with("parent_auth_ok", authenticated).with("authz_ok", authzOk)
        .with("sender_sig_ok", true).with("malformed", false).with("duplicate", false).with("own_echo", false)
        .with("group_known", true)))
    }
  }

  action step = any { arriveRandom, ingestNext }
}
