#!/usr/bin/env python3
"""Generate the structured evaluation report and Markdown summary from
structured check results. Read-only with respect to the source tree.

Claims, evidence classes and outcomes are derived from executed check results;
nothing in this report is hand-attested."""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402
import evidence_classes as ec  # noqa: E402

ASSURANCE_EVIDENCE_CLASSES = ec.ASSURANCE_EVIDENCE_CLASSES

NON_CLAIMS = [
    "Per-property Quint trace-witness manifests execute one hand-written trace witness and evaluate the predicate at that trace's final state; a passing witness is trace-witness evidence, not model checking and not assurance by itself. Bounded, proof and liveness evidence is supplied by CHECK-BOUNDED-MODELCHECK, CHECK-LEAN-PROOFS and CHECK-LIVENESS and cross-validated against each property's claimed evidence class; missing or mismatched tool evidence downgrades the effective class to unverified.",
    "CHECK-INVARIANTS runs quotient 'quint run --invariant' bounded random simulation over each model's step relation (finite sample/step budget, deterministic seed). No violation found is bounded-simulation-invariant evidence, not an exhaustive or universal proof, and it does not count as assurance.",
    "TLA+ under tla/generated is compile-checked for drift against protocol/*.qnt (CHECK-TLA-DRIFT). Legacy hand-written M1-M4 TLC/Apalache configurations under tla/cfg/M* are retired and are not evidence. CHECK-BOUNDED-MODELCHECK runs bounded Apalache on Quint and TLC focused finding wrappers declared in tla/cfg/modelcheck.yaml; bounded results carry no universal claim and are not unbounded proofs. CHECK-LIVENESS runs paired fair/unfair TLC liveness on compiled TLA+ declared in tla/cfg/liveness.yaml over finite declared slices; the properties are conditional on explicit fairness premises, the unfair controls must produce temporal counterexamples, and these finite-slice observations are not unbounded liveness proofs and do not count as assurance.",
    "The reference-oracle self-test validates the repository's reference oracle and adapter classification contracts against generated traces and is not implementation conformance evidence. The Phase 6 standalone Rust rule port is built offline from repository sources derived from the MDK adapter lineage, replays the tested-obligation corpus and is checked against the oracle; it does not link MDK/OpenMLS crate internals or exercise the MDK production engines, and no Android/iOS/TypeScript implementation is exercised.",
    "Evidence bundles use self-consistent SHA-256 hashes only; they are not digitally signed. Re-execution (verify-all/verify-evidence and release-bundle --check default) is the integrity defence against a fully consistent rewrite.",
    "Lean results carry explicit assumptions and are checked in the active CHECK-LEAN-PROOFS pipeline. Tamarin results are checked by the active CHECK-TAMARIN and CHECK-TAMARIN-MUTANTS pipeline under explicit symbolic Dolev-Yao idealizations (ideal signatures, hashing, encryption and DH); they establish symbolic properties only, every property lemma requires verified paired exists-trace executability, and computational, post-quantum and metadata-privacy security remain outside scope unless separately specified and proved.",
    "Draft features remain labeled draft; their tests and models are not counted as active normative assurance.",
    "Obligations dispositioned uncovered or out-of-scope are not counted as assurance; agent triage records are unreviewed by a human maintainer and are reported separately.",
    "Falsified properties are architectural/implementation findings reported as defects, not hidden assurance.",
]


def _safe(name: str) -> str:
    return "".join(ch if ch.isalnum() or ch in "-_." else "_" for ch in name)


def load_yaml(path: Path):
    return yaml.safe_load(path.read_text(encoding="utf-8"))


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def evidence_class_for_property(p: dict) -> str:
    """Return the claimed evidence class for a property definition.

    The effective class is computed separately in build_report and is
    downgraded to `unverified` unless executed tool evidence matches.
    """
    return ec.claimed_evidence_class(p)


def _read_manifest_checks(bundle: Path):
    checks_dir = bundle / "checks"
    out = {}
    if not checks_dir.exists():
        return out
    for p in sorted(checks_dir.glob("*.json")):
        m = load_json(p)
        cid = m.get("check_or_property_id") or p.stem
        out[cid] = m
    return out


def _read_result(bundle: Path, manifest: dict):
    art = (manifest.get("artifacts") or {}).get("result")
    if not art:
        return None
    p = bundle / art["path"]
    if not p.is_file():
        return None
    try:
        return load_json(p)
    except Exception:
        return None

def _model_checking_section(bundle: Path, manifests: dict):
    """Compatibility shim: legacy TLC/Apalache/liveness are retired and are not
    presented as evidence. The active pipeline reports TLA drift and bounded
    invariant simulation instead."""
    return None


def _bounded_simulation_section(bundle: Path, manifests: dict):
    m = manifests.get("CHECK-INVARIANTS")
    if not m:
        return None
    res = _read_result(bundle, m) or {}
    details = res.get("details") if isinstance(res.get("details"), dict) else {}
    return {
        "check_id": "CHECK-INVARIANTS",
        "outcome": (m.get("result") or {}).get("outcome"),
        "expected_outcome": (m.get("result") or {}).get("expected_outcome"),
        "evidence_class": details.get("evidence_class") or "bounded-simulation-invariant",
        "checker": details.get("checker"),
        "exhaustive": bool((details.get("bounds") or {}).get("exhaustive", False)),
        "universal_claim": bool((details.get("bounds") or {}).get("universal_claim", False)),
        "bounds": details.get("bounds") or {},
        "property_count": details.get("property_count"),
        "outcome_counts": details.get("outcome_counts") or {},
        "violations_expected": details.get("violations_expected") or [],
        "violations_unexpected": details.get("violations_unexpected") or [],
        "expected_outcome_mismatches": details.get("expected_outcome_mismatches") or [],
        "errors": details.get("errors") or [],
        "results": details.get("results") or {},
    }


def _liveness_section(bundle: Path, manifests: dict):
    m = manifests.get("CHECK-LIVENESS")
    if not m:
        return None
    res = _read_result(bundle, m) or {}
    details = res.get("details") if isinstance(res.get("details"), dict) else {}
    rows = {}
    for cname, crec in sorted((details.get("cases") or {}).items()):
        if not isinstance(crec, dict):
            continue
        for prec in crec.get("properties") or []:
            if not isinstance(prec, dict):
                continue
            rows[prec.get("property_id")] = {
                "case": cname,
                "name": prec.get("name"),
                "formal_predicate": prec.get("formal_predicate"),
                "outcome": prec.get("outcome"),
                "expected_outcome": prec.get("expected_outcome"),
                "tool": prec.get("tool"),
                "version": prec.get("version"),
                "model": prec.get("model"),
                "property_module": prec.get("property_module"),
                "config": prec.get("config"),
                "unfair_config": prec.get("unfair_config"),
                "fair": prec.get("fair"),
                "unfair": prec.get("unfair"),
                "fairness_premise": crec.get("fairness_premise"),
                "assumption": crec.get("assumption"),
                "invariant": crec.get("invariant"),
                "soundness_note": crec.get("soundness_note"),
            }
    return {
        "check_id": "CHECK-LIVENESS",
        "outcome": (m.get("result") or {}).get("outcome"),
        "expected_outcome": (m.get("result") or {}).get("expected_outcome"),
        "checker": details.get("checker"),
        "universal_claim": details.get("universal_claim"),
        "bounded_evidence": details.get("bounded_evidence"),
        "config": details.get("config"),
        "tools": details.get("tools") or {},
        "property_count": details.get("property_count"),
        "summary": details.get("summary") or {},
        "errors": details.get("errors") or [],
        "results": rows,
    }


def _bounded_modelcheck_section(bundle: Path, manifests: dict):
    m = manifests.get("CHECK-BOUNDED-MODELCHECK")
    if not m:
        return None
    res = _read_result(bundle, m) or {}
    details = res.get("details") if isinstance(res.get("details"), dict) else {}
    results = details.get("results") if isinstance(details.get("results"), dict) else {}
    rows = {}
    for pid, r in sorted(results.items()):
        if not isinstance(r, dict):
            continue
        rows[pid] = {
            "tool": r.get("tool"),
            "version": r.get("version"),
            "outcome": r.get("outcome"),
            "expected_outcome": r.get("expected_outcome"),
            "result": r.get("result"),
            "model": r.get("model"),
            "property_module": r.get("property_module"),
            "formal_predicate": r.get("formal_predicate"),
            "bound": r.get("bound"),
            "wall_time": r.get("wall_time"),
        }
    return {
        "check_id": "CHECK-BOUNDED-MODELCHECK",
        "outcome": (m.get("result") or {}).get("outcome"),
        "expected_outcome": (m.get("result") or {}).get("expected_outcome"),
        "checker": details.get("checker"),
        "universal_claim": details.get("universal_claim"),
        "bounded_evidence": details.get("bounded_evidence"),
        "config": details.get("config"),
        "tools": details.get("tools") or {},
        "models": details.get("models") or {},
        "property_count": details.get("property_count"),
        "outcome_counts": details.get("outcome_counts") or {},
        "expected_outcome_mismatches": details.get("expected_outcome_mismatches") or [],
        "errors": details.get("errors") or [],
        "results": rows,
    }


def _lean_proofs_section(bundle: Path, manifests: dict):
    m = manifests.get("CHECK-LEAN-PROOFS")
    if not m:
        return None
    res = _read_result(bundle, m) or {}
    details = res.get("details") if isinstance(res.get("details"), dict) else {}
    results = details.get("results") if isinstance(details.get("results"), dict) else {}
    rows = {}
    for pid, rec in sorted(results.items()):
        if not isinstance(rec, dict):
            continue
        rows[pid] = {
            "theorem": rec.get("theorem"),
            "file": rec.get("file"),
            "outcome": rec.get("outcome"),
            "kernel_check": rec.get("kernel_check"),
            "axioms": rec.get("axioms") or [],
            "assumptions": rec.get("assumptions"),
            "upstream_citations": rec.get("upstream_citations") or [],
        }
    return {
        "check_id": "CHECK-LEAN-PROOFS",
        "outcome": (m.get("result") or {}).get("outcome"),
        "expected_outcome": (m.get("result") or {}).get("expected_outcome"),
        "checker": details.get("checker"),
        "universal_claim": details.get("universal_claim"),
        "unbounded_proof": details.get("unbounded_proof"),
        "tools": details.get("tools") or {},
        "proof_count": details.get("proof_count"),
        "supporting_theorem_count": details.get("supporting_theorem_count"),
        "supporting_theorems": details.get("supporting_theorems") or {},
        "errors": details.get("errors") or [],
        "results": rows,
    }


def _tamarin_section(bundle: Path, manifests: dict):
    m = manifests.get("CHECK-TAMARIN")
    if not m:
        return None
    res = _read_result(bundle, m) or {}
    details = res.get("details") if isinstance(res.get("details"), dict) else {}
    results = details.get("results") if isinstance(details.get("results"), dict) else {}
    rows = {}
    for lid, rec in sorted(results.items()):
        if not isinstance(rec, dict):
            continue
        rows[lid] = {
            "lemma_id": rec.get("lemma_id"),
            "theory": rec.get("theory"),
            "lemma": rec.get("lemma"),
            "kind": rec.get("kind"),
            "outcome": rec.get("outcome"),
            "executability": rec.get("executability") or [],
            "executability_ok": rec.get("executability_ok"),
            "mutant": rec.get("mutant"),
            "mutant_options": rec.get("mutant_options") or [],
            "description": rec.get("description"),
            "claim_ids": rec.get("claim_ids") or [],
        }
    return {
        "check_id": "CHECK-TAMARIN",
        "outcome": (m.get("result") or {}).get("outcome"),
        "expected_outcome": (m.get("result") or {}).get("expected_outcome"),
        "checker": details.get("checker"),
        "available": details.get("available"),
        "symbolic_model": details.get("symbolic_model"),
        "computational_security": details.get("computational_security"),
        "post_quantum_security": details.get("post_quantum_security"),
        "metadata_privacy": details.get("metadata_privacy"),
        "tool": details.get("tool") or {},
        "theory_count": details.get("theory_count"),
        "proof_count": details.get("proof_count"),
        "executability_count": details.get("executability_count"),
        "errors": details.get("errors") or [],
        "theories": details.get("theories") or [],
        "results": rows,
    }


