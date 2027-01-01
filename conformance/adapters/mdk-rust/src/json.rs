//! Minimal dependency-free JSON, SHA-256, hex and URL helpers for the
//! standalone Marmot conformance adapter (schema 2.0).
use std::collections::BTreeMap;

#[derive(Clone, Debug, PartialEq)]
pub enum J {
    Null,
    Bool(bool),
    Int(i128),
    Str(String),
    Arr(Vec<J>),
    Obj(Vec<(String, J)>),
}

impl J {
    pub fn get(&self, key: &str) -> Option<&J> {
        match self {
            J::Obj(items) => items.iter().find(|(k, _)| k == key).map(|(_, v)| v),
            _ => None,
        }
    }
    pub fn as_str(&self) -> Option<&str> {
        match self { J::Str(s) => Some(s.as_str()), _ => None }
    }
    pub fn as_bool(&self) -> Option<bool> {
        match self { J::Bool(b) => Some(*b), _ => None }
    }
    pub fn as_i128(&self) -> Option<i128> {
        match self { J::Int(i) => Some(*i), _ => None }
    }
    pub fn is_null(&self) -> bool { matches!(self, J::Null) }
    pub fn has(&self, key: &str) -> bool { self.get(key).is_some() }
    pub fn str_or(&self, key: &str, default: &str) -> String {
        self.get(key).and_then(|v| v.as_str()).unwrap_or(default).to_string()
    }
    pub fn i128_or(&self, key: &str, default: i128) -> i128 {
        self.get(key).and_then(|v| v.as_i128()).unwrap_or(default)
    }
    pub fn truthy_key(&self, key: &str) -> bool {
        match self.get(key) { Some(v) => truthy(v), None => false }
    }
}

pub fn truthy(v: &J) -> bool {
    match v {
        J::Null => false,
        J::Bool(b) => *b,
        J::Int(i) => *i != 0,
        J::Str(s) => !s.is_empty(),
        J::Arr(a) => !a.is_empty(),
        J::Obj(o) => !o.is_empty(),
    }
}

struct Parser<'a> {
    b: &'a [u8],
    i: usize,
    dup: bool,
}

pub fn parse_json(s: &str) -> Result<(J, bool), String> {
    let mut p = Parser { b: s.as_bytes(), i: 0, dup: false };
    p.ws();
    let v = p.value()?;
    p.ws();
    if p.i != p.b.len() { return Err("trailing data".to_string()); }
    Ok((v, p.dup))
}

