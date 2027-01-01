#!/usr/bin/env python3
"""Core safety mapping validation (instruction Phase 4 item 3).

Maps each core safety bullet to active properties, plus any Lean supporting
theorems that discharge clauses not already stated as property predicates.

A bullet claims proof only when every mapped property claims a core-safety proof
class (evidence_classes.CORE_SAFETY_PROOF_CLASSES: a linked Lean/TLAPS proof, or an
apalache-inductive invariant of the Quint model). A bullet that maps any other
property is an open obligation: it must carry `unsatisfied_reason`, and the report
records it as not satisfied (the executed evidence decides the final status).
"""
from __future__ import annotations

import re
from pathlib import Path

import yaml

import evidence_classes as ec

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
REQUIRED_CORE_IDS = (
    "CS-CONVERGENCE",
    "CS-EPOCH-MONOTONICITY",
    "CS-AUTHORIZATION",
    "CS-REMOVED-MEMBER",
    "CS-INBOUND-TERMINAL",
    "CS-RETAINED-BOUNDS",
    "CS-REINIT",
)
CORE_ITEM_KEYS = {"id", "requirement", "property_ids", "supporting_theorems", "upstream_citations"}
OPTIONAL_ITEM_KEYS = {"unsatisfied_reason"}
SUPPORTING_KEYS = {"file", "theorem", "assumptions", "description"}
THM_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_']*$")


def load_doc(root: Path = ROOT) -> dict:
    path = Path(root) / "spec" / "core-safety.yaml"
    if not path.is_file():
        return {}
    return yaml.safe_load(path.read_text(encoding="utf-8")) or {}


def _strip_comments(text: str) -> str:
    out = []
    i = 0
    n = len(text)
    depth = 0
    while i < n:
        if depth == 0 and text.startswith("--", i):
            j = text.find("\n", i)
            if j < 0:
                break
            out.append("\n")
            i = j + 1
            continue
        if text.startswith("/-", i):
            depth += 1
            i += 2
            continue
        if depth > 0:
            if text.startswith("-/", i):
                depth -= 1
                i += 2
            else:
                i += 1
            continue
        out.append(text[i])
        i += 1
    return "".join(out)


def _source_text(root: Path, rel: str, file_texts=None) -> str | None:
    if file_texts and rel in file_texts:
        return file_texts[rel]
    p = Path(root) / rel
    if not p.is_file():
        return None
    return p.read_text(encoding="utf-8")


def supporting_theorems(doc: dict) -> list[dict]:
    out = []
    for rec in (doc or {}).get("core_safety") or []:
        if not isinstance(rec, dict):
            continue
        cid = rec.get("id")
        for st in rec.get("supporting_theorems") or []:
            if isinstance(st, dict):
                item = dict(st)
                item["core_safety_id"] = cid
                out.append(item)
    return out


def property_claims_proof(p) -> bool:
    """True when the property's claimed evidence class can discharge core safety."""
    return isinstance(p, dict) and ec.claimed_evidence_class(p) in ec.CORE_SAFETY_PROOF_CLASSES


def claimed_item_status(rec: dict, props_doc: dict) -> tuple[str, list[str]]:
    """('claims-proof', []) when every mapped property claims a proof class, else
    ('unsatisfied', [reasons])."""
    props = {p.get("property_id"): p for p in (props_doc.get("properties") or [])
             if isinstance(p, dict) and p.get("property_id")}
    reasons = []
    for pid in rec.get("property_ids") or []:
        p = props.get(pid)
        if p is None:
            reasons.append(f"{pid}: unknown property")
        elif p.get("status") != "active":
            reasons.append(f"{pid}: not active")
        elif not property_claims_proof(p):
            reasons.append(f"{pid}: claims {ec.claimed_evidence_class(p)}, not a core-safety proof class")
    if not rec.get("property_ids"):
        reasons.append("no properties mapped")
    return ("unsatisfied", reasons) if reasons else ("claims-proof", [])


