#!/usr/bin/env python3
"""Test-only implementation defect modes for adapter conformance tests.

Each mode converts a conforming model-derived trace into a schema-valid
failure artifact representing a known implementation defect. Defect modes are
never enabled in production or the shared conforming corpus.
"""
from __future__ import annotations

import copy
import hashlib
import importlib.util
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
ORACLE_DIR = ROOT / "oracle" / "spec-ref"


def _load_ref():
    path = ORACLE_DIR / "reference.py"
    spec = importlib.util.spec_from_file_location("marmot_defect_reference", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


REF = _load_ref()


def _digest(obj):
    return hashlib.sha256(json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=True).encode()).hexdigest()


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


def _apply_buggy_result(trace, buggy_result):
    trace = copy.deepcopy(trace)
    obs = _expected_observations(buggy_result)
    idx = max(i for i, ev in enumerate(trace["events"]) if ev.get("observation_status") == "observed")
    ev = trace["events"][idx]
    ev["observations"] = obs
    ev["post_state_digest"] = buggy_result["projection_digest"]
    fs = trace["final_state"]
    fs["canonical_projection"] = copy.deepcopy(buggy_result["canonical_projection"])
    fs["state_digest"] = buggy_result["projection_digest"]
    fs["dispositions"] = obs["dispositions"]
    fs["delivered"] = copy.deepcopy(buggy_result.get("delivered", []))
    fs["invalidated"] = copy.deepcopy(buggy_result.get("invalidated", []))
    fs["stale"] = copy.deepcopy(buggy_result.get("stale", []))
    fs["deferred"] = copy.deepcopy(buggy_result.get("deferred", []))
    return trace


def _last_obs(trace):
    idx = max(i for i, ev in enumerate(trace["events"]) if ev.get("observation_status") == "observed")
    return idx, trace["events"][idx]


def _mutate_disposition(trace, msg_id, new_disp, new_event_type=None, category=None):
    trace = copy.deepcopy(trace)
    idx, ev = _last_obs(trace)
    obs = ev["observations"]
    old = obs["dispositions"].get(str(msg_id))
    if old is None:
        return trace
    obs["dispositions"][str(msg_id)] = new_disp
    for key, val in (("delivered", "accepted"), ("invalidated", "invalidated"), ("stale", "stale"), ("deferred", "deferred")):
        lst = [str(x) for x in obs.get(key, [])]
        if val == old and str(msg_id) in lst:
            obs[key] = [x for x in obs[key] if str(x) != str(msg_id)]
        if val == new_disp and str(msg_id) not in [str(x) for x in obs.get(key, [])]:
            obs.setdefault(key, []).append(msg_id)
    for rec in obs.get("event_records", []):
        if str(rec.get("message_id")) == str(msg_id) and "type" in rec:
            if new_event_type:
                rec["type"] = new_event_type
            if category:
                rec["category"] = category
    fs = trace["final_state"]
    fs["dispositions"][str(msg_id)] = new_disp
    for key, val in (("delivered", "accepted"), ("invalidated", "invalidated"), ("stale", "stale"), ("deferred", "deferred")):
        if val == old:
            fs[key] = [x for x in fs.get(key, []) if str(x) != str(msg_id)]
        if val == new_disp and val != old:
            if str(msg_id) not in [str(x) for x in fs.get(key, [])]:
                fs.setdefault(key, []).append(msg_id)
    # keep final canonical projection dispositions in sync with actual buggy observation
    proj_disp = dict((fs["canonical_projection"].get("dispositions") or {}))
    if str(msg_id) in proj_disp:
        proj_disp[str(msg_id)] = new_disp
        fs["canonical_projection"]["dispositions"] = proj_disp
    events = fs["canonical_projection"].get("events")
    if isinstance(events, list):
        for rec in events:
            if str(rec.get("message_id")) == str(msg_id):
                if new_event_type:
                    rec["type"] = new_event_type
                if category:
                    rec["category"] = category
    return trace


