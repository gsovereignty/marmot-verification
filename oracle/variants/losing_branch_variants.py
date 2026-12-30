#!/usr/bin/env python3
"""AMB-LOSING-01: losing eligible branch app invalidation vs deferral."""
from __future__ import annotations
from _common import compare_ambiguity, base_branches

AMBIGUITY_ID = "AMB-LOSING-01"
VARIANTS = {"invalidate_immediately": {"losing_branch": "invalidate_immediately"},
            "defer_while_eligible": {"losing_branch": "defer_while_eligible"}}


def generate_cases(seed=0):
    cases = []
    for i in range(200):
        sc = base_branches(seed + i)
        sc["policy"] = {"max_rewind_commits": 2 + (i % 4)}
        sc["pass_base"] = 7 + (i % 3)
        sc["retained_anchor"] = 2
        sc["branches"][0].update({"fork_epoch": 5, "divergence_epoch": 5, "tip_epoch": 9,
                                  "commits": [{"id": "c1", "author": "a0", "priority": "privileged", "digest": 1}] * 3})
        sc["branches"][1].update({"fork_epoch": 4 + (i % 2), "divergence_epoch": 4 + (i % 2), "tip_epoch": 8,
                                  "commits": [{"id": "c2", "author": "a1", "priority": "ordinary", "digest": 2}]})
        sc["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": 6 + (i % 3), "payload_valid": True,
                           "payload_canonical": True, "decryptable_states": ["b2"]}]
        cases.append(sc)
    return cases


def compare_variants(seed=0):
    ref = __import__("importlib").import_module("_common").load_reference()
    return compare_ambiguity(AMBIGUITY_ID, VARIANTS, generate_cases,
                             lambda sc, v: ref.process(sc, v), seed=seed)
