# Conformance corpus against MDK (mdk-engine adapter)

This is the first run of the conformance corpus against a real Marmot
implementation. Before this, the only adapter was `rule-port-rust`, a
hand-written port of this repository's own rules (audit finding C6).

## What was run

- **Implementation:** MDK at `../mdk`, commit
  `a6431708cad39ba098db32811d8bea8b8b235eeb`. The adapter uses the crates
  `cgka-traits`, `cgka-engine` and `transport-nostr-peeler` unmodified, with
  OpenMLS rev `d8f4c85cd43e8ee62723e4ba1d28ec618dd90562` (MDK's pin). MDK's own
  `formal/adapter/` directory is not used.
- **Adapter:** `conformance/adapters/mdk-engine/` (`src/main.rs`,
  `Cargo.toml`, and a `Cargo.lock` seeded from MDK's lockfile, so shared
  dependencies are at MDK's versions). It follows the schema-2.0 contract in
  `conformance/adapter-contract.md`. Each supported case is decided by an MDK
  public function. The adapter only translates data: hex to bytes, a URL into
  the component's wire bytes using MDK's own varint encoder, and MDK's
  `Ok`/`Err`/value into the corpus outcome word. Cases it cannot drive are
  rejected fail-closed with a reason.
- **Runner:** `conformance/adapters/run_mdk_engine_adapter.py`. It checks that
  the MDK checkout is at the pinned commit and that the three crates are
  unmodified. It then builds with `cargo build --offline --locked` and runs
  all 409 obligation cases and all 180 base scenarios. Traces are validated
  with `conformance/validate_trace.py` and compared with the corpus. Results
  are recorded in `conformance/adapters/mdk-engine-adapter-results.json`, and
  per-divergence analyses are in `conformance/adapters/mdk-engine/divergences.json`.
- **Commands:**
  `python3 conformance/adapters/run_mdk_engine_adapter.py --check`. A cold
  build in a temporary target directory took 410 s at `nice -n 15 -j 3` on a
  loaded machine, and running the cases took 12 s. Setting
  `MARMOT_MDK_ADAPTER_TARGET_DIR=<dir>` reuses a warm target directory, which
  brings the build down to about 1 s.

## Results

| Family | Total | Matched | Divergent | Unsupported |
|---|---:|---:|---:|---:|
| agents | 13 | 0 | 0 | 13 |
| application-messages | 10 | 7 | 0 | 3 |
| canonical | 63 | 11 | 0 | 52 |
| components | 27 | 5 | 0 | 22 |
| encoding-media | 45 | 25 | 0 | 20 |
| identity | 17 | 3 | 0 | 14 |
| json | 16 | 2 | 0 | 14 |
| keypackages | 13 | 0 | 0 | 13 |
| mls | 18 | 6 | 0 | 12 |
| nostr-keypackage | 15 | 0 | 0 | 15 |
| nostr-tags | 53 | 10 | 2 | 41 |
| nostr-wire | 62 | 0 | 0 | 62 |
| policy | 2 | 0 | 0 | 2 |
| proofs | 14 | 4 | 0 | 10 |
| registries | 12 | 0 | 0 | 12 |
| urls | 29 | 23 | 1 | 5 |
| **total** | **409** | **96** | **3** | **310** |

All 180 base-domain scenarios (convergence, lifecycle, reinit, authz,
welcome, agents, deferred_reclass) are rejected fail-closed.

MDK entry points used, by rule:

- `quic_varint`: `cgka_traits::app_components::decode_quic_varint`. The case
  bytes are one length prefix and must be consumed in full.
- `lifecycle_state`: `decode_group_lifecycle_v1`
- `component_duplicate_ids`: `decode_components_list`
- `avatar_url`: `decode_group_avatar_url_v1`
- `endpoint_url`, `media_format`: `decode_encrypted_media_policy_v2`
- `relay_url`: `validate_nostr_relay_url`
- `media_type`, `blossom_media_type`: `canonicalize_marmot_media_type`
- `json_exact_sum`: `cgka_traits::app_event::AppMessageRetentionDecision::new`
- `nip01_id`: `MarmotAppEvent::decode`
- `pubkey_auth`: `MarmotAppEvent::validate_sender`. The argument is
  `hex::encode(sender bytes)`, as in MDK's caller `validate_app_payload_for_sender`.
  If the case's raw `sender_hex` string were passed through instead, the
  uppercase case would diverge. That would be an artefact of the harness,
  because MDK never passes an uppercase sender.
- `system_tag`: `MarmotAppEvent::first_tag_value("system")`
- `nostr_tags`: `transport_nostr_peeler::NostrTransportEvent::to_transport_message`
  (receiver side, kinds 445 and 1059 only)
- `mls_ciphersuite_table`, `mls_ref_length`, `identity_scheme_valid`: OpenMLS
  `Ciphersuite` re-exported by `cgka-engine`
- `proof_created_at`: `decode_marmot_authorization_proof`. The signer and
  signature are zero placeholders.

## Divergences

1. **kind 1059, extra tag accepted** (`...L390-L390_2-3`, tags
   `[["p", <hex>], ["x","y"]]`). **Classification: MDK wrong.**
   `transports/nostr.md` L390 says the tags MUST be exactly the `p` tag "with
   no other tags" (see also L73). MDK checks only that there is a single `p`
   tag (`event.rs` L77-80, L246-262), and the gift-wrap peel path does the
   same (`inbox_sealer.rs` L376-381, L1186-1193).
2. **kind 1059, uppercase `p` value accepted** (`..._2-4`).
   **Classification: MDK wrong.** The spec requires lowercase hex (L390,
   L73). MDK uses `hex::decode`, which accepts either case (`event.rs`
   L353-370). In the same file, the kind-445 `h` tag does enforce lowercase.
3. **relay URL `wss:///path` accepted** (`...relay-url-profile-L52-L52_4-1`).
   **Classification: spec ambiguous.** `transports/nostr.md` L44-57 requires
   an absolute URL with a host but does not name a URL grammar. WHATWG
   parsing (the Rust `url` crate, used by MDK in `routing.rs` L118-141)
   reads the host as `path`. RFC 3986 parsing (the oracle's `urlsplit`)
   finds no host. Marmot names WHATWG only for avatar and encrypted-media
   endpoint URLs. Upstream should say which grammar governs relay URLs.

No divergence was classified as an oracle or corpus fault, so the oracle was
not changed.

## What is not exercised, and why

- **196 cases with pre-evaluated inputs.** Their input is a boolean or label
  that describes a behaviour, such as `has_blurhash`, `raw_hex` together with
  `reencoded_hex`, `action: trim`, or `authenticated: false`. There is no data
  for an implementation to process. Whole rules of this kind include
  `canonical_bytes`, `no_repair`, `unknown_bytes`, `preimage_boundary`, most
  of `nostr-wire`, `keypackages`, `registries` and `policy`. Fixing this
  needs corpus generators that emit concrete inputs (wire bytes or events).
- **Private entry points, or crates that do not build offline (about 80
  cases).**
  - Component-dictionary placement and required-id checks are `pub(crate)`
    in `cgka-engine/src/app_components.rs` and need an OpenMLS group.
  - The account-identity-proof v2 event and the KeyPackage lifetime constant
    are private.
  - KeyPackageRef computation is `pub(crate)`.
  - Tag validation for kinds 442, 444 and 30443, ratchet_tree tag parsing,
    and relay-list markers live in `transport-nostr`, `nostr-directory` or
    `marmot-app`. These do not build offline: with `--offline`, cargo
    reports that `transport-nostr`, `nostr-directory` and `marmot-account`
    need a dependency that is missing from the local cache, and the MDK
    crates that use `apple-native-keyring-store` fail the same way.
  - The MarmotPqWelcomeV1 decoder and kind-445/444 content decoding run
    inside peel paths that need HPKE or exporter keys.
  - The agent-event size limit is enforced in `marmot-app`.
- **No MDK entry point found:** `text_field`, `json_number`,
  `json_duplicate`, `kind9_stream_tags`, `relay_url_style`. For
  `agents_1201_e`, the case supplies only the `e`/`E` tags, not a complete
  agent item.
- **Base protocol domains (124 convergence and 56 domain scenarios).**
  `cgka_engine::convergence::select_canonical_branch` and
  `canonicalization::canonicalize` are public and symbolic. However, they take
  materialized candidates and peeled messages in MDK's own types. To drive
  them from the corpus's abstract scenarios, the adapter would have to decide
  three things itself: how to construct the canonical-suffix candidate (the
  fork epoch), how to map message kinds and witness validity, and how to map
  MDK's dispositions onto the oracle's vocabulary. Those decisions are rule
  code, which the adapter must not contain. This is the main remaining gap,
  and a follow-up that designs that mapping explicitly would be worthwhile.

## Limits of this evidence

- 96 matched cases mean that MDK's public functions agree with the oracle on
  those inputs. This does not show that MDK's ingest pipeline calls those
  functions in every path.
- MDK's own tests were not run. Only `cargo build` of the adapter was run.
- The run is bound to the pinned MDK commit and to the adapter's lockfile.
  The runner refuses to run if the checkout's HEAD or the three crates differ.
