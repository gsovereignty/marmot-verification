--------------------------- MODULE retained_history ---------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Int;
  *)
  outcome

VARIABLE
  (*
    @type: Set(Int);
  *)
  deferredCommits

VARIABLE
  (*
    @type: Set(Int);
  *)
  deliveredPayloads

VARIABLE
  (*
    @type: Set(Int);
  *)
  stalePayloads

VARIABLE
  (*
    @type: Int;
  *)
  tip

VARIABLE
  (*
    @type: Set(Int);
  *)
  deferredPayloads

(*
  @type: (() => Int);
*)
maxTip == 7

(*
  @type: (() => Int);
*)
maxRewind == 5

(*
  @type: (() => Int);
*)
appWindow == 5

VARIABLE
  (*
    @type: Int;
  *)
  anchor

VARIABLE
  (*
    @type: Int;
  *)
  lifecycle

VARIABLE
  (*
    @type: Bool;
  *)
  missingMaterial

(*
  @type: (() => Bool);
*)
advanceTip ==
  tip < maxTip
    /\ lifecycle /= 4
    /\ ~missingMaterial
    /\ outcome' := 0
    /\ tip' := tip + 1
    /\ anchor'
      := (IF (tip + 1) - maxRewind > anchor
      THEN (tip + 1) - maxRewind
      ELSE anchor)
    /\ lifecycle' := lifecycle
    /\ missingMaterial' := missingMaterial
    /\ deferredCommits' := deferredCommits
    /\ deliveredPayloads' := deliveredPayloads
    /\ stalePayloads' := stalePayloads
    /\ deferredPayloads' := deferredPayloads

(*
  @type: (() => Bool);
*)
acceptCommitInsideAnchor ==
  lifecycle /= 4
    /\ ~missingMaterial
    /\ outcome' := 1
    /\ tip' := tip
    /\ anchor' := anchor
    /\ lifecycle' := lifecycle
    /\ missingMaterial' := missingMaterial
    /\ deferredCommits' := deferredCommits
    /\ deliveredPayloads' := deliveredPayloads
    /\ stalePayloads' := stalePayloads
    /\ deferredPayloads' := deferredPayloads

(*
  @type: (() => Bool);
*)
rejectBeyondAnchor ==
  lifecycle /= 4
    /\ anchor > 0
    /\ outcome' := 2
    /\ tip' := tip
    /\ anchor' := anchor
    /\ lifecycle' := lifecycle
    /\ missingMaterial' := missingMaterial
    /\ deferredCommits' := deferredCommits
    /\ deliveredPayloads' := deliveredPayloads
    /\ stalePayloads' := stalePayloads
    /\ deferredPayloads' := deferredPayloads

(*
  @type: (() => Bool);
*)
missingRetainedAnchor ==
  lifecycle /= 4
    /\ outcome' := 3
    /\ tip' := tip
    /\ anchor' := anchor
    /\ lifecycle' := 4
    /\ missingMaterial' := TRUE
    /\ deferredCommits' := deferredCommits
    /\ deliveredPayloads' := deliveredPayloads
    /\ stalePayloads' := stalePayloads
    /\ deferredPayloads' := deferredPayloads

(*
  @type: (() => Bool);
*)
missingParentDeferred ==
  lifecycle /= 4
    /\ ~missingMaterial
    /\ outcome' := 4
    /\ tip' := tip
    /\ anchor' := anchor
    /\ lifecycle' := lifecycle
    /\ missingMaterial' := missingMaterial
    /\ deferredCommits' := deferredCommits \union {1}
    /\ deliveredPayloads' := deliveredPayloads
    /\ stalePayloads' := stalePayloads
    /\ deferredPayloads' := deferredPayloads

(*
  @type: (() => Bool);
*)
deliverPayloadInsideWindow ==
  lifecycle /= 4
    /\ ~missingMaterial
    /\ tip - 2 <= appWindow
    /\ outcome' := 7
    /\ tip' := tip
    /\ anchor' := anchor
    /\ lifecycle' := lifecycle
    /\ missingMaterial' := missingMaterial
    /\ deferredCommits' := deferredCommits
    /\ deliveredPayloads' := deliveredPayloads \union {2}
    /\ stalePayloads' := stalePayloads
    /\ deferredPayloads' := deferredPayloads

