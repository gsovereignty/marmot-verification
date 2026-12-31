------------------------------ MODULE PublicationLiveness ------------------------------
(* Thin hand-written TLA+ liveness wrapper for the generated publication model.
   Extends tla/generated/publication.tla (compiled from protocol/publication.qnt);
   it defines no model transitions and no safety invariant. FairSpec is the
   generated init/step relation plus weak fairness on the four generated
   publication actions; UnfairSpec is the identical relation without fairness,
   used as the paired non-vacuity control. The generated model actions
   participate in q_step and are explicitly named in FairSpec so fairness is
   attached to the protocol transition relation rather than to a renamed copy.

   Fairness premise (assumption A-FAIR-PUBLICATION): transport acknowledgement
   delivery is assumed eventually available for an attemptable obligation, and
   attemptPublish/ackSuccess/applyConfirmed/observeEffect are weakly fair.
   Upstream protocol-core/publish-lifecycle.md L54-L58 defines acknowledged
   accept as publication success, L60-L62 requires acknowledgement to release
   publish-before-apply, L96-L97 defines the failure path, and L107-L110 keeps
   an unresolved obligation pending across interruption. These clauses give
   conditional progress, not unconditional liveness: an obligation may also
   resolve through the definitive no-attempt failure path, so no property here
   claims that every pending obligation becomes confirmed.
   Finite-state tlc observation, not an unbounded proof. *)
EXTENDS publication

vars == <<lifecycle, canonicalEpoch, canonicalCommit, pendingCommit, pendingEpoch,
          pendingKind, pendingAcked, attemptPossible, attemptedCommits, confirmedCommits,
          appliedCommits, exposedEpoch, exposedCommit, effectPending, effectLog,
          welcomePending, welcomeDelivered, welcomeLog, s>>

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

(* Conditional liveness observations (not owned obligations): an outstanding
   observer effect is eventually observed; an attemptable pending publication is
   eventually confirmed; a pending obligation is eventually resolved to the
   terminal idle state (through confirmation or the failure path). *)
EventuallyEffectObserved == (effectPending # 0) ~> (effectPending = 0)
EventuallyConfirmed == ((lifecycle = 1 /\ attemptPossible) ~> (lifecycle = 2))
EventuallyPublicationTerminal == ((pendingCommit # -1) ~> (lifecycle = 0 /\ pendingCommit = -1))

(* Logs and the generated state wrapper are excluded from the symmetry view;
   lifecycle, commitment, acknowledgement and observation projections are kept. *)
View == <<lifecycle, canonicalEpoch, canonicalCommit, pendingCommit, pendingEpoch,
          pendingKind, pendingAcked, attemptPossible, attemptedCommits, confirmedCommits,
          appliedCommits, exposedEpoch, exposedCommit, effectPending,
          welcomePending, welcomeDelivered>>
================================================================================
