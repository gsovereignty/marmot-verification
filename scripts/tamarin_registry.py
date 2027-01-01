#!/usr/bin/env python3
"""Load and statically validate the active Tamarin theory registry.

The registry (`spec/tamarin.yaml`) is the single source of truth for the
active Phase 5 security theories, their property lemmas, paired executability
lemmas, and killing mutants. It fails closed on drift between the registry and
the theory files.
"""
from __future__ import annotations

import re
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
REGISTRY_REL = "spec/tamarin.yaml"
LEMMA_ID_RE = re.compile(r"^T-[A-Z0-9-]+$")
LEMMA_NAME_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_']*$")
BOUND_OPTION_RE = re.compile(r"^--bound=[1-9][0-9]*$")

THEORY_REQUIRED = {
    "theory_id", "path", "description", "scope_note",
    "property_options", "executability_options", "property_lemmas",
}
THEORY_OPTIONAL = {"executability_option_note"}
LEMMA_REQUIRED = {
    "lemma_id", "lemma", "kind", "executability", "mutant",
    "description", "claim_ids",
}
LEMMA_OPTIONAL = {"mutant_options", "mutant_options_note"}


def strip_tamarin_comments(text: str) -> str:
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    text = re.sub(r"//[^\n]*", "", text)
    return text


def parse_theory_lemmas(text: str):
    """Return {lemma_name: {"kind": "all-traces"|"exists-trace"}}."""
    clean = strip_tamarin_comments(text)
    pat = re.compile(
        r"(?m)^\s*lemma\s+([A-Za-z_][A-Za-z0-9_']*)\s*(?:\[[^\]]*\])?\s*:\s*(.*?)"
        r"(?=^\s*lemma\s+|^\s*(?:end|rule|restriction|axiom|theorem)\b|\Z)",
        re.S,
    )
    out = {}
    for m in pat.finditer(clean):
        name = m.group(1)
        body = m.group(2).lstrip()
        first = body.split(None, 1)
        token = first[0] if first else ""
        kind = "exists-trace" if token == "exists-trace" else "all-traces"
        out[name] = {"kind": kind, "explicit_kind": token in ("exists-trace", "all-traces")}
    return out


def _read(root: Path, rel: str, file_texts=None):
    if file_texts and rel in file_texts:
        return file_texts[rel]
    p = root / rel
    if not p.is_file():
        return None
    return p.read_text(encoding="utf-8")


def _validate_options(value, label: str, errors: list, *, allow_bound: bool):
    if not isinstance(value, list) or any(not isinstance(x, str) for x in value):
        errors.append(f"{label}: options must be a list of strings")
        return []
    for opt in value:
        if not allow_bound or not BOUND_OPTION_RE.match(opt):
            errors.append(f"{label}: unsupported/forbidden proof option {opt!r}")
    return value


