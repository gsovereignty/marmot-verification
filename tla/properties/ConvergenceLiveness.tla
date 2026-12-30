------------------------------ MODULE ConvergenceLiveness ------------------------------
(* Thin hand-written TLA+ property/fairness wrapper for S2 conditional liveness.
   Extends the committed generated model convergence.tla with explicit weak
   fairness and a stutter action for the paired negative configuration. *)
EXTENDS convergence

vars == <<passPhase, clock, passStart, lastRelevant, passBaseEpoch, canonicalTipEpoch,
          retainedAnchor, admittedA, winnerA, frozenBatch, selected, appliedBranch,
          effectiveDelivered, withdrawn, lifecycle>>

Stutter == UNCHANGED vars

StepOrStutter == q_step \/ Stutter

FairSpec ==
  /\ q_init
  /\ [][StepOrStutter]_vars
  /\ WF_vars(tick)
  /\ WF_vars(cutoff)
  /\ WF_vars(resolve)
  /\ WF_vars(applySelected)
  /\ WF_vars(settleEmpty)

UnfairSpec ==
  /\ q_init
  /\ [][StepOrStutter]_vars

(* Conditional liveness (G6): a collecting pass eventually reaches cutoff, and
   a resolved pass eventually applies or settles empty under fair scheduling. *)
EventuallyCutoff == (passPhase = 1) ~> (passPhase = 2)
EventuallyApplied == (passPhase = 3) ~> (passPhase = 0)

================================================================================
