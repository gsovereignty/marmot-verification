#!/usr/bin/env python3
# RETIRED legacy entrypoint; kept only for historical reference.
from __future__ import annotations
import json as _json, sys as _sys
if __name__ == "__main__":
    _msg = {"ok": False, "status": "retired", "script": "scripts/check_frozen_fallback.py", "replacement": "scripts/hermetic.py --json",
            "error": "This legacy v1 entrypoint is retired and is not authoritative evidence; use scripts/hermetic.py --json."}
    if "--json" in _sys.argv:
        print(_json.dumps(_msg, sort_keys=True))
    else:
        print("RETIRED: " + _msg["error"], file=_sys.stderr)
    raise SystemExit(2)
"""Fallback check: verify frozen generated TLA+ directly with pinned TLC.

This script deliberately never invokes Quint or Apalache. It checks that the
committed generated TLA+ files, pinned configs and vendored support modules are
sufficient for pinned TLC to reproduce the explicit-state checks if the Quint/
Apalache toolchain is unavailable (ADR-003). Results are bounded evidence only.
"""
import datetime as dt, json, os, re, shutil, subprocess, sys, tempfile
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from formal_common import FORMAL, ROOT, read_yaml, sha256_file

def main():
    lock = read_yaml(FORMAL/'toolchain.lock')
    tlc_jar = lock['tools']['tlc']['path']
    java = lock['javaclass']['path']
    bounds = read_yaml(FORMAL/'tla'/'cfg'/'bounds.yaml')['models']
    support = FORMAL/'tla'/'support'
    for m in ('Apalache.tla', 'Variants.tla'):
        if not (support/m).exists():
            print(f'ERROR: missing vendored support module {m}', file=sys.stderr)
            return 1
    env = dict(os.environ)
    env['PATH'] = str(Path(java).parent) + os.pathsep + env.get('PATH','')
    logs = []
    results = {}
    failures = []
    started = dt.datetime.now(dt.timezone.utc)
    for model, meta in sorted(bounds.items()):
        tla = FORMAL/'tla'/'generated'/f'{model}.tla'
        cfg = ROOT / meta['config']
        with tempfile.TemporaryDirectory(prefix=f'fallback_{model}_') as td:
            td = Path(td)
            shutil.copyfile(tla, td/f'{model}.tla')
            shutil.copyfile(cfg, td/'model.cfg')
            for s in ('Apalache.tla', 'Variants.tla'):
                shutil.copyfile(support/s, td/s)
            cmd = [java, '-XX:+UseParallelGC', '-Xmx3g', '-cp', tlc_jar,
                   'tlc2.TLC', '-workers', '1', '-config', 'model.cfg', f'{model}.tla']
            r = subprocess.run(cmd, cwd=td, capture_output=True, text=True, timeout=180, env=env)
            log = r.stdout + '\n' + r.stderr
            ok = (r.returncode == 0 and 'No error has been found' in log and
                  'is violated' not in log and 'Error:' not in log)
            matches = re.findall(r'([\d,]+) states generated, ([\d,]+) distinct states found', log)
            states = int(matches[-1][0].replace(',', '')) if matches else None
            distinct = int(matches[-1][1].replace(',', '')) if matches else None
            results[model] = {'result': 'passed' if ok else 'failed', 'tlc_exit_code': r.returncode,
                              'states_generated': states, 'distinct_states': distinct,
                              'tla_sha256': sha256_file(tla), 'cfg': meta['config']}
            logs.append(f'===== {model} ({meta["config"]}) =====\n$ {" ".join(cmd)}\n{log}')
            print(f'{model}: ' + ('passed' if ok else f'FAILED rc={r.returncode}') + f' states={states}')
            if not ok:
                failures.append(model)
    ended = dt.datetime.now(dt.timezone.utc)
    edir = FORMAL/'evidence'/'fallback'
    edir.mkdir(parents=True, exist_ok=True)
    (edir/'fallback.log').write_text('\n'.join(logs))
    summary = {
        'check': 'frozen-generated-tla-tlc-fallback',
        'quint_invoked': False,
        'apalache_invoked': False,
        'result': 'passed' if not failures else 'failed',
        'models': results,
        'failures': failures,
        'tools': {'tlc_version': lock['tools']['tlc']['version'],
                  'tlc_jar_sha256': lock['tools']['tlc']['jar_sha256'],
                  'jdk_version': lock['javaclass']['version']},
        'support_modules': {f: sha256_file(support/f) for f in ('Apalache.tla','Variants.tla')},
        'timestamps': {'started': started.isoformat(), 'finished': ended.isoformat()},
    }
    (edir/'fallback-summary.json').write_text(json.dumps(summary, indent=2) + '\n')
    print(f'fallback check: {"passed" if not failures else "FAILED"} ({len(results)} models, Quint/Apalache not invoked)')
    return 1 if failures else 0

if __name__ == '__main__':
    raise SystemExit(main())
