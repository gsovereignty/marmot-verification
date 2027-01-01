#!/usr/bin/env python3
"""Build and run the standalone Rust rule port against the obligation corpus.

This is NOT an implementation adapter. It is a second, hand-written port of the
repository's own obligation-case rules. Agreement with the reference oracle
shows the two ports agree; it is not evidence about MDK or any Marmot
implementation.

The adapter sources under conformance/adapters/rule-port-rust/src are a standalone
zero-dependency Rust port derived from ../mdk/formal/adapter/src/main.rs at
MDK commit a6431708cad3. They do not import MDK crate internals. The adapter
supports the obligation_case scenario domain only; all other corpus scenario
domains are reported as unsupported (the adapter exits non-zero for them).

The runner compiles the adapter with the host rustc into a temporary directory,
runs every obligation_case corpus record, validates each emitted schema-2.0
trace through conformance/validate_trace.py, and compares the adapter's outcome
and projection digest with the corpus expectation. Results are compared with
the committed results file (--check) or recorded with --record.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "conformance"))
import validate_trace as vt  # noqa: E402

RESULT_SCHEMA = "2.0"
ADAPTER_ID = "rule-port-rust"
ADAPTER_VERSION = "2.0.0"
IMPLEMENTATION_COMMIT = "no-implementation"
RESULTS_PATH = ROOT / "conformance" / "adapters" / "rule-port-adapter-results.json"
CORPUS_PATH = ROOT / "conformance" / "corpus" / "generated" / "corpus.json"
SOURCE_DIR = HERE / "rule-port-rust" / "src"


def canon(obj) -> str:
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=True)


def sha256_text(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def source_digest() -> str:
    files = {}
    for p in sorted(SOURCE_DIR.glob("*.rs")):
        files[p.name] = hashlib.sha256(p.read_bytes()).hexdigest()
    if not files:
        raise SystemExit("rule port source files missing")
    return sha256_text(canon(files))


def find_rustc() -> str:
    override = os.environ.get("MARMOT_RUSTC_BIN")
    if override:
        if os.path.isfile(override) and os.access(override, os.X_OK):
            return override
        raise SystemExit(f"MARMOT_RUSTC_BIN is not executable: {override}")
    found = shutil.which("rustc")
    if not found:
        raise SystemExit("rustc not found on PATH and MARMOT_RUSTC_BIN is unset; "
                         "the offline adapter build cannot proceed")
    return found


def build_adapter(build_dir: Path) -> Path:
    rustc = find_rustc()
    out = build_dir / "rule-port-adapter"
    main_rs = SOURCE_DIR / "main.rs"
    cmd = [rustc, "-O", "--edition=2021", str(main_rs), "-o", str(out)]
    proc = subprocess.run(cmd, cwd=str(ROOT), capture_output=True, text=True, timeout=300)
    if proc.returncode != 0 or not out.is_file():
        raise SystemExit("adapter build failed: " + (proc.stderr or "")[-2000:])
    return out


def run_case(binary: Path, work: Path, rec: dict, seed: int) -> dict:
    sc = rec["scenario"]
    sf_path = work / (rec["case_id"].replace("/", "_") + ".json")
    sf_path.write_text(json.dumps(sc, sort_keys=False), encoding="utf-8")
    cmd = [str(binary), "--scenario-file", str(sf_path),
           "--scenario-id", rec["case_id"], "--seed", str(seed)]
    proc = subprocess.run(cmd, cwd=str(ROOT), capture_output=True, text=True, timeout=60)
    if proc.returncode != 0:
        return {"case_id": rec["case_id"], "rule": rec.get("rule"), "family": rec.get("family"),
                "obligation_ids": rec.get("obligation_ids") or [],
                "status": "adapter_error", "detail": (proc.stderr or "").strip()[:300]}
    try:
        trace = json.loads(proc.stdout)
    except Exception as exc:
        return {"case_id": rec["case_id"], "rule": rec.get("rule"), "family": rec.get("family"),
                "obligation_ids": rec.get("obligation_ids") or [],
                "status": "invalid_json", "detail": f"{type(exc).__name__}: {exc}"}
    res = vt.validate_trace(trace, model_path="protocol/convergence.qnt", root=ROOT, shrink=False)
    classification = res.get("classification")
    outcome = (trace.get("final_state", {}).get("dispositions") or {}).get("case")
    digest = trace.get("final_state", {}).get("state_digest")
    reason = None
    if classification != "matched":
        reason = "validator_classification:" + str(classification) + ":" + ",".join((res.get("reasons") or [])[:3])
    elif outcome != rec.get("expected_outcome"):
        reason = f"outcome_mismatch:expected={rec.get('expected_outcome')}:actual={outcome}"
    elif digest != rec.get("expected_projection_digest"):
        reason = "projection_digest_mismatch"
    return {
        "case_id": rec["case_id"], "rule": rec.get("rule"), "family": rec.get("family"),
        "obligation_ids": rec.get("obligation_ids") or [],
        "status": "matched" if reason is None else "divergent",
        "classification": classification,
        "outcome": outcome,
        "expected_outcome": rec.get("expected_outcome"),
        "state_digest": digest,
        "detail": reason,
        "header": {
            "adapter_id": trace.get("header", {}).get("adapter_id"),
            "adapter_version": trace.get("header", {}).get("adapter_version"),
            "implementation_commit": trace.get("header", {}).get("implementation_commit"),
            "spec_commit": trace.get("header", {}).get("spec_commit"),
            "model_revision": trace.get("header", {}).get("model_revision"),
            "supported_features": trace.get("header", {}).get("supported_features"),
        },
    }


def run_suite() -> dict:
    corpus = json.loads(CORPUS_PATH.read_text(encoding="utf-8"))
    cases = corpus.get("cases") or []
    ob_cases = [c for c in cases if (c.get("scenario") or {}).get("domain") == "obligation_case"]
    other_cases = [c for c in cases if (c.get("scenario") or {}).get("domain") != "obligation_case"]
    if not ob_cases:
        raise SystemExit("no obligation_case records in corpus")
    sd = source_digest()
    errors = []
    results = []
    classifications = defaultdict(int)
    with tempfile.TemporaryDirectory(prefix="rule-port-adapter-") as td:
        work = Path(td)
        binary = build_adapter(work)
        # Fail-closed check: non-obligation domains must be explicitly rejected.
        probe_path = work / "probe_unsupported.json"
        probe_path.write_text(json.dumps({"domain": "convergence", "scenario_id": "probe"}), encoding="utf-8")
        probe = subprocess.run([str(binary), "--scenario-file", str(probe_path),
                                "--scenario-id", "probe", "--seed", "0"],
                               cwd=str(ROOT), capture_output=True, text=True, timeout=60)
        if probe.returncode == 0 or "unsupported scenario domain" not in (probe.stderr or ""):
            errors.append("adapter did not explicitly reject unsupported scenario domain")
        for rec in ob_cases:
            r = run_case(binary, work, rec, int(rec.get("seed", 0)))
            results.append(r)
            classifications[r.get("classification") or r.get("status")] += 1
            if r.get("status") != "matched":
                errors.append(f"{r['case_id']}: {r.get('status')}: {r.get('detail')}")
            hdr = r.get("header") or {}
            for key, expected in (("adapter_id", ADAPTER_ID), ("adapter_version", ADAPTER_VERSION),
                                  ("implementation_commit", IMPLEMENTATION_COMMIT)):
                if hdr and hdr.get(key) != expected:
                    errors.append(f"{r['case_id']}: header {key}={hdr.get(key)} != {expected}")
    matched = sum(1 for r in results if r.get("status") == "matched")
    divergent = [r for r in results if r.get("status") != "matched"]
    fam = {}
    for r in results:
        f = r.get("family") or "unknown"
        fam.setdefault(f, {"total": 0, "matched": 0, "divergent": 0})
        fam[f]["total"] += 1
        fam[f]["matched" if r.get("status") == "matched" else "divergent"] += 1
    case_results_digest = sha256_text(canon([
        {"case_id": r["case_id"], "rule": r["rule"], "family": r["family"],
         "status": r["status"], "outcome": r.get("outcome"),
         "expected_outcome": r.get("expected_outcome"), "state_digest": r.get("state_digest")}
        for r in sorted(results, key=lambda x: x["case_id"])
    ]))
    summary = {
        "schema_version": RESULT_SCHEMA,
        "generated_by": "conformance/adapters/run_rule_port_adapter.py",
        "adapter_id": ADAPTER_ID,
        "adapter_version": ADAPTER_VERSION,
        "implementation_repository": "none",
        "implementation_commit": IMPLEMENTATION_COMMIT,
        "adapter_source_dir": "conformance/adapters/rule-port-rust/src",
        "adapter_source_digest": sd,
        "spec_commit_pin": "2f213a42850c67d60b731e7b6a6c2161bdc13956",
        "limitation": ("Standalone zero-dependency Rust adapter derived from "
                       "../mdk/formal/adapter/src/main.rs at a6431708cad3; it does not link "
                       "MDK/OpenMLS libraries and implements the obligation_case rule domain only. "
                       "Non-obligation corpus domains are explicitly unsupported by this adapter."),
        "corpus_digest": corpus.get("corpus_digest"),
        "corpus_count": len(cases),
        "obligation_cases_total": len(ob_cases),
        "obligation_cases_matched": matched,
        "obligation_cases_divergent": len(divergent),
        "non_obligation_cases_unsupported": len(other_cases),
        "unsupported_domain_rejected": not any("unsupported scenario domain" in e for e in errors),
        "validation_classifications": dict(sorted(classifications.items())),
        "families": dict(sorted(fam.items())),
        "case_results_digest": case_results_digest,
        "divergences": [
            {"case_id": r["case_id"], "rule": r.get("rule"), "family": r.get("family"),
             "obligation_ids": r.get("obligation_ids"), "status": r.get("status"),
             "detail": r.get("detail")}
            for r in divergent
        ],
        "errors": sorted(errors),
    }
    summary["ok"] = (not errors and matched == len(ob_cases) and len(divergent) == 0
                     and summary["unsupported_domain_rejected"])
    return summary


def comparable(doc: dict) -> dict:
    keys = ["schema_version", "adapter_id", "adapter_version", "implementation_commit",
            "adapter_source_digest", "corpus_digest", "obligation_cases_total",
            "obligation_cases_matched", "obligation_cases_divergent",
            "non_obligation_cases_unsupported", "unsupported_domain_rejected",
            "validation_classifications", "families", "case_results_digest",
            "divergences", "ok"]
    return {k: doc.get(k) for k in keys}


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--record", action="store_true")
    ap.add_argument("--results", default=str(RESULTS_PATH))
    args = ap.parse_args(argv)
    try:
        live = run_suite()
    except SystemExit as exc:
        err = str(exc)
        out = {"ok": False, "check": args.check, "errors": [err]}
        print(json.dumps(out, indent=2, sort_keys=True) if args.json else err)
        return 1
    results_path = Path(args.results)
    errors = list(live.get("errors") or [])
    expected_digest = None
    checked_against = None
    if args.record:
        if live.get("ok"):
            results_path.write_text(json.dumps(live, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        else:
            errors.append("refusing to record results with errors")
    elif args.check or results_path.is_file():
        if not results_path.is_file():
            errors.append("committed adapter results missing: conformance/adapters/rule-port-adapter-results.json")
        else:
            committed = json.loads(results_path.read_text(encoding="utf-8"))
            expected_digest = sha256_text(canon(comparable(committed)))
            checked_against = expected_digest
            if comparable(committed) != comparable(live):
                errors.append("live adapter results differ from committed results")
    counts = {
        "obligation_cases": live.get("obligation_cases_total", 0),
        "matched": live.get("obligation_cases_matched", 0),
        "divergent": live.get("obligation_cases_divergent", 0),
        "unsupported_non_obligation_cases": live.get("non_obligation_cases_unsupported", 0),
        "families": len(live.get("families") or {}),
    }
    out = {
        "ok": live.get("ok") is True and not errors,
        "check": bool(args.check),
        "counts": counts,
        "adapter_source_digest": live.get("adapter_source_digest"),
        "corpus_digest": live.get("corpus_digest"),
        "case_results_digest": live.get("case_results_digest"),
        "results_digest": sha256_text(canon(comparable(live))),
        "expected_results_digest": expected_digest,
        "checked_against_committed": checked_against is not None,
        "validation_classifications": live.get("validation_classifications"),
        "families": live.get("families"),
        "divergences": live.get("divergences"),
        "errors": errors,
    }
    if args.json:
        print(json.dumps(out, indent=2, sort_keys=True))
    else:
        print(("OK" if out["ok"] else "FAILED") + f": {counts['matched']}/{counts['obligation_cases']} "
              f"obligation cases matched; {len(errors)} errors")
        for e in errors[:20]:
            print("  - " + e)
    return 0 if out["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
