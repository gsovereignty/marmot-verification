# Independent review packet — protocol-core/convergence.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 62; out-of-scope: 1, tested: 1, uncovered: 4, verified: 56.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `protocol-core/convergence.md#app-payload-witnesses@L288-L290/1` | MUST | A witness MUST also be inside the retained app-payload window, evaluated with the candidate's `tip_epoch` as the reference tip (the window formula is in [retained-history.md](./retained-history.md), "App-payload retention"). (`protocol-core/convergence.md` L288-L290) | verified | P-WIT-WINDOW-01 |  |
| `protocol-core/convergence.md#app-payload-witnesses@L315-L317/2` | MAY | Each epoch is evaluated independently; the qualifying sender set MAY differ from epoch to epoch, and no single cohort is required to span all quorum-counted epochs. (`protocol-core/convergence.md` L315-L317) | verified | P-WIT-QUORUM-01 |  |
| `protocol-core/convergence.md#app-payload-witnesses@L327-L328/3` | MUST NOT | App payload traffic MUST NOT let a branch beat an arbitrarily longer valid commit branch. (`protocol-core/convergence.md` L327-L328) | verified | P-CONV-WITNESS-01 |  |
| `protocol-core/convergence.md#applying-the-selected-branch@L384-L385/1` | MUST | Before exposing any result of that replay, it MUST compute the selected branch's canonical state, dispositions, protocol gates or terminal conditions, and application effects. (`protocol-core/convergence.md` L384-L385) | verified | P-CONV-APPLY-01 |  |
| `protocol-core/convergence.md#applying-the-selected-branch@L386-L387/2` | MUST NOT | Interrupted application follows [durability.md](./durability.md) ("Observer-atomic transitions") and MUST NOT expose a partially applied branch. (`protocol-core/convergence.md` L386-L387) | verified | P-CONV-APPLY-01 |  |
| `protocol-core/convergence.md#applying-the-selected-branch@L405-L406/3` | MAY | Applying the selected branch also produces application-visible state notifications for changes the application MAY need to render or act on. (`protocol-core/convergence.md` L405-L406) | verified | P-CONV-NOTIFY-01 |  |
| `protocol-core/convergence.md#applying-the-selected-branch@L429-L432/4` | MUST | When branch selection supersedes a commit the client previously applied — including the client's own published and confirmed commit — the client MUST emit a group-state-change invalidation naming the superseded commit, and every state notification attributed to that commit is withdrawn: the application treats the changes it announced as not having happened. (`protocol-core/convergence.md` L429-L432) | verified | P-CONV-NOTIFY-01, P-INB-INVALIDATION-01 |  |
| `protocol-core/convergence.md#applying-the-selected-branch@L437-L439/5` | MUST NOT | Once convergence is settled, the state notifications still in effect are exactly those derivable from the accepted commits on the selected branch, and a group-state change that lost branch selection MUST NOT remain visible to the application as a completed change. (`protocol-core/convergence.md` L437-L439) | verified | P-CONV-SETTLED-VIEW-01, P-INB-INVALIDATION-01 |  |
| `protocol-core/convergence.md#applying-the-selected-branch@L441-L442/6` | MUST | If required retained state is unavailable, the client MUST report the missing retained anchor and MUST NOT mutate canonical group state. (`protocol-core/convergence.md` L441-L442) | verified | P-RET-ANCHOR-01 |  |
| `protocol-core/convergence.md#applying-the-selected-branch@L441-L442/6.2` | MUST NOT | If required retained state is unavailable, the client MUST report the missing retained anchor and MUST NOT mutate canonical group state. (`protocol-core/convergence.md` L441-L442) | verified | P-RET-ANCHOR-01 |  |
| `protocol-core/convergence.md#branch-selection@L334-L334/3` | STRUCTURAL | Higher `effective_commit_depth`. (`protocol-core/convergence.md` L334-L334) | verified | P-CONV-WITNESS-01, P-CONV-ORDER-01 |  |
| `protocol-core/convergence.md#branch-selection@L335-L335/4` | STRUCTURAL | Witness quorum beats no quorum. (`protocol-core/convergence.md` L335-L335) | verified | P-CONV-WITNESS-01, P-CONV-ORDER-01 |  |
| `protocol-core/convergence.md#branch-selection@L336-L336/5` | STRUCTURAL | Higher `app_witness_score`. (`protocol-core/convergence.md` L336-L336) | verified | P-CONV-WITNESS-01, P-CONV-ORDER-01 |  |
| `protocol-core/convergence.md#branch-selection@L337-L337/6` | STRUCTURAL | Lower `tip_priority` (`privileged` before `ordinary`). (`protocol-core/convergence.md` L337-L337) | verified | P-CONV-WITNESS-01, P-CONV-ORDER-01 |  |
| `protocol-core/convergence.md#branch-selection@L338-L338/7` | STRUCTURAL | Lower `tip_committer`. (`protocol-core/convergence.md` L338-L338) | verified | P-CONV-WITNESS-01, P-CONV-ORDER-01 |  |
| `protocol-core/convergence.md#branch-selection@L339-L339/8` | STRUCTURAL | Lower `tip_digest`. (`protocol-core/convergence.md` L339-L339) | verified | P-CONV-WITNESS-01, P-CONV-ORDER-01 |  |
| `protocol-core/convergence.md#branch-selection@L348-L349/1` | MUST | Every value in this comparison MUST come from MLS-valid bytes, retained state, decrypted app payloads, or the pinned convergence policy. (`protocol-core/convergence.md` L348-L349) | verified | P-CONV-COMPARE-01 |  |
| `protocol-core/convergence.md#branch-selection@L351-L352/2` | MUST NOT | Transport arrival order, transport timestamps, outer transport event ids, and local receive order MUST NOT participate in branch selection. (`protocol-core/convergence.md` L351-L352) | verified | P-CONV-ORDER-01 |  |
| `protocol-core/convergence.md#candidate-branches@L196-L197/5` | DECLARATIVE | Failure against a retained state whose MLS authentication does not match is not an authorization failure and cannot reject the Commit. (`protocol-core/convergence.md` L196-L197) | verified | P-CONV-CANDIDATE-01 |  |
| `protocol-core/convergence.md#candidate-branches@L198-L199/1` | MUST NOT | A candidate edge whose resulting state fails Marmot component invariants MUST NOT be created, so convergence can never select that invalid transition. (`protocol-core/convergence.md` L198-L199) | verified | P-CONV-CANDIDATE-01 |  |
| `protocol-core/convergence.md#candidate-branches@L209-L210/2` | MUST NOT | An implementation MUST NOT infer terminal authorization failure merely from the current absence of that parent. (`protocol-core/convergence.md` L209-L210) | verified | P-CONV-PARENT-01, P-INB-AUTH-01 |  |
| `protocol-core/convergence.md#candidate-branches@L226-L226/3` | MAY | When that condition becomes true, the client reclassifies the Commit as stale and MAY release its retained bytes. (`protocol-core/convergence.md` L226-L226) | verified | P-CONV-SOURCE-EPOCH-01, P-RET-RECLASS-01 |  |
| `protocol-core/convergence.md#candidate-branches@L231-L231/4` | MUST NOT | A client MUST NOT trust transport-provided parent metadata when building a branch. (`protocol-core/convergence.md` L231-L231) | verified | P-CONV-CANDIDATE-01 |  |
| `protocol-core/convergence.md#convergence-policy@L100-L101/11` | MUST NOT | It MUST NOT restart either timer, resnapshot `pass_base_epoch`, or briefly apply the formerly linear edge as canonical state. (`protocol-core/convergence.md` L100-L101) | verified | P-CONV-ADMIT-01 |  |
| `protocol-core/convergence.md#convergence-policy@L108-L108/12` | MUST NOT | The absolute pass deadline starts when the pass starts and MUST NOT restart. (`protocol-core/convergence.md` L108-L108) | verified | P-CONV-SETTLE-01 |  |
| `protocol-core/convergence.md#convergence-policy@L110-L110/31` | STRUCTURAL | `settlement_quiescence_ms` elapsing without selection-relevant input; or (`protocol-core/convergence.md` L110-L110) | uncovered |  |  |
| `protocol-core/convergence.md#convergence-policy@L111-L111/32` | STRUCTURAL | `max_convergence_pass_ms` elapsing. (`protocol-core/convergence.md` L111-L111) | uncovered |  |  |
| `protocol-core/convergence.md#convergence-policy@L115-L116/13` | MUST NOT | This `Resolving` phase MUST NOT wait for a fetch, admit newly retained input, or restart either collection timer. (`protocol-core/convergence.md` L115-L116) | verified | P-CONV-RESOLVE-01 |  |
| `protocol-core/convergence.md#convergence-policy@L119-L120/14` | MUST NOT | Fixed-point resolution is not subject to a protocol wall-clock deadline: device speed MUST NOT make clients resolve the same frozen batch differently. (`protocol-core/convergence.md` L119-L120) | verified | P-CONV-AGREE-01 |  |
| `protocol-core/convergence.md#convergence-policy@L120-L121/15` | MAY | An implementation MAY yield and resume the work locally, but it MUST complete deterministic resolution of that immutable batch before starting another pass. (`protocol-core/convergence.md` L120-L121) | verified | P-CONV-RESOLVE-01 |  |
| `protocol-core/convergence.md#convergence-policy@L120-L121/15.2` | MUST | An implementation MAY yield and resume the work locally, but it MUST complete deterministic resolution of that immutable batch before starting another pass. (`protocol-core/convergence.md` L120-L121) | verified | P-CONV-RESOLVE-01 |  |
| `protocol-core/convergence.md#convergence-policy@L121-L124/16` | MAY | The only exception is process interruption under [durability.md](./durability.md) ("Convergence interruption boundaries"): a wholly unapplied frozen batch MAY instead be abandoned, after which every still-eligible input and authenticated dependency from that batch is admitted to a later pass. (`protocol-core/convergence.md` L121-L124) | verified | P-CONV-ABANDON-01 |  |
| `protocol-core/convergence.md#convergence-policy@L124-L125/17` | MUST NOT | This exception MUST NOT discard an input, resolve an accidental subset, or apply any result from the abandoned batch. (`protocol-core/convergence.md` L124-L125) | verified | P-CONV-ABANDON-01 |  |
| `protocol-core/convergence.md#convergence-policy@L136-L137/18` | MUST NOT | Input arrival time, cutoff time, and pass membership MUST NOT enter candidate validity or the branch score. (`protocol-core/convergence.md` L136-L137) | verified | P-CONV-ORDER-01 |  |
| `protocol-core/convergence.md#convergence-policy@L139-L140/19` | MUST NOT | After relevant input closes under the assumptions above, dividing that same retained input across different bounded passes MUST NOT change the eventual canonical result. (`protocol-core/convergence.md` L139-L140) | verified | P-CONV-PART-01 |  |
| `protocol-core/convergence.md#convergence-policy@L141-L142/20` | MUST NOT | Implementations MUST NOT use timer tuning or pass partitioning to resolve a difference that the deterministic selection rules leave open. (`protocol-core/convergence.md` L141-L142) | verified | P-CONV-NO-TUNING-01 |  |
| `protocol-core/convergence.md#convergence-policy@L144-L146/21` | MUST | After a bounded pass settles in `Stable`, the client MUST give one already-queued local group-state intent one preparation attempt against the selected canonical state before it begins another convergence pass solely because more inbound input is queued. (`protocol-core/convergence.md` L144-L146) | verified | P-CONV-PREPARE-01 |  |
| `protocol-core/convergence.md#convergence-policy@L157-L158/22` | MUST | A future protocol version that changes convergence behavior MUST ship the new policy as a new app component behind a required capability. (`protocol-core/convergence.md` L157-L158) | out-of-scope (Requirement on future protocol versions shipping a new policy component, not current protocol behaviour.) |  |  |
| `protocol-core/convergence.md#convergence-policy@L160-L160/23` | MUST NOT | Clients MUST NOT infer the active policy from software version. (`protocol-core/convergence.md` L160-L160) | tested |  | obligation-protocol-core_convergence_md-convergence-policy-L160-L160_23-1, obligation-protocol-core_convergence_md-convergence-policy-L160-L160_23-2 |
| `protocol-core/convergence.md#convergence-policy@L45-L46/1` | MUST | The v1 convergence policy is a set of protocol constants: every client MUST use exactly the values below. (`protocol-core/convergence.md` L45-L46) | verified | P-CONV-POLICY-01 |  |
| `protocol-core/convergence.md#convergence-policy@L51-L51/2` | MAY | - `max_rewind_commits`: how far back from the current tip a branch MAY fork and still be eligible. (`protocol-core/convergence.md` L51-L51) | verified | P-CONV-ELIGIBLE-01 |  |
| `protocol-core/convergence.md#convergence-policy@L52-L53/3` | MAY | - `app_payload_past_epoch_limit`: how many past MLS epochs MAY still produce delivered app payloads or app-payload witnesses (the exact window formula is in [retained-history.md](./retained-history.md), "App-payload retention"). (`protocol-core/convergence.md` L52-L53) | verified | P-RET-APPWIN-01 |  |
| `protocol-core/convergence.md#convergence-policy@L54-L55/4` | MAY | - `settlement_quiescence_ms`: the minimum time without new selection-relevant input before a client MAY treat a convergence pass as settled and release queued outbound work. (`protocol-core/convergence.md` L54-L55) | verified | P-CONV-SETTLE-01 |  |
| `protocol-core/convergence.md#convergence-policy@L56-L57/5` | MUST NOT | This deadline is measured from the start of collection and MUST NOT be extended by later input. (`protocol-core/convergence.md` L56-L57) | verified | P-CONV-SETTLE-01 |  |
| `protocol-core/convergence.md#convergence-policy@L60-L60/6` | MUST | - `witness_quorum_epochs`: the number of branch epochs that MUST meet sender quorum. (`protocol-core/convergence.md` L60-L60) | verified | P-WIT-QUORUM-01 |  |
| `protocol-core/convergence.md#convergence-policy@L61-L61/7` | MAY | - `max_witness_override_depth`: the maximum commit-depth boost a branch MAY receive from witness quorum. (`protocol-core/convergence.md` L61-L61) | verified | P-CONV-WITNESS-01 |  |
| `protocol-core/convergence.md#convergence-policy@L67-L67/24` | STRUCTURAL | \| `max_rewind_commits`                \| `5`     \| (`protocol-core/convergence.md` L67-L67) | verified | P-INB-STALE-01, P-RET-ANCHOR-01 |  |
| `protocol-core/convergence.md#convergence-policy@L68-L68/25` | STRUCTURAL | \| `app_payload_past_epoch_limit`      \| `5`     \| (`protocol-core/convergence.md` L68-L68) | verified | P-RET-APPWIN-01 |  |
| `protocol-core/convergence.md#convergence-policy@L69-L69/26` | STRUCTURAL | \| `settlement_quiescence_ms`          \| `1000`  \| (`protocol-core/convergence.md` L69-L69) | uncovered |  |  |
| `protocol-core/convergence.md#convergence-policy@L70-L70/27` | STRUCTURAL | \| `max_convergence_pass_ms`           \| `5000`  \| (`protocol-core/convergence.md` L70-L70) | uncovered |  |  |
| `protocol-core/convergence.md#convergence-policy@L71-L71/28` | STRUCTURAL | \| `witness_quorum_senders_per_epoch`  \| `2`     \| (`protocol-core/convergence.md` L71-L71) | verified | P-WIT-QUORUM-01 |  |
| `protocol-core/convergence.md#convergence-policy@L72-L72/29` | STRUCTURAL | \| `witness_quorum_epochs`             \| `1`     \| (`protocol-core/convergence.md` L72-L72) | verified | P-WIT-QUORUM-01 |  |
| `protocol-core/convergence.md#convergence-policy@L73-L73/30` | STRUCTURAL | \| `max_witness_override_depth`        \| `1`     \| (`protocol-core/convergence.md` L73-L73) | verified | P-WIT-QUORUM-01 |  |
| `protocol-core/convergence.md#convergence-policy@L77-L77/8` | MUST NOT | `max_witness_override_depth` MUST NOT exceed `max_rewind_commits`. (`protocol-core/convergence.md` L77-L77) | verified | P-CONV-POLICY-01 |  |
| `protocol-core/convergence.md#convergence-policy@L79-L80/9` | MUST | The version-1 values satisfy this bound, and any future policy component MUST satisfy it. (`protocol-core/convergence.md` L79-L80) | verified | P-CONV-POLICY-01 |  |
| `protocol-core/convergence.md#convergence-policy@L92-L93/10` | MUST NOT | While the lifecycle is `PendingPublish` or `Merging`, inbound input is retained but the scheduler MUST NOT admit it into a new pass. (`protocol-core/convergence.md` L92-L93) | verified | P-CONV-ADMIT-01 |  |
| `protocol-core/convergence.md#eligibility@L271-L271/1` | MUST NOT | Branches outside that horizon MUST NOT be selected. (`protocol-core/convergence.md` L271-L271) | verified | P-CONV-ELIGIBLE-01 |  |
| `protocol-core/convergence.md#eligibility@L273-L273/2` | MUST NOT | A branch that needs a retained state older than the retained anchor MUST NOT be selected. (`protocol-core/convergence.md` L273-L273) | verified | P-CONV-ELIGIBLE-01 |  |
| `protocol-core/convergence.md#fork-detection@L167-L168/1` | MUST | The client MUST enter `Recovering` and open a bounded convergence pass before convergence selects and applies a branch. (`protocol-core/convergence.md` L167-L168) | verified | P-LIFE-RECOVER-01 |  |
| `protocol-core/convergence.md#guarantees-and-assumptions@L16-L18/1` | MUST | For safety, clients that start from the same retained anchor, use the same convergence policy, and resolve the same frozen authenticated input batch with the same retained dependencies MUST select the same canonical branch and assign the same convergence dispositions. (`protocol-core/convergence.md` L16-L18) | verified | P-CONV-AGREE-01 |  |
| `protocol-core/convergence.md#guarantees-and-assumptions@L24-L27/2` | MUST | Given that closure, clients using the same convergence policy that continue executing, retain the required state, revisit deferred work, and have sufficient local resources MUST eventually reach equivalent canonical protocol state as defined in [../foundation/conformance.md](../foundation/conformance.md). (`protocol-core/convergence.md` L24-L27) | verified | P-CONV-LIVENESS-01 |  |
| `protocol-core/convergence.md#same-epoch-races@L378-L379/1` | MUST NOT | Implementations MUST NOT use transport source, relay metadata, or any unauthenticated sender claim in this key. (`protocol-core/convergence.md` L378-L379) | verified | P-CONV-COMPARE-01 |  |

