# M2 — Lifecycle, inbound, convergence and retained history (S2) — SUPERSEDED / HISTORICAL RECORD

> **SUPERSEDED / HISTORICAL — NOT CURRENT EVIDENCE.** This is a legacy v1 milestone
> record kept for history only. Evidence classes and statuses printed below
> (`model-checked-bounded`, `proved-under-assumptions`, `implementation-tested`,
> "active", "pass") describe the retired v1 claim register: the legacy claims are
> `status: deprecated` (0 active) in `claims/claims/*.yaml`, the cited `evidence/`
> directory is gitignored and absent from clean checkouts, TLC/Apalache/Lean/Tamarin
> runs are not part of `scripts/verify_all.py`, and no implementation adapter is
> exercised by this repository (the conformance suite is a reference-oracle
> self-test). Nothing in this file is current assurance or implementation
> conformance evidence. Current status: `spec/claims.yaml`,
> `reports/coverage-report.md` and `audit-remediation.md`.

Date: 2026-12-30 (UTC). Evidence class for S2 safety claims: `model-checked-bounded`; convergence liveness is conditional with paired fair/unfair configs. Import matrix v1 is in `import-matrix.md`.

## Models, properties and bounds

| Model | Claims | Config | TLC generated / distinct | Apalache length |
| --- | --- | --- | --- | --- |
| `protocol/lifecycle.qnt` | C-LIFE-01, C-LIFE-02 | `tla/cfg/M2/lifecycle.cfg` | 1,164 / 294 | 10 |
| `protocol/inbound.qnt` | C-INB-01 | `tla/cfg/M2/inbound.cfg` | 19,565 / 2,888 | 10 |
| `protocol/convergence.qnt` | C-CONV-01..04 | `tla/cfg/M2/convergence.cfg` | 173,087 / 61,163 | 3 |
| `protocol/retained_history.qnt` | C-RET-01, C-RET-02 | `tla/cfg/M2/retained_history.cfg` | 1,767 / 289 | 10 |
| `protocol/app_witness.qnt` | C-APP-01 | `tla/cfg/M2/app_witness.cfg` | 6,564 / 2,077 | 10 |

All generated TLA+ is committed under `tla/generated/` and compile reproducibility is checked in each run. Apalache length for convergence is bounded to 3 because lengths 7/10 exceeded the 90s budget; the smaller bound is recorded in `bounds.yaml`/manifests and never treated as a pass for larger bounds. TLC runs with 1 worker and deterministic explicit-state exploration.

## Claims, witnesses and negative controls

