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
import re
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


def _norm(text: str) -> str:
    return re.sub(r"\s+", " ", text).strip()


def check_upstream_refs(root: Path, entry):
    """Every upstream reference must be {path, lines: [first, last], quote} and the
    quote must occur in exactly those lines of spec-source/."""
    errors = []
    refs = entry.get("upstream_refs") or []
    if not refs:
        errors.append("no upstream_refs")
    for ref in refs:
        if not isinstance(ref, dict) or not ref.get("path") or not ref.get("quote") \
                or not isinstance(ref.get("lines"), list) or len(ref["lines"]) != 2:
            errors.append(f"upstream ref is not {{path, lines:[a,b], quote}}: {ref!r}")
            continue
        f = root / "spec-source" / ref["path"]
        first, last = int(ref["lines"][0]), int(ref["lines"][1])
        if not f.is_file():
            errors.append(f"{ref['path']}: file not found in spec-source")
            continue
        lines = f.read_text(encoding="utf-8").splitlines()
        if not (1 <= first <= last <= len(lines)):
            errors.append(f"{ref['path']}:{first}-{last}: line range out of bounds")
            continue
        if _norm(ref["quote"]) not in _norm(" ".join(lines[first - 1:last])):
            errors.append(f"{ref['path']}:{first}-{last}: quote not found: {ref['quote']!r}")
    return errors


def check_registry(root: Path, doc):
    """Registry-level consistency between spec/ambiguities.yaml and the oracle:
    each oracle variant switch belongs to one registered ambiguity with the same
    variant ids, and withdrawn ambiguities have no switch, probe or module."""
    errors = []
    common = importlib.import_module("_common")
    ref = common.load_reference()
    registered = {a["ambiguity_id"]: a for a in doc.get("ambiguities") or []}
    by_amb = {}
    for key, aid in ref.VARIANT_AMBIGUITY.items():
        by_amb[aid] = key
        if aid not in registered:
            errors.append(f"oracle variant key {key} belongs to unregistered ambiguity {aid}")
    if set(ref.VARIANT_AMBIGUITY) != set(ref.ALLOWED_VARIANT_VALUES):
        errors.append("oracle variant keys without a registered ambiguity: "
                      + ",".join(sorted(set(ref.ALLOWED_VARIANT_VALUES) - set(ref.VARIANT_AMBIGUITY))))
    for aid, amb in registered.items():
        key = by_amb.get(aid)
        if key is None:
            errors.append(f"{aid}: no oracle variant switch")
            continue
        ids = {v.get("id") for v in amb.get("variants") or []}
        if ids != set(ref.ALLOWED_VARIANT_VALUES[key]):
            errors.append(f"{aid}: variant ids {sorted(ids)} != oracle values {sorted(ref.ALLOWED_VARIANT_VALUES[key])}")
    withdrawn = {}
    for w in doc.get("withdrawn") or []:
        wid = w.get("ambiguity_id")
        errs = check_upstream_refs(root, w)
        if wid in registered:
            errs.append("withdrawn id is also registered")
        if wid in by_amb:
            errs.append("withdrawn id still has an oracle variant switch")
        if w.get("variants") or w.get("property_id"):
            errs.append("withdrawn entry must not carry variants or a property_id")
        if not w.get("withdrawn_reason"):
            errs.append("withdrawn entry needs withdrawn_reason")
        withdrawn[wid] = {"upstream_refs_ok": not errs, "errors": errs}
        errors.extend(f"{wid}: {e}" for e in errs)
    return errors, withdrawn


def run_all(root: Path = ROOT, seed: int = 0, only=None, offline: bool = False):
    doc = yaml.safe_load((root / "spec" / "ambiguities.yaml").read_text())
    if str(VARIANTS) not in sys.path:
        sys.path.insert(0, str(VARIANTS))
    probes = {}
    ok = True
    registry_errors, withdrawn = check_registry(root, doc)
    if registry_errors:
        ok = False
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
        ref_errors = check_upstream_refs(root, amb)
        record["upstream_refs"] = [f"{r.get('path')}:{r.get('lines', ['?', '?'])[0]}-{r.get('lines', ['?', '?'])[-1]}"
                                   for r in amb.get("upstream_refs") or [] if isinstance(r, dict)]
        record["upstream_refs_ok"] = not ref_errors
        if ref_errors:
            ok = False
            record["upstream_ref_errors"] = ref_errors
        if amb.get("lean"):
            record["lean"] = amb["lean"]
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
        "registry_errors": registry_errors,
        "withdrawn": withdrawn,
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
            "registry_errors": res["registry_errors"], "withdrawn": sorted(res["withdrawn"]),
        }, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
