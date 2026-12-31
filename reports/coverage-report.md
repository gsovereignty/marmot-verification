# Coverage report

As of: 2026-12-31

This report is generated from the v3 registries (`spec/obligations.yaml`,
`spec/obligations-triage.yaml`, `spec/properties.yaml`, `spec/claims.yaml`,
`tla/cfg/bounds.yaml`). Coverage is accounting, not assurance.

## Obligation coverage

- Total obligations: 1711 (normative 1081, draft 630)
- Triaged normative obligations: 1081/1081 (untriaged 0); human-reviewed 0, agent-checked 1081
- Dispositions (total): verified 665, tested 151, inherited 0, out-of-scope 265, uncovered 630
- Dispositions (normative): verified 665, tested 151, inherited 0, out-of-scope 265, uncovered 0
- Dispositions (draft): verified 0, tested 0, inherited 0, out-of-scope 0, uncovered 630 (draft documents are excluded from assurance)
- Verified obligations: 36 owned by a formal property, 629 not yet owned

## Triage classes

- Normative: {'state-machine': 638, 'crypto': 33, 'encoding': 135, 'interop': 13, 'advisory': 137, 'meta': 125}
- Draft: {'state-machine': 0, 'crypto': 0, 'encoding': 0, 'interop': 0, 'advisory': 0, 'meta': 0}

## Per-document triage

| Document | Normative | Verified | Tested | Inherited | Out-of-scope | Uncovered | Draft | Draft uncovered |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `README.md` | 7 | 1 | 0 | 0 | 6 | 0 | 0 | 0 |
| `app-components/README.md` | 93 | 54 | 11 | 0 | 28 | 0 | 0 | 0 |
| `app-components/account-devices-v1.md` | 28 | 26 | 0 | 0 | 2 | 0 | 0 | 0 |
| `app-components/account-identity-proof-v2.md` | 35 | 30 | 4 | 0 | 1 | 0 | 0 | 0 |
| `app-components/account-identity-proof-v3.md` | 0 | 0 | 0 | 0 | 0 | 64 | 64 | 64 |
| `app-components/admin-policy-v1.md` | 20 | 20 | 0 | 0 | 0 | 0 | 0 | 0 |
| `app-components/agent-text-stream-quic-v1.md` | 31 | 19 | 2 | 0 | 10 | 0 | 0 | 0 |
| `app-components/device-roster-v1.md` | 0 | 0 | 0 | 0 | 0 | 27 | 27 | 27 |
| `app-components/device-tag-v1.md` | 0 | 0 | 0 | 0 | 0 | 11 | 11 | 11 |
| `app-components/group-avatar-url-v1.md` | 12 | 7 | 3 | 0 | 2 | 0 | 0 | 0 |
| `app-components/group-blossom-image-v1.md` | 14 | 11 | 1 | 0 | 2 | 0 | 0 | 0 |
| `app-components/group-encrypted-media-v2.md` | 16 | 8 | 7 | 0 | 1 | 0 | 0 | 0 |
| `app-components/group-lifecycle-v1.md` | 8 | 6 | 1 | 0 | 1 | 0 | 0 | 0 |
| `app-components/group-profile-v1.md` | 6 | 3 | 1 | 0 | 2 | 0 | 0 | 0 |
| `app-components/group-reinit-v1.md` | 0 | 0 | 0 | 0 | 0 | 19 | 19 | 19 |
| `app-components/leaf-instance-v1.md` | 0 | 0 | 0 | 0 | 0 | 12 | 12 | 12 |
| `app-components/message-retention-v1.md` | 7 | 5 | 1 | 0 | 1 | 0 | 0 | 0 |
| `app-components/nostr-routing-v1.md` | 22 | 18 | 0 | 0 | 4 | 0 | 0 | 0 |
| `app-components/nostr-welcome-wrap-key-v1.md` | 0 | 0 | 0 | 0 | 0 | 26 | 26 | 26 |
| `features/README.md` | 4 | 0 | 0 | 0 | 4 | 0 | 0 | 0 |
| `features/account-sync.md` | 0 | 0 | 0 | 0 | 0 | 36 | 36 | 36 |
| `features/agents-in-chats.md` | 70 | 31 | 8 | 0 | 31 | 0 | 0 | 0 |
| `features/content-moderation.md` | 0 | 0 | 0 | 0 | 0 | 18 | 18 | 18 |
| `features/device-group.md` | 0 | 0 | 0 | 0 | 0 | 182 | 182 | 182 |
| `features/device-pairing.md` | 0 | 0 | 0 | 0 | 0 | 25 | 25 | 25 |
| `features/encrypted-media.md` | 29 | 15 | 9 | 0 | 5 | 0 | 0 | 0 |
| `features/group-reinit.md` | 0 | 0 | 0 | 0 | 0 | 30 | 30 | 30 |
| `features/push-notifications.md` | 0 | 0 | 0 | 0 | 0 | 110 | 110 | 110 |
| `features/ratchet-tree-reference.md` | 0 | 0 | 0 | 0 | 0 | 30 | 30 | 30 |
| `foundation/README.md` | 2 | 0 | 0 | 0 | 2 | 0 | 0 | 0 |
| `foundation/application-messages.md` | 29 | 6 | 5 | 0 | 18 | 0 | 0 | 0 |
| `foundation/authorization-proofs.md` | 15 | 5 | 6 | 0 | 4 | 0 | 0 | 0 |
| `foundation/canonical-encoding.md` | 30 | 1 | 20 | 0 | 9 | 0 | 0 | 0 |
| `foundation/conformance.md` | 8 | 2 | 0 | 0 | 6 | 0 | 0 | 0 |
| `foundation/errors.md` | 8 | 5 | 0 | 0 | 3 | 0 | 0 | 0 |
| `foundation/identity.md` | 15 | 9 | 1 | 0 | 5 | 0 | 0 | 0 |
| `foundation/key-packages.md` | 55 | 46 | 3 | 0 | 6 | 0 | 0 | 0 |
| `foundation/mls-protocol.md` | 24 | 1 | 8 | 0 | 15 | 0 | 0 | 0 |
| `foundation/registries.md` | 15 | 0 | 8 | 0 | 7 | 0 | 0 | 0 |
| `foundation/wire-envelopes.md` | 8 | 5 | 0 | 0 | 3 | 0 | 0 | 0 |
| `layout.md` | 8 | 0 | 0 | 0 | 8 | 0 | 0 | 0 |
| `principles.md` | 31 | 2 | 0 | 0 | 29 | 0 | 0 | 0 |
| `protocol-core/README.md` | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |
| `protocol-core/convergence.md` | 47 | 45 | 1 | 0 | 1 | 0 | 0 | 0 |
| `protocol-core/durability.md` | 41 | 39 | 0 | 0 | 2 | 0 | 0 | 0 |
| `protocol-core/group-messaging.md` | 8 | 8 | 0 | 0 | 0 | 0 | 0 | 0 |
| `protocol-core/group-setup.md` | 44 | 38 | 1 | 0 | 5 | 0 | 0 | 0 |
| `protocol-core/group-state.md` | 21 | 21 | 0 | 0 | 0 | 0 | 0 | 0 |
| `protocol-core/inbound-processing.md` | 19 | 19 | 0 | 0 | 0 | 0 | 0 | 0 |
| `protocol-core/joining.md` | 29 | 23 | 0 | 0 | 6 | 0 | 0 | 0 |
| `protocol-core/member-departure.md` | 57 | 48 | 0 | 0 | 9 | 0 | 0 | 0 |
| `protocol-core/publish-lifecycle.md` | 9 | 6 | 0 | 0 | 3 | 0 | 0 | 0 |
| `protocol-core/reinit.md` | 0 | 0 | 0 | 0 | 0 | 40 | 40 | 40 |
| `protocol-core/retained-history.md` | 13 | 11 | 0 | 0 | 2 | 0 | 0 | 0 |
| `transports/README.md` | 4 | 0 | 0 | 0 | 4 | 0 | 0 | 0 |
| `transports/nostr.md` | 138 | 70 | 50 | 0 | 18 | 0 | 0 | 0 |

