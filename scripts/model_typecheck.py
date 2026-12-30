#!/usr/bin/env python3
"""Compile/typecheck every Quint protocol model and property module with the
hermetic Quint tool. Missing tool or timeout is unsupported/inconclusive, never pass."""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hermetic  # noqa: E402


def run(root: Path = ROOT, timeout_ms: int = 60000):
    modules = sorted(
        [str(p.relative_to(root)) for p in (root / "protocol").glob("*.qnt")]
        + [str(p.relative_to(root)) for p in (root / "properties").glob("*_properties.qnt")]
    )
    records = []
    errors = []
    for rel in modules:
        r = hermetic.run_tool_command("quint", ["typecheck", rel], cwd=root, env=None, timeout_ms=timeout_ms, root=root)
        out = (r.get("stdout") or "") + "\n" + (r.get("stderr") or "")
        rec = {"module": rel, "exit_code": r.get("exit_code"), "timed_out": r.get("timed_out", False), "outcome": "failed"}
        if not r.get("ran"):
            rec["outcome"] = "unsupported"
            rec["detail"] = hermetic.normalize_text(r.get("error") or "tool not run", root)[:200]
            errors.append(f"{rel}: {rec['detail']}")
        elif r.get("timed_out"):
            rec["outcome"] = "inconclusive"
            rec["detail"] = "timeout"
            errors.append(f"{rel}: timeout")
        elif r.get("exit_code") != 0:
            rec["outcome"] = "failed"
            lines = [ln for ln in hermetic.normalize_lines(out, root).splitlines() if ln.strip()]
            rec["detail"] = " | ".join(lines[:3])[:400]
            errors.append(f"{rel}: typecheck exit {r.get('exit_code')}")
        else:
            # Quint typecheck is silent on success; require absence of explicit error markers.
            bad = [ln for ln in out.splitlines() if ("error" in ln.lower() and "0 error" not in ln.lower())]
            if bad:
                rec["outcome"] = "failed"
                rec["detail"] = hermetic.normalize_text(bad[0], root)[:300]
                errors.append(f"{rel}: error marker in output")
            else:
                rec["outcome"] = "passed"
        records.append(rec)
    if not records:
        errors.append("no Quint modules found")
    if any(r["outcome"] == "failed" for r in records):
        overall = "failed"
    elif any(r["outcome"] in ("inconclusive", "unsupported") for r in records):
        overall = "inconclusive" if any(r["outcome"] == "inconclusive" for r in records) else "unsupported"
    elif errors:
        overall = "failed"
    else:
        overall = "passed"
    return {
        "schema_version": 2,
        "check": "model-typecheck",
        "outcome": overall,
        "ok": overall == "passed",
        "module_count": len(records),
        "modules": records,
        "errors": errors,
    }


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--timeout", type=int, default=60000)
    args = ap.parse_args(argv)
    res = run(Path(args.root), timeout_ms=args.timeout)
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        print(json.dumps({k: res[k] for k in ("ok", "outcome", "module_count", "errors")}, sort_keys=True))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
