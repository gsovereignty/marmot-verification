#!/usr/bin/env python3
"""Read-only checks of byte-level codec vectors derived from the upstream text.

Vectors come from the pinned specification's published examples and fixed test
vectors (foundation/canonical-encoding.md, foundation/application-messages.md,
features/ratchet-tree-reference.md, transports/nostr.md, and
conformance/corpora/slot_derivation_vector.json), not from oracle output.

Legacy implementation-tested byte-vector check; performs no evidence writes.
"""
from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]

ASCII_WS = b"\x09\x0a\x0c\x0d\x20"
TOKEN_PUNCT = set(b"!#$%&'*+-.^_`|~")


def _quic_prefix_encode(value: int) -> bytes:
    """Shortest QUIC variable-length integer prefix (canonical-encoding.md L55-L70)."""
    if value < 0 or value > (1 << 62) - 1:
        raise ValueError("out of QUIC varint range")
    if value < 64:
        return bytes([value])
    if value < 16384:
        return (value | (1 << 14)).to_bytes(2, "big")
    if value < 1073741824:
        return (value | (2 << 30)).to_bytes(4, "big")
    return (value | (3 << 62)).to_bytes(8, "big")


def _quic_prefix_decode(data: bytes):
    """Return (value, prefix_size) or None; rejects non-shortest and truncated prefixes."""
    if not data:
        return None
    size = 1 << (data[0] >> 6)
    if len(data) < size:
        return None
    value = data[0] & 0x3F
    for b in data[1:size]:
        value = (value << 8) | b
    if value > (1 << 62) - 1:
        return None
    min_size = 1 if value < 64 else 2 if value < 16384 else 4 if value < 1073741824 else 8
    if size != min_size:
        return None
    return value, size


def _media_type_canonical(raw: bytes):
    """Marmot media-type canonicalization (canonical-encoding.md L117-L135)."""
    i = raw.find(b";")
    if i != -1:
        raw = raw[:i]
    raw = raw.strip(ASCII_WS)
    raw = bytes((c + 32) if 65 <= c <= 90 else c for c in raw)
    if raw.count(b"/") != 1:
        return None
    t, sub = raw.split(b"/")
    if not t or not sub or len(t) > 64 or len(sub) > 64 or len(t) + 1 + len(sub) > 128:
        return None
    for c in t + sub:
        if not ((48 <= c <= 57) or (97 <= c <= 122) or c in TOKEN_PUNCT):
            return None
    if raw == b"image/jpg":
        return b"image/jpeg"
    return raw


