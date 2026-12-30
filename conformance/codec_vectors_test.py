#!/usr/bin/env python3
"""Read-only check of the published suite-slot derivation vector.

Legacy implementation-tested byte-vector check; performs no evidence writes.
"""
from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def main():
    vec_path = HERE / "corpora" / "slot_derivation_vector.json"
    vec = json.loads(vec_path.read_text(encoding="utf-8"))
    prefix = vec["inputs"]["prefix_ascii"].encode("ascii")
    d_primary = bytes.fromhex(vec["inputs"]["d_primary_hex"])
    cs = vec["inputs"]["ciphersuite"]
    preimage = prefix + d_primary + cs.to_bytes(2, "big")
    out = hashlib.sha256(preimage).hexdigest()
    errors = []
    if len(prefix) != 20:
        errors.append(f"prefix length {len(prefix)} != 20")
    if len(preimage) != vec["preimage_length"]:
        errors.append(f"preimage length {len(preimage)} != {vec['preimage_length']}")
    if out != vec["expected_output_hex"]:
        errors.append(f"output {out} != published {vec['expected_output_hex']}")
    bad = hashlib.sha256(prefix + d_primary + (0x0021).to_bytes(2, "big")).hexdigest()
    if bad == vec["expected_output_hex"]:
        errors.append("negative control did not change output")
    print(json.dumps({"ok": not errors, "result": "passed" if not errors else "failed", "errors": errors}, sort_keys=True))
    return 0 if not errors else 1


if __name__ == "__main__":
    raise SystemExit(main())
