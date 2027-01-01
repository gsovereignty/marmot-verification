#!/usr/bin/env python3
"""Run every registered Quint property predicate as a bounded invariant over the
model's own step relation using deterministic `quint run --invariant`.

This is bounded random simulation, not exhaustive model checking. Outcomes are
bounded-simulation evidence and are labelled accordingly by scripts/report.py.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import os
import re
import sys
from pathlib import Path

sys.dont_write_bytecode = True

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402
import evidence_classes as ec  # noqa: E402


def load_properties(root: Path):
    doc = yaml.safe_load((root / "spec" / "properties.yaml").read_text(encoding="utf-8")) or {}
    return doc.get("properties") or []


def load_invariant_defaults(root: Path):
    bounds_path = root / "tla" / "cfg" / "bounds.yaml"
    doc = yaml.safe_load(bounds_path.read_text(encoding="utf-8")) if bounds_path.is_file() else {}
    defaults = (doc or {}).get("invariant_defaults") or {}
    seeds = defaults.get("seeds") or [defaults.get("seed", 7)]
    return {
        "max_samples": int(defaults.get("max_samples", 2000)),
        "max_steps": int(defaults.get("max_steps", 20)),
        "seed": int(seeds[0]),
        "seeds": [int(x) for x in seeds],
        "timeout_ms": int(defaults.get("timeout_ms", 300000)),
    }


def load_model_sim_bounds(root: Path) -> dict:
    """Per-model simulation budgets, keyed by the model path.

    A model may declare a budget above invariant_defaults when random sampling
    needs more traces to reach its non-vacuity predicates; it may never declare
    one below, which validate_bounds.py enforces. The defaults stay the floor.
    """
    bounds_path = root / "tla" / "cfg" / "bounds.yaml"
    doc = yaml.safe_load(bounds_path.read_text(encoding="utf-8")) if bounds_path.is_file() else {}
    out = {}
    for entry in ((doc or {}).get("models") or {}).values():
        model = entry.get("model")
        bounds = entry.get("bounds") or {}
        if model and bounds:
            out[str(model)] = bounds
    return out


def effective_bounds(defaults: dict, model: str | None, model_bounds: dict) -> dict:
    """Defaults raised, never lowered, by the model's own declared budget."""
    declared = model_bounds.get(str(model or "")) or {}
    eff = dict(defaults)
    for key in ("max_samples", "max_steps"):
        value = declared.get(key)
        if isinstance(value, int) and value > eff[key]:
            eff[key] = value
    return eff


def nonvacuity_predicates(prop: dict) -> list:
    """Predicates naming the 'interesting' states of a property. Each must be
    reached by the bounded simulation, otherwise a 'no violation' result says
    nothing about the property."""
    out = []
    one = prop.get("nonvacuity_predicate")
    if one:
        out.append(str(one))
    for extra in prop.get("nonvacuity_predicates") or []:
        if str(extra) not in out:
            out.append(str(extra))
    return out


def _line_summary(text: str) -> str | None:
    # Keep only the stable verdict text. Quint appends wall-clock-dependent
    # timing/rate annotations such as "(66ms at 6061 traces/second)" which must
    # not enter hashed result artifacts.
    for pat in (r"\[ok\][^\n]*", r"\[violation\][^\n]*", r"Trace length statistics:[^\n]*"):
        m = re.search(pat, text)
        if m:
            line = re.sub(r"\s*\(\d+ms at \d+ traces/second\)", "", m.group(0)).strip()
            return line
    return None


