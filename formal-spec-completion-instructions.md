# Instructions: completing the formal verification of the Marmot specification

These instructions are for an agent working in this repository
(`marmot-verification`). They describe how to take the verification from its
current partial state to full, accountable coverage of the upstream Marmot
specification. Read the whole document before starting. Work through the
phases in order; each phase has an exit gate that must hold before the next
one starts.

## 1. Goal and definition of done

The upstream specification is prose. "Full verification" here means the
following, and nothing weaker:

1. Every normative obligation extracted from the pinned upstream specification
   has exactly one reviewed disposition: `verified`, `tested`, `inherited`, or
   `out-of-scope`. No obligation remains `uncovered` or merely `mapped`.
2. Every `verified` obligation is owned by at least one property whose evidence
   class is exhaustive bounded model checking or better. Random simulation
   alone does not qualify.
3. Every core safety property has an unbounded result: an inductive invariant
   checked by Apalache, or a proof in TLAPS or Lean.
4. Every security claim made by upstream is either proved in the symbolic
   model (Tamarin), or recorded as inherited from MLS (RFC 9420) with the
   exact cited result, or recorded as out of scope with a reason.
5. Every `tested` obligation is exercised by a conformance case that runs
   against at least one real implementation, not only the reference oracle.
6. `python3 scripts/verify_all.py --mode verify --baseline HEAD --offline --json`
   exits 0 from a clean committed tree with zero mismatches.

Done is when all six hold and are reported with numbers. If any cannot be
reached, say which and why; do not relabel a weaker result.

## 2. Starting state

Measured at the commit that introduced this file.

| Item | Value |
| --- | --- |
| Upstream | `https://github.com/marmot-protocol/marmot.git` |
| Pinned commit | `2f213a42850c67d60b731e7b6a6c2161bdc13956` (submodule `spec-source/`) |
| Obligations extracted | 1470 (946 normative, 524 in draft documents) |
| Obligations mapped to a property | 41, all `reviewed: false` |
| Properties | 43 in `spec/properties.yaml` |
| Mutants | 42 in `spec/mutant-targets.yaml`, 42 killed |
| Quint models | 16 in `protocol/`, 11 property modules in `properties/` |
| Evidence class | Bounded random simulation, 2000 samples x 20 steps, seeds 7, 11, 20261231, plus witness runs |
| Exhaustive or symbolic checking | None |
| Liveness checking | None active |
| Lean | `lean/Selector.lean`, `Confluence.lean`, `RetainedHistory.lean` |
| Tamarin | `security/tamarin/distributed_convergence_v0.spthy`, `reinit_keypackage_auth_v1.spthy`, `security/pairing/device_pairing_v1.spthy` |
| Conformance | 180 corpus cases, 35 negative controls, run against the oracle only |
| Registered falsified results | `P-CONV-DEPTH-01`, `P-CONV-PART-01`, `P-AMB-PAYLOAD-01`, `P-AMB-REINIT-01` |

Normative obligations per upstream document, with the number currently mapped:

| Document | Normative | Mapped |
| --- | ---: | ---: |
| `transports/nostr.md` | 129 | 0 |
| `app-components/README.md` | 71 | 5 |
| `features/agents-in-chats.md` | 59 | 0 |
| `protocol-core/member-departure.md` | 53 | 5 |
| `foundation/key-packages.md` | 50 | 0 |
| `protocol-core/convergence.md` | 46 | 14 |
| `protocol-core/durability.md` | 39 | 0 |
| `protocol-core/group-setup.md` | 39 | 0 |
| `principles.md` | 31 | 0 |
| `foundation/application-messages.md` | 29 | 1 |
| `foundation/canonical-encoding.md` | 27 | 2 |
| `app-components/agent-text-stream-quic-v1.md` | 26 | 0 |
| `features/encrypted-media.md` | 26 | 0 |
| `foundation/mls-protocol.md` | 23 | 0 |
| `protocol-core/joining.md` | 23 | 0 |
| `app-components/account-identity-proof-v2.md` | 22 | 0 |
| `app-components/nostr-routing-v1.md` | 21 | 0 |
| `protocol-core/group-state.md` | 19 | 0 |
| `app-components/account-devices-v1.md` | 18 | 1 |
| `protocol-core/inbound-processing.md` | 17 | 5 |
| `foundation/identity.md` | 15 | 0 |
| `app-components/group-encrypted-media-v2.md` | 14 | 0 |
| `foundation/authorization-proofs.md` | 13 | 0 |
| `app-components/group-blossom-image-v1.md` | 12 | 0 |
| `foundation/registries.md` | 12 | 0 |
| `protocol-core/retained-history.md` | 11 | 2 |
| `app-components/admin-policy-v1.md` | 10 | 4 |
| `app-components/group-avatar-url-v1.md` | 10 | 0 |
| `foundation/wire-envelopes.md` | 8 | 0 |
| `layout.md` | 8 | 0 |
| `protocol-core/publish-lifecycle.md` | 8 | 0 |
| `README.md` | 7 | 0 |
| `app-components/message-retention-v1.md` | 7 | 0 |
| `foundation/conformance.md` | 7 | 0 |
| `protocol-core/group-messaging.md` | 7 | 0 |
| `app-components/group-lifecycle-v1.md` | 6 | 2 |
| `app-components/group-profile-v1.md` | 6 | 0 |
| `foundation/errors.md` | 6 | 0 |
| `features/README.md` | 4 | 0 |
| `transports/README.md` | 4 | 0 |
| `foundation/README.md` | 2 | 0 |
| `protocol-core/README.md` | 1 | 0 |

