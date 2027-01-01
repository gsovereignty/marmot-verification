//! Standalone Rust port of the repository's obligation-case rules (schema 2.0).
//! NOT an implementation adapter: it exercises no Marmot implementation.
//!
//! Derived from the zero-dependency adapter at mdk/formal/adapter/src/main.rs
//! (local MDK commit a6431708cad3) and extended to the neutral trace contract
//! version 2.0. It imports no MDK crate types and no Quint Connect types; it is
//! a standalone contract adapter, not a wrapper around MDK internals.
//! Supported scenario domain: obligation_case (structured upstream rule inputs).
mod json;
mod rules;

use json::*;
use std::env;
use std::fs;
use std::process;

const ADAPTER_ID: &str = "rule-port-rust";
const ADAPTER_VERSION: &str = "2.0.0";
const IMPLEMENTATION_COMMIT: &str = "no-implementation";
const SPEC_COMMIT: &str = "2f213a42850c";
const MODEL_REVISION: &str = "formal-verification-spec-v2";

fn fail(msg: &str) -> ! {
    eprintln!("{}", msg);
    process::exit(2);
}

fn main() {
    let args: Vec<String> = env::args().collect();
    let mut scenario_file = String::new();
    let mut scenario_id = String::new();
    let mut seed: i128 = 0;
    let mut idx = 1;
    while idx < args.len() {
        match args[idx].as_str() {
            "--scenario-file" => { idx += 1; if idx < args.len() { scenario_file = args[idx].clone(); } }
            "--scenario-id" => { idx += 1; if idx < args.len() { scenario_id = args[idx].clone(); } }
            "--seed" => { idx += 1; if idx < args.len() { seed = args[idx].parse().unwrap_or(0); } }
            other => fail(&format!("unknown argument: {}", other)),
        }
        idx += 1;
    }
    if scenario_file.is_empty() || scenario_id.is_empty() {
        fail("--scenario-file and --scenario-id are required");
    }
    let text = match fs::read_to_string(&scenario_file) {
        Ok(t) => t,
        Err(e) => fail(&format!("cannot read scenario file: {}", e)),
    };
    let (doc, _) = match parse_json(&text) {
        Ok(x) => x,
        Err(e) => fail(&format!("invalid scenario JSON: {}", e)),
    };
    if doc.str_or("domain", "") != "obligation_case" {
        fail("unsupported scenario domain: adapter supports obligation_case only");
    }
    let rule = doc.str_or("rule", "");
    let obligation_id = doc.str_or("obligation_id", "");
    let family = doc.str_or("family", "");
    let input = match doc.get("input") { Some(J::Obj(_)) => doc.get("input").unwrap().clone(), _ => J::Obj(Vec::new()) };
    let outcome = match rules::eval_rule(&rule, &input) {
        Some(o) => o,
        None => fail(&format!("unsupported rule: {}", rule)),
    };
    let toolchain_digest = sha256(b"\"toolchain:hermetic-descriptor-v2\"");
    let empty_digest = sha256(b"{}");
    let null_digest = sha256(b"null");
    let rule_e = py_escape(&rule);
    let outcome_e = py_escape(&outcome);
    let event_rec = format!("{{\"outcome\":\"{}\",\"rule\":\"{}\",\"type\":\"obligation_case\"}}", outcome_e, rule_e);
    let projection = format!(
        "{{\"canonical\":{{\"admins\":[],\"epoch\":0,\"lifecycle\":\"Stable\",\"members\":[],\"selected_branch\":null,\"state_id\":\"obligation_case\"}},\"deferred\":[],\"delivered\":[],\"dispositions\":{{\"case\":\"{}\"}},\"domain\":\"obligation_case\",\"domain_events\":[{}],\"events\":[{}],\"invalidated\":[],\"stale\":[]}}",
        outcome_e, event_rec, event_rec);
    let proj_digest = sha256(projection.as_bytes());
    // Canonical run_id payload (sorted keys, compact).
    let run_payload = format!(
        "{{\"adapter_id\":\"{}\",\"adapter_version\":\"{}\",\"implementation_commit\":\"{}\",\"model_revision\":\"{}\",\"scenario_id\":\"{}\",\"scenario_seed\":{},\"spec_commit\":\"{}\",\"toolchain_digest\":\"{}\"}}",
        py_escape(ADAPTER_ID), py_escape(ADAPTER_VERSION), py_escape(IMPLEMENTATION_COMMIT),
        py_escape(MODEL_REVISION), py_escape(&scenario_id), seed, py_escape(SPEC_COMMIT), toolchain_digest);
    let run_id = format!("run-{}", &sha256(run_payload.as_bytes())[..24]);
    let mut input_json = String::new();
    emit_compact(&input, &mut input_json);
    let semantic_inputs = format!(
        "{{\"family\":\"{}\",\"input\":{},\"obligation_id\":\"{}\",\"rule\":\"{}\"}}",
        py_escape(&family), input_json, py_escape(&obligation_id), rule_e);
    let observations = format!(
        "{{\"canonical_epoch\":0,\"canonical_state_projection_digest\":\"{}\",\"deferred\":[],\"delivered\":[],\"dispositions\":{{\"case\":\"{}\"}},\"event_records\":[{}],\"invalidated\":[],\"membership_admin_lifecycle_projection\":{{\"admins\":[],\"lifecycle\":\"Stable\",\"members\":[]}},\"selected_branch_digest\":\"{}\",\"stale\":[]}}",
        proj_digest, outcome_e, event_rec, null_digest);
    let event = format!(
        "{{\"action_name\":\"obligation_case\",\"nondeterminism_choices\":{{}},\"observation_status\":\"observed\",\"observations\":{},\"post_state_digest\":\"{}\",\"pre_state_digest\":\"{}\",\"refusal_category\":null,\"semantic_inputs\":{},\"step_index\":0}}",
        observations, proj_digest, empty_digest, semantic_inputs);
    let final_state = format!(
        "{{\"canonical_projection\":{},\"deferred\":[],\"delivered\":[],\"dispositions\":{{\"case\":\"{}\"}},\"invalidated\":[],\"stale\":[],\"state_digest\":\"{}\",\"unobserved_fields\":[],\"unreported\":[]}}",
        projection, outcome_e, proj_digest);
    let header = format!(
        "{{\"adapter_id\":\"{}\",\"adapter_version\":\"{}\",\"implementation_commit\":\"{}\",\"implementation_tree_digest\":\"not-applicable:mdk-standalone-adapter\",\"model_revision\":\"{}\",\"redaction_flags\":{{\"identities_pseudonymized\":true,\"keys_and_signatures_redacted\":true,\"live_ingestion\":false,\"payload_plaintext_redacted\":true,\"synthetic_only\":true}},\"run_id\":\"{}\",\"scenario_id\":\"{}\",\"scenario_seed\":{},\"spec_commit\":\"{}\",\"supported_features\":[\"obligation_cases\"],\"toolchain_digest\":\"{}\",\"unsupported_observations\":[]}}",
        py_escape(ADAPTER_ID), py_escape(ADAPTER_VERSION), py_escape(IMPLEMENTATION_COMMIT),
        py_escape(MODEL_REVISION), py_escape(&run_id), py_escape(&scenario_id), seed,
        py_escape(SPEC_COMMIT), toolchain_digest);
    println!("{{\"events\":[{}],\"final_state\":{},\"header\":{},\"schema_version\":\"2.0\"}}", event, final_state, header);
}
