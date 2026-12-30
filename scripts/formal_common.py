#!/usr/bin/env python3
"""Shared helpers for the Marmot formal verification scripts."""
from __future__ import annotations
import hashlib, json, os, re, sys
from pathlib import Path
import yaml

SCRIPTS = Path(__file__).resolve().parent
ROOT = SCRIPTS.parent
FORMAL = ROOT
SPEC_SOURCE = ROOT / 'spec-source'

EVIDENCE_CLASSES = {
    'specified', 'model-checked-bounded', 'proved-under-assumptions',
    'implementation-tested', 'uncovered'
}

def sha256_bytes(b: bytes) -> str:
    return hashlib.sha256(b).hexdigest()

def sha256_file(p: Path) -> str:
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()

def read_yaml(p: Path):
    with open(p, 'r', encoding='utf-8') as f:
        return yaml.safe_load(f)

def write_yaml(p: Path, data):
    p.parent.mkdir(parents=True, exist_ok=True)
    with open(p, 'w', encoding='utf-8') as f:
        yaml.safe_dump(data, f, sort_keys=False, allow_unicode=True, width=100)

def load_claims():
    claims = []
    for p in sorted((FORMAL / 'claims' / 'claims').glob('*.yaml')):
        d = read_yaml(p)
        if isinstance(d, dict):
            for c in d.get('claims', []):
                c['_source'] = str(p.relative_to(ROOT))
                claims.append(c)
        elif isinstance(d, list):
            for c in d:
                c['_source'] = str(p.relative_to(ROOT))
                claims.append(c)
    return claims

def fail(msg):
    print(f'ERROR: {msg}', file=sys.stderr)
    return False
