#!/usr/bin/env python3
# RETIRED legacy entrypoint; kept only for historical reference.
import json as _json, sys as _sys
if __name__ == "__main__":
    _msg = {"ok": False, "status": "retired", "script": "scripts/run_checks.py", "replacement": "scripts/verify_all.py",
            "error": "This legacy v1 entrypoint is retired and is not authoritative evidence; use scripts/verify_all.py."}
    if "--json" in _sys.argv:
        print(_json.dumps(_msg, sort_keys=True))
    else:
        print("RETIRED: " + _msg["error"], file=_sys.stderr)
    raise SystemExit(2)
"""Compile-check Quint, run TLC + Apalache + witnesses, and write evidence manifests.

Failure semantics: any timeout, non-zero exit, missing success marker, or
compile drift is a failure; nothing is counted as passing unless the expected
tool output marker confirms completion.
"""
from __future__ import annotations
import argparse, datetime as dt, json, os, re, shutil, subprocess, sys, tempfile, zipfile
from pathlib import Path
from formal_common import FORMAL, ROOT, load_claims, read_yaml, sha256_file, write_yaml

RUN_ID = 'run-2026-12-30'
GENERATED = FORMAL / 'tla' / 'generated'
BOUNDS = read_yaml(FORMAL / 'tla' / 'cfg' / 'bounds.yaml')['models']

def jdk_env():
    lock = read_yaml(FORMAL / 'toolchain.lock')
    java = Path(lock['javaclass']['path'])
    env = dict(os.environ)
    env['PATH'] = str(java.parent) + os.pathsep + env.get('PATH', '')
    return env, lock

def tool_info(lock):
    t = lock['tools']
    info = {
        'quint': {'version': t['quint']['version'], 'path': t['quint']['path'],
                  'sha256': sha256_file(Path(t['quint']['path']))},
        'apalache': {'version': t['apalache']['version'], 'path': t['apalache']['path'],
                     'sha256': t['apalache']['sha256'], 'jar_sha256': t['apalache']['jar_sha256']},
        'tlc': {'version': t['tlc']['version'], 'path': t['tlc']['path'],
                'jar_sha256': t['tlc']['jar_sha256']},
        'jdk': {'version': lock['javaclass']['version'], 'path': lock['javaclass']['path']},
        'node': {'path': shutil.which('node') or 'node'},
    }
    return info

def run_cmd(cmd, *, cwd=None, env=None, timeout=120):
    started = dt.datetime.now(dt.timezone.utc)
    try:
        r = subprocess.run(cmd, cwd=cwd, env=env, capture_output=True, text=True, timeout=timeout)
        ended = dt.datetime.now(dt.timezone.utc)
        return {'rc': r.returncode, 'stdout': r.stdout, 'stderr': r.stderr,
                'timed_out': False, 'started': started.isoformat(), 'ended': ended.isoformat()}
    except subprocess.TimeoutExpired as e:
        ended = dt.datetime.now(dt.timezone.utc)
        return {'rc': None, 'stdout': (e.stdout or b'').decode() if isinstance(e.stdout, bytes) else (e.stdout or ''),
                'stderr': (e.stderr or b'').decode() if isinstance(e.stderr, bytes) else (e.stderr or ''),
                'timed_out': True, 'started': started.isoformat(), 'ended': ended.isoformat()}

def compile_check(model, env, lock):
    proto = FORMAL / 'protocol' / f'{model}.qnt'
    committed = GENERATED / f'{model}.tla'
    if not committed.exists():
        return False, f'committed TLA missing: {committed}', None, []
    with tempfile.TemporaryDirectory(prefix=f'qcompile_{model}_') as td:
        out = Path(td) / f'{model}.tla'
        cmd = [lock['tools']['quint']['path'], 'compile', '--target', 'tlaplus', '--out', str(out), str(proto)]
        r = run_cmd(cmd, cwd=ROOT, env=env, timeout=120)
        if r['timed_out'] or r['rc'] != 0 or not out.exists():
            return False, f'quint compile failed/timed out rc={r["rc"]}: {r["stderr"][-500:]}', None, cmd
        fresh_hash = sha256_file(out)
        committed_hash = sha256_file(committed)
        if fresh_hash != committed_hash:
            return False, f'generated TLA drift: fresh {fresh_hash} != committed {committed_hash}', None, cmd
        return True, 'compile reproducible and matches committed TLA', committed_hash, cmd

