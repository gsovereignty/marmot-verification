# Marmot formal verification: independent audit

Target: `gsovereignty/marmot-verification` at `79153c60fc43fd6b9cb632cfa87742a6fcb8eaf3`
Upstream: `marmot-protocol/marmot` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`
Audit dates: 2026-12-30 to 2026-12-31, macOS arm64, fresh clone.

Path convention: formal-repo paths are relative to the repo root; upstream paths are relative to `spec-source/`.

## 1. Verdict

**The pipeline is green and reproducible. The assurance it reports is not supported by what the checks actually do, and the formal spec is only partly faithful to upstream.**

- Every command in the requested suite exits 0. Outcomes match expectations: 63 checks, 53 passed, 10 falsified, 0 mismatches. Evidence digests reproduce across two independent runs.
- Provenance and pins are correct and the tree stayed clean.
- However, a "passed" property means one hand-written trace satisfied the predicate at its final state. No registered property is model-checked.
- TLC, Apalache and liveness run on committed TLA+ that is a different model from the current Quint source for 8 of 12 models. No registered property predicate appears in any TLA+ file.
- Three properties reported "passed" are violated on their own model's step relation when simulated (section 5.1).
- 1007 of 1229 extracted upstream obligations are uncovered (588 normative). The 222 "mapped" are assigned by keyword regex.
- Several model rules contradict upstream text (section 6).
- "Implementation conformance" is the repo's reference oracle validating its own output. No implementation was exercised.

Treat the 11 claims the generated assurance case marks "Counts as assurance: True" as unverified.

## 2. Scope: executed and not executed

| Item | Status |
|---|---|
| Fresh clone, submodule init, pin checks | Executed |
| 13-command check suite | Executed, all exit 0 |
| write-evidence, verify-evidence, tamper-tests, release bundle build and check | Executed, all exit 0 |
| `modelcheck_checks.py` tlc / apalache / liveness | Executed, all passed |
| `mutation_gate.py` | Executed, 44/44 killed |
| `quint run --invariant` on all 42 Quint predicates (my addition, not part of the repo pipeline) | Executed, 3000 samples x 15 steps, seed 7 |
| Model, property, oracle, conformance, security, pipeline source review against upstream | Done by reading; key citations re-read by me |
| Lean proofs | **Blocked**: `run_lean_checks.py` needs gitignored `toolchain.lock` |
| Tamarin proofs and mutation controls | **Blocked**: same missing `toolchain.lock`; `run_tamarin_checks.py` also rejects `--json` |
| Release bundle re-execution | **Not executed**: `release_bundle.py --check` reports `reexecuted: false` |
| MDK / Rust / OpenMLS / Android / iOS / TypeScript behaviour | **Not verifiable**: no implementation source or adapter in the repo |
| Network isolation | **Not enforced**: `--offline` is parsed but never read (section 7) |

Paths: evidence and logs were written under the session scratch directory rather than `/tmp`.

## 3. Provenance

| Check | Result |
|---|---|
| Repo HEAD | `79153c60fc43fd6b9cb632cfa87742a6fcb8eaf3` |
| `.gitmodules` URL | `https://github.com/marmot-protocol/marmot.git` |
| `spec-source` gitlink (`git ls-tree`) | `2f213a42850c67d60b731e7b6a6c2161bdc13956` |
| `spec-source` checked-out HEAD | same |
| `README.md:10` pinned commit | same |
| `spec/obligations.yaml:7` `pinned_commit` | same |
| `spec-source` status | clean |
| Repo status after all runs (including ignored files) | clean, 0 lines |
| Upstream `master` via `git ls-remote` | `2f213a42…`, not advanced beyond the pin |
| `hermetic.py --json` | `ok: true`, environment `marmot-formal-hermetic-v2` |

Tool versions observed: Python 3.15.2, PyYAML 6.0.4, Node v26.5.0, Quint 0.35.1 (from the bundle), Apalache 0.62.4, JDK 21.

## 4. Commands and results