def validate_core_safety(root: Path, doc: dict, props_doc: dict, lean_doc: dict,
                         file_texts=None) -> list[str]:
    errors: list[str] = []
    root = Path(root)
    if not doc:
        return ["spec/core-safety.yaml missing or empty"]
    if doc.get("schema_version") != 1:
        errors.append("core-safety schema_version must be 1")
    items = doc.get("core_safety")
    if not isinstance(items, list) or not items:
        return errors + ["core-safety list missing/empty"]
    props = {p.get("property_id"): p for p in (props_doc.get("properties") or [])
             if isinstance(p, dict) and p.get("property_id")}
    lean_by_pid = {}
    for rec in (lean_doc or {}).get("proofs") or []:
        if isinstance(rec, dict) and rec.get("property_id"):
            lean_by_pid[rec["property_id"]] = rec
    seen_ids = set()
    seen_support = set()
    for idx, rec in enumerate(items):
        if not isinstance(rec, dict):
            errors.append(f"core-safety item {idx} must be an object")
            continue
        cid = rec.get("id")
        label = cid if isinstance(cid, str) and cid else f"item {idx}"
        if not isinstance(cid, str) or not re.match(r"^CS-[A-Z0-9-]+$", cid or ""):
            errors.append(f"core-safety {label}: invalid id")
            continue
        if cid in seen_ids:
            errors.append(f"core-safety {label}: duplicate id")
        seen_ids.add(cid)
        if not (CORE_ITEM_KEYS <= set(rec.keys()) <= CORE_ITEM_KEYS | OPTIONAL_ITEM_KEYS):
            errors.append(
                f"core-safety {label}: key set mismatch: missing={sorted(CORE_ITEM_KEYS - set(rec))} "
                f"extra={sorted(set(rec) - CORE_ITEM_KEYS - OPTIONAL_ITEM_KEYS)}"
            )
            continue
        if not isinstance(rec.get("requirement"), str) or not rec["requirement"].strip():
            errors.append(f"core-safety {label}: requirement missing")
        pids = rec.get("property_ids")
        if not isinstance(pids, list) or not pids or not all(isinstance(x, str) and x for x in pids):
            errors.append(f"core-safety {label}: property_ids must be a non-empty list of ids")
            pids = []
        if len(set(pids)) != len(pids):
            errors.append(f"core-safety {label}: duplicate property_ids")
        for pid in pids:
            p = props.get(pid)
            if p is None:
                errors.append(f"core-safety {label}: unknown property {pid}")
                continue
            if p.get("status") != "active":
                errors.append(f"core-safety {label}: property {pid} is not active")
            checker = p.get("checker")
            if checker == "lean":
                meta = lean_by_pid.get(pid)
                if meta is None:
                    errors.append(f"core-safety {label}: property {pid} has no lean-proofs registry entry")
                else:
                    src = _source_text(root, meta.get("file") or "", file_texts)
                    if src is None:
                        errors.append(f"core-safety {label}: property {pid} Lean file missing")
                    elif not re.search(r"(?m)^\s*theorem\s+" + re.escape(meta.get("theorem") or "") + r"\b", src):
                        errors.append(f"core-safety {label}: property {pid} Lean theorem missing")
        status, why = claimed_item_status(rec, props_doc)
        reason = rec.get("unsatisfied_reason")
        if status == "claims-proof" and reason is not None:
            errors.append(f"core-safety {label}: unsatisfied_reason given but every property claims a proof class")
        if status == "unsatisfied" and not (isinstance(reason, str) and reason.strip()):
            errors.append(f"core-safety {label}: maps properties without a core-safety proof class "
                          f"({'; '.join(why)}) and must state unsatisfied_reason")
        sts = rec.get("supporting_theorems")
        if not isinstance(sts, list):
            errors.append(f"core-safety {label}: supporting_theorems must be a list")
            sts = []
        for st in sts:
            if not isinstance(st, dict) or set(st.keys()) != SUPPORTING_KEYS:
                errors.append(f"core-safety {label}: supporting theorem key set invalid")
                continue
            rel = st.get("file")
            thm = st.get("theorem")
            if not isinstance(rel, str) or not rel.startswith("lean/") or not rel.endswith(".lean"):
                errors.append(f"core-safety {label}: supporting theorem file invalid")
                continue
            if not isinstance(thm, str) or not THM_RE.match(thm):
                errors.append(f"core-safety {label}: supporting theorem name invalid")
                continue
            key = (rel, thm)
            if key in seen_support:
                errors.append(f"core-safety {label}: duplicate supporting theorem {thm}")
            seen_support.add(key)
            for fld in ("assumptions", "description"):
                if not isinstance(st.get(fld), str) or not st[fld].strip():
                    errors.append(f"core-safety {label}: supporting theorem {thm} missing {fld}")
            text = _source_text(root, rel, file_texts)
            if text is None:
                errors.append(f"core-safety {label}: supporting theorem file missing: {rel}")
                continue
            code = _strip_comments(text)
            if re.search(r"\b(?:sorry|admit)\b", code):
                errors.append(f"core-safety {label}: supporting theorem file {rel} contains code-level sorry/admit")
            if re.search(r"(?m)^\s*(?:axiom|constant)\s+[A-Za-z_]", code):
                errors.append(f"core-safety {label}: supporting theorem file {rel} declares a custom axiom/constant")
            m = re.search(r"(?m)^\s*theorem\s+" + re.escape(thm) + r"\b", text)
            if not m:
                errors.append(f"core-safety {label}: supporting theorem {thm} not found in {rel}")
            else:
                prefix = text[:m.start()]
                tail_lines = [ln for ln in prefix.splitlines() if ln.strip()][-12:]
                tail = "\n".join(tail_lines)
                if f"-- @core-safety {cid}" not in tail:
                    errors.append(f"core-safety {label}: missing '-- @core-safety {cid}' annotation on {thm}")
                if "-- @assumptions " not in tail:
                    errors.append(f"core-safety {label}: missing '-- @assumptions' annotation on {thm}")
        cites = rec.get("upstream_citations")
        if not isinstance(cites, list) or not cites:
            errors.append(f"core-safety {label}: upstream_citations missing")
        else:
            for c in cites:
                if not isinstance(c, dict) or set(c.keys()) != {"path", "line_range"}:
                    errors.append(f"core-safety {label}: citation schema invalid")
                    continue
                srcp = root / "spec-source" / str(c.get("path") or "")
                lr = c.get("line_range")
                if not srcp.is_file():
                    errors.append(f"core-safety {label}: citation path missing {c.get('path')}")
                    continue
                if not (isinstance(lr, list) and len(lr) == 2 and all(isinstance(x, int) for x in lr)
                        and 1 <= lr[0] <= lr[1] <= len(srcp.read_text(encoding="utf-8").splitlines())):
                    errors.append(f"core-safety {label}: citation line_range invalid for {c.get('path')}")
    missing_required = [cid for cid in REQUIRED_CORE_IDS if cid not in seen_ids]
    if missing_required:
        errors.append(f"core-safety missing required bullets: {missing_required}")
    return errors
