#!/usr/bin/env python3
"""Mutation/sensitivity controls for Tamarin theories in this repository.

Each deterministic mutant weakens one security check/assumption and must make
its targeted lemma falsifiable. Timeouts, missing summaries or still-verified
lemmas are failures (never counted as killed).

Coverage:
- expanded draft ReInit/KeyPackage theory: 5 mutants;
- retained MDK convergence theory: 1 spoofed app-output mutant (the retained
  MDK pairing theory has its own 12-mutation/13-falsification harness in
  mdk/formal/pairing/verify_pairing.py, preserved and not modified).
"""
from __future__ import annotations
import datetime as dt, json, os, re, subprocess, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from formal_common import FORMAL, ROOT, read_yaml, sha256_file

REINIT = 'security/tamarin/reinit_keypackage_auth_v1.spthy'
CONV = 'security/tamarin/distributed_convergence_v0.spthy'
OUT_RE = re.compile(r'^  (\w+) \((?:all-traces|exists-trace)\): (.+)$', re.M)

def reinit_mutants(src: str):
    muts = []
    old = "  --[ Eq(verify(sig, <'kp', gid, slot, pk(~dev_key), kp_init_pk>, pk(~dev_key)), true),\n      KeyPackageAccepted("
    new = "  --[ KeyPackageAccepted("
    assert src.count(old) == 1
    muts.append(('MUT-TAMARIN-KP-NO-VERIFY', src.replace(old, new), 'keypackage_accept_requires_authentic_publication',
                 'Remove KeyPackage signature verification in AcceptKeyPackage'))
    old = "  --[ Eq(verify(sig, <'reinit-commit', gid_old, gid_new, rid, 'classical', 'pq'>, pk(~creator_key)), true),\n      ReInitAccepted('creator', gid_old, gid_new, rid, 'classical', 'pq')"
    new = "  --[ ReInitAccepted('creator', gid_old, gid_new, rid, 'classical', 'pq')"
    assert src.count(old) == 1
    muts.append(('MUT-TAMARIN-REINIT-NO-COMMIT-VERIFY', src.replace(old, new), 'reinit_accept_requires_creator_commit',
                 'Remove ReInit commit creator signature verification'))
    old = """rule AcceptOfferAndDerivePsk:
  [ !OldGroup('creator', gid_old, ~creator_key),
    OfferUnused('creator', gid_old, gid_new, offer),
    In(<'reinit-offer', gid_old, gid_new, offer, sig>) ]
  --[ Eq(verify(sig, <'reinit-offer', gid_old, gid_new, offer>, pk(~creator_key)), true),
      OfferAccepted(gid_old, gid_new, offer),"""
    new = """rule AcceptOfferAndDerivePsk:
  [ !OldGroup('creator', gid_old, ~creator_key),
    In(<'reinit-offer', gid_old, gid_new, offer, sig>) ]
  --[ OfferAccepted(gid_old, gid_new, offer),"""
    assert src.count(old) == 1
    muts.append(('MUT-TAMARIN-REINIT-NO-OFFER-BINDING', src.replace(old, new), 'offer_accept_requires_creator_offer',
                 'Remove offer consumption and creator signature verification on offer acceptance'))
    marker = "/* ---- Symbolic authentication / binding lemmas ---- */"
    assert src.count(marker) == 1
    downgrade_rule = """rule MutantAcceptDowngrade:
  [ !OldGroup('creator', gid_old, ~creator_key),
    !OldSuite(gid_old, 'pq'),
    Fr(~rid),
    In(gid_new) ]
  --[ ReInitAccepted('creator', gid_old, gid_new, ~rid, 'pq', 'classical') ]->
  [ ]

"""
    muts.append(('MUT-TAMARIN-REINIT-DOWNGRADE', src.replace(marker, downgrade_rule + marker), 'reinit_accept_no_downgrade',
                 'Add rule accepting pq->classical downgrade without creator commit'))
    assert src.count('WelcomeToken(') >= 2
    muts.append(('MUT-TAMARIN-REINIT-DUP-WELCOME', src.replace('WelcomeToken(', '!WelcomeToken('), 'reinit_welcome_accepted_at_most_once',
                 'Make welcome token persistent so one welcome can be accepted repeatedly'))
    return muts

