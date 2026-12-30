# Contract: MLS operations

Version: 1.0 (M0). Sign-off: formal lead + maintainer. Normative owners: `foundation/mls-protocol.md`, `protocol-core/*`, `foundation/key-packages.md`.

## Declared symbols

`MLSApplyCommit(parent, commit) -> resulting_state | validation_error`; `MLSValidateProposal`; `MLSApplyProposal`; `MLSExporter(epoch, label) -> key`; `MLSKeyPackageValidate`; `MLSWelcomeJoin`; `MLSReInitCommit`; `MLSResumptionPSK`; `MLSSign`/`MLSVerify`; `CanonicalEncode`.

## Semantics

These operations are atomic at the abstraction boundary relative to the durable-recovery contract: a successful call returns the complete authenticated resulting state and every validation failure returns no state change. Replay/reprocessing is pure over authenticated inputs. MLS library internals, wire encoding, OpenMLS behavior, SQLite/FFI calls and Rust interleaving are trusted implementation boundaries and are not verified in v1. Actions may use only symbols declared here and in the other six contracts.

## Prohibited idealizations

No assumption that the transport preserves order or delivers; no crypto proof; no codec verification; no post-quantum upgrade claim; no reasoning about TLS/MLS byte canonicalization beyond the canonical-encoding contract and implementation-tested vectors.
