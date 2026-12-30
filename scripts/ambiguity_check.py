#!/usr/bin/env python3
"""Run all specification ambiguity probes against competing variant modules.

A differing result is a first-class falsified finding, not a pass: probes are
acceptable only when the observed comparison matches the recorded
expected_comparison, and are reported as ambiguity-probe evidence.
"""
from __future__ import annotations

import argparse
import importlib.util
import json
import sys
from pathlib import Path

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
VARIANTS = ROOT / "oracle" / "variants"


def load_module(path: Path):
    spec = importlib.util.spec_from_file_location("marmot_amb_" + path.stem, path)
    mod = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = mod
    spec.loader.exec_module(mod)
    return mod


def run_all(root: Path = ROOT, seed: int = 0, only=None, offline: bool = False):
    doc = yaml.safe_load((root / "spec" / "ambiguities.yaml").read_text())
    if str(VARIANTS) not in sys.path:
        sys.path.insert(0, str(VARIANTS))
    probes = {}
    ok = True
    for amb in doc.get("ambiguities") or []:
        aid = amb["ambiguity_id"]
        if only and aid != only:
            continue
        expected = amb.get("expected_comparison")
        prop = amb.get("property_id")
        record = {
            "ambiguity_id": aid,
            "property_id": prop,
            "expected_comparison": expected,
            "evidence_class": "ambiguity-probe",
            "resolution_status": amb.get("resolution_status"),
        }
        try:
            module_path = root / (amb.get("variants") or [{}])[0].get("module")
            mod = load_module(module_path)
            res = mod.compare_variants(seed=seed)
            actual = "differ" if res.get("differ") else "agree"
            matched = actual == expected
            record.update({
                "actual_comparison": actual,
                "expected_outcome_matched": matched,
                "cases_checked": res.get("cases_checked"),
                "differing_cases": res.get("differing_cases"),
                "variants": res.get("variants"),
                "outcome": "falsified" if actual == "differ" else "passed",
                "evidence_kind": "ambiguity_finding" if actual == "differ" else "ambiguity_agreement",
                "witness": res.get("witness"),
            })
            if res.get("witness"):
                import importlib
                common = importlib.import_module("_common")
                ref = common.load_reference()
                record["witness_digest"] = ref.digest(res["witness"]["scenario"])
            if not matched:
                ok = False
                record["error"] = f"expected {expected} but variants produced {actual}"
        except Exception as exc:  # pragma: no cover - surfaced as structured failure
            ok = False
            record.update({
                "outcome": "failed",
                "expected_outcome_matched": False,
                "error": f"{type(exc).__name__}: {exc}",
            })
        probes[aid] = record
    return {
        "schema_version": 1,
        "offline": bool(offline),
        "seed": seed,
        "ok": ok,
        "probe_count": len(probes),
        "differing": sorted(k for k, v in probes.items() if v.get("actual_comparison") == "differ"),
        "probes": probes,
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--offline", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--out")
    ap.add_argument("--only")
    ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--root", default=str(ROOT))
    args = ap.parse_args(argv)
    if args.offline:
        # Enforce the offline assertion instead of merely recording it.
        here = Path(__file__).resolve().parent
        if str(here) not in sys.path:
            sys.path.insert(0, str(here))
        import hermetic
        import os
        os.environ["MARMOT_OFFLINE"] = "1"
        hermetic.install_offline_guard()
    res = run_all(Path(args.root), seed=args.seed, only=args.only, offline=args.offline)
    if args.out:
        Path(args.out).parent.mkdir(parents=True, exist_ok=True)
        Path(args.out).write_text(json.dumps(res, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({
            "ok": res["ok"], "probe_count": res["probe_count"], "differing": res["differing"],
            "outcomes": {k: v.get("outcome") for k, v in res["probes"].items()},
        }, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
