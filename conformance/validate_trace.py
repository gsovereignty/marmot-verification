#!/usr/bin/env python3
"""Conformance trace validator v2: schema, privacy/redaction, subset/summary,
oracle replay, classification and trace shrinking.

Classifications:
  matched, implementation_deviance, model_gap,
  specification_ambiguity, adapter_contract_violation

Variant selection. A trace header may select only a variant of an ambiguity
that is still registered in spec/ambiguities.yaml (the oracle's
VARIANT_AMBIGUITY table). Selecting a withdrawn or unknown variant key or value
is an adapter_contract_violation. A trace that selects a registered variant is
replayed under that reading, and when it replays cleanly it is classified
specification_ambiguity, never matched: its agreement is conditional on one
reading of an open question. Only a trace with no variant selection, replayed
under the oracle defaults (the readings upstream states), can be matched.
"""
from __future__ import annotations

import argparse
import copy
import hashlib
import importlib.util
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
ORACLE_DIR = ROOT / "oracle" / "spec-ref"
VARIANTS_DIR = ROOT / "oracle" / "variants"


def _load_oracle():
    path = ORACLE_DIR / "reference.py"
    spec = importlib.util.spec_from_file_location("marmot_trace_reference", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


REF = _load_oracle()

REDACTION_FLAGS = {
    "synthetic_only": True,
    "payload_plaintext_redacted": True,
    "keys_and_signatures_redacted": True,
    "identities_pseudonymized": True,
    "live_ingestion": False,
}
FORBIDDEN_KEYS = {
    "payload_plaintext", "plaintext_payload", "payload_bytes", "raw_payload", "private_key", "private_keys",
    "signature", "signatures", "secret", "secrets", "live_data", "real_identity", "email", "phone",
    "access_token", "auth_token", "keys", "mls_private_key", "resumption_psk", "plaintext",
}
IDENTITY_KEYS = {"sender_account", "sender", "committer", "author", "account", "target_sender"}
IDENTITY_LIST_KEYS = {"members", "admins", "result_members", "result_admins"}
PSEUDONYM_RE = re.compile(r"^(p_|anon_|acct_)[A-Za-z0-9_.-]+$")
TIMESTAMP_RE = re.compile(r"\b\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}")
ABS_PATH_RE = re.compile(r"(/Users/|/Volumes/|/home/|/private/|/tmp/)")
HOSTNAME_RE = re.compile(r"\b(gareth|localhost|macbook)\b", re.I)
DIGEST_RE = re.compile(r"^[0-9a-f]{24,}$")

HEADER_REQUIRED = ["run_id", "adapter_id", "adapter_version", "implementation_commit", "implementation_tree_digest",
                   "spec_commit", "model_revision", "toolchain_digest", "scenario_id", "scenario_seed",
                   "redaction_flags", "supported_features", "unsupported_observations"]
OBS_REQUIRED = ["canonical_state_projection_digest", "canonical_epoch", "selected_branch_digest",
                "membership_admin_lifecycle_projection", "dispositions", "delivered",
                "invalidated", "stale", "deferred", "event_records"]
FINAL_REQUIRED = ["canonical_projection", "state_digest", "dispositions", "delivered", "invalidated",
                  "stale", "deferred", "unreported", "unobserved_fields"]

DOMAIN_ACTIONS = {
    "agents_tag": "agents_tag",
    "agents_key": "agents_key",
    "agents_setting": "agents_setting",
    "lifecycle_proposal": "lifecycle_proposal",
    "lifecycle_transition": "lifecycle_transition",
    "reinit_validate": "reinit_offer",
    "reinit_offer": "reinit_offer",
    "welcome_validate": "welcome",
    "welcome": "welcome",
    "authz_commit": "authz_commit",
    "deferred_reclass": "deferred_reclass",
    "obligation_case": "obligation_case",
}
CONV_ACTIONS = {"init", "add_branch", "add_message", "input_message", "deliver_message", "classify_message",
                "resolve", "select_branch", "classify", "apply", "observe"}
KNOWN_ACTIONS = CONV_ACTIONS | set(DOMAIN_ACTIONS)
FEATURE_FOR_ACTION = {
    "agents_tag": "agents", "agents_key": "agents", "agents_setting": "agents",
    "lifecycle_proposal": "lifecycle", "lifecycle_transition": "lifecycle",
    "reinit_validate": "reinit", "reinit_offer": "reinit",
    "welcome_validate": "welcome", "welcome": "welcome",
    "authz_commit": "authz", "deferred_reclass": "deferred_reclass",
    "obligation_case": "obligation_cases",
}


def canonical_json(obj):
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=True)


