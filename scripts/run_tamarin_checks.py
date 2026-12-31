#!/usr/bin/env python3
"""Run Tamarin proofs for existing and expanded symbolic security theories.

Tools resolve via the hermetic toolchain descriptor/offline bundle (never the
gitignored legacy toolchain.lock). Missing tools return structured JSON and
exit code 2. These proofs are retained legacy/manual artifacts and are outside
the active verify_all assurance pipeline.
"""
from __future__ import annotations
import argparse, concurrent.futures, datetime as dt, json, os, re, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402

RUN_ID = 'run-2026-12-30'
LEMMA_DECL_RE = re.compile(r'^\s*lemma\s+(\w+)(?:\s*\[[^\]]+\])?\s*:', re.M)
OUTCOME_RE = re.compile(r'^  (\w+) \((?:all-traces|exists-trace)\): (.+)$', re.M)


def _unsupported(reason: str, as_json: bool, run_id: str) -> int:
    obj = {"schema_version": 1, "ok": False, "available": False, "status": "unsupported",
           "tool": "tamarin", "error": reason, "claims": [], "run_id": run_id}
    if as_json:
        print(json.dumps(obj, indent=2, sort_keys=True))
    else:
        print(f"UNSUPPORTED: {reason}", file=sys.stderr)
    return 2


def declared_lemmas(path):
    text = path.read_text(encoding='utf-8')
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)
    text = re.sub(r'//.*', '', text)
    return LEMMA_DECL_RE.findall(text)