def _tamarin_mutants_section(bundle: Path, manifests: dict):
    m = manifests.get("CHECK-TAMARIN-MUTANTS")
    if not m:
        return None
    res = _read_result(bundle, m) or {}
    details = res.get("details") if isinstance(res.get("details"), dict) else {}
    rows = {}
    for lid, rec in sorted((details.get("mutants") or {}).items()):
        if not isinstance(rec, dict):
            continue
        rows[lid] = {
            "lemma_id": rec.get("lemma_id"),
            "theory": rec.get("theory"),
            "mutant": rec.get("mutant"),
            "lemma": rec.get("lemma"),
            "options": rec.get("options") or [],
            "outcome": rec.get("outcome"),
            "killed": rec.get("killed"),
            "reasons": rec.get("reasons") or [],
        }
    return {
        "check_id": "CHECK-TAMARIN-MUTANTS",
        "outcome": (m.get("result") or {}).get("outcome"),
        "expected_outcome": (m.get("result") or {}).get("expected_outcome"),
        "checker": details.get("checker"),
        "available": details.get("available"),
        "tool": details.get("tool") or {},
        "total": details.get("total"),
        "killed": details.get("killed"),
        "survived": details.get("survived") or [],
        "inconclusive": details.get("inconclusive") or [],
        "errors": details.get("errors") or [],
        "mutants": rows,
    }


def _tla_generation_section(bundle: Path, manifests: dict):
    m = manifests.get("CHECK-TLA-DRIFT")
    if not m:
        return None
    res = _read_result(bundle, m) or {}
    details = res.get("details") if isinstance(res.get("details"), dict) else {}
    models = details.get("models") if isinstance(details.get("models"), dict) else {}
    rows = {}
    for name, md in sorted(models.items()):
        if not isinstance(md, dict):
            continue
        rows[name] = {
            "model": md.get("model"),
            "generated_tla": md.get("generated_tla"),
            "compiled": md.get("compiled"),
            "drift": md.get("drift"),
            "source_sha256": md.get("source_sha256"),
            "compiled_sha256": md.get("compiled_sha256"),
            "committed_sha256": md.get("committed_sha256"),
        }
    return {
        "check_id": "CHECK-TLA-DRIFT",
        "outcome": (m.get("result") or {}).get("outcome"),
        "expected_outcome": (m.get("result") or {}).get("expected_outcome"),
        "checker": details.get("checker"),
        "model_count": details.get("model_count"),
        "tla_generated_count": details.get("tla_generated_count"),
        "errors": details.get("errors") or [],
        "legacy_modelchecking_status": "retired-not-evidence",
        "models": rows,
    }

def _core_safety_section(root: Path, prop_reports: dict, lean_proofs):
    path = Path(root) / "spec" / "core-safety.yaml"
    if not path.is_file():
        return None
    doc = load_yaml(path) or {}
    lp_sup = (lean_proofs or {}).get("supporting_theorems") or {}
    bullets = []
    for rec in doc.get("core_safety") or []:
        if not isinstance(rec, dict):
            continue
        pids = list(rec.get("property_ids") or [])
        prop_rows = []
        ok = bool(pids)
        for pid in pids:
            pr = prop_reports.get(pid) or {}
            eff = pr.get("evidence_class")
            outcome = pr.get("outcome")
            status = pr.get("status")
            proved = status == "active" and outcome == "passed" and eff in ec.CORE_SAFETY_PROOF_CLASSES
            prop_rows.append({
                "property_id": pid,
                "status": status,
                "claimed_evidence_class": pr.get("claimed_evidence_class"),
                "effective_evidence_class": eff,
                "outcome": outcome,
                "proved": proved,
            })
            ok = ok and proved
        sup_rows = []
        for st in rec.get("supporting_theorems") or []:
            if not isinstance(st, dict):
                continue
            thm = st.get("theorem")
            row = lp_sup.get(thm) if isinstance(lp_sup, dict) else None
            row_ok = (isinstance(row, dict) and row.get("outcome") == "passed"
                      and row.get("kernel_check") == "passed")
            sup_rows.append({
                "theorem": thm,
                "file": st.get("file"),
                "outcome": row.get("outcome") if isinstance(row, dict) else "missing",
                "kernel_check": row.get("kernel_check") if isinstance(row, dict) else "missing",
                "axioms": row.get("axioms") if isinstance(row, dict) else [],
                "proved": row_ok,
            })
            ok = ok and row_ok
        bullets.append({
            "id": rec.get("id"),
            "requirement": rec.get("requirement"),
            "property_ids": pids,
            "properties": prop_rows,
            "supporting_theorems": sup_rows,
            "status": "satisfied" if ok else "not_satisfied",
            "unsatisfied_reason": rec.get("unsatisfied_reason"),
            "upstream_citations": rec.get("upstream_citations") or [],
        })
    satisfied = sorted(b["id"] for b in bullets if b["status"] == "satisfied")
    unsatisfied = sorted(b["id"] for b in bullets if b["status"] != "satisfied")
    return {
        "schema_version": doc.get("schema_version"),
        "checker": "core-safety-mapping",
        "evidence_source": "lean-kernel-axiom-check",
        "bullets": bullets,
        "summary": {"total": len(bullets), "satisfied": len(satisfied),
                    "satisfied_ids": satisfied, "unsatisfied_ids": unsatisfied},
    }


