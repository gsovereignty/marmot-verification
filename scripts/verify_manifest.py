#!/usr/bin/env python3
# RETIRED legacy entrypoint; kept only for historical reference.
import json as _json, sys as _sys
if __name__ == "__main__":
    _msg = {"ok": False, "status": "retired", "script": "scripts/verify_manifest.py", "replacement": "scripts/validate_evidence.py",
            "error": "This legacy v1 entrypoint is retired and is not authoritative evidence; use scripts/validate_evidence.py."}
    if "--json" in _sys.argv:
        print(_json.dumps(_msg, sort_keys=True))
    else:
        print("RETIRED: " + _msg["error"], file=_sys.stderr)
    raise SystemExit(2)
"""Validate an evidence manifest schema, hashes, and completeness."""
from __future__ import annotations
import argparse, json, sys
from pathlib import Path
from formal_common import ROOT, sha256_file

REQUIRED = ['schema_version','claim_id','run_id','commands','source_hashes','compiled_tla_hash','tools','config','bounds','seeds','result','artifacts','environment','timestamps']
RESULTS = {'passed','failed','inconclusive','timeout','unsupported'}

def verify(manifest_path: Path):
    errors = []
    if not manifest_path.exists():
        return [f'manifest missing: {manifest_path}']
    try:
        m = json.loads(manifest_path.read_text())
    except Exception as e:
        return [f'invalid JSON {manifest_path}: {e}']
    for k in REQUIRED:
        if k not in m:
            errors.append(f'missing required field: {k}')
    if m.get('schema_version') != 1:
        errors.append(f'schema_version must be 1, got {m.get("schema_version")}')
    if m.get('result') not in RESULTS:
        errors.append(f'invalid result: {m.get("result")}')
    if m.get('result') != 'passed':
        errors.append(f'result is {m.get("result")}, not passed')
    if not isinstance(m.get('commands'), list) or not m.get('commands'):
        errors.append('commands must be a non-empty list')
    if not isinstance(m.get('source_hashes'), dict) or not m.get('source_hashes'):
        errors.append('source_hashes must be a non-empty object')
    else:
        for rel, h in m['source_hashes'].items():
            p = ROOT / rel
            if not p.exists():
                errors.append(f'source file missing: {rel}')
            elif sha256_file(p) != h:
                errors.append(f'source hash mismatch: {rel}')
    if not isinstance(m.get('tools'), dict) or not m.get('tools'):
        errors.append('tools must be a non-empty object')
    if not isinstance(m.get('artifacts'), dict) or not m.get('artifacts'):
        errors.append('artifacts must be a non-empty object')
    else:
        for rel, h in m['artifacts'].items():
            p = manifest_path.parent / rel
            if not p.exists():
                errors.append(f'artifact missing: {p}')
            elif sha256_file(p) != h:
                errors.append(f'artifact hash mismatch: {p}')
    if not isinstance(m.get('bounds'), dict) or not m.get('bounds'):
        errors.append('bounds must be a non-empty object')
    if not isinstance(m.get('seeds'), dict):
        errors.append('seeds must be an object')
    if not isinstance(m.get('timestamps'), dict):
        errors.append('timestamps must be an object')
    return errors

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('paths', nargs='*')
    ap.add_argument('--all', action='store_true')
    args = ap.parse_args()
    paths = [Path(p) for p in args.paths]
    if args.all:
        paths += sorted((Path(__file__).resolve().parents[1] / 'evidence').glob('*/**/manifest.json'))
    if not paths:
        ap.error('provide manifest paths or --all')
    bad = 0
    for p in paths:
        errs = verify(p)
        if errs:
            bad += 1
            for e in errs:
                print(f'ERROR: {p}: {e}', file=sys.stderr)
        else:
            print(f'OK: {p}')
    return 1 if bad else 0

if __name__ == '__main__':
    raise SystemExit(main())
