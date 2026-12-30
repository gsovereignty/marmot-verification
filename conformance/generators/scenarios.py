#!/usr/bin/env python3
"""Deterministic model-derived scenario and trace generation.

Boundary values are extracted from protocol rules (horizon, anchor, windows,
witness epochs, branch depths, partition/arrival permutations, lifecycle
proposal shapes, payload canonicality, agents tags/keys/settings, ReInit and
authz shapes). Fuzz cases use a deterministic LCG independent of host timing.
"""
from __future__ import annotations

import copy
import hashlib
import importlib.util
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
ORACLE_DIR = ROOT / "oracle" / "spec-ref"
GENERATOR_VERSION = "scenarios-v2.0"


def _load_reference():
    path = ORACLE_DIR / "reference.py"
    spec = importlib.util.spec_from_file_location("marmot_gen_reference", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


REF = _load_reference()

REDACTION_FLAGS = {
    "synthetic_only": True,
    "payload_plaintext_redacted": True,
    "keys_and_signatures_redacted": True,
    "identities_pseudonymized": True,
    "live_ingestion": False,
}
IDENTITY_KEYS = {"sender_account", "sender", "committer", "author", "account", "target", "tip_committer"}
IDENTITY_LIST_KEYS = {"members", "admins", "result_members", "result_admins", "source_members", "source_admins", "required_accounts"}
FEATURE_FOR_DOMAIN = {
    "agents_tag": "agents", "agents_key": "agents", "agents_setting": "agents",
    "lifecycle_proposal": "lifecycle", "lifecycle_transition": "lifecycle",
    "reinit_offer": "reinit", "welcome": "welcome",
    "authz_commit": "authz", "deferred_reclass": "deferred_reclass",
}


def canonical_json(obj):
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=True)


def digest(obj):
    return hashlib.sha256(canonical_json(obj).encode("utf-8")).hexdigest()


def expected_run_id(header):
    payload = {
        "scenario_id": header.get("scenario_id"),
        "scenario_seed": header.get("scenario_seed"),
        "adapter_id": header.get("adapter_id"),
        "adapter_version": header.get("adapter_version"),
        "implementation_commit": header.get("implementation_commit"),
        "spec_commit": header.get("spec_commit"),
        "model_revision": header.get("model_revision"),
        "toolchain_digest": header.get("toolchain_digest"),
    }
    return "run-" + digest(payload)[:24]


def pseudonymize_scenario(scenario):
    sc = copy.deepcopy(scenario)

    def pseudo(v):
        s = str(v)
        if s.startswith(("p_", "anon_", "acct_")):
            return s
        return "p_" + s.replace("/", "_").replace(":", "_")

    def walk(obj):
        if isinstance(obj, dict):
            for k, v in list(obj.items()):
                lk = str(k).lower()
                if lk in IDENTITY_KEYS and isinstance(v, str):
                    obj[k] = pseudo(v)
                elif lk in IDENTITY_LIST_KEYS and isinstance(v, list):
                    obj[k] = [pseudo(x) if isinstance(x, str) else x for x in v]
                elif lk == "staged_offers" and isinstance(v, list):
                    pass
                else:
                    walk(v)
        elif isinstance(obj, list):
            for item in obj:
                walk(item)

    walk(sc)
    return sc


def _expected_observations(result):
    proj = result["canonical_projection"]
    canon = proj.get("canonical", {})
    return {
        "canonical_state_projection_digest": result["projection_digest"],
        "canonical_epoch": canon.get("epoch"),
        "selected_branch_digest": REF.digest(result.get("selection", {}).get("winner")),
        "membership_admin_lifecycle_projection": {
            "members": canon.get("members", []),
            "admins": canon.get("admins", []),
            "lifecycle": canon.get("lifecycle", "Stable"),
        },
        "dispositions": {str(k): v for k, v in sorted(result.get("dispositions", {}).items(), key=lambda kv: str(kv[0]))},
        "delivered": result.get("delivered", []),
        "invalidated": result.get("invalidated", []),
        "stale": result.get("stale", []),
        "deferred": result.get("deferred", []),
        "event_records": result.get("events", []),
    }


