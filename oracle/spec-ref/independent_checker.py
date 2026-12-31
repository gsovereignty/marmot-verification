#!/usr/bin/env python3
"""Table-driven cross-check of branch selection and dispositions.

This module is a second, separately written statement of the upstream rules. It
does not import reference.py and shares no code with it: it derives plain facts
from the scenario, then evaluates two tables whose rows each cite the upstream
clause (spec-source/) they state:

* SELECTION_CRITERIA  - protocol-core/convergence.md L334-L339, in order.
* DISPOSITION_TABLE   - protocol-core/convergence.md L383-L402 and
                        foundation/errors.md L32-L86, first matching row wins.

`cross_check(scenario, result)` returns a list of errors; an empty list means
the result agrees with the tables. All numeric comparisons are numeric (a
digest of 10 is greater than a digest of 9). Standard library only.

It is the same author's second reading of the same clauses, so agreement is a
consistency check on the oracle, not independent confirmation of upstream.
"""
from __future__ import annotations

POLICY_DEFAULTS = {
    "max_rewind_commits": 5,
    "app_payload_past_epoch_limit": 5,
    "witness_quorum_senders_per_epoch": 2,
    "witness_quorum_epochs": 1,
    "max_witness_override_depth": 1,
}
DISPOSITIONS = ("accepted", "deferred", "stale", "invalidated")  # errors.md L39-L44
PAYLOAD_VARIANTS = ("semantic_lax", "byte_strict")               # AMB-PAYLOAD-01

# Retained canonical suffix candidate (convergence.md L165-L168). Synthetic id.
CANONICAL_ID = "canonical"
# Canonical tip metadata fixtures when the canonical block omits them.
DEFAULT_CANONICAL_TIP = {"tip_priority": "privileged", "tip_committer": "a0", "tip_digest": 0}

# (fact name, +1 = higher wins / -1 = lower wins, upstream line)
SELECTION_CRITERIA = (
    ("effective_commit_depth", +1, "convergence.md L334"),
    ("witness_quorum_met", +1, "convergence.md L335"),
    ("app_witness_score", +1, "convergence.md L336"),
    ("tip_priority_rank", -1, "convergence.md L337"),
    ("tip_committer", -1, "convergence.md L338"),
    ("tip_digest_number", -1, "convergence.md L339"),
)


def _as_number(value):
    if isinstance(value, bool):
        raise ValueError("boolean is not a digest")
    if isinstance(value, int):
        return value
    text = str(value).strip().lower()
    if text.isdigit() and len(text) != 64:
        return int(text, 10)
    return int(text, 16)


def _last_commit(branch):
    commits = branch.get("commits") or [{}]
    return commits[-1]


def _prio_rank(prio):
    if isinstance(prio, str):
        return 0 if prio.lower() in ("privileged", "admin", "0") else 1
    return 0 if prio in (None, 0) else 1


