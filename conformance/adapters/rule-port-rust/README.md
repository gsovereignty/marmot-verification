# Standalone Rust rule port (schema 2.0)

**This is not an implementation adapter.** It is a second hand-written port of
this repository's obligation-case rules and exercises no Marmot implementation.
Agreement with the reference oracle is port-to-port agreement only.

Provenance: derived from the zero-dependency Rust adapter at
`../mdk/formal/adapter/src/main.rs` (local MDK checkout at commit
`a6431708cad3`, tree untracked in that checkout), and extended in this
repository to the schema-2.0 neutral trace contract and the `obligation_case`
scenario domain.

Limitation, stated explicitly: this adapter imports no MDK crate types, does
not link OpenMLS or any MDK library, and does not execute MDK's production
protocol engines. It is a standalone executable built from the Rust sources
under `src/` with `rustc -O --edition=2021`; it is the pinned MDK repository's
own adapter lineage, extended to exercise the tested obligation rule surface.
The five legacy schema-1.0 scenarios from the upstream adapter are not exposed
by this schema-2.0 build; non-`obligation_case` corpus domains are rejected
with a non-zero exit and an explicit unsupported-domain diagnostic.

The runner `conformance/adapters/run_rule_port_adapter.py`:

1. locates `rustc` (or `MARMOT_RUSTC_BIN`) with no network access;
2. compiles `src/main.rs` into a temporary directory (no workspace writes);
3. runs every `obligation_case` record in the generated corpus;
4. validates every emitted trace through `conformance/validate_trace.py`;
5. compares outcome and projection digest with the corpus expectation;
6. checks that an unsupported domain is rejected fail-closed;
7. compares against `conformance/adapters/rule-port-adapter-results.json`
   (`--check`) or records it (`--record`).

Any divergence between adapter and oracle is recorded in the results file's
`divergences` list and fails the check; none is suppressed.
