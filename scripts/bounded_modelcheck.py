#!/usr/bin/env python3
"""Bounded exhaustive model checking of Quint properties.

Expected-pass properties are checked with `quint verify --backend apalache` on
the Quint sources up to the sparse per-model step bound declared in
tla/cfg/modelcheck.yaml.  Registered expected-falsified properties are checked
by TLC on the generated TLA+ using focused wrappers under tla/properties/ and
configs under tla/cfg/modelcheck/.

A timeout or out-of-memory result is reported as inconclusive (never a pass).
Read-only with respect to the source tree: every check runs in an isolated
temporary copy of protocol/ and properties/ with its own managed Apalache
server port and working directory so concurrent runs cannot collide and no
generated files enter the checkout.  Per-property wall time is emitted as an
`elapsed: <seconds>s` duration string, which the evidence normalizer replaces
with a deterministic placeholder so fresh re-execution keeps stable hashes.
"""
from __future__ import annotations

import hashlib
import argparse
import concurrent.futures
import json
import os
import re
import shutil
import signal
import socket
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
import generate_tla  # noqa: E402

DEFAULT_CONFIG = "tla/cfg/modelcheck.yaml"
DEFAULT_MAX_STEPS = 2
CHECKER = "quint-verify-apalache-bounded"
APALACHE_TOOL = "quint verify --backend apalache"
TLC_TOOL = "tlc"
MODEL_KEYS = ("model", "property_module", "strategy", "max_steps", "timeout_ms",
              "heap_mb", "constants", "bound_rationale")
FINDING_KEYS = ("model", "tool", "wrapper", "config", "max_depth", "timeout_ms",
                "heap_mb", "bound_rationale")


def _load_yaml(path: Path):
    return yaml.safe_load(path.read_text(encoding="utf-8")) or {}


def _simulation_properties(root: Path):
    """Properties backed by a Quint protocol model and property module."""
    doc = _load_yaml(root / "spec" / "properties.yaml")
    out = []
    for p in doc.get("properties") or []:
        model = p.get("model") or ""
        mod = p.get("property_module") or ""
        if not (model.startswith("protocol/") and model.endswith(".qnt")):
            continue
        if not (mod.startswith("properties/") and mod.endswith(".qnt")):
            continue
        if not p.get("formal_predicate") or not p.get("witness_run"):
            continue
        out.append(p)
    return out


def _group_properties(props):
    groups = {}
    for p in props:
        mod = p["property_module"]
        g = groups.setdefault(mod, {"model": p["model"], "properties": []})
        g["properties"].append(p)
        if g["model"] != p["model"]:
            raise ValueError(f"property module {mod} mixes models")
    return groups


def _parse_tlc_cfg(path: Path):
    cfg = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.split("\\", 1)[0].strip()
        if not line or line.startswith("\\"):
            continue
        parts = line.split(None, 1)
        if parts:
            cfg[parts[0].upper()] = parts[1].strip() if len(parts) > 1 else ""
    return cfg


