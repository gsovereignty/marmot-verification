#!/usr/bin/env python3
"""Generated obligation cases for every `tested` normative obligation.

Each case cites its obligation_id from spec/obligations.yaml and carries a
structured input plus the expected outcome read independently from the cited
upstream clause. The reference oracle evaluates the rule from the input; the
corpus generator requires the oracle outcome to equal the expected outcome.
"""
from __future__ import annotations

import json


def C(rule, expected, **inp):
    return (rule, inp, expected)


def _hex(text):
    return text.encode("utf-8").hex()


def _tag_ratchet_tree():
    return ["ratchet_tree", "1", "aa" * 32, "64", "0",
            "blossom-v1 https://blossom.example.com/x"]


def _kp_valid_tags(extra=None):
    tags = [
        ["d", "11" * 32],
        ["mls_protocol_version", "1.0"],
        ["i", "22" * 32],
        ["mls_ciphersuite", "0x0001"],
        ["mls_extensions", "0x000a"],
        ["mls_proposals", "0x000a"],
        ["app_components", "0x8009"],
    ]
    if extra:
        tags = tags + list(extra)
    return tags


OBLIGATION_CASES = {
    # ---- app-components/README.md ----
    "app-components/README.md#component-ids@L70-L71/1": [
        C("component_format_constant", "accept", treat_format_constant_as_major=False, replace_component_id_rule=False),
        C("component_format_constant", "reject", treat_format_constant_as_major=True, replace_component_id_rule=True),
    ],
    "app-components/README.md#common-rules@L249-L251/6": [
        C("canonical_bytes", "accept", raw_hex="0001", reencoded_hex="0001"),
        C("canonical_bytes", "reject", raw_hex="0000", reencoded_hex="00"),
    ],
    "app-components/README.md#which-rules-apply@L343-L343/3": [
        C("component_dictionary", "reject", location="leaf", component_id="0x0002", data_hex="01ff", originator=True),
        C("component_dictionary", "accept", location="leaf", component_id="0x0002", data_hex="0480018002", originator=True),
    ],
    "app-components/README.md#which-rules-apply@L344-L344/4": [
        C("component_dictionary", "reject", location="leaf", component_id="0x0002", data_hex="01ff", originator=False, infers_support=True),
        C("component_dictionary", "accept", location="leaf", component_id="0x0002", data_hex="01ff", originator=False, infers_support=False),
    ],
    "app-components/README.md#which-rules-apply@L344-L346/5": [
        C("component_dictionary", "reject", location="group_context", component_id="0x800a", data_hex="00", originator=True),
        C("component_dictionary", "accept", location="group_context", component_id="0x8001", data_hex="0000", originator=True),
    ],
    "app-components/README.md#which-rules-apply@L344-L346/5.2": [
        C("component_dictionary", "reject", location="group_context", component_id="0x0003", data_hex="00", originator=True),
        C("component_dictionary", "accept", location="group_context", component_id="0x0003", data_hex="00", originator=False),
    ],
    "app-components/README.md#conformance-cases@L396-L396/1": [
        C("component_dictionary", "last_resort", location="keypackage", component_id="0x0004", data_hex=""),
        C("component_dictionary", "reject", location="keypackage", component_id="0x0004", data_hex="00"),
    ],
    "app-components/README.md#conformance-cases@L398-L398/2": [
        C("component_dictionary", "reject", location="group_context", component_id="0x0002", data_hex="01ff"),
        C("component_dictionary", "accept", location="leaf", component_id="0x0002", data_hex="01ff"),
    ],
    "app-components/README.md#conformance-cases@L402-L402/4": [
        C("component_dictionary", "reject", location="group_context", component_id="0x800e", data_hex="00ff80", device_group=True, update=True),
        C("component_dictionary", "accept", location="group_context", component_id="0x800e", data_hex="00ff80", device_group=False, update=True),
    ],
    "app-components/README.md#conformance-cases@L403-L403/5": [
        C("component_duplicate_ids", "reject", ids=["0x0a0a", "0x0a0a"]),
        C("component_required_ids", "reject", required_ids=["0x8000"], supported_requirements=["0x8001"]),
    ],
    "app-components/README.md#conformance-cases@L404-L405/6": [
        C("component_dictionary", "reject", location="group_context", component_id="0x8001", data_hex=""),
        C("component_dictionary", "reject", location="group_context", component_id="app_ephemeral", data_hex=""),
        C("component_dictionary", "reject", location="group_context", component_id="0x0002", data_hex=""),
    ],
    # ---- account-identity-proof-v2 ----
    "app-components/account-identity-proof-v2.md#signing-event@L62-L65/1": [
        C("identity_key_length", "accept", suite="0x0001", hex_len=64, hardcoded_32_bytes=False),
        C("identity_key_length", "accept", suite="0x0020", hex_len=2624, hardcoded_32_bytes=False),
        C("identity_key_length", "reject", suite="0x0020", hex_len=64, hardcoded_32_bytes=False),
        C("identity_key_length", "reject", suite="0x0001", hex_len=64, hardcoded_32_bytes=True),
    ],
    "app-components/account-identity-proof-v2.md#signing-event@L68-L69/2": [
        C("identity_scheme_valid", "accept", suite="0x0001", scheme="0x0807"),
        C("identity_scheme_valid", "accept", suite="0x0020", scheme="0x0904"),
        C("identity_scheme_valid", "reject", suite="0x0020", scheme="0x0807"),
    ],
    "app-components/account-identity-proof-v2.md#signing-event@L71-L71/3": [
        C("identity_proof_tags", "accept", tags=[
            ["d", "marmot.account-identity-proof.v2"], ["component", "0x8009"],
            ["ciphersuite", "0x0001"], ["signature_scheme", "0x0807"],
            ["mls_signature_key", "11" * 32]]),
        C("identity_proof_tags", "reject", tags=[
            ["component", "0x8009"], ["d", "marmot.account-identity-proof.v2"],
            ["ciphersuite", "0x0001"], ["signature_scheme", "0x0807"],
            ["mls_signature_key", "11" * 32]]),
    ],
    "app-components/account-identity-proof-v2.md#signing-event@L72-L73/4": [
        C("identity_published", "reject", published=True),
        C("identity_published", "accept", published=False),
    ],
    # ---- agent-text-stream-quic-v1 ----
    "app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L25-L25/3": [
        C("kind1200_send", "reject", sends_kind1200_or_preview=True),
        C("kind1200_send", "accept", sends_kind1200_or_preview=False),
    ],
    "app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L25-L26/4": [
        C("kind9_stream_tags", "reject", tags=[["stream", "x"]]),
        C("kind9_stream_tags", "accept", tags=[["phase", "commentary"]]),
    ],
    # ---- group-avatar-url-v1 ----
    "app-components/group-avatar-url-v1.md#validation@L54-L54/1": [
        C("avatar_url", "reject", url="http://example.org/a"),
        C("avatar_url", "accept", url="https://example.org/a"),
    ],
    "app-components/group-avatar-url-v1.md#validation@L68-L68/7": [
        C("avatar_url", "reject", url="https://example.org/a#frag"),
        C("avatar_url", "reject", url="https://user@example.org/a"),
        C("avatar_url", "accept", url="https://example.org/a"),
    ],
    "app-components/group-avatar-url-v1.md#validation@L71-L72/3": [
        C("avatar_url", "reject", url="https://EXAMPLE.org/a", serializer_output="https://example.org/a"),
        C("avatar_url", "accept", url="https://example.org/a", serializer_output="https://example.org/a"),
    ],
    # ---- group-blossom-image-v1 ----
    "app-components/group-blossom-image-v1.md#validation@L116-L117/1": [
        C("blossom_media_type", "accept", hex=_hex("image/png")),
        C("blossom_media_type", "reject", hex=_hex("image/PNG")),
        C("blossom_media_type", "reject", hex=_hex("")),
        C("blossom_media_type", "reject", hex=_hex("a" * 129)),
    ],
    # ---- group-encrypted-media-v2 ----
    "app-components/group-encrypted-media-v2.md#state@L37-L37/1": [
        C("media_format", "accept", media_format="encrypted-media-v2", component_id="0x800b"),
        C("media_format", "reject", media_format="encrypted-media-v1", component_id="0x800b"),
    ],
    "app-components/group-encrypted-media-v2.md#state@L47-L48/3": [
        C("endpoint_order", "accept", before=["b", "a"], after=["b", "a"]),
        C("endpoint_order", "reject", before=["b", "a"], after=["a", "b"]),
    ],
    "app-components/group-encrypted-media-v2.md#validation@L82-L82/3": [
        C("endpoint_url", "accept", url="https://example.org/path", serializer_output="https://example.org/path"),
        C("endpoint_url", "reject", url="https://example.org/path?q=1"),
        C("endpoint_url", "reject", url="https://example.org/path#frag"),
        C("endpoint_url", "reject", url="https://user@example.org/path"),
        C("endpoint_url", "reject", url="https:///path"),
    ],
    "app-components/group-encrypted-media-v2.md#validation@L88-L90/1": [
        C("canonical_bytes", "reject", raw_hex="0102", reencoded_hex="0103"),
        C("canonical_bytes", "accept", raw_hex="0102", reencoded_hex="0102"),
    ],
    "app-components/group-encrypted-media-v2.md#validation@L88-L90/1.2": [
        C("no_repair", "accept", action="reject"),
        C("no_repair", "reject", action="trim"),
        C("no_repair", "reject", action="casefold"),
        C("no_repair", "reject", action="normalize"),
    ],
    "app-components/group-encrypted-media-v2.md#validation@L90-L92/4": [
        C("list_order", "accept", before=["a", "b"], after=["a", "b"]),
        C("list_order", "reject", before=["a", "b"], after=["b", "a"]),
        C("canonical_bytes", "reject", raw_hex="0102", reencoded_hex="00"),
    ],
    "app-components/group-encrypted-media-v2.md#migration@L118-L119/1": [
        C("component_8008", "accept", reinterpret_as_v2=False),
        C("component_8008", "reject", reinterpret_as_v2=True),
    ],
    # ---- group-lifecycle-v1 ----
    "app-components/group-lifecycle-v1.md#state@L22-L23/1": [
        C("lifecycle_state", "accept", hex="00"),
        C("lifecycle_state", "accept", hex="01"),
        C("lifecycle_state", "reject", hex="02"),
        C("lifecycle_state", "reject", hex="0000"),
    ],
    # ---- group-profile-v1 ----
    "app-components/group-profile-v1.md#state@L23-L24/1": [
        C("preserve_exact", "accept", left_hex=_hex("Caf\u00e9"), right_hex=_hex("Caf\u00e9")),
        C("text_compare", "reject", exact_equal=False, normalized_equal=True, compares_normalized=True),
        C("preserve_exact", "reject", left_hex=_hex("Cafe\u0301"), right_hex=_hex("Cafe\u0301"), normalized=True),
    ],
    # ---- message-retention-v1 ----
    "app-components/message-retention-v1.md#state@L43-L44/1": [
        C("json_exact_sum", "include", created_at=100, secs=50, mode="checked"),
        C("json_exact_sum", "omit", created_at=18446744073709551615, secs=1, mode="checked"),
        C("json_exact_sum", "reject", created_at=100, secs=50, mode="wrap"),
        C("json_exact_sum", "reject", created_at=100, secs=50, mode="inexact"),
    ],
    # ---- features/agents-in-chats.md ----
    "features/agents-in-chats.md#common-rules@L95-L95/5": [
        C("json_number", "reject", literal="01"),
        C("json_number", "accept", literal="1"),
        C("json_number", "reject", literal="+1"),
        C("json_number", "reject", literal="1.0"),
        C("json_number", "reject", literal="1e3"),
    ],
    "features/agents-in-chats.md#common-rules@L96-L97/1": [
        C("json_duplicate", "reject", raw_json='{"a":1,"a":2}'),
        C("json_duplicate", "accept", raw_json='{"a":1}'),
    ],
    "features/agents-in-chats.md#common-rules@L96-L97/1.2": [
        C("json_duplicate", "reject", raw_json='{"x":{"a":1,"a":2}}'),
    ],
    "features/agents-in-chats.md#tags@L132-L133/1": [
        C("agents_1201_e", "reject", tags=[["e", "aa"]]),
        C("agents_1201_e", "accept", tags=[["E", "aa"], ["e", "aa"]]),
    ],
    "features/agents-in-chats.md#item-types-and-their-fields@L182-L182/1": [
        C("json_null", "reject", role="sender", null_present=True),
        C("json_null", "accept", role="sender", null_present=False),
    ],
    "features/agents-in-chats.md#item-types-and-their-fields@L182-L184/2": [
        C("json_null", "treat_as_absent", role="reader_single", null_present=True),
        C("json_null", "reject", role="reader_list", null_present=True),
    ],
    "features/agents-in-chats.md#the-session-item@L383-L384/3": [
        C("agents_session_name", "nameable", request="set"),
        C("agents_session_name", "nameable", request="own"),
        C("agents_session_name", "nameable", request="new_session"),
        C("agents_session_name", "reject", request="other"),
    ],
    "features/agents-in-chats.md#the-size-limit@L628-L628/1": [
        C("agents_size_limit", "accept", size_bytes=65536, role="sender"),
        C("agents_size_limit", "reject", size_bytes=65537, role="sender"),
        C("agents_size_limit", "accept", size_bytes=70000, role="receiver"),
    ],
    # ---- features/encrypted-media.md ----
    "features/encrypted-media.md#current-version@L25-L25/1": [
        C("media_reference", "accept", version="v2", context="new"),
        C("media_reference", "reject", version="v1", context="new"),
    ],
    "features/encrypted-media.md#current-version@L25-L27/2": [
        C("media_reference", "accept", version="v1", context="receiver", supports_v1=True),
        C("media_reference", "reject", version="v1", context="receiver", supports_v1=False),
        C("media_reference", "reject", version="v3", context="receiver", supports_v1=True),
    ],
    "features/encrypted-media.md#message-shape@L50-L50/2": [
        C("blurhash", "reject", has_blurhash=True),
        C("blurhash", "accept", has_blurhash=False),
    ],
    "features/encrypted-media.md#media-type-canonicalization@L82-L83/1": [
        C("media_type", "accept", raw_hex=_hex(" Text/HTML ; charset=x"), expect_canonical_hex=_hex("text/html")),
        C("media_type", "accept", raw_hex=_hex("image/jpg"), expect_canonical_hex=_hex("image/jpeg")),
    ],
    "features/encrypted-media.md#media-type-canonicalization@L84-L85/3": [
        C("media_type", "reject", raw_hex=_hex("image/JPG"), stored_hex=_hex("image/JPG")),
        C("media_type", "accept", raw_hex=_hex("image/png"), stored_hex=_hex("image/png")),
    ],
    "features/encrypted-media.md#media-type-canonicalization@L85-L87/2": [
        C("media_type", "reject", raw_hex=_hex("text/plain "), stored_hex=_hex("text/plain ")),
        C("media_type", "accept", raw_hex=_hex("text/plain"), stored_hex=_hex("text/plain")),
    ],
    "features/encrypted-media.md#filename-profile@L91-L91/1": [
        C("text_field", "accept", hex=_hex("a.txt"), min=1, max=255, forbid_nul=True, utf8=True),
        C("text_field", "reject", hex=_hex(""), min=1, max=255, forbid_nul=True, utf8=True),
        C("text_field", "reject", hex=_hex("a" * 256), min=1, max=255, forbid_nul=True, utf8=True),
        C("text_field", "reject", hex=_hex("a\x00b"), min=1, max=255, forbid_nul=True, utf8=True),
        C("text_field", "reject", hex="ff", min=1, max=255, forbid_nul=True, utf8=True),
    ],
    "features/encrypted-media.md#filename-profile@L92-L92/2": [
        C("preserve_exact", "accept", left_hex=_hex("Photo.PNG"), right_hex=_hex("Photo.PNG")),
        C("preserve_exact", "reject", left_hex=_hex("Photo.PNG"), right_hex=_hex("photo.png"), case_folded=True),
        C("preserve_exact", "reject", left_hex=_hex("e\u0301"), right_hex=_hex("\u00e9"), normalized=True),
    ],
    "features/encrypted-media.md#migration@L193-L194/1": [
        C("media_reference", "reject", version="v1", context="new"),
        C("media_reference", "accept", version="v2", context="new"),
    ],
    # ---- foundation/application-messages.md ----
    "foundation/application-messages.md#shape@L37-L39/1": [
        C("nip01_id", "accept",
          pubkey="79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798",
          created_at=1700000000, kind=1210,
          tags=[["system", "group_disbanded"]],
          content='{"v":1,"system_type":"group_disbanded","text":"Group disbanded","data":{"actor":"79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798"}}',
          id="126e47076e4d0a75ed260b279c33ed433acd764fc80e2de2e0315a64116d1f52"),
    ],
    "foundation/application-messages.md#shape@L37-L39/1.2": [
        C("nip01_id", "reject",
          pubkey="79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798",
          created_at=1700000000, kind=1210,
          tags=[["system", "group_disbanded"]],
          content='{"v":1,"system_type":"group_disbanded","text":"Group disbanded","data":{"actor":"79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798"}}',
          id="0000000000000000000000000000000000000000000000000000000000000000"),
    ],
    "foundation/application-messages.md#shape@L45-L46/2": [
        C("payload_sig", "reject", has_sig=True),
        C("payload_sig", "accept", has_sig=False),
    ],
    "foundation/application-messages.md#receiver-authentication@L70-L72/1": [
        C("pubkey_auth", "accept", pubkey_hex="11" * 32, sender_hex="11" * 32, authenticated=True),
        C("pubkey_auth", "reject", pubkey_hex="11" * 32, sender_hex="11" * 32, authenticated=False),
        C("pubkey_auth", "reject", pubkey_hex="AA" * 32, sender_hex="AA" * 32, authenticated=True),
        C("pubkey_auth", "reject", pubkey_hex="11" * 32, sender_hex="22" * 32, authenticated=True),
    ],
    "foundation/application-messages.md#group-system-events-kind-1210@L212-L212/6": [
        C("system_tag", "present", tags=[["system", "group_disbanded"]]),
        C("system_tag", "missing", tags=[]),
    ],
    # ---- foundation/authorization-proofs.md ----
    "foundation/authorization-proofs.md#authorization-proofs@L8-L8/1": [
        C("proof_published", "reject", published=True),
        C("proof_published", "accept", published=False),
    ],
    "foundation/authorization-proofs.md#common-proof-envelope@L34-L35/1": [
        C("proof_created_at", "reject", created_at=0),
        C("proof_created_at", "accept", created_at=1),
        C("proof_created_at", "accept", created_at=9007199254740991),
        C("proof_created_at", "reject", created_at=9007199254740992),
    ],
    "foundation/authorization-proofs.md#proof-class-event@L49-L49/2": [
        C("authority_kinds", "reject", class_a="grant", class_b="revoke", kind_a=1, kind_b=1),
        C("authority_kinds", "accept", class_a="grant", class_b="revoke", kind_a=1, kind_b=2),
    ],
    "foundation/authorization-proofs.md#proof-class-event@L49-L50/3": [
        C("authority_kinds", "reject", class_a="invite", class_b="remove", kind_a=443, kind_b=443),
        C("authority_kinds", "accept", class_a="invite", class_b="remove", kind_a=443, kind_b=444),
    ],
    "foundation/authorization-proofs.md#proof-class-event@L53-L54/4": [
        C("signed_field_match", "accept", matches=True),
        C("signed_field_match", "reject", matches=False),
    ],
    "foundation/authorization-proofs.md#versioning@L115-L115/2": [
        C("newer_proof_fallback", "reject", reinterprets_old_bytes=True),
        C("newer_proof_fallback", "accept", reinterprets_old_bytes=False),
    ],
    # ---- foundation/canonical-encoding.md ----
    "foundation/canonical-encoding.md#canonical-encoding@L5-L5/1": [
        C("canonical_bytes", "accept", raw_hex="0001", reencoded_hex="0001"),
        C("canonical_bytes", "reject", raw_hex="0001", reencoded_hex="0002"),
    ],
    "foundation/canonical-encoding.md#marmot-binary-profile@L36-L36/2": [
        C("decode_bounds", "accept", decoded_len=10, min=1, max=10),
        C("decode_bounds", "reject", decoded_len=11, min=1, max=10),
        C("decode_bounds", "reject", decoded_len=0, min=1, max=10),
    ],
    "foundation/canonical-encoding.md#marmot-binary-profile@L37-L37/3": [
        C("consume_exact", "accept", total=10, consumed=10),
        C("consume_exact", "reject", total=10, consumed=9),
    ],
    "foundation/canonical-encoding.md#marmot-binary-profile@L40-L41/4": [
        C("vector_items", "accept", body_len=4, item_size=2),
        C("vector_items", "reject", body_len=5, item_size=2),
    ],
    "foundation/canonical-encoding.md#tuple-and-preimage-boundaries@L46-L47/1": [
        C("preimage_boundary", "reject", fields=[{"variable": True, "prefixed": False, "owning_separator": False}]),
        C("preimage_boundary", "accept", fields=[{"variable": True, "prefixed": True, "owning_separator": False}]),
    ],
    "foundation/canonical-encoding.md#tuple-and-preimage-boundaries@L47-L49/2": [
        C("preimage_boundary", "reject", fields=[{"variable": True, "prefixed": False, "owning_separator": False}]),
        C("preimage_boundary", "accept", fields=[{"variable": True, "prefixed": False, "owning_separator": True}]),
    ],
    "foundation/canonical-encoding.md#tuple-and-preimage-boundaries@L51-L51/3": [
        C("preimage_boundary", "reject", fields=[{"variable": True, "prefixed": False}, {"variable": True, "prefixed": False}]),
        C("preimage_boundary", "accept", fields=[{"variable": False, "prefixed": False}, {"variable": False, "prefixed": False}]),
    ],
    "foundation/canonical-encoding.md#quic-length-prefixes@L69-L69/1": [
        C("quic_varint", "accept", bytes_hex="00"),
        C("quic_varint", "accept", bytes_hex="07"),
        C("quic_varint", "accept", bytes_hex="4040"),
        C("quic_varint", "accept", bytes_hex="7fff"),
        C("quic_varint", "accept", bytes_hex="80004000"),
        C("quic_varint", "reject", bytes_hex="4000"),
        C("quic_varint", "reject", bytes_hex="80000000"),
    ],
    "foundation/canonical-encoding.md#quic-length-prefixes@L69-L70/2": [
        C("quic_varint", "reject", bytes_hex="4000"),
        C("quic_varint", "reject", bytes_hex="0000"),
        C("quic_varint", "reject", bytes_hex="80000000"),
        C("quic_varint", "accept", bytes_hex="01"),
    ],
    "foundation/canonical-encoding.md#canonical-decoding@L84-L85/1": [
        C("canonical_bytes", "accept", raw_hex="0001", reencoded_hex="0001"),
        C("canonical_bytes", "reject", raw_hex="0000", reencoded_hex="00"),
    ],
    "foundation/canonical-encoding.md#canonical-decoding@L85-L86/2": [
        C("no_repair", "accept", action="reject"),
        C("no_repair", "reject", action="trim"),
        C("no_repair", "reject", action="casefold"),
        C("no_repair", "reject", action="deduplicate"),
        C("no_repair", "reject", action="reorder"),
    ],
    "foundation/canonical-encoding.md#canonical-decoding@L88-L89/3": [
        C("no_repair", "accept", action="reject"),
        C("no_repair", "reject", action="casefold"),
    ],
    "foundation/canonical-encoding.md#canonical-decoding@L88-L89/3.2": [
        C("canonical_bytes", "reject", raw_hex="01", reencoded_hex="02"),
        C("canonical_bytes", "accept", raw_hex="01", reencoded_hex="01"),
    ],
    "foundation/canonical-encoding.md#text@L110-L111/1": [
        C("text_compare", "accept", exact_equal=True, normalized_equal=True, compares_normalized=False),
        C("text_compare", "reject", exact_equal=False, normalized_equal=True, compares_normalized=True),
        C("preserve_exact", "reject", left_hex=_hex(" a "), right_hex=_hex(" a "), normalized=True),
    ],
    "foundation/canonical-encoding.md#media-type-canonicalization@L126-L127/1": [
        C("media_type", "accept", raw_hex=_hex("text/plain"), expect_canonical_hex=_hex("text/plain")),
        C("media_type", "reject", raw_hex=_hex("/plain")),
        C("media_type", "reject", raw_hex=_hex("text/"),),
        C("media_type", "reject", raw_hex=_hex("a" * 65 + "/plain")),
        C("media_type", "reject", raw_hex=_hex("a/b/c")),
        C("media_type", "reject", raw_hex=_hex("a" * 64 + "/" + "b" * 64)),
    ],
    "foundation/canonical-encoding.md#media-type-canonicalization@L128-L129/2": [
        C("media_type", "reject", raw_hex=_hex("text/pl@in")),
        C("media_type", "accept", raw_hex=_hex("application/x-foo"), expect_canonical_hex=_hex("application/x-foo")),
        C("media_type", "accept", raw_hex=_hex("application/vnd.x_foo+json"), expect_canonical_hex=_hex("application/vnd.x_foo+json")),
    ],
    "foundation/canonical-encoding.md#media-type-canonicalization@L130-L130/3": [
        C("media_type", "reject", raw_hex=_hex("text")),
        C("media_type", "reject", raw_hex=_hex("text/")),
        C("media_type", "accept", raw_hex=_hex(" text/plain "), expect_canonical_hex=_hex("text/plain")),
        C("media_type", "reject", raw_hex=_hex("\x0btext/plain")),
        C("media_type", "reject", raw_hex="ff2f74657874"),
    ],
    "foundation/canonical-encoding.md#unknown-bytes@L150-L150/1": [
        C("unknown_bytes", "accept", byte_for_byte=True, parsed=False, normalized=False, partially_copied=False, reencoded=False),
        C("unknown_bytes", "reject", byte_for_byte=False, parsed=False, normalized=False, partially_copied=False, reencoded=False),
    ],
    "foundation/canonical-encoding.md#unknown-bytes@L152-L152/2": [
        C("unknown_bytes", "reject", byte_for_byte=True, parsed=True),
        C("unknown_bytes", "reject", byte_for_byte=True, normalized=True),
        C("unknown_bytes", "reject", byte_for_byte=True, partially_copied=True),
        C("unknown_bytes", "reject", byte_for_byte=True, reencoded=True),
    ],
    "foundation/canonical-encoding.md#cryptographic-derivations@L168-L170/4": [
        C("wire_version", "reject", location="wire", is_text=True),
        C("wire_version", "accept", location="wire", is_text=False),
        C("wire_version", "accept", location="derivation_context", is_text=True),
    ],
    # ---- foundation/identity.md ----
    "foundation/identity.md#delivery-addressing-is-separate@L97-L98/1": [
        C("delivery_address", "reject", source="account_id"),
        C("delivery_address", "reject", source="public_key"),
        C("delivery_address", "reject", source="relay_url"),
        C("delivery_address", "accept", source="random"),
    ],
    # ---- foundation/key-packages.md ----
    "foundation/key-packages.md#devices-and-publication-slots@L95-L96/2": [
        C("slot_source", "reject", source="account_key"),
        C("slot_source", "reject", source="device_label"),
        C("slot_source", "accept", source="random_32_bytes"),
    ],
    "foundation/key-packages.md#devices-and-publication-slots@L126-L128/3": [
        C("secondary_slot_capability", "accept", cs="0x0020", advertised_in_primary_capabilities=True),
        C("secondary_slot_capability", "reject", cs="0x0020", advertised_in_primary_capabilities=False),
        C("secondary_slot_capability", "reject", cs="0x0001", advertised_in_primary_capabilities=True),
    ],
    "foundation/key-packages.md#refreshing-a-slot@L144-L145/1": [
        C("lifetime", "accept", seconds=2595600),
        C("lifetime", "should_shorten", seconds=2595601),
        C("lifetime", "accept", seconds=100),
    ],
    # ---- foundation/mls-protocol.md ----
    "foundation/mls-protocol.md#ciphersuite-profile@L17-L19/1": [
        C("mls_suite_support", "required", suite="0x0001"),
        C("mls_suite_support", "unregistered", suite="0x9999"),
    ],
    "foundation/mls-protocol.md#ciphersuite-profile@L20-L22/2": [
        C("mls_suite_support", "recommended", suite="0x0020"),
    ],
    "foundation/mls-protocol.md#ciphersuite-profile@L40-L41/3": [
        C("mls_ref_length", "accept", suite="0x0001", ref_len=32),
        C("mls_ref_length", "reject", suite="0x0001", ref_len=48),
        C("mls_ref_length", "accept", suite="0x0020", ref_len=48),
        C("mls_ref_length", "reject", suite="0x0020", ref_len=32),
    ],
    "foundation/mls-protocol.md#capability-advertisement@L45-L48/1": [
        C("mls_capabilities", "accept", mode="producer", all_supported_listed=True),
        C("mls_capabilities", "reject", mode="producer", all_supported_listed=False),
    ],
    "foundation/mls-protocol.md#capability-advertisement@L51-L54/2": [
        C("mls_capabilities", "accept", mode="receiver", only_enclosing_suite=True, active_suite_present=True),
        C("mls_capabilities", "reject", mode="receiver", only_enclosing_suite=True, active_suite_present=False),
    ],
    "foundation/mls-protocol.md#handshake-wire-format@L76-L77/1": [
        C("mls_handshake_confidential", "accept", keeps_confidential=True, defines_mechanism=True),
        C("mls_handshake_confidential", "reject", keeps_confidential=False, defines_mechanism=True),
    ],
    "foundation/mls-protocol.md#handshake-wire-format@L76-L77/1.2": [
        C("mls_handshake_confidential", "reject", keeps_confidential=True, defines_mechanism=False),
    ],
    "foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L139-L139/10": [
        C("mls_exporter_separation", "reject", reuses_label_context=True),
        C("mls_exporter_separation", "accept", reuses_label_context=False),
    ],
    # ---- foundation/registries.md ----
    "foundation/registries.md#upstream-mls-extension-draft-ids@L78-L79/1": [
        C("registry_carrier", "reject", treated_interchangeable=True),
        C("registry_carrier", "accept", treated_interchangeable=False),
    ],
    "foundation/registries.md#ciphersuites@L87-L87/1": [
        C("mls_ciphersuite_table", "0x0807:32:SHA-256", suite="0x0001"),
    ],
    "foundation/registries.md#ciphersuites@L88-L88/2": [
        C("mls_ciphersuite_table", "0x0904:48:SHA-384", suite="0x0020"),
    ],
    "foundation/registries.md#nostr-event-kinds-used-by-marmot@L204-L205/1": [
        C("retired_kind", "reject", action="send"),
        C("retired_kind", "suppress", action="display"),
        C("retired_kind", "accept", action="receive"),
    ],
    "foundation/registries.md#nostr-event-kinds-used-by-marmot@L220-L220/3": [
        C("kind_not_published", "reject", publishes=True),
        C("kind_not_published", "accept", publishes=False),
    ],
    "foundation/registries.md#nostr-event-kinds-used-by-marmot@L221-L222/4": [
        C("kind_not_published", "reject", produces_new_push_owner_proof_kind450=1),
        C("kind_not_published", "accept", produces_new_push_owner_proof_kind450=0),
    ],
    "foundation/registries.md#nostr-event-kinds-used-by-marmot@L226-L227/5": [
        C("d_tag_exact", "accept", tag_value="marmot.account-identity-proof.v2",
          expected_value="marmot.account-identity-proof.v2", derived_from_component_name=False),
        C("d_tag_exact", "reject", tag_value="marmot.account-identity-proof.v2",
          expected_value="marmot.account-identity-proof.v2", derived_from_component_name=True),
    ],
    "foundation/registries.md#nostr-event-kinds-used-by-marmot@L226-L227/5.2": [
        C("d_tag_exact", "reject", tag_value="account-identity-proof-v2",
          expected_value="marmot.account-identity-proof.v2", derived_from_component_name=False),
    ],
    # ---- protocol-core ----
    "protocol-core/convergence.md#convergence-policy@L160-L160/23": [
        C("policy_version", "reject", inferred_from_software_version=True),
        C("policy_version", "accept", inferred_from_software_version=False),
    ],
    "protocol-core/group-setup.md#behavior@L21-L22/1": [
        C("group_id_private", "reject", published_via_transport=True),
        C("group_id_private", "accept", published_via_transport=False),
    ],
    # ---- transports/nostr.md ----
    "transports/nostr.md#transport-byte-encoding@L41-L42/1": [
        C("nostr_encoding_tag", "reject", role="sender", has_encoding_tag=True),
        C("nostr_encoding_tag", "accept", role="sender", has_encoding_tag=False),
    ],
    "transports/nostr.md#transport-byte-encoding@L42-L43/2": [
        C("nostr_encoding_tag", "ignore_tag", role="receiver", has_encoding_tag=True),
        C("nostr_encoding_tag", "accept", role="receiver", has_encoding_tag=False),
    ],
    "transports/nostr.md#relay-url-profile@L49-L49/1": [
        C("relay_url", "reject", url="wss://" + "a" * 512),
        C("relay_url", "accept", url="wss://relay.example.com"),
    ],
    "transports/nostr.md#relay-url-profile@L50-L50/2": [
        C("relay_url", "reject", url="relay.example.com/path"),
        C("relay_url", "accept", url="wss://relay.example.com/path"),
    ],
    "transports/nostr.md#relay-url-profile@L51-L51/3": [
        C("relay_url", "reject", url="https://relay.example.com"),
        C("relay_url", "accept", url="wss://relay.example.com"),
        C("relay_url", "accept", url="ws://relay.example.com"),
    ],
    "transports/nostr.md#relay-url-profile@L52-L52/4": [
        C("relay_url", "reject", url="wss:///path"),
        C("relay_url", "accept", url="wss://relay.example.com"),
    ],
    "transports/nostr.md#relay-url-profile@L53-L53/5": [
        C("relay_url", "reject", url="wss://user:pass@relay.example.com"),
        C("relay_url", "reject", url="wss://relay.example.com#frag"),
        C("relay_url", "accept", url="wss://relay.example.com"),
    ],
    "transports/nostr.md#relay-url-profile@L55-L55/6": [
        C("relay_url_style", "canonical", url="wss://relay.example.com"),
        C("relay_url_style", "noncanonical", url="ws://relay.example.com"),
        C("relay_url_style", "noncanonical", url="wss://Relay.Example.com"),
        C("relay_url_style", "noncanonical", url="wss://relay.example.com:443"),
        C("relay_url_style", "reject", url="https://relay.example.com"),
    ],
    "transports/nostr.md#event-identity-and-tag-cardinality@L67-L68/3": [
        C("nostr_tags", "reject", kind=30443, role="sender",
          tags=_kp_valid_tags() + [["mls_ciphersuite", "0x0001"]]),
        C("nostr_tags", "reject", kind=445, role="sender",
          tags=[["h", "11" * 32], ["h", "22" * 32]]),
        C("nostr_tags", "reject", kind=444, role="receiver",
          tags=[["e", "11" * 32], ["relays", "wss://relay.example.com"], ["relays", "wss://relay2.example.com"]]),
    ],
    "transports/nostr.md#event-identity-and-tag-cardinality@L74-L74/4": [
        C("nostr_tags", "accept", kind=442, tags=[]),
        C("nostr_tags", "reject", kind=442, tags=[["p", "11" * 32]]),
    ],
    "transports/nostr.md#event-identity-and-tag-cardinality@L86-L86/8": [
        C("nostr_tags", "ignore_client", kind=30443, role="consumer",
          tags=_kp_valid_tags([["client", "a"], ["client", "b"]])),
        C("nostr_tags", "reject", kind=30443, role="sender",
          tags=_kp_valid_tags([["client", "a"], ["client", "b"]])),
        C("nostr_tags", "accept", kind=30443, role="sender", tags=_kp_valid_tags([["client", "whitenoise"]])),
    ],
    "transports/nostr.md#event-identity-and-tag-cardinality@L90-L90/5": [
        C("nostr_tags", "accept", kind=442, tags=[]),
        C("nostr_tags", "reject", kind=442, tags=[["x", "y"]]),
    ],
    "transports/nostr.md#event-identity-and-tag-cardinality@L90-L91/6": [
        C("nostr_tags", "reject", kind=444, role="sender",
          tags=[["e", "11" * 32], ["i", "22" * 32], ["relays", "wss://relay.example.com"]]),
        C("nostr_tags", "reject", kind=444, role="sender", tags=[["relays", "wss://relay.example.com"]]),
        C("nostr_tags", "accept", kind=444, role="sender",
          tags=[["e", "11" * 32], ["relays", "wss://relay.example.com"]]),
        C("nostr_tags", "accept", kind=444, role="sender",
          tags=[["i", "22" * 32], ["relays", "wss://relay.example.com"]]),
    ],
    "transports/nostr.md#group-message-delivery@L104-L105/1": [
        C("nostr_tags", "accept", kind=445, role="receiver", tags=[["h", "11" * 32]]),
        C("nostr_tags", "reject", kind=445, role="receiver", tags=[["h", "AA" * 32]]),
        C("nostr_tags", "reject", kind=445, role="receiver", tags=[]),
        C("nostr_tags", "reject", kind=445, role="receiver", tags=[["h", "11" * 32, "extra"]]),
        C("nostr_tags", "reject", kind=445, role="receiver", tags=[["h", "11" * 32], ["h", "22" * 32]]),
    ],
    "transports/nostr.md#group-message-delivery@L105-L106/2": [
        C("nostr_tags", "accept", kind=445, role="receiver", tags=[["h", "11" * 32], ["expiration", "1700000000"]]),
        C("nostr_tags", "reject", kind=445, role="receiver", tags=[["h", "11" * 32], ["p", "22" * 32]]),
        C("nostr_tags", "reject", kind=445, role="receiver",
          tags=[["h", "11" * 32], ["expiration", "1700000000"], ["expiration", "1700000001"]]),
    ],
    "transports/nostr.md#group-message-delivery@L142-L142/9": [
        C("nostr_content", "reject", kind=445, content_b64="!!!"),
        C("nostr_content", "reject", kind=445, content_b64="AAAA"),
        C("nostr_content", "accept", kind=445, content_b64="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="),
    ],
    "transports/nostr.md#message-expiration@L195-L198/1": [
        C("nostr_expiration", "accept", carries_commit=False, retention_enabled=True, expiry_representable=True, has_expiration=True, expiry_exact=True),
        C("nostr_expiration", "reject", carries_commit=False, retention_enabled=True, expiry_representable=True, has_expiration=True, expiry_exact=False),
        C("nostr_expiration", "recommended", carries_commit=False, retention_enabled=True, expiry_representable=True, has_expiration=False),
    ],
    "transports/nostr.md#message-expiration@L199-L200/2": [
        C("nostr_expiration", "reject", carries_commit=True, has_expiration=True, expiry_exact=True),
        C("nostr_expiration", "accept", carries_commit=True, has_expiration=False),
    ],
    "transports/nostr.md#kind-444-legacy-classical-welcome-rumor@L281-L281/1": [
        C("nostr_tags", "accept", kind=444, role="sender",
          tags=[["e", "11" * 32], ["relays", "wss://relay.example.com"]]),
        C("nostr_content", "accept", kind=444, content_b64="AQID", is_mls_welcome_wire=True),
        C("nostr_content", "reject", kind=444, content_b64="AQID", is_mls_welcome_wire=False),
    ],
    "transports/nostr.md#kind-444-legacy-classical-welcome-rumor@L287-L289/2": [
        C("nostr_tags", "reject", kind=444, role="sender",
          tags=[["e", "11" * 32], ["relays", "wss://relay.example.com", "wss://relay.example.com"]]),
        C("nostr_tags", "reject", kind=444, role="sender",
          tags=[["e", "11" * 32], ["relays", "https://relay.example.com"]]),
        C("nostr_tags", "accept", kind=444, role="sender",
          tags=[["e", "11" * 32], ["relays", "wss://relay.example.com", "wss://relay2.example.com"]]),
    ],
    "transports/nostr.md#kind-444-legacy-classical-welcome-rumor@L291-L292/3": [
        C("nostr_tags", "accept", kind=444, role="sender",
          tags=[["e", "11" * 32], ["relays", "wss://relay.example.com"], _tag_ratchet_tree()]),
        C("nostr_tags", "reject", kind=444, role="sender",
          tags=[["e", "11" * 32], ["relays", "wss://relay.example.com"],
                _tag_ratchet_tree(), _tag_ratchet_tree()]),
        C("nostr_tags", "reject", kind=444, role="sender",
          tags=[["e", "11" * 32], ["relays", "wss://relay.example.com"],
                ["ratchet_tree", "2", "aa" * 32, "64", "0", "blossom-v1 https://blossom.example.com/x"]]),
    ],
    "transports/nostr.md#kind-444-legacy-classical-welcome-rumor@L324-L327/4": [
        C("nostr_wire_size", "accept", carries_0x8014=True, measures_complete_1059=True, includes_padding=True),
        C("nostr_wire_size", "reject", carries_0x8014=True, measures_complete_1059=False, includes_padding=True),
        C("nostr_wire_size", "reject", carries_0x8014=True, measures_complete_1059=True, includes_padding=False),
        C("nostr_wire_size", "accept", carries_0x8014=False, measures_complete_1059=False, includes_padding=False),
    ],
    "transports/nostr.md#kind-444-legacy-classical-welcome-rumor@L329-L329/5": [
        C("nostr_welcome_rumor", "reject", kind=444, has_sig=True),
        C("nostr_welcome_rumor", "accept", kind=444, has_sig=False),
        C("nostr_welcome_rumor", "accept", kind=442, has_sig=False, tags_empty=True),
        C("nostr_welcome_rumor", "reject", kind=442, has_sig=False, tags_empty=False),
    ],
    "transports/nostr.md#kind-444-legacy-classical-welcome-rumor@L348-L351/10": [
        C("nostr_tags", "reject", kind=442, role="receiver", tags=[["p", "11" * 32]]),
        C("nostr_tags", "reject", kind=444, role="receiver",
          tags=[["e", "11" * 32], ["i", "22" * 32], ["relays", "wss://relay.example.com"]]),
        C("nostr_content", "reject", kind=444, content_b64="!!!"),
        C("nostr_content", "reject", kind=442, content_b64="AQID"),
    ],
    "transports/nostr.md#kind-444-legacy-classical-welcome-rumor@L348-L351/10.2": [
        C("nostr_tags", "reject", kind=444, role="receiver",
          tags=[["e", "11" * 32], ["relays", "https://relay.example.com"]]),
        C("nostr_tags", "reject", kind=444, role="receiver", tags=[["e", "11" * 32]]),
        C("nostr_tags", "accept", kind=444, role="receiver",
          tags=[["e", "11" * 32], ["relays", "wss://relay.example.com"]]),
    ],
    "transports/nostr.md#envelope-format-kind-442-and-marmotpqwelcomev1@L388-L389/1": [
        C("nostr_created_at", "accept", kind=1059, randomized=True, exact_send_time=False),
        C("nostr_created_at", "reject", kind=1059, randomized=False, exact_send_time=False),
        C("nostr_created_at", "accept", kind=13, randomized=True, exact_send_time=False),
        C("nostr_created_at", "accept", kind=442, randomized=True, exact_send_time=False),
    ],
    "transports/nostr.md#envelope-format-kind-442-and-marmotpqwelcomev1@L388-L389/1.2": [
        C("nostr_created_at", "reject", kind=442, randomized=True, exact_send_time=True),
        C("nostr_created_at", "accept", kind=442, randomized=True, exact_send_time=False),
    ],
    "transports/nostr.md#envelope-format-kind-442-and-marmotpqwelcomev1@L390-L390/2": [
        C("nostr_tags", "accept", kind=1059, role="receiver", tags=[["p", "11" * 32]]),
        C("nostr_tags", "reject", kind=1059, role="receiver", tags=[["p", "11" * 32], ["p", "22" * 32]]),
        C("nostr_tags", "reject", kind=1059, role="receiver", tags=[["p", "11" * 32], ["x", "y"]]),
        C("nostr_tags", "reject", kind=1059, role="receiver", tags=[["p", "AA" * 32]]),
    ],
    "transports/nostr.md#envelope-format-kind-442-and-marmotpqwelcomev1@L401-L404/3": [
        C("nostr_pq_welcome", "accept", bytes_hex="01" + "647a" + "11" * 1120 + "22" * 52),
        C("nostr_pq_welcome", "reject", bytes_hex="02" + "647a" + "11" * 1120 + "22" * 52),
        C("nostr_pq_welcome", "reject", bytes_hex="01" + "647b" + "11" * 1120 + "22" * 52),
        C("nostr_pq_welcome", "reject", bytes_hex="01" + "647a" + "11" * 1120 + "22" * 51),
    ],
    "transports/nostr.md#envelope-format-kind-442-and-marmotpqwelcomev1@L419-L425/4": [
        C("nostr_ratchet_ref", "accept", version=1, blob_sha256_hex="aa" * 32, blob_size=64,
          available_until=0, locators=[{"kind": "blossom-v1", "value": "https://blossom.example.com/x", "supported": True, "fallback_form": True}]),
        C("nostr_ratchet_ref", "reject", version=2, blob_sha256_hex="aa" * 32, blob_size=64,
          available_until=0, locators=[{"kind": "blossom-v1", "value": "https://blossom.example.com/x"}]),
        C("nostr_ratchet_ref", "reject", version=1, blob_sha256_hex="aa" * 32, blob_size=63,
          available_until=0, locators=[{"kind": "blossom-v1", "value": "https://blossom.example.com/x"}]),
        C("nostr_ratchet_ref", "reject", version=1, blob_sha256_hex="aa" * 32, blob_size=1 << 32,
          available_until=0, locators=[{"kind": "blossom-v1", "value": "https://blossom.example.com/x"}]),
        C("nostr_ratchet_ref", "reject", version=1, blob_sha256_hex="AA" * 32, blob_size=64,
          available_until=0, locators=[{"kind": "blossom-v1", "value": "https://blossom.example.com/x"}]),
        C("nostr_ratchet_ref", "reject", version=1, blob_sha256_hex="aa" * 32, blob_size=64,
          available_until=0, locators=[{"kind": "blossom-v1", "value": "u"}] * 5),
    ],
    "transports/nostr.md#envelope-format-kind-442-and-marmotpqwelcomev1@L427-L434/5": [
        C("nostr_mpw_payload", "accept", mls_welcome_len=1, has_ratchet_tree=0, single_entry=True),
        C("nostr_mpw_payload", "accept", mls_welcome_len=100, has_ratchet_tree=1, single_entry=True),
        C("nostr_mpw_payload", "reject", mls_welcome_len=0, has_ratchet_tree=0, single_entry=True),
        C("nostr_mpw_payload", "reject", mls_welcome_len=1, has_ratchet_tree=2, single_entry=True),
        C("nostr_mpw_payload", "reject", mls_welcome_len=1, has_ratchet_tree=0, single_entry=False),
    ],
    "transports/nostr.md#envelope-format-kind-442-and-marmotpqwelcomev1@L502-L506/6": [
        C("nostr_ratchet_ref", "accept", version=1, blob_sha256_hex="aa" * 32, blob_size=64,
          available_until=0, locators=[{"kind": "future-kind", "value": "x", "supported": False}]),
        C("nostr_ratchet_ref", "accept", version=1, blob_sha256_hex="aa" * 32, blob_size=64,
          available_until=0, locators=[{"kind": "blossom-v1", "value": "not-a-url", "supported": True, "fallback_form": False}]),
        C("nostr_ratchet_ref", "reject", version=1, blob_sha256_hex="aa" * 30, blob_size=64,
          available_until=0, locators=[{"kind": "blossom-v1", "value": "https://blossom.example.com/x"}]),
        C("nostr_ratchet_ref", "reject", version=1, blob_sha256_hex="aa" * 32, blob_size=64,
          available_until=0, locators=[{"kind": "Blossom", "value": "https://blossom.example.com/x"}]),
    ],
    "transports/nostr.md#pairing-delivery@L634-L634/1": [
        C("nostr_pairing_rumor", "reject", has_sig=True, signer_own=True, pubkey_own=True),
        C("nostr_pairing_rumor", "accept", has_sig=False, signer_own=True, pubkey_own=True),
        C("nostr_pairing_rumor", "drop", has_sig=False, signer_own=False, pubkey_own=True),
    ],
    "transports/nostr.md#nip-44-and-event-size@L647-L650/1": [
        C("nip44_extended", "accept", plaintext_len=70000, mode="full"),
        C("nip44_extended", "reject", plaintext_len=70000, mode="short"),
        C("nip44_extended", "accept", plaintext_len=100, mode="full"),
    ],
    "transports/nostr.md#keypackage-publication@L688-L688/2": [
        C("nostr_tags", "reject", kind=30443, role="sender",
          tags=_kp_valid_tags() + [["mls_ciphersuite", "0x0020"]]),
        C("nostr_tags", "accept", kind=30443, role="sender",
          tags=_kp_valid_tags() + [["mls_ciphersuite", "0x0020"]] if False else
          [["d", "11" * 32], ["mls_protocol_version", "1.0"], ["i", "22" * 32],
           ["mls_ciphersuite", "0x0001", "0x0020"], ["mls_extensions", "0x000a"],
           ["mls_proposals", "0x000a"], ["app_components", "0x8009"]]),
    ],
    "transports/nostr.md#keypackage-publication@L693-L693/3": [
        C("nostr_tags", "reject", kind=30443, role="sender",
          tags=[["d", "11" * 32], ["mls_protocol_version", "1.0"], ["i", "22" * 32],
                ["mls_ciphersuite", "0x0001"], ["mls_extensions", "0x000a"],
                ["mls_proposals", "0x000a"], ["app_components"]]),
        C("nostr_tags", "reject", kind=30443, role="sender",
          tags=[["d", "11" * 32], ["mls_protocol_version", "1.0"], ["i", "22" * 32],
                ["mls_ciphersuite", "0x0001", "0x0001"], ["mls_extensions", "0x000a"],
                ["mls_proposals", "0x000a"], ["app_components", "0x8009"]]),
    ],
    "transports/nostr.md#keypackage-publication@L693-L693/3.2": [
        C("nostr_tags", "reject", kind=30443, role="sender",
          tags=[["d", "11" * 32], ["mls_protocol_version", "1.0"], ["i", "22" * 32],
                ["mls_ciphersuite", "0x0001"], ["mls_extensions", "0x000a", "0x000a"],
                ["mls_proposals", "0x000a"], ["app_components", "0x8009"]]),
        C("nostr_tags", "accept", kind=30443, role="sender", tags=_kp_valid_tags()),
    ],
    "transports/nostr.md#keypackage-publication@L695-L697/4": [
        C("nostr_tags", "reject", kind=30443, role="consumer",
          tags=_kp_valid_tags() + [["mls_proposals", "0x000a"]]),
    ],
    "transports/nostr.md#keypackage-publication@L695-L697/4.2": [
        C("nostr_tags", "reject", kind=30443, role="consumer",
          tags=_kp_valid_tags() + [["app_components", "0x8009"]]),
    ],
    "transports/nostr.md#keypackage-publication@L699-L700/5": [
        C("nostr_tags", "accept", kind=30443, role="sender",
          tags=_kp_valid_tags([["client", "whitenoise"]])),
        C("nostr_tags", "reject", kind=30443, role="sender",
          tags=_kp_valid_tags([["client", "whitenoise", "hint"]])),
        C("nostr_tags", "reject", kind=30443, role="sender",
          tags=_kp_valid_tags([["client", ""]])),
    ],
    "transports/nostr.md#keypackage-publication@L709-L710/7": [
        C("nostr_tags", "reject", kind=30443, role="receiver",
          tags=_kp_valid_tags([["device_label", "phone"]])),
        C("nostr_device_metadata", "reject", extra_device_tag_or_content=True),
        C("nostr_device_metadata", "accept", extra_device_tag_or_content=False),
    ],
    "transports/nostr.md#keypackage-publication@L715-L716/8": [
        C("nostr_ref_tag", "accept", suite="0x0020", i_hex="aa" * 48, ref_hex="aa" * 48),
        C("nostr_ref_tag", "reject", suite="0x0001", i_hex="aa" * 48, ref_hex="aa" * 48),
        C("nostr_ref_tag", "reject", suite="0x0020", i_hex="AA" * 48, ref_hex="AA" * 48),
        C("nostr_ref_tag", "reject", suite="0x0020", i_hex="aa" * 48, ref_hex="bb" * 48),
    ],
    "transports/nostr.md#keypackage-publication@L715-L716/8.2": [
        C("nostr_ref_tag", "accept", suite="0x0001", i_hex="aa" * 32, ref_hex="aa" * 32),
        C("nostr_ref_tag", "accept", suite="0x0020", i_hex="aa" * 48, ref_hex="aa" * 48),
    ],
    "transports/nostr.md#keypackage-publication@L718-L719/9": [
        C("nostr_app_components", "accept", app_components=["0x8001", "0x8009"], v3_capable=False),
        C("nostr_app_components", "reject", app_components=["0x8001"], v3_capable=False),
        C("nostr_app_components", "reject", app_components=["0x8009"], v3_capable=True),
        C("nostr_app_components", "accept", app_components=["0x8009", "0x8011"], v3_capable=True),
    ],
    "transports/nostr.md#keypackage-publication@L730-L731/11": [
        C("nostr_r_marker", "included", marker="write"),
        C("nostr_r_marker", "included", marker=""),
        C("nostr_r_marker", "excluded", marker="read"),
    ],
    "transports/nostr.md#keypackage-publication@L748-L750/14": [
        C("slot_source", "reject", source="account_key"),
        C("slot_source", "reject", source="keypackage_ref"),
        C("slot_source", "accept", source="random_32_bytes"),
        C("slot_source", "reject", source="other_device_copy"),
    ],
    "transports/nostr.md#validation-before-peeling@L981-L981/6": [
        C("nostr_validation", "reject", claims="hex", decodes=False),
        C("nostr_validation", "accept", claims="hex", decodes=True),
        C("nostr_validation", "reject", claims="base64", decodes=False),
    ],
    "transports/nostr.md#validation-before-peeling@L982-L982/8": [
        C("nostr_validation", "ignore_or_malformed", supported=False),
        C("nostr_validation", "accept", supported=True),
    ],
    "transports/nostr.md#metadata-exposed-to-the-transport@L1042-L1043/2": [
        C("nostr_tags", "reject", kind=1059, role="sender",
          tags=[["p", "11" * 32], ["client", "whitenoise"]]),
        C("nostr_tags", "reject", kind=442, role="sender", tags=[["client", "whitenoise"]]),
        C("nostr_tags", "accept", kind=30443, role="sender",
          tags=_kp_valid_tags([["client", "whitenoise"]])),
    ],
    "transports/nostr.md#metadata-exposed-to-the-transport@L1045-L1046/3": [
        C("nostr_metadata_leak", "reject", extra_metadata=True),
        C("nostr_metadata_leak", "accept", extra_metadata=False),
    ],
}


