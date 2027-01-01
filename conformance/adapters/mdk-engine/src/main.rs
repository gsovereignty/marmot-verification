//! Neutral-contract (schema 2.0) conformance adapter that calls REAL MDK code.
//!
//! Implementation under test: the MDK checkout at `../mdk` (commit
//! a6431708cad39ba098db32811d8bea8b8b235eeb), crates `cgka-traits`,
//! `cgka-engine` (and its re-export of OpenMLS `Ciphersuite`, OpenMLS rev
//! d8f4c85cd43e8ee62723e4ba1d28ec618dd90562) and `transport-nostr-peeler`.
//!
//! Rules for this file:
//! - every supported case is decided by an MDK (or MDK-pinned OpenMLS) public
//!   function; the adapter only translates the case input into the argument
//!   that function takes (hex -> bytes, a URL -> the component's wire bytes)
//!   and translates MDK's `Ok`/`Err`/value back into the corpus outcome word;
//! - no protocol rule is re-implemented here;
//! - a case whose input is a pre-evaluated fact (booleans describing a
//!   behaviour) rather than data, or whose MDK entry point is private or lives
//!   in a crate that does not build offline, is rejected fail-closed (exit 3)
//!   with an `unsupported feature:` diagnostic; a non-obligation domain is
//!   rejected with exit 2 and `unsupported scenario domain:`.
//!
//! On success the adapter prints one schema-2.0 trace on stdout and one
//! `mdk-entry: <path>` line on stderr naming the MDK function that decided.

use std::collections::BTreeMap;
use std::env;
use std::fs;
use std::process;

use cgka_traits::app_components as ac;
use serde_json::Value;
use sha2::{Digest, Sha256};

const ADAPTER_ID: &str = "mdk-engine";
const ADAPTER_VERSION: &str = "1.0.0";
const IMPLEMENTATION_COMMIT: &str = "a6431708cad39ba098db32811d8bea8b8b235eeb";
const IMPLEMENTATION_TREE_DIGEST: &str = "git-tree:mdk@a6431708cad39ba098db32811d8bea8b8b235eeb";
const SPEC_COMMIT: &str = "2f213a42850c";
const MODEL_REVISION: &str = "formal-verification-spec-v2";

/// Placeholder 32-byte hex author used only as envelope scaffolding where an
/// MDK constructor needs a pubkey the case does not test.
const SCAFFOLD_PUBKEY: &str = "0000000000000000000000000000000000000000000000000000000000000001";

struct Decision {
    outcome: String,
    entry: &'static str,
    detail: String,
}

enum Eval {
    Decided(Decision),
    Unsupported(String),
}

fn decided(outcome: &str, entry: &'static str, detail: impl Into<String>) -> Eval {
    Eval::Decided(Decision { outcome: outcome.to_owned(), entry, detail: detail.into() })
}

fn unsupported(reason: impl Into<String>) -> Eval {
    Eval::Unsupported(reason.into())
}

fn accept_if(ok: bool) -> &'static str {
    if ok { "accept" } else { "reject" }
}

fn fail(code: i32, msg: &str) -> ! {
    eprintln!("{msg}");
    process::exit(code);
}

// ---------------------------------------------------------------- input helpers

fn get<'a>(input: &'a Value, key: &str) -> Option<&'a Value> {
    input.as_object().and_then(|o| o.get(key))
}

fn get_str<'a>(input: &'a Value, key: &str) -> Option<&'a str> {
    get(input, key).and_then(Value::as_str)
}

fn hex_bytes(input: &Value, key: &str) -> Result<Vec<u8>, String> {
    let s = get_str(input, key).ok_or_else(|| format!("input field {key} missing or not a string"))?;
    hex::decode(s).map_err(|e| format!("input field {key} is not hex: {e}"))
}

fn u16_code(s: &str) -> Option<u16> {
    let h = s.strip_prefix("0x")?;
    u16::from_str_radix(h, 16).ok()
}

fn tags_of(input: &Value) -> Result<Vec<Vec<String>>, String> {
    let arr = get(input, "tags").and_then(Value::as_array).ok_or("input field tags missing")?;
    arr.iter()
        .map(|t| {
            t.as_array()
                .ok_or("tag is not an array".to_owned())?
                .iter()
                .map(|x| x.as_str().map(str::to_owned).ok_or("tag element is not a string".to_owned()))
                .collect()
        })
        .collect()
}

