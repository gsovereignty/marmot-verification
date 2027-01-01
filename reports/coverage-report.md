# Coverage report

As of: 2027-01-01

This report is generated from the v3 registries (`spec/obligations.yaml`,
`spec/obligations-triage.yaml`, `spec/properties.yaml`, `spec/claims.yaml`,
`tla/cfg/bounds.yaml`). Coverage is accounting, not assurance.

## Obligation coverage

- Total obligations: 2398 (normative 1528, draft 870)
- Triaged normative obligations: 1528/1528 (untriaged 0); human-reviewed 0, agent-checked 1528
- Dispositions (total): verified 654, tested 151, inherited 0, out-of-scope 376, uncovered 1217
- Dispositions (normative): verified 654, tested 151, inherited 0, out-of-scope 376, uncovered 347
- Dispositions (draft): verified 0, tested 0, inherited 0, out-of-scope 0, uncovered 870 (draft documents are excluded from assurance)
- Verified obligations: 654 owned by a formal property, 0 not yet owned

## Triage classes

- Normative: {'state-machine': 762, 'crypto': 68, 'encoding': 277, 'interop': 47, 'advisory': 133, 'meta': 241}
- Draft: {'state-machine': 0, 'crypto': 0, 'encoding': 0, 'interop': 0, 'advisory': 0, 'meta': 0}

## Per-document triage

| Document | Normative | Verified | Tested | Inherited | Out-of-scope | Uncovered | Draft | Draft uncovered |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `README.md` | 7 | 1 | 0 | 0 | 6 | 0 | 0 | 0 |
| `app-components/README.md` | 96 | 56 | 11 | 0 | 28 | 1 | 0 | 0 |
| `app-components/account-devices-v1.md` | 29 | 26 | 0 | 0 | 2 | 1 | 0 | 0 |
| `app-components/account-identity-proof-v2.md` | 35 | 30 | 4 | 0 | 0 | 1 | 0 | 0 |
| `app-components/account-identity-proof-v3.md` | 0 | 0 | 0 | 0 | 0 | 98 | 98 | 98 |
| `app-components/admin-policy-v1.md` | 20 | 20 | 0 | 0 | 0 | 0 | 0 | 0 |
| `app-components/agent-text-stream-quic-v1.md` | 34 | 19 | 2 | 0 | 7 | 6 | 0 | 0 |
| `app-components/device-roster-v1.md` | 0 | 0 | 0 | 0 | 0 | 27 | 27 | 27 |
| `app-components/device-tag-v1.md` | 0 | 0 | 0 | 0 | 0 | 19 | 19 | 19 |
| `app-components/group-avatar-url-v1.md` | 12 | 7 | 3 | 0 | 2 | 0 | 0 | 0 |
| `app-components/group-blossom-image-v1.md` | 14 | 11 | 1 | 0 | 2 | 0 | 0 | 0 |
| `app-components/group-encrypted-media-v2.md` | 16 | 8 | 7 | 0 | 1 | 0 | 0 | 0 |
| `app-components/group-lifecycle-v1.md` | 8 | 6 | 1 | 0 | 1 | 0 | 0 | 0 |
| `app-components/group-profile-v1.md` | 6 | 3 | 1 | 0 | 2 | 0 | 0 | 0 |
| `app-components/group-reinit-v1.md` | 0 | 0 | 0 | 0 | 0 | 19 | 19 | 19 |
| `app-components/leaf-instance-v1.md` | 0 | 0 | 0 | 0 | 0 | 12 | 12 | 12 |
| `app-components/message-retention-v1.md` | 7 | 5 | 1 | 0 | 1 | 0 | 0 | 0 |
| `app-components/nostr-routing-v1.md` | 24 | 18 | 0 | 0 | 4 | 2 | 0 | 0 |
| `app-components/nostr-welcome-wrap-key-v1.md` | 0 | 0 | 0 | 0 | 0 | 29 | 29 | 29 |
| `features/README.md` | 4 | 0 | 0 | 0 | 4 | 0 | 0 | 0 |
| `features/account-sync.md` | 0 | 0 | 0 | 0 | 0 | 115 | 115 | 115 |
| `features/agents-in-chats.md` | 206 | 33 | 8 | 0 | 58 | 107 | 0 | 0 |
| `features/content-moderation.md` | 0 | 0 | 0 | 0 | 0 | 18 | 18 | 18 |
| `features/device-group.md` | 0 | 0 | 0 | 0 | 0 | 214 | 214 | 214 |
| `features/device-pairing.md` | 0 | 0 | 0 | 0 | 0 | 151 | 151 | 151 |
| `features/encrypted-media.md` | 29 | 15 | 9 | 0 | 5 | 0 | 0 | 0 |
| `features/group-reinit.md` | 0 | 0 | 0 | 0 | 0 | 36 | 36 | 36 |
| `features/push-notifications.md` | 99 | 1 | 0 | 0 | 7 | 126 | 35 | 126 |
| `features/ratchet-tree-reference.md` | 0 | 0 | 0 | 0 | 0 | 39 | 39 | 39 |
| `foundation/README.md` | 2 | 0 | 0 | 0 | 2 | 0 | 0 | 0 |
| `foundation/application-messages.md` | 29 | 6 | 5 | 0 | 17 | 1 | 0 | 0 |
| `foundation/authorization-proofs.md` | 25 | 6 | 6 | 0 | 5 | 8 | 0 | 0 |
| `foundation/canonical-encoding.md` | 38 | 1 | 20 | 0 | 9 | 8 | 0 | 0 |
| `foundation/conformance.md` | 27 | 2 | 0 | 0 | 15 | 10 | 0 | 0 |
| `foundation/errors.md` | 12 | 3 | 0 | 0 | 3 | 6 | 0 | 0 |
| `foundation/identity.md` | 15 | 9 | 1 | 0 | 4 | 1 | 0 | 0 |
| `foundation/key-packages.md` | 62 | 25 | 3 | 0 | 6 | 28 | 0 | 0 |
| `foundation/mls-protocol.md` | 24 | 1 | 8 | 0 | 15 | 0 | 0 | 0 |
| `foundation/registries.md` | 93 | 0 | 8 | 0 | 78 | 7 | 0 | 0 |
| `foundation/wire-envelopes.md` | 8 | 5 | 0 | 0 | 3 | 0 | 0 | 0 |
| `layout.md` | 8 | 0 | 0 | 0 | 8 | 0 | 0 | 0 |
| `principles.md` | 31 | 2 | 0 | 0 | 29 | 0 | 0 | 0 |
| `protocol-core/README.md` | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |
| `protocol-core/convergence.md` | 62 | 56 | 1 | 0 | 1 | 4 | 0 | 0 |
| `protocol-core/durability.md` | 46 | 34 | 0 | 0 | 2 | 10 | 0 | 0 |
| `protocol-core/group-messaging.md` | 8 | 8 | 0 | 0 | 0 | 0 | 0 | 0 |
| `protocol-core/group-setup.md` | 44 | 38 | 1 | 0 | 5 | 0 | 0 | 0 |
| `protocol-core/group-state.md` | 25 | 25 | 0 | 0 | 0 | 0 | 0 | 0 |
| `protocol-core/inbound-processing.md` | 19 | 19 | 0 | 0 | 0 | 0 | 0 | 0 |
| `protocol-core/joining.md` | 42 | 30 | 0 | 0 | 7 | 5 | 0 | 0 |
| `protocol-core/member-departure.md` | 57 | 42 | 0 | 0 | 6 | 9 | 0 | 0 |
| `protocol-core/publish-lifecycle.md` | 9 | 6 | 0 | 0 | 3 | 0 | 0 | 0 |
| `protocol-core/reinit.md` | 0 | 0 | 0 | 0 | 0 | 58 | 58 | 58 |
| `protocol-core/retained-history.md` | 15 | 11 | 0 | 0 | 2 | 2 | 0 | 0 |
| `transports/README.md` | 4 | 0 | 0 | 0 | 4 | 0 | 0 | 0 |
| `transports/nostr.md` | 176 | 65 | 50 | 0 | 22 | 39 | 0 | 0 |

