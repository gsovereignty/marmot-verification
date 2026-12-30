#!/usr/bin/env python3
"""Known-answer tests for the independent reference oracle.

Each known answer is tied to an upstream normative clause in spec-source.
KAT-4 and KAT-7 assert normative post-fork witness and losing-branch behavior
that earlier ambiguity probes incorrectly treated as free variants.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import reference as ref  # noqa: E402
import independent_checker as ind  # noqa: E402

CITATIONS = {
    "KAT-1": "protocol-core/convergence.md#branch-selection; foundation/errors.md#disposition-table",
    "KAT-2": "protocol-core/convergence.md#deterministic-projection",
    "KAT-3": "protocol-core/convergence.md#app-payload-witnesses (distinct accounts)",
    "KAT-4": "protocol-core/convergence.md#app-payload-witnesses@L287-L290 (post-fork witnesses)",
    "KAT-5": "protocol-core/retained-history.md#app-payload-retention@L76 (application window reference tip)",
    "KAT-6": "foundation/canonical-encoding.md#canonical-decoding@L84-L85; foundation/application-messages.md#encoding@L56-L66",
    "KAT-7": "protocol-core/convergence.md#applying-the-selected-branch@L392-L393,L399-L400; foundation/errors.md@L43",
    "KAT-8": "protocol-core/convergence.md#candidate-branches@L198-L236",
    "KAT-9": "app-components/group-reinit-v1.md#predecessor-leaf-proof-reinitleafproofv1 (draft)",
    "KAT-10": "repository independence policy (no implementation imports)",
}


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
             "decryptable_states": ["b1"]},
            {"id": "a2", "kind": "app", "mls_epoch": 5, "payload_valid": True, "payload_canonical": True,
             "decryptable_states": ["b2"]},
        ],
    }


def main():
    out = []
    # KAT-1: privileged tie-break selects b1, missing-parent deferred, authz terminal
    # (no convergence disposition, pre-convergence category), old stale, losing app invalidated.
    # Cite: protocol-core/convergence.md#branch-selection; foundation/errors.md disposition table.
    s = scenario_basic()
    r = ref.process(s)
    assert r["selection"]["winner"] == "b1", r["selection"]
    assert r["dispositions"]["m1"] == "deferred"
    assert r["dispositions"]["m2"] is None and r["categories"]["m2"] == "authorization_failed"
    assert r["dispositions"]["m3"] == "stale"
    assert r["categories"]["m3"] == "BeyondAnchor"
    assert r["dispositions"]["a1"] == "accepted" and "a1" in r["delivered"]
    assert r["dispositions"]["a2"] == "invalidated" and r["categories"]["a2"] == "losing_branch_invalidated"
    assert any(e.get("type") == "input_rejected" and e.get("category") == "authorization_failed"
               for e in r["events"]), r["events"]
    assert not ind.cross_check(s, r), ind.cross_check(s, r)
    out.append("KAT-1 selection/disposition [cited: " + CITATIONS["KAT-1"] + "]")

    # KAT-2: identical input+seed yields identical projection digest; canonical projection is deterministic.
    r2 = ref.process(s)
    assert r["projection_digest"] == r2["projection_digest"] and ref.canonical_json(r["canonical_projection"]) == ref.canonical_json(r2["canonical_projection"])
    out.append("KAT-2 deterministic projection digest [cited: " + CITATIONS["KAT-2"] + "]")

    # KAT-3: distinct account counting; two leaves of one account do not satisfy quorum.
    # Cite: protocol-core/convergence.md#app-payload-witnesses distinct sender accounts.
    s2 = scenario_basic()
    s2["branches"][0]["tip_epoch"] = 8
    s2["branches"][0]["commits"] = [{"id": "c1"}]
    s2["branches"][0]["witnesses"] = [
        {"message_id": "w1", "sender_account": "a0", "branch_epoch": 6, "valid_payload": True},
        {"message_id": "w2", "sender_account": "a0", "branch_epoch": 6, "valid_payload": True},
    ]
    ws = ref.witness_summary(s2["branches"][0], ref.DEFAULT_POLICY, ref.DEFAULT_VARIANTS)
    assert ws["quorum"] is False and ws["effective_depth"] == 1 and ws["witness_score"] == 1, ws
    out.append("KAT-3 distinct account witness counting [cited: " + CITATIONS["KAT-3"] + "]")

    # KAT-4: witnesses are post-fork by definition; a second distinct account in the
    # same branch epoch reaches quorum and grants the declared one-level depth override.
    # There is no witness-timing variant (removed spec-contradicting variant).
    s3 = json.loads(json.dumps(s2))
    s3["branches"][0]["witnesses"].append({"message_id": "w3", "sender_account": "a1", "branch_epoch": 6, "valid_payload": True})
    ws3 = ref.witness_summary(s3["branches"][0], ref.DEFAULT_POLICY, ref.DEFAULT_VARIANTS)
    assert ws3["quorum"] is True and ws3["effective_depth"] == 2 and ws3["witness_score"] == 2, ws3
    r3 = ref.process(s3)
    assert r3["selection"]["winner"] == "b1", r3["selection"]
    assert not ind.cross_check(s3, r3), ind.cross_check(s3, r3)
    try:
        ref.process(s3, {"witness_timing": "pre_fork_required"})
        raise AssertionError("removed witness_timing variant must be rejected")
    except ValueError:
        pass
    # A trace may not select a removed spec-contradicting variant and still be
    # classified matched: structural validation must reject it.
    root = HERE.parents[1]
    sys.path.insert(0, str(root / "conformance"))
    import validate_trace as vt
    base_trace = json.loads((root / "conformance" / "corpus" / "regressions" / "traces" / "REG-M-01.after.json").read_text())
    bad_trace = json.loads(json.dumps(base_trace))
    bad_trace["header"]["variant_selection"] = {"witness_timing": "pre_fork_required"}
    vres = vt.validate_trace(bad_trace, model_path="protocol/convergence.qnt", shrink=False)
    assert vres["classification"] == "adapter_contract_violation", vres
    assert any(r.startswith("unsupported_variant_selection:") for r in vres["reasons"]), vres["reasons"]
    out.append("KAT-4 post-fork witness quorum/depth normative [cited: " + CITATIONS["KAT-4"] + "]")

    # KAT-5: delivery tip variant differs (genuine ambiguity AMB-TIP-01).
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
    out.append("KAT-5 delivery tip ambiguity differs [cited: " + CITATIONS["KAT-5"] + "]")

    # KAT-6: payload canonicality variant differs (genuine ambiguity AMB-PAYLOAD-01).
    s5 = scenario_basic()
    s5["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": 5, "payload_valid": True, "payload_canonical": False,
                       "decryptable_states": ["b1"]}]
    strict = ref.process(s5, {"payload_json": "byte_strict"})["dispositions"]["a1"]
    lax = ref.process(s5, {"payload_json": "semantic_lax"})["dispositions"]["a1"]
    assert strict == "invalidated" and lax == "accepted", (strict, lax)
    out.append("KAT-6 payload JSON ambiguity differs [cited: " + CITATIONS["KAT-6"] + "]")

    # KAT-7: normative losing-branch behavior: app messages decrypting only on a
    # losing eligible branch are invalidated; commits remaining only on a losing
    # eligible branch are deferred and become stale after the rollback horizon.
    s6 = scenario_basic()
    s6["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": 5, "payload_valid": True, "payload_canonical": True,
                       "decryptable_states": ["b2"]}]
    r6 = ref.process(s6)
    assert r6["dispositions"]["a1"] == "invalidated" and r6["categories"]["a1"] == "losing_branch_invalidated"
    try:
        ref.process(s6, {"losing_branch": "defer_while_eligible"})
        raise AssertionError("removed losing_branch variant must be rejected")
    except ValueError:
        pass
    s6b = scenario_basic()
    s6b["messages"] = [{"id": "lc1", "kind": "commit", "source_epoch": 5, "parent_present": True,
                        "parent_auth_ok": True, "sender_sig_ok": True, "authz_ok": True}]
    s6b["branches"][0]["tip_epoch"] = 8
    s6b["branches"][0]["commits"] = [{"id": "c1a", "author": "a0", "priority": "privileged", "digest": 1},
                                     {"id": "c1b", "author": "a0", "priority": "privileged", "digest": 1},
                                     {"id": "c1c", "author": "a0", "priority": "privileged", "digest": 1}]
    s6b["branches"][1]["commits"].append({"id": "lc1", "author": "a1", "priority": "ordinary", "digest": 3})
    r6b = ref.process(s6b)
    assert r6b["dispositions"]["lc1"] == "deferred" and r6b["categories"]["lc1"] == "losing_branch_deferred", r6b
    s6c = json.loads(json.dumps(s6b))
    s6c["branches"][0]["tip_epoch"] = 12
    s6c["branches"][0]["commits"] = [{"id": "c1"}] * 8
    r6c = ref.process(s6c)
    assert r6c["dispositions"]["lc1"] == "stale" and r6c["categories"]["lc1"] == "outside_rollback_horizon", r6c
    for _sc, _res in ((s6, r6), (s6b, r6b), (s6c, r6c)):
        assert not ind.cross_check(_sc, _res), ind.cross_check(_sc, _res)
    out.append("KAT-7 losing-branch dispositions normative [cited: " + CITATIONS["KAT-7"] + "]")

    # KAT-8: fork epoch variant differs on shared prefix (genuine ambiguity AMB-FORK-01).
    s7 = scenario_basic()
    s7["retained_anchor"] = 3
    s7["pass_base"] = 5
    s7["branches"][0].update({"divergence_epoch": 4, "prefix_min_epoch": 1, "fork_epoch": 4, "tip_epoch": 8,
                              "witnesses": [{"message_id": "w1", "sender_account": "a0", "branch_epoch": 3, "valid_payload": True}]})
    s7["branches"][1].update({"divergence_epoch": 5, "prefix_min_epoch": 5, "fork_epoch": 5, "tip_epoch": 7,
                              "witnesses": []})
    s7["policy"] = {"max_rewind_commits": 2}
    common = ref.process(s7, {"fork_epoch_rule": "common_ancestor"})
    nested = ref.process(s7, {"fork_epoch_rule": "nested_parent"})
    assert common["selection"]["eligible_ids"] != nested["selection"]["eligible_ids"], (common["selection"], nested["selection"])
    out.append("KAT-8 fork epoch ambiguity differs [cited: " + CITATIONS["KAT-8"] + "]")

    # KAT-9: ReInit staged offer variants differ.
    rsc = {"staged_offers": [{"leaf_node_8011_valid": True, "old_leaf_bound": True, "creator_private": True}],
           "observable_required_8011": False, "receiver_own_offer_authenticated": True,
           "new_extensions_ok": True, "welcome_predecessor_ok": True, "abandonment_deadline_passed": False}
    a = ref.reinit_validity(rsc, {"reinit_offer": "creator_private_staged"})
    b = ref.reinit_validity(rsc, {"reinit_offer": "receiver_observable"})
    assert a["valid"] is True and b["valid"] is False, (a, b)
    out.append("KAT-9 ReInit staged-offer ambiguity differs [cited: " + CITATIONS["KAT-9"] + "]")

    # KAT-10: independence scan: oracle files must not import MDK/client code.
    forbidden = re.compile(r"\b(mdk|whitenoise|whitenoise_android|marmot_agents|openmls)\b", re.I)
    for p in HERE.glob("*.py"):
        text = p.read_text()
        for line in text.splitlines():
            if re.match(r"\s*(import|from)\s+", line) and forbidden.search(line):
                raise AssertionError(f"forbidden implementation import in {p.name}: {line}")
    # KAT-10 is a lightweight lexical non-import guard only; the structural
    # independent cross-check is exercised on KAT-1/4/7 scenarios above and
    # is not a formal proof of implementation independence.
    out.append("KAT-10 oracle lexical non-import scan (cross-check exercised in KAT-1/4/7) [cited: " + CITATIONS["KAT-10"] + "]")

    print(json.dumps({"ok": True, "tests": out, "citations": CITATIONS}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
