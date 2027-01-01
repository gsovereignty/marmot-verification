# Finding AMB-REINIT-01 — Draft ReInit commit validity depends on creator-private staged offers

Date: 2026-12-31 (UTC). Normative pin: `spec-source/` at
`2f213a42850c67d60b730e7b6a6c2161bdc13956`.
Ambiguity: `AMB-REINIT-01`, property `P-AMB-REINIT-01`, source finding
`P-06`, regression `REG-P-06`. Resolution status: unresolved;
`protocol-core/reinit.md` is Status: draft.

## Upstream clauses involved

- `protocol-core/reinit.md` L48-50:
  > `ReInit.extensions` MUST preserve carried group components from `G_old` (retaining `0x8011` whenever
  > `G_old` required `0x8011`, while `0x8009` MAY be omitted from `ReInit.extensions` only when `0x8011` is required in
  > `ReInit.extensions` and every staged leaf carries a valid `LeafNode[0x8011]`; replacing any prior `0x8010`
- `protocol-core/reinit.md` L258-259:
  > A member that refreshed its offer can hold several such offers ([../features/group-reinit.md](../features/group-reinit.md))
  > and cannot tell which one `primary_creator` staged until its `Welcome` arrives, so an earlier offer's expiry does not end
  > the member's wait while a later selectable offer is unexpired.

## Minimal scenario and trace

The ambiguity probe compares two parameterized readings:

- `creator_private_staged`: ReInit commit validity is evaluated over the
  creator-private staged offers; valid when every staged offer's leaf carries
  a valid `LeafNode[0x8011]` and old-leaf binding (L48-50).
- `receiver_observable`: commit validity depends only on what a non-creator
  receiver can observe (required `0x8011` extension and its own authenticated
  offer), because it cannot tell which offer was staged (L258-259).

Minimal witness (case index 1 from
`python3 scripts/ambiguity_check.py --only AMB-REINIT-01 --offline --json`;
witness digest `e7b3f4152b3dca189f9a62477f8b21f2f9fea1b953e41868ee492208b00bfbcf`):

- `staged_offers`: one offer with `leaf_node_8011_valid = true`,
  `old_leaf_bound = true`, `creator_private = true`;
- `observable_required_8011 = false`;
- `receiver_own_offer_authenticated = true`;
- `new_extensions_ok = true`, `welcome_predecessor_ok = true`,
  `abandonment_deadline_passed = false`.

Variant outputs:

- `creator_private_staged`: `{"valid": true, "reason": "creator_observable_all_staged"}`;
  variant digest `53350bb9647fba1efb9fbbfde24464ed3711d5c4f9b407c2d330c01abee0edb2`.
- `receiver_observable`: `{"valid": false, "reason": "required_8011_absent"}`;
  variant digest `a11a50a8c607dc26e9c7fa4394632e80879fdcda9168897b1b729b8535de52d5`.

Across the probe's 200 generated cases, 124 differ between the variants.

## When it does and does not occur

- Occurs when a ReInit commit omits `0x8009` (or relies on `0x8011` only
  inside staged leaves) while the staged leaf proofs are known only to
  `primary_creator` and the receiver cannot observe required `0x8011` or the
  staged leaf set; the creator-side reading accepts while a receiver-side
  reading rejects.
- Does not occur when `0x8011` is required and observable to receivers, when
  no staged offer exists or an offer fails the `LeafNode[0x8011]`/old-leaf
  binding under the creator reading (both readings reject), or on other
  rejection conditions such as new-extension failure, predecessor guard,
  abandonment deadline, or unauthenticated receiver offer.
- Because reinit.md is draft, this affects draft assurance only and is not
  counted as a normative defect.

## Suggested clarification

Ask upstream to define receiver-verifiable conditions for omitting `0x8009`
and accepting a ReInit commit, for example requiring `0x8011` in
`ReInit.extensions` (observable to every receiver) or carrying verifiable
commitments/proofs for the staged leaves so a non-creator can validate the
condition before its Welcome arrives. Also clarify that a non-creator cannot
be required to evaluate creator-private staged-offer facts.
