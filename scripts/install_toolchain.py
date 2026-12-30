#!/usr/bin/env python3
# RETIRED legacy entrypoint; kept only for historical reference.
import json as _json, sys as _sys
if __name__ == "__main__":
    _msg = {"ok": False, "status": "retired", "script": "scripts/install_toolchain.py", "replacement": "scripts/hermetic.py + pinned offline toolchain archive",
            "error": "This legacy v1 entrypoint is retired and is not authoritative evidence; use scripts/hermetic.py + pinned offline toolchain archive."}
    if "--json" in _sys.argv:
        print(_json.dumps(_msg, sort_keys=True))
    else:
        print("RETIRED: " + _msg["error"], file=_sys.stderr)
    raise SystemExit(2)
"""Install only pinned release artifacts with checksum verification.

Local runs already have the toolchain; this script supports CI provisioning.
"""
from __future__ import annotations
import argparse, hashlib, os, subprocess, sys, urllib.request
from pathlib import Path
from formal_common import FORMAL, read_yaml, sha256_file

DOWNLOAD_PINS = {
    'tla2tools': ('https://github.com/tlaplus/tlaplus/releases/download/v1.7.4/tla2tools.jar', '936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88'),
    'apalache': ('https://github.com/informalsystems/apalache/releases/download/v0.62.4/apalache.tgz', '8ac8488422c30d552735bae11b92a2d014d8e02e8608702acc08f9a2d8a9abb2'),
}

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--verify-only', action='store_true')
    args = ap.parse_args()
    lock = read_yaml(FORMAL/'toolchain.lock')
    print('Pinned installer: verify existing toolchain or download pinned artifacts by SHA-256.')
    print('Quint: npm ci with @informalsystems/quint@0.35.1 (integrity in toolchain.lock)')
    print('Lean: elan toolchain leanprover/lean4:v4.33.1')
    if args.verify_only:
        rc = subprocess.run([sys.executable, str(FORMAL/'scripts'/'check_toolchain.py')]).returncode
        return rc
    print('No downloads required when check_toolchain.py passes; CI must pin runner images and caches.')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
