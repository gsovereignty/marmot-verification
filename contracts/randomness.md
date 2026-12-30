# Contract: randomness

Version: 1.0 (M0). Sign-off: formal lead + security reviewer. Normative owners: `foundation/identity.md`, `foundation/key-packages.md`, `security-considerations.md` A2.

## Declared symbols

`FreshNonce()`; `FreshGroupId()`; `FreshSlotId()`; `FreshDeviceId()`; `FreshKeyPair()`; `KeyPackageRefDerive(...)`; `SuiteSlotDerive(d_primary, ciphersuite)`.

## Semantics

Protocol-required fresh ids/keys are assumed distinct from all previously generated values with negligible collision probability (A2). Derived slot ids are deterministic SHA-256 over the declared preimage and ciphersuite. Model values are symbolic identifiers representing freshness, not byte-level randomness. Private `init_key` material is never published.

## Prohibited idealizations

No proof of RNG quality, entropy, side channels, post-quantum randomness or collision resistance beyond A1/A2. No byte-level canonical encoding proof; vectors/fuzz are implementation-tested only.
