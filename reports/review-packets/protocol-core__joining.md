# Independent review packet — protocol-core/joining.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 29; out-of-scope: 6, verified: 23.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `protocol-core/joining.md#behavior@L19-L20/1` | MUST | For Add commits after initial group creation, the inviter MUST wait for the Commit publish obligation to succeed before sending the Welcome. (`protocol-core/joining.md` L19-L20) | verified | P-JOIN-PUBLISH-01 |  |
| `protocol-core/joining.md#delivery@L63-L66/1` | MUST | An inviter whose Commit added several KeyPackages, including several of one account's ([../foundation/key-packages.md](../foundation/key-packages.md), "Selection and lifecycle"), MUST make one delivery for each of them, so that every added device receives a delivery naming its own KeyPackage. (`protocol-core/joining.md` L63-L66) | verified | P-JOIN-DELIVERIES-01 |  |
| `protocol-core/joining.md#delivery@L68-L69/2` | SHOULD | The Welcome in a delivery SHOULD contain only the `EncryptedGroupSecrets` entry for the KeyPackage the delivery names, and MUST when the delivery carries a ratchet tree reference. (`protocol-core/joining.md` L68-L69) | verified | P-JOIN-CONTENT-01 |  |
| `protocol-core/joining.md#delivery@L68-L69/2.2` | MUST | The Welcome in a delivery SHOULD contain only the `EncryptedGroupSecrets` entry for the KeyPackage the delivery names, and MUST when the delivery carries a ratchet tree reference. (`protocol-core/joining.md` L68-L69) | verified | P-JOIN-CONTENT-01 |  |
| `protocol-core/joining.md#delivery@L72-L72/3` | MUST | A receiver MUST accept an inline Welcome with one entry or with several. (`protocol-core/joining.md` L72-L72) | verified | P-JOIN-SOURCE-REJECT-01 |  |
| `protocol-core/joining.md#delivery@L76-L77/4` | MUST NOT | It MUST NOT let such a delivery prevent processing of a delivery that names its own KeyPackage. (`protocol-core/joining.md` L76-L77) | verified | P-JOIN-WRONGDEVICE-01 |  |
| `protocol-core/joining.md#delivery@L79-L79/5` | MUST NOT | The Welcome delivery envelope MUST NOT by itself choose group state. (`protocol-core/joining.md` L79-L79) | verified | P-JOIN-ENVELOPE-01 |  |
| `protocol-core/joining.md#failure-behavior@L183-L185/1` | MUST | If Welcome processing or any tentative validation through step 9 fails or is held for pin confirmation, the receiver MUST leave the referenced KeyPackage, its `init_key` and any retained `resumption_psk_secret` exactly as they were before processing. (`protocol-core/joining.md` L183-L185) | verified | P-JOIN-ATOMIC-01 |  |
| `protocol-core/joining.md#failure-behavior@L185-L186/2` | MAY | The inviter MAY retry or choose another KeyPackage. (`protocol-core/joining.md` L185-L186) | verified | P-JOIN-RETRY-01 |  |
| `protocol-core/joining.md#failure-behavior@L188-L189/3` | MUST NOT | A receiver MUST NOT let its refusal of one delivery stop it from processing another delivery of the same Welcome, unless that other delivery would necessarily be refused the same way. (`protocol-core/joining.md` L188-L189) | verified | P-JOIN-REFUSAL-01 |  |
| `protocol-core/joining.md#failure-behavior@L190-L191/5` | DECLARATIVE | A refusal that depends on anything else, such as the delivery's sender or timestamps, a ratchet tree reference it carries, or local state that can change, rejects only that delivery. (`protocol-core/joining.md` L190-L191) | verified | P-JOIN-REFUSAL-01 |  |
| `protocol-core/joining.md#failure-behavior@L192-L194/4` | MAY | A user's decision about the invitation itself, such as declining it after seeing its MLS-authenticated author, MAY apply to every delivery of the same Welcome. (`protocol-core/joining.md` L192-L194) | out-of-scope (User decision policy about declining an invitation; not a protocol state rule.) |  |  |
| `protocol-core/joining.md#failure-behavior@L196-L196/6` | DECLARATIVE | A receiver rejects the Welcome if: (`protocol-core/joining.md` L196-L196) | verified | P-JOIN-REJECT-01 |  |
| `protocol-core/joining.md#ratchet-tree-source@L44-L45/1` | MUST | The inviter MUST use the inline source unless every KeyPackage the Commit adds advertises `marmot.feature.ratchet_tree_reference.v1`. (`protocol-core/joining.md` L44-L45) | verified | P-JOIN-SOURCE-CHOICE-01 |  |
| `protocol-core/joining.md#ratchet-tree-source@L45-L46/2` | MUST | A joiner MUST reject a delivery that offers both sources or neither. (`protocol-core/joining.md` L45-L46) | verified | P-JOIN-SOURCE-REJECT-01 |  |
| `protocol-core/joining.md#receiving-flow@L104-L108/7` | DECLARATIVE | rejects the Welcome unless the author is authorized to add in the resulting group state: either the author is an active admin there, per the admin-policy component ([../app-components/admin-policy-v1.md](../app-components/admin-policy-v1.md)), or the author's account identity equals the receiver's own account identity and the resulting state requires `marmot.group.account-devices.v1` ([../app-components/account-devices-v1.md](../app-components/account-devices-v1.md)); (`protocol-core/joining.md` L104-L108) | verified | P-JOIN-AUTHOR-01 |  |
| `protocol-core/joining.md#receiving-flow@L109-L110/8` | DECLARATIVE | checks whether the client already retains the resulting MLS group id; outside a separately verified repair or rejoin path, it rejects a match without modifying the existing state or the referenced KeyPackage material. (`protocol-core/joining.md` L109-L110) | verified | P-JOIN-RETAINEDID-01 |  |
| `protocol-core/joining.md#receiving-flow@L123-L125/1` | MUST NOT | The operation MUST NOT durably create or replace group state, consume or rotate the referenced KeyPackage, delete its `init_key` material, or erase `resumption_psk_secret` unless every one of its checks succeeds. (`protocol-core/joining.md` L123-L125) | verified | P-JOIN-ATOMIC-01 |  |
| `protocol-core/joining.md#receiving-flow@L125-L127/2` | MUST | If the MLS Welcome-processing operation consumes KeyPackage material before exposing the resulting group id and state, the receiver MUST stage that mutation or provide equivalent rollback so rejection restores the exact pre-processing KeyPackage state and leaves any retained `resumption_psk_secret` intact. (`protocol-core/joining.md` L125-L127) | verified | P-JOIN-ROLLBACK-01 |  |
| `protocol-core/joining.md#receiving-flow@L134-L136/9` | DECLARATIVE | A delivery's sender authenticates the reference it carries, not the Welcome inside it, so every failure of the reference depends on the delivery and rejects that delivery only ("Failure behavior"). (`protocol-core/joining.md` L134-L136) | verified | P-JOIN-REFFAIL-01 |  |
| `protocol-core/joining.md#receiving-flow@L138-L139/3` | SHOULD | A new member SHOULD perform the post-join self-update before sending application payloads when feasible, and SHOULD do so promptly after joining. (`protocol-core/joining.md` L138-L139) | out-of-scope (Timing/UX recommendation ('before sending payloads when feasible', 'promptly'); not a precise state invariant.) |  |  |
| `protocol-core/joining.md#receiving-flow@L138-L139/3.2` | SHOULD | A new member SHOULD perform the post-join self-update before sending application payloads when feasible, and SHOULD do so promptly after joining. (`protocol-core/joining.md` L138-L139) | out-of-scope (Timing/UX recommendation ('before sending payloads when feasible', 'promptly'); not a precise state invariant.) |  |  |
| `protocol-core/joining.md#receiving-flow@L139-L141/4` | SHOULD | This carries forward the MIP-02 post-join rotation guidance; this spec keeps it as a `SHOULD` because a member who never rotates is a forward-secrecy weakness for itself, not a correctness break for the group. (`protocol-core/joining.md` L139-L141) | out-of-scope (Explanatory rationale for keeping post-join rotation as SHOULD.) |  |  |
| `protocol-core/joining.md#receiving-flow@L144-L146/5` | MUST NOT | If the resulting MLS group id matches a group copy the client already retains, the Welcome MUST NOT silently replace or merge into that group's canonical state. (`protocol-core/joining.md` L144-L146) | verified | P-JOIN-RETAINEDID-01 |  |
| `protocol-core/joining.md#receiving-flow@L146-L147/10` | DECLARATIVE | The receiver rejects it through this flow without rotating or deleting the referenced KeyPackage. (`protocol-core/joining.md` L146-L147) | verified | P-JOIN-RETAINEDID-01 |  |
| `protocol-core/joining.md#receiving-flow@L148-L149/6` | MAY | It MAY preserve local history and a removal tombstone outside the replaced active state. (`protocol-core/joining.md` L148-L149) | out-of-scope (Permissive local history/tombstone storage choice.) |  |  |
| `protocol-core/joining.md#welcome-bootstrap-trust@L164-L166/1` | MUST | A joiner MUST authenticate the Welcome author's account identity — this is step 6 of the receiving flow — and a client SHOULD present that identity to the joining user before or at join, so accepting an invite is an explicit decision about who the inviter is. (`protocol-core/joining.md` L164-L166) | verified | P-JOIN-AUTHENTICATE-01 |  |
| `protocol-core/joining.md#welcome-bootstrap-trust@L164-L166/1.2` | SHOULD | A joiner MUST authenticate the Welcome author's account identity — this is step 6 of the receiving flow — and a client SHOULD present that identity to the joining user before or at join, so accepting an invite is an explicit decision about who the inviter is. (`protocol-core/joining.md` L164-L166) | out-of-scope (User-interface recommendation to present the authenticated inviter identity.) |  |  |
| `protocol-core/joining.md#welcome-bootstrap-trust@L175-L176/2` | MAY | A client MAY treat a newly joined group as unverified until an MLS application message from an account other than the Welcome author authenticates on the group's branch. (`protocol-core/joining.md` L175-L176) | verified | P-JOIN-UNVERIFIED-01 |  |

