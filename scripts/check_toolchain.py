#!/usr/bin/env python3
# RETIRED legacy entrypoint; kept only for historical reference.
import json as _json, sys as _sys
if __name__ == "__main__":
    _msg = {"ok": False, "status": "retired", "script": "scripts/check_toolchain.py", "replacement": "scripts/hermetic.py --json",
            "error": "This legacy v1 entrypoint is retired and is not authoritative evidence; use scripts/hermetic.py --json."}
    if "--json" in _sys.argv:
        print(_json.dumps(_msg, sort_keys=True))
    else:
        print("RETIRED: " + _msg["error"], file=_sys.stderr)
    raise SystemExit(2)
"""Verify pinned tool paths, versions and recorded SHA-256 digests."""
from __future__ import annotations
import argparse, os, re, subprocess, sys
from pathlib import Path
from formal_common import FORMAL, read_yaml, sha256_file

def run_version(cmd, env=None):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=15, env=env)
        return (r.stdout + r.stderr).strip().splitlines()[0] if (r.stdout + r.stderr).strip() else ''
    except Exception as e:
        return f'ERROR {e}'

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--lock', help='Check an alternate lock file path (upgrade/rollback dry-run)')
    args = ap.parse_args()
    lock = read_yaml(Path(args.lock) if args.lock else FORMAL/'toolchain.lock')
    errors = []
    checks = []
    jdk = lock['javaclass']
    jp = Path(jdk['path'])
    if not jp.exists(): errors.append(f'JDK missing at {jp}')
    else:
        ver = run_version([str(jp), '-version'])
        checks.append(f'JDK: {ver}')
        if '21.' not in ver: errors.append(f'JDK version mismatch: {ver}')
    tools = lock['tools']
    for name in ('quint','apalache','tlc','tamarin','maude','lean'):
        t = tools[name]
        p = Path(t['path'])
        if not p.exists(): errors.append(f'{name} path missing: {p}'); continue
        if 'sha256' in t:
            actual = sha256_file(p)
            if actual != t['sha256']:
                errors.append(f'{name} sha256 mismatch: {actual} != {t["sha256"]}')
            else:
                checks.append(f'{name} sha256 OK')
        if 'jar_sha256' in t and name == 'tlc':
            actual = sha256_file(p)
            if actual != t['jar_sha256']:
                errors.append(f'{name} jar sha256 mismatch: {actual}')
            else:
                checks.append(f'{name} jar sha256 OK')
    # Apalache tarball/jar digests
    ap_root = Path(tools['apalache']['path']).parent.parent
    ap_tgz = ap_root.parent / 'apalache.tgz'
    if ap_tgz.exists() and 'tarball_sha256' in tools['apalache'] and sha256_file(ap_tgz) != tools['apalache']['tarball_sha256']:
        errors.append('apalache.tgz sha256 mismatch')
    ap_jar = ap_root / 'lib' / 'apalache.jar'
    if ap_jar.exists() and 'jar_sha256' in tools['apalache'] and sha256_file(ap_jar) != tools['apalache']['jar_sha256']:
        errors.append('apalache.jar sha256 mismatch')
    # version probes
    for name, cmd in [('quint',[tools['quint']['path'],'--version']),
                      ('lean',[tools['lean']['path'],'--version'])]:
        if Path(cmd[0]).exists():
            checks.append(f'{name}: {run_version(cmd)}')
            if tools[name]['version'] not in run_version(cmd):
                errors.append(f'{name} version output does not contain pinned {tools[name]["version"]}')
    # tamarin/maude require env
    env = dict(os.environ)
    env['PATH'] = str(Path(tools['maude']['path']).parent) + os.pathsep + str(Path(tools['tamarin']['path']).parent) + os.pathsep + env.get('PATH','')
    env['MAUDE_LIB'] = str(Path(tools['maude']['path']).parent)
    if Path(tools['tamarin']['path']).exists():
        v = run_version([tools['tamarin']['path'], '--version'], env=env)
        checks.append(f'tamarin: {v}')
        if tools['tamarin']['version'] not in v:
            errors.append(f'tamarin version mismatch: {v}')
    checks.append('kani: recorded from marmot-agents CI (implementation-side, not invoked here)')
    for c in checks: print(c)
    if errors:
        for e in errors: print('ERROR:', e, file=sys.stderr)
        return 1
    print('toolchain check passed')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