def digest(obj):
    return hashlib.sha256(canonical_json(obj).encode("utf-8")).hexdigest()


def expected_run_id(header):
    payload = {
        "scenario_id": header.get("scenario_id"),
        "scenario_seed": header.get("scenario_seed"),
        "adapter_id": header.get("adapter_id"),
        "adapter_version": header.get("adapter_version"),
        "implementation_commit": header.get("implementation_commit"),
        "spec_commit": header.get("spec_commit"),
        "model_revision": header.get("model_revision"),
        "toolchain_digest": header.get("toolchain_digest"),
    }
    return "run-" + digest(payload)[:24]


def _privacy_scan(obj, path, violations, check_identity_context=True):
    if isinstance(obj, dict):
        for k, v in obj.items():
            lk = str(k).lower()
            if lk in FORBIDDEN_KEYS:
                violations.append(f"forbidden_key:{path}.{k}")
            # skip header metadata strings that are digests/ids
            _privacy_scan(v, f"{path}.{k}", violations)
            if lk in IDENTITY_KEYS and isinstance(v, str) and not PSEUDONYM_RE.match(v):
                violations.append(f"identity_not_pseudonymized:{path}.{k}={v}")
            if lk in IDENTITY_LIST_KEYS and isinstance(v, list):
                for item in v:
                    if isinstance(item, str) and not PSEUDONYM_RE.match(item):
                        violations.append(f"identity_not_pseudonymized:{path}.{k}={item}")
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            _privacy_scan(v, f"{path}[{i}]", violations)
    elif isinstance(obj, str):
        if ABS_PATH_RE.search(obj):
            violations.append(f"absolute_path:{path}")
        if TIMESTAMP_RE.search(obj):
            violations.append(f"timestamp:{path}")
        if HOSTNAME_RE.search(obj):
            violations.append(f"hostname:{path}")
        if len(obj) > 4000 and re.match(r"^[A-Za-z0-9+/=]+$", obj):
            violations.append(f"bulk_opaque_material:{path}")


