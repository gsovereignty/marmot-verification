#!/usr/bin/env python3
"""Shared evidence-class claims and tool-evidence cross-validation helpers.

A property's claimed evidence class is derived structurally from its declared
checker, scope, kind and expected outcome.  The effective class is only
awarded when the executed aggregate tool evidence contains a matching row and
the per-property manifest agrees with the registry.  Missing, incomplete or
mismatched evidence degrades the effective class to "unverified".
"""
from __future__ import annotations

# proved-inductive-bounded-constants: an inductive invariant of the Quint model itself,
# checked by Apalache (scripts/inductive_checks.py) as init => IND, IND and step => IND'
# over every type-correct state, and IND => property. Unbounded in trace length, fixed
# at the model's constants and finite identifier domains.
INDUCTIVE_EVIDENCE_CLASS = "proved-inductive-bounded-constants"
INDUCTIVE_CHECKER = "apalache-inductive"
INDUCTIVE_TOOL = "quint verify --backend apalache (inductive: init, step, implication)"
ASSURANCE_EVIDENCE_CLASSES = {"proved-under-assumptions", "model-checked-bounded", INDUCTIVE_EVIDENCE_CLASS}
# Effective classes that discharge a core-safety property (spec/core-safety.yaml).
CORE_SAFETY_PROOF_CLASSES = {"proved-under-assumptions", INDUCTIVE_EVIDENCE_CLASS}
ALL_CLAIMED_EVIDENCE_CLASSES = [
    "proved-under-assumptions",
    INDUCTIVE_EVIDENCE_CLASS,
    "model-checked-bounded",
    "model-checked-liveness",
    "decision-table-check",
    "bounded-antecedent-unreached",
    "inductive-bounded-prestate",
    "proved-over-unlinked-model",
    "trace-witness",
    "bounded-simulation-invariant",
    "reference-oracle-self-test",
    "trace-validated",
    "ambiguity-probe",
]
ALL_EVIDENCE_CLASSES = ALL_CLAIMED_EVIDENCE_CLASSES + ["unverified", "uncovered"]
LEAN_ALLOWED_AXIOMS = {"propext", "Classical.choice", "Quot.sound"}
APALACHE_TOOL = "quint verify --backend apalache"
TLC_TOOL = "tlc"


def is_quint_backed_property(p: dict) -> bool:
    """Structural predicate matching the Quint protocol/property module
    simulation-backed property set (bounded_modelcheck._simulation_properties)."""
    if not isinstance(p, dict):
        return False
    model = p.get("model") or ""
    mod = p.get("property_module") or ""
    return (
        model.startswith("protocol/")
        and model.endswith(".qnt")
        and mod.startswith("properties/")
        and mod.endswith(".qnt")
        and bool(p.get("formal_predicate"))
        and bool(p.get("witness_run"))
    )


# Qualifiers that demote a tool result to a non-assurance class.
#   decision-table: the model's step only applies a pure decision function to
#     an enumerated input row and logs it, so a bounded check explores a lookup
#     table and not protocol behaviour over time.
#   unlinked-redefinition: the theorem is about definitions written by hand in
#     the proof assistant with no mechanical link to the checked Quint model.
#   antecedent-unreached: the bounded check passes, but the model checker
#     cannot reach the property's non-vacuity predicate within the same bound,
#     so the pass says nothing about the case the property is about.
#   bounded-prestate: the inductive step was checked only over pre-states whose
#     collections (lists) were generated up to a fixed length; extending it to
#     every length rests on an argument no tool checks, so it is not a proof.
EVIDENCE_QUALIFIERS = {
    "decision-table": ("model-checked-bounded", "decision-table-check"),
    "antecedent-unreached": ("model-checked-bounded", "bounded-antecedent-unreached"),
    "unlinked-redefinition": ("proved-under-assumptions", "proved-over-unlinked-model"),
    "bounded-prestate": (INDUCTIVE_EVIDENCE_CLASS, "inductive-bounded-prestate"),
}


