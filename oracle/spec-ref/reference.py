#!/usr/bin/env python3
"""Independent semantic reference for the Marmot protocol convergence core.

Owned independently of MDK and all implementation adapters. Standard library
only; no imports from implementation repositories. Deterministic for a given
input and variant selection. Ambiguous cases require explicit variant keys;
unknown/unsupported variant values raise rather than silently choosing.
"""
from __future__ import annotations

import hashlib
import json
import re

DEFAULT_POLICY = {
    "max_rewind_commits": 5,
    "app_payload_past_epoch_limit": 5,
    "witness_quorum_senders_per_epoch": 2,
    "witness_quorum_epochs": 1,
    "max_witness_override_depth": 1,
}

DEFAULT_VARIANTS = {
    "fork_epoch_rule": None,
    "delivery_tip": "selected_tip",
    "payload_json": "byte_strict",
    "reinit_offer": "creator_private_staged",
}

ALLOWED_VARIANT_VALUES = {
    "fork_epoch_rule": {None, "common_ancestor", "nested_parent"},
    "delivery_tip": {"previous_tip", "selected_tip"},
    "payload_json": {"byte_strict", "semantic_lax"},
    "reinit_offer": {"creator_private_staged", "receiver_observable"},
}


def canonical_json(obj) -> str:
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=True)


def digest(obj) -> str:
    return hashlib.sha256(canonical_json(obj).encode("utf-8")).hexdigest()


def _policy(scenario):
    p = dict(DEFAULT_POLICY)
    p.update(scenario.get("policy") or {})
    return p


def _variant(variant):
    v = dict(DEFAULT_VARIANTS)
    v.update(variant or {})
    for key, val in v.items():
        if key not in ALLOWED_VARIANT_VALUES:
            raise ValueError(f"unknown variant key: {key}")
        if val not in ALLOWED_VARIANT_VALUES[key]:
            raise ValueError(f"unsupported value for variant {key}: {val}")
    return v


def _priority(branch):
    p = branch.get("tip_priority")
    if p is None:
        commits = branch.get("commits") or []
        p = commits[-1].get("priority") if commits else None
    if isinstance(p, str):
        return 0 if p.lower() in ("privileged", "0", "admin") else 1
    return 0 if p in (None, 0) else 1


def _committer(branch):
    c = branch.get("tip_committer")
    if c is None:
        commits = branch.get("commits") or []
        c = commits[-1].get("author") if commits else None
    return c or ""


def _digest_value(branch):
    d = branch.get("tip_digest")
    if d is None:
        commits = branch.get("commits") or []
        d = commits[-1].get("digest") if commits else 0
    return d if isinstance(d, int) else str(d)


def branch_fork_epoch(branch, variant):
    rule = variant.get("fork_epoch_rule")
    if rule == "common_ancestor":
        # earliest epoch in the candidate path shared with canonical retained history
        return branch.get("prefix_min_epoch", branch.get("fork_epoch", branch.get("divergence_epoch")))
    if rule == "nested_parent":
        # parent candidate state epoch for a nested branch (canonical prefix excluded)
        return branch.get("divergence_epoch", branch.get("fork_epoch", branch.get("prefix_min_epoch")))
    if "fork_epoch" in branch and branch["fork_epoch"] is not None:
        return branch["fork_epoch"]
    return branch.get("divergence_epoch", 0)


def eligible_branch(branch, base_epoch, anchor, policy, variant):
    fork = branch_fork_epoch(branch, variant)
    return fork >= anchor and fork <= base_epoch and (base_epoch - fork) <= policy["max_rewind_commits"]


def _branch_epochs(branch, fork_epoch):
    tip = branch.get("tip_epoch", fork_epoch)
    return range(int(fork_epoch) + 1, int(tip) + 1)


def _qualifying_accounts(branch, epoch, policy, variant):
    accounts = set()
    for w in branch.get("witnesses") or []:
        if not w.get("valid_payload", True):
            continue
        if int(w.get("branch_epoch", -1)) != int(epoch):
            continue
        # Witnesses are post-fork by definition (branch_epoch > fork_epoch); no extra timing flag.
        accounts.add(str(w.get("sender_account")))
    return accounts


