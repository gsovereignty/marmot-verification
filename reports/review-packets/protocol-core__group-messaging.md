# Independent review packet — protocol-core/group-messaging.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 8; verified: 8.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `protocol-core/group-messaging.md#commit-authorization@L42-L42/1` | MAY | An active admin MAY commit a group-state change when its owning rule authorizes that admin. (`protocol-core/group-messaging.md` L42-L42) | verified | P-GM-ADMIN-01 |  |
| `protocol-core/group-messaging.md#commit-authorization@L42-L45/2` | MAY | In particular, an active admin MAY issue a single inline `ReInit` proposal committed alone in one Commit to upgrade a group's protocol version or ciphersuite as defined in [reinit.md](./reinit.md); standalone `ReInit` proposals outside a Commit and Commits combining `ReInit` with any other proposal are invalid. (`protocol-core/group-messaging.md` L42-L45) | verified | P-GM-REINIT-01 |  |
| `protocol-core/group-messaging.md#commit-authorization@L47-L47/3` | MUST NOT | Non-admin members MUST NOT commit anything except the narrow flows the spec explicitly allows: (`protocol-core/group-messaging.md` L47-L47) | verified | P-GM-NONADMIN-01 |  |
| `protocol-core/group-messaging.md#commit-authorization@L56-L56/4` | MUST NOT | These non-admin commit shapes MUST NOT be combined with each other or with other proposal types. (`protocol-core/group-messaging.md` L56-L56) | verified | P-GM-NONADMIN-01 |  |
| `protocol-core/group-messaging.md#commit-authorization@L58-L58/6` | DECLARATIVE | All other Commits from non-admins are invalid. (`protocol-core/group-messaging.md` L58-L58) | verified | P-GM-NONADMIN-01 |  |
| `protocol-core/group-messaging.md#commit-authorization@L62-L62/5` | MAY | Non-admin members MAY send standalone MLS proposals only where the spec explicitly allows them. (`protocol-core/group-messaging.md` L62-L62) | verified | P-GM-STANDALONE-01 |  |
| `protocol-core/group-messaging.md#publish-before-apply@L68-L68/1` | MUST NOT | A locally generated Commit MUST NOT become the sender's canonical local state until its publish obligation succeeds. (`protocol-core/group-messaging.md` L68-L68) | verified | P-PUB-BEFORE-APPLY-01 |  |
| `protocol-core/group-messaging.md#race-handling@L77-L78/1` | MUST NOT | Transport evidence MUST NOT choose the winning branch, and digest ordering is only the final same-committer fallback. (`protocol-core/group-messaging.md` L77-L78) | verified | P-GM-RACE-01 |  |

## Properties and cited sentences side by side

### P-GM-ADMIN-01 — Active admin commits only when its owning rule authorizes it

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/publication.qnt`; property module: `properties/publication.qnt`; predicate: `P_GM_ADMIN_01`.
- Formal statement: An active admin may commit a group-state change when its owning rule authorizes that admin (protocol-core/group-messaging.md L42).
- Expected falsification / finding: An active admin commits without owning-rule authorization.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for publish lifecycle, founding re-invite, commit authorization, standalone proposal and branch-race rules over 16 commit shapes and 8 event branches, alongside the legacy S1 publication pilot state; transport timing and MLS encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-messaging.md#commit-authorization@L42-L42/1` (protocol-core/group-messaging.md L42-L42, disposition `verified`, status `normative`): "An active admin MAY commit a group-state change when its owning rule authorizes that admin."

### P-GM-NONADMIN-01 — Non-admin commits are limited to single allowed shapes

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/publication.qnt`; property module: `properties/publication.qnt`; predicate: `P_GM_NONADMIN_01`.
- Formal statement: A non-admin member may commit only as a single self-update-own-LeafNode Commit, a single dedicated SelfRemove-only Commit, or a single same-account Add/Remove Commit when account-devices is required; shapes cannot combine, and all other non-admin Commits are invalid (protocol-core/group-messaging.md L47-L58).
- Expected falsification / finding: A non-admin commit combines shapes, adds other proposal types, or commits a shape outside the allowed flows.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for publish lifecycle, founding re-invite, commit authorization, standalone proposal and branch-race rules over 16 commit shapes and 8 event branches, alongside the legacy S1 publication pilot state; transport timing and MLS encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-messaging.md#commit-authorization@L47-L47/3` (protocol-core/group-messaging.md L47-L47, disposition `verified`, status `normative`): "Non-admin members MUST NOT commit anything except the narrow flows the spec explicitly allows:"
  - `protocol-core/group-messaging.md#commit-authorization@L56-L56/4` (protocol-core/group-messaging.md L56-L56, disposition `verified`, status `normative`): "These non-admin commit shapes MUST NOT be combined with each other or with other proposal types."
  - `protocol-core/group-messaging.md#commit-authorization@L58-L58/6` (protocol-core/group-messaging.md L58-L58, disposition `verified`, status `normative`): "All other Commits from non-admins are invalid."