def base_evidence_class(p: dict) -> str:
    """Class implied by checker/scope alone, before any demoting qualifier."""
    q = dict(p)
    q.pop("evidence_qualifier", None)
    return claimed_evidence_class(q)


def claimed_evidence_class(p: dict) -> str:
    qual = p.get("evidence_qualifier")
    if qual is not None:
        base = base_evidence_class(p)
        want = EVIDENCE_QUALIFIERS.get(qual)
        if want is None or want[0] != base:
            return "unclassified"
        return want[1]
    checker = p.get("checker")
    scope = (p.get("quantifiers") or {}).get("scope")
    if checker == "ambiguity-check":
        return "ambiguity-probe"
    if checker in ("implementation-conformance", "reference-oracle-self-test"):
        return "reference-oracle-self-test"
    if scope == "trace-replay":
        return "trace-validated"
    if scope in ("proof", "inductive") and checker in ("lean", "tlaps"):
        return "proved-under-assumptions"
    if checker == INDUCTIVE_CHECKER and scope == "inductive":
        return INDUCTIVE_EVIDENCE_CLASS
    if checker in ("apalache", "tlc") and scope == "bounded":
        return "model-checked-bounded"
    if checker == "tlc" and scope == "liveness":
        return "model-checked-liveness"
    if checker == "quint":
        return "trace-witness"
    return "unclassified"


def evidence_class_shape_errors(p: dict) -> list[str]:
    """Reject claims that do not name the class actually achieved by the
    declared checker/scope/kind/expected outcome combination."""
    errs: list[str] = []
    qual = p.get("evidence_qualifier")
    if qual is not None:
        want = EVIDENCE_QUALIFIERS.get(qual)
        if want is None:
            errs.append(f"unknown evidence_qualifier {qual!r}")
        elif base_evidence_class(p) != want[0]:
            errs.append(f"evidence_qualifier {qual!r} requires base class {want[0]!r}, "
                        f"got {base_evidence_class(p)!r}")
    checker = p.get("checker")
    q = p.get("quantifiers") or {}
    scope = q.get("scope")
    kind = p.get("kind")
    expected = p.get("expected_outcome")
    sim = is_quint_backed_property(p)
    if sim:
        if expected == "passed":
            if not ((checker == "apalache" and scope == "bounded")
                    or (checker == "lean" and scope == "proof")
                    or (checker == INDUCTIVE_CHECKER and scope == "inductive")):
                errs.append(
                    "simulation-backed expected-pass property must claim apalache/bounded, "
                    f"lean/proof or {INDUCTIVE_CHECKER}/inductive evidence, got checker={checker!r} scope={scope!r}"
                )
        elif expected == "falsified":
            if not (checker == "tlc" and scope == "bounded"):
                errs.append(
                    "simulation-backed expected-falsified property must claim tlc/bounded "
                    f"evidence, got checker={checker!r} scope={scope!r}"
                )
    else:
        if kind == "liveness":
            if not (checker == "tlc" and scope == "liveness" and expected == "passed"):
                errs.append(
                    "liveness property must claim tlc/liveness evidence with expected outcome "
                    f"passed, got checker={checker!r} scope={scope!r} expected={expected!r}"
                )
        elif kind == "ambiguity":
            if not (checker == "ambiguity-check" and scope == "bounded"):
                errs.append(
                    "ambiguity property must claim ambiguity-check/bounded evidence, got "
                    f"checker={checker!r} scope={scope!r}"
                )
        elif kind in ("implementation-conformance", "reference-oracle-self-test") or checker in (
                "implementation-conformance", "reference-oracle-self-test"):
            if not (checker in ("implementation-conformance", "reference-oracle-self-test")
                    and scope == "trace-replay"):
                errs.append(
                    "conformance/oracle property must claim trace-replay evidence, got "
                    f"checker={checker!r} scope={scope!r}"
                )
    if scope == "proof" and checker not in ("lean", "tlaps"):
        errs.append(f"scope {scope!r} requires proof checker lean/tlaps, got checker={checker!r}")
    if scope == "inductive" and checker not in ("lean", "tlaps", INDUCTIVE_CHECKER):
        errs.append(f"scope {scope!r} requires lean/tlaps or {INDUCTIVE_CHECKER}, got checker={checker!r}")
    if checker == INDUCTIVE_CHECKER:
        if scope != "inductive":
            errs.append(f"checker {INDUCTIVE_CHECKER} requires inductive scope, got scope={scope!r}")
        if not sim:
            errs.append(f"checker {INDUCTIVE_CHECKER} requires a Quint model and property module")
        if expected != "passed":
            errs.append(f"checker {INDUCTIVE_CHECKER} requires expected outcome passed")
        if p.get("evidence_qualifier") not in (None, "bounded-prestate"):
            errs.append(f"checker {INDUCTIVE_CHECKER} takes only the bounded-prestate evidence_qualifier")
        ind = p.get("inductive_invariant")
        if not (isinstance(ind, str) and ind.startswith("IND_")):
            errs.append(f"checker {INDUCTIVE_CHECKER} requires inductive_invariant IND_<name>")
    elif p.get("inductive_invariant") is not None:
        errs.append(f"inductive_invariant is only allowed with checker {INDUCTIVE_CHECKER}")
    if checker in ("lean", "tlaps") and scope not in ("proof", "inductive"):
        errs.append(f"checker {checker!r} requires proof/inductive scope, got scope={scope!r}")
    if checker == "apalache" and scope != "bounded":
        errs.append(f"checker apalache requires bounded scope, got scope={scope!r}")
    if scope == "liveness" and not (checker == "tlc" and kind == "liveness"):
        errs.append("liveness scope requires a tlc liveness property")
    if checker == "tlc":
        if scope == "liveness":
            if not (kind == "liveness" and expected == "passed"):
                errs.append("tlc liveness requires kind liveness and expected outcome passed")
        elif scope == "bounded":
            if not (sim and expected == "falsified"):
                errs.append("tlc bounded checker is only allowed for expected-falsified simulation-backed findings")
        else:
            errs.append("checker tlc requires liveness scope or bounded finding scope")
    if checker == "quint" and scope in ("proof", "inductive"):
        errs.append("quint checker cannot claim proof/inductive scope")
    return errs


