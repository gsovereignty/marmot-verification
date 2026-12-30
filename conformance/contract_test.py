#!/usr/bin/env python3
"""Legacy entry-point alias for the schema-2 conformance suite.

Read-only: delegates to conformance/run_conformance_tests.py and performs
no evidence writes. Use verify_all.py --mode write-evidence for evidence.
"""
from __future__ import annotations

from run_conformance_tests import main


if __name__ == "__main__":
    raise SystemExit(main(["--json"]))
