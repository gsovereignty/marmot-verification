#!/usr/bin/env python3
"""AMB-REINIT-01 (draft): creator-private staged offers vs receiver-observable offer validity.

creator_private_staged: protocol-core/reinit.md L48-L50.
receiver_observable:    protocol-core/reinit.md L258-L259.
"""
from __future__ import annotations
from _common import compare_ambiguity

AMBIGUITY_ID = "AMB-REINIT-01"
VARIANTS = {"creator_private_staged": {"reinit_offer": "creator_private_staged"},
            "receiver_observable": {"reinit_offer": "receiver_observable"}}


def generate_cases(seed=0):
    cases = []
    for i in range(200):
        sc = {
            "staged_offers": [{"leaf_node_8011_valid": True, "old_leaf_bound": True, "creator_private": True}],
            "observable_required_8011": (i % 4 == 0),
            "receiver_own_offer_authenticated": (i % 3 != 0),
            "new_extensions_ok": (i % 5 != 0),
            "welcome_predecessor_ok": (i % 7 != 0),
            "abandonment_deadline_passed": (i % 11 == 0),
        }
        cases.append(sc)
    return cases


def compare_variants(seed=0):
    ref = __import__("importlib").import_module("_common").load_reference()
    return compare_ambiguity(AMBIGUITY_ID, VARIANTS, generate_cases,
                             lambda sc, v: ref.reinit_validity(sc, v),
                             key_fn=lambda r: {"valid": r["valid"], "reason": r["reason"]}, seed=seed)
