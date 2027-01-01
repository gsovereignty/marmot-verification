# Independent review packet — protocol-core/durability.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 41; out-of-scope: 2, verified: 39.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `protocol-core/durability.md#application-effects-after-restart@L188-L188/1` | MUST NOT | - duplicate replay MUST NOT create a second effective delivery or state change; (`protocol-core/durability.md` L188-L188) | verified | P-DUR-EFFECT-01 |  |
| `protocol-core/durability.md#application-effects-after-restart@L193-L194/2` | MUST NOT | - a `ReInit` commit-attributed state notification remains one effective effect keyed by `commit_digest` and MUST NOT duplicate on restart. (`protocol-core/durability.md` L193-L194) | verified | P-DUR-EFFECT-01 |  |
| `protocol-core/durability.md#application-effects-after-restart@L203-L205/3` | MUST | Any future effect not covered here MUST define an equivalent deterministic identity from the accepted protocol inputs and selected state that produce it; it MUST NOT use local receipt order, scheduling order, or a local storage identifier. (`protocol-core/durability.md` L203-L205) | verified | P-DUR-EFFECT-IDENTITY-01 |  |
| `protocol-core/durability.md#application-effects-after-restart@L203-L205/3.2` | MUST NOT | Any future effect not covered here MUST define an equivalent deterministic identity from the accepted protocol inputs and selected state that produce it; it MUST NOT use local receipt order, scheduling order, or a local storage identifier. (`protocol-core/durability.md` L203-L205) | verified | P-DUR-EFFECT-IDENTITY-01 |  |
| `protocol-core/durability.md#application-effects-after-restart@L214-L215/4` | MUST | A client that relies on the second option MUST re-expose the recovered projection after restart before suppressing re-emission. (`protocol-core/durability.md` L214-L215) | verified | P-DUR-OBSERVE-01 |  |
| `protocol-core/durability.md#application-effects-after-restart@L219-L220/5` | MUST | After restart, a client MUST re-emit an effect whose observation boundary was not established, or re-expose the equivalent reconstructible current projection. (`protocol-core/durability.md` L219-L220) | verified | P-DUR-REEMIT-01 |  |
| `protocol-core/durability.md#convergence-interruption-boundaries@L103-L104/1` | MAY | - **Collection.** The client MAY resume the same collection window when its boundaries are reconstructible, or start a new bounded pass over the still-eligible retained input. (`protocol-core/durability.md` L103-L104) | verified | P-DUR-COLLECTION-01 |  |
| `protocol-core/durability.md#convergence-interruption-boundaries@L104-L104/2` | MAY | It MAY restart local collection timers. (`protocol-core/durability.md` L104-L104) | verified | P-DUR-COLLECTION-01 |  |
| `protocol-core/durability.md#convergence-interruption-boundaries@L104-L105/3` | MUST NOT | It MUST NOT omit an admitted input merely because volatile pass membership or elapsed monotonic time was lost. (`protocol-core/durability.md` L104-L105) | verified | P-DUR-COLLECTION-01 |  |
| `protocol-core/durability.md#convergence-interruption-boundaries@L106-L108/4` | MAY | - **Frozen-batch resolution.** The client MAY resume deterministic resolution of the exact frozen batch, or abandon the wholly unapplied pass and admit all of its still-eligible inputs and authenticated dependencies to a later pass under the restart exception in [convergence.md](./convergence.md) ("Convergence policy"). (`protocol-core/durability.md` L106-L108) | verified | P-DUR-BATCH-01 |  |
| `protocol-core/durability.md#convergence-interruption-boundaries@L108-L109/5` | MUST NOT | It MUST NOT resolve or apply an accidental subset of the frozen batch. (`protocol-core/durability.md` L108-L109) | verified | P-DUR-BATCH-01 |  |
| `protocol-core/durability.md#convergence-interruption-boundaries@L110-L111/6` | MUST | - **Selected-branch application.** The client MUST recover either the complete observer projection from before the application or the complete projection after it, then finish or replay deterministic work from that boundary. (`protocol-core/durability.md` L110-L111) | verified | P-DUR-BRANCH-01 |  |
| `protocol-core/durability.md#convergence-interruption-boundaries@L111-L112/7` | MUST NOT | It MUST NOT expose a canonical state from one side with dispositions, gates, or application effects from the other. (`protocol-core/durability.md` L111-L112) | verified | P-DUR-BRANCH-01 |  |
| `protocol-core/durability.md#convergence-interruption-boundaries@L115-L117/8` | MUST NOT | Loss or corruption of an admitted input, candidate-parent state, or dependency that could change selection is handled under "Missing or corrupt material" and MUST NOT be hidden by resolving the locally remaining branch. (`protocol-core/durability.md` L115-L117) | verified | P-DUR-SELECTLOSS-01 |  |
| `protocol-core/durability.md#durability-and-restart@L13-L13/1` | MAY | An implementation MAY persist, derive, replay, or otherwise recover a fact. (`protocol-core/durability.md` L13-L13) | out-of-scope (Permissive implementation strategy choice (persist/derive/replay/recover); no required behaviour to verify.) |  |  |
| `protocol-core/durability.md#missing-or-corrupt-material@L161-L162/1` | MAY | - If authenticated retained inputs and dependencies reproduce the fact, processing MAY continue from the reproduced fact. (`protocol-core/durability.md` L161-L162) | verified | P-DUR-REPRODUCE-01 |  |
| `protocol-core/durability.md#missing-or-corrupt-material@L172-L174/2` | MUST NOT | A client in the last case MUST NOT select the only locally available branch, shorten the rollback horizon, discard an uncertain published branch, or convert affected input to a terminal disposition merely to resume operation. (`protocol-core/durability.md` L172-L174) | verified | P-DUR-MISSING-01 |  |
| `protocol-core/durability.md#missing-or-corrupt-material@L174-L175/4` | DECLARATIVE | A verified repair, restore, explicit rejoin, or future specified recovery path is required. (`protocol-core/durability.md` L174-L175) | verified | P-DUR-REPAIR-01 |  |
| `protocol-core/durability.md#missing-or-corrupt-material@L177-L178/5` | DECLARATIVE | Loss of only derived disposition or application-effect records does not require `Unrecoverable` when the client can reconstruct them exactly from intact canonical state and admitted inputs. (`protocol-core/durability.md` L177-L178) | verified | P-DUR-DERIVED-RECOVERY-01 |  |
| `protocol-core/durability.md#missing-or-corrupt-material@L178-L179/3` | MUST NOT | Until that reconstruction completes, the client MUST NOT claim `Settled` or expose a guessed projection. (`protocol-core/durability.md` L178-L179) | verified | P-DUR-DERIVED-RECOVERY-01 |  |
| `protocol-core/durability.md#observer-atomic-transitions@L121-L121/1` | MUST | The following multi-part changes MUST be atomic from the protocol observer's perspective: (`protocol-core/durability.md` L121-L121) | verified | P-DUR-ATOMIC-01 |  |
| `protocol-core/durability.md#observer-atomic-transitions@L148-L148/2` | MAY | The lifecycle MAY expose `PendingPublish`, `Merging`, or `Recovering` while work is incomplete. (`protocol-core/durability.md` L148-L148) | verified | P-DUR-LIFECYCLE-01 |  |
| `protocol-core/durability.md#observer-atomic-transitions@L149-L149/3` | MUST NOT | A client MUST NOT expose a partially applied transition. (`protocol-core/durability.md` L149-L149) | verified | P-DUR-ATOMIC-01 |  |
| `protocol-core/durability.md#observer-atomic-transitions@L150-L150/4` | MAY | Physical writes MAY occur in any number and in any order that preserves this observer-visible rule. (`protocol-core/durability.md` L150-L150) | out-of-scope (Physical write ordering permission; observer-visible atomicity is the verified requirement.) |  |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L76-L77/1` | MAY | The client MAY abandon the preparation and return to `Stable`, or retry the exact obligation. (`protocol-core/durability.md` L76-L77) | verified | P-DUR-PREPARED-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L77-L77/2` | MUST NOT | It MUST NOT expose the pending state as canonical. (`protocol-core/durability.md` L77-L77) | verified | P-DUR-PREPARED-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L79-L80/3` | MUST | The client MUST treat the obligation as unresolved, remain in `PendingPublish`, and MUST NOT assume either success or failure. (`protocol-core/durability.md` L79-L80) | verified | P-DUR-UNCERTAIN-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L79-L80/3.2` | MUST NOT | The client MUST treat the obligation as unresolved, remain in `PendingPublish`, and MUST NOT assume either success or failure. (`protocol-core/durability.md` L79-L80) | verified | P-DUR-UNCERTAIN-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L80-L81/4` | MAY | It MAY republish the byte-identical obligation to obtain a new acknowledgement satisfying the active transport rule. (`protocol-core/durability.md` L80-L81) | verified | P-DUR-UNCERTAIN-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L81-L82/5` | MUST NOT | It MUST NOT replace the uncertain obligation with newly generated Commit bytes. (`protocol-core/durability.md` L81-L82) | verified | P-DUR-UNCERTAIN-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L84-L85/6` | MUST NOT | The client MUST NOT generate a replacement Commit or expose a partially advanced canonical state. (`protocol-core/durability.md` L84-L85) | verified | P-DUR-CONFIRMED-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L87-L88/7` | MUST NOT | It MUST NOT reapply the Commit or reopen `PendingPublish` merely to finish derived work. (`protocol-core/durability.md` L87-L88) | verified | P-DUR-DERIVED-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L90-L91/8` | MUST | Before any publish attempt can make bytes externally observable, the exact obligation and the prior and pending states needed by cases 2 and 3 MUST be recoverable. (`protocol-core/durability.md` L90-L91) | verified | P-DUR-PREPUBLISH-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L95-L97/9` | MUST NOT | It MUST NOT discard the uncertainty, prepare another group-state change, or select the only locally complete branch merely because the possibly published branch is absent. (`protocol-core/durability.md` L95-L97) | verified | P-DUR-UNRECOVERABLE-01 |  |
| `protocol-core/durability.md#recoverable-protocol-facts@L23-L24/1` | MUST | For each retained group, a client MUST retain or be able to reconstruct every fact still needed to continue the protocol without changing its result: (`protocol-core/durability.md` L23-L24) | verified | P-DUR-FACTS-01 |  |
| `protocol-core/durability.md#recoverable-protocol-facts@L50-L51/2` | MAY | An implementation MAY release a fact when no current or future protocol decision inside the applicable retention horizon, retry obligation, local gate, or application effect depends on it. (`protocol-core/durability.md` L50-L51) | verified | P-DUR-FACTS-01 |  |
| `protocol-core/durability.md#restart-equivalence@L56-L58/1` | MUST NOT | A restart MUST NOT, by itself, change the canonical protocol-state projection defined in [../foundation/conformance.md](../foundation/conformance.md), change an input disposition, clear a local protocol gate, make unresolved outbound work successful, or make an application effect disappear. (`protocol-core/durability.md` L56-L58) | verified | P-DUR-RESTART-01 |  |
| `protocol-core/durability.md#restart-equivalence@L60-L62/2` | MUST | For convergence, given the same retained authenticated inputs and dependencies, a restarted client that continues executing MUST reach the same canonical protocol-state projection and dispositions as uninterrupted execution under the guarantees and assumptions in [convergence.md](./convergence.md) ("Guarantees and assumptions"). (`protocol-core/durability.md` L60-L62) | verified | P-DUR-CONVERGENCE-01 |  |
| `protocol-core/durability.md#restart-equivalence@L63-L65/3` | MAY | Those differences MAY delay an outcome or cause a different safe intermediate pass, but they MUST NOT change the eventual result after relevant input closes. (`protocol-core/durability.md` L63-L65) | verified | P-DUR-CONVERGENCE-01 |  |
| `protocol-core/durability.md#restart-equivalence@L63-L65/3.2` | MUST NOT | Those differences MAY delay an outcome or cause a different safe intermediate pass, but they MUST NOT change the eventual result after relevant input closes. (`protocol-core/durability.md` L63-L65) | verified | P-DUR-CONVERGENCE-01 |  |
| `protocol-core/durability.md#restart-equivalence@L67-L68/4` | MUST | If the client cannot yet reconstruct a required fact, it MUST keep the affected transition unapplied and outbound work blocked. (`protocol-core/durability.md` L67-L68) | verified | P-DUR-BLOCK-01 |  |

