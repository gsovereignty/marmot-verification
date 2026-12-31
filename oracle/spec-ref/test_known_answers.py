#!/usr/bin/env python3
"""Known-answer tests for the reference oracle and its table-driven cross-check.

Every known answer cites upstream by file and line range together with a phrase
that must occur in those lines of spec-source/. `verify_citations` fails the
run if a cited range does not exist or does not contain the phrase, so a
citation cannot silently stop resolving.

Every branch used here is a possible candidate: its commit count equals
tip_epoch - fork_epoch (convergence.md L255-L258).
"""
from __future__ import annotations

import copy
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SPEC_SOURCE = ROOT / "spec-source"
sys.path.insert(0, str(HERE))
import reference as ref  # noqa: E402
import independent_checker as ind  # noqa: E402

CONV = "protocol-core/convergence.md"
ERRS = "foundation/errors.md"
RET = "protocol-core/retained-history.md"
APP = "foundation/application-messages.md"
CANON = "foundation/canonical-encoding.md"
REINIT = "protocol-core/reinit.md"

# KAT -> [(path, first line, last line, phrase that must occur in those lines)]
CITATIONS = {
    "KAT-1": [
        (CONV, 334, 339, "Lower `tip_priority` (`privileged` before `ordinary`)"),
        (CONV, 392, 394, "commits on the selected path are accepted"),
        (CONV, 393, 394, "deferred while that branch can still participate"),
        (CONV, 398, 401, "decrypt only on losing branches are invalidated"),
        (CONV, 402, 403, "`BeyondAnchor`"),
        (CONV, 212, 213, "A commit whose parent is not available remains deferred"),
        (ERRS, 60, 61, "is `invalid_signature` and receives no convergence disposition"),
        (ERRS, 67, 68, "terminal `authorization_failed` and receives no convergence disposition"),
    ],
    "KAT-2": [
        (CONV, 351, 352, "local receive order MUST NOT participate in branch selection"),
    ],
    "KAT-3": [
        (CONV, 292, 297, "multiple MLS leaves for the same Marmot account count as one sender identity"),
        (CONV, 301, 305, "min(distinct_valid_app_senders_at_epoch,"),
    ],
    "KAT-4": [
        (CONV, 314, 317, "It is true when at least `witness_quorum_senders_per_epoch` distinct senders"),
        (CONV, 321, 325, "+ (witness_quorum_met ? max_witness_override_depth : 0)"),
        (CONV, 287, 288, "earlier is not an app-payload witness for any candidate"),
    ],
    "KAT-5": [
        (RET, 76, 77, "For delivery decisions, `reference_tip_epoch` is the canonical tip epoch"),
        (CONV, 383, 390, "it MUST compute the selected branch's canonical state, dispositions"),
        (RET, 79, 79, "outside the retained app-payload window MUST expire (a stale disposition)"),
    ],
    "KAT-6": [
        (APP, 56, 61, "Decoders MUST reject a payload that"),
        (APP, 58, 61, "contains duplicate object keys"),
        (APP, 65, 66, "If a future message kind needs binary content, canonical JSON, or another encoding rule"),
        (ERRS, 18, 18, "`invalid_encoding`: bytes failed the owning document's parser or length rules"),
        (ERRS, 43, 44, "`invalidated`: the input's MLS application message decrypts only on a losing branch"),
        (ERRS, 75, 76, "otherwise an inbound rejection category"),
        (CANON, 84, 85, "MUST reject input whose bytes differ from the canonical re-encoding"),
        (CONV, 285, 286, "including canonical structural decoding"),
    ],
    "KAT-7": [
        (CONV, 393, 394, "become stale under the permanent-ineligibility rule"),
        (CONV, 395, 397, "proposals consumed only by a losing branch are deferred while that branch remains eligible"),
        (CONV, 395, 395, "proposals consumed by selected commits are accepted"),
        (CONV, 275, 279, "Losing one pass is not by itself permanent ineligibility"),
        (CONV, 400, 401, "decrypt only on losing branches are invalidated"),
        (RET, 81, 82, "MAY remain deferred until convergence selects a branch that can decrypt"),
    ],
    "KAT-8": [
        (CONV, 236, 236, "`fork_epoch`: the epoch where the branch diverged from retained canonical state"),
        (CONV, 255, 255, "`raw_commit_depth`: the number of valid commits from `fork_epoch` to `tip_epoch`"),
        (CONV, 258, 258, "strictly greater than `fork_epoch` and at most `tip_epoch`"),
    ],
    "KAT-9": [
        (REINIT, 49, 50, "every staged leaf carries a valid `LeafNode[0x8011]`"),
        (REINIT, 258, 259, "cannot tell which one `primary_creator` staged until its `Welcome` arrives"),
    ],
    "KAT-10": [],  # repository policy, not an upstream clause
    "KAT-11": [
        (ERRS, 43, 44, "decrypts only on a losing branch"),
        (ERRS, 60, 61, "receives no convergence disposition"),
        (CONV, 339, 339, "Lower `tip_digest`"),
        (CONV, 345, 346, "lexicographic order over the 32 digest bytes"),
    ],
    "KAT-12": [
        (CONV, 166, 168, "The retained canonical suffix and the divergent edge then provide at least two candidate branches from a shared `fork_epoch`"),
        (CONV, 255, 255, "`raw_commit_depth`: the number of valid commits from `fork_epoch` to `tip_epoch`"),
        (CONV, 258, 258, "strictly greater than `fork_epoch` and at most `tip_epoch`"),
        (CONV, 334, 334, "Higher `effective_commit_depth`"),
    ],
}


