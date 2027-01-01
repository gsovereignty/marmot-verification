#!/usr/bin/env python3
"""Model-based conformance replay: Quint ITF traces -> neutral schema 2.0 traces.

Exports bounded traces from protocol/convergence.qnt with `quint run --out-itf`,
converts each completed selection/disposition observation into a neutral scenario
following the mapping in conformance/scenario-ir-mapping.md, builds the neutral
schema 2.0 trace with the conformance generator, and replays it through the
trace validator. Every replay must classify as matched and agree with the model
branch selection, dispositions, delivered set and canonical projection.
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
import oracle_model_differential as omd  # noqa: E402

sys.path.insert(0, str(ROOT / "conformance" / "generators"))
sys.path.insert(0, str(ROOT / "conformance"))
import scenarios  # noqa: E402
import validate_trace as vt  # noqa: E402

SEEDS = list(omd.SEEDS)
MAX_STEPS = omd.MAX_STEPS
MAX_SAMPLES = omd.MAX_SAMPLES
TIMEOUT_MS = omd.TIMEOUT_MS
MODEL = omd.MODEL


def _pseudo(v):
    s = str(v)
    if s.startswith(("p_", "anon_", "acct_")):
        return s
    return "p_" + s.replace("/", "_").replace(":", "_")


def _replay_trace(scenario, scenario_id, seed=0):
    trace = scenarios.scenario_to_trace(scenario, scenario_id=scenario_id, seed=seed)
    res = vt.validate_trace(trace, model_path=MODEL, shrink=False)
    return trace, res


def _selection_scenario(client, frozen_branches):
    cur_id = omd._sid(client.get("frozen_canonical"))
    cur_branch = frozen_branches.get(cur_id)
    if cur_branch is None:
        return None, None
    admitted = [str(x) for x in (client.get("frozen") or [])]
    others = []
    for bid in sorted(set(admitted), key=lambda x: int(x) if x.isdigit() else x):
        if bid == cur_id:
            continue
        if bid not in frozen_branches:
            return None, None
        others.append(frozen_branches[bid])
    scenario = omd._scenario_from_view(cur_branch, others, int(client.get("pass_base", 0)),
                                       int(client.get("retained_anchor", 0)), [])
    selected = client.get("selected")
    expected = omd.CANONICAL_ID if omd._sid(selected) == cur_id else omd._sid(selected)
    return scenario, expected


def _disposition_scenario(client, branches, commits, app_msgs):
    view = omd._view_branches(client, branches)
    cur_id = omd._sid(client.get("canonical"))
    cur_branch = view.get(cur_id)
    if cur_branch is None:
        return None
    others = [view[i] for i in sorted(view, key=lambda x: int(x) if x.isdigit() else x) if i != cur_id]
    msgs = omd._message_list(client, branches, commits, app_msgs)
    return omd._scenario_from_view(cur_branch, others, int(client.get("tip_epoch", 0)),
                                   int(client.get("retained_anchor", 0)), msgs)


def run(seeds=None, max_steps=MAX_STEPS, max_samples=MAX_SAMPLES):
    seeds = list(seeds or SEEDS)
    errors = []
    counters = {"traces": 0, "states": 0, "selection_replays": 0, "disposition_replays": 0,
                "replays_matched": 0, "selection_skipped_zero_depth": 0,
                "disposition_skipped_zero_depth": 0, "disposition_skipped_not_quiescent": 0}
    with tempfile.TemporaryDirectory(prefix="marmot-model-replay-") as td:
        for seed in seeds:
            itf = Path(td) / f"trace-{seed}.itf.json"
            r = hermetic.run_tool_command(
                "quint",
                ["run", "--out-itf", str(itf), "--max-samples", str(max_samples),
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
            for si, st in enumerate(states):
                sv = omd._cv((st or {}).get("s") or {})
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
                        scenario_id = f"quint-{seed}-{si}-client-{cid}"
                        # Selection replay from the frozen batch.
                        frozen_branches = {str(k): v for k, v in (c.get("frozen_branches") or {}).items()}
                        sel_sc, expected_winner = _selection_scenario(c, frozen_branches)
                        if sel_sc is not None:
                            trace, res = _replay_trace(sel_sc, scenario_id + "-selection", seed=seed)
                            counters["selection_replays"] += 1
                            if res["classification"] != "matched" or not res.get("ok"):
                                errors.append({"kind": "selection_trace_not_matched", "scenario": scenario_id,
                                               "classification": res["classification"], "reasons": res.get("reasons", [])[:3]})
                            else:
                                counters["replays_matched"] += 1
                                winner = trace["final_state"]["canonical_projection"]["canonical"].get("selected_branch")
                                if winner != expected_winner:
                                    errors.append({"kind": "selection_mismatch", "scenario": scenario_id,
                                                   "model": expected_winner, "trace": winner})
                                selected_branch = frozen_branches.get(omd._sid(c.get("selected")))
                                if selected_branch is not None:
                                    canon = trace["final_state"]["canonical_projection"]["canonical"]
                                    expected_proj = {
                                        "epoch": int(selected_branch["tip_epoch"]),
                                        "members": sorted(_pseudo(x) for x in (selected_branch.get("result_members") or [])),
                                        "admins": sorted(_pseudo(x) for x in (selected_branch.get("result_admins") or [])),
                                        "lifecycle": omd.LIFECYCLE_NAMES.get(selected_branch.get("result_lifecycle"), "Stable"),
                                    }
                                    for key, val in expected_proj.items():
                                        if canon.get(key) != val:
                                            errors.append({"kind": "selection_projection_mismatch", "scenario": scenario_id,
                                                           "field": key, "model": val, "trace": canon.get(key)})
                        else:
                            counters["selection_skipped_zero_depth"] += 1
                        # Disposition replay from the current view.
                        disp_sc = _disposition_scenario(c, branches, commits, app_msgs)
                        if disp_sc is None:
                            counters["disposition_skipped_zero_depth"] += 1
                        else:
                            trace, res = _replay_trace(disp_sc, scenario_id + "-dispositions", seed=seed)
                            counters["disposition_replays"] += 1
                            if res["classification"] != "matched" or not res.get("ok"):
                                errors.append({"kind": "disposition_trace_not_matched", "scenario": scenario_id,
                                               "classification": res["classification"], "reasons": res.get("reasons", [])[:3]})
                            else:
                                counters["replays_matched"] += 1
                                winner = trace["final_state"]["canonical_projection"]["canonical"].get("selected_branch")
                                if winner != omd.CANONICAL_ID:
                                    counters["disposition_skipped_not_quiescent"] += 1
                                else:
                                    exp_disp = {}
                                    for k, v in (c.get("commit_disp") or {}).items():
                                        exp_disp[str(k)] = v
                                    for k, v in (c.get("msg_disp") or {}).items():
                                        exp_disp[str(k)] = v
                                    got_disp = {str(k): v for k, v in (trace["final_state"].get("dispositions") or {}).items()}
                                    for mid in sorted(set(exp_disp) | set(got_disp)):
                                        if exp_disp.get(mid) != got_disp.get(mid):
                                            errors.append({"kind": "disposition_mismatch", "scenario": scenario_id,
                                                           "message": mid, "model": exp_disp.get(mid), "trace": got_disp.get(mid)})
                                    exp_delivered = sorted(str(x) for x in (c.get("delivered") or []))
                                    got_delivered = sorted(str(x) for x in (trace["final_state"].get("delivered") or []))
                                    if exp_delivered != got_delivered:
                                        errors.append({"kind": "delivered_mismatch", "scenario": scenario_id,
                                                       "model": exp_delivered, "trace": got_delivered})
                prev_clients = clients
    if counters["traces"] == 0:
        errors.append({"kind": "no_traces"})
    if counters["replays_matched"] == 0:
        errors.append({"kind": "no_replays"})
    if counters["selection_replays"] == 0:
        errors.append({"kind": "no_selection_replays"})
    if counters["disposition_replays"] == 0:
        errors.append({"kind": "no_disposition_replays"})
    return {"schema_version": 1, "ok": not errors, "seeds": seeds, "max_steps": max_steps,
            "max_samples": max_samples, "model": MODEL, "counters": counters,
            "errors": errors[:50], "error_count": len(errors)}


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, action="append")
    ap.add_argument("--max-steps", type=int, default=MAX_STEPS)
    ap.add_argument("--max-samples", type=int, default=MAX_SAMPLES)
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    res = run(seeds=args.seed, max_steps=args.max_steps, max_samples=args.max_samples)
    print(json.dumps(res, indent=2 if args.json else None, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
