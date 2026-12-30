#!/usr/bin/env python3
"""Generate clauses.yaml and scenarios.yaml from docs + claim register."""
from __future__ import annotations
import re
from pathlib import Path
from formal_common import ROOT, FORMAL, SPEC_SOURCE, load_claims, read_yaml, write_yaml
from clause_hash import extract_clauses

OWNERS = {
    'protocol-core': 'protocol-core-owner',
    'foundation': 'foundation-owner',
    'app-components': 'components-owner',
    'transports': 'transport-owner',
    'features': 'feature-owner',
}

def owner_for(path):
    return OWNERS.get(path.split('/')[0], 'formal-lead')

def main():
    clauses = extract_clauses()
    claims = load_claims()
    claims_by_ref = {}
    for c in claims:
        for ref in c.get('owning_clauses', []):
            claims_by_ref.setdefault(ref, []).append(c['id'])
    out_clauses = []
    for c in clauses:
        ref = c['ref']
        mapped = sorted(set(claims_by_ref.get(ref, [])))
        entry = dict(c)
        entry['claims'] = mapped
        if mapped:
            entry['disposition'] = 'mapped'
        elif c['status'] == 'normative':
            entry['disposition'] = 'uncovered'
            entry['reason'] = 'Normative clause not modeled in active v1 slices; retained as explicit uncovered obligation.'
            entry['owner'] = owner_for(c['path'])
            entry['blocker'] = 'M5 coverage audit / owning surface review'
        else:
            entry['disposition'] = c['status']  # draft or non-normative marker
        out_clauses.append(entry)
    write_yaml(FORMAL / 'claims' / 'clauses.yaml', {
        'schema_version': 1,
        'generated_by': 'scripts/generate_registries.py',
        'clauses': out_clauses,
    })

    # SC scenarios: parse the 83 active SC headings and their baseline verification status.
    sec = (SPEC_SOURCE / 'security-considerations.md').read_text(encoding='utf-8')
    parts = re.split(r'(?m)^### (SC-\d{3})\.\s*(.*)$', sec)
    scenarios = []
    for i in range(1, len(parts), 3):
        sid = parts[i]
        title = parts[i + 1].strip()
        body = parts[i + 2]
        m = re.search(r'\*\*Verification status:\*\*\s*([^—\n]+)', body)
        status = m.group(1).strip() if m else 'Unverified'
        mapped = sorted({c['id'] for c in claims if sid in c.get('threat_refs', [])})
        entry = {
            'id': sid,
            'title': title,
            'baseline_status': status,
            'status_preserved': True,
            'claims': mapped,
        }
        if mapped:
            entry['disposition'] = 'mapped'
        else:
            entry['disposition'] = 'uncovered'
            entry['reason'] = 'No completed evidence upgrade; baseline status preserved.'
            entry['owner'] = 'security-reviewer'
            entry['blocker'] = 'M5 coverage audit / independent evidence required'
        scenarios.append(entry)
    write_yaml(FORMAL / 'claims' / 'scenarios.yaml', {
        'schema_version': 1,
        'generated_by': 'scripts/generate_registries.py',
        'baseline_counts': {'total': len(scenarios),
            'Unverified': sum(1 for s in scenarios if s['baseline_status'] == 'Unverified'),
            'External assumption': sum(1 for s in scenarios if s['baseline_status'] == 'External assumption')},
        'scenarios': scenarios,
    })
    print(f'generated {len(out_clauses)} clauses and {len(scenarios)} SC scenarios')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
