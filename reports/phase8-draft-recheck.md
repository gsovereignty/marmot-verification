# Phase 8 draft-document recheck at the pinned specification

Date: 2026-12-31 (UTC). Normative pin: `spec-source/` at
`2f213a42850c67d60b731e7b6a6c2161bdc13956`.

## Check performed

Every document under `spec-source/` (excluding `spec-source/ideas/`) was
scanned for its status line at the pin. The generated obligation registry
`spec/obligations.yaml` records 1,711 obligations: 1,081 normative
(665 verified, 151 tested, 265 out-of-scope, 0 uncovered) and 630 draft
(uncovered, not counted as assurance). The 630 draft obligations come from the
14 documents below.

| Draft document | Status at pin | Draft obligations |
| --- | --- | ---: |
| `app-components/account-identity-proof-v3.md` | `draft` | 64 |
| `app-components/device-roster-v1.md` | `draft` | 27 |
| `app-components/device-tag-v1.md` | `draft` | 11 |
| `app-components/group-reinit-v1.md` | `draft` | 19 |
| `app-components/leaf-instance-v1.md` | `draft` | 12 |
| `app-components/nostr-welcome-wrap-key-v1.md` | `draft` | 26 |
| `features/account-sync.md` | `draft` | 36 |
| `features/content-moderation.md` | `draft` | 18 |
| `features/device-group.md` | `draft` | 182 |
| `features/device-pairing.md` | `draft` | 25 |
| `features/group-reinit.md` | `draft` | 30 |
| `features/push-notifications.md` | `adopted (marmot-push-v1); draft (marmot-push-v2)` | 110 |
| `features/ratchet-tree-reference.md` | `draft` | 30 |
| `protocol-core/reinit.md` | `draft` | 40 |

Total: 630 draft obligations, all dispositioned `uncovered` and not counted.

## Result

- All 14 documents are still draft at the pin (none has become normative), so
  no draft obligation re-enters Phase 1.
- `features/push-notifications.md` carries a mixed status: the v1 surface is
  adopted while v2 is draft. Its extracted obligations are recorded as
  `status: draft` and remain uncovered; the adopted-v1 portion is not
  separately promoted by this recheck, and no obligation was reclassified.
- Draft models/properties already in the repository remain labelled
  `status: draft` and never count as assurance. At the pin,
  `spec/properties.yaml` has four draft properties:
  `P-REINIT-DEADLINE-01`, `P-REINIT-ATOMIC-01`, `P-REINIT-WELCOME-01`
  (model `protocol/reinit.qnt`) and `P-AMB-REINIT-01`
  (`oracle/variants/reinit_offer_variants.py`, property status draft, covered
  by Finding AMB-REINIT-01).
- Per instructions, no new draft-document models or properties were added
  because the maintainer has not asked for them.
