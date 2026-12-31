# Marmot verification re-audit (post-remediation)

Date: 2026-12-31. Auditor: independent re-derivation; the repository's `audit-remediation.md` was treated as a set of claims to verify.

## 1. Verdict

**The remediation fixed the reporting, not the verification.**

- The suite is reproducible and green, and it no longer overstates itself: the generated report says no claim counts as assurance, and evidence classes are labelled correctly. That part of the prior audit is resolved.
- The formal spec is closer to upstream than before, but still not faithful. One property the pipeline reports as passed (`P-CONV-PART-01`) is violated on the model's own step relation, several simulation passes are vacuous, and several model rules still contradict or go beyond upstream text.
- Coverage is unchanged in substance: 1364 of 1571 obligations uncovered; the 207 mapped are keyword matches, now honestly flagged unreviewed.
- Nothing here is evidence about any implementation, and no property is proved or exhaustively checked.

A reader should take the current tree as: an honest, reproducible test harness around a partly faithful model. Not as verification of the Marmot protocol.

## 2. Scope and provenance

| Item | Value | Result |
|---|---|---|
| Audited commit | `52b3981f28fa7d8d05de3243230ab5ed29192b7a` (main, one commit on top of `79153c60…`) | fresh clone |
| Upstream URL in `.gitmodules` | `https://github.com/marmot-protocol/marmot.git` | correct |
| Gitlink, submodule HEAD, `README.md`, `spec/obligations.yaml` pin | `2f213a42850c67d60b731e7b6a6c2161bdc13956` | all agree |
| Upstream `master` now | `2f213a42…` | not advanced |
| Tree before runs | `git status --porcelain --ignored`: 0 lines | clean |
| Tree after runs | tracked files unchanged; pipeline leaves gitignored `_apalache-out/` | see 6.9 |

Change size: 178 files, +47661/−19686. The commit also adds the prior audit report and `audit-remediation.md` to the repo. The ledger says "no commits were made to the real repository"; that sentence is stale, the changes are committed.

Tools: Python 3.15.2, PyYAML 6.0.4, Node v26.5.0, Quint 0.35.1, Apalache 0.62.4, JDK 21, Lean 4.33.1, Tamarin 1.12.0, from `MARMOT_FORMAL_TOOLS=/Volumes/SSD/git/marmot/.formal-tools`.

Not modified: the repository, the submodule, the pin. All generated output went to a session scratch directory outside the clone, except as noted in 6.9.

## 3. Commands and results

All run from the fresh clone. Exit code in brackets.