/// QUIC-varint length prefix + bytes, using MDK's own varint encoder.
fn var_bytes(bytes: &[u8], out: &mut Vec<u8>) {
    ac::encode_quic_varint(bytes.len() as u64, out).expect("length fits in a QUIC varint");
    out.extend_from_slice(bytes);
}

// ---------------------------------------------------------------- MDK calls

fn eval_rule(rule: &str, input: &Value) -> Eval {
    match rule {
        // foundation/canonical-encoding.md L69: QUIC length prefixes.
        "quic_varint" => {
            let b = match hex_bytes(input, "bytes_hex") {
                Ok(b) => b,
                Err(e) => return unsupported(e),
            };
            // The case's bytes are one complete length prefix: MDK must decode
            // it and consume every byte.
            match ac::decode_quic_varint(&b) {
                Ok((_, width)) if width == b.len() => decided("accept", "cgka_traits::app_components::decode_quic_varint", "ok"),
                Ok((_, width)) => decided("reject", "cgka_traits::app_components::decode_quic_varint",
                                          format!("decoded width {width} of {} input bytes", b.len())),
                Err(e) => decided("reject", "cgka_traits::app_components::decode_quic_varint", e),
            }
        }
        // group-lifecycle-v1.md L22-23: lifecycle component state bytes.
        "lifecycle_state" => {
            let b = match hex_bytes(input, "hex") {
                Ok(b) => b,
                Err(e) => return unsupported(e),
            };
            match ac::decode_group_lifecycle_v1(&b) {
                Ok(_) => decided("accept", "cgka_traits::app_components::decode_group_lifecycle_v1", "ok"),
                Err(e) => decided("reject", "cgka_traits::app_components::decode_group_lifecycle_v1", e),
            }
        }
        // app-components README L403: a ComponentsList with duplicate ids.
        "component_duplicate_ids" => {
            let ids = match get(input, "ids").and_then(Value::as_array) {
                Some(a) => a,
                None => return unsupported("input field ids missing"),
            };
            let mut body = Vec::new();
            for id in ids {
                match id.as_str().and_then(u16_code) {
                    Some(v) => body.extend_from_slice(&v.to_be_bytes()),
                    None => return unsupported("component id is not a 0xNNNN code"),
                }
            }
            let mut wire = Vec::new();
            var_bytes(&body, &mut wire);
            match ac::decode_components_list(&wire) {
                Ok(_) => decided("accept", "cgka_traits::app_components::decode_components_list", "ok"),
                Err(e) => decided("reject", "cgka_traits::app_components::decode_components_list", e),
            }
        }
        // group-avatar-url-v1.md L54: URL carried in component state.
        "avatar_url" => {
            let url = match get_str(input, "url") {
                Some(u) => u,
                None => return unsupported("input field url missing"),
            };
            // Component bytes: url<V> dim<V> thumbhash<V> with empty hints.
            // MDK's decoder re-normalizes the URL itself, so the case's
            // `serializer_output` fact is not consulted.
            let mut wire = Vec::new();
            var_bytes(url.as_bytes(), &mut wire);
            var_bytes(&[], &mut wire);
            var_bytes(&[], &mut wire);
            match ac::decode_group_avatar_url_v1(&wire) {
                Ok(_) => decided("accept", "cgka_traits::app_components::decode_group_avatar_url_v1", "ok"),
                Err(e) => decided("reject", "cgka_traits::app_components::decode_group_avatar_url_v1", e),
            }
        }
        // group-encrypted-media-v2.md L82: default blob endpoint URL in state.
        "endpoint_url" => {
            let url = match get_str(input, "url") {
                Some(u) => u,
                None => return unsupported("input field url missing"),
            };
            let wire = encrypted_media_v2_state(ac::ENCRYPTED_MEDIA_FORMAT_V2, url);
            match ac::decode_encrypted_media_policy_v2(&wire) {
                Ok(_) => decided("accept", "cgka_traits::app_components::decode_encrypted_media_policy_v2", "ok"),
                Err(e) => decided("reject", "cgka_traits::app_components::decode_encrypted_media_policy_v2", e),
            }
        }
        // group-encrypted-media-v2.md L37: media_format of component 0x800b.
        "media_format" => {
            let cid = get_str(input, "component_id").and_then(u16_code);
            if cid != Some(ac::GROUP_ENCRYPTED_MEDIA_V2_COMPONENT_ID) {
                return unsupported("only component 0x800b (encrypted-media-v2) has a decoder to drive");
            }
            let fmt = match get_str(input, "media_format") {
                Some(f) => f,
                None => return unsupported("input field media_format missing"),
            };
            let wire = encrypted_media_v2_state(fmt, "https://blossom.example.org/");
            match ac::decode_encrypted_media_policy_v2(&wire) {
                Ok(_) => decided("accept", "cgka_traits::app_components::decode_encrypted_media_policy_v2", "ok"),
                Err(e) => decided("reject", "cgka_traits::app_components::decode_encrypted_media_policy_v2", e),
            }
        }
        // transports/nostr.md L49: relay URL profile.
        "relay_url" => {
            let url = match get_str(input, "url") {
                Some(u) => u,
                None => return unsupported("input field url missing"),
            };
            match ac::validate_nostr_relay_url(url) {
                Ok(()) => decided("accept", "cgka_traits::app_components::validate_nostr_relay_url", "ok"),
                Err(e) => decided("reject", "cgka_traits::app_components::validate_nostr_relay_url", e),
            }
        }
        // features/encrypted-media.md L82-83: media type canonicalization.
        "media_type" => {
            let raw = match hex_bytes(input, "raw_hex") {
                Ok(b) => b,
                Err(e) => return unsupported(e),
            };
            let Ok(raw) = String::from_utf8(raw) else {
                return unsupported("raw media type bytes are not UTF-8; MDK's canonicalizer takes &str");
            };
            let entry = "cgka_traits::app_components::canonicalize_marmot_media_type";
            match ac::canonicalize_marmot_media_type(&raw) {
                Err(e) => decided("reject", entry, e),
                Ok(canon) => {
                    if get(input, "stored_hex").is_some_and(|v| !v.is_null()) {
                        match hex_bytes(input, "stored_hex") {
                            Ok(stored) => decided(accept_if(stored == canon.as_bytes()), entry,
                                                  "compared stored bytes with MDK canonical form"),
                            Err(e) => unsupported(e),
                        }
                    } else if get(input, "expect_canonical_hex").is_some_and(|v| !v.is_null()) {
                        match hex_bytes(input, "expect_canonical_hex") {
                            Ok(exp) => decided(accept_if(exp == canon.as_bytes()), entry,
                                               "compared expected canonical bytes with MDK output"),
                            Err(e) => unsupported(e),
                        }
                    } else {
                        decided("accept", entry, "ok")
                    }
                }
            }
        }
        // group-blossom-image-v1.md L116-117: stored media type must be canonical.
        // MDK's decode_group_blossom_image_v1 applies exactly
        // `canonicalize_marmot_media_type(m) == m`; the adapter calls the
        // canonicalizer directly so no key/hash placeholders are invented.
        "blossom_media_type" => {
            let raw = match hex_bytes(input, "hex") {
                Ok(b) => b,
                Err(e) => return unsupported(e),
            };
            let Ok(raw) = String::from_utf8(raw) else {
                return unsupported("media type bytes are not UTF-8; MDK's canonicalizer takes &str");
            };
            let entry = "cgka_traits::app_components::canonicalize_marmot_media_type";
            match ac::canonicalize_marmot_media_type(&raw) {
                Ok(canon) => decided(accept_if(canon == raw), entry, "stored value compared with MDK canonical form"),
                Err(e) => decided("reject", entry, e),
            }
        }
        // message-retention-v1.md L43-44: expiry = created_at + secs, checked.
        "json_exact_sum" => {
            if get_str(input, "mode") != Some("checked") {
                return unsupported("mode describes an implementation strategy (wrap/inexact), a pre-evaluated fact; only mode=checked carries data");
            }
            let (Some(created_at), Some(secs)) = (get(input, "created_at").and_then(Value::as_u64),
                                                  get(input, "secs").and_then(Value::as_u64)) else {
                return unsupported("created_at/secs not unsigned 64-bit integers");
            };
            let d = cgka_traits::app_event::AppMessageRetentionDecision::new(created_at, secs);
            let out = if d.expires_at.is_some() { "include" } else { "omit" };
            decided(out, "cgka_traits::app_event::AppMessageRetentionDecision::new", format!("expires_at={:?}", d.expires_at))
        }
        // foundation/application-messages.md L37-39: NIP-01 id of the inner event.
        "nip01_id" => {
            let mut obj = serde_json::Map::new();
            for k in ["id", "pubkey", "created_at", "kind", "tags", "content"] {
                match get(input, k) {
                    Some(v) => {
                        obj.insert(k.to_owned(), v.clone());
                    }
                    None => return unsupported(format!("input field {k} missing")),
                }
            }
            let bytes = serde_json::to_vec(&Value::Object(obj)).expect("serialize event");
            match cgka_traits::app_event::MarmotAppEvent::decode(&bytes) {
                Ok(_) => decided("accept", "cgka_traits::app_event::MarmotAppEvent::decode", "ok"),
                Err(e) => decided("reject", "cgka_traits::app_event::MarmotAppEvent::decode", e.to_string()),
            }
        }
        // foundation/application-messages.md L70-72: pubkey == MLS sender.
        "pubkey_auth" => {
            if get(input, "authenticated").and_then(Value::as_bool) != Some(true) {
                return unsupported("authenticated=false is a pre-evaluated fact about MLS sender authentication; no data to feed");
            }
            let (Some(pk), Some(sender)) = (get_str(input, "pubkey_hex"), get_str(input, "sender_hex")) else {
                return unsupported("pubkey_hex/sender_hex missing");
            };
            // The MLS-authenticated sender is the raw 32-byte leaf identity
            // (application-messages.md L70-72). MDK's only caller,
            // cgka-engine app_payload.rs validate_app_payload_for_sender
            // (pub(crate)), passes `hex::encode(sender_bytes)`; the adapter
            // builds the same argument from the case's sender bytes.
            let sender_bytes = match hex::decode(sender) {
                Ok(b) if b.len() == 32 => b,
                _ => return unsupported("sender_hex does not encode a 32-byte identity"),
            };
            let sender_arg = hex::encode(sender_bytes);
            let ev = cgka_traits::app_event::MarmotAppEvent::new(pk, 1, 9, Vec::new(), "");
            match ev.validate_sender(&sender_arg) {
                Ok(()) => decided("accept", "cgka_traits::app_event::MarmotAppEvent::validate_sender", "ok"),
                Err(e) => decided("reject", "cgka_traits::app_event::MarmotAppEvent::validate_sender", e.to_string()),
            }
        }
        // foundation/application-messages.md L212: kind-1210 `system` tag.
        "system_tag" => {
            let tags = match tags_of(input) {
                Ok(t) => t,
                Err(e) => return unsupported(e),
            };
            let ev = cgka_traits::app_event::MarmotAppEvent::new(
                SCAFFOLD_PUBKEY, 1, cgka_traits::app_event::MARMOT_APP_EVENT_KIND_GROUP_SYSTEM, tags, "");
            let present = ev.first_tag_value(cgka_traits::app_event::GROUP_SYSTEM_TYPE_TAG).is_some();
            decided(if present { "present" } else { "missing" },
                    "cgka_traits::app_event::MarmotAppEvent::first_tag_value(GROUP_SYSTEM_TYPE_TAG)", "ok")
        }
        // transports/nostr.md L390: outer event tag shapes (receiver side).
        "nostr_tags" => {
            let kind = get(input, "kind").and_then(Value::as_u64).unwrap_or(0);
            let role = get_str(input, "role").unwrap_or("sender");
            let receiver_kind = kind == transport_nostr_peeler::KIND_MARMOT_GROUP_MESSAGE
                || kind == transport_nostr_peeler::KIND_NIP59_GIFT_WRAP;
            if !(receiver_kind && role == "receiver") {
                return unsupported(format!(
                    "kind {kind} role {role}: only receiver-side kind 445/1059 tag validation is public in a crate that builds offline \
                     (transport_nostr_peeler::NostrTransportEvent::to_transport_message); kind 442/444/30443 and sender-side checks live in \
                     transport-nostr / marmot-app, which do not build offline, or in private functions"));
            }
            let tags = match tags_of(input) {
                Ok(t) => t,
                Err(e) => return unsupported(e),
            };
            let ev = transport_nostr_peeler::NostrTransportEvent::new_unsigned_at(
                SCAFFOLD_PUBKEY.to_owned(), kind, tags, String::new(), 1);
            match ev.to_transport_message() {
                Ok(_) => decided("accept", "transport_nostr_peeler::NostrTransportEvent::to_transport_message", "ok"),
                Err(e) => decided("reject", "transport_nostr_peeler::NostrTransportEvent::to_transport_message", e.to_string()),
            }
        }
        // foundation/registries.md L87: ciphersuite table (scheme, Nh, hash).
        "mls_ciphersuite_table" => match suite_of(input) {
            Err(e) => unsupported(e),
            Ok(None) => decided("unregistered", "cgka_engine::Ciphersuite::try_from(u16) (OpenMLS)", "unknown suite"),
            Ok(Some(cs)) => {
                let scheme = cs.signature_algorithm() as u16;
                // OpenMLS HashType variant name -> registry spelling (names only).
                let hash = match format!("{:?}", cs.hash_algorithm()).as_str() {
                    "Sha2_256" => "SHA-256".to_owned(),
                    "Sha2_384" => "SHA-384".to_owned(),
                    "Sha2_512" => "SHA-512".to_owned(),
                    other => other.to_owned(),
                };
                decided(&format!("0x{scheme:04x}:{}:{hash}", cs.hash_length()),
                        "cgka_engine::Ciphersuite::{signature_algorithm,hash_length,hash_algorithm} (OpenMLS)", "ok")
            }
        },
        // foundation/mls-protocol.md L40-41: KeyPackageRef length = Nh.
        "mls_ref_length" => match suite_of(input) {
            Err(e) => unsupported(e),
            Ok(None) => decided("reject", "cgka_engine::Ciphersuite::try_from(u16) (OpenMLS)", "unknown suite"),
            Ok(Some(cs)) => {
                let n = get(input, "ref_len").and_then(Value::as_u64).unwrap_or(u64::MAX);
                decided(accept_if(n == cs.hash_length() as u64), "cgka_engine::Ciphersuite::hash_length (OpenMLS)",
                        format!("Nh={}", cs.hash_length()))
            }
        },
        // account-identity-proof-v2.md L68-69: signature scheme matches suite.
        "identity_scheme_valid" => match suite_of(input) {
            Err(e) => unsupported(e),
            Ok(None) => decided("reject", "cgka_engine::Ciphersuite::try_from(u16) (OpenMLS)", "unknown suite"),
            Ok(Some(cs)) => {
                let Some(scheme) = get_str(input, "scheme").and_then(u16_code) else {
                    return unsupported("scheme is not a 0xNNNN code");
                };
                let expected = cs.signature_algorithm() as u16;
                decided(accept_if(scheme == expected), "cgka_engine::Ciphersuite::signature_algorithm (OpenMLS)",
                        format!("suite scheme 0x{expected:04x}"))
            }
        },
        // foundation/authorization-proofs.md L34-35: envelope created_at range.
        "proof_created_at" => {
            let Some(t) = get(input, "created_at").and_then(Value::as_u64) else {
                return unsupported("created_at is not an unsigned 64-bit integer");
            };
            // 104-byte MarmotAuthorizationProof: signer(32) | created_at(8, BE) | sig(64).
            // Signer and signature are zero placeholders; the case is about created_at.
            let mut wire = vec![0u8; 32];
            wire.extend_from_slice(&t.to_be_bytes());
            wire.extend_from_slice(&[0u8; 64]);
            match ac::decode_marmot_authorization_proof(&wire) {
                Ok(_) => decided("accept", "cgka_traits::app_components::decode_marmot_authorization_proof", "ok"),
                Err(e) => decided("reject", "cgka_traits::app_components::decode_marmot_authorization_proof", e),
            }
        }
        other => unsupported(unsupported_reason(other)),
    }
}


