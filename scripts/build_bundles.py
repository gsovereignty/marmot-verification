#!/usr/bin/env python3
# RETIRED legacy entrypoint; kept only for historical reference.
from __future__ import annotations
import json as _json, sys as _sys
if __name__ == "__main__":
    _msg = {"ok": False, "status": "retired", "script": "scripts/build_bundles.py", "replacement": "scripts/verify_all.py --mode write-evidence + scripts/release_bundle.py",
            "error": "This legacy v1 entrypoint is retired and is not authoritative evidence; use scripts/verify_all.py --mode write-evidence + scripts/release_bundle.py."}
    if "--json" in _sys.argv:
        print(_json.dumps(_msg, sort_keys=True))
    else:
        print("RETIRED: " + _msg["error"], file=_sys.stderr)
    raise SystemExit(2)
"""Build (or verify with --check) immutable SHA-256 milestone bundles M0..M6."""
import argparse, datetime as dt, glob, json, sys
from pathlib import Path
from formal_common import FORMAL, ROOT, load_claims, read_yaml, sha256_file

MILESTONE_CRITERIA = {
    'M0': ['D11-1 ADR records', 'D11-2 claim/clause/SC baseline', 'contracts', 'toolchain-lock', 'CI skeleton'],
    'M1': ['D11-3 S1 publication/restart pilot'],
    'M2': ['D11-3 S2 lifecycle/inbound/convergence/retained-history'],
    'M3': ['D11-3 S3 identity/auth/components/KeyPackages', 'D11-3 S4 ReInit draft'],
    'M4': ['D11-4 neutral schema v1', 'D11-4 MDK + independent second adapter', 'D11-4 failure artifacts/negative controls', 'D11-4 privacy ADR'],
    'M5': ['D11-5 Tamarin reconciliation', 'D11-5 capped unbounded theorem outcomes', 'D11-2 full coverage audit', 'D11-5 threat-model errata'],
    'M6': ['D11-6 CI dependency/expiry/toolchain enforcement', 'D11-6 maintenance plan', 'D11-7 independent review package (external sign-off pending)'],
}

