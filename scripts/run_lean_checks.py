#!/usr/bin/env python3
"""Run the three capped Lean proof targets and write evidence manifests.

Tools resolve via the hermetic toolchain descriptor/offline bundle (never the
gitignored legacy toolchain.lock). A missing or version-mismatched tool yields
structured JSON (or a clear message) and exit code 2. These proofs are retained
legacy/manual artifacts and are outside the active verify_all assurance pipeline.
"""
from __future__ import annotations
import argparse, datetime as dt, json, os, re, subprocess, sys, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402

RUN_ID = os.environ.get('FORMAL_RUN_ID', 'run-2026-12-30')
TARGETS = [
    ('C-LEAN-01', 'Selector.lean', 'selector order/totality/six-criterion order', [
        'six upstream branch-selection criteria only; no invented tie-break field',
        'symbolic branch policy fields; no crypto/computational claim']),
    ('C-LEAN-02', 'Confluence.lean', 'canonicalization/disposition confluence', [
        'total strict branch order from Selector.lean',
        'frozen finite candidate set; resolver returns an order-maximal admitted candidate',
        'no transport/external-state claim']),
    ('C-LEAN-03', 'RetainedHistory.lean', 'retained-history horizon invariant', [
        'natural-number epoch arithmetic',
        'pinned maxRewind=5 and appWindow=5 checked symbolically/parametrically',
        'no storage/crypto erasure claim']),
]


