# Independent review packet — protocol-core/durability.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 46; out-of-scope: 2, uncovered: 10, verified: 34.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `protocol-core/durability.md#application-effects-after-restart@L188-L188/1` | MUST NOT | - duplicate replay MUST NOT create a second effective delivery or state change; (`protocol-core/durability.md` L188-L188) | verified | P-DUR-EFFECT-01 |  |
| `protocol-core/durability.md#application-effects-after-restart@L193-L194/2` | MUST NOT | - a `ReInit` commit-attributed state notification remains one effective effect keyed by `commit_digest` and MUST NOT duplicate on restart. (`protocol-core/durability.md` L193-L194) | verified | P-DUR-EFFECT-01 |  |
| `protocol-core/durability.md#application-effects-after-restart@L203-L205/3` | MUST | Any future effect not covered here MUST define an equivalent deterministic identity from the accepted protocol inputs and selected state that produce it; it MUST NOT use local receipt order, scheduling order, or a local storage identifier. (`protocol-core/durability.md` L203-L205) | uncovered |  |  |
| `protocol-core/durability.md#application-effects-after-restart@L203-L205/3.2` | MUST NOT | Any future effect not covered here MUST define an equivalent deterministic identity from the accepted protocol inputs and selected state that produce it; it MUST NOT use local receipt order, scheduling order, or a local storage identifier. (`protocol-core/durability.md` L203-L205) | uncovered |  |  |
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
| `protocol-core/durability.md#missing-or-corrupt-material@L161-L162/1` | MAY | - If authenticated retained inputs and dependencies reproduce the fact, processing MAY continue from the reproduced fact. (`protocol-core/durability.md` L161-L162) | uncovered |  |  |
| `protocol-core/durability.md#missing-or-corrupt-material@L172-L174/2` | MUST NOT | A client in the last case MUST NOT select the only locally available branch, shorten the rollback horizon, discard an uncertain published branch, or convert affected input to a terminal disposition merely to resume operation. (`protocol-core/durability.md` L172-L174) | verified | P-DUR-MISSING-01 |  |
| `protocol-core/durability.md#missing-or-corrupt-material@L174-L175/4` | DECLARATIVE | A verified repair, restore, explicit rejoin, or future specified recovery path is required. (`protocol-core/durability.md` L174-L175) | verified | P-DUR-REPAIR-01 |  |
| `protocol-core/durability.md#missing-or-corrupt-material@L177-L178/5` | DECLARATIVE | Loss of only derived disposition or application-effect records does not require `Unrecoverable` when the client can reconstruct them exactly from intact canonical state and admitted inputs. (`protocol-core/durability.md` L177-L178) | uncovered |  |  |
| `protocol-core/durability.md#missing-or-corrupt-material@L178-L179/3` | MUST NOT | Until that reconstruction completes, the client MUST NOT claim `Settled` or expose a guessed projection. (`protocol-core/durability.md` L178-L179) | uncovered |  |  |
| `protocol-core/durability.md#observer-atomic-transitions@L121-L121/1` | MUST | The following multi-part changes MUST be atomic from the protocol observer's perspective: (`protocol-core/durability.md` L121-L121) | verified | P-DUR-ATOMIC-01 |  |
| `protocol-core/durability.md#observer-atomic-transitions@L148-L148/2` | MAY | The lifecycle MAY expose `PendingPublish`, `Merging`, or `Recovering` while work is incomplete. (`protocol-core/durability.md` L148-L148) | verified | P-DUR-LIFECYCLE-01 |  |
| `protocol-core/durability.md#observer-atomic-transitions@L149-L149/3` | MUST NOT | A client MUST NOT expose a partially applied transition. (`protocol-core/durability.md` L149-L149) | verified | P-DUR-ATOMIC-01 |  |
| `protocol-core/durability.md#observer-atomic-transitions@L150-L150/4` | MAY | Physical writes MAY occur in any number and in any order that preserves this observer-visible rule. (`protocol-core/durability.md` L150-L150) | out-of-scope (Physical write ordering permission; observer-visible atomicity is the verified requirement.) |  |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L76-L76/10` | STRUCTURAL | **Prepared with no possible external publish.** Canonical state remains the prior state. (`protocol-core/durability.md` L76-L76) | uncovered |  |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L76-L77/1` | MAY | The client MAY abandon the preparation and return to `Stable`, or retry the exact obligation. (`protocol-core/durability.md` L76-L77) | verified | P-DUR-PREPARED-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L77-L77/2` | MUST NOT | It MUST NOT expose the pending state as canonical. (`protocol-core/durability.md` L77-L77) | verified | P-DUR-PREPARED-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L78-L79/11` | STRUCTURAL | **External acceptance possible, but acknowledgement unavailable after restart.** This includes bytes accepted by an endpoint when confirmation was not retained or reconstructed. (`protocol-core/durability.md` L78-L79) | uncovered |  |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L79-L80/3` | MUST | The client MUST treat the obligation as unresolved, remain in `PendingPublish`, and MUST NOT assume either success or failure. (`protocol-core/durability.md` L79-L80) | verified | P-DUR-UNCERTAIN-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L79-L80/3.2` | MUST NOT | The client MUST treat the obligation as unresolved, remain in `PendingPublish`, and MUST NOT assume either success or failure. (`protocol-core/durability.md` L79-L80) | verified | P-DUR-UNCERTAIN-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L80-L81/4` | MAY | It MAY republish the byte-identical obligation to obtain a new acknowledgement satisfying the active transport rule. (`protocol-core/durability.md` L80-L81) | verified | P-DUR-UNCERTAIN-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L81-L82/5` | MUST NOT | It MUST NOT replace the uncertain obligation with newly generated Commit bytes. (`protocol-core/durability.md` L81-L82) | verified | P-DUR-UNCERTAIN-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L83-L84/12` | STRUCTURAL | **Publication confirmed, canonical apply incomplete.** The client resumes `Merging` and applies the exact confirmed pending transition once. (`protocol-core/durability.md` L83-L84) | uncovered |  |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L84-L84/13` | STRUCTURAL | Replaying its deterministic application from the last complete prior state is allowed. (`protocol-core/durability.md` L84-L84) | uncovered |  |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L84-L85/6` | MUST NOT | The client MUST NOT generate a replacement Commit or expose a partially advanced canonical state. (`protocol-core/durability.md` L84-L85) | verified | P-DUR-CONFIRMED-01 |  |
| `protocol-core/durability.md#publish-interruption-boundaries@L86-L87/14` | STRUCTURAL | **Canonical apply complete, derived work incomplete.** The client keeps the applied canonical state and reconstructs its dispositions, gates, notifications, deliveries, withdrawals, and invalidations. (`protocol-core/durability.md` L86-L87) | uncovered |  |  |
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

