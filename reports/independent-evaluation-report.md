# Independent Evaluation of the Marmot Protocol and Implementations — HISTORICAL RECORD

> **Provenance and status limitations (superseded as assurance input).** This
> evaluation record is dated 2026-12-30 and names no individual evaluator; it sits
> in the same initial commit as the v2 artifacts it evaluates and is the source of
> the repository's ambiguities and regression ledger. The MDK probe evidence under
> `reports/evaluation-evidence/` records no implementation commit in the captured
> files and cannot be reproduced from this repository alone (see
> `reports/evaluation-evidence/README.md`). Findings below are retained as
> historical inputs to the regression ledger, not as an independent third-party
> attestation or current assurance. Remediation status is tracked in
> `audit-remediation.md`; the legacy v1 claims register is deprecated and the
> active pipeline reports current evidence via `scripts/verify_all.py`.

# Original evaluation report

Evaluation date: 2026-12-30
Scope: Marmot specification, MDK, whitenoise Android/agents, and remaining White Noise clients at the repository states recorded below.

## 1. Executive summary

This evaluation identifies **architectural errors in the Marmot specification** and **deviance from the specification in implementations**. The most serious findings are:

1. **Protocol (High): unbounded attacker-controlled branch depth lets any member, including a removed member, reverse an accepted admin removal with ordinary self-update commits.** Branch selection ranks by commit depth with no upper bound on `tip_epoch` or depth, while eligibility checks only the fork point. A removed member can fork from retained state inside the rollback horizon, extend a self-update branch longer than canonical history, and win selection; the accepted removal becomes stale. (`protocol-core/convergence.md:255, 262-279, 332-339`; `protocol-core/group-messaging.md:47-49`; `protocol-core/retained-history.md:17-22`)
2. **Protocol (High): the convergence safety guarantee, pass-partition invariance, and restart equivalence are not supported by the stated preconditions.** `pass_base_epoch` is each client's local canonical tip at pass start, and the canonical suffix is one of the scored branches, yet the safety claim conditions only on the retained anchor, policy, frozen batch, and retained dependencies. Local scheduling/pass partitioning can change eligibility and the selected branch. (`protocol-core/convergence.md:16-19, 139-142, 262-279`; `protocol-core/durability.md:60-65`; `foundation/conformance.md:67`)
3. **MDK (Critical/High, runtime-reproduced): a valid Commit whose parent is not yet present is terminalized as `InvalidAgainstCandidateState` / `MessageState::EpochInvalidated` instead of deferred.** This loses the child permanently, changes the final canonical branch/epoch/membership based on arrival order for the same input set, and also loses a valid child through the production `ingest` path even after its parent branch becomes canonical. (`protocol-core/convergence.md:195-199, 207-219, 389-403`; `foundation/errors.md:57-68`)
4. **MDK (Medium-High, code-verified): multiple convergence/lifecycle deviances**: `fork_epoch` over-count on shared canonical prefixes; losing-eligible-branch application messages deferred instead of invalidated; `BeyondAnchor`/`BeyondAppRetention` reported as invalidated instead of stale; the conformance oracle's deferred-expiry predicate uses `fork_epoch` instead of `source_epoch`; standalone inline `lifecycle=disbanded` proposals are accepted; inline-only lifecycle proposal enforcement over-rejects valid commits; `Recovering` is never observable; and draft ReInit offer selection predicates are ignored in abandonment-deadline calculation.
5. **Clients**: Android has low-severity agents-in-chats deviances (commentary tag handling, rights-holder key validation, fabricated setting options). iOS/macOS use correct single-value tag parsing and delegate protocol processing to MDK FFI. The remaining client repositories contain no independent MLS/protocol implementation in the audited source.

Evidence classes used in this report:

- **runtime-reproduced**: behavior observed by executing a probe against the pinned implementation.
- **code-verified**: the cited code path and cited spec text were independently inspected; runtime reproduction was not performed.
- **spec-analysis**: reasoned finding from normative text; no implementation execution.
- **unverified / draft**: noted limits or draft-status boundaries.

Non-claims are stated in section 10. Findings labeled code-verified are not presented as runtime-proven.

## 2. Baselines and artifacts

| Repository | Commit |
| --- | --- |
| `marmot` (spec) | `2f213a42850c` |
| `mdk` | `a6431708cad3` |
| `whitenoise-android` | `3aec51d5395a` |
| `marmot-agents` | `9db43ad5c11a` |
| `whitenoise-ios` | `cb2ae8cf3b51` |
| `whitenoise-mac` | `28ed76c480b3` |
| `whitenoise-linux` | `4448ec793a31` |
| `whitenoise-web` | `34c1283a08aa` |
| `whitenoise` (repository map) | `07aa5a0a7d28` |

MDK uses OpenMLS `0.10.0-rc.1` at revision `d8f4c85cd43e8ee62723e4ba1d28ec618dd90562` (checkout inspected at `~/.cargo/git/checkouts/openmls-5f1d9effd259731d/d8f4c85/openmls/src`).

Supporting evidence:
- `reports/evaluation-evidence/eval_probe_missing_parent.rs` — temporary integration probe copied from MDK before cleanup.
- `reports/evaluation-evidence/eval_probe_missing_parent_output.txt` — captured output of the ordered run.

The temporary MDK test file was removed after evidence capture; MDK working tree contains no probe file.

## 3. Protocol architectural findings

### P-01 — High — Unbounded branch depth plus free self-update commits reverses accepted admin state

**Evidence (spec-analysis, high confidence).**

- Branch scoring compares higher `effective_commit_depth` first (`protocol-core/convergence.md:332-339`). `raw_commit_depth` is "the number of valid commits from `fork_epoch` to `tip_epoch`" (`convergence.md:255`). Nothing bounds `tip_epoch` or the number of commits after the fork.
- Eligibility checks only the fork point: `pass_base_epoch - fork_epoch <= max_rewind_commits` with `max_rewind_commits = 5` (`convergence.md:63-73, 262-271`). No maximum tip or depth is checked.
- Non-admin members may commit a self-update that changes only their own LeafNode (`protocol-core/group-messaging.md:47-49`), and commit authorization is parent-relative (`convergence.md:190-199`): the removed member is still authorized in the retained pre-removal parent state.
- Clients must retain states for each epoch inside `max_rewind_commits` from the current tip (`protocol-core/retained-history.md:17-22`), and a losing branch remains eligible while its `fork_epoch` is inside the horizon measured from the live canonical tip (`convergence.md:275-279`).

**Scenario.** Group canonical tip is epoch `t-1`. Admin commits removal `R` of member M (`t-1 -> t`), applied linearly. M retained state `S(t-1)` (normal history inside the horizon). M creates a self-update commit `B1` from `S(t-1)` (branch epoch `t`) and another `B2` from `B1` (branch epoch `t+1`), etc. Both are valid MLS commits authorized from their candidate parent.