fn suite_of(input: &Value) -> Result<Option<cgka_engine::Ciphersuite>, String> {
    let s = get_str(input, "suite").ok_or("input field suite missing")?;
    let code = u16_code(s).ok_or("suite is not a 0xNNNN code")?;
    Ok(cgka_engine::Ciphersuite::try_from(code).ok())
}

/// encrypted-media-v2 component state: media_format<V>, allowed locator
/// kinds<V>, default endpoints<V> with one blossom-v1 endpoint. Scaffolding
/// values are MDK's own constants.
fn encrypted_media_v2_state(media_format: &str, endpoint_url: &str) -> Vec<u8> {
    let mut kinds = Vec::new();
    var_bytes(ac::BLOSSOM_LOCATOR_KIND_V1.as_bytes(), &mut kinds);
    let mut endpoints = Vec::new();
    var_bytes(ac::BLOSSOM_LOCATOR_KIND_V1.as_bytes(), &mut endpoints);
    var_bytes(endpoint_url.as_bytes(), &mut endpoints);
    let mut wire = Vec::new();
    var_bytes(media_format.as_bytes(), &mut wire);
    var_bytes(&kinds, &mut wire);
    var_bytes(&endpoints, &mut wire);
    wire
}

/// Stable reasons for rules this adapter cannot drive through MDK.
fn unsupported_reason(rule: &str) -> String {
    const PRE_EVALUATED: &[&str] = &[
        "canonical_bytes", "no_repair", "text_compare", "wire_version", "decode_bounds",
        "consume_exact", "vector_items", "preimage_boundary", "unknown_bytes",
        "component_format_constant", "component_8008", "identity_key_length",
        "identity_published", "kind1200_send", "endpoint_order", "list_order",
        "preserve_exact", "json_null", "media_reference", "blurhash", "payload_sig",
        "proof_published", "authority_kinds", "signed_field_match", "newer_proof_fallback",
        "delivery_address", "secondary_slot_capability", "slot_source", "mls_capabilities",
        "mls_exporter_separation", "mls_handshake_confidential", "retired_kind",
        "kind_not_published", "registry_carrier", "policy_version",
        "group_id_private", "nostr_created_at", "nostr_mpw_payload", "nostr_device_metadata",
        "nostr_wire_size", "nostr_welcome_rumor",
        "nostr_expiration", "nostr_metadata_leak", "nip44_extended", "nostr_pairing_rumor",
        "nostr_encoding_tag", "nostr_validation", "agents_session_name",
    ];
    const PRIVATE: &[(&str, &str)] = &[
        ("component_dictionary", "component-dictionary placement/originator checks are pub(crate) in cgka-engine app_components.rs (validate_app_component_update, forbidden_safe_aad_component, reject_never_required_*) and need an OpenMLS group"),
        ("component_required_ids", "required-components checks are pub(crate) in cgka-engine app_components.rs (reject_never_required_app_components)"),
        ("identity_proof_tags", "account-identity-proof v2 event construction/validation is private in cgka-engine account_identity_proof.rs"),
        ("lifetime", "KeyPackage lifetime bound is a private const (KEY_PACKAGE_LIFETIME_SECS) in cgka-engine key_package.rs"),
        ("nostr_ref_tag", "ref_hex is a pre-computed KeyPackageRef; MDK computes the ref from KeyPackage bytes (cgka-engine key_package.rs key_package_ref is pub(crate)) and the case supplies no KeyPackage"),
        ("nostr_app_components", "v3_capable is a pre-evaluated fact, and the kind-30443 app_components tag builder/validator lives in transport-nostr / marmot-app"),
        ("d_tag_exact", "derived_from_component_name is a pre-evaluated fact; the proof event d-tag is built privately in cgka-engine account_identity_proof.rs"),
        ("agents_size_limit", "MDK only defines the constant cgka_traits::agent_events::AGENT_EVENT_MAX_BYTES; the size check is enforced in marmot-app (messages/intents.rs), which does not build offline"),
        ("mls_suite_support", "no MDK API states required/recommended/unregistered status; mapping DEFAULT_CIPHERSUITE/known_secondary_ciphersuite_ids to those words would be an adapter-side rule"),
    ];
    const NOT_OFFLINE: &[(&str, &str)] = &[
        ("nostr_ratchet_ref", "ratchet_tree tag parsing lives in transport-nostr / the private welcome peel path; transport-nostr does not build offline and cgka_traits::RatchetTreeReference::validate takes already-typed fields, so lowercase-hex and integer-width checks would be done by the adapter"),
        ("relay_url_style", "relay URL canonical-form classification is not exposed by a crate that builds offline"),
        ("nostr_r_marker", "relay-list r-tag marker parsing is in marmot-app (pub(crate) relay_repair::parse_relay_tag) and nostr-directory, which do not build offline"),
        ("nostr_pq_welcome", "transport-nostr-peeler exposes only the MarmotPqWelcomeV1 sealer/length helpers; the decoder runs inside the private peel path and needs HPKE keys"),
        ("nostr_content", "kind-445/444/442 content decoding runs inside NostrMlsPeeler peel paths that need group exporter or HPKE keys; there is no public decoder for the raw content"),
    ];
    const NO_ENTRY: &[(&str, &str)] = &[
        ("text_field", "no public MDK filename/text-field profile validator was found"),
        ("json_number", "no public MDK strict JSON-number validator for agents-in-chats fields was found"),
        ("json_duplicate", "the case's raw JSON is not an MDK payload type; MDK rejects duplicate keys only through serde derive on its own structs, so feeding arbitrary objects would not exercise the obligation"),
        ("kind9_stream_tags", "no public MDK kind-9 stream-tag validator was found"),
        ("agents_1201_e", "case supplies only e/E tags, not a complete kind-1201 agent item; cgka_traits::agent_events::validate_agent_item_tags needs the full item and 64-hex ids, so the case cannot be fed without inventing an item"),
    ];
    if PRE_EVALUATED.contains(&rule) {
        return format!("rule {rule}: case input is a pre-evaluated fact (booleans/labels describing a behaviour), not data an implementation can process");
    }
    for (r, why) in PRIVATE.iter().chain(NOT_OFFLINE).chain(NO_ENTRY) {
        if *r == rule {
            return format!("rule {rule}: {why}");
        }
    }
    format!("rule {rule}: no MDK entry point mapped")
}