def branch_facts(scenario, payload_variant="semantic_lax"):
    """One fact row per candidate branch, straight from the upstream definitions.

    The retained canonical suffix is also a candidate (convergence.md
    L165-L168). Its shared fork is the earliest divergence among the eligible
    divergent candidates (convergence.md L236, L255-L258), and its tip is the
    retained canonical tip; canonical tip metadata defaults are scenario
    fixtures where the scenario omits them.
    """
    pol = dict(POLICY_DEFAULTS, **(scenario.get("policy") or {}))
    anchor = int(scenario.get("retained_anchor", 0))
    canonical = scenario.get("canonical") or {}
    base = int(scenario.get("pass_base", canonical.get("tip_epoch", 0)))
    provisional = []
    for b in scenario.get("branches") or []:
        fork = b.get("fork_epoch", b.get("divergence_epoch"))  # L236
        tip = b.get("tip_epoch")
        if fork is None or tip is None:
            provisional.append((b, None, None))
            continue
        fork, tip = int(fork), int(tip)
        provisional.append((b, fork, tip))
    eligible_forks = [fork for (b, fork, tip) in provisional
                      if fork is not None and anchor <= fork <= base
                      and base - fork <= pol["max_rewind_commits"]]
    canonical_tip = int(canonical.get("tip_epoch", base))
    shared_fork = min(eligible_forks) if eligible_forks else canonical_tip

    def make_row(bid, b, fork, tip, eligible, canonical_suffix=False):
        problems = []
        branch_epochs = [e for e in range(fork + 1, tip + 1)]  # L258
        depth = len(branch_epochs)                             # L255: one commit per branch epoch
        if depth < 1 and not canonical_suffix:
            problems.append("tip_epoch does not exceed fork_epoch")
        if depth < 0:
            problems.append("tip_epoch precedes fork_epoch")
        if b.get("commits") is not None and not canonical_suffix and len(b["commits"]) != depth:
            problems.append(f"{len(b['commits'])} commits listed for {depth} branch epochs")
        senders_by_epoch = {e: set() for e in branch_epochs}
        for w in b.get("witnesses") or []:
            e = w.get("branch_epoch")
            if e not in senders_by_epoch:                       # L287-L288: not at or before fork
                continue
            if w.get("valid_payload", True) is not True:        # L284-L287
                continue
            if payload_variant == "byte_strict" and w.get("payload_canonical") is False:
                continue
            if tip - e > pol["app_payload_past_epoch_limit"]:   # L288-L290
                continue
            senders_by_epoch[e].add(str(w.get("sender_account")))  # L292-L297
        need = pol["witness_quorum_senders_per_epoch"]
        score = sum(min(len(s), need) for s in senders_by_epoch.values())          # L299-L312
        quorum_epochs = sum(1 for s in senders_by_epoch.values() if len(s) >= need)
        quorum = quorum_epochs >= pol["witness_quorum_epochs"]                     # L314-L317
        if canonical_suffix:
            prio = b.get("tip_priority", DEFAULT_CANONICAL_TIP["tip_priority"])
            committer = b.get("tip_committer", DEFAULT_CANONICAL_TIP["tip_committer"])
            dig = b.get("tip_digest", DEFAULT_CANONICAL_TIP["tip_digest"])
        else:
            prio = b.get("tip_priority", _last_commit(b).get("priority"))
            committer = b.get("tip_committer") or _last_commit(b).get("author") or ""
            dig = b.get("tip_digest", _last_commit(b).get("digest", 0))
        return {
            "id": bid,
            "problems": problems,
            "fork_epoch": fork,
            "tip_epoch": tip,
            "raw_commit_depth": depth,
            "eligible": bool(eligible),  # L265-L273
            "witness_quorum_met": 1 if quorum else 0,
            "app_witness_score": score,
            "effective_commit_depth": depth + (pol["max_witness_override_depth"] if quorum else 0),  # L319-L325
            "tip_priority_rank": _prio_rank(prio),
            "tip_committer": str(committer),
            "tip_digest_number": _as_number(0 if dig is None else dig),
        }

    rows = []
    # The retained canonical suffix is always a candidate (L165-L168).
    rows.append(make_row(CANONICAL_ID, canonical, shared_fork, canonical_tip, True, canonical_suffix=True))
    for (b, fork, tip) in provisional:
        if fork is None or tip is None:
            rows.append({"id": b.get("id"), "problems": ["fork_epoch or tip_epoch missing"]})
            continue
        eligible = anchor <= fork <= base and base - fork <= pol["max_rewind_commits"]
        rows.append(make_row(b.get("id"), b, fork, tip, eligible))
    return rows, pol, anchor, base


def pick_winner(rows):
    """Filter the eligible set criterion by criterion (L334-L339)."""
    pool = [r for r in rows if not r["problems"] and r["eligible"]]
    for fact, direction, _cite in SELECTION_CRITERIA:
        if len(pool) <= 1:
            break
        best = max(r[fact] for r in pool) if direction > 0 else min(r[fact] for r in pool)
        pool = [r for r in pool if r[fact] == best]
    if not pool:
        return None, []
    return pool[0]["id"], ([r["id"] for r in pool] if len(pool) > 1 else [])


