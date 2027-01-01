#!/usr/bin/env python3
"""Change coupling for the v2 obligation/property/claim registries.

Maps changed specification, model, oracle, conformance and verification files
to affected obligations, properties and claims. With --check it enforces
spec-change coupling (normative document changes must be reflected in the
generated registries) and validates the current registry. With
--require-evidence it also verifies that the committed evidence report/bundle
was produced from the current tree inputs and toolchain.
"""
from __future__ import annotations

import argparse
import fnmatch
import json
import re
import subprocess
import sys
from pathlib import Path

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))

import hermetic  # noqa: E402
import property_checks  # noqa: E402
import spec_registry  # noqa: E402
import core_safety  # noqa: E402
import evidence_classes as ec  # noqa: E402

REGS = (
    "spec/obligations.yaml",
    "spec/obligations-review.yaml",
    "spec/properties.yaml",
    "spec/claims.yaml",
    "spec/assumptions.yaml",
    "spec/ambiguities.yaml",
    "spec/mutant-targets.yaml",
)
GLOBAL_INFRA_PATTERNS = (
    "scripts/*.py",
    "scripts/*.json",
    "toolchain-descriptor.json",
    "toolchain-offline-manifest.json",
    "conformance/*.py",
    "conformance/*.json",
    "conformance/generators/*.py",
    "conformance/adapters/*.py",
    "conformance/adapters/*.yaml",
    "conformance/adapters/*.json",
    "conformance/adapters/rule-port-rust/**/*.rs",
    "conformance/adapters/rule-port-rust/**/*.md",
    "conformance/corpus/**/*",
    "oracle/spec-ref/*.py",
    "tla/cfg/bounds.yaml",
    "tla/cfg/bounds.schema.json",
    "claims/*",
)
IMPLEMENTATION_PATTERNS = (
    "mdk/**",
    "whitenoise-android/**",
    "whitenoise-ios/**",
    "whitenoise-mac/**",
    "whitenoise-web/**",
    "clients/**",
    "apps/**",
    "android/**",
    "ios/**",
)
REGISTRY_UPDATE_FILES = {
    "spec/obligations.yaml",
    "spec/obligations-review.yaml",
    "spec/properties.yaml",
    "spec/claims.yaml",
}


def load_yaml(path: Path):
    return yaml.safe_load(path.read_text(encoding="utf-8"))


def load_registry(root: Path = ROOT):
    spec = root / "spec"
    ob = load_yaml(spec / "obligations.yaml")
    props = load_yaml(spec / "properties.yaml")
    claims = load_yaml(spec / "claims.yaml")
    ambs = load_yaml(spec / "ambiguities.yaml") if (spec / "ambiguities.yaml").exists() else {}
    assumptions = load_yaml(spec / "assumptions.yaml") if (spec / "assumptions.yaml").exists() else {}
    mutants = load_yaml(spec / "mutant-targets.yaml") if (spec / "mutant-targets.yaml").exists() else {}
    return {
        "obligations": ob.get("obligations") or [],
        "properties": props.get("properties") or [],
        "claims": claims.get("claims") or [],
        "ambiguities": ambs.get("ambiguities") or [],
        "assumptions": assumptions.get("assumptions") or [],
        "mutants": mutants.get("mutants") or [],
    }


def module_dependents(root: Path):
    """Return map module relpath -> set of relpaths importing it (transitive closure helper)."""
    modules = {}
    for pattern in ("protocol/*.qnt", "properties/*.qnt"):
        for p in sorted(root.glob(pattern)):
            rel = str(p.relative_to(root)).replace("\\", "/")
            modules[rel] = p.read_text(encoding="utf-8")
    imports = {}
    imp_re = re.compile(r"^\s*import\s+.*?\s+from\s+\"([^\"]+)\"", re.M)
    for rel, text in modules.items():
        base = (root / rel).parent
        targets = set()
        for m in imp_re.finditer(text):
            target = (base / m.group(1)).with_suffix(".qnt")
            try:
                trel = str(target.resolve().relative_to(root.resolve())).replace("\\", "/")
            except Exception:
                trel = str(target).replace("\\", "/")
            if trel in modules:
                targets.add(trel)
        imports[rel] = targets
    dependents = {rel: set() for rel in modules}
    for rel, targets in imports.items():
        for t in targets:
            dependents.setdefault(t, set()).add(rel)
    return modules, imports, dependents


def _expand_modules(changed_modules, dependents):
    affected = set(changed_modules)
    stack = list(changed_modules)
    while stack:
        cur = stack.pop()
        for dep in dependents.get(cur, set()):
            if dep not in affected:
                affected.add(dep)
                stack.append(dep)
    return affected