## Properties and cited sentences side by side

### P-JOIN-ATOMIC-01 — Tentative Welcome validation is atomic and preserves material on failure or pin hold

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_ATOMIC_01`.
- Formal statement: Tentative validation accepts only when every check succeeds; on rejection or pin hold it does not durably change group state, rotate or delete KeyPackage/init_key material or erase the resumption PSK, restoring exact pre-processing state (protocol-core/joining.md L123-L125, L183-L185).
- Expected falsification / finding: A failed or pin-held Welcome changes group state or rotates/deletes KeyPackage or init_key material.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#failure-behavior@L183-L185/1` (protocol-core/joining.md L183-L185, disposition `verified`, status `normative`): "If Welcome processing or any tentative validation through step 9 fails or is held for pin confirmation, the receiver MUST leave the referenced KeyPackage, its `init_key` and any retained `resumption_psk_secret` exactly as they were before processing."
  - `protocol-core/joining.md#receiving-flow@L123-L125/1` (protocol-core/joining.md L123-L125, disposition `verified`, status `normative`): "The operation MUST NOT durably create or replace group state, consume or rotate the referenced KeyPackage, delete its `init_key` material, or erase `resumption_psk_secret` unless every one of its checks succeeds."

### P-JOIN-AUTHENTICATE-01 — Joiner authenticates and presents the Welcome author identity

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_AUTHENTICATE_01`.
- Formal statement: Joining requires authenticating the Welcome author's account identity and presenting that identity to the joining user before or at join (protocol-core/joining.md L164-L166).
- Expected falsification / finding: A join proceeds without authenticating the Welcome author account identity or without presenting it.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#welcome-bootstrap-trust@L164-L166/1` (protocol-core/joining.md L164-L166, disposition `verified`, status `normative`): "A joiner MUST authenticate the Welcome author's account identity — this is step 6 of the receiving flow — and a client SHOULD present that identity to the joining user before or at join, so accepting an invite is an explicit decision about who the inviter is."