def check_selection(scenario, result):
    errs = []
    variant = (result.get("variant") or {}).get("payload_json", "semantic_lax")
    if variant not in PAYLOAD_VARIANTS:
        return [{"kind": "unregistered_variant", "value": variant}]
    rows, _pol, _anchor, _base = branch_facts(scenario, variant)
    for r in rows:
        for p in r["problems"]:
            errs.append({"kind": "impossible_branch", "branch": r["id"], "detail": p})
    if errs:
        return errs
    winner, tied = pick_winner(rows)
    if tied:
        errs.append({"kind": "selection_not_total", "tied": tied})
    sel = result.get("selection") or {}
    if sel.get("winner") != winner:
        errs.append({"kind": "selection_mismatch", "reported": sel.get("winner"), "expected": winner})
    reported = sel.get("branches") or {}
    field_map = (("fork_epoch", "fork_epoch"), ("raw_depth", "raw_commit_depth"),
                 ("effective_depth", "effective_commit_depth"), ("witness_score", "app_witness_score"))
    for r in rows:
        rep = reported.get(str(r["id"]))
        if rep is None:
            errs.append({"kind": "branch_not_reported", "branch": r["id"]})
            continue
        for rep_key, fact in field_map:
            if int(rep.get(rep_key, -1)) != int(r[fact]):
                errs.append({"kind": "branch_metric_mismatch", "branch": r["id"], "field": rep_key,
                             "reported": rep.get(rep_key), "expected": r[fact]})
        if bool(rep.get("quorum")) != bool(r["witness_quorum_met"]):
            errs.append({"kind": "branch_metric_mismatch", "branch": r["id"], "field": "quorum",
                         "reported": rep.get("quorum"), "expected": bool(r["witness_quorum_met"])})
        if bool(rep.get("eligible")) != bool(r["eligible"]):
            errs.append({"kind": "branch_metric_mismatch", "branch": r["id"], "field": "eligible",
                         "reported": rep.get("eligible"), "expected": r["eligible"]})
    return errs


# ---- dispositions ----

def message_facts(scenario, msg, rows, pol, anchor, base, winner, variant):
    by_id = {r["id"]: r for r in rows}
    kind = msg.get("kind", "app")
    canonical_tip = int((scenario.get("canonical") or {}).get("tip_epoch", scenario.get("pass_base", 0)))
    live_tip = by_id[winner]["tip_epoch"] if winner is not None else canonical_tip

    def later_eligible(bid):  # convergence.md L275-L279
        r = by_id[bid]
        return anchor <= r["fork_epoch"] <= live_tip and live_tip - r["fork_epoch"] <= pol["max_rewind_commits"]

    f = {
        "kind": kind,
        "handshake": kind in ("commit", "proposal"),
        "app": kind not in ("commit", "proposal"),
        "malformed": bool(msg.get("malformed")),
        "unknown_group": msg.get("group_known", True) is False,
        "duplicate": bool(msg.get("duplicate")),
        "own_echo": bool(msg.get("own_echo")),
    }
    if f["handshake"]:
        src = int(msg.get("source_epoch", 0))
        owners = set()
        canonical_commit_ids = {((c.get("id") if isinstance(c, dict) else c))
                                for c in ((scenario.get("canonical") or {}).get("commits") or [])}
        if kind == "commit":
            for b in scenario.get("branches") or []:
                if any((c.get("id") if isinstance(c, dict) else c) == msg.get("id")
                       for c in b.get("commits") or []):
                    owners.add(b.get("id"))
            if msg.get("id") in canonical_commit_ids:
                owners.add(CANONICAL_ID)
            if not owners and msg.get("branch_id") is not None:
                owners.add(msg["branch_id"])
        else:
            wanted = set(msg.get("consumed_by") or [])
            for b in scenario.get("branches") or []:
                if any((c.get("id") if isinstance(c, dict) else c) in wanted
                       for c in b.get("commits") or []):
                    owners.add(b.get("id"))
            if wanted & canonical_commit_ids:
                owners.add(CANONICAL_ID)
            owners.update(msg.get("consumed_by_branches") or [])
        own_fork = int(msg.get("fork_epoch", src))
        f.update({
            "below_anchor": src < anchor,
            "parent_unknown": msg.get("parent_present", True) is False or msg.get("parent_auth_ok", True) is False,
            "deferral_expired": canonical_tip - src > pol["max_rewind_commits"],
            "signature_failed": msg.get("sender_sig_ok", True) is False,
            "authorization_failed": msg.get("authz_ok", True) is False,
            "attributed": bool(owners),
            "on_selected_path": winner is not None and winner in owners,
            "some_owner_still_eligible": any(later_eligible(o) for o in owners if o in by_id),
            "own_fork_outside_horizon": own_fork < anchor or own_fork > base or base - own_fork > pol["max_rewind_commits"],
            "epoch_passed": src < live_tip,
        })
    else:
        states = set(msg.get("decryptable_states") or [])
        epoch = int(msg.get("mls_epoch", canonical_tip))
        on_selected = bool(msg.get("decryptable_on_canonical")) or (winner is not None and winner in states)
        losing = [s for s in states if s in by_id and by_id[s]["eligible"] and s != winner]
        dead = [s for s in states if s in by_id and not by_id[s]["eligible"]]
        rejected = (bool(msg.get("payload_has_sig"))                     # application-messages.md L58
                    or bool(msg.get("payload_unknown_member"))           # L59
                    or bool(msg.get("payload_duplicate_keys"))           # L60
                    or msg.get("payload_id_matches", True) is False      # L61
                    or msg.get("payload_valid", True) is False
                    or (variant == "byte_strict" and msg.get("payload_canonical") is False))
        f.update({
            "decrypts_on_selected": on_selected,
            "decrypts_on_losing_only": (not on_selected) and bool(losing),
            "decrypts_on_ineligible_only": (not on_selected) and not losing and bool(dead),
            "decrypts_somewhere": on_selected or bool(losing) or bool(dead),
            "future_epoch": epoch > live_tip,
            "outside_window": live_tip - epoch > pol["app_payload_past_epoch_limit"],  # retained-history.md L73-L76
            "payload_rejected": rejected,
        })
    return f