// ---------------------------------------------------------------- trace output

fn sha256_hex(bytes: &[u8]) -> String {
    hex::encode(Sha256::digest(bytes))
}

/// Canonical JSON identical to Python's
/// `json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=True)`.
fn canon(v: &Value, out: &mut String) {
    match v {
        Value::Null => out.push_str("null"),
        Value::Bool(b) => out.push_str(if *b { "true" } else { "false" }),
        Value::Number(n) => out.push_str(&n.to_string()),
        Value::String(s) => canon_str(s, out),
        Value::Array(a) => {
            out.push('[');
            for (i, x) in a.iter().enumerate() {
                if i > 0 {
                    out.push(',');
                }
                canon(x, out);
            }
            out.push(']');
        }
        Value::Object(o) => {
            let sorted: BTreeMap<&String, &Value> = o.iter().collect();
            out.push('{');
            for (i, (k, x)) in sorted.into_iter().enumerate() {
                if i > 0 {
                    out.push(',');
                }
                canon_str(k, out);
                out.push(':');
                canon(x, out);
            }
            out.push('}');
        }
    }
}

fn canon_str(s: &str, out: &mut String) {
    out.push('"');
    for c in s.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            '\u{8}' => out.push_str("\\b"),
            '\u{c}' => out.push_str("\\f"),
            c if (c as u32) < 0x20 || (c as u32) > 0x7e => {
                let mut buf = [0u16; 2];
                for unit in c.encode_utf16(&mut buf) {
                    out.push_str(&format!("\\u{:04x}", unit));
                }
            }
            c => out.push(c),
        }
    }
    out.push('"');
}

