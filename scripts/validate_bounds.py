#!/usr/bin/env python3
"""Validate bounds/model configuration schema v3, soundness notes, constant
cross-checks and property mappings. Read-only."""
from __future__ import annotations

import argparse
import json
import re
from pathlib import Path

import yaml

import evidence_classes as ec

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent

LEGACY_LIFECYCLE_VALS = (
    "Stable", "PendingPublish", "Merging", "Recovering",
    "Unrecoverable", "Disbanded", "Reinitialized",
)


def _read(path: Path) -> str:
    return path.read_text(encoding="utf-8") if path.is_file() else ""


def extract_model_constants(root: Path, model_rel: str) -> dict:
    """Extract literal constants and set cardinalities from the model and its
    imported types module so bounds constants cannot silently drift."""
    model_text = _read(root / model_rel)
    types_text = _read(root / "protocol" / "types.qnt")
    vals = {}
    for text in (types_text, model_text):
        for m in re.finditer(r"pure val (\w+)\s*=\s*(\d+)\b", text):
            vals.setdefault(m.group(1), int(m.group(2)))
        for m in re.finditer(r"pure val (\w+)\s*=\s*Set\(([^)]*)\)", text):
            items = [x for x in m.group(2).split(",") if x.strip()]
            vals.setdefault(m.group(1), len(items))
    vals["clients"] = len(re.findall(r'mkInitialClient\("(?!\?)', model_text))
    vals["lifecycle_states"] = len(re.findall(
        r"pure val (" + "|".join(LEGACY_LIFECYCLE_VALS) + r")\s*=\s*\d+", types_text))
    return vals