def witness_summary(branch, policy, variant):
    fork = branch_fork_epoch(branch, variant)
    tip = int(branch.get("tip_epoch", fork))
    per_epoch = {}
    score = 0
    qualifying_epochs = 0
    limit = tip - policy["app_payload_past_epoch_limit"]
    for ep in _branch_epochs(branch, fork):
        if ep < limit:
            continue
        n = len(_qualifying_accounts(branch, ep, policy, variant))
        per_epoch[ep] = n
        if n >= policy["witness_quorum_senders_per_epoch"]:
            qualifying_epochs += 1
        score += min(n, policy["witness_quorum_senders_per_epoch"])
    quorum = qualifying_epochs >= policy["witness_quorum_epochs"]
    raw_depth = len(branch.get("commits") or [])
    effective = raw_depth + (policy["max_witness_override_depth"] if quorum else 0)
    return {
        "fork_epoch": fork,
        "raw_depth": raw_depth,
        "effective_depth": effective,
        "quorum": quorum,
        "witness_score": score,
        "per_epoch": per_epoch,
    }


def _better(a, b, policy, variant):
    sa = a["summary"]
    sb = b["summary"]
    if sa["effective_depth"] != sb["effective_depth"]:
        return sa["effective_depth"] > sb["effective_depth"]
    if sa["quorum"] != sb["quorum"]:
        return sa["quorum"]
    if sa["witness_score"] != sb["witness_score"]:
        return sa["witness_score"] > sb["witness_score"]
    pa, pb = _priority(a["branch"]), _priority(b["branch"])
    if pa != pb:
        return pa < pb
    ca, cb = _committer(a["branch"]), _committer(b["branch"])
    if ca != cb:
        return ca < cb
    return _digest_value(a["branch"]) < _digest_value(b["branch"])


def select_branch(scenario, variant=None):
    v = _variant(variant)
    policy = _policy(scenario)
    anchor = int(scenario.get("retained_anchor", 0))
    canonical = scenario.get("canonical") or {}
    base = int(scenario.get("pass_base", canonical.get("tip_epoch", 0)))
    infos = []
    for b in scenario.get("branches") or []:
        summary = witness_summary(b, policy, v)
        elig = eligible_branch(b, base, anchor, policy, v)
        infos.append({"id": b.get("id"), "branch": b, "summary": summary, "eligible": elig})
    eligible = [i for i in infos if i["eligible"]]
    winner = None
    best = None
    for info in eligible:
        if best is None or _better(info, best, policy, v):
            best = info
    if best is not None:
        winner = best["id"]
    selected = next((i for i in infos if i["id"] == winner), None)
    return {
        "variant": v,
        "policy": policy,
        "pass_base": base,
        "retained_anchor": anchor,
        "eligible_ids": sorted((i["id"] for i in eligible), key=lambda x: str(x)),
        "winner": winner,
        "winner_tip_epoch": int(selected["branch"].get("tip_epoch", 0)) if selected else None,
        "branches": {
            str(i["id"]): {
                "fork_epoch": i["summary"]["fork_epoch"],
                "eligible": i["eligible"],
                "raw_depth": i["summary"]["raw_depth"],
                "effective_depth": i["summary"]["effective_depth"],
                "quorum": i["summary"]["quorum"],
                "witness_score": i["summary"]["witness_score"],
            }
            for i in infos
        },
    }


def _ref_tip_for_delivery(scenario, selection, variant):
    canonical = scenario.get("canonical") or {}
    prev = int(scenario.get("pass_base", canonical.get("tip_epoch", 0)))
    if variant["delivery_tip"] == "previous_tip":
        return prev
    if selection.get("winner_tip_epoch") is not None:
        return int(selection["winner_tip_epoch"])
    return prev