def validate_config(root: Path, cfg: dict, props) -> list[str]:
    errors = []
    if cfg.get("schema_version") != 1:
        errors.append("schema_version must be 1")
    if cfg.get("checker") != CHECKER:
        errors.append(f"checker must be {CHECKER}")
    if cfg.get("universal_claim") is not False or cfg.get("bounded_evidence") is not True:
        errors.append("modelcheck config must declare universal_claim false and bounded_evidence true")
    defaults = cfg.get("defaults")
    if not isinstance(defaults, dict) or set(defaults.keys()) != {"strategy", "max_steps", "timeout_ms", "heap_mb"}:
        errors.append("defaults must contain strategy/max_steps/timeout_ms/heap_mb")
    else:
        if defaults.get("strategy") not in ("batch", "per_property"):
            errors.append("defaults.strategy invalid")
        if defaults.get("max_steps") != DEFAULT_MAX_STEPS:
            errors.append(f"defaults.max_steps must be {DEFAULT_MAX_STEPS}")
        if not isinstance(defaults.get("timeout_ms"), int) or defaults["timeout_ms"] < 1000:
            errors.append("defaults.timeout_ms must be integer >= 1000")
        if not isinstance(defaults.get("heap_mb"), int) or defaults["heap_mb"] <= 0:
            errors.append("defaults.heap_mb must be a positive integer")
    models = cfg.get("models")
    if not isinstance(models, dict) or not models:
        errors.append("models must be a non-empty object")
        return errors
    groups = _group_properties(props)
    expected_models = {}
    for mod, g in groups.items():
        name = Path(g["model"]).stem
        expected_models[name] = (g["model"], mod)
    if set(models.keys()) != set(expected_models.keys()):
        errors.append(
            "model set mismatch: missing=%s extra=%s"
            % (sorted(set(expected_models) - set(models)), sorted(set(models) - set(expected_models)))
        )
    bounds_doc = _load_yaml(root / "tla" / "cfg" / "bounds.yaml")
    bounds_models = bounds_doc.get("models") or {}
    for name, rec in (models.items() if isinstance(models, dict) else []):
        if not isinstance(rec, dict):
            errors.append(f"model {name}: record must be object")
            continue
        if set(rec.keys()) != set(MODEL_KEYS):
            errors.append(f"model {name}: key set mismatch: "
                          f"missing={sorted(set(MODEL_KEYS) - set(rec))} extra={sorted(set(rec) - set(MODEL_KEYS))}")
            continue
        model_rel, mod_rel = expected_models.get(name, (None, None))
        if rec.get("model") != model_rel:
            errors.append(f"model {name}: model mismatch")
        if rec.get("property_module") != mod_rel:
            errors.append(f"model {name}: property_module mismatch")
        if rec.get("strategy") not in ("batch", "per_property"):
            errors.append(f"model {name}: strategy must be batch or per_property")
        ms = rec.get("max_steps")
        # No ceiling: depth is whatever the model can be checked to. The floor is
        # one step; a zero-step check explores only the initial state.
        if not isinstance(ms, int) or ms < 1:
            errors.append(f"model {name}: max_steps must be an integer >= 1")
        tm = rec.get("timeout_ms")
        if not isinstance(tm, int) or tm < 1000:
            errors.append(f"model {name}: timeout_ms must be integer >= 1000")
        if not isinstance(rec.get("heap_mb"), int) or rec["heap_mb"] <= 0:
            errors.append(f"model {name}: heap_mb must be a positive integer")
        if not isinstance(rec.get("constants"), dict):
            errors.append(f"model {name}: constants must be an object")
        if not isinstance(rec.get("bound_rationale"), str) or not rec["bound_rationale"].strip():
            errors.append(f"model {name}: missing bound_rationale")
        bm = bounds_models.get(name) or {}
        if rec.get("constants") != (bm.get("constants") or {}):
            errors.append(f"model {name}: constants disagree with tla/cfg/bounds.yaml")
        if rec.get("timeout_ms") != bm.get("timeout_ms"):
            errors.append(f"model {name}: timeout_ms disagrees with tla/cfg/bounds.yaml")

    findings = cfg.get("findings")
    if not isinstance(findings, dict) or not findings:
        errors.append("findings must be a non-empty object")
        return errors
    prop_by_id = {p["property_id"]: p for p in props}
    expected_falsified = sorted(pid for pid, p in prop_by_id.items()
                                if (p.get("expected_outcome") or "passed") == "falsified")
    if sorted(findings.keys()) != expected_falsified:
        errors.append("findings property set mismatch: missing=%s extra=%s"
                      % (sorted(set(expected_falsified) - set(findings)),
                         sorted(set(findings) - set(expected_falsified))))
    for pid, rec in (findings.items() if isinstance(findings, dict) else []):
        if not isinstance(rec, dict):
            errors.append(f"finding {pid}: record must be object")
            continue
        if set(rec.keys()) != set(FINDING_KEYS):
            errors.append(f"finding {pid}: key set mismatch")
            continue
        p = prop_by_id.get(pid)
        if p is None:
            errors.append(f"finding {pid}: unknown property")
            continue
        model_name = Path(p["model"]).stem
        if rec.get("model") != model_name:
            errors.append(f"finding {pid}: model must be {model_name}")
        if rec.get("tool") != "tlc":
            errors.append(f"finding {pid}: tool must be tlc")
        wrapper = rec.get("wrapper")
        config = rec.get("config")
        if not isinstance(wrapper, str) or not wrapper.startswith("tla/properties/") or not wrapper.endswith(".tla"):
            errors.append(f"finding {pid}: wrapper must be under tla/properties/*.tla")
        elif not (root / wrapper).is_file():
            errors.append(f"finding {pid}: wrapper missing: {wrapper}")
        if not isinstance(config, str) or not config.startswith("tla/cfg/") or not config.endswith(".cfg"):
            errors.append(f"finding {pid}: config must be under tla/cfg/*.cfg")
        elif not (root / config).is_file():
            errors.append(f"finding {pid}: config missing: {config}")
        md = rec.get("max_depth")
        if not isinstance(md, int) or md < 1 or md > 30:
            errors.append(f"finding {pid}: max_depth must be integer 1..30")
        if not isinstance(rec.get("timeout_ms"), int) or rec["timeout_ms"] < 1000:
            errors.append(f"finding {pid}: timeout_ms must be integer >= 1000")
        if not isinstance(rec.get("heap_mb"), int) or rec["heap_mb"] <= 0:
            errors.append(f"finding {pid}: heap_mb must be a positive integer")
        if not isinstance(rec.get("bound_rationale"), str) or not rec["bound_rationale"].strip():
            errors.append(f"finding {pid}: missing bound_rationale")
        if isinstance(wrapper, str) and wrapper.startswith("tla/properties/") and (root / wrapper).is_file():
            wtext = (root / wrapper).read_text(encoding="utf-8")
            stem = Path(wrapper).stem
            if not re.search(rf"^----\s+MODULE\s+{re.escape(stem)}\s+----", wtext, re.M):
                errors.append(f"finding {pid}: wrapper module name must be {stem}")
            if not re.search(r"^NoFinding\s*==", wtext, re.M):
                errors.append(f"finding {pid}: wrapper must define NoFinding")
        if isinstance(config, str) and config.startswith("tla/cfg/") and (root / config).is_file():
            cfg_map = _parse_tlc_cfg(root / config)
            for key in ("INIT", "NEXT", "INVARIANT"):
                if not cfg_map.get(key):
                    errors.append(f"finding {pid}: config missing {key}")
            if cfg_map.get("INVARIANT") != "NoFinding":
                errors.append(f"finding {pid}: config INVARIANT must be NoFinding")
            if cfg_map.get("CHECK_DEADLOCK") != "FALSE":
                errors.append(f"finding {pid}: config CHECK_DEADLOCK must be FALSE")
            tla_path = root / "tla" / "generated" / f"{model_name}.tla"
            tla_text = tla_path.read_text(encoding="utf-8") if tla_path.is_file() else ""
            wrapper_text = (root / wrapper).read_text(encoding="utf-8") if isinstance(wrapper, str) and (root / wrapper).is_file() else ""
            init_name = cfg_map.get("INIT")
            next_name = cfg_map.get("NEXT")
            if init_name and not re.search(rf"^{re.escape(init_name)}\s*==", tla_text, re.M):
                errors.append(f"finding {pid}: config INIT {init_name} not defined in {model_name}.tla")
            if next_name and not (re.search(rf"^{re.escape(next_name)}\s*==", tla_text, re.M)
                                  or re.search(rf"^{re.escape(next_name)}\s*==", wrapper_text, re.M)):
                errors.append(f"finding {pid}: config NEXT {next_name} not defined")
    return errors


