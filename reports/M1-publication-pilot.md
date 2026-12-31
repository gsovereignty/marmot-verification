# M1 — Publication and restart pilot (S1) — SUPERSEDED / HISTORICAL RECORD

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

Date: 2026-12-30 (UTC). Evidence class for S1 safety claims: `model-checked-bounded`. Liveness is conditional and paired; no unconditional liveness is claimed.

## Scope

S1 covers preparation, external publication attempt, uncertain and confirmed acknowledgement, canonical apply, effective outputs, interruption/recovery, founding empty obligations and independent Welcome delivery obligations, plus crash/replay at declared durable boundaries. Explicitly out of pilot: convergence/lifecycle/inbound beyond publication, identity/authorization/components, KeyPackage lifecycle, ReInit, Tamarin/crypto proofs, adversarial transport/metadata privacy, SQLite/FFI/OpenMLS implementation correctness, unconditional liveness. This is a reviewed reproducible pilot bundle, not an engine or protocol verification claim.

## Models, properties and bounds

| Model | Properties / witness tests | Config | TLC (generated / distinct) | Apalache length | Evidence |
| --- | --- | --- | --- | --- | --- |
| `protocol/publication.qnt` | safety invariants `PublishBeforeApply`, `NoUnconfirmedCanonical`, `PendingNotCanonical`, `MergeStateShape`, `AttemptedObligationsResolved`, `UncertainObligationPreserved`, `AppliedEffectsAccounted`, `DistinctEffectIdentities`, `ObserverConsistent`, `ExposedOnlyApplied`; witness tests `WitnessPreparedAndConfirmed`, `WitnessApplyOnce`, `WitnessRestartPreservesUncertain` | `tla/cfg/M1/publication.cfg` | 564 / 167 | 10 | C-PUB-01..04 manifests (`evidence/C-PUB-0*/run-2026-12-30/manifest.json`) |
| `protocol/welcome.qnt` | `WelcomeAfterEpoch1`, `WelcomeDistinct`, `WelcomeDeliveriesTracked`; witness tests `WitnessSeparateObligations`, `WitnessFailThenRetry`, `WitnessBothDelivered`, `WitnessRestartPreservesObligation` | `tla/cfg/M1/welcome.cfg` | 150 / 60 | 10 | C-WELCOME-01 manifest |

Generated TLA+ is committed at `tla/generated/{publication,welcome}.tla`; regeneration from Quint source was verified for each claim run (compile reproducibility); generated TLA+ is never hand-edited. Quint witness tests run on the TypeScript backend. All runs passed; timeout/unsupported/inconclusive are treated as failure.

## Claims, witnesses and negative controls

| Claim | Statement (short) | Witnesses | Targeted mutant(s) | Mutant result |
| --- | --- | --- | --- | --- |
| C-PUB-01 | Locally generated change never canonical before confirmed publication | `WitnessPreparedAndConfirmed`, `WitnessApplyOnce` | `MUT-PUB-01` (`NoUnconfirmedCanonical`, initial canonical state without confirmation) | killed (TLC exit 12, counterexample logged) |
| C-PUB-02 | Uncertain/attempted publication obligation survives restart with stable identity; never silently replaced/forgotten | `WitnessRestartPreservesUncertain` | `MUT-PUB-02` (`UncertainObligationPreserved`, restart drops pending obligation), `MUT-PUB-04` (`AttemptedObligationsResolved`, allows definitive no-attempt failure after attempt possible) | killed |
| C-PUB-03 | Stable effective output emitted at most once and every applied commit has an accounted observer effect | `WitnessApplyOnce` | `MUT-PUB-03` (`DistinctEffectIdentities`, leaves effect pending after observe) | killed |
| C-PUB-04 | Exposed canonical projection matches applied canonical commit; never unapplied or mixed | `WitnessApplyOnce` | `MUT-PUB-05` (`ObserverConsistent`, exposes canonicalCommit+1) | killed |
| C-WELCOME-01 | Welcome obligations independent/deduplicated/retryable after epoch 1 canonical; no Welcome before canonical epoch 1 | `WitnessSeparateObligations`, `WitnessFailThenRetry`, `WitnessBothDelivered`, `WitnessRestartPreservesObligation` | `MUT-WELCOME-01` (`PendingAfterCanonical`) | killed |

All 6 S1 mutants are killed; per-mutant logs/counterexample excerpts/result JSON are in `evidence/mutants/MUT-PUB-0*/` and `evidence/mutants/MUT-WELCOME-01/`. `claims/mutants.yaml` records 25 model mutants overall; every model-checked claim has at least one killed negative control.

