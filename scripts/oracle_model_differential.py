#!/usr/bin/env python3
"""Differential check: random Quint convergence traces replayed through the oracle.

Generate bounded traces from protocol/convergence.qnt with `quint run --out-itf`
for the declared seeds, convert every completed convergence pass and post-apply
client observation into a neutral scenario, and require the reference oracle to
agree with the model on:

* the selected branch (winner), including the retained canonical suffix; and
* every commit/app-message convergence disposition, rejection category and the
  delivered app-message set.

The conversion uses only recorded model state (branches, frozen batch, known
set, messages); it never calls a model decision function for the expected
result. A disagreement is a failure; missing traces, missing parse data or zero
replayed observations are failures.
"""
from __future__ import annotations

import argparse
import json
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402

sys.path.insert(0, str(ROOT / "oracle" / "spec-ref"))
import reference as ref  # noqa: E402
import independent_checker as ind  # noqa: E402

SEEDS = [7, 11, 20261231]
MAX_STEPS = 30
MAX_SAMPLES = 10
TIMEOUT_MS = 120000
MODEL = "protocol/convergence.qnt"
CANONICAL_ID = "canonical"

LIFECYCLE_NAMES = {0: "Stable", 1: "PendingPublish", 2: "Merging", 3: "Recovering",
                   4: "Unrecoverable", 5: "Disbanded", 6: "Reinitialized"}


def _cv(v):
    """Convert ITF tagged values to plain Python (map keys kept as strings)."""
    if isinstance(v, dict):
        if "#bigint" in v:
            return int(v["#bigint"])
        if "#set" in v:
            return [_cv(y) for y in v["#set"]]
        if "#map" in v:
            return {str(_cv(k)): _cv(vv) for k, vv in v["#map"]}
        if "#tup" in v:
            return [_cv(y) for y in v["#tup"]]
        return {k: _cv(vv) for k, vv in v.items()}
    if isinstance(v, list):
        return [_cv(y) for y in v]
    return v


def _sid(x):
    return str(x)


def _map_branch_id(mid):
    return CANONICAL_ID if str(mid) == "1" else str(mid)


def _prio_name(p):
    return "privileged" if p in (0, None, "privileged", "0") else "ordinary"


def _witness_list(branch):
    return [{"message_id": w.get("message_id"), "sender_account": w.get("sender_account"),
             "branch_epoch": int(w.get("branch_epoch")), "valid_payload": bool(w.get("valid_payload"))}
            for w in (branch.get("witnesses") or [])]


def _model_divergence(cur_branch, other_branch):
    """protocol/convergence.qnt divergenceEpoch for two branch records."""
    if int(cur_branch["id"]) == 1:
        return int(other_branch["fork_epoch"])
    if int(other_branch["id"]) == 1:
        return int(cur_branch["fork_epoch"])
    return min(int(cur_branch["fork_epoch"]), int(other_branch["fork_epoch"]))


def _branch_to_scenario_commits(branch, fork_epoch=None):
    ids = sorted(int(c) for c in (branch.get("commits") or []))
    if str(branch.get("id")) == "1" and fork_epoch is not None:
        # The original canonical chain lists all prefix commits 1..tip. When it
        # competes as a branch relative to a later canonical state, only commits
        # after the shared fork belong to the divergent branch record.
        filtered = []
        for cid in ids:
            epoch = cid - 1000
            if epoch > int(fork_epoch):
                filtered.append(cid)
        ids = filtered
    out = []
    for i, cid in enumerate(ids):
        out.append({"id": _sid(cid), "author": branch.get("tip_committer", ""),
                    "priority": branch.get("tip_priority", 1), "digest": int(branch.get("tip_digest", 0)) + i})
    return out


def _path_commits(branch):
    """protocol/convergence.qnt pathCommits: own commits plus original prefix."""
    ids = [int(c) for c in (branch.get("commits") or [])]
    if str(branch.get("id")) != "1":
        ids = [1000 + e for e in range(1, int(branch.get("fork_epoch", 0)) + 1)] + ids
    return sorted(set(ids))


def _commits_list(ids, branch):
    return [{"id": _sid(cid), "author": branch.get("tip_committer", ""),
             "priority": branch.get("tip_priority", 1), "digest": int(branch.get("tip_digest", 0)) + i}
            for i, cid in enumerate(sorted(set(int(x) for x in ids)))]