def run_tlc(model, env, lock, timeout=180):
    cfg = ROOT / BOUNDS[model]['config']
    tla = GENERATED / f'{model}.tla'
    apjar = Path(lock['tools']['apalache']['path']).parent.parent / 'lib' / 'apalache.jar'
    with tempfile.TemporaryDirectory(prefix=f'tlc_{model}_') as td:
        td = Path(td)
        local_tla = td / f'{model}.tla'
        shutil.copyfile(tla, local_tla)
        shutil.copyfile(cfg, td / 'model.cfg')
        with zipfile.ZipFile(apjar) as z:
            for name in ('tla2sany/StandardModules/Apalache.tla', 'tla2sany/StandardModules/Variants.tla'):
                (td / Path(name).name).write_bytes(z.read(name))
        cmd = ['java', '-XX:+UseParallelGC', '-Xmx3g', '-cp', lock['tools']['tlc']['path'],
               'tlc2.TLC', '-workers', '1', '-config', 'model.cfg', f'{model}.tla']
        r = run_cmd(cmd, cwd=td, env=env, timeout=timeout)
    log = r['stdout'] + '\n' + r['stderr']
    ok = (not r['timed_out'] and r['rc'] == 0 and
          ('No error has been found' in log or 'Model checking completed' in log) and
          'is violated' not in log and 'Error:' not in log)
    matches = re.findall(r'([\d,]+) states generated, ([\d,]+) distinct states found', log)
    if matches:
        states = int(matches[-1][0].replace(',', ''))
        distinct = int(matches[-1][1].replace(',', ''))
    else:
        states = None
        distinct = None
    return ok, log, cmd, states, distinct, r

def run_apalache(model, env, lock, timeout=120):
    cfg = ROOT / BOUNDS[model]['config']
    length = int(BOUNDS[model]['apalache_length'])
    tla = GENERATED / f'{model}.tla'
    with tempfile.TemporaryDirectory(prefix=f'apa_{model}_') as td:
        td = Path(td)
        shutil.copyfile(tla, td / f'{model}.tla')
        shutil.copyfile(cfg, td / 'model.cfg')
        outdir = td / 'out'
        cmd = [lock['tools']['apalache']['path'], 'check', '--config=model.cfg',
               f'--length={length}', f'--out-dir={outdir}', f'{model}.tla']
        r = run_cmd(cmd, cwd=td, env=env, timeout=timeout)
    log = r['stdout'] + '\n' + r['stderr']
    ok = (not r['timed_out'] and r['rc'] == 0 and 'EXITCODE: OK' in log and
          'NoError' in log and 'The outcome is: NoError' in log)
    return ok, log, cmd, r, length

def run_witness(model, env, lock, timeout=120):
    proto = FORMAL / 'protocol' / f'{model}.qnt'
    cmd = [lock['tools']['quint']['path'], 'test', str(proto), '--match', '^Witness', '--backend', 'typescript']
    r = run_cmd(cmd, cwd=ROOT, env=env, timeout=timeout)
    log = r['stdout'] + '\n' + r['stderr']
    ok = (not r['timed_out'] and r['rc'] == 0 and 'failed' not in log.lower() and
          ('ok' in log.lower() or 'passed' in log.lower()))
    return ok, log, cmd, r

def claims_for_model(model):
    out = []
    rel = f'protocol/{model}.qnt'
    for c in load_claims():
        for e in c.get('evidence', []):
            if e.get('class') == 'model-checked-bounded' and e.get('model') == rel:
                out.append(c)
                break
    return out