All run with `MARMOT_FORMAL_TOOLS=/Volumes/SSD/git/marmot/.formal-tools`.

| # | Command | Exit | Result |
|---|---|---|---|
| 1 | `generate_spec_artifacts.py --check` | 0 | total 1229, mapped 222, uncovered 1007, normative 779, draft 450 |
| 2 | `generate_sbom.py --check --json` | 0 | 10 components |
| 3 | `hermetic.py --json` | 0 | ok, no errors |
| 4 | `property_checks.py --self-test` | 0 | all self-tests PASS |
| 5 | `property_checks.py --json` | 0 | 49 properties (45 active), 15 claims (12 active), 44 mutants, 6 ambiguities; 1 INFO warning on P-CONV-PART-01 |
| 6 | `validate_bounds.py --json` | 0 | 14 models, 42 mapped properties; convergence Apalache length reduced 10 to 3 |
| 7 | `model_typecheck.py --json` | 0 | 25 modules passed, 0 timeouts |
| 8 | `generate_scenarios.py --check --json` | 0 | 122 cases, corpus digest `9da23ee2…217b279b` |
| 9 | `generate_regressions.py --check --json` | 0 | 25 regressions, 18 trace pairs, 28 negative controls |
| 10 | `ambiguity_check.py --all --offline --json` | 0 | 6 probes x 200 cases, all 6 differ (27, 116, 100, 124, 127, 133 differing cases) |
| 11 | `oracle/spec-ref/test_known_answers.py` | 0 | 10 KATs ok |
| 12 | `conformance/run_conformance_tests.py --json` | 0 | 1 of 5 adapters supported; classifications: matched 140, implementation_deviance 58, adapter_contract_violation 6, model_gap 1, specification_ambiguity 1 |
| 13 | `verify_all.py --mode verify --baseline HEAD --offline --json` | 0 | 63 checks: 53 passed, 10 falsified, 0 mismatches (340 s) |
| 14 | `verify_all.py --mode write-evidence …` | 0 | same outcomes (335 s) |
| 15 | `verify_all.py --mode verify-evidence …` | 0 | ok, report digest matches (329 s) |
| 16 | `verify_all.py --mode tamper-tests --json` | 0 | 32 of 32 tests ok |
| 17 | `release_bundle.py … --baseline HEAD --json` | 0 | 861 files, files digest `84e288f7…febb68dd` |
| 18 | `release_bundle.py --check …` | 0 | ok, `reexecuted: false` |
| 19 | `modelcheck_checks.py --checker tlc` | 0 | 12 models passed, queues empty |
| 20 | `modelcheck_checks.py --checker apalache` | 0 | 12 models passed; length 10, convergence length 3 |
| 21 | `modelcheck_checks.py --checker liveness` | 0 | 2 models passed (fair satisfied, unfair violated) |
| 22 | `mutation_gate.py --json` | 0 | 44 of 44 killed, 42 baseline witnesses |
| 23 | `run_lean_checks.py --json` | 1 | traceback: `toolchain.lock` missing |
| 24 | `run_tamarin_checks.py --json` | 2 | `unrecognized arguments: --json` |
| 25 | `run_tamarin_mutation_controls.py --json` | 1 | traceback: `toolchain.lock` missing |

No timeouts, skips or truncated outputs in commands 1 to 22.

**Falsified (all expected):** P-AMB-FORK-01, P-AMB-LOSING-01, P-AMB-PAYLOAD-01, P-AMB-REINIT-01, P-AMB-TIP-01, P-AMB-WITNESS-01, P-CONV-DEPTH-01, P-CONV-PART-01, P-PAY-AGREE-01, P-WIT-POSTFORK-01.

**Digests (identical in the verify and write-evidence runs):**

