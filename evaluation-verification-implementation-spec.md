# Evaluation-Grade Formal Verification Implementation Spec and Guide

Status: proposed design and implementation guide (not yet implemented)
Date: 2026-12-30
Scope: Marmot specification, MDK, and White Noise client implementations
Goal: make formal verification accurate and independently reproducible for discovering architectural errors in the Marmot protocol and deviance from the protocol in implementations
Related artifacts: assurance-case.md, reports/coverage-report.md, spec-source/evaluation/independent-evaluation-report.md, spec-source/evaluation/evidence/eval_probe_missing_parent.rs

## 1. Purpose and success condition

The current formal verification program is an assurance ledger over small, hand-parameterized scenario models. It is useful for schema, claim bookkeeping and narrow bounded checks, but it is not structured to find the protocol and implementation defects documented in spec-source/evaluation/independent-evaluation-report.md, and an outside evaluator cannot reproduce its results from a clean machine without local paths and self-attested manifests.

This document specifies a replacement structure and implementation guide. The program is successful when an independent evaluator can:

1. Check out a pinned specification commit plus pinned implementation commits.
2. Run one documented, offline-capable, hermetic command.
3. Recompute every normative obligation, property result, counterexample, conformance result and report.
4. Get deterministic structured outcomes that distinguish falsified, proved-under-assumptions, model-checked-bounded, implementation-conformance-failed, implementation-conformance-passed, inconclusive and uncovered.
5. Exercise adversarial and generative protocol models, not merely fixed scenario tables.
6. Observe that every known protocol error, implementation deviance and ambiguity class has a reproducible model counterexample, implementation trace or committed regression case.

No result may claim more than the model, property, assumptions, bounds and checker actually establish.

## 2. Current-state gaps that this specification closes

The following issues are present in the current formal workspace and must be corrected by the implementation.

### 2.1 Models encode the intended scenario instead of modeling protocol semantics

- protocol/convergence.qnt defines fixed branchIds, forkOf, tipOf, rawDepthOf, quorumOf, scoreOf, priorityOf, committerOf, digestOf and terminalOf maps (lines 31-41). Branches are literal actions deliverA0 through deliverA5, not generated commits and histories.
- There are no commits, parents, source epochs, candidate-parent authentication, retained states, message histories, app-message dispositions, multi-client executions or adversarial schedulers in the convergence model.
- Several invariants are tautological, static or definitional: DispositionsAgree compares the same expression twice (lines 283-284); Agreement repeats WinnerMatchesSetA; TotalOrder and PolicyWitnessBounds check hard-coded maps; HorizonSafety restates eligibility (lines 287-325).
- properties/convergence.qnt defines liveness as eventually(clock >= 0), which is trivially true.
- protocol/inbound.qnt uses fixed message IDs and hand-authored actions such as deferMissingParent3 and resolveDeferred3; it models the intended rule, not the implementation or adversarial failure modes.
- protocol/retained_history.qnt uses fixed epochs and literal actions; it cannot express source_epoch versus fork_epoch, arbitrary deferred commits or arrival-order interactions.
- protocol/app_witness.qnt hard-codes branchTip, forkEpoch, selectedBranch and manual senders; it cannot express post-fork witness manufacture or author-account collusion.

### 2.2 Claims are not bound to checked properties

- claims/claim.schema.json validates metadata, clause references, manifests and expiry, but does not require a claim to map to a named invariant or temporal property in a configured model.
- claims/clauses.yaml tracks heading-level MUT/MUST-NOT counts, not sentence-level executable obligations.
- C-CONV-05 records disputed fork_epoch scoring as uncovered and blocked by mdk#5127 instead of modeling competing interpretations and reporting whether they differ.
- Bounds are silently weakened where checks are expensive: tla/cfg/bounds.yaml line 7 records convergence Apalache length reduced to 3 after lengths 7 and 10 exceeded 90 seconds. That is not evidence for universal selection claims.
- coverage-report.md records 113 of 195 normative clauses uncovered, showing most normative behavior is not executablely specified.

### 2.3 Conformance and oracle testing are circular and narrow

- conformance/scenarios.json has five hand-written synthetic scenarios: publication_ack_apply, publication_restart, lifecycle_confirm_apply, convergence_select, retained_prune.
- conformance/adapter-contract.md explicitly excludes full inbound classification, ReInit, OpenMLS internals, storage/FFI/crash interleavings and refinement.
- The MDK reference simulator mirrors MDK behavior: reference_convergence.rs lines 514-535 repeat MDK losing-branch deferral and lines 351-367 use fork_epoch expiry instead of the specification authenticated source_epoch.
- There is no model-based scenario generation, trace validation against the formal model, shrinking of counterexamples, property-based differential corpus or committed regression ledger for discovered defects.

### 2.4 Evidence is non-hermetic and self-attested

- run_checks.py records environment.runner = local macOS arm64 (gareth), hostname and repository_revision = 2f213a4 + working tree (lines 201-205).
- toolchain.lock and manifests reference local absolute paths under /Volumes/SSD/git/marmot/.formal-tools.
- verify_manifest.py and meta_verify.py validate hashes and self-declared result: passed; they do not re-execute checks.
- RUN_ID is hard-coded as run-2026-12-30; timestamps are embedded; export_claims.py and ci_metrics.py --write-report rewrite bundle-referenced files.
- Formal artifacts and workflows were left untracked locally (the old `formal/` tree and `.github/workflows/formal-*.yml`); the validation PR path does not gate formal model or claim checks, and scheduled/manual workflows were not activated.

### 2.5 Mutation testing is too thin

- claims/mutants.yaml has 25 mutants across 12 models, roughly one per claim.
- There are no rule-level mutants for missing-parent terminalization, fork_epoch over-count, losing-branch disposition, stale-versus-invalidated classification, lifecycle proposal shapes or Recovering observability.
- There are no property-adequacy tests proving that weakened or vacuous properties are rejected, and no tamper tests proving that the evaluator rejects skipped, timed-out or altered runs.

## 3. Target architecture

The verification system has six separated layers, with explicit ownership and interfaces.

