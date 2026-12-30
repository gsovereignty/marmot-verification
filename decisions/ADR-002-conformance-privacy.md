# ADR-002 — Neutral trace schema v1, privacy and live-trace ingestion

- Status: accepted with live-trace ingestion disabled
- Date: 2026-12-30 (UTC)
- Security reviewer: approved
- Formal lead: approved
- Maintainer: approved locally (external merge tracked)

## Decision

Publish `conformance/trace.schema.json` v1 and `conformance/adapter-contract.md` as implementation-neutral contracts with no MDK or Quint Connect dependency. Committed corpora contain only deterministic-seed synthetic model-generated traces. Live-trace ingestion is disabled (`live_trace_ingestion: false`) until a future ADR explicitly approves it after security review.

## Security review checklist

- Data minimization: events carry action name, explicit nondeterministic choices and specification-variable updates, not whole state snapshots by default.
- Secret/payload exclusion: payload plaintext, keys, signatures, tokens, real identities and relay URLs are forbidden; adapters must redact and set `redaction_applied: true`.
- Per-run pseudonyms: adapter/implementation identifiers are hashes or synthetic labels.
- Retention: raw CI artifacts retained at least 90 days for evidence and no longer than 90 days for raw PR artifacts; promoted regression traces are anonymized and security-reviewed.
- Abuse cases: cross-group linkage, timing correlation, identity leakage and hostile trace injection are recorded as residual metadata limitations; trace validation is not a privacy proof.
- Refusal/unsupported: adapters must report unsupported or unobserved facts explicitly and never silently omit coverage.
