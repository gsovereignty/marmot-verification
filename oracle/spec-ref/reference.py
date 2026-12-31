#!/usr/bin/env python3
"""Independent semantic reference for the Marmot protocol convergence core.

Owned independently of all implementation adapters. Standard library only; no
imports from implementation repositories. Deterministic for a given input and
variant selection.

Every rule below cites the upstream clause (spec-source/, read-only) it states.
Only two interpretation switches remain, one per still-registered genuine
ambiguity in spec/ambiguities.yaml (AMB-PAYLOAD-01, AMB-REINIT-01). Unknown or
withdrawn variant keys raise rather than silently choosing. The defaults are
the readings upstream states directly:

* payload_json = "semantic_lax": foundation/application-messages.md L56-L66
  lists exactly four reject conditions (sig member, unknown top-level member,
  duplicate object keys, id mismatch) and defers canonical JSON to future
  message kinds; key order and whitespace do not cause rejection.
* fork_epoch is the divergence epoch only (protocol-core/convergence.md L236);
  there is no fork-epoch variant.
* The delivery window reference tip is the canonical tip of the selected
  branch (protocol-core/retained-history.md L76; convergence.md L383-L390,
  L398-L399); there is no delivery-tip variant.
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
    "payload_json": "semantic_lax",
    "reinit_offer": "creator_private_staged",
}

# The retained canonical suffix is a candidate in every pass: convergence.md
# L165-L168 says the retained canonical suffix and the divergent edge provide
# at least two candidate branches from a shared fork_epoch. The synthetic id
# never collides with a scenario branch id.
CANONICAL_BRANCH_ID = "canonical"

# Scenario canonical blocks may carry the canonical tip Commit's metadata
# (convergence.md L234-L254). When omitted, these synthetic defaults describe a
# privileged admin tip; they are scenario fixtures, not an upstream rule.
DEFAULT_CANONICAL_META = {
    "tip_priority": "privileged",
    "tip_committer": "a0",
    "tip_digest": 0,
}

ALLOWED_VARIANT_VALUES = {
    "payload_json": {"byte_strict", "semantic_lax"},
    "reinit_offer": {"creator_private_staged", "receiver_observable"},
}

# Variant key -> the registered ambiguity it belongs to (spec/ambiguities.yaml).
VARIANT_AMBIGUITY = {
    "payload_json": "AMB-PAYLOAD-01",
    "reinit_offer": "AMB-REINIT-01",
}


class ScenarioError(ValueError):
    """The scenario describes a state upstream's definitions make impossible."""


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
    # convergence.md L339, L372: privileged < ordinary.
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


def digest_number(value):
    """Order key for a tip digest (convergence.md L346-L347: byte order).

    Integers compare numerically. A string of 64 hex characters is the 32
    digest bytes; a decimal string is an abstract small digest. Digests are
    never compared as text of differing width.
    """
    if isinstance(value, bool):
        raise ScenarioError(f"tip_digest must be an integer or digest string, got {value!r}")
    if isinstance(value, int):
        return value
    if isinstance(value, str):
        s = value.strip().lower()
        if re.fullmatch(r"[0-9]+", s) and len(s) != 64:
            return int(s)
        if re.fullmatch(r"[0-9a-f]+", s):
            return int(s, 16)
    raise ScenarioError(f"tip_digest must be an integer or digest string, got {value!r}")


def _digest_value(branch):
    d = branch.get("tip_digest")
    if d is None:
        commits = branch.get("commits") or []
        d = commits[-1].get("digest") if commits else 0
    return digest_number(0 if d is None else d)


def branch_fork_epoch(branch):
    """convergence.md L236: the epoch where the branch diverged from retained
    canonical state. `divergence_epoch` is accepted as a synonym; no other
    reading is implemented."""
    fork = branch.get("fork_epoch")
    div = branch.get("divergence_epoch")
    if fork is None:
        fork = div
    elif div is not None and int(div) != int(fork):
        raise ScenarioError(f"branch {branch.get('id')}: fork_epoch {fork} != divergence_epoch {div}")
    if fork is None:
        raise ScenarioError(f"branch {branch.get('id')}: fork_epoch missing")
    return int(fork)