1. Normative source layer: Markdown specification documents and an atomized obligation registry extracted from every normative MUST/MUST-NOT sentence.
2. Specification model layer: generative executable Quint/TLA+ models of protocol semantics, environment and adversary.
3. Property layer: machine-readable property catalogue and real invariants/temporal properties checked against the models.
4. Oracle and ambiguity layer: independent reference semantics derived from the specification model, never copied from MDK, plus explicit competing-interpretation probes.
5. Implementation layer: pinned adapters and trace validators for MDK and White Noise clients, with generated corpora, shrinking and a committed regression ledger.
6. Evidence and execution layer: hermetic runner, normalized evidence manifests, independent re-execution verifier, tamper/negative-control tests, CI gates and generated evaluation bundle.

Architectural invariants for the verification system itself:

- No claim is active unless every statement maps to a named property or is explicitly marked non-mechanized with reason, owner and blocker.
- No property is accepted unless it fails on at least one rule mutant or has an explicit non-mutation-testable justification.
- No bounded result may be reported as proof or used for an unbounded universal claim.
- No specification ambiguity may be hidden as uncovered without an ambiguity probe comparing the competing interpretations.
- No implementation oracle may be derived from the implementation under test.
- No result is authoritative because a manifest says passed; the verifier must re-execute and parse actual tool outcomes.
- No evidence digest may depend on hostname, absolute path or wall-clock timestamp; these may appear only as untrusted sidecar metadata.
- Every discovered defect becomes a committed regression case and, where possible, a model mutant.

## 4. Target repository layout

The verification repository root is the base; normative specification documents are provided by the `spec-source/` git submodule. The target layout is:

    
      spec/
        obligations.yaml            # generated atomic obligations from normative docs
        obligations-review.yaml     # curated mapping/disposition overrides
        properties.yaml             # property catalogue
        claims.yaml                 # claims bound to property IDs and obligation IDs
        assumptions.yaml
        ambiguities.yaml            # competing interpretations and expected comparison
        mutant-targets.yaml         # rule-level mutation requirements
      protocol/
        types.qnt                   # shared Commit, State, Branch, Message, Client types
        convergence.qnt             # generative multi-client convergence model
        inbound.qnt                 # inbound/auth/deferral/stale/disposition model
        retained_history.qnt        # anchors, horizons, app window, deferred expiry
        app_witness.qnt             # witnesses, accounts, timing, quorum
        lifecycle.qnt               # stable/recovering/disbanded/reinitialized/...
        reinit.qnt                  # draft/internal ReInit semantics
        authz.qnt                   # admin/self-remove/coupling rules
        components.qnt              # component/update validation
        payload_encoding.qnt        # canonical JSON/app payload decode model
        agents.qnt                  # agents-in-chats tag/setting/rights model
        mutants/                    # generated or pinned rule mutants
      properties/
        convergence_properties.qnt  # real safety and temporal properties
        inbound_properties.qnt
        retained_properties.qnt
        lifecycle_properties.qnt
        ...
      tla/
        generated/                  # committed compiled TLA+; no hand edits
        cfg/
          bounds.yaml               # constants, bounds, abstraction soundness notes
          <checker configs>
      oracle/
        spec-ref/                   # independent semantic reference (no MDK imports)
        variants/                   # competing interpretation variants
      conformance/
        trace.schema.json           # schema 2.0
        adapter-contract.md
        corpus/
          generated/                # deterministic generated scenarios, not hand-edited
          regressions/              # committed minimal traces for discovered defects
          negative_controls.yaml
        generators/                 # model-based scenario generation and shrinking
        validate_trace.py           # schema, privacy, model replay and comparison
      scripts/
        verify_all.py               # single hermetic entry point
        property_checks.py          # claim/property/obligation binding validation
        generate_scenarios.py       # spec-model-derived corpus generation
        validate_evidence.py        # re-execution and normalized comparison
        mutation_gate.py            # rule-level mutation + property adequacy
        ambiguity_check.py
        report.py                   # generated structured + Markdown report
        hermetic.py                 # toolchain/env/clean-tree enforcement
      evidence/
        runs/<spec_commit>/<property_or_check_id>/...
      evaluation/
        report.json                 # generated
        report.md                   # generated
        counterexamples/            # generated minimal traces
      README.md
      assurance-case.md             # generated from structured results, not source of truth

## 5. Obligation, property and claim data model

### 5.1 Atomic normative obligations

Replace or extend the heading-level registry with sentence-level obligations. Extraction must preserve source location and hash.

Obligation record:

    obligation_id: protocol-core/convergence.md#eligibility@L265-L271/O1
    source:
      path: protocol-core/convergence.md
      anchor: eligibility
      clause_sha256: <section hash>
      line_range: [265, 271]
      sentence_sha256: <sentence hash>
    modality: MUST | MUST NOT | MAY | SHOULD | SHOULD NOT
    subject: "candidate branch"
    condition: "relative to pass_base_epoch"
    requirement: "pass_base_epoch - fork_epoch <= max_rewind_commits"
    status: normative | draft | non-normative
    disposition: mapped | uncovered
    property_ids: [P-CONV-ELIG-01]
    uncovered: null | {reason, owner, blocker, expiry}
    updated_at: YYYY-MM-DD

Validator rules:

- Every sentence containing a normative modal verb in a normative document is an obligation.
- Every obligation is mapped to at least one property ID or explicitly uncovered with reason, owner, blocker and expiry.
- A mapped obligation must reference a property that exists, is configured in a checker and is materialized in the generated run.
- Uncovered obligations fail closed for an active claim unless the claim does not own that obligation; uncovered obligations are reported separately and never counted as assurance.
- Section hashes and sentence hashes are recomputed from the pinned specification tree; drift fails the run.

### 5.2 Property catalogue

Every checked behavior is a property, not a prose claim with a model attached.

    property_id: P-CONV-001
    title: Deferred commit with missing parent is not terminalized
    kind: safety | liveness | relational | refinement | ambiguity | mutation | implementation-conformance
    statement_formal: >
      For every reachable state, for every commit c whose candidate parent authentication
      has not succeeded and whose authenticated source_epoch is within the rollback horizon,
      disposition(c) is deferred, never invalidated_terminal, and c remains replayable
      when a parent state later arrives.
    owning_obligation_ids: [...]
    model: protocol/convergence.qnt or inbound.qnt
    config: tla/cfg/<config>
    formal_predicate: "<named invariant or temporal formula>"
    quantifiers:
      over: [clients, histories, commits, messages, schedules, passes]
      scope: bounded | inductive | proof | trace-replay
    assumptions: [A4, fairness-name]
    negative_control: MUT-CONV-015
    expected_falsification: "<counterexample signature or expected mutant violation>"
    checker: tlc | apalache | quint | lean | tlaps | trace-validation | implementation-conformance
    bounds_and_abstraction:
      constants: {...}
      soundness_note: "why finite/abstract model represents the property"
    status: active | draft | proposed
    owner: ...
    reviewer: ...