### P-JOIN-AUTHOR-01 — Welcome author is authorized as admin or own-account in account-devices state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_AUTHOR_01`.
- Formal statement: A Welcome is accepted only when its author is an active admin in the resulting group state, or the author's account identity equals the receiver's own account identity and the resulting state requires marmot.group.account-devices.v1 (protocol-core/joining.md L104-L108).
- Expected falsification / finding: A Welcome from an unauthorized author is accepted or recorded as authorized.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#receiving-flow@L104-L108/7` (protocol-core/joining.md L104-L108, disposition `verified`, status `normative`): "rejects the Welcome unless the author is authorized to add in the resulting group state: either the author is an active admin there, per the admin-policy component ([../app-components/admin-policy-v1.md](../app-components/admin-policy-v1.md)), or the author's account identity equals the receiver's own account identity and the resulting state requires `marmot.group.account-devices.v1` ([../app-components/account-devices-v1.md](../app-components/account-devices-v1.md));"

### P-JOIN-CONTENT-01 — Welcome content contains only the entry for the named KeyPackage

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_CONTENT_01`.
- Formal statement: The Welcome in a delivery is accepted only when its EncryptedGroupSecrets entry list contains exactly the entry for the KeyPackage the delivery names, required when the delivery carries a ratchet tree reference (protocol-core/joining.md L68-L69); receiver acceptance of multi-entry inline Welcomes is covered separately by P-JOIN-SOURCE-REJECT-01.
- Expected falsification / finding: A Welcome with multiple entries or an entry for another KeyPackage is accepted.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#delivery@L68-L69/2` (protocol-core/joining.md L68-L69, disposition `verified`, status `normative`): "The Welcome in a delivery SHOULD contain only the `EncryptedGroupSecrets` entry for the KeyPackage the delivery names, and MUST when the delivery carries a ratchet tree reference."
  - `protocol-core/joining.md#delivery@L68-L69/2.2` (protocol-core/joining.md L68-L69, disposition `verified`, status `normative`): "The Welcome in a delivery SHOULD contain only the `EncryptedGroupSecrets` entry for the KeyPackage the delivery names, and MUST when the delivery carries a ratchet tree reference."

