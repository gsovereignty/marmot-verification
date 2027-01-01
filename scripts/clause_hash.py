#!/usr/bin/env python3
"""Extract normative clauses and hash each heading-delimited clause section.

A clause is a Markdown heading section whose body contains at least one
BCP 14 keyword in its uppercase form (MUST, MUST NOT, REQUIRED, SHALL,
SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL). Matching is
case-sensitive: upstream's only keyword statement lists the uppercase forms
(spec-source/features/agents-in-chats.md L59), so lowercase "must"/"may" is
prose. A section with only SHOULD/MAY keywords is a clause too; there is no
MUST gate. `must_count`/`must_line_numbers` count MUST / MUST NOT lines only.
Clause references have the form path#anchor@sha256:<full sha256>.

Document status (`doc_status`):
  * "non-normative" anywhere in the Status line wins over every other word, so
    "Status: non-normative; draft for maintainer security review." is
    non-normative, not draft. Non-normative documents yield no normative or
    draft obligations (scripts/spec_registry.py excludes them).
  * otherwise "draft" -> draft, "adopted" -> normative, "retired ... supported"
    -> normative, anything else (or no Status line) -> non-normative.
  * changes.md is a changelog that restates other documents' rules; it is not
    a candidate document at all.
"""
from __future__ import annotations
import argparse, hashlib, json, re, sys
from pathlib import Path
from formal_common import ROOT, FORMAL, SPEC_SOURCE, sha256_bytes, write_yaml, read_yaml

INCLUDE_DIRS = ['foundation', 'protocol-core', 'app-components', 'transports', 'features']
# changes.md (changelog) is deliberately excluded.
ROOT_DOCS = ['README.md', 'principles.md', 'layout.md', 'security-considerations.md']
MUST_RE = re.compile(r'\bMUST(?: NOT)?\b')
KEYWORD_RE = re.compile(r'\b(?:MUST NOT|MUST|REQUIRED|SHALL NOT|SHALL|SHOULD NOT|SHOULD|RECOMMENDED|MAY|OPTIONAL)\b')
HEADING_RE = re.compile(r'^(#{1,6})\s+(.*?)\s*#*\s*$')

def slugify(text: str) -> str:
    s = text.strip().lower()
    s = re.sub(r'[^a-z0-9 _-]', '', s)
    s = s.replace(' ', '-')
    s = re.sub(r'-+', '-', s).strip('-')
    return s

def doc_status(rel: str, text: str) -> str:
    rel = rel.replace('\\', '/')
    name = Path(rel).name
    if name in ('AGENTS.md', 'CLAUDE.md'):
        return 'non-normative'
    if rel.startswith('ideas/'):
        return 'non-normative'
    head = '\n'.join(text.splitlines()[:30])
    m = re.search(r'(?im)^Status:\s*(.+)$', head)
    if not m:
        return 'non-normative'
    st = m.group(1).strip().lower()
    # Non-normative wins: "non-normative; draft for ... review" is not a draft
    # of normative text.
    if 'non-normative' in st:
        return 'non-normative'
    # A status that adopts one version and drafts another is normative at the
    # document level; spec_registry.MIXED_STATUS_DOCS splits it per section
    # (ADR-011).
    if 'adopted' in st and 'draft' in st:
        return 'normative'
    if 'draft' in st:
        return 'draft'
    if st.startswith('adopted'):
        return 'normative'
    # Retired ready-to-use previews remain normative for existing groups that
    # still require them; the upstream text explicitly keeps these rules active.
    if st.startswith('retired') and 'supported' in st:
        return 'normative'
    return 'non-normative'

def candidate_files():
    files = []
    for d in INCLUDE_DIRS:
        base = SPEC_SOURCE / d
        if base.exists():
            for p in sorted(base.glob('*.md')):
                if p.name in ('AGENTS.md', 'CLAUDE.md'):
                    continue
                files.append(p)
    for name in ROOT_DOCS:
        p = SPEC_SOURCE / name
        if p.exists():
            files.append(p)
    return files

def extract_clauses():
    clauses = []
    for p in candidate_files():
        rel = str(p.relative_to(SPEC_SOURCE)).replace('\\', '/')
        text = p.read_text(encoding='utf-8')
        lines = text.splitlines()
        status = doc_status(rel, text)
        headings = []
        for idx, line in enumerate(lines):
            m = HEADING_RE.match(line)
            if m:
                headings.append((idx, len(m.group(1)), m.group(2).strip()))
        slug_counts = {}
        for hpos, (line_idx, level, title) in enumerate(headings):
            end = headings[hpos + 1][0] if hpos + 1 < len(headings) else len(lines)
            body_lines = lines[line_idx + 1:end]
            must_pairs = [(line_idx + 1 + i + 1, l.strip()) for i, l in enumerate(body_lines) if MUST_RE.search(l)]
            keyword_lines = [line_idx + 1 + i + 1 for i, l in enumerate(body_lines) if KEYWORD_RE.search(l)]
            if not keyword_lines:
                continue
            base = slugify(title) or 'section'
            n = slug_counts.get(base, 0)
            slug_counts[base] = n + 1
            anchor = base if n == 0 else f'{base}-{n}'
            clause_text = lines[line_idx] + '\n' + '\n'.join(body_lines)
            norm = '\n'.join(x.rstrip() for x in clause_text.splitlines()).strip()
            digest = sha256_bytes(norm.encode('utf-8'))
            clauses.append({
                'ref': f'{rel}#{anchor}@sha256:{digest}',
                'path': rel,
                'anchor': anchor,
                'heading': title,
                'status': status,
                'sha256': digest,
                'must_count': len(must_pairs),
                'must_line_numbers': [ln for ln, _ in must_pairs],
                'keyword_count': len(keyword_lines),
            })
    return clauses

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--json', action='store_true')
    ap.add_argument('--write', action='store_true')
    ap.add_argument('--path', help='filter clauses by path prefix')
    ap.add_argument('--anchor', help='filter clauses by anchor')
    args = ap.parse_args()
    clauses = extract_clauses()
    if args.path:
        clauses = [c for c in clauses if c['path'].startswith(args.path)]
    if args.anchor:
        clauses = [c for c in clauses if c['anchor'] == args.anchor]
    if args.json:
        print(json.dumps(clauses, indent=2))
    elif args.write:
        existing = {}
        cp = FORMAL / 'claims' / 'clauses.yaml'
        if cp.exists():
            old = read_yaml(cp)
            existing = {c['ref']: c for c in old.get('clauses', [])}
        out = []
        for c in clauses:
            old = existing.get(c['ref'], {})
            c = dict(c)
            c['claims'] = old.get('claims', [])
            c['disposition'] = old.get('disposition', 'mapped' if c['claims'] else 'uncovered')
            out.append(c)
        write_yaml(cp, {'schema_version': 1, 'generated_by': 'scripts/clause_hash.py --write', 'clauses': out})
        print(f'wrote {len(out)} clauses to {cp}')
    else:
        for c in clauses:
            print(f"{c['status']:13s} {c['ref']} ({c['must_count']} MUST lines, {c['keyword_count']} keyword lines)")
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