def _unsupported(reason: str, as_json: bool, run_id: str) -> int:
    obj = {"schema_version": 1, "ok": False, "available": False, "status": "unsupported",
           "tool": "lean", "error": reason, "claims": [], "run_id": run_id}
    if as_json:
        print(json.dumps(obj, indent=2, sort_keys=True))
    else:
        print(f"UNSUPPORTED: {reason}", file=sys.stderr)
    return 2


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--json', action='store_true')
    ap.add_argument('--run-id', default=RUN_ID)
    args = ap.parse_args(argv)
    try:
        resolved, via = hermetic.resolve_tool_path('lean', ROOT)
    except Exception as exc:
        return _unsupported(f"lean tool resolution failed: {type(exc).__name__}: {exc}", args.json, args.run_id)
    if resolved is None:
        return _unsupported("lean not found via toolchain descriptor/offline bundle or PATH", args.json, args.run_id)
    lean = Path(resolved)
    desc = hermetic.load_descriptor(ROOT)
    entry = next((t for t in desc.get('tools', []) if t.get('name') == 'lean'), {})
    prefix = entry.get('version_prefix') or '4.33.1'
    senv = hermetic.subprocess_env()
    try:
        vr = subprocess.run([str(lean), '--version'], capture_output=True, text=True,
                            timeout=20, env=senv, cwd=str(ROOT))
        vout = (vr.stdout + vr.stderr).strip()
    except Exception as exc:
        return _unsupported(f"lean version probe failed: {type(exc).__name__}: {exc}", args.json, args.run_id)
    if vr.returncode != 0 or prefix not in vout:
        return _unsupported(f"lean version {vout!r} does not match pinned {prefix!r}", args.json, args.run_id)
    lean_dir = ROOT / 'lean'
    failed = []
    claims = []
    for cid, fname, title, assumptions in TARGETS:
        edir = ROOT / 'evidence' / cid / args.run_id
        edir.mkdir(parents=True, exist_ok=True)
        rel_artifact = f'lean/{fname}'
        artifact = ROOT / rel_artifact
        text = artifact.read_text(encoding='utf-8')
        errors = []
        if re.search(r'\b(?:sorry|admit)\b', text):
            errors.append('proof artifact contains sorry/admit')
        env = dict(senv)
        commands = []
        logs = []
        ok = False
        with tempfile.TemporaryDirectory(prefix=f'lean_{cid}_') as td:
            td_path = Path(td)
            if cid == 'C-LEAN-02':
                cmd = [str(lean), '-o', str(td_path / 'Selector.olean'), 'lean/Selector.lean']
                portable = ['lean', '-o', '<TMP>/Selector.olean', 'lean/Selector.lean']
                r = subprocess.run(cmd, capture_output=True, text=True, timeout=120,
                                   cwd=str(ROOT), env=env)
                commands.append(' '.join(portable))
                logs.append(f'$ {" ".join(portable)}\n(exit {r.returncode})\n{r.stdout}{r.stderr}')
                if r.returncode != 0:
                    errors.append(f'Selector dependency compile failed rc={r.returncode}')
                env['LEAN_PATH'] = str(td_path)
            cmd = [str(lean), rel_artifact]
            portable = ['lean', rel_artifact]
            r = subprocess.run(cmd, capture_output=True, text=True, timeout=120,
                               cwd=str(ROOT), env=env)
            commands.append(' '.join(portable))
            logs.append(f'$ {" ".join(portable)}\n(exit {r.returncode})\n{r.stdout}{r.stderr}')
            ok = (r.returncode == 0 and not r.stdout.strip() and not r.stderr.strip() and not errors)
            if r.returncode != 0:
                errors.append(f'lean compile failed rc={r.returncode}: {r.stderr[-500:]}')
        log_text = f'Lean proof check for {cid}: {title}\n' + '\n'.join(logs) + f'\nresult: {"passed" if ok else "failed"}\n'
        (edir / 'lean.log').write_text(log_text, encoding='utf-8')
        sh = {}
        for rel in [rel_artifact] + (['lean/Selector.lean'] if cid == 'C-LEAN-02' else []) + [
                'toolchain-descriptor.json', 'toolchain-offline-manifest.json']:
            sh[rel] = hermetic.sha256_file(ROOT / rel)
        manifest = {
            'schema_version': 1, 'claim_id': cid, 'run_id': args.run_id,
            'commands': commands, 'source_hashes': sh,
            'compiled_tla_hash': 'not-applicable: Lean proof artifact',
            'tools': {
                'lean': {'version': vout, 'pinned_version_prefix': prefix, 'resolved_via': via,
                         'path': 'resolved:lean', 'sha256': hermetic.sha256_file(lean)},
            },
            'config': rel_artifact,
            'bounds': {'logic': 'Lean 4.33.1 dependent type theory (no Mathlib)',
                       'axioms': 'standard Lean kernel only', 'target': title, 'assumptions': assumptions},
            'seeds': {'deterministic': True},
            'result': 'passed' if ok else 'failed',
            'artifacts': {'lean.log': hermetic.sha256_file(edir / 'lean.log')},
            'environment': {'runner': 'hermetic descriptor resolver', 'pipeline_status': 'outside-active-verify_all'},
            'timestamps': {'started': dt.datetime.now(dt.timezone.utc).isoformat(),
                           'finished': dt.datetime.now(dt.timezone.utc).isoformat(),
                           'date': dt.date.today().isoformat()},
            'summary': f'{cid}: Lean {vout} machine-checked proof of {title} compiled cleanly with no sorry/admit; assumptions recorded in bounds and claim.' if ok else f'{cid}: Lean proof check FAILED: {"; ".join(errors)}',
        }
        (edir / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n', encoding='utf-8')
        claims.append({'claim_id': cid, 'result': 'passed' if ok else 'failed',
                       'errors': errors, 'manifest': f'evidence/{cid}/{args.run_id}/manifest.json'})
        if not ok:
            failed.append(cid)
        if not args.json:
            print(f'{cid}: ' + ('passed' if ok else 'FAILED ' + '; '.join(errors)))
    obj = {"schema_version": 1, "ok": not failed, "available": True,
           "status": "passed" if not failed else "failed", "tool": "lean",
           "version": vout, "run_id": args.run_id, "claims": claims}
    if args.json:
        print(json.dumps(obj, indent=2, sort_keys=True))
    return 1 if failed else 0


if __name__ == '__main__':
    raise SystemExit(main())