def bmc_row_errors(pid: str, p: dict, row, aggregate_outcome=None) -> list[str]:
    errs: list[str] = []
    if aggregate_outcome is not None and aggregate_outcome != "passed":
        errs.append(f"CHECK-BOUNDED-MODELCHECK aggregate outcome {aggregate_outcome!r} != 'passed'")
    if not isinstance(row, dict):
        return errs + [f"missing CHECK-BOUNDED-MODELCHECK result row for {pid}"]
    expected = p.get("expected_outcome") or "passed"
    if row.get("expected_outcome") != expected:
        errs.append(f"bounded result expected_outcome {row.get('expected_outcome')!r} != {expected!r}")
    if row.get("outcome") != expected:
        errs.append(f"bounded result outcome {row.get('outcome')!r} != expected {expected!r}")
    for key in ("model", "property_module", "formal_predicate"):
        if row.get(key) != p.get(key):
            errs.append(f"bounded result {key} {row.get(key)!r} != {p.get(key)!r}")
    if expected == "passed":
        qual = p.get("evidence_qualifier")
        nv = row.get("nonvacuity")
        if qual == "decision-table":
            if nv is not None:
                errs.append("decision-table property carries nonvacuity reachability results")
        else:
            if not isinstance(nv, dict) or not nv:
                errs.append("bounded result lacks model-checker nonvacuity reachability results")
            elif qual == "antecedent-unreached":
                if all(v == "reached" for v in nv.values()):
                    errs.append("qualifier antecedent-unreached is stale: every predicate is reached")
            elif any(v != "reached" for v in nv.values()):
                errs.append("nonvacuity predicate not reached within the bound: "
                            + ", ".join(sorted(k for k, v in nv.items() if v != "reached")))
        if row.get("tool") != APALACHE_TOOL:
            errs.append(f"expected-pass bounded result tool {row.get('tool')!r} != {APALACHE_TOOL!r}")
        if row.get("outcome") != "passed":
            errs.append("expected-pass bounded result lacks Apalache pass")
    elif expected == "falsified":
        if row.get("tool") != TLC_TOOL:
            errs.append(f"expected-falsified bounded result tool {row.get('tool')!r} != {TLC_TOOL!r}")
        if row.get("outcome") != "falsified":
            errs.append("expected-falsified bounded result lacks TLC counterexample")
    return errs