| # | Command | Result |
|---|---|---|
| 1 | `generate_spec_artifacts.py --check` [0] | 1571 obligations: 997 normative, 574 draft, 207 mapped, 1364 uncovered |
| 2 | `generate_sbom.py --check --json` [0] | 10 components |
| 3 | `hermetic.py --json` [0] | ok, toolchain digest `20231e45…49312a` |
| 4 | `property_checks.py --self-test` [0] | pass |
| 5 | `property_checks.py --json` [0] | 46 properties (42 active), 15 claims (11 active), 43 mutants, 4 ambiguities, 28 negative controls, 0 errors, 1 INFO warning |
| 6 | `validate_bounds.py --json` [0] | schema 3, 14 models, 41 mapped properties, 0 liveness models |
| 7 | `model_typecheck.py --json` [0] | 25 modules |
| 8 | `generate_scenarios.py --check --json` [0] | 122 scenarios, corpus digest `14ec6aad…84df6bf5` |
| 9 | `generate_regressions.py --check --json` [0] | 22 regressions, 18 trace pairs, 28 negative controls |
| 10 | `ambiguity_check.py --all --offline --json` [0] | 4 probes, all differ |
| 11 | `oracle/spec-ref/test_known_answers.py` [0] | 10 KATs |
| 12 | `conformance/run_conformance_tests.py --json` [0] | 1 of 6 adapters supported (the reference oracle); matched 140, implementation_deviance 58, adapter_contract_violation 6, model_gap 1, specification_ambiguity 1 |
| 13 | `generate_tla.py --check --json` [0] | 14/14 TLA+ files byte-match fresh compile |
| 14 | `invariant_checks.py --json --jobs 8` [0] | 41 predicates: 39 no violation, 2 expected falsified; 400 samples × 12 steps, seed 7 |
| 15 | `validate_claims.py` [0] | 37 legacy claims, 0 active |
| 16 | `verify_all.py --mode verify` without `--offline` [2] | refused, as claimed |
| 17 | `verify_all.py --mode verify --offline --json` [0] | **59 checks: 53 passed, 6 falsified, 0 mismatches** |
| 18 | `verify_all.py --mode write-evidence …` [0] | same outcomes, same digests |
| 19 | `verify_all.py --mode verify-evidence …` [0 on rerun; 1 first time, see 6.9] | `reexecuted: true` |
| 20 | `verify_all.py --mode tamper-tests --json` [0] | 36/36 |
| 21 | `release_bundle.py` build [0 on rerun] | 963 files, files digest `f0afd617…04eb2ce24` |
| 22 | `release_bundle.py --check` [0 on rerun] | `reexecuted: true`, `signed: false` |
| 23 | `mutation_gate.py --json --jobs 8 --timeout 90` [0] | 43/43 killed (41 property mutants, 2 model-repair controls), 0 invalid |
| 24–26 | `modelcheck_checks.py --checker tlc|apalache|liveness` [1] | **not run**: retired; script crashes with `SyntaxError` (see 6.10) |
| 27 | `run_lean_checks.py --json` [0] | 3/3 passed, Lean 4.33.1 |
| 28 | `run_tamarin_checks.py --json` [0] | C-SEC-01 21 lemmas, C-SEC-02 74, C-SEC-03 8, all verified (470 s) |
| 30 | `run_tamarin_mutation_controls.py --json` [0] | C-SEC-03 5/5, C-SEC-02 1/1 killed |

Digests (identical across verify, write-evidence, verify-evidence, release check):

- report `9153267efdfa2237213b0d472ddd7b695be09d26cfc82bbfb4e30112e47dd038`
- bundle manifest `e37d703ee559f24fa25f6addf7dad3b7736b32fee04e82d359dd05af7d9a223a`
- inputs `c9cc2a81c69af4d20ebd4e4bb5cf8b192361a273e15525aa0483d7761699352d`
- toolchain `20231e458e67aaf48b474fb73adc3e246af7e39f0d739fef0276b03bf649312a`
- spec tree `c6c0d5b8cd77ea41d1c1595bb8fd117ed4d7435014e87c4c45e586b16cfc1911`

Falsified (all declared expected): `P-AMB-FORK-01`, `P-AMB-PAYLOAD-01`, `P-AMB-REINIT-01`, `P-AMB-TIP-01`, `P-CONV-DEPTH-01`, `P-PAY-AGREE-01`.

Timeouts, skips: none reported by the pipeline. Fail-closed accounting: TLC, Apalache and liveness model checking are **not a pass** — they were removed, not repaired.

### Independent check (mine)

Every one of the 41 Quint predicates run as an invariant over its model's `step`, 5000 samples × 30 steps, seeds 1, 42 and 20261231 (123 runs):

- `P-CONV-DEPTH-01`, `P-PAY-AGREE-01`: violated at all three seeds (expected).
- **`P-CONV-PART-01`: violated at all three seeds. Pipeline reports it passed.**
- Other 38: no violation at these bounds. Several of those are vacuous (section 5.2).

## 4. What the remediation did fix

Verified, by execution or by reading both sides:

- **Assurance claims withdrawn.** All 15 claims `counts_for_assurance: false`; generated report and assurance case say so. `C-CONFORMANCE` is `proposed`. 37 legacy claims deprecated.
- **Evidence classes relabelled.** Witness runs are `trace-witness`; self-oracle is `reference-oracle-self-test`.
- **TLA+ drift.** All 14 models recompiled and byte-compared in the pipeline.
- **`--offline` mandatory** for verify and evidence modes.
- **Release check re-executes by default.**
- **Lean and Tamarin runnable** from a clean clone; all pass.
- **Draft obligations no longer counted as mapped** (0 of 574).
- **Model fixes confirmed against upstream:** H1 unknown component ids (`protocol/components.qnt:44-46` vs `app-components/README.md:334,391`), H4 signature failure in the oracle, H5 authorization against state (`protocol/authz.qnt:60-62`), H9 duplicate component operation (rule is in upstream, `README.md:261-263`), H11 ghost flag removed, M1 `Unrecoverable` state (`group-state.md:66-96`), M3 leaf-scoped SelfRemove, M5 deferred terminalisation, M6 inline ReInit, M11 ordered tags, M13 reinit guard, K2 provenance in corpus, Lean selector order (`lean/Selector.lean:171-177` vs `convergence.md:334-339`).