def structural_validate(trace, model_path=None, root=ROOT):
    reasons = []
    if not isinstance(trace, dict):
        return ["trace_not_object"]
    if trace.get("schema_version") != "2.0":
        reasons.append("schema_version_must_be_2.0")
    for k in ("header", "events", "final_state"):
        if k not in trace:
            reasons.append(f"missing_top_level:{k}")
    extra_top = set(trace.keys()) - {"schema_version", "header", "events", "final_state"}
    for k in sorted(extra_top):
        reasons.append(f"unexpected_top_level:{k}")
    if reasons:
        return reasons
    header = trace["header"]
    events = trace["events"]
    final = trace["final_state"]
    if not isinstance(header, dict):
        reasons.append("header_not_object")
        return reasons
    if not isinstance(events, list) or not events:
        reasons.append("events_not_nonempty_array")
        return reasons
    if not isinstance(final, dict):
        reasons.append("final_state_not_object")
        return reasons
    for k in HEADER_REQUIRED:
        if k not in header:
            reasons.append(f"missing_header:{k}")
    for k in sorted(set(header.keys()) - set(HEADER_REQUIRED) - {"variant_selection"}):
        reasons.append(f"unexpected_header_field:{k}")
    if reasons:
        return reasons
    if not isinstance(header.get("run_id"), str) or not header["run_id"].strip():
        reasons.append("invalid_run_id")
    elif header["run_id"] != expected_run_id(header):
        reasons.append("run_id_not_deterministic_from_input_digest")
    for k in ("adapter_id", "adapter_version", "implementation_commit", "implementation_tree_digest",
              "spec_commit", "model_revision", "toolchain_digest", "scenario_id"):
        if not isinstance(header.get(k), str) or not header[k].strip():
            reasons.append(f"invalid_header_field:{k}")
    if not isinstance(header.get("scenario_seed"), int):
        reasons.append("invalid_scenario_seed")
    rf = header.get("redaction_flags")
    if not isinstance(rf, dict):
        reasons.append("missing_redaction_flags")
    else:
        for k, v in REDACTION_FLAGS.items():
            if rf.get(k) is not v:
                reasons.append(f"redaction_flag_violation:{k}")
        extra = set(rf.keys()) - set(REDACTION_FLAGS.keys())
        if extra:
            reasons.append("unexpected_redaction_flags:" + ",".join(sorted(extra)))
    if not isinstance(header.get("supported_features"), list) or not all(isinstance(x, str) for x in header["supported_features"]):
        reasons.append("invalid_supported_features")
    unsupported = header.get("unsupported_observations")
    if not isinstance(unsupported, list):
        reasons.append("invalid_unsupported_observations")
    else:
        for i, item in enumerate(unsupported):
            if not isinstance(item, dict):
                reasons.append(f"unsupported_observation_not_object:{i}")
            else:
                for k in ("field", "reason", "refusal_category"):
                    if not isinstance(item.get(k), str) or not item.get(k):
                        reasons.append(f"unsupported_observation_missing_{k}:{i}")
    vs = header.get("variant_selection")
    if vs is not None:
        if not isinstance(vs, dict):
            reasons.append("variant_selection_not_object")
        else:
            for key, val in vs.items():
                # Only variants of still-registered ambiguities may be selected.
                allowed = REF.ALLOWED_VARIANT_VALUES.get(key) if key in REF.VARIANT_AMBIGUITY else None
                if allowed is None or val not in allowed:
                    reasons.append(f"unsupported_variant_selection:{key}={val}")
    # final state basic fields
    for k in FINAL_REQUIRED:
        if k not in final:
            reasons.append(f"missing_final_state:{k}")
    for k in sorted(set(final.keys()) - set(FINAL_REQUIRED)):
        reasons.append(f"unexpected_final_state_field:{k}")
    if reasons:
        return reasons
    if not isinstance(final.get("canonical_projection"), dict):
        reasons.append("final_canonical_projection_not_object")
    for k in ("state_digest",):
        if not isinstance(final.get(k), str):
            reasons.append(f"final_field_not_string:{k}")
    for k in ("dispositions",):
        if not isinstance(final.get(k), dict):
            reasons.append(f"final_field_not_object:{k}")
    for k in ("delivered", "invalidated", "stale", "deferred", "unreported", "unobserved_fields"):
        if not isinstance(final.get(k), list):
            reasons.append(f"final_field_not_array:{k}")
    if reasons:
        return reasons
    ids = set()
    for i, ev in enumerate(events):
        if not isinstance(ev, dict):
            reasons.append(f"event_not_object:{i}")
            continue
        for k in ("step_index", "action_name", "semantic_inputs", "pre_state_digest", "post_state_digest",
                  "observations", "nondeterminism_choices", "observation_status", "refusal_category"):
            if k not in ev:
                reasons.append(f"event_missing_{k}:{i}")
        for k in sorted(set(ev.keys()) - {"step_index", "action_name", "semantic_inputs", "pre_state_digest", "post_state_digest",
                  "observations", "nondeterminism_choices", "observation_status", "refusal_category"}):
            reasons.append(f"unexpected_event_field:{k}:{i}")
        if reasons:
            continue
        if ev.get("step_index") != i:
            reasons.append(f"event_step_index_not_consecutive:{i}")
        if not isinstance(ev.get("action_name"), str) or not ev["action_name"]:
            reasons.append(f"event_invalid_action_name:{i}")
        if not isinstance(ev.get("semantic_inputs"), dict):
            reasons.append(f"event_semantic_inputs_not_object:{i}")
        if not isinstance(ev.get("observations"), dict):
            reasons.append(f"event_observations_not_object:{i}")
            continue
        for k in OBS_REQUIRED:
            if k not in ev["observations"]:
                reasons.append(f"event_observations_missing_{k}:{i}")
        if not isinstance(ev.get("nondeterminism_choices"), dict):
            reasons.append(f"event_nondeterminism_not_object:{i}")
        if ev.get("observation_status") not in ("observed", "unsupported", "refused"):
            reasons.append(f"event_invalid_observation_status:{i}")
        elif ev["observation_status"] != "observed" and not ev.get("refusal_category"):
            reasons.append(f"event_missing_refusal_category:{i}")
    if reasons:
        return reasons
    # privacy scan
    violations = []
    _privacy_scan(trace, "trace", violations)
    for v in violations[:30]:
        reasons.append("privacy:" + v)
    # feature/subset declaration
    supported = set(header["supported_features"])
    features_used = set()
    for i, ev in enumerate(events):
        action = ev["action_name"]
        if action in FEATURE_FOR_ACTION:
            features_used.add(FEATURE_FOR_ACTION[action])
        if action in CONV_ACTIONS:
            features_used.add("convergence")
        inp = ev["semantic_inputs"]
        if isinstance(inp.get("feature"), str):
            features_used.add(inp["feature"])
    for feat in sorted(features_used):
        if feat not in supported:
            reasons.append(f"feature_not_declared_supported:{feat}")
    for feat in sorted(set(header["supported_features"]) - features_used):
        pass  # declaring support for unused features is harmless
    # unsupported/unobserved summary completeness
    expected_unobserved = set()
    for i, ev in enumerate(events):
        if ev["observation_status"] != "observed":
            expected_unobserved.add(f"step:{i}")
    for item in header["unsupported_observations"]:
        if isinstance(item, dict) and item.get("field"):
            expected_unobserved.add(item["field"])
    reported_unobserved = set(final.get("unobserved_fields") or [])
    missing_unobserved = sorted(expected_unobserved - reported_unobserved)
    for m in missing_unobserved:
        reasons.append(f"silent_omission_of_unobserved:{m}")
    # admitted input summary completeness: all messages introduced in events must be in final dispositions
    introduced = set()
    for ev in events:
        inputs = ev["semantic_inputs"]
        if ev["action_name"] in ("add_message", "input_message", "deliver_message", "classify_message"):
            msg = inputs.get("message")
            if isinstance(msg, dict) and "id" in msg:
                introduced.add(str(msg["id"]))
        if isinstance(inputs.get("messages"), list):
            for msg in inputs["messages"]:
                if isinstance(msg, dict) and "id" in msg:
                    introduced.add(str(msg["id"]))
        if isinstance(inputs.get("message"), dict) and "id" in inputs["message"] and ev["action_name"] not in ("add_message", "input_message", "deliver_message", "classify_message"):
            introduced.add(str(inputs["message"]["id"]))
    final_disp_keys = {str(k) for k in final.get("dispositions", {}).keys()}
    if introduced and not introduced.issubset(final_disp_keys):
        reasons.append("missing_final_disposition:" + ",".join(sorted(introduced - final_disp_keys)))
    # unreported list must not conceal missing introduced inputs
    if final.get("unreported"):
        missing_unrep = introduced - final_disp_keys - {str(x) for x in final.get("unreported", [])}
        if missing_unrep:
            reasons.append("unreported_inputs_not_listed:" + ",".join(sorted(missing_unrep)))
    if model_path:
        mp = Path(model_path)
        if not mp.is_absolute():
            mp = root / model_path
        if not mp.exists():
            reasons.append(f"model_path_missing:{model_path}")
    return reasons