def _tool_versions(root: Path, env):
    versions = {"quint": "unknown", "apalache": "unknown", "tlc": "unknown"}
    r = hermetic.run_tool_command("quint", ["--version"], cwd=root, env=env, timeout_ms=30000, root=root)
    if r.get("ran") and r.get("exit_code") == 0:
        lines = [x.strip() for x in (r.get("stdout") or "").splitlines() if x.strip()]
        if lines:
            versions["quint"] = lines[-1]
    r = hermetic.run_tool_command("apalache", ["version"], cwd=root, env=env, timeout_ms=60000, root=root)
    if r.get("ran") and r.get("exit_code") == 0:
        lines = [x.strip() for x in (r.get("stdout") or "").splitlines() if x.strip()]
        if lines:
            versions["apalache"] = lines[-1]
    desc = hermetic.load_descriptor(root)
    tlc_entry = next((t for t in desc.get("tools") or [] if t.get("name") == "tlc"), None)
    if tlc_entry:
        versions["tlc"] = "tla2tools " + str(tlc_entry.get("version_prefix") or "unknown")
    return versions


def _free_port():
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def _elapsed_wall(started: float) -> str:
    return f"elapsed: {max(0.0, time.monotonic() - started):.3f}s"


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
                try:
                    proc.kill()
                except Exception:
                    pass
            try:
                proc.wait(timeout=5)
            except Exception:
                pass


class ApalacheServer:
    def __init__(self, root: Path, heap_mb: int, workdir: Path):
        self.root = root
        self.heap_mb = heap_mb
        self.workdir = workdir
        self.proc = None
        self.port = None
        self.log_path = workdir / "apalache-server.log"

    def start(self, timeout_s: float = 90.0):
        resolved, _ = hermetic.resolve_tool_path("apalache", self.root, os.environ)
        if resolved is None:
            return {"ok": False, "timed_out": False, "error": "apalache missing"}
        self.port = _free_port()
        env = hermetic.subprocess_env(dict(os.environ), self.root)
        env["JVM_ARGS"] = f"-Xmx{self.heap_mb}m"
        try:
            self._log_handle = self.log_path.open("w", encoding="utf-8")
            self.proc = subprocess.Popen(
                [str(resolved), "server", f"--port={self.port}"],
                cwd=str(self.workdir), env=env, stdout=self._log_handle,
                stderr=subprocess.STDOUT, start_new_session=True,
            )
        except Exception as exc:
            self.stop()
            return {"ok": False, "timed_out": False, "error": type(exc).__name__}
        marker = f"The Apalache server is running on port {self.port}"
        deadline = time.monotonic() + timeout_s
        while time.monotonic() < deadline:
            if self.proc.poll() is not None:
                log = self._read_log()
                self.stop()
                return {"ok": False, "timed_out": False, "error": "server exited before ready",
                        "detail": (log or "").splitlines()[-1][:160] if log else ""}
            log = self._read_log()
            if marker in log:
                return {"ok": True, "port": self.port}
            time.sleep(0.2)
        self.stop()
        return {"ok": False, "timed_out": True, "error": "server_start_timeout"}

    def _read_log(self):
        try:
            return self.log_path.read_text(encoding="utf-8", errors="replace")
        except Exception:
            return ""

    def stop(self):
        _kill_group(self.proc)
        try:
            self._log_handle.close()
        except Exception:
            pass