def validate(root: Path = ROOT):
    errors = []
    path = root / "tla" / "cfg" / "bounds.yaml"
    if not path.is_file():
        return {"ok": False, "errors": ["bounds.yaml missing"]}
    b = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
    props_doc = yaml.safe_load((root / "spec" / "properties.yaml").read_text(encoding="utf-8")) or {}
    props = props_doc.get("properties") or []
    prop_ids = {p.get("property_id") for p in props}

    if b.get("schema_version") != 3:
        errors.append(f"bounds schema_version must be 3, got {b.get('schema_version')}")
    for key in ("bounds_reduction_policy", "invariant_defaults", "models", "retired_legacy_modelchecking"):
        if key not in b:
            errors.append(f"bounds missing top-level key {key}")
    pol = b.get("bounds_reduction_policy") or {}
    if pol.get("silent_downgrade_forbidden") is not True:
        errors.append("bounds_reduction_policy.silent_downgrade_forbidden must be true")
    if pol.get("universal_claim_requires_proof_scope") is not True:
        errors.append("bounds_reduction_policy.universal_claim_requires_proof_scope must be true")
    if pol.get("violation_outcome") not in ("failed", "inconclusive"):
        errors.append("bounds_reduction_policy.violation_outcome must fail closed")

    inv = b.get("invariant_defaults") or {}
    for key in ("max_samples", "max_steps", "seed", "timeout_ms"):
        if not isinstance(inv.get(key), int) or inv.get(key) <= 0:
            errors.append(f"invariant_defaults.{key} must be a positive integer")
    # Floors: a bound small enough to hide violations is not accepted.
    MIN_SAMPLES, MIN_STEPS, MIN_SEEDS = 1000, 15, 3
    if isinstance(inv.get("max_samples"), int) and inv["max_samples"] < MIN_SAMPLES:
        errors.append(f"invariant_defaults.max_samples must be at least {MIN_SAMPLES}")
    if isinstance(inv.get("max_steps"), int) and inv["max_steps"] < MIN_STEPS:
        errors.append(f"invariant_defaults.max_steps must be at least {MIN_STEPS}")
    seeds = inv.get("seeds")
    if (not isinstance(seeds, list) or len(set(seeds)) < MIN_SEEDS
            or not all(isinstance(x, int) and x > 0 for x in seeds)):
        errors.append(f"invariant_defaults.seeds must list at least {MIN_SEEDS} distinct positive integers")
    elif inv.get("seed") != seeds[0]:
        errors.append("invariant_defaults.seed must equal the first entry of invariant_defaults.seeds")
    if inv.get("exhaustive") is not False:
        errors.append("invariant_defaults.exhaustive must be false (bounded simulation is non-exhaustive)")
    if inv.get("universal_claim") is not False:
        errors.append("invariant_defaults.universal_claim must be false")

    retired = b.get("retired_legacy_modelchecking") or {}
    if retired.get("status") != "retired-not-evidence":
        errors.append("retired_legacy_modelchecking.status must be retired-not-evidence")
    if retired.get("evidence_claimed") is not False:
        errors.append("retired_legacy_modelchecking.evidence_claimed must be false")

    models = b.get("models") or {}
    if not isinstance(models, dict) or not models:
        errors.append("bounds.models must be a non-empty mapping")
        models = {}
    liveness_pids = {
        p.get("property_id") for p in props
        if isinstance(p, dict) and p.get("checker") == "tlc"
        and (p.get("quantifiers") or {}).get("scope") == "liveness"
    }
    liveness_doc = {}
    lpath = root / "tla" / "cfg" / "liveness.yaml"
    if lpath.is_file():
        liveness_doc = yaml.safe_load(lpath.read_text(encoding="utf-8")) or {}
    liveness_models = sorted((liveness_doc.get("cases") or {}).keys())
    if liveness_pids and not lpath.is_file():
        errors.append("liveness properties registered but tla/cfg/liveness.yaml missing")
    elif lpath.is_file():
        import sys as _sys
        if str(HERE) not in _sys.path:
            _sys.path.insert(0, str(HERE))
        import liveness_checks as _lv
        for e in _lv.validate_config(root, liveness_doc, props_doc):
            errors.append(f"liveness config: {e.get('message')}")
    by_model_props = {}
    for p in props:
        if p.get("property_id") in liveness_pids:
            continue
        rel = p.get("model") or ""
        if rel.startswith("protocol/") and rel.endswith(".qnt"):
            by_model_props.setdefault(rel.split("/")[-1][:-4], set()).add(p.get("property_id"))
    mapped_all = set()
    constants_checked = {}
    for name, m in sorted(models.items()):
        if not isinstance(m, dict):
            errors.append(f"model {name} must be a mapping")
            continue
        for key in ("slice", "model", "generated_tla", "checker", "constants", "bounds",
                    "timeout_ms", "property_ids", "abstraction_soundness_note"):
            if key not in m:
                errors.append(f"model {name} missing {key}")
        if m.get("slice") not in ("M0", "M1", "M2", "M3", "M4"):
            errors.append(f"model {name} invalid slice {m.get('slice')}")
        if m.get("checker") != "quint-bounded-simulation":
            errors.append(f"model {name} checker must be quint-bounded-simulation, got {m.get('checker')}")
        if not isinstance(m.get("constants"), dict):
            errors.append(f"model {name} constants must be mapping")
        bounds = m.get("bounds")
        if not isinstance(bounds, dict) or not bounds:
            errors.append(f"model {name} bounds must be non-empty mapping")
        else:
            for key in ("max_samples", "max_steps"):
                if not isinstance(bounds.get(key), int) or bounds.get(key) <= 0:
                    errors.append(f"model {name} bounds.{key} must be a positive integer")
                elif isinstance(inv.get(key), int) and bounds[key] < inv[key]:
                    # invariant_checks.py runs each model at its own declared budget,
                    # floored at invariant_defaults. A model may raise the budget when
                    # random sampling needs more traces to reach its non-vacuity
                    # predicates; a figure below the default would be a silent downgrade.
                    errors.append(f"model {name} bounds.{key} must be at least invariant_defaults.{key}")
        if not isinstance(m.get("timeout_ms"), int) or m.get("timeout_ms") <= 0:
            errors.append(f"model {name} timeout_ms must be positive integer")
        if not isinstance(m.get("property_ids"), list):
            errors.append(f"model {name} property_ids must be a list")
        note = m.get("abstraction_soundness_note")
        if not isinstance(note, str) or not note.strip():
            errors.append(f"model {name} missing abstraction_soundness_note")
        for key in ("model", "generated_tla"):
            rel = m.get(key)
            if not rel or not (root / rel).is_file():
                errors.append(f"model {name} {key} file missing: {rel}")
        gt = m.get("generated_tla")
        if gt and (root / gt).is_file():
            first = (root / gt).read_text(encoding="utf-8", errors="replace").splitlines()[:1]
            if not first or f"MODULE {name}" not in first[0]:
                errors.append(f"model {name} generated_tla module header does not match {name}")
        # Cross-check declared constants against protocol model and imported types.
        model_rel = m.get("model") or ""
        if model_rel and (root / model_rel).is_file() and isinstance(m.get("constants"), dict):
            extracted = extract_model_constants(root, model_rel)
            checked = {}
            for cname, cval in sorted(m["constants"].items()):
                if cname not in extracted:
                    errors.append(f"model {name} constant {cname} is not cross-checkable in {model_rel}")
                elif extracted[cname] != cval:
                    errors.append(
                        f"model {name} constant {cname}={cval!r} disagrees with model source value {extracted[cname]!r}")
                else:
                    checked[cname] = cval
            constants_checked[name] = checked
        for pid in m.get("property_ids") or []:
            mapped_all.add(pid)
            if pid not in prop_ids:
                errors.append(f"model {name} references unknown property {pid}")
        expected = by_model_props.get(name)
        if expected is not None and set(m.get("property_ids") or []) != expected:
            errors.append(f"model {name} property mapping drift: {sorted(set(m.get('property_ids') or []))} != {sorted(expected)}")

    for p in props:
        if p.get("property_id") not in liveness_pids:
            if p.get("config") != "tla/cfg/bounds.yaml":
                errors.append(f"property {p.get('property_id')} config must reference tla/cfg/bounds.yaml")
        rel = p.get("model") or ""
        if ec.is_quint_backed_property(p) and rel.startswith("protocol/"):
            name = rel.split("/")[-1][:-4]
            if p.get("property_id") not in (models.get(name, {}).get("property_ids") or []):
                errors.append(f"property {p.get('property_id')} not mapped in bounds model {name}")
        ba = p.get("bounds_and_abstraction") or {}
        if not ba.get("soundness_note") or not isinstance(ba.get("constants"), dict):
            errors.append(f"property {p.get('property_id')} missing soundness note/constants")
    return {
        "ok": not errors,
        "errors": errors,
        "schema_version": b.get("schema_version"),
        "model_count": len(models),
        "mapped_property_count": len(mapped_all),
        "constants_checked": constants_checked,
        "retired_legacy_modelchecking": retired.get("status"),
        "liveness_model_count": len(liveness_models),
        "liveness_models": liveness_models,
        "liveness_property_count": len(liveness_pids),
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--root", default=str(ROOT))
    args = ap.parse_args(argv)
    res = validate(Path(args.root))
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({"ok": res["ok"], "errors": res["errors"], "schema_version": res.get("schema_version")}, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
