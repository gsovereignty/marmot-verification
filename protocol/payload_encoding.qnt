// Canonical JSON / Nostr-shaped Marmot app payload decoding model.
module payload_encoding {
  import types.* from "./types"

  type Payload = {
    id: int,
    order_canonical: bool,
    whitespace_canonical: bool,
    escape_canonical: bool,
    numeric_canonical: bool,
    bytes_equal_reencoding: bool,
    duplicate_keys: bool,
    has_sig: bool,
    unknown_top_level: bool,
    id_matches_canonical: bool,
    semantically_valid: bool,
    payload_digest: int
  }

  type PState = {
    mode: str,
    payloads: int -> Payload,
    decoded: Set[int],
    rejected: Set[int],
    dispositions: int -> str,
    witnessCounted: Set[int],
    delivered: Set[int],
    nextId: int
  }

  var s: PState

  pure def strictAccepted(p: Payload): bool =
    p.order_canonical and p.whitespace_canonical and p.escape_canonical and p.numeric_canonical and
    p.bytes_equal_reencoding and not(p.duplicate_keys) and not(p.has_sig) and
    not(p.unknown_top_level) and p.id_matches_canonical and p.semantically_valid

  pure def laxAccepted(p: Payload): bool =
    not(p.duplicate_keys) and not(p.has_sig) and not(p.unknown_top_level) and
    p.id_matches_canonical and p.semantically_valid

  pure def decodeRule(mode: str, p: Payload): str =
    if (p.duplicate_keys) "invalid_duplicate_key"
    else if (p.has_sig) "invalid_sig_member"
    else if (p.unknown_top_level) "invalid_unknown_member"
    else if (not(p.id_matches_canonical)) "invalid_event_id"
    else if (not(p.semantically_valid)) "invalid_structure"
    else if (mode == "strict" and not(strictAccepted(p))) "invalid_noncanonical_bytes"
    else if (mode == "lax" and laxAccepted(p)) "accepted_semantic"
    else "accepted_canonical"

  pure def acceptedRule(mode: str, p: Payload): bool =
    decodeRule(mode, p) == "accepted_canonical" or decodeRule(mode, p) == "accepted_semantic"

  pure def witnessCountsRule(mode: str, p: Payload): bool =
    acceptedRule(mode, p) and mode == "strict"

  action init = all {
    s' = {
      mode: "strict", payloads: Map(), decoded: Set(), rejected: Set(), dispositions: Map(),
      witnessCounted: Set(), delivered: Set(), nextId: 1
    }
  }

  action setMode(mode: str): bool = all {
    mode == "strict" or mode == "lax",
    s' = s.with("mode", mode)
  }

  action addPayload(p: Payload): bool = all {
    not(s.payloads.keys().contains(p.id)),
    s' = s.with("payloads", s.payloads.put(p.id, p))
      .with("nextId", if (p.id >= s.nextId) p.id + 1 else s.nextId)
  }

  action decodePayload(id: int): bool = {
    val p = s.payloads.get(id)
    val outcome = decodeRule(s.mode, p)
    all {
      s.payloads.keys().contains(id),
      s' = s.with("dispositions", s.dispositions.put(id, outcome))
        .with("decoded", if (acceptedRule(s.mode, p)) s.decoded.union(Set(id)) else s.decoded.exclude(Set(id)))
        .with("rejected", if (acceptedRule(s.mode, p)) s.rejected.exclude(Set(id)) else s.rejected.union(Set(id)))
    }
  }

  action useAsWitness(id: int): bool = {
    val p = s.payloads.get(id)
    all {
      s.payloads.keys().contains(id),
      s' = s.with("witnessCounted", if (witnessCountsRule(s.mode, p)) s.witnessCounted.union(Set(id)) else s.witnessCounted)
    }
  }

  action deliver(id: int): bool = {
    val p = s.payloads.get(id)
    all {
      s.payloads.keys().contains(id),
      acceptedRule(s.mode, p),
      s' = s.with("delivered", s.delivered.union(Set(id)))
    }
  }

  action addRandomPayload = {
    nondet order = Set(true, false).oneOf()
    nondet ws = Set(true, false).oneOf()
    nondet esc = Set(true, false).oneOf()
    nondet num = Set(true, false).oneOf()
    nondet reenc = Set(true, false).oneOf()
    nondet dup = Set(true, false).oneOf()
    nondet sig = Set(true, false).oneOf()
    nondet unk = Set(true, false).oneOf()
    nondet idOk = Set(true, false).oneOf()
    nondet sem = Set(true, false).oneOf()
    val p: Payload = {
      id: s.nextId, order_canonical: order, whitespace_canonical: ws, escape_canonical: esc,
      numeric_canonical: num, bytes_equal_reencoding: reenc, duplicate_keys: dup, has_sig: sig,
      unknown_top_level: unk, id_matches_canonical: idOk, semantically_valid: sem,
      payload_digest: s.nextId * 17
    }
    all {
      s.nextId < 150,
      addPayload(p)
    }
  }

  action step = any { addRandomPayload, decodePayload(s.nextId - 1), setMode("strict"), setMode("lax") }
}
