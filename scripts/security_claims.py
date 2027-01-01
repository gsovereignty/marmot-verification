#!/usr/bin/env python3
"""Static validation for Phase 5 security claims in spec/claims.yaml.

Security claims are tracked separately from the functional claims because they
dispose of upstream security statements using symbolic Tamarin lemmas,
inherited MLS/cryptographic results, or explicit out-of-scope reasons. This
validator binds every claim to an exact upstream citation, checks the
citation's document status, ties Tamarin dispositions to the registered lemma
set bidirectionally, and requires inherit-mls evidence to name real active
Phase 4 properties.
"""
from __future__ import annotations

from pathlib import Path

import clause_hash

ALLOWED_STATUS = {"active", "draft", "proposed"}
ALLOWED_DISPOSITION = {"tamarin", "inherit-mls", "out-of-scope"}
DOC_STATUS_TO_CLAIM_STATUS = {
    "normative": "active",
    "draft": "draft",
    "non-normative": "proposed",
}
PHASE5_DOCUMENTS = {
    "security-considerations.md",
    "foundation/mls-protocol.md",
    "foundation/key-packages.md",
    "foundation/identity.md",
    "foundation/authorization-proofs.md",
    "protocol-core/joining.md",
    "protocol-core/reinit.md",
    "features/device-pairing.md",
    "features/encrypted-media.md",
    "features/agents-in-chats.md",
    "transports/nostr.md",
}


def _nonempty_str(value) -> bool:
    return isinstance(value, str) and bool(value.strip())


def _string_list(value) -> bool:
    return isinstance(value, list) and all(_nonempty_str(v) for v in value)


def _registry_lemmas(tamarin_doc):
    """Return {lemma_id: claim_ids} from the raw spec/tamarin.yaml document."""
    out = {}
    if not isinstance(tamarin_doc, dict):
        return out
    for theory in tamarin_doc.get("theories") or []:
        if not isinstance(theory, dict):
            continue
        for lemma in theory.get("property_lemmas") or []:
            if not isinstance(lemma, dict):
                continue
            lid = lemma.get("lemma_id")
            if isinstance(lid, str):
                out[lid] = list(lemma.get("claim_ids") or [])
    return out


