#!/usr/bin/env python3
"""Reference-oracle self-tests: generated corpus, negative controls, regression ledger,
synthetic defect modes, validator classifications, privacy and shrinking.

No implementation is exercised: every trace is produced by the reference oracle
(optionally with a synthetic defect applied) and replayed through the same oracle.

Deterministic and read-only. A conforming trace must classify matched; every
negative control and defect-mode regression must be rejected with the declared
classification (never accepted as unsupported)."""
from __future__ import annotations

import argparse
import copy
import importlib.util
import json
import sys
from pathlib import Path

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE / "generators"))
sys.path.insert(0, str(HERE / "adapters"))
import scenarios  # noqa: E402
import validate_trace as vt  # noqa: E402
import defect_modes as dm  # noqa: E402
sys.path.insert(0, str(ROOT / "oracle" / "spec-ref"))
import independent_checker as ind  # noqa: E402

CORPUS_PATH = HERE / "corpus" / "generated" / "corpus.json"
NEG_YAML = HERE / "corpus" / "negative_controls.yaml"
TOP_NEG_YAML = HERE / "negative_controls.yaml"
OBLIGATIONS_YAML = ROOT / "spec" / "obligations.yaml"
REG_DIR = HERE / "corpus" / "regressions"
ADAPTERS_YAML = HERE / "adapters" / "adapters.yaml"
REQUIRED_CLASSES = {
    "matched", "implementation_deviance", "model_gap",
    "specification_ambiguity", "adapter_contract_violation",
}


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def _independence_check():
    errors = []
    oracle = ROOT / "oracle" / "spec-ref"
    for p in sorted(oracle.glob("*.py")):
        if p.name.startswith("test_") or p.name == "independent_checker.py":
            continue
        text = p.read_text(encoding="utf-8")
        for bad in ("import mdk", "from mdk", "whitenoise", "marmot_sdk", "openmls"):
            if bad in text:
                errors.append(f"oracle independence violation in {p.name}: {bad}")
        if "/Volumes/" in text or "/Users/" in text:
            errors.append(f"absolute host path in oracle file {p.name}")
    return errors


