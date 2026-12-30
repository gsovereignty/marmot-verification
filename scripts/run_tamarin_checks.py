#!/usr/bin/env python3
"""Run Tamarin proofs for existing and expanded symbolic security theories.

Existing MDK theories are retained verbatim, with their stated scope limits.
Convergence lemmas are split into parallel independent chunks (theory has no
[reuse] dependencies); pairing is proved as a whole to preserve [reuse] order.
Any timeout, non-verified lemma or missing summary is a failure.
"""
from __future__ import annotations
import concurrent.futures, datetime as dt, json, os, re, subprocess, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from formal_common import FORMAL, ROOT, read_yaml, sha256_file

RUN_ID = 'run-2026-12-30'
LEMMA_DECL_RE = re.compile(r'^\s*lemma\s+(\w+)(?:\s*\[[^\]]+\])?\s*:', re.M)
OUTCOME_RE = re.compile(r'^  (\w+) \((?:all-traces|exists-trace)\): (.+)$', re.M)
SUMMARY_RE = re.compile(r'^summary of summaries:', re.M)
LOOP_CRASH_RE = re.compile(r'^tamarin-prover: <<loop>>$', re.M)

def declared_lemmas(path):
    text = path.read_text()
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)
    text = re.sub(r'//.*', '', text)
    return LEMMA_DECL_RE.findall(text)

def run_chunk(tamarin, env, theory, lemmas, timeout, log_path):
    cmd = [tamarin, str(theory)]
    for l in lemmas:
        cmd.append(f'--prove={l}')
    cmd += ['--quit-on-warning', '--derivcheck-timeout=60']
    started = dt.datetime.now(dt.timezone.utc)
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, env=env)
        rc = r.returncode
        out = r.stdout + r.stderr
        timed_out = False
    except subprocess.TimeoutExpired as e:
        rc = None
        out = ((e.stdout or b'').decode() if isinstance(e.stdout, bytes) else (e.stdout or '')) + ((e.stderr or b'').decode() if isinstance(e.stderr, bytes) else (e.stderr or ''))
        out += '\nTIMEOUT\n'
        timed_out = True
    ended = dt.datetime.now(dt.timezone.utc)
    log_path.write_text(f'$ {" ".join(cmd)}\n' + out)
    summary = 'summary of summaries:' in out
    outcomes = dict(OUTCOME_RE.findall(out))
    verified = {l: outcomes.get(l, '').startswith('verified') for l in lemmas}
    return {
        'command': cmd, 'returncode': rc, 'timed_out': timed_out,
        'summary_present': summary, 'outcomes': {l: outcomes.get(l, 'missing') for l in lemmas},
        'verified': verified, 'all_verified': all(verified.values()),
        'started': started.isoformat(), 'ended': ended.isoformat(), 'log': log_path.name,
    }