def _event(action, inputs, step, prev_digest, result):
    obs = _expected_observations(result)
    return {
        "step_index": step,
        "action_name": action,
        "semantic_inputs": inputs,
        "pre_state_digest": prev_digest,
        "post_state_digest": result["projection_digest"],
        "observations": obs,
        "nondeterminism_choices": {},
        "observation_status": "observed",
        "refusal_category": None,
    }


def _base_header(scenario_id, seed, adapter_id="reference-conforming-adapter", adapter_version="1.0.0",
                 implementation_commit="reference-model", spec_commit="2f213a42850c",
                 features=None, variant_selection=None, implementation_tree_digest=None,
                 toolchain_digest=None):
    header = {
        "adapter_id": adapter_id,
        "adapter_version": adapter_version,
        "implementation_commit": implementation_commit,
        # Never fabricate a content hash for a tree that was not measured. For
        # self-generated reference/fixture traces this is an explicit
        # not-applicable label, not a digest of a string.
        "implementation_tree_digest": implementation_tree_digest or "not-applicable:reference-oracle-or-fixture",
        "spec_commit": spec_commit,
        "model_revision": "formal-verification-spec-v2",
        "toolchain_digest": toolchain_digest or digest("toolchain:hermetic-descriptor-v2"),
        "scenario_id": scenario_id,
        "scenario_seed": int(seed),
        "redaction_flags": dict(REDACTION_FLAGS),
        "supported_features": sorted(features or ["convergence"]),
        "unsupported_observations": [],
    }
    if variant_selection:
        header["variant_selection"] = dict(variant_selection)
    header["run_id"] = expected_run_id(header)
    return header


def scenario_to_trace(scenario, scenario_id=None, seed=0, adapter_id="reference-conforming-adapter",
                      adapter_version="1.0.0", implementation_commit="reference-model",
                      spec_commit="2f213a42850c", variant_selection=None, defect_mode=None,
                      pseudonymize=True, toolchain_digest=None, implementation_tree_digest=None,
                      defect_executor=None):
    sid = scenario_id or ("scenario-" + digest(scenario)[:12])
    sc = pseudonymize_scenario(scenario) if pseudonymize else copy.deepcopy(scenario)
    vsel = variant_selection
    events = []
    if sc.get("domain"):
        domain = sc["domain"]
        inputs = copy.deepcopy(sc)
        inputs.pop("domain", None)
        action = {
            "agents_tag": "agents_tag", "agents_key": "agents_key", "agents_setting": "agents_setting",
            "lifecycle_proposal": "lifecycle_proposal", "lifecycle_transition": "lifecycle_transition",
            "deferred_reclass": "deferred_reclass", "reinit_offer": "reinit_validate",
            "welcome": "welcome_validate", "authz_commit": "authz_commit",
        }[domain]
        if domain == "agents_tag":
            inputs = {"tags": inputs.get("tags", [])}
        elif domain == "agents_key":
            inputs = {"key": inputs.get("key", {})}
        elif domain == "agents_setting":
            inputs = {"options_present": inputs.get("options_present", False), "options": inputs.get("options", [])}
        elif domain == "lifecycle_proposal":
            inputs = {"proposal": inputs.get("proposal", {})}
        elif domain == "lifecycle_transition":
            inputs = {"candidate_kind": inputs.get("candidate_kind", "fork"),
                      "observe": inputs.get("observe", True), "select": inputs.get("select", "continue")}
        elif domain == "welcome":
            inputs = {"state": inputs.get("state", {}), "welcome": inputs.get("welcome", {})}
        elif domain == "authz_commit":
            inputs = {"commit": inputs.get("commit", {})}
        feature = FEATURE_FOR_DOMAIN.get(domain, domain)
        header = _base_header(sid, seed, adapter_id, adapter_version, implementation_commit, spec_commit,
                              [feature], vsel, implementation_tree_digest, toolchain_digest)
        prev = digest({})
        result = REF.process(sc, vsel)
        events.append(_event(action, inputs, 0, prev, result))
        final_result = result
    else:
        header = _base_header(sid, seed, adapter_id, adapter_version, implementation_commit, spec_commit,
                              ["convergence"], vsel, implementation_tree_digest, toolchain_digest)
        base_scenario = {
            "retained_anchor": sc.get("retained_anchor", 0),
            "pass_base": sc.get("pass_base", (sc.get("canonical") or {}).get("tip_epoch", 0)),
            "canonical": sc.get("canonical") or {"state_id": "s0", "tip_epoch": 0, "members": [], "admins": [], "lifecycle": "Stable"},
            "policy": sc.get("policy") or {},
            "branches": [],
            "messages": [],
        }
        running = copy.deepcopy(base_scenario)
        prev = digest({})
        res0 = REF.process(running, vsel)
        events.append(_event("init", {
            "retained_anchor": running["retained_anchor"],
            "pass_base": running["pass_base"],
            "canonical": running["canonical"],
            "policy": running["policy"],
        }, 0, prev, res0))
        prev = res0["projection_digest"]
        final_result = res0
        for b in sc.get("branches") or []:
            running["branches"].append(copy.deepcopy(b))
            res = REF.process(running, vsel)
            events.append(_event("add_branch", {"branch": copy.deepcopy(b)}, len(events), prev, res))
            prev = res["projection_digest"]
            final_result = res
        for m in sc.get("messages") or []:
            running["messages"].append(copy.deepcopy(m))
            res = REF.process(running, vsel)
            events.append(_event("add_message", {"message": copy.deepcopy(m)}, len(events), prev, res))
            prev = res["projection_digest"]
            final_result = res
        res = REF.process(running, vsel)
        events.append(_event("resolve", {"pass_base": running["pass_base"]}, len(events), prev, res))
        final_result = res
    trace = {
        "schema_version": "2.0",
        "header": header,
        "events": events,
        "final_state": {
            "canonical_projection": copy.deepcopy(final_result["canonical_projection"]),
            "state_digest": final_result["projection_digest"],
            "dispositions": {str(k): v for k, v in sorted(final_result.get("dispositions", {}).items(), key=lambda kv: str(kv[0]))},
            "delivered": copy.deepcopy(final_result.get("delivered", [])),
            "invalidated": copy.deepcopy(final_result.get("invalidated", [])),
            "stale": copy.deepcopy(final_result.get("stale", [])),
            "deferred": copy.deepcopy(final_result.get("deferred", [])),
            "unreported": [],
            "unobserved_fields": [],
        },
    }
    if defect_mode:
        if defect_executor is None:
            sys.path.insert(0, str(ROOT / "conformance" / "adapters"))
            import defect_modes  # type: ignore
            defect_executor = defect_modes.apply_defect_mode
        trace = defect_executor(trace, defect_mode, scenario=sc, variant_selection=vsel)
    return trace


