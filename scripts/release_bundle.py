#!/usr/bin/env python3
"""Produce and verify a self-contained formal verification release/evaluation bundle."""
from __future__ import annotations

import argparse
import io
import json
import os
import shutil
import subprocess
import sys
import tarfile
from pathlib import Path

sys.dont_write_bytecode = True

import yaml

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402
import validate_evidence as ve  # noqa: E402
import generate_sbom  # noqa: E402

BUNDLE_KIND = "marmot-formal-evaluation-release-bundle"
NORMALIZATION = ["strip_timestamps", "strip_abs_prefix", "sort_log_lines"]


def dump_json(path: Path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(obj, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def load_yaml(path: Path):
    return yaml.safe_load(path.read_text(encoding="utf-8"))


def _git(root: Path, args):
    cp = subprocess.run(["git"] + list(args), cwd=str(root), capture_output=True, text=True)
    if cp.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)} failed: {cp.stderr.strip()}")
    return cp.stdout


def _submodule_entries(root: Path):
    gm = root / ".gitmodules"
    if not gm.is_file():
        return {}
    cp = subprocess.run(
        ["git", "config", "-f", str(gm), "--get-regexp", r"^submodule\..*\.path$"],
        cwd=str(root), capture_output=True, text=True,
    )
    out = {}
    if cp.returncode != 0:
        return out
    for line in cp.stdout.splitlines():
        key, _, value = line.partition(" ")
        if key.startswith("submodule.") and key.endswith(".path"):
            name = key[len("submodule."):-len(".path")]
            out[name] = value.strip()
    return out


def _gitlink_commit(root: Path, sub_path: str):
    cp = subprocess.run(["git", "ls-tree", "HEAD", "--", sub_path], cwd=str(root), capture_output=True, text=True)
    if cp.returncode != 0:
        raise RuntimeError(f"git ls-tree failed for submodule {sub_path}: {cp.stderr.strip()}")
    for line in cp.stdout.splitlines():
        meta, _, path = line.partition("\t")
        parts = meta.split()
        if path == sub_path and len(parts) == 3 and parts[0] == "160000" and parts[1] == "commit":
            return parts[2]
    raise RuntimeError(f"submodule gitlink not found for {sub_path}")


def _extract_archive(cwd: Path, ref: str, dest: Path, label: str):
    cp = subprocess.run(["git", "archive", "--format=tar", ref], cwd=str(cwd), capture_output=True)
    if cp.returncode != 0:
        raise RuntimeError(f"git archive failed for {label}: " + cp.stderr.decode(errors="replace")[:300])
    dest.mkdir(parents=True, exist_ok=True)
    with tarfile.open(fileobj=io.BytesIO(cp.stdout), mode="r:") as tf:
        try:
            tf.extractall(dest, filter="data")
        except TypeError:
            tf.extractall(dest)


def _sanitize_module_metadata(dest: Path, native):
    mod_root = dest / ".git" / "modules"
    if not mod_root.is_dir():
        return
    for moddir in sorted(p for p in mod_root.rglob("*") if p.is_dir() and (p / "config").is_file() and (p / "HEAD").is_file()):
        name = moddir.relative_to(mod_root).as_posix()
        sub_path = native.get(name, name)
        worktree = dest / sub_path
        rel = os.path.relpath(worktree, moddir).replace(os.sep, "/")
        (moddir / "config").write_text(
            "[core]\n\trepositoryformatversion = 0\n\tfilemode = true\n\tbare = false\n"
            f"\tlogallrefupdates = true\n\tworktree = {rel}\n",
            encoding="utf-8",
        )


def _copy_git_metadata(root: Path, dest: Path):
    """Copy a sanitized .git directory so source/ is a clean pinned checkout."""
    src_git = root / ".git"
    dst_git = dest / ".git"
    if dst_git.exists():
        shutil.rmtree(dst_git)

    def ignore(dirpath, names):
        return {n for n in names if n in ("logs", "COMMIT_EDITMSG", "ORIG_HEAD", "FETCH_HEAD",
                                          "description", "index.lock", "hooks")}

    shutil.copytree(src_git, dst_git, ignore=ignore)
    (dst_git / "config").write_text(
        "[core]\n\trepositoryformatversion = 0\n\tfilemode = true\n\tbare = false\n"
        "\tlogallrefupdates = true\n",
        encoding="utf-8",
    )
    _sanitize_module_metadata(dest, _submodule_entries(root))
    cp = subprocess.run(["git", "read-tree", "HEAD"], cwd=str(dest), capture_output=True, text=True)
    if cp.returncode != 0:
        raise RuntimeError(f"git read-tree failed in source snapshot: {cp.stderr.strip()}")