- If a pass opens at `pass_base_epoch = t`, `fork_epoch = t-1`, so `t - (t-1) = 1 <= 5`; branch B is eligible.
- The canonical branch from the same fork has `R` with depth 1. Branch B with two commits has raw depth 2 and wins on criterion 1 (higher effective depth) before priority or witness checks.
- A client that already applied `R` can still reconverge to B because B's fork remains inside the horizon and has greater depth than the canonical suffix.
- The attacker can extend the branch by further ordinary self-update commits. The accepted removal `R` is deferred (or becomes stale once the live canonical tip moves `fork_epoch` outside the horizon), and the removed member's leaf and any state it reverted from the fork state are restored. No witness quorum, admin authority, or collusion is required.

**Impact.** Revocation and admin finality are not binding. Any member can retroactively rewrite up to `max_rewind_commits` epochs of group state at zero cost and deterministically supersede a finite canonical advancement. The bounded witness boost in `convergence.md:77-80` does not constrain this because the attack uses unbounded raw depth. The acknowledgment at `convergence.md:153-155` covers endless competition for administrative progress but not deterministic reversal of accepted state by a finite self-update chain.

**Recommended direction.** Bound candidate depth/tip relative to the fixed pass base or admitted fork horizon, or discount un-witnessed attacker-controlled elongation; make post-admission branch extension unable to reverse accepted removals; note implications for C-CONV-01/02/03/05.

### P-02 — High — Convergence safety and pass-partition/restart equivalence are not entailed by the stated preconditions

**Evidence (spec-analysis, high confidence).**

- Safety claim: "clients that start from the same retained anchor, use the same convergence policy, and resolve the same frozen authenticated input batch with the same retained dependencies MUST select the same canonical branch and assign the same convergence dispositions. Transport arrival order, local scheduling, and device speed do not weaken this requirement." (`protocol-core/convergence.md:16-19`)
- `pass_base_epoch` is "the epoch of the canonical group state when that pass starts" (`convergence.md:262-263`). The canonical suffix from the fork is one of the scored candidate branches (`convergence.md:165-168, 332-339`). Eligibility is computed relative to that local base (`convergence.md:265-271`).
- Pass partitioning/restart invariance is stated unconditionally after input closure: "dividing that same retained input across different bounded passes MUST NOT change the eventual canonical result" (`convergence.md:139-142`); restart "includes restart that changes local timer deadlines, pass partitioning, work ordering, or device speed" and MUST NOT change the eventual result (`protocol-core/durability.md:60-65`; `foundation/conformance.md:67`).

**Why the claim is undercut.**

1. The safety precondition names the retained anchor and frozen batch but not the clients' current canonical tip/state. Yet `pass_base_epoch` (and therefore eligibility and the canonical suffix branch) is a function of each client's local canonical tip at pass start. Two clients with the same anchor, policy, and frozen input containing a long divergent branch can differ: one whose local tip has advanced past the rollback horizon treats the divergent branch as ineligible; one whose tip is earlier inside the horizon makes it eligible and may select it if its depth exceeds the canonical suffix visible in the batch. If the intent is that "same retained dependencies" includes identical canonical state, the guarantee's stated precondition is materially weaker than the actual requirement and omits the outcome-determining variable.
2. A closed input set can produce different terminal results under different pass partitions. Example: linear commits `L` advance `2 -> 8` and branch `B` of 7 commits forks at state 2 (tip 9), with `max_rewind_commits = 5`. One pass opened at base 2 has fork 2 eligible and branch depth 7 vs canonical suffix depth 6, so B wins (epoch 9). If pass 1 admits only L, canonical tip becomes 8; pass 2 admits B, and `8 - 2 = 6 > 5`, so B is ineligible/stale and the result is canonical epoch 8. That is exactly a difference caused by pass partitioning/arrival scheduling, which `convergence.md:139-142` and `durability.md:60-65` say must not change the eventual result. The liveness assumption at `convergence.md:21-24` ("every compared client has acquired the same set while it remains inside the applicable retention and rollback horizons") can be read to exclude the partitioned case, but then the guarantee does not cover the normal late-arrival/partition case and the unconditional partitioning language overstates it.

**Impact.** Two conforming clients can assign different dispositions (eligible/winning vs stale) and terminate on different canonical epochs from the same closed input. Interop and the value of the stated safety guarantee are affected.

**Recommended direction.** Pin the eligibility base to something not a function of local scheduling (or explicitly require identical canonical tip/state in the safety precondition), and clarify the LIFO/horizon interaction with late-arriving branches after partition. Re-check C-CONV-02/03 assumptions.

### P-03 — Medium-High — Witness quorum is manufacturable post-fork by the branch author and colluding accounts

**Evidence (spec-analysis, high confidence in mechanism).**

- A witness is an MLS application message that decrypts against a candidate branch state at a branch epoch, passes complete payload checks, and is counted by distinct authenticated account identity per epoch (`protocol-core/convergence.md:283-297`).
- `witness_quorum_met` requires 2 distinct senders in at least 1 branch epoch (`convergence.md:63-73, 302-317`). It grants `effective_commit_depth = raw_commit_depth + 1` (`convergence.md:319-325`) and is the second comparison criterion ("quorum beats no quorum") after depth (`convergence.md:334-339`).
- There is no rule that witnesses must predate the fork commit, be produced before the branch author saw a rival branch, or be independent of the branch committer. Identity spoofing of a third party is prevented by account-identity proofs, but distinct accounts controlled by the attacker (or an accomplice member, or an account the attacker added as admin) are sufficient.

**Scenario.** Malicious member M forks from state at epoch `t` with commit F. M and a colluding member/account C both process F, obtain branch epoch `t+1` secrets, and each send an ordinary app message under branch `t+1`. Those two messages are valid witnesses at a branch epoch of F. The branch gets +1 effective depth and quorum status. A one-commit fork by a two-account minority can therefore beat a one-commit honest canonical advancement on depth (2 vs 1), or a two-commit honest advancement on criterion 2 if all prior criteria tie. The +1 boost is bounded, so this cannot beat an arbitrarily longer branch by witnesses alone, but the tie-break and +1 override are under attacker control for any branch the attacker authors.

**Impact.** The mechanism presented as evidence of broad member use proves only that two attacker-controlled accounts are members of the attacker's branch; post-fork witness manufacture can substitute for genuine usage in branch selection. Severity medium: bounded boost and requires two accounts, but affects selection and governance outcomes.

