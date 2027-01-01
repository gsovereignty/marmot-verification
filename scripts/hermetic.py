#!/usr/bin/env python3
"""Hermetic environment, toolchain resolution/verification, clean-tree checks,
offline guards and deterministic command normalization."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

sys.dont_write_bytecode = True

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
DESCRIPTOR_PATH = ROOT / "toolchain-descriptor.json"
MANIFEST_PATH = ROOT / "toolchain-offline-manifest.json"

ABS_RE = re.compile(r"(/(?:Users|Volumes|home|private|tmp|var|opt|usr/local)/[^\s\"']*)")
TIMESTAMP_RE = re.compile(r"\b\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:\d{2})?\b")
DURATION_RE = re.compile(r"\b(?:duration|elapsed|time)[:=]\s*\d+(?:\.\d+)?\s*(?:ms|s|µs|ns)?\b|\(\d+(?:\.\d+)?\s*(?:ms|s|µs|ns)\)", re.I)


def canonical_json(obj):
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=True)


def digest_obj(obj):
    return hashlib.sha256(canonical_json(obj).encode("utf-8")).hexdigest()


def tree_digest(path: Path) -> dict:
    """Deterministic content digest of a tool payload directory tree."""
    path = Path(path)
    entries = []
    file_count = 0
    for dirpath, dirnames, filenames in os.walk(path, followlinks=False):
        dirnames.sort()
        filenames.sort()
        for name in filenames:
            p = Path(dirpath) / name
            rel = str(p.relative_to(path)).replace("\\", "/")
            if p.is_symlink():
                entries.append([rel, "symlink", os.readlink(p)])
            else:
                entries.append([rel, "file", sha256_file(p)])
                file_count += 1
    return {
        "sha256": digest_obj(entries),
        "file_count": file_count,
        "entry_count": len(entries),
    }


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def load_descriptor(root: Path = ROOT):
    return json.loads((root / "toolchain-descriptor.json").read_text(encoding="utf-8"))


def load_manifest(root: Path = ROOT):
    p = root / "toolchain-offline-manifest.json"
    if not p.exists():
        return None
    return json.loads(p.read_text(encoding="utf-8"))


def bundle_root(root: Path = ROOT, env=None):
    env = env or os.environ
    desc = load_descriptor(root)
    key = desc["offline_bundle"].get("root_env", "MARMOT_FORMAL_TOOLS")
    if env.get(key):
        p = Path(env[key])
        if p.exists():
            return p
    for k in ("FORMAL_TOOLS_DIR", "MARMOT_TOOLS_DIR"):
        if env.get(k) and Path(env[k]).exists():
            return Path(env[k])
    rel = desc["offline_bundle"].get("fallback_relative_dir", "../.formal-tools")
    cand = (root / rel).resolve()
    if cand.exists():
        return cand
    return None


def _resolve_tool(entry, root, env, broot):
    override = entry.get("env_override")
    for key in [override, entry.get("alt_env_override")]:
        if key and env.get(key):
            p = Path(env[key])
            if p.exists():
                return p, "env:" + key
    bundle_rel = entry.get("bundle_path")
    if bundle_rel and broot is not None:
        p = broot / bundle_rel
        if p.exists():
            return p, "bundle"
    cmd = entry.get("command")
    if cmd:
        path = env.get("PATH") or os.environ.get("PATH", "")
        found = shutil.which(cmd, path=path)
        if found:
            return Path(found), "path"
    # artifact-only entry may still resolve under bundle root
    if bundle_rel:
        p = Path(bundle_rel)
        if p.exists():
            return p, "artifact"
    return None, "missing"


def resolve_tool_path(name: str, root: Path = ROOT, env=None):
    """Resolve a descriptor tool to its executable/artifact path.

    Used by checker adapters so tool resolution and offline bundle rules stay
    centralized in hermetic.py.
    """
    env = env or os.environ
    entry = next((t for t in load_descriptor(root)["tools"] if t["name"] == name), None)
    if entry is None:
        return None, "unknown"
    return _resolve_tool(entry, root, env, bundle_root(root, env))


def _java_env_bin(root: Path = ROOT, env=None):
    resolved, _ = resolve_tool_path("java", root, env)
    if resolved is None:
        return None
    p = Path(resolved)
    if p.exists():
        return p.resolve().parent
    return None


def _apply_java_env(out: dict, root: Path = ROOT, env=None):
    """Make Java-based tools (Apalache, TLC) use the descriptor-pinned JDK,
    never a host JVM that happens to appear earlier on PATH."""
    jbin = _java_env_bin(root, env)
    if jbin is not None:
        out["PATH"] = str(jbin) + os.pathsep + (out.get("PATH") or "")
        out["JAVA_HOME"] = str(jbin.parent)
    return out


def _sanitize_version(text: str) -> str:
    text = re.sub(r"\s+", " ", text or "").strip()
    text = ABS_RE.sub("<PATH>", text)
    return text[:200]


def _version_check(entry, resolved: Path, env, root: Path = ROOT):
    args = entry.get("version_args")
    if not args:
        return {"status": "ok", "version_line": entry.get("version_prefix", "artifact")}
    run_env = dict(os.environ)
    run_env.update(entry.get("env_extra") or {})
    desc_env = load_descriptor(root).get("normalized_env") or {}
    # apply only tool-safe normalized env keys (not paths)
    for k in ("ELAN_TOOLCHAIN", "ELAN_OFFLINE", "LC_ALL", "LANG", "TZ"):
        if k in desc_env:
            run_env[k] = desc_env[k]
    # help maude-based tamarin find maude without storing a host path in evidence
    if entry["name"] == "tamarin":
        maude_entry = next((t for t in load_descriptor(root)["tools"] if t["name"] == "maude"), None)
        if maude_entry:
            mp, _ = _resolve_tool(maude_entry, root, env, bundle_root(root, env))
            if mp:
                run_env["MAUDE_LIB"] = str(Path(mp).resolve().parent)
    _apply_java_env(run_env, root, env)
    try:
        cp = subprocess.run([str(resolved)] + list(args), capture_output=True, text=True, timeout=10,
                            env=run_env, cwd=str(root))
        out = cp.stdout + "\n" + cp.stderr
        prefix = entry.get("version_prefix", "")
        if prefix and prefix not in out:
            return {"status": "version_mismatch", "version_line": _sanitize_version(out)}
        # capture stable version fragment: prefix is authoritative; full line sanitized only for mismatch
        return {"status": "ok", "version": prefix or _sanitize_version(out)}
    except subprocess.TimeoutExpired:
        return {"status": "timeout", "version": None}
    except Exception as exc:
        return {"status": "error", "version": None, "detail": type(exc).__name__}


def check_toolchain(root: Path = ROOT, env=None, include_optional: bool = True):
    desc = load_descriptor(root)
    man = load_manifest(root)
    env = env or os.environ
    broot = bundle_root(root, env)
    records = []
    errors = []
    manifest_entries = {}
    if man:
        for item in man.get("components") or []:
            manifest_entries[item["name"]] = item
    for entry in desc["tools"]:
        name = entry["name"]
        if not include_optional and not entry.get("required"):
            continue
        resolved, via = _resolve_tool(entry, root, env, broot)
        rec = {
            "name": name,
            "required": bool(entry.get("required")),
            "required_for": entry.get("required_for") or [],
            "resolved_via": via,
            "status": "missing",
            "version": None,
            "sha256": None,
        }
        if resolved is None:
            if entry.get("required"):
                errors.append(f"required tool missing: {name}")
            else:
                rec["status"] = "optional_missing"
            records.append(rec)
            continue
        try:
            real = resolved.resolve()
            if real.is_file():
                rec["sha256"] = sha256_file(real)
            else:
                rec["status"] = "not_a_file"
                if entry.get("required"):
                    errors.append(f"tool target not a file: {name}")
                records.append(rec)
                continue
        except Exception as exc:
            rec["status"] = "hash_error"
            rec["detail"] = type(exc).__name__
            if entry.get("required"):
                errors.append(f"tool hash error: {name}")
            records.append(rec)
            continue
        # Content-pin the full bundled payload tree when declared, so a
        # launcher-only hash cannot stand in for the JDK/jar/node_modules.
        payload_rel = entry.get("payload_path")
        if payload_rel:
            rec["payload_path"] = payload_rel
            if broot is not None and (broot / payload_rel).exists():
                payload_dir = (broot / payload_rel).resolve()
                try:
                    pd = tree_digest(payload_dir)
                    rec["payload_sha256"] = pd["sha256"]
                    rec["payload_file_count"] = pd["file_count"]
                except Exception as exc:
                    rec["status"] = "payload_hash_error"
                    rec["detail"] = type(exc).__name__
                    if entry.get("required"):
                        errors.append(f"tool payload hash error: {name}")
                    records.append(rec)
                    continue
            elif entry.get("required"):
                errors.append(f"required tool payload missing: {name} ({payload_rel})")
                rec["status"] = "payload_missing"
                records.append(rec)
                continue
        vc = _version_check(entry, resolved, env, root)
        rec["version"] = vc.get("version") or entry.get("version_prefix")
        if vc["status"] != "ok":
            rec["status"] = "version_" + vc["status"] if vc["status"] != "version_mismatch" else "version_mismatch"
            rec["version_line"] = vc.get("version_line")
            if entry.get("required"):
                errors.append(f"required tool version check failed: {name} ({rec['status']})")
            else:
                rec["status"] = "optional_unavailable"
        else:
            rec["status"] = "ok"
        if man is not None and rec["status"] == "ok":
            pinned = manifest_entries.get(name)
            if pinned is None:
                errors.append(f"tool missing from offline manifest: {name}")
                rec["status"] = "unpinned"
            elif rec["sha256"] != pinned.get("sha256"):
                errors.append(f"tool hash mismatch vs offline manifest: {name}")
                rec["status"] = "hash_mismatch"
            elif pinned.get("payload_path") and (rec.get("payload_path") != pinned.get("payload_path")
                                                  or rec.get("payload_sha256") != pinned.get("payload_sha256")):
                errors.append(f"tool payload hash/path mismatch vs offline manifest: {name}")
                rec["status"] = "payload_hash_mismatch"
        elif man is not None and entry.get("required") and rec["status"] != "ok":
            pass
        records.append(rec)
    if man is None:
        errors.append("offline toolchain manifest missing")
    # The hashed toolchain digest covers the descriptor, the content-pinned
    # offline manifest and every required tool actually used by active checks.
    # Optional tools present on PATH are validated (when resolvable) and
    # reported in the untrusted tool inventory, but their host-dependent
    # availability must not perturb the reproducible digest.
    toolchain_body = {
        "environment_id": desc["environment_id"],
        "descriptor_sha256": digest_obj(desc),
        "manifest_sha256": digest_obj(man) if man else None,
        "required_tools": sorted(
            [{k: r.get(k) for k in ("name", "required", "status", "version", "sha256",
                                     "payload_path", "payload_sha256", "payload_file_count")} for r in records if r["required"]],
            key=lambda x: x["name"],
        ),
    }
    digest = digest_obj(toolchain_body)
    return {
        "ok": not errors,
        "errors": errors,
        "environment_id": desc["environment_id"],
        "toolchain_digest": digest,
        "tools": records,
        "toolchain_body": toolchain_body,
        "manifest_present": man is not None,
        "offline_guard": offline_guard_assessment(),
    }


def offline_guard_assessment():
    """Record how each tool class is kept off the network in offline mode.

    Python and Node child processes are denied network access in-process by
    scripts/_offline_guard. Java (Apalache, TLC), Lean and Tamarin get
    proxy-variable poisoning only, which is advisory and not an OS-level
    network sandbox."""
    return {
        "scope": "child processes launched through hermetic.subprocess_env / run_tool_command when MARMOT_OFFLINE=1",
        "python": {"enforced": True, "advisory": False,
                   "mechanism": "sitecustomize socket block via PYTHONPATH (connect, connect_ex, create_connection, getaddrinfo, gethostbyname)"},
        "node": {"enforced": True, "advisory": False,
                 "mechanism": "preloaded offline_guard.js via NODE_OPTIONS --require; denies non-loopback socket connect and DNS resolution"},
        "quint": {"enforced": True, "advisory": False,
                  "mechanism": "runs under Node, covered by the Node preload, plus proxy-variable poisoning"},
        "java": {"enforced": False, "advisory": True,
                 "mechanism": "proxy-variable poisoning only; no OS-level network isolation"},
        "lean": {"enforced": False, "advisory": True,
                 "mechanism": "proxy-variable poisoning and ELAN_OFFLINE only; no OS-level network isolation"},
        "tamarin": {"enforced": False, "advisory": True,
                    "mechanism": "proxy-variable poisoning only; no OS-level network isolation"},
    }


def write_manifest(root: Path = ROOT, env=None):
    desc = load_descriptor(root)
    env = env or os.environ
    broot = bundle_root(root, env)
    comps = []
    for entry in desc["tools"]:
        resolved, via = _resolve_tool(entry, root, env, broot)
        if resolved is None:
            continue
        real = resolved.resolve()
        if not real.is_file():
            continue
        vc = _version_check(entry, resolved, env, root)
        if vc["status"] != "ok":
            if entry.get("required"):
                raise RuntimeError(f"required tool {entry['name']} failed version check: {vc}")
            continue
        if entry.get("bundle_path"):
            rel = entry["bundle_path"]
        elif via == "env:" + str(entry.get("env_override")):
            rel = "ENV:" + str(entry.get("env_override"))
        else:
            rel = "PATH:" + str(entry.get("command") or entry["name"])
        comp = {
            "name": entry["name"],
            "version": entry.get("version_prefix"),
            "environment_relpath": rel.replace("\\", "/"),
            "sha256": sha256_file(real),
            "required": bool(entry.get("required")),
        }
        payload_rel = entry.get("payload_path")
        if payload_rel and broot is not None and (broot / payload_rel).exists():
            pd = tree_digest((broot / payload_rel).resolve())
            comp["payload_path"] = payload_rel
            comp["payload_sha256"] = pd["sha256"]
            comp["payload_file_count"] = pd["file_count"]
        comps.append(comp)
    man = {
        "schema_version": 2,
        "environment_id": desc["environment_id"],
        "descriptor_digest": digest_obj(desc),
        "bundle_mode": "relocatable-offline-manifest",
        "components": sorted(comps, key=lambda x: x["name"]),
    }
    p = root / "toolchain-offline-manifest.json"
    p.write_text(json.dumps(man, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    return {"ok": True, "path": "toolchain-offline-manifest.json", "components": len(comps), "manifest_digest": digest_obj(man)}


def normalized_env_digest(env=None, root: Path = ROOT):
    """Digest of the normalized child environment imposed by subprocess_env.

    Host environment values are never hashed; the descriptor's normalized_env
    mapping is authoritative and identical across hosts/directories."""
    desc = load_descriptor(root)
    selected = {key: desc["normalized_env"][key] for key in (desc.get("normalized_env") or {})}
    return digest_obj(selected)


def subprocess_env(env=None, root: Path = ROOT):
    desc = load_descriptor(root)
    env = env or os.environ
    out = dict(env)
    out.update(desc.get("normalized_env") or {})
    # Offline guard: invalidate external proxies so accidental network access
    # fails rather than succeeds. Loopback stays direct so local tool servers
    # (Quint -> Apalache gRPC on localhost) still work offline.
    out.pop("grpc_proxy", None)
    out["http_proxy"] = "http://127.0.0.1:9"
    out["https_proxy"] = "http://127.0.0.1:9"
    out["HTTP_PROXY"] = "http://127.0.0.1:9"
    out["HTTPS_PROXY"] = "http://127.0.0.1:9"
    out["ALL_PROXY"] = "http://127.0.0.1:9"
    out["NO_PROXY"] = "localhost,127.0.0.1,::1"
    out["no_proxy"] = "localhost,127.0.0.1,::1"
    out["no_grpc_proxy"] = "localhost,127.0.0.1,::1"
    out["PYTHONDONTWRITEBYTECODE"] = "1"
    # Install the offline guard in every child Python process (via
    # sitecustomize) when offline mode is requested through the environment.
    if out.get("MARMOT_OFFLINE") == "1" or os.environ.get("MARMOT_OFFLINE") == "1":
        guard_dir = str((root / "scripts" / "_offline_guard").resolve())
        existing = out.get("PYTHONPATH") or ""
        parts = [p for p in existing.split(os.pathsep) if p]
        if guard_dir not in parts:
            out["PYTHONPATH"] = os.pathsep.join([guard_dir] + parts)
        node_guard = str((root / "scripts" / "_offline_guard" / "offline_guard.js").resolve())
        node_opts = out.get("NODE_OPTIONS") or ""
        if node_guard not in node_opts:
            out["NODE_OPTIONS"] = (node_opts + " " if node_opts else "") + "--require " + node_guard
    _apply_java_env(out, root, env)
    return out


def portable_tool_command(entry_name: str, root: Path = ROOT):
    desc = load_descriptor(root)
    entry = next(t for t in desc["tools"] if t["name"] == entry_name)
    # command tokens in evidence must be relative/tool names, never host absolute paths
    return entry.get("command") or ("artifact:" + entry.get("bundle_path", entry_name))


def run_tool_command(tool_name: str, args, cwd: Path, env=None, timeout_ms: int = 120000, root: Path = ROOT):
    resolved, via = _resolve_tool(
        next(t for t in load_descriptor(root)["tools"] if t["name"] == tool_name),
        root, env or os.environ, bundle_root(root, env))
    if resolved is None:
        return {
            "ran": False, "exit_code": None, "timed_out": False, "stdout": "", "stderr": "",
            "error": f"tool missing: {tool_name}",
            "command": {"argv": [portable_tool_command(tool_name, root)] + list(args), "cwd": str(cwd), "timeout_ms": timeout_ms},
        }
    argv = [str(resolved)] + list(args)
    started = time.monotonic()
    try:
        cp = subprocess.run(argv, cwd=str(cwd), env=subprocess_env(env, root), capture_output=True, text=True, timeout=timeout_ms / 1000.0)
        return {
            "ran": True, "exit_code": cp.returncode, "timed_out": False,
            "stdout": cp.stdout, "stderr": cp.stderr,
            "command": {"argv": [portable_tool_command(tool_name, root)] + list(args), "cwd": str(cwd), "timeout_ms": timeout_ms},
        }
    except subprocess.TimeoutExpired as exc:
        out = exc.stdout.decode() if isinstance(exc.stdout, bytes) else (exc.stdout or "")
        err = exc.stderr.decode() if isinstance(exc.stderr, bytes) else (exc.stderr or "")
        return {
            "ran": True, "exit_code": None, "timed_out": True,
            "stdout": out, "stderr": err,
            "command": {"argv": [portable_tool_command(tool_name, root)] + list(args), "cwd": str(cwd), "timeout_ms": timeout_ms},
        }
    except Exception as exc:
        return {
            "ran": False, "exit_code": None, "timed_out": False,
            "stdout": "", "stderr": str(exc),
            "command": {"argv": [portable_tool_command(tool_name, root)] + list(args), "cwd": str(cwd), "timeout_ms": timeout_ms},
        }


def normalize_text(text: str, root: Path | None = None):
    if text is None:
        return ""
    s = TIMESTAMP_RE.sub("<TIMESTAMP>", text)
    s = DURATION_RE.sub("<DURATION>", s)
    if root:
        root_str = str(Path(root).resolve())
        s = s.replace(root_str, "<ROOT>")
    s = ABS_RE.sub("<ABS>", s)
    # Hostname and user identifiers must never survive into normalized output.
    import socket
    import getpass
    hosts = {os.environ.get("HOSTNAME") or "", os.environ.get("HOST") or ""}
    try:
        hosts.add(socket.gethostname())
        hosts.add(socket.getfqdn())
    except Exception:
        pass
    users = {os.environ.get("USER") or "", os.environ.get("LOGNAME") or ""}
    try:
        users.add(getpass.getuser())
    except Exception:
        pass
    for host in sorted((h for h in hosts if h and len(h) >= 3), key=len, reverse=True):
        s = s.replace(host, "<HOST>")
        short = host.split(".")[0]
        if len(short) >= 3:
            s = s.replace(short, "<HOST>")
    for user in sorted((u for u in users if u and len(u) >= 3), key=len, reverse=True):
        s = s.replace(user, "<USER>")
    return s


def normalize_lines(text: str, root: Path | None = None, sort_lines: bool = False):
    lines = [normalize_text(line, root).rstrip() for line in (text or "").splitlines()]
    if sort_lines:
        lines = sorted(lines)
    return "\n".join(lines) + ("\n" if lines else "")


def git_info(root: Path = ROOT):
    try:
        head = subprocess.run(["git", "rev-parse", "HEAD"], cwd=str(root), capture_output=True, text=True, timeout=15)
        status = subprocess.run(["git", "status", "--porcelain"], cwd=str(root), capture_output=True, text=True, timeout=15)
        tree = subprocess.run(["git", "rev-parse", "HEAD^{tree}"], cwd=str(root), capture_output=True, text=True, timeout=15)
        ls = subprocess.run(["git", "ls-tree", "-r", "HEAD"], cwd=str(root), capture_output=True, text=True, timeout=15)
        return {
            "ok": head.returncode == 0 and status.returncode == 0,
            "commit": head.stdout.strip() if head.returncode == 0 else None,
            "tree_hash": tree.stdout.strip() if tree.returncode == 0 else None,
            "carrier_status": status.stdout if status.returncode == 0 else "",
            "clean": status.returncode == 0 and status.stdout.strip() == "",
            "tree_listing": ls.stdout if ls.returncode == 0 else "",
            "error": (head.stderr or status.stderr).strip() if head.returncode != 0 else None,
        }
    except Exception as exc:
        return {"ok": False, "commit": None, "clean": False, "error": f"{type(exc).__name__}: {exc}"}


def spec_tree_digest(root: Path = ROOT, git=None):
    info = git or git_info(root)
    if info.get("ok") and info.get("tree_listing"):
        payload = {"head_tree": info.get("tree_hash"), "listing": info.get("tree_listing")}
    else:
        # fallback digest of relative path + content for non-git bundles
        entries = []
        for p in sorted(root.rglob("*")):
            if p.is_file() and ".git" not in p.parts and "evidence" not in p.parts and "evaluation" not in p.parts:
                entries.append((str(p.relative_to(root)).replace("\\", "/"), sha256_file(p)))
        payload = {"files": entries}
    return digest_obj(payload)


def input_files(root: Path = ROOT):
    patterns = [
        "spec-source/*.md",
        "spec-source/protocol-core/*.md", "spec-source/foundation/*.md", "spec-source/app-components/*.md",
        "spec-source/features/*.md", "spec-source/transports/*.md",
        "*.md",
        "protocol/*.qnt", "properties/*.qnt", "spec/*.yaml",
        "lean/*.lean",
        "security/**/*.spthy", "security/**/*.md",
        "scripts/*.py", "oracle/spec-ref/*.py", "oracle/variants/*.py",
        "conformance/*.py", "conformance/*.json",
        "conformance/generators/*.py",
        "conformance/adapters/*.py", "conformance/adapters/*.yaml",
        "conformance/adapters/*.json",
        "conformance/adapters/rule-port-rust/src/*.rs", "conformance/adapters/rule-port-rust/README.md",
        "conformance/corpus/**/*.json", "conformance/corpus/**/*.yaml",
        "tla/cfg/**/*.yaml", "tla/cfg/**/*.json", "tla/cfg/**/*.cfg",
        "tla/generated/*.tla",
        "tla/properties/*.tla",
        "tla/support/*.tla",
        "scripts/_offline_guard/*.py", "scripts/_offline_guard/*.js",
        "toolchain-descriptor.json", "toolchain-offline-manifest.json",
        "toolchain-sbom.json",
    ]
    files = set()
    for pat in patterns:
        for p in root.glob(pat):
            if p.is_file():
                files.add(p)
    out = {}
    for p in sorted(files):
        rel = str(p.relative_to(root)).replace("\\", "/")
        out[rel] = sha256_file(p)
    return out


SPEC_SOURCE_REQUIRED = [
    "README.md", "principles.md", "layout.md", "security-considerations.md", "changes.md",
    "protocol-core/README.md", "protocol-core/convergence.md", "foundation/identity.md",
    "app-components/README.md", "transports/README.md", "features/README.md",
]


def check_spec_source(root: Path = ROOT):
    root = Path(root)
    src = root / "spec-source"
    errors = []
    if not src.is_dir():
        errors.append("spec-source submodule missing; run: git submodule update --init --recursive")
        return {"ok": False, "errors": errors, "path": "spec-source"}
    missing = [rel for rel in SPEC_SOURCE_REQUIRED if not (src / rel).is_file()]
    if missing:
        errors.append("spec-source submodule incomplete; missing: " + ", ".join(missing[:8]))
    try:
        import spec_registry
        url = spec_registry.submodule_spec_url(root)
        if url != spec_registry.UPSTREAM_SPEC_URL:
            errors.append(
                f"spec-source .gitmodules URL must be upstream {spec_registry.UPSTREAM_SPEC_URL}; got {url!r}"
            )
        commit = spec_registry.pinned_spec_source_commit(root)
        cp = subprocess.run(["git", "-C", str(src), "rev-parse", "HEAD"], capture_output=True, text=True, timeout=15)
        if cp.returncode != 0:
            errors.append("spec-source submodule is not a checked-out git repository: " + cp.stderr.strip())
        elif cp.stdout.strip() != commit:
            errors.append(
                f"spec-source checkout {cp.stdout.strip()} does not match pinned gitlink commit {commit}"
            )
        readme = root / "README.md"
        if not readme.is_file() or commit not in readme.read_text(encoding="utf-8"):
            errors.append(f"README.md must document pinned spec-source commit {commit}")
        obpath = root / "spec" / "obligations.yaml"
        recorded = None
        if obpath.is_file():
            in_block = False
            for line in obpath.read_text(encoding="utf-8").splitlines():
                if line.startswith("spec_source:"):
                    in_block = True
                    continue
                if in_block:
                    if not line.startswith("  "):
                        break
                    m = re.match(r"\s+pinned_commit:\s*['\"]?([0-9a-f]{40})['\"]?\s*$", line)
                    if m:
                        recorded = m.group(1)
                        break
        if recorded != commit:
            errors.append(
                f"spec/obligations.yaml pinned_commit {recorded!r} does not match submodule gitlink {commit}; "
                "stage the updated submodule pin and run python3 scripts/generate_spec_artifacts.py"
            )
    except Exception as exc:
        errors.append(f"spec-source pin verification failed: {type(exc).__name__}: {exc}")
    return {"ok": not errors, "errors": errors, "path": "spec-source"}


def install_offline_guard():
    """Prevent accidental in-process network access during verify modes."""
    import socket
    class OfflineError(OSError):
        pass
    def blocked(*args, **kwargs):
        raise OfflineError("network access is disabled in offline verification mode")
    try:
        socket.socket.connect = blocked  # type: ignore[assignment]
        socket.socket.connect_ex = blocked  # type: ignore[assignment]
        socket.create_connection = blocked  # type: ignore[assignment]
        socket.getaddrinfo = blocked  # type: ignore[assignment]
        socket.gethostbyname = blocked  # type: ignore[assignment]
    except Exception:
        pass


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--write-manifest", action="store_true")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    if args.write_manifest:
        res = write_manifest()
        print(json.dumps(res, indent=2 if args.json else None, sort_keys=True))
        return 0
    res = check_toolchain()
    ss = check_spec_source()
    combined = dict(res)
    combined["spec_source"] = ss
    combined["ok"] = bool(res.get("ok")) and ss["ok"]
    combined["errors"] = list(res.get("errors") or []) + list(ss.get("errors") or [])
    if args.json:
        print(json.dumps(combined, indent=2, sort_keys=True))
    else:
        print(json.dumps({"ok": combined["ok"], "toolchain_digest": combined["toolchain_digest"],
                          "errors": combined["errors"], "spec_source": ss,
                          "tools": [{k: t[k] for k in ("name", "status", "required")} for t in combined["tools"]]}, indent=2))
    return 0 if combined["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