fn canon_string(v: &Value) -> String {
    let mut s = String::new();
    canon(v, &mut s);
    s
}

fn emit_trace(scenario_id: &str, seed: i64, family: &str, rule: &str, obligation_id: &str,
              input: &Value, outcome: &str) -> String {
    use serde_json::json;
    let toolchain_digest = sha256_hex(b"\"toolchain:hermetic-descriptor-v2\"");
    let empty_digest = sha256_hex(b"{}");
    let null_digest = sha256_hex(b"null");
    let event_rec = json!({"outcome": outcome, "rule": rule, "type": "obligation_case"});
    let projection = json!({
        "canonical": {"admins": [], "epoch": 0, "lifecycle": "Stable", "members": [],
                      "selected_branch": null, "state_id": "obligation_case"},
        "deferred": [], "delivered": [], "dispositions": {"case": outcome},
        "domain": "obligation_case", "domain_events": [event_rec.clone()],
        "events": [event_rec.clone()], "invalidated": [], "stale": []
    });
    let proj_digest = sha256_hex(canon_string(&projection).as_bytes());
    let run_payload = json!({
        "adapter_id": ADAPTER_ID, "adapter_version": ADAPTER_VERSION,
        "implementation_commit": IMPLEMENTATION_COMMIT, "model_revision": MODEL_REVISION,
        "scenario_id": scenario_id, "scenario_seed": seed, "spec_commit": SPEC_COMMIT,
        "toolchain_digest": toolchain_digest
    });
    let run_id = format!("run-{}", &sha256_hex(canon_string(&run_payload).as_bytes())[..24]);
    let observations = json!({
        "canonical_epoch": 0, "canonical_state_projection_digest": proj_digest,
        "deferred": [], "delivered": [], "dispositions": {"case": outcome},
        "event_records": [event_rec], "invalidated": [],
        "membership_admin_lifecycle_projection": {"admins": [], "lifecycle": "Stable", "members": []},
        "selected_branch_digest": null_digest, "stale": []
    });
    let event = json!({
        "action_name": "obligation_case", "nondeterminism_choices": {},
        "observation_status": "observed", "observations": observations,
        "post_state_digest": proj_digest, "pre_state_digest": empty_digest,
        "refusal_category": null,
        "semantic_inputs": {"family": family, "input": input, "obligation_id": obligation_id, "rule": rule},
        "step_index": 0
    });
    let final_state = json!({
        "canonical_projection": projection, "deferred": [], "delivered": [],
        "dispositions": {"case": outcome}, "invalidated": [], "stale": [],
        "state_digest": proj_digest, "unobserved_fields": [], "unreported": []
    });
    let header = json!({
        "adapter_id": ADAPTER_ID, "adapter_version": ADAPTER_VERSION,
        "implementation_commit": IMPLEMENTATION_COMMIT,
        "implementation_tree_digest": IMPLEMENTATION_TREE_DIGEST,
        "model_revision": MODEL_REVISION,
        "redaction_flags": {"identities_pseudonymized": true, "keys_and_signatures_redacted": true,
                            "live_ingestion": false, "payload_plaintext_redacted": true,
                            "synthetic_only": true},
        "run_id": run_id, "scenario_id": scenario_id, "scenario_seed": seed,
        "spec_commit": SPEC_COMMIT, "supported_features": ["obligation_cases"],
        "toolchain_digest": toolchain_digest, "unsupported_observations": []
    });
    canon_string(&json!({"events": [event], "final_state": final_state, "header": header,
                         "schema_version": "2.0"}))
}

