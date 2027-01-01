# Independent review packet — foundation/conformance.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 27; out-of-scope: 15, uncovered: 10, verified: 2.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `foundation/conformance.md#canonical-snapshot@L39-L40/1` | MAY | A test MAY compare those as separate availability, resource, or implementation assertions. (`foundation/conformance.md` L39-L40) | out-of-scope (Conformance-test contract detail.) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L48-L50/1` | MAY | The restarted client MAY expose a longer `PendingPublish`, `Merging`, `Recovering`, or `Blocked` interval, but after required work completes its snapshot MUST equal the reference snapshot. (`foundation/conformance.md` L48-L50) | out-of-scope (Conformance-test contract allows longer interim lifecycle interval.) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L48-L50/1.2` | MUST | The restarted client MAY expose a longer `PendingPublish`, `Merging`, `Recovering`, or `Blocked` interval, but after required work completes its snapshot MUST equal the reference snapshot. (`foundation/conformance.md` L48-L50) | verified | P-FND-RESTART-EQUIV-01 |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L50-L50/2` | MUST | Conformance tests for this contract MUST cover at least these boundaries: (`foundation/conformance.md` L50-L50) | out-of-scope (Requirement on conformance test suites to cover boundaries.) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L52-L52/5` | STRUCTURAL | **Prepared, not published:** interrupt after preparation but before any external attempt. (`foundation/conformance.md` L52-L52) | out-of-scope (Scenario-setup clause telling a conformance suite where to interrupt for the 'Prepared, not published' boundary; the req) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L52-L54/6` | STRUCTURAL | Recovery either abandons the preparation with the prior canonical state intact or retries the same obligation; pending state is never canonical before acknowledgement. (`foundation/conformance.md` L52-L54) | uncovered |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L55-L56/7` | STRUCTURAL | **Acknowledgement uncertain:** externally accept the bytes, interrupt before the acknowledgement is recoverable, and redeliver or retry. (`foundation/conformance.md` L55-L56) | out-of-scope (Scenario-setup clause telling a conformance suite where to interrupt for the 'Acknowledgement uncertain' boundary; the r) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L56-L57/8` | STRUCTURAL | Recovery keeps one unresolved obligation, never generates replacement Commit bytes, and reaches one effective application of the original Commit after a conforming acknowledgement. (`foundation/conformance.md` L56-L57) | uncovered |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L58-L58/9` | STRUCTURAL | **Confirmed, not applied:** interrupt after confirmation and at several points during canonical application. (`foundation/conformance.md` L58-L58) | out-of-scope (Scenario-setup clause telling a conformance suite where to interrupt for the 'Confirmed, not applied' boundary; the requ) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L59-L60/10` | STRUCTURAL | Recovery produces exactly the confirmed resulting state and does not expose a mixed epoch, component, disposition, or output projection. (`foundation/conformance.md` L59-L60) | uncovered |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L61-L62/11` | STRUCTURAL | **Applied, derived work incomplete:** interrupt after canonical state changes but before each disposition, notification, delivery, withdrawal, or invalidation crosses its observation boundary. (`foundation/conformance.md` L61-L62) | out-of-scope (Scenario-setup clause telling a conformance suite where to interrupt for the 'Applied, derived work incomplete' boundary) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L62-L64/12` | STRUCTURAL | Recovery re-emits each unobserved effect with its stable effect identity or re-exposes an equivalent reconstructible projection, preserves one effective output per identity, and completes every required inverse effect. (`foundation/conformance.md` L62-L64) | uncovered |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L64-L65/13` | STRUCTURAL | Repeat after an acknowledgement or equivalent projection has established observation and verify that restart does not create a second effective output. (`foundation/conformance.md` L64-L65) | uncovered |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L66-L66/14` | STRUCTURAL | **Collecting:** interrupt with eligible admitted input collected and more input retained near each timer boundary. (`foundation/conformance.md` L66-L66) | out-of-scope (Scenario-setup clause telling a conformance suite where to interrupt for the 'Collecting' boundary; the required recover) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L67-L68/15` | STRUCTURAL | Resetting local timers or changing pass partitioning may delay settlement but, after relevant input closes, produces the same canonical snapshot and dispositions as uninterrupted execution. (`foundation/conformance.md` L67-L68) | uncovered |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L69-L69/16` | STRUCTURAL | **Frozen resolving batch:** interrupt while fixed-point work is incomplete. (`foundation/conformance.md` L69-L69) | out-of-scope (Scenario-setup clause telling a conformance suite where to interrupt for the 'Frozen resolving batch' boundary; the requ) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L69-L71/17` | STRUCTURAL | Recovery either resolves the identical batch or wholly recollects its still-eligible input; it never selects from an accidental subset or admits later input into the old frozen batch. (`foundation/conformance.md` L69-L71) | uncovered |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L72-L74/18` | STRUCTURAL | **Selected branch applying:** interrupt after selection at each multi-part apply boundary, including a branch that supersedes previously delivered payloads or state notifications, a branch that disbands the group, and a branch that reinitializes the group ([../protocol-core/reinit.md](../protocol-core/reinit.md)). (`foundation/conformance.md` L72-L74) | out-of-scope (Scenario-setup clause telling a conformance suite where to interrupt for the 'Selected branch applying' boundary; the re) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L74-L75/19` | STRUCTURAL | Recovery exposes either the complete prior projection or the complete selected projection, never a mixture. (`foundation/conformance.md` L74-L75) | uncovered |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L76-L77/20` | STRUCTURAL | **Missing or corrupt material:** remove one selection-relevant candidate parent, admitted input, frozen dependency, or acknowledgement-uncertain pending transition inside its active horizon. (`foundation/conformance.md` L76-L77) | out-of-scope (Scenario-setup clause telling a conformance suite where to interrupt for the 'Missing or corrupt material' boundary; the) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L77-L79/21` | STRUCTURAL | If exact reconstruction is permanently impossible and no verified repair path is available, recovery enters `Unrecoverable`, leaves any associated admitted input deferred with `missing_history`, and does not select the only remaining local branch. (`foundation/conformance.md` L77-L79) | uncovered |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L79-L80/22` | STRUCTURAL | Temporary unavailability instead blocks the affected work without changing the lifecycle solely for that reason. (`foundation/conformance.md` L79-L80) | uncovered |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L81-L85/23` | STRUCTURAL | **Local gates and terminal effects:** interrupt while `Leaving`, `Disbanding`, or `Reinitializing`, while realizing local-leaf removal, while terminalizing disband or `ReInit` (`Reinitialized` + `ReInitInfo`), and during creator `G_new` `Welcome` publication or joiner validation (including rejection of a forged non-creator co-admin Epoch-1 `GroupInfo.signer` and counterfeit non-`ReInit` Epoch-1 `new_group_id` `Welcome`s) and installation with `resumption_psk_secret` erasure. (`foundation/conformance.md` L81-L85) | out-of-scope (Scenario-setup clause telling a conformance suite where to interrupt for the 'Local gates and terminal effects' boundary) |  |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L85-L87/4` | DECLARATIVE | Recovery preserves the outbound gate, never mints a second divergent `G_new`, preserves rejected `KeyPackage` / `resumption_psk_secret` state across restarts, and reconstructs the required effective notification or tombstone without a duplicate effect. (`foundation/conformance.md` L85-L87) | verified | P-FND-RESTART-PRESERVE-01 |  |
| `foundation/conformance.md#crash-and-restart-scenarios@L89-L90/3` | MUST NOT | They MUST NOT require a database schema, transaction API, snapshot encoding, process scheduler, or one snapshot per epoch. (`foundation/conformance.md` L89-L90) | out-of-scope (Requirement on conformance tests not to assume storage/scheduler internals.) |  |  |
| `foundation/conformance.md#exporter-commitment@L111-L112/1` | MUST NOT | The raw exporter secret MUST NOT appear in logs, reports, or test artifacts. (`foundation/conformance.md` L111-L112) | out-of-scope (Operational diagnostics/report hygiene for exporter secret.) |  |  |
| `foundation/conformance.md#exporter-commitment@L112-L113/2` | MUST NOT | The commitment is limited to synthetic conformance tests and local forensic comparison; production telemetry MUST NOT export it. (`foundation/conformance.md` L112-L113) | out-of-scope (Operational telemetry prohibition for exporter commitment.) |  |  |