## Zero-verified documents

### Normative documents with no verified obligation (5)

- `features/README.md`: 4 normative obligation(s), 0 verified
- `foundation/README.md`: 2 normative obligation(s), 0 verified
- `foundation/registries.md`: 93 normative obligation(s), 0 verified
- `layout.md`: 8 normative obligation(s), 0 verified
- `transports/README.md`: 4 normative obligation(s), 0 verified

### Draft documents (14)

- `app-components/account-identity-proof-v3.md`: 98 draft obligation(s)
- `app-components/device-roster-v1.md`: 27 draft obligation(s)
- `app-components/device-tag-v1.md`: 19 draft obligation(s)
- `app-components/group-reinit-v1.md`: 19 draft obligation(s)
- `app-components/leaf-instance-v1.md`: 12 draft obligation(s)
- `app-components/nostr-welcome-wrap-key-v1.md`: 29 draft obligation(s)
- `features/account-sync.md`: 115 draft obligation(s)
- `features/content-moderation.md`: 18 draft obligation(s)
- `features/device-group.md`: 214 draft obligation(s)
- `features/device-pairing.md`: 151 draft obligation(s)
- `features/group-reinit.md`: 36 draft obligation(s)
- `features/push-notifications.md`: 35 draft obligation(s)
- `features/ratchet-tree-reference.md`: 39 draft obligation(s)
- `protocol-core/reinit.md`: 58 draft obligation(s)

## Properties with no owning obligations

Count: 0


## Observation properties (labelled observation; no owning obligation)

Count: 24

- P-AGENT-KEY-01
- P-AGENT-SETTING-01
- P-AMB-PAYLOAD-01
- P-AMB-REINIT-01
- P-AUTHZ-DISP-01
- P-AUTHZ-TERMINAL-01
- P-CONF-TRACE-01
- P-CONV-DEPTH-01
- P-CONV-FORK-01
- P-CONV-LIVE-01
- P-CONV-LIVENESS-02
- P-CONV-LIVENESS-03
- P-CONV-LIVENESS-04
- P-INB-LIVENESS-01
- P-INB-LIVENESS-02
- P-INB-LIVENESS-03
- P-PAY-WITNESS-01
- P-PUB-LIVENESS-01
- P-PUB-LIVENESS-02
- P-PUB-LIVENESS-03
- P-REINIT-ATOMIC-01
- P-REINIT-DEADLINE-01
- P-REINIT-WELCOME-01
- P-WIT-DISTINCT-01

## Models not bound to any property

Count: 0 of 30 model(s): none

## Claim registers

- v2 generated spec/claims.yaml: 15 claims (8 active)
- Legacy v1 claims/claims/*.yaml: 37 claims (0 active; retired/deprecated because the legacy evidence/ directory is gitignored and absent)

## Non-claims

Coverage is accounting, not assurance. Agent triage records are not human-reviewed; draft evidence,
uncovered obligations, trace witnesses, bounded invariant simulation, ambiguity probes and
reference-oracle self-tests do not count as assurance. No implementation, cryptographic, privacy
or universal protocol claim is established.
