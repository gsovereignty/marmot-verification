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
* Mapping rules in spec/obligations-review.yaml are word-bounded,
  case-sensitive regexes; a mapped obligation is a heuristic candidate
  (`reviewed: false`, `assurance_counted: false`), never assurance.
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
    for idx, (start, level, title) in enumerate(headings):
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
    review = load_review()
    property_ids = load_property_ids()
    rules = []
    for rule in review.get("rules", []):
        rules.append({
            "path_re": re.compile(rule["path_regex"]),
            "sentence_re": re.compile(rule["sentence_regex"]),
            "property_ids": list(rule["property_ids"]),
            "max_matches": int(rule.get("max_matches", 1)),
            "matched_sentences": [],
        })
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
            idx = 0
            for block in blocks_from_section(body_section):
                for sent in sentences_from_block(block):
                    modal_matches = list(MODAL_RE.finditer(sent["text"]))
                    if not modal_matches:
                        continue
                    idx += 1
                    matched_props = set()
                    matched_rule_indices = []
                    for ridx, rule in enumerate(rules):
                        if rule["path_re"].search(doc_path) and rule["sentence_re"].search(sent["text"]):
                            matched_props.update(rule["property_ids"])
                            rule["matched_sentences"].append(f"{doc_path}@L{sent['start_line']}")
                            matched_rule_indices.append(ridx)
                    unknown = matched_props - property_ids
                    if unknown:
                        raise ValueError(f"review maps unknown properties {sorted(unknown)} on {doc_path}")
                    matched = sorted(matched_props)
                    # Draft-document obligations are never counted as mapped
                    # coverage or active assurance; keep candidate property ids
                    # only as a non-authoritative hint inside the uncovered block.
                    is_draft = status == "draft"
                    if is_draft:
                        mapped = []
                        disposition = "uncovered"
                    else:
                        mapped = matched
                        disposition = "mapped" if mapped else "uncovered"
                    modalities = [MODALITY_CLASS[x.group(1)] for x in modal_matches]
                    sentence_id = (
                        f"{doc_path}#{section['anchor']}@L{sent['start_line']}-L{sent['end_line']}/{idx}"
                    )
                    if disposition == "mapped":
                        uncovered = None
                        mapping = {
                            "method": "keyword-regex",
                            "rule_indices": matched_rule_indices,
                            "reviewed": False,
                            "review_status": "heuristic-unreviewed",
                            "assurance_counted": False,
                        }
                    else:
                        if is_draft:
                            uncovered = {
                                "reason": "Draft-document obligation is not counted as mapped coverage or active normative assurance.",
                                "owner": f"{doc_path.split('/')[0]}-owner",
                                "blocker": "draft feature requires promotion to adopted plus dedicated executable model/property review",
                                "expiry": review["default_uncovered"]["expiry"],
                                "candidate_property_ids": matched,
                            }
                        else:
                            uncovered = {
                                "reason": review["default_uncovered"]["reason"],
                                "owner": f"{doc_path.split('/')[0]}-owner",
                                "blocker": review["default_uncovered"]["blocker"],
                                "expiry": review["default_uncovered"]["expiry"],
                            }
                        mapping = {
                            "method": "keyword-regex" if matched_rule_indices else None,
                            "rule_indices": matched_rule_indices,
                            "reviewed": False,
                            "review_status": "unmapped" if not matched_rule_indices else "draft-excluded",
                            "assurance_counted": False,
                        }
                    for k, m in enumerate(modal_matches, start=1):
                        before = sent["text"][:m.start()].strip()
                        record = {
                            "obligation_id": sentence_id if k == 1 else f"{sentence_id}.{k}",
                            "sentence_id": sentence_id,
                            "source": {
                                "path": doc_path,
                                "anchor": section["anchor"],
                                "clause_sha256": section["sha256"],
                                "line_range": [sent["start_line"], sent["end_line"]],
                                "sentence_sha256": sha256_text(sent["text"]),
                            },
                            "modality": MODALITY_CLASS[m.group(1)],
                            "keyword": m.group(1),
                            "modal_index": k,
                            "modalities": modalities,
                            "modal_count": len(modalities),
                            "subject": before[-120:] if before else section["anchor"],
                            "condition": "",
                            "requirement": sent["text"],
                            "status": status,
                            "disposition": disposition,
                            "property_ids": list(mapped),
                            "mapping": dict(mapping, rule_indices=list(mapping["rule_indices"])),
                            "uncovered": dict(uncovered) if uncovered else None,
                            "updated_at": "2026-12-30",
                        }
                        obligations.append(record)
    # A mapping rule must hit the sentence(s) it was written for and nothing else.
    for ridx, rule in enumerate(rules):
        n = len(rule["matched_sentences"])
        if n == 0 or n > rule["max_matches"]:
            raise ValueError(
                f"obligations-review rule {ridx} ({rule['sentence_re'].pattern!r}) matches {n} sentences "
                f"{rule['matched_sentences'][:5]}; expected 1..{rule['max_matches']}"
            )
    obligations.sort(key=lambda o: (o["source"]["path"], o["source"]["line_range"][0], o["obligation_id"]))
    return obligations, review


def compute_ownership(obligations, properties_data, claims_data):
    prop_owner = {}
    for ob in obligations:
        for pid in ob.get("property_ids", []):
            prop_owner.setdefault(pid, []).append(ob["obligation_id"])
    for prop in properties_data["properties"]:
        prop["owning_obligation_ids"] = sorted(set(prop_owner.get(prop["property_id"], [])))
    for claim in claims_data["claims"]:
        cprops = set(claim.get("property_ids", []))
        owned = []
        for ob in obligations:
            if ob["disposition"] == "mapped" and ob.get("property_ids"):
                if set(ob["property_ids"]).issubset(cprops):
                    owned.append(ob["obligation_id"])
        claim["obligation_ids"] = sorted(set(owned))
    return properties_data, claims_data
