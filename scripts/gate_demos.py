#!/usr/bin/env python3
# RETIRED legacy entrypoint; kept only for historical reference.
import json as _json, sys as _sys
if __name__ == "__main__":
    _msg = {"ok": False, "status": "retired", "script": "scripts/gate_demos.py", "replacement": "scripts/verify_all.py --mode tamper-tests",
            "error": "This legacy v1 entrypoint is retired and is not authoritative evidence; use scripts/verify_all.py --mode tamper-tests."}
    if "--json" in _sys.argv:
        print(_json.dumps(_msg, sort_keys=True))
    else:
        print("RETIRED: " + _msg["error"], file=_sys.stderr)
    raise SystemExit(2)
"""Archived demonstration of CI enforcement, dependency closure, expiry and toolchain gates.

Runs real gate scripts and negative controls; exits non-zero if any expected
behavior is not observed. Any temporary file mutation is restored in finally
and verified by SHA-256.
"""
from __future__ import annotations
import json, os, shutil, subprocess, sys, tempfile
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from formal_common import FORMAL, ROOT, sha256_file
from meta_verify import check_records

def run(cmd, expect=None, cwd=ROOT, env=None):
    r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, env=env)
    out = (r.stdout or '') + (r.stderr or '')
    if expect is not None and r.returncode != expect:
        print(f'UNEXPECTED rc={r.returncode} (expected {expect}) for {cmd}\n{out}', file=sys.stderr)
        raise SystemExit(2)
    return r.returncode, out