### Mandatory pilot defect mapping

- Premature canonical apply: model mutant `MUT-PUB-01` (`NoUnconfirmedCanonical`) killed; adapter negative control `premature-apply` detected by both adapters (C-CONF-02).
- Replacement Commit accepted: adapter negative control `replacement-commit` detected by both adapters; the publication model has a stable single pending obligation and never accepts a replacement commit identity (pending obligation is preserved). This is tested as a deliberate contract defect rather than a separate duplicate model mutant.
- Duplicate effective output: model mutant `MUT-PUB-03` killed; adapter negative control `duplicate-output` detected by both adapters.
- Lost uncertain publication across restart: model mutant `MUT-PUB-02` killed; adapter negative control `lost-uncertain` detected by both adapters.
- Observer sees mixed projection: model mutant `MUT-PUB-05` killed; adapter negative control `mixed-projection` detected by both adapters.

## Conditional liveness (fair vs unfair)

- Thin hand-written TLA+ wrapper: `tla/properties/PublicationLiveness.tla` (rationale: Quint-generated TLA+ lacks property/fairness wrappers; wrapper adds tuple state view, `Stutter`, `FairSpec` with weak fairness on `attemptPublish`/`ackSuccess`/`applyConfirmed`/`observeEffect`, `UnfairSpec`, `EventuallyEffectObserved`, and `EventuallyConfirmed == ((lifecycle = 1 /\ attemptPossible) ~> (lifecycle = 2))`).
- Configs: `tla/cfg/M1/publication-liveness-fair.cfg`, `tla/cfg/M1/publication-liveness-unfair.cfg`.
- Results (`evidence/liveness/summary.json`): fair config TLC exit 0 with property satisfied; unfair config TLC exit 13 with counterexample (`is violated` marker). Unfair/missing fairness is never counted as a passing liveness proof.
- The `attemptPossible` antecedent is required because the definitive `ackFailNoAttempt` path is a legal path before any external attempt; the claim is conditional on an attempt/fairness premise, never unconditional.
- No liveness claim is attached to a fresh unconditional property; pair configs are evidence of conditional progress and expected failure without fairness.

## Contract v0 / pilot adapter outcome

T1.6 started the neutral conformance contract v0 and MDK pilot adapter. The local implementation evolved to contract v1 in M4: two independent adapters (`mdk-rust-adapter` and `whitenoise-ts-fallback-adapter`) pass all five synthetic scenarios and each fails 9 deliberate negative-control defects including premature-apply, replacement-commit, duplicate-output, mixed-projection, secret-leak, unsupported-omitted, lost-uncertain, wrong-selector and stale-window. See `reports/M4-conformance.md` and `reports/MDK-adapter-report.md`. Live-trace ingestion is disabled; traces are synthetic deterministic-seed only.

## M1 exit gate checklist

| Gate item | Result | Evidence |
| --- | --- | --- |
| (a) S1 Quint model compiles reproducibly to committed generated TLA+ | pass | manifests `commands`/`compiled_tla_hash`; `tla/generated/README.md` |
| (b) All pilot invariants have pinned configs, bounds, reachability witnesses and killed targeted mutants; five mandatory mutants killed; unfair config fails as expected | pass (5 publication mutants + Welcome mutant killed; mandatory defect classes covered; unfair config exit 13) | `claims/mutants.yaml`, `evidence/mutants/`, `evidence/liveness/summary.json` |
| (c) Every pilot claim has valid manifests and allowed evidence class | pass | `verify_manifest.py --all`; `validate_claims.py` |
| (d) MDK pilot adapter catches premature-apply, replacement-Commit and duplicate-output defects behind neutral draft contract | pass (mate v1 later; MDK adapter fails 9 negative controls including those three) | `evidence/C-CONF-02/run-2026-12-30/contract-test-summary.json` |
| (e) Independent reviewer signs reproducible pilot bundle | pass local; external human/maintainer sign-off pending | `M1/pilot-report.md`, `M1/bundle.json`; local `independent-reviewer` is a distinct non-author role |
| (f) No engine/protocol verification claim | pass | claim statements/evidence class; non-claims section |

## Limitations

Finite-state TLC and bounded symbolic Apalache hold only under `bounds.yaml` constants/lengths and declared contracts; model actions are atomic at declared boundaries. Implementation-side Rust/SQLite/FFI/OpenMLS behavior, crash/fault injection harness execution and transport delivery guarantees are not proved here. No unconditional liveness, no crypto/computational claim, no metadata-privacy claim. External `#457` gate comment is pending.