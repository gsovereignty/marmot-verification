# Independent review packet — layout.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 8; out-of-scope: 8.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `layout.md#app-components@L147-L147/1` | SHOULD | Most feature-owned group state and per-member application metadata SHOULD land here. (`layout.md` L147-L147) | out-of-scope (Specification document layout/organisation rule; not a protocol behaviour.) |  |  |
| `layout.md#features@L162-L162/1` | SHOULD | A feature document SHOULD mostly reference foundation, protocol-core, and component documents. (`layout.md` L162-L162) | out-of-scope (Specification document layout/organisation rule; not a protocol behaviour.) |  |  |
| `layout.md#features@L162-L163/2` | SHOULD NOT | It SHOULD NOT duplicate their rules. (`layout.md` L162-L163) | out-of-scope (Specification document layout/organisation rule; not a protocol behaviour.) |  |  |
| `layout.md#features@L170-L171/3` | MUST | When a feature has an interop-visible breaking change, the owning document MUST name the new version in a capability, component id, proposal id, event kind, or feature document. (`layout.md` L170-L171) | out-of-scope (Specification document layout/organisation rule; not a protocol behaviour.) |  |  |
| `layout.md#foundation@L115-L115/1` | SHOULD | Foundation documents SHOULD change rarely. (`layout.md` L115-L115) | out-of-scope (Specification document layout/organisation rule; not a protocol behaviour.) |  |  |
| `layout.md#mip-coverage@L189-L190/1` | SHOULD | The stable spec SHOULD be readable without replaying the MIP history. (`layout.md` L189-L190) | out-of-scope (Specification document layout/organisation rule; not a protocol behaviour.) |  |  |
| `layout.md#transports@L153-L154/1` | MAY | Transport documents MAY define transport-specific delivery addresses, event shapes, relay or endpoint selection, and fetch rules. (`layout.md` L153-L154) | out-of-scope (Specification document layout/organisation rule; not a protocol behaviour.) |  |  |
| `layout.md#transports@L154-L156/2` | MUST | They MUST follow the ownership boundary in [transports/README.md](./transports/README.md): transport documents do not define identity, inner app payloads, MLS credential binding, branch selection, or app-component bytes. (`layout.md` L154-L156) | out-of-scope (Specification document layout/organisation rule; not a protocol behaviour.) |  |  |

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