### P-DUR-ATOMIC-01 — PendingPublish or Merging is exposed only with both pending state and obligation durable

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_ATOMIC_01`.
- Formal statement: Whenever the client is up and exposes PendingPublish or Merging, the durable obligation exists and names the durable pending state.
- Expected falsification / finding: PendingPublish is exposed after the first of the two preparation writes.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#observer-atomic-transitions@L121-L121/1` (protocol-core/durability.md L121-L121, disposition `verified`, status `normative`): "The following multi-part changes MUST be atomic from the protocol observer's perspective:"
  - `protocol-core/durability.md#observer-atomic-transitions@L149-L149/3` (protocol-core/durability.md L149-L149, disposition `verified`, status `normative`): "A client MUST NOT expose a partially applied transition."

### P-DUR-BATCH-01 — Journalled and resolved batches are exact frozen batches

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_BATCH_01`.
- Formal statement: Every batch whose dispositions were written, and any durable journal of an application in progress, equals some batch that was frozen.
- Expected falsification / finding: A subset of the frozen batch is journalled and resolved.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#convergence-interruption-boundaries@L106-L108/4` (protocol-core/durability.md L106-L108, disposition `verified`, status `normative`): "- **Frozen-batch resolution.** The client MAY resume deterministic resolution of the exact frozen batch, or abandon the wholly unapplied pass and admit all of its still-eligible inputs and authenticated dependencies to a later pass under the restart exception in [convergence.md](./convergence.md) ("Convergence policy")."
  - `protocol-core/durability.md#convergence-interruption-boundaries@L108-L109/5` (protocol-core/durability.md L108-L109, disposition `verified`, status `normative`): "It MUST NOT resolve or apply an accidental subset of the frozen batch."