Draft documents (524 obligations, never counted as assurance) include
`features/device-group.md`, `features/push-notifications.md`,
`protocol-core/reinit.md`, `features/account-sync.md`,
`features/group-reinit.md` and others listed with `status: draft` in
`spec/obligations.yaml`. Treat them in Phase 8.

Known defects carried in from the last audit, to fix in Phase 2:

- The reference oracle (`oracle/spec-ref/reference.py`) does not enter the
  retained canonical suffix as a candidate. The Quint model does.
- Claims `C-RETAINED` and `C-AGENTS` own no mapped obligation and are `draft`.
- Properties over components, reinit Welcome and payload id restate upstream
  decision tables instead of deriving the expected result independently.
- `protocol/mutants/*.qnt` and `claims/` target old model text and are not
  evidence.
- The offline guard covers Python processes only.
- `scripts/generate_spec_artifacts.py` uses the wall clock for `as_of` unless
  `--as-of` is passed.

Read `marmot-verification-reaudit.md` and the "Second-round remediation"
section of `audit-remediation.md` for the full history.

## 3. Rules that hold throughout

1. **Normative source.** The only normative source is
   `https://github.com/marmot-protocol/marmot.git` at the pinned commit, read
   from `spec-source/`. Do not use the fork `gsovereignty/marmot`. Do not
   treat `spec-source/ideas/` as normative.
2. **Do not modify `spec-source/` or the pin.** Check whether upstream has
   advanced and report it; advancing the pin is a separate task (Phase 9) that
   needs the maintainer's go-ahead.
3. **Offline.** Run every check with `--offline`. No network use during
   verification. Tools resolve from the bundle at `MARMOT_FORMAL_TOOLS`
   (fallback `../.formal-tools`) described by `toolchain-descriptor.json`:
   quint 0.35.1, JDK 21, apalache, tlc, lean, tamarin, maude, z3. If a tool is
   missing from the bundle, stop and report; do not download it.
4. **Fail closed.** A skipped, unsupported, inconclusive, timed-out or failed
   check is not a pass. Never weaken a gate, floor or bound to get a green
   run. If a floor must change (as the regression ledger floor did), change it
   in its own commit with the reason in the message.
5. **Cite the clause.** Every property, assumption and oracle rule cites the
   upstream path and line range it comes from. If you cannot cite it, it is an
   invented rule; remove it.
6. **Independence.** A property must not call the model's own decision
   function to compute the expected result. State it over recorded state, or
   over a separately written specification of the expected result.
7. **Non-vacuity and mutation for every property.** Each property module
   defines `val NV_<PREDICATE>`; `spec/properties.yaml` names it in
   `nonvacuity_predicate` (or `nonvacuity_predicates`). Each property has a
   mutant in `spec/mutant-targets.yaml` that it kills by a failed expectation
   (QNT508, QNT511 or QNT513), not by an evaluation error. A mutant's
   `replace` must not be empty.
8. **Honest labels.** Evidence classes, weakest to strongest: witness,
   bounded simulation, bounded exhaustive, inductive, proved. Record the class
   actually achieved. `proved-under-assumptions` is reserved for results from
   `lean` or `tlaps`.