Validator rules:

- A property statement must refer to behavior over at least one transition or at least two states; static map assertions and identical-expression comparisons are rejected unless explicitly categorized as constants-only sanity checks not used as assurance.
- A liveness property must state an environment fairness premise and must have a paired negative control that violates the premise and causes the checker to report a violation.
- A bounded property must include a written soundness note explaining the abstraction; silently reducing a bound is not allowed.
- A property with scope bounded cannot support a claim quantified over unbounded epochs, branch lengths or histories.
- Every active property must have at least one killed rule mutant (or a recorded reviewer-approved non-mutation-testable justification) and at least one negative control.

### 5.3 Claims bound to properties

Claims may remain human-readable, but their evidence must be a property list plus generated results, not a model path alone.

    claim_id: C-CONV-001
    statement: ...
    obligation_ids: [...]
    property_ids: [...]
    relationship: all_hold | any | conditional
    assumptions: [...]
    status: active | proposed | deprecated
    result_policy: all_properties_required
    owner: ...
    reviewer: ...
    generated_result_ref: evaluation/report.json#/claims/C-CONV-001

Validator rules:

- Active claims cannot reference non-existent properties, draft clauses or uncovered-only obligations without explicit conditional wording.
- Claim status and evidence class are derived from property results, not hand-set in evidence arrays.
- If any required property is falsified, inconclusive, error, timeout or unsupported, the claim result is not passed.

### 5.4 Result and evidence classes

Use separate fields for evidence class and outcome. A result is never inferred from a single string.

Evidence classes:

- proved-under-assumptions
- model-checked-bounded
- implementation-conformance
- trace-validated
- ambiguity-probe
- uncovered

Outcomes:

- passed
- falsified (with counterexample path)
- failed (tool error, mismatch, contract violation)
- inconclusive (timeout, bound/state truncation, resource exhaustion)
- unsupported
- skipped (never counts as pass)
- uncovered

Only passed counts for a property. falsified is a first-class successful discovery result reported as a defect, not hidden. inconclusive, unsupported, skipped and missing summary fail the verification gate.

## 6. Executable specification models

### 6.1 Modeling rules

1. Models are generative: inputs are unbounded data classes or parameterized abstractions, not fixed scenario IDs baked into maps.
2. Commit, state, branch, message, client and pass objects are explicit records with relationships.
3. Multiple clients exist concurrently and can have different local canonical states, retained anchors, pending inputs, pass bases and partitions.
4. The environment is adversarial/nondeterministic for message arrival order, parent delay/omission, pass boundaries, partitions, fork creation, self-update extension and witness timing.
5. Candidate parent authentication is modeled as a relation between a commit and retained states; failure to authenticate against a state is distinct from authorization failure after authenticating against the candidate parent.
6. Dispositions and user-visible outputs are modeled per input, not only per branch ID.
7. Source epoch, fork epoch, canonical tip epoch, pass base epoch and retained anchor are distinct variables with explicit formulas.
8. App payload bytes/parse results are modeled as input data so canonical-encoding rules are expressible.
9. Fairness and resource assumptions for liveness are explicit and paired with unfair negative controls.
10. Every abstraction must document why it preserves the checked property (data independence, symmetry, counter abstraction, induction or proof).

### 6.2 Shared types

Use protocol/types.qnt (new) with at least:

    type AccountId = str
    type StateId = str
    type CommitId = str
    type MessageId = str
    type Epoch = int
    type Commit = {
      id: CommitId,
      author: AccountId,
      leaf_id: int,
      parent: StateId,
      source_epoch: Epoch,
      proposals: List[Proposal],
      priority: Ordinary | Privileged,
      payload_sha256: str
    }
    type RetainedState = {
      id: StateId,
      epoch: Epoch,
      committed_path: List[CommitId],
      members: Set[AccountId],
      admins: Set[AccountId],
      lifecycle: Lifecycle
    }
    type Branch = {
      id: str,
      base_state: StateId,
      commits: List[Commit],
      fork_epoch: Epoch,
      tip_epoch: Epoch,
      witnesses: Set[Witness]
    }
    type AppMessage = {
      id: MessageId,
      mls_epoch: Epoch,
      sender_account: AccountId,
      leaf_id: int,
      payload_bytes: str,
      payload_decodes: bool,
      decryptable_states: Set[StateId],
      created_after_fork: bool
    }
    type Witness = {
      message_id: MessageId,
      sender_account: AccountId,
      branch_epoch: Epoch,
      valid_payload: bool
    }
    type Pass = {
      base_epoch: Epoch,
      started_at: int,
      cutoff_at: int,
      admitted: Set[MessageId],
      frozen: Set[MessageId],
      selected_branch: str,
      dispositions: MessageId -> Disposition
    }
    type Client = {
      id: str,
      canonical_state: StateId,
      canonical_tip_epoch: Epoch,
      retained_anchor: Epoch,
      retained_states: Set[StateId],
      pending: Set[MessageId],
      active_pass: Pass | None,
      delivered: Set[MessageId],
      invalidated: Set[MessageId],
      stale: Set[MessageId],
      deferred: Set[MessageId],
      events: List[Event]
    }

Types may be encoded in Quint-compatible records/sets; the exact syntax is implementation detail. The semantic fields are mandatory.

### 6.3 Convergence model requirements

The convergence model must support:

- Creation of admin removals, self-updates, invites/removes, same-account and arbitrary approved commits from retained states.
- Creation of arbitrary chains of self-update commits from any retained state, including by members removed later.
- Fork detection, branch materialization and candidate-parent authentication against every retained state, with missing parent handling.
- Multiple diverging branches with shared prefixes and arbitrary fork points, including nested candidate-parent branches.
- Canonical suffix as an actual branch from the fork state to each client's current canonical tip.
- Pass start using each client's local canonical_tip_epoch as pass_base_epoch, with nondeterministic arrival/cutoff/partition schedules.
- Per-message app decryption attempts against candidate branch states and surviving canonical state.
- App-witness recording with sender account, author leaf, branch epoch and timing relative to fork creation.
- Disposition assignment for every commit, proposal and app message using the specification vocabulary.
- Application-visible delivery, stale, invalidation, deferral and state-notification events.
- Terminal lifecycle selection (disband/reinit) and terminal non-supersession rules.
- Deferred commit expiry using authenticated source_epoch and live canonical tip, and witness window expiry using the applicable reference tip.

Mandatory properties include, at minimum:

1. P-CONV-DEPTH-01: accepted admin removal cannot be reversed by a branch consisting only of self-update commits authored by any account; any allowed reversal is a finding.
2. P-CONV-AGREE-01: two clients with the same retained anchor, policy, frozen input batch and retained dependencies produce the same selected branch and dispositions; the property explicitly states whether current canonical tip equality is required.
3. P-CONV-PART-01: partitioning a closed input set across bounded passes does not change the eventual terminal result under the stated closure and horizon assumptions; if horizon aging makes it change, the finding is emitted as a safety/liveness contradiction.
4. P-CONV-ORDER-01: arrival-order permutations of the same closed input do not change the final canonical branch, dispositions or membership after settlement.
5. P-CONV-FORK-01: fork_epoch is derived from the committed branch path and canonical history according to the chosen definition; competing interpretations are ambiguity probes.
6. P-CONV-PARENT-01: a commit with no authenticating candidate parent stays deferred while its source epoch is inside or ahead of the horizon; later parent arrival allows normal validation and selection.
7. P-CONV-CLOCK-01: deferred commit expiry uses commit source_epoch; witness window uses the declared reference tip (candidate tip for witnesses; canonical selected tip for delivery).
8. P-CONV-WITNESS-01: witness quorum and depth boost follow the policy, and the witness-manufacture scenario is explicitly checked against the security requirement.
9. P-CONV-DISP-01: chosen losing-branch app disposition, stale-versus-invalidated mapping and event outputs match the property statement.
10. P-CONV-LIVE-01: under fair delivery and finite closed input, clients eventually settle and apply the selected branch; unfair schedules produce violations.

### 6.4 Inbound, retained history, app witness, lifecycle, reinit and feature models

- inbound.qnt must model arbitrary message records and a candidate-parent state graph; assert deferral, revival, auth-failure distinction, stale input, malformed/unknown group, duplicate/own-echo and gate behaviors per message, not per literal ID.
- retained_history.qnt must model commit source_epoch, fork_epoch, retained anchor, rollback horizon, deferred queues, app payload window and witness window; assert source-epoch expiry, candidate-tip witness window, selected-tip delivery window and deferred stale reclassification triggers without requiring a new pass input.
- app_witness.qnt must model distinct account identities, multiple leaves per account, commit author, witness timing before/after fork, branch eligibility and losing branches; it must be able to express the post-fork quorum manufacture scenario and test whether the policy prevents or permits it.
- lifecycle.qnt must model all lifecycle transitions including Stable -> Recovering on admitted disband/ReInit/fork candidates and observable Recovering state, terminal Disbanded/Reinitialized rules and suppression of duplicate presentation rows.
- authz.qnt and components.qnt must model admin/leaf coupling, inactive/unready histories, non-admin self-update, SelfRemove-only commit shape, committer cannot be leaving sender/target, source-epoch admin status, inline enablement/disband proposal rules and standalone lifecycle proposal rejection.
- reinit.qnt must model draft ReInit invariants separately and mark them draft; include staged-offer observability, offer binding to old leaf keys and new_extensions, abandonment deadline, Welcome predecessor guard and ReInit terminalization.
- payload_encoding.qnt must model payload byte parsing, canonical JSON rules, duplicate keys, id computation and non-canonical/lax parser divergence for witnesses and delivery.
- agents.qnt must model agents-in-chats tag rules (repeated turn/phase ignored, extra tag elements ignored), rights-holder key formatting and setting option absence semantics; adapters map this to Android/iOS/macOS behavior.

### 6.5 Bounds, abstractions and proofs

- Every model config records: model file, checker, constants, bounds, exploration limits, timeout, fairness, abstraction soundness note and which properties are checked.
- TLC is used for finite explicit-state exploration and counterexample search; it does not support unbounded claims.
- Apalache is used for bounded symbolic counterexample search; reducing a bound requires an explicit abstraction note and a non-universal claim.
- Universal safety claims (unbounded branch depth, arbitrary epochs, arbitrary histories, agreement for all schedules) require inductive invariants, ranking/monotonicity arguments or machine-checked proofs (TLAPS, Lean or equivalent). Proof obligations must align state definitions with the Quint/TLA+ model, and the refinement between model abstraction and proof representation must be documented and checked.
- Liveness requires explicit fairness premises and paired fair/unfair configs or temporal proof; trivial eventual properties are forbidden.
- A property that relies on a reduced bound and cannot be proved must be reported as bounded evidence and cannot be attached to an unbounded normative claim.

## 7. Independent reference oracle and ambiguity probes

### 7.1 Independent oracle

Create oracle/spec-ref/ as a semantic reference owned independently from MDK and from implementation adapters.

Requirements:

- No imports, calls, generated bindings, or copied algorithms from MDK or any client.
- Consumes abstract scenario/trace inputs conforming to the conformance schema.
- Produces canonical branch selection, per-input dispositions, delivered/invalidated/stale/deferred outputs, events and canonical projection digest.
- Deterministic for a given input and seed.
- Independently testable with known-answer tests derived from the specification model and legal reasoning.
- Does not silently choose a behavior where the specification is ambiguous; ambiguous cases resolve through explicit variant selection and produce an ambiguity-probe result.

If the reference oracle is generated from the specification model, still maintain at least one independently written checker for critical selection/disposition rules to detect model-oracle coupling.

### 7.2 Ambiguity probes