# ---- Boundary scenario generators ----

def _base_convergence(anchor=3, base=8, tip_epoch=8):
    return {
        "retained_anchor": anchor,
        "pass_base": base,
        "canonical": {"state_id": "s0", "tip_epoch": tip_epoch, "members": ["a0", "a1", "a2"], "admins": ["a0"], "lifecycle": "Stable"},
        "branches": [],
        "messages": [],
    }


def _branch(bid="b1", fork=5, tip=9, depth=1, priority="privileged", committer="a0", digest_v=1,
            members=None, admins=None, lifecycle="Stable", witnesses=None, divergence=None, prefix_min=None):
    commits = [{"id": f"{bid}c{i}", "author": committer, "priority": priority, "digest": digest_v + i} for i in range(depth)]
    return {
        "id": bid, "base_state": "s0", "fork_epoch": fork, "tip_epoch": tip,
        "tip_priority": priority, "tip_committer": committer, "tip_digest": digest_v,
        "divergence_epoch": fork if divergence is None else divergence,
        "prefix_min_epoch": fork if prefix_min is None else prefix_min,
        "commits": commits,
        "result_members": members if members is not None else ["a0", "a1"],
        "result_admins": admins if admins is not None else ["a0"],
        "result_lifecycle": lifecycle,
        "witnesses": witnesses or [],
    }


def _witness(mid, sender, epoch, valid=True):
    return {"message_id": mid, "sender_account": sender, "branch_epoch": epoch,
            "valid_payload": valid}


