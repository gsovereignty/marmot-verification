# Existing-evidence import matrix

Version: 1.0 (M0 v0 -> M2 v1; local execution, 2026-12-30 UTC). This matrix inventories every pre-existing verification asset in the sibling repositories at the baseline commits below. Existing models and CI remain unchanged and authoritative for their own stated scope until a reviewed replacement supplies equivalent or stronger evidence (D6/D10/P2.1). No baseline asset was retired, deleted or edited by this program.

| Repository | Baseline commit |
| --- | --- |
| `mdk` | `a6431708cad39ba098db32811d8bea8b8b235eeb` |
| `whitenoise-android` | `3aec51d5395a97686a73c33c3de6f5f28cac64b7` |
| `marmot-agents` | `9db43ad5c11ac2e92f1f4c84b20dd9286d7d199f` |

Disposition values: `mapped` (linked to a spec claim/evidence item), `retained-implementation-scope` (kept and authoritative for its implementation-side scope, inventoried here, not promoted to a spec claim), `replaced`, `retired`. No row uses `replaced` or `retired`. Verification is local execution by `formal-lead` / `claims-editor` / `independent-reviewer`; external maintainer sign-off remains an administrative action.

## MDK (`mdk`)

### MDK TLA+ liveness models (8 models, 17 configs, 1 counterexample)

Every model is retained unchanged as implementation-side liveness evidence for MDK and remains the MDK owner's authoritative model for that scope. None is imported as a spec-level claim; the S1-S4 Quint models are the spec-owned executable models.

| Asset | Configs / counterexample | Provisional disposition | Owner / reviewer | Rationale / gap |
| --- | --- | --- | --- | --- |
| `mdk/formal/liveness/BackupCondemnation.tla` | `BackupCondemnation.fair.cfg`, `BackupCondemnation.unfair.cfg` | retained-implementation-scope | `mdk-formal-owner` / `independent-reviewer` | Existing MDK liveness evidence; `#3810` follow-up on declined-deletion distinction tracked in M0-followups; not re-run in this local window. |
| `mdk/formal/liveness/ConvergenceLifecycle.tla` | `ConvergenceLifecycle.fair.cfg`, `ConvergenceLifecycle.unfair.cfg`, `ConvergenceLifecycle.reinit-losing.cfg` | retained-implementation-scope | `mdk-formal-owner` / `independent-reviewer` | Existing MDK convergence-liveness evidence; ReInit-losing config remains draft/implementation boundary; spec convergence is C-CONV-01..04/C-SEC-02. |
| `mdk/formal/liveness/DeviceLinking.tla` | `DeviceLinking.fair.cfg`, `DeviceLinking.unfair.cfg` | retained-implementation-scope | `mdk-formal-owner` / `independent-reviewer` | Existing MDK device-linking liveness evidence; symbolic pairing is C-SEC-01. |
| `mdk/formal/liveness/InboundRecovery.tla` | `InboundRecovery.fair.cfg`, `InboundRecovery.unfair.cfg` | retained-implementation-scope | `mdk-formal-owner` / `independent-reviewer` | Existing MDK inbound-recovery evidence; spec inbound model is C-INB-01. |
| `mdk/formal/liveness/OutboundFanout.tla` | `OutboundFanout.fair.cfg`, `OutboundFanout.unfair.cfg` | retained-implementation-scope | `mdk-formal-owner` / `independent-reviewer` | Existing MDK outbound fanout evidence; spec publication is C-PUB-01..04. |
| `mdk/formal/liveness/RecoveryLaneScheduling.tla` | `RecoveryLaneScheduling.fair.cfg`, `RecoveryLaneScheduling.unfair.cfg` | retained-implementation-scope | `mdk-formal-owner` / `independent-reviewer` | Existing MDK recovery-lane evidence; no spec claim. |
| `mdk/formal/liveness/RosterKeyBinding.tla` | `RosterKeyBinding.fair.cfg`, `RosterKeyBinding.unfair.cfg` | retained-implementation-scope | `mdk-formal-owner` / `independent-reviewer` | Existing MDK roster binding evidence; `#3810` timeout/cleanup-scope follow-up tracked in M0-followups; not re-run locally. |
| `mdk/formal/liveness/SiblingRecovery.tla` | `SiblingRecovery.fair.cfg`, `SiblingRecovery.unfair.cfg` | retained-implementation-scope | `mdk-formal-owner` / `independent-reviewer` | Existing MDK sibling-recovery evidence tied to draft `#571`/`#572`; no active spec claim until merge and re-verification; 45-case verifier remains implementation-side. |

