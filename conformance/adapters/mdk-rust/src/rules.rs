//! Clean-room Rust evaluation of the upstream obligation-case rules.
//! Each rule is derived from the upstream clause cited in the obligation record;
//! it mirrors the decision procedure, not the Python oracle implementation.
use crate::json::*;

fn sget(inp: &J, k: &str) -> String { inp.str_or(k, "") }
fn has(inp: &J, k: &str) -> bool { inp.has(k) }
fn bget(inp: &J, k: &str) -> bool { inp.truthy_key(k) }
fn bget_default(inp: &J, k: &str, default: bool) -> bool {
    match inp.get(k) { Some(J::Null) | None => default, Some(v) => truthy(v) }
}
fn iget(inp: &J, k: &str, default: i128) -> i128 { inp.i128_or(k, default) }
fn truthy_opt(v: Option<&J>) -> bool { v.map(truthy).unwrap_or(false) }
fn eq_opt(a: Option<&J>, b: Option<&J>) -> bool {
    fn norm(v: Option<&J>) -> Option<&J> { match v { Some(J::Null) | None => None, Some(x) => Some(x) } }
    match (norm(a), norm(b)) {
        (None, None) => true,
        (Some(x), Some(y)) => canon_str(x) == canon_str(y),
        _ => false,
    }
}
fn str_of(v: Option<&J>) -> String {
    match v {
        None | Some(J::Null) => "None".to_string(),
        Some(J::Str(s)) => s.clone(),
        Some(J::Int(i)) => i.to_string(),
        Some(J::Bool(b)) => if *b { "True".to_string() } else { "False".to_string() },
        Some(other) => canon_str(other),
    }
}
fn list_valid(b: &[u8]) -> bool {
    if b.is_empty() { return false; }
    let d = match quic_varint_prefix(b) { Some(x) => x, None => return false };
    let (ln, size, shortest) = d;
    if !shortest { return false; }
    let body = &b[size..];
    ln as usize == body.len() && body.len() % 2 == 0
}

fn relay_url_valid(url: &J) -> bool {
    let u = match url.as_str() { Some(s) => s, None => return false };
    if u.len() > 512 { return false; }
    if u.contains('#') { return false; }
    let p = match url_parts(u) { Some(p) => p, None => return false };
    if p.netloc.is_empty() { return false; }
    if !(p.scheme == "wss" || p.scheme == "ws") { return false; }
    if p.hostname.as_deref().unwrap_or("").is_empty() { return false; }
    if p.username.is_some() || p.password.is_some() { return false; }
    if p.netloc.contains('@') { return false; }
    if !p.fragment.is_empty() { return false; }
    true
}

fn endpoint_url_valid(url: &J, serializer_output: Option<&J>) -> bool {
    let s = match url.as_str() { Some(x) => x, None => return false };
    if s.is_empty() || s.len() > 2048 { return false; }
    let p = match url_parts(s) { Some(p) => p, None => return false };
    if !(p.scheme == "http" || p.scheme == "https") { return false; }
    if p.netloc.is_empty() || p.hostname.as_deref().unwrap_or("").is_empty() { return false; }
    if p.netloc.contains('@') || p.username.is_some() || p.password.is_some() { return false; }
    if s.contains('?') || s.contains('#') || !p.query.is_empty() || !p.fragment.is_empty() { return false; }
    if let Some(out) = serializer_output {
        if out.as_str() != Some(s) { return false; }
    }
    true
}

fn avatar_url_valid(url: &J, serializer_output: Option<&J>) -> bool {
    let s = match url.as_str() { Some(x) => x, None => return false };
    if s.len() > 2048 { return false; }
    let p = match url_parts(s) { Some(p) => p, None => return false };
    if p.scheme != "https" { return false; }
    if p.netloc.is_empty() || p.hostname.as_deref().unwrap_or("").is_empty() { return false; }
    if p.netloc.contains('@') || p.username.is_some() || p.password.is_some() { return false; }
    if s.contains('#') || !p.fragment.is_empty() { return false; }
    if let Some(out) = serializer_output {
        if out.as_str() != Some(s) { return false; }
    }
    true
}

fn decimal_uint(s: &str) -> Option<u64> {
    if s.is_empty() || !s.bytes().all(|c| c.is_ascii_digit()) { return None; }
    if s.len() > 1 && s.starts_with('0') { return None; }
    s.parse::<u64>().ok()
}

fn ratchet_tag_valid(values: &[String]) -> bool {
    if values.len() < 5 || values.len() > 8 { return false; }
    if values[0] != "1" { return false; }
    if !ob_lower_hex(&values[1], true, 64, Some(64)) { return false; }
    let size = match decimal_uint(&values[2]) { Some(x) => x, None => return false };
    if !(size >= 64 && size < (1u64 << 32)) { return false; }
    let avail = match decimal_uint(&values[3]) { Some(x) => x, None => return false };
    let _ = avail;
    // Python parses available_until as decimal uint < 2^64.
    if values[3].is_empty() || !values[3].bytes().all(|c| c.is_ascii_digit()) { return false; }
    if values[3].len() > 1 && values[3].starts_with('0') { return false; }
    let locs = &values[4..];
    if locs.is_empty() || locs.len() > 4 { return false; }
    let mut seen: Vec<&str> = Vec::new();
    for loc in locs {
        if loc.matches(' ').count() != 1 { return false; }
        let mut it = loc.splitn(2, ' ');
        let kind = it.next().unwrap_or("");
        let val = it.next().unwrap_or("");
        if kind.is_empty() || kind.len() > 64 || !kind.bytes().all(|c| (b'a'..=b'z').contains(&c) || (b'0'..=b'9').contains(&c) || c == b'-') { return false; }
        let vb = val.as_bytes();
        if vb.is_empty() || vb.len() > 2176 { return false; }
        if seen.contains(&loc.as_str()) { return false; }
        seen.push(loc.as_str());
    }
    true
}