### P-JOIN-DELIVERIES-01 — Inviter creates one Welcome delivery naming each added KeyPackage

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_DELIVERIES_01`.
- Formal statement: When a Commit adds several KeyPackages, including several of one account's devices, the delivery plan is accepted only when every added KeyPackage has a delivery naming that KeyPackage (protocol-core/joining.md L63-L66).
- Expected falsification / finding: A delivery plan missing a delivery for one added KeyPackage is accepted.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#delivery@L63-L66/1` (protocol-core/joining.md L63-L66, disposition `verified`, status `normative`): "An inviter whose Commit added several KeyPackages, including several of one account's ([../foundation/key-packages.md](../foundation/key-packages.md), "Selection and lifecycle"), MUST make one delivery for each of them, so that every added device receives a delivery naming its own KeyPackage."

### P-JOIN-ENVELOPE-01 — Welcome delivery envelope does not choose group state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_ENVELOPE_01`.
- Formal statement: The Welcome delivery envelope supplies bytes and delivery evidence only; every envelope event leaves group state equal before and after, including when the envelope group hint is used (protocol-core/joining.md L79).
- Expected falsification / finding: Envelope metadata, such as a group hint, changes group state by itself.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#delivery@L79-L79/5` (protocol-core/joining.md L79-L79, disposition `verified`, status `normative`): "The Welcome delivery envelope MUST NOT by itself choose group state."

### P-JOIN-PUBLISH-01 — Welcome is sent only after the Commit publish obligation succeeds

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_PUBLISH_01`.
- Formal statement: For Add commits after initial group creation, a Welcome send event is accepted only when the inviter was past the Commit publish obligation or the group was founded; founding creation is exempt (protocol-core/joining.md L19-L20).
- Expected falsification / finding: A non-founding Welcome send succeeds before the Commit publication obligation is met.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#behavior@L19-L20/1` (protocol-core/joining.md L19-L20, disposition `verified`, status `normative`): "For Add commits after initial group creation, the inviter MUST wait for the Commit publish obligation to succeed before sending the Welcome."