impl<'a> Parser<'a> {
    fn ws(&mut self) {
        while self.i < self.b.len() && matches!(self.b[self.i], b' ' | b'\n' | b'\r' | b'\t') {
            self.i += 1;
        }
    }
    fn peek(&self) -> Option<u8> { self.b.get(self.i).copied() }
    fn take(&mut self) -> Option<u8> { let c = self.peek(); if c.is_some() { self.i += 1; } c }
    fn value(&mut self) -> Result<J, String> {
        self.ws();
        match self.peek() {
            Some(b'{') => self.object(),
            Some(b'[') => self.array(),
            Some(b'"') => Ok(J::Str(self.string()?)),
            Some(b't') => { self.lit("true")?; Ok(J::Bool(true)) }
            Some(b'f') => { self.lit("false")?; Ok(J::Bool(false)) }
            Some(b'n') => { self.lit("null")?; Ok(J::Null) }
            Some(c) if c == b'-' || c.is_ascii_digit() => self.number(),
            _ => Err("unexpected token".to_string()),
        }
    }
    fn lit(&mut self, word: &str) -> Result<(), String> {
        if self.b[self.i..].starts_with(word.as_bytes()) { self.i += word.len(); Ok(()) }
        else { Err(format!("expected {}", word)) }
    }
    fn object(&mut self) -> Result<J, String> {
        self.i += 1;
        let mut items: Vec<(String, J)> = Vec::new();
        self.ws();
        if self.peek() == Some(b'}') { self.i += 1; return Ok(J::Obj(items)); }
        loop {
            self.ws();
            if self.peek() != Some(b'"') { return Err("object key must be string".to_string()); }
            let k = self.string()?;
            if items.iter().any(|(ek, _)| *ek == k) { self.dup = true; }
            self.ws();
            if self.take() != Some(b':') { return Err("expected colon".to_string()); }
            let v = self.value()?;
            items.push((k, v));
            self.ws();
            match self.take() {
                Some(b',') => continue,
                Some(b'}') => break,
                _ => return Err("expected comma or brace".to_string()),
            }
        }
        Ok(J::Obj(items))
    }
    fn array(&mut self) -> Result<J, String> {
        self.i += 1;
        let mut items = Vec::new();
        self.ws();
        if self.peek() == Some(b']') { self.i += 1; return Ok(J::Arr(items)); }
        loop {
            let v = self.value()?;
            items.push(v);
            self.ws();
            match self.take() {
                Some(b',') => continue,
                Some(b']') => break,
                _ => return Err("expected comma or bracket".to_string()),
            }
        }
        Ok(J::Arr(items))
    }
    fn string(&mut self) -> Result<String, String> {
        if self.take() != Some(b'"') { return Err("expected quote".to_string()); }
        let mut out = String::new();
        loop {
            let c = self.take().ok_or_else(|| "unterminated string".to_string())?;
            match c {
                b'"' => break,
                b'\\' => {
                    let e = self.take().ok_or_else(|| "unterminated escape".to_string())?;
                    match e {
                        b'"' => out.push('"'),
                        b'\\' => out.push('\\'),
                        b'/' => out.push('/'),
                        b'b' => out.push('\u{0008}'),
                        b'f' => out.push('\u{000c}'),
                        b'n' => out.push('\n'),
                        b'r' => out.push('\r'),
                        b't' => out.push('\t'),
                        b'u' => {
                            let cp = self.hex4()?;
                            if (0xD800..=0xDBFF).contains(&cp) {
                                if self.take() != Some(b'\\') || self.take() != Some(b'u') {
                                    return Err("bad surrogate".to_string());
                                }
                                let lo = self.hex4()?;
                                if !(0xDC00..=0xDFFF).contains(&lo) { return Err("bad surrogate".to_string()); }
                                let ch = 0x10000 + ((cp - 0xD800) << 10) + (lo - 0xDC00);
                                out.push(char::from_u32(ch).ok_or_else(|| "bad codepoint".to_string())?);
                            } else {
                                out.push(char::from_u32(cp).ok_or_else(|| "bad codepoint".to_string())?);
                            }
                        }
                        _ => return Err("bad escape".to_string()),
                    }
                }
                _ => {
                    if c < 0x20 { return Err("control in string".to_string()); }
                    // Input is UTF-8; collect byte sequence and decode below.
                    if c < 0x80 { out.push(c as char); }
                    else {
                        let start = self.i - 1;
                        let len = if c >> 5 == 0b110 { 2 } else if c >> 4 == 0b1110 { 3 } else if c >> 3 == 0b11110 { 4 } else { return Err("bad utf8".to_string()); };
                        if start + len > self.b.len() { return Err("bad utf8".to_string()); }
                        let s = std::str::from_utf8(&self.b[start..start + len]).map_err(|_| "bad utf8".to_string())?;
                        out.push_str(s);
                        self.i = start + len;
                    }
                }
            }
        }
        Ok(out)
    }
    fn hex4(&mut self) -> Result<u32, String> {
        let mut v = 0u32;
        for _ in 0..4 {
            let c = self.take().ok_or_else(|| "short unicode escape".to_string())?;
            let d = match c {
                b'0'..=b'9' => (c - b'0') as u32,
                b'a'..=b'f' => (c - b'a' + 10) as u32,
                b'A'..=b'F' => (c - b'A' + 10) as u32,
                _ => return Err("bad unicode escape".to_string()),
            };
            v = (v << 4) | d;
        }
        Ok(v)
    }
    fn number(&mut self) -> Result<J, String> {
        let start = self.i;
        if self.peek() == Some(b'-') { self.i += 1; }
        let ds = self.i;
        while let Some(c) = self.peek() { if c.is_ascii_digit() { self.i += 1; } else { break; } }
        if self.i == ds { return Err("bad number".to_string()); }
        if matches!(self.peek(), Some(b'.') | Some(b'e') | Some(b'E')) { return Err("non-integer number unsupported".to_string()); }
        let s = std::str::from_utf8(&self.b[start..self.i]).map_err(|_| "bad number".to_string())?;
        let v: i128 = s.parse().map_err(|_| "number out of range".to_string())?;
        Ok(J::Int(v))
    }
}

