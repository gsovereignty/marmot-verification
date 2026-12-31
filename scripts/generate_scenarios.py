#!/usr/bin/env python3
"""Generate deterministic conformance corpus from model-derived scenario templates."""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(ROOT / "conformance" / "generators"))
import scenarios  # noqa: E402


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--count", type=int, default=180)
    ap.add_argument("--out-dir", default=str(ROOT / "conformance" / "corpus" / "generated"))
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    corpus = scenarios.build_corpus(seed=args.seed, count=args.count)
    text = json.dumps(corpus, indent=2, sort_keys=True) + "\n"
    path = out_dir / "corpus.json"
    if args.check:
        current = path.read_text(encoding="utf-8") if path.exists() else None
        ok = current == text
        res = {"ok": ok, "path": str(path.relative_to(ROOT)) if path.is_relative_to(ROOT) else str(path),
               "count": corpus["count"], "corpus_digest": corpus["corpus_digest"]}
        print(json.dumps(res, sort_keys=True))
        return 0 if ok else 1
    path.write_text(text, encoding="utf-8")
    res = {"ok": True, "path": str(path.relative_to(ROOT)) if path.is_relative_to(ROOT) else str(path),
           "count": corpus["count"], "corpus_digest": corpus["corpus_digest"],
           "generator_version": scenarios.GENERATOR_VERSION}
    print(json.dumps(res, indent=2 if args.json else None, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