## Properties and cited sentences side by side

### P-DUR-ATOMIC-01 — Multi-part transitions expose only complete self-consistent projections

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_ATOMIC_01`.
- Formal statement: Preparing a Commit, selected-branch application, local-leaf removal, disbanding, reinitialization, constructing G_new, and installing G_new are observer-atomic: applied parts are zero or complete with a self-consistent projection, and no partially applied transition is exposed.
- Expected falsification / finding: A multi-part transition exposes a partial or inconsistent projection to the observer.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#observer-atomic-transitions@L121-L121/1` (protocol-core/durability.md L121-L121, disposition `verified`, status `normative`): "The following multi-part changes MUST be atomic from the protocol observer's perspective:"
  - `protocol-core/durability.md#observer-atomic-transitions@L149-L149/3` (protocol-core/durability.md L149-L149, disposition `verified`, status `normative`): "A client MUST NOT expose a partially applied transition."

### P-DUR-BATCH-01 — Frozen-batch restart resumes the exact full batch or abandons wholly unapplied passes

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_BATCH_01`.
- Formal statement: The client may resume deterministic resolution of the exact frozen batch in full, or abandon the wholly unapplied pass admitting all still-eligible inputs and dependencies to a later pass; it must not resolve or apply an accidental subset, and later-retained input stays outside the batch unless a new pass starts.
- Expected falsification / finding: Frozen batch resolution or application proceeds on a subset, abandons applied work, or omits still-eligible inputs.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#convergence-interruption-boundaries@L106-L108/4` (protocol-core/durability.md L106-L108, disposition `verified`, status `normative`): "- **Frozen-batch resolution.** The client MAY resume deterministic resolution of the exact frozen batch, or abandon the wholly unapplied pass and admit all of its still-eligible inputs and authenticated dependencies to a later pass under the restart exception in [convergence.md](./convergence.md) ("Convergence policy")."
  - `protocol-core/durability.md#convergence-interruption-boundaries@L108-L109/5` (protocol-core/durability.md L108-L109, disposition `verified`, status `normative`): "It MUST NOT resolve or apply an accidental subset of the frozen batch."