## 5. What is still wrong

Severity: High = a reported result is false or a model rule contradicts upstream. Medium = weakens a result or hides a gap. Low = hygiene.

### 5.1 High: `P-CONV-PART-01` reported passed, but false

- Registry: `spec/properties.yaml:127-128` says "Not a finding under the corrected model".
- Pipeline bound (400 × 12, seed 7) finds nothing. Raising samples alone breaks it; my three seeds at 5000 × 30 all violate.
- Reviewer trace: two clients with the same known set settle on different branches and different tips. Cause: `fairSettle` can settle before all known input is admitted (`protocol/convergence.qnt:447-460`), and the outcome depends on delivery order relative to the horizon.
- The registered witness agrees only because of its chosen delivery order; reversing it gives disagreement.
- Upstream: `protocol-core/convergence.md:139-142` vs `:265-279`.
- The prior finding A1 is therefore not fixed; the finding was relabelled as resolved.

### 5.2 High: several simulation passes are vacuous

The `step` relation never reaches the states the property is about, so "no violation" says nothing.

- Convergence: `step` (`protocol/convergence.qnt:483-492`) omits `startPass`, `admitBranch`, `cutoff`, `resolve`, `applySelected`, `addAppMessage`, `supplyParent`, `sweepDeferred`. No client ever holds a disposition; no app message exists. Affects `P-CONV-PARENT-01`, `P-CONV-SOURCE-EPOCH-01`, `P-CONV-DISP-01`, `P-CONV-CLOCK-01`. Confirmed by two reviewers independently, by execution.
- Payload: `useAsWitness` and `deliver` not in `step`; `P-PAY-WITNESS-01` vacuous.
- Agents: `keys` and `settings` stay empty; `P-AGENT-KEY-01`, `P-AGENT-SETTING-01` vacuous.
- Reinit: `gnew_installed` never true; install half of `P-REINIT-ATOMIC-01` vacuous.
- Authz: accepted `same_account_remove` unreachable in `step` (target leaf drawn from `{4,5}`, `protocol/authz.qnt:227`); accepted disband unreachable at pipeline bounds.
- Nothing in the pipeline checks reachability, and `validate_bounds.py:58-60` accepts any positive bound.

The ledger's statement that models were made "generative/reachable" (row 5.1c) is not true for these.

### 5.3 High: model rules that still contradict or exceed upstream

| # | Repo | Upstream | Issue |
|---|---|---|---|
| a | `protocol/convergence.qnt:211-212` | `convergence.md:392-394` | Both branches of the conditional assign `Accepted`; off-path valid commits must be deferred then stale. Verified by me. |
| b | `protocol/convergence.qnt:151-161,104,135` | `convergence.md:166-167` | Canonical suffix is still never a candidate; branches with different `fork_epoch` ranked by raw depth. Executed: a 1-commit branch displaces a 5-commit canonical suffix. Prior H8 not fixed. |
| c | `protocol/payload_encoding.qnt:35,64-66` | `foundation/application-messages.md:52-66` | Strict mode requires alphabetical key order. Upstream lists four reject conditions and defers canonical JSON to future kinds. `P-PAY-CANON-01` and `P-PAY-WITNESS-01` hard-code one side of the repo's own open ambiguity. Verified by me. |
| d | `protocol/authz.qnt:126`; `properties/authz_properties.qnt:102-107` | `admin-policy-v1.md:81-83` | Removing an admin's last leaf silently strips admin; upstream makes that Commit invalid without a policy update. |
| e | `protocol/components.qnt:47` | `app-components/README.md:333-334` | `rejected_inactive` for registered-but-unrequired components is invented. |
| f | `protocol/retained_history.qnt:118-124` | `retained-history.md:55-56`, `convergence.md:441-444` | Tip still advances after `Unrecoverable`. |
| g | `protocol/convergence.qnt:182-184` vs `properties/convergence_properties.qnt:217-218` | `convergence.md:400-402` | Model gives `Stale` where the property demands `Invalidated`; hidden by 5.2. |
| h | `oracle/spec-ref/reference.py:298,300,320` | `errors.md:43`, `convergence.md:396-397` | Oracle still uses `invalidated` for invalid payloads, and marks losing-branch proposals `accepted`. |

