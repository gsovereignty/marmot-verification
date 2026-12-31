#!/usr/bin/env python3
# RETIRED legacy entrypoint; kept only for historical reference.
from __future__ import annotations
import json as _json, sys as _sys
if __name__ == "__main__":
    _msg = {"ok": False, "status": "retired", "script": "scripts/export_claims.py", "replacement": "spec/claims.yaml + verify_all.py --mode write-evidence",
            "error": "This legacy v1 entrypoint is retired and is not authoritative evidence; use spec/claims.yaml + verify_all.py --mode write-evidence."}
    if "--json" in _sys.argv:
        print(_json.dumps(_msg, sort_keys=True))
    else:
        print("RETIRED: " + _msg["error"], file=_sys.stderr)
    raise SystemExit(2)
"""Export the complete claim register with computed artifact hashes (no secrets)."""
import datetime as dt, glob, json, sys
from collections import Counter
from pathlib import Path
from formal_common import FORMAL, ROOT, load_claims, read_yaml, sha256_file

def main():
    claims = load_claims()
    clauses = read_yaml(FORMAL/'claims'/'clauses.yaml').get('clauses', [])
    scenarios = read_yaml(FORMAL/'claims'/'scenarios.yaml').get('scenarios', [])
    deps = read_yaml(FORMAL/'claims'/'dependencies.yaml').get('claims', {})
    norm = [c for c in clauses if c.get('status') == 'normative']
    sc_counts = Counter(s.get('baseline_status') for s in scenarios)
    export = []
    for c in claims:
        item = {k: v for k, v in c.items() if not k.startswith('_')}
        item['source_file'] = c.get('_source')
        item['dependencies'] = deps.get(c['id'], {})
        for e in item.get('evidence', []):
            mp = e.get('manifest')
            if mp and (ROOT/mp).exists():
                e['manifest_sha256_computed'] = sha256_file(ROOT/mp)
            pa = e.get('proof_artifact')
            if pa and (ROOT/pa).exists():
                e['proof_sha256_computed'] = sha256_file(ROOT/pa)
        export.append(item)
    report = {
        'schema_version': 1,
        'generated_at': dt.datetime.now(dt.timezone.utc).isoformat(),
        'generated_by': 'scripts/export_claims.py',
        'counts': {
            'claims': len(claims),
            'active': sum(1 for c in claims if c.get('status') == 'active'),
            'proposed': sum(1 for c in claims if c.get('status') != 'active'),
            'evidence_classes': dict(Counter(e.get('class') for c in claims for e in c.get('evidence', []))),
        },
        'coverage': {
            'clauses_total': len(clauses),
            'clauses_normative': len(norm),
            'normative_mapped': sum(1 for c in norm if c.get('disposition') == 'mapped'),
            'normative_uncovered': sum(1 for c in norm if c.get('disposition') == 'uncovered'),
            'scenarios_total': len(scenarios),
            'scenarios_baseline': dict(sc_counts),
            'scenarios_mapped': sum(1 for s in scenarios if s.get('disposition') == 'mapped'),
            'scenarios_uncovered': sum(1 for s in scenarios if s.get('disposition') == 'uncovered'),
        },
        'source_hashes': {
            'claims/clauses.yaml': sha256_file(FORMAL/'claims'/'clauses.yaml'),
            'claims/scenarios.yaml': sha256_file(FORMAL/'claims'/'scenarios.yaml'),
            'claims/assumptions.yaml': sha256_file(FORMAL/'claims'/'assumptions.yaml'),
            'claims/dependencies.yaml': sha256_file(FORMAL/'claims'/'dependencies.yaml'),
            'toolchain.lock': sha256_file(FORMAL/'toolchain.lock'),
        },
        'claims': export,
    }
    out = FORMAL/'evidence'/'claim-register-export.json'
    out.write_text(json.dumps(report, indent=2, sort_keys=False) + '\n')
    print(f'exported {len(claims)} claims -> {out}')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