| Digest | Value |
|---|---|
| report | `b96d815cb24a28183008dcc9e2ba912b9575aa62eba16a6dfa8a9827632fa368` |
| bundle manifest | `ba75d65be8f356e30f7c587ffc4800a8228e56592a6e5d6c7eceeff0420c55df` |
| inputs | `a6f764570418312c0f9d6b5706f429cbb277a923dcca94201e958a80419034cf` |
| toolchain | `715fe869a339ed1d82e41e59d37b1fb650d378ac7b05aa388a636f62f48dbddb` |
| spec tree | `b99d788b10ddcac5ea991bc9c7012e658eb45f4a4d37cf01dbbb03d931b7ab78` |

**TLC explored states (on the committed TLA+, see 5.2):**

| Model | Distinct | Generated | Depth |
|---|---|---|---|
| convergence | 61163 | 173087 | 31 |
| inbound | 2888 | 19565 | 12 |
| app_witness | 2077 | 6564 | 19 |
| lifecycle | 294 | 1164 | 10 |
| retained_history | 289 | 1767 | 9 |
| publication | 167 | 564 | 15 |
| components | 91 | 410 | 7 |
| keypackages | 65 | 271 | 9 |
| welcome | 60 | 150 | 9 |
| authz | 32 | 71 | 6 |
| reinit | 30 | 80 | 7 |
| identity | 27 | 125 | 5 |

## 5. What the checks actually establish

### 5.1 A "passed" property is one scripted trace (critical)

- `scripts/verify_all.py:199-201` runs `quint test <property_module> --match ^<witness_run>$ --seed 1 --backend typescript` for every `checker: quint` property. `scripts/mutation_gate.py:60` does the same.
- Each witness is `init.then(...).expect(P)`: the predicate is evaluated once, at the end of one hand-chosen trace. Example: `properties/convergence_properties.qnt:207-215`.
- No script calls `quint run` or `quint verify`.
- `spec/properties.yaml` still declares `quantifiers.scope: bounded` with soundness notes describing bounded exploration that does not happen.
- `scripts/report.py:44-55` labels all 42 as `model-checked-bounded`, and the generated assurance case shows 10 Quint-backed claims as "Counts as assurance: True".

**My independent test.** I ran every `P_*` predicate as an invariant under each model's own `step` relation (`quint run --invariant`, 3000 samples, 15 steps, seed 7):

| Predicate | Pipeline says | Simulation says |
|---|---|---|
| `P_COMP_DET_01` | passed | **violated** |
| `P_PAY_CANON_01` | passed | **violated** |
| `P_CONV_LIVE_01` | passed | **violated** |
| `P_CONV_DEPTH_01`, `P_CONV_PART_01`, `P_PAY_AGREE_01` | falsified | violated (consistent) |
| `P_WIT_POSTFORK_01` | falsified | no violation found |
| remaining 35 | passed | no violation found |

"No violation found" is weak here: several step relations cannot reach the interesting states (app_witness has no enabled action from `init`; retained_history only advances the tip; convergence `step` never creates commits). Review also identified further predicates that are not invariants once unreachable actions are included (`P_WIT_WINDOW_01`, `P_CONV_SOURCE_EPOCH_01`, `P_RET_RECLASS_01`, `P_RET_APPWIN_01`, `P_REINIT_DEADLINE_01`, `P_REINIT_WELCOME_01`); those were derived by reading, not run.

### 5.2 TLC, Apalache and liveness check a different model (critical)

- `tla/generated/README.md:3` says each file is compiled from `protocol/<model>.qnt` and that fresh compilation is part of the pipeline. `scripts/modelcheck_checks.py:149-158` copies the committed file; nothing recompiles or diffs it.
- I confirmed: `AllInvariants` is present in all 12 `tla/generated/*.tla` but in only 4 of the `protocol/*.qnt` sources (identity, keypackages, publication, welcome). Those 4 have `property_ids: []` in `tla/cfg/bounds.yaml`.
- For the other 8 (app_witness, authz, components, convergence, inbound, lifecycle, reinit, retained_history) the TLA+ has different variables and actions. Example: `tla/generated/convergence.tla` is single-client with scalar variables; `protocol/convergence.qnt:33` has one record `var s` and two clients.
- No `P_CONV`, `P_WIT`, `P_RET`, `P_INB`, `P_AUTHZ`, `P_LIFE`, `P_COMP` or `P_REINIT` predicate appears in any `.tla`.
- The checked convergence TLA+ contains a tautology, which I read directly at `tla/generated/convergence.tla:618-620`: `dispositionOf(b, admittedA) = dispositionOf(b, admittedA)`.
- Payload and agents have no TLA+ at all (`tla/cfg/bounds.yaml:273,293`).

