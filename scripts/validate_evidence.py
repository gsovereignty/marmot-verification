#!/usr/bin/env python3
"""Independent evidence validator and tamper/negative-control self-tests.

Recomputes all schema fields and hashes, verifies clean tree/toolchain/inputs,
replays counterexample traces and ambiguity witnesses, re-executes the full
verification in a fresh temporary environment and compares normalized results.
Fails closed on skipped, timed out, truncated, missing, stale, altered or
self-attested evidence."""
from __future__ import annotations

import argparse
import copy
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import yaml

sys.dont_write_bytecode = True

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402

SCHEMA_VERSION = 2
BUNDLE_KIND = "marmot-formal-evaluation-evidence"
AGGREGATE_CHECK_IDS = [
    "CHECK-AMBIGUITY",
    "CHECK-BOUNDED-MODELCHECK",
    "CHECK-BOUNDS",
    "CHECK-LEAN-PROOFS",
    "CHECK-LIVENESS",
    "CHECK-CONFORMANCE-CORPUS",
    "CHECK-INVARIANTS",
    "CHECK-MODEL-TYPECHECK",
    "CHECK-MUTATION-GATE",
    "CHECK-ORACLE-KAT",
    "CHECK-ORACLE-MODEL-DIFFERENTIAL",
    "CHECK-REGISTRY",
    "CHECK-REGRESSION-LEDGER",
    "CHECK-TLA-DRIFT",
    "CHECK-TOOLCHAIN",
    "CHECK-VALIDATOR",
    "CHECK-VALIDATOR-SELFTEST",
]
NORMALIZATION = ["strip_timestamps", "strip_abs_prefix", "sort_log_lines"]
CHECK_KEYS = {
    "schema_version", "run_id", "baseline", "check_or_property_id", "command",
    "toolchain_digest", "inputs", "bounds", "result", "artifacts",
    "normalization", "replay_command",
}
BUNDLE_KEYS = {
    "schema_version", "bundle_kind", "run_id", "baseline", "toolchain_digest",
    "inputs_digest", "inputs", "checks", "required_check_ids", "report",
    "counterexamples", "normalization", "replay_command",
}
ALLOWED_BUNDLE_OPTIONAL = {"generator"}
ALLOWED_OUTCOMES = {"passed", "falsified", "failed", "inconclusive", "unsupported", "skipped", "uncovered"}
ALLOWED_EXPECTED = {"passed", "falsified"}
HEX64_RE = re.compile(r"^[0-9a-f]{64}$")
FORBIDDEN_PATH_RE = re.compile(r"/(?:Users|Volumes|home|private|tmp|var)/")
FORBIDDEN_TIME_RE = re.compile(r"\b(?:19|20)\d{2}-\d{2}-\d{2}[T ]\d{2}:\d{2}")