def main():
    failures = []
    def check(name, cond, detail=''):
        print(f'[{ "PASS" if cond else "FAIL" }] {name}' + (f' :: {detail}' if detail else ''))
        if not cond:
            failures.append(name)

    print('=== 1. Meta-verifier rejects skipped/timed-out/inconclusive/unsupported/missing-summary checks ===')
    bad_cases = {
        'skipped (ran=false)': [{'name': 'tlc', 'result': 'passed', 'ran': False, 'summary': 'skipped'}],
        'timeout': [{'name': 'tlc', 'result': 'timeout', 'ran': True, 'summary': 'timeout'}],
        'inconclusive/bound-hit': [{'name': 'tlc', 'result': 'inconclusive', 'ran': True, 'summary': 'bound'}],
        'unsupported': [{'name': 'tlc', 'result': 'unsupported', 'ran': True, 'summary': 'unsupported'}],
        'missing summary': [{'name': 'tlc', 'result': 'passed', 'ran': True, 'summary': ''}],
    }
    for name, rec in bad_cases.items():
        errs = check_records(rec)
        check(f'meta_verify rejects {name}', bool(errs), '; '.join(errs))
    check('meta_verify accepts genuine passed record', check_records([{'name': 'tlc', 'result': 'passed', 'ran': True, 'summary': 'No error found'}]) == [])

    print('\n=== 2. Dependency closure / invalidation / downgrade override ===')
    rc, out = run([sys.executable, 'scripts/affected_claims.py', '--check', 'protocol/convergence.qnt'])
    check('affected_claims identifies convergence claim closure', rc == 0 and 'C-CONV-01' in out and 'BLOCKED' not in out, out.splitlines()[0] if out else '')
    target = ROOT / 'contracts' / 'clocks.md'
    orig_hash = sha256_file(target)
    backup = target.read_bytes()
    try:
        target.write_bytes(backup + b'\n<!-- simulated drift for CI gate demonstration -->\n')
        rc, out = run([sys.executable, 'scripts/affected_claims.py', '--check', 'contracts/clocks.md'])
        check('stale dependency blocks merge (exit 1 + BLOCKED)', rc == 1 and 'BLOCKED' in out and 'source hash stale: contracts/clocks.md' in out)
        rcj, outj = run([sys.executable, 'scripts/affected_claims.py', '--json', 'contracts/clocks.md'])
        data = json.loads(outj)
        blocked = sorted(data['blocked'].keys())
        cmd = [sys.executable, 'scripts/affected_claims.py', '--check', 'contracts/clocks.md']
        for cid in blocked:
            cmd += ['--override', f'{cid}=maintainer-approved override; claim downgraded and tracking issue opened']
        rc2, out2 = run(cmd)
        check('recorded override allowed only with non-empty reason and explicit downgrade notice',
              rc2 == 0 and 'maintainer must downgrade claim' in out2 and len(blocked) > 0,
              f'overridden: {", ".join(blocked)}')
        # invalid override (empty reason) must be rejected by argparse
        rc3, _ = run([sys.executable, 'scripts/affected_claims.py', '--check', 'contracts/clocks.md', '--override', 'C-CONV-01='])
        check('override without recorded reason is rejected', rc3 != 0)
    finally:
        target.write_bytes(backup)
    check('temporary mutation restored byte-identically', sha256_file(target) == orig_hash)
    rc, out = run([sys.executable, 'scripts/affected_claims.py', '--check', 'contracts/clocks.md'])
    check('restored dependency passes dependency gate', rc == 0 and 'BLOCKED' not in out)

    print('\n=== 3. 12-month evidence expiry gate ===')
    rc, out = run([sys.executable, 'scripts/validate_claims.py', '--as-of', '2028-06-01'])
    check('expired evidence fails validation on future as-of date', rc == 1 and 'expired evidence' in out, 'expected expiry errors reported')
    rc, out = run([sys.executable, 'scripts/validate_claims.py', '--as-of', '2026-12-30'])
    check('evidence valid on recorded verification date', rc == 0, out.strip().splitlines()[-1] if out.strip() else '')

    print('\n=== 4. Manifest tamper detection ===')
    src_dir = FORMAL / 'evidence' / 'C-PUB-01' / 'run-2026-12-30'
    with tempfile.TemporaryDirectory(prefix='manifest_tamper_') as td:
        dst = Path(td) / 'run'
        shutil.copytree(src_dir, dst)
        logp = dst / 'tlc.log'
        logp.write_bytes(logp.read_bytes() + b'\nTAMPERED\n')
        rc, out = run([sys.executable, 'scripts/verify_manifest.py', str(dst / 'manifest.json')])
        check('tampered artifact hash is rejected by verify_manifest', rc == 1 and 'artifact hash mismatch' in out, out.strip().splitlines()[0] if out.strip() else '')

    print('\n=== 5. Toolchain upgrade / rollback dry-run ===')
    lock_path = FORMAL / 'toolchain.lock'
    with tempfile.TemporaryDirectory(prefix='lock_dryrun_') as td:
        tmp_lock = Path(td) / 'toolchain.lock'
        shutil.copyfile(lock_path, tmp_lock)
        rc, out = run([sys.executable, 'scripts/check_toolchain.py', '--lock', str(tmp_lock)])
        check('candidate/backup lock verifies with check_toolchain', rc == 0 and 'toolchain check passed' in out)
        text = tmp_lock.read_text().replace(
            '936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88',
            '0' * 64, 1)
        tmp_lock.write_text(text)
        rc, out = run([sys.executable, 'scripts/check_toolchain.py', '--lock', str(tmp_lock)])
        check('tampered lock digest is rejected (rollback/upgrade check)', rc == 1 and 'jar sha256 mismatch' in out)
    rc, out = run([sys.executable, 'scripts/check_toolchain.py'])
    check('pinned toolchain lock verifies cleanly', rc == 0 and 'toolchain check passed' in out)

    print('\n=== 6. CODEOWNERS sync and frozen TLA+ fallback record ===')
    rc, out = run([sys.executable, 'scripts/sync_codeowners.py', '--check'])
    check('CODEOWNERS synced', rc == 0)
    fb = FORMAL / 'evidence' / 'fallback' / 'fallback-summary.json'
    if fb.exists():
        fbd = json.loads(fb.read_text())
        check('frozen generated TLA+ TLC fallback passed without Quint/Apalache',
              fbd.get('result') == 'passed' and fbd.get('quint_invoked') is False and fbd.get('apalache_invoked') is False,
              f'{len(fbd.get("models", {}))} models')
    else:
        check('frozen generated TLA+ fallback summary present', False, str(fb))

    print('\n=== 7. Committed manifests and meta-verifier ===')
    rc, out = run([sys.executable, 'scripts/verify_manifest.py', '--all'])
    check('verify_manifest --all passes', rc == 0)
    rc, out = run([sys.executable, 'scripts/meta_verify.py'])
    check('meta_verify passes on committed evidence', rc == 0, out.strip().splitlines()[-1] if out.strip() else '')

    if failures:
        print(f'\nDEMONSTRATION FAILED: {len(failures)} check(s): {failures}', file=sys.stderr)
        return 1
    print('\nAll CI/dependency/expiry/toolchain enforcement demonstrations passed.')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