def inductive_row_errors(pid: str, p: dict, row, aggregate_outcome=None) -> list[str]:
    """Row of scripts/inductive_checks.py --json for one apalache-inductive property."""
    errs: list[str] = []
    if aggregate_outcome is not None and aggregate_outcome != "passed":
        errs.append(f"CHECK-INDUCTIVE aggregate outcome {aggregate_outcome!r} != 'passed'")
    if not isinstance(row, dict):
        return errs + [f"missing CHECK-INDUCTIVE result row for {pid}"]
    for key in ("model", "property_module", "formal_predicate", "inductive_invariant"):
        if row.get(key) != p.get(key):
            errs.append(f"inductive result {key} {row.get(key)!r} != {p.get(key)!r}")
    if row.get("tool") != INDUCTIVE_TOOL:
        errs.append(f"inductive result tool {row.get('tool')!r} != {INDUCTIVE_TOOL!r}")
    if row.get("outcome") != "passed":
        errs.append(f"inductive result outcome {row.get('outcome')!r} != 'passed'")
    phases = row.get("phases") if isinstance(row.get("phases"), dict) else {}
    for ph in ("init", "step", "implication"):
        if (phases.get(ph) or {}).get("result") != "no_violation":
            errs.append(f"inductive phase {ph} did not pass")
    nv = row.get("nonvacuity") if isinstance(row.get("nonvacuity"), dict) else {}
    for key in ("init_satisfiable", "generator_nonempty", "reachable_witness"):
        if nv.get(key) is not True:
            errs.append(f"inductive non-vacuity {key} not established")
    mut = row.get("mutant") if isinstance(row.get("mutant"), dict) else {}
    if mut.get("killed") is not True:
        errs.append("inductive negative control mutant not killed")
    return errs


def lean_row_errors(pid: str, p: dict, row, aggregate_outcome=None, meta=None) -> list[str]:
    errs: list[str] = []
    if aggregate_outcome is not None and aggregate_outcome != "passed":
        errs.append(f"CHECK-LEAN-PROOFS aggregate outcome {aggregate_outcome!r} != 'passed'")
    if not isinstance(meta, dict):
        errs.append(f"missing spec/lean-proofs.yaml metadata for {pid}")
    if not isinstance(row, dict):
        return errs + [f"missing CHECK-LEAN-PROOFS result row for {pid}"]
    if row.get("outcome") != "passed":
        errs.append(f"Lean proof outcome {row.get('outcome')!r} != 'passed'")
    if row.get("kernel_check") != "passed":
        errs.append(f"Lean kernel_check {row.get('kernel_check')!r} != 'passed'")
    axioms = row.get("axioms")
    if not isinstance(axioms, list) or any(a not in LEAN_ALLOWED_AXIOMS for a in axioms):
        errs.append(f"Lean proof reports disallowed or missing axioms: {axioms!r}")
    if isinstance(meta, dict):
        if row.get("theorem") != meta.get("theorem"):
            errs.append(f"Lean theorem {row.get('theorem')!r} != registry {meta.get('theorem')!r}")
        if row.get("file") != meta.get("file"):
            errs.append(f"Lean file {row.get('file')!r} != registry {meta.get('file')!r}")
    return errs