9. **Findings are results.** When a property is falsified, first rule out a
   model error. If it stands, register it with `expected_outcome: falsified`,
   a `witness_run`, and a statement of what upstream text it rests on. Do not
   delete it and do not alter the model to hide it. Do not call it an upstream
   defect unless upstream has confirmed it.
10. **Generated files.** `spec/obligations.yaml`, `tla/generated/*.tla`,
    `conformance/` corpus and regression files, and `reports/coverage-report.md`
    are generated. Change the generator or its inputs, then regenerate; never
    hand-edit.
11. **Git.** Commit straight to `main`. No branches. Commit at the end of each
    work item with a message that says what changed and why. No tool or
    assistant attribution in commit messages. Do not push, force-push or
    rewrite pushed history without asking.
12. **Do not delete** evidence bundles, archives, snapshots, indexes or scan
    results. Retire stale source by superseding it with a banner or by moving
    it under an explicit decision record in `decisions/`.

## 4. Commands

Fast loop, per model:

```bash
quint typecheck properties/<area>_properties.qnt
quint test --match '<RunName>' properties/<area>_properties.qnt
quint run --backend typescript --max-samples 2000 --max-steps 20 --seed 7 \
  --invariant '<PREDICATE>' properties/<area>_properties.qnt
```

Validators, run after any registry or model change:

```bash
python3 scripts/generate_spec_artifacts.py --check
python3 scripts/generate_registries.py
python3 scripts/property_checks.py --json
python3 scripts/validate_bounds.py
python3 scripts/model_typecheck.py
python3 scripts/generate_tla.py --check
python3 scripts/generate_regressions.py
python3 scripts/generate_scenarios.py
python3 scripts/ambiguity_check.py --all --offline
python3 scripts/mutation_gate.py
python3 scripts/invariant_checks.py
python3 scripts/coverage_report.py
```

Full gate, from a clean committed tree:

```bash
python3 scripts/verify_all.py --mode verify --baseline HEAD --offline --json
python3 scripts/verify_all.py --mode write-evidence --baseline HEAD --offline --out-dir <dir outside repo>
python3 scripts/verify_all.py --mode verify-evidence --bundle <dir> --offline --json
python3 scripts/verify_all.py --mode tamper-tests --json
```

`verify_all.py` refuses a dirty tree. `invariant_checks.py` takes about nine
minutes at current size and will grow; run it in the background.

## 5. Phase 1: triage every obligation

Purpose: fix the denominator and decide, per obligation, what kind of evidence
is owed.

1. Extend the registry schema. In `scripts/spec_registry.py`,
   `scripts/generate_spec_artifacts.py` and the validators, replace the
   two-value `disposition` (`uncovered`, `mapped`) with:
   - `verified`: owned by one or more formal properties.
   - `tested`: owned by one or more conformance cases; not formalizable as a
     state or trace property (byte layouts, field encodings, interoperability).
   - `inherited`: discharged by a cited external result (for example an
     RFC 9420 section or a published MLS proof). Requires `inherited_from`.
   - `out-of-scope`: not checkable by this project (advice to implementers,
     user interface, operational guidance, document-structure rules).
     Requires `reason`.
   - `uncovered`: none of the above yet. The target count is zero.
   Add `triage_class` (`state-machine`, `crypto`, `encoding`, `interop`,
   `advisory`, `meta`), `reviewed` (boolean), `reviewer`, and `reviewed_at`.
   Bump `schema_version` and update `validate_evidence.py`, `report.py` and
   `coverage_report.py` to count the new dispositions.
2. Put triage decisions in a hand-maintained input file,
   `spec/obligations-triage.yaml`, keyed by `obligation_id`
   (`<path>#<anchor>@L<a>-L<b>/<n>`) and bound to `sentence_sha256` so a
   decision goes stale when the upstream sentence changes. The generator
   merges it into `spec/obligations.yaml`. Keep `spec/obligations-review.yaml`
   as the phrase-rule mapping until every obligation has an explicit triage
   record, then retire it.
3. Triage all 946 normative obligations, one upstream document at a time, in
   this order: `protocol-core/`, `foundation/`, `app-components/`,
   `features/`, `transports/`, then top-level files. For each obligation read
   the sentence in context in `spec-source/`, not only the extracted text.