def validate_registry(root: Path, doc, file_texts=None):
    """Return (normalized_doc, errors). Empty errors means the registry is valid."""
    errors = []
    if not isinstance(doc, dict):
        return None, ["tamarin registry is not a mapping"]
    if doc.get("schema_version") != 1:
        errors.append("tamarin schema_version must be 1")
    theories = doc.get("theories")
    if not isinstance(theories, list) or not theories:
        return None, errors + ["tamarin theories list missing/empty"]
    seen_tids = set()
    seen_paths = set()
    seen_lids = set()
    seen_names = set()
    seen_mutants = set()
    normalized = {"schema_version": 1, "theories": []}
    for ti, t in enumerate(theories):
        label = f"tamarin theory #{ti}"
        if not isinstance(t, dict):
            errors.append(f"{label}: not a mapping")
            continue
        keys = set(t.keys())
        if keys - (THEORY_REQUIRED | THEORY_OPTIONAL):
            errors.append(f"{label}: unknown keys {sorted(keys - THEORY_REQUIRED - THEORY_OPTIONAL)}")
        if THEORY_REQUIRED - keys:
            errors.append(f"{label}: missing keys {sorted(THEORY_REQUIRED - keys)}")
            continue
        tid = t.get("theory_id")
        if not isinstance(tid, str) or not tid.strip():
            errors.append(f"{label}: invalid theory_id")
            continue
        label = f"tamarin theory {tid}"
        if tid in seen_tids:
            errors.append(f"{label}: duplicate theory_id")
        seen_tids.add(tid)
        path = t.get("path")
        if (not isinstance(path, str) or not path.startswith("security/tamarin/")
                or not path.endswith(".spthy") or "/mutants/" in path):
            errors.append(f"{label}: invalid theory path {path!r}")
            continue
        if path in seen_paths:
            errors.append(f"{label}: duplicate theory path {path}")
        seen_paths.add(path)
        text = _read(root, path, file_texts)
        if text is None:
            errors.append(f"{label}: theory file missing {path}")
            continue
        for key in ("description", "scope_note"):
            if not isinstance(t.get(key), str) or not t.get(key).strip():
                errors.append(f"{label}: {key} missing/empty")
        prop_opts = _validate_options(t.get("property_options"), f"{label} property_options", errors, allow_bound=False)
        if prop_opts:
            errors.append(f"{label}: property_options must be empty; all-traces properties are proven unbounded")
        exec_opts = _validate_options(t.get("executability_options"), f"{label} executability_options", errors, allow_bound=True)
        note = t.get("executability_option_note")
        if exec_opts and (not isinstance(note, str) or not note.strip()):
            errors.append(f"{label}: executability_option_note required when executability_options is non-empty")
        if "executability_option_note" in t and (not isinstance(note, str) or not note.strip()):
            errors.append(f"{label}: executability_option_note must be non-empty when present")
        declared = parse_theory_lemmas(text)
        if not declared:
            errors.append(f"{label}: no lemma declarations parsed")
        props = t.get("property_lemmas")
        if not isinstance(props, list) or not props:
            errors.append(f"{label}: property_lemmas list missing/empty")
            continue
        prop_names = set()
        exec_names = set()
        norm_props = []
        for pi, pl in enumerate(props):
            plabel = f"{label} property #{pi}"
            if not isinstance(pl, dict):
                errors.append(f"{plabel}: not a mapping")
                continue
            pkeys = set(pl.keys())
            if pkeys - (LEMMA_REQUIRED | LEMMA_OPTIONAL):
                errors.append(f"{plabel}: unknown keys {sorted(pkeys - LEMMA_REQUIRED - LEMMA_OPTIONAL)}")
            if LEMMA_REQUIRED - pkeys:
                errors.append(f"{plabel}: missing keys {sorted(LEMMA_REQUIRED - pkeys)}")
                continue
            lid = pl.get("lemma_id")
            if not isinstance(lid, str) or not LEMMA_ID_RE.match(lid):
                errors.append(f"{plabel}: invalid lemma_id {lid!r}")
                continue
            plabel = f"{label} lemma {lid}"
            if lid in seen_lids:
                errors.append(f"{plabel}: duplicate lemma_id")
            seen_lids.add(lid)
            name = pl.get("lemma")
            if not isinstance(name, str) or not LEMMA_NAME_RE.match(name):
                errors.append(f"{plabel}: invalid lemma name {name!r}")
                continue
            if name in seen_names:
                errors.append(f"{plabel}: duplicate lemma name {name}")
            seen_names.add(name)
            if pl.get("kind") != "all-traces":
                errors.append(f"{plabel}: kind must be all-traces")
            if not isinstance(pl.get("description"), str) or not pl.get("description").strip():
                errors.append(f"{plabel}: description missing/empty")
            if name not in declared:
                errors.append(f"{plabel}: lemma not declared in {path}")
            elif declared[name]["kind"] != "all-traces":
                errors.append(f"{plabel}: declared lemma kind is {declared[name]['kind']}, expected all-traces")
            prop_names.add(name)
            ex = pl.get("executability")
            if not isinstance(ex, list) or not ex or any(not isinstance(x, str) for x in ex):
                errors.append(f"{plabel}: executability witness list missing/empty")
                ex = []
            for en in ex:
                if en not in declared:
                    errors.append(f"{plabel}: executability lemma {en} not declared in {path}")
                elif declared[en]["kind"] != "exists-trace":
                    errors.append(f"{plabel}: executability lemma {en} is not exists-trace")
                exec_names.add(en)
            mutant = pl.get("mutant")
            if (not isinstance(mutant, str) or not mutant.startswith("security/tamarin/mutants/")
                    or not mutant.endswith(".spthy")):
                errors.append(f"{plabel}: invalid mutant path {mutant!r}")
                mutant = None
            elif mutant in seen_mutants:
                errors.append(f"{plabel}: duplicate mutant path {mutant}")
            else:
                seen_mutants.add(mutant)
                mtext = _read(root, mutant, file_texts)
                if mtext is None:
                    errors.append(f"{plabel}: mutant file missing {mutant}")
                elif mtext == text:
                    errors.append(f"{plabel}: mutant is identical to theory {path}")
                else:
                    mdecl = parse_theory_lemmas(mtext)
                    if name not in mdecl:
                        errors.append(f"{plabel}: mutant does not declare target lemma {name}")
                    elif mdecl[name]["kind"] != "all-traces":
                        errors.append(f"{plabel}: mutant target lemma kind must be all-traces")
            mopts = _validate_options(pl.get("mutant_options", []), f"{plabel} mutant_options", errors, allow_bound=True)
            mnote = pl.get("mutant_options_note")
            if mopts and (not isinstance(mnote, str) or not mnote.strip()):
                errors.append(f"{plabel}: mutant_options_note required when mutant_options is non-empty")
            if "mutant_options_note" in pl and (not isinstance(mnote, str) or not mnote.strip()):
                errors.append(f"{plabel}: mutant_options_note must be non-empty when present")
            claims = pl.get("claim_ids")
            if not isinstance(claims, list) or not claims or any(not isinstance(x, str) or not x for x in claims):
                errors.append(f"{plabel}: claim_ids missing/empty")
                claims = []
            norm_props.append({
                "lemma_id": lid, "lemma": name, "kind": "all-traces",
                "executability": list(ex), "mutant": mutant,
                "mutant_options": list(mopts), "description": pl.get("description"),
                "claim_ids": list(claims),
            })
        for name, info in sorted(declared.items()):
            if info["kind"] == "all-traces" and name not in prop_names:
                errors.append(f"{label}: unregistered all-traces lemma {name}")
            if info["kind"] == "exists-trace" and name not in exec_names:
                errors.append(f"{label}: unreferenced exists-trace lemma {name}")
        witness = sorted(exec_names)
        normalized["theories"].append({
            "theory_id": tid, "path": path, "description": t.get("description"),
            "scope_note": t.get("scope_note"),
            "property_options": list(prop_opts), "executability_options": list(exec_opts),
            "executability_option_note": note,
            "property_lemmas": norm_props,
            "witness_lemmas": witness,
        })
    return normalized, errors


def load_registry(root: Path = ROOT, file_texts=None):
    path = Path(root) / REGISTRY_REL
    if not path.is_file():
        return None, ["spec/tamarin.yaml missing"]
    try:
        doc = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
    except Exception as exc:
        return None, [f"spec/tamarin.yaml invalid YAML: {type(exc).__name__}"]
    return validate_registry(Path(root), doc, file_texts=file_texts)
