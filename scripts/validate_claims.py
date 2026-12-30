#!/usr/bin/env python3
"""Validate the claim register, evidence classes, manifests and expiry."""
from __future__ import annotations
import argparse, datetime as dt, json, sys
from pathlib import Path
from formal_common import FORMAL, ROOT, load_claims, read_yaml, sha256_file, fail

REQUIRED = ['id','statement','owning_clauses','threat_refs','assumptions','contracts','draft','normative','owner','reviewer','status','blocked_by','evidence','needs_reverification','updated_at']
ID_RE = __import__('re').compile(r'^C-[A-Z]+-\d{2}$')

def validate_manifest_basic(mp):
    if not mp.exists():
        return f'manifest missing: {mp}'
    m = json.loads(mp.read_text())
    req = ['schema_version','claim_id','commands','source_hashes','compiled_tla_hash','tools','config','bounds','seeds','result','artifacts','environment','timestamps']
    for k in req:
        if k not in m:
            return f'manifest missing field {k}: {mp}'
    if m.get('result') != 'passed':
        return f'manifest result is {m.get("result")} (must be passed): {mp}'
    return None

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--as-of', help='Evaluate evidence expiry against YYYY-MM-DD instead of today')
    args = ap.parse_args()
    claims = load_claims()
    errors = []
    seen = set()
    today = dt.date.fromisoformat(args.as_of) if args.as_of else dt.date.today()
    for c in claims:
        cid = c.get('id', '<missing>')
        src = c.get('_source', '?')
        def err(m): errors.append(f'{cid} ({src}): {m}')
        if not ID_RE.match(str(cid)):
            err('invalid id pattern')
        if cid in seen:
            err('duplicate claim id')
        seen.add(cid)
        for k in REQUIRED:
            if k not in c:
                err(f'missing required field {k}')
        if c.get('status') not in ('proposed','active','deprecated'):
            err(f'invalid status {c.get("status")}')
        if not isinstance(c.get('draft'), bool):
            err('draft must be boolean')
        if not isinstance(c.get('normative'), bool):
            err('normative must be boolean')
        ev = c.get('evidence', [])
        if not isinstance(ev, list):
            err('evidence must be list'); ev = []
        if c.get('status') == 'active':
            if c.get('draft'):
                err('draft claim cannot be active')
            if not c.get('owning_clauses'):
                err('active claim has no owning clauses')
            # active claims must not reference draft/non-normative clause refs
            clreg = {x['ref']: x for x in read_yaml(FORMAL/'claims'/'clauses.yaml').get('clauses', [])} if (FORMAL/'claims'/'clauses.yaml').exists() else {}
            for ref in c.get('owning_clauses', []):
                if ref not in clreg:
                    err(f'owning clause not in registry: {ref}')
                elif clreg[ref].get('status') != 'normative':
                    err(f'active claim owns non-normative/draft clause: {ref}')
            if not ev:
                err('active claim has no evidence')
        for e in ev:
            cls = e.get('class')
            if cls not in ('specified','model-checked-bounded','proved-under-assumptions','implementation-tested','uncovered'):
                err(f'invalid evidence class {cls}')
            if cls in ('model-checked-bounded','proved-under-assumptions','implementation-tested'):
                for f in ('last_verified','expires_at'):
                    if not e.get(f):
                        err(f'{cls} evidence missing {f}')
                exp = e.get('expires_at')
                try:
                    if exp and dt.date.fromisoformat(str(exp)) < today:
                        err(f'expired evidence on {exp}')
                except Exception as ex:
                    err(f'invalid expires_at {exp}: {ex}')
            if cls == 'model-checked-bounded':
                for f in ('model','config','bounds','manifest_hash','witness','negative_control','last_verified','expires_at','reviewer'):
                    if not e.get(f):
                        err(f'model-checked evidence missing {f}')
                mp = None
                if e.get('manifest'):
                    mp = ROOT / e['manifest']
                elif cid:
                    cand = sorted((FORMAL/'evidence'/cid).glob('*/manifest.json'))
                    mp = cand[-1] if cand else None
                if mp is None:
                    err('no manifest found for model-checked evidence')
                else:
                    merr = validate_manifest_basic(mp)
                    if merr:
                        err(merr)
                    elif e.get('manifest_hash') and sha256_file(mp) != e['manifest_hash']:
                        err(f'manifest_hash mismatch for {mp}')
            if cls == 'proved-under-assumptions':
                for f in ('proof_artifact','proof_hash','assumptions','reviewer','manifest_hash'):
                    if not e.get(f):
                        err(f'proved evidence missing {f}')
                if e.get('proof_artifact'):
                    pp = ROOT / e['proof_artifact']
                    if not pp.exists():
                        err(f'proof artifact missing: {pp}')
                    elif e.get('proof_hash') and sha256_file(pp) != e['proof_hash']:
                        err(f'proof_hash mismatch: {pp}')
            if cls == 'implementation-tested':
                for f in ('adapter','contract_suite','negative_control','manifest_hash','reviewer'):
                    if not e.get(f):
                        err(f'implementation-tested evidence missing {f}')
                mp = None
                if e.get('manifest'):
                    mp = ROOT / e['manifest']
                elif cid:
                    cand = sorted((FORMAL/'evidence'/cid).glob('*/manifest.json'))
                    mp = cand[-1] if cand else None
                if mp is None:
                    err('no manifest found for implementation-tested evidence')
                else:
                    merr = validate_manifest_basic(mp)
                    if merr: err(merr)
                    elif e.get('manifest_hash') and sha256_file(mp) != e['manifest_hash']:
                        err(f'manifest_hash mismatch for {mp}')
            if cls == 'uncovered':
                for f in ('reason','owner','blocker'):
                    if not e.get(f):
                        err(f'uncovered evidence missing {f}')
    # Dependency map must cover every claim exactly once.
    dep_path = FORMAL/'claims'/'dependencies.yaml'
    if not dep_path.exists():
        errors.append('claims/dependencies.yaml missing')
    else:
        deps = read_yaml(dep_path).get('claims', {})
        for cid in sorted(seen):
            if cid not in deps:
                errors.append(f'{cid}: missing from dependencies.yaml')
        for cid in sorted(deps):
            if cid not in seen:
                errors.append(f'dependencies.yaml references unknown claim {cid}')
    if errors:
        for e in errors[:80]:
            print('ERROR:', e, file=sys.stderr)
        print(f'{len(errors)} claim validation error(s)', file=sys.stderr)
        return 1
    print(f'claims validated: {len(claims)} claims ({sum(1 for c in claims if c.get("status")=="active")} active)')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
