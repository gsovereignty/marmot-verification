#!/usr/bin/env python3
"""Tamarin killing-mutant controls for every registered property lemma.

Reads the same `spec/tamarin.yaml` registry as `run_tamarin_checks.py`, runs the
static mutant theory under `security/tamarin/mutants/` against its target
property lemma, and requires the target to be falsified (a found counterexample
trace) with rc 0, a present summary, successful wellformedness checks and no
warnings/timeouts. A survivor or inconclusive result fails closed.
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


def _base_result(ok: bool, outcome: str, errors: list):
    return {
        'schema_version': 1,
        'checker': 'tamarin-mutation-controls',
        'ok': ok,
        'outcome': outcome,
        'available': outcome != 'unsupported',
        'tool': {},
        'total': 0,
        'killed': 0,
        'survived': [],
        'inconclusive': [],
        'mutants': {},
        'errors': errors,
        'truncated': False,
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--json', action='store_true')
    ap.add_argument('--jobs', type=int, default=4)
    ap.add_argument('--timeout', type=int, default=900, help='per-mutant timeout in seconds')
    args = ap.parse_args(argv)
    try:
        reg, static_errors = tr.load_registry(ROOT)
    except Exception as exc:
        reg, static_errors = None, [f'tamarin registry load failed: {type(exc).__name__}']
    if static_errors:
        obj = _base_result(False, 'failed', static_errors)
        print(json.dumps(obj, indent=2, sort_keys=True))
        return 1
    tools, terr = run.resolve_tools(ROOT)
    if tools is None:
        obj = _base_result(False, 'unsupported', [terr])
        print(json.dumps(obj, indent=2, sort_keys=True))
        return 2
    tasks = []
    for theory in reg['theories']:
        for pl in theory['property_lemmas']:
            tasks.append((theory['theory_id'], pl))

    def _run(task):
        tid, pl = task
        opts = list(pl.get('mutant_options') or [])
        res = run.run_invocation(tools['tamarin'], tools['env'], ROOT, pl['mutant'],
                                 [pl['lemma']], opts, args.timeout)
        return tid, pl, res

    rows = {}
    errors = []
    saw_timeout = False
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as ex:
        for tid, pl, res in ex.map(_run, tasks):
            lid = pl['lemma_id']
            info = res['outcomes'].get(pl['lemma'], {'kind': None, 'class': 'missing'})
            if res['timed_out']:
                saw_timeout = True
            killed = (not res['timed_out'] and res['returncode'] == 0
                      and res['summary_present'] and res['wellformed']
                      and not res['warnings']
                      and info.get('class') == 'falsified'
                      and info.get('kind') == 'all-traces')
            reasons = []
            if res['timed_out']:
                reasons.append('timeout')
            if res['returncode'] != 0:
                reasons.append(f'exit {res["returncode"]}')
            if not res['summary_present']:
                reasons.append('summary_missing')
            if not res['wellformed']:
                reasons.append('wellformedness_missing')
            if res['warnings']:
                reasons.append('warning_or_error')
            if info.get('class') != 'falsified':
                reasons.append(f'target_{info.get("class")}')
            if info.get('kind') != 'all-traces':
                reasons.append(f'target_kind_{info.get("kind")}')
            rows[lid] = {
                'lemma_id': lid,
                'theory': pl['theory'] if 'theory' in pl else None,
                'mutant': pl['mutant'],
                'lemma': pl['lemma'],
                'options': list(pl.get('mutant_options') or []),
                'outcome': info.get('class', 'missing'),
                'killed': bool(killed),
                'reasons': sorted(reasons),
            }
            if not killed:
                errors.append(f'{lid}: mutant {pl["mutant"]} not killed (' +
                              (', '.join(sorted(reasons)) or 'unknown') + ')')
    # add theory path to rows deterministically
    for theory in reg['theories']:
        for pl in theory['property_lemmas']:
            rows[pl['lemma_id']]['theory'] = theory['path']
    total = len(rows)
    killed_n = sum(1 for r in rows.values() if r['killed'])
    survived = sorted(lid for lid, r in rows.items() if not r['killed'] and r['outcome'] != 'missing'
                      and 'timeout' not in r['reasons'])
    inconclusive = sorted(lid for lid, r in rows.items() if 'timeout' in r['reasons'])
    ok = (total > 0 and killed_n == total and not errors)
    if ok:
        outcome = 'passed'
    elif saw_timeout:
        outcome = 'inconclusive'
    else:
        outcome = 'failed'
    obj = _base_result(ok, outcome, errors)
    obj['tool'] = {'tamarin': tools['versions'].get('tamarin'), 'maude': tools['versions'].get('maude')}
    obj['total'] = total
    obj['killed'] = killed_n
    obj['survived'] = survived
    obj['inconclusive'] = inconclusive
    obj['mutants'] = dict(sorted(rows.items()))
    print(json.dumps(obj, indent=2, sort_keys=True))
    return 0 if ok else (1 if outcome == 'failed' else 2)


if __name__ == '__main__':
    raise SystemExit(main())