fn main() {
    let args: Vec<String> = env::args().collect();
    let mut scenario_file = String::new();
    let mut scenario_id = String::new();
    let mut seed: i64 = 0;
    let mut i = 1;
    while i < args.len() {
        match args[i].as_str() {
            "--scenario-file" => {
                i += 1;
                scenario_file = args.get(i).cloned().unwrap_or_default();
            }
            "--scenario-id" => {
                i += 1;
                scenario_id = args.get(i).cloned().unwrap_or_default();
            }
            "--seed" => {
                i += 1;
                seed = args.get(i).and_then(|s| s.parse().ok()).unwrap_or_else(|| fail(2, "--seed must be an integer"));
            }
            other => fail(2, &format!("unknown argument: {other}")),
        }
        i += 1;
    }
    if scenario_file.is_empty() || scenario_id.is_empty() {
        fail(2, "--scenario-file and --scenario-id are required");
    }
    let text = fs::read_to_string(&scenario_file).unwrap_or_else(|e| fail(2, &format!("cannot read scenario file: {e}")));
    let doc: Value = serde_json::from_str(&text).unwrap_or_else(|e| fail(2, &format!("invalid scenario JSON: {e}")));
    let domain = get_str(&doc, "domain").unwrap_or("<none>");
    if domain != "obligation_case" {
        fail(2, &format!(
            "unsupported scenario domain: {domain}: mdk-engine drives obligation_case only; cgka-engine's public \
             convergence::select_canonical_branch and canonicalization::canonicalize take materialized candidates \
             and peeled messages in MDK's own types, and mapping the corpus's abstract base scenarios (canonical-suffix \
             candidate construction, message kinds and disposition vocabulary) onto them would be adapter-side rule code"));
    }
    let rule = get_str(&doc, "rule").unwrap_or("").to_owned();
    let family = get_str(&doc, "family").unwrap_or("").to_owned();
    let obligation_id = get_str(&doc, "obligation_id").unwrap_or("").to_owned();
    let input = get(&doc, "input").cloned().unwrap_or(Value::Object(Default::default()));
    match eval_rule(&rule, &input) {
        Eval::Unsupported(reason) => fail(3, &format!("unsupported feature: {reason}")),
        Eval::Decided(d) => {
            eprintln!("mdk-entry: {}", d.entry);
            eprintln!("mdk-detail: {}", d.detail.replace('\n', " "));
            println!("{}", emit_trace(&scenario_id, seed, &family, &rule, &obligation_id, &input, &d.outcome));
        }
    }
}