def _build_domain_scenario(action, inputs):
    domain = DOMAIN_ACTIONS[action]
    if domain == "agents_tag":
        return {"domain": "agents_tag", "tags": inputs.get("tags", [])}
    if domain == "agents_key":
        return {"domain": "agents_key", "key": inputs.get("key", inputs)}
    if domain == "agents_setting":
        return {"domain": "agents_setting", "options_present": inputs.get("options_present", False),
                "options": inputs.get("options", [])}
    if domain == "lifecycle_proposal":
        return {"domain": "lifecycle_proposal", "proposal": inputs.get("proposal", inputs)}
    if domain == "lifecycle_transition":
        return {"domain": "lifecycle_transition", "candidate_kind": inputs.get("candidate_kind", "fork"),
                "observe": inputs.get("observe", True), "select": inputs.get("select", "continue")}
    if domain == "reinit_offer":
        sc = dict(inputs)
        sc["domain"] = "reinit_offer"
        return sc
    if domain == "welcome":
        return {"domain": "welcome", "state": inputs.get("state", {}), "welcome": inputs.get("welcome", {})}
    if domain == "authz_commit":
        return {"domain": "authz_commit", "commit": inputs.get("commit", inputs)}
    if domain == "deferred_reclass":
        sc = dict(inputs)
        sc["domain"] = "deferred_reclass"
        return sc
    if domain == "obligation_case":
        return {"domain": "obligation_case", "rule": inputs.get("rule"),
                "input": inputs.get("input", {}), "obligation_id": inputs.get("obligation_id"),
                "family": inputs.get("family")}
    raise ValueError(domain)


