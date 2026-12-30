module payload_properties {
  import types.* from "../protocol/types"
  import payload_encoding.* from "../protocol/payload_encoding"

  pure def expectedStrict(p: Payload): bool =
    p.order_canonical and p.whitespace_canonical and p.escape_canonical and p.numeric_canonical and
    p.bytes_equal_reencoding and not(p.duplicate_keys) and not(p.has_sig) and
    not(p.unknown_top_level) and p.id_matches_canonical and p.semantically_valid

  pure def expectedLax(p: Payload): bool =
    not(p.duplicate_keys) and not(p.has_sig) and not(p.unknown_top_level) and
    p.id_matches_canonical and p.semantically_valid

  pure def expectedDecode(mode: str, p: Payload): bool =
    if (mode == "strict") expectedStrict(p) else expectedLax(p)

  // Structured/forbidden-member/id checks and canonical byte equality on state-selecting decoding.
  val P_PAY_CANON_01 =
    s.payloads.keys().forall(pid => {
      val p = s.payloads.get(pid)
      val dec = expectedDecode(s.mode, p)
      (s.decoded.contains(pid) == dec) and
      (s.decoded.contains(pid) implies (s.dispositions.get(pid) == "accepted_canonical" or s.dispositions.get(pid) == "accepted_semantic")) and
      (s.mode == "strict" and s.decoded.contains(pid) implies expectedStrict(p)) and
      (not(s.decoded.contains(pid)) implies not(s.delivered.contains(pid)) and not(s.witnessCounted.contains(pid)))
    })

  // Duplicate keys, sig, unknown top-level members and id mismatch are always rejected, in either mode.
  val P_PAY_STRUCT_01 =
    s.payloads.keys().forall(pid => {
      val p = s.payloads.get(pid)
      if (s.dispositions.keys().contains(pid)) {
        if (p.duplicate_keys or p.has_sig or p.unknown_top_level or not(p.id_matches_canonical) or not(p.semantically_valid))
          not(s.decoded.contains(pid)) and s.rejected.contains(pid)
        else true
      } else true
    })

  // Witness counting and delivery require state-selecting canonical decoding.
  val P_PAY_WITNESS_01 =
    s.witnessCounted.forall(pid => s.payloads.keys().contains(pid) and expectedStrict(s.payloads.get(pid)) and s.decoded.contains(pid)) and
    s.delivered.forall(pid => s.payloads.keys().contains(pid) and expectedDecode(s.mode, s.payloads.get(pid)) and s.decoded.contains(pid)) and
    s.decoded.forall(pid => s.dispositions.keys().contains(pid))

  // Known protocol finding P-05: strict canonical decoding and lax semantic decoding disagree on noncanonical bytes.
  val P_PAY_AGREE_01 =
    s.payloads.keys().forall(pid => {
      val p = s.payloads.get(pid)
      acceptedRule("strict", p) iff acceptedRule("lax", p)
    })

  run PropertyWitness_P_PAY_CANON_01 = init
    .then(addPayload({ id: 1, order_canonical: true, whitespace_canonical: true, escape_canonical: true, numeric_canonical: true, bytes_equal_reencoding: true, duplicate_keys: false, has_sig: false, unknown_top_level: false, id_matches_canonical: true, semantically_valid: true, payload_digest: 1 }))
    .then(addPayload({ id: 2, order_canonical: false, whitespace_canonical: true, escape_canonical: true, numeric_canonical: true, bytes_equal_reencoding: false, duplicate_keys: false, has_sig: false, unknown_top_level: false, id_matches_canonical: true, semantically_valid: true, payload_digest: 2 }))
    .then(decodePayload(1)).then(decodePayload(2)).then(useAsWitness(1))
    .expect(P_PAY_CANON_01 and s.decoded.contains(1) and s.rejected.contains(2) and s.witnessCounted.contains(1))

  run PropertyWitness_P_PAY_STRUCT_01 = init
    .then(addPayload({ id: 1, order_canonical: true, whitespace_canonical: true, escape_canonical: true, numeric_canonical: true, bytes_equal_reencoding: true, duplicate_keys: true, has_sig: false, unknown_top_level: false, id_matches_canonical: true, semantically_valid: true, payload_digest: 1 }))
    .then(addPayload({ id: 2, order_canonical: true, whitespace_canonical: true, escape_canonical: true, numeric_canonical: true, bytes_equal_reencoding: true, duplicate_keys: false, has_sig: true, unknown_top_level: false, id_matches_canonical: true, semantically_valid: true, payload_digest: 2 }))
    .then(decodePayload(1)).then(decodePayload(2))
    .expect(P_PAY_STRUCT_01 and s.rejected.contains(1) and s.rejected.contains(2))

  run PropertyWitness_P_PAY_WITNESS_01 = init
    .then(addPayload({ id: 1, order_canonical: true, whitespace_canonical: true, escape_canonical: true, numeric_canonical: true, bytes_equal_reencoding: true, duplicate_keys: false, has_sig: false, unknown_top_level: false, id_matches_canonical: true, semantically_valid: true, payload_digest: 1 }))
    .then(addPayload({ id: 2, order_canonical: false, whitespace_canonical: true, escape_canonical: true, numeric_canonical: true, bytes_equal_reencoding: false, duplicate_keys: false, has_sig: false, unknown_top_level: false, id_matches_canonical: true, semantically_valid: true, payload_digest: 2 }))
    .then(setMode("lax")).then(decodePayload(1)).then(decodePayload(2)).then(deliver(1)).then(deliver(2))
    .then(setMode("strict")).then(useAsWitness(1))
    .then(setMode("lax")).then(useAsWitness(2))
    .expect(P_PAY_WITNESS_01 and s.witnessCounted.contains(1) and not(s.witnessCounted.contains(2)) and s.delivered.contains(2))

  run Finding_P_PAY_AGREE_01 = init
    .then(addPayload({ id: 1, order_canonical: false, whitespace_canonical: true, escape_canonical: true, numeric_canonical: true, bytes_equal_reencoding: false, duplicate_keys: false, has_sig: false, unknown_top_level: false, id_matches_canonical: true, semantically_valid: true, payload_digest: 1 }))
    .expect(not(P_PAY_AGREE_01))
}