def _classify(scenario, selection, variant):
    v = variant
    policy = selection["policy"]
    anchor = selection["retained_anchor"]
    canonical = scenario.get("canonical") or {}
    canonical_tip = int(canonical.get("tip_epoch", scenario.get("pass_base", 0)))
    pass_base = selection["pass_base"]
    winner = selection["winner"]
    elig_ids = set(selection["eligible_ids"])
    branch_by_id = {b.get("id"): b for b in scenario.get("branches") or []}
    commit_branch = {}
    for b in scenario.get("branches") or []:
        for c in b.get("commits") or []:
            if "id" in c:
                commit_branch[c["id"]] = b.get("id")
    ref_tip = _ref_tip_for_delivery(scenario, selection, v)
    dispositions = {}
    categories = {}
    events = []
    delivered = []
    invalidated = []
    stale = []
    deferred = []
    accepted = []
    for msg in scenario.get("messages") or []:
        mid = msg.get("id")
        kind = msg.get("kind", "app")
        disp = None
        cat = None
        if msg.get("malformed"):
            disp, cat = None, "invalid_encoding"
        elif not msg.get("group_known", True):
            disp, cat = None, "unknown_group"
        elif msg.get("duplicate"):
            disp, cat = None, "duplicate"
        elif msg.get("own_echo"):
            disp, cat = None, "own_echo"
        elif kind in ("commit", "proposal"):
            source_epoch = int(msg.get("source_epoch", 0))
            if source_epoch < anchor:
                disp, cat = "stale", "BeyondAnchor"
            elif not msg.get("parent_present", True) or not msg.get("parent_auth_ok", True):
                if canonical_tip - source_epoch > policy["max_rewind_commits"]:
                    disp, cat = "stale", "deferred_expired"
                else:
                    disp, cat = "deferred", "missing_parent_deferred"
            elif not msg.get("sender_sig_ok", True):
                # Terminal MLS authentication failure: pre-convergence category, no disposition.
                disp, cat = None, "invalid_signature"
            elif not msg.get("authz_ok", True):
                # Parent-relative authorization failure: pre-convergence category, no disposition.
                disp, cat = None, "authorization_failed"
            else:
                fork = int(msg.get("fork_epoch", source_epoch))
                if fork < anchor or fork > pass_base or (pass_base - fork) > policy["max_rewind_commits"]:
                    disp, cat = "stale", "outside_rollback_horizon"
                else:
                    bid = commit_branch.get(mid)
                    if bid is not None and bid != winner:
                        # Commits retained only on a non-selected eligible branch are deferred
                        # while that branch can still participate, and stale once permanently
                        # ineligible under the live canonical tip.
                        losing_branch = branch_by_id.get(bid) or {}
                        losing_fork = branch_fork_epoch(losing_branch, v)
                        live_tip = selection.get("winner_tip_epoch")
                        if live_tip is None:
                            live_tip = canonical_tip
                        if (losing_fork < anchor or losing_fork > pass_base or
                                int(live_tip) - losing_fork > policy["max_rewind_commits"]):
                            disp, cat = "stale", "outside_rollback_horizon"
                        else:
                            disp, cat = "deferred", "losing_branch_deferred"
                    else:
                        disp, cat = "accepted", "accepted"
        else:
            if not msg.get("payload_valid", True):
                disp, cat = "invalidated", "invalid_payload"
            elif msg.get("payload_canonical") is False and v["payload_json"] == "byte_strict":
                disp, cat = "invalidated", "noncanonical_json"
            else:
                dset = set(msg.get("decryptable_states") or [])
                mls_epoch = int(msg.get("mls_epoch", canonical_tip))
                winner_decrypt = msg.get("decryptable_on_canonical", False) or (winner is not None and winner in dset)
                losing = [bid for bid in elig_ids if bid != winner and bid in dset]
                if winner_decrypt:
                    if mls_epoch > ref_tip:
                        disp, cat = "deferred", "future_epoch"
                    elif ref_tip - mls_epoch > policy["app_payload_past_epoch_limit"]:
                        disp, cat = "stale", "BeyondAppRetention"
                    else:
                        disp, cat = "accepted", "accepted"
                elif losing:
                    # App messages decrypting only on losing branches are always invalidated
                    # (convergence.md "Applying the selected branch"; errors.md disposition table).
                    disp, cat = "invalidated", "losing_branch_invalidated"
                elif winner is None and winner in dset:
                    disp, cat = "accepted", "accepted"
                else:
                    disp, cat = "invalidated", "undecryptable"
        dispositions[mid] = disp
        categories[mid] = cat
        if disp == "accepted":
            accepted.append(mid)
            if kind == "app":
                delivered.append(mid)
                events.append({"type": "app_delivered", "message_id": mid})
            else:
                events.append({"type": "group_input_accepted", "message_id": mid})
        elif disp == "invalidated":
            invalidated.append(mid)
            events.append({"type": "app_invalidated" if kind == "app" else "input_invalidated", "message_id": mid, "category": cat})
        elif disp == "stale":
            stale.append(mid)
            events.append({"type": "app_stale" if kind == "app" else "input_stale", "message_id": mid, "category": cat})
        elif disp == "deferred":
            deferred.append(mid)
            events.append({"type": "app_deferred" if kind == "app" else "input_deferred", "message_id": mid, "category": cat})
        elif disp is None and cat is not None:
            events.append({"type": "input_rejected", "message_id": mid, "category": cat})
    if winner is not None:
        events.append({"type": "group_state_changed", "branch_id": winner, "epoch": selection.get("winner_tip_epoch")})
    return {
        "dispositions": dispositions,
        "categories": categories,
        "events": events,
        "delivered": sorted(delivered, key=str),
        "invalidated": sorted(invalidated, key=str),
        "stale": sorted(stale, key=str),
        "deferred": sorted(deferred, key=str),
        "accepted": sorted(accepted, key=str),
    }