def _expected_observations(result):
    proj = result["canonical_projection"]
    canon = proj.get("canonical", {})
    return {
        "canonical_state_projection_digest": result["projection_digest"],
        "canonical_epoch": canon.get("epoch"),
        "selected_branch_digest": digest(result.get("selection", {}).get("winner")),
        "membership_admin_lifecycle_projection": {
            "members": canon.get("members", []),
            "admins": canon.get("admins", []),
            "lifecycle": canon.get("lifecycle", "Stable"),
        },
        "dispositions": {str(k): v for k, v in sorted(result.get("dispositions", {}).items(), key=lambda kv: str(kv[0]))},
        "delivered": result.get("delivered", []),
        "invalidated": result.get("invalidated", []),
        "stale": result.get("stale", []),
        "deferred": result.get("deferred", []),
        "event_records": result.get("events", []),
    }


def _obs_diff(actual, expected):
    diffs = []
    for key in OBS_REQUIRED:
        a = actual.get(key)
        e = expected.get(key)
        if isinstance(a, dict) and isinstance(e, dict):
            if canonical_json(a) != canonical_json(e):
                diffs.append({"field": key, "expected": e, "actual": a})
        elif a != e:
            diffs.append({"field": key, "expected": e, "actual": a})
    return diffs


def _projection_for_comparison(obj):
    # canonicalize dict key ordering and normalize observation digests to compare across variants
    return canonical_json(obj)


def _all_variant_combinations(base_variant):
    # Derived from the oracle: one dimension per registered ambiguity, nothing else.
    dims = [(key, sorted(REF.ALLOWED_VARIANT_VALUES[key])) for key in sorted(REF.VARIANT_AMBIGUITY)]
    base = dict(REF.DEFAULT_VARIANTS)
    base.update(base_variant or {})
    combos = [dict(base)]
    for key, vals in dims:
        if key in (base_variant or {}):
            continue
        new = []
        for c in combos:
            for val in vals:
                d = dict(c)
                d[key] = val
                new.append(d)
        combos = new
    seen = set()
    out = []
    for c in combos:
        body = canonical_json(c)
        if body not in seen:
            seen.add(body)
            out.append(c)
    return out


def _replay_events(trace, variant_selection=None, stop_on_mismatch=True):
    """Replay event sequence through the oracle and compare observations.

    Returns dict with classification, reasons, step details, final expected result.
    """
    header = trace["header"]
    events = trace["events"]
    vsel = variant_selection if variant_selection is not None else (header.get("variant_selection") or None)
    sc = {"retained_anchor": 0, "pass_base": 0, "canonical": {"state_id": "state", "tip_epoch": 0, "members": [], "admins": [], "lifecycle": "Stable"},
          "branches": [], "messages": [], "policy": {}}
    domain_sc = None
    prev_digest = digest({})
    last_result = None
    mismatches = []
    gap = None
    ill_formed = None
    unsupported_steps = []
    for i, ev in enumerate(events):
        action = ev["action_name"]
        inputs = ev["semantic_inputs"]
        observed = ev.get("observation_status") == "observed"
        if inputs.get("model_representable") is False or action not in KNOWN_ACTIONS:
            if observed:
                gap = {
                    "step_index": i,
                    "action_name": action,
                    "semantic_inputs_digest": digest(inputs),
                    "reason": "behavior outside executable model transition relation",
                }
                break
            unsupported_steps.append(i)
            if isinstance(ev.get("post_state_digest"), str) and ev["post_state_digest"]:
                prev_digest = ev["post_state_digest"]
            continue
        try:
            if action == "init":
                sc["retained_anchor"] = inputs.get("retained_anchor", sc["retained_anchor"])
                sc["pass_base"] = inputs.get("pass_base", sc["pass_base"])
                sc["canonical"] = inputs.get("canonical", sc["canonical"])
                sc["policy"] = inputs.get("policy", sc["policy"])
                if isinstance(inputs.get("branches"), list):
                    sc["branches"] = sc["branches"] + inputs["branches"]
                if isinstance(inputs.get("messages"), list):
                    sc["messages"] = sc["messages"] + inputs["messages"]
                result = REF.process(sc, vsel)
            elif action == "add_branch":
                sc["branches"].append(inputs.get("branch", inputs))
                result = REF.process(sc, vsel)
            elif action in ("add_message", "input_message", "deliver_message", "classify_message"):
                sc["messages"].append(inputs.get("message", inputs))
                result = REF.process(sc, vsel)
            elif action in ("resolve", "select_branch", "classify", "apply", "observe"):
                result = REF.process(sc, vsel)
            elif action in DOMAIN_ACTIONS:
                domain_sc = _build_domain_scenario(action, inputs)
                result = REF.process(domain_sc, vsel)
            else:  # pragma: no cover
                result = None
        except REF.ScenarioError as exc:
            # The trace describes inputs upstream's definitions make impossible (for example a
            # branch whose commit count is not tip_epoch - fork_epoch). That is a defect of the
            # trace, not behaviour to compare.
            ill_formed = {"step_index": i, "detail": str(exc)}
            break
        except Exception as exc:
            mismatches.append({"step_index": i, "kind": "oracle_replay_error", "detail": f"{type(exc).__name__}: {exc}"})
            break
        last_result = result
        if not observed:
            unsupported_steps.append(i)
            prev_digest = ev.get("post_state_digest") or result["projection_digest"]
            continue
        expected_obs = _expected_observations(result)
        # digest continuity
        if ev.get("pre_state_digest") != prev_digest:
            mismatches.append({"step_index": i, "kind": "pre_state_digest_mismatch",
                               "expected": prev_digest, "actual": ev.get("pre_state_digest")})
        if ev.get("post_state_digest") != result["projection_digest"]:
            mismatches.append({"step_index": i, "kind": "post_state_digest_mismatch",
                               "expected": result["projection_digest"], "actual": ev.get("post_state_digest")})
        diffs = _obs_diff(ev.get("observations", {}), expected_obs)
        if diffs:
            mismatches.append({"step_index": i, "kind": "observation_mismatch", "diffs": diffs,
                               "expected_observations": expected_obs, "actual_observations": ev.get("observations")})
        prev_digest = result["projection_digest"]
        if mismatches and stop_on_mismatch:
            break
    return {
        "variant_selection": vsel,
        "mismatches": mismatches,
        "gap": gap,
        "ill_formed": ill_formed,
        "unsupported_steps": unsupported_steps,
        "last_result": last_result,
        "last_digest": prev_digest,
    }