def build_report(root: Path = ROOT, bundle: Path | None = None, baseline: dict | None = None, toolchain_digest: str | None = None):
    root = Path(root)
    bundle = Path(bundle) if bundle else root / "evaluation"
    spec = root / "spec"
    ob_doc = load_yaml(spec / "obligations.yaml")
    prop_doc = load_yaml(spec / "properties.yaml")
    claim_doc = load_yaml(spec / "claims.yaml")
    amb_doc = load_yaml(spec / "ambiguities.yaml")
    obligations = ob_doc.get("obligations") or []
    properties = prop_doc.get("properties") or []
    claims = claim_doc.get("claims") or []
    ambiguities = amb_doc.get("ambiguities") or []
    manifests = _read_manifest_checks(bundle)
    bundle_manifest = load_json(bundle / "manifest.json") if (bundle / "manifest.json").exists() else {}
    if baseline is None:
        baseline = bundle_manifest.get("baseline") or {"spec_commit": None, "spec_tree_digest": None, "clean_tree": False}
    if toolchain_digest is None:
        toolchain_digest = bundle_manifest.get("toolchain_digest")
    inv_manifest = manifests.get("CHECK-INVARIANTS")
    inv_wrapper = _read_result(bundle, inv_manifest) if inv_manifest else None
    inv_details = (inv_wrapper or {}).get("details") if isinstance(inv_wrapper, dict) else {}
    if not isinstance(inv_details, dict):
        inv_details = {}
    sim_results = inv_details.get("results") if isinstance(inv_details.get("results"), dict) else {}

    # ---- aggregate tool sections (cross-validated against claimed evidence classes) ----
    model_checking = None
    bounded_invariant_simulation = _bounded_simulation_section(bundle, manifests)
    bounded_modelcheck = _bounded_modelcheck_section(bundle, manifests)
    liveness = _liveness_section(bundle, manifests)
    lean_proofs = _lean_proofs_section(bundle, manifests)
    tamarin = _tamarin_section(bundle, manifests)
    tamarin_mutants = _tamarin_mutants_section(bundle, manifests)
    tla_generation = _tla_generation_section(bundle, manifests)
    bmc_rows = ((bounded_modelcheck or {}).get("results") or {})
    bmc_outcome = (bounded_modelcheck or {}).get("outcome")
    lean_rows = ((lean_proofs or {}).get("results") or {})
    lean_outcome = (lean_proofs or {}).get("outcome")
    live_rows = ((liveness or {}).get("results") or {})
    live_outcome = (liveness or {}).get("outcome")
    # CHECK-INDUCTIVE (scripts/inductive_checks.py): rows for apalache-inductive properties.
    ind_m = manifests.get("CHECK-INDUCTIVE") or {}
    ind_details = ((_read_result(bundle, ind_m) or {}).get("details") if ind_m else None) or {}
    ind_rows = ind_details.get("results") if isinstance(ind_details.get("results"), dict) else {}
    ind_outcome = (ind_m.get("result") or {}).get("outcome") if ind_m else None
    lean_meta = {}
    lp_path = spec / "lean-proofs.yaml"
    if lp_path.is_file():
        for rec in (load_yaml(lp_path) or {}).get("proofs") or []:
            if isinstance(rec, dict) and rec.get("property_id"):
                lean_meta[rec["property_id"]] = rec

    # ---- per-property outcomes derived from executed checks ----
    prop_reports = {}
    for p in properties:
        pid = p["property_id"]
        m = manifests.get(pid)
        if m:
            outcome = (m.get("result") or {}).get("outcome") or "uncovered"
            expected = (m.get("result") or {}).get("expected_outcome") or p.get("expected_outcome")
            failure_reason = (m.get("result") or {}).get("failure_reason")
            exit_code = (m.get("result") or {}).get("exit_code")
            ce = (m.get("artifacts") or {}).get("counterexample")
        else:
            outcome = "inconclusive"
            expected = p.get("expected_outcome")
            failure_reason = "missing check manifest"
            exit_code = None
            ce = None
        status = p.get("status")
        claimed_class = evidence_class_for_property(p)
        is_sim = ec.is_quint_backed_property(p)
        sim = sim_results.get(pid) if is_sim else None
        sim_outcome = (sim or {}).get("outcome") if is_sim else None
        sim_matches = (sim_outcome == p.get("expected_outcome")) if is_sim else None
        eff_class, eff_reasons = ec.effective_evidence_class(
            p,
            outcome=(outcome if m else None),
            expected=expected,
            bmc_row=bmc_rows.get(pid),
            lean_row=lean_rows.get(pid),
            live_row=live_rows.get(pid),
            bmc_outcome=bmc_outcome,
            lean_outcome=lean_outcome,
            live_outcome=live_outcome,
            lean_meta=lean_meta.get(pid),
            ind_row=ind_rows.get(pid),
            ind_outcome=ind_outcome,
        )
        prop_reports[pid] = {
            "property_id": pid,
            "title": p.get("title"),
            "kind": p.get("kind"),
            "checker": p.get("checker"),
            "status": status,
            "claimed_evidence_class": claimed_class,
            "evidence_class": eff_class,
            "evidence_unverified_reasons": eff_reasons,
            "simulation_evidence_class": "bounded-simulation-invariant" if is_sim else None,
            "simulation_outcome": sim_outcome,
            "simulation_expected_outcome": p.get("expected_outcome") if is_sim else None,
            "simulation_matches_expected": sim_matches,
            "simulation_summary": (sim or {}).get("summary") if is_sim else None,
            "bounded_modelcheck": bmc_rows.get(pid),
            "lean_proof": lean_rows.get(pid),
            "liveness": live_rows.get(pid),
            "outcome": outcome,
            "expected_outcome": expected,
            "expected_outcome_matched": outcome == expected,
            "exit_code": exit_code,
            "failure_reason": failure_reason,
            "owning_obligation_ids": sorted(p.get("owning_obligation_ids") or []),
            "assumptions": sorted(p.get("assumptions") or []),
            "bounds": p.get("bounds_and_abstraction") or {},
            "ambiguity_id": p.get("ambiguity_id"),
            "expected_falsification": p.get("expected_falsification"),
            "counterexample": ce,
            "replay_command": ("scripts/verify_all.py --mode verify --baseline "
                               + str(baseline.get("spec_commit")) + " --only " + pid + " --offline"),
            "counts_for_assurance": (status == "active" and outcome == "passed"
                                     and eff_class in ASSURANCE_EVIDENCE_CLASSES
                                     and (not is_sim or sim_matches is True)),
        }

    core_safety = _core_safety_section(root, prop_reports, lean_proofs)

    # ---- obligations by triage disposition (uncovered listed separately, never assurance) ----
    dispositions = ["verified", "tested", "inherited", "out-of-scope", "uncovered"]
    by_disp = {d: [o for o in obligations if o.get("disposition") == d] for d in dispositions}
    uncovered_obs = by_disp["uncovered"]
    triage_classes = ["state-machine", "crypto", "encoding", "interop", "advisory", "meta"]
    triage_class_counts = {tc: sum(1 for o in obligations if o.get("triage_class") == tc) for tc in triage_classes}
    normative_obligations = [o for o in obligations if o.get("status") == "normative"]
    draft_obligations = [o for o in obligations if o.get("status") == "draft"]
    norm_disp = {d: sum(1 for o in normative_obligations if o.get("disposition") == d) for d in dispositions}
    draft_disp = {d: sum(1 for o in draft_obligations if o.get("disposition") == d) for d in dispositions}
    normative_triage_classes = {tc: sum(1 for o in normative_obligations if o.get("triage_class") == tc)
                                for tc in triage_classes}
    ob_counts = {
        "total": len(obligations),
        "normative": len(normative_obligations),
        "draft": len(draft_obligations),
        "verified": len(by_disp["verified"]),
        "tested": len(by_disp["tested"]),
        "inherited": len(by_disp["inherited"]),
        "out_of_scope": len(by_disp["out-of-scope"]),
        "uncovered": len(uncovered_obs),
        "verified_normative": norm_disp["verified"],
        "tested_normative": norm_disp["tested"],
        "inherited_normative": norm_disp["inherited"],
        "out_of_scope_normative": norm_disp["out-of-scope"],
        "uncovered_normative": norm_disp["uncovered"],
        "verified_draft": draft_disp["verified"],
        "tested_draft": draft_disp["tested"],
        "inherited_draft": draft_disp["inherited"],
        "out_of_scope_draft": draft_disp["out-of-scope"],
        "uncovered_draft": draft_disp["uncovered"],
        "triaged_normative": sum(1 for o in normative_obligations if o.get("triage_status") == "triaged"),
        "untriaged_normative": sum(1 for o in normative_obligations if o.get("triage_status") != "triaged"),
        "verified_owned_by_property": sum(1 for o in by_disp["verified"] if o.get("property_ids")),
        "verified_unowned": sum(1 for o in by_disp["verified"] if not o.get("property_ids")),
        "reviewed_records": sum(1 for o in obligations if o.get("reviewed") is True),
        "agent_checked_records": sum(1 for o in obligations if o.get("agent_checked") is True),
        "triage_class_counts": triage_class_counts,
        "normative_dipositions": norm_disp,
        "draft_dispositions": draft_disp,
        "normative_triage_class_counts": normative_triage_classes,
        "disposition_by_document": {},
        "triage_class_by_document": {},
    }
    # Per-document coverage accounting (zero-verified documents are an explicit
    # scope limitation, not a mapping failure hidden in totals).
    doc_stats = {}
    for o in obligations:
        path = (o.get("source") or {}).get("path") or "<unknown>"
        st = doc_stats.setdefault(path, {
            "normative_total": 0, "draft_total": 0,
            "dispositions": {d: 0 for d in dispositions},
            "triage_classes": {tc: 0 for tc in triage_classes},
        })
        if o.get("status") == "draft":
            st["draft_total"] += 1
        else:
            st["normative_total"] += 1
        st["dispositions"][o.get("disposition")] = st["dispositions"].get(o.get("disposition"), 0) + 1
        if o.get("triage_class"):
            st["triage_classes"][o.get("triage_class")] = st["triage_classes"].get(o.get("triage_class"), 0) + 1
    ob_counts["disposition_by_document"] = {p: s["dispositions"] for p, s in sorted(doc_stats.items())}
    ob_counts["triage_class_by_document"] = {p: s["triage_classes"] for p, s in sorted(doc_stats.items())}
    zero_normative = {p: s["normative_total"] for p, s in sorted(doc_stats.items())
                      if s["normative_total"] > 0 and s["dispositions"].get("verified", 0) == 0}
    zero_draft = {p: s["draft_total"] for p, s in sorted(doc_stats.items())
                  if s["draft_total"] > 0}
    observation_properties = sorted(p["property_id"] for p in properties
                                   if p.get("observation") is True)
    props_without_obligations = sorted(p["property_id"] for p in properties
                                       if not (p.get("owning_obligation_ids") or [])
                                       and p.get("observation") is not True)
    bounds_doc = load_yaml(root / "tla" / "cfg" / "bounds.yaml") if (root / "tla" / "cfg" / "bounds.yaml").exists() else {}
    model_names = sorted((bounds_doc.get("models") or {}).keys())
    claimed_models = set()
    for p in properties:
        mrel = p.get("model") or ""
        if mrel.startswith("protocol/") and mrel.endswith(".qnt"):
            claimed_models.add(mrel[len("protocol/"):-len(".qnt")])
    unclaimed_models = sorted(m for m in model_names if m not in claimed_models)
    coverage = {
        "mapping_note": "Obligations are dispositioned from spec/obligations-triage.yaml. Agent triage records are reviewed=false, agent_checked=true and do not count as assurance; verified-class obligations still require exhaustive or better property evidence.",
        "verified_normative": ob_counts["verified_normative"],
        "tested_normative": ob_counts["tested_normative"],
        "inherited_normative": ob_counts["inherited_normative"],
        "out_of_scope_normative": ob_counts["out_of_scope_normative"],
        "uncovered_normative": ob_counts["uncovered_normative"],
        "uncovered_draft": ob_counts["uncovered_draft"],
        "triaged_normative": ob_counts["triaged_normative"],
        "untriaged_normative": ob_counts["untriaged_normative"],
        "verified_owned_by_property": ob_counts["verified_owned_by_property"],
        "verified_unowned": ob_counts["verified_unowned"],
        "normative_triage_class_counts": normative_triage_classes,
        "disposition_by_document": ob_counts["disposition_by_document"],
        "triage_class_by_document": ob_counts["triage_class_by_document"],
        "zero_coverage_normative_documents": zero_normative,
        "zero_coverage_draft_documents": zero_draft,
        "properties_with_no_obligations": props_without_obligations,
        "observation_properties": observation_properties,
        "unclaimed_models": unclaimed_models,
        "model_names": model_names,
    }
    uncovered = []
    for o in obligations:
        if o.get("disposition") == "uncovered":
            unc = o.get("uncovered") or {}
            uncovered.append({
                "obligation_id": o.get("obligation_id"),
                "status": o.get("status"),
                "evidence_class": "uncovered",
                "outcome": "uncovered",
                "reason": unc.get("reason"),
                "owner": unc.get("owner"),
                "blocker": unc.get("blocker"),
                "expiry": unc.get("expiry"),
                "source": (o.get("source") or {}).get("path"),
                "line_range": (o.get("source") or {}).get("line_range"),
            })
    uncovered.sort(key=lambda x: x["obligation_id"] or "")

    # ---- claims derived from property results ----
    claim_reports = {}
    for c in claims:
        cid = c["claim_id"]
        pids = list(c.get("property_ids") or [])
        pres = [prop_reports.get(pid) for pid in pids]
        outcomes = {pid: (prop_reports.get(pid, {}).get("outcome") if prop_reports.get(pid) else "inconclusive") for pid in pids}
        class_set = set()
        for pid in pids:
            if pid in prop_reports:
                class_set.add(prop_reports[pid]["evidence_class"])
                if prop_reports[pid].get("simulation_evidence_class"):
                    class_set.add(prop_reports[pid]["simulation_evidence_class"])
        classes = sorted(class_set)
        sim_bad = [pid for pid in pids if pid in prop_reports
                   and prop_reports[pid].get("simulation_evidence_class")
                   and prop_reports[pid].get("simulation_matches_expected") is not True]
        if any(o in ("failed", "inconclusive", "unsupported", "skipped", "uncovered") for o in outcomes.values()) or sim_bad:
            result = "not_passed"
        elif any(o == "falsified" for o in outcomes.values()):
            result = "falsified"
        elif pids and all(o == "passed" for o in outcomes.values()):
            result = "passed"
        else:
            result = "not_passed"
        # active claims also fail if they own any uncovered obligation (defense in depth)
        cobs = set(c.get("obligation_ids") or [])
        claim_uncovered = [o["obligation_id"] for o in uncovered if o["obligation_id"] in cobs]
        if claim_uncovered:
            result = "not_passed"
        prop_assurance_bad = []
        for pid in pids:
            pr = prop_reports.get(pid) or {}
            if not pr:
                prop_assurance_bad.append(f"{pid}: missing property")
            elif pr.get("status") != "active":
                prop_assurance_bad.append(f"{pid}: status {pr.get('status')}")
            elif pr.get("outcome") != "passed":
                prop_assurance_bad.append(f"{pid}: outcome {pr.get('outcome')}")
            elif pr.get("evidence_class") not in ASSURANCE_EVIDENCE_CLASSES:
                prop_assurance_bad.append(f"{pid}: effective class {pr.get('evidence_class')}")
            elif pr.get("simulation_evidence_class") and pr.get("simulation_matches_expected") is not True:
                prop_assurance_bad.append(
                    f"{pid}: simulation outcome {pr.get('simulation_outcome')} != expected {pr.get('simulation_expected_outcome')}"
                )
        active_assurance = (c.get("status") == "active" and result == "passed"
                            and bool(pids) and not prop_assurance_bad and not claim_uncovered)
        if active_assurance:
            assurance_reason = (
                "counted: active claim whose bound properties are all active, passed, "
                "simulation-consistent and backed by effective evidence classes "
                + ", ".join(sorted(ASSURANCE_EVIDENCE_CLASSES))
            )
        else:
            reasons = []
            if c.get("status") != "active":
                reasons.append(f"claim status {c.get('status')!r} is not active")
            if result != "passed":
                reasons.append(f"claim result is {result!r}")
            if not pids:
                reasons.append("claim binds no properties")
            if prop_assurance_bad:
                reasons.append("bound properties not assurance-backed: " + "; ".join(prop_assurance_bad))
            if claim_uncovered:
                reasons.append("claim owns uncovered obligations: " + ", ".join(claim_uncovered))
            assurance_reason = "not counted: " + "; ".join(reasons)
        claim_reports[cid] = {
            "claim_id": cid,
            "statement": c.get("statement"),
            "status": c.get("status"),
            "relationship": c.get("relationship"),
            "result_policy": c.get("result_policy"),
            "result": result,
            "counts_for_assurance": active_assurance,
            "assurance_reason": assurance_reason,
            "property_ids": pids,
            "property_outcomes": outcomes,
            "evidence_classes": classes,
            "obligation_ids": sorted(c.get("obligation_ids") or []),
            "assumption_ids": sorted(c.get("assumptions") or []),
            "uncovered_obligation_ids": claim_uncovered,
            "owner": c.get("owner"),
            "reviewer": c.get("reviewer"),
            "generated_result_ref": c.get("generated_result_ref"),
        }

    # ---- ambiguity probes ----
    amb_reports = {}
    for a in ambiguities:
        aid = a["ambiguity_id"]
        pid = a.get("property_id")
        pr = prop_reports.get(pid, {})
        m = manifests.get(pid)
        wrapper = _read_result(bundle, m) if m else None
        details = (wrapper or {}).get("details") if isinstance(wrapper, dict) else None
        probe = None
        if isinstance(details, dict):
            probes = details.get("probes")
            if isinstance(probes, dict):
                probe = probes.get(aid)
            if probe is None and "actual_comparison" in details:
                probe = details
        probe = probe or {}
        amb_reports[aid] = {
            "ambiguity_id": aid,
            "property_id": pid,
            "question": a.get("question"),
            "difference_property": a.get("difference_property"),
            "resolution_status": a.get("resolution_status"),
            "expected_comparison": a.get("expected_comparison"),
            "actual_comparison": probe.get("actual_comparison") or (details or {}).get("actual_comparison") if isinstance(details, dict) else None,
            "finding_ref": a.get("finding_ref"),
            "outcome": pr.get("outcome"),
            "evidence_class": "ambiguity-probe",
            "witness_digest": probe.get("witness_digest") or (details or {}).get("witness_digest") if isinstance(details, dict) else None,
            "variants": [v.get("id") for v in (a.get("variants") or [])],
        }

    # ---- checks ----
    check_rows = []
    for cid in sorted(manifests):
        m = manifests[cid]
        r = m.get("result") or {}
        check_rows.append({
            "check_or_property_id": cid,
            "outcome": r.get("outcome"),
            "expected_outcome": r.get("expected_outcome"),
            "exit_code": r.get("exit_code"),
            "failure_reason": r.get("failure_reason"),
            "replay_command": m.get("replay_command"),
            "manifest": "checks/" + _safe(cid) + ".json",
        })

    # ---- findings and counterexamples ----
    findings = []
    counterexamples = []
    for pid in sorted(prop_reports):
        pr = prop_reports[pid]
        if pr["outcome"] == "falsified":
            findings.append({
                "property_id": pid,
                "title": pr["title"],
                "kind": pr["kind"],
                "evidence_class": pr["evidence_class"],
                "outcome": "falsified",
                "expected_outcome": pr["expected_outcome"],
                "expected_outcome_matched": pr["expected_outcome_matched"],
                "expected_falsification": pr["expected_falsification"],
                "ambiguity_id": pr["ambiguity_id"],
                "counterexample": pr["counterexample"],
                "assumptions": pr["assumptions"],
            })
        if pr.get("counterexample"):
            ce = pr["counterexample"]
            counterexamples.append({
                "property_id": pid,
                "path": ce.get("path"),
                "sha256": ce.get("sha256"),
                "evidence_class": pr["evidence_class"],
            })

    # regression summary
    reg_dir = root / "conformance" / "corpus" / "regressions"
    reg_total = 0
    trace_pairs = 0
    if (reg_dir / "index.json").exists():
        idx = load_json(reg_dir / "index.json")
        reg_total = idx.get("count", 0)
        for rid in idx.get("regression_ids", []):
            rec = load_json(reg_dir / (rid + ".json"))
            if rec.get("before_trace_path") and rec.get("after_trace_path"):
                trace_pairs += 1
    neg_doc = load_yaml(root / "conformance" / "corpus" / "negative_controls.yaml") if (root / "conformance" / "corpus" / "negative_controls.yaml").exists() else {}
    neg_count = len(neg_doc.get("negative_controls") or [])

    # ---- Phase 5 security claims (upstream dispositions + symbolic/inherited evidence) ----
    security_claims = claim_doc.get("security_claims") or []
    tam_rows = ((tamarin or {}).get("results") or {})
    tam_mut_rows = ((tamarin_mutants or {}).get("mutants") or {})
    tamarin_outcome = (tamarin or {}).get("outcome")
    tamarin_mutants_outcome = (tamarin_mutants or {}).get("outcome")

    def _prop_evidence(pid):
        pr = prop_reports.get(pid)
        if not pr:
            return {"property_id": pid, "found": False, "outcome_matched": False}
        return {
            "property_id": pid,
            "found": True,
            "status": pr["status"],
            "outcome": pr["outcome"],
            "expected_outcome": pr["expected_outcome"],
            "outcome_matched": bool(pr["outcome"] == pr["expected_outcome"]),
            "evidence_class": pr["evidence_class"],
        }

    def _tamarin_evidence(lid):
        r = tam_rows.get(lid)
        mr = tam_mut_rows.get(lid)
        found = r is not None
        proof_ok = bool(r and r.get("outcome") == "verified" and r.get("executability_ok"))
        killed = bool(mr and mr.get("killed"))
        return {
            "lemma_id": lid,
            "found": found,
            "theory": (r or {}).get("theory"),
            "lemma": (r or {}).get("lemma"),
            "outcome": (r or {}).get("outcome"),
            "executability_ok": (r or {}).get("executability_ok"),
            "proof_ok": proof_ok,
            "mutant": (mr or {}).get("mutant") or (r or {}).get("mutant"),
            "mutant_outcome": (mr or {}).get("outcome"),
            "mutant_killed": killed,
            "ok": bool(proof_ok and killed),
        }

    security_claim_reports = {}
    for sc in security_claims:
        if not isinstance(sc, dict):
            continue
        cid = sc.get("claim_id")
        if not cid:
            continue
        disp = sc.get("disposition")
        support = list(sc.get("supporting_property_ids") or [])
        support_ev = [_prop_evidence(pid) for pid in support]
        support_ok = all(x.get("outcome_matched") for x in support_ev)
        reasons = []
        entry = {
            "claim_id": cid,
            "statement": sc.get("statement"),
            "citation": sc.get("citation") or {},
            "status": sc.get("status"),
            "disposition": disp,
            "notes": sc.get("notes"),
            "supporting_property_ids": support,
            "supporting_property_evidence": support_ev,
        }
        if disp == "tamarin":
            tids = list(sc.get("tamarin_lemma_ids") or [])
            ev = [_tamarin_evidence(tid) for tid in tids]
            tam_ok = (tamarin_outcome == "passed" and tamarin_mutants_outcome == "passed"
                      and bool(ev) and all(x["ok"] for x in ev))
            if not tam_ok:
                if tamarin_outcome != "passed":
                    reasons.append(f"CHECK-TAMARIN outcome {tamarin_outcome}")
                if tamarin_mutants_outcome != "passed":
                    reasons.append(f"CHECK-TAMARIN-MUTANTS outcome {tamarin_mutants_outcome}")
                for x in ev:
                    if not x["found"]:
                        reasons.append(f"missing tamarin lemma {x['lemma_id']}")
                    elif not x["ok"]:
                        reasons.append(f"lemma {x['lemma_id']} proof/executability/mutant not all ok")
            if not support_ok:
                reasons.append("supporting property evidence mismatch")
            entry.update({
                "tamarin_lemma_ids": tids,
                "tamarin_evidence": ev,
                "evidence_ok": bool(tam_ok and support_ok),
            })
        elif disp == "inherit-mls":
            inh = sc.get("inherit_mls") or {}
            evd = inh.get("mls_use_evidence") or {}
            pids = list(evd.get("property_ids") or [])
            tids = list(evd.get("tamarin_lemma_ids") or [])
            pev = [_prop_evidence(pid) for pid in pids]
            tev = [_tamarin_evidence(tid) for tid in tids]
            prop_ok = bool(pev) and all(x.get("outcome_matched") for x in pev)
            tam_ok = all(x["ok"] for x in tev) and (not tev or (tamarin_outcome == "passed" and tamarin_mutants_outcome == "passed"))
            if not prop_ok:
                reasons.append("inherited MLS evidence property missing or outcome mismatch")
            if not tam_ok:
                reasons.append("inherited MLS evidence tamarin lemma proof/executability/mutant not all ok")
            if not support_ok:
                reasons.append("supporting property evidence mismatch")
            entry.update({
                "inherit_mls": inh,
                "mls_use_property_evidence": pev,
                "mls_use_tamarin_evidence": tev,
                "evidence_ok": bool(prop_ok and tam_ok and support_ok),
            })
        elif disp == "out-of-scope":
            reason = sc.get("reason")
            if not (isinstance(reason, str) and reason.strip()):
                reasons.append("missing out-of-scope reason")
            if not support_ok:
                reasons.append("supporting property evidence mismatch")
            entry.update({
                "reason": reason,
                "evidence_ok": bool(isinstance(reason, str) and reason.strip() and support_ok),
            })
        else:
            reasons.append(f"invalid disposition {disp!r}")
            entry["evidence_ok"] = False
        entry["evidence_reasons"] = reasons
        security_claim_reports[cid] = entry

    # summary counts
    check_outcomes = {}
    for row in check_rows:
        o = row["outcome"] or "uncovered"
        check_outcomes[o] = check_outcomes.get(o, 0) + 1
    prop_outcomes = {}
    for pr in prop_reports.values():
        prop_outcomes[pr["outcome"]] = prop_outcomes.get(pr["outcome"], 0) + 1
    active_claims = [cid for cid, c in claim_reports.items() if c["status"] == "active"]
    claims_passed = sorted(cid for cid in active_claims if claim_reports[cid]["result"] == "passed")
    claims_falsified = sorted(cid for cid in active_claims if claim_reports[cid]["result"] == "falsified")
    claims_not_passed = sorted(cid for cid in active_claims if claim_reports[cid]["result"] == "not_passed")
    expected_falsified = sorted(pid for pid, pr in prop_reports.items() if pr["expected_outcome"] == "falsified")
    expected_falsified_not_reproduced = sorted(pid for pid in expected_falsified if prop_reports[pid]["outcome"] != "falsified")
    unexpected_falsified = sorted(pid for pid, pr in prop_reports.items() if pr["outcome"] == "falsified" and pr["expected_outcome"] != "falsified")
    mismatch_checks = sorted(row["check_or_property_id"] for row in check_rows if row["outcome"] != row["expected_outcome"])
    evidence_class_counts = {}
    claimed_class_counts = {}
    for pr in prop_reports.values():
        evidence_class_counts[pr["evidence_class"]] = evidence_class_counts.get(pr["evidence_class"], 0) + 1
        claimed_class_counts[pr["claimed_evidence_class"]] = claimed_class_counts.get(pr["claimed_evidence_class"], 0) + 1
    counted_assurance_claims = sorted(cid for cid in active_claims if claim_reports[cid]["counts_for_assurance"])
    active_claims_not_counted = sorted(cid for cid in active_claims if not claim_reports[cid]["counts_for_assurance"])
    if counted_assurance_claims:
        assurance_statement = (
            "Claims counted as assurance: " + ", ".join(counted_assurance_claims)
            + " — active claims whose bound properties are active, passed, simulation-consistent and backed by "
            "effective proved-under-assumptions or model-checked-bounded evidence. Active claims not counted: "
            + (", ".join(active_claims_not_counted) or "none")
            + ". Bounded Apalache/TLC results carry no universal claim and Lean proofs carry explicit assumptions; "
            "falsified findings are reported defects; uncovered obligations are excluded."
        )
    else:
        assurance_statement = (
            "No active claim counts as assurance; no active claim is backed by passed effective "
            "proved-under-assumptions or model-checked-bounded evidence with matching bounded simulation. "
            "Falsified findings are reported defects; uncovered obligations are excluded."
        )
    core_safety_summary = (core_safety or {}).get("summary") or {}
    sec_disp_counts = {}
    sec_status_counts = {}
    for sc in security_claim_reports.values():
        d = sc.get("disposition")
        st = sc.get("status")
        if d:
            sec_disp_counts[d] = sec_disp_counts.get(d, 0) + 1
        if st:
            sec_status_counts[st] = sec_status_counts.get(st, 0) + 1
    sec_not_ok = sorted(cid for cid, sc in security_claim_reports.items() if not sc.get("evidence_ok"))
    security_summary = {
        "total": len(security_claim_reports),
        "dispositions": dict(sorted(sec_disp_counts.items())),
        "statuses": dict(sorted(sec_status_counts.items())),
        "evidence_ok": len(security_claim_reports) - len(sec_not_ok),
        "evidence_not_ok": sec_not_ok,
        "tamarin_check_outcome": tamarin_outcome,
        "tamarin_mutants_check_outcome": tamarin_mutants_outcome,
        "tamarin_lemma_count": len(tam_rows),
        "tamarin_theory_count": (tamarin or {}).get("theory_count"),
        "tamarin_mutation_total": (tamarin_mutants or {}).get("total"),
        "tamarin_mutation_killed": (tamarin_mutants or {}).get("killed"),
    }

    adapters_doc = {}
    adapters_path = root / "conformance" / "adapters" / "adapters.yaml"
    if adapters_path.exists():
        adapters_doc = load_yaml(adapters_path)
    adapter_rows = {}
    for a in adapters_doc.get("adapters") or []:
        aid = a.get("adapter_id")
        if not aid:
            continue
        adapter_rows[aid] = {
            "repository": a.get("repository"),
            "implementation_commit": a.get("implementation_commit"),
            "adapter_version": a.get("adapter_version"),
            "live_status": a.get("live_status"),
            "live_unsupported_reason": a.get("live_unsupported_reason"),
            "fixture_status": a.get("fixture_status"),
            "supported_features": sorted(a.get("supported_features") or []),
            "defect_modes": sorted(a.get("defect_modes") or []),
        }

    report = {
        "schema_version": 2,
        "generated_by": "scripts/report.py",
        "baseline": baseline,
        "toolchain_digest": toolchain_digest,
        "inputs_digest": bundle_manifest.get("inputs_digest"),
        "summary": {
            "total_checks": len(check_rows),
            "check_outcomes": dict(sorted(check_outcomes.items())),
            "expected_outcome_mismatches": mismatch_checks,
            "properties_total": len(prop_reports),
            "property_status": {
                "active": sum(1 for pr in prop_reports.values() if pr["status"] == "active"),
                "draft": sum(1 for pr in prop_reports.values() if pr["status"] == "draft"),
                "proposed": sum(1 for pr in prop_reports.values() if pr["status"] == "proposed"),
            },
            "property_outcomes": dict(sorted(prop_outcomes.items())),
            "evidence_classes": sorted(set(evidence_class_counts) | {"uncovered"}),
            "claimed_evidence_classes": sorted(set(claimed_class_counts) | {"bounded-simulation-invariant", "uncovered"}),
            "evidence_class_counts": dict(sorted(evidence_class_counts.items())),
            "claimed_evidence_class_counts": dict(sorted(claimed_class_counts.items())),
            "obligations": ob_counts,
            "coverage": coverage,
            "active_claims": len(active_claims),
            "claims_passed": claims_passed,
            "claims_falsified": claims_falsified,
            "claims_not_passed": claims_not_passed,
            "findings_count": len(findings),
            "expected_falsified_properties": expected_falsified,
            "expected_falsified_not_reproduced": expected_falsified_not_reproduced,
            "unexpected_falsified_properties": unexpected_falsified,
            "ambiguity_probes": len(amb_reports),
            "violating_ambiguities": sorted(aid for aid, a in amb_reports.items() if a.get("actual_comparison") == "differ"),
            "uncovered_obligations": ob_counts["uncovered"],
            "regressions": {"total": reg_total, "trace_pairs": trace_pairs, "negative_controls": neg_count},
            "counted_assurance_claims": counted_assurance_claims,
            "active_claims_not_counted": active_claims_not_counted,
            "core_safety": core_safety_summary,
            "security_claims": security_summary,
            "assurance_statement": assurance_statement,
        },
        "properties": dict(sorted(prop_reports.items())),
        "claims": dict(sorted(claim_reports.items())),
        "obligations": {"counts": ob_counts, "coverage": coverage, "uncovered": uncovered},
        "coverage": coverage,
        "findings": sorted(findings, key=lambda x: x["property_id"]),
        "ambiguities": dict(sorted(amb_reports.items())),
        "checks": check_rows,
        "model_checking": model_checking,
        "bounded_invariant_simulation": bounded_invariant_simulation,
        "bounded_modelcheck": bounded_modelcheck,
        "liveness": liveness,
        "lean_proofs": lean_proofs,
        "tamarin": tamarin,
        "tamarin_mutants": tamarin_mutants,
        "tla_generation": tla_generation,
        "core_safety": core_safety,
        "security_claims": dict(sorted(security_claim_reports.items())),
        "counterexamples": sorted(counterexamples, key=lambda x: (x["property_id"], x["path"])),
        "implementation_adapters": dict(sorted(adapter_rows.items())),
        "non_claims": NON_CLAIMS,
    }
    return report