### 5.4 High: committed regression is inverted

`conformance/corpus/regressions/traces/REG-M-02.after.json` selects `fork_epoch_rule: common_ancestor`, picks `b2`, and is classed `matched`. The ledger entry for the same regression says fork epoch derives from the divergence epoch (`scripts/generate_regressions.py:32-33`), which is what upstream says (`convergence.md:236`). The "before" trace, which picks the upstream-consistent branch, is classed deviant. Trace headers verified by me. Prior A6 is not fixed: a trace can still select a variant that contradicts upstream and be `matched`.

### 5.5 Medium: properties still restate the model

- `prop*` helpers in `properties/convergence_properties.qnt:85-126` are copies of `protocol/convergence.qnt:104-155`. Same pattern in payload, reinit, agents, lifecycle property files.
- `P_CONV_FORK_01` restates the `addBranch` guards; `fork_epoch` is still a free input.
- `P_CONV_AGREE_01` still compares one pure function on equal inputs.
- `P_LIFE_RECOVER_01` (`properties/lifecycle_properties.qnt:16-20`): operator precedence makes the whole conjunction the right side of `iff`, so nothing is enforced outside `Recovering`. Text verified by me; reviewer confirmed by execution.
- `P_LIFE_SUPPRESS_01` is counter arithmetic that cannot fail.
- `P_CONV_WITNESS_01` is the conjunction of three other registered properties.
- `independent_checker.check_dispositions` only compares a result with its own lists; changing a losing commit to `invalidated` returns no error.

### 5.6 Medium: findings and ambiguities

- `P-PAY-AGREE-01`: false by definition (two model functions differing by one conjunct). Not a finding; duplicates `AMB-PAYLOAD-01`.
- `P-CONV-DEPTH-01`: still a single-candidate witness reading two free flags.
- `AMB-FORK-01`: manufactured; upstream defines `fork_epoch` (`convergence.md:236`).
- `AMB-TIP-01`: weak; upstream leans one way; cited anchor does not exist.
- `AMB-PAYLOAD-01`, `AMB-REINIT-01` (draft): genuine.
- Active properties already resolve three of the "unresolved" ambiguities.

So of 6 reported findings, 2 are plausibly real, and one real divergence (`P-CONV-PART-01`) is reported as not a finding.

### 5.7 Medium: coverage

- 1364 of 1571 uncovered (790 normative). 30 normative documents at zero.
- Mapping rules unchanged. Fixed-seed sample of 40 mapped obligations: 4 faithful, 8 partial, 28 not covered in substance.
- The extractor now over-counts: 243 obligations (127 normative) contain only lowercase "may/must/should" in prose; `changes.md` (a changelog) contributes 89 "normative" obligations; `security-considerations.md` is classed draft though its status line says non-normative; `foundation/README.md` dropped. The rise from 1229 to 1571 is partly noise.
- All uncovered entries share one expiry (2027-06-30); the gate will fail wholesale on that date.

## 6. Pipeline integrity