### P-DUR-BLOCK-01 — Unreconstructible required facts keep transitions unapplied and outbound blocked

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_BLOCK_01`.
- Formal statement: If the client cannot yet reconstruct a required fact, the affected transition stays unapplied and outbound work remains blocked, with convergence work temporarily Blocked and publish work left in its current lifecycle state.
- Expected falsification / finding: An unreconstructible required fact leaves the transition applied or outbound work unblocked.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#restart-equivalence@L67-L68/4` (protocol-core/durability.md L67-L68, disposition `verified`, status `normative`): "If the client cannot yet reconstruct a required fact, it MUST keep the affected transition unapplied and outbound work blocked."

### P-DUR-BRANCH-01 — Selected-branch recovery never mixes canonical state with the other side's components

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_BRANCH_01`.
- Formal statement: Selected-branch application recovers either the complete observer projection from before application or the complete projection after it and finishes or replays deterministic work from that boundary; it must not expose canonical state from one side with dispositions, gates, or effects from the other.
- Expected falsification / finding: Recovery exposes canonical state from one side with dispositions, gates, or effects from the other side.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#convergence-interruption-boundaries@L110-L111/6` (protocol-core/durability.md L110-L111, disposition `verified`, status `normative`): "- **Selected-branch application.** The client MUST recover either the complete observer projection from before the application or the complete projection after it, then finish or replay deterministic work from that boundary."
  - `protocol-core/durability.md#convergence-interruption-boundaries@L111-L112/7` (protocol-core/durability.md L111-L112, disposition `verified`, status `normative`): "It MUST NOT expose a canonical state from one side with dispositions, gates, or application effects from the other."