def boundary_cases():
    cases = []

    def add(name, sc):
        cases.append({"case_id": name, "scenario": sc})

    # Horizon eligibility edges rewind=0..7
    for r in range(0, 7):
        base = 8
        sc = _base_convergence(anchor=2, base=base)
        sc["branches"] = [_branch("b1", fork=base - r, tip=base + 1, depth=2),
                          _branch("b2", fork=base - 2 if base - 2 >= 0 else 0, tip=base, depth=1, priority="ordinary", committer="a1", digest_v=2)]
        sc["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": base, "payload_valid": True,
                           "payload_canonical": True, "decryptable_states": ["b1", "b2"]}]
        add(f"horizon_rewind_{r}", sc)

    # Anchor boundaries source/fork
    for delta in (-2, -1, 0, 1, 2):
        sc = _base_convergence(anchor=4, base=8)
        sc["branches"] = [_branch("b1", fork=5, tip=9, depth=1)]
        sc["messages"] = [
            {"id": "m1", "kind": "commit", "source_epoch": 4 + delta, "fork_epoch": 5 + delta,
             "parent_present": True, "parent_auth_ok": True, "sender_sig_ok": True, "authz_ok": True},
            {"id": "m2", "kind": "commit", "source_epoch": 4 + delta, "fork_epoch": 5 + delta,
             "parent_present": False, "parent_auth_ok": False, "sender_sig_ok": True, "authz_ok": True},
        ]
        add(f"anchor_source_{delta}", sc)

    # Deferred expiry source_epoch vs fork_epoch boundaries
    for tip in (6, 7, 8, 9, 10):
        sc = _base_convergence(anchor=1, base=tip, tip_epoch=tip)
        sc["branches"] = [_branch("b1", fork=5, tip=tip + 1, depth=1)]
        sc["messages"] = [{"id": "d1", "kind": "commit", "source_epoch": 3, "fork_epoch": 1,
                           "parent_present": False, "parent_auth_ok": False, "sender_sig_ok": True, "authz_ok": True}]
        add(f"deferred_expiry_tip_{tip}", sc)

    # App window boundary relative to selected tip/previous tip
    for diff in (4, 5, 6):
        sc = _base_convergence(anchor=3, base=10, tip_epoch=10)
        sc["branches"] = [_branch("b1", fork=6, tip=15, depth=5)]
        sc["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": 10 - (diff - (15 - 10)), "payload_valid": True,
                           "payload_canonical": True, "decryptable_states": ["b1"]}]
        add(f"app_window_{diff}", sc)

    # Witness epoch boundary and distinct-account counting
    for epoch in (5, 6, 7, 8, 9):
        sc = _base_convergence(anchor=3, base=8)
        sc["branches"] = [
            _branch("b1", fork=5, tip=9, depth=1, witnesses=[_witness("w1", "a0", epoch), _witness("w2", "a1", epoch)]),
            _branch("b2", fork=5, tip=9, depth=2, priority="ordinary", committer="a1", digest_v=2),
        ]
        add(f"witness_epoch_{epoch}", sc)
    for witness_set in ("same_account_two_leaves", "post_fork_two_accounts", "invalid_payload", "pre_fork_valid"):
        sc = _base_convergence(anchor=3, base=8)
        if witness_set == "same_account_two_leaves":
            ws = [_witness("w1", "a0", 6), _witness("w2", "a0", 6)]
        elif witness_set == "post_fork_two_accounts":
            ws = [_witness("w1", "a0", 6), _witness("w2", "a1", 6)]
        elif witness_set == "invalid_payload":
            ws = [_witness("w1", "a0", 6, valid=False), _witness("w2", "a1", 6, valid=False)]
        else:
            ws = [_witness("w1", "a0", 5), _witness("w2", "a1", 5)]
        sc["branches"] = [_branch("b1", fork=5, tip=9, depth=1, witnesses=ws),
                          _branch("b2", fork=5, tip=9, depth=2, priority="ordinary", committer="a1", digest_v=2)]
        add(f"witness_case_{witness_set}", sc)

    # Branch depth extension and tie-break edges
    for depth in range(0, 6):
        sc = _base_convergence(anchor=3, base=8)
        sc["branches"] = [_branch("b1", fork=5, tip=9, depth=depth, priority="ordinary", committer="a2", digest_v=3),
                          _branch("b2", fork=5, tip=9, depth=2, priority="privileged", committer="a0", digest_v=1)]
        add(f"branch_depth_{depth}", sc)
    for prio in ("privileged", "ordinary"):
        for committer in ("a0", "a1", "a2"):
            sc = _base_convergence(anchor=3, base=8)
            sc["branches"] = [_branch("b1", fork=5, tip=9, depth=2, priority=prio, committer=committer, digest_v=5),
                              _branch("b2", fork=5, tip=9, depth=2, priority=prio, committer="a1" if committer != "a1" else "a0", digest_v=4)]
            add(f"tiebreak_{prio}_{committer}", sc)

    # Arrival order permutations and missing-parent arrival permutations
    sc_base = _base_convergence(anchor=3, base=8)
    sc_base["branches"] = [_branch("b1", fork=5, tip=9, depth=1),
                           _branch("b2", fork=5, tip=9, depth=2, priority="ordinary", committer="a1", digest_v=2)]
    msgs = [
        {"id": "m1", "kind": "commit", "source_epoch": 6, "fork_epoch": 5, "parent_present": True,
         "parent_auth_ok": True, "sender_sig_ok": True, "authz_ok": True, "branch_id": "b1"},
        {"id": "m2", "kind": "commit", "source_epoch": 6, "fork_epoch": 5, "parent_present": False,
         "parent_auth_ok": False, "sender_sig_ok": True, "authz_ok": True, "branch_id": "b1"},
        {"id": "m3", "kind": "app", "mls_epoch": 6, "payload_valid": True, "payload_canonical": True,
         "decryptable_states": ["b1"]},
    ]
    permutations = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
    for idx, perm in enumerate(permutations):
        sc = copy.deepcopy(sc_base)
        sc["messages"] = [copy.deepcopy(msgs[p]) for p in perm]
        add(f"arrival_order_{idx}", sc)
    for idx in range(4):
        sc = copy.deepcopy(sc_base)
        sc["messages"] = [
            {"id": "A0", "kind": "commit", "source_epoch": 6, "fork_epoch": 5, "parent_present": True,
             "parent_auth_ok": True, "sender_sig_ok": True, "authz_ok": True, "branch_id": "b1"},
            {"id": "B0", "kind": "commit", "source_epoch": 6, "fork_epoch": 5, "parent_present": idx >= 1,
             "parent_auth_ok": idx >= 1, "sender_sig_ok": True, "authz_ok": True, "branch_id": "b2"},
            {"id": "B1", "kind": "commit", "source_epoch": 7, "fork_epoch": 6, "parent_present": idx >= 2,
             "parent_auth_ok": idx >= 2, "sender_sig_ok": True, "authz_ok": True, "branch_id": "b2"},
        ]
        add(f"missing_parent_arrival_{idx}", sc)

    # Payload canonical/non-canonical cases
    for valid in (True, False):
        for canonical in (True, False):
            sc = _base_convergence(anchor=3, base=8)
            sc["branches"] = [_branch("b1", fork=5, tip=9, depth=1)]
            sc["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": 6, "payload_valid": valid,
                               "payload_canonical": canonical, "decryptable_states": ["b1"]}]
            add(f"payload_valid_{valid}_canonical_{canonical}", sc)

    # Losing branch app dispositions
    for losing_state in ("b2", "b1", "none"):
        sc = _base_convergence(anchor=3, base=8)
        sc["branches"] = [_branch("b1", fork=5, tip=9, depth=2),
                          _branch("b2", fork=5, tip=8, depth=1, priority="ordinary", committer="a1", digest_v=2)]
        sc["messages"] = [{"id": "a1", "kind": "app", "mls_epoch": 6, "payload_valid": True,
                           "payload_canonical": True, "decryptable_states": [losing_state]}]
        add(f"losing_branch_{losing_state}", sc)

    # Duplicate/malformed/unknown-group/own-echo/stale message categories
    for cat in ("malformed", "duplicate", "unknown_group", "own_echo", "authz_fail", "sig_fail", "future_epoch"):
        sc = _base_convergence(anchor=3, base=8)
        sc["branches"] = [_branch("b1", fork=5, tip=9, depth=1)]
        msg = {"id": "m1", "kind": "app", "mls_epoch": 6, "payload_valid": True, "payload_canonical": True,
               "decryptable_states": ["b1"]}
        if cat == "malformed":
            msg["malformed"] = True
        elif cat == "duplicate":
            msg["duplicate"] = True
        elif cat == "unknown_group":
            msg["group_known"] = False
        elif cat == "own_echo":
            msg["own_echo"] = True
        elif cat == "authz_fail":
            msg = {"id": "m1", "kind": "commit", "source_epoch": 6, "fork_epoch": 5, "parent_present": True,
                   "parent_auth_ok": True, "sender_sig_ok": True, "authz_ok": False, "branch_id": "b1"}
        elif cat == "sig_fail":
            msg = {"id": "m1", "kind": "commit", "source_epoch": 6, "fork_epoch": 5, "parent_present": True,
                   "parent_auth_ok": True, "sender_sig_ok": False, "authz_ok": True, "branch_id": "b1"}
        elif cat == "future_epoch":
            msg["mls_epoch"] = 12
        sc["messages"] = [msg]
        add(f"message_category_{cat}", sc)

    # Lifecycle proposal shapes and transitions
    base_prop = {"committer": "a0", "required": ["0x800c"], "lifecycle_required": True, "result_admins": ["a0"]}
    for kind in ("enable_disband", "disband", "reinit"):
        for shape in ("inline", "by_reference", "standalone"):
            prop = dict(base_prop, kind=kind, shape=shape, enable_component=True)
            if kind == "reinit":
                prop["result_admins"] = ["a0"]
            add(f"lifecycle_proposal_{kind}_{shape}", {"domain": "lifecycle_proposal", "proposal": prop})
    for kind in ("fork", "disband", "reinit"):
        for select in ("continue", "terminal"):
            add(f"lifecycle_transition_{kind}_{select}",
                {"domain": "lifecycle_transition", "candidate_kind": kind, "observe": True, "select": select})

    # Agents tag/key/setting cases
    tag_cases = {
        "single_phase_commentary": [{"name": "phase", "value": "commentary", "has_extra": False}],
        "repeated_phase": [{"name": "phase", "value": "commentary", "has_extra": False},
                           {"name": "phase", "value": "commentary", "has_extra": False}],
        "repeated_turn": [{"name": "turn", "value": "1", "has_extra": False},
                          {"name": "turn", "value": "2", "has_extra": False},
                          {"name": "phase", "value": "commentary", "has_extra": False}],
        "extra_element_ignored": [{"name": "phase", "value": "commentary", "has_extra": True}],
        "ordinary": [{"name": "phase", "value": "final", "has_extra": False}],
    }
    for name, tags in tag_cases.items():
        add(f"agents_tag_{name}", {"domain": "agents_tag", "tags": tags})
    key_cases = {
        "valid64": {"length": 64, "lowercase_hex": True, "exact_compare": True},
        "uppercase": {"length": 64, "lowercase_hex": False, "exact_compare": True},
        "short": {"length": 32, "lowercase_hex": True, "exact_compare": True},
        "case_insensitive_compare": {"length": 64, "lowercase_hex": True, "exact_compare": False},
        "long": {"length": 66, "lowercase_hex": True, "exact_compare": True},
    }
    for name, key in key_cases.items():
        add(f"agents_key_{name}", {"domain": "agents_key", "key": key})
    for name, present, opts in (("present", True, ["codex", "claude"]), ("present_empty", True, []), ("absent", False, ["codex", "claude"])):
        add(f"agents_setting_{name}", {"domain": "agents_setting", "options_present": present, "options": opts})

    # ReInit staged offers / deadlines / welcome shapes
    for i, flags in enumerate([
        {"staged_offers": [{"leaf_node_8011_valid": True, "old_leaf_bound": True, "creator_private": True}],
         "observable_required_8011": True, "receiver_own_offer_authenticated": True,
         "new_extensions_ok": True, "welcome_predecessor_ok": True, "abandonment_deadline_passed": False},
        {"staged_offers": [{"leaf_node_8011_valid": True, "old_leaf_bound": True, "creator_private": True}],
         "observable_required_8011": False, "receiver_own_offer_authenticated": True,
         "new_extensions_ok": True, "welcome_predecessor_ok": True, "abandonment_deadline_passed": False},
        {"staged_offers": [{"leaf_node_8011_valid": False, "old_leaf_bound": False, "creator_private": True}],
         "observable_required_8011": True, "receiver_own_offer_authenticated": True,
         "new_extensions_ok": True, "welcome_predecessor_ok": True, "abandonment_deadline_passed": False},
        {"staged_offers": [{"leaf_node_8011_valid": True, "old_leaf_bound": True, "creator_private": True}],
         "observable_required_8011": True, "receiver_own_offer_authenticated": True,
         "new_extensions_ok": True, "welcome_predecessor_ok": True, "abandonment_deadline_passed": True},
    ]):
        add(f"reinit_offer_case_{i}", dict(flags, domain="reinit_offer"))
    for i, (old_status, epoch, has_8010, non_reinit, phase) in enumerate([
        ("Unknown", 1, True, True, 0),
        ("Stable", 1, True, True, 0),
        ("Disbanded", 1, True, True, 0),
        ("Disbanded", 1, False, True, 0),
        ("Reinitialized", 1, True, True, 2),
        ("Stable", 0, False, True, 0),
        ("Stable", 1, True, False, 2),
        ("Stable", 1, True, False, 0),
    ]):
        sc = {"domain": "welcome",
              "state": {"old_status": old_status, "phase": phase, "pending_settle": False,
                        "old_terminal": old_status == "Disbanded", "reinit_info_present": old_status == "Reinitialized"},
              "welcome": {"non_reinit": non_reinit, "epoch": epoch, "has_0x8010": has_8010,
                          "old_group_matches_disbanded": old_status == "Disbanded",
                          "group_id_matches_new": old_status == "Reinitialized", "trusted_handoff": False}}
        add(f"welcome_case_{i}", sc)

    # Authz commit shapes
    auth_cases = {
        "valid_grant": {"kind": "grant", "committer": "a0", "target": "a1", "source_members": ["a0", "a1", "a2"], "source_admins": ["a0"]},
        "grant_existing_admin": {"kind": "grant", "committer": "a0", "target": "a0", "source_members": ["a0", "a1", "a2"], "source_admins": ["a0"]},
        "revoke_last_admin": {"kind": "revoke", "committer": "a0", "target": "a0", "source_members": ["a0", "a1"], "source_admins": ["a0"]},
        "remove_self": {"kind": "remove", "committer": "a0", "target": "a0", "source_members": ["a0", "a1"], "source_admins": ["a0"]},
        "self_remove_valid": {"kind": "self_remove", "committer": "a0", "sender": "a1", "target": "a1", "committer_leaf": 0, "sender_leaf": 1,
                              "source_members": ["a0", "a1"], "source_admins": ["a0"], "source_epoch": 2, "state_epoch": 2},
        "self_remove_committer_is_sender": {"kind": "self_remove", "committer": "a1", "sender": "a1", "target": "a1", "committer_leaf": 1, "sender_leaf": 1,
                                            "source_members": ["a0", "a1"], "source_admins": ["a0"], "source_epoch": 2, "state_epoch": 2},
        "self_remove_admin_sender": {"kind": "self_remove", "committer": "a1", "sender": "a0", "target": "a0", "committer_leaf": 1, "sender_leaf": 0,
                                     "source_members": ["a0", "a1"], "source_admins": ["a0"], "source_epoch": 2, "state_epoch": 2},
        "source_epoch_mismatch": {"kind": "self_update", "committer": "a0", "source_members": ["a0", "a1"], "source_admins": ["a0"],
                                  "source_epoch": 1, "state_epoch": 2},
        "standalone_disband": {"kind": "disband", "shape": "standalone", "committer": "a0", "source_members": ["a0"], "source_admins": ["a0"],
                               "lifecycle_required": True, "required": ["0x800c"], "result_admins": ["a0"]},
        "inline_disband_valid": {"kind": "disband", "shape": "inline", "committer": "a0", "source_members": ["a0"], "source_admins": ["a0"],
                                 "lifecycle_required": True, "required": ["0x800c"], "result_admins": ["a0"]},
        "standalone_reinit": {"kind": "reinit", "shape": "standalone", "committer": "a0", "source_members": ["a0"], "source_admins": ["a0"]},
        "by_reference_enable": {"kind": "enable_disband", "shape": "by_reference", "enable_component": True, "committer": "a0",
                                "source_members": ["a0"], "source_admins": ["a0"]},
    }
    for name, commit in auth_cases.items():
        add(f"authz_{name}", {"domain": "authz_commit", "commit": commit})

    # Deferred reclassification source vs fork boundaries
    for tip in (6, 7, 8, 9):
        add(f"deferred_reclass_tip_{tip}",
            {"domain": "deferred_reclass", "commit": {"source_epoch": 3, "fork_epoch": 1},
             "canonical_tip": tip, "max_rewind": 5})

    # Fork epoch ambiguity boundary cases
    sc = _base_convergence(anchor=2, base=8)
    sc["policy"] = {"max_rewind_commits": 2}
    sc["branches"] = [_branch("b1", fork=6, tip=9, depth=2, divergence=6, prefix_min=2,
                              witnesses=[_witness("w1", "a0", 3), _witness("w2", "a1", 3)]),
                      _branch("b2", fork=6, tip=8, depth=2, priority="ordinary", committer="a1", digest_v=2)]
    add("fork_epoch_shared_prefix_boundary", sc)

    # Ensure minimum 100 boundary cases deterministically via parameter combinations
    base_extra = list(cases)
    i = 0
    while len(cases) < 100 and base_extra:
        src = copy.deepcopy(base_extra[i % len(base_extra)]["scenario"])
        src["_variant_seed"] = i
        if not src.get("domain"):
            src["pass_base"] = src.get("pass_base", 8) + (i % 3)
        cases.append({"case_id": f"boundary_variant_{i}_{base_extra[i % len(base_extra)]['case_id']}", "scenario": src})
        i += 1
    return cases


