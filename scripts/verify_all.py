#!/usr/bin/env python3
"""Single hermetic verification entry point.

Modes:
  verify          read-only offline verification into a temp dir outside the tree
  write-evidence  explicit evidence bundle generation to --out-dir
  verify-evidence validate and re-execute a released evidence bundle
  tamper-tests    evidence tamper/negative-control self-tests
"""
from __future__ import annotations

import argparse
import concurrent.futures
import copy
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402
import validate_evidence as ve  # noqa: E402
import report as report_mod  # noqa: E402
import evidence_classes as ec  # noqa: E402

AGGREGATE_CHECK_IDS = ve.AGGREGATE_CHECK_IDS
NORMALIZATION = ve.NORMALIZATION


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def dump_json(path: Path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    text = json.dumps(obj, indent=2, sort_keys=True) + "\n"
    path.write_text(text, encoding="utf-8")
    return hermetic.digest_obj(obj)


def sha256_text(text: str) -> str:
    import hashlib
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def sha256_file(path: Path) -> str:
    return hermetic.sha256_file(Path(path))


# ---------------------------------------------------------------------------
# Fail-closed outcome adapters (parse actual exit status + structured markers)
# ---------------------------------------------------------------------------

def _quint_counts(res: dict):
    import re
    text = (res.get("stdout") or "") + "\n" + (res.get("stderr") or "")
    passing = [int(m.group(1)) for m in re.finditer(r"\b(\d+)\s+passing\b", text)]
    failing = [int(m.group(1)) for m in re.finditer(r"\b(\d+)\s+failing\b", text)]
    if not passing and not failing:
        return None, None
    return (passing[-1] if passing else 0), (failing[-1] if failing else 0)


def witness_outcome(res: dict, expected_outcome: str) -> str:
    """Map a Quint witness/test execution to an outcome. Timeouts, missing
    tools and missing/truncated test markers never pass."""
    if not isinstance(res, dict):
        return "failed"
    if res.get("timed_out"):
        return "inconclusive"
    if not res.get("ran"):
        return "unsupported"
    passing, failing = _quint_counts(res)
    if passing is None and failing is None:
        return "failed"
    if passing == 0 and failing == 0:
        return "failed"
    test_passed = res.get("exit_code") == 0 and passing >= 1 and failing == 0
    if test_passed:
        return "falsified" if expected_outcome == "falsified" else "passed"
    if failing >= 1:
        # Genuine assertion failure: for normal properties this falsifies the
        # property; for expected-falsification Finding_* tests it means the
        # expected defect was not reproduced (property holds).
        return "passed" if expected_outcome == "falsified" else "falsified"
    return "failed"


def _parse_json_output(res: dict):
    raw = (res.get("stdout") or "").strip()
    if not raw:
        return None, "empty_output"
    try:
        obj = json.loads(raw)
    except Exception:
        # Some adapters may print a log line before the JSON object; try the
        # last balanced JSON object line, but never infer success without JSON.
        idx = raw.find("{")
        if idx >= 0:
            try:
                obj = json.loads(raw[idx:])
            except Exception:
                return None, "invalid_json_output"
        else:
            return None, "invalid_json_output"
    if not isinstance(obj, dict):
        return None, "json_not_object"
    if obj.get("truncated") is True:
        return None, "truncated_output"
    return obj, None


def structured_check_outcome(res: dict) -> str:
    """Map a JSON-emitting adapter check to an outcome; require exit 0, a
    complete JSON object, ok=true and no truncation flag."""
    if not isinstance(res, dict):
        return "failed"
    if res.get("timed_out"):
        return "inconclusive"
    if not res.get("ran"):
        return "unsupported"
    obj, err = _parse_json_output(res)
    if err or obj is None:
        return "failed"
    if res.get("exit_code") != 0:
        return "failed"
    if obj.get("ok") is not True:
        return "failed"
    return "passed"


# ---------------------------------------------------------------------------
# Baseline / clean tree
# ---------------------------------------------------------------------------

def check_baseline(root: Path, baseline: str):
    root = Path(root)
    errors = []
    gi = hermetic.git_info(root)
    if not gi.get("ok"):
        errors.append(f"git check failed: {gi.get('error')}")
        return {"ok": False, "errors": errors, "baseline": None}
    if not gi.get("clean"):
        errors.append("worktree is dirty; clean checkout required for reproducible evidence")
    head = gi.get("commit")
    baseline_arg = baseline or "HEAD"
    if baseline_arg == "HEAD":
        resolved = head
    else:
        cp = subprocess.run(["git", "rev-parse", baseline_arg + "^{commit}"], cwd=str(root),
                            capture_output=True, text=True, timeout=20)
        resolved = cp.stdout.strip() if cp.returncode == 0 else None
        if not resolved:
            errors.append(f"baseline commit not found: {baseline_arg}")
    if resolved and head and resolved != head:
        errors.append(f"baseline {resolved} != HEAD {head}")
    tree_digest = hermetic.spec_tree_digest(root, gi)
    baseline_obj = {"spec_commit": head, "spec_tree_digest": tree_digest, "clean_tree": bool(gi.get("clean"))}
    if errors:
        return {"ok": False, "errors": errors, "baseline": baseline_obj}
    # The recorded tree digest must cover the full clean HEAD tree.
    return {"ok": True, "errors": [], "baseline": baseline_obj}


# ---------------------------------------------------------------------------
# Check catalogue and execution
# ---------------------------------------------------------------------------

def _properties(root: Path):
    doc = yaml.safe_load((root / "spec" / "properties.yaml").read_text(encoding="utf-8")) or {}
    return doc.get("properties") or []


def _bounds_doc(root: Path):
    return yaml.safe_load((root / "tla" / "cfg" / "bounds.yaml").read_text(encoding="utf-8")) or {}


def build_property_specs(root: Path):
    properties = _properties(root)
    bounds_doc = _bounds_doc(root)
    models = bounds_doc.get("models") or {}
    ed = bounds_doc.get("exploration_defaults") or {}
    specs = []
    for p in properties:
        pid = p["property_id"]
        checker = p.get("checker")
        model_rel = p.get("model") or ""
        model_name = model_rel.split("/")[-1][:-4] if model_rel.startswith("protocol/") else None
        model_bounds = (models.get(model_name, {}) if model_name else {})
        max_depth = int((model_bounds.get("bounds") or {}).get("max_depth", ed.get("max_depth", 12)))
        if ec.is_quint_backed_property(p) and checker != "lean":
            argv = ["quint", "test", p["property_module"], "--match", "^" + p["witness_run"] + "$",
                    "--seed", "1", "--backend", "typescript"]
            specs.append({
                "check_id": pid, "property": p, "kind": "quint-witness", "argv": argv,
                "timeout_ms": int(model_bounds.get("timeout_ms", 120000)),
                "expected_outcome": p.get("expected_outcome") or "passed",
                "base_bounds": {"constants": (p.get("bounds_and_abstraction") or {}).get("constants") or {},
                                "max_depth": max_depth, "explored_states": {}},
            })
        elif checker == "ambiguity-check":
            aid = p["ambiguity_id"]
            argv = ["python3", "scripts/ambiguity_check.py", "--only", aid, "--offline", "--json"]
            specs.append({
                "check_id": pid, "property": p, "kind": "ambiguity-probe", "argv": argv,
                "timeout_ms": 120000,
                "expected_outcome": p.get("expected_outcome") or "falsified",
                "base_bounds": {"constants": (p.get("bounds_and_abstraction") or {}).get("constants") or {},
                                "max_depth": int(((p.get("bounds_and_abstraction") or {}).get("constants") or {}).get("generatedCases", 0)),
                                "explored_states": {}},
                "ambiguity_id": aid,
            })
        elif checker == "tlc" and p.get("kind") == "liveness":
            argv = ["python3", "scripts/liveness_checks.py", "--json", "--property", pid]
            specs.append({
                "check_id": pid, "property": p, "kind": "liveness-property", "argv": argv,
                "timeout_ms": 600000,
                "expected_outcome": p.get("expected_outcome") or "passed",
                "base_bounds": {"constants": {"property_id": pid,
                                            "fair_config": p.get("config"),
                                            "unfair_config": p.get("unfair_config")},
                                "max_depth": 0, "explored_states": {}},
            })
        elif checker == "lean":
            argv = ["python3", "scripts/run_lean_checks.py", "--json", "--property", pid]
            specs.append({
                "check_id": pid, "property": p, "kind": "lean-proof", "argv": argv,
                "timeout_ms": 180000,
                "expected_outcome": p.get("expected_outcome") or "passed",
                "base_bounds": {"constants": {"property_id": pid}, "max_depth": 0,
                                "explored_states": {}},
            })
        elif checker in ("implementation-conformance", "reference-oracle-self-test"):
            argv = ["python3", "conformance/run_conformance_tests.py", "--json"]
            specs.append({
                "check_id": pid, "property": p, "kind": "reference-oracle-self-test", "argv": argv,
                "timeout_ms": 180000,
                "expected_outcome": p.get("expected_outcome") or "passed",
                "base_bounds": {"constants": (p.get("bounds_and_abstraction") or {}).get("constants") or {},
                                "max_depth": int(((p.get("bounds_and_abstraction") or {}).get("constants") or {}).get("corpusCases", 0)),
                                "explored_states": {}},
            })
        else:
            specs.append({
                "check_id": pid, "property": p, "kind": "unsupported-checker", "argv": ["python3", "-c", "print('{}')"],
                "timeout_ms": 1000, "expected_outcome": p.get("expected_outcome") or "passed",
                "base_bounds": {"constants": {}, "max_depth": 0, "explored_states": {}},
            })
    return specs


def build_aggregate_specs(root: Path):
    bounds_doc = _bounds_doc(root)
    ed = bounds_doc.get("exploration_defaults") or {}
    base_bounds = {"constants": {"max_states": ed.get("max_states", 200000)}, "max_depth": int(ed.get("max_depth", 12)),
                   "explored_states": {}}
    defs = [
        ("CHECK-REGISTRY", "json-ok", ["python3", "scripts/generate_spec_artifacts.py", "--check"], 60000),
        ("CHECK-VALIDATOR", "json-ok", ["python3", "scripts/property_checks.py", "--json"], 120000),
        ("CHECK-VALIDATOR-SELFTEST", "json-ok", ["python3", "scripts/property_checks.py", "--self-test", "--json"], 120000),
        ("CHECK-TOOLCHAIN", "toolchain", ["python3", "scripts/hermetic.py", "--json"], 60000),
        ("CHECK-BOUNDS", "json-ok", ["python3", "scripts/validate_bounds.py", "--json"], 60000),
        ("CHECK-MODEL-TYPECHECK", "model-typecheck", ["python3", "scripts/model_typecheck.py", "--json", "--timeout", "60000"], 300000),
        ("CHECK-ORACLE-KAT", "oracle-kat", ["python3", "oracle/spec-ref/test_known_answers.py"], 120000),
        ("CHECK-ORACLE-MODEL-DIFFERENTIAL", "json-ok", ["python3", "scripts/oracle_model_differential.py", "--json"], 300000),
        ("CHECK-AMBIGUITY", "ambiguity-all", ["python3", "scripts/ambiguity_check.py", "--all", "--offline", "--json"], 180000),
        ("CHECK-CONFORMANCE-CORPUS", "conformance-corpus", ["python3", "scripts/generate_scenarios.py", "--check", "--json"], 60000),
        ("CHECK-CODEC-VECTORS", "json-ok", ["python3", "conformance/codec_vectors_test.py"], 60000),
        ("CHECK-CONFORMANCE-MODEL-REPLAY", "json-ok", ["python3", "scripts/conformance_model_replay.py", "--json"], 300000),
        ("CHECK-RULE-PORT-ADAPTER", "rule-port-adapter", ["python3", "conformance/adapters/run_rule_port_adapter.py", "--check", "--json"], 180000),
        # Real implementation: the corpus against MDK engine code at the pinned MDK commit
        # (../mdk); recorded divergences must each carry an analysis.
        ("CHECK-MDK-ENGINE-ADAPTER", "json-ok", ["python3", "conformance/adapters/run_mdk_engine_adapter.py", "--check", "--json"], 1800000),
        ("CHECK-REVIEW-PACKETS", "json-ok", ["python3", "scripts/generate_review_packets.py", "--check", "--json"], 120000),
        ("CHECK-REGRESSION-LEDGER", "regression-ledger", ["python3", "scripts/generate_regressions.py", "--check", "--json"], 120000),
        ("CHECK-MUTATION-GATE", "mutation-gate", ["python3", "scripts/mutation_gate.py", "--json", "--jobs", "8", "--timeout", "60"], 1800000),
        ("CHECK-INVARIANTS", "invariant-checks", ["python3", "scripts/invariant_checks.py", "--json", "--jobs", "8"], 2400000),
        ("CHECK-BOUNDED-MODELCHECK", "bounded-modelcheck", ["python3", "scripts/bounded_modelcheck.py", "--json", "--jobs", "4"], 28800000),
        ("CHECK-LIVENESS", "liveness-checks", ["python3", "scripts/liveness_checks.py", "--json"], 1800000),
        ("CHECK-INDUCTIVE", "json-ok", ["python3", "scripts/inductive_checks.py", "--json", "--jobs", "2"], 3600000),
        ("CHECK-LEAN-PROOFS", "lean-proofs", ["python3", "scripts/run_lean_checks.py", "--json"], 600000),
        ("CHECK-TAMARIN", "tamarin-proofs", ["python3", "scripts/run_tamarin_checks.py", "--json", "--jobs", "2"], 2400000),
        ("CHECK-TAMARIN-MUTANTS", "tamarin-mutants", ["python3", "scripts/run_tamarin_mutation_controls.py", "--json", "--jobs", "4"], 1800000),
        ("CHECK-TLA-DRIFT", "tla-drift", ["python3", "scripts/generate_tla.py", "--check", "--json"], 300000),
    ]
    specs = []
    for cid, kind, argv, timeout in defs:
        specs.append({
            "check_id": cid, "property": None, "kind": kind, "argv": argv,
            "timeout_ms": timeout, "expected_outcome": "passed",
            "base_bounds": copy.deepcopy(base_bounds),
        })
    return specs


def run_argv(root: Path, argv, timeout_ms: int):
    tool = argv[0]
    if tool not in ("python3", "quint"):
        return {"ran": False, "exit_code": None, "timed_out": False, "stdout": "", "stderr": "",
                "error": f"unsupported tool adapter: {tool}"}
    r = hermetic.run_tool_command(tool, list(argv[1:]), cwd=root, env=None, timeout_ms=timeout_ms, root=root)
    if not r.get("ran") and r.get("error"):
        return {"ran": False, "exit_code": None, "timed_out": False, "stdout": "", "stderr": "",
                "error": r["error"], "command": r.get("command")}
    return r


def _normalize_details(obj, root: Path):
    # details are JSON-serializable structured output; recursively strip any
    # accidental host absolute paths from strings.
    if isinstance(obj, dict):
        return {k: _normalize_details(v, root) for k, v in obj.items()}
    if isinstance(obj, list):
        return [_normalize_details(v, root) for v in obj]
    if isinstance(obj, str):
        return hermetic.normalize_text(obj, root)
    return obj


def execute_check(root: Path, spec: dict, baseline: dict, inputs: dict, inputs_digest: str,
                  toolchain_digest: str, bundle: Path, counterexamples: list):
    cid = spec["check_id"]
    kind = spec["kind"]
    expected = spec["expected_outcome"]
    command = {
        "argv": list(spec["argv"]),
        "cwd": ".",
        "env_digest": hermetic.normalized_env_digest(env=None, root=root),
        "timeout_ms": spec["timeout_ms"],
    }
    r = run_argv(root, spec["argv"], spec["timeout_ms"])
    failure_reason = None
    parsed = None
    parse_error = None
    details = {}
    bounds = copy.deepcopy(spec["base_bounds"])
    truncated = False

    if kind == "quint-witness":
        passing, failing = _quint_counts(r)
        outcome = witness_outcome(r, expected)
        details = {"property_id": cid, "witness_run": spec["property"].get("witness_run"),
                   "passing": passing, "failing": failing,
                   "test_passed": bool(r.get("exit_code") == 0 and passing and passing >= 1 and failing == 0)}
        if outcome in ("failed", "inconclusive", "unsupported"):
            failure_reason = ("timeout" if outcome == "inconclusive"
                              else (r.get("error") or "missing_or_truncated_test_markers"))
        bounds["explored_states"] = {"witness_runs": 1, "passing": passing or 0, "failing": failing or 0}
    elif kind == "ambiguity-probe":
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            aid = spec["ambiguity_id"]
            probe = (obj.get("probes") or {}).get(aid) or {}
            probe_outcome = probe.get("outcome")
            if probe_outcome not in ("passed", "falsified"):
                outcome = "failed"
                failure_reason = "missing_probe_outcome"
            elif obj.get("ok") is not True or r.get("exit_code") != 0:
                outcome = "failed"
                failure_reason = "ambiguity_expectation_mismatch"
            else:
                outcome = probe_outcome
            bounds["explored_states"] = {"cases_checked": probe.get("cases_checked") or 0,
                                         "differing_cases": probe.get("differing_cases") or 0}
    elif kind == "conformance":
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            outcome = "passed" if (obj.get("ok") is True and r.get("exit_code") == 0) else "failed"
            if outcome == "failed":
                failure_reason = "conformance_test_failed"
            bounds["explored_states"] = dict(obj.get("counts") or {})
    elif kind == "model-typecheck":
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            cand = obj.get("outcome")
            outcome = cand if cand in ("passed", "failed", "inconclusive", "unsupported") else "failed"
            if outcome == "passed" and (r.get("exit_code") != 0 or obj.get("ok") is not True):
                outcome = "failed"
            if outcome != "passed":
                failure_reason = "model_typecheck_" + outcome
            bounds["explored_states"] = {"modules": obj.get("module_count") or 0}
    elif kind == "mutation-gate":
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            muts = obj.get("mutants") or []
            if any(m.get("outcome") == "inconclusive" for m in muts):
                outcome = "inconclusive"
                failure_reason = "mutant_witness_timeout"
            elif (obj.get("ok") is True and r.get("exit_code") == 0 and obj.get("total", 0) > 0
                  and obj.get("killed") == obj.get("total") and not obj.get("survived") and not obj.get("failed")):
                outcome = "passed"
            else:
                outcome = "failed"
                failure_reason = "mutation_adequacy_failed"
            bounds["explored_states"] = {"mutants": obj.get("total") or 0, "killed": obj.get("killed") or 0}
    elif kind in ("invariant-checks", "tla-drift"):
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            cand = obj.get("outcome")
            outcome = cand if cand in ("passed", "failed", "inconclusive", "unsupported") else "failed"
            if outcome == "passed" and (r.get("exit_code") != 0 or obj.get("ok") is not True):
                outcome = "failed"
            if outcome != "passed":
                failure_reason = (obj.get("errors") or ["enhanced_check_" + outcome])[0]
            if kind == "invariant-checks":
                bounds["explored_states"] = {"properties_checked": obj.get("property_count") or 0}
                bounds["constants"] = {
                    "max_samples": (obj.get("bounds") or {}).get("max_samples"),
                    "max_steps": (obj.get("bounds") or {}).get("max_steps"),
                    "seed": (obj.get("bounds") or {}).get("seed"),
                    "seeds": (obj.get("bounds") or {}).get("seeds"),
                    "exhaustive": (obj.get("bounds") or {}).get("exhaustive"),
                    "universal_claim": (obj.get("bounds") or {}).get("universal_claim"),
                }
            else:
                bounds["explored_states"] = {"models_compiled": obj.get("model_count") or 0,
                                             "tla_generated": obj.get("tla_generated_count") or 0}
    elif kind == "bounded-modelcheck":
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            cand = obj.get("outcome")
            outcome = cand if cand in ("passed", "failed", "inconclusive", "unsupported") else "failed"
            if outcome == "passed" and (r.get("exit_code") != 0 or obj.get("ok") is not True
                                        or obj.get("partial") is True):
                outcome = "failed"
            if outcome != "passed":
                errs = obj.get("errors") or obj.get("expected_outcome_mismatches") or []
                failure_reason = (errs[0] if errs else
                                  ("partial_check" if obj.get("partial") else "bounded_modelcheck_" + outcome))
            models_obj = obj.get("models") if isinstance(obj.get("models"), dict) else {}
            results_obj = obj.get("results") if isinstance(obj.get("results"), dict) else {}
            bound_values = []
            for rec in results_obj.values():
                b = (rec or {}).get("bound") if isinstance(rec, dict) else {}
                if isinstance(b, dict):
                    for key in ("max_steps", "max_depth"):
                        if isinstance(b.get(key), int):
                            bound_values.append(b[key])
            bounds["constants"] = {
                "config": obj.get("config"),
                "models_checked": sorted(models_obj.keys()),
                "max_steps_per_model": {k: (v or {}).get("max_steps") for k, v in sorted(models_obj.items())
                                        if isinstance(v, dict)},
            }
            bounds["max_depth"] = max(bound_values) if bound_values else 0
            bounds["explored_states"] = {
                "properties_checked": obj.get("property_count") or 0,
                "outcome_counts": obj.get("outcome_counts") or {},
                "tlc_findings": sum(1 for rec in results_obj.values()
                                    if isinstance(rec, dict) and rec.get("tool") == "tlc"),
            }
    elif kind in ("liveness-checks", "liveness-property"):
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            cand = obj.get("outcome")
            outcome = cand if cand in ("passed", "failed", "inconclusive", "unsupported") else "failed"
            if outcome == "passed" and (r.get("exit_code") != 0 or obj.get("ok") is not True):
                outcome = "failed"
            cases_obj = obj.get("cases") if isinstance(obj.get("cases"), dict) else {}
            found = [p for c in cases_obj.values() if isinstance(c, dict)
                     for p in (c.get("properties") or []) if isinstance(p, dict)]
            if kind == "liveness-property" and outcome == "passed":
                if (obj.get("partial") is not True or len(found) != 1
                        or found[0].get("property_id") != cid
                        or found[0].get("outcome") != "passed"):
                    outcome = "failed"
            if kind == "liveness-checks" and outcome == "passed" and obj.get("partial") is True:
                outcome = "failed"
            if outcome != "passed":
                errs = obj.get("errors") or []
                failure_reason = errs[0] if errs else ("liveness_" + outcome)
            p0 = found[0] if len(found) == 1 else {}
            fair0 = p0.get("fair") if isinstance(p0.get("fair"), dict) else {}
            unfair0 = p0.get("unfair") if isinstance(p0.get("unfair"), dict) else {}
            bounds["constants"] = {
                "config": obj.get("config"),
                "cases": sorted(cases_obj.keys()),
                "properties_checked": obj.get("property_count") or 0,
            }
            bounds["max_depth"] = 0
            bounds["explored_states"] = {
                "properties": obj.get("property_count") or 0,
                "summary": obj.get("summary") or {},
                "distinct_states": fair0.get("distinct_states"),
                "states_generated": fair0.get("states_generated"),
                "unfair_distinct_states": unfair0.get("distinct_states"),
                "complete_state_space": bool(fair0.get("complete_state_space")),
            }
    elif kind in ("lean-proof", "lean-proofs"):
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            cand = obj.get("outcome")
            outcome = cand if cand in ("passed", "failed", "inconclusive", "unsupported") else "failed"
            if outcome == "passed" and (r.get("exit_code") != 0 or obj.get("ok") is not True):
                outcome = "failed"
            if outcome == "passed":
                resmap = obj.get("results") if isinstance(obj.get("results"), dict) else {}
                if kind == "lean-proof" and (not resmap or cid not in resmap
                                             or (resmap.get(cid) or {}).get("outcome") != "passed"):
                    outcome = "failed"
                if kind == "lean-proofs" and (not resmap or any((v or {}).get("outcome") != "passed"
                                                               for v in resmap.values())):
                    outcome = "failed"
            if outcome != "passed":
                errs = obj.get("errors") or []
                failure_reason = (errs[0] if errs else "lean_proof_" + outcome)
            bounds["constants"] = {"checker": obj.get("checker")}
            bounds["max_depth"] = 0
            bounds["explored_states"] = {"proofs_checked": obj.get("proof_count") or 0}
    elif kind in ("tamarin-proofs", "tamarin-mutants"):
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            cand = obj.get("outcome")
            outcome = cand if cand in ("passed", "failed", "inconclusive", "unsupported") else "failed"
            if outcome == "passed" and (r.get("exit_code") != 0 or obj.get("ok") is not True):
                outcome = "failed"
            if outcome == "passed" and kind == "tamarin-proofs":
                resmap = obj.get("results") if isinstance(obj.get("results"), dict) else {}
                if (not resmap or obj.get("proof_count") != len(resmap)
                        or any(not isinstance(v, dict) or v.get("outcome") != "verified"
                               or v.get("executability_ok") is not True for v in resmap.values())):
                    outcome = "failed"
                trows = obj.get("theories") if isinstance(obj.get("theories"), list) else []
                if not trows or any(not isinstance(t, dict) or t.get("ok") is not True for t in trows):
                    outcome = "failed"
            if outcome == "passed" and kind == "tamarin-mutants":
                mrows = obj.get("mutants") if isinstance(obj.get("mutants"), dict) else {}
                if (not mrows or obj.get("total") != len(mrows) or obj.get("killed") != len(mrows)
                        or obj.get("survived") or obj.get("inconclusive")
                        or any(not isinstance(v, dict) or v.get("killed") is not True
                               or v.get("outcome") != "falsified" for v in mrows.values())):
                    outcome = "failed"
            if outcome != "passed":
                errs = obj.get("errors") or []
                failure_reason = errs[0] if errs else (kind.replace("-", "_") + "_" + outcome)
            bounds["constants"] = {"checker": obj.get("checker")}
            bounds["max_depth"] = 0
            if kind == "tamarin-proofs":
                bounds["explored_states"] = {"proofs_checked": obj.get("proof_count") or 0,
                                             "executability_checks": obj.get("executability_count") or 0}
            else:
                bounds["explored_states"] = {"mutants_checked": obj.get("total") or 0,
                                             "killed": obj.get("killed") or 0}
    elif kind == "modelcheck":
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            cand = obj.get("outcome")
            outcome = cand if cand in ("passed", "falsified", "failed", "inconclusive", "unsupported") else "failed"
            if outcome == "passed" and (r.get("exit_code") != 0 or obj.get("ok") is not True):
                outcome = "failed"
            if outcome != "passed":
                failure_reason = obj.get("failure_reason") or ("modelcheck_" + outcome)
            es = obj.get("explored_states") or {}
            db = obj.get("bounds") or {}
            bounds["constants"] = {"models_checked": sorted((obj.get("models") or {}).keys())}
            if isinstance(db.get("max_depth"), int):
                bounds["max_depth"] = db["max_depth"]
            bounds["explored_states"] = es if isinstance(es, dict) else {}
    elif kind == "rule-port-adapter":
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            counts = obj.get("counts") if isinstance(obj.get("counts"), dict) else {}
            ok = (obj.get("ok") is True and r.get("exit_code") == 0
                  and obj.get("checked_against_committed") is True
                  and isinstance(obj.get("results_digest"), str)
                  and obj.get("results_digest") == obj.get("expected_results_digest")
                  and (counts.get("obligation_cases") or 0) > 0
                  and counts.get("matched") == counts.get("obligation_cases")
                  and counts.get("divergent") == 0
                  and not obj.get("errors"))
            outcome = "passed" if ok else "failed"
            if not ok:
                errs = obj.get("errors") or []
                failure_reason = errs[0] if errs else "rule_port_adapter_check_failed"
            bounds["explored_states"] = {
                "obligation_cases": counts.get("obligation_cases") or 0,
                "matched": counts.get("matched") or 0,
                "families": counts.get("families") or 0,
            }
    elif kind == "toolchain":
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            tc = hermetic.check_toolchain(root)
            ok = (obj.get("ok") is True and r.get("exit_code") == 0 and tc.get("ok") is True
                  and obj.get("toolchain_digest") == tc.get("toolchain_digest")
                  and all(t.get("status") == "ok" for t in tc.get("tools", []) if t.get("required")))
            outcome = "passed" if ok else "failed"
            if not ok:
                failure_reason = "; ".join((tc.get("errors") or ["toolchain_digest_or_status_mismatch"])[:3])
    else:
        # generic JSON-ok checks, with stricter catalogue-specific requirements
        obj, perr = _parse_json_output(r)
        if r.get("timed_out"):
            outcome = "inconclusive"
            failure_reason = "timeout"
        elif not r.get("ran"):
            outcome = "unsupported"
            failure_reason = r.get("error") or "tool not run"
        elif perr or obj is None:
            outcome = "failed"
            failure_reason = perr or "invalid_output"
            truncated = perr == "truncated_output"
        else:
            parsed = obj
            details = obj
            extra_ok = True
            if kind == "oracle-kat":
                extra_ok = isinstance(obj.get("tests"), list) and len(obj.get("tests") or []) >= 10
            elif kind == "ambiguity-all":
                n_amb = len((yaml.safe_load((root / "spec" / "ambiguities.yaml").read_text(encoding="utf-8")) or {}).get("ambiguities") or [])
                extra_ok = obj.get("probe_count") == n_amb and n_amb >= 1
            elif kind == "conformance-corpus":
                extra_ok = (obj.get("count") or 0) >= 100 and isinstance(obj.get("corpus_digest"), str)
            elif kind == "regression-ledger":
                # 21 since REG-P-04 was withdrawn with the manufactured AMB-FORK-01 ambiguity.
                extra_ok = ((obj.get("regressions") or 0) >= 21
                            and (obj.get("negative_controls") or 0) >= 20
                            and (obj.get("trace_pairs") or 0) >= 18)
            outcome = "passed" if (obj.get("ok") is True and r.get("exit_code") == 0 and extra_ok) else "failed"
            if outcome == "failed":
                failure_reason = "check_failed_or_incomplete"
            if kind == "ambiguity-all":
                bounds["explored_states"] = {"probes": obj.get("probe_count") or 0}
            elif kind == "conformance-corpus":
                bounds["explored_states"] = {"cases": obj.get("count") or 0}
            elif kind == "regression-ledger":
                bounds["explored_states"] = {"regressions": obj.get("regressions") or 0,
                                             "negative_controls": obj.get("negative_controls") or 0}
            elif kind == "oracle-kat":
                bounds["explored_states"] = {"tests": len(obj.get("tests") or [])}

    if outcome != expected and failure_reason is None:
        failure_reason = f"outcome_mismatch_expected_{expected}_got_{outcome}"
    if outcome in ("passed", "falsified") and outcome == expected:
        failure_reason = None

    # write artifacts
    adir = bundle / "artifacts" / ve.safe_name(cid)
    adir.mkdir(parents=True, exist_ok=True)
    stdout_norm = hermetic.normalize_lines(r.get("stdout") or "", root, sort_lines=True)
    stderr_norm = hermetic.normalize_lines(r.get("stderr") or "", root, sort_lines=True)
    sp = adir / "stdout.txt"
    ep = adir / "stderr.txt"
    sp.write_text(stdout_norm, encoding="utf-8")
    ep.write_text(stderr_norm, encoding="utf-8")
    # Keep raw-order logs (paths/timestamps scrubbed, line order preserved) so
    # diagnostics that depend on ordering remain available alongside the
    # line-sorted digest artifacts.
    raw_stdout = hermetic.normalize_text(r.get("stdout") or "", root)
    raw_stderr = hermetic.normalize_text(r.get("stderr") or "", root)
    rsp = adir / "raw_stdout.txt"
    rep_raw = adir / "raw_stderr.txt"
    rsp.write_text(raw_stdout, encoding="utf-8")
    rep_raw.write_text(raw_stderr, encoding="utf-8")
    replay_cmd = "scripts/verify_all.py --mode verify --baseline " + baseline["spec_commit"] + " --only " + cid + " --offline"
    wrapper = {
        "schema_version": 2,
        "check_or_property_id": cid,
        "outcome": outcome,
        "expected_outcome": expected,
        "exit_code": r.get("exit_code"),
        "failure_reason": failure_reason,
        "truncated": bool(truncated),
        "details": _normalize_details(details, root),
        "replay_command": replay_cmd,
    }
    rp = adir / "result.json"
    dump_json(rp, wrapper)
    artifacts = {
        "stdout": {"path": str(sp.relative_to(bundle)), "sha256": sha256_file(sp)},
        "stderr": {"path": str(ep.relative_to(bundle)), "sha256": sha256_file(ep)},
        "raw_stdout": {"path": str(rsp.relative_to(bundle)), "sha256": sha256_file(rsp)},
        "raw_stderr": {"path": str(rep_raw.relative_to(bundle)), "sha256": sha256_file(rep_raw)},
        "result": {"path": str(rp.relative_to(bundle)), "sha256": sha256_file(rp)},
    }
    ce_entry = None
    if spec.get("property") is not None and outcome == "falsified":
        p = spec["property"]
        ce_obj = {
            "schema_version": 2,
            "kind": "ambiguity-finding" if spec["kind"] == "ambiguity-probe" else "property-falsification",
            "property_id": cid,
            "title": p.get("title"),
            "evidence_class": report_mod.evidence_class_for_property(p),
            "outcome": "falsified",
            "expected_falsification": p.get("expected_falsification"),
            "model": p.get("model"),
            "formal_predicate": p.get("formal_predicate"),
            "witness_run": p.get("witness_run"),
            "bounds": p.get("bounds_and_abstraction") or {},
            "status": p.get("status"),
            "replay_command": replay_cmd,
        }
        if spec["kind"] == "ambiguity-probe":
            aid = spec["ambiguity_id"]
            probe = (details.get("probes") or {}).get(aid) or {}
            ce_obj.update({
                "ambiguity_id": aid,
                "actual_comparison": probe.get("actual_comparison"),
                "expected_comparison": probe.get("expected_comparison"),
                "witness_digest": probe.get("witness_digest"),
                "variants": probe.get("variants"),
                "question": probe.get("question") or (p.get("title") or ""),
            })
        cep = bundle / "counterexamples" / ("property-" + ve.safe_name(cid) + ".json")
        dump_json(cep, ce_obj)
        ce_sha = sha256_file(cep)
        ce_rel = str(cep.relative_to(bundle))
        artifacts["counterexample"] = {"path": ce_rel, "sha256": ce_sha}
        entry = {"path": ce_rel, "sha256": ce_sha,
                 "kind": "ambiguity-finding" if spec["kind"] == "ambiguity-probe" else "property-falsification",
                 "property_id": cid}
        counterexamples.append(entry)
        ce_entry = entry

    run_id = ve.compute_run_id(baseline, inputs_digest, toolchain_digest, command, expected, bounds, cid)
    manifest = {
        "schema_version": 2,
        "run_id": run_id,
        "baseline": baseline,
        "check_or_property_id": cid,
        "command": command,
        "toolchain_digest": toolchain_digest,
        "inputs": inputs,
        "bounds": bounds,
        "result": {"outcome": outcome, "exit_code": r.get("exit_code"),
                   "expected_outcome": expected, "failure_reason": failure_reason},
        "artifacts": artifacts,
        "normalization": NORMALIZATION,
        "replay_command": replay_cmd,
    }
    mp = bundle / "checks" / (ve.safe_name(cid) + ".json")
    dump_json(mp, manifest)
    return {
        "check_or_property_id": cid,
        "outcome": outcome,
        "expected_outcome": expected,
        "run_id": run_id,
        "manifest": str(mp.relative_to(bundle)),
        "result_sha256": artifacts["result"]["sha256"],
        "counterexample_sha256": (artifacts.get("counterexample") or {}).get("sha256"),
        "exit_code": r.get("exit_code"),
        "failure_reason": failure_reason,
        "kind": kind,
    }


# ---------------------------------------------------------------------------
# Counterexamples for trace regressions
# ---------------------------------------------------------------------------

def write_trace_counterexamples(root: Path, bundle: Path):
    sys.path.insert(0, str(root / "conformance"))
    import validate_trace as vt
    entries = []
    errors = []
    reg_dir = root / "conformance" / "corpus" / "regressions"
    idxp = reg_dir / "index.json"
    if not idxp.is_file():
        return entries, ["regressions index missing"]
    idx = load_json(idxp)
    for rid in idx.get("regression_ids") or []:
        rec = load_json(reg_dir / (rid + ".json"))
        before_rel = rec.get("before_trace_path")
        if not before_rel or not rec.get("after_trace_path"):
            continue
        before = load_json(root / before_rel)
        exp = rec.get("expected_classification_before")
        res = vt.validate_trace(before, model_path="protocol/convergence.qnt", root=root, shrink=True)
        if res["classification"] != exp or res["classification"] == "matched":
            errors.append(f"{rid}: before classification {res['classification']} != {exp}")
            continue
        mp = res.get("minimized_prefix") or {}
        mini = copy.deepcopy(before)
        mini_events = mp.get("events") or []
        mini["events"] = [dict(e, step_index=i) for i, e in enumerate(mini_events)]
        mres = vt.validate_trace(mini, model_path="protocol/convergence.qnt", root=root, shrink=False)
        if mres["classification"] != exp:
            mini = before
            mini_events = before.get("events") or []
        trace_rel = "counterexamples/" + ve.safe_name(rid) + ".trace.json"
        trace_path = bundle / trace_rel
        dump_json(trace_path, mini)
        meta_rel = "counterexamples/" + ve.safe_name(rid) + ".json"
        meta_path = bundle / meta_rel
        meta_obj = {
            "schema_version": 2,
            "kind": "trace-regression",
            "regression_id": rid,
            "source_finding": rec.get("source_finding"),
            "property_id": rec.get("property_id"),
            "trace_path": trace_rel,
            "expected_classification": exp,
            "minimized_event_count": len(mini_events),
            "original_event_count": len(before.get("events") or []),
            "replay_command": "python3 conformance/validate_trace.py --trace " + trace_rel + " --model protocol/convergence.qnt",
        }
        dump_json(meta_path, meta_obj)
        entries.append({"path": trace_rel, "sha256": sha256_file(trace_path), "kind": "trace",
                        "property_id": rec.get("property_id"), "expected_classification": exp})
        entries.append({"path": meta_rel, "sha256": sha256_file(meta_path), "kind": "trace-regression",
                        "property_id": rec.get("property_id"), "expected_classification": exp})
    return entries, errors


# ---------------------------------------------------------------------------
# Full verification / evidence bundle build
# ---------------------------------------------------------------------------

def _temp_run_dir(root: Path):
    base = os.environ.get("TMPDIR") or "/tmp"
    try:
        rel = Path(base).resolve().relative_to(Path(root).resolve())
        base = "/tmp"
    except Exception:
        pass
    d = tempfile.mkdtemp(prefix="marmot-verify-", dir=base)
    return Path(d)


def run_verification(root: Path, baseline_arg: str, out_dir: Path | None, *, only: str | None = None,
                     jobs: int = 4, mode: str = "verify"):
    root = Path(root)
    if os.environ.get("MARMOT_OFFLINE") != "1":
        raise RuntimeError("verification requires offline mode (--offline)")
    hermetic.install_offline_guard()
    errors = []
    ss = hermetic.check_spec_source(root)
    if not ss["ok"]:
        return {"ok": False, "errors": ss["errors"], "baseline": None, "checks": [], "report_digest": None}
    baseline_res = check_baseline(root, baseline_arg)
    if not baseline_res["ok"]:
        return {"ok": False, "errors": baseline_res["errors"], "baseline": baseline_res.get("baseline"),
                "checks": [], "report_digest": None}
    baseline = baseline_res["baseline"]
    tc = hermetic.check_toolchain(root)
    if not tc.get("ok"):
        errors.append("toolchain check failed: " + "; ".join(tc.get("errors") or []))
        return {"ok": False, "errors": errors, "baseline": baseline, "checks": [], "report_digest": None}
    toolchain_digest = tc["toolchain_digest"]
    inputs = hermetic.input_files(root)
    inputs_digest = hermetic.digest_obj(inputs)

    prop_specs = build_property_specs(root)
    agg_specs = build_aggregate_specs(root)
    all_specs = {s["check_id"]: s for s in prop_specs + agg_specs}
    if only:
        if only not in all_specs:
            return {"ok": False, "errors": [f"unknown check/property id: {only}"], "checks": [], "report_digest": None}
        selected = [all_specs[only]]
    else:
        selected = prop_specs
    agg_selected = [] if only else agg_specs

    temp_created = False
    if out_dir is None:
        bundle = _temp_run_dir(root)
        temp_created = True
    else:
        bundle = Path(out_dir)
        if bundle.exists() and any(bundle.iterdir()):
            return {"ok": False, "errors": [f"out-dir not empty: {out_dir}"], "checks": [], "report_digest": None}
        bundle.mkdir(parents=True, exist_ok=True)

    try:
        (bundle / "checks").mkdir(parents=True, exist_ok=True)
        (bundle / "artifacts").mkdir(parents=True, exist_ok=True)
        (bundle / "counterexamples").mkdir(parents=True, exist_ok=True)
        counterexamples = []
        results = []
        lock_errors = []

        with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, jobs)) as ex:
            if only:
                futs = [ex.submit(execute_check, root, selected[0], baseline, inputs, inputs_digest,
                                  toolchain_digest, bundle, counterexamples)]
            else:
                futs = [ex.submit(execute_check, root, s, baseline, inputs, inputs_digest,
                                  toolchain_digest, bundle, counterexamples) for s in selected]
            for fut in futs:
                try:
                    results.append(fut.result())
                except Exception as exc:
                    lock_errors.append(f"check execution exception: {type(exc).__name__}: {exc}")
        # aggregate checks sequential to avoid nested parallel overload
        for s in agg_selected:
            try:
                results.append(execute_check(root, s, baseline, inputs, inputs_digest,
                                             toolchain_digest, bundle, counterexamples))
            except Exception as exc:
                lock_errors.append(f"check execution exception for {s['check_id']}: {type(exc).__name__}: {exc}")
        if lock_errors:
            errors.extend(lock_errors)
        results.sort(key=lambda x: x["check_or_property_id"])
        if not only:
            trace_ce, trace_errs = write_trace_counterexamples(root, bundle)
            errors.extend(trace_errs)
            counterexamples.extend(trace_ce)
        # write provisional manifest so report can read inputs_digest/baseline
        check_entries = [
            {"check_or_property_id": r["check_or_property_id"],
             "manifest": r["manifest"],
             "sha256": sha256_file(bundle / r["manifest"])}
            for r in results
        ]
        provisional = {
            "baseline": baseline,
            "toolchain_digest": toolchain_digest,
            "inputs_digest": inputs_digest,
        }
        dump_json(bundle / "manifest.json", provisional)
        rep = report_mod.build_report(root, bundle, baseline=baseline, toolchain_digest=toolchain_digest)
        rep_text = json.dumps(rep, indent=2, sort_keys=True) + "\n"
        rep_md = report_mod.render_markdown(rep)
        (bundle / "report.json").write_text(rep_text, encoding="utf-8")
        (bundle / "report.md").write_text(rep_md, encoding="utf-8")
        report_digest = hermetic.digest_obj(rep)
        bm = {
            "schema_version": 2,
            "bundle_kind": ve.BUNDLE_KIND,
            "baseline": baseline,
            "toolchain_digest": toolchain_digest,
            "inputs_digest": inputs_digest,
            "inputs": inputs,
            "checks": sorted(check_entries, key=lambda x: x["check_or_property_id"]),
            "required_check_ids": sorted(r["check_or_property_id"] for r in results),
            "report": {
                "json": {"path": "report.json", "sha256": sha256_file(bundle / "report.json")},
                "markdown": {"path": "report.md", "sha256": sha256_file(bundle / "report.md")},
                "normalized_report_digest": report_digest,
            },
            "counterexamples": sorted(counterexamples, key=lambda x: x["path"]),
            "normalization": NORMALIZATION,
            "replay_command": "python3 scripts/verify_all.py --mode verify --baseline " + baseline["spec_commit"] + " --offline",
        }
        bm["run_id"] = ve.compute_bundle_run_id(baseline, toolchain_digest, inputs_digest,
                                                bm["checks"], report_digest)
        dump_json(bundle / "manifest.json", bm)
        mismatches = sorted(r["check_or_property_id"] for r in results
                            if r["outcome"] != r["expected_outcome"])
        outcomes = {}
        for r in results:
            outcomes[r["outcome"]] = outcomes.get(r["outcome"], 0) + 1
        ok = (not errors) and (not mismatches)
        summary = {
            "ok": ok,
            # A single-check replay is not a verification verdict for the tree.
            "partial": bool(only),
            "scope": ("single check " + only + "; not a full verification") if only else "full",
            "mode": mode,
            "baseline": baseline,
            "toolchain_digest": toolchain_digest,
            "inputs_digest": inputs_digest,
            "report_digest": report_digest,
            "bundle_manifest_digest": hermetic.digest_obj(bm),
            "checks": results,
            "outcomes": dict(sorted(outcomes.items())),
            "expected_outcome_mismatches": mismatches,
            "errors": errors + [f"expected outcome mismatch: {m}" for m in mismatches],
        }
        # sidecar is untrusted diagnostics only, excluded from all hashes/digests
        sidecar = {
            "untrusted": True,
            "note": "Diagnostics only; not hashed and never authoritative evidence.",
            "mode": mode,
        }
        dump_json(bundle / "sidecar.json", sidecar)
        if ok:
            if mode == "write-evidence" and out_dir is not None:
                eval_dir = getattr(run_verification, "_evaluation_dir", None)
                if eval_dir:
                    eval_dir = Path(eval_dir)
                    eval_dir.mkdir(parents=True, exist_ok=True)
                    (eval_dir / "report.json").write_text(rep_text, encoding="utf-8")
                    (eval_dir / "report.md").write_text(rep_md, encoding="utf-8")
                    assurance_md = report_mod.render_assurance_case(rep)
                    (eval_dir / "assurance-case.md").write_text(assurance_md, encoding="utf-8")
                    ac_out = getattr(run_verification, "_assurance_case_out", None)
                    if ac_out:
                        ac_path = Path(ac_out)
                        ac_path.parent.mkdir(parents=True, exist_ok=True)
                        ac_path.write_text(assurance_md, encoding="utf-8")
                    ce_dir = eval_dir / "counterexamples"
                    if ce_dir.exists():
                        for old in ce_dir.iterdir():
                            if old.is_file():
                                old.unlink()
                    ce_dir.mkdir(parents=True, exist_ok=True)
                    for f in sorted((bundle / "counterexamples").glob("*")):
                        if f.is_file():
                            shutil.copy2(f, ce_dir / f.name)
        return summary
    finally:
        if temp_created and not getattr(run_verification, "_keep_temp", False):
            shutil.rmtree(bundle, ignore_errors=True)


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--mode", choices=["verify", "write-evidence", "verify-evidence", "tamper-tests"], default="verify")
    ap.add_argument("--baseline")
    ap.add_argument("--out-dir")
    ap.add_argument("--bundle")
    ap.add_argument("--evaluation-dir")
    ap.add_argument("--assurance-case-out")
    ap.add_argument("--only")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--offline", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--keep-run-dir", action="store_true")
    ap.add_argument("--root", default=str(ROOT))
    args = ap.parse_args(argv)
    root = Path(args.root)
    # --offline is enforced, not advisory: verify/evidence modes require it and
    # child Python processes inherit an active socket guard via sitecustomize.
    if args.offline:
        os.environ["MARMOT_OFFLINE"] = "1"
        hermetic.install_offline_guard()
    elif args.mode != "tamper-tests":
        ap.error("--offline is required for " + args.mode + " mode")
    if args.mode == "tamper-tests":
        res = ve.run_tamper_tests(root)
    elif args.mode == "verify-evidence":
        if not args.bundle:
            ap.error("--bundle required for verify-evidence")
        res = ve.validate_evidence_bundle(root, Path(args.bundle), reexecute=True)
    else:
        if not args.baseline:
            ap.error("--baseline required for " + args.mode)
        if args.mode == "write-evidence" and not args.out_dir:
            ap.error("--out-dir required for write-evidence")
        run_verification._evaluation_dir = args.evaluation_dir
        run_verification._assurance_case_out = args.assurance_case_out
        run_verification._keep_temp = args.keep_run_dir
        res = run_verification(root, args.baseline, Path(args.out_dir) if args.out_dir else None,
                               only=args.only, jobs=args.jobs, mode=args.mode)
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        out = {k: res.get(k) for k in ("ok", "mode", "report_digest", "bundle_manifest_digest", "outcomes",
                                       "expected_outcome_mismatches", "errors") if k in res}
        if "checks" in res:
            out["checks"] = [{k: c.get(k) for k in ("check_or_property_id", "outcome", "expected_outcome")}
                             for c in res["checks"]]
        if "tests" in res:
            out["tests"] = res["tests"]
        print(json.dumps(out, indent=2, sort_keys=True))
    return 0 if res.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