So the state counts in section 4 are real, but they are evidence about legacy models, not about the models the 42 registered properties are bound to.

### 5.3 Bounds

- Convergence Apalache length is reduced from 10 to 3 (`tla/cfg/bounds.yaml:107-112`). The legacy model needs at least four steps (startPass, tick, cutoff, resolve) before its resolution invariants are non-vacuous. The soundness note does not say this.
- Declared constants (`clients: 2`, `branchDepthBound: 4`) do not describe the single-client TLA+ actually checked, and `validate_bounds.py` does not cross-check them.

### 5.4 Liveness

- `P_CONV_LIVE_01` (`properties/convergence_properties.qnt:184-187`) has no temporal operator and is checked on a four-action run. It is violated in simulation.
- `CHECK-LIVENESS` runs `EventuallyCutoff` / `EventuallyApplied` on the legacy single-client model.
- Claim C-CONV-LIVENESS rests on these.

### 5.5 Mutation gate

- 44 hand-written text patches, one per Quint property plus two extra. Each is run only against its own property's single witness.
- Gate requires killed equals total, so there is no survivor or equivalent-mutant accounting.
- `scripts/mutation_gate.py:138-147`: a mutant that fails to parse or typecheck counts as killed.
- For the four expected-falsified properties the "mutant" repairs the model so the finding stops reproducing.

### 5.6 Evidence bundle

- Self-consistent SHA-256 only; no signature. Anyone can recompute a consistent rewrite.
- The only defence is re-execution, which `release_bundle.py --check` does not do by default (`reexecuted: false` in my run).
- Tamper tests (32) run on a synthetic bundle; none covers a fully consistent rewrite of a real bundle.
- Checker stdout is line-sorted before hashing; raw TLC and Apalache logs are not kept.

## 6. Fidelity findings: model versus upstream

Severity reflects impact on the correctness of active claims.

### High

| # | Defect | Formal repo | Upstream clause |
|---|---|---|---|
| H1 | Unknown component ids fail closed; upstream says opaque-accept while unrequired and gives a conformance case accepting unrequired `0xf301` | `protocol/components.qnt:38`; `properties/components_properties.qnt:19-22` | `app-components/README.md:334`, `:391-392` |
| H2 | Signature failure given `Invalidated`; auth failures stored as dispositions | `protocol/inbound.qnt:40-41` | `foundation/errors.md:60-61`, `:67-68`: both receive no convergence disposition; `:43` reserves `invalidated` |
| H3 | Reference oracle marks losing-branch commits `invalidated` | `oracle/spec-ref/reference.py:279-280` | `protocol-core/convergence.md:392-393`: deferred, then stale |
| H4 | Oracle maps signature failure to `authorization_failed` | `oracle/spec-ref/reference.py:271-272` | `foundation/errors.md:57-61` |
| H5 | Authorization evaluated against sets carried in the commit, not state | `protocol/authz.qnt:57-58` | `app-components/README.md:294-296`: evaluated against candidate parent state |
| H6 | `P_CONV_FORK_01` is a tautology: both fields assigned from one input | `properties/convergence_properties.qnt:126-130`; `protocol/convergence.qnt:107,227,238` | `protocol-core/convergence.md:236` |
| H7 | `P_CONV_AGREE_01` compares one pure function with itself; the "frozen" batch holds ids only | `properties/convergence_properties.qnt:101-106` | `protocol-core/convergence.md:113-114`, `:16-18` |
| H8 | Canonical suffix is never a candidate; raw depth compared across different fork epochs | `protocol/convergence.qnt:148-158`, `:109` | `protocol-core/convergence.md:166-167` |
| H9 | `P_COMP_DET_01` checks an invented duplicate-update-id rule | `protocol/components.qnt:40`; `properties/components_properties.qnt:26-35` | `app-components/README.md:261-263`, `:278-279` |
| H10 | "Non-blank leaf" redefined as "leaf advertising at least one component" | `protocol/components.qnt:25-26` | `app-components/README.md:172-173` |
| H11 | `P-WIT-POSTFORK-01` decided by a ghost flag no rule reads | `properties/app_witness_properties.qnt:37-38`; `protocol/app_witness.qnt:31` | `protocol-core/convergence.md:287-288`: witnesses are post-fork by definition |

