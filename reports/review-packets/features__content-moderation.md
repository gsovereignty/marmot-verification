# Independent review packet — features/content-moderation.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `draft`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 18; uncovered: 18.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `features/content-moderation.md#admin-deletion-kind-4891@L46-L47/1` | MAY | An admin MAY delete any member's message, including their own, whether or not it has been reported. (`features/content-moderation.md` L46-L47) | uncovered |  |  |
| `features/content-moderation.md#admin-deletion-kind-4891@L50-L50/2` | MUST | - The id MUST be 64 lowercase hexadecimal characters. (`features/content-moderation.md` L50-L50) | uncovered |  |  |
| `features/content-moderation.md#admin-deletion-kind-4891@L50-L50/6` | DECLARATIVE | Trailing tag elements and other tags are ignored. (`features/content-moderation.md` L50-L50) | uncovered |  |  |
| `features/content-moderation.md#admin-deletion-kind-4891@L51-L51/3` | MUST | - `content` MUST be a JSON object with exactly `v` and `action`, whose values are the integer `1` and `"remove"`. (`features/content-moderation.md` L51-L51) | uncovered |  |  |
| `features/content-moderation.md#admin-deletion-kind-4891@L52-L52/7` | DECLARATIVE | Duplicate JSON keys are invalid. (`features/content-moderation.md` L52-L52) | uncovered |  |  |
| `features/content-moderation.md#admin-deletion-kind-4891@L54-L54/4` | MUST | A malformed or unauthorized deletion MUST have no deletion effect. (`features/content-moderation.md` L54-L54) | uncovered |  |  |
| `features/content-moderation.md#admin-deletion-kind-4891@L60-L61/5` | MUST | Clients supporting this feature MUST hide an authorized deletion's target, including its edits and attachments, in all application views. (`features/content-moderation.md` L60-L61) | uncovered |  |  |
| `features/content-moderation.md#authorization-and-existing-protocol-rules@L66-L68/1` | MUST | For an admin dismissal or deletion, receivers MUST verify that the MLS-authenticated sender was an [active admin](../app-components/admin-policy-v1.md#active-admins) in the event's authenticated source-epoch state on its branch. (`features/content-moderation.md` L66-L68) | uncovered |  |  |
| `features/content-moderation.md#authorization-and-existing-protocol-rules@L69-L69/2` | MUST NOT | Unproven authority MUST NOT be treated as permission to dismiss or delete. (`features/content-moderation.md` L69-L69) | uncovered |  |  |
| `features/content-moderation.md#authorization-and-existing-protocol-rules@L70-L70/3` | MUST | Clients MUST retain sufficient evidence of established authorization for as long as its effects are needed. (`features/content-moderation.md` L70-L70) | uncovered |  |  |
| `features/content-moderation.md#authorization-and-existing-protocol-rules@L70-L72/4` | MUST NOT | A recorded verdict bound to the event and its authenticated branch is sufficient; pruning source-epoch state MUST NOT undo an authorized dismissal or deletion. (`features/content-moderation.md` L70-L72) | uncovered |  |  |
| `features/content-moderation.md#authorization-and-existing-protocol-rules@L79-L80/5` | MUST | A missing referenced report MUST remain unresolved and be reevaluated when it arrives, subject to existing retention rules. (`features/content-moderation.md` L79-L80) | uncovered |  |  |
| `features/content-moderation.md#authorization-and-existing-protocol-rules@L84-L85/6` | MUST | If convergence withdraws an admin event, clients MUST withdraw its effects. (`features/content-moderation.md` L84-L85) | uncovered |  |  |
| `features/content-moderation.md#authorization-and-existing-protocol-rules@L85-L87/7` | MUST | Deletion suppresses display; otherwise unexpired content MUST remain available for recomputation while the deletion's branch can still be withdrawn under [convergence eligibility](../protocol-core/convergence.md#eligibility). (`features/content-moderation.md` L85-L87) | uncovered |  |  |
| `features/content-moderation.md#continuity-across-reinit@L103-L105/1` | MUST NOT | - **Same-group boundary across `ReInit`:** preserving the existing rule that cross-group references have no moderation effect, kind `1984` reports, kind `1985` dismissal labels, and kind `4891` admin deletions sent inside `G_new` reference events in `G_new` only and MUST NOT dismiss reports or delete events belonging to `G_old`. (`features/content-moderation.md` L103-L105) | uncovered |  |  |
| `features/content-moderation.md#dismissal-labels-kind-1985@L30-L32/1` | MUST | Its tags MUST include `["L", "marmot.report-review.v1"]`, `["l", "dismissed", "marmot.report-review.v1"]`, and one or more `e` tags referencing kind-1984 report events in the same group. (`features/content-moderation.md` L30-L32) | uncovered |  |  |
| `features/content-moderation.md#dismissal-labels-kind-1985@L33-L34/2` | MUST | Each `e` tag MUST begin `["e", report_id]`, with a 64-character lowercase hexadecimal id; a malformed reference has no effect for that reference. (`features/content-moderation.md` L33-L34) | uncovered |  |  |
| `features/content-moderation.md#dismissal-labels-kind-1985@L34-L35/3` | MUST | Without the required `L` and `l` tag prefixes, the event MUST have no dismissal effect. (`features/content-moderation.md` L34-L35) | uncovered |  |  |

## Properties and cited sentences side by side

No property owns an obligation in this document.

## Models

No model is bound to obligations in this document.

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
