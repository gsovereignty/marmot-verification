# Audit remediation ledger

Target audit: `marmot-verification-audit.md` (audited commit `79153c60fc43fd6b9cb632cfa87742a6fcb8eaf3`, upstream pin `2f213a42850c67d60b731e7b6a6c2161bdc13956`).

Remediation date: 2026-12-31. This first-round ledger was written before the changes were committed; they are now committed to `main`. See "Second-round remediation" at the end for the response to `marmot-verification-reaudit.md`, which supersedes any conflicting statement above. `verify_all.py` requires a clean tree matched to the baseline commit, so full verification runs were executed on a temporary copy with the current working tree committed only inside that copy.

Status values:

- **Fixed** — the audit claim was valid and the defect is remediated and checked.
- **Fixed (residual limitation)** — the defect is remediated, but a stated limitation remains and is disclosed in the report/docs.
- **Accepted limitation** — the audit issue is valid, but intentionally not changed; it is explicitly reported as a limitation/non-claim and never counted as assurance.
- **Verified valid (observation/positive)** — the audit observation was accurate and is retained/re-run; not a defect to fix.
- **Removed / withdrawn** — a defective property/probe/claim was removed or retired.

## Current authoritative result summary

From the final clean-tree snapshot run (commands in section "Verification commands"):

