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
    dispositions = ["verified", "tested", "inherited", "out-of-scope", "uncovered"]
    triage_classes = ["state-machine", "crypto", "encoding", "interop", "advisory", "meta"]
    normative = [o for o in observations if o.get("status") == "normative"]
    draft_obs = [o for o in observations if o.get("status") == "draft"]
    counts = {
        "total": len(observations),
        "normative": len(normative),
        "draft": len(draft_obs),
    }
    for d in dispositions:
        key = d.replace("-", "_")
        counts[f"normative_{key}"] = sum(1 for o in normative if o.get("disposition") == d)
        counts[f"draft_{key}"] = sum(1 for o in draft_obs if o.get("disposition") == d)
        counts[key] = counts[f"normative_{key}"] + counts[f"draft_{key}"]
    counts["triaged_normative"] = sum(1 for o in normative if o.get("triage_status") == "triaged")
    counts["untriaged_normative"] = sum(1 for o in normative if o.get("triage_status") != "triaged")
    counts["agent_checked_records"] = sum(1 for o in observations if o.get("agent_checked") is True)
    counts["reviewed_records"] = sum(1 for o in observations if o.get("reviewed") is True)
    counts["verified_owned_by_property"] = sum(1 for o in observations
                                               if o.get("disposition") == "verified" and o.get("property_ids"))
    counts["verified_unowned"] = sum(1 for o in observations
                                     if o.get("disposition") == "verified" and not o.get("property_ids"))
    triage_class_counts = {
        "normative": {tc: sum(1 for o in normative if o.get("triage_class") == tc) for tc in triage_classes},
        "draft": {tc: sum(1 for o in draft_obs if o.get("triage_class") == tc) for tc in triage_classes},
    }
    doc_stats = {}
    for o in observations:
        path = (o.get("source") or {}).get("path") or "<unknown>"
        st = doc_stats.setdefault(path, {"normative_total": 0, "draft_total": 0,
                                         "dispositions": {d: 0 for d in dispositions},
                                         "triage_classes": {tc: 0 for tc in triage_classes}})
        if o.get("status") == "draft":
            st["draft_total"] += 1
        else:
            st["normative_total"] += 1
        st["dispositions"][o.get("disposition")] = st["dispositions"].get(o.get("disposition"), 0) + 1
        if o.get("triage_class"):
            st["triage_classes"][o.get("triage_class")] = st["triage_classes"].get(o.get("triage_class"), 0) + 1
    zero_normative = {p: s["normative_total"] for p, s in sorted(doc_stats.items())
                      if s["normative_total"] > 0 and s["dispositions"].get("verified", 0) == 0}
    zero_draft = {p: s["draft_total"] for p, s in sorted(doc_stats.items())
                  if s["draft_total"] > 0}
    verified = [o for o in observations if o.get("disposition") == "verified"]
    owned_props = {pid for o in verified for pid in (o.get("property_ids") or [])}
    observation_props = sorted(p["property_id"] for p in properties if p.get("observation") is True)
    observation_set = set(observation_props)
    props_without = sorted(p["property_id"] for p in properties
                           if p["property_id"] not in owned_props
                           and p["property_id"] not in observation_set)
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
        "triage_class_counts": triage_class_counts,
        "document_stats": {p: s for p, s in sorted(doc_stats.items())},
        "zero_coverage_normative": zero_normative,
        "zero_coverage_draft": zero_draft,
        "properties_with_no_obligations": props_without,
        "observation_properties": observation_props,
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
    tc = report["triage_class_counts"]
    lines = [
        "# Coverage report",
        "",
        f"As of: {report['as_of']}",
        "",
        "This report is generated from the v3 registries (`spec/obligations.yaml`,",
        "`spec/obligations-triage.yaml`, `spec/properties.yaml`, `spec/claims.yaml`,",
        "`tla/cfg/bounds.yaml`). Coverage is accounting, not assurance.",
        "",
        "## Obligation coverage",
        "",
        f"- Total obligations: {c['total']} (normative {c['normative']}, draft {c['draft']})",
        f"- Triaged normative obligations: {c['triaged_normative']}/{c['normative']} "
        f"(untriaged {c['untriaged_normative']}); human-reviewed {c['reviewed_records']}, "
        f"agent-checked {c['agent_checked_records']}",
        f"- Dispositions (total): verified {c['verified']}, tested {c['tested']}, "
        f"inherited {c['inherited']}, out-of-scope {c['out_of_scope']}, uncovered {c['uncovered']}",
        f"- Dispositions (normative): verified {c['normative_verified']}, tested {c['normative_tested']}, "
        f"inherited {c['normative_inherited']}, out-of-scope {c['normative_out_of_scope']}, "
        f"uncovered {c['normative_uncovered']}",
        f"- Dispositions (draft): verified {c['draft_verified']}, tested {c['draft_tested']}, "
        f"inherited {c['draft_inherited']}, out-of-scope {c['draft_out_of_scope']}, "
        f"uncovered {c['draft_uncovered']} (draft documents are excluded from assurance)",
        f"- Verified obligations: {c['verified_owned_by_property']} owned by a formal property, "
        f"{c['verified_unowned']} not yet owned",
        "",
        "## Triage classes",
        "",
        f"- Normative: {tc['normative']}",
        f"- Draft: {tc['draft']}",
        "",
        "## Per-document triage",
        "",
        "| Document | Normative | Verified | Tested | Inherited | Out-of-scope | Uncovered | Draft | Draft uncovered |",
        "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for path, s in report["document_stats"].items():
        d = s["dispositions"]
        lines.append(f"| `{path}` | {s['normative_total']} | {d.get('verified', 0)} | {d.get('tested', 0)} | "
                     f"{d.get('inherited', 0)} | {d.get('out-of-scope', 0)} | {d.get('uncovered', 0)} | "
                     f"{s['draft_total']} | {d.get('uncovered', 0) if s['draft_total'] else 0} |")
    lines += [
        "",
        "## Zero-verified documents",
        "",
        f"### Normative documents with no verified obligation ({len(report['zero_coverage_normative'])})",
        "",
    ]
    for path, n in report["zero_coverage_normative"].items():
        lines.append(f"- `{path}`: {n} normative obligation(s), 0 verified")
    lines += ["", f"### Draft documents ({len(report['zero_coverage_draft'])})", ""]
    for path, n in report["zero_coverage_draft"].items():
        lines.append(f"- `{path}`: {n} draft obligation(s)")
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
        "## Observation properties (labelled observation; no owning obligation)",
        "",
        f"Count: {len(report.get('observation_properties') or [])}",
        "",
    ]
    for pid in report.get("observation_properties") or []:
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
        "Coverage is accounting, not assurance. Agent triage records are not human-reviewed; draft evidence,",
        "uncovered obligations, trace witnesses, bounded invariant simulation, ambiguity probes and",
        "reference-oracle self-tests do not count as assurance. No implementation, cryptographic, privacy",
        "or universal protocol claim is established.",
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