### P-DUR-COLLECTION-01 — Collection restart resumes reconstructible windows or starts new passes and never omits admitted input

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_COLLECTION_01`.
- Formal statement: A crash during convergence does not invalidate admitted input; the client may resume the same collection window only when its boundaries are reconstructible, may start a new bounded pass over still-eligible retained input, and may restart local collection timers, but must not omit an admitted input because volatile membership or elapsed time was lost.
- Expected falsification / finding: Same-pass resume proceeds without reconstructible boundaries, or admitted input is omitted because volatile membership/time was lost.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#convergence-interruption-boundaries@L103-L104/1` (protocol-core/durability.md L103-L104, disposition `verified`, status `normative`): "- **Collection.** The client MAY resume the same collection window when its boundaries are reconstructible, or start a new bounded pass over the still-eligible retained input."
  - `protocol-core/durability.md#convergence-interruption-boundaries@L104-L104/2` (protocol-core/durability.md L104-L104, disposition `verified`, status `normative`): "It MAY restart local collection timers."
  - `protocol-core/durability.md#convergence-interruption-boundaries@L104-L105/3` (protocol-core/durability.md L104-L105, disposition `verified`, status `normative`): "It MUST NOT omit an admitted input merely because volatile pass membership or elapsed monotonic time was lost."

