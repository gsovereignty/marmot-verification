# ADR-003 — Toolchain upgrade, rollback and frozen-TLA+ fallback

- Status: accepted
- Date: 2026-12-30 (UTC)

## Decision

1. Update `toolchain.lock` only by a dedicated PR that runs the full affected/full campaign; record license/provenance update and rollback commit.
2. Roll back by restoring the previous lock commit and re-running `scripts/check_toolchain.py`; artifacts remain pinned by SHA-256.
3. Fallback: `tla/generated/` and thin `tla/properties/` modules are committed and checked directly by pinned TLC. Quint/Apalache/Quint Connect downtime cannot silently block verification; CI runs a fallback check that does not invoke Quint.
4. Upgrade cadence is quarterly plus security-driven; the dry-run and fallback evidence are in `reports/M6-completion.md` and `evidence/milestones/M6/`.