def _fmt_states(es):
    if not isinstance(es, dict):
        return "-"
    return ("gen {g}, distinct {d}, depth {dp}, left {lf}").format(
        g=es.get("states_generated", "-"), d=es.get("distinct_states", "-"),
        dp=es.get("depth", "-"), lf=es.get("states_left_on_queue", "-"))


def _render_model_checking(lines, report: dict):
    mc = report.get("model_checking") or {}
    if not any(mc.get(k) for k in ("tlc", "apalache", "liveness")):
        return
    lines.append("## TLC and Apalache bounded model checking")
    lines.append("")
    lines.append("Exact enumerated TLC states, declared bounds, bounded Apalache lengths and outcomes are reported per model. "
                 "Bounded/exhaustive-finite results carry no universal claim, and any bound reduction records its soundness note.")
    lines.append("")
    tlc = mc.get("tlc")
    if tlc:
        lines.append(f"### TLC exhaustive-finite safety checks (CHECK-TLC outcome: `{tlc.get('outcome')}`)")
        lines.append("")
        tot = tlc.get("explored_states") or {}
        lines.append(f"Aggregate exact explored states: {tot.get('states_generated')} generated, "
                     f"{tot.get('distinct_states')} distinct, max depth {tot.get('max_depth_explored')}, "
                     f"{tot.get('states_left_on_queue')} left on queue across {tot.get('model_count')} models.")
        lines.append("")
        lines.append("| Model | Outcome | States generated | Distinct states | Depth | Left on queue | Declared max depth | Declared max states |")
        lines.append("|---|---|---|---|---|---|---|---|")
        for name, row in sorted((tlc.get("models") or {}).items()):
            es = row.get("explored_states") or {}
            b = row.get("bounds") or {}
            lines.append(f"| {name} | {row.get('outcome')} | {es.get('states_generated')} | {es.get('distinct_states')} | "
                         f"{es.get('depth')} | {es.get('states_left_on_queue')} | {b.get('max_depth')} | {b.get('max_states')} |")
        lines.append("")
    apa = mc.get("apalache")
    if apa:
        lines.append(f"### Apalache bounded symbolic checks (CHECK-APALACHE outcome: `{apa.get('outcome')}`)")
        lines.append("")
        tot = apa.get("explored_states") or {}
        lines.append(f"Symbolic exploration: bounded lengths {tot.get('bounded_length_min')}..{tot.get('bounded_length_max')}, "
                     f"max symbolic step {tot.get('max_symbolic_step')}, exact enumerated state count not reported by Apalache "
                     f"(bounded-evidence marker, universal_claim=false).")
        lines.append("")
        lines.append("| Model | Outcome | Bounded length | Max symbolic step | Faithful bounds reduction |")
        lines.append("|---|---|---|---|---|")
        for name, row in sorted((apa.get("models") or {}).items()):
            es = row.get("explored_states") or {}
            br = row.get("bounds_reduction")
            br_txt = "-"
            if isinstance(br, dict):
                br_txt = (f"{br.get('original_apalache_length')} -> {br.get('reduced_apalache_length')}; "
                          f"reason: {br.get('reason')}; soundness: {br.get('soundness_note')}")
            lines.append(f"| {name} | {row.get('outcome')} | {row.get('apalache_length')} | "
                         f"{es.get('max_symbolic_step')} | {br_txt} |")
        lines.append("")
    liv = mc.get("liveness")
    if liv:
        lines.append(f"### Paired fair/unfair conditional liveness (CHECK-LIVENESS outcome: `{liv.get('outcome')}`)")
        lines.append("")
        lines.append("| Model | Outcome | Properties | Fair outcome & states | Unfair outcome & states | Fairness premise |")
        lines.append("|---|---|---|---|---|---|")
        for name, row in sorted((liv.get("models") or {}).items()):
            fair = row.get("fair") or {}
            unfair = row.get("unfair") or {}
            props = ", ".join(row.get("properties") or [])
            lines.append(f"| {name} | {row.get('outcome')} | {props} | {fair.get('outcome')}: {_fmt_states(fair.get('explored_states'))} | "
                         f"{unfair.get('outcome')}: {_fmt_states(unfair.get('explored_states'))} | {row.get('fairness')} |")
        lines.append("")
    lines.append("- Bound reductions and soundness notes are recorded in `tla/cfg/bounds.yaml`; "
                 "reduced bounds cannot back universal claims or unbounded liveness/safety claims.")
    lines.append("")