(*
  @type: (() => Bool);
*)
expirePayloadOutsideWindow ==
  tip - 0 > appWindow
    /\ outcome' := 5
    /\ tip' := tip
    /\ anchor' := anchor
    /\ lifecycle' := lifecycle
    /\ missingMaterial' := missingMaterial
    /\ deferredCommits' := deferredCommits
    /\ deliveredPayloads' := deliveredPayloads
    /\ stalePayloads' := stalePayloads \union {0}
    /\ deferredPayloads' := deferredPayloads

(*
  @type: (() => Bool);
*)
deferFuturePayload ==
  outcome' := 6
    /\ tip' := tip
    /\ anchor' := anchor
    /\ lifecycle' := lifecycle
    /\ missingMaterial' := missingMaterial
    /\ deferredCommits' := deferredCommits
    /\ deliveredPayloads' := deliveredPayloads
    /\ stalePayloads' := stalePayloads
    /\ deferredPayloads' := deferredPayloads \union {7}

(*
  @type: (() => Bool);
*)
repair ==
  lifecycle = 4
    /\ outcome' := 8
    /\ tip' := tip
    /\ anchor' := anchor
    /\ lifecycle' := 0
    /\ missingMaterial' := FALSE
    /\ deferredCommits' := deferredCommits
    /\ deliveredPayloads' := deliveredPayloads
    /\ stalePayloads' := stalePayloads
    /\ deferredPayloads' := deferredPayloads

(*
  @type: (() => Bool);
*)
AnchorWithinHorizon ==
  (anchor >= 0 /\ anchor <= tip) /\ tip - anchor <= maxRewind

(*
  @type: (() => Bool);
*)
MissingIsUnrecoverable == missingMaterial = (lifecycle = 4)

(*
  @type: (() => Bool);
*)
UnrecoverableBlocksCanonicalAdvance == lifecycle = 4 => missingMaterial

(*
  @type: (() => Bool);
*)
PayloadWindowBound ==
  \A e_439 \in deliveredPayloads: tip - e_439 <= appWindow /\ e_439 <= tip

(*
  @type: (() => Bool);
*)
DeferredParentNotUnrecoverable ==
  Cardinality(deferredCommits) > 0 => lifecycle /= 4 \/ missingMaterial

(*
  @type: (() => Bool);
*)
StaleAndDeliveredDisjoint ==
  \A v_459 \in stalePayloads: ~(v_459 \in deliveredPayloads)

(*
  @type: (() => Bool);
*)
DeferredAndDeliveredDisjoint ==
  \A v_468 \in deferredPayloads: ~(v_468 \in deliveredPayloads)

(*
  @type: (() => Bool);
*)
init ==
  tip = 5
    /\ anchor = 0
    /\ lifecycle = 0
    /\ missingMaterial = FALSE
    /\ outcome = 0
    /\ deferredCommits = {}
    /\ deliveredPayloads = {}
    /\ stalePayloads = {}
    /\ deferredPayloads = {}

(*
  @type: (() => Bool);
*)
step ==
  advanceTip
    \/ acceptCommitInsideAnchor
    \/ rejectBeyondAnchor
    \/ missingRetainedAnchor
    \/ missingParentDeferred
    \/ deliverPayloadInsideWindow
    \/ expirePayloadOutsideWindow
    \/ deferFuturePayload
    \/ repair

(*
  @type: (() => Bool);
*)
AllInvariants ==
  AnchorWithinHorizon
    /\ MissingIsUnrecoverable
    /\ UnrecoverableBlocksCanonicalAdvance
    /\ PayloadWindowBound
    /\ DeferredParentNotUnrecoverable
    /\ StaleAndDeliveredDisjoint
    /\ DeferredAndDeliveredDisjoint

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
