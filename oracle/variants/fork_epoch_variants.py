#!/usr/bin/env python3
"""AMB-FORK-01: fork_epoch common-ancestor vs nested-parent interpretation."""
from __future__ import annotations
from _common import compare_ambiguity, base_branches

AMBIGUITY_ID = "AMB-FORK-01"
VARIANTS = {"common_ancestor": {"fork_epoch_rule": "common_ancestor"},
            "nested_parent": {"fork_epoch_rule": "nested_parent"}}


def generate_cases(seed=0):
    ref = __import__("importlib").import_module("_common").load_reference()
    cases = []
    for i in range(200):
        sc = base_branches(seed + i)
        # vary horizon, shared-prefix length and witness epochs across boundaries
        policy = {"max_rewind_commits": 1 + (i % 5)}
        sc["policy"] = policy
        div = 4 + (i % 4)
        pmin = 1 + (i % 3)
        sc["pass_base"] = 7 + (i % 3)
        sc["retained_anchor"] = 2 + (i % 2)
        sc["branches"][0].update({"divergence_epoch": div, "prefix_min_epoch": pmin, "fork_epoch": div,
                                  "tip_epoch": sc["pass_base"] + 1 + (i % 2)})
        sc["branches"][0]["witnesses"] = [
            {"message_id": "w1", "sender_account": "a0", "branch_epoch": pmin + 1, "valid_payload": True, "created_after_fork": False},
            {"message_id": "w2", "sender_account": "a1", "branch_epoch": pmin + 1, "valid_payload": True, "created_after_fork": False},
        ]
        sc["branches"][1].update({"divergence_epoch": 5, "prefix_min_epoch": 5, "fork_epoch": 5})
        sc["messages"] = [{"id": "m1", "kind": "commit", "source_epoch": sc["pass_base"], "fork_epoch": div,
                           "parent_present": True, "parent_auth_ok": True, "sender_sig_ok": True, "authz_ok": True}]
        cases.append(sc)
    return cases


def compare_variants(seed=0):
    ref = __import__("importlib").import_module("_common").load_reference()
    return compare_ambiguity(AMBIGUITY_ID, VARIANTS, generate_cases,
                             lambda sc, v: ref.process(sc, v), seed=seed)
