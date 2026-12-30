#!/usr/bin/env python3
"""Known-answer tests for the independent reference oracle."""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import reference as ref  # noqa: E402
import independent_checker as ind  # noqa: E402


def scenario_basic():
    return {
        "retained_anchor": 3,
        "pass_base": 5,
        "canonical": {"state_id": "s0", "tip_epoch": 5, "members": ["a0", "a1", "a2"], "admins": ["a0"], "lifecycle": "Stable"},
        "branches": [
            {
                "id": "b1", "base_state": "s0", "fork_epoch": 4, "tip_epoch": 6, "tip_priority": "privileged",
                "tip_committer": "a0", "tip_digest": 1,
                "commits": [{"id": "c1", "author": "a0", "priority": "privileged", "digest": 1}],
                "result_members": ["a0", "a1"], "result_admins": ["a0"], "result_lifecycle": "Stable",
                "witnesses": [],
            },
            {
                "id": "b2", "base_state": "s0", "fork_epoch": 4, "tip_epoch": 6, "tip_priority": "ordinary",
                "tip_committer": "a1", "tip_digest": 2,
                "commits": [{"id": "c2", "author": "a1", "priority": "ordinary", "digest": 2}],
                "result_members": ["a0", "a1", "a2"], "result_admins": ["a0"], "result_lifecycle": "Stable",
                "witnesses": [],
            },
        ],
        "messages": [
            {"id": "m1", "kind": "commit", "source_epoch": 5, "parent_present": False, "parent_auth_ok": False,
             "sender_sig_ok": True, "authz_ok": True},
            {"id": "m2", "kind": "commit", "source_epoch": 5, "parent_present": True, "parent_auth_ok": True,
             "sender_sig_ok": True, "authz_ok": False, "branch_id": "b1"},
            {"id": "m3", "kind": "commit", "source_epoch": 2, "parent_present": True, "parent_auth_ok": True,
             "sender_sig_ok": True, "authz_ok": True, "branch_id": "b1"},
            {"id": "a1", "kind": "app", "mls_epoch": 5, "payload_valid": True, "payload_canonical": True,
             "decryptable_states": ["b1"], "created_after_fork": False},
            {"id": "a2", "kind": "app", "mls_epoch": 5, "payload_valid": True, "payload_canonical": True,
             "decryptable_states": ["b2"], "created_after_fork": False},
        ],
    }