M0_FILES = [
    'README.md', 'import-matrix.md', 'reports/M0-baseline.md',
    'reports/M0-followups.md', 'reports/M0-exit-gate.md',
    'toolchain.lock', 'toolchain-license-review.md',
    'CODEOWNERS', '.github/CODEOWNERS', '.github/pull_request_template.md',
    'evidence/schema/manifest.schema.json', 'evidence/milestones/README.md',
    'claims/claim.schema.json', 'claims/clauses.yaml', 'claims/scenarios.yaml',
    'claims/assumptions.yaml', 'claims/draft-features.yaml',
    'claims/mutants.yaml', 'claims/dependencies.yaml',
    'decisions/ADR-000-preimplementation-decisions.md', 'decisions/ADR-001-m0-gate.md',
    'decisions/decision-index.md',
    'evidence/claim-register-export.json',
]
M1_FILES = [
    'reports/M1-publication-pilot.md', 'evidence/milestones/M1/pilot-report.md',
    'protocol/publication.qnt', 'protocol/welcome.qnt', 'protocol/types.qnt',
    'tla/generated/publication.tla', 'tla/generated/welcome.tla',
    'properties/publication.qnt',
    'tla/cfg/M1/publication.cfg', 'tla/cfg/M1/welcome.cfg',
    'tla/cfg/M1/publication-liveness-fair.cfg', 'tla/cfg/M1/publication-liveness-unfair.cfg',
    'tla/cfg/bounds.yaml', 'claims/claims/publication.yaml',
    'contracts/durable-recovery.md', 'contracts/mls-operations.md',
    'contracts/external-acknowledgements.md', 'contracts/mdk-atomicity-map.md',
    'evidence/liveness/summary.json', 'evidence/liveness/publication-fair.log',
    'evidence/liveness/publication-unfair.log',
]
M2_FILES = [
    'reports/M2-s2-models.md', 'import-matrix.md',
    'protocol/lifecycle.qnt', 'protocol/inbound.qnt', 'protocol/convergence.qnt',
    'protocol/retained_history.qnt', 'protocol/app_witness.qnt',
    'tla/generated/lifecycle.tla', 'tla/generated/inbound.tla',
    'tla/generated/convergence.tla', 'tla/generated/retained_history.tla',
    'tla/generated/app_witness.tla',
    'properties/convergence_properties.qnt', 'properties/lifecycle_properties.qnt',
    'properties/retained_properties.qnt',
    'tla/cfg/M2/lifecycle.cfg', 'tla/cfg/M2/inbound.cfg',
    'tla/cfg/M2/convergence.cfg', 'tla/cfg/M2/retained_history.cfg',
    'tla/cfg/M2/app_witness.cfg', 'tla/cfg/M2/convergence-liveness-fair.cfg',
    'tla/cfg/M2/convergence-liveness-unfair.cfg', 'tla/cfg/bounds.yaml',
    'claims/claims/lifecycle.yaml', 'claims/claims/inbound.yaml',
    'claims/claims/convergence.yaml', 'claims/claims/retained_history.yaml',
    'evidence/oracle-registration.json',
    'evidence/liveness/summary.json', 'evidence/liveness/convergence-fair.log',
    'evidence/liveness/convergence-unfair.log',
    'contracts/clocks.md', 'contracts/durable-recovery.md',
    'contracts/mls-operations.md', 'contracts/external-acknowledgements.md',
]
M3_FILES = [
    'reports/M3-s3-s4-models.md',
    'protocol/identity.qnt', 'protocol/keypackages.qnt', 'protocol/authz.qnt',
    'protocol/components.qnt', 'protocol/reinit.qnt',
    'tla/generated/identity.tla', 'tla/generated/keypackages.tla',
    'tla/generated/authz.tla', 'tla/generated/components.tla',
    'tla/generated/reinit.tla',
    'properties/authz_properties.qnt', 'properties/reinit_properties.qnt',
    'properties/lifecycle_properties.qnt', 'properties/retained_properties.qnt',
    'tla/cfg/M3/identity.cfg', 'tla/cfg/M3/keypackages.cfg',
    'tla/cfg/M3/authz.cfg', 'tla/cfg/M3/components.cfg',
    'tla/cfg/M3/reinit.cfg', 'tla/cfg/bounds.yaml',
    'claims/claims/identity.yaml', 'claims/claims/keypackages.yaml',
    'claims/claims/authz.yaml', 'claims/claims/components.yaml',
    'claims/claims/reinit.yaml', 'claims/draft-features.yaml',
    'contracts/authentication.md', 'contracts/mls-operations.md',
    'contracts/durable-recovery.md', 'contracts/randomness.md',
    'evidence/C-ENC-01/run-2026-12-30/codec-result.json',
]
M4_FILES = [
    'reports/M4-conformance.md', 'reports/MDK-adapter-report.md',
    'reports/second-adapter-report.md',
    'evidence/milestones/M4/adapter-and-conformance-evidence.md',
    'conformance/README.md', 'conformance/trace.schema.json',
    'conformance/adapter-contract.md', 'conformance/failure-artifact.schema.json',
    'conformance/scenario-ir-mapping.md', 'conformance/privacy-policy.md',
    'conformance/scenarios.json', 'conformance/negative_controls.yaml',
    'conformance/contract_test.py', 'conformance/codec_vectors_test.py',
    'conformance/corpora/slot_derivation_vector.json',
    'claims/claims/conformance.yaml', 'decisions/ADR-002-conformance-privacy.md',
    'decisions/ADR-005-typescript-fallback-adapter.md',
    'contracts/durable-recovery.md', 'contracts/external-acknowledgements.md',
    'contracts/randomness.md', 'contracts/mls-operations.md',
]
M5_FILES = [
    'reports/M5-security-proofs.md', 'reports/theorem-targets.md',
    'reports/threat-model-status-and-errata.md', 'reports/coverage-report.md',
    'assurance-case.md', 'security/attacker-and-idealizations.md',
    'security/security-report.md', 'security/pairing/device_pairing_v1.spthy',
    'security/tamarin/distributed_convergence_v0.spthy',
    'security/tamarin/reinit_keypackage_auth_v1.spthy',
    'lean/Selector.lean', 'lean/Confluence.lean', 'lean/RetainedHistory.lean',
    'claims/claims/security.yaml', 'claims/assumptions.yaml',
    'claims/draft-features.yaml', 'decisions/ADR-006-capped-theorem-outcomes.md',
]
M6_FILES = [
    'README.md',
    'evidence/milestones/M0/bundle.json', 'evidence/milestones/M1/bundle.json',
    'evidence/milestones/M2/bundle.json', 'evidence/milestones/M3/bundle.json',
    'evidence/milestones/M4/bundle.json', 'evidence/milestones/M5/bundle.json',
    'reports/M6-completion.md', 'reports/completion-package.md',
    'reports/maintenance-plan.md', 'reports/ci-metrics.md',
    'reports/coverage-report.md', 'reports/threat-model-status-and-errata.md',
    'reports/theorem-targets.md', 'assurance-case.md',
    'evidence/milestones/M6/residual-gaps-and-maintenance-record.md',
    'evidence/milestones/M6/ci-enforcement-demo.log',
    'evidence/claim-register-export.json', 'evidence/oracle-registration.json',
    'evidence/ci/wall-time-measurements.json', 'evidence/ci/weekly-metrics.json',
    'evidence/fallback/fallback-summary.json', 'evidence/fallback/fallback.log',
    'evidence/liveness/summary.json',
    'decisions/ADR-000-preimplementation-decisions.md', 'decisions/ADR-001-m0-gate.md',
    'decisions/ADR-002-conformance-privacy.md', 'decisions/ADR-003-toolchain-fallback.md',
    'decisions/ADR-004-completion-review.md',
    'decisions/ADR-005-typescript-fallback-adapter.md',
    'decisions/ADR-006-capped-theorem-outcomes.md', 'decisions/decision-index.md',
    'CODEOWNERS', '.github/CODEOWNERS', 'toolchain.lock',
    'toolchain-license-review.md', 'claims/dependencies.yaml',
    'claims/mutants.yaml', 'claims/clauses.yaml', 'claims/scenarios.yaml',
    'claims/assumptions.yaml', 'claims/draft-features.yaml',
    'claims/claim.schema.json', 'import-matrix.md',
]