def raw_commit_depth(branch):
    """convergence.md L255-L258: raw_commit_depth is the number of valid
    commits from fork_epoch to tip_epoch, and the branch epochs are the epochs
    strictly greater than fork_epoch and at most tip_epoch. Each commit advances
    exactly one epoch, so the depth is tip_epoch - fork_epoch. A branch whose
    listed commits disagree with its epochs, or that has no commit, is not a
    possible candidate. The synthetic retained canonical suffix may have depth
    0 when no divergent eligible edge exists (it is still a candidate)."""
    fork = branch_fork_epoch(branch)
    if branch.get("tip_epoch") is None:
        raise ScenarioError(f"branch {branch.get('id')}: tip_epoch missing")
    depth = int(branch["tip_epoch"]) - fork
    if branch.get("canonical_suffix"):
        if depth < 0:
            raise ScenarioError(
                f"canonical suffix: tip_epoch {branch['tip_epoch']} precedes shared fork_epoch {fork}")
        return depth
    if depth < 1:
        raise ScenarioError(f"branch {branch.get('id')}: tip_epoch {branch['tip_epoch']} must exceed fork_epoch {fork}")
    commits = branch.get("commits")
    if commits is not None and len(commits) != depth:
        raise ScenarioError(
            f"branch {branch.get('id')}: {len(commits)} commits listed but tip_epoch - fork_epoch = {depth}")
    return depth


def eligible_branch(branch, base_epoch, anchor, policy):
    # convergence.md L265-L273: inside the rollback horizon relative to the
    # frozen pass base, and no state older than the retained anchor.
    fork = branch_fork_epoch(branch)
    return fork >= anchor and fork <= base_epoch and (base_epoch - fork) <= policy["max_rewind_commits"]


def _witness_valid(w, variant):
    # convergence.md L283-L287: complete payload checks, not decryption alone.
    if not w.get("valid_payload", True):
        return False
    if variant["payload_json"] == "byte_strict" and w.get("payload_canonical") is False:
        return False
    return True


def _qualifying_accounts(branch, epoch, variant):
    # convergence.md L292-L297: distinct Marmot sender identity per branch epoch.
    accounts = set()
    for w in branch.get("witnesses") or []:
        if not _witness_valid(w, variant):
            continue
        if int(w.get("branch_epoch", -1)) != int(epoch):
            continue
        accounts.add(str(w.get("sender_account")))
    return accounts


def witness_summary(branch, policy, variant=None):
    variant = _variant(variant)
    fork = branch_fork_epoch(branch)
    raw_depth = raw_commit_depth(branch)
    tip = int(branch["tip_epoch"])
    per_epoch = {}
    score = 0
    qualifying_epochs = 0
    # Branch epochs: fork_epoch < e <= tip_epoch (L258); witness window uses the
    # candidate tip as reference tip (L288-L290, retained-history.md L73-L77).
    for ep in range(fork + 1, tip + 1):
        if tip - ep > policy["app_payload_past_epoch_limit"]:
            continue
        n = len(_qualifying_accounts(branch, ep, variant))
        per_epoch[ep] = n
        if n >= policy["witness_quorum_senders_per_epoch"]:
            qualifying_epochs += 1
        score += min(n, policy["witness_quorum_senders_per_epoch"])
    quorum = qualifying_epochs >= policy["witness_quorum_epochs"]
    effective = raw_depth + (policy["max_witness_override_depth"] if quorum else 0)
    return {
        "fork_epoch": fork,
        "raw_depth": raw_depth,
        "effective_depth": effective,
        "quorum": quorum,
        "witness_score": score,
        "per_epoch": per_epoch,
    }


def _better(a, b):
    # convergence.md L334-L339, in order.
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


