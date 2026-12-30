#!/usr/bin/env python3
"""Validate clause hashes/anchors and normative clause accounting."""
from __future__ import annotations
import sys
from formal_common import FORMAL, read_yaml
from clause_hash import extract_clauses

def main():
    cp = FORMAL / 'claims' / 'clauses.yaml'
    if not cp.exists():
        print('ERROR: claims/clauses.yaml missing; run generate_registries.py', file=sys.stderr)
        return 1
    reg = {c['ref']: c for c in read_yaml(cp).get('clauses', [])}
    current = extract_clauses()
    errors = []
    norm_count = 0
    for c in current:
        if c['ref'] not in reg:
            errors.append(f'missing clause entry: {c["ref"]}')
            continue
        entry = reg[c['ref']]
        for k in ('path', 'anchor', 'heading', 'status', 'sha256', 'must_count'):
            if entry.get(k) != c.get(k):
                errors.append(f'clause drift {c["ref"]}: field {k} {entry.get(k)!r} != {c.get(k)!r}')
        if c['status'] == 'normative':
            norm_count += 1
            if entry.get('disposition') not in ('mapped', 'uncovered'):
                errors.append(f'normative clause without mapped/uncovered disposition: {c["ref"]}')
            if entry.get('disposition') == 'uncovered':
                for f in ('reason', 'owner', 'blocker'):
                    if not entry.get(f):
                        errors.append(f'uncovered clause missing {f}: {c["ref"]}')
            elif entry.get('disposition') == 'mapped' and not entry.get('claims'):
                errors.append(f'mapped clause has no claims: {c["ref"]}')
    stale = set(reg) - {c['ref'] for c in current}
    for ref in sorted(stale):
        errors.append(f'stale clause entry: {ref}')
    # Verify claims referenced by mapped clauses exist.
    from formal_common import load_claims
    ids = {c['id'] for c in load_claims()}
    for ref, entry in reg.items():
        for cid in entry.get('claims', []):
            if cid not in ids:
                errors.append(f'clause {ref} references unknown claim {cid}')
    if errors:
        for e in errors[:50]:
            print('ERROR:', e, file=sys.stderr)
        print(f'{len(errors)} clause validation error(s)', file=sys.stderr)
        return 1
    mapped = sum(1 for c in reg.values() if c.get('disposition') == 'mapped')
    uncovered = sum(1 for c in reg.values() if c.get('disposition') == 'uncovered')
    draft = sum(1 for c in reg.values() if c.get('status') == 'draft')
    nonnorm = sum(1 for c in reg.values() if c.get('status') == 'non-normative')
    print(f'clauses validated: total={len(reg)} normative={norm_count} mapped={mapped} uncovered={uncovered} draft={draft} non-normative={nonnorm}')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
