#!/usr/bin/env python3
"""Validate bounds/checker configuration schema v2, soundness notes, explicit
reductions and mapping to the property catalogue. Read-only."""
from __future__ import annotations

import argparse
import json
from pathlib import Path

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent


def validate(root: Path = ROOT):
    errors = []
    path = root / "tla" / "cfg" / "bounds.yaml"
    if not path.is_file():
        return {"ok": False, "errors": ["bounds.yaml missing"]}
    b = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
    props_doc = yaml.safe_load((root / "spec" / "properties.yaml").read_text(encoding="utf-8")) or {}
    props = props_doc.get("properties") or []
    prop_ids = {p.get("property_id") for p in props}

    if b.get("schema_version") != 2:
        errors.append(f"bounds schema_version must be 2, got {b.get('schema_version')}")
    for key in ("bounds_reduction_policy", "exploration_defaults", "models"):
        if key not in b:
            errors.append(f"bounds missing top-level key {key}")
    pol = b.get("bounds_reduction_policy") or {}
    if pol.get("silent_downgrade_forbidden") is not True:
        errors.append("bounds_reduction_policy.silent_downgrade_forbidden must be true")
    if pol.get("universal_claim_requires_proof_scope") is not True:
        errors.append("bounds_reduction_policy.universal_claim_requires_proof_scope must be true")
    if pol.get("violation_outcome") not in ("failed", "inconclusive"):
        errors.append("bounds_reduction_policy.violation_outcome must fail closed")
    ed = b.get("exploration_defaults") or {}
    for key in ("max_states", "max_depth", "timeout_ms"):
        if not isinstance(ed.get(key), int) or ed.get(key) <= 0:
            errors.append(f"exploration_defaults.{key} must be a positive integer")
    if ed.get("incomplete_exploration_outcome") not in ("inconclusive", "failed", "unsupported"):
        errors.append("exploration_defaults.incomplete_exploration_outcome must not be pass")

    models = b.get("models") or {}
    if not isinstance(models, dict) or not models:
        errors.append("bounds.models must be a non-empty mapping")
        models = {}
    by_model_props = {}
    for p in props:
        rel = p.get("model") or ""
        if rel.startswith("protocol/") and rel.endswith(".qnt"):
            by_model_props.setdefault(rel.split("/")[-1][:-4], set()).add(p.get("property_id"))
    mapped_all = set()
    reductions = {}
    for name, m in sorted(models.items()):
        if not isinstance(m, dict):
            errors.append(f"model {name} must be a mapping")
            continue
        for key in ("slice", "config", "model", "checker", "fairness", "constants", "bounds",
                    "timeout_ms", "property_ids", "abstraction_soundness_note"):
            if key not in m:
                errors.append(f"model {name} missing {key}")
        if m.get("slice") not in ("M0", "M1", "M2", "M3", "M4"):
            errors.append(f"model {name} invalid slice {m.get('slice')}")
        if m.get("checker") not in ("quint", "tlc", "apalache"):
            errors.append(f"model {name} invalid checker {m.get('checker')}")
        if not isinstance(m.get("constants"), dict):
            errors.append(f"model {name} constants must be mapping")
        if not isinstance(m.get("bounds"), dict) or not m.get("bounds"):
            errors.append(f"model {name} bounds must be non-empty mapping")
        if not isinstance(m.get("timeout_ms"), int) or m.get("timeout_ms") <= 0:
            errors.append(f"model {name} timeout_ms must be positive integer")
        if not isinstance(m.get("property_ids"), list):
            errors.append(f"model {name} property_ids must be a list")
        note = m.get("abstraction_soundness_note")
        if not isinstance(note, str) or not note.strip():
            errors.append(f"model {name} missing abstraction_soundness_note")
        for key in ("config", "model"):
            rel = m.get(key)
            if rel and not (root / rel).is_file():
                errors.append(f"model {name} {key} file missing: {rel}")
        gt = m.get("generated_tla")
        if gt and not (root / gt).is_file():
            errors.append(f"model {name} generated_tla missing: {gt}")
        for pid in m.get("property_ids") or []:
            mapped_all.add(pid)
            if pid not in prop_ids:
                errors.append(f"model {name} references unknown property {pid}")
        expected = by_model_props.get(name)
        if expected is not None and set(m.get("property_ids") or []) != expected:
            errors.append(f"model {name} property mapping drift: {sorted(set(m.get('property_ids') or []))} != {sorted(expected)}")
        if "bounds_reduction" in m:
            br = m["bounds_reduction"] or {}
            for key in ("original_apalache_length", "reduced_apalache_length", "reason", "soundness_note"):
                if not br.get(key):
                    errors.append(f"model {name} bounds_reduction missing {key}")
            if br.get("reduced_apalache_length", 0) >= br.get("original_apalache_length", 1):
                errors.append(f"model {name} bounds_reduction does not actually record a reduction")
            reductions[name] = br

    liveness_models = b.get("liveness_models") or {}
    if not isinstance(liveness_models, dict) or not liveness_models:
        errors.append("bounds.liveness_models must be a non-empty mapping")
        liveness_models = {}
    for name, lm in sorted(liveness_models.items()):
        if not isinstance(lm, dict):
            errors.append(f"liveness model {name} must be a mapping")
            continue
        for key in ("model", "base_model", "protocol_model", "checker", "configs", "expected",
                    "properties", "fairness", "constants", "bounds", "timeout_ms",
                    "abstraction_soundness_note"):
            if key not in lm:
                errors.append(f"liveness model {name} missing {key}")
        if lm.get("checker") != "tlc":
            errors.append(f"liveness model {name} checker must be tlc")
        if lm.get("expected") != "fair-satisfied-unfair-violated":
            errors.append(f"liveness model {name} must pair fair satisfaction with unfair violation")
        if not isinstance(lm.get("properties"), list) or not lm.get("properties"):
            errors.append(f"liveness model {name} properties must be non-empty list")
        cfgs = lm.get("configs") or {}
        if not isinstance(cfgs, dict) or set(cfgs.keys()) != {"fair", "unfair"}:
            errors.append(f"liveness model {name} configs must define fair and unfair")
        else:
            for kind, rel in cfgs.items():
                if not isinstance(rel, str) or not (root / rel).is_file():
                    errors.append(f"liveness model {name} {kind} config missing: {rel}")
        for key in ("model", "base_model", "protocol_model"):
            rel = lm.get(key)
            if not isinstance(rel, str) or not (root / rel).is_file():
                errors.append(f"liveness model {name} {key} file missing: {rel}")
        if not isinstance(lm.get("fairness"), str) or not lm.get("fairness").strip():
            errors.append(f"liveness model {name} missing fairness premise")
        if not isinstance(lm.get("abstraction_soundness_note"), str) or not lm.get("abstraction_soundness_note").strip():
            errors.append(f"liveness model {name} missing abstraction_soundness_note")
        if not isinstance(lm.get("constants"), dict):
            errors.append(f"liveness model {name} constants must be mapping")
        if not isinstance(lm.get("bounds"), dict) or not lm.get("bounds"):
            errors.append(f"liveness model {name} bounds must be non-empty mapping")
        if not isinstance(lm.get("timeout_ms"), int) or lm.get("timeout_ms") <= 0:
            errors.append(f"liveness model {name} timeout_ms must be positive integer")

    # every quint property must have its model mapped
    for p in props:
        if p.get("config") != "tla/cfg/bounds.yaml":
            errors.append(f"property {p.get('property_id')} config must reference tla/cfg/bounds.yaml")
        rel = p.get("model") or ""
        if p.get("checker") == "quint" and rel.startswith("protocol/"):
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
        "bounds_reductions": reductions,
        "liveness_model_count": len(liveness_models),
        "liveness_models": sorted(liveness_models),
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
