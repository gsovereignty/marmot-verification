------------------------------ MODULE PublicationLiveness ------------------------------
(* Thin hand-written TLA+ property/fairness wrapper for S1 conditional liveness.
   Rationale: Quint-generated TLA+ has no fairness/property wrapper; this module
   extends the committed generated model publication.tla and checks conditional
   liveness under explicit weak fairness. No safety property is redefined here. *)
EXTENDS publication

vars == <<lifecycle, canonicalEpoch, canonicalCommit, pendingCommit, pendingEpoch,
          pendingKind, pendingAcked, attemptPossible, attemptedCommits, confirmedCommits,
          appliedCommits, exposedEpoch, exposedCommit, effectPending, effectLog,
          welcomePending, welcomeDelivered, welcomeLog>>

Stutter == UNCHANGED vars

StepOrStutter == q_step \/ Stutter

FairSpec ==
  /\ q_init
  /\ [][StepOrStutter]_vars
  /\ WF_vars(attemptPublish)
  /\ WF_vars(ackSuccess)
  /\ WF_vars(applyConfirmed)
  /\ WF_vars(observeEffect)

UnfairSpec ==
  /\ q_init
  /\ [][StepOrStutter]_vars

(* Conditional liveness (G6): under fair scheduling/acknowledgement delivery an
   outstanding observer effect is eventually observed, and an attempted pending
   publication is eventually confirmed (a not-yet-attempted pending obligation may
   still take the definitive no-attempt failure path). No unconditional liveness. *)
EventuallyEffectObserved == (effectPending # 0) ~> (effectPending = 0)
EventuallyConfirmed == ((lifecycle = 1 /\ attemptPossible) ~> (lifecycle = 2))

================================================================================
