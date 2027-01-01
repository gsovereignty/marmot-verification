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

import base64
import hashlib
import json
import re
from urllib.parse import urlsplit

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
    if domain == "obligation_case":
        rule = scenario.get("rule")
        inp = scenario.get("input") or {}
        outcome = obligation_case_result(rule, inp)
        events = [{"type": "obligation_case", "rule": rule, "outcome": outcome}]
        return _domain_result(domain, events, {"case": outcome}, {"outcome": outcome})
    raise ValueError(f"unknown domain: {domain}")


# ---- Obligation-case rule evaluator ----
# Each rule is a small independent decision procedure derived from the cited
# upstream clause in the case's obligation record (spec/obligations.yaml). The
# inputs are structured facts/bytes; results are deterministic outcome labels.

OBLIGATION_RULE_CITATIONS = {
    "quic_varint": "foundation/canonical-encoding.md#quic-length-prefixes@L69-L70",
    "decode_bounds": "foundation/canonical-encoding.md#marmot-binary-profile@L36-L36",
    "consume_exact": "foundation/canonical-encoding.md#marmot-binary-profile@L37-L37",
    "vector_items": "foundation/canonical-encoding.md#marmot-binary-profile@L40-L41",
    "preimage_boundary": "foundation/canonical-encoding.md#tuple-and-preimage-boundaries@L46-L51",
    "wire_version": "foundation/canonical-encoding.md#cryptographic-derivations@L168-L170",
    "unknown_bytes": "foundation/canonical-encoding.md#unknown-bytes@L150-L152",
    "text_compare": "foundation/canonical-encoding.md#text@L110-L111",
    "text_field": "foundation/identity.md / transports/nostr.md / features/encrypted-media.md",
    "hex_field": "foundation/canonical-encoding.md#text / transports/nostr.md",
    "media_type": "foundation/canonical-encoding.md#media-type-canonicalization@L120-L133",
    "canonical_bytes": "foundation/canonical-encoding.md#canonical-decoding@L84-L86",
    "json_number": "features/agents-in-chats.md#common-rules@L95-L95",
    "json_exact_sum": "app-components/message-retention-v1.md#state@L43-L44",
    "json_duplicate": "features/agents-in-chats.md#common-rules@L96-L97",
    "json_null": "features/agents-in-chats.md#item-types-and-their-fields@L182-L184",
    "component_dictionary": "app-components/README.md#which-rules-apply@L343-L346 and #conformance-cases@L396-L405",
    "component_duplicate_ids": "app-components/README.md#conformance-cases@L403-L403",
    "component_required_ids": "app-components/README.md#conformance-cases@L403-L403",
    "component_8008": "app-components/group-encrypted-media-v2.md#migration@L118-L119",
    "component_format_constant": "app-components/README.md#component-ids@L70-L71",
    "nostr_tags": "transports/nostr.md#event-identity-and-tag-cardinality@L60-L91",
    "nostr_encoding_tag": "transports/nostr.md#transport-byte-encoding@L41-L43",
    "nostr_content": "transports/nostr.md#group-message-delivery@L142-L142",
    "nostr_expiration": "transports/nostr.md#message-expiration@L195-L200",
    "nostr_pq_welcome": "transports/nostr.md#envelope-format-kind-442-and-marmotpqwelcomev1@L401-L425",
    "nostr_mpw_payload": "transports/nostr.md#envelope-format-kind-442-and-marmotpqwelcomev1@L427-L434",
    "nostr_ratchet_ref": "transports/nostr.md#envelope-format-kind-442-and-marmotpqwelcomev1@L419-L425",
    "nostr_created_at": "transports/nostr.md#envelope-format-kind-442-and-marmotpqwelcomev1@L388-L389",
    "nostr_ref_tag": "transports/nostr.md#keypackage-publication@L715-L716",
    "nostr_app_components": "transports/nostr.md#keypackage-publication@L718-L719",
    "nostr_r_marker": "transports/nostr.md#keypackage-publication@L730-L731",
    "nostr_device_metadata": "transports/nostr.md#keypackage-publication@L709-L710",
    "nostr_validation": "transports/nostr.md#validation-before-peeling@L981-L982",
    "nostr_wire_size": "transports/nostr.md#kind-444-legacy-classical-welcome-rumor@L324-L327",
    "nostr_relay_hint": "transports/nostr.md#kind-444-legacy-classical-welcome-rumor@L287-L289",
    "nostr_metadata_leak": "transports/nostr.md#metadata-exposed-to-the-transport@L1045-L1046",
    "nostr_pairing_rumor": "transports/nostr.md#pairing-delivery@L634-L634",
    "nostr_welcome_rumor": "transports/nostr.md#kind-444-legacy-classical-welcome-rumor@L329-L351",
    "relay_url": "transports/nostr.md#relay-url-profile@L49-L55",
    "relay_url_style": "transports/nostr.md#relay-url-profile@L55-L55",
    "avatar_url": "app-components/group-avatar-url-v1.md#validation@L54-L72",
    "endpoint_url": "app-components/group-encrypted-media-v2.md#validation@L82-L90",
    "endpoint_order": "app-components/group-encrypted-media-v2.md#state@L47-L48",
    "media_reference": "features/encrypted-media.md#current-version@L25-L27",
    "blurhash": "features/encrypted-media.md#message-shape@L50-L50",
    "blossom_media_type": "app-components/group-blossom-image-v1.md#validation@L116-L117",
    "preserve_exact": "features/encrypted-media.md#filename-profile@L91-L92",
    "list_order": "app-components/group-encrypted-media-v2.md#state@L47-L48",
    "no_repair": "foundation/canonical-encoding.md#canonical-decoding@L84-L86",
    "media_format": "app-components/group-encrypted-media-v2.md#state@L37-L37",
    "mls_suite_support": "foundation/mls-protocol.md#ciphersuite-profile@L17-L22",
    "mls_ciphersuite_table": "foundation/registries.md#ciphersuites@L87-L88",
    "mls_ref_length": "foundation/mls-protocol.md#ciphersuite-profile@L40-L41",
    "mls_capabilities": "foundation/mls-protocol.md#capability-advertisement@L45-L54",
    "mls_handshake_confidential": "foundation/mls-protocol.md#handshake-wire-format@L76-L77",
    "mls_exporter_separation": "foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L139-L139",
    "delivery_address": "foundation/identity.md#delivery-addressing-is-separate@L97-L98",
    "group_id_private": "protocol-core/group-setup.md#behavior@L21-L22",
    "slot_source": "foundation/key-packages.md#devices-and-publication-slots@L95-L96",
    "secondary_slot_capability": "foundation/key-packages.md#devices-and-publication-slots@L126-L128",
    "lifetime": "foundation/key-packages.md#refreshing-a-slot@L144-L145",
    "policy_version": "protocol-core/convergence.md#convergence-policy@L160-L160",
    "proof_created_at": "foundation/authorization-proofs.md#common-proof-envelope@L34-L35",
    "authority_kinds": "foundation/authorization-proofs.md#proof-class-event@L49-L54",
    "signed_field_match": "foundation/authorization-proofs.md#proof-class-event@L53-L54",
    "newer_proof_fallback": "foundation/authorization-proofs.md#versioning@L115-L115",
    "proof_published": "foundation/authorization-proofs.md#authorization-proofs@L8-L8",
    "identity_proof_tags": "app-components/account-identity-proof-v2.md#signing-event@L68-L73",
    "identity_key_length": "app-components/account-identity-proof-v2.md#signing-event@L62-L65",
    "identity_scheme_valid": "app-components/account-identity-proof-v2.md#signing-event@L68-L69",
    "identity_published": "app-components/account-identity-proof-v2.md#signing-event@L72-L73",
    "app_payload_decoders": "foundation/application-messages.md#encoding@L56-L61",
    "nip01_id": "foundation/application-messages.md#shape@L37-L39",
    "payload_sig": "foundation/application-messages.md#shape@L45-L46",
    "pubkey_auth": "foundation/application-messages.md#receiver-authentication@L70-L72",
    "system_tag": "foundation/application-messages.md#group-system-events-kind-1210@L212-L212",
    "kind9_phase": "features/agents-in-chats.md#common-rules@L95-L97",
    "agents_account_key": "features/agents-in-chats.md#common-rules@L96-L97",
    "agents_setting": "features/agents-in-chats.md#item-types-and-their-fields@L182-L184",
    "agents_counter": "features/agents-in-chats.md#common-rules@L95-L95",
    "agents_1201_e": "features/agents-in-chats.md#tags@L132-L133",
    "agents_item_null": "features/agents-in-chats.md#item-types-and-their-fields@L182-L184",
    "agents_session_name": "features/agents-in-chats.md#the-session-item@L383-L384",
    "agents_size_limit": "features/agents-in-chats.md#the-size-limit@L628-L628",
    "kind1200_send": "app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L25-L26",
    "kind9_stream_tags": "app-components/agent-text-stream-quic-v1.md#what-clients-stop-doing@L25-L26",
    "registry_carrier": "foundation/registries.md#upstream-mls-extension-draft-ids@L78-L79",
    "retired_kind": "foundation/registries.md#nostr-event-kinds-used-by-marmot@L204-L205",
    "kind_not_published": "foundation/registries.md#nostr-event-kinds-used-by-marmot@L220-L222",
    "d_tag_exact": "foundation/registries.md#nostr-event-kinds-used-by-marmot@L226-L227",
}

