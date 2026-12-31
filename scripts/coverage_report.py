#!/usr/bin/env python3
"""Render current obligation/coverage accounting from the v2 spec registries.

This replaces the legacy v1 clause/claim coverage report. Coverage is
accounting only: keyword-regex mappings are heuristic-unreviewed and are not
counted as substantive coverage or assurance; draft obligations are never
mapped; zero-coverage documents, properties without obligations and unclaimed
models are listed explicitly.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
from pathlib import Path

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent


def _load(path: Path):
    return yaml.safe_load(path.read_text(encoding="utf-8")) or {}


def build_report(root: Path = ROOT, as_of: str | None = None):
    spec = root / "spec"
    observations = (_load(spec / "obligations.yaml").get("obligations") or [])
    properties = (_load(spec / "properties.yaml").get("properties") or [])
    claims = (_load(spec / "claims.yaml").get("claims") or [])
    bounds = _load(root / "tla" / "cfg" / "bounds.yaml") if (root / "tla" / "cfg" / "bounds.yaml").exists() else {}
    mapped = [o for o in observations if o.get("disposition") == "mapped"]
    uncovered = [o for o in observations if o.get("disposition") == "uncovered"]
    heuristic = [o for o in mapped if (o.get("mapping") or {}).get("review_status") == "heuristic-unreviewed"]
    reviewed = [o for o in mapped if (o.get("mapping") or {}).get("reviewed") is True]
    counts = {
        "total": len(observations),
        "normative": sum(1 for o in observations if o.get("status") == "normative"),
        "draft": sum(1 for o in observations if o.get("status") == "draft"),
        "mapped": len(mapped),
        "mapped_normative": sum(1 for o in mapped if o.get("status") == "normative"),
        "mapped_draft": sum(1 for o in mapped if o.get("status") == "draft"),
        "mapped_heuristic_unreviewed": len(heuristic),
        "mapped_substantively_reviewed": len(reviewed),
        "uncovered": len(uncovered),
        "uncovered_normative": sum(1 for o in uncovered if o.get("status") == "normative"),
        "uncovered_draft": sum(1 for o in uncovered if o.get("status") == "draft"),
    }
    doc_stats = {}
    for o in observations:
        path = (o.get("source") or {}).get("path") or "<unknown>"
        st = doc_stats.setdefault(path, {"normative_total": 0, "normative_mapped": 0,
                                         "draft_total": 0, "draft_mapped": 0})
        if o.get("status") == "draft":
            st["draft_total"] += 1
            if o.get("disposition") == "mapped":
                st["draft_mapped"] += 1
        else:
            st["normative_total"] += 1
            if o.get("disposition") == "mapped":
                st["normative_mapped"] += 1
    zero_normative = {p: s["normative_total"] for p, s in sorted(doc_stats.items())
                      if s["normative_total"] > 0 and s["normative_mapped"] == 0}
    zero_draft = {p: s["draft_total"] for p, s in sorted(doc_stats.items())
                  if s["draft_total"] > 0 and s["draft_mapped"] == 0}
    # Ownership is read from the obligations themselves (the generated source of
    # truth), not from properties.yaml's cached `owning_obligation_ids`, which can
    # lag behind a regeneration.
    owned_props = {pid for o in mapped for pid in (o.get("property_ids") or [])}
    props_without = sorted(p["property_id"] for p in properties if p["property_id"] not in owned_props)
    model_names = sorted((bounds.get("models") or {}).keys())
    claimed = set()
    for p in properties:
        mrel = p.get("model") or ""
        if mrel.startswith("protocol/") and mrel.endswith(".qnt"):
            claimed.add(mrel[len("protocol/"):-len(".qnt")])
    unclaimed = sorted(m for m in model_names if m not in claimed)
    legacy_claims = []
    for p in sorted((root / "claims" / "claims").glob("*.yaml")):
        d = _load(p)
        legacy_claims.extend(d.get("claims") or [])
    active_claims = sorted(c["claim_id"] for c in claims if c.get("status") == "active")
    report = {
        "as_of": as_of or dt.date.today().isoformat(),
        "counts": counts,
        "zero_coverage_normative": zero_normative,
        "zero_coverage_draft": zero_draft,
        "properties_with_no_obligations": props_without,
        "unclaimed_models": unclaimed,
        "model_names": model_names,
        "spec_claims_total": len(claims),
        "spec_claims_active": len(active_claims),
        "legacy_claims_total": len(legacy_claims),
        "legacy_claims_active": sum(1 for c in legacy_claims if c.get("status") == "active"),
    }
    return report


def render(report: dict) -> str:
    c = report["counts"]
    lines = [
        "# Coverage report",
        "",
        f"As of: {report['as_of']}",
        "",
        "This report is generated from the v2 registries (`spec/obligations.yaml`,",
        "`spec/properties.yaml`, `spec/claims.yaml`, `tla/cfg/bounds.yaml`). Coverage is",
        "accounting, not assurance.",
        "",
        "## Obligation coverage",
        "",
        f"- Total obligations: {c['total']} (normative {c['normative']}, draft {c['draft']})",
        f"- Mapped: {c['mapped']} — normative {c['mapped_normative']}, draft {c['mapped_draft']}",
        f"- Mapping review: {c['mapped_substantively_reviewed']} substantively reviewed; "
        f"{c['mapped_heuristic_unreviewed']} heuristic-unreviewed (keyword regex, not assurance)",
        f"- Uncovered: {c['uncovered']} — normative {c['uncovered_normative']}, draft {c['uncovered_draft']}",
        "- Draft-document obligations are always dispositioned uncovered (candidate property hints only); "
        "they never count as mapped coverage.",
        "",
        "## Zero-coverage documents",
        "",
        f"### Normative documents with no mapped obligation ({len(report['zero_coverage_normative'])})",
        "",
    ]
    for path, n in report["zero_coverage_normative"].items():
        lines.append(f"- `{path}`: {n} normative obligation(s), 0 mapped")
    lines += ["", f"### Draft documents with no mapped obligation ({len(report['zero_coverage_draft'])})", ""]
    for path, n in report["zero_coverage_draft"].items():
        lines.append(f"- `{path}`: {n} draft obligation(s), 0 mapped")
    lines += [
        "",
        "## Properties with no owning obligations",
        "",
        f"Count: {len(report['properties_with_no_obligations'])}",
        "",
    ]
    for pid in report["properties_with_no_obligations"]:
        lines.append(f"- {pid}")
    lines += [
        "",
        "## Models not bound to any property",
        "",
        f"Count: {len(report['unclaimed_models'])} of {len(report['model_names'])} model(s): "
        + (", ".join(report["unclaimed_models"]) or "none"),
        "",
        "## Claim registers",
        "",
        f"- v2 generated spec/claims.yaml: {report['spec_claims_total']} claims ({report['spec_claims_active']} active)",
        f"- Legacy v1 claims/claims/*.yaml: {report['legacy_claims_total']} claims ({report['legacy_claims_active']} active; "
        "retired/deprecated because the legacy evidence/ directory is gitignored and absent)",
        "",
        "## Non-claims",
        "",
        "Coverage is accounting, not assurance. Heuristic mappings, draft evidence, uncovered obligations,",
        "trace witnesses, bounded invariant simulation, ambiguity probes and reference-oracle self-tests",
        "do not count as assurance. No implementation, cryptographic, privacy or universal protocol claim",
        "is established.",
        "",
    ]
    return "\n".join(lines)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--write-report", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--as-of", dest="as_of", help="YYYY-MM-DD printed as the report date (default: today)")
    args = ap.parse_args()
    if args.as_of:
        dt.date.fromisoformat(args.as_of)
    rep = build_report(as_of=args.as_of)
    text = render(rep)
    if args.write_report:
        (ROOT / "reports" / "coverage-report.md").write_text(text, encoding="utf-8")
    if args.json:
        print(json.dumps(rep, indent=2, sort_keys=True))
    else:
        print(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
