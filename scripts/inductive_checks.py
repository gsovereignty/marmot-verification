#!/usr/bin/env python3
"""Unbounded inductive-invariant checks of the Quint models (CHECK-INDUCTIVE).

For every active property with `checker: apalache-inductive` and
`quantifiers.scope: inductive`, the property module defines

  val IND_<P>       the inductive invariant: a type invariant, the property
                    predicate and auxiliary lemmas, all over the model state;
  action INDGEN_<P> assigns every type-correct state that satisfies IND_<P>
                    (integers range over all of Int; identifier sets range over
                    the model's own finite domains);
  run IndWitness_<P> a trace of the model from `init` whose last state satisfies
                    IND_<P> and the property's non-vacuity predicate.

Apalache (through `quint verify`) then checks, on the unmodified model:

  init         init => IND                      (--init init, 0 steps)
  step         IND /\\ step => IND'              (--init INDGEN, 1 step)
  implication  IND => formal_predicate           (--init INDGEN, 0 steps)

and, against vacuity, that init has a state and INDGEN has a state (invariant
`false` must be violated) and that IndWitness_<P> passes (`quint test`). The
property's negative-control mutant (spec/mutant-targets.yaml patches) must make
one of the three phases fail.

The three phases are those of `quint verify --inductive-invariant`; that flag
cannot be used directly because its first phase evaluates the invariant as a
state predicate, and a type invariant that assigns unbounded integers cannot be
evaluated by Apalache (it would have to expand Int). INDGEN separates the state
generator from IND: Apalache evaluates the unprimed state in an initializer after
its assignment, so `all { s' = st, IND }` generates exactly the states where IND
holds.

Scope: the result is unbounded in trace length and in every integer field, at
the model's fixed constants and finite identifier domains, and at any generator
caps a property records in bounds_and_abstraction. A timeout is inconclusive,
never a pass. Read-only with respect to the source tree: each property runs in a
temporary copy of protocol/ and properties/ with its own managed Apalache server
(scripts/bounded_modelcheck.py helpers).
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import os
import shutil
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
import bounded_modelcheck as bm  # noqa: E402
import evidence_classes as ec  # noqa: E402
import hermetic  # noqa: E402

CHECK_ID = "CHECK-INDUCTIVE"
CHECKER = ec.INDUCTIVE_CHECKER
TOOL = ec.INDUCTIVE_TOOL
DEFAULT_TIMEOUT_S = 3600.0
DEFAULT_HEAP_MB = 6144
MAX_JOBS = 2
CORE_PHASES = ("init", "step", "implication")


def _load_yaml(path: Path):
    return yaml.safe_load(path.read_text(encoding="utf-8")) or {}


def inductive_properties(root: Path = ROOT) -> list[dict]:
    doc = _load_yaml(Path(root) / "spec" / "properties.yaml")
    return [p for p in doc.get("properties") or []
            if isinstance(p, dict) and p.get("checker") == CHECKER]


def names(p: dict) -> dict:
    ind = p.get("inductive_invariant") or ""
    stem = ind[len("IND_"):] if ind.startswith("IND_") else ind
    return {"ind": ind, "gen": "INDGEN_" + stem, "witness": "IndWitness_" + stem,
            "formal": p.get("formal_predicate") or ""}


def phase_plan(p: dict) -> list[dict]:
    """Each entry: name, quint verify arguments, and the result that counts as success."""
    n = names(p)
    return [
        {"name": "init", "init": "init", "step": None, "inv": n["ind"], "max_steps": 0,
         "want": "no_violation"},
        {"name": "step", "init": n["gen"], "step": "step", "inv": n["ind"], "max_steps": 1,
         "want": "no_violation"},
        {"name": "implication", "init": n["gen"], "step": None, "inv": n["formal"], "max_steps": 0,
         "want": "no_violation"},
        {"name": "init_satisfiable", "init": "init", "step": None, "inv": "false", "max_steps": 0,
         "want": "violation"},
        {"name": "generator_nonempty", "init": n["gen"], "step": None, "inv": "false", "max_steps": 0,
         "want": "violation"},
    ]


def classify(text: str, rc, timed_out: bool, ran: bool) -> str:
    if not ran:
        return "failed"
    if timed_out:
        return "inconclusive"
    st, _ = bm._classify_verify(text, rc)
    return {"passed": "no_violation", "violated": "violation"}.get(st, st)


def apply_patches(text: str, patches: list) -> tuple[str, bool]:
    """Apply search/replace patches; (new_text, all_applied)."""
    ok = bool(patches)
    for pt in patches or []:
        s, r = (pt or {}).get("search"), (pt or {}).get("replace")
        if not isinstance(s, str) or not isinstance(r, str) or s not in text:
            ok = False
            continue
        text = text.replace(s, r, 1)
    return text, ok


def evaluate(row: dict) -> tuple[str, str]:
    """Overall (outcome, result) from phase, non-vacuity and mutant results."""
    phases = row.get("phases") or {}
    nv = row.get("nonvacuity") or {}
    mut = row.get("mutant") or {}
    res = [(phases.get(ph) or {}).get("result") for ph in CORE_PHASES]
    if any(r == "violation" for r in res):
        bad = next(ph for ph in CORE_PHASES if (phases.get(ph) or {}).get("result") == "violation")
        return "failed", f"{bad}_counterexample"
    if any(r in (None, "inconclusive") for r in res):
        return "inconclusive", "phase_inconclusive"
    if any(r != "no_violation" for r in res):
        return "failed", "tool_error"
    for key in ("init_satisfiable", "generator_nonempty", "reachable_witness"):
        if nv.get(key) is not True:
            return ("inconclusive" if nv.get(key) is None else "failed"), f"vacuous_{key}"
    if mut.get("killed") is not True:
        return ("inconclusive" if mut.get("killed") is None else "failed"), "mutant_not_killed"
    return "passed", "inductive_proved"


def _sha(text: str) -> str:
    return hashlib.sha256((text or "").encode("utf-8", "replace")).hexdigest()


def _prepare(root: Path, tmp: Path, mutant_patches=None, model_rel=None):
    qhome = bm._prepare_quint_workspace(root, tmp)
    applied = None
    if mutant_patches is not None and model_rel:
        mp = tmp / model_rel
        text, applied = apply_patches(mp.read_text(encoding="utf-8"), mutant_patches)
        mp.write_text(text, encoding="utf-8")
    return qhome, applied


def _verify(root, tmp, qhome, module, ph, timeout_s, port):
    resolved, _ = hermetic.resolve_tool_path("quint", root, os.environ)
    if resolved is None:
        return {"result": "failed", "elapsed": "elapsed: 0.000s", "log_sha256": _sha(""), "error": "quint missing"}
    argv = [str(resolved), "verify", module, "--backend", "apalache", "--verbosity", "1",
            "--server-endpoint", f"localhost:{port}", "--init", ph["init"],
            "--invariants", ph["inv"], "--max-steps", str(ph["max_steps"])]
    if ph.get("step"):
        argv += ["--step", ph["step"]]
    env = hermetic.subprocess_env(dict(os.environ), root)
    env["QUINT_HOME"] = str(qhome)
    started = time.monotonic()
    try:
        proc = subprocess.Popen(argv, cwd=str(tmp), env=env, stdout=subprocess.PIPE,
                                stderr=subprocess.PIPE, text=True, start_new_session=True)
    except Exception as exc:
        return {"result": "failed", "elapsed": bm._elapsed_wall(started), "log_sha256": _sha(""),
                "error": type(exc).__name__}
    timed_out = False
    try:
        out, err = proc.communicate(timeout=timeout_s)
    except subprocess.TimeoutExpired:
        timed_out = True
        bm._kill_group(proc, grace=2.0)
        try:
            out, err = proc.communicate(timeout=5)
        except Exception:
            out, err = "", ""
    text = (out or "") + "\n" + (err or "")
    rec = {"result": classify(text, proc.returncode, timed_out, True),
           "elapsed": bm._elapsed_wall(started), "log_sha256": _sha(text)}
    if rec["result"] not in ("no_violation", "violation"):
        rec["log_tail"] = [ln for ln in text.splitlines() if ln.strip()][-6:]
    return rec


def _witness(root, tmp, module, witness):
    resolved, _ = hermetic.resolve_tool_path("quint", root, os.environ)
    if resolved is None:
        return {"result": "failed", "error": "quint missing"}
    env = hermetic.subprocess_env(dict(os.environ), root)
    started = time.monotonic()
    try:
        r = subprocess.run([str(resolved), "test", module, "--match", "^" + witness + "$",
                            "--seed", "1", "--backend", "typescript"],
                           cwd=str(tmp), env=env, capture_output=True, text=True, timeout=1800)
        text = (r.stdout or "") + "\n" + (r.stderr or "")
        ok = r.returncode == 0 and f"ok {witness} passed" in text
        return {"result": "passed" if ok else "failed", "elapsed": bm._elapsed_wall(started),
                "log_sha256": _sha(text)}
    except subprocess.TimeoutExpired:
        return {"result": "inconclusive", "elapsed": bm._elapsed_wall(started)}


def _with_server(root, heap_mb, tmp, fn):
    sw = tmp / "server"
    sw.mkdir(parents=True, exist_ok=True)
    server = bm.ApalacheServer(root, heap_mb, sw)
    st = server.start(timeout_s=300.0)
    if not st.get("ok"):
        return None, st.get("error") or "server_start_failed"
    try:
        # Quint's first connection to a just-started server can fail under load and
        # make Quint try to start its own server on the same port; wait briefly.
        time.sleep(5)
        return fn(server.port), None
    finally:
        server.stop()


def check_property(root: Path, p: dict, mutants: dict, timeout_s: float, heap_mb: int,
                   versions: dict, skip_mutant: bool = False) -> dict:
    n = names(p)
    started = time.monotonic()
    row = {
        "property_id": p["property_id"], "model": p.get("model"),
        "property_module": p.get("property_module"), "formal_predicate": p.get("formal_predicate"),
        "inductive_invariant": n["ind"], "generator": n["gen"], "witness_run": n["witness"],
        "tool": TOOL, "version": f"quint {versions.get('quint')} / apalache {versions.get('apalache')}",
        "scope": {"trace_length": "unbounded", "integers": "unbounded",
                  "constants": (p.get("bounds_and_abstraction") or {}).get("constants") or {},
                  "note": (p.get("bounds_and_abstraction") or {}).get("soundness_note")},
        "phases": {}, "nonvacuity": {}, "mutant": {},
    }
    tmp = Path(tempfile.mkdtemp(prefix=f"marmot-inductive-{p['property_id']}-"))
    logs = []
    try:
        qhome, _ = _prepare(root, tmp)

        def run_all(port):
            for ph in phase_plan(p):
                rec = _verify(root, tmp, qhome, p["property_module"], ph, timeout_s, port)
                rec["expected"] = ph["want"]
                logs.append(rec.get("log_sha256") or "")
                if ph["name"] in CORE_PHASES:
                    row["phases"][ph["name"]] = rec
                else:
                    row["nonvacuity"][ph["name"]] = (
                        True if rec["result"] == ph["want"]
                        else (None if rec["result"] == "inconclusive" else False))
                    row["nonvacuity"].setdefault("details", {})[ph["name"]] = rec
                # no point continuing after a core-phase counterexample
                if ph["name"] in CORE_PHASES and rec["result"] == "violation":
                    break
            w = _witness(root, tmp, p["property_module"], n["witness"])
            row["nonvacuity"]["reachable_witness"] = (
                True if w["result"] == "passed" else (None if w["result"] == "inconclusive" else False))
            row["nonvacuity"].setdefault("details", {})["reachable_witness"] = w
            return True

        _, err = _with_server(root, heap_mb, tmp, run_all)
        if err:
            row["outcome"], row["result"] = "inconclusive", f"apalache_server:{err}"
            row["wall_time"] = bm._elapsed_wall(started)
            return row
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    nc = p.get("negative_control")
    m = mutants.get(nc) if nc else None
    if skip_mutant:
        row["mutant"] = {"mutant_id": nc, "killed": None, "note": "skipped by --skip-mutants"}
    elif not isinstance(m, dict):
        row["mutant"] = {"mutant_id": nc, "killed": False, "note": "negative control not in spec/mutant-targets.yaml"}
    else:
        mtmp = Path(tempfile.mkdtemp(prefix=f"marmot-inductive-mut-{p['property_id']}-"))
        try:
            mq, applied = _prepare(root, mtmp, m.get("patches") or [], m.get("target_model") or p.get("model"))
            mrow = {"mutant_id": nc, "target_model": m.get("target_model"), "patch_applied": applied,
                    "phases": {}, "killed": False}
            if applied:
                def run_mut(port):
                    for ph in phase_plan(p)[:3]:
                        rec = _verify(root, mtmp, mq, p["property_module"], ph, timeout_s, port)
                        mrow["phases"][ph["name"]] = rec
                        if rec["result"] == "violation":
                            mrow["killed"], mrow["killing_phase"] = True, ph["name"]
                            return
                    if any(r.get("result") == "inconclusive" for r in mrow["phases"].values()):
                        mrow["killed"] = None
                _, err = _with_server(root, heap_mb, mtmp, run_mut)
                if err:
                    mrow["killed"], mrow["note"] = None, f"apalache_server:{err}"
            row["mutant"] = mrow
        finally:
            shutil.rmtree(mtmp, ignore_errors=True)

    row["log_sha256"] = _sha("\n".join(logs))
    row["outcome"], row["result"] = evaluate(row)
    row["wall_time"] = bm._elapsed_wall(started)
    return row


def run(root: Path = ROOT, only=None, jobs: int = 1, timeout_s: float = DEFAULT_TIMEOUT_S,
        heap_mb: int = DEFAULT_HEAP_MB, skip_mutants: bool = False) -> dict:
    root = Path(root)
    props = [p for p in inductive_properties(root)
             if p.get("status") == "active" and (not only or p["property_id"] in only)]
    mut_doc = _load_yaml(root / "spec" / "mutant-targets.yaml")
    mutants = {m.get("mutant_id"): m for m in mut_doc.get("mutants") or [] if isinstance(m, dict)}
    env = hermetic.subprocess_env(dict(os.environ), root)
    versions = bm._tool_versions(root, env)
    results = {}
    jobs = max(1, min(MAX_JOBS, int(jobs)))
    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
        futs = {pool.submit(check_property, root, p, mutants, timeout_s, heap_mb, versions,
                            skip_mutants): p["property_id"] for p in props}
        for f in concurrent.futures.as_completed(futs):
            pid = futs[f]
            try:
                results[pid] = f.result()
            except Exception as exc:  # fail closed
                results[pid] = {"property_id": pid, "outcome": "failed", "result": f"exception:{type(exc).__name__}"}
    counts = {}
    for r in results.values():
        counts[r["outcome"]] = counts.get(r["outcome"], 0) + 1
    if not results:
        outcome = "failed"
    elif all(r["outcome"] == "passed" for r in results.values()):
        outcome = "passed"
    elif any(r["outcome"] == "failed" for r in results.values()):
        outcome = "failed"
    else:
        outcome = "inconclusive"
    return {"check_id": CHECK_ID, "checker": CHECKER, "tool": TOOL, "evidence_class": ec.INDUCTIVE_EVIDENCE_CLASS,
            "universal_claim": False, "scope": "unbounded trace length and integers at fixed model constants",
            "tools": versions, "property_count": len(results), "outcome": outcome,
            # verify_all.py runs this as a json-ok check, which requires a top-level ok.
            "ok": outcome == "passed",
            "outcome_counts": counts, "results": dict(sorted(results.items()))}


# ---------------------------------------------------------------- self-test

def self_test(root: Path = ROOT) -> dict:
    tests = []

    def t(name, cond, detail=""):
        tests.append({"test": name, "ok": bool(cond), "detail": detail})

    t("classify no violation", classify("[ok] No violation found (10ms).", 0, False, True) == "no_violation")
    t("classify counterexample", classify("[violation] Found an issue\nerror: found a counterexample", 1, False, True) == "violation")
    t("classify timeout is inconclusive", classify("", None, True, True) == "inconclusive")
    t("classify not run is failed", classify("", None, False, False) == "failed")
    t("classify tool error", classify("error: Expansion of InfSet is not supported", 1, False, True) == "failed")
    p = {"property_id": "P-X-01", "formal_predicate": "P_X_01", "inductive_invariant": "IND_P_X_01"}
    n = names(p)
    t("names derive generator and witness", n["gen"] == "INDGEN_P_X_01" and n["witness"] == "IndWitness_P_X_01")
    plan = {ph["name"]: ph for ph in phase_plan(p)}
    t("plan: init phase from init, 0 steps", plan["init"]["init"] == "init" and plan["init"]["max_steps"] == 0
      and plan["init"]["inv"] == "IND_P_X_01")
    t("plan: step phase from generator, 1 step of the model step", plan["step"]["init"] == "INDGEN_P_X_01"
      and plan["step"]["step"] == "step" and plan["step"]["max_steps"] == 1 and plan["step"]["inv"] == "IND_P_X_01")
    t("plan: implication checks the property predicate", plan["implication"]["inv"] == "P_X_01"
      and plan["implication"]["init"] == "INDGEN_P_X_01")
    t("plan: vacuity checks expect a violation of false",
      plan["init_satisfiable"]["want"] == plan["generator_nonempty"]["want"] == "violation")

    def mk(init="no_violation", step="no_violation", imp="no_violation", nv=(True, True, True), killed=True):
        return {"phases": {"init": {"result": init}, "step": {"result": step}, "implication": {"result": imp}},
                "nonvacuity": {"init_satisfiable": nv[0], "generator_nonempty": nv[1], "reachable_witness": nv[2]},
                "mutant": {"killed": killed}}
    t("evaluate: all good passes", evaluate(mk()) == ("passed", "inductive_proved"))
    t("evaluate: step counterexample fails", evaluate(mk(step="violation"))[0] == "failed")
    t("evaluate: timeout is inconclusive", evaluate(mk(step="inconclusive"))[0] == "inconclusive")
    t("evaluate: empty generator fails (vacuous)", evaluate(mk(nv=(True, False, True)))[0] == "failed")
    t("evaluate: unsatisfiable init fails (vacuous)", evaluate(mk(nv=(False, True, True)))[0] == "failed")
    t("evaluate: missing witness fails", evaluate(mk(nv=(True, True, False)))[0] == "failed")
    t("evaluate: surviving mutant fails", evaluate(mk(killed=False))[0] == "failed")
    t("evaluate: missing phase is inconclusive", evaluate({"phases": {}})[0] == "inconclusive")
    txt, ok = apply_patches("a b c", [{"search": "b", "replace": "X"}])
    t("patch applies", ok and txt == "a X c")
    t("missing patch target is reported", apply_patches("a b c", [{"search": "zz", "replace": "X"}])[1] is False)
    t("empty patch list is not a mutant", apply_patches("a", [])[1] is False)
    # evidence-class row validation agrees with evaluate()
    prow = {"property_id": "P-X-01", "model": "protocol/x.qnt", "property_module": "properties/x.qnt",
            "formal_predicate": "P_X_01", "inductive_invariant": "IND_P_X_01", "witness_run": "W",
            "checker": CHECKER, "quantifiers": {"scope": "inductive"}, "expected_outcome": "passed"}
    good = dict(mk(), model=prow["model"], property_module=prow["property_module"],
                formal_predicate="P_X_01", inductive_invariant="IND_P_X_01", tool=TOOL, outcome="passed")
    t("evidence row accepted", ec.inductive_row_errors("P-X-01", prow, good) == [])
    bad = json.loads(json.dumps(good))
    bad["phases"]["step"]["result"] = "inconclusive"
    t("evidence row with inconclusive step rejected", ec.inductive_row_errors("P-X-01", prow, bad) != [])
    bad2 = json.loads(json.dumps(good))
    bad2["inductive_invariant"] = "IND_OTHER"
    t("evidence row for another invariant rejected", ec.inductive_row_errors("P-X-01", prow, bad2) != [])
    t("claimed class of apalache-inductive", ec.claimed_evidence_class(prow) == ec.INDUCTIVE_EVIDENCE_CLASS)
    t("inductive class counts as assurance", ec.INDUCTIVE_EVIDENCE_CLASS in ec.ASSURANCE_EVIDENCE_CLASSES)
    t("inductive class discharges core safety", ec.INDUCTIVE_EVIDENCE_CLASS in ec.CORE_SAFETY_PROOF_CLASSES)
    q = dict(prow, quantifiers={"scope": "bounded"})
    t("apalache-inductive with bounded scope is a shape error", ec.evidence_class_shape_errors(q) != [])
    # registry: every declared inductive property has its definitions in its module
    for pp in inductive_properties(root):
        nn = names(pp)
        mod = Path(root) / (pp.get("property_module") or "")
        text = mod.read_text(encoding="utf-8") if mod.is_file() else ""
        t(f"registry {pp['property_id']}: IND/INDGEN/IndWitness defined",
          f"val {nn['ind']} =" in text and f"action {nn['gen']} =" in text and f"run {nn['witness']} =" in text)
        t(f"registry {pp['property_id']}: scope inductive, qualifier absent or bounded-prestate",
          (pp.get("quantifiers") or {}).get("scope") == "inductive"
          and pp.get("evidence_qualifier") in (None, "bounded-prestate"))
    return {"ok": all(x["ok"] for x in tests), "tests": tests}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--json", action="store_true", help="print the JSON result")
    ap.add_argument("--self-test", action="store_true", help="run offline self-tests (no Apalache)")
    ap.add_argument("--property", action="append", help="only this property id (repeatable)")
    ap.add_argument("--jobs", type=int, default=1, help=f"parallel properties (max {MAX_JOBS})")
    ap.add_argument("--timeout-s", type=float, default=DEFAULT_TIMEOUT_S, help="per Apalache phase")
    ap.add_argument("--heap-mb", type=int, default=DEFAULT_HEAP_MB)
    ap.add_argument("--skip-mutants", action="store_true", help="do not run negative controls (result cannot pass)")
    ap.add_argument("--root", default=str(ROOT))
    args = ap.parse_args(argv)
    if args.self_test:
        res = self_test(Path(args.root))
        if args.json:
            print(json.dumps(res, indent=2, sort_keys=True))
        else:
            for x in res["tests"]:
                print(("PASS " if x["ok"] else "FAIL ") + x["test"])
            print("self-test ok" if res["ok"] else "self-test FAILED")
        return 0 if res["ok"] else 1
    res = run(Path(args.root), only=set(args.property or []) or None, jobs=args.jobs,
              timeout_s=args.timeout_s, heap_mb=args.heap_mb, skip_mutants=args.skip_mutants)
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        for pid, r in res["results"].items():
            print(f"{pid}: {r['outcome']} ({r['result']}) {r.get('wall_time', '')}")
        print(f"{CHECK_ID}: {res['outcome']}")
    return 0 if res["outcome"] == "passed" else 1


if __name__ == "__main__":
    raise SystemExit(main())
