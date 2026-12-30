# Contract: clocks

Version: 1.0 (M0). Sign-off: formal lead + maintainer. Normative owners: `protocol-core/convergence.md`, `protocol-core/durability.md`, `foundation/key-packages.md`.

## Declared symbols

`LocalMonotonicNow()`; `QuiescenceDeadline`; `AbsolutePassDeadline`; `LifetimeNotBefore/NotAfter`; `ExpiryWindow`.

## Semantics

Convergence timing uses a local monotonic clock. A pass starts when admitted; quiescence restarts only on selection-relevant input; the absolute pass deadline is fixed at start and never restarted or extended. Timers are guards/triggers, not fairness suppliers. KeyPackage lifetime checks use the declared time source under A5; wall-clock skew outside the stated tolerance is an implementation/platform boundary.

## Prohibited idealizations

No bounded scheduler latency assumption beyond explicit fairness inputs; no wall-clock synchronization guarantee; no liveness without continued execution and input closure; no timestamp authenticity beyond owning rules.