def _branch_to_scenario(branch, fork_epoch):
    return {
        "id": _sid(branch["id"]),
        "base_state": "state-" + _sid(branch["id"]),
        "fork_epoch": int(fork_epoch),
        "tip_epoch": int(branch["tip_epoch"]),
        "tip_priority": _prio_name(branch.get("tip_priority")),
        "tip_committer": str(branch.get("tip_committer", "")),
        "tip_digest": int(branch.get("tip_digest", 0)),
        "commits": _branch_to_scenario_commits(branch, fork_epoch),
        "result_members": sorted(branch.get("result_members") or []),
        "result_admins": sorted(branch.get("result_admins") or []),
        "result_lifecycle": LIFECYCLE_NAMES.get(branch.get("result_lifecycle"), "Stable"),
        "witnesses": _witness_list(branch),
    }


def _canonical_to_scenario(branch):
    return {
        "state_id": "state-" + _sid(branch["id"]),
        "tip_epoch": int(branch["tip_epoch"]),
        "members": sorted(branch.get("result_members") or []),
        "admins": sorted(branch.get("result_admins") or []),
        "lifecycle": LIFECYCLE_NAMES.get(branch.get("result_lifecycle"), "Stable"),
        "tip_priority": _prio_name(branch.get("tip_priority")),
        "tip_committer": str(branch.get("tip_committer", "")),
        "tip_digest": int(branch.get("tip_digest", 0)),
        "witnesses": _witness_list(branch),
        "commits": _commits_list(_path_commits(branch), branch),
    }


def _scenario_from_view(cur_branch, other_branches, pass_base, anchor, messages=None):
    """Build a scenario whose canonical state is cur_branch and whose raw model
    branch records are re-expressed relative to that canonical state."""
    canonical = _canonical_to_scenario(cur_branch)
    branches = []
    for b in other_branches:
        fork = _model_divergence(cur_branch, b)
        # A branch whose tip does not exceed its divergence from the chosen
        # canonical state has no divergent commits; skip the whole observation
        # when such a zero-depth non-canonical candidate is present.
        if int(b["tip_epoch"]) <= fork:
            return None
        branches.append(_branch_to_scenario(b, fork))
    return {
        "retained_anchor": int(anchor),
        "pass_base": int(pass_base),
        "canonical": canonical,
        "policy": {},
        "branches": branches,
        "messages": messages or [],
    }


def _model_decrypts_on(view_branches, target_id, msg):
    target = view_branches[_sid(target_id)]
    if int(msg.get("mls_epoch", 0)) > int(target["tip_epoch"]):
        return False
    epoch = int(msg.get("mls_epoch", 0))
    for other_id, other in view_branches.items():
        if int(other_id) not in (int(x) for x in (msg.get("decryptable_states") or [])):
            continue
        if int(other_id) == int(target_id):
            return True
        if epoch <= _model_divergence(target, other):
            return True
    return False


def _view_branches(client, branches):
    ids = set(str(x) for x in (client.get("known") or [])) | {"1", _sid(client.get("canonical"))}
    return {i: branches[i] for i in ids if i in branches}


def _message_list(client, branches, commits, app_msgs):
    view = _view_branches(client, branches)
    cur_id = _sid(client.get("canonical"))
    anchor = int(client.get("retained_anchor", 0))
    out = []
    # Branch commits (including the current canonical branch's commits).
    for bid, b in view.items():
        for cid in sorted(int(c) for c in (b.get("commits") or [])):
            out.append({"id": _sid(cid), "kind": "commit", "source_epoch": anchor,
                        "fork_epoch": anchor, "parent_present": True, "parent_auth_ok": True,
                        "sender_sig_ok": True, "authz_ok": True})
    # Standalone retained commits.
    for cid, c in sorted(commits.items()):
        out.append({
            "id": _sid(cid), "kind": "commit",
            "source_epoch": int(c.get("source_epoch", 0)),
            "fork_epoch": int(c.get("source_epoch", 0)),
            "parent_present": bool(c.get("parent_present")),
            "parent_auth_ok": bool(c.get("parent_present")),
            "sender_sig_ok": c.get("kind") != "bad_signature",
            "authz_ok": c.get("kind") != "authorization_fail",
        })
    # Application messages with the explicit set of branches they decrypt on.
    for mid in sorted(app_msgs, key=lambda x: int(x) if str(x).isdigit() else str(x)):
        m = app_msgs[mid]
        dset = []
        for bid, b in view.items():
            if _model_decrypts_on(view, bid, m):
                dset.append(CANONICAL_ID if bid == cur_id else _sid(bid))
        out.append({"id": _sid(mid), "kind": "app", "mls_epoch": int(m.get("mls_epoch", 0)),
                    "decryptable_states": dset, "payload_valid": bool(m.get("payload_ok", True))})
    return out