def _prepare_quint_workspace(root: Path, tmp: Path):
    for sub in ("protocol", "properties"):
        dst = tmp / sub
        dst.mkdir(parents=True, exist_ok=True)
        for f in (root / sub).glob("*.qnt"):
            shutil.copy2(f, dst / f.name)
    return generate_tla.prepare_quint_home(root, tmp)


def _classify_verify(text: str, rc):
    low = (text or "").lower()
    if "ran out of heap memory" in low or "java heap space" in low or "outofmemoryerror" in low:
        return "inconclusive", "out_of_memory"
    if "invariant violated" in low or "counterexample" in low:
        return "violated", "counterexample"
    if rc == 0 and "[ok] no violation found" in low:
        return "passed", "no_violation"
    if "configurationfailure" in low or "configuration failure" in low:
        return "failed", "configuration_error"
    if "error:" in low or "exception" in low or rc not in (0, None):
        return "failed", "tool_error"
    return "inconclusive", "unrecognized_output"


def _run_quint_verify(root: Path, workdir: Path, qhome: Path, property_module: str,
                      predicates: list[str], init: str | None, step: str | None,
                      max_steps: int, timeout_s: float, port: int):
    resolved, _ = hermetic.resolve_tool_path("quint", root, os.environ)
    if resolved is None:
        return {"ran": False, "timed_out": False, "exit_code": None, "stdout": "",
                "stderr": "", "elapsed": "elapsed: 0.000s", "error": "quint missing"}
    argv = [str(resolved), "verify", property_module, "--invariants", *predicates,
            "--max-steps", str(max_steps), "--backend", "apalache", "--verbosity", "1",
            "--server-endpoint", f"localhost:{port}"]
    if init and init != "init":
        argv += ["--init", init]
    if step and step != "step":
        argv += ["--step", step]
    env = hermetic.subprocess_env(dict(os.environ), root)
    env["QUINT_HOME"] = str(qhome)
    started = time.monotonic()
    try:
        proc = subprocess.Popen(argv, cwd=str(workdir), env=env, stdout=subprocess.PIPE,
                                stderr=subprocess.PIPE, text=True, start_new_session=True)
    except Exception as exc:
        return {"ran": False, "timed_out": False, "exit_code": None, "stdout": "",
                "stderr": "", "elapsed": _elapsed_wall(started), "error": type(exc).__name__}
    try:
        out, err = proc.communicate(timeout=timeout_s)
        return {"ran": True, "timed_out": False, "exit_code": proc.returncode,
                "stdout": out or "", "stderr": err or "", "elapsed": _elapsed_wall(started)}
    except subprocess.TimeoutExpired:
        _kill_group(proc, grace=2.0)
        try:
            out, err = proc.communicate(timeout=5)
        except Exception:
            out, err = "", ""
        return {"ran": True, "timed_out": True, "exit_code": None,
                "stdout": out or "", "stderr": err or "", "elapsed": _elapsed_wall(started)}


def _apalache_record(p, versions, outcome, result, elapsed, max_steps, constants, init, step, batch_size):
    return {
        "property_id": p["property_id"],
        "expected_outcome": p.get("expected_outcome") or "passed",
        "outcome": outcome,
        "result": result,
        "tool": APALACHE_TOOL,
        "version": f"quint {versions.get('quint')} / apalache {versions.get('apalache')}",
        "model": p["model"],
        "property_module": p["property_module"],
        "formal_predicate": p["formal_predicate"],
        "bound": {
            "max_steps": max_steps,
            "constants": constants,
            "init": init or "init",
            "step": step or "step",
            "batch_size": batch_size,
            "strategy": CHECKER,
        },
        "wall_time": elapsed,
    }


def _nv_predicates(p: dict) -> list[str]:
    out = []
    one = p.get("nonvacuity_predicate")
    if isinstance(one, str) and one.strip():
        out.append(one.strip())
    for extra in p.get("nonvacuity_predicates") or []:
        if isinstance(extra, str) and extra.strip() and extra.strip() not in out:
            out.append(extra.strip())
    return out


def _log_digest(r: dict) -> str:
    text = (r.get("stdout") or "") + "\n" + (r.get("stderr") or "")
    return hashlib.sha256(text.encode("utf-8", "replace")).hexdigest()


