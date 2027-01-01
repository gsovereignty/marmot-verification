#!/usr/bin/env python3
"""Shared hermetic Tamarin invocation and summary parsing helpers."""
from __future__ import annotations

import os
import re
import subprocess
from pathlib import Path

import hermetic

OUTCOME_RE = re.compile(
    r"(?m)^  ([A-Za-z_][A-Za-z0-9_']*) \((all-traces|exists-trace)\): (.+?)\s*$"
)
WARNING_RE = re.compile(r"(?m)^(?:WARNING|Error):", re.I)


def resolve_tools(root: Path):
    try:
        tam_res, _ = hermetic.resolve_tool_path('tamarin', root)
        maude_res, _ = hermetic.resolve_tool_path('maude', root)
    except Exception as exc:
        return None, f"tamarin tool resolution failed: {type(exc).__name__}: {exc}"
    if tam_res is None or maude_res is None:
        missing = [n for n, v in (('tamarin', tam_res), ('maude', maude_res)) if v is None]
        return None, "missing required tool(s): " + ", ".join(missing)
    tamarin = Path(tam_res)
    maude = Path(maude_res)
    desc = hermetic.load_descriptor(root)
    entries = {t.get('name'): t for t in desc.get('tools', [])}
    env = hermetic.subprocess_env(root=root)
    env['PATH'] = str(maude.parent) + os.pathsep + str(tamarin.parent) + os.pathsep + env.get('PATH', '')
    env['MAUDE_LIB'] = str(maude.parent)
    versions = {
        'tamarin': (entries.get('tamarin') or {}).get('version_prefix'),
        'maude': (entries.get('maude') or {}).get('version_prefix'),
    }
    return {'tamarin': tamarin, 'maude': maude, 'env': env, 'versions': versions}, None


def classify_result(result):
    if result is None:
        return 'missing'
    if result.startswith('verified'):
        return 'verified'
    if result.startswith('falsified'):
        return 'falsified'
    if result.startswith('analysis incomplete'):
        return 'incomplete'
    return 'other'


def run_invocation(tamar_bin: Path, env: dict, root: Path, theory_rel: str,
                   lemmas: list, options: list, timeout_s: int):
    cmd = [str(tamar_bin), theory_rel]
    cmd += [f'--prove={l}' for l in lemmas]
    cmd += list(options)
    cmd += ['--quit-on-warning', '--derivcheck-timeout=60']
    timed_out = False
    rc = None
    out = ''
    err = ''
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout_s,
                           env=env, cwd=str(root))
        rc = r.returncode
        out = r.stdout or ''
        err = r.stderr or ''
    except subprocess.TimeoutExpired as exc:
        timed_out = True
        out = (exc.stdout or b'').decode(errors='replace') if isinstance(exc.stdout, bytes) else (exc.stdout or '')
        err = (exc.stderr or b'').decode(errors='replace') if isinstance(exc.stderr, bytes) else (exc.stderr or '')
        out += '\nTIMEOUT\n' + err
        err = ''
    combined = out + '\n' + err
    summary_present = 'summary of summaries:' in combined
    wellformed = '/* All wellformedness checks were successful. */' in combined
    outcome_entries = {}
    for m in OUTCOME_RE.finditer(combined):
        outcome_entries[m.group(1)] = {
            'kind': m.group(2),
            'class': classify_result(m.group(3)),
        }
    return {
        'returncode': rc,
        'timed_out': timed_out,
        'summary_present': summary_present,
        'wellformed': wellformed,
        'warnings': bool(WARNING_RE.search(combined)),
        'outcomes': {l: outcome_entries.get(l, {'kind': None, 'class': 'missing'}) for l in lemmas},
        'lemmas': list(lemmas),
    }