Ambiguities are formal objects in spec/ambiguities.yaml, for example:

    ambiguity_id: AMB-FORK-01
    question: "Is fork_epoch the common ancestor with canonical state or the parent candidate state for nested branches?"
    variants:
      - id: common_ancestor
        definition: ...
      - id: nested_parent
        definition: ...
    difference_property: "selected branch, eligibility, witness epochs"
    resolution_status: unresolved | resolved
    model_variant_runs: ...

For every ambiguity:

1. Build/select variant models and run the same bounded/adversarial scenario generator.
2. Compare selected branch, dispositions, eligibility and outputs across variants.
3. If variants differ on a reachable valid input, emit an ambiguity finding with a minimal witness trace.
4. Require either a normative resolution in the specification or an explicit normative guarantee limited to the resolved variant.
5. C-CONV-05 must become an ambiguity probe, not an uncovered administrative item.

Examples that must be probed: fork_epoch batched/nested definitions; delivery canonical tip pre-apply vs resulting selected tip; losing-branch app message invalidation vs deferral; canonical payload JSON decoding; draft ReInit staged-offer observability; unbounded witness manufacture.

## 8. Conformance, trace validation and regression ledger

### 8.1 Trace schema v2

Replace trace schema v1 with schema 2.0. The trace must carry enough semantic information that the specification model can replay it; redaction must preserve semantics.

Header fields:

    schema_version: "2.0"
    run_id: deterministic id derived from input digest, not current time
    adapter_id, adapter_version
    implementation_commit, implementation_tree_digest
    spec_commit, model_revision
    toolchain_digest
    scenario_id, scenario_seed
    redaction_flags: synthetic_only=true, payload_plaintext_redacted=true, keys_and_signatures_redacted=true, identities_pseudonymized=true, live_ingestion=false
    supported_features, unsupported_observations

Event fields:

    step_index
    action_name
    semantic_inputs:
      message ids, parent ids, epochs, sender account pseudonym, leaf ids,
      proposal shapes/component ids/operation kinds,
      payload digest + canonical_declared_encoding verdict + decoded structural type,
      auth/decryption visibility flags, pass base and cutoff, arrival source class
    pre_state_digest, post_state_digest
    observations:
      canonical state projection digest, canonical epoch, selected branch digest,
      membership/admin/lifecycle projection, dispositions table,
      delivered/invalidated/stale/deferred message ids, event records
    nondeterminism choices
    observation_status: observed | unsupported | refused
    refusal_category

Final state:

    canonical projection and state digest
    full disposition table for admitted inputs
    delivered, invalidated, stale, deferred summaries
    unreported/unobserved items list
    unobserved fields list

Privacy: never include plaintext payloads, private keys, signatures, real identities or live data; use hashed/pseudonymous semantic values and explicit canonicality/validity outcomes.

### 8.2 Trace validation and classification

Implement conformance/validate_trace.py:

1. Validate JSON syntax, schema, supported features and privacy/redaction contract.
2. Require complete reporting of unsupported/unobserved observations; silent omission is a contract failure.
3. Replay the event sequence through the formal protocol model transition relation using declared nondeterminism choices and semantic inputs.
4. Compare per-step and final observable projection, dispositions, events and outputs.
5. Classify the outcome:
   - matched: implementation behavior matches model within declared subset
   - implementation_deviance: valid trace accepted/rejected differently than model requires; emit minimal event diff and counterexample path
   - model_gap: implementation trace contains a valid behavior the model cannot represent; emit gap report and require model update or explicit unsupported marking
   - specification_ambiguity: model variants disagree on the trace; route to ambiguity probe
   - adapter_contract_violation: schema/privacy/header/subset/summary violation
6. Emit failure artifact with scenario/seed, replay command, expected/actual, minimized prefix (shrinker) and digest.

### 8.3 Model-derived scenario generation and shrinking

Replace hand-written scenario lists with deterministic generators:

- Extract scenario templates from model actions and nondeterministic choices.
- Enumerate boundary values: horizon edges rewind=0..max_rewind+1, source_epoch vs fork_epoch differences, anchor boundaries, app window boundary, witness epoch boundary, branch depth extension lengths, pass partition boundaries, arrival permutations, missing-parent arrival permutations, lifecycle proposal shapes (inline, by-reference, standalone), canonical/non-canonical JSON payload cases, agents tag/key/setting cases.
- Run property-based fuzzing with deterministic seeds for reachable action sequences; store seed, generator version and corpus digest.
- Minimize failing traces by delta-debugging actions/inputs while preserving mismatch.
- Do not include MDK-specific generated expected outputs as the oracle; expected behavior comes from the specification model/reference oracle.

### 8.4 Regression ledger

Create conformance/corpus/regressions/ with one minimal case per discovered defect. Each record includes:

    regression_id
    source_finding: evaluation report finding ID
    specification_obligations: [...]
    expected_behavior: ...
    model_expected_result: pass | falsified-with-ambiguity
    implementation_expected_before_fix: fail (trace/assertion)
    implementation_expected_after_fix: pass
    adapter_ids: [mdk, android, ios-macos, typescript]
    trace_or_test_path
    pinned_commits: { before, after }

At minimum, the initial ledger must encode the findings from spec-source/evaluation/independent-evaluation-report.md:

- M-01 missing-parent child terminalization and arrival-order divergence (model + MDK adapter + shrinking).
- M-02 fork_epoch over-count on shared canonical prefix.
- M-03 losing-eligible-branch app deferral vs invalidation; oracle independence.
- M-04 BeyondAnchor/BeyondAppRetention stale vs invalidated event mapping.
- M-05 oracle deferred expiry fork_epoch vs source_epoch boundary.
- M-06 standalone inline disband proposal acceptance.
- M-07 enablement/disband inline over-rejection.
- M-08 Recovering state never observable.
- M-09 ReInit abandonment offer binding/new_extensions filter.
- M-10 delivery app-window pre-apply vs selected tip.
- M-11 deferred stale reclassification pass seeding.
- M-12 SelfRemove committer/source-epoch admin checks.
- M-13 non-ReInit Welcome origin epoch-1 handling.
- M-14/M-Android C-01..C-03 agents tag/key/setting behavior.
- Protocol P-01..P-07 model mutants or ambiguity probes.

## 9. Mutation and property adequacy

### 9.1 Rule-level model mutants