def process(scenario, variant=None):
    v = _variant(variant)
    if scenario.get("domain"):
        return process_domain(scenario, v)
    selection = select_branch(scenario, v)
    classification = _classify(scenario, selection, v)
    winner = selection["winner"]
    branch_by_id = {b.get("id"): b for b in scenario.get("branches") or []}
    wb = branch_by_id.get(winner)
    canonical = scenario.get("canonical") or {}
    if wb is not None:
        members = sorted(wb.get("result_members", wb.get("members", canonical.get("members", []))))
        admins = sorted(wb.get("result_admins", wb.get("admins", canonical.get("admins", []))))
        lifecycle = wb.get("result_lifecycle", wb.get("lifecycle", canonical.get("lifecycle", "Stable")))
        epoch = int(wb.get("tip_epoch", selection.get("winner_tip_epoch") or canonical.get("tip_epoch", 0)))
        state_id = wb.get("result_state_id", wb.get("base_state", canonical.get("state_id", "state")))
    else:
        members = sorted(canonical.get("members", []))
        admins = sorted(canonical.get("admins", []))
        lifecycle = canonical.get("lifecycle", "Stable")
        epoch = int(canonical.get("tip_epoch", 0))
        state_id = canonical.get("state_id", "state")
    projection = {
        "canonical": {
            "selected_branch": winner,
            "state_id": state_id,
            "epoch": epoch,
            "members": members,
            "admins": admins,
            "lifecycle": lifecycle,
        },
        "dispositions": {str(k): classification["dispositions"][k] for k in sorted(classification["dispositions"], key=str)},
        "categories": {str(k): classification["categories"][k] for k in sorted(classification["categories"], key=str)},
        "delivered": classification["delivered"],
        "invalidated": classification["invalidated"],
        "stale": classification["stale"],
        "deferred": classification["deferred"],
        "events": classification["events"],
    }
    return {
        "variant": v,
        "selection": selection,
        "dispositions": classification["dispositions"],
        "categories": classification["categories"],
        "events": classification["events"],
        "delivered": classification["delivered"],
        "invalidated": classification["invalidated"],
        "stale": classification["stale"],
        "deferred": classification["deferred"],
        "canonical_projection": projection,
        "projection_digest": digest(projection),
    }