_MEDIA_TOKEN = set(b"!#$%&'*+-.^_`|~")
_HEX_LOWER = set("0123456789abcdef")
_HEX_ALL = set("0123456789abcdefABCDEF")
_ASCII_WS = b"\t\n\x0c\r "


def _ob_bytes(hexstr):
    if not isinstance(hexstr, str) or len(hexstr) % 2 != 0:
        return None
    try:
        return bytes.fromhex(hexstr)
    except ValueError:
        return None


def _ob_lower_hex(s, even=True, min_len=0, max_len=None):
    if not isinstance(s, str):
        return False
    if even and len(s) % 2 != 0:
        return False
    if len(s) < min_len:
        return False
    if max_len is not None and len(s) > max_len:
        return False
    return all(c in _HEX_LOWER for c in s)


def _ob_qvarint(b):
    if not b:
        return None
    first = b[0]
    hb = first >> 6
    size = 1 << hb
    if len(b) != size:
        return None
    val = first & 0x3f
    for x in b[1:]:
        val = (val << 8) | x
    if val > (1 << 62) - 1:
        return None
    min_size = 1 if val < 64 else 2 if val < 16384 else 4 if val < 1073741824 else 8
    return val, size, size == min_size


def _ob_canon_media(raw):
    i = raw.find(b";")
    if i != -1:
        raw = raw[:i]
    raw = raw.strip(_ASCII_WS)
    raw = bytes((c + 32) if 65 <= c <= 90 else c for c in raw)
    if raw.count(b"/") != 1:
        return None
    t, sub = raw.split(b"/")
    if not t or not sub:
        return None
    if len(t) > 64 or len(sub) > 64 or len(t) + 1 + len(sub) > 128:
        return None
    for c in t + sub:
        if not ((48 <= c <= 57) or (97 <= c <= 122) or c in _MEDIA_TOKEN):
            return None
    if raw == b"image/jpg":
        raw = b"image/jpeg"
    return raw


def _ob_qvarint_prefix(b):
    if not b:
        return None
    first = b[0]
    size = 1 << (first >> 6)
    if len(b) < size:
        return None
    val = first & 0x3f
    for x in b[1:size]:
        val = (val << 8) | x
    if val > (1 << 62) - 1:
        return None
    min_size = 1 if val < 64 else 2 if val < 16384 else 4 if val < 1073741824 else 8
    return val, size, size == min_size