### P-JOIN-REFFAIL-01 — Ratchet tree reference failure rejects only its delivery

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_REFFAIL_01`.
- Formal statement: A ratchet tree reference fetch or bytes failure is recorded as a reference failure that rejects only that delivery, never the Welcome, leaves group state untouched and does not stop processing another available delivery (protocol-core/joining.md L134-L136).
- Expected falsification / finding: A reference fetch or bytes failure rejects the Welcome or blocks processing of another delivery.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#receiving-flow@L134-L136/9` (protocol-core/joining.md L134-L136, disposition `verified`, status `normative`): "A delivery's sender authenticates the reference it carries, not the Welcome inside it, so every failure of the reference depends on the delivery and rejects that delivery only ("Failure behavior")."

### P-JOIN-REFUSAL-01 — Refusal of one delivery does not stop processing another delivery

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_REFUSAL_01`.
- Formal statement: Refusal of one delivery does not stop processing another delivery of the same Welcome unless the refusal follows from the Welcome message alone; a refusal depending on sender, timestamps, reference or changing local state rejects only that delivery and must process other deliveries (protocol-core/joining.md L188-L189, L190-L191).
- Expected falsification / finding: A delivery-specific refusal prevents processing another delivery or a Welcome-only refusal is treated as delivery-specific.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#failure-behavior@L188-L189/3` (protocol-core/joining.md L188-L189, disposition `verified`, status `normative`): "A receiver MUST NOT let its refusal of one delivery stop it from processing another delivery of the same Welcome, unless that other delivery would necessarily be refused the same way."
  - `protocol-core/joining.md#failure-behavior@L190-L191/5` (protocol-core/joining.md L190-L191, disposition `verified`, status `normative`): "A refusal that depends on anything else, such as the delivery's sender or timestamps, a ratchet tree reference it carries, or local state that can change, rejects only that delivery."

### P-JOIN-REJECT-01 — Receiver rejects Welcome on every listed failure condition

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_REJECT_01`.
- Formal statement: A receiver rejects the Welcome when transport unwrapping, local-account addressing, MLS Welcome format, local KeyPackage, ratchet tree source/entries/reference checks, member proof checks, author identity/membership, group state, author authorization, retained group id, required capabilities, pin hold or any feature-required check fails (protocol-core/joining.md L196).
- Expected falsification / finding: A Welcome failing one of the listed receiving-flow conditions is accepted.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#failure-behavior@L196-L196/6` (protocol-core/joining.md L196-L196, disposition `verified`, status `normative`): "A receiver rejects the Welcome if:"

### P-JOIN-RETAINEDID-01 — Retained MLS group id rejects Welcome without modifying group or KeyPackage state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_RETAINEDID_01`.
- Formal statement: When the resulting MLS group id matches retained active cryptographic state, the Welcome is rejected without modifying existing group state, rotating or deleting the referenced KeyPackage, deleting init_key material or erasing the resumption PSK (protocol-core/joining.md L109-L110, L144-L146, L146-L147).
- Expected falsification / finding: A Welcome with a retained group id joins, rotates/deletes KeyPackage material or changes group state.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#receiving-flow@L109-L110/8` (protocol-core/joining.md L109-L110, disposition `verified`, status `normative`): "checks whether the client already retains the resulting MLS group id; outside a separately verified repair or rejoin path, it rejects a match without modifying the existing state or the referenced KeyPackage material."
  - `protocol-core/joining.md#receiving-flow@L144-L146/5` (protocol-core/joining.md L144-L146, disposition `verified`, status `normative`): "If the resulting MLS group id matches a group copy the client already retains, the Welcome MUST NOT silently replace or merge into that group's canonical state."
  - `protocol-core/joining.md#receiving-flow@L146-L147/10` (protocol-core/joining.md L146-L147, disposition `verified`, status `normative`): "The receiver rejects it through this flow without rotating or deleting the referenced KeyPackage."

