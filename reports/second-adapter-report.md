# Second independent adapter report — TypeScript fallback (ADR-005) — SUPERSEDED / HISTORICAL RECORD

> **SUPERSEDED / HISTORICAL — NOT CURRENT EVIDENCE.** This is a legacy v1 milestone
> record kept for history only. Evidence classes and statuses printed below
> (`model-checked-bounded`, `proved-under-assumptions`, `implementation-tested`,
> "active", "pass") describe the retired v1 claim register: the legacy claims are
> `status: deprecated` (0 active) in `claims/claims/*.yaml`, the cited `evidence/`
> directory is gitignored and absent from clean checkouts, TLC/Apalache/Lean/Tamarin
> runs are not part of `scripts/verify_all.py`, and no implementation adapter is
> exercised by this repository (the conformance suite is a reference-oracle
> self-test). Nothing in this file is current assurance or implementation
> conformance evidence. Current status: `spec/claims.yaml`,
> `reports/coverage-report.md` and `audit-remediation.md`.

Date: 2026-12-30 (UTC). Evidence class: `implementation-tested` only (C-CONF-02); never a proof of Android/Kotlin, MDK or the protocol.

## Delivery context

The plan's T4.3 planned an Android/Kotlin adapter. It was **not delivered** in this local execution window. P4.2/D3 allow the TypeScript fallback under the same independence rule via ADR; ADR-005 (`decisions/ADR-005-typescript-fallback-adapter.md`) records the decision. The Kotlin adapter remains planned future work and must pass the same suite plus a separate report before replacing this fallback.

## Implementation and independence

- Path: `whitenoise-android/formal/adapter-ts/adapter.ts` (189 lines), runs directly via Node v26.5.0 type stripping using only Node built-ins (`node:crypto`, `node:process`).
- Lives outside `mdk/` in a separate codebase and is a separate implementation; imports no MDK or Quint Connect modules/types. Present as a local working-tree addition in the sibling `whitenoise-android` repository at baseline commit `3aec51d5395a97686a73c33c3de6f5f28cac64b7`; not committed/pushed upstream. Trace headers record `implementation_commit: 3aec51d` and `model_spec_revision: marmot-spec-2f213a4`.

## Coverage and results

- Passed all 5 positive synthetic scenarios (`publication_ack_apply`, `publication_restart`, `lifecycle_confirm_apply`, `convergence_select`, `retained_prune`) with state digests matching the MDK adapter.
- Detected all **9** deliberate negative-control defects: premature-apply, duplicate-output, replacement-commit, mixed-projection, secret-leak, unsupported-omitted, lost-uncertain, wrong-selector, stale-window.
- Traces and failure artifacts are under `evidence/C-CONF-02/run-2026-12-30/traces/whitenoise-ts-fallback-adapter_*.json` and `negative_controls/`; failure artifacts validate against schema v1.
- Same privacy/redaction rules as MDK adapter: synthetic-only, redaction flags true, live ingestion false, explicit unsupported/unobserved observations.

## Scope, limits and gaps

- Validates only neutral contract behavior for five synthetic scenarios; does not validate Kotlin/Android internals, state-graph exports, `ConversationWindow`/account-session flows, real MLS/storage behavior, or metadata privacy.
- Android TLA+ models (`AccountSession`, `NewestEdgeWalk`) and replay assets remain retained-implementation-scope in `import-matrix.md`; they were not re-run locally. Android/Kotlin property/fuzz/differential tests for covered flows were not executed locally.
- Upstream commit/CI integration of `adapter-ts/` in `whitenoise-android` is pending external repository action.
- Conformance evidence does not upgrade any SC status and is never proof.