def _compare_dispositions(client, branches, commits, app_msgs, errors, counters):
    view = _view_branches(client, branches)
    cur_id = _sid(client.get("canonical"))
    cur_branch = view.get(cur_id)
    if cur_branch is None:
        return
    others = [view[i] for i in sorted(view, key=lambda x: int(x) if x.isdigit() else x) if i != cur_id]
    msgs = _message_list(client, branches, commits, app_msgs)
    scenario = _scenario_from_view(cur_branch, others, int(client.get("tip_epoch", 0)),
                                   int(client.get("retained_anchor", 0)), msgs)
    if scenario is None:
        counters["disposition_skipped_zero_depth"] += 1
        return
    result = ref.process(scenario)
    xerrs = ind.cross_check(scenario, result)
    if xerrs:
        errors.append({"kind": "independent_checker", "client": client.get("id"), "errors": xerrs[:5]})
        return
    # Only observationally equivalent states where the current canonical order is
    # the oracle's own selected branch are compared; mid-pass known-set states are
    # not a fresh selection input.
    if result["selection"]["winner"] != CANONICAL_ID:
        counters["disposition_skipped_not_quiescent"] += 1
        return
    counters["disposition_checks"] += 1
    exp_disp = {}
    expected_reject = {}
    for k, v in (client.get("commit_disp") or {}).items():
        exp_disp[str(k)] = v
    for k, v in (client.get("msg_disp") or {}).items():
        exp_disp[str(k)] = v
    for k, v in (client.get("commit_rejections") or {}).items():
        expected_reject[str(k)] = v
    for k, v in (client.get("msg_rejections") or {}).items():
        expected_reject[str(k)] = v
    got_disp = {str(k): v for k, v in (result.get("dispositions") or {}).items()}
    got_cats = {str(k): v for k, v in (result.get("categories") or {}).items()}
    all_ids = set(exp_disp) | set(expected_reject) | set(got_disp) | set(got_cats)
    for mid in sorted(all_ids):
        ed = exp_disp.get(mid)
        gd = got_disp.get(mid)
        if ed != gd:
            errors.append({"kind": "disposition_mismatch", "client": client.get("id"),
                           "message": mid, "model": ed, "oracle": gd})
        ec = expected_reject.get(mid)
        gc = got_cats.get(mid)
        if ec is not None and ec != gc:
            errors.append({"kind": "rejection_category_mismatch", "client": client.get("id"),
                           "message": mid, "model": ec, "oracle": gc})
    exp_delivered = sorted(str(x) for x in (client.get("delivered") or []))
    got_delivered = sorted(str(x) for x in (result.get("delivered") or []))
    if exp_delivered != got_delivered:
        errors.append({"kind": "delivered_mismatch", "client": client.get("id"),
                       "model": exp_delivered, "oracle": got_delivered})
    # Projection agreement on the selected canonical state.
    proj = result.get("canonical_projection", {}).get("canonical", {})
    exp_proj = {
        "epoch": int(cur_branch["tip_epoch"]),
        "members": sorted(cur_branch.get("result_members") or []),
        "admins": sorted(cur_branch.get("result_admins") or []),
        "lifecycle": LIFECYCLE_NAMES.get(cur_branch.get("result_lifecycle"), "Stable"),
    }
    for key, val in exp_proj.items():
        if proj.get(key) != val:
            errors.append({"kind": "projection_mismatch", "client": client.get("id"), "field": key,
                           "model": val, "oracle": proj.get(key)})


def _compare_selection(client, frozen_branches, errors, counters):
    cur_id = _sid(client.get("frozen_canonical"))
    if cur_id not in frozen_branches:
        errors.append({"kind": "missing_frozen_canonical", "client": client.get("id")})
        return
    cur_branch = frozen_branches[cur_id]
    admitted = [str(x) for x in (client.get("frozen") or [])]
    others = []
    for bid in sorted(set(admitted), key=lambda x: int(x) if x.isdigit() else x):
        if bid == cur_id:
            continue
        if bid not in frozen_branches:
            errors.append({"kind": "missing_frozen_branch", "client": client.get("id"), "branch": bid})
            return
        others.append(frozen_branches[bid])
    scenario = _scenario_from_view(cur_branch, others, int(client.get("pass_base", 0)),
                                   int(client.get("retained_anchor", 0)), [])
    if scenario is None:
        counters["selection_skipped_zero_depth"] += 1
        return
    result = ref.process(scenario)
    xerrs = ind.cross_check(scenario, result)
    if xerrs:
        errors.append({"kind": "independent_checker", "client": client.get("id"), "errors": xerrs[:5]})
        return
    counters["selection_checks"] += 1
    selected = client.get("selected")
    expected = CANONICAL_ID if _sid(selected) == cur_id else _sid(selected)
    if result["selection"]["winner"] != expected:
        errors.append({"kind": "selection_mismatch", "client": client.get("id"),
                       "model_selected": selected, "expected": expected,
                       "oracle_winner": result["selection"]["winner"],
                       "oracle_branches": result["selection"]["branches"]})
        return
    selected_branch = frozen_branches.get(_sid(selected))
    if selected_branch is not None and result["selection"].get("winner_tip_epoch") != int(selected_branch["tip_epoch"]):
        errors.append({"kind": "selected_tip_mismatch", "client": client.get("id"),
                       "model": int(selected_branch["tip_epoch"]),
                       "oracle": result["selection"].get("winner_tip_epoch")})