def _canonical_meta(scenario):
    c = scenario.get("canonical") or {}
    meta = dict(DEFAULT_CANONICAL_META)
    for key in ("tip_priority", "tip_committer", "tip_digest"):
        if c.get(key) is not None:
            meta[key] = c[key]
    return {
        "state_id": c.get("state_id", "state"),
        "tip_epoch": int(c.get("tip_epoch", scenario.get("pass_base", 0))),
        "members": list(c.get("members") or []),
        "admins": list(c.get("admins") or []),
        "lifecycle": c.get("lifecycle", "Stable"),
        "tip_priority": meta["tip_priority"],
        "tip_committer": meta["tip_committer"],
        "tip_digest": meta["tip_digest"],
        "witnesses": list(c.get("witnesses") or []),
        "commits": list(c.get("commits") or []),
    }


def canonical_candidate(scenario, variant=None):
    """The retained canonical suffix as a candidate branch.

    convergence.md L165-L168: the retained canonical suffix and the divergent
    edge are candidates from a shared fork_epoch. The shared fork is the
    earliest divergence among eligible candidates (the pinned model's
    commonFork reading of the mixed-fork case; convergence.md L236, L255-L258).
    """
    v = _variant(variant)
    policy = _policy(scenario)
    anchor = int(scenario.get("retained_anchor", 0))
    meta = _canonical_meta(scenario)
    base = int(scenario.get("pass_base", meta["tip_epoch"]))
    eligible_forks = [branch_fork_epoch(b) for b in scenario.get("branches") or []
                      if eligible_branch(b, base, anchor, policy)]
    shared_fork = min(eligible_forks) if eligible_forks else meta["tip_epoch"]
    branch = {
        "id": CANONICAL_BRANCH_ID,
        "canonical_suffix": True,
        "base_state": meta["state_id"],
        "fork_epoch": shared_fork,
        "tip_epoch": meta["tip_epoch"],
        "tip_priority": meta["tip_priority"],
        "tip_committer": meta["tip_committer"],
        "tip_digest": meta["tip_digest"],
        "commits": meta["commits"],
        "witnesses": meta["witnesses"],
        "result_members": meta["members"],
        "result_admins": meta["admins"],
        "result_lifecycle": meta["lifecycle"],
        "result_state_id": meta["state_id"],
    }
    return branch, meta, base, policy, anchor, v


