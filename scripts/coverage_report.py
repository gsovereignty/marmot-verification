#!/usr/bin/env python3
"""Render coverage of normative clauses and all 83 SC scenarios."""
from __future__ import annotations
import argparse, datetime as dt, sys
from collections import Counter
from formal_common import FORMAL, load_claims, read_yaml

def build_report():
    clauses = read_yaml(FORMAL/'claims'/'clauses.yaml').get('clauses', []) if (FORMAL/'claims'/'clauses.yaml').exists() else []
    scenarios = read_yaml(FORMAL/'claims'/'scenarios.yaml').get('scenarios', []) if (FORMAL/'claims'/'scenarios.yaml').exists() else []
    claims = load_claims()
    norm = [c for c in clauses if c.get('status') == 'normative']
    mapped = [c for c in norm if c.get('disposition') == 'mapped']
    uncovered = [c for c in norm if c.get('disposition') == 'uncovered']
    sc_counts = Counter(s.get('baseline_status') for s in scenarios)
    sc_mapped = [s for s in scenarios if s.get('disposition') == 'mapped']
    lines = []
    lines.append('# Coverage report')
    lines.append('')
    lines.append(f'Generated: {dt.datetime.now(dt.timezone.utc).isoformat()}')
    lines.append('')
    lines.append('## Claim register')
    lines.append('')
    lines.append(f'- Claims: {len(claims)} (active: {sum(1 for c in claims if c.get("status")=="active")}; proposed/draft: {sum(1 for c in claims if c.get("status")!="active")})')
    lines.append(f'- Evidence classes: {dict(Counter(e.get("class") for c in claims for e in c.get("evidence", [])))}')
    lines.append('')
    lines.append('## Normative MUST clause coverage')
    lines.append('')
    lines.append(f'- Normative clauses (heading sections containing MUST/MUST NOT): {len(norm)}')
    lines.append(f'- Mapped to active/draft claims: {len(mapped)}')
    lines.append(f'- Explicit uncovered with reason/owner/blocker: {len(uncovered)}')
    lines.append(f'- Accounted: {len(mapped)+len(uncovered)} / {len(norm)} ({(100.0*(len(mapped)+len(uncovered))/len(norm) if norm else 100):.1f}%)')
    lines.append('')
    lines.append('## SC scenario coverage (all 83)')
    lines.append('')
    lines.append(f'- Total scenarios: {len(scenarios)}')
    lines.append(f'- Baseline statuses preserved: Unverified={sc_counts.get("Unverified",0)}, External assumption={sc_counts.get("External assumption",0)}')
    lines.append(f'- Mapped to claims: {len(sc_mapped)}')
    lines.append(f'- Explicit uncovered: {len(scenarios)-len(sc_mapped)}')
    lines.append('')
    lines.append('## Uncovered normative clause summary')
    lines.append('')
    by_path = Counter(c['path'] for c in uncovered)
    for path, n in sorted(by_path.items()):
        lines.append(f'- `{path}`: {n} uncovered normative section(s)')
    lines.append('')
    lines.append('## Non-claims')
    lines.append('')
    lines.append('Coverage is accounting, not assurance. Uncovered entries carry no assurance; bounded model evidence is limited to recorded bounds/contracts; implementation-tested evidence is not a proof; G7 privacy and computational/PQ security are not verified.')
    lines.append('')
    return '\n'.join(lines) + '\n'

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--write-report', action='store_true')
    args = ap.parse_args()
    text = build_report()
    if args.write_report:
        p = FORMAL/'reports'/'coverage-report.md'
        p.write_text(text)
        print(f'wrote {p}')
    print(text)
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