def _check_final_state(trace, last_result):
    diffs = []
    final = trace["final_state"]
    if last_result is None:
        diffs.append({"field": "final_state", "expected": "replayed state", "actual": None})
        return diffs
    if final.get("state_digest") != last_result["projection_digest"]:
        diffs.append({"field": "state_digest", "expected": last_result["projection_digest"], "actual": final.get("state_digest")})
    if canonical_json(final.get("canonical_projection")) != canonical_json(last_result["canonical_projection"]):
        diffs.append({"field": "canonical_projection", "expected": last_result["canonical_projection"], "actual": final.get("canonical_projection")})
    exp_disp = {str(k): v for k, v in sorted(last_result.get("dispositions", {}).items(), key=lambda kv: str(kv[0]))}
    if canonical_json(final.get("dispositions")) != canonical_json(exp_disp):
        diffs.append({"field": "dispositions", "expected": exp_disp, "actual": final.get("dispositions")})
    for key in ("delivered", "invalidated", "stale", "deferred"):
        if final.get(key) != last_result.get(key, []):
            diffs.append({"field": key, "expected": last_result.get(key, []), "actual": final.get(key)})
    return diffs


def _check_ambiguity(trace, replay, mismatch_step=None):
    """A trace that mismatches under the oracle defaults is a specification ambiguity only if it
    replays with no mismatch at all under a competing reading of a registered ambiguity.

    Every observation of every event (and, when the whole trace is compared, the final state) must
    agree under that reading; sharing a digest field with some variant is not enough.
    """
    if trace["header"].get("variant_selection"):
        return None
    whole = mismatch_step is None
    events = trace["events"] if whole else trace["events"][: mismatch_step + 1]
    default = canonical_json(dict(REF.DEFAULT_VARIANTS))
    for v in _all_variant_combinations(None):
        if canonical_json(v) == default:
            continue
        r = _replay_events({"header": dict(trace["header"], variant_selection=v), "events": events},
                           variant_selection=v, stop_on_mismatch=True)
        if r.get("mismatches") or r.get("gap") or r.get("ill_formed") or r.get("last_result") is None:
            continue
        if whole and _check_final_state(trace, r["last_result"]):
            continue
        differing = {k: {"default": REF.DEFAULT_VARIANTS[k], "matching": val, "ambiguity_id": REF.VARIANT_AMBIGUITY[k]}
                     for k, val in sorted(v.items()) if val != REF.DEFAULT_VARIANTS[k]}
        return {"matching_variant": v, "differs_from_default": differing,
                "message": "trace mismatches the oracle default but replays cleanly under a competing reading"}
    return None