### P-DUR-CONFIRMED-01 — Confirmed publication resumes Merging or deterministically replays exactly once

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_CONFIRMED_01`.
- Formal statement: When publication is confirmed and canonical apply is incomplete, the client resumes Merging and applies the exact confirmed transition once or deterministically replays from the prior state; it must not generate replacement Commit bytes or expose a partially advanced canonical state.
- Expected falsification / finding: Confirmed incomplete apply generates replacement bytes, exposes partial state, or fails to resume/replay exactly once.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L84-L85/6` (protocol-core/durability.md L84-L85, disposition `verified`, status `normative`): "The client MUST NOT generate a replacement Commit or expose a partially advanced canonical state."

### P-DUR-CONVERGENCE-01 — Restart convergence is invariant to timers, pass partitioning, ordering, and device speed

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_CONVERGENCE_01`.
- Formal statement: Given the same retained authenticated inputs and dependencies, a restarted client continuing execution reaches the same canonical projection and dispositions as uninterrupted execution; timer, pass-partition, work-order, or device-speed differences may delay or change intermediate passes but not the eventual closed-input result.
- Expected falsification / finding: Restart with the same retained inputs and closed input reaches a different canonical projection or disposition, or accepts that mismatch as converged.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#restart-equivalence@L60-L62/2` (protocol-core/durability.md L60-L62, disposition `verified`, status `normative`): "For convergence, given the same retained authenticated inputs and dependencies, a restarted client that continues executing MUST reach the same canonical protocol-state projection and dispositions as uninterrupted execution under the guarantees and assumptions in [convergence.md](./convergence.md) ("Guarantees and assumptions")."
  - `protocol-core/durability.md#restart-equivalence@L63-L65/3` (protocol-core/durability.md L63-L65, disposition `verified`, status `normative`): "Those differences MAY delay an outcome or cause a different safe intermediate pass, but they MUST NOT change the eventual result after relevant input closes."
  - `protocol-core/durability.md#restart-equivalence@L63-L65/3.2` (protocol-core/durability.md L63-L65, disposition `verified`, status `normative`): "Those differences MAY delay an outcome or cause a different safe intermediate pass, but they MUST NOT change the eventual result after relevant input closes."

### P-DUR-DERIVED-01 — Complete apply with incomplete derived work reconstructs only

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_DERIVED_01`.
- Formal statement: When canonical apply is complete and derived work remains incomplete, the client keeps the applied canonical state and reconstructs derived dispositions, gates, notifications, deliveries, withdrawals, and invalidations; it must not reapply the Commit or reopen PendingPublish merely to finish derived work.
- Expected falsification / finding: Complete apply with incomplete derived work reapplies the Commit, reopens PendingPublish, or does not reconstruct only.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L87-L88/7` (protocol-core/durability.md L87-L88, disposition `verified`, status `normative`): "It MUST NOT reapply the Commit or reopen `PendingPublish` merely to finish derived work."

### P-DUR-DERIVED-RECOVERY-01 — Derived-only loss is recovered without Unrecoverable and waits for exact reconstruction

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_DERIVED_RECOVERY_01`.
- Formal statement: Loss of only derived disposition or application-effect records does not require Unrecoverable when the client can reconstruct them exactly from intact canonical state and admitted inputs; until reconstruction completes, the client must not claim Settled or expose a guessed projection.
- Expected falsification / finding: Derived-only loss with exact reconstruction requires Unrecoverable, or incomplete reconstruction claims Settled or exposes a guessed projection.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#missing-or-corrupt-material@L177-L178/5` (protocol-core/durability.md L177-L178, disposition `verified`, status `normative`): "Loss of only derived disposition or application-effect records does not require `Unrecoverable` when the client can reconstruct them exactly from intact canonical state and admitted inputs."
  - `protocol-core/durability.md#missing-or-corrupt-material@L178-L179/3` (protocol-core/durability.md L178-L179, disposition `verified`, status `normative`): "Until that reconstruction completes, the client MUST NOT claim `Settled` or expose a guessed projection."

### P-DUR-EFFECT-01 — Duplicate replay creates no second effective output and ReInit notification does not duplicate

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_EFFECT_01`.
- Formal statement: An accepted MLS application message has one effective delivered payload keyed by stable protocol message identity, duplicate replay creates no second effective delivery or state change, and a ReInit commit-attributed state notification remains one effective effect keyed by commit_digest without duplicating on restart.
- Expected falsification / finding: Duplicate replay creates a second effective output or a ReInit notification duplicates on restart.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#application-effects-after-restart@L188-L188/1` (protocol-core/durability.md L188-L188, disposition `verified`, status `normative`): "- duplicate replay MUST NOT create a second effective delivery or state change;"
  - `protocol-core/durability.md#application-effects-after-restart@L193-L194/2` (protocol-core/durability.md L193-L194, disposition `verified`, status `normative`): "- a `ReInit` commit-attributed state notification remains one effective effect keyed by `commit_digest` and MUST NOT duplicate on restart."