## Zero-verified documents

### Normative documents with no verified obligation (5)

- `features/README.md`: 4 normative obligation(s), 0 verified
- `foundation/README.md`: 2 normative obligation(s), 0 verified
- `foundation/registries.md`: 15 normative obligation(s), 0 verified
- `layout.md`: 8 normative obligation(s), 0 verified
- `transports/README.md`: 4 normative obligation(s), 0 verified

### Draft documents (14)

- `app-components/account-identity-proof-v3.md`: 64 draft obligation(s)
- `app-components/device-roster-v1.md`: 27 draft obligation(s)
- `app-components/device-tag-v1.md`: 11 draft obligation(s)
- `app-components/group-reinit-v1.md`: 19 draft obligation(s)
- `app-components/leaf-instance-v1.md`: 12 draft obligation(s)
- `app-components/nostr-welcome-wrap-key-v1.md`: 26 draft obligation(s)
- `features/account-sync.md`: 36 draft obligation(s)
- `features/content-moderation.md`: 18 draft obligation(s)
- `features/device-group.md`: 182 draft obligation(s)
- `features/device-pairing.md`: 25 draft obligation(s)
- `features/group-reinit.md`: 30 draft obligation(s)
- `features/push-notifications.md`: 110 draft obligation(s)
- `features/ratchet-tree-reference.md`: 30 draft obligation(s)
- `protocol-core/reinit.md`: 40 draft obligation(s)

## Properties with no owning obligations

Count: 20

- P-AGENT-KEY-01
- P-AGENT-SETTING-01
- P-AGENT-TAG-01
- P-AMB-PAYLOAD-01
- P-AMB-REINIT-01
- P-AUTHZ-DISP-01
- P-AUTHZ-TERMINAL-01
- P-CONF-TRACE-01
- P-CONV-DEPTH-01
- P-CONV-FORK-01
- P-CONV-LIVE-01
- P-INB-AUTH-01
- P-LIFE-TERM-01
- P-LIFE-TRANS-01
- P-PAY-CANON-01
- P-PAY-WITNESS-01
- P-REINIT-ATOMIC-01
- P-REINIT-DEADLINE-01
- P-REINIT-WELCOME-01
- P-WIT-DISTINCT-01

## Models not bound to any property

Count: 4 of 14 model(s): identity, keypackages, publication, welcome

## Claim registers

- v2 generated spec/claims.yaml: 15 claims (8 active)
- Legacy v1 claims/claims/*.yaml: 37 claims (0 active; retired/deprecated because the legacy evidence/ directory is gitignored and absent)

## Non-claims

Coverage is accounting, not assurance. Agent triage records are not human-reviewed; draft evidence,
uncovered obligations, trace witnesses, bounded invariant simulation, ambiguity probes and
reference-oracle self-tests do not count as assurance. No implementation, cryptographic, privacy
or universal protocol claim is established.