def reinit_validity(scenario, variant=None):
    v = _variant(variant)
    offers = scenario.get("staged_offers") or []
    deadline_passed = bool(scenario.get("abandonment_deadline_passed", False))
    welcome_ok = bool(scenario.get("welcome_predecessor_ok", True))
    new_ext = bool(scenario.get("new_extensions_ok", True))
    if deadline_passed:
        return {"valid": False, "reason": "abandonment_deadline"}
    if not welcome_ok:
        return {"valid": False, "reason": "welcome_predecessor_guard"}
    if not new_ext:
        return {"valid": False, "reason": "new_extensions_missing"}
    if v["reinit_offer"] == "creator_private_staged":
        if not offers:
            return {"valid": False, "reason": "staged_offer_missing"}
        for o in offers:
            if not (o.get("leaf_node_8011_valid") and o.get("old_leaf_bound")):
                return {"valid": False, "reason": "staged_offer_binding"}
        return {"valid": True, "reason": "creator_observable_all_staged"}
    # receiver_observable
    if not scenario.get("observable_required_8011", False):
        return {"valid": False, "reason": "required_8011_absent"}
    if not scenario.get("receiver_own_offer_authenticated", False):
        return {"valid": False, "reason": "receiver_offer_unauthenticated"}
    return {"valid": True, "reason": "receiver_observable"}



# ---- Domain handlers for conformance trace replay across normative slices ----

def _domain_result(domain, events, dispositions=None, extra=None):
    extra = extra or {}
    canonical = {
        "selected_branch": None,
        "state_id": domain,
        "epoch": extra.get("epoch", 0),
        "members": extra.get("members", []),
        "admins": extra.get("admins", []),
        "lifecycle": extra.get("lifecycle", "Stable"),
    }
    projection = {
        "canonical": canonical,
        "domain": domain,
        "domain_events": events,
        "dispositions": {str(k): v for k, v in sorted((dispositions or {}).items(), key=lambda kv: str(kv[0]))},
        "delivered": [], "invalidated": [], "stale": [], "deferred": [], "events": events,
    }
    return {
        "variant": None,
        "selection": {"winner": None},
        "dispositions": dispositions or {},
        "categories": {},
        "events": events,
        "delivered": [], "invalidated": [], "stale": [], "deferred": [],
        "canonical_projection": projection,
        "projection_digest": digest(projection),
    }


def _tags_commentary(tags):
    counts = {}
    for t in tags or []:
        name = t.get("name") if isinstance(t, dict) else None
        val = t.get("value") if isinstance(t, dict) else None
        if name is None and isinstance(t, (list, tuple)) and len(t) >= 2:
            name, val = t[0], t[1]
        counts.setdefault(str(name), []).append(val)
    phase_vals = counts.get("phase", [])
    turn_count = len(counts.get("turn", []))
    commentary = turn_count <= 1 and len(phase_vals) == 1 and phase_vals[0] == "commentary"
    return "commentary" if commentary else "ordinary"


def _key_valid(key):
    length = int(key.get("length", len(key.get("value", "")) if isinstance(key.get("value"), str) else 0))
    val = key.get("value")
    if isinstance(val, str):
        length = len(val)
        lower_hex = bool(re.match(r"^[0-9a-f]{64}$", val)) if False else all(c in "0123456789abcdef" for c in val)
        lower_hex = length == 64 and lower_hex
    else:
        lower_hex = bool(key.get("lowercase_hex", False))
    exact = bool(key.get("exact_compare", True))
    return length == 64 and lower_hex and exact


def _lifecycle_proposal_ok(p):
    kind = p.get("kind")
    shape = p.get("shape")
    required = p.get("required") or []
    committer = p.get("committer")
    result_admins = p.get("result_admins")
    if p.get("terminal"):
        return False, "terminal_group"
    if kind == "enable_disband":
        if shape == "standalone":
            return False, "standalone_lifecycle_proposal"
        if not p.get("enable_component", False):
            return False, "enablement_missing"
        return True, "accepted"
    if kind == "disband":
        if shape != "inline":
            return False, "standalone_lifecycle_proposal" if shape == "standalone" else "disband_must_be_inline"
        if not p.get("lifecycle_required", False) or "0x800c" not in required:
            return False, "disband_component_not_required"
        if result_admins is not None and sorted(result_admins) != ([committer] if committer else []):
            return False, "disband_admin_shape"
        return True, "accepted"
    if kind == "reinit":
        if shape not in ("inline", "by_reference"):
            return False, "standalone_lifecycle_proposal"
        return True, "accepted"
    return True, "accepted"


