#!/usr/bin/env python3
"""Build and run the mdk-engine adapter: the conformance corpus against REAL MDK code.

Unlike conformance/adapters/run_rule_port_adapter.py (a hand-written port of
this repository's own rules), the adapter under conformance/adapters/mdk-engine
links the MDK crates cgka-traits, cgka-engine and transport-nostr-peeler from
the sibling checkout ../mdk at the pinned commit and decides each supported
obligation case by calling an MDK public function (see src/main.rs for the
per-rule entry points). Cases whose input is a pre-evaluated fact, or whose MDK
entry point is private or in a crate that does not build offline, are rejected
fail-closed by the adapter and counted as unsupported with the adapter's reason.
Every non-obligation corpus scenario is also sent to the adapter and must be
rejected with "unsupported scenario domain".

Build: cargo build --offline --locked on the adapter's own lockfile (seeded
from MDK's Cargo.lock). Target dir: $MARMOT_MDK_ADAPTER_TARGET_DIR if set,
otherwise a fresh temporary directory (a cold build).

Divergences are results. Each divergent case must have a hand-written
analysis in conformance/adapters/mdk-engine/divergences.json (classification
oracle_or_corpus_wrong | mdk_wrong | spec_ambiguous, with upstream citations);
--check and --record fail on a divergence without an analysis, and on an
analysis whose case no longer diverges.

Modes: default/--check compares the live run with the committed results file
conformance/adapters/mdk-engine-adapter-results.json; --record rewrites it.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "conformance"))
import validate_trace as vt  # noqa: E402

RESULT_SCHEMA = "1.0"
ADAPTER_ID = "mdk-engine"
ADAPTER_VERSION = "1.0.0"
IMPLEMENTATION_REPOSITORY = "../mdk"
IMPLEMENTATION_COMMIT = "a6431708cad39ba098db32811d8bea8b8b235eeb"
OPENMLS_REV = "d8f4c85cd43e8ee62723e4ba1d28ec618dd90562"
MDK_CRATES = ["crates/traits", "crates/cgka-engine", "crates/transport-nostr-peeler"]
ADAPTER_DIR = HERE / "mdk-engine"
MANIFEST = ADAPTER_DIR / "Cargo.toml"
LOCKFILE = ADAPTER_DIR / "Cargo.lock"
DIVERGENCES_PATH = ADAPTER_DIR / "divergences.json"
RESULTS_PATH = HERE / "mdk-engine-adapter-results.json"
CORPUS_PATH = ROOT / "conformance" / "corpus" / "generated" / "corpus.json"
MDK_ROOT = (ROOT.parent / "mdk").resolve()
DIVERGENCE_CLASSES = {"oracle_or_corpus_wrong", "mdk_wrong", "spec_ambiguous"}


def canon(obj) -> str:
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=True)


def sha256_text(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def adapter_source_digest() -> str:
    files = {}
    for p in sorted([MANIFEST, LOCKFILE] + list((ADAPTER_DIR / "src").glob("*.rs"))):
        files[p.relative_to(ADAPTER_DIR).as_posix()] = hashlib.sha256(p.read_bytes()).hexdigest()
    return sha256_text(canon(files))


def check_mdk_checkout(errors: list) -> None:
    if not (MDK_ROOT / "Cargo.toml").is_file():
        raise SystemExit(f"MDK checkout not found at {IMPLEMENTATION_REPOSITORY} (sibling of this repository)")
    head = subprocess.run(["git", "-C", str(MDK_ROOT), "rev-parse", "HEAD"],
                          capture_output=True, text=True, timeout=60)
    if head.returncode != 0:
        raise SystemExit("cannot read MDK checkout HEAD: " + head.stderr.strip())
    if head.stdout.strip() != IMPLEMENTATION_COMMIT:
        errors.append(f"MDK checkout HEAD {head.stdout.strip()} != pinned {IMPLEMENTATION_COMMIT}")
    dirty = subprocess.run(["git", "-C", str(MDK_ROOT), "status", "--porcelain", "--"] + MDK_CRATES + ["Cargo.toml"],
                           capture_output=True, text=True, timeout=60)
    if dirty.stdout.strip():
        errors.append("MDK crates used by the adapter have local modifications: "
                      + " ".join(line[3:] for line in dirty.stdout.splitlines()))


def lockfile_openmls_rev() -> str | None:
    text = LOCKFILE.read_text(encoding="utf-8")
    m = re.search(r'name = "openmls"\nversion = "[^"]+"\nsource = "git\+[^"#]*#([0-9a-f]{40})"', text)
    return m.group(1) if m else None


def build_adapter(target_dir: Path) -> Path:
    env = dict(os.environ)
    env["CARGO_TARGET_DIR"] = str(target_dir)
    cmd = ["nice", "-n", "15", "cargo", "build", "--offline", "--locked", "-j", os.environ.get("MARMOT_MDK_ADAPTER_JOBS", "3"),
           "--manifest-path", str(MANIFEST)]
    proc = subprocess.run(cmd, cwd=str(ADAPTER_DIR), capture_output=True, text=True, timeout=3600, env=env)
    binary = target_dir / "debug" / "mdk-engine-adapter"
    if proc.returncode != 0 or not binary.is_file():
        raise SystemExit("mdk-engine adapter build failed: " + (proc.stderr or "")[-3000:])
    return binary


def _stderr_field(stderr: str, name: str):
    for line in (stderr or "").splitlines():
        if line.startswith(name + ": "):
            return line[len(name) + 2:]
    return None


def run_case(binary: Path, work: Path, rec: dict) -> dict:
    sc = rec["scenario"]
    sf = work / (re.sub(r"[^A-Za-z0-9_.-]", "_", rec["case_id"]) + ".json")
    sf.write_text(json.dumps(sc), encoding="utf-8")
    proc = subprocess.run([str(binary), "--scenario-file", str(sf), "--scenario-id", rec["case_id"],
                           "--seed", str(int(rec.get("seed", 0)))],
                          cwd=str(ROOT), capture_output=True, text=True, timeout=120)
    base = {"case_id": rec["case_id"], "rule": rec.get("rule"), "family": rec.get("family"),
            "obligation_ids": rec.get("obligation_ids") or [], "expected_outcome": rec.get("expected_outcome")}
    if proc.returncode == 3 and (proc.stderr or "").startswith("unsupported feature: "):
        return dict(base, status="unsupported", detail=proc.stderr.strip()[len("unsupported feature: "):])
    if proc.returncode != 0:
        return dict(base, status="adapter_error", detail=(proc.stderr or "").strip()[:500])
    try:
        trace = json.loads(proc.stdout)
    except Exception as exc:  # noqa: BLE001
        return dict(base, status="adapter_error", detail=f"invalid JSON: {exc}")
    res = vt.validate_trace(trace, model_path="protocol/convergence.qnt", root=ROOT, shrink=False)
    classification = res.get("classification")
    outcome = (trace.get("final_state", {}).get("dispositions") or {}).get("case")
    digest = trace.get("final_state", {}).get("state_digest")
    hdr = trace.get("header") or {}
    reason = None
    if classification not in ("matched", "implementation_deviance"):
        return dict(base, status="adapter_error", classification=classification,
                    detail="trace rejected: " + ",".join((res.get("reasons") or [])[:3]))
    if outcome != rec.get("expected_outcome"):
        reason = f"outcome_mismatch:expected={rec.get('expected_outcome')}:actual={outcome}"
    elif digest != rec.get("expected_projection_digest"):
        reason = "projection_digest_mismatch"
    elif classification != "matched":
        reason = "validator_classification:" + str(classification)
    header_ok = (hdr.get("adapter_id") == ADAPTER_ID and hdr.get("adapter_version") == ADAPTER_VERSION
                 and hdr.get("implementation_commit") == IMPLEMENTATION_COMMIT)
    return dict(base, status="matched" if reason is None else "divergent", classification=classification,
                outcome=outcome, state_digest=digest, detail=reason,
                mdk_entry=_stderr_field(proc.stderr, "mdk-entry"),
                mdk_detail=_stderr_field(proc.stderr, "mdk-detail"), header_ok=header_ok)


def run_suite(binary_override: str | None = None) -> dict:
    errors: list = []
    check_mdk_checkout(errors)
    openmls_rev = lockfile_openmls_rev()
    if openmls_rev != OPENMLS_REV:
        errors.append(f"adapter lockfile openmls rev {openmls_rev} != {OPENMLS_REV}")
    corpus = json.loads(CORPUS_PATH.read_text(encoding="utf-8"))
    cases = corpus.get("cases") or []
    ob_cases = [c for c in cases if (c.get("scenario") or {}).get("domain") == "obligation_case"]
    other_cases = [c for c in cases if (c.get("scenario") or {}).get("domain") != "obligation_case"]
    analyses = json.loads(DIVERGENCES_PATH.read_text(encoding="utf-8")) if DIVERGENCES_PATH.is_file() else {}
    analyses = analyses.get("divergences") or {}
    results = []
    domain_rejections = {"total": 0, "rejected": 0, "failures": []}
    timings = {}
    with tempfile.TemporaryDirectory(prefix="mdk-engine-adapter-") as td:
        work = Path(td)
        t0 = time.monotonic()
        if binary_override:
            binary = Path(binary_override)
        else:
            tdir = os.environ.get("MARMOT_MDK_ADAPTER_TARGET_DIR")
            binary = build_adapter(Path(tdir) if tdir else work / "target")
        timings["build_seconds"] = round(time.monotonic() - t0, 1)
        t1 = time.monotonic()
        for rec in ob_cases:
            r = run_case(binary, work, rec)
            results.append(r)
            if r["status"] == "adapter_error":
                errors.append(f"{r['case_id']}: adapter_error: {r.get('detail')}")
            if r.get("header_ok") is False:
                errors.append(f"{r['case_id']}: trace header does not name {ADAPTER_ID} {ADAPTER_VERSION} {IMPLEMENTATION_COMMIT}")
        for rec in other_cases:
            domain_rejections["total"] += 1
            sf = work / "domain_probe.json"
            sf.write_text(json.dumps(rec["scenario"]), encoding="utf-8")
            proc = subprocess.run([str(binary), "--scenario-file", str(sf), "--scenario-id", rec["case_id"], "--seed", "0"],
                                  cwd=str(ROOT), capture_output=True, text=True, timeout=120)
            if proc.returncode == 2 and (proc.stderr or "").startswith("unsupported scenario domain: "):
                domain_rejections["rejected"] += 1
            else:
                domain_rejections["failures"].append(rec["case_id"])
        timings["run_seconds"] = round(time.monotonic() - t1, 1)
    if domain_rejections["failures"]:
        errors.append(f"{len(domain_rejections['failures'])} non-obligation scenarios not rejected fail-closed")

    fam: dict = {}
    rules: dict = {}
    for r in results:
        f = fam.setdefault(r.get("family") or "unknown", {"total": 0, "matched": 0, "divergent": 0, "unsupported": 0, "adapter_error": 0})
        f["total"] += 1
        f[r["status"]] += 1
        ru = rules.setdefault(r.get("rule") or "unknown", {"family": r.get("family"), "total": 0, "matched": 0,
                                                             "divergent": 0, "unsupported": 0, "adapter_error": 0,
                                                             "mdk_entry_points": set(), "unsupported_reasons": set()})
        ru["total"] += 1
        ru[r["status"]] += 1
        if r.get("mdk_entry"):
            ru["mdk_entry_points"].add(r["mdk_entry"])
        if r["status"] == "unsupported":
            ru["unsupported_reasons"].add(r.get("detail"))
    for ru in rules.values():
        ru["mdk_entry_points"] = sorted(ru["mdk_entry_points"])
        ru["unsupported_reasons"] = sorted(ru["unsupported_reasons"])

    divergent = [r for r in results if r["status"] == "divergent"]
    divergence_entries = []
    for r in divergent:
        a = analyses.get(r["case_id"])
        entry = {k: r.get(k) for k in ("case_id", "rule", "family", "obligation_ids", "expected_outcome",
                                       "outcome", "mdk_entry", "mdk_detail", "detail")}
        if not a:
            errors.append(f"{r['case_id']}: divergence without analysis in conformance/adapters/mdk-engine/divergences.json")
        else:
            if a.get("classification") not in DIVERGENCE_CLASSES:
                errors.append(f"{r['case_id']}: analysis classification {a.get('classification')} not in {sorted(DIVERGENCE_CLASSES)}")
            if not a.get("analysis") or not a.get("citations"):
                errors.append(f"{r['case_id']}: analysis or citations missing")
            entry.update({"classification": a.get("classification"), "analysis": a.get("analysis"),
                          "citations": a.get("citations")})
        divergence_entries.append(entry)
    stale = sorted(set(analyses) - {r["case_id"] for r in divergent})
    for cid in stale:
        errors.append(f"{cid}: analysis recorded but the case no longer diverges")

    counts = {s: sum(1 for r in results if r["status"] == s) for s in ("matched", "divergent", "unsupported", "adapter_error")}
    case_results_digest = sha256_text(canon([
        {k: r.get(k) for k in ("case_id", "rule", "family", "status", "outcome", "expected_outcome", "state_digest", "detail", "mdk_entry")}
        for r in sorted(results, key=lambda x: x["case_id"])]))
    summary = {
        "schema_version": RESULT_SCHEMA,
        "generated_by": "conformance/adapters/run_mdk_engine_adapter.py",
        "adapter_id": ADAPTER_ID,
        "adapter_version": ADAPTER_VERSION,
        "adapter_source": "conformance/adapters/mdk-engine/src/main.rs",
        "adapter_source_digest": adapter_source_digest(),
        "implementation_repository": IMPLEMENTATION_REPOSITORY,
        "implementation_commit": IMPLEMENTATION_COMMIT,
        "implementation_crates": MDK_CRATES,
        "openmls_rev": openmls_rev,
        "spec_commit_pin": "2f213a42850c67d60b731e7b6a6c2161bdc13956",
        "corpus_digest": corpus.get("corpus_digest"),
        "corpus_count": len(cases),
        "obligation_cases_total": len(ob_cases),
        "counts": counts,
        "non_obligation_scenarios": {"total": domain_rejections["total"], "rejected_fail_closed": domain_rejections["rejected"]},
        "families": dict(sorted(fam.items())),
        "rules": {k: rules[k] for k in sorted(rules)},
        "case_results_digest": case_results_digest,
        "divergences": divergence_entries,
        "cases": sorted(({k: r.get(k) for k in ("case_id", "rule", "family", "status", "expected_outcome", "outcome", "mdk_entry", "detail")}
                         for r in results), key=lambda x: x["case_id"]),
        "errors": sorted(errors),
    }
    summary["ok"] = not errors and counts["adapter_error"] == 0
    summary["_timings"] = timings
    return summary


def comparable(doc: dict) -> dict:
    return {k: v for k, v in doc.items() if not k.startswith("_")}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--record", action="store_true")
    ap.add_argument("--binary", help="use an already-built adapter binary (development only; skips the build)")
    ap.add_argument("--results", default=str(RESULTS_PATH))
    args = ap.parse_args(argv)
    try:
        live = run_suite(args.binary)
    except SystemExit as exc:
        out = {"ok": False, "check": args.check, "errors": [str(exc)]}
        print(json.dumps(out, indent=2, sort_keys=True) if args.json else f"FAILED: {exc}")
        return 1
    timings = live.pop("_timings", {})
    errors = list(live.get("errors") or [])
    results_path = Path(args.results)
    if args.record:
        if live.get("ok"):
            results_path.write_text(json.dumps(live, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        else:
            errors.append("refusing to record results with errors")
    elif args.check or results_path.is_file():
        if not results_path.is_file():
            errors.append("committed results missing: conformance/adapters/mdk-engine-adapter-results.json")
        else:
            committed = json.loads(results_path.read_text(encoding="utf-8"))
            if comparable(committed) != comparable(live):
                diff_keys = sorted(k for k in set(committed) | set(live) if committed.get(k) != live.get(k))
                errors.append("live results differ from committed results in: " + ", ".join(diff_keys))
    out = {
        "ok": live.get("ok") is True and not errors,
        "check": bool(args.check),
        "counts": live.get("counts"),
        "families": live.get("families"),
        "non_obligation_scenarios": live.get("non_obligation_scenarios"),
        "divergences": [{k: d.get(k) for k in ("case_id", "rule", "expected_outcome", "outcome", "classification")}
                        for d in live.get("divergences") or []],
        "timings": timings,
        "errors": errors,
    }
    if args.json:
        print(json.dumps(out, indent=2, sort_keys=True))
    else:
        c = live.get("counts") or {}
        print(("OK" if out["ok"] else "FAILED") + f": {c.get('matched')} matched, {c.get('divergent')} divergent, "
              f"{c.get('unsupported')} unsupported of {live.get('obligation_cases_total')} obligation cases; "
              f"{(live.get('non_obligation_scenarios') or {}).get('rejected_fail_closed')} base scenarios rejected fail-closed; "
              f"build {timings.get('build_seconds')}s run {timings.get('run_seconds')}s")
        for e in errors[:30]:
            print("  - " + e)
    return 0 if out["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