| Claim | Short statement | Witnesses | Mutant / result | Manifest |
| --- | --- | --- | --- | --- |
| C-LIFE-01 | Lifecycle states/gates prevent outbound while leaving/disbanding/reinitializing/removed or unsettled | `WitnessPending`, `WitnessMerging`, `WitnessFailPublish`, `WitnessLeaving`, `WitnessDisbanding`, `WitnessReinitializing`, `WitnessRemoved` | MUT-LIFE-01 (`OutboundBlockedByGates`) killed | `evidence/C-LIFE-01/run-2026-12-30/` |
| C-LIFE-02 | Terminal Disbanded/Reinitialized absorbing and settled; Unrecoverable shape and verified repair; removed inactive | `WitnessDisband`, `WitnessReinit`, `WitnessUnrecoverable`, `WitnessRepair`, `WitnessRemoved` | MUT-LIFE-02 (`TerminalAbsorbing`) killed | `evidence/C-LIFE-02/run-2026-12-30/` |
| C-INB-01 | Inbound dedup before apply, fail closed malformed/unknown, defer parentless/transport-deferred, stale without mutation, gates block | `WitnessAcceptOnce`, `WitnessDuplicateNoSecondApply`, `WitnessDeferredThenParent`, `WitnessStaleNoMutation`, `WitnessMalformedRejected`, `WitnessUnknownGroup`, `WitnessTransportDeferredNoDupMarker`, `WitnessResourceRefused`, `WitnessGateBlocksMutation` | MUT-INB-01 (`DedupBeforeApply`) killed | `evidence/C-INB-01/run-2026-12-30/` |
| C-CONV-01 | Total deterministic branch order; incremental winner equals set-level selector; arrival/schedule independence | `WitnessSelectionTieBreak`, `WitnessQuorumBeatsPrivileged`, `WitnessPriorityTieBreak`, `WitnessHorizonExcludes` | MUT-CONV-01 (`WinnerMatchesSetA`) killed | `evidence/C-CONV-01/run-2026-12-30/` |
| C-CONV-02 | Selected branches eligible in rollback horizon/retained anchor; witness boost bounded; no losing branch or pre-cutoff linear edge delivered as settled | `WitnessHorizonExcludes`, `WitnessQuorumBeatsPrivileged`, `WitnessPriorityTieBreak` | MUT-CONV-02 (`HorizonSafety`) killed | `evidence/C-CONV-02/run-2026-12-30/` |
| C-CONV-03 | Single non-restarted collection window with fixed cutoff; exact frozen batch used for resolution | `WitnessFrozenResolution`, `WitnessSelectionTieBreak` | MUT-CONV-03 (`ResolvingUsesFrozen`) killed | `evidence/C-CONV-03/run-2026-12-30/` |
| C-CONV-04 | Applying selected branch updates canonical tip/lifecycle together; terminal selections only reach terminal lifecycle and never apply non-selected effect | `WitnessSelectedApply`, `WitnessDisbandTransition`, `WitnessReinitTransition` | MUT-CONV-04 (`TerminalSelectionApplied`) killed | `evidence/C-CONV-04/run-2026-12-30/` |
| C-CONV-05 | `#5127` disputed fork_epoch scoring/saturation ties under-specified; no normative guarantee | n/a (`uncovered`) | n/a | blocked by `mdk#5127` |
| C-RET-01 | Retained anchor and rollback horizon bound replay; older commits stale BeyondAnchor; missing retained material Unrecoverable; missing parent deferred | `WitnessPruneAnchor`, `WitnessLateCommitStale`, `WitnessMissingMaterialUnrecoverable`, `WitnessMissingParentDeferred`, `WitnessRepairUnrecoverable` | MUT-RET-01 (`MissingIsUnrecoverable`) killed | `evidence/C-RET-01/run-2026-12-30/` |
| C-RET-02 | App-payload outside retained window expires stale; future-epoch may remain deferred; delivery never outside window | `WitnessPayloadInsideWindow`, `WitnessPayloadExpired`, `WitnessFuturePayloadDeferred` | MUT-RET-02 (`PayloadWindowBound`) killed | `evidence/C-RET-02/run-2026-12-30/` |
| C-APP-01 | App-payload witness quorum requires two distinct senders; witness expiry/deferred/selected delivery rules | `WitnessQuorum`, `WitnessOneSenderNotQuorum`, `WitnessSelectedDelivery`, `WitnessExpireWitness`, `WitnessFutureWitnessDeferred` | MUT-APP-01 (`QuorumRequiresTwoDistinctSenders`) killed | `evidence/C-APP-01/run-2026-12-30/` |

## Conditional convergence liveness

- Wrapper `tla/properties/ConvergenceLiveness.tla` extends generated convergence with tuple state view, `Stutter`, `FairSpec` (`WF_vars` on `tick`, `cutoff`, `resolve`, `applySelected`, `settleEmpty`), `UnfairSpec`, `EventuallyCutoff`, and `EventuallyApplied`.
- Configs `tla/cfg/M2/convergence-liveness-fair.cfg` and `convergence-liveness-unfair.cfg`.
- Evidence `evidence/liveness/summary.json`: fair TLC exit 0 (61,163 distinct states on the liveness check, properties satisfied); unfair TLC exit 13 with violated marker/counterexample. Timeout or missing marker never counts as pass.

## Required M2 items

| Item | Result | Evidence / gap |
| --- | --- | --- |
| Import matrix v1 signed off with no lost claims | pass local | `import-matrix.md` (MDK 8 TLA models/17 cfg/1 counterexample, 2 Tamarin theories, Lean oracle, simulator; Android 2 TLA models + replay; agents 5 TLA models/28 cfg/26 counterexamples/5 Kani proofs; none retired) |
| S2 configs/witnesses/mutants/manifests | pass | all 9 model-checked S2 claims active with complete manifests; all S2 mutants killed; liveness negative controls passed |
| `#5127` treatment | pass local (uncovered guarantee) | abstract/nondeterministic treatment in convergence model; C-CONV-05 uncovered blocked by `mdk#5127`; contract negative control `wrong-selector`; spec-decision issue pending external filing |
| `#572` draft boundary and SiblingRecovery inventory | pass | `import-matrix.md`, `claims/draft-features.yaml`; no active claim from unmerged PR |
| Lean oracle registered `implementation-tested` | pass | `evidence/oracle-registration.json`; not upgraded; C-LEAN-01 separate theorem target |
| Coverage report updated and gate review | pass local | `reports/coverage-report.md`; independent reviewer local sign-off, external `#457` comment pending |

## Limitations

Bounded only at declared constants/lengths; convergence symbolic bound 3; no unconditional liveness; atomicity/durability/transport/OpenMLS behavior is per contracts, not proved; `#5127` and draft ReInit/device-group items remain unguaranteed. No SC status upgraded; SC-016 remains Unverified. External `#457` gate comment pending.