Counterexample: `mdk/formal/liveness/counterexamples/admin-starvation.scenario.json` is retained as an MDK implementation-side trace/counterexample asset for `ConvergenceLifecycle`/admin-liveness; it is not a spec claim witness and was not replayed in this run. The 239-case MDK liveness campaign referenced by the plan was not re-executed in this local execution window; existing assets remain unchanged.

### MDK Tamarin theories

| Asset | Spec copy / claim | Evidence result | Disposition | Owner / reviewer |
| --- | --- | --- | --- | --- |
| `mdk/formal/pairing/device_pairing_v1.spthy` (21 lemmas) | `security/pairing/device_pairing_v1.spthy`; `C-SEC-01` (`proved-under-assumptions`) | 1 Tamarin task, 21/21 lemmas verified (193.5s); local mutation harness 13/13 killed (`evidence/C-SEC-01/mutants/`); evidence `evidence/C-SEC-01/run-2026-12-30/` | mapped | `security-model-engineer` / `independent-reviewer` |
| `mdk/formal/tamarin/distributed_convergence_v0.spthy` (74 lemmas) | `security/tamarin/distributed_convergence_v0.spthy`; `C-SEC-02` (`proved-under-assumptions`) | 10 Tamarin tasks, 74/74 lemmas verified (156.8s); evidence `evidence/C-SEC-02/run-2026-12-30/` | mapped | `security-model-engineer` / `independent-reviewer` |
| Expanded ReInit/KeyPackage draft theory | `security/tamarin/reinit_keypackage_auth_v1.spthy`; `C-SEC-03` (proposed/draft, `proved-under-assumptions`) | 1 task, 8/8 lemmas verified (4.0s); evidence `evidence/C-SEC-03/run-2026-12-30/` | mapped (draft boundary) | `security-model-engineer` / `independent-reviewer` |

Both existing theories were copied verbatim from MDK and retained without semantic change. The pairing theory's retained MDK mutation/sensitivity harness was re-run locally on the same theory hash: baseline 21/21 lemmas verified and 13/13 controls (12 unique mutations) falsified their targeted lemmas with no timeouts, archived under `evidence/C-SEC-01/mutants/`. The convergence theory gained 1 local mutation control (`MUT-TAMARIN-CONV-SPOOF-OUTPUT`, killed) and the ReInit/KeyPackage theory has 5 local mutation controls (all killed), under `evidence/C-SEC-02/mutants/` and `evidence/C-SEC-03/mutants/`.

### MDK Lean oracle, simulator and adapter

| Asset | Path | Disposition | Owner / reviewer | Rationale / gap |
| --- | --- | --- | --- | --- |
| Lean selector oracle (`leanprover/lean4:v4.33.1`, `ci/lean-marmot`) | `mdk/ci/lean-marmot/`, `.github/workflows/convergence-oracle.yml` | mapped as `implementation-tested` / oracle-differential registration (`evidence/oracle-registration.json`) | `mdk-formal-owner` / `independent-reviewer` | Registered without class upgrade; C-LEAN-01 machine-checked Lean proof is separate and not derived from the oracle differential. MDK CI workflow remains active upstream; not invoked locally. |
| Conformance simulator / Scenario IR | `mdk/crates/cgka-conformance-simulator/` (Scenario IR docs, mutation matrix, scenario/vector assets) | retained-implementation-scope; mapping layer referenced by `conformance/scenario-ir-mapping.md` | `mdk-formal-owner` / `independent-reviewer` | MDK-owned Scenario IR stays MDK-owned; neutral trace schema has a documented conversion mapping and no MDK type dependency. Simulator campaigns were not re-run locally. |
| Rust conformance adapter | `mdk/formal/adapter/` | mapped to `C-CONF-02` (`implementation-tested`) | `mdk-adapter-owner` / `independent-reviewer` | Standalone no-dependency Rust implementation of neutral contract v1 over five synthetic scenarios; passes all positive scenarios and fails 9 deliberate negative controls; evidence `evidence/C-CONF-02/run-2026-12-30/`. |

## Android / second adapter (`whitenoise-android`)