def run_one(root: Path, prop: dict, defaults: dict, quint_hint: str | None):
    pid = prop["property_id"]
    predicate = prop.get("formal_predicate")
    module = prop.get("property_module")
    expected = prop.get("expected_outcome") or "passed"
    record = {
        "property_id": pid,
        "formal_predicate": predicate,
        "property_module": module,
        "model": prop.get("model"),
        "expected_outcome": expected,
        "outcome": "failed",
        "exit_code": None,
        "timed_out": False,
        "violation": False,
        "max_samples": defaults["max_samples"],
        "max_steps": defaults["max_steps"],
        "seed": defaults["seed"],
        "summary": None,
        "error": None,
    }
    if not ec.is_quint_backed_property(prop):
        record["outcome"] = "unsupported"
        record["error"] = "not a quint-backed simulation property"
        return record
    if not module or not (root / module).is_file():
        record["outcome"] = "failed"
        record["error"] = f"property module missing: {module}"
        return record
    if not predicate:
        record["outcome"] = "failed"
        record["error"] = "formal_predicate missing"
        return record
    sim_init = prop.get("simulation_init")
    sim_step = prop.get("simulation_step")
    record["simulation_init"] = sim_init
    record["simulation_step"] = sim_step
    record["seeds"] = list(defaults["seeds"])
    record["per_seed"] = {}
    record["nonvacuity"] = {}

    def simulate(invariant: str, seed: int):
        argv = ["run", "--invariant", invariant,
                "--max-samples", str(defaults["max_samples"]),
                "--max-steps", str(defaults["max_steps"]),
                "--seed", str(seed),
                "--backend", "typescript"]
        if sim_init:
            argv += ["--init", str(sim_init)]
        if sim_step:
            argv += ["--step", str(sim_step)]
        argv.append(module)
        r = hermetic.run_tool_command("quint", argv, cwd=root, env=None,
                                      timeout_ms=defaults["timeout_ms"], root=root)
        out = (r.get("stdout") or "") + "\n" + (r.get("stderr") or "")
        if r.get("timed_out"):
            return "inconclusive", "timeout", r, out
        if not r.get("ran"):
            return "unsupported", r.get("error") or "quint did not run", r, out
        if "[violation]" in out and r.get("exit_code") != 0:
            return "violation", None, r, out
        if r.get("exit_code") == 0 and "[ok]" in out and "No violation found" in out:
            return "no_violation", None, r, out
        excerpt = ((r.get("stderr") or "").strip()[-600:] or (r.get("stdout") or "").strip()[-600:]).strip()
        return "failed", "quint did not emit a parsed invariant verdict" + (f"; output excerpt: {excerpt}" if excerpt else ""), r, out

    # 1. The property itself, on every declared seed.
    for seed in defaults["seeds"]:
        verdict, err, r, out = simulate(predicate, seed)
        record["per_seed"][str(seed)] = verdict
        record["exit_code"] = r.get("exit_code")
        record["summary"] = _line_summary(out)
        if verdict == "inconclusive":
            record["timed_out"] = True
            record["outcome"] = "inconclusive"
            record["error"] = f"seed {seed}: {err}"
            return record
        if verdict in ("unsupported", "failed"):
            record["outcome"] = verdict
            record["error"] = f"seed {seed}: {err}"
            return record
        if verdict == "violation":
            # Violation of an expected-falsified property reproduces the finding.
            record["violation"] = True
            record["outcome"] = "falsified"
            return record
    # No violation on any seed. For an expected-falsified property this means
    # the finding was not reproduced, which the caller reports as a mismatch.
    record["violation"] = False
    record["outcome"] = "passed"

    # 2. Non-vacuity: the states the property is about must be reachable under
    # the same bounds, shown by a violation of the negated predicate.
    nv = nonvacuity_predicates(prop)
    if expected == "passed" and not nv:
        record["outcome"] = "failed"
        record["error"] = "no nonvacuity_predicate registered: a passing simulation cannot be shown non-vacuous"
        return record
    for name in nv:
        reached = False
        for seed in defaults["seeds"]:
            verdict, err, r, out = simulate(f"not({name})", seed)
            if verdict == "violation":
                reached = True
                break
            if verdict in ("inconclusive", "unsupported", "failed"):
                record["outcome"] = verdict if verdict != "failed" else "failed"
                record["timed_out"] = verdict == "inconclusive"
                record["error"] = f"nonvacuity {name} seed {seed}: {err}"
                record["nonvacuity"][name] = verdict
                return record
        record["nonvacuity"][name] = "reached" if reached else "unreached"
        if not reached:
            record["outcome"] = "failed"
            record["error"] = f"vacuous: {name} is never reached under the declared bounds"
            return record
    return record


def run(root: Path, jobs: int = 8):
    props = load_properties(root)
    defaults = load_invariant_defaults(root)
    model_bounds = load_model_sim_bounds(root)
    quint_props = [p for p in props if ec.is_quint_backed_property(p)]
    results = {}
    errors = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, jobs)) as ex:
        futs = {ex.submit(run_one, root, p, effective_bounds(defaults, p.get("model"), model_bounds), None):
                p["property_id"] for p in quint_props}
        for fut in concurrent.futures.as_completed(futs):
            pid = futs[fut]
            try:
                results[pid] = fut.result()
            except Exception as exc:
                results[pid] = {"property_id": pid, "outcome": "failed",
                                "expected_outcome": "passed", "error": f"runner exception: {exc}"}
    mismatches = sorted(pid for pid, r in results.items()
                        if r.get("outcome") != r.get("expected_outcome"))
    violations = sorted(pid for pid, r in results.items()
                        if r.get("outcome") == "falsified" and r.get("expected_outcome") == "falsified")
    unexpected_violations = sorted(pid for pid, r in results.items()
                                   if r.get("outcome") == "falsified" and r.get("expected_outcome") != "falsified")
    counts = {}
    for r in results.values():
        counts[r.get("outcome")] = counts.get(r.get("outcome"), 0) + 1
    for r in results.values():
        if r.get("outcome") in ("failed", "inconclusive", "unsupported"):
            errors.append(f"{r['property_id']}: {r.get('error')}")
    ok = not mismatches and not errors
    return {
        "ok": ok,
        "outcome": "passed" if ok else "failed",
        "checker": "quint-run-invariant",
        "evidence_class": "bounded-simulation-invariant",
        "bounds": {
            "max_samples": defaults["max_samples"],
            "max_steps": defaults["max_steps"],
            "seed": defaults["seed"],
            "seeds": list(defaults["seeds"]),
            "timeout_ms": defaults["timeout_ms"],
            "exhaustive": False,
            "universal_claim": False,
        },
        "property_count": len(results),
        "outcome_counts": dict(sorted(counts.items())),
        "expected_outcome_mismatches": mismatches,
        "violations_expected": violations,
        "violations_unexpected": unexpected_violations,
        "errors": errors,
        "results": dict(sorted(results.items())),
        "explored_states": {"properties_checked": len(results)},
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--jobs", type=int, default=8)
    ap.add_argument("--root", default=str(ROOT))
    args = ap.parse_args(argv)
    res = run(Path(args.root), jobs=args.jobs)
    print(json.dumps(res, indent=2, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
