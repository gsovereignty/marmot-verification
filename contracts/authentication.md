# Contract: authentication

Version: 1.0 (M0). Sign-off: formal lead + security reviewer. Normative owners: `foundation/identity.md`, `foundation/authorization-proofs.md`, `app-components/account-identity-proof-v2.md`, `app-components/account-identity-proof-v3.md` (draft), `protocol-core/joining.md`.

## Declared symbols

- `AccountKey`: Nostr secp256k1 x-only public key identifying an account.
- `LeafKey`: MLS signature public key bound to a leaf.
- `CredentialIdentity`: raw 32-byte account key in `BasicCredential`.
- `AccountProof`: `0x8009` v2 proof (and draft `0x8011` v3 proof); valid iff it verifies `AccountKey` authorizing `LeafKey` for the exact leaf credential.
- `SenderAuth`: MLS authenticated sender leaf identity and signature over the application message or Commit.
- `PairingProof` (M5 symbolic scope only): device pairing transcript authentication.

## Semantics

Accepted leaf requires a present, valid proof whose account equals the credential identity and whose leaf key equals the leaf signature key. Accepted message requires an accepted sender leaf, authenticated MLS sender signature and sender account/key equality with the credential leaf. An account key alone does not prove human consent or device approval. Proof verification and signature verification are atomic total functions at this contract boundary; failure rejects without state mutation.

## Prohibited idealizations and assumptions

A1 (selected cryptography), A2 (private-key custody/randomness), A3 (account signatures authorize account keys; intended party determined outside protocol). No cryptographic proof, no side-channel/FFI safety, no human identity verification, no post-compromise/PQ upgrade beyond A1. v3 account proof is draft-only and cannot support active claims.
