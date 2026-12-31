#!/usr/bin/env python3
"""Rule-level mutation gate: apply each normative-rule mutant to a temporary
copy of the model/property tree and require the bound property witness to fail.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import yaml

import evidence_classes as ec

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
SPEC = ROOT / "spec"


def find_quint(explicit=None, root=None):
    if explicit:
        return explicit
    env = os.environ.get("QUINT_BIN")
    if env and Path(env).exists():
        return env
    try:
        import hermetic
        r = Path(root) if root else ROOT
        entry = next(t for t in hermetic.load_descriptor(r)["tools"] if t["name"] == "quint")
        resolved, _via = hermetic._resolve_tool(entry, r, os.environ, hermetic.bundle_root(r, os.environ))
        if resolved:
            return str(resolved)
    except Exception:
        pass
    w = shutil.which("quint")
    if w:
        return w
    for cand in [Path("/opt/homebrew/bin/quint"), Path("/usr/local/bin/quint")]:
        if cand.exists():
            return str(cand)
    return None


def copy_tree(root: Path, tmp: Path):
    src = root
    dst = tmp
    (dst / "protocol").mkdir(parents=True, exist_ok=True)
    (dst / "properties").mkdir(parents=True, exist_ok=True)
    for sub in ("protocol", "properties"):
        for p in (src / sub).glob("*.qnt"):
            shutil.copy2(p, dst / sub / p.name)


def run_witness(quint: str, tmp: Path, prop_module: str, witness_run: str, timeout=60):
    cmd = [quint, "test", prop_module, "--match", "^" + witness_run + "$", "--seed", "1", "--backend", "typescript"]
    try:
        try:
            import hermetic
            env = hermetic.subprocess_env()
        except Exception:
            env = os.environ.copy()
        cp = subprocess.run(cmd, cwd=str(tmp), capture_output=True, text=True, timeout=timeout, env=env)
        return {"ran": True, "exit_code": cp.returncode, "stdout": cp.stdout, "stderr": cp.stderr, "timed_out": False}
    except subprocess.TimeoutExpired as exc:
        return {"ran": True, "exit_code": None, "stdout": exc.stdout or "", "stderr": exc.stderr or "", "timed_out": True}
    except Exception as exc:
        return {"ran": False, "exit_code": None, "stdout": "", "stderr": str(exc), "timed_out": False}


def run_typecheck(quint: str, tmp: Path, prop_module: str, timeout=60):
    cmd = [quint, "typecheck", prop_module]
    try:
        try:
            import hermetic
            env = hermetic.subprocess_env()
        except Exception:
            env = os.environ.copy()
        cp = subprocess.run(cmd, cwd=str(tmp), capture_output=True, text=True, timeout=timeout, env=env)
        return {"ran": True, "exit_code": cp.returncode, "stdout": cp.stdout, "stderr": cp.stderr, "timed_out": False}
    except subprocess.TimeoutExpired as exc:
        return {"ran": True, "exit_code": None, "stdout": exc.stdout or "", "stderr": exc.stderr or "", "timed_out": True}
    except Exception as exc:
        return {"ran": False, "exit_code": None, "stdout": "", "stderr": str(exc), "timed_out": False}


def witness_passed(res):
    if res["timed_out"] or not res["ran"]:
        return False
    if res["exit_code"] != 0:
        return False
    out = res["stdout"] + res["stderr"]
    # Quint exits 0 if all selected tests pass; require an explicit passing count.
    return re.search(r"\b1 passing\b", out) is not None or re.search(r"\b[1-9]\d* passing\b", out) is not None


def run_one(root: Path, quint: str, mutant: dict, prop: dict, timeout=60):
    mid = mutant["mutant_id"]
    target = mutant["target_model"]
    prop_module = prop["property_module"]
    witness = prop.get("witness_run")
    is_falsified_finding = (prop.get("expected_outcome") or "passed") == "falsified"
    record = {
        "mutant_id": mid,
        "expected_violating_property": prop["property_id"],
        "target_model": target,
        "witness_run": witness,
        "control_kind": "model-repair-control" if is_falsified_finding else "property-mutant",
        "killed": False,
        "invalid": False,
        "typecheck": None,
        "outcome": "inconclusive",
        "detail": None,
    }
    if not witness:
        record["detail"] = "property has no witness_run"
        return record
    if not target.startswith("") or "/.." in target:
        record["detail"] = "invalid target_model"
        return record
    with tempfile.TemporaryDirectory(prefix="marmot-mut-") as td:
        tmp = Path(td)
        copy_tree(root, tmp)
        target_path = tmp / target
        if not target_path.is_file():
            record["detail"] = f"target model missing: {target}"
            record["outcome"] = "failed"
            return record
        text = target_path.read_text(encoding="utf-8")
        for i, patch in enumerate(mutant.get("patches") or []):
            count = text.count(patch["search"])
            if count != 1:
                record["detail"] = f"patch {i} matches {count} times"
                record["outcome"] = "failed"
                return record
            text = text.replace(patch["search"], patch["replace"], 1)
        target_path.write_text(text, encoding="utf-8")
        mod_path = tmp / prop_module
        if not mod_path.is_file():
            record["detail"] = f"property module missing: {prop_module}"
            record["outcome"] = "failed"
            return record
        # A mutant that fails to parse/typecheck is not evidence of a killed
        # property; classify it separately and fail the gate.
        tc = run_typecheck(quint, tmp, prop_module, timeout=timeout)
        record["typecheck"] = {"ran": tc["ran"], "exit_code": tc["exit_code"],
                               "timed_out": tc["timed_out"],
                               "stderr_tail": (tc["stderr"] or "")[-300:]}
        if tc["timed_out"]:
            record["outcome"] = "inconclusive"
            record["detail"] = "mutant typecheck timeout"
            return record
        if not tc["ran"]:
            record["outcome"] = "failed"
            record["detail"] = "mutant typecheck tool error"
            return record
        if tc["exit_code"] != 0:
            record["outcome"] = "invalid_mutant"
            record["invalid"] = True
            record["detail"] = "mutant failed typecheck (not counted as killed)"
            return record
        r = run_witness(quint, tmp, prop_module, witness, timeout=timeout)
        passed = witness_passed(r)
        if r["timed_out"]:
            record["outcome"] = "inconclusive"
            record["detail"] = "timeout"
        elif not r["ran"]:
            record["outcome"] = "failed"
            record["detail"] = "tool execution error: " + r["stderr"][:200]
        elif passed:
            record["outcome"] = "survived"
            record["detail"] = "mutant witness run still passed"
        else:
            # Typecheck passed, witness failed: require an explicit failure/exit marker.
            blob = (r["stdout"] or "") + (r["stderr"] or "")
            has_failure_marker = ("failed" in blob.lower() or "failing" in blob.lower()
                                  or "violated" in blob.lower() or "error" in blob.lower())
            # A kill is a witness expectation that stops holding: QNT508
            # (assert), QNT511 (expect) or QNT513 (a step's guard is false).
            # Any other runtime error (missing map key, out-of-bounds, ...)
            # means the mutant broke evaluation, which says nothing about
            # whether the property detects the behavioural change.
            codes = set(re.findall(r"QNT\d{3}", blob))
            expectation_codes = {"QNT508", "QNT511", "QNT513"}
            if r["exit_code"] not in (0, 1, 2, 3) or not has_failure_marker:
                record["outcome"] = "failed"
                record["detail"] = f"no genuine test failure marker (exit {r['exit_code']})"
            elif codes - expectation_codes or not (codes & expectation_codes):
                record["outcome"] = "failed"
                record["detail"] = ("witness stopped on a runtime error, not an expectation failure: "
                                    + (", ".join(sorted(codes)) or "no QNT code"))
            else:
                record["outcome"] = "killed"
                record["killed"] = True
                record["detail"] = "witness failed on typechecked mutant"
    return record


def run_baselines(root: Path, quint: str, props: dict, timeout=60):
    """Run each property witness once on an unmodified copy and cache pass/fail."""
    results = {}
    by_module = {}
    for p in props.values():
        if ec.is_quint_backed_property(p) and p.get("witness_run"):
            by_module.setdefault(p["property_module"], set()).add(p["witness_run"])
    for module, runs in sorted(by_module.items()):
        with tempfile.TemporaryDirectory(prefix="marmot-base-") as td:
            tmp = Path(td)
            copy_tree(root, tmp)
            for wr in sorted(runs):
                r = run_witness(quint, tmp, module, wr, timeout=timeout)
                results[wr] = {
                    "passed": witness_passed(r),
                    "exit_code": r["exit_code"],
                    "timed_out": r["timed_out"],
                    "stderr": (r["stderr"] or "")[-300:],
                }
    return results


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--out")
    ap.add_argument("--only")
    ap.add_argument("--quint")
    ap.add_argument("--jobs", type=int, default=8)
    ap.add_argument("--timeout", type=int, default=60)
    ap.add_argument("--skip-baseline", action="store_true")
    args = ap.parse_args(argv)
    root = Path.cwd()
    if (root / "spec").is_dir() is False:
        root = ROOT
    props_doc = yaml.safe_load((root / "spec" / "properties.yaml").read_text())
    muts_doc = yaml.safe_load((root / "spec" / "mutant-targets.yaml").read_text())
    props = {p["property_id"]: p for p in props_doc["properties"]}
    mutants = muts_doc["mutants"]
    if args.only:
        mutants = [m for m in mutants if m["mutant_id"] == args.only]
    quint = find_quint(args.quint, root)
    if not quint:
        print(json.dumps({"ok": False, "error": "quint not found"}))
        return 1
    baseline = {}
    if not args.skip_baseline:
        baseline = run_baselines(root, quint, props, timeout=args.timeout)
        bad = sorted(k for k, v in baseline.items() if not v["passed"])
        if bad:
            res = {"ok": False, "error": "baseline_witness_failed", "failed": bad, "baseline": baseline}
            print(json.dumps(res, indent=2, sort_keys=True))
            return 1
    records = []
    unresolved_prop = []
    for m in mutants:
        p = props.get(m.get("expected_violating_property"))
        if not p:
            unresolved_prop.append(m["mutant_id"])
            records.append({
                "mutant_id": m["mutant_id"],
                "expected_violating_property": m.get("expected_violating_property"),
                "killed": False,
                "outcome": "failed",
                "detail": "expected property does not exist",
            })
            continue
        if not ec.is_quint_backed_property(p) or not p.get("witness_run"):
            records.append({
                "mutant_id": m["mutant_id"],
                "expected_violating_property": p["property_id"],
                "killed": False,
                "outcome": "failed",
                "detail": "expected property has no quint witness run",
            })
            continue
        records.append(None)
    # execute pending ones in parallel
    pending = []
    for i, m in enumerate(mutants):
        if records[i] is None:
            p = props[m["expected_violating_property"]]
            pending.append((i, m, p))
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as ex:
        futs = [ex.submit(run_one, root, quint, m, p, args.timeout) for _, m, p in pending]
        for (i, m, p), fut in zip(pending, futs):
            try:
                records[i] = fut.result()
            except Exception as exc:
                records[i] = {
                    "mutant_id": m["mutant_id"],
                    "expected_violating_property": p["property_id"],
                    "killed": False,
                    "outcome": "failed",
                    "detail": f"runner exception: {exc}",
                }
    records = [r for r in records if r]
    killed = [r for r in records if r["killed"]]
    survived = [r for r in records if r["outcome"] == "survived"]
    invalid = [r for r in records if r["outcome"] == "invalid_mutant"]
    failed = [r for r in records if r["outcome"] in ("failed", "inconclusive")]
    control_kinds = {}
    for r in records:
        k = r.get("control_kind") or "property-mutant"
        d = control_kinds.setdefault(k, {"total": 0, "killed": 0, "survived": 0, "invalid": 0})
        d["total"] += 1
        if r["killed"]:
            d["killed"] += 1
        if r["outcome"] == "survived":
            d["survived"] += 1
        if r["outcome"] == "invalid_mutant":
            d["invalid"] += 1
    per_prop = {}
    for r in records:
        d = per_prop.setdefault(r["expected_violating_property"], {"total": 0, "killed": 0})
        d["total"] += 1
        d["killed"] += 1 if r["killed"] else 0
    for d in per_prop.values():
        d["score"] = round(d["killed"] / d["total"], 4) if d["total"] else 0.0
    ok = ((not survived) and (not failed) and (not invalid)
          and not unresolved_prop and len(records) == len(mutants)
          and len(killed) == len(records))
    res = {
        "schema_version": 1,
        "ok": ok,
        "total": len(records),
        "killed": len(killed),
        "survived": [r["mutant_id"] for r in survived],
        "invalid_mutants": [r["mutant_id"] for r in invalid],
        "failed": [r["mutant_id"] for r in failed],
        "unresolved_property_mutants": unresolved_prop,
        "control_kinds": dict(sorted(control_kinds.items())),
        "equivalent_mutants": {
            "declared": [],
            "note": "No equivalent-mutant waiver is accepted: each mutant must typecheck and make its bound witness fail, except model-repair controls for expected-falsified findings.",
        },
        "per_property": dict(sorted(per_prop.items())),
        "mutants": sorted(records, key=lambda x: x["mutant_id"]),
        "baseline_witnesses": len(baseline),
    }
    if args.out:
        Path(args.out).write_text(json.dumps(res, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({k: res[k] for k in ("ok", "total", "killed", "survived", "invalid_mutants", "failed")}, sort_keys=True))
        for r in records:
            if not r["killed"]:
                print("NOT KILLED", r["mutant_id"], r["outcome"], r.get("detail"))
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
