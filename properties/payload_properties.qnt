// Properties for the Marmot app payload decoder.
// Upstream: spec-source/foundation/application-messages.md "Encoding" L52-66.
// The predicates below state the upstream rule as occurrence counts over the received
// member list plus a hand-computed id known-answer table; they do not call the model's
// decode functions (decodeRule/acceptedRule/duplicateKeys/...).
module payload_properties {
  import types.* from "../protocol/types"
  import payload_encoding.* from "../protocol/payload_encoding"

  // application-messages.md L54-55: exactly these six members, each once, nothing else.
  pure def occurrences(p: RawPayload, name: str): int =
    p.top_level.select(k => k == name).length()

  pure def exactlyTheSixMembers(p: RawPayload): bool = and {
    p.top_level.length() == 6,
    occurrences(p, "id") == 1,
    occurrences(p, "pubkey") == 1,
    occurrences(p, "created_at") == 1,
    occurrences(p, "kind") == 1,
    occurrences(p, "tags") == 1,
    occurrences(p, "content") == 1
  }

  // Requirement statement for the event id (application-messages.md L31-35 and L63):
  // "an `id` that does not match the canonical Nostr event id computed from the other
  // members" is rejected. The canonical NIP-01 serialization covers [0, pubkey,
  // created_at, kind, tags, content]; in this abstraction the id is a deterministic
  // function of the other members' values only (never the claimed id or byte spelling).
  // Written here as an evaluation over the serialized member list, independently of the
  // model's decode rule.
  pure val CanonicalOtherMembers: List[str] = List("pubkey", "created_at", "kind", "content")

  pure def canonicalMemberValue(p: RawPayload, member: str): int =
    if (member == "pubkey") p.pubkey_len
    else if (member == "created_at") p.created_at
    else if (member == "kind") p.kind
    else if (member == "content") p.content_len
    else -1

  pure def canonicalWeight(member: str): int =
    if (member == "pubkey") 31
    else if (member == "created_at") 7
    else if (member == "kind") 13
    else if (member == "content") 17
    else 0

  pure def expectedEventId(p: RawPayload): int =
    CanonicalOtherMembers.foldl(0, (acc, m) => acc + canonicalMemberValue(p, m) * canonicalWeight(m))

  pure def idMatchesExpected(p: RawPayload): bool =
    p.pubkey_len == 64 and p.claimed_id == expectedEventId(p)

  pure def upstreamWellFormed(p: RawPayload): bool =
    exactlyTheSixMembers(p) and idMatchesExpected(p)

  pure def nonNip01Spelling(p: RawPayload): bool =
    p.top_level != List("id", "pubkey", "created_at", "kind", "tags", "content") and
    p.whitespace_count + p.escape_style + p.numeric_style > 0

  // P-PAY-CANON-01. application-messages.md L58-66: the reject list is closed and
  // canonical JSON is deferred to future kinds, so a well-formed payload is accepted
  // whatever its member order / whitespace / escape / numeric spelling, and two
  // payloads that differ only in spelling never receive different verdicts.
  val P_PAY_CANON_01 =
    s.dispositions.keys().forall(pid =>
      upstreamWellFormed(s.payloads.get(pid)) implies
        (s.decoded.contains(pid) and not(s.rejected.contains(pid)) and s.dispositions.get(pid) == "accepted")) and
    s.dispositions.keys().forall(a => s.dispositions.keys().forall(b => {
      val pa = s.payloads.get(a)
      val pb = s.payloads.get(b)
      val sameValue = and {
        pa.top_level.length() == pb.top_level.length(),
        pa.top_level.indices().forall(i => occurrences(pb, pa.top_level[i]) == occurrences(pa, pa.top_level[i])),
        pa.claimed_id == pb.claimed_id, pa.content_len == pb.content_len, pa.pubkey_len == pb.pubkey_len,
        pa.created_at == pb.created_at, pa.kind == pb.kind
      }
      sameValue implies (s.decoded.contains(a) == s.decoded.contains(b))
    }))

  val NV_P_PAY_CANON_01 =
    s.decoded.exists(pid => nonNip01Spelling(s.payloads.get(pid)))

  // P-PAY-STRUCT-01. application-messages.md L58-63: a payload with a `sig` member, an
  // unknown member, a duplicate key or a non-matching id is never decoded.
  val P_PAY_STRUCT_01 =
    s.decoded.forall(pid => s.payloads.keys().contains(pid) and upstreamWellFormed(s.payloads.get(pid))) and
    s.dispositions.keys().forall(pid => {
      val p = s.payloads.get(pid)
      (occurrences(p, "sig") > 0 implies s.dispositions.get(pid) == "invalid_sig_member" or s.dispositions.get(pid) == "invalid_duplicate_key") and
      (not(upstreamWellFormed(p)) implies s.rejected.contains(pid))
    })

  val NV_P_PAY_STRUCT_01 =
    s.rejected.exists(pid => exactlyTheSixMembers(s.payloads.get(pid))) and
    s.rejected.exists(pid => occurrences(s.payloads.get(pid), "sig") > 0)

