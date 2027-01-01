#!/usr/bin/env python3
"""Generate independent-review packets per upstream document (Phase 9).

Each packet presents the obligations from the pinned specification alongside
their dispositions, owning properties with formal statements and the cited
source sentences, related models, claims and security claims, and their
evidence classes. Packets are deterministic and explicitly unreviewed:
reviewed: true is never set by this generator.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import evidence_classes as ec  # noqa: E402


def canon(obj):
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=True)


def sha256_text(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def esc(text):
    return str(text if text is not None else "").replace("|", "\\|").replace("\n", " ").strip()


def packet_for_doc(doc, obligations, props_by_id, all_props, claims, sec_claims, pin):
    obs = sorted([o for o in obligations if o["source"]["path"] == doc],
                 key=lambda x: x["obligation_id"])
    statuses = sorted({o.get("status") for o in obs})
    doc_status = "draft" if statuses == ["draft"] else ("normative" if statuses == ["normative"] else ",".join(statuses))
    oid_set = {o["obligation_id"] for o in obs}
    related_props = [p for p in all_props
                     if set(p.get("owning_obligation_ids") or []) & oid_set]
    related_props.sort(key=lambda x: x["property_id"])
    models = sorted({p.get("model") for p in related_props if p.get("model")})
    related_claims = [c for c in claims
                      if set(c.get("obligation_ids") or []) & oid_set]
    related_sec = [c for c in sec_claims
                   if (c.get("citation") or {}).get("path") == doc]
    lines = []
    lines.append("# Independent review packet — " + doc)
    lines.append("")
    lines.append("Pinned specification: `spec-source/` at `" + pin + "`.")
    lines.append("")
    lines.append("Document status: `" + str(doc_status) + "`.")
    lines.append("Review status: **UNREVIEWED**. No mapping in this packet is marked")
    lines.append("`reviewed: true`; every entry records a human review decision that has")
    lines.append("not yet been made. This packet is generated from the registries and does")
    lines.append("not itself constitute sign-off.")
    lines.append("")
    disp = Counter(o.get("disposition") for o in obs)
    lines.append("Obligation summary: total " + str(len(obs)) + "; " +
                 ", ".join(f"{k}: {disp[k]}" for k in sorted(disp)) + ".")
    lines.append("")
    lines.append("## Obligations")
    lines.append("")
    lines.append("| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |")
    lines.append("| --- | --- | --- | --- | --- | --- |")
    for o in obs:
        src = o.get("source") or {}
        lr = src.get("line_range") or []
        cite = ("`" + str(src.get("path")) + "` L" + str(lr[0]) + "-L" + str(lr[1])) if len(lr) == 2 else str(src.get("path"))
        reason = o.get("reason") or ""
        dispo = str(o.get("disposition") or "")
        if dispo == "out-of-scope" and reason:
            dispo += " (" + str(reason)[:120] + ")"
        lines.append("| `" + o["obligation_id"] + "` | " + esc(o.get("modality")) + " | " +
                     esc(o.get("requirement")) + " (" + esc(cite) + ") | " + esc(dispo) + " | " +
                     esc(", ".join(o.get("property_ids") or [])) + " | " +
                     esc(", ".join(o.get("conformance_case_ids") or [])) + " |")
    lines.append("")
    lines.append("## Properties and cited sentences side by side")
    lines.append("")
    if not related_props:
        lines.append("No property owns an obligation in this document.")
        lines.append("")
    for p in related_props:
        eclass = ec.claimed_evidence_class(p)
        q = p.get("quantifiers") or {}
        lines.append("### " + p["property_id"] + " — " + (p.get("title") or ""))
        lines.append("")
        lines.append("- Status: `" + str(p.get("status")) + "`; claimed evidence class: `" + eclass +
                     "`; checker: `" + str(p.get("checker")) + "`; scope: `" + str(q.get("scope")) +
                     "`; expected outcome: `" + str(p.get("expected_outcome")) + "`.")
        lines.append("- Owner: `" + str(p.get("owner")) + "`; reviewer: `" + str(p.get("reviewer")) +
                     "`; property registration reviewer_approved: `" + str(p.get("reviewer_approved")) +
                     "`; obligation mappings in this packet: reviewed `false`.")
        lines.append("- Model: `" + str(p.get("model")) + "`; property module: `" +
                     str(p.get("property_module")) + "`; predicate: `" + str(p.get("formal_predicate")) + "`.")
        lines.append("- Formal statement: " + esc(p.get("statement_formal")))
        if p.get("expected_falsification"):
            lines.append("- Expected falsification / finding: " + esc(p.get("expected_falsification")))
        if p.get("bounds_and_abstraction"):
            lines.append("- Bounds/abstraction: `" + esc(canon(p.get("bounds_and_abstraction"))) + "`")
        lines.append("- Cited sentences (owning obligations, side by side):")
        for oid in p.get("owning_obligation_ids") or []:
            ob = props_by_id.get(oid)
            if ob is None:
                lines.append("  - `" + oid + "` — **missing from obligations registry**")
                continue
            src = ob.get("source") or {}
            lr = src.get("line_range") or []
            cite = (str(src.get("path")) + " L" + str(lr[0]) + "-L" + str(lr[1])) if len(lr) == 2 else str(src.get("path"))
            lines.append("  - `" + oid + "` (" + cite + ", disposition `" +
                         str(ob.get("disposition")) + "`, status `" + str(ob.get("status")) +
                         "`): \"" + esc(ob.get("requirement")) + "\"")
        lines.append("")
    lines.append("## Models")
    lines.append("")
    if models:
        for m in models:
            mp = [p for p in related_props if p.get("model") == m]
            classes = sorted({ec.claimed_evidence_class(p) for p in mp})
            lines.append("- `" + str(m) + "` — properties: " +
                         ", ".join(p["property_id"] for p in mp) +
                         "; evidence classes: " + ", ".join(classes) + "; model review: UNREVIEWED")
    else:
        lines.append("No model is bound to obligations in this document.")
    lines.append("")
    lines.append("## Claims and security claims")
    lines.append("")
    if related_claims:
        for c in sorted(related_claims, key=lambda x: x["claim_id"]):
            lines.append("- Claim `" + c["claim_id"] + "` (status `" + str(c.get("status")) +
                         "`, relationship `" + str(c.get("relationship")) + "`): " + esc(c.get("statement")))
    if related_sec:
        for c in sorted(related_sec, key=lambda x: x["claim_id"]):
            cit = c.get("citation") or {}
            lr = cit.get("line_range") or []
            cite = str(cit.get("path")) + (" L" + str(lr[0]) + "-L" + str(lr[1]) if len(lr) == 2 else "")
            lines.append("- Security claim `" + c["claim_id"] + "` (status `" + str(c.get("status")) +
                         "`, disposition `" + str(c.get("disposition")) + "`, citation `" +
                         cite + "`): " + esc(c.get("statement")))
    if not related_claims and not related_sec:
        lines.append("No claim or security claim cites this document.")
    lines.append("")
    lines.append("## Review sign-off (to be completed by a reviewer other than the author)")
    lines.append("")
    lines.append("- Reviewer name: ____________________")
    lines.append("- Review date: ____________________")
    lines.append("- Decision: [ ] accept as documented  [ ] request revision  [ ] reject")
    lines.append("- Notes: ")
    lines.append("- `reviewed: true` must only be set after this sign-off is recorded in the")
    lines.append("  registries by the maintainer process; it is intentionally left false here.")
    lines.append("")
    return "\n".join(lines)


def build_packets(root: Path = ROOT):
    pin = "2f213a42850c67d60b730e7b6a6c2161bdc13956"
    try:
        import subprocess
        cp = subprocess.run(["git", "ls-tree", "HEAD", "spec-source"], cwd=str(root),
                            capture_output=True, text=True, timeout=15)
        parts = cp.stdout.strip().split()
        if cp.returncode == 0 and len(parts) >= 3 and len(parts[2]) == 40:
            pin = parts[2]
    except Exception:
        pass
    import yaml
    ob_doc = yaml.safe_load((root / "spec" / "obligations.yaml").read_text(encoding="utf-8"))
    pr_doc = yaml.safe_load((root / "spec" / "properties.yaml").read_text(encoding="utf-8"))
    cl_doc = yaml.safe_load((root / "spec" / "claims.yaml").read_text(encoding="utf-8"))
    obligations = ob_doc.get("obligations") or []
    all_props = pr_doc.get("properties") or []
    claims = cl_doc.get("claims") or []
    sec_claims = cl_doc.get("security_claims") or []
    props_by_id = {o["obligation_id"]: o for o in obligations}
    docs = sorted({o["source"]["path"] for o in obligations})
    packets = {}
    for doc in docs:
        packets[doc] = packet_for_doc(doc, obligations, props_by_id, all_props,
                                      claims, sec_claims, pin)
    index = ["# Review packet index", "",
             "Pinned specification: `spec-source/` at `" + pin + "`.",
             "All mappings and models are UNREVIEWED (`reviewed: false`). Each packet is",
             "generated from the registries for independent human sign-off; no packet",
             "itself sets `reviewed: true`.", "",
             "| Upstream document | Obligations | Properties | Packet sha256 |",
             "| --- | ---: | ---: | --- |"]
    for doc in docs:
        obs = [o for o in obligations if o["source"]["path"] == doc]
        oids = {o["obligation_id"] for o in obs}
        nprop = sum(1 for p in all_props if set(p.get("owning_obligation_ids") or []) & oids)
        index.append("| `" + doc + "` | " + str(len(obs)) + " | " + str(nprop) + " | `" +
                     sha256_text(packets[doc]) + "` |")
    index.append("")
    packets["INDEX.md"] = "\n".join(index)
    return packets


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--out-dir", default=str(ROOT / "reports" / "review-packets"))
    args = ap.parse_args(argv)
    out_dir = Path(args.out_dir)
    packets = build_packets()
    errors = []
    if args.check:
        if not out_dir.is_dir():
            errors.append("review packet directory missing")
        else:
            existing = {p.name for p in out_dir.glob("*.md")}
            expected = {k.replace("/", "__") for k in packets}
            if existing != expected:
                errors.append("review packet file set mismatch: missing=" + str(sorted(expected - existing)) +
                              " extra=" + str(sorted(existing - expected)))
            for k, text in packets.items():
                p = out_dir / k.replace("/", "__")
                if p.is_file() and p.read_text(encoding="utf-8") != text:
                    errors.append("review packet drift: " + p.name)
    else:
        out_dir.mkdir(parents=True, exist_ok=True)
        for k, text in packets.items():
            (out_dir / k.replace("/", "__")).write_text(text, encoding="utf-8")
        for p in out_dir.glob("*.md"):
            if p.name not in {k.replace("/", "__") for k in packets}:
                p.unlink()
    import yaml
    obligations = (yaml.safe_load((ROOT / "spec" / "obligations.yaml").read_text(encoding="utf-8")) or {}).get("obligations") or []
    reviewed_true = sum(1 for o in obligations if o.get("reviewed") is True)
    if reviewed_true:
        errors.append("reviewed:true present on " + str(reviewed_true) + " obligations")
    out = {
        "ok": not errors,
        "documents": len([k for k in packets if k != "INDEX.md"]),
        "packets": len(packets),
        "reviewed_true": reviewed_true,
        "out_dir": str(out_dir.relative_to(ROOT)) if str(out_dir).startswith(str(ROOT)) else "external-temp",
        "packets_digest": sha256_text(canon(packets)),
        "errors": errors,
    }
    print(json.dumps(out, indent=2, sort_keys=True) if args.json else ("OK" if not errors else "FAILED"))
    return 0 if not errors else 1


if __name__ == "__main__":
    raise SystemExit(main())