pub fn py_escape(s: &str) -> String {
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
            c if (c as u32) < 0x20 => out.push_str(&format!("\\u{:04x}", c as u32)),
            c if (c as u32) < 0x80 => out.push(c),
            c => {
                let cp = c as u32;
                if cp <= 0xFFFF { out.push_str(&format!("\\u{:04x}", cp)); }
                else {
                    let v = cp - 0x10000;
                    out.push_str(&format!("\\u{:04x}\\u{:04x}", 0xD800 + (v >> 10), 0xDC00 + (v & 0x3FF)));
                }
            }
        }
    }
    out
}

/// Python canonical JSON: sorted keys, compact separators, ensure_ascii=True.
pub fn canon_str(v: &J) -> String {
    match v {
        J::Null => "null".to_string(),
        J::Bool(b) => if *b { "true".to_string() } else { "false".to_string() },
        J::Int(i) => i.to_string(),
        J::Str(s) => format!("\"{}\"", py_escape(s)),
        J::Arr(items) => {
            let parts: Vec<String> = items.iter().map(canon_str).collect();
            format!("[{}]", parts.join(","))
        }
        J::Obj(items) => {
            let mut map: BTreeMap<&str, &J> = BTreeMap::new();
            for (k, val) in items { map.insert(k.as_str(), val); }
            let parts: Vec<String> = map.iter().map(|(k, val)| format!("\"{}\":{}", py_escape(k), canon_str(val))).collect();
            format!("{{{}}}", parts.join(","))
        }
    }
}

pub fn emit_compact(v: &J, out: &mut String) {
    match v {
        J::Null => out.push_str("null"),
        J::Bool(b) => out.push_str(if *b { "true" } else { "false" }),
        J::Int(i) => out.push_str(&i.to_string()),
        J::Str(s) => { out.push('"'); out.push_str(&py_escape(s)); out.push('"'); }
        J::Arr(items) => {
            out.push('[');
            for (i, item) in items.iter().enumerate() { if i > 0 { out.push(','); } emit_compact(item, out); }
            out.push(']');
        }
        J::Obj(items) => {
            let mut map: BTreeMap<&str, &J> = BTreeMap::new();
            for (k, val) in items { map.insert(k.as_str(), val); }
            out.push('{');
            for (i, (k, val)) in map.iter().enumerate() {
                if i > 0 { out.push(','); }
                out.push('"'); out.push_str(&py_escape(k)); out.push_str("\":");
                emit_compact(val, out);
            }
            out.push('}');
        }
    }
}

pub fn sha256(data: &[u8]) -> String {
    let k: [u32; 64] = [
        0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
        0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
        0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
        0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
        0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
        0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
        0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
        0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2,
    ];
    let mut h: [u32; 8] = [0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19];
    let bit_len = (data.len() as u64) * 8;
    let mut msg = data.to_vec();
    msg.push(0x80);
    while msg.len() % 64 != 56 { msg.push(0); }
    msg.extend_from_slice(&bit_len.to_be_bytes());
    for chunk in msg.chunks(64) {
        let mut w = [0u32; 64];
        for i in 0..16 {
            w[i] = u32::from_be_bytes([chunk[4*i], chunk[4*i+1], chunk[4*i+2], chunk[4*i+3]]);
        }
        for i in 16..64 {
            let s0 = w[i-15].rotate_right(7) ^ w[i-15].rotate_right(18) ^ (w[i-15] >> 3);
            let s1 = w[i-2].rotate_right(17) ^ w[i-2].rotate_right(19) ^ (w[i-2] >> 10);
            w[i] = w[i-16].wrapping_add(s0).wrapping_add(w[i-7]).wrapping_add(s1);
        }
        let mut a=h[0]; let mut b=h[1]; let mut c=h[2]; let mut d=h[3];
        let mut e=h[4]; let mut f=h[5]; let mut g=h[6]; let mut hh=h[7];
        for i in 0..64 {
            let s1 = e.rotate_right(6) ^ e.rotate_right(11) ^ e.rotate_right(25);
            let ch = (e & f) ^ ((!e) & g);
            let t1 = hh.wrapping_add(s1).wrapping_add(ch).wrapping_add(k[i]).wrapping_add(w[i]);
            let s0 = a.rotate_right(2) ^ a.rotate_right(13) ^ a.rotate_right(22);
            let maj = (a & b) ^ (a & c) ^ (b & c);
            let t2 = s0.wrapping_add(maj);
            hh = g; g = f; f = e; e = d.wrapping_add(t1);
            d = c; c = b; b = a; a = t1.wrapping_add(t2);
        }
        h[0]=h[0].wrapping_add(a); h[1]=h[1].wrapping_add(b); h[2]=h[2].wrapping_add(c); h[3]=h[3].wrapping_add(d);
        h[4]=h[4].wrapping_add(e); h[5]=h[5].wrapping_add(f); h[6]=h[6].wrapping_add(g); h[7]=h[7].wrapping_add(hh);
    }
    h.iter().map(|x| format!("{:08x}", x)).collect::<Vec<_>>().join("")
}

