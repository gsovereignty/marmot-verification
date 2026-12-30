#!/usr/bin/env python3
"""Independently written cross-check of critical selection/disposition rules.

This module intentionally repeats the comparison and window logic using a
different implementation shape than reference.py so model-oracle coupling is
detectable. Standard library only.
"""
from __future__ import annotations

import json


def check_selection(scenario, result):
    errs = []
    pol = {"max_rewind_commits": 5, "witness_quorum_senders_per_epoch": 2,
           "witness_quorum_epochs": 1, "max_witness_override_depth": 1,
           "app_payload_past_epoch_limit": 5}
    pol.update(scenario.get("policy") or {})
    variant = result.get("variant") or {}
    anchor = scenario.get("retained_anchor", 0)
    base = scenario.get("pass_base", (scenario.get("canonical") or {}).get("tip_epoch", 0))
    candidates = []
    for b in scenario.get("branches") or []:
        rule = variant.get("fork_epoch_rule")
        if rule == "common_ancestor":
            fork = b.get("divergence_epoch", b.get("fork_epoch"))
        elif rule == "nested_parent":
            fork = b.get("prefix_min_epoch", b.get("fork_epoch"))
        else:
            fork = b.get("fork_epoch", b.get("divergence_epoch", 0))
        if not (fork >= anchor and fork <= base and base - fork <= pol["max_rewind_commits"]):
            continue
        raw = len(b.get("commits") or [])
        q_epochs = 0
        score = 0
        for ep in range(fork + 1, int(b.get("tip_epoch", fork)) + 1):
            if int(b.get("tip_epoch", fork)) - ep > pol["app_payload_past_epoch_limit"]:
                continue
            senders = []
            for w in b.get("witnesses") or []:
                if not w.get("valid_payload", True):
                    continue
                if int(w.get("branch_epoch", -1)) != ep:
                    continue
                if variant.get("witness_timing") == "pre_fork_required" and w.get("created_after_fork"):
                    continue
                if w.get("sender_account") not in senders:
                    senders.append(w.get("sender_account"))
            if len(senders) >= pol["witness_quorum_senders_per_epoch"]:
                q_epochs += 1
            score += min(len(senders), pol["witness_quorum_senders_per_epoch"])
        quorum = q_epochs >= pol["witness_quorum_epochs"]
        eff = raw + (pol["max_witness_override_depth"] if quorum else 0)
        pr = b.get("tip_priority", 0)
        if isinstance(pr, str):
            pr = 0 if pr.lower() in ("privileged", "0", "admin") else 1
        committer = b.get("tip_committer") or ((b.get("commits") or [{}])[-1].get("author", ""))
        dg = b.get("tip_digest")
        if dg is None:
            dg = ((b.get("commits") or [{}])[-1].get("digest", 0))
        candidates.append((eff, 1 if quorum else 0, score, -pr, committer, dg, b.get("id")))
    best = None
    for c in candidates:
        key = c[:5]
        if best is None:
            best = c
            continue
        # higher eff, higher quorum, higher score, then lower priority value,
        # then lexicographically smaller committer, then smaller digest
        if c[0] > best[0]:
            best = c
        elif c[0] == best[0] and c[1] > best[1]:
            best = c
        elif c[0:2] == best[0:2] and c[2] > best[2]:
            best = c
        elif c[0:3] == best[0:3] and c[3] > best[3]:
            best = c
        elif c[0:4] == best[0:4] and c[4] < best[4]:
            best = c
        elif c[0:5] == best[0:5] and str(c[5]) < str(best[5]):
            best = c
    winner = best[6] if best else None
    if result.get("selection", {}).get("winner") != winner:
        errs.append({"kind": "selection_mismatch", "solver": result.get("selection", {}).get("winner"), "independent": winner})
    return errs


def check_dispositions(scenario, result):
    errs = []
    disp = result.get("dispositions") or {}
    for mid, d in disp.items():
        if d == "accepted" and mid in result.get("invalidated", []):
            errs.append({"kind": "disposition_set_overlap", "message_id": mid})
        if d == "deferred" and mid not in result.get("deferred", []):
            errs.append({"kind": "deferred_set_mismatch", "message_id": mid})
        if d == "stale" and mid not in result.get("stale", []):
            errs.append({"kind": "stale_set_mismatch", "message_id": mid})
    return errs


def cross_check(scenario, result):
    return check_selection(scenario, result) + check_dispositions(scenario, result)