## Properties and cited sentences side by side

### P-CONV-ABANDON-01 — Only a wholly unapplied frozen batch may be abandoned after interruption; every input is re-admitted and no subset or result is applied

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_ABANDON_01`.
- Formal statement: The only exception to completing resolution is process interruption: a wholly unapplied frozen batch may be abandoned, after which every still-eligible input and authenticated dependency from that batch is admitted to a later pass; the exception must not discard an input, resolve an accidental subset, or apply any result from the abandoned batch (protocol-core/convergence.md L121-L125).
- Expected falsification / finding: A batch is abandoned without interruption or while partly applied, input is discarded, a subset is resolved, or a result is applied from the abandoned batch.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic interruption and abandonment templates; bounded simulation only, physical crash timing and storage durability abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L121-L124/16` (protocol-core/convergence.md L121-L124, disposition `verified`, status `normative`): "The only exception is process interruption under [durability.md](./durability.md) ("Convergence interruption boundaries"): a wholly unapplied frozen batch MAY instead be abandoned, after which every still-eligible input and authenticated dependency from that batch is admitted to a later pass."
  - `protocol-core/convergence.md#convergence-policy@L124-L125/17` (protocol-core/convergence.md L124-L125, disposition `verified`, status `normative`): "This exception MUST NOT discard an input, resolve an accidental subset, or apply any result from the abandoned batch."