def shrink_trace(trace, classification):
    """Delta-debug action events while preserving the non-matched classification."""
    if classification == "matched":
        return {"events": [], "event_count": 0, "digest": digest([])}
    events = trace["events"]
    if len(events) <= 1:
        return {"events": events, "event_count": len(events), "digest": digest(events)}

    def eval_prefix(evs):
        mini = {"header": trace["header"], "events": evs, "final_state": trace["final_state"]}
        reasons = structural_validate(mini, model_path=None)
        if reasons:
            return None
        rr = _replay_events(mini, stop_on_mismatch=True)
        if rr.get("ill_formed"):
            return None
        if rr.get("gap"):
            return "model_gap"
        if not rr.get("mismatches") and mini["header"].get("variant_selection"):
            return "specification_ambiguity"
        if rr.get("mismatches"):
            # preserve same classification family
            if classification == "implementation_deviance":
                return "implementation_deviance"
            if classification == "specification_ambiguity":
                amb = _check_ambiguity(mini, rr, rr["mismatches"][0].get("step_index"))
                if amb:
                    return "specification_ambiguity"
                return "implementation_deviance"
            return classification
        return None

    base = None
    # first truncate trailing events to first mismatch
    rr = _replay_events(trace, stop_on_mismatch=True)
    if rr.get("mismatches"):
        first_step = rr["mismatches"][0].get("step_index", len(events) - 1)
        base = events[: first_step + 1]
    else:
        base = list(events)
    if eval_prefix(base) != classification:
        base = list(events)
    # try removing non-first events
    changed = True
    while changed and len(base) > 1:
        changed = False
        for i in range(1, len(base)):
            cand = base[:i] + base[i + 1:]
            # reindex step_index consecutively
            cand = [dict(e, step_index=j) for j, e in enumerate(cand)]
            if eval_prefix(cand) == classification:
                base = cand
                changed = True
                break
    return {"events": base, "event_count": len(base), "digest": digest(base)}