def _all(*names):
    return lambda f: all(f.get(n) for n in names)


# (row id, applies to, predicate over facts, expected disposition, required rejection category, upstream)
# First matching row wins. `None` disposition = rejected with a category, no
# convergence disposition (errors.md L46-L55, L75-L76).
DISPOSITION_TABLE = (
    ("G-ENCODING", "any", _all("malformed"), None, "invalid_encoding", "errors.md L46-L50"),
    ("G-GROUP", "any", _all("unknown_group"), None, "unknown_group", "errors.md L50-L51"),
    ("G-DUPLICATE", "any", _all("duplicate"), None, "duplicate", "errors.md L53-L55"),
    ("G-OWN-ECHO", "any", _all("own_echo"), None, "own_echo", "errors.md L53-L55"),
    ("H-BEYOND-ANCHOR", "handshake", _all("below_anchor"), "stale", None, "convergence.md L402-L403; errors.md L98"),
    ("H-PARENT-EXPIRED", "handshake", _all("parent_unknown", "deferral_expired"), "stale", None, "convergence.md L212-L226"),
    ("H-PARENT-WAIT", "handshake", _all("parent_unknown"), "deferred", None, "convergence.md L212-L213; errors.md L57-L60"),
    ("H-SIGNATURE", "handshake", _all("signature_failed"), None, "invalid_signature", "errors.md L60-L61"),
    ("H-AUTHORIZATION", "handshake", _all("authorization_failed"), None, "authorization_failed", "errors.md L63-L68"),
    ("H-SELECTED", "handshake", _all("on_selected_path"), "accepted", None, "convergence.md L392, L395"),
    ("H-LOSING-LIVE", "handshake", _all("attributed", "some_owner_still_eligible"), "deferred", None,
     "convergence.md L393-L394, L396-L397, L275-L279"),
    ("H-LOSING-DEAD", "handshake", _all("attributed"), "stale", None, "convergence.md L394, L397, L276-L278"),
    ("H-CANONICAL-OUT", "commit", _all("own_fork_outside_horizon"), "stale", None, "inbound-processing.md L102-L104"),
    ("H-CANONICAL", "commit", lambda f: True, "accepted", None, "convergence.md L392"),
    ("H-PROPOSAL-PASSED", "proposal", _all("epoch_passed"), "stale", None, "errors.md L42"),
    ("H-PROPOSAL-OPEN", "proposal", lambda f: True, "deferred", None, "errors.md L39-L41"),
    ("A-FUTURE", "app", _all("decrypts_on_selected", "future_epoch"), "deferred", None, "retained-history.md L81-L82"),
    ("A-EXPIRED-SELECTED", "app", _all("decrypts_on_selected", "outside_window"), "stale", None,
     "retained-history.md L76, L79; convergence.md L402"),
    ("A-PAYLOAD-REJECT", "app", _all("decrypts_somewhere", "payload_rejected"), None, "invalid_encoding",
     "application-messages.md L56-L61; errors.md L18, L43, L81-L82"),
    ("A-DELIVER", "app", _all("decrypts_on_selected"), "accepted", None, "convergence.md L398-L399"),
    ("A-LOSING", "app", _all("decrypts_on_losing_only"), "invalidated", None, "convergence.md L400-L401; errors.md L43"),
    ("A-INELIGIBLE", "app", _all("decrypts_on_ineligible_only"), "stale", None, "convergence.md L276-L278"),
    ("A-EXPIRED", "app", _all("outside_window"), "stale", None, "retained-history.md L79"),
    ("A-WAIT", "app", lambda f: True, "deferred", None, "retained-history.md L81-L82; errors.md L40-L41"),
)


