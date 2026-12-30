#!/usr/bin/env python3
"""Compile protocol Quint models to TLA+ and check for drift.

The committed TLA+ files under tla/generated/ are build artifacts compiled with
`quint compile --target tlaplus` from protocol/*.qnt. This script is the only
supported regeneration path; --check fails on any byte-level drift, missing
compiled model or stale extra file. Legacy hand-written TLA+ model-checking
configurations are not used as evidence by the active pipeline.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402

NON_MODEL_FILES = {"types"}


def protocol_models(root: Path):
    return sorted(p for p in (root / "protocol").glob("*.qnt") if p.stem not in NON_MODEL_FILES)


def _quint_env(root: Path, home: Path, env=None):
    env = dict(env or __import__("os").environ)
    env["QUINT_HOME"] = str(home)
    return env


def prepare_quint_home(root: Path, tmp: Path):
    """Create an offline QUINT_HOME pointing at the descriptor-pinned Apalache
    distribution so `quint compile --target tlaplus` never downloads anything."""
    apalache_entry = next(t for t in hermetic.load_descriptor(root)["tools"] if t["name"] == "apalache")
    apalache_bin, _ = hermetic.resolve_tool_path("apalache", root, __import__("os").environ)
    if apalache_bin is None:
        raise RuntimeError("apalache tool missing from pinned toolchain")
    version = apalache_entry.get("version_prefix") or "0.62.4"
    dist_root = Path(apalache_bin).resolve().parent.parent
    home = tmp / "quint-home"
    link = home / f"apalache-dist-{version}" / "apalache"
    link.parent.mkdir(parents=True, exist_ok=True)
    if not link.exists():
        link.symlink_to(dist_root, target_is_directory=True)
    return home


def compile_model(root: Path, model: Path, out_path: Path, env=None, timeout_ms: int = 120000):
    out_path.parent.mkdir(parents=True, exist_ok=True)
    argv = ["compile", "--target", "tlaplus", "--out", str(out_path), str(model.relative_to(root))]
    r = hermetic.run_tool_command("quint", argv, cwd=root, env=env, timeout_ms=timeout_ms, root=root)
    if r.get("timed_out"):
        return False, "timeout"
    if not r.get("ran"):
        return False, r.get("error") or "quint did not run"
    if r.get("exit_code") != 0:
        return False, ((r.get("stderr") or "") + "\n" + (r.get("stdout") or "")).strip()[-800:]
    if not out_path.is_file():
        return False, "quint reported success but produced no output file"
    return True, None


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(root: Path, *, write: bool = False):
    models = protocol_models(root)
    tla_dir = root / "tla" / "generated"
    tla_dir.mkdir(parents=True, exist_ok=True)
    errors = []
    results = {}
    expected_names = {m.stem + ".tla" for m in models}
    with tempfile.TemporaryDirectory(prefix="marmot-tla-") as td:
        tmp = Path(td)
        try:
            qhome = prepare_quint_home(root, tmp)
            qenv = _quint_env(root, qhome)
        except Exception as exc:
            errors.append(f"quint offline home setup failed: {exc}")
            qenv = None
        for model in models:
            if qenv is None:
                break
            name = model.stem
            compiled = tmp / (name + ".tla")
            ok, err = compile_model(root, model, compiled, env=qenv)
            rec = {
                "model": str(model.relative_to(root)).replace("\\", "/"),
                "generated_tla": f"tla/generated/{name}.tla",
                "compiled": ok,
                "drift": None,
                "source_sha256": sha256(model),
            }
            if not ok:
                rec["error"] = err
                errors.append(f"{name}: compile failed: {err}")
                results[name] = rec
                continue
            rec["compiled_sha256"] = sha256(compiled)
            target = tla_dir / (name + ".tla")
            if write:
                target.write_bytes(compiled.read_bytes())
                rec["written"] = True
                rec["drift"] = False
            elif not target.is_file():
                rec["drift"] = True
                errors.append(f"{name}: generated TLA missing: {rec['generated_tla']}")
            else:
                rec["committed_sha256"] = sha256(target)
                drift = target.read_bytes() != compiled.read_bytes()
                rec["drift"] = drift
                if drift:
                    errors.append(f"{name}: TLA drift between protocol/{name}.qnt and {rec['generated_tla']}")
            results[name] = rec
    if not write:
        existing = {p.name for p in tla_dir.glob("*.tla")}
        extra = sorted(existing - expected_names)
        missing = sorted(expected_names - existing)
        if extra:
            errors.append(f"stale extra generated TLA files: {extra}")
        if missing:
            errors.append(f"missing generated TLA files: {missing}")
    ok = not errors
    return {
        "ok": ok,
        "outcome": "passed" if ok else "failed",
        "mode": "write" if write else "check",
        "model_count": len(models),
        "checker": "quint-compile-tlaplus",
        "tla_generated_count": len(list(tla_dir.glob("*.tla"))),
        "errors": errors,
        "models": dict(sorted(results.items())),
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true", help="verify committed TLA equals fresh compilation")
    ap.add_argument("--write", action="store_true", help="rewrite tla/generated from protocol/*.qnt")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--root", default=str(ROOT))
    args = ap.parse_args(argv)
    if args.check and args.write:
        ap.error("choose --check or --write")
    res = run(Path(args.root), write=args.write)
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({k: res[k] for k in ("ok", "mode", "model_count", "tla_generated_count", "errors")}, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
