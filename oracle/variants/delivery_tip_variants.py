#!/usr/bin/env python3
"""AMB-TIP-01: pre-apply canonical tip vs selected resulting tip delivery window."""
from __future__ import annotations
from _common import compare_ambiguity, base_branches

AMBIGUITY_ID = "AMB-TIP-01"
VARIANTS = {"previous_tip": {"delivery_tip": "previous_tip"},
            "selected_tip": {"delivery_tip": "selected_tip"}}


def generate_cases(seed=0):
    cases = []
    for i in range(200):
        sc = base_branches(seed + i)
        prev = 8 + (i % 3)
        win_tip = prev + 1 + (i % 7)
        sc["pass_base"] = prev
        sc["canonical"]["tip_epoch"] = prev
        sc["branches"][0].update({"fork_epoch": prev, "divergence_epoch": prev, "tip_epoch": win_tip,
                                  "commits": [{"id": "c1", "author": "a0", "priority": "privileged", "digest": 1}] * (win_tip - prev)})
        sc["branches"][1].update({"fork_epoch": max(1, prev - 2), "tip_epoch": prev, "divergence_epoch": max(1, prev - 2),
                                  "commits": [{"id": "c2", "author": "a1", "priority": "ordinary", "digest": 2}]})
        epoch = prev - (i % 6)
        sc["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": epoch, "payload_valid": True,
                           "payload_canonical": True, "decryptable_states": ["b1"]}]
        cases.append(sc)
    return cases


def compare_variants(seed=0):
    ref = __import__("importlib").import_module("_common").load_reference()
    return compare_ambiguity(AMBIGUITY_ID, VARIANTS, generate_cases,
                             lambda sc, v: ref.process(sc, v), seed=seed)