### P-DUR-BLOCK-01 — While a required fact is unavailable nothing is applied or published and lifecycle is unchanged

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_BLOCK_01`.
- Formal statement: While the pending state is unreadable, canonical state, the count of publish events and the exposed lifecycle all equal their values when the fact became unavailable.
- Expected falsification / finding: Bytes are published or a transition is applied while the required fact is unavailable.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#restart-equivalence@L67-L68/4` (protocol-core/durability.md L67-L68, disposition `verified`, status `normative`): "If the client cannot yet reconstruct a required fact, it MUST keep the affected transition unapplied and outbound work blocked."

### P-DUR-BRANCH-01 — Exposed tip and dispositions always come from one complete projection

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_BRANCH_01`.
- Formal statement: Whenever the client is up, the exposed tip and exposed dispositions together equal a projection that was complete at some point, including after a crash between the two physical writes of a selected-branch application.
- Expected falsification / finding: After a crash between the tip write and the disposition write the new tip is exposed with the old dispositions.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#convergence-interruption-boundaries@L110-L111/6` (protocol-core/durability.md L110-L111, disposition `verified`, status `normative`): "- **Selected-branch application.** The client MUST recover either the complete observer projection from before the application or the complete projection after it, then finish or replay deterministic work from that boundary."
  - `protocol-core/durability.md#convergence-interruption-boundaries@L111-L112/7` (protocol-core/durability.md L111-L112, disposition `verified`, status `normative`): "It MUST NOT expose a canonical state from one side with dispositions, gates, or application effects from the other."

### P-DUR-COLLECTION-01 — Every frozen batch contains all admitted unresolved inputs, including those admitted before a crash

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_COLLECTION_01`.
- Formal statement: For every freeze in the run history, each input admitted by then that was unresolved and still had its bytes is in the frozen batch.
- Expected falsification / finding: An input admitted before a crash is omitted from the next pass because volatile pass membership was lost.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#convergence-interruption-boundaries@L103-L104/1` (protocol-core/durability.md L103-L104, disposition `verified`, status `normative`): "- **Collection.** The client MAY resume the same collection window when its boundaries are reconstructible, or start a new bounded pass over the still-eligible retained input."
  - `protocol-core/durability.md#convergence-interruption-boundaries@L104-L104/2` (protocol-core/durability.md L104-L104, disposition `verified`, status `normative`): "It MAY restart local collection timers."
  - `protocol-core/durability.md#convergence-interruption-boundaries@L104-L105/3` (protocol-core/durability.md L104-L105, disposition `verified`, status `normative`): "It MUST NOT omit an admitted input merely because volatile pass membership or elapsed monotonic time was lost."

### P-DUR-CONFIRMED-01 — A confirmed unapplied transition resumes Merging with its exact pending state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_CONFIRMED_01`.
- Formal statement: Every acknowledged, unapplied nonce is still the durable obligation and pending state and the client is in Merging; canonical state is always genesis or exactly one prepared pending state.
- Expected falsification / finding: After restart the confirmed transition is not resumed, is replaced, or canonical state is partially advanced.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L84-L85/6` (protocol-core/durability.md L84-L85, disposition `verified`, status `normative`): "The client MUST NOT generate a replacement Commit or expose a partially advanced canonical state."

### P-DUR-CONVERGENCE-01 — A restarted client reaches the same closed-input result as a client that never crashed

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_CONVERGENCE_01`.
- Formal statement: Once both inputs are admitted and all work is finished, the exposed tip and dispositions of the client that crashed and restarted equal those of a reference client that processed the same inputs one at a time without interruption.
- Expected falsification / finding: Pass partitioning or a crash changes the selected tip or a disposition after input closes.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#restart-equivalence@L60-L62/2` (protocol-core/durability.md L60-L62, disposition `verified`, status `normative`): "For convergence, given the same retained authenticated inputs and dependencies, a restarted client that continues executing MUST reach the same canonical protocol-state projection and dispositions as uninterrupted execution under the guarantees and assumptions in [convergence.md](./convergence.md) ("Guarantees and assumptions")."
  - `protocol-core/durability.md#restart-equivalence@L63-L65/3` (protocol-core/durability.md L63-L65, disposition `verified`, status `normative`): "Those differences MAY delay an outcome or cause a different safe intermediate pass, but they MUST NOT change the eventual result after relevant input closes."
  - `protocol-core/durability.md#restart-equivalence@L63-L65/3.2` (protocol-core/durability.md L63-L65, disposition `verified`, status `normative`): "Those differences MAY delay an outcome or cause a different safe intermediate pass, but they MUST NOT change the eventual result after relevant input closes."