def safe_name(name: str) -> str:
    return "".join(ch if ch.isalnum() or ch in "-_." else "_" for ch in name)


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def dump_json(path: Path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    text = json.dumps(obj, indent=2, sort_keys=True) + "\n"
    path.write_text(text, encoding="utf-8")
    return hashlib.sha256(text.encode()).hexdigest()


def digest_bytes(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def expected_required_check_ids(root: Path = ROOT) -> list[str]:
    import yaml
    props = yaml.safe_load((root / "spec" / "properties.yaml").read_text(encoding="utf-8")) or {}
    ids = [p["property_id"] for p in props.get("properties") or []]
    return sorted(set(ids) | set(AGGREGATE_CHECK_IDS))


def expected_outcome_for_check(root: Path, cid: str) -> str:
    import yaml
    props = yaml.safe_load((root / "spec" / "properties.yaml").read_text(encoding="utf-8")) or {}
    for p in props.get("properties") or []:
        if p["property_id"] == cid:
            return p.get("expected_outcome") or "passed"
    if cid in AGGREGATE_CHECK_IDS:
        return "passed"
    return "passed"


def compute_run_id(baseline: dict, inputs_digest: str, toolchain_digest: str,
                   command: dict, expected_outcome: str, bounds: dict, check_id: str) -> str:
    return hermetic.digest_obj({
        "check_or_property_id": check_id,
        "baseline": {"spec_commit": baseline.get("spec_commit"),
                     "spec_tree_digest": baseline.get("spec_tree_digest"),
                     "clean_tree": bool(baseline.get("clean_tree"))},
        "inputs_digest": inputs_digest,
        "toolchain_digest": toolchain_digest,
        "command": {"argv": list(command.get("argv") or []), "cwd": command.get("cwd"),
                    "env_digest": command.get("env_digest"), "timeout_ms": command.get("timeout_ms")},
        "expected_outcome": expected_outcome,
        "bounds": bounds,
    })


def compute_bundle_run_id(baseline: dict, toolchain_digest: str, inputs_digest: str,
                          check_entries: list, report_digest: str) -> str:
    return hermetic.digest_obj({
        "baseline": baseline,
        "toolchain_digest": toolchain_digest,
        "inputs_digest": inputs_digest,
        "checks": sorted([[c.get("check_or_property_id"), c.get("sha256")] for c in check_entries]),
        "report_digest": report_digest,
    })


def _scan_hashed_text_for_host_leaks(path: Path, rel: str, errors: list):
    try:
        text = path.read_text(encoding="utf-8")
    except Exception:
        return
    m = FORBIDDEN_PATH_RE.search(text)
    if m:
        errors.append(f"host absolute path leaked in hashed file {rel}: {m.group(0)}")
    m2 = FORBIDDEN_TIME_RE.search(text)
    if m2:
        errors.append(f"wall-clock timestamp leaked in hashed file {rel}: {m2.group(0)}")
    if '"hostname"' in text or '"generated_at"' in text or '"timestamp"' in text:
        errors.append(f"host/time metadata key leaked in hashed file {rel}")


def _validate_manifest_schema(m: dict, cid: str, errors: list):
    if not isinstance(m, dict):
        errors.append(f"manifest {cid}: not an object")
        return False
    if set(m.keys()) != CHECK_KEYS:
        errors.append(f"manifest {cid}: key set mismatch: missing={sorted(CHECK_KEYS - set(m.keys()))} extra={sorted(set(m.keys()) - CHECK_KEYS)}")
        return False
    if m.get("schema_version") != SCHEMA_VERSION:
        errors.append(f"manifest {cid}: schema_version != 2")
    if not isinstance(m.get("run_id"), str) or not HEX64_RE.match(m["run_id"]):
        errors.append(f"manifest {cid}: invalid run_id")
    if m.get("check_or_property_id") != cid:
        errors.append(f"manifest {cid}: check_or_property_id mismatch")
    b = m.get("baseline") or {}
    if set(b.keys()) != {"spec_commit", "spec_tree_digest", "clean_tree"}:
        errors.append(f"manifest {cid}: baseline keys invalid")
    else:
        if not b.get("spec_commit") or not isinstance(b.get("spec_commit"), str):
            errors.append(f"manifest {cid}: baseline spec_commit missing")
        if not isinstance(b.get("spec_tree_digest"), str) or not HEX64_RE.match(b.get("spec_tree_digest") or ""):
            errors.append(f"manifest {cid}: baseline spec_tree_digest invalid")
        if b.get("clean_tree") is not True:
            errors.append(f"manifest {cid}: dirty tree recorded (clean_tree must be true for authoritative evidence)")
    cmd = m.get("command") or {}
    if set(cmd.keys()) != {"argv", "cwd", "env_digest", "timeout_ms"}:
        errors.append(f"manifest {cid}: command schema invalid")
    else:
        argv = cmd.get("argv")
        if not isinstance(argv, list) or not argv or not all(isinstance(x, str) and x for x in argv):
            errors.append(f"manifest {cid}: command.argv invalid")
        else:
            for tok in argv:
                if tok.startswith("/") or "/Users/" in tok or "/Volumes/" in tok:
                    errors.append(f"manifest {cid}: command argv contains host absolute path: {tok}")
        cwd = cmd.get("cwd")
        if not isinstance(cwd, str) or cwd.startswith("/") or ".." in Path(cwd).parts:
            errors.append(f"manifest {cid}: command.cwd must be relative")
        if not isinstance(cmd.get("env_digest"), str) or not HEX64_RE.match(cmd.get("env_digest") or ""):
            errors.append(f"manifest {cid}: command.env_digest invalid")
        if not isinstance(cmd.get("timeout_ms"), int) or cmd.get("timeout_ms", 0) <= 0:
            errors.append(f"manifest {cid}: command.timeout_ms invalid")
    if not isinstance(m.get("toolchain_digest"), str) or not HEX64_RE.match(m.get("toolchain_digest") or ""):
        errors.append(f"manifest {cid}: toolchain_digest invalid")
    inputs = m.get("inputs")
    if not isinstance(inputs, dict) or not inputs:
        errors.append(f"manifest {cid}: inputs missing/empty")
    else:
        for rel, h in inputs.items():
            if not isinstance(rel, str) or rel.startswith("/") or ".." in Path(rel).parts:
                errors.append(f"manifest {cid}: input path invalid: {rel}")
            if not isinstance(h, str) or not HEX64_RE.match(h):
                errors.append(f"manifest {cid}: input hash invalid for {rel}")
    bounds = m.get("bounds") or {}
    if set(bounds.keys()) != {"constants", "max_depth", "explored_states"}:
        errors.append(f"manifest {cid}: bounds schema invalid")
    else:
        if not isinstance(bounds.get("constants"), dict):
            errors.append(f"manifest {cid}: bounds.constants must be object")
        if not isinstance(bounds.get("max_depth"), int) or bounds.get("max_depth") < 0:
            errors.append(f"manifest {cid}: bounds.max_depth invalid")
        if not isinstance(bounds.get("explored_states"), dict):
            errors.append(f"manifest {cid}: bounds.explored_states must be object")
    r = m.get("result") or {}
    if set(r.keys()) != {"outcome", "exit_code", "expected_outcome", "failure_reason"}:
        errors.append(f"manifest {cid}: result schema invalid")
    else:
        if r.get("outcome") not in ALLOWED_OUTCOMES:
            errors.append(f"manifest {cid}: invalid outcome {r.get('outcome')}")
        if r.get("expected_outcome") not in ALLOWED_EXPECTED:
            errors.append(f"manifest {cid}: invalid expected_outcome {r.get('expected_outcome')}")
        ec = r.get("exit_code")
        if not (ec is None or isinstance(ec, int)):
            errors.append(f"manifest {cid}: exit_code must be int or null")
        fr = r.get("failure_reason")
        if fr is not None and not isinstance(fr, str):
            errors.append(f"manifest {cid}: failure_reason must be string or null")
        outcome = r.get("outcome")
        if outcome == "passed":
            if ec != 0:
                errors.append(f"manifest {cid}: passed result has nonzero/null exit_code")
            if fr is not None:
                errors.append(f"manifest {cid}: passed result has failure_reason")
        if outcome in ("failed", "inconclusive", "unsupported", "skipped", "uncovered"):
            errors.append(f"manifest {cid}: non-passing/non-finding outcome recorded: {outcome}")
        if outcome != r.get("expected_outcome"):
            errors.append(f"manifest {cid}: outcome {outcome} != expected_outcome {r.get('expected_outcome')}")
    arts = m.get("artifacts") or {}
    if not isinstance(arts, dict) or not {"stdout", "stderr", "raw_stdout", "raw_stderr", "result"}.issubset(set(arts.keys())):
        errors.append(f"manifest {cid}: artifacts missing stdout/stderr/raw_stdout/raw_stderr/result")
    elif not set(arts.keys()).issubset({"stdout", "stderr", "result", "counterexample", "raw_stdout", "raw_stderr"}):
        errors.append(f"manifest {cid}: unknown artifact keys")
    if m.get("normalization") != NORMALIZATION:
        errors.append(f"manifest {cid}: normalization list invalid")
    if not isinstance(m.get("replay_command"), str) or cid not in (m.get("replay_command") or ""):
        errors.append(f"manifest {cid}: replay_command missing check id")
    return not [e for e in errors if e.startswith(f"manifest {cid}:")]


LEAN_ALLOWED_AXIOMS = {"propext", "Classical.choice", "Quot.sound"}
LEAN_RESULT_KEYS = {"property_id", "theorem", "file", "outcome", "axioms", "kernel_check",
                     "assumptions", "upstream_citations"}
_SPEC_CACHE: dict = {}


def _properties_map(root: Path) -> dict:
    key = str(Path(root).resolve() / "spec" / "properties.yaml")
    if key not in _SPEC_CACHE:
        try:
            doc = yaml.safe_load(Path(root, "spec", "properties.yaml").read_text(encoding="utf-8")) or {}
        except Exception:
            doc = {}
        _SPEC_CACHE[key] = {p["property_id"]: p for p in (doc.get("properties") or [])
                            if isinstance(p, dict) and p.get("property_id")}
    return _SPEC_CACHE[key]


def _lean_proofs_registry(root: Path) -> dict:
    key = str(Path(root).resolve() / "spec" / "lean-proofs.yaml")
    if key not in _SPEC_CACHE:
        out = {}
        try:
            doc = yaml.safe_load(Path(root, "spec", "lean-proofs.yaml").read_text(encoding="utf-8")) or {}
            for rec in doc.get("proofs") or []:
                if isinstance(rec, dict) and rec.get("property_id"):
                    out[rec["property_id"]] = rec
        except Exception:
            out = {}
        _SPEC_CACHE[key] = out
    return _SPEC_CACHE[key]


def _strip_lean_comments_for_validation(text: str) -> str:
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


def _validate_lean_record(pid: str, rec, expected: dict, errors: list, root: Path):
    cid = "CHECK-LEAN-PROOFS"
    if not isinstance(rec, dict):
        errors.append(f"manifest {cid}: Lean result {pid} invalid")
        return
    if set(rec.keys()) != LEAN_RESULT_KEYS:
        errors.append(f"manifest {cid}: Lean result {pid} key set invalid")
        return
    if rec.get("property_id") != pid:
        errors.append(f"manifest {cid}: Lean result {pid} property_id mismatch")
    if rec.get("theorem") != expected.get("theorem"):
        errors.append(f"manifest {cid}: Lean result {pid} theorem mismatch")
    if rec.get("file") != expected.get("file"):
        errors.append(f"manifest {cid}: Lean result {pid} file mismatch")
    if rec.get("outcome") != "passed" or rec.get("kernel_check") != "passed":
        errors.append(f"manifest {cid}: Lean result {pid} not passing")
    if rec.get("assumptions") != expected.get("assumptions"):
        errors.append(f"manifest {cid}: Lean result {pid} assumptions mismatch")
    if rec.get("upstream_citations") != expected.get("upstream_citations"):
        errors.append(f"manifest {cid}: Lean result {pid} upstream_citations mismatch")
    ax = rec.get("axioms")
    if not isinstance(ax, list) or not all(isinstance(a, str) for a in ax):
        errors.append(f"manifest {cid}: Lean result {pid} axioms invalid")
    else:
        if "sorryAx" in ax or set(ax) - LEAN_ALLOWED_AXIOMS:
            errors.append(f"manifest {cid}: Lean result {pid} uses disallowed axioms")
    rel = expected.get("file") or ""
    src = root / rel
    if not src.is_file():
        errors.append(f"manifest {cid}: Lean result {pid} source file missing")
        return
    text = src.read_text(encoding="utf-8")
    code = _strip_lean_comments_for_validation(text)
    if re.search(r"\b(?:sorry|admit)\b", code):
        errors.append(f"manifest {cid}: Lean result {pid} source contains code-level sorry/admit")
    if re.search(r"(?m)^\s*(?:axiom|constant)\s+[A-Za-z_]", code):
        errors.append(f"manifest {cid}: Lean result {pid} source declares custom axiom/constant")
    thm = expected.get("theorem") or ""
    m = re.search(r"(?m)^\s*theorem\s+" + re.escape(thm) + r"\b", text)
    if not m:
        errors.append(f"manifest {cid}: Lean result {pid} theorem declaration missing")
    else:
        tail = "\n".join([ln for ln in text[:m.start()].splitlines() if ln.strip()][-12:])
        if f"-- @property {pid}" not in tail or "-- @assumptions " not in tail:
            errors.append(f"manifest {cid}: Lean result {pid} missing theorem annotations")
    cites = expected.get("upstream_citations")
    if not isinstance(cites, list) or not cites:
        errors.append(f"manifest {cid}: Lean result {pid} citations missing")
    else:
        for c in cites:
            if not isinstance(c, dict) or set(c.keys()) != {"path", "line_range"}:
                errors.append(f"manifest {cid}: Lean result {pid} citation schema invalid")
                continue
            cf = root / "spec-source" / str(c.get("path") or "")
            lr = c.get("line_range")
            if not cf.is_file() or not (isinstance(lr, list) and len(lr) == 2
                                        and all(isinstance(x, int) for x in lr)
                                        and 1 <= lr[0] <= lr[1] <= len(cf.read_text(encoding="utf-8").splitlines())):
                errors.append(f"manifest {cid}: Lean result {pid} citation invalid")


def _validate_lean_tools(details: dict, errors: list, root: Path):
    cid = "CHECK-LEAN-PROOFS"
    tools = details.get("tools")
    if not isinstance(tools, dict) or set(tools.keys()) != {"lean"}:
        errors.append(f"manifest {cid}: Lean tools missing")
        return
    t = tools.get("lean")
    if not isinstance(t, dict):
        errors.append(f"manifest {cid}: Lean tool record invalid")
        return
    ver = t.get("version")
    if not isinstance(ver, str) or not ver.strip() or ver.strip().lower() == "unknown":
        errors.append(f"manifest {cid}: Lean tool version missing")
    try:
        desc = hermetic.load_descriptor(root)
        prefix = next((x.get("version_prefix") or "4.33.1" for x in (desc.get("tools") or [])
                       if x.get("name") == "lean"), "4.33.1")
        if isinstance(ver, str) and prefix not in ver:
            errors.append(f"manifest {cid}: Lean version does not match pinned prefix")
    except Exception:
        errors.append(f"manifest {cid}: toolchain descriptor unavailable")


def _validate_lean_proofs_result(details: dict, m: dict, errors: list, root: Path):
    cid = "CHECK-LEAN-PROOFS"
    if not isinstance(details, dict):
        errors.append(f"manifest {cid}: Lean proof details missing")
        return
    if details.get("schema_version") != 2:
        errors.append(f"manifest {cid}: Lean proof schema_version invalid")
    if details.get("checker") != "lean-kernel-axiom-check":
        errors.append(f"manifest {cid}: Lean proof checker invalid")
    if details.get("ok") is not True or details.get("outcome") != "passed":
        errors.append(f"manifest {cid}: Lean proof details not passing")
    if details.get("universal_claim") is not True or details.get("unbounded_proof") is not True:
        errors.append(f"manifest {cid}: Lean proof must be marked universal/unbounded")
    if details.get("errors"):
        errors.append(f"manifest {cid}: Lean proof errors recorded")
    _validate_lean_tools(details, errors, root)
    expected = _lean_proofs_registry(root)
    results = details.get("results")
    if not isinstance(results, dict) or not results:
        errors.append(f"manifest {cid}: Lean proof results missing/empty")
        return
    if set(results.keys()) != set(expected.keys()):
        errors.append(f"manifest {cid}: Lean proof coverage mismatch: "
                      f"missing={sorted(set(expected) - set(results))[:5]} extra={sorted(set(results) - set(expected))[:5]}")
    if details.get("proof_count") != len(results):
        errors.append(f"manifest {cid}: Lean proof_count mismatch")
    for pid, rec in results.items():
        if pid in expected:
            _validate_lean_record(pid, rec, expected[pid], errors, root)
        else:
            errors.append(f"manifest {cid}: Lean result {pid} not registered")
    claimed = {pid for pid, p in _properties_map(root).items() if p.get("checker") == "lean"}
    if claimed != set(expected.keys()):
        errors.append(f"manifest {cid}: properties.yaml Lean claim set differs from lean-proofs registry")


def _validate_lean_property_result(pid: str, details: dict, errors: list, root: Path):
    expected = _lean_proofs_registry(root).get(pid)
    if expected is None:
        errors.append(f"manifest {pid}: checker lean but property has no lean-proofs metadata")
        return
    if not isinstance(details, dict):
        errors.append(f"manifest {pid}: Lean property details missing")
        return
    if details.get("schema_version") != 2 or details.get("checker") != "lean-kernel-axiom-check":
        errors.append(f"manifest {pid}: Lean property checker/schema invalid")
    if details.get("ok") is not True or details.get("outcome") != "passed":
        errors.append(f"manifest {pid}: Lean property details not passing")
    if details.get("universal_claim") is not True or details.get("unbounded_proof") is not True:
        errors.append(f"manifest {pid}: Lean property missing universal/unbounded markers")
    if details.get("errors"):
        errors.append(f"manifest {pid}: Lean property errors recorded")
    _validate_lean_tools(details, errors, root)
    results = details.get("results")
    if not isinstance(results, dict) or set(results.keys()) != {pid}:
        errors.append(f"manifest {pid}: Lean property result coverage invalid")
        return
    if details.get("proof_count") != 1:
        errors.append(f"manifest {pid}: Lean property proof_count invalid")
    _validate_lean_record(pid, results.get(pid), expected, errors, root)

def _validate_result_artifact(bundle: Path, m: dict, cid: str, errors: list, root: Path | None = None):
    arts = m.get("artifacts") or {}
    art = arts.get("result") or {}
    rel = art.get("path")
    if not isinstance(rel, str) or rel.startswith("/") or ".." in Path(rel).parts:
        errors.append(f"manifest {cid}: invalid result artifact path")
        return
    p = bundle / rel
    if not p.is_file():
        errors.append(f"manifest {cid}: result artifact missing: {rel}")
        return
    if digest_bytes(p) != art.get("sha256"):
        errors.append(f"manifest {cid}: result artifact hash mismatch")
        return
    try:
        res = load_json(p)
    except Exception as exc:
        errors.append(f"manifest {cid}: result artifact invalid JSON: {type(exc).__name__}")
        return
    if not isinstance(res, dict):
        errors.append(f"manifest {cid}: result artifact not an object")
        return
    if res.get("truncated") is True:
        errors.append(f"manifest {cid}: result artifact marked truncated")
    if res.get("outcome") != m["result"]["outcome"]:
        errors.append(f"manifest {cid}: result artifact outcome {res.get('outcome')} != manifest outcome {m['result']['outcome']}")
    if res.get("exit_code") != m["result"]["exit_code"]:
        errors.append(f"manifest {cid}: result artifact exit_code mismatch")
    if res.get("failure_reason") != m["result"]["failure_reason"]:
        errors.append(f"manifest {cid}: result artifact failure_reason mismatch")
    if res.get("check_or_property_id") != cid:
        errors.append(f"manifest {cid}: result artifact check id mismatch")
    if m["result"]["outcome"] == "passed":
        if res.get("outcome") != "passed" or res.get("exit_code") != 0:
            errors.append(f"manifest {cid}: self-attested pass contradicts result artifact")
        details = res.get("details")
        if isinstance(details, dict) and details.get("ok") is False:
            errors.append(f"manifest {cid}: self-attested pass contradicts checker ok=false")
        if isinstance(details, dict) and details.get("truncated") is True:
            errors.append(f"manifest {cid}: truncated checker output cannot pass")
        if cid == "CHECK-INVARIANTS":
            _validate_invariants_result(details, m, errors)
        elif cid == "CHECK-TLA-DRIFT":
            _validate_tla_result(details, m, errors)
        elif cid == "CHECK-BOUNDED-MODELCHECK":
            _validate_bounded_modelcheck_result(details, m, errors, root or ROOT)
        elif cid == "CHECK-LEAN-PROOFS":
            _validate_lean_proofs_result(details, m, errors, root or ROOT)
        elif cid == "CHECK-LIVENESS":
            _validate_liveness_result(details, m, errors, root or ROOT)
        elif cid in MODELCHECK_IDS:
            _validate_modelcheck_result(cid, details, m, errors)
        pp = _properties_map(root or ROOT).get(cid)
        if isinstance(details, dict) and pp is not None and pp.get("checker") == "lean":
            _validate_lean_property_result(cid, details, errors, root or ROOT)
        elif (isinstance(details, dict) and pp is not None and pp.get("checker") == "tlc"
              and (pp.get("quantifiers") or {}).get("scope") == "liveness"):
            _validate_liveness_property_result(cid, details, errors, root or ROOT)


def _validate_invariants_result(details: dict, m: dict, errors: list):
    cid = "CHECK-INVARIANTS"
    if not isinstance(details, dict):
        errors.append(f"manifest {cid}: invariant details missing")
        return
    if details.get("checker") != "quint-run-invariant":
        errors.append(f"manifest {cid}: invariant checker invalid")
    if details.get("evidence_class") != "bounded-simulation-invariant":
        errors.append(f"manifest {cid}: invariant evidence_class invalid")
    if details.get("ok") is not True or details.get("outcome") != "passed":
        errors.append(f"manifest {cid}: invariant details not passing")
    b = details.get("bounds") or {}
    if b.get("exhaustive") is not False or b.get("universal_claim") is not False:
        errors.append(f"manifest {cid}: bounded simulation must be non-exhaustive and non-universal")
    for key in ("max_samples", "max_steps", "seed", "timeout_ms"):
        if not isinstance(b.get(key), int) or b.get(key) <= 0:
            errors.append(f"manifest {cid}: invariant bounds.{key} invalid")
    results = details.get("results")
    if not isinstance(results, dict) or not results:
        errors.append(f"manifest {cid}: invariant results missing/empty")
        return
    if details.get("property_count") != len(results):
        errors.append(f"manifest {cid}: invariant property_count mismatch")
    if details.get("expected_outcome_mismatches"):
        errors.append(f"manifest {cid}: invariant expected_outcome_mismatches non-empty")
    if details.get("violations_unexpected"):
        errors.append(f"manifest {cid}: unexpected invariant violations recorded")
    if details.get("errors"):
        errors.append(f"manifest {cid}: invariant errors recorded")
    for pid, r in results.items():
        if not isinstance(r, dict):
            errors.append(f"manifest {cid}: property {pid} result invalid")
            continue
        if r.get("outcome") not in ("passed", "falsified"):
            errors.append(f"manifest {cid}: property {pid} outcome {r.get('outcome')} invalid for passing check")
        if r.get("outcome") != r.get("expected_outcome"):
            errors.append(f"manifest {cid}: property {pid} outcome does not match expected")
        if r.get("expected_outcome") == "passed" and r.get("violation") is True:
            errors.append(f"manifest {cid}: property {pid} passed with violation=true")
        if r.get("expected_outcome") == "passed":
            # A passing simulation is evidence only if it ran on every declared
            # seed and reached the states the property is about.
            seeds = [str(x) for x in (b.get("seeds") or [])]
            per_seed = r.get("per_seed") or {}
            if len(seeds) < 3 or any(per_seed.get(x) != "no_violation" for x in seeds):
                errors.append(f"manifest {cid}: property {pid} lacks a no-violation result on every declared seed")
            nv = r.get("nonvacuity") or {}
            if not nv or any(v != "reached" for v in nv.values()):
                errors.append(f"manifest {cid}: property {pid} has no reached non-vacuity predicate")


def _validation_simulation_properties(root: Path):
    import yaml
    props = yaml.safe_load((root / "spec" / "properties.yaml").read_text(encoding="utf-8")) or {}
    out = {}
    for p in props.get("properties") or []:
        model = p.get("model") or ""
        mod = p.get("property_module") or ""
        if not (model.startswith("protocol/") and model.endswith(".qnt")):
            continue
        if not (mod.startswith("properties/") and mod.endswith(".qnt")):
            continue
        if not p.get("formal_predicate") or not p.get("witness_run"):
            continue
        out[p["property_id"]] = p
    return out


def _validation_tlc_cfg(path: Path):
    cfg = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.split("\\\\", 1)[0].strip()
        if not line or line.startswith("\\\\"):
            continue
        parts = line.split(None, 1)
        if parts:
            cfg[parts[0].upper()] = parts[1].strip() if len(parts) > 1 else ""
    return cfg


MODELCHECK_MODEL_KEYS = {"model", "property_module", "strategy", "max_steps", "timeout_ms",
                         "heap_mb", "constants", "bound_rationale"}
MODELCHECK_RESULT_KEYS = {"property_id", "expected_outcome", "outcome", "result", "tool",
                          "version", "model", "property_module", "formal_predicate", "bound",
                          "wall_time"}


def _validate_bounded_modelcheck_result(details: dict, m: dict, errors: list, root: Path):
    cid = "CHECK-BOUNDED-MODELCHECK"
    if not isinstance(details, dict):
        errors.append(f"manifest {cid}: bounded modelcheck details missing")
        return
    if details.get("schema_version") != 1:
        errors.append(f"manifest {cid}: bounded modelcheck schema_version invalid")
    if details.get("checker") != "quint-verify-apalache-bounded":
        errors.append(f"manifest {cid}: bounded modelcheck checker invalid")
    if details.get("ok") is not True or details.get("outcome") != "passed":
        errors.append(f"manifest {cid}: bounded modelcheck details not passing")
    if details.get("partial") is True:
        errors.append(f"manifest {cid}: partial bounded modelcheck cannot pass")
    if details.get("universal_claim") is not False or details.get("bounded_evidence") is not True:
        errors.append(f"manifest {cid}: bounded modelcheck must be bounded evidence without universal claim")
    if details.get("config") != "tla/cfg/modelcheck.yaml":
        errors.append(f"manifest {cid}: bounded modelcheck config path invalid")
    if details.get("errors"):
        errors.append(f"manifest {cid}: bounded modelcheck errors recorded")
    if details.get("expected_outcome_mismatches"):
        errors.append(f"manifest {cid}: bounded modelcheck expected_outcome_mismatches non-empty")
    tools = details.get("tools")
    if not isinstance(tools, dict):
        errors.append(f"manifest {cid}: bounded modelcheck tools missing")
    else:
        for tname in ("quint", "apalache", "tlc"):
            t = tools.get(tname)
            if not isinstance(t, dict):
                errors.append(f"manifest {cid}: bounded modelcheck tool {tname} missing")
            else:
                ver = t.get("version")
                if not isinstance(ver, str) or not ver.strip() or ver.strip().lower() == "unknown":
                    errors.append(f"manifest {cid}: bounded modelcheck tool {tname} version missing")
    models = details.get("models")
    results = details.get("results")
    if not isinstance(models, dict) or not models:
        errors.append(f"manifest {cid}: bounded modelcheck models missing/empty")
        return
    if not isinstance(results, dict) or not results:
        errors.append(f"manifest {cid}: bounded modelcheck results missing/empty")
        return
    if details.get("property_count") != len(results):
        errors.append(f"manifest {cid}: bounded modelcheck property_count mismatch")
    for name, rec in models.items():
        if not isinstance(rec, dict):
            errors.append(f"manifest {cid}: model {name} summary invalid")
            continue
        if set(rec.keys()) != MODELCHECK_MODEL_KEYS:
            errors.append(f"manifest {cid}: model {name} summary key set invalid")
            continue
        if rec.get("model") != f"protocol/{name}.qnt":
            errors.append(f"manifest {cid}: model {name} name mismatch")
        ms = rec.get("max_steps")
        if not isinstance(ms, int) or ms < 0 or ms > 2:
            errors.append(f"manifest {cid}: model {name} max_steps invalid")
        if not isinstance(rec.get("timeout_ms"), int) or rec["timeout_ms"] < 1000:
            errors.append(f"manifest {cid}: model {name} timeout_ms invalid")
        if not isinstance(rec.get("heap_mb"), int) or rec["heap_mb"] <= 0:
            errors.append(f"manifest {cid}: model {name} heap_mb invalid")
        if rec.get("strategy") not in ("batch", "per_property"):
            errors.append(f"manifest {cid}: model {name} strategy invalid")
        if not isinstance(rec.get("constants"), dict):
            errors.append(f"manifest {cid}: model {name} constants invalid")
        if not isinstance(rec.get("bound_rationale"), str) or not rec["bound_rationale"].strip():
            errors.append(f"manifest {cid}: model {name} bound_rationale missing")
    expected_props = _validation_simulation_properties(root)
    if set(results.keys()) != set(expected_props.keys()):
        missing = sorted(set(expected_props) - set(results))
        extra = sorted(set(results) - set(expected_props))
        errors.append(f"manifest {cid}: bounded modelcheck property coverage mismatch: "
                      f"missing={missing[:5]} extra={extra[:5]}")
    observed_models = set()
    outcome_counts = {}
    for pid, r in results.items():
        if not isinstance(r, dict):
            errors.append(f"manifest {cid}: property {pid} result invalid")
            continue
        if set(r.keys()) != MODELCHECK_RESULT_KEYS:
            errors.append(f"manifest {cid}: property {pid} result key set invalid")
            continue
        p = expected_props.get(pid)
        expected_outcome = r.get("expected_outcome")
        outcome = r.get("outcome")
        if expected_outcome not in ("passed", "falsified"):
            errors.append(f"manifest {cid}: property {pid} expected_outcome invalid")
        if outcome != expected_outcome:
            errors.append(f"manifest {cid}: property {pid} outcome does not match expected")
        if outcome in ("passed", "falsified"):
            outcome_counts[outcome] = outcome_counts.get(outcome, 0) + 1
        else:
            errors.append(f"manifest {cid}: property {pid} outcome {outcome} invalid for passing check")
        if not isinstance(r.get("result"), str) or not r["result"].strip():
            errors.append(f"manifest {cid}: property {pid} result missing")
        if not isinstance(r.get("version"), str) or not r["version"].strip() or r["version"].strip().lower() == "unknown":
            errors.append(f"manifest {cid}: property {pid} version missing")
        if not isinstance(r.get("wall_time"), str) or not r["wall_time"].strip():
            errors.append(f"manifest {cid}: property {pid} wall_time missing")
        if p is not None:
            if r.get("model") != p.get("model") or r.get("property_module") != p.get("property_module"):
                errors.append(f"manifest {cid}: property {pid} model/property_module mismatch")
            if r.get("formal_predicate") != p.get("formal_predicate"):
                errors.append(f"manifest {cid}: property {pid} formal_predicate mismatch")
            pep = p.get("expected_outcome") or "passed"
            if expected_outcome != pep:
                errors.append(f"manifest {cid}: property {pid} expected_outcome disagrees with registry")
        model_stem = Path(str(r.get("model") or "")).stem
        observed_models.add(model_stem)
        mrec = models.get(model_stem)
        bound = r.get("bound")
        if not isinstance(mrec, dict) or not isinstance(bound, dict):
            errors.append(f"manifest {cid}: property {pid} model or bound missing")
            continue
        tool = r.get("tool")
        if expected_outcome == "passed":
            if tool != "quint verify --backend apalache" or outcome != "passed":
                errors.append(f"manifest {cid}: property {pid} expected-pass lacks Apalache pass evidence")
            req = {"max_steps", "constants", "init", "step", "batch_size", "strategy"}
            if set(bound.keys()) != req:
                errors.append(f"manifest {cid}: property {pid} Apalache bound key set invalid")
            else:
                if bound.get("strategy") != "quint-verify-apalache-bounded":
                    errors.append(f"manifest {cid}: property {pid} bound strategy invalid")
                if bound.get("max_steps") != mrec.get("max_steps"):
                    errors.append(f"manifest {cid}: property {pid} bound max_steps disagrees with model config")
                if bound.get("constants") != mrec.get("constants"):
                    errors.append(f"manifest {cid}: property {pid} bound constants disagree with model config")
                if not isinstance(bound.get("batch_size"), int) or bound["batch_size"] < 1:
                    errors.append(f"manifest {cid}: property {pid} bound batch_size invalid")
                if not isinstance(bound.get("init"), str) or not bound["init"].strip():
                    errors.append(f"manifest {cid}: property {pid} bound init missing")
                if not isinstance(bound.get("step"), str) or not bound["step"].strip():
                    errors.append(f"manifest {cid}: property {pid} bound step missing")
        elif expected_outcome == "falsified":
            if tool != "tlc" or outcome != "falsified":
                errors.append(f"manifest {cid}: property {pid} expected-falsified lacks TLC counterexample evidence")
            base = {"max_depth", "constants", "init", "step", "finding_wrapper",
                    "finding_config", "batch_size", "strategy"}
            if not base.issubset(set(bound.keys())) or not set(bound.keys()).issubset(base | {"observed_trace_state"}):
                errors.append(f"manifest {cid}: property {pid} TLC bound key set invalid")
            else:
                if bound.get("strategy") != "tlc-focused-finding":
                    errors.append(f"manifest {cid}: property {pid} TLC bound strategy invalid")
                md = bound.get("max_depth")
                if not isinstance(md, int) or md < 1 or md > 30:
                    errors.append(f"manifest {cid}: property {pid} TLC max_depth invalid")
                if bound.get("constants") != mrec.get("constants"):
                    errors.append(f"manifest {cid}: property {pid} TLC constants disagree with model config")
                if bound.get("batch_size") != 1:
                    errors.append(f"manifest {cid}: property {pid} TLC batch_size must be 1")
                wr = bound.get("finding_wrapper")
                cf = bound.get("finding_config")
                if not isinstance(wr, str) or not wr.startswith("tla/properties/") or not wr.endswith(".tla"):
                    errors.append(f"manifest {cid}: property {pid} finding_wrapper invalid")
                elif not (root / wr).is_file():
                    errors.append(f"manifest {cid}: property {pid} finding_wrapper missing")
                else:
                    wtext = (root / wr).read_text(encoding="utf-8")
                    if not re.search(r"^----\s+MODULE\s+" + re.escape(Path(wr).stem) + r"\s+----", wtext, re.M):
                        errors.append(f"manifest {cid}: property {pid} finding_wrapper module header invalid")
                    if not re.search(r"^NoFinding\s*==", wtext, re.M):
                        errors.append(f"manifest {cid}: property {pid} finding_wrapper lacks NoFinding")
                if not isinstance(cf, str) or not cf.startswith("tla/cfg/") or not cf.endswith(".cfg"):
                    errors.append(f"manifest {cid}: property {pid} finding_config invalid")
                elif not (root / cf).is_file():
                    errors.append(f"manifest {cid}: property {pid} finding_config missing")
                else:
                    cfg_map = _validation_tlc_cfg(root / cf)
                    if cfg_map.get("INIT") != bound.get("init") or cfg_map.get("NEXT") != bound.get("step"):
                        errors.append(f"manifest {cid}: property {pid} TLC cfg INIT/NEXT disagree with bound")
                    if cfg_map.get("INVARIANT") != "NoFinding":
                        errors.append(f"manifest {cid}: property {pid} TLC cfg must use INVARIANT NoFinding")
                    if cfg_map.get("CHECK_DEADLOCK") != "FALSE":
                        errors.append(f"manifest {cid}: property {pid} TLC cfg must set CHECK_DEADLOCK FALSE")
                obs = bound.get("observed_trace_state")
                if obs is not None and (not isinstance(obs, int) or obs < 1 or (isinstance(md, int) and obs > md)):
                    errors.append(f"manifest {cid}: property {pid} observed_trace_state invalid")
    if outcome_counts != details.get("outcome_counts"):
        errors.append(f"manifest {cid}: outcome_counts mismatch")
    if set(models.keys()) != observed_models:
        errors.append(f"manifest {cid}: models summary does not match result models")
def _validation_liveness_properties(root: Path):
    props_doc = yaml.safe_load((root / "spec" / "properties.yaml").read_text(encoding="utf-8")) or {}
    props = props_doc.get("properties") or []
    out = {}
    for p in props:
        if p.get("checker") == "tlc" and p.get("kind") == "liveness":
            out[p["property_id"]] = p
    return out, props_doc


def _validate_liveness_tools(details: dict, errors: list, root: Path):
    cid = "CHECK-LIVENESS"
    tools = details.get("tools")
    if not isinstance(tools, dict):
        errors.append(f"manifest {cid}: liveness tools missing")
        return
    desc = hermetic.load_descriptor(root)
    prefixes = {}
    for t in desc.get("tools") or []:
        if t.get("name") in ("tlc", "java"):
            prefixes[t["name"]] = str(t.get("version_prefix") or "")
    for tname in ("tlc", "java"):
        t = tools.get(tname)
        if not isinstance(t, dict):
            errors.append(f"manifest {cid}: liveness tool {tname} missing")
            continue
        ver = t.get("version")
        if not isinstance(ver, str) or not ver.strip() or ver.strip().lower() == "unknown":
            errors.append(f"manifest {cid}: liveness tool {tname} version missing")
            continue
        pref = prefixes.get(tname) or ""
        if pref and pref not in ver:
            errors.append(f"manifest {cid}: liveness tool {tname} version {ver!r} lacks required prefix {pref!r}")


def _validate_liveness_run(cid: str, pid: str, kind: str, run, expected_cfg: str, errors: list):
    if not isinstance(run, dict):
        errors.append(f"manifest {cid}: property {pid} {kind} result missing")
        return
    required = {"config", "specification", "outcome", "error", "returncode",
                "states_generated", "distinct_states", "queue_states",
                "complete_state_space", "no_error_found", "temporal_violated",
                "counterexample_reported", "invariant_violated", "wall_time"}
    if set(run.keys()) != required:
        errors.append(f"manifest {cid}: property {pid} {kind} result key set invalid")
        return
    spec = "FairSpec" if kind == "fair" else "UnfairSpec"
    if run.get("config") != expected_cfg:
        errors.append(f"manifest {cid}: property {pid} {kind} config mismatch")
    if run.get("specification") != spec:
        errors.append(f"manifest {cid}: property {pid} {kind} specification mismatch")
    if not isinstance(run.get("wall_time"), str) or not run["wall_time"].strip():
        errors.append(f"manifest {cid}: property {pid} {kind} wall_time missing")
    if run.get("error") is not None:
        errors.append(f"manifest {cid}: property {pid} {kind} passing run records error {run.get('error')!r}")
    sg, ds, qs = run.get("states_generated"), run.get("distinct_states"), run.get("queue_states")
    if not isinstance(sg, int) or sg <= 0:
        errors.append(f"manifest {cid}: property {pid} {kind} states_generated invalid")
    if not isinstance(ds, int) or ds <= 0:
        errors.append(f"manifest {cid}: property {pid} {kind} distinct_states invalid")
    if not isinstance(qs, int) or qs < 0:
        errors.append(f"manifest {cid}: property {pid} {kind} queue_states invalid")
    for flag in ("complete_state_space", "no_error_found", "temporal_violated",
                 "counterexample_reported", "invariant_violated"):
        if not isinstance(run.get(flag), bool):
            errors.append(f"manifest {cid}: property {pid} {kind} flag {flag} invalid")
    rc = run.get("returncode")
    if kind == "fair":
        if run.get("outcome") != "passed":
            errors.append(f"manifest {cid}: property {pid} fair outcome not passed")
        if rc != 0:
            errors.append(f"manifest {cid}: property {pid} fair returncode must be 0")
        if run.get("complete_state_space") is not True:
            errors.append(f"manifest {cid}: property {pid} fair lacks complete-state-space marker")
        if run.get("no_error_found") is not True:
            errors.append(f"manifest {cid}: property {pid} fair lacks no-error marker")
        if run.get("temporal_violated") is not False or run.get("counterexample_reported") is not False:
            errors.append(f"manifest {cid}: property {pid} fair contradicts temporal pass markers")
        if run.get("invariant_violated") is not False:
            errors.append(f"manifest {cid}: property {pid} fair reports invariant violation")
        if qs != 0:
            errors.append(f"manifest {cid}: property {pid} fair queue not empty")
    else:
        if run.get("outcome") != "expected_counterexample":
            errors.append(f"manifest {cid}: property {pid} unfair outcome not expected_counterexample")
        if rc != 13:
            errors.append(f"manifest {cid}: property {pid} unfair returncode must be 13 (temporal violation)")
        if run.get("complete_state_space") is not True:
            errors.append(f"manifest {cid}: property {pid} unfair lacks complete-state-space marker")
        if run.get("temporal_violated") is not True:
            errors.append(f"manifest {cid}: property {pid} unfair lacks temporal-violation marker")
        if run.get("counterexample_reported") is not True:
            errors.append(f"manifest {cid}: property {pid} unfair lacks counterexample marker")
        if run.get("no_error_found") is not False:
            errors.append(f"manifest {cid}: property {pid} unfair incorrectly reports no error")
        if run.get("invariant_violated") is not False:
            errors.append(f"manifest {cid}: property {pid} unfair reports invariant violation")
        if qs != 0:
            errors.append(f"manifest {cid}: property {pid} unfair queue not empty")


def _validate_liveness_case_record(cid: str, case_name: str, rec, cfg_case: dict,
                                   defaults: dict, errors: list):
    expected_timeout = int(cfg_case.get("timeout_ms") or defaults.get("timeout_ms") or 120000)
    expected_heap = int(cfg_case.get("heap_mb") or defaults.get("heap_mb") or 2048)
    expected = {
        "model": cfg_case.get("model"),
        "generated_tla": cfg_case.get("generated_tla"),
        "wrapper": cfg_case.get("wrapper"),
        "fair_config": cfg_case.get("fair_config"),
        "unfair_config": cfg_case.get("unfair_config"),
        "fairness_premise": cfg_case.get("fairness_premise"),
        "assumption": cfg_case.get("assumption"),
        "invariant": cfg_case.get("invariant"),
        "constants": cfg_case.get("constants") or {},
        "timeout_ms": expected_timeout,
        "heap_mb": expected_heap,
        "soundness_note": cfg_case.get("soundness_note"),
        "properties": None,
    }
    if not isinstance(rec, dict) or set(rec.keys()) != set(expected.keys()):
        errors.append(f"manifest {cid}: liveness case {case_name} key set invalid")
        return
    for key, val in expected.items():
        if key == "properties":
            continue
        if rec.get(key) != val:
            errors.append(f"manifest {cid}: liveness case {case_name} {key} disagrees with liveness config")


def _validate_liveness_property_record(cid: str, pid: str, rec, p: dict, case_name: str,
                                       cfg_case: dict, root: Path, errors: list):
    expected_keys = {"property_id", "name", "formal_predicate", "model", "property_module",
                     "config", "unfair_config", "expected_outcome", "outcome", "tool",
                     "version", "fair", "unfair"}
    if not isinstance(rec, dict) or set(rec.keys()) != expected_keys:
        errors.append(f"manifest {cid}: liveness property {pid} result key set invalid")
        return
    checks = [
        (rec.get("property_id") == pid, "property_id mismatch"),
        (rec.get("name") == p.get("formal_predicate"), "name mismatch"),
        (rec.get("formal_predicate") == p.get("formal_predicate"), "formal_predicate mismatch"),
        (rec.get("model") == p.get("model"), "model mismatch"),
        (rec.get("property_module") == p.get("property_module"), "property_module mismatch"),
        (rec.get("config") == p.get("config"), "config mismatch"),
        (rec.get("unfair_config") == p.get("unfair_config"), "unfair_config mismatch"),
        (rec.get("expected_outcome") == "passed", "expected_outcome mismatch"),
        (rec.get("outcome") == "passed", "outcome not passed"),
        (rec.get("tool") == "tlc", "tool must be tlc"),
    ]
    for ok, msg in checks:
        if not ok:
            errors.append(f"manifest {cid}: liveness property {pid} {msg}")
    ver = rec.get("version")
    if not isinstance(ver, str) or not ver.strip() or "unknown" in ver.lower():
        errors.append(f"manifest {cid}: liveness property {pid} version missing")
    cfg_entry = next((e for e in (cfg_case.get("properties") or [])
                      if e.get("property_id") == pid), None)
    if cfg_entry is None or cfg_entry.get("name") != rec.get("name"):
        errors.append(f"manifest {cid}: liveness property {pid} not matching liveness config case {case_name}")
    _validate_liveness_run(cid, pid, "fair", rec.get("fair"), p.get("config"), errors)
    _validate_liveness_run(cid, pid, "unfair", rec.get("unfair"), p.get("unfair_config"), errors)


def _validate_liveness_result(details: dict, m: dict, errors: list, root: Path):
    cid = "CHECK-LIVENESS"
    if not isinstance(details, dict):
        errors.append(f"manifest {cid}: liveness details missing")
        return
    if details.get("schema_version") != 1:
        errors.append(f"manifest {cid}: liveness schema_version invalid")
    if details.get("checker") != "tlc-paired-fair-unfair-liveness":
        errors.append(f"manifest {cid}: liveness checker invalid")
    if details.get("ok") is not True or details.get("outcome") != "passed":
        errors.append(f"manifest {cid}: liveness details not passing")
    if details.get("partial") is not False:
        errors.append(f"manifest {cid}: partial liveness aggregate cannot pass")
    if details.get("offline") is not True:
        errors.append(f"manifest {cid}: liveness must be offline")
    if details.get("universal_claim") is not False or details.get("bounded_evidence") is not True:
        errors.append(f"manifest {cid}: liveness must be bounded evidence without universal claim")
    if details.get("config") != "tla/cfg/liveness.yaml":
        errors.append(f"manifest {cid}: liveness config path invalid")
    if details.get("errors"):
        errors.append(f"manifest {cid}: liveness errors recorded")
    _validate_liveness_tools(details, errors, root)
    props, props_doc = _validation_liveness_properties(root)
    cfg = yaml.safe_load((root / "tla" / "cfg" / "liveness.yaml").read_text(encoding="utf-8")) or {}
    import liveness_checks as lv
    for e in lv.validate_config(root, cfg, props_doc):
        errors.append(f"manifest {cid}: liveness config invalid: {e.get('message')}")
    cfg_cases = cfg.get("cases") or {}
    defaults = cfg.get("defaults") or {}
    cases = details.get("cases")
    if not isinstance(cases, dict) or not cases:
        errors.append(f"manifest {cid}: liveness cases missing/empty")
        return
    if set(cases.keys()) != set(cfg_cases.keys()):
        errors.append(f"manifest {cid}: liveness case set mismatch")
    seen = set()
    for case_name, crec in cases.items():
        cfg_case = cfg_cases.get(case_name)
        if not isinstance(crec, dict) or not isinstance(cfg_case, dict):
            errors.append(f"manifest {cid}: liveness case {case_name} invalid")
            continue
        _validate_liveness_case_record(cid, case_name, crec, cfg_case, defaults, errors)
        plist = crec.get("properties")
        if not isinstance(plist, list) or not plist:
            errors.append(f"manifest {cid}: liveness case {case_name} properties missing/empty")
            continue
        for rec in plist:
            pid = rec.get("property_id") if isinstance(rec, dict) else None
            if pid in seen:
                errors.append(f"manifest {cid}: liveness property {pid} appears more than once")
            seen.add(pid)
            p = props.get(pid)
            if p is None:
                errors.append(f"manifest {cid}: liveness case {case_name} includes unknown/non-liveness property {pid}")
                continue
            _validate_liveness_property_record(cid, pid, rec, p, case_name, cfg_case, root, errors)
    if seen != set(props.keys()):
        errors.append(f"manifest {cid}: liveness property coverage mismatch: "
                      f"missing={sorted(set(props) - seen)[:5]} extra={sorted(seen - set(props))[:5]}")
    if details.get("property_count") != len(props):
        errors.append(f"manifest {cid}: liveness property_count mismatch")
    summary = details.get("summary")
    if not isinstance(summary, dict):
        errors.append(f"manifest {cid}: liveness summary missing")
    else:
        expected_summary = {"properties": len(props), "passed": len(props), "failed": 0,
                            "inconclusive": 0, "cases": len(cfg_cases)}
        if summary != expected_summary:
            errors.append(f"manifest {cid}: liveness summary mismatch")


def _validate_liveness_property_result(pid: str, details: dict, errors: list, root: Path):
    cid = "CHECK-LIVENESS"
    props, props_doc = _validation_liveness_properties(root)
    p = props.get(pid)
    if p is None:
        errors.append(f"manifest {cid}: property {pid} is not a registered tlc liveness property")
        return
    if not isinstance(details, dict):
        errors.append(f"manifest {cid}: liveness property {pid} details missing")
        return
    if details.get("schema_version") != 1:
        errors.append(f"manifest {cid}: liveness property {pid} schema_version invalid")
    if details.get("checker") != "tlc-paired-fair-unfair-liveness":
        errors.append(f"manifest {cid}: liveness property {pid} checker invalid")
    if details.get("ok") is not True or details.get("outcome") != "passed":
        errors.append(f"manifest {cid}: liveness property {pid} details not passing")
    if details.get("partial") is not True:
        errors.append(f"manifest {cid}: liveness property check must be partial")
    if details.get("offline") is not True:
        errors.append(f"manifest {cid}: liveness property {pid} must be offline")
    if details.get("universal_claim") is not False or details.get("bounded_evidence") is not True:
        errors.append(f"manifest {cid}: liveness property {pid} must be bounded without universal claim")
    if details.get("config") != "tla/cfg/liveness.yaml":
        errors.append(f"manifest {cid}: liveness property {pid} config path invalid")
    if details.get("errors"):
        errors.append(f"manifest {cid}: liveness property {pid} errors recorded")
    _validate_liveness_tools(details, errors, root)
    cfg = yaml.safe_load((root / "tla" / "cfg" / "liveness.yaml").read_text(encoding="utf-8")) or {}
    cfg_cases = cfg.get("cases") or {}
    defaults = cfg.get("defaults") or {}
    case_name = None
    cfg_case = None
    for cname, crec in cfg_cases.items():
        if any(e.get("property_id") == pid for e in (crec.get("properties") or [])):
            case_name, cfg_case = cname, crec
            break
    if cfg_case is None:
        errors.append(f"manifest {cid}: liveness property {pid} not declared in liveness config")
        return
    cases = details.get("cases")
    if not isinstance(cases, dict) or set(cases.keys()) != {case_name}:
        errors.append(f"manifest {cid}: liveness property {pid} cases do not match its single case")
        return
    crec = cases.get(case_name)
    _validate_liveness_case_record(cid, case_name, crec, cfg_case, defaults, errors)
    if not isinstance(crec, dict):
        return
    plist = crec.get("properties")
    if not isinstance(plist, list) or len(plist) != 1 or not isinstance(plist[0], dict) \
            or plist[0].get("property_id") != pid:
        errors.append(f"manifest {cid}: liveness property {pid} partial run must contain exactly that property")
        return
    _validate_liveness_property_record(cid, pid, plist[0], p, case_name, cfg_case, root, errors)
    if details.get("property_count") != 1:
        errors.append(f"manifest {cid}: liveness property {pid} property_count must be 1")
    summary = details.get("summary")
    expected_summary = {"properties": 1, "passed": 1, "failed": 0, "inconclusive": 0, "cases": 1}
    if not isinstance(summary, dict) or summary != expected_summary:
        errors.append(f"manifest {cid}: liveness property {pid} summary mismatch")


def _validate_tla_result(details: dict, m: dict, errors: list):
    cid = "CHECK-TLA-DRIFT"
    if not isinstance(details, dict):
        errors.append(f"manifest {cid}: TLA drift details missing")
        return
    if details.get("checker") != "quint-compile-tlaplus":
        errors.append(f"manifest {cid}: TLA checker invalid")
    if details.get("ok") is not True or details.get("outcome") != "passed":
        errors.append(f"manifest {cid}: TLA drift details not passing")
    models = details.get("models")
    if not isinstance(models, dict) or not models:
        errors.append(f"manifest {cid}: TLA models missing/empty")
        return
    if details.get("model_count") != len(models):
        errors.append(f"manifest {cid}: model_count mismatch")
    if details.get("tla_generated_count") != len(models):
        errors.append(f"manifest {cid}: tla_generated_count mismatch")
    if details.get("errors"):
        errors.append(f"manifest {cid}: TLA drift errors recorded")
    for name, md in models.items():
        if not isinstance(md, dict):
            errors.append(f"manifest {cid}: model {name} record invalid")
            continue
        if md.get("compiled") is not True:
            errors.append(f"manifest {cid}: model {name} not compiled")
        if md.get("drift") is not False:
            errors.append(f"manifest {cid}: model {name} drift not false")
        if md.get("compiled_sha256") != md.get("committed_sha256"):
            errors.append(f"manifest {cid}: model {name} compiled/committed hash mismatch")


MODELCHECK_IDS = ("CHECK-TLC", "CHECK-APALACHE", "CHECK-LIVENESS")


def _validate_modelcheck_result(cid: str, details: dict, m: dict, errors: list):
    if not isinstance(details, dict):
        errors.append(f"manifest {cid}: modelcheck details missing")
        return
    if details.get("schema_version") != 2 or details.get("checker") not in ("tlc", "apalache", "liveness"):
        errors.append(f"manifest {cid}: modelcheck details schema/checker invalid")
    if details.get("ok") is not True or details.get("outcome") != "passed":
        errors.append(f"manifest {cid}: modelcheck details not passing")
    if details.get("universal_claim") is not False or details.get("bounded_evidence") is not True:
        errors.append(f"manifest {cid}: modelcheck must be bounded evidence without universal claim")
    if details.get("toolchain_digest") != m.get("toolchain_digest"):
        errors.append(f"manifest {cid}: modelcheck toolchain_digest mismatch")
    models = details.get("models")
    if not isinstance(models, dict) or not models:
        errors.append(f"manifest {cid}: modelcheck models missing/empty")
        return
    for name, md in models.items():
        if not isinstance(md, dict):
            errors.append(f"manifest {cid}: modelcheck model {name} invalid")
            continue
        if md.get("outcome") != "passed":
            errors.append(f"manifest {cid}: modelcheck model {name} outcome {md.get('outcome')} != passed")
        if md.get("universal_claim") is not False or md.get("bounded_evidence") is not True:
            errors.append(f"manifest {cid}: modelcheck model {name} missing bounded/non-universal markers")
        if cid == "CHECK-LIVENESS":
            if md.get("expected") != "fair-satisfied-unfair-violated":
                errors.append(f"manifest {cid}: model {name} paired liveness expectation invalid")
            if not isinstance(md.get("properties"), list) or not md.get("properties"):
                errors.append(f"manifest {cid}: model {name} liveness properties missing")
            if not isinstance(md.get("fairness"), str) or not md.get("fairness").strip():
                errors.append(f"manifest {cid}: model {name} fairness premise missing")
            for kind in ("fair", "unfair"):
                sub = md.get(kind)
                if not isinstance(sub, dict):
                    errors.append(f"manifest {cid}: model {name} {kind} result missing")
                    continue
                if sub.get("outcome") != "passed":
                    errors.append(f"manifest {cid}: model {name} {kind} outcome not passed")
                ses = sub.get("explored_states") or {}
                for k in ("states_generated", "distinct_states"):
                    if not isinstance(ses.get(k), int) or ses.get(k) < 0:
                        errors.append(f"manifest {cid}: model {name} {kind} explored_states.{k} missing/invalid")
            continue
        es = md.get("explored_states")
        if not isinstance(es, dict):
            errors.append(f"manifest {cid}: modelcheck model {name} explored_states missing")
            continue
        if cid == "CHECK-TLC":
            for k in ("states_generated", "distinct_states", "depth", "states_left_on_queue"):
                if not isinstance(es.get(k), int) or es.get(k) < 0:
                    errors.append(f"manifest {cid}: model {name} exact explored_states.{k} missing/invalid")
            b = md.get("bounds") or {}
            if not isinstance(b.get("max_depth"), int) or not isinstance(b.get("max_states"), int):
                errors.append(f"manifest {cid}: model {name} declared bounds missing")
            else:
                if isinstance(es.get("depth"), int) and es["depth"] > b["max_depth"]:
                    errors.append(f"manifest {cid}: model {name} depth exceeds declared max_depth")
                if isinstance(es.get("distinct_states"), int) and es["distinct_states"] > b["max_states"]:
                    errors.append(f"manifest {cid}: model {name} distinct states exceed declared max_states")
            if es.get("states_left_on_queue") != 0:
                errors.append(f"manifest {cid}: model {name} incomplete exploration (states left on queue)")
        elif cid == "CHECK-APALACHE":
            length = md.get("apalache_length")
            max_step = es.get("max_symbolic_step")
            if not isinstance(length, int) or length <= 0:
                errors.append(f"manifest {cid}: model {name} apalache_length invalid")
            if not isinstance(max_step, int) or max_step < 0 or (isinstance(length, int) and max_step > length):
                errors.append(f"manifest {cid}: model {name} max_symbolic_step invalid")
            if es.get("symbolic_bounded_length") != length:
                errors.append(f"manifest {cid}: model {name} bounded length mismatch")
            if es.get("exact_state_count") is not None:
                errors.append(f"manifest {cid}: model {name} must not claim exact enumerated state count for symbolic check")
            br = md.get("bounds_reduction")
            if br is not None:
                if not isinstance(br, dict) or not all(br.get(k) for k in
                        ("original_apalache_length", "reduced_apalache_length", "reason", "soundness_note")):
                    errors.append(f"manifest {cid}: model {name} bounds_reduction incomplete")
                elif br.get("reduced_apalache_length", 0) >= br.get("original_apalache_length", 1):
                    errors.append(f"manifest {cid}: model {name} bounds_reduction not a reduction")
                elif length != br.get("reduced_apalache_length"):
                    errors.append(f"manifest {cid}: model {name} length does not match recorded reduced bound")



def _replay_counterexamples(root: Path, bundle: Path, errors: list):
    ce_entries = []
    bm = load_json(bundle / "manifest.json")
    for e in bm.get("counterexamples") or []:
        p = bundle / e.get("path", "")
        if not p.is_file():
            errors.append(f"counterexample missing: {e.get('path')}")
            continue
        if digest_bytes(p) != e.get("sha256"):
            errors.append(f"counterexample hash mismatch: {e.get('path')}")
            continue
        try:
            obj = load_json(p)
        except Exception:
            errors.append(f"counterexample invalid JSON: {e.get('path')}")
            continue
        ce_entries.append((e, obj))
    sys.path.insert(0, str(root / "conformance"))
    import validate_trace as vt
    for e, obj in ce_entries:
        kind = e.get("kind") or obj.get("kind")
        if not isinstance(obj, dict):
            continue
        # Direct trace counterexample or trace-regression metadata with inline/relative trace
        trace = None
        expected_cls = e.get("expected_classification") or obj.get("expected_classification")
        if isinstance(obj.get("header"), dict) and isinstance(obj.get("events"), list):
            trace = obj
            kind = "trace"
        elif isinstance(obj.get("trace"), dict):
            trace = obj["trace"]
        elif obj.get("trace_path"):
            tp = bundle / obj["trace_path"]
            if tp.is_file():
                trace = load_json(tp)
            else:
                errors.append(f"counterexample trace_path missing: {obj['trace_path']}")
        if trace is not None:
            res = vt.validate_trace(trace, model_path="protocol/convergence.qnt", root=root, shrink=False)
            if res["classification"] == "matched":
                errors.append(f"counterexample trace unexpectedly matches: {e.get('path')}")
            if expected_cls and res["classification"] != expected_cls:
                errors.append(f"counterexample replay classification {res['classification']} != {expected_cls}: {e.get('path')}")
        elif obj.get("ambiguity_id"):
            aid = obj["ambiguity_id"]
            sys.path.insert(0, str(root / "scripts"))
            import ambiguity_check
            rr = ambiguity_check.run_all(root, seed=0, only=aid)
            probe = (rr.get("probes") or {}).get(aid) or {}
            if not rr.get("ok") or probe.get("actual_comparison") != (obj.get("actual_comparison") or "differ"):
                errors.append(f"counterexample ambiguity replay mismatch for {aid}")
            if obj.get("witness_digest") and probe.get("witness_digest") != obj.get("witness_digest"):
                errors.append(f"counterexample ambiguity witness digest mismatch for {aid}")
        elif obj.get("kind") == "property-falsification":
            # Model-checked property counterexample is replayed by full re-execution
            # of the property witness check; require replay command metadata.
            if not obj.get("replay_command"):
                errors.append(f"property counterexample missing replay_command: {e.get('path')}")
        else:
            errors.append(f"unrecognized counterexample structure: {e.get('path')}")


def validate_bundle_structure(root: Path, bundle: Path, *, verify_against_tree: bool = False,
                              require_expected_ids: bool = False, replay: bool = True):
    root = Path(root)
    bundle = Path(bundle)
    errors: list[str] = []
    warnings: list[str] = []
    bundle = Path(bundle)
    if not (bundle / "manifest.json").is_file():
        return {"ok": False, "errors": ["bundle manifest.json missing"], "warnings": []}
    try:
        bm = load_json(bundle / "manifest.json")
    except Exception as exc:
        return {"ok": False, "errors": [f"bundle manifest invalid JSON: {type(exc).__name__}"], "warnings": []}
    if not isinstance(bm, dict):
        return {"ok": False, "errors": ["bundle manifest not an object"], "warnings": []}
    req = BUNDLE_KEYS
    if set(bm.keys()) < req or not set(bm.keys()).issubset(req | ALLOWED_BUNDLE_OPTIONAL):
        errors.append(f"bundle manifest key set invalid: missing={sorted(req - set(bm.keys()))} extra={sorted(set(bm.keys()) - req - ALLOWED_BUNDLE_OPTIONAL)}")
    if bm.get("schema_version") != SCHEMA_VERSION:
        errors.append("bundle schema_version must be 2")
    if bm.get("bundle_kind") != BUNDLE_KIND:
        errors.append("bundle_kind invalid")
    baseline = bm.get("baseline") or {}
    if set(baseline.keys()) != {"spec_commit", "spec_tree_digest", "clean_tree"}:
        errors.append("bundle baseline keys invalid")
    if baseline.get("clean_tree") is not True:
        errors.append("bundle baseline clean_tree must be true")
    if not isinstance(bm.get("toolchain_digest"), str) or not HEX64_RE.match(bm.get("toolchain_digest") or ""):
        errors.append("bundle toolchain_digest invalid")
    if not isinstance(bm.get("inputs_digest"), str) or not HEX64_RE.match(bm.get("inputs_digest") or ""):
        errors.append("bundle inputs_digest invalid")
    if not isinstance(bm.get("inputs"), dict) or not bm.get("inputs"):
        errors.append("bundle inputs missing")
    if bm.get("normalization") != NORMALIZATION:
        errors.append("bundle normalization invalid")
    if not isinstance(bm.get("replay_command"), str) or "verify_all.py" not in (bm.get("replay_command") or ""):
        errors.append("bundle replay_command invalid")

    # ---- submodule, toolchain and inputs recomputation ----
    ss = hermetic.check_spec_source(root)
    if not ss["ok"]:
        errors.extend(ss["errors"])
    tc = hermetic.check_toolchain(root)
    if not tc.get("ok"):
        errors.append(f"current toolchain check failed: {tc.get('errors')}")
    if bm.get("toolchain_digest") != tc.get("toolchain_digest"):
        errors.append("bundle toolchain_digest does not match current verified toolchain")
    current_inputs = hermetic.input_files(root)
    if bm.get("inputs") != current_inputs:
        # report which inputs differ without leaking host paths
        missing = sorted(set(current_inputs) - set(bm.get("inputs") or {}))[:5]
        extra = sorted(set(bm.get("inputs") or {}) - set(current_inputs))[:5]
        changed = sorted(k for k in set(current_inputs) & set(bm.get("inputs") or {}) if current_inputs[k] != bm["inputs"][k])[:5]
        errors.append(f"bundle inputs do not match current source tree: missing={missing} extra={extra} changed={changed}")
    if hermetic.digest_obj(bm.get("inputs") or {}) != bm.get("inputs_digest"):
        errors.append("bundle inputs_digest does not match inputs map")

    if verify_against_tree:
        gi = hermetic.git_info(root)
        if not gi.get("ok"):
            errors.append(f"source tree git check failed: {gi.get('error')}")
        if not gi.get("clean"):
            errors.append("source tree is dirty; evidence is not reproducible")
        if gi.get("commit") != baseline.get("spec_commit"):
            errors.append(f"source HEAD {gi.get('commit')} != baseline spec_commit {baseline.get('spec_commit')}")
        actual_tree = hermetic.spec_tree_digest(root, gi)
        if actual_tree != baseline.get("spec_tree_digest"):
            errors.append("baseline spec_tree_digest does not match current clean tree")

    # ---- check manifests ----
    check_entries = bm.get("checks")
    if not isinstance(check_entries, list) or not check_entries:
        errors.append("bundle checks list missing/empty")
        check_entries = []
    checks_dir = bundle / "checks"
    referenced = set()
    manifests = {}
    manifest_hashes = {}
    for entry in check_entries:
        if not isinstance(entry, dict) or set(entry.keys()) != {"check_or_property_id", "manifest", "sha256"}:
            errors.append(f"bundle check entry schema invalid: {entry}")
            continue
        cid = entry.get("check_or_property_id")
        rel = entry.get("manifest") or ""
        if rel.startswith("/") or ".." in Path(rel).parts:
            errors.append(f"check {cid}: manifest path invalid")
            continue
        p = bundle / rel
        if not p.is_file():
            errors.append(f"check {cid}: manifest file missing: {rel}")
            continue
        referenced.add(rel)
        h = digest_bytes(p)
        if h != entry.get("sha256"):
            errors.append(f"check {cid}: manifest file hash mismatch")
        manifest_hashes[cid] = h
        try:
            m = load_json(p)
        except Exception:
            errors.append(f"check {cid}: manifest invalid JSON")
            continue
        manifests[cid] = m
        _validate_manifest_schema(m, cid, errors)
        if m.get("baseline") != baseline:
            errors.append(f"check {cid}: baseline does not match bundle baseline (stale manifest)")
        if m.get("toolchain_digest") != bm.get("toolchain_digest"):
            errors.append(f"check {cid}: toolchain_digest mismatch with bundle")
        if m.get("inputs") != bm.get("inputs"):
            errors.append(f"check {cid}: inputs mismatch with bundle")
        if m.get("inputs") is not None and hermetic.digest_obj(m.get("inputs") or {}) != bm.get("inputs_digest"):
            errors.append(f"check {cid}: inputs_digest mismatch")
        # recompute run_id
        try:
            expected_run = compute_run_id(m.get("baseline") or {}, bm.get("inputs_digest") or "",
                                          bm.get("toolchain_digest") or "", m.get("command") or {},
                                          (m.get("result") or {}).get("expected_outcome") or "",
                                          m.get("bounds") or {}, cid)
            if m.get("run_id") != expected_run:
                errors.append(f"check {cid}: run_id does not recompute (manifest/bounds/source tampered)")
        except Exception as exc:
            errors.append(f"check {cid}: run_id recomputation failed: {type(exc).__name__}")
        # artifacts
        arts = m.get("artifacts") or {}
        for aname, art in arts.items():
            if not isinstance(art, dict) or set(art.keys()) != {"path", "sha256"}:
                errors.append(f"check {cid}: artifact {aname} schema invalid")
                continue
            ar = art.get("path") or ""
            if ar.startswith("/") or ".." in Path(ar).parts:
                errors.append(f"check {cid}: artifact {aname} path invalid")
                continue
            ap = bundle / ar
            if not ap.is_file():
                errors.append(f"check {cid}: artifact {aname} missing: {ar}")
                continue
            if digest_bytes(ap) != art.get("sha256"):
                errors.append(f"check {cid}: artifact {aname} hash mismatch")
        # per-artifact content (sorted digest logs and raw-order diagnostic logs)
        for aname in ("stdout", "stderr", "raw_stdout", "raw_stderr"):
            art = arts.get(aname) or {}
            ap = bundle / (art.get("path") or "")
            if ap.is_file():
                _scan_hashed_text_for_host_leaks(ap, art.get("path"), errors)
        _validate_result_artifact(bundle, m, cid, errors, root=root)

    # present-but-unused / missing manifests
    if checks_dir.is_dir():
        actual_files = {str(p.relative_to(bundle)).replace("\\", "/") for p in checks_dir.rglob("*") if p.is_file()}
        extra = sorted(actual_files - referenced)
        if extra:
            errors.append(f"unused/present-but-unreferenced check manifests: {extra[:5]}")
    else:
        if manifests:
            errors.append("checks directory missing")

    # required ids / expected outcomes
    req_ids = bm.get("required_check_ids")
    if not isinstance(req_ids, list) or not req_ids:
        errors.append("bundle required_check_ids missing")
    else:
        missing = sorted(set(req_ids) - set(manifests))
        if missing:
            errors.append(f"required checks missing from bundle: {missing[:10]}")
    if require_expected_ids:
        exp_ids = expected_required_check_ids(root)
        if sorted(set(req_ids or [])) != exp_ids:
            errors.append(f"bundle required_check_ids stale relative to registries: missing={sorted(set(exp_ids)-set(req_ids or []))[:5]} extra={sorted(set(req_ids or [])-set(exp_ids))[:5]}")
        if set(manifests) != set(exp_ids):
            errors.append(f"bundle check manifests != required catalogue: missing={sorted(set(exp_ids)-set(manifests))[:5]} extra={sorted(set(manifests)-set(exp_ids))[:5]}")
        for cid, m in manifests.items():
            exp = expected_outcome_for_check(root, cid)
            if (m.get("result") or {}).get("expected_outcome") != exp:
                errors.append(f"check {cid}: expected_outcome {(m.get('result') or {}).get('expected_outcome')} != catalogue {exp}")

    # ---- report validation ----
    rep_meta = bm.get("report") or {}
    if set(rep_meta.keys()) != {"json", "markdown", "normalized_report_digest"}:
        errors.append("bundle report metadata schema invalid")
    else:
        rj = rep_meta.get("json") or {}
        rm = rep_meta.get("markdown") or {}
        rjp = bundle / (rj.get("path") or "")
        rmp = bundle / (rm.get("path") or "")
        if not rjp.is_file() or not rmp.is_file():
            errors.append("bundle report.json/report.md missing")
        else:
            if digest_bytes(rjp) != rj.get("sha256"):
                errors.append("report.json hash mismatch")
            if digest_bytes(rmp) != rm.get("sha256"):
                errors.append("report.md hash mismatch")
            _scan_hashed_text_for_host_leaks(rjp, rj.get("path"), errors)
            _scan_hashed_text_for_host_leaks(rmp, rm.get("path"), errors)
            try:
                rep = load_json(rjp)
            except Exception:
                rep = None
                errors.append("report.json invalid JSON")
            if isinstance(rep, dict):
                rd = hermetic.digest_obj(rep)
                if rd != rep_meta.get("normalized_report_digest"):
                    errors.append("report normalized digest mismatch")
                if rep.get("schema_version") != 2:
                    errors.append("report schema_version != 2")
                if rep.get("baseline") != baseline:
                    errors.append("report baseline mismatch")
                if rep.get("toolchain_digest") != bm.get("toolchain_digest"):
                    errors.append("report toolchain_digest mismatch")
                if rep.get("inputs_digest") != bm.get("inputs_digest"):
                    errors.append("report inputs_digest mismatch")
                # report checks must match manifests
                rep_checks = {c.get("check_or_property_id"): c for c in (rep.get("checks") or []) if isinstance(c, dict)}
                if set(rep_checks) != set(manifests):
                    errors.append("report checks set does not match manifests")
                for cid, m in manifests.items():
                    rc = rep_checks.get(cid)
                    if not rc:
                        continue
                    if rc.get("outcome") != (m.get("result") or {}).get("outcome"):
                        errors.append(f"report outcome mismatch for {cid}")
                    if rc.get("expected_outcome") != (m.get("result") or {}).get("expected_outcome"):
                        errors.append(f"report expected_outcome mismatch for {cid}")
                summ = rep.get("summary") or {}
                if summ.get("total_checks") != len(manifests):
                    errors.append("report summary.total_checks mismatch")
                counts = {}
                for m in manifests.values():
                    o = (m.get("result") or {}).get("outcome")
                    counts[o] = counts.get(o, 0) + 1
                if summ.get("check_outcomes") != dict(sorted(counts.items())):
                    errors.append("report summary.check_outcomes mismatch")
                if summ.get("expected_outcome_mismatches"):
                    errors.append("report records expected outcome mismatches")
                mismatched = [cid for cid, m in manifests.items()
                              if (m.get("result") or {}).get("outcome") != (m.get("result") or {}).get("expected_outcome")]
                if mismatched:
                    errors.append(f"checks with outcome != expected_outcome: {mismatched[:5]}")
    # bundle run_id recompute
    if isinstance(rep_meta, dict) and rep_meta.get("normalized_report_digest"):
        try:
            exp_bundle_run = compute_bundle_run_id(baseline, bm.get("toolchain_digest") or "",
                                                   bm.get("inputs_digest") or "", check_entries,
                                                   rep_meta.get("normalized_report_digest") or "")
            if bm.get("run_id") != exp_bundle_run:
                errors.append("bundle run_id does not recompute")
        except Exception:
            errors.append("bundle run_id recomputation failed")

    # ---- artifacts/counterexamples file hygiene ----
    referenced_files = set(referenced)
    for m in manifests.values():
        for art in (m.get("artifacts") or {}).values():
            if isinstance(art, dict) and art.get("path"):
                referenced_files.add(art["path"])
    files_under_bundle = {str(p.relative_to(bundle)).replace("\\", "/") for p in bundle.rglob("*") if p.is_file()}
    allowed_top = {"manifest.json", "report.json", "report.md", "sidecar.json"}
    for f in sorted(files_under_bundle):
        if f in allowed_top or f in referenced_files:
            continue
        if f.startswith("counterexamples/"):
            # must be referenced by bundle counterexamples
            ce_refs = {e.get("path") for e in (bm.get("counterexamples") or []) if isinstance(e, dict)}
            if f not in ce_refs:
                errors.append(f"unreferenced counterexample file: {f}")
            continue
        if f.startswith("artifacts/"):
            # check that it's referenced; check artifact maps already include all
            if f not in referenced_files:
                errors.append(f"unreferenced artifact file: {f}")
            continue
        if f.startswith("checks/"):
            continue  # handled above
        errors.append(f"unexpected file in evidence bundle: {f}")

    # counterexamples referenced and hashes
    for e in bm.get("counterexamples") or []:
        if not isinstance(e, dict) or not e.get("path") or not e.get("sha256"):
            errors.append("bundle counterexample entry schema invalid")
            continue
        p = bundle / e["path"]
        if not p.is_file():
            errors.append(f"bundle counterexample missing: {e['path']}")
        elif digest_bytes(p) != e["sha256"]:
            errors.append(f"bundle counterexample hash mismatch: {e['path']}")
        else:
            _scan_hashed_text_for_host_leaks(p, e["path"], errors)
    # every check artifact counterexample must be listed in bundle counterexamples
    ce_paths = {e.get("path") for e in (bm.get("counterexamples") or []) if isinstance(e, dict)}
    for cid, m in manifests.items():
        art = (m.get("artifacts") or {}).get("counterexample")
        if art and art.get("path") not in ce_paths:
            errors.append(f"check {cid}: counterexample artifact not listed in bundle counterexamples")

    if replay and not errors:
        _replay_counterexamples(root, bundle, errors)

    return {
        "ok": not errors,
        "errors": errors,
        "warnings": warnings,
        "bundle_run_id": bm.get("run_id"),
        "report_digest": (bm.get("report") or {}).get("normalized_report_digest"),
        "required_check_ids": sorted(req_ids or []),
    }


def validate_evidence_bundle(root: Path, bundle: Path, *, reexecute: bool = True, timeout_s: int = 2400):
    root = Path(root)
    bundle = Path(bundle)
    res = validate_bundle_structure(root, bundle, verify_against_tree=True, require_expected_ids=True, replay=True)
    errors = list(res["errors"])
    fresh_summary = None
    if reexecute and not errors:
        # Recompute the report from structured manifests and compare before re-execution.
        sys.path.insert(0, str(root / "scripts"))
        import report as report_mod
        rep = report_mod.build_report(root, bundle)
        bm = load_json(bundle / "manifest.json")
        if hermetic.digest_obj(rep) != (bm.get("report") or {}).get("normalized_report_digest"):
            errors.append("recomputed report digest differs from bundle report (report not derived from manifests)")
        # Re-execute the full verification in a fresh temporary environment.
        baseline = bm.get("baseline") or {}
        argv = [hermetic._resolve_tool(next(t for t in hermetic.load_descriptor(root)["tools"] if t["name"] == "python3"),
                                       root, os.environ, hermetic.bundle_root(root, os.environ))[0],
                "scripts/verify_all.py", "--mode", "verify",
                "--baseline", str(baseline.get("spec_commit")), "--offline", "--json"]
        try:
            cp = subprocess.run([str(a) for a in argv], cwd=str(root), env=hermetic.subprocess_env(),
                                capture_output=True, text=True, timeout=timeout_s)
            fresh_out = (cp.stdout or "").strip()
            fresh_summary = json.loads(fresh_out[ fresh_out.find("{"): ]) if "{" in fresh_out else None
            if cp.returncode != 0 or not fresh_summary or not fresh_summary.get("ok"):
                errors.append(f"fresh re-execution failed (exit {cp.returncode})")
                if fresh_summary:
                    errors.extend(f"re-execution: {e}" for e in (fresh_summary.get("errors") or [])[:10])
            else:
                if fresh_summary.get("report_digest") != res.get("report_digest"):
                    errors.append("fresh re-execution report digest differs from bundle")
                if fresh_summary.get("bundle_manifest_digest") and bm and fresh_summary.get("bundle_manifest_digest") != hermetic.digest_obj(bm):
                    errors.append("fresh re-execution bundle manifest digest differs from bundle")
                # Compare per-check outcomes/results and manifest hashes
                fresh_checks = {c["check_or_property_id"]: c for c in fresh_summary.get("checks") or []}
                bm_checks = {e["check_or_property_id"]: e for e in bm.get("checks") or []}
                if set(fresh_checks) != set(bm_checks):
                    errors.append("fresh re-execution check set differs")
                for cid, ent in bm_checks.items():
                    fc = fresh_checks.get(cid)
                    if not fc:
                        continue
                    p = bundle / ent["manifest"]
                    m = load_json(p) if p.is_file() else {}
                    if fc.get("outcome") != (m.get("result") or {}).get("outcome"):
                        errors.append(f"fresh re-execution outcome differs for {cid}")
                    if fc.get("run_id") != m.get("run_id"):
                        errors.append(f"fresh re-execution run_id differs for {cid}")
                    if fc.get("result_sha256") != ((m.get("artifacts") or {}).get("result") or {}).get("sha256"):
                        errors.append(f"fresh re-execution result artifact hash differs for {cid}")
                    if fc.get("counterexample_sha256") != (((m.get("artifacts") or {}).get("counterexample") or {}).get("sha256")):
                        errors.append(f"fresh re-execution counterexample hash differs for {cid}")
        except subprocess.TimeoutExpired:
            errors.append("fresh re-execution timed out")
        except Exception as exc:
            errors.append(f"fresh re-execution error: {type(exc).__name__}: {exc}")
    return {
        "ok": not errors,
        "errors": errors,
        "warnings": res.get("warnings", []),
        "bundle_run_id": res.get("bundle_run_id"),
        "report_digest": res.get("report_digest"),
        "fresh_summary": fresh_summary,
        "reexecuted": bool(reexecute and not res["errors"]),
    }


# ---------------------------------------------------------------------------
# Tamper / negative self-tests
# ---------------------------------------------------------------------------

def _write_check(bundle: Path, root: Path, cid: str, baseline: dict, tc_digest: str,
                 inputs: dict, inputs_digest: str, *, outcome="passed", expected="passed",
                 exit_code=0, failure_reason=None, bounds=None, counterexample=None,
                 details=None, truncated=False, stdout_text="ok\n", stderr_text=""):
    cmd = {
        "argv": ["python3", "scripts/validate_bounds.py", "--json"],
        "cwd": ".",
        "env_digest": hermetic.normalized_env_digest(env=None, root=root),
        "timeout_ms": 60000,
    }
    bounds = bounds or {"constants": {"synthetic": True}, "max_depth": 1, "explored_states": {}}
    arts = {}
    adir = bundle / "artifacts" / safe_name(cid)
    adir.mkdir(parents=True, exist_ok=True)
    for name, content in (("stdout", stdout_text), ("stderr", stderr_text)):
        p = adir / (name + ".txt")
        p.write_text(hermetic.normalize_lines(content, root, sort_lines=True), encoding="utf-8")
        arts[name] = {"path": str(p.relative_to(bundle)), "sha256": digest_bytes(p)}
        rp_raw = adir / ("raw_" + name + ".txt")
        rp_raw.write_text(hermetic.normalize_text(content, root), encoding="utf-8")
        arts["raw_" + name] = {"path": str(rp_raw.relative_to(bundle)), "sha256": digest_bytes(rp_raw)}
    wrapper = {
        "schema_version": 2,
        "check_or_property_id": cid,
        "outcome": outcome,
        "expected_outcome": expected,
        "exit_code": exit_code,
        "failure_reason": failure_reason,
        "truncated": bool(truncated),
        "details": details or {"ok": outcome == "passed"},
        "replay_command": "scripts/verify_all.py --mode verify --baseline " + baseline["spec_commit"] + " --only " + cid + " --offline",
    }
    rp = adir / "result.json"
    dump_json(rp, wrapper)
    arts["result"] = {"path": str(rp.relative_to(bundle)), "sha256": digest_bytes(rp)}
    if counterexample:
        arts["counterexample"] = {"path": counterexample["path"], "sha256": counterexample["sha256"]}
    manifest = {
        "schema_version": 2,
        "run_id": compute_run_id(baseline, inputs_digest, tc_digest, cmd, expected, bounds, cid),
        "baseline": baseline,
        "check_or_property_id": cid,
        "command": cmd,
        "toolchain_digest": tc_digest,
        "inputs": inputs,
        "bounds": bounds,
        "result": {"outcome": outcome, "exit_code": exit_code, "expected_outcome": expected, "failure_reason": failure_reason},
        "artifacts": arts,
        "normalization": NORMALIZATION,
        "replay_command": "scripts/verify_all.py --mode verify --baseline " + baseline["spec_commit"] + " --only " + cid + " --offline",
    }
    mp = bundle / "checks" / (safe_name(cid) + ".json")
    dump_json(mp, manifest)
    return manifest, mp


def _build_synthetic_bundle(root: Path, dest: Path):
    if dest.exists():
        shutil.rmtree(dest)
    (dest / "checks").mkdir(parents=True)
    (dest / "artifacts").mkdir(parents=True)
    (dest / "counterexamples").mkdir(parents=True)
    baseline = {"spec_commit": "0" * 40, "spec_tree_digest": "a" * 64, "clean_tree": True}
    tc = hermetic.check_toolchain(root)
    tc_digest = tc["toolchain_digest"]
    inputs = hermetic.input_files(root)
    inputs_digest = hermetic.digest_obj(inputs)
    m1, p1 = _write_check(dest, root, "T-CHECK-1", baseline, tc_digest, inputs, inputs_digest)
    # counterexample trace from an existing negative control, replayed independently
    trace_path = root / "conformance" / "corpus" / "negative_controls" / "neg-summary-omission.json"
    trace = load_json(trace_path)
    ce_obj = {
        "schema_version": 2,
        "kind": "trace-regression",
        "property_id": "T-CHECK-2",
        "expected_classification": "adapter_contract_violation",
        "trace": trace,
        "replay_command": "python3 conformance/validate_trace.py --trace counterexamples/T-CHECK-2.json --model protocol/convergence.qnt",
    }
    ce_path = dest / "counterexamples" / "T-CHECK-2.json"
    dump_json(ce_path, ce_obj)
    ce_entry = {"path": "counterexamples/T-CHECK-2.json", "sha256": digest_bytes(ce_path),
                "kind": "trace-regression", "property_id": "T-CHECK-2",
                "expected_classification": "adapter_contract_violation"}
    m2, p2 = _write_check(dest, root, "T-CHECK-2", baseline, tc_digest, inputs, inputs_digest,
                          outcome="falsified", expected="falsified", exit_code=0,
                          counterexample={"path": ce_entry["path"], "sha256": ce_entry["sha256"]},
                          details={"ok": True, "finding": "synthetic"})
    check_entries = sorted([
        {"check_or_property_id": "T-CHECK-1", "manifest": "checks/T-CHECK-1.json", "sha256": digest_bytes(p1)},
        {"check_or_property_id": "T-CHECK-2", "manifest": "checks/T-CHECK-2.json", "sha256": digest_bytes(p2)},
    ], key=lambda x: x["check_or_property_id"])
    report = {
        "schema_version": 2,
        "generated_by": "scripts/report.py",
        "baseline": baseline,
        "toolchain_digest": tc_digest,
        "inputs_digest": inputs_digest,
        "summary": {"total_checks": 2, "check_outcomes": {"falsified": 1, "passed": 1},
                    "expected_outcome_mismatches": []},
        "checks": [
            {"check_or_property_id": "T-CHECK-1", "outcome": "passed", "expected_outcome": "passed"},
            {"check_or_property_id": "T-CHECK-2", "outcome": "falsified", "expected_outcome": "falsified"},
        ],
    }
    report_digest = hermetic.digest_obj(report)
    rjp = dest / "report.json"
    dump_json(rjp, report)
    rmp = dest / "report.md"
    rmp.write_text("# Synthetic tamper-test report\n", encoding="utf-8")
    bm = {
        "schema_version": 2,
        "bundle_kind": BUNDLE_KIND,
        "baseline": baseline,
        "toolchain_digest": tc_digest,
        "inputs_digest": inputs_digest,
        "inputs": inputs,
        "checks": check_entries,
        "required_check_ids": ["T-CHECK-1", "T-CHECK-2"],
        "report": {
            "json": {"path": "report.json", "sha256": digest_bytes(rjp)},
            "markdown": {"path": "report.md", "sha256": digest_bytes(rmp)},
            "normalized_report_digest": report_digest,
        },
        "counterexamples": [ce_entry],
        "normalization": NORMALIZATION,
        "replay_command": "scripts/verify_all.py --mode verify --baseline " + baseline["spec_commit"] + " --offline",
        "run_id": "",
    }
    bm["run_id"] = compute_bundle_run_id(baseline, tc_digest, inputs_digest, check_entries, report_digest)
    dump_json(dest / "manifest.json", bm)
    return dest


def _refresh_manifest_state(bundle: Path):
    """Recompute check manifest hashes and bundle run_id after a tamper variant
    updates artifacts/check manifests, so semantic checks (not just hashes) are tested."""
    bm = load_json(bundle / "manifest.json")
    for ent in bm["checks"]:
        p = bundle / ent["manifest"]
        if p.is_file():
            ent["sha256"] = digest_bytes(p)
    rjp = bundle / "report.json"
    rep_digest = bm["report"]["normalized_report_digest"]
    if rjp.is_file():
        try:
            rd = hermetic.digest_obj(load_json(rjp))
            if rd != rep_digest:
                rep_digest = rd
                bm["report"]["normalized_report_digest"] = rd
        except Exception:
            pass
    bm["run_id"] = compute_bundle_run_id(bm["baseline"], bm["toolchain_digest"], bm["inputs_digest"],
                                         bm["checks"], bm["report"]["normalized_report_digest"])
    dump_json(bundle / "manifest.json", bm)
    return bm


def _copy_bundle(src: Path, dst: Path):
    if dst.exists():
        shutil.rmtree(dst)
    shutil.copytree(src, dst)
    return dst


def run_tamper_tests(root: Path = ROOT):
    root = Path(root)
    tests = []
    errors = []

    def record(name, condition, detail=""):
        tests.append({"test": name, "ok": bool(condition), "detail": detail})
        if not condition:
            errors.append(f"{name}: {detail}")

    with tempfile.TemporaryDirectory(prefix="marmot-tamper-") as td:
        base = Path(td) / "base"
        _build_synthetic_bundle(root, base)
        okres = validate_bundle_structure(root, base, verify_against_tree=False, require_expected_ids=False, replay=True)
        record("synthetic bundle passes structural validation", okres["ok"], "; ".join(okres["errors"][:5]))

        def mutate(name, fn, *, refresh=False):
            d = _copy_bundle(base, Path(td) / ("m-" + safe_name(name)))
            fn(d)
            if refresh:
                _refresh_manifest_state(d)
            res = validate_bundle_structure(root, d, verify_against_tree=False, require_expected_ids=False, replay=True)
            record(name, not res["ok"], "unexpectedly accepted" if res["ok"] else "; ".join(res["errors"][:2]))

        # 1. altered evidence artifact
        def t_evidence(d):
            p = d / "artifacts" / "T-CHECK-1" / "stdout.txt"
            p.write_text("tampered evidence\n", encoding="utf-8")
        mutate("tampered evidence artifact rejected", t_evidence)

        def t_raw_log(d):
            p = d / "artifacts" / "T-CHECK-1" / "raw_stdout.txt"
            p.write_text("tampered raw diagnostic log\n", encoding="utf-8")
        mutate("tampered raw diagnostic log rejected", t_raw_log)

        def t_missing_raw_log(d):
            p = d / "checks" / "T-CHECK-1.json"
            m = load_json(p)
            del m["artifacts"]["raw_stderr"]
            dump_json(p, m)
        mutate("missing raw diagnostic log rejected", t_missing_raw_log)

        # 2. altered source/input hash
        def t_source(d):
            p = d / "checks" / "T-CHECK-1.json"
            m = load_json(p)
            first = sorted(m["inputs"])[0]
            m["inputs"][first] = "0" * 64
            dump_json(p, m)
        mutate("altered source hash rejected", t_source)

        # 3. altered bounds record
        def t_bounds(d):
            p = d / "checks" / "T-CHECK-1.json"
            m = load_json(p)
            m["bounds"]["max_depth"] = 999
            dump_json(p, m)
        mutate("altered bounds record rejected", t_bounds)

        # 4. altered result string (outcome mismatch)
        def t_result(d):
            p = d / "checks" / "T-CHECK-1.json"
            m = load_json(p)
            m["result"]["outcome"] = "falsified"
            dump_json(p, m)
        mutate("altered result string rejected", t_result)

        # 5. altered counterexample trace (hash mismatch)
        def t_ce_hash(d):
            p = d / "counterexamples" / "T-CHECK-2.json"
            obj = load_json(p)
            obj["trace"]["header"]["scenario_id"] = "tampered-scenario"
            dump_json(p, obj)
        mutate("altered counterexample trace hash rejected", t_ce_hash)

        # 5b. altered counterexample trace with hashes refreshed: replay must reject
        def t_ce_replay(d):
            p = d / "counterexamples" / "T-CHECK-2.json"
            obj = load_json(p)
            # replace with a conforming trace; metadata expects a contract violation
            sys.path.insert(0, str(root / "conformance" / "generators"))
            sys.path.insert(0, str(root / "conformance"))
            import scenarios
            sc = scenarios.boundary_cases()[0]["scenario"]
            good = scenarios.scenario_to_trace(sc, scenario_id="tamper-good", seed=0)
            obj["trace"] = good
            dump_json(p, obj)
            new_sha = digest_bytes(p)
            bm = load_json(d / "manifest.json")
            for e in bm["counterexamples"]:
                if e["path"] == "counterexamples/T-CHECK-2.json":
                    e["sha256"] = new_sha
            dump_json(d / "manifest.json", bm)
            cm = load_json(d / "checks" / "T-CHECK-2.json")
            cm["artifacts"]["counterexample"]["sha256"] = new_sha
            dump_json(d / "checks" / "T-CHECK-2.json", cm)
            _refresh_manifest_state(d)
        mutate("altered counterexample trace replay rejected", t_ce_replay, refresh=True)

        # 6. altered toolchain digest
        def t_toolchain(d):
            p = d / "manifest.json"
            bm = load_json(p)
            bm["toolchain_digest"] = "f" * 64
            dump_json(p, bm)
        mutate("altered toolchain digest rejected", t_toolchain)

        # 7. skipped check
        def t_skipped(d):
            p = d / "checks" / "T-CHECK-1.json"
            m = load_json(p)
            m["result"]["outcome"] = "skipped"
            dump_json(p, m)
            rp = d / "artifacts" / "T-CHECK-1" / "result.json"
            r = load_json(rp)
            r["outcome"] = "skipped"
            dump_json(rp, r)
            m["artifacts"]["result"]["sha256"] = digest_bytes(rp)
            dump_json(p, m)
        mutate("skipped check rejected", t_skipped, refresh=True)

        # 8. timeout/inconclusive
        def t_timeout(d):
            p = d / "checks" / "T-CHECK-1.json"
            m = load_json(p)
            m["result"]["outcome"] = "inconclusive"
            m["result"]["exit_code"] = None
            m["result"]["failure_reason"] = "timeout"
            dump_json(p, m)
        mutate("timeout/inconclusive check rejected", t_timeout)

        # 9. missing summary/result artifact
        def t_missing_result(d):
            (d / "artifacts" / "T-CHECK-1" / "result.json").unlink()
        mutate("missing result summary rejected", t_missing_result)

        # 10. self-attested pass contradicts failed result artifact
        def t_self_attest(d):
            rp = d / "artifacts" / "T-CHECK-1" / "result.json"
            r = load_json(rp)
            r["outcome"] = "failed"
            r["exit_code"] = 1
            dump_json(rp, r)
            cm = load_json(d / "checks" / "T-CHECK-1.json")
            cm["artifacts"]["result"]["sha256"] = digest_bytes(rp)
            dump_json(d / "checks" / "T-CHECK-1.json", cm)
        mutate("self-attested pass rejected", t_self_attest, refresh=True)

        # 11. truncated checker output
        def t_truncated(d):
            rp = d / "artifacts" / "T-CHECK-1" / "result.json"
            r = load_json(rp)
            r["truncated"] = True
            dump_json(rp, r)
            cm = load_json(d / "checks" / "T-CHECK-1.json")
            cm["artifacts"]["result"]["sha256"] = digest_bytes(rp)
            dump_json(d / "checks" / "T-CHECK-1.json", cm)
        mutate("truncated checker output rejected", t_truncated, refresh=True)

        # 12. present-but-unused manifest
        def t_unused(d):
            src = d / "checks" / "T-CHECK-1.json"
            (d / "checks" / "EXTRA.json").write_text(src.read_text(), encoding="utf-8")
        mutate("present-but-unused manifest rejected", t_unused)

        # 13. stale baseline
        def t_stale(d):
            p = d / "checks" / "T-CHECK-1.json"
            m = load_json(p)
            m["baseline"]["spec_commit"] = "1" * 40
            dump_json(p, m)
        mutate("stale baseline manifest rejected", t_stale)

        # 14. missing required check
        def t_missing_req(d):
            bm = load_json(d / "manifest.json")
            bm["required_check_ids"].append("T-MISSING")
            dump_json(d / "manifest.json", bm)
        mutate("missing required check rejected", t_missing_req)

        # 15. dirty tree baseline
        def t_dirty(d):
            bm = load_json(d / "manifest.json")
            bm["baseline"]["clean_tree"] = False
            dump_json(d / "manifest.json", bm)
        mutate("dirty tree baseline rejected", t_dirty)

        # 16. report digest mismatch
        def t_report(d):
            rp = d / "report.json"
            r = load_json(rp)
            r["summary"]["total_checks"] = 99
            dump_json(rp, r)
        mutate("tampered report rejected", t_report)

        # 16b. fully consistent rewrite of report + hashes/run_id must still fail
        # semantic cross-checks (independent re-execution is the defence for a
        # rewrite that is consistent all the way through source and evidence).
        def t_consistent_report(d):
            rp = d / "report.json"
            r = load_json(rp)
            r["summary"]["total_checks"] = 99
            dump_json(rp, r)
            bm = load_json(d / "manifest.json")
            bm["report"]["json"]["sha256"] = digest_bytes(rp)
            dump_json(d / "manifest.json", bm)
        mutate("consistent report rewrite rejected", t_consistent_report, refresh=True)

        # 17. deterministic report across different temp directories
        b1 = _copy_bundle(base, Path(td) / "det-a")
        b2 = _copy_bundle(base, Path(td) / "det-b")
        sys.path.insert(0, str(root / "scripts"))
        import report as report_mod
        r1 = report_mod.build_report(root, b1)
        r2 = report_mod.build_report(root, b2)
        record("normalized report invariant to temp directory", hermetic.digest_obj(r1) == hermetic.digest_obj(r2)
               and report_mod.render_markdown(r1) == report_mod.render_markdown(r2),
               "report digest differs across temp dirs")

        # 18. dirty worktree fails clean-tree check
        try:
            repo = Path(td) / "tiny-git"
            repo.mkdir()
            subprocess.run(["git", "init", "-q"], cwd=str(repo), check=True)
            subprocess.run(["git", "-c", "user.email=t@example.invalid", "-c", "user.name=t", "add", "."], cwd=str(repo), check=True)
            (repo / "a.txt").write_text("x\n", encoding="utf-8")
            subprocess.run(["git", "-c", "user.email=t@example.invalid", "-c", "user.name=t", "add", "a.txt"], cwd=str(repo), check=True)
            subprocess.run(["git", "-c", "user.email=t@example.invalid", "-c", "user.name=t", "commit", "-q", "-m", "init"], cwd=str(repo), check=True)
            sys.path.insert(0, str(root / "scripts"))
            import verify_all
            hard = subprocess.run(["git", "rev-parse", "HEAD"], cwd=str(repo), capture_output=True, text=True).stdout.strip()
            clean_res = verify_all.check_baseline(repo, hard)
            record("clean git tree baseline accepted", clean_res["ok"], json.dumps(clean_res)[:200])
            (repo / "a.txt").write_text("dirty\n", encoding="utf-8")
            dirty_res = verify_all.check_baseline(repo, hard)
            record("dirty worktree rejected", not dirty_res["ok"], "dirty tree accepted")
        except Exception as exc:
            record("git clean-tree test", False, f"{type(exc).__name__}: {exc}")

        # 19. missing tool fails closed
        try:
            temp_root = Path(td) / "missing-tool-root"
            (temp_root).mkdir(parents=True)
            shutil.copy2(root / "toolchain-descriptor.json", temp_root / "toolchain-descriptor.json")
            env = {"PATH": "/nonexistent-bin"}
            tc_missing = hermetic.check_toolchain(temp_root, env=env)
            record("missing tools fail toolchain check", not tc_missing["ok"] and bool(tc_missing["errors"]),
                   "missing tool reported ok")
            r = hermetic.run_tool_command("quint", ["--version"], cwd=temp_root, env=env, root=temp_root)
            record("missing tool command not passed", not r.get("ran") and bool(r.get("error")), "missing tool ran/passed")
        except Exception as exc:
            record("missing tool test", False, f"{type(exc).__name__}: {exc}")

        # 20. forced timeout and killed process fail closed
        try:
            import verify_all
            py = hermetic._resolve_tool(next(t for t in hermetic.load_descriptor(root)["tools"] if t["name"] == "python3"),
                                        root, os.environ, hermetic.bundle_root(root, os.environ))[0]
            to = subprocess.run([str(py), "-c", "import time; time.sleep(5)"], capture_output=True, text=True, timeout=None) if False else None
            # timeout via timeout param
            try:
                subprocess.run([str(py), "-c", "import time; time.sleep(5)"], capture_output=True, text=True, timeout=0.1)
                timed_out = False
            except subprocess.TimeoutExpired:
                timed_out = True
            timeout_out = verify_all.witness_outcome({"ran": True, "timed_out": True, "exit_code": None,
                                                      "stdout": "", "stderr": ""}, "passed")
            record("forced timeout maps to inconclusive and rejects pass", timed_out and timeout_out == "inconclusive",
                   f"timeout classifier returned {timeout_out}")
            killed = subprocess.run([str(py), "-c", "import os,signal; os.kill(os.getpid(), signal.SIGKILL)"],
                                    capture_output=True, text=True)
            kill_out = verify_all.witness_outcome({"ran": True, "timed_out": False, "exit_code": killed.returncode,
                                                   "stdout": "", "stderr": ""}, "passed")
            record("killed process fails closed", killed.returncode < 0 and kill_out not in ("passed", "falsified"),
                   f"killed process rc={killed.returncode} outcome={kill_out}")
            trunc_out = verify_all.witness_outcome({"ran": True, "timed_out": False, "exit_code": 0,
                                                    "stdout": "partial output without marker", "stderr": ""}, "passed")
            record("truncated checker output fails closed", trunc_out == "failed", f"truncated classifier returned {trunc_out}")
            json_out = verify_all.structured_check_outcome({"ran": True, "timed_out": False, "exit_code": 0,
                                                            "stdout": "{\"truncated\": true}", "stderr": ""})
            record("structured truncated output fails closed", json_out == "failed", f"got {json_out}")
            unsupported_out = verify_all.witness_outcome({"ran": False, "timed_out": False, "exit_code": None,
                                                          "stdout": "", "stderr": "tool missing: quint"}, "passed")
            record("missing checker maps to unsupported", unsupported_out == "unsupported", f"got {unsupported_out}")
        except Exception as exc:
            record("timeout/killed/truncated tests", False, f"{type(exc).__name__}: {exc}")

        # 21. altered offline toolchain manifest fails closed
        try:
            temp_root = Path(td) / "bad-manifest-root"
            (temp_root).mkdir(parents=True)
            shutil.copy2(root / "toolchain-descriptor.json", temp_root / "toolchain-descriptor.json")
            man = load_json(root / "toolchain-offline-manifest.json")
            for c in man["components"]:
                if c["name"] == "quint":
                    c["sha256"] = "0" * 64
            dump_json(temp_root / "toolchain-offline-manifest.json", man)
            env = dict(os.environ)
            if (root.parent / ".formal-tools").is_dir():
                env["MARMOT_FORMAL_TOOLS"] = str(root.parent / ".formal-tools")
            tc_bad = hermetic.check_toolchain(temp_root, env=env)
            record("altered offline manifest rejected", not tc_bad["ok"], "altered manifest accepted")
        except Exception as exc:
            record("altered offline manifest test", False, f"{type(exc).__name__}: {exc}")

        # 22. offline guard blocks network access in-process and poisoned proxies in subprocess env
        try:
            hermetic.install_offline_guard()
            blocked_dns = False
            blocked_conn = False
            try:
                import socket as _socket
                try:
                    _socket.getaddrinfo("example.com", 80)
                except OSError:
                    blocked_dns = True
                try:
                    _socket.create_connection(("127.0.0.1", 9), timeout=0.1)
                except OSError:
                    blocked_conn = True
            except Exception:
                pass
            senv = hermetic.subprocess_env()
            poisoned = (
                senv.get("MARMOT_OFFLINE") == "1"
                and senv.get("NO_NETWORK") == "1"
                and senv.get("http_proxy") == "http://127.0.0.1:9"
                and senv.get("https_proxy") == "http://127.0.0.1:9"
                and senv.get("HTTP_PROXY") == "http://127.0.0.1:9"
                and senv.get("HTTPS_PROXY") == "http://127.0.0.1:9"
            )
            record("offline guard blocks network access", blocked_dns and blocked_conn and poisoned,
                   f"dns_blocked={blocked_dns} conn_blocked={blocked_conn} env_poisoned={poisoned}")
            # Child Python processes inherit the sitecustomize socket guard.
            child_env = hermetic.subprocess_env({"MARMOT_OFFLINE": "1", "NO_NETWORK": "1"})
            py_res, _ = hermetic.resolve_tool_path("python3", root)
            child_code = ("import socket\n"
                          "try:\n"
                          "    socket.getaddrinfo('example.com', 80)\n"
                          "    print('CONNECTED')\n"
                          "except OSError as exc:\n"
                          "    print(type(exc).__name__)\n")
            cp = subprocess.run([str(py_res), "-c", child_code], capture_output=True, text=True,
                                env=child_env, timeout=30)
            child_blocked = cp.returncode == 0 and "OfflineError" in cp.stdout
            record("offline guard active in child Python process", child_blocked,
                   f"rc={cp.returncode} stdout={cp.stdout.strip()!r} stderr={cp.stderr[-200:]!r}")
        except Exception as exc:
            record("offline guard test", False, f"{type(exc).__name__}: {exc}")

        # 23. normalization invariance to hostname, username, timestamp, abs path, temp dir, log order
        try:
            import socket as _socket
            import getpass as _getpass
            host = _socket.gethostname()
            user = _getpass.getuser()
            other_root = Path("/tmp/another-workdir").resolve()
            a = (
                f"host {host} user {user} at 2025-01-02T03:04:05Z duration: 12ms\n"
                f"{root}/out.txt\n"
                "/Volumes/example/outside/file.txt\n"
                "line-b\nline-a\n"
            )
            b = (
                f"host {host} user {user} at 2030-12-31T23:59:59+02:00 elapsed: 900ms\n"
                f"{other_root}/out.txt\n"
                "/Users/example/outside/file.txt\n"
                "line-a\nline-b\n"
            )
            na = hermetic.normalize_lines(a, root=root, sort_lines=True)
            nb = hermetic.normalize_lines(b, root=other_root, sort_lines=True)
            # explicit host/user replacements are removed as well
            host_removed = host not in na or len(host) < 3
            user_removed = user not in na or len(user) < 3
            # normalized line order and metadata are identical across both variants
            ts_equal = "<TIMESTAMP>" in na and na.count("<TIMESTAMP>") == nb.count("<TIMESTAMP>")
            dur_equal = "<DURATION>" in na and na.count("<DURATION>") == nb.count("<DURATION>")
            abs_equal = "<ABS>" in na and nb.count("<ABS>") == na.count("<ABS>") and "<ROOT>" in na
            record("normalization invariant to host/time/path/line-order",
                   na == nb and host_removed and user_removed and ts_equal and dur_equal and abs_equal,
                   f"equal={na == nb} host_removed={host_removed} user_removed={user_removed} "
                   f"ts={ts_equal} dur={dur_equal} abs={abs_equal} na={na!r} nb={nb!r}")
        except Exception as exc:
            record("normalization invariance test", False, f"{type(exc).__name__}: {exc}")


        # 24. TLC/Apalache/liveness modelcheck details validation and tampering
        try:
            import copy as _copy
            mc_manifest = {"toolchain_digest": "b" * 64}
            tlc_details = {
                "schema_version": 2, "checker": "tlc", "ok": True, "outcome": "passed",
                "universal_claim": False, "bounded_evidence": True,
                "toolchain_digest": "b" * 64,
                "models": {"m": {
                    "outcome": "passed", "universal_claim": False, "bounded_evidence": True,
                    "explored_states": {"states_generated": 10, "distinct_states": 5,
                                        "depth": 2, "states_left_on_queue": 0},
                    "bounds": {"max_depth": 4, "max_states": 100},
                }},
            }
            apa_details = {
                "schema_version": 2, "checker": "apalache", "ok": True, "outcome": "passed",
                "universal_claim": False, "bounded_evidence": True,
                "toolchain_digest": "b" * 64,
                "models": {"m": {
                    "outcome": "passed", "universal_claim": False, "bounded_evidence": True,
                    "apalache_length": 3,
                    "explored_states": {"symbolic_bounded_length": 3, "max_symbolic_step": 3,
                                        "exact_state_count": None},
                    "bounds_reduction": {"original_apalache_length": 10, "reduced_apalache_length": 3,
                                         "reason": "budget", "soundness_note": "bounded only"},
                }},
            }
            liv_details = {
                "schema_version": 2, "checker": "liveness", "ok": True, "outcome": "passed",
                "universal_claim": False, "bounded_evidence": True,
                "toolchain_digest": "b" * 64,
                "models": {"m": {
                    "outcome": "passed", "universal_claim": False, "bounded_evidence": True,
                    "expected": "fair-satisfied-unfair-violated", "properties": ["P"],
                    "fairness": "weak fairness premise",
                    "fair": {"outcome": "passed", "explored_states": {"states_generated": 5, "distinct_states": 3}},
                    "unfair": {"outcome": "passed", "explored_states": {"states_generated": 5, "distinct_states": 3}},
                }},
            }
            ok_errs = []
            _validate_modelcheck_result("CHECK-TLC", tlc_details, mc_manifest, ok_errs)
            _validate_modelcheck_result("CHECK-APALACHE", apa_details, mc_manifest, ok_errs)
            _validate_modelcheck_result("CHECK-LIVENESS", liv_details, mc_manifest, ok_errs)
            bad_tlc = _copy.deepcopy(tlc_details)
            bad_tlc["models"]["m"]["explored_states"]["states_left_on_queue"] = 1
            bad_tlc["models"]["m"]["universal_claim"] = True
            bad_apa = _copy.deepcopy(apa_details)
            bad_apa["models"]["m"]["explored_states"]["exact_state_count"] = 5
            bad_apa["models"]["m"]["apalache_length"] = 4
            bad_liv = _copy.deepcopy(liv_details)
            bad_liv["models"]["m"]["unfair"]["outcome"] = "failed"
            bad_errs = []
            _validate_modelcheck_result("CHECK-TLC", bad_tlc, mc_manifest, bad_errs)
            _validate_modelcheck_result("CHECK-APALACHE", bad_apa, mc_manifest, bad_errs)
            _validate_modelcheck_result("CHECK-LIVENESS", bad_liv, mc_manifest, bad_errs)
            record("modelcheck exact-state/bounds tamper rejected", not ok_errs and len(bad_errs) >= 3,
                   f"valid_errors={ok_errs[:2]} bad_errors={len(bad_errs)}")
        except Exception as exc:
            record("modelcheck details validation test", False, f"{type(exc).__name__}: {exc}")

        # 25. Active paired fair/unfair TLC liveness evidence validation and tampering
        try:
            import copy as _copy
            import liveness_checks as _lv
            props_doc = yaml.safe_load((root / "spec" / "properties.yaml").read_text(encoding="utf-8")) or {}
            cfg = _lv._load_yaml(root / "tla" / "cfg" / "liveness.yaml")
            defaults = cfg.get("defaults") or {}
            props_by_id = {p["property_id"]: p for p in props_doc.get("properties") or []
                           if p.get("checker") == "tlc" and p.get("kind") == "liveness"}
            def _mk_run(cfg_rel, spec, fair):
                return {
                    "config": cfg_rel, "specification": spec,
                    "outcome": "passed" if fair else "expected_counterexample",
                    "error": None, "returncode": 0 if fair else 13,
                    "states_generated": 10, "distinct_states": 5, "queue_states": 0,
                    "complete_state_space": True, "no_error_found": bool(fair),
                    "temporal_violated": (not fair), "counterexample_reported": (not fair),
                    "invariant_violated": False, "wall_time": "elapsed: 0.100s",
                }
            cases = {}
            total = 0
            for cname, crec in (cfg.get("cases") or {}).items():
                pouts = []
                for entry in crec.get("properties") or []:
                    pid = entry["property_id"]
                    p = props_by_id[pid]
                    pouts.append({
                        "property_id": pid, "name": entry["name"],
                        "formal_predicate": p["formal_predicate"], "model": p["model"],
                        "property_module": p["property_module"], "config": p["config"],
                        "unfair_config": p["unfair_config"], "expected_outcome": "passed",
                        "outcome": "passed", "tool": "tlc", "version": "tla2tools 1.7.4",
                        "fair": _mk_run(p["config"], "FairSpec", True),
                        "unfair": _mk_run(p["unfair_config"], "UnfairSpec", False),
                    })
                    total += 1
                cases[cname] = {
                    "model": crec["model"], "generated_tla": crec["generated_tla"],
                    "wrapper": crec["wrapper"], "fair_config": crec["fair_config"],
                    "unfair_config": crec["unfair_config"],
                    "fairness_premise": crec["fairness_premise"],
                    "assumption": crec["assumption"], "invariant": crec.get("invariant"),
                    "constants": crec.get("constants") or {},
                    "timeout_ms": int(crec.get("timeout_ms") or defaults.get("timeout_ms") or 120000),
                    "heap_mb": int(crec.get("heap_mb") or defaults.get("heap_mb") or 2048),
                    "soundness_note": crec.get("soundness_note"),
                    "properties": pouts,
                }
            liv_details = {
                "schema_version": 1, "checker": _lv.CHECKER, "tool": "scripts/liveness_checks.py",
                "ok": True, "outcome": "passed", "partial": False, "offline": True,
                "universal_claim": False, "bounded_evidence": True,
                "config": "tla/cfg/liveness.yaml",
                "tools": {"tlc": {"version": "tla2tools 1.7.4", "command": "tlc2.TLC"},
                          "java": {"version": "openjdk version 21.0.12", "command": "java"}},
                "property_count": total,
                "summary": {"properties": total, "passed": total, "failed": 0,
                            "inconclusive": 0, "cases": len(cases)},
                "cases": cases, "errors": [],
            }
            ok_errs = []
            _validate_liveness_result(liv_details, {}, ok_errs, root)
            bad_fair = _copy.deepcopy(liv_details)
            first_case = next(iter(bad_fair["cases"]))
            bad_fair["cases"][first_case]["properties"][0]["fair"]["queue_states"] = 1
            bad_unfair = _copy.deepcopy(liv_details)
            bad_unfair["cases"][first_case]["properties"][0]["unfair"]["counterexample_reported"] = False
            bad_cover = _copy.deepcopy(liv_details)
            bad_cover["cases"][first_case]["properties"].pop()
            bad_summary = _copy.deepcopy(liv_details)
            bad_summary["summary"]["passed"] = total - 1
            bad_errs = []
            _validate_liveness_result(bad_fair, {}, bad_errs, root)
            _validate_liveness_result(bad_unfair, {}, bad_errs, root)
            _validate_liveness_result(bad_cover, {}, bad_errs, root)
            _validate_liveness_result(bad_summary, {}, bad_errs, root)
            # Single-property partial check must pass for exactly its property.
            pid0 = liv_details["cases"][first_case]["properties"][0]["property_id"]
            partial_details = _copy.deepcopy(liv_details)
            partial_details["partial"] = True
            partial_details["property_count"] = 1
            partial_details["cases"] = {first_case: _copy.deepcopy(liv_details["cases"][first_case])}
            partial_details["cases"][first_case]["properties"] = [
                _copy.deepcopy(liv_details["cases"][first_case]["properties"][0])]
            partial_details["summary"] = {"properties": 1, "passed": 1, "failed": 0,
                                         "inconclusive": 0, "cases": 1}
            part_errs = []
            _validate_liveness_property_result(pid0, partial_details, part_errs, root)
            bad_part = _copy.deepcopy(partial_details)
            bad_part["cases"][first_case]["properties"][0]["fair"]["outcome"] = "failed"
            _validate_liveness_property_result(pid0, bad_part, bad_errs, root)
            record("liveness fair/unfair/coverage tamper rejected",
                   not ok_errs and not part_errs and len(bad_errs) >= 5,
                   f"valid_errors={ok_errs[:2]} part_errors={part_errs[:2]} bad_errors={len(bad_errs)}")
        except Exception as exc:
            record("liveness details validation test", False, f"{type(exc).__name__}: {exc}")

    return {"schema_version": 2, "ok": not errors, "errors": errors, "tests": tests, "test_count": len(tests)}


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--bundle")
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--no-reexecute", action="store_true")
    args = ap.parse_args(argv)
    root = Path(args.root)
    hermetic.install_offline_guard()
    if args.self_test:
        res = run_tamper_tests(root)
    elif args.bundle:
        res = validate_evidence_bundle(root, Path(args.bundle), reexecute=not args.no_reexecute)
    else:
        ap.error("--bundle or --self-test required")
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({"ok": res.get("ok"), "errors": res.get("errors", [])[:20]}, sort_keys=True))
    return 0 if res.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