def _ob_list_valid(b):
    if not b:
        return False
    d = _ob_qvarint_prefix(b)
    if d is None:
        return False
    ln, size, shortest = d
    if not shortest:
        return False
    body = b[size:]
    return ln == len(body) and len(body) % 2 == 0


def _ob_url_parts(url):
    if not isinstance(url, str):
        return None
    try:
        u = urlsplit(url)
    except ValueError:
        return None
    return u


def _ob_relay_url_valid(url):
    if not isinstance(url, str):
        return False
    try:
        b = url.encode("utf-8")
    except Exception:
        return False
    if len(b) == 0 or len(b) > 512:
        return False
    if "#" in url:
        return False
    u = _ob_url_parts(url)
    if u is None or not u.scheme or not u.netloc:
        return False
    if u.scheme.lower() not in ("wss", "ws"):
        return False
    if not u.hostname:
        return False
    if u.username is not None or u.password is not None:
        return False
    if "@" in u.netloc:
        return False
    if u.fragment:
        return False
    return True


def _ob_endpoint_url_valid(url, serializer_output=None):
    if not isinstance(url, str):
        return False
    try:
        b = url.encode("utf-8")
    except Exception:
        return False
    if len(b) < 1 or len(b) > 2048:
        return False
    u = _ob_url_parts(url)
    if u is None or u.scheme.lower() not in ("http", "https"):
        return False
    if not u.netloc or not u.hostname:
        return False
    if "@" in u.netloc or u.username is not None or u.password is not None:
        return False
    if "?" in url or "#" in url or u.query or u.fragment:
        return False
    if serializer_output is not None and url != serializer_output:
        return False
    return True


def _ob_avatar_url_valid(url, serializer_output=None):
    if not isinstance(url, str):
        return False
    try:
        b = url.encode("utf-8")
    except Exception:
        return False
    if len(b) > 2048:
        return False
    u = _ob_url_parts(url)
    if u is None or u.scheme.lower() != "https":
        return False
    if not u.netloc or not u.hostname:
        return False
    if "@" in u.netloc or u.username is not None or u.password is not None:
        return False
    if "#" in url or u.fragment:
        return False
    if serializer_output is not None and url != serializer_output:
        return False
    return True


def _ob_decimal_uint(s):
    if not isinstance(s, str) or not s:
        return None
    if not all(c in "0123456789" for c in s):
        return None
    if len(s) > 1 and s[0] == "0":
        return None
    return int(s)


def _ob_ratchet_tag_valid(values):
    # values exclude the tag name
    if len(values) < 5 or len(values) > 8:
        return False
    if values[0] != "1":
        return False
    if not _ob_lower_hex(values[1], even=True, min_len=64, max_len=64):
        return False
    size = _ob_decimal_uint(values[2])
    if size is None or not (64 <= size < (1 << 32)):
        return False
    avail = _ob_decimal_uint(values[3])
    if avail is None or avail >= (1 << 64):
        return False
    seen = set()
    locs = values[4:]
    if not (1 <= len(locs) <= 4):
        return False
    for loc in locs:
        if not isinstance(loc, str) or loc.count(" ") != 1:
            return False
        kind, val = loc.split(" ")
        if not (1 <= len(kind) <= 64) or not all(c in "abcdefghijklmnopqrstuvwxyz0123456789-" for c in kind):
            return False
        vb = val.encode("utf-8") if isinstance(val, str) else b""
        if not (1 <= len(vb) <= 2176):
            return False
        pair = (kind, val)
        if pair in seen:
            return False
        seen.add(pair)
    return True