def _match(path: str, patterns) -> bool:
    for pat in patterns:
        if fnmatch.fnmatch(path, pat):
            return True
        if pat.endswith("/**") and (path == pat[:-3] or path.startswith(pat[:-2])):
            return True
    return False


def compute_affected(root: Path, changed, registry=None):
    root = Path(root)
    changed = sorted({str(c).replace("\\", "/").lstrip("./") for c in changed if str(c).strip()})
    reg = registry or load_registry(root)
    obs = reg["obligations"]
    props = reg["properties"]
    claims = reg["claims"]
    ambs = reg["ambiguities"]
    assumptions = reg["assumptions"]
    mutants = reg["mutants"]

    ob_by_id = {o["obligation_id"]: o for o in obs}
    prop_by_id = {p["property_id"]: p for p in props}
    claim_by_id = {c["claim_id"]: c for c in claims}

    normative_docs = {p for p, _status in spec_registry.normative_documents()}
    for o in obs:
        normative_docs.add((o.get("source") or {}).get("path"))
    normative_docs.discard(None)
    changed_normative_set = set()
    changed_normative_paths = set()
    if "spec-source" in changed:
        changed_normative_set.update(normative_docs)
        changed_normative_paths.add("spec-source")
    for p in changed:
        if p.startswith("spec-source/"):
            doc = p[len("spec-source/"):]
            if doc in normative_docs:
                changed_normative_set.add(doc)
                changed_normative_paths.add(p)
    changed_normative = sorted(changed_normative_set)

    modules, _imports, dependents = module_dependents(root)
    changed_modules = [c for c in changed if c in modules]
    affected_modules = _expand_modules(changed_modules, dependents)

    reasons = {}  # key -> list of reason strings

    def add(container, key, reason):
        if not key:
            return
        container.setdefault(key, [])
        if reason not in container[key]:
            container[key].append(reason)

    affected_obligations = {}
    affected_properties = {}
    affected_claims = {}

    def touch_claim(cid, reason):
        c = claim_by_id.get(cid)
        if not c:
            return
        add(affected_claims, cid, reason)

    def touch_property(pid, reason):
        p = prop_by_id.get(pid)
        if not p:
            return
        add(affected_properties, pid, reason)
        for c in claims:
            if pid in (c.get("property_ids") or []):
                touch_claim(c["claim_id"], f"property {pid}: {reason}")

    def touch_obligation(oid, reason):
        o = ob_by_id.get(oid)
        if not o:
            return
        add(affected_obligations, oid, reason)
        for pid in o.get("property_ids") or []:
            touch_property(pid, f"obligation {oid}: {reason}")

    # documents -> obligations
    for path in changed_normative:
        for o in obs:
            if (o.get("source") or {}).get("path") == path:
                touch_obligation(o["obligation_id"], f"normative document changed: {path}")

    # modules/configs -> properties
    for path in sorted(affected_modules):
        direct = path in changed_modules
        why = "model/property module changed" if direct else f"imports changed module {', '.join(sorted(m for m in changed_modules if m in affected_modules))}"
        for p in props:
            if p.get("model") == path or p.get("property_module") == path:
                touch_property(p["property_id"], f"{why}: {path}")

    # bounds config affects all simulation-backed properties
    if "tla/cfg/bounds.yaml" in changed:
        for p in props:
            if ec.is_quint_backed_property(p):
                touch_property(p["property_id"], "bounds/exploration configuration changed")

    # bounded modelcheck config and finding wrappers/configs
    if "tla/cfg/modelcheck.yaml" in changed:
        for p in props:
            if ec.is_quint_backed_property(p):
                touch_property(p["property_id"], "bounded modelcheck configuration changed")
    mc_doc = {}
    mc_path = root / "tla" / "cfg" / "modelcheck.yaml"
    if mc_path.is_file():
        try:
            mc_doc = load_yaml(mc_path) or {}
        except Exception:
            mc_doc = {}
    findings = mc_doc.get("findings") or {}
    for path in changed:
        if path.startswith("tla/cfg/modelcheck/") or path.startswith("tla/properties/"):
            for pid, rec in findings.items():
                if isinstance(rec, dict) and path in (rec.get("wrapper"), rec.get("config")):
                    touch_property(pid, f"modelcheck finding wrapper/config changed: {path}")

    # Lean proof registry, Lean sources and core-safety mapping
    lp_path = root / "spec" / "lean-proofs.yaml"
    lp_doc = {}
    if lp_path.is_file():
        try:
            lp_doc = load_yaml(lp_path) or {}
        except Exception:
            lp_doc = {}
    lp_proofs = [r for r in (lp_doc.get("proofs") or []) if isinstance(r, dict)]
    if "spec/lean-proofs.yaml" in changed:
        for rec in lp_proofs:
            touch_property(rec.get("property_id"), "lean proof registry changed")
    cs_doc = core_safety.load_doc(root)
    cs_support_files = {st.get("file") for st in core_safety.supporting_theorems(cs_doc) if st.get("file")}
    for path in changed:
        if path.startswith("lean/"):
            for rec in lp_proofs:
                if rec.get("file") == path:
                    touch_property(rec.get("property_id"), f"Lean proof source changed: {path}")
            if path in cs_support_files:
                for rec in cs_doc.get("core_safety") or []:
                    for pid in rec.get("property_ids") or []:
                        touch_property(pid, f"core-safety supporting theorem source changed: {path}")
    if "spec/core-safety.yaml" in changed:
        for rec in cs_doc.get("core_safety") or []:
            for pid in rec.get("property_ids") or []:
                touch_property(pid, "core safety mapping changed")

    # liveness configs and wrappers affect the tlc liveness properties
    liveness_paths = {"tla/cfg/liveness.yaml"}
    for p in props:
        if p.get("checker") == "tlc" and p.get("kind") == "liveness":
            for key in ("property_module", "config", "unfair_config"):
                if p.get(key):
                    liveness_paths.add(p.get(key))
    for path in changed:
        if path in liveness_paths:
            for p in props:
                if p.get("checker") == "tlc" and p.get("kind") == "liveness":
                    touch_property(p["property_id"], f"liveness wrapper/config changed: {path}")

    # ambiguity variants / ambiguity registry
    for path in changed:
        if path.startswith("oracle/variants/"):
            for p in props:
                if p.get("checker") == "ambiguity-check" and p.get("property_module") == path:
                    touch_property(p["property_id"], f"ambiguity variant changed: {path}")
    if "spec/ambiguities.yaml" in changed:
        for a in ambs:
            aid = a.get("ambiguity_id")
            for p in props:
                if p.get("ambiguity_id") == aid or (p.get("property_id") or "").endswith(aid.replace("AMB-", "AMB-") if aid else "___"):
                    touch_property(p["property_id"], f"ambiguity registry changed: {aid}")
            for c in claims:
                if aid and aid in (c.get("statement") or ""):
                    touch_claim(c["claim_id"], f"ambiguity registry changed: {aid}")

    # assumptions
    if "spec/assumptions.yaml" in changed:
        for a in assumptions:
            aid = a.get("assumption_id") or a.get("id")
            for p in props:
                if aid and aid in (p.get("assumptions") or []):
                    touch_property(p["property_id"], f"assumption changed: {aid}")

    # mutant targets -> expected property
    if "spec/mutant-targets.yaml" in changed:
        for m in mutants:
            pid = m.get("expected_violating_property")
            if pid:
                touch_property(pid, "mutant-target registry changed")

    # oracle reference / conformance implementation
    for path in changed:
        if path.startswith("oracle/spec-ref/"):
            for p in props:
                if p.get("checker") == "implementation-conformance" or p.get("model") == path:
                    touch_property(p["property_id"], f"reference oracle changed: {path}")
        if path.startswith("conformance/") and not _match(path, ("conformance/corpus/**",)):
            for p in props:
                if p.get("checker") == "implementation-conformance":
                    touch_property(p["property_id"], f"conformance harness changed: {path}")
            for c in claims:
                if c.get("claim_id") == "C-CONFORMANCE" or "P-CONF-TRACE-01" in (c.get("property_ids") or []):
                    touch_claim(c["claim_id"], f"conformance harness changed: {path}")
        if _match(path, ("conformance/corpus/**",)):
            for c in claims:
                if "P-CONF-TRACE-01" in (c.get("property_ids") or []) or c.get("claim_id") == "C-CONFORMANCE":
                    touch_claim(c["claim_id"], f"conformance corpus/regression ledger changed: {path}")

    # registries and global verification infrastructure affect all active/proposed claims
    for path in changed:
        if path in (
            "spec/claims.yaml", "spec/properties.yaml",
            "spec/obligations.yaml", "spec/obligations-review.yaml",
        ):
            for c in claims:
                touch_claim(c["claim_id"], f"registry changed: {path}")
            for p in props:
                touch_property(p["property_id"], f"registry changed: {path}")
        elif path in REGS and path not in ("spec/ambiguities.yaml", "spec/assumptions.yaml", "spec/mutant-targets.yaml"):
            for c in claims:
                touch_claim(c["claim_id"], f"registry changed: {path}")
        elif _match(path, GLOBAL_INFRA_PATTERNS):
            for c in claims:
                touch_claim(c["claim_id"], f"verification infrastructure changed: {path}")
            for p in props:
                touch_property(p["property_id"], f"verification infrastructure changed: {path}")

    # expand claims that own affected properties/obligations
    for c in claims:
        cid = c["claim_id"]
        cprops = set(c.get("property_ids") or [])
        hit_props = sorted(cprops & set(affected_properties))
        if hit_props:
            touch_claim(cid, "owns affected properties: " + ", ".join(hit_props))
        hit_obs = sorted(set(c.get("obligation_ids") or []) & set(affected_obligations))
        if hit_obs:
            touch_claim(cid, "owns affected obligations: " + ", ".join(hit_obs[:10]))

    implementation_changed = sorted(p for p in changed if _match(p, IMPLEMENTATION_PATTERNS))
    mapped_paths = set()
    for path in changed:
        if path in changed_normative_paths or path in changed_modules:
            mapped_paths.add(path)
        elif _match(path, GLOBAL_INFRA_PATTERNS) or _match(path, IMPLEMENTATION_PATTERNS):
            mapped_paths.add(path)
        elif path.startswith("oracle/") or path.startswith("conformance/") or path in REGS or path.startswith("tla/cfg/"):
            mapped_paths.add(path)
        elif path.startswith("tla/properties/") or path.startswith("tla/generated/") or path.startswith("tla/support/"):
            mapped_paths.add(path)
        elif path.startswith("lean/") or path in ("spec/lean-proofs.yaml", "spec/core-safety.yaml"):
            mapped_paths.add(path)
    unmapped = sorted(p for p in changed if p not in mapped_paths)

    result = {
        "changed": changed,
        "normative_documents_changed": changed_normative,
        "implementation_changed": implementation_changed,
        "obligations": {oid: {"reasons": rs,
                              "status": (ob_by_id.get(oid) or {}).get("status"),
                              "disposition": (ob_by_id.get(oid) or {}).get("disposition"),
                              "property_ids": (ob_by_id.get(oid) or {}).get("property_ids") or []}
                        for oid, rs in sorted(affected_obligations.items())},
        "properties": {pid: {"reasons": rs,
                             "status": (prop_by_id.get(pid) or {}).get("status"),
                             "checker": (prop_by_id.get(pid) or {}).get("checker")}
                       for pid, rs in sorted(affected_properties.items())},
        "claims": {cid: {"reasons": rs,
                         "status": (claim_by_id.get(cid) or {}).get("status"),
                         "property_ids": (claim_by_id.get(cid) or {}).get("property_ids") or [],
                         "obligation_ids_count": len((claim_by_id.get(cid) or {}).get("obligation_ids") or [])}
                   for cid, rs in sorted(affected_claims.items())},
        "unmapped": unmapped,
        "implementation_coupling": {
            "detected": bool(implementation_changed),
            "required_checks": ["CHECK-CONFORMANCE-CORPUS", "CHECK-REGRESSION-LEDGER"] if implementation_changed else [],
            "note": "Changing implementation behavior requires running the pinned adapter conformance corpus and regression ledger; live adapters not delivered offline remain explicitly unsupported.",
        },
    }
    return result