EXTERNAL_SOURCES = [
    ('mdk-adapter-source', '../mdk/formal/adapter/src/main.rs'),
    ('mdk-adapter-cargo', '../mdk/formal/adapter/Cargo.toml'),
    ('second-adapter-source', '../whitenoise-android/formal/adapter-ts/adapter.ts'),
]

def sha(path: Path) -> str:
    return sha256_file(path)

def add_path(artifacts: list, path: Path, label: str, kind: str, base: Path = ROOT):
    if not path.exists():
        raise SystemExit(f'missing bundle artifact: {path}')
    if path.is_dir():
        for p in sorted(path.rglob('*')):
            if p.is_file() and '__pycache__' not in p.parts and p.suffix != '.olean':
                add_path(artifacts, p, label, kind, base)
        return
    rel = str(path.relative_to(base)) if base in path.parents or path == base else str(path)
    artifacts.append({'path': rel, 'sha256': sha(path), 'bytes': path.stat().st_size, 'kind': kind, 'label': label})

def collect(patterns, directories):
    artifacts = []
    for rel in patterns:
        add_path(artifacts, ROOT/rel, 'milestone', 'file')
    for rel in directories:
        add_path(artifacts, ROOT/rel, 'evidence', 'dir')
    # dedupe by path
    seen = set(); out = []
    for a in artifacts:
        if a['path'] not in seen:
            seen.add(a['path']); out.append(a)
    return sorted(out, key=lambda x: x['path'])

