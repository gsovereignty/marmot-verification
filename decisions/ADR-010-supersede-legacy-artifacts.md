# ADR-010 — Supersede legacy protocol/mutants and claims artifacts

- Status: accepted (agent execution; maintainer review pending)
- Date: 2026-12-31 (UTC)
- Phase: 2, step 5

## Context

Phase 2 asked to mark `protocol/mutants/*.qnt` and `claims/` as superseded
with a banner and a decision record, and to ensure no script on the
`verify_all.py` path reads them. These directories target the old S3 model
text and old claim schema; the active model mutants live in
`spec/mutant-targets.yaml` (with `protocol/` and `properties/` replacements
applied by `scripts/mutation_gate.py`), and the active claim register is
`spec/claims.yaml`.

## Decision

- Every `protocol/mutants/*.qnt` file carries a leading `// SUPERSEDED`
  banner naming this ADR. Every YAML file under `claims/` carries a leading
  `# SUPERSEDED` comment; `claims/claim.schema.json` carries a `$comment`
  banner; `claims/README.md` states the directory is retained legacy data.
- All files are retained in place (rule 12, no deletion of retained inputs).
- `scripts/hermetic.py` `input_files()` no longer hashes `claims/*.yaml` or
  `claims/*.json`: the legacy claims directory is not an input to any check on
  the `verify_all.py` path. It now hashes `scripts/_offline_guard/*.py` and
  `scripts/_offline_guard/*.js` so the offline guard implementation is covered
  by the evidence input digest.
- The legacy scripts that still read `claims/` (`scripts/coverage_report.py`
  for its historical count, `scripts/build_bundles.py`,
  `scripts/affected_claims.py`, `scripts/validate_claims.py`) are not invoked
  by `verify_all.py`; they keep their historical inputs and are not evidence.
- No script on the `verify_all.py` path reads `protocol/mutants/` or `claims/`
  (verified by grep across the aggregate-check scripts and their imports).

## Alternatives rejected

- Deleting the directories: rejected by rule 12.
- Rewriting the legacy mutants/claims to the new schema: rejected because they
  are not used as evidence and rewriting would create a second, untracked
  source of mutants/claims.

## Consequences

- Evidence input digests no longer include the legacy claims bytes and do
  include the offline guard sources; bundles must be regenerated after this
  change.
- The legacy files remain inspectable with an explicit banner pointing to the
  authoritative registries.
