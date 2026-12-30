#!/usr/bin/env python3
# RETIRED legacy entrypoint; kept only for historical reference.
import json as _json, sys as _sys
if __name__ == "__main__":
    _msg = {"ok": False, "status": "retired", "script": "scripts/meta_verify.py", "replacement": "scripts/verify_all.py + scripts/validate_evidence.py",
            "error": "This legacy v1 entrypoint is retired and is not authoritative evidence; use scripts/verify_all.py + scripts/validate_evidence.py."}
    if "--json" in _sys.argv:
        print(_json.dumps(_msg, sort_keys=True))
    else:
        print("RETIRED: " + _msg["error"], file=_sys.stderr)
    raise SystemExit(2)
"""Meta-verifier: missing/skip/timeout/unsupported/inconclusive never pass."""
from __future__ import annotations
import argparse, json, sys
from pathlib import Path
from formal_common import FORMAL, load_claims
from verify_manifest import verify

BAD_RESULTS = {'failed','inconclusive','timeout','unsupported','skipped','missing'}

def check_records(records):
    errors = []
    for r in records:
        name = r.get('name', '<unnamed>')
        result = r.get('result')
        ran = r.get('ran')
        summary = r.get('summary')
        if ran is False:
            errors.append(f'{name}: required check did not run (skipped/missing)')
        if result in BAD_RESULTS or result != 'passed':
            errors.append(f'{name}: result {result!r} is not pass')
        if not summary:
            errors.append(f'{name}: missing summary')
    return errors

def self_test():
    good = [{'name':'tlc','result':'passed','ran':True,'summary':'No error found'}]
    assert check_records(good) == []
    cases = [
        [{'name':'tlc','result':'passed','ran':False,'summary':'skipped'}],
        [{'name':'tlc','result':'timeout','ran':True,'summary':'limit'}],
        [{'name':'tlc','result':'inconclusive','ran':True,'summary':'bound hit'}],
        [{'name':'tlc','result':'unsupported','ran':True,'summary':'unsupported'}],
        [{'name':'tlc','result':'passed','ran':True,'summary':''}],
    ]
    for c in cases:
        errs = check_records(c)
        assert errs, f'expected failure for {c}'
    return True

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--self-test', action='store_true')
    ap.add_argument('manifests', nargs='*')
    args = ap.parse_args()
    if args.self_test:
        self_test()
        print('meta_verify self-test passed: skip/timeout/inconclusive/unsupported/missing-summary all rejected')
        if not args.manifests:
            return 0
    paths = [Path(p) for p in args.manifests]
    if not paths:
        paths = sorted((FORMAL/'evidence').glob('**/manifest.json'))
    errors = []
    for p in paths:
        verrs = verify(p)
        if verrs:
            errors.extend(f'{p}: {e}' for e in verrs)
        else:
            m = json.loads(p.read_text())
            rec = {'name': str(p), 'result': m.get('result'), 'ran': True, 'summary': m.get('summary') or 'passed'}
            errors.extend(check_records([rec]))
    # active claims must have at least one passed manifest
    claims = load_claims()
    for c in claims:
        if c.get('status') != 'active':
            continue
        ev = c.get('evidence', [])
        if any(e.get('class') in ('model-checked-bounded','implementation-tested') for e in ev):
            cands = sorted((FORMAL/'evidence'/c['id']).glob('*/manifest.json'))
            if not cands:
                errors.append(f'active claim {c["id"]} has no manifest under evidence/{c["id"]}/')
            elif not any(not verify(p) for p in cands):
                errors.append(f'active claim {c["id"]} has no passing manifest')
    if errors:
        for e in errors[:80]:
            print('ERROR:', e, file=sys.stderr)
        print(f'{len(errors)} meta-verification error(s)', file=sys.stderr)
        return 1
    print(f'meta-verification passed: {len(paths)} manifest(s) inspected')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