def _snapshot_source(root: Path, commit: str, dest: Path):
    dest.mkdir(parents=True, exist_ok=True)
    _extract_archive(root, commit, dest, "source")
    subs = _submodule_entries(root)
    for name, sub_path in sorted(subs.items()):
        sub = root / sub_path
        if not sub.is_dir():
            raise RuntimeError(f"submodule {sub_path} missing from working tree")
        sub_commit = _gitlink_commit(root, sub_path)
        hp = subprocess.run(["git", "rev-parse", "HEAD"], cwd=str(sub), capture_output=True, text=True)
        if hp.returncode != 0 or hp.stdout.strip() != sub_commit:
            raise RuntimeError(f"submodule {sub_path} HEAD does not match pinned gitlink {sub_commit}")
        _extract_archive(sub, sub_commit, dest / sub_path, f"submodule {sub_path}")
    _copy_git_metadata(root, dest)
    for name, sub_path in sorted(subs.items()):
        src_git = root / sub_path / ".git"
        dst_sub = dest / sub_path
        if not src_git.is_file():
            raise RuntimeError(f"submodule {sub_path} has unsupported .git layout")
        gitfile = src_git.read_text(encoding="utf-8")
        if not gitfile.startswith("gitdir:"):
            raise RuntimeError(f"submodule {sub_path} has invalid .git file")
        (dst_sub / ".git").write_text(gitfile, encoding="utf-8")
        moddir = dest / ".git" / "modules" / name
        if moddir.is_dir():
            cp = subprocess.run(
                ["git", "--git-dir", str(moddir), "--work-tree", str(dst_sub), "read-tree", "HEAD"],
                cwd=str(dest), capture_output=True, text=True,
            )
            if cp.returncode != 0:
                raise RuntimeError(f"submodule index reset failed for {sub_path}: {cp.stderr.strip()}")
    gi = hermetic.git_info(dest)
    if not gi.get("ok") or not gi.get("clean") or gi.get("commit") != commit:
        raise RuntimeError(
            f"source snapshot is not a clean checkout of {commit}: "
            f"clean={gi.get('clean')} head={gi.get('commit')} error={gi.get('error')}"
        )


def _copy_tree(src: Path, dst: Path):
    if dst.exists():
        shutil.rmtree(dst)
    shutil.copytree(src, dst, ignore=shutil.ignore_patterns("__pycache__", "*.pyc", ".DS_Store"))


def _cache_path(rel: str) -> bool:
    parts = rel.split("/")
    return "__pycache__" in parts or rel.endswith(".pyc") or parts[-1] == ".DS_Store"


def _git_metadata_path(rel: str) -> bool:
    return any(part == ".git" for part in rel.split("/"))


def _write_transcripts(root: Path, evidence: Path, out: Path):
    rows = []
    for p in sorted((evidence / "checks").glob("*.json")):
        m = json.loads(p.read_text(encoding="utf-8"))
        cmd = m.get("command") or {}
        result = m.get("result") or {}
        arts = {}
        for k, a in sorted((m.get("artifacts") or {}).items()):
            arts[k] = {"path": "evidence/" + a.get("path", ""), "sha256": a.get("sha256")}
        rows.append({
            "check_or_property_id": m.get("check_or_property_id"),
            "argv": [hermetic.normalize_text(a, root) for a in (cmd.get("argv") or [])],
            "cwd": hermetic.normalize_text(cmd.get("cwd") or "", root),
            "env_digest": cmd.get("env_digest"),
            "timeout_ms": cmd.get("timeout_ms"),
            "exit_code": result.get("exit_code"),
            "outcome": result.get("outcome"),
            "expected_outcome": result.get("expected_outcome"),
            "failure_reason": result.get("failure_reason"),
            "artifacts": arts,
            "replay_command": m.get("replay_command"),
        })
    dump_json(out / "checks.json", {"schema_version": 2, "checks": rows})
    lines = []
    for r in rows:
        lines.append(
            f"{r['check_or_property_id']}: outcome={r['outcome']} expected={r['expected_outcome']} "
            f"exit={r['exit_code']} argv={' '.join(r['argv'])}"
        )
    (out / "commands.txt").write_text("\n".join(lines) + ("\n" if lines else ""), encoding="utf-8")