def claims_meta(ids):
    want = set(ids)
    out = []
    for c in load_claims():
        if c['id'] not in want:
            continue
        evs = []
        for e in c.get('evidence', []):
            item = {'class': e.get('class')}
            for k in ('model', 'config', 'proof_artifact', 'manifest', 'manifest_hash', 'proof_hash', 'negative_control', 'witness', 'last_verified', 'expires_at'):
                if e.get(k) is not None:
                    item[k] = e[k]
            evs.append(item)
        out.append({'id': c['id'], 'status': c.get('status'), 'draft': c.get('draft', False),
                    'owner': c.get('owner'), 'reviewer': c.get('reviewer'),
                    'statement': c.get('statement'), 'evidence': evs})
    return sorted(out, key=lambda x: x['id'])

def manifests_for(ids):
    out = []
    for c in load_claims():
        if c['id'] not in set(ids):
            continue
        for e in c.get('evidence', []):
            mp = e.get('manifest')
            if mp and (ROOT/mp).exists():
                m = json.loads((ROOT/mp).read_text())
                out.append({'claim_id': c['id'], 'path': mp, 'sha256': sha(ROOT/mp),
                            'result': m.get('result'), 'run_id': m.get('run_id')})
    return sorted(out, key=lambda x: (x['claim_id'], x['path']))

SPECS = {
    'M0': (M0_FILES, [], [f'contracts/{n}.md' for n in ['authentication','mls-operations','external-acknowledgements','clocks','randomness','durable-recovery']] + ['contracts/mdk-atomicity-map.md', 'evidence/schema', 'evidence/milestones/README.md'], []),
    'M1': (M1_FILES,
           ['evidence/C-PUB-01/run-2026-12-30','evidence/C-PUB-02/run-2026-12-30','evidence/C-PUB-03/run-2026-12-30','evidence/C-PUB-04/run-2026-12-30','evidence/C-WELCOME-01/run-2026-12-30','evidence/mutants/MUT-PUB-01','evidence/mutants/MUT-PUB-02','evidence/mutants/MUT-PUB-03','evidence/mutants/MUT-PUB-04','evidence/mutants/MUT-PUB-05','evidence/mutants/MUT-WELCOME-01'], [],
           ['C-PUB-01','C-PUB-02','C-PUB-03','C-PUB-04','C-WELCOME-01']),
    'M2': (M2_FILES,
           ['evidence/C-LIFE-01/run-2026-12-30','evidence/C-LIFE-02/run-2026-12-30','evidence/C-INB-01/run-2026-12-30','evidence/C-CONV-01/run-2026-12-30','evidence/C-CONV-02/run-2026-12-30','evidence/C-CONV-03/run-2026-12-30','evidence/C-CONV-04/run-2026-12-30','evidence/C-RET-01/run-2026-12-30','evidence/C-RET-02/run-2026-12-30','evidence/C-APP-01/run-2026-12-30','evidence/mutants/MUT-LIFE-01','evidence/mutants/MUT-LIFE-02','evidence/mutants/MUT-INB-01','evidence/mutants/MUT-CONV-01','evidence/mutants/MUT-CONV-02','evidence/mutants/MUT-CONV-03','evidence/mutants/MUT-CONV-04','evidence/mutants/MUT-RET-01','evidence/mutants/MUT-RET-02','evidence/mutants/MUT-APP-01'], [],
           ['C-LIFE-01','C-LIFE-02','C-INB-01','C-CONV-01','C-CONV-02','C-CONV-03','C-CONV-04','C-CONV-05','C-RET-01','C-RET-02','C-APP-01']),
    'M3': (M3_FILES,
           ['evidence/C-ID-01/run-2026-12-30','evidence/C-KP-01/run-2026-12-30','evidence/C-KP-02/run-2026-12-30','evidence/C-AUTH-01/run-2026-12-30','evidence/C-AUTH-02/run-2026-12-30','evidence/C-COMP-01/run-2026-12-30','evidence/C-COMP-02/run-2026-12-30','evidence/C-REINIT-01/run-2026-12-30','evidence/C-REINIT-02/run-2026-12-30','evidence/mutants/MUT-ID-01','evidence/mutants/MUT-KP-01','evidence/mutants/MUT-KP-02','evidence/mutants/MUT-AUTH-01','evidence/mutants/MUT-AUTH-02','evidence/mutants/MUT-COMP-01','evidence/mutants/MUT-COMP-02','evidence/mutants/MUT-REINIT-01','evidence/mutants/MUT-REINIT-02'], [],
           ['C-ID-01','C-KP-01','C-KP-02','C-KP-03','C-AUTH-01','C-AUTH-02','C-COMP-01','C-COMP-02','C-REINIT-01','C-REINIT-02','C-ENC-01']),
    'M4': (M4_FILES,
           ['evidence/C-CONF-01/run-2026-12-30','evidence/C-CONF-02/run-2026-12-30','evidence/C-ENC-01/run-2026-12-30'], [],
           ['C-CONF-01','C-CONF-02','C-ENC-01']),
    'M5': (M5_FILES,
           ['evidence/C-SEC-01/run-2026-12-30','evidence/C-SEC-01/mutants','evidence/C-SEC-02/run-2026-12-30','evidence/C-SEC-03/run-2026-12-30','evidence/C-SEC-02/mutants','evidence/C-SEC-03/mutants','evidence/C-LEAN-01/run-2026-12-30','evidence/C-LEAN-02/run-2026-12-30','evidence/C-LEAN-03/run-2026-12-30','security/tamarin/mutants'], [],
           ['C-SEC-01','C-SEC-02','C-SEC-03','C-LEAN-01','C-LEAN-02','C-LEAN-03','C-PRIV-01','C-CRYPTO-01']),
    'M6': (M6_FILES,
           ['evidence/fallback','evidence/liveness','reports'], [],
           [c['id'] for c in load_claims()]),
}