def _replace_event_result_fields(trace, mutator):
    trace = copy.deepcopy(trace)
    idx, ev = _last_obs(trace)
    obs = ev["observations"]
    mutator(obs)
    fs = trace["final_state"]
    # mirror domain projection events/outcomes and dispositions
    proj = fs["canonical_projection"]
    if "domain_events" in proj and "event_records" in obs:
        proj["domain_events"] = copy.deepcopy(obs["event_records"])
    if "events" in proj and "event_records" in obs:
        proj["events"] = copy.deepcopy(obs["event_records"])
    if "dispositions" in obs:
        fs["dispositions"] = copy.deepcopy(obs["dispositions"])
        proj["dispositions"] = copy.deepcopy(obs["dispositions"])
    # mirror classification/outcome fields into canonical projection if present
    for key in ("classification", "presented", "disposition", "category", "accepted", "reason",
                "valid", "install_valid", "lifecycle", "observable", "observed", "terminal"):
        if key in obs and key in proj:
            proj[key] = copy.deepcopy(obs[key])
    return trace


def apply_defect_mode(trace, defect_mode, scenario=None, variant_selection=None):
    if not defect_mode:
        return trace
    sc = scenario if scenario is not None else None
    vsel = dict(trace["header"].get("variant_selection") or {})
    if variant_selection:
        vsel.update(variant_selection)

    if defect_mode == "M-03":
        _, ev = _last_obs(trace)
        disp = ev["observations"].get("dispositions", {})
        inv = [k for k, v in disp.items() if v == "invalidated"]
        if not inv:
            return trace
        return _mutate_disposition(trace, inv[0], "deferred", new_event_type="app_deferred", category="losing_branch_deferred")

    if defect_mode == "M-02":
        # Defect: the horizon is measured from the minimum epoch of the shared canonical prefix
        # instead of the divergence epoch (convergence.md L236), so a branch that diverged inside
        # the horizon is wrongly dropped and another branch is selected.
        if sc is None:
            raise ValueError("scenario required for defect mode " + defect_mode)
        policy = dict(REF.DEFAULT_POLICY, **(sc.get("policy") or {}))
        base = sc.get("pass_base", (sc.get("canonical") or {}).get("tip_epoch", 0))
        buggy_sc = copy.deepcopy(sc)
        buggy_sc["branches"] = [b for b in buggy_sc.get("branches") or []
                                if base - b.get("prefix_min_epoch", b["fork_epoch"]) <= policy["max_rewind_commits"]]
        if len(buggy_sc["branches"]) == len(sc.get("branches") or []):
            return trace
        return _apply_buggy_result(trace, REF.process(buggy_sc, vsel or None))

    if defect_mode == "M-10":
        # Defect: the delivery window is measured from the pre-apply canonical tip instead of the
        # selected branch's tip (retained-history.md L76; convergence.md L383-L390), so an app
        # message that is stale under the selected tip is delivered.
        _, ev = _last_obs(trace)
        stale_ids = [k for k, v in ev["observations"].get("dispositions", {}).items() if v == "stale"]
        if not stale_ids:
            return trace
        return _mutate_disposition(trace, stale_ids[0], "accepted", new_event_type="app_delivered",
                                   category="pre_apply_tip_window")

    if defect_mode == "M-01":
        msgs = [m for m in (sc or {}).get("messages", []) if m.get("kind") == "commit" and (not m.get("parent_present", True) or not m.get("parent_auth_ok", True))]
        if not msgs:
            # fall back to any deferred message in observations
            _, ev = _last_obs(trace)
            deferred_ids = [k for k, v in ev["observations"].get("dispositions", {}).items() if v == "deferred"]
            if not deferred_ids:
                return trace
            mid = deferred_ids[0]
        else:
            mid = msgs[0]["id"]
        return _mutate_disposition(trace, mid, "invalidated", new_event_type="input_invalidated", category="invalidated_terminal")

    if defect_mode == "M-04":
        _, ev = _last_obs(trace)
        stale_ids = [k for k, v in ev["observations"].get("dispositions", {}).items() if v == "stale"]
        if not stale_ids:
            return trace
        return _mutate_disposition(trace, stale_ids[0], "invalidated", new_event_type="app_invalidated", category="BeyondAnchor")

    if defect_mode == "M-05":
        def mut(obs):
            for k, v in list(obs.get("dispositions", {}).items()):
                if v == "deferred":
                    obs["dispositions"][k] = "stale"
            for rec in obs.get("event_records", []):
                if rec.get("type") == "deferred_reclass":
                    rec["disposition"] = "stale"
                    rec["category"] = "deferred_expired"
        return _replace_event_result_fields(trace, mut)

    if defect_mode == "M-06":
        def mut(obs):
            obs["event_records"] = [{"type": "lifecycle_proposal", "accepted": True, "reason": "accepted"}]
            if "accepted" in obs:
                obs["accepted"] = True
            if "reason" in obs:
                obs["reason"] = "accepted"
        return _replace_event_result_fields(trace, mut)

    if defect_mode == "M-07":
        def mut(obs):
            obs["event_records"] = [{"type": "lifecycle_proposal", "accepted": False, "reason": "inline_required_over_rejection"}]
            if "accepted" in obs:
                obs["accepted"] = False
            if "reason" in obs:
                obs["reason"] = "inline_required_over_rejection"
        return _replace_event_result_fields(trace, mut)

    if defect_mode == "M-08":
        def mut(obs):
            recs = []
            for r in obs.get("event_records", []):
                r = dict(r)
                if r.get("type") == "lifecycle_observing":
                    r["lifecycle"] = "Stable"
                    r["observable"] = False
                    r["observed"] = False
                recs.append(r)
            obs["event_records"] = recs
            if "lifecycle" in obs:
                obs["lifecycle"] = "Stable"
            if "observable" in obs:
                obs["observable"] = False
            if "observed" in obs:
                obs["observed"] = False
        return _replace_event_result_fields(trace, mut)

    if defect_mode == "M-09":
        def mut(obs):
            obs["event_records"] = [{"type": "reinit_offer", "valid": True, "reason": "unfiltered_offer_deadline"}]
            if "valid" in obs:
                obs["valid"] = True
            if "reason" in obs:
                obs["reason"] = "unfiltered_offer_deadline"
        return _replace_event_result_fields(trace, mut)

    if defect_mode == "M-11":
        def mut(obs):
            for k, v in list(obs.get("dispositions", {}).items()):
                if v == "stale":
                    obs["dispositions"][k] = "deferred"
            for rec in obs.get("event_records", []):
                if rec.get("type") == "deferred_reclass":
                    rec["disposition"] = "deferred"
                    rec["category"] = "deferred_active"
        return _replace_event_result_fields(trace, mut)

    if defect_mode == "M-12":
        def mut(obs):
            obs["event_records"] = [{"type": "authz_commit", "accepted": True, "reason": "accepted"}]
            if "accepted" in obs:
                obs["accepted"] = True
            if "reason" in obs:
                obs["reason"] = "accepted"
        return _replace_event_result_fields(trace, mut)

    if defect_mode == "M-13":
        def mut(obs):
            obs["event_records"] = [{"type": "welcome", "disposition": "ReInitPredecessorMismatch", "install_valid": False}]
            if "disposition" in obs:
                obs["disposition"] = "ReInitPredecessorMismatch"
            if "install_valid" in obs:
                obs["install_valid"] = False
        return _replace_event_result_fields(trace, mut)

    if defect_mode in ("M-14", "C-01"):
        def mut(obs):
            obs["event_records"] = [{"type": "agents_tag", "outcome": "commentary"}]
        return _replace_event_result_fields(trace, mut)

    if defect_mode == "C-01-extra":
        def mut(obs):
            obs["event_records"] = [{"type": "agents_tag", "outcome": "ordinary"}]
        return _replace_event_result_fields(trace, mut)

    if defect_mode == "C-02":
        def mut(obs):
            obs["event_records"] = [{"type": "agents_key", "outcome": "valid_key"}]
        return _replace_event_result_fields(trace, mut)

    if defect_mode == "C-03":
        def mut(obs):
            obs["event_records"] = [{"type": "agents_setting", "outcome": "options_presented", "presented": ["claude", "codex"]}]
        return _replace_event_result_fields(trace, mut)

    if defect_mode == "P-01":
        # model finding: buggy policy allows all-self-update branch to win; represented by mutant/model result swap
        if sc is None:
            raise ValueError("scenario required for defect mode P-01")
        return _apply_buggy_result(trace, REF.process(sc, vsel))

    raise ValueError("unknown defect mode: " + defect_mode)