### Medium

| # | Defect | Formal repo | Upstream clause |
|---|---|---|---|
| M1 | Lifecycle model has no `Unrecoverable` state | `protocol/lifecycle.qnt:27-31` | `protocol-core/group-state.md:74-93` |
| M2 | Same-account Remove by a non-admin is rejected | `protocol/authz.qnt:58,63` | `app-components/admin-policy-v1.md:110-112` |
| M3 | SelfRemove drops the whole account | `protocol/authz.qnt:110` | `protocol-core/member-departure.md:40` |
| M4 | `P-LIFE-SUPPRESS-01` is a generic row-id dedup counter | `properties/lifecycle_properties.qnt:36-38` | `protocol-core/member-departure.md:239-243` |
| M5 | Authz terminalises on commit acceptance | `protocol/authz.qnt:121` | `app-components/group-lifecycle-v1.md:81-82`, `:97` |
| M6 | ReInit by-reference shape accepted in an active property | `protocol/authz.qnt:75` | `app-components/admin-policy-v1.md:106` |
| M7 | Selection model omits the witness window; witnesses never exercised | `protocol/convergence.qnt:111-112` | `protocol-core/convergence.md:288-290` |
| M8 | Depth decoupled from epochs; witness runs use impossible branches | `protocol/convergence.qnt:109,226-228` | `protocol-core/convergence.md:255` |
| M9 | Retained-history model omits `MissingRetainedAnchor` and fork-horizon staleness | `protocol/retained_history.qnt:33-37` | `protocol-core/retained-history.md:55-56` |
| M10 | Payload model is ten booleans; "canonical" is an input flag | `protocol/payload_encoding.qnt:5-18` | `foundation/canonical-encoding.md:69-70`, `:150-152` |
| M11 | Agents: tags are a Set, so duplicate tags collapse | `protocol/agents.qnt:6,99` | `features/agents-in-chats.md:88-89` |
| M12 | Properties restate the transition predicate (authz, payload, selection order, quorum) | `properties/authz_properties.qnt:10-28`; `properties/payload_properties.qnt:5-12`; `properties/convergence_properties.qnt:81-96` | n/a |
| M13 | Draft reinit: Welcome guard keyed on a flag that is never cleared | `protocol/reinit.qnt:89` | `protocol-core/reinit.md:217-218`, `:224-226` |

### Reported "findings" that are model artifacts

- **P-CONV-PART-01.** As scripted, the fork wins only because the canonical suffix is not counted (H8). Under the upstream shared-fork reading both branches have depth 7 and the privileged tip wins (`protocol-core/convergence.md:337`). A real tension may exist upstream; this witness does not show it.
- **P-CONV-DEPTH-01.** The witness has a single candidate, so it wins unopposed. The underlying point (depth outranks priority) is consistent with `convergence.md:334`, `:372-373`, but no upstream clause requires the stated property.
- **P-WIT-POSTFORK-01.** See H11.
- **P-PAY-AGREE-01.** Falsified by construction: "lax" mode exists only in the model.

### Ambiguity probes

All six probes are flag flips inside the single reference function, not independent implementations as `spec/properties.yaml:2021-2022` states. `spec/ambiguities.yaml` cites no upstream clause.