**Recommended direction.** Require witness messages to predate fork observation or be signed/committed before branch creation, or exclude witnesses authored by accounts on the branch being scored from the quorum/boost, or treat witness quorum as tie-break only without depth override. Re-evaluate formal witness assumptions.

### P-04 — Medium — `fork_epoch` and `raw_commit_depth` undefined for batched prefixes and nested forks

**Evidence (spec-analysis, high confidence; known open issue).**

- `fork_epoch` is "the epoch where the branch diverged from retained canonical state" (`protocol-core/convergence.md:236`); `raw_commit_depth` is "the number of valid commits from `fork_epoch` to `tip_epoch`" (`convergence.md:255`); branch epochs are strictly greater than `fork_epoch` (`convergence.md:258`).
- The spec does not define `fork_epoch` when a batch contains a shared canonical prefix plus a branch (batched prefixes), or when a branch is nested off another candidate state rather than canonical state. The formal claim register already records C-CONV-05 as uncovered and explicitly notes the disputed `fork_epoch` scoring on batched prefixes/nested forks and `u64::MAX` saturation ties (`marmot-verification/claims/claims/convergence.yaml`, C-CONV-05; `marmot-verification/assurance-case.md`; `mdk#5127`).
- Two readings produce different eligibility and winners. Example: canonical state `S6`; candidate B forks at `S2` with commits `3B..6B` (tip 6); candidate D is one commit from `6B` (tip 7). Reading 1 (common ancestor with canonical for both): `fork_epoch(B)=fork_epoch(D)=2`, eligibility `6-2=4<=5`, depth(D)=5; canonical suffix depth from 2 to 6 is 4, so D wins. Reading 2 (D's parent is candidate state 6B): `fork_epoch(D)=6`, depth 1, eligibility 0; canonical wins. Witness sets also differ (epochs 3..7 vs 7 only), and eligibility can flip at the horizon boundary.

**Impact.** Conformant clients can select different winners or assign different stale/eligible statuses for the same valid input. This is the same ambiguity implicated in MDK finding M-02.

**Recommended direction.** Define `fork_epoch` strictly as the earliest epoch whose canonical state is shared with the fixed pass base/selected canonical chain, define depth over that range, and reject or normalize candidates whose parent is another candidate branch. Resolve `mdk#5127` before relying on C-CONV-01/05.

### P-05 — Medium — Marmot app payload has no pinned canonical JSON byte form for state-selecting decoding

**Evidence (spec-analysis, medium-high confidence).**

- `foundation/application-messages.md:50-66` requires an unsigned Nostr-shaped payload serialized as one UTF-8 JSON object with exact members `id`, `pubkey`, `created_at`, `kind`, `tags`, `content`, and requires decoders to reject `sig`, unknown top-level members, duplicate keys, and an `id` not matching the canonical Nostr event id. It does not pin top-level key order, whitespace, escaping choices beyond inner serialization, or numeric spelling for the payload object itself, and says canonical JSON for a future message kind belongs in the message-kind document (`application-messages.md:65-66`).
- `foundation/canonical-encoding.md:80-86` says a decoder of signed, hashed, replay-stored, equality-compared, or state-selecting Marmot bytes MUST reject input whose bytes differ from the canonical re-encoding of the decoded value. The only pinned Nostr canonical serialization is the signing array `[0, pubkey, created_at, kind, tags, content]` (NIP-01; `canonical-encoding.md:175-186`), not the payload object serialization.
- App-payload witnesses are state-selecting: a witness must pass complete payload checks including "canonical structural decoding" (`protocol-core/convergence.md:283-286`), and witnesses decide branch selection on ties.

**Scenario.** A member sends a payload whose members decode to a valid event with a correct NIP-01 `id`, but whose JSON object bytes have reordered top-level keys, whitespace, escaped characters, or non-canonical numeric spelling. Client A parses semantically and counts the message as a valid witness; Client B applies `canonical-encoding.md:84-86` to the payload bytes and rejects it as non-canonical. The two compute different witness scores/quorum for the same branch and can select different branches or deliver different payloads.

**Impact.** Interop/consensus split via a deliberately crafted payload; misspelled or ambiguous witness accounting. Practical impact depends on how strictly clients decode payload JSON.

**Recommended direction.** Pin a canonical byte encoding for Marmot app payloads (or state explicitly that the payload is parsed semantically and canonical-encoding.md's byte rule does not apply to it, with exact duplicate/whitespace rules), and add test vectors for non-canonical-but-semantically-valid inputs.

### P-06 — Medium (draft boundary) — Draft ReInit commit-validity condition depends on creator-private staged offers

**Evidence (spec-analysis, medium-high confidence; `protocol-core/reinit.md` is `Status: draft`).**

- `protocol-core/reinit.md:46-51` says `0x8009` MAY be omitted from `ReInit.extensions` only when `0x8011` is required in `ReInit.extensions` "and every staged leaf carries a valid `LeafNode[0x8011]`".
- `reinit.md:59-71` places per-leaf unpublished KeyPackage prerequisites on `primary_creator` before committing, including that every surviving non-creator leaf has a staged offer satisfying `ReInit.extensions`.
- `features/group-reinit.md:80-100, 152-157` describes members retaining multiple offers, creator selection being the latest canonical valid offer, and creator verifying before commit that selected offers satisfy `ReInit.extensions`.
- The `ReInit` Commit carries only `new_group_id`, `new_version`, `new_ciphersuite`, `new_extensions` etc. (`reinit.md:87-101`); the staged offers are in-group `kind 463` app messages, and the creator's choice of which offers are staged is not carried in the Commit or authenticated group state. A receiver with a different view of retained `kind 463` messages (or different local offer set) cannot deterministically verify "every staged leaf carries a valid `LeafNode[0x8011]`".

**Scenario.** `G_old` requires only `0x8009`. An admin commits a ReInit whose extensions require `0x8011` and omit `0x8009`. Member B, knowing its own offer lacks `0x8011` or that it issued none, treats the omission condition as false and rejects the commit; member C, which can verify only that `0x8011` is required and its own offer is valid, accepts it. One client treats the ReInit Commit as a valid candidate edge, another does not; one may terminalize `G_old` as `Reinitialized` while the other keeps it active, and a later `G_new` Welcome splits further.

**Impact.** Potential split in ReInit candidate validity/terminalization. Draft boundary reduces urgency; the omission predicate belongs on the creator side or in observable group state.

**Recommended direction.** Restate the receiver-checkable condition over observable data (e.g., required `0x8011` plus every surviving member's advertised support/leaf), and keep "every staged leaf" as a creator-side sender rule. Add a conformance case with asymmetric retained offers.

### P-07 — Medium — Spec tension: mandatory invalidation of losing-branch app messages vs order-independent witness retention

**Evidence (spec-analysis, high confidence in textual tension).**

- `protocol-core/convergence.md:400-401` says MLS application messages that decrypt only on losing branches are invalidated and their payloads withdrawn; `protocol-core/inbound-processing.md:152` and `foundation/errors.md:43` repeat this without an eligibility carve-out.
- In contrast, `convergence.md:393-397` defers commits and proposals retained only on a non-selected eligible branch while that branch can still participate in a later pass. No equivalent "deferred while eligible" provision exists for application messages in the disposition list.
- Yet witness scoring uses application messages at branch epochs, counting them toward depth boost/quorum (`convergence.md:281-328`), and safety says transport arrival order/local scheduling do not weaken selection (`convergence.md:16-19`). A message that decrypts only on an eligible losing branch can be important witness weight if that branch later competes; invalidating it and dropping it from the candidate graph makes branch selection depend on when the message arrived relative to a pass, while retaining it as a current witness contradicts the text that says such a message is invalidated when its branch loses.

**Implementation consequence.** MDK explicitly chooses the order-independence side and defers these messages with `NonSelectedEligibleBranch` (finding M-03), citing `#965`; the reference oracle mirrors that choice. That is evidence the spec text and intended implementation diverge, and differential conformance tests cannot detect it because both sides share the behavior.

**Recommended direction.** Decide whether app messages on eligible losing branches are deferred (like commits/proposals) and only invalidated when the branch becomes permanently ineligible, or whether invalidation is immediate with witnesses frozen at selection time. Align all three spec documents and the oracle.

## 4. MDK implementation deviance

### M-01 — Critical/High (runtime-reproduced) — Missing-parent child Commit is terminalized instead of deferred; arrival order changes canonical branch and membership

**Specification.** `protocol-core/convergence.md:195-199` says failure against a retained state whose MLS authentication does not match is not an authorization failure and cannot reject the Commit; `convergence.md:207-219` says if no retained state passes parent-dependent MLS authentication, the Commit remains deferred while its authenticated source epoch is inside or ahead of the rollback horizon, with expiry based on `commit_source_epoch`; `protocol-core/retained-history.md:58-63` says a commit whose parent has not arrived is deferred, not unrecoverable; `foundation/errors.md:57-68` repeats the deferred rule and forbids inferring authorization failure from parent absence; `convergence.md:16-19, 389-403` require order-independent selection and define dispositions (commits only on non-selected eligible branches are deferred, not terminal).

**Code path (code-verified).**

1. `mdk/crates/cgka-engine/src/openmls_projection.rs:4196-4229` classifies parent-dependent Commit authentication errors (`InvalidMembershipTag`, `InvalidSignature`, `UnknownMember`, `UnableToDecrypt`, etc.) as no rejection category and returns `Replay`.
2. `openmls_projection.rs:2725-2771` (`probe_candidate_path`) maps `Replay` to `Materialized(None)` unless feedback reports `missing_proposal`.
3. `openmls_projection/resumable.rs:217-248` records those commits in `replay_rejected_commit_ids` because materialization produced none.
4. `resumable.rs:267-288` (`finish`) turns non-materialized replay-rejected commits into `DroppedMessage { reason: InvalidAgainstCandidateState, rejection_category: None }` unless `waiting_for_proposal` or an earlier missing proposal applies.
5. `openmls_projection.rs:3595-3610` maps `InvalidAgainstCandidateState` to terminal `MessageState::EpochInvalidated`; `persist_openmls_canonicalization_dispositions` at `openmls_projection.rs:3117-3150` persists it.
6. `OPENMLS_GRAPH_INPUT_STATES` excludes `EpochInvalidated`, so a later-arriving parent cannot revive the child commit.

**Runtime probe.** The probe `reports/evaluation-evidence/eval_probe_missing_parent.rs` (run against MDK `a6431708`) builds Alice, Bob, and Carol in an epoch-1 group; A0 is Alice's source-1 invite commit, B0 is Bob's competing source-1 invite, and B1 is Bob's source-2 child of B0 inviting Frank. Full captured output is in `reports/evaluation-evidence/eval_probe_missing_parent_output.txt`. The probe tests only print observations; "3 passed" means no panic, not assertions of expected behavior. Observed results:

**Test 1 — `missing_parent_child_commit_is_terminalized_instead_of_deferred`** (Carol receives A0 and B1, no B0):
- First pass: `status=Settled`, `epoch=EpochId(2)`, accepted only A0; `deferred=[]`; dropped contains B1 with `reason=InvalidAgainstCandidateState, rejection_category=None`; `b1 state=EpochInvalidated`.
- After B0 arrives via production `ingest` (`Buffered { epoch: EpochId(1) }`) and second pass: accepted only A0; B0 deferred `NonSelectedEligibleBranch`; B1 remains `EpochInvalidated`; final epoch 2. The valid child B1 is lost permanently.
- The same test's final member list is 4 members (Alice, Bob, Carol, David from A0); Frank (B1's invitee) is never added.

**Test 2 — `arrival_order_changes_final_branch_for_same_input_set`** (same set `{A0, B0, B1}`):
- Observer EARLY (A0+B0 first, then B1): first pass accepted A0 (epoch 2), second pass accepted A0+B0+B1 and ended at `EpochId(3)`; states `a0=ConvergenceDeferred b0=Processed b1=Processed`; 6 members.
- Observer LATE (A0+B1 first, then B0): first pass dropped B1 `InvalidAgainstCandidateState` and ended epoch 2; second pass accepted only A0, deferred B0 `NonSelectedEligibleBranch`, `b1=EpochInvalidated`, final `EpochId(2)`, 5 members.
- Same final input set produced different canonical epoch, branch, and membership solely from arrival order, violating `convergence.md:16-19` and the deferred/disposition rules.

**Test 3 — `child_after_canonical_parent_applied_is_terminalized`** (production `ingest` seam):
- Carol applies A0 linearly to epoch 2.
- `ingest(B1)` returns `Buffered { epoch: EpochId(2) }` and stores B1 as `Created`.
- Next converge pass drops B1 `InvalidAgainstCandidateState`, sets `b1=EpochInvalidated`, epoch stays 2.
- `ingest(B0)` then buffers B0 at epoch 1. Third pass accepts B0, defers A0 `NonSelectedEligibleBranch`, B1 remains `EpochInvalidated`, final epoch 2. Branch B (B0+B1 from epoch 1) should have reached epoch 3, but the valid child was already terminalized.

**Impact.** Valid history is permanently lost; two clients with the same input set can terminate on different canonical branches/memberships; a valid branch cannot apply its own child after its parent becomes canonical. This is both a direct violation of the deferred-input/partition rules and a convergence-safety failure.

**Reproduction.** With MDK at `a6431708` and Rust toolchain available:

```bash
# copy reports/evaluation-evidence/eval_probe_missing_parent.rs to
# mdk/crates/cgka-engine/tests/eval_probe_missing_parent.rs
cd /Volumes/SSD/git/marmot/mdk
cargo test -p cgka-engine --test eval_probe_missing_parent -- --nocapture --test-threads=1
```

The repository's temporary test file was deleted after capture; the probe depends on MDK's `tests/support/mod.rs` helpers at that revision.

### M-02 — Medium-High (code-verified) — `fork_epoch` over-counts shared canonical prefixes

**Code.** `mdk/crates/cgka-engine/src/openmls_projection.rs:1206-1232` sets `fork_epoch` to the minimum `source_epoch` across all `CommitStaged` observations in the materialized path: `fork_epoch = Some(fork_epoch.map_or(*source_epoch, |epoch| epoch.min(*source_epoch)))`. In historical mode (`historical_replay_start_epoch` at `openmls_projection.rs:2136-2147`; seeding at `openmls_projection.rs:1847, 1998-2026`), paths include `Processed` canonical prefix commits starting at `replay_start_epoch`. A branch `[P8(canonical prefix), R9(rival)]` therefore gets `fork_epoch = 8` (source epoch of the canonical prefix commit) rather than the true divergence epoch 9.

**Spec.** `convergence.md:236` defines `fork_epoch` as the epoch where the branch diverged from retained canonical state; `convergence.md:255` defines raw depth from that fork; `convergence.md:287-288` says an app message at `fork_epoch` or earlier is not a witness. Over-counting `fork_epoch` downward inflates `raw_commit_depth` (used in eligibility and score depth, `convergence.md:122-127, 332-339`) and lets pre-fork shared-history application messages at the wrongly computed epoch satisfy `epoch > branch.fork_epoch` witness counting (`canonicalization.rs:502-515`).

**Status.** Code path explicit; not runtime-reproduced in this evaluation. Related to P-04 / `mdk#5127` / C-CONV-05 (uncovered in the formal register); no regression test was found in the existing MDK tests. Confidence medium-high.

### M-03 — Medium-High (code-verified) — App messages on eligible losing branches are deferred instead of invalidated

**Code.** `mdk/crates/cgka-engine/src/canonicalization.rs:671-689` defers fresh app messages that decrypt only on an eligible losing branch with `DeferredMessageReason::NonSelectedEligibleBranch`, explicitly reasoning that the branch may later be adopted and witness weight/order-independence must be preserved (citing `#965`). Only when no decryptable branch is eligible does it emit `InvalidatedAppMessageReason::LosingBranch` (`canonicalization.rs:689-698`).

**Spec.** `protocol-core/convergence.md:400-401` says application messages decrypting only on losing branches are invalidated and their payloads withdrawn; `protocol-core/inbound-processing.md:152` and `foundation/errors.md:43` say the same with no eligible-branch exception. The oracle `mdk/crates/cgka-conformance-simulator/src/reference_convergence.rs:514-535` mirrors MDK's deferral, so conformance/differential tests do not expose the drift. See P-07 for the underlying spec tension.

**Status.** Code and oracle verified; not runtime-probed. Confidence medium-high.

### M-04 — Medium-High (code-verified) — `BeyondAnchor` / `BeyondAppRetention` app payloads are emitted as invalidated events instead of stale

**Code.** `mdk/crates/cgka-engine/src/canonicalization.rs:624-640` pushes `InvalidatedAppMessageReason::BeyondAnchor` and `InvalidatedAppMessageReason::BeyondAppRetention` into `invalidated_app_messages`. Persistence and events map them as invalidation at `openmls_projection.rs:3206-3230, 3645-3660` and `distributed_convergence.rs:2700-2720` (`GroupEvent::AppMessageInvalidated { reason: ... }`). Separately, `message_processor/ingest.rs:3334-3345` maps these reasons to `IngestOutcome::Stale`, leaving the internal model self-inconsistent.

**Spec.** `protocol-core/inbound-processing.md:96-110` classifies application messages older than the retained app-payload window as stale (`stale_epoch`), and commits older than retained history as stale with `BeyondAnchor`; `protocol-core/retained-history.md:76-82` says an MLS application message outside the retained window MUST expire (a stale disposition); `protocol-core/convergence.md:402-403` says application messages beyond retained history are stale; `foundation/errors.md:96-99` maps `BeyondAnchor` to stale/`stale_epoch`.

**Status.** Code-verified; confidence medium-high.

### M-05 — Medium-High (code-verified) — Conformance oracle deferred-commit expiry uses `fork_epoch` instead of authenticated `source_epoch`

**Code.** `mdk/crates/cgka-conformance-simulator/src/reference_convergence.rs:351-367` (`rejected_commit`) checks `commit.fork_epoch < input.retained_anchor_epoch` for `DroppedBeyondAnchor` and `current_tip_epoch.saturating_sub(commit.fork_epoch) > max_rewind_commits` for `DroppedBeyondRollbackHorizon`. Production `retire_stale_convergence_deferred_commits` (`openmls_projection.rs:960-1009`) uses authenticated `source_epoch` against the floor (base minus `max_rewind_commits`).

**Spec.** `protocol-core/convergence.md:212-220` says deferred commit expiry uses `commit_source_epoch`: `canonical_tip_epoch - commit_source_epoch > max_rewind_commits`, and `protocol-core/retained-history.md:50-54` says late commits are judged by their source epoch. The oracle's `IndependentReferenceModel` fixture sets `source_epoch = 3`, `fork_epoch = 1` (`mdk/crates/cgka-conformance-simulator/tests/convergence_verification/independent_reference_model.rs:143-155`), but the test never reaches a canonical tip where the two clocks differ in the verdict (per the audit; the source-epoch vs fork-epoch distinction is only observable at specific tips).

**Impact.** The conformance oracle can accept/reject deferred commits on a different condition than the spec and production implementation, masking implementation/oracle drift. Confidence high as oracle-vs-spec divergence.

### M-06 — Medium-High (code-verified) — Standalone inline `lifecycle=disbanded` proposal accepted

**Spec.** `app-components/group-lifecycle-v1.md:57-59`: "The only state transition is `active -> disbanded`. A disband update MUST be inline in the Commit that realizes it; a standalone or by-reference disband proposal is invalid."

**Code.** `mdk/crates/cgka-engine/src/app_components.rs:1063-1070` rejects a lifecycle `AppDataUpdate` only when `proposal.proposal_or_ref_type() == ProposalOrRefType::Reference`. A proposal sent as a standalone MLS Proposal message has `ProposalOrRefType::Proposal` in OpenMLS (`proposal_store.rs:153-165`), so it bypasses this check. The standalone validation path `validate_standalone_app_data_update` (`app_components.rs:3248-3266`) calls `validate_app_component_bytes` (`app_components.rs:3160-3168`), whose `decode_group_lifecycle_v1` accepts the Disbanded state bytes `[1]`. Admission occurs through `authorize_standalone_proposal` in `openmls_projection.rs:4394` / `ingest.rs:1828`. Thus a standalone proposal containing inline `lifecycle=disbanded` is admitted, contrary to the spec's requirement that only an inline update inside the realizing Commit is valid.

**Status.** Code-verified; not runtime-probed. Confidence high.

### M-07 — Medium (code-verified) — Lifecycle proposals forced inline more strictly than spec

**Spec.** `app-components/group-lifecycle-v1.md:43-50` says an active admin may enable disbanding in one Commit that adds the active state and adds `0x800c` to required `app_components`; it does not require those updates to be inline rather than by-reference. `group-lifecycle-v1.md:57-73` requires the disband update itself inline and lists valid disband Commit conditions; it does not require every accompanying proposal (e.g., Remove/admin-policy updates) to be inline.

**Code.** `mdk/crates/cgka-engine/src/app_components.rs:1063-1070` rejects any by-reference lifecycle `AppDataUpdate` (including enablement proposals, which are standalone/proposal proposals rather than commit-inline updates). `app_components.rs:2329-2355` requires every proposal in an enablement commit to be inline, and `app_components.rs:2394-2399` requires every proposal in a disband Commit to be inline ("every disband proposal must be inline"), rejecting a by-reference Remove/admin proposal that the spec permits.

**Impact.** Interop over-rejection: valid enablement/disband commits from another conforming implementation may be rejected. Confidence medium-high from spec text; may be intentional stricter implementation policy, but it deviates from the stated validity rules.

### M-08 — Medium (code-verified/textual) — `Recovering` lifecycle never retained or observable

**Spec.** `protocol-core/group-state.md:81, 101-106, 196-207`, `app-components/group-lifecycle-v1.md:84, 97`, and `protocol-core/convergence.md:99-106, 127-132` require `Stable -> Recovering` when an eligible divergent edge, valid disband candidate, or valid ReInit candidate is admitted, and `Recovering -> Stable/Disbanded/Reinitialized` after selection/application. Observation of lifecycle is part of the canonical/observer projection.

**Code.** The only constructor of `EpochState::Recovering` is `EpochState::detect_fork` (`mdk/crates/traits/src/engine_state.rs:422-430`). Its callers `epoch_manager.rs:583-643` immediately chain `.settle_to_disbanded` or `.settle_to_reinitialized` (and `mark_disbanded`/`restore_disbanded`/`mark_reinitialized`/`restore_reinitialized` all settle in the same call); `recovering_group_ids()` always returns empty (`epoch_manager.rs:565-572`). Lifecycle exposed through `group_authority.rs:100-115` reads `epoch_manager.state`, so `Recovering` is never observable through that projection. The UniFFI conversion comment `marmot-uniffi/src/conversions/group.rs:1996` notes that EpochManager never retains `Merging` or `Recovering`.

**Impact.** Lifecycle state machine observers never see the required `Recovering` state during convergence/fork/disband/ReInit resolution; behavior and presentation/policy gates keyed on `Recovering` cannot trigger as specified. Confidence high textual deviance; runtime impact depends on which observers read lifecycle.

### M-09 — Medium (code-verified, draft spec) — ReInit abandonment deadline ignores per-offer leaf binding and `new_extensions`

**Code.** `mdk/crates/cgka-engine/src/reinit.rs:2835-2858` computes the non-creator `offer_deadline_not_after` as the maximum `not_after` across `PrivateKeyPackageKind::ReInitOffer { old_group_id, target_ciphersuite, .. }` records matching only `old_group_id` and `winner.new_ciphersuite` (for the fallback storage path), then `abandonment_deadline = max_deadline.min(offer_not_after)`. It does not filter by `old_leaf_index`/`old_leaf_signature_key` binding to `ReInitInfo.old_leaf_keys`, nor by `LeafNode[0x8010]` `ReInitLeafProofV1` match, nor by `LeafNode` satisfying `ReInitInfo.new_extensions`.

**Spec (draft).** `protocol-core/reinit.md:248-256` defines the non-creator offer set as offers whose KeyPackage uses `ReInitInfo.new_ciphersuite`, whose `LeafNode[0x8010]` binds the member's own `ReInitInfo.old_leaf_keys` entry `(old_leaf_index, old_leaf_signature_key)`, and whose `LeafNode` satisfies `ReInitInfo.new_extensions`; `reinit.md:267-273` gives a conformance example where an old offer `O0` with a rotated/bound leaf must not extend the deadline. Stored offer fields exist in `mdk/crates/traits/src/storage.rs:1515-1522`, and selection checks exist in `reinit.rs:1369`.

**Impact.** A member retaining an unselectable offer with a later `not_after` can keep `resumption_psk_secret` and unused offers alive past the spec deadline (or miss the filtered max), and a selectable newer offer's later deadline can be shadowed by an unrelated older/later one depending on records. Draft boundary note: `reinit.md` and `features/group-reinit.md` are marked draft. Confidence high on code, spec draft.

### M-10 — Medium (interpretive, code-verified) — Delivery app-payload window checked against pre-apply canonical tip

**Code.** `mdk/crates/cgka-engine/src/canonicalization.rs:631` calls `app_message_expired(input.state.current_tip_epoch, &input.policy, epoch)`; `input.state.current_tip_epoch` is set to `previous_tip.0` at `distributed_convergence.rs:2136-2140`, i.e. the canonical tip before applying the selected branch. Witness counting uses the candidate branch `tip_epoch` (`canonicalization.rs:511`), which is correct per spec.

**Spec.** `protocol-core/retained-history.md:74-79` says the window for delivery decisions uses the canonical tip epoch; `protocol-core/convergence.md:383-387` says the client computes the selected branch's canonical state, dispositions, protocol gates/terminal conditions, and application effects together before exposing them. If "canonical tip" after selecting a branch is the selected branch's resulting canonical tip (which is the canonical state being applied), then an app epoch inside the window relative to the previous tip but outside relative to the selected branch tip (or vice versa) is classified differently from the spec. Example: previous canonical tip 10, selected branch forks at 5 and extends to tip 15, app message at epoch 6, limit 5: MDK computes `10 - 6 = 4 <= 5` and accepts/delivers; the resulting canonical tip 15 gives `15 - 6 = 9 > 5`, which would be stale if reference is the selected state's tip.

**Status.** Interpretive: the phrase could be read as the pre-pass current canonical tip (MDK's reading), but the projection text and window semantics point to the selected resulting tip. Confidence medium. Recommend specifying the reference tip explicitly.

### M-11 — Medium-Low (code-verified) — Deferred-stale reclassification only at pass seeding

**Code.** `retire_stale_convergence_deferred_commits` is called only from `seed_convergence_pass_members` (`distributed_convergence.rs:1241-1267`). `ConvergenceDeferred` is not a pass-opening state in `convergence_input.rs:107-108`. If the canonical tip advances without admitting a new pass-opening input, a deferred commit that has crossed the epoch horizon may remain stored as `ConvergenceDeferred` until the next seeding event.

**Spec.** `protocol-core/convergence.md:212-226` says deferred expiry uses the live canonical tip and once the condition becomes true the client reclassifies the commit as stale (MAY release retained bytes); `convergence.md:275-279` says losing branches become permanently ineligible/stale when live canonical tip moves outside the horizon. Leaving the stored state `ConvergenceDeferred` after the condition holds is a transient deviation whose observability depends on scheduling; lower confidence because runtime timing was not fully traced.

### M-12 — Low-Medium (code-verified, runtime unverified) — SelfRemove committer and source-epoch admin checks are incomplete

**Spec.** `protocol-core/member-departure.md:69, 264-272` and `app-components/admin-policy-v1.md:130, 134`: a SelfRemove-only Commit is invalid if the committer leaf is the sender and target of any referenced SelfRemove proposal (the leaving member MUST NOT commit its own SelfRemove; another remaining authorized member commits it), and if any referenced proposal's sender is an active admin in the proposal's authenticated source-epoch state.

**Code.** `mdk/crates/cgka-engine/src/commit_class.rs:390-392` classifies any commit whose proposals are all self-removes as `SelfRemoveOnly`, with no committer-vs-sender/target check. `app_components.rs:1025-1046` checks sender admin status using `admins_of_group(mls_group)` (candidate-parent admins) and only rejects admin SelfRemove proposals; `validate_staged_commit` (`commit_class.rs:184-215`) has no committer/leaving-member or source-epoch admin check. OpenMLS inspection found `from_committed_proposals` rejects inline `Proposal::SelfRemove` and an inline Remove targeting the committer, and path application may incidentally fail if a committer leaf is blanked/re-added at a different index (`treesync/diff.rs:415-471`), but there is no guarantee this covers every by-reference SelfRemove shape.

**Impact/confidence.** Missing explicit checks could admit a commit that removes the committer via SelfRemove or evaluates admin status on the wrong epoch in fork cases; parent-dependent MLS authentication limits exploitability. Runtime consequence unverified; confidence low-medium.

### M-13 — Low (code-verified, draft spec) — Non-ReInit Welcome with `0x8010` at Epoch 1 is over-rejected

**Code.** `mdk/crates/cgka-engine/src/group_lifecycle.rs:4022-4028` unconditionally returns `ReInitPredecessorMismatch` when a Welcome carries a `0x8010` origin and `mls_group.epoch() == 1`, including non-ReInit external Welcomes.

**Spec (draft).** `protocol-core/reinit.md:200-231` says an external non-ReInit Welcome at any epoch `>= 1` (including ordinary Epoch-1 Welcome omitting `0x8010` and resumption PSK) cannot establish lineage; for unknown `G_old` or settled/unknown predecessors, if `GroupContext[0x8010]` is present it validates syntax and processes the Welcome through the ordinary join flow (`reinit.md:224-231`). An ordinary non-ReInit Epoch-1 Welcome whose group context includes `0x8010` (e.g., `G_new` created outside the ReInit path in an unknown state) should follow ordinary invitation handling rather than unconditional `ReInitPredecessorMismatch`, although the draft's exact intended scope is ambiguous. Minor fail-closed over-rejection on draft feature.

### M-14 — Low (code-verified) — MDK agent commentary helper accepts repeated `phase` tag

**Code.** `mdk/crates/traits/src/agent_events.rs:271-273` `is_agent_commentary` uses the tag collection's `.any(...)` test for `phase=commentary`. Per `features/agents-in-chats.md:85-89`, repeated `turn` or `phase` tags on kind 9 must be ignored, making the message ordinary chat; the helper treats a repeated `phase` tag as commentary. (Same pattern as Android finding C-01; iOS/macOS implement `singleValue` correctly.)

## 5. White Noise client findings

### C-01 — Low — Android commentary detection violates repeated-tag rule

`whitenoise-android/app/src/main/java/dev/ipf/whitenoise/android/core/agent/AgentItemReader.kt:14, 32-38` detects commentary with `tags.any { it.values == listOf("phase", "commentary") }`. This has two deviances from `features/agents-in-chats.md:85-89`:

- a repeated `phase` tag still sets commentary (spec: repeated `turn`/`phase` is ignored, message is ordinary chat);
- a tag with a third element (e.g. `["phase", "commentary", "extra"]`) is not matched because equality requires exactly two values, whereas the spec uses the second element and ignores extras.

Call sites: `state/AgentCompletionNotificationClass.kt:60` and `ui/conversation/messages/MessageBubblePresentation.kt:37`. Severity low (UI/notification classification), but it is direct spec deviance. iOS/macOS implement single-value extraction correctly (`whitenoise-ios/whitenoise-ios/Core/MessageSemantics.swift:164-201`; `whitenoise-mac/whitenoise-mac/Core/AgentItem.swift:208`).

### C-02 — Low — Android rights-holder keys unvalidated and compared case-insensitively

`whitenoise-android/.../core/agent/AgentRightsParser.kt:15-27`, `AgentItemSanitizer.kt:110-117`, and `AgentItem.kt:335-338` accept arbitrary-length/format keys (sanitizer caps length only) and compare with `equals(ignoreCase = true)`. `features/agents-in-chats.md:92-93, 366-367` requires account keys to be exactly 64 lowercase hexadecimal characters and treats rights display as display-only. Low severity (display-only rights metadata, but parser accepts nonconforming values and case-insensitive equality could equate distinct raw strings).

### C-03 — Low — Android fabricates harness setting options when absent

`whitenoise-android/.../core/agent/AgentSettingChoices.kt:27, 63-79` injects hardcoded `codex`/`claude` option lists when a harness setting has no `options`. `features/agents-in-chats.md:363-367` says an absent options list means nobody stated options; fabricating options presents unstated choices as if supplied. Low severity UI presentation issue.

### C-04 — Client delegation and version-skew status

- `whitenoise-ios` and `whitenoise-mac` use a vendored `MarmotKit` UniFFI xcframework (iOS Package.swift pins `marmotkit-v0.26.0-rc.1` with release checksum; macOS vendors `MarmotKit`). Their app code delegates MLS/state/convergence to MDK; audited sources contain no independent MLS implementation. Both implement agent tag parsing with single-value semantics correctly.
- `whitenoise-linux` uses hand-written Odin bindings (`marmot/marmot.odin`) to the `marmot-c` ABI and pins `mdk-commit = 92218ec792fb602e07b869f4dd97d23fea2f255e` in `DEPS_PIN`, which differs from the evaluated MDK baseline `a6431708`. Its protocol behavior follows the pinned MDK; source-level deviances in the pinned MDK revision cannot be fully determined without that checkout (shallow clones prevented diffing). The repository map `whitenoise/REPOS.md` describes Linux as Rust/Slint, while the current checkout contains Odin bindings/application code — a documentation drift, not a protocol finding.
- `marmot-agents` delegates group/MLS/transport/crypto to MDK and showed no independent protocol deviance; it pins a different MDK revision than the evaluated baseline.
- `whitenoise-web` is a SvelteKit marketing/documentation site with no MLS protocol implementation; `whitenoise` is a repository map/README repository.

**Remaining client audit status.** A background source audit of iOS/macOS/Linux/web client repositories did not complete within the evaluation window and was stopped during report finalization; the findings above are based on direct source inspection of their protocol wiring and feature parsing. No protocol-level logic was found outside MDK FFI in the inspected sources.

## 6. Conformance/oracle observations

- The reference simulator shares MDK's divergences for losing-branch app dispositions (M-03) and uses a different deferred-expiry clock than the spec/production (M-05). Differential conformance testing against this oracle therefore cannot prove absence of these deviances; both the oracle and production code need independent spec-derived checks (especially boundary tips where `fork_epoch != source_epoch`).
- Known formal-register gaps (C-CONV-05 `fork_epoch` under-specification/`mdk#5127`, draft ReInit claims, uncovered property/fuzz/trace campaigns) remain relevant; this evaluation did not rerun formal validators and makes no new formal-assurance claim.

## 7. Items checked without finding

- MDK witness sender identity: `identity::member_id_of_processed_message` and `validate_app_payload_for_sender` bind the inner `pubkey` to the authenticated MLS leaf account identity; no third-party identity spoofing found (account-identity proof v2/v3 bind signer leaf).
- MDK branch scoring/tiebreak order in `convergence.rs:159-172` matches `convergence.md:332-339` (depth, quorum, witness score, privileged-before-ordinary, committer, digest).
- MDK commit priority classification in `commit_class.rs` and proposal/commit disposition handling matched the spec in the inspected paths (apart from M-03/M-04/M-06/M-07/M-08/M-12).
- Disband commit shape/validation, terminalization/presentation suppression, admin coupling, device roster/leaf limits, and most ReInit validation/Welcome handling in MDK conformed in the inspected code (apart from draft M-09/M-13).
- Android/iOS/macOS agent UI delegates MLS and convergence to MDK; no direct MDK SQLite database access or duplicate MLS implementation was found in the audited sources.

## 8. Prioritized recommendations

1. **Fix protocol branch selection (P-01) before adoption:** cap candidate depth/tip relative to the pass base or otherwise prevent un-witnessed self-update elongation from superseding accepted removals; add a regression scenario for removal reversal.
2. **Fix MDK missing-parent child terminalization (M-01):** classify parent-dependent authentication replay failures as deferred (`MissingCandidateParent`/deferred disposition), not `InvalidAgainstCandidateState` / `EpochInvalidated`; make `EpochInvalidated` revivable when parent arrives if it was never authorized-invalid; add convergence tests for out-of-order A0/B1 then B0 and production-ingest child after canonical parent.
3. **Pin convergence preconditions and `fork_epoch` (P-02, P-04, M-02):** define eligibility base and canonical suffix invariants, resolve `mdk#5127`/C-CONV-05, and remove double-clock divergence (M-05).
4. **Resolve losing-branch app disposition tension (P-07/M-03) and stale-vs-invalidated classification (M-04)** in spec, MDK, and oracle consistently; then re-run differential/property campaigns with boundary-time and arrival-order cases.
5. **Fix lifecycle/ReInit deviances (M-06..M-09, M-12, M-13):** enforce inline disband shape, allow valid by-reference enablement/disband companion proposals, retain/observe `Recovering`, filter ReInit abandonment offers by leaf proof and `new_extensions`, add explicit SelfRemove committer/source-epoch checks, and align Welcome origin handling with draft spec.
6. **Align Android agent UI (C-01..C-03) and MDK agent helper (M-14)** with agents-in-chats tag/key/setting rules; audit against the Android/iOS/macOS parity tests.
7. **Pin canonical payload encoding (P-05)** and add non-canonical JSON test vectors; clarify delivery app-window reference tip (M-10) and deferred retirement timing (M-11).

## 9. Reproduction details

Probe environment: macOS arm64, MDK `a6431708cad3`, Rust toolchain `rust-toolchain.toml` channel `1.100.1`, JDK 21 for Android/formal toolchain unrelated. Build cache under `mdk/target`; ordered probe run output in `reports/evaluation-evidence/eval_probe_missing_parent_output.txt` (exit 0, 3 probe tests run, 0.37s runtime after build).

The probe test uses MDK test support helpers (`support::raw_inbox::join_raw`, `create_with_welcomes`, `route`, `welcome_for`, `selfremove_registry`, `proof_signer`, `MockPeeler`, `SqliteAccountStorage::in_memory_for_test`). The file was copied into `mdk/crates/cgka-engine/tests/eval_probe_missing_parent.rs` only for execution and removed afterward; no canonical MDK source was modified.

## 10. Non-claims and limits

- No universal or exhaustive protocol/MDK/cryptographic/privacy verification is claimed. This report is an independent targeted evaluation with evidence-class labels above.
- Code-verified findings were not runtime-reproduced except M-01; their severity/exploitability estimates may change after runtime review.
- Protocol findings P-01..P-07 are specification analysis from the cited normative text and do not purport to be formal proofs; C-CONV-05 remains uncovered in the existing formal register.
- Draft-status documents (`protocol-core/reinit.md`, `features/group-reinit.md`) are called out as draft; M-06/M-07/M-09/M-13 depend on draft or recently clarified text in part.
- The remaining White Noise client audit (iOS/macOS/Linux/web) did not complete in a separate background agent before report finalization; direct source inspection found delegation to MDK and no independent protocol logic in inspected files, but no exhaustive client UI/feature audit is claimed.
- No external GitHub actions, issues, comments, PRs, commits, or pushes were performed. Repository states are local baselines listed in section 2.
- Formal validation artifacts and the previous formal verification program were not modified for this evaluation; `evaluation/` is a new directory.