pub fn ob_bytes(hexstr: &str) -> Option<Vec<u8>> {
    if hexstr.len() % 2 != 0 { return None; }
    let b = hexstr.as_bytes();
    let mut out = Vec::with_capacity(b.len() / 2);
    let val = |c: u8| -> Option<u8> {
        match c {
            b'0'..=b'9' => Some(c - b'0'),
            b'a'..=b'f' => Some(c - b'a' + 10),
            b'A'..=b'F' => Some(c - b'A' + 10),
            _ => None,
        }
    };
    let mut i = 0;
    while i < b.len() {
        out.push((val(b[i])? << 4) | val(b[i+1])?);
        i += 2;
    }
    Some(out)
}

pub fn is_hex_lower(s: &str) -> bool {
    s.bytes().all(|c| c.is_ascii_digit() || (b'a'..=b'f').contains(&c))
}

pub fn is_hex_all(s: &str) -> bool {
    s.bytes().all(|c| c.is_ascii_hexdigit())
}

pub fn ob_lower_hex(s: &str, even: bool, min_len: usize, max_len: Option<usize>) -> bool {
    if even && s.len() % 2 != 0 { return false; }
    if s.len() < min_len { return false; }
    if let Some(mx) = max_len { if s.len() > mx { return false; } }
    is_hex_lower(s)
}

pub fn quic_varint(b: &[u8]) -> Option<(u64, usize, bool)> {
    if b.is_empty() { return None; }
    let first = b[0];
    let size = 1usize << (first >> 6);
    if b.len() != size { return None; }
    let mut val: u64 = (first & 0x3f) as u64;
    for x in &b[1..] { val = (val << 8) | (*x as u64); }
    if val > (1u64 << 62) - 1 { return None; }
    let min_size = if val < 64 { 1 } else if val < 16384 { 2 } else if val < 1073741824 { 4 } else { 8 };
    Some((val, size, size == min_size))
}

pub fn quic_varint_prefix(b: &[u8]) -> Option<(u64, usize, bool)> {
    if b.is_empty() { return None; }
    let first = b[0];
    let size = 1usize << (first >> 6);
    if b.len() < size { return None; }
    let mut val: u64 = (first & 0x3f) as u64;
    for x in &b[1..size] { val = (val << 8) | (*x as u64); }
    if val > (1u64 << 62) - 1 { return None; }
    let min_size = if val < 64 { 1 } else if val < 16384 { 2 } else if val < 1073741824 { 4 } else { 8 };
    Some((val, size, size == min_size))
}

pub fn canon_media(raw: &[u8]) -> Option<Vec<u8>> {
    let mut v = raw.to_vec();
    if let Some(i) = v.iter().position(|c| *c == b';') { v.truncate(i); }
    let ws = |c: u8| matches!(c, 0x09 | 0x0a | 0x0c | 0x0d | 0x20);
    while !v.is_empty() && ws(v[0]) { v.remove(0); }
    while !v.is_empty() && ws(*v.last().unwrap()) { v.pop(); }
    for c in v.iter_mut() { if (65..=90).contains(c) { *c += 32; } }
    if v.iter().filter(|c| **c == b'/').count() != 1 { return None; }
    let slash = v.iter().position(|c| *c == b'/').unwrap();
    let t = &v[..slash];
    let sub = &v[slash+1..];
    if t.is_empty() || sub.is_empty() { return None; }
    if t.len() > 64 || sub.len() > 64 || t.len() + 1 + sub.len() > 128 { return None; }
    let token = |c: u8| matches!(c, b'!' | b'#' | b'$' | b'%' | b'&' | b'\'' | b'*' | b'+' | b'-' | b'.' | b'^' | b'_' | b'`' | b'|' | b'~');
    for c in t.iter().chain(sub.iter()) {
        if !((48..=57).contains(c) || (97..=122).contains(c) || token(*c)) { return None; }
    }
    if v == b"image/jpg" { return Some(b"image/jpeg".to_vec()); }
    Some(v)
}

