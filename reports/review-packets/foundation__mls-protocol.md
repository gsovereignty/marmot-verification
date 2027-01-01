# Independent review packet — foundation/mls-protocol.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 24; out-of-scope: 15, tested: 8, verified: 1.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `foundation/mls-protocol.md#app-components@L90-L91/1` | SHOULD | New application-owned data SHOULD use MLS app components carried in `app_data_dictionary` at the location whose lifecycle matches the data. (`foundation/mls-protocol.md` L90-L91) | out-of-scope (Design guidance for new application-owned data location.) |  |  |
| `foundation/mls-protocol.md#capability-advertisement@L45-L48/1` | MUST | A client supporting this multi-ciphersuite profile MUST list **all** registered MLS ciphersuites it locally supports in `LeafNode.capabilities.ciphersuites` on every `LeafNode` it constructs — both inside KeyPackages (regardless of which ciphersuite that KeyPackage itself uses) and inside active group leaves — rather than listing only the single ciphersuite of the enclosing KeyPackage or group. (`foundation/mls-protocol.md` L45-L48) | tested |  | obligation-foundation_mls-protocol_md-capability-advertisement-L45-L48_1-1, obligation-foundation_mls-protocol_md-capability-advertisement-L45-L48_1-2 |
| `foundation/mls-protocol.md#capability-advertisement@L51-L54/2` | MUST NOT | For backward compatibility with pre-PQ clients, a receiver MUST NOT reject a `LeafNode` solely because its `capabilities.ciphersuites` lists only the enclosing KeyPackage's or group's ciphersuite; receivers still enforce MLS's requirement that the active ciphersuite is present in `capabilities.ciphersuites`. (`foundation/mls-protocol.md` L51-L54) | tested |  | obligation-foundation_mls-protocol_md-capability-advertisement-L51-L54_2-1, obligation-foundation_mls-protocol_md-capability-advertisement-L51-L54_2-2 |
| `foundation/mls-protocol.md#ciphersuite-profile@L17-L19/1` | MUST | - **Required classical suite (`0x0001`):** All Marmot implementations MUST support MLS ciphersuite `0x0001` (`MLS_128_DHKEMX25519_AES128GCM_SHA256_Ed25519`, RFC 9420) for interoperability with all Marmot clients and existing classical groups. (`foundation/mls-protocol.md` L17-L19) | tested |  | obligation-foundation_mls-protocol_md-ciphersuite-profile-L17-L19_1-1, obligation-foundation_mls-protocol_md-ciphersuite-profile-L17-L19_1-2 |
| `foundation/mls-protocol.md#ciphersuite-profile@L20-L22/2` | SHOULD | - **Recommended hybrid post-quantum suite (`0x0020`, provisional):** Implementations SHOULD support `MLS_128_MLKEM768X25519_CHACHA20POLY1305_SHA384_MLDSA44`, combining the hybrid `X-Wing` (`ML-KEM-768 + X25519`) KEM, 256-bit `ChaCha20-Poly1305` AEAD, `SHA-384` / `HKDF-SHA384`, and `ML-DSA-44` (`0x0904`) leaf signatures. (`foundation/mls-protocol.md` L20-L22) | tested |  | obligation-foundation_mls-protocol_md-ciphersuite-profile-L20-L22_2-1 |
| `foundation/mls-protocol.md#ciphersuite-profile@L40-L41/3` | MUST | Every surface that carries, stores, or validates a `KeyPackageRef` ([key-packages.md](./key-packages.md#behavior)) MUST accept the variable hash output length `Nh` of the KeyPackage's ciphersuite rather than assuming 32 bytes. (`foundation/mls-protocol.md` L40-L41) | tested |  | obligation-foundation_mls-protocol_md-ciphersuite-profile-L40-L41_3-1, obligation-foundation_mls-protocol_md-ciphersuite-profile-L40-L41_3-2, obligation-foundation_mls-protocol_md-ciphersuite-profile-L40-L41_3-3, obligation-foundation_mls-protocol_md-ciphersuite-profile-L40-L41_3-4 |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L111-L112/12` | DECLARATIVE | The [current component profile](../app-components/README.md#unknown-data) rejects `AppEphemeral` proposals and GroupContext `safe_aad`. (`foundation/mls-protocol.md` L111-L112) | verified | P-FND-MLS-PROFILE-01 |  |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L112-L113/1` | SHOULD | In a future profile enabling `AppEphemeral`, application data or an authorization proof whose lifetime is exactly one Commit SHOULD use that proposal. (`foundation/mls-protocol.md` L112-L113) | out-of-scope (Future profile guidance for AppEphemeral proposals.) |  |  |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L113-L114/2` | MUST | The owning component document MUST define the ComponentID, exact bytes, validation, and authorization rules. (`foundation/mls-protocol.md` L113-L114) | out-of-scope (Requirement on owning component documents to define bytes/validation/authorization.) |  |  |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L114-L115/3` | MUST | A group that permits such proposals MUST negotiate support for the registered `app_ephemeral` proposal type. (`foundation/mls-protocol.md` L114-L115) | out-of-scope (Future-profile proposal negotiation requirement.) |  |  |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L117-L118/4` | MUST NOT | It is not an `AppDataUpdate`, and it MUST NOT be retained as component state merely because a Commit carried it. (`foundation/mls-protocol.md` L117-L118) | out-of-scope (Future-profile AppEphemeral retention rule.) |  |  |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L120-L121/5` | MUST | Marmot documents that write MLS `authenticated_data` MUST own their byte contribution and define how it composes with other contributors. (`foundation/mls-protocol.md` L120-L121) | out-of-scope (Requirement on Marmot documents to own authenticated_data contributions.) |  |  |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L123-L124/6` | SHOULD NOT | It SHOULD NOT be enabled solely to attach component-owned data to a Commit when `AppEphemeral` provides the required lifecycle. (`foundation/mls-protocol.md` L123-L124) | out-of-scope (Future-profile design guidance on AppEphemeral versus authenticated_data.) |  |  |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L126-L127/7` | MUST | In a future profile enabling GroupContext `safe_aad`, its presence means the entire `authenticated_data` field MUST be the draft-10 `SafeAAD` structure. (`foundation/mls-protocol.md` L126-L127) | out-of-scope (Future-profile safe_aad structure rule.) |  |  |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L127-L129/8` | MUST | A feature that enables `safe_aad` MUST define its component id, require that id in the GroupContext `safe_aad` list, and require every member LeafNode to advertise support for that SafeAAD component. (`foundation/mls-protocol.md` L127-L129) | out-of-scope (Future-profile safe_aad component/negotiation rule.) |  |  |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L131-L131/9` | MUST | Marmot documents that use MLS exporter secrets MUST define: (`foundation/mls-protocol.md` L131-L131) | out-of-scope (Requirement on documents using exporter secrets to define context.) |  |  |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L139-L139/10` | MUST | Exporter labels and contexts MUST be domain-separated from every other Marmot exporter use. (`foundation/mls-protocol.md` L139-L139) | tested |  | obligation-foundation_mls-protocol_md-commit-attached-data-authenticated-data-and-exporters-1, obligation-foundation_mls-protocol_md-commit-attached-data-authenticated-data-and-exporters-2 |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L139-L141/11` | MUST | A feature that needs a reusable epoch secret MUST say so in its owning document and MUST derive per-use keys with a feature-owned context below the exporter output. (`foundation/mls-protocol.md` L139-L141) | out-of-scope (Requirement on feature documents to describe reusable epoch secret derivation.) |  |  |
| `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L139-L141/11.2` | MUST | A feature that needs a reusable epoch secret MUST say so in its owning document and MUST derive per-use keys with a feature-owned context below the exporter output. (`foundation/mls-protocol.md` L139-L141) | out-of-scope (Requirement on feature documents to describe reusable epoch secret derivation.) |  |  |
| `foundation/mls-protocol.md#custom-extensions-and-proposals@L100-L100/1` | SHOULD | Persistent group state SHOULD use app components. (`foundation/mls-protocol.md` L100-L100) | out-of-scope (Design guidance that persistent group state use app components.) |  |  |
| `foundation/mls-protocol.md#custom-extensions-and-proposals@L106-L107/2` | MUST | New custom extensions MUST be registered in [registries.md](./registries.md). (`foundation/mls-protocol.md` L106-L107) | out-of-scope (Registry process requirement for new custom extensions.) |  |  |
| `foundation/mls-protocol.md#handshake-wire-format@L76-L77/1` | MUST | Every active transport binding MUST keep those bytes confidential from untrusted delivery infrastructure and MUST define the mechanism it uses. (`foundation/mls-protocol.md` L76-L77) | tested |  | obligation-foundation_mls-protocol_md-handshake-wire-format-L76-L77_1-1, obligation-foundation_mls-protocol_md-handshake-wire-format-L76-L77_1-2 |
| `foundation/mls-protocol.md#handshake-wire-format@L76-L77/1.2` | MUST | Every active transport binding MUST keep those bytes confidential from untrusted delivery infrastructure and MUST define the mechanism it uses. (`foundation/mls-protocol.md` L76-L77) | tested |  | obligation-foundation_mls-protocol_md-handshake-wire-format-L76-L77_1_2-1 |
| `foundation/mls-protocol.md#mls-protocol@L9-L9/1` | MAY | Implementations MAY use any MLS library if they produce and validate the same protocol bytes. (`foundation/mls-protocol.md` L9-L9) | out-of-scope (Permissive choice of MLS library provided protocol bytes match.) |  |  |

## Properties and cited sentences side by side

### P-FND-MLS-PROFILE-01 — Current MLS component profile rejects AppEphemeral proposals and GroupContext safe_aad

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/foundation_rules.qnt`; property module: `properties/foundation_rules_properties.qnt`; predicate: `P_FND_MLS_PROFILE_01`.
- Formal statement: The current component profile rejects AppEphemeral proposals and GroupContext safe_aad (foundation/mls-protocol.md L111-112).
- Expected falsification / finding: AppEphemeral proposals or GroupContext safe_aad are accepted by the current component profile.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic feature-kind templates; MLS proposal wire encoding and SafeAAD structure are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `foundation/mls-protocol.md#commit-attached-data-authenticated-data-and-exporters@L111-L112/12` (foundation/mls-protocol.md L111-L112, disposition `verified`, status `normative`): "The [current component profile](../app-components/README.md#unknown-data) rejects `AppEphemeral` proposals and GroupContext `safe_aad`."

## Models

- `protocol/foundation_rules.qnt` — properties: P-FND-MLS-PROFILE-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Security claim `SEC-MLS-CGKA` (status `active`, disposition `inherit-mls`, citation `foundation/mls-protocol.md L7-L65`): Marmot uses MLS as its continuous group key agreement protocol for groups and epochs, Commits, Proposals, application-message content, Welcomes, KeyPackages, BasicCredential member credentials and capability advertisement; implementations may use any MLS library producing and validating the same protocol bytes.
- Security claim `SEC-MLS-EXPORTER-DISCIPLINE` (status `active`, disposition `inherit-mls`, citation `foundation/mls-protocol.md L131-L141`): Marmot documents using MLS exporter secrets define their label, context, output length, consuming feature and post-export key schedule; exporter labels and contexts are domain-separated from every other Marmot exporter use, and reusable epoch secrets derive per-use keys with feature-owned contexts.
- Security claim `SEC-MLS-HANDSHAKE-TRANSPORT-CONF` (status `active`, disposition `out-of-scope`, citation `foundation/mls-protocol.md L72-L86`): Every active transport binding must keep MLS PublicMessage handshake bytes confidential from untrusted delivery infrastructure; the single MLS wire format makes commit digests deterministic.
- Security claim `SEC-MLS-PQ-CIPHERSUITE` (status `active`, disposition `out-of-scope`, citation `foundation/mls-protocol.md L15-L41`): Ciphersuite 0x0020 combines hybrid X-Wing KEM, 256-bit ChaCha20-Poly1305 AEAD, SHA-384/HKDF-SHA384 and ML-DSA-44 leaf signatures; codepoint 0x0020 is provisional pending IANA assignment and future suites are inactive until registered.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
