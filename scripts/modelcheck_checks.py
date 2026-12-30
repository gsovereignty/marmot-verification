#!/usr/bin/env python3
# RETIRED legacy entrypoint; kept only for historical reference.
import json as _json, sys as _sys
if __name__ == "__main__":
    _msg = {"ok": False, "status": "retired", "script": "scripts/modelcheck_checks.py", "replacement": "scripts/invariant_checks.py + scripts/generate_tla.py --check",
            "error": "This legacy v1 entrypoint is retired and is not authoritative evidence; use scripts/invariant_checks.py + scripts/generate_tla.py --check."}
    if "--json" in _sys.argv:
        print(_json.dumps(_msg, sort_keys=True))
    else:
        print("RETIRED: " + _msg["error"], file=_sys.stderr)
    raise SystemExit(2)
"""TLC and Apalache bounded model-checking adapter. Read-only.

Runs:
  --checker tlc        TLC exhaustive-finite checks for every TLC model in
                       tla/cfg/bounds.yaml
  --checker apalache   Apalache bounded symbolic checks for every model with
                       apalache_length > 0
  --checker liveness   paired fair/unfair TLC conditional-liveness checks

All scratch files live in a temporary directory outside the repository and are
removed before returning. Output is one deterministic JSON object with exact
explored state counts, declared bounds, reduction soundness notes and outcomes.
Timeouts, missing markers, truncated exploration, missing tools and bound
exhaustion never pass.
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402

STATE_RE = re.compile(r"([\d,]+)\s+states generated,\s+([\d,]+)\s+distinct states found")
QUEUE_RE = re.compile(r"([\d,]+)\s+states left on queue")
DEPTH_RE = re.compile(r"depth of the complete state graph search is\s+(\d+)")
APALACHE_STEP_RE = re.compile(r"\bState\s+(\d+):")
APALACHE_OUTCOME_RE = re.compile(r"The outcome is:\s+(\w+)")


def _parse_int(text: str) -> int:
    return int(text.replace(",", ""))


def _temp_base(root: Path) -> str:
    base = "/tmp"
    tmp = tempfile.gettempdir()
    try:
        Path(tmp).resolve().relative_to(Path(root).resolve())
        return base
    except Exception:
        return tmp if Path(tmp).exists() else base


def _parse_tlc(stdout: str, stderr: str):
    log = (stdout or "") + "\n" + (stderr or "")
    matches = STATE_RE.findall(log)
    generated = distinct = None
    if matches:
        g, d = matches[-1]
        generated = _parse_int(g)
        distinct = _parse_int(d)
    qm = QUEUE_RE.findall(log)
    left = _parse_int(qm[-1]) if qm else None
    dm = DEPTH_RE.findall(log)
    depth = int(dm[-1]) if dm else None
    no_error = ("No error has been found" in log) or ("Model checking completed" in log)
    temporal_violated = "Temporal properties were violated" in log
    invariant_violated = ("is violated" in log) and not temporal_violated
    has_error = ("Error:" in log) or ("Parsing or semantic analysis failed" in log)
    return {
        "states_generated": generated,
        "distinct_states": distinct,
        "states_left_on_queue": left,
        "depth": depth,
        "no_error_marker": no_error,
        "temporal_violated": temporal_violated,
        "invariant_violated": invariant_violated,
        "error_marker": has_error,
    }


def _parse_apalache(stdout: str, stderr: str):
    log = (stdout or "") + "\n" + (stderr or "")
    steps = [int(x) for x in APALACHE_STEP_RE.findall(log)]
    outcomes = APALACHE_OUTCOME_RE.findall(log)
    outcome_marker = outcomes[-1] if outcomes else None
    ok_marker = "EXITCODE: OK" in log
    no_error_text = ("Checker reports no error up to computation length" in log)
    has_error = ("Error:" in log) or ("EXITCODE: ERROR" in log) or ("The outcome is: Error" in log)
    return {
        "outcome_marker": outcome_marker,
        "exitcode_ok_marker": ok_marker,
        "no_error_text_marker": no_error_text,
        "max_symbolic_step": max(steps) if steps else None,
        "error_marker": has_error,
        "counterexample_marker": ("Counterexample" in log) or ("The outcome is: Error" in log),
    }


def _base_meta(meta: dict):
    return {
        "slice": meta.get("slice"),
        "draft": bool(meta.get("draft")),
        "model": meta.get("model"),
        "generated_tla": meta.get("generated_tla"),
        "config": meta.get("config"),
        "checker": meta.get("checker"),
        "constants": meta.get("constants") or {},
        "bounds": dict(meta.get("bounds") or {}),
        "timeout_ms": meta.get("timeout_ms"),
        "fairness": meta.get("fairness"),
        "abstraction_soundness_note": meta.get("abstraction_soundness_note"),
        "bounds_reduction": meta.get("bounds_reduction"),
        "property_ids": list(meta.get("property_ids") or []),
    }


def _run_tlc_safety(root: Path, name: str, meta: dict, java_ok: bool, tlc_path: Path, timeout_ms: int):
    out = _base_meta(meta)
    out.update({
        "kind": "tlc-exhaustive-finite",
        "mode": meta.get("tlc"),
        "universal_claim": False,
        "bounded_evidence": True,
        "explored_states": {"states_generated": None, "distinct_states": None,
                            "depth": None, "states_left_on_queue": None},
        "outcome": "failed",
        "exit_code": None,
        "failure_reason": None,
    })
    if not java_ok or tlc_path is None:
        out["outcome"] = "unsupported"
        out["failure_reason"] = "required tool java/tlc unavailable"
        return out
    bounds = meta.get("bounds") or {}
    max_depth = int(bounds.get("max_depth", 30) or 30)
    max_states = int(bounds.get("max_states", 200000) or 200000)
    tla_rel = meta.get("generated_tla") or ""
    cfg_rel = meta.get("config") or ""
    tla_src = root / tla_rel
    cfg_src = root / cfg_rel
    support = root / "tla" / "support"
    if not tla_src.is_file() or not cfg_src.is_file():
        out["failure_reason"] = "model or config file missing"
        return out
    with tempfile.TemporaryDirectory(prefix="marmot-tlc-", dir=_temp_base(root)) as td:
        td = Path(td)
        shutil.copyfile(tla_src, td / (name + ".tla"))
        shutil.copyfile(cfg_src, td / "model.cfg")
        for s in ("Apalache.tla", "Variants.tla"):
            shutil.copyfile(support / s, td / s)
        shutil.copyfile(tlc_path, td / "tla2tools.jar")
        argv = ["-XX:+UseParallelGC", "-Xmx3g", "-cp", "tla2tools.jar", "tlc2.TLC",
                "-workers", "1", "-config", "model.cfg", name + ".tla"]
        res = hermetic.run_tool_command("java", argv, cwd=td, timeout_ms=timeout_ms, root=root)
    out["exit_code"] = res.get("exit_code")
    if res.get("timed_out"):
        out["outcome"] = "inconclusive"
        out["failure_reason"] = "timeout"
        return out
    if not res.get("ran"):
        out["outcome"] = "unsupported"
        out["failure_reason"] = res.get("error") or "tool not run"
        return out
    parsed = _parse_tlc(res.get("stdout") or "", res.get("stderr") or "")
    out["explored_states"] = {
        "states_generated": parsed["states_generated"],
        "distinct_states": parsed["distinct_states"],
        "depth": parsed["depth"],
        "states_left_on_queue": parsed["states_left_on_queue"],
    }
    out["markers"] = {
        "no_error": parsed["no_error_marker"],
        "invariant_violated": parsed["invariant_violated"],
        "temporal_violated": parsed["temporal_violated"],
        "error": parsed["error_marker"],
    }
    if parsed["invariant_violated"] and not parsed["error_marker"]:
        out["outcome"] = "falsified"
        out["failure_reason"] = "invariant_violated"
        return out
    if parsed["error_marker"] or not parsed["no_error_marker"]:
        out["outcome"] = "failed"
        out["failure_reason"] = "missing_success_marker_or_tlc_error"
        return out
    if res.get("exit_code") != 0:
        out["outcome"] = "failed"
        out["failure_reason"] = "nonzero_exit_code"
        return out
    if parsed["states_generated"] is None or parsed["distinct_states"] is None or parsed["depth"] is None:
        out["outcome"] = "failed"
        out["failure_reason"] = "missing_exact_state_counts"
        return out
    if parsed["states_left_on_queue"] not in (0, None):
        out["outcome"] = "inconclusive"
        out["failure_reason"] = "incomplete_exploration"
        return out
    if parsed["distinct_states"] > max_states or parsed["depth"] > max_depth:
        out["outcome"] = "inconclusive"
        out["failure_reason"] = "declared_bound_exceeded"
        return out
    out["outcome"] = "passed"
    return out


def _run_apalache_model(root: Path, name: str, meta: dict, apalache_ok: bool, timeout_ms: int):
    out = _base_meta(meta)
    length = int(meta.get("apalache_length") or 0)
    out.update({
        "kind": "apalache-bounded-symbolic",
        "apalache_length": length,
        "universal_claim": False,
        "bounded_evidence": True,
        "explored_states": {"symbolic_bounded_length": length,
                            "max_symbolic_step": None,
                            "exact_state_count": None},
        "outcome": "failed",
        "exit_code": None,
        "failure_reason": None,
    })
    if length <= 0:
        out["outcome"] = "unsupported"
        out["failure_reason"] = "apalache_length not configured"
        return out
    if not apalache_ok:
        out["outcome"] = "unsupported"
        out["failure_reason"] = "required tool apalache/java unavailable"
        return out
    tla_src = root / (meta.get("generated_tla") or "")
    cfg_src = root / (meta.get("config") or "")
    if not tla_src.is_file() or not cfg_src.is_file():
        out["failure_reason"] = "model or config file missing"
        return out
    with tempfile.TemporaryDirectory(prefix="marmot-apalache-", dir=_temp_base(root)) as td:
        td = Path(td)
        shutil.copyfile(tla_src, td / (name + ".tla"))
        shutil.copyfile(cfg_src, td / "model.cfg")
        argv = ["check", "--config=model.cfg", "--length=" + str(length),
                "--out-dir=out", name + ".tla"]
        res = hermetic.run_tool_command("apalache", argv, cwd=td, timeout_ms=timeout_ms, root=root)
    out["exit_code"] = res.get("exit_code")
    if res.get("timed_out"):
        out["outcome"] = "inconclusive"
        out["failure_reason"] = "timeout"
        return out
    if not res.get("ran"):
        out["outcome"] = "unsupported"
        out["failure_reason"] = res.get("error") or "tool not run"
        return out
    parsed = _parse_apalache(res.get("stdout") or "", res.get("stderr") or "")
    out["explored_states"] = {
        "symbolic_bounded_length": length,
        "max_symbolic_step": parsed["max_symbolic_step"],
        "exact_state_count": None,
    }
    out["markers"] = {
        "outcome": parsed["outcome_marker"],
        "exitcode_ok": parsed["exitcode_ok_marker"],
        "no_error_text": parsed["no_error_text_marker"],
        "error": parsed["error_marker"],
        "counterexample": parsed["counterexample_marker"],
    }
    if parsed["counterexample_marker"] and not parsed["exitcode_ok_marker"]:
        out["outcome"] = "falsified"
        out["failure_reason"] = "apalache_counterexample"
        return out
    if (parsed["outcome_marker"] != "NoError" or not parsed["exitcode_ok_marker"]
            or not parsed["no_error_text_marker"] or parsed["error_marker"]
            or res.get("exit_code") != 0):
        out["outcome"] = "failed"
        out["failure_reason"] = "missing_apalache_noerror_markers"
        return out
    if parsed["max_symbolic_step"] is None or parsed["max_symbolic_step"] > length:
        out["outcome"] = "failed"
        out["failure_reason"] = "missing_or_invalid_symbolic_step_bound"
        return out
    out["outcome"] = "passed"
    return out


def _run_liveness_case(root: Path, name: str, meta: dict, java_ok: bool, tlc_path: Path):
    base_model = meta.get("base_model") or ""
    wrapper = meta.get("model") or ""
    cfgs = meta.get("configs") or {}
    bounds = meta.get("bounds") or {}
    max_depth = int(bounds.get("max_depth", 32) or 32)
    max_states = int(bounds.get("max_states", 200000) or 200000)
    timeout_ms = int(meta.get("timeout_ms", 300000) or 300000)
    out = {
        "slice": meta.get("slice"),
        "protocol_model": meta.get("protocol_model"),
        "base_model": base_model,
        "model": wrapper,
        "configs": dict(cfgs),
        "checker": meta.get("checker"),
        "expected": meta.get("expected"),
        "properties": list(meta.get("properties") or []),
        "fairness": meta.get("fairness"),
        "constants": meta.get("constants") or {},
        "bounds": {"max_depth": max_depth, "max_states": max_states, "timeout_ms": timeout_ms},
        "abstraction_soundness_note": meta.get("abstraction_soundness_note"),
        "outcome": "failed",
        "universal_claim": False,
        "bounded_evidence": True,
    }
    def _failed_case(kind: str, outcome: str, reason):
        return {
            "config": cfgs.get(kind),
            "expect": "satisfied" if kind == "fair" else "violated-counterexample",
            "outcome": outcome,
            "exit_code": None,
            "failure_reason": reason,
            "explored_states": {"states_generated": None, "distinct_states": None,
                                "depth": None, "states_left_on_queue": None},
        }
    if not java_ok or tlc_path is None:
        out["fair"] = _failed_case("fair", "unsupported", "required tool java/tlc unavailable")
        out["unfair"] = _failed_case("unfair", "unsupported", "required tool java/tlc unavailable")
        out["outcome"] = "unsupported"
        out["failure_reason"] = "required tool java/tlc unavailable"
        return out
    for key in (base_model, wrapper, cfgs.get("fair"), cfgs.get("unfair")):
        if not key or not (root / key).is_file():
            out["fair"] = _failed_case("fair", "failed", "missing liveness source/config file")
            out["unfair"] = _failed_case("unfair", "failed", "missing liveness source/config file")
            out["outcome"] = "failed"
            out["failure_reason"] = "missing liveness source/config file"
            return out
    support = root / "tla" / "support"
    results = {}
    with tempfile.TemporaryDirectory(prefix="marmot-liveness-", dir=_temp_base(root)) as td:
        td = Path(td)
        shutil.copyfile(root / base_model, td / Path(base_model).name)
        shutil.copyfile(root / wrapper, td / Path(wrapper).name)
        for s in ("Apalache.tla", "Variants.tla"):
            shutil.copyfile(support / s, td / s)
        shutil.copyfile(tlc_path, td / "tla2tools.jar")
        for kind in ("fair", "unfair"):
            shutil.copyfile(root / cfgs[kind], td / (kind + ".cfg"))
            argv = ["-XX:+UseParallelGC", "-Xmx3g", "-cp", "tla2tools.jar", "tlc2.TLC",
                    "-workers", "1", "-lncheck", "final", "-config", kind + ".cfg", Path(wrapper).name]
            res = hermetic.run_tool_command("java", argv, cwd=td, timeout_ms=timeout_ms, root=root)
            item = {
                "config": cfgs[kind],
                "expect": "satisfied" if kind == "fair" else "violated-counterexample",
                "outcome": "failed",
                "exit_code": res.get("exit_code"),
                "failure_reason": None,
                "explored_states": {"states_generated": None, "distinct_states": None,
                                    "depth": None, "states_left_on_queue": None},
            }
            if res.get("timed_out"):
                item["outcome"] = "inconclusive"
                item["failure_reason"] = "timeout"
            elif not res.get("ran"):
                item["outcome"] = "unsupported"
                item["failure_reason"] = res.get("error") or "tool not run"
            else:
                parsed = _parse_tlc(res.get("stdout") or "", res.get("stderr") or "")
                item["explored_states"] = {
                    "states_generated": parsed["states_generated"],
                    "distinct_states": parsed["distinct_states"],
                    "depth": parsed["depth"],
                    "states_left_on_queue": parsed["states_left_on_queue"],
                }
                item["markers"] = {
                    "no_error": parsed["no_error_marker"],
                    "temporal_violated": parsed["temporal_violated"],
                    "error": parsed["error_marker"],
                }
                counts_ok = (parsed["states_generated"] is not None and
                             parsed["distinct_states"] is not None)
                if kind == "fair":
                    if (res.get("exit_code") == 0 and parsed["no_error_marker"]
                            and not parsed["temporal_violated"] and not parsed["error_marker"]
                            and counts_ok
                            and parsed["states_left_on_queue"] in (0, None)
                            and parsed["distinct_states"] <= max_states
                            and (parsed["depth"] is None or parsed["depth"] <= max_depth)):
                        item["outcome"] = "passed"
                    elif parsed["temporal_violated"] or parsed["error_marker"]:
                        item["outcome"] = "failed"
                        item["failure_reason"] = "fair_config_did_not_satisfy_property"
                    elif counts_ok and parsed["states_left_on_queue"] not in (0, None):
                        item["outcome"] = "inconclusive"
                        item["failure_reason"] = "incomplete_exploration"
                    elif counts_ok and (parsed["distinct_states"] > max_states or
                                        (parsed["depth"] is not None and parsed["depth"] > max_depth)):
                        item["outcome"] = "inconclusive"
                        item["failure_reason"] = "declared_bound_exceeded"
                    else:
                        item["outcome"] = "failed"
                        item["failure_reason"] = "missing_fair_satisfaction_markers"
                else:
                    if (res.get("exit_code") not in (0, None) and parsed["temporal_violated"]
                            and counts_ok):
                        item["outcome"] = "passed"
                    elif res.get("exit_code") == 0 and parsed["no_error_marker"]:
                        item["outcome"] = "failed"
                        item["failure_reason"] = "unfair_config_unexpectedly_satisfied_property"
                    elif parsed["error_marker"]:
                        item["outcome"] = "failed"
                        item["failure_reason"] = "unfair_config_tlc_error"
                    else:
                        item["outcome"] = "failed"
                        item["failure_reason"] = "missing_unfair_violation_markers"
            results[kind] = item
    out["fair"] = results["fair"]
    out["unfair"] = results["unfair"]
    pair = [results["fair"]["outcome"], results["unfair"]["outcome"]]
    if "unsupported" in pair:
        out["outcome"] = "unsupported"
    elif "inconclusive" in pair:
        out["outcome"] = "inconclusive"
    elif all(x == "passed" for x in pair):
        out["outcome"] = "passed"
    else:
        out["outcome"] = "failed"
        out["failure_reason"] = "paired_fair_unfair_expectation_failed"
    return out


def _tools_inventory(root: Path):
    tc = hermetic.check_toolchain(root)
    names = ("python3", "node", "quint", "java", "apalache", "tlc")
    tools = {}
    for rec in tc.get("tools") or []:
        if rec.get("name") in names:
            tools[rec["name"]] = {k: rec.get(k) for k in ("name", "required", "status", "version", "sha256")}
    return tc, tools


def run_checker(root: Path, checker: str):
    root = Path(root)
    bounds_doc = yaml.safe_load((root / "tla" / "cfg" / "bounds.yaml").read_text(encoding="utf-8")) or {}
    models_doc = bounds_doc.get("models") or {}
    liveness_doc = bounds_doc.get("liveness_models") or {}
    tc, tools = _tools_inventory(root)
    tc_errors = list(tc.get("errors") or [])
    needed = {"tlc": ("java", "tlc"), "apalache": ("java", "apalache"),
              "liveness": ("java", "tlc")}[checker]
    tool_errors = []
    for n in needed:
        rec = tools.get(n)
        if not rec or rec.get("status") != "ok":
            tool_errors.append(f"required tool unavailable: {n}")
    errors = tc_errors + tool_errors
    if errors:
        return {
            "schema_version": 2,
            "checker": checker,
            "ok": False,
            "outcome": "unsupported",
            "errors": sorted(set(errors)),
            "failure_reason": "required toolchain unavailable",
            "toolchain_digest": tc.get("toolchain_digest"),
            "tools": tools,
            "models": {},
            "explored_states": {"model_count": 0},
            "declared_bounds": {},
            "bounds": {"max_depth": 0, "max_states": 0},
            "outcomes": {},
            "universal_claim": False,
            "bounded_evidence": True,
        }

    java_path, _ = hermetic.resolve_tool_path("java", root)
    tlc_path, _ = hermetic.resolve_tool_path("tlc", root)
    apalache_path, _ = hermetic.resolve_tool_path("apalache", root)
    java_ok = java_path is not None and Path(java_path).is_file()
    tlc_ok = tlc_path is not None and Path(tlc_path).is_file()
    apalache_ok = apalache_path is not None and Path(apalache_path).is_file()

    models = {}
    declared_bounds = {}
    if checker in ("tlc", "apalache"):
        for name, meta in sorted(models_doc.items()):
            if not isinstance(meta, dict):
                continue
            if meta.get("checker") != "tlc":
                continue
            bounds = dict(meta.get("bounds") or {})
            declared_bounds[name] = {
                "model": meta.get("model"),
                "generated_tla": meta.get("generated_tla"),
                "config": meta.get("config"),
                "constants": meta.get("constants") or {},
                "bounds": bounds,
                "timeout_ms": meta.get("timeout_ms"),
                "fairness": meta.get("fairness"),
                "bounds_reduction": meta.get("bounds_reduction"),
            }
            timeout_ms = int(meta.get("timeout_ms") or 120000)
            if checker == "tlc":
                models[name] = _run_tlc_safety(root, name, meta, java_ok and tlc_ok,
                                               Path(tlc_path) if tlc_ok else None, timeout_ms)
            else:
                models[name] = _run_apalache_model(root, name, meta, apalache_ok, timeout_ms)
    else:
        for name, meta in sorted(liveness_doc.items()):
            if not isinstance(meta, dict):
                continue
            declared_bounds[name] = {
                "model": meta.get("model"),
                "base_model": meta.get("base_model"),
                "configs": meta.get("configs") or {},
                "constants": meta.get("constants") or {},
                "bounds": dict(meta.get("bounds") or {}),
                "timeout_ms": meta.get("timeout_ms"),
                "fairness": meta.get("fairness"),
                "properties": list(meta.get("properties") or []),
            }
            models[name] = _run_liveness_case(root, name, meta, java_ok and tlc_ok,
                                             Path(tlc_path) if tlc_ok else None)

    model_outcomes = [m.get("outcome") for m in models.values()]
    outcomes = {}
    for oc in model_outcomes:
        outcomes[oc] = outcomes.get(oc, 0) + 1
    if not models:
        outcome = "failed"
        errors.append("no model configurations found")
    elif "unsupported" in model_outcomes:
        outcome = "unsupported"
    elif "inconclusive" in model_outcomes:
        outcome = "inconclusive"
    elif "falsified" in model_outcomes:
        outcome = "falsified"
    elif any(x != "passed" for x in model_outcomes):
        outcome = "failed"
    else:
        outcome = "passed"

    if checker == "tlc":
        explored = {
            "model_count": len(models),
            "states_generated": sum(int((m.get("explored_states") or {}).get("states_generated") or 0) for m in models.values()),
            "distinct_states": sum(int((m.get("explored_states") or {}).get("distinct_states") or 0) for m in models.values()),
            "max_depth_explored": max([int((m.get("explored_states") or {}).get("depth") or 0) for m in models.values()] or [0]),
            "states_left_on_queue": sum(int((m.get("explored_states") or {}).get("states_left_on_queue") or 0) for m in models.values()),
        }
        declared = {
            "max_depth": max([int((b.get("bounds") or {}).get("max_depth") or 0) for b in declared_bounds.values()] or [0]),
            "max_states": max([int((b.get("bounds") or {}).get("max_states") or 0) for b in declared_bounds.values()] or [0]),
            "by_model": {k: v.get("bounds") for k, v in declared_bounds.items()},
        }
    elif checker == "apalache":
        lengths = [int((m.get("apalache_length") or 0)) for m in models.values()]
        steps = [int((m.get("explored_states") or {}).get("max_symbolic_step") or 0) for m in models.values()]
        explored = {
            "model_count": len(models),
            "symbolic_models": len(models),
            "exact_state_count": None,
            "bounded_length_min": min(lengths) if lengths else 0,
            "bounded_length_max": max(lengths) if lengths else 0,
            "max_symbolic_step": max(steps) if steps else 0,
            "per_model_bounded_length": {k: v.get("apalache_length") for k, v in models.items()},
        }
        declared = {
            "max_depth": max(lengths) if lengths else 0,
            "max_states": max([int((b.get("bounds") or {}).get("max_states") or 0) for b in declared_bounds.values()] or [0]),
            "by_model": {k: v.get("bounds") for k, v in declared_bounds.items()},
            "apalache_lengths": {k: v.get("bounds_reduction") for k, v in declared_bounds.items() if v.get("bounds_reduction")} or {},
        }
    else:
        fair_states = [int(((m.get("fair") or {}).get("explored_states") or {}).get("states_generated") or 0) for m in models.values()]
        unfair_states = [int(((m.get("unfair") or {}).get("explored_states") or {}).get("states_generated") or 0) for m in models.values()]
        fair_distinct = [int(((m.get("fair") or {}).get("explored_states") or {}).get("distinct_states") or 0) for m in models.values()]
        unfair_distinct = [int(((m.get("unfair") or {}).get("explored_states") or {}).get("distinct_states") or 0) for m in models.values()]
        explored = {
            "model_count": len(models),
            "fair_states_generated": sum(fair_states),
            "fair_distinct_states": sum(fair_distinct),
            "unfair_states_generated": sum(unfair_states),
            "unfair_distinct_states": sum(unfair_distinct),
        }
        declared = {
            "max_depth": max([int((b.get("bounds") or {}).get("max_depth") or 0) for b in declared_bounds.values()] or [0]),
            "max_states": max([int((b.get("bounds") or {}).get("max_states") or 0) for b in declared_bounds.values()] or [0]),
            "by_model": {k: v.get("bounds") for k, v in declared_bounds.items()},
        }

    errors = sorted(set(errors))
    return {
        "schema_version": 2,
        "checker": checker,
        "ok": outcome == "passed",
        "outcome": outcome,
        "errors": errors,
        "failure_reason": None if outcome == "passed" else "modelcheck_" + outcome,
        "toolchain_digest": tc.get("toolchain_digest"),
        "tools": tools,
        "models": models,
        "explored_states": explored,
        "declared_bounds": declared_bounds,
        "bounds": declared,
        "bounds_reduction_policy": bounds_doc.get("bounds_reduction_policy") or {},
        "outcomes": outcomes,
        "universal_claim": False,
        "bounded_evidence": True,
        "note": "Bounded/exhaustive-finite evidence only; results cannot back universal protocol claims. Exact explored states and declared bounds are reported per model.",
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--checker", choices=["tlc", "apalache", "liveness"], required=True)
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    res = run_checker(Path(args.root), args.checker)
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({k: res.get(k) for k in ("checker", "ok", "outcome", "outcomes",
                                                    "explored_states", "errors")}, indent=2, sort_keys=True))
    return 0 if res.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
