#!/usr/bin/env python3
"""Generate/refresh obligation, property-ownership and claim-obligation registries.

  --check              verify all three registries are current; writes nothing
  --only obligations   write (or, with --check, verify) spec/obligations.yaml only.
                       spec/properties.yaml and spec/claims.yaml are not opened for
                       writing, so hand edits and comments in them are untouched.
  --as-of YYYY-MM-DD   date used for the uncovered-expiry test. Default: the
                       baseline commit date (git show -s --format=%cs HEAD), so the
                       result is deterministic and does not depend on the wall clock.
                       The date used is always printed as `as_of`, and `as_of_source`
                       says whether it came from the flag or the baseline commit.

Extraction rules are documented in scripts/spec_registry.py.
"""
from __future__ import annotations
import argparse, datetime, json
import subprocess
from pathlib import Path
import yaml
from spec_registry import ROOT, SPEC, UPSTREAM_SPEC_URL, extract_obligations, compute_ownership, excluded_documents, pinned_spec_source_commit, submodule_spec_url

def baseline_commit_date(root: Path):
    """Return the baseline commit date (HEAD committer date, YYYY-MM-DD) or None."""
    try:
        r = subprocess.run(
            ["git", "-C", str(root), "show", "-s", "--format=%cs", "HEAD"],
            capture_output=True, text=True, timeout=30,
        )
    except Exception:
        return None
    if r.returncode != 0:
        return None
    value = (r.stdout or "").strip().splitlines()
    if not value:
        return None
    try:
        return datetime.date.fromisoformat(value[0].strip())
    except ValueError:
        return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true", help="verify registries are current without writing")
    ap.add_argument("--only", choices=["obligations"], help="restrict write/check to spec/obligations.yaml")
    ap.add_argument("--as-of", dest="as_of", help="YYYY-MM-DD date for the uncovered-expiry test (default: baseline commit date)")
    args = ap.parse_args()
    if args.as_of:
        try:
            as_of = datetime.date.fromisoformat(args.as_of)
        except ValueError:
            ap.error(f"--as-of must be YYYY-MM-DD, got {args.as_of!r}")
        as_of_source = "--as-of"
    else:
        as_of = baseline_commit_date(ROOT)
        if as_of is None:
            ap.error("cannot derive as_of from the baseline commit date (git show -s --format=%cs HEAD); pass --as-of explicitly")
        as_of_source = "baseline-commit"
    obligations, review = extract_obligations()
    props_path = SPEC / "properties.yaml"
    claims_path = SPEC / "claims.yaml"
    properties_data = yaml.safe_load(props_path.read_text())
    claims_data = yaml.safe_load(claims_path.read_text())
    properties_data, claims_data = compute_ownership(obligations, properties_data, claims_data)
    def _count(status_filter, disposition_filter=None):
        rows = [o for o in obligations if status_filter is None or o["status"] == status_filter]
        if disposition_filter is None:
            return len(rows)
        return sum(1 for o in rows if o["disposition"] == disposition_filter)

    counts = {
        "total": len(obligations),
        "normative": _count("normative"),
        "draft": _count("draft"),
        "verified": _count(None, "verified"),
        "tested": _count(None, "tested"),
        "inherited": _count(None, "inherited"),
        "out-of-scope": _count(None, "out-of-scope"),
        "uncovered": _count(None, "uncovered"),
        "verified_normative": _count("normative", "verified"),
        "tested_normative": _count("normative", "tested"),
        "inherited_normative": _count("normative", "inherited"),
        "out_of_scope_normative": _count("normative", "out-of-scope"),
        "uncovered_normative": _count("normative", "uncovered"),
        "uncovered_draft": _count("draft", "uncovered"),
        "triaged_normative": sum(1 for o in obligations
                                 if o["status"] == "normative" and o.get("triage_status") == "triaged"),
        "untriaged_normative": sum(1 for o in obligations
                                   if o["status"] == "normative" and o.get("triage_status") == "untriaged"),
        "verified_owned_by_property": sum(1 for o in obligations
                                          if o["disposition"] == "verified" and o.get("property_ids")),
    }
    obligations_doc = {
        "schema_version": 3,
        "generated_by": "scripts/generate_spec_artifacts.py",
        "source": "specification tree at pinned baseline",
        "spec_source": {
            "path": "spec-source",
            "upstream": submodule_spec_url(ROOT) or "",
            "pinned_commit": pinned_spec_source_commit(ROOT),
        },
        "counts": counts,
        # One obligation per keyword occurrence; this is the number of distinct sentences.
        "sentence_count": len({o["sentence_id"] for o in obligations}),
        "verified_sentence_count": len({o["sentence_id"] for o in obligations if o["disposition"] == "verified"}),
        "excluded_non_normative_documents": excluded_documents(),
        "obligations": obligations,
    }
    def dump_yaml(data):
        return yaml.safe_dump(data, sort_keys=False, allow_unicode=True, default_flow_style=False, width=120)
    outputs = {
        SPEC / "obligations.yaml": dump_yaml(obligations_doc),
        props_path: dump_yaml(properties_data),
        claims_path: dump_yaml(claims_data),
    }
    if args.only == "obligations":
        outputs = {SPEC / "obligations.yaml": outputs[SPEC / "obligations.yaml"]}
    # Enforce uncovered/expired review deadlines: expired uncovered obligations
    # fail the registry gate instead of being silently carried forever.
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
                              "expired_count": len(expired), "as_of": as_of.isoformat(),
                              "as_of_source": as_of_source, "scope": args.only or "all"}, sort_keys=True))
            return 1
        print(json.dumps({"ok": True, "counts": obligations_doc["counts"], "as_of": as_of.isoformat(),
                          "as_of_source": as_of_source, "scope": args.only or "all"}, sort_keys=True))
        return 0
    for path, content in outputs.items():
        path.write_text(content, encoding="utf-8")
    print(json.dumps({"ok": not expired, "counts": obligations_doc["counts"],
                      "as_of": as_of.isoformat(), "as_of_source": as_of_source, "scope": args.only or "all",
                      "expired_uncovered": expired[:20], "expired_count": len(expired),
                      "written": [str(p.relative_to(ROOT)) for p in outputs]}, sort_keys=True))
    return 1 if expired else 0

if __name__ == "__main__":
    raise SystemExit(main())