def _render_bounded_evidence(lines, report: dict):
    cs = report.get("core_safety")
    if cs:
        summ = cs.get("summary") or {}
        lines.append("## Core safety mapping")
        lines.append("")
        lines.append(f"- Checker: `{cs.get('checker')}`; evidence source: `{cs.get('evidence_source')}`; "
                     f"satisfied {summ.get('satisfied')}/{summ.get('total')}; "
                     f"unsatisfied: {', '.join(summ.get('unsatisfied_ids') or []) or 'none'}")
        lines.append("")
        for b in cs.get("bullets") or []:
            props = ", ".join(
                f"{pr.get('property_id')}:{pr.get('effective_evidence_class')}/{pr.get('outcome')}"
                for pr in (b.get("properties") or [])
            ) or "none"
            sups = ", ".join(
                f"{x.get('theorem')}@{x.get('file')}:{x.get('outcome')}/{x.get('kernel_check')}"
                for x in (b.get("supporting_theorems") or [])
            ) or "none"
            cites = "; ".join(
                f"{(c or {}).get('path')} L{((c or {}).get('line_range') or [None, None])[0]}-L{((c or {}).get('line_range') or [None, None])[1]}"
                for c in (b.get("upstream_citations") or []) if isinstance(c, dict) and c.get("line_range")
            ) or "none"
            lines.append(f"- **{b.get('id')}** [{b.get('status')}]: {b.get('requirement')} "
                         f"— properties: {props}; supporting theorems: {sups}; upstream: {cites}"
                         + (f"; unsatisfied because: {b.get('unsatisfied_reason')}" if b.get("unsatisfied_reason") else ""))
        lines.append("")
        lines.append("Core safety bullets are satisfied only when every mapped active property has passed with "
                     "effective proved-under-assumptions or proved-inductive-bounded-constants evidence and every registered supporting theorem passed "
                     "kernel and axiom checks. This mapping is generated from `spec/core-safety.yaml` and executed results.")
        lines.append("")
    sim = report.get("bounded_invariant_simulation")
    if sim:
        b = sim.get("bounds") or {}
        lines.append("## Bounded invariant simulation (non-exhaustive)")
        lines.append("")
        lines.append(f"- Check: CHECK-INVARIANTS outcome `{sim.get('outcome')}` (expected `{sim.get('expected_outcome')}`)")
        lines.append(f"- Evidence class: `{sim.get('evidence_class')}`; checker `{sim.get('checker')}`; "
                     f"exhaustive={sim.get('exhaustive')}; universal_claim={sim.get('universal_claim')}")
        lines.append(f"- Bounds: max_samples={b.get('max_samples')}, max_steps={b.get('max_steps')}, "
                     f"seeds={b.get('seeds') or [b.get('seed')]}, timeout_ms={b.get('timeout_ms')}; "
                     "each passing property must also reach its registered non-vacuity predicate")
        lines.append(f"- Properties checked: {sim.get('property_count')}; outcome counts: {sim.get('outcome_counts')}")
        lines.append(f"- Expected falsifications reproduced: {sim.get('violations_expected') or 'none'}")
        lines.append(f"- Unexpected violations: {sim.get('violations_unexpected') or 'none'}")
        lines.append(f"- Expected-outcome mismatches: {sim.get('expected_outcome_mismatches') or 'none'}")
        lines.append("")
        lines.append("This is deterministic bounded random simulation over each model's `step` relation. "
                     "'No violation found' is not exhaustive model checking and is not a universal claim or assurance.")
        lines.append("")
    bmc = report.get("bounded_modelcheck")
    if bmc:
        lines.append("## Bounded exhaustive model checking")
        lines.append("")
        lines.append(f"- Check: CHECK-BOUNDED-MODELCHECK outcome `{bmc.get('outcome')}` (expected `{bmc.get('expected_outcome')}`)")
        lines.append(f"- Checker: `{bmc.get('checker')}`; config `{bmc.get('config')}`; "
                     f"universal_claim={bmc.get('universal_claim')}; bounded_evidence={bmc.get('bounded_evidence')}")
        tools = bmc.get("tools") or {}
        lines.append(f"- Tools: quint `{(tools.get('quint') or {}).get('version')}`, "
                     f"apalache `{(tools.get('apalache') or {}).get('version')}`, "
                     f"tlc `{(tools.get('tlc') or {}).get('version')}`")
        lines.append(f"- Properties checked: {bmc.get('property_count')}; outcome counts: {bmc.get('outcome_counts')}")
        lines.append(f"- Expected-outcome mismatches: {bmc.get('expected_outcome_mismatches') or 'none'}; "
                     f"errors: {bmc.get('errors') or 'none'}")
        lines.append("")
        lines.append("| Model | Strategy | Max steps | Timeout ms | Heap MB | Bound rationale |")
        lines.append("|---|---|---|---|---|---|")
        for name, rec in sorted((bmc.get("models") or {}).items()):
            if not isinstance(rec, dict):
                continue
            lines.append(f"| {name} | {rec.get('strategy')} | {rec.get('max_steps')} | "
                         f"{rec.get('timeout_ms')} | {rec.get('heap_mb')} | {rec.get('bound_rationale')} |")
        lines.append("")
        lines.append("Each property is reported with its tool, version, per-model bound, result and wall time. "
                     "Apalache checks are bounded to the declared symbolic steps; TLC focused wrappers search "
                     "the generated TLA+ to the declared depth. Timeouts or out-of-memory results are "
                     "inconclusive and never passes.")
        lines.append("")
    liv = report.get("liveness")
    if liv:
        lines.append("## Paired fair/unfair TLC liveness (finite-slice, conditional)")
        lines.append("")
        lines.append(f"- Check: CHECK-LIVENESS outcome `{liv.get('outcome')}` (expected `{liv.get('expected_outcome')}`)")
        lines.append(f"- Checker: `{liv.get('checker')}`; config `{liv.get('config')}`; "
                     f"universal_claim={liv.get('universal_claim')}; bounded_evidence={liv.get('bounded_evidence')}")
        tools = liv.get("tools") or {}
        lines.append(f"- Tools: tlc `{(tools.get('tlc') or {}).get('version')}`, "
                     f"java `{(tools.get('java') or {}).get('version')}`")
        lines.append(f"- Properties checked: {liv.get('property_count')}; summary: {liv.get('summary')}")
        lines.append(f"- Errors: {liv.get('errors') or 'none'}")
        lines.append("")
        lines.append("| Property | Case | Outcome | Fair | Unfair | Distinct states | Fairness premise |")
        lines.append("|---|---|---|---|---|---|---|")
        for pid, row in sorted((liv.get("results") or {}).items()):
            fair = row.get("fair") if isinstance(row.get("fair"), dict) else {}
            unfair = row.get("unfair") if isinstance(row.get("unfair"), dict) else {}
            lines.append(f"| {pid} | {row.get('case')} | {row.get('outcome')} | "
                         f"{fair.get('outcome')} | {unfair.get('outcome')} | "
                         f"{fair.get('distinct_states')} | {row.get('assumption')}: {row.get('fairness_premise')} |")
        lines.append("")
        lines.append("Each property is checked under an explicit weak-fairness specification (expected pass "
                     "over the complete reachable finite state space) and an otherwise identical unfair "
                     "configuration (expected temporal counterexample as non-vacuity control). These are "
                     "finite-slice conditional liveness observations, not unbounded liveness proofs or assurance.")
        lines.append("")
    lp = report.get("lean_proofs")
    if lp:
        lines.append("## Unbounded Lean proofs")
        lines.append("")
        lines.append(f"- Check: CHECK-LEAN-PROOFS outcome `{lp.get('outcome')}` (expected `{lp.get('expected_outcome')}`)")
        lines.append(f"- Checker: `{lp.get('checker')}`; universal_claim={lp.get('universal_claim')}; "
                     f"unbounded_proof={lp.get('unbounded_proof')}; "
                     f"lean `{(lp.get('tools') or {}).get('lean', {}).get('version')}`")
        lines.append(f"- Proved theorems checked with #print axioms: {lp.get('proof_count')}; "
                     f"supporting theorems: {lp.get('supporting_theorem_count') or 0}; errors: {lp.get('errors') or 'none'}")
        lines.append("")
        lines.append("| Property | Theorem | File | Outcome | Axioms | Assumptions | Upstream citations |")
        lines.append("|---|---|---|---|---|---|---|")
        for pid, row in sorted((lp.get("results") or {}).items()):
            cites = "; ".join(f"{c.get('path')} L{c.get('line_range')[0]}-L{c.get('line_range')[1]}"
                              for c in (row.get("upstream_citations") or []) if isinstance(c, dict) and c.get("line_range"))
            lines.append(f"| {pid} | {row.get('theorem')} | {row.get('file')} | {row.get('outcome')} | "
                         f"{', '.join(row.get('axioms') or []) or 'none'} | {row.get('assumptions')} | {cites} |")
        lines.append("")
        sup = lp.get("supporting_theorems") or {}
        if sup:
            lines.append("Supporting core-safety theorems checked with #print axioms:")
            lines.append("")
            lines.append("| Theorem | Core safety | File | Outcome | Kernel check | Axioms |")
            lines.append("|---|---|---|---|---|---|")
            for thm, row in sorted(sup.items()):
                lines.append(f"| {thm} | {row.get('core_safety_id')} | {row.get('file')} | "
                             f"{row.get('outcome')} | {row.get('kernel_check')} | "
                             f"{', '.join(row.get('axioms') or []) or 'none'} |")
            lines.append("")
    tla = report.get("tla_generation")
    if tla:
        lines.append("## Compiled TLA+ drift check")
        lines.append("")
        lines.append(f"- Check: CHECK-TLA-DRIFT outcome `{tla.get('outcome')}` (expected `{tla.get('expected_outcome')}`)")
        lines.append(f"- Checker: `{tla.get('checker')}`; models compiled: {tla.get('model_count')}; "
                     f"generated TLA+ files: {tla.get('tla_generated_count')}")
        lines.append(f"- Byte-level drift errors: {tla.get('errors') or 'none'}")
        lines.append(f"- Legacy TLC/Apalache/liveness model checking: `{tla.get('legacy_modelchecking_status')}` — "
                     "retained configuration files are not run and are not evidence.")
        lines.append("")


