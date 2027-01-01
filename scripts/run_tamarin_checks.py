#!/usr/bin/env python3
"""Active Tamarin proof checks for the Phase 5 security claims.

Reads `spec/tamarin.yaml`, insists the statutory theory lemmas match the
registered property and executability lemmas exactly, proves every all-traces
property lemma and its paired exists-trace executability witness with the
pinned hermetic Tamarin/Maude toolchain, and fails closed on warnings, missing
summaries, timeouts, incomplete analyses, or drift. Output is deterministic:
no wall-clock timings or host paths. Symbolic results are under the recorded
Dolev-Yao idealizations; no computational, post-quantum or metadata claim is
made.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))

import tamarin_registry as tr  # noqa: E402
import tamarin_runner as run  # noqa: E402


def _base_result(checker: str, ok: bool, outcome: str, errors: list):
    return {
        'schema_version': 1,
        'checker': checker,
        'ok': ok,
        'outcome': outcome,
        'available': outcome != 'unsupported',
        'symbolic_model': True,
        'computational_security': False,
        'post_quantum_security': False,
        'metadata_privacy': False,
        'tool': {},
        'theory_count': 0,
        'proof_count': 0,
        'executability_count': 0,
        'results': {},
        'theories': [],
        'errors': errors,
        'truncated': False,
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--json', action='store_true')
    ap.add_argument('--jobs', type=int, default=4)
    ap.add_argument('--timeout', type=int, default=1800, help='per-invocation timeout in seconds')
    args = ap.parse_args(argv)
    try:
        reg, static_errors = tr.load_registry(ROOT)
    except Exception as exc:
        reg, static_errors = None, [f'tamarin registry load failed: {type(exc).__name__}']
    if static_errors:
        obj = _base_result('tamarin-symbolic-proofs', False, 'failed', static_errors)
        print(json.dumps(obj, indent=2, sort_keys=True))
        return 1
    tools, terr = run.resolve_tools(ROOT)
    if tools is None:
        obj = _base_result('tamarin-symbolic-proofs', False, 'unsupported', [terr])
        print(json.dumps(obj, indent=2, sort_keys=True))
        return 2
    jobs = []
    for theory in reg['theories']:
        tprops = theory['property_lemmas']
        prop_names = [p['lemma'] for p in tprops]
        witness_names = list(theory['witness_lemmas'])
        jobs.append((theory['theory_id'], 'property', theory['path'], prop_names,
                     theory['property_options']))
        jobs.append((theory['theory_id'], 'executability', theory['path'], witness_names,
                     theory['executability_options']))

    def _run(job):
        tid, kind, path, names, opts = job
        res = run.run_invocation(tools['tamarin'], tools['env'], ROOT, path, names, opts, args.timeout)
        return tid, kind, res

    raw = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as ex:
        for tid, kind, res in ex.map(_run, jobs):
            raw[(tid, kind)] = res

    errors = []
    saw_timeout = False
    results = {}
    theory_rows = []
    exec_lemma_count = 0
    for theory in reg['theories']:
        tid = theory['theory_id']
        path = theory['path']
        pre = raw[(tid, 'property')]
        exe = raw[(tid, 'executability')]
        theory_errors = []
        for kind_name, inv in (('property', pre), ('executability', exe)):
            if inv['timed_out']:
                saw_timeout = True
                theory_errors.append(f'{tid}: {kind_name} invocation timed out')
                continue
            if inv['returncode'] != 0:
                theory_errors.append(f'{tid}: {kind_name} invocation exited {inv["returncode"]}')
            if not inv['summary_present']:
                theory_errors.append(f'{tid}: {kind_name} summary missing')
            if not inv['wellformed']:
                theory_errors.append(f'{tid}: {kind_name} wellformedness check missing')
            if inv['warnings']:
                theory_errors.append(f'{tid}: {kind_name} emitted a warning/error line')
        prop_map = {}
        for pl in theory['property_lemmas']:
            name = pl['lemma']
            info = pre['outcomes'].get(name, {'kind': None, 'class': 'missing'})
            ok = (not pre['timed_out'] and info['class'] == 'verified'
                  and info['kind'] == 'all-traces')
            if not ok:
                theory_errors.append(f'{tid}: property lemma {name} outcome {info["class"]} (kind {info["kind"]})')
            prop_map[name] = {'kind': info['kind'], 'outcome': info['class']}
        exec_map = {}
        for name in theory['witness_lemmas']:
            info = exe['outcomes'].get(name, {'kind': None, 'class': 'missing'})
            ok = (not exe['timed_out'] and info['class'] == 'verified'
                  and info['kind'] == 'exists-trace')
            if not ok:
                theory_errors.append(f'{tid}: executability lemma {name} outcome {info["class"]} (kind {info["kind"]})')
            exec_map[name] = {'kind': info['kind'], 'outcome': info['class']}
        exec_lemma_count += len(theory['witness_lemmas'])
        theory_rows.append({
            'theory_id': tid,
            'path': path,
            'property_options': theory['property_options'],
            'executability_options': theory['executability_options'],
            'executability_option_note': theory.get('executability_option_note'),
            'property_proof': {'lemmas': prop_map, 'ok': all(v['outcome'] == 'verified' and v['kind'] == 'all-traces' for v in prop_map.values())},
            'executability_proof': {'lemmas': exec_map, 'ok': all(v['outcome'] == 'verified' and v['kind'] == 'exists-trace' for v in exec_map.values())},
            'ok': (not theory_errors and not pre['timed_out'] and not exe['timed_out']
                   and pre['returncode'] == 0 and exe['returncode'] == 0
                   and pre['summary_present'] and exe['summary_present']
                   and pre['wellformed'] and exe['wellformed']
                   and not pre['warnings'] and not exe['warnings']),
        })
        errors.extend(theory_errors)
        for pl in theory['property_lemmas']:
            lid = pl['lemma_id']
            name = pl['lemma']
            pclass = prop_map.get(name, {}).get('outcome', 'missing')
            ex_rows = []
            ex_ok = True
            for en in pl['executability']:
                ec = exec_map.get(en, {}).get('outcome', 'missing')
                ek = exec_map.get(en, {}).get('kind')
                eok = (ec == 'verified' and ek == 'exists-trace')
                ex_rows.append({'lemma': en, 'kind': ek, 'outcome': ec})
                ex_ok = ex_ok and eok
            results[lid] = {
                'lemma_id': lid,
                'theory': path,
                'lemma': name,
                'kind': 'all-traces',
                'outcome': pclass,
                'executability': ex_rows,
                'executability_ok': ex_ok,
                'mutant': pl['mutant'],
                'mutant_options': pl['mutant_options'],
                'description': pl['description'],
                'claim_ids': pl['claim_ids'],
            }
            if not ex_ok:
                errors.append(f'{tid}: property lemma {lid} lacks verified paired executability')
    ok = (not errors and all(r['outcome'] == 'verified' and r['executability_ok']
                             for r in results.values()))
    if ok:
        outcome = 'passed'
    elif saw_timeout:
        outcome = 'inconclusive'
    else:
        outcome = 'failed'
    obj = _base_result('tamarin-symbolic-proofs', ok, outcome, errors)
    obj['tool'] = {'tamarin': tools['versions'].get('tamarin'), 'maude': tools['versions'].get('maude')}
    obj['theory_count'] = len(reg['theories'])
    obj['proof_count'] = len(results)
    obj['executability_count'] = exec_lemma_count
    obj['results'] = dict(sorted(results.items()))
    obj['theories'] = theory_rows
    print(json.dumps(obj, indent=2, sort_keys=True))
    return 0 if ok else (1 if outcome == 'failed' else 2)


if __name__ == '__main__':
    raise SystemExit(main())
