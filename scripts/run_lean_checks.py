#!/usr/bin/env python3
"""Deterministic Lean 4 proof-kernel verification pipeline.

Reads `spec/lean-proofs.yaml`, compiles each proof module and its dependency
closure with the pinned Lean toolchain in a private temporary directory, then
checks every named theorem with `#print axioms`. A proof that contains code-level
sorry/admit, depends on an unlisted axiom, emits a warning, or fails to compile
fails closed. The JSON result is deterministic: no timestamps, host paths or
wall-clock durations are emitted.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402
import core_safety  # noqa: E402

ALLOWED_AXIOMS = {"propext", "Classical.choice", "Quot.sound"}
PROOF_ID_RE = re.compile(r"^P-[A-Z0-9-]+$")
THEOREM_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_']*$")
IMPORT_RE = re.compile(r"^import\s+([A-Za-z_][A-Za-z0-9_]*)\s*$", re.M)


def _strip_lean_comments(text: str) -> str:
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


def _sanitize(text: str, td: str) -> str:
    s = (text or "").replace(td, "<TMP>").replace(str(ROOT), "<REPO>")
    s = re.sub(r"/(?:Users|Volumes|home|private|tmp|var)/[^\s\"']+", "<PATH>", s)
    return s.strip()


def _load_registry(root: Path):
    path = root / "spec" / "lean-proofs.yaml"
    errors = []
    if not path.is_file():
        return [], ["spec/lean-proofs.yaml missing"]
    try:
        doc = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
    except Exception as exc:
        return [], [f"spec/lean-proofs.yaml invalid YAML: {type(exc).__name__}"]
    if doc.get("schema_version") != 1:
        errors.append("lean-proofs schema_version must be 1")
    proofs = doc.get("proofs")
    if not isinstance(proofs, list) or not proofs:
        return [], errors + ["lean-proofs proofs list missing/empty"]
    seen_pid = set()
    seen_thm = set()
    cols = []
    req = {"property_id", "theorem", "file", "assumptions", "upstream_citations"}
    for i, rec in enumerate(proofs):
        if not isinstance(rec, dict) or set(rec.keys()) != req:
            errors.append(f"lean-proofs proof {i}: key set invalid")
            continue
        pid = rec.get("property_id")
        thm = rec.get("theorem")
        rel = rec.get("file")
        if not isinstance(pid, str) or not PROOF_ID_RE.match(pid):
            errors.append(f"lean-proofs proof {i}: invalid property_id")
            continue
        if pid in seen_pid:
            errors.append(f"lean-proofs duplicate property_id {pid}")
        seen_pid.add(pid)
        if not isinstance(thm, str) or not THEOREM_RE.match(thm):
            errors.append(f"lean-proofs proof {pid}: invalid theorem name")
            continue
        if thm in seen_thm:
            errors.append(f"lean-proofs duplicate theorem {thm}")
        seen_thm.add(thm)
        if not isinstance(rel, str) or not rel.startswith("lean/") or not rel.endswith(".lean"):
            errors.append(f"lean-proofs proof {pid}: invalid file {rel!r}")
            continue
        if not (root / rel).is_file():
            errors.append(f"lean-proofs proof {pid}: file missing {rel}")
            continue
        if not isinstance(rec.get("assumptions"), str) or not rec["assumptions"].strip():
            errors.append(f"lean-proofs proof {pid}: assumptions missing")
        cites = rec.get("upstream_citations")
        if not isinstance(cites, list) or not cites:
            errors.append(f"lean-proofs proof {pid}: upstream_citations missing")
        else:
            for c in cites:
                if not isinstance(c, dict) or set(c.keys()) != {"path", "line_range"}:
                    errors.append(f"lean-proofs proof {pid}: citation schema invalid")
                    continue
                src = root / "spec-source" / str(c.get("path") or "")
                lr = c.get("line_range")
                if not src.is_file():
                    errors.append(f"lean-proofs proof {pid}: citation path missing {c.get('path')}")
                    continue
                if not (isinstance(lr, list) and len(lr) == 2 and all(isinstance(x, int) for x in lr)
                        and 1 <= lr[0] <= lr[1] <= len(src.read_text(encoding="utf-8").splitlines())):
                    errors.append(f"lean-proofs proof {pid}: citation line_range invalid for {c.get('path')}")
        cols.append(rec)
    return cols, errors


def _load_core_supporting(root: Path):
    doc = core_safety.load_doc(root)
    if not doc:
        return [], ["spec/core-safety.yaml missing or empty"]
    items = core_safety.supporting_theorems(doc)
    seen = set()
    for st in items:
        key = (st.get("file"), st.get("theorem"))
        if key in seen:
            return [], [f"core-safety duplicate supporting theorem {key[0]}:{key[1]}"]
        seen.add(key)
    return items, []


def _check_supporting_annotations(root: Path, st: dict, errors: list):
    cid, thm, rel = st.get("core_safety_id"), st.get("theorem"), st.get("file")
    label = f"core-safety {cid} supporting theorem {thm}"
    if not isinstance(rel, str) or not (root / rel).is_file():
        errors.append(f"{label}: file missing {rel}")
        return
    text = (root / rel).read_text(encoding="utf-8")
    code = _strip_lean_comments(text)
    if re.search(r"\b(?:sorry|admit)\b", code):
        errors.append(f"{label}: source contains code-level sorry/admit")
    if re.search(r"(?m)^\s*(?:axiom|constant)\s+[A-Za-z_]", code):
        errors.append(f"{label}: source declares a custom axiom/constant")
    m = re.search(r"(?m)^\s*theorem\s+" + re.escape(thm or "") + r"\b", text)
    if not m:
        errors.append(f"{label}: theorem {thm} not found in {rel}")
        return
    prefix = text[:m.start()]
    tail_lines = [ln for ln in prefix.splitlines() if ln.strip()][-12:]
    tail = "\n".join(tail_lines)
    if f"-- @core-safety {cid}" not in tail:
        errors.append(f"{label}: missing '-- @core-safety {cid}' annotation")
    if "-- @assumptions " not in tail:
        errors.append(f"{label}: missing '-- @assumptions' annotation")


def _check_source_annotations(root: Path, rec: dict, errors: list):
    pid, thm, rel = rec["property_id"], rec["theorem"], rec["file"]
    text = (root / rel).read_text(encoding="utf-8")
    code = _strip_lean_comments(text)
    if re.search(r"\b(?:sorry|admit)\b", code):
        errors.append(f"proof {pid}: source contains code-level sorry/admit")
    if re.search(r"(?m)^\s*(?:axiom|constant)\s+[A-Za-z_]", code):
        errors.append(f"proof {pid}: source declares a custom axiom/constant")
    m = re.search(r"(?m)^\s*theorem\s+" + re.escape(thm) + r"\b", text)
    if not m:
        errors.append(f"proof {pid}: theorem {thm} not found in {rel}")
        return
    prefix = text[:m.start()]
    tail_lines = [ln for ln in prefix.splitlines() if ln.strip()][-12:]
    tail = "\n".join(tail_lines)
    if f"-- @property {pid}" not in tail:
        errors.append(f"proof {pid}: missing '-- @property {pid}' annotation on {thm}")
    if "-- @assumptions " not in tail:
        errors.append(f"proof {pid}: missing '-- @assumptions' annotation on {thm}")


def _module_deps(root: Path, rel: str, errors: list, seen=None, order=None):
    if seen is None:
        seen = set()
    if order is None:
        order = []
    mod = Path(rel).stem
    if mod in seen:
        return order
    seen.add(mod)
    src = root / rel
    if not src.is_file():
        errors.append(f"lean module missing: {rel}")
        return order
    text = src.read_text(encoding="utf-8")
    for dep in IMPORT_RE.findall(text):
        dep_rel = f"lean/{dep}.lean"
        if not (root / dep_rel).is_file():
            errors.append(f"lean module {mod}: import {dep} missing ({dep_rel})")
            continue
        _module_deps(root, dep_rel, errors, seen, order)
    order.append(rel)
    return order


def _probe_axioms(lean: Path, td: Path, mod: str, records: list, supporting: list,
                  errors: list, results: dict, supporting_results: dict):
    names = {r["theorem"] for r in records} | {st["theorem"] for st in supporting}
    check = td / f"check_{mod}.lean"
    check.write_text("import " + mod + "\n" + "\n".join("#print axioms " + n for n in sorted(names)) + "\n", encoding="utf-8")
    env = hermetic.subprocess_env()
    env["LEAN_PATH"] = str(td)
    try:
        cp = subprocess.run([str(lean), str(check)], cwd=str(td), capture_output=True, text=True,
                            timeout=120, env=env)
    except Exception as exc:
        errors.append(f"axiom probe {mod}: {type(exc).__name__}")
        return
    if cp.returncode != 0:
        errors.append(f"axiom probe {mod}: lean rc={cp.returncode}: {_sanitize(cp.stderr or cp.stdout, str(td))[:300]}")
        return
    if (cp.stderr or "").strip():
        errors.append(f"axiom probe {mod}: unexpected stderr: {_sanitize(cp.stderr, str(td))[:300]}")
    lines = [ln.strip() for ln in (cp.stdout or "").splitlines() if ln.strip()]
    parsed = {}
    for ln in lines:
        m1 = re.match(r"^'([^']+)' depends on axioms: \[(.*)\]$", ln)
        m2 = re.match(r"^'([^']+)' does not depend on any axioms$", ln)
        if m1:
            ax = [x.strip() for x in m1.group(2).split(",") if x.strip()]
            parsed[m1.group(1)] = ax
        elif m2:
            parsed[m2.group(1)] = []
        else:
            errors.append(f"axiom probe {mod}: unexpected output line")
    if set(parsed.keys()) != names:
        errors.append(f"axiom probe {mod}: theorem output mismatch")
    for rec in records:
        pid, thm = rec["property_id"], rec["theorem"]
        ax = parsed.get(thm)
        ok = ax is not None and all(a in ALLOWED_AXIOMS for a in ax) and "sorryAx" not in ax
        if ax is not None and not ok:
            errors.append(f"proof {pid}: disallowed axioms {sorted(set(ax) - ALLOWED_AXIOMS)}")
        if pid in results:
            results[pid]["axioms"] = sorted(ax or [])
            results[pid]["kernel_check"] = "passed" if ok else "failed"
        if not ok:
            results[pid]["outcome"] = "failed" if pid in results else results.get(pid, {}).get("outcome", "failed")
    for st in supporting:
        cid, thm = st.get("core_safety_id"), st.get("theorem")
        ax = parsed.get(thm)
        ok = ax is not None and all(a in ALLOWED_AXIOMS for a in ax) and "sorryAx" not in ax
        if ax is not None and not ok:
            errors.append(f"core-safety {cid} supporting theorem {thm}: disallowed axioms {sorted(set(ax) - ALLOWED_AXIOMS)}")
        supporting_results[thm] = {
            "theorem": thm,
            "file": st.get("file"),
            "core_safety_id": cid,
            "axioms": sorted(ax or []),
            "kernel_check": "passed" if ok else "failed",
            "outcome": "passed" if ok else "failed",
        }

def _unsupported(reason: str, as_json: bool) -> int:
    obj = {"schema_version": 2, "ok": False, "available": False, "outcome": "unsupported",
           "checker": "lean-kernel-axiom-check", "error": reason, "proof_count": 0,
           "errors": [reason], "results": {}, "universal_claim": True, "unbounded_proof": True}
    if as_json:
        print(json.dumps(obj, indent=2, sort_keys=True))
    else:
        print(f"UNSUPPORTED: {reason}", file=sys.stderr)
    return 2


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--property", default=None, help="check only one registered property proof")
    args = ap.parse_args(argv)
    try:
        resolved, via = hermetic.resolve_tool_path("lean", ROOT)
    except Exception as exc:
        return _unsupported(f"lean tool resolution failed: {type(exc).__name__}", args.json)
    if resolved is None:
        return _unsupported("lean not found via toolchain descriptor/offline bundle or PATH", args.json)
    lean = Path(resolved)
    desc = hermetic.load_descriptor(ROOT)
    entry = next((t for t in desc.get("tools", []) if t.get("name") == "lean"), {})
    prefix = entry.get("version_prefix") or "4.33.1"
    senv = hermetic.subprocess_env()
    try:
        vr = subprocess.run([str(lean), "--version"], capture_output=True, text=True,
                            timeout=20, env=senv, cwd=str(ROOT))
        vout = (vr.stdout + vr.stderr).strip()
    except Exception as exc:
        return _unsupported(f"lean version probe failed: {type(exc).__name__}", args.json)
    if vr.returncode != 0 or prefix not in vout:
        return _unsupported(f"lean version does not match pinned {prefix!r}", args.json)

    all_records, errors = _load_registry(ROOT)
    supporting, sup_errors = _load_core_supporting(ROOT)
    errors.extend(sup_errors)
    if args.property:
        selected = [r for r in all_records if r.get("property_id") == args.property]
        if not selected:
            errors.append(f"unknown registered Lean property: {args.property}")
    else:
        selected = list(all_records)

    results = {}
    for rec in selected:
        pid = rec["property_id"]
        results[pid] = {
            "property_id": pid,
            "theorem": rec["theorem"],
            "file": rec["file"],
            "outcome": "failed",
            "axioms": [],
            "kernel_check": "failed",
            "assumptions": rec["assumptions"],
            "upstream_citations": rec["upstream_citations"],
        }
        _check_source_annotations(ROOT, rec, errors)

    supporting_results = {}
    for st in supporting:
        thm = st.get("theorem")
        if isinstance(thm, str) and thm:
            supporting_results[thm] = {
                "theorem": thm,
                "file": st.get("file"),
                "core_safety_id": st.get("core_safety_id"),
                "axioms": [],
                "kernel_check": "failed",
                "outcome": "failed",
            }
            _check_supporting_annotations(ROOT, st, errors)

    if errors:
        selected = []
    unique_files = []
    for rec in selected:
        if rec["file"] not in unique_files:
            unique_files.append(rec["file"])
    for st in supporting:
        rel = st.get("file")
        if isinstance(rel, str) and rel and rel not in unique_files:
            unique_files.append(rel)
    compile_order = []
    dep_seen = set()
    for rel in unique_files:
        _module_deps(ROOT, rel, errors, dep_seen, compile_order)
    # report whether the property exists in the registry
    if args.property and selected and not any(p.get("property_id") == args.property for p in
                                              (yaml.safe_load((ROOT / "spec" / "properties.yaml").read_text(encoding="utf-8")) or {}).get("properties") or []):
        errors.append(f"proof {args.property}: property_id not in spec/properties.yaml")

    with tempfile.TemporaryDirectory(prefix="lean_proofs_") as td_s:
        td = Path(td_s)
        env = hermetic.subprocess_env()
        env["LEAN_PATH"] = str(td)
        compiled = set()
        for rel in compile_order:
            mod = Path(rel).stem
            if mod in compiled:
                continue
            try:
                cp = subprocess.run([str(lean), "-o", str(td / f"{mod}.olean"), rel],
                                    cwd=str(ROOT), capture_output=True, text=True, timeout=120, env=env)
            except Exception as exc:
                errors.append(f"lean compile {rel}: {type(exc).__name__}")
                continue
            if cp.returncode != 0 or (cp.stdout or "").strip() or (cp.stderr or "").strip():
                detail = _sanitize((cp.stderr or "") + (cp.stdout or ""), td_s)[:300]
                errors.append(f"lean compile {rel}: rc={cp.returncode} output={detail!r}")
                continue
            compiled.add(mod)
        by_module = {}
        for rec in selected:
            mod = Path(rec["file"]).stem
            if mod in compiled:
                by_module.setdefault(mod, {"records": [], "supporting": []})["records"].append(rec)
        for st in supporting:
            mod = Path(st.get("file") or "").stem
            if mod in compiled:
                by_module.setdefault(mod, {"records": [], "supporting": []})["supporting"].append(st)
        for mod, group in sorted(by_module.items()):
            _probe_axioms(lean, td, mod, group["records"], group["supporting"],
                          errors, results, supporting_results)

    failed_pids = []
    for pid, r in results.items():
        passed = r.get("kernel_check") == "passed" and not [e for e in errors if e.startswith(f"proof {pid}:")]
        r["outcome"] = "passed" if passed else "failed"
        if not passed:
            failed_pids.append(pid)
    for thm, rec in supporting_results.items():
        ok_sup = rec.get("kernel_check") == "passed" and not [
            e for e in errors if e.startswith(f"core-safety {rec.get('core_safety_id')} supporting theorem {thm}:")]
        rec["outcome"] = "passed" if ok_sup else "failed"
    supporting_ok = all((v or {}).get("outcome") == "passed" for v in supporting_results.values())
    ok = not errors and not failed_pids and bool(results) and supporting_ok
    obj = {
        "schema_version": 2,
        "checker": "lean-kernel-axiom-check",
        "ok": ok,
        "outcome": "passed" if ok else "failed",
        "universal_claim": True,
        "unbounded_proof": True,
        "proof_count": len(results),
        "supporting_theorem_count": len(supporting_results),
        "supporting_theorems": {k: supporting_results[k] for k in sorted(supporting_results)},
        "errors": sorted(set(errors)),
        "tools": {"lean": {"version": vout, "pinned_version_prefix": prefix, "resolved_via": via}},
        "results": {k: results[k] for k in sorted(results)},
    }
    if args.json:
        print(json.dumps(obj, indent=2, sort_keys=True))
    else:
        for pid, r in sorted(results.items()):
            print(f"{pid}: {r['outcome']} ({r['theorem']} in {r['file']})")
        for e in obj["errors"]:
            print("ERROR:", e, file=sys.stderr)
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
