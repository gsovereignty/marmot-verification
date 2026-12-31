#!/usr/bin/env python3
"""Paired fair/unfair TLC liveness checks on Quint-compiled TLA+ models.

For every property declared in tla/cfg/liveness.yaml this script runs TLC twice on
the committed generated TLA+ model extended by a thin wrapper under tla/properties/:

  * FairSpec: generated/declared initial condition, next-state relation with an
    explicit stutter disjunct, and explicit weak fairness on wrapper actions;
    the property must hold and TLC must report the complete state space with no
    error and an empty queue.
  * UnfairSpec: the same relation without fairness; TLC must report a temporal
    property violation with a counterexample. A passing unfair run is a failed
    non-vacuity control.

Timeouts, missing markers, tool errors and out-of-memory results are
inconclusive, never passes. Results per property record only parsed counts,
flags and normalized wall time, never raw TLC output (which contains clock
timestamps). Read-only with respect to the source tree: every TLC run happens
in an isolated temporary copy with its own meta directory.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import yaml

sys.dont_write_bytecode = True

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402

CHECKER = "tlc-paired-fair-unfair-liveness"
DEFAULT_CONFIG = "tla/cfg/liveness.yaml"
ALLOWED_DIRECTIVES = ("VIEW", "SPECIFICATION", "INVARIANT", "PROPERTY", "CHECK_DEADLOCK")
CASE_KEYS = {
    "model", "generated_tla", "wrapper", "fair_config", "unfair_config",
    "fairness_premise", "assumption", "invariant", "constants", "timeout_ms",
    "heap_mb", "soundness_note", "properties",
}
CASE_REQUIRED = {
    "model", "generated_tla", "wrapper", "fair_config", "unfair_config",
    "fairness_premise", "assumption", "constants", "soundness_note", "properties",
}


def _load_yaml(path: Path):
    return yaml.safe_load(path.read_text(encoding="utf-8")) or {}


def _read_text(root: Path, rel: str, file_texts=None):
    if file_texts is not None and rel in file_texts:
        return file_texts[rel]
    p = root / rel
    if not p.is_file():
        return None
    return p.read_text(encoding="utf-8")


def _props_list(props_doc):
    if isinstance(props_doc, dict):
        return props_doc.get("properties") or []
    return props_doc or []


def _definition_block(text: str, name: str):
    pat = re.compile(r"(?m)^" + re.escape(name) + r"\s*==[^\n]*\n(?:[ \t]+[^\n]*\n|\n)*")
    m = pat.search(text)
    return m.group(0) if m else None


def _definition_names(text: str):
    return set(re.findall(
        r"(?m)^([A-Za-z_][A-Za-z0-9_]*)\s*(?:\((?:[^()\n]|\([^()\n]*\))*\))?\s*==",
        text,
    ))


def _defines(text: str, name: str):
    return bool(re.search(
        r"(?m)^\s*" + re.escape(name) + r"\s*(?:==|\()",
        text,
    ))


def _parse_tlc_cfg_text(text: str):
    entries = []
    errors = []
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("\\") or line.startswith("--"):
            continue
        # Strip trailing TLC comments after a backslash-star or backslash.
        line = re.split(r"\s+\\\*", line, maxsplit=1)[0].strip()
        if not line:
            continue
        parts = line.split(None, 1)
        verb = parts[0].upper()
        value = parts[1].strip() if len(parts) > 1 else ""
        if verb not in ALLOWED_DIRECTIVES:
            errors.append(f"unexpected TLC config directive {verb!r}")
            continue
        entries.append((verb, value))
    out = {
        "entries": entries,
        "errors": errors,
        "specification": None,
        "invariant": None,
        "view": None,
        "check_deadlock": None,
        "properties": [],
    }
    singles = {"VIEW", "SPECIFICATION", "INVARIANT", "CHECK_DEADLOCK"}
    seen = set()
    for verb, value in entries:
        if verb in singles:
            if verb in seen:
                errors.append(f"duplicate {verb} directive")
            seen.add(verb)
            key = verb.lower()
            out[key] = value
        elif verb == "PROPERTY":
            if not value:
                errors.append("PROPERTY directive has no name")
            else:
                out["properties"].append(value)
    return out


def validate_config(root: Path, cfg: dict, props_doc, file_texts=None):
    """Validate tla/cfg/liveness.yaml, wrappers, paired configs and registry bindings.

    Returns a list of error dictionaries shaped like property_checks.py errors.
    """
    errors = []

    def add(code, message, ref=None):
        errors.append({"code": code, "message": message, "ref": ref})

    if not isinstance(cfg, dict) or not cfg:
        add("LIVENESS_CONFIG", "liveness config missing or not an object")
        return errors
    if cfg.get("schema_version") != 1:
        add("LIVENESS_CONFIG", f"schema_version must be 1, got {cfg.get('schema_version')!r}")
    if cfg.get("checker") != CHECKER:
        add("LIVENESS_CONFIG", f"checker must be {CHECKER}, got {cfg.get('checker')!r}")
    if cfg.get("universal_claim") is not False or cfg.get("bounded_evidence") is not True:
        add("LIVENESS_CONFIG", "liveness config must declare universal_claim false and bounded_evidence true")
    defaults = cfg.get("defaults")
    if not isinstance(defaults, dict) or set(defaults.keys()) != {"timeout_ms", "heap_mb"}:
        add("LIVENESS_CONFIG", "defaults must contain exactly timeout_ms and heap_mb")
    else:
        if not isinstance(defaults.get("timeout_ms"), int) or defaults["timeout_ms"] < 1000:
            add("LIVENESS_CONFIG", "defaults.timeout_ms must be an integer >= 1000")
        if not isinstance(defaults.get("heap_mb"), int) or defaults["heap_mb"] <= 0:
            add("LIVENESS_CONFIG", "defaults.heap_mb must be a positive integer")
    cases = cfg.get("cases")
    if not isinstance(cases, dict) or not cases:
        add("LIVENESS_CONFIG", "cases must be a non-empty mapping")
        return errors
    props = _props_list(props_doc)
    prop_by_id = {p.get("property_id"): p for p in props if isinstance(p, dict)}
    configured_pids = {}
    configured_names = {}
    for case_name, rec in cases.items():
        if not isinstance(rec, dict):
            add("LIVENESS_CONFIG", f"case {case_name}: record must be an object")
            continue
        unknown = set(rec.keys()) - CASE_KEYS
        missing = CASE_REQUIRED - set(rec.keys())
        if unknown:
            add("LIVENESS_CONFIG", f"case {case_name}: unknown keys {sorted(unknown)}")
        if missing:
            add("LIVENESS_CONFIG", f"case {case_name}: missing keys {sorted(missing)}")
            continue
        for key in ("model", "generated_tla", "wrapper", "fair_config", "unfair_config"):
            rel = rec.get(key)
            if not isinstance(rel, str) or not rel or _read_text(root, rel, file_texts) is None:
                add("DANGLING", f"case {case_name}: {key} missing: {rel}", case_name)
        if not isinstance(rec.get("fairness_premise"), str) or not rec["fairness_premise"].strip():
            add("LIVENESS_CONFIG", f"case {case_name}: fairness_premise missing", case_name)
        if not isinstance(rec.get("assumption"), str) or not rec["assumption"].strip():
            add("LIVENESS_CONFIG", f"case {case_name}: assumption missing", case_name)
        if "invariant" in rec and rec.get("invariant") is not None:
            if not isinstance(rec["invariant"], str) or not rec["invariant"].strip():
                add("LIVENESS_CONFIG", f"case {case_name}: invariant must be a non-empty string when present", case_name)
        if not isinstance(rec.get("constants"), dict):
            add("LIVENESS_CONFIG", f"case {case_name}: constants must be a mapping", case_name)
        if not isinstance(rec.get("soundness_note"), str) or not rec["soundness_note"].strip():
            add("LIVENESS_CONFIG", f"case {case_name}: soundness_note missing", case_name)
        for key, floor in (("timeout_ms", 1000), ("heap_mb", 1)):
            if key in rec and (not isinstance(rec[key], int) or rec[key] < floor):
                add("LIVENESS_CONFIG", f"case {case_name}: {key} must be integer >= {floor}", case_name)
        plist = rec.get("properties")
        if not isinstance(plist, list) or not plist:
            add("LIVENESS_CONFIG", f"case {case_name}: properties must be a non-empty list", case_name)
            continue
        model_rel = rec.get("model") or ""
        wrapper_rel = rec.get("wrapper") or ""
        gen_rel = rec.get("generated_tla") or ""
        model_text = _read_text(root, model_rel, file_texts) or ""
        wrapper_text = _read_text(root, wrapper_rel, file_texts) or ""
        gen_text = _read_text(root, gen_rel, file_texts) or ""
        if wrapper_rel and wrapper_text:
            stem = Path(wrapper_rel).stem
            if not re.search(r"(?m)^[-]+\s*MODULE\s+" + re.escape(stem) + r"\s+[-]+\s*$", wrapper_text):
                add("LIVENESS_CONFIG", f"case {case_name}: wrapper module header does not match {stem}", wrapper_rel)
            model_stem = Path(model_rel).stem
            extends = [ln.strip() for ln in wrapper_text.splitlines() if ln.strip().startswith("EXTENDS")]
            if not any(model_stem in ln.replace(",", " ").split() for ln in extends):
                add("LIVENESS_CONFIG", f"case {case_name}: wrapper must EXTENDS generated model {model_stem}", wrapper_rel)
            for req in ("vars", "Stutter", "StepOrStutter", "FairSpec", "UnfairSpec"):
                if not _definition_block(wrapper_text, req):
                    add("LIVENESS_CONFIG", f"case {case_name}: wrapper missing definition {req}", wrapper_rel)
            for shadow in ("q_init", "q_step", "init", "step"):
                if re.search(r"(?m)^" + re.escape(shadow) + r"\s*(?:==|\()", wrapper_text):
                    add("LIVENESS_CONFIG", f"case {case_name}: wrapper must not redefine model symbol {shadow}", wrapper_rel)
            overlap = _definition_names(wrapper_text) & _definition_names(gen_text)
            if overlap:
                add("LIVENESS_CONFIG", f"case {case_name}: wrapper redefines generated symbols {sorted(overlap)}", wrapper_rel)
            fair_block = _definition_block(wrapper_text, "FairSpec") or ""
            unfair_block = _definition_block(wrapper_text, "UnfairSpec") or ""
            if not re.search(r"\[\]\[\s*StepOrStutter\s*\]_vars", fair_block):
                add("LIVENESS_CONFIG", f"case {case_name}: FairSpec must use [][StepOrStutter]_vars", wrapper_rel)
            if not re.search(r"\[\]\[\s*StepOrStutter\s*\]_vars", unfair_block):
                add("LIVENESS_CONFIG", f"case {case_name}: UnfairSpec must use [][StepOrStutter]_vars", wrapper_rel)
            wf_actions = re.findall(r"WF_vars\(\s*([A-Za-z_][A-Za-z0-9_]*)\s*\)", fair_block)
            if not wf_actions:
                add("LIVENESS_CONFIG", f"case {case_name}: FairSpec must declare explicit WF_vars fairness", wrapper_rel)
            for act in wf_actions:
                if not (_defines(wrapper_text, act) or _defines(gen_text, act)):
                    add("LIVENESS_CONFIG", f"case {case_name}: fair action {act} is not defined", wrapper_rel)
            if "WF_" in unfair_block:
                add("LIVENESS_CONFIG", f"case {case_name}: UnfairSpec must not contain fairness", wrapper_rel)
            init_tokens = re.findall(r"^\s*/\\\s+([A-Za-z_][A-Za-z0-9_]*)", fair_block, re.M)
            init_tokens = [t for t in init_tokens if t != "WF_vars"]
            if not init_tokens:
                add("LIVENESS_CONFIG", f"case {case_name}: FairSpec lacks explicit initial condition", wrapper_rel)
            else:
                init_name = init_tokens[0]
                if not (_defines(wrapper_text, init_name) or _defines(gen_text, init_name)):
                    add("LIVENESS_CONFIG", f"case {case_name}: initial condition {init_name} is not defined", wrapper_rel)
                if not re.search(r"^\s*/\\\s+" + re.escape(init_name) + r"\s*$", unfair_block, re.M):
                    add("LIVENESS_CONFIG", f"case {case_name}: UnfairSpec must start from the same initial condition {init_name}", wrapper_rel)
            inv = rec.get("invariant")
            if inv and not (_defines(wrapper_text, inv) or _defines(gen_text, inv)):
                add("LIVENESS_CONFIG", f"case {case_name}: invariant {inv} is not defined", wrapper_rel)
            wrapper_has_view = bool(re.search(r"(?m)^View\s*==", wrapper_text))
        else:
            wrapper_has_view = False
        # Paired configs
        for label, cfg_rel, spec_name in (("fair", rec.get("fair_config"), "FairSpec"),
                                           ("unfair", rec.get("unfair_config"), "UnfairSpec")):
            cfg_text = _read_text(root, cfg_rel, file_texts) if cfg_rel else None
            if cfg_text is None:
                add("DANGLING", f"case {case_name}: {label}_config missing: {cfg_rel}", cfg_rel)
                continue
            parsed = _parse_tlc_cfg_text(cfg_text)
            for e in parsed["errors"]:
                add("LIVENESS_CONFIG", f"{cfg_rel}: {e}", cfg_rel)
            entries = parsed["entries"]
            if entries:
                first_verb, first_val = entries[0]
                if first_verb == "VIEW":
                    if not wrapper_has_view or first_val != "View":
                        add("LIVENESS_CONFIG", f"{cfg_rel}: VIEW View only allowed when wrapper defines View", cfg_rel)
                elif wrapper_has_view:
                    add("LIVENESS_CONFIG", f"{cfg_rel}: VIEW View must be the first directive", cfg_rel)
            elif wrapper_has_view:
                add("LIVENESS_CONFIG", f"{cfg_rel}: VIEW View must be the first directive", cfg_rel)
            if parsed["specification"] != spec_name:
                add("LIVENESS_CONFIG", f"{cfg_rel}: SPECIFICATION must be {spec_name}", cfg_rel)
            expected_props = [x.get("name") for x in plist if isinstance(x, dict)]
            if parsed["properties"] != expected_props:
                add("LIVENESS_CONFIG", f"{cfg_rel}: PROPERTY list {parsed['properties']} != {expected_props}", cfg_rel)
            if parsed["check_deadlock"] != "FALSE":
                add("LIVENESS_CONFIG", f"{cfg_rel}: CHECK_DEADLOCK must be FALSE", cfg_rel)
            expected_inv = rec.get("invariant")
            if expected_inv:
                if parsed["invariant"] != expected_inv:
                    add("LIVENESS_CONFIG", f"{cfg_rel}: INVARIANT must be {expected_inv}", cfg_rel)
            elif parsed["invariant"] is not None:
                add("LIVENESS_CONFIG", f"{cfg_rel}: unexpected INVARIANT {parsed['invariant']}", cfg_rel)
        # Property bindings in the registry
        for entry in plist:
            if not isinstance(entry, dict) or set(entry.keys()) != {"property_id", "name"}:
                add("LIVENESS_CONFIG", f"case {case_name}: property entry must have property_id and name", case_name)
                continue
            pid = entry.get("property_id")
            name = entry.get("name")
            if not isinstance(pid, str) or not isinstance(name, str) or not pid or not name:
                add("LIVENESS_CONFIG", f"case {case_name}: invalid property entry {entry!r}", case_name)
                continue
            if pid in configured_pids:
                add("LIVENESS_CONFIG", f"property {pid} listed in multiple cases", pid)
            configured_pids[pid] = case_name
            if name in configured_names:
                add("LIVENESS_CONFIG", f"property name {name} listed more than once", pid)
            configured_names[name] = pid
            body = _definition_block(wrapper_text, name) if wrapper_text else None
            if body is None:
                add("LIVENESS_CONFIG", f"case {case_name}: wrapper does not define property {name}", wrapper_rel)
            elif not re.search(r"(~>|<>|\[\])", body):
                add("LIVENESS_CONFIG", f"case {case_name}: property {name} lacks a temporal operator", wrapper_rel)
            p = prop_by_id.get(pid)
            if p is None:
                add("LIVENESS_PROPERTY", f"case {case_name}: property {pid} not found in registry", pid)
                continue
            checks = [
                (p.get("checker") == "tlc", f"checker must be tlc, got {p.get('checker')!r}"),
                (p.get("kind") == "liveness", f"kind must be liveness, got {p.get('kind')!r}"),
                ((p.get("quantifiers") or {}).get("scope") == "liveness",
                 f"quantifiers.scope must be liveness, got {(p.get('quantifiers') or {}).get('scope')!r}"),
                (p.get("model") == model_rel, f"model {p.get('model')!r} != case model {model_rel!r}"),
                (p.get("property_module") == wrapper_rel,
                 f"property_module {p.get('property_module')!r} != wrapper {wrapper_rel!r}"),
                (p.get("config") == rec.get("fair_config"),
                 f"config {p.get('config')!r} != fair_config {rec.get('fair_config')!r}"),
                (p.get("negative_control") == rec.get("unfair_config"),
                 f"negative_control {p.get('negative_control')!r} != unfair_config {rec.get('unfair_config')!r}"),
                (p.get("unfair_config") == rec.get("unfair_config"),
                 f"unfair_config {p.get('unfair_config')!r} != {rec.get('unfair_config')!r}"),
                (p.get("formal_predicate") == name,
                 f"formal_predicate {p.get('formal_predicate')!r} != {name!r}"),
                (p.get("liveness_observation") == name,
                 f"liveness_observation {p.get('liveness_observation')!r} != {name!r}"),
                (p.get("expected_outcome") == "passed",
                 f"expected_outcome must be passed, got {p.get('expected_outcome')!r}"),
                (p.get("fairness_premise") == rec.get("fairness_premise"),
                 "fairness_premise disagrees with liveness config"),
                (rec.get("assumption") in (p.get("assumptions") or []),
                 f"assumption {rec.get('assumption')} missing from property assumptions"),
                ((p.get("bounds_and_abstraction") or {}).get("constants") == rec.get("constants"),
                 "bounds constants disagree with liveness config"),
                (bool(p.get("expected_falsification")), "expected_falsification missing"),
                (bool((p.get("bounds_and_abstraction") or {}).get("soundness_note")),
                 "soundness_note missing"),
            ]
            for ok, msg in checks:
                if not ok:
                    add("LIVENESS_PROPERTY", f"property {pid}: {msg}", pid)
    # Registry coverage: every liveness-checked property must be declared exactly once.
    liveness_pids = {
        p.get("property_id") for p in props
        if isinstance(p, dict) and p.get("checker") == "tlc"
        and p.get("kind") == "liveness"
        and (p.get("quantifiers") or {}).get("scope") == "liveness"
    }
    missing = sorted(liveness_pids - set(configured_pids))
    extra = sorted(set(configured_pids) - liveness_pids)
    if missing:
        add("LIVENESS_PROPERTY", f"liveness properties missing from liveness config: {missing}")
    if extra:
        add("LIVENESS_PROPERTY", f"liveness config lists non-liveness properties: {extra}")
    return errors


def _kill_group(proc, grace: float = 5.0):
    if proc is None:
        return
    if proc.poll() is None:
        try:
            os.killpg(os.getpgid(proc.pid), signal.SIGTERM)
        except Exception:
            try:
                proc.terminate()
            except Exception:
                pass
        try:
            proc.wait(timeout=grace)
        except Exception:
            try:
                os.killpg(os.getpgid(proc.pid), signal.SIGKILL)
            except Exception:
                pass


def _elapsed_wall(started: float) -> str:
    return f"elapsed: {max(0.0, time.monotonic() - started):.3f}s"


def _tool_versions(root: Path, env):
    desc = hermetic.load_descriptor(root)
    tlc_entry = next((t for t in desc.get("tools") or [] if t.get("name") == "tlc"), None)
    prefix = str((tlc_entry or {}).get("version_prefix") or "unknown")
    tlc_version = "tla2tools " + prefix
    java_res, _ = hermetic.resolve_tool_path("java", root, os.environ)
    java_version = "unknown"
    if java_res is not None:
        try:
            cp = subprocess.run(
                [str(java_res), "-version"], capture_output=True, text=True,
                timeout=30, env=env,
            )
            lines = [x.strip() for x in ((cp.stdout or "") + "\n" + (cp.stderr or "")).splitlines() if x.strip()]
            if lines:
                java_version = lines[0]
        except Exception:
            pass
    return {
        "tlc": {"version": tlc_version, "command": "tlc2.TLC"},
        "java": {"version": java_version, "command": "java"},
    }


def _filter_cfg(cfg_text: str, property_name: str):
    out = []
    replaced = False
    for raw in cfg_text.splitlines():
        stripped = raw.strip()
        if stripped.upper().startswith("PROPERTY "):
            if not replaced:
                out.append("PROPERTY " + property_name)
                replaced = True
            continue
        out.append(raw)
    if not replaced:
        return None
    return "\n".join(out) + "\n"


def _parse_tlc_output(text: str):
    counts = None
    for m in re.finditer(r"(?m)^(\d+) states generated, (\d+) distinct states found, (\d+) states left on queue\.$", text):
        counts = (int(m.group(1)), int(m.group(2)), int(m.group(3)))
    complete = bool(re.search(
        r"Checking\s+(?:\d+\s+branches\s+of\s+)?temporal properties for the complete state space with\s+(\d+)\s+total distinct states",
        text,
    ))
    return {
        "counts": counts,
        "complete_state_space": complete,
        "no_error_found": "Model checking completed. No error has been found." in text,
        "temporal_violated": bool(re.search(r"Error:\s+Temporal properties were violated\.", text)),
        "counterexample_reported": bool(re.search(r"Error:\s+The following behavior constitutes a counter-example:", text)),
        "invariant_violated": bool(re.search(r"Error:\s+Invariant\s+\S+\s+is violated", text)),
    }


def _run_tlc_once(root: Path, case_name: str, rec: dict, prop_name: str, kind: str,
                  timeout_ms: int, heap_mb: int, env):
    cfg_rel = rec["fair_config"] if kind == "fair" else rec["unfair_config"]
    cfg_text = (root / cfg_rel).read_text(encoding="utf-8")
    filtered = _filter_cfg(cfg_text, prop_name)
    if filtered is None:
        return {"outcome": "failed", "error": "config_missing_property", "returncode": None,
                "states_generated": None, "distinct_states": None, "queue_states": None,
                "complete_state_space": False, "no_error_found": False,
                "temporal_violated": False, "counterexample_reported": False,
                "invariant_violated": False, "wall_time": "elapsed: 0.000s"}
    tmp = Path(tempfile.mkdtemp(prefix=f"marmot-liveness-{case_name}-{kind}-"))
    started = time.monotonic()
    base = {
        "config": cfg_rel,
        "specification": "FairSpec" if kind == "fair" else "UnfairSpec",
        "outcome": "failed",
        "error": None,
        "returncode": None,
        "states_generated": None,
        "distinct_states": None,
        "queue_states": None,
        "complete_state_space": False,
        "no_error_found": False,
        "temporal_violated": False,
        "counterexample_reported": False,
        "invariant_violated": False,
        "wall_time": "elapsed: 0.000s",
    }
    try:
        support = root / "tla" / "support"
        for f in ("Apalache.tla", "Variants.tla"):
            shutil.copy2(support / f, tmp / f)
        gen_source = root / rec["generated_tla"]
        gen_name = Path(rec["generated_tla"]).name
        shutil.copy2(gen_source, tmp / gen_name)
        wrapper_source = root / rec["wrapper"]
        wrapper_name = wrapper_source.name
        shutil.copy2(wrapper_source, tmp / wrapper_name)
        (tmp / "run.cfg").write_text(filtered, encoding="utf-8")
        java_res, _ = hermetic.resolve_tool_path("java", root, os.environ)
        tlc_res, _ = hermetic.resolve_tool_path("tlc", root, os.environ)
        if java_res is None or tlc_res is None:
            base.update({"outcome": "inconclusive", "error": "java_or_tlc_missing"})
            return base
        argv = [
            str(java_res), "-XX:+UseParallelGC", f"-Xmx{heap_mb}m", "-cp", str(tlc_res),
            "tlc2.TLC", "-workers", "1", "-metadir", "meta", "-config", "run.cfg", wrapper_name,
        ]
        proc = None
        try:
            proc = subprocess.Popen(
                argv, cwd=str(tmp), env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                text=True, start_new_session=True,
            )
            try:
                out, _ = proc.communicate(timeout=float(timeout_ms) / 1000.0)
                text = out or ""
                base["returncode"] = proc.returncode
                timed_out = False
            except subprocess.TimeoutExpired:
                _kill_group(proc, grace=2.0)
                try:
                    out, _ = proc.communicate(timeout=5)
                except Exception:
                    out = ""
                text = out or ""
                timed_out = True
        except Exception as exc:
            base.update({"outcome": "inconclusive", "error": f"launch_error_{type(exc).__name__}"})
            return base
        base["wall_time"] = _elapsed_wall(started)
        parsed = _parse_tlc_output(text)
        counts = parsed["counts"]
        if counts:
            base["states_generated"], base["distinct_states"], base["queue_states"] = counts
        base["complete_state_space"] = parsed["complete_state_space"]
        base["no_error_found"] = parsed["no_error_found"]
        base["temporal_violated"] = parsed["temporal_violated"]
        base["counterexample_reported"] = parsed["counterexample_reported"]
        base["invariant_violated"] = parsed["invariant_violated"]
        if timed_out:
            base.update({"outcome": "inconclusive", "error": "timeout"})
        elif kind == "fair":
            rc = base["returncode"]
            if (rc == 0 and parsed["no_error_found"] and parsed["complete_state_space"]
                    and counts is not None and counts[2] == 0
                    and not parsed["temporal_violated"] and not parsed["invariant_violated"]):
                base["outcome"] = "passed"
            elif rc == 0:
                base.update({"outcome": "inconclusive", "error": "missing_complete_or_no_error_marker"})
            elif parsed["temporal_violated"]:
                base.update({"outcome": "failed", "error": "fair_temporal_violation"})
            elif parsed["invariant_violated"]:
                base.update({"outcome": "failed", "error": "fair_invariant_violation"})
            else:
                base.update({"outcome": "failed", "error": "fair_tlc_error"})
        else:
            rc = base["returncode"]
            if (rc == 13 and parsed["temporal_violated"] and parsed["counterexample_reported"]
                    and not parsed["invariant_violated"] and counts is not None):
                base["outcome"] = "expected_counterexample"
            elif rc == 0 and parsed["no_error_found"]:
                base.update({"outcome": "failed", "error": "unfair_no_counterexample"})
            elif parsed["invariant_violated"]:
                base.update({"outcome": "failed", "error": "unfair_invariant_violation"})
            elif parsed["temporal_violated"] and not parsed["counterexample_reported"]:
                base.update({"outcome": "failed", "error": "missing_counterexample_marker"})
            else:
                base.update({"outcome": "failed", "error": "unfair_tlc_error"})
        return base
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def _run_property(root: Path, case_name: str, rec: dict, entry: dict, versions: dict, env):
    pid = entry["property_id"]
    name = entry["name"]
    timeout_ms = int(rec.get("timeout_ms") or 120000)
    heap_mb = int(rec.get("heap_mb") or 2048)
    fair = _run_tlc_once(root, case_name, rec, name, "fair", timeout_ms, heap_mb, env)
    unfair = _run_tlc_once(root, case_name, rec, name, "unfair", timeout_ms, heap_mb, env)
    if fair.get("outcome") == "passed" and unfair.get("outcome") == "expected_counterexample":
        outcome = "passed"
    elif fair.get("outcome") == "failed" or unfair.get("outcome") == "failed":
        outcome = "failed"
    else:
        outcome = "inconclusive"
    return {
        "property_id": pid,
        "name": name,
        "formal_predicate": name,
        "model": rec["model"],
        "property_module": rec["wrapper"],
        "config": rec["fair_config"],
        "unfair_config": rec["unfair_config"],
        "expected_outcome": "passed",
        "outcome": outcome,
        "tool": "tlc",
        "version": (versions.get("tlc") or {}).get("version"),
        "fair": fair,
        "unfair": unfair,
    }


def run_checks(root: Path, cfg: dict, props_doc, only_property: str | None = None,
               config_rel: str = DEFAULT_CONFIG):
    errors = validate_config(root, cfg, props_doc)
    env = hermetic.subprocess_env(dict(os.environ), root)
    versions = _tool_versions(root, env)
    if errors:
        return {
            "schema_version": 1,
            "checker": CHECKER,
            "tool": "scripts/liveness_checks.py",
            "ok": False,
            "outcome": "failed",
            "partial": bool(only_property),
            "offline": True,
            "universal_claim": False,
            "bounded_evidence": True,
            "config": config_rel,
            "tools": versions,
            "property_count": 0,
            "summary": {"properties": 0, "passed": 0, "failed": 0, "inconclusive": 0, "cases": 0},
            "cases": {},
            "errors": [f"{e.get('code')}: {e.get('message')}" for e in errors],
        }
    cases_out = {}
    selected = []
    cases = cfg.get("cases") or {}
    for case_name, rec in cases.items():
        for entry in rec.get("properties") or []:
            if only_property is None or entry.get("property_id") == only_property:
                selected.append((case_name, rec, entry))
    if only_property is not None and not selected:
        return {
            "schema_version": 1,
            "checker": CHECKER,
            "tool": "scripts/liveness_checks.py",
            "ok": False,
            "outcome": "failed",
            "partial": True,
            "offline": True,
            "universal_claim": False,
            "bounded_evidence": True,
            "config": config_rel,
            "tools": versions,
            "property_count": 0,
            "summary": {"properties": 0, "passed": 0, "failed": 0, "inconclusive": 0, "cases": 0},
            "cases": {},
            "errors": [f"property {only_property} is not declared in liveness config"],
        }
    for case_name, rec, entry in selected:
        rec_out = cases_out.setdefault(case_name, {
            "model": rec.get("model"),
            "generated_tla": rec.get("generated_tla"),
            "wrapper": rec.get("wrapper"),
            "fair_config": rec.get("fair_config"),
            "unfair_config": rec.get("unfair_config"),
            "fairness_premise": rec.get("fairness_premise"),
            "assumption": rec.get("assumption"),
            "invariant": rec.get("invariant"),
            "constants": rec.get("constants") or {},
            "timeout_ms": int(rec.get("timeout_ms") or (cfg.get("defaults") or {}).get("timeout_ms") or 120000),
            "heap_mb": int(rec.get("heap_mb") or (cfg.get("defaults") or {}).get("heap_mb") or 2048),
            "soundness_note": rec.get("soundness_note"),
            "properties": [],
        })
        p_out = _run_property(root, case_name, rec, entry, versions, env)
        rec_out["properties"].append(p_out)
    all_props = [p for c in cases_out.values() for p in c.get("properties") or []]
    counts = {"properties": len(all_props), "passed": 0, "failed": 0, "inconclusive": 0, "cases": len(cases_out)}
    for p in all_props:
        if p["outcome"] == "passed":
            counts["passed"] += 1
        elif p["outcome"] == "failed":
            counts["failed"] += 1
        else:
            counts["inconclusive"] += 1
    ok = bool(all_props) and counts["passed"] == len(all_props)
    if ok:
        outcome = "passed"
    elif counts["failed"]:
        outcome = "failed"
    elif counts["inconclusive"]:
        outcome = "inconclusive"
    else:
        outcome = "failed"
    out_errors = []
    for p in all_props:
        if p["outcome"] != "passed":
            out_errors.append(f"{p['property_id']}: {p['outcome']} "
                              f"(fair={p['fair'].get('outcome')}:{p['fair'].get('error')}, "
                              f"unfair={p['unfair'].get('outcome')}:{p['unfair'].get('error')})")
    return {
        "schema_version": 1,
        "checker": CHECKER,
        "tool": "scripts/liveness_checks.py",
        "ok": ok,
        "outcome": outcome,
        "partial": bool(only_property),
        "offline": True,
        "universal_claim": False,
        "bounded_evidence": True,
        "config": config_rel,
        "tools": versions,
        "property_count": len(all_props),
        "summary": counts,
        "cases": cases_out,
        "errors": out_errors,
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--property", default=None)
    ap.add_argument("--config", default=DEFAULT_CONFIG)
    ap.add_argument("--root", default=str(ROOT))
    args = ap.parse_args(argv)
    root = Path(args.root)
    if os.environ.get("MARMOT_OFFLINE") == "1":
        hermetic.install_offline_guard()
    cfg_path = Path(args.config)
    if not cfg_path.is_absolute():
        cfg_path = root / cfg_path
    if not cfg_path.is_file():
        res = {
            "schema_version": 1, "checker": CHECKER, "tool": "scripts/liveness_checks.py",
            "ok": False, "outcome": "failed", "partial": bool(args.property), "offline": True,
            "universal_claim": False, "bounded_evidence": True, "config": args.config,
            "tools": {}, "property_count": 0,
            "summary": {"properties": 0, "passed": 0, "failed": 0, "inconclusive": 0, "cases": 0},
            "cases": {}, "errors": [f"liveness config missing: {args.config}"],
        }
        print(json.dumps(res, indent=2, sort_keys=True) if args.json else res["errors"][0])
        return 1
    cfg = _load_yaml(cfg_path)
    props_doc = _load_yaml(root / "spec" / "properties.yaml")
    res = run_checks(root, cfg, props_doc, only_property=args.property, config_rel=args.config)
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({
            "ok": res["ok"], "outcome": res["outcome"], "partial": res["partial"],
            "summary": res["summary"], "errors": res["errors"][:20],
        }, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