| Asset | Path | Disposition | Owner / reviewer | Rationale / gap |
| --- | --- | --- | --- | --- |
| Account-session TLA+ model | `whitenoise-android/formal/account-session/AccountSession.tla`, `.cfg`, `README.md`, `verify_account_session.py` | retained-implementation-scope | `android-owner` / `independent-reviewer` | Existing Android state-graph/replay model; not re-run locally and not promoted to spec claim. |
| Newest-edge window walk TLA+ model | `whitenoise-android/formal/conversation-window/NewestEdgeWalk.tla`, `.cfg`, `README.md`, `verify_newest_edge_walk.py` | retained-implementation-scope | `android-owner` / `independent-reviewer` | Existing Android conversation-window evidence; not re-run locally. |
| Kotlin model graph/replay test | `app/src/test/java/dev/ipf/whitenoise/android/formal/ModelGraph.kt` | retained-implementation-scope | `android-owner` / `independent-reviewer` | Existing replay support; Kotlin conformance adapter was not delivered in this local window (known gap). |
| Testing/replay assets | `app/src/test/...` replay, trace-recording and fuzz-corpus suites (e.g. `RecoveryTraceTest.kt`, `ConversationUiTraceTest.kt`, `FuzzSyntheticCorpusReplay.kt`) | retained-implementation-scope | `android-owner` / `independent-reviewer` | Existing Android implementation-tested replay/trace coverage; not re-run locally. |
| TypeScript fallback conformance adapter | `whitenoise-android/formal/adapter-ts/adapter.ts` | mapped to `C-CONF-02` (`implementation-tested`) via ADR-005 | `ts-adapter-owner` / `independent-reviewer` | Independent no-MDK/no-Quint implementation of neutral contract v1 over the same five synthetic scenarios; passes positives and fails 9 negative controls; separate report `reports/second-adapter-report.md`. |

## `marmot-agents`

All assets are retained unchanged as implementation-side evidence for `marmot-agents`; none is imported into spec protocol claims because the agent harness/lifecycle surfaces are outside the spec protocol-core claim scope.

| Asset | Count / path | Disposition | Owner / reviewer | Rationale / gap |
| --- | --- | --- | --- | --- |
| TLA+ models | 5: `CoreLifecycle`, `ActivityHoldBack`, `DriverTransport`, `InstallUpgrade`, `SocketProtocol` under `marmot-agents/formal/tla/` | retained-implementation-scope | `agents-owner` / `independent-reviewer` | Existing agent lifecycle/transport/install models; not re-run locally. |
| Pinned configs | 28 `.cfg` files under `marmot-agents/formal/tla/` | retained-implementation-scope | `agents-owner` / `independent-reviewer` | Existing bounds/fairness configs; unchanged. |
| Counterexample traces | 26 JSON files under `marmot-agents/formal/tla/counterexamples/` | retained-implementation-scope | `agents-owner` / `independent-reviewer` | Existing counterexample assets; unchanged. |
| Kani proofs | 5 proof harnesses in `proofs` modules (Kani 0.68.0 per `docs/design/verification.md`) across `crates/marmot-agent/src/{carrier,socket,rights,socket/lines}.rs` | retained-implementation-scope | `agents-owner` / `independent-reviewer` | Implementation-side bounded proofs; Kani is recorded in `toolchain.lock` as not installed/invoked from the spec repo; not re-run locally. |
| Daily/nightly simulator & TLC campaigns | `.github/workflows/`, `docs/design/verification.md` | retained-implementation-scope | `agents-owner` / `independent-reviewer` | Existing upstream automation; unchanged and not run here. |

## No-lost-claims sign-off record

| Check | Result |
| --- | --- |
| Every baseline MDK TLA+ model/config/counterexample inventoried | pass (8 models, 17 configs, 1 counterexample) |
| Both MDK Tamarin theories inventoried and retained verbatim | pass (pairing 21 lemmas, convergence 74 lemmas) |
| MDK Lean oracle registered without class upgrade | pass (`evidence/oracle-registration.json`, C-LEAN-01 separate) |
| MDK simulator/Scenario IR inventoried and mapping documented | pass (`conformance/scenario-ir-mapping.md`) |
| Android 2 TLA+ models and replay assets inventoried | pass; Kotlin adapter gap recorded, TypeScript fallback via ADR-005 |
| Agents 5 TLA+ models / 28 configs / 26 counterexamples / 5 Kani proofs inventoried | pass; retained implementation-side only |
| Any retirement or replacement of baseline evidence | none |
| Unchecked/not-rerun baseline assets visible as limitations | pass: recorded in each row and in `assurance-case.md`, `reports/M4-conformance.md`, `reports/M6-completion.md` |

Sign-off (local execution roles, 2026-12-30 UTC): `formal-lead`, `claims-editor`, `mdk-formal-owner`, `android-owner`, `agents-owner`, and `independent-reviewer` (not an author of models/claims). External repo-owner comments/acceptance remain administrative actions and are listed in `reports/M6-completion.md`.