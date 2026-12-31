#!/usr/bin/env python3
"""AMB-PAYLOAD-01: four-condition decode (reference default) vs canonical byte-strict decode.

semantic_lax: foundation/application-messages.md L56-L66.
byte_strict:  foundation/canonical-encoding.md L84-L85 and protocol-core/convergence.md L285-L286.
"""
from __future__ import annotations
from _common import compare_ambiguity, base_branches

AMBIGUITY_ID = "AMB-PAYLOAD-01"
VARIANTS = {"semantic_lax": {"payload_json": "semantic_lax"},
            "byte_strict": {"payload_json": "byte_strict"}}


def generate_cases(seed=0):
    cases = []
    for i in range(200):
        sc = base_branches(seed + i)
        canonical_bytes = (i % 2 == 0)
        # App message in the first branch epoch of b1; delivery differs only when the
        # payload is structurally valid but not canonically serialized.
        sc["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": sc["branches"][0]["fork_epoch"] + 1,
                           "payload_canonical": canonical_bytes,
                           "payload_has_sig": (i % 5 == 4),
                           "decryptable_states": ["b1"]}]
        if i % 3 == 0:
            # Two-account witness quorum on b2 whose payloads are valid but not canonical bytes.
            sc["branches"][1]["witnesses"] = [
                {"message_id": "w1", "sender_account": "a0", "branch_epoch": 7, "valid_payload": True,
                 "payload_canonical": canonical_bytes},
                {"message_id": "w2", "sender_account": "a1", "branch_epoch": 7, "valid_payload": True,
                 "payload_canonical": canonical_bytes},
            ]
        cases.append(sc)
    return cases


def compare_variants(seed=0):
    ref = __import__("importlib").import_module("_common").load_reference()
    return compare_ambiguity(AMBIGUITY_ID, VARIANTS, generate_cases,
                             lambda sc, v: ref.process(sc, v), seed=seed)