def _check_nonvacuity(root: Path, tmp: Path, qhome: Path, model_rec: dict, p: dict,
                      init, step, max_steps: int, timeout_s: float, port: int) -> dict:
    """Ask Apalache whether each non-vacuity predicate is reachable within the
    same bound. 'not(NV)' is checked as an invariant: a counterexample means the
    property's interesting case occurs within max_steps. No counterexample means
    the bounded pass says nothing about that case. Decision-table properties are
    skipped: they are not assurance evidence either way."""
    if p.get("evidence_qualifier") == "decision-table":
        return {}
    out = {}
    for nv in _nv_predicates(p):
        r = _run_quint_verify(root, tmp, qhome, model_rec["property_module"],
                              [f"not({nv})"], init, step, max_steps, timeout_s, port)
        if r.get("timed_out"):
            out[nv] = "inconclusive"
        elif not r.get("ran"):
            out[nv] = "failed"
        else:
            text = (r.get("stdout") or "") + "\n" + (r.get("stderr") or "")
            st, _ = _classify_verify(text, r.get("exit_code"))
            out[nv] = {"violated": "reached", "passed": "not_reached",
                       "inconclusive": "inconclusive"}.get(st, "failed")
    return out


def _apply_nonvacuity(rec: dict, p: dict, nv: dict, errors: list, name: str):
    """Attach reachability results and fail closed on anything but a truthful
    record: unqualified properties need every predicate reached; a property
    qualified antecedent-unreached must really have an unreached predicate."""
    if p.get("evidence_qualifier") == "decision-table":
        return
    rec["nonvacuity"] = nv
    pid = p["property_id"]
    vals = list(nv.values())
    if not vals:
        rec["outcome"], rec["result"] = "failed", "no_nonvacuity_predicate"
        errors.append(f"{name}/{pid}: no nonvacuity predicate")
    elif any(v in ("inconclusive", "failed") for v in vals):
        rec["outcome"], rec["result"] = "inconclusive", "nonvacuity_inconclusive"
        errors.append(f"{name}/{pid}: nonvacuity check inconclusive")
    elif p.get("evidence_qualifier") == "antecedent-unreached":
        if all(v == "reached" for v in vals):
            rec["outcome"], rec["result"] = "failed", "qualifier_stale_antecedent_reached"
            errors.append(f"{name}/{pid}: qualified antecedent-unreached but every predicate is reached")
    elif any(v != "reached" for v in vals):
        rec["outcome"], rec["result"] = "inconclusive", "nonvacuity_not_reached"
        errors.append(f"{name}/{pid}: nonvacuity predicate not reachable within max_steps")


def _check_apalache_unit(root: Path, name: str, model_rec: dict, batch_props: list[dict],
                         init: str | None, step: str | None, versions: dict):
    results = {}
    errors = []
    max_steps = int(model_rec["max_steps"])
    timeout_s = float(model_rec["timeout_ms"]) / 1000.0
    constants = model_rec.get("constants") or {}
    tmp = Path(tempfile.mkdtemp(prefix=f"marmot-modelcheck-{name}-"))
    server = None
    try:
        qhome = _prepare_quint_workspace(root, tmp)
        server_work = tmp / "server"
        server_work.mkdir(parents=True, exist_ok=True)
        server = ApalacheServer(root, int(model_rec["heap_mb"]), server_work)
        started = server.start()
        if started.get("ok"):
            port = started["port"]
            r = _run_quint_verify(root, tmp, qhome, model_rec["property_module"],
                                  [p["formal_predicate"] for p in batch_props],
                                  init, step, max_steps, timeout_s, port)
            if r.get("timed_out"):
                status, result = "inconclusive", "timeout"
            elif not r.get("ran"):
                status, result = "failed", r.get("error") or "tool_not_run"
            else:
                text = (r.get("stdout") or "") + "\n" + (r.get("stderr") or "")
                status, result = _classify_verify(text, r.get("exit_code"))
            if status == "passed":
                for p in batch_props:
                    rec = _apalache_record(
                        p, versions, "passed", "no_violation", r["elapsed"], max_steps,
                        constants, init, step, len(batch_props))
                    rec["log_sha256"] = _log_digest(r)
                    _apply_nonvacuity(rec, p, _check_nonvacuity(
                        root, tmp, qhome, model_rec, p, init, step, max_steps, timeout_s, port),
                        errors, name)
                    results[p["property_id"]] = rec
            elif status == "violated" and len(batch_props) > 1:
                for p in batch_props:
                    started_single = time.monotonic()
                    r1 = _run_quint_verify(root, tmp, qhome, model_rec["property_module"],
                                           [p["formal_predicate"]], init, step, max_steps,
                                           timeout_s, port)
                    if r1.get("timed_out"):
                        s1, res1 = "inconclusive", "timeout"
                    elif not r1.get("ran"):
                        s1, res1 = "failed", r1.get("error") or "tool_not_run"
                    else:
                        t1 = (r1.get("stdout") or "") + "\n" + (r1.get("stderr") or "")
                        s1, res1 = _classify_verify(t1, r1.get("exit_code"))
                    if s1 == "passed":
                        out1, res1o = "passed", "no_violation"
                    elif s1 == "violated":
                        out1, res1o = "falsified", "counterexample"
                    elif s1 == "inconclusive":
                        out1, res1o = "inconclusive", res1
                    else:
                        out1, res1o = "failed", res1
                    rec1 = _apalache_record(
                        p, versions, out1, res1o, r1["elapsed"], max_steps, constants,
                        init, step, 1)
                    rec1["log_sha256"] = _log_digest(r1)
                    if out1 == "passed":
                        _apply_nonvacuity(rec1, p, _check_nonvacuity(
                            root, tmp, qhome, model_rec, p, init, step, max_steps, timeout_s, port),
                            errors, name)
                    elif out1 != "passed":
                        errors.append(f"{name}/{p['property_id']}: {res1o}")
                    results[p["property_id"]] = rec1
            else:
                outcome = "falsified" if status == "violated" else (
                    "inconclusive" if status == "inconclusive" else "failed")
                for p in batch_props:
                    results[p["property_id"]] = _apalache_record(
                        p, versions, outcome, result, r["elapsed"], max_steps, constants,
                        init, step, len(batch_props))
                if outcome != "passed":
                    errors.append(f"{name}: {result}")
        else:
            outcome = "inconclusive" if started.get("timed_out") else "failed"
            result = started.get("error") or "server_start_failed"
            elapsed = "elapsed: 0.000s"
            for p in batch_props:
                results[p["property_id"]] = _apalache_record(
                    p, versions, outcome, result, elapsed, max_steps, constants, init, step,
                    len(batch_props))
            errors.append(f"{name}: {result}")
    except Exception as exc:
        for p in batch_props:
            if p["property_id"] not in results:
                results[p["property_id"]] = _apalache_record(
                    p, versions, "failed", "exception", "elapsed: 0.000s", max_steps,
                    constants, init, step, len(batch_props))
        errors.append(f"{name}: exception {type(exc).__name__}")
    finally:
        if server is not None:
            server.stop()
        shutil.rmtree(tmp, ignore_errors=True)
    return results, errors


