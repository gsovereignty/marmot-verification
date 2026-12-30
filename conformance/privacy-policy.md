# Trace privacy and data hygiene policy (P4.4)

## Defaults

- Committed/shared corpora contain only synthetic model-generated traces with deterministic seeds. The committed `scenarios.json` corpus has no live data, no keys, no signatures, no payload plaintext and no real identities.
- Live traces are opt-in only and disabled in v1 (`redaction_flags.live_ingestion=false`). Enabling ingestion requires an accepted security-review ADR signed by the security reviewer and a maintainer (ADR-002).
- Any live trace, if later approved, is reduced to action names and specification-variable updates with payload plaintext, keys, signatures and real identities stripped and stable per-run pseudonyms used.
- Raw PR artifacts are retained at most 90 days. Promoted anonymized regression traces may be retained long-term only after security review.

## Redaction and validation rules

1. Required redaction flags: `synthetic_only=true`, `payload_plaintext_redacted=true`, `keys_and_signatures_redacted=true`, `identities_pseudonymized=true`, `live_ingestion=false`.
2. Forbidden content includes private key markers, secret tokens, message plaintext, real user identifiers and unbounded raw values. The neutral contract suite scans every accepted trace for forbidden keys/markers and rejects violations.
3. Events carry specification-variable updates rather than full state values by default. Adapters must report unobserved/unsupported facts explicitly.
4. Failure artifacts carry `redaction_flag: true` and no secrets/plaintext/real identities; they include claim id, model revision/hash, config/bounds/seed, tool versions, failing event index, expected-vs-observed difference, minimal reproducer commands, adapter/implementation commit and artifact hash.

## RFC alignment and limits

Design follows RFC 6973 data minimization and RFC 9420 metadata-leakage cautions. This policy is data hygiene only: it does not verify anonymity, traffic-analysis resistance or unlinkability (G7 non-claim). Security review sign-off for the schema/privacy gate is recorded in `decisions/ADR-002-conformance-privacy.md`; live ingestion remains off.