def build(mid):
    patterns, dirs, extra_dirs, claim_ids = SPECS[mid]
    artifacts = collect(patterns, dirs)
    if mid == 'M6':
        # all claim files + scripts + workflows + conformance + claims registries snapshot
        for rel in [str(p.relative_to(ROOT)) for p in sorted((FORMAL/'claims').rglob('*')) if p.is_file()]:
            add_path(artifacts, ROOT/rel, 'claims-snapshot', 'file')
        for rel in [str(p.relative_to(ROOT)) for p in sorted((FORMAL/'scripts').glob('*.py'))]:
            add_path(artifacts, ROOT/rel, 'scripts', 'file')
        for rel in [str(p.relative_to(ROOT)) for p in sorted((ROOT/'.github'/'workflows').glob('*.yml'))]:
            add_path(artifacts, ROOT/rel, 'workflows', 'file')
        for p in sorted((FORMAL/'conformance').rglob('*')):
            if p.is_file():
                add_path(artifacts, p, 'conformance', 'file')
    # dedupe
    seen=set(); arts=[]
    for a in artifacts:
        if a['path'] not in seen:
            seen.add(a['path']); arts.append(a)
    manifests = manifests_for(claim_ids)
    if mid == 'M6':
        # include all evidence manifests explicitly
        allm = []
        for p in sorted(glob.glob(str(FORMAL/'evidence'/'*'/'run-*'/'manifest.json'))):
            rel = str(Path(p).relative_to(ROOT))
            m = json.loads(Path(p).read_text())
            allm.append({'claim_id': m.get('claim_id'), 'path': rel, 'sha256': sha(Path(p)), 'result': m.get('result'), 'run_id': m.get('run_id')})
        manifests = sorted(allm, key=lambda x: (x['claim_id'] or '', x['path']))
    external = []
    if mid == 'M4':
        for label, rel in EXTERNAL_SOURCES:
            p = (ROOT/rel).resolve()
            if p.exists():
                external.append({'label': label, 'location': rel, 'sha256': sha(p), 'bytes': p.stat().st_size})
        binp = (ROOT.parent/'mdk'/'formal'/'adapter'/'target'/'release'/'marmot-conformance-adapter')
        if binp.exists():
            external.append({'label': 'mdk-adapter-binary', 'location': '../mdk/formal/adapter/target/release/marmot-conformance-adapter', 'sha256': sha(binp), 'bytes': binp.stat().st_size})
    bundle = {
        'schema_version': 1,
        'milestone': mid,
        'generated_at': dt.datetime.now(dt.timezone.utc).isoformat(),
        'generated_by': 'scripts/build_bundles.py',
        'd11_criteria_evidenced': MILESTONE_CRITERIA[mid],
        'claim_ids': sorted(claim_ids),
        'claims': claims_meta(claim_ids),
        'manifests': manifests,
        'artifacts': sorted(arts, key=lambda x: x['path']),
        'external_sources': external,
        'claim_register_snapshot': {
            'path': 'evidence/claim-register-export.json',
            'sha256': sha(FORMAL/'evidence'/'claim-register-export.json'),
        },
        'sign_off': {
            'local_roles': ['formal-lead', 'formal-model-engineer', 'security-reviewer', 'claims-editor', 'independent-reviewer'],
            'status': 'local execution review complete; external human/maintainer sign-off pending',
            'non_claims': 'No universal protocol, MDK, computational/post-quantum cryptographic or metadata-privacy verification claim; bounded/implementation-tested evidence is not proof.'
        },
        'bundle_rules': 'Immutable once sealed; later maintenance adds a new run directory/bundle rather than overwriting. No secrets or real identities. Missing/timed-out/inconclusive checks never count.',
    }
    return bundle