def main():
    out = []
    # KAT-1: privileged tie-break selects b1, missing-parent deferred, authz terminal, old stale, losing app invalidated.
    s = scenario_basic()
    r = ref.process(s)
    assert r["selection"]["winner"] == "b1", r["selection"]
    assert r["dispositions"]["m1"] == "deferred"
    assert r["dispositions"]["m2"] == "authorization_failed"
    assert r["dispositions"]["m3"] == "stale"
    assert r["categories"]["m3"] == "BeyondAnchor"
    assert r["dispositions"]["a1"] == "accepted" and "a1" in r["delivered"]
    assert r["dispositions"]["a2"] == "invalidated"
    assert not ind.cross_check(s, r), ind.cross_check(s, r)
    out.append("KAT-1 selection/disposition")

    # KAT-2: identical input+seed yields identical projection digest; canonical projection is deterministic.
    r2 = ref.process(s)
    assert r["projection_digest"] == r2["projection_digest"] and ref.canonical_json(r["canonical_projection"]) == ref.canonical_json(r2["canonical_projection"])
    out.append("KAT-2 deterministic projection digest")

    # KAT-3: distinct account counting; two leaves of one account do not satisfy quorum; post-fork permitted default.
    s2 = scenario_basic()
    s2["branches"][0]["tip_epoch"] = 8
    s2["branches"][0]["commits"] = [{"id": "c1"}]
    s2["branches"][0]["witnesses"] = [
        {"message_id": "w1", "sender_account": "a0", "branch_epoch": 6, "valid_payload": True, "created_after_fork": True},
        {"message_id": "w2", "sender_account": "a0", "branch_epoch": 6, "valid_payload": True, "created_after_fork": True},
    ]
    r = ref.process(s2)
    ws = ref.witness_summary(s2["branches"][0], ref.DEFAULT_POLICY, ref.DEFAULT_VARIANTS)
    assert ws["quorum"] is False and ws["effective_depth"] == 1 and ws["witness_score"] == 1, ws
    out.append("KAT-3 distinct account witness counting")

    # KAT-4: post-fork manufacture variant differs.
    r_post = ref.process(s2, {"witness_timing": "post_fork_permitted"})
    s3 = json.loads(json.dumps(s2))
    s3["branches"][0]["witnesses"].append({"message_id": "w3", "sender_account": "a1", "branch_epoch": 6, "valid_payload": True, "created_after_fork": True})
    s3["branches"][1]["tip_epoch"] = 7
    s3["branches"][1]["commits"] = [{"id": "c2a", "author": "a1", "priority": "ordinary", "digest": 2},
                                    {"id": "c2b", "author": "a1", "priority": "ordinary", "digest": 3}]
    r_post = ref.process(s3, {"witness_timing": "post_fork_permitted"})
    r_pre = ref.process(s3, {"witness_timing": "pre_fork_required"})
    assert ref.witness_summary(s3["branches"][0], ref.DEFAULT_POLICY, {"witness_timing": "post_fork_permitted"})["quorum"] is True
    assert ref.witness_summary(s3["branches"][0], ref.DEFAULT_POLICY, {"witness_timing": "pre_fork_required"})["quorum"] is False
    assert r_post["selection"]["winner"] != r_pre["selection"]["winner"]
    out.append("KAT-4 post-fork witness manufacture variant")

    # KAT-5: delivery tip variant differs.
    s4 = scenario_basic()
    s4["pass_base"] = 8
    s4["canonical"]["tip_epoch"] = 8
    s4["branches"][0]["tip_epoch"] = 12
    s4["branches"][0]["fork_epoch"] = 8
    s4["branches"][0]["commits"] = [{"id": "c1"}] * 4
    s4["branches"][1]["tip_epoch"] = 6
    s4["branches"][1]["fork_epoch"] = 4
    s4["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": 5, "payload_valid": True, "payload_canonical": True, "decryptable_states": ["b1"]}]
    prev = ref.process(s4, {"delivery_tip": "previous_tip"})["dispositions"]["a1"]
    sel = ref.process(s4, {"delivery_tip": "selected_tip"})["dispositions"]["a1"]
    assert prev == "accepted" and sel == "stale", (prev, sel)
    out.append("KAT-5 delivery tip ambiguity differs")

    # KAT-6: payload canonicality variant differs.
    s5 = scenario_basic()
    s5["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": 5, "payload_valid": True, "payload_canonical": False,
                       "decryptable_states": ["b1"]}]
    strict = ref.process(s5, {"payload_json": "byte_strict"})["dispositions"]["a1"]
    lax = ref.process(s5, {"payload_json": "semantic_lax"})["dispositions"]["a1"]
    assert strict == "invalidated" and lax == "accepted", (strict, lax)
    out.append("KAT-6 payload JSON ambiguity differs")

    # KAT-7: losing branch variant differs.
    s6 = scenario_basic()
    s6["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": 5, "payload_valid": True, "payload_canonical": True,
                       "decryptable_states": ["b2"]}]
    inv = ref.process(s6, {"losing_branch": "invalidate_immediately"})["dispositions"]["a1"]
    dfr = ref.process(s6, {"losing_branch": "defer_while_eligible"})["dispositions"]["a1"]
    assert inv == "invalidated" and dfr == "deferred", (inv, dfr)
    out.append("KAT-7 losing branch disposition ambiguity differs")

    # KAT-8: fork epoch variant differs on shared prefix.
    s7 = scenario_basic()
    s7["retained_anchor"] = 3
    s7["pass_base"] = 5
    s7["branches"][0].update({"divergence_epoch": 4, "prefix_min_epoch": 1, "fork_epoch": 4, "tip_epoch": 8,
                              "witnesses": [{"message_id": "w1", "sender_account": "a0", "branch_epoch": 3, "valid_payload": True, "created_after_fork": False}]})
    s7["branches"][1].update({"divergence_epoch": 5, "prefix_min_epoch": 5, "fork_epoch": 5, "tip_epoch": 7,
                              "witnesses": []})
    # with nested_parent prefix_min=1 is outside horizon (5-1=4? max_rewind=5, set max_rewind=2)
    s7["policy"] = {"max_rewind_commits": 2}
    common = ref.process(s7, {"fork_epoch_rule": "common_ancestor"})
    nested = ref.process(s7, {"fork_epoch_rule": "nested_parent"})
    assert common["selection"]["eligible_ids"] != nested["selection"]["eligible_ids"], (common["selection"], nested["selection"])
    out.append("KAT-8 fork epoch ambiguity differs")

    # KAT-9: ReInit staged offer variants differ.
    rsc = {"staged_offers": [{"leaf_node_8011_valid": True, "old_leaf_bound": True, "creator_private": True}],
           "observable_required_8011": False, "receiver_own_offer_authenticated": True,
           "new_extensions_ok": True, "welcome_predecessor_ok": True, "abandonment_deadline_passed": False}
    a = ref.reinit_validity(rsc, {"reinit_offer": "creator_private_staged"})
    b = ref.reinit_validity(rsc, {"reinit_offer": "receiver_observable"})
    assert a["valid"] is True and b["valid"] is False, (a, b)
    out.append("KAT-9 ReInit staged-offer ambiguity differs")

    # KAT-10: independence scan: oracle files must not import MDK/client code.
    forbidden = re.compile(r"\b(mdk|whitenoise|whitenoise_android|marmot_agents|openmls)\b", re.I)
    for p in HERE.glob("*.py"):
        text = p.read_text()
        for line in text.splitlines():
            if re.match(r"\s*(import|from)\s+", line) and forbidden.search(line):
                raise AssertionError(f"forbidden implementation import in {p.name}: {line}")
    out.append("KAT-10 oracle independence import scan")

    print(json.dumps({"ok": True, "tests": out}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