spec/mutant-targets.yaml specifies mutations derived from normative rules and known defect classes:

    mutant_id: MUT-CONV-PARENT-01
    target_model: protocol/convergence.qnt
    mutation: "classify missing-parent candidate auth failure as InvalidAgainstCandidateState / terminal EpochInvalidated"
    expected_violating_property: P-CONV-PARENT-01
    expected_counterexample_class: missing parent child terminalized before parent arrival
    must_be_killed: true

Mutation categories required:

- identity parsing, proof binding, canonical encoding/decoding;
- missing-parent deferral vs terminalization, candidate parent uniqueness, auth failure vs authorization failure;
- fork_epoch/source_epoch clocks, horizon/anchor checks, witness window reference tips;
- branch depth/eligibility/selection/tiebreak, self-update elongation, witness timing/manufacture;
- dispositions and events: losing branch, deferral, stale, invalidated, withdrawal, duplicate;
- lifecycle: Recovering observable, inline/by-reference/standalone lifecycle proposals, terminalization, ReInit offer binding;
- admin/SelfRemove/source-epoch contract rules;
- agents-in-chats tag rules, rights-holder keys and setting semantics.

Gate:

1. Baseline model passes.
2. Mutant must be rejected by the expected property with a counterexample matching expected class.
3. A mutant not killed means the property/model encoding is inadequate and blocks active status.
4. Record mutation score per property and per obligation; do not accept a single arbitrary mutant per claim as sufficient.

### 9.2 Property adequacy checks

Implement scripts/property_checks.py checks:

- Reject identical left/right comparisons and static constant-map properties used as assurance.
- Reject liveness properties that do not fail under an unfair control.
- Require every property to reference at least one transition/state relation and to be mutation-killed.
- Add property mutants: weaken an invariant (remove a conjunct, change implication direction, replace universal quantifier with existential, replace source_epoch with fork_epoch) and require the validator or review checklist to reject them.
- Require every active claim's property list to cover all normative obligation IDs and to have no unresolved ambiguity.

### 9.3 Implementation defect modes

Every adapter must expose test-only defect modes corresponding to covered rules. The conformance suite must reject each defect mode with a schema-valid failure artifact, not accept it as an unsupported case. Defect modes are never enabled in production or shared corpus.

## 10. Hermetic evidence and reproducibility

### 10.1 Single entry point

Provide scripts/verify_all.py with modes:

    verify_all.py --mode verify --baseline <spec_commit> --offline
    verify_all.py --mode write-evidence --baseline <spec_commit> --out-dir <dir>
    verify_all.py --mode verify-evidence --bundle <release_bundle> --offline
    verify_all.py --mode tamper-tests

Default verify mode is read-only:

- Verifies git tree is clean and matches the declared commit/tree digest; dirty tree fails or is explicitly reported non-reproducible.
- Loads fixed toolchain image/derivation and checks all tool versions/hashes.
- Runs obligation/property/claim validators, model compilation checks, bounded checkers, proofs, mutation gate, ambiguity checks, conformance generation and adapter replay, ambiguity probe checks, evidence validation and report generation.
- Executes offline; any required network access is a failure.
- Writes outputs to a temporary run directory outside the source tree; writing evidence to the repository requires explicit --mode write-evidence --out-dir.

### 10.2 Hermetic toolchain

Replace local paths in toolchain.lock with a content-addressed environment descriptor and an OCI image or Nix derivation digest, or a pinned offline tarball bundle with sha256 verification. Required tools and runtimes include:

- Python, Node, JDK, Quint, Apalache, TLC/TLA+ tools, Lean, Tamarin, Maude, SMT solver and any comparator/checker needed by property configurations.
- No absolute host paths, hostnames, usernames or wall-clock values in commands, inputs or hashed outputs.
- Tool versions, executable paths inside the environment and hashes recorded in the toolchain digest.
- Offline cache/artifact availability checked before running; missing tool is unsupported/inconclusive, never pass.

### 10.3 Evidence manifest v2

    {
      "schema_version": 2,
      "run_id": "<deterministic digest of baseline+inputs+toolchain+command>",
      "baseline": {
        "spec_commit": "<commit>",
        "spec_tree_digest": "<sha256>",
        "clean_tree": true
      },
      "check_or_property_id": "P-CONV-PARENT-01",
      "command": {
        "argv": ["relative/path/tool", "..."],
        "cwd": "relative/path",
        "env_digest": "<sha256>",
        "timeout_ms": 120000
      },
      "toolchain_digest": "<sha256>",
      "inputs": {"relative/path": "<sha256>", "...": "..."},
      "bounds": {"constants": {}, "max_depth": 12, "explored_states": {}},
      "result": {
        "outcome": "passed|falsified|failed|inconclusive|unsupported|uncovered",
        "exit_code": 0,
        "expected_outcome": "passed",
        "failure_reason": null
      },
      "artifacts": {
        "stdout": {"path": "stdout.txt", "sha256": "<sha256>"},
        "stderr": {"path": "stderr.txt", "sha256": "<sha256>"},
        "counterexample": {"path": "counterexample.json", "sha256": "<sha256>"}
      },
      "normalization": ["strip_timestamps", "strip_abs_prefix", "sort_log_lines"],
      "replay_command": "scripts/verify_all.py --mode verify --baseline <commit> --only <property_id> --offline"
    }

Rules:

- Result outcome is derived by parsing actual tool exit status and structured tool output/known markers by a dedicated adapter for each checker, not by trusting a hand-written summary or manifest field.
- Timeouts, truncated explorations, skipped checks, missing stdout markers and unsupported tools map to inconclusive/unsupported/failed and never pass.
- Timestamps and host/environment diagnostics belong in an untrusted sidecar file, not hashed evidence.
- Source/inputs digests cover specification documents, obligations, properties, claims, models, configs, generator code/version, adapter commits, toolchain descriptor and runner scripts.
- Evidence bundles include all logs, counterexample traces and a JSON schema-valid machine report.

### 10.4 Independent re-execution verifier

validate_evidence.py must:

- Recompute all schema fields and hashes from files.
- Verify clean tree/pinned commit and toolchain digest.
- Re-run every required check in a fresh temporary environment (or verify a complete deterministic second run matches normalized output).
- Compare structured outcomes and normalized artifacts, not self-declared summaries.
- Replay counterexample traces and verify they still produce the reported violation.
- Fail on present-but-unused manifests, stale manifests, missing summaries, skipped checks, result mismatch, tampered logs, altered bounds, changed source/input hashes or any timeout.
- Have self-tests that inject each of these failures and assert rejection.

## 11. CI, governance and independent evaluation workflow

### 11.1 CI structure

- fast required gate on every spec/implementation PR: schema/obligation/property binding validation, affected claims mapping, model compilation check, fast property/mutation subset, generated regression ledger subset and conformance adapter contract tests.
- full verification gate on spec release/merge and scheduled campaign: all models, bounded checks, proofs, full rule-level mutation, full conformance corpus across all adapters, ambiguity probes and independent evidence validation.
- spec-change coupling: changing a normative document must update or explicitly disposition affected obligations/properties/claims; missing updates fail merge. Do not allow a normative change to leave stale models or claims.
- implementation-change coupling: changing MDK or client behavior must run the corresponding adapter conformance corpus and pinned regression ledger.
- no required check may be skipped, timed out or reported unsupported as a pass; fail-closed semantics are enforced by the validator, not just by workflow logs.
- workflows reference the same hermetic environment and run from clean checkout; artifacts retained with retention policy; no reliance on local absolute paths or uncommitted files.

### 11.2 Release/evaluation bundle

Produce a self-contained evaluation release bundle containing:

- specification commit and full formal tree;
- pinned implementation commits and adapter sources/contracts;
- hermetic toolchain descriptor/image digest/offline bundle;
- generated obligation, property, claim and result JSON;
- generated evaluation report Markdown/JSON;
- counterexamples and regression traces;
- command transcripts and re-execution instructions;
- SBOM/license inventory for verification tools.

An independent evaluator should be able to run the bundle on a clean machine with no network and compare normalized report digests and outcomes.

### 11.3 Roles and independence

- Specification model author: owns protocol/ and obligation extraction.
- Property/assurance author: owns spec/properties.yaml and claim binding.
- Oracle author: owns oracle/spec-ref/ and ambiguity variants; must not be the same person/process that implements the implementation adapter.
- Adapter owners: own implementation adapters and regression traces.
- Independent evaluator/reviewer: starts from clean checkout/release bundle, re-executes, audits model for scenario hardness/tautologies and reports deviations. Local self-signing in the same authoring process is not independent evaluation.

## 12. File-by-file migration guide

### 12.1 Keep but replace content

- README.md: rewrite around the six-layer architecture, hermetic command, evidence classes/outcomes and non-claims.
- assurance-case.md: generate from structured results and obligation/property coverage; remove manually managed result claims.
- claims/claim.schema.json: extend/version to bind claims to property IDs, obligation IDs and result policy; add outcome/evidence class separation.
- claims/clauses.yaml -> spec/obligations.yaml: migrate heading-level entries to atomic sentence obligations; preserve historical section hashes for mapping only.
- claims/mutants.yaml -> spec/mutant-targets.yaml: expand to rule-level mutants and property adequacy requirements.
- claims/scenarios.yaml: move into spec/ambiguities.yaml and generated corpus metadata; scenarios are not assurance claims.
- tla/cfg/bounds.yaml and configs: add abstraction soundness notes, explicit exploration limits, property mapping; remove silent bound downgrades.
- protocol/convergence.qnt, inbound.qnt, retained_history.qnt, app_witness.qnt, lifecycle.qnt, reinit.qnt, authz.qnt, components.qnt: replace hand-authored literal actions with generative records/schedulers as specified in section 6.
- properties/convergence.qnt and siblings: replace trivial AllInvariants/EventuallyProgress wrappers with named real safety/temporal properties and fairness controls.
- conformance/trace.schema.json, adapter-contract.md, scenarios.json: move to schema 2.0, semantic traces, generated corpus, trace validation and regression ledger.
- scripts/run_checks.py, run_tamarin_checks.py, run_lean_checks.py, mutation_gate.py, verify_manifest.py, meta_verify.py, validate_claims.py, coverage_report.py, export_claims.py, build_bundles.py: convert into hermetic adapters called by verify_all.py; remove side-effect writes from verify mode and host-specific fields.
- .github/workflows/formal-*.yml: require fast gate on PRs; full suite on release/schedule; no unactivated hidden assurance path.

### 12.2 New files

- protocol/types.qnt
- protocol/payload_encoding.qnt
- protocol/agents.qnt
- properties/inbound_properties.qnt, retained_properties.qnt, lifecycle_properties.qnt, payload_properties.qnt
- oracle/spec-ref/ (independent reference semantics)
- oracle/variants/
- conformance/generators/, validate_trace.py
- conformance/corpus/generated/, corpus/regressions/
- spec/obligations.yaml, obligations-review.yaml, properties.yaml, claims.yaml, assumptions.yaml, ambiguities.yaml, mutant-targets.yaml
- scripts/verify_all.py, property_checks.py, generate_scenarios.py, validate_evidence.py, ambiguity_check.py, report.py, hermetic.py
- evaluation/report.json, report.md, counterexamples/
- hermetic toolchain descriptor / container or Nix flake + offline bundle manifest

### 12.3 Migration sequence

Phase 0 — Inventory and freeze:
- Commit all existing formal artifacts, workflows and evidence to a branch; record current commit as legacy baseline.
- Do not delete old claims/models until new validators can compare legacy vs new and produce a migration diff.

Phase 1 — Hermetic execution and schema foundation:
- Implement verify_all.py skeleton, hermetic environment, clean-tree enforcement, manifest v2, tamper self-tests and property/obligation/claim validators.
- Convert existing narrow checks into adapters that produce manifest v2 outcomes; mark old claims as legacy until property-bound.

Phase 2 — Executable models and properties:
- Introduce types.qnt and rewrite convergence/inbound/retained_history/app_witness models generatively.
- Add real properties for known findings P-01..P-07/M-01..M-13; add rule mutants and property adequacy checks.
- Add ambiguity probes for fork_epoch, canonical tip, losing-branch disposition, payload encoding, ReInit staged offers.