### P-DUR-EFFECT-IDENTITY-01 — Effect identity is deterministic from protocol inputs and never local ordering or storage

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_EFFECT_IDENTITY_01`.
- Formal statement: Each effect has a stable identity derived from accepted protocol inputs and selected state; it must not use local receipt order, scheduling order, or a local storage identifier, and ReInit state notifications are keyed by commit_digest.
- Expected falsification / finding: Effect identity uses local receipt/scheduling/storage identity or a ReInit notification is not keyed by commit_digest.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#application-effects-after-restart@L203-L205/3` (protocol-core/durability.md L203-L205, disposition `verified`, status `normative`): "Any future effect not covered here MUST define an equivalent deterministic identity from the accepted protocol inputs and selected state that produce it; it MUST NOT use local receipt order, scheduling order, or a local storage identifier."
  - `protocol-core/durability.md#application-effects-after-restart@L203-L205/3.2` (protocol-core/durability.md L203-L205, disposition `verified`, status `normative`): "Any future effect not covered here MUST define an equivalent deterministic identity from the accepted protocol inputs and selected state that produce it; it MUST NOT use local receipt order, scheduling order, or a local storage identifier."

### P-DUR-FACTS-01 — Needed protocol facts are retained or reconstructed and unneeded facts may be released

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_FACTS_01`.
- Formal statement: For every retained group, facts still needed to continue the protocol are retained or reconstructible without changing the result; a fact is released only when not needed by the current or future protocol decision, and restart does not shorten retention conditions.
- Expected falsification / finding: A needed fact is released or continuation proceeds without the required retained/reconstructible fact.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#recoverable-protocol-facts@L23-L24/1` (protocol-core/durability.md L23-L24, disposition `verified`, status `normative`): "For each retained group, a client MUST retain or be able to reconstruct every fact still needed to continue the protocol without changing its result:"
  - `protocol-core/durability.md#recoverable-protocol-facts@L50-L51/2` (protocol-core/durability.md L50-L51, disposition `verified`, status `normative`): "An implementation MAY release a fact when no current or future protocol decision inside the applicable retention horizon, retry obligation, local gate, or application effect depends on it."

### P-DUR-LIFECYCLE-01 — Transitional lifecycles are exposed only while work is incomplete

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_LIFECYCLE_01`.
- Formal statement: The lifecycle may expose PendingPublish, Merging, or Recovering while work is incomplete; at a complete boundary those transitional lifecycles must not be exposed, and the last complete canonical projection remains authoritative.
- Expected falsification / finding: A transitional PendingPublish/Merging/Recovering lifecycle is exposed at a complete boundary.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#observer-atomic-transitions@L148-L148/2` (protocol-core/durability.md L148-L148, disposition `verified`, status `normative`): "The lifecycle MAY expose `PendingPublish`, `Merging`, or `Recovering` while work is incomplete."

### P-DUR-MISSING-01 — Permanent missing material with no verified repair enters Unrecoverable

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_MISSING_01`.
- Formal statement: If canonical state, a possibly published transition, or selection-relevant material inside the rollback horizon is permanently missing or corrupt with no verified repair path, the group enters Unrecoverable and must not select the only locally available branch, shorten the rollback horizon, discard an uncertain published branch, or terminalize affected input merely to resume operation.
- Expected falsification / finding: Permanent missing material with no verified repair selects the local branch, shortens the horizon, discards uncertainty, or terminalizes input.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#missing-or-corrupt-material@L172-L174/2` (protocol-core/durability.md L172-L174, disposition `verified`, status `normative`): "A client in the last case MUST NOT select the only locally available branch, shorten the rollback horizon, discard an uncertain published branch, or convert affected input to a terminal disposition merely to resume operation."

### P-DUR-OBSERVE-01 — Projection-reliant clients re-expose the recovered projection before suppressing re-emission

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_OBSERVE_01`.
- Formal statement: A client that relies on a recoverable selected-branch projection to reconstruct effective outputs must re-expose the recovered projection after restart before suppressing re-emission; merely invoking a callback or recording the effect does not establish observation.
- Expected falsification / finding: A client relying on the recovered projection suppresses re-emission after restart without re-exposing the projection.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#application-effects-after-restart@L214-L215/4` (protocol-core/durability.md L214-L215, disposition `verified`, status `normative`): "A client that relies on the second option MUST re-expose the recovered projection after restart before suppressing re-emission."