FAMILY_BY_RULE = {
    "quic_varint": "canonical", "decode_bounds": "canonical", "consume_exact": "canonical",
    "vector_items": "canonical", "preimage_boundary": "canonical", "wire_version": "canonical",
    "unknown_bytes": "canonical", "text_compare": "canonical", "text_field": "canonical",
    "hex_field": "canonical", "media_type": "encoding-media", "canonical_bytes": "canonical",
    "no_repair": "canonical", "preserve_exact": "encoding-media", "list_order": "encoding-media",
    "component_dictionary": "components", "component_duplicate_ids": "components",
    "component_required_ids": "components", "component_8008": "components",
    "component_format_constant": "components", "lifecycle_state": "components",
    "media_format": "encoding-media", "media_reference": "encoding-media",
    "blurhash": "encoding-media", "blossom_media_type": "encoding-media",
    "endpoint_url": "urls", "endpoint_order": "encoding-media",
    "avatar_url": "urls", "relay_url": "urls", "relay_url_style": "urls",
    "nostr_tags": "nostr-tags", "nostr_encoding_tag": "nostr-wire",
    "nostr_content": "nostr-wire", "nostr_expiration": "nostr-wire",
    "nostr_pq_welcome": "nostr-wire", "nostr_mpw_payload": "nostr-wire",
    "nostr_ratchet_ref": "nostr-wire", "nostr_created_at": "nostr-wire",
    "nostr_ref_tag": "nostr-keypackage", "nostr_app_components": "nostr-keypackage",
    "nostr_r_marker": "nostr-keypackage", "nostr_device_metadata": "nostr-keypackage",
    "nostr_validation": "nostr-wire", "nostr_wire_size": "nostr-wire",
    "nostr_relay_hint": "nostr-wire", "nostr_metadata_leak": "nostr-wire",
    "nostr_pairing_rumor": "nostr-wire", "nostr_welcome_rumor": "nostr-wire",
    "json_number": "json", "json_exact_sum": "json", "json_duplicate": "json",
    "json_null": "json", "nip44_extended": "nostr-wire",
    "mls_suite_support": "mls", "mls_ciphersuite_table": "mls",
    "mls_ref_length": "mls", "mls_capabilities": "mls",
    "mls_handshake_confidential": "mls", "mls_exporter_separation": "mls",
    "registry_carrier": "registries", "retired_kind": "registries",
    "kind_not_published": "registries", "d_tag_exact": "registries",
    "delivery_address": "identity", "group_id_private": "identity",
    "slot_source": "keypackages", "secondary_slot_capability": "keypackages",
    "lifetime": "keypackages", "policy_version": "policy",
    "proof_created_at": "proofs", "authority_kinds": "proofs",
    "signed_field_match": "proofs", "newer_proof_fallback": "proofs",
    "proof_published": "proofs", "identity_proof_tags": "identity",
    "identity_key_length": "identity", "identity_scheme_valid": "identity",
    "identity_published": "identity", "app_payload_decoders": "application-messages",
    "nip01_id": "application-messages", "payload_sig": "application-messages",
    "pubkey_auth": "application-messages", "system_tag": "application-messages",
    "kind9_phase": "agents", "agents_account_key": "agents",
    "agents_setting": "agents", "agents_counter": "agents",
    "agents_1201_e": "agents", "agents_item_null": "agents",
    "agents_session_name": "agents", "agents_size_limit": "agents",
    "kind1200_send": "agents", "kind9_stream_tags": "agents",
}


def case_families():
    return sorted({FAMILY_BY_RULE[r] for cases in OBLIGATION_CASES.values() for (r, _i, _e) in cases})


def build_obligation_cases():
    out = []
    for oid in sorted(OBLIGATION_CASES):
        for idx, (rule, inp, expected) in enumerate(OBLIGATION_CASES[oid], start=1):
            family = FAMILY_BY_RULE.get(rule, "misc")
            slug = oid.replace("/", "_").replace(".", "_").replace("#", "-").replace("@", "-").replace(":", "-")
            slug = "".join(c if (c.isalnum() or c in "-_") else "_" for c in slug)[:80]
            case_id = f"obligation-{slug}-{idx}"
            out.append({
                "case_id": case_id,
                "obligation_ids": [oid],
                "family": family,
                "rule": rule,
                "input": inp,
                "expected_outcome": expected,
                "scenario": {
                    "domain": "obligation_case",
                    "rule": rule,
                    "input": inp,
                    "obligation_id": oid,
                    "family": family,
                },
            })
    return out


if __name__ == "__main__":
    import sys
    cs = build_obligation_cases()
    print(json.dumps({"obligations": len(OBLIGATION_CASES), "cases": len(cs),
                      "families": case_families()}, indent=2))
    sys.exit(0)