### P-CONV-ADMIT-01 — PendingPublish/Merging block pass admission; linear Commits apply only after cutoff and divergent edges force Recovering

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_ADMIT_01`.
- Formal statement: While the lifecycle is PendingPublish or Merging inbound input is retained but the scheduler does not admit it into a new pass; a linear Commit is applied only after cutoff and resolution, never while Syncing; an eligible divergent edge admitted before cutoff changes Stable to Recovering (protocol-core/convergence.md L92-L93, L100-L101).
- Expected falsification / finding: Input is admitted during PendingPublish or Merging, a linear Commit advances canonical state before cutoff, or a divergent edge does not move Stable to Recovering.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic admission and lifecycle templates; bounded simulation only, concrete queue and message contents abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L100-L101/11` (protocol-core/convergence.md L100-L101, disposition `verified`, status `normative`): "It MUST NOT restart either timer, resnapshot `pass_base_epoch`, or briefly apply the formerly linear edge as canonical state."
  - `protocol-core/convergence.md#convergence-policy@L92-L93/10` (protocol-core/convergence.md L92-L93, disposition `verified`, status `normative`): "While the lifecycle is `PendingPublish` or `Merging`, inbound input is retained but the scheduler MUST NOT admit it into a new pass."

### P-CONV-AGREE-01 — Clients resolving the same frozen input and base select the same branch

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence.qnt`; property module: `properties/convergence_properties.qnt`; predicate: `P_CONV_AGREE_01`.
- Formal statement: Any two clients that resolved the same frozen batch (same candidate snapshot, canonical chain, pass base and retained anchor) recorded the same selected chain.
- Expected falsification / finding: Two clients with equal frozen batches and bases select different chains.
- Bounds/abstraction: `{"constants":{"MaxRewind":5,"clients":2},"soundness_note":"Bounded simulation over generated chains; the non-vacuity predicate requires two clients sharing a frozen batch with at least two eligible candidates."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L119-L120/14` (protocol-core/convergence.md L119-L120, disposition `verified`, status `normative`): "Fixed-point resolution is not subject to a protocol wall-clock deadline: device speed MUST NOT make clients resolve the same frozen batch differently."
  - `protocol-core/convergence.md#guarantees-and-assumptions@L16-L18/1` (protocol-core/convergence.md L16-L18, disposition `verified`, status `normative`): "For safety, clients that start from the same retained anchor, use the same convergence policy, and resolve the same frozen authenticated input batch with the same retained dependencies MUST select the same canonical branch and assign the same convergence dispositions."

### P-CONV-APPLY-01 — Selected-branch replay exposes only fully computed complete projections and never a partially applied interrupted branch

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_APPLY_01`.
- Formal statement: Before exposing any result of selected-branch replay the client must compute the resulting canonical state, dispositions, protocol gates or terminal conditions, and application effects as one complete observer projection; interrupted application follows observer-atomic transitions and must not expose a partially applied branch (protocol-core/convergence.md L384-L387).
- Expected falsification / finding: A result is exposed before all projection fields are computed, or an interrupted partially applied branch is exposed.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic projection/interruption templates; bounded simulation only, observer-atomic storage mechanics abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#applying-the-selected-branch@L384-L385/1` (protocol-core/convergence.md L384-L385, disposition `verified`, status `normative`): "Before exposing any result of that replay, it MUST compute the selected branch's canonical state, dispositions, protocol gates or terminal conditions, and application effects."
  - `protocol-core/convergence.md#applying-the-selected-branch@L386-L387/2` (protocol-core/convergence.md L386-L387, disposition `verified`, status `normative`): "Interrupted application follows [durability.md](./durability.md) ("Observer-atomic transitions") and MUST NOT expose a partially applied branch."

### P-CONV-CANDIDATE-01 — Auth mismatch is not authorization failure; invariant-failing edges are not created; transport parent metadata is not trusted

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_CANDIDATE_01`.
- Formal statement: Failure against a retained state whose MLS authentication does not match is not an authorization failure and cannot reject the Commit; a candidate edge whose resulting state fails Marmot component invariants must not be created; a client must not trust transport-provided parent metadata when building a branch (protocol-core/convergence.md L196-L199, L231).
- Expected falsification / finding: An MLS authentication mismatch is treated as authorization failure or rejects the Commit, an invariant-failing candidate edge is created, or transport parent metadata is trusted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic candidate-branch checks; bounded simulation only, MLS authentication and component-invariant computation abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#candidate-branches@L196-L197/5` (protocol-core/convergence.md L196-L197, disposition `verified`, status `normative`): "Failure against a retained state whose MLS authentication does not match is not an authorization failure and cannot reject the Commit."
  - `protocol-core/convergence.md#candidate-branches@L198-L199/1` (protocol-core/convergence.md L198-L199, disposition `verified`, status `normative`): "A candidate edge whose resulting state fails Marmot component invariants MUST NOT be created, so convergence can never select that invalid transition."
  - `protocol-core/convergence.md#candidate-branches@L231-L231/4` (protocol-core/convergence.md L231-L231, disposition `verified`, status `normative`): "A client MUST NOT trust transport-provided parent metadata when building a branch."

### P-CONV-COMPARE-01 — Branch comparison uses only MLS-valid bytes, retained state, decrypted payloads, or pinned policy; same-epoch key excludes transport/unauthenticated data

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_COMPARE_01`.
- Formal statement: Every value in branch comparison comes from MLS-valid bytes, retained state, decrypted app payloads, or the pinned convergence policy; the same-epoch ordering key never uses transport source, relay metadata, or an unauthenticated sender claim (protocol-core/convergence.md L348-L349, L378-L379).
- Expected falsification / finding: A comparison value comes from an unallowed source or the same-epoch ordering key uses transport source, relay metadata, or an unauthenticated sender claim.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic provenance templates over allowed and disallowed sources; bounded simulation only, actual bytes and relay metadata abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#branch-selection@L348-L349/1` (protocol-core/convergence.md L348-L349, disposition `verified`, status `normative`): "Every value in this comparison MUST come from MLS-valid bytes, retained state, decrypted app payloads, or the pinned convergence policy."
  - `protocol-core/convergence.md#same-epoch-races@L378-L379/1` (protocol-core/convergence.md L378-L379, disposition `verified`, status `normative`): "Implementations MUST NOT use transport source, relay metadata, or any unauthenticated sender claim in this key."

### P-CONV-ELIGIBLE-01 — Only branches inside the rollback horizon and requiring retained state at or after the anchor are selected

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_ELIGIBLE_01`.
- Formal statement: Relative to the fixed pass_base_epoch, a branch is eligible only when pass_base_epoch - fork_epoch <= max_rewind_commits and the retained state it requires is at or after the retained anchor; branches outside that horizon or requiring state older than the retained anchor are not selected (protocol-core/convergence.md L51, L271, L273).
- Expected falsification / finding: A branch outside the rollback horizon or requiring retained state older than the retained anchor is selected.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic eligibility templates over small epoch values; bounded simulation only, no unbounded branch histories."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L51-L51/2` (protocol-core/convergence.md L51-L51, disposition `verified`, status `normative`): "- `max_rewind_commits`: how far back from the current tip a branch MAY fork and still be eligible."
  - `protocol-core/convergence.md#eligibility@L271-L271/1` (protocol-core/convergence.md L271-L271, disposition `verified`, status `normative`): "Branches outside that horizon MUST NOT be selected."
  - `protocol-core/convergence.md#eligibility@L273-L273/2` (protocol-core/convergence.md L273-L273, disposition `verified`, status `normative`): "A branch that needs a retained state older than the retained anchor MUST NOT be selected."

### P-CONV-LIVENESS-01 — Bounded fair-progress model: closed input, same policy, retained state, revisited deferred work and sufficient resources reach equivalent canonical state

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_LIVENESS_01`.
- Formal statement: Given closed relevant input (finite valid selection-relevant input and authenticated dependencies), clients using the same convergence policy that continue executing, retain the required state, revisit deferred work, and have sufficient local resources must eventually reach equivalent canonical protocol state (protocol-core/convergence.md L24-L27).
- Expected falsification / finding: Under closed input, same policy, retained state, revisited deferred work, sufficient resources and fair execution, clients fail to reach equivalent canonical state.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Bounded finite-step fairness model only; does not establish unbounded liveness, which remains outside bounded simulation evidence."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#guarantees-and-assumptions@L24-L27/2` (protocol-core/convergence.md L24-L27, disposition `verified`, status `normative`): "Given that closure, clients using the same convergence policy that continue executing, retain the required state, revisit deferred work, and have sufficient local resources MUST eventually reach equivalent canonical protocol state as defined in [../foundation/conformance.md](../foundation/conformance.md)."

### P-CONV-NO-TUNING-01 — Timer tuning and pass partitioning cannot resolve a difference the deterministic selection rules leave open

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_NO_TUNING_01`.
- Formal statement: Implementations must not use timer tuning or pass partitioning to resolve a difference that the deterministic selection rules leave open (protocol-core/convergence.md L141-L142).
- Expected falsification / finding: Timer tuning or pass partitioning changes the selected result while a deterministic difference is open.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic tuning-attempt templates; bounded simulation only, scheduler timing and pass partitioning mechanisms abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L141-L142/20` (protocol-core/convergence.md L141-L142, disposition `verified`, status `normative`): "Implementations MUST NOT use timer tuning or pass partitioning to resolve a difference that the deterministic selection rules leave open."

### P-CONV-NOTIFY-01 — Selected-branch notifications are well-formed and superseding an applied Commit emits invalidation naming it and withdraws attributed notifications

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_NOTIFY_01`.
- Formal statement: Applying a selected branch produces well-formed application-visible state notifications for allowed changes derived from selected accepted Commits; when branch selection supersedes a previously applied Commit, including the client's own published and confirmed Commit, the client emits a group-state-change invalidation naming the superseded Commit and withdraws every state notification attributed to that Commit (protocol-core/convergence.md L405-L406, L429-L432).
- Expected falsification / finding: A spurious or malformed notification is emitted, or a superseded applied Commit does not emit an invalidation naming it or fails to withdraw attributed notifications.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic notification and supersession templates; bounded simulation only, exact notification object shape is implementation-defined upstream."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#applying-the-selected-branch@L405-L406/3` (protocol-core/convergence.md L405-L406, disposition `verified`, status `normative`): "Applying the selected branch also produces application-visible state notifications for changes the application MAY need to render or act on."
  - `protocol-core/convergence.md#applying-the-selected-branch@L429-L432/4` (protocol-core/convergence.md L429-L432, disposition `verified`, status `normative`): "When branch selection supersedes a commit the client previously applied — including the client's own published and confirmed commit — the client MUST emit a group-state-change invalidation naming the superseded commit, and every state notification attributed to that commit is withdrawn: the application treats the changes it announced as not having happened."

### P-CONV-ORDER-01 — Selection order is depth, quorum, witness score, priority, committer, digest

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence.qnt`; property module: `properties/convergence_properties.qnt`; predicate: `P_CONV_ORDER_01`.
- Formal statement: Every resolved pass selected an eligible candidate, the current canonical suffix included, that no other eligible candidate outranks under the six upstream criteria (effective depth, quorum, witness score, priority, committer, digest). The ranking is re-expressed in the property module as one integer key over shared commit paths; it does not call the model's comparator.
- Expected falsification / finding: The selected chain is ineligible or is outranked by another eligible candidate.
- Bounds/abstraction: `{"constants":{"MaxRewind":5,"clients":2},"soundness_note":"Bounded simulation; the non-vacuity predicate requires a pass with at least three candidates in which the canonical suffix lost."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#branch-selection@L334-L334/3` (protocol-core/convergence.md L334-L334, disposition `verified`, status `normative`): "Higher `effective_commit_depth`."
  - `protocol-core/convergence.md#branch-selection@L335-L335/4` (protocol-core/convergence.md L335-L335, disposition `verified`, status `normative`): "Witness quorum beats no quorum."
  - `protocol-core/convergence.md#branch-selection@L336-L336/5` (protocol-core/convergence.md L336-L336, disposition `verified`, status `normative`): "Higher `app_witness_score`."
  - `protocol-core/convergence.md#branch-selection@L337-L337/6` (protocol-core/convergence.md L337-L337, disposition `verified`, status `normative`): "Lower `tip_priority` (`privileged` before `ordinary`)."
  - `protocol-core/convergence.md#branch-selection@L338-L338/7` (protocol-core/convergence.md L338-L338, disposition `verified`, status `normative`): "Lower `tip_committer`."
  - `protocol-core/convergence.md#branch-selection@L339-L339/8` (protocol-core/convergence.md L339-L339, disposition `verified`, status `normative`): "Lower `tip_digest`."
  - `protocol-core/convergence.md#branch-selection@L351-L352/2` (protocol-core/convergence.md L351-L352, disposition `verified`, status `normative`): "Transport arrival order, transport timestamps, outer transport event ids, and local receive order MUST NOT participate in branch selection."
  - `protocol-core/convergence.md#convergence-policy@L136-L137/18` (protocol-core/convergence.md L136-L137, disposition `verified`, status `normative`): "Input arrival time, cutoff time, and pass membership MUST NOT enter candidate validity or the branch score."

### P-CONV-PARENT-01 — A commit with an unavailable parent is deferred or expired, never rejected for the absent parent

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence.qnt`; property module: `properties/convergence_properties.qnt`; predicate: `P_CONV_PARENT_01`.
- Formal statement: A commit whose candidate parent is unavailable is deferred, or stale once its source epoch leaves the rollback horizon, and is never given a rejection category merely for the absent parent.
- Expected falsification / finding: A missing-parent commit is rejected, accepted or invalidated.
- Bounds/abstraction: `{"constants":{"MaxRewind":5,"clients":2},"soundness_note":"Bounded simulation over generated commits (valid, authorization-failing, badly signed) and parent arrival; the non-vacuity predicate requires a deferred missing-parent commit that would fail validation."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#candidate-branches@L209-L210/2` (protocol-core/convergence.md L209-L210, disposition `verified`, status `normative`): "An implementation MUST NOT infer terminal authorization failure merely from the current absence of that parent."

### P-CONV-PART-01 — Partitioning retained input across passes does not change the quiescent result (falsified in this model)

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `tlc`; scope: `bounded`; expected outcome: `falsified`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence.qnt`; property module: `properties/convergence_properties.qnt`; predicate: `P_CONV_PART_01`.
- Formal statement: Two quiescent clients that retain the same chains and the same anchor hold the same canonical chain, membership and tip epoch (convergence.md L139-142).
- Expected falsification / finding: Two clients receive the same two chains in different orders. The first chain each client adopts moves its pass base, and the rollback-horizon eligibility rule (convergence.md L265-279) then excludes the other chain for one client but not the other, so both are quiescent on different canonical chains. Recorded as a tension between L139-142 and L265-279 for upstream review; it is a result about this model of the two passages, not a confirmed upstream defect.
- Bounds/abstraction: `{"constants":{"MaxRewind":5,"clients":2},"soundness_note":"Falsified by a concrete two-client witness and by bounded simulation of a restricted schedule (two prepared chains, delivery and full passes only). The unrestricted bounded simulation did not reach this state at the declared bounds, which is why the restricted schedule is registered."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L139-L140/19` (protocol-core/convergence.md L139-L140, disposition `verified`, status `normative`): "After relevant input closes under the assumptions above, dividing that same retained input across different bounded passes MUST NOT change the eventual canonical result."

### P-CONV-POLICY-01 — Convergence policy v1 uses exact constants and max_witness_override_depth never exceeds max_rewind_commits

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_POLICY_01`.
- Formal statement: Every client uses exactly the pinned v1 convergence-policy constants (max_rewind_commits 5, app_payload_past_epoch_limit 5, settlement_quiescence_ms 1000, max_convergence_pass_ms 5000, witness_quorum_senders_per_epoch 2, witness_quorum_epochs 1, max_witness_override_depth 1), max_witness_override_depth never exceeds max_rewind_commits, and any future policy component satisfies that bound (protocol-core/convergence.md L45-L46, L77, L79-L80).
- Expected falsification / finding: A client accepts a wrong v1 policy constant or a future policy component whose max_witness_override_depth exceeds max_rewind_commits.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite policy-configuration event templates over pinned constants and a bounded future-policy probe; bounded simulation only, no policy-version wire encoding."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L45-L46/1` (protocol-core/convergence.md L45-L46, disposition `verified`, status `normative`): "The v1 convergence policy is a set of protocol constants: every client MUST use exactly the values below."
  - `protocol-core/convergence.md#convergence-policy@L77-L77/8` (protocol-core/convergence.md L77-L77, disposition `verified`, status `normative`): "`max_witness_override_depth` MUST NOT exceed `max_rewind_commits`."
  - `protocol-core/convergence.md#convergence-policy@L79-L80/9` (protocol-core/convergence.md L79-L80, disposition `verified`, status `normative`): "The version-1 values satisfy this bound, and any future policy component MUST satisfy it."

### P-CONV-PREPARE-01 — Queued admin-authorized or same-account intent gets one preparation attempt before a queued-input pass; self-update/Leave do not

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_PREPARE_01`.
- Formal statement: After a bounded pass settles in Stable the client gives one already-queued admin-authorized or same-account local group-state intent one preparation attempt against the selected canonical state before beginning another pass solely because more inbound input is queued; self-update and Leave receive no such attempt; inbound input remains durably retained; a blocked attempt proceeds rather than waiting; a prepared Commit still follows normal publication and convergence rules (protocol-core/convergence.md L144-L146).
- Expected falsification / finding: A queued eligible intent is skipped before a queued-input pass, self-update or Leave receives an attempt, inbound input is not retained, a blocked attempt waits, or a prepared Commit bypasses normal rules.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic scheduling-order templates; bounded simulation only, preparation attempt internals and publication transport abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L144-L146/21` (protocol-core/convergence.md L144-L146, disposition `verified`, status `normative`): "After a bounded pass settles in `Stable`, the client MUST give one already-queued local group-state intent one preparation attempt against the selected canonical state before it begins another convergence pass solely because more inbound input is queued."

### P-CONV-RESOLVE-01 — Resolving does not wait, admit input, or restart timers; local yield is allowed and later passes require completed immutable resolution

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_RESOLVE_01`.
- Formal statement: The Resolving phase does not wait for a fetch, admit newly retained input, or restart either collection timer; an implementation may yield and resume locally but must complete deterministic resolution of the immutable frozen batch before starting another pass (protocol-core/convergence.md L115-L116, L120-L121).
- Expected falsification / finding: Resolving waits for a fetch, admits new input, restarts a timer, or a new pass starts before the immutable batch resolution completes.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic resolution-phase templates; bounded simulation only, local yielding and device scheduling abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L115-L116/13` (protocol-core/convergence.md L115-L116, disposition `verified`, status `normative`): "This `Resolving` phase MUST NOT wait for a fetch, admit newly retained input, or restart either collection timer."
  - `protocol-core/convergence.md#convergence-policy@L120-L121/15` (protocol-core/convergence.md L120-L121, disposition `verified`, status `normative`): "An implementation MAY yield and resume the work locally, but it MUST complete deterministic resolution of that immutable batch before starting another pass."
  - `protocol-core/convergence.md#convergence-policy@L120-L121/15.2` (protocol-core/convergence.md L120-L121, disposition `verified`, status `normative`): "An implementation MAY yield and resume the work locally, but it MUST complete deterministic resolution of that immutable batch before starting another pass."

### P-CONV-SETTLE-01 — Quiescence and absolute pass deadline never restart or extend, and linear/divergent/disband changes do not resnapshot or apply early

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_SETTLE_01`.
- Formal statement: A pass settles only after settlement_quiescence_ms without selection-relevant input; the absolute pass deadline starts at pass start, is never extended by later input, and admitting a linear, divergent or disband edge does not restart either timer, resnapshot pass_base_epoch, or apply the formerly linear edge as canonical state before cutoff (protocol-core/convergence.md L54-L57, L100-L101, L108).
- Expected falsification / finding: A pass settles before the quiescence interval, the absolute deadline is restarted or extended by later input, pass_base_epoch is resnapshotted, or the formerly linear edge is applied early.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic timer and lifecycle-change templates; bounded simulation only, local monotonic clock abstracted to integer milliseconds."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L108-L108/12` (protocol-core/convergence.md L108-L108, disposition `verified`, status `normative`): "The absolute pass deadline starts when the pass starts and MUST NOT restart."
  - `protocol-core/convergence.md#convergence-policy@L54-L55/4` (protocol-core/convergence.md L54-L55, disposition `verified`, status `normative`): "- `settlement_quiescence_ms`: the minimum time without new selection-relevant input before a client MAY treat a convergence pass as settled and release queued outbound work."
  - `protocol-core/convergence.md#convergence-policy@L56-L57/5` (protocol-core/convergence.md L56-L57, disposition `verified`, status `normative`): "This deadline is measured from the start of collection and MUST NOT be extended by later input."

### P-CONV-SETTLED-VIEW-01 — Once settled, visible notifications derive exactly from accepted Commits on the selected branch and losing changes are not visible

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence_policy.qnt`; property module: `properties/convergence_policy_properties.qnt`; predicate: `P_CONV_SETTLED_VIEW_01`.
- Formal statement: Once convergence is settled, the state notifications still in effect are exactly those derivable from the accepted commits on the selected branch, and a group-state change that lost branch selection must not remain visible to the application as a completed change (protocol-core/convergence.md L437-L439).
- Expected falsification / finding: At settlement a notification not derivable from selected accepted Commits remains visible, or a losing branch change remains visible as completed.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic settled-view templates; bounded simulation only, notification presentation shape abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#applying-the-selected-branch@L437-L439/5` (protocol-core/convergence.md L437-L439, disposition `verified`, status `normative`): "Once convergence is settled, the state notifications still in effect are exactly those derivable from the accepted commits on the selected branch, and a group-state change that lost branch selection MUST NOT remain visible to the application as a completed change."

### P-CONV-SOURCE-EPOCH-01 — Deferred commit expiry uses authenticated source_epoch

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/convergence.qnt`; property module: `properties/convergence_properties.qnt`; predicate: `P_CONV_SOURCE_EPOCH_01`.
- Formal statement: A missing-parent commit inside the retained anchor is stale exactly when canonical_tip_epoch - source_epoch > max_rewind_commits.
- Expected falsification / finding: Deferred expiry verdict differs from canonical_tip_epoch - source_epoch > max_rewind_commits.
- Bounds/abstraction: `{"constants":{"MaxRewind":5,"clients":2},"soundness_note":"Bounded simulation; the non-vacuity predicate requires an expired missing-parent commit."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#candidate-branches@L226-L226/3` (protocol-core/convergence.md L226-L226, disposition `verified`, status `normative`): "When that condition becomes true, the client reclassifies the Commit as stale and MAY release its retained bytes."

### P-CONV-WITNESS-01 — Branch selection applies the six ordered criteria

- Status: `active`; claimed evidence class: `bounded-antecedent-unreached`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/app_witness.qnt`; property module: `properties/app_witness_properties.qnt`; predicate: `P_CONV_WITNESS_01`.
- Formal statement: The selected branch is the unique survivor of filtering the eligible candidates successively by higher effective depth, quorum over no quorum, higher witness score, privileged before ordinary tip priority, lower tip committer and lower tip digest; its raw depth is at most max_witness_override_depth below the longest candidate (convergence.md L327-339).
- Expected falsification / finding: Selection ignores the witness score or applies the criteria in a different order.
- Bounds/abstraction: `{"constants":{"MaxWitnessOverrideDepth":1,"WitnessQuorumEpochs":1,"WitnessQuorumSendersPerEpoch":2,"branchDepthBound":4},"soundness_note":"Bounded generated branches and witnesses; raw depth is derived from fork and tip epochs. Tip committer and tip digest are abstract integers standing for the byte-wise orders. Eligibility is an input owned by the convergence model."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#app-payload-witnesses@L327-L328/3` (protocol-core/convergence.md L327-L328, disposition `verified`, status `normative`): "App payload traffic MUST NOT let a branch beat an arbitrarily longer valid commit branch."
  - `protocol-core/convergence.md#branch-selection@L334-L334/3` (protocol-core/convergence.md L334-L334, disposition `verified`, status `normative`): "Higher `effective_commit_depth`."
  - `protocol-core/convergence.md#branch-selection@L335-L335/4` (protocol-core/convergence.md L335-L335, disposition `verified`, status `normative`): "Witness quorum beats no quorum."
  - `protocol-core/convergence.md#branch-selection@L336-L336/5` (protocol-core/convergence.md L336-L336, disposition `verified`, status `normative`): "Higher `app_witness_score`."
  - `protocol-core/convergence.md#branch-selection@L337-L337/6` (protocol-core/convergence.md L337-L337, disposition `verified`, status `normative`): "Lower `tip_priority` (`privileged` before `ordinary`)."
  - `protocol-core/convergence.md#branch-selection@L338-L338/7` (protocol-core/convergence.md L338-L338, disposition `verified`, status `normative`): "Lower `tip_committer`."
  - `protocol-core/convergence.md#branch-selection@L339-L339/8` (protocol-core/convergence.md L339-L339, disposition `verified`, status `normative`): "Lower `tip_digest`."
  - `protocol-core/convergence.md#convergence-policy@L61-L61/7` (protocol-core/convergence.md L61-L61, disposition `verified`, status `normative`): "- `max_witness_override_depth`: the maximum commit-depth boost a branch MAY receive from witness quorum."

### P-INB-AUTH-01 — Signature and authorization failures after parent authentication are terminal

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_AUTH_01`.
- Formal statement: Signature and authorization failures are terminal pre-convergence rejections (invalid_signature, authorization_failed) with no convergence disposition, issued only after the candidate parent is authenticated; accepted input passed both checks.
- Expected falsification / finding: An authorization failure after parent authentication is deferred or accepted, or is inferred while the parent is absent.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery, parent arrival (authenticating or not), tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids (anchor 3, tip 6, max_rewind_commits 5). Sender-signature and authorization results are per-message facts; bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#candidate-branches@L209-L210/2` (protocol-core/convergence.md L209-L210, disposition `verified`, status `normative`): "An implementation MUST NOT infer terminal authorization failure merely from the current absence of that parent."

### P-INB-INVALIDATION-01 — Superseding a previously applied commit invalidates its notification

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_INVALIDATION_01`.
- Formal statement: When convergence supersedes a commit the client previously applied, the client emits a group-state-change invalidation naming the superseded commit and withdraws state notifications attributed to that commit, so no contradictory group-state change remains visible (protocol-core/inbound-processing.md L136-L139).
- Expected falsification / finding: A previously applied Commit that is no longer on the canonical chain is not named in an invalidation, still has a notification in effect, or is still accepted; or the notifications in effect differ from the canonical Commits.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids (anchor 3, tip 6, max_rewind_commits 5). The competing branch is the set of retained valid fork candidates and the environment decides that it wins; branch scoring and chain contiguity are left to protocol/convergence.qnt. Bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#applying-the-selected-branch@L429-L432/4` (protocol-core/convergence.md L429-L432, disposition `verified`, status `normative`): "When branch selection supersedes a commit the client previously applied — including the client's own published and confirmed commit — the client MUST emit a group-state-change invalidation naming the superseded commit, and every state notification attributed to that commit is withdrawn: the application treats the changes it announced as not having happened."
  - `protocol-core/convergence.md#applying-the-selected-branch@L437-L439/5` (protocol-core/convergence.md L437-L439, disposition `verified`, status `normative`): "Once convergence is settled, the state notifications still in effect are exactly those derivable from the accepted commits on the selected branch, and a group-state change that lost branch selection MUST NOT remain visible to the application as a completed change."
  - `protocol-core/inbound-processing.md#application-visible-output@L136-L139/1` (protocol-core/inbound-processing.md L136-L139, disposition `verified`, status `normative`): "When convergence supersedes a commit the client previously applied, the client MUST emit a group-state-change invalidation naming the superseded commit, and state notifications attributed to that commit are withdrawn from application output (see [convergence.md](./convergence.md), "Applying the selected branch"), so the application never keeps rendering a group-state change that the canonical state contradicts."

### P-INB-STALE-01 — Input older than retained anchor is stale and never mutates canonical state

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/inbound.qnt`; property module: `properties/inbound_properties.qnt`; predicate: `P_INB_STALE_01`.
- Formal statement: A Commit older than the retained anchor is stale (BeyondAnchor) even when it is inside the rollback horizon; every stale input is older than the anchor, older than the rollback horizon or app-payload window, or on a permanently ineligible losing branch; stale is permanent, stale input is never canonical and has no application output, and processing inbound input moves the canonical tip only by applying exactly one accepted Commit whose source epoch was the tip (protocol-core/retained-history.md L53-L54; protocol-core/inbound-processing.md L96-L109).
- Expected falsification / finding: A Commit below the retained anchor is deferred, a fork candidate or applied instead of stale, a stale input later changes disposition, or the canonical tip moves while processing input that was not applied.
- Bounds/abstraction: `{"constants":{"MaxId":3,"anchor":3,"tip_epoch":6},"soundness_note":"State machine for one receiving client with nondeterministic delivery order, redelivery, parent arrival, tip advances elsewhere, retained-state loss and at most one branch selection, over at most 3 message ids. The retained anchor (3) is closer to the tip (6) than max_rewind_commits (5), so the anchor rule and the horizon rule differ; the anchor does not move. Bounded symbolic search and bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L67-L67/24` (protocol-core/convergence.md L67-L67, disposition `verified`, status `normative`): "\| `max_rewind_commits`                \| `5`     \|"
  - `protocol-core/inbound-processing.md#stale-input@L109-L109/2` (protocol-core/inbound-processing.md L109-L109, disposition `verified`, status `normative`): "Stale input MUST NOT mutate canonical group state."
  - `protocol-core/inbound-processing.md#stale-input@L96-L96/1` (protocol-core/inbound-processing.md L96-L96, disposition `verified`, status `normative`): "Input that cannot affect the group MUST receive a stale disposition."
  - `protocol-core/retained-history.md#late-commits@L53-L54/2` (protocol-core/retained-history.md L53-L54, disposition `verified`, status `normative`): "- If the source epoch is older than the retained anchor, the commit MUST receive a stale disposition, reported as `BeyondAnchor`."

### P-LIFE-RECOVER-01 — Recovering is entered and left only as group-state.md allows

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/lifecycle.qnt`; property module: `properties/lifecycle_properties.qnt`; predicate: `P_LIFE_RECOVER_01`.
- Formal statement: The group is in Recovering exactly while a pass holds admitted candidates; Stable->Recovering happens only for a fork, a disband or ReInit candidate, or retained input; Disbanded and Reinitialized are entered only from Recovering by selecting a candidate of that kind; canonical state changes only by linear advancement in Stable, the own staged commit in Merging, or a selected branch in Recovering.
- Expected falsification / finding: Convergence-relevant input observed while Merging enters Recovering directly, or a terminal state is entered without a selected candidate of that kind.
- Bounds/abstraction: `{"constants":{"states":7},"soundness_note":"Bounded state-machine transitions over all lifecycle states."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#fork-detection@L167-L168/1` (protocol-core/convergence.md L167-L168, disposition `verified`, status `normative`): "The client MUST enter `Recovering` and open a bounded convergence pass before convergence selects and applies a branch."

### P-RET-ANCHOR-01 — Retained anchor and rollback horizon map late commits to stale or deferred

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/retained_history.qnt`; property module: `properties/retained_properties.qnt`; predicate: `P_RET_ANCHOR_01`.
- Formal statement: A commit whose source epoch is older than the retained anchor is stale (BeyondAnchor). MissingRetainedAnchor is reported exactly when required retained state is lost and the source epoch is inside the rollback horizon of the pass base; it moves the group to Unrecoverable, after which the canonical tip never changes. A missing parent alone is deferred, not Unrecoverable.
- Expected falsification / finding: The canonical tip advances after Unrecoverable, or lost state outside the rollback horizon is reported as MissingRetainedAnchor.
- Bounds/abstraction: `{"constants":{"MaxRewind":5,"anchor":1,"canonical_tip":6},"soundness_note":"Bounded boundary tips exercise source-epoch expiry and anchor cutoff."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#applying-the-selected-branch@L441-L442/6` (protocol-core/convergence.md L441-L442, disposition `verified`, status `normative`): "If required retained state is unavailable, the client MUST report the missing retained anchor and MUST NOT mutate canonical group state."
  - `protocol-core/convergence.md#applying-the-selected-branch@L441-L442/6.2` (protocol-core/convergence.md L441-L442, disposition `verified`, status `normative`): "If required retained state is unavailable, the client MUST report the missing retained anchor and MUST NOT mutate canonical group state."
  - `protocol-core/convergence.md#convergence-policy@L67-L67/24` (protocol-core/convergence.md L67-L67, disposition `verified`, status `normative`): "\| `max_rewind_commits`                \| `5`     \|"
  - `protocol-core/retained-history.md#late-commits@L53-L54/2` (protocol-core/retained-history.md L53-L54, disposition `verified`, status `normative`): "- If the source epoch is older than the retained anchor, the commit MUST receive a stale disposition, reported as `BeyondAnchor`."
  - `protocol-core/retained-history.md#late-commits@L55-L56/3` (protocol-core/retained-history.md L55-L56, disposition `verified`, status `normative`): "- If the source epoch is inside the rollback horizon but the required retained state is missing, convergence MUST report `MissingRetainedAnchor`, leave canonical group state unchanged, and move the local group to `Unrecoverable`."

### P-RET-APPWIN-01 — Delivery uses selected canonical tip and witness counting uses candidate tip

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/retained_history.qnt`; property module: `properties/retained_properties.qnt`; predicate: `P_RET_APPWIN_01`.
- Formal statement: A delivered message is not from a future epoch and lies within app_payload_past_epoch_limit of the canonical tip used for the decision; a message outside the window expires; a witness counts exactly at branch epochs within the limit of the candidate branch tip.
- Expected falsification / finding: A message outside the retained app-payload window is delivered or counted as a witness.
- Bounds/abstraction: `{"constants":{"AppPayloadPastEpochLimit":5},"soundness_note":"Boundary witness where pre-apply and selected tips differ on the verdict."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#convergence-policy@L52-L53/3` (protocol-core/convergence.md L52-L53, disposition `verified`, status `normative`): "- `app_payload_past_epoch_limit`: how many past MLS epochs MAY still produce delivered app payloads or app-payload witnesses (the exact window formula is in [retained-history.md](./retained-history.md), "App-payload retention")."
  - `protocol-core/convergence.md#convergence-policy@L68-L68/25` (protocol-core/convergence.md L68-L68, disposition `verified`, status `normative`): "\| `app_payload_past_epoch_limit`      \| `5`     \|"
  - `protocol-core/retained-history.md#app-payload-retention@L79-L79/1` (protocol-core/retained-history.md L79-L79, disposition `verified`, status `normative`): "An MLS application message outside the retained app-payload window MUST expire (a stale disposition)."

### P-RET-RECLASS-01 — Deferred commits and retained losing candidates age out on the live canonical tip

- Status: `active`; claimed evidence class: `proved-over-unlinked-model`; checker: `lean`; scope: `proof`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/retained_history.qnt`; property module: `properties/retained_properties.qnt`; predicate: `P_RET_RECLASS_01`.
- Formal statement: No deferred commit (other than MissingRetainedAnchor) has canonical_tip - source_epoch > max_rewind_commits and no retained candidate has canonical_tip - fork_epoch > max_rewind_commits; both become stale when the live tip moves (convergence.md L212-226, L275-279).
- Expected falsification / finding: A deferred commit or a losing candidate stays live after the canonical tip moved it outside the rollback horizon.
- Bounds/abstraction: `{"constants":{"MaxRewind":5,"canonical_tip":6},"soundness_note":"Bounded tip advance crossing horizon boundary."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#candidate-branches@L226-L226/3` (protocol-core/convergence.md L226-L226, disposition `verified`, status `normative`): "When that condition becomes true, the client reclassifies the Commit as stale and MAY release its retained bytes."

### P-WIT-QUORUM-01 — Witness quorum and score follow the declared policy

- Status: `active`; claimed evidence class: `bounded-antecedent-unreached`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/app_witness.qnt`; property module: `properties/app_witness_properties.qnt`; predicate: `P_WIT_QUORUM_01`.
- Formal statement: For every scored candidate: raw depth is tip_epoch - fork_epoch; quorum holds exactly when some countable branch epoch has two distinct sender accounts with valid witnesses; the score is the sum over countable epochs of min(distinct accounts, 2); effective depth is raw depth plus one exactly when quorum holds.
- Expected falsification / finding: Quorum, score or effective depth differs from the declared policy.
- Bounds/abstraction: `{"constants":{"MaxWitnessOverrideDepth":1,"WitnessQuorumSendersPerEpoch":2},"soundness_note":"Bounded witness epochs and branches."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#app-payload-witnesses@L315-L317/2` (protocol-core/convergence.md L315-L317, disposition `verified`, status `normative`): "Each epoch is evaluated independently; the qualifying sender set MAY differ from epoch to epoch, and no single cohort is required to span all quorum-counted epochs."
  - `protocol-core/convergence.md#convergence-policy@L60-L60/6` (protocol-core/convergence.md L60-L60, disposition `verified`, status `normative`): "- `witness_quorum_epochs`: the number of branch epochs that MUST meet sender quorum."
  - `protocol-core/convergence.md#convergence-policy@L71-L71/28` (protocol-core/convergence.md L71-L71, disposition `verified`, status `normative`): "\| `witness_quorum_senders_per_epoch`  \| `2`     \|"
  - `protocol-core/convergence.md#convergence-policy@L72-L72/29` (protocol-core/convergence.md L72-L72, disposition `verified`, status `normative`): "\| `witness_quorum_epochs`             \| `1`     \|"
  - `protocol-core/convergence.md#convergence-policy@L73-L73/30` (protocol-core/convergence.md L73-L73, disposition `verified`, status `normative`): "\| `max_witness_override_depth`        \| `1`     \|"

### P-WIT-WINDOW-01 — Witnesses before fork or outside candidate-tip window do not count

- Status: `active`; claimed evidence class: `bounded-antecedent-unreached`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/app_witness.qnt`; property module: `properties/app_witness_properties.qnt`; predicate: `P_WIT_WINDOW_01`.
- Formal statement: Only valid witnesses at epochs after fork_epoch, at most tip_epoch and within app_payload_past_epoch_limit of the candidate tip contribute to score or quorum.
- Expected falsification / finding: A witness at fork_epoch, after the tip or outside the window is counted.
- Bounds/abstraction: `{"constants":{"AppPayloadPastEpochLimit":5},"soundness_note":"Bounded epoch boundaries including fork_epoch and expired epochs."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/convergence.md#app-payload-witnesses@L288-L290/1` (protocol-core/convergence.md L288-L290, disposition `verified`, status `normative`): "A witness MUST also be inside the retained app-payload window, evaluated with the candidate's `tip_epoch` as the reference tip (the window formula is in [retained-history.md](./retained-history.md), "App-payload retention")."

## Models

- `protocol/app_witness.qnt` — properties: P-CONV-WITNESS-01, P-WIT-QUORUM-01, P-WIT-WINDOW-01; evidence classes: bounded-antecedent-unreached; model review: UNREVIEWED
- `protocol/convergence.qnt` — properties: P-CONV-AGREE-01, P-CONV-ORDER-01, P-CONV-PARENT-01, P-CONV-PART-01, P-CONV-SOURCE-EPOCH-01; evidence classes: model-checked-bounded, proved-over-unlinked-model; model review: UNREVIEWED
- `protocol/convergence_policy.qnt` — properties: P-CONV-ABANDON-01, P-CONV-ADMIT-01, P-CONV-APPLY-01, P-CONV-CANDIDATE-01, P-CONV-COMPARE-01, P-CONV-ELIGIBLE-01, P-CONV-LIVENESS-01, P-CONV-NO-TUNING-01, P-CONV-NOTIFY-01, P-CONV-POLICY-01, P-CONV-PREPARE-01, P-CONV-RESOLVE-01, P-CONV-SETTLE-01, P-CONV-SETTLED-VIEW-01; evidence classes: decision-table-check; model review: UNREVIEWED
- `protocol/inbound.qnt` — properties: P-INB-AUTH-01, P-INB-INVALIDATION-01, P-INB-STALE-01; evidence classes: model-checked-bounded; model review: UNREVIEWED
- `protocol/lifecycle.qnt` — properties: P-LIFE-RECOVER-01; evidence classes: model-checked-bounded; model review: UNREVIEWED
- `protocol/retained_history.qnt` — properties: P-RET-ANCHOR-01, P-RET-APPWIN-01, P-RET-RECLASS-01; evidence classes: proved-over-unlinked-model; model review: UNREVIEWED

## Claims and security claims

- Claim `C-CONV-FINDINGS` (status `active`, relationship `all_hold`): Architectural safety properties under evaluation: accepted admin removal cannot be reversed by self-update elongation, bounded pass partitions preserve eventual result, and payload decode modes have one verdict. Falsification of any member is an architectural finding or model-level ambiguity observation, not assurance.
- Claim `C-CONV-ORDERING` (status `active`, relationship `all_hold`): Conforming clients sharing pass base and frozen inputs select the same branch under the declared order; missing-parent commits defer; clocks and dispositions follow specification semantics.
- Claim `C-CONV-WITNESS` (status `active`, relationship `all_hold`): Witness quorum, distinct-account counting, branch-epoch window and depth override follow the declared policy; witnesses are post-fork by definition.
- Claim `C-INBOUND-TERMINAL` (status `active`, relationship `all_hold`): Inbound missing-parent deferral, post-authentication terminal failures and stale classification follow retained-anchor and candidate-parent semantics per message.
- Claim `C-LIFECYCLE` (status `active`, relationship `all_hold`): Lifecycle transitions expose Recovering on admitted fork/disband/ReInit candidates, preserve terminal Disbanded/Reinitialized states and suppress duplicate presentation rows.
- Claim `C-RETAINED` (status `draft`, relationship `all_hold`): Retained-history anchor, application payload window, witness window, message dispositions and deferred stale reclassification use authenticated source epochs and declared reference tips.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
