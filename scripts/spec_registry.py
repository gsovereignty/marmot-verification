#!/usr/bin/env python3
"""Deterministic obligation extraction shared by generator and validators.

Rules (each is a deliberate, documented choice):

* Keywords. Only the uppercase BCP 14 forms are normative keywords: MUST,
  MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY,
  OPTIONAL. Matching is case-sensitive; upstream's only keyword statement lists
  uppercase forms (spec-source/features/agents-in-chats.md L59). Lowercase
  "must"/"should"/"may" is prose and yields nothing.
* One obligation per keyword occurrence. A sentence with n keywords yields n
  obligations. The first keeps the sentence id `path#anchor@La-Lb/i`; the k-th
  (k >= 2) is `path#anchor@La-Lb/i.k`. `modality` is the RFC 2119 class of that
  occurrence (REQUIRED/SHALL -> MUST, SHALL NOT -> MUST NOT, RECOMMENDED ->
  SHOULD, OPTIONAL -> MAY) and `keyword` is the word as written. All
  occurrences of one sentence share its text and its mapping.
* Documents. The candidate set and status come straight from the documents
  (clause_hash.candidate_files / doc_status), not from claims/clauses.yaml, so
  a document needs no MUST line to be included. Non-normative documents
  (including "Status: non-normative; draft ...") are excluded entirely: they
  produce neither normative nor draft obligations and are not counted.
  changes.md (a changelog) is not a candidate document.
* Declarative rule gap (decisions/ADR-007-declarative-obligation-extraction.md).
  Upstream also states mandatory rules without a BCP-14 keyword: "is
  invalid", "is rejected", imperative "Reject ...", numbered-step verbs and
  table rows. Sentences with no uppercase keyword that match DECLARATIVE_RE
  yield one obligation with modality `DECLARATIVE` (keyword null). They do
  not shift existing modal-sentence ids: modal sentences keep the section
  counter 1..K, declarative sentences are numbered after them (K+1..), so
  triage records keyed by existing obligation ids stay valid.
* Property ownership comes only from explicit triage records in
  spec/obligations-triage.yaml (property_ids on verified records). The old
  phrase-rule file spec/obligations-review.yaml is retired and no longer read
  by extraction (ADR-009).
"""
from __future__ import annotations
import hashlib, re, subprocess
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[1]
FORMAL = ROOT
SPEC = FORMAL / "spec"
SPEC_SOURCE = ROOT / "spec-source"
UPSTREAM_SPEC_URL = "https://github.com/marmot-protocol/marmot.git"
DISPOSITIONS = ("verified", "tested", "inherited", "out-of-scope", "uncovered")
TRIAGE_CLASSES = ("state-machine", "crypto", "encoding", "interop", "advisory", "meta")
TRIAGE_FILE = SPEC / "obligations-triage.yaml"


def submodule_spec_url(root: Path = ROOT):
    cp = subprocess.run(
        ["git", "config", "-f", str(Path(root) / ".gitmodules"), "--get", "submodule.spec-source.url"],
        cwd=str(root), capture_output=True, text=True, timeout=15,
    )
    return cp.stdout.strip() if cp.returncode == 0 else None


def pinned_spec_source_commit(root: Path = ROOT) -> str:
    """Return the exact commit pinned by the spec-source gitlink in the git index."""
    cp = subprocess.run(
        ["git", "ls-files", "--stage", "--", "spec-source"],
        cwd=str(root), capture_output=True, text=True, timeout=15,
    )
    if cp.returncode != 0:
        raise RuntimeError("git ls-files failed: " + cp.stderr.strip())
    for line in cp.stdout.splitlines():
        meta, _, path = line.partition("\t")
        parts = meta.split()
        if path == "spec-source" and len(parts) == 3 and parts[0] == "160000" and parts[2] == "0":
            commit = parts[1]
            if re.fullmatch(r"[0-9a-f]{40}", commit):
                return commit
    raise RuntimeError("spec-source gitlink not found in git index; run git submodule update --init --recursive")