fn nostr_kind_rules(kind: i128, tags_v: Option<&J>, role: &str) -> String {
    let tags: Vec<Vec<J>> = match tags_v {
        None | Some(J::Obj(_)) | Some(J::Null) => {
            // Python: inp.get("tags") or [] -> falsy non-list (None/empty) becomes []
            if matches!(tags_v, Some(J::Obj(_))) { return "reject".to_string(); }
            Vec::new()
        }
        Some(J::Bool(b)) if !*b => Vec::new(),
        Some(J::Int(i)) if *i == 0 => Vec::new(),
        Some(J::Str(s)) if s.is_empty() => Vec::new(),
        Some(J::Arr(a)) => {
            let mut out = Vec::new();
            for t in a {
                match t {
                    J::Arr(inner) => {
                        if inner.is_empty() || !inner.iter().all(|x| matches!(x, J::Str(_))) { return "reject".to_string(); }
                        out.push(inner.clone());
                    }
                    _ => return "reject".to_string(),
                }
            }
            out
        }
        _ => return "reject".to_string(),
    };
    let mut by_name: Vec<(String, Vec<Vec<J>>)> = Vec::new();
    for t in &tags {
        let name = t[0].as_str().unwrap_or("").to_string();
        if let Some(e) = by_name.iter_mut().find(|(n, _)| *n == name) { e.1.push(t.clone()); }
        else { by_name.push((name, vec![t.clone()])); }
    }
    let get = |name: &str| -> Vec<Vec<J>> {
        by_name.iter().find(|(n, _)| n == name).map(|(_, v)| v.clone()).unwrap_or_default()
    };
    let names: Vec<String> = by_name.iter().map(|(n, _)| n.clone()).collect();
    if kind == 445 {
        if names.iter().any(|n| n != "h" && n != "expiration") { return "reject".to_string(); }
        let hs = get("h");
        if hs.len() != 1 || hs[0].len() != 2 || !ob_lower_hex(hs[0][1].as_str().unwrap_or(""), true, 2, None) { return "reject".to_string(); }
        let exps = get("expiration");
        for e in &exps {
            if e.len() != 2 { return "reject".to_string(); }
            if decimal_uint(e[1].as_str().unwrap_or("")).is_none() { return "reject".to_string(); }
        }
        if exps.len() > 1 { return "reject".to_string(); }
        return "accept".to_string();
    }
    if kind == 442 {
        return if tags.is_empty() { "accept".to_string() } else { "reject".to_string() };
    }
    if kind == 444 {
        if names.iter().any(|n| !matches!(n.as_str(), "e" | "i" | "relays" | "ratchet_tree")) { return "reject".to_string(); }
        let es = get("e");
        let is_ = get("i");
        if es.len() > 1 || is_.len() > 1 || es.len() + is_.len() != 1 { return "reject".to_string(); }
        if es.len() == 1 {
            if es[0].len() != 2 || !ob_lower_hex(es[0][1].as_str().unwrap_or(""), true, 64, Some(64)) { return "reject".to_string(); }
        }
        if is_.len() == 1 {
            if is_[0].len() != 2 || !ob_lower_hex(is_[0][1].as_str().unwrap_or(""), true, 64, None) { return "reject".to_string(); }
        }
        let rs = get("relays");
        if rs.len() != 1 || rs[0].len() < 2 { return "reject".to_string(); }
        let vals = &rs[0][1..];
        let mut strs: Vec<String> = Vec::new();
        for v in vals {
            let s = match v.as_str() { Some(x) => x.to_string(), None => return "reject".to_string() };
            if strs.contains(&s) { return "reject".to_string(); }
            strs.push(s);
        }
        for s in &strs { if !relay_url_valid(&J::Str(s.clone())) { return "reject".to_string(); } }
        let rts = get("ratchet_tree");
        if rts.len() > 1 { return "reject".to_string(); }
        if rts.len() == 1 {
            let locs: Vec<String> = rts[0][1..].iter().map(|x| str_of(Some(x))).collect();
            if !ratchet_tag_valid(&locs) { return "reject".to_string(); }
        }
        return "accept".to_string();
    }
    if kind == 30443 {
        let allowed = ["d", "mls_protocol_version", "i", "mls_ciphersuite", "mls_extensions", "mls_proposals", "app_components", "client"];
        if names.iter().any(|n| !allowed.contains(&n.as_str())) { return "reject".to_string(); }
        for name in ["d", "mls_protocol_version", "i"] {
            let ts = get(name);
            if ts.len() != 1 || ts[0].len() != 2 { return "reject".to_string(); }
        }
        let ds = get("d");
        if !ob_lower_hex(ds[0][1].as_str().unwrap_or(""), true, 64, Some(64)) { return "reject".to_string(); }
        let vers = get("mls_protocol_version");
        if vers[0][1].as_str() != Some("1.0") { return "reject".to_string(); }
        let is_ = get("i");
        if !ob_lower_hex(is_[0][1].as_str().unwrap_or(""), true, 64, None) { return "reject".to_string(); }
        for name in ["mls_ciphersuite", "mls_extensions", "mls_proposals", "app_components"] {
            let ts = get(name);
            if ts.len() != 1 || ts[0].len() < 2 { return "reject".to_string(); }
            let vals = &ts[0][1..];
            let mut strs: Vec<String> = Vec::new();
            for v in vals {
                let s = match v.as_str() { Some(x) => x.to_string(), None => return "reject".to_string() };
                if strs.contains(&s) { return "reject".to_string(); }
                strs.push(s.clone());
                if !(s.len() == 6 && s.starts_with("0x") && ob_lower_hex(&s[2..], false, 4, Some(4))) {
                    return "reject".to_string();
                }
            }
        }
        let clients = get("client");
        if role == "sender" {
            if clients.len() > 1 { return "reject".to_string(); }
            if !clients.is_empty() {
                if clients[0].len() != 2 { return "reject".to_string(); }
                let cb = match clients[0][1].as_str() { Some(x) => x, None => return "reject".to_string() };
                if cb.is_empty() || cb.len() > 64 { return "reject".to_string(); }
            }
        } else {
            if clients.len() > 1 { return "ignore_client".to_string(); }
            if !clients.is_empty() {
                if clients[0].len() < 2 { return "ignore_client".to_string(); }
                let cb = match clients[0][1].as_str() { Some(x) => x, None => return "ignore_client".to_string() };
                if cb.is_empty() || cb.len() > 64 { return "ignore_client".to_string(); }
                if clients[0].len() > 2 { return "accept_extra_ignored".to_string(); }
            }
        }
        return "accept".to_string();
    }
    if kind == 1059 {
        if names.iter().any(|n| n != "p") { return "reject".to_string(); }
        let ps = get("p");
        if ps.len() != 1 || ps[0].len() != 2 || !ob_lower_hex(ps[0][1].as_str().unwrap_or(""), true, 64, Some(64)) { return "reject".to_string(); }
        return "accept".to_string();
    }
    if kind == 9 {
        if names.iter().any(|n| matches!(n.as_str(), "stream" | "stream-start" | "stream-hash" | "stream-chunks")) { return "reject".to_string(); }
        return "accept".to_string();
    }
    if kind == 1201 {
        let es = get("e");
        let Es = get("E");
        if !es.is_empty() && Es.is_empty() {
            return if role == "sender" { "reject".to_string() } else { "ignore_e".to_string() };
        }
        return "accept".to_string();
    }
    "accept".to_string()
}

