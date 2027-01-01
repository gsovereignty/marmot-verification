# Independent review packet — foundation/registries.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 15; out-of-scope: 7, tested: 8.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `foundation/registries.md#app-component-ids@L46-L48/1` | DECLARATIVE | Clients no longer add it to new groups, but many existing groups require it, so clients keep supporting it as its [Retirement](../app-components/agent-text-stream-quic-v1.md#retirement) section says. (`foundation/registries.md` L46-L48) | out-of-scope (Compatibility/deployment rationale for registry support.) |  |  |
| `foundation/registries.md#app-component-ids@L53-L54/2` | DECLARATIVE | Some deployed clients still reject GroupContext data under `0x800a`, as the draft required, so reusing the id would break groups with members on those clients. (`foundation/registries.md` L53-L54) | out-of-scope (Compatibility/deployment rationale for registry support.) |  |  |
| `foundation/registries.md#ciphersuites@L87-L87/1` | MUST | \| `0x0001`       \| `MLS_128_DHKEMX25519_AES128GCM_SHA256_Ed25519`               \| `0x0807` (`ed25519`) \| `32` bytes (`SHA-256`) \| `MUST` (adopted)           \| RFC 9420                             \| (`foundation/registries.md` L87-L87) | tested |  | obligation-foundation_registries_md-ciphersuites-L87-L87_1-1 |
| `foundation/registries.md#ciphersuites@L88-L88/2` | SHOULD | \| `0x0020`       \| `MLS_128_MLKEM768X25519_CHACHA20POLY1305_SHA384_MLDSA44`     \| `0x0904` (`mldsa44`) \| `48` bytes (`SHA-384`) \| `RECOMMENDED` (provisional) \| `draft-ietf-mls-pq-ciphersuites-08`  \| (`foundation/registries.md` L88-L88) | tested |  | obligation-foundation_registries_md-ciphersuites-L88-L88_2-1 |
| `foundation/registries.md#ciphersuites@L96-L99/3` | MUST | Future pure post-quantum suites (such as `MLS_192_MLKEM768_AES256GCM_SHA384_MLDSA65` / `0x0021` and `MLS_256_MLKEM1024_AES256GCM_SHA384_MLDSA87` / `0x0022`) are not registered as active Marmot suites yet and MUST be added to this table before emission on the wire. (`foundation/registries.md` L96-L99) | out-of-scope (Future registry allocation process rule.) |  |  |
| `foundation/registries.md#exporter-labels@L258-L258/1` | SHOULD | Existing Marmot exporter uses SHOULD be treated as registered until their owning docs move or replace them. (`foundation/registries.md` L258-L258) | out-of-scope (Registry treatment note for existing exporter uses.) |  |  |
| `foundation/registries.md#marmot-custom-mls-extension-types@L112-L113/1` | MUST | A future use MUST claim it in this registry before emitting it. (`foundation/registries.md` L112-L113) | out-of-scope (Future registry claim-before-emit process rule.) |  |  |
| `foundation/registries.md#marmot-custom-mls-extension-types@L118-L119/2` | DECLARATIVE | The `receive` role (`0xf2d1`) is retired but still supported for existing groups: the known groups that require the component require it, and it needs no QUIC code. (`foundation/registries.md` L118-L119) | out-of-scope (Compatibility/deployment rationale for registry support.) |  |  |
| `foundation/registries.md#nostr-event-kinds-used-by-marmot@L204-L205/1` | SHOULD NOT | Clients no longer send it and SHOULD NOT display one they receive ([Retirement](../app-components/agent-text-stream-quic-v1.md#retirement)). (`foundation/registries.md` L204-L205) | tested |  | obligation-foundation_registries_md-nostr-event-kinds-used-by-marmot-L204-L205_1-1, obligation-foundation_registries_md-nostr-event-kinds-used-by-marmot-L204-L205_1-2, obligation-foundation_registries_md-nostr-event-kinds-used-by-marmot-L204-L205_1-3 |
| `foundation/registries.md#nostr-event-kinds-used-by-marmot@L208-L209/2` | MUST | Future durable abort, media-final, or fallback preview app-event kinds MUST be added to the main table before use. (`foundation/registries.md` L208-L209) | out-of-scope (Future event-kind registry allocation rule.) |  |  |
| `foundation/registries.md#nostr-event-kinds-used-by-marmot@L220-L220/3` | MUST NOT | Clients MUST NOT publish them to relays. (`foundation/registries.md` L220-L220) | tested |  | obligation-foundation_registries_md-nostr-event-kinds-used-by-marmot-L220-L220_3-1, obligation-foundation_registries_md-nostr-event-kinds-used-by-marmot-L220-L220_3-2 |
| `foundation/registries.md#nostr-event-kinds-used-by-marmot@L221-L222/4` | MUST NOT | Legacy-group verification of push signatures created with kind `450` does not change the current allocation: clients MUST NOT produce a new push owner proof with kind `450`. (`foundation/registries.md` L221-L222) | tested |  | obligation-foundation_registries_md-nostr-event-kinds-used-by-marmot-L221-L222_4-1, obligation-foundation_registries_md-nostr-event-kinds-used-by-marmot-L221-L222_4-2 |
| `foundation/registries.md#nostr-event-kinds-used-by-marmot@L226-L227/5` | MUST | Implementations MUST use the exact `d` value in each owning proof document and MUST NOT derive it from the component name. (`foundation/registries.md` L226-L227) | tested |  | obligation-foundation_registries_md-nostr-event-kinds-used-by-marmot-L226-L227_5-1, obligation-foundation_registries_md-nostr-event-kinds-used-by-marmot-L226-L227_5-2 |
| `foundation/registries.md#nostr-event-kinds-used-by-marmot@L226-L227/5.2` | MUST NOT | Implementations MUST use the exact `d` value in each owning proof document and MUST NOT derive it from the component name. (`foundation/registries.md` L226-L227) | tested |  | obligation-foundation_registries_md-nostr-event-kinds-used-by-marmot-L226-L227_5_2-1 |
| `foundation/registries.md#upstream-mls-extension-draft-ids@L78-L79/1` | MUST NOT | They are distinct carriers and MUST NOT be treated as interchangeable merely because both use a `ComponentID`. (`foundation/registries.md` L78-L79) | tested |  | obligation-foundation_registries_md-upstream-mls-extension-draft-ids-L78-L79_1-1, obligation-foundation_registries_md-upstream-mls-extension-draft-ids-L78-L79_1-2 |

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