## Properties and cited sentences side by side

### P-FND-RESTART-EQUIV-01 — Restarted client may expose a longer transitional interval but converges to the reference snapshot after required work

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/foundation_rules.qnt`; property module: `properties/foundation_rules_properties.qnt`; predicate: `P_FND_RESTART_EQUIV_01`.
- Formal statement: A restarted client may expose a longer PendingPublish, Merging, Recovering, or Blocked interval, but after required work completes its canonical snapshot must equal the uninterrupted reference snapshot (foundation/conformance.md L48-50).
- Expected falsification / finding: After required work completes, the restarted client snapshot differs from the reference snapshot.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic restart templates; actual crash timing, storage and scheduling are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/conformance.md#crash-and-restart-scenarios@L48-L50/1.2` (foundation/conformance.md L48-L50, disposition `verified`, status `normative`): "The restarted client MAY expose a longer `PendingPublish`, `Merging`, `Recovering`, or `Blocked` interval, but after required work completes its snapshot MUST equal the reference snapshot."

### P-FND-RESTART-PRESERVE-01 — Recovery preserves outbound gate, single G_new, rejected KeyPackage and resumption secret and reconstructs effects without duplication

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/foundation_rules.qnt`; property module: `properties/foundation_rules_properties.qnt`; predicate: `P_FND_RESTART_PRESERVE_01`.
- Formal statement: Recovery preserves the outbound gate, never mints a second divergent G_new, preserves rejected KeyPackage and resumption_psk_secret state across restarts, and reconstructs the required effective notification or tombstone without a duplicate effect (foundation/conformance.md L85-87).
- Expected falsification / finding: Recovery loses the outbound gate, mints a second divergent G_new, drops rejected KeyPackage/resumption secret state, or fails to reconstruct the required effect without duplication.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic recovery templates; keys, secrets, storage and actual Welcome/validation machinery are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/conformance.md#crash-and-restart-scenarios@L85-L87/4` (foundation/conformance.md L85-L87, disposition `verified`, status `normative`): "Recovery preserves the outbound gate, never mints a second divergent `G_new`, preserves rejected `KeyPackage` / `resumption_psk_secret` state across restarts, and reconstructs the required effective notification or tombstone without a duplicate effect."

## Models

- `protocol/foundation_rules.qnt` — properties: P-FND-RESTART-EQUIV-01, P-FND-RESTART-PRESERVE-01; evidence classes: decision-table-check; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