def conv_mutants(src: str):
    marker = 'lemma same_input_set_converges:'
    assert src.count(marker) == 1
    spoof = """rule Mutant_Spoof_App_Output:
  [ AppOutputCandidate(run, client, app),
    !PolicyLoadedState(run) ]
  --[ AcceptedAppOutput(run, client, app, 'spoof') ]->
  [ ]

"""
    return [('MUT-TAMARIN-CONV-SPOOF-OUTPUT', src.replace(marker, spoof + marker),
             'accepted_app_output_requires_applied_branch',
             'Emit AcceptedAppOutput without an applied canonical branch or decryption binding')]

def run_mutants(theory_rel, outdir_rel, mut_entries):
    src_path = ROOT / theory_rel
    src = src_path.read_text()
    outdir = FORMAL / 'evidence' / outdir_rel / 'mutants'
    outdir.mkdir(parents=True, exist_ok=True)
    mut_dir = (ROOT / theory_rel).parent / 'mutants'
    mut_dir.mkdir(parents=True, exist_ok=True)
    return outdir, mut_dir, mut_entries(src)

def main():
    lock = read_yaml(FORMAL / 'toolchain.lock')
    tools = lock['tools']
    tamarin = tools['tamarin']['path']
    env = dict(os.environ)
    env['PATH'] = str(Path(tools['maude']['path']).parent) + os.pathsep + str(Path(tamarin).parent) + os.pathsep + '/opt/homebrew/opt/openjdk@21/bin:' + env.get('PATH', '')
    env['MAUDE_LIB'] = str(Path(tools['maude']['path']).parent)
    all_ok = True
    for claim_id, theory_rel, muts_fn in [
        ('C-SEC-03', REINIT, reinit_mutants),
        ('C-SEC-02', CONV, conv_mutants),
    ]:
        outdir, mut_dir, mutants = run_mutants(theory_rel, claim_id, muts_fn)
        results = []
        failures = []
        for mid, text, target, desc in mutants:
            src = (ROOT / theory_rel).read_text()
            if text == src:
                failures.append(f'{mid}: mutation did not change source')
                continue
            mp = mut_dir / f'{mid}.spthy'
            mp.write_text(text)
            started = dt.datetime.now(dt.timezone.utc)
            try:
                r = subprocess.run([tamarin, str(mp), f'--prove={target}', '--quit-on-warning', '--derivcheck-timeout=60'],
                                   capture_output=True, text=True, timeout=300, env=env)
                log = r.stdout + r.stderr
                rc = r.returncode
                timed_out = False
            except subprocess.TimeoutExpired as e:
                log = ((e.stdout or b'').decode() if isinstance(e.stdout, bytes) else (e.stdout or '')) + '\nTIMEOUT\n'
                rc = None
                timed_out = True
            ended = dt.datetime.now(dt.timezone.utc)
            (outdir / f'{mid}.log').write_text(f'$ {tamarin} {mp} --prove={target} --quit-on-warning --derivcheck-timeout=60\n' + log)
            outcomes = dict(OUT_RE.findall(log))
            outcome = outcomes.get(target, 'missing')
            summary_present = 'summary of summaries:' in log
            killed = (not timed_out and rc == 0 and summary_present and outcome.startswith('falsified'))
            rec = {
                'mutant_id': mid, 'description': desc, 'theory': theory_rel, 'target_lemma': target,
                'mutant_file': str(mp.relative_to(ROOT)), 'mutant_sha256': sha256_file(mp),
                'outcome': outcome, 'summary_present': summary_present, 'returncode': rc,
                'timed_out': timed_out, 'result': 'killed' if killed else 'not-killed',
                'log': f'{mid}.log', 'log_sha256': sha256_file(outdir / f'{mid}.log'),
                'timestamps': {'started': started.isoformat(), 'finished': ended.isoformat()},
            }
            (outdir / f'{mid}.json').write_text(json.dumps(rec, indent=2) + '\n')
            results.append(rec)
            print(f'{claim_id} {mid}: {target} -> {outcome} [{rec["result"]}]')
            if not killed:
                failures.append(f'{mid}: target {target} outcome {outcome!r} (expected falsified)')
        summary = {
            'claim_id': claim_id, 'controls': results, 'result': 'passed' if not failures else 'failed',
            'failures': failures, 'generated_at': dt.datetime.now(dt.timezone.utc).isoformat(),
        }
        (outdir / 'summary.json').write_text(json.dumps(summary, indent=2) + '\n')
        if failures:
            all_ok = False
            for f in failures:
                print('ERROR:', f, file=sys.stderr)
        else:
            print(f'{claim_id}: Tamarin mutation controls passed: {len(results)}/{len(results)} falsified targeted lemma')
    return 0 if all_ok else 1

if __name__ == '__main__':
    raise SystemExit(main())
