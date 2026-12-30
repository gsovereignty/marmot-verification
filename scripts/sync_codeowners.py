#!/usr/bin/env python3
"""Sync CODEOWNERS canonical map into .github/CODEOWNERS and fail on drift."""
from __future__ import annotations
import argparse, sys
from pathlib import Path
from formal_common import ROOT

START = '# BEGIN VERIFICATION CODEOWNERS (generated from CODEOWNERS; do not edit here)'
END = '# END VERIFICATION CODEOWNERS'

def canonical_block():
    text = (ROOT/'CODEOWNERS').read_text()
    return f'{START}\n{text.rstrip()}\n{END}\n'

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--check', action='store_true')
    args = ap.parse_args()
    target = ROOT/'.github'/'CODEOWNERS'
    block = canonical_block()
    if args.check:
        if not target.exists():
            print('ERROR: .github/CODEOWNERS missing', file=sys.stderr); return 1
        cur = target.read_text()
        if START not in cur or END not in cur:
            print('ERROR: verification CODEOWNERS block missing from .github/CODEOWNERS', file=sys.stderr); return 1
        existing = cur[cur.index(START):cur.index(END)+len(END)] + '\n'
        if existing != block:
            print('ERROR: .github/CODEOWNERS verification block is out of sync', file=sys.stderr); return 1
        print('CODEOWNERS in sync')
        return 0
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists():
        cur = target.read_text()
        if START in cur and END in cur:
            pre = cur[:cur.index(START)]
            post = cur[cur.index(END)+len(END):].lstrip('\n')
            new = pre + block + (('\n' + post) if post else '')
        else:
            new = cur.rstrip() + '\n\n' + block
    else:
        new = block
    target.write_text(new)
    print(f'synced {target}')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