def verify(mid):
    p = FORMAL/'evidence'/'milestones'/mid/'bundle.json'
    b = json.loads(p.read_text())
    errs = []
    for a in b.get('artifacts', []):
        ap = ROOT/a['path']
        if not ap.exists():
            errs.append(f"missing {a['path']}")
        elif sha(ap) != a['sha256']:
            errs.append(f"hash mismatch {a['path']}")
    for m in b.get('manifests', []):
        mp = ROOT/m['path']
        if not mp.exists():
            errs.append(f"missing manifest {m['path']}")
        elif sha(mp) != m['sha256']:
            errs.append(f"manifest hash mismatch {m['path']}")
    for e in b.get('external_sources', []):
        ep = (ROOT/e['location']).resolve()
        if not ep.exists():
            errs.append(f"missing external {e['location']}")
        elif sha(ep) != e['sha256']:
            errs.append(f"external hash mismatch {e['location']}")
    cr = b.get('claim_register_snapshot', {})
    if cr.get('path'):
        cp = ROOT/cr['path']
        if not cp.exists() or sha(cp) != cr.get('sha256'):
            errs.append('claim register snapshot hash mismatch')
    if errs:
        for e in errs[:20]:
            print(f'ERROR {mid}: {e}', file=sys.stderr)
        return False
    print(f'OK bundle {mid}: {len(b.get("artifacts", []))} artifacts, {len(b.get("manifests", []))} manifests')
    return True

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--check', action='store_true')
    args = ap.parse_args()
    ok = True
    for mid in ['M0','M1','M2','M3','M4','M5','M6']:
        if args.check:
            ok = verify(mid) and ok
        else:
            b = build(mid)
            p = FORMAL/'evidence'/'milestones'/mid/'bundle.json'
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(json.dumps(b, indent=2) + '\n')
            print(f'wrote {p} ({len(b["artifacts"])} artifacts, {len(b["manifests"])} manifests)')
    return 0 if ok else 1

if __name__ == '__main__':
    raise SystemExit(main())