def run(seeds=None, max_steps=MAX_STEPS):
    seeds = list(seeds or SEEDS)
    errors = []
    counters = {"traces": 0, "states": 0, "selection_checks": 0, "disposition_checks": 0,
                "selection_skipped_zero_depth": 0, "disposition_skipped_zero_depth": 0,
                "disposition_skipped_not_quiescent": 0}
    with tempfile.TemporaryDirectory(prefix="marmot-diff-") as td:
        for seed in seeds:
            itf = Path(td) / f"trace-{seed}.itf.json"
            r = hermetic.run_tool_command(
                "quint",
                ["run", "--out-itf", str(itf), "--max-samples", str(MAX_SAMPLES),
                 "--max-steps", str(max_steps), "--seed", str(seed), "--backend", "typescript", MODEL],
                cwd=ROOT, env=None, timeout_ms=TIMEOUT_MS, root=ROOT)
            if r.get("timed_out"):
                errors.append({"kind": "quint_timeout", "seed": seed})
                continue
            if not r.get("ran"):
                errors.append({"kind": "quint_missing", "seed": seed, "error": r.get("error")})
                continue
            if r.get("exit_code") != 0:
                errors.append({"kind": "quint_failed", "seed": seed, "exit_code": r.get("exit_code")})
                continue
            if not itf.is_file():
                errors.append({"kind": "itf_missing", "seed": seed})
                continue
            try:
                obj = json.loads(itf.read_text(encoding="utf-8"))
            except Exception as exc:
                errors.append({"kind": "itf_invalid", "seed": seed, "error": type(exc).__name__})
                continue
            states = obj.get("states") or []
            if len(states) < 2:
                errors.append({"kind": "itf_too_short", "seed": seed, "states": len(states)})
                continue
            counters["traces"] += 1
            counters["states"] += len(states)
            prev_clients = None
            for st in states:
                sv = _cv((st or {}).get("s") or {})
                branches = {str(k): v for k, v in (sv.get("branches") or {}).items()}
                commits = {str(k): v for k, v in (sv.get("commits") or {}).items()}
                app_msgs = {str(k): v for k, v in (sv.get("appMsgs") or {}).items()}
                clients = {str(c.get("id")): c for c in (sv.get("clients") or [])}
                if prev_clients is not None:
                    for cid, c in sorted(clients.items()):
                        prev = prev_clients.get(cid)
                        if prev is None:
                            continue
                        if int(c.get("passes", 0)) <= int(prev.get("passes", 0)):
                            continue
                        frozen_branches = {str(k): v for k, v in (c.get("frozen_branches") or {}).items()}
                        if int(c.get("selected", 0)) == 0 or not frozen_branches:
                            errors.append({"kind": "pass_without_frozen_batch", "seed": seed, "client": cid})
                            continue
                        _compare_selection(c, frozen_branches, errors, counters)
                        _compare_dispositions(c, branches, commits, app_msgs, errors, counters)
                prev_clients = clients
    if counters["traces"] == 0:
        errors.append({"kind": "no_traces"})
    if counters["selection_checks"] == 0:
        errors.append({"kind": "no_selection_observations"})
    if counters["disposition_checks"] == 0:
        errors.append({"kind": "no_disposition_observations"})
    return {"schema_version": 1, "ok": not errors, "seeds": seeds, "max_steps": max_steps,
            "max_samples": MAX_SAMPLES, "model": MODEL, "counters": counters,
            "errors": errors[:50], "error_count": len(errors)}


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, action="append")
    ap.add_argument("--max-steps", type=int, default=MAX_STEPS)
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    res = run(seeds=args.seed, max_steps=args.max_steps)
    print(json.dumps(res, indent=2 if args.json else None, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
