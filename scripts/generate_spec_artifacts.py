#!/usr/bin/env python3
"""Generate/refresh obligation, property-ownership and claim-obligation registries."""
from __future__ import annotations
import argparse, datetime, json
from pathlib import Path
import yaml
from spec_registry import ROOT, SPEC, UPSTREAM_SPEC_URL, extract_obligations, compute_ownership, pinned_spec_source_commit, submodule_spec_url

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true", help="verify registries are current without writing")
    args = ap.parse_args()
    obligations, review = extract_obligations()
    props_path = SPEC / "properties.yaml"
    claims_path = SPEC / "claims.yaml"
    properties_data = yaml.safe_load(props_path.read_text())
    claims_data = yaml.safe_load(claims_path.read_text())
    properties_data, claims_data = compute_ownership(obligations, properties_data, claims_data)
    obligations_doc = {
        "schema_version": 1,
        "generated_by": "scripts/generate_spec_artifacts.py",
        "source": "specification tree at pinned baseline",
        "spec_source": {
            "path": "spec-source",
            "upstream": submodule_spec_url(ROOT) or "",
            "pinned_commit": pinned_spec_source_commit(ROOT),
        },
        "counts": {
            "total": len(obligations),
            "mapped": sum(1 for o in obligations if o["disposition"] == "mapped"),
            "uncovered": sum(1 for o in obligations if o["disposition"] == "uncovered"),
            "normative": sum(1 for o in obligations if o["status"] == "normative"),
            "draft": sum(1 for o in obligations if o["status"] == "draft"),
        },
        "obligations": obligations,
    }
    def dump_yaml(data):
        return yaml.safe_dump(data, sort_keys=False, allow_unicode=True, default_flow_style=False, width=120)
    outputs = {
        SPEC / "obligations.yaml": dump_yaml(obligations_doc),
        props_path: dump_yaml(properties_data),
        claims_path: dump_yaml(claims_data),
    }
    # Enforce uncovered/expired review deadlines: expired uncovered obligations
    # fail the registry gate instead of being silently carried forever.
    as_of = datetime.date.today()
    expired = []
    for ob in obligations:
        unc = ob.get("uncovered")
        if isinstance(unc, dict) and unc.get("expiry"):
            try:
                exp = datetime.date.fromisoformat(str(unc["expiry"]))
            except ValueError:
                expired.append({"obligation_id": ob["obligation_id"], "expiry": unc.get("expiry"), "error": "invalid_expiry"})
                continue
            if exp < as_of:
                expired.append({"obligation_id": ob["obligation_id"], "expiry": unc.get("expiry")})
    if args.check:
        stale = []
        for path, content in outputs.items():
            if not path.exists() or path.read_text() != content:
                stale.append(str(path.relative_to(ROOT)))
        if stale or expired:
            print(json.dumps({"ok": False, "stale": stale, "expired_uncovered": expired[:20],
                              "expired_count": len(expired)}, sort_keys=True))
            return 1
        print(json.dumps({"ok": True, "counts": obligations_doc["counts"], "as_of": as_of.isoformat()}, sort_keys=True))
        return 0
    for path, content in outputs.items():
        path.write_text(content, encoding="utf-8")
    print(json.dumps({"ok": not expired, "counts": obligations_doc["counts"],
                      "as_of": as_of.isoformat(), "expired_uncovered": expired[:20], "expired_count": len(expired),
                      "written": [str(p.relative_to(ROOT)) for p in outputs]}, sort_keys=True))
    return 1 if expired else 0

if __name__ == "__main__":
    raise SystemExit(main())
