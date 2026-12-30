module payload_properties {
  import types.* from "../protocol/types"
  import payload_encoding.* from "../protocol/payload_encoding"

  pure val TCanonicalKeys: List[str] = List("content", "created_at", "id", "kind", "pubkey", "tags")
  pure val TRequired: Set[str] = Set("content", "created_at", "id", "kind", "pubkey", "tags")

  pure def tMembers(p: RawPayload): Set[str] =
    p.top_level.foldl(Set(), (acc, k) => acc.union(Set(k)))

  pure def tDup(p: RawPayload): bool = p.top_level.length() != tMembers(p).size()
  pure def tSig(p: RawPayload): bool = tMembers(p).contains("sig")
  pure def tUnknown(p: RawPayload): bool = tMembers(p).exists(k => not(TRequired.contains(k)) and k != "sig")
  pure def tMissing(p: RawPayload): bool = not(TRequired.subseteq(tMembers(p)))
  pure def tIdMatch(p: RawPayload): bool =
    p.claimed_id == p.pubkey_len * 31 + p.created_at * 7 + p.kind * 13 + p.content_len * 17
  pure def tStruct(p: RawPayload): bool =
    not(tMissing(p)) and p.pubkey_len == 64 and p.created_at >= 0 and p.kind >= 0
  pure def tBytesCanonical(p: RawPayload): bool =
    p.top_level == TCanonicalKeys and p.whitespace_count == 0 and p.escape_style == 0 and p.numeric_style == 0

  pure def expectedStrict(p: RawPayload): bool =
    not(tDup(p)) and not(tSig(p)) and not(tUnknown(p)) and tStruct(p) and tIdMatch(p) and tBytesCanonical(p)

  pure def expectedLax(p: RawPayload): bool =
    not(tDup(p)) and not(tSig(p)) and not(tUnknown(p)) and tStruct(p) and tIdMatch(p)

  pure def expectedDecode(mode: str, p: RawPayload): bool =
    if (mode == "byte_strict") expectedStrict(p) else expectedLax(p)

  pure def mkPayload(id: int, memberList: List[str], idOk: bool, ws: int, esc: int, num: int,
                     pubLen: int, contentLen: int, createdAt: int, kind: int): RawPayload = {
    val baseId = pubLen * 31 + createdAt * 7 + kind * 13 + contentLen * 17
    {
      id: id, top_level: memberList, claimed_id: if (idOk) baseId else baseId + 1,
      content_len: contentLen, pubkey_len: pubLen, created_at: createdAt, kind: kind,
      whitespace_count: ws, escape_style: esc, numeric_style: num
    }
  }

  pure val CanonicalKeys: List[str] = List("content", "created_at", "id", "kind", "pubkey", "tags")
  pure val NonCanonicalKeys: List[str] = List("id", "pubkey", "created_at", "kind", "tags", "content")
  pure val DuplicateKeys: List[str] = List("content", "created_at", "id", "id", "kind", "pubkey", "tags")
  pure val SigKeys: List[str] = List("content", "created_at", "id", "kind", "pubkey", "tags", "sig")

  // Structured/forbidden-member/id checks and canonical byte equality on state-selecting decoding.
  // Dispositions are checked against the decoder mode recorded when each payload was decoded.
  val P_PAY_CANON_01 =
    s.dispositions.keys().forall(pid => {
      val p = s.payloads.get(pid)
      val mode = s.decodeModes.get(pid)
      val dec = expectedDecode(mode, p)
      (s.decoded.contains(pid) == dec) and
      (s.decoded.contains(pid) implies (s.dispositions.get(pid) == "accepted_canonical" or s.dispositions.get(pid) == "accepted_semantic")) and
      (mode == "byte_strict" and s.decoded.contains(pid) implies expectedStrict(p)) and
      (not(s.decoded.contains(pid)) implies not(s.delivered.contains(pid)) and not(s.witnessCounted.contains(pid)))
    }) and
    s.decoded.forall(pid => s.dispositions.keys().contains(pid)) and
    s.rejected.forall(pid => s.dispositions.keys().contains(pid))

  // Duplicate keys, sig, unknown top-level members, structural/id failure are always rejected, in either mode.
  val P_PAY_STRUCT_01 =
    s.payloads.keys().forall(pid => {
      val p = s.payloads.get(pid)
      if (s.dispositions.keys().contains(pid)) {
        if (tDup(p) or tSig(p) or tUnknown(p) or not(tStruct(p)) or not(tIdMatch(p)))
          not(s.decoded.contains(pid)) and s.rejected.contains(pid)
        else true
      } else true
    })

  // Witness counting and delivery require state-selecting canonical decoding.
  val P_PAY_WITNESS_01 =
    s.witnessCounted.forall(pid => s.payloads.keys().contains(pid) and expectedStrict(s.payloads.get(pid)) and s.decoded.contains(pid)) and
    s.delivered.forall(pid => s.payloads.keys().contains(pid) and s.decodeModes.keys().contains(pid) and
      expectedDecode(s.decodeModes.get(pid), s.payloads.get(pid)) and s.decoded.contains(pid)) and
    s.decoded.forall(pid => s.dispositions.keys().contains(pid))

  // Known protocol finding P-05: strict canonical decoding and lax semantic decoding disagree on noncanonical bytes.
  val P_PAY_AGREE_01 =
    s.payloads.keys().forall(pid => {
      val p = s.payloads.get(pid)
      strictAccepted(p) iff laxAccepted(p)
    })

  run PropertyWitness_P_PAY_CANON_01 = init
    .then(addPayload(mkPayload(1, CanonicalKeys, true, 0, 0, 0, 64, 2, 5, 9)))
    .then(addPayload(mkPayload(2, NonCanonicalKeys, true, 0, 0, 0, 64, 2, 5, 9)))
    .then(decodePayload(1)).then(decodePayload(2)).then(useAsWitness(1))
    .expect(P_PAY_CANON_01 and s.decoded.contains(1) and s.rejected.contains(2) and s.witnessCounted.contains(1))

  run PropertyWitness_P_PAY_STRUCT_01 = init
    .then(addPayload(mkPayload(1, DuplicateKeys, true, 0, 0, 0, 64, 2, 5, 9)))
    .then(addPayload(mkPayload(2, SigKeys, true, 0, 0, 0, 64, 2, 5, 9)))
    .then(addPayload(mkPayload(3, CanonicalKeys, false, 0, 0, 0, 64, 2, 5, 9)))
    .then(addPayload(mkPayload(4, CanonicalKeys, true, 0, 0, 0, 4, 2, 5, 9)))
    .then(setMode("semantic_lax"))
    .then(decodePayload(1)).then(decodePayload(2)).then(decodePayload(3)).then(decodePayload(4))
    .expect(P_PAY_STRUCT_01 and s.rejected.contains(1) and s.rejected.contains(2) and s.rejected.contains(3) and s.rejected.contains(4))

  run PropertyWitness_P_PAY_WITNESS_01 = init
    .then(addPayload(mkPayload(1, CanonicalKeys, true, 0, 0, 0, 64, 2, 5, 9)))
    .then(addPayload(mkPayload(2, NonCanonicalKeys, true, 0, 0, 0, 64, 2, 5, 9)))
    .then(setMode("semantic_lax")).then(decodePayload(1)).then(decodePayload(2)).then(deliver(1)).then(deliver(2))
    .then(setMode("byte_strict")).then(useAsWitness(1))
    .then(setMode("semantic_lax")).then(useAsWitness(2))
    .expect(P_PAY_WITNESS_01 and s.witnessCounted.contains(1) and not(s.witnessCounted.contains(2)) and s.delivered.contains(2))

  run Finding_P_PAY_AGREE_01 = init
    .then(addPayload(mkPayload(1, NonCanonicalKeys, true, 0, 0, 0, 64, 2, 5, 9)))
    .expect(not(P_PAY_AGREE_01))
}