def _authz_commit_ok(c):
    kind = c.get("kind", "self_update")
    terminal = bool(c.get("terminal", False))
    if terminal:
        return False, "terminal"
    state_epoch = c.get("state_epoch")
    source_epoch = c.get("source_epoch")
    if state_epoch is not None and source_epoch is not None and source_epoch != state_epoch:
        return False, "source_epoch_mismatch"
    members = set(c.get("source_members") or [])
    admins = set(c.get("source_admins") or [])
    committer = c.get("committer")
    if members and committer not in members:
        return False, "committer_not_member"
    privileged = {"invite", "remove", "grant", "revoke", "enable_disband", "disband", "reinit"}
    if kind in privileged and admins and committer not in admins:
        return False, "committer_not_admin"
    target = c.get("target")
    if kind == "invite" and target in members:
        return False, "invite_existing_member"
    if kind == "grant":
        if target not in members or target in admins:
            return False, "grant_invalid_target"
    if kind == "revoke":
        if target not in admins or len(admins) <= 1:
            return False, "revoke_invalid_target"
    if kind == "remove":
        if target not in members or target == committer:
            return False, "remove_invalid_target"
    if kind == "self_remove":
        sender = c.get("sender")
        if sender != target:
            return False, "self_remove_sender_target_mismatch"
        if sender in admins or c.get("sender_is_admin", False):
            return False, "admin_self_remove_forbidden"
        if c.get("committer") == sender:
            return False, "committer_is_leaving_sender"
        if c.get("committer_leaf") is not None and c.get("sender_leaf") is not None and c.get("committer_leaf") == c.get("sender_leaf"):
            return False, "committer_leaf_is_leaving_sender"
    if kind == "enable_disband":
        if c.get("shape") == "standalone" or not c.get("enable_component", False):
            return False, "enable_disband_shape_or_component"
    if kind == "disband":
        if c.get("shape") != "inline":
            return False, "standalone_lifecycle_proposal"
        if not c.get("lifecycle_required", True) or "0x800c" not in (c.get("required") or []):
            return False, "disband_component_not_required"
        if c.get("result_admins") is not None and sorted(c.get("result_admins")) != ([committer] if committer else []):
            return False, "disband_admin_shape"
    if kind == "reinit" and c.get("shape") not in ("inline", "by_reference"):
        return False, "standalone_lifecycle_proposal"
    return True, "accepted"


def _welcome_result(scenario):
    st = scenario.get("state") or {}
    w = scenario.get("welcome") or {}
    phase = int(st.get("phase", 0))
    old_status = st.get("old_status", "Stable")
    pending = bool(st.get("pending_settle", False))
    old_terminal = bool(st.get("old_terminal", False))
    info_present = bool(st.get("reinit_info_present", False))
    non_reinit = bool(w.get("non_reinit", False))
    epoch = int(w.get("epoch", 0))
    has_8010 = bool(w.get("has_0x8010", False))
    old_matches = bool(w.get("old_group_matches_disbanded", False))
    group_matches_new = bool(w.get("group_id_matches_new", False))
    trusted = bool(w.get("trusted_handoff", False))
    if non_reinit:
        if trusted:
            disp = "trusted_handoff"
        elif epoch < 1:
            disp = "ordinary_join"
        elif pending:
            disp = "deferred_non_reinit"
        elif old_status == "Disbanded" and has_8010 and old_matches:
            disp = "ReInitPredecessorMismatch"
        elif old_status == "Reinitialized" and info_present and (group_matches_new or (has_8010 and old_matches)):
            disp = "ReInitPredecessorMismatch"
        else:
            disp = "ordinary_join"
    else:
        if phase in (1, 2):
            disp = "reinit_welcome_candidate"
        else:
            disp = "reinit_welcome_unexpected"
    install_valid = (not non_reinit) and phase == 2 and old_terminal and info_present
    return disp, install_valid