### P-DUR-PREPARED-01 — Prepared-without-external-publish may abandon or retry exact and never exposes pending state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_PREPARED_01`.
- Formal statement: In the prepared boundary with no possible external publish, canonical state remains the prior state; the client may abandon and return to Stable or retry the exact obligation, and must not expose pending state as canonical or prepare a new commit.
- Expected falsification / finding: The prepared partition exposes pending canonical state, permits a new commit, or disallows exact retry/abandon.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L76-L77/1` (protocol-core/durability.md L76-L77, disposition `verified`, status `normative`): "The client MAY abandon the preparation and return to `Stable`, or retry the exact obligation."
  - `protocol-core/durability.md#publish-interruption-boundaries@L77-L77/2` (protocol-core/durability.md L77-L77, disposition `verified`, status `normative`): "It MUST NOT expose the pending state as canonical."

### P-DUR-PREPUBLISH-01 — Publishing requires recoverable obligation, prior state, and pending state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_PREPUBLISH_01`.
- Formal statement: Before any publish attempt can make bytes externally observable, the exact obligation plus the prior and pending states needed by uncertain-acceptance and confirmed-apply recovery are all recoverable.
- Expected falsification / finding: A publish attempt is permitted while the obligation, prior state, or pending state is unrecoverable.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L90-L91/8` (protocol-core/durability.md L90-L91, disposition `verified`, status `normative`): "Before any publish attempt can make bytes externally observable, the exact obligation and the prior and pending states needed by cases 2 and 3 MUST be recoverable."

### P-DUR-REEMIT-01 — Unobserved effects are re-emitted with the same identity or re-exposed after restart

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_REEMIT_01`.
- Formal statement: After restart a client must re-emit an effect whose observation boundary was not established, using the same stable effect identity so repeated delivery can be deduplicated, or re-expose the equivalent reconstructible current projection; suppression is forbidden.
- Expected falsification / finding: After restart with no established observation boundary, an effect is suppressed instead of re-emitted with the same identity or re-exposed.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#application-effects-after-restart@L219-L220/5` (protocol-core/durability.md L219-L220, disposition `verified`, status `normative`): "After restart, a client MUST re-emit an effect whose observation boundary was not established, or re-expose the equivalent reconstructible current projection."

### P-DUR-REPAIR-01 — Repair is permitted only on a verified repair path

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_REPAIR_01`.
- Formal statement: A verified repair is permitted only when a verified repair path exists; unverified repair, local branch selection, horizon shortening, or input termination cannot substitute for it.
- Expected falsification / finding: Repair is permitted without a verified repair path.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#missing-or-corrupt-material@L174-L175/4` (protocol-core/durability.md L174-L175, disposition `verified`, status `normative`): "A verified repair, restore, explicit rejoin, or future specified recovery path is required."

### P-DUR-REPRODUCE-01 — Reproduced authenticated facts permit continuing from the reproduced fact

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_REPRODUCE_01`.
- Formal statement: If authenticated retained inputs and dependencies reproduce a required fact, processing may continue from the reproduced fact; producing an unreproduced fact does not justify forcing continuation.
- Expected falsification / finding: A reproduced authenticated fact does not permit continuation or an unreproduced fact is forced to continue.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#missing-or-corrupt-material@L161-L162/1` (protocol-core/durability.md L161-L162, disposition `verified`, status `normative`): "- If authenticated retained inputs and dependencies reproduce the fact, processing MAY continue from the reproduced fact."

### P-DUR-RESTART-01 — Restart preserves the canonical projection, disposition, gates, outbound work, and effects

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_RESTART_01`.
- Formal statement: A restart by itself does not change the canonical protocol-state projection, change an input disposition, clear a local protocol gate, make unresolved outbound work successful, or make an application effect disappear.
- Expected falsification / finding: Restart changes canonical projection, disposition, gate, outbound resolution, or effect presence.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#restart-equivalence@L56-L58/1` (protocol-core/durability.md L56-L58, disposition `verified`, status `normative`): "A restart MUST NOT, by itself, change the canonical protocol-state projection defined in [../foundation/conformance.md](../foundation/conformance.md), change an input disposition, clear a local protocol gate, make unresolved outbound work successful, or make an application effect disappear."