# Case-sensitive on purpose (see module docstring). Longer alternatives first.
MODAL_RE = re.compile(r"\b(MUST NOT|MUST|REQUIRED|SHALL NOT|SHALL|SHOULD NOT|SHOULD|RECOMMENDED|MAY|OPTIONAL)\b")
# Keywordless mandatory rules (documented gap; ADR-007). Only applied to
# sentences with no uppercase modal keyword above.
DECLARATIVE_RE = re.compile(
    r"\b(?:is|are|be|been|becomes?|remains?|makes?|make)\s+"
    r"(?:invalid|rejected|required|forbidden|prohibited|refused|ignored|unreadable)\b"
    r"|\breject(?:s|ed)?\b"
    r"|\bRequire\b",
    re.I,
)
MODALITY_CLASS = {
    "MUST": "MUST", "REQUIRED": "MUST", "SHALL": "MUST",
    "MUST NOT": "MUST NOT", "SHALL NOT": "MUST NOT",
    "SHOULD": "SHOULD", "RECOMMENDED": "SHOULD",
    "SHOULD NOT": "SHOULD NOT",
    "MAY": "MAY", "OPTIONAL": "MAY",
}
HEADING_RE = re.compile(r"^(#{1,6})\s+(.*?)\s*$")
FENCE_RE = re.compile(r"^\s*```")
BULLET_RE = re.compile(r"^\s*(?:[-*+]|\d+\.)\s+")
TABLE_RE = re.compile(r"^\s*\|")
NUMBERED_RE = re.compile(r"^\s*\d+\.\s+")
TABLE_SEPARATOR_RE = re.compile(r"^\s*\|[\s:|-]+\|\s*$")
# Documents whose Status line adopts one version and drafts another. For these
# the status is decided per section and per sentence (ADR-011), not per file.
MIXED_STATUS_DOCS = {
    "features/push-notifications.md": {
        "draft_heading_re": re.compile(r"\bdraft\b|\bv2\b|marmot-push-v2", re.I),
        "adopted_heading_re": re.compile(r"\badopted\b|marmot-push-v1", re.I),
        "draft_sentence_re": re.compile(r"marmot-push-v2|\bv2\b|V2\b", re.I),
        "adopted_sentence_re": re.compile(r"marmot-push-v1|\bv1\b", re.I),
    },
}


def mixed_status(doc_path: str, heading_chain: list, sentence: str) -> str:
    """Status of one sentence in a mixed-status document.

    The nearest enclosing heading that names a version decides. In a section
    that names none, a sentence that names only the draft version is draft.
    Everything else is normative.
    """
    rule = MIXED_STATUS_DOCS[doc_path]
    for title in reversed(heading_chain):
        if rule["adopted_heading_re"].search(title):
            return "normative"
        if rule["draft_heading_re"].search(title):
            return "draft"
    if rule["draft_sentence_re"].search(sentence) and not rule["adopted_sentence_re"].search(sentence):
        return "draft"
    return "normative"


