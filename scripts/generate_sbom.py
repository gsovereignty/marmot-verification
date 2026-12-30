#!/usr/bin/env python3
"""Generate a deterministic SBOM / license inventory for the verification toolchain."""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402

LICENSES = {
    "python3": ("PSF-2.0", "Python Software Foundation License 2.0 (Python 3.15.2)"),
    "node": ("MIT", "Node.js license"),
    "quint": ("Apache-2.0", "Quint (Informal Systems) Apache-2.0"),
    "java": ("GPL-2.0-only WITH Classpath-exception-2.0", "OpenJDK 21"), 
    "lean": ("Apache-2.0", "Lean 4"),
    "apalache": ("Apache-2.0", "LICENSE file present in offline Apalache bundle"),
    "tlc": ("NOASSERTION", "TLA+ Tools jar; SPDX license not asserted by offline jar manifest"),
    "tamarin": ("GPL-3.0-or-later", "LICENSE file in tamarin-prover 1.12.0 offline bundle is GNU GPL v3"),
    "maude": ("NOASSERTION", "Maude 3.5.1 binary; license file not present in offline bundle"),
    "z3": ("MIT", "Z3 license"),
}


def _pydeps():
    out = []
    try:
        import importlib.metadata as md
        for name in ("PyYAML",):
            try:
                meta = md.metadata(name)
                out.append({
                    "name": name,
                    "version": md.version(name),
                    "license": "MIT",
                    "license_basis": "PyYAML package metadata / MIT license",
                    "required": True,
                })
            except Exception:
                out.append({"name": name, "version": "missing", "license": "MIT",
                            "license_basis": "PyYAML package metadata / MIT license", "required": True})
    except Exception:
        pass
    return out


def _offline_toolchain_digest(desc: dict, man: dict) -> str:
    """Deterministic digest of the pinned offline toolchain manifest.

    Uses only committed descriptor/manifest content so the SBOM check does not
    depend on which host tools happen to be installed (for example in the fast
    CI gate, which intentionally does not provision the full offline bundle).
    When the full bundle is present, this equals check_toolchain()'s digest.
    """
    required = []
    for c in sorted((man.get("components") or []), key=lambda x: x["name"]):
        if not c.get("required"):
            continue
        rec = {k: c.get(k) for k in ("name", "required", "version", "sha256",
                                     "payload_path", "payload_sha256", "payload_file_count")}
        rec["status"] = "ok"
        required.append(rec)
    body = {
        "environment_id": desc.get("environment_id"),
        "descriptor_sha256": hermetic.digest_obj(desc),
        "manifest_sha256": hermetic.digest_obj(man) if man else None,
        "required_tools": required,
    }
    return hermetic.digest_obj(body)


def build_sbom(root: Path = ROOT):
    root = Path(root)
    desc = hermetic.load_descriptor(root)
    man = hermetic.load_manifest(root) or {}
    comps = []
    for c in sorted(man.get("components") or [], key=lambda x: x["name"]):
        name = c["name"]
        lic, basis = LICENSES.get(name, ("NOASSERTION", "license not determined by SBOM generator"))
        comps.append({
            "name": name,
            "version": c.get("version"),
            "required": bool(c.get("required")),
            "sha256": c.get("sha256"),
            "environment_relpath": c.get("environment_relpath"),
            "license": lic,
            "license_basis": basis,
        })
    return {
        "schema_version": 2,
        "bom_format": "marmot-toolchain-sbom@2",
        "generated_by": "scripts/generate_sbom.py",
        "environment_id": desc.get("environment_id"),
        "descriptor_digest": man.get("descriptor_digest") or hermetic.digest_obj(desc),
        "offline_manifest_digest": hermetic.sha256_file(root / "toolchain-offline-manifest.json"),
        "toolchain_digest": _offline_toolchain_digest(desc, man),
        "components": comps,
        "python_dependencies": _pydeps(),
        "license_policy": "License identifiers are a best-effort inventory for release review; NOASSERTION means the offline bundle does not contain an authoritative license declaration and must be audited before redistribution.",
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--out", default=str(ROOT / "toolchain-sbom.json"))
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    root = Path(args.root)
    sbom = build_sbom(root)
    text = json.dumps(sbom, indent=2, sort_keys=True) + "\n"
    out = Path(args.out)
    if args.check:
        ok = out.is_file() and out.read_text(encoding="utf-8") == text
        res = {"ok": ok, "path": str(out), "components": len(sbom["components"])}
        if not ok:
            res["error"] = "SBOM is stale; regenerate with scripts/generate_sbom.py"
        print(json.dumps(res, indent=2, sort_keys=True) if args.json else json.dumps(res, sort_keys=True))
        return 0 if ok else 1
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(text, encoding="utf-8")
    res = {"ok": True, "path": str(out), "components": len(sbom["components"]),
           "sbom_digest": hermetic.digest_obj(json.loads(text))}
    print(json.dumps(res, indent=2, sort_keys=True) if args.json else json.dumps(res, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