def _prepare_tlc_workspace(root: Path, tmp: Path, model_name: str, wrapper_rel: str,
                           config_rel: str, init_name: str):
    support = root / "tla" / "support"
    for f in ("Apalache.tla", "Variants.tla"):
        shutil.copy2(support / f, tmp / f)
    tla_src = root / "tla" / "generated" / f"{model_name}.tla"
    text = tla_src.read_text(encoding="utf-8")
    text = text.replace(" := ", " = ")
    if init_name and init_name != "init":
        pattern = re.compile(r"(\n" + re.escape(init_name) + r"\s*==\n  )s'(\n\s*=)")
        text, count = pattern.subn(r"\1s\2", text, count=1)
        if count != 1:
            raise ValueError(f"could not convert primed init {init_name}")
    (tmp / f"{model_name}.tla").write_text(text, encoding="utf-8")
    wrapper_path = root / wrapper_rel
    shutil.copy2(wrapper_path, tmp / wrapper_path.name)
    shutil.copy2(root / config_rel, tmp / "finding.cfg")
    return wrapper_path.stem


def _run_tlc(root: Path, workdir: Path, wrapper_stem: str, max_depth: int,
             heap_mb: int, timeout_s: float):
    java_res, _ = hermetic.resolve_tool_path("java", root, os.environ)
    tlc_res, _ = hermetic.resolve_tool_path("tlc", root, os.environ)
    if java_res is None or tlc_res is None:
        return {"ran": False, "timed_out": False, "exit_code": None, "text": "",
                "elapsed": "elapsed: 0.000s", "error": "java or tlc missing"}
    argv = [str(java_res), "-XX:+UseParallelGC", f"-Xmx{heap_mb}m", "-cp", str(tlc_res),
            "tlc2.TLC", "-config", "finding.cfg", "-depth", str(max_depth),
            "-workers", "1", "-metadir", "meta", f"{wrapper_stem}.tla"]
    env = hermetic.subprocess_env(dict(os.environ), root)
    started = time.monotonic()
    try:
        proc = subprocess.Popen(argv, cwd=str(workdir), env=env, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, text=True, start_new_session=True)
    except Exception as exc:
        return {"ran": False, "timed_out": False, "exit_code": None, "text": "",
                "elapsed": _elapsed_wall(started), "error": type(exc).__name__}
    try:
        out, _ = proc.communicate(timeout=timeout_s)
        return {"ran": True, "timed_out": False, "exit_code": proc.returncode,
                "text": out or "", "elapsed": _elapsed_wall(started)}
    except subprocess.TimeoutExpired:
        _kill_group(proc, grace=2.0)
        try:
            out, _ = proc.communicate(timeout=5)
        except Exception:
            out = ""
        return {"ran": True, "timed_out": True, "exit_code": None,
                "text": out or "", "elapsed": _elapsed_wall(started)}