def run_model(model, env, lock, write_evidence=True, run_id=RUN_ID):
    print(f'=== {model} ===')
    ok, msg, tla_hash, comp_cmd = compile_check(model, env, lock)
    print('compile:', msg)
    if not ok:
        return False
    wit_ok, wit_log, wit_cmd, wit_r = run_witness(model, env, lock)
    print('witness:', 'passed' if wit_ok else f'FAILED rc={wit_r["rc"]} timeout={wit_r["timed_out"]}')
    tlc_ok, tlc_log, tlc_cmd, states, distinct, tlc_r = run_tlc(model, env, lock, timeout=180)
    print('tlc:', ('passed states=' + str(states)) if tlc_ok else f'FAILED rc={tlc_r["rc"]} timeout={tlc_r["timed_out"]}')
    apa_ok, apa_log, apa_cmd, apa_r, length = run_apalache(model, env, lock, timeout=120)
    print('apalache:', f'passed length={length}' if apa_ok else f'FAILED rc={apa_r["rc"]} timeout={apa_r["timed_out"]}')
    if not (wit_ok and tlc_ok and apa_ok):
        return False
    claims = claims_for_model(model)
    if not claims:
        print(f'WARNING: no claims reference model {model}')
        return True
    if not write_evidence:
        print(f'  evidence unchanged (no-write mode); claims checked: {", ".join(c["id"] for c in claims)}')
        return True
    for c in claims:
        cid = c['id']
        edir = FORMAL / 'evidence' / cid / run_id
        edir.mkdir(parents=True, exist_ok=True)
        (edir / 'tlc.log').write_text(tlc_log)
        (edir / 'apalache.log').write_text(apa_log)
        (edir / 'witness.log').write_text(wit_log)
        sources = {}
        rels = [
            f'protocol/{model}.qnt',
            f'tla/generated/{model}.tla',
            BOUNDS[model]['config'],
            'tla/cfg/bounds.yaml',
            'toolchain.lock',
        ]
        if (FORMAL / 'properties' / f'{model}.qnt').exists():
            rels.append(f'properties/{model}.qnt')
        for contract in c.get('contracts', []):
            cp = f'contracts/{contract}.md'
            if (ROOT / cp).exists():
                rels.append(cp)
        for rel in rels:
            if rel not in sources:
                sources[rel] = sha256_file(ROOT / rel)
        artifacts = {
            'tlc.log': sha256_file(edir / 'tlc.log'),
            'apalache.log': sha256_file(edir / 'apalache.log'),
            'witness.log': sha256_file(edir / 'witness.log'),
        }
        manifest = {
            'schema_version': 1,
            'claim_id': cid,
            'run_id': run_id,
            'commands': [' '.join(comp_cmd), ' '.join(tlc_cmd), ' '.join(apa_cmd), ' '.join(wit_cmd)],
            'source_hashes': sources,
            'compiled_tla_hash': tla_hash,
            'tools': tool_info(lock),
            'config': BOUNDS[model]['config'],
            'bounds': {
                'tlc': BOUNDS[model]['tlc'],
                'tlc_states_generated': states,
                'tlc_distinct_states': distinct,
                'apalache_length': length,
                'fairness': BOUNDS[model].get('fairness', 'none-for-safety'),
            },
            'seeds': {'tlc': 'deterministic explicit-state; workers=1', 'apalache': 'deterministic SMT check', 'witness': 'quint typescript backend'},
            'result': 'passed',
            'artifacts': artifacts,
            'environment': {
                'runner': 'local runner',
                'hostname': os.uname().nodename,
                'repository_revision': '2f213a4 + working tree',
            },
            'timestamps': {
                'started': min(tlc_r['started'], apa_r['started'], wit_r['started']),
                'finished': max(tlc_r['ended'], apa_r['ended'], wit_r['ended']),
                'date': dt.date.today().isoformat(),
            },
            'summary': f'TLC full explicit-state passed ({states} states generated, {distinct} distinct); Apalache bounded length={length} passed; {model} witness tests passed; Quint compile reproducibility verified',
        }
        (edir / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')
        print(f'  manifest: evidence/{cid}/{run_id}/manifest.json')
    return True

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--all', action='store_true')
    ap.add_argument('--model', action='append', default=[])
    ap.add_argument('--no-write-evidence', action='store_true', help='Run checks without rewriting evidence manifests (CI PR smoke)')
    ap.add_argument('--run-id', default=RUN_ID, help='Evidence run directory name')
    args = ap.parse_args()
    models = sorted(BOUNDS) if args.all else args.model
    if not models:
        ap.error('use --all or --model NAME')
    env, lock = jdk_env()
    failed = []
    for m in models:
        if m not in BOUNDS:
            print(f'ERROR: unknown model {m}', file=sys.stderr); failed.append(m); continue
        if not run_model(m, env, lock, write_evidence=not args.no_write_evidence, run_id=args.run_id):
            failed.append(m)
    if failed:
        print(f'ERROR: checks failed for: {", ".join(failed)}', file=sys.stderr)
        return 1
    print(f'run_checks passed for {len(models)} model(s)')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
