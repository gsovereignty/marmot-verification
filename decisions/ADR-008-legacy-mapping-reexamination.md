# ADR-008 — Re-examination of the 41 legacy obligation mappings

- Status: accepted (agent checked; human sign-off pending, `reviewed: false`)
- Date: 2026-12-31 (UTC)
- Phase: 1, step 5

## Context

Phase 1 step 5 requires re-examining each of the 41 existing obligation ->
property mappings: read the property statement against the upstream sentence
and confirm or remove it. An agent may set `reviewed: false,
agent_checked: true`, never `reviewed: true`.

## Method

Each obligation's `requirement` text, its source line range and the owning
property's `statement_formal` plus Quint predicate body were compared. Where
the property body did not assert the sentence (or asserted a different thing),
the property link was removed from the triage record. Where a second property
in the same model asserted the missing conjunct, it was added explicitly.
Removed mappings are not replaced by a weaker label: obligations remain
`verified` with empty `property_ids` (the validator emits
`VERIFIED_UNOWNED` warnings until Phase 3/4 supplies a suitable property), or
are reclassified `tested` for byte-level rules.

## Outcomes (41 obligation rows)

| Obligation | Property | Action and reason |
| --- | --- | --- |
| `app-components/README.md#negotiation@L121-L121/3` | P-COMP-ACT-01 | Confirmed (required support on every non-blank leaf; join refusal follows the leaf invariant). |
| `app-components/README.md#advertising-support@L147-L147/2` | P-COMP-ACT-01 | Confirmed (replacement advertises required ids). |
| `app-components/README.md#activation@L172-L173/1` | P-COMP-ACT-01 | Confirmed (activation requires every non-blank leaf). |
| `app-components/README.md#groupcontext-update-processing@L278-L278/3` | P-COMP-DET-01 | Confirmed (single operation per id, atomic validity, deterministic per-target outcome). |
| `app-components/README.md#which-rules-apply@L352-L353/6` | P-COMP-UNKNOWN-01 | Confirmed (unimplemented id never required). |
| `app-components/account-devices-v1.md#support-invariant@L109-L110/1` | P-COMP-ACT-01 | Confirmed (required 0x800d advertised by every leaf). |
| `app-components/admin-policy-v1.md#active-admins@L37-L38/1` | P-AUTHZ-COUPLE-01 | Confirmed (admin/member leaf coupling). |
| `app-components/admin-policy-v1.md#authorization@L84-L84/1` | P-AUTHZ-AUTH-01 | **Removed.** Property checks validated commits; it has no proposal-sender authorization for standalone admin-policy proposals. Obligation stays verified/unowned. |
| `app-components/admin-policy-v1.md#authorization@L86-L86/2` | P-AUTHZ-AUTH-01 | Confirmed (admin gating of admin-policy commits). |
| `app-components/admin-policy-v1.md#admin-gated-actions@L134-L134/4` | P-AUTHZ-AUTH-01 | Confirmed (SelfRemove shape: committer leaf differs from sender). |
| `app-components/group-lifecycle-v1.md#enablement-for-existing-groups@L52-L53/3` | P-AUTHZ-COUPLE-01 | Confirmed for required persistence (0x800c); **added P-COMP-DET-01** for dictionary-entry presence. |
| `app-components/group-lifecycle-v1.md#disband-update-and-commit-shape@L57-L59/1` | P-AUTHZ-AUTH-01 | Confirmed (disband inline shape, 0x800c requirement). |
| `foundation/application-messages.md#encoding@L56-L56/1` | P-PAY-STRUCT-01 | Confirmed (sig, unknown member, duplicate key, id mismatch rejected). |
| `foundation/canonical-encoding.md#canonical-decoding@L84-L85/1` | P-PAY-CANON-01 | **Removed; reclassified tested/encoding.** Property asserts acceptance of JSON spelling variants (application-messages L52-66), not canonical byte rejection; byte rule belongs in codec vectors. |
| `foundation/canonical-encoding.md#canonical-decoding@L85-L86/2` | P-PAY-CANON-01 | **Removed; reclassified tested/encoding.** Same mismatch: property does not assert no normalization/rejection of non-canonical bytes. |
| `protocol-core/convergence.md#guarantees-and-assumptions@L16-L18/1` | P-CONV-AGREE-01 | Confirmed (same frozen batch selects same branch). |
| `protocol-core/convergence.md#guarantees-and-assumptions@L24-L27/2` | P-CONV-LIVE-01 | **Removed.** Property is a bounded quiescence safety statement and explicitly checks no temporal liveness. Phase 4 must add/restore a liveness check. |
| `protocol-core/convergence.md#convergence-policy@L60-L60/6` | P-WIT-QUORUM-01 | Confirmed (quorum = one countable epoch with two distinct senders matches policy v1 values epochs=1, senders=2). |
| `protocol-core/convergence.md#convergence-policy@L61-L61/7` | P-CONV-WITNESS-01 | Confirmed (raw depth bounded by max_witness_override_depth). |
| `protocol-core/convergence.md#convergence-policy@L119-L120/14` | P-CONV-AGREE-01 | Confirmed (same frozen batch selects same branch independent of device speed). |
| `protocol-core/convergence.md#convergence-policy@L136-L137/18` | P-CONV-ORDER-01 | Confirmed (ranking key recomputed over commit paths, excluding arrival/cutoff metadata). |
| `protocol-core/convergence.md#convergence-policy@L139-L140/19` | P-CONV-PART-01 | Confirmed as registered falsified property (finding retained). |
| `protocol-core/convergence.md#fork-detection@L167-L168/1` | P-LIFE-RECOVER-01 | Confirmed (Recovering entered with a pass before branch selection). |
| `protocol-core/convergence.md#candidate-branches@L209-L210/2` | P-CONV-PARENT-01 | Confirmed (missing parent never yields terminal rejection). |
| `protocol-core/convergence.md#candidate-branches@L226-L226/3` | P-CONV-SOURCE-EPOCH-01, P-RET-RECLASS-01 | Confirmed (stale reclassification when source epoch leaves horizon). |
| `protocol-core/convergence.md#candidate-branches@L231-L231/4` | P-CONV-PARENT-01 | **Removed.** Property asserts deferral/stale on missing parent, not rejection of transport-provided parent metadata. Obligation stays verified/unowned. |
| `protocol-core/convergence.md#app-payload-witnesses@L288-L290/1` | P-CONV-CLOCK-01, P-WIT-WINDOW-01 | **Removed P-CONV-CLOCK-01; kept P-WIT-WINDOW-01**, which asserts the candidate-tip window for witnesses. |
| `protocol-core/convergence.md#app-payload-witnesses@L327-L328/3` | P-CONV-WITNESS-01 | Confirmed (witness override depth bound). |
| `protocol-core/convergence.md#branch-selection@L351-L352/2` | P-CONV-ORDER-01 | Confirmed (six-criterion ranking excludes transport arrival order/timestamps). |
| `protocol-core/inbound-processing.md#deferred-input@L82-L83/1` | P-INB-DEFER-01 | Confirmed (missing-parent input deferred, not terminally rejected). |
| `protocol-core/inbound-processing.md#deferred-input@L91-L92/2` | P-INB-DEFER-01 | Confirmed (deferred replay/expiry). |
| `protocol-core/inbound-processing.md#stale-input@L96-L96/1` | P-INB-STALE-01 | Confirmed for anchor/beyond-horizon stale causes; app-window and fork-horizon causes are asserted by P-RET-APPWIN-01 and P-RET-RECLASS-01 in the retained model family (Phase 3 will consolidate). |
| `protocol-core/inbound-processing.md#stale-input@L109-L109/2` | P-INB-STALE-01 | Confirmed (stale never mutates canonical state). |
| `protocol-core/inbound-processing.md#delivered-app-payloads@L152-L153/1` | P-CONV-DISP-01 | Confirmed (invalidated not accepted on losing branch). |
| `protocol-core/member-departure.md#behavior@L52-L52/2` | P-AUTHZ-AUTH-01 | Confirmed (non-admin SelfRemove allowed/validated). |
| `protocol-core/member-departure.md#behavior@L69-L69/6` | P-AUTHZ-AUTH-01 | Confirmed (sender leaf cannot also be committer). |
| `protocol-core/member-departure.md#selfremove-commits@L138-L139/1` | P-AUTHZ-AUTH-01 | Confirmed (SelfRemove shape restrictions). |
| `protocol-core/member-departure.md#selfremove-commits@L138-L139/1.2` | P-AUTHZ-AUTH-01 | Confirmed (same sentence second modal occurrence). |
| `protocol-core/member-departure.md#realizing-removal@L239-L240/12` | P-LIFE-SUPPRESS-01 | Confirmed (no separate member-removal row when Disbanded). |
| `protocol-core/retained-history.md#late-commits@L53-L54/2` | P-CONV-DISP-01, P-INB-STALE-01, P-RET-ANCHOR-01 | Confirmed (source epoch older than anchor is stale/BeyondAnchor). |
| `protocol-core/retained-history.md#app-payload-retention@L79-L79/1` | P-CONV-CLOCK-01, P-RET-APPWIN-01 | Confirmed (outside window expires; inside window delivered on canonical tip). |

## Consequences

- 36 verified obligations retain property ownership (the 41 rows minus 2
  reclassified rows, minus 3 removed links, plus no change to the count for
  the multi-property rows).
- 3 verified obligations (admin-policy L84, convergence L24-27, convergence
  L231) are unowned until Phase 3/4.
- 2 canonical-decoding obligations become `tested` (encoding).
- Claim `C-CONV-LIVENESS` was downgraded `active -> draft` because
  P-CONV-LIVE-01 no longer owns a verified obligation; Phase 4 restores it
  when the temporal liveness property owns convergence L24-27.
- `C-RETAINED` and `C-AGENTS` remain `draft` (Phase 2 step 4).