def _norm(text):
    return re.sub(r"\s+", " ", text).strip()


def verify_citations():
    problems = []
    for kat, cites in CITATIONS.items():
        for path, first, last, phrase in cites:
            f = SPEC_SOURCE / path
            if not f.is_file():
                problems.append(f"{kat}: {path} missing")
                continue
            lines = f.read_text(encoding="utf-8").splitlines()
            if not (1 <= first <= last <= len(lines)):
                problems.append(f"{kat}: {path}:{first}-{last} out of range")
                continue
            if _norm(phrase) not in _norm(" ".join(lines[first - 1:last])):
                problems.append(f"{kat}: {path}:{first}-{last} does not contain {phrase!r}")
    return problems


def cite(kat):
    return "; ".join(f"{p}:{a}-{b}" for p, a, b, _ in CITATIONS[kat]) or "repository policy"


def _commit(cid, author, priority, dig):
    return {"id": cid, "author": author, "priority": priority, "digest": dig}


def _branch(bid, fork, tip, priority, committer, dig, members):
    commits = [_commit(f"{bid}_c{i}", committer, priority, dig) for i in range(tip - fork)]
    return {"id": bid, "base_state": "s0", "fork_epoch": fork, "tip_epoch": tip, "tip_priority": priority,
            "tip_committer": committer, "tip_digest": dig, "commits": commits,
            "result_members": members, "result_admins": ["a0"], "result_lifecycle": "Stable", "witnesses": []}


def scenario_basic():
    """Two one-commit branches racing from canonical epoch 4 (same-epoch race)."""
    return {
        "retained_anchor": 2,
        "pass_base": 4,
        "canonical": {"state_id": "s0", "tip_epoch": 4, "members": ["a0", "a1", "a2"], "admins": ["a0"], "lifecycle": "Stable"},
        "branches": [
            _branch("b1", 4, 5, "privileged", "a0", 1, ["a0", "a1"]),
            _branch("b2", 4, 5, "ordinary", "a1", 2, ["a0", "a1", "a2"]),
        ],
        "messages": [],
    }


def _handshake(mid, kind="commit", source_epoch=4, **kw):
    m = {"id": mid, "kind": kind, "source_epoch": source_epoch, "parent_present": True, "parent_auth_ok": True,
         "sender_sig_ok": True, "authz_ok": True}
    m.update(kw)
    return m


def _app(mid, epoch, states, **kw):
    m = {"id": mid, "kind": "app", "mls_epoch": epoch, "decryptable_states": states}
    m.update(kw)
    return m


def _checked(scenario, variant=None):
    r = ref.process(scenario, variant)
    errs = ind.cross_check(scenario, r)
    assert not errs, errs
    return r