Phase 3 — Independent oracle, conformance v2 and regression ledger:
- Build oracle/spec-ref/ without MDK dependencies.
- Build trace schema 2.0, validator/replayer, generator, shrinker, negative controls.
- Add regression cases for every evaluation finding with before/after commit expectations.
- Implement MDK, Android, iOS/macOS-via-ABI and TypeScript adapters pinned to explicit commits where feasible; mark undelivered adapters unsupported explicitly (never pass).

Phase 4 — Proofs and mutation:
- Replace bounded-only support for universal claims with inductive/TLAPS/Lean proof obligations aligned to model definitions; keep TLC/Apalache bounded exploration for counterexample search.
- Expand rule-level mutation to all normative domains; add property mutation/tamper checks.
- Ensure every active property has killed mutants and negative controls.

Phase 5 — CI/evaluation bundle:
- Wire fast required PR checks and full verification gate; publish hermetic evaluation bundle and generated report.
- Have an independent reviewer run from clean machine/offline and verify reproducibility before calling results externally complete.

## 13. Acceptance criteria and verification tests

The implementation is accepted only when all of the following are demonstrated by executable tests in the repository.

### 13.1 Reproducibility

- Clean checkout at a pinned commit on two independent machines/containers (or two different working directories/users) produces identical normalized report JSON, obligation/claim results and outcome counts, and exit status.
- verify_all.py --mode verify --offline succeeds with no network and fails if network is required.
- Dirty worktree and change of any hashed input fails verification or is explicitly marked non-reproducible.
- Changing hostname, timestamp, absolute path, log line ordering or temp directory does not change normalized result digest.
- Running with a missing tool, killed process, forced timeout, skipped check, truncated checker output or altered manifest fails closed.
- Tamper tests alter evidence, source hash, bounds record, result string, counterexample trace and toolchain digest; each is rejected.

### 13.2 Obligations and properties

- Every normative sentence obligation is extracted and has disposition mapped or uncovered with owner/blocker/expiry; uncovered is listed separately and never counted as assurance.
- Every active claim references existing property IDs and obligation IDs; property/claim validator passes and rejects dangling IDs, tautologies, static-only properties, trivial liveness and unsupported claims.
- Every active property has at least one killed rule mutant or approved non-mutation-testable justification; mutation admissibility tests pass.
- The known defect classes P-01..P-07 and M-01..M-14 are represented by property/mutant/ambiguity/regression cases where applicable, and each regression fails on the pre-fix implementation trace/model mutant and passes after a conforming behavior is supplied.

### 13.3 Models and oracle

- Convergence/inbound/retained/witness models generate histories rather than fixed scenario maps; multi-client schedules and adversarial arrivals are reachable.
- TLC/Apalache results report exact explored states, bounds and outcome; bounds reduction is documented with soundness note and cannot back universal claims.
- Universal claims have proof artifacts aligned with model definitions; bounded checks are labeled bounded.
- Reference oracle has no MDK dependency and passes independent known-answer tests; ambiguity variants produce explicit findings when they disagree.
- Conformance validator classifies match, implementation_deviance, model_gap, specification_ambiguity and contract violation; shrinking emits minimal trace.

### 13.4 Coverage of evaluation findings

- M-01 missing-parent/arrival-order divergence is reproduced by a model mutant and an implementation trace regression containing A0, B0, B1 in both arrival orders and production-ingest sequence.
- M-02 fork_epoch shared-prefix over-count is captured by a property/mutant boundary case with source_epoch != fork_epoch.
- M-03/M-04 stale/invalidated/deferred disposition differences are captured per-message and checked against chosen specification semantics and oracle independence.
- M-05 oracle fork_epoch/source_epoch expiry boundary is a dedicated conformance case where the two verdicts differ.
- M-06/M-07 lifecycle proposal shape (inline/by-reference/standalone) cases and M-08 observable Recovering state are in model/trace regressions.
- M-09 ReInit offer selection (leaf binding/new_extensions) and M-10 pre-/post-apply tip window and M-11 seeding timing and M-12 SelfRemove checks and M-13 Welcome origin are covered by model/property or draft-labeled tests.
- Agent tag/key/setting cases are covered in agents model and Android adapter tests.

### 13.5 CI and release

- Fast formal gate is a required check on spec and implementation PRs; full gate runs on release/schedule from clean checkout with hermetic environment.
- Release bundle contains all inputs, toolchain digest, commands, logs, counterexamples, regressions and generated report; independent re-execution reproduces the report.
- No self-attested manifest can satisfy an active claim without the independent validation step.

## 14. Non-claims and maintenance

- Implementation conformance is evidence that the implementation matches the specification model for the generated/specified corpus and trace subset; it is not a proof of the Rust/OpenMLS/storage/FFI implementation.
- Bounded model checking explores finite abstractions; it does not prove general protocol correctness outside the documented bounds/assumptions.
- Lean/Tamarin results carry explicit assumptions; computational/post-quantum security and metadata privacy remain outside scope unless separately specified and proved.
- Draft features remain labeled draft; their tests and models are not counted as active normative assurance.
- The obligation/property/claim catalogs, model mutants, ambiguity probes, conformance regressions and evidence reports are regenerated and maintained together; changing a normative clause or implementation behavior without updating them fails the verification gate.
- Review the hermetic toolchain and offline bundle at least every release and on toolchain security changes; toolchain digests are part of the release artifact.

## 15. Implementation command examples

All commands run from the repository root through the hermetic environment. The verifier must not require local host paths.

    # Full independent verification (read-only, offline)
    python3 scripts/verify_all.py --mode verify --baseline <commit> --offline

    # Verify a released evaluation bundle without source tree edits
    python3 scripts/verify_all.py --mode verify-evidence --bundle <bundle-dir> --offline

    # Generate a new evidence bundle deliberately
    python3 scripts/verify_all.py --mode write-evidence --baseline <commit> --out-dir <dir>

    # Run validator self-tests and tamper tests
    python3 scripts/verify_all.py --mode tamper-tests

    # Run ambiguity probes only
    python3 scripts/ambiguity_check.py --all --offline

    # Validate an implementation trace against the specification model
    python3 conformance/validate_trace.py --trace <trace.json> --model protocol/convergence.qnt

These commands are aliases over the same underlying orchestrator; all failures are reported with structured outcome, non-zero exit status and replay command.