| Probe | Assessment |
|---|---|
| AMB-TIP-01 | Plausibly genuine (`protocol-core/retained-history.md:76`) |
| AMB-PAYLOAD-01 | Genuine tension (`foundation/application-messages.md:56-66` vs `foundation/canonical-encoding.md:84-85`) |
| AMB-REINIT-01 | Plausibly genuine, on draft text only |
| AMB-FORK-01 | Variant does not implement its stated definition (`oracle/spec-ref/reference.py:97-98`) |
| AMB-WITNESS-01 | Manufactured: upstream has no timing condition; variant is a proposed fix |
| AMB-LOSING-01 | Manufactured: variant contradicts `protocol-core/convergence.md:399-400` and `foundation/errors.md:43` |

Disagreements are reported, not hidden: outcome is `falsified` and the owning claims are `proposed` / `draft` and excluded from assurance. But `conformance/validate_trace.py:664-665` lets a trace select a spec-contradicting variant and be classified `matched`.

## 7. Coverage gaps

**Totals (re-derived from `spec/obligations.yaml`):**

| Status | Mapped | Uncovered |
|---|---|---|
| normative | 191 | 588 |
| draft | 31 | 419 |

- All 1007 uncovered entries carry one boilerplate reason and expiry `2027-06-30`. None is expired. The expiry is parsed but never enforced; uncovered obligations affect no verdict.
- **Normative documents with zero coverage:** `transports/nostr.md` (109), `foundation/key-packages.md` (44), `protocol-core/durability.md` (36), `protocol-core/group-setup.md` (32), `features/encrypted-media.md` (23), `app-components/account-identity-proof-v2.md` (22), `foundation/mls-protocol.md` (21), `protocol-core/joining.md` (20), `app-components/nostr-routing-v1.md` (20), `foundation/identity.md` (14), `foundation/authorization-proofs.md` (13), plus publish-lifecycle, group-messaging, wire-envelopes, errors, registries, conformance and the media/profile components.
- **Draft documents with zero coverage:** device-group (120), push-notifications (88), account-identity-proof-v3 (43), account-sync (30), ratchet-tree-reference (25), nostr-welcome-wrap-key (22), device-pairing (19).
- **Mapped only to draft features:** 31 obligations (group-reinit, reinit). They are counted inside "mapped: 222".
- **Mapping is keyword regex** (`spec/obligations-review.yaml:8-103`). I read the rules directly. One rule's alternatives include a bare `id`. Each match receives the whole property family: P-COMP-ACT-01 and P-COMP-UNKNOWN-01 own 60 obligations each. A sample of 65 mapped obligations in the authz/components/payload/agents slice was judged 10 faithful, 12 partial, 43 not covered in substance.
- **Eleven properties own no obligation:** the six P-AMB, P-CONF-TRACE-01, P-CONV-DEPTH-01, P-WIT-POSTFORK-01, P-INB-AUTH-01, P-PAY-AGREE-01.
- **Extractor losses:** uppercase modals only and first modal per sentence (141 obligations hide further keywords); fenced blocks skipped; `principles.md` and `security-considerations.md` hardcoded non-normative (`scripts/clause_hash.py:32-33`); retired-but-supported documents dropped. Examples missed: `transports/nostr.md:401`, `principles.md:18`, `app-components/agent-text-stream-quic-v1.md:23`.
- **Models bound to nothing:** publication, welcome, identity and keypackages are real models with TLA+ that matches, but no property or claim references them.

## 8. Conformance, oracle and security artifacts

