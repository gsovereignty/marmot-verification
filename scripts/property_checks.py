#!/usr/bin/env python3
"""Obligation / property / claim binding and adequacy validator.

Rejects dangling IDs, tautological or static-only properties, trivial liveness,
unsupported claims, missing negative controls or mutation coverage, registry
drift and inconsistent ownership. Runs deterministically and read-only.
"""
from __future__ import annotations

import argparse
import copy
import datetime as _dt
import json
import re
import sys
from pathlib import Path

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import spec_registry  # noqa: E402
import liveness_checks  # noqa: E402
import bounded_modelcheck  # noqa: E402
import core_safety  # noqa: E402
import evidence_classes as ec  # noqa: E402
import security_claims  # noqa: E402
import tamarin_registry  # noqa: E402

SPEC = ROOT / "spec"

ALLOWED_MODALITIES = {"MUST", "MUST NOT", "SHOULD", "SHOULD NOT", "MAY", "DECLARATIVE", "STRUCTURAL"}
ALLOWED_KINDS = {"safety", "liveness", "relational", "refinement", "ambiguity", "mutation", "implementation-conformance", "reference-oracle-self-test"}
ALLOWED_SCOPES = {"bounded", "witness", "inductive", "proof", "trace-replay", "liveness"}
ALLOWED_OUTCOMES = {"passed", "falsified", "failed", "inconclusive", "unsupported", "skipped", "uncovered"}
ALLOWED_DISPOSITIONS = {"verified", "tested", "inherited", "out-of-scope", "uncovered"}
ALLOWED_TRIAGE_CLASSES = {"state-machine", "crypto", "encoding", "interop", "advisory", "meta"}
ALLOWED_CHECKERS = {"tlc", "apalache", "apalache-inductive", "quint", "lean", "tlaps", "trace-validation", "implementation-conformance", "reference-oracle-self-test", "ambiguity-check"}
ALLOWED_PROP_STATUS = {"active", "draft", "proposed"}
ALLOWED_CLAIM_STATUS = {"active", "draft", "proposed", "deprecated"}
ALLOWED_RELATIONSHIPS = {"all_hold", "any", "conditional"}
ALLOWED_AMB_STATUS = {"unresolved", "resolved"}
UNIVERSAL_RE = re.compile(r"\b(unbounded|for all (?:histories|schedules|epochs|depths)|arbitrary (?:histories|schedules|epochs|depths)|universally across)\b", re.I)
COMPARISON_RE = re.compile(r"(?P<lhs>\(?[A-Za-z_][\w.]*(?:\([^()]*\))?\)?)\s*(?P<op>==|!=|iff)\s*(?P<rhs>\(?[A-Za-z_][\w.]*(?:\([^()]*\))?\)?)")
ALIAS_RE = re.compile(r"^\s*P_[A-Z0-9_]+(?:\s+(?:and|or)\s+P_[A-Z0-9_]+)*\s*(?:\n?\s*\}\s*)?$")
LS_RE = re.compile(r"^\s*L\(?[A-Za-z_][\w.]*\)?\s*(?:==|!=|<=|>=)\s*L\(?[A-Za-z_][\w.]*\)?", re.M)


def load_yaml(path: Path):
    with path.open(encoding="utf-8") as fh:
        return yaml.safe_load(fh)


def load_docs(root: Path = ROOT):
    spec = root / "spec"
    return {
        "obligations": load_yaml(spec / "obligations.yaml"),
        "properties": load_yaml(spec / "properties.yaml"),
        "claims": load_yaml(spec / "claims.yaml"),
        "assumptions": load_yaml(spec / "assumptions.yaml"),
        "ambiguities": load_yaml(spec / "ambiguities.yaml"),
        "mutants": load_yaml(spec / "mutant-targets.yaml"),
        "review": load_yaml(spec / "obligations-review.yaml"),
        "negative_controls": load_yaml(root / "conformance" / "corpus" / "negative_controls.yaml")
        if (root / "conformance" / "corpus" / "negative_controls.yaml").exists() else {"negative_controls": []},
        "liveness": load_yaml(root / "tla" / "cfg" / "liveness.yaml")
        if (root / "tla" / "cfg" / "liveness.yaml").exists() else {},
        "modelcheck": load_yaml(root / "tla" / "cfg" / "modelcheck.yaml")
        if (root / "tla" / "cfg" / "modelcheck.yaml").exists() else {},
        "lean_proofs": load_yaml(spec / "lean-proofs.yaml")
        if (spec / "lean-proofs.yaml").exists() else {},
        "core_safety": load_yaml(spec / "core-safety.yaml")
        if (spec / "core-safety.yaml").exists() else {},
        "tamarin": load_yaml(spec / "tamarin.yaml")
        if (spec / "tamarin.yaml").exists() else {},
    }


def _read_text(root: Path, rel: str, file_texts=None) -> str | None:
    if file_texts and rel in file_texts:
        return file_texts[rel]
    p = root / rel
    if not p.is_file():
        return None
    return p.read_text(encoding="utf-8")


def _definition_body(module_text: str, name: str):
    # Module-level definitions are indented exactly two spaces; local `val`
    # bindings inside a property body are more deeply indented and must not
    # truncate the extracted body (otherwise weakened inner clauses escape checks).
    pat = re.compile(
        r"^  (?:pure\s+)?(?:val|def)\s+" + re.escape(name) + r"\s*=\s*(.*?)(?=\n  (?:run\s+|(?:pure\s+)?(?:val|def)\s+|action\s+|nondet\s+|transition\s+)|\Z)",
        re.M | re.S,
    )
    m = pat.search(module_text)
    return m.group(1) if m else None


def _norm_expr(s: str) -> str:
    s = s.strip()
    while s.startswith("(") and s.endswith(")") and s.count("(") == s.count(")"):
        s = s[1:-1].strip()
    return re.sub(r"\s+", "", s)


def check_property_body(name: str, body: str, kind: str, errors: list, pid: str, *, liveness_keys=()):
    code_body = re.sub(r"//[^\n]*", "", body)
    # Identical left/right comparisons.
    for m in COMPARISON_RE.finditer(code_body):
        if _norm_expr(m.group("lhs")) == _norm_expr(m.group("rhs")):
            errors.append({"code": "TAUTOLOGY", "ref": pid, "message": f"{name} contains identical comparison: {m.group(0)}"})
    if LS_RE.search(code_body):
        errors.append({"code": "TAUTOLOGY", "ref": pid, "message": f"{name} contains identical left/right comparison"})
    # Definitional aliases.
    if ALIAS_RE.match(code_body.strip()):
        errors.append({"code": "TAUTOLOGY", "ref": pid, "message": f"{name} is a definitional alias of other properties"})
    # Trivial quantifiers / always / eventually constants.
    trivial_pats = [
        r"forall\s*\([^)]*=>\s*true\s*\)",
        r"exists\s*\([^)]*=>\s*true\s*\)",
        r"exists\s*\([^)]*=>\s*false\s*\)",
        r"eventually\s*\(\s*(?:true|false|-?\d+\s*[<>]=?\s*-?\d+)\s*\)",
        r"always\s*\(\s*(?:true|false)\s*\)",
        r"\(\s*true\s*\b",
    ]
    for pat in trivial_pats:
        if re.search(pat, code_body, re.I):
            errors.append({"code": "TRIVIAL_PROPERTY", "ref": pid, "message": f"{name} matches trivial pattern {pat}"})
    # Must refer to state or transition behavior.
    has_state = re.search(r"\bs\.", code_body) is not None
    has_transition = re.search(r"\b(init|step|transition|then)\b", code_body) is not None
    if not (has_state or has_transition):
        errors.append({"code": "STATIC_PROPERTY", "ref": pid, "message": f"{name} does not reference state or transition behavior"})
    if re.search(r"\bMap\s*\(", code_body) and not has_state:
        errors.append({"code": "STATIC_PROPERTY", "ref": pid, "message": f"{name} is a static map assertion"})
    if kind == "liveness":
        if re.search(r"eventually\s*\(\s*(?:true|false|-?\d+\s*[<>]=?\s*-?\d+)\s*\)", code_body, re.I):
            errors.append({"code": "TRIVIAL_LIVENESS", "ref": pid, "message": f"{name} liveness uses trivial eventually"})
        if re.search(r"\beventually\s*\(", code_body):
            # Require a fairness/progress or declared-observation reference.
            if "progressEnabled" not in code_body and "fair" not in code_body.lower() and not liveness_keys:
                errors.append({"code": "TRIVIAL_LIVENESS", "ref": pid, "message": f"{name} liveness does not reference fairness/progress premise"})


