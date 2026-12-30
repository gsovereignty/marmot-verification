#!/usr/bin/env python3
"""Combined drift check: clause hashes, claim/manifest validity, CODEOWNERS sync, SC baseline."""
from __future__ import annotations
import subprocess, sys
from pathlib import Path
from formal_common import FORMAL, read_yaml
SCRIPTS = Path(__file__).resolve().parent

def main():
    rc = 0
    checks = [
        ('generate_spec_artifacts.py', ['--check']),
        ('property_checks.py', ['--json']),
        ('validate_bounds.py', ['--json']),
        ('validate_clauses.py', []),
        ('validate_claims.py', []),
        ('sync_codeowners.py', ['--check']),
    ]
    for script, extra in checks:
        r = subprocess.run([sys.executable, str(SCRIPTS/script), *extra])
        if r.returncode != 0:
            print(f'DRIFT CHECK FAILED: {script}', file=sys.stderr)
            rc = 1
    sc = read_yaml(FORMAL/'claims'/'scenarios.yaml')
    scenarios = sc.get('scenarios', [])
    if len(scenarios) != 83:
        print(f'DRIFT CHECK FAILED: scenario count {len(scenarios)} != 83', file=sys.stderr)
        rc = 1
    base = sc.get('baseline_counts', {})
    if base.get('Unverified') != 78 or base.get('External assumption') != 5:
        print(f'DRIFT CHECK FAILED: SC baseline counts changed: {base}', file=sys.stderr)
        rc = 1
    return rc

if __name__ == '__main__':
    raise SystemExit(main())