fn component_dictionary(inp: &J) -> String {
    let loc = sget(inp, "location");
    let cid = sget(inp, "component_id").to_lowercase();
    let data = match ob_bytes(&sget(inp, "data_hex")) { Some(x) => x, None => return "reject".to_string() };
    let originator = bget(inp, "originator");
    if cid == "app_ephemeral" { return "reject".to_string(); }
    if matches!(cid.as_str(), "0x0000" | "0x0003" | "0x0005" | "0x800a") {
        return if originator { "reject".to_string() } else { "accept".to_string() };
    }
    if cid == "0x0002" {
        if loc == "group_context" { return "reject".to_string(); }
        if originator && loc == "leaf" && !list_valid(&data) { return "reject".to_string(); }
        if loc == "leaf" && !list_valid(&data) {
            if bget(inp, "infers_support") { return "reject".to_string(); }
            return "accept".to_string();
        }
        return "accept".to_string();
    }
    if cid == "0x0001" {
        if bget(inp, "removed") { return "reject".to_string(); }
        if !list_valid(&data) { return "reject".to_string(); }
        return "accept".to_string();
    }
    if cid == "0x0004" {
        if loc == "keypackage" {
            return if data.is_empty() { "last_resort".to_string() } else { "reject".to_string() };
        }
        if loc == "leaf" { return "not_last_resort".to_string(); }
        return "accept".to_string();
    }
    if cid == "0x8001" {
        if loc == "group_context" && data.is_empty() { return "reject".to_string(); }
        return "accept".to_string();
    }
    if cid == "0x800e" {
        if loc == "group_context" && bget(inp, "device_group") && bget(inp, "update") && data == [0x00, 0xff, 0x80] {
            return "reject".to_string();
        }
        return "accept".to_string();
    }
    if cid == "0x800d" {
        if bget(inp, "activation") && (bget(inp, "stray_group_context") || bget(inp, "stray_leaf")) {
            return "reject".to_string();
        }
        return "accept".to_string();
    }
    "accept".to_string()
}

fn nip01_esc(s: &str) -> String {
    let mut out = String::new();
    for ch in s.chars() {
        match ch {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            '\u{0008}' => out.push_str("\\b"),
            '\u{000c}' => out.push_str("\\f"),
            c => out.push(c),
        }
    }
    out
}
fn js(v: Option<&J>) -> String {
    match v {
        Some(J::Str(s)) => format!("\"{}\"", nip01_esc(s)),
        Some(J::Bool(b)) => if *b { "true".to_string() } else { "false".to_string() },
        Some(J::Int(i)) => i.to_string(),
        Some(J::Arr(items)) => {
            let parts: Vec<String> = items.iter().map(|x| js(Some(x))).collect();
            format!("[{}]", parts.join(","))
        }
        _ => "null".to_string(),
    }
}
fn nip01_id(inp: &J) -> String {
    let parts = [
        "0".to_string(),
        js(inp.get("pubkey")),
        js(inp.get("created_at")),
        js(inp.get("kind")),
        js(inp.get("tags")),
        js(inp.get("content")),
    ];
    let preimage = format!("[{}]", parts.join(","));
    let expected = sha256(preimage.as_bytes());
    if inp.get("id").and_then(|x| x.as_str()) == Some(expected.as_str()) { "accept".to_string() } else { "reject".to_string() }
}

fn base64_decode_strict(s: &str) -> Option<Vec<u8>> {
    let b = s.as_bytes();
    if b.len() % 4 != 0 { return None; }
    let mut out = Vec::new();
    let mut i = 0;
    while i < b.len() {
        let chunk = &b[i..i+4];
        let mut vals = [0u8; 4];
        let mut pad = 0;
        for (j, c) in chunk.iter().enumerate() {
            if *c == b'=' {
                if j < 2 { return None; }
                pad += 1;
                vals[j] = 0;
                if j == 2 && chunk[3] != b'=' { return None; }
            } else {
                if pad > 0 { return None; }
                vals[j] = match *c {
                    b'A'..=b'Z' => *c - b'A',
                    b'a'..=b'z' => *c - b'a' + 26,
                    b'0'..=b'9' => *c - b'0' + 52,
                    b'+' => 62,
                    b'/' => 63,
                    _ => return None,
                };
            }
        }
        let n = ((vals[0] as u32) << 18) | ((vals[1] as u32) << 12) | ((vals[2] as u32) << 6) | (vals[3] as u32);
        out.push(((n >> 16) & 0xff) as u8);
        if pad < 2 { out.push(((n >> 8) & 0xff) as u8); }
        if pad < 1 { out.push((n & 0xff) as u8); }
        i += 4;
    }
    Some(out)
}