def validate_security_claims(root: Path, claims_doc: dict, tamarin_doc, properties: list,
                             file_texts: dict | None = None):
    """Return a list of error dicts ({code, message, ref}). Empty means valid."""
    errors = []

    def add(code, message, ref=None):
        errors.append({"code": code, "message": message, "ref": ref})

    if not isinstance(claims_doc, dict):
        return [{"code": "SCHEMA", "message": "claims document is not a mapping", "ref": None}]
    claims = claims_doc.get("security_claims")
    if not isinstance(claims, list) or not claims:
        add("SECURITY_CLAIMS_MISSING", "spec/claims.yaml has no security_claims list")
        return errors
    prop_by_id = {p.get("property_id"): p for p in properties if isinstance(p, dict)}
    lemma_claims = _registry_lemmas(tamarin_doc)
    if not lemma_claims:
        add("SECURITY_TAMARIN_MISSING", "security_claims require a spec/tamarin.yaml lemma registry")

    seen = set()
    claimed_lem_refs = {}  # lemma_id -> set(claim_id) referenced by claims
    for c in claims:
        if not isinstance(c, dict):
            add("SCHEMA", "security claim entry is not a mapping")
            continue
        cid = c.get("claim_id")
        if not _nonempty_str(cid):
            add("SCHEMA", "security claim without claim_id")
            continue
        if cid in seen:
            add("DUPLICATE_ID", f"duplicate security claim_id {cid}", cid)
        seen.add(cid)
        if not _nonempty_str(c.get("statement")):
            add("SCHEMA", f"security claim {cid} missing statement", cid)
        status = c.get("status")
        if status not in ALLOWED_STATUS:
            add("SCHEMA", f"security claim {cid} invalid status {status!r}", cid)

        # citation: exact upstream path and valid positive line range
        citation = c.get("citation")
        if not isinstance(citation, dict):
            add("SECURITY_CITATION", f"security claim {cid} missing citation", cid)
        else:
            rel = citation.get("path")
            line_range = citation.get("line_range")
            if rel not in PHASE5_DOCUMENTS:
                add("SECURITY_CITATION", f"security claim {cid} cites non-Phase-5 document {rel!r}", cid)
            else:
                key = "spec-source/" + rel
                if file_texts is not None and key in file_texts:
                    text = file_texts[key]
                else:
                    p = root / "spec-source" / rel
                    text = p.read_text(encoding="utf-8") if p.is_file() else None
                if text is None:
                    add("SECURITY_CITATION", f"security claim {cid} citation file missing: spec-source/{rel}", cid)
                else:
                    lines = text.splitlines()
                    if (not isinstance(line_range, list) or len(line_range) != 2
                            or not all(isinstance(x, int) and not isinstance(x, bool) for x in line_range)):
                        add("SECURITY_CITATION", f"security claim {cid} citation line_range malformed", cid)
                    else:
                        a, b = line_range
                        if not (1 <= a <= b <= len(lines)):
                            add("SECURITY_CITATION",
                                f"security claim {cid} citation range {a}-{b} outside {rel} (1-{len(lines)})", cid)
                    doc_status = clause_hash.doc_status(rel, text)
                    expected_status = DOC_STATUS_TO_CLAIM_STATUS.get(doc_status)
                    if status in ALLOWED_STATUS and expected_status and status != expected_status:
                        add("SECURITY_CLAIM_STATUS",
                            f"security claim {cid} status {status!r} does not match upstream document status "
                            f"{doc_status!r} (expected {expected_status!r})", cid)

        disp = c.get("disposition")
        if disp not in ALLOWED_DISPOSITION:
            add("SCHEMA", f"security claim {cid} invalid disposition {disp!r}", cid)
            continue

        if "notes" in c and not isinstance(c.get("notes"), str):
            add("SCHEMA", f"security claim {cid} notes must be a string", cid)
        support = c.get("supporting_property_ids", [])
        if not isinstance(support, list) or any(not isinstance(x, str) or not x for x in support):
            add("SCHEMA", f"security claim {cid} supporting_property_ids must be a list of property IDs", cid)
        else:
            if len(set(support)) != len(support):
                add("SCHEMA", f"security claim {cid} duplicate supporting_property_ids", cid)
            for pid in support:
                if pid not in prop_by_id:
                    add("DANGLING", f"security claim {cid} supporting property {pid} not found", cid)
                elif status == "active" and prop_by_id[pid].get("status") != "active":
                    add("UNSUPPORTED_CLAIM",
                        f"active security claim {cid} supporting property {pid} is not active", cid)

        has_tams = "tamarin_lemma_ids" in c
        has_inherit = "inherit_mls" in c
        has_reason = "reason" in c
        if disp == "tamarin":
            if has_inherit or has_reason:
                add("SCHEMA", f"security claim {cid} disposition tamarin must not carry inherit_mls/reason", cid)
            tids = c.get("tamarin_lemma_ids")
            if not _string_list(tids) or not tids:
                add("SECURITY_TAMARIN_LINKS", f"security claim {cid} tamarin disposition requires tamarin_lemma_ids", cid)
            else:
                if len(set(tids)) != len(tids):
                    add("SCHEMA", f"security claim {cid} duplicate tamarin_lemma_ids", cid)
                for tid in tids:
                    if lemma_claims and tid not in lemma_claims:
                        add("SECURITY_TAMARIN_LINKS", f"security claim {cid} references unknown tamarin lemma {tid}", cid)
                    claimed_lem_refs.setdefault(tid, set()).add(cid)
                    if lemma_claims and tid in lemma_claims and cid not in lemma_claims[tid]:
                        add("SECURITY_TAMARIN_LINKS",
                            f"tamarin lemma {tid} claim_ids does not list security claim {cid}", cid)
        elif disp == "inherit-mls":
            if has_tams or has_reason:
                add("SCHEMA", f"security claim {cid} disposition inherit-mls must not carry tamarin_lemma_ids/reason", cid)
            inh = c.get("inherit_mls")
            if not isinstance(inh, dict):
                add("SECURITY_INHERIT_EVIDENCE", f"security claim {cid} inherit-mls missing inherit_mls block", cid)
            else:
                if not _nonempty_str(inh.get("result")):
                    add("SECURITY_INHERIT_EVIDENCE", f"security claim {cid} inherit_mls.result missing/empty", cid)
                ev = inh.get("mls_use_evidence")
                if not isinstance(ev, dict):
                    add("SECURITY_INHERIT_EVIDENCE", f"security claim {cid} inherit_mls.mls_use_evidence missing", cid)
                else:
                    pids = ev.get("property_ids")
                    if not isinstance(pids, list) or not pids or not all(isinstance(x, str) and x for x in pids):
                        add("SECURITY_INHERIT_EVIDENCE",
                            f"security claim {cid} inherit_mls requires non-empty property_ids", cid)
                    else:
                        if len(set(pids)) != len(pids):
                            add("SCHEMA", f"security claim {cid} duplicate mls_use_evidence.property_ids", cid)
                        for pid in pids:
                            if pid not in prop_by_id:
                                add("SECURITY_INHERIT_EVIDENCE",
                                    f"security claim {cid} inherit_mls evidence property {pid} not found", cid)
                    tids = ev.get("tamarin_lemma_ids", [])
                    if not isinstance(tids, list) or any(not isinstance(x, str) or not x for x in tids):
                        add("SCHEMA", f"security claim {cid} inherit_mls tamarin_lemma_ids must be a list", cid)
                    else:
                        if len(set(tids)) != len(tids):
                            add("SCHEMA", f"security claim {cid} duplicate inherit_mls tamarin_lemma_ids", cid)
                        for tid in tids:
                            if lemma_claims and tid not in lemma_claims:
                                add("SECURITY_TAMARIN_LINKS",
                                    f"security claim {cid} inherit_mls references unknown tamarin lemma {tid}", cid)
                            claimed_lem_refs.setdefault(tid, set()).add(cid)
                            if lemma_claims and tid in lemma_claims and cid not in lemma_claims[tid]:
                                add("SECURITY_TAMARIN_LINKS",
                                    f"tamarin lemma {tid} claim_ids does not list security claim {cid}", cid)
        else:  # out-of-scope
            if has_tams or has_inherit:
                add("SCHEMA", f"security claim {cid} disposition out-of-scope must not carry tamarin/inherit evidence", cid)
            if not _nonempty_str(c.get("reason")):
                add("SECURITY_OUT_OF_SCOPE", f"security claim {cid} out-of-scope requires a non-empty reason", cid)

    # Registry bidirectional consistency: every registered lemma must be cited
    # by at least one dispositioned claim, and every listed claim_id must exist
    # and reference the lemma.
    for tid, listed in sorted(lemma_claims.items()):
        if tid not in claimed_lem_refs:
            add("SECURITY_TAMARIN_LINKS",
                f"registered tamarin lemma {tid} is not referenced by any security claim", tid)
        for cid in listed:
            if cid not in seen:
                add("SECURITY_TAMARIN_LINKS",
                    f"tamarin lemma {tid} claim_ids lists unknown security claim {cid}", tid)
            elif cid not in claimed_lem_refs.get(tid, set()):
                add("SECURITY_TAMARIN_LINKS",
                    f"tamarin lemma {tid} claim_ids lists {cid} but that claim does not reference {tid}", tid)
    return errors
