#!/usr/bin/env python3
"""Build deterministic regression ledger, minimal before/after traces, negative
control fixtures, and verify expected validator classifications.

Direction of every trace pair: the "after" trace is the reference oracle's own
output under its defaults (the readings upstream states) with no variant
selection, and must classify `matched`; the "before" trace is that output with
one synthetic defect applied and must classify `implementation_deviance`. No
pair selects an interpretation variant, so a non-upstream reading can never be
the conforming side.

Default run writes the corpus; --check verifies it without writing."""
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
sys.path.insert(0, str(ROOT / "conformance" / "generators"))
sys.path.insert(0, str(ROOT / "conformance"))
sys.path.insert(0, str(ROOT / "conformance" / "adapters"))
import scenarios  # noqa: E402
import validate_trace as vt  # noqa: E402
import defect_modes as dm  # noqa: E402

REGRESSIONS_DIR = ROOT / "conformance" / "corpus" / "regressions"
TRACES_DIR = REGRESSIONS_DIR / "traces"
NEG_DIR = ROOT / "conformance" / "corpus" / "negative_controls"

# finding -> (scenario case_id, defect mode, variant_selection, adapter_id, before commit, after label)
TRACE_FINDINGS = [
    ("M-01", "REG-M-01", "missing_parent_arrival_0", "M-01", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-CONV-PARENT-01", "missing-parent child is deferred and revivable, never terminalized before parent arrival"),
    ("M-02", "REG-M-02", "fork_epoch_shared_prefix_boundary", "M-02", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-CONV-FORK-01", "fork_epoch derives from divergence epoch, not shared canonical prefix minimum"),
    ("M-03", "REG-M-03", "losing_branch_b2", "M-03", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-CONV-DISP-01", "application message decrypting only on losing eligible branch is invalidated, not deferred"),
    ("M-04", "REG-M-04", "app_window_6", "M-04", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-CONV-CLOCK-01", "BeyondAnchor/BeyondAppRetention messages are stale, not invalidated"),
    ("M-05", "REG-M-05", "deferred_reclass_tip_7", "M-05", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-CONV-SOURCE-EPOCH-01", "deferred commit expiry uses authenticated source_epoch, not fork_epoch"),
    ("M-06", "REG-M-06", "lifecycle_proposal_disband_standalone", "M-06", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-AUTHZ-AUTH-01", "standalone lifecycle=disbanded proposal is rejected"),
    ("M-07", "REG-M-07", "lifecycle_proposal_enable_disband_by_reference", "M-07", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-AUTHZ-AUTH-01", "by-reference enable_disband proposal accepted when required shape/component hold"),
    ("M-08", "REG-M-08", "lifecycle_transition_fork_continue", "M-08", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-LIFE-RECOVER-01", "Recovering lifecycle is retained and observable after admitting candidate"),
    ("M-09", "REG-M-09", "reinit_offer_case_2", "M-09", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-REINIT-DEADLINE-01", "ReInit abandonment offer selection enforces leaf binding and new_extensions"),
    ("M-10", "REG-M-10", "app_window_6", "M-10", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-RET-APPWIN-01", "delivery app-window uses selected branch resulting canonical tip"),
    ("M-11", "REG-M-11", "deferred_reclass_tip_9", "M-11", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-RET-RECLASS-01", "deferred commit crossing epoch horizon is reclassified stale using live canonical tip"),
    ("M-12", "REG-M-12", "authz_self_remove_committer_is_sender", "M-12", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-AUTHZ-AUTH-01", "SelfRemove committer cannot be leaving sender; source-epoch admin checks enforced"),
    ("M-13", "REG-M-13", "welcome_case_0", "M-13", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-REINIT-WELCOME-01", "non-ReInit Welcome with 0x8010 at epoch 1 follows ordinary join for unknown predecessor"),
    ("M-14", "REG-M-14", "agents_tag_repeated_phase", "M-14", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-AGENT-TAG-01", "repeated phase tag is ignored and kind 9 message is ordinary chat"),
    ("C-01", "REG-C-01", "agents_tag_repeated_phase", "C-01", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-AGENT-TAG-01", "repeated phase tag is ignored; extra tag element is ignored when reading second element"),
    ("C-01-extra", "REG-C-01-EXTRA", "agents_tag_extra_element_ignored", "C-01-extra", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-AGENT-TAG-01", "tag with third element still supplies second element phase=commentary"),
    ("C-02", "REG-C-02", "agents_key_uppercase", "C-02", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-AGENT-KEY-01", "rights-holder account keys must be exactly 64 lowercase hex with exact comparison"),
    ("C-03", "REG-C-03", "agents_setting_absent", "C-03", None, "synthetic-defect-fixture", "synthetic-fixture", "conforming-fixture",
     "P-AGENT-SETTING-01", "absent harness setting options are not fabricated"),
]

MODEL_FINDINGS = [
    ("P-01", "REG-P-01", "properties/convergence_properties.qnt", "P-CONV-DEPTH-01",
     "Self-update elongation cannot reverse accepted admin removal", "falsified-with-ambiguity", "2f213a42850c", "spec-resolution-required"),
    # P-04 (fork_epoch ambiguity) is withdrawn: upstream defines fork_epoch (convergence.md L236).
    # The upstream rule is covered by the REG-M-02 trace pair.
    ("P-05", "REG-P-05", "oracle/variants/payload_json_variants.py", "P-AMB-PAYLOAD-01",
     "Marmot app payload canonical JSON byte form for state-selecting decoding", "falsified-with-ambiguity", "2f213a42850c", "spec-resolution-required"),
    ("P-06", "REG-P-06", "oracle/variants/reinit_offer_variants.py", "P-AMB-REINIT-01",
     "Draft ReInit commit validity with creator-private staged offers", "falsified-with-ambiguity", "2f213a42850c", "spec-resolution-required"),
]


def _case_map():
    return {c["case_id"]: c["scenario"] for c in scenarios.boundary_cases()}


def _write_json(path: Path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(obj, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def _orphans(ledger_records, emitted):
    """Generated corpus files that the current generator no longer produces."""
    keep = set(emitted) | {str((REGRESSIONS_DIR / (r["regression_id"] + ".json")).relative_to(ROOT)) for r in ledger_records}
    keep.add(str((REGRESSIONS_DIR / "index.json").relative_to(ROOT)))
    found = sorted(list(REGRESSIONS_DIR.glob("*.json")) + list(TRACES_DIR.glob("*.json")) + list(NEG_DIR.glob("*.json")))
    return [str(p.relative_to(ROOT)) for p in found if str(p.relative_to(ROOT)) not in keep]


def _props():
    doc = yaml.safe_load((ROOT / "spec" / "properties.yaml").read_text())
    return {p["property_id"]: p for p in doc["properties"]}


def _obligations_for(prop_id, props):
    p = props.get(prop_id)
    if not p:
        return []
    return list(p.get("owning_obligation_ids") or [])[:8]


def build(check_only=False, json_out=False):
    cases = _case_map()
    props = _props()
    errors = []
    ledger_records = []
    neg_controls = []
    if not check_only:
        TRACES_DIR.mkdir(parents=True, exist_ok=True)
        NEG_DIR.mkdir(parents=True, exist_ok=True)

    emitted = set()
    removed = []

    def emit_trace(path, trace):
        rel = str(path.relative_to(ROOT))
        emitted.add(rel)
        if check_only:
            text = json.dumps(trace, indent=2, sort_keys=True) + "\n"
            if not path.is_file() or path.read_text(encoding="utf-8") != text:
                errors.append(f"stale trace file: {rel}")
            return rel
        _write_json(path, trace)
        return rel

    for finding, reg_id, case_id, dmode, vsel, adapter_id, before_commit, after_commit, prop_id, expected in TRACE_FINDINGS:
        if case_id not in cases:
            errors.append(f"missing scenario case {case_id} for {finding}")
            continue
        if vsel:
            errors.append(f"{reg_id}: regression pairs must not select an interpretation variant")
            continue
        sc = cases[case_id]
        before = scenarios.scenario_to_trace(
            sc, scenario_id=reg_id + "-before", seed=0, adapter_id="synthetic-defect-fixture",
            adapter_version="synthetic-defect-1.0", implementation_commit="synthetic-fixture",
            implementation_tree_digest="synthetic-defect-fixture-tree",
            variant_selection=vsel, defect_mode=dmode)
        after = scenarios.scenario_to_trace(
            sc, scenario_id=reg_id + "-after", seed=0, adapter_id="reference-conforming-adapter",
            adapter_version="1.0.0", implementation_commit="reference-model",
            implementation_tree_digest="reference-oracle-tree",
            variant_selection=vsel)
        bres = vt.validate_trace(before, model_path="protocol/convergence.qnt", shrink=True)
        ares = vt.validate_trace(after, model_path="protocol/convergence.qnt", shrink=True)
        expected_before = "implementation_deviance"
        if bres["classification"] != expected_before:
            errors.append(f"{reg_id}: before classification {bres['classification']} != {expected_before}: {bres['reasons']}")
        if ares["classification"] != "matched":
            errors.append(f"{reg_id}: after classification {ares['classification']} != matched: {ares['reasons']}")
        if "variant_selection" in after["header"] or "variant_selection" in before["header"]:
            errors.append(f"{reg_id}: regression trace carries a variant selection")
        if after["final_state"]["state_digest"] != scenarios.REF.process(scenarios.pseudonymize_scenario(sc))["projection_digest"]:
            errors.append(f"{reg_id}: after trace is not the oracle default result")
        if before["final_state"] == after["final_state"]:
            errors.append(f"{reg_id}: defect mode {dmode} did not change the result")
        before_path = TRACES_DIR / (reg_id + ".before.json")
        after_path = TRACES_DIR / (reg_id + ".after.json")
        rel_before = emit_trace(before_path, before)
        rel_after = emit_trace(after_path, after)
        extra_before = []
        if finding == "M-01":
            # arrival order B1, B0, A0 with missing parent and child terminalized
            sc2 = copy.deepcopy(sc)
            msgs = sc2.get("messages") or []
            sc2["messages"] = list(reversed(msgs))
            before2 = scenarios.scenario_to_trace(
                sc2, scenario_id=reg_id + "-before-order2", seed=0, adapter_id="synthetic-defect-fixture",
                adapter_version="synthetic-defect-1.0", implementation_commit="synthetic-fixture",
                implementation_tree_digest="synthetic-defect-fixture-tree",
                variant_selection=vsel, defect_mode=dmode)
            b2 = vt.validate_trace(before2, model_path="protocol/convergence.qnt", shrink=True)
            if b2["classification"] != expected_before:
                errors.append(f"{reg_id}-order2: classification {b2['classification']} != {expected_before}")
            p2 = TRACES_DIR / (reg_id + ".before.order2.json")
            extra_before.append(emit_trace(p2, before2))
            neg_controls.append({
                "negative_control_id": "REGRESSION-M-01-DEVIANT-ORDER2",
                "trace": extra_before[-1],
                "expected_classification": "implementation_deviance",
                "scenario_id": reg_id + "-before-order2",
                "scenario_seed": 0,
                "expected_failure": "missing-parent terminalization and arrival-order divergence",
            })
            # Production-ingest sequence: canonical parent A0 is applied before child B1
            # is ingested, then B0 arrives afterwards (evaluation report M-01 test 3).
            prod_msgs = [m for m in msgs if m.get("id") == "A0"] + [m for m in msgs if m.get("id") == "B1"] + [m for m in msgs if m.get("id") == "B0"]
            sc3 = copy.deepcopy(sc2)
            sc3["messages"] = prod_msgs
            before3 = scenarios.scenario_to_trace(
                sc3, scenario_id=reg_id + "-before-production", seed=0, adapter_id="synthetic-defect-fixture",
                adapter_version="synthetic-defect-1.0", implementation_commit="synthetic-fixture",
                implementation_tree_digest="synthetic-defect-fixture-tree",
                variant_selection=vsel, defect_mode=dmode)
            b3 = vt.validate_trace(before3, model_path="protocol/convergence.qnt", shrink=True)
            if b3["classification"] != expected_before:
                errors.append(f"{reg_id}-production: classification {b3['classification']} != {expected_before}")
            p3 = TRACES_DIR / (reg_id + ".before.production.json")
            extra_before.append(emit_trace(p3, before3))
            neg_controls.append({
                "negative_control_id": "REGRESSION-M-01-DEVIANT-PRODUCTION",
                "trace": extra_before[-1],
                "expected_classification": "implementation_deviance",
                "scenario_id": reg_id + "-before-production",
                "scenario_seed": 0,
                "expected_failure": "production-ingest child B1 terminalized before missing parent B0 arrives",
            })
        record = {
            "regression_id": reg_id,
            "source_finding": finding,
            "specification_obligations": _obligations_for(prop_id, props),
            "property_id": prop_id,
            "expected_behavior": expected,
            "model_expected_result": "pass",
            "model_default_property_result": "pass",
            "implementation_expected_before_fix": "fail",
            "implementation_expected_after_fix": "pass",
            "adapter_ids": ["synthetic-defect-fixture", "reference-conforming-adapter"],
            "trace_or_test_path": rel_before,
            "before_trace_path": rel_before,
            "after_trace_path": rel_after,
            "additional_before_trace_paths": extra_before,
            "defect_mode": dmode,
            "pinned_commits": {"before": "synthetic-fixture", "after": "reference-model"},
            "expected_classification_before": expected_before,
            "expected_classification_after": "matched",
            "minimized_prefix_events_before": bres.get("minimized_prefix", {}).get("event_count"),
        }
        ledger_records.append(record)
        neg_controls.append({
            "negative_control_id": "REGRESSION-" + finding + "-DEVIANT" if finding == "M-01" else reg_id + "-BEFORE",
            "trace": rel_before,
            "expected_classification": expected_before,
            "scenario_id": reg_id + "-before",
            "scenario_seed": 0,
            "expected_failure": expected,
        })
        if finding == "M-01":
            # Property negative control expects REGRESSION-M-01-DEVIANT
            neg_controls[-1]["negative_control_id"] = "REGRESSION-M-01-DEVIANT"

    for finding, reg_id, test_path, prop_id, expected, model_result, before_commit, after_commit in MODEL_FINDINGS:
        record = {
            "regression_id": reg_id,
            "source_finding": finding,
            "specification_obligations": _obligations_for(prop_id, props),
            "property_id": prop_id,
            "expected_behavior": expected,
            "model_expected_result": model_result,
            "implementation_expected_before_fix": "fail",
            "implementation_expected_after_fix": "pass",
            "adapter_ids": ["reference-conforming-adapter"] if finding in ("P-01", "P-02", "P-03") else ["reference-conforming-adapter"],
            "trace_or_test_path": test_path,
            "before_trace_path": None,
            "after_trace_path": None,
            "defect_mode": None,
            "pinned_commits": {"before": before_commit, "after": after_commit},
            "expected_classification_before": "model_or_ambiguity_finding",
            "expected_classification_after": "resolved_by_specification_or_conformant_behavior",
            "note": "Protocol finding represented by executable model property/mutant or ambiguity probe; not hidden as uncovered.",
        }
        ledger_records.append(record)

    # ---- additional negative-control fixtures for classifications ----
    base_case = cases.get("app_window_6") or cases[next(iter(cases))]
    base_trace = scenarios.scenario_to_trace(base_case, scenario_id="neg-base", seed=0)

    def add_neg(ncid, trace, expected_cls, desc):
        p = NEG_DIR / (ncid.lower().replace("_", "-") + ".json")
        rel = emit_trace(p, trace)
        res = vt.validate_trace(trace, model_path="protocol/convergence.qnt", shrink=False)
        if res["classification"] != expected_cls:
            errors.append(f"negative control {ncid}: got {res['classification']} expected {expected_cls}: {res['reasons']}")
        neg_controls.append({
            "negative_control_id": ncid,
            "trace": rel,
            "expected_classification": expected_cls,
            "scenario_id": trace.get("header", {}).get("scenario_id"),
            "scenario_seed": trace.get("header", {}).get("scenario_seed"),
            "expected_failure": desc,
        })

    t = copy.deepcopy(base_trace)
    t["header"]["payload_plaintext"] = "leaked plaintext payload"
    add_neg("NEG-PRIVACY-PLAINTEXT", t, "adapter_contract_violation", "plaintext payload key included in trace")

    t = copy.deepcopy(base_trace)
    t["final_state"]["dispositions"].pop(next(iter(t["final_state"]["dispositions"])), None)
    add_neg("NEG-SUMMARY-OMISSION", t, "adapter_contract_violation", "final disposition table omits admitted input")

    t = copy.deepcopy(base_trace)
    t["events"][1]["observation_status"] = "unsupported"
    t["events"][1]["refusal_category"] = "unsupported_observation"
    add_neg("NEG-UNOBSERVED-OMISSION", t, "adapter_contract_violation", "unsupported observation omitted from final unobserved_fields")

    agents_sc = cases.get("agents_tag_repeated_phase")
    t = scenarios.scenario_to_trace(agents_sc, scenario_id="neg-feature", seed=0)
    t["header"]["supported_features"] = []
    add_neg("NEG-FEATURE-SUBSET", t, "adapter_contract_violation", "trace uses feature not declared supported")

    t = copy.deepcopy(base_trace)
    t["header"]["run_id"] = "run-tampered-nondeterministic-value"
    add_neg("NEG-RUN-ID-TAMPER", t, "adapter_contract_violation", "run_id not derived deterministically from input digest")

    t = copy.deepcopy(base_trace)
    last_ev = t["events"][-1]
    ext = copy.deepcopy(last_ev)
    ext["step_index"] = len(t["events"])
    ext["action_name"] = "implementation_extension"
    ext["semantic_inputs"] = {"behavior": "unmodelled_valid_extension"}
    ext["pre_state_digest"] = last_ev["post_state_digest"]
    t["events"].append(ext)
    add_neg("NEG-MODEL-GAP-EXTENSION", t, "model_gap", "valid implementation extension outside model transition relation")

    # specification ambiguity: an unselected trace whose observations match the competing reading of a
    # registered ambiguity (AMB-PAYLOAD-01: a non-canonically serialized payload is rejected).
    sc_amb = cases["payload_noncanonical_bytes"]
    # The trace behaves byte-strict at every step but declares no variant selection.
    t = scenarios.scenario_to_trace(sc_amb, scenario_id="neg-ambiguity", seed=0, variant_selection={"payload_json": "byte_strict"})
    del t["header"]["variant_selection"]
    add_neg("NEG-SPEC-AMBIGUITY-UNSELECTED", t, "specification_ambiguity",
            "unselected trace matches the competing byte-strict reading of AMB-PAYLOAD-01")

    # A trace that selects a variant of a registered ambiguity and replays cleanly under it is
    # specification_ambiguity, never matched - for the non-default and for the default value alike.
    for ncid, value in (("NEG-VARIANT-SELECTED-NONDEFAULT", "byte_strict"), ("NEG-VARIANT-SELECTED-DEFAULT", "semantic_lax")):
        t = scenarios.scenario_to_trace(sc_amb, scenario_id=ncid.lower(), seed=0, variant_selection={"payload_json": value})
        add_neg(ncid, t, "specification_ambiguity",
                f"self-consistent trace selects payload_json={value}; agreement under a selected reading is not matched")
    t = scenarios.scenario_to_trace(cases["reinit_offer_case_1"], scenario_id="neg-variant-selected-reinit", seed=0,
                                    variant_selection={"reinit_offer": "receiver_observable"})
    add_neg("NEG-VARIANT-SELECTED-REINIT", t, "specification_ambiguity",
            "self-consistent trace selects the receiver_observable reading of draft AMB-REINIT-01")

    # A trace may not select a withdrawn or unknown variant: contract violation, never matched.
    for ncid, vs, desc in (
        ("NEG-VARIANT-WITHDRAWN-FORK-EPOCH", {"fork_epoch_rule": "common_ancestor"},
         "trace selects withdrawn fork_epoch_rule variant (upstream defines fork_epoch, convergence.md L236)"),
        ("NEG-VARIANT-WITHDRAWN-DELIVERY-TIP", {"delivery_tip": "previous_tip"},
         "trace selects withdrawn delivery_tip variant (upstream: canonical tip, retained-history.md L76)"),
        ("NEG-VARIANT-UNKNOWN-VALUE", {"payload_json": "anything_goes"},
         "trace selects an unregistered value of a registered variant key"),
    ):
        t = copy.deepcopy(base_trace)
        t["header"]["variant_selection"] = vs
        add_neg(ncid, t, "adapter_contract_violation", desc)

    # A trace with an impossible branch (commit count != tip_epoch - fork_epoch) is ill-formed.
    t = copy.deepcopy(base_trace)
    for ev in t["events"]:
        if ev["action_name"] == "add_branch":
            ev["semantic_inputs"]["branch"]["tip_epoch"] += 3
            break
    add_neg("NEG-IMPOSSIBLE-BRANCH", t, "adapter_contract_violation",
            "branch lists fewer commits than tip_epoch - fork_epoch (convergence.md L255-L258)")

    # schema omission control
    t = copy.deepcopy(base_trace)
    t["events"][0].pop("observations", None)
    add_neg("NEG-SCHEMA-OBSERVATIONS-MISSING", t, "adapter_contract_violation", "event observation table missing")

    # unsupported refusal reported correctly => matched with unobserved step
    t = copy.deepcopy(base_trace)
    t["events"][1]["observation_status"] = "unsupported"
    t["events"][1]["refusal_category"] = "unsupported_observation"
    t["final_state"]["unobserved_fields"] = ["step:1"]
    add_neg_matched = t
    res = vt.validate_trace(add_neg_matched, model_path="protocol/convergence.qnt", shrink=False)
    if res["classification"] != "matched":
        errors.append(f"reported unsupported observation should classify matched: got {res['classification']} {res['reasons']}")

    if errors:
        return {"ok": False, "errors": errors}
    # negative controls yaml deterministic
    neg_doc = {
        "schema_version": 2,
        "generated_by": "scripts/generate_regressions.py",
        "negative_controls": sorted(neg_controls, key=lambda x: x["negative_control_id"]),
    }
    neg_path = ROOT / "conformance" / "corpus" / "negative_controls.yaml"
    neg_text = yaml.safe_dump(neg_doc, sort_keys=False, allow_unicode=True, width=140)
    neg_json = json.dumps(neg_doc, indent=2, sort_keys=True) + "\n"
    if check_only:
        # verify files match expected
        stale = []
        for rec in ledger_records:
            p = REGRESSIONS_DIR / (rec["regression_id"] + ".json")
            if not p.exists() or json.loads(p.read_text()) != rec:
                stale.append(str(p.relative_to(ROOT)))
        if not neg_path.exists() or neg_path.read_text() != neg_text:
            stale.append(str(neg_path.relative_to(ROOT)))
        index_path = REGRESSIONS_DIR / "index.json"
        if not index_path.exists() or json.loads(index_path.read_text()).get("regression_ids") != [r["regression_id"] for r in ledger_records]:
            stale.append(str(index_path.relative_to(ROOT)))
        stale.extend("orphan: " + o for o in _orphans(ledger_records, emitted))
        if stale:
            return {"ok": False, "stale": stale[:10], "stale_count": len(stale)}
    else:
        # Remove generated files this run no longer produces (withdrawn regressions and controls).
        for o in _orphans(ledger_records, emitted):
            (ROOT / o).unlink()
            removed.append(o)
        neg_path.write_text(neg_text, encoding="utf-8")
        for rec in ledger_records:
            _write_json(REGRESSIONS_DIR / (rec["regression_id"] + ".json"), rec)
        _write_json(REGRESSIONS_DIR / "index.json", {
            "schema_version": 1,
            "generated_by": "scripts/generate_regressions.py",
            "regression_ids": [r["regression_id"] for r in ledger_records],
            "count": len(ledger_records),
        })
    return {
        "ok": True,
        "regressions": len(ledger_records),
        "negative_controls": len(neg_controls),
        "trace_pairs": len(TRACE_FINDINGS),
        "removed_orphans": removed,
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    res = build(check_only=args.check, json_out=args.json)
    print(json.dumps(res, indent=2 if args.json else None, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
