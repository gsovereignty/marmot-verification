# Contract: durable recovery

Version: 1.0 (M0). Sign-off: formal lead + maintainer. Normative owners: `protocol-core/durability.md`, `protocol-core/publish-lifecycle.md`, `protocol-core/retained-history.md`, `protocol-core/reinit.md` (draft boundary).

## Declared symbols

`DurableRecord(fact)` atomic persistence; `Recover(fact)`; `Crash`; `Restart`; `EffectIdentity(commit, effect_kind)`; `ObservedApplicationEffect(identity)`; `RetainState(epoch)`; `EraseReleasedMaterial(epoch)`.

## Semantics

All facts in a durable record survive crash/restart; facts not durably committed do not become observable canonical state. Restart preserves unresolved publication obligations, staged local commits, local gates (`Leaving`, `Disbanding`, `Reinitializing`, removed/inactive), admitted/frozen convergence batches and state needed for observer-equivalent application effects. Effects have stable identities; re-emission may repeat transport bytes but cannot duplicate a visible application output. Retained history/material availability holds unless an explicit missing/corrupt event (A6) occurs; permanent loss of material inside the horizon enters `Unrecoverable` only when no verified repair path exists. `ReInit` atomic-erasure boundary assumes atomic persistence/erasure at this contract boundary; physical overwrite/storage encryption is not claimed.

## Prohibited idealizations

No SQLite/WAL durability proof, no atomic multi-file or FFI guarantee beyond declared boundary, no Rust async interleaving proof, no OS/backup erasure claim.