### P-DUR-DERIVED-01 — An applied Commit is applied once and never reopens PendingPublish or Merging

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_DERIVED_01`.
- Formal statement: No nonce is applied twice, and whenever the canonical tip is the nonce of the durable obligation the exposed lifecycle is Stable.
- Expected falsification / finding: After a crash following canonical apply the client resumes Merging and applies the Commit again.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L87-L88/7` (protocol-core/durability.md L87-L88, disposition `verified`, status `normative`): "It MUST NOT reapply the Commit or reopen `PendingPublish` merely to finish derived work."

### P-DUR-EFFECT-01 — Bytes met again are never processed as new input a second time

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_EFFECT_01`.
- Formal statement: No input is processed as newly admitted more than once in a run, including redelivery after a crash and restart.
- Expected falsification / finding: Duplicate detection uses volatile state, so a redelivery after restart is processed as new.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#application-effects-after-restart@L188-L188/1` (protocol-core/durability.md L188-L188, disposition `verified`, status `normative`): "- duplicate replay MUST NOT create a second effective delivery or state change;"
  - `protocol-core/durability.md#application-effects-after-restart@L193-L194/2` (protocol-core/durability.md L193-L194, disposition `verified`, status `normative`): "- a `ReInit` commit-attributed state notification remains one effective effect keyed by `commit_digest` and MUST NOT duplicate on restart."

### P-DUR-FACTS-01 — Admitted-input identity records, bytes of unresolved inputs and the publish-attempt mark survive crashes

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_FACTS_01`.
- Formal statement: In every reachable state each admitted input has a durable identity record; each admitted input not yet accounted for still has its bytes unless a storage fault removed them; and every published, unresolved obligation has a durable attempt mark. Releasing bytes of accounted-for input is permitted (MAY).
- Expected falsification / finding: Bytes of an unresolved admitted input are released, or an identity record or attempt mark is missing.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#recoverable-protocol-facts@L23-L24/1` (protocol-core/durability.md L23-L24, disposition `verified`, status `normative`): "For each retained group, a client MUST retain or be able to reconstruct every fact still needed to continue the protocol without changing its result:"
  - `protocol-core/durability.md#recoverable-protocol-facts@L50-L51/2` (protocol-core/durability.md L50-L51, disposition `verified`, status `normative`): "An implementation MAY release a fact when no current or future protocol decision inside the applicable retention horizon, retry obligation, local gate, or application effect depends on it."

### P-DUR-LIFECYCLE-01 — While PendingPublish or Merging is exposed canonical state is the complete prior state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_LIFECYCLE_01`.
- Formal statement: Whenever the client is up and exposes PendingPublish or Merging, the canonical tip is not the pending Commit and the canonical epoch equals the prior epoch stored with the pending state.
- Expected falsification / finding: Canonical epoch advances at confirmation, before the pending state is applied.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#observer-atomic-transitions@L148-L148/2` (protocol-core/durability.md L148-L148, disposition `verified`, status `normative`): "The lifecycle MAY expose `PendingPublish`, `Merging`, or `Recovering` while work is incomplete."

### P-DUR-MISSING-01 — A permanently missing admitted input stays non-terminal and holds the group Unrecoverable

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_MISSING_01`.
- Formal statement: Every admitted input whose bytes were lost and not restored keeps its identity record and non-terminal disposition, and the client is Unrecoverable when up.
- Expected falsification / finding: The group is exposed as Stable while an admitted input is missing.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#missing-or-corrupt-material@L172-L174/2` (protocol-core/durability.md L172-L174, disposition `verified`, status `normative`): "A client in the last case MUST NOT select the only locally available branch, shorten the rollback horizon, discard an uncertain published branch, or convert affected input to a terminal disposition merely to resume operation."

