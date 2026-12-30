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


def load_properties(root: Path):
    doc = yaml.safe_load((root / "spec" / "properties.yaml").read_text(encoding="utf-8")) or {}
    return doc.get("properties") or []


def load_invariant_defaults(root: Path):
    bounds_path = root / "tla" / "cfg" / "bounds.yaml"
    doc = yaml.safe_load(bounds_path.read_text(encoding="utf-8")) if bounds_path.is_file() else {}
    defaults = (doc or {}).get("invariant_defaults") or {}
    return {
        "max_samples": int(defaults.get("max_samples", 400)),
        "max_steps": int(defaults.get("max_steps", 12)),
        "seed": int(defaults.get("seed", 7)),
        "timeout_ms": int(defaults.get("timeout_ms", 60000)),
    }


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
    if prop.get("checker") != "quint":
        record["outcome"] = "unsupported"
        record["error"] = "not a quint property"
        return record
    if not module or not (root / module).is_file():
        record["outcome"] = "failed"
        record["error"] = f"property module missing: {module}"
        return record
    if not predicate:
        record["outcome"] = "failed"
        record["error"] = "formal_predicate missing"
        return record
    argv = [
        "run", "--invariant", predicate,
        "--max-samples", str(defaults["max_samples"]),
        "--max-steps", str(defaults["max_steps"]),
        "--seed", str(defaults["seed"]),
        "--backend", "typescript",
        module,
    ]
    r = hermetic.run_tool_command("quint", argv, cwd=root, env=None,
                                  timeout_ms=defaults["timeout_ms"], root=root)
    out = (r.get("stdout") or "") + "\n" + (r.get("stderr") or "")
    record["exit_code"] = r.get("exit_code")
    record["summary"] = _line_summary(out)
    record["timed_out"] = bool(r.get("timed_out"))
    if record["timed_out"]:
        record["outcome"] = "inconclusive"
        record["error"] = "timeout"
        return record
    if not r.get("ran"):
        record["outcome"] = "unsupported"
        record["error"] = r.get("error") or "quint did not run"
        return record
    if "[violation]" in out and r.get("exit_code") != 0:
        record["violation"] = True
        # Violation of an expected-falsified property reproduces the finding.
        record["outcome"] = "falsified"
        return record
    if r.get("exit_code") == 0 and "[ok]" in out and "No violation found" in out:
        record["violation"] = False
        # No violation of an expected-falsified property means the finding was
        # not reproduced; the report treats that as a mismatch against expected.
        record["outcome"] = "passed"
        return record
    record["outcome"] = "failed"
    excerpt = ((r.get("stderr") or "").strip()[-600:] or (r.get("stdout") or "").strip()[-600:]).strip()
    record["error"] = "quint did not emit a parsed invariant verdict"
    if excerpt:
        record["error"] += f"; output excerpt: {excerpt}"
    return record


def run(root: Path, jobs: int = 8):
    props = load_properties(root)
    defaults = load_invariant_defaults(root)
    quint_props = [p for p in props if p.get("checker") == "quint"]
    results = {}
    errors = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, jobs)) as ex:
        futs = {ex.submit(run_one, root, p, defaults, None): p["property_id"] for p in quint_props}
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