def _row_applies(scope, facts):
    if scope == "any":
        return True
    if scope == "handshake":
        return facts["handshake"]
    if scope == "app":
        return facts["app"]
    return facts["kind"] == scope


def expected_outcome(facts):
    for row_id, scope, pred, disp, category, cite in DISPOSITION_TABLE:
        if _row_applies(scope, facts) and pred(facts):
            return row_id, disp, category, cite
    raise AssertionError("disposition table is not total")


def check_dispositions(scenario, result):
    errs = []
    variant = (result.get("variant") or {}).get("payload_json", "semantic_lax")
    if variant not in PAYLOAD_VARIANTS:
        return [{"kind": "unregistered_variant", "value": variant}]
    rows, pol, anchor, base = branch_facts(scenario, variant)
    if any(r["problems"] for r in rows):
        return []  # reported by check_selection
    winner, _tied = pick_winner(rows)
    reported = result.get("dispositions") or {}
    categories = result.get("categories") or {}
    expected_lists = {"delivered": [], "invalidated": [], "stale": [], "deferred": []}
    seen = set()
    for msg in scenario.get("messages") or []:
        mid = msg.get("id")
        seen.add(mid)
        facts = message_facts(scenario, msg, rows, pol, anchor, base, winner, variant)
        row_id, exp, exp_cat, cite = expected_outcome(facts)
        if mid not in reported:
            errs.append({"kind": "disposition_missing", "message_id": mid, "rule": row_id})
            continue
        got = reported[mid]
        if got is not None and got not in DISPOSITIONS:
            errs.append({"kind": "unknown_disposition", "message_id": mid, "reported": got})
        # Vocabulary invariants, stated separately from the table rows.
        if got == "invalidated" and not facts["app"]:
            errs.append({"kind": "invalidated_non_application_message", "message_id": mid,
                         "cite": "errors.md L43-L44"})
        if facts.get("signature_failed") and not facts.get("below_anchor") and not facts.get("parent_unknown") \
                and not any(facts[g] for g in ("malformed", "unknown_group", "duplicate", "own_echo")) \
                and got is not None:
            errs.append({"kind": "signature_failure_has_disposition", "message_id": mid, "reported": got,
                         "cite": "errors.md L60-L61"})
        if got != exp:
            errs.append({"kind": "disposition_mismatch", "message_id": mid, "reported": got,
                         "expected": exp, "rule": row_id, "cite": cite})
        if exp_cat is not None and categories.get(mid) != exp_cat:
            errs.append({"kind": "rejection_category_mismatch", "message_id": mid,
                         "reported": categories.get(mid), "expected": exp_cat, "rule": row_id, "cite": cite})
        if exp == "accepted" and facts["app"]:
            expected_lists["delivered"].append(mid)  # errors.md L81-L82
        elif exp in ("invalidated", "stale", "deferred"):
            expected_lists[exp].append(mid)
    for mid in reported:
        if mid not in seen:
            errs.append({"kind": "disposition_for_unknown_message", "message_id": mid})
    for name, exp_ids in expected_lists.items():
        got_ids = sorted(str(x) for x in (result.get(name) or []))
        if got_ids != sorted(str(x) for x in exp_ids):
            errs.append({"kind": "output_list_mismatch", "list": name, "reported": got_ids,
                         "expected": sorted(str(x) for x in exp_ids)})
    return errs


def cross_check(scenario, result):
    return check_selection(scenario, result) + check_dispositions(scenario, result)