def changed_from_git(root: Path, base: str):
    out = set()
    def run(args):
        cp = subprocess.run(["git"] + args, cwd=str(root), capture_output=True, text=True)
        if cp.returncode == 0:
            return [l.strip() for l in cp.stdout.splitlines() if l.strip()]
        return []
    out.update(run(["diff", "--name-only", f"{base}...HEAD"]))
    out.update(run(["diff", "--name-only", f"{base}"]))
    out.update(run(["ls-files", "--others", "--exclude-standard"]))
    return sorted(out)


def require_evidence(root: Path, affected: dict, report_path: Path | None, bundle: Path | None, errors: list):
    root = Path(root)
    report = None
    if bundle is not None:
        rp = Path(bundle) / "report.json"
        if not rp.is_file():
            errors.append(f"evidence bundle missing report.json: {bundle}")
        else:
            report = json.loads(rp.read_text(encoding="utf-8"))
        bm_path = Path(bundle) / "manifest.json"
        if not bm_path.is_file():
            errors.append(f"evidence bundle missing manifest.json: {bundle}")
        else:
            bm = json.loads(bm_path.read_text(encoding="utf-8"))
            cur_inputs = hermetic.input_files(root)
            if bm.get("inputs") != cur_inputs:
                errors.append("evidence bundle inputs do not match current source tree; regenerate evidence")
            if not (bm.get("baseline") or {}).get("clean_tree"):
                errors.append("evidence bundle baseline clean_tree is not true")
            try:
                tc = hermetic.check_toolchain(root)
                if not tc.get("ok"):
                    errors.append("toolchain check failed: " + "; ".join(tc.get("errors") or []))
                elif bm.get("toolchain_digest") != tc.get("toolchain_digest"):
                    errors.append("evidence bundle toolchain_digest does not match current toolchain")
            except Exception as exc:
                errors.append(f"toolchain check error: {type(exc).__name__}: {exc}")
    if report is None:
        rp = report_path or (root / "evaluation" / "report.json")
        if not rp.is_file():
            errors.append(f"evidence report missing: {rp}")
            return
        report = json.loads(rp.read_text(encoding="utf-8"))
    baseline = report.get("baseline") or {}
    if not baseline.get("clean_tree"):
        errors.append("evidence report baseline clean_tree is not true")
    cur_inputs = hermetic.input_files(root)
    cur_digest = hermetic.digest_obj(cur_inputs)
    if report.get("inputs_digest") != cur_digest:
        errors.append("evidence report inputs_digest is stale relative to current source tree; regenerate via verify_all.py --mode write-evidence")
    try:
        tc = hermetic.check_toolchain(root)
        if not tc.get("ok"):
            errors.append("toolchain check failed: " + "; ".join(tc.get("errors") or []))
        elif report.get("toolchain_digest") != tc.get("toolchain_digest"):
            errors.append("evidence report toolchain_digest does not match current toolchain")
    except Exception as exc:
        errors.append(f"toolchain check error: {type(exc).__name__}: {exc}")
    rep_claims = report.get("claims") or {}
    for cid, info in (affected.get("claims") or {}).items():
        if cid not in rep_claims and info.get("status") in ("active", "proposed"):
            errors.append(f"evidence report lacks affected claim {cid}")
    rep_checks = {c.get("check_or_property_id") for c in (report.get("checks") or []) if isinstance(c, dict)}
    for req in ((affected.get("implementation_coupling") or {}).get("required_checks") or []):
        if req not in rep_checks:
            errors.append(f"implementation change requires evidence check {req}")
    if affected.get("implementation_changed") and report.get("schema_version") != 2:
        errors.append("implementation change requires schema v2 evidence report")


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("changed", nargs="*")
    ap.add_argument("--base", help="compute changed files from git diff against base ref")
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--check", action="store_true",
                    help="Fail on spec-change coupling errors, invalid registry bindings or stale evidence")
    ap.add_argument("--require-evidence", action="store_true",
                    help="Require report/bundle fresh against current tree inputs and toolchain")
    ap.add_argument("--report", help="path to report.json (default evaluation/report.json)")
    ap.add_argument("--bundle", help="path to evidence bundle directory")
    ap.add_argument("--no-registry-validate", action="store_true")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    root = Path(args.root)
    changed = list(args.changed)
    if args.base:
        changed.extend(changed_from_git(root, args.base))
    res = compute_affected(root, changed)
    errors = []
    if args.check:
        if res["normative_documents_changed"]:
            registry_updated = sorted(set(res["changed"]) & REGISTRY_UPDATE_FILES)
            if not registry_updated:
                errors.append(
                    "spec-change coupling: normative documents changed without updating obligation/property/claim registries: "
                    + ", ".join(res["normative_documents_changed"][:10])
                )
        if not args.no_registry_validate:
            docs = property_checks.load_docs(root)
            vres = property_checks.validate_bundle(root, docs)
            if not vres.get("ok"):
                for e in (vres.get("errors") or [])[:30]:
                    errors.append(f"registry validation: {e.get('code')}: {e.get('message')} [{e.get('ref')}]")
        if args.require_evidence:
            require_evidence(root, res, Path(args.report) if args.report else None,
                             Path(args.bundle) if args.bundle else None, errors)
    res["errors"] = errors
    res["ok"] = not errors
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        if not res["changed"]:
            print("no changed files supplied")
        for cid, info in sorted(res["claims"].items()):
            print(f"{cid} ({info['status']}): " + "; ".join(info["reasons"]))
        if not res["claims"]:
            print("no claims affected")
        for e in errors:
            print("ERROR: " + e, file=sys.stderr)
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