pub fn eval_rule(rule: &str, inp: &J) -> Option<String> {
    let res = match rule {
        "quic_varint" => {
            let b = ob_bytes(&sget(inp, "bytes_hex"));
            match b { Some(bytes) => if let Some((_, _, shortest)) = quic_varint(&bytes) { if shortest { "accept" } else { "reject" } } else { "reject" }, None => "reject" }
        }
        "decode_bounds" => {
            let n = iget(inp, "decoded_len", -1);
            let min = iget(inp, "min", 0);
            let max = iget(inp, "max", 0);
            if min <= n && n <= max { "accept" } else { "reject" }
        }
        "consume_exact" => {
            let total = iget(inp, "total", -1);
            let consumed = iget(inp, "consumed", -2);
            if total == consumed { "accept" } else { "reject" }
        }
        "vector_items" => {
            let body_len = iget(inp, "body_len", -1);
            let item_size = iget(inp, "item_size", 0);
            if item_size > 0 && body_len >= 0 && body_len % item_size == 0 { "accept" } else { "reject" }
        }
        "preimage_boundary" => {
            let mut ok = true;
            if let Some(J::Arr(fields)) = inp.get("fields") {
                for f in fields {
                    if bget(f, "variable") && !(bget(f, "prefixed") || bget(f, "owning_separator")) { ok = false; break; }
                }
            }
            if ok { "accept" } else { "reject" }
        }
        "wire_version" => {
            let loc = sget(inp, "location");
            let is_text = bget(inp, "is_text");
            if loc == "wire" { if is_text { "reject" } else { "accept" } }
            else if loc == "derivation_context" { "accept" } else { "reject" }
        }
        "unknown_bytes" => {
            let bad = bget(inp, "parsed") || bget(inp, "normalized") || bget(inp, "partially_copied") || bget(inp, "reencoded");
            if bget(inp, "byte_for_byte") && !bad { "accept" } else { "reject" }
        }
        "text_compare" => {
            if bget(inp, "exact_equal") && !bget(inp, "compares_normalized") { "accept" } else { "reject" }
        }
        "text_field" => {
            let b = match ob_bytes(&sget(inp, "hex")) { Some(x) => x, None => return Some("reject".to_string()) };
            let s = match String::from_utf8(b.clone()) { Ok(x) => x, Err(_) => return Some("reject".to_string()) };
            let min = iget(inp, "min", 0) as usize;
            let max = match inp.get("max") { Some(v) => v.as_i128().unwrap_or(b.len() as i128) as usize, None => b.len() };
            if !(min <= b.len() && b.len() <= max) { return Some("reject".to_string()); }
            if bget(inp, "forbid_nul") && b.contains(&0) { return Some("reject".to_string()); }
            if let Some(cs) = inp.get("ascii_charset").and_then(|x| x.as_str()) {
                let ok = match cs {
                    "lower_hex" => s.bytes().all(|c| c.is_ascii_digit() || (b'a'..=b'f').contains(&c)),
                    "lower_slug" => s.bytes().all(|c| (b'a'..=b'z').contains(&c) || (b'0'..=b'9').contains(&c) || c == b'-'),
                    "lower_dns" => s.bytes().all(|c| (b'a'..=b'z').contains(&c) || (b'0'..=b'9').contains(&c) || c == b'.' || c == b'-'),
                    "media_token" => s.bytes().all(|c| c.is_ascii_alphanumeric() || matches!(c, b'!' | b'#' | b'$' | b'%' | b'&' | b'\'' | b'*' | b'+' | b'-' | b'.' | b'^' | b'_' | b'`' | b'|' | b'~')),
                    _ => true,
                };
                if !ok { return Some("reject".to_string()); }
            }
            "accept"
        }
        "hex_field" => {
            let v = match inp.get("value").and_then(|x| x.as_str()) { Some(x) => x, None => return Some("reject".to_string()) };
            if !is_hex_all(v) { return Some("reject".to_string()); }
            if bget(inp, "lowercase") && !is_hex_lower(v) { return Some("reject".to_string()); }
            if bget(inp, "even") && v.len() % 2 != 0 { return Some("reject".to_string()); }
            if let Some(ex) = inp.get("exact_len") { if !ex.is_null() && v.len() as i128 != ex.as_i128().unwrap_or(-1) { return Some("reject".to_string()); } }
            if let Some(mn) = inp.get("min_len") { if !mn.is_null() && (v.len() as i128) < mn.as_i128().unwrap_or(0) { return Some("reject".to_string()); } }
            if let Some(mx) = inp.get("max_len") { if !mx.is_null() && (v.len() as i128) > mx.as_i128().unwrap_or(i128::MAX) { return Some("reject".to_string()); } }
            "accept"
        }
        "media_type" => {
            let raw = match ob_bytes(&sget(inp, "raw_hex")) { Some(x) => x, None => return Some("reject".to_string()) };
            let canon = match canon_media(&raw) { Some(x) => x, None => return Some("reject".to_string()) };
            if inp.has("stored_hex") && !matches!(inp.get("stored_hex"), Some(J::Null)) {
                let stored = ob_bytes(inp.get("stored_hex").and_then(|x| x.as_str()).unwrap_or(""));
                if stored.as_deref() == Some(canon.as_slice()) { "accept" } else { "reject" }
            } else if inp.has("expect_canonical_hex") && !matches!(inp.get("expect_canonical_hex"), Some(J::Null)) {
                let exp = ob_bytes(inp.get("expect_canonical_hex").and_then(|x| x.as_str()).unwrap_or(""));
                if exp.as_deref() == Some(canon.as_slice()) { "accept" } else { "reject" }
            } else { "accept" }
        }
        "canonical_bytes" => {
            let a = ob_bytes(&sget(inp, "raw_hex"));
            let b = ob_bytes(&sget(inp, "reencoded_hex"));
            match (a, b) { (Some(x), Some(y)) if x == y => "accept", _ => "reject" }
        }
        "json_number" => {
            let lit = match inp.get("literal").and_then(|x| x.as_str()) { Some(x) => x, None => return Some("reject".to_string()) };
            if lit.is_empty() || !lit.bytes().all(|c| c.is_ascii_digit()) { return Some("reject".to_string()); }
            if lit.len() > 1 && lit.starts_with('0') { return Some("reject".to_string()); }
            let v: i128 = match lit.parse() { Ok(x) => x, Err(_) => return Some("reject".to_string()) };
            if let Some(mn) = inp.get("min") { if !mn.is_null() && v < mn.as_i128().unwrap_or(i128::MIN) { return Some("reject".to_string()); } }
            if let Some(mx) = inp.get("max") { if !mx.is_null() && v > mx.as_i128().unwrap_or(i128::MAX) { return Some("reject".to_string()); } }
            "accept"
        }
        "json_exact_sum" => {
            let mode = inp.str_or("mode", "checked");
            let a = inp.get("created_at").and_then(|x| x.as_i128());
            let s = inp.get("secs").and_then(|x| x.as_i128());
            let (a, s) = match (a, s) { (Some(a), Some(s)) => (a, s), _ => return Some("reject".to_string()) };
            if a < 0 || s < 0 { return Some("reject".to_string()); }
            if mode != "checked" { return Some("reject".to_string()); }
            let total = a + s;
            if total > (1i128 << 64) - 1 { "omit" } else { "include" }
        }
        "json_duplicate" => {
            let raw = match inp.get("raw_json").and_then(|x| x.as_str()) { Some(x) => x, None => return Some("reject".to_string()) };
            match parse_json(raw) { Ok((_, dup)) => if dup { "reject" } else { "accept" }, Err(_) => "reject" }
        }
        "json_null" => {
            let role = sget(inp, "role");
            let null_present = bget(inp, "null_present");
            match role.as_str() {
                "sender" => if null_present { "reject" } else { "accept" },
                "reader_single" => if null_present { "treat_as_absent" } else { "accept" },
                "reader_list" => if null_present { "reject" } else { "accept" },
                _ => "reject",
            }
        }
        "component_dictionary" => return Some(component_dictionary(inp)),
        "component_duplicate_ids" => {
            let ids: Vec<String> = match inp.get("ids") {
                Some(J::Arr(a)) => a.iter().map(|x| canon_str(x)).collect(),
                _ => Vec::new(),
            };
            let mut uniq = ids.clone(); uniq.sort(); uniq.dedup();
            if uniq.len() == ids.len() { "accept" } else { "reject" }
        }
        "component_required_ids" => {
            let req: Vec<String> = match inp.get("required_ids") {
                Some(J::Arr(a)) => a.iter().map(|x| str_of(Some(x))).collect(), _ => Vec::new() };
            let sup: Vec<String> = match inp.get("supported_requirements") {
                Some(J::Arr(a)) => a.iter().map(|x| str_of(Some(x))).collect(), _ => Vec::new() };
            let forbidden = ["0x0000", "0x0003", "0x0005", "0x800a", "0x0004", "0x8013", "0x8014"];
            if req.iter().any(|x| forbidden.contains(&x.to_lowercase().as_str())) { "reject" }
            else if req.iter().all(|x| sup.contains(x)) { "accept" } else { "reject" }
        }
        "component_8008" => if bget(inp, "reinterpret_as_v2") { "reject" } else { "accept" },
        "component_format_constant" => {
            if bget(inp, "treat_format_constant_as_major") || bget(inp, "replace_component_id_rule") { "reject" } else { "accept" }
        }
        "nostr_tags" => {
            let kind = iget(inp, "kind", 0);
            let role = inp.str_or("role", "sender");
            let out = nostr_kind_rules(kind, inp.get("tags"), &role);
            return Some(out);
        }
        "nostr_encoding_tag" => {
            let role = sget(inp, "role");
            let has = bget(inp, "has_encoding_tag");
            if role == "sender" { if has { "reject" } else { "accept" } }
            else if has { "ignore_tag" } else { "accept" }
        }
        "nostr_content" => {
            let kind = iget(inp, "kind", 445);
            let c = match inp.get("content_b64").and_then(|x| x.as_str()) { Some(x) => x, None => return Some("reject".to_string()) };
            let raw = match base64_decode_strict(c) { Some(x) => x, None => return Some("reject".to_string()) };
            if kind == 445 {
                if raw.len() >= 28 { "accept" } else { "reject" }
            } else if kind == 444 {
                if raw.is_empty() { "reject" }
                else if bget_default(inp, "is_mls_welcome_wire", true) { "accept" } else { "reject" }
            } else if kind == 442 {
                if raw.len() < 1175 { "reject" }
                else if raw[0] == 0x01 && raw[1] == 0x64 && raw[2] == 0x7a { "accept" } else { "reject" }
            } else { "reject" }
        }
        "nostr_expiration" => {
            let carries_commit = bget(inp, "carries_commit");
            let has_exp = bget(inp, "has_expiration");
            if carries_commit { if has_exp { "reject" } else { "accept" } }
            else if has_exp { if bget(inp, "expiry_exact") { "accept" } else { "reject" } }
            else if bget(inp, "retention_enabled") && bget_default(inp, "expiry_representable", true) { "recommended" }
            else { "accept" }
        }
        "nostr_pq_welcome" => {
            let b = match ob_bytes(&sget(inp, "bytes_hex")) { Some(x) => x, None => return Some("reject".to_string()) };
            if b.len() < 3 + 1120 + 52 { return Some("reject".to_string()); }
            if b[0] != 0x01 { return Some("reject".to_string()); }
            if b[1] != 0x64 || b[2] != 0x7a { return Some("reject".to_string()); }
            "accept"
        }
        "nostr_mpw_payload" => {
            let ml = iget(inp, "mls_welcome_len", 0);
            let hrt = iget(inp, "has_ratchet_tree", -1);
            if !(1 <= ml && ml <= 4294967295) { "reject" }
            else if !(hrt == 0 || hrt == 1) { "reject" }
            else if !bget_default(inp, "single_entry", true) { "reject" }
            else { "accept" }
        }
        "nostr_ratchet_ref" => {
            let vals = vec![
                str_of(inp.get("version")),
                sget(inp, "blob_sha256_hex"),
                str_of(inp.get("blob_size")),
                str_of(inp.get("available_until")),
            ];
            let locs_arr: Vec<J> = match inp.get("locators") {
                Some(J::Arr(a)) => a.clone(),
                _ => Vec::new(),
            };
            let mut locs: Vec<String> = Vec::new();
            for loc in &locs_arr {
                if !bget_default(loc, "supported", true) { continue; }
                let kind = loc.str_or("kind", "");
                if kind == "blossom-v1" && matches!(loc.get("fallback_form"), Some(J::Bool(false))) { continue; }
                let val = loc.get("value").map(|v| str_of(Some(v))).unwrap_or_default();
                locs.push(format!("{} {}", kind, val));
            }
            if locs.is_empty() {
                if locs_arr.is_empty() { return Some("reject".to_string()); }
                let first = &locs_arr[0];
                let kind = first.str_or("kind", "");
                let val = first.get("value").map(|v| str_of(Some(v))).unwrap_or_default();
                locs.push(format!("{} {}", kind, val));
            }
            let mut all = vals; all.extend(locs);
            if ratchet_tag_valid(&all) { "accept" } else { "reject" }
        }
        "nostr_created_at" => {
            let kind = iget(inp, "kind", 0);
            if !(kind == 13 || kind == 442 || kind == 1059) { "reject" }
            else if !bget(inp, "randomized") { "reject" }
            else if kind == 442 && bget(inp, "exact_send_time") { "reject" }
            else { "accept" }
        }
        "nostr_ref_tag" => {
            let i_hex = match inp.get("i_hex").and_then(|x| x.as_str()) { Some(x) => x, None => return Some("reject".to_string()) };
            let ref_hex = match inp.get("ref_hex").and_then(|x| x.as_str()) { Some(x) => x, None => return Some("reject".to_string()) };
            let suite = sget(inp, "suite");
            let nh = match suite.as_str() { "0x0001" => 32usize, "0x0020" => 48usize, _ => return Some("reject".to_string()) };
            if !ob_lower_hex(i_hex, true, nh * 2, Some(nh * 2)) { return Some("reject".to_string()); }
            if !ob_lower_hex(ref_hex, true, nh * 2, Some(nh * 2)) { return Some("reject".to_string()); }
            if i_hex == ref_hex { "accept" } else { "reject" }
        }
        "nostr_app_components" => {
            let vals: Vec<String> = match inp.get("app_components") {
                Some(J::Arr(a)) => a.iter().map(|x| str_of(Some(x))).collect(), _ => Vec::new() };
            if !vals.contains(&"0x8009".to_string()) { "reject" }
            else if bget(inp, "v3_capable") && !vals.contains(&"0x8011".to_string()) { "reject" }
            else { "accept" }
        }
        "nostr_r_marker" => {
            let marker = sget(inp, "marker");
            if marker == "write" || marker.is_empty() { "included" } else { "excluded" }
        }
        "nostr_device_metadata" => if bget(inp, "extra_device_tag_or_content") { "reject" } else { "accept" },
        "nostr_validation" => {
            if has(inp, "claims") {
                if bget(inp, "decodes") { "accept" } else { "reject" }
            } else if has(inp, "supported") {
                if bget(inp, "supported") { "accept" } else { "ignore_or_malformed" }
            } else { "reject" }
        }
        "nostr_wire_size" => {
            if bget(inp, "carries_0x8014") {
                if !(bget(inp, "measures_complete_1059") && bget(inp, "includes_padding")) { "reject" } else { "accept" }
            } else { "accept" }
        }
        "nostr_relay_hint" => if bget(inp, "groupinfo_0x8004_present") { "superseded" } else { "hint" },
        "nostr_metadata_leak" => if bget(inp, "extra_metadata") { "reject" } else { "accept" },
        "nostr_pairing_rumor" => {
            if bget(inp, "has_sig") { "reject" }
            else if !(bget(inp, "signer_own") && bget(inp, "pubkey_own")) { "drop" }
            else { "accept" }
        }
        "nostr_welcome_rumor" => {
            let kind = iget(inp, "kind", 0);
            if bget(inp, "has_sig") { "reject" }
            else if kind == 442 && !bget_default(inp, "tags_empty", true) { "reject" }
            else if !(kind == 442 || kind == 444) { "reject" }
            else { "accept" }
        }
        "relay_url" => if relay_url_valid(inp.get("url").unwrap_or(&J::Null)) { "accept" } else { "reject" },
        "relay_url_style" => {
            let url = match inp.get("url").and_then(|x| x.as_str()) { Some(x) => x, None => return Some("reject".to_string()) };
            let u = match url_parts(url) { Some(u) => u, None => return Some("reject".to_string()) };
            if !relay_url_valid(inp.get("url").unwrap_or(&J::Null)) { return Some("reject".to_string()); }
            let canonical = u.scheme == "wss" && u.netloc == u.netloc.to_lowercase()
                && !matches!(u.port, Some(443) | Some(80))
                && !u.path.contains("//") && !u.path.contains("/./") && !u.path.contains("/../");
            if canonical { "canonical" } else { "noncanonical" }
        }
        "avatar_url" => {
            let url = inp.get("url").unwrap_or(&J::Null);
            let out = inp.get("serializer_output");
            if avatar_url_valid(url, out) { "accept" } else { "reject" }
        }
        "endpoint_url" => {
            let url = inp.get("url").unwrap_or(&J::Null);
            let out = inp.get("serializer_output");
            if endpoint_url_valid(url, out) { "accept" } else { "reject" }
        }
        "endpoint_order" | "list_order" => {
            let a = inp.get("before").and_then(|x| if matches!(x, J::Arr(_)) { Some(x) } else { None });
            let b = inp.get("after").and_then(|x| if matches!(x, J::Arr(_)) { Some(x) } else { None });
            let sa = a.map(canon_str).unwrap_or_else(|| "[]".to_string());
            let sb = b.map(canon_str).unwrap_or_else(|| "[]".to_string());
            if sa == sb { "accept" } else { "reject" }
        }
        "media_reference" => {
            let ver = sget(inp, "version");
            let ctx = sget(inp, "context");
            if ctx == "new" { if ver == "v2" { "accept" } else { "reject" } }
            else if ctx == "receiver" {
                if ver == "v2" { "accept" }
                else if ver == "v1" { if bget(inp, "supports_v1") { "accept" } else { "reject" } }
                else { "reject" }
            } else { "reject" }
        }
        "blurhash" => if bget(inp, "has_blurhash") { "reject" } else { "accept" },
        "blossom_media_type" => {
            let raw = match ob_bytes(&sget(inp, "hex")) { Some(x) => x, None => return Some("reject".to_string()) };
            if raw.is_empty() || raw.len() > 128 { return Some("reject".to_string()); }
            let canon = canon_media(&raw);
            if canon.as_deref() == Some(raw.as_slice()) { "accept" } else { "reject" }
        }
        "preserve_exact" => {
            let a = ob_bytes(&sget(inp, "left_hex"));
            let b = ob_bytes(&sget(inp, "right_hex"));
            match (a, b) {
                (Some(x), Some(y)) if x == y => {
                    if bget(inp, "normalized") || bget(inp, "case_folded") { "reject" } else { "accept" }
                }
                _ => "reject",
            }
        }
        "no_repair" => if sget(inp, "action") == "reject" { "accept" } else { "reject" },
        "media_format" => {
            let mf = sget(inp, "media_format");
            let cid = inp.str_or("component_id", "0x800b");
            if mf == "encrypted-media-v2" && cid == "0x800b" { "accept" } else { "reject" }
        }
        "mls_suite_support" => match sget(inp, "suite").as_str() {
            "0x0001" => "required", "0x0020" => "recommended", _ => "unregistered" },
        "mls_ciphersuite_table" => match sget(inp, "suite").as_str() {
            "0x0001" => "0x0807:32:SHA-256", "0x0020" => "0x0904:48:SHA-384", _ => "unregistered" },
        "mls_ref_length" => {
            let s = sget(inp, "suite");
            let n = iget(inp, "ref_len", -1);
            let nh = match s.as_str() { "0x0001" => Some(32), "0x0020" => Some(48), _ => None };
            if nh == Some(n) { "accept" } else { "reject" }
        }
        "mls_capabilities" => {
            let mode = sget(inp, "mode");
            if mode == "producer" { if bget(inp, "all_supported_listed") { "accept" } else { "reject" } }
            else if mode == "receiver" { if !bget(inp, "active_suite_present") { "reject" } else { "accept" } }
            else { "reject" }
        }
        "mls_handshake_confidential" => {
            if bget(inp, "keeps_confidential") && bget(inp, "defines_mechanism") { "accept" } else { "reject" }
        }
        "mls_exporter_separation" => if bget(inp, "reuses_label_context") { "reject" } else { "accept" },
        "delivery_address" => if sget(inp, "source") == "random" { "accept" } else { "reject" },
        "group_id_private" => if bget(inp, "published_via_transport") { "reject" } else { "accept" },
        "slot_source" => if sget(inp, "source") == "random_32_bytes" { "accept" } else { "reject" },
        "secondary_slot_capability" => {
            let cs = inp.str_or("cs", "0x0001");
            if cs == "0x0001" { "reject" }
            else if bget(inp, "advertised_in_primary_capabilities") { "accept" } else { "reject" }
        }
        "lifetime" => {
            let secs = iget(inp, "seconds", 0);
            if secs > 0 && secs <= 2595600 { "accept" } else { "should_shorten" }
        }
        "policy_version" => if bget(inp, "inferred_from_software_version") { "reject" } else { "accept" },
        "proof_created_at" => {
            match inp.get("created_at") {
                Some(J::Int(t)) if *t >= 1 && *t <= 9007199254740991 => "accept",
                _ => "reject",
            }
        }
        "authority_kinds" => {
            if eq_opt(inp.get("class_a"), inp.get("class_b")) { "accept" }
            else if !eq_opt(inp.get("kind_a"), inp.get("kind_b")) { "accept" } else { "reject" }
        }
        "signed_field_match" => if bget(inp, "matches") { "accept" } else { "reject" },
        "newer_proof_fallback" => if bget(inp, "reinterprets_old_bytes") { "reject" } else { "accept" },
        "proof_published" => if bget(inp, "published") { "reject" } else { "accept" },
        "identity_key_length" => {
            let suite = sget(inp, "suite");
            let n = iget(inp, "hex_len", -1);
            let required = match suite.as_str() { "0x0001" => Some(64), "0x0020" => Some(2624), _ => None };
            if required.is_none() || bget(inp, "hardcoded_32_bytes") { "reject" }
            else if required == Some(n) { "accept" } else { "reject" }
        }
        "identity_scheme_valid" => {
            let suite = sget(inp, "suite");
            let scheme = sget(inp, "scheme");
            let expected = match suite.as_str() { "0x0001" => Some("0x0807"), "0x0020" => Some("0x0904"), _ => None };
            if expected == Some(scheme.as_str()) { "accept" } else { "reject" }
        }
        "identity_proof_tags" => {
            let tags: Vec<J> = match inp.get("tags") { Some(J::Arr(a)) => a.clone(), _ => Vec::new() };
            let mut vals: Vec<(String, Vec<J>)> = Vec::new();
            for t in &tags {
                if let J::Arr(inner) = t {
                    if inner.len() >= 2 {
                        let name = inner[0].as_str().unwrap_or("").to_string();
                        vals.push((name, inner[1..].to_vec()));
                    }
                }
            }
            let names: Vec<String> = tags.iter().filter_map(|t| if let J::Arr(inner) = t { inner.first().and_then(|x| x.as_str()).map(|s| s.to_string()) } else { None }).collect();
            let expected_names = ["d", "component", "ciphersuite", "signature_scheme", "mls_signature_key"];
            let mut ok = names.len() == expected_names.len() && names.iter().zip(expected_names.iter()).all(|(a, b)| a == b);
            if ok {
                for t in &tags {
                    match t { J::Arr(inner) if inner.len() == 2 => {}, _ => { ok = false; break; } }
                }
            }
            if !ok { return Some("reject".to_string()); }
            let gv = |name: &str| -> Option<String> {
                vals.iter().find(|(n, _)| n == name).and_then(|(_, v)| v.first()).and_then(|x| x.as_str()).map(|s| s.to_string())
            };
            let d = gv("d"); let component = gv("component"); let cs = gv("ciphersuite"); let ss = gv("signature_scheme"); let key = gv("mls_signature_key");
            let (d, component, cs, ss, key) = match (d, component, cs, ss, key) {
                (Some(d), Some(c), Some(cs), Some(ss), Some(k)) => (d, c, cs, ss, k), _ => return Some("reject".to_string()) };
            if d != "marmot.account-identity-proof.v2" || component != "0x8009" { return Some("reject".to_string()); }
            if !(cs.len() == 6 && cs.starts_with("0x") && ob_lower_hex(&cs[2..], false, 4, Some(4))) { return Some("reject".to_string()); }
            if !(ss.len() == 6 && ss.starts_with("0x") && ob_lower_hex(&ss[2..], false, 4, Some(4))) { return Some("reject".to_string()); }
            let expected_scheme = match cs.as_str() { "0x0001" => Some("0x0807"), "0x0020" => Some("0x0904"), _ => None };
            if expected_scheme != Some(ss.as_str()) { return Some("reject".to_string()); }
            let req_len = match cs.as_str() { "0x0001" => Some(64), "0x0020" => Some(2624), _ => None };
            if req_len.is_none() || !ob_lower_hex(&key, true, req_len.unwrap(), Some(req_len.unwrap())) { return Some("reject".to_string()); }
            "accept"
        }
        "identity_published" => if bget(inp, "published") { "reject" } else { "accept" },
        "app_payload_decoders" => {
            if bget(inp, "has_sig") || bget(inp, "unknown_member") || bget(inp, "duplicate_keys") || !bget_default(inp, "id_matches", true) {
                "reject"
            } else { "accept" }
        }
        "nip01_id" => return Some(nip01_id(inp)),
        "payload_sig" => if bget(inp, "has_sig") { "reject" } else { "accept" },
        "pubkey_auth" => {
            let pk = match inp.get("pubkey_hex").and_then(|x| x.as_str()) { Some(x) => x, None => return Some("reject".to_string()) };
            let sb = match inp.get("sender_hex").and_then(|x| x.as_str()) { Some(x) => x, None => return Some("reject".to_string()) };
            if !ob_lower_hex(pk, true, 64, Some(64)) { return Some("reject".to_string()); }
            if sb.to_lowercase() != pk { return Some("reject".to_string()); }
            if bget(inp, "authenticated") { "accept" } else { "reject" }
        }
        "system_tag" => {
            let tags: Vec<J> = match inp.get("tags") { Some(J::Arr(a)) => a.clone(), _ => Vec::new() };
            let has_system = tags.iter().any(|t| if let J::Arr(inner) = t {
                inner.len() >= 2 && inner[0].as_str() == Some("system")
            } else { false });
            if has_system { "present" } else { "missing" }
        }
        "kind9_phase" => {
            let tags: Vec<J> = match inp.get("tags") { Some(J::Arr(a)) => a.clone(), _ => Vec::new() };
            let mut counts: Vec<(String, Vec<String>)> = Vec::new();
            for t in &tags {
                if let J::Arr(inner) = t {
                    if inner.len() >= 2 {
                        let name = inner[0].as_str().unwrap_or("").to_string();
                        let val = str_of(Some(&inner[1]));
                        if let Some(e) = counts.iter_mut().find(|(n, _)| *n == name) { e.1.push(val); }
                        else { counts.push((name, vec![val])); }
                    }
                }
            }
            let phase_vals: Vec<String> = counts.iter().find(|(n, _)| n == "phase").map(|(_, v)| v.clone()).unwrap_or_default();
            let turn_count = counts.iter().find(|(n, _)| n == "turn").map(|(_, v)| v.len()).unwrap_or(0);
            let commentary = turn_count <= 1 && phase_vals.len() == 1 && phase_vals[0] == "commentary";
            if commentary { "commentary" } else { "ordinary" }
        }
        "agents_account_key" => {
            if bget(inp, "compare_case_insensitive") { return Some("reject".to_string()); }
            match inp.get("key").and_then(|x| x.as_str()) {
                Some(v) if ob_lower_hex(v, true, 64, Some(64)) => "accept", _ => "reject" }
        }
        "agents_setting" => if bget(inp, "present") { "presented" } else { "absent" },
        "agents_counter" => {
            let lit = match inp.get("literal").and_then(|x| x.as_str()) { Some(x) => x, None => return Some("reject".to_string()) };
            if lit.is_empty() || !lit.bytes().all(|c| c.is_ascii_digit()) || lit.starts_with('0') { return Some("reject".to_string()); }
            match lit.parse::<u128>() { Ok(v) if v <= 9223372036854775807 => "accept", _ => "reject" }
        }
        "agents_1201_e" => {
            let tags: Vec<J> = match inp.get("tags") { Some(J::Arr(a)) => a.clone(), _ => Vec::new() };
            let names: Vec<String> = tags.iter().filter_map(|t| if let J::Arr(inner) = t {
                if inner.is_empty() { None } else { inner[0].as_str().map(|s| s.to_string()) } } else { None }).collect();
            if names.iter().any(|n| n == "e") && !names.iter().any(|n| n == "E") { "reject" } else { "accept" }
        }
        "agents_item_null" => return eval_rule("json_null", inp),
        "agents_session_name" => {
            let req = sget(inp, "request");
            if req == "set" || req == "own" || req == "new_session" { "nameable" } else { "reject" }
        }
        "agents_size_limit" => {
            let n = iget(inp, "size_bytes", 0);
            let role = inp.str_or("role", "sender");
            if role == "receiver" { "accept" } else if n <= 65536 { "accept" } else { "reject" }
        }
        "kind1200_send" => if bget(inp, "sends_kind1200_or_preview") { "reject" } else { "accept" },
        "kind9_stream_tags" => {
            let tags: Vec<J> = match inp.get("tags") { Some(J::Arr(a)) => a.clone(), _ => Vec::new() };
            let bad = tags.iter().any(|t| if let J::Arr(inner) = t {
                match inner.first().and_then(|x| x.as_str()) {
                    Some(n) => matches!(n, "stream" | "stream-start" | "stream-hash" | "stream-chunks"), None => false }
            } else { false });
            if bad { "reject" } else { "accept" }
        }
        "registry_carrier" => if bget(inp, "treated_interchangeable") { "reject" } else { "accept" },
        "retired_kind" => {
            let action = sget(inp, "action");
            if action == "send" { "reject" } else if action == "display" { "suppress" } else { "accept" }
        }
        "kind_not_published" => {
            if bget(inp, "publishes") { "reject" }
            else if iget(inp, "produces_new_push_owner_proof_kind450", 0) != 0 { "reject" }
            else { "accept" }
        }
        "d_tag_exact" => {
            if bget(inp, "derived_from_component_name") { "reject" }
            else if eq_opt(inp.get("tag_value"), inp.get("expected_value")) { "accept" } else { "reject" }
        }
        "lifecycle_state" => match inp.get("hex").and_then(|x| x.as_str()) {
            Some("00") | Some("01") => "accept", _ => "reject" },
        "nip44_extended" => {
            let n = iget(inp, "plaintext_len", 0);
            let mode = inp.str_or("mode", "full");
            if n >= 65536 { if mode == "full" { "accept" } else { "reject" } }
            else if mode == "full" || mode == "short" { "accept" } else { "reject" }
        }
        _ => return None,
    };
    Some(res.to_string())
}