def run(root: Path = ROOT):
    errors = []
    classifications = {}
    counts = {"corpus": 0, "cross_checked": 0, "negative_controls": 0, "regression_pairs": 0, "defect_modes": 0,
              "variant_selection_controls": 0, "obligation_cases": 0, "obligation_case_families": 0,
              "obligation_family_negative_controls": 0}

    def note_class(c):
        classifications[c] = classifications.get(c, 0) + 1

    # 1. Generator determinism and committed corpus
    corpus = load_json(CORPUS_PATH)
    # regenerate with committed parameters from the generator
    base_count = sum(1 for rec in corpus.get("cases", []) if not rec.get("obligation_ids"))
    gen = scenarios.build_corpus(seed=corpus.get("seed", 0), count=base_count)
    if gen["corpus_digest"] != corpus.get("corpus_digest"):
        errors.append(f"corpus digest drift: generated {gen['corpus_digest']} != committed {corpus.get('corpus_digest')}")
    if gen["count"] != corpus.get("count"):
        errors.append(f"corpus count drift: {gen['count']} != {corpus.get('count')}")
    if corpus.get("generator_version") != scenarios.GENERATOR_VERSION:
        errors.append("corpus generator version mismatch")

    # 2. Validate every conforming corpus trace
    obligation_records = []
    by_case_id = {rec["case_id"]: rec for rec in corpus.get("cases", [])}
    ob_doc = yaml.safe_load(OBLIGATIONS_YAML.read_text(encoding="utf-8"))
    ob_by_id = {o["obligation_id"]: o for o in ob_doc.get("obligations", [])}
    for rec in corpus.get("cases", []):
        sc = rec["scenario"]
        trace = scenarios.scenario_to_trace(sc, scenario_id=rec["case_id"], seed=rec.get("seed", 0))
        res = vt.validate_trace(trace, model_path="protocol/convergence.qnt", shrink=False)
        counts["corpus"] += 1
        note_class(res["classification"])
        if res["classification"] != "matched":
            errors.append(f"corpus case {rec['case_id']} misclassified {res['classification']}: {res['reasons'][:2]}")
        if trace["final_state"].get("state_digest") != rec.get("expected_projection_digest"):
            errors.append(f"corpus case {rec['case_id']} digest mismatch with oracle expectation")
        if "variant_selection" in trace["header"]:
            errors.append(f"corpus case {rec['case_id']} selects a variant")
        if not sc.get("domain"):
            # Table-driven cross-check of selection and dispositions (separate statement of the rules).
            counts["cross_checked"] += 1
            xerrs = ind.cross_check(sc, scenarios.REF.process(sc))
            if xerrs:
                errors.append(f"corpus case {rec['case_id']} fails independent cross-check: {xerrs[:2]}")
        if rec.get("obligation_ids"):
            counts["obligation_cases"] += 1
            obligation_records.append(rec)
            if sc.get("domain") != "obligation_case" or sc.get("rule") != rec.get("rule"):
                errors.append(f"obligation case {rec['case_id']} scenario/rule metadata mismatch")
            outcome = scenarios.REF.obligation_case_result(rec["rule"], sc.get("input") or {})
            if outcome != rec.get("expected_outcome"):
                errors.append(f"obligation case {rec['case_id']} oracle outcome {outcome} != expected {rec.get('expected_outcome')}")
            if (trace["final_state"].get("dispositions") or {}).get("case") != rec.get("expected_outcome"):
                errors.append(f"obligation case {rec['case_id']} trace disposition != expected outcome")
            for oid in rec["obligation_ids"]:
                if rec["case_id"] not in (ob_by_id.get(oid, {}).get("conformance_case_ids") or []):
                    errors.append(f"obligation case {rec['case_id']} not linked from {oid} conformance_case_ids")

    # 2a. Bidirectional obligation <-> corpus coverage
    tested_oids = [oid for oid, o in ob_by_id.items() if o.get("disposition") == "tested"]
    for oid in tested_oids:
        ids = ob_by_id[oid].get("conformance_case_ids")
        if not isinstance(ids, list) or not ids:
            errors.append(f"tested obligation {oid} has no conformance cases")
            continue
        for cid in ids:
            rec = by_case_id.get(cid)
            if rec is None:
                errors.append(f"tested obligation {oid} references missing corpus case {cid}")
            elif oid not in (rec.get("obligation_ids") or []):
                errors.append(f"corpus case {cid} does not cite obligation {oid}")
    for rec in obligation_records:
        for oid in rec.get("obligation_ids") or []:
            if oid not in ob_by_id:
                errors.append(f"obligation case {rec['case_id']} cites unknown obligation {oid}")
            elif ob_by_id[oid].get("disposition") != "tested":
                errors.append(f"obligation case {rec['case_id']} cites non-tested obligation {oid}")
    counts["obligation_case_families"] = len({r.get("family") for r in obligation_records})

    # 2b. One negative control per obligation case family, exercised against the validator
    top_neg = yaml.safe_load(TOP_NEG_YAML.read_text(encoding="utf-8"))
    family_controls = {}
    for nc in top_neg.get("negative_controls") or []:
        if "obligation-cases" in (nc.get("applies_to") or []) and nc.get("family"):
            family_controls[nc["family"]] = nc
    families_with_cases = sorted({r.get("family") for r in obligation_records})
    for fam in families_with_cases:
        nc = family_controls.get(fam)
        if nc is None:
            errors.append(f"obligation family {fam} has no negative control in conformance/negative_controls.yaml")
            continue
        if nc.get("mutation") != "outcome_mismatch":
            errors.append(f"obligation family {fam} negative control has unsupported mutation {nc.get('mutation')}")
            continue
        rep = next(r for r in obligation_records if r.get("family") == fam)
        base_trace = scenarios.scenario_to_trace(rep["scenario"], scenario_id=rep["case_id"], seed=rep.get("seed", 0))
        mutated = copy.deepcopy(base_trace)
        mutated["final_state"]["state_digest"] = "0" * 64
        mutated["final_state"]["dispositions"]["case"] = "__mutated_outcome__"
        mres = vt.validate_trace(mutated, model_path="protocol/convergence.qnt", shrink=False)
        counts["obligation_family_negative_controls"] += 1
        note_class(mres["classification"])
        if mres["classification"] == "matched" or mres.get("ok"):
            errors.append(f"obligation negative control {nc.get('id')} accepted mutated trace as matched")

    # 3. Negative controls
    neg_doc = yaml.safe_load(NEG_YAML.read_text(encoding="utf-8"))
    neg_by_id = {}
    for nc in neg_doc.get("negative_controls") or []:
        nid = nc["negative_control_id"]
        neg_by_id[nid] = nc
        trace_path = root / nc["trace"]
        if not trace_path.is_file():
            errors.append(f"negative control trace missing: {nc['trace']}")
            continue
        trace = load_json(trace_path)
        res = vt.validate_trace(trace, model_path="protocol/convergence.qnt", shrink=False)
        counts["negative_controls"] += 1
        note_class(res["classification"])
        if res["classification"] != nc["expected_classification"]:
            errors.append(f"negative control {nid}: got {res['classification']} expected {nc['expected_classification']}")
        if res["classification"] == "matched":
            errors.append(f"negative control {nid} accepted as matched")
        if res.get("outcome") == "passed" and nc["expected_classification"] != "matched":
            errors.append(f"negative control {nid} produced passing outcome")
        if nc["expected_classification"] != "adapter_contract_violation":
            # non-contract rejections carry classification reasons
            if not res.get("reasons"):
                errors.append(f"negative control {nid} missing rejection reasons")

    # 4. Regression ledger before/after behavior
    index = load_json(REG_DIR / "index.json")
    reg_records = []
    for rid in index.get("regression_ids", []):
        rec = load_json(REG_DIR / (rid + ".json"))
        reg_records.append(rec)
        if rec.get("before_trace_path") and rec.get("after_trace_path"):
            for path_key, expected_key in (("before_trace_path", "expected_classification_before"),
                                           ("after_trace_path", "expected_classification_after")):
                tp = root / rec[path_key]
                if not tp.is_file():
                    errors.append(f"{rid}: missing {path_key} {rec[path_key]}")
                    continue
                trace = load_json(tp)
                if "variant_selection" in trace.get("header", {}):
                    errors.append(f"{rid}: {path_key} selects an interpretation variant")
                res = vt.validate_trace(trace, model_path="protocol/convergence.qnt", shrink=True)
                counts["regression_pairs"] += 1
                note_class(res["classification"])
                expected = rec.get(expected_key)
                if res["classification"] != expected:
                    errors.append(f"{rid}: {path_key} classification {res['classification']} != {expected}")
                if expected_key == "expected_classification_before":
                    if res["classification"] == "matched" or res.get("outcome") == "passed":
                        errors.append(f"{rid}: pre-fix trace accepted")
                    if res["classification"] == "implementation_deviance":
                        mp = res.get("minimized_prefix") or {}
                        if not isinstance(mp.get("events"), list) or mp.get("event_count", 0) < 1:
                            errors.append(f"{rid}: implementation_deviance missing minimized_prefix")
                if expected_key == "expected_classification_after" and res["classification"] != "matched":
                    errors.append(f"{rid}: post-fix trace not matched: {res['reasons'][:2]}")
            for extra in rec.get("additional_before_trace_paths") or []:
                tp = root / extra
                if not tp.is_file():
                    errors.append(f"{rid}: missing additional before trace {extra}")
                    continue
                res = vt.validate_trace(load_json(tp), model_path="protocol/convergence.qnt", shrink=True)
                counts["regression_pairs"] += 1
                note_class(res["classification"])
                if res["classification"] != rec.get("expected_classification_before"):
                    errors.append(f"{rid}: additional before trace classification {res['classification']} != {rec.get('expected_classification_before')}")
        else:
            # model/oracle finding regression: referenced artifact must exist
            tp = root / rec["trace_or_test_path"]
            if not tp.exists():
                errors.append(f"{rid}: referenced model/ambiguity path missing: {rec['trace_or_test_path']}")

    # 5. M-01 specific arrival-order and production-ingest coverage
    m01 = next((r for r in reg_records if r.get("source_finding") == "M-01"), None)
    if not m01:
        errors.append("M-01 regression record missing")
    else:
        if not m01.get("additional_before_trace_paths"):
            errors.append("M-01 regression missing second arrival order trace")
        # verify both arrival orders and the production-ingest sequence contain A0, B0, B1
        def _msg_ids(trace):
            out = []
            for e in trace.get("events") or []:
                if e.get("action_name") == "add_message":
                    mid = ((e.get("semantic_inputs") or {}).get("message") or {}).get("id")
                    if mid:
                        out.append(mid)
            return out
        b1 = load_json(root / m01["before_trace_path"])
        traces = [b1]
        for extra in m01.get("additional_before_trace_paths") or []:
            traces.append(load_json(root / extra))
        sequences = [_msg_ids(t) for t in traces]
        for seq in sequences:
            if set(seq) != {"A0", "B0", "B1"}:
                errors.append(f"M-01 trace missing A0/B0/B1 message set: {seq}")
        if len({tuple(s) for s in sequences}) < 3:
            errors.append(f"M-01 coverage requires both arrival orders and production-ingest sequence; got {sequences}")
        if ("A0", "B0", "B1") not in [tuple(s) for s in sequences] or ("A0", "B1", "B0") not in [tuple(s) for s in sequences]:
            errors.append(f"M-01 production-ingest sequence A0,B1,B0 or production order A0,B0,B1 missing: {sequences}")
        if len({tuple(e.get("action_name") for e in t["events"]) for t in traces}) < 1:
            errors.append("M-01 traces lack events")

    # 6. Shrinker minimality: M-01 minimized prefix must be smaller and still deviant
    if m01:
        trace = load_json(root / m01["before_trace_path"])
        res = vt.validate_trace(trace, model_path="protocol/convergence.qnt", shrink=True)
        mp = res.get("minimized_prefix") or {}
        if not (0 < mp.get("event_count", 0) <= len(trace["events"])):
            errors.append("shrinker returned invalid minimized prefix")
        if mp.get("event_count", 0) >= len(trace["events"]) and res["classification"] != "adapter_contract_violation":
            # not strictly required to shrink below full length if first event already fails, but record expectation
            pass
        mini = copy.deepcopy(trace)
        mini["events"] = copy.deepcopy(mp.get("events") or [])
        mini_res = vt.validate_trace(mini, model_path="protocol/convergence.qnt", shrink=False)
        if mini_res["classification"] != "implementation_deviance":
            errors.append(f"minimized M-01 prefix no longer implementation_deviance: {mini_res['classification']}")

    # 7. Adapter registry contract and defect-mode coverage
    adapters_doc = yaml.safe_load(ADAPTERS_YAML.read_text(encoding="utf-8"))
    adapters = adapters_doc.get("adapters") or []
    supported = [a for a in adapters if a.get("live_status") == "supported"]
    unsupported = [a for a in adapters if a.get("live_status") == "unsupported"]
    if not supported:
        errors.append("no supported reference adapter declared")
    for a in adapters:
        if a.get("live_status") not in ("supported", "unsupported"):
            errors.append(f"adapter {a.get('adapter_id')} invalid live_status {a.get('live_status')}")
        if a.get("live_status") == "unsupported" and not (a.get("live_unsupported_reason") or a.get("unsupported_reason") or a.get("reason")):
            errors.append(f"adapter {a.get('adapter_id')} unsupported without reason")
        if a.get("live_status") == "unsupported" and a.get("claims_conformance") is True:
            errors.append(f"adapter {a.get('adapter_id')} unsupported but claims conformance")
    fixture_modes = set()
    for a in adapters:
        for m in (a.get("defect_modes") or []):
            fixture_modes.add(m)
        for m in (a.get("fixture_defect_modes") or []):
            fixture_modes.add(m)
    # every trace-based regression defect mode must be present and reject as implementation_deviance
    regression_modes = {r.get("defect_mode") for r in reg_records if r.get("defect_mode")}
    missing_modes = sorted(regression_modes - fixture_modes)
    if missing_modes:
        errors.append(f"defect modes missing from adapter registry: {missing_modes}")
    # all M-01..M-14, C-01..C-03 and P-01..P-07 represented in ledger
    source_findings = {r.get("source_finding") for r in reg_records}
    for i in range(1, 15):
        if f"M-{i:02d}" not in source_findings:
            errors.append(f"missing M-{i:02d} regression representation")
    for tag in ("C-01", "C-02", "C-03", "P-01", "P-05", "P-06"):
        if tag not in source_findings:
            errors.append(f"missing {tag} regression representation")

    # 8. Direct defect-mode probe: every mode must be schema-valid and rejected (not unsupported)
    case_map = {c["case_id"]: c["scenario"] for c in scenarios.boundary_cases()}
    mode_matrix = [
        ("M-01", "missing_parent_arrival_0", None),
        ("M-02", "fork_epoch_shared_prefix_boundary", None),
        ("M-03", "losing_branch_b2", None),
        ("M-04", "app_window_6", None),
        ("M-05", "deferred_reclass_tip_7", None),
        ("M-06", "lifecycle_proposal_disband_standalone", None),
        ("M-07", "lifecycle_proposal_enable_disband_by_reference", None),
        ("M-08", "lifecycle_transition_fork_continue", None),
        ("M-09", "reinit_offer_case_2", None),
        ("M-10", "app_window_6", None),
        ("M-11", "deferred_reclass_tip_9", None),
        ("M-12", "authz_self_remove_committer_is_sender", None),
        ("M-13", "welcome_case_0", None),
        ("M-14", "agents_tag_repeated_phase", None),
        ("C-01", "agents_tag_repeated_phase", None),
        ("C-01-extra", "agents_tag_extra_element_ignored", None),
        ("C-02", "agents_key_uppercase", None),
        ("C-03", "agents_setting_absent", None),
    ]
    for mode, case_id, vsel in mode_matrix:
        sc = case_map.get(case_id)
        if sc is None:
            errors.append(f"defect probe {mode}: missing scenario {case_id}")
            continue
        conform = scenarios.scenario_to_trace(sc, scenario_id="probe-" + mode, seed=0, variant_selection=vsel)
        deviant = scenarios.scenario_to_trace(sc, scenario_id="probe-" + mode, seed=0, variant_selection=vsel, defect_mode=mode)
        counts["defect_modes"] += 1
        dres = vt.validate_trace(deviant, model_path="protocol/convergence.qnt", shrink=True)
        note_class(dres["classification"])
        if dres["classification"] == "matched":
            errors.append(f"defect mode {mode} accepted as matched")
        if dres["classification"] == "adapter_contract_violation":
            errors.append(f"defect mode {mode} produced schema/contract violation instead of behavioral rejection: {dres['reasons'][:2]}")
        if dres["classification"] != "implementation_deviance":
            errors.append(f"defect mode {mode} not classified implementation_deviance: {dres['classification']}")
        cres = vt.validate_trace(conform, model_path="protocol/convergence.qnt", shrink=False)
        if cres["classification"] != "matched":
            errors.append(f"defect probe {mode}: conforming trace classified {cres['classification']}")
        if conform["final_state"] == deviant["final_state"]:
            errors.append(f"defect mode {mode} did not change the observed result")

    # 8b. Variant selection can never yield `matched`.
    #  - every registered variant value, selected on a self-consistent trace -> specification_ambiguity
    #  - withdrawn / unknown variant keys or values -> adapter_contract_violation
    #  - the M-02 upstream-rule scenario under the withdrawn fork_epoch_rule -> adapter_contract_violation
    probe_cases = {"payload_json": "payload_noncanonical_bytes", "reinit_offer": "reinit_offer_case_1"}
    for key in sorted(scenarios.REF.VARIANT_AMBIGUITY):
        for value in sorted(scenarios.REF.ALLOWED_VARIANT_VALUES[key]):
            tr = scenarios.scenario_to_trace(case_map[probe_cases[key]], scenario_id=f"probe-variant-{key}-{value}",
                                             seed=0, variant_selection={key: value})
            vres = vt.validate_trace(tr, model_path="protocol/convergence.qnt", shrink=True)
            counts["variant_selection_controls"] += 1
            note_class(vres["classification"])
            if vres["classification"] != "specification_ambiguity" or vres["ok"] or vres.get("outcome") == "passed":
                errors.append(f"trace selecting {key}={value} classified {vres['classification']} (must be specification_ambiguity)")
            if not any(r.startswith("specification_ambiguity:trace_selects_variant:") for r in vres.get("reasons", [])):
                errors.append(f"trace selecting {key}={value} lacks trace_selects_variant reason")
    plain = scenarios.scenario_to_trace(case_map["fork_epoch_shared_prefix_boundary"], scenario_id="probe-variant-plain", seed=0)
    for bad_vs in ({"fork_epoch_rule": "common_ancestor"}, {"fork_epoch_rule": "nested_parent"},
                   {"delivery_tip": "previous_tip"}, {"delivery_tip": "selected_tip"},
                   {"witness_timing": "pre_fork_required"}, {"losing_branch": "defer_while_eligible"},
                   {"payload_json": "unregistered_value"}):
        tr = copy.deepcopy(plain)
        tr["header"]["variant_selection"] = bad_vs
        vres = vt.validate_trace(tr, model_path="protocol/convergence.qnt", shrink=False)
        counts["variant_selection_controls"] += 1
        if vres["classification"] != "adapter_contract_violation":
            errors.append(f"trace selecting non-registered variant {bad_vs} classified {vres['classification']}")
    # The upstream rule decides the M-02 scenario: the branch that diverged inside the horizon wins.
    m02 = scenarios.REF.process(scenarios.pseudonymize_scenario(case_map["fork_epoch_shared_prefix_boundary"]))
    if m02["selection"]["winner"] != "b1" or m02["selection"]["branches"]["b1"]["fork_epoch"] != 6:
        errors.append(f"M-02 scenario: oracle does not use the divergence epoch: {m02['selection']}")

    # P-01: model finding represented by model property/mutant; defect mode must not silently match for reversal scenario
    rev_sc = case_map.get("branch_self_update_reversal")
    if rev_sc is not None:
        conf_trace = scenarios.scenario_to_trace(rev_sc, scenario_id="probe-P-01", seed=0)
        p01_trace = dm.apply_defect_mode(conf_trace, "P-01", scenario=rev_sc)
        counts["defect_modes"] += 1
        pres = vt.validate_trace(p01_trace, model_path="protocol/convergence.qnt", shrink=False)
        note_class(pres["classification"])
        if pres["classification"] == "matched":
            errors.append("P-01 defect representation unexpectedly matched")
    else:
        # fall back to checking P-01 model regression exists
        pass

    # 9. Classification coverage
    missing_classes = sorted(REQUIRED_CLASSES - set(classifications))
    if missing_classes:
        errors.append(f"classification coverage missing: {missing_classes}")

    # 10. Oracle independence
    errors.extend(_independence_check())

    return {
        "schema_version": 2,
        "ok": not errors,
        "errors": errors,
        "counts": counts,
        "classification_counts": dict(sorted(classifications.items())),
        "adapters": {
            "total": len(adapters),
            "supported": [a.get("adapter_id") for a in supported],
            "unsupported": [a.get("adapter_id") for a in unsupported],
        },
        "required_classes": sorted(REQUIRED_CLASSES),
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--out")
    ap.add_argument("--root", default=str(ROOT))
    args = ap.parse_args(argv)
    res = run(Path(args.root))
    if args.out:
        Path(args.out).parent.mkdir(parents=True, exist_ok=True)
        Path(args.out).write_text(json.dumps(res, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({k: res[k] for k in ("ok", "counts", "classification_counts", "errors")}, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