### P-DUR-SELECTLOSS-01 — Selection-affecting missing material is handled as missing, not hidden locally

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_SELECTLOSS_01`.
- Formal statement: Loss or corruption of an admitted input, candidate-parent state, or dependency that could change selection is handled under missing/corrupt material rules and must not be hidden by resolving the locally remaining branch.
- Expected falsification / finding: Selection-affecting missing material is hidden by resolving the locally remaining branch.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#convergence-interruption-boundaries@L115-L117/8` (protocol-core/durability.md L115-L117, disposition `verified`, status `normative`): "Loss or corruption of an admitted input, candidate-parent state, or dependency that could change selection is handled under "Missing or corrupt material" and MUST NOT be hidden by resolving the locally remaining branch."

### P-DUR-UNCERTAIN-01 — Uncertain external acceptance stays PendingPublish and may only republish identical bytes

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_UNCERTAIN_01`.
- Formal statement: When external acceptance is possible and acknowledgement is unavailable, the obligation remains PendingPublish unresolved; the client may stay pending or republish byte-identical bytes, must not assume success or failure, and must not replace the uncertain obligation with newly generated Commit bytes.
- Expected falsification / finding: Uncertain external acceptance assumes success/failure, replaces the obligation with new Commit bytes, or leaves PendingPublish.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L79-L80/3` (protocol-core/durability.md L79-L80, disposition `verified`, status `normative`): "The client MUST treat the obligation as unresolved, remain in `PendingPublish`, and MUST NOT assume either success or failure."
  - `protocol-core/durability.md#publish-interruption-boundaries@L79-L80/3.2` (protocol-core/durability.md L79-L80, disposition `verified`, status `normative`): "The client MUST treat the obligation as unresolved, remain in `PendingPublish`, and MUST NOT assume either success or failure."
  - `protocol-core/durability.md#publish-interruption-boundaries@L80-L81/4` (protocol-core/durability.md L80-L81, disposition `verified`, status `normative`): "It MAY republish the byte-identical obligation to obtain a new acknowledgement satisfying the active transport rule."
  - `protocol-core/durability.md#publish-interruption-boundaries@L81-L82/5` (protocol-core/durability.md L81-L82, disposition `verified`, status `normative`): "It MUST NOT replace the uncertain obligation with newly generated Commit bytes."

### P-DUR-UNRECOVERABLE-01 — Permanent unresolved external acceptance enters Unrecoverable without discarding uncertainty

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_UNRECOVERABLE_01`.
- Formal statement: If possible external acceptance cannot be excluded, the obligation or state needed to resolve it is permanently missing or corrupt, and no verified repair path is available, the client enters Unrecoverable and must not discard the uncertainty, prepare another group-state change, or select the only locally complete branch.
- Expected falsification / finding: The condition requiring Unrecoverable instead discards uncertainty, prepares a new change, or selects the local branch.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice for recoverable protocol facts, restart equivalence/convergence and blocking, publish and convergence interruption boundaries, observer-atomic transitions, missing/corrupt material handling, derived reconstruction and application-effect identity/re-emission across crash/restart templates and 21 event branches; storage, scheduling and transport bindings are abstracted, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L95-L97/9` (protocol-core/durability.md L95-L97, disposition `verified`, status `normative`): "It MUST NOT discard the uncertainty, prepare another group-state change, or select the only locally complete branch merely because the possibly published branch is absent."

## Models

- `protocol/durability.qnt` — properties: P-DUR-ATOMIC-01, P-DUR-BATCH-01, P-DUR-BLOCK-01, P-DUR-BRANCH-01, P-DUR-COLLECTION-01, P-DUR-CONFIRMED-01, P-DUR-CONVERGENCE-01, P-DUR-DERIVED-01, P-DUR-DERIVED-RECOVERY-01, P-DUR-EFFECT-01, P-DUR-EFFECT-IDENTITY-01, P-DUR-FACTS-01, P-DUR-LIFECYCLE-01, P-DUR-MISSING-01, P-DUR-OBSERVE-01, P-DUR-PREPARED-01, P-DUR-PREPUBLISH-01, P-DUR-REEMIT-01, P-DUR-REPAIR-01, P-DUR-REPRODUCE-01, P-DUR-RESTART-01, P-DUR-SELECTLOSS-01, P-DUR-UNCERTAIN-01, P-DUR-UNRECOVERABLE-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
