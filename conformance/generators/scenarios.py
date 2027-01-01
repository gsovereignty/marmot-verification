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
GENERATOR_VERSION = "scenarios-v3.1"


def _load_reference():
    path = ORACLE_DIR / "reference.py"
    spec = importlib.util.spec_from_file_location("marmot_gen_reference", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


REF = _load_reference()


def _load_obligation_cases():
    path = HERE / "obligation_cases.py"
    spec = importlib.util.spec_from_file_location("marmot_gen_obligation_cases", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


OBLIGATION_CASES_MOD = _load_obligation_cases()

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
    "obligation_case": "obligation_cases",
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
            "obligation_case": "obligation_case",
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
        elif domain == "obligation_case":
            inputs = {"rule": inputs.get("rule"), "input": inputs.get("input", {}),
                      "obligation_id": inputs.get("obligation_id"), "family": inputs.get("family")}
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
#
# Every branch is a possible candidate: it lists exactly tip_epoch - fork_epoch
# commits (convergence.md L255-L258), pass_base equals the canonical tip epoch
# (convergence.md L262-L263), and a message that names a commit carries that
# commit's id so the oracle attributes it to its branch.

def _base_convergence(anchor=3, base=8):
    return {
        "retained_anchor": anchor,
        "pass_base": base,
        # Canonical tip Commit metadata (convergence.md L234-L254); retained as a
        # candidate in every pass (convergence.md L165-L168). Synthetic fixture values.
        "canonical": {"state_id": "s0", "tip_epoch": base, "members": ["a0", "a1", "a2"],
                      "admins": ["a0"], "lifecycle": "Stable",
                      "tip_priority": "privileged", "tip_committer": "a0", "tip_digest": 0,
                      "witnesses": []},
        "branches": [],
        "messages": [],
    }


def _branch(bid="b1", fork=7, depth=1, priority="privileged", committer="a0", digest_v=1,
            members=None, admins=None, lifecycle="Stable", witnesses=None, commit_ids=None):
    if depth < 1:
        raise ValueError("a candidate branch has at least one commit")
    ids = list(commit_ids) if commit_ids else [f"{bid}c{i}" for i in range(depth)]
    if len(ids) != depth:
        raise ValueError("commit_ids must list one id per branch epoch")
    commits = [{"id": cid, "author": committer, "priority": priority, "digest": digest_v + i}
               for i, cid in enumerate(ids)]
    return {
        "id": bid, "base_state": "s0", "fork_epoch": fork, "tip_epoch": fork + depth,
        "tip_priority": priority, "tip_committer": committer, "tip_digest": digest_v + depth - 1,
        "commits": commits,
        "result_members": members if members is not None else ["a0", "a1"],
        "result_admins": admins if admins is not None else ["a0"],
        "result_lifecycle": lifecycle,
        "witnesses": witnesses or [],
    }


def _witness(mid, sender, epoch, valid=True):
    return {"message_id": mid, "sender_account": sender, "branch_epoch": epoch,
            "valid_payload": valid}


def _commit_msg(mid, source_epoch, **kw):
    m = {"id": mid, "kind": "commit", "source_epoch": source_epoch, "parent_present": True,
         "parent_auth_ok": True, "sender_sig_ok": True, "authz_ok": True}
    m.update(kw)
    return m


def _app_msg(mid, epoch, states, **kw):
    m = {"id": mid, "kind": "app", "mls_epoch": epoch, "decryptable_states": list(states)}
    m.update(kw)
    return m


_EPOCH_KEYS = {"retained_anchor", "pass_base", "tip_epoch", "fork_epoch", "source_epoch", "mls_epoch", "branch_epoch"}


def _shift_epochs(obj, k):
    """Translate every epoch in a convergence scenario by k (the rules depend only on epoch differences)."""
    if isinstance(obj, dict):
        return {key: (val + k if key in _EPOCH_KEYS and isinstance(val, int) and not isinstance(val, bool)
                      else _shift_epochs(val, k)) for key, val in obj.items()}
    if isinstance(obj, list):
        return [_shift_epochs(x, k) for x in obj]
    return obj


def boundary_cases():
    cases = []

    def add(name, sc):
        cases.append({"case_id": name, "scenario": sc})

    # Horizon eligibility edges: b1 forks r epochs behind the pass base (max_rewind_commits = 5).
    for r in range(0, 7):
        base = 8
        sc = _base_convergence(anchor=2, base=base)
        sc["branches"] = [_branch("b1", fork=base - r, depth=2),
                          _branch("b2", fork=base - 2, depth=1, priority="ordinary", committer="a1", digest_v=2)]
        sc["messages"] = [_app_msg("a1", base - r + 1, ["b1"])]
        add(f"horizon_rewind_{r}", sc)

    # Anchor boundaries for unattributed commits (source epoch / own fork point around the anchor).
    for delta in (-2, -1, 0, 1, 2):
        sc = _base_convergence(anchor=4, base=8)
        sc["branches"] = [_branch("b1", fork=8, depth=1)]
        sc["messages"] = [
            _commit_msg("m1", 4 + delta, fork_epoch=4 + delta),
            _commit_msg("m2", 4 + delta, fork_epoch=4 + delta, parent_present=False, parent_auth_ok=False),
        ]
        add(f"anchor_source_{delta}", sc)

    # Deferred expiry uses the canonical tip and the authenticated source epoch.
    for tip in (6, 7, 8, 9, 10):
        sc = _base_convergence(anchor=1, base=tip)
        sc["branches"] = [_branch("b1", fork=tip, depth=1)]
        sc["messages"] = [_commit_msg("d1", 3, fork_epoch=1, parent_present=False, parent_auth_ok=False)]
        add(f"deferred_expiry_tip_{tip}", sc)

    # App-payload delivery window measured from the selected branch's tip (15): message is `diff` epochs behind.
    for diff in (4, 5, 6):
        sc = _base_convergence(anchor=3, base=10)
        sc["branches"] = [_branch("b1", fork=6, depth=9)]
        sc["messages"] = [_app_msg("a1", 15 - diff, ["b1"])]
        add(f"app_window_{diff}", sc)

    # Witness epoch boundary: b1 (depth 3) needs the quorum boost to tie b2 (depth 4) and win on quorum.
    def witness_pair(ws):
        return [_branch("b1", fork=5, depth=3, priority="ordinary", committer="a1", digest_v=5, witnesses=ws),
                _branch("b2", fork=5, depth=4, digest_v=1)]

    for epoch in (5, 6, 7, 8, 9):
        sc = _base_convergence(anchor=3, base=8)
        sc["branches"] = witness_pair([_witness("w1", "a0", epoch), _witness("w2", "a1", epoch)])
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
        sc["branches"] = witness_pair(ws)
        add(f"witness_case_{witness_set}", sc)

    # Branch depth and tie-break edges.
    for depth in range(1, 7):
        sc = _base_convergence(anchor=3, base=8)
        sc["branches"] = [_branch("b1", fork=5, depth=depth, priority="ordinary", committer="a2", digest_v=3),
                          _branch("b2", fork=5, depth=2, priority="privileged", committer="a0", digest_v=1)]
        add(f"branch_depth_{depth}", sc)
    for prio in ("privileged", "ordinary"):
        for committer in ("a0", "a1", "a2"):
            sc = _base_convergence(anchor=3, base=8)
            sc["branches"] = [_branch("b1", fork=8, depth=1, priority=prio, committer=committer, digest_v=10),
                              _branch("b2", fork=8, depth=1, priority=prio, committer="a1" if committer != "a1" else "a0", digest_v=9)]
            add(f"tiebreak_{prio}_{committer}", sc)
    # Same committer and priority: the lower digest wins, compared as a number (9 < 10).
    sc = _base_convergence(anchor=3, base=8)
    sc["branches"] = [_branch("b1", fork=8, depth=1, priority="ordinary", committer="a1", digest_v=10),
                      _branch("b2", fork=8, depth=1, priority="ordinary", committer="a1", digest_v=9)]
    add("tiebreak_digest_numeric", sc)

    # Arrival order permutations: selected-path commit, missing-parent commit, selected-branch app message.
    sc_base = _base_convergence(anchor=3, base=8)
    sc_base["branches"] = [_branch("b1", fork=7, depth=2, commit_ids=["m1", "b1c1"]),
                           _branch("b2", fork=7, depth=1, priority="ordinary", committer="a1", digest_v=2)]
    msgs = [
        _commit_msg("m1", 7),
        _commit_msg("m2", 7, parent_present=False, parent_auth_ok=False),
        _app_msg("m3", 8, ["b1"]),
    ]
    permutations = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
    for idx, perm in enumerate(permutations):
        sc = copy.deepcopy(sc_base)
        sc["messages"] = [copy.deepcopy(msgs[p]) for p in perm]
        add(f"arrival_order_{idx}", sc)
    # Missing-parent arrival: A0 is a one-commit branch; B0 then B1 form a second branch only as far as
    # their parents have been authenticated (a commit with an unknown parent is in no candidate).
    for idx in range(4):
        sc = _base_convergence(anchor=3, base=8)
        b_ids = ["B0", "B1"][: max(0, min(2, idx))]
        sc["branches"] = [_branch("b1", fork=7, depth=1, commit_ids=["A0"])]
        if b_ids:
            sc["branches"].append(_branch("b2", fork=7, depth=len(b_ids), priority="ordinary", committer="a1",
                                          digest_v=2, commit_ids=b_ids))
        sc["messages"] = [
            _commit_msg("A0", 7),
            _commit_msg("B0", 7, parent_present=idx >= 1, parent_auth_ok=idx >= 1),
            _commit_msg("B1", 8, parent_present=idx >= 2, parent_auth_ok=idx >= 2),
        ]
        add(f"missing_parent_arrival_{idx}", sc)

    # Payload decoding: the four reject conditions of application-messages.md L56-L61, and a
    # structurally valid payload whose bytes are not canonically ordered (AMB-PAYLOAD-01).
    payload_cases = {
        "ok": {},
        "noncanonical_bytes": {"payload_canonical": False},
        "sig_member": {"payload_has_sig": True},
        "unknown_member": {"payload_unknown_member": True},
        "duplicate_keys": {"payload_duplicate_keys": True},
        "id_mismatch": {"payload_id_matches": False},
    }
    for name, flags in payload_cases.items():
        sc = _base_convergence(anchor=3, base=8)
        sc["branches"] = [_branch("b1", fork=8, depth=1)]
        sc["messages"] = [_app_msg("a1", 9, ["b1"], **flags)]
        add(f"payload_{name}", sc)

    # Losing-branch dispositions: app message on losing / selected / no state.
    def losing_pair(winner_depth=2):
        return [_branch("b1", fork=7, depth=winner_depth),
                _branch("b2", fork=7, depth=1, priority="ordinary", committer="a1", digest_v=2)]

    for losing_state in ("b2", "b1", "none"):
        sc = _base_convergence(anchor=3, base=8)
        sc["branches"] = losing_pair()
        sc["messages"] = [_app_msg("a1", 8, [] if losing_state == "none" else [losing_state])]
        add(f"losing_branch_{losing_state}", sc)
    # Commits and proposals on the selected and on the losing branch; the losing branch is still
    # eligible for a later pass (live tip 9) or permanently outside the horizon (live tip 14).
    for name, winner_depth in (("eligible", 2), ("expired", 7)):
        sc = _base_convergence(anchor=3, base=8)
        sc["branches"] = losing_pair(winner_depth)
        sc["messages"] = [
            _commit_msg("b1c0", 7),
            _commit_msg("b2c0", 7),
            dict(_commit_msg("p_sel", 7, consumed_by=["b1c0"]), kind="proposal"),
            dict(_commit_msg("p_lose", 7, consumed_by=["b2c0"]), kind="proposal"),
        ]
        add(f"losing_handshake_{name}", sc)

    # Duplicate/malformed/unknown-group/own-echo/authorization/signature categories.
    for cat in ("malformed", "duplicate", "unknown_group", "own_echo", "authz_fail", "sig_fail", "future_epoch"):
        sc = _base_convergence(anchor=3, base=8)
        sc["branches"] = [_branch("b1", fork=8, depth=1)]
        msg = _app_msg("m1", 9, ["b1"])
        if cat == "malformed":
            msg["malformed"] = True
        elif cat == "duplicate":
            msg["duplicate"] = True
        elif cat == "unknown_group":
            msg["group_known"] = False
        elif cat == "own_echo":
            msg["own_echo"] = True
        elif cat == "authz_fail":
            msg = _commit_msg("m1", 8, authz_ok=False)
        elif cat == "sig_fail":
            msg = _commit_msg("m1", 8, sender_sig_ok=False)
        elif cat == "future_epoch":
            msg = _app_msg("m1", 12, [])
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

    # Fork epoch is the divergence epoch (convergence.md L236). b1 diverged at epoch 6 and is inside the
    # two-commit horizon; its shared canonical prefix reaches back to epoch 2 (`prefix_min_epoch`, which has
    # no meaning upstream and is ignored). The M-02 defect fixture measures the horizon from that prefix
    # minimum, drops b1 and selects b2.
    sc = _base_convergence(anchor=2, base=8)
    sc["policy"] = {"max_rewind_commits": 2}
    b1 = _branch("b1", fork=6, depth=3)
    b1["prefix_min_epoch"] = 2
    sc["branches"] = [b1, _branch("b2", fork=7, depth=2, priority="ordinary", committer="a1", digest_v=2)]
    sc["messages"] = [_app_msg("a1", 7, ["b1"])]
    add("fork_epoch_shared_prefix_boundary", sc)

    # Epoch-translated copies: the rules depend only on epoch differences, so shifting every epoch of
    # a convergence case must not change any outcome.
    for src in [c for c in cases if c["case_id"].startswith(("horizon_rewind_", "app_window_", "losing_handshake_"))]:
        cases.append({"case_id": f"shift_3_{src['case_id']}", "scenario": _shift_epochs(src["scenario"], 3)})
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
    reject_flags = (None, None, None, ("payload_has_sig", True), ("payload_unknown_member", True),
                    ("payload_duplicate_keys", True), ("payload_id_matches", False))
    for i in range(count):
        nxt = _lcg(seed + i)
        base = 5 + nxt(5)
        anchor = nxt(base)
        sc = _base_convergence(anchor=anchor, base=base)
        sc["policy"] = {"max_rewind_commits": 1 + nxt(5)}
        nb = 1 + nxt(3)
        for b in range(nb):
            fork = max(0, base - nxt(6))
            depth = 1 + nxt(4)
            prio = "privileged" if nxt(2) == 0 else "ordinary"
            committer = ["a0", "a1", "a2"][nxt(3)]
            ws = []
            for w in range(nxt(3)):
                ws.append(_witness(f"w{b}_{w}", ["a0", "a1", "a2"][nxt(3)], fork + 1 + nxt(depth),
                                   valid=nxt(3) != 0))
            sc["branches"].append(_branch(f"b{b}", fork=fork, depth=depth, priority=prio,
                                          committer=committer, digest_v=1 + nxt(9), witnesses=ws))
        used = set()
        for m in range(nxt(5)):
            br = sc["branches"][nxt(nb)]
            depth = br["tip_epoch"] - br["fork_epoch"]
            pick = nxt(3)
            if pick == 0:
                msg = _app_msg(f"a{m}", br["fork_epoch"] + 1 + nxt(depth), [br["id"]] if nxt(5) != 0 else [],
                               payload_canonical=nxt(2) == 0)
                flag = reject_flags[nxt(len(reject_flags))]
                if flag:
                    msg[flag[0]] = flag[1]
            else:
                ci = nxt(depth)
                cid = br["commits"][ci]["id"]
                flags = {"parent_present": nxt(4) != 0, "sender_sig_ok": nxt(4) != 0, "authz_ok": nxt(4) != 0}
                flags["parent_auth_ok"] = flags["parent_present"]
                if pick == 1:
                    if cid in used:
                        continue
                    used.add(cid)
                    msg = _commit_msg(cid, br["fork_epoch"] + ci, **flags)
                else:
                    msg = dict(_commit_msg(f"p{m}", br["fork_epoch"] + ci, consumed_by=[cid], **flags), kind="proposal")
            sc["messages"].append(msg)
        out.append({"case_id": f"fuzz_seed_{seed}_case_{i}", "scenario": sc})
    return out


def obligation_cases():
    out = []
    for oc in OBLIGATION_CASES_MOD.build_obligation_cases():
        out.append({
            "case_id": oc["case_id"],
            "scenario": oc["scenario"],
            "obligation_ids": list(oc["obligation_ids"]),
            "family": oc["family"],
            "rule": oc["rule"],
            "expected_outcome": oc["expected_outcome"],
        })
    return out


def build_corpus(seed=0, count=100):
    base = boundary_cases()
    cases = list(base)
    if len(cases) < count:
        cases += fuzz_cases(seed=seed, count=count - len(cases))
    cases = cases[:max(count, len(base))]
    cases += obligation_cases()
    records = []
    for c in cases:
        sc = pseudonymize_scenario(c["scenario"])
        res = REF.process(sc)
        rec = {
            "case_id": c["case_id"],
            "seed": seed,
            "scenario": sc,
            "expected_projection_digest": res["projection_digest"],
            "classification_hint": "convergence" if not sc.get("domain") else sc.get("domain"),
        }
        if c.get("obligation_ids"):
            outcome = (res.get("dispositions") or {}).get("case")
            if outcome != c.get("expected_outcome"):
                raise ValueError(
                    f"obligation case {c['case_id']}: oracle outcome {outcome!r} != expected {c.get('expected_outcome')!r}")
            rec["obligation_ids"] = list(c["obligation_ids"])
            rec["family"] = c["family"]
            rec["rule"] = c["rule"]
            rec["expected_outcome"] = c["expected_outcome"]
        records.append(rec)
    corpus_digest = digest(records)
    return {
        "schema_version": 2,
        "generator_version": GENERATOR_VERSION,
        "seed": seed,
        "count": len(records),
        "corpus_digest": corpus_digest,
        "cases": records,
    }