4. Check the extractor while you go. It counts uppercase BCP-14 keywords only.
   Where a requirement is expressed without a keyword (a table row, a
   numbered algorithm step, "is rejected", "is invalid"), record it as an
   extractor gap in `decisions/` and extend the extractor so the obligation
   exists. Rerun `generate_spec_artifacts.py` and continue.
5. Re-examine the 41 existing mappings. For each, read the property statement
   against the sentence and either confirm it (`reviewed: true` only when a
   human maintainer signs off; an agent sets `reviewed: false` with
   `agent_checked: true`) or remove it.

Exit gate: every normative obligation has a triage record; counts per
disposition and per `triage_class` are in `reports/coverage-report.md`; the
validators pass; the number of `verified`-class obligations is known and
stated. Report that number to the maintainer before Phase 3, since it sizes
the rest of the work.

## 6. Phase 2: repair known fidelity defects

1. **Oracle canonical suffix.** In `oracle/spec-ref/reference.py`, enter the
   retained canonical suffix as a candidate in every convergence pass, per
   `protocol-core/convergence.md`. Add known-answer tests in
   `test_known_answers.py` that cite upstream lines, including one where the
   canonical suffix wins and one where it loses. Keep
   `independent_checker.py` independent: it must not import selection logic
   from `reference.py`.
2. **Oracle and model agreement.** Add a differential check: generate traces
   from the Quint convergence model (`quint run --out-itf`), replay them
   through the oracle, and fail on any disagreement in selected chain or
   disposition. Wire it into `verify_all.py` as a new check id.
3. **Table-restating properties.** For components, reinit Welcome and payload
   id, rewrite each property so the expected result comes from a statement of
   the requirement, not from a copy of the model's table. Where upstream
   itself defines the behaviour by a table, keep the table in one place under
   `properties/` with the citation, and have the model compute its result by
   other means.
4. **Claims without obligations.** After Phase 1, attach `C-RETAINED` and
   `C-AGENTS` to their real obligations and restore them to `active` only once
   they own reviewed ones.
5. **Stale artifacts.** Mark `protocol/mutants/*.qnt` and `claims/` as
   superseded with a banner and a `decisions/` record, and make sure no script
   on the `verify_all.py` path reads them.
6. **Determinism.** Make `generate_spec_artifacts.py` derive `as_of` from the
   baseline commit date, not the wall clock.
7. **Offline guard.** Extend the guard so that node, java, lean and tamarin
   subprocesses also run with network access denied, or record plainly in the
   evidence that the guard is advisory for those tools.

Exit gate: full `verify_all.py` verify run is green; mutation gate still kills
every mutant; the new oracle-versus-model differential check passes.

## 7. Phase 3: complete the models

Work from the Phase 1 list of `verified`-class obligations, grouped by
upstream document. Do the areas in this order, since later ones depend on
earlier state:

1. `protocol-core/group-state.md`, `group-setup.md` (new models; currently no
   coverage). Group identity, epoch, membership, admin set, required
   components.
2. `foundation/key-packages.md`, `foundation/identity.md`,
   `foundation/authorization-proofs.md` (extend `protocol/keypackages.qnt`,
   `identity.qnt`, `authz.qnt`).
3. `protocol-core/joining.md` and Welcome handling (extend
   `protocol/welcome.qnt`).
4. `protocol-core/publish-lifecycle.md`, `durability.md`, `group-messaging.md`
   (extend `protocol/publication.qnt`; add a durability model with crash and
   restart actions).
5. `protocol-core/inbound-processing.md`, `foundation/errors.md` (extend
   `protocol/inbound.qnt`; every rejection category and terminal state).
6. `protocol-core/member-departure.md` (extend `lifecycle.qnt`).
7. `protocol-core/convergence.md` remaining 32 obligations and
   `retained-history.md`.
8. `foundation/application-messages.md`, `canonical-encoding.md`,
   `wire-envelopes.md`, `registries.md` (those parts triaged `verified`;
   byte-level parts go to Phase 6).
9. `app-components/*` (extend `components.qnt`; one sub-model per component
   with state: admin-policy, group-lifecycle, account-devices,
   message-retention, account-identity-proof-v2, nostr-routing).
10. `features/agents-in-chats.md`, `features/encrypted-media.md`
    (extend `agents.qnt`; new media model).
11. `transports/nostr.md` (new model of relay delivery: loss, duplication,
    reordering, redundant relays; most byte-level rules go to Phase 6).

Procedure for each obligation or small group of related obligations:

1. Read the upstream text and its surrounding section. Write down the state
   it constrains and the actions that can change that state.
2. Extend the model in `protocol/<area>.qnt`. Every action must be reachable
   from `step`. Every constant bound must be declared in
   `tla/cfg/bounds.yaml` and must satisfy `validate_bounds.py` (at least 1000
   samples, 15 steps, 3 seeds; per-model bounds equal `invariant_defaults`).
   Model nondeterminism that upstream leaves open (delivery order, timing,
   crashes, adversarial senders) rather than fixing one schedule.
3. Write the property in `properties/<area>_properties.qnt` as
   `val P_<AREA>_<NAME>_<NN>`, with helpers written independently of the
   model's own.
4. Write `val NV_P_<...>` that is true exactly when the property's antecedent
   has been exercised in a non-trivial way.
5. Write a witness run `PropertyWitness_P_<...>` that drives the model through
   the interesting case, and for an expected-falsified property a
   `Finding_P_<...>` run.
6. Add the entry to `spec/properties.yaml` with `owning_obligation_ids`,
   `formal_predicate`, `nonvacuity_predicate`, `witness_run`,
   `expected_outcome`, `quantifiers`, `assumptions`, `negative_control`,
   `checker`, `bounds_and_abstraction` (with a `soundness_note` stating what
   the abstraction drops), `status`, `owner`, `reviewer`.
7. Add a mutant to `spec/mutant-targets.yaml`: a single realistic fault in the
   model (dropped check, off-by-one bound, swapped comparison) that this
   property must kill.
8. Add any new assumption to `spec/assumptions.yaml` with its upstream
   citation. An assumption that upstream does not state is a finding; record
   it in `spec/ambiguities.yaml`.
9. Record the triage decision as `verified` with the property id.
10. Run the fast loop, then the validators, then `mutation_gate.py`. Commit.

Where upstream is ambiguous or two clauses conflict, model both readings
behind a constant, add an entry to `spec/ambiguities.yaml` with both citations
and a probe property per reading, and carry on. Do not pick a reading
silently.