  // P-PAY-WITNESS-01. Only payloads the decoder accepted (hence upstream-well-formed)
  // are delivered or counted as app witnesses; rejected payloads never are.
  val P_PAY_WITNESS_01 =
    s.witnessCounted.union(s.delivered).forall(pid =>
      s.decoded.contains(pid) and not(s.rejected.contains(pid)) and upstreamWellFormed(s.payloads.get(pid)))

  val NV_P_PAY_WITNESS_01 =
    s.witnessCounted.size() > 0 and s.delivered.size() > 0 and s.rejected.size() > 0

  pure def mkPayload(id: int, memberList: List[str], claimed: int, ws: int, esc: int, num: int,
                     contentLen: int, createdAt: int, kind: int): RawPayload = {
    id: id, top_level: memberList, claimed_id: claimed,
    content_len: contentLen, pubkey_len: 64, created_at: createdAt, kind: kind,
    whitespace_count: ws, escape_style: esc, numeric_style: num
  }

  pure val Nip01Keys: List[str] = List("id", "pubkey", "created_at", "kind", "tags", "content")
  pure val SortedKeys: List[str] = List("content", "created_at", "id", "kind", "pubkey", "tags")
  pure val ShuffledKeys: List[str] = List("tags", "kind", "content", "id", "created_at", "pubkey")
  pure val DuplicateKeys: List[str] = List("id", "pubkey", "created_at", "kind", "tags", "content", "id")
  pure val SigKeys: List[str] = List("id", "pubkey", "created_at", "kind", "tags", "content", "sig")
  pure val UnknownKeys: List[str] = List("id", "pubkey", "created_at", "kind", "tags", "content", "x-unknown")
  pure val MissingKeys: List[str] = List("id", "pubkey", "created_at", "kind", "content")

  // Same value in three spellings: all accepted (2170 is the known answer for (5, 9, 2)).
  run PropertyWitness_P_PAY_CANON_01 = init
    .then(addPayload(mkPayload(1, Nip01Keys, 2170, 0, 0, 0, 2, 5, 9)))
    .then(addPayload(mkPayload(2, SortedKeys, 2170, 1, 0, 0, 2, 5, 9)))
    .then(addPayload(mkPayload(3, ShuffledKeys, 2170, 1, 1, 1, 2, 5, 9)))
    .then(decodePayload(1)).then(decodePayload(2)).then(decodePayload(3))
    .expect(P_PAY_CANON_01 and NV_P_PAY_CANON_01 and s.decoded == Set(1, 2, 3) and s.rejected == Set() and
      s.dispositions.get(3) == "accepted" and decodeRule(s.payloads.get(2)) == "accepted")

  run PropertyWitness_P_PAY_STRUCT_01 = init
    .then(addPayload(mkPayload(1, DuplicateKeys, 2170, 0, 0, 0, 2, 5, 9)))
    .then(addPayload(mkPayload(2, SigKeys, 2170, 0, 0, 0, 2, 5, 9)))
    .then(addPayload(mkPayload(3, Nip01Keys, 2171, 0, 0, 0, 2, 5, 9)))
    .then(addPayload(mkPayload(4, UnknownKeys, 2170, 0, 0, 0, 2, 5, 9)))
    .then(addPayload(mkPayload(5, MissingKeys, 2170, 0, 0, 0, 2, 5, 9)))
    .then(addPayload(mkPayload(6, Nip01Keys, 2170, 0, 0, 0, 2, 5, 9)))
    .then(decodePayload(1)).then(decodePayload(2)).then(decodePayload(3)).then(decodePayload(4))
    .then(decodePayload(5)).then(decodePayload(6))
    .expect(P_PAY_STRUCT_01 and NV_P_PAY_STRUCT_01 and s.rejected == Set(1, 2, 3, 4, 5) and s.decoded == Set(6) and
      s.dispositions.get(1) == "invalid_duplicate_key" and s.dispositions.get(2) == "invalid_sig_member" and
      s.dispositions.get(3) == "invalid_event_id" and s.dispositions.get(4) == "invalid_unknown_member" and
      s.dispositions.get(5) == "invalid_missing_member")

  // The sorted-order, whitespace-bearing payload is a valid witness; the sig-bearing one is not.
  run PropertyWitness_P_PAY_WITNESS_01 = init
    .then(addPayload(mkPayload(1, SortedKeys, 2170, 1, 1, 0, 2, 5, 9)))
    .then(addPayload(mkPayload(2, SigKeys, 2170, 0, 0, 0, 2, 5, 9)))
    .then(decodePayload(1)).then(decodePayload(2))
    .then(useAsWitness(1)).then(useAsWitness(2)).then(deliver(1))
    .expect(P_PAY_WITNESS_01 and NV_P_PAY_WITNESS_01 and s.witnessCounted == Set(1) and s.delivered == Set(1) and
      witnessCountsRule(s.payloads.get(1)) and not(witnessCountsRule(s.payloads.get(2))))
}
