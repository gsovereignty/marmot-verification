// Nostr-shaped Marmot app payload decoding model.
// Upstream: spec-source/foundation/application-messages.md "Encoding" (L52-66).
// A payload is one JSON object with exactly the members id, pubkey, created_at, kind,
// tags, content and no others. Decoders MUST reject: a `sig` member, an unknown
// top-level member, duplicate object keys, an id mismatch. Canonical JSON for the
// payload bytes is NOT required (L65-66 defers it to future message kinds), so member
// order, whitespace, escape spelling and numeric spelling are carried in the raw
// payload only so that properties can show they never influence the verdict.
module payload_encoding {
  import types.* from "./types"

  type RawPayload = {
    id: int,
    // top-level member names in the order they appear in the received bytes
    top_level: List[str],
    claimed_id: int,
    content_len: int,
    pubkey_len: int,
    created_at: int,
    kind: int,
    // serialization spelling of the received bytes (non-normative for decoding)
    whitespace_count: int,
    escape_style: int,
    numeric_style: int
  }

  type PState = {
    payloads: int -> RawPayload,
    decoded: Set[int],
    rejected: Set[int],
    dispositions: int -> str,
    witnessCounted: Set[int],
    delivered: Set[int],
    nextId: int
  }

  var s: PState

  // application-messages.md L54-55: exactly these members and no others.
  pure val RequiredSet: Set[str] = Set("id", "pubkey", "created_at", "kind", "tags", "content")

  pure def topLevelSet(p: RawPayload): Set[str] =
    p.top_level.foldl(Set(), (acc, k) => acc.union(Set(k)))

  // application-messages.md L62: duplicate object keys.
  pure def duplicateKeys(p: RawPayload): bool =
    p.top_level.length() != topLevelSet(p).size()

  // application-messages.md L60: a `sig` member.
  pure def hasSig(p: RawPayload): bool = topLevelSet(p).contains("sig")

  // application-messages.md L61: an unknown top-level member.
  pure def unknownTopLevel(p: RawPayload): bool =
    topLevelSet(p).exists(k => not(RequiredSet.contains(k)) and k != "sig")

  // application-messages.md L54-55: "exactly the members ... and no others".
  pure def missingRequired(p: RawPayload): bool =
    not(RequiredSet.subseteq(topLevelSet(p)))

  // Abstract stand-in for the canonical Nostr event id of [0, pubkey, created_at, kind,
  // tags, content] (application-messages.md L31-35). It depends on member VALUES only,
  // never on the spelling of the received bytes.
  pure def modelEventId(p: RawPayload): int =
    p.pubkey_len * 31 + p.created_at * 7 + p.kind * 13 + p.content_len * 17

  // application-messages.md L63: id must match the canonical Nostr event id.
  pure def idMatches(p: RawPayload): bool =
    p.claimed_id == modelEventId(p)

  // Normative decode rule. application-messages.md L52-66: the four MUST-reject
  // conditions plus the exact member set. Nothing about member order, whitespace,
  // escape style or numeric style may cause rejection.
  pure def decodeRule(p: RawPayload): str =
    if (duplicateKeys(p)) "invalid_duplicate_key"
    else if (hasSig(p)) "invalid_sig_member"
    else if (unknownTopLevel(p)) "invalid_unknown_member"
    else if (missingRequired(p)) "invalid_missing_member"
    else if (not(idMatches(p))) "invalid_event_id"
    else "accepted"

  pure def acceptedRule(p: RawPayload): bool =
    decodeRule(p) == "accepted"

  // protocol-core/convergence.md "App witness": a witness is a valid app message, so a
  // payload counts exactly when the normative decoder accepts it.
  pure def witnessCountsRule(p: RawPayload): bool =
    acceptedRule(p)

  action init = all {
    s' = {
      payloads: Map(), decoded: Set(), rejected: Set(), dispositions: Map(),
      witnessCounted: Set(), delivered: Set(), nextId: 1
    }
  }

  action addPayload(p: RawPayload): bool = all {
    not(s.payloads.keys().contains(p.id)),
    s' = s.with("payloads", s.payloads.put(p.id, p))
      .with("nextId", if (p.id >= s.nextId) p.id + 1 else s.nextId)
  }

  action decodePayload(id: int): bool = {
    val p = s.payloads.get(id)
    val outcome = decodeRule(p)
    val accepted = acceptedRule(p)
    all {
      s.payloads.keys().contains(id),
      s' = s.with("dispositions", s.dispositions.put(id, outcome))
        .with("decoded", if (accepted) s.decoded.union(Set(id)) else s.decoded.exclude(Set(id)))
        .with("rejected", if (accepted) s.rejected.exclude(Set(id)) else s.rejected.union(Set(id)))
    }
  }

  action useAsWitness(id: int): bool = {
    val p = s.payloads.get(id)
    all {
      s.payloads.keys().contains(id),
      s.dispositions.keys().contains(id),
      s' = s.with("witnessCounted", if (witnessCountsRule(p)) s.witnessCounted.union(Set(id)) else s.witnessCounted)
    }
  }

  action deliver(id: int): bool = {
    val p = s.payloads.get(id)
    all {
      s.payloads.keys().contains(id),
      s.dispositions.keys().contains(id),
      acceptedRule(p),
      s' = s.with("delivered", s.delivered.union(Set(id)))
    }
  }

  action addRandomPayload = {
    nondet shapeVariant = Set(0, 1, 2, 3, 4, 5, 6).oneOf()
    nondet ws = Set(0, 1).oneOf()
    nondet esc = Set(0, 1).oneOf()
    nondet num = Set(0, 1).oneOf()
    nondet idDelta = Set(0, 1).oneOf()
    nondet pubLen = Set(64).oneOf()
    nondet contentLen = Set(0, 2, 5).oneOf()
    nondet createdAt = Set(0, 5).oneOf()
    nondet kind = Set(9, 1).oneOf()
    val memberNames: List[str] =
      if (shapeVariant == 0) List("id", "pubkey", "created_at", "kind", "tags", "content")
      else if (shapeVariant == 1) List("content", "created_at", "id", "kind", "pubkey", "tags")
      else if (shapeVariant == 2) List("content", "created_at", "id", "id", "kind", "pubkey", "tags")
      else if (shapeVariant == 3) List("content", "created_at", "id", "kind", "pubkey", "tags", "sig")
      else if (shapeVariant == 4) List("content", "created_at", "id", "kind", "pubkey", "tags", "x-unknown")
      else if (shapeVariant == 5) List("tags", "kind", "content", "id", "created_at", "pubkey")
      else List("id", "pubkey", "created_at", "kind", "content")
    val baseId = pubLen * 31 + createdAt * 7 + kind * 13 + contentLen * 17
    val p: RawPayload = {
      id: s.nextId,
      top_level: memberNames,
      claimed_id: baseId + idDelta,
      content_len: contentLen,
      pubkey_len: pubLen,
      created_at: createdAt,
      kind: kind,
      whitespace_count: ws,
      escape_style: esc,
      numeric_style: num
    }
    all {
      s.nextId < 150,
      addPayload(p)
    }
  }

  action step = {
    nondet back = Set(1, 2, 3).oneOf()
    val id = s.nextId - back
    any { addRandomPayload, decodePayload(id), useAsWitness(id), deliver(id) }
  }
}