def liveness_row_errors(pid: str, p: dict, row, aggregate_outcome=None) -> list[str]:
    errs: list[str] = []
    if aggregate_outcome is not None and aggregate_outcome != "passed":
        errs.append(f"CHECK-LIVENESS aggregate outcome {aggregate_outcome!r} != 'passed'")
    if not isinstance(row, dict):
        return errs + [f"missing CHECK-LIVENESS result row for {pid}"]
    if row.get("outcome") != "passed":
        errs.append(f"liveness outcome {row.get('outcome')!r} != 'passed'")
    for key in ("model", "property_module", "formal_predicate", "config", "unfair_config"):
        if row.get(key) != p.get(key):
            errs.append(f"liveness {key} {row.get(key)!r} != {p.get(key)!r}")
    fair = row.get("fair") if isinstance(row.get("fair"), dict) else {}
    unfair = row.get("unfair") if isinstance(row.get("unfair"), dict) else {}
    if fair.get("outcome") != "passed":
        errs.append(f"fair liveness run outcome {fair.get('outcome')!r} != 'passed'")
    if unfair.get("outcome") != "expected_counterexample":
        errs.append(f"unfair liveness control outcome {unfair.get('outcome')!r} != 'expected_counterexample'")
    return errs


def effective_evidence_class(p: dict, *, outcome, expected,
                             bmc_row=None, lean_row=None, live_row=None,
                             bmc_outcome=None, lean_outcome=None, live_outcome=None,
                             ind_row=None, ind_outcome=None,
                             lean_meta=None, ambiguity_probe=None, oracle_ok=None):
    """Return (effective_class, reasons).  Effective class is 'unverified'
    whenever the per-property manifest or matching aggregate tool row is
    missing, disagrees with the registry or reports a non-passing result."""
    pid = p.get("property_id") or ""
    claimed = claimed_evidence_class(p)
    if claimed == "unclassified":
        return "unverified", ["property evidence class is unclassified"]
    if outcome is None:
        return "unverified", ["missing per-property check manifest"]
    exp = expected if expected is not None else (p.get("expected_outcome") or "passed")
    if outcome != exp:
        return "unverified", [f"per-property manifest outcome {outcome!r} != expected {exp!r}"]
    errs: list[str] = []
    if claimed in ("ambiguity-probe", "reference-oracle-self-test", "trace-validated"):
        if claimed == "ambiguity-probe" and isinstance(ambiguity_probe, dict):
            probe_out = ambiguity_probe.get("outcome")
            if probe_out is not None and probe_out != exp:
                errs.append(f"ambiguity probe outcome {probe_out!r} != expected {exp!r}")
        if claimed == "reference-oracle-self-test" and oracle_ok is False:
            errs.append("reference-oracle self-test did not report ok=true")
        return (claimed, []) if not errs else ("unverified", errs)
    if claimed in (INDUCTIVE_EVIDENCE_CLASS, "inductive-bounded-prestate"):
        errs.extend(inductive_row_errors(pid, p, ind_row, aggregate_outcome=ind_outcome))
    elif is_quint_backed_property(p):
        errs.extend(bmc_row_errors(pid, p, bmc_row, aggregate_outcome=bmc_outcome))
    if claimed in ("model-checked-bounded", "decision-table-check", "bounded-antecedent-unreached",
                   INDUCTIVE_EVIDENCE_CLASS, "inductive-bounded-prestate"):
        pass
    elif claimed in ("proved-under-assumptions", "proved-over-unlinked-model"):
        errs.extend(lean_row_errors(pid, p, lean_row, aggregate_outcome=lean_outcome, meta=lean_meta))
    elif claimed == "model-checked-liveness":
        errs.extend(liveness_row_errors(pid, p, live_row, aggregate_outcome=live_outcome))
    else:
        errs.append(f"unsupported claimed evidence class {claimed!r}")
    if errs:
        return "unverified", errs
    return claimed, []