def _reexecution_md(manifest: dict) -> str:
    b = manifest["baseline"]
    rep = manifest.get("report_summary") or {}
    lines = [
        "# Re-execution instructions",
        "",
        "This release bundle is self-contained for offline inspection and re-execution.",
        "It contains the pinned source snapshot (`source/`, including the pinned `spec-source/` "
        "specification submodule), the v2 evidence bundle (`evidence/`),"
        "the toolchain descriptor/manifest/SBOM (`toolchain/`), pinned adapter commits (`adapters/`),",
        "generated registries/results (`generated/`), counterexamples, regression ledger and command transcripts.",
        "",
        "## Pinned identity",
        "",
        f"- Specification commit: `{b.get('spec_commit')}`",
        f"- Specification tree digest: `{b.get('spec_tree_digest')}`",
        f"- Clean tree: `{b.get('clean_tree')}`",
        f"- Toolchain digest: `{manifest.get('toolchain_digest')}`",
        f"- Inputs digest: `{manifest.get('inputs_digest')}`",
        f"- Normalized report digest: `{manifest.get('report_digest')}`",
        f"- Check outcomes: `{rep.get('check_outcomes')}`",
        "",
        "## Toolchain",
        "",
        "No network access is required or permitted. Provide the pinned offline tool bundle matching",
        "`toolchain/offline-manifest.json` (Python 3.15.2 with PyYAML, Node 26.5.0, Quint 0.35.1,",
        "OpenJDK 21 at `jdk-21/bin/java`, Apalache 0.62.4 at `apalache-0.62.4/apalache/bin/apalache-mc`",
        "(used for Quint-to-TLA+ compilation; legacy TLC configs are retired-not-evidence), plus",
        "optional Lean/Tamarin/Maude/Z3 components)",
        "and point `MARMOT_FORMAL_TOOLS` at it. Verify hashes before running:",
        "",
        "```sh",
        "export MARMOT_FORMAL_TOOLS=/path/to/.formal-tools",
        "python3 source/scripts/verify_all.py --mode tamper-tests --json",
        "```",
        "",
        "## Verify the release bundle structure and replay evidence",
        "",
        "Verification checks hashes, manifests, clean source checkout, inputs, replays",
        "counterexample traces, and by default re-executes the complete verification from the",
        "embedded clean source snapshot (use --no-reexecute only for inspection; that is not",
        "",
        "```sh",
        "python3 source/scripts/release_bundle.py --check --bundle . --json  # reexecutes by default",
        "python3 source/scripts/release_bundle.py --check --bundle . --no-reexecute --json  # structural only, not authoritative",
        "```",
        "",
        "## Re-execute the complete verification from the pinned source snapshot",
        "",
        "```sh",
        "cd source",
        f"python3 scripts/verify_all.py --mode verify --baseline {b.get('spec_commit')} --offline --json",
        "```",
        "",
        "This re-runs all property witnesses, bounded invariant simulation, TLA+ drift checks,",
        "ambiguity probes, conformance corpus, regression ledger, mutation gate, oracle",
        "known answers, bounds/toolchain/validator checks and regenerates the report in a temporary",
        "directory. The normalized report digest and outcome counts must match the values above.",
        "",
        "## Verify the included evidence bundle (independent re-execution)",
        "",
        "```sh",
        "cd source",
        "python3 scripts/verify_all.py --mode verify-evidence --bundle ../evidence --offline --json",
        "python3 scripts/validate_evidence.py --bundle ../evidence --json",
        "```",
        "",
        "## Regenerate evidence deliberately",
        "",
        "```sh",
        "cd source",
        f"python3 scripts/verify_all.py --mode write-evidence --baseline {b.get('spec_commit')} --offline --out-dir /tmp/new-evidence-bundle --evaluation-dir /tmp/new-evaluation --json",
        "```",
        "",
        "## Notes",
        "",
        "- Live implementation adapters not delivered by the offline harness are marked unsupported in `adapters/adapters.yaml`; fixture defect-mode regressions do not constitute live implementation assurance.",
        "- Generated reports contain no hostnames, absolute host paths or wall-clock timestamps; diagnostics are in untrusted sidecar metadata only.",
        "- See `evidence/report.md` and `generated/results.json` for claims, findings, uncovered obligations and non-claims.",
        "",
    ]
    return "\n".join(lines)