def validate_trace(trace, model_path=None, root=ROOT, shrink=True):
    structural = structural_validate(trace, model_path=model_path, root=root)
    base = {
        "schema_version": 1,
        "trace_schema_version": "2.0",
        "trace_digest": digest(trace) if isinstance(trace, (dict, list)) else None,
        "scenario_id": (trace.get("header") or {}).get("scenario_id") if isinstance(trace, dict) else None,
        "scenario_seed": (trace.get("header") or {}).get("scenario_seed") if isinstance(trace, dict) else None,
        "model": model_path,
        "evidence_class": "trace-validated",
    }
    if structural:
        res = dict(base)
        res.update({
            "ok": False,
            "classification": "adapter_contract_violation",
            "outcome": "failed",
            "reasons": structural,
            "expected": None,
            "actual": None,
        })
        if shrink and isinstance(trace, dict) and isinstance(trace.get("events"), list):
            res["minimized_prefix"] = {"events": [], "event_count": 0, "digest": digest([])}
        res["replay_command"] = "python3 conformance/validate_trace.py --trace <trace.json> --model " + (model_path or "protocol/convergence.qnt")
        return res

    header = trace["header"]
    vsel = header.get("variant_selection") or None
    replay = _replay_events(trace, variant_selection=vsel, stop_on_mismatch=True)
    if replay.get("ill_formed"):
        res = dict(base)
        res.update({
            "ok": False,
            "classification": "adapter_contract_violation",
            "outcome": "failed",
            "reasons": ["ill_formed_scenario:step_%d:%s" % (replay["ill_formed"]["step_index"], replay["ill_formed"]["detail"])],
            "expected": None,
            "actual": None,
            "replay_command": "python3 conformance/validate_trace.py --trace <trace.json> --model " + (model_path or "protocol/convergence.qnt"),
        })
        if shrink:
            res["minimized_prefix"] = {"events": [], "event_count": 0, "digest": digest([])}
        return res
    classification = "matched"
    reasons = []
    expected = None
    actual = None
    mismatch_step = None
    amb_info = None

    if replay.get("gap"):
        classification = "model_gap"
        reasons.append("model_gap:" + replay["gap"]["reason"])
        gap = replay["gap"]
    elif replay.get("mismatches"):
        m0 = replay["mismatches"][0]
        mismatch_step = m0.get("step_index")
        if not vsel:
            amb_info = _check_ambiguity(trace, replay, mismatch_step)
        if amb_info:
            classification = "specification_ambiguity"
            reasons.append("specification_ambiguity:competing_variants_disagree")
        else:
            classification = "implementation_deviance"
            reasons.append("implementation_deviance:" + m0.get("kind", "mismatch"))
            expected = m0.get("expected_observations") or m0.get("expected")
            actual = m0.get("actual_observations") or m0.get("actual")
            if expected is None and m0.get("kind") == "pre_state_digest_mismatch":
                expected = m0.get("expected")
                actual = m0.get("actual")
    if classification == "matched":
        final_diffs = _check_final_state(trace, replay.get("last_result"))
        if final_diffs:
            # variant ambiguity check on final projection/digest
            if not vsel and _check_ambiguity(trace, replay, None):
                classification = "specification_ambiguity"
                reasons.append("specification_ambiguity:competing_variants_disagree_on_final_state")
            else:
                classification = "implementation_deviance"
                reasons.append("implementation_deviance:final_state_mismatch")
                expected = final_diffs[0].get("expected")
                actual = final_diffs[0].get("actual")
                mismatch_step = len(trace["events"]) - 1
    variant_conditional = None
    if classification == "matched" and vsel:
        # Agreement under a selected reading of an open ambiguity is not conformance.
        classification = "specification_ambiguity"
        variant_conditional = {key: {"selected": val, "ambiguity_id": REF.VARIANT_AMBIGUITY[key]}
                               for key, val in sorted(vsel.items())}
        for key, val in sorted(vsel.items()):
            reasons.append(f"specification_ambiguity:trace_selects_variant:{REF.VARIANT_AMBIGUITY[key]}:{key}={val}")

    res = dict(base)
    res.update({
        "ok": classification == "matched",
        "classification": classification,
        "outcome": "passed" if classification == "matched" else "failed",
        "reasons": reasons,
        "expected": expected,
        "actual": actual,
        "mismatch_step": mismatch_step,
        "expected_projection_digest": replay.get("last_digest") if classification != "model_gap" else None,
        "actual_projection_digest": trace.get("final_state", {}).get("state_digest"),
        "unobserved_steps": replay.get("unsupported_steps", []),
        "replay_command": "python3 conformance/validate_trace.py --trace <trace.json> --model " + (model_path or "protocol/convergence.qnt"),
    })
    if replay.get("gap"):
        res["model_gap"] = replay["gap"]
    if amb_info:
        res["variant_ambiguity"] = amb_info
    if variant_conditional:
        res["variant_conditional"] = variant_conditional
    if shrink:
        res["minimized_prefix"] = shrink_trace(trace, classification)
    return res


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--trace", required=True)
    ap.add_argument("--model", default="protocol/convergence.qnt")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--out")
    ap.add_argument("--no-shrink", action="store_true")
    ap.add_argument("--root", default=str(ROOT))
    args = ap.parse_args(argv)
    root = Path(args.root)
    trace_path = Path(args.trace)
    try:
        trace = json.loads(trace_path.read_text(encoding="utf-8"))
    except Exception as exc:
        res = {
            "schema_version": 1,
            "ok": False,
            "classification": "adapter_contract_violation",
            "outcome": "failed",
            "reasons": [f"invalid_json:{type(exc).__name__}:{exc}"],
            "replay_command": "python3 conformance/validate_trace.py --trace <trace.json> --model " + args.model,
        }
        if args.out:
            Path(args.out).parent.mkdir(parents=True, exist_ok=True)
            Path(args.out).write_text(json.dumps(res, indent=2, sort_keys=True) + "\n")
        print(json.dumps(res, indent=2, sort_keys=True))
        return 1
    res = validate_trace(trace, model_path=args.model, root=root, shrink=not args.no_shrink)
    if args.out:
        Path(args.out).parent.mkdir(parents=True, exist_ok=True)
        Path(args.out).write_text(json.dumps(res, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({
            "ok": res["ok"], "classification": res["classification"], "outcome": res["outcome"],
            "reasons": res["reasons"], "minimized_prefix_events": res.get("minimized_prefix", {}).get("event_count"),
        }, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