pub struct UrlParts {
    pub scheme: String,
    pub netloc: String,
    pub path: String,
    pub query: String,
    pub fragment: String,
    pub hostname: Option<String>,
    pub port: Option<i64>,
    pub username: Option<String>,
    pub password: Option<String>,
    pub has_at: bool,
}

/// Approximate Python urllib.parse.urlsplit for the URL profiles used by the
/// upstream rules (scheme, authority, path, query, fragment, host, port).
pub fn url_parts(url: &str) -> Option<UrlParts> {
    let mut scheme = String::new();
    let mut rest = url;
    if let Some(pos) = url.find(':') {
        let cand = &url[..pos];
        if !cand.is_empty() && cand.as_bytes()[0].is_ascii_alphabetic()
            && cand.bytes().all(|c| c.is_ascii_alphanumeric() || matches!(c, b'+' | b'-' | b'.')) {
            scheme = cand.to_ascii_lowercase();
            rest = &url[pos+1..];
        }
    }
    let (mut netloc, after_auth) = if let Some(r) = rest.strip_prefix("//") {
        let end = r.find(|c| c == '/' || c == '?' || c == '#').unwrap_or(r.len());
        (r[..end].to_string(), &r[end..])
    } else {
        (String::new(), rest)
    };
    let (before_frag, fragment) = match after_auth.find('#') {
        Some(i) => (&after_auth[..i], &after_auth[i+1..]),
        None => (after_auth, ""),
    };
    let (path, query) = match before_frag.find('?') {
        Some(i) => (&before_frag[..i], &before_frag[i+1..]),
        None => (before_frag, ""),
    };
    let mut username = None;
    let mut password = None;
    let mut hostport = netloc.as_str();
    let mut has_at = false;
    if let Some(at) = netloc.rfind('@') {
        has_at = true;
        let userinfo = &netloc[..at];
        hostport = &netloc[at+1..];
        if let Some(colon) = userinfo.find(':') {
            username = Some(userinfo[..colon].to_string());
            password = Some(userinfo[colon+1..].to_string());
        } else {
            username = Some(userinfo.to_string());
        }
    }
    let mut host = hostport;
    let mut port: Option<i64> = None;
    let mut hostname: Option<String> = None;
    if host.starts_with('[') {
        if let Some(end) = host.find(']') {
            let h = &host[1..end];
            let tail = &host[end+1..];
            if let Some(p) = tail.strip_prefix(':') {
                if p.is_empty() { port = None; } else {
                    port = p.parse::<i64>().ok();
                    if port.is_none() { return None; }
                }
            }
            hostname = Some(h.to_ascii_lowercase());
        } else { return None; }
    } else {
        if let Some(colon) = host.rfind(':') {
            let p = &host[colon+1..];
            let h = &host[..colon];
            if h.contains(':') {
                // bare IPv6 without brackets: urlsplit may fail port; treat host as whole
                hostname = Some(host.to_ascii_lowercase());
            } else if p.is_empty() {
                hostname = Some(h.to_ascii_lowercase());
            } else if p.bytes().all(|c| c.is_ascii_digit()) {
                port = p.parse::<i64>().ok();
                hostname = Some(h.to_ascii_lowercase());
            } else {
                return None;
            }
        } else {
            hostname = if host.is_empty() { None } else { Some(host.to_ascii_lowercase()) };
        }
    }
    Some(UrlParts {
        scheme, netloc, path: path.to_string(), query: query.to_string(), fragment: fragment.to_string(),
        hostname, port, username, password, has_at,
    })
}