def _ob_nostr_kind_rules(kind, tags, role="sender"):
    if not isinstance(tags, list):
        return "reject"
    for t in tags:
        if not isinstance(t, list) or not t or not all(isinstance(x, str) for x in t):
            return "reject"
    by_name = {}
    for t in tags:
        by_name.setdefault(t[0], []).append(t)
    if kind == 445:
        if set(by_name) - {"h", "expiration"}:
            return "reject"
        hs = by_name.get("h", [])
        if len(hs) != 1 or len(hs[0]) != 2 or not _ob_lower_hex(hs[0][1], even=True, min_len=2):
            return "reject"
        for e in by_name.get("expiration", []):
            if len(e) != 2 or _ob_decimal_uint(e[1]) is None:
                return "reject"
        if len(by_name.get("expiration", [])) > 1:
            return "reject"
        return "accept"
    if kind == 442:
        return "accept" if not tags else "reject"
    if kind == 444:
        es = by_name.get("e", [])
        is_ = by_name.get("i", [])
        if set(by_name) - {"e", "i", "relays", "ratchet_tree"}:
            return "reject"
        if len(es) > 1 or len(is_) > 1 or (len(es) + len(is_)) != 1:
            return "reject"
        if len(es) == 1:
            if len(es[0]) != 2 or not _ob_lower_hex(es[0][1], even=True, min_len=64, max_len=64):
                return "reject"
        if len(is_) == 1:
            if len(is_[0]) != 2 or not _ob_lower_hex(is_[0][1], even=True, min_len=64):
                return "reject"
        rs = by_name.get("relays", [])
        if len(rs) != 1 or len(rs[0]) < 2:
            return "reject"
        vals = rs[0][1:]
        if len(set(vals)) != len(vals):
            return "reject"
        if not all(_ob_relay_url_valid(v) for v in vals):
            return "reject"
        rts = by_name.get("ratchet_tree", [])
        if len(rts) > 1:
            return "reject"
        if len(rts) == 1 and not _ob_ratchet_tag_valid(rts[0][1:]):
            return "reject"
        return "accept"
    if kind == 30443:
        allowed = {"d", "mls_protocol_version", "i", "mls_ciphersuite", "mls_extensions",
                   "mls_proposals", "app_components", "client"}
        if set(by_name) - allowed:
            return "reject"
        for name in ("d", "mls_protocol_version", "i"):
            ts = by_name.get(name, [])
            if len(ts) != 1 or len(ts[0]) != 2:
                return "reject"
        if not _ob_lower_hex(by_name["d"][0][1], even=True, min_len=64, max_len=64):
            return "reject"
        if by_name["mls_protocol_version"][0][1] != "1.0":
            return "reject"
        if not _ob_lower_hex(by_name["i"][0][1], even=True, min_len=64):
            return "reject"
        for name in ("mls_ciphersuite", "mls_extensions", "mls_proposals", "app_components"):
            ts = by_name.get(name, [])
            if len(ts) != 1 or len(ts[0]) < 2:
                return "reject"
            vals = ts[0][1:]
            if len(set(vals)) != len(vals):
                return "reject"
            for v in vals:
                if not (isinstance(v, str) and len(v) == 6 and v.startswith("0x") and _ob_lower_hex(v[2:], even=False, min_len=4, max_len=4)):
                    return "reject"
        clients = by_name.get("client", [])
        if role == "sender":
            if len(clients) > 1:
                return "reject"
            if clients:
                if len(clients[0]) != 2:
                    return "reject"
                try:
                    cb = clients[0][1].encode("utf-8")
                except Exception:
                    return "reject"
                if not (1 <= len(cb) <= 64):
                    return "reject"
        else:
            if len(clients) > 1:
                return "ignore_client"
            if clients:
                if len(clients[0]) < 2:
                    return "ignore_client"
                try:
                    cb = clients[0][1].encode("utf-8")
                except Exception:
                    return "ignore_client"
                if not (1 <= len(cb) <= 64):
                    return "ignore_client"
                if len(clients[0]) > 2:
                    return "accept_extra_ignored"
        return "accept"
    if kind == 1059:
        if set(by_name) - {"p"}:
            return "reject"
        ps = by_name.get("p", [])
        if len(ps) != 1 or len(ps[0]) != 2 or not _ob_lower_hex(ps[0][1], even=True, min_len=64, max_len=64):
            return "reject"
        return "accept"
    if kind == 9:
        if set(by_name) & {"stream", "stream-start", "stream-hash", "stream-chunks"}:
            return "reject"
        return "accept"
    if kind == 1201:
        es = by_name.get("e", [])
        Es = by_name.get("E", [])
        if es and not Es:
            return "reject" if role == "sender" else "ignore_e"
        return "accept"
    return "accept"


def _ob_component_dictionary(inp):
    loc = inp.get("location")
    cid = str(inp.get("component_id", "")).lower()
    data = _ob_bytes(inp.get("data_hex", ""))
    if data is None:
        return "reject"
    originator = bool(inp.get("originator", False))
    if cid == "app_ephemeral":
        return "reject"
    if cid in ("0x0000", "0x0003", "0x0005", "0x800a"):
        if originator:
            return "reject"
        return "accept"
    if cid == "0x0002":
        if loc == "group_context":
            return "reject"
        if originator and loc == "leaf" and not _ob_list_valid(data):
            return "reject"
        if loc == "leaf" and not _ob_list_valid(data):
            if inp.get("infers_support"):
                return "reject"
            return "accept"
        return "accept"
    if cid == "0x0001":
        if inp.get("removed"):
            return "reject"
        if not _ob_list_valid(data):
            return "reject"
        return "accept"
    if cid == "0x0004":
        if loc == "keypackage":
            return "last_resort" if len(data) == 0 else "reject"
        if loc == "leaf":
            return "not_last_resort"
        return "accept"
    if cid == "0x8001":
        if loc == "group_context" and len(data) == 0:
            return "reject"
        return "accept"
    if cid == "0x800e":
        if loc == "group_context" and inp.get("device_group") and inp.get("update") and data == bytes.fromhex("00ff80"):
            return "reject"
        return "accept"
    if cid == "0x800d":
        if inp.get("activation") and (inp.get("stray_group_context") or inp.get("stray_leaf")):
            return "reject"
        return "accept"
    return "accept"


def _ob_nip01_id(inp):
    pubkey = inp.get("pubkey")
    created_at = inp.get("created_at")
    kind = inp.get("kind")
    tags = inp.get("tags")
    content = inp.get("content")

    def esc(s):
        out = []
        for ch in s:
            if ch == '"':
                out.append('\\"')
            elif ch == "\\":
                out.append("\\\\")
            elif ch == "\n":
                out.append("\\n")
            elif ch == "\r":
                out.append("\\r")
            elif ch == "\t":
                out.append("\\t")
            elif ch == "\b":
                out.append("\\b")
            elif ch == "\f":
                out.append("\\f")
            else:
                out.append(ch)
        return '"' + "".join(out) + '"'

    def js(v):
        if isinstance(v, str):
            return esc(v)
        if isinstance(v, bool):
            return "true" if v else "false"
        if isinstance(v, int):
            return str(v)
        if isinstance(v, list):
            return "[" + ",".join(js(x) for x in v) + "]"
        return "null"

    preimage = "[" + ",".join([js(0), js(pubkey), js(created_at), js(kind), js(tags), js(content)]) + "]"
    expected = hashlib.sha256(preimage.encode("utf-8")).hexdigest()
    return "accept" if inp.get("id") == expected else "reject"