def build_release(root: Path, evidence: Path, out_dir: Path, baseline: str = "HEAD"):
    root = Path(root)
    evidence = Path(evidence)
    out_dir = Path(out_dir)
    errors = []
    gi = hermetic.git_info(root)
    if not gi.get("ok") or not gi.get("clean"):
        return {"ok": False, "errors": ["source tree must be a clean git checkout"]}
    commit = gi["commit"]
    if baseline and baseline != "HEAD":
        resolved = _git(root, ["rev-parse", baseline]).strip()
        if resolved != commit:
            errors.append(f"baseline {baseline} ({resolved}) does not match HEAD ({commit})")
    if out_dir.exists() and any(out_dir.iterdir()):
        errors.append(f"out-dir must be new or empty: {out_dir}")
    tc = hermetic.check_toolchain(root)
    if not tc.get("ok"):
        errors.append("toolchain check failed: " + "; ".join(tc.get("errors") or []))
    ev_res = ve.validate_bundle_structure(root, evidence, verify_against_tree=True,
                                          require_expected_ids=True, replay=True)
    if not ev_res.get("ok"):
        errors.extend(["evidence validation: " + e for e in (ev_res.get("errors") or [])[:20]])
    if errors:
        return {"ok": False, "errors": errors}
    report = json.loads((evidence / "report.json").read_text(encoding="utf-8"))
    ev_manifest = json.loads((evidence / "manifest.json").read_text(encoding="utf-8"))
    out_dir.mkdir(parents=True, exist_ok=True)

    _snapshot_source(root, commit, out_dir / "source")
    _copy_tree(evidence, out_dir / "evidence")

    tool_dir = out_dir / "toolchain"
    tool_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy2(root / "toolchain-descriptor.json", tool_dir / "descriptor.json")
    shutil.copy2(root / "toolchain-offline-manifest.json", tool_dir / "offline-manifest.json")
    sbom = generate_sbom.build_sbom(root)
    dump_json(tool_dir / "sbom.json", sbom)

    adapters_path = root / "conformance" / "adapters" / "adapters.yaml"
    adapters_doc = load_yaml(adapters_path)
    (out_dir / "adapters").mkdir(parents=True, exist_ok=True)
    shutil.copy2(adapters_path, out_dir / "adapters" / "adapters.yaml")
    pinned = []
    for a in adapters_doc.get("adapters") or []:
        pinned.append({
            "adapter_id": a.get("adapter_id"),
            "repository": a.get("repository"),
            "implementation_commit": a.get("implementation_commit"),
            "adapter_version": a.get("adapter_version"),
            "live_status": a.get("live_status"),
            "live_unsupported_reason": a.get("live_unsupported_reason"),
            "fixture_status": a.get("fixture_status"),
            "supported_features": sorted(a.get("supported_features") or []),
            "defect_modes": sorted(a.get("defect_modes") or []),
        })
    dump_json(out_dir / "adapters" / "pinned-commits.json", {
        "schema_version": 2,
        "adapters": sorted(pinned, key=lambda x: x["adapter_id"] or ""),
        "note": "Adapters marked live_status=unsupported are excluded from assurance; fixture regressions test classification contracts only.",
    })

    gen_dir = out_dir / "generated"
    spec = root / "spec"
    for name in ("obligations", "properties", "claims", "ambiguities", "assumptions", "mutant-targets"):
        p = spec / (name + ".yaml")
        if p.exists():
            dump_json(gen_dir / (name + ".json"), load_yaml(p))
    dump_json(gen_dir / "results.json", {
        "schema_version": 2,
        "baseline": report.get("baseline"),
        "toolchain_digest": report.get("toolchain_digest"),
        "inputs_digest": report.get("inputs_digest"),
        "summary": report.get("summary"),
        "claims": report.get("claims"),
        "findings": report.get("findings"),
        "ambiguities": report.get("ambiguities"),
        "obligations": {"counts": (report.get("obligations") or {}).get("counts"),
                        "uncovered": ((report.get("obligations") or {}).get("uncovered") or [])},
        "non_claims": report.get("non_claims"),
    })

    _copy_tree(evidence / "counterexamples", out_dir / "counterexamples")
    reg_dir = root / "conformance" / "corpus" / "regressions"
    if reg_dir.exists():
        _copy_tree(reg_dir, out_dir / "regressions")
    _write_transcripts(root, evidence, out_dir / "transcripts")

    report_digest = hermetic.digest_obj(report)
    manifest = {
        "schema_version": 2,
        "bundle_kind": BUNDLE_KIND,
        "baseline": {
            "spec_commit": commit,
            "spec_tree_digest": gi.get("tree_hash"),
            "clean_tree": True,
        },
        "toolchain_digest": tc.get("toolchain_digest"),
        "inputs_digest": ev_manifest.get("inputs_digest"),
        "report_digest": report_digest,
        "report_summary": {
            "check_outcomes": (report.get("summary") or {}).get("check_outcomes"),
            "properties_total": (report.get("summary") or {}).get("properties_total"),
            "claims_passed": (report.get("summary") or {}).get("claims_passed"),
            "claims_falsified": (report.get("summary") or {}).get("claims_falsified"),
            "findings_count": (report.get("summary") or {}).get("findings_count"),
        },
        "evidence_manifest_sha256": hermetic.sha256_file(evidence / "manifest.json"),
        "sbom_digest": hermetic.digest_obj(sbom),
        "adapters_digest": hermetic.digest_obj(pinned),
        "source_git": {
            "commit": commit,
            "tree_digest": gi.get("tree_hash"),
            "clean": True,
            "note": "source/.git and pinned submodule git metadata are sanitized copies of the pinned clean checkout; excluded from files digest.",
        },
        "files": [],
        "files_digest": None,
        "file_count": 0,
        "normalization": NORMALIZATION,
        "replay_commands": {
            "verify": f"cd source && python3 scripts/verify_all.py --mode verify --baseline {commit} --offline --json",
            "verify_evidence": "cd source && python3 scripts/verify_all.py --mode verify-evidence --bundle ../evidence --offline --json",
            "check_release": "python3 source/scripts/release_bundle.py --check --bundle . --json",
        },
        "integrity": {
            "scheme": "sha256-manifest",
            "signed": False,
            "signature": None,
            "limitation": "Self-consistent SHA-256 hashes only; no digital signature. A fully consistent rewrite of files and manifest cannot be detected structurally; integrity relies on independent re-execution (release_bundle.py --check default) or an external signature.",
        },
        "non_claims": report.get("non_claims") or [],
    }
    (out_dir / "REEXECUTION.md").write_text(_reexecution_md(manifest), encoding="utf-8")
    files = []
    for p in sorted(out_dir.rglob("*")):
        if not p.is_file():
            continue
        rel = str(p.relative_to(out_dir)).replace("\\", "/")
        if rel == "manifest.json" or _git_metadata_path(rel) or _cache_path(rel):
            continue
        files.append({"path": rel, "sha256": hermetic.sha256_file(p), "size": p.stat().st_size})
    manifest["files"] = files
    manifest["file_count"] = len(files)
    manifest["files_digest"] = hermetic.digest_obj(files)
    dump_json(out_dir / "manifest.json", manifest)
    return {
        "ok": True,
        "out_dir": str(out_dir),
        "baseline": manifest["baseline"],
        "toolchain_digest": manifest["toolchain_digest"],
        "inputs_digest": manifest["inputs_digest"],
        "report_digest": manifest["report_digest"],
        "files_digest": manifest["files_digest"],
        "file_count": manifest["file_count"],
        "errors": [],
    }