def main():
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument('--claim', action='append', default=[], help='Run only one claim ID (CI matrix)')
    ap.add_argument('--run-id', default=RUN_ID)
    args = ap.parse_args()
    run_id = args.run_id
    lock = read_yaml(FORMAL / 'toolchain.lock')
    tools = lock['tools']
    tamarin = tools['tamarin']['path']
    env = dict(os.environ)
    env['PATH'] = str(Path(tools['maude']['path']).parent) + os.pathsep + str(Path(tamarin).parent) + os.pathsep + '/opt/homebrew/opt/openjdk@21/bin:' + env.get('PATH', '')
    env['MAUDE_LIB'] = str(Path(tools['maude']['path']).parent)
    configs = [
        ('C-SEC-01', 'security/pairing/device_pairing_v1.spthy', 2400, 1,
         'Dolev-Yao symbolic attacker as scoped in retained MDK pairing theory; ideal signatures/hashes/code comparison; no 42-bit SAS quantification; no timers/crashes/Rust refinement; no computational proof'),
        ('C-SEC-02', 'security/tamarin/distributed_convergence_v0.spthy', 1500, 10,
         'zero network adversary closed-fixture convergence theory retained from MDK; ideal symbolic scores/eligibility/anchors; no MLS/crypto/OpenMLS/wire; no timers/crashes/Move semantics; no Rust refinement; no computational proof'),
        ('C-SEC-03', 'security/tamarin/reinit_keypackage_auth_v1.spthy', 300, 1,
         'Dolev-Yao symbolic attacker with ideal signatures/hashing; draft ReInit/KeyPackage semantics only; no PSK/key secrecy; no MLS/crypto internals; no timers/crashes/Rust refinement; no computational proof'),
    ]
    all_ok = True
    for cid, rel_theory, timeout, chunks_n, scope in configs:
        if args.claim and cid not in args.claim:
            continue
        theory = ROOT / rel_theory
        edir = FORMAL / 'evidence' / cid / run_id
        edir.mkdir(parents=True, exist_ok=True)
        lemmas = declared_lemmas(theory)
        if not lemmas or len(lemmas) != len(set(lemmas)):
            print(f'ERROR: invalid lemma inventory in {rel_theory}', file=sys.stderr)
            all_ok = False
            continue
        if chunks_n <= 1 or len(lemmas) <= 1:
            chunks = [lemmas]
        else:
            chunks = [lemmas[i::chunks_n] for i in range(chunks_n)]
        started = dt.datetime.now(dt.timezone.utc)
        results = []
        with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, chunks_n if chunks_n > 1 else 1)) as ex:
            futs = [ex.submit(run_chunk, tamarin, env, theory, ch, timeout, edir / f'chunk-{i:02d}.log') for i, ch in enumerate(chunks)]
            for f in concurrent.futures.as_completed(futs):
                results.append(f.result())
        ended = dt.datetime.now(dt.timezone.utc)
        results.sort(key=lambda r: r['log'])
        combined = []
        for i, r in enumerate(results):
            combined.append(f'===== chunk/run {i} =====\n$ {" ".join(r["command"])}\n')
            combined.append((edir / r['log']).read_text())
        logs_names = [r['log'] for r in results]
        (edir / 'tamarin.log').write_text('\n'.join(combined))
        ok = all(r['all_verified'] and r['summary_present'] and not r['timed_out'] for r in results)
        summary_data = {
            'claim_id': cid, 'theory': rel_theory, 'lemma_count': len(lemmas),
            'chunks': len(chunks), 'result': 'passed' if ok else 'failed',
            'lemmas': {l: ('verified' if all(r['outcomes'].get(l, '').startswith('verified') for r in results if l in r['outcomes']) else 'not-verified') for l in lemmas},
            'tasks': results,
            'timestamps': {'started': started.isoformat(), 'finished': ended.isoformat()},
        }
        (edir / 'tamarin-summary.json').write_text(json.dumps(summary_data, indent=2) + '\n')
        artifacts = {'tamarin.log': sha256_file(edir / 'tamarin.log'), 'tamarin-summary.json': sha256_file(edir / 'tamarin-summary.json')}
        for ln in logs_names:
            artifacts[ln] = sha256_file(edir / ln)
        sh = {rel_theory: sha256_file(theory), 'toolchain.lock': sha256_file(FORMAL / 'toolchain.lock')}
        manifest = {
            'schema_version': 1,
            'claim_id': cid,
            'run_id': run_id,
            'commands': [r['command'] for r in results],
            'source_hashes': sh,
            'compiled_tla_hash': 'not-applicable: Tamarin symbolic theory',
            'tools': {
                'tamarin': {'version': tools['tamarin']['version'], 'sha256': tools['tamarin']['sha256'], 'path': tamarin},
                'maude': {'version': tools['maude']['version'], 'sha256': tools['maude']['sha256'], 'path': tools['maude']['path']},
            },
            'config': rel_theory,
            'bounds': {'attacker': 'Dolev-Yao symbolic', 'scope_and_idealizations': scope, 'timeout_seconds_per_task': timeout, 'chunks': len(chunks)},
            'seeds': {'transient_fresh_generation': 'Tamarin fresh names symbolic; deterministic prover'},
            'result': 'passed' if ok else 'failed',
            'artifacts': artifacts,
            'environment': {'runner': 'local runner', 'hostname': os.uname().nodename},
            'timestamps': {'started': started.isoformat(), 'finished': ended.isoformat(), 'date': dt.date.today().isoformat()},
            'summary': f'{cid}: {len(lemmas)} Tamarin lemma(s) across {len(chunks)} task(s) all verified under recorded symbolic assumptions' if ok else f'{cid}: Tamarin verification FAILED or incomplete; see tamarin-summary.json',
        }
        (edir / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')
        print(f'{cid}: {len(lemmas)} lemmas, {len(chunks)} task(s): ' + ('passed' if ok else 'FAILED'))
        if not ok:
            all_ok = False
    return 0 if all_ok else 1

if __name__ == '__main__':
    raise SystemExit(main())
