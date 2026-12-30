// Canonical JSON / Nostr-shaped Marmot app payload decoding model.
// Payloads carry their decoded structural representation (ordered top-level members,
// raw whitespace/escape/number spellings, claimed id and content) and the decoder
// derives canonical re-encoding and id matching from that representation.
module payload_encoding {
  import types.* from "./types"

  type RawPayload = {
    id: int,
    top_level: List[str],
    claimed_id: int,
    content_len: int,
    pubkey_len: int,
    created_at: int,
    kind: int,
    whitespace_count: int,
    escape_style: int,
    numeric_style: int
  }

  type PState = {
    mode: str,
    payloads: int -> RawPayload,
    decoded: Set[int],
    rejected: Set[int],
    dispositions: int -> str,
    decodeModes: int -> str,
    witnessCounted: Set[int],
    delivered: Set[int],
    nextId: int
  }

  var s: PState

  pure val RequiredMembers: List[str] = List("content", "created_at", "id", "kind", "pubkey", "tags")
  pure val RequiredSet: Set[str] = Set("content", "created_at", "id", "kind", "pubkey", "tags")

  pure def topLevelSet(p: RawPayload): Set[str] =
    p.top_level.foldl(Set(), (acc, k) => acc.union(Set(k)))

  pure def duplicateKeys(p: RawPayload): bool =
    p.top_level.length() != topLevelSet(p).size()

  pure def hasSig(p: RawPayload): bool = topLevelSet(p).contains("sig")

  pure def unknownTopLevel(p: RawPayload): bool =
    topLevelSet(p).exists(k => not(RequiredSet.contains(k)) and k != "sig")

  pure def missingRequired(p: RawPayload): bool =
    not(RequiredSet.subseteq(topLevelSet(p)))

  pure def pubkeyShapeOk(p: RawPayload): bool =
    p.pubkey_len == 64

  pure def semanticallyValid(p: RawPayload): bool =
    not(missingRequired(p)) and pubkeyShapeOk(p) and p.created_at >= 0 and p.kind >= 0

  pure def modelEventId(p: RawPayload): int =
    p.pubkey_len * 31 + p.created_at * 7 + p.kind * 13 + p.content_len * 17

  pure def idMatches(p: RawPayload): bool =
    p.claimed_id == modelEventId(p)

  pure def bytesCanonical(p: RawPayload): bool =
    p.top_level == RequiredMembers and p.whitespace_count == 0 and
    p.escape_style == 0 and p.numeric_style == 0

  pure def structuralAccepted(p: RawPayload): bool =
    not(duplicateKeys(p)) and not(hasSig(p)) and not(unknownTopLevel(p)) and
    semanticallyValid(p) and idMatches(p)

  pure def strictAccepted(p: RawPayload): bool =
    structuralAccepted(p) and bytesCanonical(p)

  pure def laxAccepted(p: RawPayload): bool =
    structuralAccepted(p)

  pure def decodeRule(mode: str, p: RawPayload): str =
    if (duplicateKeys(p)) "invalid_duplicate_key"
    else if (hasSig(p)) "invalid_sig_member"
    else if (unknownTopLevel(p)) "invalid_unknown_member"
    else if (not(semanticallyValid(p))) "invalid_structure"
    else if (not(idMatches(p))) "invalid_event_id"
    else if (mode == "byte_strict" and not(bytesCanonical(p))) "invalid_noncanonical_bytes"
    else if (mode == "semantic_lax") "accepted_semantic"
    else "accepted_canonical"

  pure def acceptedRule(mode: str, p: RawPayload): bool =
    decodeRule(mode, p) == "accepted_canonical" or decodeRule(mode, p) == "accepted_semantic"

  pure def witnessCountsRule(p: RawPayload): bool =
    strictAccepted(p)

  action init = all {
    s' = {
      mode: "byte_strict", payloads: Map(), decoded: Set(), rejected: Set(), dispositions: Map(),
      decodeModes: Map(), witnessCounted: Set(), delivered: Set(), nextId: 1
    }
  }

  action setMode(mode: str): bool = all {
    mode == "byte_strict" or mode == "semantic_lax",
    s' = s.with("mode", mode)
  }

  action addPayload(p: RawPayload): bool = all {
    not(s.payloads.keys().contains(p.id)),
    s' = s.with("payloads", s.payloads.put(p.id, p))
      .with("nextId", if (p.id >= s.nextId) p.id + 1 else s.nextId)
  }

  action decodePayload(id: int): bool = {
    val p = s.payloads.get(id)
    val outcome = decodeRule(s.mode, p)
    val accepted = acceptedRule(s.mode, p)
    all {
      s.payloads.keys().contains(id),
      s' = s.with("dispositions", s.dispositions.put(id, outcome))
        .with("decodeModes", s.decodeModes.put(id, s.mode))
        .with("decoded", if (accepted) s.decoded.union(Set(id)) else s.decoded.exclude(Set(id)))
        .with("rejected", if (accepted) s.rejected.exclude(Set(id)) else s.rejected.union(Set(id)))
    }
  }

  action useAsWitness(id: int): bool = {
    val p = s.payloads.get(id)
    all {
      s.payloads.keys().contains(id),
      s.decoded.contains(id),
      s' = s.with("witnessCounted", if (witnessCountsRule(p)) s.witnessCounted.union(Set(id)) else s.witnessCounted)
    }
  }

  action deliver(id: int): bool = {
    val p = s.payloads.get(id)
    all {
      s.payloads.keys().contains(id),
      s.decoded.contains(id),
      acceptedRule(s.mode, p),
      s' = s.with("delivered", s.delivered.union(Set(id)))
    }
  }

  action addRandomPayload = {
    nondet shapeVariant = Set(0, 1, 2, 3, 4, 5).oneOf()
    nondet ws = Set(0, 1).oneOf()
    nondet esc = Set(0, 1).oneOf()
    nondet num = Set(0, 1).oneOf()
    nondet idDelta = Set(0, 1).oneOf()
    nondet pubLen = Set(64, 4).oneOf()
    nondet contentLen = Set(0, 2, 5).oneOf()
    nondet createdAt = Set(0, 5).oneOf()
    nondet kind = Set(9, 1).oneOf()
    val memberNames: List[str] =
      if (shapeVariant == 0) RequiredMembers
      else if (shapeVariant == 1) List("id", "pubkey", "created_at", "kind", "tags", "content")
      else if (shapeVariant == 2) List("content", "created_at", "id", "id", "kind", "pubkey", "tags")
      else if (shapeVariant == 3) List("content", "created_at", "id", "kind", "pubkey", "tags", "sig")
      else if (shapeVariant == 4) List("content", "created_at", "id", "kind", "pubkey", "tags", "x-unknown")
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

  action step = any { addRandomPayload, decodePayload(s.nextId - 1), setMode("byte_strict"), setMode("semantic_lax") }
}