### P-DUR-OBSERVE-01 — Re-emission is suppressed only with an acknowledgement or after re-exposing the projection

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_OBSERVE_01`.
- Formal statement: Whenever the client is up, every due effect it regards as handled without emitting it in this lifetime has a recoverable acknowledgement or the current projection was re-exposed.
- Expected falsification / finding: An effect is suppressed after restart with neither an acknowledgement nor a re-exposed projection.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#application-effects-after-restart@L214-L215/4` (protocol-core/durability.md L214-L215, disposition `verified`, status `normative`): "A client that relies on the second option MUST re-expose the recovered projection after restart before suppressing re-emission."

### P-DUR-PREPARED-01 — A prepared Commit with no possible external publish is never canonical

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_PREPARED_01`.
- Formal statement: No prepared nonce that was never published is the canonical tip, in any state including after restart; abandoning or retrying it is permitted nondeterminism.
- Expected falsification / finding: An unpublished pending state becomes canonical.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L76-L77/1` (protocol-core/durability.md L76-L77, disposition `verified`, status `normative`): "The client MAY abandon the preparation and return to `Stable`, or retry the exact obligation."
  - `protocol-core/durability.md#publish-interruption-boundaries@L77-L77/2` (protocol-core/durability.md L77-L77, disposition `verified`, status `normative`): "It MUST NOT expose the pending state as canonical."

### P-DUR-PREPUBLISH-01 — Published bytes always have a recoverable obligation, prior state and pending state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_PREPUBLISH_01`.
- Formal statement: For every nonce whose bytes became externally observable and whose outcome is not yet canonical, the durable obligation record names it and the durable pending state is present (unless a storage fault removed it), in every state including after a crash between writes.
- Expected falsification / finding: Bytes become externally observable before the obligation record is durable.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L90-L91/8` (protocol-core/durability.md L90-L91, disposition `verified`, status `normative`): "Before any publish attempt can make bytes externally observable, the exact obligation and the prior and pending states needed by cases 2 and 3 MUST be recoverable."

### P-DUR-REEMIT-01 — A due effect regarded as handled is really held by the application

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_REEMIT_01`.
- Formal statement: Whenever the client is up and regards a due effect as handled, the application holds that effect in memory or has acknowledged it.
- Expected falsification / finding: After restart an effect that was only recorded as emitted is treated as delivered and never re-emitted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#application-effects-after-restart@L219-L220/5` (protocol-core/durability.md L219-L220, disposition `verified`, status `normative`): "After restart, a client MUST re-emit an effect whose observation boundary was not established, or re-expose the equivalent reconstructible current projection."

### P-DUR-REPAIR-01 — Unrecoverable is left only after the missing material came back

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_REPAIR_01`.
- Formal statement: If the group was ever Unrecoverable and is now up and Stable, no admitted input is missing and a restore of missing bytes occurred.
- Expected falsification / finding: The client leaves Unrecoverable while an admitted input is still missing.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#missing-or-corrupt-material@L174-L175/4` (protocol-core/durability.md L174-L175, disposition `verified`, status `normative`): "A verified repair, restore, explicit rejoin, or future specified recovery path is required."

### P-DUR-RESTART-01 — The projection right after restart equals the projection right before the crash

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_RESTART_01`.
- Formal statement: When no storage fault occurred while down, the observer projection recomputed from durable state on restart (canonical state, lifecycle, exposed tip, dispositions, admitted inputs, gate) equals the projection captured at the crash.
- Expected falsification / finding: Restart exposes a different disposition, gate, lifecycle or canonical state than before the crash.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#restart-equivalence@L56-L58/1` (protocol-core/durability.md L56-L58, disposition `verified`, status `normative`): "A restart MUST NOT, by itself, change the canonical protocol-state projection defined in [../foundation/conformance.md](../foundation/conformance.md), change an input disposition, clear a local protocol gate, make unresolved outbound work successful, or make an application effect disappear."