def _calc_padded_len(n: int) -> int:
    """NIP-44 calc_padded_len without the 65,535-byte cap (ratchet-tree-reference.md L149-L151)."""
    if n <= 32:
        return 32
    next_power = 1 << (n - 1).bit_length()
    chunk = 32 if next_power <= 256 else next_power // 8
    return ((n + chunk - 1) // chunk) * chunk


def main():
    errors = []
    checks = 0

    def expect(cond, msg):
        nonlocal checks
        checks += 1
        if not cond:
            errors.append(msg)

    # 1. Published suite-slot derivation vector (key-packages.md; conformance/corpora/slot_derivation_vector.json)
    vec_path = HERE / "corpora" / "slot_derivation_vector.json"
    vec = json.loads(vec_path.read_text(encoding="utf-8"))
    prefix = vec["inputs"]["prefix_ascii"].encode("ascii")
    d_primary = bytes.fromhex(vec["inputs"]["d_primary_hex"])
    cs = vec["inputs"]["ciphersuite"]
    preimage = prefix + d_primary + cs.to_bytes(2, "big")
    out = hashlib.sha256(preimage).hexdigest()
    expect(len(prefix) == 20, f"prefix length {len(prefix)} != 20")
    expect(len(preimage) == vec["preimage_length"], f"preimage length {len(preimage)} != {vec['preimage_length']}")
    expect(out == vec["expected_output_hex"], f"slot output {out} != published {vec['expected_output_hex']}")
    bad = hashlib.sha256(prefix + d_primary + (0x0021).to_bytes(2, "big")).hexdigest()
    expect(bad != vec["expected_output_hex"], "slot negative control did not change output")

    # 2. QUIC variable-length prefix examples (canonical-encoding.md L69-L78)
    expect(_quic_prefix_encode(0) == bytes.fromhex("00"), "QUIC 0 encoding != 00")
    expect(_quic_prefix_decode(bytes.fromhex("00")) == (0, 1), "QUIC decode 00 failed")
    seven = bytes.fromhex("09026222375a36")
    expect(_quic_prefix_encode(7) + seven == bytes.fromhex("0709026222375a36"), "QUIC seven-byte example mismatch")
    expect(_quic_prefix_decode(bytes.fromhex("0709026222375a36")) == (7, 1), "QUIC decode seven-byte failed")
    expect(_quic_prefix_encode(64) == bytes.fromhex("4040"), "QUIC 64 prefix != 4040")
    expect(_quic_prefix_encode(16383) == bytes.fromhex("7fff"), "QUIC 16383 prefix != 7fff")
    expect(_quic_prefix_encode(16384) == bytes.fromhex("80004000"), "QUIC 16384 prefix != 80004000")
    expect(_quic_prefix_decode(bytes.fromhex("4040")) == (64, 2), "QUIC decode 64 failed")
    expect(_quic_prefix_decode(bytes.fromhex("7fff")) == (16383, 2), "QUIC decode 16383 failed")
    expect(_quic_prefix_decode(bytes.fromhex("80004000")) == (16384, 4), "QUIC decode 16384 failed")
    expect(_quic_prefix_encode((1 << 62) - 1) == bytes.fromhex("ffffffffffffffff"), "QUIC maximum prefix mismatch")
    expect(_quic_prefix_decode(bytes.fromhex("ffffffffffffffff")) == ((1 << 62) - 1, 8), "QUIC decode maximum failed")
    for bad_hex, why in (
        ("4000", "2-byte prefix for 0"),
        ("80000000", "4-byte prefix for 0"),
        ("c000000000000000", "8-byte prefix for 0"),
        ("4001", "2-byte prefix for 1"),
        ("40", "truncated 2-byte prefix"),
        ("8000", "truncated 4-byte prefix"),
        ("c0000000", "truncated 8-byte prefix"),
    ):
        expect(_quic_prefix_decode(bytes.fromhex(bad_hex)) is None, f"noncanonical QUIC prefix accepted: {why}")

    # 3. Media type canonicalization (canonical-encoding.md L119-L131)
    media_ok = (
        (b"image/png; charset=utf-8", b"image/png"),
        (b"\t image/PNG \n", b"image/png"),
        (b"image/jpg", b"image/jpeg"),
        (b"IMAGE/JPG;q=1", b"image/jpeg"),
        (b"text/plain", b"text/plain"),
        (b"a" * 64 + b"/" + b"b" * 63, b"a" * 64 + b"/" + b"b" * 63),
    )
    for raw, expected in media_ok:
        got = _media_type_canonical(raw)
        expect(got == expected, f"media type canonical mismatch for {raw!r}: {got!r} != {expected!r}")
    media_bad = (
        b"", b"image", b"image/", b"/png", b"image//png",
        b"image/png; charset=x",  # control: valid; excluded below
        b"\x0bimage/png\x0b",
        b"image/p\x00ng",
        b"image/p ng",
        b"a" * 65 + b"/b",
        b"a/" + b"b" * 65,
        b"a" * 64 + b"/" + b"b" * 64,
    )
    for raw in media_bad:
        if raw == b"image/png; charset=x":
            continue
        expect(_media_type_canonical(raw) is None, f"invalid media type accepted: {raw!r}")

    # 4. NIP-01 event id vector (foundation/application-messages.md L192-L210)
    nip01_pubkey = "79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798"
    nip01_content = ('{"v":1,"system_type":"group_disbanded","text":"Group disbanded","data":'
                     '{"actor":"79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798"}}')
    nip01_tags = [["system", "group_disbanded"]]
    nip01_expected_preimage = (
        '[0,"79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798",1700000000,1210,'
        '[["system","group_disbanded"]],'
        '"{\\"v\\":1,\\"system_type\\":\\"group_disbanded\\",\\"text\\":\\"Group disbanded\\",'
        '\\"data\\":{\\"actor\\":\\"79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798\\"}}"]'
    )
    preimage_value = [0, nip01_pubkey, 1700000000, 1210, nip01_tags, nip01_content]
    nip01_preimage = json.dumps(preimage_value, separators=(",", ":"), ensure_ascii=False)
    expect(nip01_preimage == nip01_expected_preimage, "NIP-01 serializer preimage differs from upstream")
    nip01_id = hashlib.sha256(nip01_preimage.encode("utf-8")).hexdigest()
    expect(nip01_id == "126e47076e4d0a75ed260b279c33ed433acd764fc80e2de2e0315a64116d1f52",
           f"NIP-01 id {nip01_id} != published vector")
    mutated = json.dumps([0, nip01_pubkey, 1700000000, 1211, nip01_tags, nip01_content],
                         separators=(",", ":"), ensure_ascii=False)
    expect(hashlib.sha256(mutated.encode("utf-8")).hexdigest() != nip01_id,
           "NIP-01 negative control did not change id")

    # 5. MarmotPqWelcomeV1 fixed framing/derivation vector (transports/nostr.md L513-L526)
    recipient_secp_pk = bytes([0x22]) * 32
    wrap_pk = bytes([0x01]) * 1216
    key_package_ref = bytes([0x33]) * 48
    kem_id = 0x647A
    header = bytes([0x01]) + kem_id.to_bytes(2, "big")
    expect(header == bytes.fromhex("01647a"), "MarmotPqWelcomeV1 header != 01647a")
    wrap_sha = hashlib.sha256(wrap_pk).hexdigest()
    expect(wrap_sha == "5190abd8de618d6e6a84b1b94fb9db5119e3d5e78a3a9aff47f0b6c420809933",
           f"SHA-256(wrap_pk) {wrap_sha} != published vector")
    kpr_sha = hashlib.sha256(key_package_ref).hexdigest()
    expect(kpr_sha == "f8300e97ac14843c50965f2334e0ef11e743565f780386a69b7cff9fa7886888",
           f"SHA-256(key_package_ref) {kpr_sha} != published vector")
    hpke_info = (b"marmot-pq-welcome-v1" + bytes([0x01]) + kem_id.to_bytes(2, "big") + bytes([0x01])
                 + recipient_secp_pk + bytes.fromhex(wrap_sha) + bytes.fromhex(kpr_sha))
    expect(len(hpke_info) == 120, f"hpke_info length {len(hpke_info)} != 120")
    info_sha = hashlib.sha256(hpke_info).hexdigest()
    expect(info_sha == "edef5fd120c5ff5e50c6e39cf576430ddfd522841ebfc3526c0b521db52d9810",
           f"SHA-256(hpke_info) {info_sha} != published vector")
    mls_welcome = bytes.fromhex("00010003abcd")
    payload = bytes([len(mls_welcome)]) + mls_welcome + bytes([0x00])
    expect(payload == bytes.fromhex("0600010003abcd00"),
           f"MarmotPqWelcomePayloadV1 {payload.hex()} != published vector")
    expect(_calc_padded_len(8) == 32, "padded_len(8) != 32")
    for n, expected_n in ((1, 32), (32, 32), (33, 64), (256, 256), (257, 320), (1025, 1280)):
        expect(_calc_padded_len(n) == expected_n, f"padded_len({n}) != {expected_n}")
    plain = len(payload).to_bytes(4, "big") + payload + bytes(_calc_padded_len(len(payload)) - len(payload))
    expect(len(plain) == 36, f"plain length {len(plain)} != 36")
    plain_sha = hashlib.sha256(plain).hexdigest()
    expect(plain_sha == "956a8fbfd5446c460eec3d98e68a07aae1e508fafae411dbd3f1163aeb0d7cbc",
           f"SHA-256(plain) {plain_sha} != published vector")
    expect(len(header) + 1120 + 52 == 1175, "minimum MarmotPqWelcomeV1 length != 1175")
    mutated_wrap_pk = bytes([0x01]) * 1215 + bytes([0x02])
    expect(hashlib.sha256(mutated_wrap_pk).hexdigest() != wrap_sha, "wrap_pk negative control did not change hash")
    mutated_ref = bytes([0x33]) * 47 + bytes([0x34])
    expect(hashlib.sha256(mutated_ref).hexdigest() != kpr_sha, "key_package_ref negative control did not change hash")
    mutated_info = hpke_info[:21] + bytes([0x02]) + hpke_info[22:]  # delivery_kind 0x01 -> 0x02
    expect(hashlib.sha256(mutated_info).hexdigest() != info_sha, "delivery_kind negative control did not change hpke_info")
    mutated_payload = bytes([len(mls_welcome)]) + mls_welcome + bytes([0x01])
    mutated_plain = len(mutated_payload).to_bytes(4, "big") + mutated_payload + bytes(20)
    expect(hashlib.sha256(mutated_plain).hexdigest() != plain_sha, "payload negative control did not change plain")

    print(json.dumps({"ok": not errors, "result": "passed" if not errors else "failed",
                      "checks": checks, "errors": errors}, sort_keys=True))
    return 0 if not errors else 1


if __name__ == "__main__":
    raise SystemExit(main())