1. **No exhaustive checking anywhere.** TLC, Apalache and liveness were retired instead of being pointed at the fresh TLA+. The TLA+ files contain no `P_*` predicate and nothing checks them. Prior recommendation R1 not adopted.
2. **Simulation bounds are weak and unguarded.** 400 × 12, one seed — lower than the prior audit's own 3000 × 15, and too low to find 5.1.
3. **Unpinned simulator binary (High).** `invariant_checks.py:91-97` passes no `--backend`; Quint 0.35.1 defaults to `rust` and runs `~/.quint/rust-evaluator-v0.8.0`, which is absent from the descriptor, manifest and SBOM, and is downloaded from the network if missing. Default and binary location verified by me.
4. **Offline is partial.** Python sockets are guarded; node, java and the rust evaluator get proxy-variable poisoning only. No OS-level isolation. I did not block network myself.
5. **Assurance flag is label-gated.** `report.py:49-61` derives evidence class from the YAML `quantifiers.scope`; setting it to `proof` would make a witness-only claim count. Not exploited today.
6. **Mutation gate** still kills against the single witness only; runtime errors count as kills; one duplicate mutant; 100 % kill required, so no survivor signal.
7. **Toolchain manifest** is self-recorded from the local bundle; hashes checked once per run, not for standalone scripts.
8. **CI.** Skip-green is fixed. The deep jobs pin macOS binary hashes and run on `ubuntu-latest`, so they likely cannot pass as written (inferred from code, not run). PR gate does not run `verify_all`.
9. **Documented command breaks verification.** README's `--assurance-case-out assurance-case.md` writes into the tree; `verify-evidence` then fails with "bundle inputs do not match current source tree: missing=['assurance-case.md']" and the release build fails. With the path outside the tree, all four steps pass. The pipeline also leaves `_apalache-out/` in the tree, and the Lean and Tamarin runners write `evidence/` there (all gitignored).
10. **Retired scripts crash.** `modelcheck_checks.py` exits 1 with `SyntaxError: from __future__ imports must occur at the beginning of the file`, not the documented structured "retired" result.
11. **Other.** `--only` gives a green partial run. Unknown Tamarin `--claim` id passes with zero claims. `property_checks.py` accepts `expected_outcome: failed|unsupported|skipped`. Stale `properties/authz.qnt`, `lifecycle.qnt`, `reinit.qnt` stubs fail typecheck. Several legacy reports (`reports/M1…M4`, `theorem-targets.md`) still say `model-checked-bounded` or "active" without a banner.

## 7. Blocked or unverified

- TLC, Apalache, liveness: not run (retired). Not a pass.
- Exhaustive check of any property (`quint verify`): not attempted by me or the pipeline.
- Any implementation behaviour (MDK, Android, iOS, TypeScript): no adapter; unverifiable.
- Lean and Tamarin pass, but are outside `verify_all`, bound to deprecated claims, and their content was not re-reviewed. `C-SEC-01` pairing controls depend on an external tree.
- CI workflows: read, not executed.
- Network isolation during my runs: not enforced.

## 8. Caveats on this audit

- Four delegated read-only reviews produced most file:line citations. I re-ran or re-read the ones marked "verified by me" (5.1, 5.3a, 5.3c, 5.4, 5.5 lifecycle text, 6.3, 6.9, 6.10). The rest are spot-checked, not all.
- Vacuity results in 5.2 were executed by reviewers on scratch probe modules, not by me, except the convergence case, which two reviewers found independently.
- My simulation used Quint's default rust backend, the same unpinned binary as 6.3.
- The mapped-obligation sample (40) is a judgement call.

## 9. Explicit non-claims

- A green pipeline shows reproducibility and internal consistency, not that the model matches upstream or that the protocol satisfies the properties.
- Bounded random simulation finding no violation is not a proof and, where vacuous, is not evidence at all.
- Nothing here bears on Rust, OpenMLS, FFI, storage, cryptographic or privacy correctness.

## 10. Suggested order of repair

1. Reclassify `P-CONV-PART-01` as falsified, or fix `fairSettle` and the candidate set (5.1, 5.3b), then recheck at higher bounds.
2. Put the missing actions into each `step` and add a reachability gate (each property's antecedent must be hit) (5.2).
3. Fix 5.3a–h and the inverted regression (5.4).
4. Run an exhaustive bounded checker (`quint verify` or TLC on the fresh TLA+) on the registered predicates; raise simulation bounds and use several seeds; pin `--backend` and the evaluator.
5. Withdraw `P-PAY-AGREE-01` and `AMB-FORK-01`; fix `P_LIFE_RECOVER_01` precedence; replace copied `prop*` helpers with independent statements.
6. Restrict the extractor to uppercase keywords and exclude changelog and non-normative documents; review mappings per clause.
7. Fix the README command, retired-script guard, and stale stubs.