- **Conformance is self-referential.** Traces are generated by the reference oracle and validated against the same oracle. The only `live_status: supported` adapter is `reference-conforming-adapter` (`conformance/adapters/adapters.yaml:6-10`, which I read); mdk, whitenoise-android, ios-macos and typescript are `unsupported`.
- **Synthetic traces carry implementation provenance.** `scripts/generate_regressions.py:132-135` stamps `adapter_id: mdk` and an MDK commit onto traces built from the reference plus a defect mode. `implementation_tree_digest` is a hash of a string (`conformance/generators/scenarios.py:146`).
- **C-CONFORMANCE** is active with zero obligations and counts as assurance.
- **The "independent" checker** re-hardcodes the reference's tables and is invoked once (`oracle/spec-ref/test_known_answers.py:64`). The independence check is a regex over import lines.
- **Known answers** cite no upstream text. KAT-4 to KAT-9 only assert that toggling a flag changes output.
- **Tamarin and Lean** are outside `verify_all` and cannot run from a clean clone. Legacy claim C-SEC-01 is `active`, `normative: true` for device pairing, whose upstream document is `Status: draft` and fully uncovered. Several pairing lemmas hold by rule construction. Lean theorems are genuine (no `sorry`) but about standalone definitions; `lean/Selector.lean:169-176` adds a tie-break key not in upstream.
- **`reports/independent-evaluation-report.md`** names no evaluator, sits in the same initial commit as the artifacts it evaluates, and is the source of the repo's ambiguities and regression ledger. The MDK probe evidence in `reports/evaluation-evidence/` records no commit and cannot be reproduced from this repo.
- **Stale reports:** `reports/coverage-report.md:12-15` states 195/195 clauses accounted, 100.0%; `reports/completion-package.md:3` states "locally complete". These conflict with the v2 numbers and carry no superseded banner.

## 9. Pipeline integrity

- **Outcome handling is fail-closed.** Timeouts become inconclusive, missing tools unsupported, missing markers failed; a property is ok only when outcome equals expected. No waiver variable or cached-result path was found. Falsified claims are not counted as assurance.
- **Offline is asserted, not enforced.** `--offline` is parsed at `scripts/verify_all.py:867` and never read. The socket guard covers the parent Python process only.
- **Toolchain pin hashes launchers.** `scripts/hermetic.py:205-208` hashes one file per tool: the Apalache wrapper script, not the jar; the java launcher, not the JDK.
- **CI can be green with full verification skipped** when two repository variables are unset (`.github/workflows/formal-deep.yml:42-61`). The PR gate runs no model checker and 2 of 44 mutants.

## 10. Blocked and unverified

| Item | Why |
|---|---|
| Lean proofs (3 files) | Runner needs gitignored `toolchain.lock` |
| Tamarin lemmas (21 + 74 + 8 claimed) and mutation controls | Same; pairing controls live in an external MDK tree |
| Any claim about MDK, Android, iOS, TypeScript behaviour | No source or adapter in the repo |
| Legacy claims in `claims/claims/*.yaml` (34 active) | Evidence directory is gitignored and absent |
| Byte-level `quint compile` diff against committed TLA+ | Not run; structural mismatch confirmed instead |
| Violations in 5.1 listed as "derived by reading" | Not executed |
| Line citations from delegated review not listed as re-read by me | Taken from review passes; spot-checked subset matched |

## 11. Explicit non-claims

- Bounded model checking is not general correctness. Here it does not even apply to the registered properties.
- Nothing in this repository is evidence about the Rust, OpenMLS, FFI or storage implementation.
- No cryptographic, privacy or universal protocol claim is established.
- A passing pipeline at this commit shows the artifacts are internally consistent and reproducible. It does not show the Marmot protocol satisfies the stated properties, nor that the formal models match the upstream specification.

## 12. Recommended order of repair

1. Check each `P_*` as an invariant over `step` (`quint verify` or TLC on freshly compiled TLA+), and make `step` reach the hard cases.
2. Regenerate TLA+ from current Quint in-pipeline and fail on drift.
3. Fix the contradictions in section 6 (H1 to H5 first).
4. Replace regex mapping with per-clause review; stop counting draft obligations as mapped.
5. Relabel evidence classes: single-trace results are not `model-checked-bounded`; self-oracle results are not `implementation-conformance`.
6. Bring Lean and Tamarin into the pipeline or remove them from claims.
