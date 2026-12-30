#!/usr/bin/env python3
"""Shared deterministic comparison/minimization helpers for ambiguity variants."""
from __future__ import annotations

import copy
import importlib.util
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ORACLE_DIR = HERE.parent / "spec-ref"


def load_reference():
    path = ORACLE_DIR / "reference.py"
    spec = importlib.util.spec_from_file_location("marmot_spec_ref_reference", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def _differs(scenario, variant_items, process_fn, key_fn, reference):
    keys = {}
    outputs = {}
    for vid, variant in variant_items:
        res = process_fn(scenario, variant)
        key = key_fn(res)
        keys[vid] = key if isinstance(key, str) else reference.digest(key)
        outputs[vid] = res
    agree = len(set(keys.values())) == 1
    return (not agree), keys, outputs


def minimize(scenario, variant_items, process_fn, key_fn, reference):
    cur = copy.deepcopy(scenario)
    changed = True
    while changed:
        changed = False
        # remove messages
        msgs = cur.get("messages")
        if isinstance(msgs, list):
            for i in range(len(msgs)):
                cand = copy.deepcopy(cur)
                cand["messages"] = msgs[:i] + msgs[i + 1:]
                diff, _, _ = _differs(cand, variant_items, process_fn, key_fn, reference)
                if diff:
                    cur = cand
                    changed = True
                    break
            if changed:
                continue
        # remove witnesses from branches
        for bi, b in enumerate(cur.get("branches") or []):
            ws = b.get("witnesses")
            if not isinstance(ws, list):
                continue
            for wi in range(len(ws)):
                cand = copy.deepcopy(cur)
                cand["branches"][bi]["witnesses"] = ws[:wi] + ws[wi + 1:]
                diff, _, _ = _differs(cand, variant_items, process_fn, key_fn, reference)
                if diff:
                    cur = cand
                    changed = True
                    break
            if changed:
                break
        if changed:
            continue
        # remove branches
        bs = cur.get("branches")
        if isinstance(bs, list) and len(bs) > 1:
            for i in range(len(bs)):
                cand = copy.deepcopy(cur)
                cand["branches"] = bs[:i] + bs[i + 1:]
                diff, _, _ = _differs(cand, variant_items, process_fn, key_fn, reference)
                if diff:
                    cur = cand
                    changed = True
                    break
    return cur


def compare_ambiguity(ambiguity_id, variants, generate_cases, process_fn, key_fn=None, seed=0):
    reference = load_reference()
    if key_fn is None:
        key_fn = lambda r: r.get("projection_digest", r)
    variant_items = list(variants.items())
    cases = list(generate_cases(seed))
    differing_cases = []
    first = None
    for idx, sc in enumerate(cases):
        diff, keys, outputs = _differs(sc, variant_items, process_fn, key_fn, reference)
        if diff:
            differing_cases.append(idx)
            if first is None:
                first = (idx, sc, keys, outputs)
    if first is None:
        return {
            "ambiguity_id": ambiguity_id,
            "variants": list(variants.keys()),
            "cases_checked": len(cases),
            "differing_cases": 0,
            "differ": False,
            "witness": None,
        }
    idx, sc, keys, outputs = first
    minimal = minimize(sc, variant_items, process_fn, key_fn, reference)
    _, mkeys, moutputs = _differs(minimal, variant_items, process_fn, key_fn, reference)
    witness = {
        "case_index": idx,
        "scenario": minimal,
        "variant_digests": mkeys,
        "variant_outputs": {
            vid: {
                "result": out.get("dispositions") if isinstance(out, dict) and "dispositions" in out else out,
                "selection": out.get("selection") if isinstance(out, dict) else None,
            }
            for vid, out in moutputs.items()
        },
    }
    return {
        "ambiguity_id": ambiguity_id,
        "variants": list(variants.keys()),
        "cases_checked": len(cases),
        "differing_cases": len(differing_cases),
        "differ": True,
        "witness": witness,
    }


def base_branches(seed=0):
    # Deterministic family parameterized by seed; no randomness dependence beyond simple arithmetic.
    k = seed % 7
    return {
        "retained_anchor": 3,
        "pass_base": 8,
        "canonical": {"state_id": "s0", "tip_epoch": 8, "members": ["a0", "a1", "a2"], "admins": ["a0"], "lifecycle": "Stable"},
        "branches": [
            {
                "id": "b1", "base_state": "s0", "fork_epoch": 5 + (k % 2), "tip_epoch": 9 + (k % 3),
                "tip_priority": "privileged", "tip_committer": "a0", "tip_digest": 1,
                "divergence_epoch": 5 + (k % 2), "prefix_min_epoch": 2,
                "commits": [{"id": "c1", "author": "a0", "priority": "privileged", "digest": 1}],
                "result_members": ["a0", "a1"], "result_admins": ["a0"], "result_lifecycle": "Stable",
                "witnesses": [],
            },
            {
                "id": "b2", "base_state": "s0", "fork_epoch": 6, "tip_epoch": 9,
                "tip_priority": "ordinary", "tip_committer": "a1", "tip_digest": 2,
                "divergence_epoch": 6, "prefix_min_epoch": 3,
                "commits": [{"id": "c2", "author": "a1", "priority": "ordinary", "digest": 2},
                            {"id": "c2b", "author": "a1", "priority": "ordinary", "digest": 3}],
                "result_members": ["a0", "a1", "a2"], "result_admins": ["a0"], "result_lifecycle": "Stable",
                "witnesses": [],
            },
        ],
        "messages": [],
    }