### P-JOIN-RETRY-01 — Inviter may retry or choose another KeyPackage after failure

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_RETRY_01`.
- Formal statement: After a failed or held join the inviter may retry the same KeyPackage or choose another KeyPackage; retry permission is not available before a failure and requires either same or alternative choice (protocol-core/joining.md L185-L186).
- Expected falsification / finding: Retry is permitted without a previous failure, or an alternative KeyPackage choice is not permitted after failure.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#failure-behavior@L185-L186/2` (protocol-core/joining.md L185-L186, disposition `verified`, status `normative`): "The inviter MAY retry or choose another KeyPackage."

### P-JOIN-ROLLBACK-01 — Rejection after early KeyPackage consumption rolls back pre-processing material

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_ROLLBACK_01`.
- Formal statement: If MLS Welcome processing consumes KeyPackage material before exposing the resulting group id and state, rejection restores the exact pre-processing KeyPackage state, init_key presence and retained resumption PSK and leaves group state unchanged (protocol-core/joining.md L125-L127).
- Expected falsification / finding: Rejection after early KeyPackage consumption leaves consumed KeyPackage or init_key material missing.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#receiving-flow@L125-L127/2` (protocol-core/joining.md L125-L127, disposition `verified`, status `normative`): "If the MLS Welcome-processing operation consumes KeyPackage material before exposing the resulting group id and state, the receiver MUST stage that mutation or provide equivalent rollback so rejection restores the exact pre-processing KeyPackage state and leaves any retained `resumption_psk_secret` intact."

### P-JOIN-SOURCE-CHOICE-01 — Inviter uses inline ratchet tree unless all added KeyPackages advertise references

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_SOURCE_CHOICE_01`.
- Formal statement: The inviter accepts choosing the by-reference ratchet tree source only when every KeyPackage the Commit adds advertises marmot.feature.ratchet_tree_reference.v1; otherwise the inline source is used, and each delivery carries exactly one source (protocol-core/joining.md L44-L45).
- Expected falsification / finding: Inviter chooses the by-reference ratchet tree source when an added KeyPackage does not advertise ratchet_tree_reference.v1.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#ratchet-tree-source@L44-L45/1` (protocol-core/joining.md L44-L45, disposition `verified`, status `normative`): "The inviter MUST use the inline source unless every KeyPackage the Commit adds advertises `marmot.feature.ratchet_tree_reference.v1`."

### P-JOIN-SOURCE-REJECT-01 — Joiner enforces one ratchet tree source and accepts multi-entry inline Welcomes

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_SOURCE_REJECT_01`.
- Formal statement: A delivery offering both ratchet tree sources or neither is rejected, a receiver accepts an inline Welcome with one or several entries, and a by-reference delivery carries exactly one entry (protocol-core/joining.md L45-L46, L72).
- Expected falsification / finding: A delivery with both or neither ratchet tree source is accepted, or an inline multi-entry Welcome is rejected.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#delivery@L72-L72/3` (protocol-core/joining.md L72-L72, disposition `verified`, status `normative`): "A receiver MUST accept an inline Welcome with one entry or with several."
  - `protocol-core/joining.md#ratchet-tree-source@L45-L46/2` (protocol-core/joining.md L45-L46, disposition `verified`, status `normative`): "A joiner MUST reject a delivery that offers both sources or neither."

### P-JOIN-UNVERIFIED-01 — Joined group stays unverified until another account authenticates on the branch

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_UNVERIFIED_01`.
- Formal statement: A newly joined group may be treated as unverified until an MLS application message from an account other than the Welcome author authenticates on the group's branch; messages from the Welcome author or unauthenticated messages do not clear it (protocol-core/joining.md L175-L176).
- Expected falsification / finding: An unverified group clears on a Welcome-author or unauthenticated message, or fails to clear on an authenticating other-account message.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#welcome-bootstrap-trust@L175-L176/2` (protocol-core/joining.md L175-L176, disposition `verified`, status `normative`): "A client MAY treat a newly joined group as unverified until an MLS application message from an account other than the Welcome author authenticates on the group's branch."

