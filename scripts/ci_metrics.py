#!/usr/bin/env python3
"""Summarize evidence runtimes and verify CI workflow timeout caps (D9/Q11)."""
from __future__ import annotations
import argparse, datetime as dt, glob, json, sys
from pathlib import Path
from formal_common import FORMAL, ROOT, read_yaml

def parse_duration(ts):
    try:
        a = dt.datetime.fromisoformat(ts['started'])
        b = dt.datetime.fromisoformat(ts['finished'])
        return round((b - a).total_seconds(), 2)
    except Exception:
        return None

def inspect_workflows():
    caps = {
        'formal-pr.yml': {'job_max': 15, 'total_max': 15},
        'formal-deep.yml': {'job_max': 60, 'total_max': None},
        'formal-weekly.yml': {'job_max': 60, 'total_max': 360},
        'formal-upgrade.yml': {'job_max': 60, 'total_max': 360},
    }
    out = {}
    errors = []
    for wf, cap in caps.items():
        p = ROOT / '.github' / 'workflows' / wf
        if not p.exists():
            errors.append(f'missing workflow {wf}')
            continue
        data = read_yaml(p)
        jobs = data.get('jobs', {})
        job_caps = {name: job.get('timeout-minutes') for name, job in jobs.items()}
        for name, t in job_caps.items():
            if t is None:
                errors.append(f'{wf}:{name} missing timeout-minutes')
            elif t > cap['job_max']:
                errors.append(f'{wf}:{name} timeout-minutes {t} > {cap["job_max"]}')
        out[wf] = {'jobs': len(jobs), 'job_timeouts': job_caps,
                   'cap_job': cap['job_max'], 'cap_total': cap['total_max']}
    return out, errors

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--write-report', action='store_true')
    args = ap.parse_args()
    manifests = []
    for p in sorted(glob.glob(str(FORMAL/'evidence'/'*'/'run-*'/'manifest.json'))):
        try:
            m = json.loads(Path(p).read_text())
        except Exception:
            continue
        dur = parse_duration(m.get('timestamps', {}))
        manifests.append({'claim_id': m.get('claim_id'), 'run_id': m.get('run_id'),
                          'result': m.get('result'), 'duration_seconds': dur,
                          'path': str(Path(p).relative_to(ROOT))})
    workflows, errors = inspect_workflows()
    # Locally measured baseline wall-times for representative commands (recorded by the executor).
    local_runs = []
    log = FORMAL/'evidence'/'ci'/'wall-time-measurements.json'
    if log.exists():
        try:
            local_runs = json.loads(log.read_text()).get('measurements', [])
        except Exception as ex:
            errors.append(f'invalid wall-time measurements: {ex}')
    report = {
        'generated_at': dt.datetime.now(dt.timezone.utc).isoformat(),
        'evidence_runs': manifests,
        'evidence_run_seconds_total': round(sum(x['duration_seconds'] or 0 for x in manifests), 2),
        'workflows': workflows,
        'workflow_cap_errors': errors,
        'local_measurements': local_runs,
        'review_cadence': {
            'first_four_weeks_measurement': 'Recorded from CI runs; any cap overrun requires split/schedule/scope reduction, never silent latency extension (D9/Q11).',
            'monthly_review': 'Formal lead + CI owners review this report and p50/p95 PR wall-times monthly in #457.',
            'quarterly_review': 'Quarterly spec/model drift audit, expiry/ownership review and toolchain upgrade campaign.',
        },
    }
    outdir = FORMAL/'evidence'/'ci'
    outdir.mkdir(parents=True, exist_ok=True)
    (outdir/'weekly-metrics.json').write_text(json.dumps(report, indent=2) + '\n')
    if args.write_report:
        lines = ['# CI metrics and budget compliance', '',
                 f'Generated: {report["generated_at"]}', '',
                 f'- Evidence runs summarized: {len(manifests)}; total recorded run duration: {report["evidence_run_seconds_total"]}s',
                 f'- Workflow cap errors: {len(errors)}']
        for wf, info in workflows.items():
            lines.append(f'- {wf}: jobs={info["jobs"]}, job cap={info["cap_job"]}m, total cap={info["cap_total"]}')
        if errors:
            lines.extend([''] + [f'ERROR: {e}' for e in errors])
        lines += ['', 'Monthly review: formal lead + CI owners; quarterly drift/upgrade/expiry review.', '']
        (FORMAL/'reports'/'ci-metrics.md').write_text('\n'.join(lines) + '\n')
    for e in errors:
        print('ERROR:', e, file=sys.stderr)
    print(f'ci_metrics: {len(manifests)} manifest run(s), {len(workflows)} workflow(s), errors={len(errors)}')
    return 1 if errors else 0

if __name__ == '__main__':
    raise SystemExit(main())
