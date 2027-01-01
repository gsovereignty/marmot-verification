# Independent review packet — foundation/conformance.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 8; out-of-scope: 6, verified: 2.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `foundation/conformance.md#canonical-snapshot@L39-L40/1` | MAY | A test MAY compare those as separate availability, resource, or implementation assertions. (`foundation/conformance.md` L39-L40) | out-of-scope (Conformance-test contract detail.) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L48-L50/1` | MAY | The restarted client MAY expose a longer `PendingPublish`, `Merging`, `Recovering`, or `Blocked` interval, but after required work completes its snapshot MUST equal the reference snapshot. (`foundation/conformance.md` L48-L50) | out-of-scope (Conformance-test contract allows longer interim lifecycle interval.) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L48-L50/1.2` | MUST | The restarted client MAY expose a longer `PendingPublish`, `Merging`, `Recovering`, or `Blocked` interval, but after required work completes its snapshot MUST equal the reference snapshot. (`foundation/conformance.md` L48-L50) | verified | P-FND-RESTART-EQUIV-01 |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L50-L50/2` | MUST | Conformance tests for this contract MUST cover at least these boundaries: (`foundation/conformance.md` L50-L50) | out-of-scope (Requirement on conformance test suites to cover boundaries.) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L85-L87/4` | DECLARATIVE | Recovery preserves the outbound gate, never mints a second divergent `G_new`, preserves rejected `KeyPackage` / `resumption_psk_secret` state across restarts, and reconstructs the required effective notification or tombstone without a duplicate effect. (`foundation/conformance.md` L85-L87) | verified | P-FND-RESTART-PRESERVE-01 |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L89-L90/3` | MUST NOT | They MUST NOT require a database schema, transaction API, snapshot encoding, process scheduler, or one snapshot per epoch. (`foundation/conformance.md` L89-L90) | out-of-scope (Requirement on conformance tests not to assume storage/scheduler internals.) |  |  |
| `foundation/conformance.md#exporter-commitment@L111-L112/1` | MUST NOT | The raw exporter secret MUST NOT appear in logs, reports, or test artifacts. (`foundation/conformance.md` L111-L112) | out-of-scope (Operational diagnostics/report hygiene for exporter secret.) |  |  |
| `foundation/conformance.md#exporter-commitment@L112-L113/2` | MUST NOT | The commitment is limited to synthetic conformance tests and local forensic comparison; production telemetry MUST NOT export it. (`foundation/conformance.md` L112-L113) | out-of-scope (Operational telemetry prohibition for exporter commitment.) |  |  |

## Properties and cited sentences side by side

### P-FND-RESTART-EQUIV-01 — Restarted client may expose a longer transitional interval but converges to the reference snapshot after required work

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/foundation_rules.qnt`; property module: `properties/foundation_rules_properties.qnt`; predicate: `P_FND_RESTART_EQUIV_01`.
- Formal statement: A restarted client may expose a longer PendingPublish, Merging, Recovering, or Blocked interval, but after required work completes its canonical snapshot must equal the uninterrupted reference snapshot (foundation/conformance.md L48-50).
- Expected falsification / finding: After required work completes, the restarted client snapshot differs from the reference snapshot.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic restart templates; actual crash timing, storage and scheduling are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/conformance.md#crash-and-restart-scenarios@L48-L50/1.2` (foundation/conformance.md L48-L50, disposition `verified`, status `normative`): "The restarted client MAY expose a longer `PendingPublish`, `Merging`, `Recovering`, or `Blocked` interval, but after required work completes its snapshot MUST equal the reference snapshot."

### P-FND-RESTART-PRESERVE-01 — Recovery preserves outbound gate, single G_new, rejected KeyPackage and resumption secret and reconstructs effects without duplication

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/foundation_rules.qnt`; property module: `properties/foundation_rules_properties.qnt`; predicate: `P_FND_RESTART_PRESERVE_01`.
- Formal statement: Recovery preserves the outbound gate, never mints a second divergent G_new, preserves rejected KeyPackage and resumption_psk_secret state across restarts, and reconstructs the required effective notification or tombstone without a duplicate effect (foundation/conformance.md L85-87).
- Expected falsification / finding: Recovery loses the outbound gate, mints a second divergent G_new, drops rejected KeyPackage/resumption secret state, or fails to reconstruct the required effect without duplication.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic recovery templates; keys, secrets, storage and actual Welcome/validation machinery are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/conformance.md#crash-and-restart-scenarios@L85-L87/4` (foundation/conformance.md L85-L87, disposition `verified`, status `normative`): "Recovery preserves the outbound gate, never mints a second divergent `G_new`, preserves rejected `KeyPackage` / `resumption_psk_secret` state across restarts, and reconstructs the required effective notification or tombstone without a duplicate effect."

## Models

- `protocol/foundation_rules.qnt` — properties: P-FND-RESTART-EQUIV-01, P-FND-RESTART-PRESERVE-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
