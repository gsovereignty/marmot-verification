# Independent review packet — transports/README.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 4; out-of-scope: 4.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `transports/README.md#transport-document-checklist@L22-L22/1` | MUST | Each transport document MUST define: (`transports/README.md` L22-L22) | out-of-scope (Transport-document authoring/ownership rule; not a protocol behaviour.) |  |  |
| `transports/README.md#transport-document-checklist@L39-L40/2` | MAY | Transport documents MAY define transport-specific Nostr kinds, HTTP routes, relay filters, mailbox topics, endpoint sets, or other delivery mechanics. (`transports/README.md` L39-L40) | out-of-scope (Transport-document authoring/ownership rule; not a protocol behaviour.) |  |  |
| `transports/README.md#transport-document-checklist@L42-L43/3` | MUST NOT | Transport documents MUST NOT define Marmot account identity, inner Marmot app payload shape, MLS credential binding, group-state branch selection, or app component payload bytes. (`transports/README.md` L42-L43) | out-of-scope (Transport-document authoring/ownership rule; not a protocol behaviour.) |  |  |
| `transports/README.md#versioning@L55-L55/1` | MUST | - a new required capability when clients MUST negotiate support before using the change. (`transports/README.md` L55-L55) | out-of-scope (Transport-document authoring/ownership rule; not a protocol behaviour.) |  |  |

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