### P-GM-RACE-01 — Transport evidence does not choose branches; digest ordering is same-committer fallback

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/publication.qnt`; property module: `properties/publication.qnt`; predicate: `P_GM_RACE_01`.
- Formal statement: Convergence uses authenticated commit ordering, retained MLS states and the pinned convergence policy; transport evidence does not choose the winning branch, and digest ordering is only the final same-committer fallback (protocol-core/group-messaging.md L77-L78).
- Expected falsification / finding: Transport preference selects the branch or digest ordering decides different-committer branches.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for publish lifecycle, founding re-invite, commit authorization, standalone proposal and branch-race rules over 16 commit shapes and 8 event branches, alongside the legacy S1 publication pilot state; transport timing and MLS encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-messaging.md#race-handling@L77-L78/1` (protocol-core/group-messaging.md L77-L78, disposition `verified`, status `normative`): "Transport evidence MUST NOT choose the winning branch, and digest ordering is only the final same-committer fallback."

### P-GM-REINIT-01 — ReInit commits require one inline ReInit proposal alone in an admin Commit

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/publication.qnt`; property module: `properties/publication.qnt`; predicate: `P_GM_REINIT_01`.
- Formal statement: An active admin may issue a single inline ReInit proposal committed alone in one Commit to upgrade protocol version or ciphersuite; standalone ReInit proposals outside a Commit and Commits combining ReInit with any other proposal are invalid (protocol-core/group-messaging.md L42-L45).
- Expected falsification / finding: A standalone ReInit proposal, non-inline ReInit, or ReInit Commit combined with other proposals is accepted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for publish lifecycle, founding re-invite, commit authorization, standalone proposal and branch-race rules over 16 commit shapes and 8 event branches, alongside the legacy S1 publication pilot state; transport timing and MLS encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-messaging.md#commit-authorization@L42-L45/2` (protocol-core/group-messaging.md L42-L45, disposition `verified`, status `normative`): "In particular, an active admin MAY issue a single inline `ReInit` proposal committed alone in one Commit to upgrade a group's protocol version or ciphersuite as defined in [reinit.md](./reinit.md); standalone `ReInit` proposals outside a Commit and Commits combining `ReInit` with any other proposal are invalid."

### P-GM-STANDALONE-01 — Standalone MLS proposals are allowed only for SelfRemove

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/publication.qnt`; property module: `properties/publication.qnt`; predicate: `P_GM_STANDALONE_01`.
- Formal statement: Non-admin members may send standalone MLS proposals only where the spec explicitly allows them; in v1 protocol core that flow is SelfRemove, not standalone ReInit or admin-gated request proposals (protocol-core/group-messaging.md L62).
- Expected falsification / finding: A standalone ReInit, admin-gated request, or other proposal is accepted as a standalone MLS proposal.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for publish lifecycle, founding re-invite, commit authorization, standalone proposal and branch-race rules over 16 commit shapes and 8 event branches, alongside the legacy S1 publication pilot state; transport timing and MLS encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-messaging.md#commit-authorization@L62-L62/5` (protocol-core/group-messaging.md L62-L62, disposition `verified`, status `normative`): "Non-admin members MAY send standalone MLS proposals only where the spec explicitly allows them."

### P-PUB-BEFORE-APPLY-01 — Locally generated group-state changes do not become canonical before publish success

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/publication.qnt`; property module: `properties/publication.qnt`; predicate: `P_PUB_BEFORE_APPLY_01`.
- Formal statement: A locally generated group-state change, including a locally generated Commit, does not become local canonical state until its publish obligation succeeds or the obligation is the immediately satisfied empty creation obligation (protocol-core/publish-lifecycle.md L9-L10; protocol-core/group-messaging.md L68).
- Expected falsification / finding: A locally generated unconfirmed Commit changes canonical state.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for publish lifecycle, founding re-invite, commit authorization, standalone proposal and branch-race rules over 16 commit shapes and 8 event branches, alongside the legacy S1 publication pilot state; transport timing and MLS encodings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-messaging.md#publish-before-apply@L68-L68/1` (protocol-core/group-messaging.md L68-L68, disposition `verified`, status `normative`): "A locally generated Commit MUST NOT become the sender's canonical local state until its publish obligation succeeds."
  - `protocol-core/publish-lifecycle.md#rule@L9-L10/1` (protocol-core/publish-lifecycle.md L9-L10, disposition `verified`, status `normative`): "A locally generated group-state change MUST NOT become local canonical state until the client has confirmed that its publish obligation succeeded."

## Models

- `protocol/publication.qnt` — properties: P-GM-ADMIN-01, P-GM-NONADMIN-01, P-GM-RACE-01, P-GM-REINIT-01, P-GM-STANDALONE-01, P-PUB-BEFORE-APPLY-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