def _render_security_section(lines, report: dict):
    sec = report.get("security_claims") or {}
    tam = report.get("tamarin") or {}
    mut = report.get("tamarin_mutants") or {}
    if not sec:
        return
    summ = (report.get("summary") or {}).get("security_claims") or {}
    lines.append("## Security claims and symbolic Tamarin analysis")
    lines.append("")
    lines.append(f"- Upstream security claims disposed: {summ.get('total')} — "
                 f"dispositions {summ.get('dispositions')}, statuses {summ.get('statuses')}")
    lines.append(f"- Claims with evidence status ok: {summ.get('evidence_ok')}; not ok: "
                 f"{summ.get('evidence_not_ok') or 'none'}")
    if tam:
        lines.append(f"- CHECK-TAMARIN outcome `{tam.get('outcome')}` (expected `{tam.get('expected_outcome')}`); "
                     f"checker `{tam.get('checker')}`; theories {tam.get('theory_count')}; "
                     f"all-traces property lemmas {tam.get('proof_count')}; paired executability lemmas {tam.get('executability_count')}")
        lines.append(f"- Tamarin/Maude: {tam.get('tool') or {}}; symbolic Dolev-Yao model only "
                     f"(computational_security={tam.get('computational_security')}, "
                     f"post_quantum_security={tam.get('post_quantum_security')}, "
                     f"metadata_privacy={tam.get('metadata_privacy')})")
    if mut:
        lines.append(f"- CHECK-TAMARIN-MUTANTS outcome `{mut.get('outcome')}` (expected `{mut.get('expected_outcome')}`); "
                     f"killed {mut.get('killed')}/{mut.get('total')}; survived {mut.get('survived') or 'none'}; "
                     f"inconclusive {mut.get('inconclusive') or 'none'}")
    lines.append("")
    if tam:
        lines.append("### Tamarin symbolic lemmas")
        lines.append("")
        lines.append("| Lemma ID | Theory | Lemma | Outcome | Executability ok | Mutant killed | Claims |")
        lines.append("|---|---|---|---|---|---|---|")
        for lid, row in sorted((tam.get("results") or {}).items()):
            mr = ((mut.get("mutants") or {}).get(lid) or {}) if mut else {}
            lines.append(f"| {lid} | `{row.get('theory')}` | `{row.get('lemma')}` | {row.get('outcome')} | "
                         f"{row.get('executability_ok')} | {mr.get('killed', '-')} | {', '.join(row.get('claim_ids') or [])} |")
        lines.append("")
    lines.append("### Security claim dispositions")
    lines.append("")
    lines.append("| Claim | Status | Disposition | Evidence ok | Evidence summary | Citation |")
    lines.append("|---|---|---|---|---|---|")
    for cid, c in sorted(sec.items()):
        if c.get("disposition") == "tamarin":
            summ_ev = "; ".join(f"{x['lemma_id']}:{x.get('outcome')}/exec={x.get('executability_ok')}/killed={x.get('mutant_killed')}"
                               for x in (c.get("tamarin_evidence") or []))
        elif c.get("disposition") == "inherit-mls":
            pev = c.get("mls_use_property_evidence") or []
            summ_ev = "props: " + ", ".join(f"{x['property_id']}:{x.get('outcome')}" for x in pev)
            tev = c.get("mls_use_tamarin_evidence") or []
            if tev:
                summ_ev += "; tamarin: " + ", ".join(f"{x['lemma_id']}:{x.get('outcome')}" for x in tev)
        elif c.get("disposition") == "out-of-scope":
            reason = c.get("reason") or ""
            summ_ev = reason.replace("|", "/")[:180]
        else:
            summ_ev = "-"
        cite = c.get("citation") or {}
        lr = cite.get("line_range") or []
        cite_s = f"{cite.get('path')}:L{lr[0]}-L{lr[1]}" if len(lr) == 2 else str(cite.get("path"))
        lines.append(f"| {cid} | {c.get('status')} | {c.get('disposition')} | {c.get('evidence_ok')} | "
                     f"{summ_ev.replace('|', '/')} | `{cite_s}` |")
    lines.append("")


