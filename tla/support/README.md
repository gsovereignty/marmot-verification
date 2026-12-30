# Vendored TLA+ support modules

`Apalache.tla` and `Variants.tla` are extracted verbatim from Apalache 0.62.4 `apalache.jar` (Apache-2.0, SHA-256 of jar `e5223915507b65cc5f1638bd037ede60f8a4fc1644aff46355779f9b05df9262`, see `toolchain.lock`). They are committed so the frozen generated TLA+ models can be type-checked/model-checked by pinned TLC without invoking Quint or Apalache (ADR-003 fallback). Do not hand-edit.