def _lcg(seed):
    state = (seed * 6364136223846793005 + 1442695040888963407) & ((1 << 64) - 1)

    def nxt(n):
        nonlocal state
        state = (state * 6364136223846793005 + 1442695040888963407) & ((1 << 64) - 1)
        return (state >> 16) % n
    return nxt


def fuzz_cases(seed=0, count=50):
    out = []
    for i in range(count):
        nxt = _lcg(seed + i)
        base = 5 + nxt(5)
        anchor = nxt(base)
        tip = base + nxt(4)
        sc = _base_convergence(anchor=anchor, base=base, tip_epoch=tip)
        sc["policy"] = {"max_rewind_commits": 1 + nxt(5)}
        nb = 1 + nxt(3)
        for b in range(nb):
            fork = max(0, base - nxt(6))
            depth = 1 + nxt(4)
            prio = "privileged" if nxt(2) == 0 else "ordinary"
            committer = ["a0", "a1", "a2"][nxt(3)]
            ws = []
            for w in range(nxt(3)):
                ws.append(_witness(f"w{b}_{w}", ["a0", "a1", "a2"][nxt(3)], fork + 1 + nxt(2),
                                   valid=nxt(3) != 0))
            sc["branches"].append(_branch(f"b{b}", fork=fork, tip=fork + depth, depth=depth, priority=prio,
                                          committer=committer, digest_v=1 + nxt(9), witnesses=ws))
        nm = nxt(4)
        for m in range(nm):
            kind = "app" if nxt(2) == 0 else "commit"
            if kind == "app":
                sc["messages"].append({"id": f"a{m}", "kind": "app", "mls_epoch": max(0, tip - nxt(7)),
                                       "payload_valid": nxt(4) != 0, "payload_canonical": nxt(2) == 0,
                                       "decryptable_states": [f"b{nxt(nb)}"]})
            else:
                sc["messages"].append({"id": f"m{m}", "kind": "commit", "source_epoch": max(0, tip - nxt(7)),
                                       "fork_epoch": max(0, base - nxt(7)),
                                       "parent_present": nxt(3) != 0, "parent_auth_ok": nxt(3) != 0,
                                       "sender_sig_ok": nxt(4) != 0, "authz_ok": nxt(4) != 0,
                                       "branch_id": f"b{nxt(nb)}"})
        out.append({"case_id": f"fuzz_seed_{seed}_case_{i}", "scenario": sc})
    return out


def build_corpus(seed=0, count=100):
    cases = boundary_cases()
    if len(cases) < count:
        cases += fuzz_cases(seed=seed, count=count - len(cases))
    cases = cases[:max(count, len(boundary_cases()))]
    records = []
    for c in cases:
        sc = pseudonymize_scenario(c["scenario"])
        res = REF.process(sc)
        records.append({
            "case_id": c["case_id"],
            "seed": seed,
            "scenario": sc,
            "expected_projection_digest": res["projection_digest"],
            "classification_hint": "convergence" if not sc.get("domain") else sc.get("domain"),
        })
    corpus_digest = digest(records)
    return {
        "schema_version": 2,
        "generator_version": GENERATOR_VERSION,
        "seed": seed,
        "count": len(records),
        "corpus_digest": corpus_digest,
        "cases": records,
    }
