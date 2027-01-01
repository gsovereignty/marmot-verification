# Finding AMB-PAYLOAD-01 — canonical payload JSON: semantic-lax vs byte-strict decoding

Date: 2026-12-31 (UTC). Normative pin: `spec-source/` at
`2f213a42850c67d60b730e7b6a6c2161bdc13956`.
Ambiguity: `AMB-PAYLOAD-01`, property `P-AMB-PAYLOAD-01`, source finding
`P-05`, regression `REG-P-05`. Resolution status: unresolved. Both upstream
documents are Status: adopted.

## Upstream clauses involved

- `foundation/application-messages.md` L56-61:
  > Decoders MUST reject a payload that:
  > - contains a `sig` member;
  > - contains an unknown top-level member;
  > - contains duplicate object keys;
  > - has an `id` that does not match the canonical Nostr event id computed from the other members ("Shape" above).
- `foundation/application-messages.md` L65-66:
  > If a future message kind needs binary content, canonical JSON, or another encoding rule, that rule belongs in the
  > message-kind document and MUST name the exact bytes carried inside MLS.
- `foundation/canonical-encoding.md` L84-85:
  > A decoder of signed, hashed, replay-stored, equality-compared, or state-selecting Marmot bytes MUST reject input whose
  > bytes differ from the canonical re-encoding of the decoded value. A decoder MUST NOT trim, case-fold, normalize,
  > deduplicate, reorder, or otherwise rewrite a value while decoding it.
- `protocol-core/convergence.md` L284-286:
  > An app-payload witness is an MLS application message whose Marmot app payload decrypts against a candidate branch state
  > at one of that branch's branch epochs and passes the complete payload checks in
  > [../foundation/application-messages.md](../foundation/application-messages.md), including canonical structural
  > decoding and receiver authentication requiring the inner author identity to equal the Marmot account identity
  > authenticated by the MLS sender leaf.

## Minimal scenario and trace

The ambiguity probe compares two parameterized readings of the same reference
oracle:

- `semantic_lax` (reference default, owning document): reject only the four
  conditions in application-messages.md L56-61; key order/whitespace do not
  cause rejection and canonical JSON is deferred (L65-66).
- `byte_strict`: additionally require payload bytes to equal canonical
  re-encoding per canonical-encoding.md L84-85 and the canonical structural
  decoding phrase in convergence.md L285-286.

Minimal witness (case index 1 from
`python3 scripts/ambiguity_check.py --only AMB-PAYLOAD-01 --offline --json`;
witness digest `8f9326605b7d0eca33c742a5c42e263d25f5c88e27641793a76dc8488d39a45f`):

- canonical tip epoch 8, base/fork epoch 7, retained anchor 3;
- branch `b1`, fork epoch 7, tip epoch 9;
- app message `a1` at MLS epoch 8, decryptable on `b1`, kind `app`,
  `payload_canonical = false`, `payload_has_sig = false`.

Variant outputs:

- `semantic_lax`: message result `{"a1": "accepted"}`; winner `b1`;
  variant digest `3c49c7ff0ad1fcee0f16de85757d785eca8ae918a4fb0e998c8557df3e37be5f`.
- `byte_strict`: message result `{"a1": null}` (rejected); winner `b1`;
  variant digest `bfc59114e6e2c6d34c8964df7271414e7d64294e938c82284a76c48aa9e95733`.

Across the probe's 200 generated cases, 87 differ between the variants.

## When it does and does not occur

- Occurs for a structurally valid payload whose bytes are not canonical JSON
  (for example non-canonical key order or whitespace): `semantic_lax` accepts
  it, `byte_strict` rejects it. It also affects witness validity/score for
  witnesses marked valid but not canonically serialized.
- Does not occur for canonical payload bytes (both accept when otherwise
  valid), or for payloads rejected under both readings (sig member present,
  unknown top-level member, duplicate keys, mismatched id), or when the
  message neither affects delivery nor witness quorum.

## Suggested clarification

Application-messages.md says the decoder MUST reject only the four listed
conditions and explicitly defers canonical JSON (L56-66), while
canonical-encoding.md L84-85 requires canonical bytes for state-selecting
Marmot bytes and convergence.md L285-286 says witnesses require canonical
structural decoding. Ask upstream to state explicitly whether app payload
JSON is in canonical-encoding.md's scope now (so the four-condition list is
incomplete), or whether canonical structural decoding in convergence.md means
something weaker than canonical JSON byte equality. Until resolved, the
reference oracle keeps the owning-document reading `semantic_lax` and the
probe remains a regression.
