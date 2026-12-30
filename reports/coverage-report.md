# Coverage report

As of: 2026-12-31

This report is generated from the v2 registries (`spec/obligations.yaml`,
`spec/properties.yaml`, `spec/claims.yaml`, `tla/cfg/bounds.yaml`). Coverage is
accounting, not assurance.

## Obligation coverage

- Total obligations: 1571 (normative 997, draft 574)
- Mapped: 207 — normative 207, draft 0
- Mapping review: 0 substantively reviewed; 207 heuristic-unreviewed (keyword regex, not assurance)
- Uncovered: 1364 — normative 790, draft 574
- Draft-document obligations are always dispositioned uncovered (candidate property hints only); they never count as mapped coverage.

## Zero-coverage documents

### Normative documents with no mapped obligation (30)

- `README.md`: 5 normative obligation(s), 0 mapped
- `app-components/account-identity-proof-v2.md`: 24 normative obligation(s), 0 mapped
- `app-components/agent-text-stream-quic-v1.md`: 25 normative obligation(s), 0 mapped
- `app-components/group-avatar-url-v1.md`: 10 normative obligation(s), 0 mapped
- `app-components/group-blossom-image-v1.md`: 11 normative obligation(s), 0 mapped
- `app-components/group-encrypted-media-v2.md`: 13 normative obligation(s), 0 mapped
- `app-components/group-profile-v1.md`: 6 normative obligation(s), 0 mapped
- `app-components/message-retention-v1.md`: 6 normative obligation(s), 0 mapped
- `app-components/nostr-routing-v1.md`: 20 normative obligation(s), 0 mapped
- `changes.md`: 89 normative obligation(s), 0 mapped
- `features/README.md`: 4 normative obligation(s), 0 mapped
- `features/encrypted-media.md`: 24 normative obligation(s), 0 mapped
- `foundation/authorization-proofs.md`: 16 normative obligation(s), 0 mapped
- `foundation/conformance.md`: 8 normative obligation(s), 0 mapped
- `foundation/errors.md`: 7 normative obligation(s), 0 mapped
- `foundation/identity.md`: 15 normative obligation(s), 0 mapped
- `foundation/key-packages.md`: 45 normative obligation(s), 0 mapped
- `foundation/mls-protocol.md`: 22 normative obligation(s), 0 mapped
- `foundation/registries.md`: 11 normative obligation(s), 0 mapped
- `foundation/wire-envelopes.md`: 7 normative obligation(s), 0 mapped
- `layout.md`: 8 normative obligation(s), 0 mapped
- `principles.md`: 27 normative obligation(s), 0 mapped
- `protocol-core/README.md`: 1 normative obligation(s), 0 mapped
- `protocol-core/durability.md`: 36 normative obligation(s), 0 mapped
- `protocol-core/group-messaging.md`: 7 normative obligation(s), 0 mapped
- `protocol-core/group-setup.md`: 33 normative obligation(s), 0 mapped
- `protocol-core/joining.md`: 20 normative obligation(s), 0 mapped
- `protocol-core/publish-lifecycle.md`: 8 normative obligation(s), 0 mapped
- `transports/README.md`: 5 normative obligation(s), 0 mapped
- `transports/nostr.md`: 114 normative obligation(s), 0 mapped

### Draft documents with no mapped obligation (15)

- `app-components/account-identity-proof-v3.md`: 48 draft obligation(s), 0 mapped
- `app-components/device-roster-v1.md`: 14 draft obligation(s), 0 mapped
- `app-components/device-tag-v1.md`: 9 draft obligation(s), 0 mapped
- `app-components/group-reinit-v1.md`: 16 draft obligation(s), 0 mapped
- `app-components/leaf-instance-v1.md`: 10 draft obligation(s), 0 mapped
- `app-components/nostr-welcome-wrap-key-v1.md`: 22 draft obligation(s), 0 mapped
- `features/account-sync.md`: 51 draft obligation(s), 0 mapped
- `features/content-moderation.md`: 17 draft obligation(s), 0 mapped
- `features/device-group.md`: 158 draft obligation(s), 0 mapped
- `features/device-pairing.md`: 25 draft obligation(s), 0 mapped
- `features/group-reinit.md`: 20 draft obligation(s), 0 mapped
- `features/push-notifications.md`: 92 draft obligation(s), 0 mapped
- `features/ratchet-tree-reference.md`: 26 draft obligation(s), 0 mapped
- `protocol-core/reinit.md`: 23 draft obligation(s), 0 mapped
- `security-considerations.md`: 43 draft obligation(s), 0 mapped

## Properties with no owning obligations

Count: 10

- P-AMB-FORK-01
- P-AMB-PAYLOAD-01
- P-AMB-REINIT-01
- P-AMB-TIP-01
- P-CONF-TRACE-01
- P-CONV-DEPTH-01
- P-PAY-AGREE-01
- P-REINIT-ATOMIC-01
- P-REINIT-DEADLINE-01
- P-REINIT-WELCOME-01

## Models not bound to any property

Count: 4 of 14 model(s): identity, keypackages, publication, welcome

## Claim registers

- v2 generated spec/claims.yaml: 15 claims (11 active)
- Legacy v1 claims/claims/*.yaml: 37 claims (0 active; retired/deprecated because the legacy evidence/ directory is gitignored and absent)

## Non-claims

Coverage is accounting, not assurance. Heuristic mappings, draft evidence, uncovered obligations,
trace witnesses, bounded invariant simulation, ambiguity probes and reference-oracle self-tests
do not count as assurance. No implementation, cryptographic, privacy or universal protocol claim
is established.