def _check_tlc_finding_unit(root: Path, name: str, model_rec: dict, p: dict, finding: dict,
                            versions: dict):
    pid = p["property_id"]
    max_depth = int(finding["max_depth"])
    timeout_s = float(finding["timeout_ms"]) / 1000.0
    constants = model_rec.get("constants") or {}
    cfg_map = _parse_tlc_cfg(root / finding["config"])
    init_name = cfg_map.get("INIT") or "init"
    next_name = cfg_map.get("NEXT") or "step"
    tmp = Path(tempfile.mkdtemp(prefix=f"marmot-tlc-finding-{name}-"))
    errors = []
    try:
        try:
            wrapper_stem = _prepare_tlc_workspace(root, tmp, name, finding["wrapper"],
                                                  finding["config"], init_name)
        except Exception as exc:
            rec = _tlc_record(p, versions, "failed", "prepare_error", "elapsed: 0.000s",
                              max_depth, constants, init_name, next_name, finding)
            errors.append(f"{name}/{pid}: prepare_error {type(exc).__name__}")
            return {pid: rec}, errors
        r = _run_tlc(root, tmp, wrapper_stem, max_depth, int(finding["heap_mb"]), timeout_s)
        text = r.get("text") or ""
        local_versions = dict(versions)
        if r.get("timed_out"):
            outcome, result = "inconclusive", "timeout"
        elif not r.get("ran"):
            outcome, result = "failed", r.get("error") or "tool_not_run"
        else:
            m = re.search(r"TLC2 Version\s+([0-9][0-9A-Za-z.\-]*)", text)
            base_tlc = str(versions.get("tlc") or "tla2tools unknown").split(" / ")[0]
            if m:
                local_versions["tlc"] = f"{base_tlc} / TLC2 Version {m.group(1)}"
            violated = bool(re.search(r"Error:\s+Invariant\s+\S+\s+is\s+violated", text))
            if violated:
                outcome, result = "falsified", "counterexample"
                states = [int(x) for x in re.findall(r"^State (\d+):", text, re.M)]
                observed_state = max(states) if states else None
                if observed_state is not None and observed_state > max_depth:
                    outcome, result = "failed", "trace_exceeds_declared_depth"
            elif r.get("exit_code") == 0:
                outcome, result = "passed", "no_violation"
                observed_state = None
            elif "Parse Error" in text or "TLC Error" in text:
                outcome, result = "failed", "configuration_error"
                observed_state = None
            else:
                outcome, result = "failed", "tool_error"
                observed_state = None
        if r.get("timed_out") or not r.get("ran"):
            observed_state = None
        rec = _tlc_record(p, local_versions, outcome, result, r["elapsed"], max_depth, constants,
                          init_name, next_name, finding, observed_state)
        if outcome != "falsified":
            errors.append(f"{name}/{pid}: {result}")
        return {pid: rec}, errors
    except Exception as exc:
        rec = _tlc_record(p, versions, "failed", "exception", "elapsed: 0.000s", max_depth,
                          constants, init_name, next_name, finding)
        errors.append(f"{name}/{pid}: exception {type(exc).__name__}")
        return {pid: rec}, errors
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def _tlc_record(p, versions, outcome, result, elapsed, max_depth, constants, init, step,
                finding, observed_state=None):
    bound = {
        "max_depth": max_depth,
        "constants": constants,
        "init": init,
        "step": step,
        "finding_wrapper": finding["wrapper"],
        "finding_config": finding["config"],
        "batch_size": 1,
        "strategy": "tlc-focused-finding",
    }
    if observed_state is not None:
        bound["observed_trace_state"] = observed_state
    return {
        "property_id": p["property_id"],
        "expected_outcome": p.get("expected_outcome") or "passed",
        "outcome": outcome,
        "result": result,
        "tool": TLC_TOOL,
        "version": str(versions.get("tlc") or "unknown"),
        "model": p["model"],
        "property_module": p["property_module"],
        "formal_predicate": p["formal_predicate"],
        "bound": bound,
        "wall_time": elapsed,
    }