def render_markdown(report: dict, root_bundle_prefix: str = "") -> str:
    s = report["summary"]
    baseline = report.get("baseline") or {}
    lines = []
    lines.append("# Marmot Formal Verification Evaluation Report")
    lines.append("")
    lines.append("Generated from structured check results by `scripts/report.py`. "
                 "This file is not a source of truth; the authoritative machine report is `report.json`.")
    lines.append("")
    lines.append("## Baseline and environment")
    lines.append("")
    lines.append(f"- Spec commit: `{baseline.get('spec_commit')}`")
    lines.append(f"- Spec tree digest: `{baseline.get('spec_tree_digest')}`")
    lines.append(f"- Clean tree: `{baseline.get('clean_tree')}`")
    lines.append(f"- Toolchain digest: `{report.get('toolchain_digest')}`")
    lines.append(f"- Inputs digest: `{report.get('inputs_digest')}`")
    lines.append("")
    lines.append("## Outcome summary")
    lines.append("")
    lines.append(f"- Checks: {s['total_checks']} — outcomes {s['check_outcomes']}")
    lines.append(f"- Expected-outcome mismatches: {s['expected_outcome_mismatches'] or 'none'}")
    lines.append(f"- Properties: {s['properties_total']} ({s['property_status']}) — outcomes {s['property_outcomes']}")
    obc = s['obligations']
    lines.append(f"- Obligations: total {obc['total']} (normative {obc['normative']}, draft {obc['draft']}) — "
                 f"normative verified {obc['verified_normative']}, tested {obc['tested_normative']}, "
                 f"inherited {obc['inherited_normative']}, out-of-scope {obc['out_of_scope_normative']}, "
                 f"uncovered {obc['uncovered_normative']}; triaged {obc['triaged_normative']}/{obc['normative']}; "
                 f"verified owned by a property {obc['verified_owned_by_property']}, unowned {obc['verified_unowned']}")
    lines.append(f"- Normative triage classes: {obc['normative_triage_class_counts']}")
    lines.append(f"- Active claims: {s['active_claims']}; passed: {len(s['claims_passed'])}; "
                 f"falsified findings: {len(s['claims_falsified'])}; not passed: {len(s['claims_not_passed'])}")
    lines.append(f"- Ambiguity probes: {s['ambiguity_probes']}; differing findings: {s['violating_ambiguities'] or 'none'}")
    secs = s.get("security_claims") or {}
    if secs:
        lines.append(f"- Security claims: {secs.get('total')} — dispositions {secs.get('dispositions')}; "
                     f"statuses {secs.get('statuses')}; evidence ok {secs.get('evidence_ok')}; "
                     f"CHECK-TAMARIN `{secs.get('tamarin_check_outcome')}`; "
                     f"CHECK-TAMARIN-MUTANTS `{secs.get('tamarin_mutants_check_outcome')}` "
                     f"({secs.get('tamarin_mutation_killed')}/{secs.get('tamarin_mutation_total')} killed)")
    lines.append(f"- Regressions: {s['regressions']['total']} total, {s['regressions']['trace_pairs']} trace pairs, "
                 f"{s['regressions']['negative_controls']} negative controls")
    lines.append("")
    lines.append(f"> {s['assurance_statement']}")
    lines.append("")
    lines.append("## Evidence classes and outcomes")
    lines.append("")
    lines.append("- Evidence classes: proved-under-assumptions, model-checked-bounded, model-checked-liveness, "
                 "trace-witness, bounded-simulation-invariant, reference-oracle-self-test, trace-validated, "
                 "ambiguity-probe, unverified, uncovered.")
    lines.append("- Outcomes: passed, falsified (reported defect), failed, inconclusive, unsupported, skipped, uncovered.")
    lines.append("- Timeouts, skipped checks, unsupported checks, truncated exploration and missing summaries never count as passed.")
    counted_claims = s.get("counted_assurance_claims") or []
    if counted_claims:
        lines.append("- Active claims counted as assurance: " + ", ".join(counted_claims)
                     + ". All other active claims are not counted; see claim dispositions.")
    else:
        lines.append("- No active claim counts as assurance: no active claim is backed by passed effective "
                     "proved-under-assumptions or model-checked-bounded evidence with matching bounded simulation.")
    lines.append("")
    _render_bounded_evidence(lines, report)
    _render_security_section(lines, report)
    lines.append("## Active claims")
    lines.append("")
    lines.append("| Claim | Status | Result | Assurance | Evidence classes | Property outcomes |")
    lines.append("|---|---|---|---|---|---|")
    for cid, c in sorted(report["claims"].items()):
        if c["status"] != "active":
            continue
        outcomes = ", ".join(f"{k}:{v}" for k, v in sorted(c["property_outcomes"].items()))
        lines.append(f"| {cid} | {c['status']} | {c['result']} | {c['counts_for_assurance']} | "
                     f"{', '.join(c['evidence_classes']) or '-'} | {outcomes} |")
    non_active = [(cid, c) for cid, c in sorted(report["claims"].items()) if c["status"] != "active"]
    if non_active:
        lines.append("")
        lines.append("Non-active claims (draft/proposed, not assurance):")
        for cid, c in non_active:
            lines.append(f"- {cid} ({c['status']}): {c['result']}")
    lines.append("")
    lines.append("## Falsified findings")
    lines.append("")
    if not report["findings"]:
        lines.append("No falsified findings recorded.")
    else:
        lines.append("| Property | Finding | Evidence class | Ambiguity | Counterexample |")
        lines.append("|---|---|---|---|---|")
        for f in report["findings"]:
            ce = (f.get("counterexample") or {}).get("path") or "-"
            lines.append(f"| {f['property_id']} | {f['expected_falsification'] or f['title']} | "
                         f"{f['evidence_class']} | {f.get('ambiguity_id') or '-'} | {ce} |")
    lines.append("")
    lines.append("## Ambiguity probes")
    lines.append("")
    lines.append("| Ambiguity | Property | Expected | Actual | Resolution | Finding |")
    lines.append("|---|---|---|---|---|---|")
    for aid, a in sorted(report["ambiguities"].items()):
        lines.append(f"| {aid} | {a['property_id']} | {a['expected_comparison']} | {a['actual_comparison']} | "
                     f"{a['resolution_status']} | {a.get('finding_ref') or '-'} |")
    lines.append("")
    lines.append("## Properties")
    lines.append("")
    lines.append("| Property | Status | Claimed evidence class | Effective evidence class | Outcome | Expected | Matched | Simulation outcome | Simulation matched |")
    lines.append("|---|---|---|---|---|---|---|---|---|")
    for pid, p in sorted(report["properties"].items()):
        lines.append(f"| {pid} | {p['status']} | {p.get('claimed_evidence_class') or '-'} | "
                     f"{p['evidence_class']} | {p['outcome']} | "
                     f"{p['expected_outcome']} | {p['expected_outcome_matched']} | "
                     f"{p.get('simulation_outcome') or '-'} | {p.get('simulation_matches_expected')} |")
    lines.append("")
    lines.append("## Coverage detail (accounting, not assurance)")
    lines.append("")
    cov = report.get("coverage") or {}
    lines.append(f"- {cov.get('mapping_note')}")
    nd = cov.get("disposition_by_document") or {}
    lines.append(f"- Normative obligations by document (verified/tested/inherited/out-of-scope/uncovered): "
                 + (", ".join(f"{p}: {d.get('verified', 0)}/{d.get('tested', 0)}/{d.get('inherited', 0)}/{d.get('out-of-scope', 0)}/{d.get('uncovered', 0)}"
                              for p, d in nd.items()) or "none"))
    lines.append(f"- Normative triage classes: {cov.get('normative_triage_class_counts')}")
    lines.append(f"- Triaged normative obligations: {cov.get('triaged_normative')}; untriaged: {cov.get('untriaged_normative')}")
    lines.append(f"- Verified obligations owned by a property: {cov.get('verified_owned_by_property')}; unowned: {cov.get('verified_unowned')}")
    pno = cov.get("properties_with_no_obligations") or []
    lines.append(f"- Properties owning no obligations and not labelled observation ({len(pno)}): " + (", ".join(pno) or "none"))
    obs_props = cov.get("observation_properties") or []
    lines.append(f"- Observation properties (no owning obligation) ({len(obs_props)}): " + (", ".join(obs_props) or "none"))
    unclaimed = cov.get("unclaimed_models") or []
    lines.append(f"- Models not bound to any property ({len(unclaimed)}): " + (", ".join(unclaimed) or "none"))
    lines.append("")
    lines.append("## Uncovered obligations (not assurance)")
    lines.append("")
    lines.append(f"{len(report['obligations']['uncovered'])} obligations are explicitly uncovered and are excluded from assurance. "
                 "They are listed in `report.json` under `obligations.uncovered` with owner, blocker and expiry.")
    lines.append("")
    lines.append("## Re-execution")
    lines.append("")
    lines.append("Run from a clean checkout with the pinned toolchain:")
    lines.append("")
    lines.append("```")
    lines.append("python3 scripts/verify_all.py --mode verify --baseline <commit> --offline")
    lines.append("python3 scripts/verify_all.py --mode verify-evidence --bundle <bundle-dir> --offline")
    lines.append("```")
    lines.append("")
    lines.append("## Non-claims")
    lines.append("")
    for nc in report["non_claims"]:
        lines.append(f"- {nc}")
    lines.append("")
    return "\n".join(lines)