### P-JOIN-WRONGDEVICE-01 — Wrong-device delivery does not fail the join or block own delivery

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/welcome.qnt`; property module: `properties/welcome_properties.qnt`; predicate: `P_JOIN_WRONGDEVICE_01`.
- Formal statement: A delivery naming another device of the receiver's account is identified as a wrong-device delivery, does not report a failed invite or change KeyPackage state, and does not prevent processing an available delivery naming the device's own KeyPackage (protocol-core/joining.md L76-L77).
- Expected falsification / finding: A wrong-device delivery reports a failed invite, changes KeyPackage state, or blocks processing of the device's own delivery.
- Bounds/abstraction: `{"constants":{"MaxEntries":2},"soundness_note":"Finite symbolic event-template slice over 14 action branches for Welcome publish ordering, ratchet-tree source/delivery, receiving-flow authorization/retained-id/atomicity/rollback, author trust and failure isolation; MLS cryptographic processing, ratchet trees and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/joining.md#delivery@L76-L77/4` (protocol-core/joining.md L76-L77, disposition `verified`, status `normative`): "It MUST NOT let such a delivery prevent processing of a delivery that names its own KeyPackage."

## Models

- `protocol/welcome.qnt` — properties: P-JOIN-ATOMIC-01, P-JOIN-AUTHENTICATE-01, P-JOIN-AUTHOR-01, P-JOIN-CONTENT-01, P-JOIN-DELIVERIES-01, P-JOIN-ENVELOPE-01, P-JOIN-PUBLISH-01, P-JOIN-REFFAIL-01, P-JOIN-REFUSAL-01, P-JOIN-REJECT-01, P-JOIN-RETAINEDID-01, P-JOIN-RETRY-01, P-JOIN-ROLLBACK-01, P-JOIN-SOURCE-CHOICE-01, P-JOIN-SOURCE-REJECT-01, P-JOIN-UNVERIFIED-01, P-JOIN-WRONGDEVICE-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Security claim `SEC-JOIN-AUTHOR-AUTHZ` (status `active`, disposition `inherit-mls`, citation `protocol-core/joining.md L102-L108`): The receiver identifies the Welcome author from the MLS GroupInfo signer leaf and validates that author's Marmot account identity, and rejects the Welcome unless the author is an active admin in the resulting group state or is the receiver's own account in a state requiring marmot.group.account-devices.v1; the Welcome is rejected on failure of the listed validation conditions.
- Security claim `SEC-JOIN-FAILURE-CONTAINMENT` (status `active`, disposition `out-of-scope`, citation `protocol-core/joining.md L181-L223`): If Welcome processing or tentative validation through step 9 fails or is held for pin confirmation, the receiver must leave the referenced KeyPackage, its init_key and any retained resumption_psk_secret exactly as they were; refusal of one delivery must not stop processing another delivery of the same Welcome unless the refusal follows from the Welcome message alone, and rejection conditions listed in the failure behavior reject the Welcome with the stated effects.
- Security claim `SEC-JOIN-FIRSTCONTACT-TRUST` (status `active`, disposition `out-of-scope`, citation `protocol-core/joining.md L151-L179`): The join-time authorization check guarantees only that the Welcome author is an admin of the received group state or the joiner's own account under account-devices; it does not prove the group is the one the joiner intended to join, there is no in-band cryptographic anchor for first-contact group authenticity, the Welcome author is the first-contact trust root, and activity from another account on the branch is not group-continuity proof.
- Security claim `SEC-JOIN-TENTATIVE-ATOMIC` (status `active`, disposition `out-of-scope`, citation `protocol-core/joining.md L120-L130`): Steps 4 through 9 of the receiving flow are one tentative validation operation: it must not durably create or replace group state, consume or rotate the referenced KeyPackage, delete init_key material or erase resumption_psk_secret unless every check succeeds; if MLS processing consumes KeyPackage material first, the receiver must stage or roll back to the exact pre-processing state, and durable mutations begin only at steps 10-12.
- Security claim `SEC-JOIN-WELCOME-BINDING` (status `active`, disposition `tamarin`, citation `protocol-core/joining.md L79-L118`): An accepted Welcome is addressed to the receiver's account identity and references a KeyPackage belonging to that account/device; in the symbolic model an accepted Welcome for a device/slot/group/keypackage/join secret implies an inviter sent exactly that Welcome for that intended joiner, device, slot, group key package and join secret.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