def obligation_case_result(rule, inp):
    inp = inp or {}
    if rule == "quic_varint":
        b = _ob_bytes(inp.get("bytes_hex", ""))
        d = _ob_qvarint(b) if b is not None else None
        return "accept" if (d is not None and d[2]) else "reject"
    if rule == "decode_bounds":
        n = int(inp.get("decoded_len", -1))
        return "accept" if int(inp.get("min", 0)) <= n <= int(inp.get("max", 0)) else "reject"
    if rule == "consume_exact":
        return "accept" if int(inp.get("total", -1)) == int(inp.get("consumed", -2)) else "reject"
    if rule == "vector_items":
        n = int(inp.get("body_len", -1)); s = int(inp.get("item_size", 0))
        return "accept" if s > 0 and n >= 0 and n % s == 0 else "reject"
    if rule == "preimage_boundary":
        for f in inp.get("fields") or []:
            if f.get("variable") and not (f.get("prefixed") or f.get("owning_separator")):
                return "reject"
        return "accept"
    if rule == "wire_version":
        loc = inp.get("location"); is_text = bool(inp.get("is_text"))
        if loc == "wire":
            return "reject" if is_text else "accept"
        if loc == "derivation_context":
            return "accept"
        return "reject"
    if rule == "unknown_bytes":
        bad = any(bool(inp.get(k)) for k in ("parsed", "normalized", "partially_copied", "reencoded"))
        return "accept" if bool(inp.get("byte_for_byte")) and not bad else "reject"
    if rule == "text_compare":
        return "accept" if bool(inp.get("exact_equal")) and not bool(inp.get("compares_normalized")) else "reject"
    if rule == "text_field":
        b = _ob_bytes(inp.get("hex", ""))
        if b is None:
            return "reject"
        try:
            s = b.decode("utf-8")
        except UnicodeDecodeError:
            return "reject"
        if not (int(inp.get("min", 0)) <= len(b) <= int(inp.get("max", len(b)))):
            return "reject"
        if inp.get("forbid_nul") and b"\x00" in b:
            return "reject"
        cs = inp.get("ascii_charset")
        if cs == "lower_hex" and not all(c in _HEX_LOWER for c in s):
            return "reject"
        if cs == "lower_slug" and not all(c in "abcdefghijklmnopqrstuvwxyz0123456789-" for c in s):
            return "reject"
        if cs == "lower_dns" and not all(c in "abcdefghijklmnopqrstuvwxyz0123456789.-" for c in s):
            return "reject"
        if cs == "media_token" and not all(c.encode("ascii", "ignore") and (c.isalnum() or c in "!#$%&'*+-.^_`|~") for c in s):
            return "reject"
        return "accept"
    if rule == "hex_field":
        v = inp.get("value")
        if not isinstance(v, str):
            return "reject"
        if not all(c in _HEX_ALL for c in v):
            return "reject"
        if inp.get("lowercase") and not all(c in _HEX_LOWER for c in v):
            return "reject"
        if inp.get("even") and len(v) % 2 != 0:
            return "reject"
        if inp.get("exact_len") is not None and len(v) != int(inp["exact_len"]):
            return "reject"
        if inp.get("min_len") is not None and len(v) < int(inp["min_len"]):
            return "reject"
        if inp.get("max_len") is not None and len(v) > int(inp["max_len"]):
            return "reject"
        return "accept"
    if rule == "media_type":
        raw = _ob_bytes(inp.get("raw_hex", ""))
        if raw is None:
            return "reject"
        canon = _ob_canon_media(raw)
        if canon is None:
            return "reject"
        if "stored_hex" in inp and inp["stored_hex"] is not None:
            stored = _ob_bytes(inp["stored_hex"])
            return "accept" if stored == canon else "reject"
        if "expect_canonical_hex" in inp and inp["expect_canonical_hex"] is not None:
            exp = _ob_bytes(inp["expect_canonical_hex"])
            return "accept" if exp == canon else "reject"
        return "accept"
    if rule == "canonical_bytes":
        a = _ob_bytes(inp.get("raw_hex", "")); b = _ob_bytes(inp.get("reencoded_hex", ""))
        return "accept" if a is not None and a == b else "reject"
    if rule == "json_number":
        lit = inp.get("literal")
        if not isinstance(lit, str) or not re.fullmatch(r"0|[1-9][0-9]*", lit):
            return "reject"
        v = int(lit)
        if inp.get("min") is not None and v < int(inp["min"]):
            return "reject"
        if inp.get("max") is not None and v > int(inp["max"]):
            return "reject"
        return "accept"
    if rule == "json_exact_sum":
        mode = inp.get("mode", "checked")
        a = inp.get("created_at"); s = inp.get("secs")
        if not isinstance(a, int) or isinstance(a, bool) or not isinstance(s, int) or isinstance(s, bool):
            return "reject"
        if a < 0 or s < 0:
            return "reject"
        if mode != "checked":
            return "reject"
        total = a + s
        if total > (1 << 64) - 1:
            return "omit"
        return "include"
    if rule == "json_duplicate":
        raw = inp.get("raw_json")
        if not isinstance(raw, str):
            return "reject"
        dup = [False]

        def hook(pairs):
            seen = set()
            for k, _v in pairs:
                if k in seen:
                    dup[0] = True
                seen.add(k)
            return dict(pairs)
        try:
            json.loads(raw, object_pairs_hook=hook)
        except Exception:
            return "reject"
        return "reject" if dup[0] else "accept"
    if rule == "json_null":
        role = inp.get("role"); null_present = bool(inp.get("null_present"))
        if role == "sender":
            return "reject" if null_present else "accept"
        if role == "reader_single":
            return "treat_as_absent" if null_present else "accept"
        if role == "reader_list":
            return "reject" if null_present else "accept"
        return "reject"
    if rule == "component_dictionary":
        return _ob_component_dictionary(inp)
    if rule == "component_duplicate_ids":
        ids = inp.get("ids") or []
        return "accept" if len(set(ids)) == len(ids) else "reject"
    if rule == "component_required_ids":
        req = inp.get("required_ids") or []
        sup = set(inp.get("supported_requirements") or [])
        forbidden = {"0x0000", "0x0003", "0x0005", "0x800a", "0x0004", "0x8013", "0x8014"}
        if any(str(x).lower() in forbidden for x in req):
            return "reject"
        return "accept" if all(x in sup for x in req) else "reject"
    if rule == "component_8008":
        return "reject" if bool(inp.get("reinterpret_as_v2")) else "accept"
    if rule == "component_format_constant":
        if bool(inp.get("treat_format_constant_as_major")) or bool(inp.get("replace_component_id_rule")):
            return "reject"
        return "accept"
    if rule == "nostr_tags":
        return _ob_nostr_kind_rules(int(inp.get("kind", 0)), inp.get("tags") or [], inp.get("role", "sender"))
    if rule == "nostr_encoding_tag":
        role = inp.get("role"); has = bool(inp.get("has_encoding_tag"))
        if role == "sender":
            return "reject" if has else "accept"
        return "ignore_tag" if has else "accept"
    if rule == "nostr_content":
        kind = int(inp.get("kind", 445))
        c = inp.get("content_b64")
        if not isinstance(c, str):
            return "reject"
        try:
            raw = base64.b64decode(c.encode("ascii"), validate=True)
        except Exception:
            return "reject"
        if kind == 445:
            return "accept" if len(raw) >= 28 else "reject"
        if kind == 444:
            if len(raw) == 0:
                return "reject"
            return "accept" if inp.get("is_mls_welcome_wire", True) else "reject"
        if kind == 442:
            if len(raw) < 1175:
                return "reject"
            return "accept" if raw[0] == 1 and raw[1:3] == b"\x64\x7a" and len(raw) >= 1175 else "reject"
        return "reject"
    if rule == "nostr_expiration":
        carries_commit = bool(inp.get("carries_commit")); has = bool(inp.get("has_expiration"))
        if carries_commit:
            return "reject" if has else "accept"
        if has:
            return "accept" if bool(inp.get("expiry_exact")) else "reject"
        if bool(inp.get("retention_enabled")) and bool(inp.get("expiry_representable", True)):
            return "recommended"
        return "accept"
    if rule == "nostr_pq_welcome":
        b = _ob_bytes(inp.get("bytes_hex", ""))
        if b is None:
            return "reject"
        if len(b) < 3 + 1120 + 52:
            return "reject"
        if b[0] != 0x01:
            return "reject"
        if b[1:3] != b"\x64\x7a":
            return "reject"
        return "accept"
    if rule == "nostr_mpw_payload":
        ml = int(inp.get("mls_welcome_len", 0)); hrt = int(inp.get("has_ratchet_tree", -1))
        if not (1 <= ml <= 4294967295):
            return "reject"
        if hrt not in (0, 1):
            return "reject"
        if not bool(inp.get("single_entry", True)):
            return "reject"
        return "accept"
    if rule == "nostr_ratchet_ref":
        vals = [str(inp.get("version")), inp.get("blob_sha256_hex"), str(inp.get("blob_size")),
                str(inp.get("available_until"))]
        locs = []
        for loc in inp.get("locators") or []:
            # unsupported locator kind or non-fallback blossom-v1 URL is skipped, not wire malformed
            if not bool(loc.get("supported", True)):
                continue
            val = loc.get("value", "")
            if loc.get("kind") == "blossom-v1" and loc.get("fallback_form") is False:
                continue
            locs.append(str(loc.get("kind", "")) + " " + str(val))
        if len(locs) < 1:
            # wire must carry 1..4 locators even if all are skipped at fetch time
            raw_n = len(inp.get("locators") or [])
            if raw_n == 0:
                return "reject"
            locs = [str((inp.get("locators") or [{}])[0].get("kind", "")) + " " + str((inp.get("locators") or [{}])[0].get("value", ""))]
        return "accept" if _ob_ratchet_tag_valid(vals + locs) else "reject"
    if rule == "nostr_created_at":
        kind = int(inp.get("kind", 0))
        if kind not in (13, 442, 1059):
            return "reject"
        if not bool(inp.get("randomized")):
            return "reject"
        if kind == 442 and bool(inp.get("exact_send_time")):
            return "reject"
        return "accept"
    if rule == "nostr_ref_tag":
        i_hex = inp.get("i_hex"); ref_hex = inp.get("ref_hex"); suite = inp.get("suite")
        nh = {"0x0001": 32, "0x0020": 48}.get(suite)
        if nh is None:
            return "reject"
        if not _ob_lower_hex(i_hex, even=True, min_len=nh * 2, max_len=nh * 2):
            return "reject"
        if not _ob_lower_hex(ref_hex, even=True, min_len=nh * 2, max_len=nh * 2):
            return "reject"
        return "accept" if i_hex == ref_hex else "reject"
    if rule == "nostr_app_components":
        vals = [str(x) for x in (inp.get("app_components") or [])]
        if "0x8009" not in vals:
            return "reject"
        if bool(inp.get("v3_capable")) and "0x8011" not in vals:
            return "reject"
        return "accept"
    if rule == "nostr_r_marker":
        marker = inp.get("marker", "")
        included = marker in ("write", "")
        return "included" if included else "excluded"
    if rule == "nostr_device_metadata":
        return "reject" if bool(inp.get("extra_device_tag_or_content")) else "accept"
    if rule == "nostr_validation":
        if "claims" in inp:
            return "accept" if bool(inp.get("decodes")) else "reject"
        if "supported" in inp:
            return "accept" if bool(inp.get("supported")) else "ignore_or_malformed"
        return "reject"
    if rule == "nostr_wire_size":
        if bool(inp.get("carries_0x8014")):
            if not (bool(inp.get("measures_complete_1059")) and bool(inp.get("includes_padding"))):
                return "reject"
        return "accept"
    if rule == "nostr_relay_hint":
        return "superseded" if bool(inp.get("groupinfo_0x8004_present")) else "hint"
    if rule == "nostr_metadata_leak":
        return "reject" if bool(inp.get("extra_metadata")) else "accept"
    if rule == "nostr_pairing_rumor":
        if bool(inp.get("has_sig")):
            return "reject"
        if not (bool(inp.get("signer_own")) and bool(inp.get("pubkey_own"))):
            return "drop"
        return "accept"
    if rule == "nostr_welcome_rumor":
        if bool(inp.get("has_sig")):
            return "reject"
        if int(inp.get("kind", 0)) == 442 and not bool(inp.get("tags_empty", True)):
            return "reject"
        if int(inp.get("kind", 0)) not in (442, 444):
            return "reject"
        return "accept"
    if rule == "relay_url":
        return "accept" if _ob_relay_url_valid(inp.get("url")) else "reject"
    if rule == "relay_url_style":
        u = _ob_url_parts(inp.get("url"))
        if u is None or not _ob_relay_url_valid(inp.get("url")):
            return "reject"
        canonical = (u.scheme == "wss" and u.netloc == u.netloc.lower()
                     and not (u.port in (443, 80))
                     and "//" not in u.path and "/./" not in u.path and "/../" not in u.path)
        return "canonical" if canonical else "noncanonical"
    if rule == "avatar_url":
        url = inp.get("url"); out = inp.get("serializer_output")
        return "accept" if _ob_avatar_url_valid(url, out) else "reject"
    if rule == "endpoint_url":
        url = inp.get("url"); out = inp.get("serializer_output")
        return "accept" if _ob_endpoint_url_valid(url, out) else "reject"
    if rule == "endpoint_order":
        return "accept" if list(inp.get("before") or []) == list(inp.get("after") or []) else "reject"
    if rule == "media_reference":
        ver = inp.get("version"); ctx = inp.get("context")
        if ctx == "new":
            return "accept" if ver == "v2" else "reject"
        if ctx == "receiver":
            if ver == "v2":
                return "accept"
            if ver == "v1":
                return "accept" if bool(inp.get("supports_v1")) else "reject"
            return "reject"
        return "reject"
    if rule == "blurhash":
        return "reject" if bool(inp.get("has_blurhash")) else "accept"
    if rule == "blossom_media_type":
        raw = _ob_bytes(inp.get("hex", ""))
        if raw is None or not (1 <= len(raw) <= 128):
            return "reject"
        canon = _ob_canon_media(raw)
        return "accept" if canon is not None and canon == raw else "reject"
    if rule == "preserve_exact":
        a = _ob_bytes(inp.get("left_hex", "")); b = _ob_bytes(inp.get("right_hex", ""))
        if a is None or b is None or a != b:
            return "reject"
        if bool(inp.get("normalized")) or bool(inp.get("case_folded")):
            return "reject"
        return "accept"
    if rule == "list_order":
        return "accept" if list(inp.get("before") or []) == list(inp.get("after") or []) else "reject"
    if rule == "no_repair":
        return "accept" if inp.get("action") == "reject" else "reject"
    if rule == "media_format":
        return "accept" if inp.get("media_format") == "encrypted-media-v2" and inp.get("component_id", "0x800b") == "0x800b" else "reject"
    if rule == "mls_suite_support":
        s = inp.get("suite")
        if s == "0x0001":
            return "required"
        if s == "0x0020":
            return "recommended"
        return "unregistered"
    if rule == "mls_ciphersuite_table":
        s = inp.get("suite")
        if s == "0x0001":
            return "0x0807:32:SHA-256"
        if s == "0x0020":
            return "0x0904:48:SHA-384"
        return "unregistered"
    if rule == "mls_ref_length":
        s = inp.get("suite"); n = int(inp.get("ref_len", -1))
        nh = {"0x0001": 32, "0x0020": 48}.get(s)
        return "accept" if nh == n else "reject"
    if rule == "mls_capabilities":
        mode = inp.get("mode")
        if mode == "producer":
            return "accept" if bool(inp.get("all_supported_listed")) else "reject"
        if mode == "receiver":
            if not bool(inp.get("active_suite_present")):
                return "reject"
            return "accept"
        return "reject"
    if rule == "mls_handshake_confidential":
        return "accept" if bool(inp.get("keeps_confidential")) and bool(inp.get("defines_mechanism")) else "reject"
    if rule == "mls_exporter_separation":
        return "reject" if bool(inp.get("reuses_label_context")) else "accept"
    if rule == "delivery_address":
        return "accept" if inp.get("source") == "random" else "reject"
    if rule == "group_id_private":
        return "reject" if bool(inp.get("published_via_transport")) else "accept"
    if rule == "slot_source":
        return "accept" if inp.get("source") == "random_32_bytes" else "reject"
    if rule == "secondary_slot_capability":
        cs = inp.get("cs", "0x0001")
        if cs == "0x0001":
            return "reject"
        return "accept" if bool(inp.get("advertised_in_primary_capabilities")) else "reject"
    if rule == "lifetime":
        secs = int(inp.get("seconds", 0))
        return "accept" if 0 < secs <= 2595600 else "should_shorten"
    if rule == "policy_version":
        return "reject" if bool(inp.get("inferred_from_software_version")) else "accept"
    if rule == "proof_created_at":
        t = inp.get("created_at")
        return "accept" if isinstance(t, int) and not isinstance(t, bool) and 1 <= t <= 9007199254740991 else "reject"
    if rule == "authority_kinds":
        if inp.get("class_a") == inp.get("class_b"):
            return "accept"
        return "accept" if inp.get("kind_a") != inp.get("kind_b") else "reject"
    if rule == "signed_field_match":
        return "accept" if bool(inp.get("matches")) else "reject"
    if rule == "newer_proof_fallback":
        return "reject" if bool(inp.get("reinterprets_old_bytes")) else "accept"
    if rule == "proof_published":
        return "reject" if bool(inp.get("published")) else "accept"
    if rule == "identity_key_length":
        suite = inp.get("suite"); n = int(inp.get("hex_len", -1))
        required = {"0x0001": 64, "0x0020": 2624}.get(suite)
        if required is None or bool(inp.get("hardcoded_32_bytes")):
            return "reject"
        return "accept" if n == required else "reject"
    if rule == "identity_scheme_valid":
        suite = inp.get("suite"); scheme = inp.get("scheme")
        expected = {"0x0001": "0x0807", "0x0020": "0x0904"}.get(suite)
        return "accept" if expected is not None and scheme == expected else "reject"
    if rule == "identity_proof_tags":
        tags = inp.get("tags") or []
        if not isinstance(tags, list):
            return "reject"
        vals = {t[0]: t[1:] for t in tags if isinstance(t, list) and len(t) >= 2}
        expected_names = ["d", "component", "ciphersuite", "signature_scheme", "mls_signature_key"]
        if [t[0] for t in tags if isinstance(t, list)] != expected_names:
            return "reject"
        for t in tags:
            if not isinstance(t, list) or len(t) != 2:
                return "reject"
        if vals["d"] != ["marmot.account-identity-proof.v2"] or vals["component"] != ["0x8009"]:
            return "reject"
        cs = vals["ciphersuite"][0]
        ss = vals["signature_scheme"][0]
        key = vals["mls_signature_key"][0]
        if not (isinstance(cs, str) and len(cs) == 6 and cs.startswith("0x") and _ob_lower_hex(cs[2:], even=False, min_len=4, max_len=4)):
            return "reject"
        if not (isinstance(ss, str) and len(ss) == 6 and ss.startswith("0x") and _ob_lower_hex(ss[2:], even=False, min_len=4, max_len=4)):
            return "reject"
        expected_schemes = {"0x0001": "0x0807", "0x0020": "0x0904"}
        if ss != expected_schemes.get(cs):
            return "reject"
        req_len = {"0x0001": 64, "0x0020": 2624}.get(cs)
        if not _ob_lower_hex(key, even=True, min_len=req_len, max_len=req_len):
            return "reject"
        return "accept"
    if rule == "identity_published":
        return "reject" if bool(inp.get("published")) else "accept"
    if rule == "app_payload_decoders":
        if bool(inp.get("has_sig")) or bool(inp.get("unknown_member")) or bool(inp.get("duplicate_keys")) or not bool(inp.get("id_matches", True)):
            return "reject"
        return "accept"
    if rule == "nip01_id":
        return _ob_nip01_id(inp)
    if rule == "payload_sig":
        return "reject" if bool(inp.get("has_sig")) else "accept"
    if rule == "pubkey_auth":
        pk = inp.get("pubkey_hex"); sb = inp.get("sender_hex")
        if not _ob_lower_hex(pk, even=True, min_len=64, max_len=64):
            return "reject"
        if not isinstance(sb, str) or sb.lower() != pk:
            return "reject"
        return "accept" if bool(inp.get("authenticated")) else "reject"
    if rule == "system_tag":
        tags = inp.get("tags") or []
        has = any(isinstance(t, list) and len(t) >= 2 and t[0] == "system" for t in tags)
        return "present" if has else "missing"
    if rule == "kind9_phase":
        tags = inp.get("tags") or []
        counts = {}
        for t in tags:
            if isinstance(t, list) and len(t) >= 2:
                counts.setdefault(t[0], []).append(t[1])
        phase_vals = counts.get("phase", [])
        turn_count = len(counts.get("turn", []))
        commentary = turn_count <= 1 and len(phase_vals) == 1 and phase_vals[0] == "commentary"
        return "commentary" if commentary else "ordinary"
    if rule == "agents_account_key":
        v = inp.get("key")
        if bool(inp.get("compare_case_insensitive")):
            return "reject"
        return "accept" if _ob_lower_hex(v, even=True, min_len=64, max_len=64) else "reject"
    if rule == "agents_setting":
        if bool(inp.get("present")):
            return "presented"
        return "absent"
    if rule == "agents_counter":
        lit = inp.get("literal")
        if not isinstance(lit, str) or not re.fullmatch(r"[1-9][0-9]*", lit):
            return "reject"
        return "accept" if int(lit) <= 9223372036854775807 else "reject"
    if rule == "agents_1201_e":
        tags = inp.get("tags") or []
        names = [t[0] for t in tags if isinstance(t, list) and t]
        if "e" in names and "E" not in names:
            return "reject"
        return "accept"
    if rule == "agents_item_null":
        return obligation_case_result("json_null", inp)
    if rule == "agents_session_name":
        return "nameable" if inp.get("request") in ("set", "own", "new_session") else "reject"
    if rule == "agents_size_limit":
        n = int(inp.get("size_bytes", 0)); role = inp.get("role", "sender")
        if role == "receiver":
            return "accept"
        return "accept" if n <= 65536 else "reject"
    if rule == "kind1200_send":
        return "reject" if bool(inp.get("sends_kind1200_or_preview")) else "accept"
    if rule == "kind9_stream_tags":
        tags = inp.get("tags") or []
        names = {t[0] for t in tags if isinstance(t, list) and t}
        return "reject" if names & {"stream", "stream-start", "stream-hash", "stream-chunks"} else "accept"
    if rule == "registry_carrier":
        return "reject" if bool(inp.get("treated_interchangeable")) else "accept"
    if rule == "retired_kind":
        action = inp.get("action")
        if action == "send":
            return "reject"
        if action == "display":
            return "suppress"
        return "accept"
    if rule == "kind_not_published":
        if bool(inp.get("publishes")):
            return "reject"
        if int(inp.get("produces_new_push_owner_proof_kind450", 0)):
            return "reject"
        return "accept"
    if rule == "d_tag_exact":
        if bool(inp.get("derived_from_component_name")):
            return "reject"
        return "accept" if inp.get("tag_value") == inp.get("expected_value") else "reject"
    if rule == "lifecycle_state":
        return "accept" if inp.get("hex") in ("00", "01") else "reject"
    if rule == "nip44_extended":
        n = int(inp.get("plaintext_len", 0))
        mode = inp.get("mode", "full")
        if n >= 65536:
            return "accept" if mode == "full" else "reject"
        return "accept" if mode in ("full", "short") else "reject"
    return "unknown_rule"
