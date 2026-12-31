------------------------------ MODULE InboundLiveness ------------------------------
(* Thin hand-written TLA+ liveness wrapper for the generated inbound model.
   Extends tla/generated/inbound.tla (compiled from protocol/inbound.qnt). The
   finite slice contains two fixed messages: Msg1 is malformed and must fail
   closed into a terminal classification; Msg2 is a well-formed commit whose
   parent is initially missing (so ingestion defers it) and whose authenticated
   parent later arrives (so the deferred input MUST be retried). No model
   transition is redefined; actions are named wrappers around generated arrive,
   ingest and parentArrives.

   Fairness premise (assumption A-FAIR-INBOUND): Arrive1, Arrive2, Ingest1,
   Ingest2 and Parent2 are weakly fair, i.e. an enabled delivery, ingestion or
   parent-arrival step is eventually taken. Upstream
   protocol-core/inbound-processing.md L51-L52 requires malformed input to fail
   closed; L57-L58 keeps an input deferred while its parent may arrive and makes
   the outcome terminal once the candidate parent is authenticated with a valid
   signature/authorization; L91-L92 requires deferred input to be retried when
   the missing state becomes available. UnfairSpec removes all fairness and is
   the paired non-vacuity control. Finite-state tlc observation, not an
   unbounded proof. *)
EXTENDS inbound
vars == <<s>>
Stutter == UNCHANGED vars

Msg1 == [id |-> 1, group_known |-> TRUE, malformed |-> TRUE, duplicate |-> FALSE,
         own_echo |-> FALSE, source_epoch |-> 6, parent_present |-> TRUE,
         parent_auth_ok |-> TRUE, sender_sig_ok |-> TRUE, authz_ok |-> TRUE]
Msg2 == [id |-> 2, group_known |-> TRUE, malformed |-> FALSE, duplicate |-> FALSE,
         own_echo |-> FALSE, source_epoch |-> 6, parent_present |-> FALSE,
         parent_auth_ok |-> FALSE, sender_sig_ok |-> TRUE, authz_ok |-> TRUE]

Arrive1 == arrive(Msg1)
Arrive2 == arrive(Msg2)
Ingest1 == ingest(1)
Ingest2 == ingest(2)
Parent2 == parentArrives(2, TRUE)

LivenessStep == Arrive1 \/ Arrive2 \/ Ingest1 \/ Ingest2 \/ Parent2
StepOrStutter == LivenessStep \/ Stutter

FairSpec ==
  /\ init
  /\ [][StepOrStutter]_vars
  /\ WF_vars(Arrive1)
  /\ WF_vars(Arrive2)
  /\ WF_vars(Ingest1)
  /\ WF_vars(Ingest2)
  /\ WF_vars(Parent2)

UnfairSpec ==
  /\ init
  /\ [][StepOrStutter]_vars

(* Conditional liveness observations (not owned obligations): each admitted
   message is eventually classified (disposition or rejection), and a deferred
   message is eventually retried once its missing parent is available. *)
Eventually1Classified ==
  (1 \in DOMAIN s["messages"]) ~>
    (1 \in DOMAIN s["dispositions"] \/ 1 \in DOMAIN s["rejections"])
Eventually2Classified ==
  (2 \in DOMAIN s["messages"]) ~>
    (2 \in DOMAIN s["dispositions"] \/ 2 \in DOMAIN s["rejections"])
Eventually2Retried == (2 \in s["deferred"]) ~> (2 \notin s["deferred"])
================================================================================