def _build_units(cfg: dict, groups: dict, only_model: str | None = None, only_property: str | None = None):
    units = []
    for mod, group in sorted(groups.items()):
        name = Path(group["model"]).stem
        if only_model and name != only_model:
            continue
        rec = cfg["models"][name]
        expected_pass = []
        expected_fals = []
        for p in group["properties"]:
            if only_property and p["property_id"] != only_property:
                continue
            if (p.get("expected_outcome") or "passed") == "falsified":
                expected_fals.append(p)
            else:
                expected_pass.append(p)
        if rec["strategy"] == "per_property":
            for p in expected_pass:
                units.append({
                    "kind": "apalache", "name": name, "model_rec": rec, "props": [p],
                    "init": p.get("simulation_init") or "init",
                    "step": p.get("simulation_step") or "step",
                })
        else:
            batches = {}
            for p in expected_pass:
                key = (p.get("simulation_init") or "init", p.get("simulation_step") or "step")
                batches.setdefault(key, []).append(p)
            for (init, step), bprops in sorted(batches.items(), key=lambda kv: (str(kv[0][0]), str(kv[0][1]))):
                units.append({
                    "kind": "apalache", "name": name, "model_rec": rec, "props": bprops,
                    "init": init, "step": step,
                })
        for p in expected_fals:
            units.append({
                "kind": "tlc", "name": name, "model_rec": rec, "props": [p],
                "finding": cfg["findings"][p["property_id"]],
            })
    return units


def run(root: Path, config_rel: str, jobs: int = 1, only_model: str | None = None,
        only_property: str | None = None):
    root = Path(root)
    cfg_path = root / config_rel
    if not cfg_path.is_file():
        return {"ok": False, "outcome": "failed", "errors": [f"config missing: {config_rel}"],
                "checker": CHECKER, "schema_version": 1, "partial": False,
                "property_count": 0, "results": {}}
    cfg = _load_yaml(cfg_path)
    props = _simulation_properties(root)
    errors = validate_config(root, cfg, props)
    if errors:
        return {"ok": False, "outcome": "failed", "errors": errors,
                "checker": CHECKER, "schema_version": 1, "partial": False,
                "results": {}, "property_count": 0}

    env = hermetic.subprocess_env(dict(os.environ), root)
    versions = _tool_versions(root, env)
    groups = _group_properties(props)
    units = _build_units(cfg, groups, only_model=only_model, only_property=only_property)
    partial = bool(only_model or only_property)
    expected_ids = set()
    for u in units:
        for p in u["props"]:
            expected_ids.add(p["property_id"])

    results = {}
    all_errors = []

    def _do(unit):
        if unit["kind"] == "tlc":
            return _check_tlc_finding_unit(root, unit["name"], unit["model_rec"],
                                           unit["props"][0], unit["finding"], versions)
        return _check_apalache_unit(root, unit["name"], unit["model_rec"], unit["props"],
                                    unit["init"], unit["step"], versions)

    if jobs <= 1:
        for unit in units:
            res, errs = _do(unit)
            results.update(res)
            all_errors.extend(errs)
    else:
        with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as ex:
            for res, errs in ex.map(_do, units):
                results.update(res)
                all_errors.extend(errs)

    mismatches = []
    counts = {}
    for pid in sorted(expected_ids):
        r = results.get(pid)
        if r is None:
            mismatches.append(pid)
            all_errors.append(f"missing result for {pid}")
            continue
        if r["outcome"] != r["expected_outcome"]:
            mismatches.append(pid)
            all_errors.append(f"{pid}: expected {r['expected_outcome']}, got {r['outcome']}")
        counts[r["outcome"]] = counts.get(r["outcome"], 0) + 1
    all_errors = sorted(set(all_errors))
    ok = (not errors and not all_errors and not mismatches and bool(results)
          and len(results) == len(expected_ids) and not partial)
    model_summary = {}
    for name in sorted(cfg.get("models", {})):
        rec = cfg["models"][name]
        model_summary[name] = {k: rec.get(k) for k in MODEL_KEYS}
    tools = {
        "quint": {"version": versions.get("quint"), "command": APALACHE_TOOL},
        "apalache": {"version": versions.get("apalache"), "command": "apalache-mc server"},
        "tlc": {"version": versions.get("tlc"), "command": "tlc2.TLC"},
    }
    details = {
        "schema_version": 1,
        "checker": CHECKER,
        "ok": ok,
        "outcome": "passed" if ok else "failed",
        "partial": partial,
        "universal_claim": False,
        "bounded_evidence": True,
        "config": config_rel,
        "defaults": cfg.get("defaults"),
        "tools": tools,
        "models": model_summary,
        "property_count": len(results),
        "outcome_counts": counts,
        "expected_outcome_mismatches": mismatches,
        "errors": sorted(errors + all_errors),
        "results": results,
    }
    if not ok:
        details["failure_reason"] = (details["errors"][0] if details["errors"] else "modelcheck_failed")
    return details


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--config", default=DEFAULT_CONFIG)
    ap.add_argument("--jobs", type=int, default=1)
    ap.add_argument("--only-model", default=None, help="development only: partial check of one model")
    ap.add_argument("--only-property", default=None, help="development only: partial check of one property")
    args = ap.parse_args(argv)
    res = run(ROOT, args.config, args.jobs, only_model=args.only_model,
              only_property=args.only_property)
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(f"bounded modelcheck: {res.get('outcome')} ({res.get('property_count', 0)} properties)")
        for e in res.get("errors") or []:
            print("error:", e)
    return 0 if res.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