def validate_bundle(root: Path, docs: dict, *, check_registry_drift: bool = True, file_texts: dict | None = None):
    errors: list[dict] = []
    warnings: list[dict] = []

    model_shapes = {}
    _shape_text = _read_text(root, "spec/model-shapes.yaml", file_texts)
    if _shape_text is None:
        errors_pre_shape = True
    else:
        errors_pre_shape = False
        model_shapes = (yaml.safe_load(_shape_text) or {}).get("models") or {}

    def add(code, msg, ref=None):
        errors.append({"code": code, "message": msg, "ref": ref})

    if errors_pre_shape:
        add("MODEL_SHAPE", "spec/model-shapes.yaml missing")
    for _model, _shape in sorted(model_shapes.items()):
        if _shape not in ("decision-table", "state-machine"):
            add("MODEL_SHAPE", f"model {_model}: invalid shape {_shape!r}", _model)
            continue
        _mt = _read_text(root, _model, file_texts)
        if _mt is None:
            add("MODEL_SHAPE", f"model {_model}: file missing", _model)
            continue
        _sm = re.search(r"action step\s*=(.*)", _mt, re.S)
        if _sm:
            _actions = set(re.findall(r"\baction\s+([A-Za-z_][A-Za-z_0-9]*)", _mt)) - {"step", "init"}
            _alts = [x for x in re.findall(r"[A-Za-z_][A-Za-z_0-9]*", _sm.group(1)) if x in _actions]
            if _shape == "state-machine" and _alts and all(x.startswith("random") for x in _alts):
                add("MODEL_SHAPE", f"model {_model}: declared state-machine but every step alternative "
                    "is a random* table pick", _model)

    ob_doc = docs.get("obligations") or {}
    prop_doc = docs.get("properties") or {}
    claim_doc = docs.get("claims") or {}
    ass_doc = docs.get("assumptions") or {}
    amb_doc = docs.get("ambiguities") or {}
    mut_doc = docs.get("mutants") or {}
    neg_doc = docs.get("negative_controls") or {}

    obligations = ob_doc.get("obligations") or []
    properties = prop_doc.get("properties") or []
    claims = claim_doc.get("claims") or []
    assumptions = ass_doc.get("assumptions") or []
    ambiguities = amb_doc.get("ambiguities") or []
    mutants = mut_doc.get("mutants") or []
    negative_controls = neg_doc.get("negative_controls") or []

    # ---- basic uniqueness/schema ----
    ob_by_id = {}
    for ob in obligations:
        oid = ob.get("obligation_id")
        if not oid:
            add("SCHEMA", "obligation without obligation_id")
            continue
        if oid in ob_by_id:
            add("DUPLICATE_ID", f"duplicate obligation_id {oid}", oid)
        ob_by_id[oid] = ob
        src = ob.get("source") or {}
        for key in ("path", "anchor", "clause_sha256", "line_range", "sentence_sha256"):
            if key not in src:
                add("SCHEMA", f"obligation {oid} missing source.{key}", oid)
        if ob.get("modality") not in ALLOWED_MODALITIES:
            add("SCHEMA", f"obligation {oid} invalid modality {ob.get('modality')}", oid)
        if ob.get("status") not in {"normative", "draft", "non-normative"}:
            add("SCHEMA", f"obligation {oid} invalid status {ob.get('status')}", oid)
        if ob.get("disposition") not in ALLOWED_DISPOSITIONS:
            add("SCHEMA", f"obligation {oid} invalid disposition {ob.get('disposition')}", oid)
        if not ob.get("requirement"):
            add("SCHEMA", f"obligation {oid} missing requirement", oid)
        if not isinstance(ob.get("property_ids"), list):
            add("SCHEMA", f"obligation {oid} property_ids must be a list", oid)
        if not isinstance(ob.get("conformance_case_ids", []), list):
            add("SCHEMA", f"obligation {oid} conformance_case_ids must be a list", oid)
        if ob.get("status") == "normative":
            if ob.get("triage_status") != "triaged":
                add("UNTRIAGED_NORMATIVE", f"normative obligation {oid} has no triage record", oid)
            elif ob.get("triage_class") not in ALLOWED_TRIAGE_CLASSES:
                add("SCHEMA", f"normative obligation {oid} invalid triage_class {ob.get('triage_class')}", oid)
        elif ob.get("triage_class") not in (None, *ALLOWED_TRIAGE_CLASSES):
            add("SCHEMA", f"obligation {oid} invalid triage_class {ob.get('triage_class')}", oid)

    prop_by_id = {}
    for p in properties:
        pid = p.get("property_id")
        if not pid:
            add("SCHEMA", "property without property_id")
            continue
        if pid in prop_by_id:
            add("DUPLICATE_ID", f"duplicate property_id {pid}", pid)
        prop_by_id[pid] = p
        for key in ("title", "statement_formal", "model", "property_module", "config",
                    "formal_predicate", "expected_outcome", "negative_control",
                    "expected_falsification", "checker", "owner", "reviewer"):
            if not p.get(key):
                add("SCHEMA", f"property {pid} missing {key}", pid)
        if p.get("kind") not in ALLOWED_KINDS:
            add("SCHEMA", f"property {pid} invalid kind {p.get('kind')}", pid)
        if p.get("status") not in ALLOWED_PROP_STATUS:
            add("SCHEMA", f"property {pid} invalid status {p.get('status')}", pid)
        if p.get("checker") not in ALLOWED_CHECKERS:
            add("SCHEMA", f"property {pid} unsupported checker {p.get('checker')}", pid)
        # Evidence qualifier must agree with the declared model shape, and Lean
        # proofs stay qualified until a mechanical model link is registered.
        qual = p.get("evidence_qualifier")
        if qual is not None and qual not in ("decision-table", "unlinked-redefinition", "antecedent-unreached", "bounded-prestate"):
            add("SCHEMA", f"property {pid} invalid evidence_qualifier {qual!r}", pid)
        shape = model_shapes.get(p.get("model"))
        is_qnt_model = isinstance(p.get("model"), str) and p.get("model").startswith("protocol/")
        if is_qnt_model and shape is None:
            add("MODEL_SHAPE", f"property {pid}: model {p.get('model')} missing from spec/model-shapes.yaml", pid)
        if p.get("checker") == "apalache":
            if shape == "decision-table" and qual != "decision-table":
                add("MODEL_SHAPE", f"property {pid}: model {p.get('model')} is a decision table; "
                    "property must carry evidence_qualifier: decision-table", pid)
            if shape == "state-machine" and qual not in (None, "antecedent-unreached"):
                add("MODEL_SHAPE", f"property {pid}: evidence_qualifier {qual!r} on a state-machine model", pid)
        if p.get("checker") == "apalache-inductive" and shape != "state-machine":
            add("MODEL_SHAPE", f"property {pid}: an inductive invariant needs a state-machine model, "
                f"{p.get('model')} is {shape!r}", pid)
        if p.get("checker") == "lean":
            linked = isinstance(p.get("model_link"), str) and p.get("model_link").strip()
            if not linked and qual != "unlinked-redefinition":
                add("MODEL_SHAPE", f"property {pid}: Lean proof without model_link must carry "
                    "evidence_qualifier: unlinked-redefinition", pid)
        # A registered expectation of failed/unsupported/skipped would let a
        # check that never ran be reported as matching its expectation.
        if p.get("expected_outcome") not in ("passed", "falsified"):
            add("SCHEMA", f"property {pid} invalid expected_outcome {p.get('expected_outcome')} (only passed or falsified)", pid)
        q = p.get("quantifiers") or {}
        if q.get("scope") not in ALLOWED_SCOPES:
            add("SCHEMA", f"property {pid} invalid quantifier scope {q.get('scope')}", pid)
        if q.get("scope") == "proof" and p.get("checker") not in ("lean", "tlaps"):
            add("SCHEMA", f"property {pid} declares proof scope for non-proof checker {p.get('checker')}", pid)
        if q.get("scope") == "inductive" and p.get("checker") not in ("lean", "tlaps", "apalache-inductive"):
            add("SCHEMA", f"property {pid} declares inductive scope for checker {p.get('checker')}", pid)
        if p.get("checker") == "apalache-inductive" and q.get("scope") != "inductive":
            add("SCHEMA", f"property {pid} checker apalache-inductive requires scope inductive", pid)
        if q.get("scope") == "liveness" and not (p.get("checker") == "tlc" and p.get("kind") == "liveness"):
            add("SCHEMA", f"property {pid} declares liveness scope but is not a tlc liveness property", pid)
        if p.get("checker") == "tlc" and not (
                (p.get("kind") == "liveness" and q.get("scope") == "liveness")
                or (q.get("scope") == "bounded" and p.get("expected_outcome") == "falsified"
                    and ec.is_quint_backed_property(p))):
            add("SCHEMA", f"property {pid} checker tlc requires liveness scope for liveness properties or bounded scope for findings", pid)
        for msg in ec.evidence_class_shape_errors(p):
            add("EVIDENCE_CLASS_CLAIM", f"property {pid}: {msg}", pid)
        if not q.get("over"):
            add("SCHEMA", f"property {pid} missing quantifiers.over", pid)
        ba = p.get("bounds_and_abstraction") or {}
        if not isinstance(ba.get("constants"), dict) or not ba.get("soundness_note"):
            add("SCHEMA", f"property {pid} missing bounds constants or soundness_note", pid)
        if not isinstance(p.get("owning_obligation_ids"), list):
            add("SCHEMA", f"property {pid} owning_obligation_ids must be a list", pid)
        obs_flag = p.get("observation", False)
        if not isinstance(obs_flag, bool):
            add("SCHEMA", f"property {pid} observation must be a boolean", pid)
        if obs_flag:
            if not isinstance(p.get("observation_note"), str) or not p.get("observation_note").strip():
                add("SCHEMA", f"property {pid} labelled observation missing observation_note", pid)
            if isinstance(p.get("owning_obligation_ids"), list) and p.get("owning_obligation_ids"):
                add("SCHEMA", f"property {pid} is labelled observation but owns obligations", pid)
        elif isinstance(p.get("owning_obligation_ids"), list) and not p.get("owning_obligation_ids"):
            add("UNOWNED_PROPERTY", f"property {pid} has no owning obligation and is not labelled an observation", pid)

    if "liveness" in docs or any(
            p.get("checker") == "tlc" or (p.get("quantifiers") or {}).get("scope") == "liveness"
            for p in properties):
        errors.extend(liveness_checks.validate_config(
            root, docs.get("liveness") or {}, properties, file_texts=file_texts))
    sim_props = [p for p in properties if ec.is_quint_backed_property(p)]
    for msg in bounded_modelcheck.validate_config(root, docs.get("modelcheck") or {}, sim_props):
        add("MODELCHECK_CONFIG", f"modelcheck config: {msg}")
    for msg in core_safety.validate_core_safety(
            root, docs.get("core_safety") or {}, prop_doc, docs.get("lean_proofs") or {},
            file_texts=file_texts):
        add("CORE_SAFETY", msg)
    lean_by_pid = {
        rec.get("property_id"): rec
        for rec in ((docs.get("lean_proofs") or {}).get("proofs") or [])
        if isinstance(rec, dict) and rec.get("property_id")
    }
    claimed_lean = {pid for pid, p in prop_by_id.items() if p.get("checker") == "lean"}
    for pid in sorted(claimed_lean):
        if pid not in lean_by_pid:
            add("LEAN_PROOF_METADATA", f"property {pid} checker lean has no lean-proofs registry entry", pid)
    for pid, rec in sorted(lean_by_pid.items()):
        if pid not in prop_by_id or prop_by_id[pid].get("checker") != "lean":
            add("LEAN_PROOF_METADATA", f"lean-proofs entry {pid} is not a checker lean property", pid)
            continue
        src = _read_text(root, rec.get("file") or "", file_texts)
        if src is None:
            add("LEAN_PROOF_METADATA", f"property {pid} lean proof file missing: {rec.get('file')}", pid)
        elif not re.search(r"(?m)^\s*theorem\s+" + re.escape(str(rec.get("theorem") or "")) + r"\b", src):
            add("LEAN_PROOF_METADATA", f"property {pid} lean theorem {rec.get('theorem')} not found in {rec.get('file')}", pid)

    ass_by_id = {}
    for a in assumptions:
        aid = a.get("assumption_id")
        if not aid:
            add("SCHEMA", "assumption without assumption_id")
            continue
        if aid in ass_by_id:
            add("DUPLICATE_ID", f"duplicate assumption_id {aid}", aid)
        ass_by_id[aid] = a
        for key in ("description", "scope", "justification", "owner"):
            if not a.get(key):
                add("SCHEMA", f"assumption {aid} missing {key}", aid)

    amb_by_id = {}
    for a in ambiguities:
        aid = a.get("ambiguity_id")
        if not aid:
            add("SCHEMA", "ambiguity without ambiguity_id")
            continue
        if aid in amb_by_id:
            add("DUPLICATE_ID", f"duplicate ambiguity_id {aid}", aid)
        amb_by_id[aid] = a
        for key in ("question", "property_id", "variants", "difference_property", "resolution_status", "expected_comparison"):
            if key not in a or a.get(key) in (None, "", []):
                add("SCHEMA", f"ambiguity {aid} missing {key}", aid)
        if a.get("resolution_status") not in ALLOWED_AMB_STATUS:
            add("SCHEMA", f"ambiguity {aid} invalid resolution_status", aid)
        variants = a.get("variants") or []
        if len(variants) < 2:
            add("SCHEMA", f"ambiguity {aid} requires at least two variants", aid)
        for v in variants:
            if not v.get("id") or not v.get("definition") or not v.get("module"):
                add("SCHEMA", f"ambiguity {aid} variant missing id/definition/module", aid)
            else:
                txt = _read_text(root, v["module"], file_texts)
                if txt is None:
                    add("DANGLING", f"ambiguity {aid} variant module missing: {v['module']}", aid)
                elif v["id"] not in txt and "compare_variants" not in txt:
                    add("DANGLING", f"ambiguity {aid} variant {v['id']} not materialized in {v['module']}", aid)

    mut_by_id = {}
    for m in mutants:
        mid = m.get("mutant_id")
        if not mid:
            add("SCHEMA", "mutant without mutant_id")
            continue
        if mid in mut_by_id:
            add("DUPLICATE_ID", f"duplicate mutant_id {mid}", mid)
        mut_by_id[mid] = m
        target = m.get("target_model")
        txt = _read_text(root, target, file_texts) if target else None
        if not txt:
            add("DANGLING", f"mutant {mid} target_model missing: {target}", mid)
        patches = m.get("patches") or []
        if not patches:
            add("SCHEMA", f"mutant {mid} has no patches", mid)
        for i, patch in enumerate(patches):
            if not patch.get("search") or not patch.get("replace"):
                add("SCHEMA", f"mutant {mid} patch {i} missing search/replace", mid)
            elif txt is not None:
                c = txt.count(patch["search"])
                if c != 1:
                    add("MUTANT_PATCH", f"mutant {mid} patch {i} search occurs {c} times in {target}", mid)
        if not m.get("mutation") or not m.get("expected_counterexample_class"):
            add("SCHEMA", f"mutant {mid} missing mutation/expected_counterexample_class", mid)

    nc_by_id = {}
    for nc in negative_controls:
        nid = nc.get("negative_control_id") or nc.get("id")
        if not nid:
            add("SCHEMA", "negative control without id")
            continue
        if nid in nc_by_id:
            add("DUPLICATE_ID", f"duplicate negative control id {nid}", nid)
        nc_by_id[nid] = nc
        if not nc.get("expected_classification") and not nc.get("expected_failure"):
            add("SCHEMA", f"negative control {nid} missing expected failure classification", nid)
        for key in ("trace", "path", "fixture"):
            if nc.get(key):
                if _read_text(root, nc[key], file_texts) is None:
                    add("DANGLING", f"negative control {nid} fixture missing: {nc[key]}", nid)

    # ---- registry drift ----
    if check_registry_drift:
        try:
            expected_obs, _review = spec_registry.extract_obligations()
        except Exception as exc:  # pragma: no cover
            add("REGISTRY_DRIFT", f"obligation extraction failed: {exc}")
            expected_obs = None
        if expected_obs is not None:
            exp_by_id = {o["obligation_id"]: o for o in expected_obs}
            if set(exp_by_id) != set(ob_by_id):
                add("REGISTRY_DRIFT", f"obligation set drift: expected {len(exp_by_id)} got {len(ob_by_id)}; missing={sorted(set(exp_by_id)-set(ob_by_id))[:3]} extra={sorted(set(ob_by_id)-set(exp_by_id))[:3]}")
            for oid in sorted(set(exp_by_id) & set(ob_by_id)):
                exp, got = exp_by_id[oid], ob_by_id[oid]
                for key in ("source", "modality", "requirement", "status"):
                    if exp.get(key) != got.get(key):
                        add("REGISTRY_DRIFT", f"obligation drift {oid}: field {key} differs", oid)
                # disposition and triage-driven fields must equal extraction output
                for key in ("disposition", "triage_class", "triage_status", "reviewed", "agent_checked",
                            "reviewer", "reviewed_at", "inherited_from", "reason", "conformance_case_ids"):
                    if exp.get(key) != got.get(key):
                        add("REGISTRY_DRIFT", f"obligation triage drift {oid}: field {key} expected {exp.get(key)!r} got {got.get(key)!r}", oid)
                if sorted(exp.get("property_ids") or []) != sorted(got.get("property_ids") or []):
                    add("REGISTRY_DRIFT", f"obligation mapping drift {oid}: expected {exp.get('property_ids')} got {got.get('property_ids')}", oid)
            if len(expected_obs) != len(obligations):
                add("REGISTRY_DRIFT", f"obligation count drift: expected {len(expected_obs)} got {len(obligations)}")
            # generated counts metadata
            counts = ob_doc.get("counts") or {}
            def _c(status_filter, disposition_filter=None):
                rows = [o for o in expected_obs if status_filter is None or o["status"] == status_filter]
                if disposition_filter is None:
                    return len(rows)
                return sum(1 for o in rows if o["disposition"] == disposition_filter)
            exp_counts = {
                "total": len(expected_obs),
                "normative": _c("normative"),
                "draft": _c("draft"),
                "verified": _c(None, "verified"),
                "tested": _c(None, "tested"),
                "inherited": _c(None, "inherited"),
                "out-of-scope": _c(None, "out-of-scope"),
                "uncovered": _c(None, "uncovered"),
                "verified_normative": _c("normative", "verified"),
                "tested_normative": _c("normative", "tested"),
                "inherited_normative": _c("normative", "inherited"),
                "out_of_scope_normative": _c("normative", "out-of-scope"),
                "uncovered_normative": _c("normative", "uncovered"),
                "uncovered_draft": _c("draft", "uncovered"),
                "triaged_normative": sum(1 for o in expected_obs
                                         if o["status"] == "normative" and o.get("triage_status") == "triaged"),
                "untriaged_normative": sum(1 for o in expected_obs
                                           if o["status"] == "normative" and o.get("triage_status") == "untriaged"),
                "verified_owned_by_property": sum(1 for o in expected_obs
                                                  if o["disposition"] == "verified" and o.get("property_ids")),
            }
            if counts != exp_counts:
                add("REGISTRY_DRIFT", f"obligation counts metadata stale: {counts} != {exp_counts}")
            if ob_doc.get("schema_version") != 3:
                add("SCHEMA", f"obligations schema_version must be 3, got {ob_doc.get('schema_version')}")

    # ---- obligation validation ----
    for oid, ob in ob_by_id.items():
        pids = ob.get("property_ids") or []
        disp = ob.get("disposition")
        if disp == "verified":
            if not pids:
                warnings.append({"code": "VERIFIED_UNOWNED", "ref": oid,
                                 "message": f"verified obligation {oid} has no owning property yet (Phase 3)"})
            if ob.get("uncovered") is not None:
                add("SCHEMA", f"verified obligation {oid} has uncovered block", oid)
        elif disp == "tested":
            if pids:
                add("SCHEMA", f"tested obligation {oid} must not have property_ids", oid)
            if ob.get("uncovered") is not None:
                add("SCHEMA", f"tested obligation {oid} has uncovered block", oid)
            cids = ob.get("conformance_case_ids")
            if not isinstance(cids, list) or not cids:
                add("SCHEMA", f"tested obligation {oid} missing non-empty conformance_case_ids list", oid)
            elif not all(isinstance(x, str) and x for x in cids) or len(set(cids)) != len(cids):
                add("SCHEMA", f"tested obligation {oid} has invalid or duplicate conformance_case_ids", oid)
        elif disp == "inherited":
            if pids:
                add("SCHEMA", f"inherited obligation {oid} must not have property_ids", oid)
            if not (ob.get("inherited_from") or "").strip():
                add("SCHEMA", f"inherited obligation {oid} missing inherited_from", oid)
            if ob.get("uncovered") is not None:
                add("SCHEMA", f"inherited obligation {oid} has uncovered block", oid)
        elif disp == "out-of-scope":
            if pids:
                add("SCHEMA", f"out-of-scope obligation {oid} must not have property_ids", oid)
            if not (ob.get("reason") or "").strip():
                add("SCHEMA", f"out-of-scope obligation {oid} missing reason", oid)
            if ob.get("uncovered") is not None:
                add("SCHEMA", f"out-of-scope obligation {oid} has uncovered block", oid)
        elif disp == "uncovered":
            if pids:
                add("OBLIGATION_UNMAPPED", f"uncovered obligation {oid} must not have property_ids", oid)
            if ob.get("status") == "draft":
                unc = ob.get("uncovered")
                if not isinstance(unc, dict):
                    add("UNCOVERED_FIELDS", f"uncovered obligation {oid} missing uncovered record", oid)
            else:
                unc = ob.get("uncovered")
                if not isinstance(unc, dict):
                    add("UNCOVERED_FIELDS", f"uncovered obligation {oid} missing uncovered record", oid)
                else:
                    for key in ("reason", "owner", "blocker", "expiry"):
                        if not unc.get(key):
                            add("UNCOVERED_FIELDS", f"uncovered obligation {oid} missing {key}", oid)
                    exp = unc.get("expiry")
                    if exp:
                        try:
                            exp_date = _dt.date.fromisoformat(str(exp))
                            if exp_date < _dt.date.today():
                                add("EXPIRED_UNCOVERED", f"uncovered obligation {oid} expired on {exp}", oid)
                        except ValueError:
                            add("UNCOVERED_FIELDS", f"uncovered obligation {oid} expiry invalid: {exp}", oid)
        for pid in pids:
            if pid not in prop_by_id:
                add("DANGLING", f"obligation {oid} references unknown property {pid}", oid)
            else:
                prop = prop_by_id[pid]
                if prop.get("status") == "proposed":
                    add("OBLIGATION_UNMAPPED", f"obligation {oid} maps to proposed property {pid}", oid)
        # reverse ownership consistency
        if disp == "verified":
            for pid in pids:
                if pid in prop_by_id and oid not in (prop_by_id[pid].get("owning_obligation_ids") or []):
                    add("OWNERSHIP_DRIFT", f"property {pid} missing owning obligation {oid}", pid)

    # ---- property validation ----
    for pid, p in prop_by_id.items():
        for oid in p.get("owning_obligation_ids") or []:
            if oid not in ob_by_id:
                add("DANGLING", f"property {pid} references unknown obligation {oid}", pid)
            else:
                ob = ob_by_id[oid]
                if ob.get("disposition") == "verified" and pid not in (ob.get("property_ids") or []):
                    add("OWNERSHIP_DRIFT", f"property {pid} claims obligation {oid} that does not list it", pid)
        for aid in p.get("assumptions") or []:
            if aid not in ass_by_id:
                add("DANGLING", f"property {pid} references unknown assumption {aid}", pid)
        for key in ("model", "property_module", "config"):
            rel = p.get(key)
            if rel and _read_text(root, rel, file_texts) is None:
                add("DANGLING", f"property {pid} {key} missing: {rel}", pid)
        checker = p.get("checker")
        module_rel = p.get("property_module")
        module_text = _read_text(root, module_rel, file_texts) if module_rel else None
        predicate = p.get("formal_predicate")
        witness_run = p.get("witness_run")
        kind = p.get("kind")
        if ec.is_quint_backed_property(p):
            if module_text is None:
                add("DANGLING", f"property {pid} property_module missing", pid)
            else:
                body = _definition_body(module_text, predicate) if predicate else None
                if body is None:
                    add("DANGLING", f"property {pid} predicate {predicate} not found in {module_rel}", pid)
                else:
                    check_property_body(predicate, body, kind, errors, pid, liveness_keys=(p.get("liveness_observation"),))
                    # Property-mutant guard: a source_epoch boundary property must
                    # not be weakened by substituting fork_epoch.
                    blob = " ".join(str(p.get(k, "")) for k in ("title", "statement_formal", "expected_falsification"))
                    if "source_epoch" in blob and "source_epoch" not in body:
                        add("PROPERTY_MUTANT", f"property {pid} is about source_epoch but predicate body does not reference source_epoch", pid)
                if checker == "apalache-inductive":
                    # scripts/inductive_checks.py needs IND_<P>, the generator INDGEN_<P>
                    # and the reachable-state witness IndWitness_<P> in the module.
                    ind = p.get("inductive_invariant")
                    if not (isinstance(ind, str) and ind.startswith("IND_")):
                        add("SCHEMA", f"property {pid} checker apalache-inductive missing inductive_invariant IND_<name>", pid)
                    else:
                        gen = "INDGEN_" + ind[len("IND_"):]
                        wit = "IndWitness_" + ind[len("IND_"):]
                        if not re.search(r"(?m)^\s*val\s+" + re.escape(ind) + r"\s*=", module_text):
                            add("DANGLING", f"property {pid} inductive_invariant {ind} not defined as a val in {module_rel}", pid)
                        if not re.search(r"(?m)^\s*action\s+" + re.escape(gen) + r"\s*=", module_text):
                            add("DANGLING", f"property {pid} inductive generator action {gen} not defined in {module_rel}", pid)
                        if not re.search(r"(?m)^\s*run\s+" + re.escape(wit) + r"\s*=", module_text):
                            add("DANGLING", f"property {pid} inductive witness run {wit} not defined in {module_rel}", pid)
                        body_ind = _definition_body(module_text, ind)
                        if body_ind is not None and predicate and not re.search(r"\b" + re.escape(predicate) + r"\b", body_ind):
                            add("SCHEMA", f"property {pid} inductive invariant {ind} does not conjoin {predicate}", pid)
                elif p.get("inductive_invariant") is not None:
                    add("SCHEMA", f"property {pid} inductive_invariant requires checker apalache-inductive", pid)
                if witness_run:
                    if not re.search(r"(?m)^\s*run\s+" + re.escape(witness_run) + r"\s*=", module_text):
                        add("DANGLING", f"property {pid} witness_run {witness_run} not found in {module_rel}", pid)
                else:
                    add("SCHEMA", f"property {pid} missing witness_run", pid)
                if not module_text:
                    add("DANGLING", f"property {pid} empty property module", pid)
            # liveness adequacy
            if kind == "liveness":
                if not p.get("fairness_premise"):
                    add("TRIVIAL_LIVENESS", f"liveness property {pid} missing fairness_premise", pid)
                obs = p.get("liveness_observation")
                if not obs:
                    add("TRIVIAL_LIVENESS", f"liveness property {pid} missing liveness_observation", pid)
                elif module_text and not re.search(r"(?m)^\s*(?:pure\s+)?(?:val|def)\s+" + re.escape(obs) + r"\s*=", module_text):
                    add("TRIVIAL_LIVENESS", f"liveness property {pid} observation {obs} not defined", pid)
                if module_text and re.search(r"eventually\s*\(\s*(?:true|false|-?\d+\s*[<>]=?\s*-?\d+)\s*\)", module_text):
                    add("TRIVIAL_LIVENESS", f"liveness property {pid} uses trivial eventually", pid)
            # negative control and mutation coverage
            nc = p.get("negative_control")
            if not nc:
                add("NEGATIVE_CONTROL", f"property {pid} missing negative_control", pid)
            else:
                m = mut_by_id.get(nc)
                if m is None:
                    add("NEGATIVE_CONTROL", f"property {pid} negative_control {nc} not found in mutant-targets", pid)
                elif m.get("expected_violating_property") != pid:
                    add("NEGATIVE_CONTROL", f"property {pid} negative_control {nc} expects property {m.get('expected_violating_property')}", pid)
                if kind == "liveness" and m is not None:
                    blob = (m.get("mutation", "") + " " + m.get("expected_counterexample_class", "")).lower()
                    if not any(tok in blob for tok in ("unfair", "fair", "progress", "disabled")):
                        add("TRIVIAL_LIVENESS", f"liveness property {pid} negative control {nc} does not violate fairness premise", pid)
            # mutation coverage for active properties or approved justification
            approved = bool(p.get("reviewer_approved")) and bool(p.get("non_mutation_testable_justification"))
            killed_expected = [m for m in mutants if m.get("expected_violating_property") == pid and m.get("must_be_killed", True)]
            if p.get("status") == "active" and not killed_expected and not approved:
                add("MUTATION_COVERAGE", f"active property {pid} has no rule mutant targeting it and no approved justification", pid)
            if approved and not p.get("non_mutation_testable_justification"):
                add("MUTATION_COVERAGE", f"property {pid} approved without justification", pid)
            if p.get("status") == "active" and not nc:
                add("NEGATIVE_CONTROL", f"active property {pid} missing negative control", pid)
            if p.get("fairness_premise") and kind != "liveness":
                warnings.append({"code": "INFO", "ref": pid, "message": "non-liveness property carries fairness_premise"})
            if checker == "lean":
                rec = lean_by_pid.get(pid)
                if rec is None:
                    add("LEAN_PROOF_METADATA", f"property {pid} checker lean has no lean-proofs registry entry", pid)
                else:
                    src = _read_text(root, rec.get("file") or "", file_texts)
                    if src is None:
                        add("LEAN_PROOF_METADATA", f"property {pid} lean proof file missing: {rec.get('file')}", pid)
                    elif not re.search(r"(?m)^\s*theorem\s+" + re.escape(str(rec.get("theorem") or "")) + r"\b", src):
                        add("LEAN_PROOF_METADATA", f"property {pid} lean theorem {rec.get('theorem')} not found in {rec.get('file')}", pid)
            elif checker == "tlc":
                findings = (docs.get("modelcheck") or {}).get("findings") or {}
                if pid not in findings:
                    add("MODELCHECK_CONFIG", f"expected-falsified property {pid} missing from modelcheck findings", pid)
        elif checker == "ambiguity-check":
            aid = p.get("ambiguity_id")
            if not aid or aid not in amb_by_id:
                add("DANGLING", f"ambiguity property {pid} references unknown ambiguity_id {aid}", pid)
            else:
                amb = amb_by_id[aid]
                if amb.get("property_id") != pid:
                    add("DANGLING", f"ambiguity {aid} property_id {amb.get('property_id')} != {pid}", pid)
                if p.get("negative_control") != aid:
                    add("NEGATIVE_CONTROL", f"ambiguity property {pid} negative_control must be {aid}", pid)
            if p.get("status") == "active":
                approved = bool(p.get("reviewer_approved")) and bool(p.get("non_mutation_testable_justification"))
                if not approved:
                    add("MUTATION_COVERAGE", f"active ambiguity property {pid} lacks reviewer-approved justification", pid)
        elif checker in ("implementation-conformance", "reference-oracle-self-test"):
            nc = p.get("negative_control")
            if not nc or nc not in nc_by_id:
                add("NEGATIVE_CONTROL", f"oracle self-test property {pid} negative_control {nc} not found", pid)
            if p.get("status") == "active":
                approved = bool(p.get("reviewer_approved")) and bool(p.get("non_mutation_testable_justification"))
                if not approved:
                    add("MUTATION_COVERAGE", f"active oracle self-test property {pid} lacks reviewer-approved justification", pid)
        elif checker == "tlc":
            # TLC liveness bindings (wrapper, paired fair/unfair configs, fairness
            # premise, negative-control unfair config) are validated centrally by
            # liveness_checks.validate_config above. Bounded TLC findings are
            # handled above as simulation-backed properties.
            pass
        # static statement hints
        if p.get("status") == "active" and kind == "liveness":
            if not p.get("expected_falsification") or not p.get("fairness_premise"):
                add("TRIVIAL_LIVENESS", f"liveness property {pid} missing falsification/fairness statement", pid)

    # ---- ambiguity validation ----
    for aid, a in amb_by_id.items():
        pid = a.get("property_id")
        if pid not in prop_by_id:
            add("DANGLING", f"ambiguity {aid} references unknown property {pid}", aid)
        elif prop_by_id[pid].get("kind") != "ambiguity":
            add("SCHEMA", f"ambiguity {aid} property {pid} kind is not ambiguity", aid)
        if a.get("expected_comparison") not in {"differ", "agree"}:
            add("SCHEMA", f"ambiguity {aid} invalid expected_comparison", aid)
        if prop_by_id.get(pid, {}).get("expected_outcome") == "falsified" and a.get("expected_comparison") != "differ":
            add("SCHEMA", f"ambiguity {aid} expected falsified but comparison not differ", aid)

    # ---- mutant validation ----
    for mid, m in mut_by_id.items():
        ep = m.get("expected_violating_property")
        if ep not in prop_by_id:
            add("DANGLING", f"mutant {mid} references unknown expected_violating_property {ep}", mid)
        if not m.get("target_model") or _read_text(root, m["target_model"], file_texts) is None:
            add("DANGLING", f"mutant {mid} target_model missing", mid)

    # ---- claim validation ----
    claim_by_id = {}
    for c in claims:
        cid = c.get("claim_id")
        if not cid:
            add("SCHEMA", "claim without claim_id")
            continue
        if cid in claim_by_id:
            add("DUPLICATE_ID", f"duplicate claim_id {cid}", cid)
        claim_by_id[cid] = c
        for key in ("statement", "obligation_ids", "property_ids", "relationship", "assumptions", "status", "result_policy", "owner", "reviewer", "generated_result_ref"):
            if key not in c or c.get(key) in (None, ""):
                add("SCHEMA", f"claim {cid} missing {key}", cid)
        if c.get("status") not in ALLOWED_CLAIM_STATUS:
            add("SCHEMA", f"claim {cid} invalid status", cid)
        if c.get("relationship") not in ALLOWED_RELATIONSHIPS:
            add("SCHEMA", f"claim {cid} invalid relationship", cid)
        if c.get("result_policy") != "all_properties_required":
            add("SCHEMA", f"claim {cid} result_policy must be all_properties_required", cid)
        if c.get("generated_result_ref") and c.get("generated_result_ref") != f"evaluation/report.json#/claims/{cid}":
            add("SCHEMA", f"claim {cid} generated_result_ref malformed", cid)
        cprops = c.get("property_ids") or []
        cobs = c.get("obligation_ids") or []
        for pid in cprops:
            if pid not in prop_by_id:
                add("DANGLING", f"claim {cid} references unknown property {pid}", cid)
        for oid in cobs:
            if oid not in ob_by_id:
                add("DANGLING", f"claim {cid} references unknown obligation {oid}", cid)
        for aid in c.get("assumptions") or []:
            if aid not in ass_by_id:
                add("DANGLING", f"claim {cid} references unknown assumption {aid}", cid)
        # ownership coverage of claim obligations
        for oid in cobs:
            ob = ob_by_id.get(oid)
            if not ob:
                continue
            if ob.get("disposition") != "verified":
                add("UNSUPPORTED_CLAIM", f"claim {cid} owns non-verified obligation {oid} ({ob.get('disposition')})", cid)
            mapped_to_claim = set(ob.get("property_ids") or []) & set(cprops)
            if not mapped_to_claim:
                add("UNSUPPORTED_CLAIM", f"claim {cid} owns obligation {oid} not covered by its property list", cid)
        # claim obligation completeness relative to generator semantics
        expected_claim_obs = sorted({
            ob["obligation_id"] for ob in obligations
            if ob.get("disposition") == "verified" and ob.get("property_ids") and set(ob.get("property_ids")).issubset(set(cprops))
        })
        if sorted(cobs) != expected_claim_obs:
            add("OWNERSHIP_DRIFT", f"claim {cid} obligation_ids stale relative to properties", cid)
        if c.get("status") == "active":
            if not cprops:
                add("UNSUPPORTED_CLAIM", f"active claim {cid} has no properties", cid)
            for pid in cprops:
                p = prop_by_id.get(pid)
                if not p:
                    continue
                if p.get("status") != "active":
                    add("UNSUPPORTED_CLAIM", f"active claim {cid} references non-active property {pid} ({p.get('status')})", cid)
                if pid in amb_by_id.get(p.get("ambiguity_id", ""), {}) or p.get("ambiguity_id") in amb_by_id:
                    amb = amb_by_id.get(p.get("ambiguity_id"))
                    if amb and amb.get("resolution_status") == "unresolved":
                        add("UNSUPPORTED_CLAIM", f"active claim {cid} references unresolved ambiguity property {pid}", cid)
                for aid in p.get("assumptions") or []:
                    if aid not in ass_by_id:
                        add("DANGLING", f"property {pid} assumption {aid} missing", pid)
            for oid in cobs:
                ob = ob_by_id.get(oid)
                if ob and ob.get("status") == "draft":
                    add("UNSUPPORTED_CLAIM", f"active claim {cid} references draft obligation {oid} without conditional status", cid)
            # universal wording over bounded properties
            bounded_props = [prop_by_id[pid] for pid in cprops if pid in prop_by_id and (prop_by_id[pid].get("quantifiers") or {}).get("scope") in ("bounded", "witness")]
            if bounded_props and UNIVERSAL_RE.search(c.get("statement", "") or ""):
                add("UNSUPPORTED_CLAIM", f"active claim {cid} uses unbounded wording while depending on bounded properties", cid)
            non_ob_props = [prop_by_id.get(pid) for pid in cprops]
            if not cobs and not all(p and p.get("kind") in {"ambiguity", "implementation-conformance", "reference-oracle-self-test"} for p in non_ob_props):
                add("UNSUPPORTED_CLAIM", f"active claim {cid} owns no obligations", cid)

    # ---- Phase 5 security claim and Tamarin registry validation ----
    tamarin_doc = docs.get("tamarin")
    if tamarin_doc is None and claim_doc.get("security_claims"):
        add("SECURITY_TAMARIN_MISSING", "security_claims require spec/tamarin.yaml")
    if tamarin_doc is not None:
        _, terr = tamarin_registry.validate_registry(root, tamarin_doc, file_texts=file_texts)
        for msg in terr:
            add("TAMARIN_REGISTRY", f"tamarin registry: {msg}")
    if claim_doc.get("security_claims") or tamarin_doc is not None:
        for e in security_claims.validate_security_claims(root, claim_doc, tamarin_doc, properties,
                                                        file_texts=file_texts):
            errors.append({"code": e["code"], "message": e["message"], "ref": e.get("ref")})
    sec_claims = claim_doc.get("security_claims") or []
    sec_disp = {}
    sec_status = {}
    for c in sec_claims:
        if isinstance(c, dict):
            d = c.get("disposition")
            s = c.get("status")
            if d:
                sec_disp[d] = sec_disp.get(d, 0) + 1
            if s:
                sec_status[s] = sec_status.get(s, 0) + 1
    tam_lemmas = 0
    if isinstance(tamarin_doc, dict):
        for t in tamarin_doc.get("theories") or []:
            if isinstance(t, dict):
                tam_lemmas += len(t.get("property_lemmas") or [])

    summary = {
        "obligations": len(obligations),
        "verified": sum(1 for o in obligations if o.get("disposition") == "verified"),
        "tested": sum(1 for o in obligations if o.get("disposition") == "tested"),
        "inherited": sum(1 for o in obligations if o.get("disposition") == "inherited"),
        "out_of_scope": sum(1 for o in obligations if o.get("disposition") == "out-of-scope"),
        "uncovered": sum(1 for o in obligations if o.get("disposition") == "uncovered"),
        "untriaged_normative": sum(1 for o in obligations if o.get("status") == "normative" and o.get("triage_status") != "triaged"),
        "properties": len(properties),
        "active_properties": sum(1 for p in properties if p.get("status") == "active"),
        "claims": len(claims),
        "active_claims": sum(1 for c in claims if c.get("status") == "active"),
        "mutants": len(mutants),
        "ambiguities": len(ambiguities),
        "negative_controls": len(negative_controls),
        "security_claims": len(sec_claims),
        "security_claim_dispositions": dict(sorted(sec_disp.items())),
        "security_claim_statuses": dict(sorted(sec_status.items())),
        "tamarin_lemmas": tam_lemmas,
    }
    return {"ok": not errors, "errors": errors, "warnings": warnings, "summary": summary}


