------------------------------ MODULE InboundLiveness ------------------------------
(* Thin hand-written TLA+ liveness wrapper for the generated inbound model.
   Extends tla/generated/inbound.tla (compiled from protocol/inbound.qnt, the
   state-machine rebuild of 2027-01-01). The finite slice contains two fixed
   Commits: Msg1 is malformed and must fail closed into a terminal rejection;
   Msg2 is a well-formed Commit at the canonical tip whose parent state is not
   held on first delivery (so it is deferred) and whose authenticated parent
   later arrives (so the deferred input MUST be retried). No model transition
   is redefined; actions are named wrappers around the generated deliver and
   parentArrives operators (deliver both admits and classifies).

   Fairness premise (assumption A-FAIR-INBOUND): Deliver1, Deliver2 and
   Parent2 are weakly fair, i.e. an enabled delivery or parent-arrival step is
   eventually taken. Upstream protocol-core/inbound-processing.md L51-L52
   requires malformed input to fail closed; L57-L58 keeps an input deferred
   while its parent may arrive and makes the outcome terminal once the
   candidate parent is authenticated; L91-L92 requires deferred input to be
   retried when the missing state becomes available. UnfairSpec removes all
   fairness and is the paired non-vacuity control. Finite-state tlc
   observation, not an unbounded proof. *)
EXTENDS inbound
vars == <<s>>
Stutter == UNCHANGED vars

Msg1 == [id |-> 1, kind |-> "commit", group_known |-> TRUE, malformed |-> TRUE,
         unsupported_required |-> FALSE, own_echo |-> FALSE, key_epoch |-> 0,
         source_epoch |-> 6, on_branch |-> 0, sender_sig_ok |-> TRUE, authz_ok |-> TRUE]
Msg2 == [id |-> 2, kind |-> "commit", group_known |-> TRUE, malformed |-> FALSE,
         unsupported_required |-> FALSE, own_echo |-> FALSE, key_epoch |-> 0,
         source_epoch |-> 6, on_branch |-> 0, sender_sig_ok |-> TRUE, authz_ok |-> TRUE]

Deliver1 == deliver(Msg1, 0, TRUE)
Deliver2 == deliver(Msg2, 0, FALSE)
Parent2 == parentArrives(2, TRUE)

LivenessStep == Deliver1 \/ Deliver2 \/ Parent2
StepOrStutter == LivenessStep \/ Stutter

FairSpec ==
  /\ init
  /\ [][StepOrStutter]_vars
  /\ WF_vars(Deliver1)
  /\ WF_vars(Deliver2)
  /\ WF_vars(Parent2)

UnfairSpec ==
  /\ init
  /\ [][StepOrStutter]_vars

(* Conditional liveness observations (not owned obligations): each message is
   eventually delivered and classified (processed: a disposition or a terminal
   rejection), and a deferred message is eventually retried once its missing
   parent is available. *)
Eventually1Classified == <>(1 \in s["processed"])
Eventually2Classified == <>(2 \in s["processed"])
Eventually2Retried == (2 \in s["deferred"]) ~> (2 \notin s["deferred"])
================================================================================