- `verify_all.py --mode verify --baseline HEAD --offline`: 59 checks — 53 passed, 6 expected falsified, 0 mismatches.
- Properties: 46 total (42 active, 4 draft): 41 Quint bound predicates, 4 ambiguity probes, 1 reference-oracle self-test. Evidence classes: 41 `trace-witness`, 4 `ambiguity-probe`, 1 `reference-oracle-self-test`; simulation evidence class `bounded-simulation-invariant` is reported separately.
- Bounded invariant simulation (`CHECK-INVARIANTS`, `quint run --invariant` over each model's `step`, offline TypeScript backend): 41 predicates — 39 passed, 2 expected falsified (`P-CONV-DEPTH-01`, `P-PAY-AGREE-01`); non-exhaustive random simulation, not assurance.
- Findings (6): ambiguity probes `P-AMB-FORK-01`, `P-AMB-PAYLOAD-01`, `P-AMB-REINIT-01`, `P-AMB-TIP-01`, plus `P-CONV-DEPTH-01` and `P-PAY-AGREE-01`.
- Claims: 15 total (11 active, 1 proposed, 3 draft); all 15 have `counts_for_assurance: false`; `C-CONV-FINDINGS` reports the falsified findings; `C-CONFORMANCE` is proposed.
- Obligations: 1571 total — normative 997, draft 574; mapped 207 (all normative, 0 draft; 0 substantively reviewed, 207 heuristic-unreviewed, `assurance_counted: false`); uncovered 1364 (normative 790, draft 574); 0 expired as of 2026-12-31.
- Mutation gate: 43/43 killed = 41 property mutants + 2 model-repair controls; invalid mutants classified `invalid_mutant`; no equivalent-mutant waiver.
- TLA+ drift: 14/14 committed `tla/generated/*.tla` byte-match fresh `quint compile --target tlaplus` from `protocol/*.qnt`.
- Bounds (schema 3): 14 models, 41 mapped properties, declared constants cross-checked against Quint sources; legacy TLC/Apalache/liveness retired (`retired-not-evidence`).
- Tamper tests: 36/36 ok. SBOM: 10 components. Hermetic toolchain check ok; toolchain payload paths/hashes are verified against the descriptor/offline manifest, and the SBOM deterministically inventories licenses from that manifest (independent of host-installed tools).
- Legacy v1 claims (`claims/claims/*.yaml`, 37): all `status: deprecated`, 0 active.
- Release bundle `--check`: re-executes by default (`reexecuted: true`), verifies report digest; integrity declaration is unsigned SHA-256 (`signed: false`) with explicit limitation.
- Manual/out-of-band: Lean checks 3/3 passed (Lean 4.33.1); Tamarin `C-SEC-03` 8/8 lemmas passed and 5/5 mutation controls killed; missing tools return structured `unsupported` (exit 2). These are not in `verify_all` and are not active assurance.

## 1. Verdict / summary claims

| # | Audit claim | Verification result | Remediation / explanation |
|---|---|---|---|
| V1 | Suite exited 0 with 63 checks, 53 passed, 10 falsified, 0 mismatches at baseline; provenance/pins correct; tree clean. | Verified valid at baseline; current counts legitimately changed. | Working tree remediation is uncommitted in the real repo; clean-snapshot verification gives 59 checks, 53 passed, 6 expected falsified, 0 mismatches. Difference is explained by withdrawing 3 properties (`P-WIT-POSTFORK-01`, `P-AMB-LOSING-01`, `P-AMB-WITNESS-01`), removing 2 manufactured ambiguities, and fixing `P-CONV-PART-01` plus its model/witness; 2 falsified ambiguity probes remain alongside the 2 expected-falsified protocol/abstraction observations. |
| V2 | A "passed" property is one hand-written trace (`quint test`), no registered property model-checked; report labels all `model-checked-bounded` and counts assurance. | Valid at baseline. | **Fixed (residual limitation).** Evidence classes separated: Quint witnesses are `trace-witness`; a separate `CHECK-INVARIANTS` bounded simulation over `step` is `bounded-simulation-invariant`; ambiguity probes are `ambiguity-probe`; conformance self-test is `reference-oracle-self-test`. `spec/properties.yaml` now labels the 41 Quint properties `quantifiers.scope: witness`. `scripts/report.py` returns `counts_for_assurance: false` for every current claim because no evidence is proof or exhaustive model checking. Residual limitation: `quint test` witnesses remain single traces and the bounded simulation is non-exhaustive; no exhaustive model check/proof is claimed. |
| V3 | TLC/Apalache/liveness ran committed TLA+ different from Quint for 8/12 models; no registered predicate in TLA+. | Valid at baseline. | **Fixed.** Legacy TLC/Apalache/liveness are retired as `retired-not-evidence` and produce no verdict/bound/claim evidence. `scripts/generate_tla.py --check` compiles all 14 `protocol/*.qnt` models and fails on byte drift (`CHECK-TLA-DRIFT`, 14/14 match); regenerated TLA+ replaces the divergent/legacy files, including `agents.tla` and `payload_encoding.tla`. |
| V4 | Three properties reported passed are violated on their own model's step relation when simulated (`P_COMP_DET_01`, `P_PAY_CANON_01`, `P_CONV_LIVE_01`). | Valid at baseline. | **Fixed.** Models/properties repaired (duplicate component ops and leaf occupancy; real payload structure/decode rules; convergence progress/apply/liveness invariant). All three pass both witness and `CHECK-INVARIANTS` bounded simulation; the audit's read-derived list also passes bounded simulation. `P-WIT-POSTFORK-01` was removed because it was a ghost-flag artifact. Bounded simulation remains non-exhaustive. |
| V5 | 1007/1229 obligations uncovered (588 normative); 222 "mapped" by keyword regex. | Valid at baseline; totals re-derived. | **Fixed accounting / Accepted limitation on substantive coverage.** Current extractor totals: 1571 obligations (997 normative, 574 draft), 207 mapped (normative only), 1364 uncovered (790 normative, 574 draft). All 207 mapped carry `reviewed: false`, `review_status: heuristic-unreviewed`, `assurance_counted: false`; draft obligations are always uncovered. The substantive gap remains large and is explicitly reported in `reports/coverage-report.md` and `report.json`; coverage is accounting, not assurance. |
| V6 | Several model rules contradict upstream text. | Valid at baseline. | **Fixed, with one residual noted in section 6.** H1-H11 and M1-M13 were checked against the cited upstream clauses and addressed in models/properties/oracle; details and evidence per row below. Residual: M12 is only partially remediated (authz property still partly restates the transition guard). |
| V7 | "Implementation conformance" is the reference oracle validating its own output; no implementation exercised. | Valid at baseline. | **Fixed (relabeled) / Accepted limitation.** `P-CONF-TRACE-01` uses checker `reference-oracle-self-test` and evidence class `reference-oracle-self-test`; `C-CONFORMANCE` is `proposed` and `counts_for_assurance: false`. Adapter registry has only `reference-conforming-adapter` as `supported`; `mdk`, `whitenoise-android`, `ios-macos`, `typescript` are `unsupported` with reasons, and synthetic fixtures are `unsupported` for live use. No live implementation was exercised; this remains an explicit scope limitation/non-claim. |
| V8 | Treat the 11 claims marked "Counts as assurance: True" as unverified. | Valid at baseline. | **Fixed.** All 15 current claims (11 active) have `counts_for_assurance: false`; `report.json` carries the assurance statement that no current evidence class (witness, bounded simulation, self-test, ambiguity probe) counts as assurance. Falsified findings are reported defects, not assurance. |

## 2. Scope (executed / not executed)

| # | Audit claim | Verification result | Remediation / explanation |
|---|---|---|---|
| S1 | Fresh clone, suite, evidence/tamper/release, modelcheck and mutation executed at baseline. | Verified valid (audit observation). | Reproducible commands retained; current clean-snapshot results are recorded in "Current authoritative result summary". Legacy modelcheck commands are deliberately retired. |
| S2 | Audit's independent `quint run --invariant` on 42 predicates found violations. | Valid at baseline. | **Fixed.** Pipeline now runs `CHECK-INVARIANTS` (`scripts/invariant_checks.py`) over every Quint property predicate (41 predicates after withdrawal), deterministic seed/bounds, offline TypeScript backend (no runtime evaluator download), non-exhaustive; 39 passed, 2 expected falsified. The three audit-found violations were repaired. |
| S3 | Model/property/oracle/conformance/security/pipeline source review was done. | Verified valid (audit observation). | Addressed item-by-item below; upstream-cited clauses were re-checked during remediation. |
| S4 | Lean proofs blocked on gitignored `toolchain.lock`. | Valid at baseline. | **Fixed.** `scripts/run_lean_checks.py` resolves Lean via the hermetic descriptor/offline bundle, supports `--json`, and returns structured `unsupported` (exit 2) when missing. Lean checks passed 3/3 under Lean 4.33.1. Still manual/out-of-band and not active assurance (documented). |
| S5 | Tamarin proofs blocked on `toolchain.lock`; `run_tamarin_checks.py` rejected `--json`. | Valid at baseline. | **Fixed runners.** `run_tamarin_checks.py`, `run_tamarin_mutation_controls.py` resolve tools hermetically, accept `--json`, and emit structured `unsupported` exit 2 on missing tools. Verified `--claim C-SEC-03 --json` 8/8 lemmas passed and mutation controls 5/5 killed. Manual/out-of-band; legacy claims deprecated. |
| S6 | Release bundle re-execution not executed (`reexecuted: false`). | Valid at baseline. | **Fixed.** `release_bundle.py --check` re-executes verification/extraction and re-checks report digest by default; it reports `reexecuted: true`. `--no-reexecute` is explicitly labelled structural-only/not authoritative. |
| S7 | MDK/Rust/OpenMLS/Android/iOS/TypeScript behaviour not verifiable (no implementation source/adapter). | Valid scope limitation. | **Accepted limitation.** Explicit non-claim retained; adapters remain `unsupported`; no implementation conformance is claimed. |
| S8 | Network isolation not enforced: `--offline` parsed but never read; guard parent-only. | Valid at baseline. | **Fixed.** `verify_all.py` requires `--offline` for verify/write-evidence/verify-evidence modes (missing flag exits 2), installs the parent socket guard, and `hermetic.subprocess_env` adds the child `sitecustomize` offline guard via `PYTHONPATH` when `MARMOT_OFFLINE=1`; ambiguity child commands pass `--offline`. Parent guard now blocks `connect`, `connect_ex`, `create_connection`, `getaddrinfo`, `gethostbyname`; child guard blocks the same outbound operations. Non-Python tools get invalidated proxy env vars. Verified missing `--offline` exits 2. |

## 3. Provenance

| # | Audit claim | Verification result | Remediation / explanation |
|---|---|---|---|
| P1 | Repo HEAD `79153c60...`; `.gitmodules`/gitlink/checked-out submodule/README/obligations pin all `2f213a42...`; clean status; upstream master not advanced; hermetic ok. | Verified valid at baseline; pin unchanged. | **Verified valid (observation).** HEAD remains `79153c60fc43fd6b9cb632cfa87742a6fcb8eaf3`, `spec-source` gitlink/checkout remain `2f213a42850c67d60b731e7b6a6c2161bdc13956`, and submodule status is clean. Remediation changes are uncommitted in the working tree (as requested, no commits on the real repo); verification occurs in a temporary clean snapshot. `hermetic.py --check` verifies pins and tool payload hashes. |
| P2 | Observed tool versions Python 3.15.2, PyYAML 6.0.4, Node 26.5.0, Quint 0.35.1, Apalache 0.62.4, JDK 21. | Verified valid (observation). | **Verified valid, updated with payload pinning.** Descriptor pins Python 3.15.2, Node v26.5.0, Quint 0.35.1, JDK 21, Apalache 0.62.4, Lean 4.33.1, Tamarin 1.12.0, Maude 3.5.1, TLC 1.7.4, Z3 4.16.0; `payload_path` tree hashes are recorded for quint, jdk, apalache, tamarin and maude. Toolchain descriptor/manifest/SBOM were regenerated and pass `hermetic.py --check` and `generate_sbom.py --check` (10 components). |

## 4. Commands and results

| # | Audit claim | Verification result | Remediation / explanation |
|---|---|---|---|
| C1 | Commands 1-22 pass with stated baseline counts; commands 23-25 fail due to `toolchain.lock`/missing `--json`. | Verified valid at baseline. | **Re-run; counts updated and failures fixed.** Current: spec artifacts 1571/207/1364 check ok; SBOM 10 components; hermetic ok; property_checks 46 properties (42 active), 15 claims (11 active), 43 mutants, 4 ambiguities, 0 errors, 1 INFO warning (`P-CONV-PART-01` non-liveness fairness premise); bounds schema 3, 14 models, 41 mapped; model typecheck passes; corpus/regressions check pass; ambiguity 4 probes differ; KATs 10 ok; conformance 6 adapters, only reference supported; verify_all 59 checks (53 passed, 6 expected falsified, 0 mismatches); mutation 43/43; tamper 36/36. Commands 23-25 now run with hermetic resolution (or structured unsupported exit 2 when tools are absent). |
| C2 | Falsified list (10) and digests of baseline snapshot. | Verified valid at baseline. | **Superseded.** Current falsified list is 6 expected: `P-AMB-FORK-01`, `P-AMB-PAYLOAD-01`, `P-AMB-REINIT-01`, `P-AMB-TIP-01`, `P-CONV-DEPTH-01`, `P-PAY-AGREE-01`. `P-CONV-PART-01` now passes; `P-AMB-LOSING-01`, `P-AMB-WITNESS-01` and `P-WIT-POSTFORK-01` were withdrawn. Digests are regenerated from the current clean snapshot and should be taken from the generated evidence bundle/report rather than hardcoded. |
| C3 | TLC explored-state table is real but about legacy TLA+ that is not the current Quint model. | Valid at baseline. | **Fixed by retirement/replacement.** TLC/Apalache/liveness are retired (`retired_legacy_modelchecking.status: retired-not-evidence`, `evidence_claimed: false`); no state-count table is used as evidence. Current TLA+ is compile drift-checked from 14 Quint models and bounded invariant simulation runs over the Quint step relations. |

## 5. What the checks actually establish

| # | Audit claim | Verification result | Remediation / explanation |
|---|---|---|---|
| 5.1a | `quint test` witness is a single trace; no `quint run/verify` in pipeline; `quantifiers.scope: bounded` misdescribes it; report labels all `model-checked-bounded` and claims assurance. | Valid at baseline. | **Fixed (residual limitation).** `scope` for the 41 Quint predicates is now `witness` (property_checks allows `witness`; report evidence class is `trace-witness`). A separate `CHECK-INVARIANTS` runs `quint run --invariant` with declared non-exhaustive bounds and reports `bounded-simulation-invariant`; soundness notes say bounded, non-exhaustive. Report/assurance gating only counts `proved-under-assumptions` or exhaustive `model-checked-bounded`, so all current claims are `counts_for_assurance: false`. Witness execution is still one trace by design and now honestly labeled; no exhaustive check exists. |
| 5.1b | Bounded simulation violated `P_COMP_DET_01`, `P_PAY_CANON_01`, `P_CONV_LIVE_01`; `P_WIT_POSTFORK_01` had no violation but was a ghost flag. | Valid at baseline. | **Fixed.** Components, payload, and convergence models/properties were corrected (deterministic per-Commit component updates/leaf occupancy; real payload structure/decode mode; convergence settle/apply safety invariant). Each repaired property passes witness and bounded simulation. `P-WIT-POSTFORK-01` was removed; witness post-fork semantics are modeled by `branch_epoch > fork_epoch` without a timing flag. |
| 5.1c | Several step relations cannot reach interesting states (app_witness no action from init, retained_history only tip advance, convergence never creates commits); further predicates are not invariants once actions are included. | Valid at baseline. | **Fixed (bounded).** Models were rewritten generatively: `app_witness` has `addBranch/addCommit/addWitnessMsg` reachable from `init`; `retained_history` has commit/app/witness/reclassify actions; `convergence` generates branches, commits, witnesses, messages and both clients; other models similarly expose `step`. `CHECK-INVARIANTS` executes all 41 predicates over `step`; all pass except the two expected-falsified observations. The audit's read-derived list (`P-WIT-WINDOW-01`, `P-CONV-SOURCE-EPOCH-01`, `P-RET-RECLASS-01`, `P-RET-APPWIN-01`, `P-REINIT-DEADLINE-01`, `P-REINIT-WELCOME-01`) passes bounded simulation. Limitation: bounded random simulation is non-exhaustive. |
| 5.2 | TLA+ not regenerated; `AllInvariants` absent in 8 models; convergence tautology; payload/agents have no TLA+. | Valid at baseline. | **Fixed.** `scripts/generate_tla.py --write/--check` compiles every non-types Quint model to `tla/generated/<model>.tla`; committed files now match fresh compilation 14/14; the legacy convergence tautology is gone; `agents.tla` and `payload_encoding.tla` now exist. TLA+ is a build/drift artifact only, not model-check evidence. |
| 5.3a | Convergence Apalache length reduced 10→3, needing ≥4 steps; soundness note silent. | Valid at baseline. | **Fixed by retirement.** Legacy Apalache/TLC configurations and their length reductions are retired and not admitted as evidence. Schema 3 bounds declare per-model `max_samples`/`max_steps`, `silent_downgrade_forbidden: true`, `universal_claim_requires_proof_scope: true`, and an explicit non-exhaustive soundness note per model. `validate_bounds.py` enforces these invariants (0 liveness models). |
| 5.3b | Declared constants (`clients: 2`, `branchDepthBound: 4`) did not describe the single-client legacy TLA+; `validate_bounds.py` did not cross-check them. | Valid at baseline. | **Fixed.** `validate_bounds.py` now extracts constants/set cardinalities from each model and `protocol/types.qnt`, cross-checks every declared constant, and reports `constants_checked` (including `convergence.clients == 2`, model count 14, mapped 41). `tla/cfg/bounds.schema.json` was updated from legacy v2 to schema v3 documentation of the active structure. |
| 5.4 | `P_CONV_LIVE_01` has no temporal operator and is violated in simulation; `CHECK-LIVENESS` runs legacy single-client model; `C-CONV-LIVENESS` relies on these. | Valid at baseline. | **Fixed misclaim (residual limitation).** `P_CONV_LIVE_01` model/property repaired and passes witness + bounded simulation; legacy `CHECK-LIVENESS` is retired. The declared temporal formula `EventuallySettled` is explicitly documented as not executed by the active pipeline; `C-CONV-LIVENESS` is scoped to bounded safety plus fair/unfair bounded reachability witnesses and `counts_for_assurance: false`. No unbounded temporal liveness proof is claimed. |
| 5.5 | Mutation gate: one patch per property run only against its own witness; no survivor/equivalent accounting; parse/typecheck failure counted killed; falsified-property mutants repair the model. | Valid at baseline. | **Fixed (residual limitation).** `scripts/mutation_gate.py` now separates typecheck-invalid mutants as `invalid_mutant` (not killed), separates the two expected-falsified properties as `control_kind: model-repair-control`, keeps 41 property mutants + 2 repair controls = 43/43 killed, and rejects equivalent-mutant waivers. PR gate runs the full registered mutant set. Residual limitation: each mutant is still killed only against its property's witness run (`run_witness`), not against bounded invariant simulation; this is disclosed in `README.md` and this ledger. |
| 5.6 | Evidence bundle is self-consistent SHA-256 only; check did not re-execute by default; tamper tests synthetic only; raw logs sorted/not kept. | Valid at baseline. | **Fixed (residual integrity limitation).** Evidence artifacts now require and validate `raw_stdout`/`raw_stderr` diagnostic logs (tampering/deleting them is tested); tamper tests now total 36, including a consistent report+hashes rewrite that is rejected semantically, and raw-log tamper/missing cases. `release_bundle.py --check` re-executes by default (`reexecuted: true`) and verifies report digest. Residual: integrity remains unsigned SHA-256 (`scheme: sha256-manifest`, `signed: false`, declared limitation); a fully consistent rewrite cannot be detected structurally without independent re-execution or an external signature, and no signing key is available/required by this repository. Re-execution is the authoritative defence. |

## 6. Fidelity findings

| # | Audit defect | Verification result | Remediation / explanation |
|---|---|---|---|
| H1 | Unknown component ids fail closed; upstream opaque-accepts while unrequired. | Valid at baseline. | **Fixed.** `protocol/components.qnt`: `updateOutcome` returns `opaque_updated` for unknown ids while unrequired (preserving entry) and `unsupported_requirement` only for required unknown ids; activation fails closed. `P_COMP_UNKNOWN_01` and witness now exercise opaque update; `P_COMP_ACT_01` uses all nonblank/occupied leaves. |
| H2 | Signature failure given `Invalidated`; auth failures stored as dispositions. | Valid at baseline. | **Fixed.** `protocol/inbound.qnt` `classifyMessage` returns pre-convergence rejections `invalid_signature` and `AuthorizationFailed` (not dispositions); `isDisposition` excludes them; oracle mirrors this. |
| H3 | Oracle marks losing-branch commits `invalidated` instead of deferred then stale. | Valid at baseline. | **Fixed.** `oracle/spec-ref/reference.py` marks commits retained on a non-selected eligible branch `deferred` while the branch can participate and `stale` once outside the rollback horizon/live tip; KAT-7 cross-checks normative losing-branch dispositions. |
| H4 | Oracle maps signature failure to `authorization_failed`. | Valid at baseline. | **Fixed.** `reference.py` returns no convergence disposition with category `invalid_signature` for signature failure, separate from `authorization_failed`; covered by KAT-1/KAT-7 cross-check. |
| H5 | Authorization evaluated against sets carried in the commit, not state. | Valid at baseline. | **Fixed.** `protocol/authz.qnt` `attempt` records `parent_members`/`parent_admins` from current state and validates against state, not commit-supplied sets; `P_AUTHZ_AUTH_01` checks accepted commits against the recorded candidate-parent sets and `applied`. Witness exercises admin/non-admin/removal/terminal paths. |
| H6 | `P_CONV_FORK_01` tautology (both fields from one input). | Valid at baseline. | **Fixed.** `P_CONV_FORK_01` now requires `fork_epoch <= base`, `tip_epoch > fork_epoch`, `canonical_prefix_len == base - fork_epoch`, and `commits.size() == tip_epoch - fork_epoch` over generated branches, not identical expressions. `property_checks.py` tautology checks pass. |
| H7 | `P_CONV_AGREE_01` compared one pure function with itself; frozen batch held ids only. | Valid at baseline. | **Fixed.** `cutoff` snapshots the full branch records into `frozen_branches` (`snapshotBranches`); `P_CONV_AGREE_01` compares resolved selected branch IDs across two clients with equal full frozen branch snapshots/base/anchor; witness runs both clients over two branches. |
| H8 | Canonical suffix never a candidate; raw depth compared across different fork epochs. | Valid at baseline. | **Fixed (with P-CONV-PART artifact withdrawn).** Branch records carry `base`, `fork_epoch`, `tip_epoch`, `canonical_prefix_len` and generated commit sets sized by depth; scoring uses tip−fork effective depth/priority/etc. within common base/anchor bounds. `P-CONV-PART-01` was re-derived so the prior uncounted-canonical-suffix artifact no longer reproduces: it now passes witness and bounded simulation and is no longer a finding. |
| H9 | `P_COMP_DET_01` checked an invented duplicate-update-id rule. | Valid at baseline. | **Fixed.** `components.qnt` models deterministic per-Commit updates with duplicate-component operations rejected as invalid (`invalid_duplicate_operation`) and applied updates recorded; `P_COMP_DET_01` checks applied-subset-of-updates, outcomes, latest applied value per component and duplicate rejection consistent with the model; witness verifies a duplicate component commit does not mutate entries. |
| H10 | "Non-blank leaf" redefined as leaf advertising ≥1 component. | Valid at baseline. | **Fixed.** `nonBlankLeaves(st) = st.leaves` (all occupied leaves), separate from `blank_leaves`; eligibility/activation properties ignore blank leaves and require every occupied leaf to advertise the id. |
| H11 | `P-WIT-POSTFORK-01` decided by a ghost flag no rule reads. | Valid at baseline. | **Removed / withdrawn.** `P-WIT-POSTFORK-01` was removed from properties/spec and claims; `protocol/app_witness.qnt` and `oracle/spec-ref/reference.py` derive witnesses as post-fork by definition (`branch_epoch > fork_epoch`) with no timing flag. `P_WIT_WINDOW_01` checks epoch window boundaries. |
| M1 | Lifecycle model has no `Unrecoverable` state. | Valid at baseline. | **Fixed.** `protocol/lifecycle.qnt` includes `Unrecoverable` state, entry from Stable/PendingPublish/Merging/Recovering, and repair transition to Stable; `P_LIFE_TRANS_01`/witness covers it. |
| M2 | Same-account Remove by non-admin rejected. | Valid at baseline. | **Fixed.** `authz.qnt` `same_account_remove` requires `0x800d` AccountDevices required, target leaf mapped to committer account and different from committer leaf, without an admin requirement; it is distinct from admin `remove`. Covered by `P_AUTHZ_AUTH_01` and witnesses. |
| M3 | SelfRemove drops whole account. | Valid at baseline. | **Fixed.** `self_remove` removes only `sender_leaf` (leaf-scoped); `Test_SelfRemoveLeafScoped` and authz witness verify only that leaf disappears while other account leaves remain and admin/non-admin constraints hold. |
| M4 | `P-LIFE-SUPPRESS-01` was a generic row-id dedup counter. | Valid at baseline. | **Fixed.** `lifecycle.qnt` `presentDisband` models one `group_disbanded` row per selected disband, suppresses member/admin removal presentation rows for the same commit, preserves leaf-removal evidence, and counts duplicate suppression; `P_LIFE_SUPPRESS_01` and witness assert these specific counters. |
| M5 | Authz terminalises on commit acceptance. | Valid at baseline. | **Fixed.** Terminal candidates (`disband`/`reinit`) are recorded as `Deferred` and pending, not applied; `selectTerminal` applies terminalization only on selection, and `dropPending` marks stale; `P_AUTHZ_TERMINAL_01` checks pending/terminal invariants. |
| M6 | ReInit by-reference shape accepted in active property. | Valid at baseline. | **Fixed.** `authz.qnt` requires `shape == "inline"` for `reinit`; by-reference/standalone ReInit attempts are rejected; witness includes rejected variants and `P_AUTHZ_AUTH_01` enforces inline shape. |
| M7 | Selection model omitted witness window; witnesses never exercised. | Valid at baseline. | **Fixed.** `convergence.qnt` carries per-branch witnesses with post-fork epoch window and witness score/quorum/override rules; `addWitness`/`addRandomWitness` exercise them; `app_witness.qnt` `P_WIT_WINDOW_01`, `P_WIT_QUORUM_01`, `P_WIT_DISTINCT_01`, `P_CONV_WITNESS_01` check window/scores/distinct accounts. |
| M8 | Depth decoupled from epochs; witness runs used impossible branches. | Valid at baseline. | **Fixed.** `addBranch` computes depth as `tip_epoch - fork_epoch` and generates commit sets of that size; branch specs/witness runs now use consistent epoch/commit/depth relationships checked by `P_CONV_FORK_01` and bounded simulation. |
| M9 | Retained-history model omits `MissingRetainedAnchor` and fork-horizon staleness. | Valid at baseline. | **Fixed.** `retained_history.qnt` models `retained_state_lost` → category `MissingRetainedAnchor`, disposition `Deferred`, lifecycle `Unrecoverable` (not stale), and fork horizon (`fork_epoch < anchor or > pass_base or pass_base - fork_epoch > MaxRewind`) → `Stale`; witnesses `PropertyWitness_P_RET_MISSING_ANCHOR_01` and `PropertyWitness_P_RET_FORK_HORIZON_01`, invariant `P_RET_ANCHOR_01`. |
| M10 | Payload model is ten booleans; "canonical" is an input flag. | Valid at baseline. | **Fixed (abstraction documented).** `payload_encoding.qnt` uses structured `RawPayload` (ordered top-level members, claimed id/content/kind/lengths, whitespace/escape/numeric style) and derives canonical/strict/lax acceptance through `decodeRule`; modes are `byte_strict`/`semantic_lax`. `P_PAY_CANON_01` and `P_PAY_STRUCT_01` pass witness and bounded simulation. The `semantic_lax` mode is explicitly documented as a model abstraction in `P-PAY-AGREE-01`/AMB-PAYLOAD-01. |
| M11 | Agents tags are a Set, so duplicate tags collapse. | Valid at baseline. | **Fixed.** `agents.qnt` uses ordered `List[Tag]`, preserves duplicate/repeated tags with `tagCount`/`singleValue`; models commentary tag semantics, exact 64-char lowercase key validation, and absent-options setting presentation. `P_AGENT_TAG_01`, `P_AGENT_KEY_01`, `P_AGENT_SETTING_01` pass. |
| M12 | Properties restate the transition predicate (authz, payload, selection order, quorum). | Valid at baseline. | **Fixed (residual limitation).** Payload properties independently re-express expected decode/structure checks and witness/delivery requirements; convergence selection/order/quorum/witness properties use independent `prop*` comparator/quorum re-expressions; authz properties check recorded commits against recorded parent state and applied effects rather than transient commit inputs. Residual: `P_AUTHZ_AUTH_01` still enumerates the authorization guard conditions over recorded commits (a relationally re-expressed transition predicate), not an independently derived specification oracle; this is disclosed here and all authz claims remain `counts_for_assurance: false`. |
| M13 | Draft reinit Welcome guard keyed on flag never cleared. | Valid at baseline. | **Fixed.** `protocol/reinit.qnt` `reinitActive(st) = reinit_info_present and psk_present`; `installGnew`, `abandonIfDue`, `dismissReinit` clear PSK/ReInitInfo; Welcome decision context is snapshotted at arrival; `P_REINIT_WELCOME_01` post-install witness verifies predecessor guard stops applying after G_new install. |
| A1 | `P-CONV-PART-01` was a model artifact (canonical suffix not counted; upstream shared-fork reading favors privileged tip). | Valid at baseline. | **Fixed / withdrawn as finding.** Corrected generative model counts canonical prefix/base and generates consistent commit sets; witness re-derived for partitioned shared-fork input; `P-CONV-PART-01` now passes both witness and bounded simulation; `expected_falsification` and spec state it is not a finding under the corrected model. |
| A2 | `P-CONV-DEPTH-01` witness single candidate; underlying point consistent with upstream but no clause requires the property. | Valid at baseline. | **Accepted / reported finding (non-assurance).** Retained as `expected_outcome: falsified`, reported among the 6 findings, with `expected_falsification` and soundness note explicitly stating it is an architectural observation about depth ordering, not an upstream-mandated invariant; it owns no obligations and its claim(s) have `counts_for_assurance: false`. Not hidden or counted as assurance. |
| A3 | `P-WIT-POSTFORK-01` ghost flag (see H11). | Valid at baseline. | **Removed / withdrawn.** Property, ambiguity, witness and claim linkage removed; post-fork witness condition is modeled directly (`branch_epoch > fork_epoch`) and checked by `P_WIT_WINDOW_01`/bounded simulation. |
| A4 | `P-PAY-AGREE-01` falsified by construction ("lax" mode exists only in the model). | Valid at baseline. | **Accepted / reported ambiguity observation (non-assurance).** Retained as `expected_outcome: falsified` and reported among findings; `expected_falsification` and soundness note explicitly state `semantic_lax` exists only as a model abstraction and the result is an ambiguity/abstraction observation, not an implementation defect. Cross-referenced to `AMB-PAYLOAD-01` and KAT-6. |
| A5 | Ambiguity probes are flag flips in one reference function, not independent implementations; `ambiguities.yaml` cites no upstream clause. | Valid at baseline. | **Fixed (labeling/removal; residual independence limitation).** Manufactured probes `AMB-LOSING-01` and `AMB-WITNESS-01` were removed (4 remain). Every entry in `spec/ambiguities.yaml` now has `upstream_refs` and a `variant_implementation` note stating variants are parameterized policy switches in `reference.py`, not independent implementations. `AMB-FORK-01` variants now distinguish `common_ancestor` (`prefix_min_epoch`) and `nested_parent` (`divergence_epoch`). Residual limitation: variants remain parameterized switches in one reference implementation rather than independently written implementations; this is explicitly declared. |
| A6 | `conformance/validate_trace.py` allowed a trace to select a spec-contradicting variant and be classified `matched`. | Valid at baseline. | **Fixed.** Trace validation accepts only allowed variant keys/values and rejects unsupported variant selections (`unsupported_variant_selection`); spec-contradicting variants were removed from `spec/ambiguities.yaml`; regression traces use supported variant selections. |

## 7. Coverage gaps

| # | Audit claim | Verification result | Remediation / explanation |
|---|---|---|---|
| G1 | Baseline totals: normative 191 mapped/588 uncovered; draft 31 mapped/419 uncovered. | Valid at baseline; totals re-derived. | **Fixed accounting; substantive coverage remains an accepted limitation.** Current totals from `spec/obligations.yaml`: total 1571 (normative 997, draft 574); mapped 207 normative / 0 draft; uncovered 1364 (normative 790, draft 574). `reports/coverage-report.md` and `report.json` state coverage is accounting, not assurance; the large substantive gap is explicitly reported. |
| G2 | All uncovered entries carry one boilerplate reason and expiry `2027-06-30`; expiry parsed but never enforced; uncovered affects no verdict. | Partially valid at baseline. | **Fixed enforcement (residual reason granularity).** `scripts/generate_spec_artifacts.py` now enforces review expiry: expired uncovered obligations fail the registry gate (as of 2026-12-31: 0 expired). Uncovered obligations are excluded from assurance/verdicts and reported with owner/blocker/expiry. Residual: reasons remain generic tracked-gap strings (normative default and draft default) rather than per-obligation custom blocker prose; disclosure is explicit in the registry/coverage report. |
| G3 | Normative documents with zero coverage (nostr, key-packages, durability, group-setup, encrypted-media, account-identity-proof-v2, mls-protocol, joining, nostr-routing, identity, authorization-proofs, etc.) and draft zero-coverage docs. | Valid at baseline; current extractor updates lists. | **Accepted limitation (explicitly reported).** `reports/coverage-report.md` and `report.json` enumerate zero-coverage normative (30 documents) and draft documents with counts, including the audit-cited documents; no property/model was created to cover them and none is counted as assurance. |
| G4 | 31 draft obligations mapped and counted inside "mapped: 222". | Valid at baseline. | **Fixed.** Draft obligations are always dispositioned `uncovered`; current mapped draft = 0; mapped totals contain only normative heuristic-unreviewed entries. Coverage note explicitly states draft obligations are hints only and never count as mapped coverage. |
| G5 | Keyword-regex mapping includes a bare `id`; a rule assigns whole property families (`P-COMP-ACT-01`/`P-COMP-UNKNOWN-01` 60 each); sample judged 10/65 faithful. | Valid at baseline; regex rules retained. | **Accepted limitation (relabeled, not counted).** Mapping remains keyword-regex ownership traceability; every mapped obligation now carries `reviewed: false`, `review_status: heuristic-unreviewed`, `assurance_counted: false`, and the report coverage summary records `mapped_substantively_reviewed: 0` and `mapped_heuristic_unreviewed: 207`. It is explicitly not substantive coverage or assurance. Per-clause human review (and narrowing bare-`id`/family-wide rules) was not performed; residual gap is reported as a limitation rather than hidden. |
| G6 | Eleven properties own no obligation: six P-AMB, P-CONF-TRACE-01, P-CONV-DEPTH-01, P-WIT-POSTFORK-01, P-INB-AUTH-01, P-PAY-AGREE-01. | Valid at baseline; list changed. | **Partially fixed / explicitly reported.** `properties_with_no_obligations` now lists 10: four P-AMB, `P-CONF-TRACE-01`, `P-CONV-DEPTH-01`, `P-PAY-AGREE-01`, and the 3 draft P-REINIT properties (draft obligations are uncovered). `P-INB-AUTH-01` now owns mapped obligations; `P-WIT-POSTFORK-01` was withdrawn. The remaining unowned properties are explicitly reported in `report.json`/coverage; not all are attributed to clauses. |
| G7 | Extractor: uppercase modals only and first modal per sentence (141 hide further keywords); fenced blocks skipped; `principles.md` and `security-considerations.md` hardcoded non-normative; retired-but-supported dropped; missed examples `transports/nostr.md:401`, `principles.md:18`, `app-components/agent-text-stream-quic-v1.md:23`. | Valid at baseline. | **Fixed (residual granularity limitation).** `scripts/spec_registry.py` modal regex is case-insensitive (MUST/MUST NOT/SHOULD/SHOULD NOT/MAY) and records all matched modal keywords in `modalities` (still one sentence-level obligation, not split per modal — documented); fenced blocks are retained; `scripts/clause_hash.py` derives document status from the `Status:` line, no longer hardcodes principles/security-considerations non-normative, and keeps retired+supported documents normative. Regenerated registries include `principles.md` (27 normative), `security-considerations.md` (43 draft), and the cited missed examples; totals rose to 1571 (997 normative/574 draft); 0 expired. |
| G8 | Models bound to nothing: publication, welcome, identity, keypackages. | Valid at baseline. | **Accepted limitation (explicitly reported).** `unclaimed_models` in `report.json`/`coverage_report.py` now explicitly lists `identity`, `keypackages`, `publication`, `welcome`; they remain unclaimed by properties/claims and are not counted as assurance. Binding them to new properties/claims was not performed. |

## 8. Conformance, oracle and security artifacts

| # | Audit claim | Verification result | Remediation / explanation |
|---|---|---|---|
| K1 | Conformance is self-referential; traces generated by reference oracle and validated against same oracle; only reference-conforming-adapter supported; mdk/android/ios/ts unsupported. | Valid at baseline. | **Fixed labeling / Accepted scope limitation.** `P-CONF-TRACE-01` is `reference-oracle-self-test` evidence and `C-CONFORMANCE` is `proposed` with `counts_for_assurance: false`; report/docs state the corpus self-tests the reference oracle/validator/fixtures and exercises no implementation. Adapter registry explicitly marks only `reference-conforming-adapter` supported and all real implementations plus synthetic fixtures `unsupported` with reasons. No implementation conformance is claimed. |
| K2 | Synthetic regression traces carry implementation provenance (`adapter_id: mdk`, MDK commit); `implementation_tree_digest` is hash of a string. | Valid at baseline. | **Fixed.** `scripts/generate_regressions.py` stamps synthetic traces with `adapter_id: synthetic-defect-fixture`, `implementation_commit: synthetic-fixture`, `implementation_tree_digest: synthetic-defect-fixture-tree` (before) and `reference-conforming-adapter`/`reference-model`/`reference-oracle-tree` (after); no MDK commit/id is stamped. `conformance/generators/scenarios.py` marks base headers `synthetic_only: true` and uses `not-applicable:reference-oracle-or-fixture` when no digest is supplied. |
| K3 | `C-CONFORMANCE` active with zero obligations and counts as assurance. | Valid at baseline. | **Fixed.** `C-CONFORMANCE` is now `status: proposed`, owns no obligations, and has `counts_for_assurance: false`; the report's 11 active claims are assurance-false. `property_checks.py` rejects active claims with no obligations unless the properties are explicitly ambiguity/self-test kinds, and report gating never counts this evidence class as assurance. |
| K4 | "Independent" checker re-hardcodes reference tables and is invoked once; independence is regex over import lines; KATs cite no upstream text; KAT-4..9 only toggle a flag. | Valid at baseline. | **Fixed (residual limitation).** `oracle/spec-ref/test_known_answers.py` now records upstream citations for KAT-1..10; KAT-4 and KAT-7 assert normative post-fork witness and losing-branch dispositions using `independent_checker.cross_check` (also exercised on KAT-1); KAT-10 explicitly documents the lexical non-import scan as a lightweight guard, not structural independence. Residual: `independent_checker` remains a compact cross-check implementation in the oracle directory, not a separately authored full oracle; this is disclosed. KAT-5/6/8/9 are labeled ambiguity probes. |
| K5 | Tamarin/Lean outside `verify_all` and cannot run from clean clone; `C-SEC-01` active on draft pairing doc; pairing lemmas hold by construction; Lean tie-break not upstream; independent-evaluation report provenance weak; MDK probe evidence no commit; stale reports conflict. | Valid at baseline. | **Fixed runners/claims/docs (residual manual limitation).** Lean/Tamarin runners resolve tools via hermetic descriptor/bundle, accept `--json`, return structured `unsupported` exit 2 if tools missing; Lean checks 3/3 pass; Tamarin C-SEC-03 8/8 + mutation controls 5/5 killed. `lean/Selector.lean` now compares exactly the six upstream selection criteria (`effective depth, quorum, witness score, priority, committer, digest`) with no invented tie-break. All legacy v1 claims including `C-SEC-01/02/03` and `C-LEAN-01..03` are `status: deprecated` (0 active); `C-SEC-01` is also `draft: true`, `normative: false` and its legacy evidence reason is explicit. `reports/independent-evaluation-report.md` and `reports/evaluation-evidence/README.md` carry provenance-limitation banners; `reports/coverage-report.md` and `reports/completion-package.md` are updated/superseded with banners; security/M5 reports carry historical/non-assurance status banners. Residual limitation: Lean/Tamarin are still manual artifacts outside `verify_all` and not active assurance; the external MDK pairing mutation harness is not reproducible from this repository (disclosed); legacy pairing lemmas/controls are historical only. |

## 9. Pipeline integrity

| # | Audit claim | Verification result | Remediation / explanation |
|---|---|---|---|
| I1 | Outcome handling is fail-closed: timeouts inconclusive, missing tools unsupported, missing markers failed; property ok only when outcome equals expected; no waiver/cached path; falsified claims not assurance. | Verified valid (positive finding). | **Retained.** Current verifier/report keep these fail-closed rules; all active claims remain assurance-false; unsupported/missing tools return structured unsupported rather than pass. |
| I2 | Offline asserted, not enforced: `--offline` parsed but never read; socket guard parent only. | Valid at baseline. | **Fixed.** `verify_all.py` requires `--offline` for verify/write-evidence/verify-evidence (exits 2 otherwise), installs parent socket guard (connect/connect_ex/create_connection/getaddrinfo/gethostbyname blocked), and propagates `scripts/_offline_guard/sitecustomize.py` to child Python processes via `PYTHONPATH` when `MARMOT_OFFLINE=1`; child ambiguity runs pass `--offline`; proxy env vars are forced to a dead local proxy for non-Python tools. Verified running verify mode without `--offline` exits 2. |
| I3 | Toolchain pin hashes launchers only (Apalache wrapper, java launcher), not jar/JDK payload. | Valid at baseline. | **Fixed.** `toolchain-descriptor.json` declares `payload_path` for `quint` (`quint/node_modules`), `java` (`jdk-21`), `apalache` (`apalache-0.62.4/apalache`), `tamarin` and `maude`. `scripts/hermetic.py` hashes the full payload tree (`payload_sha256`, `payload_file_count`), verifies it against the offline manifest, and the SBOM check deterministically inventories licenses from the manifest without depending on host-resolved tools (10 components). Toolchain manifest/descriptor/SBOM regenerated; `hermetic.py --check` ok. |
| I4 | CI can be green with full verification skipped when repository vars unset; PR gate runs no model checker and 2/44 mutants. | Valid at baseline. | **Partially fixed / accepted limitation.** PR gate now runs the deterministic SBOM check (computed from the committed offline manifest, not host-resolved tools), bounded invariant simulation over all registered predicates, the full 43-mutant gate, ambiguity/KAT/conformance/corpus/regression/typecheck/adapter-contract/affected-claim checks, and fails no step. Legacy model checkers are retired, so there is no model-checker step; TLA compile-drift runs in `verify_all`/deep. Deep/weekly run full verify/write-evidence/verify-evidence/tamper/release checks when the pinned archive variables are configured; however this repository has no toolchain archive variables/nor Linux-pinned archive configured, so deep/weekly currently emit an explicit skip notice and step summary when both vars are unset (rather than failing CI red); partial configuration and configured-but-missing/altered archives fail closed. Full hermetic deep/weekly verification therefore remains unexecuted until the repository archive variables are configured; this is an explicit limitation, not silent skip (formal-pr still runs required checks). |

## 10. Blocked and unverified

| # | Audit item | Verification result | Remediation / explanation |
|---|---|---|---|
| U1 | Lean proofs (3 files) blocked on gitignored `toolchain.lock`. | Valid at baseline. | **Fixed runners.** Lean checks pass 3/3 under Lean 4.33.1 via hermetic descriptor resolution; still manual/out-of-band (not in `verify_all`, not active assurance). |
| U2 | Tamarin lemmas (21+74+8) and mutation controls blocked on `toolchain.lock`; pairing controls live in external MDK tree. | Partially valid at baseline. | **Fixed runners/claims; residual external limitation.** Runners resolve hermetically, support `--json` and structured unsupported; `C-SEC-03` verified 8/8 lemmas and 5/5 mutation controls killed in remediation. Pairing mutation controls still depend on the external MDK harness and are not reproducible from this repo; disclosed. Legacy Tamarin/Lean claims are deprecated (0 active) and not active assurance; Lean/Tamarin remain manual. |
| U3 | Any claim about MDK, Android, iOS, TypeScript behaviour unverifiable (no impl source/adapter). | Verified valid scope limitation. | **Accepted limitation.** No implementation conformance claim; adapter registry marks them `unsupported` with reasons; README/report explicit non-claims retained. |
| U4 | Legacy claims in `claims/claims/*.yaml` (34 active) rely on gitignored/absent `evidence/`. | Valid at baseline. | **Fixed.** All 37 legacy v1 claims are `status: deprecated` with explicit uncovered evidence reason (0 active); `validate_claims.py` passes 37 claims (0 active); `C-SEC-01` additionally `draft: true`, `normative: false`. Legacy evidence remains absent and is not used. |
| U5 | Byte-level `quint compile` diff against committed TLA+ not run; structural mismatch confirmed instead. | Valid at baseline. | **Fixed.** `scripts/generate_tla.py --check` compiles all 14 current Quint models and byte-compares committed TLA+; 14/14 match (`CHECK-TLA-DRIFT` in `verify_all`). |
| U6 | Violations listed as "derived by reading" not executed. | Valid at baseline. | **Fixed (bounded).** `scripts/invariant_checks.py` executes all 41 Quint predicates as invariants over their model's `step` relation with deterministic bounded simulation using the offline TypeScript backend; the previously read-derived predicates pass. Outcomes: 39 passed, 2 expected falsified (`P-CONV-DEPTH-01`, `P-PAY-AGREE-01`); non-exhaustive limitation remains. |
| U7 | Line citations from delegated review spot-checked, not all re-read. | Verified valid (audit limitation). | **Not an issue.** Upstream-cited clauses used in remediation (H1-H11, M1-M13, ambiguity refs) were re-read during verification; audit citation limitations do not require repository changes. |

## 11. Explicit non-claims

| # | Audit non-claim | Verification result | Remediation / explanation |
|---|---|---|---|
| N1 | Bounded model checking is not general correctness; at baseline it did not even apply to registered properties. | Valid at baseline. | **Updated non-claim retained.** Bounded invariant simulation now applies to the registered predicates, but it is non-exhaustive and not assurance; trace witnesses establish only concrete traces. All claims have `counts_for_assurance: false`; docs state no general correctness proof. |
| N2 | Nothing in repository is evidence about Rust/OpenMLS/FFI/storage implementation. | Valid scope limitation. | **Retained.** Explicit non-claim in README/report; adapters unsupported; conformance evidence relabelled reference-oracle self-test. |
| N3 | No cryptographic, privacy or universal protocol claim is established. | Valid scope limitation. | **Retained.** Explicit non-claim; Tamarin/Lean manual/not active assurance; legacy security claims deprecated; computational/privacy scope excluded. |
| N4 | A passing pipeline shows internal consistency/reproducibility, not protocol satisfaction or model fidelity. | Valid scope limitation. | **Retained.** Current report prints assurance statement and non-claims; gap/mapping limitations are reported; pipeline greenness is not presented as protocol correctness. |

## 12. Recommended order of repair

| # | Audit recommendation | Status | Evidence / explanation |
|---|---|---|---|
| R1 | Check each `P_*` as an invariant over `step` (`quint verify` or TLC on freshly compiled TLA+) and make `step` reach hard cases. | **Partially adopted (bounded).** | `CHECK-INVARIANTS` runs all 41 Quint predicates as bounded random invariants over model `step` relations with deterministic declared bounds; models were made generative/reachable. Exhaustive `quint verify`/TLC is not used (legacy TLC retired); simulation is non-exhaustive and does not count as assurance. |
| R2 | Regenerate TLA+ from current Quint in-pipeline and fail on drift. | **Fixed.** | `scripts/generate_tla.py --write` is the only regeneration path; `--check` runs in `verify_all` as `CHECK-TLA-DRIFT` and fails on any byte drift; 14/14 match. |
| R3 | Fix contradictions in section 6 (H1-H5 first). | **Fixed (M12 residual).** | H1-H11 and M1-M13 addressed in models/properties/oracle per section 6; M12 partially fixed with residual explicitly documented; models pass bounded simulation and property checks. |
| R4 | Replace regex mapping with per-clause review; stop counting draft obligations as mapped. | **Partially adopted.** | Draft obligations are never mapped (0 mapped draft). Per-clause review was not performed: all 207 mapped obligations are explicitly `reviewed: false`/`heuristic-unreviewed`/`assurance_counted: false` and reported as non-assurance; substantive coverage gap accepted and disclosed. |
| R5 | Relabel evidence classes: single-trace results are not `model-checked-bounded`; self-oracle results are not `implementation-conformance`. | **Fixed.** | Report uses `trace-witness`, `bounded-simulation-invariant`, `reference-oracle-self-test`, `ambiguity-probe`; `P-CONF-TRACE-01` is self-test; no current claim counts as assurance. |
| R6 | Bring Lean and Tamarin into the pipeline or remove them from claims. | **Fixed by claim removal (manual runners retained).** | Legacy claims `C-SEC-01/02/03` and `C-LEAN-01..03` are deprecated (0 active), so no active claim depends on Lean/Tamarin. Runners work from hermetic descriptor and return structured unsupported when tools are missing, but remain manual/out-of-band outside `verify_all` and are not active assurance. |

## Residual limitations and non-remediations (summary)

1. **No exhaustive proof or model checking.** All registered predicates are checked by concrete trace witness plus non-exhaustive bounded random invariant simulation; all 15 claims have `counts_for_assurance: false`. No universal protocol correctness claim is made.
2. **Substantive obligation coverage is not achieved.** 1364/1571 obligations remain uncovered (790 normative, 574 draft); all 207 mapped are heuristic keyword-regex, `reviewed: false`; 30 normative documents have zero coverage; 10 properties own no obligations; 4 models (`identity`, `keypackages`, `publication`, `welcome`) are unclaimed. These are explicitly reported, not counted as assurance.
3. **Mutation gate is witness-level only.** It kills/classifies all 43 registered mutants and separates invalid mutants and model-repair controls, but each mutant is tested only against its property's single witness, not bounded simulation.
4. **Evidence bundle is unsigned.** SHA-256 manifest consistency cannot detect a fully consistent rewrite by itself; integrity relies on default independent re-execution (`release_bundle.py --check`, `verify-evidence`) or an external signature. The limitation is declared in the manifest.
5. **No live implementation conformance.** No MDK/Rust/OpenMLS/Android/iOS/TypeScript implementation is built or exercised; conformance is reference-oracle/self-test evidence only.
6. **Lean/Tamarin are manual out-of-band artifacts.** Verified runs exist (Lean 3/3; Tamarin C-SEC-03 8/8 + 5/5 controls), but they are outside `verify_all`, not active assurance, and the external MDK pairing mutation harness is not reproducible from this repository.
7. **Retained findings are reported, not "fixed" away.** `P-CONV-DEPTH-01` (depth-ordering architectural observation) and `P-PAY-AGREE-01` (semantic-lax model abstraction) remain expected-falsified findings; four ambiguity probes remain unresolved disagreements. None counts as assurance.
8. **M12 residual.** `P_AUTHZ_AUTH_01` still enumerates authorization guard conditions over recorded commits rather than an independently authored oracle; documented as a residual property-design limitation.
9. **Deep/weekly full CI verification requires configured toolchain archive variables.** Repository variables `MARMOT_FORMAL_TOOLS_URL` and `MARMOT_FORMAL_TOOLS_SHA256` are not configured in this repository (and the committed manifest pins the local macOS tool bundle), so `formal-deep`/`formal-weekly` emit an explicit skip notice instead of failing red when both are unset; partial configuration or configured-but-missing/altered archives fail closed. The required `formal-pr` gate runs bounded invariants, full mutation gate, TLA-independent checks, conformance and registry checks on every push/PR.
10. **Not every historical report was rewritten.** The audit-cited stale reports (`reports/coverage-report.md`, `reports/completion-package.md`, `reports/independent-evaluation-report.md`, `reports/M5-security-proofs.md`, `security/*.md`, `reports/evaluation-evidence/README.md`) and `reports/migration-format-v2.md` were updated or carry superseded/status banners. Other legacy v1 milestone reports remain historical records; legacy v1 claims are deprecated and no active claim or `verify_all` evidence depends on them.

## Verification commands

Run from a clean worktree snapshot (the real repo working tree is intentionally uncommitted):

```bash
export PATH=/Volumes/SSD/git/marmot/.formal-tools/jdk-21/bin:$PATH
export MARMOT_FORMAL_TOOLS=/Volumes/SSD/git/marmot/.formal-tools
python3 scripts/generate_spec_artifacts.py --check
python3 scripts/property_checks.py --self-test --json
python3 scripts/property_checks.py --json
python3 scripts/validate_bounds.py --json
python3 scripts/generate_tla.py --check --json
python3 scripts/invariant_checks.py --json --jobs 8
python3 scripts/mutation_gate.py --json --jobs 8 --timeout 90
python3 scripts/verify_all.py --mode verify --baseline HEAD --offline --json
python3 scripts/verify_all.py --mode write-evidence --baseline HEAD --offline --out-dir /tmp/ev --evaluation-dir /tmp/eval --json
python3 scripts/verify_all.py --mode verify-evidence --bundle /tmp/ev --offline --json
python3 scripts/verify_all.py --mode tamper-tests --json
python3 scripts/release_bundle.py --root . --evidence-bundle /tmp/ev --out-dir /tmp/release --baseline HEAD --json
python3 scripts/release_bundle.py --check --bundle /tmp/release --json
```

Manual/out-of-band checks (not part of `verify_all` or active assurance):

```bash
python3 scripts/run_lean_checks.py --json
python3 scripts/run_tamarin_checks.py --claim C-SEC-03 --json
python3 scripts/run_tamarin_mutation_controls.py --claim C-SEC-03 --json
```

Expected final results are recorded in "Current authoritative result summary"; digests are generated per clean snapshot and should be read from the produced evidence bundle/report.

## Second-round remediation (response to `marmot-verification-reaudit.md`)

Date: 2026-12-31. Numbers below come from the verification run recorded in the commit that adds this section.

### Models and properties

| Area | Re-audit finding | Change |
|---|---|---|
| Convergence | Canonical suffix never a candidate; both selection branches `Accepted`; `step` omitted passes, messages, parents and sweeps; rejection categories stored as dispositions; ghost fields; properties copied the model's functions | `protocol/convergence.qnt` rewritten. Chains fork from a real canonical chain and the current canonical suffix always competes. Dispositions are accepted / deferred / stale / invalidated; invalid signature, authorization failure and invalid encoding are rejection categories with no disposition. `step` contains every action. Properties in `properties/convergence_properties.qnt` are stated over recorded state using shared commit paths and one integer ranking key; they do not call the model's comparator or eligibility function. |
| `P-CONV-PART-01` | Reported `passed`; independent simulation violated it | Registered `expected_outcome: falsified`. Two clients that receive the same two chains in different orders end quiescent on different canonical chains, because the rollback-horizon rule (`convergence.md` L265-279) is applied against a pass base that the first adopted chain has already moved. This is a result about this model of L139-142 and L265-279 and is recorded for upstream review, not as a confirmed upstream defect. The unrestricted simulation does not reach the state at the declared bounds, so a restricted schedule (`initPartition` / `partitionStep`, a subset of `step` behaviours) is registered for it. |
| `P-CONV-DEPTH-01` | Single-candidate witness with free flags | Two-candidate witness: the canonical suffix carrying a privileged removal loses to a longer self-update-only chain. Kept as an observation; upstream L153-155 does not guarantee otherwise. |
| Payload | Alphabetical key order invented; `P-PAY-AGREE-01` false by definition | Invented rule and decode modes removed; `P-PAY-AGREE-01` and its mutant withdrawn. |
| Authz, components, retained history, lifecycle, agents, app witness, inbound, reinit | Rules that contradict or are absent from upstream, unreachable actions, properties that cannot fail | Models and property modules rewritten; every action is in `step`; one model fault found and fixed on the way (reinit kept the PSK when settling at the deadline). |
| Vacuity | Several properties held only because their premise was unreachable | Each simulated property registers a `nonvacuity_predicate`; the pipeline fails a passing property whose predicate is not reached. |
| Stale stubs | `properties/{authz,convergence,lifecycle,reinit,retained_history}.qnt` did not typecheck | Deleted; legacy references repointed. |

### Oracle, conformance, extractor

- Oracle disposition and depth rules corrected with upstream line citations; the independent checker is a separate table-driven implementation; known-answer citations are checked against `spec-source`.
- `AMB-FORK-01` and `AMB-TIP-01` withdrawn as not ambiguous upstream, with their properties and variants. `AMB-PAYLOAD-01` and `AMB-REINIT-01` remain.
- `REG-M-02` inversion fixed; selecting a registered variant can no longer be classified `matched`.
- Extractor counts only uppercase BCP-14 keywords, one obligation per occurrence; `changes.md` excluded. Mapping rules are exact phrases with a match ceiling. Totals: 1470 obligations, 946 normative, 524 draft, 41 mapped, 1429 uncovered (was 1571 / 207 mapped). The drop in mapped obligations is the removal of token-level false matches.
- `C-RETAINED` and `C-AGENTS` now own no mapped obligation and are demoted to `draft`.

### Pipeline

- Simulation bounds raised to 2000 samples x 20 steps on seeds 7, 11 and 20261231, with floors enforced by `validate_bounds.py`; evidence validation requires a no-violation result on every seed and a reached non-vacuity predicate.
- Evidence class `proved-under-assumptions` requires a proof checker; a YAML scope label no longer grants it. `expected_outcome` may only be `passed` or `falsified`.
- Mutation gate counts a kill only for a failed expectation (QNT508 / QNT511 / QNT513), not for an evaluation error.
- Retired scripts no longer crash with a `SyntaxError`; an unknown Tamarin `--claim` fails; `verify_all.py --only` output is marked `partial`; the README evidence command writes outside the tree.

### Not fixed

- No exhaustive or symbolic model checking. All Quint evidence is bounded random simulation plus concrete witnesses; no property counts as proved.
- 1429 of 1470 extracted obligations are uncovered; all 41 mappings are `reviewed: false`.
- The oracle does not synthesize the retained canonical suffix as a candidate.
- Conformance exercises the reference oracle against itself; no implementation is tested.
- Some properties restate upstream decision tables (components, reinit Welcome) or use a known-answer table (payload id) rather than an independent derivation.
- The offline guard covers Python processes only; CI deep jobs still pin macOS tool hashes.
- Legacy `protocol/mutants/*.qnt` and `claims/` target earlier model text and are not evidence.

## Phase 1 — obligation triage (2026-12-31)

Date: 2026-12-31 (UTC). Work item 1 of `formal-spec-completion-instructions.md`.

### Changes

- **Registry schema v3** (`scripts/spec_registry.py`, `scripts/generate_spec_artifacts.py`, `scripts/property_checks.py`, `scripts/report.py`, `scripts/coverage_report.py`): dispositions are now `verified`, `tested`, `inherited`, `out-of-scope`, `uncovered`; added `triage_class` (`state-machine`, `crypto`, `encoding`, `interop`, `advisory`, `meta`), `reviewed`, `reviewer`, `reviewed_at`, `agent_checked`, `property_ids`, `conformance_case_ids`, `inherited_from`, `reason`, and triage status. Untriaged normative obligations now fail validation (`UNTRIAGED_NORMATIVE`); verified obligations with no property warn (`VERIFIED_UNOWNED`) until Phase 3; tested/inherited/out-of-scope require their respective fields; property ownership and claim ownership come only from verified triage records.
- **Triage input** `spec/obligations-triage.yaml` (946 initial records + 135 declarative-gap records; every record bound to `sentence_sha256`, all `reviewed: false`, `agent_checked: true`, reviewer `agent-triage`). Report generated into `spec/obligations.yaml` (schema 3), `spec/properties.yaml`, `spec/claims.yaml`.
- **Extractor gap (ADR-007)**: added `DECLARATIVE_RE` for keywordless mandatory rules ("is invalid", "is rejected", imperative "Reject", "Require", table cells and numbered-step verbs) with new modality `DECLARATIVE`. Existing obligation ids keep 1..K keyword numbering; declarative ids are numbered after K, so all 946 prior ids and sentence-hash bindings are unchanged. New count: 1470 -> 1711 total; normative 946 -> 1081 (+135), draft 524 -> 630 (+106).
- **Legacy mapping review (ADR-008)**: all 41 legacy mappings re-read against property statements/Quint bodies. 36 verified obligations keep property ownership. Removed 5 wrong links: canonical-encoding L84-85 and L85-86 were mapped to P-PAY-CANON-01, which asserts the opposite (accepts JSON spelling variants); both reclassified `tested`/encoding. Removed convergence L24-27 from P-CONV-LIVE-01 (bounded safety, no temporal liveness), convergence L231 from P-CONV-PARENT-01 (does not assert ignoring transport parent metadata), admin-policy L84 from P-AUTHZ-AUTH-01 (commit validation, not standalone proposal sender authorization). Removed P-CONV-CLOCK-01 from convergence L288-290 (kept P-WIT-WINDOW-01). Added P-COMP-DET-01 beside P-AUTHZ-COUPLE-01 on group-lifecycle L52-53 (dictionary-entry presence).
- **Retired `spec/obligations-review.yaml` (ADR-009)**: extraction no longer reads its phrase rules or default-uncovered block; defaults moved to `obligations-triage.yaml`. The file is retained with a RETIRED banner and no longer affects mappings.
- **Claims**: `C-CONV-LIVENESS` downgraded `active -> draft` because P-CONV-LIVE-01 no longer owns a verified obligation (Phase 4 restores it when a temporal liveness property exists). `C-RETAINED` and `C-AGENTS` remain draft (Phase 2 step 4).
- **Reports**: `reports/coverage-report.md` regenerated with dispositions, triage classes, per-document table and verified-owned/unowned counts. `conformance/corpus/regressions/REG-M-{01,04,06,07,12}.json` regenerated by `generate_regressions.py` to drop the removed convergence L231 obligation link.

### Counts (agent triage; no human review)

- Normative obligations: **1081** — verified **665**, tested **151**, inherited **0**, out-of-scope **265**, uncovered **0**.
- Draft obligations: **630** — all draft-excluded/uncovered (not assurance).
- Total: **1711**.
- Normative triage classes: state-machine 638, crypto 33, encoding 135, interop 13, advisory 137, meta 125.
- Verified obligations owned by a property: **36**; not yet owned: **629** (Phase 3/4).
- Human-reviewed triage records: **0** (agent_checked 1081).

### Validation state

- `generate_spec_artifacts.py --check`: ok; `property_checks.py --json`: ok, 0 errors; `property_checks.py --self-test`: ok.
- `validate_bounds.py`, `model_typecheck.py`, `generate_tla.py --check`, `generate_regressions.py`, `generate_scenarios.py`: all ok.
- `ambiguity_check.py --all --offline`: ok (2 probes differ as registered: AMB-PAYLOAD-01, AMB-REINIT-01).
- `mutation_gate.py`: 42/42 killed, 0 survived.
- `invariant_checks.py`: ok, outcome passed, 40 property results, 0 unexpected violations, 0 expected-outcome mismatches, 0 errors (bounded simulation, 2000 samples x 20 steps, seeds 7/11/20261231 on declared properties).
- Full `verify_all.py` run follows the Phase 1 commit (it refuses a dirty tree).

### Not done in Phase 1

- 629 verified obligations still lack a property (Phase 3); 151 tested obligations still lack conformance cases (Phase 6).
- No exhaustive/inductive/proved evidence yet (Phase 4); liveness not yet checked (Phase 4).
- No human sign-off on any triage record or mapping (Phase 9 review packets).
- The Phase 2 known-defect list (oracle canonical suffix, differential oracle-vs-Quint, table-restating properties, claim restoration, stale banners, deterministic `as_of`, offline guard for node/java/lean/tamarin) is still open

## Phase 2 — repair known fidelity defects (2026-12-31)

Date: 2026-12-31 (UTC). Work item 2 of `formal-spec-completion-instructions.md`.

### Changes

- **Oracle canonical suffix.** `oracle/spec-ref/reference.py` now enters the retained
  canonical suffix as a synthetic candidate branch `canonical` in every convergence
  pass (shared fork = earliest eligible divergent fork, convergence.md L165-168, L236,
  L255-258; tie keeps canonical). `independent_checker.py` computes the same candidate
  independently (no import from `reference.py`). Added KAT-12 (canonical suffix wins on
  depth from shared fork) and KAT-13 (canonical suffix loses to a longer branch) with
  upstream citations; KAT-1..13/14 tests pass. Scenario generator now supplies explicit
  canonical tip metadata (`tip_priority: privileged`, `tip_committer: a0`,
  `tip_digest: 0`, `witnesses: []`). Both oracle and `protocol/convergence.qnt` now
  classify an app message outside the retained app-payload window as stale before
  payload rejection (retained-history.md L79; convergence.md L402).
- **Oracle/model differential.** New `scripts/oracle_model_differential.py` runs
  `quint run --out-itf` on `protocol/convergence.qnt` for seeds 7/11/20261231
  (10 samples x 30 steps, typescript backend), converts recorded frozen batches and
  post-apply views into oracle scenarios, and fails on any disagreement in selected
  branch (including canonical suffix), tip, disposition, rejection category, delivered
  set or projection; it also runs `independent_checker.cross_check`. Last run:
  `ok: true`, 3 traces, 93 states, 8 selection checks, 5 disposition checks, 3
  non-quiescent skips, 0 errors. Wired as `CHECK-ORACLE-MODEL-DIFFERENTIAL` in
  `scripts/verify_all.py` and `scripts/validate_evidence.py`.
- **Table-restating properties.** `properties/components_properties.qnt` now holds the
  single upstream id-class table (app-components/README.md L328-L336) with its
  citation; `protocol/components.qnt` no longer carries `Registered`/`AlwaysOwned`
  and receives class metadata through a setup `configure` action (used by witnesses
  and `simulation_init: configuredInit`). Outcomes are derived in the property from the
  requirement table + candidate parent and the model computes from configured state;
  `CommitRecord` records `required_after` to prove updates do not change the required
  list. `properties/reinit_properties.qnt` now states `P_REINIT_WELCOME_01` through a
  requirement-derived `expectedNonReinitOutcome` built from the three numbered rules
  (reinit.md L200-231) including the trusted hand-off case. `properties/payload_properties.qnt`
  replaces the `IdKnownAnswers` lookup table with `expectedEventId` derived over the
  other canonical members (application-messages.md L31-35, L63).
- **Claims without obligations.** Extended `C-RETAINED` property list with
  `P-CONV-DISP-01`, `P-INB-STALE-01`, `P-CONV-CLOCK-01`, `P-CONV-SOURCE-EPOCH-01`;
  attached `features/agents-in-chats.md#common-rules@L83-L84/2` and
  `#common-rules@L88-L89/4` to `P-AGENT-TAG-01`. After regeneration `C-RETAINED` owns
  6 verified obligations and `C-AGENTS` owns 2; both remain `draft` because all triage
  records are `reviewed: false` (restore to active only once human-reviewed).
- **Stale artifacts (ADR-010).** `protocol/mutants/*.qnt` (25 files), all YAML files
  under `claims/`, and `claims/claim.schema.json` carry SUPERSEDED banners;
  `claims/README.md` and `decisions/ADR-010-supersede-legacy-artifacts.md` added and
  indexed. `hermetic.input_files()` no longer hashes `claims/*.yaml`/`claims/*.json`
  and now hashes `scripts/_offline_guard/*.py` and `*.js`. No script on the
  `verify_all.py` path reads `protocol/mutants/` or legacy `claims/`.
- **Determinism.** `scripts/generate_spec_artifacts.py` derives `as_of` from the
  baseline commit date (`git show -s --format=%cs HEAD`), reporting
  `as_of_source: baseline-commit`; `--as-of` override remains explicit.
- **Offline guard.** `scripts/_offline_guard/offline_guard.js` is preloaded into
  Node/Quint child processes via `NODE_OPTIONS=--require` when `MARMOT_OFFLINE=1`,
  denying non-loopback socket connects and DNS resolution fail-closed. Java, Lean and
  Tamarin remain proxy-poisoned only and are recorded as advisory in the
  `CHECK-TOOLCHAIN` evidence details under `offline_guard` (no OS-level network
  isolation). Node guard tested against Quint typecheck under `MARMOT_OFFLINE=1`.
- **Regenerated artifacts:** `spec/{obligations,properties,claims}.yaml`,
  `tla/generated/{components,convergence}.tla`, conformance corpus (180 cases),
  regression traces/ledger (21 regressions, 35 negative controls),
  `reports/coverage-report.md`.

### Validation state

- `generate_spec_artifacts.py --check`: ok, `as_of 2026-12-31` from baseline commit;
  obligations 1711 (normative 1081, draft 630); normative verified 665, tested 151,
  inherited 0, out-of-scope 265, uncovered 0; verified owned by property 38 (was 36).
- `property_checks.py --json`: ok, 0 errors; `--self-test`: ok. `validate_bounds.py`:
  ok (components constants cross-checked as `AllComponents: 4`). `model_typecheck.py`:
  passed 25 modules. `generate_tla.py --check`: 14/14 no drift.
- `oracle/spec-ref/test_known_answers.py`: ok (14 tests including KAT-12/13).
  `oracle_model_differential.py --json`: ok, 0 errors (counters above).
- `ambiguity_check.py --all --offline`: ok (AMB-PAYLOAD-01, AMB-REINIT-01 differ as registered).
- `generate_scenarios.py --check`: 180 cases; `generate_regressions.py --check`:
  21 regressions, 35 negative controls.
- `mutation_gate.py`: 42/42 killed, 0 survived, 0 invalid. `invariant_checks.py`: ok,
  outcome passed, 40 property results (38 passed, 2 expected falsified:
  P-CONV-DEPTH-01, P-CONV-PART-01), 0 unexpected violations, 0 expected-outcome
  mismatches, 0 errors (bounded simulation 2000x20 on seeds 7/11/20261231).
- Full `verify_all.py --mode verify --baseline HEAD --offline --json` run follows the
  Phase 2 commit (it refuses a dirty tree).

### Not done in Phase 2

- No exhaustive/inductive/proved evidence and no liveness checking yet (Phase 4); no
  security-claim dispositions yet (Phase 5); no real-implementation conformance yet
  (Phase 6); no human sign-off on triage/mappings (Phase 9).
- 627 verified normative obligations still have no owning property (Phase 3).
- `C-RETAINED` and `C-AGENTS` remain `draft` until they own reviewed obligations;
  `P-AGENT-KEY-01` and `P-AGENT-SETTING-01` own no extracted obligation because their
  upstream clauses (agents-in-chats.md L92-93 account key definition, L363 absent
  options table field) were not extracted as obligation records.
- Java/Lean/Tamarin subprocesses still have only advisory proxy poisoning; OS-level
  network isolation is not implemented.

## Phase 3 — complete the models (2026-12-31)

### Work item 1: group-state and group-setup

**Changes**

- Added `protocol/group_state.qnt`, an event-level model of `protocol-core/group-state.md`
  (lifecycle states, convergence status, canonical/candidate/pending state, staged commits,
  retained inbound, delivery outcomes, recovery recovery paths, terminal Disbanded/
  Reinitialized state, Unrecoverable repair paths, frozen-batch abandonment, branch selection,
  local commit/app queuing, transport observation and ReInit install).
- Added `properties/group_state_properties.qnt` with 12 properties
  (`P-GS-CANON-01`, `P-GS-STABLE-01`, `P-GS-COMMIT-01`, `P-GS-OUTBOUND-01`, `P-GS-RETAIN-01`,
  `P-GS-RECOVER-01`, `P-GS-TERM-01`, `P-GS-REINIT-01`, `P-GS-UNREC-01`, `P-GS-ABANDON-01`,
  `P-GS-CONVSTATUS-01`, `P-GS-STAGED-01`) and matching non-vacuity predicates, witnesses,
  mutants, assumptions and bounds entry.
- Added `protocol/group_setup.qnt`, an I/O event model of `protocol-core/group-setup.md`
  (creation configurations, component/feature gating, cipher-suite selection, admin policy,
  account-identity proof preference, lifecycle/device components, creation-flow updates,
  required-capability changes, Welcome processing and setting sources).
- Added `properties/group_setup_properties.qnt` with 11 properties
  (`P-SETUP-FEATURES-01`, `P-SETUP-AUTHSTATE-01`, `P-SETUP-CONTEXT-01`, `P-SETUP-PROOF-PREF-01`,
  `P-SETUP-LIFECYCLE-01`, `P-SETUP-DEVICES-01`, `P-SETUP-LIFETIME-01`, `P-SETUP-ADMIN-01`,
  `P-SETUP-CIPHER-01`, `P-SETUP-COMPONENTS-01`, `P-SETUP-REQCAP-01`) with independent
  expected-selection helpers in the property module, non-vacuity predicates, witnesses, mutants,
  assumptions and bounds entry.
- Added assumptions `A-GROUP-STATE` and `A-GROUP-SETUP` with upstream citations in
  `spec/assumptions.yaml`; added `group_state` and `group_setup` entries to
  `tla/cfg/bounds.yaml` and regenerated `tla/generated/group_state.tla` and
  `tla/generated/group_setup.tla`.
- Attached all 59 `verified` obligations of `protocol-core/group-state.md` (21) and
  `protocol-core/group-setup.md` (38) to the new properties in `spec/obligations-triage.yaml`;
  regenerated `spec/obligations.yaml`, `spec/properties.yaml` ownership and `spec/claims.yaml`.
- Added 23 mutants (`MUT-GS-*`, `MUT-SETUP-*`) to `spec/mutant-targets.yaml`.

**Validation state**

- `quint typecheck` passed for both new models and property modules; all 23 witness runs pass.
- `generate_spec_artifacts.py --check`: ok; verified obligations 665, owned by property 97
  (was 38; +59), normative uncovered 0.
- `property_checks.py --json`: ok, 0 errors (66 properties, 62 active, 65 mutants,
  35 negative controls). `validate_bounds.py --json`: ok, 16 models, 63 mapped properties,
  constants cross-checked (`group_state`: 7/4/3, `group_setup`: 3/4).
- `model_typecheck.py --json`: 29/29 modules passed. `generate_tla.py --write/--check`:
  16/16 generated, no drift. `generate_scenarios.py --check` and
  `generate_regressions.py --check`: no drift.
- `mutation_gate.py --json --jobs 8 --timeout 60`: 65/65 killed (63 property mutants +
  2 model-repair controls), 0 survived, 0 invalid.
- `invariant_checks.py --json --jobs 8`: ok, 63 property results (61 passed, 2 expected
  falsified: `P-CONV-DEPTH-01`, `P-CONV-PART-01`), 0 unexpected violations, 0 expected-outcome
  mismatches. Every new non-vacuity predicate was additionally checked on seeds 7, 11 and
  20261231 individually (246 predicate/seed runs, 0 unreached).

**Not done in this work item**

- 568 `verified` normative obligations still have no owning property (Phase 3 continues with
  key-packages/identity/authorization-proofs, then the remaining ordered areas).
- Phase 4 evidence classes, Phase 5 security claims, Phase 6 real-implementation conformance,
  and Phase 9 human sign-off remain pending.

### Work item 2: identity and authorization-proof validation

**Changes**

- Rewrote `protocol/identity.qnt` as a finite event model of `foundation/identity.md`: leaves
  carry credential validity, per-component v2/v3 account-identity proof states, signature key
  binding and advertised capabilities; creation, join and required-capability upgrade actions
  record raw leaf/event snapshots. Multiple leaves per account (distinct devices) are permitted;
  credential, required-proof presence/validity and capability compatibility are checked.
- Added `properties/identity_properties.qnt` with 9 properties
  (`P-IDENTITY-MULTILEAF-01`, `P-IDENTITY-CRED-01`, `P-IDENTITY-PROOF-01`,
  `P-IDENTITY-PROOF-REJECT-01`, `P-IDENTITY-CREATE-CAPS-01`, `P-IDENTITY-JOIN-CAPS-01`,
  `P-IDENTITY-VARIED-CAPS-01`, `P-IDENTITY-RECORD-01`, `P-IDENTITY-UPGRADE-01`) with
  independent expected-rule helpers, non-vacuity predicates and witnesses.
- Extended `protocol/authz.qnt` with authorization-proof production/validation state
  (`foundation/authorization-proofs.md`): producer response checks (exact fields, recomputed
  event id, signature, no extra tags/alternate content/stale response) and envelope validation
  (signer key validity, `created_at` range 1..2^53-1, receiver wall-clock independence without
  a bounded-time rule). Existing commit authorization state/properties are preserved; the step
  branch weights keep prior non-vacuity reachable.
- Added five properties to `properties/authz_properties.qnt`
  (`P-AUTHZ-PROOF-PRODUCE-01`, `P-AUTHZ-PROOF-EXACT-01`, `P-AUTHZ-PROOF-KEY-01`,
  `P-AUTHZ-PROOF-TIME-01`, `P-AUTHZ-PROOF-CLOCK-01`) with non-vacuity predicates and
  witnesses.
- Added assumptions `A-IDENTITY` and `A-AUTHZ-PROOF` with upstream citations; updated
  `tla/cfg/bounds.yaml` constants/property ids for both models and regenerated
  `tla/generated/identity.tla` and `tla/generated/authz.tla`.
- Attached the 14 verified obligations of `foundation/identity.md` (9) and
  `foundation/authorization-proofs.md` (5) in `spec/obligations-triage.yaml`; regenerated
  `spec/obligations.yaml`, `spec/properties.yaml` ownership and `spec/claims.yaml`.
- Added 14 mutants (`MUT-IDENTITY-*`, `MUT-AUTHZ-PROOF-*`) to
  `spec/mutant-targets.yaml`.

**Validation state**

- `quint typecheck` passed for both models/property modules; all witnesses pass.
- `generate_spec_artifacts.py --check`: verified obligations 665, owned by property 111
  (was 97; +14), normative uncovered 0.
- `property_checks.py --json`: ok, 0 errors (80 properties, 76 active, 79 mutants,
  35 negative controls). `validate_bounds.py --json`: ok, 16 models, 77 mapped properties;
  identity constants `ProofComponents=2`, `OtherFeatures=2` and authz
  `MaxSafeTimestamp=9007199254740991` cross-checked.
- `model_typecheck.py --json`: 29/29 modules passed. `generate_tla.py --check`: no drift
  (16/16). `generate_scenarios.py --check` / `generate_regressions.py --check`: no drift.
- Direct bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 14 new properties and their non-vacuity predicates: 0 property
  violations, 0 unreached non-vacuity predicates (117 predicate/seed runs).
- `mutation_gate.py --json --jobs 8 --timeout 60`: 79/79 killed (77 property mutants +
  2 model-repair controls), 0 survived, 0 invalid. Full `invariant_checks.py` is re-run at
  the Phase 3 exit gate and as part of the final verify.

**Not done in this work item**

- 554 `verified` normative obligations still have no owning property (area 2 continues with
  `foundation/key-packages.md`, then the remaining ordered areas).

### Work item 3: key-packages

**Changes**

- Rewrote `protocol/keypackages.qnt` as an event-sourced finite model of
  `foundation/key-packages.md`: proof/capability advertisement and rejection checks,
  primary/secondary publication slots and ownership, capability-change replacement,
  refresh triggers, superseded and consumed init_key retention, replacement/retention
  bounds, early deletion and signed-out key handling, monitoring, delete-ahead,
  emptied-slot republish, primary/secondary republish, sign-out slot deletion, stopping a
  suite, authenticated Add receiver checks, and selection over candidate scenarios with
  logical-device grouping, validation, compatibility, freshness, ranking, 20-device limit
  and stale fallback.
- Added `properties/keypackages_properties.qnt` with 34 properties (`P-KP-*`) covering all
  46 verified `foundation/key-packages.md` obligations, independent expected-rule helpers
  (proof/capability/lifetime/slot/ownership/selection ranking and filtering), non-vacuity
  predicates and witness runs.
- Added assumption `A-KEYPACKAGES` with upstream citations; updated the `keypackages`
  bounds entry (constants `classical=1`, `pq=32`, all 34 property ids and abstraction
  soundness note) and regenerated `tla/generated/keypackages.tla`.
- Attached all 46 verified obligations of `foundation/key-packages.md` in
  `spec/obligations-triage.yaml`; regenerated `spec/obligations.yaml`,
  `spec/properties.yaml` ownership and `spec/claims.yaml`.
- Added 34 mutants (`MUT-KP-*`) to `spec/mutant-targets.yaml`.

**Validation state**

- `quint typecheck` passed for the model and property module; all 34 witness runs pass.
- `generate_spec_artifacts.py --check`: verified obligations 665, owned by property 157
  (was 111; +46), normative uncovered 0.
- `property_checks.py --json`: ok, 0 errors (114 properties, 110 active, 113 mutants,
  35 negative controls). `validate_bounds.py --json`: ok, 16 models, 111 mapped
  properties; keypackages constants `classical=1`, `pq=32` cross-checked.
- `model_typecheck.py --json`: 29/29 modules passed. `generate_tla.py --write/--check`:
  16/16 generated, no drift. `generate_scenarios.py --check` / `generate_regressions.py --check`:
  no drift.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 34 new properties and their 34 non-vacuity predicates: 204
  predicate/seed runs, 0 property violations, 0 unreached non-vacuity predicates.
- `mutation_gate.py --json --jobs 8 --timeout 60`: 113/113 killed (111 property mutants +
  2 model-repair controls), 0 survived, 0 invalid. Full `invariant_checks.py` is re-run at
  the Phase 3 exit gate and as part of the final verify.

**Not done in this work item**

- 508 `verified` normative obligations still have no owning property (area 2 continues
  with joining/welcome, publish/lifecycle/durability/messaging, inbound/errors,
  member-departure and the remaining convergence/encoding/component/feature/transport
  areas).


### Work item 4: joining and welcome

**Changes**

- Rewrote `protocol/welcome.qnt` as an event-sourced finite model of
  `protocol-core/joining.md`: Welcome publish-wait ordering, ratchet-tree inline/reference
  source choice and rejection, delivery plan coverage, Welcome content entries,
  wrong-device delivery isolation, envelope neutrality, receiving-flow checks (author
  authorization, retained group id, member proofs, tree source/entries/fetch,
  capabilities, pin hold and feature checks), tentative atomicity and rollback,
  ratchet-tree reference failure isolation, Welcome author authentication and
  unverified-bootstrap trust, retry permission, refusal scoping and Welcome rejection.
- Added `properties/welcome_properties.qnt` with 17 properties (`P-JOIN-*`) covering all
  23 verified `protocol-core/joining.md` obligations, independent expected-rule helpers,
  non-vacuity predicates and witness runs.
- Added assumption `A-JOINING` with upstream citations; updated the `welcome` bounds
  entry (constant `MaxEntries=2`, all 17 property ids and abstraction soundness note) and
  regenerated `tla/generated/welcome.tla`.
- Attached all 23 verified obligations of `protocol-core/joining.md` in
  `spec/obligations-triage.yaml`; regenerated `spec/obligations.yaml`,
  `spec/properties.yaml` ownership and `spec/claims.yaml`.
- Added 17 mutants (`MUT-JOIN-*`) to `spec/mutant-targets.yaml`.

**Validation state**

- `quint typecheck` passed for the model and property module; all 17 witness runs pass.
- `generate_spec_artifacts.py --check`: verified obligations 665, owned by property 180
  (was 157; +23), normative uncovered 0.
- `property_checks.py --json`: ok, 0 errors (131 properties, 127 active, 130 mutants,
  35 negative controls). `validate_bounds.py --json`: ok, 16 models, 128 mapped
  properties; welcome constant `MaxEntries=2` cross-checked.
- `model_typecheck.py --json`: 29/29 modules passed. `generate_tla.py --write/--check`:
  16/16 generated, no drift. `generate_scenarios.py --check` / `generate_regressions.py --check`:
  no drift.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 17 new properties and their 17 non-vacuity predicates: 102
  predicate/seed runs, 0 property violations, 0 unreached non-vacuity predicates.
- `mutation_gate.py --json --jobs 8 --timeout 60`: 130/130 killed (128 property mutants +
  2 model-repair controls), 0 survived, 0 invalid. Full `invariant_checks.py` is re-run at
  the Phase 3 exit gate and as part of the final verify.

**Not done in this work item**

- 485 `verified` normative obligations still have no owning property (area 2 continues
  with publish-lifecycle/durability/group-messaging, inbound-processing/errors,
  member-departure and the remaining convergence/encoding/component/feature/transport
  areas).


### Work item 5: publish lifecycle and group messaging

**Changes**

- Extended `protocol/publication.qnt` with an event-sourced publish-lifecycle and
  group-messaging slice while preserving the existing legacy S1 vars/actions/invariants
  (legacy witnesses still pass): publish-before-apply gating, acknowledged-accept and
  stricter success rules, fanout release, one-member empty creation obligation,
  founding Welcome failure re-invite, admin owning-rule authorization, inline-alone
  ReInit commits and standalone ReInit rejection, non-admin Commit shape limits and
  non-combination, standalone SelfRemove-only proposals, and branch-race ordering with
  transport evidence ignored and digest ordering only as same-committer fallback.
- Added 10 properties (`P-PUB-*`, `P-GM-*`) to `properties/publication.qnt` covering
  all 14 verified `protocol-core/publish-lifecycle.md` (6) and
  `protocol-core/group-messaging.md` (8) obligations, with independent expected-rule
  helpers, non-vacuity predicates and witness runs.
- Added assumption `A-PUBLICATION` with upstream citations; updated the `publication`
  bounds entry (all 10 property ids and abstraction soundness note) and regenerated
  `tla/generated/publication.tla`.
- Attached all 14 verified obligations in `spec/obligations-triage.yaml`; regenerated
  `spec/obligations.yaml`, `spec/properties.yaml` ownership and `spec/claims.yaml`.
- Added 10 mutants (`MUT-PUB-*`, `MUT-GM-*`) to `spec/mutant-targets.yaml`.

**Validation state**

- `quint typecheck` passed for the model and property module; all 10 new witness runs
  and all 5 legacy publication witness runs pass.
- `generate_spec_artifacts.py --check`: verified obligations 665, owned by property 194
  (was 180; +14), normative uncovered 0.
- `property_checks.py --json`: ok, 0 errors (141 properties, 137 active, 140 mutants,
  35 negative controls). `validate_bounds.py --json`: ok, 16 models, 138 mapped
  properties. `model_typecheck.py --json`: ok.
- `generate_tla.py --write/--check`: 16/16 generated, no drift.
  `generate_scenarios.py --check` / `generate_regressions.py --check`: no drift.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 10 new properties and their 10 non-vacuity predicates: 60
  predicate/seed runs, 0 property violations, 0 unreached non-vacuity predicates.
- `mutation_gate.py --json --jobs 8 --timeout 60`: 140/140 killed (138 property mutants +
  2 model-repair controls), 0 survived, 0 invalid. Full `invariant_checks.py` is re-run at
  the Phase 3 exit gate and as part of the final verify.

**Not done in this work item**

- 471 `verified` normative obligations still have no owning property (area 4 continues
  with the durability crash/restart model, then inbound-processing/errors,
  member-departure and the remaining convergence/encoding/component/feature/transport
  areas).

### Work item 6: durability and restart

**Changes**

- Added `protocol/durability.qnt` as an event-sourced finite model of
  `protocol-core/durability.md`: recoverable-fact retention/release, restart
  equivalence, convergence and blocking, publish interruption boundaries (prepared,
  uncertain, confirmed, derived), convergence interruption boundaries (collection,
  frozen batch, selected branch), missing selection-affecting material,
  observer-atomic multi-part transitions and lifecycle exposure, reproduction of
  missing material, permanent missing/corrupt material and verified repair, derived
  loss/reconstruction, application-effect deduplication/identity and post-restart
  observation/re-emission, over crash/restart templates and 21 event branches.
- Added `properties/durability_properties.qnt` with 24 properties (`P-DUR-*`)
  covering all 39 verified `protocol-core/durability.md` obligations, independent
  expected-rule helpers, non-vacuity predicates and witness runs.
- Added assumption `A-DURABILITY` with upstream citations; added the `durability`
  bounds entry (slice M2, all 24 property ids and abstraction soundness note) and
  regenerated `tla/generated/durability.tla`.
- Attached all 39 verified obligations of `protocol-core/durability.md` in
  `spec/obligations-triage.yaml`; regenerated `spec/obligations.yaml`,
  `spec/properties.yaml` ownership and `spec/claims.yaml`.
- Added 24 mutants (`MUT-DUR-*`) to `spec/mutant-targets.yaml`.

**Validation state**

- `quint typecheck` passed for the model and property module; all 24 witness runs pass.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 233
  (was 194; +39), normative uncovered 0; generated artifacts have no pending drift.
- `property_checks.py --json`: ok, 0 errors (165 properties, 161 active, 164 mutants,
  35 negative controls). `validate_bounds.py --json`: ok, 17 models, 162 mapped
  properties. `model_typecheck.py --json`: ok.
- `generate_tla.py --write/--check`: 17/17 generated, no drift.
  `generate_scenarios.py --check` / `generate_regressions.py --check`: no drift.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 24 new properties and their 24 non-vacuity predicates: 144
  predicate/seed runs, 0 property violations, 0 unreached non-vacuity predicates.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 164 mutants killed
  (162 property mutants + 2 model-repair controls), 0 survived. Full
  `invariant_checks.py` is re-run at the Phase 3 exit gate and as part of the final
  verify.

**Not done in this work item**

- 432 `verified` normative obligations still have no owning property (area 5
  continues with inbound-processing/errors, then member-departure and the remaining
  convergence/encoding/component/feature/transport areas).

### Work item 7: inbound processing and error outcomes

**Changes**

- Extended `protocol/inbound.qnt` with an event-sourced inbound-processing and
  error-outcome slice merged into the existing state record (legacy generative
  classification actions and witnesses remain intact): processing-shape outcomes and
  category vocabulary, message identity and local-context independence, deduplication
  before state application, malformed/policy-unsupported fail-closed classification,
  transport-deferred retry/suppression and label restrictions, resource-refusal
  synchronization and non-duplicate/non-invalid claims, superseded-commit
  invalidation and live disposition transitions.
- Added 8 properties (`P-INB-OUTCOME-01`, `P-INB-IDENTITY-01`,
  `P-INB-DUPLICATE-01`, `P-INB-CLASSIFY-01`, `P-INB-TRANSPORT-01`,
  `P-INB-RESOURCE-01`, `P-INB-INVALIDATION-01`, `P-INB-LIVE-01`) to
  `properties/inbound_properties.qnt` covering all 19 verified obligations of
  `protocol-core/inbound-processing.md` (14) and `foundation/errors.md` (5), with
  independent expected-rule helpers, non-vacuity predicates and witness runs.
- Added assumption `A-INBOUND-OUTCOMES` with upstream citations; updated the
  `inbound` bounds entry with the 8 new property ids and abstraction soundness note
  and regenerated `tla/generated/inbound.tla`.
- Attached all 19 verified obligations in `spec/obligations-triage.yaml`;
  regenerated `spec/obligations.yaml`, `spec/properties.yaml` ownership and
  `spec/claims.yaml`.
- Added 8 mutants (`MUT-INB-*`) to `spec/mutant-targets.yaml`.

**Validation state**

- `quint typecheck` passed for the model and property module; all 11 witness runs
  (3 legacy + 8 new) pass.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 252
  (was 233; +19), normative uncovered 0.
- `property_checks.py --json`: ok, 0 errors (173 properties, 169 active, 172 mutants,
  35 negative controls). `validate_bounds.py --json`: ok, 17 models, 170 mapped
  properties. `model_typecheck.py --json`: ok.
- `generate_tla.py --write/--check`: 17/17 generated, no drift.
  `generate_scenarios.py --check` / `generate_regressions.py --check`: no drift.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 11 inbound properties and their 11 non-vacuity predicates: 66
  predicate/seed runs, 0 property violations, 0 unreached non-vacuity predicates.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 172 mutants killed
  (170 property mutants + 2 model-repair controls), 0 survived. Full
  `invariant_checks.py` is re-run at the Phase 3 exit gate and as part of the final
  verify.

**Not done in this work item**

- 413 `verified` normative obligations still have no owning property (area 6
  continues with member-departure, then the remaining convergence/retained-history,
  encoding/component/feature/transport areas).


### Work item 8: member departure

**Changes**

- Added `protocol/member_departure.qnt` with an event-sourced member-departure
  slice over 17 recorded event lists (account commit, receiver partial-removal,
  SelfRemove creation, leave start, Leaving-state actions, cancel, SelfRemove
  Commit scheduling, jitter isolation, publish failure, commit authorization,
  alternative retention, release, lowest-digest selection, SelfRemove-only Commit
  validation, device removal by another same-account leaf, removal realization and
  removed-copy behavior).
- Added 17 safety properties (`P-DEP-ACCOUNT-01`, `P-DEP-CREATE-01`,
  `P-DEP-LEAVE-START-01`, `P-DEP-LEAVING-01`, `P-DEP-ADMIN-01`,
  `P-DEP-CANCEL-01`, `P-DEP-COMMIT-SCHED-01`, `P-DEP-JITTER-01`,
  `P-DEP-PUBLISH-FAIL-01`, `P-DEP-AUTH-COMMIT-01`, `P-DEP-RETAIN-01`,
  `P-DEP-RELEASE-01`, `P-DEP-SELECT-01`, `P-DEP-VALIDATE-01`,
  `P-DEP-DEVICE-01`, `P-DEP-REALIZE-01`, `P-DEP-REMOVED-01`) in
  `properties/member_departure_properties.qnt` with independent expected-rule
  helpers, non-vacuity predicates and witness runs covering all 48 verified
  obligations of `protocol-core/member-departure.md` (43 newly attached).
- Added assumption `A-MEMBER-DEPARTURE` with upstream citations to
  `spec/assumptions.yaml`; added the `member_departure` bounds entry and
  regenerated `tla/generated/member_departure.tla`.
- Attached all 43 newly owned verified obligations in
  `spec/obligations-triage.yaml`; regenerated `spec/obligations.yaml`,
  `spec/properties.yaml` ownership and `spec/claims.yaml`.
- Added 17 primary mutants (`MUT-DEP-*`) to `spec/mutant-targets.yaml`.
- Regenerated `reports/coverage-report.md` from the updated registries.

**Validation state**

- `quint typecheck` passed for the model and property module; all 17 witness runs
  pass.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 295
  (was 252; +43), normatively uncovered 0.
- `property_checks.py --json`: ok, 0 errors (190 properties, 186 active, 189
  mutants, 35 negative controls). `validate_bounds.py --json`: ok, 18 models,
  187 mapped properties. `model_typecheck.py --json`: ok.
- `generate_tla.py --write/--check`: 18/18 generated, no drift.
  `generate_scenarios.py --check` / `generate_regressions.py --check`: no drift.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 17 new properties and their 17 non-vacuity predicates: 102
  predicate/seed runs (51 property + 51 non-vacuity reachability), 0 property
  violations, 0 unreached non-vacuity predicates.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 189 mutants killed
  (187 property mutants + 2 model-repair controls), 0 survived. Full
  `invariant_checks.py` is re-run at the Phase 3 exit gate and as part of the final
  verify.

**Not done in this work item**

- 370 `verified` normative obligations still have no owning property (area 7
  continues with the remaining convergence and retained-history obligations, then
  the application-message/encoding/wire/component/feature/transport areas).


### Work item 9: remaining convergence and retained-history rules

**Changes**

- Added `protocol/convergence_policy.qnt` with an event-sourced convergence-policy
  slice over 17 recorded event lists (policy constants/depth bound, eligibility
  horizon/anchor, quiescence and absolute pass deadline/lifecycle change,
  lifecycle admission gating and linear/divergent pass behavior, fixed-point
  resolution/yield, interruption abandonment, timer-tuning prohibition,
  queued-intent preparation, candidate auth/invariants/parent metadata,
  comparison provenance and same-epoch key, application exposure/interruption
  atomicity, notification emission, superseded-commit invalidation, settled
  notification view, and bounded fair progress).
- Added 14 safety properties (`P-CONV-POLICY-01`, `P-CONV-ELIGIBLE-01`,
  `P-CONV-SETTLE-01`, `P-CONV-ADMIT-01`, `P-CONV-RESOLVE-01`,
  `P-CONV-ABANDON-01`, `P-CONV-NO-TUNING-01`, `P-CONV-PREPARE-01`,
  `P-CONV-CANDIDATE-01`, `P-CONV-COMPARE-01`, `P-CONV-APPLY-01`,
  `P-CONV-NOTIFY-01`, `P-CONV-SETTLED-VIEW-01`, `P-CONV-LIVENESS-01`) in
  `properties/convergence_policy_properties.qnt` with non-vacuity predicates and
  witness runs covering 29 previously unowned convergence obligations; the
  remaining 4 unowned clauses map to existing properties
  (`P-RET-APPWIN-01` for the app-payload window, `P-WIT-QUORUM-01` for
  independent per-epoch witness evaluation, and `P-RET-ANCHOR-01` for missing
  retained anchor reporting and unchanged canonical state). All 45 verified
  obligations of `protocol-core/convergence.md` are now owned.
- Extended `protocol/retained_history.qnt` with a 5-event-list rules slice
  (retained-state sufficiency, cryptographic material table availability/release,
  late replay at/after anchor, future-epoch app-message deferral, pruning and
  crypto release) and added 5 properties (`P-RET-STORE-01`,
  `P-RET-MATERIAL-01`, `P-RET-LATE-01`, `P-RET-FUTURE-01`,
  `P-RET-PRUNE-01`) in `properties/retained_properties.qnt`; the ninth
  previously unowned clause (missing retained state reporting and Unrecoverable
  move) maps to existing `P-RET-ANCHOR-01`. All 11 verified obligations of
  `protocol-core/retained-history.md` are now owned.
- Added assumptions `A-CONV-RULES` and `A-RET-RULES` with upstream citations;
  added the `convergence_policy` bounds entry, extended the
  `retained_history` bounds property list and abstraction note, and regenerated
  `tla/generated/convergence_policy.tla` and
  `tla/generated/retained_history.tla`.
- Attached all 42 newly owned verified obligations in
  `spec/obligations-triage.yaml`; regenerated `spec/obligations.yaml`,
  `spec/properties.yaml` ownership, `spec/claims.yaml` and the affected
  regression record `conformance/corpus/regressions/REG-M-10.json`.
- Added 19 primary mutants (`MUT-CONV-*` and `MUT-RET-*`) to
  `spec/mutant-targets.yaml`; regenerated `reports/coverage-report.md`.

**Validation state**

- `quint typecheck` passed for both changed/new models and property modules; all
  14 new convergence witness runs and all 9 retained-history witness runs pass.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 337
  (was 295; +42), normatively uncovered 0.
- `property_checks.py --json`: ok, 0 errors (209 properties, 205 active, 208
  mutants, 35 negative controls). `validate_bounds.py --json`: ok, 19 models,
  206 mapped properties. `model_typecheck.py --json`: ok.
- `generate_tla.py --check`: 19/19 generated, no drift.
  `generate_scenarios.py --check` / `generate_regressions.py --check`: no drift.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over the 14 new convergence properties and 5 new retained-history
  properties with their 19 non-vacuity predicates: 114 predicate/seed runs, 0
  property violations, 0 unreached non-vacuity predicates.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 208 mutants killed
  (206 property mutants + 2 model-repair controls), 0 survived. Full
  `invariant_checks.py` is re-run at the Phase 3 exit gate and as part of the final
  verify.

**Not done in this work item**

- 328 `verified` normative obligations still have no owning property (area 8
  continues with application-message/encoding/wire/component/feature/transport
  areas).


### Work item 10: foundation remaining rules

**Changes**

- Added `protocol/foundation_rules.qnt` with a 10-event-list foundation rules
  slice covering receiver app payload authentication/drop behavior, unknown app
  event kinds and NIP-88 poll semantics, kind-1210 state-notification authority,
  application interpretation-failure isolation, current MLS component-profile
  exclusions (AppEphemeral and safe_aad), transport-independent canonical branch
  selection, redundant-delivery binding/fanout behavior, MLS-byte message ids,
  crash/restart longer-interval snapshot equivalence, and recovery preservation
  of outbound gates, single G_new, rejected KeyPackage/resumption_psk_secret
  state and duplicate-free effective notification/tombstone reconstruction.
- Added 10 safety properties (`P-FND-APP-AUTH-01`, `P-FND-APP-KIND-01`,
  `P-FND-KIND-1210-01`, `P-FND-CANON-INTERP-01`, `P-FND-MLS-PROFILE-01`,
  `P-FND-TRANSPORT-BRANCH-01`, `P-FND-REDUNDANT-DELIVERY-01`,
  `P-FND-MESSAGE-ID-01`, `P-FND-RESTART-EQUIV-01`,
  `P-FND-RESTART-PRESERVE-01`) in
  `properties/foundation_rules_properties.qnt` with independent expected-rule
  restatements, non-vacuity predicates and witness runs covering all 18
  previously unowned verified obligations in `README.md`,
  `foundation/application-messages.md`, `foundation/canonical-encoding.md`,
  `foundation/conformance.md`, `foundation/mls-protocol.md`,
  `foundation/wire-envelopes.md`, `principles.md` and
  `protocol-core/README.md`.
- Added assumption `A-FOUNDATION-RULES` with upstream citations to
  `spec/assumptions.yaml`; added the `foundation_rules` bounds entry and
  regenerated `tla/generated/foundation_rules.tla`.
- Attached all 18 newly owned verified obligations in
  `spec/obligations-triage.yaml`; regenerated `spec/obligations.yaml`,
  `spec/properties.yaml` ownership and `spec/claims.yaml`.
- Added 10 primary mutants (`MUT-FND-*`) to `spec/mutant-targets.yaml`.
- Regenerated `reports/coverage-report.md` from the updated registries.

**Validation state**

- `quint typecheck` passed for the model and property module; all 10 witness
  runs pass.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 355
  (was 337; +18), normatively uncovered 0.
- `property_checks.py --json`: ok, 0 errors (219 properties, 215 active, 218
  mutants, 35 negative controls). `validate_bounds.py --json`: ok, 20 models,
  216 mapped properties. `model_typecheck.py --json`: ok.
- `generate_tla.py --write/--check`: 20/20 generated, no drift.
  `generate_scenarios.py --check` / `generate_regressions.py --check`: no drift.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over the 10 new properties and 10 non-vacuity predicates: 60
  predicate/seed runs, 0 property violations, 0 unreached non-vacuity predicates.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 218 mutants killed
  (216 property mutants + 2 model-repair controls), 0 survived. Full
  `invariant_checks.py` is re-run at the Phase 3 exit gate and as part of the final
  verify.

**Not done in this work item**

- 310 `verified` normative obligations still have no owning property (areas 9-11
  continue with app-components, features and transport rules).


### Work item 11: app-components, admin-policy and lifecycle rules

**Changes**

- Added `protocol/component_rules.qnt`, a 23-event-list component rules slice
  covering AppDataUpdate placement, negotiation requirements, support
  advertising/retention/stale-leaf replacement, activation cleanup and request
  gating, common component authorization and required-state removal, diff-style
  and independent update rules, update proposal forms, special component-id
  handling, opaque entry preservation/mismatch tolerance/use validation/update
  and remove semantics, conformance examples, required component sets,
  admin-policy state/self-remove/admin-gating/Welcome/removal rules and
  lifecycle component predating/enablement/removal rules.
- Added 23 safety properties (`P-COMP-PLACEMENT-01`, `P-COMP-NEGOTIATION-01`,
  `P-COMP-SUPPORT-01`, `P-COMP-ACTIVATION-01`, `P-COMP-COMMON-AUTH-01`,
  `P-COMP-DIFF-01`, `P-COMP-INDEP-01`, `P-COMP-UPDATE-FORM-01`,
  `P-COMP-REMOVE-01`, `P-COMP-DETERM-01`, `P-COMP-SPECIAL-ID-01`,
  `P-COMP-OPAQUE-01`, `P-COMP-OPAQUE-USE-01`, `P-COMP-OPAQUE-UPDATE-01`,
  `P-COMP-CONF-ACTIVATION-01`, `P-COMP-CONF-WRAPKEY-01`,
  `P-COMP-REQUIRED-SET-01`, `P-ADMIN-STATE-01`, `P-ADMIN-SELFREMOVE-01`,
  `P-ADMIN-GATE-01`, `P-ADMIN-WELCOME-01`, `P-ADMIN-REMOVE-01`,
  `P-LIFE-COMPONENT-01`) in `properties/component_rules_properties.qnt` with
  independent expected-rule restatements, non-vacuity predicates and witness
  runs covering all 69 previously unowned verified obligations in
  `app-components/README.md`, `app-components/admin-policy-v1.md` and
  `app-components/group-lifecycle-v1.md`; also mapped
  `app-components/README.md#groupcontext-update-processing@L261-L262/1` to the
  existing `P-COMP-DET-01`.
- Added assumption `A-COMPONENT-RULES` with upstream citations to
  `spec/assumptions.yaml`; added the `component_rules` bounds entry and
  regenerated `tla/generated/component_rules.tla`.
- Attached all 70 newly owned verified obligations in
  `spec/obligations-triage.yaml`; regenerated `spec/obligations.yaml`,
  `spec/properties.yaml` ownership and `spec/claims.yaml`.
- Added 23 primary mutants (`MUT-COMP-*`, `MUT-ADMIN-*`,
  `MUT-LIFE-COMPONENT-01`) to `spec/mutant-targets.yaml`.
- Regenerated `reports/coverage-report.md` from the updated registries.

**Validation state**

- `quint typecheck` passed for the model and property module; all 23 witness
  runs pass.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 425
  (was 355; +70), normatively uncovered 0.
- `property_checks.py --json`: ok, 0 errors (242 properties, 238 active, 241
  mutants, 35 negative controls). `validate_bounds.py --json`: ok, 21 models,
  239 mapped properties. `model_typecheck.py --json`: ok (42 modules).
- `generate_tla.py --write/--check`: 21/21 generated, no drift.
  `generate_scenarios.py --check` / `generate_regressions.py --check`: no drift.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over the 23 new properties and 23 non-vacuity predicates: 138
  predicate/seed runs, 0 property violations, 0 unreached non-vacuity predicates.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 241 mutants killed
  (239 property mutants + 2 model-repair controls), 0 survived. Full
  `invariant_checks.py` is re-run at the Phase 3 exit gate and as part of the final
  verify.

**Not done in this work item**

- 240 `verified` normative obligations still have no owning property (areas 12-15
  continue with account-devices/identity-proof-v2, small components, features and
  transport rules).

### Work item 12: account-devices and identity-proof rules

**Changes**

- Added `protocol/account_devices.qnt` and its property module
  `properties/account_devices_properties.qnt` with 9 independent expected-rule
  properties (`P-AD-DATA-01`, `P-AD-SAMEACCOUNT-AUTH-01`,
  `P-AD-SAMEACCOUNT-SHAPE-01`, `P-AD-SUPPORT-INVARIANT-01`,
  `P-AD-LEAF-LIMIT-01`, `P-AD-SENDER-RULES-01`, `P-AD-ACTIVATION-01`,
  `P-AD-REMOVAL-01`, `P-AD-MIGRATION-01`) owning all 25 previously unowned
  verified obligations in `account-devices`. Each property has matching
  non-vacuity predicates (`NV_P_AD_*`) reached on all three declared seeds and a
  witness run (`PropertyWitness_P_AD_*`).
- Added `protocol/account_identity_proof.qnt` and its property module
  `properties/account_identity_proof_properties.qnt` with 11 properties
  (`P-AIP-ORIGIN-01`, `P-AIP-BINDING-01`, `P-AIP-KEYPACKAGE-01`,
  `P-AIP-TREE-01`, `P-AIP-LEAFCHECK-01`, `P-AIP-GROUPCONTEXT-01`,
  `P-AIP-REPLACEMENT-01`, `P-AIP-OUTER-01`, `P-AIP-PLACEMENT-V3-01`,
  `P-AIP-CREATOR-LEAF-01`, `P-AIP-V1-MIGRATION-01`) owning all 30 previously
  unowned verified obligations in `account-identity-proof-v2`, with matching
  `NV_P_AIP_*` predicates and `PropertyWitness_P_AIP_*` runs.
- Added assumptions `A-ACCOUNT-DEVICES` and `A-ACCOUNT-IDENTITY-PROOF` with
  upstream citations to `spec/assumptions.yaml`, bounds entries
  `account_devices` and `account_identity_proof` to `tla/cfg/bounds.yaml`,
  and regenerated `tla/generated/account_devices.tla` and
  `tla/generated/account_identity_proof.tla`.
- Attached all 55 newly owned verified obligations (25 + 30) in
  `spec/obligations-triage.yaml`, all with `reviewed: false`.
- Registered 20 primary mutants `MUT-AD-*` / `MUT-AIP-*` in
  `spec/mutant-targets.yaml`.
- Regenerated `spec/obligations.yaml`, ownership in `spec/properties.yaml`,
  `spec/claims.yaml` and `reports/coverage-report.md`.

**Validation state**

- `quint typecheck` passed for both models and property modules; all 20 witness
  runs pass.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 20 properties and 20 non-vacuity predicates: 120 runs, 0
  property violations, 0 unreached non-vacuity predicates.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 480
  (was 425; +55), normatively uncovered 0, untriaged normative 0; `--check` ok.
- `property_checks.py --json`: ok, 0 errors (262 properties, 258 active, 261
  mutants, 35 negative controls). `validate_bounds.py --json`: ok, 23 models,
  259 mapped properties. `model_typecheck.py --json`: ok (46 modules).
- `generate_tla.py --write/--check`: 23/23 generated, no drift.
  `generate_scenarios.py --check`: corpus digest
  `20518467ec6303738f9a891e8d44d1ae52d0a8835178460c168eb2d2b81a6cd2`, count
  180. `generate_regressions.py --check`: 21 regressions, 18 trace pairs, 35
  negative controls, 0 removed orphans.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 261 mutants
  killed, 0 survived/invalid/failed.
- `coverage_report.py --write-report`: 480 verified obligations owned by
  property, 185 not yet owned. Full `invariant_checks.py` is re-run at the
  Phase 3 exit gate and as part of the final verify.

**Not done in this work item**

- 185 `verified` normative obligations still have no owning property (small
  group components, agents-in-chats/encrypted-media features and Nostr transport
  rules remain).

### Work item 13: small group components

**Changes**

- Added `protocol/group_component_policies.qnt` and
  `properties/group_component_policies_properties.qnt` with 12 independent
  properties covering all 34 previously unowned verified obligations in the five
  small component documents:
  - `P-AVATAR-VALIDATION-01` and `P-AVATAR-AUTH-01` (avatar-url).
  - `P-BLOSSOM-MATERIAL-01`, `P-BLOSSOM-VALIDATION-01` and
    `P-BLOSSOM-AUTH-01` (blossom-image).
  - `P-MEDIA-VALIDATION-01`, `P-MEDIA-AUTH-01`, `P-MEDIA-REMOVAL-01` and
    `P-MEDIA-MIGRATION-01` (encrypted-media-v2 policy component).
  - `P-PROFILE-AUTH-01` (group-profile).
  - `P-RETENTION-VALIDATION-01` and `P-RETENTION-AUTH-01` (message-retention).
  Each property has matching `NV_P_*` non-vacuity predicates reached on all
  three declared seeds and a `PropertyWitness_P_*` witness run.
- Added assumption `A-GROUP-COMPONENT-POLICIES` with upstream citations to
  `spec/assumptions.yaml`, the `group_component_policies` bounds entry to
  `tla/cfg/bounds.yaml`, and regenerated
  `tla/generated/group_component_policies.tla`.
- Attached all 34 newly owned verified obligations in
  `spec/obligations-triage.yaml`, all with `reviewed: false`.
- Registered 12 primary mutants `MUT-AVATAR-*`, `MUT-BLOSSOM-*`,
  `MUT-MEDIA-*`, `MUT-PROFILE-*` and `MUT-RETENTION-*` in
  `spec/mutant-targets.yaml`.
- Regenerated `spec/obligations.yaml`, ownership in `spec/properties.yaml`,
  `spec/claims.yaml` and `reports/coverage-report.md`.

**Validation state**

- `quint typecheck` passed for the model and property module; all 12 witness
  runs pass.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 12 properties and 12 non-vacuity predicates: 72 runs, 0
  property violations, 0 unreached non-vacuity predicates.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 514
  (was 480; +34), normatively uncovered 0, untriaged normative 0; `--check` ok.
- `property_checks.py --json`: ok, 0 errors (274 properties, 270 active, 273
  mutants, 35 negative controls). `validate_bounds.py --json`: ok, 24 models,
  271 mapped properties. `model_typecheck.py --json`: ok (48 modules).
- `generate_tla.py --write/--check`: 24/24 generated, no drift.
  `generate_scenarios.py --check`: corpus digest
  `20518467ec6303738f9a891e8d44d1ae52d0a8835178460c168eb2d2b81a6cd2`, count
  180. `generate_regressions.py --check`: 21 regressions, 18 trace pairs, 35
  negative controls, 0 removed orphans.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 273 mutants
  killed, 0 survived/invalid/failed.
- `coverage_report.py --write-report`: 514 verified obligations owned by
  property, 151 not yet owned. Full `invariant_checks.py` is re-run at the
  Phase 3 exit gate and as part of the final verify.

**Not done in this work item**

- 151 `verified` normative obligations still have no owning property
  (agent-text-stream-quic, nostr-routing, features and Nostr transport rules
  remain).

### Work item 14: retired agent text stream and Nostr routing components

**Changes**

- Added `protocol/agent_text_stream.qnt` and
  `properties/agent_text_stream_properties.qnt` with 6 independent properties
  covering all 19 previously unowned verified obligations in
  `app-components/agent-text-stream-quic-v1.md`:
  `P-ATS-RETIREMENT-01`, `P-ATS-SUPPORT-01`, `P-ATS-REMOVAL-01`,
  `P-ATS-ROLES-01`, `P-ATS-AUTH-01` and `P-ATS-REMOVAL-COMMIT-01`, each with
  matching `NV_P_*` predicates and `PropertyWitness_P_*` runs.
- Added `protocol/nostr_routing.qnt` and
  `properties/nostr_routing_properties.qnt` with 9 properties covering all 18
  previously unowned verified obligations in
  `app-components/nostr-routing-v1.md`: `P-ROUTE-RANDOM-01`,
  `P-ROUTE-UPDATE-01`, `P-ROUTE-ROTATION-PUBLISH-01`,
  `P-ROUTE-RETAINED-ADDRESS-01`, `P-ROUTE-ADDRESS-MODEL-01`,
  `P-ROUTE-NORMALIZATION-01`, `P-ROUTE-AUTH-01`, `P-ROUTE-REMOVAL-01` and
  `P-ROUTE-REINIT-01`, with matching non-vacuity predicates and witness runs.
- Added assumptions `A-AGENT-TEXT-STREAM` and `A-NOSTR-ROUTING` with upstream
  citations to `spec/assumptions.yaml`; added `agent_text_stream` and
  `nostr_routing` bounds entries and regenerated
  `tla/generated/agent_text_stream.tla` and
  `tla/generated/nostr_routing.tla`.
- Attached all 37 newly owned verified obligations (19 + 18) in
  `spec/obligations-triage.yaml`, all with `reviewed: false`.
- Registered 15 primary mutants `MUT-ATS-*` and `MUT-ROUTE-*` in
  `spec/mutant-targets.yaml`.
- Regenerated `spec/obligations.yaml`, ownership in `spec/properties.yaml`,
  `spec/claims.yaml` and `reports/coverage-report.md`.

**Validation state**

- `quint typecheck` passed for both models and property modules; all 15 witness
  runs pass.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 15 properties and 15 non-vacuity predicates: 90 runs, 0
  property violations, 0 unreached non-vacuity predicates.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 551
  (was 514; +37), normatively uncovered 0, untriaged normative 0; `--check` ok.
- `property_checks.py --json`: ok, 0 errors (289 properties, 285 active, 288
  mutants, 35 negative controls). `validate_bounds.py --json`: ok, 26 models,
  286 mapped properties. `model_typecheck.py --json`: ok (52 modules).
- `generate_tla.py --write/--check`: 26/26 generated, no drift.
  `generate_scenarios.py --check`: corpus digest
  `20518467ec6303738f9a891e8d44d1ae52d0a8835178460c168eb2d2b81a6cd2`, count
  180. `generate_regressions.py --check`: 21 regressions, 18 trace pairs, 35
  negative controls, 0 removed orphans.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 288 mutants
  killed, 0 survived/invalid/failed.
- `coverage_report.py --write-report`: 551 verified obligations owned by
  property, 114 not yet owned. Full `invariant_checks.py` is re-run at the
  Phase 3 exit gate and as part of the final verify.

**Not done in this work item**

- 114 `verified` normative obligations still have no owning property
  (features/agents-in-chats, features/encrypted-media and transports/nostr
  remain).

### Work item 15: encrypted media and agents in chats features

**Changes**

- Added `protocol/encrypted_media.qnt` and
  `properties/encrypted_media_properties.qnt` with 6 independent properties
  covering all 15 previously unowned verified obligations in
  `features/encrypted-media.md`: `P-EM-MULTI-ATTACHMENT-01`,
  `P-EM-LOCATOR-HASH-01`, `P-EM-SECRET-HANDLING-01`, `P-EM-NONCE-01`,
  `P-EM-VALIDATION-01` and `P-EM-FETCH-AVAILABILITY-01`, each with a
  matching `NV_P_*` non-vacuity predicate and `PropertyWitness_P_*` run.
- Added `protocol/agents_in_chats.qnt` and
  `properties/agents_in_chats_properties.qnt` with 16 independent properties
  covering all 29 previously unowned verified obligations in
  `features/agents-in-chats.md`: `P-AGENTS-TAG-CARDINALITY-01`,
  `P-AGENTS-E-TAG-01`, `P-AGENTS-ITEM-IDENTITY-01`,
  `P-AGENTS-ITEM-SHAPE-01`, `P-AGENTS-SHORTENING-01`,
  `P-AGENTS-SESSION-RIGHTS-01`, `P-AGENTS-VERSION-ACCEPT-01`,
  `P-AGENTS-CURRENT-VERSION-01`, `P-AGENTS-ORPHAN-VERSION-01`,
  `P-AGENTS-VERSION-AUTHOR-01`, `P-AGENTS-REQUEST-ACTION-01`,
  `P-AGENTS-SETTLE-01`, `P-AGENTS-TOLERANT-READING-01`,
  `P-AGENTS-APPROVAL-STABILITY-01`, `P-AGENTS-OTHER-AGENT-01` and
  `P-AGENTS-SIZE-01`, each with a matching `NV_P_*` predicate and
  `PropertyWitness_P_*` run.
- Added assumptions `A-ENCRYPTED-MEDIA` and `A-AGENTS-IN-CHATS` with upstream
  citations to `spec/assumptions.yaml`; added `encrypted_media` and
  `agents_in_chats` bounds entries and regenerated
  `tla/generated/encrypted_media.tla` and
  `tla/generated/agents_in_chats.tla`.
- Attached all 44 newly owned verified obligations (15 + 29) in
  `spec/obligations-triage.yaml`, all with `reviewed: false`.
- Registered 22 primary mutants `MUT-EM-*` and `MUT-AGENTS-*` in
  `spec/mutant-targets.yaml`.
- Regenerated `spec/obligations.yaml`, ownership in `spec/properties.yaml`,
  `spec/claims.yaml` and `reports/coverage-report.md`.

**Validation state**

- `quint typecheck` passed for both models and property modules; all 22 witness
  runs pass.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 22 properties and 22 non-vacuity predicates: 132 runs, 0
  property violations, 0 unreached non-vacuity predicates.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 595
  (was 551; +44), normatively uncovered 0, untriaged normative 0; `--check` ok.
- `property_checks.py --json`: ok, 0 errors (311 properties, 307 active, 310
  mutants, 35 negative controls). `validate_bounds.py --json`: ok, 28 models,
  308 mapped properties. `model_typecheck.py --json`: ok (56 modules).
- `generate_tla.py --write/--check`: 28/28 generated, no drift.
  `generate_scenarios.py --check`: corpus digest
  `20518467ec6303738f9a891e8d44d1ae52d0a8835178460c168eb2d2b81a6cd2`, count
  180. `generate_regressions.py --check`: 21 regressions, 18 trace pairs, 35
  negative controls, 0 removed orphans.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 310 mutants
  killed, 0 survived/invalid/failed.
- `coverage_report.py --write-report`: 595 verified obligations owned by
  property, 70 not yet owned. Full `invariant_checks.py` is re-run at the
  Phase 3 exit gate and as part of the final verify.

**Not done in this work item**

- 70 `verified` normative obligations still have no owning property
  (`transports/nostr.md`).

### Work item 16: Nostr transport envelope, encryption, Welcome and validation properties

**Changes**

- Added `protocol/nostr_transport_envelope.qnt` and
  `properties/nostr_transport_envelope_properties.qnt` with 26 independent
  properties covering 42 previously unowned verified obligations in
  `transports/nostr.md`:
  `P-NOSTR-EVENT-AUTH-01`, `P-NOSTR-TAG-TRUST-01`,
  `P-NOSTR-RELAY-URL-01`, `P-NOSTR-GROUP-MSG-KEY-01`,
  `P-NOSTR-GROUP-MSG-KDF-01`, `P-NOSTR-GROUP-MSG-NONCE-01`,
  `P-NOSTR-GROUP-MSG-DECRYPT-01`, `P-NOSTR-GROUP-MSG-EVIDENCE-01`,
  `P-NOSTR-DECRYPT-CANDIDATES-01`, `P-NOSTR-DECRYPT-FAILURE-01`,
  `P-NOSTR-DECRYPT-REFUSED-01`, `P-NOSTR-EXPIRATION-01`,
  `P-NOSTR-INBOX-RELAY-01`, `P-NOSTR-WELCOME-INLINE-01`,
  `P-NOSTR-WELCOME-REINIT-ROUTE-01`, `P-NOSTR-WELCOME-REINIT-CONSUME-01`,
  `P-NOSTR-KIND444-RELAYS-01`, `P-NOSTR-KIND444-SEAL-01`,
  `P-NOSTR-WELCOME-ADDRESSED-01`, `P-NOSTR-WELCOME-NONTARGET-01`,
  `P-NOSTR-WELCOME-REINIT-GUARD-01`, `P-NOSTR-PAIRING-01`,
  `P-NOSTR-PEEL-VALIDATION-01`, `P-NOSTR-PEEL-SHAPES-01`,
  `P-NOSTR-DEDUP-01` and `P-NOSTR-ORDER-EVIDENCE-01`, each with a matching
  `NV_P_*` non-vacuity predicate and `PropertyWitness_P_*` run.
- Added assumption `A-NOSTR-TRANSPORT-ENVELOPE` with upstream citations to
  `spec/assumptions.yaml`, the `nostr_transport_envelope` bounds entry to
  `tla/cfg/bounds.yaml`, and regenerated
  `tla/generated/nostr_transport_envelope.tla`.
- Attached all 42 newly owned verified obligations in
  `spec/obligations-triage.yaml`, all with `reviewed: false`.
- Registered 26 primary mutants `MUT-NOSTR-*` in
  `spec/mutant-targets.yaml`.
- Regenerated `spec/obligations.yaml`, ownership in `spec/properties.yaml`,
  `spec/claims.yaml` and `reports/coverage-report.md`.

**Validation state**

- `quint typecheck` passed for the model and property module; all 26 witness
  runs pass.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 26 properties and 26 non-vacuity predicates: 156 runs, 0
  property violations, 0 unreached non-vacuity predicates.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 637
  (was 595; +42), normatively uncovered 0, untriaged normative 0; `--check` ok.
- `property_checks.py --json`: ok, 0 errors (337 properties, 333 active, 336
  mutants, 35 negative controls). `validate_bounds.py --json`: ok, 29 models,
  334 mapped properties. `model_typecheck.py --json`: ok (58 modules).
- `generate_tla.py --write/--check`: 29/29 generated, no drift.
  `generate_scenarios.py --check`: corpus digest
  `20518467ec6303738f9a891e8d44d1ae52d0a8835178460c168eb2d2b81a6cd2`, count
  180. `generate_regressions.py --check`: 21 regressions, 18 trace pairs, 35
  negative controls, 0 removed orphans.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 336 mutants
  killed, 0 survived/invalid/failed.
- `coverage_report.py --write-report`: 637 verified obligations owned by
  property, 28 not yet owned. Full `invariant_checks.py` is re-run at the
  Phase 3 exit gate and as part of the final verify.

**Not done in this work item**

- 28 `verified` normative obligations still have no owning property
  (`transports/nostr.md` delivery and selection clauses).

### Work item 17: Nostr transport delivery, publication and selection properties

**Changes**

- Added `protocol/nostr_transport_delivery.qnt` and
  `properties/nostr_transport_delivery_properties.qnt` with 19 independent
  properties covering the remaining 28 previously unowned verified obligations
  in `transports/nostr.md`:
  `P-NOSTR-KP-PUBLICATION-01`, `P-NOSTR-KP-CLIENT-TAG-01`,
  `P-NOSTR-KP-APP-COMPONENTS-01`, `P-NOSTR-KP-SLOT-NEWEST-01`,
  `P-NOSTR-KP-SLOT-ID-01`, `P-NOSTR-KP-SLOT-DEDUP-01`,
  `P-NOSTR-KP-SLOT-ORDER-01`, `P-NOSTR-WELCOME-MIXED-COMMIT-01`,
  `P-NOSTR-WELCOME-DECODE-FAILURE-01`, `P-NOSTR-PUBLISH-FANOUT-01`,
  `P-NOSTR-REQ-ACK-01`, `P-NOSTR-SELECT-0X8014-01`,
  `P-NOSTR-SELECT-FAILCLOSED-01`, `P-NOSTR-SELECT-NEWER-0X8014-01`,
  `P-NOSTR-SELECT-TRANSITIONAL-01`, `P-NOSTR-SELECT-RECEIVER-POLICY-01`,
  `P-NOSTR-SLOT-DELETION-01`, `P-NOSTR-SUBSCRIPTION-01` and
  `P-NOSTR-WIRE-SIZE-TREE-SOURCE-01`, each with a matching `NV_P_*`
  non-vacuity predicate and `PropertyWitness_P_*` run.
- Added assumption `A-NOSTR-TRANSPORT-DELIVERY` with upstream citations to
  `spec/assumptions.yaml`, the `nostr_transport_delivery` bounds entry to
  `tla/cfg/bounds.yaml`, and regenerated
  `tla/generated/nostr_transport_delivery.tla`.
- Attached all 28 newly owned verified obligations in
  `spec/obligations-triage.yaml`, all with `reviewed: false`.
- Registered 19 primary mutants `MUT-NOSTR-*` in
  `spec/mutant-targets.yaml`.
- Regenerated `spec/obligations.yaml`, ownership in `spec/properties.yaml`,
  `spec/claims.yaml` and `reports/coverage-report.md`.

**Validation state**

- `quint typecheck` passed for the model and property module; all 19 witness
  runs pass.
- Bounded simulation (`quint run --max-samples 2000 --max-steps 20`, seeds 7, 11,
  20261231) over all 19 properties and 19 non-vacuity predicates: 114 runs, 0
  property violations, 0 unreached non-vacuity predicates.
- `generate_spec_artifacts.py`: verified obligations 665, owned by property 665
  (was 637; +28), normatively uncovered 0, untriaged normative 0; `--check` ok.
- `property_checks.py --json`: ok, 0 errors (356 properties, 352 active, 355
  mutants, 35 negative controls). `validate_bounds.py --json`: ok, 30 models,
  353 mapped properties. `model_typecheck.py --json`: ok (60 modules).
- `generate_tla.py --write/--check`: 30/30 generated, no drift.
  `generate_scenarios.py --check`: corpus digest
  `20518467ec6303738f9a891e8d44d1ae52d0a8835178460c168eb2d2b81a6cd2`, count
  180. `generate_regressions.py --check`: 21 regressions, 18 trace pairs, 35
  negative controls, 0 removed orphans.
- `mutation_gate.py --json --jobs 8 --timeout 60`: passed, all 355 mutants
  killed, 0 survived/invalid/failed.
- `coverage_report.py --write-report`: 665 verified obligations owned by
  property, 0 not yet owned. Full `invariant_checks.py` and `verify_all.py`
  are run at the Phase 3 exit gate.

**Not done in this work item**

- The Phase 3 exit gate checks (full invariant sweep and `verify_all.py`) and
  the observation/ownership labelling of 19 properties without owning
  obligations remain.

### Work item 18: Phase 3 exit-gate ownership and observation labelling

**Changes**

- Co-owned five properties with the exact normative obligations they verify,
  preserving all existing owners:
  `P-INB-AUTH-01` on
  `protocol-core/convergence.md#candidate-branches@L209-L210/2`;
  `P-LIFE-TERM-01` on
  `protocol-core/group-state.md#legal-transitions@L121-L122/7` and
  `/L122-L126/8`; `P-LIFE-TRANS-01` on
  `protocol-core/group-state.md#legal-transitions@L120-L121/1`;
  `P-PAY-CANON-01` on
  `foundation/application-messages.md#encoding@L56-L56/1`.
- Added `P-INB-AUTH-01` to `C-CONV-ORDERING` and `P-CONV-PARENT-01` to
  `C-INBOUND-TERMINAL` so cross-owner obligations remain claim-supported.
- Labelled the remaining 15 unowned properties with `observation: true` and an
  `observation_note` citing the upstream definitional or declarative text
  they observe (or, for the ambiguity probes, reference-oracle self-test and
  draft ReInit model, the reason they are not active obligation evidence).
- Extended `scripts/property_checks.py` to reject an unowned property that is
  not labelled an observation (`UNOWNED_PROPERTY`), require an
  `observation_note`, reject an observation that also owns obligations, and
  added self-tests for these rules. `scripts/coverage_report.py` and
  `scripts/report.py` now list observation properties separately from
  unowned properties.

**Validation state**

- `generate_spec_artifacts.py`: verified obligations 665, owned by property
  665, normatively uncovered 0, untriaged normative 0; `--check` ok.
- `property_checks.py --json`: ok, 0 errors; `--self-test`: ok, all tests
  pass. `validate_bounds.py --json`: ok, 30 models, 353 mapped properties.
- `coverage_report.py --write-report`: properties with no owning obligations
  0; 15 properties explicitly labelled observations.
- Full `invariant_checks.py` and `verify_all.py` from the clean committed
  tree are run next at the Phase 3 exit gate.

### Phase 3 exit gate

- Ran the full `scripts/invariant_checks.py --json --jobs 8` from clean
  committed HEAD `75c7f89`: outcome `passed` over 353 registered Quint
  properties across all declared seeds (7, 11, 20261231): 351 passed, 2
  expected-falsified findings reproduced (`P-CONV-DEPTH-01`,
  `P-CONV-PART-01`), 0 unexpected violations, 0 expected-outcome mismatches,
  0 errors; every non-vacuity predicate reached.
- `scripts/mutation_gate.py` result for the full registry: 355/355 mutants
  killed (0 survived/invalid/failed).
- `generate_spec_artifacts.py`: all 665 `verified` normative obligations are
  owned by a property; 0 verified-unowned; 0 normative uncovered; 0 untriaged
  normative. `coverage_report.py`: 0 properties without an owning obligation
  and no observation label; 15 properties explicitly labelled observations
  with upstream citations and reasons.
- `property_checks.py --json --self-test`: all validator self-tests pass;
  `validate_bounds.py`: 30 models / 353 mapped properties; `model_typecheck.py`:
  60 modules pass.
- Increased the `CHECK-MUTATION-GATE` aggregate timeout in
  `scripts/verify_all.py` from 600000 ms to 1800000 ms because the growing
  mutant set (355) takes about 13 minutes at `--jobs 8`; this is an
  operational timeout for the same gate, not a lowered assurance check.
- `verify_all.py --mode verify --baseline HEAD --offline --json` from the
  clean committed tree at `99d0c63` completed with exit code 0: `ok: true`,
  `partial: false`, 370 checks, `expected_outcome_mismatches: []`, `errors: []`,
  every aggregate check `passed` (registry, validator, validator self-test,
  toolchain, bounds, model typecheck, oracle KAT/differential, ambiguity,
  conformance corpus, regression ledger, mutation gate, invariants, TLA drift),
  and the two expected falsified findings (`P-CONV-DEPTH-01`,
  `P-CONV-PART-01`) matched their declared expected outcomes.
  `report_digest` `1d3c122a4cef0bc3818c0ee57993cf7806fa9893fae67741742c32c0f9cb9a0e`,
  `bundle_manifest_digest` `d4f8b53e1971bafef52dbf0fd4a04d4f98fbc676f3197fedf1a36287c22ace40`.


### Work item 19: Phase 4 bounded exhaustive model checking

**Changes**

- Added `scripts/bounded_modelcheck.py` and registered it in
  `scripts/verify_all.py` as aggregate check `CHECK-BOUNDED-MODELCHECK`
  (timeout 1800000 ms, `--jobs 4`), so no retired model-checking script was
  revived. The new check runs `quint verify --backend apalache` on the Quint
  models/property modules and TLC on focused findings from
  `tla/generated/<model>.tla`.
- Added `tla/cfg/modelcheck.yaml`: schema version 1, per-model constants from
  `tla/cfg/bounds.yaml`, per-model max steps, timeout, heap, batching strategy
  and an explicit honest-bound rationale. Added finding entries and wrappers
  `tla/properties/ConvergenceDepthFinding.tla`,
  `tla/properties/ConvergencePartitionFinding.tla` with configs under
  `tla/cfg/modelcheck/`.
- Refactored the Quint models so bounded model checking is supported without
  changing modeled semantics under the declared bounds:
  `protocol/app_witness.qnt`, `protocol/convergence.qnt`,
  `protocol/components.qnt` (constant offset windows and pure initial-state
  definition), with property modules `properties/app_witness_properties.qnt`,
  `properties/components_properties.qnt`,
  `properties/convergence_properties.qnt`, `properties/retained_properties.qnt`
  updated accordingly, and regenerated `tla/generated/app_witness.tla`,
  `tla/generated/components.tla`, `tla/generated/convergence.tla`.
- Updated `spec/mutant-targets.yaml` for the refactored witness-window guard
  and raised the `convergence` timeout in `tla/cfg/bounds.yaml` to 180000 ms.
- Wired the new check into evidence validation and reporting:
  `scripts/validate_evidence.py` validates the result schema, tool versions,
  model/result coverage against `spec/properties.yaml`, per-model constants and
  bounds agreement, TLC wrapper/config presence and contents, observed trace
  state, outcome counts and expected outcomes; `scripts/report.py` adds a
  bounded-modelcheck section to the report; `scripts/hermetic.py` now includes
  `tla/properties/*.tla` and `tla/support/*.tla` in hashed inputs.
- Per-property results record tool, version, exact bound (max steps and
  constants for Apalache; max depth, wrapper, config and constants for TLC),
  outcome, result and wall time. Derived constant windows preserve the
  modeled bounds, and the smaller step bounds used for infeasible models are
  recorded explicitly with rationale rather than silently dropped: max_steps 2
  for 23 models, 1 for heavy models (`authz`, `component_rules`,
  `durability`, `member_departure`, `nostr_routing`, `convergence`) and 0 for
  `keypackages` (observed grouped 1-step >300 s, single >100 s, TLC depth 1
  >3 min and >2M states queued). Timeout or OOM is classified
  `inconclusive`, never a pass.
- Wall-time durations in per-property results are deterministic strings
  (`elapsed: <secs>s`) normalized to `<DURATION>` in hashed evidence;
  observed numeric timings are narrative only.

**Validation state**

- Full `scripts/bounded_modelcheck.py --json --jobs 4`: `ok: true`,
  `partial: false`, outcome `passed`, 353 properties across 30 models:
  351 passed, 2 expected-falsified findings reproduced (`P-CONV-DEPTH-01`,
  `P-CONV-PART-01` via TLC trace state 8), 0 unexpected outcomes, 0
  expected-outcome mismatches, 0 errors. Slowest properties in that run:
  `P-CONV-ORDER-01` 75.4 s, `P-CONV-LIVE-01`, `P-CONV-AGREE-01`,
  `P-CONV-FORK-01` and convergence properties around 53-87 s; TLC focused
  findings about 1-4 s each.
- `validate_evidence._validate_bounded_modelcheck_result` accepted the run
  with 0 errors; tool version strings read `quint 0.35.1 / apalache 0.62.4`
  and `tla2tools 1.7.4 / TLC2 Version 2.19`.
- `generate_tla.py --check --json`: ok, 30/30 generated with no drift;
  `property_checks.py --json`: ok; `property_checks.py --self-test`: ok;
  `validate_bounds.py --json`: ok, 30 models, 353 mapped properties;
  `validate_evidence.py --self-test`: ok.

**Not done in this work item**

- Inductive invariants, unbounded Lean proofs, TLA liveness wrappers and the
  Phase 4 property evidence-class schema/report update remain for subsequent
  work items. Per-property reported class stays conservative until then.

### Work item 20: Phase 4 unbounded Lean proofs

**Changes**

- Completed the unbounded Lean 4.33.1 proof development under `lean/` with
  no Mathlib and no sorry/admit: `ConvergenceSafety.lean` (P-CONV-AGREE-01,
  P-CONV-ORDER-01, P-CONV-FORK-01, P-CONV-PARENT-01, P-CONV-SOURCE-EPOCH-01),
  `RetainedSafety.lean` (P-RET-ANCHOR-01, P-RET-APPWIN-01, P-RET-RECLASS-01),
  `RetainedEvents.lean` (P-RET-STORE-01, P-RET-MATERIAL-01, P-RET-LATE-01,
  P-RET-FUTURE-01, P-RET-PRUNE-01), `Authorization.lean` plus
  `AuthorizationProofs.lean` (P-AUTHZ-AUTH-01, P-AUTHZ-COUPLE-01,
  P-AUTHZ-DISP-01, P-AUTHZ-TERMINAL-01), `InboundOutcome.lean`
  (P-INB-OUTCOME-01), `MemberDepartureRemoved.lean` (P-DEP-REMOVED-01),
  `GroupStateReinit.lean` (P-GS-REINIT-01), `ReinitAtomic.lean`
  (P-REINIT-ATOMIC-01).
- Added `spec/lean-proofs.yaml` recording for 21 properties the Lean theorem,
  module file, explicit assumptions, and pinned upstream citation line ranges.
- Rewrote `scripts/run_lean_checks.py` as a deterministic proof-kernel
  pipeline: it compiles the dependency closure in a private temporary
  directory under `hermetic.subprocess_env()`, rejects compiler warnings and
  code-level sorry/admit or custom axioms, checks every theorem with
  `#print axioms` (only `propext`, `Classical.choice`, `Quot.sound` are
  allowed), and emits deterministic JSON without timestamps or host paths.
  It supports `--property <pid>` for per-property manifests.
- Integrated `CHECK-LEAN-PROOFS` as an aggregate check in
  `scripts/verify_all.py` and added a `lean-proof` property check for
  properties whose checker is `lean`. Added strict validation of Lean
  result coverage, metadata, theorem axioms, annotations and citations in
  `scripts/validate_evidence.py`, report rendering in `scripts/report.py`,
  and `lean/*.lean` hashing in `scripts/hermetic.py`.

**Validation state**

- All 12 Lean modules compile with return code 0 and empty stdout/stderr
  under the hermetic Lean 4.33.1 toolchain.
- `python3 scripts/run_lean_checks.py --json`: `ok: true`, outcome
  `passed`, 21/21 theorems kernel-checked, no disallowed axioms; per-property
  mode checked for P-CONV-AGREE-01.
- `validate_evidence.py --self-test --json` and `property_checks.py --json`
  remain passing; Python scripts compile.

**Not done in this work item**

- Property registry scope/checker updates, inductive invariant checks,
  liveness wrappers and evidence-class cross-validation remain for subsequent
  work items.

### Work item 21: Phase 4 TLA liveness checks

**Changes**

- Added `scripts/liveness_checks.py` and registered it in `scripts/verify_all.py`
  as aggregate check `CHECK-LIVENESS` (timeout 1800000 ms), plus a per-property
  `liveness-property` check for the nine active liveness properties. No retired
  script was revived.
- Added `tla/cfg/liveness.yaml` (schema version 1, checker
  `tlc-paired-fair-unfair-liveness`, `universal_claim: false`,
  `bounded_evidence: true`) with three cases: `publication` (3 properties),
  `inbound` (3 properties) and `convergence` (3 properties). Each case extends
  a committed `tla/generated/*.tla` model with a thin wrapper under
  `tla/properties/` defining explicit weak fairness (`FairSpec`) and an
  otherwise identical unfair specification (`UnfairSpec`). Every property is
  checked once with fairness (expected pass over the complete finite reachable
  state space) and once without (expected temporal counterexample as paired
  non-vacuity control).
- Completed `tla/properties/PublicationLiveness.tla`,
  `tla/properties/ConvergenceLiveness.tla` and added
  `tla/properties/InboundLiveness.tla`; added or updated paired fair/unfair
  TLC configs under `tla/cfg/M1/` and `tla/cfg/M2/`; registered
  `A-FAIR-PUBLICATION` and related fairness assumptions in
  `spec/assumptions.yaml`; added the nine liveness properties to
  `spec/properties.yaml`.
- Wired validation and reporting: `scripts/validate_evidence.py` validates
  liveness config coverage, case records, paired run metrics, complete state
  space markers, tool versions, expected unfair counterexamples, per-property
  partial manifests, and summary counts; `scripts/property_checks.py` validates
  the liveness registry/config bindings and adds self-tests;
  `scripts/report.py` renders liveness results; `scripts/validate_bounds.py`
  and `scripts/affected_claims.py` cover the new config and fairness inputs.

**Validation state**

- `python3 scripts/liveness_checks.py --json`: `ok: true`, outcome
  `passed`, `partial: false`, 9 properties across 3 cases (9 passed, 0 failed,
  0 inconclusive) with every unfair control reporting its expected temporal
  counterexample under TLC `tla2tools 1.7.4` / `TLC2 Version 2.19` and
  `openjdk 21.0.12`; no timeouts or errors.
- `python3 scripts/validate_evidence.py --self-test --json` and
  `python3 scripts/property_checks.py --json` pass; Python scripts compile.
- Full gate at commit `45761a6` (clean committed tree):
  `python3 scripts/verify_all.py --mode verify --baseline HEAD --offline --json`
  exited 0 with `ok: true`, `partial: false`, 382 checks,
  outcomes `passed: 378`, `falsified: 4`, zero expected-outcome mismatches and
  zero errors; `report_digest`
  `3bddfe40875b95b771de0270d99718e120e06a7089ee08f14cae8f2e287284ce`,
  `bundle_manifest_digest`
  `de58851c81b13bc1a851501ba814c06116c94ac13815ff652be96c40bbafa5bc`.

**Not done in this work item**

- Finite-slice conditional liveness observations are not unbounded liveness
  proofs and do not count as assurance. Evidence-class relabeling,
  cross-validation of claimed classes against tool results, and core-safety
  mapping with supporting theorems remain for the next work item.

### Work item 22: Phase 4 evidence-class relabeling, cross-validation and core safety mapping

**Changes**

- Added `scripts/evidence_classes.py` as the single derivation of a
  property's claimed evidence class from its declared checker, scope, kind and
  expected outcome, plus the structural simulation-backed predicate matching
  `bounded_modelcheck._simulation_properties`. Effective evidence is computed
  with `effective_evidence_class`: a claimed class is accepted only when the
  per-property manifest outcome matches the registry expectation and the
  matching aggregate tool row (CHECK-BOUNDED-MODELCHECK, CHECK-LEAN-PROOFS or
  CHECK-LIVENESS) agrees in tool identity, outcome, model/module/predicate
  metadata and, for Lean, theorem/file metadata and allowed axioms. Missing,
  incomplete or mismatched evidence downgrades the effective class to
  `unverified`.
- Relabeled all 353 simulation-backed properties in `spec/properties.yaml`
  from the predecessor `quint`/`witness` declaration to the class each
  property actually exercises: 330 expected-pass properties now declare
  `apalache`/`bounded`, 21 Lean-proved properties declare `lean`/`proof`,
  and 2 expected-falsified findings (`P-CONV-DEPTH-01`, `P-CONV-PART-01`)
  declare `tlc`/`bounded`. Property definitions were otherwise unchanged
  (the file remains canonical `yaml.safe_dump` output). The 9 liveness
  properties remain `tlc`/`liveness`, the 2 ambiguity probes remain
  `ambiguity-check`/`bounded` and the reference-oracle self-test remains
  `reference-oracle-self-test`/`trace-replay`.
- Replaced remaining `checker == "quint"` selectors with the structural
  simulation-backed predicate in `scripts/mutation_gate.py`,
  `scripts/invariant_checks.py`, `scripts/validate_bounds.py`,
  `scripts/affected_claims.py` and `scripts/verify_all.py`. Per-property
  verification manifests remain Quint trace-witness runs for simulation-backed
  properties (Lean properties run their Lean proof, liveness properties their
  TLC check, ambiguity and oracle properties their probes); aggregate tool
  checks supply the claimed-class evidence and are cross-validated against
  each property's declared class. `scripts/liveness_checks.py` now selects
  liveness properties strictly by `checker=tlc`, `kind=liveness`,
  `scope=liveness`.
- Added `spec/core-safety.yaml` (schema version 1) mapping all seven required
  core safety bullets to active `proved-under-assumptions` properties and
  pinned upstream citations:
  `CS-CONVERGENCE` -> `P-CONV-AGREE-01`, `P-CONV-ORDER-01`,
  `P-CONV-FORK-01`, `P-CONV-PARENT-01`, `P-CONV-SOURCE-EPOCH-01`;
  `CS-EPOCH-MONOTONICITY` -> `P-RET-ANCHOR-01` with supporting theorems;
  `CS-AUTHORIZATION` -> `P-AUTHZ-AUTH-01`, `P-AUTHZ-COUPLE-01`,
  `P-AUTHZ-DISP-01`, `P-AUTHZ-TERMINAL-01`;
  `CS-REMOVED-MEMBER` -> `P-DEP-REMOVED-01`, `P-AUTHZ-AUTH-01`;
  `CS-INBOUND-TERMINAL` -> `P-INB-OUTCOME-01`;
  `CS-RETAINED-BOUNDS` -> all eight `P-RET-*` Lean-proved properties;
  `CS-REINIT` -> `P-GS-REINIT-01` (old-group closure and PSK erasure).
  Core safety is discharged by unbounded Lean proofs rather than Apalache
  `Inv_` inductive checks; no inductive invariant checks were added.
- Added `scripts/core_safety.py` validating the mapping schema, required
  bullets, active proof-class properties, Lean registry/theorem presence,
  supporting theorem annotations, absence of sorry/admit or custom axioms, and
  upstream citation ranges.
- Added three supporting Lean theorems to `lean/RetainedSafety.lean`
  (`RetStep_anchor_same`, `RetStep_tip_mono`, `RetReach_anchor_le_tip`)
  annotated with `-- @core-safety CS-EPOCH-MONOTONICITY` and
  `-- @assumptions`, and extended `scripts/run_lean_checks.py` to compile
  their dependency closure, probe `#print axioms`, reject disallowed axioms
  and emit supporting theorem results alongside the 21 property proofs.
- Updated `scripts/property_checks.py` to validate claimed-class shape
  (`EVIDENCE_CLASS_CLAIM`), modelcheck configuration, Lean proof metadata and
  core-safety mapping, and added self-tests for rejected claims and tampering.
- Updated `scripts/report.py` to report claimed and effective evidence class
  per property, embed matching bounded-modelcheck/Lean/liveness rows, compute
  claim assurance dynamically, add a core-safety section, supporting-theorem
  table and summary fields, and revise non-claims so they describe the active
  bounded, Lean and liveness pipelines. Claim assurance counts only active
  claims whose bound properties are active, passed, simulation-consistent and
  backed by effective `proved-under-assumptions` or
  `model-checked-bounded` evidence; falsified findings are not counted.
- Updated `scripts/validate_evidence.py` to validate core-safety supporting
  theorems and mapping, to cross-validate every claimed class against the
  per-property manifest and aggregate tool rows (including reverse coverage),
  and to cross-check report property classes, claim assurance flags, summary
  counts and core-safety status; added tamper self-tests for missing/mismatched
  bounded rows, Lean kernel failure, liveness unfair-control tampering,
  aggregate failure, supporting theorem tampering and report overclaiming.

**Validation state**

- `python3 scripts/property_checks.py --json`: `ok: true`, 0 errors;
  `--self-test --json`: `ok: true`, 35 tests passed.
- `python3 scripts/run_lean_checks.py --json`: `ok: true`, outcome
  `passed`, 21 property proofs and 3 supporting theorems kernel-checked with
  only `propext`/`Quot.sound` (no sorry/admit, no disallowed axioms).
- `python3 scripts/validate_bounds.py --json`: `ok: true`, 0 errors;
  `python3 scripts/liveness_checks.py --json`: `ok: true`, outcome
  `passed`, 9/9 properties, 3 cases;
  `python3 scripts/affected_claims.py --check --json`: `ok: true`, no
  unmapped paths, and synthetic changed-path checks for `lean/`,
  `spec/core-safety.yaml`, `spec/lean-proofs.yaml`,
  `tla/cfg/modelcheck.yaml` and `spec/properties.yaml` mapped to expected
  properties.
- `python3 scripts/validate_evidence.py --self-test --json`: `ok: true`,
  41 tests passed (including the new evidence-class, supporting-theorem and
  report-assurance tamper tests).
- `generate_spec_artifacts.py --check`, `generate_tla.py --check` (30/30
  models, no drift), `generate_regressions.py --check` and
  `generate_scenarios.py --check` all exited 0.
- Synthetic manifest-bundle smoke test of `report.build_report`: effective
  class counts matched claims (332 `model-checked-bounded`, 21
  `proved-under-assumptions`, 9 `model-checked-liveness`, 2
  `ambiguity-probe`, 1 `reference-oracle-self-test`); 7 active claims were
  counted (`C-AUTHZ`, `C-COMPONENTS`, `C-CONV-ORDERING`,
  `C-CONV-WITNESS`, `C-INBOUND-TERMINAL`, `C-LIFECYCLE`,
  `C-PAYLOAD`), `C-CONV-FINDINGS` was not counted because its bound
  properties are falsified findings, and all 7 core-safety bullets were
  satisfied. This was a synthetic fixture for report-rendering coverage, not
  verification evidence.
- Single-property `verify_all.py --mode verify --only <id>` partial replays
  passed (`partial: true`) for representative classes: `P-RET-ANCHOR-01`
  (Lean), `P-GS-CANON-01` (Apalache/witness), `P-CONV-DEPTH-01`
  (expected falsified), `P-PUB-LIVENESS-01` (liveness),
  `P-AMB-PAYLOAD-01` (ambiguity) and `P-CONF-TRACE-01`
  (reference-oracle self-test).
- Obligation accounting: all 665 `verified` obligations are owned by
  properties whose declared class is `model-checked-bounded` or
  `proved-under-assumptions`; zero normative obligations are uncovered.
- Full `verify_all.py --mode verify --baseline HEAD --offline --json` on the
  committed tree is recorded in Work item 23.

**Not done in this work item**

- No Apalache inductive `Inv_` checks were added; core safety is covered by
  the unbounded Lean proofs above, with supporting epoch-monotonicity lemmas.
- Security claims in Tamarin (Phase 5), conformance against a real
  implementation (Phase 6), upstream finding notes (Phase 7), draft
  obligations (Phase 8) and pin/CI/release/review work (Phase 9) remain.

### Work item 23: Phase 4 final full verification gate

**Changes**

- No source changes. Recorded the clean-tree full verification run for
  commit `cfd93e3`.

**Validation state**

- `python3 scripts/verify_all.py --mode verify --baseline HEAD --offline --json`
  at commit `cfd93e3` (clean tree) exited 0 with `ok: true`,
  `partial: false`, 382 checks: 378 `passed`, 4 expected `falsified`, zero
  expected-outcome mismatches and zero errors; `report_digest`
  `e94be0af357a3856b9c042252cb2722a204a867f5e8aede44f9102c41756493e`,
  `bundle_manifest_digest`
  `296dcc3fca98b3009dcafe2fcd61ac4d1323443bcba687501120e769118f173e`.

**Not done in this work item**

- None.

### Work item 24: Phase 5 security properties in Tamarin

**Changes**

- Added `spec/tamarin.yaml` (schema version 1) registering seven active
  theories under `security/tamarin/`: `group_messages_v1`,
  `epoch_secrecy_v1`, `welcome_keypackage_v1`, `reinit_psk_v1`,
  `authorization_proof_v1`, `agent_delegation_v1` and
  `pairing_security_v1`. Each of the 21 property lemmas (`all-traces`,
  unbounded, no theory options) is bound to a paired `exists-trace`
  executability lemma and one mutant under `security/tamarin/mutants/`
  (21 mutants). Pairing executability lemmas declare
  `executability_options: ["--bound=20"]` with an explicit note that the
  bound applies only to the two existence witnesses (minimal handshake
  witness 17 steps); all property lemmas run with empty options.
- Added the seven theories and 21 mutants:
  - `group_messages_v1.spthy`: `T-GM-AUTH` (app-message authentication to a
    current member), `T-GM-CONF` (confidentiality against non-members),
    `T-GM-REMOVED` (removed member cannot authenticate);
  - `epoch_secrecy_v1.spthy`: `T-EPOCH-FS` (forward secrecy after advance),
    `T-EPOCH-PCS` (post-compromise epoch secrecy);
  - `welcome_keypackage_v1.spthy`: `T-WELCOME-KP-AUTH`, `T-WELCOME-BIND`,
    `T-WELCOME-CONF`, `T-WELCOME-NONREUSE`;
  - `reinit_psk_v1.spthy`: `T-REINIT-PSK`, `T-REINIT-NEWKEY`,
    `T-REINIT-BIND`;
  - `authorization_proof_v1.spthy`: `T-AUTHZ-UNFORG`, `T-AUTHZ-ENABLED`;
  - `agent_delegation_v1.spthy`: `T-AGENT-ACTS`, `T-AGENT-LISTED`,
    `T-AGENT-DELEG`;
  - `pairing_security_v1.spthy`: `T-PAIR-NEW-AUTH`,
    `T-PAIR-EXISTING-AUTH`, `T-PAIR-SECRECY`, `T-PAIR-NEUTRAL`.
- Added `spec/claims.yaml` top-level `security_claims` with 108 claims
  extracted from the 11 Phase 5 upstream documents
  (`security-considerations.md`, `foundation/mls-protocol.md`,
  `foundation/key-packages.md`, `foundation/identity.md`,
  `foundation/authorization-proofs.md`, `protocol-core/joining.md`,
  `protocol-core/reinit.md`, `features/device-pairing.md`,
  `features/encrypted-media.md`, `features/agents-in-chats.md`,
  `transports/nostr.md`), each carrying `statement`, `citation` with file
  and line range, `status` derived from upstream document status mapping,
  and one disposition: 27 `tamarin` (linked to the 21 `T-*` lemmas), 13
  `inherit-mls` (RFC 9420 / MLS result plus `mls_use_evidence` property ids
  and optionally Tamarin lemmas), and 68 `out-of-scope` (per-claim reason).
  Claim statuses: 57 `active`, 18 `draft`, 33 `proposed`; every active
  claim's supporting properties are active. Canonical output regenerated
  with `scripts/generate_spec_artifacts.py`; security claims were not
  hand-edited after generation.
- Added `scripts/tamarin_registry.py` (strict registry loader and file/binding
  validation), `scripts/tamarin_runner.py` (hermetic Tamarin/Maude
  resolution, invocation, wellformedness/outcome parsing) and
  `scripts/security_claims.py` (citation path/line validation, upstream doc
  status mapping, disposition-specific evidence checks, bidirectional
  lemma/claim links, supporting-property existence and active-state checks).
- Rewrote `scripts/run_tamarin_checks.py` and
  `scripts/run_tamarin_mutation_controls.py` to use the registry and hermetic
  runner; updated `scripts/hermetic.py` input hashing to include
  `security/**/*.spthy` and `security/**/*.md`; updated
  `scripts/property_checks.py` to load/validate `spec/tamarin.yaml` and
  security claims (registry validation, security claim schema, citation,
  disposition evidence, dangling/mixed-evidence/unsupported checks and 10
  negative self-tests); updated `scripts/report.py` with Tamarin proof and
  mutant sections, per-security-claim `evidence_ok` and summary counts,
  report markdown/assurance sections; updated `scripts/validate_evidence.py`
  to validate Tamarin proof/mutant result details against the registry and
  report security claims (and added tamper self-tests); registered
  `CHECK-TAMARIN` (`tamarin-proofs`, timeout 2400000 ms) and
  `CHECK-TAMARIN-MUTANTS` (`tamarin-mutants`, timeout 1800000 ms) in
  `scripts/verify_all.py` with fail-closed outcome checks and deterministic
  bounds/state validation.
- Rewrote the top of `security/attacker-and-idealizations.md` as the active
  Phase 5 attacker/idealization record covering the upstream actor/trust
  boundary table, assumptions A1–A8, the global symbolic boundary, the seven
  active theories and per-theory attacker/idealization notes, the 21-lemma
  table, disposition categories, entry points and honest gaps; retained the
  old record under an explicit historical/deprecated banner. Updated
  `security/security-report.md` and `README.md` to describe active Tamarin
  checks and non-claims; legacy `distributed_convergence_v0.spthy`,
  `reinit_keypackage_auth_v1.spthy`, `security/pairing/device_pairing_v1.spthy`
  and old `MUT-TAMARIN-*` mutants remain historical and are not run by the
  active checks.

**Validation state**

- `python3 scripts/generate_spec_artifacts.py --check`: exit 0.
- `python3 scripts/property_checks.py --json`: `ok: true`, 0 errors;
  summary `security_claims: 108`, dispositions `{tamarin: 27,
  inherit-mls: 13, out-of-scope: 68}`, statuses `{active: 57, draft: 18,
  proposed: 33}`, `tamarin_lemmas: 21`. `--self-test --json`: `ok: true`,
  45 tests passed (including 10 new Tamarin/security-claim negative tests).
- `python3 scripts/run_tamarin_checks.py --json --jobs 2`: `ok: true`,
  outcome `passed`, 7 theories, 21 property lemmas verified unbounded
  (`all-traces`), 17 executability lemmas verified (`exists-trace`, pairing
  witness bounded `--bound=20` as documented), errors `[]`.
- `python3 scripts/run_tamarin_mutation_controls.py --json --jobs 4`:
  `ok: true`, outcome `passed`, total 21, killed 21, survived `[]`,
  inconclusive `[]`, errors `[]`.
- `python3 scripts/validate_evidence.py --self-test --json`: `ok: true`,
  43 tests passed (including Tamarin proof/mutant detail tamper and report
  security-claim overclaim/tamper tests).
- Targeted partial replays and the full gate on the committed tree are
  recorded in Work item 25.

**Not done in this work item**

- Computational security, post-quantum security and metadata privacy remain
  out of scope per claim; the Tamarin proofs are symbolic Dolev-Yao results
  under the recorded idealizations and assumptions A1–A8.
- Inherited MLS claims cite RFC 9420 and add Marmot use properties/Tamarin
  lemmas but do not re-prove MLS; no OpenMLS/wire-level refinement is
  claimed.
- Pairing executability witnesses are bounded at depth 20 (only existence
  witnesses; property lemmas unbounded); endpoint compromise, storage
  erasure, timers, rate limits and 2^42 guessing are excluded as recorded.
- Conformance against a real implementation (Phase 6), upstream finding notes
  (Phase 7), draft obligations (Phase 8) and pin/CI/release/review work
  (Phase 9) remain. No mapping is marked `reviewed: true`.

### Work item 25: Phase 5 final full verification gate

**Changes**

- No source changes. Recorded the clean-tree full verification run for
  commit `8646880`.

**Validation state**

- `python3 scripts/verify_all.py --mode verify --baseline HEAD --offline --json`
  at commit `8646880` (clean tree) exited 0 with `ok: true`,
  `partial: false`, `scope: full`, 384 checks: 380 `passed`, 4 expected
  `falsified` (`P-AMB-PAYLOAD-01`, `P-AMB-REINIT-01`,
  `P-CONV-DEPTH-01`, `P-CONV-PART-01`), zero expected-outcome mismatches
  and zero errors; `report_digest`
  `7deefeb9952035a8e1b133fe28ce455b633bd076639857f543897a7d543fc438`,
  `bundle_manifest_digest`
  `16ed6fd4c891f0ddf0d88e9ec82c49ed2c5ca287eb79904551aa8463c7deeeab`,
  `inputs_digest`
  `7ccb73834172782a67888a0aa5c3ce28e4c6bd69582f679473e5198a1bbc58ce`,
  `toolchain_digest`
  `20231e458e67aaf48b474fb73adc3e246af7e39f0d739fef0276b03bf649312a`.
  Aggregate checks included `CHECK-TAMARIN` and
  `CHECK-TAMARIN-MUTANTS`, both `passed`.

**Not done in this work item**

- None.

### Work item 26: Phase 6 conformance for tested obligations, codec vectors, model replay and MDK adapter

**Changes**

- Added `conformance/generators/obligation_cases.py` with 409 cases
  covering all 151 `tested` obligations across 16 families (agents,
  application-messages, canonical, components, encoding-media, identity,
  json, keypackages, mls, nostr-keypackage, nostr-tags, nostr-wire, policy,
  proofs, registries, urls), each case citing its obligation id and stating
  an expected outcome. Extended the reference oracle
  (`oracle/spec-ref/reference.py`) with the `obligation_case` rule evaluator
  and `OBLIGATION_RULE_CITATIONS`; extended
  `conformance/generators/scenarios.py` to append obligation cases and
  validate oracle outcomes against the expected outcomes; added
  `obligation_case` domain handling to `conformance/validate_trace.py`.
  Regenerated `conformance/corpus/generated/corpus.json` (589 cases:
  180 base + 409 obligation; digest
  `26ec1d8af138095e2639a9021237e1904f031f728ba06f82d638d9b26da09c41`).
- Filled `conformance_case_ids` in `spec/obligations-triage.yaml` for all 151
  tested obligations in place (preserving formatting) and regenerated
  `spec/obligations.yaml`; updated `scripts/property_checks.py` to require
  non-empty unique string lists for tested obligations' `conformance_case_ids`.
- Added 16 `NC-OBL-<FAMILY>` family negative controls to
  `conformance/negative_controls.yaml`; extended
  `conformance/run_conformance_tests.py` to check obligation-case trace
  outcomes, bidirectional obligation/corpus links, per-family coverage and
  rejection of mutated traces for every family.
- Rewrote `conformance/codec_vectors_test.py` using upstream-derived
  vectors only (QUIC canonical encoding, media-type canonicalization, NIP-01
  id/preimage, suite-slot derivation, MarmotPqWelcomeV1 fixed vector) with
  mutated negative controls; 63 checks pass.
- Added `scripts/conformance_model_replay.py` to export Quint ITF traces from
  `protocol/convergence.qnt` (`quint run --out-itf`, seeds 7/11/20261231,
  max_steps 30, max_samples 10), convert them via the mapping in
  `conformance/scenario-ir-mapping.md` and replay them through
  `validate_trace.py`; updated `conformance/scenario-ir-mapping.md` to
  document schema-2.0 mappings. Result: 3 traces, 93 states, 8 selection and 8
  disposition replays, 16 matched, 0 errors.
- Added standalone MDK Rust schema-2.0 adapter under
  `conformance/adapters/mdk-rust/` (`src/main.rs`, `src/json.rs`,
  `src/rules.rs`, `README.md`) derived from
  `../mdk/formal/adapter/src/main.rs` at MDK commit `a6431708cad3`
  without linking MDK/OpenMLS crate internals, plus offline runner
  `conformance/adapters/run_mdk_adapter.py` and recorded results
  `conformance/adapters/mdk-adapter-results.json`. All 409 obligation cases
  are `matched` with 0 divergences; 180 non-obligation corpus cases are
  explicitly rejected by the adapter as unsupported.
- Updated `conformance/adapters/adapters.yaml` mdk entry,
  `conformance/adapter-contract.md` (v2), `conformance/README.md`,
  `conformance/scenarios.json` (superseded note), `README.md`,
  `scripts/verify_all.py` (new aggregate checks `CHECK-CODEC-VECTORS`,
  `CHECK-CONFORMANCE-MODEL-REPLAY`, `CHECK-MDK-ADAPTER`),
  `scripts/validate_evidence.py` (new check ids), `scripts/hermetic.py`
  (adapter inputs), `scripts/affected_claims.py` (adapter coupling),
  `scripts/report.py` (non-claims wording) and
  `.github/workflows/formal-pr.yml` (new conformance steps). Added
  `reports/phase6-conformance-report.md` recording results, oracle fixes,
  legacy adapter checks and limitations.

**Validation state**

- `python3 scripts/generate_spec_artifacts.py --check`: exit 0, counts
  unchanged (normative 1081, verified 665, tested 151, uncovered 630,
  out-of-scope 265).
- `python3 scripts/property_checks.py --json`: `ok: true`, 0 errors;
  `--self-test --json`: `ok: true`, 45 tests passed.
- `python3 scripts/generate_scenarios.py --check --json`: `ok: true`,
  589 cases, digest as above.
- `python3 scripts/generate_regressions.py --check --json`: `ok: true`,
  21 regressions, 18 trace pairs, 35 negative controls.
- `python3 conformance/run_conformance_tests.py --json`: `ok: true`, 0
  errors; counts corpus 589, obligation_cases 409,
  obligation_case_families 16, obligation_family_negative_controls 16,
  negative_controls 35.
- `python3 conformance/codec_vectors_test.py`: `ok: true`, 63 checks,
  0 errors.
- `python3 scripts/conformance_model_replay.py --json`: `ok: true`, 16
  matched replays, 0 errors.
- `python3 conformance/adapters/run_mdk_adapter.py --check --json`:
  `ok: true`, 409/409 matched, 0 divergent, checked against committed
  results; source digest
  `65dee89949c67f3a37cb25093dfef0d368f1eb56e16852b714ec606f82b7213d`,
  case-results digest
  `e5feef3e60ba4bf954127f5cbb501631f02b42ceab4ac189b281b87ac9fb93aa`,
  results digest
  `f35252c49f5d887a783c56317a1c16e6befdbf0b4cd0429d27b88d1c77a23824`.
- `python3 scripts/validate_evidence.py --self-test --json`: `ok: true`,
  43 tests passed.
- Legacy adapters rechecked offline: `../mdk/formal/adapter/src/main.rs`
  builds with host rustc 1.100.1 and emits schema 1.0;
  `../whitenoise-android/formal/adapter-ts/adapter.ts` runs under Node
  v26.5.0 and emits schema 1.0.
- Full clean-tree gate result recorded in Work item 27.

**Not done in this work item**

- The adapter is standalone and does not link MDK/OpenMLS crate internals or
  execute MDK production engines; non-obligation base corpus cases remain on
  the reference oracle and synthetic fixtures only. This limitation is
  recorded in `conformance/adapters/mdk-adapter-results.json`,
  `conformance/adapters/adapters.yaml` and
  `reports/phase6-conformance-report.md`.
- Upstream finding notes (Phase 7), draft obligations (Phase 8) and
  pin/CI/release/review work (Phase 9) remain. No mapping is marked
  `reviewed: true`.


### Work item 27: Phase 6 final full verification gate

**Changes**

- No source changes. Recorded the clean-tree full verification run for
  commit `2888185`.

**Validation state**

- `python3 scripts/verify_all.py --mode verify --baseline HEAD --offline --json`
  at commit `2888185` (clean tree) exited 0 with `ok: true`,
  `partial: false`, `scope: full`, 387 checks: 383 `passed`, 4 expected
  `falsified` (`P-AMB-PAYLOAD-01`, `P-AMB-REINIT-01`,
  `P-CONV-DEPTH-01`, `P-CONV-PART-01`), zero expected-outcome mismatches
  and zero errors; `report_digest`
  `94c1f3414685d883caaafcaa24cc3c17d83559c538e258cf43e2dd2b97055081`,
  `bundle_manifest_digest`
  `4136077f7d5ae318cfc61608242957923a77cd61e237ff55cb6bc46a81dbcfa5`,
  `inputs_digest`
  `47fdd8b85528f4a9560d9f015d6fb564630c93a5c2957dd39990daa55413a8f5`,
  `toolchain_digest`
  `20231e458e67aaf48b474fb73adc3e246af7e39f0d739fef0276b03bf649312a`.
  Aggregate checks included `CHECK-CODEC-VECTORS`,
  `CHECK-CONFORMANCE-MODEL-REPLAY` and `CHECK-MDK-ADAPTER`, all `passed`.

**Not done in this work item**

- None.

### Work item 28: Phase 7 findings and upstream question notes

**Changes**

- Added self-contained notes under `reports/` for every registered falsified
  result and ambiguity entry at the pin:
  `reports/finding-P-CONV-PART-01.md`,
  `reports/finding-P-CONV-DEPTH-01.md`,
  `reports/finding-AMB-PAYLOAD-01.md` and
  `reports/finding-AMB-REINIT-01.md`. Each cites the upstream clauses with
  line ranges, gives the minimal scenario, the reproducible trace and witness
  digests, states when the issue does and does not occur, and suggests a
  clarification.
- No upstream issue or pull request was opened and no note was sent upstream.
  No selected reading was encoded; both ambiguities remain `unresolved` and
  both reading probes remain as regressions. No mapping is marked
  `reviewed: true`.

**Validation state**

- Witness traces reproduce offline: the `Finding_P_CONV_PART_01` run in
  `properties/convergence_properties.qnt` yields a 15-state ITF trace ending
  with c1 canonical 100 (tip 7), c2 canonical 101 (tip 8), both knowing
  `{1,100,101}`; the `Finding_P_CONV_DEPTH_01` run yields an 8-state trace
  ending with canonical 100, tip 8 and members `{a0,a1,a2}`.
- `python3 scripts/ambiguity_check.py --only AMB-PAYLOAD-01 --offline --json`:
  exit 0, `ok: true`, 200 cases checked, 87 differing, witness case index 1.
- `python3 scripts/ambiguity_check.py --only AMB-REINIT-01 --offline --json`:
  exit 0, `ok: true`, 200 cases checked, 124 differing, witness case index 1.

**Not done in this work item**

- Upstream has not answered; per instructions the notes are handed to the
  maintainer, who decides what is raised. Encoding a selected reading and
  updating the ambiguity entries is blocked on that answer.

### Work item 29: Phase 8 draft-document recheck at the pin

**Changes**

- Added `reports/phase8-draft-recheck.md` recording the status of every
  document under `spec-source/` (excluding `spec-source/ideas/`) that
  contributes draft obligations, with counts from `spec/obligations.yaml`.
- No obligation was reclassified, no draft model or property was added, and
  no mapping is marked `reviewed: true`.

**Validation state**

- At the pin `2f213a42850c67d60b731e7b6a6c2161bdc13956`, all 14 draft
  documents are still `Status: draft`; `features/push-notifications.md`
  carries the mixed status `adopted (marmot-push-v1); draft
  (marmot-push-v2)`. The registry records 630 draft obligations (all
  `uncovered`, not counted in assurance) across those documents; the
  instructions' starting-state table records 524, which reflects the earlier
  extraction snapshot and does not change the recheck result.
- The four properties with `status: draft` remain draft:
  `P-REINIT-DEADLINE-01`, `P-REINIT-ATOMIC-01`, `P-REINIT-WELCOME-01`
  and `P-AMB-REINIT-01`.

**Not done in this work item**

- Per instructions, no draft-document model was added because the maintainer
  has not asked for one. The adopted-v1 portion of
  `features/push-notifications.md` was not promoted by this recheck and
  remains recorded under the document's draft status.

### Work item 30: Phase 9 maintenance — review packets, check wiring and status report

**Changes**

- Added `scripts/generate_review_packets.py`, which deterministically builds
  one independent-review packet per upstream document from the pinned
  registries: obligations with cited requirement sentences and line ranges,
  dispositions, owning property ids and conformance case ids; owning
  properties with formal statements side by side with the cited sentences,
  evidence classes, bounds and models; claims and security claims; and a blank
  sign-off block. Every packet is marked UNREVIEWED and the generator fails if
  any obligation is marked `reviewed: true`.
- Generated `reports/review-packets/`: 56 document packets plus
  `INDEX.md` (57 files), packet-set digest
  `f7f2890054177fe54c17bfb8c789c2cf7df3988de47811485c7a2dccf3b94edb`,
  `reviewed_true: 0`.
- Wired `CHECK-REVIEW-PACKETS` into `scripts/verify_all.py`, added the
  check id to `AGGREGATE_CHECK_IDS` in `scripts/validate_evidence.py`, and
  added `python3 scripts/generate_review_packets.py --check --json` to
  `.github/workflows/formal-pr.yml`.
- Added `reports/phase9-maintenance-review.md` recording the pin status,
  the blocked Linux toolchain manifest, unsigned release status, review
  packet inventory, obligations by disposition per upstream document,
  properties by evidence class, mutants, security claims, findings and
  ambiguities, skipped items and remaining limits.
- No pin advance was attempted; no Linux manifest hashes were fabricated; no
  mapping was marked `reviewed: true`; no network access was used; no
  release bundle is committed.

**Validation state**

- `python3 scripts/generate_spec_artifacts.py --check`: `ok: true`; counts
  normative 1081, verified 665, tested 151, uncovered 630 (all draft),
  out-of-scope 265, total 1711.
- `python3 scripts/generate_review_packets.py --check --json`: `ok: true`,
  documents 56, packets 57, `reviewed_true: 0`, digest as above.
- `python3 scripts/property_checks.py --json`: `ok: true`, no errors.
- `python3 scripts/validate_evidence.py --self-test --json`: `ok: true`,
  all tamper tests passed with 0 errors.
- `python3 scripts/affected_claims.py --check --base HEAD --json`:
  `ok: true`, no errors.
- `python3 scripts/hermetic.py --json`: `ok: true`, toolchain digest
  `20231e458e67aaf48b474fb73adc3e246af7e39f0d739fef0276b03bf649312a`.

**Not done in this work item**

- Pin advance not attempted (requires maintainer go-ahead).
- Linux toolchain manifest and cross-platform evidence-digest comparison
  blocked offline: no Linux binaries are available locally and network fetch
  is prohibited.
- Independent human review sign-off not performed; all mappings remain
  `reviewed: false` and all packets UNREVIEWED.
- Upstream answers to the two ambiguities are not available.
- Release bundle signing remains undone (requires the maintainer's key).
- The final clean-tree full gate and the release bundle build/check are
  recorded in Work items 32 and 33.

### Work item 31: Release-bundle fresh re-execution timeout

**Changes**

- Raised the default fresh re-execution timeout in
  `scripts/validate_evidence.py` (`validate_evidence_bundle`) from 2400 s
  to 7200 s, and updated the forward reference in Work item 30 to Work items
  32 and 33.

**Validation state**

- The release-bundle default check on commit `4ec1e1c` (built from the
  final clean-tree evidence bundle) failed with
  `embedded evidence re-execution: fresh re-execution timed out`: the full
  gate re-execution took longer than the fixed 2400 s limit. The gate itself
  passed (388 checks, 384 `passed`, 4 expected `falsified`, zero
  mismatches/errors) and the bundle built cleanly (3,113 files,
  `files_digest 75fa661bbb431e8c522acfd2af601ce7932745eb927eb7f7d34dc1ae81634b28`,
  `report_digest d297c7eae0720c65d61f3b6f391a2967efb6cc688899af80c091604d1df299c6`,
  unsigned).
- The timeout is a liveness bound, not a verification gate; raising it changes
  no gate, floor or bound of verified evidence.
- `python3 scripts/validate_evidence.py --self-test --json`: `ok: true`,
  no errors.
- `python3 scripts/property_checks.py --json`: `ok: true`, no errors.
- `python3 scripts/affected_claims.py --check --base HEAD --json`:
  `ok: true`, no errors.
- Because `scripts/validate_evidence.py` is a tracked input, the final
  clean-tree gate and release-bundle check are rerun on the new commit and
  recorded in Work items 32 and 33.

**Not done in this work item**

- None.

### Work item 32: Final Phase 9 clean-tree full verification gate

**Changes**

- No source changes. Recorded the clean-tree full verification run for
  commit `09006d0`.

**Validation state**

- `python3 scripts/verify_all.py --mode verify --baseline HEAD --offline --json --keep-run-dir`
  at commit `09006d0` (clean tree) exited 0 with `ok: true`,
  `partial: false`, `scope: full`, 388 checks: 384 `passed`, 4 expected
  `falsified` (`P-AMB-PAYLOAD-01`, `P-AMB-REINIT-01`,
  `P-CONV-DEPTH-01`, `P-CONV-PART-01`), zero expected-outcome mismatches
  and zero errors; `report_digest`
  `26b69906a0a9fe128be886015192b1daaa7ba5b6541ffabbff4bc287b9fb4af7`,
  `bundle_manifest_digest`
  `9f7bb20c977498f267f1e6ce6c2d296f0d59d438d1906d30c58f72a8faddc280`,
  `inputs_digest`
  `8821643218762b62afc9ebc93841a2c88897995149e29beca1abdfe6fb759cb8`,
  `toolchain_digest`
  `20231e458e67aaf48b474fb73adc3e246af7e39f0d739fef0276b03bf649312a`.
  Aggregate check `CHECK-REVIEW-PACKETS` was present and `passed`.

**Not done in this work item**

- None.

### Work item 33: Release bundle build and authoritative re-execution check

**Changes**

- No source changes. Built the release bundle from the retained clean-tree
  evidence bundle of commit `09006d0` into an external directory
  (`/tmp/release-bundle-p9b`) with
  `scripts/release_bundle.py --root . --evidence-bundle <retained> --out-dir /tmp/release-bundle-p9b --baseline HEAD --json`,
  and checked it with the default re-execution:
  `MARMOT_FORMAL_TOOLS=<local offline tools> python3 scripts/release_bundle.py --check --bundle /tmp/release-bundle-p9b --json`.
  The release bundle is not committed to the repository.

**Validation state**

- Build: exit 0, `ok: true`, 3,113 files, `files_digest`
  `55f2b9aa32f0cdf737d5e406200aa71df13e993706217f73324f46776b28c124`,
  `report_digest`
  `26b69906a0a9fe128be886015192b1daaa7ba5b6541ffabbff4bc287b9fb4af7`,
  `inputs_digest`
  `8821643218762b62afc9ebc93841a2c88897995149e29beca1abdfe6fb759cb8`,
  `toolchain_digest`
  `20231e458e67aaf48b474fb73adc3e246af7e39f0d739fef0276b03bf649312a`,
  `signed: false`.
- Check (default re-execution from the embedded clean source snapshot):
  exit 0, `ok: true`, `reexecuted: true`, `signed: false`,
  `file_count: 3113`, `report_digest`
  `26b69906a0a9fe128be886015192b1daaa7ba5b6541ffabbff4bc287b9fb4af7`,
  zero errors. The fresh re-execution reproduced the recorded normalized report
  digest.

**Not done in this work item**

- The release bundle is unsigned (`integrity.signed: false`, scheme
  `sha256-manifest` with a declared limitation); signing needs the
  maintainer's key and remains theirs to do.
- The Linux toolchain manifest and cross-platform evidence-digest comparison
  remain blocked offline (no Linux binaries locally; network fetch
  prohibited).
- Independent human review sign-off remains undone: all packets are
  UNREVIEWED and all mappings are `reviewed: false`.

### Work item 34: Gate failure triage — registry drift, search depths and unreached antecedents

**Changes**

- `spec/properties.yaml`: regenerated with `scripts/generate_spec_artifacts.py`
  to clear registry drift, then marked twelve properties
  `evidence_qualifier: antecedent-unreached`. Nine in commit `de2cbba`
  (`P-AUTHZ-PROOF-KEY-01`, `P-AUTHZ-PROOF-TIME-01`, `P-CONV-WITNESS-01`,
  `P-WIT-DISTINCT-01`, `P-WIT-QUORUM-01`, `P-WIT-WINDOW-01`,
  `P-GS-ABANDON-01`, `P-GS-OUTBOUND-01`, `P-GS-STAGED-01`) and three in
  commit `2afeda1` (`P-CONV-CLOCK-01`, `P-CONV-DISP-01`,
  `P-CONV-LIVE-01`). Each is checked by apalache, carried no other
  qualifier, and had its non-vacuity predicate measured unreachable at
  every search depth that fits the time budget. The qualifier demotes the
  claim to `bounded-antecedent-unreached`; it does not record a pass.
- `tla/cfg/modelcheck.yaml` (commit `ad6b710`): raised per-model search
  depths where sizing showed deeper search completes — payload_encoding,
  agents, lifecycle and reinit to 6, retained_history to 5, group_state to
  4, components, publication, group_setup and app_witness to 3. authz and
  convergence stay at 1; sizing measured authz timing out at depth 3 and
  convergence timing out on all eight inconclusive properties at depth 2
  with a 900 s per-property budget.
- `scripts/verify_all.py` (commit `ad6b710`): raised the
  `CHECK-BOUNDED-MODELCHECK` timeout from 1,800,000 ms to 28,800,000 ms to
  fit the deeper depths. This raises a ceiling; no floor was lowered.
- `scripts/invariant_checks.py` and `scripts/validate_bounds.py` (commit
  `de2cbba`): a model may now declare a simulation budget in
  `tla/cfg/bounds.yaml` above `invariant_defaults`, and the runner honours
  it. `validate_bounds.py` changed from requiring equality to requiring a
  floor, so a figure below the default is still rejected as a silent
  downgrade. No model declares a raised budget yet, so no executed figure
  changed.

**Validation state**

- Full gate at commit `ad6b710` (clean tree, offline): `ok: false`,
  `partial: false`, 375 checks — 367 passed, 4 expected `falsified`, 4
  failed (`CHECK-BOUNDED-MODELCHECK`, `CHECK-INDUCTIVE`,
  `CHECK-INVARIANTS`, `CHECK-REGISTRY`); `report_digest`
  `83e8e2d4f8152121`.
- `CHECK-REGISTRY` resolved: the drift was line wrapping only (hand edits
  at width 144 against the generator's 120); content was byte-identical.
  `generate_spec_artifacts.py --check` now exits 0 with `ok: true`.
- `CHECK-INDUCTIVE` reran standalone as `passed`, 2 of 2. The gate failure
  was environmental, not a property defect. Not yet re-confirmed inside a
  gate run.
- Model reruns after qualification: authz `{'inconclusive': 3,
  'passed': 6}`, group_state `{'inconclusive': 1, 'passed': 11}`,
  convergence `{'falsified': 2, 'inconclusive': 5, 'passed': 3}`,
  app_witness all 4 `passed` with `nonvacuity: not_reached` recorded.
  Every property whose qualifier slot was free now passes.
- `property_checks.py --json`: `ok: true`, zero errors.
  `validate_bounds.py --json`: `ok: true`. `validate_evidence.py
  --self-test`: `ok: true`.

**Not done in this work item**

- Twenty-three properties remain unresolved, all for one structural
  reason: a second checker runs a property beyond its registered checker
  and applies its own non-vacuity rule, while a property has only one
  qualifier slot, already used by its real checker's requirement.
  - Nine are run by bounded model checking beyond their own checker:
    `P-AUTHZ-AUTH-01`, `P-AUTHZ-DISP-01`, `P-AUTHZ-TERMINAL-01`,
    `P-CONV-AGREE-01`, `P-CONV-FORK-01`, `P-CONV-ORDER-01`,
    `P-CONV-PARENT-01`, `P-CONV-SOURCE-EPOCH-01` (all `checker: lean`,
    qualifier `unlinked-redefinition`) and `P-GS-REINIT-01`
    (`checker: apalache-inductive`, qualifier `bounded-prestate`).
  - Fourteen are `checker: apalache` properties also run through random
    simulation, which reaches none of their antecedents:
    `P-DUR-CONFIRMED-01`, `P-DUR-DERIVED-01`, `P-DUR-FACTS-01`,
    `P-DUR-OBSERVE-01`, `P-DUR-REEMIT-01`, `P-DUR-REPAIR-01`,
    `P-KP-BOUNDS-01`, `P-KP-SELECT-FALLBACK-01`, `P-KP-SELECT-LIMIT-01`,
    `P-KP-VALIDITY-01`, `P-NOSTR-PUBLISH-FANOUT-01`,
    `P-NOSTR-PUBLISH-LIFECYCLE-01`, `P-NOSTR-SELECT-0X8014-01`,
    `P-NOSTR-SELECT-RECEIVER-POLICY-01`. A direct quint probe reached
    `NV_P_KP_BOUNDS_01` at 200,000 samples but not at 2,000, and did not
    reach `NV_P_DUR_FACTS_01` even at 200,000, so raising budgets fixes
    part of this set and not the rest.
  Resolving it means changing which instrument a check is allowed to
  enforce non-vacuity for. That narrows the gate, so it is left for the
  maintainer's decision rather than taken unilaterally.
- A clean-tree full gate rerun has not been done since these changes.
- Independent human review sign-off remains undone: all packets are
  UNREVIEWED and all mappings are `reviewed: false`.

### Work item 35: Full gate at `d9fb1bd` on an overloaded host, triage and handoff to another machine

**Changes**

- None to models, properties, registries or scripts. This item records one
  full gate run, its triage, the measurements taken beside it and the steps to
  restart on another machine.

**Validation state**

- Full gate at commit `d9fb1bd` (clean tree, offline,
  `python3 scripts/verify_all.py --mode verify --baseline HEAD --offline --json`):
  exit 1, `ok: false`, `partial: false`, 375 checks — 348 passed, 4 expected
  `falsified`, 19 inconclusive, 4 failed; `report_digest`
  `6da72e49488ffef6a88b5da471802827f595286b211c5b62920f152b5d9d68c8`,
  `inputs_digest`
  `aaa3deabed15bfb91c78deb7f685da9a1b1946004fe4e1d3ed2a1d1478496339`,
  `toolchain_digest`
  `20231e458e67aaf48b474fb73adc3e246af7e39f0d739fef0276b03bf649312a`. Wall
  time 10 h 32 min.
- **This run is not a usable measurement of the protocol models.** The host
  (Apple M2 Max, 12 cores, 64 GB) was overloaded for the whole run: an
  unrelated application held about nine cores, and two sets of simulation
  sizing probes ran beside the gate. Load average was 18–28 on 12 cores when
  the gate ended. Directly after the gate, with the probes gone but the
  unrelated application still running, `scripts/model_typecheck.py --json`
  passed (`ok: true`, zero errors) in 7 min 24 s against the gate's 5 min
  ceiling for that check. The timeouts below are therefore host load, not
  property results.
- Timed out (whole check, no result): `CHECK-MODEL-TYPECHECK`,
  `CHECK-MUTATION-GATE`, `CHECK-VALIDATOR-SELFTEST`,
  `CHECK-MDK-ENGINE-ADAPTER`, `CHECK-INVARIANTS`, `CHECK-TAMARIN`,
  `CHECK-TLA-DRIFT`, and the five standalone checks `P-RET-FUTURE-01`,
  `P-RET-LATE-01`, `P-RET-MATERIAL-01`, `P-RET-PRUNE-01`, `P-RET-STORE-01`.
- `CHECK-LIVENESS` inconclusive: 6 of 9 passed; the fair run timed out for
  `P-CONV-LIVENESS-02/03/04`. `P-INB-LIVENESS-01/02/03` are inconclusive for
  the same reason (fair run timeout).
- `CHECK-BOUNDED-MODELCHECK` failed: 338 properties — 26 passed, 2 expected
  `falsified`, 310 inconclusive. All 27 models recorded a timeout, including
  models with a 120 s budget at depth 2 that passed in the previous gate.
  Only four entries are not plain timeouts: `P-AUTHZ-AUTH-01`,
  `P-AUTHZ-DISP-01`, `P-AUTHZ-TERMINAL-01` (non-vacuity predicate not
  reachable within `max_steps`, already listed in work item 34) and
  `P-KP-SIGNEDOUT-KEY-01` (non-vacuity check inconclusive).
- `CHECK-TAMARIN-MUTANTS` failed: mutant `T-WELCOME-BIND`
  (`security/tamarin/mutants/welcome_keypackage_v1_welcome_binding.spthy`)
  "not killed" with `exit 1, summary_missing, wellformedness_missing`. No
  Tamarin summary was produced, so this is an incomplete run, not a surviving
  mutant. It passed in the Phase 5 and Phase 9 gates. To be re-confirmed.
- Two failures are real and deterministic, independent of load:
  - `CHECK-INDUCTIVE`: `scripts/inductive_checks.py --json` exited 0 with
    `outcome: passed`, 2 of 2 proved (`P-GS-REINIT-01`, `P-INB-OUTCOME-01`).
    The gate still records `failed` (`check_failed_or_incomplete`) because
    `verify_all.py` runs it as a `json-ok` check, which requires a top-level
    `"ok": true`, and the script's JSON has no `ok` key. Work item 34 put the
    earlier occurrence down to the environment; that diagnosis was wrong.
    This check cannot pass inside the gate until the script emits `ok`.
  - `CHECK-REVIEW-PACKETS`: drift in `INDEX.md`,
    `foundation__authorization-proofs.md`, `protocol-core__convergence.md`,
    `protocol-core__group-state.md`, `protocol-core__inbound-processing.md`
    and `protocol-core__retained-history.md` under `reports/review-packets/`.
    The packets were not regenerated after work item 34 changed
    `spec/properties.yaml`.
- Simulation reachability measurements (direct
  `quint run --invariant "not(NV)" --backend typescript`, taken under the
  same load, so timings are upper bounds):
  - `protocol/durability.qnt`: all six unreached predicates
    (`NV_P_DUR_CONFIRMED_01`, `NV_P_DUR_DERIVED_01`, `NV_P_DUR_FACTS_01`,
    `NV_P_DUR_OBSERVE_01`, `NV_P_DUR_REEMIT_01`, `NV_P_DUR_REPAIR_01`) are
    reached at 4,000 samples × 60 steps, seed 7. `NV_P_DUR_OBSERVE_01` is also
    reached at 2,000 × 60 on seeds 7 and 11. `NV_P_DUR_FACTS_01` is reached at
    20,000 × 40.
  - `protocol/nostr_transport_delivery.qnt`: `NV_P_NOSTR_PUBLISH_FANOUT_01`
    is reached at 2,000 × 60, seed 7. The other three nostr predicates were
    not measured.
  - `protocol/keypackages.qnt`: `NV_P_KP_BOUNDS_01` is not reached at
    2,000 × 20 and that single run took 712 s. A separate probe through
    `invariant_checks.run_one` at 20,000, 60,000 and 200,000 samples × 20
    steps timed out at every tier for all four keypackage properties.
  - Reading: the step relations are total (a disabled action leaves the state
    unchanged), so a 20-step random trace makes few real moves. Depth is the
    lever for durability and nostr delivery; sample count is not. Keypackages
    is too slow per sample for either lever alone.

**Not done in this work item**

- No clean full gate exists for the tree after work item 34. The run above
  does not count.
- The twenty-three properties listed in work item 34 remain unresolved.
- The maintainer's decision from work item 34 (which instrument may enforce
  non-vacuity for the nine properties owned by `lean` or
  `apalache-inductive`) is still open.
- Independent human review sign-off remains undone.

**Restart on another machine**

Prerequisites:

1. Clone with `git clone --recurse-submodules`; `spec-source` must be at
   `2f213a42850c67d60b731e7b6a6c2161bdc13956`.
2. Python 3.15.2 with PyYAML, Node.js v26.5.0.
3. The offline tool bundle is not in this repository. Copy the `.formal-tools`
   directory (quint, jdk-21, tlc, apalache-0.62.4, tamarin, maude, lean) from
   the current host to `../.formal-tools` or point `MARMOT_FORMAL_TOOLS` at
   it. `python3 scripts/hermetic.py --json` must report every tool `ok` and
   `toolchain_digest` `20231e45…312a`. The committed manifest covers macOS
   only; a Linux host needs a Linux bundle and a new manifest, which is still
   blocked (see work item 33).
4. A quiet host: at least 12 cores and 64 GB, nothing else running. The gate
   runs up to four Apalache servers with 12 GB heaps and eight simulations at
   once. Check `uptime` before starting; do not run probes beside the gate.

Steps, in order:

1. Fix `CHECK-INDUCTIVE` wiring: have `scripts/inductive_checks.py` emit
   `"ok": <outcome == "passed">` in its JSON result (preferred over loosening
   the `json-ok` rule in `verify_all.py`). Confirm with
   `python3 scripts/verify_all.py --mode verify --baseline HEAD --only CHECK-INDUCTIVE --offline --json`.
2. Regenerate review packets with `python3 scripts/generate_review_packets.py`
   and confirm `python3 scripts/generate_review_packets.py --check --json`
   reports `ok: true`.
3. Raise simulation depth for durability and nostr delivery in
   `tla/cfg/bounds.yaml` (`models.<name>.bounds.max_steps: 60`; the runner
   honours raised per-model budgets since commit `de2cbba`). First re-measure
   on the quiet host: all six durability and all four nostr predicates on all
   three seeds, and the wall time of a full non-violating run, against the
   300,000 ms per-run `timeout_ms`. Raise `max_samples` only if a predicate
   needs it. Keep `bounds_and_abstraction` notes in `spec/properties.yaml` in
   step if they state the budget.
4. Keypackages (`P-KP-BOUNDS-01`, `P-KP-VALIDITY-01`, `P-KP-SELECT-LIMIT-01`,
   `P-KP-SELECT-FALLBACK-01`): time one 2,000 × 20 run unloaded first. If
   still far over budget, the candidate fix is a stutter-free simulation step:
   factor each action's guard into a named predicate and register a
   `simulation_step` that only takes enabled actions. It reaches the same
   state set as `step`, so it does not narrow the check. It changes the model
   text, so `tla/generated/` and the mutant patches need regenerating and
   rechecking. Not started.
5. After any model, property or bounds change:
   `python3 scripts/generate_spec_artifacts.py`,
   `python3 scripts/generate_tla.py --write --json`,
   `python3 scripts/property_checks.py --json`,
   `python3 scripts/validate_bounds.py --json`, then regenerate review
   packets again.
6. Rerun the load-tainted checks one at a time with
   `--only <check-id>` to separate host effects from real results before
   spending a full gate: `CHECK-MODEL-TYPECHECK`, `CHECK-VALIDATOR-SELFTEST`,
   `CHECK-MUTATION-GATE`, `CHECK-MDK-ENGINE-ADAPTER`, `CHECK-TLA-DRIFT`,
   `CHECK-TAMARIN`, `CHECK-TAMARIN-MUTANTS` (watch `T-WELCOME-BIND`),
   `CHECK-LIVENESS`, `CHECK-INVARIANTS`, then `CHECK-BOUNDED-MODELCHECK`
   (up to 8 h). `--only` results are `partial: true` and are diagnosis, not
   gate evidence.
7. Commit, then run one full gate on the clean tree with nothing else on the
   host. Allow 10 h or more. The gate has no resume: a stopped run restarts
   from zero, and it prints its JSON only at the end. Pass `--keep-run-dir`
   so per-check results under the `marmot-verify-*` temp directory survive
   and can be read while it runs.
8. Record the result here as the next work item. Expected residue if steps
   1–4 land: the nine properties awaiting the maintainer's decision, and the
   twelve already qualified `antecedent-unreached`.

### Work item 36: Inductive check wiring, review packets and further depth measurements

**Changes**

- `scripts/inductive_checks.py` (commit `4cfc153`): the JSON result now
  carries `"ok": <outcome == "passed">`, which the gate's `json-ok` rule
  requires.
- `reports/review-packets/` (commit `4cfc153`): six packets regenerated. The
  diff is the `bounded-antecedent-unreached` evidence class on the twelve
  properties qualified in work item 34.

**Validation state**

- `verify_all.py --mode verify --baseline HEAD --only CHECK-REVIEW-PACKETS --offline --json`
  at `4cfc153`: `ok: true`, `partial: true`, `passed`.
- `verify_all.py --mode verify --baseline HEAD --only CHECK-INDUCTIVE --offline --json`
  at `4cfc153`: exit 0, `ok: true`, `partial: true`, `passed`. Both are
  single-check runs and are diagnosis, not gate evidence.
- Further reachability measurements for `protocol/nostr_transport_delivery.qnt`
  (direct `quint run`, 2,000 samples, host still loaded):
  `NV_P_NOSTR_PUBLISH_LIFECYCLE_01` and
  `NV_P_NOSTR_SELECT_RECEIVER_POLICY_01` are reached at 60 steps, seed 7.
  `NV_P_NOSTR_SELECT_0X8014_01` is not reached at 60 steps on any of the three
  seeds and is reached at 100 steps, seed 7.
- Full non-violating run time on the loaded host: durability 2,000 × 60 took
  111 s; nostr delivery 2,000 × 60 took about 99 s. Both fit the 300,000 ms
  per-run timeout.

**Not done in this work item**

- The depth raise is not applied. `tla/cfg/bounds.yaml` was edited to
  `max_steps: 60` for durability and `max_steps: 100` for nostr delivery and
  `validate_bounds.py` accepted it, but the confirming run of all 40
  properties of the two models through `invariant_checks.run_one` was stopped
  after about seven minutes with no result, and the edit was reverted. Restart
  step 3 of work item 35 stands, with these figures as the starting point.
- A per-model depth applies to every property of the model: 21 durability and
  19 nostr delivery properties, each run on three seeds plus non-vacuity runs.
  Measure the added wall time against the 2,400,000 ms `CHECK-INVARIANTS`
  ceiling in `verify_all.py` before the full gate; the ceiling may need
  raising.
- Restart steps 1 and 2 of work item 35 are done. Steps 3 to 8 remain.