def process_domain(scenario, variant=None):
    v = _variant(variant)
    domain = scenario.get("domain")
    if domain == "agents_tag":
        tags = scenario.get("tags") or []
        outcome = _tags_commentary(tags)
        events = [{"type": "agents_tag", "outcome": outcome}]
        return _domain_result(domain, events, {"tag": outcome}, {"classification": outcome})
    if domain == "agents_key":
        key = scenario.get("key") or {}
        ok = _key_valid(key)
        outcome = "valid_key" if ok else "invalid_key"
        events = [{"type": "agents_key", "outcome": outcome}]
        return _domain_result(domain, events, {"key": outcome}, {"classification": outcome})
    if domain == "agents_setting":
        present = bool(scenario.get("options_present", False))
        opts = sorted(str(x) for x in (scenario.get("options") or [])) if present else []
        outcome = "options_presented" if present else "options_absent"
        events = [{"type": "agents_setting", "outcome": outcome, "presented": opts}]
        return _domain_result(domain, events, {"setting": outcome}, {"classification": outcome, "presented": opts})
    if domain == "lifecycle_proposal":
        p = scenario.get("proposal") or scenario
        ok, reason = _lifecycle_proposal_ok(p)
        events = [{"type": "lifecycle_proposal", "accepted": ok, "reason": reason}]
        return _domain_result(domain, events, {"proposal": "accepted" if ok else "rejected"}, {"accepted": ok, "reason": reason})
    if domain == "lifecycle_transition":
        kind = scenario.get("candidate_kind", "fork")
        observe = bool(scenario.get("observe", True))
        select = scenario.get("select", "continue")
        lc = "Recovering" if kind in ("fork", "disband", "reinit") else "Stable"
        observable = lc == "Recovering"
        observed = bool(observable and observe)
        if select == "terminal" and kind in ("disband", "reinit"):
            final_lc = "Disbanded" if kind == "disband" else "Reinitialized"
            terminal = True
        else:
            final_lc = "Stable"
            terminal = False
        events = [
            {"type": "lifecycle_observing", "lifecycle": lc, "observable": observable, "observed": observed},
            {"type": "lifecycle_final", "lifecycle": final_lc, "terminal": terminal},
        ]
        return _domain_result(domain, events, {"lifecycle": final_lc},
                              {"lifecycle": final_lc, "observable": observable, "observed": observed,
                               "terminal": terminal, "epoch": 1})
    if domain == "deferred_reclass":
        c = scenario.get("commit") or scenario
        source_epoch = int(c.get("source_epoch", 0))
        tip = int(scenario.get("canonical_tip", c.get("canonical_tip", 0)))
        max_rewind = int(scenario.get("max_rewind", DEFAULT_POLICY["max_rewind_commits"]))
        disp = "stale" if tip - source_epoch > max_rewind else "deferred"
        cat = "deferred_expired" if disp == "stale" else "deferred_active"
        events = [{"type": "deferred_reclass", "disposition": disp, "category": cat}]
        return _domain_result(domain, events, {"commit": disp}, {"disposition": disp, "category": cat})
    if domain == "reinit_offer":
        res = reinit_validity(scenario, variant)
        events = [{"type": "reinit_offer", "valid": res["valid"], "reason": res["reason"]}]
        return _domain_result(domain, events, {"reinit": "valid" if res["valid"] else "invalid"},
                              {"valid": res["valid"], "reason": res["reason"]})
    if domain == "welcome":
        disp, install = _welcome_result(scenario)
        events = [{"type": "welcome", "disposition": disp, "install_valid": install}]
        return _domain_result(domain, events, {"welcome": disp},
                              {"disposition": disp, "install_valid": install})
    if domain == "authz_commit":
        c = scenario.get("commit") or scenario
        ok, reason = _authz_commit_ok(c)
        events = [{"type": "authz_commit", "accepted": ok, "reason": reason}]
        return _domain_result(domain, events, {"commit": "accepted" if ok else "authorization_failed"},
                              {"accepted": ok, "reason": reason})
    raise ValueError(f"unknown domain: {domain}")