def sha256_text(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def slugify(text: str) -> str:
    text = re.sub(r"`([^`]*)`", r"\1", text)
    text = re.sub(r"[^A-Za-z0-9]+", "-", text.strip().lower()).strip("-")
    return text or "section"


def load_review():
    return yaml.safe_load((SPEC / "obligations-review.yaml").read_text())


def load_property_ids():
    data = yaml.safe_load((SPEC / "properties.yaml").read_text())
    return {p["property_id"] for p in data["properties"]}


def load_triage():
    """Hand-maintained triage decisions keyed by obligation_id.

    Each record is bound to the extracted sentence_sha256 so a decision goes
    stale when the upstream sentence changes. Returns (decisions, meta).
    """
    if not TRIAGE_FILE.exists():
        return {}, {}
    data = yaml.safe_load(TRIAGE_FILE.read_text(encoding="utf-8")) or {}
    decisions = data.get("decisions") or {}
    if not isinstance(decisions, dict):
        raise ValueError("spec/obligations-triage.yaml: decisions must be a mapping keyed by obligation_id")
    return decisions, {
        "schema_version": data.get("schema_version"),
        "reviewer": data.get("default_reviewer"),
        "reviewed_at": data.get("default_reviewed_at"),
        "uncovered_default": data.get("uncovered_default") or {},
    }


def document_statuses():
    """(path, status) for every candidate upstream document, read from the documents themselves."""
    import clause_hash
    out = []
    for p in clause_hash.candidate_files():
        rel = str(p.relative_to(SPEC_SOURCE)).replace("\\", "/")
        out.append((rel, clause_hash.doc_status(rel, p.read_text(encoding="utf-8"))))
    return sorted(out)


def normative_documents():
    """Documents that can carry obligations: status normative or draft.

    Non-normative documents are excluded (they yield no obligations at all).
    There is no keyword or MUST gate at document level.
    """
    return [(path, status) for path, status in document_statuses() if status in ("normative", "draft")]


def excluded_documents():
    return [path for path, status in document_statuses() if status == "non-normative"]


def parse_sections(text: str):
    lines = text.splitlines()
    headings = []
    for i, line in enumerate(lines):
        m = HEADING_RE.match(line)
        if m:
            headings.append((i, len(m.group(1)), m.group(2).strip()))
    seen = {}
    sections = []
    chain = []
    for idx, (start, level, title) in enumerate(headings):
        chain = [c for c in chain if c[0] < level] + [(level, title)]
        end = headings[idx + 1][0] if idx + 1 < len(headings) else len(lines)
        base_anchor = slugify(title)
        count = seen.get(base_anchor, 0) + 1
        seen[base_anchor] = count
        anchor = base_anchor if count == 1 else f"{base_anchor}-{count}"
        section_lines = lines[start:end]
        section_text = "\n".join(section_lines) + "\n"
        sections.append({
            "start_line": start + 1,
            "end_line": end,
            "title": title,
            "level": level,
            "anchor": anchor,
            "heading_chain": [t for _, t in chain],
            "sha256": sha256_text(section_text),
            "lines": section_lines,
        })
    return sections


def blocks_from_section(section):
    blocks = []
    current = []
    in_fence = False
    def flush():
        nonlocal current
        if current:
            blocks.append(current)
            current = []
    for offset, line in enumerate(section["lines"]):
        lineno = section["start_line"] + offset
        if FENCE_RE.match(line):
            # Keep the content lines inside fenced blocks (they carry normative
            # field rules in some upstream tables) but not the fence markers.
            flush()
            in_fence = not in_fence
            continue
        if HEADING_RE.match(line):
            flush()
            continue
        if not line.strip():
            flush()
            continue
        if BULLET_RE.match(line) or TABLE_RE.match(line):
            flush()
            current = [(lineno, line)]
        else:
            current.append((lineno, line))
    flush()
    return blocks


def sentences_from_block(block):
    # Join stripped lines with single spaces and retain line spans per character.
    parts = []
    spans = []
    pos = 0
    for lineno, raw in block:
        text = raw.strip()
        if not text:
            continue
        if parts:
            parts.append(" ")
            pos += 1
        start = pos
        parts.append(text)
        pos += len(text)
        spans.append((start, pos, lineno))
    joined = "".join(parts)
    spans.sort()
    def line_for(char_index, is_end=False):
        idx = char_index - 1 if is_end and char_index > 0 else char_index
        for s, e, ln in spans:
            if s <= idx < e:
                return ln
        for s, e, ln in reversed(spans):
            if idx >= e:
                return ln
        return spans[0][2] if spans else 0
    # Split on sentence boundary punctuation followed by whitespace.
    boundaries = [0]
    for m in re.finditer(r"[.!?](?:\s+)", joined):
        boundaries.append(m.end())
    boundaries.append(len(joined))
    result = []
    for a, b in zip(boundaries, boundaries[1:]):
        raw = joined[a:b]
        stripped = raw.strip()
        if not stripped:
            continue
        lead = len(raw) - len(raw.lstrip())
        start_char = a + lead
        end_char = a + len(raw.rstrip()) - 1
        result.append({
            "text": stripped,
            "start_line": line_for(start_char),
            "end_line": line_for(end_char, is_end=True),
        })
    return result


def extract_obligations():
    property_ids = load_property_ids()
    triage_decisions, triage_meta = load_triage()
    triage_seen = set()
    uncovered_default = triage_meta.get("uncovered_default") or {}
    for key in ("reason", "blocker", "expiry"):
        if not uncovered_default.get(key):
            raise ValueError(f"spec/obligations-triage.yaml missing uncovered_default.{key}")
    obligations = []
    for doc_path, status in normative_documents():
        path = SPEC_SOURCE / doc_path
        text = path.read_text(encoding="utf-8")
        sections = parse_sections(text)
        for section in sections:
            if not section["lines"]:
                continue
            body_text = "\n".join(section["lines"])
            # Only inspect content after a heading line for section body obligations.
            # Leading heading line itself cannot produce obligations.
            body_lines = section["lines"]
            if HEADING_RE.match(body_lines[0]):
                body_lines = body_lines[1:]
            # Build a pseudo-section with body-only lines and original numbering.
            body_section = dict(section)
            body_section["lines"] = body_lines
            body_section["start_line"] = section["start_line"] + 1
            sentences = []
            blocks = blocks_from_section(body_section)
            for bi, block in enumerate(blocks):
                first = block[0][1]
                if TABLE_RE.match(first):
                    # A table data row is one unit. Header and separator rows
                    # carry no rule.
                    is_sep = bool(TABLE_SEPARATOR_RE.match(first))
                    is_header = (bi + 1 < len(blocks)
                                 and bool(TABLE_SEPARATOR_RE.match(blocks[bi + 1][0][1])))
                    block_sents = sentences_from_block(block)
                    kind = "table-skip" if (is_sep or is_header) else "table-row"
                    if kind == "table-row" and block_sents and not any(
                            MODAL_RE.search(x["text"]) or DECLARATIVE_RE.search(x["text"])
                            for x in block_sents):
                        joined = " ".join(l.strip() for _, l in block)
                        block_sents = block_sents + [{
                            "text": joined, "start_line": block[0][0], "end_line": block[-1][0],
                            "structural": "table-row"}]
                    sentences.extend(block_sents)
                else:
                    block_sents = sentences_from_block(block)
                    if NUMBERED_RE.match(first):
                        for x in block_sents:
                            # The list marker itself ("3.") splits off as its own
                            # sentence; it is not a rule.
                            if not re.fullmatch(r"\d+\.", x["text"]):
                                x["structural"] = "numbered-step"
                    sentences.extend(block_sents)
            modal_sentences = [s for s in sentences if MODAL_RE.search(s["text"])]
            kw_count = len(modal_sentences)
            # Structural obligations are numbered after modal and declarative ones
            # so the ids of existing obligations do not move.
            decl_count = len([s for s in sentences if not s.get("structural") == "table-row"
                              and not MODAL_RE.search(s["text"]) and DECLARATIVE_RE.search(s["text"])])
            kw_idx = 0
            decl_idx = 0
            struct_idx = 0
            for sent in sentences:
                if sent.get("structural") == "table-row":
                    struct_idx += 1
                    idx = kw_count + decl_count + struct_idx
                    occurrences = [{"k": 1, "keyword": None, "modality": "STRUCTURAL", "start": 0}]
                    modalities = ["STRUCTURAL"]
                    modal_matches = None
                else:
                    modal_matches = list(MODAL_RE.finditer(sent["text"]))
                if modal_matches is None:
                    pass
                elif modal_matches:
                    kw_idx += 1
                    idx = kw_idx
                    occurrences = [
                        {"k": k, "keyword": mm.group(1), "modality": MODALITY_CLASS[mm.group(1)],
                         "start": mm.start()}
                        for k, mm in enumerate(modal_matches, start=1)
                    ]
                    modalities = [occ["modality"] for occ in occurrences]
                elif DECLARATIVE_RE.search(sent["text"]):
                    decl_idx += 1
                    idx = kw_count + decl_idx
                    occurrences = [{"k": 1, "keyword": None, "modality": "DECLARATIVE", "start": 0}]
                    modalities = ["DECLARATIVE"]
                elif sent.get("structural") == "numbered-step":
                    struct_idx += 1
                    idx = kw_count + decl_count + struct_idx
                    occurrences = [{"k": 1, "keyword": None, "modality": "STRUCTURAL", "start": 0}]
                    modalities = ["STRUCTURAL"]
                else:
                    continue
                # Mapping candidates now live only in the explicit triage records;
                # the retired obligations-review.yaml is not consulted.
                matched = []
                ob_status = status
                if doc_path in MIXED_STATUS_DOCS:
                    ob_status = mixed_status(doc_path, section.get("heading_chain") or [], sent["text"])
                is_draft = ob_status == "draft"
                sentence_id = (
                    f"{doc_path}#{section['anchor']}@L{sent['start_line']}-L{sent['end_line']}/{idx}"
                )
                sent_sha = sha256_text(sent["text"])
                for occ in occurrences:
                    k = occ["k"]
                    before = sent["text"][:occ["start"]].strip()
                    oid = sentence_id if k == 1 else f"{sentence_id}.{k}"
                    src = {
                        "path": doc_path,
                        "anchor": section["anchor"],
                        "clause_sha256": section["sha256"],
                        "line_range": [sent["start_line"], sent["end_line"]],
                        "sentence_sha256": sent_sha,
                    }
                    if is_draft:
                        disposition = "uncovered"
                        triage_class = None
                        verified_props = []
                        inherited_from = None
                        disposition_reason = None
                        conformance_case_ids = []
                        reviewed = False
                        agent_checked = False
                        reviewer = None
                        reviewed_at = None
                        triage_status = "draft-excluded"
                    else:
                        dec = triage_decisions.get(oid)
                        if dec is not None:
                            triage_seen.add(oid)
                            if dec.get("sentence_sha256") != sent_sha:
                                raise ValueError(
                                    f"stale triage record for {oid}: sentence_sha256 mismatch "
                                    f"(decision {dec.get('sentence_sha256')!r} != extracted {sent_sha!r})")
                            disposition = dec.get("disposition")
                            if disposition not in DISPOSITIONS:
                                raise ValueError(f"triage record {oid} has invalid disposition {disposition!r}")
                            triage_class = dec.get("triage_class")
                            if triage_class not in TRIAGE_CLASSES:
                                raise ValueError(f"triage record {oid} has invalid triage_class {triage_class!r}")
                            verified_props = list(dec.get("property_ids") or []) if disposition == "verified" else []
                            unknown_p = set(verified_props) - property_ids
                            if unknown_p:
                                raise ValueError(f"triage record {oid} maps unknown properties {sorted(unknown_p)}")
                            inherited_from = dec.get("inherited_from")
                            disposition_reason = dec.get("reason")
                            conformance_case_ids = list(dec.get("conformance_case_ids") or []) if disposition == "tested" else []
                            reviewed = bool(dec.get("reviewed", False))
                            agent_checked = bool(dec.get("agent_checked", False))
                            reviewer = dec.get("reviewer") or triage_meta.get("reviewer")
                            reviewed_at = dec.get("reviewed_at") or triage_meta.get("reviewed_at")
                            triage_status = "triaged"
                        else:
                            disposition = "uncovered"
                            triage_class = None
                            verified_props = []
                            inherited_from = None
                            disposition_reason = uncovered_default["reason"]
                            conformance_case_ids = []
                            reviewed = False
                            agent_checked = False
                            reviewer = None
                            reviewed_at = None
                            triage_status = "untriaged"
                    if disposition == "uncovered":
                        if is_draft:
                            uncovered = {
                                "reason": "Draft-document obligation is not counted as mapped coverage or active normative assurance.",
                                "owner": f"{doc_path.split('/')[0]}-owner",
                                "blocker": "draft feature requires promotion to adopted plus dedicated executable model/property review",
                                "expiry": uncovered_default["expiry"],
                                "candidate_property_ids": matched,
                            }
                        else:
                            uncovered = {
                                "reason": disposition_reason or uncovered_default["reason"],
                                "owner": f"{doc_path.split('/')[0]}-owner",
                                "blocker": uncovered_default["blocker"],
                                "expiry": uncovered_default["expiry"],
                            }
                    else:
                        uncovered = None
                    record = {
                        "obligation_id": oid,
                        "sentence_id": sentence_id,
                        "source": src,
                        "modality": occ["modality"],
                        "keyword": occ["keyword"],
                        "modal_index": k,
                        "modalities": modalities,
                        "modal_count": len(modalities),
                        "subject": before[-120:] if before else section["anchor"],
                        "condition": "",
                        "requirement": sent["text"],
                        "status": ob_status,
                        "structural_kind": sent.get("structural"),
                        "disposition": disposition,
                        "triage_class": triage_class,
                        "triage_status": triage_status,
                        "reviewed": reviewed,
                        "agent_checked": agent_checked,
                        "reviewer": reviewer,
                        "reviewed_at": reviewed_at,
                        "property_ids": verified_props,
                        "conformance_case_ids": conformance_case_ids,
                        "inherited_from": inherited_from,
                        "reason": disposition_reason if disposition != "uncovered" else None,
                        "uncovered": uncovered,
                        "candidate_property_ids": matched if is_draft else None,
                        "updated_at": "2026-12-31",
                    }
                    obligations.append(record)
    unknown_triage = sorted(set(triage_decisions) - triage_seen)
    if unknown_triage:
        raise ValueError(f"triage records reference unknown obligation_ids: {unknown_triage[:5]}")
    obligations.sort(key=lambda o: (o["source"]["path"], o["source"]["line_range"][0], o["obligation_id"]))
    return obligations, triage_meta


def compute_ownership(obligations, properties_data, claims_data):
    prop_owner = {}
    for ob in obligations:
        if ob.get("disposition") != "verified":
            continue
        for pid in ob.get("property_ids", []):
            prop_owner.setdefault(pid, []).append(ob["obligation_id"])
    for prop in properties_data["properties"]:
        prop["owning_obligation_ids"] = sorted(set(prop_owner.get(prop["property_id"], [])))
    for claim in claims_data["claims"]:
        cprops = set(claim.get("property_ids", []))
        owned = []
        for ob in obligations:
            if ob.get("disposition") == "verified" and ob.get("property_ids"):
                if set(ob["property_ids"]).issubset(cprops):
                    owned.append(ob["obligation_id"])
        claim["obligation_ids"] = sorted(set(owned))
    return properties_data, claims_data
