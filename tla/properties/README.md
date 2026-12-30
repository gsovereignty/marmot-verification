# Thin hand-written TLA+ property modules

Safety invariants and reachability witnesses live in Quint (`protocol/*.qnt` and `properties/*.qnt`) and compile into `tla/generated/*.tla`.

Two thin hand-written TLA+ modules are required because the Quint-generated TLA+ does not carry fairness or temporal-property wrappers:

- `PublicationLiveness.tla` extends generated `publication.tla` with an explicit stutter action, weak fairness on `attemptPublish`/`ackSuccess`/`applyConfirmed`/`observeEffect`, and conditional liveness properties `EventuallyEffectObserved` and `EventuallyConfirmed`. Paired configs: `tla/cfg/M1/publication-liveness-{fair,unfair}.cfg`.
- `ConvergenceLiveness.tla` extends generated `convergence.tla` with explicit stutter/weak fairness on tick/cutoff/resolve/apply/settle and properties `EventuallyCutoff` and `EventuallyApplied`. Paired configs: `tla/cfg/M2/convergence-liveness-{fair,unfair}.cfg`.

Fair configs must satisfy the properties; unfair configs must produce a temporal counterexample. Execution and logs are under `evidence/liveness/`; `scripts/run_liveness_checks.py` enforces both directions and rejects timeouts/missing markers. These are conditional G6 liveness properties under recorded fairness premises, not unconditional liveness or safety redefinitions.
