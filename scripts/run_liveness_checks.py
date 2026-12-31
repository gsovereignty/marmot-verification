#!/usr/bin/env python3
# RETIRED legacy entrypoint; kept only for historical reference.
from __future__ import annotations
import json as _json, sys as _sys
if __name__ == "__main__":
    _msg = {"ok": False, "status": "retired", "script": "scripts/run_liveness_checks.py", "replacement": "scripts/invariant_checks.py (temporal liveness retired from active pipeline)",
            "error": "This legacy v1 entrypoint is retired and is not authoritative evidence; use scripts/invariant_checks.py (temporal liveness retired from active pipeline)."}
    if "--json" in _sys.argv:
        print(_json.dumps(_msg, sort_keys=True))
    else:
        print("RETIRED: " + _msg["error"], file=_sys.stderr)
    raise SystemExit(2)
"""Run paired fair/unfair conditional-liveness checks (D11 criterion 3)."""
import datetime as dt, json, os, shutil, subprocess, sys, tempfile
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from formal_common import FORMAL, ROOT, read_yaml, sha256_file

CASES = [
    ('publication', 'PublicationLiveness', 'tla/cfg/M1/publication-liveness-fair.cfg',
     'tla/cfg/M1/publication-liveness-unfair.cfg', ['EventuallyEffectObserved', 'EventuallyConfirmed']),
    ('convergence', 'ConvergenceLiveness', 'tla/cfg/M2/convergence-liveness-fair.cfg',
     'tla/cfg/M2/convergence-liveness-unfair.cfg', ['EventuallyCutoff', 'EventuallyApplied']),
]

def main():
    lock = read_yaml(FORMAL/'toolchain.lock')
    java = lock['javaclass']['path']
    tlc = lock['tools']['tlc']['path']
    env = dict(os.environ)
    env['PATH'] = str(Path(java).parent) + os.pathsep + env.get('PATH','')
    outdir = FORMAL/'evidence'/'liveness'
    outdir.mkdir(parents=True, exist_ok=True)
    summary = {'schema_version': 1, 'checks': [], 'result': 'passed'}
    failures = []
    started = dt.datetime.now(dt.timezone.utc)
    for model, wrapper, fair_cfg, unfair_cfg, props in CASES:
        with tempfile.TemporaryDirectory(prefix=f'liveness_{model}_') as td:
            td = Path(td)
            for src, dst in [
                (FORMAL/'tla'/'generated'/f'{model}.tla', td/f'{model}.tla'),
                (FORMAL/'tla'/'properties'/f'{wrapper}.tla', td/f'{wrapper}.tla'),
                (FORMAL/'tla'/'support'/'Apalache.tla', td/'Apalache.tla'),
                (FORMAL/'tla'/'support'/'Variants.tla', td/'Variants.tla'),
                (ROOT/fair_cfg, td/'fair.cfg'),
                (ROOT/unfair_cfg, td/'unfair.cfg'),
            ]:
                shutil.copyfile(src, dst)
            results = {}
            logs = []
            for kind, cfg, expect_pass in [('fair', fair_cfg, True), ('unfair', unfair_cfg, False)]:
                cmd = [java, '-XX:+UseParallelGC', '-Xmx3g', '-cp', tlc,
                       'tlc2.TLC', '-workers', '1', '-config', f'{kind}.cfg', f'{wrapper}.tla']
                r = subprocess.run(cmd, cwd=td, capture_output=True, text=True, timeout=300, env=env)
                log = r.stdout + '\n' + r.stderr
                (outdir/f'{model}-{kind}.log').write_text(f'$ {" ".join(cmd)}\n' + log)
                logs.append(f'===== {model} {kind} =====\n{log}')
                passed = (r.returncode == 0 and 'No error has been found' in log and
                          'Temporal properties were violated' not in log)
                violated = (r.returncode != 0 and 'Temporal properties were violated' in log)
                ok = passed if expect_pass else violated
                results[kind] = {
                    'config': fair_cfg if kind == 'fair' else unfair_cfg,
                    'expect': 'satisfied' if expect_pass else 'violated-counterexample',
                    'tlc_exit_code': r.returncode,
                    'passed_marker': 'No error has been found' in log,
                    'violated_marker': 'Temporal properties were violated' in log,
                    'result': 'passed' if ok else 'failed',
                    'log': f'{model}-{kind}.log',
                }
                print(f'{model} {kind}: ' + ('passed' if ok else 'FAILED') + f' rc={r.returncode}')
                if not ok:
                    failures.append(f'{model} {kind}: expected {"satisfied" if expect_pass else "violation"} rc={r.returncode}')
        summary['checks'].append({
            'model': model, 'wrapper': wrapper, 'properties': props,
            'fair_config': fair_cfg, 'unfair_config': unfair_cfg,
            'sources': {
                f'tla/generated/{model}.tla': sha256_file(FORMAL/'tla'/'generated'/f'{model}.tla'),
                f'tla/properties/{wrapper}.tla': sha256_file(FORMAL/'tla'/'properties'/f'{wrapper}.tla'),
            },
            'results': results,
        })
    ended = dt.datetime.now(dt.timezone.utc)
    summary['failures'] = failures
    summary['result'] = 'passed' if not failures else 'failed'
    summary['timestamps'] = {'started': started.isoformat(), 'finished': ended.isoformat()}
    summary['notes'] = ('Fair configs include explicit weak fairness on progress actions; unfair configs omit fairness and allow an explicit stutter step. '
                        'A timeout or missing success/violation marker is never counted as passing.')
    (outdir/'summary.json').write_text(json.dumps(summary, indent=2) + '\n')
    if failures:
        for f in failures:
            print('ERROR:', f, file=sys.stderr)
        return 1
    print('liveness checks passed: fair configs satisfy properties; unfair configs produce counterexamples')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