def render_assurance_case(report: dict) -> str:
    """Generate assurance-case.md from structured results only.

    No manually maintained result claims are read or emitted; every status is
    derived from report.json generated by executed checks.
    """
    s = report["summary"]
    baseline = report.get("baseline") or {}
    lines = []
    lines.append("# Marmot Formal Verification Assurance Case")
    lines.append("")
    lines.append("This assurance case is generated from structured check results by "
                 "`scripts/report.py` (function `render_assurance_case`). "
                 "The authoritative machine-readable source is `report.json`; this document "
                 "contains no hand-maintained result claims.")
    lines.append("")
    lines.append("## Baseline and evidence identity")
    lines.append("")
    lines.append(f"- Specification commit: `{baseline.get('spec_commit')}`")
    lines.append(f"- Specification tree digest: `{baseline.get('spec_tree_digest')}`")
    lines.append(f"- Clean tree at baseline: `{baseline.get('clean_tree')}`")
    lines.append(f"- Toolchain digest: `{report.get('toolchain_digest')}`")
    lines.append(f"- Inputs digest: `{report.get('inputs_digest')}`")
    lines.append("")
    lines.append("## Assurance scope and evidence classes")
    lines.append("")
    lines.append("Assurance is counted only for active claims whose bound properties all finished with outcome "
                 "`passed` and whose owned obligations are all verified. Outcomes are kept separate "
                 "from evidence classes:")
    lines.append("")
    lines.append("- Evidence classes: proved-under-assumptions, model-checked-bounded, model-checked-liveness, "
                 "trace-witness, bounded-simulation-invariant, reference-oracle-self-test, trace-validated, "
                 "ambiguity-probe, unverified, uncovered.")
    lines.append("- Outcomes: passed, falsified (reported defect), failed, inconclusive, unsupported, "
                 "skipped, uncovered.")
    lines.append("- Counts as assurance is false unless a claim is backed by proved-under-assumptions or exhaustive model-checked-bounded evidence; trace witnesses, bounded simulation, paired finite-slice liveness observations, ambiguity probes and reference-oracle self-tests are not assurance.")
    lines.append("- Falsified properties are architectural/implementation findings, not assurance.")
    lines.append("- Timeouts, skipped checks, unsupported tools, truncated explorations and missing "
                 "summaries are never counted as passed.")
    lines.append("")
    lines.append("## Claim disposition")
    lines.append("")
    lines.append("| Claim | Status | Result | Counts as assurance | Evidence classes | Property outcomes |")
    lines.append("|---|---|---|---|---|---|")
    for cid, c in sorted(report["claims"].items()):
        outcomes = ", ".join(f"{k}:{v}" for k, v in sorted((c.get("property_outcomes") or {}).items())) or "-"
        lines.append(f"| {cid} | {c.get('status')} | {c.get('result')} | {c.get('counts_for_assurance')} | "
                     f"{', '.join(c.get('evidence_classes') or []) or '-'} | {outcomes} |")
    lines.append("")
    cov = report.get("coverage") or {}
    lines.append("## Coverage accounting")
    lines.append("")
    lines.append(f"- Normative dispositions: verified {cov.get('verified_normative')}, tested {cov.get('tested_normative')}, "
                 f"inherited {cov.get('inherited_normative')}, out-of-scope {cov.get('out_of_scope_normative')}, "
                 f"uncovered {cov.get('uncovered_normative')}; untriaged {cov.get('untriaged_normative')}")
    lines.append(f"- Verified obligations owned by a property: {cov.get('verified_owned_by_property')}; unowned: {cov.get('verified_unowned')}")
    lines.append(f"- Uncovered draft obligations: {cov.get('uncovered_draft')}")
    lines.append(f"- Zero-coverage normative documents: {len(cov.get('zero_coverage_normative_documents') or {})}; "
                 f"properties with no obligations: {len(cov.get('properties_with_no_obligations') or [])}; "
                 f"observation properties: {len(cov.get('observation_properties') or [])}; "
                 f"unclaimed models: {', '.join(cov.get('unclaimed_models') or []) or 'none'}")
    lines.append("")
    lines.append("Active claims passed: " + (", ".join(s.get("claims_passed") or []) or "none"))
    lines.append("")
    lines.append("Active claims counted as assurance: " + (", ".join(s.get("counted_assurance_claims") or []) or "none"))
    lines.append("")
    lines.append("Active claims falsified (reported findings): " + (", ".join(s.get("claims_falsified") or []) or "none"))
    lines.append("")
    lines.append("Active claims not passed: " + (", ".join(s.get("claims_not_passed") or []) or "none"))
    lines.append("")
    lines.append("## Obligation coverage")
    lines.append("")
    ob = s.get("obligations") or {}
    lines.append(f"- Total obligations: {ob.get('total')}")
    lines.append(f"- Verified: {ob.get('verified')}; tested: {ob.get('tested')}; inherited: {ob.get('inherited')}; "
                 f"out-of-scope: {ob.get('out_of_scope')}; uncovered (excluded from assurance): {ob.get('uncovered')}")
    lines.append(f"- Normative: {ob.get('normative')}; draft (not active assurance): {ob.get('draft')}")
    lines.append("")
    lines.append("Uncovered obligations are listed separately in `report.json` under "
                 "`obligations.uncovered` with owner, blocker and expiry; they are never counted as assurance.")
    lines.append("")
    secs = s.get("security_claims") or {}
    if secs:
        lines.append("## Security claims (Phase 5)")
        lines.append("")
        lines.append(f"- Upstream security claims disposed: {secs.get('total')} — dispositions {secs.get('dispositions')}; "
                     f"statuses {secs.get('statuses')}; evidence ok {secs.get('evidence_ok')}; "
                     f"not ok {secs.get('evidence_not_ok') or 'none'}")
        lines.append(f"- Symbolic Tamarin proof check: `{secs.get('tamarin_check_outcome')}`; "
                     f"killing-mutant check: `{secs.get('tamarin_mutants_check_outcome')}` "
                     f"({secs.get('tamarin_mutation_killed')}/{secs.get('tamarin_mutation_total')} killed); "
                     "symbolic Dolev-Yao evidence only, no computational/post-quantum/metadata claim.")
        lines.append("")
        lines.append("| Claim | Status | Disposition | Evidence ok | Evidence reasons | Citation |")
        lines.append("|---|---|---|---|---|---|")
        for cid, c in sorted((report.get("security_claims") or {}).items()):
            cite = c.get("citation") or {}
            lr = cite.get("line_range") or []
            cite_s = f"{cite.get('path')}:L{lr[0]}-L{lr[1]}" if len(lr) == 2 else str(cite.get("path"))
            lines.append(f"| {cid} | {c.get('status')} | {c.get('disposition')} | {c.get('evidence_ok')} | "
                         f"{'; '.join(c.get('evidence_reasons') or []) or '-'} | `{cite_s}` |")
        lines.append("")
    lines.append("## Findings and ambiguity probes")
    lines.append("")
    if report.get("findings"):
        lines.append("| Property | Class | Expected falsification / finding | Counterexample |")
        lines.append("|---|---|---|---|")
        for f in report["findings"]:
            ce = (f.get("counterexample") or {}).get("path") or "-"
            lines.append(f"| {f['property_id']} | {f.get('evidence_class')} | "
                         f"{f.get('expected_falsification') or f.get('title')} | {ce} |")
    else:
        lines.append("No falsified findings recorded.")
    lines.append("")
    if report.get("ambiguities"):
        lines.append("| Ambiguity | Property | Expected | Actual | Resolution | Finding |")
        lines.append("|---|---|---|---|---|---|")
        for aid, a in sorted(report["ambiguities"].items()):
            lines.append(f"| {aid} | {a.get('property_id')} | {a.get('expected_comparison')} | "
                         f"{a.get('actual_comparison')} | {a.get('resolution_status')} | "
                         f"{a.get('finding_ref') or '-'} |")
        lines.append("")
    lines.append("## Executed checks and mutation/adequacy gates")
    lines.append("")
    lines.append(f"- Total executed checks: {s.get('total_checks')} — outcomes {s.get('check_outcomes')}")
    lines.append(f"- Expected-outcome mismatches: {s.get('expected_outcome_mismatches') or 'none'}")
    lines.append(f"- Regressions: {s.get('regressions')}")
    lines.append("")
    lines.append("Aggregate checks (registry/obligation binding, bounds, toolchain, corpus, mutation "
                 "gate, oracle known answers, regression ledger, validator self-tests):")
    lines.append("")
    for row in report.get("checks") or []:
        cid = row.get("check_or_property_id") or ""
        if cid.startswith("CHECK-"):
            lines.append(f"- {cid}: outcome `{row.get('outcome')}` (expected `{row.get('expected_outcome')}`)")
    lines.append("")
    _render_bounded_evidence(lines, report)
    lines.append("## Implementation conformance boundary")
    lines.append("")
    if report.get("implementation_adapters"):
        lines.append("| Adapter | Pinned commit | Live status | Fixture status | Reason if unsupported |")
        lines.append("|---|---|---|---|---|")
        for aid, a in sorted(report["implementation_adapters"].items()):
            lines.append(f"| {aid} | {a.get('implementation_commit')} | {a.get('live_status')} | "
                         f"{a.get('fixture_status')} | {a.get('live_unsupported_reason') or '-'} |")
        lines.append("")
    lines.append("Fixture defect-mode regressions and trace validation exercise adapter behavior and "
                 "classification contracts only. The standalone Rust rule port is checked against the "
                 "tested-obligation corpus and recorded in conformance/adapters/rule-port-adapter-results.json; "
                 "it does not link MDK/OpenMLS crate internals. The mdk-engine adapter runs the obligation "
                 "corpus against real MDK engine code (cgka-engine, OpenMLS) at the pinned MDK commit and is "
                 "recorded in conformance/adapters/mdk-engine-adapter-results.json: only the obligation cases it "
                 "exercises with raw input count, pre-evaluated-fact cases and all base protocol scenarios are "
                 "unsupported, and every divergence is listed with its analysis. It is not a full protocol-engine "
                 "conformance pass.")
    lines.append("")
    lines.append("## Non-claims and maintenance")
    lines.append("")
    for nc in report.get("non_claims") or []:
        lines.append(f"- {nc}")
    lines.append("")
    lines.append("The obligation/property/claim catalogs, models, mutants, ambiguity probes, conformance "
                 "regressions and this assurance case are regenerated together. Changing a normative "
                 "clause or implementation behavior without updating them fails the verification gate.")
    lines.append("")
    lines.append("## Re-execution")
    lines.append("")
    lines.append("```")
    lines.append("python3 scripts/verify_all.py --mode verify --baseline <commit> --offline")
    lines.append("python3 scripts/verify_all.py --mode verify-evidence --bundle <bundle-dir> --offline")
    lines.append("python3 scripts/validate_evidence.py --bundle <bundle-dir> --json")
    lines.append("```")
    lines.append("")
    return "\n".join(lines)


def write_report_outputs(report: dict, out_json: Path, out_md: Path):
    out_json.parent.mkdir(parents=True, exist_ok=True)
    out_md.parent.mkdir(parents=True, exist_ok=True)
    text = json.dumps(report, indent=2, sort_keys=True) + "\n"
    out_json.write_text(text, encoding="utf-8")
    out_md.write_text(render_markdown(report), encoding="utf-8")
    return {
        "json": str(out_json),
        "json_sha256": hashlib.sha256(text.encode()).hexdigest(),
        "markdown": str(out_md),
        "markdown_sha256": hashlib.sha256(render_markdown(report).encode()).hexdigest(),
        "report_digest": hermetic.digest_obj(report),
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--bundle", default=str(ROOT / "evaluation"))
    ap.add_argument("--out-json", default=str(ROOT / "evaluation" / "report.json"))
    ap.add_argument("--out-md", default=str(ROOT / "evaluation" / "report.md"))
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    rep = build_report(Path(args.root), Path(args.bundle))
    res = write_report_outputs(rep, Path(args.out_json), Path(args.out_md))
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({"ok": True, "report_digest": res["report_digest"]}, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