### P-DUR-SELECTLOSS-01 — No branch is resolved while a selection-relevant admitted input is missing

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_SELECTLOSS_01`.
- Formal statement: No selected-branch application in the run history happened while the bytes of an admitted, unresolved input were lost.
- Expected falsification / finding: The locally remaining branch is resolved while an admitted input is missing.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#convergence-interruption-boundaries@L115-L117/8` (protocol-core/durability.md L115-L117, disposition `verified`, status `normative`): "Loss or corruption of an admitted input, candidate-parent state, or dependency that could change selection is handled under "Missing or corrupt material" and MUST NOT be hidden by resolving the locally remaining branch."

### P-DUR-UNCERTAIN-01 — Possibly accepted bytes without acknowledgement stay one unresolved obligation in PendingPublish

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_UNCERTAIN_01`.
- Formal statement: Every published, unacknowledged, unresolved nonce is still the durable obligation with its attempt mark and the client is in PendingPublish; the canonical tip is always an acknowledged nonce; at most one published nonce is unresolved.
- Expected falsification / finding: The uncertain obligation is discarded or replaced, or success is assumed without acknowledgement.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L79-L80/3` (protocol-core/durability.md L79-L80, disposition `verified`, status `normative`): "The client MUST treat the obligation as unresolved, remain in `PendingPublish`, and MUST NOT assume either success or failure."
  - `protocol-core/durability.md#publish-interruption-boundaries@L79-L80/3.2` (protocol-core/durability.md L79-L80, disposition `verified`, status `normative`): "The client MUST treat the obligation as unresolved, remain in `PendingPublish`, and MUST NOT assume either success or failure."
  - `protocol-core/durability.md#publish-interruption-boundaries@L80-L81/4` (protocol-core/durability.md L80-L81, disposition `verified`, status `normative`): "It MAY republish the byte-identical obligation to obtain a new acknowledgement satisfying the active transport rule."
  - `protocol-core/durability.md#publish-interruption-boundaries@L81-L82/5` (protocol-core/durability.md L81-L82, disposition `verified`, status `normative`): "It MUST NOT replace the uncertain obligation with newly generated Commit bytes."

### P-DUR-UNRECOVERABLE-01 — Permanent loss of a possibly published transition's state enters Unrecoverable and keeps the uncertainty

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/durability.qnt`; property module: `properties/durability_properties.qnt`; predicate: `P_DUR_UNRECOVERABLE_01`.
- Formal statement: After a storage fault removes the pending state of an obligation whose attempt mark is set, the attempt mark and obligation remain, canonical state is not the lost transition, and the client is Unrecoverable when up.
- Expected falsification / finding: The client returns to Stable, discarding the uncertainty, after losing the state of a possibly published obligation.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Crash/restart state machine for one client with two retained groups, a durable store versus volatile state, a publish pipeline of separate durable writes (pending state, obligation, attempt mark, acknowledgement, apply) and an inbound convergence pipeline (admit, freeze, tip write, disposition write) with crash possible between any two steps, relay duplication and withheld acknowledgements, storage faults and a never-crashing reference client. Two local Commit nonces, two inbound inputs; branch selection abstracted to lowest-id-wins; bounded symbolic search only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/durability.md#publish-interruption-boundaries@L95-L97/9` (protocol-core/durability.md L95-L97, disposition `verified`, status `normative`): "It MUST NOT discard the uncertainty, prepare another group-state change, or select the only locally complete branch merely because the possibly published branch is absent."

## Models

- `protocol/durability.qnt` — properties: P-DUR-ATOMIC-01, P-DUR-BATCH-01, P-DUR-BLOCK-01, P-DUR-BRANCH-01, P-DUR-COLLECTION-01, P-DUR-CONFIRMED-01, P-DUR-CONVERGENCE-01, P-DUR-DERIVED-01, P-DUR-EFFECT-01, P-DUR-FACTS-01, P-DUR-LIFECYCLE-01, P-DUR-MISSING-01, P-DUR-OBSERVE-01, P-DUR-PREPARED-01, P-DUR-PREPUBLISH-01, P-DUR-REEMIT-01, P-DUR-REPAIR-01, P-DUR-RESTART-01, P-DUR-SELECTLOSS-01, P-DUR-UNCERTAIN-01, P-DUR-UNRECOVERABLE-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