def select_branch(scenario, variant=None):
    cbranch, meta, base, policy, anchor, v = canonical_candidate(scenario, variant)
    # The canonical suffix is always eligible: it is the retained state the
    # client already holds (convergence.md L165-L168).
    infos = [{"id": CANONICAL_BRANCH_ID, "branch": cbranch,
              "summary": witness_summary(cbranch, policy, v), "eligible": True}]
    for b in scenario.get("branches") or []:
        summary = witness_summary(b, policy, v)
        elig = eligible_branch(b, base, anchor, policy)
        infos.append({"id": b.get("id"), "branch": b, "summary": summary, "eligible": elig})
    eligible = [i for i in infos if i["eligible"]]
    best = None
    for info in eligible:
        if best is None or _better(info, best):
            best = info
    winner = best["id"] if best is not None else None
    selected = next((i for i in infos if i["id"] == winner), None)
    return {
        "variant": v,
        "policy": policy,
        "pass_base": base,
        "retained_anchor": anchor,
        "canonical_fork_epoch": int(cbranch["fork_epoch"]),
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


# foundation/application-messages.md L56-L61: the four structural reject
# conditions. (message flag, value that triggers rejection, reason)
PAYLOAD_REJECT_RULES = (
    ("payload_has_sig", True, "sig_member"),
    ("payload_unknown_member", True, "unknown_top_level_member"),
    ("payload_duplicate_keys", True, "duplicate_object_keys"),
    ("payload_id_matches", False, "id_mismatch"),
    # Legacy aggregate flag: one of the four conditions holds, unspecified which.
    ("payload_valid", False, "structural_reject"),
)


def payload_reject_reason(msg, variant):
    """Return why the decoder rejects this payload, or None.

    Default reading: exactly the four conditions of application-messages.md
    L56-L61; canonical JSON is deferred to future message kinds (L65-L66), so
    key order and whitespace (`payload_canonical: false`) do not reject. Under
    the AMB-PAYLOAD-01 variant `byte_strict` (canonical-encoding.md L84-L85
    applied to app payloads) non-canonical bytes are rejected as well.
    """
    for flag, bad, reason in PAYLOAD_REJECT_RULES:
        if flag in msg and bool(msg[flag]) is bad:
            return reason
    if variant["payload_json"] == "byte_strict" and msg.get("payload_canonical") is False:
        return "noncanonical_bytes"
    return None


def _later_pass_eligible(branch, anchor, live_tip, policy):
    # convergence.md L275-L279: a losing branch remains eligible for a later
    # pass while its fork_epoch is inside the rollback horizon measured from
    # the live canonical tip and its state is at or after the retained anchor.
    fork = branch_fork_epoch(branch)
    return fork >= anchor and fork <= live_tip and (live_tip - fork) <= policy["max_rewind_commits"]


def _owning_branches(msg, kind, commit_branch):
    """Branches whose commit path contains (commit) or consumes (proposal) msg."""
    owners = set()
    if kind == "commit":
        if msg.get("id") in commit_branch:
            owners.add(commit_branch[msg["id"]])
        elif msg.get("branch_id") is not None:
            owners.add(msg["branch_id"])
    else:
        for cid in msg.get("consumed_by") or []:
            if cid in commit_branch:
                owners.add(commit_branch[cid])
        for bid in msg.get("consumed_by_branches") or []:
            owners.add(bid)
    return owners


def _classify(scenario, selection, variant):
    v = variant
    policy = selection["policy"]
    anchor = selection["retained_anchor"]
    canonical = scenario.get("canonical") or {}
    canonical_tip = int(canonical.get("tip_epoch", scenario.get("pass_base", 0)))
    pass_base = selection["pass_base"]
    winner = selection["winner"]
    elig_ids = set(selection["eligible_ids"])
    canonical_branch, _meta, _base, _policy, _anchor, _v = canonical_candidate(scenario, variant)
    branch_by_id = {b.get("id"): b for b in scenario.get("branches") or []}
    branch_by_id[CANONICAL_BRANCH_ID] = canonical_branch
    commit_branch = {}
    for c in canonical_branch.get("commits") or []:
        cid = c.get("id") if isinstance(c, dict) else c
        if cid is not None:
            commit_branch[cid] = CANONICAL_BRANCH_ID
    for b in scenario.get("branches") or []:
        for c in b.get("commits") or []:
            cid = c.get("id") if isinstance(c, dict) else c
            if cid is not None:
                commit_branch[cid] = b.get("id")
    # The canonical tip after applying the selected branch. Dispositions are
    # computed as part of the selected branch's projection (convergence.md
    # L383-L390), and delivery uses "the canonical tip epoch"
    # (retained-history.md L76).
    live_tip = selection.get("winner_tip_epoch")
    if live_tip is None:
        live_tip = canonical_tip
    live_tip = int(live_tip)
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
        detail = None
        # errors.md L46-L55: branch-independent gates and local admission checks
        # produce a rejection category and no convergence disposition.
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
                # convergence.md L402-L403; errors.md L98.
                disp, cat = "stale", "BeyondAnchor"
            elif not msg.get("parent_present", True) or not msg.get("parent_auth_ok", True):
                # errors.md L57-L60; convergence.md L212-L226 (expiry uses the
                # client's current canonical tip and the authenticated source epoch).
                if canonical_tip - source_epoch > policy["max_rewind_commits"]:
                    disp, cat = "stale", "deferred_expired"
                else:
                    disp, cat = "deferred", "missing_parent_deferred"
            elif not msg.get("sender_sig_ok", True):
                # errors.md L60-L61: terminal, no convergence disposition.
                disp, cat = None, "invalid_signature"
            elif not msg.get("authz_ok", True):
                # errors.md L63-L68: terminal, no convergence disposition.
                disp, cat = None, "authorization_failed"
            else:
                owners = _owning_branches(msg, kind, commit_branch)
                unknown = [o for o in owners if o not in branch_by_id]
                if unknown:
                    raise ScenarioError(f"message {mid}: unknown branch {unknown[0]}")
                if winner is not None and winner in owners:
                    # convergence.md L392, L395: selected path / consumed by selected commits.
                    disp, cat = "accepted", "accepted"
                elif owners:
                    # convergence.md L393-L394 (commits) and L396-L397 (proposals):
                    # deferred while the non-selected branch can still participate
                    # in a later pass, stale once permanently ineligible (L275-L279).
                    if any(_later_pass_eligible(branch_by_id[o], anchor, live_tip, policy) for o in owners):
                        disp, cat = "deferred", "losing_branch_deferred"
                    else:
                        disp, cat = "stale", "outside_rollback_horizon"
                elif kind == "commit":
                    # No branch attribution: a commit on the retained canonical
                    # path shared by every candidate. Its own fork point must
                    # still be inside the horizon (inbound-processing.md L102-L104).
                    fork = int(msg.get("fork_epoch", source_epoch))
                    if fork < anchor or fork > pass_base or (pass_base - fork) > policy["max_rewind_commits"]:
                        disp, cat = "stale", "outside_rollback_horizon"
                    else:
                        disp, cat = "accepted", "accepted"
                else:
                    # A proposal no commit has consumed is not part of, or
                    # consumed by, the selected branch (errors.md L39), so it
                    # is not accepted. It stays deferred while a commit at its
                    # epoch could still consume it and is stale once the
                    # canonical tip has passed its epoch (errors.md L40-L42).
                    if source_epoch < live_tip:
                        disp, cat = "stale", "proposal_epoch_passed"
                    else:
                        disp, cat = "deferred", "proposal_unconsumed"
        else:
            dset = set(msg.get("decryptable_states") or [])
            mls_epoch = int(msg.get("mls_epoch", canonical_tip))
            on_selected = bool(msg.get("decryptable_on_canonical", False)) or (winner is not None and winner in dset)
            on_losing = [bid for bid in sorted(elig_ids, key=str) if bid != winner and bid in dset]
            on_ineligible = [bid for bid in dset if bid in branch_by_id and bid not in elig_ids]
            outside_window = live_tip - mls_epoch > policy["app_payload_past_epoch_limit"]
            reject = payload_reject_reason(msg, v) if (on_selected or on_losing or on_ineligible) else None
            if on_selected:
                if mls_epoch > live_tip:
                    # retained-history.md L81-L82.
                    disp, cat = "deferred", "future_epoch"
                elif outside_window:
                    # retained-history.md L79; convergence.md L402: an expired
                    # app message is stale before payload decoding is considered.
                    disp, cat = "stale", "BeyondAppRetention"
                elif reject:
                    # application-messages.md L56-L61: decoders MUST reject.
                    # errors.md L18, L43, L75-L76, L81-L82: a rejection category, not a
                    # disposition; `invalidated` is reserved for losing-branch
                    # messages and nothing is delivered.
                    disp, cat, detail = None, "invalid_encoding", reject
                else:
                    # convergence.md L398-L399.
                    disp, cat = "accepted", "accepted"
            elif outside_window:
                disp, cat = "stale", "BeyondAppRetention"
            elif reject and (on_losing or on_ineligible):
                disp, cat, detail = None, "invalid_encoding", reject
            elif on_losing:
                # convergence.md L400-L401; errors.md L43.
                disp, cat = "invalidated", "losing_branch_invalidated"
            elif on_ineligible:
                # convergence.md L277-L278: retained-only inputs of a permanently
                # ineligible branch become stale.
                disp, cat = "stale", "ineligible_branch_only"
            else:
                # No retained state decrypts it and it has not expired:
                # retained-history.md L81-L82; errors.md L40-L41.
                disp, cat = "deferred", "no_decrypting_state"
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
            events.append({"type": "app_invalidated", "message_id": mid, "category": cat})
        elif disp == "stale":
            stale.append(mid)
            events.append({"type": "app_stale" if kind == "app" else "input_stale", "message_id": mid, "category": cat})
        elif disp == "deferred":
            deferred.append(mid)
            events.append({"type": "app_deferred" if kind == "app" else "input_deferred", "message_id": mid, "category": cat})
        elif disp is None and cat is not None:
            ev = {"type": "input_rejected", "message_id": mid, "category": cat}
            if detail:
                ev["reason"] = detail
            events.append(ev)
    if winner is not None and winner != CANONICAL_BRANCH_ID:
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