def run_chunk(tamarin, env, rel_theory, lemmas, timeout, log_path):
    cmd = [str(tamarin), rel_theory]
    for l in lemmas:
        cmd.append(f'--prove={l}')
    cmd += ['--quit-on-warning', '--derivcheck-timeout=60']
    portable = ['tamarin-prover', rel_theory] + cmd[2:]
    started = dt.datetime.now(dt.timezone.utc)
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, env=env, cwd=str(ROOT))
        rc = r.returncode
        out = r.stdout + r.stderr
        timed_out = False
    except subprocess.TimeoutExpired as e:
        rc = None
        out = ((e.stdout or b'').decode() if isinstance(e.stdout, bytes) else (e.stdout or '')) + ((e.stderr or b'').decode() if isinstance(e.stderr, bytes) else (e.stderr or ''))
        out += '\nTIMEOUT\n'
        timed_out = True
    ended = dt.datetime.now(dt.timezone.utc)
    log_path.write_text(f'$ {" ".join(portable)}\n' + out, encoding='utf-8')
    summary = 'summary of summaries:' in out
    outcomes = dict(OUTCOME_RE.findall(out))
    verified = {l: outcomes.get(l, '').startswith('verified') for l in lemmas}
    return {
        'command': portable, 'returncode': rc, 'timed_out': timed_out,
        'summary_present': summary, 'outcomes': {l: outcomes.get(l, 'missing') for l in lemmas},
        'verified': verified, 'all_verified': all(verified.values()),
        'started': started.isoformat(), 'ended': ended.isoformat(), 'log': log_path.name,
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--claim', action='append', default=[], help='Run only one claim ID (CI matrix)')
    ap.add_argument('--run-id', default=RUN_ID)
    ap.add_argument('--json', action='store_true')
    args = ap.parse_args(argv)
    run_id = args.run_id
    try:
        tam_res, tam_via = hermetic.resolve_tool_path('tamarin', ROOT)
        maude_res, maude_via = hermetic.resolve_tool_path('maude', ROOT)
    except Exception as exc:
        return _unsupported(f"tamarin tool resolution failed: {type(exc).__name__}: {exc}", args.json, run_id)
    if tam_res is None or maude_res is None:
        missing = [n for n, v in (('tamarin', tam_res), ('maude', maude_res)) if v is None]
        return _unsupported("missing required tool(s): " + ", ".join(missing), args.json, run_id)
    tamarin = Path(tam_res)
    maude = Path(maude_res)
    desc = hermetic.load_descriptor(ROOT)
    entries = {t.get('name'): t for t in desc.get('tools', [])}
    env = hermetic.subprocess_env()
    env['PATH'] = str(maude.parent) + os.pathsep + str(tamarin.parent) + os.pathsep + env.get('PATH', '')
    env['MAUDE_LIB'] = str(maude.parent)
    configs = [
        ('C-SEC-01', 'security/pairing/device_pairing_v1.spthy', 2400, 1,
         'Dolev-Yao symbolic attacker as scoped in retained MDK pairing theory; ideal signatures/hashes/code comparison; no 42-bit SAS quantification; no timers/crashes/Rust refinement; no computational proof'),
        ('C-SEC-02', 'security/tamarin/distributed_convergence_v0.spthy', 1500, 10,
         'zero network adversary closed-fixture convergence theory retained from MDK; ideal symbolic scores/eligibility/anchors; no MLS/crypto/OpenMLS/wire; no timers/crashes/Move semantics; no Rust refinement; no computational proof'),
        ('C-SEC-03', 'security/tamarin/reinit_keypackage_auth_v1.spthy', 300, 1,
         'Dolev-Yao symbolic attacker with ideal signatures/hashing; draft ReInit/KeyPackage semantics only; no PSK/key secrecy; no MLS/crypto internals; no timers/crashes/Rust refinement; no computational proof'),
    ]
    all_ok = True
    claims = []
    unknown = sorted(set(args.claim) - {c[0] for c in configs})
    if unknown:
        # An unknown claim id must not pass with zero claims executed.
        obj = {"schema_version": 1, "ok": False, "available": True, "status": "failed", "tool": "tamarin",
               "error": "unknown claim id(s): " + ", ".join(unknown), "claims": [], "run_id": run_id}
        print(json.dumps(obj, indent=2, sort_keys=True) if args.json else obj["error"])
        return 2
    for cid, rel_theory, timeout, chunks_n, scope in configs:
        if args.claim and cid not in args.claim:
            continue
        theory = ROOT / rel_theory
        edir = ROOT / 'evidence' / cid / run_id
        edir.mkdir(parents=True, exist_ok=True)
        lemmas = declared_lemmas(theory)
        if not lemmas or len(lemmas) != len(set(lemmas)):
            msg = f'invalid lemma inventory in {rel_theory}'
            if not args.json:
                print(f'ERROR: {msg}', file=sys.stderr)
            all_ok = False
            claims.append({'claim_id': cid, 'result': 'failed', 'error': msg})
            continue
        if chunks_n <= 1 or len(lemmas) <= 1:
            chunks = [lemmas]
        else:
            chunks = [lemmas[i::chunks_n] for i in range(chunks_n)]
        started = dt.datetime.now(dt.timezone.utc)
        results = []
        with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, chunks_n if chunks_n > 1 else 1)) as ex:
            futs = [ex.submit(run_chunk, tamarin, env, rel_theory, ch, timeout, edir / f'chunk-{i:02d}.log') for i, ch in enumerate(chunks)]
            for f in concurrent.futures.as_completed(futs):
                results.append(f.result())
        ended = dt.datetime.now(dt.timezone.utc)
        results.sort(key=lambda r: r['log'])
        combined = []
        for i, r in enumerate(results):
            combined.append(f'===== chunk/run {i} =====\n$ {" ".join(r["command"])}\n')
            combined.append((edir / r['log']).read_text(encoding='utf-8'))
        logs_names = [r['log'] for r in results]
        (edir / 'tamarin.log').write_text('\n'.join(combined), encoding='utf-8')
        ok = all(r['all_verified'] and r['summary_present'] and not r['timed_out'] for r in results)
        lemma_states = {l: ('verified' if all(r['outcomes'].get(l, '').startswith('verified') for r in results if l in r['outcomes']) else 'not-verified') for l in lemmas}
        summary_data = {
            'claim_id': cid, 'theory': rel_theory, 'lemma_count': len(lemmas),
            'chunks': len(chunks), 'result': 'passed' if ok else 'failed',
            'lemmas': lemma_states, 'tasks': results,
            'timestamps': {'started': started.isoformat(), 'finished': ended.isoformat()},
        }
        (edir / 'tamarin-summary.json').write_text(json.dumps(summary_data, indent=2) + '\n', encoding='utf-8')
        artifacts = {'tamarin.log': hermetic.sha256_file(edir / 'tamarin.log'),
                     'tamarin-summary.json': hermetic.sha256_file(edir / 'tamarin-summary.json')}
        for ln in logs_names:
            artifacts[ln] = hermetic.sha256_file(edir / ln)
        sh = {rel_theory: hermetic.sha256_file(theory),
              'toolchain-descriptor.json': hermetic.sha256_file(ROOT / 'toolchain-descriptor.json'),
              'toolchain-offline-manifest.json': hermetic.sha256_file(ROOT / 'toolchain-offline-manifest.json')}
        manifest = {
            'schema_version': 1, 'claim_id': cid, 'run_id': run_id,
            'commands': [r['command'] for r in results], 'source_hashes': sh,
            'compiled_tla_hash': 'not-applicable: Tamarin symbolic theory',
            'tools': {
                'tamarin': {'version': (entries.get('tamarin') or {}).get('version_prefix'),
                            'resolved_via': tam_via, 'path': 'resolved:tamarin',
                            'sha256': hermetic.sha256_file(tamarin)},
                'maude': {'version': (entries.get('maude') or {}).get('version_prefix'),
                          'resolved_via': maude_via, 'path': 'resolved:maude',
                          'sha256': hermetic.sha256_file(maude)},
            },
            'config': rel_theory,
            'bounds': {'attacker': 'Dolev-Yao symbolic', 'scope_and_idealizations': scope,
                       'timeout_seconds_per_task': timeout, 'chunks': len(chunks)},
            'seeds': {'transient_fresh_generation': 'Tamarin fresh names symbolic; deterministic prover'},
            'result': 'passed' if ok else 'failed',
            'artifacts': artifacts,
            'environment': {'runner': 'hermetic descriptor resolver', 'pipeline_status': 'outside-active-verify_all'},
            'timestamps': {'started': started.isoformat(), 'finished': ended.isoformat(),
                           'date': dt.date.today().isoformat()},
            'summary': f'{cid}: {len(lemmas)} Tamarin lemma(s) across {len(chunks)} task(s) all verified under recorded symbolic assumptions' if ok else f'{cid}: Tamarin verification FAILED or incomplete; see tamarin-summary.json',
        }
        (edir / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n', encoding='utf-8')
        claims.append({'claim_id': cid, 'result': 'passed' if ok else 'failed',
                       'lemma_count': len(lemmas), 'chunks': len(chunks),
                       'lemmas': lemma_states, 'summary': manifest['summary'],
                       'manifest': f'evidence/{cid}/{run_id}/manifest.json'})
        if not args.json:
            print(f'{cid}: {len(lemmas)} lemmas, {len(chunks)} task(s): ' + ('passed' if ok else 'FAILED'))
        if not ok:
            all_ok = False
    obj = {"schema_version": 1, "ok": all_ok, "available": True,
           "status": "passed" if all_ok else "failed", "tool": "tamarin",
           "run_id": run_id, "claims": claims}
    if args.json:
        print(json.dumps(obj, indent=2, sort_keys=True))
    return 0 if all_ok else 1


if __name__ == '__main__':
    raise SystemExit(main())
