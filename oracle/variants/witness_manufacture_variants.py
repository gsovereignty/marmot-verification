#!/usr/bin/env python3
"""AMB-WITNESS-01: post-fork witness manufacture permitted vs pre-fork required."""
from __future__ import annotations
from _common import compare_ambiguity, base_branches
from pathlib import Path

AMBIGUITY_ID = "AMB-WITNESS-01"
VARIANTS = {"post_fork_permitted": {"witness_timing": "post_fork_permitted"},
            "pre_fork_required": {"witness_timing": "pre_fork_required"}}


def generate_cases(seed=0):
    cases = []
    for i in range(200):
        sc = base_branches(seed + i)
        sc["policy"] = {"witness_quorum_senders_per_epoch": 2, "witness_quorum_epochs": 1,
                        "max_witness_override_depth": 1, "max_rewind_commits": 5}
        sc["pass_base"] = 8
        sc["retained_anchor"] = 3
        sc["branches"][0].update({"fork_epoch": 5, "divergence_epoch": 5, "tip_epoch": 9,
                                  "commits": [{"id": "c1", "author": "a0", "priority": "privileged", "digest": 1}],
                                  "witnesses": [
                                      {"message_id": "w1", "sender_account": "a0", "branch_epoch": 6, "valid_payload": True, "created_after_fork": (i % 3 != 0)},
                                      {"message_id": "w2", "sender_account": "a1", "branch_epoch": 6, "valid_payload": True, "created_after_fork": (i % 3 != 0)},
                                  ]})
        sc["branches"][1].update({"fork_epoch": 5, "divergence_epoch": 5, "tip_epoch": 9,
                                  "commits": [{"id": "c2", "author": "a1", "priority": "ordinary", "digest": 2},
                                              {"id": "c2b", "author": "a1", "priority": "ordinary", "digest": 3}],
                                  "witnesses": []})
        cases.append(sc)
    return cases


def compare_variants(seed=0):
    ref = __import__("importlib").import_module("_common").load_reference()
    return compare_ambiguity(AMBIGUITY_ID, VARIANTS, generate_cases,
                             lambda sc, v: ref.process(sc, v), seed=seed)
