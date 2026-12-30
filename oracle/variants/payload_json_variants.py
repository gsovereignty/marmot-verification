#!/usr/bin/env python3
"""AMB-PAYLOAD-01: canonical byte-strict vs semantic-lax payload decoding."""
from __future__ import annotations
from _common import compare_ambiguity, base_branches

AMBIGUITY_ID = "AMB-PAYLOAD-01"
VARIANTS = {"byte_strict": {"payload_json": "byte_strict"},
            "semantic_lax": {"payload_json": "semantic_lax"}}


def generate_cases(seed=0):
    cases = []
    for i in range(200):
        sc = base_branches(seed + i)
        sc["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": 6 + (i % 3),
                           "payload_valid": True, "payload_canonical": (i % 2 == 0),
                           "decryptable_states": ["b1"]}]
        cases.append(sc)
    return cases


def compare_variants(seed=0):
    ref = __import__("importlib").import_module("_common").load_reference()
    return compare_ambiguity(AMBIGUITY_ID, VARIANTS, generate_cases,
                             lambda sc, v: ref.process(sc, v), seed=seed)