def main():
    out = []
    problems = verify_citations()
    assert not problems, problems

    # KAT-1: privileged tip wins the tied race; every input gets the outcome upstream assigns.
    s = scenario_basic()
    s["messages"] = [
        _handshake("m_missing_parent", parent_present=False, parent_auth_ok=False),
        _handshake("m_authz", authz_ok=False),
        _handshake("m_old", source_epoch=1),
        _handshake("m_sig", sender_sig_ok=False),
        _handshake("b1_c0"),
        _handshake("b2_c0"),
        _app("a_sel", 5, ["b1"]),
        _app("a_lose", 5, ["b2"]),
    ]
    r = _checked(s)
    assert r["selection"]["winner"] == "b1", r["selection"]
    d, c = r["dispositions"], r["categories"]
    assert d["m_missing_parent"] == "deferred"
    assert d["m_authz"] is None and c["m_authz"] == "authorization_failed"
    assert d["m_sig"] is None and c["m_sig"] == "invalid_signature"
    assert d["m_old"] == "stale" and c["m_old"] == "BeyondAnchor"
    assert d["b1_c0"] == "accepted"
    assert d["b2_c0"] == "deferred" and c["b2_c0"] == "losing_branch_deferred"
    assert d["a_sel"] == "accepted" and r["delivered"] == ["a_sel"]
    assert d["a_lose"] == "invalidated" and r["invalidated"] == ["a_lose"]
    out.append("KAT-1 selection and per-input outcomes [" + cite("KAT-1") + "]")

    # KAT-2: neither branch order nor message arrival order changes the winner or any outcome.
    s_rev = copy.deepcopy(s)
    s_rev["branches"].reverse()
    s_rev["messages"].reverse()
    r_rev = _checked(s_rev)
    assert r_rev["selection"]["winner"] == r["selection"]["winner"]
    assert r_rev["dispositions"] == r["dispositions"] and r_rev["categories"] == r["categories"]
    assert ref.process(s)["projection_digest"] == r["projection_digest"]
    out.append("KAT-2 arrival-order independence [" + cite("KAT-2") + "]")

    # KAT-3: two leaves of one account at one branch epoch count once: no quorum, score 1.
    s3 = scenario_basic()
    s3["branches"][0] = _branch("b1", 4, 6, "privileged", "a0", 1, ["a0", "a1"])
    s3["branches"][0]["witnesses"] = [
        {"message_id": "w1", "sender_account": "a0", "branch_epoch": 5, "valid_payload": True},
        {"message_id": "w2", "sender_account": "a0", "branch_epoch": 5, "valid_payload": True},
    ]
    ws = ref.witness_summary(s3["branches"][0], ref.DEFAULT_POLICY)
    assert ws["raw_depth"] == 2 and ws["quorum"] is False and ws["effective_depth"] == 2 and ws["witness_score"] == 1, ws
    _checked(s3)
    out.append("KAT-3 distinct-account witness counting [" + cite("KAT-3") + "]")

    # KAT-4: a second account at the same branch epoch reaches quorum and adds the bounded boost;
    # a message at fork_epoch is not a witness.
    s4 = copy.deepcopy(s3)
    s4["branches"][0]["witnesses"].append({"message_id": "w3", "sender_account": "a1", "branch_epoch": 5, "valid_payload": True})
    ws4 = ref.witness_summary(s4["branches"][0], ref.DEFAULT_POLICY)
    assert ws4["quorum"] is True and ws4["effective_depth"] == 3 and ws4["witness_score"] == 2, ws4
    s4b = copy.deepcopy(s3)
    s4b["branches"][0]["witnesses"] = [
        {"message_id": "w1", "sender_account": "a0", "branch_epoch": 4, "valid_payload": True},
        {"message_id": "w2", "sender_account": "a1", "branch_epoch": 4, "valid_payload": True},
    ]
    ws4b = ref.witness_summary(s4b["branches"][0], ref.DEFAULT_POLICY)
    assert ws4b["quorum"] is False and ws4b["witness_score"] == 0 and ws4b["effective_depth"] == 2, ws4b
    assert _checked(s4)["selection"]["winner"] == "b1"
    _checked(s4b)
    out.append("KAT-4 witness quorum, bounded boost, no pre-fork witnesses [" + cite("KAT-4") + "]")

    # KAT-5: the delivery window is measured from the selected branch's canonical tip.
    # b1 extends canonical epoch 8 to 12; a message from epoch 6 is 6 > 5 epochs behind -> stale,
    # one from epoch 7 is exactly 5 behind -> delivered. There is no delivery-tip variant.
    s5 = scenario_basic()
    s5["pass_base"] = 8
    s5["canonical"]["tip_epoch"] = 8
    s5["branches"] = [_branch("b1", 8, 12, "privileged", "a0", 1, ["a0", "a1"])]
    s5["messages"] = [_app("a_old", 6, [], decryptable_on_canonical=True),
                      _app("a_edge", 7, [], decryptable_on_canonical=True)]
    r5 = _checked(s5)
    assert r5["dispositions"]["a_old"] == "stale" and r5["categories"]["a_old"] == "BeyondAppRetention", r5["dispositions"]
    assert r5["dispositions"]["a_edge"] == "accepted" and r5["delivered"] == ["a_edge"]
    for withdrawn in ({"delivery_tip": "previous_tip"}, {"delivery_tip": "selected_tip"}):
        try:
            ref.process(s5, withdrawn)
            raise AssertionError("withdrawn delivery_tip variant must be rejected")
        except ValueError:
            pass
    out.append("KAT-5 delivery window uses the selected canonical tip [" + cite("KAT-5") + "]")

    # KAT-6: payload decoding. Default = the four upstream reject conditions; a rejected payload
    # gets the invalid_encoding category and no disposition (never `invalidated`), and is not
    # delivered. Key order / whitespace alone does not reject. The byte_strict reading of
    # AMB-PAYLOAD-01 differs on exactly that case.
    s6 = scenario_basic()
    s6["messages"] = [
        _app("p_ok", 5, ["b1"]),
        _app("p_reordered", 5, ["b1"], payload_canonical=False),
        _app("p_sig", 5, ["b1"], payload_has_sig=True),
        _app("p_unknown", 5, ["b1"], payload_unknown_member=True),
        _app("p_dupkeys", 5, ["b1"], payload_duplicate_keys=True),
        _app("p_id", 5, ["b1"], payload_id_matches=False),
        _app("p_legacy", 5, ["b1"], payload_valid=False),
        _app("p_bad_on_loser", 5, ["b2"], payload_has_sig=True),
    ]
    r6 = _checked(s6)
    assert r6["delivered"] == ["p_ok", "p_reordered"], r6["delivered"]
    for mid in ("p_sig", "p_unknown", "p_dupkeys", "p_id", "p_legacy", "p_bad_on_loser"):
        assert r6["dispositions"][mid] is None and r6["categories"][mid] == "invalid_encoding", (mid, r6["dispositions"][mid])
    assert r6["invalidated"] == [] and r6["stale"] == [] and r6["deferred"] == []
    r6s = _checked(s6, {"payload_json": "byte_strict"})
    assert r6s["dispositions"]["p_reordered"] is None and r6s["categories"]["p_reordered"] == "invalid_encoding"
    assert r6s["delivered"] == ["p_ok"]
    assert ref.DEFAULT_VARIANTS["payload_json"] == "semantic_lax"
    out.append("KAT-6 payload decode rule and AMB-PAYLOAD-01 difference [" + cite("KAT-6") + "]")

    # KAT-7: losing-branch inputs. Commits and proposals only on the losing branch are deferred
    # while it can still take part in a later pass and stale once the live tip moves it outside
    # the horizon; app messages decrypting only there are invalidated; an app message no retained
    # state decrypts stays deferred.
    s7 = scenario_basic()
    s7["messages"] = [
        _handshake("b2_c0"),
        _handshake("p_sel", kind="proposal", consumed_by=["b1_c0"]),
        _handshake("p_lose", kind="proposal", consumed_by=["b2_c0"]),
        _app("a_lose", 5, ["b2"]),
        _app("a_nostate", 5, []),
    ]
    r7 = _checked(s7)
    assert r7["dispositions"] == {"b2_c0": "deferred", "p_sel": "accepted", "p_lose": "deferred",
                                  "a_lose": "invalidated", "a_nostate": "deferred"}, r7["dispositions"]
    assert r7["categories"]["p_lose"] == "losing_branch_deferred"
    s7b = copy.deepcopy(s7)
    s7b["branches"][0] = _branch("b1", 4, 10, "privileged", "a0", 1, ["a0", "a1"])  # live tip 10, 10 - 4 > 5
    r7b = _checked(s7b)
    assert r7b["selection"]["winner"] == "b1"
    assert r7b["dispositions"]["b2_c0"] == "stale" and r7b["dispositions"]["p_lose"] == "stale", r7b["dispositions"]
    assert r7b["categories"]["b2_c0"] == "outside_rollback_horizon"
    assert r7b["dispositions"]["p_sel"] == "accepted"
    assert "accepted" not in (r7["dispositions"]["p_lose"], r7b["dispositions"]["p_lose"])
    out.append("KAT-7 losing-branch commits, proposals and app messages [" + cite("KAT-7") + "]")

    # KAT-8: fork_epoch is the divergence epoch and nothing else; raw depth is tip - fork.
    s8 = scenario_basic()
    s8["branches"][0] = _branch("b1", 4, 7, "ordinary", "a2", 9, ["a0", "a1"])
    s8["branches"][0]["prefix_min_epoch"] = 1  # a shared-prefix minimum has no meaning upstream
    r8 = _checked(s8)
    assert r8["selection"]["branches"]["b1"] == {"fork_epoch": 4, "eligible": True, "raw_depth": 3,
                                                 "effective_depth": 3, "quorum": False, "witness_score": 0}
    assert r8["selection"]["winner"] == "b1"  # depth 3 beats depth 1 before priority is consulted
    for withdrawn in ({"fork_epoch_rule": "common_ancestor"}, {"fork_epoch_rule": "nested_parent"}):
        try:
            ref.process(s8, withdrawn)
            raise AssertionError("withdrawn fork_epoch_rule variant must be rejected")
        except ValueError:
            pass
    impossible = scenario_basic()
    impossible["branches"][0]["tip_epoch"] = 8  # one commit cannot span four epochs
    try:
        ref.process(impossible)
        raise AssertionError("impossible branch must be rejected")
    except ref.ScenarioError:
        pass
    assert any(e["kind"] == "impossible_branch" for e in ind.check_selection(impossible, {"selection": {}}))
    out.append("KAT-8 fork_epoch and raw_commit_depth from epochs [" + cite("KAT-8") + "]")

    # KAT-9 (draft): ReInit staged-offer readings differ (AMB-REINIT-01).
    rsc = {"staged_offers": [{"leaf_node_8011_valid": True, "old_leaf_bound": True, "creator_private": True}],
           "observable_required_8011": False, "receiver_own_offer_authenticated": True,
           "new_extensions_ok": True, "welcome_predecessor_ok": True, "abandonment_deadline_passed": False}
    a = ref.reinit_validity(rsc, {"reinit_offer": "creator_private_staged"})
    b = ref.reinit_validity(rsc, {"reinit_offer": "receiver_observable"})
    assert a["valid"] is True and b["valid"] is False, (a, b)
    out.append("KAT-9 draft ReInit staged-offer readings differ [" + cite("KAT-9") + "]")

    # KAT-10: lexical guards. Oracle files import no implementation code, and the cross-check
    # does not import the reference.
    forbidden = re.compile(r"\b(mdk|whitenoise|whitenoise_android|marmot_agents|openmls)\b", re.I)
    for p in HERE.glob("*.py"):
        for line in p.read_text().splitlines():
            if re.match(r"\s*(import|from)\s+", line) and forbidden.search(line):
                raise AssertionError(f"forbidden implementation import in {p.name}: {line}")
    for line in (HERE / "independent_checker.py").read_text().splitlines():
        if re.match(r"\s*(import|from)\s+", line) and "reference" in line:
            raise AssertionError("independent_checker.py must not import reference.py: " + line)
    out.append("KAT-10 lexical non-import scan (not a proof of independence) [" + cite("KAT-10") + "]")

    # KAT-11: the cross-check fails on corrupted results.
    good = ref.process(s)
    assert not ind.cross_check(s, good)
    #  (a) a losing commit marked `invalidated`
    bad = copy.deepcopy(good)
    bad["dispositions"]["b2_c0"] = "invalidated"
    kinds = {e["kind"] for e in ind.cross_check(s, bad)}
    assert {"disposition_mismatch", "invalidated_non_application_message"} <= kinds, kinds
    #  (a') ... also when the result's own lists are made self-consistent
    bad["deferred"] = [x for x in bad["deferred"] if x != "b2_c0"]
    bad["invalidated"] = sorted(bad["invalidated"] + ["b2_c0"])
    kinds = {e["kind"] for e in ind.cross_check(s, bad)}
    assert {"disposition_mismatch", "invalidated_non_application_message", "output_list_mismatch"} <= kinds, kinds
    #  (b) a signature failure marked `accepted`
    bad = copy.deepcopy(good)
    bad["dispositions"]["m_sig"] = "accepted"
    kinds = {e["kind"] for e in ind.cross_check(s, bad)}
    assert {"disposition_mismatch", "signature_failure_has_disposition"} <= kinds, kinds
    #  (c) an invalid payload marked `invalidated`
    bad = ref.process(s6)
    bad["dispositions"]["p_sig"] = "invalidated"
    assert any(e["kind"] == "disposition_mismatch" and e["message_id"] == "p_sig" for e in ind.cross_check(s6, bad))
    #  (d) a wrong winner
    bad = copy.deepcopy(good)
    bad["selection"]["winner"] = "b2"
    assert any(e["kind"] == "selection_mismatch" for e in ind.cross_check(s, bad))
    #  (e) digests compare as numbers: 9 < 10, also when given as text.
    for nine, ten in ((9, 10), ("9", "10")):
        sd = scenario_basic()
        sd["branches"] = [_branch("b1", 4, 5, "ordinary", "a1", ten, ["a0"]),
                          _branch("b2", 4, 5, "ordinary", "a1", nine, ["a0", "a1"])]
        rd = _checked(sd)
        assert rd["selection"]["winner"] == "b2", rd["selection"]
    out.append("KAT-11 cross-check rejects corrupted dispositions and selection [" + cite("KAT-11") + "]")

    # KAT-12: the retained canonical suffix is itself a candidate from the shared
    # fork_epoch. With canonical tip 6 and a branch forked at epoch 4 with one commit,
    # the canonical suffix has raw depth 2 from that fork and wins on effective depth;
    # an app message decryptable on the canonical suffix is accepted. With canonical
    # tip 8 and a 4-commit branch from epoch 6, the canonical suffix has depth 2 and
    # loses to the branch depth 4; a message decryptable only on the canonical suffix
    # is then invalidated.
    s12 = {
        "retained_anchor": 2, "pass_base": 6,
        "canonical": {"state_id": "s0", "tip_epoch": 6, "members": ["a0"], "admins": ["a0"],
                      "lifecycle": "Stable", "tip_priority": "privileged", "tip_committer": "a0", "tip_digest": 0},
        "branches": [_branch("b1", 4, 5, "privileged", "a0", 1, ["a0", "a1"])],
        "messages": [_app("a_canon", 5, ["canonical"])],
    }
    r12 = _checked(s12)
    assert r12["selection"]["winner"] == "canonical", r12["selection"]
    assert r12["selection"]["branches"]["canonical"] == {
        "fork_epoch": 4, "eligible": True, "raw_depth": 2, "effective_depth": 2,
        "quorum": False, "witness_score": 0}, r12["selection"]
    assert r12["dispositions"]["a_canon"] == "accepted" and r12["delivered"] == ["a_canon"]
    assert r12["canonical_projection"]["canonical"]["selected_branch"] == "canonical"
    out.append("KAT-12 canonical suffix wins from shared fork and is selected [" + cite("KAT-12") + "]")

    s13 = {
        "retained_anchor": 3, "pass_base": 8,
        "canonical": {"state_id": "s0", "tip_epoch": 8, "members": ["a0"], "admins": ["a0"],
                      "lifecycle": "Stable", "tip_priority": "privileged", "tip_committer": "a0", "tip_digest": 0},
        "branches": [_branch("b1", 6, 10, "ordinary", "a1", 4, ["a0", "a1"])],
        "messages": [_app("a_canon", 7, ["canonical"])],
    }
    r13 = _checked(s13)
    assert r13["selection"]["winner"] == "b1", r13["selection"]
    assert r13["selection"]["branches"]["canonical"]["raw_depth"] == 2, r13["selection"]
    assert r13["dispositions"]["a_canon"] == "invalidated" and r13["invalidated"] == ["a_canon"]
    out.append("KAT-13 canonical suffix loses to a longer branch [" + cite("KAT-12") + "]")

    # A trace may not select a withdrawn variant and be classified matched.
    sys.path.insert(0, str(ROOT / "conformance"))
    import validate_trace as vt
    base_trace = json.loads((ROOT / "conformance" / "corpus" / "regressions" / "traces" / "REG-M-01.after.json").read_text())
    for withdrawn in ({"witness_timing": "pre_fork_required"}, {"fork_epoch_rule": "common_ancestor"},
                      {"delivery_tip": "previous_tip"}):
        bad_trace = json.loads(json.dumps(base_trace))
        bad_trace["header"]["variant_selection"] = withdrawn
        vres = vt.validate_trace(bad_trace, model_path="protocol/convergence.qnt", shrink=False)
        assert vres["classification"] == "adapter_contract_violation", vres
        assert any(x.startswith("unsupported_variant_selection:") for x in vres["reasons"]), vres["reasons"]
    out.append("withdrawn variant selection in a trace is a contract violation")

    citations = {k: [f"{p}:{a}-{b}" for p, a, b, _ in v] for k, v in CITATIONS.items()}
    print(json.dumps({"ok": True, "tests": out, "citations": citations}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