Abstractions that are acceptable, provided the `soundness_note` says so:
cryptographic values as opaque symbols, digests as distinct integers, small
finite sets of clients and epochs, MLS tree operations as atomic steps.
Abstractions that are not acceptable: removing an adversary action upstream
allows, fixing a delivery order, bounding a quantity below the smallest value
at which the upstream rule changes behaviour (for example a rewind bound
smaller than the model's longest fork).

Exit gate: every `verified`-class obligation has a property that passes (or is
registered falsified) under simulation with its non-vacuity predicate reached
on all three seeds; mutation gate kills every mutant; no property lacks an
owning obligation unless it is labelled an observation.

## 8. Phase 4: raise the evidence class

Simulation finds bugs; it proves nothing. Raise each property as far as it
will go.

1. **Bounded exhaustive.** Restore a live model-checking path.
   `scripts/modelcheck_checks.py` is retired; write a new check in the
   `verify_all.py` path (do not revive the retired script) that runs, for each
   property, either `quint verify` (Apalache) on the Quint source or TLC and
   Apalache on `tla/generated/<model>.tla` with configs under `tla/cfg/`.
   Record per property: tool, version, bound (steps, constants), result, and
   wall time. A timeout or out-of-memory result is `inconclusive`, which is
   not a pass; reduce constants and record the smaller bound honestly rather
   than dropping the check.
2. **Type and drift.** `generate_tla.py --check` must stay green so the TLA+
   that is checked is the TLA+ generated from the Quint that is reviewed.
3. **Inductive invariants.** For each core safety property (list below),
   write an inductive invariant `Inv_<...>` in the property module such that
   `init => Inv`, `Inv and step => Inv'`, and `Inv => P`. Check all three with
   Apalache (`--inv` with `--init` set to the invariant for the step case).
   Core set, at minimum:
   - convergence agreement, ordering, parent and fork consistency;
   - epoch monotonicity and no rollback past the retained anchor;
   - authorization: no state change without a valid proof by an authorized
     actor;
   - removed members cannot re-enter without an authorized add;
   - inbound processing reaches exactly one terminal disposition per message;
   - retained-history bounds;
   - reinit: old-group closure and PSK handling.
4. **Proof for the unbounded cases that model checking cannot reach.** Extend
   the Lean development (`lean/`) or add TLAPS proofs for properties that
   quantify over unbounded sets (any number of clients, any chain length).
   The existing `Selector.lean` and `Confluence.lean` are the starting point
   for convergence. Each proved theorem names the property id it discharges
   and the assumptions it uses; `run_lean_checks.py` must check it, and
   `report.py` then reports it as `proved-under-assumptions`.
5. **Liveness.** Write temporal properties in `tla/properties/` (the existing
   `ConvergenceLiveness.tla` and `PublicationLiveness.tla` are stubs to
   complete): eventual convergence after quiescence under fair delivery;
   eventual terminal state for every publication; eventual processing of
   every deliverable inbound message. State the fairness assumption
   explicitly and check each property both with fairness (expected to hold)
   and without (expected to fail, as a non-vacuity control). Check with TLC.
6. Update `spec/properties.yaml` `quantifiers.scope` and `checker` for each
   property to the class actually achieved, and update `property_checks.py`
   and `validate_evidence.py` so a claimed class without matching tool
   evidence fails.

Exit gate: every `verified` property is at least bounded-exhaustive; every
core safety property is inductive or proved; liveness properties are checked
with and without fairness; `report.py` shows the class per property and no
property is reported above the class its evidence supports.

## 9. Phase 5: security properties

1. List every security claim upstream makes. Sources:
   `spec-source/security-considerations.md` (excluded from obligation
   extraction as non-normative, but it is where the claims are),
   `foundation/mls-protocol.md`, `foundation/key-packages.md`,
   `foundation/identity.md`, `foundation/authorization-proofs.md`,
   `protocol-core/joining.md`, `protocol-core/reinit.md`,
   `features/device-pairing.md`, `features/encrypted-media.md`,
   `features/agents-in-chats.md`, `transports/nostr.md`. Record each in
   `spec/claims.yaml` as a security claim with its citation.
2. Read `security/attacker-and-idealizations.md` and update it so the
   attacker model matches what upstream states (network attacker, compromised
   relay, compromised member, compromised device, removed member).
3. For each claim choose one of:
   - **Prove in Tamarin.** Extend the theories under `security/tamarin/` or
     add new ones. Each lemma needs a matching executability (`exists-trace`)
     lemma so it is not vacuous, and a mutant theory under
     `security/tamarin/mutants/` that breaks it.
     `run_tamarin_checks.py` and `run_tamarin_mutation_controls.py` must check
     both, and they must be brought into the `verify_all.py` path so the
     results count.
   - **Inherit from MLS.** Cite the RFC 9420 section or published analysis,
     and add a property or test showing Marmot uses MLS within the conditions
     that result requires (for example, that key packages are single-use
     where the result assumes it).
   - **Out of scope.** Computational security, post-quantum security and
     metadata privacy stay out of scope unless separately specified; say so
     per claim.
4. Minimum set of lemmas: authentication of group messages to a current
   member; confidentiality of application messages against a non-member;
   forward secrecy and post-compromise security to the extent Marmot's use of
   MLS preserves them; Welcome confidentiality and binding to the intended
   joiner; key-package authenticity and non-reuse; reinit PSK secrecy and
   binding of the new group to the old; device pairing authentication and
   secrecy; authorization-proof unforgeability; agent delegation cannot exceed
   the delegator's rights.

Exit gate: every security claim has a disposition; every Tamarin lemma has an
executability lemma and a killing mutant; Tamarin checks run inside
`verify_all.py` and pass.

## 10. Phase 6: conformance against a real implementation

1. Turn every `tested` obligation from Phase 1 into one or more cases in the
   conformance corpus through the generators under `conformance/generators/`
   (do not hand-write corpus files). Each case cites its obligation id. Add a
   negative control per case family in `conformance/negative_controls.yaml`.
2. For encoding and wire-format obligations, add codec vectors
   (`conformance/codec_vectors_test.py`) derived from the upstream text and
   any vectors upstream publishes, not from the oracle's output.
3. Add model-based tests: export traces from the Quint models
   (`quint run --out-itf`), convert them with the scenario mapping in
   `conformance/scenario-ir-mapping.md`, and replay them.
4. Run the corpus against a real Marmot implementation through an adapter
   under `conformance/adapters/`, following `conformance/adapter-contract.md`.
   `reports/MDK-adapter-report.md` and `reports/second-adapter-report.md`
   describe earlier adapter work; check whether those adapters still build
   against the pinned spec. Obtaining or building an implementation needs the
   maintainer's decision: ask which implementation and version to target
   before starting, and do not fetch one from the network on your own.
5. Record every divergence between implementation and oracle. Decide per
   divergence whether the oracle, the implementation or the spec is at fault,
   citing upstream text. Oracle faults are fixed here; the others are
   reported.

Exit gate: every `tested` obligation has a case; the corpus passes against the
oracle; results against at least one real implementation are recorded, with
each divergence explained. If no implementation is available, this gate is
not met; say so.

## 11. Phase 7: findings and upstream questions

1. For each registered falsified result and each entry in
   `spec/ambiguities.yaml`, write a short self-contained note under
   `reports/`: the upstream clauses involved with line numbers, the minimal
   scenario, the trace, the readings under which it does and does not occur,
   and a suggested clarification. Current items: `P-CONV-PART-01`
   (`protocol-core/convergence.md` L139-142 against L265-279),
   `P-CONV-DEPTH-01` (L153-155, a documented non-guarantee), `P-AMB-PAYLOAD-01`,
   `P-AMB-REINIT-01`.
2. Do not open issues or pull requests upstream, and do not send these notes
   anywhere. Give them to the maintainer, who decides what is raised.
3. When upstream answers, encode the answer as the selected reading, keep the
   other reading's probe as a regression, and update the entry.

## 12. Phase 8: draft documents

The 524 obligations in draft documents are not counted. For each draft
document, check at the pin whether it is still draft. If it has become
normative, it re-enters Phase 1. If it is still draft, model it only when the
maintainer asks; keep such models and properties labelled `status: draft` so
they never count as assurance.

## 13. Phase 9: keeping it true

1. **Pin advance.** With the maintainer's go-ahead only. Follow the pin-change
   policy in `README.md`: review the upstream diff, stage the new gitlink,
   run `python3 scripts/generate_spec_artifacts.py`, then
   `python3 scripts/affected_claims.py --check --base <base-ref> --json`.
   Every obligation whose `sentence_sha256` changed loses its triage record
   and goes back through Phases 1 to 6. Then run the full gate.
2. **Continuous integration.** The deep workflow pins macOS tool hashes. Add
   a Linux toolchain manifest so the full gate reproduces on a second
   platform, and compare evidence digests across the two.
3. **Release.** Build and check the release bundle with
   `scripts/release_bundle.py`. It is currently unsigned; signing needs the
   maintainer's key and is theirs to do.
4. **Independent review.** Every mapping and every model needs sign-off from
   a person other than its author before `reviewed: true` is set. Prepare a
   review packet per upstream document: the obligations, their dispositions,
   the properties with their statements side by side with the cited
   sentences, and the evidence class of each.

## 14. Reporting

At the end of each phase, and at least once per working session, report:

- obligations by disposition (`verified`, `tested`, `inherited`,
  `out-of-scope`, `uncovered`), in total and per upstream document;
- properties by evidence class;
- mutants total and killed;
- security claims by disposition;
- the result of the last full `verify_all.py` run: checks, passed, expected
  falsified, failed, mismatches, and the report digest;
- new findings and ambiguities;
- anything skipped, inconclusive or not rerun, named explicitly.

Keep `audit-remediation.md` as the running ledger: append a dated section per
phase stating what changed and what remains not done.

## 15. When to stop and ask

Stop and ask the maintainer before:

- advancing or repointing the `spec-source/` pin;
- lowering any gate, floor or bound;
- obtaining an implementation, a tool, or anything else from the network;
- contacting upstream or publishing any finding;
- pushing to a remote;
- deleting evidence, archives or other retained data;
- marking any mapping `reviewed: true`.

Otherwise proceed. An obstacle such as a failing check, a timeout or an
unclear clause is work to do, not a reason to stop: diagnose it, record it,
and continue with whatever does not depend on it.

## 16. Limits that remain when all of this is done

State these in every final report, since the work does not remove them:

- The models are an interpretation of prose. Review reduces the risk of a
  wrong reading; it does not remove it.
- Bounded results hold within their bounds. Only inductive invariants and
  proofs are unbounded.
- Symbolic security proofs assume perfect cryptography. They say nothing
  about computational security, side channels or implementation bugs.
- Inherited MLS results hold only under the conditions of the cited analyses.
- Conformance results hold for the implementation versions tested.
- Out-of-scope obligations are unverified by definition; the count is part of
  the result.
