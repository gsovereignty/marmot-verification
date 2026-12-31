# ADR-009 — Retire spec/obligations-review.yaml

- Status: accepted (agent execution; maintainer review pending)
- Date: 2026-12-31 (UTC)
- Phase: 1, step 2

## Context

Phase 1 step 2 said to keep `spec/obligations-review.yaml` as the phrase-rule
mapping only until every obligation has an explicit triage record, then retire
it. After ADR-007 and the triage file, every normative obligation has an
explicit record in `spec/obligations-triage.yaml` bound to its
`sentence_sha256`.

## Decision

- `scripts/spec_registry.py` no longer reads `spec/obligations-review.yaml`:
  no regex rule matching, no candidate property mapping from the old file, and
  no rule match-count validation. Property ids come only from verified triage
  records.
- The prior default-uncovered settings (reason, blocker, expiry) moved to
  `uncovered_default` in `spec/obligations-triage.yaml`.
- `spec/obligations-review.yaml` is retained under rule 12 (do not delete
  retained inputs) with a RETIRED banner at its head and
  `status: retired` documented in the banner; it is still loaded by
  `property_checks.load_docs` only because that loader requires the file to
  exist, and its content is otherwise unused by the validator.
- `scripts/affected_claims.py` still lists the file among hash-tracked spec
  inputs so its retained bytes remain covered by claim digests.

## Alternatives rejected

- Deleting the file: rejected by the rule against deleting retained data.
- Keeping it as a second mapping source: rejected because two sources of
  property ownership would diverge; triage records are now the single source.

## Consequences

- Draft-document obligations no longer carry heuristic
  `candidate_property_ids` from phrase rules (now `[]`); draft obligations
  are excluded from assurance anyway and will be handled in Phase 8.
- Future mapping changes are edits to `spec/obligations-triage.yaml` plus
  `generate_spec_artifacts.py`, with registry drift enforced by
  `property_checks.py`.