def check_release(bundle: Path, reexecute: bool = True):
    bundle = Path(bundle)
    errors = []
    manifest_path = bundle / "manifest.json"
    if not manifest_path.is_file():
        return {"ok": False, "errors": ["manifest.json missing"]}
    bm = json.loads(manifest_path.read_text(encoding="utf-8"))
    if bm.get("schema_version") != 2 or bm.get("bundle_kind") != BUNDLE_KIND:
        errors.append("release manifest schema_version/bundle_kind invalid")
    if bm.get("normalization") != NORMALIZATION:
        errors.append("release manifest normalization invalid")
    integ = bm.get("integrity")
    if not isinstance(integ, dict) or integ.get("scheme") != "sha256-manifest" or integ.get("signed") is not False or not integ.get("limitation"):
        errors.append("release manifest integrity declaration invalid (must state sha256-manifest, signed=false, limitation)")
    listed = {f["path"]: f for f in bm.get("files") or []}
    actual = {}
    for p in sorted(bundle.rglob("*")):
        if not p.is_file():
            continue
        rel = str(p.relative_to(bundle)).replace("\\", "/")
        if rel == "manifest.json" or _git_metadata_path(rel) or _cache_path(rel):
            continue
        actual[rel] = hermetic.sha256_file(p)
    if set(listed) != set(actual):
        errors.append(f"release file set mismatch: missing={sorted(set(listed)-set(actual))[:5]} extra={sorted(set(actual)-set(listed))[:5]}")
    for rel in sorted(set(listed) & set(actual)):
        if listed[rel].get("sha256") != actual[rel]:
            errors.append(f"release file hash mismatch: {rel}")
    if hermetic.digest_obj(bm.get("files") or []) != bm.get("files_digest"):
        errors.append("release files_digest does not recompute")
    src = bundle / "source"
    gi = hermetic.git_info(src)
    if not gi.get("ok") or not gi.get("clean"):
        errors.append("release source/.git is not a clean checkout")
    if gi.get("commit") != (bm.get("baseline") or {}).get("spec_commit"):
        errors.append("release source HEAD does not match baseline spec_commit")
    ev = bundle / "evidence"
    if not (ev / "manifest.json").is_file():
        errors.append("release evidence/manifest.json missing")
    else:
        if hermetic.sha256_file(ev / "manifest.json") != bm.get("evidence_manifest_sha256"):
            errors.append("evidence manifest sha256 mismatch")
        evm = json.loads((ev / "manifest.json").read_text(encoding="utf-8"))
        if evm.get("inputs_digest") != bm.get("inputs_digest"):
            errors.append("release inputs_digest mismatch with evidence manifest")
        if (evm.get("baseline") or {}).get("spec_commit") != (bm.get("baseline") or {}).get("spec_commit"):
            errors.append("release baseline commit mismatch with evidence manifest")
    rp = ev / "report.json"
    if rp.is_file():
        rep = json.loads(rp.read_text(encoding="utf-8"))
        if hermetic.digest_obj(rep) != bm.get("report_digest"):
            errors.append("release report_digest does not recompute")
    else:
        errors.append("evidence/report.json missing")
    sb = bundle / "toolchain" / "sbom.json"
    if sb.is_file():
        if hermetic.digest_obj(json.loads(sb.read_text(encoding="utf-8"))) != bm.get("sbom_digest"):
            errors.append("release sbom_digest does not recompute")
    else:
        errors.append("toolchain/sbom.json missing")
    if not errors:
        res = ve.validate_bundle_structure(
            src, ev, verify_against_tree=True, require_expected_ids=True,
            replay=True,
        )
        if not res.get("ok"):
            errors.extend(["embedded evidence validation: " + e for e in (res.get("errors") or [])[:20]])
    if reexecute and not errors:
        res = ve.validate_evidence_bundle(src, ev, reexecute=True)
        if not res.get("ok"):
            errors.extend(["embedded evidence re-execution: " + e for e in (res.get("errors") or [])[:20]])
    return {
        "ok": not errors,
        "schema_version": 2,
        "bundle_kind": bm.get("bundle_kind"),
        "file_count": len(actual),
        "reexecuted": bool(reexecute),
        "signed": bool((bm.get("integrity") or {}).get("signed", False)),
        "integrity_limitation": (bm.get("integrity") or {}).get("limitation"),
        "report_digest": bm.get("report_digest"),
        "errors": errors,
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--evidence-bundle")
    ap.add_argument("--out-dir")
    ap.add_argument("--baseline", default="HEAD")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--bundle")
    ap.add_argument("--reexecute", action="store_true", help="compatibility flag; re-execution is the default")
    ap.add_argument("--no-reexecute", action="store_true", help="structural checks only (not authoritative)")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    if args.check:
        res = check_release(Path(args.bundle or "."), reexecute=(not args.no_reexecute))
    else:
        if not args.evidence_bundle or not args.out_dir:
            ap.error("--evidence-bundle and --out-dir required unless --check")
        res = build_release(Path(args.root), Path(args.evidence_bundle), Path(args.out_dir), baseline=args.baseline)
    print(json.dumps(res, indent=2, sort_keys=True))
    return 0 if res.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main())