def run_self_tests(root: Path, docs: dict):
    results = []

    def expect_reject(name: str, mutate, expected_code: str):
        d = copy.deepcopy(docs)
        texts = {}
        mutate(d, texts)
        res = validate_bundle(root, d, check_registry_drift=False, file_texts=texts)
        codes = {e["code"] for e in res["errors"]}
        msgs = " ".join(e["message"] for e in res["errors"])
        ok = (expected_code in codes or expected_code.lower() in msgs.lower())
        results.append({"test": name, "ok": ok, "expected": expected_code, "got_codes": sorted(codes)})

    def dangling_ob_prop(d, tx):
        for ob in d["obligations"]["obligations"]:
            if ob["disposition"] == "verified":
                ob["property_ids"].append("P-NON-EXISTENT-999")
                break
    expect_reject("dangling property in obligation", dangling_ob_prop, "DANGLING")

    def dangling_prop_ob(d, tx):
        d["properties"]["properties"][0]["owning_obligation_ids"].append("bogus#section@L1-L1/1")
    expect_reject("dangling obligation in property", dangling_prop_ob, "DANGLING")

    def unowned_property(d, tx):
        p = next(x for x in d["properties"]["properties"]
                 if x.get("observation") is not True and x.get("owning_obligation_ids"))
        p["owning_obligation_ids"] = []
    expect_reject("property with no obligation and no observation label", unowned_property, "UNOWNED_PROPERTY")

    def observation_without_note(d, tx):
        p = next(x for x in d["properties"]["properties"] if x.get("observation") is True)
        p.pop("observation_note", None)
    expect_reject("observation property missing note", observation_without_note, "SCHEMA")

    def dangling_claim_prop(d, tx):
        d["claims"]["claims"][0]["property_ids"].append("P-NON-EXISTENT-999")
    expect_reject("dangling property in claim", dangling_claim_prop, "DANGLING")

    def dangling_claim_ob(d, tx):
        d["claims"]["claims"][0]["obligation_ids"].append("bogus#section@L1-L1/1")
    expect_reject("dangling obligation in claim", dangling_claim_ob, "DANGLING")

    def tautology_prop(d, tx):
        p = d["properties"]["properties"][0]
        mod = p["property_module"]
        t = tx.get(mod) or (root / mod).read_text()
        t = t.rsplit("}", 1)[0] + "\n  val P_TAUT_TEST = s.clients.size() == s.clients.size()\n}\n"
        tx[mod] = t
        p["formal_predicate"] = "P_TAUT_TEST"
        p["witness_run"] = p.get("witness_run")
    expect_reject("identical comparison tautology", tautology_prop, "TAUTOLOGY")

    def forall_true_prop(d, tx):
        p = d["properties"]["properties"][0]
        mod = p["property_module"]
        base = tx.get(mod) or (root / mod).read_text()
        t = base.rsplit("}", 1)[0] + "\n  val P_TAUT_FORALL = s.clients.forall(c => true)\n}\n"
        tx[mod] = t
        p["formal_predicate"] = "P_TAUT_FORALL"
    expect_reject("forall true", forall_true_prop, "TRIVIAL_PROPERTY")

    def alias_prop(d, tx):
        p = d["properties"]["properties"][0]
        mod = p["property_module"]
        base = tx.get(mod) or (root / mod).read_text()
        t = base.rsplit("}", 1)[0] + "\n  val P_ALIAS_TEST = P_CONV_AGREE_01\n}\n"
        tx[mod] = t
        p["formal_predicate"] = "P_ALIAS_TEST"
    expect_reject("definitional alias", alias_prop, "TAUTOLOGY")

    def remove_conjunct_mutant(d, tx):
        p = next(x for x in d["properties"]["properties"]
                 if ec.is_quint_backed_property(x) and x.get("kind") == "safety"
                 and (x.get("expected_outcome") or "passed") == "passed")
        mod = p["property_module"]
        base = tx.get(mod) or (root / mod).read_text()
        t = base.rsplit("}", 1)[0] + "\n  val P_WEAKEN_REMOVE = s.clients.size() == s.clients.size()\n}\n"
        tx[mod] = t
        p["formal_predicate"] = "P_WEAKEN_REMOVE"
    expect_reject("property mutant remove conjunct/identical lhs rhs", remove_conjunct_mutant, "TAUTOLOGY")

    def flip_implication_mutant(d, tx):
        p = next(x for x in d["properties"]["properties"]
                 if ec.is_quint_backed_property(x) and x.get("kind") == "safety"
                 and (x.get("expected_outcome") or "passed") == "passed")
        mod = p["property_module"]
        base = tx.get(mod) or (root / mod).read_text()
        other = next(x for x in d["properties"]["properties"]
                     if ec.is_quint_backed_property(x) and x["property_id"] != p["property_id"])
        t = base.rsplit("}", 1)[0] + "\n  val P_WEAKEN_FLIP = " + other["formal_predicate"] + "\n}\n"
        tx[mod] = t
        p["formal_predicate"] = "P_WEAKEN_FLIP"
    expect_reject("property mutant flip implication to definitional alias", flip_implication_mutant, "TAUTOLOGY")

    def forall_to_exists_mutant(d, tx):
        p = next(x for x in d["properties"]["properties"]
                 if ec.is_quint_backed_property(x) and x.get("kind") == "safety"
                 and (x.get("expected_outcome") or "passed") == "passed")
        mod = p["property_module"]
        base = tx.get(mod) or (root / mod).read_text()
        t = base.rsplit("}", 1)[0] + "\n  val P_WEAKEN_EXISTS = s.clients.exists(c => true)\n}\n"
        tx[mod] = t
        p["formal_predicate"] = "P_WEAKEN_EXISTS"
    expect_reject("property mutant forall replaced by existential", forall_to_exists_mutant, "TRIVIAL_PROPERTY")

    def source_epoch_to_fork_mutant(d, tx):
        p = next(x for x in d["properties"]["properties"] if x["property_id"] == "P-CONV-SOURCE-EPOCH-01")
        mod = p["property_module"]
        base = tx.get(mod) or (root / mod).read_text()
        # Replace every source_epoch occurrence in the module text so the
        # source_epoch property body no longer references source_epoch.
        if "source_epoch" not in base:
            raise AssertionError("base module text lacks source_epoch for mutation")
        base = base.replace("source_epoch", "fork_epoch")
        tx[mod] = base
        # mark mutated in-memory text only; validator uses file_texts override
    expect_reject("property mutant source_epoch replaced by fork_epoch", source_epoch_to_fork_mutant, "PROPERTY_MUTANT")

    def static_prop(d, tx):
        p = d["properties"]["properties"][0]
        mod = p["property_module"]
        base = tx.get(mod) or (root / mod).read_text()
        t = base.rsplit("}", 1)[0] + "\n  val P_STATIC_TEST = Map() == Map()\n}\n"
        tx[mod] = t
        p["formal_predicate"] = "P_STATIC_TEST"
    expect_reject("static map property", static_prop, "STATIC_PROPERTY")

    def liveness_fixture(d):
        """Return a Quint-checked liveness property fixture for triviality,
        missing-fairness and unfair-negative-control self-tests. It always
        derives from a Quint safety property so the TLC liveness registry is
        never mutated in place."""
        props = d["properties"]["properties"]
        base = next(x for x in props if x.get("checker") == "apalache"
                    and x.get("kind") == "safety"
                    and (x.get("expected_outcome") or "passed") == "passed")
        p = copy.deepcopy(base)
        p["property_id"] = "P-SELFTEST-LIVENESS"
        p["kind"] = "liveness"
        p["status"] = "draft"
        p["fairness_premise"] = "weak fairness premise (self-test fixture)"
        p["liveness_observation"] = p.get("formal_predicate")
        p["owning_obligation_ids"] = []
        p["observation"] = True
        p["observation_note"] = "self-test liveness fixture"
        props.append(p)
        return p

    def trivial_liveness(d, tx):
        p = liveness_fixture(d)
        mod = p["property_module"]
        base = tx.get(mod) or (root / mod).read_text()
        t = base.rsplit("}", 1)[0] + "\n  val P_LIVE_TRIVIAL = eventually(true)\n}\n"
        tx[mod] = t
        p["formal_predicate"] = "P_LIVE_TRIVIAL"
    expect_reject("trivial liveness", trivial_liveness, "TRIVIAL_LIVENESS")

    def missing_fairness(d, tx):
        p = liveness_fixture(d)
        p["fairness_premise"] = ""
    expect_reject("liveness missing fairness premise", missing_fairness, "TRIVIAL_LIVENESS")

    def unfair_nc(d, tx):
        p = liveness_fixture(d)
        for m in d["mutants"]["mutants"]:
            if m["mutant_id"] == p["negative_control"]:
                m["mutation"] = "irrelevant change"
                m["expected_counterexample_class"] = "irrelevant class"
    expect_reject("liveness unfair negative control missing", unfair_nc, "TRIVIAL_LIVENESS")

    def tlc_live_prop(d):
        return next(x for x in d["properties"]["properties"]
                    if x.get("checker") == "tlc" and x.get("kind") == "liveness")

    def tlc_missing_fairness(d, tx):
        p = tlc_live_prop(d)
        mod = p["property_module"]
        base = tx.get(mod) or (root / mod).read_text()
        tx[mod] = base.replace("WF_vars(", "WF_disabled(")
    expect_reject("tlc liveness missing weak fairness", tlc_missing_fairness, "LIVENESS_CONFIG")

    def tlc_unfair_property_missing(d, tx):
        p = tlc_live_prop(d)
        cfg_rel = p["unfair_config"]
        base = tx.get(cfg_rel) or (root / cfg_rel).read_text()
        lines = [ln for ln in base.splitlines() if not ln.strip().startswith("PROPERTY ")]
        tx[cfg_rel] = "\n".join(lines) + "\n"
    expect_reject("tlc liveness unfair config missing property list", tlc_unfair_property_missing, "LIVENESS_CONFIG")

    def tlc_wrong_scope(d, tx):
        p = tlc_live_prop(d)
        p["quantifiers"]["scope"] = "proof"
    expect_reject("tlc liveness with proof scope rejected", tlc_wrong_scope, "SCHEMA")

    def sim_claims_quint(d, tx):
        p = next(x for x in d["properties"]["properties"]
                 if ec.is_quint_backed_property(x) and x.get("status") == "active"
                 and (x.get("expected_outcome") or "passed") == "passed")
        p["checker"] = "quint"
        p["quantifiers"]["scope"] = "witness"
    expect_reject("simulation-backed property claiming quint witness rejected", sim_claims_quint, "EVIDENCE_CLASS_CLAIM")

    def apalache_proof_scope(d, tx):
        p = next(x for x in d["properties"]["properties"]
                 if x.get("checker") == "apalache" and x.get("status") == "active")
        p["quantifiers"]["scope"] = "proof"
    expect_reject("apalache property claiming proof scope rejected", apalache_proof_scope, "EVIDENCE_CLASS_CLAIM")

    def tlc_bounded_passed(d, tx):
        p = next(x for x in d["properties"]["properties"]
                 if x.get("checker") == "tlc" and x.get("kind") != "liveness")
        p["expected_outcome"] = "passed"
    expect_reject("tlc bounded finding claiming expected pass rejected", tlc_bounded_passed, "EVIDENCE_CLASS_CLAIM")

    def lean_missing_meta(d, tx):
        p = next(x for x in d["properties"]["properties"] if x.get("checker") == "lean")
        d["lean_proofs"]["proofs"] = [r for r in d["lean_proofs"]["proofs"]
                                      if r.get("property_id") != p["property_id"]]
    expect_reject("checker lean property missing lean-proofs metadata rejected", lean_missing_meta, "LEAN_PROOF_METADATA")

    def lean_extra_meta(d, tx):
        rec = copy.deepcopy(d["lean_proofs"]["proofs"][0])
        rec["property_id"] = "P-LEAN-EXTRA-01"
        d["lean_proofs"]["proofs"].append(rec)
    expect_reject("stale lean-proofs entry without checker lean property rejected", lean_extra_meta, "LEAN_PROOF_METADATA")

    def modelcheck_bounds_tamper(d, tx):
        d["modelcheck"]["defaults"]["max_steps"] = 3
    expect_reject("modelcheck config max_steps tamper rejected", modelcheck_bounds_tamper, "MODELCHECK_CONFIG")

    def core_safety_unknown_property(d, tx):
        d["core_safety"]["core_safety"][0]["property_ids"] = ["P-NON-EXISTENT-999"]
    expect_reject("core safety bullet with unknown property rejected", core_safety_unknown_property, "CORE_SAFETY")

    def core_safety_unknown_theorem(d, tx):
        rec = next(x for x in d["core_safety"]["core_safety"] if x.get("supporting_theorems"))
        rec["supporting_theorems"][0]["theorem"] = "NoSuchSupportedTheorem"
    expect_reject("core safety bullet with missing supporting theorem rejected", core_safety_unknown_theorem, "CORE_SAFETY")

    def core_safety_weak_class(d, tx):
        # an item claiming proof whose property is downgraded must state why it is unsatisfied
        rec = next(x for x in d["core_safety"]["core_safety"] if "unsatisfied_reason" not in x)
        pid = rec["property_ids"][0]
        prop = next(x for x in d["properties"]["properties"] if x["property_id"] == pid)
        prop["checker"] = "apalache"
        prop["quantifiers"]["scope"] = "bounded"
        prop.pop("inductive_invariant", None)
        d["lean_proofs"]["proofs"] = [r for r in d["lean_proofs"]["proofs"]
                                      if r.get("property_id") != pid]
    expect_reject("core safety property downgraded from proof class without unsatisfied_reason rejected",
                  core_safety_weak_class, "CORE_SAFETY")

    def core_safety_stale_reason(d, tx):
        rec = next(x for x in d["core_safety"]["core_safety"] if "unsatisfied_reason" not in x)
        rec["unsatisfied_reason"] = "stale reason on an item whose properties all claim proof"
    expect_reject("core safety unsatisfied_reason on a proof-claiming item rejected", core_safety_stale_reason, "CORE_SAFETY")

    def inductive_missing_ind(d, tx):
        prop = next(x for x in d["properties"]["properties"] if x.get("checker") == "apalache-inductive")
        prop["inductive_invariant"] = "IND_NO_SUCH_INVARIANT"
    expect_reject("apalache-inductive property naming an undefined IND val rejected", inductive_missing_ind, "DANGLING")

    def inductive_wrong_scope(d, tx):
        prop = next(x for x in d["properties"]["properties"] if x.get("checker") == "apalache-inductive")
        prop["quantifiers"]["scope"] = "bounded"
    expect_reject("apalache-inductive property with bounded scope rejected", inductive_wrong_scope, "SCHEMA")

    def unsupported_claim(d, tx):
        c = next(x for x in d["claims"]["claims"] if x["status"] == "active")
        draft_prop = next(p["property_id"] for p in d["properties"]["properties"] if p["status"] == "draft")
        c["property_ids"].append(draft_prop)
    expect_reject("active claim references draft property", unsupported_claim, "UNSUPPORTED_CLAIM")

    def unresolved_ambiguity_claim(d, tx):
        c = next(x for x in d["claims"]["claims"] if x["status"] == "active")
        amb = next(a for a in d["ambiguities"]["ambiguities"] if a["resolution_status"] == "unresolved")
        c["property_ids"].append(amb["property_id"])
    expect_reject("active claim references unresolved ambiguity", unresolved_ambiguity_claim, "UNSUPPORTED_CLAIM")

    def universal_claim(d, tx):
        c = next(x for x in d["claims"]["claims"] if x["status"] == "active")
        c["statement"] = "For all schedules and unbounded epochs this always holds."
    expect_reject("unbounded wording on bounded claim", universal_claim, "UNSUPPORTED_CLAIM")

    def missing_nc(d, tx):
        p = next(x for x in d["properties"]["properties"]
                 if ec.is_quint_backed_property(x) and x["status"] == "active"
                 and (x.get("expected_outcome") or "passed") == "passed")
        p["negative_control"] = "MUT-DOES-NOT-EXIST"
    expect_reject("missing negative control", missing_nc, "NEGATIVE_CONTROL")

    def missing_mutant(d, tx):
        d["mutants"]["mutants"][0]["expected_violating_property"] = "P-NON-EXISTENT-999"
    expect_reject("mutant references unknown property", missing_mutant, "DANGLING")

    def sec_bad_citation_path(d, tx):
        c = d["claims"]["security_claims"][0]
        c["citation"]["path"] = "foundation/not-a-phase5-doc.md"
    expect_reject("security claim invalid citation path", sec_bad_citation_path, "SECURITY_CITATION")

    def sec_bad_citation_range(d, tx):
        c = d["claims"]["security_claims"][0]
        c["citation"]["line_range"] = [0, 999999]
    expect_reject("security claim citation range out of bounds", sec_bad_citation_range, "SECURITY_CITATION")

    def sec_bad_status(d, tx):
        c = next(x for x in d["claims"]["security_claims"] if x["status"] == "active")
        c["status"] = "draft"
    expect_reject("security claim status mismatches upstream doc status", sec_bad_status, "SECURITY_CLAIM_STATUS")

    def sec_unknown_tamarin(d, tx):
        c = next(x for x in d["claims"]["security_claims"] if x["disposition"] == "tamarin")
        c["tamarin_lemma_ids"] = ["T-NON-EXISTENT-999"]
    expect_reject("security claim tamarin disposition unknown lemma", sec_unknown_tamarin, "SECURITY_TAMARIN_LINKS")

    def sec_inherit_missing_prop(d, tx):
        c = next(x for x in d["claims"]["security_claims"] if x["disposition"] == "inherit-mls")
        c["inherit_mls"]["mls_use_evidence"]["property_ids"] = ["P-NON-EXISTENT-999"]
    expect_reject("security claim inherit-mls missing evidence property", sec_inherit_missing_prop, "SECURITY_INHERIT_EVIDENCE")

    def sec_oos_missing_reason(d, tx):
        c = next(x for x in d["claims"]["security_claims"] if x["disposition"] == "out-of-scope")
        c.pop("reason", None)
    expect_reject("security claim out-of-scope without reason", sec_oos_missing_reason, "SECURITY_OUT_OF_SCOPE")

    def sec_registry_claim_mismatch(d, tx):
        t = d["tamarin"]["theories"][0]["property_lemmas"][0]
        t["claim_ids"] = t["claim_ids"] + ["SEC-NON-EXISTENT"]
    expect_reject("tamarin lemma claim_ids mismatch", sec_registry_claim_mismatch, "SECURITY_TAMARIN_LINKS")

    def sec_registry_bad_options(d, tx):
        d["tamarin"]["theories"][0]["property_options"] = ["--bound=5"]
    expect_reject("tamarin property_options bounded tamper", sec_registry_bad_options, "TAMARIN_REGISTRY")

    def sec_registry_unregistered_lemma(d, tx):
        t = d["tamarin"]["theories"][0]
        t["property_lemmas"][0]["claim_ids"] = []
    expect_reject("tamarin lemma with empty claim_ids rejected", sec_registry_unregistered_lemma, "TAMARIN_REGISTRY")

    def sec_bad_disposition(d, tx):
        c = d["claims"]["security_claims"][0]
        c["disposition"] = "verified"
    expect_reject("security claim invalid disposition rejected", sec_bad_disposition, "SCHEMA")

    def drift_ob(d, tx):
        ob = d["obligations"]["obligations"][0]
        ob["requirement"] = ob["requirement"] + " TAMPERED"
    # drift test needs registry drift enabled
    d = copy.deepcopy(docs)
    drift_ob(d, {})
    res = validate_bundle(root, d, check_registry_drift=True)
    ok = any(e["code"] == "REGISTRY_DRIFT" for e in res["errors"])
    results.append({"test": "obligation text drift", "ok": ok, "expected": "REGISTRY_DRIFT", "got_codes": sorted({e['code'] for e in res['errors']})})

    ok_all = all(r["ok"] for r in results)
    return {"ok": ok_all, "tests": results}


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--root", default=str(ROOT))
    args = ap.parse_args(argv)
    root = Path(args.root)
    docs = load_docs(root)
    if args.self_test:
        res = run_self_tests(root, docs)
        if args.json:
            print(json.dumps(res, indent=2, sort_keys=True))
        else:
            for t in res["tests"]:
                print(("PASS" if t["ok"] else "FAIL"), t["test"], "expected", t["expected"], "got", t["got_codes"])
            print("SELF_TEST_OK" if res["ok"] else "SELF_TEST_FAILED")
        return 0 if res["ok"] else 1
    res = validate_bundle(root, docs)
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({"ok": res["ok"], "summary": res["summary"], "error_count": len(res["errors"])}, sort_keys=True))
        for e in res["errors"][:80]:
            print(f"{e['code']}: {e['message']}" + (f" [{e['ref']}]" if e.get("ref") else ""))
        if len(res["errors"]) > 80:
            print(f"... {len(res['errors']) - 80} more errors")
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
