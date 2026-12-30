# Contract: external acknowledgements

Version: 1.0 (M0). Sign-off: formal lead + maintainer. Normative owners: `protocol-core/publish-lifecycle.md`, `transports/nostr.md`, `foundation/wire-envelopes.md`.

## Declared symbols

`PublishAttempt(obligation_bytes) -> attempt_id`; `PublishAckSuccess(attempt)`: transport accepted the exact bytes for the required targets; `PublishAckFailure(attempt)`: explicit failure or no observed acceptance; `TransportRetain`: transport-side retention, not assumed; `InboundDelivery`: bytes become available, not necessarily authentic or complete.

## Semantics

An acknowledgement proves only the specified transport-level acceptance; it does not prove honest long-term retention, recipient delivery or global finality. Uncertainty about whether bytes were accepted is represented as a durable pending obligation and must not be interpreted as success or failure without a definitive signal. A failure/no-attempt signal does not erase a possibly accepted obligation. Retry uses the exact obligation bytes and stable identity.

## Prohibited idealizations

No assumption of honest relays (A7), no reliable delivery, no liveness from timers or acknowledgements, no relay retention guarantee, no metadata privacy.
